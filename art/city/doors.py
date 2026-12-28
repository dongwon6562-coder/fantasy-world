"""도시 모형에서 들어갈 수 있는 집의 자리를 낸다. inside.py door가 부른다. 도시를 다시 만들었을 때만 다시 한다(두 번 해도 괜찮다).

문짝을 <집>door라는 이름으로 떼고, 문이 난 자리의 부딪히는 벽을 도려내고, 집 안까지 들어온 땅을 도려낸다.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../forest"))
import glb   # noqa: E402

GAME = os.path.join(HERE, "../../game/city/models")
INNER = .26                 # 겉벽의 안쪽 면까지


def own(h, v):
    """게임의 좌표를 건물의 좌표로."""
    a = np.radians(h.yaw)
    x, y = v[:, 0] - h.at[0], -v[:, 2] - h.at[1]
    return np.stack([x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a), v[:, 1] - h.at[2]], -1)


class Parts:
    """삼각형 목록을 나누고 줄이는 glb."""

    def __init__(self, path):
        self.path = path
        self.j, data = glb.split(path)
        self.data = bytearray(data[:self.j["buffers"][0]["byteLength"]])

    def read(self, i):
        return glb.accessor(self.j, bytes(self.data), i)

    def order(self, like, faces):
        """삼각형 목록을 새로 적는다. 여러 조각이 한 목록을 나눠 쓰기도 해서 그 자리에 고쳐 쓰지 않는다."""
        while len(self.data) % 4:
            self.data.append(0)
        kind = self.j["accessors"][like]["componentType"]
        raw = faces.ravel().astype(glb.TYPE[kind]).tobytes()
        self.j["bufferViews"].append(dict(buffer=0, byteOffset=len(self.data), byteLength=len(raw), target=34963))
        self.j["accessors"].append(dict(bufferView=len(self.j["bufferViews"]) - 1, componentType=kind, count=int(faces.size), type="SCALAR"))
        self.data += raw
        return len(self.j["accessors"]) - 1

    def save(self):
        while len(self.data) % 4:
            self.data.append(0)
        self.j["buffers"][0]["byteLength"] = len(self.data)
        glb.join(self.path, self.j, bytes(self.data))


def leaves(m, houses, names):
    """문짝을 따로 둔다."""
    j = m.j
    for h in houses:
        old = next(k for k, v in names.items() if v == h.name)
        if any(f"__{h.name}door" in q.get("name", "") for q in j["nodes"]):
            print(h.name, "문은 이미 떼었다")
            continue
        u, w, top = h.doors["F"]
        for node in [q for q in j["nodes"] if q.get("name", "") in (f"plank__{old}_0", f"iron__{old}_0")]:
            p = j["meshes"][node["mesh"]]["primitives"][0]
            v, t = own(h, m.read(p["attributes"]["POSITION"]).astype(float)), m.read(p["indices"]).reshape(-1, 3)
            leaf = ((v[:, 0] > -.42) & (v[:, 0] < .04) & (v[:, 1] > u - .01) & (v[:, 1] < u + w + .01) & (v[:, 2] > -.02) & (v[:, 2] < top + .01))[t].all(1)
            print(os.path.basename(m.path), node["name"], int(leaf.sum()), "/", len(t))
            if not leaf.any():
                continue
            name = node["name"].replace(old, h.name + "door")
            if leaf.all():
                node["name"] = j["meshes"][node["mesh"]]["name"] = name
                continue
            mesh = dict(name=name, primitives=[{**p, "indices": m.order(p["indices"], t[leaf])}])
            p["indices"] = m.order(p["indices"], t[~leaf])
            j["meshes"].append(mesh)
            j["nodes"].append({**{k: q for k, q in node.items() if k != "children"}, "name": name, "mesh": len(j["meshes"]) - 1})
            j["scenes"][0]["nodes"].append(len(j["nodes"]) - 1)


def ground(m, houses, names):
    """집 안으로 들어온 길과 풀을 뺀다. 집의 조각은 그대로 둔다."""
    old = {v: k for k, v in names.items()}
    for node in [q for q in m.j["nodes"] if "mesh" in q]:
        kind = node.get("name", "").split("__")
        for p in m.j["meshes"][node["mesh"]]["primitives"]:
            v = m.read(p["attributes"]["POSITION"]).astype(float) + np.array(node.get("translation", (0, 0, 0)))
            t = m.read(p["indices"]).reshape(-1, 3)
            gone = np.zeros(len(t), bool)
            for h in houses:
                if len(kind) > 1 and kind[1].rsplit("_", 1)[0] in (old[h.name], h.name + "door"):
                    continue
                q = own(h, v)
                gone |= ((q[:, 0] > -h.D + .1) & (q[:, 0] < -.18) & (q[:, 1] > .1) & (q[:, 1] < h.L - .1) & (q[:, 2] > -1.5) & (q[:, 2] < 2.7))[t].all(1)
            if gone.any() and not gone.all():
                p["indices"] = m.order(p["indices"], t[~gone])
                print(os.path.basename(m.path), node["name"], int(gone.sum()), "장을 뺐다")


def carve(q, v, box, upright):
    """상자(x0, x1, y0, y1, 높이)에 든 만큼을 도려낸 삼각형들. upright면 서 있는 면만 도려낸다."""
    x0, x1, y0, y1, high = box
    walls = [(0, 1, x0), (0, -1, -x1), (1, 1, y0), (1, -1, -y1)]
    kept, n = [], 0
    for a, b in zip(q, v):
        poly = np.c_[a, b]
        side = np.cross(a[1] - a[0], a[2] - a[0])
        inside = np.stack([k * poly[:, ax] - at for ax, k, at in walls], 1)
        if (inside <= 1e-6).all(0).any() or poly[:, 2].min() > high or upright and abs(side[2]) > .4 * np.linalg.norm(side):
            kept.append(poly)
            continue
        n += 1
        for ax, k, at in walls:                                        # 바깥쪽 조각은 남기고 안쪽만 넘긴다
            d = k * poly[:, ax] - at
            parts = {1: [], -1: []}
            for i in range(len(poly)):
                m = (i + 1) % len(poly)
                for s in (1, -1):
                    if d[i] * s >= 0:
                        parts[s].append(poly[i])
                    if d[i] * d[m] < 0:
                        parts[s].append(poly[i] + (poly[m] - poly[i]) * d[i] / (d[i] - d[m]))
            out, poly = parts[-1], np.array(parts[1])
            kept += [np.array([out[0], out[i], out[i + 1]]) for i in range(1, len(out) - 1)]
            if len(poly) < 3:
                break
    return np.array(kept), n


def collision(houses):
    path = f"{GAME}/collision.glb"
    j, data = glb.split(path)
    p = j["meshes"][0]["primitives"][0]
    v, t = glb.accessor(j, data, p["attributes"]["POSITION"]).astype(float), glb.accessor(j, data, p["indices"]).reshape(-1, 3)
    v = v[t]
    for h in houses:
        u, w, _ = h.doors["F"]
        for box, upright in (((-h.D + INNER, -.02, INNER, h.L - INNER, 2.6), False), ((-.6, .30, u, u + w, 2.6), True)):
            q = own(h, v.reshape(-1, 3)).reshape(-1, 3, 3)
            near = ((q.min(1)[:, 0] < .5) & (q.max(1)[:, 0] > -h.D) & (q.min(1)[:, 1] < h.L) & (q.max(1)[:, 1] > 0))
            cut, n = carve(q[near], v[near], box, upright)
            v = np.concatenate([v[~near], cut[:, :, 3:]])
            print(h.name, "부딪히는 면", n, "장을 도려냈다", len(v))
    flat = v.reshape(-1, 3)
    f = np.cross(flat[1::3] - flat[::3], flat[2::3] - flat[::3])
    f = np.repeat(f / (np.linalg.norm(f, axis=1, keepdims=True) + 1e-12), 3, 0)
    m = glb.Model()
    m.add("collision", flat, np.arange(len(flat)).reshape(-1, 3), np.zeros((len(flat), 2)), f)
    m.save(path)


def cut(houses, names):
    for part in ("static", "shade", "thin", "nature"):
        m = Parts(f"{GAME}/{part}.glb")
        if part in ("static", "shade"):
            leaves(m, houses, names)
        ground(m, houses, names)
        m.save()
    collision(houses)
