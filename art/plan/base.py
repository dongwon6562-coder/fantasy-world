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
    f = G["f"]; H, rec, area = f["H"].ravel(), f["rec"].ravel(), f["area"].ravel(); w = f["H"].shape[1]; big = (area > 7e5) & (f["fix"].ravel() == 0) & (f["lake"].ravel() == 0) & (f["nat"].ravel() > -.3); into = np.bincount(rec[big & (rec != np.arange(rec.size))], minlength=rec.size); used = np.zeros(rec.size, bool); out = []
    for i in np.flatnonzero(big & (into == 0)):
        l = [i]
        while not used[l[-1]] and rec[l[-1]] != l[-1] and big[l[-1]]: used[l[-1]] = True; l.append(rec[l[-1]])
        if len(l) < 6: continue
        l = np.array(l); p = np.stack([X0 * 1000 + (l % w) * 16., Z0 * 1000 + (l // w) * 16.], -1); a, b = p[0].copy(), p[-1].copy(); p = nd.gaussian_filter1d(p, 2.2, axis=0, mode="nearest"); k = np.minimum(np.arange(len(p)), np.arange(len(p))[::-1])[:, None] / 5.; k = np.clip(k, 0, 1); p = p * k + np.where(np.arange(len(p))[:, None] < len(p) / 2, a, b) * (1 - k)
        y = np.minimum.accumulate(H[l]); half = np.clip((area[l] / 1e6) ** .42 * 2.6, 1.6, 30); s = np.arange(len(l)) * 16.; t = np.arange(0, s[-1], 4.); out.append(np.stack([np.interp(t, s, q) for q in (*p.T, y, half)], -1))
    for l, w_ in ((A.BIG, 30), (A.AUREN, 24), (A.F.REED, 12)):          # 높이가 정해진 첫 출시 땅의 강
        q = A.curve([p[:2] for p in l], 4.); e = np.array(l, float); y = np.interp(np.arange(len(q)), [int(np.argmin(np.hypot(*(q - p[:2]).T))) for p in e], e[:, 2]); m = (q[:, 1] > -1810) & (q[:, 1] < 2900) if l is A.BIG else q[:, 1] < 4300 if l is A.AUREN else np.ones(len(q), bool); out.append(np.stack([*q[m].T, y[m], np.full(m.sum(), w_)], -1))
    return out


def ready():
    f = np.load(f"{OUT}/aurenfeld.npz"); G["f"] = {k: f[k] for k in f.files}; r = rivers(); G["lines"] = r; p = np.concatenate(r); G["river"] = p; G["tree"] = cKDTree(p[:, :2]); h = G["f"]["H"]; gz, gx = np.gradient(nd.gaussian_filter(h, .8), 16); G["f"]["tilt"] = np.hypot(gx, gz)
    x, z = np.meshgrid(np.arange(X0 * 1000, X1 * 1000 + 1, 16), np.arange(Z0 * 1000, Z1 * 1000 + 1, 16)); wet = (G["f"]["area"] > 3e6) | (G["f"]["sea"] < 0) | (G["f"]["lake"] > 0); own = A.owners(x, z, h, wet); own = np.stack([nd.gaussian_filter(o[::4, ::4], 5) for o in own]); G["own"] = own / own.sum(0)


def cell(c):
    f = G["f"]; i, j = c; x, z = np.meshgrid(X0 * 1000 + i * WIDE + np.arange(-4, N + 4) * STEP, Z0 * 1000 + j * WIDE + np.arange(-4, N + 4) * STEP); at = [(z - Z0 * 1000) / 16, (x - X0 * 1000) / 16]; g = lambda k, o=1: nd.map_coordinates(f[k].astype(np.float32), at, order=o, mode="nearest"); nat, sea = g("nat"), g("sea")
    if (nat < -.25).all() or (sea < -1.2).all(): return None
    H = g("H", 3); tilt = g("tilt"); lake = g("lake", 0) > 0; made = g("made") > .5; f1 = fbm(x * .0022, z * .0022, 956, 5); f2 = fbm(x * .02, z * .02, 957, 4); f3 = fbm(x * .045, z * .045, 958, 4); dry = ~lake & ~made & (sea > 0)
    crag = 1 - np.abs(2 * fbm(x * .012, z * .012, 961, 5)); H = H + dry * (1.1 * f2 * smooth(.02, .12, tilt) + .35 * f3 + smooth(.35, .8, tilt) * (9 * (crag - .8) + 2.4 * f3))
    d, k = G["tree"].query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=160, workers=1); hit = d < 160; k = np.where(hit, k, 0); q = G["river"][k]; d = np.where(hit, d, 999).reshape(x.shape); y, half = q[:, 2].reshape(x.shape), q[:, 3].reshape(x.shape); d = d + 1.6 * f3 * np.minimum(half * .3, 2); deep = np.minimum(.5 + half * .10, 2.6)          # 물길: 바닥, 물가, 둔치
    bed = y - deep * smooth(1.1, .35, d / half); bank = smooth(half * 1.0, half * 1.0 + 14 + half, d); H = np.where(made | lake | (d > 150) | (sea <= 0), H, np.where(d < half, bed, y + .25 + (np.maximum(H, y + .3) - y - .25) * bank)); wet = np.where(made, 0, smooth(half + 5, half * .9, d))
    H = np.where(lake, H - 3.0 * smooth(0, 60, nd.distance_transform_edt(lake) * STEP), H); wet = np.maximum(wet, nd.gaussian_filter(lake.astype(float), 1.2)); H = np.where(sea < .05, np.minimum(H, SEA + .2 + np.maximum(sea, 0) * 60) - 14 * smooth(0, -.4, sea) - 1.2 * smooth(.01, -.02, sea), H); beach = smooth(.10, .03, sea) * smooth(.4, .15, tilt); wet = np.maximum(wet, smooth(.004, -.004, sea))
    w = np.stack([nd.map_coordinates(o, [at[0] / 4, at[1] / 4], order=1, mode="nearest") for o in G["own"]]); w = w * np.exp(3.2 * np.stack([np.zeros_like(x) if v.max() < .01 else fbm(x * .0035, z * .0035, 1000 + n, 4) for n, v in enumerate(w)])); w /= w.sum(0); L = list(A.LANDS.values()); kn = list(A.LANDS); blend = lambda e: np.tensordot(w.transpose(1, 2, 0), np.array([v[e] for v in L], float), 1); grass, dense = blend(2), blend(4)
    gz, gx = np.gradient(H, STEP); t = np.hypot(gx, gz); crop = np.clip(w[kn.index(8)] + .8 * w[kn.index(10)] + .3 * w[kn.index(12)] + .35 * w[kn.index(15)], 0, 1) * smooth(-.05, .12, fbm(x * .004, z * .004, 958, 3)) * smooth(.16, .07, t) * (d > half + 12); a, b = A.km(x, z)
    wood = smooth(-.10, .10, f1 + .3 * f2 + .75 * (dense - .5)) * smooth(.95, .6, tilt) * smooth(330, 230, H + 30 * f1) * smooth(.05, .16, sea) * (1 - crop) * smooth(half + 4, half + 16, d)
    for p in A.TOWNS + A.OLD: wood = wood * smooth(.12, .26, np.hypot(a - p[0], b - p[1]))
    bare = np.maximum(smooth(.62, 1.0, t + .3 * f3), smooth(240, 340, H + 40 * f1) * .7); s = np.s_[4:-4, 4:-4]; u8 = lambda *l: np.stack([np.clip(v[s] * 255, 0, 255).astype(np.uint8) for v in l], -1)
    cold = lambda c: float(np.clip((c[2] / c[1] - .60) / .16, 0, 1)); fir = np.tensordot(w.transpose(1, 2, 0), np.array([cold(v[3]) for v in L]), 1); fir = np.clip(.75 * fir + smooth(70, 200, H + 60 * f1) + .5 * f1, 0, 1); old = smooth(.8, .95, dense + .3 * f1) * smooth(150, 60, H)          # 숲의 갈래: 바늘잎나무, 늙은 큰 나무의 몫
    kind = np.stack([np.clip(v[s][4::8, 4::8] * 255, 0, 255).astype(np.uint8) for v in (fir, old)], -1)
    return i, j, np.clip((H[s] - LOW) / UNIT, 0, 65535).astype(np.uint16), u8(wood * .9, bare, np.maximum(wet * .95, .0), beach), np.concatenate([np.clip(grass[s], 0, 255).astype(np.uint8), u8(crop)], -1), kind


def cells(to):
    os.makedirs(to, exist_ok=True); A.settle(); ready(); n = 0
    with Pool(4) as pool:
        for r in pool.imap_unordered(cell, [(i, j) for j in range(CZ) for i in range(CX)], 4):
            if r: i, j, h, m, c, k = r; open(f"{to}/{i}_{j}.bin", "wb").write(h.tobytes() + m.tobytes() + c.tobytes() + k.tobytes()); n += 1
    json.dump(dict(x=X0 * 1000, z=Z0 * 1000, cells=[CX, CZ], lines=[[round(float(v), 2) for v in l[::3].ravel()] for l in G["lines"]]), open(f"{to}/base.json", "w")); print("칸", n, "of", CX * CZ, "물길", len(G["lines"]))


if __name__ == "__main__": globals()[sys.argv[1]](*sys.argv[2:])
