"""안개 갈대밭(7번 땅)을 나라의 밑땅에 빚는다. gv python reed.py <base.py cells의 폴더>. wood.py, wind.py, river.py, lord.py를 먼저 돌린다(가장자리의 칸을 함께 쓴다). 그다음 ../plan/pack.gd
처음 상태는 <폴더>/raw_reed에 남겨 두고 늘 거기서 시작한다. 자리는 reed_concept.py의 지도와 같다. 높이, 물높이, 갈대, 샛길은 reed.npz에 적어 둔다(reed_places.py, reed_town.py가 읽는다).
샛길의 넷째 값은 널다리인가(1), 그 높이는 셋째 값. 배가 다니는 큰 물길 위에서는 널다리가 둥글게 솟는다."""
import json, os, shutil, sys

from scipy.spatial import cKDTree

import reed_concept as C
from reed_concept import *          # noqa: F403
from wood import LOW, N, ST, UNIT, WIDE

DECK = .55                     # 물낯에서 널다리까지
MERE = -3.4                    # 안개섬이 뜬 호수의 물낯
ARCH = 1.75                    # 큰 물길 위에서 더 솟는 만큼
PADS = [("peat", 46, 40), ("pump", 62, 46), ("herb", 11, 14)]
TRAILS = [[(-1857, 2655), (-1800, 2652), (-1560, 2610), (-1337, 2556), (-1305, 2493)], [(-1800, 2652), (-1700, 2420), (-1480, 2240), (-1310, 2040), (-1052, 1830)], [(-2110, 2560), (-2200, 2330), (-2240, 2000), (-2210, 1605), (-2356, 1040)],
          [(-1933, 2655), (-2040, 2590), (-2110, 2560), SPOT["peat"], (-2560, 2540), SPOT["pump"], (-2900, 2250), (-2930, 1760), (-2944, 1698)], [(-2110, 2560), SPOT["lamp"], (-2120, 2860), (-2290, 3000)],
          [(-1800, 2652), (-1790, 2860), (-1790, 2925), (-1900, 3160), SPOT["herb"]], [SPOT["pump"], (-2872, 2712)], [(-2560, 2540), SPOT["mud"], (-2628, 2935)], [SPOT["herb"], (-2260, 3260), (-2440, 3228)], [(-2200, 2330), (-2104, 2332)], [(-2230, 2080), (-1900, 2020), (-1625, 1905)], [(-1560, 2310), (-1548, 2110)]]


def main(folder):
    b = json.load(open(folder + "/base.json")); i0, i1 = int((C.LEFT - 60 - b["x"]) // WIDE), int((C.RIGHT + 260 - b["x"]) // WIDE); j0, j1 = int((1030 - b["z"]) // WIDE), int((C.END + 60 - b["z"]) // WIDE); raw = folder + "/raw_reed"; os.makedirs(raw, exist_ok=True); names = [(i, j) for j in range(j0, j1 + 1) for i in range(i0, i1 + 1)]
    for i, j in names:
        p, q = f"{folder}/{i}_{j}.bin", f"{raw}/{i}_{j}.bin"; seal = f"{raw}/{i}_{j}.done"
        if not (os.path.exists(q) and os.path.exists(seal) and os.path.getmtime(p) <= os.path.getmtime(seal) + 1): shutil.copy(p, q)
    rd_ = {k: open(f"{raw}/{k[0]}_{k[1]}.bin", "rb").read() for k in names}; W_, H_ = i1 - i0 + 1, j1 - j0 + 1; cat = lambda t, at, n, c: np.vstack([np.hstack([np.frombuffer(rd_[i, j], t, n * n * c, at).reshape(n, n, c) for i in range(i0, i1 + 1)]) for j in range(j0, j1 + 1)])
    a = N * N; H = cat(np.uint16, 0, N, 1)[..., 0] * UNIT + LOW; M = cat(np.uint8, a * 2, N, 4) / 255.; G = cat(np.uint8, a * 6, N, 4).astype(float); K = cat(np.uint8, a * 10, 32, 2).astype(float); W = cat(np.uint16, a * 10 + 2048, 128, 1)[..., 0].astype(float); V = cat(np.int8, a * 10 + 2048 + 32768, 128, 2).astype(float)
    ox, oz = b["x"] + i0 * WIDE, b["z"] + j0 * WIDE; x, z = np.meshgrid(ox + np.arange(W_ * N) * ST, oz + np.arange(H_ * N) * ST, indexing="xy"); x, z = x.astype(float), z.astype(float); H0 = H.copy(); s = SPOT
    f1, f2, f3 = fbm(x * .008, z * .008, 1801, 4), fbm(x * .03, z * .03, 1802, 3), fbm(x * .014, z * .014, 1803, 4); f4 = fbm(x * .07, z * .07, 1806, 3); off = lambda k, sx=1., sz=1.: np.hypot((x - s[k][0]) / sx, (z - s[k][1]) / sz); L = lambda a_, c_, k_: a_ + (c_ - a_) * (k_[..., None] if np.ndim(a_) > np.ndim(k_) else k_)
    rim = np.minimum.reduce([x - C.LEFT + 60 * f1, C.RIGHT - x + 60 * f1, z - C.TOP + 60 * f1, C.END - z + 80 * f1]); own = smooth(0, 120, rim); lie = smooth(0, 50, rim)
    # 물: 가장 가까운 강의 물높이를 따라 낮은 데로 퍼진다(reed_concept.py의 shape와 같은 셈)
    lv = np.repeat(np.repeat(W, 2, 0), 2, 1) * UNIT + LOW; wet0 = (M[..., 2] > .5) & (M[..., 3] < .3); fen0 = wet0 & ~((x < -2700) & (z < 1760)) & (lv < 14) & (rim > -400)
    rd, near = nd.distance_transform_edt(~fen0, return_indices=True); rd *= ST; inn = nd.distance_transform_edt(fen0) * ST; LV = nd.gaussian_filter(np.where(fen0, lv, 0), 1.5)[tuple(near)] / np.maximum(nd.gaussian_filter(fen0 * 1., 1.5)[tuple(near)], .05); LV = nd.gaussian_filter(LV, 6)
    for k, r, sx in C.POOLS:          # 넓은 물은 기울지 않는다. 안개섬의 호수는 종탑과 웅덩이까지 한 물이다
        LV += ((MERE if k in ("isle", "bell", "snake") else float(LV[off(k) < 9].mean())) - LV) * smooth(75, 22, off(k, sx) - r)
    LV = nd.gaussian_filter(LV, 3); low = smooth(9, 3, H - LV); fen = smooth(300, 110, rd + 130 * f1) * low; pool = np.min([off(k, sx) - r + 66 * f3 + 9 * f2 for k, r, sx in C.POOLS], 0); fen = np.maximum(fen, smooth(90, 10, pool)) * lie; turn = np.abs(fbm(x * .006, z * .006, 1804, 4)) * 150 - 5
    bed = LV + .5 + 1.7 * f3 + .5 * f2 + .25 * f4; bed = np.minimum(bed, LV - .7 + np.maximum(turn, 0) * .22 + .7 * (turn > 0)); bed = np.minimum(bed, LV - .6 + np.maximum(pool, -40) * .035 + np.maximum(pool, 0) * .06 + .7 * smooth(0, 6, pool)); bed = np.minimum(bed, LV + 1.5)
    H = H * (1 - fen) + np.minimum(bed, H + .6) * fen
    H = np.where(fen0 & (rim > 0), np.minimum(H, LV - 1.5), H)
    for k, r, h in (("isle", 62, 4.2), ("bell", 24, 1.2), ("herb", 18, 1.1)): p = smooth(r * 1.5, r * .7, off(k) + 12 * f2 + .6 * r * f3); H = np.maximum(H, H * (1 - p) + (LV + h) * p)
    hold = off("village", 1.15) - 74 + 10 * f3; H += (np.minimum(LV - .9 + .25 * f2, H) - H) * smooth(8, -8, hold)          # 마을은 허리 깊이의 물 위에 선다
    H += lie * smooth(4, 20, rd) * (1 - fen) * .5 * f2
    for k, r, e in PADS: d = off(k) + 5 * f2; g = np.median(H[d < r * .8]); H += (g - H) * smooth(r + e, r, d) * .9 * (1 - fen)
    cuts = smooth(.5, .15, np.abs(((x - s["peat"][0]) * .97 + (z - s["peat"][1]) * .24) / 9 % 1 - .5) * 2) * smooth(6, 0, np.maximum(np.abs(x - s["peat"][0]) - 44, np.abs(z - s["peat"][1]) - 30)); cuts *= np.abs(z - s["peat"][1]) > 7; H -= .9 * cuts          # 이탄을 캐낸 골
    slump = smooth(58, 30, off("mud", 1.25) + 12 * f3); H += (np.median(H[off("mud") < 30]) - 1.1 + .5 * f2 + .3 * f4 - H) * slump * lie
    n, _ = nd.label(H < LV - .02); big = np.isin(n, np.flatnonzero(np.bincount(n.ravel()) > 10)[1:]); wet = (wet0 | ((fen > .3) & big)) & (rim > 0) | wet0; H = np.where((fen > .3) & ~wet & (H < LV + .12), LV + .12, H)
    # 샛길과 널다리
    hs = nd.gaussian_filter(H, 1.3); deep = wet0 & (inn > 0); cost = (1 + (np.hypot(*np.gradient(hs, ST)) * 9) ** 2 + 1.6 * wet + 5 * nd.maximum_filter(deep, 3)) * np.exp(.5 * f1 + .4 * f2); cost[(wet0 & ~fen0)] = 900; P = lambda q: (int(round((q[1] - oz) / ST)), int(round((q[0] - ox) / ST))); trails = []
    for s_ in TRAILS:
        l = []
        for p_, e in zip(s_, s_[1:]): q = np.array(route_through_array(cost, P(p_), P(e), fully_connected=True, geometric=True)[0]); cost[q[:, 0], q[:, 1]] *= .45; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 3, axis=0, mode="nearest"); w_ = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))] * ST; kp = np.r_[True, np.diff(w_) > 1e-6]; t = np.arange(0, w_[-1], 2.); q = np.stack([np.interp(t, w_[kp], q[kp, k_]) for k_ in (0, 1)], -1); at = lambda a_: nd.map_coordinates(a_ * 1., q.T, order=1)
        g, w, dp, fe = at(H), at(LV), at(nd.binary_dilation(deep) & fen0), at(fen); on = nd.binary_closing(np.r_[[False] * 4, (g < w + .25) & (fe > .2), [False] * 4], iterations=4)[4:-4]; n, m = nd.label(on)
        for i in range(1, m + 1):
            if (n == i).sum() < 4: on[n == i] = False
        y = nd.gaussian_filter1d(at(hs), 5, mode="nearest"); y = np.where(fe > .2, np.maximum(y, w + .32), y); up, dn = y.copy(), y.copy()
        for r in (range(1, len(y)), range(len(y) - 2, -1, -1)):
            e = -1 if r.step > 0 else 1
            for i in r: up[i] = min(up[i], up[i + e] + .8); dn[i] = max(dn[i], dn[i + e] - .8)
        y = (up + dn) / 2; hump = nd.gaussian_filter1d(nd.maximum_filter1d((dp > .4) * 1., 9), 3.2); y = np.where(on, w + DECK + ARCH * hump, y); trails.append(np.stack([ox + q[:, 1] * ST, oz + q[:, 0] * ST, y, on], -1)); print("샛길", s_[0], "→", s_[-1], round(w_[-1]), "m, 널다리", int(on.sum() * 2), "m, 비탈", round(float(np.abs(np.gradient(y, 2)).max()), 2))
    t = np.concatenate(trails); flat = np.stack([x.ravel(), z.ravel()], -1); dry = t[t[:, 3] < .5]; near_ = lambda p: (lambda r: (np.where(r[0] < 30, r[0], 99).reshape(x.shape), np.where(r[0] < 30, r[1], 0)))(cKDTree(p[:, :2]).query(flat, distance_upper_bound=30))
    d, k = near_(dry); ty = dry[k, 2].reshape(x.shape); H += (ty - H) * smooth(7 + 1.4 * np.minimum(np.abs(H - ty), 9), 1.8, d) * (d < 30) * ~deep; db, _ = near_(t); wet &= ~((d < 3.5) & ~deep); trod = smooth(3.4, .8, d + .8 * f4) * ~wet
    ends = np.array([q[i] for q in trails for i in range(len(q)) if q[i, 3] > .5 and (i == 0 or i == len(q) - 1 or q[i - 1, 3] < .5 or q[i + 1, 3] < .5)]); d, k = near_(ends); H = np.where((d < 5) & ~deep, np.maximum(H, LV + DECK - .5 - .12 * np.maximum(d - 2, 0)), H)          # 널다리의 양 끝은 흙에 닿는다
    # 덮개와 빛깔
    shore = nd.distance_transform_edt(~wet) * ST - nd.distance_transform_edt(wet) * ST; gz, gx = np.gradient(nd.gaussian_filter(H, .8), ST); tilt = np.hypot(gx, gz)
    wood = smooth(-.12, .2, f1 * .8 + .35 * f2 + .5 * (M[..., 0] > .5) - .22) * smooth(1.05, .7, tilt) * smooth(6, 18, shore) * (1 - .9 * fen) * smooth(3, 7, db)
    for k_, r in (("peat", 90), ("pump", 120), ("mud", 84), ("lotus", 90), ("heron", 60), ("herb", 34)): wood = wood * smooth(r, r * 1.4, off(k_) + 14 * f2)
    depth = np.where(wet, LV - H, -(H - LV)); reed = fen * smooth(-.3, .1, f3 + .5 * f2 + .28) * smooth(1.25, .7, depth) * smooth(-1.1, -.5, depth) * smooth(1.6, 3.2, db) * ~deep * smooth(0, 14, hold) * (1 - .8 * smooth(70, 45, off("lotus", 1.5))) * smooth(20, 34, off("bell")) * smooth(30, 52, off("isle")) * (1 - slump)
    for k_, r in (("heron", 30), ("herb", 16), ("snake", 34), ("fly", 30)): reed = reed * (.25 + .75 * smooth(r, r * 1.5, off(k_) + 9 * f3))
    M[..., 0] = L(M[..., 0], np.clip(wood * .9, 0, 1), own); M[..., 1] = L(M[..., 1], np.clip(smooth(.55, .95, tilt + .25 * f4) * (shore > 3), 0, 1), own); M[..., 2] = np.where(own > 0, np.maximum(np.where(wet, .95, 0), L(M[..., 2], smooth(5, 0, shore) * .5, own)), M[..., 2]); M[..., 2] = np.where(~wet & (M[..., 2] > .49), .49, M[..., 2])
    worn = np.max([smooth(r + 8, r - 5, off(k_) + 9 * f2 + 5 * f4) for k_, r in (("pump", 12), ("herb", 7), ("bell", 9))], 0) * (shore > 1); field = smooth(5, 0, np.maximum(np.abs(x - s["peat"][0]) - 46, np.abs(z - s["peat"][1]) - 32) + 3 * f2)
    M[..., 3] = np.where(wet, 0, np.maximum.reduce([M[..., 3] * (1 - .0 * own), trod * lie, .8 * worn * own, field * own * np.where(cuts > .3, .95, .72), .95 * slump * own]))
    c_ = np.zeros(x.shape + (3,)) + [156., 166., 100.]; c_ = L(c_, np.array([190., 180., 112.]), np.clip(.4 + .9 * f1, 0, 1)); c_ = L(c_, np.array([126., 140., 82.]), fen * .85); c_ = L(c_, np.array([72., 56., 44.]), np.clip(field * 1.1, 0, 1) * .9); c_ = L(c_, np.array([104., 86., 66.]), slump * .9)
    G[..., :3] = L(G[..., :3], c_, own); G[..., 3] *= 1 - own; s8 = np.s_[4::8, 4::8]; K[..., 0] = L(K[..., 0], 255 * np.clip(.22 + .5 * f1, 0, 1)[s8], own[s8]); K[..., 1] = L(K[..., 1], 255 * np.clip(.3 + .4 * f2, 0, 1)[s8], own[s8])
    m = (nd.minimum_filter(shore, 5)[::2, ::2] < 2) & (own > 0)[::2, ::2] & ~nd.binary_dilation(wet0 & ~fen0, iterations=4)[::2, ::2] & (fen > .02)[::2, ::2]; W = np.where(m, (LV[::2, ::2] - LOW) / UNIT, W); V = np.where((m & ~nd.binary_dilation(wet0, iterations=2)[::2, ::2])[..., None], 0, V)
    H = H0 + (H - H0) * np.where(d < 99, 1, lie); print("바뀐 높이", np.abs(H - H0).max().round(1), "물", round(float(wet[own > .9].mean()), 2), "갈대", round(float(reed[own > .9].mean()), 2), "숲", round(float(M[..., 0][own > .9].mean()), 2), "물높이/땅", {n: (round(float(LV[P(q)]), 2), round(float(H[P(q)]), 2)) for n, q in SPOT.items()})
    for i, j in names:
        s_ = np.s_[(j - j0) * N:(j - j0 + 1) * N, (i - i0) * N:(i - i0 + 1) * N]; h = np.s_[(j - j0) * 128:(j - j0 + 1) * 128, (i - i0) * 128:(i - i0 + 1) * 128]; q = np.s_[(j - j0) * 32:(j - j0 + 1) * 32, (i - i0) * 32:(i - i0 + 1) * 32]; f = f"{folder}/{i}_{j}.bin"
        open(f, "wb").write(np.clip((H[s_] - LOW) / UNIT, 0, 65535).astype(np.uint16).tobytes() + np.clip(M[s_] * 255, 0, 255).astype(np.uint8).tobytes() + np.clip(G[s_], 0, 255).astype(np.uint8).tobytes() + K[q].astype(np.uint8).tobytes() + np.clip(W[h], 0, 65535).astype(np.uint16).tobytes() + np.clip(V[h], -127, 127).astype(np.int8).tobytes()); open(f"{raw}/{i}_{j}.done", "w").write("1")
        for o in ("raw", "raw_wind", "raw_river", "raw_lord"):
            if os.path.exists(f"{folder}/{o}/{i}_{j}.done"): os.utime(f"{folder}/{o}/{i}_{j}.done")
    u = np.s_[int((C.TOP - oz) / ST):int((C.END - oz) / ST) + 1, int((C.LEFT - ox) / ST):int((C.RIGHT - ox) / ST) + 1]; murk = nd.gaussian_filter(np.maximum(fen, slump), 2); Image.fromarray(np.clip(np.stack([reed, murk, nd.gaussian_filter(np.maximum(field, slump), 1)], -1)[u] * 255, 0, 255).astype(np.uint8)).save(HERE + "/../../game/fen/reeds.png"); print("갈대 그림", reed[u].shape, "처음", x[u][0, 0], z[u][0, 0])
    np.savez(OUT + "/reed.npz", H=H.astype(np.float32), at=(ox, oz), wood=M[..., 0].astype(np.float32), shore=shore.astype(np.float32), level=LV.astype(np.float32), reed=reed.astype(np.float32), fen=fen.astype(np.float32), trail=db.astype(np.float32), deep=deep, **{f"trail_{n}": l for n, l in enumerate(trails)})


if __name__ == "__main__": main(*sys.argv[1:])
