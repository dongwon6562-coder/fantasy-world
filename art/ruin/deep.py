"""옛 유적의 더 깊은 곳. 푸른 돌이 있던 방의 동쪽 문 뒤로 계단이 열 걸음 넘게 내려가고, 그 끝에 돌지기의 홀이 있다.

/root/bv/bin/python art/ruin/deep.py   -> game/ruin/models/deep.glb, game/ruin/deep.json
방을 쌓는 함수는 ruin.py의 것을 쓴다. 조각 이름은 방의 이름이고, 게임은 방마다 켜고 끈다.
"""
import json
import os
import sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ruin as R
from ruin import A, glb, join, lathe, plane, put, quads, rock, spin, unit

GAME = R.GAME
TOP, D = R.F3, -20.0                    # 푸른 돌이 있던 방의 바닥, 깊은 방들의 바닥
MID = -113.8                            # 문과 계단의 가운데 z
FLIGHT = [(-26.4, -19.6), (-19.6, -12.8), (-12.8, -6.0)]
GUARD = (-6.0, 8.0, -118.6, -109.0)     # 빈 갑옷의 방
TRAP = (0.0, 2.0, -132.6, -118.6)       # 돌창 복도
BRAZ = (-6.0, 8.0, -144.0, -132.6)      # 화로의 방
CELL = (-11.4, -6.0, -140.8, -135.4)    # 무너진 돌 뒤의 작은 방
PASS = (8.0, 12.0, -139.3, -137.3)
BOSS = (12.0, 36.0, -149.3, -127.3)     # 돌지기의 홀
HOARD = (30.6, 36.0, -154.4, -149.3)    # 보물이 있는 방
SPRING, RISE = 5.0, 3.2
R.S.clear(); R.SOLID.clear()
R.g = g = np.random.default_rng(404)
BIG = {"boss": 1.55, "guard": 1.2, "braz": 1.2}
_masonry = R.masonry


def masonry(piece, at, U, V, course=.42, length=.85, *a, **k):
    m = BIG.get(piece, 1.0); return _masonry(piece, at, U, V, course * m, length * m, *a, **k)


R.masonry, R.BARE = masonry, 0.0
crystals, lamps = [], []


def stairs():
    drop = (TOP - D) / 3
    for i, (x0, x1) in enumerate(FLIGHT):
        hi, lo = TOP - i * drop, TOP - (i + 1) * drop
        piece = f"down{i}"
        R.room(piece, x0, x1, MID - 1.3, MID + 1.3, lo, hi + 2.75, [("w", MID - .9, MID + .9, hi + 2.1, hi), ("e", MID - .9, MID + .9, lo + 2.1, lo)], holes=.02)
        n, a, b = 14, x0 + 1.0, x1 - .6
        run, rise = (b - a) / n, drop / n
        put(piece, "stone", rock(A((x0 + a) / 2, hi - .2, MID), (a - x0 + .02, .4, 2.6), wear=.03, rough=.006, moss=.1))
        ao = R.nook((x0, x1, lo, hi + 3, MID - 1.3, MID + 1.3))
        for k in range(n):
            y, x = hi - (k + 1) * rise, a + k * run
            cut = MID + g.normal(0, .3)
            for q0, q1 in ((MID - 1.3, cut), (cut, MID + 1.3)):
                put(piece, "stone", rock(A(x + run / 2 + .03, y - rise * .4 + g.normal(0, .004), (q0 + q1) / 2), (run + .07, rise * 1.8, q1 - q0 - .008), spin(0, g.normal(0, .006), g.normal(0, .006)), wear=.03, rough=.006, moss=.1, faces=(1, 3), ao=lambda v, n_, x=x, y=y: ao(v, n_) * np.where(n_[:, 1] > .5, np.clip(.45 + 1.9 * np.clip(v[:, 0] - x, 0, .3), .4, 1), .75)))
        R.SOLID.append([(x0 + a) / 2, hi - .25, MID, a - x0, .5, 2.6, 0.0, 0.0])
        R.ramp_x(a - .02, hi + .02, b, lo, MID - 1.3, MID + 1.3)
    cluster("down1", (-13.4, D + (TOP - D) / 3, MID + 1.2), (0, 1, -.5), .55, 9, 2)


def cluster(piece, at, way, size, count, seed, lamp=0.0):
    """푸른 돌의 무리. 여섯모 기둥이 한 자리에서 비스듬히 뻗는다"""
    q = np.random.default_rng(seed); at = A(*at); way = unit(A(*way)); parts = []
    for i in range(count):
        d = unit(way + q.normal(0, .42, 3)); long = size * q.uniform(.35, 1.0) * (1.25 if i == 0 else 1); r = long * q.uniform(.10, .17); s = unit(np.cross(d, A(.3, .2, 1))); u = np.cross(d, s); a = np.arange(7) * np.pi / 3 + q.random(); o = at + (s * q.normal(0, .3) + u * q.normal(0, .3)) * size * .5 - d * .06
        ring = np.cos(a)[:, None] * s + np.sin(a)[:, None] * u; tip = o + d * long + (s * q.normal(0, .3) + u * q.normal(0, .3)) * r
        for k in range(6):
            n = unit(ring[k] + ring[k + 1]); quad = np.array([o + ring[k] * r, o + ring[k + 1] * r, o + ring[k + 1] * r * .9 + d * long * .80, o + ring[k] * r * .9 + d * long * .80]); c = np.ones((4, 4)); c[:, 0] = (.25, .25, .9, .9); c[:, 1] = q.uniform(.7, 1.1)
            parts.append(quads(quad, np.tile(n, (4, 1)), np.array([(0, 0), (1, 0), (1, 1), (0, 1)], float), c, [[0, 1, 2, 3]]))
            tri = np.array([quad[3], quad[2], tip, tip]); m = unit(n + d * .8); c = np.ones((4, 4)); c[:, 1] = q.uniform(.8, 1.2); parts.append(quads(tri, np.tile(m, (4, 1)), np.array([(0, 0), (1, 0), (.5, 1), (.5, 1)], float), c, [[0, 1, 2, 2]]))
    put(piece, "crystal", join(parts))
    for i in range(4): d = q.normal(0, .3, 3) * size; put(piece, "stone", rock(at + d * [1, .2, 1] + way * .02, np.full(3, size * q.uniform(.22, .42)), spin(q.uniform(0, 6), .3, .2), wear=.03, rough=.03, moss=.1))
    crystals.append([piece, *np.round(at + way * size * .55, 3).tolist(), size, lamp])


def pillar(x, z, high, broken=False):
    f = D
    put("boss", "stone", rock(A(x, f + .20, z), (1.9, .42, 1.9), wear=.06, moss=.15)); put("boss", "stone", lathe(A(x, f + .40, z), [(.86, 0), (.88, .12), (.72, .28)], 20, moss=.1)); y = .68; end = high - .9
    while y < end:
        h = min(g.uniform(.6, .9), end - y)
        if end - y - h < .3: h = end - y
        put("boss", "stone", lathe(A(x + g.normal(0, .012), f + y, z + g.normal(0, .012)), [(.63, 0), (.67, .035), (.67, h - .035), (.63, h)], 20, g.uniform(.76, 1.05), .1, .012)); y += h
        if broken and y > high * .45:
            put("boss", "stone", rock(A(x + .05, f + y + .12, z), (1.05, .42, .95), spin(.4, .16, .1), wear=.08, rough=.12, moss=.2)); break
    if not broken: put("boss", "stone", lathe(A(x, f + end, z), [(.66, 0), (.72, .10), (.95, .48), (.97, .56)], 20, moss=.1)); put("boss", "stone", rock(A(x, f + high - .10, z), (1.95, .50, 1.95), wear=.05, moss=.1))
    for turn in (0.0, .785): R.SOLID.append([x, f + y / 2, z, 1.36, y, 1.36, turn, 0.0])
    if broken:          # 쓰러진 토막들
        for k, (dx, dz, yaw) in enumerate(((-1.75, .7, .3), (-3.0, 1.35, .5))):
            q = lathe(A(0, 0, 0), [(0, -.55), (.63, -.55), (.67, -.5), (.67, .5), (.63, .55), (0, .55)], 18, .9, .2, .02); M = spin(yaw) @ spin(0, 0, np.pi / 2); put("boss", "stone", (q[0] @ M.T + A(x + dx, f + .60, z + dz), q[1], q[2], q[3] @ M.T, q[4])); R.SOLID.append([x + dx, f + .6, z + dz, 1.2, 1.2, 1.2, yaw, 0.0])


def carve(piece, middle, wide, normal, lift=.0):
    """소용돌이를 새긴 면"""
    n = 9; u, v = np.meshgrid(np.linspace(-.5, .5, n), np.linspace(-.5, .5, n)); w = A(*normal); s = np.cross(A(0, 1., 0), w); p = A(*middle) + s * (u.ravel() * wide)[:, None] + A(0, 1., 0) * (v.ravel() * wide * 1.5)[:, None] + w * lift; i = np.arange(n * n).reshape(n, n)
    put(piece, "carving", quads(p, np.tile(w, (n * n, 1)), np.stack([u.ravel() + .5, .5 - v.ravel()], -1), np.ones((n * n, 4)), np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)))


def rooms():
    x0, x1, z0, z1 = GUARD
    R.room("guard", x0, x1, z0, z1, D, D + 3.3, [("w", MID - .9, MID + .9, D + 2.1, D), ("n", .0, 2.0, D + 2.3, D)], vault=1.5, holes=.02, tiles=.85)
    stands = []
    for x, z, yaw in ((-3.4, z0 + .75, 0.0), (5.2, z0 + .75, 0.0), (-3.4, z1 - .75, np.pi), (1.0, z1 - .75, np.pi), (5.2, z1 - .75, np.pi)):
        put("guard", "stone", rock(A(x, D + .11, z), (1.5, .24, 1.3), wear=.04, moss=.1)); R.SOLID.append([x, D + .11, z, 1.5, .23, 1.3, 0.0, 0.0]); stands.append([x, D + .23, z, round(yaw, 3)])
        for s in (-1, 1): put("guard", "stone", rock(A(x + s * .92, D + 1.25, z - np.sign(z - (z0 + z1) / 2) * -.55), (.32, 2.5, .42), wear=.05, moss=.1))
        put("guard", "stone", rock(A(x, D + 2.66, z + np.sign(z - (z0 + z1) / 2) * .50), (2.3, .34, .5), wear=.05, moss=.1))
    R.scatter(-5.0, -110.0, 9, .5, .4, D, "guard", .1); R.scatter(7.2, -117.8, 8, .4, .4, D, "guard", .1); cluster("guard", (7.8, D + .02, MID + 1.0), (-.6, 1, 0), .9, 11, 5, 1.0)
    x0, x1, z0, z1 = TRAP
    R.room("trap", x0, x1, z0, z1, D, D + 2.5, [("s", x0, x1, D + 2.3, D), ("n", x0, x1, D + 2.3, D)], holes=.03, tiles=.70)
    lances = []
    for k, z in enumerate((-121.2, -123.6, -125.4, -128.2, -130.2)):
        side = 1 if k % 2 else -1; lances.append([z, side])
        for y in (.45, .95, 1.45): put("trap", "stone", lathe(A(0, 0, 0), [(.055, 0), (.10, 0), (.105, .03), (.055, .035)], 10, .8, 0, .003) if False else ring_stone(A(1.0 + side * .985, D + y, z), -side))
    R.scatter(.4, -126.7, 5, .25, .25, D, "trap", .1); R.scatter(1.7, -122.4, 4, .2, .25, D, "trap", .1)
    x0, x1, z0, z1 = BRAZ
    R.room("braz", x0, x1, z0, z1, D, D + 3.3, [("s", .0, 2.0, D + 2.3, D), ("e", PASS[2], PASS[3], D + 2.4, D), ("w", -139.0, -137.4, D + 2.0, D)], vault=1.4, holes=.02, tiles=.85)
    R.scatter(-4.8, -143.0, 10, .5, .45, D, "braz", .1); R.scatter(6.9, -133.4, 8, .4, .4, D, "braz", .1); cluster("braz", (7.7, D + .02, -143.4), (-.7, 1, .5), .8, 10, 9, .8)
    R.room("cell", *CELL, D, D + 2.7, [("e", -139.0, -137.4, D + 1.9, D)], holes=.05); cluster("cell", (-11.0, D + .02, -140.2), (.8, 1, .7), .7, 9, 12, .7); R.scatter(-7.4, -136.2, 6, .3, .3, D, "cell", .1)
    put("cell", "stone", rock(A(-10.6, D + .25, -138.2), (.8, .5, 1.5), wear=.05, moss=.1)); R.SOLID.append([-10.6, D + .25, -138.2, .8, .5, 1.5, 0.0, 0.0])
    R.room("pass", *PASS, D, D + 2.7, [("w", PASS[2], PASS[3], D + 2.4, D), ("e", PASS[2], PASS[3], D + 2.4, D)], tiles=.70)
    return stands, lances


def ring_stone(m, side):
    """돌창이 나오는 구멍의 테"""
    q = lathe(A(0, 0, 0), [(.045, .012), (.05, .03), (.10, .03), (.115, 0)], 12, .85, 0, .003); M = spin(0, 0, -side * np.pi / 2); return q[0] @ M.T + m, q[1], q[2], q[3] @ M.T, q[4]


def boss():
    x0, x1, z0, z1 = BOSS; m = (z0 + z1) / 2
    R.room("boss", x0, x1, z0, z1, D, D + SPRING, [("w", PASS[2], PASS[3], D + 2.4, D), ("n", 32.6, 34.2, D + 2.2, D)], vault=RISE, holes=.015, tiles=.80)
    half = (z1 - z0) / 2; big = (half**2 + RISE**2) / (2 * RISE); high = SPRING + RISE - big + np.sqrt(big**2 - 36) - .02
    for i, x in enumerate((18.0, 24.0, 30.0)):
        for s in (-1, 1): pillar(x, m + s * 6, high, broken=(i, s) == (1, 1))
    for k, (a, h) in enumerate(((31.6, .22), (32.1, .44))): put_steps(a, x1, m, 4.4 - k * .5, h)
    R.SOLID.append([(31.6 + x1) / 2, D + .11, m, x1 - 31.6, .22, 8.8, 0.0, 0.0]); R.SOLID.append([(32.1 + x1) / 2, D + .22, m, x1 - 32.1, .44, 7.8, 0.0, 0.0])
    R.ramp_x(31.05, D, 32.12, D + .45, m - 3.9, m + 3.9)
    put("boss", "stone", rock(A(x1 - .10, D + 3.1, m), (.5, 5.6, 3.9), wear=.08, rough=.01, moss=.05, tone=.95)); carve("mural", (x1 - .36, D + 3.15, m), 3.2, (-1, 0, 0), .0)
    for x, z, w, s, q, l in ((13.0, z0 + .5, (.5, 1, .6), 1.3, 21, 1.0), (13.0, z1 - .5, (.5, 1, -.6), 1.1, 22, 0.0), (31.2, m - 5.6, (-.1, 1, .5), 1.0, 26, 1.1), (31.2, m + 5.6, (-.1, 1, -.5), .9, 27, 1.1), (24.0, z0 + .3, (0, 1, .7), 1.5, 23, 1.2), (24.6, z1 - .3, (0, 1, -.7), 1.2, 24, 1.0), (35.4, z1 - .7, (-.6, 1, -.7), 1.6, 25, 0.0), (35.6, z0 + 5.4, (-.7, 1, .1), .9, 26, 0.0)): cluster("boss", (x, D + .02, z), w, s, 14, q, l)
    for x, z, c in ((16.0, -146.5, 12), (21.0, -129.0, 12), (28.5, -148.0, 10), (33.8, -129.0, 9), (15.0, -131.2, 8)): R.scatter(x, z, c, .7, .55, D, "boss", .1)
    R.room("hoard", *HOARD, D, D + 2.7, [("s", 32.6, 34.2, D + 2.0, D)], vault=.4, holes=.02)
    put("hoard", "stone", rock(A(33.4, D + .22, -153.4), (2.0, .46, 1.0), wear=.04, moss=.05)); R.SOLID.append([33.4, D + .22, -153.4, 2.0, .46, 1.0, 0.0, 0.0])
    put("hoard", "stone", rock(A(30.86, D + 1.06, -151.8), (.36, 2.16, 1.36), wear=.05, rough=.006, moss=.1, tone=1.0)); R.SOLID.append([30.86, D + 1.06, -151.8, .4, 2.1, 1.4, 0.0, 0.0]); carve("back", (31.05, D + 1.16, -151.8), 1.02, (1, 0, 0)); cluster("hoard", (35.6, D + .02, -153.9), (-.7, 1, .7), .8, 10, 31, .8)


def put_steps(a, b, m, half, h):
    z = m - half
    while z < m + half - .01:
        w = min(g.uniform(.9, 1.5), m + half - z); w = m + half - z if m + half - z - w < .5 else w; put("boss", "stone", rock(A(a + .28, D + h - .11, z + w / 2), (.56, .23, w - .01), wear=.035, rough=.008, moss=.1)); z += w
    for s in (-1, 1): put("boss", "stone", rock(A((a + b) / 2 + .25, D + h - .11, m + s * (half - .2)), (b - a - .5, .23, .4), wear=.035, rough=.008, moss=.1))
    _masonry("boss", plane((a + .5, D + h, m - half + .3), (1, 0, 0), (0, 0, 1), (0, 1, 0)), (0, b - a - .5), (0, 2 * half - .6), 1.0, 1.4, out=.006, ao=lambda v, n: np.ones(len(v)), moss=.1)


def loose():
    """따로 움직이는 것. 저마다 제 가운데(문은 아래 가운데)가 원점이다"""
    out = {}
    R.masonry = _masonry
    put("slab", "stone", rock(A(0, 1.06, 0), (.30, 2.12, 1.86), wear=.03, rough=.006, moss=.05, tone=.95)); carve("slab", (-.155, 1.10, 0), 1.25, (-1, 0, 0)); put("slab", "stone", lathe_x(A(-.17, 1.13, 0), [(.10, -.03), (.115, .015), (.085, .03), (.070, .0), (0, -.02)]))
    for i in range(9): z = -.92 + i * .23; put("grate", "iron", R.tube([(0, 0, z), (0, 1.2, z), (0, 2.42, z)], .026, .026, 7, i)); put("grate", "iron", lathe(A(0, -.0, z), [(0, -.05), (.03, .02), (.028, .06)], 8, 1, 0, 0))
    for y in (.5, 1.25, 2.0): put("grate", "iron", R.tube([(0, y, -1.0), (0, y, 0), (0, y, 1.0)], .022, .022, 7, int(y * 10)))
    put("lance", "stone", lathe_x(A(0, 0, 0), [(.034, -.9), (.034, .55), (.050, .60), (.044, .70), (.0, 1.0)], 9)); put("plate", "stone", rock(A(0, -.03, 0), (1.55, .10, .85), wear=.035, rough=.006, moss=0, tone=1.12))
    spots = [(-138.75, .25, .62), (-138.15, .22, .60), (-137.65, .26, .52), (-138.5, .68, .56), (-137.85, .70, .58), (-138.8, 1.05, .46), (-138.2, 1.12, .52), (-137.7, 1.18, .44), (-138.45, 1.52, .44), (-137.95, 1.58, .42), (-138.75, 1.75, .34)]; clog = []
    for i, (z, y, s) in enumerate(spots): put(f"block{i}", "stone", rock(A(0, 0, 0), (s * g.uniform(.8, 1.1), s * .85, s * g.uniform(1.0, 1.3)), wear=.05, rough=.045, moss=.1)); clog.append([round(-6.25 + g.normal(0, .08), 3), round(D + y, 3), z, round(g.uniform(0, 6.3), 2), round(g.normal(0, .2), 2)])
    out["clog"] = clog; return out


def lathe_x(m, rings, n=18):
    """+x를 보게 눕힌 돌려 깎은 돌. rings의 높이는 -x 쪽으로 나온 정도"""
    q = lathe(A(0, 0, 0), rings, n, .95, 0, .002); M = spin(0, 0, np.pi / 2); return q[0] @ M.T + m, q[1], q[2], q[3] @ M.T, q[4]


def model():
    stairs(); stands, lances = rooms(); boss(); more = loose(); m = glb.Model(); total = {}
    for (piece, surface), parts in R.S.items(): v, t, uv, n, c = join(parts); m.add(f"{piece}__{surface}", v, t, uv, n, c); total[piece.rstrip("0123456789")] = total.get(piece.rstrip("0123456789"), 0) + len(t)
    m.save(f"{GAME}/models/deep.glb"); print(total, sum(total.values()), "solid", len(R.SOLID))
    json.dump(dict(solid=[[round(float(q), 3) for q in k] for k in R.SOLID], floor=D, top=TOP, stands=stands, lances=lances, crystals=crystals, **more), open(f"{GAME}/deep.json", "w"), separators=(",", ":"))


if __name__ == "__main__": model()
