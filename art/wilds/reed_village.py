"""안개 갈대밭(0.1.75)의 사람이 지은 것: 널다리, 갈대 집과 큰 갈대 집, 갈대 배, 등불 기둥, 물 푸는 풍차, 이탄, 약초집. reed_places.py가 부른다.
물 위에 서는 것의 원점은 마루의 높이(물낯에서 DECK 위). 기둥은 아래로 3.4m 내려간다. 앞은 +z"""
import os
import numpy as np
from river_places import *          # noqa: F403
from river_places import V, H, UP, TAU, put, solid, skin, beam, log, block, stone, turn, ring, rod, fbm, both, rng, lantern, barrel
from places import thatch
OUT = os.environ.get("OUT_DIR", "/root/build") + "/wilds"; DECK = .55
D = np.load(OUT + "/reed.npz")


def line(n, s, pts, r, sides=6, tone=.7):
    for a, b in zip(pts, pts[1:]): rod(n, s, a, b, r, sides, tone)


def board(a, b, w, h, seed):
    """가벼운 널빤지 한 장(면 16): 윗모서리만 깎는다. beam은 44라 널다리 전체가 너무 무거워진다"""
    g = rng(seed); a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d); d /= L; s = np.cross(d, UP); s /= np.linalg.norm(s); t = np.cross(s, d); e = .011; x, y = w / 2, h / 2; off = g.random(2) * 4; R = [(-x, -y), (x, -y), (x, y - e), (x - e, y), (-x + e, y), (-x, y - e)]; P, T, U, N, C = [], [], [], [], []; run = 0.; j0, j1 = g.normal(0, .004, 2)
    for i in range(6):
        p, q = R[i], R[(i + 1) % 6]; m = np.array([q[1] - p[1], p[0] - q[0]]); l = np.hypot(*m); m /= l; o = len(P)
        for c, k, j in ((a, 0, j0), (b, L, j1)):
            for pt, r in ((p, run), (q, run + l)): P.append(c + s * (pt[0] + j) + t * pt[1]); U.append([r / .9 + off[0], k / .9 + off[1]]); N.append(s * m[0] + t * m[1]); C.append(1. if i in (2, 3, 4) else .7)
        T += [(o, o + 1, o + 3), (o, o + 3, o + 2)]; run += l
    for c, sg in ((a, -1), (b, 1)):
        o = len(P)
        for pt in ((-x, -y), (x, -y), (x, y - e), (-x, y - e)): P.append(c + s * pt[0] + t * pt[1]); U.append([pt[0] * 2 + off[1], pt[1] * 2 + off[0]]); N.append(d * sg); C.append(.7)
        T += [(o, o + 1, o + 2), (o, o + 2, o + 3)]
    P, T, N = np.array(P), np.array(T), np.array(N); f = np.einsum("ij,ij->i", np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]), N[T[:, 0]]) ; T[f < 0] = T[f < 0][:, ::-1]; return P, T, np.array(U), N, np.array(C)


def ramp(n, a, b, w, t=.24):
    """비스듬한 바닥의 부딪히는 면"""
    v, tt, uv, nn, s = beam(a, b, w, t, 1, wear=0); put(n, "solid", (v, tt, uv, nn, np.ones(len(v))))


def walkway(n, pts, half, seed, rope=0, step=.30, deep=3.4, rail=.0, post=2.6):
    """널을 가로로 깐 길. pts는 (x, 마루 높이, z)의 줄"""
    g = rng(seed); p = np.array(pts, float); s = np.r_[0, np.cumsum(np.hypot(*np.diff(p[:, [0, 2]], axis=0).T))]; at = lambda q: V(*[np.interp(q, s, p[:, k]) for k in range(3)])
    def way(q): d = at(min(q + .6, s[-1])) - at(max(q - .6, 0)); return d / max(np.linalg.norm(d), 1e-6)
    q = step / 2
    while q < s[-1]:
        d = way(q); o = V(-d[2], 0, d[0]); o /= np.linalg.norm(o); c = at(q); w = half + g.normal(0, .05); tilt = g.normal(0, .012)
        put(n, "driftwood", board(tuple(c - o * w + UP * (-.03 + tilt)), tuple(c + o * w + UP * (-.03 - tilt)), step * .90, .055, int(g.integers(99))), tone=g.uniform(.5, 1)) if g.random() > .015 else None
        q += step * g.uniform(.96, 1.04)
    m = max(1, int(np.ceil(s[-1] / 2.)))
    for i in range(m):
        a, b = at(s[-1] * i / m), at(s[-1] * (i + 1) / m); d = way(s[-1] * (i + .5) / m); o = V(-d[2], 0, d[0]); ramp(n, tuple(a - UP * .13 - d * .12), tuple(b - UP * .13 + d * .12), 2 * half)
        for e in (-1, 1): put(n, "timber", board(tuple(a + o * e * half * .78 - UP * .14), tuple(b + o * e * half * .78 - UP * .14), .10, .14, i % 7), tone=.5)
    k = max(1, round(s[-1] / post)); tops = {-1: [], 1: []}
    for i in range(k + 1):
        q = s[-1] * i / k; c, d = at(q), way(q); o = V(-d[2], 0, d[0]); put(n, "timber", board(tuple(c - o * (half + .12) - UP * .25), tuple(c + o * (half + .12) - UP * .25), .13, .15, 3), tone=.5)
        for e in (-1, 1):
            high = rail if rail and (rope == 0 or e == rope or rope == 2) else g.uniform(.10, .28); t = c + o * e * (half + .05); lean = V(*g.normal(0, .05, 3)) * V(1, 0, 1); put(n, "driftwood", log(tuple(t - UP * deep), tuple(t + UP * high + lean), (.095, .075), int(g.integers(99)), sides=8)[0], tone=g.uniform(.5, .8)); tops[e].append(t + UP * (high - .1) + lean)
    if rail:
        for e in (-1, 1):
            if rope in (0, 2) or e == rope:
                for a, b in zip(tops[e], tops[e][1:]): line(n, "rope", [a + (b - a) * f - UP * .16 * np.sin(np.pi * f) for f in np.linspace(0, 1, 6)], .022, 5, .8)


def sheaf(n, a, b, r, seed, binds=4, tone=.9, sides=10):
    """단단히 묶은 갈대 다발. 점이 여럿이면 휘어 간다"""
    p = [np.array(q, float) for q in (a if b is None else [a, b])]; g = rng(seed)
    for i, (u, v) in enumerate(zip(p, p[1:])): put(n, "reed", log(tuple(u), tuple(v + (v - u) * .04), r if np.ndim(r) == 0 else (r[0] + (r[1] - r[0]) * i / (len(p) - 1), r[0] + (r[1] - r[0]) * (i + 1) / (len(p) - 1)), int(g.integers(99)), sides=sides, ends=i in (0, len(p) - 2))[0], tone=tone * g.uniform(.88, 1.05))
    s = np.r_[0, np.cumsum([np.linalg.norm(v - u) for u, v in zip(p, p[1:])])]; q = np.array(p)
    for f in np.linspace(.06, .94, binds):
        at = lambda t: V(*[np.interp(t * s[-1], s, q[:, k]) for k in range(3)]); c, d = at(f), at(min(f + .02, 1)) - at(max(f - .02, 0)); d /= np.linalg.norm(d); rr = (r if np.ndim(r) == 0 else r[0] + (r[1] - r[0]) * f) * 1.06; put(n, "rope", log(tuple(c - d * .045), tuple(c + d * .045), rr, 3, sides=sides, ends=True)[0], tone=.6)


def arch(w, h, z, m=13, lo=0.):
    """갈대 집의 둥근 등줄기: 아래는 곧고 위에서 휘어 만난다"""
    t = np.linspace(0, np.pi, m); return np.stack([-w * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** .72, lo + h * np.abs(np.sin(t)) ** .80, np.full(m, z)], -1)


def matskin(n, w, h, z0, z1, seed, lo=0., out=.0, tone=.85, inner=True):
    """등줄기 사이에 씌운 갈대 거적: 가로로 결이 진다"""
    m = max(2, int((z1 - z0) / .55)) + 1; z = np.linspace(z0, z1, m); P = np.stack([arch(w + out, h + out, q, 29, lo) for q in z]); k = np.linspace(0, 1, 29); b = .035 * fbm(z[:, None] * 2.3, k[None] * 20, seed, 3); mid = V(0, lo + h * .35, 0); o = P - mid; o[..., 2] = 0; o /= np.linalg.norm(o, axis=-1)[..., None]; P = P + o * b[..., None]
    L = np.linspace(0, (np.pi * (w + h) / 2), 29); uv = np.stack(np.broadcast_arrays(z[:, None] / 1.1, L[None] / 1.1), -1); ao = np.clip(.45 + 1.1 * np.minimum(k, 1 - k) * 4, .45, 1)[None].repeat(m, 0) * np.clip(.9 + 3 * b, .7, 1); skin(n, "reed", P, out=o, tone=tone, uv=uv, ao=ao)
    if inner: skin(n, "reed", P - o * .09, out=-o, tone=tone * .55, uv=uv, ao=ao * .8)
    for f in (.16, .33, .5, .67, .84): i = int(f * 28); line(n, "rope", [P[j, i] + o[j, i] * .03 for j in range(0, m)], .020, 4, .6)


def archhouse(n, w, h, L, seed, ribs, door=.62, front=True, pad=1.1, rib=.17):
    """둥근 갈대 집. 마루 위에 서고 앞(+z)에 문이 난다"""
    g = rng(seed); z0, z1 = -L / 2, L / 2
    for i, z in enumerate(np.linspace(z0, z1, ribs)): a = arch(w, h, z, 13); sheaf(n, list(a[:7]), None, (rib, rib * .72), seed + i, 5); sheaf(n, list(a[::-1][:7]), None, (rib, rib * .72), seed + i + 50, 5)
    matskin(n, w - rib * .2, h - rib * .2, z0, z1, seed)
    for z, o in ((z0 + .05, -1), (z1 - .05, 1)):          # 앞뒤의 벽: 세워 묶은 갈대와 바람 통하는 격자
        xs = np.linspace(-w * .94, w * .94, max(9, int(w / .21)))
        for i, x in enumerate(xs):
            f = min(1, abs(x) / w); top = h * (1 - f ** (1 / .72 * 2)) ** .40 - .06
            if o > 0 and abs(x) < door: a, b = 2.02, top
            else: a, b = 0, top
            if b - a > .15: grid = a > 1 or (top > 2.5); y1 = min(b, 2.0) if grid and a < 1 else b; (a < 1) and put(n, "reed", log((x, a, z), (x + g.normal(0, .015), y1, z), xs[1] / 2 - xs[0] / 2 + .015, int(g.integers(99)), sides=7, ends=False)[0], tone=g.uniform(.68, .95))
        for d in (-1, 1):          # 격자
            for c in np.arange(-w - h, w + h, .42):
                p = [(c + d * t, 2.0 + t) for t in np.arange(0, h - 1.9, .12)]; p = [q for q in p if abs(q[0]) < w * .97 and q[1] < h * (1 - (min(1, abs(q[0]) / w)) ** 2.78) ** .40 - .04]
                if len(p) > 2: put(n, "reed", log((p[0][0], p[0][1], z + .03 * d), (p[-1][0], p[-1][1], z + .03 * d), .022, 3, sides=5, ends=False)[0], tone=.8)
        sheaf(n, (-w * .93, 2.0, z + o * .06), (w * .93, 2.0, z + o * .06), .075, seed + 9, 7); sheaf(n, (-w * .96, .12, z + o * .04), (-door if o > 0 else 0, .12, z + o * .04), .07, 4, 3); sheaf(n, (door if o > 0 else 0, .12, z + o * .04), (w * .96, .12, z + o * .04), .07, 5, 3)
        solid(n, ((-w - door) / 2, h * .4, z), (w - door, h * .8, .25)); solid(n, ((w + door) / 2, h * .4, z), (w - door, h * .8, .25)); o < 0 and solid(n, (0, h * .4, z), (2 * door, h * .8, .25))
    for e in (-1, 1): sheaf(n, (e * (door + .05), 0, z1), (e * (door + .03), 2.1, z1), .09, 6 + e, 4); solid(n, (e * (w - .05), h * .3, 0), (.3, h * .75, L)); solid(n, (e * w * .8, h * .78, 0), (w * .5, .3, L))
    solid(n, (0, h, 0), (w * 1.5, .3, L))
    u, q = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-1, 1, 7), indexing="ij"); both(n, ["wool_red", "wool_blue", "wool_gold", "wool_green"][seed % 4], np.stack([door * .55 + q * door * .46, 2.0 - u * 1.9, z1 + .1 + .05 * np.sin(q * 7 + u * 2)], -1), .6, .85, .6)          # 문에 드리운 천
    return g


def platform(n, x0, x1, z0, z1, seed, deep=3.4, rail=(), y=0.):
    """기둥 위의 마루"""
    g = rng(seed); k = int((z1 - z0) / .30)
    for i in range(k): z = z0 + (i + .5) * (z1 - z0) / k; c = g.uniform(x0 * .6 + x1 * .4, x0 * .4 + x1 * .6); [put(n, "driftwood", board((a + g.normal(0, .03), y - .03, z), (b + g.normal(0, .03), y - .03, z), .275, .055, int(g.integers(99))), tone=g.uniform(.5, 1)) for a, b in ((x0, c - .01), (c + .01, x1))]
    solid(n, ((x0 + x1) / 2, y - .13, (z0 + z1) / 2), (x1 - x0, .24, z1 - z0))
    for x in np.linspace(x0 + .25, x1 - .25, max(2, round((x1 - x0) / 2.6))):
        put(n, "timber", board((x, y - .15, z0), (x, y - .15, z1), .14, .17, 3), tone=.5)
        for z in np.linspace(z0 + .25, z1 - .25, max(2, round((z1 - z0) / 2.8))): put(n, "driftwood", log((x + g.normal(0, .06), y - deep, z + g.normal(0, .06)), (x, y - .12, z), (.13, .11), int(g.integers(99)), sides=8)[0], tone=g.uniform(.45, .75))
    for e in rail:          # 난간을 두르는 변
        a, b = {"w": ((x0, z0), (x0, z1)), "e": ((x1, z0), (x1, z1)), "n": ((x0, z0), (x1, z0)), "s": ((x0, z1), (x1, z1))}[e]; L = np.hypot(b[0] - a[0], b[1] - a[1]); m = max(1, round(L / 2.)); q = [V(a[0] + (b[0] - a[0]) * i / m, y, a[1] + (b[1] - a[1]) * i / m) for i in range(m + 1)]
        for c in q: put(n, "driftwood", log(tuple(c - UP * .2), tuple(c + UP * .95), .06, int(g.integers(99)), sides=7)[0], tone=.7)
        for h in (.50, .88): [rod(n, "driftwood", u + UP * h, v + UP * h, .032, 6, .8) for u, v in zip(q, q[1:])]
        solid(n, ((a[0] + b[0]) / 2, y + .5, (a[1] + b[1]) / 2), (abs(b[0] - a[0]) + .1, 1., abs(b[1] - a[1]) + .1))


def bundlestack(n, at, seed, m=7):
    """말리려고 세워 묶은 갈대단"""
    g = rng(seed)
    for i in range(m):
        a = i / m * TAU + g.normal(0, .1); p = V(*at) + V(np.cos(a) * .42, 0, np.sin(a) * .42); t = V(*at) + V(np.cos(a) * .09, 1.75 + g.normal(0, .1), np.sin(a) * .09); put(n, "reed", log(tuple(p), tuple(t), (.13, .07), i, sides=7)[0], tone=g.uniform(.75, 1))
        for k in range(6): q = t + V(*g.normal(0, .10, 3)) * V(1, 0, 1); w = V(*g.normal(0, .5, 3)) * V(1, 0, 1) * .25; put(n, "reed", H_tri(t, q + UP * g.uniform(.25, .5) + w), tone=1.05)
    put(n, "rope", log(tuple(V(*at) + UP * 1.28), tuple(V(*at) + UP * 1.36), .235, 3, sides=9, ends=False)[0], tone=.6)


def H_tri(a, b, w=.035):
    a, b = np.array(a, float), np.array(b, float); o = np.cross(b - a, V(.3, .2, 1)); o *= w / np.linalg.norm(o); v = np.array([a - o, a + o, b]); t = np.array([(0, 1, 2), (0, 2, 1)]); m = np.tile([0, .6, .8], (3, 1)); return v, t, np.array([(0, 0), (.06, 0), (.03, .5)]), m, np.array([.7, .7, 1.])


def jars(n, at, g, m=3):
    for i in range(m): s = g.uniform(.7, 1.15); ring(n, "clay", (at[0] + i * .42 + g.normal(0, .05), at[1], at[2] + g.normal(0, .14)), [(.0, 0), (.13 * s, 0), (.20 * s, .17 * s), (.17 * s, .32 * s), (.09 * s, .38 * s), (.11 * s, .42 * s), (.08 * s, .41 * s), (.0, .36 * s)], 12, g.uniform(.7, 1))


def reedhouse_a():
    n = "reedhouse_a"; platform(n, -3.1, 3.1, -3.9, 4.6, 3101, rail=("w",)); g = archhouse(n, 2.35, 3.25, 6.4, 3102, 6); jars(n, (1.3, 0, 3.9), g); bundlestack(n, (-2.3, 0, 4.0), 3103); lantern(n, (1.15, 2.25, 3.55)); eelbasket(n, (2.6, .2, 3.1), .4)


def reedhouse_b():
    n = "reedhouse_b"; platform(n, -3.4, 3.4, -4.4, 5.2, 3111, rail=("e",)); g = archhouse(n, 2.65, 3.7, 7.2, 3113, 7); lantern(n, (-1.2, 2.25, 3.95)); jars(n, (-2.9, 0, 4.5), g, 2)
    for x in (1.2, 3.0): put(n, "driftwood", log((x, -.1, 4.7), (x, 2.0, 4.7), .05, 3, sides=7)[0], tone=.7)
    rod(n, "driftwood", (1.0, 1.92, 4.7), (3.2, 1.92, 4.7), .035, 6, .8)
    for i in range(9): x = 1.25 + i * .21; L = g.uniform(.55, .85); put(n, "leather", log((x, 1.9, 4.7), (x + g.normal(0, .02), 1.9 - L, 4.7), (.028, .014), i, sides=6)[0], tone=g.uniform(.5, .8))          # 말리는 장어


def reedhouse_c():
    """네모난 갈대 집: 거적 벽에 두툼한 갈대 지붕"""
    n = "reedhouse_c"; g = rng(3121); X, Z = 2.9, 2.2; platform(n, -3.6, 3.6, -2.9, 4.1, 3121, rail=("w",)); thatch(n, X, Z, 2.35, 4.9, g, over=.75, gable=.6, thick=.42, surface="reed")
    for (x0, z0), (x1, z1) in (((-X, Z), (-.6, Z)), ((.6, Z), (X, Z)), ((-X, -Z), (X, -Z)), ((-X, -Z), (-X, Z)), ((X, -Z), (X, Z))):
        L = np.hypot(x1 - x0, z1 - z0); m = int(L / .17)
        for i in range(m + 1): f = i / m; x, z = x0 + (x1 - x0) * f, z0 + (z1 - z0) * f; top = 2.55 + (0 if x0 != x1 else 2.1 * (1 - abs(z) / Z)); put(n, "reed", log((x, 0, z), (x + g.normal(0, .01), top, z), .095, int(g.integers(99)), sides=7, ends=False)[0], tone=g.uniform(.65, .92))
        for y in (.3, 1.3, 2.2): o = V(0, 0, np.sign(z0) * .1) if x0 != x1 else V(np.sign(x0) * .1, 0, 0); sheaf(n, V(x0, y, z0) + o, V(x1, y, z1) + o, .05, 3, 4)
        solid(n, ((x0 + x1) / 2, 1.3, (z0 + z1) / 2), (abs(x1 - x0) + .2, 2.7, abs(z1 - z0) + .2))
    for x in (-3.3, 3.3): put(n, "timber", log((x, 0, 3.8), (x, 2.0, 3.0), .07, 3, sides=7)[0], tone=.6)
    u, q = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-1, 1, 7), indexing="ij"); both(n, "wool_blue", np.stack([.25 + q * .32, 2.1 - u * 1.9, Z + .12 + .05 * np.sin(q * 7 + u * 2)], -1), .6, .85, .6); skin(n, "dark", np.array([[(-.6, 0, Z - .25), (-.6, 2.3, Z - .25)], [(.6, 0, Z - .25), (.6, 2.3, Z - .25)]]), out=V(0, 0, 1), tone=.05); lantern(n, (1.3, 2.05, 2.75)); jars(n, (-2.6, 0, 2.9), g); eelbasket(n, (2.7, .2, 3.3), 1.2); eelbasket(n, (2.3, .2, 3.6), .9)


def eelbasket(n, at, yaw, L=.95):
    """버들로 짠 장어 통발"""
    c, s = np.cos(yaw), np.sin(yaw); prof = [(.17, 0), (.15, .25), (.12, .6), (.07, .95)]; P = lambda a, r, t: V(at[0] + c * t * L - s * np.cos(a) * r, at[1] + np.sin(a) * r, at[2] + s * t * L + c * np.cos(a) * r)
    for k in range(10): a = k / 10 * TAU; line(n, "timber", [P(a, r, t) for r, t in prof], .009, 4, .9)
    for t in np.linspace(0, .95, 9): r = np.interp(t, [q[1] for q in prof], [q[0] for q in prof]); line(n, "timber", [P(a, r, t) for a in np.linspace(0, TAU, 11)], .008, 4, .75)


def reedhall():
    """마을의 큰 갈대 집: 열한 줄기의 굵은 등줄기와 높은 격자벽. 안이 들여다보이고 걸어 들어간다"""
    n = "reedhall"; w, h, L = 4.3, 6.1, 17.; platform(n, -5.6, 5.6, -9.4, 12.5, 3131); g = archhouse(n, w, h, L, 3132, 11, door=1.15, rib=.30)
    for e in (-1, 1):          # 문 앞의 높은 갈대 기둥
        sheaf(n, (e * 4.55, 0, L / 2 + .2), (e * 4.0, 8.4, L / 2 + .35), (.42, .20), 41, 9, sides=13); solid(n, (e * 4.5, 2, L / 2 + .2), (.8, 4, .8))
        for k in range(26): a = g.uniform(0, TAU); t = V(e * 4.0, 8.35, L / 2 + .35); put(n, "reed", H_tri(t + V(np.cos(a) * .12, -.1, np.sin(a) * .12), t + V(np.cos(a) * .55, g.uniform(.5, 1.0), np.sin(a) * .55), .05), tone=1.05)
        lantern(n, (e * 2.1, 3.0, L / 2 + .55), .19)
        for i in range(7): z = -7.0 + i * 2.1; ring(n, "wool_" + ["red", "blue", "gold"][i % 3], (e * 3.2, .02, z), [(0, .10), (.34, .10), (.42, .05), (.40, 0), (0, 0)], 12, .8)          # 방석
    for z in (-4.5, 0, 4.5): u, q = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(-1, 1, 7), indexing="ij"); skin(n, "rug", np.stack([u * 1.7, .012 + .006 * np.sin(u * 9 + q * 5), z + q * 1.9], -1), 1.1, out=UP, tone=.8)
    ring(n, "clay", (0, .0, 2.2), [(.72, 0), (.78, .22), (.70, .26), (.62, .14), (0, .12)], 16, .7); [put(n, "bark", turn(log((-.38, .2, 0), (.38, .24, 0), .05, i, sides=7)[0], i * 1.1, (0, .02, 2.2)), tone=.35) for i in range(4)]; solid(n, (0, .12, 2.2), (1.4, .3, 1.4))
    for z in (-6, -1.5, 3, 7): rod(n, "rope", (0, h - .25, z), (0, 3.6, z), .012, 4, .7); lantern(n, (0, 3.2, z), .17)
    jars(n, (-3.0, 0, 10.6), g, 4); bundlestack(n, (4.5, 0, 11.3), 3134); bundlestack(n, (3.4, 0, 11.6), 3135)


def fenplaza():
    """마을 가운데의 넓은 마루와 네 갈래 널다리. 원점은 마을의 가운데"""
    n = "fenplaza"; platform(n, -9, 9, -6.5, 7, 3141)
    walkway(n, [(-42.5, 0, -2), (-30, 0, 0), (-9, 0, 0)], 1.5, 3142, step=.31); walkway(n, [(9, 0, 0), (33, 0, 0), (44.5, 0, 4)], 1.5, 3143, step=.31)
    walkway(n, [(-4, 0, 7), (-5, 0, 22), (-8, 0, 36), (-6, 0, 54)], 1.15, 3144); walkway(n, [(-22, 0, -1.4), (-24, 0, -20), (-20, 0, -38)], 1.1, 3145); walkway(n, [(22, 0, -1.4), (23, 0, -18), (20, 0, -40)], 1.1, 3146); walkway(n, [(21, 0, 1.4), (23, 0, 20), (18, 0, 40)], 1.1, 3147); walkway(n, [(-24, 0, 1.4), (-27, 0, 16), (-28, 0, 32)], 1.1, 3148)
    g = rng(3149)
    for x, z in ((-8.4, 6.4), (8.4, 6.4), (8.4, -5.9), (-8.4, -5.9)): post(n, x, 0, z, g)
    ring(n, "timber", (3.4, 0, 2.6), [(.55, 0), (.62, .5), (.60, .9), (.52, .9), (.50, .1), (0, .1)], 14, .7); solid(n, (3.4, .45, 2.6), (1.1, .9, 1.1)); bundlestack(n, (-7.4, 0, -4.6), 3150); bundlestack(n, (-6.2, 0, -5.4), 3151)
    for i in range(5): eelbasket(n, (6.2 + .36 * (i % 3), .18 + .3 * (i // 3), -5.2 + .2 * (i // 3)), 1.5 + g.normal(0, .1))
    for i in range(3): barrel(n, (5.2 + i * .8, 0, 5.9), .33, .9, None, i)


def post(n, x, y, z, g, h=2.9):
    """등불을 단 구부정한 기둥"""
    lean = g.uniform(0, TAU); p = [V(x, y - 2.2, z), V(x + .05 * np.cos(lean), y + h * .5, z + .05 * np.sin(lean)), V(x + .22 * np.cos(lean), y + h * .86, z + .22 * np.sin(lean)), V(x + .72 * np.cos(lean), y + h, z + .72 * np.sin(lean))]
    for i, (a, b) in enumerate(zip(p, p[1:])): put(n, "driftwood", log(tuple(a), tuple(b + (b - a) * .03), (.085 - .015 * i, .07 - .015 * i), i + int(x), sides=8)[0], tone=.65)
    c = p[-1] - V(.10 * np.cos(lean), .42, .10 * np.sin(lean)); lantern(n, tuple(c), .15); solid(n, (x, y + 1, z), (.2, 2.4, .2)); return c


def fenlamp():
    """등불 길의 기둥. 불빛은 게임(fen_land.gd)이 켠다: pane 없이 쇠틀과 접시만. 등의 가운데는 (0, 2.28, .62)"""
    n = "fenlamp"; p = [V(0, -2.4, 0), V(.03, 1.45, .02), V(.02, 2.45, .18), V(0, 2.80, .66)]
    for i, (a, b) in enumerate(zip(p, p[1:])): put(n, "driftwood", log(tuple(a), tuple(b + (b - a) * .03), (.10 - .018 * i, .08 - .018 * i), i, sides=9)[0], tone=.65)
    for i in range(7): a = i * .9; rod(n, "rope", (np.cos(a) * .1, 1.0 + i * .02, np.sin(a) * .1), (np.cos(a + .9) * .1, 1.02 + i * .02, np.sin(a + .9) * .1), .018, 5, .7)
    x, y, z = 0, 2.28, .62; rod(n, "iron", (x, y + .28, z), (x, 2.78, z), .010, 5, .7); ring(n, "iron", (x, y - .24, z), [(0, 0), (.15, 0), (.17, .03), (.15, .05), (0, .05)], 10, .7); ring(n, "iron", (x, y + .18, z), [(.19, 0), (.16, .03), (.05, .13), (.0, .14)], 10, .7)
    for k in range(6): a = k / 6 * TAU; rod(n, "iron", (np.cos(a) * .145, y - .2, z + np.sin(a) * .145), (np.cos(a) * .145, y + .2, z + np.sin(a) * .145), .008, 4, .7)
    solid(n, (0, 1, 0), (.22, 2.6, .22))


def reedboat():
    """갈대를 묶어 만든 배: 양 끝이 말려 올라간다. 앞은 -z, 원점은 물낯"""
    n = "reedboat"; g = rng(3161); L = 2.7; t = np.linspace(-1, 1, 17); up = lambda q: .02 + .95 * np.clip(np.abs(q) - .45, 0, 1) ** 2 * (1.9 if True else 1)
    for e, r, y in ((-.40, .24, .06), (.40, .24, .06), (-.15, .22, -.06), (.15, .22, -.06)): sheaf(n, [V(e * np.sqrt(max(1 - abs(q) ** 2.4, .0)) * 1.0, y + up(q), q * L) for q in t], None, r * .86, 3162 + int(e * 50), 11, .85, 11)
    for s in (-1, 1):
        c = [V(0, up(s) + .05 + .62 * np.sin(a) , s * (L + .16 + .38 * (1 - np.cos(a)) - .55 * max(0, a - 1.5))) for a in np.linspace(0, 2.4, 8)]; sheaf(n, c, None, (.20, .07), 77, 6, .9, 9)
    for e in (-1, 1): sheaf(n, [V(e * .56 * np.sqrt(max(1 - abs(q) ** 2.2, 0)), .27 + up(q), q * L * .94) for q in t[1:-1]], None, .085, 88 + e, 9, .95, 8)
    both(n, "reed", np.stack([np.stack([np.array([-.36, 0, .36]) * np.sqrt(max(1 - abs(q) ** 2.4, .05)), np.full(3, .17 + up(q)), np.full(3, q * L)], -1) for q in np.linspace(-.8, .8, 9)]), 1, .6, .5)
    put(n, "driftwood", log((.28, .34, -1.9), (.36, .42, 2.4), .024, 4, sides=7)[0], tone=.9); eelbasket(n, (-.1, .32, .9), 1.5); solid(n, (0, .1, 0), (1.1, .5, 4.6))


def fenpump():
    """물 푸는 풍차: 여덟모 갈대 몸통에 날개 넷, 옆구리에 물을 퍼 올리는 큰 바퀴. 날개는 pumpsails, 바퀴는 pumpwheel(굴대의 자리는 fen_land.gd)"""
    n = "fenpump"; g = rng(3171); R0, R1, h = 2.75, 1.45, 6.6; A = lambda k: (k + .5) / 8 * TAU
    for k in range(8):          # 벽돌 밑동과 갈대 몸통
        a, b = A(k), A(k + 1); m = (a + b) / 2; o = V(np.sin(m), .18, np.cos(m)); P = lambda f, r, q: V(np.sin(a) * (1 - q) + np.sin(b) * q, 0, np.cos(a) * (1 - q) + np.cos(b) * q) * r + UP * f
        skin(n, "wall", np.stack([np.stack([P(y, R0 + .12, q) for q in np.linspace(0, 1, 5)]) for y in (-.8, 0, .9)]), 1.3, out=o, tone=.8)
        rows = 11
        for i in range(rows):
            y0, y1 = .85 + i * (h - .85) / rows, .85 + (i + 1.25) * (h - .85) / rows; r0, r1 = (np.interp(y, [.85, h], [R0 + .18, R1 + .12]) for y in (y0, y1)); skin(n, "reed", np.stack([np.stack([P(y, r, q) for q in np.linspace(0, 1, 5)]) for y, r in ((y0, r0 - .07), (y0, r0 + .05), (y1, r1))]), 1.1, out=o, tone=g.uniform(.72, .95), ao=np.array([[.4] * 5, [.75] * 5, [1.] * 5]))
        put(n, "timber", beam(tuple(P(.8, R0 + .22, 0)), tuple(P(h, R1 + .16, 0)), .12, .10, k), tone=.55)
    solid(n, (0, 2, 0), (4.7, 5.6, 4.7)); solid(n, (0, 5.5, 0), (3.0, 3, 3.0))
    th = np.linspace(0, TAU, 21); f = np.linspace(0, 1, 7)          # 배를 엎은 듯한 머리
    P = np.stack(np.broadcast_arrays(1.72 * np.cos(th)[None] * np.cos(f * 1.5)[:, None] ** .8, h - .15 + 1.9 * np.sin(f * 1.5)[:, None], 2.05 * np.sin(th)[None] * np.cos(f * 1.35)[:, None] ** .6), -1); o = P - V(0, h - .4, 0); skin(n, "reed", P, 1.1, out=o / np.linalg.norm(o, axis=-1)[..., None], tone=.8)
    put(n, "timber", log((0, h + .55, .6), (0, h + .70, 2.72), .15, 3, sides=10)[0], tone=.5)
    for e in (-1, 1): put(n, "timber", beam((e * .55, 0, R0 - .02), (e * .55, 2.0, R0 - .18), .14, .14, 3), tone=.5)
    put(n, "plank", beam((0, 0, R0 + .02), (0, 1.95, R0 - .16), .98, .07, 3, up=V(0, 0, 1)), tone=.8); put(n, "timber", beam((-.7, 2.04, R0 - .12), (.7, 2.04, R0 - .12), .16, .16, 3), tone=.5)
    for e in (-.75, .75):          # 바퀴가 도는 물길의 벽
        put(n, "plank", beam((-3.05 + e, .1, -4.2), (-3.05 + e, .1, 4.2), .10, 1.5, 3), tone=.5)
    put(n, "timber", log((-1.9, 1.35, 0), (-4.1, 1.35, 0), .13, 3, sides=9)[0], tone=.5); [put(n, "timber", beam((-4.05, -1, e * .5), (-4.05, 1.4, e * .12), .16, .16, 3), tone=.5) for e in (-1, 1)]; solid(n, (-3.05, .2, 0), (1.7, 1.4, 8.4))


def pumpsails():
    """물 푸는 풍차의 날개. 원점은 굴대, 축은 z"""
    n = "pumpsails"; g = rng(3181); ring(n, "timber", (0, 0, 0), [(0, 0)], 3, .5) if False else None; put(n, "timber", log((0, 0, -.25), (0, 0, .28), .20, 2, sides=11)[0], tone=.5)
    for k in range(4):
        a = k * np.pi / 2; d, o = V(np.cos(a), np.sin(a), 0), V(-np.sin(a), np.cos(a), 0); put(n, "timber", beam(tuple(d * .1), tuple(d * 5.0), .13, .13, k), tone=.55)
        for i in range(13): r = 1.0 + i * .32; put(n, "timber", beam(tuple(d * r - o * .12), tuple(d * r + o * 1.0 + V(0, 0, .10)), .035, .035, i, wear=0), tone=.6)
        for w in (.55, 1.0): rod(n, "timber", tuple(d * 1.0 + o * w + V(0, 0, .1 * w)), tuple(d * 4.9 + o * w + V(0, 0, .1 * w)), .020, 5, .6)
        u, q = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 5), indexing="ij"); both(n, "canvas", np.stack([d * (1.0 + 3.84 * a_) + o * (.08 + .9 * b_) + V(0, 0, .06 + .1 * b_ + .10 * np.sin(np.pi * a_) * np.sin(np.pi * b_)) for a_, b_ in zip(u.ravel(), q.ravel())]).reshape(9, 5, 3), 1.2, .95, .8)


def pumpwheel():
    """물을 퍼 올리는 바퀴. 원점은 굴대, 축은 x"""
    n = "pumpwheel"; R = 1.95
    for e in (-.34, .34):
        for k in range(12): a, b = k / 12 * TAU, (k + 1) / 12 * TAU; put(n, "timber", beam((e, np.sin(a) * 1.35, np.cos(a) * 1.35), (e, np.sin(b) * 1.35, np.cos(b) * 1.35), .07, .14, k, wear=0), tone=.45)
    for k in range(12): a = k / 12 * TAU; d = V(0, np.sin(a), np.cos(a)); c = V(0, np.sin(a + .30), np.cos(a + .30)); put(n, "plank", beam(tuple(d * .95), tuple(c * R), .80, .045, k, up=V(1, 0, 0) if False else np.cross(d, V(1, 0, 0))), tone=.55)
    for k in range(6): a = k / 6 * TAU; put(n, "timber", beam((0, 0, 0), (0, np.sin(a) * 1.4, np.cos(a) * 1.4), .10, .10, k, wear=0), tone=.45)


def peatstack():
    """말리려고 성글게 쌓은 이탄"""
    n = "peatstack"; g = rng(3191)
    for j in range(7):
        r = .95 * (1 - j / 8.2); m = max(3, int(TAU * r / .34))
        for i in range(m): a = (i + .5 * (j % 2)) / m * TAU; put(n, "peat", turn(block((.34, .13, .15), int(g.integers(9999)), sub=2, edge=.02), -a + g.normal(0, .15) + (np.pi / 2 if j % 2 else 0), (np.cos(a) * r, .07 + j * .155, np.sin(a) * r)), tone=g.uniform(.65, 1.1))
    solid(n, (0, .5, 0), (1.5, 1.1, 1.5))


def peatwall():
    """길게 쌓아 지붕을 얹은 이탄 더미"""
    n = "peatwall"; g = rng(3195)
    for j in range(11):
        for i in range(17): z = -.42 + .84 * 0; [put(n, "peat", turn(block((.33, .14, .17), int(g.integers(9999)), sub=2, edge=.02), g.normal(0, .06) + (np.pi / 2 if (i + j) % 3 == 0 else 0), (-2.9 + i * .355 + .15 * (j % 2), .07 + j * .15, e * .34)), tone=g.uniform(.6, 1.1)) for e in (-1, 1)]
    thatch(n, 3.1, .55, 1.62, 2.2, g, over=.25, gable=.15, thick=.22, surface="reed"); solid(n, (0, .9, 0), (6.1, 1.9, 1.1)); put(n, "timber", log((3.6, -.1, .7), (3.2, 1.5, .1), .022, 3, sides=7)[0], tone=.9); put(n, "iron", beam((3.6, 0, .7), (3.66, -.28, .78), .15, .02, 3), tone=.8)


def sledge():
    """이탄을 나르는 썰매"""
    n = "sledge"; g = rng(3197)
    for e in (-.42, .42): line(n, "timber", [(e, .35, -1.3), (e, .10, -1.05), (e, .05, -.5), (e, .05, 1.2)], .05, 7, .6)
    for i in range(7): put(n, "plank", beam((-.52, .15, -.75 + i * .30), (.52, .15, -.75 + i * .30), .24, .04, i), tone=g.uniform(.6, .9))
    for j in range(3):
        for i in range(4):
            for k in range(3 - (j > 1)): put(n, "peat", turn(block((.34, .14, .17), int(g.integers(9999)), sub=2, edge=.02), g.normal(0, .15), (-.34 + k * .35, .25 + j * .145, -.5 + i * .42)), tone=g.uniform(.65, 1.1))
    line(n, "rope", [(-.42, .3, -1.25), (-.1, .08, -2.1), (.1, .05, -2.4), (.42, .3, -1.25)], .016, 5, .8); solid(n, (0, .3, .1), (1.1, .6, 2.2))


def herbhut():
    """물 위의 약초집: 기둥 위의 둥근 집, 처마에 말린 풀 다발, 둘레에 화분과 배를 대는 나루"""
    n = "herbhut"; g = rng(3201); platform(n, -4.6, 4.6, -4.2, 5.4, 3202, rail=("w", "n")); R = 2.75; m = 30
    for k in range(m):
        a = k / m * TAU + np.pi / 2; x, z = np.cos(a) * R, np.sin(a) * R
        if abs(x) < .58 and z > 0: continue
        if k % 7 == 3: put(n, "reed", log((x, 0, z), (x, .95, z), .30, k, sides=8, ends=False)[0], tone=.8); put(n, "reed", log((x, 1.75, z), (x, 2.5, z), .30, k, sides=8, ends=False)[0], tone=.8); continue
        put(n, "reed", log((x, 0, z), (x, 2.5, z), .30, k, sides=8, ends=False)[0], tone=g.uniform(.7, .92))
    for k in range(10): a = k / 10 * TAU + np.pi / 2 + .32; solid(n, (np.cos(a) * R, 1.3, np.sin(a) * R), (1.55 if k not in (0, 9) else .9, 2.6, .5), np.pi / 2 - a)
    for y in (.25, 1.35, 2.3): line(n, "rope", [(np.cos(a) * (R + .27), y, np.sin(a) * (R + .27)) for a in np.linspace(np.pi / 2 + .28, np.pi / 2 + TAU - .28, 25)], .03, 5, .6)
    th = np.linspace(0, TAU, 41); rows = 9          # 켜켜이 두른 갈대 지붕
    for i in range(rows):
        f0, f1 = i / rows, min(1, (i + 1.35) / rows); r0, r1 = (3.75 * (1 - f) ** .92 + .03 for f in (f0, f1)); y0, y1 = (2.15 + 3.5 * f ** 1.12 for f in (f0, f1)); b = .05 * fbm(th * 4, th * 0 + i * 3, 9, 3)
        P = np.stack([np.stack([np.cos(th) * (r + b), np.full(41, y), np.sin(th) * (r + b)], -1) for r, y in ((r0 - .3, y0 - .05), (r0, y0 - .16), (r0 + .03, y0 + .04), (r1, y1 + .05))]); o = np.stack([np.cos(th), np.full(41, .7), np.sin(th)], -1)[None].repeat(4, 0); o[0] = [0, -1, 0]; skin(n, "reed", P, 1.1, out=o, tone=g.uniform(.75, .95), ao=np.array([.3, .6, .9, 1.])[:, None].repeat(41, 1))
    sheaf(n, (0, 5.3, 0), (.05, 6.4, 0), (.24, .08), 5, 3); skin(n, "dark", np.array([[(-.6, 0, R - .2), (-.6, 2.2, R - .2)], [(.6, 0, R - .2), (.6, 2.2, R - .2)]]), out=V(0, 0, 1), tone=.05)
    for k in range(16):          # 처마에 매단 풀 다발
        a = np.pi / 2 + (k - 7.5) * .17; x, z = np.cos(a) * 3.45, np.sin(a) * 3.45; rod(n, "rope", (x, 2.15, z), (x, 1.98, z), .006, 3, .7); c = ["leafy", "bloom", "gold_f", "hay", "flower"][k % 5]
        for j in range(8): e = V(x, 2.0, z) + V(*g.normal(0, .07, 3)) - UP * g.uniform(.30, .48); put(n, c if j % 2 else "leafy", H_tri((x, 2.0, z), e, .03), tone=g.uniform(.7, 1.1))
    for i in range(9):          # 화분과 물그릇
        x, z = [(-4.1, 4.9), (-3.4, 5.0), (-2.7, 4.9), (4.1, 1.2), (4.15, .4), (4.1, -.5), (4.1, 2.1), (-4.1, -3.7), (-3.3, -3.75)][i]; ring(n, "clay", (x, 0, z), [(.15, 0), (.22, .26), (.24, .30), (.20, .30), (.18, .24), (0, .24)], 12, g.uniform(.7, 1))
        for j in range(16): a = g.uniform(0, TAU); q = V(x, .24, z); put(n, "leafy" if j % 4 else ["bloom", "gold_f", "petal"][i % 3], H_tri(q, q + V(np.cos(a) * .22, g.uniform(.2, .55), np.sin(a) * .22), .04), tone=g.uniform(.7, 1.2))
    lantern(n, (1.15, 1.9, 3.1)); jars(n, (1.6, 0, 3.4), g, 3); walkway(n, [(3.4, 0, 5.4), (3.6, -.1, 10.5)], .8, 3203)


def sections():
    """샛길의 널다리를 40m쯤씩 잘라 낸다: [(조각 이름, 가운데 x, z, 높이), 점들]"""
    out = []
    for k in range(12):
        t = D[f"trail_{k}"]; on = t[:, 3] > .5; i = 0
        while i < len(t):
            if not on[i]: i += 1; continue
            j = i
            while j + 1 < len(t) and on[j + 1]: j += 1
            a, b = max(i - 1, 0), min(j + 1, len(t) - 1); m = max(1, round((b - a) * 2 / 36)); c = np.linspace(a, b, m + 1).round().astype(int)
            for u, v in zip(c, c[1:]): out.append(t[u:v + 1, :3]); pass
            i = j + 1
    return [(f"boards_{i:02d}", (round(float(p[len(p) // 2][0]), 1), round(float(p[len(p) // 2][1]), 1), round(float(p[len(p) // 2][2]), 2)), p) for i, p in enumerate(out)]


def boardwalks():
    for i, (n, c, p) in enumerate(sections()): walkway(n, [(q[0] - c[0], q[2] - c[2], q[1] - c[1]) for q in p], .85, 3300 + i, rope=1 if i % 2 else -1, rail=.95, post=2.9)


VILLAGE = [reedhouse_a, reedhouse_b, reedhouse_c, reedhall, fenplaza, fenlamp, reedboat, fenpump, pumpsails, pumpwheel, peatstack, peatwall, sledge, herbhut, boardwalks]
