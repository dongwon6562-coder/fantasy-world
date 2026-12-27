"""손으로 그린 산의 지도. 마을 지도의 왼쪽에 이어 붙이는 종이다.

python chart_mountain.py <그림을 둘 폴더>      먼저 art/mountain/relief.py
출력: chart_mountain.webp. 자리의 셈은 game/notebook/chart.gd와 같고, 1미터에 9점이라 게임에서 두 배로 키워 놓는다.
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
X0, X1, PX, SS = -264., -64., 9., 2                 # SS배로 그려 줄인다
TOP, BOTTOM = -2430 / 18, 2754 / 18                 # 종이의 위아래(m). 도시 지도의 위에서 마을 지도의 아래까지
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


h = np.load(f"{BUILD}/mountain/relief.npz")["h"].astype(np.float32)
way = np.array(json.load(open(f"{ROOT}/game/mountain/way.json"))["way"]).reshape(-1, 3)
plan = json.load(open(f"{ROOT}/game/mountain/plan.json"))
GX, GZ = -440, -270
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
fade = land * step(-262, -205, seen[..., 0] + GZ)                    # 북쪽 끝은 그리다 만 듯 옅어진다
fade = np.nan_to_num(fade).astype(np.float32)
# 물감: 풀, 마른 풀, 바위. 볕은 왼쪽 위에서 든다
rock = step(.75, 1.25, tilt) * step(4, 18, Y)
paint(fade * (1 - rock) * (1 - step(20, 75, Y)), (206, 212, 166), .75, 8)
paint(fade * (1 - rock) * step(20, 75, Y), (226, 206, 158), .75, 8)
paint(fade * rock, (204, 194, 180), .8, 4)
light = (-DX * -.62 + -DZ * -.35 + .7) / np.sqrt(1 + tilt ** 2)
shade = np.clip(.62 - light, 0, 1) * 1.7
paint(np.clip(shade, 0, 1) * fade, (138, 128, 134), .85, 3)
# 바위 결: 비탈을 따라 내려가는 붓 자국
flow_u, flow_v = DX, DZ * np.sin(TILT) - (tilt ** 2) * -np.cos(TILT)  # 내리막이 화면에서 향하는 쪽
length = np.hypot(flow_u, flow_v) + 1e-5
flow_u, flow_v = -flow_u / length, np.abs(flow_v) / length
strokes = []
for _ in range(90000):
    u, v = rng.uniform(4, W - 4), rng.uniform(4, H - 4)
    i, j = int(v), int(u)
    f = fade[i, j]
    if f < .3 or tilt[i, j] < .55 or rng.random() > (rock[i, j] * .30 + np.clip(shade[i, j], 0, 1) * .55) * f:
        continue
    p = [(u, v)]
    for _ in range(int(rng.uniform(3, 8))):
        i, j = min(max(int(v), 0), H - 1), min(max(int(u), 0), W - 1)
        if not land[i, j]:
            break
        u, v = u + flow_u[i, j] * 4 + rng.normal(0, .5), v + max(flow_v[i, j], .2) * 4
        p.append((u, v))
    if len(p) > 2:
        strokes.append(p)
lines(strokes[::2], 1, .62)
lines(strokes[1::2], 2, .46)
# 능선: 앞뒤의 깊이가 끊기는 곳
depth = np.nan_to_num(seen[..., 0], nan=-60.)
jump = np.maximum(np.abs(np.diff(depth, axis=0, prepend=depth[:1])), np.abs(np.diff(depth, axis=1, prepend=depth[:, :1])))
for low, wide, power in ((2.2, .9, .8), (9., 1.7, 1.)):
    e = (jump > low) & (fade > .1)
    e = nd.binary_dilation(e, iterations=1 if low < 5 else 2)
    mark, n = nd.label(e)
    keep = np.bincount(mark.ravel()) > 90
    keep[0] = False
    draw(cv2.GaussianBlur(keep[mark].astype(np.float32), (0, 0), wide) * 1.25, power * 1.0)
# 길
road = np.vstack([[[-46, -.4, -54]], way])
clear = lambda p: [q for q in p]
m = at(road[:, 0], road[:, 1], road[:, 2])
hid = nd.map_coordinates(np.nan_to_num(seen[..., 0], nan=0), [np.clip(m[:, 1] - 3, 0, H - 1), np.clip(m[:, 0], 0, W - 1)], order=0) + GZ > road[:, 2] + 9
runs, run = [], []
for p, away in zip(m, hid):
    if away and run:
        runs.append(run)
        run = []
    elif not away:
        run.append(p)
runs.append(run)
c = np.zeros((H, W), np.uint8)
for r in runs:
    if len(r) > 1:
        cv2.polylines(c, [np.round(np.array(r)).astype(np.int32).reshape(-1, 1, 2)], False, 255, 26, cv2.LINE_AA)
road_ = cv2.GaussianBlur(c.astype(np.float32) / 255, (0, 0), 1.5)
ink *= 1 - .92 * np.clip(road_ * 1.2, 0, 1)
wash = wash * (1 - .8 * road_[..., None]) + np.array([.93, .80, .60]) * .8 * road_[..., None]
rim = (np.abs(road_ - .5) < .24) * (np.sin(np.arange(W)[None] * .07 + np.arange(H)[:, None] * .06 + slow * 5) > -.55)
draw(cv2.GaussianBlur(rim.astype(np.float32), (0, 0), .8) * 1.2, .8)


def fir(x, y, z, s):
    u, v = at(x, y, z)
    if not (24 < u < W - 24 and 90 < v < H - 10):
        return
    hh, ww = 62 * s, 17 * s
    left, right = [], []
    for i in range(5):
        for side, out in ((-1, left), (1, right)):
            out += [(u + side * ww * ((i + 1) / 5 * .98 + .04) * rng.uniform(.88, 1.1), v - hh * (1 - (i + 1) / 5) - 6 + rng.uniform(-1, 1)), (u + side * ww * ((i + 1) / 5 * .56), v - hh * (1 - (i + 1) / 5) - 10)]
    fast(np.array([(u, v - hh - 8)] + left + right[::-1]), np.array([.56, .66, .47]) * rng.uniform(.93, 1.05), (u, v))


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
    cv2.polylines(c, [q], True, 235, 2, cv2.LINE_AA, 4)
    f = (np.array(foot) - a).astype(int)
    cv2.line(c, (int(f[0]), int(f[1]) - 9), (int(f[0]), int(f[1])), 255, 3, cv2.LINE_AA)
    ink[box] = np.maximum(ink[box], c.astype(np.float32) / 255 * .92)


def ground(x, z):
    return nd.map_coordinates(soft, [np.atleast_1d(z) - GZ, np.atleast_1d(x) - GX], order=1, mode="nearest")


# 기슭의 숲: 낮고 완만한 데에 촘촘하게, 위로 갈수록 드물게
near = [tuple(p) for p in road[:, [0, 2]]]
near = np.array(near)
trees = []
for _ in range(9000):
    x, z = rng.uniform(X0, X1), rng.uniform(-255, 62)
    y = float(ground(x, z)[0])
    i, j = int(np.clip(z - GZ, 0, dz.shape[0] - 1)), int(np.clip(x - GX, 0, dz.shape[1] - 1))
    if np.hypot(dx[i, j], dz[i, j]) > .72 or y > 62 or rng.random() > (1 - y / 66) * (.30 + .7 * step(-.3, .7, slow[int(np.clip(at(x, y, z)[1], 0, H - 1)), int((x - X0) * S) % W])):
        continue
    if np.hypot(near[:, 0] - x, near[:, 1] - z).min() < 4.2 or np.hypot(x + 154.8, z + 54.8) < 10 or rng.random() > step(-255, -195, z):
        continue
    if all((x - q[0]) ** 2 + (z - q[2]) ** 2 > 3.1 ** 2 for q in trees[-1500:]):
        q = at(x, y, z)
        back = seen[int(np.clip(q[1] - 2, 0, H - 1)), int(np.clip(q[0], 0, W - 1)), 0] + GZ
        if not back > z + 3:                                         # 앞의 산등성이에 가린 나무는 뺀다
            trees.append((x, y, z))
for x, y, z in sorted(trees, key=lambda q: q[2]):
    fir(x, y, z, rng.uniform(.82, 1.12))

# 산막
o = at(-154.8, 51.1, -54.8)
P = lambda *a: np.array(a, float) * 1.5 + o
fill(P((-24, 0), (-24, -20), (24, -20), (24, 0)), (226, 200, 160))
fill(P((-31, -18), (-15, -44), (17, -44), (31, -18)), (198, 160, 104))
lines([P((x, -19), (x * .62, -43)) for x in range(-26, 30, 5)], 1, .7)
fill(P((-5, 0), (-5, -15), (6, -15), (6, 0)), (120, 88, 62), 2)
lines([P((12, -44), (14, -56), (9, -66), (16, -78))], 2, .6)
# 흔들다리
a, b = at(-172, 66, -82), at(-180, 66, -98)
t = np.linspace(0, 1, 13)[:, None]
sag = a * (1 - t) + b * t + np.c_[0 * t, 34 * t * (1 - t) * 4 * .5]
across = np.array([15, 6])
fill(np.vstack([sag - across, (sag + across)[::-1]]), (206, 172, 122), 2)
lines([[p - across, p + across] for p in sag], 3)
for e in (-1, 1):
    lines([sag + across * e - [0, 13], sag + across * e], 2)
    lines([[p + across * e, p + across * e - [0, 13]] for p in sag[::2]], 2)
    for p in (sag[0], sag[-1]):
        lines([[p + across * e + [0, 5], p + across * e - [0, 25]]], 5)
# 둥지
o = at(-214.5, 113., -55.5)
r = lambda k, f=1.: np.c_[k * np.cos(np.linspace(0, 6.3, 40)), k * .42 * f * np.sin(np.linspace(0, 6.3, 40))] + o
fill(r(44) + [0, -4], (184, 150, 106))
fill(r(29) + [0, -8], (128, 98, 72), 2)
for e in ((-9, -9), (8, -11), (0, -4)):
    fill(np.c_[7 * np.cos(np.linspace(0, 6.3, 20)), 9 * np.sin(np.linspace(0, 6.3, 20))] + o + e, (238, 228, 206), 2)
lines([[o + [c * 34 + rng.normal(0, 4), s * 14 - 4], o + [c * 50 + rng.normal(0, 7), s * 21 - 6 + rng.normal(0, 4)]] for c, s in ((np.cos(q), np.sin(q)) for q in np.linspace(0, 6.3, 46))], 3)
# 꼭대기의 돌무더기와 깃대
o = at(-237.6, 136.1, -65.6)
for dx_, dy_, k in ((-14, 0, 10), (2, 2, 11), (16, 0, 9), (-5, -12, 9), (9, -12, 8), (1, -23, 7)):
    q = np.linspace(0, 6.3, 14)
    fill(np.c_[k * np.cos(q), k * .72 * np.sin(q)] * rng.uniform(.9, 1.1, (14, 1)) + o + [dx_, dy_], (206, 196, 180), 2)
lines([[o + [1, -28], o + [1, -86]]], 4)
fill(np.array([(2, -86), (38, -79), (27, -72), (40, -64), (2, -66)], float) + o, (190, 84, 62), 2)


def wyvern(o, k):
    """꼭대기를 도는 그림자"""
    q = np.array([(0, 0), (9, -7), (30, -22), (52, -20), (74, -4), (56, -7), (48, 2), (35, -3), (26, 7), (12, 4), (8, 12), (20, 26), (14, 27), (1, 14),
                  (-6, 8), (-14, 6), (-24, 12), (-31, 4), (-44, 11), (-50, 2), (-70, 6), (-50, -12), (-28, -14), (-9, -4), (-13, -13), (-22, -17), (-13, -19), (-5, -12)], float) * k + o
    fill(q, (92, 66, 54), 3)


wyvern(at(-206, 143, -76), 2.1)
# 바람: 꼭대기를 감아 도는 줄
for x, y, z, k in ((-250, 128, -92, 1.), (-196, 98, -100, .8), (-226, 92, -20, .9), (-168, 92, -112, .7)):
    o = at(x, y, z)
    t = np.linspace(0, 1, 60)
    for off in (0, 16, 31):
        s = np.c_[t * 230 - 115 + off, off * .9 + 9 * np.sin(t * 7)]
        curl = np.linspace(0, 4.6, 30)
        end = s[-1] + np.c_[np.sin(curl), np.cos(curl) - 1] * np.linspace(20, 7, 30)[:, None]
        lines([(np.vstack([s, end]) if off != 16 else s[8:-6]) * k + o], 3, .8)

for d, w in ((30, 4), (41, 2)):                                     # 다른 두 장과 같은 테두리
    lines([[(d, d), (W - d, d), (W - d, H - d), (d, H - d), (d, d)]], w, .85)
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)
paper = np.array([236, 219, 184], np.float32) / 255 * (1 + .018 * slow[..., None] + .012 * rough[..., None] + .010 * fine[..., None])
edge = np.minimum(np.minimum(XX, W - XX), np.minimum(YY, H - YY)) + slow * 26 + rough * 7
paper *= (1 - .20 * np.exp(-np.clip(edge, 0, None) / 60))[..., None] * np.array([1, .97, .9], np.float32) ** np.exp(-np.clip(edge, 0, None) / 120)[..., None]
for x, y in ((W / 2, None), (None, H / 4), (None, H / 2), (None, H * 3 / 4)):
    d = (XX - x if x else YY - y) + slow * 1.5
    paper *= (1 - .07 * np.exp(-(d / 5) ** 2) + .035 * np.exp(-((d - 9) / 7) ** 2))[..., None]
done = np.clip((paper * wash * (1 - ink[..., None]) + SEPIA * ink[..., None]) * 255, 0, 255).astype(np.uint8)
done = cv2.resize(done, (W // SS, H // SS), interpolation=cv2.INTER_AREA)
Image.fromarray(done).save(f"{OUT}/chart_mountain.webp", quality=88, method=6)
print(done.shape, os.path.getsize(f"{OUT}/chart_mountain.webp") // 1024, "KB", len(trees), "그루")
