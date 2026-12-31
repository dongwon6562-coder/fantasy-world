"""아우렌펠트의 북쪽을 1,040m 더 넓혀 눈 덮인 산지를 만든다(0.1.62). wide.py와 wide_sow.py가 먼저다.

gv python north.py land      높이, 두 강과 큰 폭포, 하늘 호수, 개울, 길 → OUT/whole.npz
산등성이와 강이 흐르는 줄만 정해 두고 골짜기는 물이 깎게 한다(carve.py). z -600의 아래쪽은 wide.npz 그대로다.
배치는 north_concept.py의 지도와 같다. 그림과 심는 일은 north_sow.py가 한다.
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

NZ, SEAM, OLD = -1810, -600, -770        # 새 땅의 북쪽 끝, 옛 땅과 맞물리는 데, 옛 땅의 북쪽 끝
SOUTH = 1310
DEEP = SOUTH - NZ
# 물길: (x, z, 물의 높이). 위에서 아래로
FEED = [(1066, -1800, 124.), (1060, -1760, 112.), (1036, -1670, 91.), (1010, -1580, 73.), (1052, -1480, 61.), (1112, -1400, 51.), (1146, -1330, 43.4), (1160, -1300, 42.6)]
AURE = [(1206, -1180, 42.5), (1214, -1140, 42.0), (1238, -1090, 40.4), (1252, -1040, 39.2), (1260, -1012, 38.4), (1262, -1004, 14.2), (1272, -978, 13.8), (1292, -930, 13.2), (1312, -870, 12.4), (1312, -820, 11.2), (1302, -780, 10.3), (1296, -760, 10.0)]
HEADN = [(332, -1640, 120.), (322, -1580, 108.), (300, -1500, 90.), (332, -1400, 74.), (396, -1300, 63.), (436, -1190, 55.), (416, -1090, 48.), (352, -980, 41.), (302, -880, 35.6), (287, -790, 32.94), (289, -770, 32.6)]
FALL = (1261, -1008)
TARN = [(1180, -1230, 74), (1130, -1270, 52), (1210, -1180, 40)]
TARNW = 42.5
MINE, ALP = (490, -1136), (1640, -1186)
SPOT = dict(silver=(296, -1330), fort=(806, -1300), stones=(1950, -1430), wolf=(985, -935), ibex=(1560, -1530), tower=(640, -1560), sway=(1284, -950), kpass=(878, -1740))
BR = (435, -1160)                         # 광산 마을 앞의 돌다리
# 장소마다 [조각, x, z, 앞이 바라보는 쪽(0은 남쪽)]. 게임은 plan.json의 laid에서 읽는다
NORTH_LAID = {
    "minetown": [MINE, [["minehigh", 449, -1116, 1.15], ["minehouse", 455, -1133, .75], ["minehouse", 465, -1158, .05], ["minehigh", 481, -1157, .75], ["smelter", 451, -1173, .7], ["minehouse", 490, -1174, .5], ["headframe", 471, -1181, .35], ["orecart", 467, -1170, .5],
                        ["barn", 489, -1194, .9], ["minehouse", 521, -1164, -2.3], ["minehigh", 513, -1193, 1.1], ["minehouse", 524, -1210, .8], ["minehouse", 545, -1187, -1.0], ["store", 445, -1101, 1.2], ["store", 462, -1187, .4],
                        ["well", 490, -1134, .3], ["trough", 495, -1138, .9], ["wagon", 478, -1108, .6], ["blocks", 457, -1181, .4], ["barrels", 460, -1176, 1.2], ["blocks", 479, -1174, 1.7], ["orecart", 463, -1163.5, .2], ["barrels", 489, -1150, .8], ["wagon", 507, -1181, .7], ["barrels", 455.5, -1109, 1.2], ["cart", 474, -1146, 1.9], ["shrine", 497, -1146, -.8]]],
    "alpvillage": [ALP, [["chalethigh", 1617, -1161, 1.4], ["chalet", 1616, -1141, 1.5], ["chalet", 1615, -1122, 1.45], ["chalethigh", 1652, -1150, -1.35], ["chalet", 1651, -1131, -1.5], ["barn", 1693, -1155, 2.95], ["chalet", 1674, -1154, 3.05], ["chalethigh", 1671, -1184, .1], ["chalet", 1693, -1188, .15],
                          ["cheesehut", 1650, -1113, -1.5], ["cheesehut", 1613, -1178, 1.1], ["fold", 1671, -1131, .3], ["well", 1644, -1172, .4], ["trough", 1627, -1172, 1.5], ["shrine", 1646, -1188, .2], ["wagon", 1642, -1123, .3], ["barrels", 1624, -1153, 1.4], ["barrels", 1645, -1143, -1.4], ["fold", 1597, -1148, 1.5], ["wagon", 1682, -1163, 1.9], ["barrels", 1662, -1176, .3], ["cart", 1660, -1160, .8]]],
    "sway": [SPOT["sway"], [["sway", SPOT["sway"][0], SPOT["sway"][1], 0.]]],
    "northbridge": [BR, [["arch", BR[0], BR[1], 0.]]],
    "silver": [SPOT["silver"], [["adit", 290, -1337, .75], ["orecart", 303, -1326, .9], ["hut", 280, -1322, 1.5], ["cart", 291, -1318, 2.2]]],
    "fort": [SPOT["fort"], [["fort", 848, -1323, -1.5708], ["keep", 855, -1331, -1.5708]]],
    "stones": [SPOT["stones"], [["henge", 1953, -1449, .2]]],
    "tower": [SPOT["tower"], [["spire", 641, -1571, 0.]]],
    "den": [SPOT["wolf"], [["den", 986, -919, 3.05]]],
    "kpass": [SPOT["kpass"], [["passcairn", 870, -1733, .4], ["border", 884, -1744, .6], ["border", 875, -1748, .6], ["wagon", 871, -1722, .9]]],
}
NPAD = {"minehigh": 6.5, "minehouse": 6, "smelter": 6, "headframe": 7, "store": 4, "barn": 8, "chalethigh": 7.5, "chalet": 6.5, "cheesehut": 4.5, "hut": 4, "fort": 23, "henge": 11, "spire": 6, "den": 6, "wagon": 2.5, "passcairn": 2.5, "border": 2}
NFRONT = {"minehigh": 4, "minehouse": 3.6, "smelter": 4.5, "store": 2.5, "barn": 5, "chalethigh": 6.6, "chalet": 5.6, "cheesehut": 3, "spire": 4, "hut": 2.5}
NORTH_HOMES = [(x, z, yaw, NFRONT[k], NPAD[k] + 2) for _, q in NORTH_LAID.values() for k, x, z, yaw in q if k in NFRONT]
# 텃밭과 풀밭의 울타리(가운데, 반폭, 반길이, 도는 각), 집 둘레의 나무(자리, 크기), 건초 더미
NORTH_PENS = [(1700, -1129, 17, 12, .15), (1590, -1118, 14, 17, .1), (1600, -1200, 15, 10, .35), (1668, -1206, 13, 8, .1), (472, -1206, 11, 7, .3), (533, -1172, 5, 6, .2), (441, -1086, 6, 6, .3), (1629, -1093, 9, 7, 0.)]
NORTH_SHADE = [(1626, -1170, .62), (1606, -1150, .8), (1661, -1144, .7), (1683, -1180, .75), (1623, -1131, .6), (1660, -1121, .8), (1604, -1130, .85), (1682, -1147, .7), (1655, -1194, .6), (1704, -1168, .8), (443, -1123, .8), (459, -1124, .6), (473, -1169, .55), (498, -1184, .7), (532, -1201, .8), (516, -1152, .7), (457, -1195, .8), (505, -1205, .75), (537, -1156, .8)]
NORTH_RICKS = [(1690, -1125, .9), (1706, -1133, 1.1), (1586, -1112, 1.), (1594, -1125, .85), (1597, -1202, 1.), (1665, -1208, .9), (470, -1207, .9), (1632, -1094, .8)]
DECK = 41.0                               # 흔들다리의 높이


def tarn(x, z):
    return np.min([np.hypot(x - a, z - c) - r for a, c, r in TARN], 0) + 22 * fbm(x * .014, z * .014, 806, 3)


def cut(H, x, z, line, half, depth, mid, bank):
    """물길을 판다. line은 (x, z, 물높이), bank는 점마다 둑의 가파르기(곧은, 굽은)"""
    q = np.array(line, float); p = curve([tuple(v) for v in q[:, :2]])
    k = [int(np.hypot(*(p - v[:2]).T).argmin()) for v in q]
    at = lambda v: np.interp(np.arange(len(p)), k, v)
    lev = at(q[:, 2]); a, b = at(np.array(bank)[:, 0]), at(np.array(bank)[:, 1])
    d, i = cKDTree(p).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=170, workers=-1)
    i = np.minimum(i, len(p) - 1).reshape(x.shape); d = d.reshape(x.shape)
    rough = 1 + .9 * fbm(x * .018, z * .018, 831, 3)
    y, a, b = nd.gaussian_filter(lev[i], .6), nd.gaussian_filter(a[i], 9) * rough, nd.gaussian_filter(b[i], 9) * rough
    e = d + (.8 if half < 7 else 1.5) * mid
    bed = y - depth * (1 - smooth(half * .3, half, e)) + smooth(half * .8, half + 1.6, e) * .7
    side = np.where(np.isfinite(d), bed + a * np.maximum(e - half, 0) + b * np.maximum(e - half - 5, 0) ** 2, 1e6)
    t = np.clip(.5 + (side - H) / 7, 0, 1)          # 모난 데 없이 만난다
    out = np.where(np.isfinite(d), side * (1 - t) + H * t - 3.5 * t * (1 - t), H)
    out = np.where(e < half + 1.6, bed, out)
    fill = np.where(np.isfinite(d), np.minimum(bed + .05 * np.maximum(e - half, 0), y + .9), -1e6)
    out = np.maximum(out, np.where(e < half + 12, fill, -1e6) - 40 * smooth(half + 8, half + 12, e))
    return out, np.where(e < half + 1.4, y, np.nan), np.column_stack([p[:, 0], lev, p[:, 1]])


def raise_(x, z):
    """깎이기 전에 솟는 정도"""
    n = fbm(x * .004, z * .004, 811, 4); wx, wz = x + 80 * n, z + 80 * fbm(x * .004, z * .004, 812, 4)
    r = lambda *l, w: bell(far(list(l), wx, wz), w)
    west = r((40, -760), (90, -1000), (120, -1250), (90, -1500), (160, -1800), w=150)
    mid = r((620, -800), (700, -1040), (820, -1290), (760, -1480), (640, -1700), w=125)
    crest = r((160, -1800), (460, -1720), (700, -1760), (820, -1800), w=170) + r((1040, -1840), (1240, -1720), (1500, -1660), (1800, -1720), (2140, -1700), w=165)
    horn = r((1240, -1720), (1300, -1560), (1360, -1400), (1400, -1260), w=95)
    east = r((2160, -760), (2120, -1050), (2160, -1400), (2140, -1700), w=170)
    moor = r((1500, -820), (1580, -1000), (1700, -1120), (1840, -1260), (1930, -1430), w=150)
    up = (.24 + .16 * n + 1.0 * west + .74 * mid + 1.75 * crest + .95 * horn + 1.15 * east + .50 * moor) * (.30 + .10 * fbm(x * .016, z * .016, 813, 3))
    up *= 1 - .75 * r((1000, -1480), (930, -1600), (880, -1700), (870, -1830), w=70)          # 카르둔으로 넘어가는 안부
    return np.maximum(up * smooth(SEAM + 10, SEAM - 260, z) + .10, .02)


def land():
    old = dict(np.load(f"{OUT}/wide.npz"))
    x, z = np.meshgrid(np.arange(BX - 160, BX + BW + 161, C, float), np.arange(NZ - 160, SEAM + 1, C, float))
    up, lake = raise_(x, z), tarn(x, z)
    H, fixed = 20 + 34 * up, np.zeros(x.shape, np.uint8)
    for l in (FEED, AURE, HEADN):
        q = np.array(l); p = curve([tuple(v) for v in q[:, :2]]); k = [int(np.hypot(*(p - v[:2]).T).argmin()) for v in q]; y = np.interp(np.arange(len(p)), k, q[:, 2])
        d, i = (v.reshape(x.shape) for v in cKDTree(p).query(np.stack([x.ravel(), z.ravel()], -1))); m = d < C * .8
        H[m] = y[i[m]]; fixed[m] = 1
    m = lake < 0; H[m] = TARNW; fixed[m] = 1
    H8, area, rec = carve(H, up, fixed, .0030, 170, 1.0, float(C), .5, .03)
    X, Z = np.meshgrid(np.arange(BX, BX + BW + 1, 1.), np.arange(NZ, SEAM + 1, 1.))
    ro = OLD - NZ                          # 새 줄 가운데 옛 땅이 시작하는 줄
    H = nd.map_coordinates(H8, [(Z - z[0, 0]) / C, (X - x[0, 0]) / C], order=3, mode="nearest")
    mid, low = fbm(X * .02, Z * .02, 802, 3), fbm(X * .07, Z * .07, 803, 3)
    dl = tarn(X, Z)
    lines_ = [np.array(l)[:, :2] for l in (FEED, AURE, HEADN)]
    away = np.minimum(np.min([far([tuple(v) for v in l], X, Z) for l in lines_], 0), np.maximum(dl, 0))
    rise = smooth(6, 50, away)
    H += (2.6 * mid + 3.4 * fbm(X * .010, Z * .010, 814, 3) + .5 * low) * rise
    # 높은 데는 날카롭다: 등성이에 바위 이랑이 선다
    comb = 1 - np.abs(fbm(X * .014, Z * .014, 815, 5)) * 2.3
    H += smooth(46, 100, H) * (13 * np.clip(1 - np.abs(fbm(X * .008, Z * .008, 819, 4)) * 2.4, 0, 1) ** 1.4 - 4) * rise
    H += smooth(95, 190, H) * (26 * np.clip(comb, 0, 1) ** 1.5 - 8) * rise
    # 폭포 둘레의 높은 대지와 그 밑의 골짜기
    g_ = smooth(120, 40, np.hypot((X - 1276) * 1.0, (Z + 962) / 1.15)) * smooth(-1012, -996, Z + 3 * low)
    H = np.maximum(H, (DECK + .6 + 3 * mid + .7 * low) * g_ + H * (1 - g_))
    # 가파른 데에는 바위 턱이 드러난다
    gz, gx = np.gradient(nd.gaussian_filter(H, 5)); tilt = np.hypot(gx, gz)
    crag = smooth(.42, .75, tilt) * smooth(.0, .28, fbm(X * .017 + 9, Z * .017, 816, 3) + .15)
    q = (H + 1.8 * mid) / 4.2; f = q - np.floor(q)
    H += np.clip(crag, 0, 1) * 4.2 * (smooth(.30, .70, f) - f) * .85
    laid = R.rain(H, 360000, 19)
    H += .85 * (nd.gaussian_filter(H, 2.0) - H) + .12 * fbm(X * .16, Z * .16, 817, 2)
    # 땅의 끝은 먼 산과, 남쪽은 옛 땅과 이어진다
    edge = np.minimum.reduce([X - BX, BX + BW - X, Z - NZ]) + 22 * mid
    w = smooth(110, 4, edge) * rise
    H = H * (1 - w) + (M.far_height(X, Z) + M.worn(X, Z)) * w
    top = old["H"].astype(float)
    was = np.pad(top[:SEAM - OLD + 1], ((ro, 0), (0, 0)), mode="edge")
    k = smooth(-746, -625, Z + 34 * fbm(X * .009, Z * .009, 818, 3))
    H = H * (1 - k) + was * k

    whole = lambda a, v=np.nan: np.vstack([np.full((ro, BW + 1), v, a.dtype), a])
    level, near = whole(old["level"]).astype(float), whole(old["near"], 1e9).astype(float)
    lv = level[:len(Z)]
    waters = {k_: v for k_, v in old.items() if k_.startswith("water_")}
    ways = {k_: v for k_, v in old.items() if k_.startswith("way_")}

    def bank(l, a, b, more=()):
        out = np.array([[a, b]] * len(l), float)
        for i, v in more:
            out[i] = v
        return out
    gorge = [(3, (.5, .02)), (4, (.7, .03)), (5, (2.4, .06)), (6, (2.0, .05)), (7, (1.5, .04)), (8, (.8, .025)), (9, (.45, .015))]
    go = []
    for l, k_ in ((AURE, "water_auren"), (HEADN, "water_head")):
        o = old[k_]; o = o[(o[:, 2] > l[-1][1] + 14) & (o[:, 2] < SEAM - 6)][::36]
        go.append(l + [(float(a), float(c), min(float(b_), l[-1][2] - .05)) for a, b_, c in o])
    AU, HE = go
    for name, l, half, deep, bk in (("feed", FEED, 4.6, 1.0, bank(FEED, .45, .018)), ("auren", AU, 9., 1.7, bank(AU, .24, .010, gorge)), ("head", HE, 4.2, 1.1, bank(HE, .34, .014))):
        D, w, p = cut(H, X, Z, l, half, deep, mid, bk)
        q = smooth(SEAM - 4, SEAM - 40, Z)
        H = D * q + H * (1 - q)
        lv[:] = np.where(np.isnan(lv) & ~np.isnan(w) & (Z < SEAM - 10), w, lv)
        if name == "feed":
            waters["water_feed"] = p
        else:
            o = old["water_" + name]; j = int(np.hypot(o[:, 0] - p[-1, 0], o[:, 2] - p[-1, 2]).argmin())
            waters["water_" + name] = np.vstack([p, o[j + 1:]])
            print(name, "이음", p[-1].round(2), o[j].round(2))
    # 협곡의 벼랑: 켜켜이 쌓인 바위 턱과 세로로 튀어나온 바위 기둥
    b_ = (slice(int(-1080 - NZ), int(-850 - NZ)), slice(int(1130 - BX), int(1420 - BX)))
    h, xx, zz = H[b_], X[b_], Z[b_]; dw = far([tuple(v[:2]) for v in AURE], xx, zz)
    gz, gx = np.gradient(nd.gaussian_filter(h, 2.5)); w = smooth(.55, 1.0, np.hypot(gx, gz)) * smooth(11, 17, dw + 2 * mid[b_]) * smooth(0, 14, np.minimum.reduce([zz + 1080, -850 - zz]))
    f1_, f2_ = fbm(xx * .055, zz * .055, 861, 4), fbm(xx * .16, zz * .16, 862, 3)
    rib = np.clip(1 - np.abs(f1_) * 2.6, 0, 1); q = (h + 5 * f1_ + 1.5 * f2_) / 5.6; f = q - np.floor(q)
    H[b_] = h + w * (5.6 * (smooth(.34, .66, f) - f) + 5.5 * (rib - .45) + 1.6 * f2_)
    # 폭포 밑의 웅덩이와 떨어지는 벽
    d = np.hypot(X - 1265, Z + 990) + 2.5 * mid
    H = np.where(d < 17, np.minimum(H, 14.0 - 3.2 * smooth(17, 6, d)), H); lv[:] = np.where((d < 16) & np.isnan(lv), 14.0, lv)
    # 하늘 호수
    bed = TARNW - .25 - 5 * smooth(0, -40, dl); shore = TARNW + .15 + .16 * np.maximum(dl, 0) + .012 * np.maximum(dl - 10, 0) ** 2
    H = np.where(dl < 0, np.minimum(H, bed), np.where(dl < 60, np.minimum(H, shore), H))
    H = np.where((dl >= 0) & (dl < 8) & np.isnan(lv), np.maximum(H, TARNW + .12 + .03 * dl), H)
    lv[:] = np.where(dl < 3, TARNW, lv)

    # 개울
    flat = lambda a: a.ravel()
    wet8 = (lake < 0) | (fixed > 0)
    nxt = {int(i): int(flat(rec)[i]) for i in np.flatnonzero((flat(area) > 34000) & (flat(fixed) == 0) & (flat(z) < SEAM - 20))}
    heads = [i for i in nxt if i not in set(nxt.values())]; chains, seen = [], set()
    for h in sorted(heads, key=lambda i: -flat(H8)[i]):
        q = [h]
        while q[-1] in nxt and q[-1] not in seen:
            seen.add(q[-1]); q.append(nxt[q[-1]])
        chains.append(q)
    inside = lambda i: min(flat(x)[i] - BX, BX + BW - flat(x)[i], flat(z)[i] - NZ) > 120
    chains = [q[next((k_ for k_, i in enumerate(q) if inside(i)), len(q)):] for q in chains]
    ends, ok = set(np.flatnonzero(flat(wet8))), []
    for q in sorted((q for q in chains if len(q) > 14), key=lambda q: -len(q)):
        if q[-1] in ends or any(q[-1] in o for o in ok):
            ok.append(q)
    print("개울", len(ok), [len(q) for q in ok])
    grid_ = lambda A, p: nd.map_coordinates(A, [p[:, 1] - NZ, p[:, 0] - BX], order=1, mode="nearest")
    for n_, q in enumerate(ok[:14]):
        q = np.array(q); p = np.stack([flat(x)[q], flat(z)[q]], -1); m_ = nd.gaussian_filter1d(p, 2.2, axis=0, mode="nearest"); m_[0], m_[-1] = p[0], p[-1]
        t = np.arange(len(p)); soft = np.minimum(1, np.minimum(t, t[::-1]) / 4)
        m_ += np.stack([np.sin(t * .9 + n_), np.cos(t * .75 + 2 * n_)], -1) * (3. * soft)[:, None]
        pts = m_[::3]; pts = np.vstack([pts, m_[-1:]]) if len(m_) % 3 != 1 else pts
        y = grid_(nd.gaussian_filter(H, 2.5), pts) - .5
        near_ = np.hypot(X[::4, ::4] - pts[-1, 0], Z[::4, ::4] - pts[-1, 1]) < 24
        got = lv[::4, ::4][near_]; fin = np.nanmin(got) if np.isfinite(got).any() else y[-1]
        y = np.maximum(np.minimum.accumulate(y), fin + .02 * np.arange(len(y))[::-1]); y[-1] = fin
        y = np.maximum.accumulate(y[::-1])[::-1]
        half = float(np.clip(1.0 + (flat(area)[q[-2]] / 30000) ** .5 * .30, 1.3, 2.3))
        l = [(a, b, c) for (a, b), c in zip(pts, y)]
        D, w, line = cut(H, X, Z, l, half, .5, mid * .7, bank(l, .22, .012))
        hold = np.maximum(smooth(6, -2, dl), k)
        D = np.where(nd.binary_dilation(~np.isnan(lv), iterations=3), np.minimum(D, H), D)          # 강바닥을 돋우지 않는다
        H = D * (1 - hold) + H * hold
        lv[:] = np.where(np.isnan(lv) & ~np.isnan(w) & (hold < .5), w, lv)
        waters[f"water_beck{n_}"] = line

    # 온 땅으로 합친다
    B_ = np.vstack([H, top[SEAM - OLD + 1:]])
    region.BZ = WD.BZ = NZ                 # 여기부터 모든 격자는 새 북쪽 끝에서 시작한다
    XX, ZZ = np.meshgrid(np.arange(BX, BX + BW + 1, 1.), np.arange(NZ, SOUTH + 1, 1.))
    H = B_; n = len(Z)
    st = 4
    hh, wet = H[:n:st, ::st], (~np.isnan(level) & (H < np.nan_to_num(level) + .3))[:n:st, ::st]
    xs, zs = XX[:n:st, ::st], ZZ[:n:st, ::st]
    slope = np.hypot(*np.gradient(nd.gaussian_filter(hh, 1.6), st)); dry = nd.distance_transform_edt(~wet) * st
    big = np.min([far([tuple(v) for v in l], xs, zs) for l in lines_] + [np.maximum(dl[::st, ::st], 0) + 5], 0) < 12
    cost = 1 + .8 * np.abs(fbm(xs * .02, zs * .02, 715, 3) * 3) + (slope * 7) ** 2 + 4 * (dry < 7) + 120 * big
    P = lambda p: (int(round((p[1] - NZ) / st)), int(round((p[0] - BX) / st)))
    r_, c_ = P(SPOT["sway"]); cost[r_ - 1:r_ + 2, c_ - 6:c_ + 7] = .2
    r_, c_ = P(BR); cost[r_ - 1:r_ + 2, c_ - 4:c_ + 5] = .2
    used, lines = np.ones(cost.shape), {}

    def walk(name, *stops):
        line = []
        for a, c in zip(stops, stops[1:]):
            path = np.array(route_through_array(cost * used, P(a), P(c), fully_connected=True, geometric=True)[0]); line.append(path if not line else path[1:]); used[path[:, 0], path[:, 1]] = .35
        q = np.concatenate(line).astype(float); s = nd.gaussian_filter1d(q, 4, axis=0, mode="nearest"); s[0], s[-1] = q[0], q[-1]
        s = s[np.unique(np.r_[np.arange(0, len(s), max(1, min(7, len(s) // 5))), len(s) - 1])]
        lines[name] = [(BX + v[1] * st, NZ + v[0] * st) for v in s]
    e0, e1 = SPOT["sway"][0] - 23, SPOT["sway"][0] + 23; zs_ = SPOT["sway"][1]
    walk("mineroad", (640, -604), MINE); lines["mineroad"].insert(0, (640, -556))
    walk("alproad", (1512, -604), ALP); lines["alproad"].insert(0, (1508, -554))
    walk("highroad", MINE, (806, -1236), (1060, -1080), (e0, zs_)); walk("overroad", (e1, zs_), (1420, -1060), ALP)
    lines["highroad"] += [(SPOT["sway"][0], zs_), (e1, zs_)]
    walk("passroad", (1040, -1090), (1010, -1500), SPOT["kpass"])
    walk("silver", MINE, (BR[0] + 14, BR[1]), (BR[0] - 14, BR[1]), SPOT["silver"]); walk("fort", (806, -1236), SPOT["fort"]); walk("tower", SPOT["fort"], SPOT["tower"]); walk("stones", ALP, SPOT["stones"]); walk("ibex", ALP, SPOT["ibex"]); walk("wolf", (1040, -1090), SPOT["wolf"]); walk("tarn", (1068, -1186), (1102, -1198))
    for name in ("passroad", "silver", "fort", "tower", "stones", "ibex", "wolf", "tarn"):          # 갈라지는 길의 첫 점을 큰길 위에 붙인다
        start, best = np.array(lines[name][0]), (1e9, None)
        for other in ("mineroad", "alproad", "highroad", "overroad", "passroad", "fort"):
            if other == name:
                continue
            q = np.array(lines[other]); a, v = q[:-1], np.diff(q, axis=0); t = np.clip(((start - a) * v).sum(1) / np.maximum((v * v).sum(1), 1e-6), 0, 1); on = a + v * t[:, None]; f_ = np.hypot(*(on - start).T)
            if f_.min() < best[0]:
                best = (f_.min(), on[f_.argmin()])
        if best[0] > 1:
            lines[name] = [tuple(best[1])] + lines[name][1 if best[0] < 12 else 0:]
    keep = np.zeros((1, 1))
    w_ = waters["water_head"]; j = np.hypot(w_[:, 0] - BR[0], w_[:, 2] - BR[1]).argmin(); BRY = float(w_[j, 1]) + 2.7; print('돌다리', w_[j].round(2))
    H, near, more = WD.grade(H, near, level, XX, ZZ, lines, {"highroad": [((SPOT["sway"][0], zs_), DECK, 25, 40)], "overroad": [((e1, zs_), DECK, 5, 10)], "silver": [(BR, BRY, 9, 24)]}, keep)
    ways.update(more)
    for at_, r in ((MINE, 54), (ALP, 56)):
        s_ = (slice(int(at_[1] - NZ - 100), int(at_[1] - NZ + 100)), slice(int(at_[0] - BX - 100), int(at_[0] - BX + 100)))
        d = np.hypot(XX[s_] - at_[0], ZZ[s_] - at_[1]); dr = nd.distance_transform_edt(np.isnan(level[s_]))
        w = smooth(r * 1.5, r * .6, d) * .75 * smooth(1.5, 7, near[s_]) * smooth(5, 18, dr); H[s_] = H[s_] * (1 - w) + nd.gaussian_filter(H, 0)[s_] * 0 + nd.gaussian_filter(H[s_], 13, mode="nearest") * w
    # 흔들다리와 그 밑에는 길이 없다
    e_ = (np.abs(XX - SPOT["sway"][0]) < 22.6) & (np.abs(ZZ - zs_) < 9); near[e_] = np.maximum(near[e_], 22.6 - np.abs(XX[e_] - SPOT["sway"][0]) + 1.2)
    # 갱도가 뚫린 언덕
    ax, az, ay = [q for q in NORTH_LAID["silver"][1] if q[0] == "adit"][0][1:4]
    u_, v_ = (XX - ax) * np.cos(ay) - (ZZ - az) * np.sin(ay), -((XX - ax) * np.sin(ay) + (ZZ - az) * np.cos(ay))
    s_ = np.maximum(smooth(5.6, 15, v_), smooth(-1.5, 9, v_) * smooth(2.6, 8, np.abs(u_))) * np.exp(-(u_ / 21) ** 2) * np.exp(-(np.maximum(v_ - 18, 0) / 20) ** 2)
    n_ = fbm(XX[:n] * .05, ZZ[:n] * .05, 863, 3); y0 = H[int(round(az - NZ)), int(round(ax - BX))]
    H[:n] += (13 + 5 * n_) * s_[:n] * smooth(2, 7, near[:n]); q = (np.abs(u_) < 2.5) & (v_ > -2) & (v_ < 6.2); H[q] = y0
    for _, some in NORTH_LAID.values():          # 집터를 고른다
        for k_, hx, hz, _yaw in some:
            r = NPAD.get(k_)
            if not r:
                continue
            m_ = (slice(int(hz - NZ - 3 * r), int(hz - NZ + 3 * r) + 1), slice(int(hx - BX - 3 * r), int(hx - BX + 3 * r) + 1))
            d = np.hypot(XX[m_] - hx, ZZ[m_] - hz) + 1.2 * fbm(XX[m_] * .11, ZZ[m_] * .11, 864, 2); h = H[m_]
            H[m_] = h + (np.median(h[d < r * .8]) - h) * smooth(r * 1.9, r * .9, d) * smooth(.3, 2.5, near[m_]) * smooth(.5, 3, nd.distance_transform_edt(np.isnan(level[m_])))
    laid_ = whole(old["laid"], 0); laid_[:ro] = laid[:ro]
    np.savez_compressed(f"{OUT}/whole.npz", H=H.astype(np.float32), near=near.astype(np.float32), laid=laid_.astype(np.float32), level=level.astype(np.float32), **waters, **ways)
    q = H[:ro]
    print("높이", q.min().round(1), np.percentile(q, [10, 50, 90]).round(), q.max().round(1), {k_: round(float(H[int(p[1] - NZ), int(p[0] - BX)]), 1) for k_, p in dict(SPOT, mine=MINE, alp=ALP).items()})
    for k_, v in more.items():
        print(k_, len(v) // 2, "m", v[:, 1].min().round(1), v[:, 1].max().round(1), "기울기", np.abs(np.diff(v[:, 1]) / .5).max().round(2))
    show(H[:n], near[:n], level[:n])


def show(H, near, level, name="north", c=None):
    from PIL import Image
    s1, s2 = np.gradient(nd.gaussian_filter(H, 1.2)), np.gradient(nd.gaussian_filter(H, 10))
    sh = np.clip(1 - (s1[0] + s1[1]) * .5 - (s2[0] + s2[1]) * .5, .3, 1.5)[..., None]
    c = np.array([176, 172, 120.]) * np.ones(H.shape + (1,)) if c is None else c
    c = np.where((np.hypot(*s1) > .8)[..., None], [140, 130, 120], c); c = np.where((H > 146)[..., None], [226, 230, 238], c)
    c = np.where((near < 1.2)[..., None], [230, 180, 110], c) * sh
    c = np.where((~np.isnan(level) & (H < np.nan_to_num(level)))[..., None], [70, 120, 165], c)
    Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(f"{OUT}/{name}.jpg", quality=90)


if __name__ == "__main__":
    globals()[sys.argv[1]]()
