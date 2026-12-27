"""옮긴 피부 사진으로 색, 요철, 거칠기 그림을 만든다.

python skin_maps.py <body.npz> <uv.npz> <MakeHuman 풀어 둔 곳> <출력 폴더> <head|arms> [baker|neighbor|innkeeper|주민.json]
"""
import json
import sys
import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, map_coordinates

d, U, root, out, part = np.load(sys.argv[1]), np.load(sys.argv[2]), sys.argv[3], sys.argv[4], sys.argv[5]
who = sys.argv[6] if len(sys.argv) > 6 else "baker"
S1, S2 = "makehuman_system_assets/skins/", "skins02/skins/"
# [바탕 피부, 나이 든 피부, 나이 든 피부를 섞는 정도, 붉은 기]
KINDS = {
    "baker": (S1 + "middleage_caucasian_male/middleage_lightskinned_male_diffuse.png", S2 + "onlytheghosts_old_eurasian_male/old_eurasian_male_diffuse.png", 1.0, 1.0),
    "neighbor": (S1 + "middleage_caucasian_female/middleage_lightskinned_female_diffuse.png", S1 + "old_caucasian_female/old_lightskinned_female_diffuse.png", .26, .62),
    "innkeeper": (S1 + "old_caucasian_male/old_lightskinned_male_diffuse.png", S2 + "onlytheghosts_old_eurasian_male/old_eurasian_male_diffuse.png", 1.0, .55),
    # 도구로 만드는 주민이 나눠 쓰는 살결
    "man_young": (S1 + "young_caucasian_male/young_lightskinned_male_diffuse.png", S1 + "middleage_caucasian_male/middleage_lightskinned_male_diffuse.png", .25, .7),
    "man_middle": (S1 + "middleage_caucasian_male/middleage_lightskinned_male_diffuse.png", S1 + "old_caucasian_male/old_lightskinned_male_diffuse.png", .5, .8),
    "man_old": (S1 + "old_caucasian_male/old_lightskinned_male_diffuse.png", S1 + "old_caucasian_male/old_lightskinned_male_diffuse.png", 1.0, .55),
    "woman_young": (S1 + "young_caucasian_female/young_lightskinned_female_diffuse.png", S1 + "middleage_caucasian_female/middleage_lightskinned_female_diffuse.png", .3, .5),
    "woman_middle": (S1 + "middleage_caucasian_female/middleage_lightskinned_female_diffuse.png", S1 + "old_caucasian_female/old_lightskinned_female_diffuse.png", .5, .8),
    "woman_old": (S1 + "old_caucasian_female/old_lightskinned_female_diffuse.png", S1 + "old_caucasian_female/old_lightskinned_female_diffuse.png", 1.0, .5),
    # 다른 고장에서 온 사람들
    "man_dark": (S1 + "young_african_male/young_darkskinned_male_diffuse.png", S1 + "middleage_african_male/middleage_darkskinned_male_diffuse.png", .5, .35),
    "man_dark_middle": (S1 + "middleage_african_male/middleage_darkskinned_male_diffuse.png", S1 + "old_african_male/old_darkskinned_male_diffuse.png", .5, .35),
    "woman_dark": (S1 + "middleage_african_female/middleage_darkskinned_female_diffuse.png", S1 + "old_african_female/old_darkskinned_female_diffuse.png", .35, .35),
    "woman_east": (S1 + "young_asian_female/young_lightskinned_female_diffuse3.png", S1 + "middleage_asian_female/middleage_lightskinned_female_diffuse2.png", .35, .5),
}
OWN = json.load(open(who, encoding="utf-8"))["make"]["skin"] if who.endswith(".json") else {}
MID, OLD, AGE, RED = KINDS[OWN.get("kind", who)]
RED = OWN.get("red", RED)
LADY = who == "neighbor" or OWN.get("kind", "").startswith("woman")
uv, pos = U["uv"], U["pos"].astype(float)
N = uv.shape[0]
hole = np.isnan(uv[..., 0])
idx = distance_transform_edt(hole, return_distances=False, return_indices=True)
uv = uv[idx[0], idx[1]]; pos = pos[idx[0], idx[1]]
G = lambda a, s: cv2.GaussianBlur(a, (0, 0), s * N / 2048)


def sample(p):
    im = np.asarray(Image.open(f"{root}/{p}").convert("RGB"), np.float32) / 255
    h = im.shape[0]; x, y = uv[..., 0] * h - .5, (1 - uv[..., 1]) * h - .5
    return np.stack([map_coordinates(im[..., c], [y, x], order=3, mode="nearest") for c in range(3)], -1).clip(.01, 1).astype(np.float32) ** 2.2


mid = sample(MID)
old = sample(OLD)
# 넓은 색은 중년 피부, 잔주름과 얼룩은 나이 든 피부에서 가져온다
low = G(mid, 26) * (1 - .38 * AGE) + G(old, 26) * .38 * AGE
det = np.log(old / G(old, 26)) * .85 * AGE + np.log(mid / G(mid, 26)) * (1.2 - .85 * AGE)
col = low * np.exp(det)
lum = lambda a: a @ np.array([.25, .62, .13], np.float32)
v = d["v_neutral"].astype(float); r = d["rest"].astype(float)
rng = np.random.default_rng(4)


def fbm(s, o=4, seed=0):
    g = np.random.default_rng(seed); a = np.zeros((N, N), np.float32)
    for k in range(o):
        n = max(2, int(N / (s * N / 2048) * 2 ** k)); a += cv2.resize(g.standard_normal((min(n, N), min(n, N))).astype(np.float32), (N, N), interpolation=cv2.INTER_CUBIC) / 1.8 ** k
    return a / a.std()


rough = np.full((N, N), .52, np.float32)
flush = np.zeros((N, N), np.float32)
if part == "head":
    c = lambda n: r[d["g_" + n] > .5].mean(0)
    blob = lambda p, s: np.exp(-(((pos - p) / s) ** 2).sum(-1)).astype(np.float32)
    nose = r[d["g_nose_region"] > .5]; tip = nose[np.argmax(nose[:, 2])]
    lch, rch = c("left_cheek_region"), c("right_cheek_region")
    le, re = r[d["g_left_eye"] > .5].mean(0), r[d["g_right_eye"] > .5].mean(0)
    # 화덕 앞에서 일하는 사람: 코끝과 볼, 귀가 붉다
    for e, s in ((le, 1), (re, -1)):
        flush += blob([e[0] + s * .012, e[1] - .040, tip[2] - .025], [.026, .020, .035]) * .85
    flush += blob(tip, [.017, .014, .02]) * .8 + (np.abs(pos[..., 0]) > .078).astype(np.float32) * G((np.abs(pos[..., 0]) > .078).astype(np.float32), 8) * .35
    flush *= .8 + .25 * fbm(60, 4, 1)
    fore = c("forehead_region")
    rough -= blob([0, fore[1], fore[2]], [.05, .03, .04]) * .10 + blob(tip, [.016, .03, .03]) * .14
    rough += blob([0, r[d["g_chin_region"] > .5][:, 1].min(), tip[2] - .03], [.07, .045, .06]) * .05
    # 입술은 색이 옅고 덜 마른 정도
    lips = np.zeros((N, N), np.float32)
    red = np.clip((col[..., 0] / col[..., 1] - 2.35) / .6, 0, 1); mouth = blob([0, (r[d["g_upper_lip_region"] > .5][:, 1].mean() + r[d["g_lower_lip_region"] > .5][:, 1].mean()) / 2, tip[2] - .02], [.033, .016, .04])
    lips = G(red * np.clip(mouth * 2, 0, 1), 3)
    rough -= lips * .10
else:
    flush += np.clip((lum(low).mean() - lum(low)) * 4, -.3, .5)
flush *= RED
if part == "head" and LADY:   # 사진에 남은 눈화장을 지운다
    paint = np.clip(sum(blob([e[0] + s * .002, e[1] + .017, e[2] + .012], [.024, .011, .03]) for e, s in ((le, 1), (re, -1))) * 1.3, 0, .9)[..., None]
    wide = G(low, 110); tone = wide * (lum(wide) * .93 / lum(wide))[..., None]; col = col * (1 - paint) + tone * (col / G(col, 14)) * paint
col = col * (1 + flush[..., None] * np.array([.06, -.14, -.15], np.float32))
# 얼룩, 잡티
col *= np.exp(fbm(24, 4, 2)[..., None] * np.array([.020, .032, .034], np.float32) + fbm(120, 3, 3)[..., None] * np.array([.03, .035, .05], np.float32))
sp = np.zeros((N, N), np.float32)
for _ in range(420 if part == "head" else 300):
    x, y = rng.integers(0, N, 2); cv2.circle(sp, (int(x), int(y)), 0 if rng.random() < .6 else int(1 + 2 * rng.random() ** 3 * N / 2048), float(rng.uniform(.2, .8)), -1)
sp = G(sp, 1.1); col *= np.exp(-sp[..., None] * np.array([.35, .55, .65], np.float32))
sat = lum(col)[..., None]; col = sat + (col - sat) * .93
if OWN.get("freckles") and part == "head":   # 볼과 콧등의 주근깨
    where = np.clip(sum(blob([e[0] + s * .010, e[1] - .030, tip[2] - .02], [.030, .020, .04]) for e, s in ((le, 1), (re, -1))) + blob([0, e[1] - .02, tip[2]], [.02, .02, .03]), 0, 1); dots = np.zeros((N, N), np.float32)
    for x, y in rng.integers(0, N, (26000, 2)):
        if rng.random() < where[y, x] * .5: cv2.circle(dots, (int(x), int(y)), int(rng.integers(1, 4) * N / 2048), float(rng.uniform(.2, .9)), -1)
    col *= np.exp(-G(dots, 1.4)[..., None] * np.array([.22, .42, .55], np.float32) * OWN["freckles"])
for way in OWN.get("scars", []) if part == "head" else []:   # 옛 흉터. 왼눈에서 잰 (옆, 위) 자리를 잇는다
    way = np.array(way, np.float32); near = np.full(pos.shape[:2], 9., np.float32); here = pos[..., :2] - np.array(le[:2]); wide = np.zeros_like(near)
    for i, (a, b) in enumerate(zip(way, way[1:])):
        k = np.clip(((here - a) * (b - a)).sum(-1) / ((b - a) ** 2).sum(), 0, 1); d = np.linalg.norm(here - a - k[..., None] * (b - a), axis=-1); d += np.sin(here[..., 1] * 900) * .00025
        wide = np.where(d < near, np.sin(np.clip((i + k) / (len(way) - 1), .06, .94) * np.pi), wide); near = np.minimum(near, d)
    line = np.exp(-(near / (.0004 + .0011 * wide)) ** 2) * (pos[..., 2] > le[2] - .05); rim = np.exp(-(near / .0042) ** 2) * (pos[..., 2] > le[2] - .05)
    col = col * (1 - rim[..., None] * np.array([.02, .14, .14], np.float32)); col = col + (np.array([.60, .40, .34], np.float32) - col) * (line * .62)[..., None]
LINES, WEAR = OWN.get("lines"), None      # 한 사람만의 주름. lines: [이마, 미간, 눈가, 볼] 0~1
if LINES and part == "head":
    from creases import Creases
    WEAR = Creases(N, np.load(f"{out}/lm_px.npy"), OWN.get("seed", 1))
    for draw, much in zip((WEAR.forehead, WEAR.frown, WEAR.eyes, WEAR.cheeks), LINES):
        if much > .02: draw(much)
    col *= np.exp(-WEAR.groove[..., None] * np.array([.30, .46, .52], np.float32) - WEAR.swell[..., None] * np.array([.03, .06, .07], np.float32))
    tired = WEAR.under_eyes() * OWN.get("tired", .3); col *= np.exp(-tired[..., None] * np.array([.42, .50, .36], np.float32))
    moles = WEAR.spots(OWN.get("moles", 0), .25, .8, (1.6, 4.6)); col *= np.exp(-moles[..., None] * np.array([.95, 1.35, 1.5], np.float32))
    age_spots = WEAR.spots(OWN.get("spots", 0), .15, .5, (5, 15)); col *= np.exp(-age_spots[..., None] * np.array([.30, .48, .62], np.float32))
    pocks = WEAR.spots(OWN.get("pocks", 0), .3, 1, (3, 7)); col *= np.exp(-pocks[..., None] * np.array([.10, .20, .20], np.float32))
    if OWN.get("shadow"):     # 깎은 수염 자리. 털구멍마다 짙다
        hairs = G((rng.random((N, N)) > .90).astype(np.float32), .8); hairs /= hairs.max(); under = WEAR.beard() * OWN["shadow"] * (.55 + .9 * hairs)
        col *= np.exp(-under[..., None] * np.array([.62, .55, .44], np.float32))
if OWN.get("pale"):     # 사람의 붉은 기를 뺀다. 고블린의 살갗
    dull = lum(col)[..., None]; col = dull + (col - dull) * (1 - OWN["pale"])
col = col * np.array(OWN.get("tone", (1, 1, 1)), np.float32)   # 볕에 그을리거나 흰 정도

# 요철: 사진의 어두운 골을 실제 골로 본다 + 모공
L = np.log(lum(old)); M = np.log(lum(mid))
h = ((L - G(L, 5)) * .55 + (G(L, 2) - G(L, 14)) * .9) * AGE + (M - G(M, 4)) * (.35 + .4 * (1 - AGE)) + (G(M, 2) - G(M, 14)) * .7 * (1 - AGE)
h = np.tanh(h * 2.2) / 2.2
if part == "head" and AGE == 1.0 and OWN:   # 노인은 굵은 주름까지 골이 진다. 머리털 자리는 뺀다
    fold = np.minimum(G(L, 3) - G(L, 26), 0) * np.clip(blob([0, fore[1] - .05, tip[2] - .03], [.075, .085, .09]) * 1.6, 0, 1)
    h += np.tanh(fold * 2.4) * .85
    col *= np.exp(np.maximum(fold, -.5)[..., None] * np.array([.30, .42, .45], np.float32))
pore = cv2.resize(rng.random((N, N)).astype(np.float32), (N, N)); pore = G((pore > .965).astype(np.float32), 1.0); pore /= pore.max()
h = h * 1.0 - pore * .05 + fbm(5, 2, 7) * .008
h = h.astype(np.float32); s = 2.6
if WEAR:
    h += -np.clip(WEAR.groove, 0, 1.2) * .55 + WEAR.swell * .16 + moles * .22 - pocks * .30 + fbm(9, 3, 12) * .012 * (1 + 2 * max(LINES))
gx, gy = cv2.Sobel(h, cv2.CV_32F, 1, 0, scale=1 / 8), cv2.Sobel(h, cv2.CV_32F, 0, 1, scale=1 / 8)
n = np.stack([-gx * s, gy * s, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
rough = np.clip(rough - h * .5 + fbm(16, 3, 9) * .015, .25, .8)
cav = np.clip(1 + (G(L, 3) - G(L, 30)) * .9, .55, 1).astype(np.float32)
save = lambda a, nm: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(f"{out}/{part}_{nm}.png")
save(col.clip(0, 1) ** (1 / 2.2), "color"); save(n * .5 + .5, "normal")
save(np.stack([cav, rough, np.clip(flush, 0, 1)], -1), "orm")
np.save(f"{out}/{part}_pos.npy", pos.astype(np.float32))
print(part, "mean sRGB", (col.mean((0, 1)) ** (1 / 2.2) * 255).round())
