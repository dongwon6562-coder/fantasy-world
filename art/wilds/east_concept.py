"""동쪽 관문 너머, 두 관문 사이의 땅의 배치 초안(0.1.64). gv python east_concept.py <그림을 둘 곳>
산등성이와 붉은 강의 높이만 정하고 골짜기는 물이 깎게 한다. 굳은 바위층은 계단처럼 남긴다. 왼쪽은 지금 있는 땅(whole.npz)이다."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE + "/../mountain"]
os.environ.setdefault("OUT_DIR", "/root/build")
from region import *          # noqa: F403
from carve import carve
from concept import far, bell, river
from scipy import ndimage as nd
from skimage.graph import route_through_array
from PIL import Image, ImageDraw, ImageFont

Z0_, Z1_, OX = -1810, 1310, 64                # 북쪽 끝, 남쪽 끝, 지금 땅의 서쪽 끝
SEAM, RIGHT, C = 2094, 3184, 8                # 지금 땅과 맞물리는 데, 새 땅의 동쪽 끝
RED = [(2590, -1960, 128.), (2560, -1800, 108.), (2590, -1660, 91.), (2555, -1530, 78.), (2580, -1330, 65.), (2650, -1190, 57.), (2655, -1060, 52.), (2600, -960, 48.), (2590, -800, 43.), (2640, -690, 40.), (2680, -560, 38.), (2650, -440, 36.), (2604, -312, 34.),
       (2596, -200, 33.), (2640, -90, 31.8), (2740, -30, 30.8), (2768, 70, 29.8), (2700, 160, 28.8), (2590, 200, 27.8), (2540, 300, 26.8), (2560, 430, 25.6), (2610, 560, 24.4), (2600, 690, 23.), (2660, 800, 21.8), (2650, 920, 20.6), (2560, 990, 19.6), (2520, 1100, 18.5), (2560, 1230, 17.), (2540, 1470, 15.)]
EASTARM = [(3080, -900, 92.), (2980, -820, 78.), (2900, -700, 62.), (2800, -640, 48.), (2664, -618, 39.0)]
SALT, SALTW = [(2960, 600, 92), (3020, 690, 70), (2900, 520, 60)], 57.
TOWN, FAIR = (2520, -90), (2860, -300)
KGATE = (3120, -330)
SPOT = dict(bridge=(2604, -312), field=(2330, -640), arch=(2800, 330), camp=(2960, -560), steps=(2350, -1130), horses=(2330, 640), cave=(2500, 1010), foundry=(2930, -1050), skull=(2790, 1010), spring=(2280, 250), pine=(2740, -1430))


def salt(x, z): return np.min([np.hypot(x - a, z - c) - r for a, c, r in SALT], 0) + 26 * fbm(x * .013, z * .013, 906, 3)


def layers(H, x, z, k):
    """굳은 층과 무른 층이 번갈아 쌓인 땅: 층마다 절벽과 턱이 생긴다"""
    y = H + 5 * fbm(x * .006, z * .006, 931, 3); t = 15.; q = np.floor(y / t); f = y / t - q
    return H * (1 - k) + (H + ((q + np.where(f < .62, f * .26, .16 + (f - .62) * 2.21)) - y / t) * t) * k


def redland(x, z):
    n = fbm(x * .004, z * .004, 921, 3); return smooth(-1180, -900, z + 170 * n)


def seam(x, z):
    """지금 땅을 그대로 두는 끝. 곧은 줄로 보이지 않게 굽이치고, 관문 앞에서는 문 밖까지 그대로 둔다"""
    return 2010 + 95 * fbm(x * 0 + 3.3, z * .0045, 941, 4) + 95 * bell(z + 285, 90)


def shape(b):
    x, z = np.meshgrid(np.arange(1880, RIGHT + 161, C, float), np.arange(Z0_ - 160, Z1_ + 161, C, float))
    n = fbm(x * .004, z * .004, 911, 4); wx, wz = x + 80 * n, z + 80 * fbm(x * .004, z * .004, 912, 4); ridge = lambda *l, r: bell(far(list(l), wx, wz), r)
    iron = ridge((3230, 1480), (3190, 1000), (3230, 560), (3170, 60), (3190, -300), (3180, -700), (3120, -1100), (3170, -1500), (3100, -1900), r=170)
    crest = ridge((2090, -1700), (2320, -1790), (2520, -1880), (2780, -1780), (3000, -1800), (3200, -1840), r=190)
    west = ridge((2110, -1650), (2150, -1300), (2120, -900), (2130, -560), (2110, -420), r=110) + ridge((2110, -150), (2150, 200), (2110, 700), (2140, 1300), r=95)
    mesa = np.clip(.5 + 1.3 * fbm(x * .0032, z * .0032, 913, 3), 0, 1) * redland(x, z)
    horn = ridge((2790, -1700), (2840, -1480), (2880, -1280), (2960, -1120), r=100)
    up = (.42 + .2 * n + 1.35 * iron + 1.7 * crest + .45 * west + .85 * mesa + .9 * horn) * (.30 + .10 * fbm(x * .016, z * .016, 914, 3))
    up *= 1 - .86 * bell(np.abs(wz + 318) + 0 * wx, 90) * smooth(2820, 3000, x)                         # 카르둔의 관문이 지키는 틈
    up *= 1 - .72 * bell(salt(x, z).clip(0), 110); up *= 1 - .8 * bell(np.abs(wz + 290), 85) * smooth(2420, 2250, x); up *= 1 - .70 * bell(np.hypot((x - 2330) / 1.4, z - 640), 170); up *= 1 - .6 * bell(np.hypot((x - 2330) / 1.2, z + 640), 130); up *= 1 - .5 * bell(np.hypot(x - TOWN[0], z - TOWN[1]), 90); up *= 1 - .7 * bell(np.hypot(x - FAIR[0], z - FAIR[1]), 110)
    up *= 1 - .72 * smooth(330, 20, x - seam(x, z) + 90 * n) * smooth(-1150, -950, z)                   # 지금 땅에서 천천히 높아진다
    up = np.maximum(up + .06, .02); H = 26 + 34 * up; fixed = np.zeros(x.shape, np.uint8); lines = []
    for l in (RED, EASTARM):
        d, y, q = river(l, x, z); m = d < C * .8; H[m] = y[m]; fixed[m] = 1; lines.append(q)
    m = salt(x, z) < 0; H[m] = SALTW; fixed[m] = 1
    old = nd.map_coordinates(b["H"], [np.clip(z - Z0_, 0, 3120), np.clip(x - OX, 0, 2080)], order=1); e = x <= seam(x, z) - 10; fixed[e] = 1; H[e] = old[e]
    H, area, rec = carve(H, up, fixed, .0026, 170, 1.0, float(C), .5, .03)
    k = smooth(95, -40, x - seam(x, z) + 30 * n); H = H * (1 - k) + old * k
    return x, z, H, area, rec, lines


def main(to):
    b = np.load(f"{OUT}/whole.npz"); x, z, H8, area, rec, lines = shape(b); S = 2; LEFT = 1500
    X, Z = np.meshgrid(np.arange(LEFT, RIGHT + 1, S, float), np.arange(Z0_, Z1_ + 1, S, float)); edge = seam(X, Z); new = X > edge
    pick = lambda A, o=0: nd.map_coordinates(A, [Z - Z0_, np.clip(X - OX, 0, 2080)], order=o)
    N = nd.map_coordinates(H8, [(Z - z[0, 0]) / C, np.clip((X - x[0, 0]) / C, 0, None)], order=3, mode="nearest"); red = redland(X, Z) * smooth(20, 230, X - edge + 170 * fbm(X * .008, Z * .008, 942, 3))
    rd, ry, _ = river(RED, X, Z); ed, ey, _ = river(EASTARM, X, Z)
    N = N + 2.2 * fbm(X * .02, Z * .02, 902, 3) + .6 * fbm(X * .07, Z * .07, 903, 3)
    calm = np.maximum.reduce([bell(np.hypot((X - 2330) / 1.5, Z - 640), 170), bell(np.hypot(X - TOWN[0], Z - TOWN[1]), 60), bell(np.hypot(X - FAIR[0], Z - FAIR[1]), 90), bell(np.hypot((X - 2330) / 1.2, Z + 640), 120)])
    N = layers(N, X, Z, .92 * red * (1 - calm)); N = np.maximum(N, np.minimum(ry, 200)); N = np.where(rd < 13, np.minimum(N, ry - .6 + np.maximum(rd - 7, 0) * .3), N)
    sl_ = salt(X, Z); N = np.where(sl_ < 0, SALTW, np.where(sl_ < 40, np.maximum(N, SALTW) * smooth(0, 40, sl_) + SALTW * (1 - smooth(0, 40, sl_)), N))
    H = np.where(new, N, pick(b["H"], 1)); m = bell(X - edge, 26); H = H * (1 - m) + nd.gaussian_filter(H, 6) * m
    lvl = pick(np.nan_to_num(b["level"], nan=-999)); wet = (lvl > -900) & (pick(b["H"], 1) < lvl + .02) & ~new; wet |= new & ((rd < 9 + 3 * smooth(-1200, 200, Z)) | (ed < 4)); white = new & (sl_ < 0)
    gz, gx = np.gradient(nd.gaussian_filter(H, 1.2), S); tilt = np.hypot(gx, gz)
    # 길
    st = 4; hh = H[::st, ::st]; sl = np.hypot(*np.gradient(nd.gaussian_filter(hh, 1.2), st * S)); wt = nd.maximum_filter(wet[::st, ::st], 3)
    cost = 1 + (sl * 7) ** 2 + 80 * wt; P = lambda p: (int(round((p[1] - Z0_) / (st * S))), int(round((p[0] - LEFT) / (st * S)))); roads = []
    for q in (SPOT["bridge"], (2660, 830), (2580, -1330)):
        u, v = P(q); cost[u - 1:u + 2, v - 6:v + 7] = .6
    B = SPOT["bridge"]
    for w, stops in ((3.4, [(2110, -285), (2300, -300), (B[0] - 40, B[1]), (B[0] + 40, B[1]), FAIR, KGATE]), (2.8, [(2360, -296), TOWN]), (2.4, [TOWN, (2330, 180), SPOT["horses"], SPOT["cave"]]), (2.4, [FAIR, (2830, 0), SPOT["arch"], (2840, 560)]), (1.8, [(2840, 560), SPOT["skull"]]), (1.8, [SPOT["cave"], (2620, 830), (2700, 830), SPOT["skull"]]),
                     (2.4, [(2300, -300), SPOT["field"], SPOT["steps"], (2480, -1320)]), (2.0, [(2480, -1320), (2540, -1330), (2620, -1330), SPOT["pine"]]), (1.8, [FAIR, SPOT["camp"]]), (1.8, [SPOT["camp"], SPOT["foundry"]]), (1.5, [(2330, 180), SPOT["spring"]])):
        l = []
        for a, c in zip(stops, stops[1:]):
            q, _ = route_through_array(cost, P(a), P(c), fully_connected=True, geometric=True); q = np.array(q); cost[q[:, 0], q[:, 1]] *= .5; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 2, axis=0, mode="nearest"); roads.append((w, [(LEFT + v * st * S, Z0_ + u * st * S) for u, v in q]))
    # 숲: 북쪽은 바늘잎 숲, 붉은 땅에는 물가와 그늘에만
    f1 = fbm(X * .009, Z * .009, 921, 4); f2 = fbm(X * .03, Z * .03, 922, 3); wood = smooth(-.10, .10, f1 + .12 + .35 * f2) * smooth(1.0, .55, tilt) * smooth(122, 88, H + 20 * f1)
    dry = smooth(.12, .32, f1 + .5 * f2 + .30 * bell(rd, 60) - .1) * smooth(.5, .3, tilt) * .8; near = wood * (1 - red) + dry * red
    for p, r in ((TOWN, 70), (FAIR, 90), (SPOT["horses"], 190), (SPOT["field"], 130), (SPOT["spring"], 25)): near = near * smooth(r * .7, r * 1.2, np.hypot(X - p[0], Z - p[1]) + 40 * f1)
    vl = np.load(f"{OUT}/veil_all.npz"); ow = pick(vl["wood"], 1); F = np.where(new, near, ow) > np.random.default_rng(2).random(X.shape) * .5 + .25; F &= ~wet & ~white
    # 그리기
    L = np.array([-.6, .62, -.6]); L /= np.linalg.norm(L); nn = np.stack([-gx * 1.5, np.ones(gx.shape), -gz * 1.5], -1); nn /= np.linalg.norm(nn, axis=-1)[..., None]; sh = .42 + .92 * np.clip(nn @ L, 0, 1); sh = (sh + np.clip((H - nd.gaussian_filter(H, 14)) * .018, -.16, .12))[..., None]
    mix = lambda a, c, k: a * (1 - k[..., None]) + np.array(c, float) * k[..., None]
    c = np.full(X.shape + (3,), 0.) + [178, 176, 112]; c = mix(c, [150, 158, 96], smooth(-.1, .3, f1)); c = mix(c, [166, 150, 116], smooth(66, 104, H + 14 * f2)); c = mix(c, [150, 142, 134], smooth(.62, .95, tilt)); c = mix(c, [152, 146, 140], smooth(104, 132, H + 14 * f2))
    sand = np.full(X.shape + (3,), 0.) + [206, 158, 104]; sand = mix(sand, [190, 170, 104], smooth(-.05, .3, f1 + .3 * f2 + .5 * calm)); band = .5 + .5 * np.sin((H + 5 * fbm(X * .006, Z * .006, 931, 3)) * 2 * np.pi / 7.5)
    sand = mix(sand, [176, 92, 62], smooth(.38, .75, tilt)); sand = mix(sand, [214, 146, 104], smooth(.5, .9, tilt) * band * .7); c = mix(c, [0, 0, 0], red) + sand * red[..., None]
    snow = smooth(136, 158, H + 22 * f2) * smooth(1.25, .8, tilt) * smooth(-900, -1150, Z); c = mix(c, [236, 240, 246], snow)
    sp = nd.gaussian_filter(np.random.default_rng(1).random(X.shape), .7); sp = (sp - sp.mean()) / sp.std(); tree = np.array([70, 96, 66]) * (1 - red[..., None]) + np.array([104, 112, 62]) * red[..., None]; c = np.where(F[..., None], tree * (1 + .20 * sp[..., None]), c)
    c = c * sh; c = np.where(white[..., None], np.array([236, 230, 222]) * (1 + .02 * sp[..., None]), c); c = np.where(wet[..., None], [92, 138, 158], c); c = np.where((nd.binary_dilation(wet) & ~wet)[..., None], c * .6, c)
    c = np.where((X < edge)[..., None], c * .82 + 255 * .10, c)
    W, HH = RIGHT - LEFT, Z1_ - Z0_; im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize((W, HH), Image.LANCZOS); d = ImageDraw.Draw(im, "RGBA"); Q = lambda p: (p[0] - LEFT, p[1] - Z0_)
    im.paste((150, 98, 56), (0, 0), Image.fromarray(np.where((b["near"][:, LEFT - OX:] < 0) & (np.arange(LEFT, OX + 2081)[None] < 2100), 255, 0).astype(np.uint8)))
    for i in [i for i in np.argsort(-area.ravel()) if area.ravel()[i] > 60000 and seam(x, z).ravel()[i] < x.ravel()[i] < RIGHT - 10 and Z0_ < z.ravel()[i] < Z1_ - 10]:
        j = rec.ravel()[i]
        if j != i and z.ravel()[i] < -900: d.line([Q((x.ravel()[i], z.ravel()[i])), Q((x.ravel()[j], z.ravel()[j]))], fill=(96, 142, 160, 255), width=int(np.clip(1 + (area.ravel()[i] / 40000) ** .5, 2, 5)))
    for w, r in roads: d.line([Q(p) for p in r], fill=(84, 44, 26, 255), width=int(w * 2 + 4), joint="curve"); d.line([Q(p) for p in r], fill=(236, 200, 146, 255), width=int(w * 2), joint="curve")
    font = lambda s: ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", s); r = np.random.default_rng(4); at = lambda p: (int((p[1] - Z0_) / S), int((p[0] - LEFT) / S))
    def house(a, e, k=(176, 84, 56, 255)): u, v = Q((a, e)); d.polygon([(u - 9, v), (u - 9, v - 8), (u, v - 16), (u + 9, v - 8), (u + 9, v)], fill=k, outline=(60, 35, 20, 255))
    for p, m, k in ((TOWN, 14, (232, 196, 150, 255)), (FAIR, 12, (226, 220, 200, 255))):
        for _ in range(m):
            for _ in range(60):
                h = p[0] + r.normal(0, 36), p[1] + r.normal(0, 28)
                if not wet[at(h)] and tilt[at(h)] < .4: house(*h, k); break
    def tag(p, s, size=46, fresh=True, dy=-46):
        u, v = Q(p); v += dy; bb = d.textbbox((u, v), s, font=font(size), anchor="mm"); u += max(0, 14 - bb[0]) - max(0, bb[2] - W + 14); v = max(v, 34); bb = d.textbbox((u, v), s, font=font(size), anchor="mm")
        d.rounded_rectangle((bb[0] - 10, bb[1] - 5, bb[2] + 10, bb[3] + 5), 10, fill=(250, 240, 212, 236 if fresh else 180), outline=(110, 60, 30, 255 if fresh else 120), width=2); d.text((u, v), s, font=font(size), anchor="mm", fill=(70, 30, 15) if fresh else (92, 70, 50))
    for p, s in (((2010, -285), "동쪽 관문"), (INN, "길가 여관"), ((1640, -1186), "구름 목장"), (ABBEY, "수도원"), ((1600, 706), "포도 언덕"), ((1930, 940), "옛 무덤"), ((1950, -1430), "선돌 언덕")): tag(p, s, 36, False, 0)
    for p in list(SPOT.values()) + [KGATE, (2960, 600)]: u, v = Q(p); d.ellipse((u - 9, v - 9, u + 9, v + 9), fill=(170, 40, 30, 255), outline=(255, 240, 210, 255), width=2)
    names = dict(bridge="3 붉은 다리", camp="5 카르둔 정찰대", field="6 옛 싸움터", arch="7 바람 문", horses="8 야생마 벌판", steps="9 거인의 계단", foundry="10 꺼진 용광로", cave="11 강이 숨는 굴", skull="12 뼈의 골짜기", spring="13 푸른 샘", pine="14 검은 솔숲")
    for k, s in names.items(): tag(SPOT[k], s, dy={"bridge": 44}.get(k, -42))
    tag(TOWN, "1 절벽 마을", dy=70); tag(FAIR, "2 천막 장터", dy=70); tag(KGATE, "4 카르둔의 관문"); tag((2960, 600), "15 소금 호수", dy=-44)
    for q in range(0, HH, 30): d.line((edge[q // S, 0] - LEFT, q, edge[min(q // S + 6, len(edge) - 1), 0] - LEFT, q + 12), fill=(150, 40, 30, 190), width=3)
    tag((SEAM + 130, Z1_ - 50), "점선 오른쪽이 새 땅", 38, dy=0)
    im.resize((int(W * .62), int(HH * .62)), Image.LANCZOS).save(to, quality=91); q = H[new]
    print("높이", q.min().round(), np.percentile(q, [10, 50, 90]).round(), q.max().round(), "숲", F[new].mean().round(2), "눈", (snow[new] > .5).mean().round(2), "가파름", (tilt[new] > .8).mean().round(2)); [print(k, H[at(p)].round(), tilt[at(p)].round(2)) for k, p in list(SPOT.items()) + [("town", TOWN), ("fair", FAIR), ("kgate", KGATE)]]


main(sys.argv[1])
