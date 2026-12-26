"""아랫마을의 배치: 광장 동쪽의 널문 밖, 사람들이 사는 집과 대장간과 밭. 골목과 같은 좌표를 쓴다(+y가 골목 쪽, 게임에서는 z = -y).

널문을 나선 흙길이 집 사이를 지나 마당(YARD)에서 넓어지고, 농가와 헛간을 지나 밀밭에서 끝난다. 동쪽으로 갈수록 땅이 낮아진다.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, p) for p in ("../bakery", "../square", "../alley")]
from cottage import House, Z, build as build_house, footprint, roof, turned   # noqa: E402
import layout   # noqa: E402
import square   # noqa: E402
from geo import Builder, fbm, unit   # noqa: E402
from layout import IRON, PLANK, ROCK, STONE, TIMBER, WALL2, shade   # noqa: E402
from nature import land_height   # noqa: E402
from room import lathe   # noqa: E402

LANE = np.array([(11.6, -20.1), (15, -20.1), (18, -20.3), (23, -21.6), (29, -24.2), (35, -26), (42, -26.2), (50, -25.4), (58, -25.6), (66, -27)], float)
HALF = 1.45
YARD = (35.6, -25.4, 4.6)                                   # 마당의 가운데와 반지름
TREE = (40.0, -28.7)
CORE = (17.4, 66.0, -47.0, -7.0)                            # 구운 빛을 받는 땅
OUTER = (13.0, 92.0, -70.0, 20.0)                           # 새로 까는 땅
WHEAT = (64.5, 82.0, -36.0, -13.0)
CABBAGE = (50.0, 62.0, -42.5, -31.0)
SMITHY = (39.0, -21.9, -88)                                 # 대장간 앞면의 서쪽 모서리와 각도
SMITHY_L, SMITHY_D, SMITHY_H = 5.2, 4.6, 2.75
BARN = (57.4, -21.2, -91)

WHEATY, CREAM, ROSE, SAGE, SMOKE, CLAY_ = (1.12, .98, .72), (1.05, 1.02, .94), (1.08, .84, .70), (.88, .95, .80), (.90, .91, .92), (1.0, .80, .62)


def ground_at(x, y):
    """마을 쪽은 광장과 높이를 맞추고, 동쪽으로 완만하게 내려간다. 가장자리는 원래 들판으로 이어진다."""
    x, y = np.asarray(x, float), np.asarray(y, float)
    t = np.clip((x - 22) / 40, 0, 1)
    mine = .07 - 1.0 * t * t * (3 - 2 * t) + .10 * fbm(x * .11, y * .11, 301, 3) * np.clip((x - 17) / 5, 0, 1)
    d, _ = lane_at(x, y)
    mine = mine - .05 * np.clip(1.6 - d, 0, 1) * np.clip((x - 17) / 3, 0, 1)
    out = np.maximum(np.maximum(CORE[0] - x, x - 84), np.maximum(CORE[2] - 3 - y, y - CORE[3] - 3))
    k = np.clip(out / 9, 0, 1)
    k = np.where((x < CORE[0] + 1) & (np.abs(y + 20.1) < 4), 0, k)
    return mine * (1 - k) + (land_height(x, y) + .03) * k


def lane_at(x, y):
    """길 가운데 선까지의 거리와, 길을 따라 온 거리(0~1)."""
    x, y = np.asarray(x, float), np.asarray(y, float)
    best, along = np.full(np.broadcast(x, y).shape, 1e9), np.zeros(np.broadcast(x, y).shape)
    n = len(LANE) - 1
    for i, (a, c) in enumerate(zip(LANE[:-1], LANE[1:])):
        e = c - a
        t = np.clip(((x - a[0]) * e[0] + (y - a[1]) * e[1]) / (e @ e), 0, 1)
        d = np.hypot(x - a[0] - e[0] * t, y - a[1] - e[1] * t)
        along = np.where(d < best, (i + t) / n, along)
        best = np.minimum(best, d)
    return best, along


def inside(c, x, y, margin=0.0):
    """네모 바깥으로 얼마나 떨어졌나를 보고, margin보다 가까우면 참."""
    e = np.roll(c, -1, 0) - c
    area = sum(c[i][0] * c[(i + 1) % 4][1] - c[(i + 1) % 4][0] * c[i][1] for i in range(4))
    s = np.sign(area)
    keep = np.ones(np.shape(x), bool)
    for p, q in zip(c, e):
        keep &= s * (q[0] * (y - p[1]) - q[1] * (x - p[0])) / np.hypot(*q) > -margin
    return keep


def dirt_at(x, y):
    """풀이 벗겨진 정도 0~1: 길, 마당, 문 앞, 대장간 바닥, 헛간 앞."""
    d, _ = lane_at(x, y)
    rag = .55 * fbm(x * .7, y * .7, 311) + .3 * fbm(x * 2.1, y * 2.1, 312, 2)
    k = np.clip((HALF + .35 - d + rag) / .55, 0, 1)
    k = np.maximum(k, np.clip((YARD[2] - np.hypot(x - YARD[0], (y - YARD[1]) * 1.15) + rag * 1.6) / .9, 0, 1))
    for h in HOUSES:
        for side in h.doors:
            p = door_at(h, .9)
            k = np.maximum(k, np.clip((1.5 - np.hypot(x - p[0], y - p[1]) + rag) / .6, 0, 1))
    c = smithy_box(.9)
    k = np.maximum(k, inside(c, x, y, .4 + rag) * 1.0)
    k = np.maximum(k, np.clip((3.4 - np.hypot(x - BARN[0] - 2.6, y - BARN[1] + 1.4) + rag * 1.5) / 1.0, 0, 1))
    k = np.maximum(k, np.clip((1.3 - np.hypot(x - TREE[0], y - TREE[1]) + rag) / .6, 0, 1) * .8)
    return k


def field_at(x, y):
    """갈아 놓은 밭이면 1."""
    e = lambda f: np.clip(np.minimum(np.minimum(x - f[0], f[1] - x), np.minimum(y - f[2], f[3] - y)) / .5 + .5, 0, 1)
    return np.maximum(e(CABBAGE), e(WHEAT))


def level(x, y):
    return float(ground_at(x, y))


def _house(name, at, *a, **k):
    h = House(name, at, *a, **k)
    middle = footprint(h).mean(0)
    front = turned([.6, h.L / 2, 0], h.at, h.yaw)
    h.at = (at[0], at[1], round(max(level(*front[:2]), level(*middle)) - .02, 3))
    return h


HOUSES = [
    # 노부부의 집: 낮은 단층집
    _house("n1", (19.6, -18.0), -103, 6.8, 5.4, 2100, base="stone", H1=2.62, H2=0, jets=(0, 0, 0), pitch=52, seen="FAB", opens=True,
           doors={"F": (3.0, 1.0, 2.05)}, windows={"F": [(1.0, 1.15, .95, 1.9), (4.8, 1.1, .95, 1.9)], "A": [(2.1, .95, 1.0, 1.85)]},
           plaster=WHEATY, roof=(1.05, .92, .74), shutter=(.36, .46, .58), chimney=(1.3, .74)),
    # 목수네
    _house("s1", (28.0, -26.6), 74, 7.6, 5.6, 2200, base="slate", H1=2.5, H2=2.15, jets=(.35, 0, 0), pitch=48, seen="FAB",
           doors={"F": (2.2, 1.05, 2.05)}, windows={"F": [(.6, .95, .95, 1.9), (4.6, 1.15, .95, 1.9)], "B": [(2.1, 1.0, 1.0, 1.85)], "A": [(2.1, 1.0, 1.0, 1.85)]},
           bays={"F": [1.05, 1.1, 1.05, 1.2, 1.05, 1.1, 1.05], "A": [1.12] * 5, "B": [1.12] * 5}, lights={"F": (1, 3, 5), "A": (2,), "B": (2,)},
           braces={"F": [(0, "\\"), (2, "x"), (4, "x"), (6, "/")], "A": [(0, "\\"), (4, "/")], "B": [(0, "\\"), (4, "/")]},
           plaster=CREAM, roof=(.86, .88, .98), shutter=(.62, .46, .24), chimney=(1.0, .3)),
    # 대장장이네
    _house("n2", (30.2, -19.9), -98, 7.4, 5.7, 2300, base="stone", H1=2.62, H2=2.2, jets=(.38, 0, 0), pitch=50, seen="FAB", opens=True,
           doors={"F": (4.2, 1.05, 2.05)}, windows={"F": [(.8, 1.15, .95, 1.9), (2.4, 1.15, .95, 1.9), (5.8, 1.0, .95, 1.9)], "A": [(2.3, 1.0, 1.0, 1.85)]},
           bays={"F": [1.0, 1.1, 1.05, 1.1, 1.05, 1.1, 1.0], "A": [1.14] * 5, "B": [1.14] * 5}, lights={"F": (1, 3, 5), "A": (2,), "B": (1, 3)},
           braces={"F": [(0, "\\"), (2, "x"), (4, "x"), (6, "/")], "A": [(0, "\\"), (4, "/")], "B": [(0, "\\"), (2, "x"), (4, "/")]},
           plaster=ROSE, roof=(.98, .82, .70), shutter=(.30, .36, .30), chimney=(1.5, .28)),
    # 농가: 길고 낮은 단층집
    _house("n3", (46.6, -21.7), -88, 8.6, 6.0, 2400, base="slate", H1=2.65, H2=0, jets=(0, 0, 0), pitch=51, seen="FAB", opens=True,
           doors={"F": (3.4, 1.1, 2.08)}, windows={"F": [(1.2, 1.15, .95, 1.9), (5.2, 1.1, .95, 1.9), (6.9, 1.0, .95, 1.9)], "B": [(2.3, 1.0, 1.0, 1.85)], "A": [(2.4, .95, 1.0, 1.85)]},
           plaster=CLAY_, roof=(1.12, .98, .72), shutter=(.58, .24, .17), chimney=(1.4, .3)),
    # 빨래하는 집
    _house("s2", (38.0, -31.6), 85, 7.0, 5.4, 2500, base="plaster", H1=2.55, H2=2.1, jets=(0, 0, 0), pitch=53, seen="FAB",
           doors={"F": (4.3, 1.0, 2.05)}, windows={"F": [(.8, 1.1, .95, 1.9), (2.5, 1.1, .95, 1.9)], "A": [(2.0, 1.0, 1.0, 1.85)], "B": [(2.0, 1.0, 1.0, 1.85)]},
           bays={"F": [1.0] * 7, "A": [1.08] * 5, "B": [1.08] * 5}, lights={"F": (1, 4), "A": (2,), "B": (2,)}, braces={"F": [(0, "\\"), (3, "x"), (6, "/")], "A": [(0, "\\"), (4, "/")], "B": [(0, "\\"), (4, "/")]},
           plaster=SAGE, roof=(.76, .80, .92), shutter=(.70, .62, .46), chimney=(.8, .65)),
    # 남매의 집: 가장 작은 집
    _house("s3", (47.4, -30.0), 92, 6.0, 5.0, 2600, base="stone", H1=2.5, H2=0, jets=(0, 0, 0), pitch=55, seen="FAB",
           doors={"F": (2.0, 1.0, 2.0)}, windows={"F": [(.5, .95, .95, 1.8), (3.9, 1.1, .95, 1.8)], "A": [(1.9, .95, 1.0, 1.8)], "B": [(1.9, .95, 1.0, 1.8)]},
           plaster=SMOKE, roof=(.92, .74, .62), shutter=(.28, .42, .46), chimney=(1.1, .5)),
]
LANTERNS = []
SMOKES = []


def door_at(h, out=0.0):
    """집의 문 앞자리."""
    u, w, _ = h.doors["F"]
    return turned([out, u + w / 2, 0], h.at, h.yaw)


def smithy_box(margin=0.0):
    m = margin
    return turned([[m, -m * .3, 0], [m, SMITHY_L + m * .3, 0], [-SMITHY_D, SMITHY_L, 0], [-SMITHY_D, 0, 0]], SMITHY[:2], SMITHY[2])[:, :2]


def barn_box(margin=0.0):
    m = margin
    return turned([[m, -m, 0], [m, 5.4 + m, 0], [-5.2 - m, 5.4 + m, 0], [-5.2 - m, -m, 0]], BARN[:2], BARN[2])[:, :2]


def moved(b, i0, at, yaw, group=None):
    z = at[2] if len(at) > 2 else level(at[0], at[1])
    for p in b.parts[i0:]:
        p["v"] = turned(p["v"], (at[0], at[1], z), yaw)
        if group:
            p["group"] = group


def smithy(b, put):
    """앞이 트인 대장간. 자기 좌표에서 앞이 +x, 폭은 y."""
    i0 = len(b.parts)
    L, D, H = SMITHY_L, SMITHY_D, SMITHY_H
    rng = np.random.default_rng(81)
    kw = dict(tile=.8, wob=.005, chamfer=.018, group="smithy")
    bulge = lambda u, v: .03 * fbm(u * .6, v * .7, 82)
    for o, U, w in (([-D, L, -.3], [0, -1, 0], L), ([-D, 0, -.3], [1, 0, 0], D - .5), ([-.5, L, -.3], [-1, 0, 0], D - .5)):    # 바깥
        b.panel(WALL2, o, U, Z, w, H + .3, 2.0, .09, .055, "stone_wall", bulge=bulge, uvoff=rng.random(2), group="smithy")
    soot = (.62, .57, .53, 1)
    for o, U, w in (([-D + .34, 0, -.1], [0, 1, 0], L), ([-.5, .34, -.1], [-1, 0, 0], D - .5), ([-D, L - .34, -.1], [1, 0, 0], D - .5)):    # 안
        b.panel(WALL2, o, U, Z, w, H + .1, 2.0, .10, .05, "stone_wall", uvoff=rng.random(2), color=soot, group="smithy")
    for y in (0, L - .34):
        b.panel(WALL2, [-.5, y, -.3], [0, 1, 0], Z, .34, H + .3, 2.0, .12, .03, "stone_wall", group="smithy")
        for i in range(8):
            a, c = ((.34, .44), (.46, .38))[i % 2]
            b.rock(ROCK, [-.5 - a / 2 + .05, y + .17, .1 + i * .35], [a, c, .34], np.eye(3), 5, .05, 1.8, 830 + i + int(y), shade(1.02, .1, rng), "smithy")
    for y in (.12, L * .5, L - .12):         # 앞을 받치는 기둥
        b.beam(TIMBER, [-.14, y, -.1], [-.14, y, H], .20, .20, [1, 0, 0], seed=int(y * 10) + 840, color=shade(.95), **kw)
        for s in (-1, 1):
            if .2 < y + s * .7 < L - .2:
                t = np.linspace(0, 1, 6)
                b.sweep(TIMBER, np.stack([np.full(6, -.14), y + s * .70 * t, H - .82 + .74 * t ** .7], -1), .12, .12, [1, 0, 0], seed=int(y * 9) + s, color=shade(.88), **kw)
        b.rock(ROCK, [-.14, y, .02], [.36, .36, .20], np.eye(3), 5, .06, 1.8, 846 + int(y), shade(1.0), "smithy")
    b.beam(TIMBER, [-.14, -.1, H + .06], [-.14, L + .1, H + .06], .22, .24, Z, seed=850, color=shade(.9), **kw)
    b.beam(TIMBER, [-D + .17, -.1, H + .06], [-D + .17, L + .1, H + .06], .22, .22, Z, seed=851, color=shade(.9), **kw)
    for y in np.linspace(.17, L - .17, 5):
        b.beam(TIMBER, [-D, y, H + .10], [.1, y, H + .10], .15, .18, Z, seed=int(y * 30) + 852, color=shade(.85, .1, rng), **kw)
    h = House("smithy", (0, 0), 0, L, D, 860, seen="FAB", jets=(0, 0, 0), pitch=44, gable_window="", plaster=(.8, .75, .68), chimney=(1.3, .24), roof=(.80, .74, .72))
    j0 = len(b.parts)
    smoke = roof(b, h, H + .16, rng)
    for p in b.parts[j0:]:
        if p["mat"] == layout.PLASTER:
            p["c"] = p["c"] * np.array([*h.plaster, 1])
    # 화로: 돌로 쌓은 단, 숯불, 굴뚝으로 모이는 갓
    fx, fy, fz = -D + .95, 1.25, .82
    for k, (o, U, w) in enumerate((([fx + .52, fy - .75, -.1], [0, 1, 0], 1.5), ([fx - .62, fy - .75, -.1], [1, 0, 0], 1.14), ([fx + .52, fy + .75, -.1], [-1, 0, 0], 1.14))):
        b.panel(WALL2, o, U, Z, w, fz + .1, 1.7, .06, .05, "stone_wall", uvoff=(k * .3, .2), color=(.82, .76, .72, 1), group="smithy")
    for i in range(4):
        for j in range(5):
            r = np.hypot(i - 1.5, (j - 2) * .8)
            if r > 1.2:
                b.rock(ROCK, [fx - .43 + i * .29, fy - .60 + j * .30, fz], [.29, .30, .13], np.eye(3), 4, .06, 1.6, 870 + i * 5 + j, shade(.72, .12, rng), "smithy")
    b.panel("dark", [fx - .5, fy - .6, fz - .03], [1, 0, 0], [0, 1, 0], 1.0, 1.2, 1, .5, group="smithy")
    for i in range(46):
        r, a, s = .30 * rng.random() ** .6, rng.random() * 6.28, rng.uniform(.05, .10)
        b.rock("ember", [fx - .02 + np.cos(a) * r, fy + np.sin(a) * r * 1.1, fz + .02 + .05 * (1 - r / .3) * rng.random()], [s, s * rng.uniform(.7, 1.2), s * .8], np.eye(3), 3, .16, .5, 880 + i, group="smithy", density=.5)
    for (o, W0, D0, z0), (W1, D1, z1) in ((([fx - .05, fy], 1.5, 1.15, 1.78), (.62, .60, H + .9)),):
        ring = lambda w, d, z: np.array([(o[0] + d / 2, o[1] - w / 2, z), (o[0] + d / 2, o[1] + w / 2, z), (o[0] - d / 2, o[1] + w / 2, z), (o[0] - d / 2, o[1] - w / 2, z)])
        lo, hi = ring(W0, D0, z0), ring(W1, D1, z1)
        for i in range(4):
            j = (i + 1) % 4
            u, v = np.meshgrid(np.linspace(0, 1, 14), np.linspace(0, 1, 14))
            P = (lo[i] * (1 - u[..., None]) + lo[j] * u[..., None]) * (1 - v[..., None]) + (hi[i] * (1 - u[..., None]) + hi[j] * u[..., None]) * v[..., None]
            N = unit(np.cross(lo[j] - lo[i], hi[i] - lo[i]))
            P = P + (.018 * fbm(u * 3 + i, v * 3, 91))[..., None] * N
            uv = np.stack([u * 1.0 + i * .3, v * .9], -1)
            b.grid(layout.PLASTER, P, uv, uv * 1.6, (.60, .54, .48, 1), group="smithy")
            b.grid("dark", P - N * .03, uv, uv * .5, flip=True, group="smithy")
            b.beam(TIMBER, lo[i], lo[j], .12, .12, Z, seed=895 + i, color=shade(.8), **kw)
        for s in (-1, 1):
            b.beam(IRON, [fx + .50, fy + s * .70, fz], [fx + .50, fy + s * .70, z0], .05, .05, [1, 0, 0], tile=.5, chamfer=.008, wob=.002, group="smithy")
    # 풀무: 나무 널 두 장 사이의 가죽 주름
    bx, by, bz = fx - .05, fy + 1.62, fz + .16
    for k, z in enumerate((-.02, .34)):
        for j in range(3):
            b.beam(PLANK, [bx - .24 + j * .24, by - .62 + (.14 if j != 1 else 0), bz + z * .5], [bx - .24 + j * .24, by + .60, bz + z + (.10 if k else -.06)], .235, .035, Z, tile=1., wob=.002, chamfer=.008, seed=900 + j + k * 5, color=shade((1.2, 1.0, .82)), group="smithy")
    t, a = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 13))
    for s in (-1, 1):
        fold = .05 * np.abs(np.sin(a * np.pi * 3))
        P = np.stack([bx + s * (.34 - fold), by - .45 + t * 1.02, bz + (a - .02) * (.10 + .34 * t) - .03 * t], -1)
        b.grid("sack", P, np.stack([t, a * .6], -1), np.stack([t, a * .5], -1), (.42, .26, .17, 1), group="smithy", flip=s < 0)
    P = np.stack([bx + (t - .5) * .68, by + .57 - .05 * np.abs(np.sin(a * np.pi * 3)), bz - .05 + a * .44], -1)
    b.grid("sack", P, np.stack([t, a * .6], -1), np.stack([t, a * .5], -1), (.42, .26, .17, 1), group="smithy", flip=True)
    lathe(b, IRON, [bx, by - .55, bz + .05], [(.055, 0), (.03, .42), (.0, .42)], (0, -1, 0), 10, .5, group="smithy")
    for x, z1 in ((bx - .3, .1), (bx + .3, .1)):
        for y in (by - .35, by + .45):
            b.beam(TIMBER, [x, y, -.05], [x, y, bz - .02], .08, .08, [1, 0, 0], seed=int(y * 20) + 910, color=shade(1.0), **kw)
    # 모루와 나무 그루터기
    ax, ay = -1.75, 2.35
    lathe(b, "bark_block", [ax, ay, -.05], [(.27, 0), (.25, .2), (.245, .52), (.0, .53)], n=18, tile=.6, group="smithy", color=(1.0, .82, .64, 1))
    prof = [([ax, ay, .50], [.30, .22, .06]), ([ax, ay, .57], [.18, .13, .12]), ([ax, ay, .69], [.42, .15, .13])]
    for i, (c, s) in enumerate(prof):
        b.rock("steel", c, s, np.eye(3), 5, .02, .5, 920 + i, group="smithy")
    lathe(b, "steel", [ax + .19, ay, .695], [(.062, 0), (.055, .08), (.03, .20), (.004, .27)], (1, 0, .10), 12, .5, group="smithy")
    # 작업대와 연장
    wy = L - .34
    for i in range(3):
        b.beam(PLANK, [-3.1, wy - .16 - i * .20, .86], [-1.0, wy - .16 - i * .20, .86], .195, .06, Z, tile=1., wob=.002, chamfer=.008, seed=930 + i, color=shade((1.2, 1.02, .84), .1, rng), group="smithy")
    for x in (-3.0, -1.1):
        for y in (wy - .14, wy - .58):
            b.beam(TIMBER, [x, y, -.05], [x, y, .84], .09, .09, [1, 0, 0], seed=int(-x * 20 + y), color=shade(1.0), **kw)
    hammer(b, [-1.62, wy - .35, .915], 2.4, "smithy")
    hammer(b, [ax - .02, ay - .02, .80], .7, "smithy")
    tongs(b, [-2.35, wy - .33, .90], .3, "smithy")
    b.beam(TIMBER, [-3.6, wy - .02, 1.62], [-.8, wy - .02, 1.62], .06, .10, Z, seed=940, color=shade(1.0), **kw)
    for i, x in enumerate(np.linspace(-3.3, -1.1, 7)):                      # 벽에 건 말굽과 낫, 집게
        c = np.array([x, wy - .08, 1.50])
        if i % 2 == 0:
            t = np.linspace(-.6, np.pi + .6, 15)
            b.sweep("steel", np.stack([c[0] + .062 * np.cos(t), np.full(15, c[1]), c[2] - .02 - .075 * np.sin(t)], -1), .022, .010, [0, 1, 0], tile=.5, chamfer=.002, wob=0, group="smithy")
        else:
            t = np.linspace(0, 2.2, 12)
            b.sweep("steel", np.stack([c[0] - .02 + .16 * np.sin(t), np.full(12, c[1]), c[2] - .22 - .14 * (1 - np.cos(t))], -1), .028, .008, [0, 1, 0], tile=.5, chamfer=.002, wob=0, taper=np.linspace(1, .25, 12), group="smithy")
            b.beam(TIMBER, [c[0] - .02, c[1], c[2] - .22], [c[0] - .02, c[1], c[2] - .02], .028, .028, [0, 1, 0], seed=i, color=shade(1.5), tile=.5, chamfer=.008, wob=.001, group="smithy")
    # 숫돌
    gx, gy = -.95, .95
    lathe(b, "rock", [gx, gy - .055, .62], [(.0, 0), (.27, 0), (.285, .015), (.285, .095), (.27, .11), (.0, .11)], (0, 1, 0), 26, .8, (1.25, 1.2, 1.1, 1), "smithy")
    for s in (-1, 1):
        for x in (-.32, .32):
            b.beam(TIMBER, [gx + x, gy + s * .17, -.05], [gx + x * .55, gy + s * .13, .66], .07, .07, [0, 1, 0], seed=950 + s, color=shade(1.15), **kw)
        b.beam(TIMBER, [gx - .40, gy + s * .14, .56], [gx + .40, gy + s * .14, .56], .06, .07, Z, seed=953 + s, color=shade(1.15), **kw)
    b.beam(IRON, [gx, gy - .30, .62], [gx, gy + .34, .62], .025, .025, Z, tile=.5, chamfer=.004, wob=0, group="smithy")
    b.beam(IRON, [gx, gy + .34, .62], [gx + .02, gy + .34, .42], .02, .02, [0, 1, 0], tile=.5, chamfer=.004, wob=0, group="smithy")
    P = lambda n, x, y, a, s=1.0, z=-.02: put(n, [x, y, z], a, s, group="smithy")
    P("wine_barrel_01", -2.15, 1.35, .4, .82)
    P("wooden_bucket_01", -1.25, 3.05, 1.0, .95)
    P("wooden_crate_01", -3.55, 4.35, .1, 1.0)
    for i in range(34):                                                    # 숯 더미
        r, a = .36 * rng.random() ** .5, rng.random() * 6.28
        s = rng.uniform(.06, .13)
        b.rock("dark", [-3.75 + np.cos(a) * r, 3.35 + np.sin(a) * r, .03 + .22 * (1 - r / .38) * rng.random()], [s, s * .8, s * .7], turn(rng.random() * 6), 3, .18, .5, 960 + i, (4, 4, 4, 1), "smithy", .5)
    square.lantern(b, put, np.array([-.03, L * .5, 2.05]), 0, .42, "smithy")
    z = level(*turned([-1, L / 2, 0], SMITHY[:2], SMITHY[2])[:2])
    moved(b, i0, (*SMITHY[:2], z), SMITHY[2])
    LANTERNS[-1] = turned(LANTERNS[-1], (*SMITHY[:2], z), SMITHY[2]).round(3).tolist()
    SMOKES.append(turned(smoke, (*SMITHY[:2], z), SMITHY[2]))
    return turned([fx, fy, fz + .1], (*SMITHY[:2], z), SMITHY[2])


def turn(a):
    return np.array([[np.cos(a), np.sin(a), 0], [-np.sin(a), np.cos(a), 0], [0, 0, 1]])


def hammer(b, at, yaw, group):
    i0 = len(b.parts)
    b.beam(TIMBER, [-.18, 0, .02], [.14, 0, .02], .03, .026, Z, tile=.5, chamfer=.008, wob=.001, color=shade(1.6), group=group)
    b.rock("steel", [.14, 0, .025], [.05, .13, .052], np.eye(3), 4, .02, .5, 7, group=group)
    for p in b.parts[i0:]:
        p["v"] = turned(p["v"], at, np.degrees(yaw))


def tongs(b, at, yaw, group):
    i0 = len(b.parts)
    t = np.linspace(0, 1, 12)
    for s in (-1, 1):
        y = s * (.035 * np.cos(t * 3.4) * (1 - .3 * t) + .004)
        b.sweep("steel", np.stack([t * .52 - .26, y, np.full(12, .01 + .008 * s)], -1), .015, .012, Z, tile=.5, chamfer=.003, wob=0, group=group)
    for p in b.parts[i0:]:
        p["v"] = turned(p["v"], at, np.degrees(yaw))


def barn(b, put):
    """널빤지로 지은 헛간. 두 짝 문이 앞에 있다."""
    i0 = len(b.parts)
    L, D, H = 5.4, 5.2, 2.6
    rng = np.random.default_rng(71)
    kw = dict(tile=.8, wob=.005, chamfer=.016, group="barn")
    h = House("barn", (0, 0), 0, L, D, 1700, seen="FAB", jets=(0, 0, 0), pitch=42, gable_window="", roof=(1.15, 1.02, .78), chimney=(0, .5))
    for o, U, w, gap in (([0, 0], [0, 1, 0], L, (1.5, 3.9)), ([-D, 0], [1, 0, 0], D, None), ([0, L], [-1, 0, 0], D, None), ([-D, L], [0, -1, 0], L, None)):
        U, N = np.array(U, float), np.cross(U, Z)
        o = np.array([*o, 0.])
        x = 0
        k = 0
        while x < w - .02:
            a = min(rng.uniform(.17, .25), w - x)
            if not (gap and gap[0] - .02 < x + a / 2 < gap[1] + .02):
                b.beam(PLANK, o + U * (x + a / 2) + Z * -.05, o + U * (x + a / 2) + Z * H, a * .97, .035, N, .9, tile=1., wob=.002, chamfer=.006, seed=1710 + k, color=shade((.86, .76, .66), .2, rng), group="barn")
            x += a
            k += 1
        for e in (0, w):
            b.beam(TIMBER, o + U * e - Z * .1, o + U * e + Z * H, .20, .20, N, seed=1760 + k, color=shade(.9), **kw)
        b.beam(TIMBER, o - Z * .02, o + U * w - Z * .02, .16, .18, Z, seed=1770 + k, color=shade(.85), **kw)
        b.beam(TIMBER, o + Z * H, o + U * w + Z * H, .18, .20, Z, seed=1780 + k, color=shade(.85), **kw)
    for y in (1.44, 3.96):
        b.beam(TIMBER, [.02, y, 0], [.02, y, H], .14, .14, [1, 0, 0], seed=int(y * 9), color=shade(.85), **kw)
    for s, y in ((0, 1.5), (1, 2.71)):
        layout.plank_door(b, [.03, y, .05], [0, 1, 0], 1.19, 2.28, 6, 1790 + s)
        b.beam(PLANK, [.09, y + .1, .40 if s else 1.95], [.09, y + 1.09, 1.95 if s else .40], .03, .10, Z, tile=1., wob=.001, chamfer=.005, seed=1795 + s, color=shade(.9), group="barn")
    j0 = len(b.parts)
    roof(b, h, H + .05, rng)
    # 굴뚝은 빼고 박공을 널로 덮는다
    chimney = [p for p in b.parts[j0:] if p["mat"] in (WALL2, ROCK)]
    b.parts = [p for p in b.parts if not any(p is c for c in chimney)]
    for p in b.parts[j0:]:
        if p["mat"] == layout.PLASTER:
            p["mat"], p["uv"], p["c"] = PLANK, p["uv"][:, ::-1] * 1.9, p["c"] * np.array([.80, .70, .60, 1])
    haystack(b, [1.5, 6.6, 0], 1.0, 1)
    moved(b, i0, BARN[:2], BARN[2], "barn")


def haystack(b, at, size, seed):
    """장대를 세우고 쌓은 건초 더미."""
    a, t = np.meshgrid(np.linspace(0, 2 * np.pi, 37), np.linspace(0, 1, 17))
    r = np.interp(t, [0, .18, .5, .8, 1], [1.05, 1.15, .92, .42, .05]) * size
    n = 1 + .10 * fbm(np.cos(a) * 2 + 3, np.sin(a) * 2 + t * 3, seed) + .05 * fbm(np.cos(a) * 9, t * 14 + np.sin(a) * 9, seed + 1, 2)
    P = np.stack([at[0] + r * n * np.cos(a), at[1] + r * n * np.sin(a), at[2] - .05 + t * 2.1 * size], -1)
    b.grid("straw", P, np.stack([a / np.pi * 1.6, t * 1.6], -1), np.stack([a, t * 2], -1) * .9, group="barn")
    b.beam(TIMBER, [at[0], at[1], 1.6 * size], [at[0] + .03, at[1], 2.55 * size], .06, .06, [1, 0, 0], tile=.6, color=shade(1.2), group="barn")


def fence(b, points, seed, high=1.0, gaps=()):
    """말뚝 사이에 가로대를 걸친 울타리."""
    rng = np.random.default_rng(seed)
    pts = np.array(points, float)
    k = 0
    for i, (p, q) in enumerate(zip(pts[:-1], pts[1:])):
        w = np.linalg.norm(q - p)
        n = max(1, round(w / 1.9))
        posts = [p + (q - p) * j / n for j in range(n + 1)]
        for j, e in enumerate(posts):
            z = level(*e)
            if j < n or i == len(pts) - 2:
                b.beam(TIMBER, [*e, z - .2], [e[0] + rng.normal(0, .03), e[1] + rng.normal(0, .03), z + high + rng.uniform(-.05, .10)], .10, .09, [1, 0, 0], tile=.7, wob=.007, chamfer=.022, seed=seed + k, color=shade((1.5, 1.35, 1.15), .2, rng), group="fence")
            if j < n and (i, j) not in gaps:
                f = posts[j + 1]
                for r in (.38, .78):
                    b.beam(TIMBER, [*(e - (f - e) * .04), level(*e) + r * high + rng.normal(0, .03)], [*(f + (f - e) * .04), level(*f) + r * high + rng.normal(0, .03)], .045, .085, Z, seg=.7, tile=.7, wob=.006, chamfer=.014, seed=seed + 100 + k, color=shade((1.45, 1.3, 1.1), .2, rng), group="fence")
                    k += 1
            k += 1


def trough(b, put):
    """마당의 빨래터: 돌로 짠 긴 물통과 빨래판."""
    x, y, a = 33.0, -28.3, np.radians(-14)
    i0 = len(b.parts)
    rng = np.random.default_rng(61)
    W, L, H = .95, 2.5, .62
    for s in (-1, 1):
        for i in range(5):
            b.rock(ROCK, [s * (W / 2 - .06), -L / 2 + L / 5 * (i + .5), H / 2 - .06], [.17, L / 5 * .985, H + .1], np.eye(3), 6, .05, 1.6, 610 + i + s, shade(1.0, .12, rng), "props")
        for i in range(2):
            b.rock(ROCK, [(i - .5) * W * .42, s * (L / 2 - .06), H / 2 - .06], [W * .42, .17, H + .08], np.eye(3), 6, .05, 1.6, 620 + i + s, shade(1.0, .12, rng), "props")
    b.panel("water", [-W / 2 + .1, -L / 2 + .1, H - .13], [1, 0, 0], [0, 1, 0], W - .2, L - .2, 1, .3, group="props")
    for i in range(4):
        b.beam(PLANK, [W / 2 + .04 - .02 * i, -.55 + i * .1, H - .02 + 0], [W / 2 - .42, -.55 + i * .1, H - .30], .095, .025, [0, 0, 1], tile=1., wob=.001, chamfer=.005, seed=630 + i, color=shade(1.2), group="props")
    b.rock("linen", [W / 2 - .05, .35, H + .04], [.34, .42, .10], turn(.3), 8, .22, .5, 640, (.95, .92, .86, 1), "props")
    moved(b, i0, (x, y), np.degrees(a))
    put("wicker_basket_01", [x + .95, y - .75, level(x + .95, y - .75)], .4, 1.15)
    put("wooden_bucket_01", [x + .85, y + .75, level(x + .85, y + .75)], 1.4, 1.0)
    return (x, y, a, W, L)


def washing(b):
    """장대 사이에 넌 빨래."""
    p, q = np.array([30.1, -31.4]), np.array([26.0, -33.0])
    for e in (p, q):
        z = level(*e)
        b.beam(TIMBER, [*e, z - .3], [*e, z + 2.05], .09, .09, [1, 0, 0], tile=.7, wob=.006, chamfer=.02, seed=int(e[0]), color=shade((1.4, 1.25, 1.05)), group="props")
    t = np.linspace(0, 1, 25)
    line = np.stack([p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t, np.interp(t, [0, 1], [level(*p) + 1.98, level(*q) + 1.98]) - .16 * np.sin(np.pi * t)], -1)
    b.sweep("rope", line, .012, .012, Z, tile=.2, chamfer=.003, wob=0, group="props")
    d = unit(np.array([*(q - p), 0]))
    n = np.cross(d, Z)
    for i, (c, w, h, col) in enumerate(((.13, .78, .95, (.95, .92, .85)), (.36, .52, .74, (.44, .52, .62)), (.56, .84, 1.02, (.92, .88, .80)), (.80, .60, .80, (.70, .42, .34)))):
        u, v = np.meshgrid(np.linspace(-.5, .5, 17), np.linspace(0, 1, 9))
        at = np.array([np.interp(c + u * w / 4.4, t, line[:, k]) for k in range(3)]).transpose(1, 2, 0)
        fold = .05 * np.sin(u * 15 + i) * v + .06 * np.sin(v * 2.2 + i)
        P = at - Z * (v * h * (1 + .03 * np.sin(u * 7 + i)))[..., None] + n * fold[..., None]
        for s in (0, 1):
            b.grid("linen", P + n * (.004 * s), np.stack([u * w * 1.3, v * h * 1.3], -1), np.stack([u * w, v * h], -1), (*col, 1), group="props", flip=bool(s), density=.6)


def scarecrow(b):
    x, y = 56.4, -36.4
    z = level(x, y)
    kw = dict(tile=.7, wob=.006, chamfer=.016, group="props", color=shade((1.4, 1.2, 1.0)))
    b.beam(TIMBER, [x, y, z - .2], [x + .04, y, z + 1.75], .07, .07, [1, 0, 0], seed=1, **kw)
    b.beam(TIMBER, [x - .72, y + .05, z + 1.36], [x + .74, y - .04, z + 1.31], .055, .055, Z, seed=2, **kw)
    b.rock("sack", [x + .04, y, z + 1.80], [.27, .26, .34], np.eye(3), 9, .10, .5, 3, (.95, .85, .66, 1), "props")
    lathe(b, "straw", [x + .04, y, z + 1.90], [(.34, 0), (.17, .05), (.14, .20), (.0, .24)], (.06, .04, 1), 16, .6, (.9, .8, .6, 1), "props")
    for s in (-1, 1):       # 낡은 윗옷과 소매
        lathe(b, "linen", [x + s * .10, y, z + 1.33], [(.10, 0), (.085, .30), (.10, .58)], (s, 0, -.04), 12, .6, (.42, .36, .27, 1), "props")
        for k in range(7):
            b.beam("straw", [x + s * .66, y, z + 1.31], [x + s * (.80 + .02 * k), y + (k - 3) * .03, z + 1.22 + .02 * (k % 3)], .012, .012, Z, tile=.3, chamfer=.003, wob=0, seed=k, group="props")
    lathe(b, "linen", [x + .02, y, z + .72], [(.27, 0), (.24, .25), (.22, .50), (.12, .66)], n=18, tile=.6, color=(.40, .34, .26, 1), group="props")


def things(b, put):
    P = lambda name, x, y, a=0.0, s=1.0, z=0.0, **k: put(name, [x, y, level(x, y) + z], a, s, **k)
    for h, n in ((HOUSES[0], 0), (HOUSES[3], 1), (HOUSES[4], 2)):       # 창 밑의 꽃 화분
        u, w, lo, _ = h.windows["F"][0]
        q = turned([.17, u + w / 2, lo - .33], h.at, h.yaw)
        put("planter_box_01", q, np.radians(h.yaw + 90), .92)
        FLOWERS.extend(turned([.17 + .1 * np.sin(t * 40), u + w / 2 + t, lo + .01], h.at, h.yaw) for t in np.linspace(-.36, .36, 14))
    # 광장에서 들어오는 널문: 두 짝이 안쪽으로 열려 있다
    i0 = len(b.parts)
    layout.plank_door(b, [12.52, -21.08, .08], [1, .05, 0], 1.08, 2.0, 7, 522)
    layout.plank_door(b, [13.60, -19.05, .08], [-1, -.06, 0], 1.08, 2.0, 7, 523)
    for p in b.parts[i0:]:
        p["group"] = "props"
    # 노부부의 집 앞 의자
    h = HOUSES[0]
    i0 = len(b.parts)
    kw = dict(tile=.8, wob=.003, chamfer=.012, group="props")
    for k in range(2):
        b.beam(PLANK, [.34 + k * .2, 4.55, .44], [.34 + k * .2, 6.15, .44], .19, .05, Z, tile=1., wob=.002, chamfer=.008, seed=k, color=shade((1.3, 1.15, .95)), group="props")
    for y in (4.75, 5.95):
        for x in (.32, .56):
            b.beam(TIMBER, [x, y, -.1], [x, y, .42], .08, .08, [1, 0, 0], seed=int(y * 10 + x), color=shade(1.2), **kw)
    for p in b.parts[i0:]:
        p["v"] = turned(p["v"], h.at, h.yaw)
    for x, y, a, s in ((27.0, -20.9, .4, 1.0), (38.55, -22.4, 1.2, 1.0), (45.6, -22.6, .4, .98), (56.0, -22.6, 2.0, 1.0), (29.4, -27.4, .9, .95)):
        P("wine_barrel_01", x, y, a, s)
    for x, y, a, z in ((45.55, -23.5, .2, 0), (45.6, -23.45, .7, .42), (21.0, -24.9, .3, 0), (56.6, -23.4, .3, 0)):
        P("wooden_crate_01", x, y, a, 1.1, z)
    for x, y, a in ((55.4, -22.7, .3), (22.0, -25.2, 1.2)):
        P("wicker_basket_01", x, y, a, 1.05)
    P("wooden_stool_01", 29.9, -20.9, .4)
    P("wooden_bucket_01", 47.6, -22.5, .7)
    # 목수네 옆: 통나무와 켜 놓은 널, 톱질 모탕
    base = turned([.9, 6.2, 0], HOUSES[1].at, HOUSES[1].yaw)
    for i, (d, z) in enumerate(((0, .13), (.27, .13), (.54, .13), (.13, .36), (.40, .36), (.27, .59))):
        c = turned([1.0 + d, 7.9, 0], HOUSES[1].at, HOUSES[1].yaw)
        e = turned([1.0 + d, 10.0, 0], HOUSES[1].at, HOUSES[1].yaw)
        g = level(*((c + e) / 2)[:2])
        lathe(b, "bark_block", [c[0], c[1], g + z], [(.0, 0), (.125, 0), (.13, 1.0), (.122, 2.1), (.0, 2.1)], unit(e - c) * [1, 1, 0], 12, .5, (.8, .66, .52, 1), "props")
    for i in range(7):
        c, e = (turned([.25 + (i % 2) * .22, y, 0], HOUSES[1].at, HOUSES[1].yaw) for y in (5.9, 7.6))
        z = level(*c[:2]) + .03 + (i // 2) * .045
        b.beam(PLANK, [*c[:2], z], [*e[:2], z], .20, .035, Z, tile=1., wob=.002, chamfer=.005, seed=660 + i, color=shade((1.7, 1.45, 1.1), .1), group="props")
    i0 = len(b.parts)
    square.cart(b, (53.4, -27.9), 200)
    dz = level(53.4, -27.9) - float(square.slope(53.4, -27.9))
    for p in b.parts[i0:]:
        p["v"] = p["v"] + [0, 0, dz]
        p["group"] = "props"


FLOWERS = []


def build(props):
    LANTERNS.clear(), SMOKES.clear(), FLOWERS.clear()
    square.LANTERNS = LANTERNS
    b = Builder()
    put = props(b)
    for h in HOUSES:
        SMOKES.append(build_house(b, h))
        i0 = len(b.parts)
        u, w, top = h.doors["F"]
        square.lantern(b, put, turned([.02, u - .35, top - .02], h.at, h.yaw), h.yaw, .42)
    forge = smithy(b, put)
    barn(b, put)
    trough(b, put)
    washing(b)
    scarecrow(b)
    things(b, put)
    c, g = CABBAGE, WHEAT
    fence(b, [(c[0] - .6, c[3] + .6), (c[1] + .6, c[3] + .6), (c[1] + .6, c[2] - .6), (c[0] - .6, c[2] - .6), (c[0] - .6, c[3] + .6)], 1400, gaps={(0, 1)})
    fence(b, [(g[0] - .7, -29.0), (g[0] - .7, g[2] - .6), (g[1] + .5, g[2] - .6)], 1500)
    fence(b, [(g[0] - .7, -24.6), (g[0] - .7, g[3] + .6), (g[1] + .5, g[3] + .6)], 1600)
    n1 = footprint(HOUSES[0])
    fence(b, [(26.9, -19.4), (27.9, -14.0), (20.6, -10.6), (18.6, -12.2)], 1650, .85)
    fence(b, [(56.2, -15.4), (56.2, -9.4), (46.0, -9.4), (46.0, -15.6)], 1680)
    return b, forge
