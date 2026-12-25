"""아치 너머의 여관. 건물에 붙은 좌표로 짓고 마지막에 길을 따라 돌려 놓는다.

건물 좌표: x = 0이 길 쪽 앞면이고 안쪽이 -x, y는 길을 따라 0(아치 쪽)에서 L까지, z = 0이 1층 마루.
안의 모습은 ../inn에서 같은 좌표로 만든다.
"""
import numpy as np

import layout
from geo import Builder, fbm, unit

L, D = 9.0, 6.4
JET = .45                       # 2층이 길 쪽으로 튀어나온 폭
H1, H2 = 2.7, 2.5               # 층의 높이
Z2 = H1 + .2                    # 2층 바닥
ANGLE = np.radians(13.2)
AT_Y, FLOOR = 28.3, -1.20       # 앞 모서리가 놓이는 자리와 1층 마루의 높이(골목 좌표)
DOOR = (4.0, 5.1, 2.1)          # 앞면의 문: 양 끝의 y, 높이
FRONT_WINDOWS = ((1.3, 2.6, .95, 1.95), (6.3, 7.6, .95, 1.95))
BAYS = [1.0, 1.15, 1.1, 1.25, 1.25, 1.1, 1.15, 1.0]
END_BAYS = [1.2, 1.1, 1.1, 1.15, 1.2, 1.1]
MY_FRONT = (1.10, 2.05, Z2 + 1.22, Z2 + 2.2)       # 내 방의 길 쪽 창
MY_END = (-2.90, -1.95, Z2 + 1.02, Z2 + 2.1)       # 내 방의 아치 쪽 창(열려 있다)
SHUTTER = (.86, .40, .30)
TIMBER, PLASTER, WALL2, ROCK, PLANK, IRON, TILE = "timber", "plaster", "stone2", "rock", "plank", "iron", "tile"


def origin():
    return np.array([float(layout.center(AT_Y)) - 1.85, AT_Y, FLOOR])


def turn():
    c, s = np.cos(ANGLE), np.sin(ANGLE)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.]])


def place(p):
    return np.asarray(p, float) @ turn().T + origin()


def local(x, y):
    """골목 좌표의 땅 위 점을 건물 좌표로."""
    c, s = np.cos(ANGLE), np.sin(ANGLE)
    o = origin()
    dx, dy = np.asarray(x, float) - o[0], np.asarray(y, float) - o[1]
    return dx * c + dy * s, -dx * s + dy * c


def depth_inside(x, y):
    """건물 바닥 안으로 들어온 거리. 밖이면 음수."""
    u, v = local(x, y)
    return np.minimum(np.minimum(-u, u + D), np.minimum(v, L - v))


def sign(b):
    """초승달과 별을 새긴 간판."""
    y, z = 3.35, 2.42
    kw = dict(chamfer=.004, wob=.0005, tile=.5, group="inn")
    b.beam(IRON, [-.02, y, z + .30], [1.12, y, z + .30], .035, .035, [0, 0, 1], **kw)
    t = np.linspace(0, 1, 10)
    b.sweep(IRON, np.stack([.02 + .80 * t, np.full(10, y), z - .26 + .55 * np.sin(t * np.pi / 2)], -1), .022, .022, [0, 1, 0], **kw)
    for x in (.36, .94):
        b.beam(IRON, [x, y, z + .30], [x, y, z + .13], .012, .012, [0, 1, 0], **kw)
    rng = np.random.default_rng(3)
    for i in range(4):
        x = .30 + (i + .5) * .18
        b.beam(PLANK, [x, y, z - .42], [x, y, z + .13], .176, .035, [0, 1, 0], .3, tile=1., wob=.001, chamfer=.006, seed=810 + i, color=layout.shade((.30, .42, .56), .1, rng), group="inn")
    for zz in (z - .42, z + .13):
        b.beam(TIMBER, [.27, y, zz], [1.05, y, zz], .055, .045, [0, 0, 1], .3, tile=.8, wob=.001, chamfer=.008, seed=820, color=layout.shade(1.1), group="inn")
    gold = (1.0, .70, .22, 1)
    a = np.linspace(np.radians(62), np.radians(298), 25)
    for sgn in (-1, 1):
        c, q = np.array([.68, z - .14]), .165
        outer = np.stack([np.cos(a) * q, np.sin(a) * q], -1)
        edge = np.stack([outer[:, 0] * .62 + .058, outer[:, 1] * .995], -1)
        P = np.stack([outer, edge]) + c
        P = np.concatenate([P, P[1:]])        # 앞면과 두께
        yy = y + sgn * np.array([.034, .034, .015])[:, None] * np.ones(25)
        b.grid(PLASTER, np.stack([P[..., 0], yy, P[..., 1]], -1), P / .8, np.stack([P[..., 0], P[..., 1]], -1), gold, flip=sgn > 0, group="inn")
        for dx, dz, r in ((.10, .02, .042), (.17, .13, .026), (.13, -.12, .022)):
            k = np.linspace(0, 2 * np.pi, 11)
            rad = np.where(np.arange(11) % 2 == 0, r, r * .42)
            ring = np.stack([c[0] + dx + np.sin(k) * rad, c[1] + dz + np.cos(k) * rad], -1)
            S = np.stack([np.tile(c + [dx, dz], (11, 1)), ring])
            b.grid(PLASTER, np.stack([S[..., 0], np.full((2, 11), y + sgn * .030), S[..., 1]], -1), S / .8, S, gold, flip=sgn < 0, group="inn")


def bench(b, y0, y1, x, z):
    kw = dict(tile=.8, wob=.003, chamfer=.012, group="inn")
    for i, dx in enumerate((-.09, .09)):
        b.beam(TIMBER, [x + dx, y0, z + .45], [x + dx, y1, z + .45], .17, .05, [0, 0, 1], seed=840 + i, color=layout.shade((1.5, 1.35, 1.15)), **kw)
    for y in (y0 + .2, y1 - .2):
        b.beam(TIMBER, [x, y, z - .1], [x, y, z + .43], .30, .06, [0, 1, 0], seed=int(y * 90), color=layout.shade((1.3, 1.2, 1.05)), **kw)


def reveal(b, o, U, w, h, depth):
    """창과 문의 구멍 안쪽 네 면."""
    U, Z = unit(U), np.array([0, 0, 1.])
    N = np.cross(U, Z)
    o = np.asarray(o, float) + N * .03
    for A, B, flip in ((o, Z * h, 0), (o + U * w, Z * h, 1), (o, U * w, 1), (o + Z * h, U * w, 0)):
        s, t = np.meshgrid(np.linspace(0, 1, 12), np.linspace(0, 1, 4))
        P = A + s[..., None] * B - t[..., None] * N * depth
        l = np.linalg.norm(B)
        b.grid(WALL2, P, np.stack([s * l / 2 + .2, t * depth / 2], -1), np.stack([s * l, t * depth], -1), flip=not flip, group="inn")


def shell(b):
    rng = np.random.default_rng(41)
    shade, beam = layout.shade, b.beam
    low = 1.1                    # 길이 내려가므로 돌벽은 마루보다 깊이 내려간다
    bulge = lambda u, v: .03 * fbm(u * .6, v * .7, 177)
    p, q, top = DOOR
    ops = [(p, q, low, top + low)] + [(a, c, e + low, f + low) for a, c, e, f in FRONT_WINDOWS]
    wall = dict(tile=2.0, height="stone_wall", group="inn")
    b.panel(WALL2, [0, 0, -low], [0, 1, 0], [0, 0, 1], L, H1 + low, res=.06, disp=.055, openings=ops, bulge=bulge, uvoff=(.6, .25), **wall)
    b.panel(WALL2, [-D, 0, -low], [1, 0, 0], [0, 0, 1], D, H1 + low, res=.09, disp=.055, bulge=bulge, uvoff=(.1, .7), **wall)
    b.panel(WALL2, [0, L, -low], [-1, 0, 0], [0, 0, 1], D, H1 + low, res=.18, disp=.05, uvoff=(.8, .1), **wall)
    b.panel(WALL2, [-D, L, -low], [0, -1, 0], [0, 0, 1], L, H1 + low, res=.4, disp=0, uvoff=(.4, .4), tile=2.0, group="inn")
    for k, (a, c, e, f) in enumerate(((p, q, 0, top),) + FRONT_WINDOWS):
        o = [0, a, e]
        reveal(b, o, [0, 1, 0], c - a, f - e, .3)
        beam(TIMBER, [-.02, a - .22, f + .1], [-.02, c + .22, f + .1], .26, .22, [0, 0, 1], tile=.8, color=shade(.85, .1, rng), seed=860 + k, wob=.008, group="inn")
        if k:
            layout.window(b, o, [0, 1, 0], c - a, f - e, True, True, 880 + k * 20, .18, SHUTTER)
    i0 = len(b.parts)
    layout.plank_door(b, [-.2, p, .02], [0, 1, 0], q - p, top - .02, 7, seed=31)
    for part in b.parts[i0:]:
        part["group"] = "inndoor"
    for e in (p, q):
        beam(TIMBER, [-.12, e, 0], [-.12, e, top], .14, .17, [1, 0, 0], tile=.8, color=shade(.8), seed=71, group="inn")
    b.rock(ROCK, [.13, (p + q) / 2, -.07], [.46, q - p + .3, .20], np.eye(3), 6, .05, 1.8, 902, group="inn")
    for i in range(10):          # 두 모서리의 큰 돌
        a, c = (.46, .3) if i % 2 else (.3, .46)
        for y, s in ((0, 1), (L, -1)):
            b.rock(ROCK, [-a / 2 + .055, y + s * (c / 2 - .055), -.95 + i * .355], [a, c, .345], np.eye(3), 6, .05, 1.8, 910 + i + int(y), shade(1.04, .1, rng), "inn")
    # 튀어나온 2층을 받치는 장선과 까치발
    for y in np.arange(.15, L, .5):
        beam(TIMBER, [-.5, y, H1 + .1], [JET + .05, y, H1 + .1], .15, .19, tile=.8, seed=int(y * 100) + 7, color=shade(.86, .15, rng), group="inn")
    beam(TIMBER, [-.02, 0, H1 - .05], [-.02, L, H1 - .05], .22, .14, tile=.8, seed=905, group="inn")
    beam(TIMBER, [-D, -.02, H1 + .06], [JET, -.02, H1 + .06], .18, .22, tile=.8, seed=906, group="inn")
    beam(TIMBER, [-D, L + .02, H1 + .06], [JET, L + .02, H1 + .06], .18, .22, tile=.8, seed=907, group="inn")
    t = np.linspace(0, 1, 8)
    for y in (.15, 2.9, 3.75, 5.35, 6.0, L - .15):
        arc = np.stack([.03 + (JET - .06) * t**1.7, np.full(8, y), H1 - .72 + .74 * t**.75], -1)
        b.sweep(TIMBER, arc, .13, .13, [0, 1, 0], tile=.8, seed=int(y * 10) + 3, color=shade(.82), group="inn")
    b.panel(PLANK, [JET, 0, Z2 - .01], [-1, 0, 0], [0, 1, 0], JET + .1, L, 1., .4, group="inn", color=(.7, .7, .7, 1))
    b.panel(PLASTER, [-.06, 0, H1 - .02], [0, 1, 0], [0, 0, 1], L, .24, 1.9, .2, group="inn", color=(.7, .7, .7, 1))


def upper(b):
    end = (MY_END[2] - Z2, MY_END[3] - Z2)
    layout.timber_wall(b, [JET, 0, Z2], [0, 1, 0], L, H2, BAYS, windows=(1, 3, 4, 6),
                       braces=((0, "\\"), (2, "x"), (5, "x"), (7, "/"), (1, "x"), (6, "x")), seed=61, shutter=SHUTTER, res=.09)
    layout.timber_wall(b, [-D, 0, Z2], [1, 0, 0], D + JET, H2, END_BAYS, windows=(3,), braces=((0, "\\"), (1, "x"), (2, "x"), (4, "x"), (5, "/")),
                       seed=62, shutter=SHUTTER, res=.09, opened={3: end})
    layout.timber_wall(b, [JET, L, Z2], [-1, 0, 0], D + JET, H2, END_BAYS[::-1], windows=(2,), braces=((0, "\\"), (1, "x"), (4, "x"), (5, "/")), seed=63, shutter=SHUTTER, res=.2)
    b.panel(PLASTER, [-D, L, Z2], [0, -1, 0], [0, 0, 1], L, H2, 1.9, .5, 0, group="inn")


def roof(b):
    rng = np.random.default_rng(43)
    shade = layout.shade
    z3, DD, pitch = Z2 + H2, D + JET, np.radians(48)
    mid, tan = (JET - D) / 2, np.tan(pitch)
    rise, over, ov = DD / 2 * tan, .45, .5
    kw = dict(tile=.8, wob=.005, group="inn", chamfer=.018)
    # 가운데 튀어나온 작은 박공
    yc, W, tan2 = 4.5, 1.32, np.tan(np.radians(50))
    rise2 = W * tan2

    def gable(place_, U, N, w, h, tn, hole, seed, braces):
        """삼각형 벽과 뼈대. place_(u, v)는 벽 위의 점."""
        b.panel(PLASTER, np.asarray(place_(0, 0)) - np.asarray(N) * .045, U, [0, 0, 1], w, h, 1.9, .10, .018, "white_rough_plaster", openings=hole,
                uvoff=(.3 + seed * .1, .6), keep=lambda u, v: v < h - np.abs(u - w / 2) * tn + .08, group="inn")
        b.beam(TIMBER, place_(0, .09), place_(w, .09), .2, .19, N, seed=seed, color=shade(.9), **kw)
        for f in braces:
            t = h - abs(f - .5) * w * tn
            b.beam(TIMBER, place_(f * w, .15), place_(f * w, t), .16, .14, N, seed=seed + int(f * 100), color=shade(.92, .15, rng), **kw)

    for y, U, o, N in ((0, [1, 0, 0], -D, [0, -1, 0]), (L, [-1, 0, 0], JET, [0, 1, 0])):
        P = lambda u, v, y=y, U=U, o=o: [o + U[0] * u, y, z3 + v]
        hole = [(DD / 2 - .4, DD / 2 + .4, .6, 1.45)]
        gable(P, U, N, DD, rise, tan, hole, 950 + int(y), (.18, .34, .66, .82))
        b.beam(TIMBER, P(DD / 2, 1.6), P(DD / 2, rise), .17, .14, N, seed=52, color=shade(.88), **kw)
        for v in (.52, 1.54, 2.4):
            half = (rise - v) / tan
            b.beam(TIMBER, P(DD / 2 - half, v), P(DD / 2 + half, v), .15, .13, N, seed=int(v * 10) + int(y), color=shade(.9, .1, rng), **kw)
        layout.window(b, P(DD / 2 - .4, .6), U, .8, .85, True, False, 970 + int(y), .08)
        ey = y + N[1] * ov
        for sd in (-1, 1):
            e, r = np.array([mid + sd * (DD / 2 + over), ey, z3 - over * tan]), np.array([mid, ey, z3 + rise])
            up = np.array([sd * np.sin(pitch), 0, np.cos(pitch)])
            b.beam(PLANK, e - up * .02, r - up * .02, .04, .24, up, .5, tile=1., wob=.003, color=shade(.75), seed=980 + sd, group="inn")
            for v in (.02, .5):
                p = np.array([mid + sd * (DD / 2) * (1 - v), y, z3 + rise * v - .12])
                b.beam(TIMBER, p - np.array(N) * .1, p + np.array(N) * (ov - .02), .13, .16, tile=.8, seed=140, group="inn")
    P = lambda u, v: [JET, yc - W + u, z3 + v]
    gable(P, [0, 1, 0], [1, 0, 0], 2 * W, rise2, tan2, [], 990, (.27, .5, .73))
    ridge_x = JET - (rise2 / tan) - .1        # 작은 용마루가 큰 지붕에 묻히는 자리
    front = JET + .38
    for sd in (-1, 1):
        e, r = np.array([front, yc + sd * (W + .28), z3 - .28 * tan2]), np.array([front, yc, z3 + rise2])
        up = np.array([0, sd * np.sin(np.arctan(tan2)), np.cos(np.arctan(tan2))])
        b.beam(PLANK, e - up * .02, r - up * .02, .04, .22, up, .5, tile=1., wob=.003, color=shade(.75), seed=994 + sd, group="inn")
        run2 = (W + .28) * np.hypot(1, tan2)
        c2, s2 = np.cos(np.arctan(tan2)), np.sin(np.arctan(tan2))
        eave = [front if sd > 0 else ridge_x - .25, yc + sd * (W + .28), z3 - .28 * tan2 + .04]
        layout.roof_side(b, eave, [-sd, 0, 0], [0, -sd * c2, s2], front - ridge_x + .25, run2, True, 15 + sd, "innroof")
    for i, x in enumerate(np.arange(ridge_x, front, .3)):
        b.rock(TILE, [x, yc, z3 + rise2 + .06], [.33, .26, .15], np.eye(3), 5, .03, .6, 420 + i, (*np.array([.46, .24, .15]) * rng.uniform(.7, 1.15), 1), "innroof")
    span, run = L + 2 * ov, (DD / 2 + over) / np.cos(pitch)

    def open_for_gable(u, s):
        h = s * np.sin(pitch) - over * tan
        return (np.abs(u - ov - yc) < W + .24) & (h < rise2 - np.abs(u - ov - yc) * tan2 - .04)
    layout.roof_side(b, [mid + DD / 2 + over, -ov, z3 - over * tan + .04], [0, 1, 0], [-np.cos(pitch), 0, np.sin(pitch)], span, run, True, 19, "innroof", open_for_gable)
    layout.roof_side(b, [mid - DD / 2 - over, L + ov, z3 - over * tan + .04], [0, -1, 0], [np.cos(pitch), 0, np.sin(pitch)], span, run, False, 20, "innroof")
    for i, y in enumerate(np.arange(-ov + .15, L + ov, .3)):
        b.rock(TILE, [mid, y, z3 + rise + .06 - .05 * np.sin(np.pi * (y + ov) / span)], [.26, .33, .15], np.eye(3), 5, .03, .6, 440 + i,
               (*np.array([.46, .24, .15]) * rng.uniform(.7, 1.15), 1), "innroof")
    for y in np.arange(-ov + .3, L + ov, .55):
        if abs(y - yc) < W + .3:
            continue
        e = np.array([mid + DD / 2 + over - .06, y, z3 - over * tan])
        b.beam(TIMBER, e, e + np.array([-np.cos(pitch), 0, np.sin(pitch)]) * .75, .09, .12, [np.sin(pitch), 0, np.cos(pitch)], tile=.8, seed=int(y * 50) + 990, color=shade(.8, .1, rng), group="inn")
    # 큰 굴뚝: 뒷벽의 벽난로 위
    cx, cy, cz, w = -5.55, 6.9, z3 + .6, 1.0
    for U, o in (([1, 0, 0], [cx - w / 2, cy - w / 2]), ([0, 1, 0], [cx + w / 2, cy - w / 2]), ([-1, 0, 0], [cx + w / 2, cy + w / 2]), ([0, -1, 0], [cx - w / 2, cy + w / 2])):
        b.panel(WALL2, [*o, cz], U, [0, 0, 1], w, 4.2, 1.6, .06, .06, "stone_wall", group="inn")
    for i, (dx, dy) in enumerate(((-.3, -.3), (.3, -.3), (.3, .3), (-.3, .3))):
        b.rock(ROCK, [cx + dx, cy + dy, cz + 4.22], [.64, .64, .17], np.eye(3), 5, .08, 1.5, 520 + i, group="inn")


CHIMNEY = (-5.55, 6.9, Z2 + H2 + 4.95)


def build(b):
    h = Builder()
    shell(h)
    upper(h)
    roof(h)
    sign(h)
    bench(h, 6.05, 7.75, .30, -.42)
    names = dict(house="inn", glass="innglass", roof="innroof")
    for p in h.parts:
        p["v"] = place(p["v"])
        p["group"] = names.get(p["group"], p["group"])
    b.parts += h.parts
