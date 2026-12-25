"""노을 진 골목의 배치. +Y가 골목 안쪽(해 지는 쪽), 플레이어는 y = -5에서 시작한다."""
import numpy as np
from geo import Builder, fbm, height_map, noise, sample, unit

Y0, Y1 = -8.0, 40.0        # 골목의 앞뒤 끝
HALF = 1.75                # 골목 반폭
HOUSE_Y = (3.6, 12.4)      # 집이 골목을 따라 차지하는 구간
HOUSE_D = 6.0
ARCH_Y = 25.0
STONE, WALL2, ROCK, COBBLE, PLASTER, TIMBER, PLANK, TILE, IRON, GLASS = (
    "stone", "stone2", "rock", "cobble", "plaster", "timber", "plank", "tile", "iron", "glass")


def center(y):
    y = np.asarray(y, float)
    t = np.clip(y - 13, 0, None)
    return -0.0095 * t**2 + 0.00012 * t**3


def ground(y):
    y = np.asarray(y, float)
    t = np.clip(y - 14, 0, None)
    return -0.0045 * t**2 * (t < 12) - (0.648 + 0.108 * (t - 12)) * (t >= 12)


def shade(v, spread=0.0, rng=None):
    v = np.asarray(v, float)
    if rng is not None:
        v = v * (1 + rng.uniform(-spread, spread))
    return (*np.broadcast_to(v, 3), 1.0)


def street(b):
    edges = np.linspace(Y0, Y1, 5)
    for ya, yb in zip(edges[:-1], edges[1:]):
        y = np.linspace(ya, yb, int((yb - ya) / 0.055) + 1)
        x = np.linspace(-HALF - 0.12, HALF + 0.12, 68)
        X, Y = np.meshgrid(x, y)
        tu, tv = X / 1.7 + 0.03 * fbm(Y * .4, X * .3, 3), Y / 1.7
        h = sample(height_map("cobblestone_floor_04"), tu, tv)
        # 가장자리로 갈수록 돌 대신 흙과 풀이 드러난다
        edge = np.clip((np.abs(X) - 1.22 - 0.22 * fbm(Y * .9, X * 0 + np.sign(X) * 7, 11)) / 0.3, 0, 1)
        patch = np.clip(fbm(X * .8, Y * .8, 21) * 2.6 - 1.25, 0, 1)
        mud = np.maximum(edge, patch * 0.8)
        z = ground(Y) + 0.045 * (np.abs(X) / HALF) ** 2 + 0.022 * fbm(X * .7, Y * .7, 5) + h * 0.045 * (1 - 0.75 * mud)
        z += 0.05 * np.clip((np.abs(X) - 1.45) / 0.3, 0, 1)
        P = np.stack([X + center(Y), Y, z], -1)
        col = np.stack([mud, mud * 0 + 1, mud * 0 + 1, mud * 0 + 1], -1)
        b.grid(COBBLE, P, np.stack([tu, tv], -1), np.stack([X, Y], -1), col, group="street", density=1.3)


def garden_wall(b, side, ya, yb, height, mat=STONE, tile=2.3, seed=0):
    """골목을 따라가는 돌담. 윗면에는 크기가 제각각인 덮개돌을 얹는다."""
    rng = np.random.default_rng(seed)
    thick = 0.42
    n = max(1, round((yb - ya) / 12))
    cuts = np.linspace(ya, yb, n + 1)
    top = lambda y: height(y) + 0.05 * fbm(y * .5, y * 0 + seed, seed)
    tex = {STONE: "castle_wall_slates", WALL2: "stone_wall"}[mat]
    for a, c in zip(cuts[:-1], cuts[1:]):
        y = np.linspace(a, c, int((c - a) / 0.06) + 1)
        for face, res in ((-1, 0.05), (1, 0.25)):   # 골목 쪽 면은 촘촘하게, 뒷면은 성기게
            yy = y if face < 0 else y[:: max(1, int(res / .05))]
            yy = np.unique(np.append(yy, c))
            t = np.linspace(-0.12, 1, 36 if face < 0 else 8)
            YY, T = np.meshgrid(yy, t)
            H = top(YY)
            Z = T * H
            tu, tv = YY / tile + seed * .37, Z / tile
            d = sample(height_map(tex), tu, tv) * 0.07 + 0.035 * fbm(YY * .55, Z * .6, seed + 9)
            lean = 0.05 * (1 - T)
            X = side * (HALF + thick / 2 + face * (thick / 2 + lean + d * (1 if face < 0 else .5)))
            P = np.stack([X + center(YY), YY, Z + ground(YY)], -1)
            b.grid(mat, P, np.stack([tu, tv], -1), np.stack([YY, Z], -1), group="walls" if face < 0 else "wallback",
                   flip=side * face < 0, density=1.0 if face < 0 else .4)
    y, k = ya, 0
    while y < yb - .05:
        w = min(rng.uniform(.28, .62), yb - y)
        yc = y + w / 2
        dz = float(ground(yc + .2) - ground(yc - .2)) / .4
        ax = [[0, 1, dz], [-1, 0, rng.normal(0, .03)], [0, -dz, 1]]
        hh = rng.uniform(.09, .15)
        steep = abs(float(top(yc + .15) - top(yc - .15)) / .3)
        if steep > .35:   # 무너진 자리는 덮개돌 대신 담에 박힌 돌이 드러난다
            for z in np.arange(-.12, .3 * steep, .17):
                b.rock(ROCK, [center(yc) + side * (HALF + thick / 2 + rng.normal(0, .03)), yc + rng.normal(0, .04), ground(yc) + top(yc) - z],
                       [rng.uniform(.26, .4), thick * rng.uniform(.8, 1.05), rng.uniform(.17, .24)], ax, n=5, rough=.12,
                       seed=seed * 1000 + k, tile=1.3, color=shade(.85, .15, rng), group="walls")
                k += 1
            y += min(w, .3)
            continue
        b.rock(ROCK, [center(yc) + side * (HALF + thick / 2 + rng.normal(0, .015)), yc, ground(yc) + top(yc) + hh * .32],
               [w * 1.02, thick + .13 + rng.normal(0, .025), hh * 1.25], ax, n=5, rough=.1, seed=seed * 100 + k,
               tile=1.3, color=shade(.95, .14, rng), group="walls")
        y += w
        k += 1


def gate_arch(b):
    """골목 끝 돌 아치. 아치돌을 하나씩 쌓는다."""
    y, x0, z0 = ARCH_Y, float(center(ARCH_Y)), float(ground(ARCH_Y))
    R, spring, W, H, depth = 1.12, 1.75, 5.4, 4.35, 0.8
    inside = lambda u, v: ((np.abs(u - W / 2) < R) & (v < spring)) | (np.hypot(u - W / 2, v - spring) < R + .03)
    for sgn in (-1, 1):
        o = [x0 - W / 2 * -sgn * -1, y + sgn * depth / 2, z0 - .3]
        if sgn < 0:
            o, U = [x0 - W / 2, y - depth / 2, z0 - .3], [1, 0, 0]
        else:
            o, U = [x0 + W / 2, y + depth / 2, z0 - .3], [-1, 0, 0]
        b.panel(WALL2, o, U, [0, 0, 1], W, H + .3, 2.0, .05, .09, "stone_wall",
                keep=lambda u, v: ~inside(u, v - .3), group="arch", uvoff=(.3, .1))
    a = np.concatenate([np.full(8, -1.0), np.linspace(-1, 1, 22)[1:-1], np.full(8, 1.0)])
    pts = [(-R, z) for z in np.linspace(-.3, spring, 9)[:-1]]
    pts += [(-R * np.cos(t), spring + R * np.sin(t)) for t in np.linspace(0, np.pi, 24)]
    pts += [(R, z) for z in np.linspace(spring, -.3, 9)[1:]]
    pts = np.array(pts)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    dd = np.linspace(-depth / 2 - .02, depth / 2 + .02, 13)
    S, D = np.meshgrid(s, dd)
    P = np.stack([x0 + np.broadcast_to(pts[:, 0], S.shape), y + D, z0 + np.broadcast_to(pts[:, 1], S.shape)], -1)
    b.grid(WALL2, P, np.stack([S / 2, D / 2], -1), np.stack([S, D], -1), group="arch", flip=True)
    rng = np.random.default_rng(5)
    for sgn in (-1, 1):
        for i, t in enumerate(np.linspace(0, np.pi, 14)[:-1] + np.pi / 26):
            rad = np.array([-np.cos(t), 0, np.sin(t)])
            tan = np.array([np.sin(t), 0, np.cos(t)])
            size = [R * np.pi / 13 * 1.08, .26, .36 + (.1 if i == 6 else 0) + rng.uniform(-.02, .03)]
            c = np.array([x0, y + sgn * (depth / 2 + .0), z0 + spring]) + rad * (R + size[2] / 2 - .04)
            b.rock(ROCK, c, size, [tan, [0, 1, 0], rad], 5, .06, 1.8, 40 + i + 50 * (sgn > 0),
                   shade(1.05, .12, rng), "arch")
        for side in (-1, 1):
            for i in range(5):
                hh = .37
                b.rock(ROCK, [x0 + side * (R + .15), y + sgn * depth / 2, z0 + .12 + hh * (i + .5) - .1],
                       [.34 + .14 * (i % 2), .24, hh * 1.0], np.eye(3), 5, .06, 1.8, 90 + i + side * 7 + sgn * 20,
                       shade(1.02, .12, rng), "arch")
    x = -W / 2
    k = 0
    while x < W / 2 - .05:
        w = min(rng.uniform(.4, .7), W / 2 - x)
        b.rock(ROCK, [x0 + x + w / 2, y, z0 + H + .05], [w * 1.03, depth + .28, .2], np.eye(3), 5, .08, 1.8, 200 + k,
               shade(.95, .12, rng), "arch")
        x += w
        k += 1


def plank_door(b, origin, U, w, h, boards=6, seed=0, arched=False):
    """널판을 세로로 이어 붙이고 쇠띠를 댄 문."""
    U = unit(U)
    N = np.cross(U, [0, 0, 1])
    o = np.asarray(origin, float)
    rng = np.random.default_rng(seed)
    bw = w / boards
    for i in range(boards):
        c = o + U * bw * (i + .5) + N * rng.uniform(-.004, .004)
        b.beam(PLANK, c + [0, 0, .015], c + [0, 0, h - .01], bw * .985, .05, N, .5, chamfer=.006, wob=.0012,
               color=shade(.95, .16, rng), seed=seed + i, tile=1.0, group="house")
    for z in (.32, h - .38):
        s = o + N * .032 + [0, 0, z]
        b.beam(IRON, s + U * .03, s + U * (w * .82), .012, .055, [0, 0, 1], .2, chamfer=.003, wob=.001, tile=.6,
               seed=seed + 40, group="house")
        for i in range(boards - 1):
            b.rock(IRON, s + U * bw * (i + .5) + N * .012, [.026, .026, .018], [U, [0, 0, 1], N], 3, .02, .5,
                   seed + i, group="house")
    ring = o + U * (w * .88) + N * .06 + [0, 0, h * .48]
    a = np.linspace(0, 2 * np.pi, 17)
    b.sweep(IRON, ring + np.outer(np.cos(a), U) * .06 + np.outer(np.sin(a), [0, 0, 1]) * .06, .014, .014, N,
            chamfer=.004, wob=0, caps=False, group="house", tile=.5)
    b.rock(IRON, ring + [0, 0, .065] - N * .02, [.05, .05, .05], np.eye(3), 3, .02, .5, 1, group="house")


def window(b, origin, U, w, h, lit=True, shutters=True, seed=0, depth=.1, paint=(.62, .72, .66), opened=False):
    """창틀, 납선 유리, 덧창. origin은 창구멍 왼쪽 아래(벽 바깥면). opened면 유리와 살을 게임에서 감출 수 있게 따로 묶는다."""
    U, Z = unit(U), np.array([0, 0, 1.])
    N = np.cross(U, Z)
    o = np.asarray(origin, float)
    rng = np.random.default_rng(seed)
    f = .07
    g = o - N * depth
    v = np.array([g, g + U * w, g + U * w + Z * h, g + Z * h])
    b.add(GLASS, v, [(0, 1, 2, 3)], [(0, 0), (w / .5, 0), (w / .5, h / .5), (0, h / .5)],
          [(0, 0), (w, 0), (w, h), (0, h)], (1, 1, 1, 1) if lit else (.0, .0, .0, 1), "shut" if opened else "glass")
    kw = dict(chamfer=.01, wob=.002, color=shade(.8), tile=.7, group="house")
    bar = {**kw, "group": "shut"} if opened else kw
    m = o - N * (depth - .03)
    b.beam(TIMBER, m + U * f / 2, m + U * f / 2 + Z * h, f, .08, N, seed=seed + 1, **kw)
    b.beam(TIMBER, m + U * (w - f / 2), m + U * (w - f / 2) + Z * h, f, .08, N, seed=seed + 2, **kw)
    b.beam(TIMBER, m + U * w / 2, m + U * w / 2 + Z * h, .05, .07, N, seed=seed + 3, **bar)
    b.beam(TIMBER, m + Z * (h - f / 2), m + U * w + Z * (h - f / 2), f, .085, N, seed=seed + 4, **kw)
    b.beam(TIMBER, m + Z * f / 2, m + U * w + Z * f / 2, f, .085, N, seed=seed + 5, **kw)
    b.beam(TIMBER, m + Z * h * .62, m + U * w + Z * h * .62, .04, .06, N, seed=seed + 6, **bar)
    s = o + N * .05 - Z * .035
    b.beam(TIMBER, s - U * .1, s + U * (w + .1), .2, .07, Z, seed=seed + 7, chamfer=.015, wob=.003, color=shade(.85),
           tile=.7, group="house")
    if shutters:
        for sgn, hinge in ((-1, 0), (1, w)):
            open_ = np.radians(rng.uniform(8, 26))
            D = U * sgn * np.cos(open_) + N * np.sin(open_)
            M = np.cross(D, Z) * sgn
            sw = w / 2 + .02
            for i in range(3):
                c = o + U * hinge + N * .05 + D * (sw / 3 * (i + .5) + .02)
                b.beam(PLANK, c - Z * .02, c + Z * (h + .02), sw / 3 * .98, .03, M, .5, chamfer=.005, wob=.001,
                       color=shade(paint, .1, rng), seed=seed + 20 + i, group="house")
            for z in (.18, h - .18):
                c = o + U * hinge + N * .05 + Z * z + M * .025
                b.beam(PLANK, c + D * .03, c + D * sw, .022, .08, Z, .3, chamfer=.004, wob=.001,
                       color=shade(np.array(paint) * .9), seed=seed + 30, group="house")


def timber_wall(b, origin, U, w, h, bays, windows=(), braces=(), seed=0, sill=True, rail=.46, shutter=(.62, .72, .66), opened={}, res=.05):
    """기둥, 도리, 가새로 뼈대를 짜고 사이를 회벽으로 채운 벽."""
    U, Z = unit(U), np.array([0, 0, 1.])
    N = np.cross(U, Z)
    o = np.asarray(origin, float)
    rng = np.random.default_rng(seed)
    xs = np.concatenate([[0], np.cumsum(bays)])
    xs = xs / xs[-1] * w
    holes, win = [], []
    for i in windows:
        a, c = xs[i] + .1, xs[i + 1] - .1
        holes.append((a, c, *opened.get(i, (h * rail + .07, h - .3))))
        win.append(holes[-1])
    b.panel(PLASTER, o - N * .045, U, Z, w, h, 1.9, res, .018, "white_rough_plaster", openings=holes,
            uvoff=rng.random(2), bulge=lambda u, v: .012 * fbm(u * 1.3, v * 1.3, seed + 3), group="house")
    for k, (a, c, d, e) in enumerate(win):
        for P0, P1, Q in ((o + U * a + Z * d, Z * (e - d), 1), (o + U * c + Z * d, Z * (e - d), -1)):
            r = np.array([P0, P0 + P1, P0 + P1 - N * .2, P0 - N * .2])
            b.add(PLASTER, r, [(0, 1, 2, 3)[:: -Q]], [(0, 0), (0, .5), (.1, .5), (.1, 0)],
                  [(0, 0), (0, e - d), (.2, e - d), (.2, 0)], group="house")
        window(b, o + U * a + Z * d, U, c - a, e - d, True, True, seed * 10 + k, paint=shutter, opened=windows[k] in opened)
    B = lambda p, q, ww, dd, **k: b.beam(TIMBER, o + U * p[0] + Z * p[1], o + U * q[0] + Z * q[1], ww, dd, N,
                                         color=shade(.92, .16, rng), seed=int(rng.integers(1e6)), wob=.005,
                                         tile=.8, chamfer=.018, group="house", **k)
    if sill:
        B((-.08, .1), (w + .08, .1), .21, .2)
    B((-.06, h - .09), (w + .06, h - .09), .19, .18)
    for x in xs:
        B((np.clip(x, .1, w - .1), .18), (np.clip(x, .1, w - .1), h - .16), .19, .15)
    for i in range(len(xs) - 1):
        if i in opened:      # 낮은 창턱에 맞춰 가로대를 내린다
            B((xs[i] + .08, opened[i][0] - .09), (xs[i + 1] - .08, opened[i][0] - .09), .15, .125)
            B((xs[i] + .08, opened[i][1] + .07), (xs[i + 1] - .08, opened[i][1] + .07), .12, .13)
            continue
        B((xs[i] + .08, h * rail), (xs[i + 1] - .08, h * rail), .15, .125)
        if i in windows:
            B((xs[i] + .08, h - .27), (xs[i + 1] - .08, h - .27), .12, .13)
    for i, kind in braces:
        a, c = xs[i] + .08, xs[i + 1] - .08
        lo, hi = .2, h * rail - .05
        if kind == "x":
            B((a, lo), (c, hi), .13, .10)
            B((a, hi), (c, lo), .13, .112)
        else:   # 휘어진 가새
            t = np.linspace(0, 1, 9)
            x = a + (c - a) * t if kind == "/" else c - (c - a) * t
            z = .2 + (h - .4) * (t + .16 * np.sin(np.pi * t) * (1 if kind == "/" else 1))
            pts = o + np.outer(x, U) + np.outer(z, Z)
            b.sweep(TIMBER, pts, .16, .108, N, tile=.8, color=shade(.88, .15, rng), seed=int(rng.integers(1e6)),
                    group="house")


def roof_side(b, eave, U, slope, length, run, detailed, seed=0, group="roof", skip=None):
    """기와를 한 장씩 겹쳐 얹은 지붕면. eave는 처마 왼쪽 끝. skip(u, s)가 참인 자리는 비워 둔다."""
    U, S = unit(U), unit(slope)
    N = np.cross(U, S)
    o = np.asarray(eave, float)
    rng = np.random.default_rng(seed)
    sag = lambda u, s: -.05 * np.sin(np.pi * u / length) * np.sin(np.pi * np.clip(s / run, 0, 1)) + .02 * fbm(u * .5, s * .5, seed)
    # 처마 밑에서 올려다보이는 널판
    b.panel(PLANK, o + U * length - N * .07, -U, S, length, run, 1.0, .5 if skip is None else .16, 0, keep=(lambda u, s: ~skip(length - u, s)) if skip else None, group="house", color=(.6, .6, .6, 1))
    if not detailed:
        b.panel("tileflat", o, U, S, length, run, 2.0, .4, 0, group="house")
        return
    b.panel(PLANK, o - N * .06, U, S, length, run, 1.0, .5 if skip is None else .16, 0, keep=(lambda u, s: ~skip(u, s)) if skip else None, group="house", color=(.5, .5, .5, 1))
    expose, tw, tl = .165, .175, .27
    rows, cols = int(run / expose), int(length / tw)
    t = np.linspace(-1, 1, 5)
    for r in range(rows):
        jitter = rng.normal(0, 1, (cols + 1, 4))
        for c in range(cols + (r % 2)):
            u = (c + .5 - (r % 2) * .5) * tw
            u0, u1 = max(0, u - tw / 2 * .97), min(length, u + tw / 2 * .97)
            if u1 - u0 < .03 or skip is not None and skip(u, r * expose + tl / 2):
                continue
            j = jitter[c]
            if abs(j[0]) > 2.75:   # 군데군데 빠진 기와
                continue
            s0 = r * expose + j[1] * .007
            uu = (u0 + u1) / 2 + t * (u1 - u0) / 2 + j[2] * .003
            arch = .012 * (1 - t**2)
            zf = .034 + abs(j[3]) * .004 + float(sag(u, s0))
            zb = .006 + float(sag(u, s0 + tl))
            tip = np.array([.012, .002, 0, .002, .012]) * 1.2
            pf = o + np.outer(uu, U) + np.outer(s0 + tip, S) + np.outer(zf + arch, N)
            pb = o + np.outer(uu, U) + np.outer(np.full(5, s0 + tl), S) + np.outer(zb + arch, N)
            pd = pf - N * .02
            off = rng.random(2)
            col = np.array([.50, .245, .15]) * rng.uniform(.68, 1.22) * np.array([1, rng.uniform(.92, 1.16), rng.uniform(.88, 1.22)])
            if rng.random() < .09:
                col = np.array([.30, .23, .19]) * rng.uniform(.75, 1.2)
            uv = lambda q: np.stack([uu / .55 + off[0], np.full(5, q) + off[1]], -1)
            lm = lambda q: np.stack([uu, np.full(5, q)], -1)
            P = np.concatenate([pf, pb, pd])
            i = np.arange(4)[:, None]
            f = np.concatenate([i + [0, 1, 6, 5], i + [10, 11, 1, 0]])
            b.add(TILE, P, f, np.concatenate([uv(0), uv(tl / .55), uv(-.04)]),
                  np.concatenate([lm(.03), lm(tl), lm(0)]), (*col, 1), group, .45)


def house(b):
    ya, yb = HOUSE_Y
    L, D = yb - ya, HOUSE_D
    xf, xb = -HALF, -HALF - D
    g = 0.0
    h1, h2, jet = 2.55, 2.45, .42
    # 1층: 두꺼운 돌벽
    door = (5.35, 6.4, 0, 2.08)
    wins = [(1.5, 2.65, .95, 1.95), (3.45, 4.35, 1.0, 1.9), (7.35, 8.2, 1.0, 1.9)]
    bulge = lambda u, v: .03 * fbm(u * .6, v * .7, 77)
    b.panel(WALL2, [xf, ya, g - .1], [0, 1, 0], [0, 0, 1], L, h1 + .1, 2.0, .05, .055, "stone_wall",
            openings=[(p, q, r + .1 if r else 0, s + .1) for p, q, r, s in [door] + wins], bulge=bulge, group="house")
    b.panel(WALL2, [xb, ya, g - .1], [1, 0, 0], [0, 0, 1], D, h1 + .1, 2.0, .05, .055, "stone_wall", bulge=bulge,
            openings=[(3.4, 4.4, 1.1, 2.0)], uvoff=(.4, 0), group="house")
    b.panel(WALL2, [xf, yb, g - .5], [-1, 0, 0], [0, 0, 1], D, h1 + .5, 2.0, .1, .05, "stone_wall", group="house")
    b.panel(WALL2, [xb, yb, g - .1], [0, -1, 0], [0, 0, 1], L, h1 + .1, 2.0, .4, 0, group="house")

    def reveal(o, U, w, h, depth, bottom=True):
        U, Z = unit(U), np.array([0, 0, 1.])
        N = np.cross(U, Z)
        o = np.asarray(o, float) + N * .03
        for A, B_, flip in ((o, Z * h, 0), (o + U * w, Z * h, 1), (o, U * w, 1), (o + Z * h, U * w, 0)):
            n, m = 12, 4
            s, t = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m))
            P = A + s[..., None] * B_ - t[..., None] * N * depth
            l = np.linalg.norm(B_)
            b.grid(WALL2, P, np.stack([s * l / 2 + .2, t * depth / 2], -1), np.stack([s * l, t * depth], -1),
                   flip=bool(flip) ^ True, group="house")

    rng = np.random.default_rng(3)
    for k, (p, q, r, s) in enumerate([door] + wins):
        o = np.array([xf, ya + p, g + r])
        reveal(o, [0, 1, 0], q - p, s - r, .3)
        b.beam(TIMBER, [xf - .02, ya + p - .2, g + s + .09], [xf - .02, ya + q + .2, g + s + .09], .24, .2, [0, 0, 1],
               tile=.8, color=shade(.85, .1, rng), seed=60 + k, wob=.008, group="house")
        if k == 0:
            i0 = len(b.parts)
            plank_door(b, o + [-.2, 0, .02], [0, 1, 0], q - p, s - r - .02, seed=8)
            for part in b.parts[i0:]:   # 게임에서 열고 닫을 수 있게 따로 묶는다
                part["group"] = "door"
            for e in (p, q):
                b.beam(TIMBER, [xf - .12, ya + e, g], [xf - .12, ya + e, g + s], .13, .16, [1, 0, 0], tile=.8,
                       color=shade(.8), seed=70, group="house")
        else:
            window(b, o, [0, 1, 0], q - p, s - r, True, k != 3, 80 + k, .18)
    reveal([xb + 3.4, ya, 1.0], [1, 0, 0], 1.0, .9, .3)
    window(b, [xb + 3.4, ya, 1.0], [1, 0, 0], 1.0, .9, True, True, 99, .18)
    b.beam(TIMBER, [xb + 3.2, ya + .02, 1.99], [xb + 4.6, ya + .02, 1.99], .24, .2, [0, 0, 1], tile=.8, seed=98, group="house")
    b.rock(ROCK, [xf + .14, ya + 5.87, g + .05], [.42, 1.25, .2], np.eye(3), 6, .05, 1.8, 301, group="house")
    # 모서리의 큰 돌
    for i in range(7):
        a, c = (.46, .3) if i % 2 else (.3, .46)
        b.rock(ROCK, [xf - a / 2 + .055, ya + c / 2 - .055, g + .16 + i * .355], [a, c, .345], np.eye(3), 6, .05, 1.8,
               310 + i, shade(1.04, .1, rng), "house")
    # 튀어나온 2층을 받치는 장선과 까치발
    z1 = g + h1
    for y in np.arange(ya - jet + .15, yb - .05, .5):
        b.beam(TIMBER, [xf - .5, y, z1 + .1], [xf + jet + .05, y, z1 + .1], .15, .19, tile=.8, seed=int(y * 100) % 9999,
               color=shade(.86, .15, rng), group="house")
    for x in np.arange(xb + .2, xf - .2, .5):
        b.beam(TIMBER, [x, ya + .5, z1 + .1], [x, ya - jet - .05, z1 + .1], .15, .19, tile=.8, seed=int(-x * 100),
               color=shade(.86, .15, rng), group="house")
    b.beam(TIMBER, [xf - .02, ya, z1 - .05], [xf - .02, yb, z1 - .05], .22, .14, tile=.8, seed=5, group="house")
    b.beam(TIMBER, [xb, ya + .02, z1 - .05], [xf, ya + .02, z1 - .05], .22, .14, tile=.8, seed=6, group="house")
    t = np.linspace(0, 1, 8)
    for y in (ya + .15, ya + 3.05, ya + 5.0, ya + 6.75, yb - .15):
        arc = np.stack([xf + .03 + (jet - .06) * t**1.7, np.full(8, y), z1 - .72 + .74 * t**.75], -1)
        b.sweep(TIMBER, arc, .13, .13, [0, 1, 0], tile=.8, seed=int(y * 10), color=shade(.82), group="house")
    z2 = z1 + .2
    b.panel(PLANK, [xf + jet, ya - jet, z2 - .01], [-1, 0, 0], [0, 1, 0], jet + .1, L + jet, 1., .4, group="house", color=(.7, .7, .7, 1))
    b.panel(PLANK, [xf, ya - jet, z2 - .012], [-1, 0, 0], [0, 1, 0], D, jet + .1, 1., .4, group="house", color=(.7, .7, .7, 1))
    b.panel(PLASTER, [xf - .06, ya, z1 - .02], [0, 1, 0], [0, 0, 1], L, .24, 1.9, .2, group="house", color=(.7, .7, .7, 1))
    b.panel(PLASTER, [xb, ya + .06, z1 - .02], [1, 0, 0], [0, 0, 1], D, .24, 1.9, .2, group="house", color=(.7, .7, .7, 1))
    b.panel(PLASTER, [xf, yb - .06, z1 - .02], [-1, 0, 0], [0, 0, 1], D, .26, 1.9, .2, group="house", color=(.7, .7, .7, 1))
    b.beam(TIMBER, [xb, yb + .02, z1 + .1], [xf + jet, yb + .02, z1 + .1], .16, .2, tile=.8, seed=7, group="house")
    # 2층 목조 벽
    LL, DD = L + jet, D + jet
    timber_wall(b, [xf + jet, ya - jet, z2], [0, 1, 0], LL, h2, [1.2, 1.35, 1.0, 1.35, 1.2, 1.35, 1.1],
                windows=(1, 3, 5), braces=((0, "\\"), (2, "x"), (4, "x"), (6, "/"), (1, "x"), (5, "x")), seed=21)
    timber_wall(b, [xb, ya - jet, z2], [1, 0, 0], DD, h2, [1.2, 1.0, 1.3, 1.0, 1.2], windows=(2,),
                braces=((0, "\\"), (1, "x"), (3, "x"), (4, "/")), seed=22)
    b.panel(PLASTER, [xf + jet, yb, z2], [-1, 0, 0], [0, 0, 1], DD, h2, 1.9, .3, 0, group="house")
    b.panel(PLASTER, [xb, yb, z2], [0, -1, 0], [0, 0, 1], LL, h2, 1.9, .5, 0, group="house")
    for x in np.linspace(xb + .1, xf + jet - .1, 5):
        b.beam(TIMBER, [x, yb + .02, z2], [x, yb + .02, z2 + h2], .19, .12, [0, 1, 0], tile=.8, seed=int(-x * 77), group="house")
    # 박공과 지붕
    z3 = z2 + h2
    pitch = np.radians(50)
    mid = (xb + xf + jet) / 2
    rise = DD / 2 * np.tan(pitch)
    over, ov = .45, .5
    for yy, U, o in ((ya - jet, [1, 0, 0], xb), (yb, [-1, 0, 0], xf + jet)):
        front = yy < ya
        sgn = 1 if front else -1
        hole = [(DD / 2 - .42, DD / 2 + .42, .55, 1.45)] if front else []
        b.panel(PLASTER, [o, yy + (.045 * sgn), z3], U, [0, 0, 1], DD, rise, 1.9, .06 if front else .3,
                .018 if front else 0, "white_rough_plaster", openings=hole, uvoff=(.3, .6),
                keep=lambda u, v: v < rise - np.abs(u - DD / 2) * np.tan(pitch) + .08, group="house")
        n = -.0 * sgn
        P = lambda u, v: [o + U[0] * u, yy, z3 + v]
        kw = dict(tile=.8, wob=.005, group="house", chamfer=.018)
        N = [0, -sgn, 0]
        b.beam(TIMBER, P(0, .09), P(DD, .09), .2, .19, N, seed=31, color=shade(.9), **kw)
        for q, hh in ((.2, .75), (.36, 1.6), (.64, 1.6), (.8, .75)):
            top = rise - abs(q - .5) * DD * np.tan(pitch)
            b.beam(TIMBER, P(q * DD, .15), P(q * DD, top), .17, .14, N, seed=int(q * 100), color=shade(.92, .15, rng), **kw)
        b.beam(TIMBER, P(DD / 2, 1.6), P(DD / 2, rise), .17, .14, N, seed=52, color=shade(.88), **kw)
        for v in (.5, 1.52, 2.35):
            half = (rise - v) / np.tan(pitch)
            b.beam(TIMBER, P(DD / 2 - half, v), P(DD / 2 + half, v), .15, .13, N, seed=int(v * 10), color=shade(.9, .1, rng), **kw)
        if front:
            window(b, P(DD / 2 - .42, .55), U, .84, .9, True, False, 120, .08)
        # 박공널
        ey = yy - sgn * ov
        for sd in (-1, 1):
            e = np.array([mid + sd * (DD / 2 + over), ey, z3 - over * np.tan(pitch)])
            r = np.array([mid, ey, z3 + rise])
            up = [sd * np.sin(pitch), 0, np.cos(pitch)]
            b.beam(PLANK, e + np.array(up) * -.02, r + np.array(up) * -.02, .04, .24, up, .5, tile=1., wob=.003,
                   color=shade(.75), seed=130 + sd, group="house")
            for v in (0.02, .5):
                p = np.array([mid + sd * (DD / 2) * (1 - v), yy, z3 + rise * v - .12])
                b.beam(TIMBER, p + [0, sgn * .1, 0], p + [0, -sgn * (ov - .02), 0], .13, .16, tile=.8, seed=140, group="house")
    span = LL + 2 * ov
    run = (DD / 2 + over) / np.cos(pitch)
    y_a = ya - jet - ov
    roof_side(b, [mid + DD / 2 + over, y_a, z3 - over * np.tan(pitch) + .04], [0, 1, 0],
              [-np.cos(pitch), 0, np.sin(pitch)], span, run, True, 9)
    roof_side(b, [mid - DD / 2 - over, y_a + span, z3 - over * np.tan(pitch) + .04], [0, -1, 0],
              [np.cos(pitch), 0, np.sin(pitch)], span, run, False, 10)
    for i, y in enumerate(np.arange(y_a + .15, y_a + span, .3)):
        b.rock(TILE, [mid, y, z3 + rise + .06 - .05 * np.sin(np.pi * (y - y_a) / span)], [.26, .33, .15], np.eye(3), 5, .03, .6, 400 + i,
               (*np.array([.46, .24, .15]) * rng.uniform(.7, 1.15), 1), "roof")
    for y in np.arange(y_a + .3, y_a + span, .55):   # 처마 밑 서까래 끝
        e = np.array([mid + DD / 2 + over - .06, y, z3 - over * np.tan(pitch) - .0])
        s = np.array([-np.cos(pitch), 0, np.sin(pitch)])
        b.beam(TIMBER, e, e + s * .75, .09, .12, [np.sin(pitch), 0, np.cos(pitch)], tile=.8, seed=int(y * 50) + 900, color=shade(.8, .1, rng), group="house")
    # 굴뚝
    cx, cy, cz = mid + .1, ya + 5.6, z3 + rise - 1.3
    for U, o in (([1, 0, 0], [cx - .4, cy - .4]), ([0, 1, 0], [cx + .4, cy - .4]), ([-1, 0, 0], [cx + .4, cy + .4]), ([0, -1, 0], [cx - .4, cy + .4])):
        b.panel(WALL2, [*o, cz], U, [0, 0, 1], .8, 2.7, 1.6, .06, .06, "stone_wall", group="house")
    for i, (dx, dy) in enumerate(((-.25, -.25), (.25, -.25), (.25, .25), (-.25, .25))):
        b.rock(ROCK, [cx + dx, cy + dy, cz + 2.72], [.54, .54, .16], np.eye(3), 5, .08, 1.5, 500 + i, group="house")


def start_wall(b):
    """마을 광장(../square)으로 나가는 문. 두 짝의 널문을 광장 쪽으로 열어 두었다."""
    y, h, W, g, top = Y0 + .3, 3.0, 4.8, 1.25, 2.45
    hole = [(W / 2 - g, W / 2 + g, 0, top + .1)]
    for s in (1, -1):
        b.panel(STONE, [s * W / 2, y + s * .21, -.1], [-s, 0, 0], [0, 0, 1], W, h, 2.3, .05, .07, "castle_wall_slates",
                openings=hole, uvoff=(.15 + .3 * s, .3), group="walls")
        b.panel(STONE, [s * g, y + s * .24, -.1], [0, -s, 0], [0, 0, 1], .48, top + .1, 2.3, .06, .02, "castle_wall_slates", group="walls")
        b.panel(STONE, [s * W / 2, y - s * .21, -.1], [0, s, 0], [0, 0, 1], .42, h, 2.3, .1, .03, "castle_wall_slates", group="walls")
        for i in range(7):         # 문 옆의 큰 돌
            a = (.42, .28)[i % 2]
            for f in (-1, 1):
                b.rock(ROCK, [s * (g + a / 2 - .03), y + f * .16, .10 + i * .355], [a, .26, .345], np.eye(3), 5, .05, 1.8, 640 + i + s * 10 + f * 30, shade(1.03, .1, np.random.default_rng(i)), "walls")
        d = unit([s * np.sin(np.radians(12)), -np.cos(np.radians(12)), 0])      # 열린 문짝
        plank_door(b, [s * (g - .02), y - .26, .06], d * 1.0, g - .06, top - .16, 7, seed=500 + s)
    for f in (-.15, .15):
        b.beam(TIMBER, [-g - .3, y + f, top + .12], [g + .3, y + f, top + .12], .29, .26, tile=.8, seed=700 + int(f * 10), group="house")
    rng = np.random.default_rng(12)
    x, k = -2.4, 0
    while x < 2.35:
        w = min(rng.uniform(.3, .6), 2.4 - x)
        b.rock(ROCK, [x + w / 2, y, h - .06], [w, .6, .16], np.eye(3), 5, .1, 2.3, 600 + k, shade(.95, .1, rng), "walls")
        x += w
        k += 1


def end_gate(b):
    """골목 끝을 막는 나무 울짱. 너머로 들판이 보인다."""
    y = Y1 - .75
    x, z = float(center(y)), float(ground(y))
    rng = np.random.default_rng(77)
    kw = dict(tile=.8, wob=.006, group="gate")
    for dx in (-1.55, 1.55):
        b.beam(TIMBER, [x + dx, y, z - .1], [x + dx, y, z + 1.25], .15, .15, [0, 1, 0], seed=int(rng.integers(999)), color=shade(.95), **kw)
    for h in (.3, .62, .94):
        b.beam(TIMBER, [x - 1.5, y - .03, z + h], [x + 1.5, y - .03, z + h + rng.normal(0, .015)], .035, .11, seed=int(rng.integers(999)), color=shade(1.0, .1, rng), **kw)
    b.beam(TIMBER, [x - 1.4, y - .07, z + .28], [x + 1.4, y - .07, z + .98], .03, .10, seed=5, color=shade(.95), **kw)


def right_height(y):
    """오른쪽 돌담 높이. 집 맞은편은 무너져 낮아서 노을이 길까지 들어온다."""
    y = np.asarray(y, float)
    full = 1.95 + .12 * np.sin(y * .33)
    # 시작하는 곳은 낮은 담으로 시작해 집 앞에서 높아진다
    low = np.clip((4.6 - y) / 1.2, 0, 1) * np.clip((y + 7.2) / .8, 0, 1)
    full = full * (1 - low) + (1.12 + .07 * np.sin(y * 1.1)) * low
    gap = np.clip((y - 7.7) / 1.1, 0, 1) * np.clip((13.2 - y) / 1.3, 0, 1)
    return full * (1 - gap) + (.78 + .1 * np.sin(y * 2.1)) * gap


def left_height(y):
    """왼쪽 돌담 높이. 집 앞마당 쪽은 낮아서 집이 다 보인다."""
    y = np.asarray(y, float)
    low = np.clip((y + 7.2) / .8, 0, 1)
    return np.where(y < HOUSE_Y[0] + 1, 1.62 * (1 - low) + (.98 + .06 * np.sin(y * .9)) * low, 1.85)


def build():
    import inn   # 여관은 이 파일의 문과 창을 가져다 쓴다
    b = Builder()
    street(b)
    garden_wall(b, 1, Y0, ARCH_Y - .3, right_height, STONE, seed=1)
    garden_wall(b, -1, Y0, HOUSE_Y[0] - .02, left_height, STONE, seed=2)
    garden_wall(b, -1, HOUSE_Y[1], ARCH_Y - .3, left_height, STONE, seed=3)
    garden_wall(b, 1, ARCH_Y + .3, Y1, lambda y: 1.0 + 0 * y, STONE, seed=4)
    garden_wall(b, -1, ARCH_Y + .3, inn.AT_Y + .15, lambda y: 1.0 + 0 * y, STONE, seed=5)
    garden_wall(b, -1, inn.AT_Y + inn.L * np.cos(inn.ANGLE) - .1, Y1, lambda y: 1.0 + 0 * y, STONE, seed=6)
    gate_arch(b)
    house(b)
    inn.build(b)
    start_wall(b)
    end_gate(b)
    return b


if __name__ == "__main__":
    import collections
    b = build()
    n = collections.Counter()
    area = collections.Counter()
    for p in b.parts:
        n[p["mat"]] += len(p["f"]) * 2
        area[p["mat"]] += np.prod(p["lm"].max(0)) * p["density"] ** 2
    print(dict(n), sum(n.values()), {k: round(v) for k, v in area.items()}, round(sum(area.values())))
    print("texel", b.pack(2048, .02))
