"""아우렌펠트의 남쪽을 1,350m 더 넓힌다(0.1.65): 옛 전쟁의 들. 배치와 큰 모양은 war_concept.py(동원이 고른 지도)에서 이어받는다.

게임에 든 땅(unpack.gd로 푼 nowW/)을 그대로 두고, 남쪽 끝의 산벽만 굽은 줄(war_concept.seam)을 따라 헐어 새 땅으로 잇는다.
gv python war.py land      높이, 강, 구덩이와 흙둑, 개울, 길 → OUT/war.npz, OUT/all_H.npy(온 땅의 높이)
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
import war_concept as K
from white import spline, cut

NZ, Z0, OLD, SOUTH = -1810, 2558, 2870, 4222          # 온 땅의 북쪽 끝, 새로 셈하는 띠의 북쪽 끝, 옛 땅의 남쪽 끝, 새 남쪽 끝
DEEP = SOUTH - Z0
SPOT, TOWN = K.SPOT, K.TOWN
WATER = 2715                             # 여기부터 강을 새로 판다. 그 위는 white.py의 강
AURE = [(872, 2530, -7.65, 15.), (862, 2620, -7.85, 16.), (806, 2720, -8.05, 17.), (782, 2820, -8.25, 17.), (806, 2905, -8.4, 17.), (905, 2985, -8.8, 16.), (1040, 3050, -9.3, 15.5), (1165, 3135, -9.9, 16.), (1246, 3230, -10.4, 15.), (1270, 3318, -10.75, 13.5), (1286, 3400, -11.1, 15.), (1262, 3560, -11.7, 17.), (1160, 3700, -12.3, 18.), (1092, 3830, -12.8, 18.), (1088, 3950, -13.2, 18.), (1140, 4060, -13.6, 18.), (1175, 4200, -14.1, 18.), (1180, 4300, -14.4, 18.)]
BRIDGE = SPOT["bridge"]; DECK = -10.75 + 4.6
# 터: (자리, 반지름, 자락, 새 높이(None이면 그 자리의 가운데 값), 고르는 정도)
PADS = dict(keep=(66, 40, None, .10), town=(66, 60, None, .22), blue=(30, 26, None, .15), black=(26, 24, None, .15), quarry=(36, 20, None, .12), mine=(8, 10, 14., .1), grave=(24, 20, None, .2), lost=(40, 30, None, .25), crow=(9, 14, None, .2), beacon=(9, 10, None, .1), engines=(26, 22, None, .25), field=(16, 40, None, .3))
at_ = lambda k: TOWN if k == "town" else SPOT[k]
# 두 편의 흙둑. 앞에 도랑이 있다
BANKS = [[(330, 3190), (352, 3270), (338, 3340), (344, 3385)], [(352, 3412), (362, 3450), (340, 3500), (346, 3560)], [(372, 3230), (392, 3310), (380, 3380)], [(388, 3416), (396, 3460), (386, 3520)],
         [(812, 3400), (798, 3480), (822, 3540)], [(820, 3580), (800, 3640), (812, 3690)], [(775, 3440), (762, 3510), (780, 3560)]]


def pits():
    r = np.random.default_rng(7); out = []
    while len(out) < 170:
        x, z = r.normal(590, 200), r.normal(3435, 135); s = min(float(np.exp(r.normal(1.05, .45))), 7.5)
        if 390 < x < 1000 and np.hypot(x - 560, z - 3420) > 26 + s and all(np.hypot(x - a, z - b) > s + c for a, b, c in out): out.append((x, z, s))
    return out


def full(l):
    while len(l) < 4: l = [l[0], ((l[0][0] + l[1][0]) / 2, (l[0][1] + l[1][1]) / 2)] + list(l[1:])
    return l


def land():
    now = np.fromfile(f"{OUT}/nowW/height.bin", "<f4").reshape(OLD - NZ + 1, BW + 1).astype(float); old = np.load(f"{OUT}/white.npz"); n0 = OLD - Z0 + 1
    x, z, H8, area, rec = K.shape(dict(H=now)); fixed = K.seam(x, z) < 0; T8 = float(K.TOP)
    X, Z = np.meshgrid(np.arange(BX, BX + BW + 1, 1.), np.arange(Z0, SOUTH + 1, 1.)); H = nd.map_coordinates(H8, [(Z - T8) / C, (X - x[0, 0]) / C], order=3, mode="nearest")
    mid, low = fbm(X * .02, Z * .02, 1201, 3), fbm(X * .07, Z * .07, 1202, 3); away = far([p[:2] for p in AURE], X, Z); rise = smooth(8, 56, away); s = K.seam(X, Z)
    H += (2.6 * mid + 3.4 * fbm(X * .010, Z * .010, 1203, 3) + .45 * low) * rise
    # 강가의 들은 넓고 바닥이 고르다. 군데군데 강이 깎은 낮은 벼랑
    p, (yr, hr) = spline(AURE, 2.); d, i = cKDTree(p).query(np.stack([X.ravel(), Z.ravel()], -1), workers=-1); i = i.reshape(X.shape); d = d.reshape(X.shape); yr, hr = nd.gaussian_filter(yr[i], 6), nd.gaussian_filter(hr[i], 6)
    e = np.maximum(d - hr - 1, 0) * (1 + .25 * mid); V = yr + 1.4 + .035 * e + .00040 * e * e + 5 * smooth(.12, .32, fbm(X * .006, Z * .006, 1204, 3)) * smooth(10, 30, e); t = np.clip(.5 + (V - H) / 14, 0, 1); H = V * (1 - t) + H * t - 7 * t * (1 - t)
    # 싸움터의 넓은 들은 가운데가 살짝 낮다
    dish = bell(np.hypot((X - 575) / 1.45, Z - 3430) + 50 * fbm(X * .008, Z * .008, 1205, 3), 235); floor_ = nd.gaussian_filter(H, 30); H = H + (floor_ - H) * .75 * np.clip(dish * 1.5, 0, 1)
    gz, gx = np.gradient(nd.gaussian_filter(H, 5)); tilt = np.hypot(gx, gz); crag = smooth(.36, .58, tilt) * smooth(.05, .30, fbm(X * .017 + 9, Z * .017, 1206, 3) + .17); q = (H + 1.6 * mid) / 3.6; f = q - np.floor(q); H += np.clip(crag, 0, 1) * 3.6 * (smooth(.30, .70, f) - f) * .85
    # 대성채의 언덕: 서쪽과 남쪽은 깎아지른 바위
    kx, kz = SPOT["keep"]; a_ = np.arctan2(Z - kz, X - kx); r_ = np.hypot(X - kx, Z - kz) + 9 * fbm(np.cos(a_) * 2.2, np.sin(a_) * 2.2, 1207, 3); top = min(float(np.median(H[r_ < 60])), 50.); steep = smooth(-.2, .5, np.cos(a_ - 2.55)); w = smooth(80 + 52 * (1 - steep), 66, r_); H = H * (1 - w) + np.maximum(H, top + .4 * low) * w * (r_ > 60) + (top + .10 * (H - top)) * w * (r_ <= 60)
    lid = top - 3 + .27 * np.maximum(r_ - 84, 0) + 3 * mid; w = smooth(66, 80, r_); d_ = H - lid; H = H - w * 6 * np.log1p(np.exp(np.clip(d_ / 6, -30, 30)))          # 성을 내려다보는 봉우리가 없게 뒤로 물린다
    # 성문으로 오르는 등성이. 길은 이 위로 돌아 오른다
    b_ = np.hypot((X - 1712) / 1.05, Z - 3478); foot_ = 9 + 34 * smooth(3560, 3420, Z) * smooth(1580, 1700, X) + 2.5 * mid; w = smooth(108, 60, b_ + 14 * fbm(X * .015, Z * .015, 1212, 3)); H = H + np.maximum(foot_ - H, 0) * w          # 길이 감아 도는 어깨
    for l, ys, wide, soft in (([(1750, 3392), (1802, 3430), (1816, 3492), (1775, 3548), (1695, 3566), (1600, 3540), (1520, 3500)], [top, top - 6, 37., 28., 20., 11., 5.], 11, 62), ([(330, 3965), (268, 3930), (236, 3850), (270, 3770), (350, 3730)], [57., 49., 36., 24., 14.], 7, 42)):
        q_ = curve(l, 2.); hs = np.interp(np.arange(len(q_)), [int(np.hypot(*(q_ - v).T).argmin()) for v in l], ys); hs = nd.gaussian_filter1d(hs, 8, mode="nearest"); dd, ii = cKDTree(q_).query(np.stack([X.ravel(), Z.ravel()], -1), distance_upper_bound=wide + soft + 20, workers=-1); ii = np.minimum(ii, len(q_) - 1).reshape(X.shape); dd = np.minimum(dd.reshape(X.shape), 999); w = smooth(wide + soft * (1 + 1.1 * fbm(X * .012, Z * .012, 1211, 3)), wide, dd + 5 * mid); H = H * (1 - w) + nd.gaussian_filter(hs[ii], 3) * w
    H = np.where(H > 104, 104 + 26 * (1 - np.exp(-(H - 104) / 26)), H)
    R.rain(H, 400000, 65); H += .8 * (nd.gaussian_filter(H, 1.6) - H) * (1 - smooth(.6, 1.2, tilt)) + .10 * fbm(X * .16, Z * .16, 1208, 2)
    was = np.pad(now[Z0 - NZ:], ((0, len(Z) - n0), (0, 0)), mode="edge"); k = smooth(130, 0, s); k[n0:] = 0; k = k * np.where(Z > OLD - 24, smooth(OLD, OLD - 24, Z), 1); H = H * (1 - k) + was * k

    level = np.full(H.shape, np.nan); near = np.full(H.shape, 1e9); level[:n0] = old["level"][Z0 - 1162:]; near[:n0] = old["near"][Z0 - 1162:]; level[(Z > WATER) & (away < 40)] = np.nan
    waters = {}; D, w, p = cut(H, X, Z, AURE, 2.3, mid, .20, .006); D = np.where(nd.binary_dilation(~np.isnan(level), iterations=4), np.minimum(D, H), D); q = smooth(WATER - 40, WATER + 12, Z); H = np.where(np.isfinite(D), H * (1 - q) + D * q, H); level = np.where(np.isnan(level) & ~np.isnan(w) & (Z > WATER - 4), w, level); waters["water_aurenwar"] = p

    # 개울
    flat = lambda a: a.ravel(); hold = flat(fixed) | (flat(far([q[:2] for q in AURE], x, z)) < C * .8); nxt = {int(i): int(flat(rec)[i]) for i in np.flatnonzero((flat(area) > 38000) & ~hold & (flat(K.seam(x, z)) > 60) & (flat(z) < SOUTH) & (flat(x) > BX) & (flat(x) < BX + BW))}
    heads, chains, seen = [i for i in nxt if i not in set(nxt.values())], [], set()
    for h in sorted(heads, key=lambda i: -flat(H8)[i]):
        q = [h]
        while q[-1] in nxt and q[-1] not in seen: seen.add(q[-1]); q.append(nxt[q[-1]])
        chains.append(q)
    inside = lambda i: min(flat(x)[i] - BX, BX + BW - flat(x)[i], SOUTH - flat(z)[i]) > 70; ends = set(np.flatnonzero(flat(far([q[:2] for q in AURE], x, z)) < C * 2.2)); ok = []
    chains = [q[next((k_ for k_, i in enumerate(q) if inside(i)), len(q)):] for q in chains]
    for q in sorted((q for q in chains if len(q) > 16), key=lambda q: -len(q)):
        if q[-1] in ends or any(q[-1] in o for o in ok): ok.append(q)
    grid_ = lambda A, p: nd.map_coordinates(A, [p[:, 1] - Z0, p[:, 0] - BX], order=1, mode="nearest"); n_ = 0
    for q in ok:
        q = np.array(q); p = np.stack([flat(x)[q], flat(z)[q]], -1)
        if np.hypot(*(p - TOWN).T).min() < 80 or np.hypot(*(p - SPOT["field"]).T).min() < 60 or n_ > 7: continue
        m_ = nd.gaussian_filter1d(p, 2.6, axis=0, mode="nearest"); m_[0], m_[-1] = p[0], p[-1]; t = np.arange(len(p)); sf = np.minimum(1, np.minimum(t, t[::-1]) / 4); m_ += np.stack([np.sin(t * .9 + n_), np.cos(t * .75 + 2 * n_)], -1) * (3.5 * sf)[:, None]
        pts = m_[::3]; pts = np.vstack([pts, m_[-1:]]) if len(m_) % 3 != 1 else pts; y = grid_(nd.gaussian_filter(H, 2.5), pts) - .5
        near_ = np.hypot(X[::4, ::4] - pts[-1, 0], Z[::4, ::4] - pts[-1, 1]) < 24; got = level[::4, ::4][near_]
        if not np.isfinite(got).any(): continue
        fin = np.nanmin(got)
        y = np.maximum(np.minimum.accumulate(y), fin + .02 * np.arange(len(y))[::-1]); y[-1] = fin; y = np.maximum.accumulate(y[::-1])[::-1]; deep = (grid_(nd.gaussian_filter(H, 2.5), pts) - y).max()
        if deep > 6: print("깊어서 뺀 개울", deep.round(1)); continue
        half = float(np.clip(1.0 + (flat(area)[q[-2]] / 30000) ** .5 * .30, 1.3, 2.4)); D, w, line = cut(H, X, Z, [(a, b, c, half) for (a, b), c in zip(pts, y)], .5, mid * .7, .22, .012, 90); D = np.where(nd.binary_dilation(~np.isnan(level), iterations=3), np.minimum(D, H), D)
        H = np.where(k > .5, H, D); level = np.where(np.isnan(level) & ~np.isnan(w) & (k < .5), w, level); waters[f"water_warbrook{n_}"] = line; n_ += 1
    print("개울", n_)

    # 터를 고르고, 싸움의 자국을 판다
    wetness = nd.distance_transform_edt(np.isnan(level)); dry = smooth(3, 16, wetness)
    for key, (r, soft, y, share) in PADS.items():
        a, b = at_(key); q = np.hypot(X - a, Z - b) + .16 * r * mid * 2; m = (q < r) & np.isnan(level); y = float(np.median(H[m])) if y is None else y; w = smooth(r + soft, r, q) * dry; H = H * (1 - w) + (y + share * (H - y)) * w
    battle = np.zeros(H.shape)
    for a, b, r in pits():
        b_ = (slice(int(b - Z0 - 3 * r - 3), int(b - Z0 + 3 * r + 4)), slice(int(a - BX - 3 * r - 3), int(a - BX + 3 * r + 4))); q = np.hypot(X[b_] - a, Z[b_] - b) / r + .22 * low[b_]; H[b_] += dry[b_] * r * (-.30 * np.exp(-q ** 2 * 1.5) + .11 * np.exp(-((q - 1.3) / .32) ** 2)); battle[b_] = np.maximum(battle[b_], smooth(1.5, .7, q))
    for l in BANKS:
        d = far(full(l), X, Z, .5) + .5 * low; face = 1 if l[0][0] < 600 else -1; p = curve(full(l), .5); i = cKDTree(p).query(np.stack([X.ravel(), Z.ravel()], -1), workers=-1)[1].reshape(X.shape); out_ = (X - p[i, 0]) * face          # 도랑은 적을 바라보는 쪽
        near_ = d < 16; H += np.where(near_, dry * (1.9 * bell(np.hypot(d, 0) , 2.6) - 1.3 * bell(np.abs(out_ - 5.5) + np.maximum(d - np.abs(out_), 0), 1.9)), 0); battle = np.maximum(battle, np.where(near_, smooth(8.5, 4, d), 0))

    # 길
    region.BZ = WD.BZ = Z0; st = 4; wet = (~np.isnan(level) & (H < np.nan_to_num(level) + .3))[::st, ::st]; hh, xs, zs = H[::st, ::st], X[::st, ::st], Z[::st, ::st]
    slope = np.hypot(*np.gradient(nd.gaussian_filter(hh, 1.6), st)); dry_ = nd.distance_transform_edt(~wet) * st; big = away[::st, ::st] < 15
    cost = 1 + .8 * np.abs(fbm(xs * .02, zs * .02, 1209, 3) * 3) + (slope * 8) ** 2 + 4 * (dry_ < 9) + 150 * big; P = lambda p: (int(round((p[1] - Z0) / st)), int(round((p[0] - BX) / st)))
    for l in BANKS:
        for a, b in curve(full(l), 3.): u, v = P((a, b)); cost[u - 1:u + 2, v - 1:v + 2] += 14          # 흙둑은 트인 데로 지난다
    r_, c_ = P(BRIDGE); cost[r_ - 1:r_ + 2, c_ - 7:c_ + 8] = .2; used, lines = np.ones(cost.shape), {}

    def walk(name, *stops):
        line = []
        for a, c in zip(stops, stops[1:]):
            path = np.array(route_through_array(cost * used, P(a), P(c), fully_connected=True, geometric=True)[0]); line.append(path if not line else path[1:]); used[path[:, 0], path[:, 1]] = .35
        q = np.concatenate(line).astype(float); g = nd.gaussian_filter1d(q, 4, axis=0, mode="nearest"); g[0], g[-1] = q[0], q[-1]; g = g[np.unique(np.r_[np.arange(0, len(g), max(1, min(7, len(g) // 5))), len(g) - 1])]; lines[name] = [(BX + v[1] * st, Z0 + v[0] * st) for v in g]
    salt = old["way_saltroad"]; join_ = salt[salt[:, 2] > 2640][0]; bx, bz = BRIDGE
    walk("warroad", (join_[0], join_[2]), (690, 3040), (735, 3230), (868, 3520), (950, 3700), (962, 3868)); lines["warroad"][0] = (join_[0], join_[2])
    walk("warbridgeroad", (735, 3230), (972, 3222), (bx - 48, bz)); lines["warbridgeroad"] += [(bx - 32, bz), (bx - 16, bz), (bx, bz), (bx + 16, bz), (bx + 32, bz), (bx + 48, bz)]
    walk("keeproad", (bx + 48, bz), (1420, 3380), (1510, 3496), (1600, 3540), (1695, 3566), (1775, 3548), (1816, 3492), (1802, 3430), (1745, 3388)); walk("spears", (735, 3230), (590, 3340), (566, 3404)); walk("bluecamp", (566, 3404), (470, 3400), (366, 3398), (292, 3318))
    walk("poppyway", (292, 3318), (340, 3400), (350, 3730), (490, 3770), (640, 3796), (900, 3900)); walk("beaconway", (350, 3730), (270, 3770), (236, 3850), (268, 3930), (326, 3962)); walk("tunnel", (1510, 3496), (1540, 3430), (1574, 3402)); walk("quarryway", (1695, 3566), (1760, 3740), (1850, 3836))
    walk("lostway", (1330, 3318), (1420, 3160), (1500, 3036)); walk("graveway", (1510, 3496), (1370, 3700), (1392, 3912))
    for name in list(lines)[1:]:          # 갈라지는 길의 첫 점을 먼저 난 길 위에 붙인다
        start, best = np.array(lines[name][0]), (1e9, None)
        for other in list(lines)[:list(lines).index(name)]:
            q = np.array(lines[other]); a, v = q[:-1], np.diff(q, axis=0); t = np.clip(((start - a) * v).sum(1) / np.maximum((v * v).sum(1), 1e-6), 0, 1); on = a + v * t[:, None]; f_ = np.hypot(*(on - start).T)
            if f_.min() < best[0]: best = (f_.min(), on[f_.argmin()])
        if .5 < best[0] < 60: lines[name] = [tuple(best[1])] + lines[name][1 if best[0] < 12 else 0:]
    m = (Z > join_[2] - 1) & (np.hypot(X - 710, Z - 2760) < 130); near = np.where(m, 1e9, near)          # 옛 길의 끝(z 2640~2870)은 새 길이 대신한다
    H, near, ways = WD.grade(H, near, level, X, Z, lines, {"warbridgeroad": [(BRIDGE, DECK, 22, 36)]}, np.zeros((1, 1)))
    for sgn in (-1, 1):          # 다리로 오르는 흙길: 둑을 쌓아 다리의 높이에 맞춘다
        a, b = bx + sgn * 62, bx + sgn * 20; t_ = np.clip((X - a) / (b - a), 0, 1); foot = float(H[int(bz - Z0), int(a - BX)]); up_ = foot + (DECK - .06 - foot) * smooth(0, .92, t_); w_ = smooth(15, 3.8, np.abs(Z - bz) + 1.2 * fbm(X * .1, Z * .1, 951, 2)) * ((X - a) * -sgn > 0) * ((X - b) * -sgn < 0); H = H + (np.maximum(H, up_) - H) * w_
    v = ways["way_warbridgeroad"]; m = np.abs(v[:, 0] - bx) < 62; v[m, 1] = np.maximum(nd.map_coordinates(H, [v[m, 2] - Z0, v[m, 0] - BX], order=1), np.where(np.abs(v[m, 0] - bx) < 23, DECK, -99))
    H[:8] = now[Z0 - NZ:Z0 - NZ + 8]; keep = (k > .999) & (near > 9) & (Z < OLD - 26); keep &= nd.binary_erosion(keep, iterations=3); H = np.where(keep & (was < 900), was, H)
    np.savez_compressed(f"{OUT}/war.npz", H=H.astype(np.float32), near=near.astype(np.float32), level=level.astype(np.float32), seam=s.astype(np.float32), battle=battle.astype(np.float32), **waters, **ways)
    np.save(f"{OUT}/all_H.npy", np.vstack([now[:Z0 - NZ], H]).astype(np.float32))
    print("높이", H.min().round(1), H.max().round(1), {k_: round(float(H[int(p[1] - Z0), int(p[0] - BX)]), 1) for k_, p in {**SPOT, "town": TOWN}.items()})
    for k_, v in ways.items(): print(k_, len(v) // 2, "m", v[:, 1].min().round(1), v[:, 1].max().round(1), "기울기", np.abs(np.diff(v[:, 1]) / .5).max().round(2))
    for k_, v in waters.items(): print(k_, "내려가나", bool((np.diff(v[:, 1]) <= 1e-6).all()), v[0].round(1), v[-1].round(1))
    N_.show(H, near, level, "war", np.array([176, 172, 120.]) * np.ones(H.shape + (1,)))


if __name__ == "__main__":
    globals()[sys.argv[1]]()
