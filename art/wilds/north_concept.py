"""북쪽 높은 땅의 배치 초안(0.1.62). gv python north_concept.py <그림을 둘 곳>
산등성이와 두 강, 호수의 높이만 정하고 골짜기와 개울은 물이 깎게 한다. 아래쪽은 지금 있는 땅(wide.npz)이다."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE + "/../mountain"]
os.environ.setdefault("OUT_DIR", "/root/build")
from region import *          # noqa: F403
from carve import carve
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from skimage.graph import route_through_array
from PIL import Image, ImageDraw, ImageFont

TOP, SEAM, C = -1810, -600, 8                 # 새 땅의 북쪽 끝, 지금 땅과 맞물리는 데
AURE = [(1302, -790, 10.4), (1320, -870, 11.4), (1296, -940, 12.8), (1262, -1000, 14.), (1256, -1016, 38.), (1240, -1090, 40.), (1212, -1150, 42.)]
FEED = [(1150, -1320, 43.), (1120, -1400, 50.), (1060, -1480, 62.), (1010, -1580, 74.), (1040, -1680, 92.), (1060, -1770, 116.)]
HEADN = [(286, -790, 33.), (300, -880, 36.), (352, -980, 42.), (412, -1080, 50.), (438, -1180, 57.), (400, -1300, 65.), (332, -1400, 76.), (300, -1500, 92.), (330, -1600, 116.)]
TARN = [(1180, -1230, 74), (1130, -1270, 52), (1210, -1180, 40)]; TARNW = 43.
MINE, ALP = (486, -1140), (1640, -1180)
SPOT = dict(falls=(1259, -1006), silver=(296, -1330), fort=(806, -1300), stones=(1950, -1430), wolf=(985, -935), ibex=(1560, -1530), tower=(640, -1560), sway=(1240, -1092), kpass=(878, -1740))


def far(l, x, z): return cKDTree(curve(l, 2.)).query(np.stack([np.ravel(x), np.ravel(z)], -1))[0].reshape(np.shape(x))
def bell(d, r): return np.exp(-(d / r) ** 2)


def river(l, x, z):
    q = curve([p[:2] for p in l], 2.); a = np.array(l, float); s = lambda p: np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    k = [int(np.argmin(np.hypot(*(q - p[:2]).T))) for p in a]; y = np.interp(np.arange(len(q)), k, a[:, 2]) if np.all(np.diff(k) > 0) else np.interp(np.linspace(0, 1, len(q)), s(a[:, :2]) / s(a[:, :2])[-1], a[:, 2])
    d, i = cKDTree(q).query(np.stack([np.ravel(x), np.ravel(z)], -1)); return d.reshape(np.shape(x)), y[i].reshape(np.shape(x)), q


def shape(b):
    x, z = np.meshgrid(np.arange(BX - 160, BX + BW + 161, C, float), np.arange(TOP - 160, SEAM + 1, C, float))
    n = fbm(x * .004, z * .004, 811, 4); wx, wz = x + 80 * n, z + 80 * fbm(x * .004, z * .004, 812, 4)
    ridge = lambda *l, r: bell(far(list(l), wx, wz), r)
    west = ridge((40, -760), (90, -1000), (120, -1250), (90, -1500), (160, -1800), r=150)
    mid = ridge((620, -800), (700, -1040), (820, -1290), (760, -1480), (640, -1700), r=125)
    crest = ridge((160, -1800), (460, -1720), (700, -1760), (820, -1800), r=170) + ridge((1040, -1840), (1240, -1720), (1500, -1660), (1800, -1720), (2140, -1700), r=165)
    horn = ridge((1240, -1720), (1300, -1560), (1360, -1400), (1400, -1260), r=95)
    east = ridge((2160, -760), (2120, -1050), (2160, -1400), (2140, -1700), r=170)
    moor = ridge((1500, -820), (1580, -1000), (1700, -1120), (1840, -1260), (1930, -1430), r=150)
    up = (.24 + .16 * n + 1.0 * west + .74 * mid + 1.75 * crest + .95 * horn + 1.15 * east + .50 * moor) * (.30 + .10 * fbm(x * .016, z * .016, 813, 3))
    up *= 1 - .75 * bell(far([(1000, -1480), (930, -1600), (880, -1700), (870, -1830)], wx, wz), 70)      # 카르둔으로 넘어가는 안부
    up = up * smooth(SEAM + 10, SEAM - 260, z) + .10; up = np.maximum(up, .02)
    lake = np.min([np.hypot(x - a, z - c) - r for a, c, r in TARN], 0) + 22 * fbm(x * .014, z * .014, 806, 3)
    H = 20 + 34 * up; fixed = np.zeros(x.shape, np.uint8); lines = []
    for l in (AURE, FEED, HEADN):
        d, y, q = river(l, x, z); m = d < C * .8; H[m] = y[m]; fixed[m] = 1; lines.append(q)
    m = lake < 0; H[m] = TARNW; fixed[m] = 1
    xi, zi = np.clip(x - BX, 0, 2080), np.clip(z - BZ, 0, 2080); old = nd.map_coordinates(b["H"], [zi, xi], order=1)
    fixed[-1] = 1; H[-1] = old[-1]
    H, area, rec = carve(H, up, fixed, .0030, 170, 1.0, float(C), .5, .03)
    k = smooth(SEAM - 90, SEAM - 8, z + 30 * n) ; H = H * (1 - k) + old * k
    return x, z, H, area, rec, lake, lines


def main(to):
    b = np.load(f"{OUT}/wide.npz"); x, z, H8, area, rec, lake8, lines = shape(b)
    S = 2; X, Z = np.meshgrid(np.arange(BX, BX + BW + 1, S, float), np.arange(TOP, 301, S, float)); n0 = SEAM
    g = lambda A, o=3: nd.map_coordinates(A, [(Z - z[0, 0]) / C, (X - x[0, 0]) / C], order=o, mode="nearest")
    N = g(H8) + (2.2 * fbm(X * .02, Z * .02, 802, 3) + .5 * fbm(X * .07, Z * .07, 803, 3)) * smooth(SEAM, SEAM - 120, Z)
    old = nd.map_coordinates(b["H"], [np.clip(Z - BZ, 0, 2080), X - BX], order=1); H = np.where(Z > n0, old, N)
    lvl = nd.map_coordinates(np.nan_to_num(b["level"], nan=-999), [np.clip(Z - BZ, 0, 2080), X - BX], order=0); wet = (lvl > -900) & (old < lvl + .02) & (Z > -790)
    lake = np.min([np.hypot(X - a, Z - c) - r for a, c, r in TARN], 0) + 22 * fbm(X * .014, Z * .014, 806, 3); wetn = lake < 0
    for l, w in ((AURE, 9), (FEED, 5), (HEADN, 5.5)): wetn |= (river(l, X, Z)[0] < w)
    wet |= wetn & (Z < -780)
    gz, gx = np.gradient(nd.gaussian_filter(H, 1.5), S); tilt = np.hypot(gx, gz)
    # 길: 비탈과 물을 피해 돌아간다
    st = 4; hh = H[::st, ::st]; sl = np.hypot(*np.gradient(nd.gaussian_filter(hh, 1.2), st * S)); wt = nd.maximum_filter(wet[::st, ::st], 3)
    cost = 1 + (sl * 8) ** 2 + 60 * wt; P = lambda p: (int(round((p[1] - TOP) / (st * S))), int(round((p[0] - BX) / (st * S)))); roads = []
    br = P(SPOT["sway"]); cost[br[0], br[1] - 4:br[1] + 5] = .5
    for w, stops in ((3.2, [(640, -556), MINE]), (3.2, [(1509, -556), (1540, -820), ALP]), (3.2, [MINE, (806, -1240), (1200, -1092), (1280, -1092), ALP]), (3.0, [(1040, -1088), (1040, -1290), (1010, -1500), SPOT["kpass"]]),
                     (1.8, [MINE, SPOT["silver"]]), (1.8, [(806, -1240), SPOT["fort"]]), (1.8, [ALP, SPOT["stones"]]), (1.8, [ALP, (1500, -1400), SPOT["ibex"]]), (1.8, [SPOT["fort"], SPOT["tower"]]), (1.8, [(1280, -1092), (1300, -1010)]), (1.8, [(1040, -1092), SPOT["wolf"]])):
        l = []
        for a, c in zip(stops, stops[1:]):
            q, _ = route_through_array(cost, P(a), P(c), fully_connected=True, geometric=True); q = np.array(q); cost[q[:, 0], q[:, 1]] *= .5; l.append(q)
        q = nd.gaussian_filter1d(np.concatenate(l).astype(float), 2, axis=0, mode="nearest"); roads.append((w, [(BX + v * st * S, TOP + u * st * S) for u, v in q]))
    # 숲: 골짜기와 낮은 비탈의 바늘잎 숲, 높은 데는 성기다가 끊긴다
    f1 = fbm(X * .009, Z * .009, 821, 4); f2 = fbm(X * .03, Z * .03, 822, 3)
    wood = smooth(-.10, .10, f1 + .06 + .35 * f2 + .30 * bell(np.hypot((X - 700) / 1.3, Z + 930), 210) + .22 * bell(np.hypot(X - 330, (Z + 1050) / 1.6), 200) + .18 * bell(np.hypot(X - 1080, (Z + 1000) / 1.4), 170) - .30 * bell(np.hypot(X - ALP[0], Z - ALP[1]), 250) - .34 * bell(np.hypot(X - MINE[0], Z - MINE[1]), 110)) * smooth(104, 74, H + 20 * f2) * smooth(1.0, .7, tilt)
    fl, vl = np.load(f"{OUT}/fields.npz"), np.load(f"{OUT}/veil.npz"); pick = lambda A, o=0: nd.map_coordinates(A, [np.clip(Z - BZ, 0, 2080), X - BX], order=o)
    ow = pick(vl["wood"], 1)
    ns = SEAM + 60 + 150 * f1 + 60 * f2; F = np.where(Z < ns, wood, ow) > np.random.default_rng(2).random(X.shape) * .5 + .25; F &= ~wet
    # 그리기
    L = np.array([-.6, .62, -.6]); L /= np.linalg.norm(L); nn = np.stack([-gx * 1.5, np.ones(gx.shape), -gz * 1.5], -1); nn /= np.linalg.norm(nn, axis=-1)[..., None]; sh = np.clip((nn @ L), 0, 1); sh = .42 + .92 * sh
    ao = np.clip((H - nd.gaussian_filter(H, 14)) * .018, -.16, .12); sh = (sh + ao)[..., None]
    mix = lambda a, c, k: a * (1 - k[..., None]) + np.array(c, float) * k[..., None]
    c = np.full(X.shape + (3,), 0.) + [178, 176, 112]; c = mix(c, [150, 158, 96], smooth(-.1, .3, f1)); c = mix(c, [166, 150, 116], smooth(66, 104, H + 14 * f2)); c = mix(c, [150, 142, 134], smooth(.62, .95, tilt)); c = mix(c, [152, 146, 140], smooth(104, 132, H + 16 * f2))
    till, cell, rim = pick(fl["room"]) * (Z > -700), (np.sin(pick(fl["cell"]) * 12.9) * 43758) % 1, pick(fl["rim"]); c = np.where((till > .5)[..., None], np.where((cell > .45)[..., None], [212, 188, 110], [172, 178, 104]), c)
    ed = (cv := pick(fl["cell"])) != np.roll(cv, 1, 0); ed |= cv != np.roll(cv, 1, 1); c = np.where((ed & (till > .5))[..., None], [128, 132, 80], c)
    snow = smooth(136, 158, H + 22 * f2 + 16 * (nn[..., 2] < -.1)) * smooth(1.25, .8, tilt); c = mix(c, [236, 240, 246], snow)
    sp = nd.gaussian_filter(np.random.default_rng(1).random(X.shape), .7); sp = (sp - sp.mean()) / sp.std(); c = np.where(F[..., None], np.array([70, 96, 66]) * (1 + .20 * sp[..., None]), c)
    c = c * sh; c = np.where(wet[..., None], [92, 138, 158], c); c = np.where((nd.binary_dilation(wet, iterations=1) & ~wet)[..., None], c * .6, c)
    im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize((2080, 300 - TOP), Image.LANCZOS); d = ImageDraw.Draw(im, "RGBA"); Q = lambda p: (p[0] - BX, p[1] - TOP)
    # 개울
    w8 = x.shape[1]; seen = set(); src = [i for i in np.argsort(-area.ravel()) if area.ravel()[i] > 42000 and z.ravel()[i] < SEAM - 30]
    for i in src:
        j = rec.ravel()[i]
        if j != i: d.line([Q((x.ravel()[i], z.ravel()[i])), Q((x.ravel()[j], z.ravel()[j]))], fill=(96, 142, 160, 255), width=int(np.clip(1 + (area.ravel()[i] / 40000) ** .5, 2, 5)))
    # 이음매를 넘은 개울은 낮은 데를 따라 큰 강까지 간다
    row = [i for i in src if SEAM - 48 < z.ravel()[i] < SEAM - 30 and 700 < x.ravel()[i] < 2000]; ends = []
    for i in row:
        if all(abs(x.ravel()[i] - e[0]) > 60 for e in ends): ends.append((x.ravel()[i], z.ravel()[i], area.ravel()[i]))
    low = np.maximum(hh, 0); cst = .15 + (low / 14) ** 2 + (sl * 3) ** 2
    for a, e, ar in ends:
        if abs(a - 1296) < 40: continue
        q, _ = route_through_array(cst, P((a, e)), P((1262, -420) if a > 1300 else (1300, -500)), fully_connected=True, geometric=True); q = nd.gaussian_filter1d(np.array(q, float), 1.5, axis=0, mode="nearest")
        d.line([Q((a, e))] + [Q((BX + v * st * S, TOP + u * st * S)) for u, v in q], fill=(96, 142, 160, 255), width=int(np.clip(1 + (ar / 40000) ** .5, 2, 5)), joint="curve"); print("개울 끝", a, e)
    im.paste((150, 98, 56), (0, BZ - TOP), Image.fromarray(np.where(b["near"][:300 - BZ] < 0, 255, 0).astype(np.uint8)))
    for w, r in roads: d.line([Q(p) for p in r], fill=(104, 62, 34, 255), width=int(w * 2 + 3), joint="curve"); d.line([Q(p) for p in r], fill=(200, 152, 98, 255), width=int(w * 2), joint="curve")
    font = lambda s: ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", s); r = np.random.default_rng(4); at = lambda p: (int((p[1] - TOP) / S), int((p[0] - BX) / S))
    def house(a, e): u, v = Q((a, e)); d.polygon([(u - 9, v), (u - 9, v - 8), (u, v - 16), (u + 9, v - 8), (u + 9, v)], fill=(176, 84, 56, 255), outline=(60, 35, 20, 255))
    for p, m in ((KORNAU, 15), (MINE, 15), (ALP, 11)):
        for _ in range(m):
            for _ in range(40):
                h = p[0] + r.normal(0, 38), p[1] + r.normal(0, 30)
                if not wet[at(h)] and tilt[at(h)] < .35: house(*h); break
    def tag(p, s, size=46, new=True, dy=-46):
        u, v = Q(p); v += dy; bb = d.textbbox((u, v), s, font=font(size), anchor="mm"); k = max(0, 14 - bb[0]) - max(0, bb[2] - 2066); u += k; v = max(v, 34); bb = d.textbbox((u, v), s, font=font(size), anchor="mm")
        d.rounded_rectangle((bb[0] - 10, bb[1] - 5, bb[2] + 10, bb[3] + 5), 10, fill=(250, 240, 212, 232 if new else 180), outline=(110, 60, 30, 255 if new else 120), width=2); d.text((u, v), s, font=font(size), anchor="mm", fill=(70, 30, 15) if new else (92, 76, 56))
    for p, s in ((KORNAU, "밀밭 마을"), ((1243, -254), "아우렌 다리"), (INN, "길가 여관"), ((1990, -285), "동쪽 관문"), (ABBEY, "수도원"), (SHEPHERD, "양치기의 오두막"), (QUARRY, "채석장"), ((330, 60), "처음 벌판")): tag(p, s, 38, False)
    for p in list(SPOT.values()) + [(1180, -1230)]: u, v = Q(p); d.ellipse((u - 9, v - 9, u + 9, v + 9), fill=(170, 40, 30, 255), outline=(255, 240, 210, 255), width=2)
    names = dict(falls="3 큰 폭포", silver="5 버려진 은광", fort="6 무너진 산성", stones="7 선돌 언덕", wolf="8 늑대 골짜기", ibex="9 산양 바위", tower="10 외딴 탑", sway="11 흔들다리", kpass="12 카르둔으로 가는 고개")
    for k, s in names.items(): tag(SPOT[k], s, dy={"falls": 44, "sway": -44}.get(k, -42))
    tag(MINE, "1 광산 마을", dy=-84); tag(ALP, "2 구름 목장 마을", dy=-84); tag((1180, -1230), "4 하늘 호수", dy=-44)
    for q in range(0, 2080, 30): d.line((q, BZ - TOP, q + 12, BZ - TOP), fill=(150, 40, 30, 170), width=3)
    tag((190, BZ + 40), "점선 위가 새 땅", 38, dy=0)
    im.resize((1664, int((300 - TOP) * .8)), Image.LANCZOS).save(to, quality=91); new = Z < BZ
    print("높이", H[new].min().round(), np.percentile(H[new], [10, 50, 90]).round(), H[new].max().round(), "숲", F[new].mean().round(2), "눈", (snow[new] > .5).mean().round(2), "가파름", (tilt[new] > .8).mean().round(2)); [print(k, H[at(p)].round(), tilt[at(p)].round(2)) for k, p in list(SPOT.items()) + [("mine", MINE), ("alp", ALP)]]


main(sys.argv[1])
