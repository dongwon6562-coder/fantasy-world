"""모형 파일을 보이는 모습은 그대로 두고 더 작게 담는다. 모형을 새로 만든 다음에 돌린다. 여러 번 돌려도 된다.

python pack.py <glb> ...            사람과 짐승
python pack.py --press <glb> ...    풀과 나무(nature.glb)

- 자리는 0.03mm, 표정이 옮기는 거리는 0.12mm, 그림의 자리는 8천 분의 1에 맞춘다. 눈에 보이지 않지만 소수점 아래가 가지런해져 압축이 잘 된다.
- 사람과 짐승의 법선과 접선은 엔진이 적는 방식(팔면체로 편 두 수)에 맞춰 촘촘한 눈금에 둔다. 1도(살갗은 0.2도) 안쪽이라 보이지 않고, 표정마다 되풀이해 적는 값까지 압축이 잘 된다.
- --press는 법선을 고쳐 둔 잎과 풀에 법선과 꼭 직각인 접선을 적어 둔다. 직각이 아니면 엔진이 정점을 눌러 담지 못해 메모리를 절반쯤 더 쓴다.
"""
import json
import os
import struct
import sys

import numpy as np

KIND = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
TYPE = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
PLACE, SHAPE, WAY = 2. ** -15, 2. ** -13, 2. ** -9


class Model:
    def __init__(self, path):
        b = open(path, "rb").read()
        n = struct.unpack("<I", b[12:16])[0]
        self.j, self.data = json.loads(b[20:20 + n]), bytearray(b[28 + n:])
        self.done = set()

    def view(self, i):
        """accessor의 값을 제자리에서 고칠 수 있게 돌려준다. 드문드문 적힌 것(sparse)은 적힌 값만"""
        a = self.j["accessors"][i]
        kind, count, at = TYPE[a["componentType"]], a["count"], a.get("byteOffset", 0)
        if "sparse" in a:
            assert "bufferView" not in a
            count, a = a["sparse"]["count"], dict(a, **a["sparse"]["values"])
            at = a.get("byteOffset", 0)
        v = self.j["bufferViews"][a["bufferView"]]
        width = KIND[a["type"]]
        assert v.get("byteStride") in (None, np.dtype(kind).itemsize * width), "섞어 담은 정점은 다루지 않는다"
        return np.frombuffer(self.data, kind, count * width, v.get("byteOffset", 0) + at).reshape(count, width)

    def snap(self, i, step):
        if i in self.done:
            return
        self.done.add(i)
        x, a = self.view(i), self.j["accessors"][i]
        if x.dtype != np.float32 or not len(x):
            return
        x[:] = np.round(x / step) * step
        if "min" in a:
            low, high = x.min(0), x.max(0)
            if "sparse" in a:
                low, high = np.minimum(low, 0), np.maximum(high, 0)
            a["min"], a["max"] = low.tolist(), high.tolist()

    def add(self, x):
        self.data = self.data + b"\0" * (-len(self.data) % 4)       # 읽어 둔 값이 옛 자리를 가리키고 있으면 늘리지 못해 새로 만든다
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": len(self.data), "byteLength": x.nbytes, "target": 34962})
        self.data += x.tobytes()
        self.j["accessors"].append({"bufferView": len(self.j["bufferViews"]) - 1, "componentType": 5126, "count": len(x), "type": "VEC4"})
        return len(self.j["accessors"]) - 1

    def save(self, path):
        self.data += b"\0" * (-len(self.data) % 4)
        self.j["buffers"] = [{"byteLength": len(self.data)}]
        head = json.dumps(self.j, separators=(",", ":"), ensure_ascii=False).encode()
        head += b" " * (-len(head) % 4)
        with open(path + ".new", "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(self.data)))
            f.write(struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(self.data), b"BIN\0") + self.data)
        os.replace(path + ".new", path)


def tangents(place, normal, uv, order):
    """법선에 꼭 직각인 접선. 그림이 한 점에 몰린 곳은 아무 직각이나 고른다"""
    a, b, c = order.T
    e1, e2 = place[b] - place[a], place[c] - place[a]
    d1, d2 = uv[b] - uv[a], uv[c] - uv[a]
    area = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    r = np.where(np.abs(area) > 1e-14, 1 / np.where(area == 0, 1, area), 0)[:, None]
    along, across = (e1 * d2[:, 1:] - e2 * d1[:, 1:]) * r, (e2 * d1[:, :1] - e1 * d2[:, :1]) * r
    size = np.linalg.norm(np.cross(e1, e2), axis=1)[:, None]
    unit = lambda x: x / np.maximum(np.linalg.norm(x, axis=1, keepdims=True), 1e-20)
    t, s = np.zeros((len(place), 3)), np.zeros((len(place), 3))
    for k in (a, b, c):
        np.add.at(t, k, unit(along) * size)
        np.add.at(s, k, unit(across) * size)
    n = unit(normal.astype(np.float64))
    t -= n * (n * t).sum(1, keepdims=True)
    lost = np.linalg.norm(t, axis=1) < 1e-9
    aside = np.where(np.abs(n[:, :1]) < .9, [[1., 0, 0]], [[0, 1., 0]])
    t[lost] = np.cross(n, aside)[lost]
    t = unit(t)
    t = unit(t - n * (n * t).sum(1, keepdims=True))
    side = np.where((np.cross(n, t) * s).sum(1) < 0, -1., 1.)
    return np.hstack([t, side[:, None]]).astype(np.float32)


def settle(way, steps):
    """방향을 팔면체로 편 눈금 위로 옮긴다. steps는 -1에서 1까지를 나누는 수의 절반"""
    n = way.astype(np.float64)
    n /= np.maximum(np.abs(n).sum(1, keepdims=True), 1e-20)
    flat = np.where(n[:, 2:] < 0, (1 - np.abs(n[:, 1::-1])) * np.where(n[:, :2] >= 0, 1, -1), n[:, :2])
    flat = np.round(flat * steps) / steps
    z = 1 - np.abs(flat).sum(1, keepdims=True)
    under = np.maximum(-z, 0)
    n = np.hstack([flat + np.where(flat >= 0, -under, under), z])
    return (n / np.linalg.norm(n, axis=1, keepdims=True)).astype(np.float32)


SMOOTH = ("skin", "cornea", "eye", "mouth")     # 매끈하고 번들거려 법선이 조금만 거칠어도 보이는 것
BENT = ("branches", "grass_medium_01", "leafcard", "periwinkle_plant", "celandine_01", "dandelion_01")     # 법선을 고쳐 둔 것


def pack(path, press):
    m = Model(path)
    before = os.path.getsize(path)
    for mesh in m.j["meshes"]:
        for p in mesh["primitives"]:
            a = p["attributes"]
            m.snap(a["POSITION"], PLACE)
            for k, i in a.items():
                if k.startswith("TEXCOORD"):
                    m.snap(i, 2. ** (-15 if k == "TEXCOORD_1" else -13))
            for t in p.get("targets", []):
                for k, i in t.items():
                    m.snap(i, SHAPE if k == "POSITION" else WAY)
            if "WEIGHTS_0" in a:
                w = m.view(a["WEIGHTS_0"])
                if w.dtype == np.float32 and a["WEIGHTS_0"] not in m.done:
                    m.done.add(a["WEIGHTS_0"])
                    r = np.round(w * 255)
                    r[np.arange(len(r)), r.argmax(1)] += 255 - r.sum(1)
                    w[:] = r / 255
                if "NORMAL" in a and a["NORMAL"] not in m.done:
                    m.done.add(a["NORMAL"])
                    smooth = mesh["name"].startswith(SMOOTH)
                    n = m.view(a["NORMAL"])
                    if not smooth and "TANGENT" not in a and "TEXCOORD_0" in a:
                        t = tangents(m.view(a["POSITION"]).astype(np.float64), n, m.view(a["TEXCOORD_0"]).astype(np.float64), m.view(p["indices"]).reshape(-1, 3).astype(int))
                        t[:, :3] = settle(t[:, :3], 128)
                        n[:] = settle(n, 128)
                        del n, w
                        a["TANGENT"] = m.add(t)
                    else:
                        n[:] = settle(n, 512)
            elif press and mesh["name"].split("__")[0].endswith(BENT) and "TANGENT" not in a and "TEXCOORD_0" in a and "NORMAL" in a:
                a["TANGENT"] = m.add(tangents(m.view(a["POSITION"]).astype(np.float64), m.view(a["NORMAL"]), m.view(a["TEXCOORD_0"]).astype(np.float64), m.view(p["indices"]).reshape(-1, 3).astype(int)))
    m.save(path)
    print(os.path.basename(path), "%.1f → %.1fMB" % (before / 1e6, os.path.getsize(path) / 1e6))


if __name__ == "__main__":
    press = "--press" in sys.argv
    for path in sys.argv[1:]:
        if path != "--press":
            pack(path, press)
