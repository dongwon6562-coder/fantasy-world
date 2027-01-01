"""수첩의 나라 지도: 아우렌펠트 전체(25 x 22km)를 한 장에 그린 종이. 가까이서 보는 종이들 밑에 깔린다.
/root/gv/bin/python art/notebook/chart_country.py <나라의 칸 폴더> <지은 땅의 원본 폴더>
1픽셀이 8m이고, 다른 종이처럼 52도로 기울여 내려다본다(chart.gd의 spot과 같은 식)."""
import sys, os, json, numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + "/../plan")
import aurenfeld_land as A, base as B
M, TILT = 8., np.radians(52); rng = np.random.default_rng(7)
CELLS, WAS = sys.argv[1:3]
base = json.load(open(CELLS + "/base.json")); CX, CZ = base["cells"]; X0, Z0 = base["x"], base["z"]; W, D = CX * 128, CZ * 128


def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def noise(h, w, s, k=4):
    out = np.zeros((h, w), np.float32)
    for i in range(k): n = rng.normal(size=(int(h / s * 2 ** i) + 3, int(w / s * 2 ** i) + 3)).astype(np.float32); out += cv2.resize(n, (w, h), interpolation=cv2.INTER_CUBIC) * .55 ** i
    return out / out.std()


# 땅의 높이와 숲, 밭
f = dict(np.load(f"{B.OUT}/aurenfeld.npz")); z, x = np.mgrid[0:D, 0:W].astype(np.float32); wx, wz = X0 + x * M, Z0 + z * M
at = [(wz - B.Z0 * 1000) / 16, (wx - B.X0 * 1000) / 16]; g = lambda k, o=1: nd.map_coordinates(f[k].astype(np.float32), at, order=o, mode="nearest")
H, sea, nat, lake = g("H"), g("sea"), g("nat"), g("lake") > .5
wood, crop = np.zeros((D, W), np.float32), np.zeros((D, W), np.float32)
for j in range(CZ):
    for i in range(CX):
        p = f"{CELLS}/{i}_{j}.bin"
        if not os.path.exists(p): continue
        b = open(p, "rb").read(); m = np.frombuffer(b, np.uint8, 262144, 131072).reshape(256, 256, 4); c = np.frombuffer(b, np.uint8, 262144, 131072 + 262144).reshape(256, 256, 4); s = np.s_[j * 128:j * 128 + 128, i * 128:i * 128 + 128]; wood[s] = m[::2, ::2, 0] / 255.; crop[s] = c[::2, ::2, 3] / 255.
Image.MAX_IMAGE_PIXELS = None; cover = np.asarray(Image.open(WAS + "/cover.png").convert("RGB"))[::8, ::8, 0] / 255.; a = (wx >= 64) & (wx < 2144) & (wz >= -1810) & (wz < 4222); k = np.clip((wz - -1810) / 6032 * cover.shape[0], 0, cover.shape[0] - 1).astype(int), np.clip((wx - 64) / 2080 * cover.shape[1], 0, cover.shape[1] - 1).astype(int); wood = np.where(a, np.maximum(wood, cover[k]), wood)
out_ = smooth(.0, -.35, nat)                                   # 나라 밖은 흐린 종이로 남긴다
gx, gz = np.gradient(nd.gaussian_filter(H, 1.2), M)[::-1]; steep = np.hypot(gx, gz)

# 기울여 본 종이로 옮긴다. 북쪽부터 그려서 앞의 산이 뒤를 가린다
RISE = np.cos(TILT) * 1.5; TOP = int(700 * RISE / M) + 8; PH = int(D * np.sin(TILT)) + TOP + 30
from numba import njit


@njit(cache=True)
def lean(H, ph, top, s, c, m):
    d, w = H.shape; who = -np.ones((ph, w), np.int32)
    for i in range(w):
        last = -1
        for j in range(d):
            y = int(top + j * s - (H[j, i] + 30) * c / m)
            if y < 0: continue
            a = y if last < 0 else min(last + 1, y)
            for q in range(a, min(y + 1, ph)): who[q, i] = j
            last = y
    return who


who = lean(H.astype(np.float64), PH, TOP, np.sin(TILT), RISE, M); ok = who >= 0; row = np.where(ok, who, 0); col = np.tile(np.arange(W), (PH, 1)); take = lambda q: np.where(ok, q[row, col], 0)
spot = lambda px, pz: np.stack([(px - X0) / M, TOP + (pz - Z0) / M * np.sin(TILT) - (nd.map_coordinates(H, [(np.asarray(pz) - Z0) / M, (np.asarray(px) - X0) / M], order=1, mode="nearest") + 30) * RISE / M], -1)
paper = np.array([219, 199, 153.]) + noise(PH, W, 420)[..., None] * [5, 6, 8] + noise(PH, W, 9, 2)[..., None] * 2.2; img = paper.copy()
ink = lambda mask, color, p=1.: img.__setitem__(slice(None), img * (1 - (np.clip(mask, 0, 1) * p)[..., None]) + np.array(color, float) * (np.clip(mask, 0, 1) * p)[..., None])
inside = take(1 - out_); wild = 1 + .22 * noise(PH, W, 26)
ink(take(smooth(.2, .8, crop)) * inside * wild, (214, 170, 84), .62)
high = take(smooth(230, 420, H)); ink(high, (238, 234, 224), .75)
shade = take(np.clip(gx * .75 + gz * .35, 0, 1.2)); hatch = .72 + .5 * np.sin((col * .9 + np.arange(PH)[:, None] * .5) + 1.5 * noise(PH, W, 40)); ink(smooth(.05, .75, shade) * hatch, (96, 72, 48), .62)
ink(take(smooth(.45, 1.2, steep)), (120, 96, 70), .35); ink(take(smooth(.35, .8, wood)) * inside * wild, (150, 156, 92), .5)
water = take(np.where((sea < 0) | lake, 1., 0)); water = nd.gaussian_filter(water, .7); ink(water, (132, 168, 164), .92); edge = np.clip(nd.gaussian_filter(water, 1.) * (1 - nd.gaussian_filter(water, 1.)) * 4, 0, 1); ink(edge ** 2, (70, 72, 62), .8)
for w_ in (9, 18): ink(np.exp(-((nd.distance_transform_edt(water > .5) - w_) / 1.0) ** 2) * (water > .5), (96, 134, 134), .5)

# 강과 길
B.A.settle(); B.G["f"] = f; S = 4; small = img.astype(np.float32)


def draw(l, color, wide, p=1., dash=None):
    global img
    q = spot(l[:, 0], l[:, 1]); q = np.stack([nd.gaussian_filter1d(q[:, i], 2) for i in (0, 1)], -1) if len(q) > 8 else q; c = np.zeros((PH, W), np.uint8); parts = [q] if not dash else [q[i:i + dash[0]] for i in range(0, len(q), sum(dash))]
    for r in parts:
        if len(r) > 1: cv2.polylines(c, [np.round(r * 16).astype(np.int32).reshape(-1, 1, 2)], False, 255, max(1, int(round(wide))), cv2.LINE_AA, 4)
    lo, hi = np.maximum(q.min(0).astype(int) - 20, 0), q.max(0).astype(int) + 20; s = np.s_[lo[1]:hi[1], lo[0]:hi[0]]; k = c[s][..., None] / 255. * p; img[s] = img[s] * (1 - k) + np.array(color, float) * k


big = [B.A.curve([p[:2] for p in l], 4.) for l in (A.BIG, A.AUREN, A.F.REED)]; rivers = [(l[::4], float(np.median(l[:, 3]))) for l in B.rivers()] + [(l[::4], 24.) for l in big]
def dry(l):        # 바다로 들어간 물줄기는 물가에서 끊는다
    i = np.clip(((l[:, :2] - [X0, Z0]) / M).astype(int), 0, [sea.shape[1] - 1, sea.shape[0] - 1]); out = np.flatnonzero(sea[i[:, 1], i[:, 0]] < -.02)
    return l[:out[0] + 1] if len(out) else l
rivers = [(dry(l), h) for l, h in rivers]; rivers = [(l, h) for l, h in rivers if len(l) > 1]
for l, h in rivers: draw(l, (74, 82, 76), max(2, h * 2 / M + 2), .75 if h > 4 else .45)
for l, h in rivers: draw(l, (132, 168, 164), max(1, h * 2 / M), 1.)
d = np.load(f"{B.OUT}/ways.npz"); p, c = d["p"], 0
for n in d["n"]:
    l = p[c:c + n:3]; c += n
    if len(l) > 3: draw(l, (236, 218, 176), 3 if l[0, 3] > 2 else 2, .8); draw(l, (168, 106, 58), 2 if l[0, 3] > 2 else 1, .9, (5, 2))
for v in d["bridges"]: u = np.array([np.cos(v[3]), np.sin(v[3])]) * (v[4] / 2 + 10); draw(np.stack([v[:2] - u, v[:2] + u]), (84, 62, 44), 3)

# 나무: 숲에는 작은 나무 그림을 촘촘히 찍는다
glyph = Image.new("L", (W, PH)); leaf = Image.new("L", (W, PH)); dg, dl = ImageDraw.Draw(glyph), ImageDraw.Draw(leaf); near = nd.gaussian_filter(np.where((sea < .03) | lake, 1., 0), 2); t = []
for l, h in rivers: cv2.polylines(near, [np.round((l[:, :2] - [X0, Z0]) / M).astype(np.int32).reshape(-1, 1, 2)], False, 1., int(h * 2 / M + 4))
c = 0
for n in d["n"]: l = p[c:c + n]; c += n; cv2.polylines(near, [np.round((l[:, :2] - [X0, Z0]) / M).astype(np.int32).reshape(-1, 1, 2)], False, 1., 4)
for j in range(0, D, 11):
    for i in range(0, W, 9):
        a, b = min(j + rng.integers(0, 10), D - 1), min(i + rng.integers(0, 8), W - 1)
        if wood[a, b] > .42 and near[a, b] < .2 and out_[a, b] < .5 and H[a, b] < 330 or rng.random() < .004 and near[a, b] < .1 and out_[a, b] < .3 and crop[a, b] < .2: t.append((a, b))
for a, b in t:
    y = TOP + a * np.sin(TILT) - (H[a, b] + 30) * RISE / M; r = rng.uniform(2.6, 3.8)
    if not 0 <= int(y) < PH or abs(who[int(y), b] - a) > 6: continue
    if rng.random() < smooth(40, 200, H[a, b]) * .8 + .15: q = [(b, y - 2.6 * r), (b - r * .85, y), (b + r * .85, y)]; dl.polygon(q, fill=255); dg.line(q + q[:1], fill=190)
    else: q = (b - r, y - 2 * r, b + r, y); dl.ellipse(q, fill=255); dg.arc(q, -60, 200, fill=190)
    dg.line([(b, y), (b, y + 1.6)], fill=220)
ink(np.asarray(leaf) / 255., (134, 142, 78), .8); ink(np.asarray(glyph) / 255., (62, 54, 36), .75)

# 나라의 경계와 고장의 이름
e = take(np.exp(-(nat / .05) ** 2) * (sea > 0)); ink(e * (np.sin((col + np.arange(PH)[:, None]) * .35) > -.2), (150, 70, 48), .6); ink(1 - inside * ok - water * (1 - inside), paper.mean((0, 1)), .55)
pic = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)); dr = ImageDraw.Draw(pic); font = ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", 58)
for key, v in A.LANDS.items():
    name = key if isinstance(key, str) else v[0]
    if name in ("나루", "들", "강가", "영주"): continue
    q = np.mean(v[1], 0) * 1000 - [10, 148]; u = spot(q[:1], q[1:2])[0]; dr.text(tuple(u), name, font=font, fill=(64, 40, 26), anchor="mm", stroke_width=5, stroke_fill=(232, 217, 180))
pic = pic.crop((0, 0, W, int(TOP + (D - 6) * np.sin(TILT)))); pic.save(HERE + "/../../game/notebook/chart_country.webp", quality=88, method=6); print("종이", pic.size, "위쪽 여백", TOP, "나무", len(t), "원점", X0, Z0, "M", M, "RISE", RISE)
