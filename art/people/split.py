"""표정에 움직이지 않는 머리 뒤쪽과 목을 다른 부품(skin_head__still)으로 떼어 낸다.
표정마다 모든 점을 저장하기 때문에, 움직이지 않는 절반을 떼면 용량과 셈이 준다. 점의 자리와 법선은 그대로라 모습은 같다.
사용: python split.py 모형.glb ...  (build.py가 끝에 저절로 부른다)
"""
import json, struct, sys
import numpy as np

TYPES = {5120: "i1", 5121: "u1", 5122: "i2", 5123: "u2", 5125: "u4", 5126: "f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
HEAD, STILL = "skin_head", "skin_head__still"


def split(path):
    raw = open(path, "rb").read()
    size = struct.unpack("<I", raw[12:16])[0]
    doc = json.loads(raw[20:20 + size])
    data = raw[28 + size:]
    views, accs = doc["bufferViews"], doc["accessors"]
    if any(m["name"] == STILL for m in doc["meshes"]):
        return False
    where = next(i for i, m in enumerate(doc["meshes"]) if m["name"] == HEAD)
    mesh = doc["meshes"][where]
    assert len(mesh["primitives"]) == 1, path
    prim = mesh["primitives"][0]

    def slab(view, offset, kind, count):
        return np.frombuffer(data, "<" + kind, count, views[view].get("byteOffset", 0) + offset)

    def read(i):
        a = accs[i]; w = WIDTH[a["type"]]; kind = TYPES[a["componentType"]]
        assert "bufferView" not in a or "byteStride" not in views[a["bufferView"]], path
        out = slab(a["bufferView"], a.get("byteOffset", 0), kind, a["count"] * w).reshape(-1, w).copy() if "bufferView" in a else np.zeros((a["count"], w), kind)
        if "sparse" in a:
            s = a["sparse"]
            at = slab(s["indices"]["bufferView"], s["indices"].get("byteOffset", 0), TYPES[s["indices"]["componentType"]], s["count"])
            out[at] = slab(s["values"]["bufferView"], s["values"].get("byteOffset", 0), kind, s["count"] * w).reshape(-1, w)
        return out

    faces = read(prim["indices"]).reshape(-1, 3).astype(np.int64)
    given = {k: (read(i), accs[i]) for k, i in prim["attributes"].items()}
    targets = [(read(t["POSITION"]), accs[t["POSITION"]]) for t in prim["targets"]]
    moved = np.zeros(len(given["POSITION"][0]), bool)
    for t, _ in targets:
        moved |= np.abs(t).max(1) > 1e-6
    alive = moved[faces].any(1)
    more = []
    start = len(data)

    def add(values, like=None, target=None):
        nonlocal start
        values = np.ascontiguousarray(values); b = values.tobytes(); b += b"\0" * (-len(b) % 4)
        view = {"buffer": 0, "byteOffset": start, "byteLength": len(b)}
        if target: view["target"] = target
        views.append(view); more.append(b); start += len(b)
        a = {"bufferView": len(views) - 1, "componentType": like["componentType"], "count": len(values), "type": like["type"]}
        if like.get("normalized"): a["normalized"] = True
        if like["type"] == "VEC3" and values.dtype.kind == "f": a["min"] = values.min(0).tolist(); a["max"] = values.max(0).tolist()
        accs.append(a)
        return len(accs) - 1

    def part(f, shaped):
        keep = np.unique(f); to = np.zeros(len(moved), np.int64); to[keep] = np.arange(len(keep))
        new = {"attributes": {k: add(v[keep], a, 34962) for k, (v, a) in given.items()},
               "indices": add(to[f].astype("<u4").reshape(-1, 1), {"componentType": 5125, "type": "SCALAR"}, 34963)}
        if "material" in prim: new["material"] = prim["material"]
        if shaped: new["targets"] = [{"POSITION": add(v[keep], a)} for v, a in targets]
        return new, len(keep)

    front, a = part(faces[alive], True)
    back, b = part(faces[~alive], False)
    mesh["primitives"] = [front]
    doc["meshes"].append({"name": STILL, "primitives": [back]})
    node = next(n for n in doc["nodes"] if n.get("mesh") == where)
    parent = next((n for n in doc["nodes"] if doc["nodes"].index(node) in n.get("children", [])), None)
    doc["nodes"].append({**{k: v for k, v in node.items() if k not in ("children", "name", "mesh", "weights")}, "name": STILL, "mesh": len(doc["meshes"]) - 1})
    (parent["children"] if parent else doc["scenes"][0]["nodes"]).append(len(doc["nodes"]) - 1)

    pack(doc, data + b"".join(more), path)
    print("%s: 움직이는 점 %d, 뗀 점 %d (전체 %d)" % (path.split("/")[-1], a, b, len(moved)))
    return True


def pack(doc, data, path):
    """쓰지 않게 된 자료를 버리고 저장한다"""
    accs, views = doc["accessors"], doc["bufferViews"]
    used = {}
    def acc(i): return used.setdefault(i, len(used))
    for m in doc["meshes"]:
        for p in m["primitives"]:
            p["indices"] = acc(p["indices"])
            p["attributes"] = {k: acc(i) for k, i in p["attributes"].items()}
            if "targets" in p: p["targets"] = [{k: acc(i) for k, i in t.items()} for t in p["targets"]]
    for s in doc.get("skins", []):
        if "inverseBindMatrices" in s: s["inverseBindMatrices"] = acc(s["inverseBindMatrices"])
    assert not doc.get("animations"), path
    doc["accessors"] = [accs[i] for i in used]
    seen, out, at = {}, [], 0
    def view(i):
        nonlocal at
        if i not in seen:
            v = dict(views[i]); s = v.get("byteOffset", 0); b = data[s:s + v["byteLength"]]; b += b"\0" * (-len(b) % 4)
            v["byteOffset"] = at; at += len(b); out.append(b); seen[i] = (len(seen), v)
        return seen[i][0]
    for a in doc["accessors"]:
        if "bufferView" in a: a["bufferView"] = view(a["bufferView"])
        for k in ("indices", "values"):
            if "sparse" in a: a["sparse"][k]["bufferView"] = view(a["sparse"][k]["bufferView"])
    for i in doc.get("images", []):
        if "bufferView" in i: i["bufferView"] = view(i["bufferView"])
    doc["bufferViews"] = [v for _, v in seen.values()]
    body = b"".join(out); doc["buffers"] = [{"byteLength": len(body)}]
    head = json.dumps(doc, ensure_ascii=False, separators=(",", ":")).encode(); head += b" " * (-len(head) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(body)) + struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(body), b"BIN\0") + body)


if __name__ == "__main__":
    for path in sys.argv[1:]:
        split(path)
