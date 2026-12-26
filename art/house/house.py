"""내 손으로 짓는 통나무집의 조각들.

bv python house.py        -> game/house/models/house.glb

마디 이름은 <조각>__<재질>. 좌표는 게임과 같다(y가 위). 집은 x로 6.4, z로 4.8이고 바닥의 윗면이 y 0이다.
wall, window, door, leaf는 기둥 사이 한 칸(폭 1.4)을 채우는 조각으로, 가운데가 원점이고 바깥이 +z다.
정점 색: R 가림, G 놓이는 차례(0~1), B 나무마다 다른 밝기.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../forest"))
import glb                              # noqa: E402

LONG, WIDE, POST, WALL = 3.2, 2.4, .2, 2.2     # 반길이, 반폭, 기둥 굵기, 벽 높이
GAP, LOG = 1.4, .2                             # 기둥 사이, 통나무 한 켜
PITCH, EAVE, GABLE = np.radians(43), .55, .42
BASE = .38                                     # 바닥 밑 주춧돌의 높이
S = {}                                         # (조각, 재질): [부품]


def put(piece, surface, part, order=0.0, tone=None, ao=None):
    v, t, uv, n, shade = part
    c = np.ones((len(v), 4))
    c[:, 0] = shade if ao is None else ao(v, n) * shade
    c[:, 1] = np.clip(order, 0, .999)
    c[:, 2] = tone if tone is not None else np.random.default_rng(len(S.get((piece, surface), [])) * 7 + len(v)).uniform(.72, 1.0)
    S.setdefault((piece, surface), []).append((v, t, uv, n, c))


def turn(part, angle, at=(0, 0, 0)):
    """y축으로 돌려 옮긴다"""
    v, t, uv, n, s = part
    c, k = np.cos(angle), np.sin(angle)
    R = np.array([[c, 0, k], [0, 1, 0], [-k, 0, c]])
    return v @ R.T + at, t, uv, n @ R.T, s


def fix(v, t, n):
    f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    return np.where(((f * n[t].sum(1)).sum(1) < 0)[:, None], t[:, ::-1], t)


def frame(a, b, up=(0, 1., 0)):
    a, b, up = (np.asarray(k, float) for k in (a, b, up))
    length = np.linalg.norm(b - a)
    along = (b - a) / length
    side = np.cross(up, along)
    if np.linalg.norm(side) < 1e-6:
        side = np.cross((0, 0, 1.), along)
    side /= np.linalg.norm(side)
    return a, along, side, np.cross(along, side), length


def beam(a, b, w, h, seed=0, up=(0, 1., 0), wear=.004, size=.9):
    """네모난 나무. 모서리를 깎고 조금 휘어 있다. 끝면까지 있다"""
    g = np.random.default_rng(seed)
    a, along, side, top, length = frame(a, b, up)
    e = min(w, h) * .10
    x, y = w / 2, h / 2
    ring = np.array([(-x + e, -y), (x - e, -y), (x, -y + e), (x, y - e), (x - e, y), (-x + e, y), (-x, y - e), (-x, -y + e), (-x + e, -y)])
    k = max(2, int(length / .7) + 1)
    s = np.linspace(0, length, k)
    sway = np.cumsum(g.normal(0, wear, (k, 2)), 0) * np.sin(np.linspace(0, np.pi, k))[:, None]
    off = g.random(2) * 4
    V, T, UV, N, C = [], [], [], [], []
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(ring, axis=0), axis=1))])
    for i in range(8):
        p, q = ring[i], ring[i + 1]
        n = np.array([q[1] - p[1], p[0] - q[0]])
        n /= np.linalg.norm(n)
        o = len(V)
        for j in range(k):
            for pt, d in ((p, run[i]), (q, run[i + 1])):
                V.append(a + along * s[j] + side * (pt[0] + sway[j, 0]) + top * (pt[1] + sway[j, 1]))
                UV.append([d / size + off[0], s[j] / size + off[1]])
                N.append(side * n[0] + top * n[1])
                C.append(1.0)
        for j in range(k - 1):
            m = o + j * 2
            T += [(m, m + 1, m + 3), (m, m + 3, m + 2)]
    for j, sign in ((0, -1), (k - 1, 1)):
        o = len(V)
        for pt in ring[:-1]:
            V.append(a + along * s[j] + side * (pt[0] + sway[j, 0]) + top * (pt[1] + sway[j, 1]))
            UV.append([pt[0] / .5 + off[1], pt[1] / .5 + off[0]])
            N.append(along * sign)
            C.append(.75)
        T += [(o, o + i, o + i + 1) for i in range(1, 7)]
    V, T, N = np.array(V), np.array(T), np.array(N)
    return V, fix(V, T, N), np.array(UV), N, np.array(C)


def log(a, b, r, seed=0, sides=12, step=.35, ends=True, size=.8):
    """껍질을 벗긴 통나무. 굵기가 조금씩 다르다. 돌려주는 것: 몸, 끝면"""
    g = np.random.default_rng(seed)
    a, along, side, top, length = frame(a, b)
    k = max(3, int(length / step) + 1)
    s, ang = np.linspace(0, length, k), np.linspace(0, 2 * np.pi, sides + 1)
    ph = g.uniform(0, 6.28, 6)
    ripple = 1 + .035 * np.sin(ang[None] * 2 + ph[0] + s[:, None] * 1.3) + .025 * np.sin(ang[None] * 3 + ph[1] - s[:, None] * 2.1)
    rr = r * ripple * (1 + .03 * np.sin(s * 1.7 + ph[2]))[:, None]
    bow = (.010 * np.sin(np.linspace(0, np.pi, k)) * np.sin(ph[3]))[:, None, None] * side + (.006 * np.sin(np.linspace(0, np.pi, k)) * np.sin(ph[4]))[:, None, None] * top
    out = np.cos(ang)[None, :, None] * side + np.sin(ang)[None, :, None] * top
    P = a + along * s[:, None, None] + out * rr[..., None] + bow
    N = np.broadcast_to(out, P.shape)
    turns = max(1, round(2 * np.pi * r / size * 2) / 2)
    UV = np.stack(np.broadcast_arrays(ang[None] / 6.2832 * turns + g.random(), s[:, None] / size + g.random() * 4), -1)
    idx = np.arange(k * (sides + 1)).reshape(k, -1)
    T = np.concatenate([np.stack([idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:]], -1).reshape(-1, 3), np.stack([idx[:-1, :-1], idx[1:, 1:], idx[1:, :-1]], -1).reshape(-1, 3)])
    v, n = P.reshape(-1, 3), N.reshape(-1, 3).copy()
    body = (v, fix(v, T, n), UV.reshape(-1, 2), n, np.ones(len(v)))
    if not ends:
        return body, None
    V, F, U, M = [], [], [], []
    for j, sign in ((0, -1), (k - 1, 1)):
        o = len(V)
        V += [P[j].mean(0)] + list(P[j][:-1])
        U += [[.5, .5]] + [[.5 + .47 * np.cos(q), .5 + .47 * np.sin(q)] for q in ang[:-1]]
        M += [along * sign] * (sides + 1)
        F += [(o, o + 1 + i, o + 1 + (i + 1) % sides) for i in range(sides)]
    V, F, M = np.array(V), np.array(F), np.array(M)
    return body, (V, fix(V, F, M), np.array(U), M, np.ones(len(V)))


def groove(v, n):
    """켜와 켜가 맞닿는 골은 어둡다"""
    return .30 + .70 * np.clip(np.abs(n[:, 2]) * 1.15, 0, 1)


def rows(piece, x0, x1, lo, hi, order=lambda i: i / 11, seed=0):
    for i in range(lo, hi):
        r = LOG * .515
        body, _ = log((x0, (i + .5) * LOG, 0), (x1, (i + .5) * LOG, 0), r, seed + i * 13, ends=False)
        put(piece, "log", body, order(i), ao=groove)


def slab(piece, surface, x0, x1, y0, y1, z0, z1, order=0.0, tone=.9, size=1.0):
    b = beam((x0, (y0 + y1) / 2, (z0 + z1) / 2), (x1, (y0 + y1) / 2, (z0 + z1) / 2), z1 - z0, y1 - y0, 5, wear=0, size=size)
    put(piece, surface, b, order, tone)


def planks(piece, x0, x1, y0, y1, z, thick, wide, order, seed, surface="plank"):
    """세로 널을 나란히"""
    g = np.random.default_rng(seed)
    n = max(1, round((x1 - x0) / wide))
    w = (x1 - x0) / n
    for i in range(n):
        x = x0 + (i + .5) * w
        put(piece, surface, beam((x, y0 + g.uniform(0, .008), z), (x, y1 - g.uniform(0, .008), z), w - .006, thick, seed * 31 + i, up=(0, 0, 1.), wear=.001), order, g.uniform(.72, 1))


def fill(piece, holes=None):
    """칸을 채운 통나무와, 그 사이를 메운 진흙"""
    if holes is None:
        rows(piece, -GAP / 2, GAP / 2, 0, 11)
        slab(piece, "clay", -GAP / 2, GAP / 2, 0, WALL, -.045, .045, .5)
        return
    x, lo, hi = holes
    if lo:
        rows(piece, -GAP / 2, GAP / 2, 0, lo)
        slab(piece, "clay", -GAP / 2, GAP / 2, 0, lo * LOG, -.045, .045, .5)
    for a, b, k in ((-GAP / 2, -x, 0), (x, GAP / 2, 400)):
        rows(piece, a, b, lo, hi, seed=k)
        slab(piece, "clay", a, b, lo * LOG, hi * LOG, -.045, .045, .5)
    rows(piece, -GAP / 2, GAP / 2, hi, 11)
    slab(piece, "clay", -GAP / 2, GAP / 2, hi * LOG, WALL, -.045, .045, .5)


def casing(piece, x, y0, y1, order, sill):
    d, t = .29, .055
    for s in (-1, 1):
        put(piece, "timber", beam((s * (x - t / 2), y0, 0), (s * (x - t / 2), y1, 0), t, d, 7 + s, up=(0, 0, 1.)), order)
    put(piece, "timber", beam((-x - .05, y1 - t / 2, 0), (x + .05, y1 - t / 2, 0), d + .02, t, 3), order)
    if sill:
        put(piece, "timber", beam((-x - .07, y0 + t / 2, .02), (x + .07, y0 + t / 2, .02), d + .09, t, 4), order)


def windows():
    x, lo, hi = .47, 5, 9
    fill("window", (x, lo, hi))
    casing("window", x, lo * LOG, hi * LOG, .85, True)
    y0, y1 = lo * LOG + .05, hi * LOG - .05
    put("window", "timber", beam((0, y0, 0), (0, y1, 0), .035, .035, 9, up=(0, 0, 1.)), .88)
    put("window", "timber", beam((-x + .05, (y0 + y1) / 2 + .04, 0), (x - .05, (y0 + y1) / 2 + .04, 0), .03, .03, 10), .88)
    for s in (-1, 1):                    # 열어젖힌 덧창
        a, b = sorted((s * (x + .01), s * (x + .44)))
        planks("window", a, b, lo * LOG + .02, hi * LOG - .02, .142, .026, .15, .93, 20 + s)
        for y in (lo * LOG + .14, hi * LOG - .14):
            put("window", "plank", beam((a + .02, y, .165), (b - .02, y, .165), .022, .07, 30 + s), .95, .7)
        for y in (lo * LOG + .14, hi * LOG - .14):
            put("window", "iron", beam((s * (x - .03), y, .183), (s * (x + .20), y, .183), .008, .028, 33), .97, .8)


def doors():
    x, top = .49, 10
    fill("door", (x, 0, top))
    casing("door", x, 0, top * LOG, .85, False)
    put("door", "timber", beam((-x, .012, 0), (x, .012, 0), .30, .05, 41), .85)
    put("door", "rock", stone((.62, .16, .34), 50, flat=.6), .95)
    v, t, uv, n, c = S[("door", "rock")][-1]
    S[("door", "rock")][-1] = (v + [0, -.235, .52], t, uv, n, c)
    # 문짝: 경첩이 원점, +x로 뻗는다
    w, h = .86, 1.90
    planks("leaf", 0, w, .03, h, 0, .042, .17, 0, 60)
    for y in (.28, 1.00, 1.66):
        put("leaf", "timber", beam((.04, y, -.036), (w - .04, y, -.036), .032, .12, 61), 0, .8)
    for y in (.28, 1.66):
        put("leaf", "iron", beam((-.01, y, .026), (w * .72, y, .026), .010, .042, 63), 0, .8)
        for k in range(4):
            put("leaf", "iron", beam((.08 + k * .16, y, .028), (.08 + k * .16, y, .040), .018, .018, 64), 0, .6)
    for z in (.05, -.075):
        put("leaf", "iron", beam((w - .09, .92, z), (w - .09, 1.10, z), .016, .016, 65, up=(0, 0, 1.)), 0, .7)
        for y in (.93, 1.09):
            put("leaf", "iron", beam((w - .09, y, z), (w - .09, y, 0), .014, .014, 66), 0, .7)


def stone(size, seed, flat=0.0, sub=2):
    """울퉁불퉁한 돌"""
    g = np.random.default_rng(seed)
    q = (1 + 5 ** .5) / 2
    v = np.array([(-1, q, 0), (1, q, 0), (-1, -q, 0), (1, -q, 0), (0, -1, q), (0, 1, q), (0, -1, -q), (0, 1, -q), (q, 0, -1), (q, 0, 1), (-q, 0, -1), (-q, 0, 1)], float)
    t = np.array([(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)])
    v /= np.linalg.norm(v[0])
    for _ in range(sub - 1):
        seen, v, new = {}, list(v), []
        for a, b, c in t:
            m = []
            for i, j in ((a, b), (b, c), (c, a)):
                k = (min(i, j), max(i, j))
                if k not in seen:
                    seen[k] = len(v)
                    p = v[i] + v[j]
                    v.append(p / np.linalg.norm(p))
                m.append(seen[k])
            new += [(a, m[0], m[2]), (b, m[1], m[0]), (c, m[2], m[1]), tuple(m)]
        v, t = np.array(v), np.array(new)
    cuts = g.normal(0, 1, (7, 3))                    # 면으로 깎아 낸다
    cuts /= np.linalg.norm(cuts, axis=1)[:, None]
    for c, d in zip(cuts, g.uniform(.62, .9, 7)):
        over = np.maximum(v @ c - d, 0)
        v = v - over[:, None] * c * .85
    box = np.maximum(np.abs(v).max(1), 1e-6)
    v = v * (1 + .30 * (np.linalg.norm(v, axis=1) / box - 1))[:, None]
    v *= np.array(size) / 2 / np.abs(v).max(0) * g.uniform(.92, 1.04, 3)
    if flat:
        v[:, 1] = np.where(v[:, 1] > 0, np.minimum(v[:, 1], size[1] / 2 * flat), v[:, 1])
    f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    n = np.zeros_like(v)
    for i in range(3):
        np.add.at(n, t[:, i], f)
    n /= np.linalg.norm(n, axis=1)[:, None]
    side = np.abs(n).argmax(1)
    uv = np.stack([np.where(side == 0, v[:, 2], v[:, 0]), np.where(side == 1, v[:, 2], v[:, 1])], -1) / .8 + g.random(2) * 5
    return v, fix(v, t, n), uv, n, np.clip(.55 + .5 * n[:, 1] + .25, .45, 1)


def ground():
    """주춧돌 두 켜와 마루"""
    g = np.random.default_rng(8)
    edge = [((-LONG, WIDE), (LONG, WIDE)), ((LONG, WIDE), (LONG, -WIDE)), ((LONG, -WIDE), (-LONG, -WIDE)), ((-LONG, -WIDE), (-LONG, WIDE))]
    spots = []
    for row in (0, 1):
        for a, b in edge:
            a, b = np.array(a), np.array(b)
            length = np.linalg.norm(b - a)
            d, way = -.16 + .12 * row, (b - a) / length
            while d < length + .1:
                w = g.uniform(.26, .46)
                spots.append((row, *(a + way * (d + w / 2)), w, np.arctan2(-way[1], way[0])))
                d += w * .93
    for i, (row, x, z, w, yaw) in enumerate(spots):
        h = .27 if row == 0 else .24
        y = -BASE - .08 + h / 2 if row == 0 else -.045 - h / 2
        v, t, uv, n, s = turn(stone((w, h, g.uniform(.30, .38)), 100 + i), yaw, (x, y, z))
        put("base", "rock", (v, t, uv, n, s), i / len(spots), g.uniform(.72, 1.0))
    n = 21
    w = WIDE * 2 / n
    slab("floor", "plank", -LONG, LONG, -.06, -.042, -WIDE, WIDE, .5, .25)      # 널 사이로 땅이 비치지 않게
    for i in range(n):
        z = -WIDE + (i + .5) * w
        cut = g.uniform(-1.4, 1.4)
        for a, b in ((-LONG, cut - .003), (cut + .003, LONG)):
            put("floor", "plank", beam((a, -.02, z), (b, -.02, z), w - .004, .04, 300 + i, wear=.0012), i / n * .97, g.uniform(.70, 1.0))


def skeleton():
    """기둥과 도리, 들보"""
    spots = [(x, z) for z in (WIDE, -WIDE) for x in np.linspace(-LONG, LONG, 5)] + [(x, z) for x in (-LONG, LONG) for z in (-.8, .8)]
    for i, (x, z) in enumerate(spots):
        put("frame", "timber", beam((x, -.06, z), (x, WALL + .02, z), POST + .02, POST + .02, 500 + i, up=(0, 0, 1.)), i / len(spots) * .7)
    y = WALL + .10
    for z in (-WIDE, WIDE):
        put("frame", "timber", beam((-LONG - GABLE + .04, y, z), (LONG + GABLE - .04, y, z), .22, .20, 520), .75)
    for x in (-LONG, LONG):
        put("frame", "timber", beam((x, y, -WIDE - .22), (x, y, WIDE + .22), .22, .20, 521), .85)
    for i, x in enumerate((-1.6, 0, 1.6)):
        put("frame", "timber", beam((x, y + .02, -WIDE - .2), (x, y + .02, WIDE + .2), .16, .18, 530 + i), .92)


def roof():
    g = np.random.default_rng(3)
    y0, tan = WALL + .20, np.tan(PITCH)
    peak = y0 + WIDE * tan
    slope = lambda d: (d * np.cos(PITCH), peak - d * np.sin(PITCH))        # 마루에서 비탈을 따라 잰 자리
    total = (WIDE + EAVE) / np.cos(PITCH)
    end = LONG + GABLE
    put("roof", "timber", beam((-end, peak - .12, 0), (end, peak - .12, 0), .14, .18, 600), .0)
    for i, x in enumerate(np.linspace(-LONG, LONG, 9)):
        for s in (-1, 1):
            a, b = slope(.02), slope(total)
            put("roof", "timber", beam((x, a[1] - .06, s * a[0]), (x, b[1] - .06, s * b[0]), .09, .12, 610 + i * 2), .04 + i * .025)
    for s in (-1, 1):
        for i in range(17):
            d = (i + .5) * total / 17
            z, y = slope(d)
            up = (0, np.cos(PITCH), s * np.sin(PITCH))
            put("roof", "plank", beam((-end, y + .015, s * z), (end, y + .015, s * z), total / 17 + .012, .022, 640 + i, up=up, wear=.001), .30 + .2 * (1 - i / 17), g.uniform(.66, .95))
        # 너와: 아래에서 위로 겹쳐 덮는다
        n = 15
        for i in range(n):
            d1 = total + .06 - i * (total + .02) / n
            x = -end - .03
            while x < end:
                w = min(g.uniform(.13, .24), end + .05 - x)
                if w < .05:
                    break
                d0, low = d1 - .36, d1 + g.normal(0, .010)
                a, b = slope(max(d0, 0)), slope(low)
                lift = .034 + g.uniform(0, .006)
                up = np.array((0, np.cos(PITCH), s * np.sin(PITCH)))
                p = np.array((x + w / 2, a[1], s * a[0])) + up * (lift - .004)
                q = np.array((x + w / 2, b[1], s * b[0])) + up * (lift + .022)
                put("roof", "shingle", shingle(p, q, w - .008, .017, up, g), .55 + .43 * i / n + g.uniform(0, .02), g.uniform(.55, 1.0))
                x += w
    for s in (-1, 1):                                     # 용마루를 덮는 널
        up = (0, np.cos(PITCH), s * np.sin(PITCH))
        z, y = slope(.09)
        put("roof", "shingle", beam((-end - .04, y + .075, s * z), (end + .04, y + .075, s * z), .20, .024, 690 + s, up=up), .995, .8)
    for s in (-1, 1):                                     # 박공벽
        n = 24
        w = WIDE * 2 / n
        for i in range(n):
            z = -WIDE + (i + .5) * w
            top = y0 + (WIDE - abs(z)) * tan - .02
            put("roof", "plank", beam((s * LONG, y0 - .02, z), (s * LONG, top, z), w + .010, .03, 700 + i, up=(1., 0, 0), wear=.001), .5 + .05 * i / n, g.uniform(.68, .95))


def shingle(a, b, w, thick, up, g):
    """너와 한 장: 윗면, 앞 마구리, 옆면"""
    x = np.array([1., 0, 0])
    P = [a - x * w / 2, a + x * w / 2, b + x * w / 2 + (b - a) * g.normal(0, .02), b - x * w / 2 + (b - a) * g.normal(0, .02)]
    down = np.asarray(up) * -thick
    out = (b - a) / np.linalg.norm(b - a)
    quads = [(P[0], P[1], P[2], P[3], up), (P[3], P[2], P[2] + down, P[3] + down, out), (P[1], P[2], P[2] + down, P[1] + down, x), (P[0], P[3], P[3] + down, P[0] + down, -x)]
    V, T, UV, N, C = [], [], [], [], []
    off, length = g.random(2) * 5, np.linalg.norm(b - a)
    for i, (p, q, r, s, n) in enumerate(quads):
        o = len(V)
        V += [p, q, r, s]
        UV += ([(0, 0), (w, 0), (w, length), (0, length)] if i == 0 else [(0, 0), (w, 0), (w, thick), (0, thick)])
        N += [n] * 4
        C += [.45, .45, 1.0, 1.0] if i == 0 else [.7] * 4
        T += [(o, o + 1, o + 2), (o, o + 2, o + 3)]
    V, T, N = np.array(V, float), np.array(T), np.array(N, float)
    return V, fix(V, T, N), np.array(UV) / .9 + off, N, np.array(C)


def pillowy(w, l, h, seed, nx=16, nz=26, power=.30, lump=.012, size=.6):
    """속을 채운 요나 베개. 바닥은 납작하다"""
    g = np.random.default_rng(seed)
    x, z = np.meshgrid(np.linspace(-1, 1, nx), np.linspace(-1, 1, nz), indexing="ij")
    ph = g.uniform(0, 6.28, 8)
    bump = lump * (np.sin(x * 5 + ph[0]) * np.sin(z * 9 + ph[1]) + .6 * np.sin(x * 11 + ph[2] + z * 4) + .5 * np.sin(z * 17 + ph[3]))
    dome = (np.clip(1 - x ** 4, 0, 1) * np.clip(1 - z ** 6, 0, 1)) ** power
    P = np.stack([x * w / 2 * (.97 + .03 * dome), h * dome + bump * dome, z * l / 2], -1)
    return cloth(P, size)


def cloth(P, size, ao=None):
    du, dv = np.gradient(P, axis=0), np.gradient(P, axis=1)
    n = np.cross(dv, du)
    n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
    if n[P.shape[0] // 2, P.shape[1] // 2, 1] < 0:
        n = -n
    u = np.concatenate([np.zeros((1, P.shape[1])), np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=-1), 0)]) / size
    w = np.concatenate([np.zeros((P.shape[0], 1)), np.cumsum(np.linalg.norm(np.diff(P, axis=1), axis=-1), 1)], 1) / size
    k = np.arange(P.shape[0] * P.shape[1]).reshape(P.shape[:2])
    T = np.concatenate([np.stack([k[:-1, :-1], k[1:, :-1], k[1:, 1:]], -1).reshape(-1, 3), np.stack([k[:-1, :-1], k[1:, 1:], k[:-1, 1:]], -1).reshape(-1, 3)])
    v, n = P.reshape(-1, 3), n.reshape(-1, 3)
    return v, fix(v, T, n), np.stack([u, w], -1).reshape(-1, 2), n, np.ones(len(v)) if ao is None else ao.reshape(-1)


def bed():
    """통나무 침대. 가운데 바닥이 원점, 머리가 -z"""
    w, l = .98, 1.98
    for i, (x, z, h) in enumerate(((-w / 2, -l / 2, .98), (w / 2, -l / 2, .98), (-w / 2, l / 2, .62), (w / 2, l / 2, .62))):
        body, end = log((x, 0, z), (x, h, z), .055, 800 + i, step=.3)
        put("bed", "log", body), put("bed", "logend", end)
    for i, x in enumerate((-w / 2, w / 2)):
        body, _ = log((x, .30, -l / 2), (x, .30, l / 2), .048, 810 + i, ends=False)
        put("bed", "log", body)
    for i, (z, ys) in enumerate(((-l / 2, (.36, .62, .86)), (l / 2, (.36, .54)))):
        for k, y in enumerate(ys):
            body, _ = log((-w / 2, y, z), (w / 2, y, z), .040, 820 + i * 5 + k, ends=False)
            put("bed", "log", body)
    planks("bed", -w / 2 + .04, w / 2 - .04, 0, 0, 0, 0, .12, 0, 830) if False else None
    for i in range(8):
        x = -w / 2 + .10 + i * (w - .20) / 7
        put("bed", "plank", beam((x, .325, -l / 2 + .03), (x, .325, l / 2 - .03), .11, .02, 840 + i), 0)
    v, t, uv, n, s = pillowy(w - .10, l - .10, .16, 1, lump=.006)
    put("bed", "linen", (v + [0, .335, 0], t, uv, n, s))
    v, t, uv, n, s = pillowy(.62, .40, .13, 2, 14, 12, .42, .008)
    c, k = np.cos(-.10), np.sin(-.10)
    v, n = v @ np.array([[1, 0, 0], [0, c, k], [0, -k, c]]), n @ np.array([[1, 0, 0], [0, c, k], [0, -k, c]])
    put("bed", "linen", (v + [.02, .485, -.72], t, uv, n, s), tone=1.0)
    # 담요: 요를 덮고 옆으로 늘어진다
    g = np.random.default_rng(4)
    a, b = np.linspace(-1, 1, 40), np.linspace(0, 1, 44)
    A, B = np.meshgrid(a, b, indexing="ij")
    arc = A * .80                                         # 옆으로 잰 길이
    half = w / 2 - .02
    over = np.maximum(np.abs(arc) - half, 0)
    x = np.sign(arc) * (np.minimum(np.abs(arc), half) + .035 * np.tanh(over * 14))
    folds = .012 * np.sin(B * 21 + 1) * np.exp(-((A - .3) / .5) ** 2) + .010 * np.sin(A * 9 + B * 13) + .006 * np.sin(A * 23 - B * 7 + 2)
    y = .512 + folds - over * .98 - .02 * np.abs(A) ** 3
    x = x + np.sign(arc) * np.where(over > 0, .016 * np.sin(B * 26 + np.sign(arc) * 2) * np.minimum(over * 6, 1), 0)
    z = -.38 + B * (l / 2 + .38 - .07) + .012 * np.sin(A * 6)
    y = y + .05 * np.exp(-(B / .045) ** 2)                # 접어 넘긴 위 끝
    put("bed", "wool", cloth(np.stack([x, y, z], -1), .5, np.clip(1 - over * .9, .5, 1)), tone=1.0)


def yard():
    """터에 놓이는 것: 켠 통나무, 돌무더기, 모루대와 말뚝, 도끼 자국"""
    body, end = log((-.62, 0, 0), (.62, 0, 0), .115, 900, step=.3)
    put("cut", "bark", body), put("cut", "logend", end)
    g = np.random.default_rng(5)
    for i in range(3):
        v, t, uv, n, s = stone((g.uniform(.24, .30), g.uniform(.17, .21), g.uniform(.20, .26)), 910 + i, sub=3)
        put("stones", "rock", (v + [(-.14, .09, .02), (.13, .10, -.02), (-.01, .235, .0)][i], t, uv, n, s), 0, g.uniform(.75, 1))
    for i in range(26):
        a, r = i * 2.4, .72 * np.sqrt((i % 18) / 18)
        q = 0 if i < 18 else 1
        r *= .6 if q else 1
        v, t, uv, n, s = stone((g.uniform(.26, .44), g.uniform(.2, .3), g.uniform(.24, .4)), 920 + i)
        put("heap", "rock", (v + [np.cos(a) * r, .08 + q * .2 + .12 * (1 - r), np.sin(a) * r], t, uv, n, s), 0, g.uniform(.72, 1))
    body, end = log((0, 0, 0), (0, .46, 0), .19, 950, sides=18, step=.2)
    put("block", "bark", body), put("block", "logend", end)
    body, _ = log((0, -.2, 0), (0, .62, 0), .028, 960, sides=8, ends=False)
    put("stake", "log", body)
    put("stake", "logend", log((0, .60, 0), (0, .622, 0), .028, 961, sides=8)[1])


def axe():
    """손잡이가 -z로 뻗고 날이 아래를 보는 도끼. 쥐는 곳이 원점이다"""
    v, t, uv, n = glb.decimate(next(iter(glb.scan("wooden_axe_03").values())), 900)
    flip = lambda a: np.stack([-a[:, 0], -a[:, 2], -a[:, 1]], -1)
    v = (flip(v) - [0, 0, .10]) * 1.18
    n = flip(n)
    put("axe", "axe", (v, fix(v, t, n), uv, n, np.ones(len(v))), tone=1.0)


def shades():
    """그림자만 드리우는 단순한 모형"""
    def box(piece, *s):
        slab(piece, "shade", *s)
    box("wall", -.8, .8, 0, WALL + .2, -.08, .08)
    for s in (-1, 1):
        a, b = sorted((s * .47, s * .8))
        box("window", a, b, 0, WALL + .2, -.08, .08)
        box("door", a, b, 0, WALL + .2, -.08, .08)
    box("window", -.47, .47, 0, 1.0, -.08, .08), box("window", -.47, .47, 1.8, WALL + .2, -.08, .08)
    box("door", -.47, .47, 2.0, WALL + .2, -.08, .08)
    box("leaf", 0, .86, 0, 1.9, -.03, .03)
    y0, tan = WALL + .20, np.tan(PITCH)
    peak, x = y0 + WIDE * tan + .03, LONG + GABLE
    for s in (-1, 1):
        z = WIDE + EAVE
        v = np.array([(-x, peak, 0), (x, peak, 0), (x, peak - z * tan, s * z), (-x, peak - z * tan, s * z)], float)
        n = np.tile([0, 1., s], (4, 1))
        t = np.array([(0, 1, 2), (0, 2, 3), (2, 1, 0), (3, 2, 0)])
        put("roof", "shade", (v, t, v[:, :2], n, np.ones(4)))
        v = np.array([(s * LONG, y0, -WIDE), (s * LONG, y0, WIDE), (s * LONG, peak, 0)], float)
        put("roof", "shade", (v, np.array([(0, 1, 2), (2, 1, 0)]), v[:, :2], np.tile([s, 0, 0.], (3, 1)), np.ones(3)))


def main():
    fill("wall")
    windows(), doors(), ground(), skeleton(), roof(), bed(), yard(), axe(), shades()
    m = glb.Model()
    names = sorted({s for _, s in S})
    m.j["materials"] = [{"name": n} for n in names]
    for (piece, surface), parts in S.items():
        o, V = 0, [[] for _ in range(5)]
        for p in parts:
            for box, a, k in zip(V, p, (0, 1, 0, 0, 0)):
                box.append(a + o if k else a)
            o += len(p[0])
        v, t, uv, n, c = (np.concatenate(a) for a in V)
        n = n / np.linalg.norm(n, axis=1)[:, None]
        m.add(f"{piece}__{surface}", v, t, uv, n, c)
        m.j["meshes"][-1]["primitives"][0]["material"] = names.index(surface)
        print(f"{piece}__{surface}", len(t), v.min(0).round(2), v.max(0).round(2))
    m.save(os.path.join(HERE, "../../game/house/models/house.glb"))


if __name__ == "__main__":
    main()
