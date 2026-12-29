"""손으로 그린 동쪽 벌판과 깊은 숲의 지도. 마을 지도의 오른쪽에 이어 붙이는 종이다.

python chart_wilds.py <그림을 둘 폴더>      먼저 art/wilds/ground.py
출력: chart_wilds.webp. 자리의 셈은 game/notebook/chart.gd와 같고, 1미터에 6점이라 게임에서 세 배로 키워 놓는다.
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
X0, X1, PX, SS = 72., 604., 6., 2                 # SS배로 그려 줄인다
TOP, BOTTOM = -110., 262.                          # 종이의 위아래(m)
Z_MID, TILT = -48.5, np.radians(52)
S = PX * SS
W, H = int((X1 - X0) * S), int((BOTTOM - TOP) * S)
rng = np.random.default_rng(31)
SEPIA = np.array([58, 38, 24], np.float32) / 255


def at(x, y, z):
    return np.stack([(np.asarray(x) - X0) * S, (1377 / 18 + (np.asarray(z) - Z_MID) * np.sin(TILT) - np.asarray(y) * np.cos(TILT) - TOP) * S], -1)


def noise(scale, seed, octaves=3):
    r, out, amp = np.random.default_rng(seed), np.zeros((H, W), np.float32), 1.
    for _ in range(octaves):
        g = r.normal(0, 1, (int(H / scale) + 3, int(W / scale) + 3)).astype(np.float32)
        out += amp * cv2.resize(g, (W, H), interpolation=cv2.INTER_CUBIC)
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
            z -= .05
    return out


sys.path.insert(0, f"{ROOT}/art/wilds")
import plan as P                                    # noqa: E402

data = np.load(f"{BUILD}/wilds/ground.npz")
GX, GZ = P.X0, P.Z0
gx, gz = P.grid()
level = data["level"].astype(np.float32)
bank = np.minimum.reduce([np.hypot(gx - P.LAKE[0], gz - P.LAKE[1]) - P.LAKE[2] - 14] + [nd.distance_transform_edt(~m) - 12 for m in [
    np.isin(np.arange(gx.size).reshape(gx.shape), np.ravel_multi_index(np.clip(np.round(data[k][:, [2, 0]] - [GZ, GX]).astype(int), 0, 520).T, gx.shape)) for k in ("river", "outlet")]])
wet = ((data["H"] < level) & (bank < 0)).astype(np.float32)
h = np.where(wet > 0, level, data["H"]).astype(np.float32)
seen = see(h, GX, GZ, W, H, S, X0, 1377 / 18 - Z_MID * np.sin(TILT) - TOP, np.sin(TILT), np.cos(TILT))
land = np.isfinite(seen[..., 0])
where = [np.nan_to_num(seen[..., 0]), np.nan_to_num(seen[..., 1])]
soft = nd.gaussian_filter(h, 1.6)
dz, dx = np.gradient(soft)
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
    wash = wash * (1 - k[..., None] * (1 - np.array(color, np.float32) / 255))


def lines(polylines, wide, power=1.):
    c = np.zeros((H, W), np.uint8)
    for p in polylines:
        cv2.polylines(c, [np.round(np.asarray(p, float) * 16).astype(np.int32).reshape(-1, 1, 2)], False, 255, wide, cv2.LINE_AA, 4)
    draw(c.astype(np.float32) / 255, power)


def fill(points, tone, edge=3):
    """앞에 그리는 물건: 뒤의 선을 지우고 칠한 다음 테두리를 두른다"""
    global ink, wash
    c = np.zeros((H, W), np.uint8)
    cv2.fillPoly(c, [np.round(np.asarray(points, float) * 16).astype(np.int32).reshape(-1, 1, 2)], 255, cv2.LINE_AA, 4)
    m = c.astype(np.float32) / 255
    ink = ink * (1 - m)
    wash = wash * (1 - m[..., None]) + np.array(tone, np.float32) / 255 * m[..., None]
    lines([np.vstack([points, points[:1]])], edge)


step = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))
zz, xx = seen[..., 0] + GZ, seen[..., 1] + GX
fade = np.nan_to_num(land * step(-248, -205, zz) * step(604, 560, xx) * step(268, 215, zz) * step(84, 104, xx)).astype(np.float32)      # 가장자리는 그리다 만 듯 옅어진다
woods = P.woods(gx, gz).astype(np.float32)
water = pick(nd.gaussian_filter(wet, .7)) > .5
# 물감: 마른 풀, 숲의 짙은 풀, 물. 볕은 왼쪽 위에서 든다
paint(fade * ~water, (226, 214, 160), .75, 6)
paint(fade * ~water * pick(nd.gaussian_filter(woods, 4)), (178, 194, 146), .8, 8)
paint(fade * water, (150, 186, 196), .95, 2)
light = (-DX * -.62 + -DZ * -.35 + .7) / np.sqrt(1 + tilt ** 2)
shade = np.clip(.60 - light, 0, 1) * 2.2
paint(np.clip(shade, 0, 1) * fade * ~water, (150, 138, 124), .8, 3)
# 비탈을 따라 내려가는 붓 자국
flow_u, flow_v = -DX, np.abs(DZ * np.sin(TILT) + tilt ** 2 * np.cos(TILT))
length = np.hypot(flow_u, flow_v) + 1e-5
flow_u, flow_v = flow_u / length, flow_v / length
strokes = []
for _ in range(150000):
    u, v = rng.uniform(4, W - 4), rng.uniform(4, H - 4)
    i, j = int(v), int(u)
    if fade[i, j] < .3 or water[i, j] or tilt[i, j] < .22 or rng.random() > (.10 + np.clip(shade[i, j], 0, 1) * .6) * fade[i, j] * min(tilt[i, j] * 1.6, 1):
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
for _ in range(9000):
    u, v = rng.uniform(20, W - 20), rng.uniform(20, H - 20)
    i, j = int(v), int(u)
    if rng.random() < fade[i, j] * .8 and not water[i, j] and tilt[i, j] < .3 and slow[i, j] > -.2:
        tufts += [[(u + k * 2, v), (u + k * 4, v - 6 + abs(k) * 2)] for k in (-1, 0, 1)]
lines(tufts, 1, .55)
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
for _ in range(9000):
    u, v = rng.uniform(30, W - 30), rng.uniform(30, H - 30)
    if inside[int(v), int(u)] > 16 and fade[int(v), int(u)] > .4 and rng.random() < .55:
        t = np.linspace(-1, 1, 9)
        waves.append(np.c_[u + t * 11, v + 1.8 * np.sin(t * 5)])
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


road = data["way_road"][:, :3].copy()
road[:, 1] = nd.map_coordinates(h, [road[:, 2] - GZ, np.clip(road[:, 0] - GX, 0, 520)], order=1)
for k in ("back", "field", "lake", "farm", "stones", "woods"):
    trail(data["way_" + k], 9)
trail(np.vstack([[[72, -.6, 41.4]], road]), 17)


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


off = np.min([np.min(np.hypot(gx[::4, ::4, None] - data[k][None, None, ::6, 0], gz[::4, ::4, None] - data[k][None, None, ::6, 2]), -1) for k in data.files if k.startswith("way_")], 0)
stands = []
for z in np.arange(-246, 262, 6.2):
    for x in np.arange(90, 600, 6.2):
        a, b = x + rng.uniform(-2.6, 2.6), z + rng.uniform(-2.6, 2.6)
        i, j = int(np.clip(b - GZ, 0, 520)), int(np.clip(a - GX, 0, 520))
        if woods[i, j] < rng.uniform(.25, .75) or bank[i, j] < -6 or wet[i, j] or off[min(i // 4, 130), min(j // 4, 130)] < 5:
            continue
        u, v = at(a, h[i, j], b)
        if 24 < u < W - 24 and 70 < v < H - 20 and rng.random() < fade[int(v), int(u)] * 1.4 and np.nan_to_num(seen[int(v) - 2, int(u), 0]) + GZ < b + 6:
            stands.append((b, u, v, rng.random()))
for b, u, v, k in sorted(stands):
    tone = np.array([.62, .68, .46]) * rng.uniform(.90, 1.06)
    (fir if k < .28 else oak)(u, v, rng.uniform(.85, 1.15), tone * (.92 if k < .28 else 1))


def here(x, z, up=0.):
    return at(x, float(h[int(z - GZ), int(x - GX)]) + up, z)


ring = lambda k, n=30: np.c_[k * np.cos(np.linspace(0, 6.3, n)), k * .45 * np.sin(np.linspace(0, 6.3, n))]
# 천 년 나무
o = here(*P.GLADE)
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

for d, w in ((20, 3), (28, 1)):                                     # 다른 두 장과 같은 테두리
    lines([[(d, d), (W - d, d), (W - d, H - d), (d, H - d), (d, d)]], w, .85)
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)
paper = np.array([236, 219, 184], np.float32) / 255 * (1 + .018 * slow[..., None] + .012 * rough[..., None] + .010 * fine[..., None])
edge = np.minimum(np.minimum(XX, W - XX), np.minimum(YY, H - YY)) + slow * 26 + rough * 7
paper *= (1 - .20 * np.exp(-np.clip(edge, 0, None) / 60))[..., None] * np.array([1, .97, .9], np.float32) ** np.exp(-np.clip(edge, 0, None) / 120)[..., None]
for x, y in ((W / 4, None), (W / 2, None), (W * 3 / 4, None), (None, H / 3), (None, H * 2 / 3)):
    d = (XX - x if x else YY - y) + slow * 1.5
    paper *= (1 - .07 * np.exp(-(d / 5) ** 2) + .035 * np.exp(-((d - 9) / 7) ** 2))[..., None]
done = np.clip((paper * wash * (1 - ink[..., None]) + SEPIA * ink[..., None]) * 255, 0, 255).astype(np.uint8)
done = cv2.resize(done, (W // SS, H // SS), interpolation=cv2.INTER_AREA)
Image.fromarray(done).save(f"{OUT}/chart_wilds.webp", quality=88, method=6)
print(done.shape, os.path.getsize(f"{OUT}/chart_wilds.webp") // 1024, "KB", len(stands), "그루")
