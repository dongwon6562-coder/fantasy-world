"""여관 안의 배치. 좌표는 건물에 붙어 있다(../alley/inn.py): 길 쪽이 +x, 아치 쪽이 -y, z = 0이 1층 마루.

1층은 벽난로가 있는 주점, 2층은 복도와 내 방이다. 묶음 이름(hall, loft, mine, front_door, room_door)은 game/inn의 스크립트가 찾아 쓴다.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../bakery"))
import room   # noqa: E402  골목의 모듈 경로도 함께 잡힌다
import inn   # noqa: E402
import layout   # noqa: E402
from geo import Builder, fbm, unit   # noqa: E402
from layout import shade   # noqa: E402
from room import Z, board, lathe, reveal, split_log   # noqa: E402

XF, XB = -.32, -6.08            # 1층 앞벽과 뒷벽의 안쪽 면
YA, YB = .32, 8.68
C = 2.60                        # 1층 천장
U, UC = inn.Z2, inn.Z2 + 2.34   # 2층 바닥과 천장
XR = inn.JET - .20              # 2층 앞벽의 안쪽 면
YG = .20                        # 2층 아치 쪽 벽의 안쪽 면
MX, MY = -4.12, 3.90            # 내 방의 안쪽 벽(복도 쪽, 이웃 방 쪽)
CORRIDOR = 5.70                 # 복도의 끝
STAIR = (-5.16, 1.90, 4.95)     # 계단 구멍: 난간 쪽 x, 위 끝 y, 아래 끝 y
STEPS = 14
ROOM_DOOR = (.72, 1.62, 2.02)   # 내 방 문: 양 끝의 y, 높이
FIRE_Y, FIRE_X, FIRE_W = 6.85, -5.36, 2.1    # 벽난로 가운데, 앞면, 폭
MOUTH_W, MOUTH_H = 1.14, 1.02
BAR_Y, BAR = 2.28, (-4.15, -1.30)            # 술청
BED = (-1.38, 2.86)             # 침대 가운데
LANTERNS = [(-2.75, 2.35, 1.72), (-1.65, 6.95, 1.80), (-4.95, 1.05, U + 1.62)]     # 천장에 건 등불(바닥에서의 높이)
CANDLES = [(-1.52, 7.42, .752), (-2.32, 3.62, U + .625), (-5.30, 6.15, 1.50)]       # 촛대의 밑동
STONE, PLASTER, TIMBER, PLANK, CLAY, ROCK, IRON = "stone2", "plaster", "timber", "plank", "clay", "rock", "iron"


def wall(b, mat, p, q, z0, z1, group, holes=(), res=.07, disp=None, seed=1):
    """p에서 q로 갈 때 오른쪽이 보이는 벽. holes는 (벽을 따라 잰 골목 좌표 두 끝, 아래, 위)."""
    p, q = np.asarray(p, float), np.asarray(q, float)
    l = np.linalg.norm(q - p)
    way = (q - p) / l
    k = int(np.abs(way).argmax())
    ops = [(*sorted(((a - p[k]) * way[k], (c - p[k]) * way[k])), e - z0, f - z0) for a, c, e, f in holes]
    height, d, tile = {PLASTER: ("white_rough_plaster", .012, 1.9), STONE: ("stone_wall", .05, 2.0)}[mat]
    b.panel(mat, [*p, z0], [*way, 0], Z, l, z1 - z0, tile, res, d if disp is None else disp, height, ops, uvoff=(.37 * seed % 1, .61 * seed % 1),
            bulge=lambda u, v: .016 * fbm(u * .7, v * .7, 60 + seed), group=group)


def beams(b, group, *items, **kw):
    """(p, q, 폭, 두께, 위쪽) 묶음."""
    rng = np.random.default_rng(len(items) * 7 + int(abs(items[0][0][0]) * 13))
    for p, q, w, d, up in items:
        b.beam(TIMBER, p, q, w, d, up, tile=.8, wob=.006, chamfer=.018, seed=int(rng.integers(9999)), color=shade(.92, .14, rng), group=group, **kw)


def floor(b, z, y0, y1, span, group, seed):
    """마루. span(y)는 그 줄의 x 양 끝."""
    rng = np.random.default_rng(seed)
    y, k = y0, 0
    while y < y1:
        w = min(rng.uniform(.17, .25), y1 - y + .02)
        x, end = span(y + w / 2)
        while x < end - .02:
            l = min(rng.uniform(1.4, 2.8), end - x)
            board(b, [x, y, z], [1, 0, 0], [0, 1, 0], l - .004, w - .005, seed * 100 + k, color=shade(1.0, .22, rng), group=group)
            x, k = x + l, k + 1
        y += w


def ceiling(b, z, x0, x1, y0, y1, group, seed, tone=.8):
    rng = np.random.default_rng(seed)
    w = .24
    for x in np.arange(x0, x1, w):
        b.panel(PLANK, [x, y0, z + rng.uniform(0, .006)], [0, 1, 0], [1, 0, 0], y1 - y0, min(w, x1 - x) - .006, 1.0, .9, group=group, uvoff=rng.random(2), color=shade(tone, .2, rng))
    b.panel("dark", [x0, y0, z + .02], [0, 1, 0], [1, 0, 0], y1 - y0, x1 - x0, 1, 2, group=group)     # 널 틈으로 하늘이 새지 않게


def hall(b):
    """1층: 벽, 바닥, 천장, 창과 문."""
    g = "hall"
    sx, s0, s1 = STAIR
    floor(b, 0, YA - .05, YB + .05, lambda y: (XB - .05, XF + .32 if inn.DOOR[0] < y < inn.DOOR[1] else XF + .04), g, 3)
    b.panel("dark", [XB - .05, YA - .05, -.02], [1, 0, 0], [0, 1, 0], XF - XB + .4, YB - YA + .1, 1, 2, group=g)
    a, c, top = inn.DOOR
    wall(b, PLASTER, (XF, YB), (XF, YA), -.02, C + .1, g, [(a, c, -.02, top)] + list(inn.FRONT_WINDOWS), seed=1)
    wall(b, PLASTER, (XF, YA), (XB, YA), -.02, C + .1, g, seed=2)
    wall(b, STONE, (XB, YA), (XB, YB), -.02, C + .1, g, seed=3)
    wall(b, PLASTER, (XB, YB), (XF, YB), -.02, C + .1, g, seed=4)
    for i, (e, f, z0, z1) in enumerate(inn.FRONT_WINDOWS):
        o = [XF, f, z0]
        reveal(b, PLASTER, o, [0, -1, 0], Z, f - e, z1 - z0, .1, 1.9, group=g)
        layout.window(b, o, [0, -1, 0], f - e, z1 - z0, True, False, 40 + i, .1)
        beams(b, g, ([XF - .02, e - .2, z1 + .08], [XF - .02, f + .2, z1 + .08], .17, .16, [1, 0, 0]))
    reveal(b, STONE, [XF, c, 0], [0, -1, 0], Z, c - a, top, .10, sides="lrt", group=g)
    beams(b, g, *(([XF - .03, y, -.02], [XF - .03, y, top + .1], .16, .15, [1, 0, 0]) for y in (a - .08, c + .08)),
          ([XF - .04, a - .24, top + .065], [XF - .04, c + .24, top + .065], .2, .2, [1, 0, 0]))
    b.rock(ROCK, [XF + .12, (a + c) / 2, -.035], [.36, c - a + .1, .09], np.eye(3), 6, .03, 1.8, 71, group=g)
    # 벽의 뼈대
    posts = [([x, y, -.02], [x, y, C], .17, .15, [0, 1, 0]) for x in (XF - .02, -2.1, -3.6, XB + .02) for y in (YA + .02, YB - .02)]
    rails = [([XF, y, z], [XB, y, z], .13, .13, Z) for y in (YA + .03, YB - .03) for z in (.05, 1.2)]
    foot = [([XF - .02, p, .05], [XF - .02, q, .05], .12, .13, Z) for p, q in ((YA, a - .16), (c + .16, YB))]
    beams(b, g, *posts, *rails, *foot)
    # 천장: 계단 구멍을 비운다
    ceiling(b, C, sx, XF, YA, YB, g, 5)
    ceiling(b, C, XB, sx, YA, s0, g, 6)
    ceiling(b, C, XB, sx, s1, YB, g, 7)
    for i, y in enumerate(np.linspace(YA + .30, YB - .30, 12)):
        in_hole = s0 < y < s1
        beams(b, g, ([sx + .02 if in_hole else XB - .02, y, C - .085], [XF + .02, y, C - .085], .13, .18, Z))
    beams(b, g, ([-3.55, YA - .02, C - .30], [-3.55, YB + .02, C - .30], .26, .27, Z), ([sx + .06, s0 - .1, C - .02], [sx + .06, s1 + .1, C - .02], .14, .34, Z),
          ([XB, s1 + .07, C - .02], [sx, s1 + .07, C - .02], .14, .34, Z), ([-3.55, 5.02, 0], [-3.55, 5.02, C - .42], .22, .22, [1, 0, 0]))
    t = np.linspace(0, 1, 8)
    for s in (-1, 1):       # 가운데 기둥의 까치발
        b.sweep(TIMBER, np.stack([np.full(8, -3.55), 5.02 + s * (.08 + .58 * t**.8), C - 1.05 + .64 * t**1.4], -1), .13, .13, [1, 0, 0], tile=.8, seed=30 + s, color=shade(.85), group=g)
    b.rock(ROCK, [-3.55, 5.02, .03], [.40, .40, .14], np.eye(3), 5, .05, 1.8, 72, group=g)


def stairs(b):
    """뒷벽을 따라 아치 쪽으로 올라가는 계단과 난간."""
    g = "hall"
    sx, s0, s1 = STAIR
    rise, run = U / STEPS, (s1 - s0) / (STEPS - 1)
    kw = dict(tile=.8, wob=.003, chamfer=.010, group=g)
    rng = np.random.default_rng(21)
    for i in range(STEPS - 1):
        y, z = s1 - run * i, rise * (i + 1)
        b.beam(TIMBER, [XB, y - run / 2 + .015, z - .022], [sx - .02, y - run / 2 + .015, z - .022], run + .045, .044, Z, seg=.3, seed=130 + i, color=(*np.array([1.28, 1.12, .92]) * rng.uniform(.9, 1.08), 1), **kw)
        b.panel(PLANK, [XB, y - .012, z - rise], [1, 0, 0], Z, sx - XB, rise, 1.0, .5, group=g, uvoff=rng.random(2), color=shade(.8, .1, rng))
    b.panel(PLANK, [XB, s0 - .012, U - rise], [1, 0, 0], Z, sx - XB, rise, 1.0, .5, group=g, color=shade(.8))
    slope = unit([0, -(s1 - s0), U - rise])
    for x in (sx - .02,):
        p, q = np.array([x, s1 + .02, .10]), np.array([x, s0 - .02, U - .10])
        b.beam(TIMBER, p, q, .055, .30, [0, slope[2], -slope[1]], seed=150, color=shade(1.05), **kw)
    # 계단 밑의 널벽
    n = 13
    for i in range(n):
        y0 = s1 - .25 - i * .22
        z = (s1 - y0) / (s1 - s0) * (U - rise) - .10
        if z > .12:
            b.panel(PLANK, [sx - .05, y0 - .22, 0], [0, 1, 0], Z, .215, min(z, 2.5), 1.0, .6, group=g, uvoff=rng.random(2), color=shade(.85, .15, rng))
    # 난간: 기둥 둘, 손잡이, 살
    top = np.array([0, 0, .86])
    lo, hi = np.array([sx - .02, s1 - .06, rise]), np.array([sx - .02, s0 + .04, U])
    b.beam(TIMBER, [lo[0], lo[1] + .08, 0], [lo[0], lo[1] + .08, 1.18], .10, .10, [1, 0, 0], seed=160, color=shade(1.1), **kw)
    lathe(b, TIMBER, [lo[0], lo[1] + .08, 1.18], [(.05, 0), (.062, .02), (.062, .045), (.03, .065), (.045, .10), (.0, .135)], n=14, group=g, color=shade(1.1))
    b.beam(TIMBER, lo + top + [0, .08, 0], hi + top, .062, .07, [0, slope[2], -slope[1]], seed=161, color=shade((1.4, 1.25, 1.05)), **kw)
    for i in range(1, 15):
        p = lo + (hi - lo) * i / 15
        b.beam(TIMBER, p + [0, 0, -.03], p + top - [0, 0, .02], .032, .032, [1, 0, 0], seg=.5, seed=170 + i, color=shade(1.05, .1, rng), **{**kw, "chamfer": .006})


def rail(b, p, q, group, seed):
    """2층 계단 구멍을 두른 난간."""
    p, q = np.asarray(p, float), np.asarray(q, float)
    kw = dict(tile=.8, wob=.003, group=group)
    for e in (p, q):
        b.beam(TIMBER, e, e + Z * 1.02, .09, .09, [1, 0, 0], chamfer=.01, seed=seed, color=shade(1.05), **kw)
    b.beam(TIMBER, p + Z * .94, q + Z * .94, .06, .07, Z, chamfer=.014, seed=seed + 1, color=shade((1.4, 1.25, 1.05)), **kw)
    n = max(2, int(np.linalg.norm(q - p) / .16))
    for i in range(1, n):
        e = p + (q - p) * i / n
        b.beam(TIMBER, e, e + Z * .93, .030, .030, [1, 0, 0], seg=.5, chamfer=.006, seed=seed + 2 + i, color=shade(1.05), **kw)


def hearth(b):
    """돌 벽난로: 굵은 나무 상인방과 회벽 굴뚝."""
    g, D = "hall", FIRE_X - XB + .02
    y0, y1, top = FIRE_Y - FIRE_W / 2, FIRE_Y + FIRE_W / 2, 1.36
    half = MOUTH_W / 2
    st = dict(tile=1.7, disp=.05, height="stone_wall", group=g)
    b.panel(STONE, [FIRE_X, y0, -.02], [0, 1, 0], Z, FIRE_W, top + .02, res=.045, openings=[(FIRE_W / 2 - half, FIRE_W / 2 + half, 0, MOUTH_H + .02)], uvoff=(.2, .5), **st)
    for o, W in (([XB - .02, y0, -.02], [1, 0, 0]), ([FIRE_X, y1, -.02], [-1, 0, 0])):
        b.panel(STONE, o, W, Z, D, top + .02, res=.07, uvoff=(.6, .1), **st)
    # 안쪽: 그을린 벽
    soot = (.34, .31, .29, 1)
    back = XB + .10
    b.panel(STONE, [back, FIRE_Y - half + .14, -.02], [0, 1, 0], Z, MOUTH_W - .28, 1.5, res=.08, color=(.20, .185, .175, 1), **st)
    for s in (-1, 1):
        p, q = np.array([FIRE_X + .01, FIRE_Y + s * half, -.02]), np.array([back, FIRE_Y + s * (half - .14), -.02])
        side_wall(b, *((p, q) if s > 0 else (q, p)), st, soot)
    b.panel("dark", [back, FIRE_Y - half, 1.42], [0, 1, 0], [1, 0, 0], MOUTH_W, FIRE_X - back, 1, 1, group=g)
    b.panel(CLAY, [back - .02, FIRE_Y - half, .012], [1, 0, 0], [0, 1, 0], FIRE_X - back + .06, MOUTH_W, .9, .08, color=(.42, .38, .35, 1), bulge=lambda u, v: .008 * fbm(u * 5, v * 5, 4), group=g)
    rng = np.random.default_rng(31)
    for s in (-1, 1):       # 입구 옆의 굵은 돌
        for i in range(4):
            w = .30 if i % 2 else .20
            b.rock(ROCK, [FIRE_X - .06, FIRE_Y + s * (half + w / 2 - .02), .13 + i * .255], [.30, w, .25], np.eye(3), 6, .05, 1.6, 200 + i + s, shade(.95, .12, rng), g)
    for i in range(3):      # 앞에 깐 돌판
        b.rock(ROCK, [FIRE_X + .24, FIRE_Y - .76 + i * .76, -.012], [.50, .74, .07], np.eye(3), 6, .04, 1.6, 210 + i, shade(.85, .12, rng), g)
    b.beam(TIMBER, [FIRE_X - .02, y0 - .10, MOUTH_H + .17], [FIRE_X - .02, y1 + .10, MOUTH_H + .17], .30, .30, Z, seed=220, tile=.9, wob=.010, chamfer=.03, color=shade(.85), group=g)
    b.beam(TIMBER, [FIRE_X + .02, y0 - .14, top + .03], [FIRE_X + .02, y1 + .14, top + .03], .36, .06, Z, seed=221, tile=.8, wob=.004, chamfer=.012, color=shade(1.05), group=g)
    # 천장으로 좁아지는 굴뚝
    tx, tz, n, m = -5.72, C + .02, 30, 14
    u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m))
    inset = .34 * v
    bx = FIRE_X - .06
    H = .012 * fbm(u * 3, v * 2, 9)
    P = np.stack([bx + (tx - bx) * v + H, y0 + .06 + inset + u * (FIRE_W - .12 - 2 * inset), top + .05 + (tz - top) * v], -1)
    b.grid(PLASTER, P, np.stack([u * 1.0, v * .6], -1), np.stack([u * 1.9, v * 1.2], -1), group=g)
    for yy, sgn in ((y0 + .06, 1), (y1 - .06, -1)):
        u, v = np.meshgrid(np.linspace(0, 1, 8), np.linspace(0, 1, m))
        P = np.stack([XB + u * (bx + (tx - bx) * v - XB), yy + sgn * .34 * v, top + .05 + (tz - top) * v], -1)
        b.grid(PLASTER, P, np.stack([u * .5 + .3, v * .6], -1), np.stack([u * .8, v * 1.2], -1), flip=sgn < 0, group=g)
    # 장작과 숯불, 옆에 쌓은 장작
    c = np.array([FIRE_X - .36, FIRE_Y, .03])
    for i in range(54):
        r, a = .30 * rng.random() ** .6, rng.random() * 6.28
        s = rng.uniform(.035, .075)
        b.rock("ember", c + [np.cos(a) * r * .55, np.sin(a) * r, s * .35 + .05 * (1 - r / .32) * rng.random()], [s, s * rng.uniform(.7, 1.2), s * .75], np.eye(3), 3, .16, .5, 230 + i, group=g, density=.5)
    for i, (dy, dx, ang, tilt, z) in enumerate(((-.05, -.10, 1.45, .06, .13), (.03, .08, 1.68, -.05, .12), (.02, -.02, 1.30, .10, .24), (-.03, .03, 1.95, -.12, .30))):
        i0 = len(b.parts)
        split_log(b, c + [dx, dy, z], [np.cos(ang), np.sin(ang), tilt], .66, .075, 290 + i)
        for p in b.parts[i0:]:
            p["mat"], p["group"] = "ember", g
    for i in range(6):
        for j in range(4):
            split_log(b, [XB + .25 + rng.uniform(-.02, .02), y1 + .15 + j * .148 + (i % 2) * .05, .07 + i * .112], [1, rng.uniform(-.07, .07), 0], .40, .086, 300 + i * 10 + j)
    for p in b.parts:
        if p["group"] == "props":
            p["group"] = g


def side_wall(b, p, q, st, color):
    """벽난로 안의 비스듬한 옆벽. p에서 q로 갈 때 왼쪽이 보인다."""
    U_ = q - p
    b.panel(STONE, q, -U_, Z, np.linalg.norm(U_), 1.5, res=.08, color=color, **st)


def bar(b):
    """술청과 뒤 선반."""
    g = "hall"
    x0, x1 = BAR
    rng = np.random.default_rng(51)
    kw = dict(tile=.8, wob=.003, chamfer=.012, group=g)
    top, d = 1.06, .56
    for i in range(3):
        y = BAR_Y - d / 2 + d / 3 * (i + .5)
        b.beam(TIMBER, [x0 - .06, y, top - .028], [x1 + .06, y, top - .028], d / 3 - .004, .056, Z, seg=.12, seed=400 + i, color=(*np.array([1.45, 1.16, .88]) * rng.uniform(.92, 1.06), 1), **kw)
    yy = BAR_Y + d / 2 - .09
    n = 14
    w = (x1 - x0) / n
    for i in range(n):      # 앞면의 널
        b.beam(PLANK, [x0 + w * (i + .5), yy, .04], [x0 + w * (i + .5), yy, top - .06], w * .985, .03, [0, 1, 0], .5, tile=1., wob=.001, chamfer=.006, seed=410 + i, color=shade(.82, .16, rng), group=g)
    for z in (.09, top - .13):
        b.beam(TIMBER, [x0, yy + .02, z], [x1, yy + .02, z], .05, .11, Z, seed=430 + int(z * 10), color=shade(.95), **kw)
    for x in (x0 + .03, x1 - .03):
        b.panel(PLANK, [x + (.02 if x > -2 else -.02), BAR_Y - d / 2 + .06 if x > -2 else yy, 0], [0, 1 if x > -2 else -1, 0], Z, d - .15, top - .06, 1., .5, group=g, color=shade(.8))
    # 뒷벽의 선반: 아래는 술통 받침, 위는 그릇
    zs = (1.42, 1.80, 2.14)
    for i, z in enumerate(zs):
        for j in range(2):
            b.beam(PLANK, [x0 + .1, YA + .09 + .13 * j, z - .014], [x1 - .1, YA + .09 + .13 * j, z - .014], .126, .028, Z, tile=.9, wob=.002, chamfer=.006, seed=440 + i * 3 + j, color=shade((1.2, 1.05, .9), .1, rng), group=g)
    for x in np.linspace(x0 + .15, x1 - .15, 4):
        b.beam(TIMBER, [x, YA + .10, 1.24], [x, YA + .10, 2.42], .05, .06, [0, 1, 0], seed=int(-x * 40), color=shade(1.0), **kw)
    for y in (YA + .17, YA + .62):      # 술통 받침
        b.beam(TIMBER, [x0 + .1, y, .30], [x1 - .25, y, .30], .10, .10, Z, seed=int(y * 70), color=shade(.9), **kw)
    for x in np.linspace(x0 + .2, x1 - .35, 4):
        for y in (YA + .17, YA + .62):
            b.beam(TIMBER, [x, y, 0], [x, y, .26], .09, .09, [1, 0, 0], seed=int(-x * 30 + y), color=shade(.9), **kw)
    return top, zs


def loft(b):
    """2층 복도."""
    g = "loft"
    sx, s0, s1 = STAIR
    a, c, h = ROOM_DOOR
    x1 = MX - .14            # 방 벽의 복도 쪽 면
    floor(b, U, YG - .02, CORRIDOR, lambda y: (sx + .02 if s0 - .03 < y < s1 + .1 else XB - .03, x1 + (.10 if a < y < c else 0)), g, 8)
    wall(b, PLASTER, (x1, CORRIDOR), (x1, YG), U - .02, UC + .05, g, [(a, c, U - .02, U + h), ], seed=5)
    wall(b, PLASTER, (x1, YG), (XB, YG), U - .02, UC + .05, g, seed=6)
    wall(b, PLASTER, (XB, YG), (XB, CORRIDOR), C, UC + .05, g, seed=7)
    wall(b, PLASTER, (XB, CORRIDOR), (x1, CORRIDOR), U - .02, UC + .05, g, seed=8)
    # 계단 구멍의 옆면
    for o, W, l in (([sx, s1 + .1, C], [0, -1, 0], s1 + .1 - s0), ([sx, s0, C], [-1, 0, 0], sx - XB), ([XB, s1 + .1, C], [1, 0, 0], sx - XB)):
        b.panel(PLANK, o, W, Z, l, U - C, 1., .3, group=g, color=shade(.75))
    ceiling(b, UC, XB, x1, YG, CORRIDOR, g, 9, .9)
    for y in np.linspace(YG + .35, CORRIDOR - .3, 6):
        beams(b, g, ([XB, y, UC - .06], [x1, y, UC - .06], .12, .13, Z))
    beams(b, g, *(([x1 - .02, y, U], [x1 - .02, y, U + h + .1], .15, .13, [1, 0, 0]) for y in (a - .07, c + .07)), ([x1 - .03, a - .2, U + h + .06], [x1 - .03, c + .2, U + h + .06], .17, .16, [1, 0, 0]),
          ([XB + .02, YG, U + .05], [XB + .02, s0, U + .05], .1, .12, Z), ([x1 - .02, c + .15, U + .05], [x1 - .02, CORRIDOR, U + .05], .1, .12, Z),
          ([XB, YG + .02, U + .05], [x1, YG + .02, U + .05], .1, .12, Z), ([x1 - .02, 3.95, U], [x1 - .02, 3.95, UC], .15, .12, [1, 0, 0]))
    rail(b, [sx + .05, s0 + .02, U], [sx + .05, s1 + .12, U], g, 500)
    rail(b, [XB + .10, s1 + .16, U], [sx + .05, s1 + .16, U], g, 530)
    # 다른 손님 방의 닫힌 문
    door_leaf(b, [x1 + .035, 5.35, U + .01], [0, -1, 0], .9, 2.0, g, 560)
    beams(b, g, *(([x1 - .02, y, U], [x1 - .02, y, U + 2.1], .14, .12, [1, 0, 0]) for y in (4.38, 5.42)), ([x1 - .03, 4.26, U + 2.06], [x1 - .03, 5.54, U + 2.06], .16, .15, [1, 0, 0]))


def door_leaf(b, origin, U_, w, h, group, seed, thick=.045):
    """앞뒤가 다 보이는 널문. 보이는 앞면은 U x Z."""
    U_ = unit(U_)
    N = np.cross(U_, Z)
    o = np.asarray(origin, float)
    rng = np.random.default_rng(seed)
    n = 5
    i0 = len(b.parts)
    for i in range(n):
        c = o + U_ * w / n * (i + .5)
        b.beam(PLANK, c + Z * .012, c + Z * (h - .012), w / n * .985, thick, N, .5, chamfer=.006, wob=.001, tile=1.0, color=shade(.95, .16, rng), seed=seed + i)
    for z in (.30, h - .34):
        for s in (-1, 1):
            p = o + Z * z + N * s * (thick / 2 + .008)
            if s > 0:
                b.beam(IRON, p + U_ * .02, p + U_ * w * .74, .014, .05, Z, .3, chamfer=.003, wob=.0008, tile=.6, seed=seed + 20)
            else:
                b.beam(PLANK, p + U_ * .05, p + U_ * (w - .05), .03, .12, Z, .5, chamfer=.008, wob=.001, tile=.8, color=shade(.98), seed=seed + 21)
    t = np.linspace(0, 2 * np.pi, 17)
    for s in (-1, 1):
        ring = o + U_ * w * .88 + Z * .98 + N * s * (thick / 2 + .035)
        b.sweep(IRON, ring + np.outer(np.cos(t), U_) * .045 + np.outer(np.sin(t), Z) * .045, .011, .011, N, chamfer=.003, wob=0, caps=False, tile=.5)
        b.rock(IRON, ring + Z * .05 - N * s * .02, [.04, .04, .04], np.eye(3), 3, .02, .5, 1)
    for p in b.parts[i0:]:
        p["group"] = group


def mine(b):
    """내 방."""
    g = "mine"
    a, c, h = ROOM_DOOR
    e, f, z0, z1 = inn.MY_END
    p, q, w0, w1 = inn.MY_FRONT
    floor(b, U, YG - .02, MY + .02, lambda y: (MX - (.06 if a < y < c else .02), XR + .03), g, 12)
    b.panel("dark", [MX - .1, YG - .05, U - .02], [1, 0, 0], [0, 1, 0], XR - MX + .2, MY - YG + .1, 1, 2, group=g)
    wall(b, PLASTER, (XR, MY), (XR, YG), U - .02, UC + .05, g, [(p, q, w0, w1)], seed=9)
    wall(b, PLASTER, (XR, YG), (MX, YG), U - .02, UC + .05, g, [(e, f, z0, z1)], res=.06, seed=10)
    wall(b, PLASTER, (MX, YG), (MX, MY), U - .02, UC + .05, g, [(a, c, U - .02, U + h)], seed=11)
    wall(b, PLASTER, (MX, MY), (XR, MY), U - .02, UC + .05, g, seed=12)
    reveal(b, PLASTER, [XR, q, w0], [0, -1, 0], Z, q - p, w1 - w0, .12, 1.9, group=g)
    layout.window(b, [XR, q, w0], [0, -1, 0], q - p, w1 - w0, True, False, 44, .12)
    # 아치 쪽 창: 두 짝을 안으로 활짝 열어 두었다
    reveal(b, PLASTER, [f, YG, z0], [-1, 0, 0], Z, f - e, z1 - z0, .27, 1.9, group=g)
    y, w = YG - .035, .084                 # 바깥 창틀의 안쪽을 덮는 틀
    beams(b, g, *[([x, y, z0], [x, y, z1], w, .036, [0, 1, 0]) for x in (e + w / 2, f - w / 2)], *[([e, y, z], [f, y, z], w, .038, [0, 1, 0]) for z in (z0 + w / 2, z1 - w / 2)])
    for hinge, s in ((e, -1), (f, 1)):
        ang = np.radians(112 if s < 0 else 104)
        D_ = np.array([-s * np.cos(ang), np.sin(ang), 0])
        casement(b, np.array([hinge, YG + .015, z0 + .02]), D_, (f - e) / 2 - .01, z1 - z0 - .04, g, 600 + s)
    beams(b, g, ([e - .22, YG + .01, z1 + .09], [f + .22, YG + .01, z1 + .09], .17, .17, [0, 1, 0]), ([XR - .01, p - .2, w1 + .08], [XR - .01, q + .2, w1 + .08], .15, .16, [1, 0, 0]))
    b.beam(TIMBER, [e - .08, YG + .07, z0 - .02], [f + .08, YG + .07, z0 - .02], .26, .045, Z, tile=.8, wob=.003, chamfer=.012, seed=620, color=shade((1.4, 1.25, 1.05)), group=g)
    # 뼈대와 천장의 들보
    posts = [([x, y, U], [x, y, UC], .15, .13, [0, 1, 0]) for x in (XR - .02, -.95, MX + .02) for y in (YG + .02, MY - .02) if not (x == -.95 and y > 1)]
    rails = [([MX, MY - .03, z], [XR, MY - .03, z], .11, .11, Z) for z in (U + .05, U + 1.12)] + [([MX, YG + .03, U + .05], [XR, YG + .03, U + .05], .11, .11, Z),
             ([XR - .02, YG, U + .05], [XR - .02, MY, U + .05], .11, .11, Z), ([MX + .02, c + .15, U + .05], [MX + .02, MY, U + .05], .11, .11, Z)]
    frame = [([MX + .02, y, U], [MX + .02, y, U + h + .1], .14, .12, [1, 0, 0]) for y in (a - .07, c + .07)] + [([MX + .03, a - .2, U + h + .06], [MX + .03, c + .2, U + h + .06], .16, .15, [1, 0, 0])]
    beams(b, g, *posts, *rails, *frame)
    b.panel(PLASTER, [MX, YG, UC], [0, 1, 0], [1, 0, 0], MY - YG, XR - MX, 1.9, .2, bulge=lambda u, v: .014 * fbm(u, v, 33), group=g)
    for y, w, d in ((.52, .14, .16), (1.33, .14, .16), (2.14, .14, .16), (2.97, .32, .26), (3.62, .14, .16)):     # 굵은 들보는 작은 박공의 처마를 가린다
        beams(b, g, ([MX - .02, y, UC + .01 - d / 2], [XR + .02, y, UC + .01 - d / 2], w, d, Z))
    bed(b)
    # 옷걸이
    b.beam(TIMBER, [MX + .05, 2.05, U + 1.62], [MX + .05, 3.25, U + 1.62], .03, .10, Z, tile=.8, chamfer=.008, seed=640, color=shade(1.1), group=g)
    for y in (2.2, 2.5, 2.8, 3.1):
        b.beam(TIMBER, [MX + .06, y, U + 1.61], [MX + .16, y, U + 1.65], .022, .022, Z, chamfer=.006, wob=.001, tile=.5, seed=641, color=shade(1.2), group=g)


def casement(b, o, D_, w, h, group, seed):
    """유리를 끼운 창짝. D_는 경첩에서 뻗는 방향."""
    f = .05
    M = np.cross(D_, Z)
    kw = dict(chamfer=.007, wob=.001, tile=.7, color=shade(.95), group=group)
    for t in (f / 2, w - f / 2):
        b.beam(TIMBER, o + D_ * t, o + D_ * t + Z * h, f, .042, M, seed=seed, **kw)
    for z in (f / 2, h - f / 2):
        b.beam(TIMBER, o + Z * z, o + D_ * w + Z * z, .042, f, Z, seed=seed + 1, **kw)
    b.beam(TIMBER, o + Z * h * .5, o + D_ * w + Z * h * .5, .026, .026, Z, seed=seed + 2, **kw)
    for s in (0, 1):
        q = np.array([o + D_ * f * .8, o + D_ * (w - f * .8), o + D_ * (w - f * .8) + Z * h, o + D_ * f * .8 + Z * h]) + M * (.004 if s else -.004) + Z * [[f * .8], [f * .8], [-f * .8], [-f * .8]]
        b.add("casement", q, [(0, 1, 2, 3)[::1 if s else -1]], [(0, 0), (w / .5, 0), (w / .5, h / .5), (0, h / .5)], [(0, 0), (w, 0), (w, h), (0, h)], group=group)


def bed(b):
    g = "mine"
    x, y = BED
    W, L_ = 1.10, 2.02
    z = U + .40            # 요 밑의 높이
    kw = dict(tile=.8, wob=.003, chamfer=.012, group=g)
    tone = (1.25, 1.05, .85)
    rng = np.random.default_rng(71)
    for sx in (-1, 1):
        for sy, h in ((1, 1.10), (-1, .74)):
            q = [x + sx * (W / 2 + .02), y + sy * L_ / 2]
            b.beam(TIMBER, [*q, U], [*q, U + h], .085, .085, [1, 0, 0], seed=700 + sx + sy * 3, color=shade(tone, .08, rng), **kw)
            lathe(b, TIMBER, [*q, U + h], [(.045, 0), (.052, .012), (.028, .035), (.042, .065), (.036, .095), (0, .115)], n=12, group=g, color=shade(tone))
        b.beam(TIMBER, [x + sx * (W / 2 + .015), y - L_ / 2, z - .03], [x + sx * (W / 2 + .015), y + L_ / 2, z - .03], .05, .18, Z, seed=710 + sx, color=shade(tone, .08, rng), **kw)
    for sy, zs in ((1, (.34, .62, .82, 1.0)), (-1, (.34, .60))):
        for k in zs:
            b.beam(TIMBER, [x - W / 2, y + sy * L_ / 2, U + k], [x + W / 2, y + sy * L_ / 2, U + k], .035, .17, Z, seed=720 + int(k * 10) + sy, color=shade(tone, .1, rng), **kw)
    d = np.load(f"{os.environ.get('OUT_DIR', '/root/build/inn')}/bedding.npz")
    for name, mat, flip, tile in (("mattress", "sack", True, .5), ("pillow", "linen", True, .5), ("sheet", "linen", False, .5), ("blanket", "wool", False, .62), ("fold", "linen", False, .5)):
        P = d[name] + [x, y, z]
        r, c = P.shape[:2]
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[r // 2], axis=0), axis=1))])
        t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[:, c // 2], axis=0), axis=1))])
        uv = np.stack(np.broadcast_arrays(s[None] / tile, t[:, None] / tile), -1)
        b.grid(mat, P, uv, None, group=g, flip=flip)
        if not flip and name != "fold":      # 늘어진 자락의 안쪽
            b.grid(mat, P - [0, 0, .003], uv, None, (.7, .7, .7, 1), group=g, flip=True, density=.4)


def rug(b, x, y, z, w, l, group, seed, bands):
    """줄무늬로 짠 깔개."""
    u, v = np.meshgrid(np.linspace(0, 1, 22), np.linspace(0, 1, 41))
    P = np.stack([x + (u - .5) * w + .012 * fbm(v * 4, u * 2, seed), y + (v - .5) * l, z + .014 + .006 * fbm(u * 5, v * 7, seed) - .010 * (np.maximum(np.abs(u - .5), np.abs(v - .5)) > .49)], -1)
    col = np.ones((*u.shape, 4))
    base, line = np.array(bands[0]), np.array(bands[1])
    k = np.abs(v - .5) * 2
    stripe = ((k > .80) & (k < .90)) | ((k > .60) & (k < .65)) | (k < .06)
    col[..., :3] = np.where(stripe[..., None], line, base)
    b.grid("rug", P, np.stack([u * w / .8, v * l / .8], -1), np.stack([u * w, v * l], -1), col, group=group)


def build():
    b = Builder()
    hall(b)
    stairs(b)
    hearth(b)
    info = dict(bar=bar(b))
    loft(b)
    mine(b)
    rug(b, -4.55, 6.85, 0, 1.0, 1.7, "hall", 5, ((.95, .32, .22), (.95, .80, .52)))
    rug(b, -2.55, 2.45, U, .75, 1.5, "mine", 6, ((.35, .48, .62), (.95, .82, .58)))
    a, c, top = inn.DOOR
    room.X0, room.F, keep = XF, 0.0, (room.X0, room.F, room.DOOR)      # 빵집 문의 뒷면을 그대로 쓴다
    room.DOOR = (a, c, top)
    i0 = len(b.parts)
    room.door_inside(b)
    room.X0, room.F, room.DOOR = keep
    for p in b.parts[i0:]:
        p["group"] = "front_door"
    a, c, h = ROOM_DOOR
    door_leaf(b, [MX - .07, c - .005, U + .012], [0, -1, 0], c - a - .01, h - .02, "room_door", 580)
    names = dict(house="hall", glass="hall", props="hall")
    for p in b.parts:
        if p["group"] in names:
            p["group"] = "mine" if p["v"][:, 2].mean() > U and p["v"][:, 0].mean() > MX else "loft" if p["v"][:, 2].mean() > U else "hall"
    return b, info
