"""왕의 길 옆 길가 여관의 안: 난로가 있는 큰 방과, 묵어 가는 손님방. 짓고 굽는 방법은 성(../castle/hall.py)과 같다.

/root/bv/bin/python roadinn.py geometry | look <이름>:<눈>:<볼 곳>[:각도] ... | bake <sky|sun|lamp|fire> <크기> <샘플> | light <크기>
그림의 축은 x가 동쪽, y가 북쪽(안쪽), z가 위. 문의 가운데 바닥이 원점이고 게임에서는 z = -y다.
"""
import importlib.util
import json
import os
import sys
import types

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))


def by_path(name, path):
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, path))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


sys.path.append(os.path.join(HERE, "../castle"))
T = by_path("city_inside", "../city/inside.py")      # 잔, 술통, 술청, 매단 고기
K = by_path("castle_hall", "../castle/hall.py")      # 상과 걸상, 초, 종이, 책
import castle_light  # noqa: E402
import layout   # noqa: E402
import rooms   # noqa: E402
from room import board, lathe, reveal, sack   # noqa: E402

I, B, Z, shade = T.I, T.B, T.Z, T.shade
B.OUT = castle_light.OUT = OUT = B.ROOT + "/roadinn"
castle_light.GAME = GAME = os.path.join(HERE, "../../game/roadinn")
I.F = T.F = 0.0
TIMBER, PLANK = "timber", "plank"
X0, X1, Y1, C = -6.8, 7.4, 7.2, 2.95
WALL = 3.90                      # 손님방을 가르는 벽의 서쪽 면
THICK = .13
DOOR = (.70, .95, 2.05)          # 손님방의 문: 남쪽 끝, 폭, 높이
FIRE = 3.65                      # 난로의 가운데
KW = dict(group="room")
HOLES = {"S": [(-5.0, .84), (-2.8, .84), (3.0, .70), (5.7, .84)], "N": [(-4.6, .84), (6.2, .84)], "E": [(3.6, .84)], "W": [(1.25, .74)]}      # 창의 가운데와 폭
LO, HI = .92, 1.95
rx = lambda a: [[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]]


def shell(b):
    rng = np.random.default_rng(31)
    y, k = -.05, 0
    while y < Y1 + .05:
        w, x = rng.uniform(.18, .27), X0 - .02
        while x < X1 + .1:
            l = min(rng.uniform(1.5, 3.0), X1 + .12 - x)
            board(b, [x, y, 0], [1, 0, 0], [0, 1, 0], l - .004, w - .005, 100 + k, color=shade((1.05, .92, .80), .2, rng))
            x, k = x + l, k + 1
        y += w
    b.panel("dark", [X0 - .05, -.05, -.02], [1, 0, 0], [0, 1, 0], X1 - X0 + .2, Y1 + .1, 1, 2, **KW)
    st = lambda s: dict(res=.07, disp=.012, height="white_rough_plaster", bulge=lambda u, v: .02 * T.B.L.fbm(u * .7, v * .7, s) if hasattr(T.B.L, "fbm") else .02 * K.fbm(u * .7, v * .7, s), **KW)
    for s, (side, o, U, w) in enumerate((("S", [X1, 0, 0], [-1, 0, 0], X1 - X0), ("N", [X0, Y1, 0], [1, 0, 0], X1 - X0), ("W", [X0, 0, 0], [0, 1, 0], Y1), ("E", [X1, Y1, 0], [0, -1, 0], Y1))):
        o, U = np.array(o, float), np.array(U, float)
        N = np.cross(U, Z)
        run = {"S": lambda c: X1 - c, "N": lambda c: c - X0, "W": lambda c: c, "E": lambda c: Y1 - c}[side]
        ops = []
        for c, ww in HOLES[side]:
            a = run(c) - ww / 2
            ops.append((a, a + ww, LO, HI))
            p = o + U * a + Z * LO
            reveal(b, "plaster", p, U, Z, ww, HI - LO, .16, 1.9, sides="lrtb")
            layout.window(b, p - U * .02 - Z * .01, U, ww + .04, HI - LO + .02, True, False, 40 + int(a * 10), .16)
            for z in (LO - .05, HI + .07):
                b.beam(TIMBER, p + U * -.16 + Z * (z - LO) + N * .02, p + U * (ww + .16) + Z * (z - LO) + N * .02, .15 if z > 1.5 else .10, .13, Z, tile=.8, seed=int(a * 7), color=shade(.9), **KW)
            b.lights.append(dict(at=(p + U * ww / 2 + Z * .52 - N * .10).tolist(), way=N.tolist(), w=ww, h=HI - LO, small=False))
        if side == "S":
            ops.append((X1 - .55, X1 + .55, 0, 2.08))
        b.panel("stone2" if side == "W" else "plaster", o, U, Z, w, C + .05, 1.9, openings=ops, uvoff=rng.random(2), **({**st(s), "disp": .045, "height": "stone_wall"} if side == "W" else st(s)))
        bk = dict(tile=.8, wob=.006, chamfer=.02, **KW)
        for z, t in ((.07, .15), (C - .12, .17)):         # 허리와 천장을 두르는 나무
            cuts = [0, X1 - .62, X1 + .62, w] if side == "S" and z < 1 else [0, w]
            for q in range(0, len(cuts), 2):
                b.beam(TIMBER, o + U * cuts[q] + N * .03 + Z * z, o + U * cuts[q + 1] + N * .03 + Z * z, t, .12, Z, seed=int(z * 9 + s + q), color=shade(.85), **bk)
        n = 6 if side in "SN" else 3
        for i in range(n + 1):
            a = w * i / n
            if all(abs(a - (h0 + h1) / 2) > (h1 - h0) / 2 + .10 for h0, h1, _, _ in ops) and side != "W":
                p = o + U * np.clip(a, .04, w - .04) + N * .03
                b.beam(TIMBER, p, p + Z * C, .16, .13, N, seed=int(a * 31 + s), color=shade(.9, .1, rng), **bk)
    # 천장
    for i, x in enumerate(np.arange(X0 - .1, X1 + .1, .24)):
        b.panel(PLANK, [x, -.1, C + rng.uniform(0, .006)], [0, 1, 0], [1, 0, 0], Y1 + .2, .234, 1.0, .8, uvoff=rng.random(2), color=shade((.92, .78, .64), .2, rng), **KW)
    b.panel("dark", [X0 - .15, -.15, C + .02], [0, 1, 0], [1, 0, 0], Y1 + .3, X1 - X0 + .3, 1, 2, **KW)
    for i, x in enumerate(np.linspace(X0 + .4, X1 - .4, 17)):
        b.beam(TIMBER, [x, 0, C - .08], [x, Y1, C - .08], .13, .17, Z, seed=500 + i, color=shade(.88, .16, rng), tile=.8, wob=.006, chamfer=.02, **KW)
    b.beam(TIMBER, [X0, 3.6, C - .28], [WALL, 3.6, C - .28], .26, .26, Z, seed=61, color=shade(.95), tile=.9, wob=.009, chamfer=.03, **KW)
    for x in (-2.3, 1.55):                       # 큰 방의 기둥 둘
        b.beam(TIMBER, [x, 3.6, 0], [x, 3.6, C - .4], .22, .22, [0, 1, 0], seed=int(x * 9), color=shade((1.05, .9, .75)), tile=.9, wob=.006, chamfer=.03, **KW)
        for s in (-1, 1):
            b.beam(TIMBER, [x, 3.6, C - .95], [x + s * .52, 3.6, C - .40], .12, .13, [0, 1, 0], seed=int(x * 5 + s), color=shade(.95), tile=.8, wob=.004, chamfer=.02, **KW)
        b.solid.append((x, 3.6, .26, .26, 2.5))
    # 가르는 벽
    d0, dw, dh = DOOR
    b.panel("plaster", [WALL, Y1, 0], [0, -1, 0], Z, Y1, C, 1.9, openings=[(Y1 - d0 - dw, Y1 - d0, 0, dh)], **st(7))
    b.panel("plaster", [WALL + THICK, 0, 0], [0, 1, 0], Z, Y1, C, 1.9, openings=[(d0, d0 + dw, 0, dh)], **st(8))
    for x, s in ((WALL - .02, -1), (WALL + THICK + .02, 1)):
        for y in (d0 - .06, d0 + dw + .06):
            b.beam(TIMBER, [x, y, 0], [x, y, dh + .02], .13, .12, [s, 0, 0], tile=.8, seed=int(y * 9 + s), wob=.004, chamfer=.015, color=shade(.9), **KW)
        b.beam(TIMBER, [x, d0 - .22, dh + .08], [x, d0 + dw + .22, dh + .08], .16, .13, Z, tile=.8, seed=4 + s, wob=.004, chamfer=.015, color=shade(.9), **KW)
        for y in (2.9, 4.4, 5.9):
            b.beam(TIMBER, [x, y, 0], [x, y, C], .15, .10, [s, 0, 0], tile=.8, seed=int(y * 7 + s), wob=.005, chamfer=.018, color=shade(.88), **KW)
        for z in (1.15,):
            b.beam(TIMBER, [x, 1.75, z], [x, Y1, z], .12, .09, Z, tile=.8, seed=int(z * 7 + s), wob=.005, chamfer=.018, color=shade(.88), **KW)
    for y, U in ((d0, [-1, 0, 0]), (d0 + dw, [1, 0, 0])):
        b.panel("plaster", [WALL + (THICK if U[0] < 0 else 0), y, 0], U, Z, THICK, dh, 1.9, .1, **KW)
    b.panel("plaster", [WALL, d0, dh], [0, 1, 0], [1, 0, 0], dw, THICK, 1.9, .1, **KW)
    # 열어 둔 손님방의 문
    for i in range(5):
        b.beam(PLANK, [WALL + THICK + .16 + .182 * i, d0 - .10, .015], [WALL + THICK + .16 + .182 * i, d0 - .10, dh - .03], .178, .034, [0, 1, 0], seed=i + 70, tile=1.0, chamfer=.006, wob=.001, color=shade((1.0, .82, .64), .12, rng), **KW)
    for z in (.4, 1.6):
        b.beam(PLANK, [WALL + THICK + .10, d0 - .07, z], [WALL + THICK + .96, d0 - .07, z], .11, .03, Z, seed=int(z * 9), tile=.8, chamfer=.006, wob=.001, color=shade((1.0, .82, .64)), **KW)
    b.solid.append((WALL + THICK + .5, d0 - .10, 1.0, .10, 2))


def front_door(b):
    rng = np.random.default_rng(3)
    for i in range(6):
        x = -.5 + (i + .5) / 6
        b.beam(PLANK, [x, -.07, .01], [x, -.07, 2.06], .163, .05, [0, 1, 0], seed=i + 5, tile=1.0, chamfer=.007, wob=.001, color=shade((.95, .76, .58), .14, rng), **KW)
    for z in (.36, 1.66):
        b.beam(PLANK, [-.48, -.03, z], [.48, -.03, z], .14, .035, Z, seed=int(z * 9), tile=.8, chamfer=.008, wob=.001, color=shade((.95, .76, .58)), **KW)
        b.beam("iron", [-.50, -.010, z], [.18, -.010, z], .05, .010, Z, tile=.5, chamfer=.003, wob=0, **KW)
    b.beam(TIMBER, [-.62, 0, 1.06], [.62, 0, 1.06], .09, .07, Z, seed=2, tile=.7, chamfer=.012, wob=.002, color=shade((1.1, .9, .7)), **KW)      # 빗장
    t = np.linspace(0, 2 * np.pi, 17)
    b.sweep("iron", np.array([.36, .005, .92]) + np.outer(np.cos(t), [1, 0, 0]) * .055 + np.outer(np.sin(t), Z) * .055, .013, .013, [0, 1, 0], chamfer=.004, wob=0, caps=False, tile=.5, **KW)
    for x in (-.62, .62):
        b.beam(TIMBER, [x, .02, 0], [x, .02, 2.1], .15, .15, [0, 1, 0], tile=.8, seed=int(x * 9), chamfer=.018, wob=.004, color=shade(.9), **KW)
    b.beam(TIMBER, [-.82, .02, 2.17], [.82, .02, 2.17], .19, .17, Z, tile=.8, seed=8, chamfer=.018, wob=.004, color=shade(.9), **KW)
    b.panel("dark", [.7, -.13, 0], [-1, 0, 0], Z, 1.4, 2.2, 1, 1, **KW)
    b.panel("sack", [.52, .22, .012], [-1, 0, 0], [0, 1, 0], 1.04, .62, .5, .1, color=(.75, .62, .42, 1), **KW) if False else rooms.rug(b, 0, .62, 0, 1.15, .7, "room", 4, ((.50, .40, .26), (.34, .26, .17)))


def settle(b, x, y, l, turn, seed):
    """등받이가 높은 긴 의자. turn이 0이면 북쪽(+y)을 본다"""
    i0 = len(b.parts)
    st = dict(tile=.9, wob=.002, chamfer=.010, color=shade((1.0, .80, .60)), **KW)
    b.beam(PLANK, [-l / 2, .22, .41], [l / 2, .22, .41], .42, .05, Z, seed=seed, **st)
    for i in range(5):
        b.beam(PLANK, [-l / 2, .02, .12 + .20 * (i + .5) + .02], [l / 2, .02, .12 + .20 * (i + .5) + .02], .196, .035, [0, 1, 0], seed=seed + i, **st)
    for e in (-1, 1):
        b.beam(PLANK, [e * l / 2, .20, 0], [e * l / 2, .20, .66], .44, .045, [1, 0, 0], .5, seed=seed + 9 + e, **st)
        b.beam(TIMBER, [e * l / 2, .02, 0], [e * l / 2, .02, 1.22], .06, .07, [0, 1, 0], seed=seed + 11 + e, **st)
    b.beam(TIMBER, [-l / 2 - .03, .02, 1.22], [l / 2 + .03, .02, 1.22], .07, .08, Z, seed=seed + 12, **st)
    c, s = np.cos(turn), np.sin(turn)
    for p in b.parts[i0:]:
        p["v"] = p["v"] @ np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]]).T + [x, y, 0]
    w, d = (l, .5) if abs(c) > .7 else (.5, l)
    b.solid.append((x - s * .2, y + c * .2, w, d, .6))


def roll(b, p, q, r, col, seed):
    """둘둘 만 옷감"""
    p, q = np.asarray(p, float), np.asarray(q, float)
    way = q - p
    l = np.linalg.norm(way)
    lathe(b, "wool", p, [(.001, .004), (r * .45, .0), (r * .5, .008), (r * .95, .004), (r, .012), (r * 1.01, l / 2), (r, l - .012), (r * .95, l - .004), (r * .5, l - .008), (.001, l - .004)], way / l, 18, .5, (*col, 1), "room")
    for t in (.25, .75):
        lathe(b, "rope", p + way * t, [(r * 1.0, -.007), (r * 1.045, 0), (r * 1.0, .007)], way / l, 18, .12, (.8, .65, .45, 1), "room")


def taproom(b, put):
    P = lambda name, x, y, a=0.0, s=1.0, z=0.0, tilt=None, color=(1, 1, 1, 1): put(name, [x, y, z], a, s, tilt, color, "room")
    rng = np.random.default_rng(12)
    h = types.SimpleNamespace(D=-X0 + I.W, L=9.9, H1=C + .03)
    fire = I.hearth(b, h, FIRE)
    b.solid.append((X0 + .36, FIRE, .85, 1.95, 2.0))
    settle(b, -4.75, 2.05, 1.5, np.pi * .0, 20)                  # 난로 쪽을 보는 긴 의자(남쪽)
    P("wooden_stool_02", -4.15, 4.95, .4, 2.2)
    rooms.rug(b, -4.6, 3.65, 0, 1.5, 1.9, "room", 9, ((.46, .20, .13), (.95, .72, .42)))
    for i in range(9):                                            # 난로 옆에 쌓은 장작
        q = np.array([X0 + .32, 5.15 + .15 * (i % 4) + .07 * (i // 4), .10 + .13 * (i // 4)])
        b.sweep(TIMBER, np.stack([q + [-.24, 0, 0], q + [0, .01, 0], q + [.26, 0, 0]]), .125, .125, Z, seed=i, tile=.7, chamfer=.04, wob=.006, color=(.75, .6, .46, 1), **KW)
    b.solid.append((X0 + .35, 5.4, .6, .7, .5))
    # 긴 상: 문의 왼쪽, 창가
    def long_table(x, y, l, seed):
        i0 = len(b.parts)
        K.table(b, 0, 0, .86, l, .755, seed)
        for e in (-1, 1):
            i1 = len(b.parts)
            K.bench(b, e * .78, 0, l - .3, seed + 5 + e)
            for p in b.parts[i1:]:
                p["v"] = p["v"] * [1, 1, .925]
        for p in b.parts[i0:]:
            p["v"] = p["v"] @ np.array([[0, -1, 0], [1, 0, 0], [0, 0, 1.]]).T + [x, y, 0]
        b.solid.append((x, y, l, 1.95, .75))
    long_table(-3.55, 1.02, 2.5, 40) if False else None
    long_table(2.25, 1.55, 2.3, 50)
    long_table(-3.9, 6.05, 2.5, 60)
    t = .755
    for x, y, a in ((1.55, 1.75, 2.6), (2.7, 1.30, .4), (-4.6, 6.2, 3.4), (-3.2, 5.85, -.5), (-3.1, 6.25, 1.0)):
        T.mug(b, [x, y, t], a)
    P("carved_wooden_plate", 2.15, 1.62, .4, .95, t)
    P("crust_long", 2.15, 1.62, .9, .9, t + .02)
    P("ceramic_pot", 2.95, 1.75, 1.0, .5, t)
    P("wooden_bowl_02", 1.75, 1.35, .2, 1.0, t)
    P("wooden_bowl_02", -4.15, 5.85, .2, 1.0, t)
    P("wooden_candlestick", 2.45, 1.6, 1, 1.0, t)
    b.candles.append([2.45, 1.6, t + .28])
    b.candles.append(T.candle(b, [-3.75, 6.1, t], .028, .12, used=True).tolist())
    lathe(b, "iron", [-3.75, 6.1, t], [(.001, 0), (.055, 0), (.065, .012), (.055, .008), (.001, .006)], n=14, tile=.3, group="room")
    # 바퀴 촛대 둘
    for x, y in ((-3.4, 3.4), (.2, 2.3)):
        b.candles += [list(map(float, q)) for q in T.wheel(b, x, y, 2.10, .44, 8, C)]
    # 술청: 안쪽 벽 앞
    a0, a1, y, top = -1.75, 1.75, 5.55, 1.06
    b.solid.append(T.counter(b, (a0, y), (a1, y), (0, 1), top, 400))
    for i, x in enumerate((a0 + .55, a0 + 1.45, a0 + 2.75)):
        P("wooden_stool_02", x, y - .42, i * 1.7, 2.3)
        b.solid.append((x, y - .42, .3, .3, .6))
    for x, a in ((a0 + .30, .3), (a0 + 1.05, 2.0), (a0 + 1.20, 1.0), (a0 + 2.45, -.7)):
        T.mug(b, [x, y + .18 + .06 * np.sin(x * 9), top], a)
    P("ceramic_pot", a0 + 1.85, y + .32, .6, .62, top)
    P("wooden_bowl_02", a0 + 3.05, y + .26, .6, 1.2, top)
    for i in range(4):
        P("food_apple_01", a0 + 3.05 + .05 * np.cos(i * 1.7), y + .26 + .05 * np.sin(i * 1.7), i, .9, top + .035 + .01 * i, rx(.3 * i))
    b.candles.append(T.candle(b, [a0 + .72, y + .25, top], .034, .16, used=True).tolist())
    K.book(b, a0 + 2.15, y + .26, top, .2)                       # 손님 이름을 적는 장부
    # 술통과 선반
    kw = dict(tile=.8, wob=.004, chamfer=.014, **KW)
    for yy in (Y1 - .82, Y1 - .16):
        b.beam(TIMBER, [a0 - .1, yy, .30], [a0 + 2.1, yy, .30], .12, .12, Z, seed=int(yy * 70), color=shade(.9), **kw)
        for x in (a0, a0 + 1.0, a0 + 2.0):
            b.beam(TIMBER, [x, yy, 0], [x, yy, .25], .11, .11, [1, 0, 0], seed=int(x * 30 + yy), color=shade(.9), **kw)
    for i in range(3):
        s, x = .92, a0 + .28 + .75 * i
        P("wine_barrel_01", x, Y1 - .06, 0, s, .36 + .345 * s, rx(np.pi / 2))
        e = np.array([x, Y1 - .06 - .93 * s, .36 + .345 * s - .22])
        lathe(b, TIMBER, e, [(.016, 0), (.018, .06), (.013, .10), (.017, .12), (.001, .125)], [0, -1, 0], 10, .3, shade((1.3, 1.05, .8)), "room")
        b.beam(TIMBER, e + [-.028, -.085, .02], e + [.028, -.085, .02], .012, .014, Z, tile=.3, chamfer=.003, wob=0, color=shade(1.2), **KW)
    b.solid.append((a0 + 1.0, Y1 - .45, 2.3, .95, 1.1))
    for z, sd in ((1.45, 451), (1.88, 461)):
        I.shelf(b, (a0 - .1, Y1), (a1 + .5, Y1), z, (0, -1), sd)
        x = a0 + .1
        while x < a1 + .35:
            k = rng.random()
            if k < .5:
                T.mug(b, [x, Y1 - .15, z + .016], rng.uniform(-2.4, -.8), (1.15, .92, .66) if rng.random() < .7 else (.8, .62, .45))
                x += .16
            elif k < .72:
                T.bottle(b, [x, Y1 - .14, z + .016], .043, .27, rng.choice(((.10, .20, .08), (.22, .12, .04), (.09, .11, .10)), axis=0))
                x += .13
            elif k < .88:
                for j in range(3):
                    P("wooden_bowl_02", x + .04, Y1 - .15, rng.uniform(0, 6), 1.1 - .05 * j, z + .016 + .035 * j)
                x += .24
            else:
                P("ceramic_pot", x + .03, Y1 - .15, rng.uniform(0, 6), .46, z + .016)
                x += .24
    P("wooden_crate_01", 1.15, Y1 - .42, .1, 1.0)
    P("wicker_basket_01", 1.15, Y1 - .42, .4, .9, .52)
    for i in range(6):
        P("crust_long", 1.13 + .025 * np.cos(i * 2.2), Y1 - .44 + .03 * np.sin(i * 1.7), i * .5, .75, .61 + .014 * i, rx(.9 + .1 * np.sin(i)))
    b.solid.append((1.15, Y1 - .42, .6, .6, .6))
    b.beam(TIMBER, [a0 - .3, y + .2, C - .25], [a1 + .3, y + .2, C - .25], .12, .14, Z, seed=88, color=shade(.95), **kw)
    for i in range(8):
        x = a0 + .15 + i * .17
        b.beam("iron", [x, y + .13, C - .31], [x, y + .13, C - .38], .007, .007, [1, 0, 0], tile=.3, chamfer=.001, wob=0, **KW)
        T.mug(b, np.array([x, y + .13, C - .515]), 1.55 + .2 * np.sin(i * 3.1))
    for x, n in ((a0 + 1.9, 6), (a0 + 2.12, 5)):
        T.string_of(b, [x, y + .2, C - .33], n, int(abs(x) * 10))
    T.ham(b, [a0 + 2.55, y + .2, C - .35], 1.0, 2)
    T.ham(b, [a0 + 3.0, y + .2, C - .35], .86, 5)
    for i, (x, tone) in enumerate(((a0 + 3.45, (.62, .50, .26)), (a0 - .15, (.42, .46, .22)))):
        T.bunch(b, [x, y + .2, C - .42], .34, tone, i + 3)
    # 상인 마르코의 짐: 궤짝과 옷감
    P("wooden_crate_01", 3.38, 6.75, .06, 1.0)
    P("wooden_crate_01", 3.40, 6.12, -.10, 1.0)
    P("treasure_chest", 3.42, 5.35, np.pi / 2, .80)
    for i, (col, z, dx) in enumerate((((.10, .34, .52), .60, 0), ((.62, .16, .13), .60, -.15), ((.72, .55, .18), .72, -.07), ((.36, .14, .34), .60, .15))):
        roll(b, [3.36 + dx, 5.90, z], [3.36 + dx + .02, 6.98, z], .066, col, i)
    b.solid += [(3.40, 6.45, .66, 1.3, .7), (3.42, 5.35, .7, .95, .6)]
    # 문 옆: 겉옷을 거는 못과 지팡이, 왕의 길 지도
    b.beam(TIMBER, [-2.0, .06, 1.66], [-.95, .06, 1.66], .03, .10, Z, seed=5, color=shade(1.1), **kw) if False else None
    b.beam(TIMBER, [.85, .05, 1.66], [2.2, .05, 1.66], .03, .10, Z, seed=5, color=shade(1.1), **kw)
    for i in range(5):
        b.beam(TIMBER, [.98 + .27 * i, .06, 1.65], [.98 + .27 * i, .17, 1.69], .022, .022, Z, tile=.4, chamfer=.006, wob=.001, seed=i, color=shade(1.2), **KW)
    for i, (x, col) in enumerate(((1.52, (.20, .17, .13)), (2.06, (.15, .20, .16)))):          # 걸어 둔 겉옷
        u, v = np.meshgrid(np.linspace(-1, 1, 25), np.linspace(0, 1, 22))
        w = .05 + .19 * np.clip(v * 3.2, 0, 1) ** .7 + .05 * v
        Q = np.stack([x + u * w, .10 + .055 * np.cos(u * 1.4) * np.clip(v * 4, 0, 1) + .022 * np.sin(u * 9 + i) * v, 1.68 - 1.12 * v + .03 * np.abs(u) ** 2 * -1], -1)
        b.grid("wool", Q, np.stack([u * w, v * 1.1], -1) / .6, np.stack([u * w, v * 1.1], -1), (*col, 1), flip=True, **KW)
    b.lamps += [list(map(float, T.lantern_at(b, put, 1.45, 4.55, C - .92, C, .35))), list(map(float, T.lantern_at(b, put, -5.9, 6.3, C - .90, C, 1.1, .9)))]
    return fire


def guestroom(b, put):
    P = lambda name, x, y, a=0.0, s=1.0, z=0.0, tilt=None, color=(1, 1, 1, 1): put(name, [x, y, z], a, s, tilt, color, "room")
    I.bed(b, 6.62, 5.98, 0, 1.0, (.55, .75, 1.15))               # 머리는 북쪽 벽
    I.bed(b, 4.75, 5.98, 0, 1.0, (1.15, .70, .50))
    b.solid += [(6.62, 5.98, 1.25, 2.15, .6), (4.75, 5.98, 1.25, 2.15, .6)]
    P("wooden_stool_02", 5.68, 6.72, .5, 2.2)
    P("wooden_candlestick", 5.68, 6.72, 1, .9, .435)
    b.candles.append([5.68, 6.72, .435 + .25])
    P("treasure_chest", 6.92, 4.32, -np.pi / 2 + np.pi, .85) if False else P("treasure_chest", 7.02, 2.35, np.pi / 2, .85)
    b.solid.append((7.02, 2.35, .7, 1.0, .6))
    i0 = len(b.parts)                                            # 세수하는 상
    K.table(b, 0, 0, .50, 1.05, .76, 130)
    for p in b.parts[i0:]:
        p["v"] = p["v"] @ np.array([[0, -1, 0], [1, 0, 0], [0, 0, 1.]]).T + [5.7, .42, 0]
    b.solid.append((5.7, .42, 1.1, .55, .8))
    P("wooden_bowl_02", 5.55, .42, .2, 1.9, .76)
    P("ceramic_pot", 6.02, .40, 1.0, .62, .76)
    rooms.rug(b, 5.68, 3.55, 0, 2.0, 1.35, "room", 5, ((.22, .34, .36), (.92, .78, .50)))
    b.lamps.append(list(map(float, T.lantern_at(b, put, 5.7, 3.4, C - .85, C, .35))))


def geometry():
    os.makedirs(OUT, exist_ok=True)
    for d in ("models", "textures"):
        os.makedirs(f"{GAME}/{d}", exist_ok=True)
    b = K.Builder()
    b.rock = K.righted(b.rock)
    sweep = b.sweep
    b.sweep = lambda *a, **k: sweep(*a, **{**k, "seed": abs(int(k.get("seed", 0)))})       # 자리에서 셈한 씨앗은 음수일 수 있다
    b.lights, b.candles, b.lamps, b.solid = [], [], [], []
    more = np.load(f"{B.ROOT}/bakery/models.npz")            # 빵은 빵집의 것
    put = K.placer({**{k: more[k] for k in more.files if k.startswith("crust")}, **B.models()})(b)
    shell(b)
    front_door(b)
    fire = [float(v) for v in taproom(b, put)]
    guestroom(b, put)
    for p in b.parts:                             # 모두 한 덩이로 굽는다. 유리만 방향을 가린다
        if p["mat"] == "glass":
            v = p["v"]
            p["group"] = "glassn" if np.ptp(v[:, 0]) > np.ptp(v[:, 1]) else "glass"
        elif p["group"] != "room":
            p["group"] = "room"
    w = B.Walls()
    a, c, q = DOOR[0], DOOR[0] + DOOR[1], WALL + THICK
    w.fence([(WALL, a), (WALL, 0), (X0, 0), (X0, Y1), (WALL, Y1), (WALL, c), (q, c), (q, Y1), (X1, Y1), (X1, 0), (q, 0), (q, a), (WALL, a)], high=3.2)
    w.add([[X0 - .1, -.1, 0], [X1 + .1, -.1, 0], [X1 + .1, Y1 + .1, 0], [X0 - .1, Y1 + .1, 0]], [(0, 1, 2), (0, 2, 3)])
    for x, y, p, r, *_ in b.solid:
        w.fence([(x - p / 2, y - r / 2), (x + p / 2, y - r / 2), (x + p / 2, y + r / 2), (x - p / 2, y + r / 2), (x - p / 2, y - r / 2)])
    for i, p in enumerate(b.parts):
        assert np.isfinite(p["v"]).all() and np.isfinite(p["lm"]).all(), (i, p["mat"])
    print("삼각형", sum(len(p["f"]) for p in b.parts), "texel", round(b.pack(2048, .029), 4), flush=True)
    json.dump(dict(fire=fire, windows=b.lights, candles=b.candles, lamps=b.lamps), open(OUT + "/hall.json", "w"), indent=1)
    B.collect(b, None)
    w.make()
    K.bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/hall.blend", compress=False)
    B.export(GAME + "/models", [("hall", "static"), ("collision", "collision")])
    game = lambda p: [round(float(p[0]), 3), round(float(p[2]), 3), round(-float(p[1]), 3)]
    json.dump(dict(fire=game(fire), candles=[game(p) for p in b.candles], lamps=[game(p) for p in b.lamps], windows=[game(p["at"]) for p in b.lights], solid=[[round(float(v), 3) for v in s[:4]] for s in b.solid],
                   box=[X0, X1, Y1, C], wall=WALL, door=DOOR), open(GAME + "/hall.json", "w"), ensure_ascii=False, indent="\t")


ALBEDO = {**B.HOME_ALBEDO, **K.ALBEDO}

if __name__ == "__main__":
    kind = sys.argv[1]
    if kind == "geometry":
        geometry()
    elif kind == "look":
        castle_light.look(sys.argv[2:], ALBEDO)
    elif kind == "bake":
        castle_light.bake(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), ALBEDO)
    elif kind == "light":
        castle_light.pack(int(sys.argv[2]))
