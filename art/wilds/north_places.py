"""북쪽 산지(north.py)에 사람이 세운 것들. 짓는 법은 places.py와 같다. 앞은 +z.

/root/bv/bin/python art/wilds/north_places.py [조각 ...]   -> game/wilds/models/north.glb
조각: minehouse, minehigh 광산 마을의 집(돌 아래층, 검게 탄 널), smelter 쇠를 녹이는 화덕, headframe 갱도 위의 도르래 틀, orecart 광차, adit 산비탈에 난 갱도 어귀, chalet, chalethigh 구름 목장의 통나무집, cheesehut 치즈를 익히는 돌집,
     sway 협곡의 흔들다리(x를 따라 -23에서 23), fort 무너진 산성, keep 산성의 부서진 탑, henge 선돌, spire 외딴 탑, den 늑대굴
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from south_places import *              # noqa: F403,E402
from places import round_, pierced, pile, planked, boards, chimney, face, footing, window, door, bar, Side, block, block as cut          # noqa: E402,F401


def gables(name, X, Z, y1, ridge, g, surface):
    for e in (-1, 1):
        s = Side((e * X, e * Z), (e * X, -e * Z), (e, 0))
        planked(name, s, y1 - .05, ridge, g, top=lambda t: y1 + (ridge - y1) * (1 - abs(2 * t - 1)), surface=surface)
        for k in (-1, 1):
            bar(name, s, s.L / 2 + k * s.L * .5, y1, s.L / 2, ridge - .05, .22, .13, 7 + k, .45, off=.07)
        bar(name, s, 0, y1, s.L, y1, .24, .15, 5, .45, off=.05)
        if ridge - y1 > 1.8:
            window(name, s, s.L / 2, .32, y1 + .55, y1 + 1.2, g, False)


def weights(name, X, Z, y1, ridge, g, n=9):
    """바람에 날리지 않게 지붕에 눌러 놓은 돌과 가로대"""
    for s in (-1, 1):
        for f in (.42, .80):
            z, y = s * (Z + .5) * f, ridge - (ridge - y1) * (Z + .5) / Z * f + .13
            put(name, "driftwood", log((-X - .3, y, z), (X + .3, y, z), .055, int(f * 9 + s), sides=7)[0], tone=.6)
            for i in range(n):
                q = g.uniform(.20, .36)
                put(name, "rock", turn(stone((q * 1.3, q * .7, q), int(g.integers(999)), sub=2), g.uniform(0, 3), (-X + (i + .5 + g.uniform(-.3, .3)) * 2 * X / n, y + .10, z - s * .10)), tone=g.uniform(.5, .95))


def minery(name, X, Z, seed, high, upper, entry, stack, spots, pitch=1.1):
    """광산 마을의 집: 막돌로 쌓은 아래층, 그을린 널 위층, 돌을 눌러 놓은 가파른 지붕"""
    g = np.random.default_rng(seed)
    y0, y1 = .35, .35 + high
    for i, s in enumerate(sides(X, Z)):
        holes = [(s.L / 2 + q, .36, y0 + .9, y0 + 1.7) for q in spots[i]]
        face(name, "wall", s.a, s.b, -1.8, y1, s.out, 2.3, .72, seed + i, rough=.07)
        for q in holes:
            window(name, s, q[0], q[1], q[2], q[3], g, i < 2)
        for y in np.arange(-.3, y1, .38):          # 모서리 돌
            put(name, "rock", turn(block((.62, .37, .62), int(g.integers(9999)), sub=2), g.normal(0, .05), s.at(0, y + .1, -.10)), tone=g.uniform(.45, .85))
        bar(name, s, 0, y1 - .02, s.L, y1 - .02, .26, .20, i, .4, off=.03)
    door(name, sides(X, Z)[0], X + entry, .52, y0 + 2.0, g, lo=y0)
    put(name, "rock", turn(block((1.8, .22, 1.1), seed, sub=3), .03, (entry, y0 - .3, Z + .65)), tone=.7)
    if upper:
        for i, s in enumerate(sides(X + .16, Z + .16)):
            n = max(2, round(s.L / 2.9)); holes = [((k + .5) / n * s.L, .38, y1 + .65, y1 + 1.5) for k in range(n)]
            planked(name, s, y1, y1 + upper, g, holes=holes, surface="timber")
            for q in holes:
                window(name, s, q[0], q[1], q[2], q[3], g, i < 2)
            for x in np.linspace(.1, s.L - .1, n + 1):
                bar(name, s, x, y1, x, y1 + upper, .2, .13, int(x * 7), .4, off=.06)
        X, Z = X + .16, Z + .16
    top = y1 + upper; ridge = top + Z * pitch
    gables(name, X, Z, top, ridge, g, "timber")
    boards(name, X, Z, top + .03, ridge + .03, g, surface="shingle", row=.36, over=.6, gable=.5)
    weights(name, X, Z, top, ridge, g)
    chimney(name, stack[0], stack[1], top - .3, ridge + .9, g, .85, .85)
    pile(name, (-X * .55, 0, -Z - .75), 14)
    solid(name, (0, (top - 1.8) / 2, 0), (2 * X + .1, top + 1.8, 2 * Z + .1))
    for s in (-1, 1):
        solid(name, (0, (top + ridge) / 2, s * Z * .35), (2 * X, ridge - top, Z * .8))


def minehouse():
    minery("minehouse", 3.9, 2.8, 401, 2.5, 0, -.7, (2.2, -.4), ((1.9,), (-1.4, 1.5), (.2,), ()))


def minehigh():
    minery("minehigh", 4.5, 3.2, 402, 2.6, 2.2, .9, (-2.7, .4), ((-2.6, 3.2), (-2.4, 1.8), (-.4,), (.5,)))


def smelter():
    """쇠를 녹이는 큰 화덕: 비스듬히 좁아지는 돌탑, 아궁이의 붉은 불, 숯과 쇠똥 더미"""
    g = np.random.default_rng(403)
    y, R = -.8, 2.7
    while y < 7.6:
        f = np.clip(y / 7.6, 0, 1); r = R * (1 - .52 * f ** .8); h = g.uniform(.34, .46); n = max(int(r * TAU / .72), 8)
        for i in range(n):
            q = (i + .5 * (int(y * 9) % 2)) / n * TAU; a = np.angle(np.exp(1j * (q - np.pi / 2)))
            if abs(a) < .30 and -.1 < y < 1.25:
                continue
            put("smelter", "rock", turn(block((TAU * r / n * 1.04, h * 1.05, .6), int(g.integers(9999)), sub=2), -q + np.pi / 2, (np.cos(q) * r, y + h / 2, np.sin(q) * r)), tone=g.uniform(.30, .75) * (1 - .35 * f))
        y += h * .96
    ring("smelter", "rock", (0, 7.5, 0), [(1.55, 0), (1.62, .18), (1.5, .3), (1.05, .28), (1.0, -.6)], 22, .5)
    ring("smelter", "dark", (0, 7.0, 0), [(1.08, 0), (0, .02)], 14, .1)
    ring("smelter", "dark", (0, 0, 0), [(2.2, -.5), (2.05, 1.4), (1.5, 4.5), (1.0, 6.9)], 20, .12)
    skin("smelter", "ember", np.array([[(-.7, .02, 2.32), (-.7, 1.25, 2.12)], [(.7, .02, 2.32), (.7, 1.25, 2.12)]], float), 1.0, out=np.array([0, 0, 1.]), tone=1, uv=np.array([[[0, 1.], [0, 0]], [[1, 1], [1, 0]]]))
    put("smelter", "rock", turn(block((2.1, .42, .9), 5, sub=3), 0, (0, 1.45, 2.42)), tone=.6)
    put("smelter", "dark", turn(block((.5, .16, 2.0), 6, sub=2), 0, (0, .03, 3.4)), tone=.3)          # 쇳물이 흐르는 홈
    for s in (-1, 1):          # 풀무
        put("smelter", "timber", beam((s * 3.1, .9, -.2), (s * 4.7, .9, -.2), 1.1, .12, 3), tone=.45); put("smelter", "timber", beam((s * 3.1, 1.0, -.2), (s * 4.7, 1.75, -.2), 1.1, .12, 4), tone=.5)
        u, w = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 5), indexing="ij")
        for e in (-1, 1):
            skin("smelter", "canvas", np.stack([s * (3.15 + 1.5 * u), .95 + w * .78 * u + .03 * np.sin(w * 12), -.2 + e * (.52 - .10 * np.sin(w * np.pi))], -1), .8, out=np.array([0, 0, e]), tone=.35)
        for z in (-.6, .2):
            put("smelter", "timber", log((s * 4.4, -.4, z), (s * 4.4, .9, z), .08, 3, sides=7)[0], tone=.5)
        put("smelter", "iron", log((s * 2.2, .55, -.2), (s * 3.2, .9, -.2), .09, 3, sides=8)[0], tone=.7)
        solid("smelter", (s * 3.9, .8, -.2), (1.8, 2, 1.2))
    for i in range(130):          # 숯과 쇠똥
        k = i % 2; q, r = g.uniform(0, TAU), 1.5 * np.sqrt(g.random()); s = g.uniform(.14, .34)
        put("smelter", "dark" if k else "rock", turn(block((s * 1.3, s, s), i % 23, sub=1), g.uniform(0, 3), ((-4.3, 4.4)[k] + np.cos(q) * r, max(.0, .85 - r * .55), 3.2 + np.sin(q) * r)), tone=g.uniform(.15, .5))
    for i in range(8):          # 쇳덩이
        put("smelter", "iron", turn(cut((.62, .14, .2), i, sub=2), .1 * (i % 3), (1.9 + .02 * i, .1 + .15 * (i // 2), 4.3 + .26 * (i % 2))), tone=.9)
    solid("smelter", (0, 3, 0), (4.6, 9, 4.6)), solid("smelter", (0, 3, 0), (4.6, 9, 4.6), np.pi / 4)


def headframe():
    """갱도 위의 높은 도르래 틀과 비탈진 지붕"""
    g = np.random.default_rng(404)
    for x in (-1, 1):
        for z in (-1, 1):
            put("headframe", "timber", beam((x * 2.1, -.8, z * 1.7), (x * .9, 8.6, z * .8), .30, .30, int(x + z * 2)), tone=.5)
            solid("headframe", (x * 1.85, 1.5, z * 1.5), (.45, 5, .45))
        put("headframe", "timber", beam((x * 2.6, -.8, -5.4), (x * .85, 8.3, -.6), .28, .28, 7), tone=.5)
    for y, a, b in ((2.4, 1.78, 1.45), (4.8, 1.46, 1.22), (7.0, 1.17, .98), (8.5, .95, .84)):
        for s in (-1, 1):
            put("headframe", "timber", beam((-a - .2, y, s * b), (a + .2, y, s * b), .2, .22, int(y)), tone=.5); put("headframe", "timber", beam((s * a, y, -b - .2), (s * a, y, b + .2), .2, .22, int(y) + 3), tone=.5)
    for y0, y1, a0, a1, b in ((.2, 2.4, 2.0, 1.78, 1.6), (2.4, 4.8, 1.78, 1.46, 1.32), (4.8, 7.0, 1.46, 1.17, 1.1)):
        for s in (-1, 1):
            put("headframe", "timber", beam((-a0, y0, s * b), (a1, y1, s * b), .16, .10, 5), tone=.45); put("headframe", "timber", beam((a0, y0, s * b), (-a1, y1, s * b), .16, .10, 6), tone=.45)
    for x in (-.34, .34):          # 도르래
        a = np.linspace(0, TAU, 25)
        for i in range(24):
            put("headframe", "iron", beam((x, 9.3 + np.cos(a[i]) * 1.05, np.sin(a[i]) * 1.05), (x, 9.3 + np.cos(a[i + 1]) * 1.05, np.sin(a[i + 1]) * 1.05), .09, .12, i, up=(1., 0, 0), wear=0), tone=.8)
        for i in range(0, 24, 4):
            put("headframe", "iron", beam((x, 9.3, 0), (x, 9.3 + np.cos(a[i]) * 1.02, np.sin(a[i]) * 1.02), .05, .05, i, up=(1., 0, 0), wear=0), tone=.7)
        put("headframe", "sack", log((x, 10.3, .1), (x * .8, .2, .2), .022, 3, sides=5, ends=False)[0], tone=.4); put("headframe", "sack", log((x, 10.1, -.5), (x, 1.0, -7.4), .022, 4, sides=5, ends=False)[0], tone=.4)
    put("headframe", "iron", log((-.9, 9.3, 0), (.9, 9.3, 0), .08, 3, sides=8)[0], tone=.8)
    for s in (-1, 1):
        for j in range(5):
            f0, f1 = j / 5, (j + 1.15) / 5
            for i in range(11):
                put("headframe", "shingle", beam((s * 1.9 * f0, 11.7 - 1.5 * f0, -1.5 + i * .28), (s * 1.9 * f1, 11.7 - 1.5 * f1, -1.5 + i * .28), .27, .03, i * 3 + j, up=UP), tone=g.uniform(.4, .85))
        put("headframe", "timber", beam((s * .9, 8.5, -.8), (s * .9, 11.0, -.8), .16, .16, 3), tone=.5); put("headframe", "timber", beam((s * .9, 8.5, .8), (s * .9, 11.0, .8), .16, .16, 4), tone=.5)
    for i in range(26):          # 갱도를 두른 돌
        q = i / 26 * TAU
        put("headframe", "rock", turn(block((.42, .7, .4), i, sub=2), -q, (np.cos(q) * 1.2, .15, np.sin(q) * 1.05)), tone=g.uniform(.45, .9))
    skin("headframe", "dark", np.array([[(-1, .12, -1), (-1, .12, 1)], [(1, .12, -1), (1, .12, 1)]], float), out=UP, tone=.05)
    solid("headframe", (0, .3, 0), (2.7, 1.1, 2.4))
    put("headframe", "timber", log((-1.3, 1.0, -7.5), (1.3, 1.0, -7.5), .42, 3, sides=14)[0], tone=.55)          # 감는 통
    for x in (-1.45, 1.45):
        put("headframe", "timber", beam((x, -.6, -7.5), (x, 1.5, -7.5), .3, .3, 3), tone=.5)
        for i in range(6):
            q = i / 6 * TAU; put("headframe", "driftwood", log((x * 1.2, 1.0, -7.5), (x * 1.2, 1.0 + np.cos(q) * 1.0, -7.5 + np.sin(q) * 1.0), .04, i, sides=6)[0], tone=.6)
    solid("headframe", (0, .7, -7.5), (3.6, 1.8, 1.2))


def cartbody(name, at, g):
    x, z = at
    for s in (-1, 1):
        put(name, "driftwood", turn(cut((1.5, .62, .07), 5 + s, sub=2), 0, (x, .78, z + s * .47)), tone=.5); put(name, "driftwood", turn(cut((.07, .62, .92), 8 + s, sub=2), 0, (x + s * .74, .78, z)), tone=.55)
        for e in (-1, 1):
            ring(name, "iron", (x + e * .48, .24, z + s * .42), [(0, -.03), (.20, -.03), (.20, .02), (.25, .02), (.25, .04), (0, .05)], 14, .6, 2)
        for y in (.55, 1.0):
            put(name, "iron", beam((x - .76, y, z + s * .515), (x + .76, y, z + s * .515), .02, .06, 3, wear=0), tone=.7)
    put(name, "timber", turn(cut((1.5, .12, .96), 3, sub=2), 0, (x, .44, z)), tone=.4)
    for i in range(34):
        s = g.uniform(.13, .27); put(name, "rock" if i % 5 else "iron", turn(stone((s * 1.2, s, s), i % 11, sub=1), g.uniform(0, 3), (x + g.uniform(-.58, .58), .98 + g.uniform(-.05, .16), z + g.uniform(-.32, .32))), tone=g.uniform(.4, 1))


def orecart():
    g = np.random.default_rng(405)
    for s in (-1, 1):
        put("orecart", "iron", beam((-3.2, .03, s * .42), (3.2, .03, s * .42), .06, .05, 3, wear=0), tone=.6)
    for i in range(9):
        put("orecart", "timber", beam((-3.0 + i * .75, -.04, -.75), (-3.0 + i * .75, -.04, .75), .1, .2, i), tone=g.uniform(.35, .6))
    cartbody("orecart", (.3, 0), g); solid("orecart", (.3, .6, 0), (1.6, 1.3, 1.1))


def crag(size, seed, yaw, at):
    """모난 큰 바위: 둥근 돌을 여러 평면으로 깎고 켜를 낸다"""
    v, *rest = stone(size, seed, sub=5 if max(size) > 1.5 else 3)
    g = np.random.default_rng(seed); s = np.array(size) / 2; p = v / s
    for _ in range(26):
        n = g.normal(size=3); n /= np.linalg.norm(n); over = np.maximum(p @ n - g.uniform(.62, .86), 0); p -= over[:, None] * n * .94
    p *= 1 + .05 * fbm(p[:, 0] * 3 + seed, p[:, 1] * 5 + p[:, 2] * 3, seed, 4)[:, None]
    v = p * s * 1.12; t = rest[0]; n = np.zeros_like(v); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    if (f * v[t].mean(1)).sum() < 0:
        f = -f
    for i in range(3):
        np.add.at(n, t[:, i], f)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; out = [v] + list(rest)
    for i, q in enumerate(out[1:], 1):
        if getattr(q, "shape", None) == v.shape and q.dtype.kind == "f":
            out[i] = n
    return turn(tuple(out), yaw, at)


def adit():
    """산비탈에 난 갱도 어귀. 굴은 -z로 들어간다. 통나무 문틀과 그 위의 돌, 레일과 광차"""
    g = np.random.default_rng(406)
    for k in range(6):
        z = -k * 1.15; t = .55 - .07 * k
        for s in (-1, 1):
            put("adit", "bark" if k else "timber", log((s * 1.45, -.5, z), (s * 1.18, 2.55, z), .17, k + s, sides=9)[0], tone=t + .1)
            put("adit", "wall", turn(block((.5, 3.4, 1.25), 30 + k, sub=3), 0, (s * 1.78, 1.2, z - .55)), tone=t)
        put("adit", "bark" if k else "timber", log((-1.65, 2.62, z), (1.65, 2.62, z), .19, k + 9, sides=9)[0], tone=t + .1)
        for i in range(7):
            put("adit", "driftwood", beam((-1.3 + i * .43, 2.84, z), (-1.3 + i * .43, 2.84, z - 1.2), .4, .05, i), tone=t)
    skin("adit", "dark", np.array([[(-1.7, -.2, -6.2), (-1.7, 3, -6.2)], [(1.7, -.2, -6.2), (1.7, 3, -6.2)]], float), out=np.array([0, 0, 1.]), tone=.05)
    skin("adit", "ground", np.array([[(-1.7, .02, -6.2), (-1.7, .02, 2.5)], [(1.7, .02, -6.2), (1.7, .02, 2.5)]], float), 1.4, out=UP, tone=.35)
    for i in range(64):          # 어귀를 둘러 쌓은 막돌
        q = g.uniform(.0, np.pi); r = g.uniform(2.1, 4.2); s = g.uniform(.6, 1.3) * (1 if r > 2.7 else .7)
        put("adit", "rock", crag((s * 1.25, s * .85, s * 1.1), i % 29, g.uniform(0, 3), (np.cos(q) * r, np.sin(q) * r * .86 + .2, -.5 - .25 * abs(r - 2.2) - g.uniform(0, .5))), tone=g.uniform(.45, .95))
    for s in (-1, 1):
        put("adit", "iron", beam((s * .42, .09, -6), (s * .42, .05, 2.6), .06, .05, 3, wear=0), tone=.6)
        solid("adit", (s * 2.4, 1.5, -2.6), (1.7, 5, 5.6))
        put("adit", "timber", log((s * 2.35, -.4, .7), (s * 1.3, 2.4, .1), .12, 3, sides=8)[0], tone=.5)
    for i in range(9):
        put("adit", "timber", beam((-.8, .0, -5.6 + i * .78), (.8, .0, -5.6 + i * .78), .16, .2, i), tone=g.uniform(.3, .6))
    solid("adit", (0, 1.4, -5.6), (3.4, 3.4, .5)); solid("adit", (0, 3.6, -2.6), (4.6, 1.4, 5.6))
    for s in (-1, 1):          # 어귀에 건 등
        ring("adit", "iron", (s * 1.05, 2.0, .28), [(.0, .22), (.09, .16), (.10, .14), (.03, .12)], 8, .6); ring("adit", "pane", (s * 1.05, 1.98, .28), [(.07, -.02), (.08, .14)], 8, .9); ring("adit", "iron", (s * 1.05, 1.92, .28), [(0, 0), (.10, .01), (.08, .04)], 8, .6)


def logwalls(name, X, Z, y0, y1, g, cuts):
    """가로로 쌓은 통나무 벽. 모서리에서 서로 엇걸려 끝이 나온다. cuts[i]: (가운데, 반폭, 아래, 위)"""
    r = .155
    for i, s in enumerate(sides(X, Z)):
        n = int((y1 - y0) / (2 * r * .95))
        face(name, "timber", s.a - s.out * .05, s.b - s.out * .05, y0, y1, s.out, 1.5, .3, i, dark=False)
        for k in range(n + 1):
            y = y0 + (k + (.0 if i < 2 else .5)) * 2 * r * .95 + r
            if y > y1 + r:
                continue
            spans = [(-.42, s.L + .42)]
            for q in cuts[i]:
                if q[2] - r * .6 < y < q[3] + r * .6:
                    spans = [w for a, b in spans for w in ((a, min(b, q[0] - q[1] - .03)), (max(a, q[0] + q[1] + .03), b)) if w[1] - w[0] > .15]
            for a, b in spans:
                put(name, "chalet", log(tuple(s.at(a, y, -.02)), tuple(s.at(b, y, -.02)), r * g.uniform(.94, 1.05), int(g.integers(9999)), sides=9)[0], tone=g.uniform(.6, 1))


def chaletry(name, X, Z, seed, floor, high, upper, pitch, entry, stack, spots, deck):
    """구름 목장의 통나무집: 높은 돌 밑동, 통나무 벽, 앞으로 길게 내민 낮은 지붕과 툇마루. 박공이 앞(+z)을 본다"""
    g = np.random.default_rng(seed)
    footing(name, X, Z, floor, g, -2.0)
    y0, y1 = floor, floor + high + upper
    cuts = []
    for i, s in enumerate(sides(X, Z)):
        q = [(s.L / 2 + v, .42, y0 + .8, y0 + 1.7) for v in spots[i]]
        if upper:
            q += [(s.L * k, .38, y0 + high + .55, y0 + high + 1.4) for k in ((.28, .72) if i < 2 else (.5,))]
        cuts.append(q + ([(s.L / 2 + entry, .55, y0 - .1, y0 + 2.05)] if i == 0 else []))
    logwalls(name, X, Z, y0, y1, g, cuts)
    for i, s in enumerate(sides(X, Z)):
        for q in cuts[i]:
            if q[3] - q[2] < 1.5:
                window(name, s, q[0], q[1], q[2], q[3], g)
    door(name, sides(X, Z)[0], X + entry, .52, y0 + 2.02, g, lo=y0)
    ridge = y1 + X * pitch
    for e in (-1, 1):          # 박공은 앞뒤에 있다
        s = Side((-e * X, e * Z), (e * X, e * Z), (0, e))
        planked(name, s, y1 - .05, ridge, g, top=lambda t: y1 + (ridge - y1) * (1 - abs(2 * t - 1)), surface="chalet")
        bar(name, s, 0, y1, s.L, y1, .24, .16, 5, .5, off=.05)
        window(name, s, s.L / 2, .34, y1 + .45, y1 + 1.15, g, False)
    n0 = snapshot(name)
    boards(name, Z + .75, X, y1 + .05, ridge + .05, g, surface="shingle", row=.38, over=1.0, gable=.65); weights(name, Z + .75, X, y1, ridge, g, 8)
    rotate_since(name, n0)
    for k in (-1, 1):          # 지붕을 받치는 까치발
        for z in (-Z, Z):
            put(name, "timber", beam((k * X, y1 - 1.1, z), (k * (X + .85), y1 - .35, z), .14, .16, 3), tone=.5)
    n = int(2 * X / .24)
    for i in range(n):          # 툇마루
        x = -X + (i + .5) * 2 * X / n
        put(name, "driftwood", beam((x, y0 - .10, Z + .05), (x, y0 - .12, Z + deck), 2 * X / n - .012, .06, i), tone=g.uniform(.5, .95))
    for x in np.linspace(-X + .1, X - .1, 5):
        put(name, "timber", log((x, -1.8, Z + deck - .12), (x, y0 + (.95 if abs(x - entry) > .9 else -.1), Z + deck - .12), .075, int(x * 9), sides=8)[0], tone=.6)
    for a, b in ((-X, entry - .9), (entry + .9, X)):
        if b - a > .5:
            put(name, "timber", beam((a, y0 + .92, Z + deck - .12), (b, y0 + .92, Z + deck - .12), .10, .12, 4), tone=.6)
            for i in range(int((b - a) / .3)):
                x = a + .15 + i * .3; put(name, "driftwood", turn(cut((.16, .72, .035), i, sub=2), 0, (x, y0 + .46, Z + deck - .12)), tone=g.uniform(.5, .9))
            solid(name, ((a + b) / 2, y0 + .4, Z + deck - .12), (b - a, 1.2, .16))
            for i in range(int((b - a) / .16)):          # 난간의 붉은 꽃
                x = a + .1 + i * .16; q = g.uniform(.06, .11); put(name, "flower" if i % 3 else "leafy", turn(stone((q * 1.6, q * 1.5, q * 1.6), i % 9, sub=1), i, (x, y0 + 1.03 + g.uniform(-.03, .06), Z + deck - .05)), tone=g.uniform(.6, 1))
    m = max(int(np.ceil((y0 - .1) / .2)), 1)
    for i in range(m):
        put(name, "rock", turn(block((1.5, .2, .42), seed + i, sub=2), .02, (entry, y0 - .32 - .2 * i, Z + deck + .2 + .34 * i)), tone=.75); solid(name, (entry, y0 - .42 - .2 * i, Z + deck + .2 + .34 * i), (1.5, .4, .42))
    solid(name, (0, y0 - .2, Z + deck / 2), (2 * X, .3, deck))
    chimney(name, stack[0], stack[1], y1 - .1, ridge + .75, g, .8, .8)
    for i in range(3):          # 벽에 쌓은 장작
        for j in range(16):
            put(name, "bark", log((X + .1 + .0, .15 + .15 * i, -Z + .5 + j * .16), (X + .72, .15 + .15 * i, -Z + .5 + j * .16), .075, i * 16 + j, sides=7)[0], tone=g.uniform(.5, .9))
    solid(name, (0, (y1 - 2) / 2, 0), (2 * X + .1, y1 + 2, 2 * Z + .1))
    for s in (-1, 1):
        solid(name, (s * X * .4, (y1 + ridge) / 2, 0), (X * .85, ridge - y1, 2 * Z + 1))


def chalet():
    chaletry("chalet", 3.6, 3.4, 411, .8, 2.5, 0, .62, -.5, (1.7, -.9), ((1.8,), (-1.2, 1.3), (-.8, 1.6), (.4,)), 1.6)


def chalethigh():
    chaletry("chalethigh", 4.5, 4.2, 412, .95, 2.5, 2.1, .58, .7, (-2.2, -1.2), ((-2.5, 2.9), (-2.2, 2.0), (-1.5, 1.4), (0,)), 1.8)


def cheesehut():
    """치즈를 익히는 낮은 돌집: 지붕이 풀로 덮였고 앞의 시렁에 둥근 치즈가 놓였다"""
    g = np.random.default_rng(413)
    X, Z, y1 = 2.7, 2.1, 1.9
    for s in sides(X, Z):
        face("cheesehut", "wall", s.a, s.b, -1.4, y1, s.out, 2.3, .8, int(g.integers(99)), rough=.07)
        for y in np.arange(-.2, y1, .34):
            put("cheesehut", "rock", turn(block((.55, .33, .55), int(g.integers(9999)), sub=2), g.normal(0, .05), s.at(0, y + .1, -.06)), tone=g.uniform(.5, .95))
    door("cheesehut", sides(X, Z)[0], X - .9, .44, 1.75, g, lo=.05); ridge = y1 + Z * .8
    gables("cheesehut", X, Z, y1, ridge, g, "driftwood")
    thatch_ = np.linspace(-X - .4, X + .4, 25)
    for s in (-1, 1):
        f = np.linspace(0, 1.18, 9); P = np.stack(np.broadcast_arrays(thatch_[:, None], ridge + .22 - (ridge - y1) * f[None] + .05 * fbm(thatch_[:, None] * 2, f[None] * 3, 7, 3), s * Z * f[None]), -1)
        skin("cheesehut", "straw", P, 1.0, out=np.array([0, .8, s * .6]), tone=.7)
        for i in range(60):
            q = g.uniform(.05, .16); x, a = g.uniform(-X - .3, X + .3), g.uniform(.05, 1.1); put("cheesehut", "leafy", turn(stone((q * 2.4, q, q * 2), i % 9, sub=1), i, (x, ridge + .24 - (ridge - y1) * a, s * Z * a)), tone=g.uniform(.4, .9))
    for y in (.5, 1.1):
        put("cheesehut", "driftwood", turn(cut((2.2, .06, .5), 4, sub=2), 0, (1.4, y, Z + .55)), tone=.7)
        for i in range(4):
            ring("cheesehut", "cheese", (.68 + i * .48, y + .03, Z + .55), [(0, .17), (.17, .17), (.205, .14), (.205, .03), (.17, 0)], 16, g.uniform(.7, 1), 1, .6)
    for x in (.35, 2.45):
        put("cheesehut", "driftwood", beam((x, -.3, Z + .75), (x, 1.5, Z + .75), .09, .09, 3), tone=.6)
    solid("cheesehut", (0, 1, 0), (2 * X, 5, 2 * Z)); solid("cheesehut", (1.4, .7, Z + .55), (2.3, 1.7, .6))


def rope(name, at, a, b, r, step=.085, tone=.8):
    """세 가닥을 꼰 굵은 밧줄. at(x)가 자리를 준다"""
    x = np.linspace(a, b, int(abs(b - a) / step) + 1); q = np.linspace(0, TAU, 10); P = np.array([at(v) for v in x]); T_ = np.gradient(P, axis=0); T_ /= np.linalg.norm(T_, axis=1, keepdims=True)
    S_ = np.cross(T_, UP); S_ /= np.linalg.norm(S_, axis=1, keepdims=True); U_ = np.cross(S_, T_); lobe = np.cos(3 * q[None] - np.arange(len(x))[:, None] * step / (r * 2.6) * 3)
    R_ = r * (1 + .17 * lobe); V = P[:, None] + S_[:, None] * (np.cos(q)[None] * R_)[..., None] + U_[:, None] * (np.sin(q)[None] * R_)[..., None]
    n = V - P[:, None]; du, dv = np.gradient(V, axis=0), np.gradient(V, axis=1); N_ = np.cross(du, dv); N_ *= np.sign((N_ * n).sum(-1, keepdims=True)); N_ /= np.linalg.norm(N_, axis=-1, keepdims=True) + 1e-9
    k = np.arange(V[..., 0].size).reshape(V.shape[:2]); t = np.concatenate([np.stack([k[:-1, :-1], k[1:, :-1], k[1:, 1:]], -1).reshape(-1, 3), np.stack([k[:-1, :-1], k[1:, 1:], k[:-1, 1:]], -1).reshape(-1, 3)]); v = V.reshape(-1, 3)
    if (np.cross(v[t[0, 1]] - v[t[0, 0]], v[t[0, 2]] - v[t[0, 0]]) @ N_.reshape(-1, 3)[t[0, 0]]) < 0:
        t = t[:, ::-1]
    uv = np.stack([np.broadcast_to(x[:, None] * 1.0, V.shape[:2]), np.broadcast_to(q[None] * r, V.shape[:2])], -1).reshape(-1, 2)
    put(name, "rope", (v, t, uv, N_.reshape(-1, 3), np.clip(.72 + .28 * lobe, 0, 1).ravel()), tone=tone)


def sway():
    """협곡을 건너는 흔들다리. x를 따라 -23에서 23, 원점은 양 끝의 길바닥 높이. 가운데가 2.1m 처진다"""
    g = np.random.default_rng(420)
    L, deep = 23.0, 2.1
    y = lambda x: -deep * (1 - (x / L) ** 2)
    n = int(2 * L / .30)
    for i in range(n):          # 널
        x = -L + (i + .5) * .30 + g.normal(0, .015)
        if i in (31, 67, 68, 104):          # 빠진 널
            continue
        t = g.normal(0, .03); w = .95 + g.uniform(-.05, .06)
        put("sway", "driftwood", beam((x, y(x) - .02 + t * .3, -w), (x + t, y(x) - .02 - t * .3, w), .05, .24, i, up=(0, 1., 0)), tone=g.uniform(.45, 1))
    for s in (-1, 1):
        for up_, w, r in ((-.07, .80, .045), (1.12, 1.12, .05), (.55, 1.00, .024)):          # 굵은 밧줄
            f = lambda x: (x, y(x) + up_ + (.10 if up_ > 1 else 0) * (x / L) ** 2, s * w)
            if up_ > 1:
                rope("sway", f, -L, L, .042)
                continue
            for i in range(46):
                put("sway", "rope", log(f(-L + i), f(-L + i + 1), r * .85, i, sides=7, ends=False)[0], tone=.7)
        for i in range(58):          # 세로로 묶은 줄
            x = -L + .4 + i * .79; put("sway", "rope", log((x, y(x) - .08, s * .86), (x + .02, y(x) + 1.14, s * 1.12), .015, i, sides=5, ends=False)[0], tone=.7)
        for e in (-1, 1):          # 양 끝의 기둥과 당김줄
            put("sway", "timber", log((e * (L + .3), -3.2, s * 1.25), (e * (L + .35), 2.35, s * 1.2), .19, int(e * 3 + s), sides=11)[0], tone=.55); solid("sway", (e * (L + .3), 0, s * 1.25), (.45, 5, .45))
            put("sway", "rope", log((e * (L + .3), 1.35, s * 1.22), (e * (L + 5.2), -.2, s * 2.2), .045, 3, sides=7, ends=False)[0], tone=.7)
            put("sway", "rock", turn(stone((1.3, .9, 1.1), int(5 + e + s * 2), sub=3), s, (e * (L + 5.4), .0, s * 2.3)), tone=.8)
            for k in range(5):
                a = np.linspace(0, TAU, 11)
                for i in range(10):
                    put("sway", "rope", log((e * (L + .33) + np.cos(a[i]) * .21, 1.1 + k * .075, s * 1.22 + np.sin(a[i]) * .21), (e * (L + .33) + np.cos(a[i + 1]) * .21, 1.1 + k * .075, s * 1.22 + np.sin(a[i + 1]) * .21), .035, i, sides=5, ends=False)[0], tone=.7)
    for e in (-1, 1):
        put("sway", "timber", log((e * (L + .35), 2.2, -1.5), (e * (L + .35), 2.2, 1.5), .13, 5, sides=9)[0], tone=.55)
        put("sway", "rock", turn(block((1.5, .7, 3.0), 7 + e, sub=3), 0, (e * (L + .75), -.38, 0)), tone=.7)
        for k, col in enumerate(("canvas", "sack", "canvas")):          # 나부끼는 천
            u, w = np.meshgrid(np.linspace(0, 1, 7), np.linspace(-.11, .11, 3), indexing="ij"); Q = np.stack([e * (L + .35) + .05 * np.sin(u * 5 + k), 2.05 - u * .7, -1.0 + k + w + .05 * u], -1)
            for o in (1, -1):
                skin("sway", col, Q, .5, out=np.array([o, 0, .1]), tone=.75)
    m = 24          # 밟는 면은 잘게 나눈 판이다
    for i in range(m):
        x0, x1 = -L + i * 2 * L / m, -L + (i + 1) * 2 * L / m; a = np.arctan2(y(x1) - y(x0), x1 - x0); c, si = np.cos(a), np.sin(a)
        mx, my = (x0 + x1) / 2, (y(x0) + y(x1)) / 2
        v = np.array([(x0 - .02, y(x0), -1.05), (x1 + .02, y(x1), -1.05), (x1 + .02, y(x1), 1.05), (x0 - .02, y(x0), 1.05)]); put("sway", "solid", (v, np.array([(0, 2, 1), (0, 3, 2)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))
        for s in (-1, 1):
            solid("sway", (mx, my + .6, s * 1.12), (x1 - x0 + .05, 1.5, .10))


def keep():
    """산성의 부서진 탑: 한쪽이 허물어져 속이 보인다"""
    g = np.random.default_rng(421)
    R, y = 4.2, -1.6
    while y < 12.4:
        h = g.uniform(.42, .56); n = int(TAU * R / .95)
        for i in range(n):
            q = (i + .5 * (int(y * 7) % 2)) / n * TAU; a = np.angle(np.exp(1j * (q - 2.3))); top = 12.2 - 8.6 * np.exp(-(a / .95) ** 2) + .8 * np.sin(q * 5) + g.uniform(-.4, .4)
            if y > top or (abs(np.angle(np.exp(1j * (q - np.pi / 2)))) < .19 and -.1 < y < 2.2):
                continue
            put("keep", "rock", turn(block((TAU * R / n * 1.03, h * 1.04, .95), int(g.integers(9999)), sub=2), -q + np.pi / 2, (np.cos(q) * R, y + h / 2, np.sin(q) * R)), tone=g.uniform(.45, .95))
        y += h * .97
    ring("keep", "wall", (0, 0, 0), [(R - .42, -1.6), (R - .42, 3.4)], 40, .5)
    f = np.linspace(0, 1, 5)[:, None]; a = np.linspace(0, TAU, 33)[None]
    skin("keep", "slab", np.stack(np.broadcast_arrays(np.cos(a) * f * R, .04 + 0 * a * f, np.sin(a) * f * R), -1), 1.8, out=UP, tone=.5)
    for i in range(24):
        q = i / 24 * TAU; 
        if abs(np.angle(np.exp(1j * (q - np.pi / 2)))) > .25:
            solid("keep", (np.cos(q) * R, 1.6, np.sin(q) * R), (1.2, 6.5, 1.0), -q + np.pi / 2)
    for i in range(46):          # 무너져 내린 돌
        q = 2.3 + g.normal(0, .5); r = R + abs(g.normal(0, 3.2)); s = g.uniform(.5, 1.0)
        put("keep", "rock", turn(block((s * 1.3, s * .7, s), i, sub=2), g.uniform(0, 3), (np.cos(q) * r, g.uniform(-.05, .5) * max(0, 1.6 - (r - R) * .35), np.sin(q) * r)), tone=g.uniform(.5, .95))
    put("keep", "timber", beam((-3.6, 4.6, -.8), (3.7, 4.3, -1.2), .3, .3, 3), tone=.4); put("keep", "timber", beam((-3.4, 4.7, 1.0), (1.2, .4, 1.6), .28, .28, 4), tone=.4)


def fort():
    """무너진 산성의 벽과 문: 앞(+z)의 문간과 허물어진 성벽. 안마당은 가로세로 34m"""
    g = np.random.default_rng(422)
    W_, T = 17.0, 1.5
    for k, (a, b, tops, holes) in enumerate((((-W_, W_), (-3.2, W_), (5.2, 4.6, 6.0, 5.6, 6.2), []), ((3.2, W_), (W_, W_), (6.1, 5.4, 3.0, 1.0, 2.4), []), ((W_, W_), (W_, -W_), (2.4, 5.0, 5.6, 1.6, .8, 3.8, 5.6), []),
                                              ((W_, -W_), (-W_, -W_), (5.6, 5.2, 6.0, 5.8, 4.0, 5.2), []), ((-W_, -W_), (-W_, W_), (5.2, 2.6, 1.2, 4.4, 5.6, 5.2), []))):
        pierced("fort", a, b, list(tops), T, holes, 80 + k, low=-2.6)
    for s in (-1, 1):          # 문간의 두 탑
        round_("fort", s * 4.7, W_ + .3, 2.3, 7.6 if s < 0 else 5.0, g, 3 + s, crown=s < 0)
    for i in range(9):          # 문 위의 무지개 돌
        q = (i + .5) / 9 * np.pi; put("fort", "rock", turn(block((.75, .6, 1.5), int(g.integers(9999)), sub=2), 0, (np.cos(q) * 2.5, 3.0 + np.sin(q) * 1.9, W_ + .2)), tone=g.uniform(.6, 1))
    for i in range(80):
        x, z = g.uniform(-1, 1, 2) * (W_ + 2); e = max(abs(x), abs(z))
        if e < W_ - 5 or (abs(x) < 3 and z > 0):
            continue
        s = g.uniform(.4, 1.0); put("fort", "rock", turn(block((s * 1.4, s * .7, s), i, sub=2), g.uniform(0, 3), (x, s * .15, z)), tone=g.uniform(.5, .95))
    for x0, z0, x1, z1 in ((-9, -8, -3, -8), (-9, -8, -9, -2)):          # 남은 막사의 밑동
        pierced("fort", (x0, z0), (x1, z1), [1.8, .9, 1.3, .5], .7, [], int(abs(x0 + z1) + 90), low=-1.5)


def henge():
    """선돌: 아홉 돌과 눕힌 돌 둘, 가운데의 낮은 제단"""
    g = np.random.default_rng(423)
    for i in range(9):
        q = i / 9 * TAU + .1; h = g.uniform(3.6, 5.0) if i != 5 else 1.5; x, z = np.cos(q) * 8.2, np.sin(q) * 8.2
        put("henge", "menhir", turn(stone((1.5, h + 1.6, .85), 60 + i, sub=4), -q + np.pi / 2, (x, h / 2 - .5, z)), tone=g.uniform(.65, 1)); solid("henge", (x, h / 2 - .3, z), (1.3, h + .8, .8), -q + np.pi / 2)
        for k in range(5):          # 푸르스름한 옛 글자
            a = .24 * np.sin(k * 2.3 + i); n = np.array([-np.cos(q), 0, -np.sin(q)]); s = np.array([-n[2], 0, n[0]]); c = np.array([x, 1.0 + k * .38, z]) + n * .42
            if h > 2:
                put("henge", "rune", beam(tuple(c - s * .12 + [0, a, 0]), tuple(c + s * .12 - [0, a, 0]), .035, .05, k, wear=0), tone=1); put("henge", "rune", beam(tuple(c - [0, .13, 0]), tuple(c + [0, .13, 0]), .03, .05, k, up=tuple(n), wear=0), tone=1)
    for i in (1, 7):
        q0, q1 = i / 9 * TAU + .1, (i + 1) / 9 * TAU + .1; p, r = np.array([np.cos(q0), np.sin(q0)]) * 8.2, np.array([np.cos(q1), np.sin(q1)]) * 8.2; m = (p + r) / 2; d = r - p
        put("henge", "menhir", turn(stone((np.hypot(*d) + 1.6, .95, 1.2), 90 + i, sub=4), np.arctan2(-d[1], d[0]), (m[0], 4.7, m[1])), tone=.9)
    put("henge", "menhir", turn(stone((2.9, .9, 1.7), 99, sub=4), .2, (0, .35, 0)), tone=.95); solid("henge", (0, .4, 0), (2.4, .9, 1.4))
    for i in range(12):
        q = i / 12 * TAU; put("henge", "slab", turn(block((1.6, .16, 1.1), i, sub=3), -q, (np.cos(q) * 3.2, .0, np.sin(q) * 3.2)), tone=g.uniform(.5, .9))


def spire():
    """외딴 탑: 가늘고 높은 둥근 탑, 뾰족한 지붕, 한 층마다 난 창. 꼭대기 방이 조금 넓다"""
    g = np.random.default_rng(424)
    round_("spire", 0, 0, 3.0, 14.5, g, 5, crown=False)
    for i in range(20):          # 꼭대기 방을 받친 돌
        q = i / 20 * TAU; put("spire", "rock", turn(block((.42, .8, .8), i, sub=2), -q + np.pi / 2, (np.cos(q) * 3.15, 13.9, np.sin(q) * 3.15)), tone=g.uniform(.5, .9))
    ring("spire", "wall", (0, 0, 0), [(3.0, 14.2), (3.55, 14.6), (3.55, 18.2), (3.2, 18.3)], 40, .85, 1, 2.3)
    ring("spire", "slate", (0, 0, 0), [(4.15, 17.9), (4.2, 18.05), (3.2, 20.2), (2.0, 22.9), (.8, 25.6), (.06, 27.4)], 40, .85, 1, 1.4)
    ring("spire", "gold", (0, 27.3, 0), [(.05, 0), (.06, .7), (.20, .85), (.24, 1.0), (.18, 1.18), (.03, 1.3), (.02, 1.9), (0, 1.92)], 12, .9)
    for y, q, w in ((3.6, .6, .3), (6.4, 2.4, .3), (9.2, 4.4, .3), (12, .2, .3), (15.5, 0, .42), (15.5, TAU / 5, .42), (15.5, 2 * TAU / 5, .42), (15.5, 3 * TAU / 5, .42), (15.5, 4 * TAU / 5, .42)):
        r = 3.02 if y < 14 else 3.57; c, s = np.cos(q), np.sin(q); t = Side((c * r - s * .8, s * r + c * .8), (c * r + s * .8, s * r - c * .8), (c, s))
        window("spire", t, .8, w, y, y + 1.5, g, False)
    door("spire", Side((-1, 3.02), (1, 3.02), (0, 1)), 1.0, .55, 2.35, g, lo=.1)
    for i in range(9):
        q = (i + .5) / 9 * np.pi; put("spire", "rock", turn(block((.42, .36, .5), i, sub=2), 0, (np.cos(q) * .82, 2.35 + np.sin(q) * .55, 3.06)), tone=g.uniform(.6, 1))
    for i in range(3):
        put("spire", "rock", turn(block((2.2 - .1 * i, .2, .5), i, sub=3), 0, (0, -.05 - .2 * i, 3.5 + .4 * i)), tone=.75)


def den():
    """늑대굴: 큰 바위 셋이 기대어 생긴 틈. 안은 깜깜하고 앞에는 뼈가 흩어졌다"""
    g = np.random.default_rng(425)
    for x, y_, z, s, k in ((-2.6, 1.0, -.6, (3.4, 3.6, 4.2), 1), (2.7, .9, -.4, (3.6, 3.2, 4.4), 2), (.1, 2.9, -.9, (5.6, 2.2, 4.6), 3), (-.2, 1.3, -3.6, (5.2, 3.8, 2.6), 4), (4.6, .3, 1.6, (1.8, 1.5, 1.6), 5), (-4.5, .2, 1.9, (1.6, 1.2, 1.7), 6)):
        put("den", "rock", crag(s, 40 + k, k, (x, y_, z)), tone=g.uniform(.6, .85)); solid("den", (x, y_, z), (s[0] * .8, s[1] * .85, s[2] * .8), k if k > 4 else 0)
    skin("den", "dark", np.array([[(-1.3, -.2, -1.2), (-1.3, 2.4, -1.2)], [(1.3, -.2, -1.2), (1.3, 2.4, -1.2)]], float), out=np.array([0, 0, 1.]), tone=.05)
    for i in range(22):
        x, z, q = g.uniform(-2.4, 2.4), g.uniform(1.4, 4.6), g.uniform(0, 3); l = g.uniform(.12, .3)
        put("den", "canvas", log((x, .04, z), (x + np.cos(q) * l, .05, z + np.sin(q) * l), g.uniform(.012, .025), i, sides=6)[0], tone=g.uniform(.6, 1))


NORTH = [minehouse, minehigh, smelter, headframe, orecart, adit, chalet, chalethigh, cheesehut, sway, keep, fort, henge, spire, den]
if __name__ == "__main__":
    H.S.clear()
    want = sys.argv[1:]
    for make in NORTH:
        if not want or make.__name__ in want:
            make()
            print(make.__name__, flush=True)
    M.save(os.path.join(HERE, "../../game/wilds/models/north.glb") if not want else "/tmp/north_some.glb")
