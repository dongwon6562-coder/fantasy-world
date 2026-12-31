"""새 남쪽 땅(white.py)에 숲과 밭과 꽃 언덕을 심고, 게임이 읽는 그림과 자리에 이어 붙인다. white.py land가 먼저다.

gv python white_sow.py veil    숲의 짙기와 밭 → OUT/white_veil.npz
gv python white_sow.py sow     심을 자리 → OUT/white_plants.npz (옛 땅의 것은 게임에 든 것 그대로)
gv python white_sow.py paint   새 띠의 그림을 만들어 옛 그림의 남쪽에 이어 붙인다 → game/wilds/textures
gv python white_sow.py plan    높이와 자리와 물 → height.bin, plants.bin, plan.json, models/water_white.glb. 그다음 pack.gd
"""
import json
import os
import sys

from scipy import ndimage as nd
from scipy.spatial import cKDTree

import region
import broad_maps as B
import wide as WD
import white as W_
from white import *           # noqa: F403
from white_town import LAID, HOMES_, SHADE_, PENS, RICKS

NOW = f"{OUT}/now"
UNTIL = 9999.                            # 큰 강을 여기까지만 붓는다(그 아래는 war_sow.py)
KEEP = OLD - NZ - 76                     # 옛 그림을 그대로 두는 줄의 수
CLEAR = [(TOWN, 92), ((1240, 1945), 78), (SPOT["beacon"], 24), (SPOT["lime"], 34), (SPOT["heath"], 26), (SPOT["bees"], 34), (ISLE, 40), (SPOT["moss"], 26), (SPOT["landing"], 20), (SPOT["dragon"], 120), (SPOT["coombe"], 12), (SPOT["wreck"], 16), (WB, 26), (EB, 26)]
CLEAR += [((1300, 2186), 20), ((1270, 2213), 10)] + [((q[0], q[1]), q[4] + 2) for q in HOMES_]
grid = lambda: np.meshgrid(np.arange(BX, BX + BW + 1, 1.), np.arange(Z0, SOUTH + 1, 1.))


def pieces():
    w = dict(np.load(f"{OUT}/white.npz")); return w, w["H"].astype(float), w["near"].astype(float), w["level"].astype(float), *grid()


def tones(x, z, w):
    """땅의 빛깔: 백악이 드러난 정도(양수), 보랏빛 꽃이 덮인 정도(음수)"""
    s, H = w["cliff"].astype(float), w["H"].astype(float); tilt = np.hypot(*np.gradient(nd.gaussian_filter(H, 1.2))); f = fbm(x * .03, z * .03, 931, 3)
    chalk = smooth(-52, -14, s + 14 * f) * smooth(430, 240, s + 60 * f) * (s > -90)
    chalk = np.maximum(chalk, smooth(150, 100, np.hypot(x - SPOT["lime"][0], z - SPOT["lime"][1])) * smooth(1420, 1480, x))
    chalk = np.maximum(chalk, smooth(1470, 1540, x + 40 * f) * smooth(1330, 1430, z) * smooth(2700, 2600, z) * smooth(2040, 1960, x + 40 * f))
    d = np.hypot((x - 430) / 1.25, z - 2080) + 120 * fbm(x * .008, z * .008, 932, 3) + 30 * f
    bloom = smooth(305, 190, d) * smooth(.30, .52, .5 + .8 * fbm(x * .022, z * .022, 933, 3) + .45 * smooth(210, 60, d))
    more = smooth(.22, .36, fbm(x * .010, z * .010, 934, 3)) * smooth(760, 620, x) * smooth(1750, 1850, z) * smooth(2560, 2440, z) * .9
    return chalk, np.clip(np.maximum(bloom, more), 0, 1)


def dragon(x, z):
    """언덕의 풀을 걷어 내어 그린 하얀 용. 서쪽에서 올려다보면 바로 선다. (선까지의 거리 - 굵기)"""
    u, v = (z - SPOT["dragon"][1]) , -(x - SPOT["dragon"][0] + 16)          # u는 오른쪽(남), v는 언덕 아래쪽이 음수가 되게 뒤집는다
    v = -v; u = -u; k = 1 / 1.02
    body = [(-62, -8, 1.6), (-50, 6, 2.6), (-34, 10, 4.2), (-16, 3, 6.0), (2, -4, 6.6), (20, -2, 5.4), (34, 9, 3.6), (42, 22, 3.0), (52, 30, 3.4), (62, 28, 2.2)]
    tail = [(-62, -8, 1.6), (-74, -14, 1.5), (-84, -8, 1.3), (-86, 4, 1.2), (-78, 10, 1.0)]
    lines = [body, tail, [(8, 0, 4.0), (0, 18, 3.0), (-10, 32, 2.0), (-24, 42, 1.2)], [(4, 6, 2.6), (12, 22, 1.8), (14, 38, 1.2), (8, 50, .9)], [(-4, 22, 1.6), (6, 28, 1.3), (14, 38, 1.0), (8, 50, .8)],
             [(18, -4, 3.2), (24, -16, 2.4), (18, -26, 1.8), (26, -30, 1.4)], [(6, -8, 3.0), (6, -20, 2.2), (-2, -28, 1.8), (6, -33, 1.3)], [(-24, 4, 3.4), (-30, -10, 2.6), (-24, -20, 2.0), (-32, -26, 1.4)], [(-36, 8, 3.0), (-44, -8, 2.2), (-40, -18, 1.7), (-48, -23, 1.3)],
             [(52, 31, 1.6), (47, 40, 1.2), (40, 44, .9), (36, 43, .7)], [(62, 28, 1.6), (70, 24, 1.2), (74, 20, 1.0), (76, 19, .8)]]
    best = np.full(x.shape, 99.)
    for l in lines:
        p, (r,) = spline(l, .5); d, i = cKDTree(p).query(np.stack([(u * k).ravel(), (v * k).ravel()], -1), distance_upper_bound=20, workers=-1); r_ = r[np.minimum(i, len(p) - 1)]; best = np.minimum(best, (d - r_).reshape(x.shape))
    return np.maximum(best, 1.3 - np.hypot(u * k - 55, v * k - 31))          # 눈


def veil():
    w, H, near, level, x, z = pieces()
    f1, f2, mid = fbm(x * .008, z * .008, 921, 4), fbm(x * .03, z * .03, 922, 3), fbm(x * .02, z * .02, 908, 3)
    slope = np.hypot(*np.gradient(nd.gaussian_filter(H, 5))); big = nd.distance_transform_edt(np.isnan(level)); at = lambda p, ax=1., az=1.: np.hypot((x - p[0]) / ax, (z - p[1]) / az)
    chalk, bloom = tones(x, z, w); s = w["cliff"].astype(float)
    q = np.ones(x.shape, bool)
    for k in w:
        if k.startswith("water_rill"): c = w[k]; q[(c[:, 2] - Z0).round().astype(int).clip(0, DEEP), (c[:, 0] - BX).round().astype(int)] = False
    brook = nd.distance_transform_edt(q)
    tree = f1 + .02 + .30 * f2 + .55 * bell(at((330, 1560), 1.7), 230) + .30 * smooth(.22, .5, slope) + .30 * smooth(24, 8, brook) + .16 * smooth(34, 12, big) + .20 * smooth(1750, 1950, x) + .22 * smooth(2560, 2760, z)
    tree -= .62 * chalk + .60 * smooth(330, 190, at((430, 2080), 1.25)) + .30 * bell(at((960, 1930), 1.3), 260) + .15 * bell(at((1050, 2580)), 160)
    wood = smooth(-.08, .16, tree) * smooth(1.0, .66, slope) * smooth(1.5, 6, near)
    for p, r in CLEAR: wood *= smooth(r - 4, r + 12, at(p) + 9 * mid)
    wood *= 1 - smooth(-60, -30, s) * smooth(40, 10, s)          # 절벽과 그 밑
    v = np.load(f"{OUT}/veil_all.npz")["wood"][Z0 - NZ:].astype(float); n = len(v); k = np.ones(x.shape); k[:n] = smooth(SEAM - 30, SEAM + 60, (z + 60 * f1)[:n]); k[:n][z[:n] < Z0 + 40] = 0; wood[:n] = wood[:n] * k[:n] + v * (1 - k[:n]); wood[n:] = wood[n:]
    # 밭: 읍의 서쪽과 남서쪽
    hum = f1; x_, z_ = x + 26 * hum + 9 * mid, z + 26 * fbm(x * .009, z * .009, 923, 3); ux, uz = (x_ * np.cos(.25) + z_ * np.sin(.25)) * .60, (-x_ * np.sin(.25) + z_ * np.cos(.25)) * 1.2; g = np.random.default_rng(64)
    b_ = (slice(1640 - Z0, 2480 - Z0), slice(640 - BX, 1200 - BX)); U = np.stack([ux[b_], uz[b_]], -1); sd = np.stack([g.uniform(U[..., 0].min(), U[..., 0].max(), 210), g.uniform(U[..., 1].min(), U[..., 1].max(), 210)], -1); small = U[::6, ::6].reshape(-1, 2)
    for _ in range(3):
        i = cKDTree(sd).query(small)[1]; k_ = np.bincount(i, minlength=len(sd)); sd = np.where(k_[:, None] > 0, np.stack([np.bincount(i, small[:, j], len(sd)) for j in (0, 1)], -1) / np.maximum(k_, 1)[:, None], sd)
    own = cKDTree(sd).query(U.reshape(-1, 2), workers=-1)[1].reshape(U.shape[:2]); c_ = np.maximum(np.bincount(own.ravel(), minlength=len(sd)), 1); mean = lambda A: np.bincount(own.ravel(), A[b_].ravel().astype(float), len(sd)) / c_
    farm = (mean(slope) < .17) & (mean(wood) < .45) & (mean(np.minimum(at((960, 1830), 1.2), at((960, 2130), 1.1))) < 215) & (g.random(len(sd)) > .08); keep = np.ones(x.shape, bool)
    for p, r in [(TOWN, 100), (SPOT["wreck"], 26)] + [((q[0], q[1]), q[4] + 4) for q in HOMES_]: keep &= at(p) + 10 * mid > r
    keep &= x + 26 * mid < 1176          # 밭이 곧게 잘려 보이지 않게
    dry = (big > 15) & (brook > 7) & (near > 3.2) & (wood < .35) & (slope < .36) & keep; good = nd.binary_opening(dry[b_] & farm[own], iterations=3); line = nd.grey_dilation(own, 3) != nd.grey_erosion(own, 3)
    rm = nd.distance_transform_edt(good & ~line); lab, m = nd.label(rm > 1.2); rm = np.where(np.bincount(lab.ravel())[lab] > 420, rm, 0) * (lab > 0); on = rm > 0; core = nd.distance_transform_edt(on) > 11; on &= nd.distance_transform_edt(~core) < 11.5; rm = np.where(on, np.minimum(rm, nd.distance_transform_edt(on)), 0)
    kinds = g.choice([1, 2, 3, 4, 5], len(sd), p=[.38, .14, .12, .14, .22]); gz, gx = np.gradient(nd.gaussian_filter(H, 12)); along = np.arctan2(mean(gz), mean(gx))
    room, kind, turn, rim = np.zeros(x.shape), np.zeros(x.shape, np.uint8), np.zeros(x.shape), np.zeros(x.shape, bool); room[b_] = rm; kind[b_] = np.where(rm > 0, kinds[own], 0); turn[b_] = np.where(rm > 0, (along[own] + np.pi / 2) % np.pi, 0); rim[b_] = good & line; rim &= nd.maximum_filter(room > 0, 9)
    for n_, (a, b, wd, dp, t) in enumerate(PENS):          # 텃밭
        u, v_ = (x - a) * np.cos(t) - (z - b) * np.sin(t), (x - a) * np.sin(t) + (z - b) * np.cos(t); e = np.minimum(wd - np.abs(u), dp - np.abs(v_)); on = e > .3; room[on], kind[on], turn[on] = e[on] + .8, (4 if n_ % 4 else 3), t % np.pi
    wood = np.where(room > 0, 0, wood * smooth(0, 5, nd.distance_transform_edt(room <= 0)))
    np.savez_compressed(f"{OUT}/white_veil.npz", wood=wood.astype(np.float32), brook=brook.astype(np.float32), big=big.astype(np.float32), room=room.astype(np.float32), kind=kind, turn=turn.astype(np.float32), rim=rim)
    c = np.array([[176, 178, 118], [214, 178, 80], [196, 172, 112], [122, 94, 68], [104, 136, 70], [140, 156, 84]], float)[kind]; tilt = np.hypot(*np.gradient(H)); k = np.maximum(chalk * smooth(.5, .8, tilt), smooth(.4, -.4, dragon(x, z)))[..., None]; c = c * (1 - k) + 255 * k; k = (bloom * (room <= 0))[..., None]; c = c * (1 - k) + np.array([150, 104, 176]) * k
    r = np.random.default_rng(0).random(x.shape); c = np.where((nd.gaussian_filter((r < wood * .02).astype(float), 1.6) > .02)[..., None], [54, 82, 48], c); print("숲", wood.mean().round(2), "밭", (room > 0).mean().round(3))
    from PIL import Image
    s1, s2 = np.gradient(nd.gaussian_filter(H, 1.2)), np.gradient(nd.gaussian_filter(H, 10)); c = np.where((near < 1.2)[..., None], [230, 180, 110], c) * np.clip(1 - (s1[0] + s1[1]) * .35 - (s2[0] + s2[1]) * .5, .4, 1.3)[..., None]; c = np.where((~np.isnan(level) & (H < np.nan_to_num(level)))[..., None], [70, 120, 165], c); Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(f"{OUT}/white_veil.jpg", quality=90)


def sow():
    w, H, near, level, x, z = pieces(); v = np.load(f"{OUT}/white_veil.npz"); wood, room, big, brook, kind, rim = v["wood"].astype(float), v["room"].astype(float), v["big"].astype(float), v["brook"].astype(float), v["kind"], v["rim"]
    now = json.load(open(f"{NOW}/plan.json")); g = np.random.default_rng(1064); was = np.fromfile(f"{NOW}/height.bin", "<f4").reshape(OLD - NZ + 1, BW + 1)[Z0 - NZ:].astype(float)
    at = lambda a, x, z: nd.map_coordinates(a, [z - Z0, x - BX], order=1, mode="nearest"); tilt = np.hypot(*np.gradient(nd.gaussian_filter(H, 1))); lev = nd.grey_dilation(np.where(np.isnan(level), -99, level), 7); cl = w["cliff"].astype(float); chalk, bloom = tones(x, z, w)
    out, taken, TREE = {}, [np.zeros((1, 2)) - 9999], ("elder_a", "elder_b", "oak_a", "oak_b", "fir_a", "fir_b"); f1 = fbm(x * .008, z * .008, 921, 4); fresh = smooth(SEAM - 40, SEAM + 40, z + 60 * f1) * (z > Z0 + 30)
    for k in now["plants"]:
        a = np.fromfile(f"{NOW}/plant_{k}.bin", "<f4").reshape(-1, 6).astype(float); m = a[:, 2] > Z0 + 4; b = a[m]; dy = at(H, b[:, 0], b[:, 2]) - at(was, b[:, 0], b[:, 2]); b[:, 1] += dy
        ok = ((at(near, b[:, 0], b[:, 2]) > (3.4 if k in TREE else 1.6)) & (at(H, b[:, 0], b[:, 2]) > at(lev, b[:, 0], b[:, 2]) + .35)) | (np.abs(dy) < .05); ok &= (g.random(len(b)) > at(fresh, b[:, 0], b[:, 2])) & (np.abs(dy) < 14); out[k] = [a[~m], b[ok]]
        if k != "fern": taken.append(b[ok][:, [0, 2]])
    names = [k for k in w if k.startswith("way_")]; lines = np.vstack([w[k][:, [0, 2]] for k in names]); half = np.concatenate([np.full(len(w[k]), 1.6 if k.endswith("road") else .6) for k in names]); trail = cKDTree(lines); off = lambda a, b: (lambda q: q[0] - half[q[1]])(trail.query(np.stack([a, b], -1), workers=-1))

    def spread(n, want, gap, clear, away=3.0, field=False):
        a, b = g.uniform(BX + 5, BX + BW - 5, n), g.uniform(Z0 + 20, SOUTH - 5, n); q = g.random(n) < want(a, b) * at(fresh, a, b); a, b = a[q], b[q]; q = (at(H, a, b) > at(lev, a, b) + .5) & (off(a, b) > clear)
        if not field: q &= at(room, a, b) < .2
        a, b = a[q], b[q]; q = cKDTree(np.vstack(taken)).query(np.stack([a, b], -1), workers=-1)[0] > away; a, b = a[q], b[q]; gone = np.zeros(len(a), bool)
        for i, j in cKDTree(np.stack([a, b], -1)).query_pairs(gap, output_type="ndarray"):
            if not gone[i]: gone[j] = True
        a, b = a[~gone], b[~gone]; taken.append(np.stack([a, b], -1)); return a, b
    rows = lambda a, b, sink, size, way=None: np.stack([a, at(H, a, b) - sink, b, g.uniform(0, 6.28, len(a)) if way is None else way, np.broadcast_to(size, len(a)), a * 0], -1)

    def two(names, a, b, sink, s):
        t = g.random(len(a)) < .5
        for name, q in zip(names, (t, ~t)): out[name].append(rows(a[q], b[q], sink, s[q]))
    W, T, Y, N = (lambda a, b: at(wood, a, b)), (lambda a, b: at(tilt, a, b)), (lambda a, b: at(H, a, b)), (lambda a, b, f, s, o=2: fbm(a * f, b * f, s, o)); home = lambda a, b: np.min([np.hypot(a - p[0], b - p[1]) - r for p, r in CLEAR], 0)
    q = np.array(SHADE_); out["oak_a"].append(rows(q[::2, 0], q[::2, 1], .1, q[::2, 2])); out["oak_b"].append(rows(q[1::2, 0], q[1::2, 1], .1, q[1::2, 2])); taken.append(q[:, :2])
    q = np.array(RICKS); out["rick"].append(rows(q[:, 0], q[:, 1], .05, q[:, 2])); taken.append(q[:, :2])
    for n, (a, b, wide, deep, t) in enumerate(PENS):
        for s in range(4):
            ln, far_ = (2 * wide, deep) if s % 2 == 0 else (2 * deep, wide); m = max(round(ln / 3.0), 1)
            for i in range(m):
                if s == n % 4 and i == m // 2: continue
                u, vv = (i + .5) * ln / m - ln / 2, far_ * (1 if s < 2 else -1); u, vv = (u, vv) if s % 2 == 0 else (vv, u); px, pz = np.array([a + u * np.cos(t) + vv * np.sin(t)]), np.array([b - u * np.sin(t) + vv * np.cos(t)])
                if off(px, pz)[0] > 1: out["rail"].append(np.array([[px[0], at(H, px, pz)[0], pz[0], (t + (np.pi / 2 if s % 2 else 0)) % 6.283, ln / m / 3.0, 0]]))
    # 서쪽의 늙은 숲에는 아름드리나무, 나머지는 떡갈나무. 남쪽과 동쪽의 높은 데만 전나무
    old_ = lambda a, b: smooth(760, 560, a + 90 * N(a, b, .01, 812)) * smooth(1800, 1680, b + 90 * N(a, b, .01, 813)); high = lambda a, b: smooth(1780, 1960, a + 60 * N(a, b, .012, 534)) * .8 + .6 * smooth(2620, 2760, b + 60 * N(a, b, .012, 535))
    a, b = spread(110000, lambda a, b: W(a, b) * old_(a, b) * (T(a, b) < .75), 8.0, 3.2); two(("elder_a", "elder_b"), a, b, .15, g.uniform(.75, 1.2, len(a)))
    hedge_ = nd.gaussian_filter(rim.astype(float), 1.0)
    def oaks(a, b):
        ch, bl = at(chalk, a, b), at(bloom, a, b); wood_ = W(a, b) ** 1.3 * (1 - old_(a, b)) * (1 - np.clip(high(a, b), 0, 1)) * (.45 + .45 * (N(a, b, .02, 531) > 0)); bank = at(hedge_, a, b) * .14 * smooth(-.1, .25, N(a, b, .011, 532)); lone = (.004 + .030 * smooth(.05, .5, N(a, b, .012, 452))) * (1 - .85 * ch) * (1 - .8 * bl)
        side = np.maximum(smooth(16, 5, at(brook, a, b)) * .30, smooth(3, 6, at(big, a, b)) * smooth(22, 9, at(big, a, b)) * .24 * smooth(-.15, .2, N(a, b, .02, 533))); return np.maximum.reduce([wood_, bank, lone, side]) * (T(a, b) < .6) * smooth(-2, 6, home(a, b)) * (at(cl, a, b) < -52 + 200 * (at(cl, a, b) > 14)) if False else np.maximum.reduce([wood_, bank, lone, side]) * (T(a, b) < .6) * smooth(-2, 6, home(a, b)) * ~((at(cl, a, b) > -46) & (at(cl, a, b) < 14))
    a, b = spread(230000, oaks, 7.6, 5.0, 4.6); two(("oak_a", "oak_b"), a, b, .12, g.uniform(.55, 1.2, len(a)) * (.75 + .25 * W(a, b)))
    a, b = spread(240000, lambda a, b: W(a, b) * (.03 + .8 * np.clip(high(a, b), 0, 1)) * (T(a, b) < .95), 4.6, 2.8, 3.4); two(("fir_a", "fir_b"), a, b, .3, g.uniform(.5, 1.15, len(a)))
    k_at = lambda a, b: kind[(b - Z0).round().astype(int).clip(0, DEEP), (a - BX).round().astype(int).clip(0, BW)]
    a, b = spread(200000, lambda a, b: (k_at(a, b) == B.STUBBLE) * (at(room, a, b) > 4) * .8, 6.4, 3.0, 4.0, True); t = g.random(len(a)) < .10; out["stook"].append(rows(a[~t], b[~t], .03, g.uniform(.85, 1.15, (~t).sum()))); out["rick"].append(rows(a[t], b[t], .1, g.uniform(.85, 1.2, t.sum())))
    B.BZ = Z0; B.BD = DEEP
    rail, hedge = B.edging(dict(room=room, kind=kind, rim=rim, near=near), H, x, z, g, off, at, taken); out["rail"] += rail; out["hedge"] += hedge
    # 바위: 절벽 밑에는 무너져 내린 하얀 바위가 쌓여 있다
    fallen = lambda a, b: (lambda s: smooth(-30, -12, s) * smooth(2, -3, s) * .55 + smooth(-60, -30, s) * smooth(-12, -30, s) * .10)(at(cl, a, b)) * (at(cl, a, b) > -80)
    rocky = lambda a, b: np.clip(smooth(.5, .9, T(a, b)) * .24 * (1 - at(chalk, a, b)) + .03 * (N(a, b, .05, 454) > .28) * (1 + 1.5 * W(a, b)) * (1 - at(chalk, a, b)) * (1 - at(bloom, a, b)) + .06 * smooth(9, 3, at(brook, a, b)) + fallen(a, b), 0, 1) * smooth(-10, 2, home(a, b))
    a, b = spread(260000, rocky, 2.4, 1.8, 1.6); s = np.minimum(np.exp(g.normal(-.12, .6, len(a))), 3.4); r = rows(a, b, 0, s); r[:, 1] -= (.25 + .75 * np.minimum(T(a, b), 1.2)) * s; out["block"].append(r)
    a, b = spread(100000, lambda a, b: W(a, b) * .28, 3.4, 1.9, 1.7); out["boulder"].append(rows(a, b, .1, g.uniform(.6, 1.7, len(a))))
    edge = lambda a, b: np.maximum(np.maximum(W(a, b) * .5, smooth(.05, .3, W(a, b)) * smooth(.8, .4, W(a, b)) * .9), smooth(3, 5, at(big, a, b)) * smooth(12, 6, at(big, a, b)) * .5 * (N(a, b, .04, 536) > .02)) * ~((at(cl, a, b) > -8) & (at(cl, a, b) < 12)) * smooth(-14, 0, home(a, b))
    for k, n, gap, want in (("log", 34000, 15, lambda a, b: W(a, b) * .4), ("stump", 30000, 14, lambda a, b: W(a, b) * .3), ("sapling", 130000, 2.8, edge), ("fern", 600000, 1.0, lambda a, b: W(a, b) * .26 * (N(a, b, .09, 456) > .05))): a, b = spread(n, want, gap, 1.3 if k == "fern" else 1.6, .8 if k == "fern" else 1.8); out[k].append(rows(a, b, .05, g.uniform(.7, 1.3, len(a))))
    out = {k: np.vstack(v_) for k, v_ in out.items()}; np.savez_compressed(f"{OUT}/white_plants.npz", **out); print({k: (now["plants"][k] // 6, len(a)) for k, a in out.items()})


def ready():
    region.BZ = B.BZ = WD.BZ = Z0; region.BD = B.BD = DEEP; w = dict(np.load(f"{OUT}/white.npz")); v = dict(np.load(f"{OUT}/white_veil.npz")); p = dict(np.load(f"{OUT}/white_plants.npz")); return w, v, p


def paint():
    from PIL import Image; Image.MAX_IMAGE_PIXELS = None
    w, v, p = ready(); T = f"{OUT}/strip"; os.makedirs(T + "/textures", exist_ok=True); d = {**w, **v, **{k: a[(a[:, 2] >= Z0) & (a[:, 2] <= SOUTH)] for k, a in p.items()}}; x, z = grid()
    for k, (a, b), r in (("way_fortroad", WB, 20.5), ("way_moatroad", EB, 20.5)): d[k] = d[k][np.hypot(d[k][:, 0] - a, d[k][:, 2] - b) > r]
    B.load = lambda *more: d; B.GAME = T; region.HOMES[:] = HOMES_; region.GARDENS[:] = []; B.BALD[:] = [((1240, 1945), 17, .8), ((1150, 1945), 9, .7), ((1173, 1938), 8.5, .8), (SPOT["beacon"], 8, .4), (SPOT["lime"], 15, .5), (SPOT["heath"], 5, .31), (SPOT["bees"], 10, .45), (ISLE, 15, .42), (SPOT["landing"], 7, .6), (SPOT["wreck"], 7, .31), (SPOT["moss"], 6, .31)]
    B.paint(); chalk, bloom = tones(x, z, w); t = "/textures/"
    dg = smooth(.5, -.5, dragon(x, z)); chalk = np.maximum(chalk, dg); cov = np.asarray(Image.open(T + t + "cover.png")).copy(); cov[..., 1] = np.maximum(cov[..., 1], (dg * 235)).astype(np.uint8); cov[..., 0] = (cov[..., 0] * (1 - .8 * chalk)).astype(np.uint8); cov = cov
    s = w["cliff"].astype(float); cov[..., 1] = np.maximum(cov[..., 1], 200 * smooth(-26, -8, s + 6 * fbm(x * .06, z * .06, 935, 2)) * smooth(6, 0, s) * (s > -90)).astype(np.uint8)          # 절벽 밑의 하얀 부스러기
    sun = np.asarray(Image.open(T + t + "sunny.png")).copy(); sun[..., 2] = np.clip(128 + 127 * chalk - 127 * bloom * (1 - chalk) * (v["room"] <= 0), 0, 255).astype(np.uint8)
    new = dict(relief=np.asarray(Image.open(T + t + "relief.png")), cover=cov, sunny=sun, crop=np.asarray(Image.open(T + t + "crop.png")), path=np.asarray(Image.open(T + t + "path.png")))
    for k, a in new.items():
        old = np.asarray(Image.open(f"{NOW}/{k}.png")).astype(float); e = 2 if k == "path" else 1
        if k == "sunny": old[..., 2] = 128
        m = np.zeros(((SOUTH - NZ) * e + 1,) + old.shape[1:], np.float32); m[:len(old)] = old; r0 = (Z0 - NZ) * e; q = (np.arange(r0, len(m)) / e + NZ); f = smooth(SEAM - 46, SEAM - 22, q).reshape((-1,) + (1,) * (a.ndim - 1)); f = np.round(f) if k == "crop" else f; m[r0:] = m[r0:] * (1 - f) + a * f; Image.fromarray(np.clip(m + .5, 0, 255).astype(np.uint8)).save(f"{GAME}/textures/{k}.png")
    c, o = np.asarray(Image.open(T + t + "cells.png")), np.asarray(Image.open(f"{NOW}/cells.png")); r0 = (Z0 - NZ) // 4; m = np.zeros(((SOUTH - NZ) // 4, BW // 4), np.uint8); m[:len(o)] = o; m[r0 + 12:] = c[12:]; Image.fromarray(m).save(f"{GAME}/textures/cells.png"); print(m.shape, B.relief_size(f"{GAME}/textures"))
    yards()


def yards():
    """사람이 밟아 다진 마당: 큰길, 부두 앞마당, 요새의 안. 풀이 나지 않는다. 다시 해도 같은 그림이 된다"""
    from PIL import Image; f = HERE + "/../../game/wilds/textures/path.png"; im = np.array(Image.open(f)); one = im if im.ndim == 2 else im[..., 0]; r0 = (Z0 + 1810) * 2; z, x = np.mgrid[r0:im.shape[0], 0:im.shape[1]].astype(np.float32) / 2; x += 64; z -= 1810; rag = 2.6 * fbm(x * .09, z * .09, 971, 3) + 1.0 * fbm(x * .4, z * .4, 972, 2)
    box = lambda x0, x1, z0, z1, soft=3.: smooth(-soft, soft, np.minimum(np.minimum(x - x0, x1 - x), np.minimum(z - z0, z1 - z)) + rag)
    got = np.maximum.reduce([.9 * box(1112, 1226, 1937.5, 1948, 2.), .92 * box(1222, 1268, 1884, 2010, 2.), .8 * box(1150, 1224, 1911, 1914, 1.6), .7 * box(1124, 1222, 1970, 1973, 1.6), .7 * box(1184, 1187, 1948, 1972, 1.4), .9 * box(1244, 1274, 2016, 2054), .8 * box(1430, 1458, 1944, 1962, 5.), .85 * box(1624, 1656, 2434, 2458, 5.), .6 * box(628, 652, 1942, 1958, 5.)])
    sharp = (np.abs(x - 1270.5) < 15.6) & (np.abs(z - 1945) < 58) & (x < 1277.5) | (np.abs(x - 911) < 18) & (np.abs(z - 2447) < 26); got = np.where(sharp, 1, got); one[r0:] = np.maximum(one[r0:], (got * 255).astype(np.uint8))
    if im.ndim == 3: im[..., 0] = one
    Image.fromarray(im).save(f); print("마당", (got > .5).sum() // 4, "m2")


def settle(ways, H):
    """땅을 다시 빚은 뒤에 길의 높이를 땅에 맞춘다. 어긋난 데는 게임이 다리로 알아 나그네가 떠서 걷는다. 다리가 있는 길은 두지 않는다"""
    for k in ("southroad", "ferryroad", "saltroad", "downroad", "bees", "heath", "moss", "lime"):
        a = np.array(ways[k], float).reshape(-1, 3); a[:, 1] = nd.map_coordinates(H, [np.clip(a[:, 2] - NZ, 0, H.shape[0] - 1), np.clip(a[:, 0] - BX, 0, H.shape[1] - 1)], order=1); ways[k] = [round(float(q), 2) for q in a.ravel()]


def plan():
    w, v, p = ready(); now = json.load(open(f"{NOW}/plan.json")); H = np.load(f"{OUT}/all_H.npy").astype(float); (np.round(H * 128) / 128).astype("<f4").tofile(f"{GAME}/height.bin"); shade = np.load(f"{OUT}/shade.npy"); counts, flat = {}, []
    for k in p:
        a = p[k].copy(); m = a[:, 2] >= Z0 + 40; at = shade[(a[m, 2] - Z0).round().astype(int).clip(0, DEEP), (a[m, 0] - BX).round().astype(int).clip(0, BW)]; a[m, 5] = np.clip(at * (1.6 if k.startswith("oak") else 1.0) + (.35 if k.startswith("oak") else .08), .1, 1); counts[k] = len(a) * 6; flat.append(a.astype("<f4").ravel())
    np.concatenate(flat).tofile(f"{GAME}/plants.bin"); r2 = lambda a: [round(float(q), 2) for q in np.ravel(a)]
    now["area"] = [BX, NZ, BW, SOUTH - NZ]; now["plants"] = counts; now["ways"].update({k[4:]: r2(w[k][::4]) for k in w if k.startswith("way_")}); now["ways"]["ferryroad"] = now["ways"]["ferryroad"][30:]; now["ways"]["downroad"] = now["ways"]["downroad"][:-6]; settle(now["ways"], H); wide_ = {"auren": 16.5, "moat": 13.5, "pond": 30.}
    run = now["waters"]["run"]; a = np.array(run[1]).reshape(-1, 3); run[1] = r2(a[a[:, 2] < SEAM + 4]); waters = {k[6:]: w[k] for k in w if k.startswith("water_")}
    now["waters"].update({{"auren": "south_auren"}.get(k, k): [wide_.get(k, 2.6), r2(a[::4])] for k, a in waters.items()}); now["laid"]["pass"][1] = [q for q in now["laid"]["pass"][1] if q[0] != "border"]; now["laid"].update({k: [list(c), q] for k, (c, q) in LAID.items()}); json.dump(now, open(f"{GAME}/plan.json", "w"), separators=(",", ":")); pour(w, waters)


def pour(w, waters):
    import glb; m, H, n = glb.Model(), w["H"].astype(float), {}; x0, z0 = grid(); lv = w["level"].astype(float); done = np.zeros(H.shape, bool); wide = {"auren": AURE, "moat": EAST, "pond": POND}
    for name in ["auren", "moat", "pond"] + [k for k in waters if k.startswith("rill")]:
        line = waters[name]; half = spline(wide[name])[1][1] if name in wide else np.full(len(line), 2.4); lo, hi = line[:, [0, 2]].min(0) - 26, line[:, [0, 2]].max(0) + 26; step = 2 if name in wide else 1
        a = np.maximum(((lo - [BX, Z0]) // 2 * 2).astype(int), 0); b = np.minimum((hi - [BX, Z0]).astype(int), [BW, DEEP]); b_ = (slice(a[1], b[1] + 1), slice(a[0], b[0] + 1)); x, z, h = x0[b_], z0[b_], H[b_]; xy = line[:, [0, 2]]; run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(xy, axis=0).T))]); q, i = cKDTree(xy).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=40, workers=-1); i = np.minimum(i, len(line) - 1).reshape(x.shape); q = q.reshape(x.shape); Y = line[i, 1]; hf = half[np.minimum(i, len(half) - 1)]
        ahead = np.gradient(xy, axis=0); ahead /= np.linalg.norm(ahead, axis=1, keepdims=True) + 1e-9; side = (x - xy[i, 0]) * -ahead[i, 1] + (z - xy[i, 1]) * ahead[i, 0]; on = (q < hf + (4 if name in wide else 1.6)) & (h < Y + .5)
        if name == "auren": on &= (z > SEAM - 6) & (z < UNTIL)
        o, X, Z, Y, h, u2 = (t[::step, ::step] for t in (on, x, z, Y, h, np.stack([run[i], side], -1))); cells = (o[:-1, :-1] | o[1:, :-1] | o[:-1, 1:] | o[1:, 1:]) if step > 1 else (o[:-1, :-1] & o[1:, :-1] & o[:-1, 1:] & o[1:, 1:]); dn = done[b_][::step, ::step]; dn = dn[:-1, :-1] & dn[1:, 1:] & dn[1:, :-1] & dn[:-1, 1:]; cells &= ~dn; full = np.zeros(on.shape, bool); k_ = np.repeat(np.repeat(cells, step, 0), step, 1); full[:k_.shape[0], :k_.shape[1]] = k_[:full.shape[0], :full.shape[1]]; done[b_] |= nd.binary_dilation(full, iterations=1) if step > 1 else full; wd, bg = o.shape[1], 80 // step
        for r in range(0, o.shape[0], bg):
            for c in range(0, wd, bg):
                rr, cc = np.nonzero(cells[r:r + bg, c:c + bg])
                if not len(rr): continue
                idx = (rr + r) * wd + cc + c; t = np.concatenate([np.stack([idx, idx + 1, idx + wd + 1], -1), np.stack([idx, idx + wd + 1, idx + wd], -1)]); k, inv = np.unique(t, return_inverse=True); a_, b2 = k // wd, k % wd; deep = np.clip(Y[a_, b2] - h[a_, b2], 0, 1); calm = deep * 0 + (.4 if name == "pond" else 1.)
                m.add(f"{'lake' if name == 'pond' else 'river'}__{name}_{r}_{c}", np.stack([X[a_, b2], Y[a_, b2], Z[a_, b2]], -1), inv.reshape(-1, 3)[:, ::-1], u2[a_, b2], np.tile([0, 1., 0], (len(k), 1)), np.stack([deep, calm, deep * 0, deep * 0 + 1], -1)); n[name] = n.get(name, 0) + len(t)
    m.save(f"{GAME}/models/water_white.glb"); print("물", n)


if __name__ == "__main__":
    for job in sys.argv[1:]: globals()[job]()
