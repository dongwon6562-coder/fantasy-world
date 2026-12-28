"""산속의 얼음 동굴. 산에 파묻힌 굴이라 땅(art/mountain)은 어귀만 뚫리고, 안은 빈 공간의 모양(부호 거리)을 빚어 면으로 바꾼다.

gv python cave.py            /root/build/icecave/cave.npz -> game/icecave/models/cave.glb, game/icecave/plan.json
정점 색: R 가림, G 틈으로 든 낮빛이 닿는 정도(제곱근), B 얼음 너머로 비쳐 드는 빛, A 눈이 쌓인 정도
"""
import json
import os
import sys

import fast_simplification as fs
import numba as nb
import numpy as np
from skimage.measure import marching_cubes

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../forest"))
import glb                                          # noqa: E402

OUT = os.environ.get("OUT_DIR", "/root/build") + "/icecave"
GAME = os.path.join(HERE, "../../game/icecave")
LOW, HIGH, STEP = np.array([-297., 43.5, -125.]), np.array([-203., 85., -29.]), .19
LAKE = 47.0                      # 언 호수의 높이
# 굴: 방 이름, 지나는 점 [x, 바닥 y, z, 반지름, 높이]
TUNNELS = {
    "mouth": [(-210.6, 77.2, -117.8, 1.8, 3.3), (-212., 77.4, -118.2, 1.9, 3.3), (-216.5, 76.6, -118.6, 2.1, 3.4)],
    "blue": [(-216.5, 76.6, -118.6, 2.1, 3.4), (-222., 74.7, -117.3, 3.4, 5.4), (-228., 73.4, -113.6, 3.3, 5.8), (-232., 72.2, -109.4, 2.3, 4.0)],
    "wind": [(-232., 72.2, -109.4, 2.3, 4.0), (-234.5, 70.0, -103.6, 1.9, 3.1), (-231., 67.6, -98.4, 1.9, 3.2), (-232., 65.0, -92.6, 1.9, 3.0), (-237.6, 62.8, -90.2, 2.2, 3.4)],
    "spear": [(-237.6, 62.8, -90.2, 2.2, 3.4), (-243., 61.7, -91.0, 5.2, 7.2), (-248., 61.5, -92.8, 6.6, 9.0), (-252.4, 61.5, -90.0, 4.6, 6.4)],
    "cell": [(-247.6, 61.6, -98.4, 1.5, 2.6), (-246.4, 61.8, -102.6, 1.25, 2.3), (-244.8, 62.0, -107.0, 3.0, 3.7)],
    "drop": [(-252.4, 61.5, -90.0, 3.0, 5.0), (-257.6, 59.6, -85.4, 1.9, 3.2), (-262.6, 57.0, -80.6, 2.0, 3.3), (-261.8, 53.8, -74.4, 1.9, 3.2), (-264.6, 50.6, -68.4, 2.2, 3.6), (-267., 48.0, -63.4, 2.6, 4.4)],
    "lake": [(-267., 47.6, -63.4, 2.6, 4.4)],
    "nest": [(-283.6, 47.4, -39.6, 2.2, 3.4), (-288., 47.6, -36.4, 3.7, 4.2)],
}
HALL = np.array([-272., 47., -51.]), np.array([18.2, 15.5, 16.4])          # 호수의 방: 가운데, 반지름
# 천장의 갈라진 틈: 방, 두 끝, 폭, 밝기. 빛이 여기로 스민다
CRACKS = [("mouth", (-206.8, 79., -116.4), (-209.4, 79.5, -117.4), 1.6, 2.6), ("blue", (-219., 80., -118.5), (-229., 79., -112.6), .95, 2.3), ("wind", (-231.4, 70.8, -98.2), (-232.4, 69., -94.4), .45, 1.7),
          ("spear", (-242., 69.4, -89.4), (-251., 70.6, -94.6), .75, 3.0), ("cell", (-244., 65.6, -106.2), (-246., 65.6, -108.2), .40, 1.8), ("drop", (-262.6, 60.6, -80.), (-262., 58., -75.6), .45, 1.7),
          ("lake", (-262., 61.6, -58.), (-280., 62.2, -45.4), 1.25, 5.0), ("lake", (-271.5, 62.4, -51.2), (-267., 61.4, -40.), .75, 3.6), ("nest", (-287., 51.7, -37.6), (-289.6, 51.6, -35.2), .5, 2.2)]
PILLARS = [(-263.4, -46.6, 1.25), (-278.4, -57.4, 1.45), (-271.2, -42.6, 1.0), (-265.2, -55.8, .85), (-281.6, -48.4, 1.0)]          # 호수에서 천장까지 언 기둥
g = np.random.default_rng(1201)


@nb.njit(cache=True)
def hashed(i, j, k, s):
    n = (i * 374761393 + j * 668265263 + k * 2147483647 + s * 1274126177) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffffff) / 16777215.


@nb.njit(cache=True)
def value(x, y, z, s):
    i, j, k = int(np.floor(x)), int(np.floor(y)), int(np.floor(z))
    u, v, w = x - i, y - j, z - k
    u, v, w = u * u * (3 - 2 * u), v * v * (3 - 2 * v), w * w * (3 - 2 * w)
    t = 0.
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                t += (u if a else 1 - u) * (v if b else 1 - v) * (w if c else 1 - w) * hashed(i + a, j + b, k + c, s)
    return t * 2 - 1


@nb.njit(cache=True)
def cups(x, y, z, s):
    """녹은 물과 바람이 파 놓은 조개껍데기 같은 자국: 칸마다 우묵하고 사이가 날카롭게 솟는다"""
    i, j, k = int(np.floor(x)), int(np.floor(y)), int(np.floor(z))
    a = b = 9.
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            for dk in (-1, 0, 1):
                p, q, r = i + di, j + dj, k + dk
                dx, dy, dz = p + hashed(p, q, r, s) - x, q + hashed(p, q, r, s + 1) - y, r + hashed(p, q, r, s + 2) - z
                d = dx * dx + dy * dy + dz * dz
                if d < a:
                    a, b = d, a
                elif d < b:
                    b = d
    return np.sqrt(b) - np.sqrt(a)               # 0 모서리, 클수록 우묵한 가운데


@nb.njit(cache=True)
def smin(a, b, k):
    h = max(k - abs(a - b), 0.) / k
    return min(a, b) - h * h * k * .25


@nb.njit(cache=True)
def hollow(x, y, z, seg, hall, posts, cut):
    """빈 곳이면 음수"""
    d, base, near = 50., 0., 50.
    for s in range(len(seg)):
        ax, ay, az, ar, ah, bx, by, bz, br, bh = seg[s]
        t = ((x - ax) * (bx - ax) + (z - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2 + 1e-9)
        t = min(max(t, 0.), 1.)
        f, r, h = ay + t * (by - ay), ar + t * (br - ar), ah + t * (bh - ah)
        px, pz = ax + t * (bx - ax), az + t * (bz - az)
        flat = np.sqrt((x - px) ** 2 + (z - pz) ** 2)
        # 아래는 납작하고 위는 둥근 단면. 높은 방은 위로 갈수록 좁아진다
        up = y - f
        m = h * .36
        e = np.sqrt((flat / r) ** 2 + ((up - m) / ((h - m) if up > m else m * 1.9)) ** 2)
        w = (e - 1) * min(r, h * .55)
        d = smin(d, w, .9)
        if flat - r < near:
            near, base = flat - r, f
    hx, hy, hz = (x - hall[0]) / hall[3], (y - hall[1]) / hall[4], (z - hall[2]) / hall[5]
    e = (np.sqrt(hx * hx + hy * hy + hz * hz) - 1) * 13.
    if e < 2 and y < hall[1] + 6:
        k = min(max((2 - e) / 3.5, 0.), 1.)
        base = base * (1 - k) + hall[1] * k if near < 1.5 else hall[1]
    d = smin(d, e, 2.2)
    # 벽의 굴곡
    big = value(x * .20, y * .26, z * .20, 11) * .95 + value(x * .52, y * .6, z * .52, 12) * .38
    c = cups(x * .62, y * .80, z * .62, 21)
    up = min(max((y - base - .25) / 1.1, 0.), 1.)
    d += up * (big * .8 - (c - .32) * .62) + (1 - up) * .16 * big
    # 갈라진 틈
    for s in range(len(cut)):
        ax, ay, az, bx, by, bz, w = cut[s]
        t = ((x - ax) * (bx - ax) + (z - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2)
        t2 = min(max(t, 0.), 1.)
        px, pz = ax + t2 * (bx - ax), az + t2 * (bz - az)
        o = ((x - px) * (bz - az) - (z - pz) * (bx - ax)) / np.sqrt((bx - ax) ** 2 + (bz - az) ** 2)
        o += value(x * .5, 0., z * .5, 31) * .7 + value(x * 1.6, y * .5, z * 1.6, 32) * .20
        over = np.sqrt((x - px) ** 2 + (z - pz) ** 2) if t != t2 else 0.
        up = y - (ay + t2 * (by - ay))
        q = max(abs(o) + over - w * (1.15 - .16 * max(up + 2.5, 0.)), max(-up - 3.6, up - 4.4))
        d = smin(d, q * .8, .8)
    # 언 기둥
    if e < 3:
        for s in range(len(posts)):
            px, pz, r = posts[s]
            up = min(max((y - hall[1]) / 13., 0.), 1.)
            wide = r * (.66 + 1.9 * (up - .42) ** 2 + .9 * max(.12 - up, 0.) * 6)
            q = np.sqrt((x - px + .5 * value(y * .22, px, 1., 41)) ** 2 + (z - pz + .5 * value(y * .22, pz, 2., 42)) ** 2) - wide
            a = np.arctan2(z - pz, x - px)
            q += .10 * np.sin(a * 7 + px + 1.5 * value(y * .35, a, px, 43)) + .06 * np.sin(y * 3.1 + a)
            d = -smin(-d, q, .8)
    # 바닥: 굴은 다져진 눈, 호수는 거울처럼 판판하다
    rough = .10 * value(x * .55, 0., z * .55, 51) + .05 * value(x * 1.5, 0., z * 1.5, 52)
    if e < .5:
        rough *= min(max((e + 3.) / 3.5, 0.), 1.)
    return max(d, base + rough - y)


@nb.njit(cache=True, parallel=True)
def fill(low, n, step, seg, hall, posts, cut):
    out = np.empty((n[0], n[1], n[2]), np.float32)
    for i in nb.prange(n[0]):
        for j in range(n[1]):
            for k in range(n[2]):
                out[i, j, k] = hollow(low[0] + i * step, low[1] + j * step, low[2] + k * step, seg, hall, posts, cut)
    return out


@nb.njit(cache=True)
def sample(F, low, step, x, y, z):
    u, v, w = (x - low[0]) / step, (y - low[1]) / step, (z - low[2]) / step
    i, j, k = int(u), int(v), int(w)
    if u < 0 or v < 0 or w < 0 or i >= F.shape[0] - 1 or j >= F.shape[1] - 1 or k >= F.shape[2] - 1:
        return 9.
    u, v, w = u - i, v - j, w - k
    t = 0.
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                t += (u if a else 1 - u) * (v if b else 1 - v) * (w if c else 1 - w) * F[i + a, j + b, k + c]
    return t


@nb.njit(cache=True)
def glow(x, y, z, lit):
    """틈새의 얼음이 바깥빛으로 빛나는 정도"""
    t = 0.
    for s in range(len(lit)):
        ax, ay, az, bx, by, bz, w, p = lit[s]
        k = ((x - ax) * (bx - ax) + (z - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2)
        k = min(max(k, -.05), 1.05)
        o = np.sqrt((x - ax - k * (bx - ax)) ** 2 + (z - az - k * (bz - az)) ** 2)
        up = y - (ay + min(max(k, 0.), 1.) * (by - ay))
        t += p * np.exp(-max(o - w * .5, 0.) / (.55 + w * .55)) * min(max((up + 1.6) / 4.2, 0.), 1.) ** 1.4
    return t


@nb.njit(cache=True, parallel=True)
def gather(V, N, F, low, step, lit, rays, first, bounce):
    """정점마다 반구로 빛을 거슬러 본다. first가 비었으면 틈의 빛만, 아니면 한 번 되비친 빛까지"""
    n = len(V)
    out, ao = np.zeros(n), np.zeros(n)
    for i in nb.prange(n):
        s = i * 7919 + 13
        ox, oy, oz = V[i] + N[i] * .16
        got = seen = 0.
        for r in range(rays):
            u, v = (r + .5) / rays, ((r * .6180339887) + hashed(i, 3, 5, 7)) % 1.
            c = np.sqrt(1 - u)
            q = np.sqrt(u)
            a = 2 * np.pi * v
            tx, ty, tz = (0., 0., 1.) if abs(N[i, 1]) > .8 else (0., 1., 0.)
            sx, sy, sz = ty * N[i, 2] - tz * N[i, 1], tz * N[i, 0] - tx * N[i, 2], tx * N[i, 1] - ty * N[i, 0]
            m = 1 / np.sqrt(sx * sx + sy * sy + sz * sz)
            sx, sy, sz = sx * m, sy * m, sz * m
            bx, by, bz = N[i, 1] * sz - N[i, 2] * sy, N[i, 2] * sx - N[i, 0] * sz, N[i, 0] * sy - N[i, 1] * sx
            ca, sa = np.cos(a) * q, np.sin(a) * q
            dx, dy, dz = N[i, 0] * c + ca * sx + sa * bx, N[i, 1] * c + ca * sy + sa * by, N[i, 2] * c + ca * sz + sa * bz
            t = .1
            for _ in range(70):
                d = sample(F, low, step, ox + dx * t, oy + dy * t, oz + dz * t)
                if d > -.05 or t > 45:
                    break
                t += max(-d * .75, .12)
            seen += min(t / 1.6, 1.)
            hx, hy, hz = ox + dx * t, oy + dy * t, oz + dz * t
            got += glow(hx, hy, hz, lit)
            if len(bounce):
                a0, b0, c0 = int((hx - low[0]) / .8), int((hy - low[1]) / .8), int((hz - low[2]) / .8)
                if 0 <= a0 < bounce.shape[0] and 0 <= b0 < bounce.shape[1] and 0 <= c0 < bounce.shape[2]:
                    got += bounce[a0, b0, c0] * .72
        out[i], ao[i] = got / rays, seen / rays
    return out, ao


def spread(V, light):
    """정점의 빛을 성긴 칸에 담는다(되비침에 쓴다)"""
    size = np.ceil((HIGH - LOW) / .8).astype(int) + 1
    at = tuple(((V - LOW) / .8).astype(int).T)
    s, c = np.zeros(size), np.zeros(size)
    np.add.at(s, at, light); np.add.at(c, at, 1)
    from scipy.ndimage import uniform_filter
    s, c = uniform_filter(s, 3), uniform_filter(c, 3)
    return s / np.maximum(c, 1e-6) * (c > 0)


def arrays():
    seg = np.array([[*a, *b] for line in TUNNELS.values() for a, b in zip(line, line[1:] or line)])
    return seg, np.r_[HALL[0], HALL[1]], np.array(PILLARS), np.array([[*a, *b, w] for _, a, b, w, _ in CRACKS]), np.array([[*a, *b, w, p] for _, a, b, w, p in CRACKS])


def rooms_of(P):
    """점마다 어느 방인가"""
    best, name = np.full(len(P), 1e9), np.zeros(len(P), int)
    for i, (key, line) in enumerate(TUNNELS.items()):
        for a, b in zip(line, line[1:] or line):
            a, b = np.array(a), np.array(b)
            e = b[[0, 2]] - a[[0, 2]]
            t = np.clip(((P[:, [0, 2]] - a[[0, 2]]) @ e) / (e @ e + 1e-9), 0, 1)
            q = a + t[:, None] * (b - a)
            d = np.hypot(P[:, 0] - q[:, 0], P[:, 2] - q[:, 2]) / q[:, 3] + np.abs(P[:, 1] - q[:, 1] - q[:, 4] * .4) / q[:, 4]
            hit = d < best
            best[hit], name[hit] = d[hit], i
    hall = np.linalg.norm((P - HALL[0]) / HALL[1], axis=1) * 1.0
    name[hall < 1.12] = list(TUNNELS).index("lake")
    for key, a, b, w, _ in CRACKS:
        a, b = np.array(a), np.array(b)
        t = np.clip(((P - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        q = a + t[:, None] * (b - a)
        name[(np.hypot(P[:, 0] - q[:, 0], P[:, 2] - q[:, 2]) < 2.6) & (np.abs(P[:, 1] - q[:, 1]) < 5.5)] = list(TUNNELS).index(key)
    return name


def settle(f, own):
    """섬처럼 떨어진 조각은 둘레의 방에 넘긴다"""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    e = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1)
    who = np.tile(np.arange(len(f)), 3)
    k = np.lexsort((e[:, 1], e[:, 0])); e, who = e[k], who[k]
    same = (e[1:] == e[:-1]).all(1)
    a, b = who[:-1][same], who[1:][same]
    for _ in range(4):
        q = own[a] == own[b]
        _, c = connected_components(coo_matrix((np.ones(q.sum()), (a[q], b[q])), shape=(len(f),) * 2))
        size = np.bincount(c)
        small = size[c] < 700
        for x, y in ((a, b), (b, a)):
            hit = small[x] & ~small[y]
            own[x[hit]] = own[y[hit]]
        for _ in range(60):
            hit = small[a] & (own[a] != own[b]) & small[b]
            if not hit.any():
                break
            own[a[hit]] = own[b[hit]]
    return own


def icicle(at, long, wide, seed, sides=8):
    """고드름 하나: 마디지며 가늘어지고 살짝 휜다. 아래로 자란다"""
    q = np.random.default_rng(seed)
    n = max(5, int(long * 7))
    t = np.linspace(0, 1, n)
    r = wide * (1 - t) ** .72 * (1 + .035 * np.sin(t * long * 13 + q.uniform(0, 6)) * (1 - t)) + .004
    r = r + wide * .5 * np.exp(-t * long * 14)
    lean = q.normal(0, .035, 2)
    a = np.linspace(0, 2 * np.pi, sides, endpoint=False) + q.uniform(0, 6)
    lump = 1 + q.normal(0, .10, sides)
    c = np.stack([lean[0] * t ** 2 * long, -t * long, lean[1] * t ** 2 * long], -1)
    V = c[:, None] + np.stack([np.cos(a) * lump, 0 * a, np.sin(a) * lump], -1)[None] * r[:, None, None]
    N = np.stack([np.cos(a), 0 * a + .0, np.sin(a)], -1)[None].repeat(n, 0) + [0, -.12, 0]
    i, j = np.meshgrid(np.arange(n - 1), np.arange(sides), indexing="ij")
    k = (j + 1) % sides
    T = np.stack([i * sides + j, i * sides + k, (i + 1) * sides + k, (i + 1) * sides + j], -1).reshape(-1, 4)
    T = np.concatenate([T[:, [0, 1, 2]], T[:, [0, 2, 3]]])
    return V.reshape(-1, 3) + at, T, N.reshape(-1, 3) / np.linalg.norm(N.reshape(-1, 3), axis=1, keepdims=True), np.repeat(t, sides)


def hang(F, V, N, room, light):
    """천장에 고드름을 단다"""
    names = list(TUNNELS)
    many = {"mouth": 26, "blue": 34, "wind": 14, "spear": 95, "cell": 10, "drop": 16, "lake": 80, "nest": 10}
    out, loose = {}, []
    ceiling = np.flatnonzero(N[:, 1] < -.72)
    for i, key in enumerate(names):
        pick = ceiling[room[ceiling] == i]
        if key == "mouth":
            pick = pick[(V[pick, 0] > -214) & (V[pick, 0] < -207.5)]
        sites = g.choice(pick, max(1, many[key] // 5))
        for s in sites:
            for _ in range(g.integers(3, 8)):
                at = V[s] + [g.normal(0, .45), 0, g.normal(0, .45)]
                y = at[1] - 1.0
                while y < at[1] + 1.4 and sample(F, LOW, STEP, at[0], y, at[2]) < 0:
                    y += .06
                if y >= at[1] + 1.35 or sample(F, LOW, STEP, at[0], y - .3, at[2]) > 0:
                    continue
                gap = 0.
                while gap < 14 and sample(F, LOW, STEP, at[0], y - .3 - gap, at[2]) < 0:
                    gap += .2
                big = {"spear": 1.6, "lake": 2.3, "blue": .9}.get(key, .6)
                long = min(big * g.lognormal(-.35, .55), max(gap - 2.15, .12), 3.6)
                part = icicle(np.array([at[0], y + .08, at[2]]), long, .035 + long * g.uniform(.045, .085), int(g.integers(1 << 30)))
                out.setdefault(key, []).append((part, light[s]))
    return out


LAND = OUT + "/../mountain/fine.npz"


def land_at(p):
    from scipy.ndimage import map_coordinates
    return map_coordinates(np.load(LAND)["H"], [(p[:, 2] + 270) * 2, (p[:, 0] + 440) * 2], order=1)


def portal(F):
    """어귀: 바위 비탈에 얼어붙은 물이 겹겹이 흘러내린 문. 굴이 지나는 자리는 비운다"""
    low, step = np.array([-222., 73.5, -127.5]), .14
    n = np.ceil((np.array([-202.9, 88., -108.]) - low) / step).astype(int)
    P = np.stack(np.meshgrid(*[low[i] + np.arange(n[i]) * step for i in range(3)], indexing="ij"), -1)
    q = P.reshape(-1, 3)
    H = land_at(q).reshape(n)
    # 물이 비탈의 골을 메우며 얼어붙은 앞면. 위로 갈수록 뒤로 눕고 아래로는 치맛자락처럼 퍼진다
    up = P[..., 1] - 76.5
    lean = -208.7 - .30 * up - .055 * np.maximum(up - 2, 0) ** 2 + 1.3 * np.exp(-np.maximum(up, 0) / 1.1) * np.clip(np.abs(P[..., 2] + 117.6) / 2.6 - .5, 0, 1)
    d = np.maximum((P[..., 0] - lean) * .9, np.abs(P[..., 2] + 118.2) - 8.2)
    # 문 앞으로 흘러내려 굳은 눈 비탈: 풀밭에서 문턱까지 걸어 오른다
    along = np.clip((P[..., 0] + 210.4) / 6.2, 0, 1)
    middle = -117.8 + 1.9 * along
    slope = 77.22 - 1.75 * along - .10 * np.clip(np.abs(P[..., 2] - middle) - 1.0, 0, 9) ** 2
    ramp = np.maximum((P[..., 1] - slope) * .9, np.maximum(-211.0 - P[..., 0], np.abs(P[..., 2] - middle) - 2.9 - .5 * along))
    ramp = np.maximum(ramp, P[..., 0] + 203.6)
    wave = np.array([[value(a * .4, b * .14, c * .4, 61), value(a * 1.4, b * .22, c * 1.4, 62), cups(a * .9, b * .26, c * .9, 63)] for a, b, c in q[(np.abs(d) < 1.6).ravel()]])
    k = np.zeros(n + 0).ravel(); k[(np.abs(d) < 1.6).ravel()] = wave[:, 0] * .85 + wave[:, 1] * .30 - (wave[:, 2] - .3) * .55
    d = d + k.reshape(n)
    inside = np.array([sample(F, LOW, STEP, *p) for p in q]).reshape(n)
    solid = np.minimum(np.maximum(d, -inside + .0), ramp + k.reshape(n) * .06)
    door = np.sqrt(((P[..., 2] + 117.8) / 1.75) ** 2 + ((P[..., 1] - 78.2) / 2.0) ** 2) - 1          # 앞면을 지나는 문
    solid = np.maximum(solid, -np.maximum(np.maximum(door * 1.5, -210.9 - P[..., 0]), slope - P[..., 1]))
    solid = np.maximum(solid, H - P[..., 1] - .5)        # 땅속으로 조금만 묻는다
    v, f, *_ = marching_cubes(solid, 0., spacing=(step,) * 3)
    v = v + low
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    w = connected_components(coo_matrix((np.ones(f.size), (f.ravel(), np.roll(f, 1, 1).ravel())), shape=(len(v), len(v))))[1]
    f = f[w[f[:, 0]] == np.bincount(w[f[:, 0]]).argmax()]
    used, f = np.unique(f, return_inverse=True)
    v, f = v[used], f.reshape(-1, 3)
    v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - 17000 / len(f))
    v = v.astype(float)
    grid = lambda p: __import__("scipy.ndimage").ndimage.map_coordinates(solid, ((p - low) / step).T, order=1, mode="nearest")
    N = np.stack([grid(v + e) - grid(v - e) for e in np.eye(3) * .14], -1)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    face = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    flip = (face * N[f].sum(1)).sum(1) < 0
    f[flip] = f[flip][:, ::-1]
    ao = np.clip(sum(np.clip(grid(v + N * h) / h, 0, 1) for h in (.3, .8, 1.6)) / 3, 0, 1)
    C = np.stack([.3 + .7 * ao, np.full(len(v), .5), np.zeros(len(v)), np.clip((N[:, 1] - .5) / .3, 0, 1)], -1)
    return v, f, N, C


def pierce(F):
    """땅에 어귀를 뚫는다: 굴의 빈 곳에 드는 세모를 뺀다"""
    path = os.path.join(HERE, "../../game/mountain/models/land.glb")
    j, data = glb.split(path)
    cut = 0
    for mesh in j["meshes"]:
        p = mesh["primitives"][0]
        a = j["accessors"][p["attributes"]["POSITION"]]
        if a["max"][0] < -224 or a["min"][0] > -204 or a["max"][2] < -126 or a["min"][2] > -106:
            continue
        V = glb.accessor(j, data, p["attributes"]["POSITION"]).astype(float)
        i = j["accessors"][p["indices"]]
        T = glb.accessor(j, data, p["indices"]).reshape(-1, 3).copy()
        M = V[T].mean(1)
        near = (M[:, 0] > -222) & (V[T].max(1)[:, 0] < -208.6) & (np.abs(M[:, 2] + 117) < 9)
        hole = np.zeros(len(T), bool)
        for t in np.flatnonzero(near):
            w = [sample(F, LOW, STEP, *q) for q in (*V[T[t]], M[t])]
            hole[t] = (w[3] < .30 or min(w) < -.35) and V[T[t]][:, 1].max() > np.interp(M[t][0], [-216.5, -212, -209.5], [76.6, 77.4, 77.0]) - .02
            door = min(((V[T[t]][:, 2] + 117.8) / 1.75) ** 2 + ((V[T[t]][:, 1] - 78.3) / 2.0) ** 2)
            hole[t] |= door < 1 and M[t][0] < -209.2 and V[T[t]][:, 1].max() > 77.3          # 문을 지나는 자리로 튀어나온 땅
        T[hole] = V[:, 1].argmin()             # 넓이가 없는 세모로 만들어 가장 낮은 땅에 붙인다 (제자리에 두면 그 점에 발이 걸린다)
        o = j["bufferViews"][i["bufferView"]].get("byteOffset", 0) + i.get("byteOffset", 0)
        data[o:o + T.nbytes] = T.tobytes()
        cut += hole.sum()
    glb.join(path, j, data)
    # 어귀에 난 풀과 바위를 치운다
    path = os.path.join(HERE, "../../game/mountain/plan.json")
    plan = json.load(open(path))
    for key in plan:
        a = np.array(plan[key]).reshape(-1, 7)
        off = np.abs(a[:, 2] + 117.2)
        gone = (a[:, 0] < -205.4) & (a[:, 0] > -219) & (off < np.where(a[:, 0] < -209, 7.5, 2.4)) & (a[:, 1] < 86)
        plan[key] = [round(q, 3) for q in a[~gone].ravel().tolist()]
        cut += gone.sum()
    json.dump(plan, open(path, "w"), separators=(",", ":"))
    print("pierced", cut)


def main():
    os.makedirs(OUT, exist_ok=True); os.makedirs(GAME + "/models", exist_ok=True)
    seg, hall, posts, cut, lit = arrays()
    n = np.ceil((HIGH - LOW) / STEP).astype(int)
    F = fill(LOW, n, STEP, seg, hall, posts, cut)
    F[[0, -1]] = F[:, [0, -1]] = F[:, :, [0, -1]] = 1.0
    v, f, nn, _ = marching_cubes(F, 0., spacing=(STEP,) * 3)
    v = v + LOW
    print("raw", len(v), len(f), flush=True)
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    w = connected_components(coo_matrix((np.ones(f.size), (f.ravel(), np.roll(f, 1, 1).ravel())), shape=(len(v), len(v))))[1]
    f = f[w[f[:, 0]] == np.bincount(w[f[:, 0]]).argmax()]
    f = f[(v[f][:, :, 0] < -209.3).all(1)]          # 어귀는 바깥으로 트여 있다
    target = int(os.environ.get("FACES", 170000))
    v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - target / len(f))
    used, f = np.unique(f, return_inverse=True)
    v, f = v[used].astype(float), f.reshape(-1, 3)
    # 법선은 모양의 기울기에서, 빈 곳 쪽으로
    h = .09
    G = np.stack([np.array([sample(F, LOW, STEP, *(p + e)) - sample(F, LOW, STEP, *(p - e)) for p in v]) for e in np.eye(3) * h], -1)
    N = -G / np.maximum(np.linalg.norm(G, axis=1, keepdims=True), 1e-9)
    face = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    flip = (face * N[f].sum(1)).sum(1) < 0
    f[flip] = f[flip][:, ::-1]
    keep = v[f].mean(1)
    f = f[land_at(keep) > keep[:, 1] - .05]             # 땅 위로 솟은 자리는 어귀의 바위가 대신한다
    used, f = np.unique(f, return_inverse=True)
    v, N, f = v[used], N[used], f.reshape(-1, 3)
    first, ao = gather(v, N, F, LOW, STEP, lit, 160, 0, np.zeros((0, 0, 0)))
    b = first
    for _ in range(3):
        more, _ = gather(v, N, F, LOW, STEP, lit, 96, 0, spread(v, b))
        b = more
    own = np.array([glow(*p, lit) for p in v])
    room = rooms_of(v)
    names = list(TUNNELS)
    print("light", np.percentile(b, [1, 25, 50, 75, 99]).round(4), {k: round(float(b[room == i].mean()), 4) for i, k in enumerate(names)}, flush=True)
    white = np.clip((N[:, 1] - .72) / .2, 0, 1) * (1 - np.clip(1 - (v[:, 1] - LAKE - .12) / .25, 0, 1) * (room == names.index("lake")))
    color = lambda l, a, o, s: np.stack([np.clip(a, 0, 1), np.clip(np.sqrt(l / 3), 0, 1), np.clip(o / 3.5, 0, 1), np.clip(s, 0, 1)], -1)
    C = color(b, ao, own, white)
    ice = hang(F, v, N, room, b)
    m, total = glb.Model(), {}
    owner = settle(f, rooms_of(v[f].mean(1)))
    for i, key in enumerate(names):
        mine = f[owner == i]
        u, t = np.unique(mine, return_inverse=True)
        m.add(f"{key}__ice", v[u], t.reshape(-1, 3), np.zeros((len(u), 2)), N[u], C[u])
        total[key] = len(mine)
        parts, o, V, T, M, K = ice.get(key, []), 0, [], [], [], []
        for (pv, pt, pn, along), l in parts:
            V.append(pv); T.append(pt + o); M.append(pn); K.append(np.stack([.75 + .25 * along, np.full(len(pv), np.sqrt(np.clip(l / 3, 0, 1))), along, np.zeros(len(pv))], -1)); o += len(pv)
        if V:
            m.add(f"{key}__icicle", np.concatenate(V), np.concatenate(T), np.zeros((o, 2)), np.concatenate(M), np.concatenate(K))
            total[key + "+"] = sum(map(len, T))
    pv, pf, pn, pc = portal(F)
    m.add("portal__ice", pv, pf, np.zeros((len(pv), 2)), pn, pc)
    m.save(GAME + "/models/cave.glb")
    pierce(F)
    # 부딪히는 면은 성기게
    sv, sf = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - 34000 / len(f))
    s = glb.Model(); s.add("solid", sv.astype(float), sf[:, ::1], np.zeros((len(sv), 2)), np.tile([0., 1, 0], (len(sv), 1))); qv, qf = fs.simplify(pv.astype(np.float32), pf.astype(np.int32), 1 - 5000 / len(pf)); s.add("door", qv.astype(float), qf, np.zeros((len(qv), 2)), np.tile([0., 1, 0], (len(qv), 1))); s.save(GAME + "/models/solid.glb")
    np.savez(OUT + "/cave.npz", v=v, f=f, n=N, room=room, light=b)
    json.dump(dict(tunnels=TUNNELS, hall=[HALL[0].tolist(), HALL[1].tolist()], pillars=PILLARS, cracks=[[k, *a, *b, w, p] for k, a, b, w, p in CRACKS]), open(GAME + "/plan.json", "w"), separators=(",", ":"))
    print(total, sum(total.values()))


if __name__ == "__main__":
    if sys.argv[1:] == ["pierce"]:               # 산의 땅을 다시 만든 뒤에는 어귀만 다시 뚫는다
        pierce(fill(LOW, np.ceil((HIGH - LOW) / STEP).astype(int), STEP, *arrays()[:4]))
    else:
        main()
