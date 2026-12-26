"""손으로 그린 지도: chart_views.gd가 찍은 종류와 방향의 그림에 펜 선, 빗금, 물감을 얹는다.

python chart.py <작업 폴더> <그림을 둘 폴더> [city]
출력: chart.webp(마을과 숲), chart_ruin.webp(찾아낸 뒤에 덧붙이는 유적). city를 붙이면 그 위에 이어 붙이는 chart_city.webp(큰 도시). 자리의 셈은 game/notebook/chart.gd와 같다.
"""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as nd

WORK, OUT = sys.argv[1:3]
CITY = "city" in sys.argv[3:]
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
X0, X1, Z0, Z1, TILT = -64., 72., -138., 41., np.radians(52)
if CITY:
    Z0, Z1 = -231.36 - 90, -231.36 + 90        # 가운데만 쓴다. 높이는 찍은 그림이 정한다
rng = np.random.default_rng(12)
kind = np.array(Image.open(f"{WORK}/m0.png"))
way = np.array(Image.open(f"{WORK}/m1.png")).astype(np.float32) / 127.5 - 1
H, W = kind.shape[:2]
PX = W / (X1 - X0)
tall = (np.round(kind[..., 2] / 255 * 16) + kind[..., 1] / 255) * 10 - 20
kind = np.where((kind[..., 0] > 3) & (kind[..., 0] < 20), 1, np.round(kind[..., 0] / 255 * 16)).astype(int)       # 가장 어두운 1은 찍을 때 뭉개진다
# 두 종류가 맞닿은 곳에는 그 사이의 값이 섞여 있다. 가까운 바른 값으로 바꾼다
sure = np.zeros((H, W), bool)
for k in range(10):
    sure |= nd.binary_opening(kind == k, np.ones((3, 3)))
mixed = ~sure & (nd.maximum_filter(kind, 5) == 7) & (nd.minimum_filter(kind, 5) <= 1)
near = nd.distance_transform_edt(~sure, return_distances=False, return_indices=True)
kind = np.where(mixed, kind[tuple(near)], kind)
SEPIA = np.array([58, 38, 24], np.float32) / 255


def at(x, z, y=0.):
    return (np.asarray(x) - X0) * PX, H / 2 + ((np.asarray(z) - (Z0 + Z1) / 2) * np.sin(TILT) - np.asarray(y) * np.cos(TILT)) * PX


def noise(scale, seed, octaves=3):
    r, out, amp = np.random.default_rng(seed), np.zeros((H, W), np.float32), 1.
    for _ in range(octaves):
        g = r.normal(0, 1, (int(H / scale) + 3, int(W / scale) + 3)).astype(np.float32)
        out += amp * cv2.resize(g, (W, H), interpolation=cv2.INTER_CUBIC)
        amp, scale = amp * .5, scale / 2
    return out


rough, slow, fine = noise(26, 1), noise(160, 2), noise(5, 3, 2)
sway = [noise(34, 4, 2) * 1.5, noise(34, 5, 2) * 1.5]
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)


def wobble(a):
    """곧은 선이 손으로 그은 것처럼 조금 흔들린다."""
    return cv2.remap(a.astype(np.float32), XX + sway[0], YY + sway[1], cv2.INTER_LINEAR)


ink = np.zeros((H, W), np.float32)             # 0 없음, 1 진한 먹
wash = np.ones((H, W, 3), np.float32)          # 종이에 곱하는 물감


def draw(mask, power=1.):
    global ink
    press = np.clip(.82 + .22 * rough, .35, 1.1)
    ink = np.maximum(ink, np.clip(mask * press * power, 0, 1))


def paint(mask, color, power=1., soft=5.):
    """물감 한 겹. 가장자리는 짙게 마르고 안쪽은 얼룩진다."""
    global wash
    m = cv2.GaussianBlur(wobble(mask), (0, 0), soft * .4)
    rim = np.clip(m - cv2.GaussianBlur(m, (0, 0), soft * 1.6), 0, 1) * 1.1
    k = np.clip(m * (.62 + .13 * slow + .10 * rough + .05 * fine) + rim * .5, 0, 1.2) * power
    wash = wash * (1 - k[..., None] * (1 - np.array(color, np.float32) / 255))


def lines(polylines, wide, power=1., closed=False):
    c = np.zeros((H, W), np.uint8)
    for p in polylines:
        cv2.polylines(c, [np.round(np.asarray(p, float) * 16).astype(np.int32).reshape(-1, 1, 2)], closed, 255, wide, cv2.LINE_AA, 4)
    draw(c.astype(np.float32) / 255, power)


def city():
    """큰 도시: 해자와 들판, 숲에서 오는 길, 지붕들."""
    kind[kind == 0] = 7
    paint((kind == 7).astype(np.float32), (222, 220, 178), .55, 40)
    sea = kind == 8
    sea &= nd.binary_dilation(nd.binary_erosion(sea, iterations=9), iterations=12)
    kind[sea] = 0
    paint(sea.astype(np.float32), (126, 168, 186), 1.05, 9)
    draw(wobble(cv2.GaussianBlur((sea ^ nd.binary_erosion(sea, iterations=2)).astype(np.float32), (0, 0), .7)) * 1.3)
    p = np.array([(-25.2, -122), (-25.8, -131), (-24, -138), (-16, -146), (-11.4, -152.6)])
    m = np.stack(at(p[:, 0], p[:, 1], -4.8), 1)
    c = np.zeros((H, W), np.uint8)
    cv2.polylines(c, [np.round(m).astype(np.int32).reshape(-1, 1, 2)], False, 255, int(2.4 * PX), cv2.LINE_AA)
    road = c.astype(np.float32) / 255 * (kind == 7)
    paint(road, (214, 178, 128), .9, 6)
    draw(wobble(cv2.GaussianBlur((np.abs(cv2.GaussianBlur(road, (0, 0), 1.2) - .5) < .2).astype(np.float32), (0, 0), .7)), .62)
    tree_round()
    houses(np.isin(kind, (1, 2, 3, 4, 5, 8, 9)))
    tufts()
    for d, w in ((30, 4), (41, 1)):
        lines([[(d, d), (W - d, d), (W - d, H - d), (d, H - d), (d, d)]], w, .85)
    save("chart_city", sheet() * wash * (1 - ink[..., None]) + SEPIA * ink[..., None])


# ---- 유적은 따로 그린다
sx, sy = at(np.array([-50., -33.]), np.array([-132., -100.]))
court = np.zeros((H, W), bool)
if not CITY:
    court[int(.088 * H):int(.187 * H), int(.176 * W):int(.309 * W)] = True
ruin = (kind == 5) & court
if not CITY:
    kind[(kind != 6) & (YY < .24 * H)] = 7
    kind[kind == 0] = 7
for k in (1, 8, 9):                            # 땅 조각의 이음매처럼 가늘고 긴 것은 버린다
    part = kind == k
    kind[part & ~nd.binary_dilation(nd.binary_erosion(part, iterations=2), iterations=3)] = 7 if k == 1 else k
kind[nd.binary_closing(kind == 1, iterations=9) & (kind == 7)] = 1


def solid(part, base):
    """건물의 선: 재질이 바뀌는 곳, 꺾인 곳, 높이가 끊긴 곳."""
    k = np.where(part, base, 0)
    n = np.where(part[..., None], way, 0)
    edge = np.zeros((H, W), np.float32)
    for ax in (0, 1):
        dk = (np.diff(k, axis=ax, prepend=0) != 0).astype(np.float32)
        dn = np.abs(np.diff(n, axis=ax, prepend=0)).sum(-1)
        dy = np.abs(np.diff(np.where(part, tall, 0), axis=ax, prepend=0))
        big = np.maximum((dy > .7) * 1., (dn > .8) * .72)
        edge = np.maximum(edge, np.maximum(dk * .62, big))
    outer = (part ^ nd.binary_erosion(part, iterations=2)).astype(np.float32)
    e = cv2.GaussianBlur(edge, (0, 0), .75) * 1.5
    small = cv2.GaussianBlur(edge, (0, 0), 7.)        # 돌 하나하나까지 그리면 새까매지므로, 빽빽한 곳은 옅게
    e = e * np.clip(1.25 - small * 2.6, .22, 1)
    draw(np.clip(wobble(e), 0, 1), .95)
    draw(np.clip(wobble(cv2.GaussianBlur(outer, (0, 0), .7)) * 1.5, 0, 1))


def hatch(mask, angle, gap, power, wide=.23):
    a = np.radians(angle)
    s = (XX * np.cos(a) + YY * np.sin(a) + rough * 1.6) / gap
    f = np.abs(s - np.round(s)) * gap
    m = np.clip(1.5 - f / wide / 2.4, 0, 1) * wobble(mask) * np.clip(.55 + slow * .3 + rough * .35, 0, 1)
    draw(m, power)


def land():
    """숲과 들판의 바탕, 길, 개울."""
    plan = json.load(open(f"{ROOT}/game/forest/plan.json"))
    paint((kind == 7).astype(np.float32), (222, 220, 178), .55, 40)
    paint(np.clip((.38 * H - YY) / 120, 0, 1) * (kind == 7), (190, 204, 160), .55, 40)       # 숲
    s = np.array(plan["stream"]).reshape(-1, 2)
    s = np.vstack([s, s[-1] + [[8, 2.4], [18, 4.0]]])
    g = lambda z: np.interp(z, [-140, -97, -80, -60, -40], [-4.6, -5.8, -4.2, -3.0, -2.2])
    mid = np.stack(at(s[:, 0], s[:, 1], g(s[:, 1])), 1)
    c = np.zeros((H, W), np.uint8)
    cv2.polylines(c, [np.round(mid).astype(np.int32).reshape(-1, 1, 2)], False, 255, int(3.6 * PX), cv2.LINE_AA)
    water = c.astype(np.float32) / 255
    paint(water, (126, 168, 186), 1.05, 9)
    bank = np.abs(cv2.GaussianBlur(water, (0, 0), 1.2) - .5) < .22
    draw(wobble(cv2.GaussianBlur(bank.astype(np.float32), (0, 0), .7)), .8)
    for off in (-.9, .1, 1.):                    # 물결
        p = mid + [0, off * PX]
        for i in range(0, len(p) - 1):
            if rng.random() < .62:
                t = np.linspace(0, .75, 9)[:, None]
                q = p[i] * (1 - t) + p[i + 1] * t + np.c_[0 * t, 2.2 * np.sin(t * 13)]
                lines([q], 2, .55)
    p = np.array(plan["path"]).reshape(-1, 2)
    north = p[np.argmin(np.abs(p - [-24.0, -113.0]).sum(1))]
    north = np.array([north, (-25.2, -122), (-25.8, -131), (-24, -138), (-16, -146), (-11.4, -152.6)])      # 큰 도시로 가는 길
    town = [(-.2, 8.), (.1, 11.), (2.9, 14), (3.4, 18), (4.4, 21), (10.7, 20.1), (15.2, 20.1), (18.6, 20.4), (22.9, 21.5), (28.4, 23.9), (31.6, 25), (36.2, 25.6), (42.2, 25.7), (47, 25.4), (50.5, 24.5), (56.4, 25.6), (62, 25.4)]
    field = [(50.3, 25.), (50.4, 31.6), (54.6, 33), (58, 36)]
    for q, y, wide in ((p, None, 1.9), (north, -4.6, 1.7), (np.array(town[4:]), -.4, 2.5), (np.array(field), -.8, 1.6)):
        m = np.stack(at(q[:, 0], q[:, 1], g(q[:, 1]) if y is None else y), 1)
        c = np.zeros((H, W), np.uint8)
        cv2.polylines(c, [np.round(m).astype(np.int32).reshape(-1, 1, 2)], False, 255, int(wide * PX), cv2.LINE_AA)
        road = c.astype(np.float32) / 255 * ((kind == 7) | (kind == 1)) * (1 - .9 * (water > .5) * (y is None))
        global wash
        wash = np.where(road[..., None] > .3, wash ** .35, wash)
        paint(road, (214, 178, 128), .9, 6)
        rim = (np.abs(cv2.GaussianBlur(road, (0, 0), 1.2) - .5) < .2) * (np.sin((XX + YY) * .16 + slow * 5) > -.35)
        draw(wobble(cv2.GaussianBlur(rim.astype(np.float32), (0, 0), .7)), .62)
    for x, _, z, *_ in np.array(plan["plants"]["step"]).reshape(-1, 6):      # 징검돌
        t = np.linspace(0, 6.3, 14)
        u, v = at(x, z, -5.7)
        lines([np.c_[u + 8 * np.cos(t), v + 5 * np.sin(t)]], 3, 1)
    # 다리
    bx, _, bz, _ = plan["bridge"]
    for i in np.linspace(-2.6, 2.6, 12):
        a, b = at(bx - .95, bz + i, -5.0), at(bx + .95, bz + i + .1, -5.0)
        lines([[a, b]], 3, .9)
    for e in (-1, 1):
        lines([[at(bx + e, bz - 2.9, -4.6), at(bx + e, bz + 2.9, -4.6)]], 4, 1)
    return plan


def fields():
    """밀밭과 배추밭의 이랑."""
    for (x0, x1, z0, z1), color, tuft in (((63.8, 72, 13., 36.), (226, 190, 104), True), ((57.2, 63., 31.4, 40.6), (166, 190, 128), False)):
        a, b = at(x0, z0, -.8), at(x1, z1, -.8)
        m = np.zeros((H, W), np.float32)
        m[int(a[1]):int(b[1]), int(a[0]):int(b[0])] = 1
        m *= kind == 7
        paint(m, color, .8, 8)
        for z in np.arange(z0 + .6, z1, 1.15 if tuft else 1.5):
            for x in np.arange(x0 + .4, x1, .62 if tuft else 1.2):
                q = np.array(at(x + rng.normal(0, .1), z + rng.normal(0, .08), -.8))
                if not (0 < q[0] < W - 12 and 12 < q[1] < H - 12) or kind[int(q[1]), int(q[0])] != 7:
                    continue
                if tuft:
                    lines([[q, q + [rng.normal(0, 2), -9 - rng.random() * 4]]], 2, .5)
                else:
                    t = np.linspace(.2, 5.2, 10)
                    lines([q + np.c_[5 * np.cos(t), 4 * np.sin(t)]], 2, .5)


def tree_round():
    """잎이 넓은 나무: 몽글몽글한 테두리와 안쪽의 굽은 선."""
    m = nd.binary_closing(kind == 6, iterations=7)
    s = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 9) + .10 * noise(15, 9, 1)
    crown = s > .52
    paint(crown.astype(np.float32), (142, 164, 98), .95, 8)
    low = np.clip((cv2.GaussianBlur(crown.astype(np.float32), (0, 0), 16) - np.roll(cv2.GaussianBlur(crown.astype(np.float32), (0, 0), 16), (-14, -10), (0, 1))) * 4, 0, 1) * crown
    paint(low, (96, 122, 78), .7, 6)
    ring = crown ^ nd.binary_erosion(crown, iterations=2)
    draw(cv2.GaussianBlur(ring.astype(np.float32), (0, 0), .8) * 1.4)
    b = noise(19, 11, 1)
    curl = (np.abs(b) < .07) & crown & (noise(30, 12, 1) > .15)
    draw(cv2.GaussianBlur(curl.astype(np.float32), (0, 0), .8), .75)
    return crown


def firs(plan):
    """바늘잎나무는 하나씩 붓펜으로 그린다. 뒤의 것부터 그려 앞의 것이 가린다."""
    global ink, wash
    rows = []
    for k in ("fir_a", "fir_b", "out_a", "out_b"):
        a = np.array(plan["plants"][k]).reshape(-1, 6)
        rows += [(z, x, y, s * (1.12 if k[-1] == "a" else .92)) for x, y, z, _, s, _ in a if X0 - 2 < x < X1 + 2 and Z0 - 2 < z < Z1]
    rows.sort()
    picked = []
    for r in rows:                             # 촘촘하면 솎는다
        if all((r[1] - q[1]) ** 2 + (r[0] - q[0]) ** 2 > 2.3 ** 2 for q in picked[-160:]):
            picked.append(r)
    wide = cv2.GaussianBlur(ruin.astype(np.float32), (0, 0), 10) > .02
    for z, x, y, s in picked:
        u, v = at(x, z, y)
        if not (30 < u < W - 30 and 60 < v < H - 4) or wide[min(int(v), H - 1), int(u)]:
            continue
        h, w = 62 * s * rng.uniform(.85, 1.15), 17 * s * rng.uniform(.9, 1.15)
        n = 5
        left, right = [], []
        for i in range(n):
            t0, t1 = i / n, (i + 1) / n
            for side, out in ((-1, left), (1, right)):
                out += [(u + side * w * (t1 * .98 + .04) * rng.uniform(.88, 1.1), v - h * (1 - t1) - 6 + rng.uniform(-1, 1) - 6 * 0), (u + side * w * (t1 * .56), v - h * (1 - t1) - 10)]
        shape = np.array([(u, v - h - 8)] + left + right[::-1])
        x0, x1, y0, y1 = int(u - w * 1.3 - 6), int(u + w * 1.3 + 6), int(v - h - 16), int(v + 8)
        x0, y0 = max(x0, 0), max(y0, 0)
        box = (slice(y0, min(y1, H)), slice(x0, min(x1, W)))
        size = ink[box].shape
        c = np.zeros(size, np.uint8)
        q = np.round((shape - [x0, y0]) * 16).astype(np.int32).reshape(-1, 1, 2)
        cv2.fillPoly(c, [q], 255, cv2.LINE_AA, 4)
        m = c.astype(np.float32) / 255
        ink[box] *= 1 - m
        green = np.array([.56, .66, .47]) * rng.uniform(.93, 1.05) + [rng.uniform(-.03, .05), 0, 0]
        side = np.clip((np.arange(size[1])[None] - (u - x0)) / w * .5 + .5, 0, 1)
        tone = green * (1.08 - .30 * side[..., None])
        wash[box] = wash[box] * (1 - m[..., None]) + tone * m[..., None]
        c[:] = 0
        cv2.polylines(c, [q], True, 235, 2, cv2.LINE_AA, 4)
        cv2.line(c, (int(u - x0), int(v - y0 - 9)), (int(u - x0), int(v - y0)), 255, 3, cv2.LINE_AA)
        for i in range(1, n):                 # 가지의 그늘
            for _ in range(3):
                a = rng.uniform(.05, .7)
                p0 = (u - x0 + w * a * i / n, v - y0 - h * (1 - (i + .75) / n) - 8)
                cv2.line(c, tuple(int(e) for e in p0), (int(p0[0] + 2.5), int(p0[1] + 5)), 170, 1, cv2.LINE_AA)
        ink[box] = np.maximum(ink[box], c.astype(np.float32) / 255 * .92)


def tufts():
    """들판의 풀 몇 포기와 언덕의 결."""
    empty = (kind == 7) & (cv2.GaussianBlur(ink, (0, 0), 9) < .02)
    for _ in range(1500):
        u, v = rng.uniform(40, W - 40), rng.uniform(60, H - 40)
        if empty[int(v), int(u)] and wash[int(v), int(u)].min() > .5:
            for d in (-4, 0, 4):
                lines_small((u + d, v), (u + d * 1.7, v - rng.uniform(5, 9)))


def lines_small(a, b):
    c = np.zeros((24, 24), np.uint8)
    o = (int(a[0]) - 12, int(a[1]) - 18)
    cv2.line(c, (int(a[0]) - o[0], int(a[1]) - o[1]), (int(b[0]) - o[0], int(b[1]) - o[1]), 150, 1, cv2.LINE_AA)
    s = (slice(o[1], o[1] + 24), slice(o[0], o[0] + 24))
    ink[s] = np.maximum(ink[s], c / 255)


def sheet():
    """오래된 양피지: 결, 얼룩, 접힌 자국."""
    base = np.array([236, 219, 184], np.float32) / 255 * (1 + .018 * slow[..., None] + .012 * rough[..., None] + .010 * fine[..., None])
    stain = np.clip(noise(420, 21, 2) - .9, 0, 1) * .12
    base = base * (1 - stain[..., None] * np.array([.5, .8, 1.2]))
    edge = np.minimum(np.minimum(XX, W - XX), np.minimum(YY, H - YY)) + slow * 26 + rough * 7
    base *= (1 - .20 * np.exp(-np.clip(edge, 0, None) / 60))[..., None] * np.array([1, .97, .9]) ** np.exp(-np.clip(edge, 0, None) / 120)[..., None]
    for x in (W / 3, W * 2 / 3):
        d = XX - x + slow * 1.5
        base *= (1 - .07 * np.exp(-(d / 5) ** 2) + .035 * np.exp(-((d - 9) / 7) ** 2))[..., None]
    for y in (H / 3, H * 2 / 3):
        d = YY - y + slow * 1.5
        base *= (1 - .07 * np.exp(-(d / 5) ** 2) + .035 * np.exp(-((d - 9) / 7) ** 2))[..., None]
    return base


def rose(u, v, r):
    """나침반 꽃. 위가 북쪽(숲)이다."""
    t = np.linspace(0, 2 * np.pi, 90)
    for k, w in ((1, 3), (.93, 1), (.5, 1)):
        lines([np.c_[u + r * k * np.cos(t), v + r * k * np.sin(t)]], w, .9)
    for i in range(8):
        a = i * np.pi / 4 - np.pi / 2
        far = r * (1.28 if i % 2 == 0 else .8)
        tip, s = np.array([u + far * np.cos(a), v + far * np.sin(a)]), .2 * r
        for e in (-1, 1):
            side = np.array([u + s * np.cos(a + e * np.pi / 4), v + s * np.sin(a + e * np.pi / 4)])
            lines([[tip, side, (u, v)]], 2)
            if e == 1:
                c = np.zeros((H, W), np.uint8)
                cv2.fillPoly(c, [np.round([tip, side, (u, v)]).astype(np.int32)], 255, cv2.LINE_AA)
                draw(c.astype(np.float32) / 255, .85)


def save(name, img, box=None):
    a = np.clip(img * 255 + rng.normal(0, .8, img.shape[:2])[..., None], 0, 255).astype(np.uint8)
    im = Image.fromarray(a)
    if box:
        im = im.crop(box)
    im.save(f"{OUT}/{name}.webp", quality=88, method=6)
    print(name, im.size, os.path.getsize(f"{OUT}/{name}.webp") // 1024, "KB")


def houses(part):
    light = np.clip(way @ np.array([.55, .55, .63]), 0, 1)
    look = {1: (214, 186, 146), 2: (196, 112, 78), 3: (240, 226, 194), 4: (178, 138, 96), 5: (196, 184, 162), 8: (150, 160, 160), 9: (190, 158, 116)}
    for k, color in look.items():
        paint(((kind == k) & part).astype(np.float32), color, .95 if k == 2 else .75, 4)
    dark = ((light < .52) & part & (kind != 1)).astype(np.float32)
    paint(dark, (150, 136, 132), .75, 4)
    solid(part & (kind != 1), kind)
    hatch(dark, 38, 8.5, .55)
    roof = ((kind == 2) & part).astype(np.float32)
    hatch(roof, 90, 11, .34)
    draw(((kind == 1) & part) * np.clip(1 - np.abs(noise(11, 31, 1)) * 14, 0, 1), .34)      # 돌바닥


if CITY:
    city()
    sys.exit()
plan = land()
fields()
crown = tree_round()
houses(np.isin(kind, (1, 2, 3, 4, 5, 8, 9)))
draw(cv2.GaussianBlur((crown & (kind != 6) & False).astype(np.float32), (0, 0), 1))
firs(plan)
tufts()
rose(*at(-51, 27), 62)
b = 30
for d, w in ((b, 4), (b + 11, 1)):
    lines([[(d, d), (W - d, d), (W - d, H - d), (d, H - d), (d, d)]], w, .85)
paper = sheet()
done = paper * wash
done = done * (1 - ink[..., None]) + SEPIA * ink[..., None]
save("chart", done)

# 유적: 같은 종이 위에 유적만 더 그린 조각
kind[ruin] = 5
ink_was, wash_was = ink.copy(), wash.copy()
houses(ruin)
done = paper * wash
done = done * (1 - ink[..., None]) + SEPIA * ink[..., None]
soft = np.clip(cv2.GaussianBlur(nd.binary_dilation(ruin, iterations=12).astype(np.float32), (0, 0), 5), 0, 1)
x0, x1, y0, y1 = int(.165 * W), int(.32 * W), int(.075 * H), int(.2 * H)
rgba = np.dstack([np.clip(done, 0, 1), soft])[y0:y1, x0:x1]
im = Image.fromarray((rgba * 255).astype(np.uint8), "RGBA")
im.save(f"{OUT}/chart_ruin.webp", quality=88, method=6)
print("chart_ruin", im.size, (x0, y0))
