"""산꼭대기의 옛 성(0.1.74): 동쪽 산허리의 문, 돌관이 늘어선 지하의 큰 방, 마당으로 오르는 층계, 허물어진 마당. 원점은 lord.py의 KEEP, 바닥 0은 지하 방의 바닥(FLOOR), 마당은 TOP"""
import numpy as np
from lord_lawn import *          # noqa: F403
from lord_lawn import V, H, UP, TAU, put, solid, skin, beam, log, block, stone, turn, ring, rod, fbm, both, rng, face, Side, banner, lantern, stat, greathelm, stump, heap, OUT
from places import pierced
from wind_places import bowl
TOP = 10.; W1, W2, ROOM0, ROOM1, DOOR = 9., 3.5, 14., 50., 64.


def vault(n, x0, x1, zc, half, spring, rise, tone=.5, step=1.5, s="oldwall"):
    a = np.linspace(0, np.pi, 15); X = np.linspace(x0, x1, max(2, int((x1 - x0) / step) + 1)); skin(n, s, np.stack([np.stack([np.full(15, x), spring + rise * np.sin(a) + .06 * fbm(np.full(15, x * .8), a * 3, 5, 2), zc + half * np.cos(a)], -1) for x in X]), 2.3, out=-UP, tone=tone)


def rib(n, p, half, spring, rise, axis, g, w=.5):
    """무지개 모양으로 쌓은 돌. axis 0이면 x를, 2면 z를 가로지른다"""
    m = 13
    for k in range(m):
        a = (k + .5) / m * np.pi; c = np.array(p, float); c[axis] += np.cos(a) * half; c[1] = spring + np.sin(a) * rise - .08; d = np.array([-np.sin(a) * half, np.cos(a) * rise]); L = np.hypot(*d) * np.pi / m * 1.06; d /= np.hypot(*d); q = list(block((L, .5, w), int(g.integers(999)), sub=1))
        for f in (0, 3): x, y, z = np.array(q[f]).T; u, h = x * d[0] - y * d[1], x * d[1] + y * d[0]; q[f] = np.stack([u, h, z] if axis == 0 else [z, h, u], -1)
        q[0] = q[0] + c; q[1] = H.fix(q[0], q[1], q[3]); put(n, "oldrock", tuple(q), tone=g.uniform(.6, .9))


def oldhall():
    n = "oldhall"; g = rng(3001)
    def wallx(z, x0, x1, y0, y1, o, tone=.75, seed=1): a, b = ((x0, z), (x1, z)) if o > 0 else ((x1, z), (x0, z)); face(n, "oldwall", a, b, y0, y1, (0, o), 2.3, tone, seed, rough=.09)
    def wallz(x, z0, z1, y0, y1, o, tone=.75, seed=1): face(n, "oldwall", (x, z0), (x, z1), y0, y1, (o, 0), 2.3, tone, seed, rough=.09)
    # 큰 방
    for e in (-1, 1): wallx(e * W1, ROOM0, ROOM1, -.4, 6.4, -e, .7, 5 + e); solid(n, ((ROOM0 + ROOM1) / 2, 4, e * (W1 + 1.)), (ROOM1 - ROOM0 + 2, 11, 2.))
    for x, o in ((ROOM0, 1), (ROOM1, -1)):
        h = 4. if o > 0 else W2
        for e in (-1, 1): wallz(x, *sorted((e * h, e * W1)), -.4, 8.6, o, .7, 9 + o); solid(n, (x - o * .8, 4, e * (h + W1) / 2), (1.6, 11, W1 - h))
        z = np.linspace(-h, h, 15); lo = 3.1 + (2.9 if o < 0 else 3.4) * np.sqrt(np.clip(1 - (z / h) ** 2, 0, 1)); skin(n, "oldwall", np.stack([np.stack([np.full(15, x), lo * (1 - f) + 8.6 * f, z], -1) for f in (0, .5, 1)], 1), 2.3, out=V(o, 0, 0), tone=.65); rib(n, (x + o * .12, 0, 0), h, 3.1, 2.9 if o < 0 else 3.4, 2, g)
    vault(n, ROOM0, ROOM1, 0, 4.5, 4.9, 3.3); [vault(n, ROOM0, ROOM1, e * 6.75, 2.25, 4.9, 1.9, .42) for e in (-1, 1)]; P = np.arange(17., 48., 6.)
    for x in P:
        for e in (-1, 1):
            c = (x, 0, e * 4.5); ring(n, "oldrock", c, [(1.0, -.2), (1.0, .28), (.82, .42), (.66, .55), (.62, 4.2), (.78, 4.4), (.98, 4.75), (.98, 5.05)], 18, .8); solid(n, (x, 3, e * 4.5), (1.25, 7, 1.25)); rib(n, (x, 0, e * 6.75), 2.2, 4.9, 1.8, 2, g)
        rib(n, (x, 0, 0), 4.4, 4.9, 3.2, 2, g, .6)
    for a, b in zip(P, P[1:]): [(rib(n, ((a + b) / 2, 0, e * 4.5), 2.9, 4.9, 1.8, 0, g, .7), skin(n, "oldwall", np.stack([np.stack([np.full(2, x), np.array([4.9 + 1.75 * np.sqrt(max(0, 1 - ((x - (a + b) / 2) / 2.9) ** 2)), 8.]), np.full(2, e * 4.5 - s * .3)], -1) for x in np.linspace(a, b, 13)]), 2.3, out=V(0, 0, -s), tone=.5)) for e in (-1, 1) for s in (-1, 1)]
    # 벽을 따라 누운 돌관과 그 위의 기사
    d = np.load(f"{OUT}/lord_guard.npz")
    for i, (x, e) in enumerate([(x, e) for x in P[:-1] + 3. for e in (-1, 1)]):
        c = V(x, 0, e * 7.5); open_ = i in (3, 6); put(n, "oldrock", turn(block((2.7, .95, 1.2), i + 3, sub=3), 0, (x, .42, e * 7.5)), tone=.85); solid(n, (x, .6, e * 7.5), (2.8, 1.5, 1.3))
        if open_: put(n, "dark", turn(block((2.2, .04, .8), 2, sub=1), 0, (x, .90, e * 7.5)), tone=.1); put(n, "oldrock", turn(block((2.8, .22, 1.3), i, sub=3), .35, (x + .3, .32, e * 7.5 - e * 1.1)), tone=.8); continue
        put(n, "oldrock", turn(block((2.85, .2, 1.34), i, sub=3), 0, (x, .98, e * 7.5)), tone=.95); v, t, nn = d["v"].astype(float), d["t"], d["n"].astype(float); L = lambda q: np.stack([q[:, 1] * 1, q[:, 2], -q[:, 0]], -1) * [e, 1, e]; w = L(v) + [x - e * .95, 1.28, e * 7.5]; m = L(nn); put(n, "oldrock", (w, H.fix(w, t, m), v[:, :2] / .9, m, d["shade"]), tone=.95)
        put(n, "oldrock", beam((x - e * .9, 1.62, e * 7.5), (x + e * .45, 1.66, e * 7.5), .05, .12, 2), tone=.95); put(n, "oldrock", beam((x + e * .28, 1.67, e * 7.5 - .25), (x + e * .28, 1.67, e * 7.5 + .25), .06, .07, 2), tone=.95); k = len(H.S.get((n, "oldrock"), [])); greathelm(n, (0, 0, 0), 0, i % 3, tone=.95)
        for s in ("oldrock", "dark"):          # 눕힌다
            parts = H.S[(n, s)]; i0 = k if s == "oldrock" else len(parts) - 2
            for j in range(i0, len(parts)): q = list(parts[j]); q[0] = L(np.array(q[0])) + [x + e * .57, 1.28, e * 7.5]; q[3] = L(np.array(q[3])); parts[j] = tuple(q)
    # 널길
    for e in (-1, 1): wallx(e * W2, ROOM1, DOOR, -.4, 3.3, -e, .7, 15 + e); solid(n, ((ROOM1 + DOOR) / 2, 3, e * (W2 + 1.2)), (DOOR - ROOM1, 9, 2.4))
    vault(n, ROOM1, DOOR, 0, W2, 3.1, 2.9); [rib(n, (x, 0, 0), W2, 3.1, 2.8, 2, g) for x in (53.5, 57, 60.5)]
    # 바닥
    for lo, hi, w in ((ROOM0 - .5, ROOM1, W1), (ROOM1, DOOR + 6, W2)):
        for a in np.arange(lo, hi, 2.0):
            for b in np.arange(-w, w - .2, w * 2 / round(w * 2 / 1.9)): put(n, "slab", turn(block((1.96, .26, w * 2 / round(w * 2 / 1.9) - .04), int(g.integers(9999)), sub=1), g.normal(0, .012), (a + 1., -.06 + g.uniform(-.025, .03), b + w / round(w * 2 / 1.9))), tone=g.uniform(.5, .85))
    solid(n, (32, -.4, 0), (38, .9, 19)); solid(n, (60, -.4, 0), (22, .9, 8)); skin(n, "dark", np.array([[(13, -.16, -9), (13, -.16, 9)], [(70, -.16, -9), (70, -.16, 9)]], float), 2, out=UP, tone=.1)
    # 마당으로 오르는 층계
    m = 34; X = lambda k: 14. - k * 19. / m
    for k in range(m): x, y = X(k + .5), (k + 1) * TOP / m; put(n, "slab", turn(block((.72, .34, 7.9), k, sub=2), g.normal(0, .004), (x, y - .17, 0)), tone=g.uniform(.6, .95))
    for k in range(17): x = X(2 * k + 1); y = (2 * k + 1.5) * TOP / m; solid(n, (x, y - 1.05, 0), (19 / 17 + .05, 2.1, 7.9))
    v = np.array([(14.3, .02, -3.9), (14.3, .02, 3.9), (-5., TOP + .02, 3.9), (-5., TOP + .02, -3.9)]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))
    for e in (-1, 1): wallx(e * 4., -6, 14, -.4, TOP + .9, -e, .8, 21 + e); wallx(e * 4.7, -6, 8, TOP - 1, TOP + .9, e, .85, 23 + e); [put(n, "oldrock", turn(block((1.1, .3, .9), int(x * 7 + 60), sub=2), g.normal(0, .02), (x, TOP + 1.0, e * 4.35)), tone=g.uniform(.7, 1)) for x in np.arange(-5.5, 8, 1.12)]; solid(n, (4, TOP / 2 + .3, e * 4.6), (20, TOP + 1.5, 1.2))
    wallz(8., -4, 4, 7.9, TOP + .9, -1, .7, 25); [put(n, "oldrock", turn(block((.9, .3, 1.1), int(z * 7 + 60), sub=2), 0, (8.3, TOP + 1.0, z)), tone=.85) for z in np.arange(-3.9, 4.2, 1.1)]; vault(n, 8., ROOM0, 0, 4., 6.0, 1.9, .45); [wallx(e * 4., 8, 14, 5.9, 8, -e, .5, 26) for e in (-1, 1)]; solid(n, (8.4, TOP + .4, 0), (.8, 1.6, 8))
    # 지붕이 된 돌마당과, 산허리로 드러난 벽
    x, z = np.meshgrid(np.linspace(8.5, DOOR, 29), np.linspace(-13.5, 13.5, 15), indexing="ij"); skin(n, "cobble", np.stack([x, TOP + .05 + .05 * fbm(x * .5, z * .5, 7, 2), z], -1), 1.9, out=UP, tone=.7); solid(n, (39 - 1.5, TOP - .55, 0), (58, 1.2, 27))
    for e in (-1, 1): wallx(e * 13.5, 34, DOOR, -3, TOP + .2, e, .9, 31 + e); [put(n, "oldrock", turn(block((1.5, .9, 1.6), int(g.integers(999)), sub=2), 0, (x, TOP + .1 - y * .9 + .3, e * (13.6 + .10 * y))), tone=g.uniform(.6, .95)) for x in (44, 52, 60) for y in range(13)]; solid(n, (52, 4, e * 12.9), (26, 14, 1.4))
    z = np.linspace(-W2, W2, 21); lo = 3.1 + 2.9 * np.sqrt(np.clip(1 - (z / W2) ** 2, 0, 1)); skin(n, "oldwall", np.stack([np.stack([np.full(21, DOOR), lo * (1 - f) + (TOP + .2) * f, z], -1) for f in np.linspace(0, 1, 5)], 1), 2.3, out=V(1, 0, 0), tone=.9)
    for e in (-1, 1): wallz(DOOR, *sorted((e * W2, e * 13.5)), -3, TOP + .2, 1, .9, 41 + e); solid(n, (DOOR - .7, 4, e * (W2 + 13.5) / 2), (1.4, 13, 13.5 - W2))
    for r in range(3): k = W2 + .15 + r * .42; [put(n, "oldrock", turn(block((.5, .52, .62), i + r * 20, sub=2), 0, (DOOR + .55 - r * .2, 3.1 + np.sin(a) * k * .84, np.cos(a) * k)), tone=g.uniform(.7, 1)) for i, a in enumerate((np.arange(19) + .5) / 19 * np.pi)]; [put(n, "oldrock", log((DOOR + .5 - r * .2, -.3, e * k), (DOOR + .5 - r * .2, 3.1, e * k), .2, r, sides=9)[0], tone=.9) for e in (-1, 1)]
    for i, zz in enumerate(np.arange(-13, 13.3, 1.45)): h = (.5 + .5 * np.sin(i * 1.3)) * 1.6; [put(n, "oldrock", turn(block((1.2, .5, 1.35), int(g.integers(999)), sub=2), g.normal(0, .05), (DOOR - .5, TOP + .3 + .5 * k, zz)), tone=g.uniform(.6, 1)) for k in range(int(h / .5))]
    for e in (-1, 1): put(n, "plank", beam((DOOR - .6, .1, e * 3.3), (DOOR - 2.9 + (e > 0) * .6, 4.2 - (e > 0) * 2, e * 3.1), .1, .9, 2), tone=.4); put(n, "plank", beam((DOOR - 1.2, .1, e * 3.3), (DOOR - 1.5, 4.9 - (e > 0) * 2.4, e * 3.35), .1, .9, 4), tone=.45); heap(n, DOOR + 3.5, e * 6.5, 26, 2.6, .9, 3010 + e, .9)
    for x, e in ((60, -1), (54, 1)): bowl(n, (x, 1.9, e * 3.0))
    for x in (20, 32, 44): [bowl(n, (x, 0, e * 3.1), True) for e in (-1, 1)]
    for i in range(60): a = g.uniform(15, 62); s = g.uniform(.12, .5); w = (W1 if a < 49 else W2) - .5; put(n, "oldrock", turn(stone((s * 1.3, s, s), i % 11, sub=2), i, (a, s * .25, g.choice([-1, 1]) * w * g.uniform(.75, 1))), tone=g.uniform(.5, .9))
    for i, x in enumerate((23, 35, 47)): [banner(n, "sable", (x, 6.3, e * 4.15), 1.1, 3.0, (1, 0, 0), i, .9) for e in (-1, 1)]
    for (p, s), parts in H.S.items():          # 안으로 들수록 어둡다
        if p == n and s not in ("solid", "ember"):
            for v, t, uv, nn, c in parts: into = (v[:, 1] < 9.2) & (np.abs(v[:, 2]) < np.where(v[:, 0] < 50.2, 9.7, 4.3)) & (v[:, 0] < DOOR - .1) & (v[:, 0] > -5); c[:, 0] *= np.where(into, np.interp(v[:, 0] + 0 * v[:, 1], [-5, 4, 11, 17, 48, 56, 63], [.8, .55, .40, .30, .30, .5, .95]), 1.)


def oldyard():
    """허물어진 마당: 서쪽의 큰 창이 남은 벽과 돌 옥좌, 부러진 탑 셋. 높이 0은 마당"""
    n = "oldyard"; g = rng(3031); cx = -32.; at = lambda a, r=30.: V(cx + np.cos(a) * r, np.sin(a) * r)
    runs = ((.62, 1.25, (5, 8.5, 9, 7)), (1.45, 2.1, (9, 10.5, 8, 9)), (2.3, 2.72, (9, 11, 12)), (3.56, 4.0, (12, 10, 8.5)), (4.2, 4.8, (8, 5, 3.2, 6)), (5.0, 5.66, (7, 8.5, 5, 2.4)))
    for i, (a, b, tops) in enumerate(runs): p, q = at(a), at(b); L = np.hypot(*(q - p)); pierced(n, p, q, list(tops), 1.7, [(L * f, .7, 2.6, 4.6) for f in (.3, .7) if np.interp(f, np.linspace(0, 1, len(tops)), tops) > 7.4], 3040 + i, low=-4.); [heap(n, *(at(a + (b - a) * f, 27.5)), 14, 2.2, .8, 3050 + i * 3 + k, .7) for k, f in enumerate((.2, .8))]
    for a, R, h, br, s in ((1.35, 3.8, 15., 6., 1), (2.2, 4.4, 21., 7., 2), (4.1, 4.2, 12., 6., 3), (4.9, 3.5, 7., 3., 4)): p = at(a, 31.); stump(n, *p, R, h, br, 3060 + s, a + 2.6)
    # 서쪽: 지붕이 날아간 큰 방의 끝벽
    x = cx - 29.5; pierced(n, (x, -9.5), (x, 9.5), [9, 13.5, 16.5, 15.2, 11.5, 7], 1.9, [(4.6, .9, 3.4, 7.4), (9.5, 1.9, 3.4, 9.0), (14.4, .9, 3.4, 6.2)], 3071, low=-4.)
    for e in (-1, 1): pierced(n, (x, e * 9.5), (x + 15, e * 9.5), [9 - 2 * (e > 0), 6.5, 7.2, 3.5, 1.6], 1.5, [(5., .7, 2.4, 4.)], 3073 + e, low=-4.); [ring(n, "oldrock", (x + 5 + 5 * k, 0, e * 5.6), [(.9, -.3), (.9, .3), (.62, .5), (.56, (5.5, 2.6, 1.1)[k] + e * .4), (.3, (5.6, 2.8, 1.3)[k] + e * .4)], 16, .85) for k in range(3)]; [solid(n, (x + 5 + 5 * k, 1, e * 5.6), (1.3, 5, 1.3)) for k in range(3)]
    for k in range(3): put(n, "slab", turn(block((4.6 - k * .9, .3, 7.5 - k * 1.5), k, sub=3), 0, (x + 3.4 - k * .25, .1 + k * .28, 0)), tone=.85); solid(n, (x + 3.4 - k * .25, .0 + k * .28, 0), (4.6 - k * .9, .5, 7.5 - k * 1.5))
    X = x + 2.6; [put(n, "oldrock", turn(block(s, i + 5, sub=3), 0, (X + p[0], .8 + p[1], p[2])), tone=.95) for i, (s, p) in enumerate((((1.3, .7, 1.5), (.3, .4, 0)), ((.45, 3.2, 1.7), (-.5, 1.7, 0)), ((1.2, .9, .3), (.25, .95, .8)), ((1.2, .9, .3), (.25, .95, -.8)), ((.5, .7, 1.1), (-.5, 3.5, 0))))]; solid(n, (X, 2.2, 0), (1.4, 3.6, 1.8)); [both(n, "sable", np.stack([np.stack([np.full(5, x + 1.15) + .1 * np.sin(u * 4 + f * 5), np.full(5, 9.5 - f * 5.5 * (1 - .2 * np.abs(np.sin(u * 7)))), e * 5.6 + u * .8], -1) for u in [np.linspace(-1, 1, 5)] for f in np.linspace(0, 1, 9)]), 1, .9, .8) for e in (-1, 1)]
    for i in range(40): a, r = g.uniform(0, TAU), g.uniform(8, 28); s = g.uniform(.15, .6); p = at(a, r); put(n, "oldrock", turn(block((s * 1.4, s * .7, s), i, sub=2), i, (p[0], s * .2, p[1])), tone=g.uniform(.6, .95))
    for i in range(9): a = i / 9 * TAU + .35; p = at(a, 15.5); log_ = g.uniform(1.2, 2.3); put(n, "rust", log((p[0], -.2, p[1]), (p[0] + g.normal(0, .25), log_, p[1] + g.normal(0, .25)), .022, i, sides=6)[0], tone=.8)          # 꽂힌 채 녹슨 창들


OLD = [oldhall, oldyard]
