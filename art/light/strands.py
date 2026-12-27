"""머리카락과 수염의 띠에서 없어도 굽은 모양이 그대로인 마디를 덜어 낸다. 사람 모형을 새로 만든 다음 pack.py보다 먼저 돌린다.
한 번만 돌린다(다시 돌리면 조금씩 더 줄어 원래 모양에서 멀어진다).

python strands.py <사람 glb> ...

띠 하나는 점 두 개씩의 줄이 다섯에서 열두 개다. 띠마다 줄을 덜어 보고, 덜어 낸 자리가 원래 자리에서 LIMIT(긴 머리채는 LOCK)보다 벗어나지 않을 때만 덜어 낸다.
띠의 수와 폭, 그림의 자리는 바뀌지 않는다. 표정(morph)은 남은 점의 것을 그대로 쓴다.
"""
import os
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pack import KIND, TYPE, Model

LIMIT = {"hair__beard": .0006, "hair__brow": .0002, "hair__head": .0007}
LOCK = .0011     # 줄이 여섯 넘는 긴 머리채. 폭이 넓어 이만큼은 보이지 않는다
ROWS = (4, 5, 6, 7, 8, 9, 10, 11, 12)


def bend(place, along, a, b):
    """줄 a와 b만 남겼을 때 그 사이의 점이 벗어나는 가장 큰 거리"""
    worst = np.zeros(len(place))
    for k in range(a + 1, b):
        w = ((along[:, k] - along[:, a]) / (along[:, b] - along[:, a]))[:, None, None]
        worst = np.maximum(worst, np.linalg.norm(place[:, k] - place[:, a] * (1 - w) - place[:, b] * w, axis=-1).max(1))
    return worst


def choose(place, along, limit):
    """띠마다 남길 줄. 줄이 가장 적은 것 가운데 가장 덜 벗어나는 것"""
    n, rows = place.shape[:2]
    cost = np.full((n, rows), np.inf)
    cost[:, 0] = 0
    came = np.zeros((n, rows), int)
    for b in range(1, rows):
        for a in range(b):
            worst = bend(place, along, a, b)
            c = np.where(worst <= limit, cost[:, a] + 1 + .5 * worst / limit / rows, np.inf)
            better = c < cost[:, b]
            cost[better, b], came[better, b] = c[better], a
    keep = np.zeros((n, rows), bool)
    at, each = np.full(n, rows - 1), np.arange(n)
    for _ in range(rows):
        keep[each, at] = True
        at = came[each, at]
    return keep


def strips(place, order):
    """띠를 줄 수가 같은 것끼리 모은다: 줄 수, 띠마다 첫 점, 띠를 이루는 삼각형. 띠가 아닌 덩어리는 빼 놓는다"""
    n = len(place)
    pairs = np.vstack([order[:, :2], order[:, 1:]])
    _, part = connected_components(coo_matrix((np.ones(len(pairs)), pairs.T), (n, n)), False)
    size, count = np.bincount(part), np.bincount(part[order[:, 0]], minlength=part.max() + 1)
    first = np.full(len(size), n)
    np.minimum.at(first, part, np.arange(n))
    for rows in ROWS:
        strip = np.where((size == rows * 2) & (count == (rows - 1) * 2))[0]
        if not len(strip):
            continue
        mine = np.isin(part[order[:, 0]], strip)
        # 줄마다 (0 1 3) (0 3 2)로 이어진 것만 띠다
        a = np.arange(rows - 1)[:, None, None] * 2
        shape = np.sort((a + [[0, 1, 3], [0, 3, 2]]).reshape(-1))
        spots = (order[mine] - first[part[order[mine][:, 0]]][:, None])
        by = np.argsort(part[order[mine][:, 0]], kind="stable")
        fine = (np.sort(spots[by].reshape(len(strip), -1), axis=1) == shape).all(1)
        if fine.any():
            yield rows, first[strip[fine]], np.where(np.isin(part[order[:, 0]], strip[fine]))[0]


def dense(m, i):
    """드문드문 적힌 것도 모두 펴서 읽는다"""
    a = m.j["accessors"][i]
    if "sparse" not in a:
        return m.view(i).copy()
    s = a["sparse"]
    full = np.zeros((a["count"], KIND[a["type"]]), TYPE[a["componentType"]])
    v = m.j["bufferViews"][s["indices"]["bufferView"]]
    where = np.frombuffer(m.data, TYPE[s["indices"]["componentType"]], s["count"], v.get("byteOffset", 0) + s["indices"].get("byteOffset", 0))
    full[where] = m.view(i)
    return full


def thin(path):
    m = Model(path)
    new, said = {}, []
    for mesh in m.j["meshes"]:
        if mesh["name"] not in LIMIT:
            continue
        for p in mesh["primitives"]:
            place, uv = m.view(p["attributes"]["POSITION"]), m.view(p["attributes"]["TEXCOORD_0"])
            order = m.view(p["indices"]).reshape(-1, 3).astype(int)
            points, faces = np.ones(len(place), bool), []
            loose = np.ones(len(order), bool)
            for rows, strip, mine in strips(place, order):
                at = strip[:, None] + np.arange(rows * 2)
                along = uv[at[:, ::2], 1].astype(float)
                if (np.diff(along) <= 0).any():
                    continue
                keep = choose(place[at].reshape(-1, rows, 2, 3).astype(float), along, LOCK if rows > 5 else LIMIT[mesh["name"]])
                points[at] = np.repeat(keep, 2, axis=1)
                loose[mine] = False
                # 남은 줄과 그다음 남은 줄을 잇는다
                each, row = np.where(keep)
                same = each[:-1] == each[1:]
                a, b = (strip[each] + row * 2)[:-1][same], (strip[each] + row * 2)[1:][same]
                faces.append(np.stack([a, a + 1, b + 1, a, b + 1, b], 1).reshape(-1, 3))
            if not faces:
                continue
            number = np.cumsum(points) - 1
            faces = number[np.vstack(faces + [order[loose]])]
            for i in set(p["attributes"].values()):
                new[i] = m.view(i)[points]
            for t in p.get("targets", []):
                for i in t.values():
                    if i not in new:
                        new[i] = dense(m, i)[points]
            new[p["indices"]] = faces.astype(np.uint16 if points.sum() < 65535 else np.uint32).reshape(-1, 1)
            said.append("%s %d → %d점" % (mesh["name"][6:], len(place), points.sum()))
    if not said:
        return
    rebuild(m, new)
    before = os.path.getsize(path)
    m.save(path)
    print(os.path.basename(path), "%.1f → %.1fMB" % (before / 1e6, os.path.getsize(path) / 1e6), ", ".join(said), flush=True)


def rebuild(m, new):
    """바뀐 것은 새 값으로, 나머지는 그대로 다시 차곡차곡 담는다"""
    back = {v: k for k, v in TYPE.items()}
    data, views = bytearray(), []

    def put(raw, target=None):
        data.extend(b"\0" * (-len(data) % 4))
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)} | ({"target": target} if target else {}))
        data.extend(raw)
        return len(views) - 1

    moved = {}

    def move(i):
        if i not in moved:
            v = m.j["bufferViews"][i]
            at = v.get("byteOffset", 0)
            moved[i] = put(bytes(m.data[at:at + v["byteLength"]]), v.get("target"))
            if "byteStride" in v:
                views[moved[i]]["byteStride"] = v["byteStride"]
        return moved[i]

    for i, a in enumerate(m.j["accessors"]):
        if i in new:
            x = np.ascontiguousarray(new[i])
            a.pop("sparse", None)
            a.update(bufferView=put(x.tobytes(), 34963 if a["type"] == "SCALAR" else 34962), byteOffset=0, count=len(x), componentType=back[x.dtype.type])
            if "min" in a:
                a["min"], a["max"] = x.min(0).tolist(), x.max(0).tolist()
            continue
        if "bufferView" in a:
            a["bufferView"] = move(a["bufferView"])
        for part in ("indices", "values"):
            if "sparse" in a:
                a["sparse"][part]["bufferView"] = move(a["sparse"][part]["bufferView"])
    for image in m.j.get("images", []):
        if "bufferView" in image:
            image["bufferView"] = move(image["bufferView"])
    m.j["bufferViews"], m.data = views, data


if __name__ == "__main__":
    for path in sys.argv[1:]:
        thin(path)
