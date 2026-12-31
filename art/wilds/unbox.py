"""만들어 둔 땅의 네모난 자국을 지운다(0.1.64). 네 번에 나눠 붙인 곧은 줄과, 땅 끝을 따라 벽처럼 선 산을
비스듬히 들어오는 산줄기와 골짜기로 바꾼다. 길, 물, 밭, 마을은 건드리지 않는다. white.py land 다음, white_sow.py 앞.

gv python unbox.py land    whiteA.npz, allA_H.npy, nowA/ → white.npz, all_H.npy, now/의 높이와 심은 것
gv python unbox.py paint   바뀐 자리의 옛 그림을 다시 칠한다 → now/*.png
"""
import json
import re
import sys

from scipy import ndimage as nd
from scipy.spatial import cKDTree

import region
from region import *          # noqa: F403
import relief as R
from wide import far, bell, C
from carve import carve

NZ, SOUTH, OLD, Z0 = -1810, 2870, 1310, 1162
# 산줄기: 땅의 밖에서 안으로 비스듬히 들어온다. (x, z) …, 솟는 세기, 폭
RIDGES = [
    # 동쪽
    ([(2420, -1790), (2130, -1640), (1960, -1590)], 1.25, 120), ([(2440, -1190), (2150, -1300), (2030, -1230), (1900, -1010)], 1.0, 105), ([(2400, -900), (2160, -860), (2060, -780), (2010, -640)], .85, 95),
    ([(2400, -480), (2190, -520), (1990, -470), (1880, -400)], .8, 80), ([(2440, -40), (2150, -110), (2010, -60), (1900, 20)], .62, 85), ([(2420, 330), (2170, 300), (2050, 390)], .42, 95), ([(2400, 640), (2180, 560), (1990, 640), (1850, 610)], .5, 90),
    ([(2430, 1120), (2130, 1010), (2040, 1080), (1960, 1230)], .72, 110), ([(2400, 1470), (2170, 1500), (2040, 1420)], .5, 90), ([(2450, 1700), (2140, 1800), (1980, 1770)], .68, 105), ([(2430, 2220), (2170, 2130), (2060, 2210), (1960, 2330)], .74, 110), ([(2440, 2640), (2150, 2560), (2020, 2640), (1900, 2600)], .6, 110),
    # 서쪽
    ([(-220, -1560), (90, -1480), (190, -1380)], .85, 100), ([(-240, -1010), (60, -1110), (170, -1060)], .8, 95), ([(-200, -700), (70, -780), (190, -690), (230, -560)], .7, 90), ([(-240, 420), (60, 500), (210, 470), (330, 560)], .52, 105),
    ([(-220, 900), (70, 830), (190, 880)], .5, 90), ([(-230, 1080), (60, 1160), (230, 1130), (360, 1200)], .6, 100), ([(-240, 1420), (90, 1390), (190, 1470)], .72, 100), ([(-200, 1900), (70, 1850), (230, 1890)], .56, 95), ([(-240, 2180), (50, 2240), (190, 2200), (260, 2290)], .72, 105), ([(-200, 2640), (80, 2560), (200, 2600)], .45, 95),
    # 북쪽
    ([(150, -2080), (330, -1830), (420, -1660)], 1.1, 105), ([(560, -2100), (600, -1800), (720, -1650)], 1.2, 95), ([(1040, -2100), (1090, -1840), (1130, -1700)], .95, 90), ([(1420, -2080), (1380, -1790), (1460, -1640), (1420, -1540)], 1.3, 105), ([(1760, -2080), (1840, -1810), (1800, -1680)], 1.15, 105),
    # 남쪽
    ([(330, 3140), (380, 2880), (300, 2760)], .45, 95), ([(1040, 3160), (1130, 2880), (1230, 2800)], .4, 90), ([(1560, 3160), (1500, 2900), (1620, 2790), (1700, 2650)], .58, 105), ([(1960, 3160), (1890, 2890), (1960, 2790)], .52, 95),
    # 이어 붙인 줄을 가로지르는 것
    ([(1240, -960), (1400, -800), (1520, -640), (1640, -600)], .50, 90), ([(560, -860), (650, -720), (640, -600)], .42, 80), ([(860, -820), (980, -690), (1010, -590)], .34, 75), ([(1760, -900), (1730, -740), (1800, -600)], .5, 85),
    ([(1330, 40), (1390, 220), (1360, 380)], .30, 85), ([(560, 120), (520, 280), (600, 420)], .26, 85), ([(1720, 330), (1800, 220), (1790, 100)], .26, 80), ([(560, 1060), (620, 1220), (560, 1370)], .40, 90), ([(1180, 1080), (1260, 1220), (1240, 1380)], .36, 85), ([(1620, 1090), (1560, 1240), (1660, 1400)], .44, 95)]
# 지울 줄: (x0, z0, x1, z1, 양쪽으로 다시 빚는 폭)
SEAMS = [(64, -700, 2144, -700, 150), (64, -590, 2144, -590, 60), (64, 237, 2144, 237, 125), (64, 1212, 2144, 1212, 135), (592, -245, 592, -10, 60), (110, -240, 600, -240, 55), (110, -25, 600, -25, 50)]


def spots():
    t = open(HERE + "/../../game/wilds/wild_places.gd").read(); c = dict((a, (float(b), float(d))) for a, b, d in re.findall(r"const (\w+) := Vector2\((-?[\d.]+), (-?[\d.]+)\)", t)); out = []
    for a, r in re.findall(r'\["[^"]+", (Vector2\([^)]*\)|[A-Z]+), ([\d.]+)\]', t):
        p = tuple(map(float, re.findall(r"-?[\d.]+", a)[1:])) if a.startswith("Vector2") else c[a]; out.append((*p, float(r)))
    for f in ("sites", "camps"): out += [(q[1], q[2], q[4] + 4) for q in json.load(open(HERE + f"/../roads/{f}.json"))]
    return out + [(1742, 1800, 150), (640, 1950, 45), (430, 2080, 120), (1640, 2440, 60), (1068, 2606, 80)]


def held(x, z, step):
    """그대로 둘 자리까지의 거리(m)"""
    o, w = np.load(f"{OUT}/whole.npz"), np.load(f"{OUT}/whiteA.npz"); f, v = np.load(f"{OUT}/fields_all.npz"), np.load(f"{OUT}/white_veil.npz"); q = np.zeros(x.shape, bool)
    ij = lambda a, b: (((np.asarray(b) - z[0, 0]) / step).round().astype(int).clip(0, x.shape[0] - 1), ((np.asarray(a) - x[0, 0]) / step).round().astype(int).clip(0, x.shape[1] - 1))
    for d in (o, w, np.load(f"{OUT}/ground.npz")):
        for k in d:
            if k.startswith(("way_", "water_", "river", "outlet")): q[ij(d[k][:, 0], d[k][:, 2])] = 1
    for lv, rm, z_ in ((o["level"], f["room"], NZ), (w["level"], v["room"], Z0)):
        a, b = np.nonzero(~np.isnan(lv) | (rm > 0)); q[ij(b + BX, a + z_)] = 1
    d = nd.distance_transform_edt(~q) * step - 9
    for a, b, r in spots(): d = np.minimum(d, np.hypot(x - a, z - b) - r)
    cl = w["cliff"]; a, b = np.nonzero((cl > -75) & (cl < 110)); q = np.zeros(x.shape, bool); q[ij(b + BX, a + Z0)] = 1; d = np.minimum(d, nd.distance_transform_edt(~q) * step - 4)          # 하얀 절벽
    return np.minimum(d, np.maximum(x - 98, np.maximum(-470 - z, z - 330)))          # 첫 마을과 도시에 닿는 서쪽


def share(x, z):
    """다시 빚을 몫(0~1)과 가장자리의 몫"""
    big, mid = fbm(x * .0034, z * .0034, 981, 3), fbm(x * .011, z * .011, 982, 3)
    e = np.minimum.reduce([x - BX, BX + BW - x, z - NZ, SOUTH - z]); rim = smooth(330, 230, e + 190 * big + 50 * mid); s = np.zeros(x.shape)
    for a, b, c, d, w in SEAMS:
        q = np.hypot(x - np.clip(x, min(a, c), max(a, c)), z - np.clip(z, min(b, d), max(b, d))); s = np.maximum(s, smooth(w + 40, w - 20, q + w * (.9 * big + .4 * mid)))
    return np.maximum(rim, s), rim


def land():
    A = np.load(f"{OUT}/allA_H.npy").astype(float); pad = 320; x, z = np.meshgrid(np.arange(BX - pad, BX + BW + pad + 1, C, float), np.arange(NZ - pad, SOUTH + pad + 1, C, float))
    inside = (x >= BX) & (x <= BX + BW) & (z >= NZ) & (z <= SOUTH); ij = ((z - NZ).clip(0, SOUTH - NZ).astype(int), (x - BX).clip(0, BW).astype(int)); H8 = A[ij]; low = nd.gaussian_filter(A, 45)[ij]
    w, rim = share(x, z); keep = held(x, z, C); w = np.where(inside, w, 1); keep = np.where(inside, keep, 999)
    n = fbm(x * .0036, z * .0036, 983, 4); wx, wz = x + 85 * n, z + 85 * fbm(x * .0036, z * .0036, 984, 4)
    base = np.minimum(low, 70 + 45 * smooth(-900, -1500, z)) / 150 * (1 - .45 * rim); up = base * (.95 + .5 * fbm(x * .006, z * .006, 985, 3))
    for l, much, wide in RIDGES: up = np.maximum(up, much * (.62 + .18 * n) * bell(far(l, wx, wz), wide) + .75 * base)
    up = np.maximum(up * (1 + .45 * fbm(x * .013, z * .013, 986, 4)), .02); fixed = ((w < .03) | (keep < 0)).astype(np.uint8)
    up *= .55 + .45 * smooth(0, 190, nd.distance_transform_edt(fixed == 0) * C + 40 * fbm(x * .012, z * .012, 992, 2))          # 그대로 두는 땅에서 갑자기 솟지 않게 자락을 둔다
    h = np.where(fixed, H8, np.minimum(H8, 6 + 30 * up)); T8, area, rec = carve(h, up, fixed, .0030, 170, 1.0, float(C), .5, .010)
    m = fixed.astype(float) * inside; g_ = sum(nd.gaussian_filter(H8 * m, s_) * k_ for s_, k_ in ((9, 1.), (22, .02), (60, 1e-4))) / (sum(nd.gaussian_filter(m, s_) * k_ for s_, k_ in ((9, 1.), (22, .02), (60, 1e-4))) + 1e-12)          # 그대로 두는 땅의 높이를 밖으로 잇는다
    k = smooth(-10, 230, nd.distance_transform_edt(fixed == 0) * C + 60 * fbm(x * .009, z * .009, 995, 3)); T8 = T8 * k + (1 - k) * (g_ + .5 * np.clip(T8 - nd.gaussian_filter(T8, 6), -12, 14))
    X, Z = np.meshgrid(np.arange(BX, BX + BW + 1, 1.), np.arange(NZ, SOUTH + 1, 1.)); T = nd.map_coordinates(T8, [(Z - z[0, 0]) / C, (X - x[0, 0]) / C], order=3, mode="nearest")
    W, E = share(X, Z)          # 이은 줄에서는 큰 높낮이는 그대로 두고 물이 깎은 결만 새로 낸다
    T = T * E + (1 - E) * (nd.gaussian_filter(A, 48) + np.clip(T - nd.gaussian_filter(T, 48), -14, 18) + 7 * fbm(X * .007, Z * .007, 993, 3))
    mid = fbm(X * .02, Z * .02, 987, 3); high = smooth(35, 120, T); T += high * 15 * (.42 - np.abs(fbm(X * .012 + 30 * 0, Z * .012, 994, 5)) * 1.7); T += 2.4 * mid + 2.6 * fbm(X * .010, Z * .010, 988, 3) + .45 * fbm(X * .07, Z * .07, 989, 3)
    gz, gx = np.gradient(nd.gaussian_filter(T, 5)); tilt = np.hypot(gx, gz); crag = smooth(.42, .66, tilt) * smooth(.05, .30, fbm(X * .017 + 9, Z * .017, 990, 3) + .15); q = (T + 1.6 * mid) / 3.6; f = q - np.floor(q); T += np.clip(crag, 0, 1) * 3.6 * (smooth(.3, .7, f) - f) * .8
    R.rain(T, 500000, 31); T += .8 * (nd.gaussian_filter(T, 1.6) - T) * (1 - smooth(.6, 1.2, tilt)) + .10 * fbm(X * .16, Z * .16, 991, 2)
    K = held(X, Z, 1.); W = W * smooth(0, 58, K + 5 * mid); H = A * (1 - W) + T * W
    # 이어진 데가 갑자기 꺾이지 않게 띠만 살짝 고른다
    band = smooth(.0, .25, W) * smooth(1, .75, W); H = H * (1 - .6 * band) + nd.gaussian_filter(H, 5) * .6 * band
    H = np.where(W > 0, H, A); np.save(f"{OUT}/all_H.npy", H.astype(np.float32)); np.save(f"{OUT}/fresh.npy", W.astype(np.float32)); np.save(f"{OUT}/keep.npy", K.astype(np.float32))
    d = dict(np.load(f"{OUT}/whiteA.npz")); d["H"] = H[Z0 - NZ:].astype(np.float32); np.savez_compressed(f"{OUT}/white.npz", **d)
    was = np.fromfile(f"{OUT}/nowA/height.bin", "<f4").reshape(OLD - NZ + 1, BW + 1).astype(float); new = H[:OLD - NZ + 1].copy(); k = np.arange(NZ, OLD + 1) > Z0 + 6; new[k] = was[k]; new.astype("<f4").tofile(f"{OUT}/now/height.bin")
    steep, g = np.hypot(*np.gradient(nd.gaussian_filter(new, 1.5))), np.random.default_rng(64)
    p = json.load(open(f"{OUT}/nowA/plan.json")); at = lambda a, b: nd.map_coordinates(a, [b[:, 2] - NZ, b[:, 0] - BX], order=1, mode="nearest"); gone = 0
    for n_ in p["plants"]:
        a = np.fromfile(f"{OUT}/nowA/plant_{n_}.bin", "<f4").reshape(-1, 6).astype(float); dy = at(new, a) - at(was, a); a[:, 1] += dy; bad = (np.abs(dy) > .3) & (at(steep, a) > (.85 if n_.startswith(("oak", "elder", "fern")) else 1.15)) & (n_ != "block"); gone += bad.sum(); a = a[~bad]
        p["plants"][n_] = len(a) * 6; a.astype("<f4").tofile(f"{OUT}/now/plant_{n_}.bin")
    json.dump(p, open(f"{OUT}/now/plan.json", "w")); print("바뀐 땅", (W > .3).mean().round(3), "높이", H.min().round(1), H.max().round(1), "뺀 나무", gone, "가장 크게 바뀐 곳", np.abs(H - A).max().round(1))


def paint():
    """옛 땅(z 1310까지)의 그림을 새 높이로 다시 칠해 바뀐 자리에만 덮는다"""
    import os
    import north_sow as NS
    import broad_maps as B
    from PIL import Image; Image.MAX_IMAGE_PIXELS = None
    NS.widen(); T = f"{OUT}/oldstrip"; os.makedirs(T + "/textures", exist_ok=True); B.GAME = T; load_ = B.load; n = OLD - NZ + 1; H = np.fromfile(f"{OUT}/now/height.bin", "<f4").reshape(n, BW + 1)
    def load(*more):
        d = load_("fields"); d["H"] = H
        for k in json.load(open(f"{OUT}/now/plan.json"))["plants"]: a = np.fromfile(f"{OUT}/now/plant_{k}.bin", "<f4").reshape(-1, 6); d[k] = a[(a[:, 2] < OLD - 1) & (a[:, 2] > NZ + 1)]
        return d
    B.load = load; B.paint(); w = nd.gaussian_filter(np.load(f"{OUT}/fresh.npy")[:n], 3); w = smooth(.02, .2, w)[..., None]
    for k in ("relief", "cover", "sunny"):
        a, b = np.asarray(Image.open(f"{OUT}/nowA/{k}.png")).astype(float), np.asarray(Image.open(f"{T}/textures/{k}.png")).astype(float); c = a.copy(); m = min(b.shape[-1], a.shape[-1]); c[:n, :, :m] = a[:n, :, :m] * (1 - w) + b[:n, :, :m] * w
        if k == "sunny": c[..., 2] = a[..., 2]
        if k == "cover": print("풀이 드러난 몫", a[..., 1].mean().round(1), c[..., 1].mean().round(1))
        Image.fromarray(np.clip(c + .5, 0, 255).astype(np.uint8)).save(f"{OUT}/now/{k}.png")


if __name__ == "__main__":
    for job in sys.argv[1:]: globals()[job]()
