"""고목 숲(0.1.67, ../plan/first_land.py의 3번 고장)의 지도 초안. gv python wood_concept.py <나라의 칸 폴더> <그림>
나라의 밑땅(../plan/base.py의 칸)에 이미 있는 높이, 물, 큰길을 그대로 쓰고, 그 위에 샛길과 가 볼 곳을 얹는다."""
import json, os, sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd
from skimage.graph import route_through_array

from concept import *          # noqa: F403

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.environ.get("OUT_DIR", "/root/build") + "/wilds"
LEFT, RIGHT, TOP, END, S = -1420, 190, 120, 2260, 2
LOW, UNIT = -80., .02
TOWN = (-470, 1050)
SPOT = dict(mother=(-150, 1290), lake=(-930, 1440), witch=(-120, 1610), camp=(-70, 470), log=(-545, 1330), web=(-640, 480), glow=(-1150, 1010), stag=(-1190, 610), face=(-830, 870), tower=(-390, 770), rot=(-340, 1810), fire=(-1010, 1800), bear=(-960, 300))
NAMES = ["높은가지 마을", "어미 나무", "잠긴 마을", "마녀의 오두막", "벌목장", "쓰러진 거목", "거미 골짜기", "빛나는 버섯 숲", "하얀 사슴의 빈터", "돌 얼굴", "숲지기의 망대", "검게 썩은 숲", "반딧불 웅덩이", "곰의 굴"]
POOL = [(-930, 1440, 120), (-1040, 1510, 80), (-800, 1390, 75)]; POOLW = 12.6          # 잠긴 마을의 호수. 남쪽으로 넘쳐 개울에 든다
DRAIN = [(-960, 1530, 12.4), (-930, 1620, 11.2), (-950, 1700, 9.8), (-930, 1768, 8.9)]


def land(cells):
    b = json.load(open(cells + "/base.json")); i0, i1 = int((LEFT - b["x"]) // 1024), int((RIGHT - b["x"]) // 1024); j0, j1 = int((TOP - b["z"]) // 1024), int((END - b["z"]) // 1024); H, M, W = [], [], []
    for j in range(j0, j1 + 1):
        r = [open(f"{cells}/{i}_{j}.bin", "rb").read() for i in range(i0, i1 + 1)]; H.append(np.hstack([np.frombuffer(q, np.uint16, 65536).reshape(256, 256) for q in r])); M.append(np.hstack([np.frombuffer(q, np.uint8, 262144, 131072).reshape(256, 256, 4) for q in r])); W.append(np.hstack([np.frombuffer(q, np.uint16, 16384, 131072 + 524288 + 2048).reshape(128, 128) for q in r]))
    x, z = np.meshgrid(np.arange(LEFT, RIGHT + 1, S, float), np.arange(TOP, END + 1, S, float)); at = lambda k: [(z - b["z"] - j0 * 1024) / k, (x - b["x"] - i0 * 1024) / k]
    return x, z, nd.map_coordinates(np.vstack(H) * UNIT + LOW, at(4), order=3), np.stack([nd.map_coordinates(np.vstack(M)[..., c] / 255., at(4), order=1) for c in range(4)], -1), nd.map_coordinates(np.vstack(W).astype(float), at(8), order=0) * UNIT + LOW, b


def main(cells, to):
    x, z, H, M, _, b = land(cells); f1 = fbm(x * .008, z * .008, 1301, 4); f2 = fbm(x * .03, z * .03, 1302, 3)
    at = lambda p: float(H[int((p[1] - TOP) / S), int((p[0] - LEFT) / S)])
    # 산의 뒤편에 반듯하게 남은 자리를 비탈로 푼다
    k = smooth(330, 200, z) * smooth(-620, -470, x) * smooth(60, -40, x); H = H * (1 - k) + nd.gaussian_filter(H, 26) * k
    pd = np.min([np.hypot((x - a) / 1.15, z - c) - r for a, c, r in POOL], 0) + 34 * f1 + 8 * f2; H = np.where(pd < 0, POOLW - 3.2 * smooth(0, -55, pd) - .2, H * smooth(0, 90, pd) + np.minimum(H, POOLW + .5 + pd * .05) * (1 - smooth(0, 90, pd)))
    dd, dy, _ = river(DRAIN, x, z); H = np.where(dd < 4, dy - .5, np.minimum(H, dy + .4 + np.maximum(dd - 4, 0) * .3 + (np.maximum(dd - 14, 0) / 9) ** 2)) if 1 else H
    wd = np.hypot(x + 640, (z - 480) / 1.9) + 30 * f1; H -= 15 * bell(wd, 48); gd = np.hypot((x + 1150) / 1.4, z - 1010) + 30 * f1; H -= 9 * bell(gd, 62)          # 거미 골짜기와 버섯 숲은 움푹하다
    H += .9 * f2; wet = (M[..., 2] > .5) | (pd < 0) | (dd < 4); gz, gx = np.gradient(nd.gaussian_filter(H, 1.2), S); tilt = np.hypot(gx, gz)
    # 숲: 이 고장은 늘 어둡고, 빈터는 이름이 있는 데에만 난다
    deep = bell(np.hypot((x + 430) / 1.5, z - 1230) + 110 * f1, 430); wood = smooth(-.30, .02, f1 + .3 * f2 + .9 * deep + .25 * M[..., 0]) * smooth(1.1, .8, tilt) * smooth(4, 12, pd)
    for p, r in ((TOWN, 26), (SPOT["camp"], 62), (SPOT["stag"], 46), (SPOT["tower"], 20), (SPOT["witch"], 18), (SPOT["face"], 34), (SPOT["mother"], 30), (SPOT["bear"], 14)): wood = wood * smooth(r, r * 1.5, np.hypot(x - p[0], z - p[1]) + 12 * f2)
    rot = bell(np.hypot((x + 340) / 1.25, z - 1810) + 60 * f1, 120); made = smooth(60, 150, x + 130 * f1)
    # 길: 큰길은 나라의 것을 그대로, 샛길은 비탈을 피해 낸다
    w = np.load(OUT + "/ways.npz"); p, c, big = w["p"], 0, []
    for n in w["n"]: l = p[c:c + n]; c += n; l[:, 2].size > 3 and big.append(l)
    st = 4; cost = 1 + (np.hypot(*np.gradient(nd.gaussian_filter(H, 3)[::st, ::st], st * S)) * 8) ** 2 + 60 * nd.maximum_filter(wet[::st, ::st], 3); cost *= np.exp(.9 * f1[::st, ::st] + .5 * f2[::st, ::st])
    P = lambda q: (int(np.clip((q[1] - TOP) / (st * S), 0, cost.shape[0] - 1)), int(np.clip((q[0] - LEFT) / (st * S), 0, cost.shape[1] - 1))); paths = []
    for stops in ([(75, 430), SPOT["camp"]], [TOWN, SPOT["mother"]], [SPOT["mother"], SPOT["witch"]], [TOWN, SPOT["tower"]], [(-505, 905), SPOT["face"], SPOT["stag"]], [SPOT["face"], SPOT["glow"]], [(-500, 1180), SPOT["log"], (-760, 1290), (-830, 1330)], [SPOT["glow"], (-1090, 1330)], [(-650, 1660), SPOT["rot"]], [(-650, 1700), (-800, 1830), SPOT["fire"]], [SPOT["tower"], (-470, 620), SPOT["web"]], [SPOT["web"], SPOT["bear"], SPOT["stag"]], [SPOT["witch"], SPOT["rot"]]):
        l = []
        for a, e in zip(stops, stops[1:]): q = np.array(route_through_array(cost, P(a), P(e), fully_connected=True, geometric=True)[0]); cost[q[:, 0], q[:, 1]] *= .5; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 2.5, axis=0, mode="nearest"); g = nd.map_coordinates(nd.gaussian_filter(H, 2)[::st, ::st], q.T, order=1); g_ = np.abs(np.diff(g)) / np.maximum(np.hypot(*np.diff(q, axis=0).T) * st * S, 1); print("샛길", stops[0], stops[-1], round(len(q) * st * S), "m 비탈", round(float(np.percentile(g_, 97)), 2)); paths.append([(LEFT + v * st * S, TOP + u * st * S) for u, v in q])
    for l in big + paths:
        l = np.array(l)[:, :2]; l = l[(l[:, 0] > LEFT - 9) & (l[:, 0] < RIGHT + 9) & (l[:, 1] > TOP - 9) & (l[:, 1] < END + 9)]; m = np.ones(x.shape, bool); i = np.clip(((l - [LEFT, TOP]) / S).astype(int), 0, [x.shape[1] - 1, x.shape[0] - 1]); m[i[:, 1], i[:, 0]] = False; wood = wood * smooth(3, 9, nd.distance_transform_edt(m) * S)
    # 그리기
    mix = lambda a, c_, k_: a * (1 - np.clip(k_, 0, 1)[..., None]) + np.array(c_, float) * np.clip(k_, 0, 1)[..., None]
    c_ = np.zeros(x.shape + (3,)) + [150, 158, 98]; c_ = mix(c_, [118, 132, 84], deep); c_ = mix(c_, [176, 176, 112], smooth(.1, .5, f1)); c_ = mix(c_, [136, 130, 112], smooth(.55, .9, tilt)); c_ = mix(c_, [84, 74, 74], rot * 1.5); c_ = mix(c_, [96, 150, 168], bell(gd, 55) * .9); c_ = mix(c_, [164, 128, 84], bell(np.hypot(x + 70, z - 470) + 14 * f2, 46)); c_ = mix(c_, [205, 206, 200], bell(wd, 44) * .55)
    li = np.array([-.6, .62, -.6]); li /= np.linalg.norm(li); nn = np.stack([-gx * 1.6, np.ones(gx.shape), -gz * 1.6], -1); nn /= np.linalg.norm(nn, axis=-1)[..., None]; c_ = c_ * (.42 + .92 * np.clip(nn @ li, 0, 1))[..., None]; c_ = np.where(wet[..., None], [84, 134, 152], c_); c_ = np.where((nd.binary_dilation(wet, iterations=2) & ~wet)[..., None], c_ * .66, c_)
    K = 2; im = Image.fromarray(np.clip(c_, 0, 255).astype(np.uint8)).resize((x.shape[1] * K, x.shape[0] * K), Image.BICUBIC); im = Image.fromarray(np.asarray(im)); Q = lambda q: ((q[0] - LEFT) / S * K, (q[1] - TOP) / S * K); d = ImageDraw.Draw(im, "RGBA")
    for l in paths: l = [Q(q) for q in l]; d.line(l, fill=(70, 42, 26, 255), width=8, joint="curve"); d.line(l, fill=(216, 178, 124, 255), width=5, joint="curve")
    for l in big: l = [Q(q) for q in l[:, :2]]; d.line(l, fill=(70, 42, 26, 255), width=15, joint="curve"); d.line(l, fill=(232, 196, 140, 255), width=10, joint="curve")
    # 나무: 깊은 데일수록 관이 크다
    rng = np.random.default_rng(5); t = []
    for _ in range(26000):
        u, v = rng.random() * (RIGHT - LEFT) + LEFT, rng.random() * (END - TOP) + TOP; i = int((v - TOP) / S), int((u - LEFT) / S)
        if wood[i] > .3 + .5 * rng.random(): t.append((u, v, 4.2 + 2.2 * rng.random() + 6.5 * deep[i] * rng.random() ** 1.6, rot[i], deep[i], made[i]))
    t += [(TOWN[0] + 58 * np.cos(a) * r, TOWN[1] + 44 * np.sin(a) * r, 15, 0, 1, 0) for a, r in zip(np.arange(9) * 2.4, np.linspace(.35, 1.2, 9))] + [(*SPOT["mother"], 42, 0, 1, 0)]; t.sort(key=lambda q: q[2])
    for u, v, r, k_, e, o in t:
        a, c2 = Q((u, v)); r = r / S * K; g = rng.uniform(.84, 1.14); col = np.array([86, 116, 66.]) * (1 - e) + np.array([44, 82, 56]) * e; col = (col * (1 - min(k_ * 1.6, 1)) + np.array([58, 50, 52]) * min(k_ * 1.6, 1)) * g
        d.ellipse((a - r + 3, c2 - r + 4, a + r + 3, c2 + r + 4), fill=(18, 26, 20, 90)); d.ellipse((a - r, c2 - r, a + r, c2 + r), fill=(*col.astype(int), 255)); d.ellipse((a - r * .75, c2 - r * .8, a + r * .25, c2 + r * .1), fill=(*np.clip(col * 1.22, 0, 255).astype(int), 190))
    fade = Image.fromarray((np.clip(np.asarray(Image.fromarray((made * 255).astype(np.uint8)).resize(im.size)) * .5, 0, 255)).astype(np.uint8)); im.paste(Image.new("RGB", im.size, (226, 220, 190)), mask=fade); d = ImageDraw.Draw(im, "RGBA")
    font = lambda s: ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", s)
    # 나무 위의 집과 흔들다리, 호수에 잠긴 지붕, 쓰러진 거목, 돌 얼굴
    hut = [(TOWN[0] + 58 * np.cos(a) * r, TOWN[1] + 44 * np.sin(a) * r) for a, r in zip(np.arange(9) * 2.4, np.linspace(.35, 1.2, 9))]
    for a, e in ((0, 1), (0, 2), (1, 3), (2, 4), (3, 6), (1, 4), (4, 7), (5, 2), (5, 8), (3, 8)): d.line([Q(hut[a]), Q(hut[e])], fill=(60, 36, 22, 255), width=7); d.line([Q(hut[a]), Q(hut[e])], fill=(196, 152, 96, 255), width=4)
    house = lambda q, r, f, o=255: (lambda a, e: d.polygon([(a - r, e), (a - r, e - r), (a, e - 1.9 * r), (a + r, e - r), (a + r, e)], fill=(*f, o), outline=(50, 30, 18, 255)))(*Q(q))
    for h in hut: house(h, 11, (184, 108, 62))
    for q in ((-950, 1420), (-905, 1455), (-985, 1465), (-870, 1410), (-1010, 1500), (-930, 1485)): house(q, 9, (96, 118, 124), 210)
    house((-915, 1428), 15, (150, 142, 128))
    for q in ((-95, 455), (-50, 490), (-80, 500)): house(q, 11, (172, 120, 74))
    house(SPOT["witch"], 11, (120, 92, 110)); house(SPOT["tower"], 12, (150, 120, 80))
    a, e = Q((-580, 1305)), Q((-500, 1358)); d.line([a, e], fill=(44, 30, 20, 255), width=17); d.line([a, e], fill=(128, 96, 64, 255), width=11)
    def tag(q, s, size, dy, fill=(250, 240, 212, 236)):
        u, v = Q(q); v += dy; o = d.textbbox((u, v), s, font=font(size), anchor="mm"); u += max(0, 14 - o[0]) - max(0, o[2] - im.width + 14); v += max(0, 14 - o[1]) - max(0, o[3] - im.height + 14); o = d.textbbox((u, v), s, font=font(size), anchor="mm"); d.rounded_rectangle((o[0] - 9, o[1] - 5, o[2] + 9, o[3] + 5), 8, fill=fill, outline=(110, 60, 30, 255), width=2); d.text((u, v), s, font=font(size), anchor="mm", fill=(70, 30, 15))
    for n, (key, q) in enumerate([("town", TOWN), *SPOT.items()]):
        if n: u, v = Q(q); d.ellipse((u - 9, v - 9, u + 9, v + 9), fill=(170, 40, 30, 255), outline=(255, 240, 210, 255), width=3)
        tag(q, f"{n + 1} {NAMES[n]}", 46 if not n else 40, 118 if not n else 112 if key == "mother" else 44, (255, 226, 190, 242) if not n else (250, 240, 212, 236)); print(n + 1, NAMES[n], q, "높이", round(at(q)))
    tag((60, 175), "아벤탈(첫 마을) 쪽", 36, 0); tag((110, 1100), "이미 만든 땅", 36, 0); tag((-560, 2230), "바람 언덕으로", 36, 0); tag((-260, 160), "바람 부는 산", 36, 0)
    u = 200 / S * K; d.rounded_rectangle((20, im.height - 70, 60 + u, im.height - 16), 8, fill=(250, 240, 212, 236)); d.line((40, im.height - 30, 40 + u, im.height - 30), fill=(70, 30, 15), width=5); d.text((40 + u / 2, im.height - 50), "200m", font=font(34), anchor="mm", fill=(70, 30, 15)); im.save(to, quality=89); print(im.size)


if __name__ == "__main__": main(*sys.argv[1:])
