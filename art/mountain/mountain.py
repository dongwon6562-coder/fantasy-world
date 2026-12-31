"""산의 모형과 그림. relief.py가 먼저다.

gv python mountain.py land       땅: models/land.glb, 빛과 바닥의 그림(relief, cover), way.json
bv python mountain.py plants     바위와 풀의 모형: models/plants.glb
bv python mountain.py textures   재질의 그림
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../forest"))
sys.path.insert(0, HERE)
import glb          # noqa: E402

GAME = os.path.join(HERE, "../../game/mountain")
OUT = os.environ.get("OUT_DIR", "/root/build") + "/mountain"
FINE = .5                       # 가장 촘촘한 격자의 간격
CHUNK = 32                      # 땅 한 조각의 크기(m)
STEPS = (1, 2, 4, 8)            # 거리마다 성기게 그리는 정도(격자 수)


def refine():
    """1m 격자의 산을 0.5m로 늘리며 바위의 결과 층을 새긴다"""
    from scipy import ndimage as nd
    import relief as R
    from geo import fbm
    d = np.load(f"{OUT}/relief.npz")
    h, near = d["h"].astype(float), d["d"].astype(float)
    x, z = R.grid(FINE)
    at = [(z - R.Z0), (x - R.X0)]
    pick = lambda a, o=1: nd.map_coordinates(a, at, order=o, mode="nearest")
    H = pick(h, 3)
    d2 = pick(near)
    gz, gx = np.gradient(nd.gaussian_filter(H, 2), FINE)
    tilt = np.hypot(gx, gz)
    steep = R.smooth(.62, 1.15, tilt) * R.smooth(1.6, 3.2, d2) * R.smooth(4, 14, H)
    # 층: 단단한 켜는 튀어나오고 무른 켜는 패인다. 켜는 조금 기울어 있다
    q = (H + .16 * x - .10 * z + 1.3 * fbm(x * .05, z * .05, 231, 3)) / 1.9
    r = q - np.floor(q)
    ledge = np.where(r < .7, r * .30 / .7, .30 + (r - .7) * .70 / .3) - r
    crack = 1 - np.abs(fbm(x * .16, z * .16, 232, 3)) * 3.2
    H = H + steep * (ledge * 1.9 * .75 + .85 * (np.clip(crack, 0, 1) ** 2 - .35) + .35 * fbm(x * .55, z * .55, 233, 3))
    rough = R.smooth(1.7, 3.0, d2) * R.smooth(3, 10, H)
    H += rough * (.16 * fbm(x * .22, z * .22, 234, 3) + .05 * fbm(x * .9, z * .9, 235, 2))
    H += .025 * fbm(x * .8, z * .8, 236, 2) * (1 - rough)
    # 길바닥은 고르게 한다. 되돌아 꺾이는 데서 위아래 길 사이에 턱이 지지 않는다
    even = R.smooth(2.7, 1.3, d2) * R.smooth(9.2, 10.5, np.hypot(x - R.GORGE[0][0], z - R.GORGE[0][1]))
    H = H + even * (nd.gaussian_filter(H, 2.2) - H)
    # 흔들다리로 들어서는 길은 다리 높이까지 고르게 돋운다. 땅에 턱이 있으면 어귀에서 발이 걸린다
    from scipy.spatial import cKDTree
    way = to_bridge(d["way"], R)
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(way[:, [0, 2]], axis=0).T))])
    way = np.stack([np.interp(np.arange(run[-1] - 30, run[-1], .2), run, way[:, c]) for c in range(3)], 1)
    away, i = cKDTree(way[:, [0, 2]]).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=6)
    k = R.smooth(4.6, 1.5, away) * (i < len(way) - 1)
    k = np.where(np.isfinite(away), k * R.smooth(20, 14, np.hypot(x.ravel() - way[-1, 0], z.ravel() - way[-1, 2])), 0).reshape(x.shape)
    H = H * (1 - k) + way[np.minimum(i, len(way) - 1), 1].reshape(x.shape) * k
    return R, d, x, z, H, d2


def to_bridge(way, R):
    """다리 어귀까지의 길. 끝에서 모자란 높이를 앞의 스무 걸음에 나누어 올린다"""
    way = over_bridge(way, R)
    a = next(np.array([s[0], s[4], s[1]], float) for s in R.STOPS if s[2] == "bridge_a")
    end = int(np.hypot(way[:, 0] - a[0], way[:, 2] - a[2]).argmin())
    first = next(i for i in range(end) if way[i, 1] == a[1] and np.hypot(*(way[i] - a)[[0, 2]]) < 3)
    way = way[:end + 1].copy()
    left = np.concatenate([np.cumsum(np.hypot(*np.diff(way[:first + 1, [0, 2]], axis=0).T)[::-1])[::-1], [0]])
    lack = a[1] - .38 * left[first - 1] - way[first - 1, 1]
    way[:first, 1] += lack * R.smooth(24, 1, left[:first])
    return way


def sky_and_sun(H, x, z):
    """하늘이 트인 정도와, 해가 하늘을 지나는 동안 볕이 드는 때(처음, 끝). 때는 해의 길 0(동틀 녘)에서 1(노을)"""
    import numba as nb

    @nb.njit(parallel=True, cache=True)
    def rise(h, dx, dz, reach, step):
        """그 방향으로 솟은 땅의 가장 높은 각도(탄젠트)"""
        n, m = h.shape
        out = np.zeros((n, m), np.float32)
        for r in nb.prange(n):
            for c in range(m):
                best, t = -0.3, 1.5
                while t < reach:
                    a, b = r + dz * t, c + dx * t
                    i, j = int(a), int(b)
                    if i < 0 or j < 0 or i >= n - 1 or j >= m - 1:
                        break
                    u, v = b - j, a - i
                    y = (h[i, j] * (1 - u) + h[i, j + 1] * u) * (1 - v) + (h[i + 1, j] * (1 - u) + h[i + 1, j + 1] * u) * v
                    s = (y - h[r, c] - .12) / (t * step)
                    if s > best:
                        best = s
                    t *= 1.11
                    t += .4
                out[r, c] = best
        return out
    low = H[::2, ::2].astype(np.float64)
    sky = np.zeros(low.shape)
    for k in range(16):
        a = 2 * np.pi * k / 16
        e = np.arctan(np.maximum(rise(low, np.cos(a), np.sin(a), 160, 1.0), 0))
        sky += (1 - np.sin(e)) / 16
    ts = np.linspace(0, 1, 25)
    lit = []
    for t in ts:                    # game/system/day.gd의 sun()과 같은 길
        a = np.radians(204 - 180 * t)
        up = np.tan(np.radians(max(-.5 + 13 * t + 46 * np.sin(np.pi * t), .6)))
        lit.append(rise(low, np.sin(a), -np.cos(a), 420, 1.0) < up)
    lit = np.array(lit)
    # 가장 길게 이어진 볕의 처음과 끝
    n = len(ts)
    best, first, last = np.zeros(low.shape), np.full(low.shape, .5), np.full(low.shape, .5)
    run, start = np.zeros(low.shape), np.zeros(low.shape)
    for i in range(n):
        start = np.where(lit[i] & (run == 0), ts[i], start)
        run = np.where(lit[i], run + 1, 0)
        better = run > best
        best = np.where(better, run, best); first = np.where(better, start, first); last = np.where(better, ts[i], last)
    first = np.where(lit[0] & (first == 0), -.1, first); last = np.where(last >= 1, 1.1, last)
    from scipy import ndimage as nd
    up = lambda a: nd.zoom(nd.gaussian_filter(a.astype(float), .7), 2, order=1)[:H.shape[0], :H.shape[1]]
    grow = lambda a: np.pad(up(a), ((0, max(0, H.shape[0] - 2 * a.shape[0])), (0, max(0, H.shape[1] - 2 * a.shape[1]))), "edge")
    return grow(sky), grow(first), grow(last)


def land():
    from scipy import ndimage as nd
    from PIL import Image
    R, d, x, z, H, near = refine()
    from geo import fbm
    N = np.stack([-np.gradient(H, FINE, axis=1), np.ones_like(H), -np.gradient(H, FINE, axis=0)], -1)
    N /= np.linalg.norm(N, axis=-1, keepdims=True)
    sky, first, last = sky_and_sun(H, x, z)
    big = nd.zoom(d["laid"], 2, order=1)[:H.shape[0], :H.shape[1]]
    big = np.pad(big, [(0, H.shape[i] - big.shape[i]) for i in (0, 1)], "edge")
    soft = nd.gaussian_filter(N[..., 1], 1.2)
    # 바닥: 길, 풀, 돌부스러기. 나머지는 맨바위
    path = R.smooth(1.35, .45, near)
    path = path * np.where((x > -184) & (x < -168) & (z > -99) & (z < -80), R.smooth(64.2, 65.4, H), 1)          # 다리 밑 골짜기 벽에는 길이 없다
    n1, n2 = fbm(x * .06, z * .06, 241, 3), fbm(x * .24, z * .24, 242, 3)
    grass = R.smooth(.72, .84, soft + .06 * n2) * R.smooth(112, 70, H + 26 * n1)
    scree = R.smooth(.62, .74, soft + .05 * n2) * R.smooth(.80, .3, grass) + R.smooth(.10, .5, nd.gaussian_filter(big, 1)) * R.smooth(.6, .72, soft) * R.smooth(35, 60, H) * .8
    scree = np.clip(scree + R.smooth(3.4, 1.5, near) * .5 * R.smooth(20, 45, H), 0, 1)
    snow = R.smooth(112, 132, H + 13 * n1 + 5 * n2) * R.smooth(.66, .82, soft)
    grass = grass * (1 - .8 * snow)
    os.makedirs(f"{GAME}/models", exist_ok=True); os.makedirs(f"{GAME}/textures", exist_ok=True)
    byte = lambda *a: np.clip(np.dstack(a) * 255 + .5, 0, 255).astype(np.uint8)
    Image.fromarray(byte(N[..., 0] * .5 + .5, N[..., 2] * .5 + .5, sky, path), "RGBA").save(f"{GAME}/textures/relief.png")
    Image.fromarray(byte(grass, scree, snow, np.ones_like(H)), "RGBA").save(f"{GAME}/textures/cover.png")
    Image.fromarray(byte(np.clip((first + .1) / 1.2, 0, 1), np.clip((last + .1) / 1.2, 0, 1), np.zeros_like(H)), "RGB").save(f"{GAME}/textures/sunny.png")
    # 조각마다 거리에 따라 바꿔 그리는 땅
    m = glb.Model()
    n = int(CHUNK / FINE)
    count = 0
    for r in range(0, H.shape[0] - 1, n):
        for c in range(0, H.shape[1] - 1, n):
            r1, c1 = min(r + n, H.shape[0] - 1), min(c + n, H.shape[1] - 1)
            by_path = near[r:r1 + 1, c:c1 + 1].min() < 11.5
            close = np.hypot(np.maximum(np.maximum(x[r, c] - d["way"][:, 0], d["way"][:, 0] - x[r, c1]), 0), np.maximum(np.maximum(z[r, c] - d["way"][:, 2], d["way"][:, 2] - z[r1, c]), 0)).min()
            for k, step in enumerate(STEPS):
                if k == 0 and close > 26 or k == 1 and close > 90:
                    continue
                rr = np.unique(np.append(np.arange(r, r1, step), r1)); cc = np.unique(np.append(np.arange(c, c1, step), c1))
                h, w = len(rr), len(cc)
                i = np.arange(h * w).reshape(h, w)
                g = np.ix_(rr, cc)
                P = np.stack([x[g], H[g], z[g]], -1)
                a, b, e, f = i[:-1, :-1], i[:-1, 1:], i[1:, :-1], i[1:, 1:]
                y = P[..., 1]
                flip = np.abs(y[:-1, :-1] - y[1:, 1:]) > np.abs(y[:-1, 1:] - y[1:, :-1])          # 덜 꺾이는 대각선으로 나눈다
                t = np.concatenate([np.where(flip[..., None], np.stack([a, b, e], -1), np.stack([a, b, f], -1)).reshape(-1, 3),
                                    np.where(flip[..., None], np.stack([b, f, e], -1), np.stack([a, f, e], -1)).reshape(-1, 3)])
                v, nn = P.reshape(-1, 3), N[g].reshape(-1, 3)
                # 옆 조각과 성긴 정도가 달라도 틈이 보이지 않게 치마를 두른다
                rim = np.concatenate([i[0, :], i[1:, -1], i[-1, -2::-1], i[-2:0:-1, 0]])
                s = len(v) + np.arange(len(rim))
                v = np.vstack([v, v[rim] - [0, .35 * step + .2, 0]]); nn = np.vstack([nn, nn[rim]])
                q, p = np.roll(rim, -1), np.roll(s, -1)
                t = np.concatenate([t, np.stack([rim, s, q], -1), np.stack([q, s, p], -1)])
                t = t[:, ::-1]
                m.add(f"land__{r // n}_{c // n}_{k}", v, t, v[:, [0, 2]], nn)
                count += k == 1
    m.save(f"{GAME}/models/land.glb")
    np.savez_compressed(f"{OUT}/fine.npz", H=H.astype(np.float32), N=N.astype(np.float32), near=near.astype(np.float32), grass=grass.astype(np.float32), scree=scree.astype(np.float32), snow=snow.astype(np.float32),
                        sky=sky.astype(np.float32), way=d["way"], stops=d["stops"])
    r3 = lambda a: [round(float(q), 3) for q in np.ravel(a)]
    json.dump(dict(area=[R.X0, R.Z0, R.X1, R.Z1], way=r3(whole_way(d["way"], R)[::2]), stops={s[2]: r3(p) for s, p in zip(R.STOPS, d["stops"])}), open(f"{GAME}/way.json", "w"))
    print("chunks", count, os.path.getsize(f"{GAME}/models/land.glb") >> 20, "MB", "sky", sky.min().round(2), sky.max().round(2))


def over_bridge(way, R):
    """다리 위에서는 길이 다리를 따라 곧게 지난다"""
    a, b = (np.array([s[0], s[4], s[1]], float) for s in R.STOPS if s[2].startswith("bridge"))
    way_on = (b - a) / np.linalg.norm(b - a)
    a, b = a - way_on * 1.6, b + way_on * 1.6          # 어귀에서 곧게 들어선다
    i, j = (int(np.hypot(*(way[:, [0, 2]] - p[[0, 2]]).T).argmin()) for p in (a, b))
    t = np.linspace(0, 1, 37)[:, None]
    return np.vstack([way[:i - 1], a + (b - a) * t, way[j + 2:]])


def whole_way(way, R):
    head = to_bridge(way, R)
    return np.vstack([head, over_bridge(way, R)[len(head):]])


SOUTH = 4222.                                  # 만든 땅의 남쪽 끝


def far_height(x, z):
    """아무것도 만들지 않은 먼 땅의 높이. 동쪽 땅(art/wilds)의 가장자리도 여기에 이어진다"""
    import relief as R
    from geo import fbm
    from nature import land_height
    h = land_height(x, -z)
    z_ = z - np.clip(z - 1310, 0, 2652)          # 남쪽 땅(art/wilds/white.py, war.py)을 넓힌 만큼 세상의 끝도 남쪽으로 물러선다
    away = np.hypot(x + 60, z_ + 60)
    roll = R.smooth(300, 800, away)
    h = h + roll * (22 * fbm(x * .0045, z * .0045, 261, 3) - 10)
    # 먼 산줄기: 서쪽과 북쪽은 높고, 남동쪽은 낮은 언덕. 동쪽 땅의 끝 너머로는 카르둔의 산이 선다
    west = .5 - .5 * np.cos(np.arctan2(-(z + 60), x + 60) - np.radians(-35))
    range_ = np.maximum(R.smooth(1000, 2100, away) * (.22 + .78 * west), R.smooth(2020, 2500, x) * .85)
    # 동쪽 땅 둘레의 산은 물러선다
    gap = np.hypot(np.maximum(np.maximum(64 - x, x - 2144), 0), np.maximum(np.maximum(-1810 - z, z - SOUTH), 0))
    range_ = range_ * np.where(x > 0, R.smooth(0, 520, gap), 1)
    # 남쪽 땅(art/wilds/wide.py)을 두른 숲의 언덕. 큰 강이 빠져나가는 골짜기는 낮다
    comb = np.clip(1 - np.abs(fbm(x * .0052 + 3, z * .0052, 263, 4)) * 2.1, 0, 1)
    valley = np.exp(-((x - np.interp(z, [1310, 1560, 1950, 2300, 2447, 2620, 2820, 2985, 3135, 3318, 3560, 3830, 3950, 4222, 4700, 6200], [925, 930, 1290, 1030, 900, 862, 782, 905, 1165, 1270, 1262, 1092, 1088, 1178, 1140, 1080])) / 95) ** 2) * R.smooth(1150, 1300, z)
    south = np.maximum(R.smooth(1130, 1330, z) * R.smooth(-250, 40, x), R.smooth(260, 40, x) * R.smooth(270, 460, z) * R.smooth(-900, -300, x))
    h = h + south * (16 + 46 * comb) * (1 - valley) * R.smooth(2900, 2300, away)
    h = h * (1 - valley) - 3.5 * valley
    ridge = (1 - np.abs(fbm(x * .0016 + 7, z * .0016, 262, 5)) * 2.3)
    h = h + range_ * (90 + 330 * np.clip(ridge, 0, 1) ** 1.6) * R.smooth(3600, 2900, away)
    # 북쪽 산지(art/wilds/north.py)를 두른 눈 덮인 산. 카르둔으로 넘어가는 고개만 낮다
    outer = np.maximum.reduce([R.smooth(190, -40, x), R.smooth(2020, 2230, x), R.smooth(-1610, -1800, z)]) * R.smooth(-770, -1060, z) * R.smooth(-1500, -500, x)
    peak = np.clip(1 - np.abs(fbm(x * .0019 + 5, z * .0019, 264, 3)) * 2.3, 0, 1)
    peak = .74 * peak ** 1.25 + .26 * peak * np.clip(1 - np.abs(fbm(x * .0088 + 2, z * .0088, 265, 4)) * 2.2, 0, 1)
    pass_ = np.exp(-((x - 872 - 40 * np.sin(z * .006)) / 80) ** 2) * R.smooth(-1600, -1760, z)
    h = h + outer * (84 + 185 * peak) * (1 - .72 * pass_) * R.smooth(3600, 2900, away)
    return h + 190 * R.smooth(3250, 3600, away)          # 산 위에서도 땅끝이 지평선보다 낮아 보이지 않게


WORN = (-900., -3700., 5., 781, 561)          # 북쪽 먼 산을 빗물로 깎은 격자: 서쪽 끝, 북쪽 끝, 칸, 가로, 세로


def worn(x, z):
    """북쪽 먼 산이 빗물에 깎인 만큼(far_height에 더한다)"""
    import relief as R
    from geo import fbm
    from scipy.ndimage import gaussian_filter, map_coordinates
    X0, Z0, C, W, D = WORN
    path = os.path.join(os.environ.get("OUT_DIR", "/root/build"), "wilds/worn.npz")
    if not os.path.exists(path):
        X, Z = np.meshgrid(X0 + C * np.arange(W), Z0 + C * np.arange(D))
        H = far_height(X, Z) / C
        E = H.copy()
        steep = (.72 + .40 * fbm(X * .006, Z * .006, 266, 3)).clip(.42, 1.1)          # 이보다 가파른 비탈은 무너져 내린다
        for _ in range(90):
            for dy, dx, l in ((0, 1, 1), (0, -1, 1), (1, 0, 1), (-1, 0, 1), (1, 1, 1.414), (1, -1, 1.414), (-1, 1, 1.414), (-1, -1, 1.414)):
                E = np.minimum(E, np.roll(E, (dy, dx), (0, 1)) + steep * l)
        E += .9 * np.clip(1 - np.abs(fbm(X * .02, Z * .02, 267, 4)) * 2.2, 0, 1) * R.smooth(120 / C, 200 / C, E)
        R.rain(E, 70000, 23); E = gaussian_filter(E, .8)
        w = R.smooth(0, 300, np.minimum.reduce([X - X0, X0 + C * (W - 1) - X, Z - Z0, Z0 + C * (D - 1) - Z]))
        np.savez_compressed(path, d=((E - H) * C * w).astype(np.float32))
    d = np.load(path)["d"].astype(float)
    return map_coordinates(d, [(np.asarray(z, float) - Z0) / C, (np.asarray(x, float) - X0) / C], order=1, mode="constant")


def meet(x, z):
    """남쪽 땅(art/wilds/wide.py)의 끝과 먼 땅의 높이가 다른 만큼. 멀어지면서 사라진다"""
    from scipy.ndimage import gaussian_filter1d
    import relief as R
    H = np.load(os.path.join(os.environ.get("OUT_DIR", "/root/build"), "wilds/all_H.npy")).astype(float)          # white.py land가 쓴 온 땅의 높이
    q, w = np.arange(64, 2145.), np.arange(-1810, SOUTH + 1)
    line = lambda a, x, z: gaussian_filter1d(a - far_height(x, z) - worn(x, z), 6, mode="nearest")
    south, north = line(H[-1], q, np.full(q.shape, SOUTH)), line(H[0], q, np.full(q.shape, -1810.))
    east = line(H[:, 2080], np.full(w.shape, 2144.), w) * np.maximum(R.smooth(230, 300, w), R.smooth(-700, -800, w))
    west = line(H[:, 0], np.full(w.shape, 64.), w) * np.maximum(R.smooth(-700, -800, w), R.smooth(1310, 1400, w))
    return (np.interp(x, q, south, 0, 0) * R.smooth(360, 0, np.abs(z - SOUTH)) * (z > SOUTH - 20) + np.interp(z, w, east, 0, 0) * R.smooth(260, 0, np.abs(x - 2144)) * (x > 2124)
            + np.interp(x, q, north, 0, 0) * R.smooth(260, 0, np.abs(z + 1810)) * (z < -1796) + np.interp(z, w, west, 0, 0) * R.smooth(260, 0, np.abs(x - 64)) * (x < 78))


def far():
    """옛 들판 너머 지평선까지의 땅. 산 위에서 내려다볼 때 세상이 끊겨 보이지 않게 한다"""
    import relief as R
    mid = np.array([-70., -90.])
    rings, n = np.concatenate([np.geomspace(150, 900, 30), np.geomspace(980, 3600, 24)]), 168
    a = np.arange(n) * 2 * np.pi / n
    r, a = np.meshgrid(rings, a, indexing="ij")
    x, z = mid[0] + r * np.cos(a) * 1.0, mid[1] + r * np.sin(a)
    z = z + 2652 * np.clip((z - 1310) / 1200, 0, 1)
    h = far_height(x, z) + worn(x, z) + meet(x, z)
    # 이미 땅이 있는 데서는 그 밑으로 내려간다
    inside = np.maximum(np.minimum.reduce([x + 252, 252 - x, z + 340, 132 - z]), np.minimum.reduce([x - R.X0 - 6, R.X1 - x, z - R.Z0 - 6, R.Z1 - 6 - z]))
    inside = np.maximum(inside, np.maximum(np.minimum.reduce([x - 90, 2144 - x, z + 770, SOUTH - z]), np.minimum.reduce([x - 64, 2144 - x, z + 1810, -700 - z])))          # 동쪽 벌판과 북쪽 산지(art/wilds)
    h = h - 9 * R.smooth(-1, 14, inside) - 110 * R.smooth(14, 110, inside)          # 안쪽 깊은 데는 아주 내려, 성긴 세모가 낮은 골짜기의 마을을 덮지 않게 한다
    around = np.maximum.reduce([np.minimum.reduce([x - 300, 2844 - x, z + 2510, SOUTH + 700 - z]), np.minimum.reduce([x + 640, 2844 - x, z + 2510, -760 - z]), np.minimum.reduce([x + 640, 2844 - x, z - 1340, SOUTH + 700 - z])])          # 동쪽 벌판의 둘레에는 아래에서 촘촘한 띠를 따로 덮는다
    h = h - 26 * R.smooth(20, 140, around)
    v = np.stack([x, h, z], -1)
    dr, da = np.gradient(v, axis=0), np.roll(v, -1, 1) - np.roll(v, 1, 1)
    N = np.cross(da, dr)
    N = N * np.sign(N[..., 1:2]) / np.linalg.norm(N, axis=-1, keepdims=True)
    i = np.arange(v[..., 0].size).reshape(x.shape)
    j = np.roll(i, -1, 1)
    t = np.concatenate([np.stack([i[:-1], j[1:], i[1:]], -1).reshape(-1, 3), np.stack([i[:-1], j[:-1], j[1:]], -1).reshape(-1, 3)])
    q = v.reshape(-1, 3)[t[0]]
    if np.cross(q[1] - q[0], q[2] - q[0])[1] < 0:
        t = t[:, ::-1]
    gone = (inside.ravel()[t] > 30).all(1)
    m = glb.Model()
    m.add("far", v.reshape(-1, 3), t[~gone], v[..., [0, 2]].reshape(-1, 2), N.reshape(-1, 3))
    out = np.array([13., 32, 60, 100, 160, 240, 340, 460, 580, 699])
    xs = np.concatenate([np.arange(301, 2130, 18.), [2130, 2144], 2144 + out])
    zs = np.concatenate([-1810 - np.r_[out[-1], np.arange(682, 20, -18.), 13], [-1810, -1796], np.arange(-1770, SOUTH - 20, 26.), [SOUTH - 14, SOUTH], SOUTH + out])
    west_ = np.concatenate([64 - np.r_[out[-1], np.arange(676, 20, -20.), 13], [64, 78], np.arange(102, 292, 24.)])
    xs = np.concatenate([west_, xs])
    X, Z = np.meshgrid(xs, zs)
    Y = far_height(X, Z) + worn(X, Z) + meet(X, Z)
    e = 4.
    f = lambda x, z: far_height(x, z) + worn(x, z) + meet(x, z)
    N2 = np.stack([(f(X - e, Z) - f(X + e, Z)) / (2 * e), np.ones(X.shape), (f(X, Z - e) - f(X, Z + e)) / (2 * e)], -1)
    N2 /= np.linalg.norm(N2, axis=-1, keepdims=True)
    within = np.minimum.reduce([2144 - X, Z + 1810, SOUTH - Z, np.where((Z < -760) | (Z > 1340), X - 64, 999)])
    Y = Y - 9 * R.smooth(.5, 13, within)
    rim_ = (X < -630) | ((X < 302) & (Z > -790) & (Z < 1370)) | (X > 2840) | (Z < -2506) | (Z > SOUTH + 696)
    Y = np.where(rim_, Y - 45, Y)
    k = np.arange(X.size).reshape(X.shape)
    q = np.concatenate([np.stack([k[:-1, :-1], k[1:, 1:], k[:-1, 1:]], -1).reshape(-1, 3), np.stack([k[:-1, :-1], k[1:, :-1], k[1:, 1:]], -1).reshape(-1, 3)])
    q = q[~(within.ravel()[q] > 10).all(1) & ~((X.ravel()[q] < 301) & (Z.ravel()[q] > -760) & (Z.ravel()[q] < 1340)).any(1)]
    m.add("near", np.stack([X, Y, Z], -1).reshape(-1, 3), q, np.stack([X, Z], -1).reshape(-1, 2), N2.reshape(-1, 3))
    m.save(f"{GAME}/models/far.glb")
    print("띠", len(q))
    # 북쪽 산의 결: 성긴 모형 위에 입히는 촘촘한 기울기와 패인 정도
    from PIL import Image
    from scipy.ndimage import gaussian_filter
    X0, Z0, C, W, D = WORN
    A, B = np.meshgrid(X0 + C * np.arange(W), Z0 + C * np.arange(D))
    h_ = f(A, B); gz, gx = np.gradient(h_, C); l = np.sqrt(1 + gx ** 2 + gz ** 2)
    dip = np.clip(.5 + (h_ - gaussian_filter(h_, 5)) / 26, 0, 1)
    Image.fromarray(np.clip(np.dstack([-gx / l * .5 + .5, -gz / l * .5 + .5, dip]) * 255 + .5, 0, 255).astype(np.uint8)).save(f"{GAME}/textures/far_relief.png")
    print("far", (~gone).sum(), h.max().round())


ROCKS = {"block": ("namaqualand_boulder_02", (1500, 320, 60))}


def plants():
    """바위. 뿌리의 한가운데를 원점에 둔다"""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = glb.Model()
    for name, (src, sizes) in ROCKS.items():
        part = next(iter(glb.scan(src).values()))
        v, t, uv, n = part
        q = v[t]
        face = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]).sum(0)
        a = np.arctan2(face[0], face[2]) if name != "block" else 0
        c, s = np.cos(a), np.sin(a)
        turn = np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])
        v, n = v @ turn.T, n @ turn.T
        lo, hi = v.min(0), v.max(0)
        v = v - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]
        print(name, "front", np.degrees(a).round(), "size", (hi - lo).round(2))
        for k, size in enumerate(sizes):
            w = glb.decimate((v, t, uv, n), size)
            low = np.clip(w[0][:, 1] / (hi[1] - lo[1]) * 4, 0, 1)
            m.add(f"{name}__{k}", *w, np.stack([.55 + .45 * low, low, low, low * 0 + 1], -1))
            print("  ", k, len(w[1]))
    m.save(f"{GAME}/models/plants.glb")


def sow():
    """바위, 나무, 풀이 설 자리: plan.json과 숲의 plan.json(전나무)"""
    from scipy.spatial import cKDTree
    import relief as R
    from geo import fbm
    d = np.load(f"{OUT}/fine.npz")
    H, N, near, sky, grass, scree = (d[k].astype(float) for k in ("H", "N", "near", "sky", "grass", "scree"))
    way = cKDTree(d["way"][:, [0, 2]])
    g = np.random.default_rng(31)
    at = lambda a, x, z: a[((z - R.Z0) / FINE).round().astype(int).clip(0, H.shape[0] - 1), ((x - R.X0) / FINE).round().astype(int).clip(0, H.shape[1] - 1)]

    def spread(n, want, gap, box=(R.X0 + 8, R.X1 - 1, R.Z0 + 8, R.Z1 - 8)):
        x, z = g.uniform(box[0], box[1], n), g.uniform(box[2], box[3], n)
        keep = g.random(n) < want(x, z)
        x, z = x[keep], z[keep]
        gone = np.zeros(len(x), bool)
        for a, b in cKDTree(np.stack([x, z], -1)).query_pairs(gap, output_type="ndarray"):
            if not gone[a]:
                gone[b] = True
        return x[~gone], z[~gone]
    off = lambda x, z: way.query(np.stack([x, z], -1))[0]
    slope = lambda x, z: at(N[..., 1], x, z)
    bridge = lambda x, z: np.hypot(x - R.GORGE[0][0], z - R.GORGE[0][1])
    stops = {s[2]: p for s, p in zip(R.STOPS, d["stops"])}
    flat = lambda x, z: (np.hypot(x - stops["nest"][0], z - stops["nest"][2]) > 14) & (np.hypot(x - stops["hut"][0], z - stops["hut"][2]) > 9.5)
    out = {}
    x, z = spread(30000, lambda x, z: (slope(x, z) > .62) * (at(H, x, z) > 4) * (.05 + .5 * at(scree, x, z)) * np.where(off(x, z) < 45, 1, .3) * (off(x, z) > 2.2) * (.2 + (fbm(x * .06, z * .06, 251, 2) > .0)) * flat(x, z) * (bridge(x, z) > 10), 1.6)
    s = np.minimum(np.exp(g.normal(-.45, .62, len(x))), 3.4)
    ok = off(x, z) > 1.5 + 1.25 * s
    out["block"] = np.stack([x, at(H, x, z) - .22 * s, z, g.uniform(0, 6.28, len(x)), g.normal(0, .25, len(x)), s, at(sky, x, z)], -1)[ok]
    hug = lambda x, z, r: R.smooth(r, r * .5, off(x, z))
    x, z = spread(620000, lambda x, z: at(grass, x, z) * (off(x, z) > .95) * hug(x, z, 34) * (.25 + .75 * R.smooth(-.25, .3, fbm(x * .12, z * .12, 252, 2))) * (slope(x, z) > .74), .30, (-236, -57, -128, 14))
    out["tuft"] = np.stack([x, at(H, x, z) - .03, z, g.uniform(0, 6.28, len(x)), x * 0, g.uniform(.34, .78, len(x)), at(sky, x, z)], -1)
    x, z = spread(60000, lambda x, z: at(grass, x, z) * (at(H, x, z) > 22) * (off(x, z) > 1.3) * hug(x, z, 40) * (fbm(x * .10, z * .10, 253, 2) > .02) * .8, .55, (-236, -57, -128, 14))
    out["heather"] = np.stack([x, at(H, x, z) - .05, z, g.uniform(0, 6.28, len(x)), x * 0, g.uniform(.45, .8, len(x)), at(sky, x, z)], -1)
    print({k: len(v) for k, v in out.items()})
    hut = (-154.8, -54.8)          # 산막 안에는 풀이 나지 않는다
    for k in ("tuft", "heather"):
        out[k] = out[k][np.hypot(out[k][:, 0] - hut[0], out[k][:, 2] - hut[1]) > 2.75]
    r3 = lambda a: [round(float(q), 3) for q in np.ravel(a)]
    json.dump({k: r3(v) for k, v in out.items()}, open(f"{GAME}/plan.json", "w"), separators=(",", ":"))
    # 전나무는 숲의 나무와 함께 그린다. 산의 것은 늘 뒤에 붙인다(벤 나무는 차례로 기억하므로)
    f = os.path.join(HERE, "../../game/forest/plan.json")
    plan = json.load(open(f))
    count = plan.setdefault("woods", {k: len(plan["plants"][k]) // 6 for k in ("fir_a", "fir_b", "out_a", "out_b")})
    old = np.concatenate([np.array(plan["plants"][k][:count[k] * 6]).reshape(-1, 6)[:, [0, 2]] for k in count])
    alone = cKDTree(old)
    stand = lambda x, z: R.smooth(-.12, .22, fbm(x * .035, z * .035, 254, 2)) * R.smooth(78, 40, at(H, x, z)) * (slope(x, z) > .74) * flat(x, z) * (bridge(x, z) > 9)
    lone = lambda x, z: (alone.query(np.stack([x, z], -1))[0] > 3.4)
    x, z = spread(5200, lambda x, z: stand(x, z) * (off(x, z) > 2.6) * lone(x, z) * R.smooth(52, 30, off(x, z)), 3.4)
    fx, fz = spread(15000, lambda x, z: stand(x, z) * (off(x, z) > 36) * lone(x, z) * (x > -262), 4.6)
    for keys, x, z, sink in ((("fir_a", "fir_b"), x, z, .06), (("out_a", "out_b"), fx, fz, .2)):
        kind = g.random(len(x)) < .45
        size = np.interp(at(H, x, z), [5, 45, 78], [1.0, .74, .42]) * g.uniform(.72, 1.1, len(x))
        rows = np.stack([x, at(H, x, z) - sink, z, g.uniform(0, 6.28, len(x)), size, np.full(len(x), .75 if keys[0] == "fir_a" else .5)], -1)
        for i, k in enumerate(keys):
            plan["plants"][k] = plan["plants"][k][:count[k] * 6] + r3(rows[kind == bool(i)])
            print(k, count[k], "+", (kind == bool(i)).sum())
    json.dump(plan, open(f, "w"), separators=(",", ":"))


def textures():
    """재질마다 색 한 장과 (법선 XY, 거칠기, 가림) 한 장"""
    sys.path.insert(0, os.path.join(HERE, "../alley"))
    import textures as T
    T.T = f"{GAME}/textures"
    os.makedirs(T.T, exist_ok=True)

    def grey(keep, tint, gain=1.0, flat=0.0):
        def f(a):
            from scipy import ndimage as nd
            l = a @ np.array([.3, .59, .11], np.float32)
            if flat:                    # 멀리서 되풀이가 보이지 않게 크게 번진 얼룩을 고른다
                low = nd.gaussian_filter(l, 90, mode="wrap")
                a = a * (1 - flat + flat * l.mean() / np.maximum(low, 1))[..., None]
                l = a @ np.array([.3, .59, .11], np.float32)
            return (l[..., None] * (1 - keep) + a * keep) * np.array(tint, np.float32) * gain
        return f
    T.surface("cliff", "rock_face_03", 1024, grey(.12, (1.0, .985, .955), 1.0, .8))
    T.surface("scree", "gray_rocks", 1024, grey(.5, (1.0, .98, .95), .95, .5))
    T.surface("gravel", "rocky_trail", 1024, grey(.5, (1.0, .96, .90), .95, .6))
    T.surface("turf", "withered_grass", 1024, grey(.6, (1.0, 1.0, 1.0), .95, .8))
    for name, (src, _) in ROCKS.items():
        d = f"{T.PH}/mod/{src}/textures/"
        pick = lambda key: next(d + q for q in os.listdir(d) if key in q)
        T.save(name, grey(.3, (1.0, .985, .96), 1.0)(T.read(pick("diff"), 1024)), 88)
        n, r = T.read(pick("nor_gl"), 1024), T.read(pick("arm") if any("arm" in q for q in os.listdir(d)) else pick("rough"), 1024)
        T.save(name + "_n", np.dstack([n[..., 0], n[..., 1], r[..., 1], r[..., 0]]), 90, True)
    for name in ("relief", "cover", "sunny"):
        T.write_import(f"{T.T}/{name}.png", 0, False, True)


def cut():
    """산에 덮이는 옛 들판을 도려내고, 산자락에 선 먼 나무를 땅에 맞춘다"""
    import relief as R
    path = os.path.join(HERE, "../../game/alley/models/nature.glb")
    j, data = glb.split(path)
    view = lambda a: (j["bufferViews"][a["bufferView"]], j["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0))
    for node in j["nodes"]:
        if not node.get("name", "").startswith("land"):
            continue
        for p in j["meshes"][node["mesh"]]["primitives"]:
            v = glb.accessor(j, data, p["attributes"]["POSITION"])
            a = j["accessors"][p["indices"]]
            t = glb.accessor(j, data, p["indices"]).reshape(-1, 3)
            q = v[t]
            inside = ((q[..., 0] > R.X0 + 5) & (q[..., 0] < R.X1 - 5) & (q[..., 2] > R.Z0 + 5) & (q[..., 2] < R.Z1 - 5)).all(1)
            t = t.copy()
            t[inside] = 0               # 넓이가 없는 삼각형은 그려지지 않는다
            o = view(a)[1]
            data[o:o + t.nbytes] = t.tobytes()
            print(node["name"], "gone", inside.sum(), "of", len(t))
    glb.join(path, j, data)
    d = np.load(f"{OUT}/fine.npz")
    f = os.path.join(HERE, "../../game/forest/plan.json")
    plan = json.load(open(f))
    for key in ("out_a", "out_b"):
        a = np.array(plan["plants"][key]).reshape(-1, 6)
        x, z = a[:, 0], a[:, 2]
        m = (x > R.X0 + 1) & (x < R.X1 - 1) & (z > R.Z0 + 1) & (z < R.Z1 - 1)
        r, c = ((z - R.Z0) / FINE).astype(int).clip(0, d["H"].shape[0] - 1), ((x - R.X0) / FINE).astype(int).clip(0, d["H"].shape[1] - 1)
        a[:, 1] = np.where(m, d["H"][r, c] - .25, a[:, 1])
        ok = ~m | (d["N"][r, c, 1] > .72) & (d["near"][r, c] > 4)
        print(key, "moved", (m & ok).sum(), "gone", (~ok).sum())
        plan["plants"][key] = [round(float(q), 3) for q in a[ok].ravel()]
    json.dump(plan, open(f, "w"), separators=(",", ":"))


if __name__ == "__main__":
    globals()[sys.argv[1]]()
