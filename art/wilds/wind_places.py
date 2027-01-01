"""바람 언덕(wind.py)의 장소(0.1.68). 짓는 법은 places.py와 같다. 앞은 +z. 자리는 wind_town.py. wind_sculpt.py를 먼저 돌린다.

/root/bv/bin/python art/wilds/wind_places.py [조각 ...]   -> game/wilds/models/wind.glb (조각을 적으면 /tmp/wind_some.glb)
"""
import os, sys
import numpy as np
import wood_places as W7
from wood_places import *            # noqa: F403
from wood_places import V, H, M, UP, TAU, put, solid, skin, beam, log, block, stone, turn, cut, ring, barrel, bar, planked, window, door, Side, fbm, smooth, afar, lighter, slices, both, rod, merge, lantern, rng
from war_places import heap
import north_places as N5
from wood_wild import RAW, sheet_, cone
from things import wall, rubble
import places as P1
import wind_town as T
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.environ.get("OUT_DIR", "/root/build") + "/wilds"
def crag(size, seed, yaw, at, sub=None):
    """모난 바위. 큰 것도 면을 아낀다"""
    was = N5.stone; N5.stone = lambda a, b, **k: was(a, b, sub=sub or (4 if max(size) > 2.5 else 3))
    try: return N5.crag(size, seed, yaw, at)
    finally: N5.stone = was


def mega(size, seed, yaw, at):
    """네모진 거석: 모가 닳고 얕게 떨어져 나간 판석"""
    g = np.random.default_rng(seed); v, t, *_ = stone((2, 2, 2), seed, sub=5 if max(size) > 13 else 4); p = v / (np.abs(v) ** 9).sum(1, keepdims=True) ** (1 / 9); s = np.array(size) / 2
    for _ in range(12): n = g.normal(size=3); n /= np.linalg.norm(n); k = np.abs(n).sum(); over = np.maximum(p @ n - g.uniform(.74, .90) * k, 0); p -= over[:, None] * n
    w = p * s; w += p * (.16 * min(1.5, min(size) / 2) * fbm(w[:, 0] * .55 + seed, w[:, 1] * .55 + w[:, 2] * .5, seed, 4) + .05 * fbm(w[:, 0] * 2.2 + w[:, 2] * 1.7, w[:, 1] * 2.4, seed + 1, 3))[:, None]; f = np.cross(w[t[:, 1]] - w[t[:, 0]], w[t[:, 2]] - w[t[:, 0]]); f *= np.sign((f * w[t].mean(1)).sum()); n = np.zeros_like(w); [np.add.at(n, t[:, i], f) for i in range(3)]; n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; k = np.abs(n).argmax(1)
    uv = np.stack([np.where(k == 0, w[:, 2], w[:, 0]), np.where(k == 1, w[:, 2], w[:, 1])], -1) / 2.2 + g.random(2) * 4; return turn((w, H.fix(w, t, n), uv, n, np.clip(.78 + .25 * n[:, 1] + .5 * fbm(w[:, 0] + seed, w[:, 1] + w[:, 2], seed + 2, 3), .35, 1)), yaw, at)


def drywall(n, a, b, tops, low, g, out, thick=.62):
    """비탈을 받친 낮은 돌담. 앞면과 윗돌만 있다"""
    a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); w = (b - a) / L; s = np.array([-w[1], w[0]]); s = s if s @ out > 0 else -s; m = max(int(L / .5), 2); d = np.linspace(0, L, m + 1); top = np.interp(d, np.linspace(0, L, len(tops)), tops); k = np.linspace(0, 1, 6); base = a + w * d[:, None] + s * thick / 2; y = low + (top[:, None] - low) * k; bump = .07 * fbm(d[:, None] * 1.6 + a[0], y * 1.6, 17, 3) - .10 * k
    P = np.stack([base[:, None, 0] + s[0] * bump, y, base[:, None, 1] + s[1] * bump], -1); skin(n, "wall", P, out=V(s[0], 0, s[1]), ao=np.clip(.55 + .5 * (y - top[:, None] + 1.6) / 1.5, .5, 1), tone=.9, uv=np.stack(np.broadcast_arrays((d[:, None] + a[0]) / 2.3, -y / 2.3), -1)); e = 0.
    while e < L: q = g.uniform(.42, .72); p = a + w * min(e + q / 2, L) + s * thick * .12; put(n, "rock", turn(block((q * .98, g.uniform(.17, .30), thick * 1.05), int(g.integers(9999)), sub=1), np.arctan2(-w[1], w[0]) + g.normal(0, .05), (p[0], np.interp(e, d, top) + .06, p[1])), tone=g.uniform(.6, 1)); e += q
    c = (a + b) / 2; solid(n, (c[0], (low + top.mean()) / 2, c[1]), (L, top.mean() - low + .2, thick), np.arctan2(-w[1], w[0]))


_log = log
def log(a, b, r, seed=0, **k):
    """통나무. r이 (처음, 끝)이면 가늘어진다"""
    if np.ndim(r) == 0: return _log(tuple(a), tuple(b), r, seed, **k)
    a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d); d /= L; out = []
    for q in _log(tuple(a), tuple(b), r[0], seed, **k):
        if q is None: out.append(None); continue
        v, *rest = q; t = np.clip((v - a) @ d, 0, L)[:, None]; c = a + d * t; out.append((c + (v - c) * (1 + (r[1] / r[0] - 1) * t / L), *rest))
    return out


DYES = ("wool_red", "wool_blue", "wool_gold", "wool_green", "wool_white", "wool_plum")


def rename(n, **to):
    """조각의 재질을 바꿔 부른다"""
    for a, b in to.items():
        if (n, a) in H.S: H.S.setdefault((n, b), []).extend(H.S.pop((n, a)))


def sway(n, s, P, order, tone=1., uv=None, size=1.):
    """바람에 나부끼는 천. order는 점마다의 흔들리는 정도(0~1)"""
    v, t, u, nn, sh = H.cloth(P, size); put(n, s, (v, t, u if uv is None else uv, nn, sh), order=np.asarray(order, float).ravel(), tone=tone)


def sculpt(n, name, surface, scale=2.6, tone=.95, far=True, at=(0, 0, 0), solid_=True, warm=None):
    for tag, f in (("", ""), ("@far", "_far")) if far else (("", ""),):
        d = np.load(f"{OUT}/wind_{name}{f}.npz"); v, t, nn = d["v"] - np.array(at), d["t"], d["n"].astype(float); face = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); nn = nn * (1 if (face * nn[t[:, 0]]).sum(1).mean() > 0 else -1); a = np.abs(nn); k = a.argmax(1)
        uv = np.stack([np.where(k == 0, v[:, 2], v[:, 0]), np.where(k == 1, v[:, 2], v[:, 1])], -1) / scale; sh = d["shade"] if "shade" in d.files else np.clip(.72 + .30 * nn[:, 1] + .25 * fbm(v[:, 0] * .7 + v[:, 2] * .6, v[:, 1] * .7, 7, 3), .32, 1)
        put(n + tag, surface, (v.astype(float), H.fix(v, t, nn), uv, nn, sh), tone=tone)
        if tag and solid_: put(n, "solid", (v.astype(float), H.fix(v, t, nn), uv, nn, np.ones(len(v))))


def arc(a, b, sag, k=12):
    """a에서 b로 늘어진 줄의 점들"""
    t = np.linspace(0, 1, k + 1)[:, None]; return np.array(a) * (1 - t) + np.array(b) * t - UP * (4 * sag * t * (1 - t))


def line(n, s, pts, r, sides=5, tone=.7):
    for a, b in zip(pts, pts[1:]): rod(n, s, a, b, r, sides, tone)


def banner(n, s, top, wide, long, way=(1, 0, 0), seed=0, tone=.9):
    """위에 매단 좁은 천"""
    u, w = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-.5, .5, 4), indexing="ij"); a, b = np.array(way, float), np.cross(way, UP); P = np.array(top)[None, None] + a * (w * wide)[..., None] - UP * (u * long)[..., None] + b * (.05 * np.sin(u * 5 + seed + w * 3) * u)[..., None]; sway(n, s, P, u * .6, tone, size=.9)


# ------------------------------------------------------------------ 양털 마을
def tuft(n, seed, X, L, count, y):
    """뗏장 지붕에 자란 풀. y(z)는 지붕의 높이"""
    g = rng(seed); v, t, uv, nn, c = [], [], [], [], []
    for i in range(count):
        x, z = g.uniform(-X, X), g.uniform(-1, 1) * L; p = V(x, y(abs(z)) + .02, z); h = g.uniform(.12, .42); q = g.uniform(0, 3.14); w = V(np.cos(q), 0, np.sin(q)) * .022; lean = V(.5, 1, .12 * np.sign(z)) * h * .8; k = len(v) * 3; v.append([p - w, p + w, p + lean]); t.append([k, k + 1, k + 2]); uv.append([[i * .1, 0], [i * .1 + .1, 0], [i * .1, .3]]); nn.append([V(.1, 1, .1)] * 3); b = g.uniform(.5, 1.25); c.append([[.6, 0, b, 1], [.6, 0, b, 1], [1, .25, b * 1.2, 1]])
    RAW(n, "hay", np.array(v).reshape(-1, 3), np.array(t), np.array(uv).reshape(-1, 2), np.array(nn, float).reshape(-1, 3), np.array(c, float).reshape(-1, 4))


def turfhouse(n, X, Z, seed, dye, **k):
    """돌을 쌓아 회를 바른 낮은 집. 지붕은 풀이 자란 뗏장이고, 바람에 날리지 않게 돌을 매단 줄로 눌렀다"""
    g = rng(seed); hi = k.pop("high", 2.25); floor = k.pop("floor", .35); pitch = k.pop("pitch", .80); P1.house(n, X, Z, seed, floor=floor, high=hi, pitch=pitch, roof="thatch", gable="wall", stone_floor=True, **k); rename(n, straw="turf", wall="whitewash", bark="rope")
    up = k.get("upper", 0); y1 = floor + hi + (up + .1 if up else 0); Z1 = Z + (.35 if up else 0); ridge = y1 + Z1 * pitch; top = lambda z: y1 - .55 * pitch + (ridge - y1 + .55 * pitch) * (1 - min(z / (Z1 + .55), 1)) + .36; tuft(n, seed + 1, X + .40, Z1 + .5, 1500, top)
    for x in np.linspace(-X + .2, X - .2, 5):          # 지붕을 누르는 줄과 돌
        p = [(x, top(abs(z)) + .05, z) for z in np.linspace(-Z1 - .62, Z1 + .62, 9)]; line(n, "rope", p, .022, 5, .8)
        for e in (0, -1): q = p[e]; rod(n, "rope", q, (q[0], q[1] - .75, q[2] + .04 * np.sign(q[2])), .018, 4, .8); put(n, "rock", turn(stone((.26, .30, .24), int(x * 9) % 11, sub=2), x, (q[0], q[1] - .85, q[2] + .04 * np.sign(q[2]))), tone=g.uniform(.7, 1))
    s = Side((-X, Z), (X, Z), (0, 1)); x = k.get("entry", 0.) + .95; rod(n, "driftwood", (x, 1.92 + floor, Z + .12), (x, 1.92 + floor, Z + .75), .03, 6); banner(n, dye, (x, 1.90 + floor, Z + .45), .46, 1.15, (0, 0, 1), seed)          # 집집마다 다른 빛깔의 천


def woolhouse(): turfhouse("woolhouse", 4.4, 2.7, 1601, "wool_red", fronts=(-2.9, 2.5), backs=(-1.6,), ends=((.1,), (0,)), entry=-.4, stack=(2.9, -.2)); rename("woolhouse", painted="door_red")
def woolhouse_b(): turfhouse("woolhouse_b", 3.7, 2.6, 1611, "wool_blue", fronts=(-1.9,), backs=(1.2,), ends=((0,), (.2,)), entry=.9, stack=(-2.4, .1), pitch=.92)
def woolhigh(): turfhouse("woolhigh", 4.6, 2.9, 1621, "wool_gold", fronts=(-2.8, 2.7), backs=(-1.4, 2.0), ends=((0,), (0,)), entry=.3, stack=(3.1, .2), upper=2.15, pitch=.72)


def loom(n, x, z, dye, seed):
    """선 베틀: 기둥 둘과 날실, 반쯤 짠 천"""
    g = rng(seed)
    for e in (-1, 1): rod(n, "timber", (x + e * .85, .35, z), (x + e * .85, 2.35, z - .12), .055, 8, .7); rod(n, "timber", (x + e * .85, .38, z - .45), (x + e * .85, 1.3, z - .05), .04, 7, .6)
    for y, r in ((2.28, .06), (.62, .07), (1.45, .025)): rod(n, "timber", (x - .98, y, z - .04), (x + .98, y, z - .04), r, 8, .75)
    u, w = np.meshgrid(np.linspace(0, 1, 5), np.linspace(-.72, .72, 5), indexing="ij"); both(n, dye, np.stack([x + w, .66 + .72 * u, z + 0 * u + .02], -1), .8, 1, .8); [both(n, c, np.stack([x + w, .80 + k * .2 + .06 * u, z + 0 * u + .03], -1), .8, 1, .8) for k, c in enumerate(("wool_white", "wool_gold", "wool_white"))]
    for i in range(24): q = x - .72 + i * 1.44 / 23; rod(n, "wool_white", (q, 1.38, z + .015), (q, 2.24, z - .05), .006, 3, .9, far=False)


def weavehall():
    """베 짜는 집: 긴 이층집과 앞의 지붕 밑에 놓인 베틀"""
    n = "weavehall"; turfhouse(n, 7.2, 3.3, 1631, "wool_plum", fronts=(-5.9, 5.9), backs=(-4.5, -1.5, 1.5, 4.5), ends=((-1, 1), (0,)), entry=0., stack=(-5.4, .3), upper=2.2, high=2.6, pitch=.66); g = rng(1632); z0, z1 = 3.35, 6.4
    for e in (-1, 1):
        for x in (1.4, 3.9, 6.6): rod(n, "timber", (e * x, -.4, z1), (e * x, 2.5, z1), .10, 9, .65); put(n, "timber", beam((e * x, 2.42, z1), (e * x, 2.92, z0), .12, .14, int(x * 3)), tone=.55); solid(n, (e * x, 1, z1), (.25, 3, .25))
        rod(n, "timber", (e * 1.2, 2.5, z1), (e * 6.9, 2.5, z1), .09, 8, .6)
        for i in range(14):
            for j in range(5): f0, f1 = j / 5, min((j + 1.35) / 5, 1); x = e * (1.25 + (i + .5) * .41); q = lambda f, u: (x, 2.60 + .42 * f + u, z1 + .35 - (z1 + .35 - z0) * f); put(n, "shingle", beam(q(f0, .06), q(f1, .02), .42, .035, i * 5 + j, up=UP), tone=g.uniform(.55, 1.05))
        loom(n, e * 2.7, 4.5, DYES[0 if e < 0 else 1], 5 + e); loom(n, e * 5.2, 4.7, DYES[3 if e < 0 else 2], 9 + e)
        put(n, "driftwood", turn(cut((1.3, .07, .36), 3, sub=2), 0, (e * 2.7, .75, 5.25)), tone=.8); [rod(n, "driftwood", (e * 2.7 + a * .5, .2, 5.25), (e * 2.7 + a * .48, .74, 5.25), .035, 6) for a in (-1, 1)]
    for x in range(-7, 8): put(n, "rock", turn(block((.96, .36, 3.4), x + 20, sub=2), 0, (x, .12, 4.95)), tone=g.uniform(.7, .95))
    solid(n, (0, .1, 4.9), (15, .4, 3.5)); v = np.array([(-7.5, -.5, 7.6), (7.5, -.5, 7.6), (7.5, .31, 6.55), (-7.5, .31, 6.55)]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))
    for i in range(9): basket(n, (-6.4 + i * .1 + 1.4 * (i % 3), .31, 3.7 + .55 * (i // 3)) if i < 6 else (6.5 - .6 * (i - 6), .31, 3.75), i)


def basket(n, p, seed):
    """양털 뭉치를 담은 바구니"""
    g = rng(seed + 50); r = g.uniform(.24, .32); ring(n, "rope", p, [(r * .8, 0), (r, r * .6), (r * 1.06, r * 1.25), (r * .98, r * 1.25), (r * .9, r * .7)], 14, .8); d = DYES[seed % 6]
    for i in range(7): q = i * 2.4; put(n, d, turn(stone((.20, .17, .20), i + seed, sub=2), q, (p[0] + np.cos(q) * r * .5 * (i > 0), p[1] + r * 1.25 + .05 * (i == 0), p[2] + np.sin(q) * r * .5 * (i > 0))), tone=g.uniform(.8, 1.1))


def dyerack():
    """물들인 양털 천을 널어 말리는 긴 틀"""
    n = "dyerack"; g = rng(1641); k = 0
    for z in (-1.6, 1.6):
        for x in (-6, -2, 2, 6): rod(n, "driftwood", (x, -.5, z), (x + .05, 3.3, z), .085, 8, .75); rod(n, "driftwood", (x, .9, z), (x, -.3, z + .8 * np.sign(z)), .05, 6, .7); solid(n, (x, 1, z), (.25, 3.4, .25))
        for y in (3.2,): rod(n, "driftwood", (-6.4, y, z), (6.4, y, z), .06, 8, .8)
        x = -5.7
        while x < 5.2:
            w = g.uniform(1.1, 1.9); L = g.uniform(1.9, 2.75); u, q = np.meshgrid(np.linspace(0, 1, 12), np.linspace(0, 1, 7), indexing="ij"); P = np.stack([x + w * q, 3.27 - L * u, z + .08 + .07 * np.sin(q * 7 + k) * u], -1); sway(n, DYES[k % 6], P, u ** 1.4, g.uniform(.85, 1.05), size=.9); sway(n, DYES[k % 6], np.stack([x + w * q, 3.27 - .5 * u, z - .07 + 0 * q], -1), u * 0, .7, size=.9); x += w + .22; k += 1


def dyevats():
    """물들이는 통과 솥"""
    n = "dyevats"; g = rng(1651)
    for i, (x, z, r) in enumerate(((-1.6, 0, .85), (.5, -.3, .95), (2.5, .2, .8), (-.5, 1.8, .7), (1.5, 1.9, .75))):
        m = 20
        for k in range(m): q = k / m * TAU; put(n, "plank", turn(cut((TAU * r / m * 1.04, .92, .05), k, sub=1), -q + np.pi / 2, (x + np.cos(q) * r, .45, z + np.sin(q) * r)), tone=g.uniform(.5, .85))
        for y in (.18, .72): ring(n, "iron", (x, y, z), [(r + .03, 0), (r + .045, .03), (r + .03, .06)], 24, .7)
        a = np.linspace(0, TAU, 21); skin(n, ("dye_red", "dye_blue", "dye_gold", "dye_green", "dye_plum")[i], np.stack([np.stack([x + np.cos(a) * s, np.full(21, .80), z + np.sin(a) * s], -1) for s in (0, r * .6, r - .02)], 0), 1, out=UP, tone=1); solid(n, (x, .45, z), (r * 1.7, .95, r * 1.7)); rod(n, "driftwood", (x - .2, .5, z), (x + .5, 1.9, z + .3), .03, 6, .9)
    for i in range(5): basket(n, (-3.0 + .7 * (i % 2), 0, -1.4 + .7 * (i // 2)), 30 + i)


def shearbench():
    """양털 깎는 자리: 낮은 마루와 쌓인 양털"""
    n = "shearbench"; g = rng(1661)
    for i in range(9): put(n, "driftwood", beam((-1.5 + i * .36, .22, -1.1), (-1.5 + i * .36, .22, 1.1), .33, .07, i, up=UP), tone=g.uniform(.6, 1))
    solid(n, (0, .1, 0), (3.4, .3, 2.2))
    for c, r, m in (((2.6, 0), 1.0, 70), ((3.9, .9), .7, 34)):
        for i in range(m): q, f = g.uniform(0, TAU), np.sqrt(g.random()); s = g.uniform(.28, .5); put(n, "wool_white", turn(stone((s * 1.3, s, s * 1.2), i % 11, sub=2), i, (c[0] + np.cos(q) * f * r, .12 + (1 - f ** 1.5) * r * .85, c[1] + np.sin(q) * f * r)), tone=g.uniform(.8, 1.1))
    for i in range(3): put(n, "sack", turn(stone((.62, .85, .5), i + 3, sub=3), i, (-2.3 - .1 * i, .36, -.8 + i * .7)), tone=.95); put(n, "wool_white", turn(stone((.34, .2, .3), i, sub=2), i, (-2.3 - .1 * i, .80, -.8 + i * .7)), tone=1)


def windmast():
    """바람을 읽는 기둥: 높은 장대와 긴 천 자락, 바람개비(따로 돈다)는 pinwheel"""
    n = "windmast"; rod(n, "driftwood", (0, -.8, 0), (.1, 9.0, 0), .11, 9, .8); solid(n, (0, 2, 0), (.3, 5, .3)); [rod(n, "rope", (.1, 7.6, 0), (np.cos(q) * 3.2, 0, np.sin(q) * 3.2), .014, 4, .7) for q in (.5, 2.6, 4.7)]
    for i, (y, c) in enumerate(((8.6, "wool_red"), (8.0, "wool_gold"), (7.4, "wool_blue"))):          # 바람받이(통 자락)
        u, a = np.meshgrid(np.linspace(0, 1, 14), np.linspace(0, TAU, 9), indexing="ij"); r = .26 * (1 - .65 * u); P = np.stack([.2 + 3.2 * u - i * .2 * u, y - .5 * u ** 2 + np.cos(a) * r, np.sin(a) * r + .0 * u], -1); sway(n, c, P, u ** 1.3, 1., size=.9)


def pinwheel():
    """집 지붕과 담 위의 작은 바람개비. 날개 여덟"""
    n = "pinwheel"; rod(n, "timber", (0, 0, -.12), (0, 0, .1), .05, 7, .7, far=False)
    for i in range(8):
        q = i / 8 * TAU; a, b = V(np.cos(q), np.sin(q), 0), V(-np.sin(q), np.cos(q), 0); P = np.array([[a * .08, a * .08 + b * .05], [a * .75 - b * .04, a * .75 + b * .22 + V(0, 0, .14)]], float); u = np.linspace(0, 1, 4)[:, None, None]; w = np.linspace(0, 1, 3)[None, :, None]; both(n, ("wool_red", "wool_white")[i % 2], (P[0][None, :1] * (1 - u) + P[1][None, :1] * u) * (1 - w) + (P[0][None, 1:] * (1 - u) + P[1][None, 1:] * u) * w, .6, 1, .8)


def terracewalls():
    """층진 비탈의 밑동을 받친 돌담. 원점은 (TOWN, 높이 75)"""
    n = "terracewalls"; d = np.load(OUT + "/wind_walls.npz"); o = V(T.TOWN[0], 75., T.TOWN[1]); g = rng(1671)
    for w in d.files:
        q = d[w]; k = 0
        while k + 3 < len(q):
            e = min(k + 6, len(q) - 1); a, b = q[k], q[e]; L = np.hypot(*(b - a)[:2])
            if L > .8: pick = np.linspace(k, e, 4).astype(int); drywall(n, a[:2] - o[[0, 2]], b[:2] - o[[0, 2]], [float(q[i, 2] - 75 + .85 + g.uniform(-.1, .12)) for i in pick], float(min(a[2], b[2]) - 75 - 1.5), g, -q[k:e, 3:].mean(0))
            k = e


# ------------------------------------------------------------------ 바위와 둥지
def windarch():
    """바람의 문"""
    n = "windarch"; sculpt(n, "arch", "cliff", 3.2); g = rng(1681)
    for i in range(14): q = g.uniform(0, TAU); r = g.uniform(6, 14); s = g.uniform(.6, 2.0); x, z = np.cos(q) * r, np.sin(q) * r * .6; abs(x) > 5 and put(n, "cliff", crag((s * 1.4, s, s * 1.1), 1682 + i, i, (x, s * .15, z)), tone=g.uniform(.75, 1))
    for i in range(7): x = -4.8 + i * 1.6; y = 1.5 + 13.6 * np.sqrt(max(1 - (x / 9.0) ** 2, 0)) - 3.2; rod(n, "rope", (x, y + 1.9, .2), (x, y - .3 - .5 * (i % 2), .2), .014, 4, .7); ring(n, "bronze", (x, y - .62 - .5 * (i % 2), .2), [(.16, 0), (.14, .06), (.09, .26), (.02, .32)], 12, .9)          # 바람에 우는 종


def singstone_a(): singstone("singstone_a", 0)
def singstone_b(): singstone("singstone_b", 1)
def singstone_c(): singstone("singstone_c", 2)
def singstone(n, i): sculpt(n, f"stone{i}", "songstone", 1.6, 1.)


def cliffwing(): sculpt("cliffwing", "cliff_wing", "cliff", 4.2)
def cliffnest(): sculpt("cliffnest", "cliff_nest", "cliff", 4.2)
def cliffgate(): sculpt("cliffgate", "cliff_gate", "cliff", 4.2)


def griffinnest():
    """그리핀의 둥지: 통나무만 한 가지를 엮은 지름 9m의 둥지, 알 둘, 뼈와 깃털"""
    n = "griffinnest"; g = rng(1701)
    for i, (x, z, s, h) in enumerate(((-6.5, -3.5, 4.6, 5.8), (-3.0, -7.0, 5.2, 8.5), (2.5, -7.2, 4.4, 6.2), (6.8, -4.2, 3.6, 3.6), (-8.2, 1.2, 3.2, 2.8), (7.6, .8, 2.2, 1.6))): put(n, "cliff", crag((s, h, s * .9), 1702 + i, i * 1.3, (x, h * .22, z)), tone=g.uniform(.8, 1)); solid(n, (x, h * .25, z), (s * .8, h * .9, s * .75), i * 1.3)
    for i in range(330):
        q = g.uniform(0, TAU); k = g.random(); R = 3.3 + 1.1 * k + g.normal(0, .25); y = .15 + 1.25 * np.sin(np.pi * min(max((R - 2.6) / 2.4, 0), 1)) * g.uniform(.3, 1.); L = g.uniform(1.0, 3.0); a = q + np.pi / 2 + g.normal(0, .35); d = V(np.cos(a), g.normal(0, .13), np.sin(a)) * L / 2; p = V(np.cos(q) * R, y, np.sin(q) * R); rod(n, ("driftwood", "deadwood", "driftwood", "timber")[i % 4], p - d, p + d, g.uniform(.025, .085), 6, g.uniform(.5, 1.05))
    a = np.linspace(0, TAU, 33); skin(n, "hay", np.stack([np.stack([np.cos(a) * r, np.full(33, y) + .05 * np.sin(a * 5), np.sin(a) * r], -1) for r, y in ((0, .28), (1.6, .32), (2.8, .62), (3.4, .95))], 0), 1.2, out=UP, tone=.9)
    for i in range(8): q = (i + .5) / 8 * TAU; solid(n, (np.cos(q) * 4.0, .5, np.sin(q) * 4.0), (1.1, 1.3, 3.3), -q)
    for i, (x, z) in enumerate(((-.5, .2), (.55, -.35))): v, t, uv, nn, s = stone((.74, .98, .74), 7 + i, sub=4); c = stone((.74, .98, .74), 0, sub=4); u = c[0] / np.linalg.norm(c[0] / [.37, .49, .37], axis=1, keepdims=True); put(n, "egg", (turn((u * 1., c[1], c[2], u / [.14, .24, .14] / np.linalg.norm(u / [.14, .24, .14], axis=1, keepdims=True), np.ones(len(u))), i, (x, .78, z))), tone=1)
    for i in range(30): q, r = g.uniform(0, TAU), g.uniform(1, 7.5); x, z = np.cos(q) * r, np.sin(q) * r; y = .62 if r < 2.6 else .06; (3 < r < 5.2) or rod(n, "bone", (x, y, z), (x + g.uniform(-.4, .4), y + .03, z + g.uniform(-.4, .4)), g.uniform(.02, .045), 6, .9)
    for i in range(22): q, r = g.uniform(0, TAU), g.uniform(1, 8); feather(n, V(np.cos(q) * r, .66 if r < 2.8 else (1.45 if r < 5 else .06), np.sin(q) * r), g.uniform(0, 6.3), g.uniform(.45, .95), g)


def feather(n, p, q, L, g):
    d, w = V(np.cos(q), .12, np.sin(q)), V(-np.sin(q), 0, np.cos(q)); u = np.linspace(0, 1, 7); b = np.sin(np.pi * np.clip(u * .9 + .12, 0, 1)) ** .7 * L * .11; P = np.stack([np.stack([p + d * L * a + UP * .10 * L * a * a + w * e * k - UP * .02 * abs(e) for a, k in zip(u, b)]) for e in (-1, 0, 1)], 1); skin(n, ("quill", "wool_white")[int(g.random() < .3)], P, .6, out=UP, tone=g.uniform(.7, 1.1))


# ------------------------------------------------------------------ 거인의 무덤
def slab_(n, c, size, seed, yaw=0., tone=.9, s="oldrock", box=True):
    """거친 큰 판석"""
    put(n, s, mega(size, seed, yaw, c), tone=tone)
    if box: solid(n, c, [k * .94 for k in size], yaw)


def gianttomb():
    """거인의 무덤: 동쪽(+x)을 보는 문과 널길, 높은 널방. 봉분은 땅이 쌓는다. 원점은 봉분의 가운데, 바닥의 높이"""
    n = "gianttomb"; g = rng(1721)
    for e in (-1, 1):          # 널길의 벽: 거인의 키만 한 돌
        for i, x in enumerate(np.arange(20, 49.5, 2.9)): h = 7.4 - .05 * abs(x - 30) - (x > 47) * .4; slab_(n, (x, h / 2 - .6, e * (4.15 + g.uniform(-.1, .2))), (3.5, h + 1.6, 2.6), 1722 + i * 2 + (e > 0), g.normal(0, .05), g.uniform(.7, 1))
        for i, x in enumerate(np.arange(-28.5, 17, 3.7)): h = g.uniform(8.6, 10.2); slab_(n, (x, h / 2 - .6, e * (10.6 + g.uniform(-.15, .2))), (4.5, h + 1.8, 3.0), 1760 + i * 2 + (e > 0), g.normal(0, .05), g.uniform(.65, 1))
        for i, z in enumerate((4.9, 7.9)): slab_(n, (17.6, 4.6, e * z), (2.8, 11.4, 3.8), 1800 + i * 2 + (e > 0), g.normal(0, .06), .8)          # 널방의 앞벽
        for i, z in enumerate((1.6, 4.7, 7.9)): slab_(n, (-29.8, 4.6, e * z), (2.8, 11.0, 3.8), 1810 + i * 2 + (e > 0), g.normal(0, .06), .8)
        for i, x in enumerate((-20, -10, 0, 10)): slab_(n, (x + .6 * e, 5.0, e * 6.4), (1.9, 12.5, 1.7), 1820 + i * 2 + (e > 0), i, .9)          # 지붕을 받치는 기둥돌
    for i, x in enumerate(np.arange(20, 50.5, 3.6)): slab_(n, (x, 8.1 + .12 * np.sin(i * 2.1), 0), (4.5, 2.1, 12.5), 1830 + i, g.normal(0, .03), g.uniform(.6, .85))          # 널길의 덮개돌
    for i, x in enumerate(np.arange(-27.5, 18.5, 4.6)): slab_(n, (x + (.35 if i % 3 == 1 else 0), 11.4 + .5 * np.sin(i * 1.7), 0), (5.3, 2.9, 25.5), 1850 + i, g.normal(0, .03), g.uniform(.55, .8))
    slab_(n, (17.6, 10.0, 0), (2.9, 3.0, 9.5), 1870, 0, .8)
    for e in (-1, 1): slab_(n, (51.6, 4.4, e * 4.6), (3.0, 11.2, 3.0), 1872 + e, .1 * e, 1.); slab_(n, (51.2, 2.6, e * 8.3), (2.6, 7.6, 3.6), 1876 + e, .3 * e, .95); slab_(n, (49.2, 1.5, e * 11.6), (2.4, 5.2, 3.4), 1880 + e, .5 * e, .9)          # 문설주와 그 옆의 돌
    slab_(n, (51.8, 9.6, 0), (3.6, 2.8, 15.5), 1884, .02, 1.)
    for i in range(9):          # 문머리의 소용돌이 새김
        z = -5.2 + i * 1.3
        for r in (.42, .27, .12): a = np.linspace(0, TAU, 15); line(n, "dark", [(53.66, 9.5 + np.sin(k) * r, z + np.cos(k) * r) for k in a], .022, 4, .3)
    d = np.load(OUT + "/wind.npz"); gr = lambda x, z: bil(d["H"], (x + T.TOMB[0] - d["at"][0]) / 4, (z + T.TOMB[1] - d["at"][1]) / 4) - T.TOMB[2]; cap = lambda x: np.interp(x, [-44, -32, 17.5, 23, 50, 51.5], [6.0, 14.2, 14.2, 10.6, 9.8, 9.4]); wid = lambda x: np.interp(x, [17, 24, 38, 51.5], [21.5, 14.5, 13.0, 7.0])
    def roof(x, k): z = k * wid(x); m = smooth(.60, 1., abs(k)); return cap(x) - 1.3 * k * k + (min(gr(x, z) - .5, cap(x)) - cap(x) + 1.3 * k * k) * m
    X = np.linspace(-44, 51.5, 56); Zs = np.linspace(-1, 1, 21); P = np.array([[(x, roof(x, k) + .25 * np.sin(x * .7 + k * 5), k * wid(x)) for k in Zs] for x in X]); skin(n, "turf", P, 1.6, out=UP, tone=.95); skin(n, "dark", np.minimum(P, [99, 99, 99]) - [0, .9, 0], 1.6, out=-UP, tone=.05)
    for e in (-1, 1): skin(n, "dark", np.array([[(-30, -.5, e * 11.9), (-30, 13, e * 11.9)], [(18, -.5, e * 11.9), (18, 13, e * 11.9)]], float), 2, out=V(0, 0, -e), tone=.05); skin(n, "dark", np.array([[(18, -.5, e * 5.6), (18, 9.6, e * 5.6)], [(50, -.5, e * 5.6), (50, 9.0, e * 5.6)]], float), 2, out=V(0, 0, -e), tone=.05); skin(n, "dark", np.array([[(18.9, -.5, e * 3), (18.9, 13, e * 3)], [(18.9, -.5, e * 12), (18.9, 13, e * 12)]], float), 2, out=V(-1, 0, 0), tone=.05)
    skin(n, "dark", np.array([[(-31, -.5, -12), (-31, 13, -12)], [(-31, -.5, 12), (-31, 13, 12)]], float), 2, out=V(1, 0, 0), tone=.05); skin(n, "dark", np.array([[(19, 9.0, -12), (19, 14, -12)], [(19, 9.0, 12), (19, 14, 12)]], float), 2, out=V(1, 0, 0), tone=.05)
    v, t, uv, nn, c = [], [], [], [], []
    for i in range(5200): a = g.uniform(-40, 51); b = g.uniform(-1, 1); p = V(a, roof(a, b), b * wid(a)); h = g.uniform(.35, .95); q = g.uniform(0, 3.14); u = V(np.cos(q), 0, np.sin(q)) * .05; j = len(v) * 3; v.append([p - u - UP * .3, p + u - UP * .3, p + V(.45, 1, .1) * h]); t.append([j, j + 1, j + 2]); uv.append([[i * .1, 0], [i * .1 + .1, 0], [i * .1, .4]]); nn.append([UP] * 3); o = g.uniform(.6, 1.3); c.append([[.6, 0, o, 1], [.6, 0, o, 1], [1, .4, o * 1.2, 1]])
    RAW(n, "hay", np.array(v).reshape(-1, 3), np.array(t), np.array(uv).reshape(-1, 2), np.array(nn, float).reshape(-1, 3), np.array(c, float).reshape(-1, 4))
    for lo, hi, w in ((-29, 18, 10.5), (16, 54, 4.0)):          # 바닥의 판석
        for a in np.arange(lo, hi, 2.3):
            for b in np.arange(-w, w, 2.1): put(n, "slab", turn(block((2.24, .28, 2.04), int(g.integers(9999)), sub=2), g.normal(0, .02), (a + 1.1, -.06 + g.uniform(-.03, .04), b + 1.05)), tone=g.uniform(.5, .85))
    skin(n, "dark", np.array([[(-30, -.09, -10), (-30, -.09, 10)], [(18, -.09, -10), (18, -.09, 10)]], float), 2, out=UP, tone=.1); skin(n, "dark", np.array([[(18, -.09, -4), (18, -.09, 4)], [(53.5, -.09, -4), (53.5, -.09, 4)]], float), 2, out=UP, tone=.1)
    solid(n, (-5.5, -.35, 0), (48, .8, 21)); solid(n, (35, -.35, 0), (39, .8, 8)); v = np.array([(54, .05, -4), (54, .05, 4), (57.5, -.7, 4), (57.5, -.7, -4)]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))
    for i in range(70): a = g.uniform(-27, 50); e = g.choice([-1, 1]); w = (9.0 if a < 16 else 2.6) * g.uniform(.72, 1); s = g.uniform(.15, .6); put(n, "oldrock", turn(stone((s * 1.3, s, s), i % 11, sub=3), i, (a, s * .25, e * w)), tone=g.uniform(.5, .9))
    for i, (x, e) in enumerate(((44, -1), (36, 1), (28, -1), (21, 1))): bowl(n, (x, 1.9, e * 2.75))          # 벽의 불그릇
    for i, (x, e) in enumerate(((12, -1), (12, 1), (-4, -1), (-4, 1), (-20, -1), (-20, 1))): bowl(n, (x, 0, e * 7.6), True)
    for (p, s), parts in H.S.items():          # 안으로 들수록 어둡다
        if p == n and s not in ("solid", "turf", "hay", "ember"):
            for v, t, uv, nn, c in parts: into = (np.abs(v[:, 2]) < np.where(v[:, 0] < 19, 12.2, 6.)) & (v[:, 1] < np.where(v[:, 0] < 19, 12.5, 8.9)); c[:, 0] *= np.where(into, np.interp(v[:, 0], [14, 24, 42, 52], [.20, .22, .45, 1.]), 1.)


def bowl(n, p, foot=False):
    """푸른 불이 타는 돌그릇"""
    x, y, z = p
    if foot: put(n, "oldrock", crag((1.0, 1.7, 1.0), int(x * 3 + z) % 97, x, (x, .6, z)), tone=.8); solid(n, (x, .8, z), (.9, 1.8, .9)); y = 1.5
    else: put(n, "oldrock", crag((.8, .5, .8), int(x * 3 + z) % 97, x, (x, y - .25, z * 1.06)), tone=.8)
    ring(n, "oldrock", (x, y, z), [(.18, 0), (.42, .10), (.52, .30), (.44, .30), (.30, .16), (.0, .14)], 14, .9); skin(n, "ember", np.array([[(x - .3, y + .22, z - .3), (x - .3, y + .22, z + .3)], [(x + .3, y + .22, z - .3), (x + .3, y + .22, z + .3)]]), 1, out=UP, tone=1, uv=np.array([[[0, .9], [0, .6]], [[.3, .9], [.3, .6]]]))


def giantbier():
    """거인이 누운 돌 널과 둘레의 껴묻거리. 널은 길이 13m"""
    n = "giantbier"; g = rng(1901)
    for e in (-1, 1): slab_(n, (0, .55, e * 2.5), (13.5, 2.3, 1.1), 1902 + e, 0, .95); slab_(n, (e * 6.6, .55, 0), (1.1, 2.3, 5.4), 1906 + e, 0, .9)
    put(n, "slab", turn(block((12.2, .5, 4.4), 3, sub=3), 0, (0, .55, 0)), tone=.5); solid(n, (0, .5, 0), (12.5, .7, 4.6))
    for i in range(26): x, z = g.uniform(-7.5, 7.5), g.choice([-1, 1]) * g.uniform(3.6, 5.2); put(n, ("clay", "bronze", "gold", "clay")[i % 4], turn(stone((.5, .55, .5) if i % 4 in (0, 3) else (.34, .12, .34), i % 9, sub=3), i, (x, .22 if i % 4 in (0, 3) else .06, z)), tone=g.uniform(.6, 1))
    put(n, "driftwood", log((-7.6, .2, 4.9), (3.4, 3.1, 6.6), (.26, .52), 5, sides=12)[0], tone=.7)          # 벽에 기댄 거인의 몽둥이
    for i in range(9): f = .72 + .03 * i; p = V(-7.6, .2, 4.9) * (1 - f) + V(3.4, 3.1, 6.6) * f; q = i * 2.3; rod(n, "iron", p, p + V(.1, np.sin(q), np.cos(q)) * .85, .06, 6, .8)
    for (p, q), parts in H.S.items():
        if p == n and q not in ("solid", "ember"):
            for v, t, uv, nn, c in parts: c[:, 0] *= .23


def ribs_():
    """봉분 서쪽 끝에 드러난 거인의 갈비뼈. 높이 9m"""
    n = "giantribs"; g = rng(1911); J = np.linspace(0, 1, 13)
    for i in range(6):
        x = -15 + i * 5.8; R = (6.2, 8.0, 8.8, 8.6, 7.4, 5.8)[i]; h = R * 1.45
        for e in (-1, 1):
            if (i, e) in ((1, 1), (5, -1)): cutoff = .45
            else: cutoff = 1
            pts = [V(x + .9 * np.sin(f * 2.2) + .2 * i, -2.2 + (h + 2.2) * np.sin(f * 1.95) ** .85, e * (R * np.cos(f * 1.62) + .35)) for f in J if f <= cutoff]
            for k, (a, b) in enumerate(zip(pts, pts[1:])): r = .80 - .46 * k / 12; put(n, "bone", log(a, b + (b - a) * .06, (r, r - .04), i * 7 + k, sides=11, ends=k == len(pts) - 2)[0], tone=.95); k % 2 == 0 and solid(n, (a + b) / 2, (.9, np.linalg.norm(b - a) + .3, .9))
    for i in range(7): x = -18 + i * 5.4; put(n, "bone", crag((3.2, 2.1, 2.8), 1912 + i, i, (x, .1, 0)), tone=.9); rod(n, "bone", (x, .4, 0), (x + .8, 2.7, 0), .42, 9, .9)


# ------------------------------------------------------------------ 온천
def springrims():
    """온천 넷의 하얀 석회 턱과 물가의 돌, 디딤돌. 원점은 (-855, 0, 3852)"""
    n = "springrims"; g = rng(1921); d = np.load(OUT + "/wind.npz"); Hh, (ox, oz) = d["H"], d["at"]; gr = lambda x, z: bil(Hh, (x - ox) / 4, (z - oz) / 4); o = np.array([-855., 3852.])
    for i, (a, c, r) in enumerate(T.SPRINGS):
        y = T.LEVEL[i]
        m = 160; rows = []; es = []
        for k in range(m + 1):
            q = (k % m) / m * TAU; w = V(np.cos(q) * 1.15, np.sin(q)); w = w / np.hypot(*w) * (1 / np.hypot(np.cos(q) / 1, np.sin(q))); e = r * .6
            while e < r * 1.5 + 9 and gr(a + w[0] * e, c + w[1] * e) < y - .02: e += .25
            es.append((w, e))
        from scipy.ndimage import gaussian_filter1d, maximum_filter1d
        E_ = np.array([q[1] for q in es[:-1]]); E_ = gaussian_filter1d(.5 * E_ + .5 * maximum_filter1d(E_, 7, mode="wrap"), 3.2, mode="wrap"); E_ = np.append(E_, E_[0])
        for k in range(m + 1):
            q = (k % m) / m * TAU; w, e = es[k][0], E_[k]
            f = .5 * np.sin(q * 9 + i) + .35 * np.sin(q * 23 + 2 * i); prof = [(-3.6, -1.4), (-1.3 + .4 * f, -.34), (-.9 + .4 * f, -.05), (-.35 + .3 * f, .12), (.5 + .3 * f, .20), (1.5 + .5 * f, .17), (2.9 + .6 * f, -.35)]; prof = [(-3.6, -1.4), (-1.3 + .3 * f, -.34), (-.9 + .3 * f, -.05), (-.35 + .3 * f, .12), (.5 + .3 * f, .20), (1.4 + .5 * f, .17), (2.2 + .7 * f, .08), (2.5 + .8 * f, -.4)]
            at = lambda u: gr(a + w[0] * (e + u), c + w[1] * (e + u))
            rows.append([(a + w[0] * (e + u) - o[0], y + h if j < 3 else (max(y + h, at(u) + (.13, .15, .13, .07)[j - 3]) if j < 7 else at(u) - .35), c + w[1] * (e + u) - o[1]) for j, (u, h) in enumerate(prof)])
        P = np.array(rows, float); P[..., 1] += .05 * fbm(P[..., 0] * .9, P[..., 2] * .9, 1925, 3); skin(n, "travertine", P, 1.5, out=UP, tone=1.0)
        for k in range(26): R_ = rows[g.integers(m)]; u = R_[g.integers(1, 6)]; s = g.uniform(.3, .9); put(n, "travertine", turn(stone((s * 1.5, s * .5, s), int(g.integers(20)), sub=3), g.uniform(0, 6), (u[0], u[1] + .04, u[2])), tone=g.uniform(.85, 1.08))
    for i in range(16): t = i / 15; x, z = -838 - 14 * t, 3812 + 34 * t + 2 * np.sin(i); put(n, "travertine", turn(block((1.1, .3, .8), i, sub=3), i * .7, (x - o[0], gr(x, z) + .03, z - o[1])), tone=.95)


def bil(A, i, j):
    a, b = int(np.floor(i)), int(np.floor(j)); u, v = i - a, j - b; return float((A[b, a] * (1 - u) + A[b, a + 1] * u) * (1 - v) + (A[b + 1, a] * (1 - u) + A[b + 1, a + 1] * u) * v)


def bathhouse():
    """온천지기의 집: 돌 밑동의 통나무집과 물가로 내민 널마루, 가림천"""
    n = "bathhouse"; g = rng(1941); import north_places as N5; N5.chaletry(n, 4.6, 3.6, 1941, .55, 2.5, .0, .62, .0, (2.6, -1.4), [(-2.6, 0), (2.6, 0)], 2.2) if False else P1.house(n, 4.5, 3.0, 1942, floor=.5, high=2.5, pitch=.78, roof="shingle", fronts=(-3, 2.9), backs=(-1.5, 1.5), ends=((0,), (0,)), entry=0, stack=(3.0, -.6), stone_floor=True); rename(n, plaster="plank")
    for i in range(22): x = -5.25 + i * .5; put(n, "driftwood", beam((x, .42, 3.1), (x, .42, 8.2), .47, .07, i, up=UP), tone=g.uniform(.6, 1))
    solid(n, (0, .3, 5.7), (11, .3, 5.2))
    for x in (-5.2, 0, 5.2):
        for z in (4.5, 8.0): rod(n, "timber", (x, -1.6, z), (x, .4, z), .13, 8, .6)
    for e in (-1, 1):
        for z in (3.4, 5.7, 8.0): rod(n, "timber", (e * 5.3, .4, z), (e * 5.3, 2.6, z), .07, 8, .7)
        rod(n, "timber", (e * 5.3, 2.55, 3.3), (e * 5.3, 2.55, 8.2), .05, 7, .7)
        for k, z in enumerate((4.55, 6.85)): u, w = np.meshgrid(np.linspace(0, 1, 10), np.linspace(-1.05, 1.05, 7), indexing="ij"); sway(n, ("wool_white", "wool_blue")[k], np.stack([e * 5.3 + .05 * np.sin(w * 6), 2.52 - 1.9 * u, z + w], -1), u * .7, 1)
        lantern(n, (e * 5.3, 2.0, 8.28), .12)
    for i in range(3): put(n, "driftwood", beam((-1.1, .30 - .24 * i, 8.45 + .32 * i), (1.1, .30 - .24 * i, 8.45 + .32 * i), .34, .07, i, up=UP), tone=.8)
    v = np.array([(-1.2, .45, 8.2), (1.2, .45, 8.2), (1.2, -.9, 10.0), (-1.2, -.9, 10.0)]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))
    for i in range(4): x = -3.6 + i * .62; put(n, "driftwood", turn(cut((.5, .06, .34), i, sub=1), 0, (x, .92, 3.5)), tone=.8); put(n, "wool_white", turn(cut((.44, .14, .30), i + 4, sub=2), 0, (x, 1.03, 3.5)), tone=1)          # 개어 둔 수건
    put(n, "driftwood", turn(cut((2.7, .08, .42), 3, sub=2), 0, (-2.7, .86, 3.5)), tone=.7)


# ------------------------------------------------------------------ 날개, 연, 풍차
def wing(n, o, span, chord, c1, c2, seed=0, fold=0.):
    """천 날개: 구부러진 나무 뼈대에 두 빛깔의 천. o는 가운데, 앞은 -z"""
    R = V(*o)
    for e in (-1, 1):
        f = np.linspace(0, 1, 9); lead = [R + V(e * span * .5 * a, .34 * np.sin(a * 2.2), -chord * .42 + chord * .55 * a ** 1.8) for a in f]; line(n, "driftwood", lead, .032, 7, .9); tip = [R + V(e * span * .5 * a, .34 * np.sin(a * 2.2) * .8 - .08, chord * (.58 - .18 * np.abs(np.sin(a * np.pi * 3.)) * (a > .02)) - chord * .06 * a) for a in f]
        for i in (0, 3, 6, 8): line(n, "driftwood", [lead[i] * (1 - t) + tip[i] * t + UP * .10 * np.sin(np.pi * t) for t in np.linspace(0, 1, 5)], .018, 6, .85)
        L, B = np.array(lead), np.array(tip); t = np.linspace(0, 1, 7)[None, :, None]; P = L[:, None] * (1 - t) + B[:, None] * t + UP * .10 * np.sin(np.pi * t); m = 5; both(n, c1, P[:m], .42, 1., .75); both(n, c2, P[m - 1:], .42, 1., .75)


def wingdeck():
    """날개 벼랑의 널마루와 날개를 거는 틀. 앞(+z)이 벼랑 쪽"""
    n = "wingdeck"; g = rng(1961)
    for i in range(13): x = -2.4 + i * .4; put(n, "driftwood", beam((x, .28, -3.2), (x, .36, 3.6 + .1 * (i % 2)), .37, .08, i, up=UP), tone=g.uniform(.6, 1.05))
    solid(n, (0, .2, .2), (5.0, .34, 6.9)); v = np.array([(-2.4, -.4, -4.6), (2.4, -.4, -4.6), (2.4, .34, -3.2), (-2.4, .34, -3.2)]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4))); put(n, "driftwood", beam((-2.5, .05, -3.5), (2.5, .05, -3.5), .5, .1, 3, up=UP), tone=.8)
    for z in (-2.8, .2, 3.0): put(n, "timber", beam((-2.6, .16, z), (2.6, .16, z), .2, .2, 4), tone=.55); [rod(n, "timber", (e * 2.3, .2, z), (e * 2.3, -3.2, z - .5), .12, 8, .55) for e in (-1, 1)]
    for e in (-1, 1): rod(n, "driftwood", (e * 2.55, -.5, 3.2), (e * 2.55, 5.2, 3.2), .07, 8, .8); banner(n, DYES[0 if e < 0 else 2], (e * 2.55 + .75, 5.0, 3.2), 1.5, .95, (1, 0, 0), e); solid(n, (e * 2.55, 1.2, 3.2), (.2, 3, .2))
    for x in (-7.6, -4.2): rod(n, "timber", (x, -.5, -2.6), (x, 2.7, -2.6), .09, 8, .7); solid(n, (x, 1, -2.6), (.2, 3, .2))
    rod(n, "timber", (-8.0, 2.55, -2.6), (-3.8, 2.55, -2.6), .07, 8, .7)
    for i, (c1, c2) in enumerate((("wool_white", "wool_red"), ("wool_gold", "wool_blue"))):          # 세워 걸어 둔 날개
        before = {k: len(p) for k, p in H.S.items()}; wing(n, (0, 0, 0), 5.2, 1.7, c1, c2); X = np.array([[0, 0, -1.], [1, 0, 0], [0, 1, 0]])
        for k, p in H.S.items():
            for j in range(before.get(k, 0), len(p)):
                if k[0].split("@")[0] == n: q = list(p[j]); rot = lambda a: np.stack([a[:, 2] * .99 + .15 * a[:, 1], a[:, 0], -a[:, 1]], -1) @ np.eye(3); q[0] = rot(q[0]) + [-6.9 + i * 1.9, 2.35, -2.35]; q[3] = rot(q[3]); q[1] = q[1] if np.linalg.det(np.array([[0, .15, .99], [1, 0, 0], [0, -1, 0]])) > 0 else q[1][:, ::-1]; p[j] = tuple(q)
    put(n, "driftwood", turn(cut((1.9, .08, .8), 3, sub=2), .1, (-5.9, .85, .6)), tone=.8); [rod(n, "driftwood", (-5.9 + a * .8, -.1, .6 + b * .3), (-5.9 + a * .78, .84, .6 + b * .28), .045, 6) for a in (-1, 1) for b in (-1, 1)]; basket(n, (-5.4, .89, .6), 2); put(n, "wool_white", turn(cut((.7, .10, .5), 5, sub=2), .3, (-6.3, .94, .6)), tone=1); solid(n, (-5.9, .5, .6), (1.9, .9, .8), .1)


def wingworn():
    """플레이어가 드는 날개. 원점은 어깨, 앞은 -z"""
    n = "wingworn"; wing(n, (0, .42, .10), 6.4, 1.9, "wool_white", "wool_red"); R = lambda *p: V(*p)
    for e in (-1, 1): rod(n, "driftwood", (e * .46, .50, -.42), (e * .40, -.28, -.52), .020, 7, .9); rod(n, "rope", (e * 2.1, .72, -.25), (e * .40, -.28, -.52), .006, 4, .8); rod(n, "rope", (e * 1.9, .66, .75), (e * .40, -.28, -.52), .006, 4, .8)
    rod(n, "timber", (-.58, -.28, -.52), (.58, -.28, -.52), .022, 9, .9); rod(n, "rope", (.08, -.28, -.52), (.30, -.28, -.52), .028, 8, .6); rod(n, "rope", (-.30, -.28, -.52), (-.08, -.28, -.52), .028, 8, .6)


def kitepost():
    """연을 매는 기둥과 얼레"""
    n = "kitepost"; rod(n, "driftwood", (0, -.6, 0), (.05, 2.1, 0), .09, 8, .8); solid(n, (0, .8, 0), (.25, 2.2, .25)); rod(n, "driftwood", (-.32, 1.5, 0), (.36, 1.5, 0), .05, 7, .7); [rod(n, "driftwood", (-.3 + .6 * (i % 2), 1.5 + .22 * np.sin(i * .785), .22 * np.cos(i * .785)), (-.3 + .6 * (i % 2), 1.5, 0), .018, 5) for i in range(16)]; ring(n, "rope", (-.24, 1.5, 0), [(.15, 0), (.17, .05), (.17, .43), (.15, .48)], 12, .8, 0) if False else rod(n, "rope", (-.22, 1.5, 0), (.22, 1.5, 0), .15, 10, .8)


def kite_(n, c1, c2, shape):
    """연 하나. 가운데가 원점, 바람을 받는 면이 -z"""
    g = rng(7)
    if shape == 0:
        q = [V(0, 1.5, 0), V(1.1, .35, .12), V(0, -1.6, 0), V(-1.1, .35, .12)]
        for i in range(4):
            a, b = q[i], q[(i + 1) % 4]; t = np.linspace(0, 1, 4); P = np.stack([np.stack([(a * (1 - u) + b * u) * w for w in np.linspace(.01, 1, 4)]) for u in t]); both(n, (c1, c2)[i % 2], P + [0, 0, 0], .9, 1, .9)
        rod(n, "driftwood", q[0], q[2], .018, 5, .9); rod(n, "driftwood", q[1], q[3], .018, 5, .9); L = 5.
    else:
        u, w = np.meshgrid(np.linspace(-1, 1, 15), np.linspace(0, 1, 5), indexing="ij"); both(n, c1, np.stack([u * 2.1, .75 * np.cos(u * 1.3) - (.55 + .45 * np.abs(np.sin(u * 4.7))) * w * (1.1 - .5 * np.abs(u)), .25 * u * u], -1), .9, 1, .9); both(n, c2, np.stack([u * .35, .75 - .2 * np.abs(u) - 1.75 * w, 0 * u - .03], -1), .9, 1, .9); L = 3.5
    for e in (-1, 1) if shape else (0,): u, w = np.meshgrid(np.linspace(0, 1, 16), np.linspace(-.5, .5, 3), indexing="ij"); sway(n, c2, np.stack([e * .3 + w * .22 * (1 - .4 * u) + .3 * u * np.sin(u * 6), -1.4 * (1 if not shape else .7) - L * u, .6 * u + .12 * np.sin(u * 9)], -1), u * .9 + .08, 1)
def kite_a(): kite_("kite_a", "wool_red", "wool_gold", 0)
def kite_b(): kite_("kite_b", "wool_blue", "wool_white", 0)
def kite_c(): kite_("kite_c", "wool_gold", "wool_plum", 1)


def tornsails():
    """찢긴 풍차의 날개: 살만 남았고 천은 너덜거린다"""
    n = "tornsails"; g = rng(1981); put(n, "timber", log((0, 0, -1.2), (0, 0, .5), .24, 3, sides=10)[0], tone=.5)
    for i in range(4):
        q = i * np.pi / 2 + .5; a, b = V(np.cos(q), np.sin(q), 0), V(-np.sin(q), np.cos(q), 0); L = (8.2, 8.0, 4.1, 8.3)[i]; rod(n, "timber", a * .1, a * L, .11, 8, .5)
        for k in np.arange(1.6, L - .1, .62): g.random() < .84 and rod(n, "driftwood", a * k - b * .12, a * k + b * g.uniform(1.0, 1.55) + V(0, 0, .12), .035, 6, .6)
        rod(n, "driftwood", a * 1.6 + b * 1.45 + V(0, 0, .1), a * (L * .8) + b * 1.45 + V(0, 0, .1), .03, 6, .6)
        for k in range(4):
            s = g.uniform(1.6, max(L - 2.4, 2)); u, w = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 5), indexing="ij"); W_ = g.uniform(.6, 1.5); F = g.uniform(.8, 2.1); P = (a * s)[None, None] + a * (w * W_)[..., None] + b * ((1 - u) * 1.35)[..., None] - UP * (u * F * (.6 + .4 * np.sin(w * 9 + k)))[..., None] * .8 + V(0, 0, .16); sway(n, "canvas", P, u * .8, .75)


def millruin():
    """풍차 둘레에 떨어진 것: 부러진 날개, 깨진 맷돌, 널"""
    n = "millruin"; g = rng(1985); rod(n, "timber", (-3, .15, 5.5), (2.2, .35, 7.0), .11, 8, .5)
    for k in range(8): p = V(-3, .15, 5.5) * (1 - k / 8) + V(2.2, .35, 7.0) * k / 8; rod(n, "driftwood", p, p + V(-.35, .12, 1.25), .035, 6, .6)
    ring(n, "rock", (4.6, .0, 4.4), [(.0, .34), (.14, .34), (.16, .1), (.82, .1), (.9, .16), (.9, .36), (.16, .36)], 26, .9); put(n, "rock", turn(cut((1.5, .34, .9), 8, sub=3), .7, (5.9, .12, 5.6)), tone=.85)
    for i in range(16): x, z = g.uniform(-6, 6), g.uniform(4.5, 9); q = g.uniform(0, 3); put(n, "plank", turn(cut((g.uniform(.8, 1.9), .05, .2), i, sub=1), q, (x, .06, z)), tone=g.uniform(.4, .8))


# ------------------------------------------------------------------ 거인의 부엌, 바람 없는 숲
def giantkitchen():
    """언덕 거인이 사는 데: 솥, 통나무 걸상, 돌 식탁, 뼈 무더기, 양가죽을 이은 천막"""
    n = "giantkitchen"; g = rng(2001)
    for i in range(3): q = i / 3 * TAU + .4; put(n, "mossbark", log((np.cos(q) * 3.4, -.6, np.sin(q) * 3.4), (np.cos(q) * -.35, 6.6, np.sin(q) * -.35), .24, i, sides=10)[0], tone=.8); solid(n, (np.cos(q) * 2.6, 1.2, np.sin(q) * 2.6), (.6, 3.4, .6))
    ring(n, "iron", (0, 1.15, 0), [(.0, 0), (.75, .05), (1.35, .45), (1.62, 1.15), (1.50, 1.85), (1.36, 2.10), (1.58, 2.28), (1.48, 2.30), (1.22, 2.05), (1.3, 1.7)], 30, 1.0); a = np.linspace(0, TAU, 29); skin(n, "stew", np.stack([np.stack([np.cos(a) * r, np.full(29, 2.92) + .02 * np.sin(a * 4) * r, np.sin(a) * r], -1) for r in (0, .7, 1.33)], 0), 1, out=UP, tone=1); solid(n, (0, 2.0, 0), (2.7, 2.2, 2.7))
    for i in range(10): q, r = g.uniform(0, TAU), g.uniform(.2, 1.1); put(n, ("bone", "turnip", "turnip")[i % 3], turn(stone((.34, .30, .34), i, sub=3), i, (np.cos(q) * r, 2.95, np.sin(q) * r)), tone=.9)
    for e in (-1, 1): line(n, "iron", [(e * 1.5 * np.cos(t), 3.35 + 2.4 * np.sin(t), 0) for t in np.linspace(.0, 1.45, 8)], .05, 6, .8)
    for i in range(15): q = i / 15 * TAU; put(n, "rock", crag((1.0, .85, .85), i, i, (np.cos(q) * 2.1, .18, np.sin(q) * 2.1)), tone=g.uniform(.25, .5))
    for i in range(16): q = i * .75; rod(n, "char", (np.cos(q) * 1.7, .08, np.sin(q) * 1.7), (-np.cos(q) * .3, .55, -np.sin(q) * .3), .14, 7, .8)
    skin(n, "ember", np.array([[(-1.2, .34, -1.2), (-1.2, .34, 1.2)], [(1.2, .34, -1.2), (1.2, .34, 1.2)]]), 1, out=UP, tone=1, uv=np.array([[[0, .9], [0, .2]], [[.8, .9], [.8, .2]]]))
    slab_(n, (8.2, 2.2, -2.5), (5.6, .9, 3.6), 2002, .3, .95, "rock"); [slab_(n, (8.2 + e * 1.8, .8, -2.5 - e * .5), (1.2, 2.9, 2.2), 2004 + e, .3, .85, "rock") for e in (-1, 1)]          # 돌 식탁(높이 2.6m)
    for i, (x, z, r) in enumerate(((7.0, -1.9, .55), (9.4, -3.2, .48))): ring(n, "driftwood", (x, 2.62, z), [(.0, .04), (r * .6, .04), (r, .34), (r * 1.06, .36), (r * .9, .34), (r * .5, .1), (0, .08)], 16, .7)
    rod(n, "bone", (8.0, 2.75, -3.4), (9.3, 2.8, -1.6), .09, 8, 1); put(n, "iron", turn(cut((1.6, .07, .34), 2, sub=2), .9, (8.6, 2.72, -1.6)), tone=1.1)
    put(n, "logend", log((5.2, .9, 1.2), (5.25, .96, 1.2), 1.1, 3, sides=16)[0], tone=.01) if False else None
    for x, z in ((4.9, 1.0), (11.8, 1.2)): put(n, "mossbark", log((x, -.5, z), (x, 1.35, z), 1.05, int(x), sides=18, ends=False)[0], tone=.9); a = np.linspace(0, TAU, 19); skin(n, "logend", np.stack([np.stack([x + np.cos(a) * r, np.full(19, 1.36), z + np.sin(a) * r], -1) for r in (0, .6, 1.06)], 0), 2.2, out=UP, tone=1, uv=np.stack([np.stack([.5 + np.cos(a) * r / 2.3, .5 + np.sin(a) * r / 2.3], -1) for r in (0, .6, 1.06)], 0)); solid(n, (x, .6, z), (1.9, 1.5, 1.9))
    c = (-9.5, -4.5)          # 가죽 천막
    for i in range(7): q = -.3 + i / 6 * 3.7; put(n, "mossbark", log((c[0] + np.cos(q) * 5.4, -.5, c[1] - np.sin(q) * 4.6), (c[0] + np.cos(q) * .3, 7.4, c[1] - np.sin(q) * .3), .17, i, sides=8)[0], tone=.7)
    for i in range(6):
        u, w = np.meshgrid(np.linspace(0, 1, 8), np.linspace(0, 1, 6), indexing="ij"); q = -.3 + (i + w) / 6 * 3.7; r = (1 - u) * (5.5 - .5 * np.sin(np.pi * w)) + .3; P = np.stack([c[0] + np.cos(q) * r, .1 + 7.1 * u, c[1] - np.sin(q) * r * .86], -1); both(n, ("hide", "wool_white", "hide", "leather", "hide", "wool_white")[i], P, 2.2, .8, .5); m = P[3, 3]; solid(n, (m[0], 1.6, m[2]), (.5, 3.6, 2.9), np.arctan2(m[2] - c[1], m[0] - c[0]) * -1)
    for i in range(40): x, z = c[0] + g.normal(0, 1.6), c[1] + .4 + g.normal(0, 1.2); put(n, "wool_white", turn(stone((.9, .34, .8), i % 9, sub=3), i, (x, .1 + .1 * g.random(), z)), tone=g.uniform(.6, .9))
    for i in range(110):
        q, r = g.uniform(0, TAU), 2.6 * np.sqrt(g.random()); x, z = 1.5 + np.cos(q) * r, 8.5 + np.sin(q) * r; y = .9 * (1 - r / 2.7) * g.random(); l = g.uniform(.25, 1.0); a = g.uniform(0, 3.14); rod(n, "bone", (x, y + .05, z), (x + np.cos(a) * l, y + g.uniform(.05, .3), z + np.sin(a) * l), g.uniform(.03, .08), 6, g.uniform(.7, 1))
    for i in range(6): put(n, "bone", turn(stone((.42, .36, .62), i, sub=3), i * 1.3, (1.5 + np.cos(i * 1.1) * 2.1, .2, 8.5 + np.sin(i * 1.1) * 2.0)), tone=.95)
    put(n, "driftwood", log((-4.2, .3, 4.8), (-.5, .45, 9.8), (.20, .42), 3, sides=12)[0], tone=.85)


def stillbells():
    """바람 없는 숲의 한가운데: 마른 나무에 매단 수백 개의 종. 울린 적이 없다"""
    n = "stillbells"; g = rng(2021); tips = []
    def grow(p, d, L, r, k):
        for i in range(4): d = d + g.normal(0, .12, 3) + UP * .03; d /= np.linalg.norm(d); q = p + d * L / 4; put(n, "deadwood", log(p, q + d * .04, (r, r * .88), i + k * 7, sides=max(6, 11 - k * 2), ends=False)[0], tone=g.uniform(.75, 1)); p, r = q, r * .88
        if k < 3:
            for e in range(3 if k else 4): a = g.uniform(0, TAU); f = V(np.cos(a), g.uniform(.15, .7), np.sin(a)); grow(p, d * .55 + f * .8, L * g.uniform(.55, .75), r * .72, k + 1)
        else: tips.append(p)
        k > 0 and tips.append(p - d * L * .4)
    grow(V(0, -.6, 0), V(.06, 1, 0), 5.2, .62, 0); solid(n, (0, 1.8, 0), (1.0, 5, 1.0))
    for i in range(7): q = i / 7 * TAU; put(n, "deadwood", log((0, .6, 0), (np.cos(q) * 2.6, -.3, np.sin(q) * 2.6), (.34, .12), i, sides=8, ends=False)[0], tone=.8)
    for p in tips:
        for k in range(2):
            if p[1] < 2: continue
            L = g.uniform(.25, 1.1); x, y, z = p + V(g.normal(0, .15), 0, g.normal(0, .15)); rod(n, "rope", (x, y, z), (x, y - L, z), .006, 3, .7); r = g.uniform(.05, .10); ring(n, "bronze", (x, y - L - r * 2, z), [(r, 0), (r * .86, r * .5), (r * .55, r * 1.6), (.01, r * 2)], 9, g.uniform(.7, 1.1))
    for i in range(12): q = i / 12 * TAU; put(n, "mossy", crag((1.1, .8, .9), 2022 + i, i, (np.cos(q) * 6.2, .1, np.sin(q) * 6.2)), tone=g.uniform(.7, 1))


def echocave():
    """메아리 동굴의 어귀: 산비탈에 벌어진 높은 틈. 안은 얕고 어둡다. 앞은 +z"""
    n = "echocave"; g = rng(2041)
    for i, (x, y, z, s) in enumerate(((-5.6, 3.0, -.5, (6.2, 11, 6.5)), (5.4, 2.4, -.9, (6.0, 9.6, 6.4)), (-.6, 8.9, -1.6, (16, 6.4, 8.5)), (0, 4.2, -10.5, (16, 17, 7.0)), (-5.2, 2.8, -6.6, (5.0, 10.5, 7.5)), (5.0, 2.8, -6.8, (5.0, 10.5, 7.5)), (-10.0, 1.2, .2, (4.6, 5.6, 5.0)), (9.6, 1.0, -.3, (4.6, 5.0, 5.0)), (0, 9.0, -6.6, (15, 6.4, 10)), (-7.6, .4, 4.6, (2.2, 1.7, 2.0)), (6.6, .3, 4.4, (2.6, 1.6, 2.2)))): put(n, "cliff", crag(s, 2042 + i, g.normal(0, .15), (x, y, z)), tone=g.uniform(.72, 1)); solid(n, (x, y, z), [k * .84 for k in s])
    a = np.array([[(-3.4, .06, -8.4), (-3.4, .06, 3)], [(3.4, .06, -8.4), (3.4, .06, 3)]], float); skin(n, "oldrock", a, 1.8, out=UP, tone=.6)
    for i in range(20): x, z = g.uniform(-2.8, 2.8), g.uniform(-7, 3.5); s = g.uniform(.12, .4); put(n, "cliff", turn(stone((s * 1.4, s, s), i % 9, sub=2), i, (x, s * .3, z)), tone=.8)
    for i in range(9): x = -2.2 + i * .55; L = g.uniform(.5, 1.4); z = -3.0 - g.uniform(0, 3.5); put(n, "cliff", log((x, 6.9, z), (x + .05, 6.5 - L, z), (.30, .02), i, sides=8, ends=False)[0], tone=.6)
    for (p, q), parts in H.S.items():          # 안으로 들수록 어둡다
        if p.split("@")[0] == n and q != "solid":
            for v, t, uv, nn, c in parts: c[:, 0] *= np.where((np.abs(v[:, 0]) < 3.9) & (v[:, 1] < 7.4), np.interp(v[:, 2], [-7, -3, 2.5], [.10, .28, 1.]), 1.)


ALL = [woolhouse, woolhouse_b, woolhigh, weavehall, dyerack, dyevats, shearbench, windmast, pinwheel, terracewalls, windarch, singstone_a, singstone_b, singstone_c, cliffwing, cliffnest, cliffgate, griffinnest, gianttomb, giantbier, ribs_, springrims, bathhouse, wingdeck, wingworn, kitepost, kite_a, kite_b, kite_c, tornsails, millruin, giantkitchen, stillbells, echocave]
FARS = ["springrims", "woolhouse", "woolhouse_b", "woolhigh", "weavehall", "terracewalls", "gianttomb", "bathhouse", "giantkitchen", "stillbells", "dyerack", "griffinnest"]


def main():
    H.S.clear(); want = sys.argv[1:]; name = lambda m: "giantribs" if m is ribs_ else m.__name__
    for make in ALL:
        if not want or name(make) in want: make(); print(name(make), sum(len(q[1]) for (p, s), ps in H.S.items() if p.split("@")[0] == name(make) and "far" not in p for q in ps), flush=True)
    for n in FARS:
        if not want or n in want: afar(n); lighter(n)
    merge()
    for n in ("gianttomb", "terracewalls"): slices(n, 24.)
    M.save(os.path.join(HERE, "../../game/wilds/models/wind.glb") if not want else "/tmp/wind_some.glb")


if __name__ == "__main__":
    import wind_places; wind_places.main()
