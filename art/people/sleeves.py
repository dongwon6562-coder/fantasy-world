"""소매의 무게를 바로잡는다. 늘어뜨린 팔은 옆구리와 가까워 소매가 몸통을, 몸통 천이 팔을 따라가
팔을 굽히면 옷이 뜯긴 듯 늘어난다. 소매 끝에서 천을 따라 잰 거리로 소매와 몸통을 가른다.

build.py가 부르고, 이미 만든 사람은 이렇게 고친다:  python sleeves.py game/people/models/oskar.glb ...
"""
import json, struct, sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
from scipy.spatial import cKDTree

CLOTHS = ("cloth__shirt", "cloth__gown", "cloth__chemise", "cloth__tunic")


def step(a, b, x):
    k = np.clip((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)


def fix(p, t, w, names, at):
    """p 점, t 삼각형, w 점마다 뼈의 무게(뼈 이름 순), at 뼈의 자리. 고친 무게와 고친 점의 수를 돌려준다."""
    p = np.asarray(p, float); w = np.asarray(w, float).copy(); w0 = w.copy()
    _, back = np.unique(np.round(p, 5), axis=0, return_inverse=True); back = back.ravel()       # 바느질 선에서 갈라진 점을 하나로
    q = np.zeros((back.max() + 1, 3)); q[back] = p
    t = np.asarray(t, int); e = back[np.stack([t.ravel(), np.roll(t, -1, 1).ravel()], -1)]; e = np.unique(np.sort(e, 1), axis=0); e = e[e[:, 0] != e[:, 1]]
    graph = coo_matrix((np.linalg.norm(q[e[:, 0]] - q[e[:, 1]], axis=1), (e[:, 0], e[:, 1])), (len(q), len(q))).tocsr()
    for side in ("left", "right"):
        i = {k: names.index(side + "_" + k) for k in ("shoulder", "arm", "elbow", "hand")}
        a, b, c = (at[i[k]] for k in ("arm", "elbow", "hand")); size = np.linalg.norm(b - a) / .27
        up, low = (b - a) / np.linalg.norm(b - a), (c - b) / np.linalg.norm(c - b)
        out = np.sign(b[0]); d = (q - b) @ low; off = q - b - d[:, None] * low; r = np.linalg.norm(off, axis=1)
        seed = np.where((np.abs(d - .02 * size) < .03 * size) & (off[:, 0] * out > .6 * r) & (r < .10 * size))[0]          # 팔꿈치의 바깥쪽은 틀림없는 소매다
        if len(seed) == 0:
            continue
        far = dijkstra(graph, directed=False, indices=seed, min_only=True) / size
        far = far[back]; d = (p - b) @ low / size
        far = np.where(np.isinf(far) & (d > 0) & (r[back] < .12 * size), 0, far)        # 따로 만든 소맷부리는 천이 이어지지 않아도 소매다
        # 천을 따라 가까우면 소매다. 소매는 팔만, 몸통은 팔꿈치 아래를 따르지 않는다
        arm = np.array([n.startswith(side) and any(k in n for k in ("arm", "elbow", "hand", "thumb", "index", "middle", "ring", "pinky")) for n in names])
        fore = arm.copy(); fore[i["arm"]] = False
        past = np.maximum(d, 0) * (r[back] < .12 * size)      # 긴 소매의 아래쪽
        sleeve = 1 - step(.13, .22, far - past)
        bend = step(-.045, .035, d)
        hands = w[:, fore].copy(); hands[:, np.cumsum(fore)[i["elbow"]] - 1] += 1e-6; hands /= hands.sum(1, keepdims=True)
        aim = np.zeros_like(w); aim[:, fore] = hands * bend[:, None]; aim[:, i["arm"]] = 1 - bend
        body = w.copy(); body[:, fore] = 0; body[:, i["arm"]] *= 1 - step(.30, .42, far) * step(.02, -.06, (p[:, 1] - a[1]) / size + .05)
        body[:, names.index("spine_2")] += 1e-6; body /= body.sum(1, keepdims=True)
        mine = (p[:, 0] - at[0][0]) * out > 0
        w[mine] = (aim * sleeve[:, None] + body * (1 - sleeve[:, None]))[mine]
    return w, int((np.abs(w - w0).sum(1) > .1).sum())


def drape(p, under, w):
    """어깨에 두른 천은 바로 밑의 옷과 똑같이 움직여야 밑의 옷이 뚫고 나오지 않는다. under 밑의 옷의 점, w 그 무게"""
    gap, near = cKDTree(under).query(p, 12)
    k = 1 / (gap + .004) ** 2
    return (w[near] * (k / k.sum(1, keepdims=True))[..., None]).sum(1)


KIND = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def repair(path):
    raw = bytearray(open(path, "rb").read()); size = struct.unpack("<I", raw[12:16])[0]; j = json.loads(raw[20:20 + size])

    def view(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; kind = np.dtype(KIND[a["componentType"]]); n = WIDE[a["type"]]
        return np.ndarray((a["count"], n), kind, raw, 28 + size + v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride") or kind.itemsize * n, kind.itemsize))

    skin = j["skins"][0]; names = [j["nodes"][n]["name"] for n in skin["joints"]]
    at = np.linalg.inv(view(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))[:, :3, 3]
    told = []; gown = None
    for mesh in sorted(j["meshes"], key=lambda m: m["name"] == "cloth__shawl"):
        if mesh["name"] not in CLOTHS + ("cloth__shawl",):
            continue
        one = mesh["primitives"][0]; a = one["attributes"]; joints, weights = view(a["JOINTS_0"]), view(a["WEIGHTS_0"]); top = 1.0 if weights.dtype == np.float32 else np.iinfo(weights.dtype).max
        p = view(a["POSITION"]).astype(float); w = np.zeros((len(joints), len(names)))
        for k in range(4):
            w[np.arange(len(w)), joints[:, k]] += weights[:, k] / top
        if mesh["name"] == "cloth__shawl":
            w, n = drape(p, *gown), len(p)
        else:
            w, n = fix(p, view(one["indices"]).reshape(-1, 3).astype(int), w, names, at)
            if mesh["name"] in ("cloth__gown", "cloth__shirt"):
                gown = (p, w)
        best = np.argsort(-w, 1)[:, :4]; kept = np.take_along_axis(w, best, 1); kept /= kept.sum(1, keepdims=True)
        joints[:] = np.where(kept > 0, best, 0)
        if top == 1.0:
            weights[:] = kept
        else:
            kept = np.round(kept * top); kept[:, 0] += top - kept.sum(1); weights[:] = kept
        told.append("%s %d/%d" % (mesh["name"].split("__")[1], n, len(w)))
    open(path, "wb").write(raw)
    print(path.split("/")[-1], ", ".join(told))


if __name__ == "__main__":
    for path in sys.argv[1:]:
        repair(path)
