"""나라 전체에 까는 성긴 밑땅. gv python base.py cells <폴더>
aurenfeld_land.py의 지형(16m 칸)을 4m 칸으로 늘리며 바위결과 물길, 바다 밑을 새긴다. 한 칸은 가로세로 1024m(256점)이고, 게임은 둘레의 칸만 읽는다(game/country/).
칸 하나: 높이 uint16(0.02m 단위, -80m부터), 덮개 RGBA(낙엽, 맨바위, 젖은 바닥, 길), 빛깔 RGBA(풀빛 셋, 밭)"""
import json, os, sys
from multiprocessing import Pool
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]; os.environ.setdefault("OUT_DIR", "/root/build"); os.environ["OPENBLAS_NUM_THREADS"] = "1"
import aurenfeld_land as A
from aurenfeld_land import np, nd, fbm, smooth, OUT, X0, X1, Z0, Z1, SEA
from scipy.spatial import cKDTree

STEP, N = 4, 256; WIDE = STEP * N; LOW, UNIT = -80., .02
CX, CZ = int((X1 - X0) * 1000 // WIDE) + 1, int((Z1 - Z0) * 1000 // WIDE) + 1
G = {}


def rivers():
    """물길을 이어진 선으로 뽑아 부드럽게 한다: 점마다 x, z, 물의 높이, 반폭"""
    f = G["f"]; mere = f["lake"].ravel() > 0; n = np.flatnonzero(mere); n = n[np.argsort(f["area"].ravel()[n])]; feed = {int(f["rec"].ravel()[i]): int(i) for i in n}          # 호수 안에서 물이 오는 칸
    H, rec, area = f["H"].ravel(), f["rec"].ravel(), f["area"].ravel(); w = f["H"].shape[1]; big = (area > 7e5) & (f["fix"].ravel() == 0) & (f["lake"].ravel() == 0) & (f["nat"].ravel() > -.3); into = np.bincount(rec[big & (rec != np.arange(rec.size))], minlength=rec.size); used = np.zeros(rec.size, bool); out = []
    for i in np.flatnonzero(big & (into == 0)):
        l = [i]
        while not used[l[-1]] and rec[l[-1]] != l[-1] and big[l[-1]]: used[l[-1]] = True; l.append(rec[l[-1]])
        if len(l) < 6: continue
        for _ in range(5):                                      # 호수에서 나가고 드는 물은 호수 안쪽까지 잇는다
            if l[0] in feed: l.insert(0, feed[l[0]])
            if mere[rec[l[-1]]]: l.append(rec[l[-1]])
        l = np.array(l); p = np.stack([X0 * 1000 + (l % w) * 16., Z0 * 1000 + (l // w) * 16.], -1); a, b = p[0].copy(), p[-1].copy(); p = nd.gaussian_filter1d(p, 2.2, axis=0, mode="nearest"); k = np.minimum(np.arange(len(p)), np.arange(len(p))[::-1])[:, None] / 5.; k = np.clip(k, 0, 1); p = p * k + np.where(np.arange(len(p))[:, None] < len(p) / 2, a, b) * (1 - k)
        y = np.minimum.accumulate(H[l]); half = np.clip((area[l] / 1e6) ** .42 * 2.6, 1.6, 30); s = np.arange(len(l)) * 16.; t = np.arange(0, s[-1], 4.); out.append(np.stack([np.interp(t, s, q) for q in (*p.T, y, half)], -1))
    held = []
    for l, w_ in ((A.BIG, 30), (A.AUREN, 24), (A.F.REED, 12)):          # 높이가 정해진 첫 출시 땅의 강
        q = A.curve([p[:2] for p in l], 4.); e = np.array(l, float); y = np.interp(np.arange(len(q)), [int(np.argmin(np.hypot(*(q - p[:2]).T))) for p in e], e[:, 2]); m = (q[:, 1] > -1810) & (q[:, 1] < 2900) if l is A.BIG else q[:, 1] < 4300 if l is A.AUREN else np.ones(len(q), bool); wide = np.full(len(q), float(w_))
        if l is A.AUREN:          # 이미 지은 강바닥(plan.json의 aurenwar)을 따라 내려와 지도의 강으로 옮겨 탄다
            m = (q[:, 1] > 3900) & (q[:, 1] < 4460); c = np.array(json.load(open(HERE + "/../../game/wilds/plan.json"))["waters"]["aurenwar"][1]).reshape(-1, 3); c = c[c[:, 2] > 3850]; v = smooth(4180, 4420, q[:, 1]); q[:, 0] = np.interp(q[:, 1], c[:, 2], c[:, 0]) * (1 - v) + q[:, 0] * v
        if l is A.AUREN: y = y + (-29.1 - y) * smooth(4205, 4450, q[:, 1])          # 남쪽의 낮은 강까지 여울로 내려간다
        if l is A.F.REED: wide *= np.clip(np.arange(len(q)) * 4 / 900, .18, 1)          # 샘에서 나와 차츰 넓어진다
        held.append(np.stack([*q[m].T, y[m], wide[m]], -1))
    big = cKDTree(np.concatenate(held)[:, :2]); runs = lambda l: [l[max(c.start - 11, 0):c.stop + 11] for c, in nd.find_objects(nd.label(big.query(l[:, :2])[0] > 34)[0])]; out = [q for l in out for q in runs(l) if len(q) > 30]          # 큰 강과 겹치는 데는 뺀다
    war = cKDTree(held[1][:, :2]); under = lambda q: any(d < 70 and q[j, 1] < held[1][k, 1] + 200 and q[j, 2] < held[1][k, 2] - 2 and held[1][k, 1] < 4400 for j, (d, k) in enumerate(zip(*war.query(q[:, :2])))); out = [q for q in out if not (len(q) < 300 and under(q))]          # 강보다 낮은 데서 드는 작은 물은 없앤다
    out += held
    return out


def bank(q, p, tree):
    """가장 가까운 물가. 넓은 강 옆의 작은 물줄기에 가려지지 않게 강폭을 뺀 거리로 고른다"""
    d, k = tree.query(q)
    for least in (4, 10, 20):
        m = np.flatnonzero(p[:, 3] > least)
        if len(m): e, j = cKDTree(p[m, :2]).query(q); j = m[j]; t = e - p[j, 3] < d - p[k, 3]; d, k = np.where(t, e, d), np.where(t, j, k)
    return d, k


def ashore(q, p, tree, turn):
    """물길을 따라 물속으로 난 길을 물가로 옮긴다. 건너야 하면 한 번에 곧게 건너게 해서 다리를 놓는다"""
    for _ in range(4):
        d, k = bank(q, p, tree); w = p[k]; n, m = nd.label(d < w[:, 3] + 4); moved = False; side = np.sign(turn[k, 0] * (q[:, 1] - w[:, 1]) - turn[k, 1] * (q[:, 0] - w[:, 0])); side[side == 0] = 1; new, last = [], 0
        for i in range(1, m + 1):
            c = np.flatnonzero(n == i); a, b = c[0], c[-1]; hw = w[c, 3].max(); long_ = (b - a + 1) * 4.
            if long_ <= 2.6 * hw + 34: continue
            one, two = side[a], side[b]; mid = len(c) // 2 if one != two else len(c); s_ = np.where(np.arange(len(c)) < mid, one, two); out = np.maximum(d[c] * np.where(side[c] == s_, 1, -1), w[c, 3] + 9); new += [q[last:a], w[c, :2] + np.stack([-turn[k[c], 1], turn[k[c], 0]], -1) * (s_ * out)[:, None]]; last = b + 1; moved = True
        if not moved: return q
        new = np.concatenate(new + [q[last:]]); e = new[[0, -1]].copy(); s = np.r_[0, np.cumsum(np.hypot(*np.diff(new, axis=0).T))]; keep = np.r_[True, np.diff(s) > 1e-6]; t = np.arange(0, s[-1], 4.); q = nd.gaussian_filter1d(np.stack([np.interp(t, s[keep], new[keep, i]) for i in (0, 1)], -1), 2.5, axis=0, mode="nearest"); d, k = bank(q, p, tree); far_ = d > p[k, 3] + 6; q[0] = e[0] if far_[0] else q[0]; q[-1] = e[1] if far_[-1] else q[-1]
    return q


def meet(lines):
    """두 길이 만나거나 나란히 가는 데서는 높이를 맞춘다. 다리의 높이는 그대로 둔다"""
    t = np.concatenate(lines); y = t[:, 2]; fix = t[:, 4]; cut = np.cumsum([0] + [len(l) for l in lines]); pair = cKDTree(t[:, :2]).query_pairs(7.5, output_type="ndarray"); a, b = np.r_[pair[:, 0], pair[:, 1]], np.r_[pair[:, 1], pair[:, 0]]; sum_ = fix + np.bincount(a, fix[b], len(t)); deck = fix > 1; keep = y.copy()
    for _ in range(40):
        y = (fix * y + np.bincount(a, fix[b] * y[b], len(t))) / sum_; y[deck] = keep[deck]
        for i in range(len(lines)):
            s_ = slice(cut[i], cut[i + 1]); v = y[s_]; g1 = t[cut[i], 5]; up, dn = v.copy(), v.copy()
            for j in range(1, len(v)): up[j] = min(up[j], up[j - 1] + g1); dn[j] = max(dn[j], dn[j - 1] - g1)
            for j in range(len(v) - 2, -1, -1): up[j] = min(up[j], up[j + 1] + g1); dn[j] = max(dn[j], dn[j + 1] - g1)
            y[s_] = np.maximum((up + dn) / 2, t[s_, 6])
        y[deck] = keep[deck]
    return [np.concatenate([l[:, :2], y[cut[i]:cut[i + 1], None], l[:, 3:4]], -1) for i, l in enumerate(lines)]


GATE = (36, 62)          # 아랫마을의 밭 끝에 낸 남쪽 문
def leave(q):
    """마을에서 나서는 두 길은 남쪽 문에서 시작해, 집과 바람 부는 산을 비켜 간다"""
    if np.hypot(*(q[0] - [0, -96])) > 20: return q
    south = q[-1, 1] > 3000; first = [(36, 62), (37, 90), (42, 150), (46, 230), (44, 320), (38, 420), (22, 540)] if south else [(36, 62), (35, 84), (22, 118), (-20, 158), (-90, 186), (-200, 196), (-320, 194), (-430, 178), (-520, 140)]
    i = int(np.argmax((q[:, 1] > 640) if south else (q[:, 0] < -600))); return np.concatenate([np.array(first, float), q[i:]])


def ways():
    """마을을 잇는 길. 4m마다 x, z, 높이, 반폭으로 적고, 강을 건너는 자리(다리)를 찾는다. 길은 물보다 늘 조금 높다"""
    A.settle(); G["f"] = dict(np.load(f"{OUT}/aurenfeld.npz")); G["lines"] = rivers(); p = np.concatenate(G["lines"]); tree = cKDTree(p[:, :2]); turn = np.concatenate([np.gradient(l[:, :2], axis=0) for l in G["lines"]]); turn /= np.maximum(np.hypot(*turn.T), 1e-6)[:, None]; f, x, z, H, g = A.read(12.); wet = (g("area") > 3e6) | (g("sea") < .02) | nd.maximum_filter(g("lake", 0) > 0, 5); rd = A.roads(H, wet, 12.); h = nd.gaussian_filter(f["H"], 1.5); at = lambda q: nd.map_coordinates(h, [(q[:, 1] - Z0 * 1000) / 16, (q[:, 0] - X0 * 1000) / 16], order=1, mode="nearest"); lines, over = [], []
    for big, q, *_ in rd:
        q = leave(q * 1000 - [10, 148]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; keep = np.r_[True, np.diff(s) > 1e-6]; t = np.arange(0, s[-1], 4.); q = np.stack([np.interp(t, s[keep], q[keep, i]) for i in (0, 1)], -1); a, b = q[0].copy(), q[-1].copy(); q = nd.gaussian_filter1d(q, 7, axis=0, mode="nearest"); q = ashore(q, p, tree, turn); y = nd.gaussian_filter1d(at(q), 9, mode="nearest"); y += (1.2 - y) * smooth(130, 15, np.hypot(*(q - GATE).T)); half = 2.6 if big else 1.5
        d, k = bank(q, p, tree); w = p[k]; held_ = []; near = d < w[:, 3] + 1.5; n, m = nd.label(near)
        for i in range(1, m + 1):
            c = np.flatnonzero(n == i); e = c[np.argmin(d[c] - w[c, 3])]
            if d[e] > w[e, 3] * .45: continue                   # 물가를 스치기만 한다
            u = max(c[0] - 3, 0), min(c[-1] + 3, len(q) - 1); g_ = q[u[1]] - q[u[0]]; long_ = float(np.hypot(*g_)); lv = float(w[e, 2]); hw = float(w[e, 3])
            if long_ > 5 * hw + 45: continue
            deck = lv + (.9 if hw < 4 else 2.7 + .04 * hw); held_.append((u[0], u[1], deck)); over.append([*(q[u[0]] + q[u[1]]) / 2, deck, float(np.arctan2(g_[1], g_[0])), long_, half, lv, hw]); mid = (u[0] + u[1]) / 2; far_ = np.maximum(np.abs(np.arange(len(q)) - mid) - (u[1] - u[0]) / 2, 0) * 4; y = np.where(far_ < 60, deck + (y - deck) * smooth(0, 60, far_), y)
        idx = np.arange(len(q)); c_ = q.copy()                     # 다리 위에서는 길도 곧게
        for a_, b_, _ in held_: c_[a_:b_ + 1] = q[a_] + (q[b_] - q[a_]) * np.linspace(0, 1, b_ - a_ + 1)[:, None]
        if held_: away = np.min([np.maximum(np.maximum(a_ - idx, idx - b_), 0) for a_, b_, _ in held_], axis=0); q = c_ + (nd.gaussian_filter1d(c_, 2.5, axis=0, mode="nearest") - c_) * np.clip((away - 1) / 4, 0, 1)[:, None]; d, k = bank(q, p, tree); w = p[k]
        low = d < w[:, 3] + 8; y = np.where(low, np.maximum(y, w[:, 2] + .8), y); y = nd.gaussian_filter1d(y, 2, mode="nearest"); g1 = 1.25 if big else 2.1; up, dn = y.copy(), y.copy()          # 너무 가파른 데는 흙을 깎고 메워 누인다
        for i in range(1, len(y)): up[i] = min(up[i], up[i - 1] + g1); dn[i] = max(dn[i], dn[i - 1] - g1)
        for i in range(len(y) - 2, -1, -1): up[i] = min(up[i], up[i + 1] + g1); dn[i] = max(dn[i], dn[i + 1] - g1)
        y = np.maximum(nd.gaussian_filter1d((up + dn) / 2, 2, mode="nearest"), np.where(low, w[:, 2] + .8, -99))
        for a_, b_, deck in held_: far_ = np.maximum(np.maximum(a_ - idx, idx - b_), 0) * g1; y = np.clip(y, deck - far_, deck + far_)
        for i in range(1, len(y)): y[i] = max(y[i], y[i - 1] - g1)
        for i in range(len(y) - 2, -1, -1): y[i] = max(y[i], y[i + 1] - g1)
        fast = np.zeros(len(q)); 
        for a_, b_, _ in held_: fast[a_:b_ + 1] = 1
        lines.append(np.stack([*q.T, y, np.full(len(q), half), np.where(fast > 0, 60., 1.), np.full(len(q), g1), np.where(low, w[:, 2] + .8, -99)], -1))
    lines = meet(lines); o = [];                                                      # 같은 자리의 다리는 하나만
    for v in sorted(over, key=lambda v: -v[5]):
        if all(np.hypot(v[0] - e[0], v[1] - e[1]) > 40 for e in o): o.append(v)
    t = np.concatenate(lines); g_ = np.concatenate([np.abs(np.gradient(l[:, 2], 4)) for l in lines]); print("길", round(len(t) * 4 / 1000), "km, 다리", len(o), "긴 다리", sorted([round(v[4]) for v in o])[-8:], "깎고 메운 높이", np.percentile(np.abs(t[:, 2] - at(t)), [90, 99, 100]).round(1), "비탈 90/99/100%", np.percentile(g_, [90, 99, 100]).round(2)); np.savez(f"{OUT}/ways.npz", p=t, n=[len(l) for l in lines], bridges=np.array(o))


AREA = 64, -1810, 2144, 4222             # 촘촘하게 지은 벌판의 네모(game/wilds)


def built():
    """지은 벌판의 높이(1m)와, 마을, 숲, 도시, 산이 선 옛 땅의 높이와 거기까지의 거리(4m, old_land.npz)"""
    G["fine"] = np.load(f"{OUT}/all_H0.npy", mmap_mode="r"); o = np.load(HERE + "/old_land.npz"); G["old"] = o["h"] * .02 - 80., o["d"].astype(float)


def ready():
    built()
    f = np.load(f"{OUT}/aurenfeld.npz"); G["f"] = {k: f[k] for k in f.files}; r = rivers(); G["lines"] = r; p = np.concatenate(r); G["river"] = p; G["flow"] = np.concatenate([(lambda g: g / np.maximum(np.hypot(*g.T), 1e-3)[:, None])(np.gradient(nd.gaussian_filter1d(l[:, :2], 3, axis=0, mode="nearest"), axis=0)) for l in r]); G["tree"] = cKDTree(p[:, :2]); v = np.load(f"{OUT}/ways.npz"); G["way"] = v["p"]; G["ways"] = cKDTree(v["p"][:, :2]); G["bridges"] = v["bridges"]; h = G["f"]["H"]; keep = nd.gaussian_filter(((G["f"]["area"] > 7e5) | (G["f"]["lake"] > 0) | (G["f"]["fix"] > 0) | (G["f"]["sea"] < .01)).astype(np.float32), 3); keep = np.clip(keep * 3, 0, 1); G["f"]["soft"] = nd.gaussian_filter(h, 2.0) * (1 - keep) + h * keep; gz, gx = np.gradient(nd.gaussian_filter(h, .8), 16); G["f"]["tilt"] = np.hypot(gx, gz)
    m = f["lake"] > 0; d = nd.distance_transform_edt(~m, return_indices=True); G["f"]["mere"] = h[d[1][0], d[1][1]]; G["f"]["shore"] = nd.gaussian_filter(np.clip(d[0] - nd.distance_transform_edt(m), -30, 30), 2.2) * 16          # 호수의 높이와 물가까지의 거리(안쪽이 음수)
    x, z = np.meshgrid(np.arange(AREA[0] - 400, AREA[2] + 401, 8), np.arange(AREA[1] - 400, AREA[3] + 401, 8)); k = A.made(x, z); inn = (x >= AREA[0]) & (x <= AREA[2]) & (z >= AREA[1]) & (z <= AREA[3]); gap = nd.map_coordinates(nd.gaussian_filter(np.asarray(G["fine"][::4, ::4]), .7), [(z - AREA[1]) / 4, (x - AREA[0]) / 4], order=1, mode="nearest") - nd.map_coordinates(G["f"]["soft"], [(z - Z0 * 1000) / 16, (x - X0 * 1000) / 16], order=1); ring = (k > -2) & (k < 9) & inn; i = nd.distance_transform_edt(~ring, return_distances=False, return_indices=True); G["gap"] = nd.gaussian_filter(np.where(ring, gap, gap[i[0], i[1]]), 1.2)          # 지은 땅의 가장자리와 어긋난 높이. 바깥 110m에 걸쳐 푼다
    x, z = np.meshgrid(np.arange(X0 * 1000, X1 * 1000 + 1, 16), np.arange(Z0 * 1000, Z1 * 1000 + 1, 16)); wet = (G["f"]["area"] > 3e6) | (G["f"]["sea"] < 0) | (G["f"]["lake"] > 0); own = A.owners(x, z, h, wet); own = np.stack([nd.gaussian_filter(o[::4, ::4], 5) for o in own]); G["own"] = own / own.sum(0)


def cell(c):
    f = G["f"]; i, j = c; x, z = np.meshgrid(X0 * 1000 + i * WIDE + np.arange(-4, N + 4) * STEP, Z0 * 1000 + j * WIDE + np.arange(-4, N + 4) * STEP); at = [(z - Z0 * 1000) / 16, (x - X0 * 1000) / 16]; g = lambda k, o=1: nd.map_coordinates(f[k].astype(np.float32), at, order=o, mode="nearest"); nat, sea = g("nat"), g("sea")
    if (sea < -1.2).all(): return None
    tilt = g("tilt"); shore = g("shore") + 34 * fbm(x * .009, z * .009, 962, 4); lake = shore < 0; mere = g("mere", 0); k0 = A.made(x, z); made = k0 > 0; f1 = fbm(x * .0022, z * .0022, 956, 5); f2 = fbm(x * .02, z * .02, 957, 4); f3 = fbm(x * .045, z * .045, 958, 4); dry = ~lake & ~made & (sea > 0); od = np.full(x.shape, 9999.)
    d, k = G["tree"].query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=260, workers=1); hit = d < 260; k = np.where(hit, k, 0); q = G["river"][k]; d = np.where(hit, d, 999).reshape(x.shape); y, half = q[:, 2].reshape(x.shape), q[:, 3].reshape(x.shape); d = d + 1.6 * f3 * np.minimum(half * .3, 2); deep = np.minimum(.5 + half * .10, 2.6)          # 물길: 바닥, 물가, 둔치
    free = np.minimum(smooth(50, 240, d), smooth(0, -200, k0)) * smooth(30, 160, shore) * smooth(.03, .15, sea); at = [at[0] + free * 3.2 * fbm(x * .0052, z * .0052, 981, 4), at[1] + free * 3.2 * fbm(x * .0052, z * .0052, 982, 4)]; H = nd.map_coordinates(f["soft"], at, order=3, mode="nearest") + nd.map_coordinates(G["gap"], [(z - AREA[1] + 400) / 8, (x - AREA[0] + 400) / 8], order=1, mode="nearest") * smooth(-110, 0, k0) * smooth(40, 90, np.where((x < 60) & (z > -330) & (z < 130), 0, 99)) + free * smooth(.05, .3, tilt) * 9 * fbm(x * .006, z * .006, 983, 5)
    crag = 1 - np.abs(2 * fbm(x * .012, z * .012, 961, 5)); H = H + dry * (1.1 * f2 * smooth(.02, .12, tilt) + .35 * f3 + smooth(.35, .8, tilt) * (9 * (crag - .8) + 2.4 * f3))
    level = np.where((d < half + 18) & ~made & ~((np.abs(x - 1180) < 160) & (z > 3900) & (z < 4214)), y, -999.); level = np.where(shore < 18, mere, level); level = np.where((sea < .02) & (level < SEA), SEA, np.where(level > -900, np.maximum(level, SEA), level)); run = G["flow"][k].reshape(*x.shape, 2) * smooth(half + 18, half, d)[..., None] * (~lake & (sea > 0))[..., None]
    bed = y - deep * smooth(1.1, .35, d / half); bank = smooth(half * 1.0, half * 1.0 + 14 + half + 2.0 * np.clip(H - y - 3, 0, 60), d); H = np.where(made | lake | (d > 250) | (sea <= 0), H, np.where(d < half, bed, y + .25 + (np.maximum(H, y + .3) - y - .25) * bank)); wet = np.where(made, 0, smooth(half + 5, half * .9, d))
    H = np.where(made, H, np.where(lake, mere - .1 - 4.5 * smooth(0, -90, shore), np.where((shore < 90) & (d > half + 6), mere + .2 + (np.maximum(H, mere + .25) - mere - .2) * smooth(0, 90, shore), H))); wet = np.maximum(wet, smooth(9, -2, shore) * ~made); H = np.where(sea < .05, np.minimum(H, SEA + .2 + np.maximum(sea, 0) * 60) - 14 * smooth(0, -.4, sea) - 1.2 * smooth(.01, -.02, sea), H); beach = smooth(.10, .03, sea) * smooth(.4, .15, tilt); wet = np.maximum(wet, smooth(.004, -.004, sea))
    q = [(z + 1300) / 4, (x + 1200) / 4]; inn = (q[0] >= 0) & (q[0] <= 600) & (q[1] >= 0) & (q[1] <= 350); od = np.where(inn, nd.map_coordinates(G["old"][1], q, order=1, mode="nearest"), 9999); oh = nd.map_coordinates(G["old"][0], q, order=1, mode="nearest"); H = H + (oh - H) * smooth(430, 70, od) * inn; old = od < 6          # 옛 땅의 둘레는 그 가장자리의 높이에서 시작한다
    # 큰 도시 동쪽에는 성벽 밖의 흙바닥(soil)과 벌판 사이에 층이 진다. 벌판의 높이에서 성벽 밑까지 비탈로 메운다
    edge = nd.map_coordinates(G["fine"], [np.clip(z - AREA[1], 0, 6032), np.full(x.shape, 1.)], order=1) - .12
    soil = np.interp(z, [-270, -262, -252, -240, -212, -204, -186, -168, -160, -150], [1.7, 1.7, .5, -1.3, -1.3, -1.7, -3.2, -4.5, -7.1, -7.1]) - .5
    foot = np.where(z < -166, 51., 57.); bank = soil + (edge - soil) * smooth(0, 1, np.clip((x - foot) / (64 - foot), 0, 1) ** .8)
    H = np.where((x > 48) & (x < 66) & (z > -304) & (z < -150), np.maximum(H, np.where(x >= foot, bank, -99)), H)
    H = np.where((x > 50) & (x < 66) & (z >= -150) & (z < -100), np.maximum(H, edge - .45 * np.maximum(64 - x, 0)), H)
    inA = (x >= AREA[0]) & (x <= AREA[2]) & (z >= AREA[1]) & (z <= AREA[3]); fine = nd.map_coordinates(G["fine"], [np.clip(z - AREA[1], 0, 6032), np.clip(x - AREA[0], 0, 2080)], order=1, mode="nearest") if inA.any() else H; H = np.where(inA, H + (fine - H) * smooth(-2, 40, k0), H); made = made | old
    dw, k = G["ways"].query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=60, workers=1); hit = dw < 60; q = G["way"][np.where(hit, k, 0)]; dw = np.where(hit, dw, 999).reshape(x.shape); wy, wr = q[:, 2].reshape(x.shape), q[:, 3].reshape(x.shape); on = ~made * smooth(half - 1.5, half + 1.5, d) * (sea > 0)          # 길: 바닥을 고르고 비탈을 완만하게 잇는다
    span = np.full(x.shape, 99.)
    for v in G["bridges"]:
        if abs(v[0] - x.mean()) < 700 and abs(v[1] - z.mean()) < 700: span = np.minimum(span, np.hypot(x - v[0], z - v[1]) - v[4] / 2)
    on = np.maximum(on, ~made * (sea > 0) * smooth(3, 9, span))          # 다리가 없는 작은 물은 길이 둑이 되어 지난다
    lay = smooth(wr + 9 + 1.6 * np.minimum(np.abs(H - wy), 16), wr + 1.5, dw) * on; H = H + (wy - H) * lay; way = smooth(wr + 2.2, wr * .6, dw + 1.2 * f3) * on
    w = np.stack([nd.map_coordinates(o, [at[0] / 4, at[1] / 4], order=1, mode="nearest") for o in G["own"]]); w = w * np.exp(3.2 * np.stack([np.zeros_like(x) if v.max() < .01 else fbm(x * .0035, z * .0035, 1000 + n, 4) for n, v in enumerate(w)])); w /= w.sum(0); L = list(A.LANDS.values()); kn = list(A.LANDS); blend = lambda e: np.tensordot(w.transpose(1, 2, 0), np.array([v[e] for v in L], float), 1); grass, dense = blend(2), blend(4); rim = np.hypot(np.maximum(np.maximum(AREA[0] - x, x - AREA[2]), 0), np.maximum(np.maximum(AREA[1] - z, z - AREA[3]), 0)); rim = np.minimum(rim, od); u = smooth(60, 700, rim)[..., None]; grass = np.array([178., 176., 112.]) * (1 - u) + grass * u
    gz, gx = np.gradient(H, STEP); t = np.hypot(gx, gz); crop = np.clip(w[kn.index(8)] + .8 * w[kn.index(10)] + .3 * w[kn.index(12)] + .35 * w[kn.index(15)], 0, 1) * smooth(-.05, .12, fbm(x * .004, z * .004, 958, 3)) * smooth(.16, .07, t) * (d > half + 12) * smooth(wr + 4, wr + 9, dw) * smooth(40, 110, rim); a, b = A.km(x, z)
    wood = smooth(-.10, .10, f1 + .3 * f2 + .75 * (dense - .5)) * smooth(.95, .6, tilt) * smooth(330, 230, H + 30 * f1) * smooth(.05, .16, sea) * (1 - crop) * smooth(half + 4, half + 16, d) * smooth(wr + 2.5, wr + 7, dw)
    for p in A.TOWNS + A.OLD: wood = wood * smooth(.10, .26, np.hypot(a - p[0], b - p[1]) + .22 * f1 + .05 * f2)
    wood = wood * smooth(6, 22, od) * smooth(4, -10, k0)
    bare = np.maximum(smooth(.62, 1.0, t + .3 * f3), smooth(240, 340, H + 40 * f1) * .7); s = np.s_[4:-4, 4:-4]; u8 = lambda *l: np.stack([np.clip(v[s] * 255, 0, 255).astype(np.uint8) for v in l], -1)
    cold = lambda c: float(np.clip((c[2] / c[1] - .60) / .16, 0, 1)); fir = np.tensordot(w.transpose(1, 2, 0), np.array([cold(v[3]) for v in L]), 1); fir = np.clip(.75 * fir + smooth(70, 200, H + 60 * f1) + .5 * f1, 0, 1); old = smooth(.8, .95, dense + .3 * f1) * smooth(150, 60, H)          # 숲의 갈래: 바늘잎나무, 늙은 큰 나무의 몫
    kind = np.stack([np.clip(v[s][4::8, 4::8] * 255, 0, 255).astype(np.uint8) for v in (fir, old)], -1)
    water = np.where(level > -900, np.clip((level - LOW) / UNIT, 1, 65535), 0)[s][::2, ::2].astype(np.uint16); run = np.clip(run[s][::2, ::2] * 127, -127, 127).astype(np.int8)
    here = bool((nat > -.25).any())
    return i, j, here, np.clip((H[s] - LOW) / UNIT, 0, 65535).astype(np.uint16), u8(wood * .9, np.where(made, 0, bare), np.where(made, 0, wet * .95 * (1 - way)), np.where(made & ~((x > 48) & (x < 67) & (z > -304) & (z < -100)), 1, np.maximum(beach, way))), np.concatenate([np.clip(grass[s], 0, 255).astype(np.uint8), u8(crop)], -1), kind, water, run


def cells(to):
    os.makedirs(to, exist_ok=True); A.settle(); ready(); n = 0; have = []
    with Pool(4) as pool:
        for r in pool.imap_unordered(cell, [(i, j) for j in range(CZ) for i in range(CX)], 4):
            if r: i, j, on, h, m, c, k, w, v = r; have += [[i, j]] * on; open(f"{to}/{i}_{j}.bin", "wb").write(h.tobytes() + m.tobytes() + c.tobytes() + k.tobytes() + w.tobytes() + v.tobytes()); n += 1
    json.dump(dict(x=X0 * 1000, z=Z0 * 1000, cells=[CX, CZ], have=have, bridges=np.round(G["bridges"], 3).tolist(), lines=[[round(float(v), 2) for v in l[::3].ravel()] for l in G["lines"]]), open(f"{to}/base.json", "w")); print("칸", len(have), n, "of", CX * CZ, "물길", len(G["lines"]))


if __name__ == "__main__": globals()[sys.argv[1]](*sys.argv[2:])
