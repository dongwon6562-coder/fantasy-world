"""멀리서 보이는 도시와, 거리의 집들 뒤로 보이는 지붕의 바다. 그림 석 장과 네모 몇천 개뿐인 가벼운 모형이라 늘 그려 둔다.

python far.py front <긴 면 사진> <박공 사진>    큰 도시의 집 앞을 똑바로 찍은 사진에서 game/city/textures/front.webp를 만든다. A는 창
python far.py model                            game/city/models/far.glb: castle과 town은 진짜 도시를 불러오기 전에만, back은 늘 보인다
"""
import json
import os
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "../../game/city")
sys.path[:0] = [HERE, os.path.join(HERE, "../forest"), os.path.join(HERE, "../alley")]

GABLE = (0.0, 0.2266)            # front.webp에서 박공 집이 차지하는 가로
LONG = (0.2344, 0.8750)          # 긴 면
TALL = 9.55 / 13.3               # 박공 사진에서 처마의 높이


def front(long_side, gable):
    from PIL import Image
    a = Image.open(gable).convert("RGB").crop((604, 10, 996, 886)).resize((232, 512), Image.LANCZOS)
    b = Image.open(long_side).convert("RGB").crop((476, 368, 1124, 870)).resize((656, 512), Image.LANCZOS)
    out = Image.new("RGB", (1024, 512))
    out.paste(b.resize((1024, 512)).crop((1000, 0, 1024, 512)).resize((136, 512)), (888, 0))
    out.paste(a, (0, 0))
    out.paste(a.crop((224, 0, 232, 512)), (232, 0))
    out.paste(b, (240, 0))
    c = np.asarray(out).astype(np.float32)
    glow = np.clip((c[..., 0] - c[..., 2] - 26) / 40, 0, 1) * np.clip((c.max(-1) - 60) / 40, 0, 1)
    glow[430:, :] *= .0
    rgba = np.dstack([np.clip(c * 1.35, 0, 255), glow * 255]).astype(np.uint8)
    path = f"{GAME}/textures/front.webp"
    Image.fromarray(rgba).save(path, quality=92, method=6, exact=True)
    open(path + ".import", "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=true\nmipmaps/generate=true\n')


class Heap:
    """재질마다 네모를 모은다. 좌표는 세상과 같이 z가 위."""

    def __init__(self):
        self.parts = {}

    def face(self, name, p, uv, color, n=None):
        p = np.asarray(p, float)
        n = np.cross(p[1] - p[0], p[2] - p[0]) if n is None else np.asarray(n, float)
        n = np.broadcast_to(n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9), p.shape)
        color = np.broadcast_to(np.asarray(color, float), (len(p), 3))
        self.parts.setdefault(name, []).append((p, n, np.asarray(uv, float), color, np.array([(0, i, i + 1) for i in range(1, len(p) - 1)])))

    def sheet(self, name, P, uv, N, color):
        r, c = P.shape[:2]
        i = np.arange(r * c).reshape(r, c)
        t = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])
        q = P.reshape(-1, 3)
        n = N.reshape(-1, 3)
        g = np.cross(q[t[0][1]] - q[t[0][0]], q[t[0][2]] - q[t[0][0]])
        self.parts.setdefault(name, []).append((q, n, uv.reshape(-1, 2), np.broadcast_to(color, q.shape), t if g @ n[t[0][0]] > 0 else t[:, ::-1]))

    def tube(self, name, x, y, rings, color, n=14, tile=2.3):
        a = np.linspace(0, 2 * np.pi, n + 1)
        r, z = np.array(rings, float).T
        s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(r), np.diff(z)))])
        slope = np.gradient(r, s, edge_order=1) if len(r) > 2 else np.full(len(r), (r[1] - r[0]) / max(s[1], 1e-6))
        P = np.stack([x + r[:, None] * np.cos(a), y + r[:, None] * np.sin(a), np.repeat(z[:, None], n + 1, 1)], -1)
        up = -slope[:, None] * np.ones(n + 1)
        N = np.stack([np.cos(a) * np.ones_like(up), np.sin(a) * np.ones_like(up), up], -1)
        k = max(1, round(2 * np.pi * r.max() / tile))
        self.sheet(name, P, np.stack([np.broadcast_to(a / 2 / np.pi * k, up.shape), np.repeat(-s[:, None] / tile, n + 1, 1)], -1), N, color)

    def save(self, path):
        data, views, accs, meshes, nodes = b"", [], [], [], []

        def put(a, kind, target):
            nonlocal data
            data += b"\0" * (-len(data) % 4)
            views.append(dict(buffer=0, byteOffset=len(data), byteLength=a.nbytes, target=target))
            data += a.tobytes()
            acc = dict(bufferView=len(views) - 1, componentType={"f": 5126, "I": 5125}[a.dtype.char if a.dtype.char != "L" else "I"], count=len(a), type=kind)
            if kind == "VEC3":
                acc.update(min=a.min(0).tolist(), max=a.max(0).tolist())
            accs.append(acc)
            return len(accs) - 1
        for name, parts in self.parts.items():
            base, cols = 0, [[], [], [], [], []]
            for p, n, uv, c, t in parts:
                for l, a in zip(cols, (p, n, uv, c, t + base)):
                    l.append(a)
                base += len(p)
            p, n, uv, c, t = (np.concatenate(l) for l in cols)
            turn = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], -1).astype(np.float32)
            at = dict(POSITION=put(turn(p), "VEC3", 34962), NORMAL=put(turn(n), "VEC3", 34962), TEXCOORD_0=put(uv.astype(np.float32), "VEC2", 34962),
                      COLOR_0=put(np.c_[c, np.ones(len(c))].astype(np.float32), "VEC4", 34962))
            idx = put(t.reshape(-1).astype(np.uint32), "SCALAR", 34963)
            meshes.append(dict(name=name, primitives=[dict(attributes=at, indices=idx)]))
            nodes.append(dict(name=name, mesh=len(meshes) - 1))
            print(name, len(t))
        j = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes, accessors=accs, bufferViews=views, buffers=[dict(byteLength=len(data))])
        head = json.dumps(j).encode()
        head += b" " * (-len(head) % 4)
        data += b"\0" * (-len(data) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(head) + len(data)) + struct.pack("<II", len(head), 0x4E4F534A) + head + struct.pack("<II", len(data), 0x004E4942) + data)
        print("far", len(data) // 1024, "KB")


Z = np.array([0, 0, 1.])


def house(b, part, mid, yaw, w, d, h, rise, tint, roof, z, dim=(.55, 1.0)):
    """박공이 앞을 보는 집. mid는 한가운데, w는 박공의 폭, d는 용마루의 길이, h는 처마까지, rise는 처마에서 용마루까지."""
    U, V = np.array([np.cos(yaw), np.sin(yaw), 0]), np.array([-np.sin(yaw), np.cos(yaw), 0])
    o = np.array([*mid, z - .3])
    at = lambda u, v, q: o + U * u + V * v + Z * q
    low, high = np.array(tint) * dim[0], np.array(tint) * dim[1]
    for s in (-1, 1):
        m = lambda u: -u if s < 0 else u
        g0, g1 = GABLE
        x = lambda u: g0 + .004 + (g1 - g0 - .008) * (u / w + .5)
        p = [at(m(-w / 2), s * d / 2 * -1, 0), at(m(w / 2), -s * d / 2, 0), at(m(w / 2), -s * d / 2, h), at(0, -s * d / 2, h + rise), at(m(-w / 2), -s * d / 2, h)]
        if s < 0:
            pass
        b.face(f"front__{part}", p, [(x(-w / 2), 1), (x(w / 2), 1), (x(w / 2), 1 - TALL), (x(0), .0), (x(-w / 2), 1 - TALL)], [low, low, high, high, high])
        l0, l1 = LONG
        k = min(d / 9.0, 1.0)
        side = [at(s * w / 2, -s * d / 2, 0), at(s * w / 2, s * d / 2, 0), at(s * w / 2, s * d / 2, h), at(s * w / 2, -s * d / 2, h)]
        b.face(f"front__{part}", side, [(l0, 1), (l0 + (l1 - l0) * k, 1), (l0 + (l1 - l0) * k, .0), (l0, .0)], [low, low, high, high])
        e, out = .45, .4
        run = np.hypot(w / 2, rise)
        down = rise / (w / 2) * e
        q = [at(s * (w / 2 + e), -s * (d / 2 + out), h - down), at(s * (w / 2 + e), s * (d / 2 + out), h - down), at(0, s * (d / 2 + out), h + rise + .06), at(0, -s * (d / 2 + out), h + rise + .06)]
        ln, wd = (run + e * run / (w / 2)) / 1.32, (d + 2 * out) / 1.4
        b.face(f"roof__{part}", q, [(0, ln), (wd, ln), (wd, 0), (0, 0)], roof)
    c = at(w * .16, d * .22, h + rise * .45)
    for i in range(4):                                     # 굴뚝
        t = np.array([(-.35, -.35), (.35, -.35), (.35, .35), (-.35, .35), (-.35, -.35)])[i:i + 2]
        p = [c + U * t[0][0] + V * t[0][1], c + U * t[1][0] + V * t[1][1], c + U * t[1][0] + V * t[1][1] + Z * (rise * .75), c + U * t[0][0] + V * t[0][1] + Z * (rise * .75)]
        b.face(f"stone__{part}", p, [(0, .8), (.3, .8), (.3, 0), (0, 0)], (.8, .74, .7))


def wall(b, part, p, q, z0, z1, thick=1.5, tooth=True, tile=2.3, color=(1, 1, 1)):
    p, q = np.array([*p, 0.]), np.array([*q, 0.])
    w = np.linalg.norm(q - p)
    U = (q - p) / w
    N = np.cross(U, Z)
    for a, u, out in ((p, U, 0), (q - N * thick, -U, 0)):
        b.face(f"stone__{part}", [a + Z * z0, a + u * w + Z * z0, a + u * w + Z * z1, a + Z * z1], [(0, 0), (w / tile, 0), (w / tile, -(z1 - z0) / tile), (0, -(z1 - z0) / tile)], [np.array(color) * .75] * 2 + [color] * 2)
    b.face(f"stone__{part}", [p + Z * z1, p + U * w + Z * z1, p + U * w - N * thick + Z * z1, p - N * thick + Z * z1], [(0, 0), (w / tile, 0), (w / tile, 1), (0, 1)], color)
    if tooth:
        n = max(2, int(w / 2.2))
        for i in range(n):
            a = p + U * w * (i + .2) / n
            s = w / n * .56
            f = [a + Z * z1, a + U * s + Z * z1, a + U * s + Z * (z1 + 1.2), a + Z * (z1 + 1.2)]
            b.face(f"stone__{part}", f, [(0, 0), (s / tile, 0), (s / tile, -.5), (0, -.5)], color)
            b.face(f"stone__{part}", [v - N * .6 for v in f[::-1]], [(0, 0), (s / tile, 0), (s / tile, -.5), (0, -.5)], color)
            b.face(f"stone__{part}", [f[3], f[2], f[2] - N * .6, f[3] - N * .6], [(0, 0), (.4, 0), (.4, .2), (0, .2)], color)


def tower(b, part, x, y, r, z0, z1, roof, n=16, tile=2.3, slate=(1, 1, 1), color=(1, 1, 1)):
    b.tube(f"stone__{part}", x, y, [(r * 1.05, z0), (r, z0 + (z1 - z0) * .4), (r, z1 - 1.0), (r + .42, z1 - .25), (r + .42, z1 + .9), (r - .1, z1 + .9)], color, n, tile)
    k = max(8, int(2 * np.pi * r / 1.5))
    for i in range(k):                                     # 이 빠진 난간과, 그것을 받치는 까치발
        t = 2 * np.pi * i / k
        R, T = np.array([np.cos(t), np.sin(t), 0]), np.array([-np.sin(t), np.cos(t), 0])
        c = np.array([x, y, 0]) + R * (r + .47)
        for w, lo, hi, shade in ((.42, z1 + .8, z1 + 1.75, .95), (.16, z1 - 1.15, z1 - .2, .55)):
            f = [c - T * w + Z * lo, c + T * w + Z * lo, c + T * w + Z * hi, c - T * w + Z * hi]
            b.face(f"stone__{part}", f, [(0, 0), (.35, 0), (.35, -.4), (0, -.4)], np.array(color) * shade, R)
        q = [f_ for f_ in (c - T * .42 + Z * (z1 + 1.75), c + T * .42 + Z * (z1 + 1.75), c + T * .42 - R * .8 + Z * (z1 + 1.75), c - T * .42 - R * .8 + Z * (z1 + 1.75))]
        b.face(f"stone__{part}", q, [(0, 0), (.3, 0), (.3, .3), (0, .3)], color, Z)
    if roof:
        b.tube(f"roof__{part}", x, y, [(r + .3, z1 + .2), (r * .72, z1 + .5 + roof * .30), (r * .45, z1 + .5 + roof * .58), (.03, z1 + .5 + roof)], slate, n, 1.4)


def window(b, part, c, U, w, h, N):
    U, N = np.array(U, float), np.array(N, float)
    p = [c - U * w / 2, c + U * w / 2, c + U * w / 2 + Z * h, c - U * w / 2 + Z * h]
    b.face(f"pane__{part}", [q + N * .06 for q in p], [(0, 1), (1, 1), (1, 0), (0, 0)], (1, 1, 1), N)


def model():
    import houses
    import town as C
    import town_plan as T
    from geo import fbm
    b = Heap()
    rng = np.random.default_rng(7)
    slate = np.array(C.SLATE)
    # ---- 성
    ox, oy = T.CASTLE
    base = 12.4
    warm = np.array((1.06, 1.03, .98))
    r2 = np.random.default_rng(2)
    for i, (x, y, r, h, roof) in enumerate(C.TOWERS):
        x, y = x + ox, y + oy + 3
        tower(b, "castle", x, y, r, 1, base + h, roof, 20, 3.0, slate, warm * (.92 + .1 * (i % 3)))
        for j in range(int(h / 5)):
            t = -np.pi / 2 + r2.uniform(-.8, .8)
            window(b, "castle", np.array([x + np.cos(t) * r, y + np.sin(t) * r, base + h * .15 + j * 5.2 - 2]), [-np.sin(t), np.cos(t), 0], .62, 1.9, [np.cos(t), np.sin(t), 0])
    for x0, x1, y0, top in C.KEEPS:
        z1 = base + top
        wall(b, "castle", (ox + x0, oy + y0), (ox + x1, oy + y0), 1, z1, 2.6, True, 3.0, warm)
        for u in np.arange(2.6, x1 - x0 - 1.5, 3.4):
            for v in ((9.5, 15.5) if top < 18 else (15.5, 21.5, 26.5)):
                if v < z1 - 3:
                    window(b, "castle", np.array([ox + x0 + u, oy + y0, v]), [1, 0, 0], .8, 2.2, [0, -1, 0])
    # ---- 성문과 성벽
    x0, x1, y0, y1 = T.WALLS
    gx, (g0, g1) = T.AXIS, T.GATE
    z = float(T.profile(g0))
    for s in (-1, 1):
        tower(b, "town", gx + s * 5.6, g0 + .8, 3.0, z - 1, z + 12.5, 7.5, 16, 2.3, slate)
        for t in (-np.pi / 2 - .45, -np.pi / 2 + .45):                     # 활 쏘는 틈
            for v in (3.2, 7.6):
                window(b, "town", np.array([gx + s * 5.6 + np.cos(t) * 3.0, g0 + .8 + np.sin(t) * 3.0, z + v]), [-np.sin(t), np.cos(t), 0], .34, 1.5, [np.cos(t), np.sin(t), 0])
        wall(b, "town", (gx - 3.9 if s < 0 else gx + 2.15, g0), (gx - 2.15 if s < 0 else gx + 3.9, g0), z - .6, z + 9.2, 7.6, False)
    wall(b, "town", (gx - 2.15, g0), (gx + 2.15, g0), z + 4.3, z + 9.2, 7.6, True)
    b.face("stone__town", [[gx - 2.15, g0 + .7, z - .6], [gx + 2.15, g0 + .7, z - .6], [gx + 2.15, g0 + .7, z + 4.3], [gx - 2.15, g0 + .7, z + 4.3]], [(0, 0), (1, 0), (1, 1), (0, 1)], [(.10, .09, .09)] * 2 + [(.03, .03, .04)] * 2, [0, -1, 0])          # 문 안의 어둠
    for a, c in ((x0, gx - 8.6), (gx + 8.6, x1)):
        wall(b, "town", (a, y0), (c, y0), -4.9, 3.1)
    for x in (x0, gx - 35.6, gx + 35.6, x1):
        tower(b, "town", x, y0 + .4, 2.9, -5.6, 5.4, 5.6, 14, 2.3, slate)
    wall(b, "town", (x0, y1), (x0, y0), -4.9, 7.1)
    wall(b, "town", (x1, y0), (x1, y1), -4.9, 7.1)
    for x in (x0, x1):
        tower(b, "town", x, 214, 2.8, -5, 9.0, 5.4, 12, 2.3, slate)
    # ---- 거리의 집들(가까이 가기 전)
    paint = [(1, .93, .84), (1, .98, .95), (.93, .90, .98), (1.0, .88, .78), (.92, .97, .90), (1.05, 1.0, .86)]
    red = [(1, 1, 1), (.86, .84, .86), (1.08, .94, .86), (.80, .82, .90), (.96, 1.02, .94)]
    taken = []
    for i, (name, P, Q, depth, face, wallkind, floors, seen, shop) in enumerate(C.rows()):
        P, Q = np.array(P, float), np.array(Q, float)
        w = np.linalg.norm(Q - P)
        U = (Q - P) / w
        n = np.array([U[1], -U[0]])
        mid = (P + Q) / 2 - n * depth / 2
        h = 2.6 + 2.65 * (floors - 1)
        yaw = np.arctan2(U[1], U[0])
        ground = float(T.profile(mid[1]))
        if face == "A":
            house(b, "town", mid, yaw, w, depth, h, w * .56, paint[i % 6], red[i % 5], ground)
        else:
            house(b, "town", mid, yaw + np.pi / 2, depth, w, h, depth * .56, paint[i % 6], red[i % 5], ground)
        taken.append((mid, U, n, w / 2, depth / 2))
    bell = (T.MARKET[0] - 2.35, 230.1)
    for a, c in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
        wall(b, "town", (bell[0] + a[0] * 2.3, bell[1] + a[1] * 2.3), (bell[0] + c[0] * 2.3, bell[1] + c[1] * 2.3), T.LOW, T.LOW + 17.5, 1, False)
    b.tube("roof__town", *bell, [(3.6, T.LOW + 19.5), (.05, T.LOW + 25.5)], slate, 4, 1.4)
    # ---- 거리 뒤로 이어지는 집들
    hall = [np.array([T.MARKET[0] - 4.5, 221.0]), np.array([0, 1.]), np.array([1., 0]), 6.5, 5]
    zone = [(T.MARKET[0] - .2, T.MARKET[1] + .2, T.MARKET[2] - .2, T.MARKET[3] + .2), (ox - 27, ox + 27, 243.5, 275), (T.LANE[0] - .5, -13, T.LANE[1] - .3, T.LANE[2] + .3), (bell[0] - 3, bell[0] + 3, 226.8, 233.4), (T.AXIS - 9.5, T.AXIS + 9.5, 160, 169.2), (T.MARKET[0] - 9.5, T.MARKET[0], 212, 229.5), (T.STAIRS[0] - .5, T.STAIRS[1] + .5, 236, 246)]
    rows, count = [], 0

    def corners(mid, U, n, a, c, grow=0.0):
        return np.array([mid + U * s * (a + grow) + n * t * (c + grow) for s in (-1, 0, 1) for t in (-1, 0, 1)])

    def free(mid, U, n, a, c):
        q = corners(mid, U, n, a, c, .15)
        if (q[:, 0] < x0 + 3.2).any() or (q[:, 0] > x1 - 3.2).any() or (q[:, 1] < y0 + 4).any() or (q[:, 1] > y1 - 3).any():
            return False
        if (np.abs(q[:, 0] - T.road_x(q[:, 1])) < T.STREET + .5)[q[:, 1] < 206].any():
            return False
        for a0, a1, b0, b1 in zone:
            if ((q[:, 0] > a0) & (q[:, 0] < a1) & (q[:, 1] > b0) & (q[:, 1] < b1)).any():
                return False
        for m2, U2, n2, a2, c2 in taken + rows:                     # 네모끼리의 분리축
            d = m2 - mid
            for ax in (U, n, U2, n2):
                if abs(d @ ax) > a * abs(U @ ax) + c * abs(n @ ax) + a2 * abs(U2 @ ax) + c2 * abs(n2 @ ax) + .05:
                    break
            else:
                return False
        return True
    for turn in range(3):
        for y in np.arange(y0 + 8, y1 - 4, 2.4 if turn else 8.8):
            for x in np.arange(x0 + 7, x1 - 6, 2.2 if turn else 7.6):
                w, d = rng.uniform(5.8, 7.2) * (.86 if turn == 2 else 1), rng.uniform(7.5, 10.5) * (.75 if turn else 1)
                yaw = rng.normal(0, .10) + (np.pi / 2 if (int(y // 18) + int(x // 26)) % 3 == 0 else 0)
                U, n = np.array([np.cos(yaw), np.sin(yaw)]), np.array([-np.sin(yaw), np.cos(yaw)])
                mid = np.array([x, y]) + rng.uniform(-.5, .5, 2)
                if not free(mid, U, n, w / 2, d / 2):
                    continue
                rows.append((mid, U, n, w / 2, d / 2))
                h = [5.3, 7.9, 7.9, 8.4][rng.integers(4)] + rng.uniform(-.3, .5)
                house(b, "back", mid, yaw, w, d, h, w * rng.uniform(.52, .62), np.array(paint[rng.integers(6)]) * rng.uniform(.8, 1.02), np.array(red[rng.integers(5)]) * rng.uniform(.85, 1.08), float(T.ground_at(*mid)), (.35, .95))
                count += 1
    print("뒤의 집", count)
    b.save(f"{GAME}/models/far.glb")


if __name__ == "__main__":
    front(*sys.argv[2:4]) if sys.argv[1] == "front" else model()
