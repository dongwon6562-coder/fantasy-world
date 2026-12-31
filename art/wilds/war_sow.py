"""옛 전쟁의 들(war.py)에 숲과 밭과 붉은 꽃을 심고, 게임이 읽는 그림과 자리에 이어 붙인다. 하는 일의 순서는 white_sow.py와 같다. war.py land가 먼저다.

gv python war_sow.py veil sow paint plan    그다음 pack.gd와 mountain.py far. 옛 땅의 것은 OUT/nowW(게임에 든 것을 unpack.gd로 푼 것)에서 그대로 가져온다
"""
import json
import os
import sys

from scipy import ndimage as nd
from scipy.spatial import cKDTree

import region
import broad_maps as B
import wide as WD
from war import *           # noqa: F403
from war_town import LAID, HOMES_, SHADE_, PENS, RICKS, KX, KZ

NOW = f"{OUT}/nowW"
AT = lambda k: tuple(LAID[k][0])
CLEAR = [(TOWN, 78), ((KX, KZ), 58), (AT("bluecamp"), 34), (AT("blackcamp"), 32), (AT("engines"), 44), ((1540, 3462), 9), (AT("nameless"), 28), (AT("ogrepit"), 34), (AT("crowtree"), 24), (AT("lostvillage"), 38), (AT("coldbeacon"), 16), (AT("minemouth"), 12), (AT("poppyhill"), 60), (BRIDGE, 34), (AT("warfield"), 60)] + [((q[0], q[1]), q[4] + 2) for q in HOMES_]
WELL = lambda x, z: smooth(330, 210, np.hypot((x - 585) / 1.35, z - 3435) + 70 * fbm(x * .008, z * .008, 1301, 3))          # 싸움터: 나무가 없다
grid = lambda: np.meshgrid(np.arange(BX, BX + BW + 1, 1.), np.arange(Z0, SOUTH + 1, 1.))


def pieces():
    w = dict(np.load(f"{OUT}/war.npz")); return w, w["H"].astype(float), w["near"].astype(float), w["level"].astype(float), *grid()


def fresh(w, x, z):
    """새로 칠하고 심는 정도. 굽은 줄을 따라 옛 땅과 섞이고, 옛 소금길의 끝은 따로 지운다"""
    s = w["seam"].astype(float); f = smooth(-34, 14, s + 14 * fbm(x * .03, z * .03, 1302, 3)); lane = smooth(135, 95, np.hypot(x - 715, z - 2768)) * (z > 2636); return np.maximum(f, lane) * (z > Z0 + 40)


def blooms(x, z, w):
    f = fbm(x * .008, z * .008, 1303, 3); d = np.hypot((x - 640) / 1.55, z - 3790) + 90 * f; hill = smooth(210, 95, d) * smooth(.24, .50, .55 + .8 * fbm(x * .024, z * .024, 1304, 3) + .4 * smooth(150, 40, d))
    few = smooth(.22, .46, fbm(x * .012, z * .012, 1305, 3)) * WELL(x, z) * .85 + smooth(.30, .56, fbm(x * .010 + 5, z * .010, 1306, 3)) * smooth(1050, 940, x) * smooth(3560, 3680, z) * .8; return np.clip(np.maximum(hill, few), 0, 1) * smooth(.75, .5, np.hypot(*np.gradient(nd.gaussian_filter(w["H"].astype(float), 2))))


def veil():
    w, H, near, level, x, z = pieces(); f1, mid = fbm(x * .008, z * .008, 1311, 4), fbm(x * .02, z * .02, 1312, 3); f2 = fbm(x * .03, z * .03, 1313, 3)
    slope = np.hypot(*np.gradient(nd.gaussian_filter(H, 5))); big = nd.distance_transform_edt(np.isnan(level)); at = lambda p, ax=1., az=1.: np.hypot((x - p[0]) / ax, (z - p[1]) / az); q = np.ones(x.shape, bool)
    for k in w:
        if k.startswith("water_warbrook"): c = w[k]; q[(c[:, 2] - Z0).round().astype(int).clip(0, DEEP), (c[:, 0] - BX).round().astype(int)] = False
    brook = nd.distance_transform_edt(q); bloom = blooms(x, z, w)
    tree = f1 - .06 + .30 * f2 + .24 * smooth(.22, .5, slope) + .30 * smooth(24, 8, brook) + .16 * smooth(34, 12, big) + .26 * smooth(1760, 1980, x) + .30 * smooth(3960, 4130, z) + .24 * smooth(230, 100, x) + .28 * bell(at((1540, 3090), 1.4), 190) + .22 * bell(at((1200, 3780), 1.), 200)
    tree -= 1.2 * WELL(x, z) + .7 * bloom + .34 * bell(at((900, 3850), 1.3), 200) + .5 * bell(at((1440, 3480), 1.3), 130) + .4 * bell(at((KX, KZ)), 170); wood = smooth(-.08, .16, tree) * smooth(1.0, .66, slope) * smooth(1.5, 6, near)
    for p, r in CLEAR: wood *= smooth(r - 4, r + 14, at(p) + 9 * mid)
    v = np.load(f"{OUT}/white_veil.npz")["wood"][Z0 - 1162:].astype(float); n = len(v); k = fresh(w, x, z); wood[:n] = wood[:n] * k[:n] + v * (1 - k[:n])
    g = np.random.default_rng(65); x_, z_ = x + 26 * f1 + 9 * mid, z + 26 * fbm(x * .009, z * .009, 1314, 3); ux, uz = (x_ * np.cos(-.3) + z_ * np.sin(-.3)) * .7, (-x_ * np.sin(-.3) + z_ * np.cos(-.3)) * 1.25; b_ = (slice(3650 - Z0, 4180 - Z0), slice(600 - BX, 1300 - BX)); U = np.stack([ux[b_], uz[b_]], -1); sd = np.stack([g.uniform(U[..., 0].min(), U[..., 0].max(), 170), g.uniform(U[..., 1].min(), U[..., 1].max(), 170)], -1); small = U[::6, ::6].reshape(-1, 2)
    for _ in range(3): i = cKDTree(sd).query(small)[1]; k_ = np.bincount(i, minlength=len(sd)); sd = np.where(k_[:, None] > 0, np.stack([np.bincount(i, small[:, j], len(sd)) for j in (0, 1)], -1) / np.maximum(k_, 1)[:, None], sd)
    own = cKDTree(sd).query(U.reshape(-1, 2), workers=-1)[1].reshape(U.shape[:2]); c_ = np.maximum(np.bincount(own.ravel(), minlength=len(sd)), 1); mean = lambda A: np.bincount(own.ravel(), A[b_].ravel().astype(float), len(sd)) / c_
    farm = (mean(slope) < .18) & (mean(wood) < .45) & (mean(at((935, 3910), 1.15)) < 205) & (g.random(len(sd)) > .10); keep = np.ones(x.shape, bool)
    for p, r in [(TOWN, 72)] + [((q[0], q[1]), q[4] + 4) for q in HOMES_]: keep &= at(p) + 8 * mid > r
    dry = (big > 15) & (brook > 7) & (near > 3.2) & (wood < .35) & (slope < .36) & (bloom < .25) & keep; good = nd.binary_opening(dry[b_] & farm[own], iterations=3); line = nd.grey_dilation(own, 3) != nd.grey_erosion(own, 3)
    rm = nd.distance_transform_edt(good & ~line); lab, m = nd.label(rm > 1.2); rm = np.where(np.bincount(lab.ravel())[lab] > 420, rm, 0) * (lab > 0); on = rm > 0; core = nd.distance_transform_edt(on) > 11; on &= nd.distance_transform_edt(~core) < 11.5; rm = np.where(on, np.minimum(rm, nd.distance_transform_edt(on)), 0)
    kinds = g.choice([1, 2, 3, 4, 5], len(sd), p=[.26, .16, .32, .12, .14]); gz, gx = np.gradient(nd.gaussian_filter(H, 12)); along = np.arctan2(mean(gz), mean(gx))
    room, kind, turn, rim = np.zeros(x.shape), np.zeros(x.shape, np.uint8), np.zeros(x.shape), np.zeros(x.shape, bool); room[b_] = rm; kind[b_] = np.where(rm > 0, kinds[own], 0); turn[b_] = np.where(rm > 0, (along[own] + np.pi / 2) % np.pi, 0); rim[b_] = good & line; rim &= nd.maximum_filter(room > 0, 9)
    for n_, (a, b, wd, dp, t) in enumerate(PENS): u, v_ = (x - a) * np.cos(t) - (z - b) * np.sin(t), (x - a) * np.sin(t) + (z - b) * np.cos(t); e = np.minimum(wd - np.abs(u), dp - np.abs(v_)); on = e > .3; room[on], kind[on], turn[on] = e[on] + .8, (4 if n_ % 4 else 3), t % np.pi
    wood = np.where(room > 0, 0, wood * smooth(0, 5, nd.distance_transform_edt(room <= 0)))
    np.savez_compressed(f"{OUT}/war_veil.npz", wood=wood.astype(np.float32), brook=brook.astype(np.float32), big=big.astype(np.float32), room=room.astype(np.float32), kind=kind, turn=turn.astype(np.float32), rim=rim)
    c = np.array([[172, 172, 112], [214, 178, 80], [196, 172, 112], [122, 94, 68], [104, 136, 70], [140, 156, 84]], float)[kind]; k = (bloom * (room <= 0))[..., None]; c = c * (1 - k) + np.array([176, 58, 40]) * k; k = w["battle"][..., None] * .7; c = c * (1 - k) + np.array([112, 88, 66]) * k
    r = np.random.default_rng(0).random(x.shape); c = np.where((nd.gaussian_filter((r < wood * .02).astype(float), 1.6) > .02)[..., None], [54, 82, 48], c); print("숲", wood.mean().round(2), "밭", (room > 0).mean().round(3), "꽃", bloom.mean().round(3))
    from PIL import Image
    s1, s2 = np.gradient(nd.gaussian_filter(H, 1.2)), np.gradient(nd.gaussian_filter(H, 10)); c = np.where((near < 1.2)[..., None], [230, 180, 110], c) * np.clip(1 - (s1[0] + s1[1]) * .35 - (s2[0] + s2[1]) * .5, .4, 1.3)[..., None]; c = np.where((~np.isnan(level) & (H < np.nan_to_num(level)))[..., None], [70, 120, 165], c); Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(f"{OUT}/war_veil.jpg", quality=90)


def sow():
    w, H, near, level, x, z = pieces(); v = np.load(f"{OUT}/war_veil.npz"); wood, room, big, brook, kind, rim = v["wood"].astype(float), v["room"].astype(float), v["big"].astype(float), v["brook"].astype(float), v["kind"], v["rim"]
    now = json.load(open(f"{NOW}/plan.json")); g = np.random.default_rng(1065); was = np.pad(np.fromfile(f"{NOW}/height.bin", "<f4").reshape(OLD - NZ + 1, BW + 1)[Z0 - NZ:].astype(float), ((0, SOUTH - OLD), (0, 0)), mode="edge")
    at = lambda a, x, z: nd.map_coordinates(a, [z - Z0, x - BX], order=1, mode="nearest"); tilt = np.hypot(*np.gradient(nd.gaussian_filter(H, 1))); lev = nd.grey_dilation(np.where(np.isnan(level), -99, level), 7); bloom = blooms(x, z, w); new, well, bat = fresh(w, x, z), WELL(x, z), w["battle"].astype(float)
    out, taken, TREE = {}, [np.zeros((1, 2)) - 9999], ("elder_a", "elder_b", "oak_a", "oak_b", "fir_a", "fir_b")
    for k in now["plants"]:
        a = np.fromfile(f"{NOW}/plant_{k}.bin", "<f4").reshape(-1, 6).astype(float); m = a[:, 2] > Z0 + 4; b = a[m]; dy = at(H, b[:, 0], b[:, 2]) - at(was, b[:, 0], b[:, 2]); b[:, 1] += dy
        ok = ((at(near, b[:, 0], b[:, 2]) > (3.4 if k in TREE else 1.6)) & (at(H, b[:, 0], b[:, 2]) > at(lev, b[:, 0], b[:, 2]) + .35)) | (np.abs(dy) < .05); ok &= (g.random(len(b)) > at(new, b[:, 0], b[:, 2])) & (np.abs(dy) < 14); out[k] = [a[~m], b[ok]]
        if k != "fern": taken.append(b[ok][:, [0, 2]])
    names = [k for k in w if k.startswith("way_")]; lines = np.vstack([w[k][:, [0, 2]] for k in names]); half = np.concatenate([np.full(len(w[k]), 1.6 if k.endswith("road") else .6) for k in names]); trail = cKDTree(lines); off = lambda a, b: (lambda q: q[0] - half[q[1]])(trail.query(np.stack([a, b], -1), workers=-1))

    def spread(n, want, gap, clear, away=3.0, field=False):
        a, b = g.uniform(BX + 5, BX + BW - 5, n), g.uniform(Z0 + 40, SOUTH - 5, n); q = g.random(n) < want(a, b) * at(new, a, b); a, b = a[q], b[q]; q = (at(H, a, b) > at(lev, a, b) + .5) & (off(a, b) > clear)
        if not field: q &= at(room, a, b) < .2
        a, b = a[q], b[q]; q = cKDTree(np.vstack(taken)).query(np.stack([a, b], -1), workers=-1)[0] > away; a, b = a[q], b[q]; gone = np.zeros(len(a), bool)
        for i, j in cKDTree(np.stack([a, b], -1)).query_pairs(gap, output_type="ndarray"):
            if not gone[i]: gone[j] = True
        a, b = a[~gone], b[~gone]; taken.append(np.stack([a, b], -1)); return a, b
    rows = lambda a, b, sink, size, way=None: np.stack([a, at(H, a, b) - sink, b, g.uniform(0, 6.28, len(a)) if way is None else way, np.broadcast_to(size, len(a)), a * 0], -1)

    def two(names, a, b, sink, s):
        t = g.random(len(a)) < .5
        for name, q in zip(names, (t, ~t)): out[name].append(rows(a[q], b[q], sink, s[q]))
    W, T, N = (lambda a, b: at(wood, a, b)), (lambda a, b: at(tilt, a, b)), (lambda a, b, f, s, o=2: fbm(a * f, b * f, s, o)); home = lambda a, b: np.min([np.hypot(a - p[0], b - p[1]) - r for p, r in CLEAR], 0); BL, WE = (lambda a, b: at(bloom, a, b)), (lambda a, b: at(well, a, b))
    q = np.array(SHADE_); out["oak_a"].append(rows(q[::2, 0], q[::2, 1], .1, q[::2, 2])); out["oak_b"].append(rows(q[1::2, 0], q[1::2, 1], .1, q[1::2, 2])); taken.append(q[:, :2]); q = np.array(RICKS); out["rick"].append(rows(q[:, 0], q[:, 1], .05, q[:, 2])); taken.append(q[:, :2])
    for n, (a, b, wide, deep, t) in enumerate(PENS):
        for s in range(4):
            ln, far_ = (2 * wide, deep) if s % 2 == 0 else (2 * deep, wide); m = max(round(ln / 3.0), 1)
            for i in range(m):
                if s == n % 4 and i == m // 2: continue
                u, vv = (i + .5) * ln / m - ln / 2, far_ * (1 if s < 2 else -1); u, vv = (u, vv) if s % 2 == 0 else (vv, u); px, pz = np.array([a + u * np.cos(t) + vv * np.sin(t)]), np.array([b - u * np.sin(t) + vv * np.cos(t)])
                if off(px, pz)[0] > 1: out["rail"].append(np.array([[px[0], at(H, px, pz)[0], pz[0], (t + (np.pi / 2 if s % 2 else 0)) % 6.283, ln / m / 3.0, 0]]))
    high = lambda a, b: np.clip(smooth(1780, 1980, a + 60 * N(a, b, .012, 1321)) * .85 + .8 * smooth(3980, 4120, b + 60 * N(a, b, .012, 1322)) + .5 * smooth(34, 60, at(H, a, b)), 0, 1); old_ = lambda a, b: bell(np.hypot((a - 1540) / 1.4, b - 3090), 170) + bell(np.hypot(a - 1210, b - 3800), 150)
    a, b = spread(90000, lambda a, b: W(a, b) * np.clip(old_(a, b), 0, 1) * .5 * (T(a, b) < .7), 9.0, 3.2); two(("elder_a", "elder_b"), a, b, .15, g.uniform(.7, 1.15, len(a))); hedge_ = nd.gaussian_filter(rim.astype(float), 1.0)
    def oaks(a, b):
        side = np.maximum(smooth(16, 5, at(brook, a, b)) * .30, smooth(3, 6, at(big, a, b)) * smooth(22, 9, at(big, a, b)) * .24 * smooth(-.15, .2, N(a, b, .02, 1323))); lone = (.004 + .030 * smooth(.05, .5, N(a, b, .012, 1324))) * (1 - .8 * BL(a, b)); bank = at(hedge_, a, b) * .14 * smooth(-.1, .25, N(a, b, .011, 1325)); return np.maximum.reduce([W(a, b) ** 1.3 * (1 - high(a, b)) * (.45 + .45 * (N(a, b, .02, 1326) > 0)), bank, lone, side]) * (T(a, b) < .6) * smooth(-2, 6, home(a, b)) * (1 - np.clip(1.15 * WE(a, b), 0, 1))
    a, b = spread(200000, oaks, 7.6, 5.0, 4.6); two(("oak_a", "oak_b"), a, b, .12, g.uniform(.55, 1.2, len(a)) * (.75 + .25 * W(a, b)))
    a, b = spread(230000, lambda a, b: W(a, b) * (.03 + .8 * high(a, b)) * (T(a, b) < .95), 4.6, 2.8, 3.4); two(("fir_a", "fir_b"), a, b, .3, g.uniform(.5, 1.15, len(a)))
    k_at = lambda a, b: kind[(b - Z0).round().astype(int).clip(0, DEEP), (a - BX).round().astype(int).clip(0, BW)]; a, b = spread(180000, lambda a, b: (k_at(a, b) == B.STUBBLE) * (at(room, a, b) > 4) * .8, 6.4, 3.0, 4.0, True); t = g.random(len(a)) < .10; out["stook"].append(rows(a[~t], b[~t], .03, g.uniform(.85, 1.15, (~t).sum()))); out["rick"].append(rows(a[t], b[t], .1, g.uniform(.85, 1.2, t.sum())))
    B.BZ = Z0; B.BD = DEEP; rail, hedge = B.edging(dict(room=room, kind=kind, rim=rim, near=near), H, x, z, g, off, at, taken); out["rail"] += rail; out["hedge"] += hedge
    keepside = lambda a, b: smooth(118, 74, np.hypot(a - KX, b - KZ)) * smooth(.4, .8, T(a, b)) * (T(a, b) < 1.05) * .5
    rocky = lambda a, b: np.clip(smooth(.5, .9, T(a, b)) * .24 * (T(a, b) < 1.0) + .03 * (N(a, b, .05, 1327) > .28) * (1 + 1.5 * W(a, b)) * (1 - BL(a, b)) * (1 - .6 * WE(a, b)) + .06 * smooth(9, 3, at(brook, a, b)) + keepside(a, b) + .05 * smooth(80, 34, np.hypot(a - 1880, b - 3850)), 0, 1) * smooth(-10, 2, home(a, b))
    a, b = spread(240000, rocky, 2.4, 1.8, 1.6); s = np.minimum(np.exp(g.normal(-.12, .6, len(a))), 3.4); r = rows(a, b, 0, s); r[:, 1] -= (.25 + .75 * np.minimum(T(a, b), 1.2)) * s; out["block"].append(r)
    a, b = spread(90000, lambda a, b: W(a, b) * .28, 3.4, 1.9, 1.7); out["boulder"].append(rows(a, b, .1, g.uniform(.6, 1.7, len(a))))
    edge = lambda a, b: np.maximum(np.maximum(W(a, b) * .5, smooth(.05, .3, W(a, b)) * smooth(.8, .4, W(a, b)) * .9), np.maximum(smooth(3, 5, at(big, a, b)) * smooth(12, 6, at(big, a, b)) * .5 * (N(a, b, .04, 1328) > .02), .012 * WE(a, b))) * smooth(-14, 0, home(a, b))
    for k, n, gap, want in (("log", 30000, 15, lambda a, b: W(a, b) * .4), ("stump", 30000, 14, lambda a, b: W(a, b) * .3 + .02 * WE(a, b)), ("sapling", 120000, 2.8, edge), ("fern", 520000, 1.0, lambda a, b: W(a, b) * .26 * (N(a, b, .09, 1329) > .05))): a, b = spread(n, want, gap, 1.3 if k == "fern" else 1.6, .8 if k == "fern" else 1.8); out[k].append(rows(a, b, .05, g.uniform(.7, 1.3, len(a))))
    out = {k: np.vstack(v_) for k, v_ in out.items()}; np.savez_compressed(f"{OUT}/war_plants.npz", **out); print({k: (now["plants"][k] // 6, len(a)) for k, a in out.items()})


def ready():
    region.BZ = B.BZ = WD.BZ = Z0; region.BD = B.BD = DEEP; return tuple(dict(np.load(f"{OUT}/{k}.npz")) for k in ("war", "war_veil", "war_plants"))


def paint():
    from PIL import Image; Image.MAX_IMAGE_PIXELS = None
    w, v, p = ready(); T = f"{OUT}/strip"; os.makedirs(T + "/textures", exist_ok=True); d = {**w, **v, **{k: a[(a[:, 2] >= Z0) & (a[:, 2] <= SOUTH)] for k, a in p.items()}}; x, z = grid(); a = d["way_warbridgeroad"]; d["way_warbridgeroad"] = a[np.hypot(a[:, 0] - BRIDGE[0], a[:, 2] - BRIDGE[1]) > 21]
    old_way = np.load(f"{OUT}/white.npz")["way_saltroad"]; d["way_saltroad"] = old_way[(old_way[:, 2] > Z0) & (old_way[:, 2] < 2644)]; B.load = lambda *more: d; B.GAME = T; region.HOMES[:] = HOMES_; region.GARDENS[:] = []
    B.BALD[:] = [((960, 3908), 13, .7), ((940, 3897), 9, .6), ((984, 3902), 9, .6), ((962, 3930), 8, .6), (AT("bluecamp"), 17, .55), (AT("blackcamp"), 17, .55), (AT("engines"), 26, .5), (AT("nameless"), 9, .4), (AT("ogrepit"), 19, .75), (AT("crowtree"), 7, .6), (AT("lostvillage"), 13, .4), (AT("coldbeacon"), 7, .5), (AT("minemouth"), 7, .8), (AT("warfield"), 60, .40), ((662, 3486), 9, .9), ((1540, 3462), 9, .9)]
    B.paint(); bloom = blooms(x, z, w); t = "/textures/"; sun = np.asarray(Image.open(T + t + "sunny.png")).copy(); sun[..., 2] = np.clip(128 - 127 * bloom * (v["room"] <= 0), 0, 255).astype(np.uint8); new = {k: np.asarray(Image.open(T + t + k + ".png")) for k in ("relief", "cover", "crop", "path")}; new["sunny"] = sun
    bat = nd.gaussian_filter(w["battle"].astype(float), .7); yard = .5 * smooth(50, 40, np.hypot(x - KX, (z - KZ) * 1.04) + 3 * fbm(x * .1, z * .1, 1331, 2)); worn = np.maximum(bat * .62 * smooth(-.35, .2, fbm(x * .13, z * .13, 1332, 3)), yard)
    pa = new["path"].copy(); one = pa if pa.ndim == 2 else pa[..., 0]; two_ = nd.zoom(worn, 2, order=1)[:one.shape[0], :one.shape[1]]; two_ = np.pad(two_, ((0, one.shape[0] - two_.shape[0]), (0, one.shape[1] - two_.shape[1])), mode="edge"); one[...] = np.maximum(one, (two_ * 255).astype(np.uint8)); new["path"] = pa; f0 = fresh(w, x, z)
    for k, a in new.items():
        old = np.asarray(Image.open(f"{NOW}/{k}.png")).astype(np.float32); e = 2 if k == "path" else 1; m = np.zeros(((SOUTH - NZ) * e + 1,) + old.shape[1:], np.float32); m[:len(old)] = old; r0 = (Z0 - NZ) * e
        f = f0 if e == 1 else (lambda q: np.pad(q, ((0, max(0, len(m) - r0 - q.shape[0])), (0, max(0, old.shape[1] - q.shape[1]))), mode="edge")[:len(m) - r0, :old.shape[1]])(np.repeat(np.repeat(f0, 2, 0), 2, 1)); f = np.round(f) if k == "crop" else f; f = f if a.ndim == 2 else f[..., None]
        m[r0:] = m[r0:] * (1 - f) + a * f; Image.fromarray(np.clip(m + .5, 0, 255).astype(np.uint8)).save(f"{GAME}/textures/{k}.png")
    c, o = np.asarray(Image.open(T + t + "cells.png")), np.asarray(Image.open(f"{NOW}/cells.png")); r0 = (Z0 - NZ) // 4; m = np.zeros(((SOUTH - NZ) // 4, BW // 4), np.uint8); m[:len(o)] = o; f = f0[2::4, 2::4][:len(c), :c.shape[1]] > .5; n = min(len(c), len(m) - r0); m[r0:r0 + n] = np.where(f[:n], c[:n], m[r0:r0 + n]); Image.fromarray(m).save(f"{GAME}/textures/cells.png"); print(m.shape, B.relief_size(f"{GAME}/textures"))


def settle(ways, H, names):
    for k in names: a = np.array(ways[k], float).reshape(-1, 3); a[:, 1] = nd.map_coordinates(H, [np.clip(a[:, 2] - NZ, 0, H.shape[0] - 1), np.clip(a[:, 0] - BX, 0, H.shape[1] - 1)], order=1); ways[k] = [round(float(q), 2) for q in a.ravel()]


def plan():
    w, v, p = ready(); now = json.load(open(f"{NOW}/plan.json")); H = np.load(f"{OUT}/all_H.npy").astype(float); (np.round(H * 128) / 128).astype("<f4").tofile(f"{GAME}/height.bin"); shade = np.load(f"{OUT}/shade.npy"); counts, flat = {}, []
    for k in p:
        a = p[k].copy(); m = (a[:, 2] >= Z0 + 40) & (a[:, 5] == 0); at = shade[(a[m, 2] - Z0).round().astype(int).clip(0, DEEP), (a[m, 0] - BX).round().astype(int).clip(0, BW)]; a[m, 5] = np.clip(at * (1.6 if k.startswith("oak") else 1.0) + (.35 if k.startswith("oak") else .08), .1, 1); counts[k] = len(a) * 6; flat.append(a.astype("<f4").ravel())
    np.concatenate(flat).tofile(f"{GAME}/plants.bin"); r2 = lambda a: [round(float(q), 2) for q in np.ravel(a)]
    now["area"] = [BX, NZ, BW, SOUTH - NZ]; now["plants"] = counts; mine = {k[4:]: r2(w[k][::4]) for k in w if k.startswith("way_")}; a = np.array(now["ways"]["saltroad"]).reshape(-1, 3); start = np.array(mine["warroad"]).reshape(-1, 3)[0]; now["ways"]["saltroad"] = r2(np.vstack([a[a[:, 2] < start[2] - .5], start])); now["ways"].update(mine); settle(now["ways"], H, [k for k in mine if k != "warbridgeroad"] + ["saltroad"])
    a = np.array(now["waters"]["south_auren"][1]).reshape(-1, 3); now["waters"]["south_auren"][1] = r2(a[a[:, 2] <= WATER + 6]); waters = {k[6:]: w[k] for k in w if k.startswith("water_")}; now["waters"].update({k: [18.5 if k == "aurenwar" else 2.8, r2(a[::4])] for k, a in waters.items()})
    now["laid"].update({k: [list(c), q] for k, (c, q) in LAID.items()}); json.dump(now, open(f"{GAME}/plan.json", "w"), separators=(",", ":")); pour(w, waters)


def pour(w, waters):
    import glb; m, H, n = glb.Model(), w["H"].astype(float), {}; x0, z0 = grid(); lv = w["level"].astype(float); done = np.zeros(H.shape, bool)
    for name in ["aurenwar"] + [k for k in waters if k.startswith("warbrook")]:
        line = waters[name]; big = name == "aurenwar"; half = spline(AURE)[1][1] if big else np.full(len(line), 2.6); lo, hi = line[:, [0, 2]].min(0) - 26, line[:, [0, 2]].max(0) + 26; step = 2 if big else 1; a = np.maximum(((lo - [BX, Z0]) // 2 * 2).astype(int), 0); b = np.minimum((hi - [BX, Z0]).astype(int), [BW, DEEP]); b_ = (slice(a[1], b[1] + 1), slice(a[0], b[0] + 1)); x, z, h = x0[b_], z0[b_], H[b_]; xy = line[:, [0, 2]]; run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(xy, axis=0).T))]); q, i = cKDTree(xy).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=40, workers=-1); i = np.minimum(i, len(line) - 1).reshape(x.shape); q = q.reshape(x.shape); Y = line[i, 1]; hf = half[np.minimum(i, len(half) - 1)]
        ahead = np.gradient(xy, axis=0); ahead /= np.linalg.norm(ahead, axis=1, keepdims=True) + 1e-9; side = (x - xy[i, 0]) * -ahead[i, 1] + (z - xy[i, 1]) * ahead[i, 0]; on = (q < hf + (4 if big else 1.6)) & (h < Y + .5)
        if big: on &= z > WATER - 3
        o, X, Z, Y, h, u2 = (t[::step, ::step] for t in (on, x, z, Y, h, np.stack([run[i], side], -1))); cells = (o[:-1, :-1] | o[1:, :-1] | o[:-1, 1:] | o[1:, 1:]) if step > 1 else (o[:-1, :-1] & o[1:, :-1] & o[:-1, 1:] & o[1:, 1:]); dn = done[b_][::step, ::step]; dn = dn[:-1, :-1] & dn[1:, 1:] & dn[1:, :-1] & dn[:-1, 1:]; cells &= ~dn; full_ = np.zeros(on.shape, bool); k_ = np.repeat(np.repeat(cells, step, 0), step, 1); full_[:k_.shape[0], :k_.shape[1]] = k_[:full_.shape[0], :full_.shape[1]]; done[b_] |= nd.binary_dilation(full_, iterations=1) if step > 1 else full_; wd, bg = o.shape[1], 80 // step
        for r in range(0, o.shape[0], bg):
            for c in range(0, wd, bg):
                rr, cc = np.nonzero(cells[r:r + bg, c:c + bg])
                if not len(rr): continue
                idx = (rr + r) * wd + cc + c; t = np.concatenate([np.stack([idx, idx + 1, idx + wd + 1], -1), np.stack([idx, idx + wd + 1, idx + wd], -1)]); k, inv = np.unique(t, return_inverse=True); a_, b2 = k // wd, k % wd; deep = np.clip(Y[a_, b2] - h[a_, b2], 0, 1); m.add(f"river__{name}_{r}_{c}", np.stack([X[a_, b2], Y[a_, b2], Z[a_, b2]], -1), inv.reshape(-1, 3)[:, ::-1], u2[a_, b2], np.tile([0, 1., 0], (len(k), 1)), np.stack([deep, deep * 0 + 1, deep * 0, deep * 0 + 1], -1)); n[name] = n.get(name, 0) + len(t)
    m.save(f"{GAME}/models/water_war.glb"); print("물", n)
    import white_sow as W4; W4.UNTIL = WATER - 1; o = dict(np.load(f"{OUT}/white.npz")); W4.pour(o, {k[6:]: o[k] for k in o if k.startswith("water_")})


if __name__ == "__main__":
    for job in sys.argv[1:]: globals()[job]()
