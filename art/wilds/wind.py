"""바람 언덕(4번 땅)을 나라의 밑땅에 빚는다. gv python wind.py <base.py cells의 폴더>. wood.py를 먼저 돌린다(북쪽 가장자리의 칸을 함께 쓴다). 그다음 ../plan/pack.gd
처음 상태는 <폴더>/raw_wind에 남겨 두고 늘 거기서 시작한다. 자리는 wind_concept.py의 지도와 같다."""
import json, os, shutil, sys

from scipy.spatial import cKDTree

import wind_concept as C
from wind_concept import *          # noqa: F403
from wood import LOW, N, ST, UNIT, WIDE, mark

CLIFF = [(-500, 3076), 2.52]          # 날개 벼랑의 끝과 바라보는 쪽(라디안, 0이 +x, 시계 방향으로 +z)
LEDGE = [((-758, 2572), 5.2), ((-452, 2276), 4.0)]          # 둥지의 바위와 바람의 문이 선 등성이: 자리, 벼랑 쪽
PADS = [("griffin", 15, 12), ("arch", 11, 16), ("stones", 21, 20), ("cliff", 11, 15), ("tomb", 0, 0), ("mill", 13, 16), ("fold", 34, 30), ("kites", 15, 18), ("kitchen", 24, 20), ("still", 10, 14), ("cave", 11, 12)]
TRAILS = [[(-556, 2527), (-553, 2570), (-548, 2650), SPOT["stones"], (-560, 2950), (-508, 3062)], [(-590, 2474), (-520, 2400), (-462, 2308)], [SPOT["stones"], (-700, 2735), (-752, 2612)], [(-598, 2458), (-760, 2500), SPOT["cave"], SPOT["fold"]], [(-52, 2860), SPOT["kites"], (-470, 3050)],
          [(-92, 3420), (-178, 3392), (-330, 3425), SPOT["kitchen"], (-800, 3790)], [SPOT["fold"], (-1120, 3000), (-1120, 3240), (-1010, 3345), (-905, 3700), (-880, 3770)], [(-240, 2568), (-238, 2672)], [(-58, 3050), (40, 3080)], [(-420, 3130), (-330, 3290), (-262, 3306), (-196, 3326), (-184, 3350)], [(-178, 3392), (-180, 3366), (-198, 3350)], [(-541, 2592), (-506, 2612), (-494, 2642), (-512, 2664), (-562, 2660)], [(-550, 2640), (-578, 2604), (-590, 2636), (-580, 2690)]]
POOLS = [(a, c, r, None) for a, c, r in C.SPRINGS]


def crag(x, z, at, way, drop, wide, f):
    """벼랑: way 쪽으로 몇 걸음 만에 drop만큼 꺼지고, 멀어지며 본디 비탈로 돌아온다"""
    u = (x - at[0]) * np.cos(way) + (z - at[1]) * np.sin(way) + 5 * f; v = -(x - at[0]) * np.sin(way) + (z - at[1]) * np.cos(way); side = np.exp(-(np.abs(v) / wide) ** 4); u = u + (v / wide) ** 2 * 9
    return -drop * smooth(2, 11, u) * smooth(190, 40, u) * side, smooth(-3, 3, u) * smooth(22, 9, u) * side


def main(folder):
    b = json.load(open(folder + "/base.json")); i0, i1 = int((C.LEFT - 60 - b["x"]) // WIDE), int((C.RIGHT - b["x"]) // WIDE); j0, j1 = int((C.TOP - 60 - b["z"]) // WIDE), int((C.END + 60 - b["z"]) // WIDE); raw = folder + "/raw_wind"; os.makedirs(raw, exist_ok=True); names = [(i, j) for j in range(j0, j1 + 1) for i in range(i0, i1 + 1)]
    for i, j in names:
        p, q = f"{folder}/{i}_{j}.bin", f"{raw}/{i}_{j}.bin"; seal = f"{raw}/{i}_{j}.done"
        if not (os.path.exists(q) and os.path.exists(seal) and os.path.getmtime(p) <= os.path.getmtime(seal) + 1): shutil.copy(p, q)
    rd = {k: open(f"{raw}/{k[0]}_{k[1]}.bin", "rb").read() for k in names}; W_, H_ = i1 - i0 + 1, j1 - j0 + 1; cat = lambda t, at, n, c: np.vstack([np.hstack([np.frombuffer(rd[i, j], t, n * n * c, at).reshape(n, n, c) for i in range(i0, i1 + 1)]) for j in range(j0, j1 + 1)])
    a = N * N; H = cat(np.uint16, 0, N, 1)[..., 0] * UNIT + LOW; M = cat(np.uint8, a * 2, N, 4) / 255.; G = cat(np.uint8, a * 6, N, 4).astype(float); K = cat(np.uint8, a * 10, 32, 2).astype(float); W = cat(np.uint16, a * 10 + 2048, N // 2, 1)[..., 0].astype(float); V = cat(np.int8, a * 10 + 2048 + a // 2, N // 2, 2).astype(float)
    ox, oz = b["x"] + i0 * WIDE, b["z"] + j0 * WIDE; x, z = np.meshgrid(ox + np.arange(W_ * N) * ST, oz + np.arange(H_ * N) * ST, indexing="xy"); x, z = x.astype(float), z.astype(float); H0 = H.copy()
    f1, f2, f3 = fbm(x * .008, z * .008, 1401, 4), fbm(x * .03, z * .03, 1402, 3), fbm(x * .07, z * .07, 1403, 3)
    rim = np.minimum.reduce([x - C.LEFT + 90 * f1, 52 - x + 24 * f1, z - 2230 + 60 * f1, C.END + 20 - z + 80 * f1]); own = smooth(0, 120, rim); lie = smooth(0, 50, rim)
    way = np.load(OUT + "/ways.npz"); p, c, big = way["p"], 0, []
    for n in way["n"]: l = p[c:c + n]; c += n; m = (l[:, 0] > ox) & (l[:, 0] < ox + W_ * WIDE) & (l[:, 1] > oz) & (l[:, 1] < oz + H_ * WIDE); m.any() and big.append(l[m][:, :4])
    road = nd.distance_transform_edt(~mark(big, x.shape, ox, oz)) * ST; hush = smooth(6, 26, road)
    # 등성이: 벼랑 셋, 둥지의 바위
    cliff = np.zeros_like(x)
    H += 9 * smooth(44, 12, np.hypot(x - SPOT["griffin"][0], z - SPOT["griffin"][1]) + 9 * f2) * hush
    for (q, w), drop, wide in ((CLIFF, 24, 80), (LEDGE[0], 17, 30), (LEDGE[1], 15, 34)): dh, r = crag(x, z, q, w, drop, wide, 1.5 * f2 + .9 * f3); H += dh * hush; cliff = np.maximum(cliff, r)
    H += hush * (.45 * f2 + .3 * f3)
    # 마을: 층층이 깎은 터. 단 하나의 높이는 7.5m
    k = np.hypot((x - TOWN[0]) / 1.25, z - TOWN[1]) + 10 * f1; soft = nd.gaussian_filter(H, 7) + 3. * f1; q = soft / 7.5; fl = np.floor(q); fr = q - fl; step = (fl + .06 * fr + .94 * smooth(.66, 1., fr)) * 7.5; town = smooth(80, 52, k); H += (step - H) * town * hush * .95; bank = town * np.exp(-((fr - .83) / .12) ** 2)
    for n, r, e in PADS:
        if r: d = np.hypot(x - SPOT[n][0], z - SPOT[n][1]) + 3 * f2; g = np.median(H[d < r * .6 + 3]); H += (g - H) * smooth(r + e, r, d) * .96
    d = np.hypot((x - SPOT["tomb"][0]) / 1.9, z - SPOT["tomb"][1]) + 2 * f2; g = np.median(H[d < 20]); H += (g - H) * smooth(54, 36, d)
    # 거인의 무덤: 긴 봉분을 쌓고, 널길(동쪽)과 널방이 들어갈 자리를 비운다. 돌벽과 지붕은 모형(gianttomb)
    a_, c_ = x - SPOT["tomb"][0], z - SPOT["tomb"][1]; r2 = (a_ / 58) ** 2 + (c_ / 35) ** 2 + .10 * f2; box = lambda u0, u1, h: np.maximum(np.maximum(u0 - a_, a_ - u1), np.abs(c_) - h); slot = np.minimum(box(-30, 17, 11.), box(10, 80, 6.2)); tomb = 15.5 * np.clip(1 - r2, 0, 1) ** .75; H += tomb * smooth(0, 4, slot); hall = smooth(3, 0, slot) * (r2 < 1)
    # 메아리 동굴: 비탈을 돋우고 굴이 들어갈 틈을 비운다(자리와 방향은 wind_town의 echocave)
    u, v = (x + 961) * .707 + (z - 2418) * .707, -(x + 961) * .707 + (z - 2418) * .707; g = np.median(H[np.hypot(x + 978, z - 2402) < 7]); H += np.maximum(g + 13. * smooth(0, 11, u) - H, 0) * smooth(64, 14, np.hypot(u - 14, v / 1.3)) * smooth(-2, 5, u); H = np.where((np.abs(v) < 5.5) & (u > -20) & (u < 11), g, H)
    # 거인의 발자국, 온천
    stride = C.STEPS + [SPOT["tomb"]]; fd = np.full(x.shape, 99.); level = np.full(x.shape, -999.)
    for i, s in enumerate(C.STEPS): e = C.foot(x, z, s, stride[i + 1], 1 if i % 2 else -1) * 2.; y = np.percentile(H[e < 12], 12) - .25; H = np.where(e < 0, y - .25 - 2.3 * smooth(0, -7, e), H + (np.maximum(H, y + .25) - H) * smooth(26, 5, e) + .8 * bell(e - 7, 5)); H = np.where(e >= 0, np.minimum(H, y + .25 + .55 * e + .012 * e * e), H); level = np.where(e < 8, y, level); fd = np.minimum(fd, e)
    level2 = np.full(x.shape, -999.); sd = np.full(x.shape, 99.); bowl = np.hypot(x - SPOT["steam"][0], z - SPOT["steam"][1]) + 9 * f1; base = np.median(H[bowl < 55]); H += (base + .012 * (3850 - z) - H) * smooth(105, 62, bowl) * .9
    for i, (a_, c_, r, _) in enumerate(POOLS): e = np.hypot((x - a_) / 1.15, z - c_) - r + 3 * f2; y = base + .7 + .016 * (3850 - c_) * 1.4; H = np.where(e < 14, np.where(e < 0, y - .3 - 1.05 * smooth(0, -6, e), np.maximum(H, y + .20 - .0 * e)), H); H = np.where((e >= 14) & (e < 40), np.maximum(H, y + .20 - .10 * (e - 14)), H); level2 = np.where(e < 3.2, y, level2); sd = np.minimum(sd, e); print("온천", i, "물 높이", round(float(y), 2))
    wet = ((M[..., 2] > .5) & (M[..., 3] < .3)) | (fd < 2) | (sd < 2); hs = nd.gaussian_filter(H, 1.3); cost = (1 + (np.hypot(*np.gradient(hs, ST)) * 9) ** 2 + 60 * nd.maximum_filter(wet, 3) + 50 * (cliff > .3)) * np.exp(.5 * f1 + .4 * f2); cost[road < 5] *= .5; P = lambda q: (int(round((q[1] - oz) / ST)), int(round((q[0] - ox) / ST))); trails = []
    for s in TRAILS:
        l = []
        for a_, e in zip(s, s[1:]): q = np.array(route_through_array(cost, P(a_), P(e), fully_connected=True, geometric=True)[0]); cost[q[:, 0], q[:, 1]] *= .45; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 2.5, axis=0, mode="nearest"); s_ = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))] * ST; keep = np.r_[True, np.diff(s_) > 1e-6]; t = np.arange(0, s_[-1], 3.); q = np.stack([np.interp(t, s_[keep], q[keep, c_]) for c_ in (0, 1)], -1); y = nd.gaussian_filter1d(nd.map_coordinates(hs, q.T, order=1), 4, mode="nearest"); up, dn = y.copy(), y.copy()
        for r in (range(1, len(y)), range(len(y) - 2, -1, -1)):
            e = -1 if r.step > 0 else 1
            for i in r: up[i] = min(up[i], up[i + e] + 1.2); dn[i] = max(dn[i], dn[i + e] - 1.2)
        y = (up + dn) / 2; trails.append(np.stack([ox + q[:, 1] * ST, oz + q[:, 0] * ST, y], -1)); print("샛길", s[0], "→", s[-1], round(s_[-1]), "m, 비탈", round(float(np.abs(np.gradient(y, 3)).max()), 2), "물", int(wet[q[:, 0].round().astype(int), q[:, 1].round().astype(int)].sum()))
    t = np.concatenate(trails); d, k = cKDTree(t[:, :2]).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=30); hit = d < 30; d = np.where(hit, d, 99).reshape(x.shape); ty = t[np.where(hit, k, 0), 2].reshape(x.shape); H += (ty - H) * smooth(8 + 1.4 * np.minimum(np.abs(H - ty), 9), 1.8, d) * smooth(3, 7, road) * hit.reshape(x.shape) * (1 - smooth(.2, .6, cliff)); trod = smooth(3.4, .8, d + .8 * f3)
    # 덮개: 바람받이 등성이는 풀뿐이고, 숲은 바람이 닿지 않는 낮은 데에만
    gz, gx = np.gradient(nd.gaussian_filter(H, .8), ST); tilt = np.hypot(gx, gz); high = smooth(45, 78, nd.gaussian_filter(H0, 5)); still = bell(np.hypot((x - SPOT["still"][0]) / 1.35, z - SPOT["still"][1]) + 70 * f1, 150); dry = np.minimum(fd, sd)
    wood = smooth(.0, .3, f1 + .3 * f2 + .3 * smooth(.2, .6, M[..., 0]) - .75 * high + 1.5 * still - .05) * smooth(1., .7, tilt) * smooth(3, 12, sd) * smooth(5, 26, fd) * smooth(3, 7, d) * smooth(4, 9, road) * (1 - ((M[..., 2] > .5) & (M[..., 3] < .3)))
    for q, r in ((TOWN, 92), (SPOT["tomb"], 105), (SPOT["fold"], 84), (SPOT["mill"], 36), (SPOT["steam"], 64), (SPOT["kitchen"], 40), (SPOT["feet"], 30), (SPOT["cliff"], 80), (SPOT["kites"], 60), (SPOT["still"], 9)): wood = wood * smooth(r, r * 1.5, np.hypot(x - q[0], z - q[1]) + 20 * f2)
    L = lambda a_, c_, k_: a_ + (c_ - a_) * (k_ if np.ndim(a_) == np.ndim(k_) else k_[..., None])
    M[..., 0] = L(M[..., 0], np.clip(wood * .9, 0, 1), own); M[..., 1] = L(M[..., 1], np.clip(np.maximum.reduce([smooth(.55, .95, tilt + .25 * f3) * (1 - .9 * (bank > .25)) * smooth(2, 20, fd), cliff, .35 * high * smooth(.25, .6, f2 + .4 * f3)]), 0, 1), own); M[..., 2] = L(M[..., 2], np.maximum(M[..., 2] * (dry > 3), smooth(7, -2, dry)) * .95, lie); M[..., 3] = np.maximum(M[..., 3], trod * lie)
    worn = np.max([smooth(r + 7, r - 4, np.hypot(x - q[0], z - q[1]) + 9 * f2 + 5 * f3) for q, r in ((SPOT["griffin"], 9), (SPOT["mill"], 6), (SPOT["kitchen"], 15), (SPOT["fold"], 13), (SPOT["cave"], 5), ((TOWN[0], TOWN[1] - 4), 17))], 0); pale = smooth(13, 1, sd) * (sd > -1); M[..., 3] = np.maximum.reduce([M[..., 3], .86 * worn * own, .8 * pale * own, .8 * hall * own])
    c_ = np.array([172., 176., 104.]) * (1 - high[..., None]) + np.array([204., 190., 116.]) * high[..., None]; c_ = L(c_, np.array([112., 134., 84.]), np.clip(still * 1.2, 0, 1)); c_ = L(c_, np.array([218., 204., 138.]), smooth(.1, .45, f1) * .6 * high); c_ = L(c_, np.array([150., 176., 96.]), smooth(40, 6, dry) * .6); c_ = L(c_, np.array([168., 182., 104.]), smooth(90, 50, np.hypot(x - TOWN[0], z - TOWN[1])) * .7); G[..., :3] = L(G[..., :3], c_, own); G[..., 3] *= 1 - own
    s8 = np.s_[4::8, 4::8]; K[..., 0] = L(K[..., 0], 255 * np.clip(.18 + .5 * f1 + .1 * smooth(40, 90, H), 0, 1)[s8], own[s8]); K[..., 1] = L(K[..., 1], 255 * np.clip(.2 + .75 * still, 0, 1)[s8], own[s8])
    lv = np.maximum(nd.maximum_filter(level, 3), level2)[::2, ::2]; m = lv > -900; W = np.where(m, (lv - LOW) / UNIT, np.where((bowl[::2, ::2] < 130) & (nd.minimum_filter(sd, 9)[::2, ::2] < 60), 0, W)); V = np.where(m[..., None], 0, V); H = H0 + (H - H0) * lie; print("바뀐 높이", np.abs(H - H0).max().round(1), "숲", float(M[..., 0][own > .9].mean().round(2)))
    for i, j in names:
        s = np.s_[(j - j0) * N:(j - j0 + 1) * N, (i - i0) * N:(i - i0 + 1) * N]; h = np.s_[(j - j0) * 128:(j - j0 + 1) * 128, (i - i0) * 128:(i - i0 + 1) * 128]; q = np.s_[(j - j0) * 32:(j - j0 + 1) * 32, (i - i0) * 32:(i - i0 + 1) * 32]; f = f"{folder}/{i}_{j}.bin"
        open(f, "wb").write(np.clip((H[s] - LOW) / UNIT, 0, 65535).astype(np.uint16).tobytes() + np.clip(M[s] * 255, 0, 255).astype(np.uint8).tobytes() + np.clip(G[s], 0, 255).astype(np.uint8).tobytes() + K[q].astype(np.uint8).tobytes() + np.clip(W[h], 0, 65535).astype(np.uint16).tobytes() + np.clip(V[h], -127, 127).astype(np.int8).tobytes()); open(f"{raw}/{i}_{j}.done", "w").write("1")
        if os.path.exists(f"{folder}/raw/{i}_{j}.done"): os.utime(f"{folder}/raw/{i}_{j}.done")          # 고목 숲과 함께 쓰는 칸: wood.py가 이것을 처음 상태로 여기지 않게 한다
    np.savez(OUT + "/wind.npz", H=H.astype(np.float32), at=(ox, oz), wood=M[..., 0].astype(np.float32), wet=wet, road=road.astype(np.float32), trail=d.astype(np.float32), cliff=cliff.astype(np.float32), bank=bank.astype(np.float32), **{f"trail_{n}": l for n, l in enumerate(trails)})


if __name__ == "__main__": main(*sys.argv[1:])
