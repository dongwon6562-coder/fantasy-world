"""벌판과 깊은 숲에 남은 것들.

/root/bv/bin/python art/wilds/things.py   -> game/wilds/models/things.glb
마디 이름은 <조각>__<재질>, 원점은 땅이고 y가 위다. solid는 그리지 않고 부딪히기만 하는 면이다.
조각: tower 무너진 망루(문은 +z), menhir_a~c 선돌, altar 선돌 가운데의 돌상, arch 돌다리(x를 따라, 원점은 길바닥의 높이), farm 불탄 농가(문은 -z),
     fence 부러진 울타리, well 우물, cart 부서진 수레, sword 꽂힌 칼, spear 꽂힌 창, shield 버려진 방패, flag 찢어진 깃발, cave 바위굴, chest_seat 궤짝 자리
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, p) for p in ("../mountain", "../house", "../forest", "../alley")]
import importlib.util                   # noqa: E402
_spec = importlib.util.spec_from_file_location("mountain_things", os.path.join(HERE, "../mountain/things.py"))
M = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M)            # art/mountain/things.py
from geo import fbm                     # noqa: E402
H, put, block, turn, beam, log, stick, cloth, stone = M.H, M.put, M.block, M.turn, M.beam, M.log, M.stick, M.cloth, M.stone
TAU = 2 * np.pi


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def solid(piece, middle, size, yaw=0.0):
    """부딪히는 상자"""
    x, y, z = np.array(size) / 2
    v = np.array([(a, b, c) for a in (-x, x) for b in (-y, y) for c in (-z, z)], float)
    c, s = np.cos(yaw), np.sin(yaw)
    v = np.stack([v[:, 0] * c + v[:, 2] * s, v[:, 1], -v[:, 0] * s + v[:, 2] * c], -1) + middle
    t = np.array([(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)])
    put(piece, "solid", (v, t, v[:, :2], v * 0 + [0, 1, 0], np.ones(8)))


def skin(piece, surface, P, size=2.0, out=None, ao=None, tone=.85, uv=None):
    """점의 격자를 덮는 면. out은 바깥쪽을 알려 주는 점마다의 방향"""
    v, t, u, n, s = cloth(P, size, ao)
    if out is not None:
        out = np.broadcast_to(out, P.shape).reshape(-1, 3)
        n = np.where((n * out).sum(1, keepdims=True) < 0, -n, n)
        t = H.fix(v, t, n)
    put(piece, surface, (v, t, uv.reshape(-1, 2) if uv is not None else u, n, s), tone=tone)


def wall(piece, a, b, tops, thick=.6, low=-.5, surface="wall", caps=True, seed=0, holes=()):
    """돌을 쌓은 곧은 담. tops는 길이를 따라 고르게 나눈 윗선. 위에는 흩어진 돌을 얹는다. holes: (처음, 끝, 아래, 위)"""
    g = np.random.default_rng(seed)
    a, b = np.array(a, float), np.array(b, float)
    L = np.linalg.norm(b - a)
    way = (b - a) / L
    side = np.array([-way[1], way[0]])
    n = max(int(L / .22), 3)
    d = np.linspace(0, L, n + 1)
    top = np.interp(d, np.linspace(0, L, len(tops)), tops)
    top = top + .12 * np.round(fbm(d * 1.9 + seed, d * 0, seed + 3, 2) * 2.4)
    rows = np.linspace(0, 1, 12)
    for s in (-1, 1):
        base = a + way * d[:, None] + side * s * thick / 2
        y = low + (top[:, None] - low) * rows
        bump = .035 * fbm(d[:, None] * 1.6 + 9 * s, y * 1.6, 17 + seed, 3)
        P = np.stack([base[:, None, 0] + side[0] * s * bump, y, base[:, None, 1] + side[1] * s * bump], -1)
        uv = np.stack(np.broadcast_arrays(d[:, None] / 2.3, -y / 2.3), -1)
        dark = np.clip(.45 + .55 * (y + .1) / 1.1, .45, 1)
        skin(piece, surface, P, out=np.array([side[0] * s, 0, side[1] * s]), ao=dark, tone=.9, uv=uv)
    for i in range(n):                    # 윗면: 돌 하나하나
        if i % 2 and L > 1:
            continue
        p = a + way * (d[i] + .2)
        for k in (-1, 1) if thick > .45 else (0,):
            w = g.uniform(.34, .56)
            q = p + side * k * thick * .25
            put(piece, "rock", turn(block((w, g.uniform(.16, .28), thick * (.62 if k else 1.1)), int(g.integers(9999)), sub=2), np.arctan2(-way[1], way[0]) + g.normal(0, .12), (q[0], min(top[i], top[i + 1]) + g.uniform(-.02, .07), q[1])), tone=g.uniform(.5, 1))
    for e, s in ((a, -1), (b, 1)):        # 끝면의 모서리돌
        y, h = low, top[0] if s < 0 else top[-1]
        while y < h:
            k = g.uniform(.2, .3)
            put(piece, "rock", turn(block((g.uniform(.4, .62), k * 1.08, thick * 1.05), int(g.integers(9999)), sub=2), np.arctan2(-way[1], way[0]), (e[0] - way[0] * s * .12, y + k / 2, e[1] - way[1] * s * .12)), tone=g.uniform(.55, 1))
            y += k
    m = (a + b) / 2
    solid(piece, (m[0], (low + top.mean()) / 2, m[1]), (L, top.mean() - low, thick), np.arctan2(-way[1], way[0]))


def rubble(piece, x, z, count, spread, big, seed, y=0.0):
    g = np.random.default_rng(seed)
    for i in range(count):
        a, r = g.uniform(0, TAU), spread * np.sqrt(g.random())
        s = big * np.exp(g.normal(-.5, .4))
        put(piece, "rock", turn(block((s * 1.3, s * .8, s), seed * 71 + i, sub=2), g.uniform(0, 6), (x + r * np.cos(a), y + s * .22, z + r * np.sin(a))), tone=g.uniform(.5, 1))


def tower():
    """한쪽이 무너진 둥근 망루. 벽을 따라 돌계단이 꼭대기의 발코니까지 오른다"""
    g = np.random.default_rng(3)
    R0, R1, W = 4.5, 3.65, 96
    a = np.linspace(0, TAU, W + 1)
    # 윗선: 문의 반대쪽 오른편이 허물어졌다. 각도 0은 +x, 문은 +z(π/2)
    gone = np.exp(-(np.angle(np.exp(1j * (a - 5.95))) / .72) ** 2)
    top = 11.6 - 6.9 * gone + .30 * np.round(2.2 * fbm(np.cos(a) * 3, np.sin(a) * 3, 41, 2))
    stair = .10 + ((a - np.pi / 2 - .5) % TAU) / .118 * .215          # 계단이 지나는 데는 그 높이까지 벽이 남아 있다
    top = np.maximum(top, np.where(stair < 9.8, stair + .1, 0))
    top[-1] = top[0]
    door = np.abs(np.angle(np.exp(1j * (a - np.pi / 2)))) < .155
    rows = np.linspace(0, 1, 34)
    for R, s in ((R0, 1), (R1, -1)):
        y = -1.2 + (top[:, None] + 1.2) * rows
        r = R + s * .05 * fbm(a[:, None] * 6, y * 1.4, 43 + s, 3) + (.22 * np.clip(1 - (y + 1) / 2.4, 0, 1) if s > 0 else 0)
        P = np.stack([np.cos(a)[:, None] * r, y, np.sin(a)[:, None] * r], -1)
        uv = np.stack(np.broadcast_arrays((a * R / 2.3)[:, None], -y / 2.3), -1)
        dark = np.clip(.5 + .5 * y / 1.4, .5, 1) if s > 0 else np.clip(.35 + .65 * (y - 2) / 8, .35, 1)
        v, t, u, n, sh = cloth(P, 2.0, dark)
        o = np.stack([np.cos(a), a * 0, np.sin(a)], -1)[:, None].repeat(len(rows), 1).reshape(-1, 3) * s
        n = np.where((n * o).sum(1, keepdims=True) < 0, -n, n)
        t = H.fix(v, t, n)
        k = t // len(rows)
        mid = v[t].mean(1)
        hole = door[np.clip(k, 0, W)].all(1) & (mid[:, 1] < 2.62) & (mid[:, 1] > -1)
        for q, lo, hi in ((.2, 4.6, 5.8), (2.4, 6.4, 7.6), (3.9, 8.0, 9.2)):          # 좁은 창
            hole |= (np.abs(np.angle(np.exp(1j * (np.arctan2(mid[:, 2], mid[:, 0]) - q)))) < .06) & (mid[:, 1] > lo) & (mid[:, 1] < hi)
        put("tower", "wall", (v, t[~hole], uv.reshape(-1, 2), n, sh), tone=.9)
    ring = lambda q, r, y: (np.cos(q) * r, y, np.sin(q) * r)
    for i in range(0, W, 2):               # 허물어진 윗선의 돌
        q = a[i] + .02
        for r in (R0 - .22, R1 + .22):
            y = min(top[i], top[i + 1])
            for k in range(1 + (g.random() < .35)):
                put("tower", "rock", turn(block((g.uniform(.42, .6), .3, .46), int(g.integers(9999)), sub=2), -q + np.pi / 2 + g.normal(0, .1), ring(q, r, y + .08 + k * .26)), tone=g.uniform(.5, 1))
    for s in (-1, 1):                      # 문설주와 인방
        q = np.pi / 2 + s * .185
        for y in np.arange(-.5, 2.3, .34):
            put("tower", "rock", turn(block((g.uniform(.34, .46), .36, R0 - R1 + .22), int(g.integers(9999)), sub=2), -q + np.pi / 2, ring(q, (R0 + R1) / 2, y + .17)), tone=g.uniform(.6, 1))
    put("tower", "rock", turn(block((2.1, .46, R0 - R1 + .28), 77, sub=3), 0, (0, 2.55, (R0 + R1) / 2)), tone=.8)
    # 계단: 문 왼쪽에서 시작해 벽을 따라 한 바퀴 넘게 돈다
    n, rise, begin, step = 46, .215, np.pi / 2 + .5, .118
    for i in range(n):
        q = begin + i * step
        y = .10 + i * rise
        put("tower", "slab", turn(block((.62, .24, 1.28), 300 + i, sub=2), -q + np.pi / 2, ring(q, R1 - .52, y - .06)), tone=g.uniform(.6, 1))
    # 부딪히는 비탈
    q = begin + np.linspace(-1.2, n + .3, 60) * step
    y = np.clip(.12 + (q - begin) / step * rise, -.1, .12 + (n - 1) * rise)
    V, T = [], []
    for r in (R1 + .1, R1 - 1.14):
        V.append(np.stack([np.cos(q) * r, y + .06, np.sin(q) * r], -1))
    v = np.vstack(V); k = np.arange(59)
    t = np.concatenate([np.stack([k, k + 1, k + 61], -1), np.stack([k, k + 61, k + 60], -1)])
    v2 = np.vstack([v, v[60:] - [0, 1.1, 0]])          # 안쪽 옆면
    t = np.concatenate([t, np.stack([k + 60, k + 61, k + 121], -1), np.stack([k + 60, k + 121, k + 120], -1)])
    put("tower", "solid", (v2, t, v2[:, :2], v2 * 0 + [0, 1, 0], np.ones(len(v2))))
    # 꼭대기의 바닥: 무너지지 않은 쪽 절반에 두꺼운 널을 깔았다
    end = begin + (n - 1) * step
    Y = .12 + (n - 1) * rise
    from_, upto = end + .05, end + 2.35
    for j in range(17):
        q = from_ + (upto - from_) * j / 16
        put("tower", "plank", beam(ring(q, R1 + .1, Y - .02), ring(q + g.normal(0, .02), 1.0 + g.uniform(0, .5), Y - .02 + g.normal(0, .01)), .30, .07, j, size=.9), tone=g.uniform(.6, 1))
        put("tower", "plank", beam(ring(q + .07, R1 + .1, Y - .02), ring(q + .10, 2.0 + g.uniform(0, .3), Y - .02), .34, .065, 50 + j, size=.9), tone=g.uniform(.6, 1))
    for q in (from_ + .2, from_ + 1.15, upto - .15):
        put("tower", "timber", beam(ring(q, R1 + .2, Y - .17), ring(q, .8, Y - .17), .24, .24, int(q * 9), size=.9), tone=.7)
        put("tower", "timber", beam(ring(q, R1 + .1, Y - 1.5), ring(q, 2.0, Y - .25), .16, .16, int(q * 7), size=.9), tone=.6)
    q = np.linspace(end - .01, upto + .05, 24)
    v = np.vstack([np.stack([np.cos(q) * r, q * 0 + Y + .03, np.sin(q) * r], -1) for r in (R1 + .1, .9)]); k = np.arange(23)
    put("tower", "solid", (v, np.concatenate([np.stack([k, k + 1, k + 25], -1), np.stack([k, k + 25, k + 24], -1)]), v[:, :2], v * 0 + [0, 1, 0], np.ones(len(v))))
    for i in range(36):                    # 벽
        q = (i + .5) / 36 * TAU
        h = np.interp(q, a, top) + (0 if gone[int(q / TAU * W)] > .2 else .9)
        lo = 2.35 if abs(np.angle(np.exp(1j * (q - np.pi / 2)))) < .13 else -1.2
        solid("tower", ring(q, (R0 + R1) / 2, (h + lo) / 2), (.86, h - lo, R0 - R1), -q + np.pi / 2)
    f = np.linspace(0, 1, 9)[:, None] * R1
    b = np.linspace(0, TAU, 33)[None]
    skin("tower", "ground", np.stack([np.cos(b) * f, .06 + .05 * fbm(np.cos(b) * f, np.sin(b) * f, 51, 2), np.sin(b) * f], -1), 1.6, out=np.array([0, 1., 0]), ao=.45 + .3 * (1 - f / R1) * np.ones((9, 33)), tone=.7)
    rubble("tower", 1.7, -1.6, 34, 1.6, .55, 5)
    rubble("tower", 5.9, -5.0, 60, 2.8, .7, 6, -.35)
    rubble("tower", -1.4, 5.6, 10, 1.2, .3, 8, -.1)


def menhir(name, size, seed, bend=.1):
    """세월에 닳은 선돌. 한쪽 면에 소용돌이 무늬가 얕게 남아 있다"""
    v, t, uv, n, s = stone((2, 2, 2), seed, sub=5)
    v = np.sign(v) * np.abs(v / np.abs(v).max(0)) ** .55
    y = (v[:, 1] + 1) / 2
    w = 1 - .34 * y ** 1.8 + .07 * np.sin(y * 7 + seed)
    p = np.stack([v[:, 0] * w * size[0] / 2 + bend * np.sin(y * 2.4) * size[0], y * (size[1] + .7) - .7, v[:, 2] * (w * .5 + .5) * size[2] / 2], -1)
    p += n * (.055 * fbm(p[:, 0] * 2 + p[:, 2] * 3, p[:, 1] * 1.6, seed, 4))[:, None] * 1.6
    x0, y0 = p[:, 0] - bend * .8 * size[0], p[:, 1] - size[1] * .62          # 새긴 소용돌이
    r, a = np.hypot(x0, y0), np.arctan2(y0, x0)
    cut = np.exp(-(np.abs(((r * 9 + a / TAU) % 1) - .5) / .16) ** 2) * (r < size[0] * .36) * (n[:, 2] > .5)
    p[:, 2] -= cut * .035
    f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    nn = np.zeros_like(p)
    for i in range(3):
        np.add.at(nn, t[:, i], f)
    nn /= np.linalg.norm(nn, axis=1)[:, None] + 1e-9
    side = np.abs(nn).argmax(1)
    uv = np.stack([np.where(side == 0, p[:, 2], p[:, 0]), np.where(side == 1, p[:, 2], p[:, 1])], -1) / 1.7
    put(name, "menhir", (p, H.fix(p, t, nn), uv, nn, np.clip(.42 + .6 * np.clip(p[:, 1], 0, 1), .4, 1) * (1 - .45 * cut)), tone=.85)
    solid(name, (0, size[1] / 2 - .3, 0), (size[0] * .82, size[1] + .4, size[2] * .85))


def altar():
    put("altar", "menhir", turn(block((2.5, .34, 1.35), 21, sub=4), .1, (0, .86, 0)), tone=.9)
    for x in (-.8, .75):
        put("altar", "menhir", turn(block((.5, .95, .95), 22 + int(x * 2), sub=3), .15 * x, (x, .30, 0)), tone=.7)
    rubble("altar", 0, 1.5, 9, 1.2, .3, 23)
    solid("altar", (0, .45, 0), (2.4, 1.15, 1.25))


def arch():
    """강을 건너는 오래된 돌다리. 한쪽 난간이 무너졌다. 길은 x를 따라 -12에서 12까지"""
    g = np.random.default_rng(9)
    W, L, R, D = 2.0, 12.5, 4.6, 5.2                # 길의 반너비, 반길이, 무지개의 반지름(가로), 물까지의 깊이
    crown = lambda x: .55 * np.cos(np.clip(x / L, -1, 1) * np.pi / 2) ** 1.3
    under = lambda x: np.where(np.abs(x) < R, -.62 + crown(0) - (3.9 * (1 - np.sqrt(np.clip(1 - (x / R) ** 2, 0, 1)))), -D)
    x = np.unique(np.concatenate([np.linspace(-L, L, 80), np.linspace(-R, R, 40), [-R - .001, R + .001]]))
    for s in (-1, 1):                      # 옆면
        r = np.linspace(0, 1, 14)
        y = under(x)[:, None] + (crown(x) - under(x))[:, None] * r
        P = np.stack(np.broadcast_arrays(x[:, None], y, s * (W + .28) + s * .03 * fbm(x[:, None] * 1.7, y * 1.7, 61, 3)), -1)
        skin("arch", "wall", P, out=np.array([0, 0, s]), ao=np.clip(.45 + .5 * r + 0 * y, .4, 1), tone=.85, uv=np.stack(np.broadcast_arrays(x[:, None] / 2.3, -y / 2.3), -1))
        for q in np.linspace(.06, np.pi - .06, 27):          # 무지개의 돌
            c = np.array([np.cos(q) * (R + .16), -.62 + crown(0) - 3.9 + np.sin(q) * 4.06])
            v = turn(block((.46, .56, .34), int(q * 99), sub=2), 0)
            z = np.pi / 2 - np.arctan2(np.sin(q) * R, np.cos(q) * 3.9)
            m = np.array([[np.cos(z), np.sin(z), 0], [-np.sin(z), np.cos(z), 0], [0, 0, 1]])
            put("arch", "rock", (v[0] @ m.T + [c[0], c[1], s * (W + .20)], v[1], v[2], v[3] @ m.T, v[4]), tone=g.uniform(.55, 1))
    q = np.linspace(0, np.pi, 33)
    P = np.stack(np.broadcast_arrays((np.cos(q) * R)[:, None], (-.62 + crown(0) - 3.9 + np.sin(q) * 3.9)[:, None], np.linspace(-W - .28, W + .28, 7)[None]), -1)
    skin("arch", "wall", P, out=np.stack([-np.cos(q), -np.sin(q), 0 * q], -1)[:, None], ao=np.full(P.shape[:2], .42), tone=.7)
    zz = np.linspace(-W - .2, W + .2, 9)
    P = np.stack(np.broadcast_arrays(x[:, None], crown(x)[:, None] + .02 * fbm(x[:, None], zz[None], 62, 2), zz[None]), -1)
    skin("arch", "cobble", P, out=np.array([0, 1., 0]), tone=.85, uv=np.stack([P[..., 0], P[..., 2]], -1) / 1.9)
    put("arch", "solid", (P.reshape(-1, 3), cloth(P, 1)[1], P.reshape(-1, 3)[:, :2], P.reshape(-1, 3) * 0 + [0, 1, 0], np.ones(P.shape[0] * P.shape[1])))
    for s in (-1, 1):                      # 난간
        for d in np.arange(-L + .2, L, .52):
            if s > 0 and -1.5 < d < 3.6:
                continue
            low = s > 0 and (-2.4 < d < 4.6)
            for k in range(1 if low else 3):
                put("arch", "rock", turn(block((.56, .28, .42), int(g.integers(9999)), sub=2), g.normal(0, .05), (d + .26 * (k % 2), crown(d) + .13 + .25 * k, s * (W + .10))), tone=g.uniform(.5, 1))
        for lo, hi in ((-L, -1.6), (3.7, L)) if s > 0 else ((-L, L),):
            m = (lo + hi) / 2
            solid("arch", (m, crown(m) + .3, s * (W + .1)), (hi - lo, 1.6, .4))
    solid("arch", (0, -2.6, W + .2), (2 * L, .1, .1))


def farm():
    """불탄 농가. 돌벽은 남고 지붕은 내려앉았다"""
    g = np.random.default_rng(14)
    X, Z = 4.6, 3.1
    wall("farm", (-X, -Z), (-.65, -Z), [2.5, 2.7, 2.6, 2.7], seed=1)
    wall("farm", (.65, -Z), (X, -Z), [2.7, 2.1, 1.2, 1.6, 2.3], seed=2)
    wall("farm", (X, -Z), (X, Z), [2.3, 3.0, 3.9, 3.2, 2.4], seed=3)
    wall("farm", (X, Z), (-X, Z), [2.4, 1.3, .7, .5, 1.4, 2.4], seed=4)
    wall("farm", (-X, Z), (-X, -Z), [2.4, 3.5, 4.7, 3.6, 2.5], seed=5)
    put("farm", "char", beam((-.95, 2.42, -Z), (.95, 2.40, -Z), .5, .20, 5), tone=.8)
    for x, y0, z0, y1, z1, k in ((-3.0, 2.5, -Z, 4.3, .1, 1), (-3.0, 4.35, .0, .35, 2.4, 2), (-1.1, 2.6, -Z, .3, .8, 3), (1.4, 2.5, -Z + .1, .25, 1.6, 4), (3.3, .2, -1.8, 2.5, Z, 5)):
        put("farm", "char", beam((x, y0, z0), (x + g.normal(0, .35), y1, z1), .20, .24, k, size=.9), tone=g.uniform(.5, 1))
    put("farm", "char", beam((-X, 4.6, 0), (-.4, .35, .5), .22, .26, 9), tone=.8)
    for i in range(26):
        p = np.array([g.uniform(-X + .8, X - .8), 0, g.uniform(-Z + .7, Z - .6)])
        q = g.uniform(0, TAU); l = g.uniform(.5, 1.7)
        put("farm", "char", beam(p + [0, .08, 0], p + [np.cos(q) * l, .10 + g.uniform(0, .25), np.sin(q) * l], g.uniform(.10, .24), g.uniform(.03, .1), i, size=.8), tone=g.uniform(.4, 1))
    u, w = np.meshgrid(np.linspace(-X, X, 25), np.linspace(-Z, Z, 17), indexing="ij")
    skin("farm", "ash", np.stack([u, .05 + .10 * np.clip(fbm(u * .8, w * .8, 71, 3) + .2, 0, 1), w], -1), 1.6, out=np.array([0, 1., 0]), ao=np.full(u.shape, .75), tone=.6)
    # 굴뚝은 꿋꿋이 서 있다
    for y in np.arange(-.3, 5.6, .30):
        k = 1 - .10 * max(y - 1.4, 0) / 4 if y > 1.4 else 1.25
        for sx in (-1, 1):
            for sz in (-1, 1):
                put("farm", "rock", turn(block((.70 * k, .33, .52 * k), int(g.integers(9999)), sub=2), g.normal(0, .05), (X - .75 + sx * .33 * k, y + .15, .2 + sz * .30 * k)), tone=g.uniform(.4, .9))
    solid("farm", (X - .75, 2.4, .2), (1.4, 5.8, 1.2))
    rubble("farm", 2.0, Z + .9, 26, 1.6, .45, 15)
    rubble("farm", -X - .8, .5, 12, 1.0, .4, 16)


def fence():
    g = np.random.default_rng(5)
    for i, x in enumerate((-1.5, 0, 1.5)):
        put("fence", "driftwood", log((x, -.4, 0), (x + g.normal(0, .08), (1.15, .75, 1.2)[i], g.normal(0, .1)), .06, i, sides=8)[0], tone=g.uniform(.6, 1))
    for y, a, b, d in ((.45, -1.75, 1.75, .02), (.85, -1.7, .1, -.1), (.80, .2, 1.8, -.55)):
        put("fence", "driftwood", beam((a, y, .07), (b, y + d, .07 + .1 * d), .035, .12, int(y * 9), up=(0, 1, 0)), tone=g.uniform(.6, 1))
    solid("fence", (0, .5, 0), (3.4, 1.4, .2))


def well():
    g = np.random.default_rng(6)
    for r in range(4):
        for i in range(13):
            a = (i + .5 * (r % 2)) / 13 * TAU
            put("well", "rock", turn(block((.42, .25, .34), int(g.integers(9999)), sub=2), -a + np.pi / 2, (np.cos(a) * .82, .02 + r * .23, np.sin(a) * .82)), tone=g.uniform(.5, 1))
    b = np.linspace(0, TAU, 25)[None]; f = np.linspace(0, .75, 4)[:, None]
    skin("well", "dark", np.stack([np.cos(b) * f, .25 + 0 * b * f, np.sin(b) * f], -1), out=np.array([0, 1., 0]), ao=np.full((4, 25), .4), tone=.3)
    for s in (-1, 1):
        put("well", "driftwood", beam((s * .95, -.2, 0), (s * .92, 1.95, 0), .13, .13, 3 + s), tone=.8)
    put("well", "driftwood", log((-1.1, 1.8, 0), (1.1, 1.75, 0), .06, 4, sides=8)[0], tone=.8)
    solid("well", (0, .4, 0), (1.9, 1.2, 1.9))


def wheel(piece, at, r, tilt, yaw):
    c, s = np.cos(tilt), np.sin(tilt)
    A = np.array([[np.cos(yaw), 0, np.sin(yaw)], [0, 1, 0], [-np.sin(yaw), 0, np.cos(yaw)]]) @ np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
    p = lambda a, q: A @ np.array([np.cos(a) * q, np.sin(a) * q, 0]) + at
    for i in range(14):
        put(piece, "driftwood", beam(p(i / 14 * TAU, r), p((i + 1.08) / 14 * TAU, r), .07, .09, i, up=A @ np.array([0, 0, 1.])), tone=.8)
    for i in range(8):
        if i != 3:
            put(piece, "driftwood", beam(p(i / 8 * TAU, .06), p(i / 8 * TAU, r), .045, .045, 20 + i, up=A @ np.array([0, 0, 1.])), tone=.7)
    put(piece, "timber", log(at - A @ np.array([0, 0, .12]), at + A @ np.array([0, 0, .12]), .10, 3, sides=9)[0], tone=.7)


def cart():
    g = np.random.default_rng(8)
    for i in range(6):
        z = -.55 + i * .22
        put("cart", "driftwood", beam((-1.3, .62 + .012 * i, z), (1.2, .25, z + g.normal(0, .02)), .035, .20, i, up=(0, 0, 1.)), tone=g.uniform(.6, 1))
    for s in (-1, 1):
        put("cart", "driftwood", beam((-1.35, .85, s * .66), (1.2, .48, s * .66), .05, .28, 11 + s), tone=.8)
        put("cart", "timber", log((1.1, .3, s * .4), (2.7, .08, s * .45), .045, 3, sides=8)[0], tone=.8)
    wheel("cart", np.array([-.55, .52, .85]), .55, .08, 0)
    wheel("cart", np.array([.9, .12, -1.5]), .55, 1.45, .4)
    solid("cart", (0, .45, 0), (2.7, .9, 1.4))


def arms():
    """싸움터에 남은 것. 쇠는 녹이 슬었다"""
    e = np.array([(-.028, 0), (0, .006), (.028, 0), (0, -.006), (-.028, 0)])
    y = np.array([-.25, 0, .3, .62, .70])
    k = np.array([.7, .85, 1, 1, .9])
    P = np.stack([e[None, :, 0] * k[:, None], np.repeat(y[:, None], 5, 1), e[None, :, 1] * k[:, None]], -1)
    skin("sword", "rust", P, .3, out=np.stack([e[:, 0] * 0 + [-1, 0, 1, 0, -1], e[:, 0] * 0, [0, 1, 0, -1, 0]], -1)[None], tone=.8)
    put("sword", "rust", beam((-.11, .72, 0), (.11, .72, 0), .025, .025, 2), tone=.7)
    put("sword", "sack", log((0, .73, 0), (0, .87, 0), .014, 2, sides=7)[0], tone=.4)
    put("sword", "rust", turn(block((.05, .05, .05), 3, sub=2), 0, (0, .895, 0)), tone=.8)
    put("spear", "driftwood", log((0, -.3, 0), (.10, 1.75, .05), .017, 6, sides=7)[0], tone=.8)
    put("spear", "driftwood", log((.10, 1.75, .05), (.42, 1.55, .20), .016, 7, sides=7)[0], tone=.7)
    r, a = np.meshgrid(np.linspace(0, .42, 8), np.linspace(0, TAU, 25), indexing="ij")
    D = np.stack([r * np.cos(a), .13 - .45 * r ** 2 + .008 * np.sin(a * 9 + r * 20), r * np.sin(a)], -1)
    skin("shield", "driftwood", D, .8, out=np.array([0, 1., 0]), tone=.75)
    for i in range(16):
        q, w = i / 16 * TAU, (i + 1.1) / 16 * TAU
        put("shield", "rust", beam((np.cos(q) * .42, .05, np.sin(q) * .42), (np.cos(w) * .42, .05, np.sin(w) * .42), .022, .028, i), tone=.7)
    v = stone((.17, .12, .17), 5, sub=3)
    put("shield", "rust", (v[0] + [0, .13, 0], *v[1:]), tone=.8)
    put("flag", "driftwood", log((0, -.5, 0), (.12, 3.1, .05), .035, 5, sides=8)[0], tone=.8)
    u, w = np.meshgrid(np.linspace(0, 1, 23), np.linspace(-.5, .5, 11), indexing="ij")
    end = 1.25 * (1 - .32 * np.abs(np.sin(w * 13)) * u ** 2)
    P = np.stack([.10 + u * end, 2.55 + w * .85 * (1 - .15 * u) - .20 * u ** 2, .06 * np.sin(u * 7 + w * 2) * u], -1)
    v, t, uv, n, s = cloth(P, .6)
    put("flag", "banner", (v, t, np.c_[uv[:, 0], u.ravel()], n, s), tone=.32)


def cave():
    """깊은 숲 끝의 바위굴. 입구는 +z 쪽, 안은 얕다. 커다란 바위 하나가 다른 바위들 위에 얹혀 있다"""
    g = np.random.default_rng(31)

    def big(x, y, z, size, k, tip=(0, 0)):
        v, t, uv, n, s = stone((2, 2, 2), k, sub=5)
        v = v / np.abs(v).max(0)
        v = v * (1 + .16 * fbm(v[:, 0] * 1.7 + k, v[:, 1] * 1.7 + v[:, 2] * 1.3, k, 4))[:, None]
        layer = (v[:, 1] * 2.6 + .3 * v[:, 0]) % 1          # 켜를 따라 갈라진 결
        v = v * (1 - .016 * smooth(.72, .95, layer) * smooth(1, .97, layer))[:, None]
        v = v * np.array(size) / 2
        for q, (a, b) in zip(tip, ((0, 1), (1, 2))):
            c, d = np.cos(q), np.sin(q)
            v[:, a], v[:, b] = v[:, a] * c - v[:, b] * d, v[:, a] * d + v[:, b] * c
        f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        n = np.zeros_like(v)
        for i in range(3):
            np.add.at(n, t[:, i], f)
        n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9
        t = H.fix(v, t, v)
        n = np.where((n * v).sum(1, keepdims=True) < 0, -n, n)
        side = np.abs(n).argmax(1)
        uv = np.stack([np.where(side == 0, v[:, 2], v[:, 0]), np.where(side == 1, v[:, 2], v[:, 1])], -1) / 2.4 + g.random(2)
        yaw = g.uniform(-.4, .4)
        put("cave", "menhir", turn((v, t, uv, n, np.clip(.62 + .45 * n[:, 1], .3, 1)), yaw, (x, y, z)), tone=g.uniform(.65, 1))
    big(-3.3, 1.3, .1, (3.6, 5.2, 5.0), 1, (.12, 0)), big(3.4, 1.0, -.2, (3.8, 4.6, 5.2), 2, (-.15, .1)), big(.2, 4.6, -.4, (8.4, 3.6, 6.4), 3, (.09, -.12)), big(0, 1.4, -4.2, (7.4, 7.0, 4.2), 4)
    big(-6.2, .7, 1.4, (3.2, 3.2, 3.4), 5), big(6.3, .4, 1.4, (3.2, 2.8, 3.2), 6), big(2.0, 5.8, -3.4, (5.6, 3.6, 4.6), 7, (.2, .2)), big(-4.8, .3, 4.2, (1.7, 1.5, 1.8), 8), big(4.6, .2, 4.4, (1.4, 1.2, 1.5), 9)
    for x, z, s in ((-3.4, 0, (3.0, 5, 4.4)), (3.5, 0, (3.2, 5, 4.6)), (0, -3.7, (6, 6, 3.0)), (-6.2, 1.4, (2.7, 3, 2.9)), (6.3, 1.4, (2.7, 2.6, 2.7))):
        solid("cave", (x, 1.4, z), s)
    solid("cave", (.2, 4.7, -.4), (7.4, 2.6, 5.6))
    rubble("cave", 0, 4.0, 22, 3.4, .4, 32)


if __name__ == "__main__":
    for n, s, k, b in (("menhir_a", (1.35, 3.6, .75), 51, .10), ("menhir_b", (1.05, 2.9, .85), 52, -.13), ("menhir_c", (1.6, 2.3, .7), 53, .05)):
        menhir(n, s, k, b)
    tower(), altar(), arch(), farm(), fence(), well(), cart(), arms(), cave()
    M.save(os.path.join(HERE, "../../game/wilds/models/things.glb"))
