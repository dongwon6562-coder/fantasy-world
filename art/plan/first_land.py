"""첫 출시 땅(약 6.2 x 6km) 전체의 배치. gv python first_land.py <그림>
좌표는 게임과 같은 m. 이미 만든 땅(whole.npz)은 그대로 두고 그 강과 길을 이어 간다. 칸마다의 자세한 지도는 여기의 자리에서 시작한다."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE + "/../wilds", HERE + "/../mountain"]; os.environ.setdefault("OUT_DIR", "/root/build")
from region import *          # noqa: F403
from carve import carve
from concept import far, bell, river
from scipy import ndimage as nd
from skimage.graph import route_through_array
from PIL import Image, ImageDraw, ImageFont

L, R, T, B, C = -4010, 2144, -1810, 4152, 12
BIG = [(-2030, -2000, 3.), (-1900, -1500, 1.), (-2060, -1100, 0.), (-1800, -700, -1.), (-1690, -250, -2.6), (-1880, 150, -4.), (-2230, 420, -5.), (-2240, 850, -6.4), (-2620, 1150, -8.), (-2820, 1600, -9.6), (-3240, 1800, -11.), (-3420, 2250, -12.6), (-3850, 2480, -14.), (-4200, 2800, -15.6)]
AUREN2 = [(930, 1310, -4.9), (902, 1420, -5.2), (920, 1530, -5.4), (1022, 1640, -5.7), (1183, 1750, -6.1), (1276, 1860, -6.3), (1291, 1970, -6.5), (1276, 2080, -6.7), (1192, 2190, -6.9), (1030, 2300, -7.2), (879, 2410, -7.4), (870, 2520, -7.6), (858, 2630, -7.9), (797, 2740, -8.1), (960, 3010, -9.4), (1130, 3130, -10.0), (1240, 3260, -10.6), (1290, 3420, -11.2), (1250, 3600, -11.8), (1130, 3750, -12.4), (1080, 3910, -13.0), (1130, 4080, -13.6), (1180, 4320, -14.6)]          # 앞쪽은 이미 지은 1번 칸의 강(white.py)
REED = [(-1080, 1640, 13.8), (-1330, 1960, 9.), (-1720, 2280, 4.5), (-1960, 2620, 1.5), (-2130, 2980, -.5), (-2330, 3130, -1.8), (-2600, 3070, -3.8), (-2820, 2830, -6.2), (-3140, 2480, -9.5), (-3420, 2250, -12.4)]          # 잠긴 마을의 호수에서 나와 갈대밭을 지나 큰 강으로
MERE = [(-860, 1450, 150), (-1010, 1560, 110), (-740, 1330, 90)]; MEREW = 14.
CELLS = {1: ("하얀 절벽과 나루", 64, R, 1310, 2700), 2: ("옛 전쟁의 들", 64, R, 2700, B), 3: ("고목 숲", -1350, 64, 130, 1750), 4: ("바람 언덕", -1350, 64, 1750, B), 5: ("큰 강과 다리 도시", -2700, -1350, -300, 1750), 6: ("서쪽 영주의 땅", L, -2700, -300, 1750),
         7: ("안개 갈대밭", -2700, -1350, 1750, B), 8: ("남서쪽 붉은 황야", L, -2700, 1750, B), 9: ("단풍 산", L, -1350, T, -300), 10: ("회색 산줄기", -1350, 64, T, -300)}
TOWNS = [((1192, 1945), "나루 읍"), ((1010, 3900), "남쪽 끝 마을"), ((-520, 820), "나무 위 마을"), ((-560, 2560), "양털 마을"), ((-1560, -240), "다리 도시"), ((-3300, 620), "영주의 성"), ((-1900, 2560), "갈대 배 마을"), ((-3350, 3300), "황야의 우물"), ((-3050, -1050), "단풍 마을"), ((-760, -1180), "산 위 수도원")]
SPOTS = [((1446, 1952), "하얀 절벽 등대"), ((911, 2447), "강 속의 요새"), ((430, 2080), "보랏빛 꽃 언덕"), ((250, 1610), "늙은 숲의 돌문"), ((1680, 3380), "무너진 대성채"), ((560, 3420), "창이 꽂힌 들"), ((-900, 1470), "잠긴 마을"), ((-180, 1300), "마녀의 오두막"), ((-250, 3350), "거인의 무덤"), ((-1000, 3700), "김 나는 골짜기"), ((-2050, 3500), "안개섬"),
         ((-3650, -100), "실바렌 숲의 문"), ((-3600, 2850), "검은 기둥 바위"), ((-3500, -1550), "붉은 폭포"), ((-420, -1600), "잠든 돌문")]


def full(l):
    """점이 셋뿐이면 가운데 점을 더해 넷 이상으로 만든다"""
    while len(l) < 4: l = [l[0], ((l[0][0] + l[1][0]) / 2, (l[0][1] + l[1][1]) / 2), *l[1:]]
    return l


def bend(l, k, seed):
    """점 사이에 어긋난 점을 더해 강이 자로 그은 듯 매끈하지 않게 한다"""
    g = np.random.default_rng(seed); o = [l[0]]
    for a, b in zip(l, l[1:]):
        n = np.hypot(b[0] - a[0], b[1] - a[1]); m = max(1, int(n // 190))
        for i in range(1, m): t = i / m; q = k * g.uniform(.5, 1) * (1 if (len(o) % 2) else -1); o.append((a[0] + (b[0] - a[0]) * t - (b[1] - a[1]) / n * q, a[1] + (b[1] - a[1]) * t + (b[0] - a[0]) / n * q, a[2] + (b[2] - a[2]) * t))
        o.append(b)
    return o


BIG, REED = bend(BIG, 30, 3), bend(REED, 18, 5)


def built():
    """이미 지은 땅: 높이, 물의 높이, 숲의 짙기, 땅의 빛깔(하얀 백악과 보랏빛 꽃)"""
    b, w = np.load(f"{OUT}/whole.npz"), np.load(f"{OUT}/white.npz"); H = np.load(f"{OUT}/all_H.npy"); n = 1162 + 1810; join = lambda a, c: np.concatenate([a[:n], c]); wood = join(np.load(f"{OUT}/veil_all.npz")["wood"], np.load(f"{OUT}/white_veil.npz")["wood"])
    tone = np.array(Image.open(HERE + "/../../game/wilds/textures/sunny.png"))[..., 2] / 255.; return dict(H=H, level=join(np.nan_to_num(b["level"], nan=-999), np.nan_to_num(w["level"], nan=-999)), wood=wood, tone=tone, ways={k: a[k] for a in (b, w) for k in a if k.startswith("way_")})


def mere(x, z): return np.min([np.hypot(x - a, z - c) - r for a, c, r in MERE], 0) + 40 * fbm(x * .008, z * .008, 966, 3)
def fold(a, n):
    """지은 땅 바깥은 가장자리를 거울처럼 접어 읽는다. 끝줄이 늘어져 줄무늬가 지지 않게"""
    return np.clip(np.abs(np.where(a > n, 2 * n - a, a)), 0, n)


def border(z): return 2740 + 40 * fbm(z * .004, z * 0 + 1.7, 951, 3)


def shape(b):
    x, z = np.meshgrid(np.arange(L - 120, R + 121, C, float), np.arange(T - 120, B + 121, C, float)); n = fbm(x * .0026, z * .0026, 952, 4); wx, wz = x + 150 * n, z + 150 * fbm(x * .0026, z * .0026, 953, 4); blob = lambda a, c, r, e=1.: bell(np.hypot((wx - a) / e, wz - c), r); ridge = lambda *l, r: bell(far(full(list(l)), wx, wz), r)
    grey = ridge((-250, -70), (-420, -480), (-640, -900), (-560, -1400), (-760, -1950), r=230) + .7 * ridge((-560, -1400), (-150, -1650), (150, -1900), r=170) + 1.5 * ridge((700, -1800), (150, -1720), (-450, -1800), (-1050, -2050), r=300)          # 이미 만든 설산이 서쪽으로 낮아지며 이어진다
    maple = ridge((-2500, -1950), (-2750, -1500), (-3250, -1330), (-3700, -1400), (-4150, -1150), r=260) + .5 * ridge((-3250, -1330), (-3300, -800), (-3700, -450), r=170)
    chalk = ridge((1420, 1500), (1640, 1900), (1900, 2350), (1850, 2800), r=170) + .7 * ridge((2250, 1300), (2200, 2300), (2260, 3300), r=170); fort = ridge((1700, 3150), (1650, 3500), (1980, 3900), r=190)
    old = ridge((-150, 500), (-350, 1050), (-120, 1700), (-420, 2150), r=190); wind = ridge((-900, 2150), (-560, 2900), (-240, 3400), (-500, 4100), r=230); moor = ridge((-3950, 3300), (-3400, 3700), (-2900, 4200), r=260) + .6 * ridge((-3100, 2600), (-3550, 2950), r=140) + .9 * smooth(.25, .6, blob(-3500, 3450, 760)); lord = .8 * ridge((-3950, 250), (-3500, 850), (-3900, 1400), r=240)
    up = (.30 + .24 * n + 1.75 * grey + 1.5 * maple + .8 * chalk + .85 * fort + .62 * old + .6 * wind + .75 * moor + .6 * lord) * (.24 + .08 * fbm(x * .012, z * .012, 954, 3)); up *= 1 - .6 * bell(np.minimum(river(BIG, x, z)[0], river(AUREN2, x, z)[0]), 210); up *= 1 - .8 * bell(river(REED, x, z)[0], 420)
    up = np.maximum(up + .03, .012); H = 6 + 40 * up; fix = np.zeros(x.shape, np.uint8)
    for l in (BIG, AUREN2, REED): d, y, _ = river(l, x, z); m = (d < C * .8) & ((l is not AUREN2) | (z > 2700)) & ~((l is REED) & (fix > 0)); H[m] = y[m]; fix[m] = 1
    m = mere(x, z) < 0; H[m] = MEREW; fix[m] = 1
    q = nd.map_coordinates(b["H"], [fold(z + 1810 + (z > 2700) * 30 * n, 4680), fold(x - 70 + (x < 74) * 60 * n, 2080)], order=1); made = (x > 74) & (x < R) & (z < border(x)); keep = made.copy()
    vd = np.hypot((x - 10) / 150, (z + 90) / 210); vill = (x <= 74) & (vd < .8); low = -4 * smooth(-60, -120, z); q = np.where(vill, low, q); keep |= vill; H[keep] = q[keep]; fix[keep] = 1
    H, area, rec = carve(H, up, fix, .0021, 130, 1.0, float(C), .5, .03); k = np.maximum(smooth(110, -30, z - border(x)) * (x > 74), 0); H = np.where(x > 74, H * (1 - k) + q * k, H); side = smooth(420, 0, 74 - x + 130 * fbm(x * .004, z * .004, 961, 3)) * (x <= 74) * (np.maximum(smooth(230, 420, z), smooth(-430, -620, z))) * smooth(2950, 2650, z); H = H * (1 - side) + q * side; w = smooth(1.75, .8, vd) * smooth(150, 40, x); H = H * (1 - w) + low * w; H = np.where(x < 74, nd.gaussian_filter(H, 1.2), H); return x, z, H, area, rec


def main(to):
    b = built(); x, z, H0, area, rec = shape(b); S = 4; X, Z = np.meshgrid(np.arange(L, R + 1, S, float), np.arange(T, B + 1, S, float)); H = nd.map_coordinates(H0, [(Z - z[0, 0]) / C, (X - x[0, 0]) / C], order=3); made = (X > 74) & (X < 2144) & (Z < border(X))
    old = lambda A, o=1: nd.map_coordinates(A, [fold(Z + 1810, 4680), fold(X - 64, 2080)], order=o); H = np.where(made, old(b["H"]), H + 1.8 * fbm(X * .02, Z * .02, 955, 3)); bd, by, _ = river(BIG, X, Z); ad, ay, _ = river(AUREN2, X, Z)
    lv = old(b["level"], 0); wet = made & (lv > -900) & (old(b["H"]) < lv + .02); wet |= (bd < 34) | (river(REED, X, Z)[0] < 13) | ((ad < 24) & (Z > 2700)) | ((mere(X, Z) < 0) & ~made); f1 = fbm(X * .005, Z * .005, 956, 4); f2 = fbm(X * .02, Z * .02, 957, 3)
    gz, gx = np.gradient(nd.gaussian_filter(H, 1.0), S); tilt = np.hypot(gx, gz); blob = lambda a, c, r, e=1.: bell(np.hypot((X - a) / e, Z - c), r)
    # 숲과 땅빛: 칸마다 다른 풍경
    elder = blob(-560, 950, 640) + .8 * blob(-250, 1500, 380); mapl = np.clip(blob(-3000, -1150, 780, 1.3) * (.35 + .9 * smooth(24, 62, H + 22 * f1)) + .35 * f1 * blob(-3000, -1150, 900, 1.3), 0, 1); reed = blob(-2050, 2900, 800); heath = blob(-3450, 3350, 850); flower = np.where(made, smooth(.47, .2, old(b["tone"])), 0); tn = np.where(made, old(b["tone"]), .5); chalk = smooth(.56, .8, tn) * smooth(.24, .5, tilt); war = blob(900, 3400, 700, 1.4)
    wood = smooth(-.05, .10, f1 + .3 * f2 - .06 + .42 * elder + .28 * mapl - .22 * reed - .30 * heath - .4 * flower - .16 * war) * smooth(.85, .5, tilt) * smooth(130, 95, H)
    for p, _ in TOWNS: wood = wood * smooth(90, 190, np.hypot(X - p[0], Z - p[1]))
    ov = old(b["wood"]); e_ = 170 * fbm(X * .005, Z * .005, 962, 4); k_ = np.where(X <= 74, smooth(330, 40, 74 - X + e_), smooth(260, 30, Z - border(X) + e_)); F = np.where(made, ov, wood * (1 - k_) + nd.gaussian_filter(nd.map_coordinates(b["wood"], [fold(Z + 1810 + (Z > 2700) * 90 + 60 * f1, 4680), fold(X - 64 - (X < 74) * 90 + 60 * f2, 2080)], order=1), 5) * k_) > np.random.default_rng(2).random(X.shape) * .5 + .25; F &= ~wet
    mix = lambda a, c, k: a * (1 - np.clip(k, 0, 1)[..., None]) + np.array(c, float) * np.clip(k, 0, 1)[..., None]
    c = np.zeros(X.shape + (3,)) + [178, 176, 112]; c = mix(c, [150, 158, 96], smooth(-.1, .3, f1)); field = smooth(.05, .2, fbm(X * .008, Z * .008, 958, 2)) * np.maximum(blob(-3100, 900, 480, 1.3), blob(-1500, 700, 380)) * smooth(.14, .06, tilt); c = mix(c, [214, 188, 110], field * 1.3); c = mix(c, [168, 170, 120], reed); c = mix(c, [170, 112, 92], heath * .85); c = mix(c, [164, 128, 176], flower * 1.1); c = mix(c, [170, 158, 120], war * .7)
    c = mix(c, [160, 148, 124], smooth(70, 105, H + 14 * f2)); c = mix(c, [148, 142, 136], smooth(.5, .8, tilt)); c = mix(c, [240, 236, 224], chalk * 1.4); c = mix(c, [238, 241, 246], smooth(125, 150, H + 20 * f2))
    sp = nd.gaussian_filter(np.random.default_rng(1).random(X.shape), .7); sp = (sp - sp.mean()) / sp.std(); tree = mix(mix(np.zeros(X.shape + (3,)) + [74, 102, 68], [48, 78, 62], elder), [186, 96, 52], mapl * 1.1); c = np.where(F[..., None], tree * (1 + .18 * sp[..., None]), c)
    li = np.array([-.6, .62, -.6]); li /= np.linalg.norm(li); nn = np.stack([-gx * 2, np.ones(gx.shape), -gz * 2], -1); nn /= np.linalg.norm(nn, axis=-1)[..., None]; sh = .42 + .92 * np.clip(nn @ li, 0, 1) + np.clip((H - nd.gaussian_filter(H, 12)) * .014, -.16, .12); c = c * sh[..., None]
    c = np.where(wet[..., None], [92, 138, 158], c); c = np.where((nd.binary_dilation(wet) & ~wet)[..., None], c * .65, c); im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)); K = 1860 / im.width; im = im.resize((1860, int(im.height * K)), Image.LANCZOS); d = ImageDraw.Draw(im, "RGBA"); Q = lambda p: ((p[0] - L) / S * K, (p[1] - T) / S * K)
    for i in np.argsort(-area.ravel())[:6000]:
        j = rec.ravel()[i]; px, pz = x.ravel()[i], z.ravel()[i]
        if j != i and area.ravel()[i] > 160000 and not (px > 60 and pz < 2700) and L < px < R and T < pz < B: d.line([Q((px, pz)), Q((x.ravel()[j], z.ravel()[j]))], fill=(92, 138, 158, 255), width=int(np.clip((area.ravel()[i] / 160000) ** .5, 1, 4)))
    # 큰길
    st = 4; wild = np.exp(1.1 * fbm(X[::st, ::st] * .0045, Z[::st, ::st] * .0045, 963, 3) * 1.6 + .8 * fbm(X[::st, ::st] * .016, Z[::st, ::st] * .016, 964, 3)); hh = H[::st, ::st]; sl = np.hypot(*np.gradient(nd.gaussian_filter(hh, 1), st * S)); cost = wild * (1 + (sl * 11) ** 2) + 25 * nd.maximum_filter(wet[::st, ::st], 3); P = lambda p: (int(np.clip((p[1] - T) / (st * S), 0, hh.shape[0] - 1)), int(np.clip((p[0] - L) / (st * S), 0, hh.shape[1] - 1)))
    t = dict((n, p) for p, n in TOWNS); s_ = dict((n, p) for p, n in SPOTS)
    main_ = [[(-14, -140), (-150, -330), t["다리 도시"], (-1800, -290), (-2300, -150), t["영주의 성"], s_["실바렌 숲의 문"]], [(700, 2830), (780, 3250), t["남쪽 끝 마을"], (1010, B)], [(-10, 60), t["나무 위 마을"], (-650, 1750), t["양털 마을"], (300, 3000), (720, 3000)], [t["다리 도시"], (-1500, 900), (-1600, 1800), t["갈대 배 마을"], (-1960, 3130), (-2350, 3290), t["황야의 우물"]], [t["영주의 성"], (-3000, 1500), (-3000, 2300), t["황야의 우물"]], [(-2300, -150), t["단풍 마을"]], [(-150, -330), t["산 위 수도원"]], [t["양털 마을"], t["갈대 배 마을"]]]
    side = [[(1210, 3230), s_["무너진 대성채"]], [t["나무 위 마을"], s_["잠긴 마을"]], [t["나무 위 마을"], s_["마녀의 오두막"]], [t["양털 마을"], s_["거인의 무덤"]], [t["양털 마을"], s_["김 나는 골짜기"]], [t["단풍 마을"], s_["붉은 폭포"]], [t["산 위 수도원"], s_["잠든 돌문"]], [t["황야의 우물"], s_["검은 기둥 바위"]]]
    for w, rs in ((7, main_), (4, side)):
        if w == 4: cost = np.minimum(cost, wild ** .5 * (1 + (sl * 5) ** 2)) + 25 * nd.maximum_filter(wet[::st, ::st], 3)          # 샛길은 비탈도 오른다
        for r in rs:
            q = np.concatenate([(lambda a: (cost.__setitem__((a[:, 0], a[:, 1]), cost[a[:, 0], a[:, 1]] * .5), a)[1])(np.array(route_through_array(cost, P(a), P(e), fully_connected=True, geometric=True)[0])) for a, e in zip(r, r[1:])]).astype(float); q = nd.gaussian_filter1d(q, 3.2, axis=0, mode="nearest"); u_ = np.gradient(q, axis=0); u_ /= np.linalg.norm(u_, axis=1)[:, None] + 1e-6; m_ = np.arange(len(q)); q = q + np.stack([-u_[:, 1], u_[:, 0]], -1) * (np.minimum(1, np.minimum(m_, m_[::-1]) / 12) * 1.5 * fbm(q[:, 1] * .10, q[:, 0] * .10, 965, 2) * 2)[:, None]; l = [Q((L + v * st * S, T + u * st * S)) for u, v in q]; d.line(l, fill=(90, 52, 30, 255), width=w + 3, joint="curve"); d.line(l, fill=(226, 186, 128, 255), width=w, joint="curve")
    # 이미 있는 큰길
    for k, w_ in b["ways"].items():
        if k[4:] in ("king", "southroad", "lakeroad", "mineroad", "highroad", "overroad", "alproad", "quarry", "vineroad", "hillroad", "wheat"): d.line([Q(p) for p in w_[::12, [0, 2] if abs(w_[:, 2]).max() > 250 else [0, 1]]], fill=(150, 104, 66, 255), width=4)
        elif k[4:] in ("ferryroad", "saltroad"): l = [Q(p) for p in w_[::12, [0, 2]]]; d.line(l, fill=(90, 52, 30, 255), width=10, joint="curve"); d.line(l, fill=(226, 186, 128, 255), width=7, joint="curve")
        elif k[4:] in ("cliffroad", "downroad", "bees", "heath", "moss", "lime", "fortroad", "moatroad"): l = [Q(p) for p in w_[::12, [0, 2]]]; d.line(l, fill=(90, 52, 30, 255), width=6, joint="curve"); d.line(l, fill=(226, 186, 128, 255), width=4, joint="curve")
    font = lambda s: ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", s); g = np.random.default_rng(4)
    # 칸의 경계
    wob = lambda a, c: (a + 70 * float(fbm(np.array([a * .003]), np.array([c * .003]), 959, 3)[0]), c + 70 * float(fbm(np.array([a * .003]), np.array([c * .003]), 960, 3)[0]))
    for i, (nm, x0, x1, z0, z1) in CELLS.items():
        for (a, e), (f, h) in (((x0, z0), (x1, z0)), ((x0, z0), (x0, z1))):
            if a == L and f == L or e == T and h == T: continue
            m = int(np.hypot(f - a, h - e) / 25); p = [Q(wob(a + (f - a) * q / m, e + (h - e) * q / m)) for q in range(m + 1)]
            for q in range(0, m, 2): d.line(p[q:q + 2], fill=(120, 24, 18, 220), width=4)
    def tag(p, s, size, dy=0, fill=(250, 240, 212, 228)):
        u, v = Q(p); v += dy; o = d.textbbox((u, v), s, font=font(size), anchor="mm"); u += max(0, 12 - o[0]) - max(0, o[2] - im.width + 12); v += max(0, 12 - o[1]) - max(0, o[3] - im.height + 12); o = d.textbbox((u, v), s, font=font(size), anchor="mm"); d.rounded_rectangle((o[0] - 8, o[1] - 4, o[2] + 8, o[3] + 4), 8, fill=fill, outline=(110, 60, 30, 255), width=2); d.text((u, v), s, font=font(size), anchor="mm", fill=(70, 30, 15))
    for p, nm in TOWNS + [((-20, 5), ""), ((-20, -190), ""), ((856, -300), ""), ((790, 640), ""), ((1520, 706), ""), ((490, -1136), ""), ((1640, -1186), "")]:
        for _ in range(16 if nm == "다리 도시" else 7):
            u, v = Q((p[0] + g.normal(0, 60), p[1] + g.normal(0, 45))); d.polygon([(u - 6, v), (u - 6, v - 6), (u, v - 12), (u + 6, v - 6), (u + 6, v)], fill=(176, 84, 56, 255), outline=(60, 35, 20, 255))
    for p, nm in SPOTS: u, v = Q(p); d.ellipse((u - 7, v - 7, u + 7, v + 7), fill=(170, 40, 30, 255), outline=(255, 240, 210, 255), width=2); tag(p, nm, 32, -28)
    for p, nm in TOWNS: tag(p, nm, 38, 34, (255, 226, 190, 238))
    x0, z0 = Q((74, T)); x1, z1 = Q((2144, 1200)); d.rectangle((x0, 4, x1, z1), outline=(210, 20, 10, 255), width=6); tag((1100, 60), "이미 만든 땅", 50, 0, (255, 214, 200, 240)); tag((-60, -30), "처음 마을과 큰 도시", 34, -70, (255, 214, 200, 240))
    num = {1: (560, 2560), 2: (330, 2960), 3: (-1130, 420), 4: (-1080, 2050), 5: (-2450, 60), 6: (-3800, 1150), 7: (-2450, 2050), 8: (-3760, 2160), 9: (-2250, -1650), 10: (-1050, -650)}
    for i, p in num.items():
        u, v = Q(p); d.ellipse((u - 30, v - 30, u + 30, v + 30), fill=(120, 24, 18, 235), outline=(255, 240, 210, 255), width=3); d.text((u, v), str(i), font=font(50), anchor="mm", fill=(255, 244, 220)); tag(p, CELLS[i][0], 40, 58, (255, 250, 230, 235))
    u = 1000 / S * K; d.rounded_rectangle((im.width - u - 60, 14 + z1, im.width - 14, 84 + z1), 8, fill=(250, 240, 212, 230)) if 0 else None; im.save(to, quality=88); print(im.size, "높이", H.min().round(), np.percentile(H, [10, 50, 90]).round(), H.max().round(), "숲", F.mean().round(2)); print({i: round((c[2] - c[1]) * (c[4] - c[3]) / 1e6, 1) for i, c in CELLS.items()})


main(sys.argv[1])
