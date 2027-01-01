"""큰 강과 다리 도시(0.1.69, ../plan/first_land.py의 5번 고장)의 지도 초안. gv python river_concept.py <나라의 칸 폴더> <그림>
나라의 밑땅에 있는 큰 강, 개울, 큰길을 그대로 쓰고, 다리 도시에서만 강을 넓혀 바위섬을 세운다."""
import sys

import wood_concept as W
from wood_concept import *          # noqa: F403

LEFT, RIGHT, TOP, END = W.LEFT, W.RIGHT, W.TOP, W.END = -2560, -1060, -1560, 1260
TOWN, ISLE = (-1585, -215), (-1702, -236)
SPOT = dict(bridge=ISLE, market=(-1668, -95), under=(-1545, -330), mills=(-1390, -345), raft=(-1775, -690), twin=(-1985, -1440), ford=(-1905, -880), thief=(-1846, -520), lamp=(-1850, 180), yellow=(-2290, -130), arches=(-1900, 470), willow=(-2215, 300), wreck=(-2232, 690), pool=(-2440, 985))
NAMES = ["다리 도시", "집이 늘어선 큰 다리", "물 위의 시장", "도시 밑의 물길", "물레방아 일곱", "뗏목꾼의 나루", "두 물길의 섬", "거북 여울", "도적의 숨은 나루", "등불 띄우는 강가", "노란 꽃밭", "무너진 물길다리", "버들 물굽이", "가라앉은 배", "소용돌이 못"]


def main(cells, to):
    x, z, H, M, _, b = land(cells); f1 = fbm(x * .008, z * .008, 1501, 4); f2 = fbm(x * .03, z * .03, 1502, 3)
    water = M[..., 2] > .5; lab, _n = nd.label(water); big_ = lab == np.bincount(lab[water]).argmax()
    # 강이 도시에서 넓어져 바위섬을 안는다. 합치는 데의 모난 둑은 둥글린다
    rd = nd.distance_transform_edt(~water) * S - nd.distance_transform_edt(water) * S; rd = nd.gaussian_filter(rd, 3)
    swell = np.hypot((x - ISLE[0]) / 62, (z - ISLE[1]) / 128); rd = np.minimum(rd, (swell - 1) * 60 + 4 * f2); isle = np.hypot((x - ISLE[0]) / 19, (z - ISLE[1]) / 46) - 1 + .12 * f2
    twirl = np.hypot(x - SPOT["pool"][0], z - SPOT["pool"][1]); rd = np.minimum(rd, twirl - 62 + 5 * f2)
    wet = (rd < 0) & (isle > 0); level = -3.3 - .0022 * (z + 200); H = np.where(rd < 0, level - 3.5 * smooth(0, -16, rd), np.minimum(H, np.maximum(level + 1.2 + rd * .12, H * smooth(0, 60, rd)))); H = np.where(isle < 0, level + 7 * smooth(0, -.3, isle), H)
    H += .8 * f2 * (rd > 4); gz, gx = np.gradient(nd.gaussian_filter(H, 1.2), S); tilt = np.hypot(gx, gz)
    flower = bell(np.hypot((x - SPOT["yellow"][0]) / 1.5, z - SPOT["yellow"][1]) + 70 * f1, 120); willow = bell(rd - 14, 22) * smooth(-.2, .25, f1 + .5 * f2) * (rd > 3)
    wood = np.maximum(smooth(-.02, .25, f1 + .35 * f2 + .4 * M[..., 0] - .1) * smooth(14, 40, rd), .8 * willow) * smooth(1., .7, tilt) * (1 - flower)
    for p, r in ((TOWN, 150), (SPOT["mills"], 90), ((-1830, -230), 62), (SPOT["raft"], 46), (SPOT["lamp"], 34), (SPOT["under"], 40), (SPOT["market"], 50), (SPOT["thief"], 20)): wood = wood * smooth(r, r * 1.5, np.hypot(x - p[0], z - p[1]) + 20 * f2)
    w = np.load(OUT + "/ways.npz"); p, c, big = w["p"], 0, []
    for n in w["n"]: l = p[c:c + n]; c += n; l[:, 2].size > 3 and big.append(l)
    st = 4; cost = 1 + (np.hypot(*np.gradient(nd.gaussian_filter(H, 3)[::st, ::st], st * S)) * 8) ** 2 + 300 * nd.maximum_filter((rd < 3)[::st, ::st], 3); cost *= np.exp(.9 * f1[::st, ::st] + .5 * f2[::st, ::st])
    P = lambda q: (int(np.clip((q[1] - TOP) / (st * S), 0, cost.shape[0] - 1)), int(np.clip((q[0] - LEFT) / (st * S), 0, cost.shape[1] - 1))); paths = []; s_ = SPOT
    for stops in ([(-1620, -232), (-1642, -120), (-1800, 130), (-1870, 215), s_["arches"], (-2160, 560), (-2180, 720), (-2370, 1035)], [(-1790, -215), (-2060, 170), (-2260, 290), (-2300, 560), (-2290, 760)], [(-1800, -250), s_["thief"], (-1990, -900), (-2160, -1160)], [(-1880, -150), s_["yellow"]], [(-1600, -300), (-1545, -325), s_["mills"], (-1180, -420)], [(-1745, -700), s_["raft"]], [s_["arches"], (-1500, 620), (-1180, 600)], [(-1855, -890), (-1880, -885)]):
        l = []
        for a, e in zip(stops, stops[1:]): q = np.array(route_through_array(cost, P(a), P(e), fully_connected=True, geometric=True)[0]); cost[q[:, 0], q[:, 1]] *= .5; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 2.5, axis=0, mode="nearest"); print("샛길", stops[-1], "길이", int(np.hypot(*np.diff(q, axis=0).T).sum() * st * S)); paths.append(np.stack([q[:, 1] * st * S + LEFT, q[:, 0] * st * S + TOP], -1))
    for l in big + paths:
        l = np.array(l)[:, :2]; l = l[(l[:, 0] > LEFT - 9) & (l[:, 0] < RIGHT + 9) & (l[:, 1] > TOP - 9) & (l[:, 1] < END + 9)]
        if len(l) == 0: continue
        m = np.ones(x.shape, bool); i = np.clip(((l - [LEFT, TOP]) / S).astype(int), 0, [x.shape[1] - 1, x.shape[0] - 1]); m[i[:, 1], i[:, 0]] = False; wood = wood * smooth(5, 13, nd.distance_transform_edt(m) * S)
    mix = lambda a, c_, k_: a * (1 - np.clip(k_, 0, 1)[..., None]) + np.array(c_, float) * np.clip(k_, 0, 1)[..., None]
    c_ = np.zeros(x.shape + (3,)) + [160, 172, 100]; c_ = mix(c_, [192, 184, 112], .5 + .9 * f1); c_ = mix(c_, [236, 204, 66], flower * 1.1); c_ = mix(c_, [214, 200, 156], bell(rd - 4, 7) * (rd > 0)); c_ = mix(c_, [168, 156, 138], smooth(.55, .85, tilt) * (rd > 2)); c_ = mix(c_, [196, 184, 160], bell(np.hypot((x - TOWN[0]) / 1.1, z - TOWN[1]), 105) * .8)
    li = np.array([-.6, .62, -.6]); li /= np.linalg.norm(li); nn = np.stack([-gx * 1.6, np.ones(gx.shape), -gz * 1.6], -1); nn /= np.linalg.norm(nn, axis=-1)[..., None]; c_ = c_ * (.42 + .92 * np.clip(nn @ li, 0, 1))[..., None]
    sea = mix(np.zeros(x.shape + (3,)) + [104, 160, 176], [52, 104, 136], smooth(-3, -26, rd)); sea *= (1 + .05 * np.sin(rd * .55 + 9 * f2))[..., None]; a_ = np.arctan2(z - s_["pool"][1], x - s_["pool"][0]); sea = np.where((twirl < 58)[..., None], sea * (1 + .22 * np.sin(a_ * 3 + twirl * .22) * smooth(58, 30, twirl))[..., None] * (.6 + .4 * smooth(0, 50, twirl))[..., None], sea); c_ = np.where(wet[..., None], sea, c_); c_ = np.where((isle < 0)[..., None], np.array([172, 160, 142]) * (.8 + .3 * f2[..., None]), c_)
    K = 1.35 * 1; im = Image.fromarray(np.clip(c_, 0, 255).astype(np.uint8)).resize((int(x.shape[1] * K * 1.5), int(x.shape[0] * K * 1.5)), Image.BICUBIC); K *= 1.5; Q = lambda q: ((q[0] - LEFT) / S * K, (q[1] - TOP) / S * K); d = ImageDraw.Draw(im, "RGBA")
    for l in paths: l = [Q(q) for q in l]; d.line(l, fill=(70, 42, 26, 255), width=8, joint="curve"); d.line(l, fill=(216, 178, 124, 255), width=5, joint="curve")
    for l in big: l = [Q(q) for q in l[:, :2]]; d.line(l, fill=(70, 42, 26, 255), width=15, joint="curve"); d.line(l, fill=(232, 196, 140, 255), width=10, joint="curve")
    rng = np.random.default_rng(6); t = []
    for _ in range(26000):
        u, v = rng.random() * (RIGHT - LEFT) + LEFT, rng.random() * (END - TOP) + TOP; i = int((v - TOP) / S), int((u - LEFT) / S)
        if wood[i] > .3 + .5 * rng.random(): t.append((u, v, 4. + 2.4 * rng.random(), willow[i]))
    for u, v, r, e in sorted(t, key=lambda q: q[1]):
        a, c2 = Q((u, v)); r = r / S * K; col = (np.array([84, 116, 66.]) * (1 - e) + np.array([136, 158, 78]) * e) * rng.uniform(.84, 1.14)
        d.ellipse((a - r + 3, c2 - r + 4, a + r + 3, c2 + r + 4), fill=(18, 26, 20, 90)); d.ellipse((a - r, c2 - r, a + r, c2 + r), fill=(*col.astype(int), 255)); d.ellipse((a - r * .75, c2 - r * .8, a + r * .25, c2 + r * .1), fill=(*np.clip(col * 1.22, 0, 255).astype(int), 255))
    font = lambda s: ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", s)
    house = lambda q, r, f: (lambda a, e: d.polygon([(a - r, e), (a - r, e - r), (a, e - 1.9 * r), (a + r, e - r), (a + r, e)], fill=(*f, 255), outline=(50, 30, 18, 255)))(*Q(q))
    hs = [(x0 + rng.uniform(-5, 5), z0 + rng.uniform(-5, 5)) for z0 in range(-335, -60, 24) for x0 in range(-1630, -1480, 25) if np.hypot((x0 - TOWN[0]) / 1.0, (z0 - TOWN[1]) / 1.35) < 92 and abs(z0 + 236) > 9] + [(-1790 - 26 * (i % 3), -272 + 27 * (i // 3) + 5 * (i % 2)) for i in range(9) if i // 3 != 1]
    for q in hs: rd[int((q[1] - TOP) / S), int((q[0] - LEFT) / S)] > 9 and house(q, 11, [(188, 96, 66), (172, 84, 62), (204, 120, 80)][int(q[0] * 7) % 3])
    a, e = Q((-1778, -236)); a2, _ = Q((-1626, -236)); d.rectangle((a, e - 11, a2, e + 11), fill=(206, 192, 166, 255), outline=(70, 50, 34, 255), width=3)
    for i in range(9): i != 4 and house((-1767 + i * 16.4, -238 + (4 if i % 2 else -1)), 9, [(188, 96, 66), (86, 120, 132), (204, 150, 84)][i % 3])
    a, e = Q(ISLE); d.rectangle((a - 15, e - 50, a + 15, e + 14), fill=(190, 178, 158, 255), outline=(50, 36, 26, 255), width=3); d.polygon([(a - 19, e - 50), (a, e - 86), (a + 19, e - 50)], fill=(78, 104, 124, 255), outline=(40, 28, 20, 255))
    for i in range(8): u, v = Q((-1690 + 13 * (i % 3) + 4 * (i // 3), -128 + 17 * (i // 3))); d.ellipse((u - 12, v - 5, u + 12, v + 5), fill=(120, 80, 48, 255), outline=(50, 30, 18, 255)); d.rectangle((u - 6, v - 10, u + 6, v - 2), fill=[(196, 62, 48, 255), (236, 196, 96, 255), (80, 128, 150, 255)][i % 3])
    for i in range(7): q = (-1468 + i * 24, -268 - i * 20 + 14 * (i % 2)); house(q, 10, (150, 112, 76)); u, v = Q(q); d.ellipse((u + 8, v - 12, u + 26, v + 6), outline=(70, 44, 28, 255), width=4)
    for i in range(9): u, v = Q((-1700 - i * 42, 560 - i * 16 - 40)); (i not in (3, 6)) and (d.rectangle((u - 15, v - 30, u - 8, v + 8), fill=(196, 184, 160, 255), outline=(60, 46, 34, 255)), d.rectangle((u + 8, v - 30, u + 15, v + 8), fill=(196, 184, 160, 255), outline=(60, 46, 34, 255)), d.rectangle((u - 20, v - 38, u + 20, v - 28), fill=(206, 194, 170, 255), outline=(60, 46, 34, 255)))
    for i in range(7): u, v = Q((-1962 + i * 12, -886 + 7 * (i % 2))); d.ellipse((u - 8, v - 6, u + 8, v + 6), fill=(150, 146, 134, 255), outline=(50, 44, 38, 255))
    u, v = Q(s_["wreck"]); d.polygon([(u - 46, v - 8), (u + 38, v - 20), (u + 26, v + 8), (u - 30, v + 12)], fill=(110, 78, 52, 255), outline=(40, 26, 18, 255)); d.line((u - 4, v - 8, u + 20, v - 58), fill=(70, 46, 30, 255), width=6)
    for i in range(14): u, v = Q((-1905 + 11 * (i % 5) + 6 * rng.random(), 128 + 15 * (i // 5) - 8 * (i % 5))); d.ellipse((u - 9, v - 9, u + 9, v + 9), fill=(255, 196, 90, 90)); d.ellipse((u - 4, v - 4, u + 4, v + 4), fill=(255, 236, 170, 255))
    # 배로 가는 길: 강 한가운데를 따라 내려간다
    mid = []
    for v in range(-1100, 960, 14):
        row = np.where((rd[int((v - TOP) / S)] < 0))[0]
        if len(row) == 0: continue
        runs = np.split(row, np.where(np.diff(row) > 1)[0] + 1); r_ = min(runs, key=lambda q: abs(q.mean() - (mid[-1][0] - LEFT) / S) if mid else -len(q)); u = r_.mean() * S + LEFT
        mid.append((u if abs(v - ISLE[1]) > 110 else u + 40 * np.cos((v - ISLE[1]) / 110 * np.pi / 2), v))
    mid = nd.gaussian_filter1d(np.array(mid), 3, axis=0, mode="nearest")
    for i in range(0, len(mid) - 2, 3): d.line([Q(mid[i]), Q(mid[i + 1]), Q(mid[i + 2])], fill=(255, 255, 255, 215), width=6)
    def tag(q, s, size, dy, fill=(250, 240, 212, 236), dx=0):
        u, v = Q(q); v += dy; u += dx; o = d.textbbox((u, v), s, font=font(size), anchor="mm"); u += max(0, 14 - o[0]) - max(0, o[2] - im.width + 14); v += max(0, 14 - o[1]) - max(0, o[3] - im.height + 14); o = d.textbbox((u, v), s, font=font(size), anchor="mm"); d.rounded_rectangle((o[0] - 9, o[1] - 5, o[2] + 9, o[3] + 5), 8, fill=fill, outline=(110, 60, 30, 255), width=2); d.text((u, v), s, font=font(size), anchor="mm", fill=(70, 30, 15))
    move = dict(town=(150, 10), bridge=(-60, -122), market=(50, 50), under=(30, -46), mills=(90, 60), lamp=(150, 30), arches=(150, 50), yellow=(0, 46), wreck=(170, 20), pool=(40, 84), willow=(-60, -46), thief=(-130, 30), ford=(150, 0), raft=(160, 0), twin=(150, 0))
    for n, (key, q) in enumerate([("town", TOWN), *SPOT.items()]):
        if key not in ("town", "bridge", "market"): u, v = Q(q); d.ellipse((u - 9, v - 9, u + 9, v + 9), fill=(170, 40, 30, 255), outline=(255, 240, 210, 255), width=3)
        dx, dy = move.get(key, (0, 44)); tag(q, f"{n + 1} {NAMES[n]}", 48 if not n else 40, dy, (255, 226, 190, 242) if not n else (250, 240, 212, 236), dx); print(n + 1, NAMES[n], q, "높이", round(float(H[int((q[1] - TOP) / S), int((q[0] - LEFT) / S)]), 1))
    tag((-1100, -195), "큰 도시 아벤탈", 36, -30); tag((-1250, 700), "고목 숲(3번 땅)", 36, 0); tag((-2540, -60), "영주의 땅(6번 땅)", 36, 60); tag((-2540, -1120), "단풍 산(9번 땅)", 36, 0); tag((-1200, -900), "회색 산줄기(10번 땅)", 36, 0)
    u = 200 / S * K; d.rounded_rectangle((20, im.height - 70, 60 + u, im.height - 16), 8, fill=(250, 240, 212, 236)); d.line((40, im.height - 30, 40 + u, im.height - 30), fill=(70, 30, 15), width=5); d.text((40 + u / 2, im.height - 50), "200m", font=font(34), anchor="mm", fill=(70, 30, 15)); im.save(to, quality=89); print(im.size)


if __name__ == "__main__": main(*sys.argv[1:])
