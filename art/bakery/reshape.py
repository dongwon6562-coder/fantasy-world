"""구운 빵집(room.glb)에서 반죽과 밀가루 자루의 모양만 다듬는다. 빛 지도의 자리(UV2)와 삼각형은 그대로 둔다.

달걀 같던 반죽은 손으로 빚어 퍼진 덩이로, 호박 같던 자루는 제 무게에 주저앉은 자루로.
build_room.py로 방을 다시 내보낸 뒤에 한 번만 돌린다(돌린 표시를 glb의 asset.extras에 남긴다).
/root/gv/bin/python reshape.py
"""
import json
import os
import struct

import numpy as np

PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/bakery/models/room.glb")


def wave(p, seed, f):
    """부드러운 잡음: 방향이 다른 물결 여섯을 겹친다. -1~1"""
    g = np.random.default_rng(seed)
    d = g.normal(size=(6, 3))
    d /= np.linalg.norm(d, axis=1)[:, None]
    return np.sin(p @ d.T * f * g.uniform(.7, 1.4, 6) + g.uniform(0, 6.28, 6)).sum(1) / 3.2


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def pieces(p, tri):
    """이어진 덩이마다의 점. 자리가 같은 점은 한 점으로 본다."""
    _, same = np.unique(np.round(p, 5), axis=0, return_inverse=True)
    same = same.ravel()
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    t = same[tri]
    i, j = np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]]
    _, lab = connected_components(coo_matrix((np.ones(len(i)), (i, j)), shape=(same.max() + 1,) * 2), directed=False)
    return lab[same], same


def normals(p, tri, same):
    f = np.cross(p[tri[:, 1]] - p[tri[:, 0]], p[tri[:, 2]] - p[tri[:, 0]])
    n = np.zeros((same.max() + 1, 3))
    for k in range(3):
        np.add.at(n, same[tri[:, k]], f)
    return (n / np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None])[same]


def dough(q, seed):
    lo, hi = q.min(0), q.max(0)
    c, r, h = (lo + hi) / 2, (hi - lo)[[0, 2]].max() / 2, hi[1] - lo[1]
    d = (q - [c[0], lo[1], c[2]]) / [r, h, r]
    rim = np.hypot(d[:, 0], d[:, 2])
    u = np.c_[d[:, 0], d[:, 1] * .8, d[:, 2]]
    y = np.clip(d[:, 1], 0, 1)
    y = np.where(rim > .02, y ** .80, y)                                     # 어깨가 둥글고 위가 넓다
    wide = 1 + .07 * wave(u, seed, 2.2) + .035 * wave(u, seed + 9, 5.0)      # 손으로 빚은 울퉁불퉁함
    tall = 1 + .10 * wave(u, seed + 3, 2.0) + .04 * wave(u, seed + 5, 6.0)
    a = np.arctan2(d[:, 2], d[:, 0])
    fold = np.exp(-((a - wave(rim[:, None] * [1, 0, 0], seed + 7, 2.0) * .5) / .22) ** 2) * smooth(1.0, .2, rim) * smooth(.3, .8, y)   # 접어 오므린 자국
    o = np.c_[d[:, 0] * wide, y * tall * (1 - .09 * fold) - .07 * smooth(.22, .0, rim) * (y > .5), d[:, 2] * wide]
    return o * [r, h, r] + [c[0], lo[1], c[2]]


def sack(q, seed):
    lo, hi = q.min(0), q.max(0)
    c, r, h = (lo + hi) / 2, (hi - lo)[[0, 2]].mean() / 2, hi[1] - lo[1]
    d = (q - [c[0], lo[1], c[2]]) / [r, h, r]
    keep = smooth(.76, .58, d[:, 1])                                          # 묶은 목은 그대로 둔다
    rim = np.maximum(np.hypot(d[:, 0], d[:, 2]), 1e-6)
    a = np.arctan2(d[:, 2], d[:, 0]) + seed
    u = np.c_[d[:, 0], d[:, 1] * 2, d[:, 2]]
    slump = np.interp(d[:, 1], [0, .06, .16, .30, .45, .60, .8], [1.50, 1.16, 1.03, .97, .93, .94, 1.0])     # 밑이 퍼지고 허리가 가늘다
    box = 1 - .055 * np.cos(4 * a) * smooth(.75, .2, d[:, 1])                 # 네 귀가 있는 자루
    dent = 1 + .060 * wave(u, seed, 2.0) + .018 * wave(u * [1, 2.4, 1], seed + 4, 5.5)
    roll = 1 + .030 * np.sin(d[:, 1] * 34 + 1.6 * np.sin(a * 2 + seed)) * np.exp(-((d[:, 1] - .15) / .10) ** 2)     # 눌려 접힌 주름
    k = 1 + (slump * box * dent * roll - 1) * keep
    k = np.minimum(k, 1.07 / np.maximum(rim, .2))                              # 벽과 옆 자루를 뚫지 않게
    sink = 1 - .05 * keep * smooth(0, .5, d[:, 1])
    o = np.c_[d[:, 0] * k, d[:, 1] * sink, d[:, 2] * k]
    return o * [r, h, r] + [c[0], lo[1], c[2]]


def main():
    raw = bytearray(open(PATH, "rb").read())
    n = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    if j["asset"].get("extras", {}).get("reshaped"):
        raise SystemExit("이미 다듬은 방이다")
    body = raw[28 + n:]

    def view(i, kind, wide):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        assert "byteStride" not in v or v["byteStride"] == np.dtype(kind).itemsize * wide
        return np.frombuffer(body, kind, a["count"] * wide, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, wide)

    for m in j["meshes"]:
        what = m["name"].split("__")[0]
        if what not in ("dough", "sack"):
            continue
        for p in m["primitives"]:
            at = p["attributes"]
            P, N = view(at["POSITION"], "<f4", 3), view(at["NORMAL"], "<f4", 3)
            ty = {5123: "<u2", 5125: "<u4"}[j["accessors"][p["indices"]]["componentType"]]
            tri = view(p["indices"], ty, 1).reshape(-1, 3).astype(int)
            q = P.astype(float).copy()
            lab, same = pieces(q, tri)
            old = normals(q, tri, same)
            for k in np.unique(lab):
                w = lab == k
                if w.sum() > 60:
                    q[w] = {"dough": dough, "sack": sack}[what](q[w], int(k) + len(m["name"]) + sum(map(ord, m["name"])) % 50)
            new = normals(q, tri, same)
            flip = np.sign((old * N).sum(1).mean())
            P[:] = q
            N[:] = new * flip
            a = j["accessors"][at["POSITION"]]
            a["min"], a["max"] = P.min(0).tolist(), P.max(0).tolist()
            print(m["name"], len(np.unique(lab)), "덩이", flip)
    j["asset"].setdefault("extras", {})["reshaped"] = 1
    text = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
    text += b" " * (-len(text) % 4)
    with open(PATH, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(body)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(body), b"BIN\0") + body)


if __name__ == "__main__":
    main()
