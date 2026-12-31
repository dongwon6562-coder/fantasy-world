"""손으로 그린 아우렌펠트의 지도. 동쪽 벌판부터 동쪽 관문까지. 마을 지도의 오른쪽에 이어 붙이는 종이다.

python chart_wilds.py <그림을 둘 폴더> peaks|north|south|white|war      먼저 art/wilds의 땅과 풀. 다섯 장을 따로 그린다(한 장에 메모리 7GB)
출력: peaks는 맨 위의 북쪽 산지 chart_north_0.webp, chart_north_1.webp, north는 chart_wilds_0.webp(왼쪽 절반), chart_wilds_1.webp, south는 그 밑에 이어 붙는 chart_south_0.webp, chart_south_1.webp. 자리의 셈은 game/notebook/chart.gd와 같고, 1미터에 3점이라 게임에서 여섯 배로 키워 놓는다.
"""
import json
import os
import sys

import cv2
import numba as nb
import numpy as np
from PIL import Image
from scipy import ndimage as nd

OUT = sys.argv[1]
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BUILD = os.environ.get("OUT_DIR", "/root/build")
X0, X1, PX, SS = 72., 2140., 3., 1.5                 # SS배로 그려 줄인다
SOUTH, PEAKS, WHITE, WAR = (sys.argv[2] == k for k in ("south", "peaks", "white", "war"))      # white는 하얀 절벽과 나루, war는 맨 아래의 옛 전쟁의 들
NAME = {"south": "south", "peaks": "north", "white": "white", "war": "war"}.get(sys.argv[2], "wilds")
FIRST, JOIN, SEAM, DEEP, LAST, END = -1420., -556., 330., 1160., 2360., 3400.             # 종이의 위, 장과 장이 만나는 데, 아래(m)
TOP, BOTTOM = (LAST, END) if WAR else (DEEP, LAST) if WHITE else (SEAM, DEEP) if SOUTH else (FIRST, JOIN) if PEAKS else (JOIN, SEAM)
Z_MID, TILT = -48.5, np.radians(52)
S = PX * SS
W, H = int((X1 - X0) * S), int((BOTTOM - TOP) * S)
rng = np.random.default_rng(31)
SEPIA = np.array([58, 38, 24], np.float32) / 255


def at(x, y, z):
    return np.stack([(np.asarray(x) - X0) * S, (1377 / 18 + (np.asarray(z) - Z_MID) * np.sin(TILT) - np.asarray(y) * np.cos(TILT) - TOP) * S], -1)


def noise(scale, seed, octaves=3):
    """두 장에 걸쳐 이어지는 얼룩. 한 장의 몫만 잘라 쓴다"""
    r, more, out, amp = np.random.default_rng(seed), np.random.default_rng(seed + 900), np.zeros((H, W), np.float32), 1.
    all_ = int((LAST - FIRST) * S)
    skip = int((TOP - FIRST) * S)
    for _ in range(octaves):
        g = r.normal(0, 1, (int(all_ / scale) + 4, int(W / scale) + 3)).astype(np.float32)
        if WAR or WHITE:                     # 먼저 그린 장의 얼룩은 그대로 두고 밑으로 더 잇는다
            g = np.vstack([g, more.normal(0, 1, (int((END - LAST) * S / scale) + 4, g.shape[1])).astype(np.float32)])
        u, v = np.meshgrid(np.arange(W, dtype=np.float32) / scale, (np.arange(H, dtype=np.float32) + skip) / scale)
        out += amp * cv2.remap(g, u, v, cv2.INTER_CUBIC)
        amp, scale = amp * .5, scale / 2
    return out


@nb.njit(cache=True)
def see(h, x0, z0, W, H, S, X0, up, s, c):
    """화면의 점마다 보이는 땅의 자리(격자의 줄과 칸). 앞에서 뒤로 가며 가려지지 않은 데만 채운다"""
    out = np.full((H, W, 2), np.nan, np.float32)
    for u in range(W):
        cx = X0 + (u + .5) / S - x0
        i = int(cx)
        if i < 0 or i >= h.shape[1] - 1:
            continue
        f, low, z = cx - i, float(H), h.shape[0] - 1.001
        while z > 0 and low > 0:
            j = int(z)
            g = z - j
            y = (h[j, i] * (1 - f) + h[j, i + 1] * f) * (1 - g) + (h[j + 1, i] * (1 - f) + h[j + 1, i + 1] * f) * g
            v = (up + (z + z0) * s - y * c) * S
            if v < low:
                for k in range(max(int(np.ceil(v)), 0), min(int(np.ceil(low)), H)):
                    out[k, u, 0], out[k, u, 1] = z, cx
                low = v
            z -= .1
    return out


sys.path.insert(0, f"{ROOT}/art/wilds")
import region as P                                  # noqa: E402

data = dict(np.load(f"{BUILD}/wilds/whole.npz"))
wood_ = np.load(f"{BUILD}/wilds/veil_all.npz")["wood"]
laid = json.load(open(f"{ROOT}/game/wilds/plan.json"))["laid"]
crop = np.load(f"{BUILD}/wilds/fields_all.npz")
old = np.load(f"{BUILD}/wilds/ground.npz")
data.update({k: old[k] for k in old.files if k.startswith("way_")})
GX, GZ, OLD, MID = P.BX, -1810, 1162 + 1810, 2558 + 1810
new, veil, tall = np.load(f"{BUILD}/wilds/white.npz"), np.load(f"{BUILD}/wilds/white_veil.npz"), np.load(f"{BUILD}/wilds/all_H.npy")
war, war_veil = np.load(f"{BUILD}/wilds/war.npz"), np.load(f"{BUILD}/wilds/war_veil.npz")
join = lambda a, b, c: np.vstack([a[:OLD], b[:MID - OLD], c])
data.update({k: new[k] for k in new.files if k.startswith("way_")})
data.update({k: war[k] for k in war.files if k.startswith("way_")})
data["H"], data["level"], wood_ = tall, join(data["level"], new["level"], war["level"]), join(wood_, veil["wood"], war_veil["wood"])
crop = {k: join(crop[k], veil[k], war_veil[k]) for k in ("room", "kind", "turn", "rim")}
gx, gz = np.meshgrid(np.arange(GX, GX + 2081.), np.arange(GZ, GZ + float(tall.shape[0])))
MZ, MX = gx.shape[0] - 1, gx.shape[1] - 1
level = data["level"].astype(np.float32)
bank = np.where(np.isnan(level), 9, -9)
wet = ((data["H"] < np.nan_to_num(level, nan=-99)) & (bank < 0)).astype(np.float32)
h = np.where(wet > 0, level, data["H"]).astype(np.float32)
seen = see(h, GX, GZ, W, H, S, X0, 1377 / 18 - Z_MID * np.sin(TILT) - TOP, np.sin(TILT), np.cos(TILT))
land = np.isfinite(seen[..., 0])
where = [np.nan_to_num(seen[..., 0]), np.nan_to_num(seen[..., 1])]
soft = nd.gaussian_filter(h, 1.6)
dz, dx = np.gradient(soft)
tilt_ = np.hypot(dz, dx)
pick = lambda a: nd.map_coordinates(a, where, order=1, mode="nearest").astype(np.float32)
Y, DX, DZ = pick(soft), pick(dx), pick(dz)
tilt = np.hypot(DX, DZ)
rough, slow, fine = noise(30, 1), noise(190, 2), noise(6, 3, 2)
ink, wash = np.zeros((H, W), np.float32), np.ones((H, W, 3), np.float32)


def draw(mask, power=1.):
    global ink
    ink = np.maximum(ink, np.clip(mask * np.clip(.82 + .22 * rough, .35, 1.1) * power, 0, 1))


def paint(mask, color, power=1., blur=4.):
    global wash
    m = cv2.GaussianBlur(mask.astype(np.float32), (0, 0), blur)
    k = np.clip(m * (.62 + .13 * slow + .10 * rough + .05 * fine), 0, 1.1) * power
    for i in range(3):
        wash[..., i] *= 1 - k * (1 - color[i] / 255)


def boxed(points, pad):
    p = np.asarray(points, float)
    a, b = np.maximum(np.floor(p.min(0)).astype(int) - pad, 0), np.minimum(np.ceil(p.max(0)).astype(int) + pad, [W, H])
    return a, (slice(a[1], max(b[1], a[1] + 1)), slice(a[0], max(b[0], a[0] + 1)))


def lines(polylines, wide, power=1.):
    if not len(polylines):
        return
    polylines = [p for p in polylines if np.asarray(p, float)[:, 1].max() > 2 and np.asarray(p, float)[:, 1].min() < H - 2]
    if not polylines:
        return
    a, box = boxed(np.vstack([np.asarray(p, float) for p in polylines]), 6)
    c = np.zeros(ink[box].shape, np.uint8)
    for p in polylines:
        cv2.polylines(c, [np.round((np.asarray(p, float) - a) * 16).astype(np.int32).reshape(-1, 1, 2)], False, 255, wide, cv2.LINE_AA, 4)
    ink[box] = np.maximum(ink[box], np.clip(c.astype(np.float32) / 255 * np.clip(.82 + .22 * rough[box], .35, 1.1) * power, 0, 1))


def fill(points, tone, edge=3):
    """앞에 그리는 물건: 뒤의 선을 지우고 칠한 다음 테두리를 두른다. 다른 장에 있는 것은 건너뛴다"""
    p = np.asarray(points, float)
    if p[:, 1].max() < 4 or p[:, 1].min() > H - 4:
        return
    a, box = boxed(points, 6)
    c = np.zeros(ink[box].shape, np.uint8)
    cv2.fillPoly(c, [np.round((np.asarray(points, float) - a) * 16).astype(np.int32).reshape(-1, 1, 2)], 255, cv2.LINE_AA, 4)
    m = c.astype(np.float32) / 255
    ink[box] *= 1 - m
    wash[box] = wash[box] * (1 - m[..., None]) + np.array(tone, np.float32) / 255 * m[..., None]
    lines([np.vstack([points, points[:1]])], edge)


step = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))
zz, xx = seen[..., 0] + np.float32(GZ), seen[..., 1] + np.float32(GX)
fade = np.nan_to_num(land * step(-1806, -1772, zz) * step(2140, 2095, xx) * step(4204, 4150, zz) * step(84, 104, xx)).astype(np.float32)      # 가장자리는 그리다 만 듯 옅어진다
woods = np.clip(wood_, 0, 1).astype(np.float32)
water = pick(nd.gaussian_filter(wet, .7)) > .5
# 물감: 마른 풀, 숲의 짙은 풀, 물. 볕은 왼쪽 위에서 든다
chalk = step(.8, 1.3, tilt) * step(1330, 1420, zz) * step(2900, 2800, zz) * step(1000, 1060, xx)      # 하얀 절벽도 종이의 빛깔로 비워 둔다
del zz, xx
snow = np.maximum(step(118, 150, Y + 10 * slow), chalk)          # 눈 덮인 봉우리는 종이의 빛깔로 비워 둔다
paint(fade * ~water * snow, (222, 226, 226), .7, 4)
paint(fade * ~water * (1 - snow), (226, 214, 160), .75, 6)
paint(fade * ~water * pick(nd.gaussian_filter(woods, 4)), (178, 194, 146), .8, 8)
kind_, room_ = crop["kind"], crop["room"]
near_ = lambda a: nd.map_coordinates(a, where, order=0, mode="nearest")
K, R = near_(kind_), pick(room_)
for k, tone in ((1, (232, 190, 96)), (2, (226, 204, 150)), (3, (178, 146, 116)), (4, (160, 182, 116)), (5, (200, 208, 150))):      # 밀, 그루터기, 갈아 놓은 밭, 푸성귀, 풀밭
    paint(fade * ~water * (K == k) * (R > .5), tone, .95, 1.5)
paint(fade * water, (150, 186, 196), .95, 2)
light = (-DX * -.62 + -DZ * -.35 + .7) / np.sqrt(1 + tilt ** 2)
shade = np.clip(.60 - light, 0, 1) * 2.2
paint(np.clip(shade, 0, 1) * fade * ~water, (150, 138, 124), .8, 3)
# 비탈을 따라 내려가는 붓 자국
flow_u, flow_v = -DX, np.abs(DZ * np.sin(TILT) + tilt ** 2 * np.cos(TILT))
length = np.hypot(flow_u, flow_v) + 1e-5
flow_u, flow_v = flow_u / length, flow_v / length
strokes = []
for _ in range(520000 if PEAKS else 230000):
    u, v = rng.uniform(4, W - 4), rng.uniform(4, H - 4)
    i, j = int(v), int(u)
    if fade[i, j] < .3 or water[i, j] or tilt[i, j] < .22 or rng.random() > (.10 + np.clip(shade[i, j], 0, 1) * .6) * fade[i, j] * min(tilt[i, j] * 1.6, 1) * (.75 if PEAKS else 1):
        continue
    p = [(u, v)]
    for _ in range(int(rng.uniform(2, 6))):
        i, j = min(max(int(v), 0), H - 1), min(max(int(u), 0), W - 1)
        u, v = u + flow_u[i, j] * 4 + rng.normal(0, .4), v + max(flow_v[i, j], .2) * 4
        p.append((u, v))
    strokes.append(p)
lines(strokes, 1, .5)
# 풀: 짧은 세 가닥
tufts = []
for _ in range(14000):
    u, v = rng.uniform(20, W - 20), rng.uniform(20, H - 20)
    i, j = int(v), int(u)
    if rng.random() < fade[i, j] * .8 and not water[i, j] and tilt[i, j] < .3 and slow[i, j] > -.2:
        if K[i, j] in (0, 5): tufts += [[(u + k * 2, v), (u + k * 4, v - 6 + abs(k) * 2)] for k in (-1, 0, 1)]
lines(tufts, 1, .55)
furrow, turn_ = [], crop["turn"]          # 밭이랑: 심은 방향을 따라 그은 짧은 줄
for z in np.arange(GZ + 6, GZ + MZ - 6, 5.):
    for x in np.arange(100, 2100, 7.):
        i, j = int(z - GZ + rng.uniform(-2, 2)), int(x - GX + rng.uniform(-3, 3))
        if room_[i, j] > 3 and kind_[i, j] in (1, 2, 3, 4) and rng.random() < .8:
            t = np.linspace(-1, 1, 5) * rng.uniform(3, 6); c_, s_ = np.cos(turn_[i, j]), np.sin(turn_[i, j])
            q = at(j + GX + t * c_, h[i, j], i + GZ + t * s_)
            if (q > 8).all() and (q[:, 0] < W - 8).all() and (q[:, 1] < H - 8).all() and fade[int(q[2, 1]), int(q[2, 0])] > .5:
                furrow.append(q)
lines(furrow, 1, .5)
hedge = nd.binary_dilation(crop["rim"], iterations=1).astype(np.float32)
draw((pick(nd.gaussian_filter(hedge, .6)) > .45) * fade * ~water * .55)
depth = np.nan_to_num(seen[..., 0], nan=-60.)
jump = np.maximum(np.abs(np.diff(depth, axis=0, prepend=depth[:1])), np.abs(np.diff(depth, axis=1, prepend=depth[:, :1])))
for low, wide, power in ((2.2, .8, .7), (9., 1.3, 1.)):               # 능선
    mark, n = nd.label(nd.binary_dilation((jump > low) & (fade > .1)))
    keep = np.bincount(mark.ravel()) > 70
    keep[0] = False
    draw(cv2.GaussianBlur(keep[mark].astype(np.float32), (0, 0), wide) * 1.2, power)
# 물가와 물결
shore = np.abs(cv2.GaussianBlur((water & (fade > .02)).astype(np.float32), (0, 0), 1.6) - .5) < .3
draw(cv2.GaussianBlur((shore * (fade > .05)).astype(np.float32), (0, 0), .8) * 1.2, .9)
inside = cv2.distanceTransform(water.astype(np.uint8), cv2.DIST_L2, 5)
waves = []
for _ in range(26000):
    u, v = rng.uniform(30, W - 30), rng.uniform(30, H - 30)
    if inside[int(v), int(u)] > 9 and fade[int(v), int(u)] > .4 and rng.random() < .55:
        t = np.linspace(-1, 1, 9)
        waves.append(np.c_[u + t * 8, v + 1.5 * np.sin(t * 5)])
lines(waves, 1, .6)


def trail(pts, wide):
    """길: 옅은 흙색에 끊기는 테두리"""
    global ink, wash
    m = at(pts[:, 0], pts[:, 1], pts[:, 2])
    back = nd.map_coordinates(np.nan_to_num(seen[..., 0]), [np.clip(m[:, 1] - 2, 0, H - 1), np.clip(m[:, 0], 0, W - 1)], order=0) + GZ > pts[:, 2] + 9
    c = np.zeros((H, W), np.uint8)
    for a, b, away in zip(m[:-1], m[1:], back):
        if not away:
            cv2.line(c, tuple(int(q) for q in a), tuple(int(q) for q in b), 255, wide, cv2.LINE_AA)
    k = cv2.GaussianBlur(c.astype(np.float32) / 255, (0, 0), 1.2)
    ink *= 1 - .92 * np.clip(k * 1.2, 0, 1)
    wash = wash * (1 - .8 * k[..., None]) + np.array([.93, .80, .60]) * .8 * k[..., None]
    rim = (np.abs(k - .5) < .26) * (np.sin(np.arange(W)[None] * .09 + np.arange(H)[:, None] * .08 + slow * 5) > -.55)
    draw(cv2.GaussianBlur(rim.astype(np.float32), (0, 0), .7) * 1.2, .8)


def low(line):
    line = line[:, :3].copy()
    line[:, 1] = nd.map_coordinates(h, [line[:, 2] - GZ, np.clip(line[:, 0] - GX, 0, MX)], order=1)
    return line


for k in ("back", "spears", "bluecamp", "poppyway", "beaconway", "tunnel", "quarryway", "lostway", "graveway", "field", "lake", "farm", "stones", "woods", "mill", "shepherd", "orchard", "south", "bank", "abbey", "quarry", "marsh", "deer", "char", "boar", "tomb", "spring", "bandit", "watermill", "highroad", "overroad", "silver", "fort", "tower", "ibex", "wolf", "tarn", "henge", "bees", "heath", "moss", "lime", "fortroad", "moatroad", "lone", "wreck"):
    trail(low(data["way_" + k]), 6)
for k in ("road", "wheat", "king", "lakeroad", "vineroad", "hillroad", "southroad", "mineroad", "alproad", "passroad", "ferryroad", "saltroad", "cliffroad", "downroad", "warroad", "warbridgeroad", "keeproad"):
    trail(low(data["way_" + k]), 11)


def fast(shape, tone, foot):
    """작은 네모 안에서만 그리는 나무 한 그루"""
    a, b = np.floor(shape.min(0)).astype(int) - 5, np.ceil(shape.max(0)).astype(int) + 14
    a, b = np.maximum(a, 0), np.minimum(b, [W, H])
    box = (slice(a[1], b[1]), slice(a[0], b[0]))
    c = np.zeros(ink[box].shape, np.uint8)
    q = np.round((shape - a) * 16).astype(np.int32).reshape(-1, 1, 2)
    cv2.fillPoly(c, [q], 255, cv2.LINE_AA, 4)
    k = c.astype(np.float32) / 255
    ink[box] *= 1 - k
    side = np.linspace(1.08, .78, k.shape[1])[None, :, None]
    wash[box] = wash[box] * (1 - k[..., None]) + tone * side * k[..., None]
    c[:] = 0
    cv2.polylines(c, [q], True, 225, 1, cv2.LINE_AA, 4)
    f = (np.array(foot) - a).astype(int)
    cv2.line(c, (int(f[0]), int(f[1]) - 8), (int(f[0]), int(f[1])), 255, 3, cv2.LINE_AA)
    ink[box] = np.maximum(ink[box], c.astype(np.float32) / 255 * .85)


def oak(u, v, s, tone):
    t = np.linspace(0, 2 * np.pi, 26, endpoint=False)
    r = 1 + .13 * np.sin(t * 6 + rng.uniform(0, 6)) + rng.normal(0, .035, 26)
    fast(np.c_[u + 23 * s * r * np.cos(t), v - 26 * s + 19 * s * r * np.sin(t)], tone, (u, v))


def fir(u, v, s, tone):
    left, right = [], []
    for i in range(4):
        for side, out in ((-1, left), (1, right)):
            out += [(u + side * 13 * s * (i + 1.2) / 4.2, v - 46 * s * (1 - (i + 1) / 4) - 5), (u + side * 7 * s * (i + 1) / 4, v - 46 * s * (1 - (i + 1) / 4) - 8)]
    fast(np.array([(u, v - 54 * s)] + left + right[::-1]), tone, (u, v))


on_way = np.ones(gx.shape, bool)
for k in data:
    if k.startswith("way_"):
        q = data[k]
        on_way[(q[:, 2] - GZ).round().astype(int).clip(0, MZ), (q[:, 0] - GX).round().astype(int).clip(0, MX)] = False
off = nd.distance_transform_edt(on_way)
stands = []
spots = [(P.KORNAU, 80), (P.INN, 34), (P.ABBEY, 34), (P.MILL, 24), (P.QUARRY, 30), (P.GATE, 40), (P.FISHER, 20), (P.SHEPHERD, 22)] + [(v[0], {"lakeside": 78, "vinehill": 86, "isle": 26, "minetown": 66, "alpvillage": 66, "fort": 36, "ferrytown": 96, "beeyard": 32, "limepit": 36, "riverfort": 44, "beacon": 26, "landing": 24}.get(k, 22)) for k, v in laid.items()]
for z in np.arange(-1800, 4180, 10.5):
    for x in np.arange(90, 2130, 10.5):
        a, b = x + rng.uniform(-4, 4), z + rng.uniform(-4, 4)
        i, j = int(np.clip(b - GZ, 0, MZ)), int(np.clip(a - GX, 0, MX))
        orchard = np.hypot(a - P.ORCHARD[0], b - P.ORCHARD[1]) < 34
        if (woods[i, j] < rng.uniform(.25, .75) and not orchard and rng.random() > .012 * (room_[i, j] < .1)) or wet[i, j] or off[i, j] < 9 or any(np.hypot(a - c[0], b - c[1]) < r for c, r in spots) or tilt_[i, j] > .9:
            continue
        u, v = at(a, h[i, j], b)
        if 24 < u < W - 24 and 70 < v < H - 20 and rng.random() < fade[int(v), int(u)] * 1.4 and np.nan_to_num(seen[int(v) - 2, int(u), 0]) + GZ < b + 8:
            north = b < -470 or a > 1500; high = b < -900
            stands.append((b, u, v, 1. if orchard else rng.random() * (.27 if high else .5 if north else 1.)))
for b, u, v, k in sorted(stands):
    tone = np.array([.62, .68, .46]) * rng.uniform(.90, 1.06)
    (fir if k < .28 else oak)(u, v, rng.uniform(.62, .85), tone * (.92 if k < .28 else 1))


def here(x, z, up=0.):
    return at(x, float(h[int(z - GZ), int(x - GX)]) + up, z)


ring = lambda k, n=30: np.c_[k * np.cos(np.linspace(0, 6.3, n)), k * .45 * np.sin(np.linspace(0, 6.3, n))]
# 천 년 나무
o = here(*(299, -120))
fill(np.array([(-13, 2), (-8, -40), (8, -40), (14, 2)], float) + o, (168, 132, 98), 2)
t = np.linspace(0, 2 * np.pi, 60, endpoint=False)
fill(np.c_[74 * np.cos(t), 48 * np.sin(t)] * (1 + .09 * np.sin(t * 9) + .04 * np.sin(t * 5 + 1))[:, None] + o - [0, 78], (150, 170, 112), 3)
lines([np.c_[x + 13 * np.cos(np.linspace(.4, 2.8, 9)), y + 8 * np.sin(np.linspace(.4, 2.8, 9))] + o - [0, 78] for x, y in ((-38, -12), (-6, -24), (30, -12), (-20, 10), (16, 8), (46, 8), (-50, 10))], 2, .7)
# 망루
o = here(P.TOWER[0], P.TOWER[1])
fill(np.array([(-24, 0), (-21, -74), (-15, -84), (-9, -76), (-2, -92), (6, -84), (12, -62), (18, -66), (21, -46), (24, 0)], float) + o, (204, 194, 178), 3)
lines([np.array([(x, y), (x + 10, y + 1)], float) + o for x, y in ((-16, -14), (2, -10), (-8, -28), (8, -30), (-15, -44), (4, -48), (-10, -60))], 2, .7)
fill(np.array([(-6, 0), (-6, -15), (0, -20), (6, -15), (6, 0)], float) + o, (88, 70, 58), 2)
# 선돌
for q in np.sort(np.linspace(0, 2 * np.pi, 9, endpoint=False) % (2 * np.pi))[np.argsort(np.sin(np.linspace(0, 2 * np.pi, 9, endpoint=False)))]:
    o = here(P.STONES[0], P.STONES[1]) + [52 * np.cos(q), 27 * np.sin(q)]
    tall = rng.uniform(24, 34)
    fill(np.array([(-6, 0), (-5, -tall), (1, -tall - 4), (5, -tall + 2), (6, 0)], float) + o, (200, 192, 178), 2)
# 불탄 농가
o = here(*P.FARM)
fill(np.array([(-30, 0), (-30, -24), (30, -24), (30, 0)], float) + o, (196, 178, 156), 2)
fill(np.array([(-36, -22), (-20, -48), (-4, -44), (2, -30), (12, -34), (16, -22)], float) + o, (120, 98, 82), 2)
lines([np.array(p, float) + o for p in ([(16, -24), (24, -50)], [(24, -24), (34, -46)], [(-10, 0), (-10, -16), (2, -16), (2, 0)], [(2, -30), (8, -52)])], 3)
# 싸움터: 꽂힌 칼과 방패
o = here(*P.BATTLE)
for x, y, a in ((-34, 0, -.25), (-10, -12, .12), (16, -2, .3), (38, -14, -.12), (2, 14, -.1)):
    d, e = np.array([np.sin(a), -np.cos(a)]), np.array([np.cos(a), np.sin(a)])
    f = o + [x, y]
    lines([[f, f + d * 34], [f + d * 25 - e * 8, f + d * 25 + e * 8]], 3)
fill(ring(11) * [1, 1.6] + o + [-20, 16], (176, 112, 84), 2)
# 돌다리
o = here(406, 11.5, 0) - [0, 6]
t = np.linspace(-1, 1, 21)
arch = np.c_[t * 50, -20 * (1 - t ** 2)]
fill(np.vstack([arch - [0, 9], (arch * [1, .8] + [0, 9])[::-1]]) + o, (208, 198, 180), 3)
lines([arch + o - [0, 2]], 1, .7)
# 바위굴
o = here(*P.LAIR)
fill(np.array([(-52, 4), (-46, -30), (-24, -52), (8, -56), (34, -42), (52, -14), (54, 4)], float) + o, (190, 182, 168), 3)
fill(np.array([(-22, 4), (-20, -18), (-4, -30), (14, -22), (18, 4)], float) + o, (62, 48, 42), 2)
lines([np.array(p, float) + o for p in ([(-40, -20), (-26, -34)], [(24, -34), (38, -18)], [(-4, -44), (10, -46)])], 2, .7)
# 고개의 돌무더기
o = here(166, 21)
for x, y, k in ((-8, 0, 8), (7, 0, 8), (0, -8, 7), (0, -17, 5)):
    fill(ring(k, 14) * [1, 1.5] + o + [x, y], (206, 196, 180), 2)



def house(x, z, k=1., roof=(204, 170, 104), wall=(232, 222, 200)):
    o = here(x, z)
    fill(np.array([(-15, 0), (-15, -13), (15, -13), (15, 0)], float) * k + o, wall, 2)
    fill(np.array([(-19, -11), (-12, -27), (12, -27), (19, -11)], float) * k + o, roof, 2)
    fill(np.array([(-4, 0), (-4, -9), (3, -9), (3, 0)], float) * k + o, (110, 82, 62), 1)


for x, z in sorted([(q[0], q[1]) for q in P.HOMES], key=lambda q: q[1]):          # 밀밭 마을
    house(x, z, .8)
house(P.INN[0], P.INN[1], 1.7, (196, 120, 88))
house(P.INN[0] + 26, P.INN[1] + 5, .9, (150, 128, 108))
house(*P.FISHER, 1., (160, 140, 118))
house(*P.SHEPHERD, 1., (160, 140, 118))
o = here(*P.MILL)                                                   # 풍차
fill(np.array([(-15, 0), (-9, -44), (9, -44), (15, 0)], float) + o, (240, 234, 220), 2)
fill(np.array([(-12, -42), (-6, -56), (6, -56), (12, -42)], float) + o, (150, 116, 88), 2)
for q in (.5, 2.07, 3.64, 5.21):
    d, e = np.array([np.cos(q), np.sin(q)]), np.array([-np.sin(q), np.cos(q)])
    c = o - [0, 48]
    fill(np.array([c + d * 8, c + d * 46, c + d * 46 + e * 11, c + d * 8 + e * 11]), (236, 224, 196), 2)
o = here(*P.ABBEY)                                                  # 허물어진 수도원
fill(np.array([(-46, 0), (-46, -30), (-40, -34), (-30, -24), (-14, -30), (0, -18), (16, -26), (30, -34), (44, -30), (44, 0)], float) + o, (206, 196, 178), 2)
for x in (-32, -14, 6, 26):
    fill(np.array([(-4, -4), (-4, -13), (0, -19), (4, -13), (4, -4)], float) + o + [x, 0], (110, 92, 80), 1)
fill(np.array([(-14, 4), (-12, -62), (-6, -70), (0, -56), (8, -48), (12, 4)], float) + o - [58, -4], (196, 186, 168), 2)
o = here(*P.QUARRY)                                                 # 채석장의 기중기와 돌
lines([np.array(p, float) + o for p in ([(-14, 0), (0, -46)], [(14, 0), (0, -46)], [(-22, -34), (30, -54)], [(30, -54), (30, -24)])], 3)
for x, y, k in ((30, -8, 9), (-34, 4, 9), (-20, 10, 8), (44, 6, 8)):
    fill(np.array([(-k, 0), (-k, -k), (k, -k), (k, 0)], float) + o + [x, y], (214, 206, 190), 2)
gate_y = float(h[int(P.GATE[1] - GZ), int(P.GATE[0] - GX)])         # 동쪽 관문
o = at(P.GATE[0], gate_y, P.GATE[1])
fill(np.array([(-70, 6), (-70, -44), (-46, -44), (-46, -32), (-22, -32), (22, -32), (46, -32), (46, -44), (70, -44), (70, 6)], float) + o, (188, 178, 162), 2)
for x in (-20, 20):
    fill(np.array([(-13, 8), (-13, -60), (-15, -60), (-15, -70), (-7, -70), (-7, -64), (7, -64), (7, -70), (15, -70), (15, -60), (13, -60), (13, 8)], float) + o + [x, 0], (200, 190, 172), 2)
    fill(np.array([(-5, -54), (5, -54), (5, -24), (0, -30), (-5, -24)], float) + o + [x, 0], (74, 96, 142), 1)
fill(np.array([(-7, 8), (-7, -14), (0, -21), (7, -14), (7, 8)], float) + o, (88, 70, 58), 2)
for x, z, k in ((1243, -254, 1.3), (386, -311, .7)):                # 돌다리 둘
    o = here(x, z) - [0, 8]
    t = np.linspace(-1, 1, 21)
    arch = np.c_[t * 50, -14 * (1 - t ** 2)] * k
    fill(np.vstack([arch - [0, 8], (arch * [1, .8] + [0, 8])[::-1]]) + o, (208, 198, 180), 2)
reeds = []                                                          # 늪의 갈대
for _ in range(700):
    q, k = rng.uniform(0, 6.28), P.MARSH_R * 1.25 * np.sqrt(rng.random()) if hasattr(P, "MARSH_R") else 88 * np.sqrt(rng.random())
    x, z = P.MARSH[0] + k * np.cos(q), P.MARSH[1] + k * np.sin(q)
    if off[int(z - GZ), int(x - GX)] > 5:
        c = here(x, z)
        reeds += [[c + [j * 3, 0], c + [j * 4 + 1, -11 + abs(j) * 3]] for j in (-1, 0, 1)]
lines(reeds, 1, .8)


# 남쪽 땅의 마을과 장소
for name in ("lakeside", "vinehill"):
    for piece, x, z, turn, *_ in sorted(laid[name][1], key=lambda one: one[2]):
        if piece in ("lakehigh", "lakehouse", "cottage", "barn", "store", "smokehouse", "stonehigh", "stonehouse", "press", "boathouse"):
            house(x, z, {"lakehigh": .95, "stonehigh": .95, "press": 1., "barn": .9, "store": .62, "smokehouse": .62}.get(piece, .8), (168, 92, 66) if name == "vinehill" else (150, 128, 104))
        elif piece == "boat":
            o = here(x, z, 1.)
            fill(np.array([(-13, -3), (13, -3), (8, 4), (-8, 4)], float) + o, (150, 112, 80), 2)
o = here(1001, 620)                                                 # 섬의 예배당
fill(np.array([(-18, 4), (-18, -20), (0, -36), (22, -36), (22, 4)], float) + o, (214, 206, 190), 2)
fill(np.array([(20, 4), (20, -52), (28, -76), (36, -52), (36, 4)], float) + o, (204, 194, 176), 2)
house(1009, 899, .6, (150, 116, 88))                               # 물레방앗간
o = here(1009, 899) + [26, -8]
lines([ring(15) * [1, 2.2] + o, ring(5) * [1, 2.2] + o] + [[o, o + [15 * np.cos(q), 15 * np.sin(q)]] for q in np.arange(0, 6.2, .785)], 2)
for x, z in ((563, 795), (553, 803)):                               # 숯가마
    o = here(x, z)
    fill(np.array([(-15, 2), (-13, -10), (-5, -20), (5, -20), (13, -10), (15, 2)], float) + o, (112, 94, 80), 2)
    lines([np.c_[4 * np.sin(np.linspace(0, 6, 12)), -22 - np.linspace(0, 40, 12)] + o], 2, .5)
o = here(1306, 1122)                                                # 산적의 망대
lines([np.array(p, float) + o for p in ([(-14, 4), (-8, -48)], [(14, 4), (8, -48)], [(-12, -8), (10, -28)], [(12, -8), (-10, -28)])], 3)
fill(np.array([(-14, -46), (-14, -62), (0, -76), (14, -62), (14, -46)], float) + o, (150, 112, 80), 2)
for x, z in ((1930, 943), (330, 957)):                              # 무덤과 굴
    o = here(x, z)
    fill(np.array([(-34, 4), (-26, -16), (-8, -27), (10, -27), (28, -14), (34, 4)], float) + o, (168, 172, 128) if x > 1000 else (178, 168, 152), 2)
    fill(np.array([(-8, 4), (-8, -10), (0, -15), (8, -10), (8, 4)], float) + o, (66, 54, 48), 2)
o = here(1722, 1137)                                                # 더운 샘
fill(ring(20) + o, (150, 186, 196), 2)
lines([np.c_[x + 3 * np.sin(np.linspace(0, 7, 12)), -6 - np.linspace(0, 26, 12)] + o for x in (-9, 0, 9)], 2, .7)
for x, z in ((799, 1283), (806, 1279)):                             # 고개의 돌무더기
    o = here(x, z)
    for y, k in ((0, 11), (-7, 8), (-13, 5)):
        fill(ring(k) + o + [0, y], (196, 186, 170), 2)

# 북쪽 산지의 마을과 장소
for name in ("minetown", "alpvillage"):
    for piece, x, z, turn, *_ in sorted(laid[name][1], key=lambda one: one[2]):
        if piece in ("minehouse", "minehigh", "chalet", "chalethigh", "cheesehut", "barn", "store"):
            house(x, z, {"minehigh": 1., "chalethigh": 1., "barn": .9, "store": .62, "cheesehut": .6}.get(piece, .8), (112, 104, 104) if name == "minetown" else (150, 112, 78), (206, 196, 182) if name == "minetown" else (206, 160, 112))
o = here(451, -1173)                                                # 제련장의 화덕과 연기
fill(np.array([(-17, 2), (-9, -46), (9, -46), (17, 2)], float) + o, (150, 140, 132), 2); fill(np.array([(-5, 2), (-5, -8), (0, -13), (5, -8), (5, 2)], float) + o, (206, 104, 58), 1)
lines([np.c_[5 * np.sin(np.linspace(0, 8, 16)) + np.linspace(0, 16, 16), -48 - np.linspace(0, 56, 16)] + o], 2, .6)
o = here(471, -1181)                                                # 갱도의 도르래
lines([np.array(p, float) + o for p in ([(-14, 2), (-5, -52)], [(14, 2), (5, -52)], [(-11, -16), (8, -34)], [(11, -16), (-8, -34)])] + [ring(9) * [1, 2.2] + o - [0, 58]], 3)
for x, z, k in ((290, -1337, 1.), (986, -919, 1.1)):               # 은광과 늑대굴
    o = here(x, z); fill(np.array([(-32, 4), (-28, -20), (-10, -36), (10, -34), (28, -18), (32, 4)], float) * k + o, (182, 174, 162), 2); fill(np.array([(-9, 4), (-9, -14), (0, -20), (9, -14), (9, 4)], float) + o, (62, 50, 46), 2)
o = here(848, -1323)                                                # 무너진 산성
fill(np.array([(-52, 6), (-52, -20), (-44, -20), (-44, -26), (-30, -26), (-24, -14), (-8, -18), (4, -10), (16, -22), (34, -24), (34, -30), (50, -30), (50, 6)], float) + o, (190, 182, 170), 2); fill(np.array([(8, -8), (8, -58), (14, -58), (16, -68), (24, -60), (30, -50), (32, -8)], float) + o, (204, 196, 182), 2)
lines([[o + [20, -66], o + [20, -92]]], 2); fill(np.array([(20, -92), (40, -86), (20, -78)], float) + o, (168, 74, 56), 1)
for q in np.linspace(0, 2 * np.pi, 9, endpoint=False)[np.argsort(np.sin(np.linspace(0, 2 * np.pi, 9, endpoint=False)))]:      # 선돌
    o = here(1953, -1449) + [44 * np.cos(q), 22 * np.sin(q)]; tall = rng.uniform(26, 36); fill(np.array([(-6, 0), (-5, -tall), (1, -tall - 4), (5, -tall + 2), (6, 0)], float) + o, (192, 192, 190), 2)
o = here(641, -1571)                                                # 외딴 탑
fill(np.array([(-13, 2), (-10, -88), (-15, -92), (-15, -102), (15, -102), (15, -92), (10, -88), (13, 2)], float) + o, (204, 198, 188), 2); fill(np.array([(-17, -101), (0, -136), (17, -101)], float) + o, (104, 102, 116), 2); fill(np.array([(-3, -78), (-3, -86), (3, -86), (3, -78)], float) + o, (236, 190, 96), 1)
o = here(1284 - 24, -950); q = here(1284 + 24, -950); t = np.linspace(0, 1, 15)      # 흔들다리
rail = o + (q - o) * t[:, None] + np.c_[t * 0, 12 * np.sin(np.pi * t)]
lines([rail, rail - [0, 13]] + [[a, a - [0, 13]] for a in rail], 2)
o = here(1261, -1006)                                               # 큰 폭포
lines([np.c_[x + 1.5 * np.sin(np.linspace(0, 5, 14) + x), np.linspace(-62, 4, 14)] + o for x in range(-24, 25, 6)], 2, .75); lines([ring(k)[4:14] + o + [x, 4] for x, k in ((-22, 11), (0, 14), (22, 11))], 2, .7)
for x, y, k in ((-26, 0, 1.), (-4, 7, 1.2), (24, -4, .9)):          # 산양
    o = here(1560, -1530) + [x, y]; fill((np.array([(-9, -6), (-8, -12), (6, -13), (9, -18), (14, -17), (13, -12), (8, -6)], float) * k) + o, (150, 122, 96), 1); lines([np.array(p, float) * k + o for p in ([(-7, -6), (-7, 0)], [(-4, -6), (-4, 0)], [(4, -6), (4, 0)], [(7, -6), (7, 0)], [(10, -18), (6, -25), (0, -25)])], 2)
for x, z in ((870, -1733), (880, -1744)):                           # 막힌 고개
    o = here(x, z)
    for y, k in ((0, 12), (-8, 9), (-15, 6)): fill(ring(k) + o + [0, y], (206, 204, 200), 2)

# 하얀 절벽과 나루
SLATE, TILE = (138, 130, 128), (184, 104, 76)
for piece, x, z, turn, *_ in sorted((q for k in ("ferrytown", "saltfarm", "limepit", "beeyard", "beacon", "landing") for q in laid[k][1]), key=lambda one: one[2]):
    kind = piece.split(":")[0]; coat = {"ochre": (232, 200, 140), "rose": (226, 178, 160), "sage": (196, 206, 176)}.get(piece.partition(":")[2], (236, 228, 210))
    if kind in ("townhouse", "townhigh", "shipinn", "netloft", "customs", "warehouse", "halls", "farmhouse", "cottage", "barn", "beehouse", "boathouse", "hut", "store"):
        house(x, z, {"townhigh": 1.1, "shipinn": 1.35, "halls": 1.2, "customs": 1.1, "warehouse": 1.15, "netloft": 1., "hut": .55, "store": .55, "barn": .9}.get(kind, .85), SLATE if kind in ("warehouse", "customs", "shipinn", "netloft") else (196, 164, 104) if kind in ("barn", "farmhouse", "cottage", "beehouse", "hut", "store", "boathouse") else TILE, coat)
    elif kind in ("boat", "riverboat", "ferryboat"):
        o = here(x, z, 1.); k = 1.5 if kind == "riverboat" else 1.
        fill(np.array([(-14, -3), (14, -3), (9, 4), (-9, 4)], float) * k + o, (150, 112, 80), 2)
        if kind == "riverboat":
            lines([np.array([(0, -4), (0, -50)], float) + o], 2); fill(np.array([(2, -48), (22, -14), (2, -12)], float) + o, (236, 226, 204), 2)
o = here(1446, 1952) + [6, 0]                                       # 벼랑 위의 등대
fill(np.array([(-14, 2), (-9, -62), (9, -62), (14, 2)], float) + o, (238, 232, 220), 3); fill(np.array([(-12, -62), (-12, -67), (12, -67), (12, -62)], float) + o, (150, 128, 108), 2)
fill(np.array([(-7, -67), (-7, -80), (7, -80), (7, -67)], float) + o, (240, 186, 92), 2); fill(np.array([(-11, -79), (0, -94), (11, -79)], float) + o, (128, 84, 70), 2)
lines([np.array([(np.cos(q) * 17, np.sin(q) * 11 - 74), (np.cos(q) * 29, np.sin(q) * 19 - 74)]) + o for q in (-2.7, -2.2, -.95, -.45, 0., 3.14)], 2, .7)
a, b = at(1281, -6.3, 1938), at(1311, -6.3, 1938); lines([a + (b - a) * np.linspace(0, 1, 14)[i:i + 2] [:, None] for i in range(0, 14, 2)], 2, .8)      # 나루를 건너는 줄
o = here(911, 2447)                                                 # 강 속의 요새
fill(np.array([(-44, 6), (-44, -30), (-36, -30), (-36, -38), (-22, -38), (-22, -28), (-6, -28), (2, -20), (14, -26), (26, -22), (30, -14), (44, -18), (44, 6)], float) + o, (196, 188, 174), 3)
fill(np.array([(-40, -28), (-40, -62), (-34, -68), (-28, -60), (-22, -64), (-20, -28)], float) + o, (184, 176, 162), 2); fill(np.array([(-6, 6), (-6, -8), (0, -14), (6, -8), (6, 6)], float) + o, (70, 58, 52), 2)
o = here(1302, 2185) - [0, 2]                                       # 바위 문
t = np.linspace(0, np.pi, 16); fill(np.vstack([np.c_[-30 * np.cos(t), -46 * np.sin(t) ** .7], np.c_[15 * np.cos(t), -27 * np.sin(t)]]) + o, (240, 234, 222), 3); fill(np.array([(40, 2), (43, -30), (50, -34), (55, 2)], float) + o, (240, 234, 222), 2)
o = here(1742, 1800)                                                # 언덕에 새긴 하얀 용
t = np.linspace(0, 1, 40); body = np.c_[-70 + 130 * t, -8 - 34 * t + 13 * np.sin(t * 8)] + o; wide_ = 1 + 6 * np.sin(np.pi * np.clip(t * 1.05, 0, 1)) ** .8
fill(np.vstack([body - np.c_[t * 0, wide_], (body + np.c_[t * 0, wide_])[::-1]]), (250, 246, 236), 2); fill(np.array([(56, -44), (66, -56), (84, -50), (90, -44), (68, -38)], float) + o, (250, 246, 236), 2)
fill(np.array([(-10, -34), (-22, -74), (4, -60), (14, -70), (22, -40)], float) + o, (250, 246, 236), 2); lines([np.array(q, float) + o for q in ([(-26, -14), (-34, 2)], [(24, -22), (30, -6)])], 4)
o = here(430, 2080)                                                 # 꽃 언덕의 그네 나무
fill(np.array([(-6, 2), (-4, -34), (4, -34), (6, 2)], float) + o, (160, 124, 92), 2); t = np.linspace(0, 2 * np.pi, 40, endpoint=False)
fill(np.c_[36 * np.cos(t), 24 * np.sin(t)] * (1 + .08 * np.sin(t * 8))[:, None] + o - [0, 52], (160, 178, 118), 2); lines([np.array(q, float) + o for q in ([(16, -32), (16, -6)], [(26, -34), (26, -6)], [(14, -6), (28, -6)])], 2)
blooms = [here(430 + a * 60, 2080 + b * 46) for a, b in rng.normal(0, 1, (130, 2)) if np.hypot(a * 60, b * 46) > 14]; lines([[q, q + [0, -4]] for q in blooms], 2, .6)
o = here(1640, 2440) + [-24, 4]                                     # 석회 가마
fill(np.array([(-20, 4), (-14, -34), (14, -34), (20, 4)], float) + o, (214, 206, 192), 2); fill(np.array([(-6, 4), (-6, -8), (0, -14), (6, -8), (6, 4)], float) + o, (206, 104, 58), 1); lines([np.c_[5 * np.sin(np.linspace(0, 8, 16)) + np.linspace(0, 16, 16), -36 - np.linspace(0, 50, 16)] + o], 2, .6)
for x in (-34, -22, 22, 34):                                        # 벌통
    o = here(640, 1950) + [x, 12]; t = np.linspace(np.pi, 2 * np.pi, 12); fill(np.c_[6 * np.cos(t), 11 * np.sin(t)] + o, (222, 184, 108), 2); lines([np.array([(-5, -4), (5, -4)], float) + o], 1)
o = here(250, 1610)                                                 # 이끼 돌문
t = np.linspace(0, np.pi, 16); fill(np.vstack([np.c_[-20 * np.cos(t), -40 * np.sin(t) ** .8], np.c_[11 * np.cos(t), -29 * np.sin(t)]]) + o, (164, 180, 140), 3)
o = here(1096, 2284)                                                # 부서진 배
fill(np.array([(-28, -10), (-18, 4), (16, 5), (30, -6), (14, -5), (6, -10), (-2, -4), (-12, -9)], float) + o, (142, 108, 80), 2); lines([np.array([(-4, -5), (8, -38)], float) + o, np.array([(-4, -28), (14, -24)], float) + o], 3)
o = here(1337, 1732)                                                # 실폭포
lines([np.c_[x + 1.2 * np.sin(np.linspace(0, 5, 14) + x), np.linspace(-52, 2, 14)] + o for x in (-5, 0, 5)], 2, .75)

# 옛 전쟁의 들
RUST = (166, 118, 92)
for piece, x, z, turn, *_ in sorted((q for k in ("irontown", "irondock", "nameless", "lostvillage") for q in laid[k][1]), key=lambda one: one[2]):
    kind = piece.split(":")[0]
    if kind in ("scraphouse", "scraphigh", "ironforge", "cottage", "barn", "store", "hut", "chapel"):
        house(x, z, {"scraphigh": 1.05, "ironforge": 1.1, "barn": .95, "store": .58, "hut": .55, "chapel": 1.}.get(kind, .85), (128, 118, 112) if kind in ("ironforge", "chapel") else RUST, (222, 206, 184))
    elif kind in ("shell", "farm"):                                 # 지붕이 없는 집
        o = here(x, z); fill(np.array([(-15, 0), (-15, -16), (-8, -11), (-2, -19), (5, -10), (15, -15), (15, 0)], float) + o, (196, 184, 168), 2); fill(np.array([(-4, 0), (-4, -8), (3, -8), (3, 0)], float) + o, (92, 74, 62), 1)
o = here(960, 3888); lines([np.c_[5 * np.sin(np.linspace(0, 8, 16)) + np.linspace(0, 16, 16) + 8, -28 - np.linspace(0, 50, 16)] + o], 2, .6)      # 대장간의 연기
blooms = [(a, b) for a, b in np.c_[636 + rng.normal(0, 95, 900), 3792 + rng.normal(0, 60, 900)] if off[int(b - GZ), int(a - GX)] > 5]             # 붉은 꽃
for a, b in sorted(blooms, key=lambda q: q[1]): o = here(a, b); fill(ring(2.6, 8) * [1, 1.8] + o - [0, 3], (206, 74, 52), 1)
picks = sorted([(560 + a * 118, 3424 + b * 78) for a, b in rng.normal(0, 1, (330, 2)) if .14 < np.hypot(a, b) < 2.1], key=lambda q: q[1])          # 꽂힌 창
for n, (a, b) in enumerate(picks):
    o = here(a, b); k = rng.normal(0, 3); lines([np.array([(0, 0), (k, -24)], float) + o], 2); fill(np.array([(-2, 0), (0, -7), (2, 0)], float) + o + [k, -23], (120, 110, 104), 1)
    if n % 6 == 0: fill(np.array([(0, 0), (15, 4), (0, 9)], float) + o + [k, -21], (88, 118, 160) if a < 560 else (74, 66, 66), 1)
o = here(560, 3420); fill(np.array([(-9, 3), (-8, -30), (-2, -37), (6, -33), (9, 3)], float) + o, (206, 200, 188), 3)      # 맹세의 돌
for name, tone in (("bluecamp", (120, 152, 192)), ("blackcamp", (92, 82, 84))):                   # 두 편의 천막
    for piece, x, z, *_ in sorted((q for q in laid[name][1] if q[0].split(":")[0] in ("tent", "pavilion", "warbanner")), key=lambda one: one[2]):
        o = here(x, z); kind = piece.split(":")[0]
        if kind == "tent": fill(np.array([(-13, 2), (0, -17), (13, 2)], float) + o, tone, 2); lines([np.array([(0, -17), (0, 2)], float) + o], 1)
        elif kind == "pavilion": fill(np.array([(-18, 3), (-18, -13), (18, -13), (18, 3)], float) + o, tone, 2); fill(np.array([(-22, -12), (0, -38), (22, -12)], float) + o, tone, 2); lines([[o - [0, 38], o - [0, 48]]], 2)
        else: lines([[o, o - [0, 44]]], 2); fill(np.array([(1, -44), (17, -42), (14, -31), (17, -20), (1, -20)], float) + o, tone, 1)
o = here(1693, 3372)                                                # 무너진 대성채
fill(np.array([(-78, 12), (-78, -26), (-66, -26), (-66, -34), (-48, -34), (-42, -18), (-20, -24), (0, -14), (18, -24), (40, -20), (52, -34), (66, -34), (66, -24), (80, -20), (80, 12)], float) + o, (192, 182, 166), 3)
fill(np.array([(-16, -18), (-16, -78), (-8, -86), (0, -74), (10, -92), (20, -92), (20, -18)], float) + o, (204, 196, 180), 3); fill(np.array([(-74, -28), (-74, -58), (-66, -64), (-58, -56), (-50, -60), (-50, -28)], float) + o, (184, 174, 160), 2)
fill(np.array([(46, 12), (46, -46), (78, -46), (78, 12)], float) + o, (200, 190, 174), 2); fill(np.array([(54, 12), (54, -12), (62, -24), (70, -12), (70, 12)], float) + o, (66, 54, 50), 2)
fill(np.array([(-4, -66), (8, -66), (8, -44), (2, -50), (-4, -44)], float) + o, (120, 152, 192), 1); lines([np.array([(x, y), (x + 9, y + 1)], float) + o for x, y in ((-60, -8), (-34, -6), (-10, -34), (4, -28), (24, -8), (-66, -44))], 2, .7)
a, b = here(1246, 3319, 0) - [0, 6], here(1296, 3319, 0) - [0, 6]; t = np.linspace(0, 1, 21)     # 병사들의 다리
arch = a + (b - a) * t[:, None] - np.c_[t * 0, 9 * np.sin(np.pi * t)]; fill(np.vstack([arch - [0, 7], (arch + [0, 8])[::-1]]), (200, 188, 170), 2); lines([arch[8:13] - [0, 7], arch[8:13] + [0, 8]] + [[q - [0, 7], q + [0, 8]] for q in arch[8:13]], 2)
for x, z in ((1468, 3512), (1452, 3484), (690, 3352)):              # 투석기
    o = here(x, z); lines([np.array(p, float) + o for p in ([(-17, 2), (0, -30)], [(17, 2), (0, -30)], [(-22, 2), (22, 2)], [(-24, -14), (26, -46)])], 3); fill(np.array([(-30, -18), (-20, -21), (-17, -10), (-28, -7)], float) + o, (130, 104, 84), 2)
for x, z in ((1540, 3462), (662, 3486)):                            # 공성탑
    o = here(x, z); fill(np.array([(-12, 3), (-9, -52), (9, -52), (12, 3)], float) + o, (156, 124, 94), 2); lines([np.array([(-11, y), (11, y)], float) + o for y in (-14, -31, -45)], 1)
o = here(1588, 3398); fill(np.array([(-24, 4), (-18, -20), (0, -30), (18, -20), (24, 4)], float) + o, (176, 160, 136), 2); fill(np.array([(-9, 4), (-9, -14), (9, -14), (9, 4)], float) + o, (58, 48, 44), 2)      # 땅굴
for x, z in ((1382, 3920), (1391, 3922), (1380, 3937), (1390, 3939), (1394, 3951), (1402, 3951), (1404, 3913)):               # 이름 없는 무덤
    o = here(x, z); fill(np.array([(-4, 0), (-4, -8), (0, -12), (4, -8), (4, 0)], float) + o, (200, 194, 184), 1)
o = here(1882, 3850); fill(np.array([(-40, 4), (-34, -24), (-10, -40), (18, -38), (36, -18), (42, 4)], float) + o, (190, 180, 164), 2); fill(np.array([(-14, 4), (-12, -16), (0, -24), (13, -16), (15, 4)], float) + o, (62, 50, 46), 2)      # 오우거의 굴
lines([np.c_[x + 7 * np.sin(np.linspace(0, 2.4, 9)) * k, 8 - np.linspace(0, 30, 9)] + o for x, k in ((-46, 1), (-36, 1), (38, -1), (48, -1))], 3)
o = here(985, 3212); lines([np.array(p, float) + o for p in ([(0, 3), (-2, -22), (-16, -44)], [(-2, -22), (6, -40), (4, -58)], [(6, -40), (20, -50)], [(-9, -33), (-22, -34)], [(-1, -14), (13, -26)])], 4); lines([[o + [x, y], o + [x + 4, y - 4], o + [x + 8, y]] for x, y in ((-26, -52), (12, -60), (26, -56), (-8, -62))], 2)      # 까마귀 나무
o = here(330, 3965); fill(np.array([(-13, 3), (-10, -32), (10, -32), (13, 3)], float) + o, (196, 188, 174), 2); lines([np.array(p, float) + o for p in ([(-11, -32), (-15, -44)], [(0, -32), (0, -46)], [(11, -32), (15, -44)], [(-14, -38), (14, -38)])], 3)      # 꺼진 봉화대
o = here(640, 3790); lines([np.array([(0, 2), (0, -32)], float) + o, np.array([(-8, -23), (8, -23)], float) + o], 4)      # 언덕의 칼

for d, w in ((20, 3), (28, 1)):                                     # 다른 장과 같은 테두리. 장과 장이 만나는 데는 긋지 않는다
    lines([[(d, 0), (d, H - d), (W - d, H - d), (W - d, 0)]] if WAR else [[(d, H), (d, d), (W - d, d), (W - d, H)]] if PEAKS else [[(d, 0), (d, H)], [(W - d, 0), (W - d, H)]], w, .85)
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)
paper = np.array([236, 219, 184], np.float32) / 255 * (1 + .018 * slow[..., None] + .012 * rough[..., None] + .010 * fine[..., None])
edge = np.minimum(np.minimum(XX, W - XX), (H - YY) if WAR else YY if PEAKS else 1e6) + slow * 26 + rough * 7
paper *= (1 - .20 * np.exp(-np.clip(edge, 0, None) / 60))[..., None] * np.array([1, .97, .9], np.float32) ** np.exp(-np.clip(edge, 0, None) / 120)[..., None]
for x, y in [(W * k / 8, None) for k in range(1, 8)] + [(None, H / 4), (None, H / 2), (None, H * 3 / 4), (None, 0.)] + ([] if WAR else [(None, float(H))]):
    d = (XX - x if x is not None else YY - y) + slow * 1.5
    paper *= (1 - .07 * np.exp(-(d / 5) ** 2) + .035 * np.exp(-((d - 9) / 7) ** 2))[..., None]
paper *= wash
paper *= 1 - ink[..., None]
for i in range(3):
    paper[..., i] += SEPIA[i] * ink
done = np.clip(paper * 255, 0, 255).astype(np.uint8)
done = cv2.resize(done, (int(W / SS), int(H / SS)), interpolation=cv2.INTER_AREA)
half = done.shape[1] // 2
for i in (0, 1):
    Image.fromarray(done[:, i * half:(i + 1) * half]).save(f"{OUT}/chart_{NAME}_{i}.webp", quality=86, method=6)
print(done.shape, [os.path.getsize(f"{OUT}/chart_{NAME}_{i}.webp") // 1024 for i in (0, 1)], "KB", len(stands), "그루")
