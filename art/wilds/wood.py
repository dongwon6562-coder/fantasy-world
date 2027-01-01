"""고목 숲(3번 땅)을 나라의 밑땅에 빚는다. gv python wood.py <base.py cells의 폴더>   → 그 폴더의 칸을 고쳐 쓰고, 샛길과 자리를 OUT/wood.npz에 적는다. 그다음 ../plan/pack.gd
칸은 4m 격자 그대로다. 처음 상태는 <폴더>/raw에 남겨 두고 늘 거기서 시작하므로 몇 번을 돌려도 같다. 자리는 wood_concept.py의 지도와 같다."""
import glob, json, os, shutil, sys

import numpy as np
from scipy import ndimage as nd
from skimage.graph import route_through_array

import wood_concept as C
from concept import *          # noqa: F403

OUT = os.environ.get("OUT_DIR", "/root/build") + "/wilds"; LOW, UNIT, N, ST, WIDE = -80., .02, 256, 4, 1024
SPOT, TOWN, POOL, POOLW = dict(C.SPOT), C.TOWN, C.POOL, C.POOLW
DRAIN = [(-955, 1500, 12.45), (-945, 1560, 12.3), (-925, 1620, 11.3), (-950, 1700, 9.9), (-930, 1764, 9.0)]
# 터: 자리, 반지름, 풀리는 폭
PADS = [("camp", 34, 26), ("witch", 11, 14), ("tower", 8, 14), ("face", 15, 20), ("stag", 26, 26), ("mother", 22, 26), ("bear", 9, 10), ("rot", 12, 20), ("glow", 12, 18)]
TRAILS = [[(38, 440), (-10, 452), SPOT["camp"]], [(-505, 1080), (-400, 1130), SPOT["mother"]], [SPOT["mother"], SPOT["witch"]], [(-505, 905), (-600, 860), SPOT["tower"]], [(-505, 905), SPOT["face"], SPOT["stag"]], [SPOT["face"], SPOT["glow"]], [(-500, 1180), (-600, 1262), (-760, 1290), (-838, 1312)], [SPOT["glow"], (-1090, 1310), (-1085, 1392)], [(-650, 1690), SPOT["rot"]], [(-655, 1715), (-800, 1835), SPOT["fire"]], [SPOT["tower"], (-470, 620), SPOT["web"]], [SPOT["web"], SPOT["bear"], SPOT["stag"]], [SPOT["witch"], SPOT["rot"]]]


def main(folder):
    b = json.load(open(folder + "/base.json")); i0, i1 = int((C.LEFT - 60 - b["x"]) // WIDE), int((C.RIGHT - b["x"]) // WIDE); j0, j1 = int((C.TOP - b["z"]) // WIDE), int((C.END + 60 - b["z"]) // WIDE); raw = folder + "/raw"; os.makedirs(raw, exist_ok=True); names = [(i, j) for j in range(j0, j1 + 1) for i in range(i0, i1 + 1)]
    for i, j in names:
        p, q = f"{folder}/{i}_{j}.bin", f"{raw}/{i}_{j}.bin"; seal = f"{raw}/{i}_{j}.done"
        if not (os.path.exists(q) and os.path.exists(seal) and os.path.getmtime(p) <= os.path.getmtime(seal) + 1): shutil.copy(p, q)          # base.py가 새로 구운 칸이면 처음 상태를 다시 적는다
    rd = {k: open(f"{raw}/{k[0]}_{k[1]}.bin", "rb").read() for k in names}; W_, H_ = i1 - i0 + 1, j1 - j0 + 1; cat = lambda t, at, n, c: np.vstack([np.hstack([np.frombuffer(rd[i, j], t, n * n * c, at).reshape(n, n, c) for i in range(i0, i1 + 1)]) for j in range(j0, j1 + 1)])
    a = N * N; H = cat(np.uint16, 0, N, 1)[..., 0] * UNIT + LOW; M = cat(np.uint8, a * 2, N, 4) / 255.; G = cat(np.uint8, a * 6, N, 4).astype(float); K = cat(np.uint8, a * 10, 32, 2).astype(float); W = cat(np.uint16, a * 10 + 2048, N // 2, 1)[..., 0].astype(float); V = cat(np.int8, a * 10 + 2048 + a // 2, N // 2, 2).astype(float)
    ox, oz = b["x"] + i0 * WIDE, b["z"] + j0 * WIDE; x, z = np.meshgrid(ox + np.arange(W_ * N) * ST, oz + np.arange(H_ * N) * ST, indexing="xy"); x, z = x.astype(float), z.astype(float); H0 = H.copy()
    f1, f2, f3 = fbm(x * .008, z * .008, 1301, 4), fbm(x * .03, z * .03, 1302, 3), fbm(x * .07, z * .07, 1303, 3)
    # 이 고장의 안쪽. 가장자리에서는 밑땅으로 스민다
    rim = np.minimum.reduce([x - C.LEFT + 90 * f1, 52 - x + 24 * f1, z - 150 + 50 * f1, C.END + 20 - z + 80 * f1]); own = smooth(0, 120, rim); lie = smooth(0, 50, rim)
    way = np.load(OUT + "/ways.npz"); p, c, big = way["p"], 0, []
    for n in way["n"]: l = p[c:c + n]; c += n; m = (l[:, 0] > ox) & (l[:, 0] < ox + W_ * WIDE) & (l[:, 1] > oz) & (l[:, 1] < oz + H_ * WIDE); m.any() and big.append(l[m][:, :4])
    far_ = lambda ls: nd.distance_transform_edt(~mark(ls, x.shape, ox, oz), return_indices=True)
    # 호수, 넘치는 개울, 두 골짜기
    pd = np.min([np.hypot((x - q[0]) / 1.15, z - q[1]) - q[2] for q in POOL], 0) + 34 * f1 + 8 * f2; H = np.where(pd < 0, POOLW - .1 - 4.4 * smooth(0, -58, pd), POOLW + .2 + (np.maximum(H, POOLW + .25) - POOLW - .2) * smooth(0, 80, pd)) * (pd < 80) + H * (pd >= 80)
    dd, dy, _ = river(DRAIN, x, z); dd = dd + 1.2 * f3; u = (dd < 60) & (pd > 2); H = np.where(u, np.where(dd < 3.2, dy - .75, dy + .15 + (np.maximum(H, dy + .2) - dy - .15) * smooth(3.2, 26 + 2 * np.clip(H - dy, 0, 14), dd)), H)
    wd = np.hypot(x - SPOT["web"][0], (z - SPOT["web"][1]) / 1.9) + 26 * f1; H -= 15 * bell(wd, 46); gd = np.hypot((x - SPOT["glow"][0]) / 1.4, z - SPOT["glow"][1]) + 26 * f1; H -= 9 * bell(gd, 60)
    wet0 = (M[..., 2] > .5) & (M[..., 3] < .3); dry = smooth(0, 14, np.minimum(pd, dd - 3)) * (1 - nd.gaussian_filter(wet0.astype(float), 1.5)).clip(0, 1); road = far_(big)[0] * ST; H += lie * dry * smooth(4, 16, road) * (.55 * f2 + .5 * f3)          # 뿌리와 낙엽이 쌓인 숲 바닥은 고르지 않다
    for k, r, e in PADS: q = np.hypot(x - SPOT[k][0], z - SPOT[k][1]) + 5 * f2; g = np.median(H[q < r * .7 + 3]); H += (g - H) * smooth(r + e, r, q) * .94
    # 샛길: 비탈과 물을 피해 낸다. 이미 낸 길을 따라가면 싸다
    wet = wet0 | (pd < 4) | (dd < 6); hs = nd.gaussian_filter(H, 1.5); cost = (1 + (np.hypot(*np.gradient(hs, ST)) * 9) ** 2 + 60 * nd.maximum_filter(wet, 3)) * np.exp(.8 * f1 + .5 * f2); cost[road < 5] *= .5; P = lambda q: (int(round((q[1] - oz) / ST)), int(round((q[0] - ox) / ST))); trails = []
    for s in TRAILS:
        l = []
        for a_, e in zip(s, s[1:]): q = np.array(route_through_array(cost, P(a_), P(e), fully_connected=True, geometric=True)[0]); cost[q[:, 0], q[:, 1]] *= .45; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 2.5, axis=0, mode="nearest"); s_ = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))] * ST; keep = np.r_[True, np.diff(s_) > 1e-6]; t = np.arange(0, s_[-1], 3.); q = np.stack([np.interp(t, s_[keep], q[keep, c_]) for c_ in (0, 1)], -1); y = nd.gaussian_filter1d(nd.map_coordinates(hs, q.T, order=1), 5, mode="nearest"); up, dn = y.copy(), y.copy()
        for r in (range(1, len(y)), range(len(y) - 2, -1, -1)):
            e = -1 if r.step > 0 else 1
            for i in r: up[i] = min(up[i], up[i + e] + 1.35); dn[i] = max(dn[i], dn[i + e] - 1.35)
        y = (up + dn) / 2; trails.append(np.stack([ox + q[:, 1] * ST, oz + q[:, 0] * ST, y], -1)); print("샛길", s[0], "→", s[-1], round(s_[-1]), "m, 비탈", round(float(np.abs(np.gradient(y, 3)).max()), 2), "물", int(wet[q[:, 0].round().astype(int), q[:, 1].round().astype(int)].sum()))
    t = np.concatenate(trails); from scipy.spatial import cKDTree; d, k = cKDTree(t[:, :2]).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=30); hit = d < 30; d = np.where(hit, d, 99).reshape(x.shape); ty = t[np.where(hit, k, 0), 2].reshape(x.shape); off = smooth(3, 7, road); H += (ty - H) * smooth(8 + 1.4 * np.minimum(np.abs(H - ty), 9), 1.8, d) * off * hit.reshape(x.shape); trod = smooth(3.4, .8, d + .9 * f3) * off
    # 숲과 바닥
    gz, gx = np.gradient(nd.gaussian_filter(H, .8), ST); tilt = np.hypot(gx, gz); deep = bell(np.hypot((x + 430) / 1.5, z - 1230) + 110 * f1, 430); wood = smooth(-.30, .02, f1 + .3 * f2 + .9 * deep + .25 * smooth(.2, .6, M[..., 0])) * smooth(1.1, .8, tilt) * smooth(4, 14, pd) * smooth(4, 9, dd) * smooth(3, 7, d) * smooth(4, 9, road) * (1 - wet0)
    for q, r in ((TOWN, 0), (SPOT["camp"], 46), (SPOT["stag"], 34), (SPOT["tower"], 13), (SPOT["witch"], 15), (SPOT["face"], 24), (SPOT["mother"], 26), (SPOT["bear"], 11), (SPOT["glow"], 10)): wood = wood * (smooth(r, r * 1.5, np.hypot(x - q[0], z - q[1]) + 9 * f2) if r else 1)
    rot = bell(np.hypot((x - SPOT["rot"][0]) / 1.25, z - SPOT["rot"][1]) + 60 * f1, 120); L = lambda a_, c_, k_: a_ + (c_ - a_) * (k_ if np.ndim(a_) == np.ndim(k_) else k_[..., None])
    dell = np.max([bell(np.hypot(x - SPOT[k][0], z - SPOT[k][1]) + 30 * f1, r) for k, r in (("web", 78), ("witch", 70), ("face", 55), ("tower", 60), ("bear", 60), ("glow", 95), ("mother", 110), ("log", 80), ("rot", 90), ("fire", 60))], 0); deep = np.maximum(deep, .9 * smooth(.12, .5, dell))          # 장소마다 둘레는 깊은 숲
    wood = np.maximum(wood, .86 * smooth(.22, .5, deep) * smooth(1.1, .8, tilt))          # 깊은 숲은 바닥까지 숲이다. 집과 길 둘레의 나무는 게임이 비운다(giants.json의 bare)
    M[..., 0] = L(M[..., 0], np.clip(wood * .9 * (1 - .75 * smooth(.3, .7, rot)), 0, 1), own); M[..., 1] = L(M[..., 1], np.maximum(smooth(.62, 1., tilt + .3 * f3), .0), own); M[..., 2] = L(M[..., 2], np.maximum.reduce([M[..., 2], smooth(9, -3, pd), smooth(6, 2.4, dd) * (pd > -4)]) * .95, lie); M[..., 3] = np.maximum(M[..., 3], trod * lie)
    worn = np.max([smooth(r + 7, r - 4, np.hypot(x - q[0], z - q[1]) + 9 * f2 + 5 * f3) for q, r in ((SPOT["camp"], 23), (SPOT["witch"], 9), (SPOT["tower"], 7), ((-829, 868), 6))], 0); M[..., 3] = np.maximum(M[..., 3], .86 * worn * own)
    c_ = np.array([138., 150., 92.]) * (1 - deep[..., None]) + np.array([92., 116., 74.]) * deep[..., None]; c_ = L(c_, np.array([66., 60., 56.]), np.clip(rot * 1.5, 0, 1)); c_ = L(c_, np.array([96., 132., 120.]), bell(gd, 50) * .8); c_ = L(c_, np.array([196., 196., 128.]), smooth(.15, .5, f1) * (1 - deep) * .7); G[..., :3] = L(G[..., :3], c_, own); G[..., 3] *= 1 - own
    s8 = np.s_[4::8, 4::8]; K[..., 0] = L(K[..., 0], 255 * np.clip(.10 + .5 * f1 + .25 * smooth(40, 110, H), 0, 1)[s8], own[s8]); K[..., 1] = L(K[..., 1], 255 * np.clip(.35 + .65 * deep, 0, 1)[s8], own[s8])
    s2 = np.s_[::2, ::2]; lv = np.where(pd < 16, POOLW, np.where(dd < 15, dy, -999))[s2]; m = lv > -900; W = np.where(m, np.maximum((lv - LOW) / UNIT, W * ((pd >= 16)[s2])), W); g = np.stack([np.gradient(dd * 0 + dy, axis=1), np.gradient(dy, axis=0)], -1); flow = -np.stack([np.interp(z, [1500, 1620, 1700, 1764], [.1, 0, -.3, .2]), np.where(z > 0, -1., 0)], -1); V = np.where((m & (pd >= 2)[s2] & (dd < 9)[s2])[..., None], flow[s2] * 127, np.where((pd < 16)[s2][..., None], 0, V)); K = np.clip(K, 0, 255)
    H = H0 + (H - H0) * lie; print("바뀐 높이", np.abs(H - H0).max().round(1), "숲", float(M[..., 0][own > .9].mean().round(2)))
    for i, j in names:
        s = np.s_[(j - j0) * N:(j - j0 + 1) * N, (i - i0) * N:(i - i0 + 1) * N]; h = np.s_[(j - j0) * 128:(j - j0 + 1) * 128, (i - i0) * 128:(i - i0 + 1) * 128]; q = np.s_[(j - j0) * 32:(j - j0 + 1) * 32, (i - i0) * 32:(i - i0 + 1) * 32]
        open(f"{folder}/{i}_{j}.bin", "wb").write(np.clip((H[s] - LOW) / UNIT, 0, 65535).astype(np.uint16).tobytes() + np.clip(M[s] * 255, 0, 255).astype(np.uint8).tobytes() + np.clip(G[s], 0, 255).astype(np.uint8).tobytes() + K[q].astype(np.uint8).tobytes() + np.clip(W[h], 0, 65535).astype(np.uint16).tobytes() + np.clip(V[h], -127, 127).astype(np.int8).tobytes()); open(f"{raw}/{i}_{j}.done", "w").write("1")
    np.savez(OUT + "/wood.npz", H=H.astype(np.float32), at=(ox, oz), deep=deep.astype(np.float32), wood=M[..., 0].astype(np.float32), wet=wet, rot=rot.astype(np.float32), road=road.astype(np.float32), trail=d.astype(np.float32), pd=pd.astype(np.float32), **{f"trail_{n}": l for n, l in enumerate(trails)})


def mark(ls, shape, ox, oz):
    m = np.zeros(shape, bool)
    for l in ls: i = np.clip(((l[:, 1] - oz) / ST).round().astype(int), 0, shape[0] - 1), np.clip(((l[:, 0] - ox) / ST).round().astype(int), 0, shape[1] - 1); m[i] = True
    return m


if __name__ == "__main__": main(*sys.argv[1:])
