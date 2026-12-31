"""옛 전쟁의 들(0.1.65, ../plan/first_land.py의 2번 고장)의 지도 초안. gv python war_concept.py <그림>
이미 만든 북쪽 땅의 높이(all_H.npy)를 그대로 이어받고, 강을 먼저 정한 다음 물이 언덕을 깎게 한다."""
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd
from skimage.graph import route_through_array

from carve import carve
from concept import *          # noqa: F403

LEFT, RIGHT, TOP, SEAM, END = 64, 2144, 2480, 2660, 4222; C, S = 8, 2
HERE = __file__.rsplit("/", 1)[0]
AURE = [(872, 2530, -7.65), (862, 2620, -7.85), (806, 2720, -8.05), (782, 2820, -8.25), (800, 2910, -8.4), (905, 2985, -8.8), (1040, 3050, -9.3), (1165, 3140, -9.9), (1250, 3260, -10.5), (1292, 3400, -11.1), (1262, 3560, -11.7), (1160, 3700, -12.3), (1092, 3830, -12.8), (1088, 3950, -13.2), (1140, 4060, -13.6), (1175, 4200, -14.1)]
SPOT = dict(field=(560, 3420), blue=(262, 3300), black=(890, 3560), bridge=(1270, 3318), keep=(1690, 3370), engines=(1478, 3500), mine=(1586, 3398), poppy=(640, 3790), grave=(1400, 3930), quarry=(1880, 3850), crow=(985, 3215), lost=(1520, 3015), beacon=(330, 3965))
TOWN = (960, 3905)


def full(l):
    """점이 셋뿐인 줄은 사이를 채워 부드럽게 잇는다"""
    while len(l) < 4: l = [l[0], ((l[0][0] + l[1][0]) / 2, (l[0][1] + l[1][1]) / 2)] + list(l[1:])
    return l


def seam(x, z):
    """옛 땅의 남쪽 끝에는 세상의 끝을 가리던 산벽이 곧게 서 있다. 강과 골을 따라 굽은 줄에서 그 벽을 헐고 새 땅으로 잇는다(줄의 남쪽이 양수)"""
    return z - (2690 + 95 * fbm(x * .0038, x * 0 + 3.3, 1120, 3) + 95 * bell(x - 735, 150) - 85 * bell(x - 1880, 260) + 25 * fbm(x * .015, z * .015, 1121, 3))


def line(*l, x, z, r): return bell(far(full(list(l)), x, z), r)


def shape(b):
    x, z = np.meshgrid(np.arange(LEFT - 160, RIGHT + 161, C, float), np.arange(TOP, END + 201, C, float))
    n = fbm(x * .0034, z * .0034, 1101, 4); wx, wz = x + 120 * n, z + 120 * fbm(x * .0034, z * .0034, 1102, 4); r = lambda *l, w: line(*l, x=wx, z=wz, r=w)
    west = r((70, 2850), (40, 3150), (120, 3480), (60, 3750), (150, 4020), (60, 4250), w=125)
    south = r((60, 4210), (330, 4130), (600, 4180), (850, 4120), (1020, 4230), w=95) + r((1290, 4220), (1480, 4110), (1750, 4160), (2000, 4060), (2200, 4180), w=110)
    east = r((2170, 2800), (2110, 3080), (2180, 3400), (2090, 3700), (2170, 4000), w=135)
    fort = r((1590, 3300), (1690, 3370), (1830, 3420), (1980, 3560), w=135) + .5 * r((1700, 3370), (1850, 3230), (2000, 3080), w=110)
    quarry = r((1720, 3700), (1880, 3800), (2040, 3860), w=120); down = .55 * r((1130, 2900), (1330, 2960), (1540, 2880), (1760, 2940), w=120)
    grave = .45 * r((1330, 3800), (1400, 3930), (1450, 4040), w=90); poppy = .32 * r((420, 3860), (640, 3790), (800, 3730), w=130); bea = .8 * bell(np.hypot(wx - 330, wz - 3965), 105)
    basin = 1 - .85 * bell(np.hypot((x - 560) / 1.35, z - 3420), 210)
    up = (.17 + .17 * n + .85 * west + .8 * south + 1.05 * east + 1.0 * fort + .8 * quarry + down + grave + poppy + bea + .7 * np.clip(fbm(x * .0065, z * .0065, 1103, 3), -.1, .5)) * (.40 + .09 * fbm(x * .015, z * .015, 1104, 3)) * basin; up *= 1 - .72 * bell(river(AURE, x, z)[0], 230)
    up = np.maximum(up, .012); H = -4 + 32 * up; fix = np.zeros(x.shape, np.uint8)
    old = nd.map_coordinates(b["H"], [np.clip(z + 1810, 0, b["H"].shape[0] - 1), np.clip(x - 64, 0, 2080)], order=1); keep = seam(x, z) < 0; H[keep] = old[keep]; fix[keep] = 1
    d, y, _ = river(AURE, x, z); m = (d < C * .8) & ~keep; H[m] = y[m]; fix[m] = 1
    # 옛 땅의 바깥으로 새는 데가 없도록 끝줄은 막지 않고, 물은 큰 강으로만 모인다
    H, area, rec = carve(H, up, fix, .0020, 130, 1.0, float(C), .5, .03)
    k = smooth(0, 130, seam(x, z)); return x, z, old * (1 - k) + H * k, area, rec


def main(to):
    w = np.load(f"{OUT}/white.npz"); b = dict(H=np.load(f"{OUT}/all_H.npy")); x, z, H0, area, rec = shape(b); Hn = b["H"].shape[0]
    X, Z = np.meshgrid(np.arange(LEFT, RIGHT + 1, S, float), np.arange(TOP, END + 1, S, float)); H = nd.map_coordinates(nd.gaussian_filter(H0, .7), [(Z - TOP) / C, (X - x[0, 0]) / C], order=3)
    f1 = fbm(X * .008, Z * .008, 1111, 4); f2 = fbm(X * .03, Z * .03, 1112, 3); H += 1.1 * f2; oldH = nd.map_coordinates(b["H"], [np.clip(Z + 1810, 0, Hn - 1), X - 64], order=1); k = smooth(0, 60, seam(X, Z)); H = oldH * (1 - k) + H * k
    ad, ay, _ = river(AURE, X, Z); half = 17 + 4 * f1; bk = 1 + 1.1 * f1 + .9 * fbm(X * .02, Z * .02, 1122, 3); new = seam(X, Z) > 30; H = np.where(new, np.where(ad < half, ay - 1.5, np.minimum(H, ay + .7 + np.maximum(ad - half, 0) * .16 * np.maximum(bk, .15) + (np.maximum(ad - half - 30 - 30 * bk, 0) / 17) ** 2)), H)
    # 싸움이 남긴 자국: 두 진지의 흙둑, 구덩이
    war = bell(np.hypot((X - 575) / 1.5, Z - 3430) + 60 * f1, 270); rng = np.random.default_rng(7); pits = []
    for _ in range(150):
        px, pz = rng.normal(590, 230), rng.normal(3435, 150)
        if np.hypot(px - 560, pz - 3420) > 55 and 230 < px < 1010: pits.append((px, pz, rng.uniform(4, 11)))
    for px, pz, r in pits:
        i0, i1, j0, j1 = int((pz - TOP - 26) / S), int((pz - TOP + 26) / S), int((px - LEFT - 26) / S), int((px - LEFT + 26) / S); q = np.hypot(X[i0:i1, j0:j1] - px, Z[i0:i1, j0:j1] - pz) / r; H[i0:i1, j0:j1] += r * (-.24 * np.exp(-q ** 2 * 1.6) + .10 * np.exp(-((q - 1.25) / .3) ** 2))
    banks = [[(330, 3190), (352, 3270), (338, 3340), (362, 3420), (340, 3500)], [(372, 3230), (392, 3310), (378, 3390), (396, 3460)], [(812, 3400), (798, 3480), (822, 3560), (800, 3640)], [(775, 3440), (762, 3510), (780, 3590)]]
    for l in banks: d = far(full(l), X, Z); H += np.where(d < 22, 1.5 * bell(d - 6, 3.5) - 1.7 * bell(d, 3.2), 0)
    lvl = nd.map_coordinates(np.nan_to_num(w["level"], nan=-999), [np.clip(Z - 1162, 0, w["level"].shape[0] - 1), X - 64], order=0); wet = (~new & (lvl > -900) & (oldH < lvl + .02)) | (new & (ad < half)); gz, gx = np.gradient(nd.gaussian_filter(H, 1.2), S); tilt = np.hypot(gx, gz)
    for p, r_, e_ in ((SPOT["keep"], 62, 45), (TOWN, 60, 60), (SPOT["blue"], 26, 26), (SPOT["quarry"], 34, 22), (SPOT["mine"], 10, 14), (SPOT["bridge"], 0, 1)):          # 터
        q = np.hypot(X - p[0], Z - p[1]) + 14 * f2; t = smooth(r_ + e_, r_, q); g = np.median(H[(q < r_ + 4) & ~wet]) if r_ else 0; H = H * (1 - t) + (g + (H - g) * .12) * t if r_ else H
    gz, gx = np.gradient(nd.gaussian_filter(H, 1.2), S); tilt = np.hypot(gx, gz)
    # 길
    st = 4; hh = H[::st, ::st]; sl = np.hypot(*np.gradient(nd.gaussian_filter(hh, 1.2), st * S)); cost = 1 + (sl * 7) ** 2 + 120 * nd.maximum_filter(wet[::st, ::st], 3); P = lambda p: (int(round((p[1] - TOP) / (st * S))), int(round((p[0] - LEFT) / (st * S)))); u, v = P(SPOT["bridge"]); cost[u - 1:u + 2, v - 6:v + 7] = .5; roads = []; B = SPOT["bridge"]
    lone = [(700, 2620), (690, 3040), (735, 3230), SPOT["black"], TOWN]
    for wd, stops in ((3.4, lone), (3., [(735, 3230), SPOT["crow"], (B[0] - 44, B[1]), (B[0] + 44, B[1]), (1500, 3400), SPOT["keep"]]), (1.8, [(735, 3230), (590, 3340), SPOT["field"], (430, 3400), SPOT["blue"]]), (1.8, [SPOT["blue"], SPOT["beacon"], SPOT["poppy"], TOWN]), (1.8, [(1500, 3400), SPOT["engines"], SPOT["mine"], SPOT["quarry"]]), (1.8, [(B[0] + 44, B[1]), (1400, 3160), SPOT["lost"]]), (1.8, [SPOT["engines"], (1360, 3700), SPOT["grave"]])):
        l = []
        for a, c in zip(stops, stops[1:]): q, _ = route_through_array(cost, P(a), P(c), fully_connected=True, geometric=True); q = np.array(q); cost[q[:, 0], q[:, 1]] *= .5; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 2, axis=0, mode="nearest"); g = nd.map_coordinates(nd.gaussian_filter(hh, 1), q.T, order=1); g_ = np.abs(np.diff(g)) / np.maximum(np.hypot(*np.diff(q, axis=0).T) * st * S, 1); print("길 비탈 가장 큰 곳", round(float(np.percentile(g_, 98)), 2)); roads.append((wd, [(LEFT + v * st * S, TOP + u * st * S) for u, v in q]))
    # 숲
    wood = smooth(-.06, .12, f1 + .3 * f2 + .30 * bell(X - 90, 170) + .28 * smooth(3950, 4120, Z) + .22 * smooth(1750, 2050, X) - .05) * smooth(.9, .5, tilt) * (1 - np.clip(1.5 * war, 0, 1)); poppy = smooth(.32, .62, bell(np.hypot((X - 640) / 1.7, Z - 3790) + 90 * f1, 175) + .25 * f2) * smooth(.5, .3, tilt)
    for p, r in ((TOWN, 120), (SPOT["keep"], 95), (SPOT["quarry"], 70), (SPOT["grave"], 60), (SPOT["engines"], 80), (SPOT["beacon"], 40), (SPOT["blue"], 70)): wood = wood * smooth(r * .7, r * 1.2, np.hypot(X - p[0], Z - p[1]) + 40 * f1)
    wood = wood * (1 - poppy); vl = np.load(f"{OUT}/white_veil.npz")["wood"]; ow = nd.map_coordinates(vl, [np.clip(Z - 1162, 0, vl.shape[0] - 1), X - 64], order=1); near = ow * (1 - k) + wood * k; F = (near > rng.random(X.shape) * .5 + .25) & ~wet
    # 그리기
    L = np.array([-.6, .62, -.6]); L /= np.linalg.norm(L); nn = np.stack([-gx * 1.6, np.ones(gx.shape), -gz * 1.6], -1); nn /= np.linalg.norm(nn, axis=-1)[..., None]; sh = .42 + .92 * np.clip(nn @ L, 0, 1); sh = (sh + np.clip((H - nd.gaussian_filter(H, 14)) * .03, -.16, .12))[..., None]; mix = lambda a, c, k: a * (1 - np.clip(k, 0, 1)[..., None]) + np.array(c, float) * np.clip(k, 0, 1)[..., None]
    c = np.zeros(X.shape + (3,)) + [178, 176, 112]; c = mix(c, [150, 158, 96], smooth(-.1, .3, f1)); c = mix(c, [168, 142, 100], war * 1.1 * smooth(-.5, .2, f2)); c = mix(c, [150, 142, 134], smooth(.6, .95, tilt)); c = mix(c, [196, 74, 58], poppy * (.65 + .5 * f2)); fld = smooth(.1, .2, fbm(X * .012, Z * .012, 1115, 2) + .25) * bell(np.hypot(X - 900, Z - 3960) + 40 * f1, 150) * smooth(.3, .15, tilt); c = mix(c, [214, 188, 110], fld)
    sp = nd.gaussian_filter(np.random.default_rng(1).random(X.shape), .7); sp = (sp - sp.mean()) / sp.std(); c = np.where(F[..., None], np.array([70, 96, 66]) * (1 + .2 * sp[..., None]), c) * sh; c = np.where(wet[..., None], [92, 138, 158], c); c = np.where((nd.binary_dilation(wet) & ~wet)[..., None], c * .6, c); c = np.where((k < .5)[..., None], c * .84 + 24, c)
    W, HH = RIGHT - LEFT, END - TOP; im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize((W, HH), Image.LANCZOS); d = ImageDraw.Draw(im, "RGBA"); Q = lambda p: (p[0] - LEFT, p[1] - TOP); at = lambda p: (int((p[1] - TOP) / S), int((p[0] - LEFT) / S))
    ys, xs = np.nonzero((area > 60000) & (seam(x, z) > 60) & (z < END) & (x > LEFT) & (x < RIGHT))
    for i, j in zip(ys, xs):          # 작은 개울
        q = rec[i, j]; d.line([Q((x[i, j], z[i, j])), Q((x.ravel()[q], z.ravel()[q]))], fill=(96, 142, 160, 255), width=3)
    for k_, a in w.items():
        if k_.startswith("way_"): pts = [Q((p[0], p[-1])) for p in a if p[-1] > TOP and seam(np.array(p[0]), np.array(p[-1])) < 20]; len(pts) > 1 and d.line(pts, fill=(180, 150, 105, 255), width=5)
    for wd, r in roads: d.line([Q(p) for p in r], fill=(84, 44, 26, 255), width=int(wd * 2 + 4), joint="curve"); d.line([Q(p) for p in r], fill=(236, 200, 146, 255), width=int(wd * 2), joint="curve")
    font = lambda s: ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", s)
    for _ in range(260):          # 창
        a, e = Q((rng.normal(570, 95), rng.normal(3425, 62))); t = rng.normal(0, 3); d.line((a, e, a + t, e - 13), fill=(52, 36, 26, 255), width=2)
    def house(a, e): u, v = Q((a, e)); d.polygon([(u - 9, v), (u - 9, v - 8), (u, v - 16), (u + 9, v - 8), (u + 9, v)], fill=(150, 92, 60, 255), outline=(60, 35, 20, 255))
    for (cx, cz), m, s1, s2 in ((TOWN, 15, 44, 30), (SPOT["lost"], 6, 30, 20)):
        for _ in range(m):
            for _ in range(60):
                h = cx + rng.normal(0, s1), cz + rng.normal(0, s2)
                if not wet[at(h)] and tilt[at(h)] < .4: house(*h); break
    u, v = Q(SPOT["keep"]); d.polygon([(u - 46, v + 24), (u - 52, v - 18), (u - 10, v - 40), (u + 40, v - 28), (u + 50, v + 12), (u + 8, v + 34)], outline=(48, 38, 34, 255), width=6); [d.rectangle((u + a - 8, v + e - 8, u + a + 8, v + e + 8), fill=(120, 110, 104, 255), outline=(48, 38, 34, 255), width=2) for a, e in ((-46, 24), (-52, -18), (-10, -40), (40, -28), (50, 12), (8, 34))]
    def tag(p, s, size=46, fresh=True, dy=-46):
        u, v = Q(p); v += dy; bb = d.textbbox((u, v), s, font=font(size), anchor="mm"); u += max(0, 14 - bb[0]) - max(0, bb[2] - W + 14); bb = d.textbbox((u, v), s, font=font(size), anchor="mm"); d.rounded_rectangle((bb[0] - 10, bb[1] - 5, bb[2] + 10, bb[3] + 5), 10, fill=(250, 240, 212, 236 if fresh else 190), outline=(110, 60, 30, 255 if fresh else 120), width=2); d.text((u, v), s, font=font(size), anchor="mm", fill=(70, 30, 15) if fresh else (92, 70, 50))
    names = dict(field="2 창이 꽂힌 들", keep="3 무너진 대성채", bridge="4 병사들의 다리", blue="5 푸른 깃발 진지", black="6 검은 깃발 진지", engines="7 부서진 투석기", mine="8 성 밑의 땅굴", poppy="9 붉은 꽃 언덕", grave="10 이름 없는 무덤", quarry="11 오우거의 채석장", crow="12 까마귀 나무", lost="13 버려진 마을", beacon="14 꺼진 봉화대")
    for p in list(SPOT.values()): u, v = Q(p); d.ellipse((u - 8, v - 8, u + 8, v + 8), fill=(170, 40, 30, 255), outline=(255, 240, 210, 255), width=2)
    for k_, s in names.items(): tag(SPOT[k_], s, dy={"field": 78, "keep": -74, "engines": 40, "mine": 44}.get(k_, -42))
    tag(TOWN, "1 쇠쟁기 마을", dy=66)
    for p, s in (((1090, 2560), "버들 못과 강 속의 요새"), ((1640, 2530), "하얀 언덕")): tag(p, s, 36, False, 0)
    tag((420, 2540), "흐린 위쪽은 이미 만든 땅", 38, False, 0); im.save(to, quality=90); im.resize((W // 2, HH // 2)).save("/tmp/war_s.jpg", quality=88)
    q = H[new]; print("높이", q.min().round(), np.percentile(q, [10, 50, 90]).round(), q.max().round(), "숲", F[new].mean().round(2), "가파름", (tilt[new] > .8).mean().round(2), "이음 턱", float(np.abs(np.diff(H, axis=0)).max().round(1))); [print(k_, H[at(p)].round(1), tilt[at(p)].round(2), "물" if wet[at(p)] else "") for k_, p in list(SPOT.items()) + [("town", TOWN)]]


if __name__ == "__main__":
    main(sys.argv[1])
