"""서쪽 영주의 땅(0.1.74, ../plan/first_land.py의 6번 고장)의 지도 초안. gv python lord_concept.py <나라의 칸 폴더> <그림>
나라의 밑땅에 있는 산줄기, 개울, 큰 강, 큰길을 그대로 쓴다. 성은 산줄기가 개울로 내려오는 끝의 둔덕에 선다."""
import sys

import wood_concept as W
from wood_concept import *          # noqa: F403

LEFT, RIGHT, TOP, END = W.LEFT, W.RIGHT, W.TOP, W.END = -4220, -2540, -480, 1780
SPOT = dict(castle=(-3440, 745), town=(-3262, 690), joust=(-3070, 905), maze=(-3245, 985), hawk=(-3640, 985), lodge=(-3370, 40), rose=(-2815, -40), swan=(-3085, 1385), old=(-3835, 1420), knights=(-3745, 455),
            star=(-4035, 250), pumpkin=(-2850, 775), bees=(-3440, 1600), crow=(-3835, -330), rope=(-3668, 1262))
NAMES = ["영주의 성", "성 아래 마을", "마상 시합장", "미로 정원", "매사냥 탑", "사슴 사냥터", "들장미 골짜기", "백조의 연못", "산꼭대기의 옛 성", "돌 기사들의 뜰", "별똥별 구덩이", "허수아비 호박밭", "벌치기의 언덕", "까마귀 탑", "줄다리 골짜기"]
TAG = dict(castle=(-40, 84), town=(150, 36), joust=(60, 76), maze=(40, 84), hawk=(-130, 0), rope=(150, 6), swan=(0, 72), old=(-30, 84), knights=(0, 92), star=(120, 66), pumpkin=(70, 74), rose=(0, 70), lodge=(0, 54), bees=(0, 62))
WALKS = [["castle", "town", (-3180, 560), (-3120, 440), (-3150, 200), (-3080, -60)], ["town", "joust", "pumpkin", (-2660, 860)], ["town", "maze", (-3150, 1180), "swan", (-3290, 1500), "bees"], ["castle", (-3560, 850), "hawk", (-3610, 1130), (-3650, 1222)], [(-3690, 1302), (-3770, 1350), "old"],
         ["castle", (-3560, 640), "knights", (-3900, 380), "star", (-4060, 90)], [(-3110, 300), "lodge", (-3480, -60), (-3560, -250)], [(-2900, 60), "rose"], [(-3700, -225), "crow"]]


def main(cells, to):
    x, z, H, M, _, b = land(cells); f1 = fbm(x * .008, z * .008, 1701, 4); f2 = fbm(x * .03, z * .03, 1702, 3); s = SPOT
    off = lambda k, sx=1., sz=1.: np.hypot((x - s[k][0]) / sx, (z - s[k][1]) / sz)
    def flat(k, r, soft, h=None):
        nonlocal H
        p = smooth(r + soft, r, off(k) + 10 * f2); H = H * (1 - p) + (h if h is not None else float(np.median(H[off(k) < r]))) * p
    water = M[..., 2] > .5; rd = nd.gaussian_filter(nd.distance_transform_edt(~water) * S - nd.distance_transform_edt(water) * S, 2)
    top = float(H[off("castle") < 20].mean()); flat("castle", 58, 46, top + 7); flat("maze", 62, 40); flat("joust", 70, 40); flat("town", 60, 60); flat("pumpkin", 60, 60); flat("old", 44, 26)
    gap = np.hypot((x - s["rope"][0]) * .86 + (z - s["rope"][1]) * .5, 0); along = np.abs(-(x - s["rope"][0]) * .5 + (z - s["rope"][1]) * .86); H -= 30 * bell(along + 6 * f2, 24) * smooth(210, 70, gap)          # 줄다리 밑의 골짜기
    pit = off("star") + 7 * f2; H += -11 * bell(pit, 38) + 6 * bell(pit - 58, 18)
    pond = off("swan", 1.5) - 52 + 12 * f2; lv = float(H[off("swan") < 50].min()) + .6; H = np.where(pond < 0, lv - 2.6 * smooth(0, -26, pond), H * smooth(0, 50, pond) + np.minimum(H, lv + .4 + np.maximum(pond, 0) * .06) * (1 - smooth(0, 50, pond)))
    rd = np.minimum(rd, pond); H += .7 * f2 * (rd > 4); gz, gx = np.gradient(nd.gaussian_filter(H, 1.2), S); tilt = np.hypot(gx, gz)
    hunt = bell(np.hypot((x + 3420) / 1.5, z + 20) + 80 * f1, 330); rose = bell(off("rose", 1.4) + 50 * f1, 105)
    wood = smooth(-.12, .2, f1 * .8 + .35 * f2 + .55 * (M[..., 0] > .5) - .28 + .35 * hunt) * smooth(1.15, .75, tilt) * smooth(6, 16, rd) * (1 - .9 * rose)
    for k, r in (("castle", 105), ("town", 110), ("joust", 100), ("maze", 84), ("hawk", 32), ("lodge", 42), ("swan", 84), ("old", 60), ("knights", 74), ("star", 74), ("pumpkin", 96), ("bees", 62), ("crow", 20)): wood = wood * smooth(r, r * 1.45, off(k) + 22 * f2 + 14 * f1)
    w = np.load(OUT + "/ways.npz"); p, c, big = w["p"], 0, []
    for n in w["n"]: l = p[c:c + n, :2]; c += n; big.append(l)
    st = 4; cost = 1 + (np.hypot(*np.gradient(nd.gaussian_filter(H, 3)[::st, ::st], st * S)) * 8) ** 2 + 40 * nd.maximum_filter((rd < 2)[::st, ::st], 3); cost *= np.exp(.9 * f1[::st, ::st] + .5 * f2[::st, ::st])
    P = lambda q: (int(np.clip((q[1] - TOP) / (st * S), 0, cost.shape[0] - 1)), int(np.clip((q[0] - LEFT) / (st * S), 0, cost.shape[1] - 1))); paths = []
    for stops in WALKS:
        stops = [s[q] if isinstance(q, str) else q for q in stops]; l = []
        for a, e in zip(stops, stops[1:]): q = np.array(route_through_array(cost, P(a), P(e), fully_connected=True, geometric=True)[0]); cost[q[:, 0], q[:, 1]] *= .5; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 2.5, axis=0, mode="nearest"); paths.append(np.stack([q[:, 1] * st * S + LEFT, q[:, 0] * st * S + TOP], -1)); print("샛길", stops[-1], int(np.hypot(*np.diff(paths[-1], axis=0).T).sum()), "m")
    for l in big + paths:
        l = l[(l[:, 0] > LEFT) & (l[:, 0] < RIGHT) & (l[:, 1] > TOP) & (l[:, 1] < END)]
        if len(l): m = np.ones(x.shape, bool); i = ((l - [LEFT, TOP]) / S).astype(int); m[i[:, 1], i[:, 0]] = False; wood = wood * smooth(5, 13, nd.distance_transform_edt(m) * S)
    mix = lambda a, c_, k_: a * (1 - np.clip(k_, 0, 1)[..., None]) + np.array(c_, float) * np.clip(k_, 0, 1)[..., None]
    c_ = np.zeros(x.shape + (3,)) + [164, 174, 98]; c_ = mix(c_, [196, 186, 112], .5 + .9 * f1); c_ = mix(c_, [150, 158, 92], .5 * hunt); c_ = mix(c_, [214, 104, 120], rose * (.55 + .7 * f2)); c_ = mix(c_, [206, 146, 60], bell(off("pumpkin", 1.2) + 26 * f1, 74) * .8)
    c_ = mix(c_, [148, 142, 132], smooth(.55, 1., tilt)); c_ = mix(c_, [172, 166, 150], smooth(62, 96, H) * .6); c_ = mix(c_, [96, 82, 78], smooth(62, 30, pit) * .9); c_ = mix(c_, [214, 200, 156], bell(rd - 3, 6) * (rd > 0))
    li = np.array([-.6, .62, -.6]); li /= np.linalg.norm(li); nn = np.stack([-gx * 1.5, np.ones(gx.shape), -gz * 1.5], -1); nn /= np.linalg.norm(nn, axis=-1)[..., None]; c_ = c_ * (.42 + .92 * np.clip(nn @ li, 0, 1))[..., None]
    sea = mix(np.zeros(x.shape + (3,)) + [104, 160, 176], [52, 104, 136], smooth(-3, -26, rd)) * (1 + .05 * np.sin(rd * .55 + 9 * f2))[..., None]; c_ = np.where((rd < 0)[..., None], sea, c_)
    K = 2.0; im = Image.fromarray(np.clip(c_, 0, 255).astype(np.uint8)).resize((int(x.shape[1] * K), int(x.shape[0] * K)), Image.BICUBIC); d = ImageDraw.Draw(im, "RGBA"); Q = lambda q: ((q[0] - LEFT) / S * K, (q[1] - TOP) / S * K)
    for l in paths: l = [Q(q) for q in l]; d.line(l, fill=(70, 42, 26, 255), width=9, joint="curve"); d.line(l, fill=(216, 178, 124, 255), width=6, joint="curve")
    for l in big: l = [Q(q) for q in l]; d.line(l, fill=(70, 42, 26, 255), width=16, joint="curve"); d.line(l, fill=(232, 196, 140, 255), width=11, joint="curve")
    rng = np.random.default_rng(6); t = []
    for _ in range(30000):
        u, v = rng.random() * (RIGHT - LEFT) + LEFT, rng.random() * (END - TOP) + TOP; i = int((v - TOP) / S), int((u - LEFT) / S)
        if wood[i] > .3 + .5 * rng.random(): t.append((u, v, 4. + 2.6 * rng.random(), hunt[i]))
    for u, v, r, e in sorted(t, key=lambda q: q[1]):
        a, c2 = Q((u, v)); r = r / S * K; col = (np.array([92, 124, 66.]) * (1 - e) + np.array([66, 98, 62]) * e) * rng.uniform(.84, 1.14)
        d.ellipse((a - r + 3, c2 - r + 4, a + r + 3, c2 + r + 4), fill=(18, 26, 20, 90)); d.ellipse((a - r, c2 - r, a + r, c2 + r), fill=(*col.astype(int), 255)); d.ellipse((a - r * .75, c2 - r * .8, a + r * .25, c2 + r * .2), fill=(*np.minimum(col * 1.25, 255).astype(int), 170))
    ink = (50, 32, 20, 255); font = lambda n: ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", n)
    def house(q, r, f): a, e = Q(q); d.polygon([(a - r, e), (a - r, e - r), (a, e - 1.9 * r), (a + r, e - r), (a + r, e)], fill=(*f, 255), outline=ink)
    def tower(a, e, r, h, roof=(74, 96, 122), body=(190, 180, 162)): d.rectangle((a - r, e - h, a + r, e), fill=(*body, 255), outline=ink, width=3); roof and d.polygon([(a - r - 4, e - h), (a, e - h - 2.4 * r), (a + r + 4, e - h)], fill=(*roof, 255), outline=ink)
    # 성: 두 겹의 벽과 탑, 가운데의 큰 집
    a, e = Q(s["castle"]); ring = lambda r, n, h, o: [(a + r * np.cos(o + i * 2 * np.pi / n), e + .62 * r * np.sin(o + i * 2 * np.pi / n)) for i in range(n)]
    for r, n, tr, th in ((92, 9, 10, 26), (54, 6, 10, 38)):
        o = ring(r, n, 0, .35); d.polygon(o, fill=(186, 176, 140, 255)); [d.line((*o[i], *o[(i + 1) % n]), fill=ink, width=13) or d.line((*o[i], *o[(i + 1) % n]), fill=(190, 180, 162, 255), width=8) for i in range(n)]
        for q in sorted(o, key=lambda q: q[1]): tower(*q, tr, th)
    tower(a - 20, e + 4, 15, 62); tower(a + 22, e + 8, 13, 48); tower(a + 2, e + 14, 20, 40, (96, 74, 92))
    for i in range(24):
        u, v = -3262 + rng.uniform(-74, 74), 690 + rng.uniform(-78, 84); rd[int((v - TOP) / S), int((u - LEFT) / S)] > 12 and house((u, v), 11, [(188, 96, 66), (172, 84, 62), (204, 120, 80)][i % 3])
    a, e = Q(s["joust"]); d.rounded_rectangle((a - 74, e - 34, a + 74, e + 34), 30, fill=(214, 190, 140, 255), outline=ink, width=3); d.line((a - 58, e, a + 58, e), fill=(150, 40, 36, 255), width=5)
    for i in range(6): u, v = a - 66 + i * 26, e - 40; d.polygon([(u - 10, v), (u, v - 22), (u + 10, v)], fill=[(176, 52, 46, 255), (230, 214, 170, 255), (60, 92, 140, 255)][i % 3], outline=ink)
    a, e = Q(s["maze"])
    for r in (50, 38, 26, 14): g_ = rng.uniform(0, 360); d.arc((a - r, e - r, a + r, e + r), g_ + 24, g_ + 360, fill=(46, 84, 44, 255), width=7)
    d.ellipse((a - 5, e - 5, a + 5, e + 5), fill=(230, 220, 190, 255), outline=ink)
    a, e = Q(s["hawk"]); tower(a, e, 12, 54, (120, 70, 50)); [d.line((a + 26 + i * 20, e - 66 - i * 9, a + 36 + i * 20, e - 60 - i * 9, a + 46 + i * 20, e - 68 - i * 9), fill=ink, width=4) for i in range(2)]
    house((s["lodge"][0], s["lodge"][1]), 15, (120, 84, 56)); house((s["lodge"][0] + 26, s["lodge"][1] + 6), 11, (132, 94, 62))
    a, e = Q(s["old"])
    for u, h in ((-44, 40), (-16, 66), (18, 30), (46, 52)): tower(a + u, e + 6, 13, h, None, (128, 122, 114))
    for i in range(20): u, v = Q((s["knights"][0] - 44 + 22 * (i % 5), s["knights"][1] - 46 + 36 * (i // 5))); i not in (3, 11, 16) and (d.rectangle((u - 5, v - 20, u + 5, v), fill=(168, 164, 156, 255), outline=ink), d.ellipse((u - 5, v - 29, u + 5, v - 19), fill=(168, 164, 156, 255), outline=ink))
    a, e = Q(s["star"]); d.polygon([(a - 10, e + 6), (a - 4, e - 14), (a + 8, e - 10), (a + 12, e + 6)], fill=(140, 200, 236, 255), outline=(30, 50, 80, 255)); d.ellipse((a - 26, e - 30, a + 26, e + 22), fill=(150, 210, 255, 60))
    for i in range(34): u, v = Q((s["pumpkin"][0] + rng.uniform(-62, 62), s["pumpkin"][1] + rng.uniform(-44, 44))); d.ellipse((u - 6, v - 5, u + 6, v + 5), fill=(222, 120, 36, 255), outline=(96, 46, 16, 255))
    for q in ((-34, -20), (10, 16), (44, -28)): u, v = Q((s["pumpkin"][0] + q[0], s["pumpkin"][1] + q[1])); d.line((u, v, u, v - 40), fill=ink, width=5); d.line((u - 18, v - 27, u + 18, v - 27), fill=ink, width=5); d.ellipse((u - 7, v - 50, u + 7, v - 36), fill=(226, 196, 120, 255), outline=ink)
    for q in ((-30, 6), (14, -14), (30, 14)): u, v = Q((s["swan"][0] + q[0], s["swan"][1] + q[1])); d.ellipse((u - 9, v - 4, u + 9, v + 6), fill=(250, 250, 246, 255), outline=(90, 90, 90, 255)); d.line((u + 7, v, u + 10, v - 11), fill=(250, 250, 246, 255), width=4)
    for i in range(9): u, v = Q((s["bees"][0] - 34 + 30 * (i % 3) + 6 * (i // 3), s["bees"][1] - 24 + 22 * (i // 3))); d.pieslice((u - 10, v - 20, u + 10, v + 12), 180, 360, fill=(226, 180, 84, 255), outline=ink)
    a, e = Q(s["crow"]); tower(a, e, 12, 66, None, (88, 84, 88)); [d.line((a - 34 + i * 17, e - 84 + 9 * (i % 2), a - 27 + i * 17, e - 79 + 9 * (i % 2), a - 20 + i * 17, e - 85 + 9 * (i % 2)), fill=(20, 18, 22, 255), width=4) for i in range(5)]
    a, e = Q((-3650, 1222)); u, v = Q((-3690, 1302)); d.line((a, e, u, v), fill=ink, width=13); d.line((a, e, u, v), fill=(198, 154, 98, 255), width=7)
    def tag(q, n, size, dy, fill=(250, 240, 212, 236), dx=0):
        u, v = Q(q); v += dy; u += dx; o = d.textbbox((u, v), n, font=font(size), anchor="mm"); u += max(0, 14 - o[0]) - max(0, o[2] - im.width + 14); v += max(0, 14 - o[1]) - max(0, o[3] - im.height + 14); o = d.textbbox((u, v), n, font=font(size), anchor="mm"); d.rounded_rectangle((o[0] - 9, o[1] - 5, o[2] + 9, o[3] + 5), 8, fill=fill, outline=(110, 60, 30, 255), width=2); d.text((u, v), n, font=font(size), anchor="mm", fill=(70, 30, 15))
    for n, k in enumerate(s): dx, dy = TAG.get(k, (0, 46)); tag(s[k], f"{n + 1} {NAMES[n]}", 48 if not n else 40, dy, (255, 226, 190, 242) if not n else (250, 240, 212, 236), dx); print(n + 1, NAMES[n], s[k], "높이", round(float(H[int((s[k][1] - TOP) / S), int((s[k][0] - LEFT) / S)]), 1))
    for q, n in (((-2600, 130), "다리 도시로"), ((-4170, 400), "서쪽 큰 들로"), ((-2600, 1060), "큰 강(5번 땅)"), ((-3350, 1740), "안개 갈대밭(7번 땅)"), ((-3330, -460), "단풍 산(9번 땅)")): tag(q, n, 34, 0)
    u = 200 / S * K; d.rounded_rectangle((20, im.height - 70, 60 + u, im.height - 16), 8, fill=(250, 240, 212, 236)); d.line((40, im.height - 30, 40 + u, im.height - 30), fill=(70, 30, 15), width=5); d.text((40 + u / 2, im.height - 50), "200m", font=font(34), anchor="mm", fill=(70, 30, 15)); im.save(to, quality=90); print(im.size)


if __name__ == "__main__": main(*sys.argv[1:])
