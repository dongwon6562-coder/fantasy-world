"""큰 강과 다리 도시(5번 땅)를 나라의 밑땅에 빚는다. gv python river.py <base.py cells의 폴더>. wood.py, wind.py를 먼저 돌린다(동쪽 가장자리의 칸을 함께 쓴다). 그다음 ../plan/pack.gd
처음 상태는 <폴더>/raw_river에 남겨 두고 늘 거기서 시작한다. 자리는 river_concept.py의 지도와 같다. 물낯, 물가, 돌둑의 선은 river.npz에 적어 둔다(river_places.py가 읽는다)."""
import json, os, shutil, sys

from scipy.spatial import cKDTree
from skimage.measure import find_contours

import river_concept as C
from river_concept import *         # noqa: F403
from wood import LOW, N, ST, UNIT, WIDE, mark

BRIDGE = (-1778., -1626., -236., 2.4)          # 큰 다리의 서쪽 끝과 동쪽 끝, z, 마루의 높이
STREET = .8                                     # 강가 거리의 높이(물낯은 -2.6쯤)
ISLE_TOP = 1.2
BASIN = (-1692., -100., 46., 35.)               # 물 위의 시장이 뜬 못: 가운데와 반지름
CISTERN = (-1537., -330., -1.6)                 # 물 저장고의 가운데와 바닥의 높이. 들어가는 굴은 서쪽
COVE = (-1817., -520., 17., 13.)                # 도적의 배를 숨긴 작은 만
ROADS = [[(-1766, -236), (-1792, -230), (-1803, -205), (-1806, -180), (-1812, -158)], [(-1632, -236), (-1606, -239), (-1590, -243), (-1576, -246)], [(-1597, -246), (-1597, -280), (-1596, -312)]]
TRAILS = [[(-1596, -200), (-1606, -110), (-1632, -58), (-1800, 130), (-1845, 200), SPOT["arches"], (-2160, 560), (-2170, 700), (-2362, 1045)], [(-1812, -158), (-2060, 170), (-2250, 300), (-2290, 560), (-2290, 760)], [(-1806, -262), (-1850, -520), (-1995, -900), (-2160, -1150)], [(-1850, -132), (-1990, -120), SPOT["yellow"]],
          [(-1596, -318), (-1490, -345), (-1405, -368), (-1310, -410), (-1190, -424)], [SPOT["arches"], (-1500, 620), (-1180, 600)], [(-1898, -878), (-1922, -880)], [(-2006, -880), (-1988, -880)], [(-1596, -330), (-1586, -331)]]
PADS = [((-1745, -690), 22, 14), ((-1852, 196), 18, 14), ((-1860, -520), 12, 10), ((-1985, -1440), 18, 12), ((-2385, 1040), 9, 12)]


def main(folder):
    b = json.load(open(folder + "/base.json")); i0, i1 = int((C.LEFT - 60 - b["x"]) // WIDE), int((C.RIGHT - b["x"]) // WIDE); j0, j1 = int((C.TOP - 60 - b["z"]) // WIDE), int((C.END + 60 - b["z"]) // WIDE); raw = folder + "/raw_river"; os.makedirs(raw, exist_ok=True); names = [(i, j) for j in range(j0, j1 + 1) for i in range(i0, i1 + 1)]
    for i, j in names:
        p, q = f"{folder}/{i}_{j}.bin", f"{raw}/{i}_{j}.bin"; seal = f"{raw}/{i}_{j}.done"
        if not (os.path.exists(q) and os.path.exists(seal) and os.path.getmtime(p) <= os.path.getmtime(seal) + 1): shutil.copy(p, q)
    rd_ = {k: open(f"{raw}/{k[0]}_{k[1]}.bin", "rb").read() for k in names}; W_, H_ = i1 - i0 + 1, j1 - j0 + 1; cat = lambda t, at, n, c: np.vstack([np.hstack([np.frombuffer(rd_[i, j], t, n * n * c, at).reshape(n, n, c) for i in range(i0, i1 + 1)]) for j in range(j0, j1 + 1)])
    a = N * N; H = cat(np.uint16, 0, N, 1)[..., 0] * UNIT + LOW; M = cat(np.uint8, a * 2, N, 4) / 255.; G = cat(np.uint8, a * 6, N, 4).astype(float); K = cat(np.uint8, a * 10, 32, 2).astype(float); W = cat(np.uint16, a * 10 + 2048, N // 2, 1)[..., 0].astype(float); V = cat(np.int8, a * 10 + 2048 + a // 2, N // 2, 2).astype(float)
    ox, oz = b["x"] + i0 * WIDE, b["z"] + j0 * WIDE; x, z = np.meshgrid(ox + np.arange(W_ * N) * ST, oz + np.arange(H_ * N) * ST, indexing="xy"); x, z = x.astype(float), z.astype(float); H0 = H.copy()
    f1, f2, f3 = fbm(x * .008, z * .008, 1501, 4), fbm(x * .03, z * .03, 1502, 3), fbm(x * .07, z * .07, 1503, 3)
    rim = np.minimum.reduce([x - C.LEFT + 90 * f1, C.RIGHT + 30 - x + 60 * f1, z - C.TOP + 80 * f1, C.END + 20 - z + 80 * f1]); own = smooth(0, 120, rim); lie = smooth(0, 50, rim)
    way = np.load(OUT + "/ways.npz"); p, c, big = way["p"], 0, []
    for n in way["n"]: l = p[c:c + n]; c += n; m = (l[:, 0] > ox) & (l[:, 0] < ox + W_ * WIDE) & (l[:, 1] > oz) & (l[:, 1] < oz + H_ * WIDE); m.any() and big.append(l[m][:, :4])
    big = [l[~((l[:, 0] > -1770) & (l[:, 0] < -1634) & (l[:, 1] > -262) & (l[:, 1] < -183))] for l in big]; fresh = [np.stack([np.interp(np.arange(0, s[-1], 3), s, np.array(l, float)[:, k]) for k in (0, 1)], -1) for l in ROADS for s in [np.r_[0, np.cumsum(np.hypot(*np.diff(np.array(l, float), axis=0).T))]]]
    road = nd.distance_transform_edt(~mark([l for l in big + fresh if len(l) > 1], x.shape, ox, oz)) * ST
    # 강: 지금 물길에서 시작해 도시에서 넓히고, 바위섬을 세우고, 모난 둑을 둥글린다
    was = W > 0; up2 = lambda q: np.kron(q, np.ones((2, 2))); lv = np.where(was, W * UNIT + LOW, np.nan); ix = nd.distance_transform_edt(~was, return_distances=False, return_indices=True); lv = nd.gaussian_filter(lv[tuple(ix)], 2.); flow = V[tuple(ix)]; level = nd.zoom(lv, 2, order=1)
    wet0 = H0 < level - .05; wet0 &= nd.zoom(nd.maximum_filter(was, 3).astype(float), 2, order=0) > .5; lab, _n = nd.label(wet0); size = np.bincount(lab.ravel()); wet0 &= size[lab] > 60; rd = nd.distance_transform_edt(~wet0) * ST - nd.distance_transform_edt(wet0) * ST + .5 * ST * (1 - 2 * wet0); rd0 = rd.copy(); rd = np.where(np.abs(rd) < 40, nd.gaussian_filter(rd, 1.6), rd)
    # 가는 개울은 부드럽게 하다가 막히지 않게 본디 폭을 지킨다
    thin = nd.maximum_filter(np.where(wet0, -rd0, 0), 9) < 9; rd = np.where(thin, np.minimum(rd, rd0 + .8), rd)
    swell = np.hypot((x - ISLE[0]) / 62, (z - ISLE[1]) / 128); rd = np.minimum(rd, (swell - 1) * 60); rd = np.minimum(rd, (np.hypot((x - BASIN[0]) / BASIN[2], (z - BASIN[1]) / BASIN[3]) - 1) * 38); rd = np.minimum(rd, (np.hypot((x - COVE[0]) / COVE[2], (z - COVE[1]) / COVE[3]) - 1) * 14 + 1.5 * f2)
    twirl = np.hypot(x - SPOT["pool"][0], z - SPOT["pool"][1]); rd = np.minimum(rd, twirl - 62 + 5 * f2); isle = (np.hypot((x - ISLE[0]) / 19, (z - ISLE[1]) / 46) - 1 + .10 * f2) * 19
    # 도시: 강가에 돌둑을 쌓고 메운 평평한 터. 운하(옛 개울)의 둑도 여기서 정해진다
    east = smooth(1.12, .88, np.hypot((x + 1580) / 100, (z + 212) / 158) + .05 * f1) * (x > -1700); west = smooth(1.15, .85, np.hypot((x + 1806) / 46, (z + 232) / 70) + .05 * f1) * (x < -1745); town = np.maximum(east, west); canal = (rd0 < 12) & (x > -1650) & (x < -1525) & (z > -262) & (z < -195)
    l = np.array([(-1655, -215), (-1630, -214.5), (-1600, -219), (-1575, -224), (-1550, -229), (-1528, -240), (-1512, -256)], float); s = np.r_[0, np.cumsum(np.hypot(*np.diff(l, axis=0).T))]; t = np.arange(0, s[-1], 2.); l = nd.gaussian_filter1d(np.stack([np.interp(t, s, l[:, k]) for k in (0, 1)], -1), 4, axis=0, mode="nearest"); cd = cKDTree(l).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=60)[0].reshape(x.shape); cd = np.where(np.isinf(cd), 60, cd)
    rd = np.where(canal & (cd > 5.5), np.maximum(rd, cd - 5.5), rd); rd = np.minimum(rd, cd - 5.5); ground = STREET + .9 * smooth(20, 110, rd) * (x > -1690)
    bed = level - .25 - np.where(cd < 8, 1.25, 3.3) * smooth(0, np.where(cd < 8, 3., 13.), -rd) - 5.5 * smooth(50, 14, twirl)
    ford = np.exp(-((z + 880 + .25 * (x + 1960)) / 9.) ** 4) * (np.abs(x + 1960) < 60); bed = bed + (np.maximum(bed, level - .72) - bed) * ford
    old = smooth(40, 90, np.abs(rd0 - rd)) ; keep = np.minimum(H0, level + .35 + np.maximum(rd, 0) * .16)          # 새로 넓힌 물가는 낮은 둑으로 내려온다
    near = (np.abs(rd - rd0) > 3) & ((swell < 1.9) | (twirl < 120) | (np.hypot(x - COVE[0], z - COVE[1]) < 50) | (np.hypot(x - BASIN[0], z - BASIN[1]) < 90)) & (rd < 46) | (rd < 0); H = np.where(rd < 0, np.where((rd0 < -2) & (twirl > 80) & (swell > 1.1) & (ford < .05) & (cd > 9), np.minimum(H0, level - .25), bed), np.where(near & (town < .05), np.minimum(H0, keep + 30 * smooth(18, 45, rd)), H0))
    H = np.where(rd > 0, H + (ground - H) * town, H)
    H = np.where(isle < 0, np.minimum(level + 9, ISLE_TOP + 1.2 * f2 * smooth(0, -6, isle)), H); rd = np.maximum(rd, -isle); H += (.35 * f2 + .2 * f3) * (rd > 6) * (1 - town) * smooth(4, 20, road)
    for q, r, e in PADS: d = np.hypot(x - q[0], z - q[1]) + 3 * f2; dry = rd > 1; g = np.maximum(np.median(H[(d < r * .7) & dry]), np.median(level[d < r]) + .7); H = np.where(dry, H + (g - H) * smooth(r + e, r, d) * .96, H)
    # 물 저장고: 도시 끝의 언덕. 돌벽과 지붕은 모형(cistern)
    u, v = x - CISTERN[0], z - CISTERN[1]; box = lambda u0, u1, h: np.maximum(np.maximum(u0 - u, u - u1), np.abs(v) - h); slot = np.minimum(box(-28, 28, 18.5), box(-46, -20, 6.4)); mound = smooth(0, 1, (1 - (u / 56) ** 2 - (v / 42) ** 2 + .12 * f2) * 1.5); base = ground
    H = H + (base + 9.2 * mound - H) * smooth(70, 50, np.hypot(u, v * 1.25)); H = np.where(slot < 0, np.where(u < -24, np.interp(u, [-46, -28], [base[np.hypot(u + 46, v) < 5].mean() - .25, CISTERN[2] - .5]), CISTERN[2] - .6), H); hall = smooth(3, 0, slot); fore = box(-63, -45, 4.3); low_ = base[np.hypot(u + 62, v) < 5].mean() - .05; H = np.where(slot < 0, H, np.minimum(H, np.where(u < -44, low_ + 1.9 * np.clip(fore, 0, 40), 99)))
    # 큰 다리로 오르는 비탈: 양 끝의 거리가 마루의 높이까지 오른다
    for e, x0, x1 in ((1, BRIDGE[1] - 2, BRIDGE[1] + 34), (-1, BRIDGE[0] + 2, BRIDGE[0] - 30)): t = np.clip((x - x0) / (x1 - x0), 0, 1); w = smooth(13, 5.5, np.abs(z - (-236 - 4 * t * (e > 0)))) * (e * (x - x0) > -1) * (t < 1) * (rd > 0); H += np.maximum(BRIDGE[3] - .12 - (BRIDGE[3] - STREET - .15) * smooth(0, 1, t) - H, 0) * w
    wet = rd < 0; hs = nd.gaussian_filter(H, 1.3); cost = (1 + (np.hypot(*np.gradient(hs, ST)) * 9) ** 2 + 400 * nd.maximum_filter(rd < 2, 3)) * np.exp(.5 * f1 + .4 * f2); cost[road < 5] *= .5; cost[(slot < 3) & (u > -40)] = 900; P = lambda q: (int(round((q[1] - oz) / ST)), int(round((q[0] - ox) / ST))); trails = []
    for s in TRAILS:
        l = []
        for a_, e in zip(s, s[1:]): q = np.array(route_through_array(cost, P(a_), P(e), fully_connected=True, geometric=True)[0]); cost[q[:, 0], q[:, 1]] *= .45; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 2.5, axis=0, mode="nearest"); s_ = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))] * ST; kp = np.r_[True, np.diff(s_) > 1e-6]; t = np.arange(0, s_[-1], 3.); q = np.stack([np.interp(t, s_[kp], q[kp, c_]) for c_ in (0, 1)], -1); y = nd.gaussian_filter1d(nd.map_coordinates(hs, q.T, order=1), 4, mode="nearest"); up, dn = y.copy(), y.copy()
        for r in (range(1, len(y)), range(len(y) - 2, -1, -1)):
            e = -1 if r.step > 0 else 1
            for i in r: up[i] = min(up[i], up[i + e] + 1.2); dn[i] = max(dn[i], dn[i + e] - 1.2)
        y = (up + dn) / 2; trails.append(np.stack([ox + q[:, 1] * ST, oz + q[:, 0] * ST, y], -1)); print("샛길", s[0], "→", s[-1], round(s_[-1]), "m, 비탈", round(float(np.abs(np.gradient(y, 3)).max()), 2), "물", int(wet[q[:, 0].round().astype(int), q[:, 1].round().astype(int)].sum()))
    t = np.concatenate(trails); d, k = cKDTree(t[:, :2]).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=30); hit = d < 30; d = np.where(hit, d, 99).reshape(x.shape); ty = t[np.where(hit, k, 0), 2].reshape(x.shape); H += (ty - H) * smooth(8 + 1.4 * np.minimum(np.abs(H - ty), 9), 1.8, d) * smooth(3, 7, road) * hit.reshape(x.shape) * smooth(1, 4, rd) * (1 - town); trod = smooth(3.4, .8, d + .8 * f3) * (rd > 1)
    # 덮개와 빛깔. 도시에서는 거리 둘레만 흙이고 집 뒤는 풀과 나무다
    import river_town as RT
    lanes = nd.distance_transform_edt(~mark([RT.along(l, 2.)[0] for _, l, _s in RT.STREETS.values()] + [np.array([(x_, z_) for x_ in np.arange(-1592, -1559, 3) for z_ in np.arange(-190, -161, 3)], float)], x.shape, ox, oz)) * ST; dirt = np.maximum(smooth(12, 6, lanes + 2.5 * f2), smooth(7.5, 5, rd)) * town; near_ = np.full(x.shape, 99.)
    for q in RT.TOWN_: near_ = np.minimum(near_, np.hypot(x - q[1], z - q[2]))
    gz, gx = np.gradient(nd.gaussian_filter(H, .8), ST); tilt = np.hypot(gx, gz); flower = bell(np.hypot((x - SPOT["yellow"][0]) / 1.5, z - SPOT["yellow"][1]) + 70 * f1, 120); flower = np.clip(flower * 1.5, 0, 1); willow = bell(rd - 16, 18) * smooth(-.15, .2, f1 + .5 * f2) * (rd > 5)
    wood = np.maximum(smooth(-.02, .25, f1 + .35 * f2 + .4 * M[..., 0] - .1) * smooth(14, 40, rd), .75 * willow) * smooth(1., .7, tilt) * (1 - smooth(.1, .4, flower)) * smooth(3, 7, d) * smooth(4, 9, road) * (1 - smooth(.02, .3, town))
    for q, r in ((SPOT["mills"], 90), ((-1745, -690), 46), ((-1852, 196), 34), ((CISTERN[0], CISTERN[1]), 64), ((-1860, -520), 16), ((-2385, 1040), 20), ((-1985, -1440), 26)): wood = wood * smooth(r, r * 1.5, np.hypot(x - q[0], z - q[1]) + 20 * f2)
    L = lambda a_, c_, k_: a_ + (c_ - a_) * (k_ if np.ndim(a_) == np.ndim(k_) else k_[..., None]); shore = smooth(5, 0, rd) * (rd > -99)
    wood = np.maximum(wood, .55 * (town > .6) * (near_ > 9.5) * (lanes > 9) * (rd > 9) * (f2 + .5 * f3 > .02) * (np.hypot(x - CISTERN[0], z - CISTERN[1]) > 58)); M[..., 0] = L(M[..., 0], np.clip(wood * .9, 0, 1), own); M[..., 1] = L(M[..., 1], np.clip(np.maximum.reduce([smooth(.55, .95, tilt + .25 * f3) * (rd > 3) * (1 - town), (isle < 3) * .9]), 0, 1), own); M[..., 2] = L(M[..., 2], np.maximum(smooth(4.5, -1, rd), .0) * .95 * (1 - town * (rd > 1)), lie)
    gone = (rd0 > -4) & (np.hypot(x + 1700, z + 225) < 110) & (road > 5); M[..., 3] = np.where(gone, 0, M[..., 3]); M[..., 3] = np.where(wet, 0, np.maximum(M[..., 3], trod * lie)); M[..., 3] = np.maximum(M[..., 3], smooth(4.2, 2.4, road) * (town > .2) * ~wet)
    worn = np.max([smooth(r + 7, r - 4, np.hypot(x - q[0], z - q[1]) + 9 * f2 + 5 * f3) for q, r in (((-1745, -690), 17), ((-1852, 196), 9), ((-1860, -520), 9), ((-2385, 1040), 6))], 0) * (rd > 2); hall = np.maximum(hall, smooth(1.5, -1, fore)); M[..., 3] = np.maximum.reduce([M[..., 3], .86 * worn * own, .52 * dirt * (rd > 0) * smooth(.3, .7, town), .8 * hall * own])
    c_ = np.zeros(x.shape + (3,)) + [160., 174., 98.]; c_ = L(c_, np.array([196., 188., 112.]), np.clip(.45 + .9 * f1, 0, 1)); c_ = L(c_, np.array([244., 206., 40.]), flower); c_ = L(c_, np.array([140., 172., 88.]), smooth(50, 8, rd) * .7 * (1 - flower)); G[..., :3] = L(G[..., :3], c_, own); G[..., 3] *= 1 - own
    s8 = np.s_[4::8, 4::8]; K[..., 0] = L(K[..., 0], 255 * np.clip(.22 + .5 * f1, 0, 1)[s8], own[s8]); K[..., 1] = L(K[..., 1], 255 * np.clip(.15 + .4 * f2, 0, 1)[s8], own[s8])
    # 물낯과 물살. 소용돌이 못에서는 둘레를 돌고, 섬의 양옆에서는 갈라져 흐른다
    h2 = np.s_[::2, ::2]; m = nd.minimum_filter(rd, 5)[h2] < 1; inner = lie[h2] > .02; W = np.where(inner, np.where(m, (lv - LOW) / UNIT, np.where(np.abs(rd - rd0)[h2] > 2, 0, W)), W); W = np.where(inner & ~m & was & (nd.minimum_filter(rd, 9)[h2] > 6), 0, W)
    ang = np.arctan2(z - SPOT["pool"][1], x - SPOT["pool"][0])[h2]; tw = twirl[h2]; k = smooth(66, 50, tw)[..., None]; spin = np.stack([-np.sin(ang) - .30 * np.cos(ang), np.cos(ang) - .30 * np.sin(ang)], -1) * (127 * np.clip(.35 + .65 * smooth(58, 20, tw), 0, 1) * smooth(2, 9, tw))[..., None]; flow = nd.gaussian_filter(flow, (1.5, 1.5, 0)); calm = np.clip(1 - .85 * smooth(1, .6, np.hypot((x - BASIN[0]) / BASIN[2], (z - BASIN[1]) / BASIN[3])), 0, 1)[h2][..., None]
    V = np.where((m & inner)[..., None], flow * calm * (1 - k) + spin * k, V)
    H = H0 + (H - H0) * lie; print("바뀐 높이", np.abs(H - H0).max().round(1), "숲", float(M[..., 0][own > .9].mean().round(2)), "물낯", {n: round(float(level[P(q)]), 2) for n, q in dict(SPOT, town=(-1660, -236)).items()})
    # 돌둑을 세울 선: 물가에서 1m 안쪽, 도시의 터 안에서만
    walls = []
    for q in find_contours(np.where(isle < 26, 50, rd), 1.0):
        q = nd.gaussian_filter1d(q, 1.2, axis=0, mode="nearest"); i = q.round().astype(int).clip(0, np.array(x.shape) - 1); on = (town[i[:, 0], i[:, 1]] > .55) & (isle[i[:, 0], i[:, 1]] > 34); n = np.flatnonzero(np.diff(np.r_[0, on.astype(int), 0]))
        for a_, e in zip(n[::2], n[1::2]):
            if e - a_ > 6: walls.append(np.stack([ox + q[a_:e, 1] * ST, oz + q[a_:e, 0] * ST], -1)); print("돌둑", walls[-1][0].round(), "→", walls[-1][-1].round(), round(float(np.hypot(*np.diff(walls[-1], axis=0).T).sum())), "m")
    for i, j in names:
        s = np.s_[(j - j0) * N:(j - j0 + 1) * N, (i - i0) * N:(i - i0 + 1) * N]; h = np.s_[(j - j0) * 128:(j - j0 + 1) * 128, (i - i0) * 128:(i - i0 + 1) * 128]; q = np.s_[(j - j0) * 32:(j - j0 + 1) * 32, (i - i0) * 32:(i - i0 + 1) * 32]; f = f"{folder}/{i}_{j}.bin"
        open(f, "wb").write(np.clip((H[s] - LOW) / UNIT, 0, 65535).astype(np.uint16).tobytes() + np.clip(M[s] * 255, 0, 255).astype(np.uint8).tobytes() + np.clip(G[s], 0, 255).astype(np.uint8).tobytes() + K[q].astype(np.uint8).tobytes() + np.clip(W[h], 0, 65535).astype(np.uint16).tobytes() + np.clip(V[h], -127, 127).astype(np.int8).tobytes()); open(f"{raw}/{i}_{j}.done", "w").write("1")
        for o in ("raw", "raw_wind"):
            if os.path.exists(f"{folder}/{o}/{i}_{j}.done"): os.utime(f"{folder}/{o}/{i}_{j}.done")          # 이웃 땅과 함께 쓰는 칸: wood.py와 wind.py가 이것을 처음 상태로 여기지 않게 한다
    b["bridges"] = [q for q in b["bridges"] if np.hypot(q[0] + 1699.7, q[1] + 235.1) > 9]; json.dump(b, open(folder + "/base.json", "w"))          # 밋밋한 옛 다리는 걷고 집이 늘어선 다리를 놓는다
    np.savez(OUT + "/river.npz", H=H.astype(np.float32), at=(ox, oz), wood=M[..., 0].astype(np.float32), rd=rd.astype(np.float32), level=level.astype(np.float32), road=road.astype(np.float32), trail=d.astype(np.float32), town=town.astype(np.float32), flower=flower.astype(np.float32), willow=willow.astype(np.float32), walls=len(walls), canal=l if False else 0, **{f"wall_{n}": l for n, l in enumerate(walls)}, **{f"trail_{n}": l for n, l in enumerate(trails)})


if __name__ == "__main__": main(*sys.argv[1:])
