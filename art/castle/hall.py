"""어린 왕의 성 안: 왕좌의 방과, 그 옆의 작은 서재. 짓고 굽는 방법은 아랫마을의 집(../lower)과 같다.

/root/bv/bin/python hall.py geometry | look <이름>:<눈>:<볼 곳>[:각도] ... | bake <sky|sun|lamp|fire> <크기> <샘플> | light <크기>
그림의 축은 x가 동쪽, y가 북쪽(왕좌 쪽), z가 위. 큰 문의 가운데 바닥이 원점이고 게임에서는 z = -y다.
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, p) for p in ("../lower", "../bakery", "../square", "../alley")]
sys.path.append(os.path.join(HERE, "../inn"))
import bpy   # noqa: E402
import build_lower as B   # noqa: E402
import layout   # noqa: E402
import rooms   # noqa: E402
from geo import Builder, fbm, unit   # noqa: E402
from layout import shade   # noqa: E402
from room import board, lathe   # noqa: E402
from build_square import placer   # noqa: E402

GAME = os.path.join(HERE, "../../game/castle")
OUT = B.ROOT + "/castle"
Z = np.array([0, 0, 1.])
L, HW, H, RIDGE = 26.0, 5.8, 7.6, 12.2      # 방의 길이, 반폭, 벽의 높이, 마룻대의 높이
BAY = L / 5
THICK = .72
WALL, ROCK, TIMBER, PLANK, IRON = "ashlar", "rock", "timber", "plank", "iron"
GILT = "gilt"      # 왕좌의 금칠
GOLD = (2.6, 1.85, .78, 1)
GILDED = (1., .97, .92, 1)
OAK = lambda v=1.0: shade((.80 * v, .70 * v, .60 * v))
BLUE, RED = (.17, .26, .60), (.62, .13, .10)
VELVET, WINE = (.060, .095, .30), (.27, .035, .030)      # 왕좌와 공작의 의자에 씌운 천
STEP = (20.3, 20.75, 21.2)                   # 단의 앞 모서리
DAIS = .54
STUDY = (6.52, 11.4, 16.4, 22.0, 3.15)       # 서재: 서, 동, 남, 북, 천장
DOOR = (18.2, 1.10, 2.25)                    # 서재로 가는 문: 남쪽 끝, 폭, 높이
HEARTH = 13.0
KW = dict(group="room")


# ---------------------------------------------------------------- 뾰족한 창
def outline(w, s, n=9):
    """뾰족한 아치의 둘레. 왼쪽 아래에서 시작해 꼭대기를 지나 오른쪽 아래까지. s는 곧은 부분의 높이."""
    a = np.linspace(0, np.pi / 3, n)
    left = np.c_[w / 2 - w * np.cos(a), s + w * np.sin(a)]
    return np.concatenate([[(-w / 2, 0)], [(-w / 2, s * k) for k in (.33, .66)], left, np.c_[-left[::-1][1:, 0], left[::-1][1:, 1]], [(w / 2, s * k) for k in (.66, .33)], [(w / 2, 0)]])


def righted(rock):
    """돌덩이의 세 축이 왼손잡이면 안팎이 뒤집힌다. 가운데 축을 돌려 바로잡는다."""
    def make(mat, center, size, axes=np.eye(3), *a, **k):
        axes = np.array([np.asarray(q, float) for q in axes])
        axes[1] *= np.sign(np.linalg.det(axes)) or 1
        return rock(mat, center, size, axes, *a, **k)
    return make


def in_arch(w, s):
    return lambda u, v: ((v < s) & (np.abs(u) < w / 2)) | ((v >= s) & (np.hypot(u - w / 2, v - s) < w) & (np.hypot(u + w / 2, v - s) < w))


def pointed(b, o, U, w, s, seed, deep=THICK, glass=True, flare=.16):
    """벽에 난 뾰족한 구멍. o는 벽면의 가운데 아래, U는 벽을 마주 보고 오른쪽. 돌테와 비스듬한 옆면, 창살과 유리."""
    o, U = np.asarray(o, float), unit(U)
    N = np.cross(U, Z)
    rng = np.random.default_rng(seed)
    big, small = outline(w, s), outline(w - 2 * flare, s - flare * .3)
    small[:, 1] += .10 if glass else 0
    at = lambda q, d: o + q[:, :1] * U + q[:, 1:] * Z - N * d
    rows = np.stack([at(big + (small - big) * k, deep * k) for k in np.linspace(0, 1, 6)])
    run = np.r_[0, np.cumsum(np.linalg.norm(np.diff(big, axis=0), axis=1))]
    S, D = np.meshgrid(run, np.linspace(0, deep, 6))
    b.grid(WALL, rows, np.stack([S / 2.2, D / 2.2], -1), np.stack([S, D], -1), shade((1.12, 1.08, 1.0)), flip=True, **KW)
    if glass:                                    # 창턱
        q = np.stack([at(np.array([(-w / 2, 0), (w / 2, 0)]), 0), at(small[[0, -1]], deep)])
        b.grid(ROCK, q, np.array([[(0, 0), (w, 0)], [(0, deep), (w, deep)]]) / 1.6, np.array([[(0, 0), (w, 0)], [(0, deep), (w, deep)]]), shade((1.05, 1.0, .94)), **KW)
        b.rock(ROCK, o + N * .06 - Z * .07, [w + .36, .30, .15], [U, -N, Z], 6, .02, 1.8, seed, shade((1.1, 1.06, 1.0)), "room")
    # 돌테: 쐐기돌과 옆기둥
    n = 7
    for e in (-1, 1):
        for i in range(n):
            t = np.pi / 3 * (i + .5) / n
            rad = e * np.cos(t) * U + np.sin(t) * Z
            c = o + U * (w / 2 * -e) + Z * s
            tan = np.cross(rad, N)
            k = .30 + .05 * (i % 2)
            b.rock(ROCK, c + rad * (w + k / 2 - .02) + N * .02, [w * np.pi / 3 / n * 1.16, .16, k], [tan, N, rad], 5, .025, 1.7, seed + i * 3 + 40 * (e > 0), shade((1.12, 1.08, 1.02), .10, rng), "room")
        m = max(3, int(s / .46))
        for i in range(m):
            k = .26 + .13 * (i % 2)
            b.rock(ROCK, o + U * e * (w / 2 + k / 2 - .02) + Z * s * (i + .5) / m + N * .02, [k, .16, s / m * .985], [U, N, Z], 5, .025, 1.7, seed + 90 + i + 20 * e, shade((1.12, 1.08, 1.02), .10, rng), "room")
    top = o + Z * (s + w * np.sin(np.pi / 3) + .17) + N * .05
    b.rock(ROCK, top, [.30, .24, .50], [U, N, Z], 6, .03, 1.7, seed + 7, shade((1.18, 1.12, 1.05)), "room")
    if not glass:
        return
    g = small.copy()
    ww, ss = w - 2 * flare, s - flare * .3 + .10
    m = len(g) // 2                              # 왼쪽 둘레와 오른쪽 둘레를 가로로 잇는다
    left, right = g[:m + 1], g[::-1][:m + 1]
    right[:, 1] = left[:, 1]
    k = np.linspace(0, 1, 3)[None, :, None]
    q = (left[:, None] * (1 - k) + right[:, None] * k)[:-1]
    q = np.concatenate([q, left[-1:, None] * [[[1, 1]]] + np.array([[[-.004, 0], [0, 0], [.004, 0]]])])
    b.grid("glass", (o + q[..., :1] * U + q[..., 1:] * Z - N * (deep - .02)), q, q * .3, group="glass" if abs(U[1]) > .5 else "glassn")
    q = o - N * (deep - .05)
    st = dict(tile=1.2, chamfer=.02, wob=.002, color=shade((1.05, 1.0, .95)), **KW)
    b.beam(ROCK, q + Z * .10, q + Z * ss, .085, .12, N, seed=seed, **st)
    for e in (-1, 1):                             # 위에서 갈라지는 돌살
        a = np.linspace(0, np.pi / 3, 9)
        b.sweep(ROCK, q + np.outer(e * (ww / 2 - ww / 2 * np.cos(a)), U) + np.outer(ss + ww * .5 * np.sin(a) * 1.25, Z), .07, .10, N, seed=seed + 3, **st)
    for z in np.arange(.75, ss, .62):              # 유리를 붙드는 쇠막대
        b.beam(IRON, q - U * ww / 2 + Z * z, q + U * ww / 2 + Z * z, .020, .020, Z, tile=.5, chamfer=.004, wob=0, **KW)
    b.lights.append(dict(at=(o + Z * (ss * .62 + .1) - N * (deep - .10)).tolist(), way=N.tolist(), w=float(ww), h=float(ss + ww * .5), small=bool(ss < 3)))


# ---------------------------------------------------------------- 벽과 바닥
def slabs(b, x0, x1, y0, y1, z, seed, size=.92, tone=(1, 1, 1), inlay=True):
    rng = np.random.default_rng(seed)
    nx, ny = max(1, round((x1 - x0) / size)), max(1, round((y1 - y0) / size))
    a, c = (x1 - x0) / nx, (y1 - y0) / ny
    for i in range(nx):
        for j in range(ny):
            k = (1.0, .985, .96) if (i + j) % 2 or not inlay else (.60, .62, .66)
            col = shade(np.array(k) * tone, .10, rng)
            t = np.array([0, .012, .3, .7, .988, 1.])
            u, v = np.meshgrid(t * a, t * c)
            edge = np.maximum(np.abs(u / a - .5), np.abs(v / c - .5)) > .495
            P = np.stack([x0 + i * a + u, y0 + j * c + v, z - .010 * edge + rng.uniform(-.002, .002) + .003 * fbm(u * 2 + i * 3, v * 2 + j * 5, seed)], -1)
            b.grid(ROCK, P, np.stack([u, v], -1) / 1.5 + rng.random(2), np.stack([u, v], -1), col, **KW)


def walls(b):
    st = dict(res=.15, disp=.035, height="rock_wall_08", group="room", color=shade((1.0, .97, .92)))
    s = lambda y: (y / BAY - .5)
    warp = lambda u, v: .012 * fbm(u * .5, v * .5, 3)
    west = [(BAY * (i + .5), 1.95, 1.62, 3.0) for i in range(5)]
    east = [(BAY * .5, 1.95, 1.62, 3.0), (BAY * 1.5, 1.95, 1.62, 3.0), (BAY * 3.5, 4.15, 1.45, 1.35), (BAY * 4.5, 4.15, 1.45, 1.35)]
    for side, rows in ((-1, west), (1, east)):
        U = np.array([0, -side, 0.])
        o = np.array([side * HW, 0. if side < 0 else L, 0])
        y = (lambda u: u) if side < 0 else (lambda u: L - u)

        def keep(u, v, rows=rows, y=y, side=side):
            k = np.ones(u.shape, bool)
            for c, sill, w, sp in rows:
                k &= ~in_arch(w, sp)(y(u) - c, v - sill) | (v < sill)
            if side > 0:
                k &= ~((np.abs(y(u) - DOOR[0] - DOOR[1] / 2) < DOOR[1] / 2) & (v < DOOR[2]))
                k &= ~((np.abs(y(u) - HEARTH) < 1.18) & (v < 1.72))
            return k
        b.panel(WALL, o, U, Z, L, H + .1, 2.6, keep=keep, bulge=warp, **st)
        for i, (c, sill, w, sp) in enumerate(rows):
            pointed(b, [side * HW, c, sill], U, w, sp, 300 + i * 11 + 100 * (side > 0))
    # 양 끝 벽. 위는 지붕을 따라 세모나다
    gable = lambda u, v: v < H + (RIDGE - H) * (1 - np.abs(u - HW) / HW) + .1
    door = in_arch(2.5, 2.2)
    b.panel(WALL, [HW, 0, 0], [-1, 0, 0], Z, 2 * HW, RIDGE + .1, 2.6, keep=lambda u, v: gable(u, v) & ~door(u - HW, v), bulge=warp, **st)
    pointed(b, [0, 0, 0], [-1, 0, 0], 2.5, 2.2, 700, deep=.55, glass=False, flare=.02)
    big = in_arch(3.3, 3.6)
    b.panel(WALL, [-HW, L, 0], [1, 0, 0], Z, 2 * HW, RIDGE + .1, 2.6, keep=lambda u, v: gable(u, v) & (~big(u - HW, v - 4.2) | (v < 4.2)), bulge=warp, **st)
    pointed(b, [0, L, 4.2], [1, 0, 0], 3.3, 3.6, 720, deep=.7, flare=.18)
    # 허리와 처마를 두르는 돌띠
    for z, d in ((1.42, .12), (H - .02, .20)):
        for sx in (-1, 1):
            for i in range(20):
                y = L / 20 * (i + .5)
                if sx > 0 and z < 2 and (DOOR[0] - .5 < y < DOOR[0] + DOOR[1] + .5 or abs(y - HEARTH) < 1.9):
                    continue
                b.rock(ROCK, [sx * (HW - d / 2 + .04), y, z], [d, L / 20 * .995, .15], np.eye(3), 4, .015, 1.7, int(500 + i + z * 40 + sx * 9), shade((1.12, 1.07, 1.0), .06, np.random.default_rng(i)), "room")
        for y, e in ((0, 1), (L, -1)):
            for i in range(9):
                x = -HW + 2 * HW / 9 * (i + .5)
                if abs(x) < 1.75 and (y == 0 and z < 5):
                    continue
                if y == L and z > 5 and abs(x) < 2.2:
                    continue
                b.rock(ROCK, [x, y + e * (d / 2 - .04), z], [2 * HW / 9 * .995, d, .15], np.eye(3), 4, .015, 1.7, int(540 + i + z * 40 + y), shade((1.12, 1.07, 1.0), .06, np.random.default_rng(i + 40)), "room")
    # 벽에 붙은 기둥. 지붕틀을 받친다
    for i in range(0, 6):
        for sx in (-1, 1):
            y = np.clip(BAY * i, .30, L - .30)
            lathe(b, ROCK, [sx * (HW - .02), y, 0], [(.40, 0), (.40, .20), (.36, .24), (.34, .34), (.30, .40), (.235, .46), (.23, 2.6), (.23, 4.85), (.26, 4.90), (.24, 4.97), (.27, 5.06), (.40, 5.30), (.44, 5.33), (.44, 5.45), (.001, 5.45)], n=14, tile=1.6, color=shade((1.15, 1.10, 1.03)), group="room")


def roof(b):
    rng = np.random.default_rng(8)
    st = lambda **k: {**dict(tile=1.0, wob=.006, chamfer=.03, group="room", color=OAK()), **k}
    zr = lambda x: H + (RIDGE - H) * (1 - abs(x) / HW)
    for i in range(0, 6):
        y = np.clip(BAY * i, .28, L - .28)
        for sx in (-1, 1):
            b.beam(TIMBER, [sx * (HW + .02), y, H - .05], [0, y, RIDGE - .18], .28, .34, [0, 1, 0], seed=i, **st())
            b.beam(TIMBER, [sx * HW, y, H - .12], [sx * 3.35, y, H - .12], .30, .32, Z, seed=i + 9, **st())            # 외팔보
            b.beam(TIMBER, [sx * 3.55, y, H], [sx * 3.55, y, zr(3.55) - .1], .24, .24, [0, 1, 0], seed=i + 19, **st())
            a = np.linspace(0, np.pi / 2, 12)
            b.sweep(TIMBER, np.stack([sx * (HW - .20 - 1.95 * (1 - np.cos(a))), np.full(12, y), 5.42 + 1.90 * np.sin(a)], -1), .22, .24, [0, 1, 0], seed=i + 29, **st())
            b.sweep(TIMBER, np.stack([sx * (3.45 - 3.1 * (1 - np.cos(a * .97))), np.full(12, y), H + .15 + 2.62 * np.sin(a * .97)], -1), .22, .26, [0, 1, 0], seed=i + 39, **st())
            lathe(b, IRON, [sx * 3.42, y, H - .60], [(.001, 0), (.05, .02), (.09, .10), (.06, .17), (.10, .22), (.13, .30), (.001, .34)], n=10, tile=.4, color=GOLD, group="room")
        b.beam(TIMBER, [-2.35, y, H + 2.80], [2.35, y, H + 2.80], .26, .30, Z, seed=i + 49, **st())
        b.beam(TIMBER, [0, y, H + 2.9], [0, y, RIDGE - .2], .22, .22, [0, 1, 0], seed=i + 59, **st())
    b.beam(TIMBER, [0, -.1, RIDGE + .13], [0, L + .1, RIDGE + .13], .42, .16, Z, seg=1.2, seed=77, **st(color=OAK(.9)))      # 용마루
    slope = np.hypot(HW, RIDGE - H)
    for sx in (-1, 1):
        d = unit([-sx * HW, 0, RIDGE - H])
        n = np.cross(d, [0, 1, 0]) * sx * -1
        for t in (.30, .62, .96):                 # 도리
            p = np.array([sx * HW, 0, H]) + d * slope * t
            b.beam(TIMBER, p - [0, .1, 0], p + [0, L + .1, 0], .22, .22, n, seg=1.2, seed=int(t * 90), **st(color=OAK(.95)))
        for j in range(31):                       # 서까래
            y = .4 + (L - .8) / 30 * j
            p = np.array([sx * HW, y, H + .14])
            b.beam(TIMBER, p, p + d * slope, .10, .13, [0, 1, 0], seg=1.5, seed=j, **st(color=OAK(.9), chamfer=.012))
        m = 24
        for k in range(m):                        # 널판
            p = np.array([sx * (HW + .1), L if sx > 0 else 0, H + .24]) + d * slope / m * k
            U = np.array([0, -1. if sx > 0 else 1., 0])
            b.panel(PLANK, p, U, d, L, slope / m * .985, 1.2, 1.1, uvoff=rng.random(2), color=shade((.62, .52, .44), .16, rng), group="room")
        p = np.array([sx * (HW + .14), 0 if sx > 0 else L, H + .28])
        b.panel("dark", p, [0, 1. if sx > 0 else -1., 0], d, L, slope + .1, 1, 3, group="room")


# ---------------------------------------------------------------- 가구
def cushion(b, c, w, d, t, col, seed):
    u, v = np.meshgrid(np.linspace(-1, 1, 11), np.linspace(-1, 1, 11))
    top = t * np.clip((1 - u ** 4) * (1 - v ** 4), 0, 1) ** .45
    x, y = u * w / 2 * (1 - .04 * v ** 2), v * d / 2 * (1 - .04 * u ** 2)
    P = np.stack([c[0] + x, c[1] + y, c[2] + top + .004 * fbm(u * 3, v * 3, seed)], -1)
    b.grid("wool", P, np.stack([x, y], -1) / .7, np.stack([x, y], -1), (*col, 1), **KW)


def throne(b, x, y, z, s=1.0, cloth=VELVET, face=-1, gold=True, tall=2.75, seat=.44, w=1.02, arm=.36):
    """등이 높은 의자. face -1이면 남쪽(-y)을 본다."""
    i0 = len(b.parts)
    st = lambda **k: {**dict(tile=.9, wob=.002, chamfer=.012, group="room", color=shade((1.0, .80, .60))), **k}
    d, arm = .72, seat + arm
    for sx in (-1, 1):
        b.beam(TIMBER, [sx * w / 2, d / 2, 0], [sx * w / 2, d / 2, tall - .45], .11, .11, [0, 1, 0], seed=3, **st())
        b.beam(TIMBER, [sx * w / 2, -d / 2, 0], [sx * w / 2, -d / 2, arm - .02], .11, .11, [0, 1, 0], seed=4, **st())
        b.beam(TIMBER, [sx * w / 2, -d / 2 - .07, arm], [sx * w / 2, d / 2, arm], .13, .075, Z, seed=5, **st())
        b.panel(PLANK, [sx * w / 2 + .03, -d / 2, .1] if sx > 0 else [sx * w / 2 - .03, d / 2, .1], [0, sx, 0], Z, d, arm - .12, 1., .3, color=shade((1.1, .85, .62)), **KW)
        b.panel(PLANK, [sx * w / 2 - .03, d / 2, .1] if sx > 0 else [sx * w / 2 + .03, -d / 2, .1], [0, -sx, 0], Z, d, arm - .12, 1., .3, color=shade((1.1, .85, .62)), **KW)
        for q, h in (((sx * w / 2, d / 2), tall - .45), ((sx * w / 2, -d / 2 - .02), arm + .04)):
            lathe(b, GILT if gold else TIMBER, [*q, h], [(.042, 0), (.046, .012), (.024, .026), (.021, .036), (.036, .052), (.046, .074), (.042, .096), (.022, .116), (.010, .124), (.013, .134), (.001, .146)], n=18, tile=.4, color=GILDED if gold else shade(1.), group="room")
    b.beam(PLANK, [0, -d / 2, seat - .04], [0, d / 2, seat - .04], w, .07, Z, seed=6, **st())
    b.panel(PLANK, [-w / 2, -d / 2 - .02, .06], [1, 0, 0], Z, w, seat - .08, 1., .3, color=shade((1.1, .85, .62)), **KW)
    b.beam(TIMBER, [-w / 2, -d / 2 - .02, .08], [w / 2, -d / 2 - .02, .08], .10, .14, Z, seed=7, **st())
    # 등판: 뾰족한 아치
    arch = in_arch(w, tall - 1.45)
    for f in (-1, 1):
        o, U = ([-w / 2, d / 2 - .035, seat - .1], [1, 0, 0]) if f < 0 else ([w / 2, d / 2 + .035, 0], [-1, 0, 0])
        b.panel(PLANK, o, U, Z, w, tall + .1, 1.0, .04, keep=(lambda u, v: arch(u - w / 2, v + seat - .1 - .55)) if f < 0 else (lambda u, v: arch(u - w / 2, v - .55) | (v < .56)), color=shade((1.0, .78, .57)), **KW)
    q = outline(w, tall - 1.45)
    q[:, 1] += .55
    line = np.c_[q[:, 0], np.full(len(q), d / 2 - .02), q[:, 1]]
    b.sweep(TIMBER, line[2:-2], .09, .12, [0, 1, 0], seed=8, **st())
    if gold:
        line = np.c_[q[:, 0] * .86, np.full(len(q), d / 2 - .055), .55 + (q[:, 1] - .55) * .94]
        b.sweep(GILT, line[2:-2], .030, .030, [0, 1, 0], tile=.4, chamfer=.010, wob=0, color=GILDED, **KW)
        lathe(b, GILT, [0, d / 2, q[:, 1].max() + .02], [(.05, 0), (.08, .03), (.04, .07), (.10, .15), (.07, .22), (.015, .31), (.001, .34)], n=14, tile=.4, color=GILDED, group="room")
        for k in range(3):                        # 등판에 새긴 이삭
            for e in (-1, 1):
                for j in range(6):
                    p = np.array([(k - 1) * .13 * (1 + j * .22) + e * .02, d / 2 - .05, 1.62 + j * .085 - abs(k - 1) * .08])
                    lathe(b, GILT, p, [(.001, 0), (.013, .014), (.019, .036), (.015, .060), (.001, .092)], [np.sin(.42 * e), -.12, np.cos(.42 * e)], 8, .3, GILDED, "room")
            foot = np.array([(k - 1) * .10, d / 2 - .045, 1.46 - abs(k - 1) * .05])       # 이삭의 줄기
            b.beam(GILT, foot, [(k - 1) * .13 * 2.1, d / 2 - .045, 1.62 + 5 * .085 - abs(k - 1) * .08 + .10], .010, .010, [0, 1, 0], tile=.3, chamfer=.003, wob=0, color=GILDED, **KW)
            lathe(b, GILT, [(k - 1) * .13 * 2.1, d / 2 - .05, 1.62 + 5 * .085 - abs(k - 1) * .08 + .06], [(.001, 0), (.014, .02), (.018, .045), (.001, .10)], n=8, tile=.3, color=GILDED, group="room")
    cushion(b, [0, -.02, seat], w - .14, d - .08, .10, cloth, 4)
    # 등받이: 마름모로 누벼 단추를 박은 천에 금테를 둘렀다
    u, v = np.meshgrid(np.linspace(-1, 1, 41), np.linspace(0, 1, 57))
    half, high = w / 2 - .13, .98
    X = u * half
    top = .82 + .18 * np.sqrt(np.clip(1 - u ** 2, 0, 1)) ** .8                      # 위는 둥글다
    Y = v * high * top
    puff = np.abs(np.sin(np.pi * (X / .17 + Y / .20))) * np.abs(np.sin(np.pi * (X / .17 - Y / .20)))
    rim = np.clip(np.minimum((1 - np.abs(u)) * half, np.minimum(Y, high * top - Y)) / .035, 0, 1) ** .5
    P = np.stack([X, d / 2 - .04 - rim * (.030 + .034 * puff ** .5), seat + .10 + Y], -1)
    b.grid("wool", P, np.stack([X, Y], -1) / .7, np.stack([X, Y], -1), (*cloth, 1), **KW)
    if gold:
        e = np.linspace(-1, 1, 25)
        line = np.concatenate([[[-half, 0], [-half, .4]], np.c_[e * half, high * (.82 + .18 * np.sqrt(np.clip(1 - e ** 2, 0, 1)) ** .8)], [[half, .4], [half, 0]]])
        b.sweep(GILT, np.c_[line[:, 0], np.full(len(line), d / 2 - .052), seat + .10 + line[:, 1]], .026, .022, [0, 1, 0], tile=.4, chamfer=.008, wob=0, color=GILDED, **KW)
        for i in range(-3, 4):
            for j in range(0, 11):
                x_, y_ = i * .085, j * .10
                if (i + j) % 2 == 0 and abs(x_) < half - .04 and .05 < y_ < high * (.82 + .18 * np.sqrt(max(0, 1 - (x_ / half) ** 2)) ** .8) - .05:
                    lathe(b, GILT, [x_, d / 2 - .068, seat + .10 + y_], [(.012, 0), (.010, .006), (.001, .009)], [0, -1, 0], 7, .3, GILDED, "room")
    for sx in (-1, 1):                              # 팔걸이에 댄 천
        cushion(b, [sx * w / 2, -.05, arm + .035], .105, d - .16, .030, cloth, 9)
    for p in b.parts[i0:]:
        c, sn = np.cos(face), np.sin(face)
        p["v"] = p["v"] * s @ np.array([[c, -sn, 0], [sn, c, 0], [0, 0, 1]]).T + [x, y, z]


def candle(b, p, r=.018, l=.16):
    p = np.asarray(p, float)
    lathe(b, "wax", p, [(r * 1.3, 0), (r * 1.02, .02), (r, l * .93), (r * .85, l), (.001, l - .004)], n=9, tile=.6, color=(.98, .90, .70, 1), group="room")
    b.beam(IRON, p + Z * (l - .004), p + Z * (l + .014), .004, .004, [1, 0, 0], tile=.3, chamfer=.0005, wob=0, **KW)
    b.candles.append((p + Z * (l + .014)).tolist())


def chandelier(b, x, y, z, r=1.15, n=12):
    a = np.linspace(0, 2 * np.pi, 33)
    ring = lambda q, h: np.c_[x + q * np.cos(a), y + q * np.sin(a), np.full(33, h)]
    b.sweep(IRON, ring(r, z), .030, .13, Z, tile=.6, chamfer=.006, wob=0, caps=False, **KW)
    b.sweep(IRON, ring(r * .52, z + .26), .024, .09, Z, tile=.6, chamfer=.006, wob=0, caps=False, **KW)
    for i in range(6):
        t = i * np.pi / 3
        c, s = np.cos(t), np.sin(t)
        b.beam(IRON, [x, y, z + .05], [x + r * c, y + r * s, z], .022, .03, Z, tile=.5, chamfer=.004, wob=0, **KW)
        b.beam(IRON, [x + r * c, y + r * s, z + .05], [x, y, z + 1.55], .014, .014, [s, -c, 0], tile=.5, chamfer=.003, wob=0, **KW)
    top = RIDGE - .5
    for i in range(int((top - z - 1.5) / .13)):   # 사슬
        h = z + 1.55 + .13 * i
        d = [1, 0, 0] if i % 2 else [0, 1, 0]
        t = np.linspace(0, 2 * np.pi, 9)
        b.sweep(IRON, np.array([x, y, h + .065]) + np.outer(np.cos(t) * .034, d) + np.outer(np.sin(t) * .085, Z), .014, .014, np.cross(d, Z), tile=.4, chamfer=.003, wob=0, caps=False, **KW)
    for k, (q, h, m) in enumerate(((r, z + .065, n), (r * .52, z + .30, 6))):
        for i in range(m):
            t = (i + .5) * 2 * np.pi / m
            p = np.array([x + q * np.cos(t), y + q * np.sin(t), h])
            lathe(b, IRON, p, [(.012, -.02), (.045, .0), (.055, .018), (.050, .018), (.02, .006), (.001, .006)], n=10, tile=.3, color=(1.5, 1.2, .8, 1), group="room")
            candle(b, p + Z * .008, .020, .15 + .05 * ((i * 7) % 3) / 2)


def stand(b, x, y, z, h=1.62):
    """바닥에 세운 촛대. 가지가 셋."""
    p = np.array([x, y, z])
    lathe(b, IRON, p, [(.22, 0), (.22, .02), (.10, .06), (.035, .13), (.028, h * .45), (.05, h * .47), (.028, h * .5), (.024, h - .12), (.05, h - .08), (.02, h - .02), (.001, h)], n=14, tile=.5, color=GOLD, group="room")
    for i in range(5):
        t = i * 2 * np.pi / 5
        a = np.linspace(0, np.pi / 2, 8)
        d = np.array([np.cos(t), np.sin(t), 0])
        b.sweep(IRON, p + Z * (h - .28) + np.outer(np.sin(a) * .23, d) + np.outer((1 - np.cos(a)) * .24, Z), .017, .017, np.cross(d, Z), tile=.4, chamfer=.004, wob=0, color=GOLD, **KW)
        q = p + d * .23 + Z * (h - .04)
        lathe(b, IRON, q, [(.012, -.01), (.042, .012), (.036, .014), (.001, .006)], n=9, tile=.3, color=GOLD, group="room")
        candle(b, q + Z * .008, .017, .17)
    candle(b, p + Z * (h - .005), .019, .22)


def table(b, x, y, w, l, h=.80, seed=0, z=0.):
    beam, Q = b.beam, np.array([0, 0, z]); b = type("", (), dict(beam=lambda m, p, q, *a, **k: beam(m, np.asarray(p, float) + Q, np.asarray(q, float) + Q, *a, **k)))
    rng = np.random.default_rng(seed)
    n = 5
    for i in range(n):
        q = x - w / 2 + w / n * (i + .5)
        b.beam(PLANK, [q, y - l / 2, h - .035], [q, y + l / 2, h - .035], w / n - .004, .07, Z, seed=seed + i, tile=1.0, wob=.0015, chamfer=.008, color=shade((1.05, .84, .62), .12, rng), **KW)
    st = dict(tile=.9, wob=.003, chamfer=.018, color=shade((.95, .74, .54)), **KW)
    for e in (-1, 0, 1):
        q = y + e * (l / 2 - .45)
        for s in (-1, 1):
            b.beam(TIMBER, [x + s * w * .34, q, .08], [x + s * w * .30, q, h - .15], .14, .16, [0, 1, 0], seed=seed + 9, **st)
        b.beam(TIMBER, [x - w * .44, q, .05], [x + w * .44, q, .05], .16, .10, Z, seed=seed + 10, **st)
        b.beam(TIMBER, [x - w * .42, q, h - .12], [x + w * .42, q, h - .12], .14, .10, Z, seed=seed + 11, **st)
    b.beam(TIMBER, [x, y - l / 2 + .4, .30], [x, y + l / 2 - .4, .30], .10, .13, Z, seed=seed + 12, **st)


def bench(b, x, y, l, seed):
    st = dict(tile=.9, wob=.002, chamfer=.012, color=shade((1.0, .78, .56)), **KW)
    b.beam(PLANK, [x, y - l / 2, .44], [x, y + l / 2, .44], .34, .06, Z, seed=seed, **st)
    for e in (-1, 1):
        b.beam(PLANK, [x - .13, y + e * (l / 2 - .3), 0], [x - .10, y + e * (l / 2 - .3), .42], .30, .05, [0, 1, 0], seed=seed + 1, **st)
        b.beam(PLANK, [x + .13, y + e * (l / 2 - .3), 0], [x + .10, y + e * (l / 2 - .3), .42], .30, .05, [0, 1, 0], seed=seed + 2, **st)


def paper(b, x, y, z, a, w=.21, l=.30, seed=0, curl=.012):
    u, v = np.meshgrid(np.linspace(-.5, .5, 6), np.linspace(-.5, .5, 7))
    c, s = np.cos(a), np.sin(a)
    P = np.stack([x + u * w * c - v * l * s, y + u * w * s + v * l * c, z + .003 + curl * (2 * np.abs(v)) ** 4 + .002 * fbm(u * 3, v * 3, seed)], -1)
    b.grid("linen", P, np.stack([u * w, v * l], -1) / .5, np.stack([u * w, v * l], -1), (1.12, 1.02, .82, 1), **KW)


def book(b, x, y, z, a, size=(.26, .19, .045), tone=(.20, .085, .06)):
    c, s = np.cos(a), np.sin(a)
    u, p = np.array([c, s, 0]) * size[0] / 2, np.array([x, y, z])
    b.beam("sack", p - u * .96 + Z * size[2] / 2, p + u * .96 + Z * size[2] / 2, size[1] * .94, size[2] * .74, Z, tile=.3, chamfer=.002, wob=0, color=shade((1.5, 1.4, 1.2)), **KW)
    for k in (0, 1):
        b.beam("sack", p - u + Z * (size[2] * k), p + u + Z * (size[2] * k), size[1], .007, Z, tile=.4, chamfer=.002, wob=0, color=(*tone, 1), **KW)


def cup(b, x, y, z, s=1.0, col=GOLD):
    lathe(b, IRON, [x, y, z], [(.001, 0), (.036 * s, 0), (.034 * s, .008), (.010 * s, .025), (.010 * s, .07 * s), (.034 * s, .085 * s), (.044 * s, .15 * s), (.041 * s, .15 * s), (.030 * s, .095 * s), (.001, .09 * s)], n=16, tile=.3, color=col, group="room")


def runner(b, x, y0, y1, w, z, col, line, seed, steps=None):
    """길게 깐 융단. steps가 있으면 단을 타고 올라간다."""
    v = np.linspace(y0, y1, int((y1 - y0) / .16) + 1)
    h = np.zeros(len(v))
    if steps:
        k = []
        for y in v:
            k.append(sum(DAIS / 3 for e in STEP if y > e - .02))
        h = np.array(k)
        # 단 모서리에 점을 더한다
        more = [(e - .035, i * DAIS / 3) for i, e in enumerate(STEP)] + [(e - .034, (i + 1) * DAIS / 3) for i, e in enumerate(STEP)]
        v, h = np.r_[v, [m[0] for m in more]], np.r_[h, [m[1] for m in more]]
        o = np.lexsort((h, v))
        v, h = v[o], h[o]
    u = np.linspace(-.5, .5, 21)
    run = np.r_[0, np.cumsum(np.hypot(np.diff(v), np.diff(h)))]
    U, V = np.meshgrid(u, run)
    P = np.stack([x + U * w + .010 * fbm(V * .9, U, seed), np.broadcast_to(v[:, None], U.shape), z + h[:, None] + .014 + .004 * fbm(U * 5, V * 2.2, seed) - .011 * (np.abs(U) > .49)], -1)
    c = np.ones((*U.shape, 4))
    e = np.abs(U)
    c[..., :3] = np.where((((e > .40) & (e < .44)))[..., None], line, col)
    b.grid("rug", P, np.stack([U * w, V], -1) / .8, np.stack([U * w, V], -1), c, **KW)


def fireplace(b):
    x = HW
    st = dict(res=.07, disp=.03, height="rock_wall_08", group="room")
    half, top, out = 1.18, 1.72, .62
    soot = (.20, .185, .175, 1)
    b.panel(WALL, [x + .55, HEARTH + half, 0], [0, -1, 0], Z, 2 * half, top + .4, 2.6, color=soot, **st)
    for e in (-1, 1):
        o, U = ([x + .55, HEARTH - half, 0], [-1, 0, 0]) if e < 0 else ([x - .04, HEARTH + half, 0], [1, 0, 0])
        # 안쪽을 보게: 남쪽 벽은 +y, 북쪽 벽은 -y
        b.panel(WALL, o, U, Z, .6, top + .4, 2.6, color=soot, **st)
    b.panel("dark", [x - .4, HEARTH - half, top + .3], [0, 1, 0], [1, 0, 0], 2 * half, 1.0, 1, 1, **KW)
    b.panel(ROCK, [x - out - .35, HEARTH - half - .35, .045], [1, 0, 0], [0, 1, 0], out + .95, 2 * half + .7, 1.6, .2, color=shade((.62, .60, .58)), **KW)
    b.beam(ROCK, [x - out - .33, HEARTH - half - .37, .02], [x - out - .33, HEARTH + half + .37, .02], .10, .07, Z, tile=1.4, chamfer=.015, wob=.002, color=shade(1.), **KW)
    for e in (-1, 1):                             # 옆기둥
        for i in range(4):
            b.rock(ROCK, [x - out / 2 + .06, HEARTH + e * (half + .20), .235 + i * .43], [out + .12, .40 + .03 * (i % 2), .425], np.eye(3), 6, .02, 1.6, 800 + i + e * 9, shade((1.12, 1.06, 1.0), .08, np.random.default_rng(i + e + 5)), "room")
        b.rock(ROCK, [x - out / 2, HEARTH + e * (half + .16), top + .12], [out + .30, .52, .26], np.eye(3), 6, .02, 1.6, 830 + e, shade((1.18, 1.12, 1.05)), "room")
    n = 7
    for i in range(n):                            # 상인방
        w = 2 * (half + .42) / n
        b.rock(ROCK, [x - out / 2 - .04, HEARTH - half - .42 + w * (i + .5), top + .40], [out + .34, w * .995, .36 + (.10 if i == 3 else 0)], np.eye(3), 6, .02, 1.6, 850 + i, shade((1.15, 1.09, 1.02), .08, np.random.default_rng(i)), "room")
    # 벽난로 위로 좁아지는 굴뚝
    z0, z1 = top + .57, H - .1
    k = lambda v: .22 + .78 * (1 - v) ** 1.35
    v = np.linspace(0, 1, 30)
    deep, wide = out * k(v) + .02, (half + .30) * (.55 + .45 * k(v))
    if True:
        u = np.linspace(-1, 1, 34)
        P = np.stack([np.stack([x - deep, HEARTH - wide * t, z0 + (z1 - z0) * v], -1) for t in u], 1)
        b.grid(WALL, P, np.stack(np.broadcast_arrays((u * half)[None] / 2.6, ((z1 - z0) * v)[:, None] / 2.6), -1), np.stack(np.broadcast_arrays((u * half)[None], ((z1 - z0) * v)[:, None]), -1), shade((1.05, 1.0, .95)), **KW)
        for e in (-1, 1):
            t = np.linspace(0, 1, 6)
            P = np.stack([np.stack([x - deep * s, HEARTH + e * wide, z0 + (z1 - z0) * v], -1) for s in t], 1)
            b.grid(WALL, P, np.stack(np.broadcast_arrays((t * out)[None] / 2.6, ((z1 - z0) * v)[:, None] / 2.6), -1), np.stack(np.broadcast_arrays((t * out)[None], ((z1 - z0) * v)[:, None]), -1), shade((1.05, 1.0, .95)), flip=e < 0, **KW)
    for e in (-1, 1):                             # 쇠 받침과 장작
        b.beam(IRON, [x - .42, HEARTH + e * .55, .06], [x - .42, HEARTH + e * .55, .52], .04, .04, [0, 1, 0], tile=.5, chamfer=.006, wob=0, **KW)
        b.beam(IRON, [x - .42, HEARTH + e * .55, .20], [x + .42, HEARTH + e * .55, .20], .035, .035, Z, tile=.5, chamfer=.006, wob=0, **KW)
    for i, (dx, z, a) in enumerate(((.0, .27, .04), (.22, .27, -.05), (.11, .42, .02))):
        c = np.array([x - .06 + dx, HEARTH, z])
        d = np.array([np.sin(a), np.cos(a), 0]) * .86
        b.sweep(TIMBER, np.stack([c - d, c - d * .3, c + d * .3, c + d]), .17, .17, Z, seed=i, tile=.7, chamfer=.05, wob=.010, color=(.36, .28, .22, 1), **KW)
    b.solid += [(x - .25, HEARTH, 1.0, 3.3, 1.2)]
    return [x - .10, HEARTH, .36]


def hall(b, put):
    P = lambda name, x, y, a=0.0, s=1.0, z=0.0, tilt=None, color=(1, 1, 1, 1): put(name, [x, y, z], a, s, tilt, color, "room")
    slabs(b, -HW, HW, 0, STEP[0], 0, 11)
    slabs(b, HW, HW + THICK, DOOR[0], DOOR[0] + DOOR[1], 0, 14, inlay=False)
    slabs(b, -1.25, 1.25, -.55, 0, 0, 15, inlay=False)
    for i, y in enumerate(STEP):                  # 단
        z = DAIS / 3 * (i + 1)
        w = HW - .02
        b.beam(ROCK, [-w, y + .20, z - .09], [w, y + .20, z - .09], .46, .18, Z, seg=.6, seed=i, tile=1.5, chamfer=.018, wob=.002, color=shade((1.1, 1.05, 1.0)), **KW)
    slabs(b, -HW, HW, STEP[2] + .40, L, DAIS, 12, tone=(1.05, 1.02, 1.0))
    walls(b)
    roof(b)
    runner(b, 0, 1.3, 23.6, 2.1, 0, (.22, .32, .66), (1.05, .82, .42), 3, True)
    throne(b, 0, 24.55, DAIS, 1.12, face=0, w=.86, arm=.25)
    st = dict(tile=.8, wob=.002, chamfer=.010, color=shade((.95, .74, .54)), **KW)       # 발이 바닥에 닿지 않아 놓은 걸상
    b.beam(PLANK, [-.33, 23.90, DAIS + .115], [.33, 23.90, DAIS + .115], .36, .035, Z, seed=2, **st)
    for sx in (-1, 1):
        b.beam(TIMBER, [sx * .25, 23.75, DAIS + .05], [sx * .25, 24.05, DAIS + .05], .06, .10, Z, seed=3, **st)
    throne(b, 3.05, 22.75, DAIS, 1.0, WINE, face=-.55, tall=2.35, seat=.40, w=.90, arm=.27)                          # 공작의 의자
    table(b, 4.55, 22.25, .60, .95, .74, 60, DAIS)
    for i in range(6):
        paper(b, 4.55 + .02 * np.sin(i * 3), 22.10 + .012 * i, .745 + DAIS + .004 * i, .1 * np.sin(i * 5), seed=i)
    cup(b, 4.46, 22.52, .74 + DAIS)
    # 회의하는 긴 상
    table(b, -3.35, 10.4, 1.25, 6.2, .80, 40)
    bench(b, -4.42, 10.4, 5.2, 71)
    bench(b, -2.28, 10.4, 5.2, 74)
    P("gallinera_chair", -3.35, 14.05, np.pi, 1.0)
    for i, y in enumerate((8.0, 10.4, 12.7)):
        P("wooden_candlestick", -3.35, y, i, 1.1, .80)
        b.candles.append([-3.35, y, .80 + .30])
    rng = np.random.default_rng(4)
    for i in range(16):
        paper(b, -3.35 + rng.uniform(-.45, .45), 10.4 + rng.uniform(-2.8, 2.8), .802 + .0015 * i, rng.uniform(-.9, .9), seed=i)
    for x, y, a in ((-3.7, 9.2, .3), (-3.0, 11.5, 1.2), (-3.72, 12.2, -.2), (-3.68, 12.21, -.05)):
        book(b, x, y, .80 + (.05 if a == -.05 else 0), a, tone=((.20, .085, .06), (.10, .13, .22), (.13, .16, .09))[int(abs(a) * 10) % 3])
    for x, y in ((-3.85, 8.6), (-2.85, 9.7), (-3.82, 11.2), (-2.88, 12.4)):
        cup(b, x, y, .80, 1.0, (1.5, 1.45, 1.4, 1))
    P("carved_wooden_plate", -2.95, 8.4, 0, 1.0, .80)
    for i in range(4):
        P("food_apple_01", -2.95 + .06 * np.cos(i * 1.6), 8.4 + .06 * np.sin(i * 1.6), i, 1.0, .82)
    b.solid += [(-3.35, 10.4, 2.6, 6.3, .8), (-3.35, 14.05, .6, .6, .9), (0, 24.6, 1.4, 1.1, 2.6), (3.05, 22.75, 1.3, 1.2, 2.3), (4.55, 22.25, .7, 1.0, .8)]
    fire = fireplace(b)
    chandelier(b, 0, BAY * 1.5, 5.15)
    chandelier(b, 0, BAY * 3.0, 5.15)
    for x, y, z in ((-2.55, 21.9, DAIS), (1.75, 24.9, DAIS), (-1.75, 24.9, DAIS)):
        stand(b, x, y, z)
        b.solid.append((x, y, .45, .45, 1.6))
    # 벽을 따라 놓인 것들
    bench(b, HW - .30, 6.0, 2.6, 81)
    bench(b, HW - .30, 2.7, 2.2, 83)
    bench(b, -HW + .30, 3.4, 3.2, 85)
    b.solid += [(HW - .30, 6.0, .45, 2.7, .5), (HW - .30, 2.7, .45, 2.3, .5), (-HW + .30, 3.4, .45, 3.3, .5)]
    P("treasure_chest", -HW + .48, 17.4, -np.pi / 2, 1.0)
    b.solid.append((-HW + .48, 17.4, .8, 1.1, .7))
    # 큰 문: 두 짝의 널문
    for e in (-1, 1):
        for i in range(5):
            x = e * (1.25 / 5) * (i + .5)
            top = 2.2 + np.sqrt(max(2.5 ** 2 - (abs(x) + 1.12) ** 2, 0))
            b.beam(PLANK, [x, -.42, .01], [x, -.42, top - .01], .246, .07, [0, 1, 0], seed=i + 3 * e + 5, tile=1.0, chamfer=.008, wob=.001, color=shade((.80, .64, .50), .12, rng), **KW)
        for z in (.45, 1.5, 2.55):
            b.beam(IRON, [e * .10, -.37, z], [e * 1.18, -.37, z], .085, .018, Z, tile=.5, chamfer=.004, wob=0, **KW)
            for i in range(5):
                lathe(b, IRON, [e * (.18 + .23 * i), -.365, z], [(.024, 0), (.020, .012), (.001, .018)], [0, 1, 0], 8, .3, group="room")
        t = np.linspace(0, 2 * np.pi, 17)
        b.sweep(IRON, np.array([e * .22, -.34, 1.12]) + np.outer(np.cos(t), [1, 0, 0]) * .085 + np.outer(np.sin(t), Z) * .085, .018, .018, [0, 1, 0], chamfer=.004, wob=0, caps=False, tile=.5, **KW)
    b.panel("dark", [1.4, -.50, 0], [-1, 0, 0], Z, 2.8, 4.6, 1, 1, **KW)
    return fire


def study(b, put):
    """왕의 서재. 왕좌의 방 동쪽 벽 너머의 작고 낮은 방."""
    x0, x1, y0, y1, C = STUDY
    rng = np.random.default_rng(21)
    P = lambda name, x, y, a=0.0, s=1.0, z=0.0, tilt=None, color=(1, 1, 1, 1): put(name, [x, y, z], a, s, tilt, color, "room")
    y, k = y0, 0
    while y < y1:
        w = rng.uniform(.17, .24)
        x = x0 - .02
        while x < x1:
            l = min(rng.uniform(1.2, 2.4), x1 + .05 - x)
            board(b, [x, y, .0], [1, 0, 0], [0, 1, 0], l - .004, w - .005, 900 + k, color=shade((.92, .80, .68), .18, rng))
            x += l
            k += 1
        y += w
    b.panel("dark", [x0, y0, -.03], [1, 0, 0], [0, 1, 0], x1 - x0, y1 - y0, 1, 1, **KW)
    st = dict(res=.07, disp=.012, height="white_rough_plaster", group="room", bulge=lambda u, v: .02 * fbm(u * .7, v * .7, 77))
    d0, dw, dh = DOOR
    b.panel("plaster", [x0, y0, 0], [0, 1, 0], Z, y1 - y0, C, 1.9, openings=[(d0 - y0, d0 - y0 + dw, 0, dh)], **st)
    b.panel("plaster", [x1, y1, 0], [0, -1, 0], Z, y1 - y0, C, 1.9, **st)
    c, sill, w, sp = (x0 + x1) / 2 + .1, 1.05, 1.25, .75
    b.panel("plaster", [x1, y0, 0], [-1, 0, 0], Z, x1 - x0, C, 1.9, openings=[(.55, 1.45, 0, 2.02)], **st)
    b.panel("plaster", [x0, y1, 0], [1, 0, 0], Z, x1 - x0, C, 1.9, keep=lambda u, v: ~in_arch(w, sp)(u - (c - x0), v - sill) | (v < sill), **st)
    pointed(b, [c, y1, sill], [1, 0, 0], w, sp, 960, deep=.6, flare=.12)
    # 문구멍의 옆면
    for e, y in ((0, d0), (1, d0 + dw)):
        U = [-1, 0, 0] if y == d0 else [1, 0, 0]
        o = [HW + THICK, y, 0] if y == d0 else [HW, y, 0]
        b.panel(WALL, o, U, Z, THICK, dh, 2.6, .1, .02, "rock_wall_08", color=shade((1.05, 1.0, .95)), **KW)
    b.panel(TIMBER, [HW, d0, dh], [0, 1, 0], [1, 0, 0], dw, THICK, 1.0, .2, color=OAK(), **KW)
    kw = dict(tile=.9, wob=.004, chamfer=.02, **KW)
    b.beam(TIMBER, [HW - .02, d0 - .28, dh + .13], [HW - .02, d0 + dw + .28, dh + .13], .24, .26, Z, seed=1, color=OAK(), **kw)
    b.beam(TIMBER, [x0 + .02, d0 - .2, dh + .10], [x0 + .02, d0 + dw + .2, dh + .10], .14, .20, Z, seed=2, color=OAK(1.2), **kw)
    for e in (-1, 1):
        b.beam(TIMBER, [HW - .02, d0 + dw / 2 + e * (dw / 2 + .08), 0], [HW - .02, d0 + dw / 2 + e * (dw / 2 + .08), dh], .16, .20, [1, 0, 0], seed=3 + e, color=OAK(), **kw)
    for i, x in enumerate(np.arange(x0 + .3, x1, .72)):          # 천장
        b.beam(TIMBER, [x, y0, C - .10], [x, y1, C - .10], .14, .20, Z, seed=i, color=OAK(1.1), **kw)
    for i in range(20):
        w_ = (y1 - y0) / 20
        b.panel(PLANK, [x0, y0 + w_ * (i + 1) - .003, C], [1, 0, 0], [0, -1, 0], x1 - x0, w_ - .006, 1.0, .8, uvoff=rng.random(2), color=shade((.95, .80, .66), .16, rng), **KW)
    # 판자 틈으로 해가 새지 않게 덮는 바깥 껍데기
    q = .06
    b.panel("dark", [x0 - q, y1 + q, C + .03], [1, 0, 0], [0, -1, 0], x1 - x0 + 2 * q, y1 - y0 + 2 * q, 1, 2, **KW)
    for o, U, w_ in (([x1 + .04, y0 - q, 0], [0, 1, 0], y1 - y0 + 2 * q), ([x0 - q, y0 - .10, 0], [1, 0, 0], x1 - x0 + 2 * q)):
        b.panel("dark", [o[0], o[1], -.05], U, Z, w_, C + .1, 1, 2, **KW)
    # 책장(동쪽 벽)
    X, D = x1 - .02, .34
    wood = dict(tile=.9, wob=.0015, chamfer=.008, **KW)
    ya, yb, top = y0 + .55, y1 - 1.0, 2.45
    for y in np.linspace(ya, yb, 4):
        b.beam(PLANK, [X - D / 2, y, 0], [X - D / 2, y, top], D, .04, [0, 1, 0], seed=int(y * 9), color=shade((1.05, .82, .60)), **wood)
    b.panel("dark", [X - .02, yb, 0], [0, -1, 0], Z, yb - ya, top, 1, 1, **KW)
    tones = ((.22, .09, .06), (.10, .14, .24), (.14, .17, .09), (.30, .22, .12), (.17, .10, .16), (.34, .28, .20))
    for r, z in enumerate((.10, .56, 1.02, 1.48, 1.94, top)):
        b.beam(PLANK, [X - D / 2, ya - .02, z - .015], [X - D / 2, yb + .02, z - .015], D, .035, Z, seed=r, color=shade((1.1, .86, .63)), **wood)
        if z == top:
            continue
        y = ya + .05
        while y < yb - .1:
            near = np.abs(np.linspace(ya, yb, 4) - y)
            t, h = rng.uniform(.028, .062), rng.uniform(.24, .36)
            if near.min() < .06 or rng.random() < .07:
                y += .09 if rng.random() < .8 else .3
                continue
            lean = .10 if rng.random() < .10 else 0
            tone = np.array(tones[rng.integers(6)]) * rng.uniform(.8, 1.35)
            dd = rng.uniform(.17, .23)
            q = np.array([X - D + dd / 2 + .03, y + t / 2, z + .005])
            b.beam("sack", q, q + Z * h + [0, lean * h, 0], t, dd, [1, 0, 0], tile=.35, chamfer=.006, wob=.0006, color=(*tone, 1), **KW)
            for g in (.2, .8):                    # 등에 두른 금줄
                m = q + Z * h * g + [-dd / 2 - .0012, lean * h * g, 0]
                b.beam(IRON, m - [0, t * .42, 0], m + [0, t * .42, 0], .002, .006, Z, tile=.3, chamfer=.0004, wob=0, color=GOLD, **KW)
            y += t + .004
    b.solid.append((X - D / 2, (ya + yb) / 2, D, yb - ya, 2.4))
    # 창가의 책상
    dx, dy = c - .1, y1 - .85
    t0 = len(b.parts)
    table(b, 0, 0, .82, 1.75, .76, 130)
    for p in b.parts[t0:]:
        p["v"] = p["v"] @ np.array([[0, -1, 0], [1, 0, 0], [0, 0, 1.]]).T + [dx, dy, 0]
    b.solid.append((dx, dy, 1.8, .85, .8))
    P("gallinera_chair", dx + .1, dy - .75, .15, .95)
    P("wooden_candlestick", dx - .70, dy + .12, 1, 1.05, .76)
    b.candles.append([dx - .70, dy + .12, .76 + .29])
    for i in range(9):
        paper(b, dx + rng.uniform(-.25, .35), dy + rng.uniform(-.18, .2), .762 + .0014 * i, rng.uniform(-.5, .5), seed=i + 60)
    book(b, dx + .62, dy + .12, .76, .2)
    book(b, dx + .60, dy + .13, .807, -.1, (.22, .16, .035), (.10, .14, .24))
    # 반쯤 먹은 케이크
    P("carved_wooden_plate", dx - .42, dy - .20, 0, .95, .76)
    a = np.linspace(.5, 2 * np.pi - .35, 26)
    for zc, r, col in ((.0, .085, (.95, .62, .34)), (.032, .087, (1.5, 1.38, 1.15)), (.042, .085, (.95, .62, .34)), (.074, .088, (1.55, 1.42, 1.2))):
        pr = np.array([(.001, 0), (r, 0), (r, .008 if col[2] > 1 else .032), (.001, .008 if col[2] > 1 else .032)])
        Q = np.array([dx - .42, dy - .20, .775 + zc]) + pr[:, None, 1:] * Z + pr[:, None, :1] * np.stack([np.cos(a), np.sin(a), 0 * a], -1)[None]
        b.grid("linen" if col[2] > 1 else "sack", Q, np.stack(np.broadcast_arrays(a[None] * r / .3, np.arange(4)[:, None] * .1), -1), np.stack(np.broadcast_arrays(a[None] * r, np.array([0, r, r + .03, 2 * r + .03])[:, None]), -1), (*col, 1), **KW)
        for e, s in ((a[0], 1), (a[-1], -1)):
            k = np.array([np.cos(e), np.sin(e), 0])
            Q = np.array([dx - .42, dy - .20, .775 + zc]) + np.array([[0 * k, k * r], [0 * k + Z * .032, k * r + Z * .032]])
            b.grid("linen" if col[2] > 1 else "sack", Q, np.array([[(0, 0), (.3, 0)], [(0, .1), (.3, .1)]]), None, (*col, 1), flip=s > 0, **KW)
    # 창턱에 줄지어 선 나무 기사들
    for i in range(6):
        q = np.array([c - .42 + .17 * i, y1 + .16 + .02 * np.sin(i * 4), sill + .03])
        col = ((.45, .60, 1.5), (1.6, .45, .35))[i > 3]
        lathe(b, TIMBER, q, [(.024, 0), (.026, .006), (.018, .012), (.020, .05), (.015, .066), (.008, .070), (.013, .080), (.013, .092), (.004, .102), (.001, .103)], n=10, tile=.3, color=(*col, 1), group="room")
        b.beam(TIMBER, q + [.024, -.006, .0], q + [.026, -.006, .13], .004, .004, [1, 0, 0], tile=.3, chamfer=.0006, wob=0, color=shade(1.3), **KW)
    rooms.rug(b, (x0 + x1) / 2 - .35, y0 + 2.4, 0, 2.3, 3.0, "room", 9, ((.24, .32, .60), (1.0, .82, .50)))
    # 침대를 겸하는 긴 의자
    q = (x0 + 2.65, y0 + .48)
    b.beam(PLANK, [q[0] - .95, q[1], .30], [q[0] + .95, q[1], .30], .74, .10, Z, seed=9, color=shade((1.0, .80, .58)), **wood)
    for e in (-1, 1):
        for f in (-1, 1):
            b.beam(TIMBER, [q[0] + e * .90, q[1] + f * .30, 0], [q[0] + e * .90, q[1] + f * .30, .27 if f > 0 else .78], .08, .08, [0, 1, 0], seed=5, color=shade((.95, .74, .54)), **wood)
    b.beam(PLANK, [q[0] - .94, q[1] - .33, .66], [q[0] + .94, q[1] - .33, .66], .04, .22, Z, seed=11, color=shade((1.0, .80, .58)), **wood)
    cushion(b, [q[0], q[1], .35], 1.84, .68, .11, (.30, .36, .56), 7)
    cushion(b, [q[0] - .70, q[1], .45], .38, .52, .12, (.80, .74, .60), 8)
    b.solid.append((q[0], q[1], 1.95, .78, .5))
    P("treasure_chest", x0 + .50, y1 - .55, .0, .85)
    b.solid.append((x0 + .5, y1 - .55, 1.0, .7, .6))
    # 성벽으로 올라가는 작은 문
    for i in range(5):
        x = x1 - .55 - .9 / 5 * (i + .5)
        b.beam(PLANK, [x, y0 - .06, 0], [x, y0 - .06, 2.0], .176, .05, [0, 1, 0], seed=i, color=shade((.9, .70, .52), .1, rng), **wood)
    for z in (.4, 1.6):
        b.beam(IRON, [x1 - .60, y0 - .028, z], [x1 - 1.35, y0 - .028, z], .06, .012, Z, tile=.5, chamfer=.003, wob=0, **KW)
    b.beam(TIMBER, [x1 - .45, y0 + .02, 2.09], [x1 - 1.55, y0 + .02, 2.09], .14, .15, Z, seed=2, color=OAK(1.2), **kw)
    for x in (x1 - .50, x1 - 1.50):
        b.beam(TIMBER, [x, y0 + .02, 0], [x, y0 + .02, 2.02], .12, .12, [0, 1, 0], seed=2, color=OAK(1.2), **kw)
    lathe(b, IRON, [x1 - 1.30, y0 - .03, 1.02], [(.03, 0), (.012, .01), (.012, .04), (.028, .05), (.024, .07), (.001, .075)], [0, 1, 0], 10, .3, (1.6, 1.3, .8, 1), "room")
    # 벽에 건 등
    for x, y in ((x0 + .9, y0 + 3.4), (x1 - 1.5, y0 + 1.6)):
        b.beam(IRON, [x, y, C - .2], [x, y, C - .62], .012, .012, [1, 0, 0], tile=.3, chamfer=.002, wob=0, **KW)
        put("wooden_lantern_01", [x, y, C - .62 - .40], 1.0, .95, None, (1, 1, 1, 1), "room")
        b.lamps.append([x, y, C - .62 - .22])


# ---------------------------------------------------------------- 조립
def geometry():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(GAME + "/models", exist_ok=True)
    b = Builder()
    b.rock = righted(b.rock)
    b.lights, b.candles, b.lamps, b.solid = [], [], [], []
    d = B.models()
    fire = hall(b, placer(d)(b))
    study(b, placer(d)(b))
    w = B.Walls()
    x0, x1, y0, y1, _ = STUDY
    a, c = DOOR[0], DOOR[0] + DOOR[1]
    w.fence([(HW - .02, a), (HW - .02, 0), (1.25, 0), (1.25, -.38), (-1.25, -.38), (-1.25, 0), (-HW + .02, 0), (-HW + .02, L), (HW - .02, L), (HW - .02, c), (x0, c), (x0, y1), (x1, y1), (x1, y0), (x0, y0), (x0, a), (HW - .02, a)], high=5)
    w.add([[-HW, -.6, 0], [HW, -.6, 0], [HW, STEP[0] - .25, 0], [-HW, STEP[0] - .25, 0], [HW, STEP[2] + .15, DAIS], [-HW, STEP[2] + .15, DAIS], [HW, L, DAIS], [-HW, L, DAIS]], [(0, 1, 2), (0, 2, 3), (3, 2, 4), (3, 4, 5), (5, 4, 6), (5, 6, 7)])
    w.add([[HW - .05, a, 0], [x0, a, 0], [x0, c, 0], [HW - .05, c, 0], [x0, y0, 0], [x1, y0, 0], [x1, y1, 0], [x0, y1, 0]], [(0, 1, 2), (0, 2, 3), (4, 5, 6), (4, 6, 7)])
    for x, y, p, q, _ in b.solid:
        w.fence([(x - p / 2, y - q / 2), (x + p / 2, y - q / 2), (x + p / 2, y + q / 2), (x - p / 2, y + q / 2), (x - p / 2, y - q / 2)])
    for p in b.parts:                             # 지붕과 높은 벽은 빛을 성기게 받는다
        if p["v"][:, 2].min() > 5.2:
            p["density"] = min(p.get("density", 1), .45)
    import collections
    c = collections.Counter()
    for p in b.parts:
        c[p["mat"]] += len(p["f"])
    print(sum(c.values()), c.most_common(9))
    for i, p in enumerate(b.parts):
        assert np.isfinite(p["v"]).all() and np.isfinite(p["lm"]).all(), (i, p["mat"], p["v"][:3])
    if os.environ.get("COUNT"):
        return
    print("texel", round(b.pack(2048, .029), 4), flush=True)
    info = dict(fire=fire, windows=b.lights, candles=b.candles, lamps=b.lamps)
    json.dump(info, open(OUT + "/hall.json", "w"), indent=1)
    B.collect(b, None)
    w.make()
    bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/hall.blend", compress=False)
    B.export(GAME + "/models", [("hall", "static"), ("collision", "collision")])
    game = lambda p: [round(float(p[0]), 3), round(float(p[2]), 3), round(-float(p[1]), 3)]
    json.dump(dict(fire=game(fire), candles=[game(p) for p in b.candles], lamps=[game(p) for p in b.lamps], windows=[game(p["at"]) for p in b.lights], solid=[[round(float(v), 3) for v in s] for s in b.solid],
                   length=L, half=HW, height=H, dais=DAIS, steps=STEP, study=STUDY, door=DOOR, bay=BAY), open(GAME + "/hall.json", "w"), ensure_ascii=False, indent="\t")


ALBEDO = {**B.HOME_ALBEDO, "ashlar": (.36, .33, .29), "wax": (.70, .60, .42), "rock": (.34, .31, .27), "gilt": (.55, .38, .16), "gallinera_chair": (.2, .13, .08)}


if __name__ == "__main__":
    kind = sys.argv[1]
    if kind == "geometry":
        geometry()
    else:
        import castle_light
        if kind == "look":
            castle_light.look(sys.argv[2:], ALBEDO)
        elif kind == "bake":
            castle_light.bake(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), ALBEDO)
        elif kind == "light":
            castle_light.pack(int(sys.argv[2]))
