"""광장 둘레의 집. 크기, 재료, 층, 빛깔을 바꿔 가며 서로 다른 집을 짓는다.

건물 좌표: x = 0이 긴 앞면이고 안쪽이 -x, y는 0에서 L까지, z = 0이 땅. 용마루는 y를 따라간다.
면의 이름: F는 긴 앞면(+x), A는 y = 0 쪽 옆면(-y), B는 y = L 쪽 옆면(+y), K는 뒷면. 박공이 앞을 보는 집은 A를 광장 쪽으로 돌려 놓는다.
"""
import os
import sys
from dataclasses import dataclass, field

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../alley"))
import layout   # noqa: E402
from geo import Builder, fbm, unit   # noqa: E402
from layout import GLASS, IRON, PLANK, PLASTER, ROCK, STONE, TILE, TIMBER, WALL2, shade   # noqa: E402

Z = np.array([0, 0, 1.])


@dataclass
class House:
    name: str
    at: tuple                        # 앞면의 y = 0 모서리가 놓이는 자리
    yaw: float                       # 도
    L: float
    D: float
    seed: int
    base: str = "stone"              # stone 거친 돌, slate 납작돌, plaster 회벽
    H1: float = 2.6
    H2: float = 2.4
    jets: tuple = (.4, 0, 0)         # 2층이 F, A, B 쪽으로 튀어나온 폭
    pitch: float = 50.0
    doors: dict = field(default_factory=dict)      # 면: (왼쪽 끝, 폭, 높이)
    windows: dict = field(default_factory=dict)    # 면: [(왼쪽 끝, 폭, 아래, 위)]. 면을 마주 보고 왼쪽부터 잰다
    bays: dict = field(default_factory=dict)       # 면: 2층 기둥 사이의 폭
    lights: dict = field(default_factory=dict)     # 면: 2층에서 창이 있는 칸
    braces: dict = field(default_factory=dict)     # 면: [(칸, 모양)]
    seen: str = "FAB"                # 가까이서 보이는 면
    plaster: tuple = (1, 1, 1)
    roof: tuple = (1, 1, 1)
    shutter: tuple = (.62, .72, .66)
    chimney: tuple = (.5, .7)        # 용마루에서 뒤로, y 방향의 자리(비율)
    gable_window: str = "AB"
    opens: bool = False              # 문이 열리는 집. 문짝을 <이름>door라는 묶음으로 따로 둔다


def turned(p, at, yaw):
    c, s = np.cos(np.radians(yaw)), np.sin(np.radians(yaw))
    return np.asarray(p, float) @ np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]]).T + np.array([at[0], at[1], at[2] if len(at) > 2 else 0])


def reveal(b, o, U, w, h, depth, mat=WALL2):
    """창과 문의 구멍 안쪽 네 면."""
    U = unit(U)
    N = np.cross(U, Z)
    o = np.asarray(o, float) + N * .03
    for A, B, flip in ((o, Z * h, 0), (o + U * w, Z * h, 1), (o, U * w, 1), (o + Z * h, U * w, 0)):
        s, t = np.meshgrid(np.linspace(0, 1, 7), np.linspace(0, 1, 3))
        l = np.linalg.norm(B)
        b.grid(mat, A + s[..., None] * B - t[..., None] * N * depth, np.stack([s * l / 2 + .2, t * depth / 2], -1), np.stack([s * l, t * depth], -1), flip=not flip)


def faces(h, grow=(0, 0, 0)):
    """면마다 (왼쪽 아래 모서리, 가로 방향, 폭). grow만큼 F, A, B 쪽으로 키운다."""
    f, a, c = grow
    return {"F": ([f, -a, 0], [0, 1, 0], h.L + a + c), "A": ([-h.D, -a, 0], [1, 0, 0], h.D + f),
            "B": ([f, h.L + c, 0], [-1, 0, 0], h.D + f), "K": ([-h.D, h.L + c, 0], [0, -1, 0], h.L + a + c)}


def ground_floor(b, h, rng):
    mat, tex, tile, disp = {"stone": (WALL2, "stone_wall", 2.0, .055), "slate": (STONE, "castle_wall_slates", 2.3, .06), "plaster": (PLASTER, "white_rough_plaster", 1.9, .018)}[h.base]
    bulge = lambda u, v: .03 * fbm(u * .6, v * .7, h.seed)
    for k, (o, U, w) in faces(h).items():
        holes = []
        o, U = np.array(o, float), unit(U)
        N = np.cross(U, Z)
        if k in h.doors:
            u, dw, dh = h.doors[k]
            holes.append((u, u + dw, 0, dh))
        holes += [(u, u + ww, lo, hi) for u, ww, lo, hi in h.windows.get(k, [])]
        fine = k in h.seen
        b.panel(mat, o - Z * .4, U, Z, w, h.H1 + .4, tile, .075 if fine else .4, disp if fine else 0, tex if fine else None, bulge=bulge if fine else None,
                openings=[(p, q, r + .4 if r else 0, s + .4) for p, q, r, s in holes], uvoff=rng.random(2))
        for i, (p, q, r, s) in enumerate(holes):
            e = o + U * p + Z * r
            reveal(b, e, U, q - p, s - r, .28, mat)
            m = o + Z * (s + .09) - N * .02
            b.beam(TIMBER, m + U * (p - .2), m + U * (q + .2), .24, .2, Z, tile=.8, color=shade(.85, .1, rng), seed=h.seed + i, wob=.008)
            if k in h.doors and i == 0:
                i0 = len(b.parts)
                layout.plank_door(b, e - N * .2 + Z * .02, U, q - p, s - r - .02, max(4, round((q - p) / .17)), seed=h.seed)
                for part in b.parts[i0:] if h.opens else ():
                    part["group"] = "door"
                for t in (p, q):
                    b.beam(TIMBER, o + U * t - N * .12, o + U * t - N * .12 + Z * s, .13, .16, N, tile=.8, color=shade(.8), seed=h.seed + 7)
                b.rock(ROCK, o + U * (p + q) / 2 + N * .16 + Z * .03, [.44, q - p + .25, .18], [N, U, Z], 5, .05, 1.8, h.seed + 9)
            else:
                layout.window(b, e, U, q - p, s - r, True, True, h.seed + 20 + i * 7, .17, h.shutter)
    # 모서리의 큰 돌
    n = int((h.H1 + .2) / .355)
    for i in range(n):
        a, c = (.46, .3) if i % 2 else (.3, .46)
        for y, s, side in ((0, 1, "A"), (h.L, -1, "B")):
            if side in h.seen or "F" in h.seen:
                b.rock(ROCK, [-a / 2 + .055, y + s * (c / 2 - .055), .1 + i * .355], [a, c, .345], np.eye(3), 5, .05, 1.8, h.seed + i + int(y), shade(1.04, .1, rng))
            if side in h.seen:
                b.rock(ROCK, [-h.D + a / 2 - .055, y + s * (c / 2 - .055), .1 + i * .355], [a, c, .345], np.eye(3), 5, .05, 1.8, h.seed + 40 + i + int(y), shade(1.04, .1, rng))


def jetty(b, h, rng):
    """2층을 받치는 장선, 도리, 까치발."""
    f, a, c = h.jets
    z = h.H1
    t = np.linspace(0, 1, 6)
    if "F" in h.seen:
        for y in np.arange(.15, h.L, .55):
            b.beam(TIMBER, [-.4, y, z + .1], [f + .05, y, z + .1], .15, .19, tile=.8, seed=int(y * 100) + h.seed, color=shade(.86, .15, rng))
        b.beam(TIMBER, [-.02, 0, z - .05], [-.02, h.L, z - .05], .22, .14, tile=.8, seed=h.seed + 5)
        if f > .2:
            for y in np.linspace(.15, h.L - .15, max(3, round(h.L / 2.1))):
                b.sweep(TIMBER, np.stack([.03 + (f - .06) * t**1.7, np.full(6, y), z - .72 + .74 * t**.75], -1), .13, .13, [0, 1, 0], tile=.8, seed=int(y * 10) + h.seed, color=shade(.82))
    for y, s, j, k in ((0, -1, a, "A"), (h.L, 1, c, "B")):
        if k not in h.seen:
            continue
        if j > .05:
            for x in np.arange(-h.D + .2, -.1, .55):
                b.beam(TIMBER, [x, y - s * .4, z + .1], [x, y + s * (j + .05), z + .1], .15, .19, tile=.8, seed=int(-x * 100) + h.seed, color=shade(.86, .15, rng))
            for x in np.linspace(-h.D + .15, -.15, 4):
                b.sweep(TIMBER, np.stack([np.full(6, x), y + s * (.03 + (j - .06) * t**1.7), z - .72 + .74 * t**.75], -1), .13, .13, [1, 0, 0], tile=.8, seed=int(-x * 10) + h.seed, color=shade(.82))
        b.beam(TIMBER, [-h.D, y + s * .02, z - .05 if j > .05 else z + .08], [f if j <= .05 else 0, y + s * .02, z - .05 if j > .05 else z + .08], .2, .2, tile=.8, seed=h.seed + 6)
    under = dict(color=(.7, .7, .7, 1))
    b.panel(PLANK, [f, -a, z + .19], [-1, 0, 0], [0, 1, 0], f + h.D, h.L + a + c, 1., .8, **under)
    b.panel(PLASTER, [-.06, 0, z - .02], [0, 1, 0], Z, h.L, .24, 1.9, .3, **under)
    for y, s in ((.06, 1), (h.L - .06, -1)):
        b.panel(PLASTER, [-h.D if s > 0 else 0, y, z - .02], [s, 0, 0], Z, h.D, .24, 1.9, .3, **under)


def upper_floor(b, h, z, rng):
    for k, (o, U, w) in faces(h, h.jets).items():
        o = np.array(o, float) + Z * z
        if k not in h.seen:
            b.panel(PLASTER, o, U, Z, w, h.H2, 1.9, .5, 0)
            continue
        bays = h.bays.get(k) or [1.15] * max(3, round(w / 1.2))
        layout.timber_wall(b, o, U, w, h.H2, bays, windows=h.lights.get(k, ()), braces=h.braces.get(k, ()), seed=h.seed + ord(k), shutter=h.shutter, res=.1)


def roof(b, h, z, rng):
    f, a, c = h.jets
    LL, DD = h.L + a + c, h.D + f
    y0, y1 = -a, h.L + c
    pitch = np.radians(h.pitch)
    tan = np.tan(pitch)
    mid, rise = (f - h.D) / 2, DD / 2 * tan
    over, ov = .42, .45
    kw = dict(tile=.8, wob=.005, chamfer=.018)
    for yy, U, o, sgn, k in ((y0, [1, 0, 0], -h.D, 1, "A"), (y1, [-1, 0, 0], f, -1, "B")):
        fine = k in h.seen
        lit = fine and k in h.gable_window
        P = lambda u, v: np.array([o + U[0] * u, yy, z + v])
        N = [0, -sgn, 0]
        b.panel(PLASTER, [o, yy + .045 * sgn, z], U, Z, DD, rise, 1.9, .1 if fine else .3, .018 if fine else 0, "white_rough_plaster" if fine else None,
                openings=[(DD / 2 - .4, DD / 2 + .4, .55, 1.4)] if lit else [], uvoff=rng.random(2), keep=lambda u, v: v < rise - np.abs(u - DD / 2) * tan + .08)
        if fine:
            b.beam(TIMBER, P(0, .09), P(DD, .09), .2, .19, N, seed=h.seed, color=shade(.9), **kw)
            for q in (.18, .36, .64, .82):
                b.beam(TIMBER, P(q * DD, .15), P(q * DD, rise - abs(q - .5) * DD * tan), .17, .14, N, seed=h.seed + int(q * 100), color=shade(.92, .15, rng), **kw)
            b.beam(TIMBER, P(DD / 2, 1.55 if lit else .15), P(DD / 2, rise), .17, .14, N, seed=h.seed + 52, color=shade(.88), **kw)
            for v in (.48, 1.48, 2.4):
                half = (rise - v) / tan
                if half > .3:
                    b.beam(TIMBER, P(DD / 2 - half, v), P(DD / 2 + half, v), .15, .13, N, seed=h.seed + int(v * 10), color=shade(.9, .1, rng), **kw)
            if lit:
                layout.window(b, P(DD / 2 - .4, .55), U, .8, .85, True, False, h.seed + 61, .08)
        ey = yy - sgn * ov
        for sd in (-1, 1):
            e, r = np.array([mid + sd * (DD / 2 + over), ey, z - over * tan]), np.array([mid, ey, z + rise])
            up = np.array([sd * np.sin(pitch), 0, np.cos(pitch)])
            b.beam(PLANK, e - up * .02, r - up * .02, .04, .24, up, .8, tile=1., wob=.003, color=shade(.75), seed=h.seed + sd)
    i0 = len(b.parts)
    span, run = LL + 2 * ov, (DD / 2 + over) / np.cos(pitch)
    cp, sp = np.cos(pitch), np.sin(pitch)
    gable_front = "F" not in h.seen or "A" in h.seen or "B" in h.seen
    layout.roof_side(b, [mid + DD / 2 + over, y0 - ov, z - over * tan + .04], [0, 1, 0], [-cp, 0, sp], span, run, True, h.seed)
    layout.roof_side(b, [mid - DD / 2 - over, y0 - ov + span, z - over * tan + .04], [0, -1, 0], [cp, 0, sp], span, run, "K" in h.seen, h.seed + 1)
    for i, y in enumerate(np.arange(y0 - ov + .15, y1 + ov, .3)):
        b.rock(TILE, [mid, y, z + rise + .06 - .05 * np.sin(np.pi * (y - y0 + ov) / span)], [.26, .33, .15], np.eye(3), 4, .03, .6, h.seed + i, (*np.array([.46, .24, .15]) * rng.uniform(.7, 1.15), 1))
    for p in b.parts[i0:]:
        if p["mat"] in (TILE, "tileflat"):
            p["c"] = p["c"] * np.array([*h.roof, 1])
    for y in np.arange(y0 - ov + .3, y1 + ov, .6):
        for sd in ((1, -1) if "K" in h.seen else (1,)):
            e = np.array([mid + sd * (DD / 2 + over - .06), y, z - over * tan])
            b.beam(TIMBER, e, e + np.array([-sd * cp, 0, sp]) * .7, .09, .12, [sd * sp, 0, cp], tile=.8, seed=int(y * 50) + h.seed, color=shade(.8, .1, rng))
    # 굴뚝
    cx, cy, w = mid - h.chimney[0], y0 + LL * h.chimney[1], .8
    cz = z + rise - h.chimney[0] * tan - .7
    top = z + rise + .95 - cz
    for U, o in (([1, 0, 0], [cx - w / 2, cy - w / 2]), ([0, 1, 0], [cx + w / 2, cy - w / 2]), ([-1, 0, 0], [cx + w / 2, cy + w / 2]), ([0, -1, 0], [cx - w / 2, cy + w / 2])):
        b.panel(WALL2, [*o, cz], U, Z, w, top, 1.6, .09, .05, "stone_wall")
    for i, (dx, dy) in enumerate(((-.25, -.25), (.25, -.25), (.25, .25), (-.25, .25))):
        b.rock(ROCK, [cx + dx, cy + dy, cz + top + .02], [.54, .54, .16], np.eye(3), 5, .08, 1.5, h.seed + 80 + i)
    return turned([cx, cy, cz + top + .1], h.at, h.yaw)


def build(b, h):
    """집을 지어 b에 더하고, 연기가 나올 굴뚝 끝의 자리를 돌려준다."""
    rng = np.random.default_rng(h.seed)
    c = Builder()
    ground_floor(c, h, rng)
    if h.H2:                         # 0이면 단층집
        jetty(c, h, rng)
        upper_floor(c, h, h.H1 + .2, rng)
    smoke = roof(c, h, h.H1 + .2 + h.H2, rng)
    for p in c.parts:
        if p["mat"] == PLASTER:
            p["c"] = p["c"] * np.array([*h.plaster, 1])
        p["v"] = turned(p["v"], h.at, h.yaw)
        p["group"] = h.name + ("door" if p["group"] == "door" else "")
    b.parts += c.parts
    return smoke


def footprint(h, margin=0.0):
    """집이 차지하는 네모의 네 귀퉁이(광장 좌표)."""
    m = margin
    return turned([[m, -m, 0], [m, h.L + m, 0], [-h.D - m, h.L + m, 0], [-h.D - m, -m, 0]], h.at, h.yaw)[:, :2]
