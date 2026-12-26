"""성 아래 도시의 배치와 모형. 자리는 town_plan.py에 있다."""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE] + [os.path.join(HERE, p) for p in ("../bakery", "../square", "../alley")]
import cottage                                          # noqa: E402
import houses                                           # noqa: E402
import layout                                           # noqa: E402
import square                                           # noqa: E402
import town_plan as T                                   # noqa: E402
from cottage import Z, turned                           # noqa: E402
from geo import Builder, fbm, height_map, sample, unit  # noqa: E402
from layout import COBBLE, IRON, PLANK, PLASTER, ROCK, STONE, TIMBER, WALL2, shade   # noqa: E402
from room import lathe                                  # noqa: E402

SMOKES, FRONTS, HOUSES, STALLS, DOORS, FLOWERS, SOLID = [], [], [], [], [], [], []
CLOTHS = [(.58, .16, .12), (.16, .30, .46), (.30, .40, .22), (.70, .50, .14), (.42, .20, .36), (.16, .38, .36)]
PALE = (.92, .87, .75)
SLATE = (.62, .70, .92)                                # 성과 성문의 지붕 빛깔


def three(b):
    """방금 더한 조각의 네모를 앞의 세 점만 쓰는 세모로 바꾼다."""
    b.parts[-1]["f"] = b.parts[-1]["f"][:, :3]


def level(x, y):
    return float(T.paved(x, y))


# ---------------------------------------------------------------- 바닥
def paving(b):
    """성문에서 시장까지 한 장으로 이어지는 자갈 바닥. 해자의 다리 위도 잇는다."""
    def patch(x0, x1, y0, y1, res, follow=False, n=0):
        ys = np.linspace(y0, y1, max(2, int((y1 - y0) / res) + 1))
        us = np.linspace(x0, x1, max(2, int((x1 - x0) / res) + 1))
        X, Y = np.meshgrid(us, ys)
        side = X.copy()
        if follow:
            X = X + T.road_x(Y)
        tu, tv = X / 1.7 + .03 * fbm(Y * .4, X * .3, 3), Y / 1.7
        h = sample(height_map("cobblestone_floor_04"), tu, tv)
        dirty = np.clip(fbm(X * .45, Y * .45, 23) * 2.6 - 1.5 + .35 * fbm(X * 1.6, Y * 1.6, 24, 2), 0, 1) * .7
        if follow:
            edge = np.clip((np.abs(side) - T.STREET + .55 + .3 * fbm(X * .7, Y * .7, 11)) / .6, 0, 1)
            dirty = np.maximum(dirty, edge * .75)
        z = T.paved(X, Y) + .016 * fbm(X * .6, Y * .6, 5) + h * .045 * (1 - .75 * dirty)
        d, _ = T.road_at(X, Y)
        walked = np.exp(-(d / 1.8) ** 2) * .20
        tone = np.clip(.60 + walked + .28 * fbm(X * .22, Y * .22, 41, 3) + .12 * fbm(X * 1.1, Y * 1.1, 42, 2), .42, 1)
        col = np.stack([dirty, tone, dirty * 0 + 1, dirty * 0 + 1], -1)
        b.grid(COBBLE, np.stack([X, Y, z], -1), np.stack([tu, tv], -1), np.stack([X, Y], -1), col, group="street")
    w = T.STREET + .45
    for y0, y1 in zip(np.linspace(T.GATE[0] - .1, 205.1, 8)[:-1], np.linspace(T.GATE[0] - .1, 205.1, 8)[1:]):
        patch(-w, w, y0, y1, .135, True)
    patch(T.LANE[0], float(T.road_x(188.6)) - w + .1, T.LANE[1] - .3, T.LANE[2] + .3, .15)
    m = T.MARKET
    xs, ys = np.linspace(m[0] - .3, m[1] + .3, 8), np.linspace(m[2] - .1, m[3] + .2, 6)
    for x0, x1 in zip(xs[:-1], xs[1:]):
        for y0, y1 in zip(ys[:-1], ys[1:]):
            patch(x0, x1, y0, y1, .15)
    # 다리 위와 성 앞마당은 넓은 판석
    slabs(b, (T.AXIS - 2.7, T.AXIS + 2.7), (T.MOAT[0] - 1.8, T.GATE[0]), lambda x, y: float(T.profile(y)) + .02, 3)
    c = T.COURT
    slabs(b, (c[0], c[1]), (c[2] - .1, c[3] + 1), lambda x, y: T.HIGH, 5)


def slabs(b, xs, ys, z, seed):
    """크기가 제각각인 판석을 줄지어 깐다."""
    rng = np.random.default_rng(seed)
    y = ys[0]
    k = 0
    while y < ys[1] - .1:
        dy = min(rng.uniform(.55, .85), ys[1] - y)
        x = xs[0] - rng.uniform(0, .4)
        while x < xs[1] - .1:
            dx = rng.uniform(.7, 1.25)
            a, c = max(x, xs[0]), min(x + dx, xs[1])
            if c - a > .12:
                cx, cy = (a + c) / 2, y + dy / 2
                top = z(cx, cy) + rng.uniform(-.006, .010)
                q = np.array([(a + .012, y + .012), (c - .012, y + .012), (c - .012, y + dy - .012), (a + .012, y + dy - .012)])
                e = np.array([-.03, -.03, .03, .03])[:, None]
                P = np.concatenate([np.c_[q, np.full(4, top)], np.c_[q + (q - q.mean(0)) * .012, np.full(4, top - .05)]])
                off = rng.random(2)
                b.add(STONE, P, [(0, 1, 2, 3), (4, 5, 1, 0), (5, 6, 2, 1), (6, 7, 3, 2), (7, 4, 0, 3)], np.concatenate([q, q + .05]) / 2.3 + off, np.concatenate([q, q + (q - q.mean(0)) * .05]),
                      shade((1.12, 1.08, 1.02), .16, rng), "slabs", .7)
            x += dx
            k += 1
        y += dy


# ---------------------------------------------------------------- 돌로 지은 것
def block(b, c, size, axes, seed, color, group, density=.6, tile=2.3, chamfer=.045):
    """모서리를 깎은 네모난 돌. axes는 세 변의 방향이고 마지막이 위쪽이다."""
    k = int(size[1] > size[0])
    half, first = np.asarray(axes[k], float) * size[k] / 2, len(b.parts)
    b.beam(STONE, np.asarray(c, float) - half, np.asarray(c, float) + half, size[1 - k], size[2], axes[2], seg=.6, tile=tile, chamfer=chamfer, seed=seed, color=color, group=group)
    for part in b.parts[first:]:
        part["density"] = density


def merlons(b, p, q, z, seed, size=(1.05, .62, .95), gap=.75, group="walls", tile=2.3):
    """성가퀴: 난간 벽 위에 늘어선 돌."""
    rng = np.random.default_rng(seed)
    p, q = np.array([*p, 0.]), np.array([*q, 0.])
    w = np.linalg.norm(q - p)
    U = (q - p) / w
    N = np.cross(U, Z)
    n = max(1, int(round(w / (size[0] + gap))))
    b.beam(STONE, p + Z * (z + .16), q + Z * (z + .16), size[1], .34, Z, seg=3.0, tile=tile, chamfer=.02, seed=seed, color=shade(1.0), group=group)
    for i in range(n):
        c = p + U * w * (i + .5) / n + Z * (z + .33 + size[2] / 2)
        half = U * (size[0] / 2 + rng.uniform(-.02, .02))
        b.beam(STONE, c - half, c + half, size[1], size[2] + rng.uniform(-.03, .03), Z, seg=.5, tile=tile, chamfer=.045, seed=seed * 31 + i, color=shade(1.04, .1, rng), group=group)


def round_tower(b, x, y, r, z0, z1, seed, roof=0.0, res=.22, disp=.06, group="gate", tint=(1, 1, 1), tile=2.3, windows=True, density=1.0, seg=0, span=(0, 2 * np.pi)):
    """둥근 탑. 아래가 조금 넓고, 위에 내민 난간과 (있으면) 뾰족한 지붕을 얹는다."""
    rng = np.random.default_rng(seed)
    n = seg or max(16, int(2 * np.pi * r / res))
    a = np.linspace(span[0], span[1], n + 1)
    v = np.linspace(0, z1 - z0, max(4, int((z1 - z0) / res) + 1))
    A, V = np.meshgrid(a, v)
    k = max(1, round(2 * np.pi * r / tile))
    tu, tv = A / (2 * np.pi) * k + rng.random(), V / tile
    d = sample(height_map("castle_wall_slates"), tu, tv) * disp + .04 * fbm(np.cos(A) * r * .6 + x, V * .6 + np.sin(A) * r, seed)
    R = r + .22 * np.clip(1 - V / 3.5, 0, 1) + d
    P = np.stack([x + R * np.cos(A), y + R * np.sin(A), z0 + V], -1)
    b.grid(STONE, P, np.stack([tu, tv], -1), np.stack([A * r, V], -1), (*tint, 1), group=group, density=density)
    kw = dict(group=group, density=density)
    lathe(b, STONE, [x, y, 0], [(r, z1 - .9), (r + .42, z1 - .25), (r + .42, z1), (r + .42, z1 + .75), (r + .02, z1 + .75), (r + .02, z1), (0, z1)], n=min(n, 40), tile=tile, color=(*tint, 1), **kw)
    m = max(7, int(2 * np.pi * r / 1.5))
    for i in range(m):
        t = (i + .5) / m * 2 * np.pi
        rad, tan = np.array([np.cos(t), np.sin(t), 0]), np.array([-np.sin(t), np.cos(t), 0])
        block(b, np.array([x, y, z1 + 1.15]) + rad * (r + .22), [.44, 2 * np.pi * r / m * .60, .85], [rad, tan, Z], seed * 40 + i, shade(np.array(tint) * 1.04, .1, rng), group, density)
    for i in range(m if windows else 0):               # 난간을 받치는 돌
        t = i / m * 2 * np.pi
        rad, tan = np.array([np.cos(t), np.sin(t), 0]), np.array([-np.sin(t), np.cos(t), 0])
        block(b, np.array([x, y, z1 - .55]) + rad * (r + .16), [.42, .26, .55], [rad, tan, Z], seed * 41 + i, shade(tint, .1, rng), group, density)
    if roof:
        cone(b, x, y, r + .30, z1 + .75, roof, seed, group, density=density)


def cone(b, x, y, r, z, h, seed, group, tint=SLATE, n=28, density=1.0):
    """뾰족한 기와지붕과 끝의 쇠공."""
    prof = [(r + .30, z - .30), (r + .02, z + .12), (r * .72, z + h * .30), (r * .45, z + h * .58), (r * .20, z + h * .84), (.05, z + h)]
    pr = np.array(prof)
    a = np.linspace(0, 2 * np.pi, n + 1)
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pr, axis=0).T))])
    P = np.stack([np.stack([x + q * np.cos(a), y + q * np.sin(a), np.full(n + 1, t)], -1) for q, t in prof])
    k = max(1, round(2 * np.pi * r / 1.4))
    b.grid(houses.ROOFING, P, np.stack(np.broadcast_arrays(a[None] / (2 * np.pi) * k, s[:, None] / 1.32), -1), np.stack(np.broadcast_arrays(a[None] * r * .6, s[:, None]), -1), (*tint, 1), group=group, density=.5 * density)
    lathe(b, "dark", [x, y, 0], [(r + .30, z - .30), (0, z - .30)], n=n, group=group, density=.2)
    lathe(b, IRON, [x, y, z + h], [(.05, -.1), (.05, .25), (.14, .36), (.05, .5), (.02, 1.5), (0, 1.5)], n=8, group=group, density=.4)


def gatehouse(b, x, y0, y1, z, seed, half=2.15, tower=3.0, height=9.2, tall=12.5, closed=False, group="gate"):
    """두 탑 사이의 문. 닫힌 문이면 쇠창살을 끝까지 내리고 널문을 닫는다."""
    rng = np.random.default_rng(seed)
    spring = 2.5
    W = 2 * half + 3.4
    inside = lambda u, v: ((np.abs(u - W / 2) < half) & (v < spring)) | (np.hypot(u - W / 2, v - spring) < half)
    for s, y in ((-1, y0), (1, y1)):
        o, U = ([x - W / 2, y, z - .6], [1, 0, 0]) if s < 0 else ([x + W / 2, y, z - .6], [-1, 0, 0])
        b.panel(STONE, o, U, Z, W, height + .6, 2.3, .09, .06, "castle_wall_slates", keep=lambda u, v: ~inside(u, v - .6), group=group, uvoff=rng.random(2), bulge=lambda u, v: .03 * fbm(u * .6, v * .6, seed))
        for i, t in enumerate(np.linspace(0, np.pi, 18)[:-1] + np.pi / 34):     # 아치돌
            rad, tan = np.array([-np.cos(t), 0, np.sin(t)]), np.array([np.sin(t), 0, np.cos(t)])
            size = [half * np.pi / 17 * 1.1, .30, .52 + (.16 if i == 8 else 0)]
            b.rock(ROCK, np.array([x, y, z + spring]) + rad * (half + size[2] / 2 - .05), size, [tan, [0, 1, 0], rad], 5, .05, 1.8, seed + i + 60 * (s > 0), shade(1.08, .1, rng), group)
        for e in (-1, 1):
            for i in range(6):
                b.rock(ROCK, [x + e * (half + .20), y, z + (i + .5) * .42], [.46 + .16 * (i % 2), .30, .415], np.eye(3), 5, .05, 1.8, seed + 130 + i + e * 9 + s * 30, shade(1.05, .1, rng), group)
        merlons(b, (x - W / 2, y - s * .1)[::1], (x + W / 2, y - s * .1), z + height, seed + 7 + s, group=group)
        for u in (-1.7, 1.7):                          # 아치 위의 좁은 창
            slit(b, [x + u, y, z + 6.3], [-s * -1. if s > 0 else 1., 0, 0] if s < 0 else [-1., 0, 0], group)
    # 문 안의 둥근 천장
    pts = [(-half, v) for v in np.linspace(-.3, spring, 9)[:-1]] + [(-half * np.cos(t), spring + half * np.sin(t)) for t in np.linspace(0, np.pi, 22)] + [(half, v) for v in np.linspace(spring, -.3, 9)[1:]]
    pts = np.array(pts)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    S, D = np.meshgrid(s, np.linspace(y0, y1, max(8, int((y1 - y0) / .12))))
    tu, tv = S / 2.0, D / 2.0
    d = sample(height_map("stone_wall"), tu, tv) * .05
    n = np.stack([np.interp(s, s, np.gradient(pts[:, 1], s)), -np.interp(s, s, np.gradient(pts[:, 0], s))], -1)
    P = np.stack([x + pts[:, 0] + n[:, 0] * d, D, z + pts[:, 1] + n[:, 1] * d], -1)
    b.grid(WALL2, P, np.stack([tu, tv], -1), np.stack([S, D], -1), group=group, flip=True)
    b.panel(STONE, [x - W / 2, y0, z + height], [1, 0, 0], [0, 1, 0], W, y1 - y0, 2.3, 1.5, group=group)
    low = -.05 if closed else 3.05                      # 쇠창살
    g = y0 + .75
    kw = dict(tile=.5, chamfer=.008, wob=.002, group=group)
    for u in np.linspace(-half + .16, half - .16, 11):
        top = spring + np.sqrt(max(half ** 2 - u ** 2, 0)) + .05
        b.beam(IRON, [x + u, g, z + low], [x + u, g, z + top], .065, .065, [0, 1, 0], seg=9, **kw)
        b.rock(IRON, [x + u, g, z + low], [.05, .05, .24], np.eye(3), 3, .02, .5, 1, group=group)
    for v in np.arange(low + .35, spring + half, .42):
        w = half if v < spring else np.sqrt(max(half ** 2 - (v - spring) ** 2, 0))
        if w > .3:
            b.beam(IRON, [x - w, g - .05, z + v], [x + w, g - .05, z + v], .05, .075, Z, seg=9, **kw)
    if closed:
        layout.plank_door(b, [x - half, g + .5, z + .02], [1, 0, 0], half * 2, spring + half, 14, seed)
    for e in (-1, 1):
        round_tower(b, x + e * (W / 2 + tower * .55), y0 + tower * .75, tower, z - 1.6, z + tall, seed + 200 + e, 6.6, group=group)
        for h, t in ((3.6, -np.pi / 2), (7.4, -np.pi / 2 - e * .5), (7.4, -np.pi / 2 + e * .35)):
            c = np.array([x + e * (W / 2 + tower * .55) + np.cos(t) * (tower + .06), y0 + tower * .75 + np.sin(t) * (tower + .06), z + h])
            slit(b, c, [-np.sin(t), np.cos(t), 0], group)
        if closed:
            continue
        # 거리 쪽의 네모난 뒷몸
        cx = x + e * (W / 2 + 1.7)
        b.panel(STONE, [cx + 1.75, y1 - .35, z - .6], [-1, 0, 0], Z, 3.5, height + .6, 2.3, .12, .05, "castle_wall_slates", group=group, uvoff=rng.random(2))
        merlons(b, (cx - 1.7, y1 - .6), (cx + 1.7, y1 - .6), z + height, seed + 90 + e, group=group)
        b.panel(STONE, [cx - 1.75, y0 + 3, z + height], [1, 0, 0], [0, 1, 0], 3.5, y1 - y0 - 3.3, 2.3, 1.5, group=group)
    return W


def slit(b, at, U, group):
    """화살을 쏘는 좁은 구멍: 어두운 틈과 둘레의 돌."""
    U = unit(U)
    N = np.cross(U, Z)
    c = np.asarray(at, float) + N * .07
    for s, (w, h) in ((0, (.17, 1.15)),):
        q = np.array([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)])
        b.add("dark", c + q[:, :1] * U + q[:, 1:] * Z + N * .035, [(0, 1, 2, 3)], np.zeros((4, 2)), q * .2, group=group)
    for u, v, a, d in ((-.21, 0, .22, 1.3), (.21, 0, .22, 1.3), (0, .74, .66, .24), (0, -.72, .72, .2)):
        b.rock(ROCK, c + U * u + Z * v, [a, .16, d], [U, -N, Z], 4, .05, 1.8, int(abs(u * 90) + abs(v * 70) + at[2] * 3), shade(1.06), group, .5)


def city_wall(b):
    """도시를 두른 성벽. 성문 가까이만 촘촘하다."""
    x0, x1, y0, y1 = T.WALLS
    g0, g1 = T.AXIS - 8.6, T.AXIS + 8.6
    H = 7.6
    cuts = [(x0, g0 - 16), (g0 - 16, g0), (g1, g1 + 16), (g1 + 16, x1)]
    for i, (a, c) in enumerate(cuts):
        near = i in (1, 2)
        z = -4.9
        b.panel(STONE, [a, y0, z], [1, 0, 0], Z, c - a, H + .4, 2.3 if near else 3.4, .14 if near else 1.1, .06 if near else 0, "castle_wall_slates" if near else None, uvoff=(i * .3, 0), group="walls", bulge=(lambda u, v: .05 * fbm(u * .3, v * .5, 9)) if near else None)
        b.panel(STONE, [c, y0 + 1.6, z], [-1, 0, 0], Z, c - a, H + .4, 3.4, 1.2, group="walls")
        b.panel(STONE, [a, y0, z + H + .4], [1, 0, 0], [0, 1, 0], c - a, 1.6, 2.3, 1.5, group="walls")
        merlons(b, (a, y0 + .3), (c, y0 + .3), z + H + .4, 400 + i, size=(1.25, .6, 1.0), gap=.95)
    for i, x in enumerate((x0, g0 - 27, g1 + 27, x1)):
        round_tower(b, x, y0 + .4, 2.9, -5.6, 5.4, 420 + i, 5.6, res=.6, disp=.02, group="walls", windows=False, density=.5)
    for i, (x, s) in enumerate(((x0, 1), (x1, -1))):   # 옆과 뒤는 멀리서만 보인다
        o, U = ([x, y1, -4.9], [0, -1, 0]) if s < 0 else ([x, y0, -4.9], [0, 1, 0])
        for t, flip in ((0, 1), (1.4, -1)):
            p = np.array(o, float) + np.array([s * t, 0, 0]) + (np.array(U) * (y1 - y0) if flip < 0 else 0)
            b.panel(STONE, p, np.array(U) * flip * -1. if False else np.array(U) * flip, Z, y1 - y0, H + 4.4, 3.4, 4.0, group="walls", keep=None)
        merlons(b, (x + s * .3, y0), (x + s * .3, y1), -4.9 + H + 4.4, 440 + i, size=(1.4, .6, 1.0), gap=1.2)
        round_tower(b, x, 214, 2.8, -5, 9.0, 450 + i, 5.4, res=.8, disp=0, group="walls", windows=False, density=.4)
        round_tower(b, x, y1, 3.0, -5, 11.0, 455 + i, 6.0, res=.8, disp=0, group="walls", windows=False, density=.4)
    b.panel(STONE, [x0, y1, -2], [1, 0, 0], Z, x1 - x0, 10.5, 3.4, 5.0, group="walls")


def bridge(b):
    """해자를 건너는 돌다리: 두 아치와 난간."""
    x, (y0, y1) = T.AXIS, T.MOAT
    rng = np.random.default_rng(51)
    a, c = y0 - 1.8, T.GATE[0] + .2
    half = 2.7
    w = c - a
    top = lambda u: float(T.profile(a + u))
    holes = [(2.5 + 1.75, 1.6), (2.5 + 5.25, 1.6)]
    for s in (-1, 1):
        o = np.array([x + s * (half + .02), a, 0.])
        n = int(w / .13)
        us = np.linspace(0, w, n + 1)
        vs = np.linspace(0, 1, 26)
        U, V = np.meshgrid(us, vs)
        z1 = np.interp(a + U, [a, c], [top(0), top(w)])
        z0 = T.WATER - .9
        zz = z0 + (z1 + .02 - z0) * V
        d = sample(height_map("stone_wall"), U / 2, zz / 2) * .06
        P = np.stack([np.full_like(U, o[0]) + s * d, a + U, zz], -1)
        cu, cz = (U[:-1, :-1] + U[1:, 1:]) / 2, (zz[:-1, :-1] + zz[1:, 1:]) / 2
        mask = np.ones(cu.shape, bool)
        for m, r in holes:
            mask &= ~(np.hypot(cu - m, (cz - T.WATER + .6) * 1.25) < r)
        b.grid(WALL2, P, np.stack([U / 2, zz / 2], -1), np.stack([U, zz], -1), mask=mask, group="bridge", flip=s < 0)
        for m, r in holes:
            for i, t in enumerate(np.linspace(.1, np.pi - .1, 13)):
                rad = np.array([0, -np.cos(t), np.sin(t) / 1.25])
                b.rock(ROCK, np.array([o[0], a + m, T.WATER - .6]) + rad * (r + .12), [.3, .36, .34], [[1, 0, 0], unit([0, np.sin(t), np.cos(t)]), unit([0, -np.cos(t), np.sin(t)])], 4, .06, 1.6, 500 + i + s * 20 + int(m), shade(1.06, .1, rng), "bridge", .7)
        # 난간
        steps = np.linspace(0, w - .1, 13)
        for i, (p, q) in enumerate(zip(steps[:-1], steps[1:])):
            z = (top(p) + top(q)) / 2
            b.rock(WALL2, [x + s * (half - .16), a + (p + q) / 2, z + .34], [.40, (q - p) * 1.01, .80], np.eye(3), 6, .05, 1.8, 540 + i + s * 30, shade(1.0, .1, rng), "bridge")
            b.rock(ROCK, [x + s * (half - .16), a + (p + q) / 2, z + .82], [.56, (q - p) * 1.02, .17], np.eye(3), 5, .05, 1.8, 580 + i + s * 30, shade(1.08, .1, rng), "bridge")
        for p in (-.1, w * .5 - .6):
            b.rock(ROCK, [x + s * (half - .16), a + p, top(max(p, 0)) + .48], [.62, .62, 1.35], np.eye(3), 6, .04, 1.8, 620 + s + int(p), shade(1.05), "bridge")
    for m, r in holes:                                 # 아치 밑
        t = np.linspace(0, np.pi, 14)
        S, D = np.meshgrid(t, np.linspace(-half, half, 9))
        P = np.stack([x + D, a + m - r * np.cos(S), T.WATER - .6 + r * np.sin(S) / 1.25], -1)
        b.grid(WALL2, P, np.stack([S * r / 2, D / 2], -1), np.stack([S * r, D], -1), group="bridge", flip=True)
    for s in (-1, 1):                                  # 해자의 돌벽
        for y, U in ((T.MOAT[1] + .3, [1, 0, 0]),):
            p = [x + 2.7 if s > 0 else x - 24, y, T.WATER - 1.2]
            b.panel(WALL2, p, U, Z, 21.3, 2.0, 2.0, .3, .06, "stone_wall", group="bridge")


# ---------------------------------------------------------------- 집
def rows():
    """집마다 앞면의 왼쪽 끝과 오른쪽 끝(마주 보고). 앞은 P→Q의 오른쪽이다."""
    w = lambda y: (float(T.road_x(y)) - T.STREET - .05, y)
    e = lambda y: (float(T.road_x(y)) + T.STREET + .05, y)
    x0, x1, y0, y1 = T.MARKET
    return [  # 이름, P, Q, 깊이, 앞모습, 겉, 층, 보이는 면, 가게
        ("w1", w(169.4), w(178.2), 6.4, "F", "stone", 3, "FA", 1), ("w2", w(178.2), w(187.2), 6.2, "A", "plaster", 3, "AF", 1),
        ("w3", w(190.0), w(197.2), 6.4, "A", "slate", 3, "AK", 1), ("w4", w(197.2), w(205.0), 6.8, "F", "stone", 3, "FB", 1),
        ("e1", e(205.0), e(197.6), 6.6, "A", "slate", 3, "AK", 1), ("e2", e(197.6), e(189.6), 6.2, "F", "stone", 3, "F", 1),
        ("e3", e(189.6), e(181.8), 6.4, "A", "plaster", 3, "A", 1), ("e4", e(181.8), e(169.4), 6.0, "F", "slate", 2, "FB", 1),
        ("s1", (-20.2, y0), (-26.6, y0), 6.2, "A", "plaster", 3, "A", 1), ("s2", (-26.6, y0), (x0 - 1.5, y0), 6.4, "F", "stone", 2, "F", 1),
        ("s3", (x1 + 1.0, y0), (2.6, y0), 6.2, "F", "stone", 3, "F", 1),
        ("m1", (x0, y0 + .2), (x0, y0 + 7.0), 6.2, "A", "stone", 3, "A", 1),
        ("m2", (x0, 232.8), (x0, y1 + 1.0), 6.0, "A", "slate", 3, "A", 1),
        ("n1", (x0, y1), (-22.9, y1), 5.4, "F", "stone", 2, "FB", 1),
        ("n2", (-11.1, y1), (-4.2, y1), 5.4, "F", "slate", 3, "FA", 1), ("n3", (-4.2, y1), (2.4, y1), 5.6, "A", "plaster", 3, "A", 1), ("n4", (2.4, y1), (x1 + .4, y1), 5.4, "F", "stone", 3, "F", 1),
        ("o1", (x1, y1), (x1, y1 - 7.2), 6.2, "A", "slate", 3, "A", 1), ("o2", (x1, y1 - 7.2), (x1, y1 - 16.4), 6.4, "F", "plaster", 3, "F", 1),
        ("o3", (x1, y1 - 16.4), (x1, y1 - 23.0), 6.0, "A", "stone", 3, "A", 1), ("o4", (x1, y1 - 23.0), (x1, y0 + .1), 6.2, "F", "slate", 2, "F", 1),
    ]


def place(b, put, name, P, Q, depth, face, base, floors, seen, shop, seed, **kw):
    P, Q = np.array(P, float), np.array(Q, float)
    w = np.linalg.norm(Q - P)
    U = (Q - P) / w
    n = np.array([U[1], -U[0]])
    yaw = np.degrees(np.arctan2(n[1], n[0])) + (0 if face == "F" else 90)
    # F는 P에서 +y로, A는 Q가 원점이고 P 쪽으로 -x가 뻗는다. 앞면(A)의 가로 방향은 +x다
    at = P if face == "F" else Q
    mid = (P + Q) / 2 + n * .4
    h, upper, jets2 = houses.draw(name, (*at, 0.), yaw, face, w, depth, seed, base, floors, seen=seen, **kw)
    u, dw, dh = h.doors[face]
    door = P + U * (u + dw / 2)
    z = level(*(door + n * .3)) + .03
    h.at = (*at, z)
    SMOKES.append(houses.build(b, h, upper, jets2, foot=1.1))
    HOUSES.append(h)
    FRONTS.append((P.tolist(), Q.tolist(), depth))
    DOORS.append([*(door + n * .7).round(3).tolist(), z, float(np.degrees(np.arctan2(n[1], n[0])))])
    # 문 옆의 등불과 가게 간판
    N, U3 = np.array([*n, 0]), np.array([*U, 0])
    side = 1 if u < w / 2 else -1
    e = P + U * (u + dw / 2 + side * (dw / 2 + .34))
    square.LANTERNS.clear()
    if seed % 3:
        square.lantern(b, put, np.array([*e, z + 2.18]) + N * .05, np.degrees(np.arctan2(n[1], n[0])), .46)
        LANTERNS.extend(square.LANTERNS)
    s = P + U * (w * (.30 if u > w / 2 else .70))
    if shop:
        sign(b, np.array([*s, z + 2.42]) + N * .04, N, seed)
    if seed % 2:
        for lo_u, ww, lo, hi in h.windows[face][:2]:
            c = np.array([*(P + U * (lo_u + ww / 2)), z + lo - .33]) + N * .19
            put("planter_box_01", c, np.arctan2(U[1], U[0]), .92)
            for t in np.linspace(-.36, .36, 14):
                FLOWERS.append(c + U3 * t + N * .1 * np.sin(t * 40) + Z * .34)
    return h


LANTERNS = []


def outline(kind):
    """간판의 생김새(가로, 세로)."""
    a = np.linspace(0, 2 * np.pi, 21)[:-1]
    if kind == "loaf":
        return np.c_[.27 * np.cos(a), .15 * np.sin(a) * (1 + .25 * (np.sin(a) > 0))]
    if kind == "boot":
        return np.array([(-.10, .27), (.10, .27), (.09, -.02), (.26, -.12), (.27, -.24), (-.13, -.24)])
    if kind == "fish":
        t = np.linspace(0, np.pi, 9)
        up = np.c_[-.22 + .36 * (1 - np.cos(t)) / 2, .12 * np.sin(t)]
        return np.concatenate([[(-.32, .13), (-.24, .0), (-.32, -.13)], up[::1][::-1][::-1] * [1, -1], up[::-1][1:-1]])
    if kind == "mug":
        return np.array([(-.15, .22), (.13, .22), (.13, .12), (.25, .10), (.25, -.10), (.13, -.12), (.13, -.23), (-.15, -.23)])
    if kind == "shield":
        return np.array([(-.20, .24), (.20, .24), (.20, .0), (.13, -.16), (0, -.28), (-.13, -.16), (-.20, .0)])
    if kind == "candle":
        return np.array([(-.07, .10), (-.05, .20), (0, .30), (.05, .20), (.07, .10), (.07, -.26), (-.07, -.26)])
    if kind == "jar":
        return np.array([(-.08, .27), (.08, .27), (.07, .17), (.19, .05), (.17, -.18), (.10, -.26), (-.10, -.26), (-.17, -.18), (-.19, .05), (-.07, .17)])
    return np.c_[.24 * np.cos(a), .24 * np.sin(a)]


def sign(b, at, N, seed):
    """벽에서 내민 쇠 팔에 매단 간판. 무엇을 파는 집인지 모양으로 안다."""
    kinds = ("loaf", "boot", "fish", "mug", "shield", "candle", "jar", "wheel")
    paint = [(1.5, 1.05, .5), (.75, .42, .28), (.55, .75, .95), (1.45, 1.2, .7), (.95, .28, .22), (1.6, 1.5, 1.15), (.45, .75, .6), (1.2, .85, .35)]
    k = seed % 8
    kw = dict(tile=.5, chamfer=.004, wob=0, group="signs")
    tip = at + N * .95
    b.beam(IRON, at - N * .05, tip, .03, .03, Z, **kw)
    b.sweep(IRON, np.stack([at + N * (.05 + .75 * t) - Z * (.42 * (1 - t) ** 1.8) for t in np.linspace(0, 1, 7)]), .02, .02, Z + N * .01, **kw)
    c = at + N * .56 - Z * .46
    for t in (-.13, .13):
        b.beam(IRON, c + N * t + Z * .22, c + N * t + Z * .46, .010, .010, N, **kw)
    q = outline(kinds[k])
    n = len(q)
    if np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]) < 0:
        q = q[::-1]
    S = np.cross(N, Z)                               # 판의 두께 방향
    col = shade(paint[k])
    for s in (1, -1):
        r = c + q[:, :1] * N + q[:, 1:] * Z + S * .025 * s
        m = r.mean(0)
        v = np.concatenate([r, [m]])
        i = np.arange(n)
        f = np.stack([np.full(n, n), i, (i + 1) % n, (i + 1) % n], -1)
        qv = np.concatenate([q, [q.mean(0)]])
        b.add(PLANK, v, f if s < 0 else f[:, [0, 2, 1, 1]], qv, qv, col, "signs")
        three(b)
    e = np.concatenate([c + q[:, :1] * N + q[:, 1:] * Z + S * .025, c + q[:, :1] * N + q[:, 1:] * Z - S * .025])
    i = np.arange(n)
    l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    b.add(PLANK, e, np.stack([i, (i + 1) % n, (i + 1) % n + n, i + n], -1), np.concatenate([np.c_[l, l * 0], np.c_[l, l * 0 + .05]]), np.concatenate([np.c_[l, l * 0], np.c_[l, l * 0 + .05]]), shade(np.array(paint[k]) * .7), "signs")


def hall(b, put):
    """시장 서쪽의 상인회관. 아래는 기둥 사이로 걸어 들어갈 수 있는 회랑이다."""
    x, y0, y1 = T.MARKET[0], 212.4, 227.4
    w = y1 - y0
    dep = 2.5
    z = level(x + .5, (y0 + y1) / 2) + .05
    h = cottage.House("hall", (x - dep, y0, z), 0, w, 6.6, 7100, base="slate", H1=4.0, H2=2.9, jets=(dep, 0, 0), pitch=50, doors={"F": (w / 2 - .95, 1.9, 2.9)},
                      windows={"F": [(1.2, 1.5, 1.1, 2.9), (3.8, 1.5, 1.1, 2.9), (w - 5.3, 1.5, 1.1, 2.9), (w - 2.7, 1.5, 1.1, 2.9)]}, bays={"F": [1.2, 1.3] * 6}, lights={"F": (1, 3, 5, 6, 8, 10)},
                      braces={"F": [(0, "\\"), (2, "x"), (4, "x"), (7, "x"), (9, "x"), (11, "/")]}, seen="FAB", plaster=(1.12, 1.0, .80), roof=(.80, .86, 1.0), shutter=(.50, .16, .14), chimney=(.9, .2), gable_window="")
    SMOKES.append(houses.build(b, h, 2.7, (.4, 0, 0), foot=.9))
    HOUSES.append(h)
    rng = np.random.default_rng(71)
    n = 5
    bay = w / n
    R, spring = bay / 2 - .36, 2.15
    front = lambda s: ([x - .28 * (s < 0) * 2, y0 if s > 0 else y1, z - .8], [0, s, 0])
    for s in (1, -1):
        o, U = front(s)
        cu = lambda u: (u % bay) - bay / 2
        inside = lambda u, v: ((np.abs(cu(u)) < R) & (v < spring)) | (np.hypot(cu(u), v - spring) < R)
        b.panel(STONE, o, U, Z, w, 4.0 + .8, 2.3, .09, .05, "castle_wall_slates", keep=lambda u, v: ~inside(u, v - .8), group="hall", uvoff=rng.random(2))
    for i in range(n):
        c = y0 + bay * (i + .5)
        pts = [(-R, v) for v in np.linspace(-.3, spring, 7)[:-1]] + [(-R * np.cos(t), spring + R * np.sin(t)) for t in np.linspace(0, np.pi, 15)] + [(R, v) for v in np.linspace(spring, -.3, 7)[1:]]
        pts = np.array(pts)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
        S, D = np.meshgrid(s, np.linspace(-.56, 0, 5))
        b.grid(STONE, np.stack([x + D, c + np.broadcast_to(pts[:, 0], S.shape), z + np.broadcast_to(pts[:, 1], S.shape)], -1), np.stack([S / 2.3, D / 2.3], -1), np.stack([S, D], -1), group="hall")
        for j, t in enumerate(np.linspace(0, np.pi, 12)[:-1] + np.pi / 22):
            rad, tan = np.array([0, -np.cos(t), np.sin(t)]), np.array([0, np.sin(t), np.cos(t)])
            b.rock(ROCK, np.array([x + .02, c, z + spring]) + rad * (R + .15), [.22, R * np.pi / 11 * 1.08, .34 + .1 * (j == 5)], [[1, 0, 0], tan, rad], 4, .05, 1.8, 720 + i * 20 + j, shade(1.1, .1, rng), "hall", .7)
    for i in range(n + 1):                             # 기둥 밑돌
        b.rock(ROCK, [x - .28, y0 + bay * i, z + .16], [.86, .86 if 0 < i < n else .5, .5], np.eye(3), 5, .05, 1.8, 860 + i, shade(1.08, .1, rng), "hall")
    slabs(b, (x - dep, x - .02), (y0, y1), lambda a, c: z + .03, 73)
    for s, y in ((-1, y0), (1, y1)):                   # 회랑의 옆벽
        for e in (-1, 1):
            o, U = ([x - dep, y + s * .02 * e, z - .8], [1, 0, 0]) if s * e < 0 else ([x, y + s * .02 * e, z - .8], [-1, 0, 0])
            b.panel(STONE, o, U, Z, dep, 4.8, 2.3, .3, group="hall")
    for i, (c1, u) in enumerate(((CLOTHS[0], .5), (CLOTHS[1], 2.5), (CLOTHS[3], 4.5))):
        hanging(b, [x + .52, y0 + bay * u, z + 6.9], [0, 1, 0], 1.0, 3.2, c1, 740 + i)
    DOORS.append([x - dep + .8, (y0 + y1) / 2, z, 0.])
    FRONTS.append(([x - dep, y0], [x - dep, y1], 6.6))
    for i in range(n + 1):
        SOLID.append(("box", x - .28, y0 + bay * i, .7, .8))
    square.LANTERNS.clear()
    for i in (1, 4):
        square.lantern(b, put, [x + .05, y0 + bay * i, z + 2.75], 0, .5)
    LANTERNS.extend(square.LANTERNS)


def hanging(b, at, U, w, h, color, seed, emblem=True):
    """벽이나 줄에 걸어 늘어뜨린 깃발. 아래가 제비 꼬리처럼 갈라진다."""
    at, U = np.asarray(at, float), unit(U)
    N = np.cross(U, Z)
    u, v = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(0, 1, 9))
    drop = v * (h - .45 * (1 - np.abs(u)) * v ** 6)
    wave = .05 * np.sin(u * 4 + seed) * v + .04 * np.sin(v * 7 + seed)
    P = at + (u * w / 2)[..., None] * U - drop[..., None] * Z + (wave + .05)[..., None] * N
    rim = (np.abs(u) > .74) | (v > .93)
    mark = (np.abs(u) + np.abs(v - .42) * 2.6 < .60) & emblem
    col = np.where((rim | mark)[..., None], np.array([.86, .68, .30]), np.array(color))
    col = np.concatenate([col, np.ones((*u.shape, 1))], -1)
    uv = np.stack([u * w, v * h], -1)
    for s in (1, -1):
        b.grid("linen", P - N * .008 * (s < 0), uv, uv, col, group="flags", flip=s > 0)
    b.beam(TIMBER, at - U * (w / 2 + .12) + N * .05, at + U * (w / 2 + .12) + N * .05, .05, .05, Z, tile=.8, seed=seed, color=shade(1.2), group="flags")


def bunting(b, p, q, seed, sag=.7):
    """거리를 가로지르는 줄에 달린 세모 깃발."""
    p, q = np.asarray(p, float), np.asarray(q, float)
    t = np.linspace(0, 1, 15)
    rope = p + (q - p) * t[:, None] - Z * (4 * sag * t * (1 - t))[:, None]
    b.sweep("rope", rope, .018, .018, Z, tile=.2, chamfer=.005, wob=0, group="flags", caps=False)
    n = int(np.linalg.norm(q - p) / .48)
    U = unit((q - p) * [1, 1, 0])
    N = np.cross(U, Z)
    for i in range(n):
        s = (i + .5) / n
        c = p + (q - p) * s - Z * (4 * sag * s * (1 - s) + .01)
        sway = N * .06 * np.sin(i * 1.9 + seed)
        v = np.array([c - U * .16, c + U * .16, c - Z * .42 + sway, c - Z * .42 + sway])
        uv = np.array([(0, 0), (.32, 0), (.16, .42), (.16, .42)])
        for f in ((0, 1, 2, 3), (1, 0, 3, 2)):
            b.add("linen", v + N * (.004 if f[0] else -.004), [f], uv, uv, (*(np.array((CLOTHS + [PALE])[(i + seed) % 7]) * 1.1), 1), "flags")
            three(b)


def bell_tower(b, put):
    """시장 어디서나 보이는 높은 종탑. 광장의 종탑을 키워 쓴다."""
    old = square.TOWER, square.TOWER_W, square.TOWER_H, square.TILE
    square.TOWER, square.TOWER_W, square.TOWER_H, square.TILE = (T.MARKET[0] - 2.35, 230.1), 4.6, 17.5, houses.ROOFING
    old_side, layout.roof_side = layout.roof_side, houses.roof_side
    i0 = len(b.parts)
    square.tower(b)
    square.TOWER, square.TOWER_W, square.TOWER_H, square.TILE = old
    layout.roof_side = old_side
    for p in b.parts[i0:]:
        p["v"] = p["v"] + [0, 0, T.LOW + .02]
        p["group"] = "belfry"
    FRONTS.append(([T.MARKET[0], 227.4], [T.MARKET[0], 232.8], 4))


def stairs(b, put):
    """시장에서 성 앞마당으로 오르는 넓은 계단."""
    x0, x1, y0, y1 = T.STAIRS
    rng = np.random.default_rng(81)
    lo, hi = T.LOW + .06, T.HIGH
    n = 22
    r, d = (hi - lo) / n, (y1 - y0) / n
    for i in range(n):
        x = x0
        while x < x1 - .02:
            w = min(rng.uniform(1.5, 2.6), x1 - x)
            if x1 - x - w < .5:
                w = x1 - x
            block(b, [x + w / 2, y0 + (i + .5) * d + .06, lo + (i + 1) * r - .20], [w * .998, d + .16, .40], np.eye(3), 8100 + i * 7 + int(x), shade((1.10, 1.06, 1.0), .12, rng), "stairs", .8, chamfer=.022)
            x += w
    for s, x in ((-1, x0 - .3), (1, x1 + .3)):
        for i in range(8):                             # 옆 난간
            t = (i + .5) / 8
            zz = lo + (hi - lo) * t
            block(b, [x, y0 + (y1 - y0) * t, zz + .2], [.56, (y1 - y0) / 8 * .99, 1.7], np.eye(3), 8300 + i + s * 10, shade(1.02, .1, rng), "stairs")
        for y, z in ((y0 - .1, lo), (y1, hi)):
            b.rock(ROCK, [x, y, z + .72], [.85, .85, 1.5], np.eye(3), 6, .03, 1.8, 8330 + int(y) + s, shade(1.08), "stairs")
            b.rock(ROCK, [x, y, z + 1.53], [1.05, 1.05, .2], np.eye(3), 5, .03, 1.8, 8340 + int(y) + s, shade(1.12), "stairs")
            brazier(b, [x, y, z + 1.62])
        SOLID.append(("box", x, (y0 + y1) / 2, .6, y1 - y0 + .8))
    c = T.COURT
    for s, (p, q) in ((1, ((c[0], c[2]), (x0 - .4, c[2]))), (1, ((x1 + .4, c[2]), (c[1], c[2])))):      # 앞마당을 받치는 벽
        p, q = np.array(p), np.array(q)
        b.panel(STONE, [*p, T.LOW - .5], [1, 0, 0], Z, q[0] - p[0], hi - T.LOW + .5, 2.3, .16, .05, "castle_wall_slates", group="stairs")
    for (p, q) in (((c[0], c[2] + .25), (x0 - .4, c[2] + .25)), ((x1 + .4, c[2] + .25), (c[1], c[2] + .25)), ((c[0] + .25, c[3] + 1), (c[0] + .25, c[2])), ((c[1] - .25, c[2]), (c[1] - .25, c[3] + 1))):
        merlons(b, p, q, hi, 8400 + int(p[0] + q[1]), size=(.9, .5, .55), gap=.6, group="stairs")


FIRES = []


def brazier(b, at):
    """기둥 위의 쇠 화로. 불은 게임이 밤에 피운다."""
    at = np.asarray(at, float)
    lathe(b, IRON, at, [(.05, 0), (.05, .10), (.20, .18), (.30, .36), (.27, .36), (.17, .22), (0, .20)], n=12, group="stairs")
    lathe(b, "dark", at, [(.26, .33), (0, .37)], n=12, group="stairs")
    FIRES.append((at + Z * .36).round(3).tolist())


def fountain(b, put):
    """시장 한가운데의 분수. 여덟모 물그릇과 이단 기둥."""
    x, y = T.FOUNTAIN
    z = level(x, y)
    c = np.array([x, y, z])
    rng = np.random.default_rng(91)
    for i in range(8):
        a0, a1 = (i + .5) / 8 * 2 * np.pi, (i + 1.5) / 8 * 2 * np.pi
        for r, h, w, t in ((2.75, .30, .62, .30), (2.62, .60, .40, .62)):
            p, q = (np.array([r * np.cos(a), r * np.sin(a), h - t / 2]) for a in (a0, a1))
            m, U = (p + q) / 2, unit(q - p)
            b.rock(STONE, c + m, [w, np.linalg.norm(q - p) * 1.02, t], [np.cross(U, Z), U, Z], 6, .02, 2.3, 900 + i + int(h * 10), shade(1.06, .08, rng), "fountain", .9)
        p, q = (np.array([2.60 * np.cos(a), 2.60 * np.sin(a), .96]) for a in (a0, a1))
        U = unit(q - p)
        b.rock(ROCK, c + (p + q) / 2, [.52, np.linalg.norm(q - p) * 1.05, .15], [np.cross(U, Z), U, Z], 6, .03, 1.8, 920 + i, shade(1.18, .08, rng), "fountain", .9)
    lathe(b, WALL2, c, [(2.42, .95), (2.42, .1), (0, .1)], n=8, tile=2, group="fountain", color=(.6, .66, .62, 1))
    a = np.linspace(0, 2 * np.pi, 33)
    for r, h in ((2.42, .74), (1.02, 1.93)):
        P = np.stack([np.stack([x + q * np.cos(a), y + q * np.sin(a), np.full(33, z + h)], -1) for q in (.01, r * .5, r)])
        b.grid("pool", P, P[..., :2], P[..., :2] - P[..., :2].min((0, 1)), group="fountain", flip=True, density=.3)
    lathe(b, STONE, c, [(.62, .1), (.55, .9), (.34, 1.05), (.30, 1.45), (.50, 1.62), (1.0, 1.76), (1.18, 1.98), (1.10, 2.02), (1.0, 1.90), (.3, 1.84), (.26, 2.5), (.20, 2.62), (.34, 2.74), (.40, 2.95), (.28, 3.18), (.10, 3.34), (.05, 3.5), (0, 3.52)], n=28, tile=1.6, group="fountain", color=(1.1, 1.08, 1.02, 1))
    slab = [(1.0, 3.05), (1.0, 3.75)]
    for ring, (r0, r1, n) in enumerate(((2.95, 3.6, 22), (3.62, 4.35, 27))):
        for i in range(n):
            t = (i + .5 * ring) / n * 2 * np.pi
            rad, tan = np.array([np.cos(t), np.sin(t), 0]), np.array([-np.sin(t), np.cos(t), 0])
            r = (r0 + r1) / 2
            p = c + rad * r
            p[2] = level(p[0], p[1]) + rng.uniform(-.004, .01)
            b.rock(ROCK, p, [(r1 - r0) * .97, 2 * np.pi * r / n * .965, .13], [rad, tan, Z], 4, .03, 1.5, 960 + i + ring * 30, shade((.95, .93, .89), .14, rng), "fountain", .8)
    SOLID.append(("ring", x, y, 2.95))


def goods(b, put, kind, at, yaw, z, seed):
    """광장의 가판대에는 없는 물건: 빵, 놋그릇."""
    i0 = len(b.parts)
    rng = np.random.default_rng(seed)
    P = lambda name, x, y, zz, a=0.0, s=1.0, tilt=None: put(name, [x, y, zz], a, s, tilt, (1, 1, 1, 1), "stalls")
    top = .86
    if kind == "bread":
        for j, y in enumerate((-.95, -.35, .30, .92)):
            put("wooden_crate_01", [.34, y, top - .02], 1.57, .66, None, (1, 1, 1, 1), "stalls")
            for i in range(6):
                P(("crust_long", "crust")[j % 2], .34 + (i % 2 - .5) * .17, y + (i // 2 - 1) * (.15 if j % 2 else .16), top + .19 + rng.uniform(0, .02), rng.uniform(-.2, .2) + (0 if j % 2 else 0), rng.uniform(.9, 1.1))
    elif kind == "brass":
        for i in range(9):
            P("brass_pot_01", .15 + .32 * (i % 2), -1.1 + i * .27, top, i * 1.3, (.62, .8, 1.0)[i % 3])
        for i in range(6):
            P("brass_pan_01", -.68, -1.05 + i * .42, 1.75, 0, 1.0, [[0, 0, 1], [1, 0, 0], [0, 1, 0]])
    elif kind == "baskets":
        for i in range(10):
            P("wicker_basket_01", .18 + .33 * (i % 2), -1.1 + (i // 2) * .5, top + (.13 if i % 3 == 0 else 0) * 0, i * .9, 1.05)
        for i in range(4):
            P("wicker_basket_01", .34, -.6 + i * .5, top + .13, i * 1.4, .95)
        for i, y in enumerate((-.8, 0, .8)):
            P("wooden_bucket_01", -.3, y, 0, i, 1.0)
    for p in b.parts[i0:]:
        p["v"] = turned(p["v"], (*at, z), yaw)


def market(b, put):
    spots = [  # 자리, 앞이 보는 각도, 물건, 천 빛깔
        ((-6.6, 212.4), -90, "food", 0), ((-2.4, 212.2), -92, "bread", 3), ((1.9, 212.5), -88, "cloth", 1),
        ((-6.4, 215.3), 90, "pots", 2), ((-2.2, 215.2), 91, "roots", 0), ((2.0, 215.4), 88, "baskets", 5),
        ((-21.0, 214.2), -89, "roots", 2), ((-20.8, 217.0), 90, "brass", 4), ((-25.2, 216.9), 92, "cloth", 0),
        ((-21.2, 227.2), -90, "food", 1), ((-25.4, 227.4), -91, "pots", 3), ((-21.0, 230.0), 90, "bread", 0),
        ((-6.4, 226.8), -91, "cloth", 4), ((-2.2, 226.9), -89, "food", 2), ((-4.4, 229.7), 90, "brass", 1), ((3.4, 222.0), 180, "roots", 3),
    ]
    for i, (at, yaw, kind, c) in enumerate(spots):
        i0 = len(b.parts)
        square.stall(b, put, kind, at, yaw, PALE, CLOTHS[c], 6000 + i * 300)
        z = level(*at) - .02
        for p in b.parts[i0:]:
            p["v"] = p["v"] + [0, 0, z]
        goods(b, put, kind, at, yaw, z, 6000 + i * 300)
        d = np.array([np.cos(np.radians(yaw)), np.sin(np.radians(yaw))])
        STALLS.append(dict(kind=kind, at=[*at, z], yaw=yaw, front=(np.array(at) + d * 1.65).round(2).tolist(), keeper=(np.array(at) - d * .38).round(2).tolist()))
        SOLID.append(("turned", *at, 1.75, 2.9, yaw))


def litter(b, put):
    """거리와 시장의 소품."""
    P = lambda name, x, y, a=0.0, s=1.0, dz=0.0: put(name, [x, y, level(x, y) + dz + .01], a, s)
    w = lambda y, o: float(T.road_x(y)) - T.STREET + o
    e = lambda y, o: float(T.road_x(y)) + T.STREET - o
    for x, y, a, s in ((w(186.5, .5), 186.5, .3, 1.0), (w(185.7, .5), 185.7, 1.3, .97), (e(190.6, .5), 190.6, .3, 1.0), (e(191.4, .55), 191.4, 2.0, .95), (e(171.0, .6), 171.0, 1, 1.0),
                       (7.9, 231.0, .3, 1.0), (8.2, 230.2, 1.3, .96), (7.4, 230.4, 2.2, .9), (-31.9, 211.0, 2, 1.0), (-31.8, 233.9, 1, 1.0), (-24.6, 190.4 - 2.2, .4, 1.0), (-26.0, 188.2, 1.4, .97), (-14.6, 206.3, .8, 1.0), (8.1, 213.0, 0, 1), (8.0, 213.9, 1, .95)):
        P("wine_barrel_01", x, y, a, s)
        SOLID.append(("ring", x, y, .42))
    for x, y, a, s, dz in ((w(198.6, .5), 198.6, 1.5, 1.1, 0), (w(198.6, .5), 198.55, 1.2, 1.0, .38), (e(183.0, .5), 183.0, .1, 1.1, 0), (6.9, 209.0, .4, 1.1, 0), (7.2, 209.7, .1, 1.1, 0), (7.0, 209.3, .9, 1.0, .38), (-31.8, 229.2, 1.4, 1.1, 0), (-8.9, 230.0, .3, 1.1, 0), (-8.8, 229.95, .7, 1.0, .38),
                           (-17.8, 215.6, .2, 1.1, 0), (-17.7, 228.7, .3, 1.1, 0), (4.6, 225.0, .5, 1.1, 0)):
        P("wooden_crate_01", x, y, a, s, dz)
        if not dz:
            SOLID.append(("ring", x, y, .45))
    for x, y, a, dz in ((w(198.6, .5) + .6, 199.4, .4, 0), (7.9, 210.3, 1, 0), (-17.6, 216.4, 1.2, 0), (-17.6, 229.4, .3, 0), (5.2, 225.5, .3, 0), (-9.0, 213.7, .6, 0)):
        P("wicker_basket_01", x, y, a, 1.1, dz)
    for x, y, a in ((-22.9, 224.2, .5), (-9.0, 217.5, 1.5), (0.2, 224.5, .5), (-28.3, 224.6, .2)):
        P("wooden_stool_01", x, y, a)
    for at, yaw in (((6.2, 206.9), 160), ((-28.7, 235.0), 20), ((e(176.0, 1.1), 176.2), 92)):
        i0 = len(b.parts)
        square.cart(b, at, yaw)
        for p in b.parts[i0:]:
            p["v"] = p["v"] + [0, 0, level(*at)]
        SOLID.append(("turned", *(np.array(at) + .4 * np.array([np.cos(np.radians(yaw)), np.sin(np.radians(yaw))])), 2.7, 1.4, yaw))
    i0 = len(b.parts)
    square.board(b, (-15.9, 208.6), -60)
    for p in b.parts[i0:]:
        p["v"] = p["v"] + [0, 0, level(-15.9, 208.6)]
    SOLID.append(("turned", -15.9, 208.6, .35, 1.8, -60))
    kw = dict(tile=.8, wob=.003, chamfer=.014, group="props")
    for x, y, a in ((-13.5, 216.2, 0), (-13.5, 225.9, 180), (-8.6, 221.0, 90), (-18.4, 221.0, 270), (-25.0, 210.6, 90), (3.6, 230.0, 0)):     # 의자
        i0 = len(b.parts)
        for k, d in enumerate((-.13, .03, .19)):
            b.beam(TIMBER, [-.85, d, .46], [.85, d, .46], .15, .055, Z, seed=8500 + k, color=shade((1.7, 1.5, 1.25)), **kw)
        for t in (-.62, .62):
            b.rock(ROCK, [t, .03, .21], [.22, .42, .44], np.eye(3), 5, .05, 1.6, 8510, shade(1.0), "props")
        for p in b.parts[i0:]:
            p["v"] = turned(p["v"], (x, y, level(x, y)), a)
        BENCHES.append([x, y, level(x, y), a])
        SOLID.append(("turned", x, y, 1.8, .5, a))
    for x, y in T.TREES:                               # 나무 둘레의 돌
        rng = np.random.default_rng(int(abs(x) * 10))
        for i in range(15):
            t = i / 15 * 2 * np.pi
            rad, tan = np.array([np.cos(t), np.sin(t), 0]), np.array([-np.sin(t), np.cos(t), 0])
            b.rock(ROCK, np.array([x, y, level(x, y)]) + rad * 1.05 + Z * .12, [.28, .45, .36], [rad, tan, Z], 5, .08, 1.6, 8600 + i, shade(1.0, .12, rng), "props")
        SOLID.append(("ring", x, y, 1.2))
    for i, (y, k) in enumerate(((175.5, 1), (183.8, 3), (193.0, 5), (201.5, 0))):     # 거리를 가로지르는 깃발
        z = level(float(T.road_x(y)), y) + 5.6
        bunting(b, [w(y, .35), y - .6, z], [e(y, .35), y + .7, z + .2], i * 2, .8)
    bunting(b, [-31.9, 209.6, 5.2], [-13.5, 221.0, 3.9], 1, 1.0)
    for i, (x, y, z) in enumerate(((7.8, 209.5, 5.0), (7.9, 233.0, 5.2), (-31.9, 234.6, 5.4))):
        bunting(b, [x, y, z], [-13.5, 221.0, T.LOW + 3.5], i + 2, 1.0)


BENCHES = []


TOWERS = ((0, 0, 4.2, 38, 13), (-11, -3, 3.2, 25, 10), (10, -2, 3.4, 28, 10), (-20, 4, 3.6, 17, 8), (21, 3, 3.8, 19, 9), (5, 7, 2.2, 33, 9), (-5, 8, 2.6, 29, 9), (15, 9, 2.0, 23, 7))     # 성의 한가운데에서 본 자리 x, y, 반지름, 높이, 지붕의 높이
KEEPS = ((-20, 0, -1, 13), (0, 21, -1, 14), (-11, 10, 5, 20))     # 탑 사이의 건물: 왼쪽, 오른쪽, 앞, 높이


def castle(b):
    """성: 멀리서 보이던 모습 그대로, 가까이서도 돌과 창이 보이게."""
    rng = np.random.default_rng(2)
    ox, oy = T.CASTLE
    base = 12.4
    kw = dict(group="castle", density=.34)
    tint = (1.06, 1.03, .98)
    for i, (x, y, r, h, roof) in enumerate(TOWERS):
        x, y = x + ox, y + oy + 3
        low = 1.0
        a = np.linspace(0, 2 * np.pi, 33)
        v = np.linspace(low, base + h, int((base + h - low) / 1.6))
        A, V = np.meshgrid(a, v)
        k = round(2 * np.pi * r / 3.0)
        R = r * (1 + .08 * np.clip(1 - (V - low) / 14, 0, 1)) + .05 * fbm(A * 3, V * .4, i)
        tone = np.ones((*A.shape, 4))
        tone[..., :3] = np.array(tint) * (.86 + .24 * fbm(np.cos(A) * 2 + x, V * .16, i + 4))[..., None]
        b.grid(STONE, np.stack([x + R * np.cos(A), y + R * np.sin(A), V], -1), np.stack([A / 2 / np.pi * k, V / 3.0], -1), np.stack([A * r, V], -1), tone, **kw)
        top = base + h
        lathe(b, STONE, [x, y, 0], [(r, top - 2.0), (r * 1.18, top - 1.0), (r * 1.18, top + .4), (r * 1.06, top + .4), (0, top)], n=32, tile=3, color=(*tint, 1), **kw)
        for t in np.arange(0, 2 * np.pi, 1.5 / r):
            rad, tan = np.array([np.cos(t), np.sin(t), 0]), np.array([-np.sin(t), np.cos(t), 0])
            block(b, np.array([x, y, top + .8]) + rad * r * 1.12, [.5, .85, .9], [rad, tan, Z], i * 40, (*tint, 1), "castle", .2)
        cone(b, x, y, r * 1.12, top + .5, roof, i, "castle", n=28, density=.4)
        for j in range(int(h / 5)):                    # 불 켜진 창
            t = -np.pi / 2 + rng.uniform(-.8, .8)
            c = np.array([x + np.cos(t) * r * 1.01, y + np.sin(t) * r * 1.01, base + h * .15 + j * 5.2 - 2])
            tall_window(b, c, [-np.sin(t), np.cos(t), 0], .62, 1.9)
        flag = [(.62, .13, .10), (.13, .24, .48)][i % 2]
        pennant(b, [x, y, top + .5 + roof + 1.2], flag, i)
    for x0, x1, y0, top in KEEPS:
        z1 = base + top
        o = np.array([ox + x0, oy + y0, 1.0])
        w = x1 - x0
        b.panel(STONE, o, [1, 0, 0], Z, w, z1 - 1.0, 3.0, 1.4, group="castle", bulge=lambda u, v: .06 * fbm(u * .3, v * .3, 5))
        b.panel(STONE, o + [w, 2.6, 0], [-1, 0, 0], Z, w, z1 - 1.0, 3.0, 4.0, group="castle")
        b.panel(STONE, o + [0, 0, z1 - 1.0], [1, 0, 0], [0, 1, 0], w, 2.6, 3.0, 3.0, group="castle")
        merlons(b, (o[0], o[1] + .2), (o[0] + w, o[1] + .2), z1, 90 + int(x0), size=(1.3, .7, 1.1), gap=.95, group="castle", tile=3)
        for u in np.arange(2.6, w - 1.5, 3.4):
            for v in ((9.5, 15.5) if top < 18 else (15.5, 21.5, 26.5)):
                if v < z1 - 3 and not (abs(o[0] + u - ox) < 5 and v < 12):
                    tall_window(b, o + [u, -.02, v - 1.0], [1, 0, 0], .8, 2.2)
    for p in b.parts:
        if p["group"] == "castle":
            p["density"] = min(p["density"], .34)
    gatehouse(b, T.CASTLE[0], T.COURT[3], T.CASTLE[1] - .6, T.HIGH, 77, half=1.95, tower=2.5, height=8.6, tall=11.5, closed=True, group="keep")


def tall_window(b, at, U, w, h):
    U = unit(U)
    N = np.cross(U, Z)
    c = np.asarray(at, float) + N * .05
    a = np.linspace(0, np.pi, 7)
    q = np.concatenate([[(-w / 2, 0), (w / 2, 0)], np.c_[w / 2 * np.cos(a), h - w / 2 + w / 2 * np.sin(a)]])
    n = len(q)
    v = c + q[:, :1] * U + q[:, 1:] * Z
    f = np.array([(0, i, i + 1, i + 1) for i in range(1, n - 1)])
    b.add("glass", v, f, q / .5, q * .3, (1, 1, 1, 1), "castle", .2)
    three(b)
    for s in (-1, 1):
        b.rock(ROCK, c + U * s * (w / 2 + .10) + Z * h * .42, [.24, .22, h * .86], [U, -N, Z], 3, .03, 1.8, 3, shade(1.1), "castle", .15)
    b.rock(ROCK, c + Z * (h + .08), [w + .4, .24, .34], [U, -N, Z], 3, .03, 1.8, 4, shade(1.12), "castle", .15)
    b.rock(ROCK, c - Z * .1, [w + .5, .34, .2], [U, -N, Z], 3, .03, 1.8, 5, shade(1.12), "castle", .15)


PENNANTS = []


def pennant(b, at, color, seed):
    PENNANTS.append([*np.round(at, 2).tolist(), *color])


def side_lane(b, put):
    """서쪽 샛골목: 빨래가 널린 막다른 골목."""
    x, y0, y1 = T.LANE
    far = float(T.road_x(188.6)) - T.STREET
    z = level(x + 4, 188.6)
    b.panel(WALL2, [x, y0 - 1, z - .5], [0, 1, 0], Z, y1 - y0 + 2, 5.6, 2.0, .10, .06, "stone_wall", group="lane")
    layout.plank_door(b, [x + .08, 188.1, z], [0, 1, 0], 1.0, 2.05, 6, 8700)
    for y, U, s in ((y0 + .02, [-1, 0, 0], 1), (y1 - .02, [1, 0, 0], -1)):     # 집이 끝난 다음의 담
        e = far - 6.0
        b.panel(PLASTER, [e if s > 0 else x, y, z - .5], U, Z, e - x, 6.0, 1.9, .2, .018, "white_rough_plaster", group="lane", color=(.95, .86, .70, 1))
    rng = np.random.default_rng(87)
    for k, (xx, zz) in enumerate(((far - 3.4, 4.2), (far - 7.0, 4.6))):
        p, q = np.array([xx, y0, z + zz]), np.array([xx + .3, y1, z + zz])
        t = np.linspace(0, 1, 8)
        b.sweep("rope", p + (q - p) * t[:, None] - Z * (.25 * t * (1 - t))[:, None], .014, .014, Z, tile=.2, chamfer=.004, wob=0, group="lane", caps=False)
        for i, (c, w, h) in enumerate(((.24, .55, .9), (.52, .5, .7), (.80, .6, 1.0))):
            hanging(b, p + (q - p) * c, unit(q - p), w, h, [(.86, .82, .72), (.62, .30, .22), (.45, .55, .66)][(i + k) % 3], 8720 + i + k * 5, emblem=False)
    square.LANTERNS.clear()
    square.lantern(b, put, [x + .1, 187.9, z + 2.3], 0, .4)
    LANTERNS.extend(square.LANTERNS)


def build(props):
    for l in (SMOKES, FRONTS, HOUSES, STALLS, DOORS, FLOWERS, SOLID, LANTERNS, FIRES, BENCHES, PENNANTS):
        l.clear()
    b = Builder()
    put = props(b)
    paving(b)
    gatehouse(b, T.AXIS, *T.GATE, float(T.profile(164)), 31)
    for e in (-1, 1):
        hanging(b, [T.AXIS + e * 3.55, T.GATE[0] - .06, float(T.profile(164)) + 7.6], [1, 0, 0], .95, 3.4, CLOTHS[0], 7 + e)
    city_wall(b)
    bridge(b)
    seed = 7000
    for i, r in enumerate(rows()):
        place(b, put, *r, seed + i * 7)
    hall(b, put)
    bell_tower(b, put)
    stairs(b, put)
    fountain(b, put)
    market(b, put)
    side_lane(b, put)
    litter(b, put)
    castle(b)
    square.LANTERNS.clear()
    z = float(T.profile(164))
    for e in (-1, 1):
        square.lantern(b, put, [T.AXIS + e * 2.5, T.GATE[0] - .15, z + 3.0], -90, .55)
        square.lantern(b, put, [T.AXIS + e * 2.05, 165.6, z + 2.6], 0 if e < 0 else 180, .4)
        square.lantern(b, put, [T.CASTLE[0] + e * 2.4, T.COURT[3] - .15, T.HIGH + 2.8], -90, .55)
    LANTERNS.extend(square.LANTERNS)
    for p in b.parts:
        if p["group"] == "main":
            p["group"] = "walls"
    return b
