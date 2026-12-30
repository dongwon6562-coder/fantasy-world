"""멀리서 대신 그리는 성긴 잎을 만든다. 풀과 나무(nature.glb)를 새로 만들었으면 pack.py --press 다음에 돌린다.

python thin.py alley | square | lower | city   (nature.glb를 읽어 같은 폴더에 thin.glb를 쓴다)

길게 이어진 덩굴은 먼저 STRETCH미터쯤으로 나눠 nature.glb에 다시 담는다. 그래야 눈앞의 것만 자세히 그리고 등 뒤의 것은 그리지 않는다.
보이는 조각을 적은 sight.json에는 나눈 조각을 본디 조각과 똑같이 보이는 것으로 적는다.

잎 한 장 한 장이 떨어져 있는 덩굴과 꽃은 엔진이 스스로 간단히 하지 못해, 멀리서도 가까이와 똑같이 그린다.
이웃한 잎들 가운데 몇 장만 남기고 그만큼 크게 키우면 덮는 넓이가 같아 멀리서는 구분되지 않는다. game/alley/alley.gd가 THIN_FROM부터 바꿔 그린다.
"""
import base64
import json
import os
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pack import KIND, TYPE, Model

LEAFY = {"periwinkle_plant": .42, "ivy": .42, "cabbage": .42, "leafcard": .55}      # 남기는 잎의 비율
STRETCH = 9.0           # 이보다 훨씬 긴 덩굴은 이만한 길이로 나눈다(미터)
LEAST = 5000            # 삼각형이 이보다 적은 것은 그대로 둔다
GROWN = .93             # 키운 잎은 서로 덜 겹치므로 셈보다 조금 작게 키운다
MODELS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/%s/models/")


def along_curve(x):
    """가까운 것끼리 이어지는 차례(Z 곡선)"""
    cell = ((x - x.min(0)) / max(np.ptp(x, axis=0).max(), 1e-6) * 1023).astype(np.int64)
    code = np.zeros(len(x), np.int64)
    for bit in range(10):
        for axis in range(3):
            code |= (cell[:, axis] >> bit & 1) << (bit * 3 + axis)
    return np.argsort(code, kind="stable")


def leaves(place, order):
    """이어진 잎마다의 번호와 가운데"""
    n = len(place)
    pairs = np.vstack([order[:, :2], order[:, 1:]])
    count, leaf = connected_components(coo_matrix((np.ones(len(pairs)), pairs.T), (n, n)), False)
    size = np.bincount(leaf, minlength=count)
    return leaf, size, np.stack([np.bincount(leaf, place[:, k], count) / size for k in range(3)], 1)


def split(m):
    """길게 이어진 것을 나눈다. 나눈 것마다 [본디 이름, 새 이름]을 돌려준다"""
    made = []
    for node in list(m.j["nodes"]):
        if "mesh" not in node or node["name"].split("__")[0] not in LEAFY:
            continue
        p = m.j["meshes"][node["mesh"]]["primitives"][0]
        place, order = m.view(p["attributes"]["POSITION"]), m.view(p["indices"]).reshape(-1, 3).astype(int)
        long = np.ptp(place, axis=0)
        if max(long[0], long[2]) < STRETCH * 1.3 or len(order) < LEAST or node["name"].split("__")[0] == "leafcard":
            continue
        leaf, _, middle = leaves(place.astype(float), order)
        parts = np.maximum(np.round(long / STRETCH), 1)
        cell = np.minimum((middle - place.min(0)) / np.maximum(long, 1e-6) * parts, parts - 1).astype(int)
        cell = cell[:, 0] * 100 + cell[:, 2]
        source = {name: (m.view(i).copy(), m.j["accessors"][i]) for name, i in p["attributes"].items()}
        for turn, one in enumerate(np.unique(cell)):
            points = (cell == one)[leaf]
            faces = (np.cumsum(points) - 1)[order[points[order[:, 0]]]]
            attributes = {name: put(m, x[points], a) for name, (x, a) in source.items()}
            piece = {"primitives": [{**p, "attributes": attributes, "indices": put(m, faces.astype(np.uint32).reshape(-1, 1), {"type": "SCALAR"})}]}
            name = node["name"] + ("_%d" % turn if turn else "")
            piece["name"] = name
            if turn == 0:
                m.j["meshes"][node["mesh"]] = piece
                continue
            m.j["meshes"].append(piece)
            m.j["nodes"].append({**node, "name": name, "mesh": len(m.j["meshes"]) - 1})
            for other in m.j["nodes"]:
                if m.j["nodes"].index(node) in other.get("children", []):
                    other["children"].append(len(m.j["nodes"]) - 1)
            for scene in m.j["scenes"]:
                if m.j["nodes"].index(node) in scene["nodes"]:
                    scene["nodes"].append(len(m.j["nodes"]) - 1)
            made.append([node["name"], name])
    return made


def put(m, x, like):
    """새 값을 모형의 끝에 덧붙인다"""
    m.data = m.data + b"\0" * (-len(m.data) % 4)       # 읽어 둔 값이 옛 자리를 가리키고 있어 늘리지 못하고 새로 만든다
    m.j["bufferViews"].append({"buffer": 0, "byteOffset": len(m.data), "byteLength": x.nbytes, "target": 34963 if like["type"] == "SCALAR" else 34962})
    m.data += np.ascontiguousarray(x).tobytes()
    accessor = {"bufferView": len(m.j["bufferViews"]) - 1, "componentType": {v: k for k, v in TYPE.items()}[x.dtype.type], "count": len(x), "type": like["type"]}
    if like.get("normalized"):
        accessor["normalized"] = True
    if "min" in like:
        accessor["min"], accessor["max"] = x.min(0).tolist(), x.max(0).tolist()
    m.j["accessors"].append(accessor)
    return len(m.j["accessors"]) - 1


def note(where, made):
    """나눈 조각을 sight.json에 적는다"""
    path = os.path.join(MODELS % ("city" if where == "city" else "alley"), "../sight.json")
    if not made or not os.path.exists(path):
        return
    kept = json.load(open(path))
    before = {"alley": "Nature/", "square": "Square/Nature/", "lower": "Lower/Nature/", "city": "City/Town/Nature/"}[where]
    twins = [(kept["names"].index(before + old), before + new) for old, new in made if before + old in kept["names"] and before + new not in kept["names"]]
    count = len(kept["names"])
    kept["names"] += [name for _, name in twins]
    for cell, code in kept["cells"].items():
        bits = np.unpackbits(np.frombuffer(base64.b64decode(code), np.uint8), bitorder="little")[:count]
        bits = np.append(bits, [bits[i] for i, _ in twins]).astype(np.uint8)
        kept["cells"][cell] = base64.b64encode(np.packbits(bits, bitorder="little").tobytes()).decode()
    with open(path, "w") as f:
        json.dump(kept, f, separators=(",", ":"))


def tidy(m):
    """쓰지 않게 된 값을 버린다"""
    used = sorted({i for mesh in m.j["meshes"] for p in mesh["primitives"] for i in [p["indices"], *p["attributes"].values()]})
    number = {i: k for k, i in enumerate(used)}
    old = m.data
    accessors, views = m.j["accessors"], m.j["bufferViews"]
    m.data, m.j["accessors"], m.j["bufferViews"] = bytearray(), [], []
    for i in used:
        a = accessors[i]
        v = views[a["bufferView"]]
        kind = np.dtype(TYPE[a["componentType"]])
        at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        assert v.get("byteStride") in (None, kind.itemsize * KIND[a["type"]])
        put(m, np.frombuffer(old, kind, a["count"] * KIND[a["type"]], at).reshape(a["count"], -1), a)
    for mesh in m.j["meshes"]:
        for p in mesh["primitives"]:
            p["indices"] = number[p["indices"]]
            p["attributes"] = {k: number[i] for k, i in p["attributes"].items()}


def thin(place, order, share, rng):
    """남길 점과 새 자리, 남길 삼각형"""
    leaf, size, middle = leaves(place, order)
    keep = np.zeros(len(size), bool)
    for kind in np.unique(size):           # 잎은 잎끼리, 꽃은 꽃끼리 솎는다
        mine = np.where(size == kind)[0]
        mine = mine[along_curve(middle[mine])]
        steps = np.floor(np.arange(len(mine)) * share + rng.random()).astype(int)
        keep[mine[np.diff(steps, prepend=steps[0] - 1) > 0]] = True
    points = keep[leaf]
    grown = middle[leaf] + (place - middle[leaf]) * (GROWN / np.sqrt(share))
    return points, grown, (np.cumsum(points) - 1)[order[keep[leaf[order[:, 0]]]]]


def main(where):
    folder = MODELS % where
    m, rng = Model(folder + "nature.glb"), np.random.default_rng(5)
    made = split(m)
    if made:
        tidy(m)
        m.save(folder + "nature.glb")
        note(where, made)
    found = Model(folder + "nature.glb")
    found.data, meshes, nodes = bytearray(), [], []
    found.j = {"asset": {"version": "2.0"}, "scene": 0, "accessors": [], "bufferViews": []}
    for node in m.j["nodes"]:
        if "mesh" not in node:
            continue
        mesh = m.j["meshes"][node["mesh"]]
        share, p = LEAFY.get(node["name"].split("__")[0]), mesh["primitives"][0]
        if share is None or m.j["accessors"][p["indices"]]["count"] < LEAST * 3:
            continue
        place, order = m.view(p["attributes"]["POSITION"]), m.view(p["indices"]).reshape(-1, 3).astype(int)
        points, grown, faces = thin(place.astype(float), order, share, rng)
        attributes = {name: put(found, (grown.astype(np.float32) if name == "POSITION" else m.view(i))[points], m.j["accessors"][i]) for name, i in p["attributes"].items()}
        count, faces = len(faces), put(found, faces.astype(np.uint32).reshape(-1, 1), {"type": "SCALAR"})
        nodes.append({k: v for k, v in node.items() if k != "children"} | {"mesh": len(meshes)})
        meshes.append({"name": mesh["name"], "primitives": [{"attributes": attributes, "indices": faces}]})
        print("%s: 삼각형 %d → %d" % (node["name"], len(order), count))
    if not meshes:
        return
    found.j |= {"scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes}
    found.save(folder + "thin.glb")


if __name__ == "__main__":
    for where in sys.argv[1:]:
        main(where)
