"""안개 갈대밭(0.1.75, ../plan/first_land.py의 7번 고장)의 지도 초안. gv python reed_concept.py <나라의 칸 폴더> <그림>
나라의 밑땅에 있는 강과 곁물길, 언덕을 그대로 쓴다. 강의 둘레를 낮추어 물이 퍼지게 하고, 물높이는 강을 따라 천천히 낮아진다."""
import sys

import wood_concept as W
from wood_concept import *          # noqa: F403

LEFT, RIGHT, TOP, END = W.LEFT, W.RIGHT, W.TOP, W.END = -2980, -1300, 1600, 3420
SPOT = dict(village=(-1895, 2655), lamp=(-2150, 2740), isle=(-2345, 3010), bell=(-2640, 2945), lotus=(-1530, 2035), dam=(-1600, 1890), heron=(-2070, 2330), eel=(-1805, 2235), fly=(-1735, 2950), peat=(-2330, 2500), pump=(-2770, 2520), wreck=(-2890, 2745),
            mud=(-2590, 2720), herb=(-2080, 3130), snake=(-2500, 3215))
NAMES = ["갈대 배 마을", "등불 길", "안개섬", "기운 종탑", "연꽃 호수", "비버의 둑", "백로의 나무들", "장어 잡는 여울", "큰잠자리 못", "이탄 캐는 밭", "물 푸는 풍차 셋", "배들의 무덤", "꺼지는 진흙밭", "물 위의 약초집", "머리 셋의 웅덩이"]
TAG = dict(village=(40, 84), lamp=(-40, -40), isle=(0, 76), bell=(-20, 66), lotus=(-90, 70), dam=(-60, -46), heron=(-60, 64), eel=(120, -34), fly=(40, 62), peat=(0, 66), pump=(0, 62), wreck=(0, 60), mud=(10, -50), herb=(110, 52), snake=(0, 64))
POOLS = [("lotus", 95, 1.5), ("isle", 185, 1.25), ("fly", 75, 1.2), ("snake", 62, 1.3), ("bell", 105, 1.3), ("wreck", 70, 1.2), ("village", 105, 1.15)]          # 넓은 물: 자리, 반지름, 가로로 늘인 정도
WALKS = [["village", (-1760, 2640), (-1560, 2610), (-1330, 2556)], ["village", (-1760, 2640), (-1700, 2420), (-1480, 2240), (-1310, 2060)], [(-2110, 2560), (-2200, 2330), (-2240, 2000), (-2210, 1605)], ["village", (-2040, 2590), (-2110, 2560), "peat", (-2560, 2540), "pump", (-2900, 2250), (-2930, 1760), (-2945, 1690)],
         ["village", "lamp", "isle"], [(-1760, 2640), (-1790, 2860), "fly", (-1900, 3160), "herb"], ["pump", "wreck"], [(-2560, 2540), "mud", "bell"], ["herb", (-2260, 3260), "snake"], [(-2200, 2330), "heron"], [(-2230, 2080), (-1900, 2020), "dam"], [(-1560, 2310), "lotus"]]


def shape(cells):
    """땅, 물, 갈대, 숲. 물높이는 가장 가까운 강의 것을 따른다"""
    x, z, H, M, lv, b = land(cells); f1, f2, f3 = fbm(x * .008, z * .008, 1801, 4), fbm(x * .03, z * .03, 1802, 3), fbm(x * .014, z * .014, 1803, 4); wet0 = M[..., 2] > .5; fen0 = wet0 & ~((x < -2700) & (z < 1760)) & (lv < 14)
    rd, near = nd.distance_transform_edt(~fen0, return_indices=True); rd *= S; L = nd.gaussian_filter(np.where(fen0, lv, 0), 3)[tuple(near)] / np.maximum(nd.gaussian_filter(fen0 * 1., 3)[tuple(near)], .05); L = nd.gaussian_filter(L, 12)
    off = lambda k, sx=1.: np.hypot((x - SPOT[k][0]) / sx, z - SPOT[k][1]); low = smooth(9, 3, H - L); fen = smooth(300, 110, rd + 130 * f1) * low
    pool = np.min([off(k, sx) - r + 34 * f3 + 9 * f2 for k, r, sx in POOLS], 0); fen = np.maximum(fen, smooth(90, 10, pool)); turn = np.abs(fbm(x * .006, z * .006, 1804, 4)) * 150 - 5          # 구불구불한 물길
    bed = L + .55 + 2.0 * f3 + .7 * f2; bed = np.minimum(bed, L - 1.2 + np.maximum(turn, 0) * .22 + 1.2); bed = np.minimum(bed, L - .9 + np.maximum(pool, -12) * .09 + .9 * (pool > 0)); H2 = H * (1 - fen) + np.minimum(bed, H + .6) * fen
    for k, r, h in (("isle", 62, 4.5), ("bell", 24, 1.2), ("village", 34, 1.3), ("herb", 20, 1.2)): p = smooth(r * 1.5, r * .7, off(k) + 12 * f2); H2 = np.maximum(H2, H2 * (1 - p) + (L + h) * p)
    wet = (wet0 | (fen > .35) & (H2 < L)) ; n, m = nd.label(wet); wet = np.isin(n, np.flatnonzero(np.bincount(n.ravel()) > 60)[1:]); return x, z, H2, M, L, wet, fen, wet0, f1, f2, f3, pool


def main(cells, to):
    x, z, H, M, L, wet, fen, wet0, f1, f2, f3, pool = shape(cells); s = SPOT; off = lambda k, sx=1., sz=1.: np.hypot((x - s[k][0]) / sx, (z - s[k][1]) / sz); sd = nd.distance_transform_edt(~wet) * S - nd.distance_transform_edt(wet) * S
    gz, gx = np.gradient(nd.gaussian_filter(H, 1.2), S); tilt = np.hypot(gx, gz); wood = smooth(-.12, .2, f1 * .8 + .35 * f2 + .5 * (M[..., 0] > .5) - .22) * smooth(1.1, .7, tilt) * smooth(6, 18, sd) * (1 - .85 * fen)
    for k, r in (("village", 110), ("peat", 105), ("pump", 120), ("mud", 90), ("lotus", 90)): wood = wood * smooth(r, r * 1.35, off(k) + 14 * f2)
    st = 4; cost = 1 + (np.hypot(*np.gradient(nd.gaussian_filter(H, 3)[::st, ::st], st * S)) * 8) ** 2 + 5 * (wet[::st, ::st]) + 9 * nd.maximum_filter(wet0, 5)[::st, ::st]; cost *= np.exp(.9 * f1[::st, ::st] + .5 * f2[::st, ::st])
    P = lambda q: (int(np.clip((q[1] - TOP) / (st * S), 0, cost.shape[0] - 1)), int(np.clip((q[0] - LEFT) / (st * S), 0, cost.shape[1] - 1))); paths = []
    for stops in WALKS:
        stops = [s[q] if isinstance(q, str) else q for q in stops]; l = []
        for a, e in zip(stops, stops[1:]): q = np.array(route_through_array(cost, P(a), P(e), fully_connected=True, geometric=True)[0]); cost[q[:, 0], q[:, 1]] *= .5; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 2.2, axis=0, mode="nearest"); l = np.stack([q[:, 1] * st * S + LEFT, q[:, 0] * st * S + TOP], -1); paths.append(l); i = np.clip(((l - [LEFT, TOP]) / S).astype(int), 0, [x.shape[1] - 1, x.shape[0] - 1]); print("샛길", stops[-1], int(np.hypot(*np.diff(l, axis=0).T).sum()), "m, 널다리", int(100 * wet[i[:, 1], i[:, 0]].mean()), "%")
        m = np.ones(x.shape, bool); m[i[:, 1], i[:, 0]] = False; wood = wood * smooth(5, 13, nd.distance_transform_edt(m) * S)
    mix = lambda a, c_, k_: a * (1 - np.clip(k_, 0, 1)[..., None]) + np.array(c_, float) * np.clip(k_, 0, 1)[..., None]
    reed = fen * smooth(-.25, .15, f3 + .5 * f2 + .25) * smooth(-26, -5, sd) * smooth(60, 20, sd - 20 * f1)
    c_ = np.zeros(x.shape + (3,)) + [158, 166, 104]; c_ = mix(c_, [190, 182, 116], .4 + .9 * f1); c_ = mix(c_, [132, 146, 92], fen * .8); c_ = mix(c_, [150, 142, 128], smooth(.55, 1., tilt)); c_ = mix(c_, [196, 190, 150], smooth(24, 50, H) * .5)
    c_ = mix(c_, [84, 66, 50], smooth(92, 60, off("peat", 1.3) + 16 * f2) * .8); c_ = mix(c_, [122, 100, 76], smooth(84, 50, off("mud", 1.3) + 22 * f3) * .85)
    li = np.array([-.6, .62, -.6]); li /= np.linalg.norm(li); nn = np.stack([-gx * 1.9, np.ones(gx.shape), -gz * 1.9], -1); nn /= np.linalg.norm(nn, axis=-1)[..., None]; c_ = c_ * (.42 + .92 * np.clip(nn @ li, 0, 1))[..., None]
    sea = mix(np.zeros(x.shape + (3,)) + [118, 160, 158], [58, 104, 122], smooth(-3, -24, sd)); sea = mix(sea, [44, 92, 128], nd.gaussian_filter(wet0 * 1., 2) * .7) * (1 + .05 * np.sin(sd * .55 + 9 * f2))[..., None]; c_ = np.where(wet[..., None], sea, c_)
    K = 2.0; im = Image.fromarray(np.clip(c_, 0, 255).astype(np.uint8)).resize((int(x.shape[1] * K), int(x.shape[0] * K)), Image.BICUBIC); d = ImageDraw.Draw(im, "RGBA"); Q = lambda q: ((q[0] - LEFT) / S * K, (q[1] - TOP) / S * K); rng = np.random.default_rng(6)
    for _ in range(60000):
        u, v = rng.random() * (RIGHT - LEFT) + LEFT, rng.random() * (END - TOP) + TOP; i = int((v - TOP) / S), int((u - LEFT) / S)
        if reed[i] > .25 + .6 * rng.random(): a, e = Q((u, v)); g = rng.uniform(.85, 1.15); h = rng.uniform(7, 13); d.line((a, e, a + rng.uniform(-3, 3), e - h), fill=tuple((np.array([176, 160, 92]) * g).astype(int)) + (255,), width=2); rng.random() < .2 and d.line((a + 1, e - h - 4, a + 1, e - h + 1), fill=(98, 62, 36, 255), width=3)
    for l in paths:
        q = [Q(p) for p in l]; d.line(q, fill=(70, 42, 26, 255), width=10, joint="curve"); d.line(q, fill=(216, 178, 124, 255), width=6, joint="curve"); i = np.clip(((l - [LEFT, TOP]) / S).astype(int), 0, [x.shape[1] - 1, x.shape[0] - 1]); on = wet[i[:, 1], i[:, 0]]
        for a, e, o in zip(q, q[1:], on):
            if o: d.line((*a, *e), fill=(58, 36, 22, 255), width=13); d.line((*a, *e), fill=(178, 128, 76, 255), width=9)
    t = []
    for _ in range(30000):
        u, v = rng.random() * (RIGHT - LEFT) + LEFT, rng.random() * (END - TOP) + TOP; i = int((v - TOP) / S), int((u - LEFT) / S)
        if wood[i] > .3 + .5 * rng.random(): t.append((u, v, 4. + 2.6 * rng.random(), smooth(70, 20, sd[i])))
    for u, v, r, e in sorted(t, key=lambda q: q[1]):
        a, c2 = Q((u, v)); r = r / S * K; col = (np.array([92, 122, 68.]) * (1 - e) + np.array([126, 146, 92]) * e) * rng.uniform(.84, 1.14)
        d.ellipse((a - r + 3, c2 - r + 4, a + r + 3, c2 + r + 4), fill=(18, 26, 20, 90)); d.ellipse((a - r, c2 - r, a + r, c2 + r), fill=(*col.astype(int), 255)); d.ellipse((a - r * .75, c2 - r * .8, a + r * .25, c2 + r * .2), fill=(*np.minimum(col * 1.2, 255).astype(int), 190))
    # 안개
    f_ = smooth(-.1, .5, fbm(x * .005, z * .012, 1805, 4) + .1) * nd.gaussian_filter(fen, 14); fog = Image.fromarray(np.dstack([np.full(x.shape, 236), np.full(x.shape, 240), np.full(x.shape, 236), f_ * 120]).astype(np.uint8), "RGBA").resize(im.size, Image.BICUBIC); im = Image.alpha_composite(im.convert("RGBA"), fog).convert("RGB"); d = ImageDraw.Draw(im, "RGBA")
    ink = (50, 32, 20, 255); font = lambda n: ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", n); at = lambda k, a=0, e=0: Q((s[k][0] + a, s[k][1] + e))
    def house(a, e, r, f): [d.line((a + i * r * .8, e - 4, a + i * r * .8, e + r * .7), fill=ink, width=4) for i in (-1, 0, 1)]; d.polygon([(a - r, e), (a - r, e - r * .8), (a, e - 2. * r), (a + r, e - r * .8), (a + r, e)], fill=(*f, 255), outline=ink)
    def boat(a, e, r, w=(176, 132, 74)): d.polygon([(a - r, e - r * .32), (a - r * .6, e + r * .28), (a + r * .6, e + r * .28), (a + r, e - r * .32), (a + r * .5, e - r * .04), (a - r * .5, e - r * .04)], fill=(*w, 255), outline=ink)
    def lamp(a, e): d.ellipse((a - 15, e - 38, a + 15, e - 8), fill=(255, 210, 110, 90)); d.line((a, e, a, e - 20), fill=ink, width=4); d.ellipse((a - 5, e - 28, a + 5, e - 17), fill=(255, 224, 130, 255), outline=ink)
    for i in range(22): u, v = rng.uniform(-62, 62), rng.uniform(-62, 60); house(*at("village", u, v), 11, [(196, 166, 96), (180, 148, 84), (208, 180, 112)][i % 3])
    for q in ((-96, 20), (-84, 66), (72, -74), (30, 92)): boat(*at("village", *q), 17)
    walk = paths[4]; [lamp(*Q(q)) for q in walk[::9]]
    for i in range(9): a, e = at("isle", 40 * np.cos(i * .7), 24 * np.sin(i * .7)); d.rectangle((a - 5, e - 24 + 5 * (i % 3), a + 5, e), fill=(150, 156, 146, 255), outline=ink)
    a, e = at("bell"); d.polygon([(a - 20, e), (a - 2, e - 78), (a + 24, e - 72), (a + 14, e + 4)], fill=(160, 156, 144, 255), outline=ink); d.polygon([(a - 6, e - 77), (a + 22, e - 112), (a + 30, e - 71)], fill=(88, 98, 104, 255), outline=ink); d.ellipse((a + 4, e - 64, a + 16, e - 50), fill=(214, 170, 74, 255), outline=ink)
    for i in range(18): a, e = at("lotus", rng.uniform(-100, 100), rng.uniform(-52, 56)); d.ellipse((a - 12, e - 6, a + 12, e + 6), fill=(92, 136, 84, 255), outline=(40, 66, 44, 255)); i % 3 or d.ellipse((a - 6, e - 11, a + 6, e - 1), fill=(240, 176, 196, 255), outline=(140, 70, 96, 255))
    for i in range(12): a, e = at("dam", -34 + 6 * i, 12 * np.sin(i * .5)); d.line((a - 9, e + 6, a + 9, e - 8 + 4 * (i % 3)), fill=(112, 78, 48, 255), width=6)
    for i in range(6): a, e = at("heron", -42 + 17 * i, 16 * (i % 2)); d.line((a, e, a, e - 46), fill=(92, 84, 76, 255), width=5); d.line((a, e - 26, a + 13, e - 40), fill=(92, 84, 76, 255), width=3); d.ellipse((a - 8, e - 56, a + 7, e - 46), fill=(250, 250, 248, 255), outline=ink)
    for i in range(7): a, e = at("eel", -30 + 10 * i, 22 - abs(i - 3) * 13); d.line((a, e, a, e - 15), fill=ink, width=4)
    for q in ((-34, -18), (22, 10), (44, -32)): a, e = at("fly", *q); d.line((a - 15, e, a + 17, e), fill=(40, 92, 96, 255), width=6); [d.ellipse((a - 2 + o, e - 20, a + 7 + o, e), fill=(214, 236, 240, 200), outline=ink) or d.ellipse((a - 2 + o, e, a + 7 + o, e + 20), fill=(214, 236, 240, 200), outline=ink) for o in (0, 9)]
    for i in range(15): a, e = at("peat", -62 + 30 * (i % 5), -38 + 32 * (i // 5)); d.polygon([(a - 11, e), (a, e - 18), (a + 11, e)], fill=(92, 62, 42, 255), outline=ink)
    for q in ((-58, 20), (0, -22), (56, 16)):
        a, e = at("pump", *q); d.polygon([(a - 13, e), (a - 8, e - 42), (a + 8, e - 42), (a + 13, e)], fill=(202, 186, 152, 255), outline=ink); d.polygon([(a - 10, e - 42), (a, e - 56), (a + 10, e - 42)], fill=(120, 76, 52, 255), outline=ink)
        for r in (.5, 2.07, 3.64, 5.21): d.line((a, e - 44, a + 34 * np.cos(r), e - 44 + 34 * np.sin(r)), fill=(244, 236, 214, 255), width=7); d.line((a, e - 44, a + 34 * np.cos(r), e - 44 + 34 * np.sin(r)), fill=ink, width=2)
    for q, r in (((-40, -10), 30), ((14, 16), 36), ((48, -28), 24)): a, e = at("wreck", *q); boat(a, e, r, (120, 92, 66)); d.line((a, e - 4, a + 12, e - r * 1.5), fill=ink, width=5)
    for q in ((-40, 6), (6, 22), (40, -10)): a, e = at("mud", *q); d.pieslice((a - 12, e - 26, a + 12, e + 14), 180, 360, fill=(98, 76, 56, 255), outline=ink); d.ellipse((a - 6, e - 16, a - 2, e - 12), fill=(246, 214, 120, 255)); d.ellipse((a + 2, e - 16, a + 6, e - 12), fill=(246, 214, 120, 255))
    house(*at("herb"), 18, (136, 150, 92)); boat(*at("herb", -44, 6), 15)
    a, e = at("snake")
    for o, h in ((-26, 44), (2, 62), (30, 40)): d.line([(a + o * .4, e + 6), (a + o * 1.1, e - h * .5), (a + o * .8, e - h)], fill=ink, width=15, joint="curve"); d.line([(a + o * .4, e + 6), (a + o * 1.1, e - h * .5), (a + o * .8, e - h)], fill=(72, 112, 92, 255), width=10, joint="curve"); d.ellipse((a + o * .8 - 14, e - h - 9, a + o * .8 + 8, e - h + 7), fill=(86, 128, 102, 255), outline=ink); d.ellipse((a + o * .8 - 9, e - h - 4, a + o * .8 - 5, e - h), fill=(250, 200, 70, 255))
    def tag(q, n, size, dy, fill=(250, 240, 212, 236), dx=0):
        u, v = Q(q); v += dy; u += dx; o = d.textbbox((u, v), n, font=font(size), anchor="mm"); u += max(0, 14 - o[0]) - max(0, o[2] - im.width + 14); v += max(0, 14 - o[1]) - max(0, o[3] - im.height + 14); o = d.textbbox((u, v), n, font=font(size), anchor="mm"); d.rounded_rectangle((o[0] - 9, o[1] - 6, o[2] + 9, o[3] + 6), 8, fill=fill, outline=(90, 50, 30, 255), width=2); d.text((u, v), n, font=font(size), fill=(60, 26, 14, 255), anchor="mm")
    for n, k in enumerate(s): dx, dy = TAG.get(k, (0, 46)); tag(s[k], f"{n + 1} {NAMES[n]}", 48 if not n else 40, dy, (255, 226, 190, 242) if not n else (250, 240, 212, 236), dx)
    for q, n in (((-2210, 1625), "큰 강가(5번 땅)"), ((-1400, 1990), "고목 숲(3번 땅)"), ((-1400, 2700), "바람 언덕(4번 땅)"), ((-2800, 1665), "나룻배로 영주의 땅(6번 땅)"), ((-2800, 3390), "붉은 황야(8번 땅)")): tag(q, n, 34, 0)
    u = 200 / S * K; d.rounded_rectangle((20, im.height - 130, 60 + u, im.height - 76), 8, fill=(250, 240, 212, 236)); d.line((40, im.height - 90, 40 + u, im.height - 90), fill=(70, 30, 15), width=5); d.text((40 + u / 2, im.height - 110), "200m", font=font(30), fill=(60, 26, 14), anchor="mm")
    im.save(to, quality=90); print(im.size, "물", round(float((wet & (fen > .3)).sum() / (fen > .3).sum()), 2), "넓이 km2", round(x.size * S * S / 1e6, 2), "잠긴 길의 깊이", round(float((L - H)[wet & ~wet0].max()), 1))


if __name__ == "__main__": main(*sys.argv[1:])
