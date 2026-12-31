"""아우렌펠트의 남쪽을 1,560m 더 넓힌다(0.1.64): 하얀 절벽과 나루. 배치는 ../plan/first_land.py의 1번 칸에서 이어받는다.

게임에 들어 있는 땅을 그대로 두고(unpack.gd로 푼 now/) 그 남쪽 끝에 새 땅만 이어 붙인다. 그래서 옛 땅의 그림과 심은 것을 다시 만들지 않는다.
gv python white.py land      높이, 강, 절벽, 개울, 길 → OUT/white.npz, OUT/all_H.npy(온 땅의 높이)
"""
import sys

from scipy import ndimage as nd
from scipy.spatial import cKDTree
from skimage.graph import route_through_array

import region
from region import *          # noqa: F403
import relief as R
import wide as WD
from wide import far, bell, C
from carve import carve
import north as N_

NZ, OLD, SOUTH = -1810, 1310, 2870       # 온 땅의 북쪽 끝, 옛 땅의 남쪽 끝, 새 남쪽 끝
Z0 = 1162                                # 새로 셈하는 띠의 북쪽 끝
SEAM = 1236                              # 옛 땅과 맞물리는 줄의 가운데
DEEP = SOUTH - Z0
# 큰 강: (x, z, 물의 높이, 반폭)
AURE = [(977, 1180, -4.62, 9.), (974, 1212, -4.68, 9.), (952, 1250, -4.75, 9.), (930, 1311, -4.9, 9.), (902, 1420, -5.2, 10.5), (930, 1550, -5.5, 12.), (1060, 1665, -5.8, 13.), (1195, 1760, -6.1, 14.), (1276, 1860, -6.35, 15.), (1290, 1945, -6.5, 15.), (1290, 2015, -6.6, 15.), (1262, 2110, -6.75, 15.5), (1160, 2215, -7.0, 16.),
        (1030, 2300, -7.2, 16.), (930, 2362, -7.35, 16.), (873, 2420, -7.45, 14.), (862, 2470, -7.55, 14.), (872, 2530, -7.65, 15.), (862, 2620, -7.85, 16.), (806, 2720, -8.05, 17.), (782, 2820, -8.25, 17.), (800, 2910, -8.4, 17.), (850, 3040, -8.7, 17.)]
EAST = [(975, 2334, -7.28, 9.), (962, 2380, -7.35, 12.), (956, 2440, -7.48, 12.5), (936, 2500, -7.6, 12.), (886, 2556, -7.72, 10.)]          # 요새의 동쪽으로 도는 물
POND = [(1012, 2628, -4.6, 14.), (1040, 2604, -4.6, 27.), (1080, 2598, -4.6, 24.), (1112, 2618, -4.6, 14.)]          # 버들 못
# 하얀 절벽: 이 줄의 동쪽이 솟는다
CLIFF = [(1120, 1480), (1190, 1590), (1290, 1690), (1364, 1790), (1398, 1890), (1404, 1990), (1382, 2085), (1330, 2180), (1250, 2262), (1150, 2330), (1060, 2370)]
FALL = (1322, 1732)                      # 실폭포
TOWN, ISLE = (1192, 1945), (911, 2447)
SPOT = dict(town=TOWN, beacon=(1446, 1952), coombe=(1530, 2215), dragon=(1742, 1800), lime=(1640, 2440), heath=(430, 2080), bees=(640, 1950), fort=ISLE, cave=(1392, 2046), moss=(250, 1610), end=(700, 2852), landing=(1318, 1938), pond=(1058, 2560), wreck=(1096, 2284))
PADS = [(247, 1609, 8), (1443, 1950, 8), (640, 1950, 12), (430, 2080, 6), (1302, 2185, 4)]
DECK = -7.45 + 4.4                       # 요새로 드는 다리의 높이
WB, EB = (868, 2447), (956, 2447)        # 서쪽과 동쪽의 다리


def spline(l, step=1.0):
    q = np.array(l, float); p = curve([tuple(v) for v in q[:, :2]], step); k = [int(np.hypot(*(p - v[:2]).T).argmin()) for v in q]
    return p, [np.interp(np.arange(len(p)), k, q[:, j]) for j in range(2, q.shape[1])]


def cliff_at(x, z):
    """절벽까지의 거리(동쪽, 곧 위가 양수)와 그 자리의 높이의 몫. 줄은 물이 파먹은 듯 들쭉날쭉하다"""
    p = curve(CLIFF, 2.); d, i = cKDTree(p).query(np.stack([x.ravel(), z.ravel()], -1), workers=-1); i = i.reshape(x.shape)
    t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    side = np.sign((x - p[i, 0]) * -t[i, 1] + (z - p[i, 1]) * t[i, 0]) * -1
    s = d.reshape(x.shape) * side
    along = i / len(p)
    much = smooth(.0, .22, along) * smooth(1.0, .74, along)
    s = s + (11 * fbm(x * .013, z * .013, 901, 3) + 13 * (np.abs(fbm(x * .024, z * .024, 902, 3)) * 2 - .45) + 2.2 * fbm(x * .11, z * .11, 903, 2)) * smooth(90, 30, np.abs(s))
    # 절벽을 가르는 마른 골짜기. 길은 여기로 오른다
    return s, much


def cut(H, x, z, line, depth, mid, a, b, reach=170, isle=None):
    """물길을 판다. 폭이 자리마다 다르다"""
    p, (lev, half_) = spline(line)
    d, i = cKDTree(p).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=reach, workers=-1)
    i = np.minimum(i, len(p) - 1).reshape(x.shape); d = d.reshape(x.shape); half = nd.gaussian_filter(half_[i], 3); y = nd.gaussian_filter(lev[i], .6)
    rough = 1 + .9 * fbm(x * .018, z * .018, 904, 3); e = d + 1.5 * mid * (half > 6) + .7 * mid * (half <= 6)
    bed = y - depth * (1 - smooth(half * .3, half, e)) + smooth(half * .8, half + 1.6, e) * .7
    side = np.where(np.isfinite(d), bed + a * rough * np.maximum(e - half, 0) + b * rough * np.maximum(e - half - 5, 0) ** 2, 1e6)
    t = np.clip(.5 + (side - H) / 7, 0, 1); out = np.where(np.isfinite(d), side * (1 - t) + H * t - 3.5 * t * (1 - t), H)
    out = np.where(e < half + 1.6, bed, out)
    fill = np.where(np.isfinite(d), np.minimum(bed + .05 * np.maximum(e - half, 0), y + .9), -1e6)
    out = np.maximum(out, np.where(e < half + 12, fill, -1e6) - 40 * smooth(half + 8, half + 12, e))
    return out, np.where(e < half + 1.4, y, np.nan), np.column_stack([p[:, 0], lev, p[:, 1]])


def raise_(x, z):
    n = fbm(x * .0036, z * .0036, 905, 4); wx, wz = x + 90 * n, z + 90 * fbm(x * .0036, z * .0036, 906, 4); r = lambda *l, w: bell(far(list(l), wx, wz), w)
    west = r((60, 1250), (110, 1500), (60, 1800), (110, 2100), (50, 2500), (80, 2900), w=135)
    wood = r((250, 1400), (420, 1500), (560, 1440), (700, 1380), w=120)
    heath = 1.5 * bell(np.hypot((x - 430) / 1.25, z - 2080), 175)
    down = r((1480, 1420), (1560, 1640), (1700, 1880), (1760, 2120), (1700, 2360), w=175)
    east = r((2170, 1200), (2120, 1600), (2170, 2000), (2120, 2400), (2170, 2900), w=150)
    south = r((1500, 2860), (1700, 2700), (1950, 2640), (2140, 2700), w=130) + .6 * r((300, 2860), (420, 2640), (330, 2420), w=120)
    north = r((60, 1330), (400, 1300), (700, 1330), w=95) + r((1080, 1340), (1400, 1300), (1700, 1370), (2140, 1300), w=110)
    knoll = np.clip(fbm(x * .0062 + 4, z * .0062, 917, 3), -.1, .5)
    up = (.30 + .22 * n + .9 * knoll + .75 * north + .75 * west + .55 * wood + .62 * heath + .55 * down + .95 * east + .6 * south) * (.40 + .08 * fbm(x * .015, z * .015, 907, 3))
    return np.maximum(up, .012)


def land():
    now = np.fromfile(f"{OUT}/nowA/height.bin", "<f4").reshape(OLD - NZ + 1, BW + 1).astype(float); old = np.load(f"{OUT}/whole.npz")
    x, z = np.meshgrid(np.arange(BX - 160, BX + BW + 161, C, float), np.arange(Z0, SOUTH + 161, C, float))
    up = raise_(x, z); H, fixed = 4 + 32 * up, np.zeros(x.shape, np.uint8)
    k = (z < SEAM - 20) & (x >= BX) & (x <= BX + BW); H[k] = now[(z[k] - NZ).astype(int), (x[k] - BX).astype(int)]; fixed[k] = 1
    for l in (AURE, POND):
        p, (y, _) = spline(l); d, i = (v.reshape(x.shape) for v in cKDTree(p).query(np.stack([x.ravel(), z.ravel()], -1))); m = d < C * .8; H[m] = y[i[m]]; fixed[m] = 1
    H8, area, rec = carve(H, up, fixed, .0030, 170, 1.0, float(C), .5, .03)
    X, Z = np.meshgrid(np.arange(BX, BX + BW + 1, 1.), np.arange(Z0, SOUTH + 1, 1.))
    H = nd.map_coordinates(H8, [(Z - z[0, 0]) / C, (X - x[0, 0]) / C], order=3, mode="nearest")
    mid, low = fbm(X * .02, Z * .02, 908, 3), fbm(X * .07, Z * .07, 909, 3)
    away = np.minimum(far([p[:2] for p in AURE], X, Z), far([p[:2] for p in POND], X, Z)); rise = smooth(8, 56, away)
    H += (2.4 * mid + 3.0 * fbm(X * .010, Z * .010, 910, 3) + .45 * low) * rise
    # 백악 언덕: 바위가 없이 둥글고 매끈하다
    s, much = cliff_at(X, Z); soft = smooth(-30, 60, s) * smooth(0, .2, much)
    down = smooth(1360, 1480, X + 40 * mid) * smooth(1330, 1480, Z) * smooth(2760, 2620, Z) * smooth(2060, 1960, X)
    H = H * (1 - .7 * down) + nd.gaussian_filter(H, 16) * .7 * down
    # 하얀 용이 새겨진 비탈: 서쪽을 바라보는 고른 언덕
    dx, dz = X - SPOT["dragon"][0], Z - SPOT["dragon"][1]
    hill = 30 + 66 * np.exp(-(np.maximum(np.abs(dx - 62) - 8, 0) / 74) ** 2 - ((dz + .25 * dx) / 175) ** 2) + 2 * mid; t = np.clip(.5 + (hill - H) / 20, 0, 1); H = hill * t + H * (1 - t) + 10 * t * (1 - t)
    # 강의 골짜기는 넓고 바닥이 고르다
    p, (yr, hr) = spline(AURE, 2.); d, i = cKDTree(p).query(np.stack([X.ravel(), Z.ravel()], -1), workers=-1); i = i.reshape(X.shape); d = d.reshape(X.shape); yr, hr = nd.gaussian_filter(yr[i], 6), nd.gaussian_filter(hr[i], 6)
    e = np.maximum(d - hr - 1, 0) * (1 + .2 * mid); east_ = smooth(-20, 6, s) * smooth(.02, .2, much)
    V = yr + 1.3 + .030 * e + .00042 * e * e + 60 * east_; t = np.clip(.5 + (V - H) / 14, 0, 1); H = V * (1 - t) + H * t - 7 * t * (1 - t)
    # 절벽
    comb = far([(1372, 2130), (1440, 2168), (1530, 2215), (1640, 2235)], X, Z)          # 길이 오르는 마른 골짜기
    cb = 1 - smooth(16, 78, comb + 9 * mid) * 1.0
    crest = 47 + 9 * fbm(X * .006, Z * .006, 911, 2) + 3 * mid
    lift = crest * much * (1 - cb * smooth(250, 60, s) * .96)
    foot = yr + 2.2 + .16 * np.maximum(s + 46, 0) * smooth(-90, -20, s) + .8 * low          # 절벽 밑에 쌓인 돌무더기
    step_ = smooth(-1.5, 8.5, s) * .80 + smooth(5, 34, s) * .20
    ledge = smooth(-1.5, 8.5, s) ; q = (step_ * lift + 2.4 * fbm(X * .05, Z * .05, 912, 2)) / 9.0; f = q - np.floor(q); band = (smooth(.38, .62, f) - f) * 9.0 * .55 * ledge * (1 - ledge) * 4
    zone = smooth(330, 130, s) * smooth(-70, -30, s) * smooth(.0, .12, much)
    T = np.where(s > -46, foot * (1 - step_) + np.maximum(lift, 0) * step_ + band, H)
    g_ = np.maximum(smooth(6, 60, s), 1 - smooth(.15, .5, much)); T = np.where(s > 4, T * (1 - g_) + np.maximum(T, np.minimum(H, lift + 26)) * g_, T); zone = np.maximum(zone * smooth(.02, .3, np.maximum(much, 0)), 0)
    H = H * (1 - zone) + T * zone
    # 꽃 언덕은 매끈한 지붕처럼 둥글다
    w = smooth(300, 120, np.hypot((X - 430) / 1.25, Z - 2080)); H = H * (1 - .8 * w) + nd.gaussian_filter(H, 20) * .8 * w
    gz, gx = np.gradient(nd.gaussian_filter(H, 5)); tilt = np.hypot(gx, gz)          # 다른 데의 가파른 비탈에는 바위 턱
    crag = smooth(.40, .62, tilt) * smooth(.05, .30, fbm(X * .017 + 9, Z * .017, 913, 3) + .15) * smooth(300, 420, np.hypot(X - 1500, (Z - 1950) * .7)); q = (H + 1.6 * mid) / 3.6; f = q - np.floor(q); H += np.clip(crag, 0, 1) * 3.6 * (smooth(.30, .70, f) - f) * .85
    H = np.where(H > 92, 92 + 24 * (1 - np.exp(-(H - 92) / 24)), H)          # 남쪽의 언덕에는 만년설이 없다
    laid = R.rain(H, 300000, 29); H += .8 * (nd.gaussian_filter(H, 1.6) - H) * (1 - smooth(.6, 1.2, tilt)) + .10 * fbm(X * .16, Z * .16, 914, 2)
    # 땅의 끝은 먼 산과 이어진다
    edge = np.minimum.reduce([X - BX, BX + BW - X, SOUTH - Z]) + 30 * mid + 95 * fbm(X * .0055, Z * .0055, 918, 3); w = smooth(170, 0, edge) * rise; w = np.maximum(w, smooth(60, 4, np.minimum.reduce([X - BX, BX + BW - X, SOUTH - Z])) * rise); H = H * (1 - w) + M.far_height(X, Z) * w
    n0 = OLD - Z0 + 1; was = np.pad(now[Z0 - NZ:], ((0, len(Z) - n0), (0, 0)), mode="edge"); k = smooth(SEAM + 66, SEAM - 66, Z + 60 * fbm(X * .006, Z * .006, 915, 3)); k = np.where(Z < Z0 + 8, 1, k); H = H * (1 - k) + was * k

    pad = lambda a, v: np.vstack([a[Z0 - NZ:], np.full((len(Z) - n0, BW + 1), v, a.dtype)])
    level, near = pad(old["level"], np.nan).astype(float), pad(old["near"], 1e9).astype(float)
    below = Z > SEAM - 20; level[below] = np.nan
    waters = {}
    for name, l, deep, a, b in (("auren", AURE, 2.2, .20, .006), ("moat", EAST, 1.9, .30, .010), ("pond", POND, 1.8, .10, .004)):
        D, w, p = cut(H, X, Z, l, deep, mid, a, b, reach=170 if name == "auren" else 150 if name == "pond" else 60); D = np.where(nd.binary_dilation(~np.isnan(level), iterations=4), np.minimum(D, H), D)
        q = smooth(SEAM - 40, SEAM + 10, Z); hold = smooth(-26, -8, s) * (much > .05) * smooth(60, 30, s) if name == "auren" else 0
        H = H * (1 - q * (1 - hold)) + np.minimum(D, np.where(hold > 0, H, 1e9)) * q * (1 - hold) if name == "auren" else np.where(np.isfinite(D), D, H)
        level = np.where(np.isnan(level) & ~np.isnan(w) & (Z > SEAM - 20), w, level); waters["water_" + name] = p
    # 요새의 섬: 물보다 세 길 높은 바위섬
    d = np.hypot((X - ISLE[0]) * 1.0, (Z - ISLE[1]) * .62) + 2.5 * mid; dome = -7.45 + 3.6 * smooth(30.5, 24, d); H = np.where((d < 30.5), np.maximum(H, dome - .2), H); H = np.where(d < 21, -7.45 + 3.6 + .25 * low, H); level[(d < 26)] = np.nan

    # 개울: 물이 모이는 줄 가운데 강에 닿는 것
    flat = lambda a: a.ravel(); nxt = {int(i): int(flat(rec)[i]) for i in np.flatnonzero((flat(area) > 34000) & (flat(fixed) == 0) & (flat(z) > SEAM + 40))}
    heads, chains, seen = [i for i in nxt if i not in set(nxt.values())], [], set()
    for h in sorted(heads, key=lambda i: -flat(H8)[i]):
        q = [h]
        while q[-1] in nxt and q[-1] not in seen: seen.add(q[-1]); q.append(nxt[q[-1]])
        chains.append(q)
    inside = lambda i: min(flat(x)[i] - BX, BX + BW - flat(x)[i], SOUTH - flat(z)[i]) > 120
    chains = [q[next((k_ for k_, i in enumerate(q) if inside(i)), len(q)):] for q in chains]; ends, ok = set(np.flatnonzero(flat(fixed) & (flat(z) > SEAM))), []
    for q in sorted((q for q in chains if len(q) > 14), key=lambda q: -len(q)):
        if q[-1] in ends or any(q[-1] in o for o in ok): ok.append(q)
    grid_ = lambda A, p: nd.map_coordinates(A, [p[:, 1] - Z0, p[:, 0] - BX], order=1, mode="nearest"); n_ = 0
    for q in ok:
        q = np.array(q); p = np.stack([flat(x)[q], flat(z)[q]], -1)
        c_, m_ = cliff_at(p[:, 0], p[:, 1])
        if ((c_ > 0) & (m_ > .1)).any() or np.hypot(*(p - TOWN).T).min() < 105 or n_ > 7: continue          # 백악은 물을 머금는다: 언덕 위에는 개울이 없다
        m_ = nd.gaussian_filter1d(p, 2.2, axis=0, mode="nearest"); m_[0], m_[-1] = p[0], p[-1]; t = np.arange(len(p)); sf = np.minimum(1, np.minimum(t, t[::-1]) / 4); m_ += np.stack([np.sin(t * .9 + n_), np.cos(t * .75 + 2 * n_)], -1) * (3. * sf)[:, None]
        pts = m_[::3]; pts = np.vstack([pts, m_[-1:]]) if len(m_) % 3 != 1 else pts; y = grid_(nd.gaussian_filter(H, 2.5), pts) - .5
        near_ = np.hypot(X[::4, ::4] - pts[-1, 0], Z[::4, ::4] - pts[-1, 1]) < 24; got = level[::4, ::4][near_]; fin = np.nanmin(got) if np.isfinite(got).any() else y[-1]
        y = np.maximum(np.minimum.accumulate(y), fin + .02 * np.arange(len(y))[::-1]); y[-1] = fin; y = np.maximum.accumulate(y[::-1])[::-1]; 
        if (grid_(nd.gaussian_filter(H, 2.5), pts) - y).max() > 5: continue
        half = float(np.clip(1.0 + (flat(area)[q[-2]] / 30000) ** .5 * .30, 1.3, 2.3))
        D, w, line = cut(H, X, Z, [(a, b, c, half) for (a, b), c in zip(pts, y)], .5, mid * .7, .22, .012, 90); D = np.where(nd.binary_dilation(~np.isnan(level), iterations=3), np.minimum(D, H), D)
        H = D * (1 - k) + H * k; level = np.where(np.isnan(level) & ~np.isnan(w) & (k < .5), w, level); waters[f"water_rill{n_}"] = line; n_ += 1
    print("개울", n_)

    # 읍이 서는 터와 길
    d = np.hypot((X - 1186) / 1.35, Z - 1948); w = smooth(100, 62, d) * smooth(17.5, 21, 1290 - X + .6 * mid) ; ground_ = -2.9 + .012 * np.maximum(1240 - X, 0) + .25 * low; H = H * (1 - w) + ground_ * w
    region.BZ = WD.BZ = Z0; st = 4; wet = (~np.isnan(level) & (H < np.nan_to_num(level) + .3))[::st, ::st]; hh, xs, zs = H[::st, ::st], X[::st, ::st], Z[::st, ::st]
    slope = np.hypot(*np.gradient(nd.gaussian_filter(hh, 1.6), st)); dry = nd.distance_transform_edt(~wet) * st; big = np.minimum(away[::st, ::st], far([p[:2] for p in EAST], xs, zs)) < 13
    cost = 1 + .8 * np.abs(fbm(xs * .02, zs * .02, 916, 3) * 3) + (slope * 8) ** 2 + 4 * (dry < 9) + 120 * big; P = lambda p: (int(round((p[1] - Z0) / st)), int(round((p[0] - BX) / st)))
    for b_ in (WB, EB): r_, c_ = P(b_); cost[r_ - 1:r_ + 2, c_ - 6:c_ + 7] = .2
    used, lines = np.ones(cost.shape), {}

    def walk(name, *stops):
        line = []
        for a, c in zip(stops, stops[1:]):
            path = np.array(route_through_array(cost * used, P(a), P(c), fully_connected=True, geometric=True)[0]); line.append(path if not line else path[1:]); used[path[:, 0], path[:, 1]] = .35
        q = np.concatenate(line).astype(float); g = nd.gaussian_filter1d(q, 4, axis=0, mode="nearest"); g[0], g[-1] = q[0], q[-1]; g = g[np.unique(np.r_[np.arange(0, len(g), max(1, min(7, len(g) // 5))), len(g) - 1])]; lines[name] = [(BX + v[1] * st, Z0 + v[0] * st) for v in g]
    walk("ferryroad", (792, 1292), (812, 1520), (930, 1800), (1100, 1945)); lines["ferryroad"].insert(0, (792.2, 1270)); lines["ferryroad"] += [(1130, 1945), (1170, 1945), (1210, 1945), (1246, 1945)]
    walk("saltroad", (1100, 1945), (1040, 2110), (820, 2290), (806, 2440), (720, 2640), SPOT["end"]); lines["saltroad"].append((700, 2868))
    walk("cliffroad", SPOT["landing"], (1330, 2060), (1372, 2130), (1440, 2168), SPOT["coombe"], (1500, 2060), SPOT["beacon"])
    walk("downroad", SPOT["coombe"], (1640, 1990), (1650, 1800), (1560, 1560), (1420, 1330), (1290, 1180)); lines["downroad"] += [(1288, 1168)]
    walk("bees", (1060, 1900), (900, 1960), SPOT["bees"]); walk("heath", SPOT["bees"], (540, 2040), SPOT["heath"]); walk("moss", (820, 1530), (520, 1590), SPOT["moss"]); walk("lime", SPOT["coombe"], SPOT["lime"])
    walk("fortroad", (806, 2447), (846, 2447)); lines["fortroad"] = [(800, 2447), (825, 2447), (846, 2447), WB, (888, 2447)]; lines["moatroad"] = [(936, 2447), EB, (978, 2447), (1000, 2447)]; walk("lone", (1000, 2447), SPOT["pond"], (1300, 2540), SPOT["lime"]); walk("wreck", (1040, 2110), (1050, 2250))
    for name in list(lines)[1:]:          # 갈라지는 길의 첫 점을 먼저 난 길 위에 붙인다
        start, best = np.array(lines[name][0]), (1e9, None)
        for other in list(lines)[:list(lines).index(name)]:
            q = np.array(lines[other]); a, v = q[:-1], np.diff(q, axis=0); t = np.clip(((start - a) * v).sum(1) / np.maximum((v * v).sum(1), 1e-6), 0, 1); on = a + v * t[:, None]; f_ = np.hypot(*(on - start).T)
            if f_.min() < best[0]: best = (f_.min(), on[f_.argmin()])
        if 1 < best[0] < 60: lines[name] = [tuple(best[1])] + lines[name][1 if best[0] < 12 else 0:]
    H, near, ways = WD.grade(H, near, level, X, Z, lines, {"fortroad": [(WB, DECK, 21, 34)], "moatroad": [(EB, DECK, 21, 34)]}, np.zeros((1, 1)))
    m = (abs(X - ISLE[0]) < 17.2) & (abs(Z - ISLE[1]) < 25.2); H = np.where(m, np.minimum(H, DECK - .15), H)          # 요새의 돌바닥 밑
    for a, b in ((800, 846), (1012, 978)):          # 다리로 오르는 흙길: 둑을 쌓아 다리의 높이에 맞춘다
        t_ = np.clip((X - a) / (b - a), 0, 1); foot = float(H[int(ISLE[1] - Z0), a - BX]); up_ = foot + (DECK - .06 - foot) * smooth(0, 1, t_); w_ = smooth(13, 3.6, np.abs(Z - ISLE[1]) + 1.2 * fbm(X * .1, Z * .1, 951, 2)) * ((X - a) * np.sign(b - a) > 0) * ((X - b) * np.sign(b - a) < 0); H = H + (np.maximum(H, up_) - H) * w_
    e_ = np.maximum(np.maximum(1120 - X, X - 1262), np.maximum(1935 - Z, Z - 1950)); e_ = np.minimum(e_, np.maximum(np.maximum(1222 - X, X - 1262), np.maximum(1886 - Z, Z - 2006))); H = H + (-2.97 - H) * smooth(9, 0, e_) * (X < 1268)          # 큰길과 장터, 부두 앞은 평평하다
    for a, b, r_ in PADS: d_ = np.hypot(X - a, Z - b); q_ = float(np.median(H[d_ < r_ * .6])); H = H + (q_ - H) * smooth(r_ + 7, r_ - 1, d_)          # 돌문, 봉화, 벌통 자리는 고르게 다진다
    top = now.copy(); m = slice(Z0 - NZ, OLD - NZ + 1); H[:8] = now[Z0 - NZ:Z0 - NZ + 8]
    np.savez_compressed(f"{OUT}/whiteA.npz", H=H.astype(np.float32), near=near.astype(np.float32), laid=laid.astype(np.float32), level=level.astype(np.float32), cliff=np.where(much > .03, s, -99).astype(np.float32), **waters, **ways)
    np.save(f"{OUT}/allA_H.npy", np.vstack([now[:Z0 - NZ], H]).astype(np.float32))
    print("높이", H.min().round(1), H.max().round(1), {k_: round(float(H[int(p[1] - Z0), int(p[0] - BX)]), 1) for k_, p in SPOT.items()})
    for k_, v in ways.items(): print(k_, len(v) // 2, "m", v[:, 1].min().round(1), v[:, 1].max().round(1), "기울기", np.abs(np.diff(v[:, 1]) / .5).max().round(2))
    c = np.array([176, 172, 120.]) * np.ones(H.shape + (1,)); N_.show(H, near, level, "white", c)


if __name__ == "__main__":
    globals()[sys.argv[1]]()
