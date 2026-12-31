"""0.1.61 새 마을의 안: 호숫가 마을의 그물 주막(lakehall)과 포도 언덕 마을의 포도주 저장고(cellar).

/root/bv/bin/python southrooms.py <방> geometry | look <이름>:<눈>:<볼 곳>[:각도] ... | bake <sky|sun|lamp|fire> <크기> <샘플> | light <크기>
축과 방법은 길가 여관(../roadinn/roadinn.py)과 같다. x가 동쪽, y가 안쪽, z가 위. 문의 가운데 바닥이 원점이고 게임에서는 z = -y다.
"""
import importlib.util
import json
import os
import sys
import types

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("roadinn", os.path.join(HERE, "../roadinn/roadinn.py"))
R = importlib.util.module_from_spec(spec)
spec.loader.exec_module(R)
T, K, I, B, Z, shade, KW, rx = R.T, R.K, R.I, R.B, R.Z, R.shade, R.KW, R.rx
TIMBER, PLANK, ROCK = "timber", "plank", K.ROCK
light = R.castle_light
STONE = "stone2"


def spin(b, i0, a, at):
    c, s = np.cos(a), np.sin(a)
    for p in b.parts[i0:]:
        p["v"] = p["v"] @ np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.]]).T + np.asarray(at, float)


def window(b, side, c, ww, lo, hi, box, frame=True):
    """벽의 구멍과 창틀. 벽의 구멍 자리를 돌려준다"""
    X0, X1, Y1 = box
    o, U = {"S": ([X1, 0, 0], [-1, 0, 0]), "N": ([X0, Y1, 0], [1, 0, 0]), "W": ([X0, 0, 0], [0, 1, 0]), "E": ([X1, Y1, 0], [0, -1, 0])}[side]
    o, U = np.array(o, float), np.array(U, float)
    N = np.cross(U, Z)
    a = {"S": X1 - c, "N": c - X0, "W": c, "E": Y1 - c}[side] - ww / 2
    p = o + U * a + Z * lo
    R.reveal(b, STONE if not frame else PLANK, p, U, Z, ww, hi - lo, .18, 1.6, sides="lrtb")
    R.layout.window(b, p - U * .02 - Z * .01, U, ww + .04, hi - lo + .02, True, False, 40 + int(a * 10), .18)
    if frame:
        for z in (lo - .05, hi + .07):
            b.beam(TIMBER, p + U * -.16 + Z * (z - lo) + N * .02, p + U * (ww + .16) + Z * (z - lo) + N * .02, .13, .12, Z, tile=.8, seed=int(a * 7), color=shade(.9), **KW)
    b.lights.append(dict(at=(p + U * ww / 2 + Z * (hi - lo) / 2 - N * .12).tolist(), way=N.tolist(), w=ww, h=hi - lo, small=False))
    return a, a + ww, lo, hi


def planks(b, x0, x1, y0, y1, seed, tone=(1.0, .90, .80)):
    rng = np.random.default_rng(seed)
    y, k = y0 - .05, 0
    while y < y1 + .05:
        w, x = rng.uniform(.18, .27), x0 - .02
        while x < x1 + .1:
            l = min(rng.uniform(1.5, 3.0), x1 + .12 - x)
            R.board(b, [x, y, 0], [1, 0, 0], [0, 1, 0], l - .004, w - .005, seed * 9 + k, color=shade(tone, .2, rng))
            x, k = x + l, k + 1
        y += w
    b.panel("dark", [x0 - .05, y0 - .05, -.02], [1, 0, 0], [0, 1, 0], x1 - x0 + .2, y1 - y0 + .1, 1, 2, **KW)


def net(b, a, c, drop, wide, seed, n=26, m=15, r=.0035):
    """늘어뜨린 그물. a에서 c까지의 들보에 걸려 가운데가 처진다. 실은 가는 네모 줄이다"""
    a, c = np.asarray(a, float), np.asarray(c, float)
    way = c - a
    side = np.cross(way / np.linalg.norm(way), Z)
    u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m))
    P = a + u[..., None] * way + side * ((v - .5) * wide + .05 * np.sin(u * 9 + seed))[..., None]
    sag = drop * 4 * u * (1 - u) * (1 - .35 * (2 * v - 1) ** 2) + .05 * np.sin(u * 13 + v * 5 + seed) * (u * (1 - u) * 4)
    P[..., 2] -= sag
    for k in range(-m, n, 1):                                     # 두 방향의 빗금
        for s in (1, -1):
            ij = [(i, (k + i) if s > 0 else (n - 1 - k - i)) for i in range(m)]
            q = np.array([P[i, j] for i, j in ij if 0 <= j < n])
            if len(q) > 2:
                b.sweep("rope", q[::2] if len(q) > 5 else q, r * 2, r * 2, Z, chamfer=0, wob=0, caps=False, tile=.3, color=(.72, .66, .52, 1), seed=1, **KW)
    for e in (0, m - 1):
        b.sweep("rope", P[e], .016, .016, Z, chamfer=.003, wob=0, caps=False, tile=.2, color=(.85, .72, .5, 1), seed=2, **KW)
        for j in range(2, n - 1, 4):                              # 나무 찌
            R.lathe(b, TIMBER, P[e, j] - [.03, 0, 0], [(.001, 0), (.022, .006), (.028, .03), (.022, .054), (.001, .06)], [1, 0, 0], 9, .2, shade((1.3, .95, .62)), "room")


def fish(b, p, l, tone, seed, turn=0.0):
    """꼬리를 묶어 매단 말린 물고기. p는 꼬리의 자리"""
    t, a = np.meshgrid(np.linspace(0, 1, 13), np.linspace(0, 2 * np.pi, 9))
    w = l * (.02 + .20 * np.sin(np.pi * np.clip(t * .93 + .07, 0, 1)) ** .8 * (t > .12) + .10 * np.clip(.14 - t, 0, 1) * 4)
    d = np.where(t < .12, .006, .30 * w)
    x, y = np.cos(a) * w / 2, np.sin(a) * d / 1.2
    c, s = np.cos(turn), np.sin(turn)
    Q = np.stack([p[0] + x * c - y * s, p[1] + x * s + y * c, p[2] - t * l], -1)
    b.grid("wool" if False else PLANK, Q, np.stack([a / 6, t * l], -1) / .4 + seed * .17, np.stack([a * .02, t * l], -1), (*tone, 1), **KW)


def oar(b, p, q, seed):
    p, q = np.asarray(p, float), np.asarray(q, float)
    st = dict(tile=.8, wob=.001, chamfer=.012, color=shade((1.15, .95, .72)), seed=seed, **KW)
    b.beam(PLANK, p, q, .038, .038, [0, 1, 0] if abs((q - p)[1]) < .5 else [1, 0, 0], **st)
    w = (q - p) / np.linalg.norm(q - p)
    b.beam(PLANK, q - w * .1, q + w * .62, .15, .022, [0, 1, 0] if abs((q - p)[1]) < .5 else [1, 0, 0], **st)


def lakehall():
    """그물 주막. 지붕 밑이 다 보이는 널집, 큰 화덕, 천장에 넌 그물과 말린 물고기, 호수가 보이는 창"""
    X0, X1, Y1, C, TOP = -5.4, 5.4, 7.0, 2.45, 4.35
    box = (X0, X1, Y1)

    def make(b, put):
        P = lambda name, x, y, a=0.0, s=1.0, z=0.0, tilt=None, color=(1, 1, 1, 1): put(name, [x, y, z], a, s, tilt, color, "room")
        rng = np.random.default_rng(61)
        planks(b, X0, X1, 0, Y1, 61)
        holes = {"S": [(-3.1, .80), (3.1, .80)], "N": [(-3.2, .95), (-1.2, .95), (3.6, .95)], "E": [(2.0, .80), (5.0, .80)], "W": []}
        for s, (side, o, U, w) in enumerate((("S", [X1, 0, 0], [-1, 0, 0], X1 - X0), ("N", [X0, Y1, 0], [1, 0, 0], X1 - X0), ("W", [X0, 0, 0], [0, 1, 0], Y1), ("E", [X1, Y1, 0], [0, -1, 0], Y1))):
            o, U = np.array(o, float), np.array(U, float)
            N = np.cross(U, Z)
            ops = [window(b, side, c, ww, .95, 1.98, box) for c, ww in holes[side]]
            if side == "S":
                ops.append((X1 - .55, X1 + .55, 0, 2.08))
            gable = side in "WE"
            rows = 11 if not gable else 19
            z = 0.0
            for r in range(rows):                                 # 가로로 댄 널
                h = rng.uniform(.205, .245)
                a0, a1 = 0.0, w
                if gable and z + h / 2 > C:                       # 박공은 위로 갈수록 좁다
                    k = (z + h / 2 - C) / (TOP - C)
                    if k > .97:
                        break
                    a0, a1 = w / 2 * k - .06, w - w / 2 * k + .06
                elif not gable and z > C - .05:
                    break
                cuts = sorted([(p, q) for p, q, lo, hi in ops if lo < z + h - .02 and hi > z + .02])
                at = a0
                for p, q in cuts + [(a1, a1)]:
                    if p - at > .04:
                        b.beam(PLANK, o + U * at + Z * (z + h / 2) - N * .012, o + U * p + Z * (z + h / 2) - N * .012, .045, h + .002, Z, seg=.8, seed=int(rng.integers(999)), tile=1.1, chamfer=.010, wob=.002, color=shade((.86, .74, .62), .16, rng), **KW)
                    at = q
                z += h
            for h0, h1, lo, hi in ops:                            # 널이 끊긴 자리를 덮는 세로 틀
                for q in (h0 - .03, h1 + .03):
                    if lo > 0:
                        b.beam(TIMBER, o + U * q + N * .02 + Z * (lo - .1), o + U * q + N * .02 + Z * (hi + .12), .11, .10, N, seed=int(q * 9), tile=.8, chamfer=.014, wob=.003, color=shade(.9), **KW)
            b.panel("dark", o - N * .09 + U * -.1, U, Z, w + .2, C if not gable else C, 1, 1, openings=[(p + .1, q + .1, lo, hi) for p, q, lo, hi in ops], **KW)
            if gable:                                             # 박공 뒤의 어둠
                b.grid("dark", np.array([[o - N * .09 + Z * C, o - N * .09 + U * w + Z * C], [o - N * .09 + U * (w / 2 - .01) + Z * TOP, o - N * .09 + U * (w / 2 + .01) + Z * TOP]]), np.zeros((2, 2, 2)), None, **KW)
            n = 5 if not gable else 4
            for i in range(n + 1):
                a = w * i / n
                if all(abs(a - (h0 + h1) / 2) > (h1 - h0) / 2 + .16 for h0, h1, _, _ in ops):
                    p = o + U * np.clip(a, .06, w - .06) + N * .05
                    b.beam(TIMBER, p, p + Z * C, .17, .15, N, seed=int(a * 31 + s), color=shade(.85, .1, rng), tile=.8, wob=.006, chamfer=.022, **KW)
            b.beam(TIMBER, o + N * .05 + Z * (C - .02), o + U * w + N * .05 + Z * (C - .02), .19, .17, Z, seed=s + 5, color=shade(.85), tile=.8, wob=.006, chamfer=.022, **KW)
        # 지붕: 서까래와 널. 등마루는 동서로 뻗는다
        L = np.hypot(Y1 / 2, TOP - C)
        for side, y0, way in ((0, 0.0, 1), (1, Y1, -1)):
            V = np.array([0, way * Y1 / 2, TOP - C]) / L
            for i, x in enumerate(np.arange(X0 - .1, X1 + .1, .27)):
                o = np.array([x + (.264 if side else 0), y0, C + .10 + rng.uniform(0, .008)])
                b.panel(PLANK, o - V * .1, V, [1 - 2 * side, 0, 0], L + .16, .264, 1.0, .8, uvoff=rng.random(2), color=shade((.74, .62, .50), .2, rng), **KW)
            for i, x in enumerate(np.linspace(X0 + .25, X1 - .25, 13)):
                p = np.array([x, y0, C + .02])
                b.beam(TIMBER, p, p + V * (L + .02), .11, .14, np.cross(V, [1, 0, 0]), seed=300 + i + 20 * side, color=shade(.8, .14, rng), tile=.8, wob=.006, chamfer=.018, **KW)
        b.beam(TIMBER, [X0, Y1 / 2, TOP - .10], [X1, Y1 / 2, TOP - .10], .17, .20, Z, seed=8, color=shade(.85), tile=.8, wob=.008, chamfer=.022, **KW)
        for i, x in enumerate((-2.9, .15, 3.1)):                   # 가로지르는 들보와 왕대공
            b.beam(TIMBER, [x, 0, C - .02], [x, Y1, C - .02], .22, .24, Z, seed=71 + i, color=shade(.95), tile=.9, wob=.008, chamfer=.03, **KW)
            b.beam(TIMBER, [x, Y1 / 2, C + .1], [x, Y1 / 2, TOP - .18], .16, .16, [0, 1, 0], seed=81 + i, color=shade(.9), tile=.8, wob=.006, chamfer=.02, **KW)
            for s in (-1, 1):
                b.beam(TIMBER, [x, Y1 / 2 + s * .1, C + .35], [x, Y1 / 2 + s * 1.5, C + .98], .11, .12, [1, 0, 0], seed=91 + i, color=shade(.9), tile=.8, wob=.004, chamfer=.018, **KW)
        R.front_door(b)
        h = types.SimpleNamespace(D=-X0 + I.W, L=9.9, H1=TOP - .5)
        fy = 3.6
        fire = I.hearth(b, h, fy)
        b.solid.append((X0 + .36, fy, .85, 1.95, 2.0))
        R.settle(b, -3.55, 2.0, 1.5, 0, 20)
        P("wooden_stool_02", -3.1, 4.85, .4, 2.2)
        P("wooden_stool_02", -3.95, 5.15, 1.4, 2.2)
        for i in range(9):
            q = np.array([X0 + .32, 5.15 + .15 * (i % 4) + .07 * (i // 4), .10 + .13 * (i // 4)])
            b.sweep(TIMBER, np.stack([q + [-.24, 0, 0], q + [0, .01, 0], q + [.26, 0, 0]]), .125, .125, Z, seed=i, tile=.7, chamfer=.04, wob=.006, color=(.75, .6, .46, 1), **KW)
        b.solid.append((X0 + .35, 5.4, .6, .7, .5))

        def long_table(x, y, l, seed):
            i0 = len(b.parts)
            K.table(b, 0, 0, .86, l, .755, seed)
            for e in (-1, 1):
                i1 = len(b.parts)
                K.bench(b, e * .78, 0, l - .3, seed + 5 + e)
                for p in b.parts[i1:]:
                    p["v"] = p["v"] * [1, 1, .925]
            spin(b, i0, np.pi / 2, [x, y, 0])
            b.solid.append((x, y, l, 1.95, .75))
        long_table(-1.75, 5.75, 2.5, 60)                          # 호수를 보며 앉는 창가의 상
        long_table(2.55, 1.55, 2.4, 50)
        t = .755
        for x, y, a in ((-2.4, 5.95, 2.6), (-1.1, 5.55, .4), (-1.5, 6.0, 1.0), (1.9, 1.75, 3.4), (3.2, 1.35, -.5)):
            T.mug(b, [x, y, t], a)
        for x, y in ((-1.9, 5.7), (2.6, 1.6)):                    # 구운 물고기 접시
            P("carved_wooden_plate", x, y, .4, .95, t)
            i0 = len(b.parts)
            fish(b, [0, 0, 0], .30, (.95, .62, .34), 3)
            for p in b.parts[i0:]:
                p["v"] = p["v"] @ np.array(rx(np.pi / 2)).T + [x, y - .15, t + .045]
            P("crust_long", x + .32, y + .1, .9, .8, t + .02)
            P("wooden_bowl_02", x - .42, y + .08, .2, 1.0, t)
        P("wooden_candlestick", 2.2, 1.45, 1, 1.0, t)
        b.candles.append([2.2, 1.45, t + .28])
        P("wooden_candlestick", -1.45, 5.65, 1, 1.0, t)
        b.candles.append([-1.45, 5.65, t + .28])
        b.candles += [list(map(float, q)) for q in T.wheel(b, .15, 3.5, 2.02, .46, 8, C)]
        # 술청: 북동쪽
        a0, a1, y, top = 2.0, 4.6, 5.35, 1.06
        b.solid.append(T.counter(b, (a0, y), (a1, y), (0, 1), top, 400))
        for x, a in ((a0 + .3, .3), (a0 + .95, 2.0), (a0 + 1.1, 1.0), (a0 + 1.9, -.7)):
            T.mug(b, [x, y + .18 + .06 * np.sin(x * 9), top], a)
        P("ceramic_pot", a0 + 1.45, y + .30, .6, .6, top)
        P("wooden_bowl_02", a0 + 2.3, y + .26, .6, 1.2, top)
        b.candles.append(T.candle(b, [a0 + .65, y + .26, top], .034, .16, used=True).tolist())
        for i in range(2):
            s, x = .86, a0 + .55 + .85 * i
            P("wine_barrel_01", x, Y1 - .55, 0, s, 0)
            R.lathe(b, TIMBER, [x, Y1 - .55 - .30 * s, .22], [(.016, 0), (.018, .06), (.013, .10), (.017, .12), (.001, .125)], [0, -1, 0], 10, .3, shade((1.3, 1.05, .8)), "room")
            b.solid.append((x, Y1 - .55, .66, .66, .9))
        P("wooden_crate_01", 4.55, Y1 - .45, .1, 1.0)
        P("wicker_basket_01", 4.55, Y1 - .45, .4, .9, .52)
        for i in range(7):                                        # 바구니의 물고기
            i0 = len(b.parts)
            fish(b, [0, 0, 0], .26, ((.62, .66, .70), (.55, .58, .56), (.74, .70, .62))[i % 3], i)
            for p in b.parts[i0:]:
                p["v"] = p["v"] @ np.array(rx(np.pi / 2 + .2)).T
            spin(b, i0, i * .9, [4.55 + .05 * np.cos(i * 2.2), Y1 - .45 + .05 * np.sin(i * 1.7), .66 + .018 * i])
        b.solid.append((4.55, Y1 - .45, .6, .6, .6))
        # 매단 물고기: 화덕 위의 막대와 술청 위의 막대
        for x0, x1, yy, zz, n in ((-4.95, -3.0, 5.35, 2.22, 9), (2.1, 4.6, 4.75, 2.24, 11), (-4.9, -3.0, 1.35, 2.22, 8)):
            b.beam(TIMBER, [x0, yy, zz], [x1, yy, zz], .045, .045, Z, tile=.5, seed=int(yy * 9), chamfer=.012, wob=.003, color=shade(1.0), **KW)
            for e in (x0 + .12, x1 - .12):
                b.sweep("rope", np.array([[e, yy, zz], [e, yy, zz + .35], [e, yy, C + .02 + min(yy, Y1 - yy) * (TOP - C) / (Y1 / 2)]]), .012, .012, [0, 1, 0], chamfer=.002, wob=0, caps=False, tile=.2, color=(.8, .68, .48, 1), **KW)
            for i in range(n):
                x = x0 + (i + .5) * (x1 - x0) / n
                fish(b, [x, yy, zz - .05], rng.uniform(.30, .42), rng.choice(((.74, .56, .34), (.80, .66, .44), (.60, .44, .26)), axis=0), i, np.pi / 2 + rng.uniform(-.35, .35))
                b.sweep("rope", np.array([[x, yy, zz + .025], [x, yy + .004, zz - .02], [x, yy, zz - .06]]), .008, .008, [1, 0, 0], chamfer=0, wob=0, caps=False, tile=.2, color=(.8, .68, .48, 1), **KW)
        net(b, [-2.9, 1.1, C + .18], [.15, 1.4, C + .18], .50, 1.7, 1)
        net(b, [.15, 5.4, C + .18], [3.1, 2.9, C + .18], .42, 1.5, 4)
        # 벽: 노, 밧줄, 등
        for i, zz in enumerate((1.30, 1.62)):
            oar(b, [X1 - .10, 6.5, zz], [X1 - .10, 5.95 - 2.9, zz + .02], 7 + i) if False else None
        oar(b, [X1 - .16, .55, .05], [X1 - .10, .75, 2.05], 7)
        oar(b, [X1 - .16, .85, .05], [X1 - .10, .95, 1.98], 9)
        for i, (x, zz) in enumerate(((1.0, 1.70), (1.42, 1.66))):   # 문 옆의 밧줄 타래
            a = np.linspace(0, 2 * np.pi * 5, 90)
            r = .135 + .012 * np.sin(a * .7 + i)
            b.sweep("rope", np.stack([x + r * np.cos(a), .10 + .012 * np.linspace(0, 5, 90), zz + r * 1.25 * np.sin(a)], -1), .020, .020, [0, 1, 0], chamfer=.004, wob=0, tile=.2, color=(.86, .74, .52, 1), **KW)
            b.beam("iron", [x, .03, zz + .15], [x, .20, zz + .17], .016, .016, Z, tile=.3, chamfer=.003, wob=0, **KW)
        P("wicker_basket_01", -1.45, .42, .4, 1.15)
        P("wicker_basket_01", -1.98, .40, 1.4, 1.0)
        b.solid.append((-1.7, .42, 1.0, .5, .4))
        R.rooms.rug(b, -3.2, 3.6, 0, 1.4, 1.9, "room", 9, ((.18, .30, .38), (.90, .80, .56)))
        b.lamps += [list(map(float, T.lantern_at(b, put, -2.9, 5.0, C - .80, C, .35))), list(map(float, T.lantern_at(b, put, 3.1, 4.2, C - .74, C, 1.1, .9)))]
        return fire
    return dict(box=(X0, X1, Y1, C), make=make)


def cellar():
    """포도주 저장고. 돌로 쌓은 둥근 천장 아래 큰 통이 두 줄로 누워 있고, 안쪽에 맛보는 상이 있다"""
    X0, X1, Y1, C, TOP = -3.3, 3.3, 12.6, 1.55, 3.55
    box = (X0, X1, Y1)

    def make(b, put):
        P = lambda name, x, y, a=0.0, s=1.0, z=0.0, tilt=None, color=(1, 1, 1, 1): put(name, [x, y, z], a, s, tilt, color, "room")
        rng = np.random.default_rng(71)
        K.slabs(b, X0, X1, 0, Y1, 0, 5, .78, (.62, .56, .50), inlay=False)
        R_ = X1
        # 벽과 이어진 둥근 천장
        th = np.linspace(0, np.pi, 41)
        cross = np.concatenate([[[X1, z] for z in np.linspace(0, C, 13)[:-1]], np.stack([R_ * np.cos(th), C + (TOP - C) * np.sin(th)], -1), [[X0, z] for z in np.linspace(C, 0, 13)[1:]]])
        s_ = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(cross, axis=0).T))])
        ys = np.linspace(0, Y1, 90)
        hm = R.K.fbm
        P_ = np.stack([np.broadcast_to(cross[None, :, 0], (90, len(cross))), np.broadcast_to(ys[:, None], (90, len(cross))), np.broadcast_to(cross[None, :, 1], (90, len(cross)))], -1).copy()
        nrm = np.stack([-cross[:, 0] / X1, np.zeros(len(cross)), -np.maximum(cross[:, 1] - C, 0) / (TOP - C)], -1)
        uv = np.stack(np.broadcast_arrays(ys[:, None], s_[None]), -1)
        P_ += nrm[None] * (.03 * hm(uv[..., 0] * 1.7, uv[..., 1] * 1.7, 5) * np.minimum(1, np.minimum(s_, s_[::-1]) / .3)[None])[..., None]
        b.grid(STONE, P_, uv / 1.7, uv, shade((.98, .92, .84)), flip=True, **KW)
        # 두 끝의 벽. 남쪽에는 문, 북쪽에는 높은 창
        for side, y, U in (("S", 0, -1), ("N", Y1, 1)):
            o, UU = np.array([-U * X1, y, 0.]), np.array([U, 0, 0.])
            ops = [(X1 - .55, X1 + .55, 0, 2.08)] if side == "S" else [window(b, "N", 0, .74, 2.05, 2.75, box, False)]
            if side == "S":
                ops += [window(b, "S", c, .5, 1.35, 1.95, box, False) for c in (-1.75, 1.75)]
            q = lambda u, v: (v > C) * 0
            b.panel(STONE, o, UU, Z, 2 * X1, TOP + .05, 1.7, openings=ops, disp=.03, height="stone_wall", res=.08, **KW)
        for y in (3.15, 6.3, 9.45):                               # 천장을 받치는 돌띠
            t = np.linspace(0, np.pi, 19)
            arc = np.concatenate([[[X1 - .10, y, 0], [X1 - .10, y, C * .5]], np.stack([(R_ - .10) * np.cos(t), np.full(19, y), C + (TOP - C - .10) * np.sin(t)], -1), [[X0 + .10, y, C * .5], [X0 + .10, y, 0]]])
            b.sweep(ROCK, arc, .34, .22, [0, 1, 0], tile=1.4, chamfer=.03, wob=.004, seed=int(y * 9), color=shade((.92, .84, .74)), caps=False, **KW)
        R.front_door(b)
        # 큰 통 두 줄. 배는 통로를 본다
        s = 1.72
        r = .345 * s
        for side in (-1, 1):
            for i, y in enumerate((2.35, 3.95, 5.5, 7.1)):
                x = side * (X1 - .98)
                P("wine_barrel_01", x + side * .80, y, 0, s, r + .22, np.array([[0, 0, -side], [0, 1, 0], [side, 0, 0]]) if side < 0 else np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]]), shade((1.0, .88, .76), .1, rng))
                for e in (-.42, .52):
                    b.beam(TIMBER, [x + side * e, y - .55, .12], [x + side * e, y + .55, .12], .20, .24, Z, seed=int(y * 9 + e), tile=.8, chamfer=.02, wob=.005, color=shade(.85), **KW)
                f = np.array([x - side * .81, y, .38])
                R.lathe(b, TIMBER, f, [(.022, 0), (.024, .07), (.017, .12), (.022, .15), (.001, .155)], [-side, 0, 0], 10, .3, shade((1.4, 1.1, .8)), "room")
                b.beam(TIMBER, f + [-side * .10, 0, .02], f + [-side * .10, 0, .10], .016, .035, [0, 1, 0], tile=.3, chamfer=.003, wob=0, color=shade(1.3), **KW)
            b.solid.append((side * (X1 - .85), 4.7, 1.75, 6.2, 1.5))
        # 맛보는 상
        i0 = len(b.parts)
        K.table(b, 0, 0, .9, 2.4, .76, 90)
        for e in (-1, 1):
            K.bench(b, e * .80, 0, 2.0, 95 + e)
        spin(b, i0, 0, [0, 10.6, 0])
        b.solid.append((0, 10.6, 1.95, 2.4, .8))
        t = .76
        for x, y, a in ((-.22, 10.2, 1.0), (.25, 10.75, 2.4), (-.2, 11.2, .2)):
            T.mug(b, [x, y, t], a)
        for x, y, col in ((.12, 10.35, (.12, .20, .07)), (-.05, 10.9, (.20, .10, .05)), (.05, 11.35, (.10, .16, .08))):
            T.bottle(b, [x, y, t], .045, .29, col)
        P("carved_wooden_plate", .22, 11.1, .5, .9, t)
        for i in range(26):                                       # 접시의 포도
            a, q = i * 2.4, .012 * (i % 13) ** .75
            z = t + .035 + .017 * (i // 13)
            b.rock("glazed" if False else "wool", [.22 + q * 1.6 * np.cos(a), 11.1 + q * 1.6 * np.sin(a), z], [.021, .021, .021], n=3, rough=0, tile=.2, seed=i, color=(.16, .05, .20, 1), **KW)
        P("wooden_candlestick", 0, 10.6, 1, 1.0, t)
        b.candles.append([0, 10.6, t + .28])
        K.book(b, -.25, 10.62, t, .2)
        # 병 선반: 안쪽 벽의 두 구석
        for side in (-1, 1):
            x0, x1 = sorted((side * 1.15, side * 2.75))
            for zz in (.42, .86, 1.30):
                b.beam(PLANK, [x0, Y1 - .20, zz], [x1, Y1 - .20, zz], .30, .035, Z, seed=int(zz * 90 + side), tile=.9, chamfer=.006, wob=.001, color=shade((.95, .78, .60)), **KW)
                for k in range(8):
                    x = x0 + .14 + k * .19
                    if rng.random() < .84:                        # 눕혀 둔 병
                        T.bottle(b, [x, Y1 - .20 + rng.uniform(-.02, .02), zz + .018], .042, .27, rng.choice(((.10, .20, .08), (.22, .12, .04), (.09, .11, .10)), axis=0))
            for x in (x0, x1):
                b.beam(TIMBER, [x, Y1 - .20, 0], [x, Y1 - .20, 1.62], .30, .05, [1, 0, 0], .5, seed=int(x * 9), tile=.9, chamfer=.01, wob=.002, color=shade(.95), **KW)
            b.solid.append(((x0 + x1) / 2, Y1 - .2, 1.7, .4, 1.6))
        # 문 옆: 포도 바구니와 작은 통, 깔때기 노릇을 하는 그릇
        P("wine_barrel_01", -2.55, .75, .3, .92)
        b.solid.append((-2.55, .75, .7, .7, .9))
        P("ceramic_pot", -2.55, .75, .6, .7, .86)
        P("wicker_basket_01", 2.2, .70, .4, 1.3)
        P("wicker_basket_01", 2.78, 1.0, 1.4, 1.15)
        for x, y, q in ((2.2, .70, 1.3), (2.78, 1.0, 1.15)):
            for i in range(46):
                a, rr = i * 2.4, .155 * q * (i / 46) ** .5
                b.rock("wool", [x + rr * np.cos(a), y + rr * np.sin(a), .20 * q + .07 * (1 - i / 46) + .01 * np.sin(i * 5)], [.030, .030, .030], n=3, rough=0, tile=.2, seed=i, color=((.15, .05, .19, 1), (.22, .07, .20, 1), (.11, .05, .17, 1))[i % 3], **KW)
        b.solid.append((2.5, .85, 1.0, .8, .4))
        T.ladder if False else None
        for x, y in ((-X1 + .22, 1.35), (X1 - .22, 8.55), (-X1 + .22, 8.55)):    # 벽의 촛대
            b.beam("iron", [x - np.sign(x) * -.16, y, 1.50], [x - np.sign(x) * .10, y, 1.50], .02, .03, Z, tile=.3, chamfer=.004, wob=0, **KW)
            q = [x - np.sign(x) * .10, y, 1.51]
            R.lathe(b, "iron", q, [(.001, 0), (.05, 0), (.06, .012), (.05, .008), (.001, .006)], n=14, tile=.3, group="room")
            b.candles.append(T.candle(b, [q[0], q[1], q[2] + .008], .026, .14, used=True).tolist())
        b.lamps += [list(map(float, T.lantern_at(b, put, 0, 3.15, 2.25, TOP - .1, .35))), list(map(float, T.lantern_at(b, put, 0, 7.9, 2.25, TOP, 1.1)))]
        return None
    return dict(box=(X0, X1, Y1, C), make=make)


def geometry(name):
    room = ROOMS[name]()
    os.makedirs(OUT, exist_ok=True)
    for d in ("models", "textures"):
        os.makedirs(f"{GAME}/{d}", exist_ok=True)
    b = K.Builder()
    b.rock = K.righted(b.rock)
    sweep = b.sweep
    b.sweep = lambda *a, **k: sweep(*a, **{**k, "seed": abs(int(k.get("seed", 0)))})
    b.lights, b.candles, b.lamps, b.solid = [], [], [], []
    more = np.load(f"{B.ROOT}/bakery/models.npz")
    put = K.placer({**{k: more[k] for k in more.files if k.startswith("crust")}, **B.models()})(b)
    fire = room["make"](b, put)
    fire = [float(v) for v in fire] if fire is not None else None
    for p in b.parts:
        if p["mat"] == "glass":
            v = p["v"]
            p["group"] = "glassn" if np.ptp(v[:, 0]) > np.ptp(v[:, 1]) else "glass"
        else:
            p["group"] = "room"
    X0, X1, Y1, C = room["box"]
    w = B.Walls()
    w.fence([(X0, 0), (X0, Y1), (X1, Y1), (X1, 0), (X0, 0)], high=3.6)
    w.add([[X0 - .1, -.1, 0], [X1 + .1, -.1, 0], [X1 + .1, Y1 + .1, 0], [X0 - .1, Y1 + .1, 0]], [(0, 1, 2), (0, 2, 3)])
    for x, y, p, r, *_ in b.solid:
        w.fence([(x - p / 2, y - r / 2), (x + p / 2, y - r / 2), (x + p / 2, y + r / 2), (x - p / 2, y + r / 2), (x - p / 2, y - r / 2)])
    for i, p in enumerate(b.parts):
        assert np.isfinite(p["v"]).all() and np.isfinite(p["lm"]).all(), (i, p["mat"])
    print("삼각형", sum(len(p["f"]) for p in b.parts), sorted({p["mat"] for p in b.parts}), "texel", round(b.pack(2048, .029), 4), flush=True)
    json.dump(dict(fire=fire or [0, -9, -9], windows=b.lights, candles=b.candles, lamps=b.lamps), open(OUT + "/hall.json", "w"), indent=1)
    B.collect(b, None)
    w.make()
    K.bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/hall.blend", compress=False)
    B.export(GAME + "/models", [("hall", "static"), ("collision", "collision")])
    game = lambda p: [round(float(p[0]), 3), round(float(p[2]), 3), round(-float(p[1]), 3)]
    json.dump(dict(fire=game(fire) if fire else [], candles=[game(p) for p in b.candles], lamps=[game(p) for p in b.lamps], windows=[game(p["at"]) for p in b.lights], solid=[[round(float(v), 3) for v in s[:4]] for s in b.solid],
                   box=[X0, X1, Y1, C]), open(GAME + "/hall.json", "w"), ensure_ascii=False, indent="\t")


ROOMS = {"lakehall": lakehall, "cellar": cellar}

if __name__ == "__main__":
    name, kind = sys.argv[1:3]
    B.OUT = light.OUT = OUT = f"{B.ROOT}/{name}"
    light.GAME = GAME = os.path.join(HERE, "../../game/" + name)
    if kind == "geometry":
        geometry(name)
    elif kind == "look":
        light.look(sys.argv[3:], R.ALBEDO)
    elif kind == "bake":
        light.bake(sys.argv[3], int(sys.argv[4]), int(sys.argv[5]), R.ALBEDO)
    elif kind == "light":
        light.pack(int(sys.argv[3]))
