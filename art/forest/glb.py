"""glTF를 넘파이로 읽고 쓴다. 자리는 고도 좌표(Y가 위)."""
import json
import os
import struct

import numpy as np

KIND = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
TYPE = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}
PH = os.environ.get("PH_DIR", "/root/ph")


def split(path):
    """(json, 이진 덩어리)"""
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), bytearray(b[28 + n:])


def join(path, j, data):
    data = bytes(data) + b"\0" * (-len(data) % 4)
    j["buffers"] = [{"byteLength": len(data)}]
    head = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
    head += b" " * (-len(head) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(data)))
        f.write(struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(data), b"BIN\0") + data)


def accessor(j, data, i):
    a = j["accessors"][i]
    view = j["bufferViews"][a["bufferView"]]
    t, k = TYPE[a["componentType"]], KIND[a["type"]]
    o = view.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(bytes(data[o:o + a["count"] * k * np.dtype(t).itemsize]), t).reshape(-1, k)


def scan(name, keep=lambda node: True):
    """Poly Haven 모형의 조각: {마디 이름: (정점, 삼각형, UV, 법선)}"""
    d = f"{PH}/mod/{name}/"
    j = json.load(open(d + name + ".gltf"))
    data = open(d + j["buffers"][0]["uri"], "rb").read()
    out = {}
    for node in j["nodes"]:
        if "mesh" in node and keep(node["name"]):
            for p in j["meshes"][node["mesh"]]["primitives"]:
                at = p["attributes"]
                out[node["name"] + ("" if node["name"] not in out else "+")] = (
                    accessor(j, data, at["POSITION"]).astype(float), accessor(j, data, p["indices"]).reshape(-1, 3).astype(int),
                    accessor(j, data, at["TEXCOORD_0"]).astype(float), accessor(j, data, at["NORMAL"]).astype(float))
    return out


def decimate(part, target):
    """모양을 지키며 삼각형을 줄인다."""
    import bpy
    v, t, uv, _ = part
    me = bpy.data.meshes.new("m")
    # UV 이음매에서 벌어지지 않게 자리가 같은 점을 먼저 합친다
    _, first, inv = np.unique(np.round(v, 5), axis=0, return_index=True, return_inverse=True)
    inv = inv.ravel()
    tri = inv[t]
    good = (tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2])
    tri, t = tri[good], t[good]
    me.from_pydata(v[first].tolist(), [], tri.tolist())
    corner = np.array([t[p.index] for p in me.polygons]).ravel() if len(me.polygons) == len(t) else t.ravel()
    me.uv_layers.new(name="UVMap").uv.foreach_set("vector", uv[corner].astype(np.float32).ravel())
    ob = bpy.data.objects.new("m", me)
    bpy.context.scene.collection.objects.link(ob)
    md = ob.modifiers.new("d", "DECIMATE")
    md.ratio = min(1.0, target / len(tri))
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    ev.calc_loop_triangles()
    n = len(ev.loop_triangles)
    co, no = np.empty(len(ev.vertices) * 3, np.float32), np.empty(len(ev.vertices) * 3, np.float32)
    ti, lo = np.empty(n * 3, np.int32), np.empty(n * 3, np.int32)
    u = np.empty(len(ev.loops) * 2, np.float32)
    ev.vertices.foreach_get("co", co)
    ev.vertices.foreach_get("normal", no)
    ev.loop_triangles.foreach_get("vertices", ti)
    ev.loop_triangles.foreach_get("loops", lo)
    ev.uv_layers[0].uv.foreach_get("vector", u)
    bpy.data.objects.remove(ob)
    return corners(co.reshape(-1, 3), ti.reshape(-1, 3), u.reshape(-1, 2)[lo].reshape(-1, 3, 2), no.reshape(-1, 3))


def corners(v, t, uv, n):
    """모서리마다 다른 UV를 정점마다의 UV로 바꾼다."""
    key = np.concatenate([t.reshape(-1, 1), np.round(uv.reshape(-1, 2) * 8192)], 1)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    at = t.reshape(-1)[first]
    return v[at], inv.reshape(-1, 3), uv.reshape(-1, 2)[first], n[at]


class Model:
    """마디마다 재질 하나짜리 모형 하나."""

    def __init__(self):
        self.j = dict(asset={"version": "2.0"}, scene=0, scenes=[{"nodes": []}], nodes=[], meshes=[], materials=[], accessors=[], bufferViews=[])
        self.data = bytearray()

    def _put(self, a, kind, target, bounds=False):
        a = np.ascontiguousarray(a)
        code = {np.dtype(np.float32): 5126, np.dtype(np.uint32): 5125, np.dtype(np.uint16): 5123}[a.dtype]
        self.data += b"\0" * (-len(self.data) % 4)
        self.j["bufferViews"].append(dict(buffer=0, byteOffset=len(self.data), byteLength=a.nbytes, target=target))
        self.data += a.tobytes()
        acc = dict(bufferView=len(self.j["bufferViews"]) - 1, componentType=code, count=a.size if kind == "SCALAR" else len(a), type=kind)
        if bounds:
            acc["min"], acc["max"] = a.min(0).tolist(), a.max(0).tolist()
        self.j["accessors"].append(acc)
        return len(self.j["accessors"]) - 1

    def add(self, name, v, t, uv, n, c=None, uv2=None):
        n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        f = np.float32
        at = dict(POSITION=self._put(np.asarray(v, f), "VEC3", 34962, True), NORMAL=self._put(np.asarray(n, f), "VEC3", 34962),
                  TEXCOORD_0=self._put(np.asarray(uv, f), "VEC2", 34962))
        if uv2 is not None:
            at["TEXCOORD_1"] = self._put(np.asarray(uv2, f), "VEC2", 34962)
        if c is not None:
            at["COLOR_0"] = self._put(np.asarray(c, f), "VEC4", 34962)
        t = np.asarray(t, np.uint32 if len(v) > 65535 else np.uint16).ravel()
        self.j["meshes"].append(dict(name=name, primitives=[dict(attributes=at, indices=self._put(t, "SCALAR", 34963))]))
        self.j["scenes"][0]["nodes"].append(len(self.j["nodes"]))
        self.j["nodes"].append(dict(name=name, mesh=len(self.j["meshes"]) - 1))

    def save(self, path):
        if not self.j["materials"]:
            del self.j["materials"]
        join(path, self.j, self.data)
