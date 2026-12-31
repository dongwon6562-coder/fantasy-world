"""남쪽 땅의 배치 초안. gv python south_concept.py <그림을 둘 곳>
산등성이와 큰 강만 정하고, 골짜기와 개울은 물이 오래 흐른 만큼 땅을 깎아서 얻는다. 숲, 밭, 포도밭, 길은 그 비탈과 물길을 따라 놓인다."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE + "/../mountain"]
os.environ.setdefault("OUT_DIR", "/root/build")
from region import *          # noqa: F403
import relief as R
from numba import njit
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from skimage.graph import route_through_array
from PIL import Image, ImageDraw, ImageFont

C, MX, S = 8, 240, 2          # 깎는 격자, 바깥 여유, 그리는 격자
b = np.load(f"{OUT}/broad.npz"); fl = np.load(f"{OUT}/fields.npz")
RIV = [(1190, 210), (1176, 290), (1142, 352), (1160, 418), (1118, 476), (1070, 520), (1040, 572)]
OUTF = [(960, 724), (928, 776), (952, 838), (1012, 880), (1022, 948), (968, 1006), (912, 1058), (926, 1130), (978, 1190), (964, 1260), (930, 1330), (938, 1420), (920, 1550)]
LAKE = [(1040, 560, 74), (985, 610, 104), (925, 650, 92), (1000, 680, 66), (880, 700, 52), (1075, 612, 50)]
ISLE = (1002, 622)
A, B = (786, 640), (1520, 706)          # 호숫가 마을, 포도 언덕 마을
SPOT = dict(deer=(392, 560), boar=(1836, 560), char=(560, 800), cave=(330, 960), tomb=(1930, 940), mill=(1000, 884), spring=(1720, 1130), bandit=(1290, 1110), gate=(790, 1296))


@njit(cache=True)
def carve(h, up, fixed, k, steps, dt, dx, m, soft):
    n, w = h.shape; N = n * w; H = h.copy().ravel(); U = up.ravel(); F = fixed.ravel()
    rec = np.arange(N); dist = np.ones(N); area = np.ones(N)
    for it in range(steps):
        # 고인 데가 없게 낮은 데부터 채우며 흐르는 쪽을 정한다
        done = np.zeros(N, np.uint8); order = np.empty(N, np.int64); cnt = 0; heap = [(0.0, np.int64(-1))]
        for i in range(N):
            if F[i]:
                heap_push(heap, (H[i], np.int64(i))); done[i] = 1; rec[i] = i
        while len(heap) > 1:
            v, i = heap_pop(heap); order[cnt] = i; cnt += 1; r, c = i // w, i % w
            for a in range(-1, 2):
                for d in range(-1, 2):
                    y, x = r + a, c + d
                    if (a or d) and 0 <= y < n and 0 <= x < w:
                        j = y * w + x
                        if not done[j]:
                            done[j] = 1; rec[j] = i; dist[j] = dx * (1.41421 if a and d else 1.0); H[j] = max(H[j], v + 1e-3); heap_push(heap, (H[j], np.int64(j)))
        area[:] = dx * dx
        for q in range(cnt - 1, -1, -1):
            i = order[q]
            if rec[i] != i: area[rec[i]] += area[i]
        for q in range(cnt):
            i = order[q]
            if not F[i]:
                g = k * area[i] ** m * dt / dist[i]
                H[i] = (H[i] + U[i] * dt + g * H[rec[i]]) / (1 + g)
        G = H.reshape(n, w).copy()
        for r in range(1, n - 1):
            for c in range(1, w - 1):
                i = r * w + c
                if not F[i]: H[i] += soft * (G[r - 1, c] + G[r + 1, c] + G[r, c - 1] + G[r, c + 1] - 4 * G[r, c])
    return H.reshape(n, w), area.reshape(n, w)


@njit(cache=True)
def heap_push(h, v):
    h.append(v); i = len(h) - 1
    while i > 1 and h[i // 2][0] > h[i][0]:
        h[i // 2], h[i] = h[i], h[i // 2]; i //= 2


@njit(cache=True)
def heap_pop(h):
    top = h[1]; last = h.pop()
    if len(h) > 1:
        h[1] = last; i = 1; n = len(h)
        while 2 * i < n:
            j = 2 * i
            if j + 1 < n and h[j + 1][0] < h[j][0]: j += 1
            if h[i][0] <= h[j][0]: break
            h[i], h[j] = h[j], h[i]; i = j
    return top


def far(l, x, z): return cKDTree(curve(l, 2.)).query(np.stack([np.ravel(x), np.ravel(z)], -1))[0].reshape(np.shape(x))
def bell(d, r): return np.exp(-(d / r) ** 2)


def shape():
    x, z = np.meshgrid(np.arange(BX - MX, BX + BW + MX + 1, C, float), np.arange(270, 1310 + MX + 1, C, float))
    n = fbm(x * .004, z * .004, 711, 4); wx, wz = x + 90 * n, z + 90 * fbm(x * .004, z * .004, 712, 4)
    # 솟는 정도: 서쪽의 숲 산줄기, 남쪽의 높은 고개, 포도 언덕의 긴 등성이, 동쪽 끝의 산
    west = bell(far([(60, 330), (190, 480), (240, 680), (200, 880), (330, 1060), (480, 1190), (640, 1290)], wx, wz), 170)
    south = bell(far([(640, 1290), (900, 1420), (1180, 1250), (1420, 1220), (1660, 1290), (1900, 1220), (2160, 1130)], wx, wz), 150)
    vine = bell(far([(1330, 400), (1420, 520), (1450, 660), (1560, 800), (1610, 930), (1560, 1080), (1480, 1200)], wx, wz), 120)
    east = bell(np.maximum(2150 - wx, 0), 250)
    up = (.22 + .16 * n + .85 * west + .80 * south + .50 * vine + 1.15 * east) * (.25 + .08 * fbm(x * .016, z * .016, 713, 3))
    lake = np.min([np.hypot(x - a, z - c) - r for a, c, r in LAKE], 0) + 30 * fbm(x * .011, z * .011, 706, 3)
    run = curve(OUTF, 2.); t = cKDTree(run).query(np.stack([x.ravel(), z.ravel()], -1)); d2, i2 = [q.reshape(x.shape) for q in t]
    H = 3 + 30 * up; fixed = np.zeros(x.shape, np.uint8)
    m = far(RIV, x, z) < C * .8; H[m] = -1.2; fixed[m] = 1
    m = d2 < C * .8; H[m] = -1.6 - 2.2 * i2[m] / len(run); fixed[m] = 1
    m = lake < 0; H[m] = -1.6; fixed[m] = 1
    # 북쪽은 지금 땅의 끝에 그대로 이어진다
    top = np.interp(x[0], BX + np.arange(2081), nd.gaussian_filter1d(b["H"][-1].astype(float), 6)); H[0] = np.maximum(top, -1.2); fixed[0] = 1
    H, area = carve(H, up, fixed, .0030, 160, 1.0, float(C), .5, .035)
    return x, z, H, area, lake


def main(to):
    x8, z8, H8, area, lake8 = shape()
    print("높이", H8.min().round(1), H8.max().round(1))
    gx, zs = BX + np.arange(0, 2081, S), np.arange(270 + S, 1311, S); x, z = np.meshgrid(gx, zs.astype(float))
    pick = lambda A, o=3: nd.map_coordinates(A, [(z - 270) / C, (x - x8[0, 0]) / C], order=o, mode="nearest")
    H = pick(H8); mid, low = fbm(x * .02, z * .02, 702, 3), fbm(x * .06, z * .06, 703, 2)
    away = np.minimum(far(RIV, x, z), far(OUTF, x, z)); lake = pick(lake8)
    rise = smooth(4, 40, np.minimum(away, np.maximum(lake, 0)))
    H = H + (2.4 * mid + 3.0 * fbm(x * .010, z * .010, 714, 3) + .5 * low) * rise * smooth(0, 60, z - 270)
    R.rain(H, 60000, 9); H = nd.gaussian_filter(H, .7)
    # 개울: 물이 모이는 줄
    creek = np.zeros(x.shape, bool); w8 = x8.shape[1]; pts = []
    for r, c in zip(*np.where((area > 26000) & (lake8 > 0))):
        best = None
        for a in (-1, 0, 1):
            for d in (-1, 0, 1):
                y, q = r + a, c + d
                if (a or d) and 0 <= y < H8.shape[0] and 0 <= q < w8 and area[y, q] > area[r, c] and H8[y, q] <= H8[r, c] + .01 and (best is None or area[y, q] < area[best]): best = (y, q)
        if best: pts.append(((r, c), best))
    nxt = dict(pts); heads = [k for k in nxt if k not in set(nxt.values())]; creeks = []; seen = set()
    for h in sorted(heads, key=lambda k: -H8[k]):
        q = [h]
        while q[-1] in nxt and q[-1] not in seen: seen.add(q[-1]); q.append(nxt[q[-1]])
        if len(q) < 9: continue
        a = np.array(q); xy = np.stack([x8[a[:, 0], a[:, 1]], z8[a[:, 0], a[:, 1]]], -1); m = nd.gaussian_filter1d(xy, 2.6, axis=0, mode="nearest"); m[0], m[-1] = xy[0], xy[-1]; t_ = np.arange(len(m)) * .9
        m += np.stack([np.sin(t_ + a[0, 0]), np.cos(t_ * .8 + a[0, 1])], -1) * 2.6 * np.minimum(1, np.minimum(np.arange(len(m)), np.arange(len(m))[::-1]) / 4)[:, None]; creeks.append((nd.gaussian_filter1d(np.repeat(m, 3, 0), 2, axis=0, mode="nearest"), area[a[:, 0], a[:, 1]]))
    slope = np.hypot(*np.gradient(nd.gaussian_filter(H, 4), S)); face = np.gradient(nd.gaussian_filter(H, 8), S)[0]          # face<0: 남쪽으로 기운 비탈
    wet = (away < 9.5) | (lake < 0); wet &= np.hypot(x - ISLE[0], z - ISLE[1]) > 24 + 6 * mid
    stream8 = nd.distance_transform_edt(~((area > 26000))) * C; near_creek = pick(stream8, 1)
    hum0 = fbm(x * .02, z * .02, 715, 3) * 3
    # 길: 비탈과 물을 피해 가장 덜 힘든 데로
    cost = 1 + .9 * np.abs(hum0) + (slope * 9) ** 2 + 60 * wet + 1.5 * (near_creek < 8) + 2 * (np.minimum(away, lake) < 26); used = np.ones(x.shape)
    P = lambda p: (int(np.clip((p[1] - zs[0]) / S, 0, len(zs) - 1)), int(np.clip((p[0] - BX) / S, 0, 1040)))
    roads = []
    def walk(*stops, wide=2.4):
        line = []
        for a, c in zip(stops, stops[1:]):
            path, _ = route_through_array(cost * used, P(a), P(c), fully_connected=True, geometric=True); path = np.array(path); line.append(path); used[path[:, 0], path[:, 1]] = .35
        q = np.concatenate(line); q = nd.gaussian_filter1d(q.astype(float), 9, axis=0, mode="nearest"); roads.append((np.stack([gx[0] + q[:, 1] * S, zs[0] + q[:, 0] * S], -1), wide))
    walk((1010, 272), A, (850, 800), (936, 800), (1200, 830), B); walk((1620, 272), (1570, 480), B); walk((850, 800), (820, 1040), SPOT["gate"])
    walk((800, 430), SPOT["deer"], wide=1.3); walk(A, SPOT["char"], SPOT["cave"], wide=1.3); walk((1570, 480), SPOT["boar"], wide=1.3); walk(B, (1740, 860), SPOT["tomb"], wide=1.3); walk((1740, 860), SPOT["spring"], wide=1.3); walk((1200, 830), SPOT["bandit"], wide=1.3)
    way = cKDTree(np.concatenate([r for r, _ in roads])).query(np.stack([x.ravel(), z.ravel()], -1))[0].reshape(x.shape)
    # 숲: 가파른 데, 높은 데, 물가. 지금 땅의 숲은 경계를 넘어 이어진다
    xt, zt = np.meshgrid(gx, np.arange(BZ, 271, S).astype(float)); o = old_share(xt, zt); wt = groves(xt, zt) * open_(xt, zt) * (1 - (o > .5)) + woods(xt, zt) * (o > .5)
    reach = nd.map_coordinates(nd.gaussian_filter1d(wt[-1].astype(float), 5), [((x + 60 * mid) - BX) / S], order=1, mode="nearest") * smooth(210, 60, z - 270 + 110 * mid)
    home = np.minimum(np.hypot(x - A[0], z - A[1]) / 1.0, np.hypot(x - B[0], z - B[1])); hum = fbm(x * .009, z * .009, 709, 4)
    tree = 1.25 * smooth(.14, .42, slope) + .70 * smooth(18, 46, H) + .5 * smooth(26, 8, near_creek) * smooth(4, 12, near_creek + 6) + 1.15 * hum - .12 - .75 * smooth(420, 160, home + 80 * mid)
    tree += .75 * smooth(600, 420, x + 130 * hum) + .55 * smooth(1690, 1830, x + 130 * hum) + .45 * smooth(1000, 1160, z + 140 * hum)
    tree = np.maximum(tree, reach); tree = np.where((way < 6) | (home < 78 + 20 * mid) | wet, 0, tree); W = nd.gaussian_filter((tree > .55).astype(float), 5) > .55
    # 밭과 포도밭: 등고선을 따라 난 칸을 통째로 쓰거나 버린다
    turn = .5 + 1.1 * fbm(x * .0022, z * .0022, 716, 2); x_, z_ = x + 26 * hum + 9 * mid, z + 26 * fbm(x * .009, z * .009, 717, 3) + 7 * low
    ux, uz = (x_ * np.cos(.45) + z_ * np.sin(.45)) * .56, (-x_ * np.sin(.45) + z_ * np.cos(.45)) * 1.25
    g = np.random.default_rng(5); sd = np.stack([g.uniform(ux.min(), ux.max(), 1500), g.uniform(uz.min(), uz.max(), 1500)], -1)
    for _ in range(1):
        q = np.stack([ux[::4, ::4].ravel(), uz[::4, ::4].ravel()], -1); i = cKDTree(sd).query(q)[1]; k = np.bincount(i, minlength=len(sd)); sd = np.where(k[:, None] > 0, np.stack([np.bincount(i, q[:, j], len(sd)) for j in (0, 1)], -1) / np.maximum(k, 1)[:, None], sd)
    dd, i = cKDTree(sd).query(np.stack([ux.ravel(), uz.ravel()], -1), k=2); cell = i[:, 0].reshape(x.shape); hedge = ((dd[:, 1] - dd[:, 0]) < 3.2).reshape(x.shape)
    mean = lambda A: (np.bincount(cell.ravel(), A.ravel().astype(float), len(sd)) / np.maximum(np.bincount(cell.ravel(), minlength=len(sd)), 1))[cell]
    farm = (mean(slope) < .13) & (mean(W) < .4) & (mean(np.hypot(x - A[0], z - A[1])) + 110 * mean(hum) * 2 < 370) & ~W & ~wet & (np.minimum(away, lake) > 16) & (way > 5) & (np.hypot(x - A[0], z - A[1]) > 74)
    farm |= (mean(slope) < .12) & (mean(W) < .3) & (mean(z) < 400) & (mean(x) > 640) & (mean(x) < 1130) & ~W & ~wet & (np.minimum(away, lake) > 16) & (way > 5)
    vine = (mean(slope) > .06) & (mean(slope) < .36) & (mean(face) < .08) & (mean(np.hypot(x - B[0], z - B[1])) + 260 * mean(hum) < 285) & (mean(W) < .5) & ~W & ~wet & (way > 5) & (np.hypot(x - B[0], z - B[1]) > 66) & ~farm
    # ---- 그림
    ft = (fl["room"] > .5)[:521 * 2 - 1:S, ::S][:xt.shape[0]]
    HH = np.concatenate([b["H"][::S, ::S], H]); X, Z = np.concatenate([xt, x]), np.concatenate([zt, z]); pad = lambda A, v=0: np.concatenate([np.full(xt.shape, v, A.dtype), A])
    lt = b["level"][::S, ::S]; WAT = np.concatenate([nd.binary_closing(~np.isnan(lt) & (b["H"][::S, ::S] < np.nan_to_num(lt)), iterations=2), wet]); FOR = np.concatenate([wt > .4, W]); FLD = np.concatenate([ft, farm]); VIN = pad(vine); NEAR = np.concatenate([b["near"][::S, ::S], way - 2.4])
    s1, s2 = np.gradient(nd.gaussian_filter(HH, 1.1), S), np.gradient(nd.gaussian_filter(HH, 7), S)
    sh = np.clip(1 - (s1[0] + s1[1]) * .55 - (s2[0] + s2[1]) * .75, .50, 1.28)[..., None]; hi = smooth(40, 95, HH)[..., None]
    c = np.array([205, 196, 142.]) * (1 - hi) + np.array([188, 172, 140.]) * hi; tone = ((np.sin(np.concatenate([np.floor(xt / 70) * 7 + np.floor(zt / 60) * 3, cell]) * 12.9) * 43758) % 1)[..., None]
    c = np.where(FLD[..., None], np.array([214, 188, 108]) * (1 - tone) + np.array([176, 178, 104]) * tone, c)
    rows_ = ((HH * 2.2) % 1 < .45)[..., None]; c = np.where(VIN[..., None], np.where(rows_, [112, 116, 62], [186, 160, 108]), c); c = np.where((pad(hedge & (farm | vine)))[..., None], [120, 124, 74], c)
    spk = np.random.default_rng(1).random(HH.shape); spk = nd.gaussian_filter(spk, .8); spk = (spk - spk.mean()) / spk.std()
    c = np.where(FOR[..., None], np.array([92, 112, 66]) * (1 + .13 * spk[..., None]), c); rock = np.hypot(*s1) > .85; c = np.where(rock[..., None], [150, 138, 120], c)
    c = c * sh; c = np.where(WAT[..., None], [96, 138, 156], c); c = np.where((nd.binary_dilation(WAT, iterations=1) & ~WAT)[..., None], [72, 88, 84], c)
    im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize((2080, 2080), Image.LANCZOS); d = ImageDraw.Draw(im, "RGBA"); K = 1.0; Q = lambda p: ((p[0] - BX) * K, (p[1] - BZ) * K)
    for m, ar in creeks:
        for k in range(len(m) - 1):
            if m[k][1] > 274: d.line([Q(m[k]), Q(m[k + 1])], fill=(92, 134, 152, 255), width=int(np.clip(1.0 + (ar[k // 3] / 26000) ** .5, 2, 7)))
    old = b["near"] < 0; o_ = Image.fromarray((np.where(old, 255, 0)).astype(np.uint8)); im.paste((146, 92, 50), (0, 0), o_)
    for r, wd in roads: d.line([Q(p) for p in r], fill=(110, 66, 34, 255), width=int(wd * 2 + 3), joint="curve"); d.line([Q(p) for p in r], fill=(190, 140, 88, 255), width=int(wd * 2), joint="curve")
    font = lambda s: ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", s); g = np.random.default_rng(4)
    def house(a, e):
        u, v = Q((a, e)); d.polygon([(u - 9, v), (u - 9, v - 8), (u, v - 16), (u + 9, v - 8), (u + 9, v)], fill=(176, 84, 56, 255), outline=(60, 35, 20, 255))
    for p, bad in ((KORNAU, 0), (A, 1), (B, 1)):
        for _ in range(15):
            for _ in range(30):
                h = p[0] + g.normal(0, 38), p[1] + g.normal(0, 30)
                if not bad or (H[P(h)] > .2 and not wet[P(h)] and slope[P(h)] < .3): house(*h); break
    def tag(p, s, size=46, new=True, dy=-46):
        u, v = Q(p); v += dy; bb = d.textbbox((u, v), s, font=font(size), anchor="mm"); d.rounded_rectangle((bb[0] - 10, bb[1] - 5, bb[2] + 10, bb[3] + 5), 10, fill=(250, 240, 212, 232 if new else 180), outline=(110, 60, 30, 255 if new else 120), width=2); d.text((u, v), s, font=font(size), anchor="mm", fill=(70, 30, 15) if new else (92, 76, 56))
    for p, s in ((KORNAU, "밀밭 마을"), ((1243, -254), "아우렌 다리"), (INN, "길가 여관"), ((1990, -285), "동쪽 관문"), (ABBEY, "수도원"), (MARSH, "안개 늪"), ((330, 20), "처음 벌판")): tag(p, s, 38, False)
    names = dict(deer="5 사슴 숲", boar="6 멧돼지 골짜기", char="8 숯 굽는 집", cave="3 물에 잠긴 동굴", tomb="4 옛 무덤 굴", mill="9 물레방앗간", spring="10 더운 샘", bandit="11 산적의 망대", gate="12 벨마레로 가는 고개")
    for k, p in list(SPOT.items()) + [("isle", ISLE)]: u, v = Q(p); d.ellipse((u - 9, v - 9, u + 9, v + 9), fill=(170, 40, 30, 255), outline=(255, 240, 210, 255), width=2)
    for k, s in names.items(): tag(SPOT[k], s, dy=-40 if k != "mill" else 40)
    tag(A, "1 호숫가 마을", dy=-86); tag(B, "2 포도 언덕 마을", dy=-86); tag(ISLE, "7 섬의 예배당", dy=42)
    for q in range(0, 2080, 30): d.line((q, 1040, q + 12, 1040), fill=(150, 40, 30, 150), width=3)
    tag((190, 270), "점선 아래가 새 땅", 38)
    im.resize((1664, 1664), Image.LANCZOS).save(to, quality=91); np.savez_compressed("/root/work/south/plan.npz", H=H, W=W, wet=wet, way=way); print("개울", len(creeks), "숲", W.mean().round(2), "밭", farm.mean().round(2), "포도", vine.mean().round(2))


main(sys.argv[1])
