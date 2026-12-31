"""아우렌펠트를 남쪽으로 두 배 넓히고, 이미 있던 땅의 언덕을 물이 깎은 모양으로 다시 짠다. broad.py가 먼저다.

gv python wide.py land      높이, 강, 호수, 개울, 길 → OUT/wide.npz
마을, 길, 다리, 밭처럼 사람이 지은 데와 그 둘레는 broad.npz의 높이를 그대로 쓴다. 나머지는 솟는 정도만 정해 두고 물이 골짜기를 깎게 한다(south_concept.py의 carve).
"""
import sys

from scipy import ndimage as nd
from scipy.spatial import cKDTree
from skimage.graph import route_through_array

import region
from region import *          # noqa: F403
import broad as B0
import relief as R
from carve import carve

SOUTH = 1310                             # 넓힌 땅의 남쪽 끝
DEEP = SOUTH - BZ
MARGIN = 40
RIV = [(1190, 210), (1176, 290), (1142, 352), (1160, 418), (1118, 476), (1070, 520), (1040, 572)]
OUTF = [(960, 724), (928, 776), (952, 838), (1012, 880), (1022, 948), (968, 1006), (912, 1058), (926, 1130), (978, 1190), (952, 1250), (930, 1312), (928, 1330)]
MERE = [(1040, 560, 74), (985, 610, 104), (925, 650, 92), (1000, 680, 66), (880, 700, 52), (1075, 612, 50)]          # 거울처럼 넓은 호수: 겹친 동그라미들
MERE_WATER = -2.3
ISLE = (1002, 622, 24)
SEE, VINE = (786, 640), (1520, 706)      # 호숫가 마을, 포도 언덕 마을
SPOT = dict(deer=(392, 560), boar=(1836, 560), char=(560, 800), cave=(330, 960), tomb=(1930, 940), mill=(1002, 902), spring=(1720, 1130), bandit=(1290, 1110), pass_=(790, 1296))
BRIDGE = (936, 796)
# 남쪽의 장소마다 [조각, x, z, 앞이 바라보는 쪽(0은 남쪽)]. 집은 터를 고르고(PAD), 게임은 plan.json의 laid에서 읽는다
SOUTH_LAID = {
    "lakeside": [SEE, [["lakehigh", 767, 634, 1.45], ["lakehouse", 762, 607, 1.3], ["lakehouse", 782, 674, 1.2], ["cottage", 748, 578, 1.35], ["lakehouse", 747, 648, 1.55], ["barn", 736, 622, 1.45], ["store", 753, 664, 1.3], ["cottage", 790, 706, 1.3],
                       ["lakehigh", 803, 618, -1.45], ["lakehouse", 808, 645, -1.35], ["smokehouse", 808, 662, -1.2], ["lakehouse", 809, 566, -1.3], ["cottage", 797, 588, -1.4], ["store", 817, 604, -1.0],
                       ["well", 786, 650, .4], ["wagon", 776, 655, .3], ["cart", 795, 662, 2.0], ["netrack", 815, 632, 1.5], ["netrack", 811, 677, 1.2], ["netrack", 823, 595, 1.4], ["shrine", 794, 634, -1.2], ["trough", 779, 622, 1.4]]],
    "vinehill": [VINE, [["stonehigh", 1501, 684, .45], ["stonehouse", 1525, 687, -.05], ["stonehigh", 1549, 698, -.35], ["press", 1506, 725, 2.75], ["stonehouse", 1532, 732, 3.4], ["stonehouse", 1553, 743, 2.55], ["stonehigh", 1575, 716, -.75], ["stonehouse", 1470, 663, .85],
                       ["stonehouse", 1478, 711, 2.3], ["barn", 1527, 664, .1], ["stonehouse", 1597, 738, -.7], ["store", 1484, 668, .5], ["stonehouse", 1573, 758, 2.6],
                       ["well", 1524, 703, .4], ["barrels", 1494, 716, 2.75], ["vat", 1517, 718, .3], ["barrels", 1520, 724, 1.2], ["wagon", 1541, 714, 1.9], ["cart", 1490, 697, .6], ["trough", 1534, 705, .4], ["shrine", 1512, 698, .5]]],
    "isle": [ISLE[:2], [["chapel", 1001, 620, .35]]],
    "watermill": [SPOT["mill"], [["watermill", 1009, 899, .05], ["wagon", 1003, 908, .4], ["store", 996, 899, .5]]],
    "charcoal": [SPOT["char"], [["kiln", 563, 795, .4], ["kiln", 553, 803, 1.7], ["hut", 566, 811, 2.8], ["cart", 556, 812, .5]]],
    "bandit": [(1306, 1122), [["lookout", 1306, 1122, 0.], ["tent", 1301, 1126, .6], ["tent", 1311, 1127, 2.2], ["barrels", 1306, 1115.5, .1]]],
    "tomb": [SPOT["tomb"], [["barrow", 1932, 941, -1.75]]],
    "flooded": [SPOT["cave"], [["cave", 329, 959, 2.75]]],
    "spring": [SPOT["spring"], [["spring", 1722, 1137, .3]]],
    "pass": [SPOT["pass_"], [["passcairn", 799, 1283, .3], ["border", 809, 1276, .3], ["border", 797, 1273, .3], ["wagon", 803, 1267, .9]]],
}
PAD = {"lakehigh": 6.5, "lakehouse": 6, "cottage": 5.5, "stonehigh": 6.5, "stonehouse": 6, "press": 9, "barn": 8.5, "store": 4, "smokehouse": 4, "watermill": 6, "chapel": 6.5, "lookout": 11.5, "hut": 4, "kiln": 4.5, "spring": 5.5, "netrack": 3.5, "barrels": 2.5, "vat": 3, "wagon": 2.5, "border": 2, "passcairn": 2.5, "cave": 7, "tent": 2.5}
FRONT = {"lakehigh": 5.2, "lakehouse": 4.8, "cottage": 3.6, "stonehigh": 4.2, "stonehouse": 3.8, "press": 5, "barn": 5, "store": 2.5, "smokehouse": 2.5, "watermill": 3.8, "chapel": 5.4, "hut": 2.5}
SOUTH_HOMES = [(x, z, yaw, FRONT[k], PAD[k] + 2) for _, q in SOUTH_LAID.values() for k, x, z, yaw in q if k in FRONT]
SOUTH_GARDENS = [(755, 594, 6, 5, .2), (740, 662, 7, 5, 0.), (792, 720, 6, 4.5, .2), (735, 590, 6, 5, .3), (756, 684, 6, 5, -.2), (1486, 648, 6, 5, .8), (1546, 682, 5.5, 4.5, -.3), (1463, 700, 6, 4.5, .7), (1590, 722, 5, 4.5, -.7), (1560, 768, 6, 5, .9)]
SOUTH_SHADE = [(774, 647, .95), (757, 621, .8), (797, 652, .7), (797, 603, .9), (775, 594, .75), (812, 700, .8), (739, 640, .7), (1513, 706, 1.05), (1539, 688, .75), (1489, 676, .8), (1562, 726, .8), (1461, 678, .9), (1586, 750, .7), (992, 636, .5), (1016, 628, .45)]
LAIRS = [(222, 112), (520, 62), (298, -124), (330, 112), (948, -505), (1345, -175), (1606, 78), (1500, -560), (481.5, -161), (1213, -322)]
C = 8


def far(l, x, z, step=2.):
    while len(l) < 4:
        l = [l[0], ((l[0][0] + l[1][0]) / 2 + 3, (l[0][1] + l[1][1]) / 2 + 3)] + list(l[1:])
    return cKDTree(curve(l, step)).query(np.stack([np.ravel(x), np.ravel(z)], -1), workers=-1)[0].reshape(np.shape(x))


def bell(d, r):
    return np.exp(-(d / r) ** 2)


def wide_(step=1.0):
    return np.meshgrid(BX + np.arange(0, BW + step / 2, step), BZ + np.arange(0, DEEP + step / 2, step))


def held(b, wide=40):
    """예전 높이를 그대로 두는 정도(0~1). 옛 땅의 격자"""
    x, z = broad()
    near = np.full(x.shape, 1e3)
    q = nd.distance_transform_edt(b["near"] > .5)
    near = np.minimum(near, q - 12)                                        # 길
    near = np.minimum(near, nd.distance_transform_edt(np.isnan(b["level"])) - 26)          # 물
    f = np.load(f"{OUT}/fields_base.npz")["room"] > .5
    near = np.minimum(near, nd.distance_transform_edt(~f) - 14)              # 밭
    for p, r in SPOTS_ + [(q, 26) for q in LAIRS]:
        near = np.minimum(near, np.hypot(x - p[0], z - p[1]) - r - 12)
    near = np.minimum(near, np.hypot(x - MARSH[0], z - MARSH[1]) - 118)
    near = np.minimum(near, 1870 - x)                                      # 관문의 산
    near = np.minimum(near, np.maximum(x - 150, -999))                       # 마을과 도시로 이어지는 서쪽 끝
    near = np.where(old_share(x, z) > .02, 0, near)
    n = fbm(x * .02, z * .02, 720, 2)
    k = smooth(wide, 0, near + 14 * n)
    # 남쪽 끝은 새 땅으로 넘어간다. 물길 바로 곁만 남긴다
    q = nd.distance_transform_edt(np.isnan(b["level"]))
    return np.maximum(k * smooth(232, 120, z + 45 * n), np.maximum(smooth(34, 12, q), smooth(26, 12, nd.distance_transform_edt(b['near'] > .5))) * k * smooth(268, 250, z))


def mere(x, z):
    d = np.min([np.hypot(x - a, z - c) - r for a, c, r in MERE], 0) + 30 * fbm(x * .011, z * .011, 706, 3)
    return d


def land():
    b = np.load(f"{OUT}/broad_base.npz")
    top, fine, keep = b["H"].astype(float), held(b), held(b, 120)
    print("그대로 두는 땅", keep.mean().round(2))
    x, z = np.meshgrid(np.arange(BX, BX + BW + 1, C, float), np.arange(BZ, SOUTH + 1, C, float))
    n = fbm(x * .004, z * .004, 711, 4)
    wx, wz = x + 90 * n, z + 90 * fbm(x * .004, z * .004, 712, 4)
    E = M.far_height(x, z)
    west = bell(far([(20, 330), (150, 480), (200, 680), (170, 880), (300, 1060), (460, 1190), (640, 1290)], wx, wz), 170)
    south = bell(far([(640, 1290), (840, 1420), (1180, 1250), (1420, 1220), (1660, 1290), (1900, 1220), (2160, 1130)], wx, wz), 150)
    vine = bell(far([(1330, 400), (1420, 520), (1450, 660), (1520, 760)], wx, wz), 120) + bell(far([(1640, 990), (1600, 1060), (1540, 1140), (1480, 1200)], wx, wz), 105)
    east = bell(np.maximum(2150 - wx, 0), 250) * smooth(200, 420, z)
    # 지금 땅의 언덕: 북쪽 가장자리의 산줄기, 북서쪽의 두 등성이, 강 건너의 황무지
    north = bell(far([(60, -700), (240, -740), (520, -650), (800, -720), (1080, -740)], wx, wz), 130)
    nw = bell(far([(180, -560), (230, -430), (260, -330)], wx, wz), 80) + bell(far([(470, -600), (500, -480), (480, -380)], wx, wz), 85)
    moor = bell(far([(1440, -760), (1420, -600), (1500, -420), (1640, -330)], wx, wz), 120) + .8 * bell(far([(1390, -120), (1400, 20), (1440, 140), (1460, 270), (1420, 380)], wx, wz), 95) + .7 * bell(far([(1720, -60), (1700, 20), (1720, 60)], wx, wz), 90)
    up = (.22 + .16 * n + .85 * west + .80 * south + .50 * vine + 1.0 * east + 1.0 * north + .95 * nw + .9 * moor) * (.25 + .08 * fbm(x * .016, z * .016, 713, 3))
    up += .10 * bell(far([(1520, 285), (1640, 300), (1800, 320), (1960, 300), (2120, 330)], wx, wz), 60)
    vale = far([(1860, 420), (1800, 560), (1740, 690), (1660, 820), (1560, 880), (1420, 880), (1290, 850), (1160, 845), (1060, 790)], wx, wz)          # 동쪽 골짜기의 물은 포도 언덕을 돌아 호수로 간다
    up *= 1 - .88 * bell(vale, 60)
    up = np.maximum(up, .012)
    lake = mere(x, z)
    run = curve(OUTF, 2.)
    d2, i2 = [q.reshape(x.shape) for q in cKDTree(run).query(np.stack([x.ravel(), z.ravel()], -1))]
    H = 3 + 30 * up
    fixed = np.zeros(x.shape, np.uint8)
    fixed[0], fixed[-1], fixed[:, 0], fixed[:, -1] = 1, 1, 1, 1
    H[fixed > 0] = E[fixed > 0]
    m = far(RIV, x, z) < C * .8; H[m] = -2.2; fixed[m] = 1
    m = d2 < C * .8; H[m] = MERE_WATER - 2.6 * i2[m] / len(run); fixed[m] = 1
    m = lake < 0; H[m] = MERE_WATER; fixed[m] = 1
    rows_ = (np.arange(BZ, 271, C) - BZ).astype(int)
    cols = (x[0] - BX).astype(int)
    old8, keep8 = top[np.ix_(rows_, cols)], keep[np.ix_(rows_, cols)]
    k = keep8 > .6
    H[:len(rows_)] = np.where(k, old8, H[:len(rows_)]); fixed[:len(rows_)] = np.where(k, 1, fixed[:len(rows_)])
    H8, area, rec = carve(H, up, fixed, .0030, 160, 1.0, float(C), .5, .035)
    print("깎은 높이", H8.min().round(1), H8.max().round(1))

    X, Z = wide_()
    H = nd.map_coordinates(H8, [(Z - BZ) / C, (X - BX) / C], order=3, mode="nearest")
    mid, low = fbm(X * .02, Z * .02, 702, 3), fbm(X * .07, Z * .07, 703, 3)
    dl = mere(X, Z)
    away = np.minimum(np.minimum(far(RIV, X, Z), far(OUTF, X, Z)), np.maximum(dl, 0))
    rise = smooth(6, 46, away)
    rim_ = smooth(0, 60, np.minimum.reduce([X - BX, BX + BW - X, Z - BZ, SOUTH - Z]))
    H += (2.4 * mid + 3.0 * fbm(X * .010, Z * .010, 714, 3) + .45 * low) * rise * rim_
    side = np.minimum.reduce([X - BX, BX + BW - X, Z - BZ, SOUTH - Z]) + 22 * mid
    w = smooth(150, 6, side) * np.where((Z < 240), smooth(90, 6, side), 1)
    H = H * (1 - w) + M.far_height(X, Z) * w
    # 큰 강과 호수로 내려가는 넓은 골짜기
    for d_, y_ in ((far(RIV, X, Z), -1.8), (far(OUTF, X, Z), -3.4), (np.maximum(dl, 0) + 9, MERE_WATER)):
        e = np.maximum(d_ - 10, 0) * (1 + .16 * mid)
        V = y_ + .7 + .052 * e + .00085 * e * e
        t = np.clip(.5 + (V - H) / 14, 0, 1)
        H = V * (1 - t) + H * t - 7 * t * (1 - t)
    # 가파른 데에는 바위 턱이 드러난다
    gz, gx = np.gradient(nd.gaussian_filter(H, 5)); tilt = np.hypot(gx, gz)
    crag = smooth(.34, .55, tilt) * smooth(.05, .30, fbm(X * .017 + 9, Z * .017, 406, 3) + .15) * rim_
    q = (H + 1.6 * mid) / 3.4; f = q - np.floor(q)
    H += np.clip(crag, 0, 1) * 3.4 * (smooth(.30, .70, f) - f) * .85
    laid = R.rain(H, 320000, 9)
    H += .85 * (nd.gaussian_filter(H, 2.0) - H) + .10 * fbm(X * .16, Z * .16, 407, 2)
    K = np.zeros(X.shape); K[:BD + 1] = fine
    soft = nd.gaussian_filter(top, 20) + (1.6 * mid + .45 * low)[:BD + 1]
    H[:BD + 1] = H[:BD + 1] * (1 - keep) + (soft * (1 - fine) + top * fine) * keep
    laid[:BD + 1] = laid[:BD + 1] * (1 - keep) + b["laid"] * keep
    level = np.full(X.shape, np.nan); level[:BD + 1] = b["level"]
    near = np.full(X.shape, 1e9); near[:BD + 1] = b["near"]
    waters = {k: b[k] for k in b if k.startswith("water_")}
    ways = {k: b[k] for k in b if k.startswith("way_")}

    # 큰 강과 호수
    B0.x_ = X
    m = (Z > 150)
    r0 = 150 - BZ
    box = (slice(r0, None), slice(None))
    xs, zs, Hs, ls, ms = X[box], Z[box], H[box], level[box], mid[box]
    a = b["water_auren"]; a = a[(a[:, 2] > 176) & (a[:, 2] < 250)][::24]
    for name, ln, lv, half, deep in (("reach", [(p[0], p[2]) for p in a] + RIV[1:], list(a[:, 1]) + list(np.linspace(-1.85, MERE_WATER, len(RIV) - 1)), 9.0, 1.9),
                                     ("run", [(985, 690)] + OUTF, [MERE_WATER] + list(np.linspace(MERE_WATER, MERE_WATER - 2.6, len(OUTF))), 9.0, 1.9)):
        D, w, p = B0.dig(Hs, xs, zs, ln, lv, half, deep, ms)
        hold = K[box]
        # 땅이 이미 바닥보다 낮던 데는 물길의 둥근 바닥까지 돋운다. 안 그러면 둑이 칼로 자른 벼랑이 된다
        q, i = cKDTree(p[:, [0, 2]]).query(np.stack([xs.ravel(), zs.ravel()], -1), distance_upper_bound=half + 6, workers=-1)
        y = p[np.minimum(i, len(p) - 1), 1].reshape(xs.shape); q = q.reshape(xs.shape) + 1.6 * ms
        round_ = y - deep * (1 - smooth(half * .3, half, q)) + smooth(half * .8, half + 1.6, q) * .7
        D = np.where((q < half + 1.7) & (dl[box] > 6), np.maximum(D, round_), D)
        Hs = D * (1 - hold) + Hs * hold
        ls = np.where(np.isnan(ls) & ~np.isnan(w), w, ls)
        waters["water_" + name] = p
    d = dl[box]
    isle = np.hypot(xs - ISLE[0], zs - ISLE[1]) + 7 * ms
    bed = MERE_WATER - .25 - 2.6 * smooth(0, -46, d)
    shore = MERE_WATER + .15 + .075 * np.maximum(d, 0) + .0060 * np.maximum(d - 18, 0) ** 2
    Hs = np.where(d < 0, np.minimum(Hs, bed), np.minimum(Hs, np.where(d < 60, shore, 1e6)))
    Hs = np.where((d >= 0) & (d < 9) & np.isnan(ls), np.maximum(Hs, MERE_WATER + .12 + .03 * d), Hs)
    dome = MERE_WATER + 2.9 * smooth(ISLE[2] + 12, 7, isle)
    Hs = np.where(isle < ISLE[2] + 12, np.maximum(Hs, dome - .55), Hs)
    ls = np.where((d < 4), MERE_WATER, ls)

    # 개울: 깎인 골짜기에서 물이 많이 모이는 줄
    wet8 = (lake < 0) | (d2 < C) | (far(RIV, x, z) < C); w8 = x.shape[1]
    nxt = {}
    for i in np.flatnonzero((area.ravel() > 30000) & (z.ravel() > 215) & (fixed.ravel() == 0)):
        nxt[int(i)] = int(rec.ravel()[i])
    heads = [i for i in nxt if i not in set(nxt.values())]
    chains, seen = [], set()
    for h in sorted(heads, key=lambda i: -H8.ravel()[i]):
        q = [h]
        while q[-1] in nxt and q[-1] not in seen:
            seen.add(q[-1]); q.append(nxt[q[-1]])
        chains.append(q)
    inside = lambda i: min(x.ravel()[i] - BX, BX + BW - x.ravel()[i], SOUTH - z.ravel()[i]) > 130
    chains = [q[next((k for k, i in enumerate(q) if inside(i)), len(q)):] for q in chains]
    good = [q for q in chains if len(q) > 16]
    ends = set(np.flatnonzero(wet8.ravel()))
    ok = []
    for q in good:                       # 강이나 호수, 또는 그리로 가는 개울에 닿는 것만
        if q[-1] in ends or any(q[-1] in o for o in ok):
            ok.append(q)
    print("개울", len(good), "가운데", len(ok))
    for n_, q in enumerate(ok[:12]):
        q = np.array(q); p = np.stack([x.ravel()[q], z.ravel()[q]], -1); m_ = nd.gaussian_filter1d(p, 2.4, axis=0, mode="nearest"); m_[0], m_[-1] = p[0], p[-1]
        t = np.arange(len(p)); soft = np.minimum(1, np.minimum(t, t[::-1]) / 4)
        m_ += np.stack([np.sin(t * .9 + n_), np.cos(t * .75 + 2 * n_)], -1) * (3.0 * soft)[:, None]
        pts = m_[::3]; pts = np.vstack([pts, m_[-1:]]) if len(m_) % 3 != 1 else pts
        grid_ = lambda A, p: nd.map_coordinates(A, [p[:, 1] - zs[0, 0], p[:, 0] - BX], order=1, mode="nearest")
        lv = grid_(nd.gaussian_filter(Hs, 3), pts) - .55
        fin = np.nanmin(np.where(np.hypot(*(pts[-1] - np.stack([xs[::4, ::4].ravel(), zs[::4, ::4].ravel()], -1)).T).reshape(xs[::4, ::4].shape) < 26, ls[::4, ::4], np.nan)) if True else 0
        fin = lv[-1] if np.isnan(fin) else fin
        lv = np.maximum(np.minimum.accumulate(lv), fin + .02 * np.arange(len(lv))[::-1]); lv[-1] = fin
        lv = np.maximum.accumulate(lv[::-1])[::-1]
        half = float(np.clip(1.1 + (area.ravel()[q[-2]] / 30000) ** .5 * .32, 1.4, 2.4))
        D, w, line = B0.dig(Hs, xs, zs, [tuple(v) for v in pts], list(lv), half, .55, ms)
        hold = np.maximum(K[box], smooth(6, -2, d))
        Hs = D * (1 - hold) + Hs * hold
        ls = np.where(np.isnan(ls) & ~np.isnan(w), w, ls)
        waters[f"water_creek{n_}"] = line
    H[box], level[box] = Hs, ls

    # 길: 비탈과 물을 피해 돌아간다
    st = 4
    hh, wet = H[::st, ::st], (~np.isnan(level) & (H < np.nan_to_num(level) + .3))[::st, ::st]
    slope = np.hypot(*np.gradient(nd.gaussian_filter(hh, 2), st))
    dry = nd.distance_transform_edt(~wet) * st
    big = (np.minimum(np.minimum(far(RIV, X[::st, ::st], Z[::st, ::st]), far(OUTF, X[::st, ::st], Z[::st, ::st])), np.maximum(dl[::st, ::st], 0)) < 13)
    cost = 1 + .8 * np.abs(fbm(X[::st, ::st] * .02, Z[::st, ::st] * .02, 715, 3) * 3) + (slope * 9) ** 2 + 4 * (dry < 7) + 90 * big
    used = np.ones(cost.shape)
    P = lambda p: (int(round((p[1] - BZ) / st)), int(round((p[0] - BX) / st)))
    lines = {}

    def walk(name, *stops):
        line = []
        for a, c in zip(stops, stops[1:]):
            path, _ = route_through_array(cost * used, P(a), P(c), fully_connected=True, geometric=True)
            path = np.array(path); line.append(path if not line else path[1:]); used[path[:, 0], path[:, 1]] = .35
        q = np.concatenate(line).astype(float); s = nd.gaussian_filter1d(q, 5, axis=0, mode="nearest"); s[0], s[-1] = q[0], q[-1]
        s = s[np.unique(np.r_[np.arange(0, len(s), 7), len(s) - 1])]
        lines[name] = [(BX + v[1] * st, BZ + v[0] * st) for v in s]
    walk("lakeroad", (1080, 168), (1000, 262), SEE, (846, 800), (916, 797))
    walk("vineroad", (956, 795), (1200, 836), VINE)
    walk("hillroad", (1602, 66), (1600, 262), (1570, 480), VINE)
    walk("southroad", (846, 800), (820, 1040), (790, 1290))
    walk("deer", (806, 470), SPOT["deer"]); walk("char", SEE, SPOT["char"], SPOT["cave"]); walk("boar", (1570, 480), SPOT["boar"])
    walk("tomb", VINE, (1740, 860), SPOT["tomb"]); walk("spring", (1740, 860), SPOT["spring"]); walk("bandit", (1200, 836), SPOT["bandit"]); walk("watermill", (1010, 822), (1024, 872), (1016, 900))
    lines["lakeroad"] = lines["lakeroad"] + [BRIDGE, (956, 795)]
    for i, name in enumerate(["southroad", "deer", "char", "boar", "tomb", "spring", "bandit", "watermill"]):      # 갈라지는 길의 첫 점을 큰길 위에 붙인다. 길을 매끈하게 하면서 떨어진 만큼
        start, best = np.array(lines[name][0]), None
        for other in ["lakeroad", "vineroad", "hillroad", "tomb"]:
            if other == name:
                continue
            q = np.array(lines[other]); a, v = q[:-1], np.diff(q, axis=0)
            t = np.clip(((start - a) * v).sum(1) / np.maximum((v * v).sum(1), 1e-6), 0, 1); on = a + v * t[:, None]; far_ = np.hypot(*(on - start).T)
            if best is None or far_.min() < best[0]:
                best = (far_.min(), on[far_.argmin()])
        if best[0] > 1.0:
            print("길을 붙임", name, round(best[0], 1))
            lines[name] = [tuple(best[1])] + lines[name][1 if best[0] < 12 else 0:]
    deck = MERE_WATER + 4.4
    H, near, ways2 = grade(H, near, level, X, Z, lines, {"lakeroad": [(BRIDGE, deck, 25, 40)], "vineroad": [((956, 795), deck, 6, 10)]}, K)
    ways.update(ways2)
    for at_, r in ((SEE, 62), (VINE, 50), (SPOT["char"], 13)):          # 사람이 사는 터는 고르다
        d = np.hypot(X - at_[0], Z - at_[1])
        w = smooth(r * 1.5, r * .6, d) * .8 * smooth(1.5, 7, near) * smooth(4, 16, np.maximum(dl, 0) + 40 * (d < 0))
        here = nd.gaussian_filter(H, 14) if r > 30 else np.full(H.shape, H[d < r * .7].mean())
        H = H * (1 - w) + here * w
    d = np.hypot((X - 1940) * .8, Z - 943)          # 옛 무덤의 둔덕. 서쪽 면은 돌문이 서도록 깎였다
    a_, b_ = np.sin(-1.75), np.cos(-1.75)
    ahead = (X - 1932) * a_ + (Z - 941) * b_
    H += 4.6 * smooth(13, 4, d) * smooth(.4, -.6, ahead + .8 * smooth(1.2, 5, np.abs((X - 1932) * b_ - (Z - 941) * a_)))
    corridor = (np.abs((X - 1932) * b_ - (Z - 941) * a_) < 1.6) & (ahead > -5) & (ahead < 6)
    H[corridor] = H[(np.abs(X - 1927) < 1.5) & (np.abs(Z - 940) < 1.5)].mean()
    for _, q in SOUTH_LAID.values():          # 집터를 고른다. 길은 그대로 둔다
        for k, hx, hz, yaw in q:
            if k not in PAD or k == "barrow":
                continue
            r = PAD[k]
            s_ = (slice(int(hz - BZ - 3 * r), int(hz - BZ + 3 * r) + 1), slice(int(hx - BX - 3 * r), int(hx - BX + 3 * r) + 1))
            d = np.hypot(X[s_] - hx, Z[s_] - hz) + 1.0 * low[s_]
            h = H[s_]
            y = np.median(h[d < r * .8]) if k not in ("chapel",) else MERE_WATER + 2.6
            w = smooth(r * 1.9, r * .85, d) * smooth(.3, 2.5, near[s_])
            H[s_] = h * (1 - w) + y * w
    q = (np.hypot(X - 1722, Z - 1137) < 3.4)
    H[q] -= .9                                     # 더운 샘의 바닥
    np.savez_compressed(f"{OUT}/wide.npz", H=H.astype(np.float32), near=near.astype(np.float32), laid=laid.astype(np.float32), level=level.astype(np.float32), keep=K.astype(np.float32), **waters, **ways)
    print("높이", H.min().round(1), H.max().round(1), {k: round(float(H[int(p[1] - BZ), int(p[0] - BX)]), 1) for k, p in dict(SPOT, see=SEE, vine=VINE, isle=ISLE).items()})
    for k, v in ways2.items():
        g_ = np.abs(np.diff(v[:, 1]) / .5); w_ = np.flatnonzero(g_ > .2)
        print(k, [tuple(v[i, [0, 2, 1]].round(1)) for i in w_[::max(1, len(w_) // 4)]], len(v) // 2, "m", v[:, 1].min().round(1), v[:, 1].max().round(1), "기울기", np.abs(np.diff(v[:, 1]) / .5).max().round(2))
    show(H, near, level)


def grade(H, near, level, x, z, lines, pinned, K):
    """길의 턱을 고르고 둘레를 깎는다(broad.py와 같은 셈)"""
    ways = {}
    for name, ln in lines.items():
        half = 1.7 if name.endswith("road") else 1.0
        p = curve(ln)
        lo, hi = np.maximum((p.min(0) - [BX, BZ] - 80).astype(int), 0), (p.max(0) - [BX, BZ] + 80).astype(int)
        s = (slice(lo[1], hi[1]), slice(lo[0], hi[0]))
        h, X, Z, L = H[s], x[s], z[s], level[s]
        at = lambda A, o=1: nd.map_coordinates(A, [p[:, 1] - Z[0, 0], p[:, 0] - X[0, 0]], order=o, mode="nearest")
        y = nd.gaussian_filter1d(at(h), 18 if half > 1.5 else 12, mode="nearest")
        wade = at(np.nan_to_num(nd.grey_dilation(np.where(np.isnan(L), -99, L), 5), nan=-99), 0)
        wet = (wade > -90) & (at(h) < wade + .6)
        y = np.where(wet, wade - .22, y)
        for (px, pz), hh, r, R_ in pinned.get(name, []):
            wet &= np.hypot(p[:, 0] - px, p[:, 1] - pz) > r + 26
        fixed, sure = wet.copy(), np.zeros(len(p), bool)
        for (px, pz), hh, r, R_ in pinned.get(name, []):
            m = np.hypot(p[:, 0] - px, p[:, 1] - pz)
            y = y + (hh - y[m.argmin()]) * smooth(R_ * 4, r, m)
            y = np.where(m < r, hh, y); fixed |= m < r; sure |= m < r
        for (q, v) in ways.items():          # 갈라지는 데서는 먼저 난 길의 높이를 따른다
            m, i = cKDTree(v[:, [0, 2]]).query(p)
            if m[0] < 3 or m[-1] < 3:
                y = np.where(m < 3, v[i, 1], y); fixed |= m < 3; sure |= m < 3
        j = np.arange(len(y)); g = .085
        hi_, lo_ = y.copy(), y.copy()
        for q in (range(1, len(y)), range(len(y) - 2, -1, -1)):
            back = -1 if q.step > 0 else 1
            for i in q:
                lo_[i] = min(lo_[i], lo_[i + back] + g); hi_[i] = max(hi_[i], hi_[i + back] - g)
        lean = lo_ * .65 + hi_ * .35
        y2 = np.where(fixed, y, nd.gaussian_filter1d(np.where(fixed, y, lean), 12, mode="nearest"))
        if fixed.any():
            e = np.flatnonzero(fixed)[::3]
            y2 = np.where(fixed, y2, np.clip(y2, np.max(y2[e][None] - g * np.abs(j[:, None] - e[None]), 1), np.min(y2[e][None] + g * np.abs(j[:, None] - e[None]), 1)))
        y = y2
        if sure.any():                       # 다리와 갈림길에서는 이 기울기로만 벗어난다
            e = np.flatnonzero(sure)[::2]
            y = np.where(sure, y, np.clip(y, np.max(y[e][None] - g * np.abs(j[:, None] - e[None]), 1), np.min(y[e][None] + g * np.abs(j[:, None] - e[None]), 1)))
        deck_ = np.max([smooth(r + 5, r, np.hypot(p[:, 0] - a[0], p[:, 1] - a[1])) for a, hh, r, R_ in pinned.get(name, [])] + [np.zeros(len(p))], 0)
        y = nd.gaussian_filter1d(y, 7, mode='nearest') * (1 - deck_) + y * deck_
        dd, i = cKDTree(p).query(np.stack([X.ravel(), Z.ravel()], -1), distance_upper_bound=60, workers=-1)
        i = np.minimum(i, len(p) - 1); dd, yy = dd.reshape(X.shape), y[i].reshape(X.shape)
        ff = np.maximum(dd - half - 1, 0)
        cut_ = np.where(np.isfinite(dd), np.minimum(h, yy + .30 * ff + .022 * ff ** 2), h)
        w = smooth(half + 5 + np.where(np.isfinite(dd), np.clip((yy - cut_) * 2, 0, 11), 0), half + .4, dd)
        water = ~np.isnan(L) & (cut_ < L + .3) & ~fixed[i].reshape(X.shape)
        w = np.where(water & np.isfinite(dd), 0, w)
        if name in pinned:                   # 다리 밑은 그대로 둔다
            (px, pz), hh, r, R_ = pinned[name][0]
            w = np.where((np.hypot(X - px, Z - pz) < R_) & (cut_ < hh - 2.4), 0, w)
        h2 = cut_ * (1 - w) + (yy - .06 * smooth(half, half * .4, dd)) * w
        old = near[s] < 2.5                  # 이미 난 길은 건드리지 않는다
        h2 = np.where(old, h, h2)
        H[s] = h2; near[s] = np.minimum(near[s], dd - half + .9)
        ways["way_" + name] = np.column_stack([p[:, 0], y, p[:, 1]])
    return H, near, ways


def show(H, near, level, name="wide", more=None):
    from PIL import Image
    s1, s2 = np.gradient(nd.gaussian_filter(H, 1.2)), np.gradient(nd.gaussian_filter(H, 10))
    sh = np.clip(1 - (s1[0] + s1[1]) * .6 - (s2[0] + s2[1]) * .8, .35, 1.4)[..., None]
    c = np.array([180, 172, 120.]) * np.ones(H.shape + (1,)) if more is None else more
    c = np.where((np.hypot(*s1) > .75)[..., None], [140, 130, 118], c)
    c = np.where((near < 1.2)[..., None], [225, 190, 135], c)
    c = c * sh
    c = np.where((~np.isnan(level) & (H < np.nan_to_num(level)))[..., None], [70, 120, 165], c)
    Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize((1600, 1600)).save(f"{OUT}/{name}.jpg", quality=90)


if __name__ == "__main__":
    globals()[sys.argv[1]]()
