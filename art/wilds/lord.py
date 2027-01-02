"""서쪽 영주의 땅(6번 땅)을 나라의 밑땅에 빚는다. gv python lord.py <base.py cells의 폴더>. wood.py, wind.py, river.py를 먼저 돌린다(동쪽 가장자리의 칸을 함께 쓴다). 그다음 ../plan/pack.gd
처음 상태는 <폴더>/raw_lord에 남겨 두고 늘 거기서 시작한다. 자리는 lord_concept.py의 지도와 같다. 높이와 샛길은 lord.npz에 적어 둔다(lord_places.py, lord_town.py가 읽는다)."""
import json, os, shutil, sys

from scipy.spatial import cKDTree

import lord_concept as C
from lord_concept import *          # noqa: F403
from wood import LOW, N, ST, UNIT, WIDE, mark

KEEP = (-3835., 1420., 98.)          # 옛 성의 마당과 그 높이
FLOOR = 88.                          # 지하의 큰 방. 동쪽 산허리의 문으로 들어가 서쪽의 층계로 마당에 오른다. 아래는 옛 성에서 +x로 잰 자리: 시작, 끝, 반폭
ROOM, PASS, STAIR = (14, 50, 11.), (46, 84, 6.2), (-8, 18, 6.2)
BRIDGES = [(-3235., 504., .45, 1.50, 26.), (-2928., 826., -3.6, -.585, 26.)]          # 개울을 건너는 작은 돌다리: 자리, 마루의 높이, 방향, 길이
ROPE = [(-3650., 1222.), (-3690., 1302.)]
PADS = [("town", 60, 60), ("maze", 62, 40), ("joust", 74, 40), ("pumpkin", 60, 60), ("knights", 44, 30), ("hawk", 17, 20), ("lodge", 27, 24), ("bees", 30, 40), ("crow", 10, 16), ("rose", 12, 20)]
TRAILS = [[(-3384, 744), (-3330, 735), (-3262, 690), (-3235.9, 518), (-3234, 490), (-3190, 440), (-3150, 200), (-3080, -60)], [(-3262, 690), (-3190, 800), (-3160, 905)], [(-2985, 890), (-2952, 850), (-2940, 834)], [(-2916, 818), (-2900, 810), (-2810, 800), (-2660, 860)], [(-3262, 730), (-3250, 850), (-3245, 915)],
          [(-3250, 850), (-3150, 1000), (-3150, 1180), (-3120, 1318), (-3200, 1400), (-3290, 1500), (-3415, 1590)], [(-3384, 746), (-3380, 775), (-3392, 805), (-3430, 822), (-3560, 850), (-3625, 975), (-3610, 1130), ROPE[0]], [ROPE[1], (-3715, 1342), (KEEP[0] + 94, KEEP[1])],
          [(-3384, 742), (-3380, 712), (-3390, 680), (-3430, 648), (-3560, 640), (-3700, 470), SPOT["knights"], (-3900, 380), (-3985, 270), (-4060, 90)], [(-3110, 300), (-3350, 50), (-3480, -60), (-3560, -250)], [(-2900, 60), SPOT["rose"]], [(-3700, -225), (-3828, -320)]]


def main(folder):
    b = json.load(open(folder + "/base.json")); i0, i1 = int((C.LEFT - 60 - b["x"]) // WIDE), int((C.RIGHT - b["x"]) // WIDE); j0, j1 = int((C.TOP - 60 - b["z"]) // WIDE), int((C.END + 60 - b["z"]) // WIDE); raw = folder + "/raw_lord"; os.makedirs(raw, exist_ok=True); names = [(i, j) for j in range(j0, j1 + 1) for i in range(i0, i1 + 1)]
    for i, j in names:
        p, q = f"{folder}/{i}_{j}.bin", f"{raw}/{i}_{j}.bin"; seal = f"{raw}/{i}_{j}.done"
        if not (os.path.exists(q) and os.path.exists(seal) and os.path.getmtime(p) <= os.path.getmtime(seal) + 1): shutil.copy(p, q)
    rd_ = {k: open(f"{raw}/{k[0]}_{k[1]}.bin", "rb").read() for k in names}; W_, H_ = i1 - i0 + 1, j1 - j0 + 1; cat = lambda t, at, n, c: np.vstack([np.hstack([np.frombuffer(rd_[i, j], t, n * n * c, at).reshape(n, n, c) for i in range(i0, i1 + 1)]) for j in range(j0, j1 + 1)])
    a = N * N; H = cat(np.uint16, 0, N, 1)[..., 0] * UNIT + LOW; M = cat(np.uint8, a * 2, N, 4) / 255.; G = cat(np.uint8, a * 6, N, 4).astype(float); K = cat(np.uint8, a * 10, 32, 2).astype(float); W = cat(np.uint16, a * 10 + 2048, N // 2, 1)[..., 0].astype(float); V = cat(np.int8, a * 10 + 2048 + a // 2, N // 2, 2).astype(float)
    ox, oz = b["x"] + i0 * WIDE, b["z"] + j0 * WIDE; x, z = np.meshgrid(ox + np.arange(W_ * N) * ST, oz + np.arange(H_ * N) * ST, indexing="xy"); x, z = x.astype(float), z.astype(float); H0 = H.copy()
    f1, f2, f3 = fbm(x * .008, z * .008, 1701, 4), fbm(x * .03, z * .03, 1702, 3), fbm(x * .07, z * .07, 1703, 3)
    rim = np.minimum.reduce([x - C.LEFT + 90 * f1, C.RIGHT + 30 - x + 60 * f1, z - C.TOP + 80 * f1, C.END + 20 - z + 80 * f1]); own = smooth(0, 120, rim); lie = smooth(0, 50, rim)
    way = np.load(OUT + "/ways.npz"); p, c, big = way["p"], 0, []
    for n in way["n"]: l = p[c:c + n]; c += n; m = (l[:, 0] > ox) & (l[:, 0] < ox + W_ * WIDE) & (l[:, 1] > oz) & (l[:, 1] < oz + H_ * WIDE); m.any() and big.append(l[m][:, :4])
    road = nd.distance_transform_edt(~mark([l for l in big if len(l) > 1], x.shape, ox, oz)) * ST; s = SPOT; off = lambda k, sx=1., sz=1.: np.hypot((x - s[k][0]) / sx, (z - s[k][1]) / sz); L = lambda a_, c_, k_: a_ + (c_ - a_) * (k_ if np.ndim(a_) == np.ndim(k_) else k_[..., None])
    wet0 = (M[..., 2] > .5) & (M[..., 3] < .3); rd = nd.distance_transform_edt(~wet0) * ST - nd.distance_transform_edt(wet0) * ST; dry = smooth(2, 18, rd); hush = smooth(5, 22, road); H += lie * dry * hush * (.5 * f2 + .25 * f3)
    # 성의 둔덕과 평평한 터
    top = float(H[off("castle") < 20].mean()) + 7; H += (top - H) * smooth(104, 60, off("castle") + 9 * f2) * dry
    for k, r, e in PADS: d = off(k) + 5 * f2; g = np.median(H[d < r * .8]); H += (g - H) * smooth(r + e, r, d) * .97 * dry * hush
    # 줄다리 밑의 골짜기: 양 끝의 벼랑은 그대로 두고 사이만 깊게 판다
    u, v = (x - s["rope"][0]) * -.447 + (z - s["rope"][1]) * .894, (x - s["rope"][0]) * .894 + (z - s["rope"][1]) * .447; ends = [float(np.median(H[np.hypot(x - q[0], z - q[1]) < 7])) for q in ROPE]; deck = max(ends); bend = smooth(22, 70, np.abs(v)); u_ = u + bend * (5 * f2 + 34 * f1 + 26 * np.sin(v / 52. + .6) * smooth(30, 110, np.abs(v))); far = np.where(v > 0, .62, 1.) * np.abs(v); girth = 1 + bend * (.30 * np.sin(v / 31.) + .5 * f1)
    for q, e in zip(ROPE, ends): H += (min(e + 3, max(e, deck - 5)) - H) * smooth(26, 9, np.hypot(x - q[0], z - q[1]))
    gorge = smooth(42, 18, np.abs(u_) / girth) * smooth(240, 50, far); H -= 30 * gorge; crag = np.exp(-((np.abs(u_) / girth - 31) / 9) ** 4) * smooth(200, 60, far)
    # 별똥별 구덩이
    pit = off("star") + 7 * f2; g = float(np.median(H[pit < 60])); H += (g - H) * smooth(74, 50, pit) * .6; H += -11 * bell(pit, 34) + 5.5 * bell(pit - 56, 15); scar = smooth(64, 30, pit)
    # 백조의 연못
    pond = off("swan", 1.5) - 52 + 12 * f2; near = off("swan") < 60; level = float(np.percentile(H[near], 12)) + .5; H = np.where(pond < 0, level - .25 - 2.6 * smooth(0, -24, pond), H + (level + .3 + .05 * pond - H) * smooth(64, 4, pond)); print("연못의 물낯", round(level, 2))
    # 산꼭대기의 옛 성: 마당을 고르고 지하의 방이 들어갈 자리를 비운다. 벽과 지붕은 모형(oldhall)
    a_, c_ = x - KEEP[0], z - KEEP[1]; box = lambda r: np.maximum(np.maximum(r[0] - a_, a_ - r[1]), np.abs(c_) - r[2]); slot = np.minimum.reduce([box(ROOM), box(PASS), box(STAIR)]); yard = np.minimum(np.hypot(a_ + 32, c_) - 32, np.maximum(np.maximum(-34 - a_, a_ - 52), np.abs(c_) - 26)) + 3 * f2
    H += (KEEP[2] - H) * smooth(26, 0, yard); fore = np.maximum(np.maximum(70 - a_, a_ - 100), np.abs(c_) - 9); H += (FLOOR - .1 - H) * smooth(16, 0, fore); cut = smooth(4, 0, np.maximum(np.maximum(62 - a_, a_ - 84), np.abs(c_) - 8)); H = H + (np.minimum(H, FLOOR - .1) - H) * cut
    ramp = np.interp(a_, [-8, -4, 16], [KEEP[2] - .5, KEEP[2] - .5, FLOOR - .6]); H = np.where(slot < 0, np.where(a_ < 16, np.minimum(ramp, H) - .3, FLOOR - .6), H); hall = smooth(3, 0, slot)
    wet = (wet0 & (rd < 0)) | (pond < 1); cliff = np.maximum(crag, 0); hs = nd.gaussian_filter(H, 1.3); cost = (1 + (np.hypot(*np.gradient(hs, ST)) * 9) ** 2 + 120 * nd.maximum_filter(wet, 3)) * np.exp(.5 * f1 + .4 * f2); cost[road < 5] *= .5; cost[np.min([np.hypot(x - q[0], z - q[1]) for q in BRIDGES], 0) < 13] = .6; cost[(gorge > .3) | (slot < 3) | (pit < 34)] = 900; P = lambda q: (int(round((q[1] - oz) / ST)), int(round((q[0] - ox) / ST))); trails = []
    for s_ in TRAILS:
        l = []
        for p_, e in zip(s_, s_[1:]): q = np.array(route_through_array(cost, P(p_), P(e), fully_connected=True, geometric=True)[0]); cost[q[:, 0], q[:, 1]] *= .45; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 2.5, axis=0, mode="nearest"); w_ = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))] * ST; kp = np.r_[True, np.diff(w_) > 1e-6]; t = np.arange(0, w_[-1], 3.); q = np.stack([np.interp(t, w_[kp], q[kp, k_]) for k_ in (0, 1)], -1); y = nd.gaussian_filter1d(nd.map_coordinates(hs, q.T, order=1), 4, mode="nearest"); up, dn = y.copy(), y.copy()
        for r in (range(1, len(y)), range(len(y) - 2, -1, -1)):
            e = -1 if r.step > 0 else 1
            for i in r: up[i] = min(up[i], up[i + e] + 1.2); dn[i] = max(dn[i], dn[i + e] - 1.2)
        y = (up + dn) / 2; trails.append(np.stack([ox + q[:, 1] * ST, oz + q[:, 0] * ST, y], -1)); print("샛길", s_[0], "→", s_[-1], round(w_[-1]), "m, 비탈", round(float(np.abs(np.gradient(y, 3)).max()), 2), "물", int(wet[q[:, 0].round().astype(int), q[:, 1].round().astype(int)].sum()))
    t = np.concatenate(trails); d, k = cKDTree(t[:, :2]).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=30); hit = d < 30; d = np.where(hit, d, 99).reshape(x.shape); ty = t[np.where(hit, k, 0), 2].reshape(x.shape); H += (ty - H) * smooth(8 + 1.4 * np.minimum(np.abs(H - ty), 9), 1.8, d) * smooth(3, 7, road) * hit.reshape(x.shape) * (1 - smooth(.1, .3, gorge)) * smooth(1, 4, slot) * ~wet; trod = smooth(3.4, .8, d + .8 * f3) * ~wet * (1 - smooth(.1, .3, gorge))
    for q in BRIDGES:          # 다리로 오르는 비탈
        e = np.cos(q[3]) * (x - q[0]) + np.sin(q[3]) * (z - q[1]); o = np.abs(-np.sin(q[3]) * (x - q[0]) + np.cos(q[3]) * (z - q[1])); t_ = np.abs(e) - q[4] / 2; H += np.maximum(q[2] - .12 - .11 * np.maximum(t_, 0) - H, 0) * smooth(9, 3.5, o) * (t_ > -3.5) * (t_ < 24); rel = W[int((q[1] - oz) / 8), int((q[0] - ox) / 8)] * UNIT + LOW; print("다리", q, "물", round(rel, 2))
        b["bridges"] = [v for v in b["bridges"] if np.hypot(v[0] - q[0], v[1] - q[1]) > 20] + [[q[0], q[1], q[2], q[3], q[4], 2.2, round(float(rel), 2), 7.]]
    # 덮개: 나무, 바위, 물가, 밟힌 흙
    gz, gx = np.gradient(nd.gaussian_filter(H, .8), ST); tilt = np.hypot(gx, gz); hunt = bell(np.hypot((x + 3420) / 1.5, z + 20) + 80 * f1, 330); rose = np.clip(1.5 * bell(off("rose", 1.4) + 50 * f1, 105), 0, 1); shore = np.minimum(rd, pond)
    wood = smooth(-.12, .2, f1 * .8 + .35 * f2 + .55 * (M[..., 0] > .5) - .28 + .35 * hunt) * smooth(1.05, .7, tilt) * smooth(6, 16, shore) * (1 - .9 * rose) * smooth(3, 7, d) * smooth(4, 9, road) * (gorge < .2) * (slot > 4)
    for k, r in (("castle", 108), ("town", 100), ("joust", 96), ("maze", 84), ("hawk", 32), ("lodge", 42), ("swan", 84), ("old", 74), ("knights", 66), ("star", 74), ("pumpkin", 92), ("bees", 62), ("crow", 20)): wood = wood * smooth(r, r * 1.45, off(k) + 22 * f2)
    M[..., 0] = L(M[..., 0], np.clip(wood * .9, 0, 1), own); M[..., 1] = L(M[..., 1], np.clip(np.maximum.reduce([smooth(.55, .95, tilt + .25 * f3) * (shore > 3), crag, .5 * smooth(70, 100, H) * smooth(.15, .5, f2 + .5 * f3), 1. * smooth(60, 40, pit + 8 * f3)]), 0, 1), own); M[..., 2] = L(M[..., 2], np.maximum(M[..., 2], smooth(5, -1, pond) * .95), lie)
    worn = np.max([smooth(r + 8, r - 5, off(k) + 9 * f2 + 5 * f3) for k, r in (("town", 34), ("lodge", 14), ("hawk", 8), ("knights", 24), ("bees", 7), ("crow", 6))], 0) * (shore > 2); ring = smooth(8, 2, np.maximum(np.abs(x - s["joust"][0]) - 46, np.abs(z - s["joust"][1]) - 9) + 2 * f2); field = smooth(4, 0, np.maximum(np.abs(x - s["pumpkin"][0]) - 46, np.abs(z - s["pumpkin"][1]) - 34) + 3 * f2)
    mown = np.maximum.reduce([smooth(53, 50, off("maze")), smooth(6, 0, np.maximum(np.abs(x - s["joust"][0]) - 64, np.abs(z - s["joust"][1] - 1) - 24) + 4 * f2), smooth(50, 46, off("castle")), smooth(34, 28, off("knights"))])          # 짧게 깎은 잔디
    M[..., 3] = np.where(wet, M[..., 3] * ~(pond < 1), np.maximum.reduce([M[..., 3], trod * lie, np.where(off("knights") < 60, .5, .86) * worn * own, .9 * ring * own, .34 * mown * own, .86 * smooth(50, 44, off("castle")) * smooth(.0, .35, f2 + .6 * f3) * own, (.30 + .3 * smooth(-.1, .3, f2 + .7 * f3)) * field * own, .8 * hall * own, .7 * smooth(6, 0, yard) * smooth(-.1, .3, f2 + .5 * f3)]))
    c_ = np.zeros(x.shape + (3,)) + [160., 174., 98.]; c_ = L(c_, np.array([198., 188., 112.]), np.clip(.45 + .9 * f1, 0, 1)); c_ = L(c_, np.array([148., 160., 92.]), .55 * hunt); c_ = L(c_, np.array([138., 170., 86.]), np.clip(rose * 1.6, 0, .9)); c_ = L(c_, np.array([204., 156., 78.]), .6 * bell(off("pumpkin", 1.2) + 26 * f1, 74)); c_ = L(c_, np.array([140., 172., 88.]), smooth(50, 8, shore) * .7); c_ = L(c_, np.array([120., 104., 96.]), scar); c_ = L(c_, np.array([170., 166., 128.]), smooth(66, 98, H) * .7)
    G[..., :3] = L(G[..., :3], c_, own); G[..., 3] *= 1 - own; s8 = np.s_[4::8, 4::8]; K[..., 0] = L(K[..., 0], 255 * np.clip(.22 + .5 * f1, 0, 1)[s8], own[s8]); K[..., 1] = L(K[..., 1], 255 * np.clip(.15 + .4 * f2 + .4 * hunt, 0, 1)[s8], own[s8])
    m = (pond[::2, ::2] < 7); W = np.where(m, (level - LOW) / UNIT, W); V = np.where(m[..., None], 0, V)
    H = H0 + (H - H0) * lie; print("바뀐 높이", np.abs(H - H0).max().round(1), "숲", float(M[..., 0][own > .9].mean().round(2)), "높이", {n: round(float(H[P(q)]), 1) for n, q in dict(SPOT, **{"rope0": ROPE[0], "rope1": ROPE[1]}).items()})
    for i, j in names:
        s = np.s_[(j - j0) * N:(j - j0 + 1) * N, (i - i0) * N:(i - i0 + 1) * N]; h = np.s_[(j - j0) * 128:(j - j0 + 1) * 128, (i - i0) * 128:(i - i0 + 1) * 128]; q = np.s_[(j - j0) * 32:(j - j0 + 1) * 32, (i - i0) * 32:(i - i0 + 1) * 32]; f = f"{folder}/{i}_{j}.bin"
        open(f, "wb").write(np.clip((H[s] - LOW) / UNIT, 0, 65535).astype(np.uint16).tobytes() + np.clip(M[s] * 255, 0, 255).astype(np.uint8).tobytes() + np.clip(G[s], 0, 255).astype(np.uint8).tobytes() + K[q].astype(np.uint8).tobytes() + np.clip(W[h], 0, 65535).astype(np.uint16).tobytes() + np.clip(V[h], -127, 127).astype(np.int8).tobytes()); open(f"{raw}/{i}_{j}.done", "w").write("1")
        for o in ("raw", "raw_wind", "raw_river"):
            if os.path.exists(f"{folder}/{o}/{i}_{j}.done"): os.utime(f"{folder}/{o}/{i}_{j}.done")          # 이웃 땅과 함께 쓰는 칸: wood.py와 wind.py가 이것을 처음 상태로 여기지 않게 한다
    json.dump(b, open(folder + "/base.json", "w"))
    np.savez(OUT + "/lord.npz", H=H.astype(np.float32), at=(ox, oz), wood=M[..., 0].astype(np.float32), shore=shore.astype(np.float32), road=road.astype(np.float32), trail=d.astype(np.float32), rose=rose.astype(np.float32), hunt=hunt.astype(np.float32), pond=pond.astype(np.float32), level=level, **{f"trail_{n}": l for n, l in enumerate(trails)})


if __name__ == "__main__": main(*sys.argv[1:])
