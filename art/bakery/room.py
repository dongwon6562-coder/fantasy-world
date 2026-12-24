"""빵집 안의 배치. 좌표는 골목(art/alley/layout.py)과 같다: 문이 +X 쪽, 화덕이 -X 쪽 벽에 있다."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../alley"))
from geo import Builder, fbm, noise, sample, height_map, unit   # noqa: E402
from layout import shade, window   # noqa: E402

X0, X1 = -2.05, -6.6       # 골목 쪽 벽, 화덕 쪽 벽
YA, YB = 6.4, 12.1
F, C = .14, 2.60           # 바닥, 천장
DOOR = (8.95, 10.0, 2.08)  # 문: 양 끝의 y, 높이
WINDOWS = ((7.05, 7.95, 1.0, 1.9), (10.95, 11.8, 1.0, 1.9))
OVEN_Y, OVEN_W, OVEN_X = 9.35, 2.0, -5.35    # 화덕 가운데, 폭, 앞면
MOUTH_W, MOUTH_Z, MOUTH_H = .84, F + .84, .58
Z = np.array([0, 0, 1.])
STONE, PLASTER, TIMBER, PLANK, BRICK, CLAY, ROCK, IRON = "stone2", "plaster", "timber", "plank", "brick", "clay", "rock", "iron"


def board(b, p0, along, across, length, width, seed, z=0.0, color=(1, 1, 1, 1), mat=PLANK, group="room"):
    """윗면만 있는 마루널. 가운데가 살짝 닳아 있다."""
    rng = np.random.default_rng(seed)
    prof = np.array([0, .006, width * .35, width * .65, width - .006, width])
    drop = np.array([-.012, 0, -.0015, -.0015, 0, -.012])
    s = np.linspace(0, length, max(2, int(length / .45) + 1))
    A, B = unit(along), unit(across)
    lift, tilt = rng.uniform(-.003, .002), rng.uniform(-.004, .004)
    P = (np.asarray(p0, float) + s[:, None, None] * A + prof[None, :, None] * B
         + (z + lift + drop[None, :, None] + tilt * (s[:, None, None] / max(length, .1) - .5)) * Z)
    off = rng.random(2)
    uv = np.stack(np.broadcast_arrays(prof[None] / 1.0 + off[0], s[:, None] / 1.0 + off[1]), -1)
    flip = np.dot(np.cross(B, A), Z) < 0
    b.grid(mat, P, uv, np.stack(np.broadcast_arrays(prof[None], s[:, None]), -1), color, flip=bool(flip), group=group)


def lathe(b, mat, center, profile, axis=(0, 0, 1), n=20, tile=.5, color=(1, 1, 1, 1), group="props", density=1.0):
    """profile은 (반지름, 축 방향 높이)의 줄."""
    axis = unit(axis)
    u = unit(np.cross(axis, [0, 1, 0] if abs(axis[1]) < .9 else [1, 0, 0]))
    w = np.cross(axis, u)
    pr = np.asarray(profile, float)
    a = np.linspace(0, 2 * np.pi, n + 1)
    P = (np.asarray(center, float) + pr[:, None, 1:] * axis
         + pr[:, None, :1] * (np.cos(a)[None, :, None] * u + np.sin(a)[None, :, None] * w))
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pr, axis=0).T))])
    R = max(pr[:, 0].max(), .01)
    uv = np.stack(np.broadcast_arrays(a[None] * R / tile, s[:, None] / tile), -1)
    b.grid(mat, P, uv, np.stack(np.broadcast_arrays(a[None] * R, s[:, None]), -1), color, group=group, density=density)


def reveal(b, mat, o, U, V, w, h, depth, tile=2.0, sides="lrtb", group="room"):
    """구멍의 안쪽 네 면. 벽의 바깥 방향은 U x V이고, 구멍은 그 반대로 파인다."""
    U, V = unit(U), unit(V)
    N = np.cross(U, V)
    o = np.asarray(o, float)
    for key, A, B, l, flip in (("l", o, V, h, 0), ("r", o + U * w, V, h, 1), ("b", o, U, w, 1), ("t", o + V * h, U, w, 0)):
        if key not in sides:
            continue
        s, t = np.meshgrid(np.linspace(0, l, max(2, int(l / .1) + 1)), np.linspace(0, depth, max(2, int(depth / .08) + 1)))
        P = A + s[..., None] * B - t[..., None] * N
        b.grid(mat, P, np.stack([s / tile + .2, t / tile + .1], -1), np.stack([s, t], -1), flip=not flip, group=group)


def shell(b):
    rng = np.random.default_rng(2)
    # 마루: 골목 쪽에서 화덕 쪽으로 뻗은 널
    y, k = YA - .05, 0
    while y < YB + .05:
        w = rng.uniform(.17, .25)
        x = X1 - .02
        while x < X0 + .1:
            l = min(rng.uniform(1.4, 2.8), X0 + .12 - x)
            board(b, [x, y, F], [1, 0, 0], [0, 1, 0], l - .004, w - .005, 100 + k, color=shade(1.0, .22, rng))
            x += l
            k += 1
        y += w
    b.panel("dark", [X1 - .05, YA - .05, F - .02], [1, 0, 0], [0, 1, 0], X0 - X1 + .2, YB - YA + .1, 1, 2, group="room")
    # 벽: 화덕 쪽은 돌, 나머지는 회벽에 나무 기둥
    H = C - F + .1
    warp = lambda u, v: .02 * fbm(u * .7, v * .7, 31)
    b.panel(STONE, [X1, YA, F - .02], [0, 1, 0], Z, YB - YA, H, 2.0, .04, .05, "stone_wall", bulge=warp, uvoff=(.3, .1), group="room")
    plaster = dict(tile=1.9, res=.05, disp=.012, height="white_rough_plaster", group="room")
    ops = [(YB - DOOR[1], YB - DOOR[0], 0, DOOR[2] - F + .02)] + [(YB - d, YB - c, z0 - F + .02, z1 - F + .02) for c, d, z0, z1 in WINDOWS]
    b.panel(PLASTER, [X0, YB, F - .02], [0, -1, 0], Z, YB - YA, H, openings=ops, uvoff=(.7, .4), bulge=warp, **plaster)
    b.panel(PLASTER, [X0, YA, F - .02], [-1, 0, 0], Z, X0 - X1, H, uvoff=(.1, .6), bulge=warp, **plaster)
    b.panel(PLASTER, [X1, YB, F - .02], [1, 0, 0], Z, X0 - X1, H, uvoff=(.5, .2), bulge=warp, **plaster)
    for c, d, z0, z1 in WINDOWS:
        o = [X0, d, z0]
        reveal(b, PLASTER, o, [0, -1, 0], Z, d - c, z1 - z0, .1, 1.9)
        window(b, o, [0, -1, 0], d - c, z1 - z0, True, False, int(c * 10), .1)
        b.beam(TIMBER, [X0 - .02, c - .2, z1 + .08], [X0 - .02, d + .2, z1 + .08], .17, .16, [1, 0, 0], tile=.8, seed=int(c * 7), color=shade(.9), group="room")
    a, c, top = DOOR
    reveal(b, STONE, [X0, c, F], [0, -1, 0], Z, c - a, top - F, .09, sides="lrt")
    for y in (a - .08, c + .08):
        b.beam(TIMBER, [X0 - .03, y, F - .02], [X0 - .03, y, top + .1], .16, .15, [1, 0, 0], tile=.8, seed=int(y * 30), color=shade(.88), group="room")
    b.beam(TIMBER, [X0 - .04, a - .24, top + .065], [X0 - .04, c + .24, top + .065], .2, .2, [1, 0, 0], tile=.8, seed=44, color=shade(.85), group="room")
    b.rock(ROCK, [X0 + .10, (a + c) / 2, F - .035], [.34, c - a + .1, .09], np.eye(3), 6, .03, 1.8, 71, group="room")   # 문지방
    kw = dict(tile=.8, wob=.006, chamfer=.02, group="room")
    # 벽을 따라 선 기둥과 걸레받이 자리의 토대
    for x in (X0 - .02, -3.55, -5.1, X1 + .02):
        for y, N in ((YA + .02, 1), (YB - .02, -1)):
            b.beam(TIMBER, [x, y, F - .02], [x, y, C], .17, .15, [0, 1, 0], seed=int(abs(x * 31 + y * 7)), color=shade(.92, .14, rng), **kw)
    for y, xs in ((YA + .03, (X0, X1)), (YB - .03, (X0, X1))):
        b.beam(TIMBER, [xs[0], y, F + .05], [xs[1], y, F + .05], .14, .13, Z, seed=int(y * 9), color=shade(.8), **kw)
        b.beam(TIMBER, [xs[0], y, F + 1.18], [xs[1], y, F + 1.18], .12, .13, Z, seed=int(y * 11), color=shade(.9), **kw)
    for p, q in (((X0 - .02, YA, F + .05), (X0 - .02, a - .16, F + .05)), ((X0 - .02, c + .16, F + .05), (X0 - .02, YB, F + .05))):
        b.beam(TIMBER, p, q, .12, .13, Z, seed=int(p[1] * 13), color=shade(.8), **kw)
    # 천장: 널과 장선, 가운데를 받치는 굵은 보
    w = .24
    for i, x in enumerate(np.arange(X1, X0, w)):
        b.panel(PLANK, [x, YA, C + rng.uniform(0, .006)], [0, 1, 0], [1, 0, 0], YB - YA, w - .006, 1.0, .8, group="room",
                uvoff=rng.random(2), color=shade(.8, .2, rng))
    b.panel("dark", [X1, YA, C + .02], [0, 1, 0], [1, 0, 0], YB - YA, X0 - X1, 1, 2, group="room")
    for i, y in enumerate(np.linspace(YA + .28, YB - .28, 8)):
        b.beam(TIMBER, [X1 - .02, y, C - .085], [X0 + .02, y, C - .085], .13, .18, Z, seed=500 + i, color=shade(.88, .16, rng), **kw)
    b.beam(TIMBER, [-4.35, YA - .02, C - .29], [-4.35, YB + .02, C - .29], .25, .25, Z, seed=61, color=shade(.95), tile=.9, wob=.009, chamfer=.03, group="room")
    t = np.linspace(0, 1, 8)
    for y, s in ((YA + .04, 1), (YB - .04, -1)):
        b.sweep(TIMBER, np.stack([np.full(8, -4.35), y + s * .62 * t**.8, C - 1.05 + .66 * t**1.4], -1), .14, .14, [1, 0, 0], tile=.8, seed=int(y * 3), color=shade(.85), group="room")


def bricks_ring(b, x, cy, z0, r, rise, start, stop, n, size, seed, lean=1.0):
    """입구를 두른 쐐기 벽돌."""
    rng = np.random.default_rng(seed)
    for i in range(n):
        t = start + (stop - start) * (i + .5) / n
        c = np.array([x, cy + np.cos(t) * r, z0 + np.sin(t) * rise])
        R = unit([0, np.cos(t), np.sin(t) * lean])
        T = np.cross([1, 0, 0], R)
        b.rock(CLAY, c, size, np.array([[1, 0, 0], R, T]), 4, .035, .5, seed + i, shade((1.0, .86, .78), .28, rng), "room", density=.8)


def oven(b):
    ya, yb = OVEN_Y - OVEN_W / 2, OVEN_Y + OVEN_W / 2
    D = OVEN_X - X1 + .02
    top = F + 1.72
    br = dict(tile=1.75, res=.025, disp=.016, height="castle_brick_02_red", group="room")
    half, spring = MOUTH_W / 2, .22    # 입구 아치: 곧은 옆면 높이
    def arch(y, z, w, straight, h):
        """1보다 작으면 구멍 안."""
        return np.where(z < straight, np.abs(y) / w, np.hypot(y / w, (z - straight) / (h - straight)))
    lo, lw, lh = .10, .52, .60         # 아래 장작 칸: 바닥에서의 높이, 반폭, 높이
    def keep(u, v):
        y, z = u - OVEN_W / 2, v - .02
        a = (z > MOUTH_Z - F) & (arch(y, z - (MOUTH_Z - F), half + .035, spring, MOUTH_H + .035) < 1)
        c = (z > lo) & (arch(y, z - lo, lw + .035, .26, lh - lo + .035) < 1)
        return ~(a | c)
    bend = lambda u, v: .012 * fbm(u * 1.1, v * 1.1, 8)
    b.panel(BRICK, [OVEN_X, ya, F - .02], [0, 1, 0], Z, OVEN_W, top - F + .02, keep=keep, bulge=bend, **br)
    side = {**br, "res": .05}
    b.panel(BRICK, [X1 - .02, ya, F - .02], [1, 0, 0], Z, D, top - F + .02, uvoff=(.4, 0), **side)
    b.panel(BRICK, [OVEN_X, yb, F - .02], [-1, 0, 0], Z, D, top - F + .02, uvoff=(.7, 0), **side)
    # 모서리를 물린 벽돌이 둥글게 닳은 느낌: 가는 기둥
    for y in (ya, yb):
        for i in range(12):
            b.rock(CLAY, [OVEN_X - .048, y + (.048 if y == ya else -.048), F + .07 + i * .142], [.12 if i % 2 else .2, .2 if i % 2 else .12, .128], np.eye(3), 4,
                   .04, .5, 700 + i + int(y * 10), shade((1.0, .84, .76), .25, np.random.default_rng(i)), "room", density=.8)
    # 입구의 벽돌 띠, 안쪽 굴, 받침 돌
    for (r, rise, z, n, seed) in ((half + .075, MOUTH_H - spring + .075, MOUTH_Z + spring, 15, 800), (lw + .07, lh - lo - .26 + .07, F + lo + .26, 17, 840)):
        bricks_ring(b, OVEN_X - .01, OVEN_Y, z, r, rise, 0, np.pi, n, [.13, .15, .092], seed)
    for s in (-1, 1):
        for i in range(2):
            b.rock(CLAY, [OVEN_X - .01, OVEN_Y + s * (half + .075), MOUTH_Z + .055 + i * .105], [.13, .15, .096], np.eye(3), 4, .035, .5, 870 + i + s, shade((1, .84, .76)), "room", density=.8)
            b.rock(CLAY, [OVEN_X - .01, OVEN_Y + s * (lw + .07), F + lo + .06 + i * .125], [.13, .15, .115], np.eye(3), 4, .035, .5, 880 + i + s, shade((1, .84, .76)), "room", density=.8)
    # 굴: 입구에서 안으로 갈수록 넓어지는 둥근 천장
    def tunnel(mat, w, h, straight, z, depth, grow, seed, color):
        t = np.linspace(0, 1, 27)
        th = np.pi * t
        yy = np.cos(th)
        zz = np.where(True, straight + (h - straight) * np.sin(th), 0)
        prof = np.concatenate([[(1, 0)], np.stack([yy, zz], -1), [(-1, 0)]])
        s = np.concatenate([np.linspace(0, .2, 4), np.linspace(.2, depth, 14)[1:]])
        g = 1 + grow * np.clip((s - .2) / .25, 0, 1) ** .6
        close = np.sqrt(np.clip(1 - np.clip((s - depth * .62) / (depth * .38), 0, 1) ** 2, 0.0004, 1))
        P = np.stack([np.broadcast_to(OVEN_X - s[:, None], (len(s), len(prof))),
                      OVEN_Y + prof[None, :, 0] * w * (g * close)[:, None],
                      z + prof[None, :, 1] * (1 + .10 * (g > 1.05))[:, None] * (.35 + .65 * close)[:, None]], -1)
        P = P + (noise(P[..., 0] * 9, P[..., 1] * 9 + P[..., 2] * 7, seed) * .018)[..., None] * [0, 1, 1] * (s > .02)[:, None, None]
        l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[6], axis=0), axis=1))])
        uv = np.stack(np.broadcast_arrays(l[None] / 1.75, s[:, None] / 1.75), -1)
        # 안쪽 끝은 그을음으로 검다. 벽돌 그림이 한 점으로 모이는 자리도 함께 가려진다
        soot = 1 - .93 * np.clip((s / depth - .55) / .33, 0, 1) ** .8
        shades = np.ones((*P.shape[:2], 4)) * color
        shades[..., :3] *= soot[:, None, None] * (1 - .35 * np.clip(prof[None, :, 1:] / h, 0, 1))
        b.grid(mat, P, uv, None, shades, group="oven")
    tunnel(BRICK, half + .035, MOUTH_H + .035, spring, MOUTH_Z, 1.02, .34, 5, (.75, .68, .62, 1))
    tunnel(BRICK, lw + .035, lh - lo + .035, .26, F + lo, .7, 0.0, 6, (.7, .7, .7, 1))
    b.panel(CLAY, [OVEN_X - 1.05, OVEN_Y - .62, MOUTH_Z], [1, 0, 0], [0, 1, 0], 1.09, 1.24, .9, .06, color=(.55, .5, .46, 1), bulge=lambda u, v: .006 * fbm(u * 5, v * 5, 4), group="oven")
    b.panel(CLAY, [OVEN_X - .75, OVEN_Y - .56, F + lo], [1, 0, 0], [0, 1, 0], .77, 1.12, .9, .1, color=(.5, .46, .42, 1), group="oven")
    b.rock(ROCK, [OVEN_X + .09, OVEN_Y, MOUTH_Z - .037], [.36, 1.34, .105], np.eye(3), 9, .03, 1.4, 90, shade(.95), "room")
    # 윗선반 들보와 벽으로 기울어 올라가는 굴뚝 후드
    b.beam(TIMBER, [OVEN_X + .03, ya - .09, top + .06], [OVEN_X + .03, yb + .09, top + .06], .24, .15, Z, seed=91, tile=.8, wob=.008, chamfer=.02, color=shade(.8), group="room")
    b.panel(PLASTER, [X1, ya - .02, top + .02], [1, 0, 0], [0, 1, 0], D, OVEN_W + .04, 1.9, .3, group="room")
    bx, tx, tz = OVEN_X - .12, -6.05, C + .02
    n, m = 34, 14
    u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m))
    inset = .42 * v
    H = sample(height_map("white_rough_plaster"), u, v * .5) * .014 + .012 * fbm(u * 3, v * 2, 9)
    P = np.stack([bx + (tx - bx) * v + H, ya + .06 + inset + u * (OVEN_W - .12 - 2 * inset), top + .02 + (tz - top) * v], -1)
    b.grid(PLASTER, P, np.stack([u * 1.0, v * .5], -1), np.stack([u * 1.9, v * 1.0], -1), group="room")
    for y0, sgn in ((ya + .06, 1), (yb - .06, -1)):
        u, v = np.meshgrid(np.linspace(0, 1, 12), np.linspace(0, 1, m))
        P = np.stack([X1 + u * (bx + (tx - bx) * v - X1), y0 + sgn * .42 * v, top + .02 + (tz - top) * v], -1)
        b.grid(PLASTER, P, np.stack([u * .6 + .3, v * .5], -1), np.stack([u * 1.1, v * 1.0], -1), flip=sgn < 0, group="room")
    # 화덕 앞의 벽돌 바닥
    rng = np.random.default_rng(12)
    for i in range(3):
        for j in range(11):
            b.rock(CLAY, [OVEN_X + .13 + i * .205, OVEN_Y - 1.05 + j * .212 + (i % 2) * .05, F - .012], [.198, .204, .05], np.eye(3), 4, .03, .5, 900 + i * 20 + j,
                   shade((.80, .68, .62), .25, rng), "room", density=.9)


def split_log(b, p, axis, length, r, seed, up=(0, 0, 1)):
    """네 쪽으로 쪼갠 장작: 껍질 쪽은 둥글고 속은 각지다."""
    rng = np.random.default_rng(seed)
    A = unit(axis)
    S = unit(np.cross(A, up))
    W = np.cross(S, A)
    spin = rng.random() * 2 * np.pi
    a = np.linspace(-.8, .8, 6)
    ring = np.concatenate([[[-.35, 0]], np.stack([np.cos(a) - .35, np.sin(a)], -1)])
    ring = ring @ np.array([[np.cos(spin), np.sin(spin)], [-np.sin(spin), np.cos(spin)]]) * r
    ring = np.concatenate([ring, ring[:1]])
    s = np.linspace(-.5, .5, 5) * length
    j = rng.normal(0, r * .05, (5, 8, 2))
    j[:, 7] = j[:, 0]
    q = ring[None] + j
    P = np.asarray(p, float) + s[:, None, None] * A + q[..., :1] * S + q[..., 1:] * W
    per = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(ring, axis=0), axis=1))])
    off = rng.random(2)
    wood, bark = shade((1.75, 1.45, 1.12), .15, rng), shade((.62, .52, .44), .15, rng)
    for cols, col, mat in ((slice(1, 7), bark, "bark"), ([6, 7], wood, TIMBER), ([0, 1], wood, TIMBER)):
        G = P[:, cols]
        l = per[cols] if not isinstance(cols, list) else np.array([0, r])
        uv = np.stack(np.broadcast_arrays(l[None] / .5 + off[0], s[:, None] / .5 + off[1]), -1)
        b.grid(mat, G, uv, None, col, flip=True, group="props")
    for e, sgn in ((0, 1), (-1, -1)):
        v = np.concatenate([P[e, :7], (P[e, :1] + P[e, 6:7]) / 2])
        f = np.array([(0, 1, 2, 3), (0, 3, 4, 5), (0, 5, 6, 7)])
        flat = np.concatenate([ring[:7], (ring[:1] + ring[6:7]) / 2])
        b.add("logend", v, f if sgn > 0 else f[:, ::-1], flat / (2.2 * r) + .5, flat, shade((1.5, 1.25, .98), .12, rng), "props")


def firewood(b):
    rng = np.random.default_rng(5)
    # 화덕 아래 칸
    for i in range(3):
        for j in range(6 - i):
            split_log(b, [OVEN_X - .27 + rng.uniform(-.04, .04), OVEN_Y - .36 + j * .145 + i * .07, F + .17 + i * .115], [1, rng.uniform(-.06, .06), 0], .42, .085, 1000 + i * 10 + j)
    # 화덕 오른쪽, 돌벽에 기대어 쌓은 장작 더미
    for i in range(9):
        for j in range(8):
            split_log(b, [X1 + .27 + rng.uniform(-.03, .03), 10.62 + j * .148 + (i % 2) * .06 + rng.uniform(-.01, .01), F + .07 + i * .112],
                      [1, rng.uniform(-.08, .08), rng.uniform(-.03, .03)], .40, .088 * rng.uniform(.85, 1.08), 1100 + i * 20 + j)


def fire_bed(b):
    """화덕 안 왼쪽 뒤에 몰아 둔 숯불. 오른쪽 앞은 빵을 굽는 자리다."""
    rng = np.random.default_rng(23)
    c = np.array([OVEN_X - .62, OVEN_Y - .20, MOUTH_Z])
    for i in range(64):
        r, a = .30 * rng.random() ** .6, rng.random() * 6.28
        s = rng.uniform(.035, .075)
        h = .075 * (1 - r / .32)
        b.rock("ember", c + [np.cos(a) * r * .8, np.sin(a) * r, s * .35 + h * rng.random()], [s, s * rng.uniform(.7, 1.2), s * .75], np.eye(3), 3, .16, .5, 1300 + i, group="oven", density=.5)
    for i, (dy, ang, tilt, z) in enumerate(((-.10, .25, .10, .10), (.08, -.35, -.08, .11), (.0, .9, .16, .16), (-.03, -.8, .22, .19))):
        i0 = len(b.parts)
        split_log(b, c + [0, dy, z], [np.cos(ang), np.sin(ang), tilt], .42, .062, 1400 + i)
        for p in b.parts[i0:]:
            p["mat"], p["group"] = "ember", "oven"


def table(b):
    x0, x1, y0, y1, top = -5.0, -3.0, 7.05, 7.93, F + .84
    rng = np.random.default_rng(14)
    kw = dict(tile=.8, chamfer=.010, wob=.0025, group="room")
    n = 4
    w = (y1 - y0) / n
    for i in range(n):
        y = y0 + w * (i + .5)
        b.beam(TIMBER, [x0 + rng.uniform(-.02, .02), y, top - .03], [x1 + rng.uniform(-.02, .02), y, top - .03], w - .004, .06, Z, seg=.12, seed=200 + i,
               color=(*(np.array([1.75, 1.42, 1.05]) * rng.uniform(.92, 1.08)), .35), **kw)
    for x in (x0 + .16, x1 - .16):
        for y in (y0 + .10, y1 - .10):
            b.beam(TIMBER, [x, y, F], [x, y, top - .06], .095, .095, [1, 0, 0], seed=int(-x * 40 + y), color=shade(1.35, .1, rng), **kw)
        b.beam(TIMBER, [x, y0 + .1, F + .24], [x, y1 - .1, F + .24], .06, .09, Z, seed=int(-x * 50), color=shade(1.3), **kw)
        b.beam(TIMBER, [x, y0 + .08, top - .11], [x, y1 - .08, top - .11], .05, .10, Z, seed=int(-x * 60), color=shade(1.3), **kw)
    b.beam(TIMBER, [x0 + .16, (y0 + y1) / 2, F + .24], [x1 - .16, (y0 + y1) / 2, F + .24], .07, .10, Z, seed=210, color=shade(1.3), **kw)
    for y in (y0 + .07, y1 - .07):
        b.beam(TIMBER, [x0 + .16, y, top - .11], [x1 - .16, y, top - .11], .04, .10, Z, seed=int(y * 50), color=shade(1.3), **kw)
    return top


def dough(b, c, r, h, seed, group="props"):
    a, t = np.meshgrid(np.linspace(0, 2 * np.pi, 25), np.linspace(.02, np.pi, 13))
    d = np.stack([np.cos(a) * np.sin(t), np.sin(a) * np.sin(t), -np.cos(t)], -1)
    k = 1 + .045 * noise(d[..., 0] * 1.8 + seed, d[..., 1] * 1.8 + d[..., 2], seed)
    P = d * [r, r * .97, h * .5] * k[..., None]
    P[..., 2] = np.maximum(P[..., 2], -h * .36) + h * .36   # 도마에 닿은 바닥은 눌려 평평하다
    P[:, -1] = P[:, 0]
    uv = np.stack([a / 6.28 * r * 6, t / 3.14 * r * 3], -1)
    b.grid("dough", np.asarray(c, float) + P, uv, np.stack([a / 6.28 * r * 4, t * r], -1), (1, 1, 1, .55), group=group)


def shelves(b):
    """오른쪽 벽의 빵 선반. 선반마다의 높이를 돌려준다."""
    rng = np.random.default_rng(9)
    x0, x1, d = -5.75, -3.15, .40
    kw = dict(tile=.8, chamfer=.008, wob=.002, group="room")
    zs = [F + .42, F + .86, F + 1.30, F + 1.72]
    for x in (x0, (x0 + x1) / 2, x1):
        for y in (YB - .12, YB - .12 - d + .05):
            b.beam(TIMBER, [x, y, F], [x, y, zs[-1] + .22], .07, .06, [1, 0, 0], seed=int(-x * 91 + y), color=shade(1.15, .1, rng), **kw)
    for i, z in enumerate(zs):
        for j in range(3):
            y = YB - .13 - .13 * j
            b.beam(PLANK, [x0 - .08, y, z - .014], [x1 + .08, y, z - .014], .124, .028, Z, seed=300 + i * 5 + j, color=(*(np.array([1.25, 1.12, .95]) * rng.uniform(.88, 1.1)), .75), **kw)
        b.beam(TIMBER, [x0 - .08, YB - .13 - d + .10, z + .02], [x1 + .08, YB - .13 - d + .10, z + .02], .018, .045, Z, seed=330 + i, color=shade(1.2), **kw)
    return x0, x1, zs


def shelf_board(b, p0, p1, depth, out, seed):
    """벽에 붙은 작은 선반과 받침."""
    p0, p1, out = np.asarray(p0, float), np.asarray(p1, float), np.asarray(out, float)
    b.beam(PLANK, p0 + out * depth / 2, p1 + out * depth / 2, depth, .032, Z, tile=.9, seed=seed, chamfer=.006, wob=.002, color=shade(1.1), group="room")
    for t in (.12, .88):
        q = p0 + (p1 - p0) * t
        b.beam(TIMBER, q + out * .02 - Z * .2, q + out * depth * .85 - Z * .02, .035, .04, Z, tile=.8, seed=seed + 1, chamfer=.006, color=shade(1.0), group="room")
        b.beam(TIMBER, q + out * .02 - Z * .24, q + out * .02, .04, .035, out, tile=.8, seed=seed + 2, chamfer=.006, color=shade(1.0), group="room")


def sack(b, k, pos, yaw, scale=1.0, tilt=(0, 0)):
    d = np.load(f"{os.environ.get('OUT_DIR', '/root/build/bakery')}/sack_{k}.npz")
    P, tie = d["grid"] * scale, int(d["tie"])
    r, c = P.shape[:2]
    P[..., 0] += P[..., 2] * tilt[0]
    P[..., 1] += P[..., 2] * tilt[1]
    R = np.array([[np.cos(yaw), np.sin(yaw), 0], [-np.sin(yaw), np.cos(yaw), 0], [0, 0, 1]])
    P = P @ R + pos
    s = np.linspace(0, 1, c) * 2 * np.pi * .215 * scale
    t = np.arange(r) * .0113 * scale
    uv = np.stack(np.broadcast_arrays(s[None] / .42, t[:, None] / .42), -1)
    ao = np.ones((r, c))
    col = np.stack([ao, ao, ao, np.full((r, c), .62)], -1)
    b.grid("sack", P, uv, np.stack(np.broadcast_arrays(s[None], t[:, None]), -1), col, group="props")
    ring = P[tie + 1]
    m = ring.mean(0)
    a = np.linspace(0, 2 * np.pi, 15)
    for dz in (-.006, .008):
        b.sweep("rope", m + np.stack([np.cos(a) * .045, np.sin(a) * .045, np.full(15, dz)], -1) * scale, .014, .014, Z, chamfer=.004, wob=.001, tile=.15, caps=False, color=shade(.9), group="props")


def utensils(b, top):
    """밀대, 국자, 화덕에 빵을 넣는 긴 삽, 걸이."""
    wood = shade((1.7, 1.35, 1.0))
    c, ax = np.array([-3.62, 7.33, top + .029]), unit([1, .35, 0])
    lathe(b, TIMBER, c - ax * .23, [(0, 0), (.012, .002), (.015, .03), (.011, .06), (.026, .065), (.028, .08), (.029, .23), (.028, .38), (.026, .395), (.011, .40), (.015, .43), (.012, .458), (0, .46)], ax, 16, .5, wood)
    # 긴 나무 삽: 화덕 옆면에 기대어 있다
    f, t = np.array([OVEN_X + .30, 8.24, F]), np.array([OVEN_X - .02, 8.26, F + 1.98])
    A = unit(t - f)
    b.beam(TIMBER, f, f + A * 1.60, .03, .03, [0, 1, 0], tile=.6, chamfer=.009, wob=.002, seed=401, color=wood, group="props")
    m = f + A * 1.55
    S, N = np.array([0, 1, 0]), np.cross(A, [0, 1, 0])
    n, k = 13, 9
    u, v = np.meshgrid(np.linspace(-1, 1, k), np.linspace(0, 1, n))
    width = .15 * np.clip(1 - np.clip(1 - v * 4.5, 0, 1) ** 2 * .85, 0, 1) * np.sqrt(np.clip(1 - np.clip((v - .80) / .2, 0, 1) ** 2 * .75, 0, 1))
    P = m + (v * .46)[..., None] * A + (u * width)[..., None] * S
    uv = np.stack([u * .25, v * .8], -1)
    for off, flip in ((.007, False), (-.007, True)):
        b.grid(TIMBER, P + N * off, uv, np.stack([u * .15, v * .46], -1), wood, flip=not flip, group="props")
    # 벽걸이: 왼쪽 벽 가로대의 못과 국자
    for i, x in enumerate((-3.75, -4.0, -4.25)):
        b.beam(IRON, [x, YA + .05, F + 1.62], [x, YA + .15, F + 1.64], .012, .012, Z, chamfer=.003, wob=0, group="props")
    b.beam(TIMBER, [-4.4, YA + .045, F + 1.62], [-3.6, YA + .045, F + 1.62], .03, .08, Z, tile=.8, chamfer=.006, seed=410, color=shade(1.0), group="props")
    for x, l, r in ((-3.75, .36, .045), (-4.0, .42, .036)):
        p = np.array([x, YA + .125, F + 1.615])
        b.beam(IRON, p, p - Z * l, .012, .006, [0, 1, 0], chamfer=.002, wob=.0005, group="props")
        lathe(b, IRON, p - Z * (l + r) + [0, .02, 0], [(0, -r * .7), (r * .55, -r * .55), (r * .9, -r * .15), (r, r * .2), (r * .92, r * .2), (r * .8, -r * .1), (r * .5, -r * .45), (0, -r * .6)], unit([0, .8, .6]), 16, .4)


def door_inside(b):
    """안쪽에서 보이는 문의 뒷면. 게임에서 바깥 면과 함께 돈다."""
    a, c, top = DOOR
    rng = np.random.default_rng(77)
    n = 6
    w = (c - a) / n
    x = X0 + .072
    i0 = len(b.parts)
    for i in range(n):
        b.beam(PLANK, [x, a + w * (i + .5), F + .03], [x, a + w * (i + .5), top - .012], w * .985, .022, [-1, 0, 0], .5, chamfer=.005, wob=.001, tile=1.0,
               color=shade(.95, .16, rng), seed=600 + i)
    kw = dict(chamfer=.008, wob=.0015, tile=.8, color=shade(.98))
    for z in (F + .32, top - .34):
        b.beam(PLANK, [x - .026, a + .05, z], [x - .026, c - .05, z], .035, .13, Z, .5, seed=int(z * 100), **kw)
    b.beam(PLANK, [x - .024, a + .10, F + .40], [x - .024, c - .12, top - .42], .032, .12, Z, .5, seed=622, **kw)
    ring = np.array([x - .05, a + (c - a) * .88, F + .98])
    t = np.linspace(0, 2 * np.pi, 17)
    b.sweep(IRON, ring + np.outer(np.cos(t), [0, 1, 0]) * .05 + np.outer(np.sin(t), Z) * .05, .012, .012, [1, 0, 0], chamfer=.004, wob=0, caps=False, tile=.5)
    b.rock(IRON, ring + [.018, 0, .055], [.045, .045, .045], np.eye(3), 3, .02, .5, 1)
    for p in b.parts[i0:]:
        p["group"] = "door"


def stain(b):
    """그을음, 바닥의 때, 자주 만지는 곳의 윤을 정점 색에 칠한다."""
    for p in b.parts:
        if p["group"] in ("props", "door"):
            continue
        v, c = p["v"], p["c"].copy()
        d = np.hypot(np.abs(v[:, 1] - OVEN_Y) * .9, np.clip(v[:, 2] - (MOUTH_Z + .45), 0, None) * .42 + np.clip(MOUTH_Z + .45 - v[:, 2], 0, None) * 1.8)
        near = np.exp(-(d / .34) ** 2) * (v[:, 0] > OVEN_X - .7) * (v[:, 0] < OVEN_X + .22) * (v[:, 2] > MOUTH_Z - .03)
        if p["mat"] in (BRICK, CLAY, PLASTER, TIMBER, ROCK):
            c[:, :3] *= (1 - .80 * near)[:, None]
        if p["group"] == "oven" and v[:, 2].mean() > MOUTH_Z - .05:
            c[:, :3] *= (1 - .55 * np.clip((v[:, 2] - MOUTH_Z - .1) / .3, 0, 1))[:, None]
        if p["mat"] == PLANK and v[:, 2].max() < F + .03:   # 문에서 화덕까지 밟고 다닌 길은 밝고, 구석은 어둡다
            path = np.exp(-((v[:, 1] - 9.45) / .75) ** 2)
            edge = np.minimum(np.minimum(v[:, 1] - YA, YB - v[:, 1]), np.minimum(v[:, 0] - X1, X0 - v[:, 0] + (abs(v[:, 1] - 9.47) < .6) * 1))
            c[:, :3] *= (.86 + .26 * path - .30 * np.exp(-np.clip(edge, 0, None) / .22))[:, None]
            dx, dy = np.clip(np.abs(v[:, 0] + 4.0) - 1.0, 0, None), np.clip(np.abs(v[:, 1] - 7.5) - .44, 0, None)
            c[:, 3] = np.clip(1 - .75 * np.exp(-(np.hypot(dx, dy) / .42) ** 1.4), 0, 1)   # 작업대 둘레의 밀가루
            c[:, 3] = np.minimum(c[:, 3], 1 - .6 * np.exp(-(np.hypot(v[:, 0] + 2.75, v[:, 1] - 11.45) / .5) ** 2))
        p["c"] = c


def build():
    b = Builder()
    shell(b)
    oven(b)
    firewood(b)
    fire_bed(b)
    info = dict(top=table(b), shelves=shelves(b))
    utensils(b, info["top"])
    door_inside(b)
    shelf_board(b, [-3.3, YA + .02, F + 1.42], [-2.5, YA + .02, F + 1.42], .24, [0, 1, 0], 420)
    sack(b, 0, [-2.52, 11.72, F], .3)
    sack(b, 2, [-2.60, 11.20, F], 2.0, tilt=(.03, .02))
    sack(b, 1, [-2.98, 11.58, F], 4.1)
    stain(b)
    return b, info
