"""남쪽 땅(wide.py)에 사람이 세운 것들. 짓는 법은 places.py와 같다.

/root/bv/bin/python art/wilds/south_places.py [조각 ...]   -> game/wilds/models/south.glb
조각: lakehouse, lakehigh 호숫가의 널집 둘, boathouse 물 위의 배 창고(+z가 물 쪽), netrack 그물과 생선을 말리는 틀, smokehouse 생선 굽는 집, stonehouse, stonehigh 포도 언덕의 돌집 둘, press 포도를 짜는 집,
     barrels 술통 더미, vat 포도를 밟는 큰 통, chapel 섬의 예배당, watermill 물레방앗간, waterwheel 물레(원점은 굴대, x축으로 돈다), kiln 숯가마, lookout 산적의 망대, tent 산적의 천막, barrow 옛 무덤의 돌문, spring 더운 샘의 돌, cairn 고개의 돌무더기, border 나라의 경계석
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import places as P_                     # noqa: E402
from places import *                    # noqa: F403,E402
from places import _rng                 # noqa: F401,E402


def sides(X, Z):
    return Side((-X, Z), (X, Z), (0, 1)), Side((X, -Z), (-X, -Z), (0, -1)), Side((X, Z), (X, -Z), (1, 0)), Side((-X, -Z), (-X, Z), (-1, 0))


def ring(piece, surface, at, prof, n=18, tone=.8, axis=1, size=1.0):
    """돌려 깎은 것. prof는 (반지름, 높이)"""
    a = np.linspace(0, TAU, n + 1)
    r, y = np.array(prof, float).T
    Q = [np.cos(a)[:, None] * r[None], np.broadcast_to(y, (n + 1, len(y))), np.sin(a)[:, None] * r[None]]
    out = [np.cos(a)[:, None] * np.ones(len(y)), np.gradient(-r)[None] * 3 * np.ones((n + 1, 1)), np.sin(a)[:, None] * np.ones(len(y))]
    if axis == 0:
        Q, out = [Q[1], Q[0], Q[2]], [out[1], out[0], out[2]]
    if axis == 2:
        Q, out = [Q[0], Q[2], Q[1]], [out[0], out[2], out[1]]
    run = np.concatenate([[0], np.cumsum(np.hypot(np.diff(r), np.diff(y)))])
    uv = np.stack(np.broadcast_arrays(run[None] / size, (a * max(r.max(), .1) / size)[:, None]), -1)
    skin(piece, surface, np.stack(Q, -1) + np.array(at), 1, out=np.stack(np.broadcast_arrays(*out), -1), tone=tone, uv=uv)


def barrel(piece, at, r=.34, h=.92, lie=None, seed=0):
    ax = 1 if lie is None else lie
    y = np.linspace(-h / 2, h / 2, 9)
    prof = [(0.0, -h / 2 + .03), (r * .78, -h / 2 + .03), (r * .82, -h / 2)] + [(r * (.84 + .16 * np.cos(q / h * np.pi)), q) for q in y] + [(r * .82, h / 2), (r * .78, h / 2 - .03), (0.0, h / 2 - .03)]
    ring(piece, "plank", at, prof, 20, .55 + .3 * ((seed * 7) % 5) / 5, ax, .9)
    for q in (-.36, -.17, .17, .36):
        rr = r * (.84 + .16 * np.cos(q * np.pi)) + .008
        ring(piece, "iron", at, [(rr, q * h - .022), (rr + .006, q * h), (rr, q * h + .022)], 20, .7, ax)


def plankhouse(name, X, Z, seed, floor, high, pitch, fronts, backs, ends, entry, stack, upper=0.0, porch=0.0):
    """물가의 널집: 돌 밑동, 비바람에 바랜 널, 너와지붕, 앞의 툇마루"""
    g = np.random.default_rng(seed)
    footing(name, X, Z, floor, g, -1.6)
    y0, y1 = floor, floor + high + upper
    for i, s in enumerate(sides(X, Z)):
        spots = (fronts, backs, ends[0], ends[1])[i]
        holes = [(s.L / 2 + q, .42, y0 + .85, y0 + 1.75) for q in spots]
        if upper:
            holes += [(s.L * k, .38, y0 + high + .7, y0 + high + 1.5) for k in ((.25, .75) if i < 2 else (.5,))]
        cuts = holes + ([(s.L / 2 + entry, .52, y0 - .2, y0 + 2.0)] if i == 0 else [])
        face(name, "driftwood", s.a - s.out * .02, s.b - s.out * .02, y0 - .1, y1 + .05, s.out, 1.6, .5, seed + i)
        # 널은 한 높이에 창이 둘이면 따로 자른다
        n = int(s.L / .23)
        for k in range(n):
            x = (k + .5) * s.L / n
            c = sorted((q[2], q[3]) for q in cuts if abs(x - q[0]) < q[1])
            y = y0
            for a, b in c + [(y1, y1)]:
                if a - y > .1:
                    bar(name, s, x, y - g.uniform(0, .03), x, a, s.L / n - .012, .035, int(g.integers(9999)), g.uniform(.5, 1), "driftwood", .02)
                y = b
        for x in np.linspace(.1, s.L - .1, max(round(s.L / 2.6), 1) + 1):
            if all(abs(x - q[0]) > q[1] + .1 for q in cuts):
                bar(name, s, x, y0 - .1, x, y1, .2, .13, int(x * 7), .5, off=.06)
        if upper:
            bar(name, s, 0, y0 + high + .05, s.L, y0 + high + .05, .22, .14, 5, .5, off=.06)
        for q in holes:
            window(name, s, q[0], q[1], q[2], q[3], g)
    door(name, sides(X, Z)[0], X + entry, .50, y0 + 2.0, g, lo=y0)
    ridge = y1 + Z * pitch
    for e in (-1, 1):
        s = Side((e * X, e * Z), (e * X, -e * Z), (e, 0))
        top = lambda t: y1 + (ridge - y1) * (1 - abs(2 * t - 1))
        planked(name, s, y1 - .05, ridge, g, top=top, surface="driftwood")
        for k in (-1, 1):
            bar(name, s, s.L / 2 + k * s.L * .5, y1, s.L / 2, ridge - .05, .20, .12, 7 + k, .5, off=.06)
        if ridge - y1 > 1.6:
            window(name, s, s.L / 2, .28, y1 + .35, y1 + .9, g, False)
    boards(name, X, Z, y1 + .03, ridge + .03, g, surface="shingle", row=.34, over=.6, gable=.5)
    chimney(name, stack[0], stack[1], y1 - .2, ridge + .8, g)
    if porch:
        n = int(2 * X / .24)
        for i in range(n):
            x = -X + (i + .5) * 2 * X / n
            put(name, "driftwood", beam((x, y0 - .08, Z + .05), (x, y0 - .10, Z + porch), 2 * X / n - .012, .05, i), tone=g.uniform(.55, .95))
        for x in np.linspace(-X + .1, X - .1, 5):
            put(name, "timber", log((x, -1.6, Z + porch - .12), (x, y0 + 2.15, Z + porch - .12), .075, int(x * 9), sides=8)[0], tone=.6)
        put(name, "timber", beam((-X - .2, y0 + 2.2, Z + porch - .12), (X + .2, y0 + 2.2, Z + porch - .12), .16, .16, 3), tone=.55)
        h0, h1 = y0 + 2.62, y0 + 2.28
        for j in range(5):
            f0, f1 = j / 5, (j + 1.1) / 5
            m = int((2 * X + .6) / .26)
            for i in range(m):
                x = -X - .3 + (i + .5 + .5 * (j % 2) * .6) * (2 * X + .6) / m
                put(name, "shingle", beam((x, h0 + (h1 - h0) * f0 + .05, Z + .05 + (porch + .25) * f0), (x, h0 + (h1 - h0) * f1 + .03, Z + .05 + (porch + .25) * f1), .25, .028, i * 7 + j), tone=g.uniform(.55, 1))
        for i in range(2):
            put(name, "rock", turn(block((1.5, .2, .42), seed + i, sub=2), .02, (entry, y0 - .34 - .2 * i, Z + porch + .22 + .34 * i)), tone=.8)
        solid(name, (0, y0 - .18, Z + porch / 2), (2 * X, .3, porch))
        solid(name, (entry, y0 - .55, Z + porch + .3), (1.5, .5, .7))
        for x in np.linspace(-X + .1, X - .1, 5):
            solid(name, (x, 1.2, Z + porch - .12), (.18, 3, .18))
    solid(name, (0, (y1 - 1.6) / 2, 0), (2 * X + .1, y1 + 1.6, 2 * Z + .1))
    for s in (-1, 1):
        solid(name, (0, (y1 + ridge) / 2, s * Z * .35), (2 * X, ridge - y1, Z * .8))


def lakehouse():
    plankhouse("lakehouse", 4.2, 2.6, 301, .55, 2.45, .95, (1.9, -2.9), (-2, 1.6), ((0,), ()), -.6, (2.6, -.4), porch=1.7)
    for k in range(4):
        barrel("lakehouse", (-4.9 + .1 * (k % 2), .42, -1.6 + k * .74), .31, .84, None, k) if k < 2 else None


def lakehigh():
    plankhouse("lakehigh", 4.6, 3.1, 302, .7, 2.6, 1.0, (-3.0, 2.8), (-2.6, 0, 2.6), ((.8,), (-.8,)), .4, (-2.8, .3), upper=2.1, porch=1.5)


def boathouse():
    """기둥 위에 세운 배 창고. 물 쪽(+z)은 트여 있고 안에 배가 매여 있다. 원점의 높이는 물이다"""
    g = np.random.default_rng(303)
    X, Z, y1 = 2.6, 4.2, 3.0
    for x in (-X, X):
        for z in np.linspace(-Z, Z, 4):
            put("boathouse", "timber", log((x, -3.2, z), (x, y1, z), .14, int(z * 9 + x), sides=9)[0], tone=.55)
    for s in sides(X, Z)[1:]:
        planked("boathouse", s, .45, y1, g, surface="driftwood")
        bar("boathouse", s, 0, 1.6, s.L, 1.6, .16, .1, 4, .5, off=.06)
    for x in (-X + .55, X - .55):          # 안쪽의 좁은 발판
        for i in range(34):
            put("boathouse", "driftwood", beam((x - .5, .62, -Z + .15 + i * .245), (x + .5, .62, -Z + .15 + i * .245), .225, .05, i), tone=g.uniform(.5, .9))
        solid("boathouse", (x, .5, 0), (1.0, .3, 2 * Z))
    ridge = y1 + X * 1.05
    # 지붕은 용마루가 z를 따른다
    for s in (-1, 1):
        for j in range(12):
            f0, f1 = j / 12, (j + 1.15) / 12
            m = int((2 * Z + 1.0) / .26)
            for i in range(m):
                z = -Z - .5 + (i + .5 + .3 * (j % 2)) * (2 * Z + 1.0) / m
                q = lambda f: (s * (X + .5) * f, ridge - (ridge - y1 + .5) * f + .05)
                put("boathouse", "shingle", beam((*q(f0), z), (*q(f1), z), .25, .03, i * 5 + j, up=(0, 1., 0)), tone=g.uniform(.5, 1))
        solid("boathouse", (s * X * .5, (y1 + ridge) / 2 + .1, 0), (X * .9, ridge - y1, 2 * Z))
    for z in (-Z, Z):
        for i in range(21):
            x = -X + (i + .5) * 2 * X / 21
            put("boathouse", "driftwood", beam((x, y1 - (.1 if z < 0 else .5), z), (x, ridge - abs(x) / X * (ridge - y1) - .02, z), .24, .035, i, up=(0, 0, 1.)), tone=g.uniform(.5, .9))
    put("boathouse", "timber", beam((-X - .1, y1 - .4, Z + .05), (X + .1, y1 - .4, Z + .05), .2, .22, 3), tone=.5)
    for p, q in (((-X, 1.6, 0), (.14, 3.2, 2 * Z)), ((X, 1.6, 0), (.14, 3.2, 2 * Z)), ((0, 1.6, -Z), (2 * X, 3.2, .14))):
        solid("boathouse", p, q)


def netrack():
    """그물을 널고 생선을 말리는 틀"""
    g = np.random.default_rng(304)
    for x in (-2.4, 0, 2.4):
        for s in (-1, 1):
            put("netrack", "driftwood", log((x + s * .1, -.4, s * .75), (x - s * .04, 2.25, -s * .06), .05, int(x * 3 + s), sides=7)[0], tone=.7)
    put("netrack", "driftwood", log((-2.7, 2.12, 0), (2.7, 2.14, 0), .045, 5, sides=7)[0], tone=.8)
    for s in (-1, 1):
        put("netrack", "driftwood", log((-2.6, 1.3, s * .36), (2.6, 1.32, s * .36), .03, 6 + s, sides=6)[0], tone=.75)
        for i in range(26):               # 말린 생선
            x = -2.35 + i * .188 + g.normal(0, .02)
            if abs(x) < .1:
                continue
            u = np.linspace(0, 1, 7)
            w = np.array([.012, .045, .055, .045, .025, .012, .05])
            L = g.uniform(.26, .36)
            Q = np.stack([np.stack([x + w * k, 1.28 - u * L, s * .36 + .012 * np.sin(u * 3 + i) + 0 * w], -1) for k in (-1, 0, 1)], 1)
            Q[:, 1, 2] += .014
            skin("netrack", "canvas", Q, .5, out=np.array([0, 0, 1.]), tone=g.uniform(.45, .7))
            skin("netrack", "canvas", Q - [0, 0, .028 if True else 0], .5, out=np.array([0, 0, -1.]), tone=g.uniform(.4, .6))
    for k in range(34):                    # 늘어진 그물: 가는 실
        x = .25 + k * .07
        put("netrack", "sack", log((x, 2.12, .03), (x + .12 * np.sin(k), .55 + .25 * np.sin(k * .7), .34 + .06 * np.cos(k)), .006, k, sides=3, ends=False)[0], tone=.6)
        if k % 3 == 0:
            y = 2.0 - k * .04
            put("netrack", "sack", log((.25, y, .05 + (2.12 - y) * .2), (2.6, y + .04, .05 + (2.12 - y) * .2), .006, 50 + k, sides=3, ends=False)[0], tone=.6)
    solid("netrack", (0, 1, 0), (5, 2.4, .5))


def smokehouse():
    """생선을 굽는 작은 돌집: 지붕 틈으로 연기가 샌다"""
    g = np.random.default_rng(305)
    X, Z, y1 = 1.9, 1.7, 1.9
    for s in sides(X, Z):
        face("smokehouse", "wall", s.a, s.b, -1.2, y1, s.out, 2.3, .85, int(g.integers(99)), rough=.05)
        for y in np.arange(-.1, y1, .3):
            for e in (0, s.L):
                put("smokehouse", "rock", turn(block((.46, .29, .46), int(g.integers(9999)), sub=2), g.normal(0, .04), s.at(e, y + .1, -.05)), tone=g.uniform(.55, 1))
    door("smokehouse", sides(X, Z)[0], X, .42, 1.75, g, lo=.05)
    ridge = y1 + Z * 1.2
    for e in (-1, 1):
        planked("smokehouse", Side((e * X, e * Z), (e * X, -e * Z), (e, 0)), y1 - .05, ridge, g, top=lambda t: y1 + (ridge - y1) * (1 - abs(2 * t - 1)), surface="driftwood")
    boards("smokehouse", X, Z, y1 + .03, ridge + .03, g, surface="shingle", row=.34, over=.4, gable=.3)
    for i in range(9):
        put("smokehouse", "bark", log((X + .5 + .16 * (i % 3), .1 + .14 * (i // 3), -.9), (X + .5 + .16 * (i % 3), .1 + .14 * (i // 3), .5), .075, i, sides=7)[0], tone=.7)
    solid("smokehouse", (0, 1, 0), (2 * X, 5, 2 * Z))


def stonehouse():
    """포도 언덕의 돌집: 붉은 기와, 밖으로 낸 돌계단은 없다"""
    house("stonehouse", 4.3, 2.8, 311, floor=.4, high=2.6, roof="tile", fronts=(-2.9, 2.0), backs=(-1.8, 1.8), ends=((.2,), (0,)), entry=-.5, stack=(2.6, -.3), pitch=.72, gable="plaster", stone_floor=True)


def stonehigh():
    house("stonehigh", 4.8, 3.2, 312, floor=.4, high=2.7, upper=2.35, jut=.12, roof="tile", fronts=(-3.2, 2.6), backs=(-2.6, .4, 2.8), ends=((-.8,), (.8,)), entry=.2, stack=(-2.9, .2), pitch=.68, stone_floor=True)
    pile("stonehigh", (3.0, 0, -3.75), 10)


def press():
    """포도를 짜는 집: 높은 돌집에 무지개문. 문 안쪽 굴이 술 창고로 내려간다"""
    g = np.random.default_rng(313)
    X, Z, y1, T = 7.0, 4.0, 4.2, .6
    top = [y1, y1]
    pierced("press", (-X, Z), (X, Z), top, T, [(X, 1.25, -.6, 1.7), (2.6, .42, 1.5, 2.4), (11.4, .42, 1.5, 2.4)], 41)
    pierced("press", (X, -Z), (-X, -Z), top, T, [(3.5, .42, 1.5, 2.4), (10.5, .42, 1.5, 2.4)], 42)
    ridge = y1 + (Z + .3) * .80
    for e in (-1, 1):
        s = Side((e * X, e * Z), (e * X, -e * Z), (e, 0))
        face("press", "wall", s.a + s.out * .3, s.b + s.out * .3, -1.2, y1, s.out, 2.3, .9, 5, rough=.05)
        face("press", "wall", s.a + s.out * .3, s.b + s.out * .3, y1 - .05, ridge, s.out, 2.3, .9, 6, top=lambda t: y1 + (ridge - y1) * (1 - abs(2 * t - 1)), rough=.05)
        window("press", Side(s.a + s.out * .3, s.b + s.out * .3, s.out), s.L / 2, .4, y1 + .5, y1 + 1.4, g, False)
        for y in np.arange(-.2, y1, .4):
            for k in (0, s.L):
                put("press", "rock", turn(block((.7, .39, .7), int(g.integers(9999)), sub=2), g.normal(0, .03), s.at(k, y + .1, .08)), tone=g.uniform(.6, 1))
    F = Side((-X, Z), (X, Z), (0, 1))
    for i in range(10):                    # 두 짝 문
        x = X - 1.2 + (i + .5) * .24
        h = 1.7 + np.sqrt(max(2.5 ** 2 - (abs(x - X) + 1.25) ** 2, 0))
        bar("press", F, x, .02, x, h - .05, .23, .06, i, g.uniform(.5, .9), "plank", -.02)
    for y in (.5, 1.7):
        for e in (-1, 1):
            bar("press", F, X + e * .1, y, X + e * 1.15, y, .13, .04, 7, .6, "plank", .035)
            bar("press", F, X + e * .5, y, X + e * 1.18, y, .05, .014, 8, .8, "iron", .06)
    for x in (2.6, 11.4):
        s = F
        skin("press", "pane", np.array([[s.at(x - .42, 1.5, -.1), s.at(x - .42, 3.1, -.1)], [s.at(x + .42, 1.5, -.1), s.at(x + .42, 3.1, -.1)]]), 1.0, out=s.o3, tone=.8, uv=np.array([[[0, 1.], [0, 0]], [[1, 1], [1, 0]]]))
    B_ = Side((X, -Z), (-X, -Z), (0, -1))
    for x in (3.5, 10.5):
        skin("press", "pane", np.array([[B_.at(x - .42, 1.5, -.1), B_.at(x - .42, 3.1, -.1)], [B_.at(x + .42, 1.5, -.1), B_.at(x + .42, 3.1, -.1)]]), 1.0, out=B_.o3, tone=.8, uv=np.array([[[0, 1.], [0, 0]], [[1, 1], [1, 0]]]))
    boards("press", X + .3, Z + .3, y1 + .05, ridge + .05, g, over=.45, gable=.25)
    # 문 위의 포도송이 새김
    for k in range(4):
        for j in range(4 - k):
            put("press", "menhir", turn(stone((.15, .15, .10), k * 5 + j, sub=2), 0, (-.18 * (3 - k) / 2 + j * .18, 4.02 - k * .15 + .1, Z + .36)), tone=1)
    solid("press", (0, y1 / 2, 0), (2 * X, y1 + 1, 2 * Z - .4))
    for s in (-1, 1):
        solid("press", (0, (y1 + ridge) / 2, s * Z * .35), (2 * X, ridge - y1, Z * .8))


def barrels():
    for i, (x, y) in enumerate(((-.72, .36), (0, .36), (.72, .36), (-.36, .98), (.36, .98))):
        barrel("barrels", (x, y, 0), .35, 1.0, 2, i)
    for x in (-1.12, 1.12):
        put("barrels", "timber", beam((x, .08, -.5), (x, .08, .5), .16, .16, 3), tone=.6)
    barrel("barrels", (1.9, .46, .1), .33, .92, None, 7), barrel("barrels", (2.3, .46, -.62), .33, .92, None, 9)
    solid("barrels", (0, .7, 0), (2.2, 1.5, 1.0)), solid("barrels", (2.1, .5, -.25), (1.1, 1, 1.4))


def vat():
    """포도를 밟는 큰 통과 바구니"""
    ring("vat", "plank", (0, 0, 0), [(1.18, -.1), (1.24, .95), (1.18, .95), (1.14, .62)], 28, .75, 1, .9)
    for y in (.15, .75):
        ring("vat", "iron", (0, 0, 0), [(1.20 + .05 * y, y - .03), (1.215 + .05 * y, y), (1.20 + .05 * y, y + .03)], 28, .7)
    g = np.random.default_rng(314)
    for i in range(520):                    # 가득 찬 포도알
        a, r = g.uniform(0, TAU), 1.1 * np.sqrt(g.random())
        v = stone((.055, .055, .055), i % 7, sub=1)
        put("vat", "grape", (v[0] + [np.cos(a) * r, .66 + .05 * np.sin(r * 5 + a) + g.uniform(0, .04), np.sin(a) * r], *v[1:]), tone=g.uniform(.5, 1))
    for i, (x, z) in enumerate(((1.75, .3), (1.6, -.7), (-1.7, .6))):
        ring("vat", "straw", (x, 0, z), [(.24, 0), (.30, .34), (.32, .38), (.28, .38), (.26, .30)], 16, .7, 1, .5)
        for j in range(60):
            a, r = g.uniform(0, TAU), .25 * np.sqrt(g.random())
            v = stone((.05, .05, .05), j % 7, sub=1)
            put("vat", "grape", (v[0] + [x + np.cos(a) * r, .33 + .06 * (1 - r / .25) + g.uniform(0, .03), z + np.sin(a) * r], *v[1:]), tone=g.uniform(.5, 1))
    solid("vat", (0, .5, 0), (2.1, 1.1, 2.1))


def chapel():
    """섬의 작은 예배당. 문은 +z"""
    g = np.random.default_rng(315)
    X, Z, y1, T = 2.7, 4.6, 3.6, .55
    ridge = y1 + X * 1.35
    pierced("chapel", (-X, -Z), (-X, Z), [y1, y1], T, [(q, .34, 1.2, 2.3) for q in (2.2, 4.6, 7.0)], 51)
    pierced("chapel", (X, Z), (X, -Z), [y1, y1], T, [(q, .34, 1.2, 2.3) for q in (2.2, 4.6, 7.0)], 52)
    pierced("chapel", (-X, Z), (X, Z), [y1, (y1 + ridge) / 2, ridge, (y1 + ridge) / 2, y1], T, [(X, .62, -.6, 1.75)], 53)
    pierced("chapel", (X, -Z), (-X, -Z), [y1, (y1 + ridge) / 2, ridge, (y1 + ridge) / 2, y1], T, [(X, .55, 1.4, 3.0)], 54)
    for s in (Side((-X, -Z), (-X, Z), (-1, 0)), Side((X, Z), (X, -Z), (1, 0))):
        for x in (2.2, 4.6, 7.0):
            skin("chapel", "pane", np.array([[s.at(x - .34, 1.2, -.05), s.at(x - .34, 2.9, -.05)], [s.at(x + .34, 1.2, -.05), s.at(x + .34, 2.9, -.05)]]), 1.0, out=s.o3, tone=.8, uv=np.array([[[0, 1.], [0, 0]], [[1, 1], [1, 0]]]))
    s = Side((X, -Z), (-X, -Z), (0, -1))
    skin("chapel", "pane", np.array([[s.at(X - .55, 1.4, -.05), s.at(X - .55, 3.9, -.05)], [s.at(X + .55, 1.4, -.05), s.at(X + .55, 3.9, -.05)]]), 1.0, out=s.o3, tone=.8, uv=np.array([[[0, 1.], [0, 0]], [[1, 1], [1, 0]]]))
    F = Side((-X, Z), (X, Z), (0, 1))
    for i in range(6):
        x = X - .6 + (i + .5) * .2
        h = 1.75 + np.sqrt(max(1.24 ** 2 - (abs(x - X) + .62) ** 2, 0))
        bar("chapel", F, x, .02, x, h - .04, .19, .06, i, g.uniform(.5, .9), "plank", 0)
    for y in (.45, 1.5):
        bar("chapel", F, X - .56, y, X + .4, y, .05, .014, 8, .8, "iron", .035)
    # 용마루가 z를 따르는 지붕: boards를 돌려 쓴다
    n0 = snapshot("chapel")
    boards("chapel", Z + .1, X + .25, y1 + .15, ridge + .2, g, over=.35, gable=.3, surface="shingle")
    rotate_since("chapel", n0)
    for e in (-1, 1):                       # 종을 매단 벽
        for k in range(5):
            put("chapel", "rock", turn(block((.42, .36, .6), int(g.integers(9999)), sub=2), g.normal(0, .03), (e * .62, ridge + .15 + k * .35, Z - .1)), tone=g.uniform(.6, 1))
    for q in np.linspace(0, np.pi, 7):
        put("chapel", "rock", turn(block((.40, .34, .62), int(g.integers(9999)), sub=2), 0, (np.cos(q) * .62, ridge + 1.85 + np.sin(q) * .5, Z - .1)), tone=g.uniform(.6, 1))
    ring("chapel", "gold", (0, ridge + 1.05, Z - .1), [(.30, 0), (.27, .06), (.20, .22), (.17, .42), (.10, .52), (.02, .55)], 18, .55)
    put("chapel", "timber", beam((-.6, ridge + 1.68, Z - .1), (.6, ridge + 1.68, Z - .1), .11, .11, 3), tone=.5)
    put("chapel", "rock", turn(block((2.2, .22, 1.2), 5, sub=3), 0, (0, -.02, Z + .75)), tone=.8)
    for i, (x, z, r) in enumerate(((4.6, 2.5, .2), (5.4, .4, -.15), (4.7, -1.9, .1), (-4.7, 1.2, -.2), (-5.2, -1.4, .1))):      # 이끼 낀 비석
        put("chapel", "menhir", turn(block((.62, 1.0 + .12 * (i % 3), .16), 60 + i, sub=3), r, (x, .34, z)), tone=.85)
        solid("chapel", (x, .4, z), (.6, 1, .25))
    solid("chapel", (0, 1.7, 0), (2 * X, 4.4, 2 * Z))
    for s in (-1, 1):
        solid("chapel", (s * X * .35, (y1 + ridge) / 2, 0), (X * .8, ridge - y1, 2 * Z))


def snapshot(piece):
    return {k: len(v) for k, v in H.S.items() if k[0] == piece}


def rotate_since(piece, before):
    """그 뒤로 놓은 것을 직각으로 돌린다"""
    for k, parts in H.S.items():
        if k[0] != piece:
            continue
        for i in range(before.get(k, 0), len(parts)):
            p = list(parts[i])
            v, n = np.array(p[0]), np.array(p[3])
            p[0], p[3] = np.stack([v[:, 2], v[:, 1], -v[:, 0]], -1), np.stack([n[:, 2], n[:, 1], -n[:, 0]], -1)
            parts[i] = tuple(p)


def watermill():
    """물레방앗간: 돌 아래층과 널 위층. 물레는 +x 벽 밖에 걸린다"""
    g = np.random.default_rng(316)
    X, Z, y0, y1, y2 = 3.4, 3.0, .3, 2.9, 5.2
    for i, s in enumerate(sides(X, Z)):
        face("watermill", "wall", s.a, s.b, -3.4, y1, s.out, 2.3, .9, 3 + i, rough=.05)
        bar("watermill", s, 0, y1 - .06, s.L, y1 - .06, .24, .18, i, .5)
        spots = ((-1.9 + X, 1.9 + X), (X,), (), (Z,))[i]
        holes = [(q, .38, y1 + .7, y1 + 1.6) for q in spots]
        planked("watermill", s, y1, y2, g, holes=holes, surface="driftwood")
        for q in holes:
            window("watermill", s, q[0], q[1], q[2], q[3], g)
        for x in (.1, s.L / 2, s.L - .1):
            if all(abs(x - q[0]) > .5 for q in holes):
                bar("watermill", s, x, y1, x, y2, .2, .13, 3, .5, off=.06)
    door("watermill", sides(X, Z)[0], X, .52, y0 + 2.0, g, lo=y0)
    ridge = y2 + Z * .95
    for e in (-1, 1):
        planked("watermill", Side((e * X, e * Z), (e * X, -e * Z), (e, 0)), y2 - .05, ridge, g, top=lambda t: y2 + (ridge - y2) * (1 - abs(2 * t - 1)), surface="driftwood")
    boards("watermill", X, Z, y2 + .03, ridge + .03, g, surface="shingle", row=.34, over=.55, gable=.5)
    chimney("watermill", -1.8, -.4, y2 - .2, ridge + .7, g)
    for z in (-.9, .9):                     # 굴대를 받치는 틀
        put("watermill", "timber", beam((X + 1.75, -4.5, z * 1.3), (X + 1.75, .55, z * .4), .24, .24, 4), tone=.5)
    put("watermill", "timber", beam((X + 1.75, .1, -.7), (X + 1.75, .1, .7), .26, .22, 5), tone=.5)
    for i in range(3):
        ring("watermill", "sack", (-2.3 + i * .55, .35, Z + .55 + .1 * (i % 2)), [(.0, -.35), (.24, -.33), (.27, -.05), (.22, .22), (.08, .32), (.1, .38), (0, .39)], 12, .75, 1, .5)
    solid("watermill", (0, 1, 0), (2 * X, 9, 2 * Z))
    solid("watermill", (X + 1.1, -.4, 0), (2.0, 5.2, 4.4))


def waterwheel():
    """물레. 원점은 굴대이고 x축을 따라 돈다. 반지름 2.3"""
    R = 2.3
    p = lambda a, r, x: np.array([x, np.cos(a) * r, np.sin(a) * r])
    put("waterwheel", "timber", log((-1.0, 0, 0), (1.0, 0, 0), .16, 3, sides=12)[0], tone=.5)
    for x in (-.55, .55):
        for i in range(8):
            put("waterwheel", "driftwood", beam(p(i / 8 * TAU, .1, x), p(i / 8 * TAU, R, x), .11, .09, i, up=(1., 0, 0)), tone=.6)
        for i in range(24):
            for r in (R, R - .42):
                put("waterwheel", "driftwood", beam(p(i / 24 * TAU, r, x), p((i + 1.04) / 24 * TAU, r, x), .07, .14, 30 + i, up=(1., 0, 0)), tone=.65)
    for i in range(24):
        a = i / 24 * TAU
        put("waterwheel", "driftwood", beam(p(a, R - .22, -.6), p(a, R - .22, .6), .48, .04, 60 + i, up=p(a + np.pi / 2, 1, 0)), tone=.6 + .3 * (i % 3) / 3)


def kiln():
    """숯가마: 흙을 덮은 둥근 더미. 꼭대기에서 연기가 난다"""
    g = np.random.default_rng(317)
    a, t = np.meshgrid(np.linspace(0, TAU, 49), np.linspace(0, 1, 15), indexing="ij")
    r = 2.9 * np.cos(t * np.pi / 2) ** .75 + .12
    y = 2.35 * np.sin(t * np.pi / 2) ** .9 - .1
    b = 1 + .05 * fbm(np.cos(a) * 3 + t * 4, np.sin(a) * 3, 5, 4)
    b[-1] = b[0]
    skin("kiln", "ground", np.stack([np.cos(a) * r * b, y * b, np.sin(a) * r * b], -1), 1.4, out=np.stack([np.cos(a), t + .1, np.sin(a)], -1), ao=np.clip(.5 + t, .5, 1), tone=.45)
    for i in range(34):
        q = i / 34 * TAU
        put("kiln", "bark", log((np.cos(q) * 3.15, .02, np.sin(q) * 3.15), (np.cos(q + .1) * 2.35, 1.0 + g.uniform(-.1, .2), np.sin(q + .1) * 2.35), .07, i, sides=7)[0], tone=.35)
    ring("kiln", "dark", (0, 2.2, 0), [(.26, .02), (.20, .14), (.12, .08), (0, .05)], 12, .2)
    for i in range(3):
        q = i * 2.1 + .6
        put("kiln", "dark", turn(block((.4, .3, .3), i, sub=2), -q, (np.cos(q) * 2.75, .25, np.sin(q) * 2.75)), tone=.15)
    for i in range(5):                      # 숯을 담은 자루
        ring("kiln", "sack", (3.9 + .5 * (i % 3), .33, -.6 + .55 * (i // 3) + .1 * i), [(.0, -.35), (.24, -.33), (.27, -.05), (.22, .22), (.08, .32), (.1, .38), (0, .39)], 12, .35, 1, .5)
    pile("kiln", (-4.6, 0, .4), 12)
    for i in range(12):
        q = i / 12 * TAU
        solid("kiln", (np.cos(q) * 1.6, .9, np.sin(q) * 1.6), (1.0, 2.2, 2.2), -q)


def lookout():
    """산적의 망대: 통나무 다리 넷 위의 마루와 지붕, 사다리, 둘레의 뾰족한 울짱"""
    g = np.random.default_rng(318)
    h = 6.4
    for x in (-1, 1):
        for z in (-1, 1):
            put("lookout", "bark", log((x * 2.1, -.8, z * 2.1), (x * 1.55, h + 2.6, z * 1.55), .15, int(x * 3 + z), sides=9)[0], tone=.7)
    for k in range(4):
        c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][k]
        q = lambda u, v, y: np.array([c * u - s * v, y, s * u + c * v])
        for y0_, y1_ in ((.4, 3.2), (3.2, 6.1)):
            r0, r1 = 2.08 - y0_ * .06, 2.08 - y1_ * .06
            put("lookout", "bark", log(q(r0, -r0, y0_), q(r1, r1, y1_), .08, k + 5, sides=7)[0], tone=.6)
            put("lookout", "bark", log(q(r0, r0, y0_), q(r1, -r1, y1_), .08, k + 9, sides=7)[0], tone=.6)
        put("lookout", "bark", log(q(1.72, -2.1, h - .1), q(1.72, 2.1, h - .1), .11, k + 2, sides=8)[0], tone=.65)
        for y in (h + .55, h + 1.05):
            put("lookout", "bark", log(q(1.95, -2.0, y), q(1.95, 2.0, y), .055, k + 20, sides=7)[0], tone=.7)
        for i in range(9):
            if k == 0 and i in (4, 5):
                continue
            put("lookout", "driftwood", beam(q(1.98, -1.9 + i * .47, h + .02), q(1.98, -1.9 + i * .47, h + 1.2 + g.uniform(-.1, .1)), .4, .04, i, up=q(1, 0, 0)), tone=g.uniform(.5, .9))
    for i in range(17):
        put("lookout", "driftwood", beam((-2.1, h + .02, -2.0 + i * .25), (2.1, h + .02, -2.0 + i * .25), .235, .06, i), tone=g.uniform(.5, .9))
    solid("lookout", (0, h - .05, 0), (4.2, .3, 4.2))
    for s in (-1, 1):                       # 지붕
        for j in range(9):
            f0, f1 = j / 9, (j + 1.15) / 9
            for i in range(18):
                z = -2.35 + (i + .3 * (j % 2)) * .27
                y = lambda f: h + 4.1 - 1.7 * f
                put("lookout", "shingle", beam((s * 2.5 * f0, y(f0), z), (s * 2.5 * f1, y(f1), z), .26, .03, i * 3 + j, up=UP), tone=g.uniform(.45, .9))
    for i in range(20):                     # 사다리
        put("lookout", "bark", log((2.95 - i * .042, .3 + i * .33, -.28), (2.95 - i * .042, .3 + i * .33, .28), .025, i, sides=5)[0], tone=.7)
    for z in (-.3, .3):
        put("lookout", "bark", log((3.0, -.2, z), (2.1, 7.2, z), .04, 3, sides=6)[0], tone=.7)
    n = 58
    for i in range(n):
        q = i / n * TAU
        if abs(np.angle(np.exp(1j * (q - np.pi)))) < .22:
            continue
        r = 9.5 + .3 * np.sin(i * 1.7)
        x, z = np.cos(q) * r, np.sin(q) * r
        t = 2.3 + g.uniform(-.2, .3)
        put("lookout", "bark", log((x, -1.6, z), (x + g.normal(0, .06), t, z + g.normal(0, .06)), .16, i, sides=7)[0], tone=.65)
        v = np.array([(x + np.cos(a) * .16, t - .02, z + np.sin(a) * .16) for a in np.linspace(0, TAU, 8)[:-1]] + [(x, t + .5, z)])
        k = np.arange(7)
        nn = np.vstack([np.stack([np.cos(np.linspace(0, TAU, 8)[:-1]), k * 0 + .4, np.sin(np.linspace(0, TAU, 8)[:-1])], -1), [[0, 1, 0]]])
        put("lookout", "logend", (v, H.fix(v, np.stack([k, (k + 1) % 7, k * 0 + 7], -1), nn), v[:, [0, 1]], nn, np.ones(8)), tone=.8)
        if i % 3 == 0:
            solid("lookout", (np.cos(q + .1) * 9.5, 1, np.sin(q + .1) * 9.5), (.4, 5, 3.3), -q - .1)
    for x in (-1, 1):
        for z in (-1, 1):
            solid("lookout", (x * 1.95, 3, z * 1.95), (.4, 7, .4))


def tent():
    """때 묻은 천막과 모닥불 자리"""
    for s in (-1, 1):
        u, w = np.meshgrid(np.linspace(-1.7, 1.7, 15), np.linspace(0, 1, 9), indexing="ij")
        sag = .10 * np.sin(w * np.pi) * (1 + .4 * np.sin(u * 4))
        Q = np.stack([u, 1.95 - 1.95 * w - sag, s * (1.45 * w)], -1)
        for o in (1, -1):
            skin("tent", "canvas", Q - np.array([0, .02 * (o < 0), 0]), 1.2, out=np.array([0, .7 * o, s * .7 * o]), tone=.5 if o > 0 else .3)
    for x in (-1.75, 1.75):
        put("tent", "bark", log((x, -.2, 0), (x, 2.1, 0), .05, int(x), sides=7)[0], tone=.7)
    put("tent", "bark", log((-1.9, 1.97, 0), (1.9, 1.97, 0), .045, 5, sides=7)[0], tone=.7)
    skin("tent", "straw", np.array([[(-1.4, .09, -1.0), (-1.4, .09, 1.0)], [(1.4, .09, -1.0), (1.4, .09, 1.0)]], float), .9, out=UP, tone=.6)
    for s in (-1, 1):
        solid("tent", (0, .6, s * .75), (3.4, 1.4, .5))


def barrow():
    """옛 무덤의 돌문. 둔덕(땅)의 앞면에 선다. 문은 +z"""
    g = np.random.default_rng(319)
    for x, w, h in ((-1.35, .9, 2.6), (1.35, 1.0, 2.7), (-2.7, 1.3, 2.2), (2.75, 1.3, 2.1), (-4.1, 1.3, 1.6), (4.1, 1.4, 1.5)):
        put("barrow", "menhir", turn(stone((w * 1.15, h + 1.6, .85), int(x * 9), sub=4), x * .05, (x, h / 2 - .5, -.12 * abs(x) + .1)), tone=g.uniform(.7, 1))
        solid("barrow", (x, h / 2, -.12 * abs(x)), (w * 1.05, h + .6, .8))
    put("barrow", "menhir", turn(stone((4.6, .95, 1.5), 41, sub=4), .02, (0, 2.95, .1)), tone=.9)
    solid("barrow", (0, 3.0, 0), (4.4, .9, 1.4))
    for k in range(5):                      # 안쪽으로 어두워지는 통로
        for e in (-1, 1):
            put("barrow", "menhir", turn(block((.4, 2.6, .9), 70 + k * 2 + e, sub=3), 0, (e * .98, 1.2, -.7 - k * .85)), tone=.6 - .1 * k)
        put("barrow", "menhir", turn(block((2.4, .35, .9), 90 + k, sub=3), 0, (0, 2.45, -.7 - k * .85)), tone=.5 - .08 * k)
    skin("barrow", "dark", np.array([[(-1, 0, -3.4), (-1, 2.4, -3.4)], [(1, 0, -3.4), (1, 2.4, -3.4)]], float), out=np.array([0, 0, 1.]), tone=.1)
    skin("barrow", "slab", np.array([[(-1, .04, -4.4), (-1, .04, 1.3)], [(1, .04, -4.4), (1, .04, 1.3)]], float), 1.8, out=UP, tone=.6)
    for e in (-1, 1):
        solid("barrow", (e * 1.0, 1.2, -2.2), (.4, 3, 4.4))
    solid("barrow", (0, 1.2, -3.5), (2.2, 3, .3))
    for r, y in ((.42, 1.75), (.26, 1.75), (.10, 1.75)):          # 문설주의 소용돌이 새김
        ring("barrow", "dark", (1.32, y, .52), [(r, -.0), (r + .035, .012), (r + .05, 0)], 22, .35, 2)
    for i, (x, z) in enumerate(((-4.6, 4.2), (4.9, 3.6), (-5.6, 1.5), (5.8, 1.0))):
        put("barrow", "menhir", turn(stone((.7, 2.2, .5), 80 + i, sub=4), i, (x, .5, z)), tone=.9)
        solid("barrow", (x, .6, z), (.6, 1.8, .5))


def spring():
    """더운 샘을 두른 돌"""
    g = np.random.default_rng(320)
    for i in range(26):
        q = i / 26 * TAU
        r = 3.3 + .35 * np.sin(q * 3 + 1)
        s = g.uniform(.6, 1.2)
        put("spring", "rock", turn(stone((s * 1.1, s * .75, s * .9), i, sub=3), g.uniform(0, 3), (np.cos(q) * r, g.uniform(-.05, .15), np.sin(q) * r)), tone=g.uniform(.55, 1))
        if i % 2 == 0 and i not in (6, 8):
            solid("spring", (np.cos(q) * r, .1, np.sin(q) * r), (.9, .8, .9))
    for i, (x, z, s) in enumerate(((-4.4, -2.2, 2.4), (-3.2, -4.0, 2.0), (-5.4, -.4, 1.7))):
        put("spring", "menhir", turn(stone((s * 1.3, s * 1.2, s), 40 + i, sub=4), i, (x, .3, z)), tone=.9)
        solid("spring", (x, .4, z), (s, s, s * .8))
    n = 40
    a, r = np.meshgrid(np.linspace(0, TAU, n + 1), np.linspace(0, 3.35, 7), indexing="ij")
    skin("spring", "pool", np.stack([np.cos(a) * r, .12 + 0 * a, np.sin(a) * r], -1), 2.0, out=UP, tone=1)
    skin("spring", "rock", np.stack([np.cos(a) * r, -.75 + .75 * (r / 3.35) ** 3, np.sin(a) * r], -1), 1.6, out=UP, tone=.8)
    put("spring", "driftwood", log((2.2, .55, 3.7), (4.4, .52, 2.6), .17, 4, sides=9)[0], tone=.8)
    solid("spring", (3.3, .4, 3.15), (2.4, .7, .4), .46)


def passcairn():
    g = np.random.default_rng(321)
    for i in range(70):
        y = g.random() ** 1.4 * 1.75
        r = (1.75 - y) * .62 * np.sqrt(g.random())
        q = g.uniform(0, TAU)
        s = g.uniform(.25, .5) * (1.1 - y * .3)
        put("passcairn", "rock", turn(stone((s, s * .6, s * .9), i, sub=2), g.uniform(0, 3), (np.cos(q) * r, y + .05, np.sin(q) * r)), tone=g.uniform(.55, 1))
    put("passcairn", "driftwood", log((0, 1.2, 0), (.08, 3.3, .03), .045, 4, sides=7)[0], tone=.8)
    for k, col in enumerate(("canvas", "sack", "canvas", "sack")):          # 지나는 사람이 매단 천
        q = k * 1.7
        u, w = np.meshgrid(np.linspace(0, 1, 8), np.linspace(-.5, .5, 4), indexing="ij")
        Q = np.stack([.06 + np.cos(q) * u * .8, 2.9 - .22 * k + w * .16 - .25 * u ** 1.5, np.sin(q) * u * .8 + .04 * np.sin(u * 6 + k)], -1)
        for o in (1, -1):
            skin("passcairn", col, Q, .5, out=np.array([-np.sin(q) * o, 0, np.cos(q) * o]), tone=.7)
    solid("passcairn", (0, .7, 0), (1.7, 1.8, 1.7))


def border():
    """두 나라의 경계석: 한 면에는 아우렌펠트의 이삭, 다른 면에는 벨마레의 물결"""
    put("border", "rock", turn(block((1.2, .4, 1.0), 1, sub=3), 0, (0, .0, 0)), tone=.8)
    put("border", "menhir", turn(block((.72, 2.3, .48), 2, sub=4), 0, (0, 1.2, 0)), tone=.95)
    put("border", "menhir", turn(block((.9, .22, .66), 3, sub=3), 0, (0, 2.42, 0)), tone=.9)
    for k in range(5):
        for e in (-1, 1):
            put("border", "gold", turn(stone((.06, .13, .04), k, sub=2), 0, (e * (.05 + .014 * k), 1.45 + k * .09, .245)), tone=.8)
    put("border", "gold", log((0, 1.2, .245), (0, 1.95, .245), .012, 1, sides=5)[0], tone=.8)
    for j in range(3):
        for i in range(8):
            f = lambda i: (-.24 + i * .06, 1.45 + j * .16 + .035 * np.sin(i * 1.57), -.248)
            put("border", "dark", log(f(i), f(i + 1), .014, i, sides=5, ends=False)[0], tone=.6)
    solid("border", (0, 1, 0), (.9, 2.6, .7))


SOUTH = [lakehouse, lakehigh, boathouse, netrack, smokehouse, stonehouse, stonehigh, press, barrels, vat, chapel, watermill, waterwheel, kiln, lookout, tent, barrow, spring, passcairn, border]
if __name__ == "__main__":
    H.S.clear()
    want = sys.argv[1:]
    for make in SOUTH:
        if not want or make.__name__ in want:
            make()
            print(make.__name__, flush=True)
    M.save(os.path.join(HERE, "../../game/wilds/models/south.glb") if not want else "/tmp/south_some.glb")
