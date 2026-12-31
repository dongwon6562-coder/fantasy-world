"""0.1.62 북쪽 산지의 안: 광산 마을의 광부 밥집(minehall), 구름 목장의 치즈 굽는 집(dairy), 버려진 은광(silvermine).

쓰는 법과 축은 ../southrooms/southrooms.py와 같다. /root/bv/bin/python northrooms.py <방> geometry | look ... | bake ... | light ...
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../southrooms"))
import southrooms as S
from southrooms import R, T, K, I, B, Z, shade, KW, rx, TIMBER, PLANK, ROCK, STONE, light, spin, window, planks

fbm = K.fbm


def long_table(b, x, y, l, seed):
    i0 = len(b.parts)
    K.table(b, 0, 0, .86, l, .76, seed)
    for e in (-1, 1):
        i1 = len(b.parts)
        K.bench(b, e * .78, 0, l - .3, seed + 5 + e)
        for p in b.parts[i1:]:
            p["v"] = p["v"] * [1, 1, .93]
    spin(b, i0, np.pi / 2, [x, y, 0])
    b.solid.append((x, y, l, 1.95, .75))


def ceiling(b, X0, X1, Y1, C, seed, step=.98):
    """들보와 그 위의 널"""
    rng = np.random.default_rng(seed)
    b.panel("dark", [X1 + .2, -.1, C + .035], [-1, 0, 0], [0, 1, 0], X1 - X0 + .4, Y1 + .2, 1.0, 2.0, **KW)      # 널 사이로 빛이 새지 않게 덮는다
    for x in np.arange(X0 - .05, X1 + .1, .27):
        b.panel(PLANK, [x + .264, 0, C + .02], [-1, 0, 0], [0, 1, 0], .264, Y1, 1.85, .8, uvoff=(rng.integers(7) / 7, rng.random()),      # 널의 결은 그림의 세로 방향이다
                 color=shade((.60, .50, .41), .2, rng), **KW)
    for i, y in enumerate(np.arange(.5, Y1, step)):
        b.beam(TIMBER, [X0, y, C - .07], [X1, y, C - .07], .17, .20, Z, seed=seed + i, color=shade(.80, .12, rng), tile=.9, wob=.010, chamfer=.03, **KW)
    b.beam(TIMBER, [(X0 + X1) / 2, 0, C - .26], [(X0 + X1) / 2, Y1, C - .26], .26, .26, Z, seed=seed + 50, color=shade(.85), tile=.9, wob=.012, chamfer=.04, **KW)


def pick(b, p, q, seed):
    """곡괭이: 자루와 구부러진 날"""
    p, q = np.asarray(p, float), np.asarray(q, float); w = (q - p) / np.linalg.norm(q - p); s = np.cross(w, [0, 1, 0] if abs(w[1]) < .8 else [1, 0, 0]); s /= np.linalg.norm(s)
    b.beam(PLANK, p, q, .035, .035, s, tile=.8, wob=.002, chamfer=.010, color=shade((1.1, .88, .64)), seed=seed, **KW)
    k = np.linspace(-1, 1, 9)
    b.sweep("iron", np.array([q - w * (.03 + .09 * v * v) + s * .27 * v for v in k]), .034, .030, w, chamfer=.006, wob=0, tile=.3, color=(.7, .7, .74, 1), **KW)


def minehall():
    """광부 밥집. 막돌 벽과 낮은 들보, 큰 화덕, 긴 상 둘, 등과 곡괭이가 걸린 벽"""
    X0, X1, Y1, C = -4.6, 4.6, 8.4, 2.55
    box = (X0, X1, Y1)

    def make(b, put):
        P = lambda name, x, y, a=0.0, s=1.0, z=0.0, tilt=None, color=(1, 1, 1, 1): put(name, [x, y, z], a, s, tilt, color, "room")
        rng = np.random.default_rng(161)
        K.slabs(b, X0, X1, 0, Y1, 0, 7, .70, (.52, .48, .44), inlay=False)
        holes = {"S": [(-2.6, .72)], "N": [(-2.2, .8), (1.0, .8)], "E": [(2.4, .72)], "W": []}
        for side, o, U, w in (("S", [X1, 0, 0], [-1, 0, 0], X1 - X0), ("N", [X0, Y1, 0], [1, 0, 0], X1 - X0), ("W", [X0, 0, 0], [0, 1, 0], Y1), ("E", [X1, Y1, 0], [0, -1, 0], Y1)):
            ops = [window(b, side, c, ww, 1.05, 1.85, box) for c, ww in holes[side]]
            if side == "S":
                ops.append((X1 - .55, X1 + .55, 0, 2.08))
            b.panel(STONE, o, U, Z, w, C + .05, 1.6, openings=ops, disp=.035, height="stone_wall", res=.08, color=shade((.84, .78, .70)), **KW)
        ceiling(b, X0, X1, Y1, C, 170)
        for y in (2.6, 5.9):
            b.beam(TIMBER, [0, y, 0], [0, y, C - .36], .24, .24, [1, 0, 0], seed=int(y * 9), color=shade(.85), tile=.9, wob=.01, chamfer=.04, **KW)
            for s in (-1, 1):
                b.beam(TIMBER, [0, y + s * .08, C - .95], [0, y + s * .62, C - .36], .13, .14, [1, 0, 0], seed=int(y * 9) + s, color=shade(.85), tile=.8, wob=.005, chamfer=.02, **KW)
            b.solid.append((0, y, .3, .3, 2.2))
        R.front_door(b)
        import types
        h = types.SimpleNamespace(D=-X0 + I.W, L=9.9, H1=C)
        fy = 3.9
        fire = I.hearth(b, h, fy); b.solid.append((X0 + .36, fy, .85, 1.95, 2.0))
        # 화덕 위에 건 큰 솥
        c = np.array([X0 + .52, fy, .62])
        R.lathe(b, "iron", c, [(.001, 0), (.14, .01), (.235, .09), (.265, .20), (.245, .30), (.262, .325), (.250, .33), (.232, .30), (.248, .20), (.001, .19)], n=22, tile=.4, group="room", color=(.42, .40, .40, 1))
        a = np.linspace(0, np.pi, 13); b.sweep("iron", np.stack([c[0] + 0 * a, c[1] + .25 * np.cos(a), c[2] + .31 + .24 * np.sin(a)], -1), .013, .013, [1, 0, 0], tile=.3, chamfer=.003, wob=0, **KW)
        R.settle(b, -3.0, 2.1, 1.5, 0, 20)
        P("wooden_stool_02", -2.95, 4.7, .4, 2.2); P("wooden_stool_02", -3.3, 5.35, 1.4, 2.2)
        for i in range(14):
            q = np.array([X0 + .32, 5.5 + .15 * (i % 5) + .07 * (i // 5 % 2), .10 + .13 * (i // 5)]); b.sweep(TIMBER, np.stack([q + [-.24, 0, 0], q + [0, .01, 0], q + [.26, 0, 0]]), .125, .125, Z, seed=i, tile=.7, chamfer=.04, wob=.006, color=(.75, .6, .46, 1), **KW)
        b.solid.append((X0 + .35, 5.8, .6, .9, .5))
        long_table(b, -2.35, 7.35, 3.0, 60); long_table(b, 2.55, 2.0, 2.9, 50)
        t = .765
        for x, y, a in ((-3.3, 7.1, 2.6), (-2.6, 7.6, .4), (-1.5, 7.2, 1.0), (1.7, 2.25, 3.4), (2.6, 1.75, 1.2), (3.5, 2.2, -.5)):
            T.mug(b, [x, y, t], a)
        for x, y in ((-2.95, 7.45), (-1.85, 7.55), (2.1, 1.8), (3.1, 2.15), (3.0, 1.72)):
            P("wooden_bowl_02", x, y, x, 1.05, t)
        for x, y in ((-2.2, 7.3), (2.45, 2.15)):
            P("carved_wooden_plate", x, y, .4, .95, t); P("crust_long", x, y, .9, .8, t + .03)
        for x, y in ((-2.35, 7.6), (2.75, 1.98)):
            P("wooden_candlestick", x, y, 1, 1.0, t); b.candles.append([x, y, t + .28])
        # 술청과 부엌: 북동쪽
        a0, a1, y, top = 1.35, 3.75, 5.1, 1.06
        b.solid.append(T.counter(b, (a0, y), (a1, y), (0, 1), top, 400))
        for x, a in ((a0 + .3, .3), (a0 + .75, 2.0), (a0 + 1.9, -.7)):
            T.mug(b, [x, y + .16, top], a)
        P("ceramic_pot", a0 + 1.35, y + .26, .6, .6, top); P("crust_long", a0 + 2.2, y + .2, .5, .9, top + .02)
        b.candles.append(T.candle(b, [a0 + 1.05, y + .22, top], .034, .16, used=True).tolist())
        for zz in (.95, 1.40, 1.85):          # 그릇 선반
            b.beam(PLANK, [2.0, Y1 - .17, zz], [4.45, Y1 - .17, zz], .30, .035, Z, seed=int(zz * 90), tile=.9, chamfer=.006, wob=.001, color=shade((.85, .70, .54)), **KW)
            for k in range(7):
                x = 2.18 + k * .35
                if zz < 1:
                    P("ceramic_pot", x, Y1 - .17, k * 1.3, .52 + .1 * (k % 3), zz + .018, None, shade((.9, .78, .66), .15, rng))
                elif zz < 1.5:
                    P("wooden_bowl_02", x, Y1 - .17, k, 1.0, zz + .018); P("wooden_bowl_02", x, Y1 - .17, k + 1, .96, zz + .05)
                else:
                    T.mug(b, [x, Y1 - .17, zz + .018], k * 1.1)
        for x in (2.0, 4.45):
            b.beam(TIMBER, [x, Y1 - .17, 0], [x, Y1 - .17, 2.1], .30, .05, [1, 0, 0], .5, seed=int(x * 9), tile=.9, chamfer=.01, wob=.002, color=shade(.9), **KW)
        for i in range(2):
            P("wine_barrel_01", 2.5 + .85 * i, Y1 - .5, 0, .82, 0); b.solid.append((2.5 + .85 * i, Y1 - .5, .64, .64, .9))
        P("wooden_crate_01", 4.15, 6.4, .1, 1.0); b.solid.append((4.15, 6.4, .6, .6, .6))
        for i in range(16):          # 상자에 담긴 순무와 양파
            q = i * 2.4; b.rock("cheese", [4.15 + .16 * np.cos(q) * (i / 16) ** .5, 6.4 + .16 * np.sin(q) * (i / 16) ** .5, .50 + .03 * (i % 3)], [.055, .055, .048], n=4, rough=.04, tile=.3, seed=i, color=((.62, .42, .20, 1), (.66, .58, .46, 1))[i % 2], **KW)
        # 매달린 훈제 고기와 양파 타래
        for i, x in enumerate((1.6, 2.05, 2.6, 3.1, 3.55)):
            z = C - .30; b.sweep("rope", np.array([[x, 6.38, z + .16], [x, 6.38, z - .06], [x, 6.38, z - .12]]), .010, .010, [1, 0, 0], chamfer=0, wob=0, caps=False, tile=.2, color=(.8, .68, .48, 1), **KW)
            l = rng.uniform(.34, .48); R.lathe(b, "cheese", [x, 6.38, z - .12 - l], [(.001, 0), (.05, .012), (.088, l * .16), (.098, l * .32), (.082, l * .52), (.046, l * .74), (.028, l * .88), (.030, l * .96), (.001, l)], [.05 * np.sin(i), 0, 1], 14, .3, ((.36, .20, .115, 1), (.42, .25, .15, 1), (.30, .16, .10, 1))[i % 3], "room")
        # 동쪽 벽: 광부의 등과 곡괭이와 두건을 거는 못
        b.beam(TIMBER, [X1 - .05, 3.3, 1.72], [X1 - .05, 6.0, 1.72], .10, .06, Z, seed=4, tile=.8, chamfer=.01, wob=.002, color=shade(.9), **KW)
        for i in range(8):
            y = 3.45 + i * .34; b.beam("iron", [X1 - .06, y, 1.70], [X1 - .20, y, 1.73], .014, .014, Z, tile=.3, chamfer=.003, wob=0, **KW)
            if i in (0, 2, 3, 5, 6):          # 나간 사람의 등은 비어 있다
                q = np.array([X1 - .19, y, 1.44]); R.lathe(b, "iron", q, [(.001, 0), (.055, 0), (.055, .025), (.040, .03), (.040, .15), (.058, .155), (.030, .21), (.001, .225)], n=10, tile=.3, group="room", color=(.55, .50, .42, 1))
                aa = np.linspace(0, np.pi, 9); b.sweep("iron", np.stack([q[0] + 0 * aa, y + .05 * np.cos(aa), q[2] + .19 + .09 * np.sin(aa)], -1), .006, .006, [1, 0, 0], tile=.3, chamfer=0, wob=0, **KW)
        for i, y in enumerate((.55, .82, 1.12)):
            pick(b, [X1 - .30, y, .02], [X1 - .10, y + .05, 1.05], 30 + i)
        for i, x in enumerate((-3.4, -3.75, -4.1)):
            pick(b, [x, .30, .02], [x + .04, .10, 1.05], 40 + i)
        for i in range(9):          # 벽난로 옆의 쇳돌 견본
            b.rock(ROCK, [X0 + .22 + .05 * (i % 2), 1.0 + .20 * i % 1.4, 1.34], [.06, .07, .05], n=5, rough=.2, tile=.8, seed=i, color=((.52, .30, .20, 1), (.62, .62, .66, 1), (.36, .34, .36, 1))[i % 3], **KW)
        b.beam(PLANK, [X0 + .17, .75, 1.27], [X0 + .17, 2.45, 1.27], .26, .035, Z, seed=9, tile=.9, chamfer=.006, wob=.001, color=shade((.85, .70, .54)), **KW)
        R.rooms.rug(b, -2.7, 3.7, 0, 1.3, 1.7, "room", 9, ((.34, .12, .08), (.80, .70, .50)))
        b.lamps += [list(map(float, T.lantern_at(b, put, -2.2, 6.4, C - .80, C - .05, .35))), list(map(float, T.lantern_at(b, put, 2.4, 3.3, C - .76, C - .05, 1.1, .9)))]
        return fire
    return dict(box=(X0, X1, Y1, C), make=make)


R.ALBEDO["copper"] = (.45, .20, .10)
R.ALBEDO["cheese"] = (.60, .52, .40)          # 치즈, 훈제 고기, 순무. 빛깔은 정점의 색으로 넣는다


def wheel(b, p, r, h, seed, tone, up=(0, 0, 1)):
    """둥근 치즈 한 덩이"""
    R.lathe(b, "cheese", p, [(.001, 0), (r * .93, 0), (r, h * .14), (r * 1.012, h * .5), (r, h * .86), (r * .93, h), (.001, h)], list(up), 20, .35, shade(tone, .10, np.random.default_rng(seed)), "room")


def dairy():
    """치즈 굽는 집. 통나무 벽, 화덕에 건 구리 솥, 천장까지 치즈가 쌓인 선반"""
    X0, X1, Y1, C, TOP = -4.2, 4.2, 7.6, 2.35, 4.2
    box = (X0, X1, Y1)

    def make(b, put):
        P = lambda name, x, y, a=0.0, s=1.0, z=0.0, tilt=None, color=(1, 1, 1, 1): put(name, [x, y, z], a, s, tilt, color, "room")
        rng = np.random.default_rng(181)
        planks(b, X0, X1, 0, Y1, 181, (1.05, .88, .70))
        holes = {"S": [(-2.6, .85), (2.6, .85)], "N": [(0, 1.1)], "E": [], "W": [(6.1, .8), (1.3, .8)]}
        for s, (side, o, U, w) in enumerate((("S", [X1, 0, 0], [-1, 0, 0], X1 - X0), ("N", [X0, Y1, 0], [1, 0, 0], X1 - X0), ("W", [X0, 0, 0], [0, 1, 0], Y1), ("E", [X1, Y1, 0], [0, -1, 0], Y1))):
            o, U = np.array(o, float), np.array(U, float); N = np.cross(U, Z)
            ops = [window(b, side, c, ww, .95, 1.92, box) for c, ww in holes[side]]
            if side == "S":
                ops.append((X1 - .55, X1 + .55, 0, 2.08))
            gable, r, z = side in "SN", .125, .10          # 박공은 앞뒤에 있다
            while z < (TOP if gable else C):
                a0, a1 = -.05, w + .05
                if gable and z > C:
                    k = (z - C) / (TOP - C)
                    if k > .95:
                        break
                    a0, a1 = w / 2 * k - .05, w - w / 2 * k + .05
                at = a0
                for p, q in sorted([(p, q) for p, q, lo, hi in ops if lo < z + .09 and hi > z - .09]) + [(a1, a1)]:
                    if p - at > .06:          # 통나무: 여덟모로 깎은 긴 보
                        n_ = max(2, int((p - at) / .7)); xs = np.linspace(at, p, n_ + 1); L_ = np.stack([o + U * v + Z * (z + .008 * np.sin(v * 1.7 + z * 9)) - N * .03 for v in xs])
                        b.sweep(TIMBER, L_, r * 2, r * 2.02, Z, seed=int(rng.integers(999)), tile=1.0, chamfer=.075, wob=.004, caps=False, color=shade((1.05, .80, .58), .15, rng), **KW)
                    at = q
                z += r * 1.93
            for h0, h1, lo, hi in ops:
                for q in (h0 - .03, h1 + .03):
                    if lo > 0:
                        b.beam(TIMBER, o + U * q + N * .06 + Z * (lo - .1), o + U * q + N * .06 + Z * (hi + .12), .12, .12, N, seed=int(q * 9), tile=.8, chamfer=.014, wob=.003, color=shade(.95), **KW)
            b.panel("dark", o - N * .15 + U * -.1, U, Z, w + .2, C, 1, 1, openings=[(p + .1, q + .1, lo, hi) for p, q, lo, hi in ops], **KW)
            if gable:
                b.grid("dark", np.array([[o - N * .15 + Z * C, o - N * .15 + U * w + Z * C], [o - N * .15 + U * (w / 2 - .01) + Z * TOP, o - N * .15 + U * (w / 2 + .01) + Z * TOP]]), np.zeros((2, 2, 2)), None, **KW)
        # 지붕: 등마루가 남북으로 뻗는다
        L = np.hypot(X1, TOP - C)
        for side, x0, way in ((0, X0, 1), (1, X1, -1)):
            V = np.array([way * X1, 0, TOP - C]) / L
            b.panel("dark", np.array([x0, Y1 + .15 if side else -.15, C + .125]) - V * .15, [0, 1 - 2 * side, 0] if not side else [0, -1, 0], V, Y1 + .3, L + .2, 1.0, 2.0, **KW)
            for y in np.arange(-.1, Y1 + .1, .27):
                b.panel(PLANK, np.array([x0, y + (.264 if side else 0), C + .10 + rng.uniform(0, .008)]) - V * .1, [0, 1 - 2 * side, 0], V, .264, L + .16, 1.85, .8, uvoff=(rng.integers(7) / 7, rng.random()), color=shade((.86, .68, .50), .18, rng), **KW)
            for i, y in enumerate(np.linspace(.3, Y1 - .3, 9)):
                p = np.array([x0, y, C + .02]); b.beam(TIMBER, p, p + V * (L + .02), .12, .15, np.cross(V, [0, 1, 0]), seed=300 + i + 20 * side, color=shade(.9, .12, rng), tile=.8, wob=.006, chamfer=.02, **KW)
        b.beam(TIMBER, [0, 0, TOP - .10], [0, Y1, TOP - .10], .18, .20, Z, seed=8, color=shade(.9), tile=.8, wob=.008, chamfer=.022, **KW)
        for i, y in enumerate((2.45, 5.15)):
            b.beam(TIMBER, [X0, y, C - .02], [X1, y, C - .02], .22, .24, Z, seed=71 + i, color=shade(1.0), tile=.9, wob=.008, chamfer=.03, **KW)
            b.beam(TIMBER, [0, y, C + .1], [0, y, TOP - .18], .16, .16, [1, 0, 0], seed=81 + i, color=shade(.95), tile=.8, wob=.006, chamfer=.02, **KW)
            for s in (-1, 1):
                b.beam(TIMBER, [s * .1, y, C + .3], [s * 1.6, y, C + .98], .11, .12, [0, 1, 0], seed=91 + i, color=shade(.95), tile=.8, wob=.004, chamfer=.018, **KW)
        R.front_door(b)
        import types
        fy = 3.7; fire = I.hearth(b, types.SimpleNamespace(D=-X0 + I.W, L=9.9, H1=TOP - .5), fy); b.solid.append((X0 + .36, fy, .85, 1.95, 2.0))
        # 돌림대에 건 구리 솥
        c = np.array([X0 + 1.18, fy + .15, .50])
        R.lathe(b, "copper", c, [(.001, 0), (.20, .015), (.33, .13), (.375, .30), (.37, .46), (.405, .49), (.395, .50), (.355, .46), (.36, .36), (.001, .355)], n=28, tile=.5, group="room", color=(1, 1, 1, 1))
        R.lathe(b, "cheese", c + [0, 0, .362], [(.355, 0), (.18, .006), (.001, .007)], n=24, tile=.4, group="room", color=(.93, .89, .78, 1))
        a = np.linspace(0, np.pi, 15); b.sweep("iron", np.stack([c[0] + 0 * a, c[1] + .385 * np.cos(a), c[2] + .47 + .36 * np.sin(a)], -1), .016, .016, [1, 0, 0], tile=.3, chamfer=.004, wob=0, **KW)
        b.beam(TIMBER, [X0 + 1.18, fy + .15, 1.38], [X0 + .15, fy + 1.12, 1.62], .09, .10, Z, seed=3, tile=.8, chamfer=.015, wob=.004, color=shade(.8), **KW); b.beam(TIMBER, [X0 + .15, fy + 1.14, 0], [X0 + .15, fy + 1.14, C], .13, .13, [1, 0, 0], seed=4, tile=.8, chamfer=.02, wob=.004, color=shade(.8), **KW)
        b.beam(PLANK, c + [.12, -.10, .1], c + [.42, -.32, .95], .032, .032, [0, 1, 0], tile=.8, chamfer=.01, wob=.001, color=shade((1.2, 1.0, .75)), **KW)
        b.solid.append((c[0], c[1], .85, .85, .9))
        # 치즈 선반: 동쪽 벽 전체와 북쪽 벽의 두 구석
        def rack(p0, p1, depth, n, seed):
            p0, p1 = np.array(p0, float), np.array(p1, float); u = (p1 - p0) / np.linalg.norm(p1 - p0); v = np.array([-u[1], u[0]]); l = np.linalg.norm(p1 - p0)
            for zz in (.22, .62, 1.02, 1.42, 1.82):
                b.beam(PLANK, [*(p0 + v * depth / 2), zz], [*(p1 + v * depth / 2), zz], depth, .04, Z, seed=int(zz * 90 + seed), tile=.9, chamfer=.006, wob=.001, color=shade((1.05, .84, .60)), **KW)
                for k in range(n):
                    q = p0 + u * ((k + .5) * l / n) + v * (depth / 2 + rng.uniform(-.02, .02)); r = min(l / n * .46, depth * .46) * rng.uniform(.88, 1)
                    old = rng.random(); tone = (1.0, .80, .42) if old < .4 else (.86, .56, .24) if old < .75 else (.93, .86, .68)
                    z = zz + .021
                    for m in range(1 if rng.random() < .55 else 2):
                        h = rng.uniform(.09, .13); wheel(b, [*q, z], r * (1 - .03 * m), h, int(rng.integers(999)), tone); z += h + .003
            for t in np.linspace(0, l, max(2, round(l / 1.5) + 1)):
                for e in (.03, depth - .03):
                    b.beam(TIMBER, [*(p0 + u * t + v * e), 0], [*(p0 + u * t + v * e), 2.1], .07, .07, [*u, 0], seed=int(t * 9 + e * 50), tile=.8, chamfer=.01, wob=.002, color=shade(1.0), **KW)
            m = (p0 + p1) / 2 + v * depth / 2; b.solid.append((m[0], m[1], *((l, depth) if abs(u[0]) > .5 else (depth, l)), 2.0))
        rack((X1 - .16, .7), (X1 - .16, 7.0), .52, 11, 1); rack((X0 + 2.9, Y1 - .15), (X0 + .4, Y1 - .15), -.50 * -1, 4, 5) if False else rack((3.4, Y1 - .16), (1.0, Y1 - .16), .50, 4, 5)
        rack((-1.0, Y1 - .16), (-3.9, Y1 - .16), .50, 5, 7)
        # 큰 놈: 다섯 해 묵은 치즈
        b.beam(PLANK, [.0, 6.9, .30], [.0, 7.3, .30], 1.15, .05, Z, seed=3, tile=.9, chamfer=.008, wob=.001, color=shade((.95, .76, .56)), **KW)
        for x in (-.42, .42):
            b.beam(TIMBER, [x, 6.75, .14], [x, 7.4, .14], .12, .27, Z, seed=5, tile=.8, chamfer=.015, wob=.003, color=shade(.9), **KW)
        wheel(b, [0, 7.08, .33], .43, .26, 5, (.80, .50, .20)); b.solid.append((0, 7.05, 1.1, .9, .7))
        # 일하는 상: 짜는 틀과 체, 자른 치즈
        i0 = len(b.parts); K.table(b, 0, 0, .9, 2.3, .82, 90); spin(b, i0, np.pi / 2, [1.35, 5.2, 0]); b.solid.append((1.35, 5.2, 2.3, .9, .8))
        t = .825
        for x, h in ((.65, .16), (1.05, .16)):          # 나무 테에 담아 누르는 치즈
            R.lathe(b, PLANK, [x, 5.25, t], [(.15, 0), (.165, 0), (.165, h), (.15, h), (.15, .01)], n=18, tile=.4, group="room", color=shade((1.2, .96, .70))); R.lathe(b, PLANK, [x, 5.25, t + h - .02], [(.001, .03), (.14, .03), (.14, 0)], n=16, tile=.4, group="room", color=shade((1.1, .9, .66)))
            b.rock(ROCK, [x, 5.25, t + h + .08], [.10, .09, .07], n=5, rough=.12, tile=.7, seed=int(x * 9), color=shade((.7, .68, .64)), **KW)
        wheel(b, [1.75, 5.15, t], .17, .11, 3, (1.0, .82, .45)); P("carved_wooden_plate", 2.2, 5.3, .5, .9, t); P("wooden_bowl_02", 1.45, 5.0, .2, 1.2, t)
        P("wooden_candlestick", 1.42, 5.42, 1, 1.0, t); b.candles.append([1.42, 5.42, t + .28])
        # 먹는 상
        long_table(b, -1.7, 6.0, 1.9, 60) if False else None
        i0 = len(b.parts); K.table(b, 0, 0, .8, 1.7, .76, 60); K.bench(b, 0, 0, 1.5, 63)
        spin(b, i0, np.pi / 2, [-1.7, 6.15, 0]) if False else None
        del b.parts[i0:]
        i0 = len(b.parts); K.table(b, 0, 0, .78, 1.8, .76, 60)
        for e in (-1, 1):
            K.bench(b, e * .74, 0, 1.6, 65 + e)
        spin(b, i0, np.pi / 2, [-.9, 1.85, 0]); b.solid.append((-.9, 1.85, 1.8, 1.9, .75))
        t = .765
        T.mug(b, [-1.35, 1.7, t], 1.0); T.mug(b, [-.45, 2.0, t], 2.4); P("carved_wooden_plate", -.9, 1.85, .4, 1.0, t); wheel(b, [-.95, 1.85, t + .02], .10, .07, 2, (1.0, .82, .45)); P("crust_long", -.62, 1.72, .8, .75, t + .02)
        P("wooden_candlestick", -1.15, 2.0, 1, 1.0, t); b.candles.append([-1.15, 2.0, t + .28])
        # 젖통과 멍에, 마른 풀과 꽃
        for x, y, s in ((-3.75, .55, 1.0), (-3.25, .45, .9), (-3.8, 1.05, .85), (3.1, .45, .95)):
            R.lathe(b, PLANK, [x, y, 0], [(.001, 0), (.17 * s, 0), (.20 * s, .38 * s), (.185 * s, .38 * s), (.16 * s, .06), (.001, .05)], n=18, tile=.5, group="room", color=shade((1.1, .90, .66), .1, rng))
            for zz in (.07, .29):
                R.lathe(b, "iron", [x, y, zz * s], [((.172 + zz * .08) * s, 0), ((.182 + zz * .08) * s, .005), ((.184 + zz * .08) * s, .03), ((.174 + zz * .08) * s, .035)], n=18, tile=.3, group="room")
            R.lathe(b, "cheese", [x, y, .30 * s], [(.185 * s, 0), (.001, .003)], n=16, tile=.4, group="room", color=(.95, .92, .84, 1))
        b.solid.append((-3.6, .7, .9, .8, .4)); b.solid.append((3.1, .45, .4, .4, .4))
        for i in range(9):          # 들보에 거꾸로 매단 꽃다발
            x = -3.0 + i * .72; y = 2.45 if i % 2 else 5.15; n = 15
            for k in range(n):
                q = k * 2.4; r = .05 * (k / n) ** .5 * 2; p = np.array([[x, y, C - .14], [x + r * .5 * np.cos(q), y + r * .5 * np.sin(q), C - .28], [x + r * 1.6 * np.cos(q), y + r * 1.6 * np.sin(q), C - .43 - .03 * (k % 3)]])
                b.sweep("bark", p, .006, .006, [1, 0, 0], tile=.3, chamfer=0, wob=0, caps=False, color=(.62, .66, .34, 1), **KW)
                b.rock("cheese", p[-1], [.018, .018, .016], n=3, rough=0, tile=.2, seed=k, color=((.78, .30, .24, 1), (.86, .74, .30, 1), (.52, .42, .70, 1))[i % 3], **KW)
        R.rooms.rug(b, -2.1, 4.1, 0, 1.3, 1.6, "room", 9, ((.16, .26, .20), (.88, .80, .60)))
        b.lamps += [list(map(float, T.lantern_at(b, put, -.6, 2.45, C - .72, C - .1, .35))), list(map(float, T.lantern_at(b, put, 1.6, 5.15, C - .66, C - .1, 1.1, .9)))]
        return fire
    return dict(box=(X0, X1, Y1, C), make=make)


def silvermine():
    """버려진 은광. 나무로 받친 갱도가 굽어 내려가 은맥이 드러난 방을 지나고, 맨 끝은 저쪽에서 뚫고 나온 큰 굴이다"""
    from scipy.interpolate import CubicSpline
    from scipy.ndimage import gaussian_filter1d
    knots = np.array([(0, -.6), (0, 4), (-.8, 9), (-3.0, 14), (-3.4, 19.5), (-.6, 24.5), (3.4, 29), (4.2, 35), (2.6, 42), (1.8, 46.5)], float)
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(knots, axis=0).T))]); curve = CubicSpline(run, knots); L = run[-1]; N, M = 285, 112
    s = np.linspace(0, L, N); q = curve(s); t = curve(s, 1); t /= np.linalg.norm(t, axis=1, keepdims=True); side = np.stack([t[:, 1], -t[:, 0]], -1)
    at = lambda p: gaussian_filter1d(np.interp(s, *np.array(p, float).T), 3, mode="nearest")
    wide = at([(0, 1.35), (11, 1.45), (13.5, 3.6), (18, 4.2), (21.5, 3.0), (23.5, 1.5), (31, 1.5), (34, 4.4), (40, 7.0), (46, 6.4), (49.5, 3.4), (L, .4)])
    tall = at([(0, 2.35), (11, 2.4), (14, 3.8), (18, 4.2), (22, 3.2), (24, 2.4), (31, 2.4), (34, 4.4), (41, 7.2), (47, 5.6), (L, .6)])
    base = at([(0, 0), (6, -.1), (13, -.7), (20, -.8), (31, -2.4), (36, -2.7), (L, -2.6)])
    ways = lambda i: wide[i] < 1.9
    floor = lambda x, y, i: base[i] + (.05 + .07 * np.clip((wide[i] - 1.6) / 2, 0, 1)) * fbm(x * 1.1, y * 1.1, 191) + .03 * fbm(x * 3.1, y * 3.1, 192)
    th = np.linspace(0, 2 * np.pi, M + 1); U_, i_ = np.meshgrid(th, np.arange(N)); c, d = np.cos(U_), np.sin(U_)
    # 파낸 갱도는 모가 지고, 끝의 굴은 둥글다
    dug = np.clip(1 - (s[i_] - 32) / 5, 0, 1); big = np.minimum(1, wide[i_] / 3)
    n1, n2 = fbm(q[i_, 0] * .4 + c * 1.4 + 5, s[i_] * .4 + d * 1.6, 193, 4), fbm(s[i_] * 1.5 + c * 2.4, d * 2.6 + s[i_] * .3, 194, 4)
    chip = np.abs(fbm(s[i_] * 2.4 + c * 3, d * 3.2 - s[i_] * .6, 195, 3))          # 정으로 쪼아 낸 자국
    k_ = 1 + .15 * n1 * big + .06 * n2 - .10 * chip * dug
    pw = .62 * dug + .86 * (1 - dug)
    a_ = wide[i_] * k_ * np.sign(c) * np.abs(c) ** pw; z_ = base[i_] + .9 + np.where(d > 0, (tall[i_] - .9) * k_ * np.abs(d) ** (pw + .05), -2.2 * np.abs(d))
    x_, y_ = q[i_, 0] + side[i_, 0] * a_, q[i_, 1] + side[i_, 1] * a_
    Q = np.stack([x_, y_, np.maximum(z_, floor(x_, y_, i_))], -1); Q[:, -1] = Q[:, 0]
    along = lambda v: int(np.searchsorted(s, v))
    spot = lambda v, off=0.0: (lambda k: np.array([*(q[k] + side[k] * off), 0]) + [0, 0, float(floor(*(q[k] + side[k] * off), k))])(along(v))

    def make(b, put):
        P = lambda name, p, a=0.0, s_=1.0, color=(1, 1, 1, 1): put(name, list(p), a, s_, None, color, "room")
        rng = np.random.default_rng(197)
        du = np.concatenate([np.zeros((N, 1)), np.cumsum(np.linalg.norm(np.diff(Q, axis=1), axis=-1), axis=1)], 1)
        dirt = (Q[..., 2] < base[:, None] + .12).astype(float)
        vein = np.clip(1 - np.abs(fbm(Q[..., 0] * .55 + Q[..., 2] * .8, Q[..., 1] * .55 - Q[..., 2] * .5, 198, 4)) * 9, 0, 1) * (1 - dirt) * np.clip((s[:, None] - 11) / 3, 0, 1)
        col = np.stack([.56 - .14 * dirt + .55 * vein, .53 - .16 * dirt + .60 * vein, .50 - .18 * dirt + .70 * vein, np.ones(Q.shape[:2])], -1)
        col[..., :3] *= (1 + .20 * fbm(Q[..., 0] * 1.7, Q[..., 1] * 1.7 + Q[..., 2], 199))[..., None]
        for j0 in range(0, M, M // 4):
            for k0 in range(0, N - 1, 71):
                i, j = slice(k0, min(k0 + 72, N)), slice(j0, j0 + M // 4 + 1); uv = np.stack([np.broadcast_to(s[i, None], du[i, j].shape), du[i, j]], -1)
                b.grid(ROCK, Q[i, j], uv / 1.9, uv - uv.min((0, 1)), col[i, j], flip=False, density=.8, **KW)
        b.panel("glass", [1.6, -.35, 0], [-1, 0, 0], Z, 3.2, 2.8, 1, 1.5, **KW); b.lights.append(dict(at=[0, -.30, 1.2], way=[0, 1., 0], w=1.8, h=1.9, small=False, power=.7))
        b.rock(ROCK, [*q[-9], base[-9] + .9], [2.4, 1.5, 2.2], n=8, rough=.18, tile=2.0, seed=77, color=shade((.5, .48, .46)), **KW)
        # 갱도를 받친 나무틀
        for v in list(np.arange(.9, 11.5, 1.75)) + list(np.arange(24.2, 31.5, 1.75)):
            k = along(v); w, h = wide[k] - .16, tall[k] - .14; o = np.array([*q[k], base[k]]); S_ = np.array([*side[k], 0]); lean = rng.uniform(-.05, .05, 4)
            broke = v > 29 and v < 30.5
            for e in (-1, 1):
                p0, p1 = o + S_ * e * w, o + S_ * e * (w - .10) + Z * (h - .08) + np.array([*t[k], 0]) * lean[e + 1]
                b.sweep("bark" if rng.random() < .3 else TIMBER, np.stack([p0 - Z * .1, (p0 + p1) / 2, p1 if not (broke and e > 0) else (p0 + p1) / 2 + Z * .2]), .21, .21, [*t[k], 0], tile=.8, chamfer=.06, wob=.010, seed=int(v * 9 + e), color=shade((.80, .66, .52), .15, rng), **KW)
                b.solid.append((p0[0], p0[1], .24, .24, 2.0))
            z0 = h if not broke else h - .1; dz = -.55 if broke else 0
            b.sweep(TIMBER, np.stack([o + S_ * -(w + .10) + Z * z0, o + Z * (z0 + dz * .5), o + S_ * (w + .10) + Z * (z0 + dz)]), .22, .22, Z, tile=.8, chamfer=.06, wob=.010, seed=int(v * 7), color=shade((.76, .62, .48), .15, rng), **KW)
            if not broke:
                for e in np.linspace(-w * .45, w * .45, 3):
                    k2 = min(along(v + 1.6), N - 1); b.beam(PLANK, o + S_ * e + Z * (h + .12), np.array([*(q[k2] + side[k2] * e), base[k2]]) + Z * (tall[k2] - .02), .22, .03, Z, seed=int(e * 9 + v), tile=.9, chamfer=.004, wob=.003, color=shade((.66, .54, .42), .2, rng), **KW)
        # 방의 기둥
        for v, off in ((15.5, 1.7), (18.6, -1.6), (17.4, 2.6)):
            p = spot(v, off); k = along(v); b.sweep("bark", np.stack([p - Z * .1, p + Z * 1.8, p + Z * (tall[k] * 1.02)]), .30, .30, [1, 0, 0], tile=.9, chamfer=.09, wob=.012, seed=int(v), color=shade((.78, .64, .5)), **KW); b.solid.append((p[0], p[1], .34, .34, 2)); b.beam(TIMBER, p + [-.55, 0, tall[k] * .96], p + [.55, 0, tall[k] * .96], .26, .16, Z, seed=int(v), tile=.8, chamfer=.03, wob=.01, color=shade(.8), **KW)
        # 레일과 침목, 광차
        for e in (-.36, .36):
            r_ = np.arange(0, along(34.5), 2); pts = np.stack([np.array([*(q[k] + side[k] * e), floor(*(q[k]), k) + .10]) for k in r_]); b.sweep("iron", pts, .045, .06, Z, tile=.6, chamfer=.008, wob=0, color=(.72, .48, .36, 1), **KW)
        for v in np.arange(.3, 34.4, .72):
            k = along(v); o = np.array([*q[k], floor(*q[k], k) + .035]); S_ = np.array([*side[k], 0]); b.beam(TIMBER, o - S_ * .62, o + S_ * .62, .17, .09, Z, seed=int(v * 9), tile=.8, chamfer=.015, wob=.008, color=shade((.60, .50, .40), .2, rng), **KW)
        def cart(v, tip, load, seed):
            i0 = len(b.parts); g = np.random.default_rng(seed)
            for e in (-1, 1):
                b.beam(PLANK, [-.72, e * .44, .66], [.72, e * .44, .66], .05, .62, Z, seed=e + 3, tile=.8, chamfer=.008, wob=.002, color=shade((.72, .60, .48)), **KW); b.beam(PLANK, [e * .70, -.44, .66], [e * .70, .44, .66], .05, .62, Z, seed=e + 6, tile=.8, chamfer=.008, wob=.002, color=shade((.66, .55, .44)), **KW)
                for zz in (.42, .92):
                    b.beam("iron", [-.75, e * .475, zz], [.75, e * .475, zz], .012, .05, Z, tile=.4, chamfer=.002, wob=0, color=(.7, .5, .4, 1), **KW)
                for f in (-1, 1):
                    R.lathe(b, "iron", [f * .44, e * .36 - .03, .17], [(.001, 0), (.17, 0), (.17, .04), (.21, .04), (.21, .06), (.001, .065)], [0, 1, 0], 16, .4, (.7, .5, .4, 1), "room")
            b.beam(PLANK, [-.7, 0, .36], [.7, 0, .36], .88, .05, Z, seed=2, tile=.8, chamfer=.008, wob=.002, color=shade((.6, .5, .4)), **KW)
            for i in range(26 if load else 0):
                b.rock(ROCK, [g.uniform(-.5, .5), g.uniform(-.28, .28), .84 + g.uniform(0, .16)], g.uniform(.07, .14) * np.array([1.2, 1, .9]), n=4, rough=.16, tile=.9, seed=i, color=(1.1, 1.12, 1.2, 1) if i % 4 == 0 else shade((.5, .48, .46), .2, rng), **KW)
            k = along(v); a = np.arctan2(t[k][1], t[k][0]); o = [*q[k], floor(*q[k], k) + .10]
            if tip:
                Rm = np.array(rx(tip)).T
                for p in b.parts[i0:]:
                    p["v"] = p["v"] @ Rm + [0, 0, .42]
                o = spot(v, -1.7)
            spin(b, i0, a, o); b.solid.append((o[0], o[1], 1.3, 1.3, 1.0))
        cart(16.4, 0, True, 3); cart(33.4, 1.45, False, 4)
        # 은맥: 벽에 박힌 희게 빛나는 돌
        for i in range(70):
            k = int(rng.integers(along(13), along(22))) if i < 34 else int(rng.integers(along(34), along(50))); j = int((rng.uniform(.02, .20) if rng.random() < .5 else rng.uniform(.30, .48)) * M); p = Q[k, j]; r = rng.uniform(.06, .20)
            b.rock(ROCK, p, [r, r * .8, r * 1.1], n=5, rough=.22, tile=.7, seed=i, color=(.62, .66, .74, 1), **KW)
        # 무너진 돌더미: 저쪽에서 뚫고 나온 자리
        for i in range(150):
            v = rng.normal(35.0, 1.2) if i < 60 else rng.uniform(13, 51); k = min(along(v), N - 12); off = wide[k] * rng.choice([-1, 1]) * rng.uniform(.55, .95)
            if wide[k] < 2.2:
                off = wide[k] * rng.choice([-1, 1]) * rng.uniform(.80, .95)
            p = spot(s[k], off); r = rng.uniform(.08, .22) if wide[k] < 2.2 else rng.uniform(.12, .55) * (1.2 if i < 60 else .9)
            b.rock(ROCK, p + Z * r * .25, [r, r * .8, r * .65], n=5, rough=.18, tile=1.5, seed=i, color=shade((.52, .50, .48), .2, rng), **KW)
            if r > .3:
                b.solid.append((p[0], p[1], r * 1.5, r * 1.4, r))
        # 버리고 간 것들: 곡괭이, 통, 궤짝, 고블린이 켜 둔 촛불과 훔친 등
        for i, (v, off, a) in enumerate(((14.6, -2.6, .4), (19.6, 2.2, 1.7), (12.4, 1.0, 2.6), (39, -5.4, .9))):
            p = spot(v, off); w = np.array([np.cos(a), np.sin(a), 0]); pick(b, p + Z * .04, p + w * .85 + Z * .10, 60 + i)
        for v, off, sc in ((14.3, 2.6, .85), (14.9, 3.0, .8), (20.4, -2.2, .85)):
            p = spot(v, off); P("wine_barrel_01", p, v, sc); b.solid.append((p[0], p[1], .64, .64, .9))
        for v, off in ((20.2, 1.9), (38.2, 5.0), (39.0, 5.3)):
            p = spot(v, off); P("wooden_crate_01", p, v, 1.0); b.solid.append((p[0], p[1], .6, .6, .6))
        for v, off, n in ((6.2, 1.0, 2), (13.6, -2.7, 3), (18.0, 3.3, 4), (22.2, -1.4, 2), (27.6, 1.05, 2), (35.6, -3.9, 4), (38.6, 4.6, 4), (43.5, -4.9, 5), (46.5, 3.2, 3)):
            for i in range(n):
                p = spot(v, off) + [.13 * np.cos(i * 2.2 + v), .13 * np.sin(i * 2.2 + v), -.01]; b.candles.append(T.candle(b, p, .028, .08 + .05 * (i % 3), used=True).tolist())
        for v in (2.65, 9.65, 25.95):          # 나무틀에 건 등
            k = along(v); p = [*(q[k] + side[k] * .62), base[k]]; b.lamps.append(list(map(float, T.lantern_at(b, put, p[0], p[1], base[k] + tall[k] - .70, base[k] + tall[k] - .2, .35))))
        for v, off in ((14.8, .9), (17.6, -1.0), (20.6, 1.0)):          # 천장에 매단 등
            k = along(v); p = q[k] + side[k] * off; b.lamps.append(list(map(float, T.lantern_at(b, put, p[0], p[1], base[k] + 2.35, base[k] + tall[k] * .98, .35))))
        for v, off in ((36.4, 1.9), (39.4, -3.2), (42.5, 3.4), (45.6, -1.6), (47.6, 2.2)):          # 고블린이 훔친 등을 장대에 걸었다
            p = spot(v, off); b.sweep("bark", np.stack([p - Z * .1, p + [.04, .02, 1.1], p + [0, 0, 2.15]]), .08, .08, [1, 0, 0], tile=.6, chamfer=.02, wob=.008, seed=int(v), color=shade((.8, .66, .5)), **KW); b.beam("bark", p + [0, 0, 2.08], p + [.42, 0, 2.16], .05, .05, Z, tile=.5, chamfer=.01, wob=.004, color=shade((.8, .66, .5)), **KW)
            b.lamps.append(list(map(float, T.lantern_at(b, put, p[0] + .36, p[1], p[2] + 1.62, p[2] + 2.12, .35)))); b.solid.append((p[0], p[1], .16, .16, 2))
        return None
    P_ = Q[::3][:, ::4]; n, m = P_.shape[:2]; k = np.arange(n * m).reshape(n, m)
    faces = np.concatenate([np.stack([k[:-1, :-1], k[1:, :-1], k[1:, 1:]], -1).reshape(-1, 3), np.stack([k[:-1, :-1], k[1:, 1:], k[:-1, 1:]], -1).reshape(-1, 3)])
    return dict(box=(Q[..., 0].min(), Q[..., 0].max(), 48.0, 6), make=make, mesh=(P_.reshape(-1, 3), faces), start=-.2)


if __name__ == "__main__":
    S.ROOMS.clear(); S.ROOMS.update(minehall=minehall, dairy=dairy, silvermine=silvermine)
    name, kind = sys.argv[1:3]
    B.OUT = light.OUT = S.OUT = f"{B.ROOT}/{name}"; light.GAME = S.GAME = os.path.join(HERE, "../../game/" + name)
    if kind == "geometry":
        S.geometry(name)
    elif kind == "look":
        light.look(sys.argv[3:], R.ALBEDO)
    elif kind == "bake":
        light.bake(sys.argv[3], int(sys.argv[4]), int(sys.argv[5]), R.ALBEDO)
    elif kind == "light":
        light.pack(int(sys.argv[3]), **(dict(dim=3.0, least=.018) if name == "silvermine" else {}))
