"""도시 성문 앞의 길에서 왕의 길까지 잇는 흙길. 도시의 땅과 숲의 땅과 벌판이 만나는 좁은 띠에 놓는다.

/root/gv/bin/python art/wilds/join.py  -> game/wilds/models/join.glb (join__road 보이는 길, join__firm 밟는 땅, join__fence 해자와 빈 곳을 막는 벽)
그리고 game/forest/plan.json에서 길 위의 나무와 풀을 뺀다. 여러 번 돌려도 같다. broad.py와 도시의 땅이 바뀌면 다시 돌린다.
"""
import json
import struct

from scipy import ndimage as nd
from scipy.spatial import cKDTree

from region import *          # noqa: F403
import glb

ROOT = os.path.abspath(f"{HERE}/../../game")
LINE = [(-10, -142.6), (4, -144.4), (20, -145.4), (40, -146.2), (54, -146.6), (62, -146.2), (72, -146)]
X0, X1, Z0, Z1 = -14, 80, -158, -20


def pieces(path):
    b = open(path, "rb").read()
    n, = struct.unpack("<I", b[12:16])
    j, B = json.loads(b[20:20 + n]), b[28 + n:]

    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
        t = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5122: "<i2", 5121: "u1", 5120: "i1"}[a["componentType"]]
        c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        o, d = v.get("byteOffset", 0) + a.get("byteOffset", 0), np.dtype(t).itemsize * c
        s = v.get("byteStride") or d
        return np.ndarray((a["count"], c), t, B, o, (s, np.dtype(t).itemsize))
    for x in j["nodes"]:
        for p in j["meshes"][x["mesh"]]["primitives"] if "mesh" in x else []:
            v = acc(p["attributes"]["POSITION"]).astype(float) * x.get("scale", [1, 1, 1]) + x.get("translation", [0, 0, 0])
            yield x["name"], v, acc(p["indices"]).reshape(-1, 3).astype(int)


def ground():
    """보이는 땅의 높이. 1m마다"""
    x, z = np.meshgrid(np.arange(X0, X1 + 1.), np.arange(Z0, Z1 + 1.))
    top = np.full(x.shape, -99.)
    for f in ("city/models/static.glb", "forest/models/land.glb", "alley/models/nature.glb"):
        for name, v, t in pieces(f"{ROOT}/{f}"):
            if not name.startswith(("soil", "ground", "land__")):
                continue
            q = v[t]
            lo, hi = q.min(1), q.max(1)
            for a, b, c in q[(lo[:, 0] < X1) & (hi[:, 0] > X0) & (lo[:, 2] < Z1) & (hi[:, 2] > Z0)]:
                d = (b[0] - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (b[2] - a[2])
                if abs(d) < 1e-7:
                    continue
                u = ((x - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (z - a[2])) / d
                w = ((b[0] - a[0]) * (z - a[2]) - (x - a[0]) * (b[2] - a[2])) / d
                y = a[1] + u * (b[1] - a[1]) + w * (c[1] - a[1])
                on = (u > -1e-6) & (w > -1e-6) & (u + w < 1 + 1e-6) & (y > top)
                top[on] = y[on]
    H = np.load(f"{OUT}/broad.npz")["H"]
    own = (x >= 64) & (x > 64)
    top[own] = H[(z[own] - BZ).astype(int), (x[own] - BX).astype(int)]
    bad = top < -50
    i = nd.distance_transform_edt(bad, return_distances=False, return_indices=True)
    out = top[tuple(i)]
    return x, z, out


def mow(line):
    """도시 성문 앞의 풀 가운데 길 위에 난 것을 지운다. 모형 파일의 세모를 점으로 접는다. 여러 번 해도 같다"""
    tree = cKDTree(line[line[:, 0] > -8.5])
    for f in ("nature", "thin"):
        path = f"{ROOT}/city/models/{f}.glb"
        b = bytearray(open(path, "rb").read())
        n, = struct.unpack("<I", b[12:16])
        j, base, gone = json.loads(bytes(b[20:20 + n])), 28 + n, 0
        for x in j["nodes"]:
            if "mesh" not in x or not x["name"].startswith(("grass", "dandelion", "fern", "flower", "weed", "nettle", "shrub", "celandine", "periwinkle")) and "__plants" not in x["name"]:
                continue
            for p in j["meshes"][x["mesh"]]["primitives"]:
                arr = []
                for i in (p["attributes"]["POSITION"], p["indices"]):
                    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
                    t = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
                    c = 3 if a["type"] == "VEC3" else 1
                    s = v.get("byteStride") or np.dtype(t).itemsize * c
                    arr.append(np.ndarray((a["count"], c), t, b, base + v.get("byteOffset", 0) + a.get("byteOffset", 0), (s, np.dtype(t).itemsize)))
                v, t = arr[0].astype(float) * x.get("scale", [1, 1, 1]) + x.get("translation", [0, 0, 0]), arr[1].reshape(-1, 3).astype(int)
                hit = np.isfinite(tree.query(v[:, [0, 2]], distance_upper_bound=2.2)[0])[t].any(1) & (t[:, 0] != t[:, 1])
                if hit.any():
                    k = np.flatnonzero(hit)
                    for c in (1, 2):
                        arr[1][k * 3 + c, 0] = arr[1][k * 3, 0]
                    gone += len(k)
        if gone:
            open(path, "wb").write(b)
        print(f, "벤 풀", gone)


def main():
    x, z, G = ground()
    at = lambda a, b: nd.map_coordinates(G, [np.asarray(b) - Z0, np.asarray(a) - X0], order=1, mode="nearest")
    p = np.array(LINE, float)
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    from scipy.interpolate import PchipInterpolator
    s = np.arange(0, run[-1], .5)
    line = np.stack([PchipInterpolator(run, p[:, k])(s) for k in (0, 1)], -1)
    way = np.gradient(line, axis=0); way /= np.linalg.norm(way, axis=1, keepdims=True)
    side = np.stack([-way[:, 1], way[:, 0]], -1)
    off = np.array([-4.6, -3.4, -2.5, -1.9, -1.0, 0, 1.0, 1.9, 2.5, 3.4, 4.6])
    P = line[:, None] + side[:, None] * off[None, :, None]
    bed = at(P[..., 0], P[..., 1])
    mid = nd.gaussian_filter1d(nd.maximum_filter1d(bed[:, 3:8].mean(1), 5), 5)
    road = mid[:, None] - .05 * (off / 1.9) ** 2
    k = smooth(2.0, 4.0, np.abs(off))[None]
    y = np.maximum(road, bed + .05) * (1 - k) + (bed - .12 * smooth(3.0, 4.6, np.abs(off))) * k
    y = np.where(np.abs(off) < 3, np.maximum(y, bed + .05), y)
    last = smooth(len(s) - 1, len(s) - 14, np.arange(len(s)))[:, None]          # 벌판의 길에 스며든다
    y = y * last + (bed - .06) * (1 - last)
    n = len(off)
    m = glb.Model()
    grid = lambda r, c: np.concatenate([np.stack([a, a + c + 1, a + 1], -1) for a in [(np.arange(r - 1)[:, None] * c + np.arange(c - 1)).ravel()]] + [np.stack([a, a + c, a + c + 1], -1) for a in [(np.arange(r - 1)[:, None] * c + np.arange(c - 1)).ravel()]])

    def lay(name, V, uv, paint):
        t = grid(*V.shape[:2])
        q = V.reshape(-1, 3)
        N = np.cross(np.gradient(V, axis=0), np.gradient(V, axis=1)); N *= np.sign(N[..., 1:2]); N /= np.linalg.norm(N, axis=-1, keepdims=True)
        a = q[t[0]]
        if np.cross(a[1] - a[0], a[2] - a[0])[1] < 0:
            t = t[:, ::-1]
        m.add(name, q, t, uv.reshape(-1, 2), N.reshape(-1, 3), paint.reshape(-1, 4))
    V = np.stack([P[..., 0], y, P[..., 1]], -1)
    worn = smooth(3.3, 1.5, np.abs(off)[None] + .5 * fbm(P[..., 0] * .5, P[..., 1] * .5, 611, 2)) * np.minimum(1, s / 2.0)[:, None]
    lay("join__road", V, np.stack([P[..., 0], P[..., 1]], -1), np.stack([worn, worn * 0 + 1, worn * 0, worn * 0 + 1], -1))
    r = (z >= -157) & (z <= -130)
    # 밟는 땅은 길까지 품는다
    q, i = cKDTree(line).query(np.stack([x.ravel(), z.ravel()], -1))
    F = np.where((q < 4).reshape(x.shape), np.maximum(G, nd.map_coordinates(y, [i, np.interp(np.einsum("ij,ij->i", np.stack([x.ravel(), z.ravel()], -1) - line[i], side[i]), off, np.arange(n))], order=1).reshape(x.shape)), G)
    c0, c1 = 8 - X0, 68 - X0
    rows = slice(int(-153 - Z0), int(-138 - Z0) + 1)
    lay("join__firm", np.stack([x, F, z], -1)[rows, c0:c1], np.stack([x, z], -1)[rows, c0:c1], np.ones(x[rows, c0:c1].shape + (4,)))
    for j, (a, b) in enumerate((((8, -151.6), (72, -151.6)), ((45, -139.6), (73, -139.6)))):          # 해자와, 땅이 끝나는 숲가
        w = np.array([[(a[0], -9, a[1]), (a[0], 2, a[1])], [(b[0], -9, b[1]), (b[0], 2, b[1])]], float)
        m.add(f"join__fence{j}", w.reshape(-1, 3), np.array([(0, 1, 2), (1, 3, 2)]), np.zeros((4, 2)), np.tile([0, 0, 1.], (4, 1)))
    # 마을의 땅(alley의 land)은 도시와 벌판에 있는 동안 내려놓는다. 왕의 길에서 보이는 조각만 따로 떼어 조금 낮게 둔다
    for name, v, t in pieces(f"{ROOT}/alley/models/nature.glb"):
        if name.startswith("land__"):
            q = v[t]
            t = t[(q[..., 0].max(1) > 24) & (q[..., 0].min(1) < 100) & (q[..., 2].max(1) > -160) & (q[..., 2].min(1) < 30)]
            use, t = np.unique(t, return_inverse=True); t = t.reshape(-1, 3)
            q = v[use] - [0, .06, 0]
            f_ = np.cross(q[t[:, 1]] - q[t[:, 0]], q[t[:, 2]] - q[t[:, 0]])
            N = np.zeros(q.shape)
            for i in range(3):
                np.add.at(N, t[:, i], f_)
            N *= np.sign(N[:, 1:2]) + (N[:, 1:2] == 0); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
            m.add("join__turf", q, t, q[:, [0, 2]] * .42, N)
            print("마을의 땅", len(t))
    m.save(f"{GAME}/models/join.glb")
    print("메운 땅", len(t))
    mow(line)
    f = f"{ROOT}/forest/plan.json"
    plan = json.load(open(f))
    tree, gone = cKDTree(line), 0
    for k, flat in plan["plants"].items():
        a = np.array(flat, float).reshape(-1, 6)
        if len(a):
            far = tree.query(a[:, [0, 2]])[0] > (4.6 if k[:3] in ("fir", "out") else 2.7)
            if not far.all():
                gone += (~far).sum()
                plan["plants"][k] = [v for r, on in zip(np.array(flat).reshape(-1, 6).tolist(), far) if on for v in r]
    json.dump(plan, open(f, "w"), separators=(",", ":"))
    print("길", len(line), "y", y[:, 5].min().round(2), y[:, 5].max().round(2), "치운 것", gone)


main()
