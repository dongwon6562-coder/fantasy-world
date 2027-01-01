"""바람 언덕(0.1.68, ../plan/first_land.py의 4번 고장)의 지도 초안. gv python wind_concept.py <나라의 칸 폴더> <그림>
나라의 밑땅에 있는 산등성이, 개울, 큰길을 그대로 쓴다(wood_concept.py와 같은 방법)."""
import sys

import wood_concept as W
from wood_concept import *          # noqa: F403

LEFT, RIGHT, TOP, END = W.LEFT, W.RIGHT, W.TOP, W.END = -1500, 190, 2200, 4250
TOWN = (-545, 2625)
SPOT = dict(griffin=(-758, 2598), arch=(-452, 2296), stones=(-625, 2810), cliff=(-500, 3076), tomb=(-250, 3350), steam=(-850, 3850), mill=(-235, 2690), feet=(-1120, 3330), fold=(-1340, 2560), kites=(-300, 2975), kitchen=(-590, 3560), still=(-1080, 3030), cave=(-980, 2400))
NAMES = ["양털 마을", "그리핀 둥지", "바람의 문", "노래하는 돌", "날개 벼랑", "거인의 무덤", "김 나는 골짜기", "찢긴 풍차", "거인의 발자국", "여름 목장", "연 날리는 언덕", "거인의 부엌", "바람 없는 숲", "메아리 동굴"]
STEPS = [(-1390, 3235), (-1285, 3330), (-1165, 3285), (-1060, 3385), (-935, 3345)]          # 거인의 발자국: 무덤 쪽으로 걸어간 물웅덩이
SPRINGS = [(-870, 3800, 22), (-815, 3842, 17), (-900, 3862, 15), (-850, 3905, 20)]


def foot(x, z, p, q, side):
    """발자국 하나의 안쪽이 음수인 거리. p에서 q로 걷는다"""
    a = np.arctan2(q[1] - p[1], q[0] - p[0]); u = ((x - p[0]) * np.cos(a) + (z - p[1]) * np.sin(a)) / 1.5; v = (-(x - p[0]) * np.sin(a) + (z - p[1]) * np.cos(a)) * side / 1.5; d = np.minimum(np.hypot((u + 17) / 1.15, v) - 10, np.hypot((u - 10) / 1.5, (v - 1) / 1.05) - 13.5)
    for i in range(5): d = np.minimum(d, np.hypot(u - 34 + abs(i - .6) * 2.6, v - 11 + i * 5.6) - (4.6 if i == 0 else 3.1))
    return d


def main(cells, to):
    x, z, H, M, _, b = land(cells); f1 = fbm(x * .008, z * .008, 1401, 4); f2 = fbm(x * .03, z * .03, 1402, 3); base = H.copy()
    at = lambda p: float(H[int((p[1] - TOP) / S), int((p[0] - LEFT) / S)])
    k = bell(np.hypot((x - TOWN[0]) / 1.2, z - TOWN[1]), 78); step = np.round(nd.gaussian_filter(H, 8) / 9) * 9; H = H * (1 - .75 * k) + (.75 * step + .25 * nd.gaussian_filter(H, 8)) * .75 * k          # 마을은 계단처럼 층진 비탈에 앉는다
    way = STEPS + [SPOT["tomb"]]; fd = np.min([foot(x, z, p, way[i + 1], 1 if i % 2 else -1) for i, p in enumerate(STEPS)], 0); H = H - 3.2 * smooth(3, -5, fd)
    sd = np.min([np.hypot((x - a) / 1.2, z - c) - r + 5 * f2 for a, c, r in SPRINGS], 0); H = H - 1.8 * smooth(2, -5, sd)
    td = np.hypot((x - SPOT["tomb"][0]) / 1.9, z - SPOT["tomb"][1]); H += 17 * np.clip(1 - (td / 46) ** 2, 0, 1) ** .8          # 무덤: 누운 거인을 덮은 긴 봉분
    H += 1.1 * f2; gz, gx = np.gradient(nd.gaussian_filter(H, 1.2), S); tilt = np.hypot(gx, gz); wet = (M[..., 2] > .5) | (fd < 0) | (sd < 0)
    # 바람받이 등성이는 풀뿐이고, 숲은 바람이 닿지 않는 낮은 데에만 난다
    high = smooth(45, 78, nd.gaussian_filter(base, 10)); still = bell(np.hypot((x - SPOT["still"][0]) / 1.35, z - SPOT["still"][1]) + 70 * f1, 150); wood = smooth(.0, .3, f1 + .3 * f2 + .3 * M[..., 0] - .75 * high + 1.5 * still - .05) * smooth(1., .7, tilt) * smooth(2, 9, np.minimum(fd, sd))
    for p, r in ((TOWN, 90), (SPOT["tomb"], 105), (SPOT["fold"], 90), (SPOT["mill"], 40), (SPOT["steam"], 62), (SPOT["kitchen"], 44), (SPOT["feet"], 60), (SPOT["cliff"], 70)): wood = wood * smooth(r, r * 1.5, np.hypot(x - p[0], z - p[1]) + 20 * f2)
    w = np.load(OUT + "/ways.npz"); p, c, big = w["p"], 0, []
    for n in w["n"]: l = p[c:c + n]; c += n; l[:, 2].size > 3 and big.append(l)
    st = 4; cost = 1 + (np.hypot(*np.gradient(nd.gaussian_filter(H, 3)[::st, ::st], st * S)) * 8) ** 2 + 60 * nd.maximum_filter(wet[::st, ::st], 3); cost *= np.exp(.9 * f1[::st, ::st] + .5 * f2[::st, ::st])
    P = lambda q: (int(np.clip((q[1] - TOP) / (st * S), 0, cost.shape[0] - 1)), int(np.clip((q[0] - LEFT) / (st * S), 0, cost.shape[1] - 1))); paths = []; s_ = SPOT
    for stops in ([(-520, 2530), TOWN, s_["stones"], s_["cliff"]], [(-640, 2480), s_["arch"]], [TOWN, s_["griffin"]], [(-645, 2450), s_["cave"], s_["fold"]], [(-52, 2860), s_["kites"], s_["cliff"]], [(-92, 3420), (-170, 3415), s_["kitchen"], s_["steam"]], [s_["fold"], s_["still"], (-1130, 3250), s_["steam"]], [(-240, 2568), (-240, 2655)], [(-58, 3050), (185, 3110)], [s_["cliff"], s_["tomb"]]):
        l = []
        for a, e in zip(stops, stops[1:]): q = np.array(route_through_array(cost, P(a), P(e), fully_connected=True, geometric=True)[0]); cost[q[:, 0], q[:, 1]] *= .5; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 2.5, axis=0, mode="nearest"); g = nd.map_coordinates(nd.gaussian_filter(H, 2)[::st, ::st], q.T, order=1); g_ = np.abs(np.diff(g)) / np.maximum(np.hypot(*np.diff(q, axis=0).T) * st * S, 1); print("샛길", stops[-1], "길이", int(np.hypot(*np.diff(q, axis=0).T).sum() * st * S), "가장 가파른 데", round(float(np.percentile(g_, 97)), 2)); paths.append(np.stack([q[:, 1] * st * S + LEFT, q[:, 0] * st * S + TOP], -1))
    for l in big + paths:
        l = np.array(l)[:, :2]; l = l[(l[:, 0] > LEFT - 9) & (l[:, 0] < RIGHT + 9) & (l[:, 1] > TOP - 9) & (l[:, 1] < END + 9)]; m = np.ones(x.shape, bool); i = np.clip(((l - [LEFT, TOP]) / S).astype(int), 0, [x.shape[1] - 1, x.shape[0] - 1]); m[i[:, 1], i[:, 0]] = False; wood = wood * smooth(5, 13, nd.distance_transform_edt(m) * S)
    # 그리기
    mix = lambda a, c_, k_: a * (1 - np.clip(k_, 0, 1)[..., None]) + np.array(c_, float) * np.clip(k_, 0, 1)[..., None]
    c_ = np.zeros(x.shape + (3,)) + [156, 168, 98]; c_ = mix(c_, [196, 188, 112], high * .8 + .4 * f1); c_ = mix(c_, [120, 138, 92], still); c_ = mix(c_, [214, 206, 168], bell(sd + 12, 26) * (sd > 0)); c_ = mix(c_, [150, 142, 124], smooth(.55, .85, tilt)); blow = np.sin((x * .55 + z * .84 + 46 * f1) * .11); c_ = c_ * (1 + .05 * high * blow)[..., None]
    li = np.array([-.6, .62, -.6]); li /= np.linalg.norm(li); nn = np.stack([-gx * 1.6, np.ones(gx.shape), -gz * 1.6], -1); nn /= np.linalg.norm(nn, axis=-1)[..., None]; c_ = c_ * (.42 + .92 * np.clip(nn @ li, 0, 1))[..., None]; c_ = np.where(wet[..., None], [84, 138, 160], c_); c_ = np.where((sd < 0)[..., None], [116, 196, 196], c_)
    K = 2; im = Image.fromarray(np.clip(c_, 0, 255).astype(np.uint8)).resize((x.shape[1] * K, x.shape[0] * K), Image.BICUBIC); Q = lambda q: ((q[0] - LEFT) / S * K, (q[1] - TOP) / S * K); d = ImageDraw.Draw(im, "RGBA")
    for l in paths: l = [Q(q) for q in l]; d.line(l, fill=(70, 42, 26, 255), width=8, joint="curve"); d.line(l, fill=(216, 178, 124, 255), width=5, joint="curve")
    for l in big: l = [Q(q) for q in l[:, :2]]; d.line(l, fill=(70, 42, 26, 255), width=15, joint="curve"); d.line(l, fill=(232, 196, 140, 255), width=10, joint="curve")
    rng = np.random.default_rng(6); t = []
    for _ in range(24000):
        u, v = rng.random() * (RIGHT - LEFT) + LEFT, rng.random() * (END - TOP) + TOP; i = int((v - TOP) / S), int((u - LEFT) / S)
        if wood[i] > .3 + .5 * rng.random(): t.append((u, v, 4. + 2.4 * rng.random() + 3 * still[i] * rng.random(), still[i]))
    for u, v, r, e in sorted(t, key=lambda q: q[1]):
        a, c2 = Q((u, v)); r = r / S * K; col = (np.array([88, 118, 66.]) * (1 - e) + np.array([62, 98, 70]) * e) * rng.uniform(.84, 1.14)
        d.ellipse((a - r + 3, c2 - r + 4, a + r + 3, c2 + r + 4), fill=(18, 26, 20, 90)); d.ellipse((a - r, c2 - r, a + r, c2 + r), fill=(*col.astype(int), 255)); d.ellipse((a - r * .75, c2 - r * .8, a + r * .25, c2 + r * .1), fill=(*np.clip(col * 1.22, 0, 255).astype(int), 255))
    font = lambda s: ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", s)
    house = lambda q, r, f: (lambda a, e: d.polygon([(a - r, e), (a - r, e - r), (a, e - 1.9 * r), (a + r, e - r), (a + r, e)], fill=(*f, 255), outline=(50, 30, 18, 255)))(*Q(q))
    for i in range(13): house((TOWN[0] - 66 + (i % 5) * 32 + (i // 5) * 11, TOWN[1] - 26 + (i // 5) * 27 + (i * 7 % 5) * 2), 11, (196, 126, 84))
    for q in ((-1325, 2535), (-1365, 2550)): house(q, 11, (172, 120, 74))
    house(SPOT["mill"], 13, (160, 140, 120)); a, e = Q(SPOT["mill"]); [d.line((a - 24 * np.cos(o), e - 20 - 24 * np.sin(o), a + 24 * np.cos(o), e - 20 + 24 * np.sin(o)), fill=(70, 44, 30, 255), width=5) for o in (.5, 2.07)]
    for i in range(11): o = i / 11 * np.pi * 2; a, e = Q((SPOT["stones"][0] + 24 * np.cos(o), SPOT["stones"][1] + 20 * np.sin(o))); d.rectangle((a - 4, e - 13, a + 4, e + 3), fill=(176, 172, 160, 255), outline=(60, 52, 44, 255))
    a, e = Q(SPOT["tomb"]); [d.arc((a + o - 12, e - 40, a + o + 12, e + 26), 180, 360, fill=(238, 228, 204, 255), width=6) for o in range(-60, 61, 24)]
    a, e = Q(SPOT["arch"]); d.arc((a - 26, e - 34, a + 26, e + 34), 180, 360, fill=(120, 108, 94, 255), width=14)
    for i in range(6): a, e = Q((SPOT["kites"][0] - 40 + i * 16, SPOT["kites"][1] - 14 * (i % 3) - 12)); d.polygon([(a, e - 11), (a + 8, e), (a, e + 13), (a - 8, e)], fill=[(190, 56, 44, 255), (236, 190, 84, 255), (70, 110, 150, 255)][i % 3], outline=(50, 30, 18, 255))
    # 활공: 날개 벼랑에서 날아 내리는 길
    for e_ in ((-850, 3760), (-1085, 3240), (-330, 3330)):
        o, q = np.array(Q(SPOT["cliff"])), np.array(Q(e_)); v = q - o; n_ = np.array([-v[1], v[0]]) * .13; g = [o + v * f + n_ * np.sin(np.pi * f) for f in np.linspace(.06, .97, 34)]
        for i in range(0, 33, 2): d.line([tuple(g[i]), tuple(g[i + 1])], fill=(255, 255, 255, 235), width=6)
        h = g[-1] - g[-3]; h /= np.hypot(*h); m = np.array([-h[1], h[0]]); d.polygon([tuple(g[-1] + h * 16), tuple(g[-1] + m * 11), tuple(g[-1] - m * 11)], fill=(255, 255, 255, 245))
    def tag(q, s, size, dy, fill=(250, 240, 212, 236)):
        u, v = Q(q); v += dy; o = d.textbbox((u, v), s, font=font(size), anchor="mm"); u += max(0, 14 - o[0]) - max(0, o[2] - im.width + 14); v += max(0, 14 - o[1]) - max(0, o[3] - im.height + 14); o = d.textbbox((u, v), s, font=font(size), anchor="mm"); d.rounded_rectangle((o[0] - 9, o[1] - 5, o[2] + 9, o[3] + 5), 8, fill=fill, outline=(110, 60, 30, 255), width=2); d.text((u, v), s, font=font(size), anchor="mm", fill=(70, 30, 15))
    for n, (key, q) in enumerate([("town", TOWN), *SPOT.items()]):
        if n: u, v = Q(q); d.ellipse((u - 9, v - 9, u + 9, v + 9), fill=(170, 40, 30, 255), outline=(255, 240, 210, 255), width=3)
        tag(q, f"{n + 1} {NAMES[n]}", 46 if not n else 40, 88 if not n else 78 if key in ("tomb", "steam") else 44, (255, 226, 190, 242) if not n else (250, 240, 212, 236)); print(n + 1, NAMES[n], q, "높이", round(at(q)))
    tag((-690, 2215), "고목 숲", 36, 0); tag((150, 3120), "옛 전쟁의 들", 36, 0); tag((-1480, 2900), "안개 갈대밭(7번 땅)", 36, 0); tag((-200, 4230), "남쪽", 36, 0)
    u = 200 / S * K; d.rounded_rectangle((20, im.height - 70, 60 + u, im.height - 16), 8, fill=(250, 240, 212, 236)); d.line((40, im.height - 30, 40 + u, im.height - 30), fill=(70, 30, 15), width=5); d.text((40 + u / 2, im.height - 50), "200m", font=font(34), anchor="mm", fill=(70, 30, 15)); im.save(to, quality=89); print(im.size)


if __name__ == "__main__": main(*sys.argv[1:])
