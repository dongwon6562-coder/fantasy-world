"""숲의 생김새: 땅의 높이, 오솔길, 개울, 나무가 설 자리. 자리는 고도 좌표(x 오른쪽, z는 마을에서 멀어질수록 작다)."""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../alley"))
from geo import fbm, noise          # noqa: E402
from nature import land_height      # noqa: E402

WEST, EAST, NEAR, FAR = -60, 46, -40, -146          # 새로 깔 땅
WALK = (-46.0, 30.0, -39.0, -131.0)                 # 걸어 다닐 수 있는 네모
PLOT = np.array([16.0, -61.0])                      # 나중에 집을 지을 터의 한가운데
FISHING = np.array([-17.5, -97.6])
BRIDGE, DECK = 12.65, .34                           # 나무다리의 x와, 물에서 널까지의 높이
RUIN, COURT = np.array([-32.0, -121.0]), -4.6         # 옛 유적의 마당 한가운데와 그 높이. 생김새는 art/ruin이 만든다
STAIRWELL, CRACK = (-33, -31, -127, -121), (-38, -37, -113, -112)      # 땅을 뚫는 네모(x 둘, z 둘): 지하로 내려가는 계단, 지하 홀의 천장이 무너진 틈
RNG = np.random.default_rng(20)


def spline(points, step=.5):
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        n = max(2, int(np.linalg.norm(p[i + 1] - p[i]) / step))
        t = np.linspace(0, 1, n, endpoint=False)[:, None]
        out.append(.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t**2
                         + (-p[i - 1] + 3 * p[i] - 3 * p[i + 1] + p[i + 2]) * t**3))
    return np.vstack(out + [p[-2]])


# 문을 나서 들판을 건너고, 왼쪽 숲으로 들어가 개울을 징검다리로 건너, 버섯이 나는 빈터를 지나 나무다리로 돌아온다
LOOP = spline([(-4.4, -40), (-4.9, -48), (-6.5, -57), (-9.5, -65), (-15, -72), (-21, -80), (-22, -89), (-18.5, -96), (-17, -101), (-18.5, -108), (-13, -115),
               (-3, -118), (6, -114), (11, -106), (12.5, -99), (13.5, -92), (11, -82), (4, -74), (-3, -68), (-9.5, -65)])
SPUR = spline([(-4.2, -66.8), (3, -63.5), (10, -62), (16, -61)])

TRAIL = spline([(-18.5, -108), (-23.5, -110.4), (-28.5, -111.6), (-31.4, -113.6), (-32, -116)])      # 유적으로 갈라지는 희미한 샛길


def stream_z(x):
    return -99.5 + 3.2 * np.sin(np.asarray(x) * .085 + .6) + 1.2 * np.sin(np.asarray(x) * .21 + 2.0)


def water_y(x):
    return -6.05 - .006 * (np.asarray(x) + 10)


def to_line(x, z, line):
    """선까지의 거리. 점마다 가장 가까운 매듭으로 어림한다"""
    from scipy.spatial import cKDTree
    d, _ = cKDTree(line).query(np.stack([np.ravel(x), np.ravel(z)], -1))
    return d.reshape(np.shape(x))


STREAM = np.stack([np.linspace(-75, 60, 600), stream_z(np.linspace(-75, 60, 600))], -1)


def path_distance(x, z):
    return np.minimum(to_line(x, z, LOOP), to_line(x, z, SPUR))


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def stream_width(x):
    return 1.75 + .45 * noise(np.asarray(x) * .13, np.asarray(x) * 0, 31)


def height(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float)
    h = land_height(x, -z)
    wild = smooth(-58, -70, z)                       # 숲속은 울퉁불퉁하다
    d_path = path_distance(x, z)
    h = h + wild * (.55 * fbm(x * .09, z * .09, 41, 3) + .16 * fbm(x * .33, z * .33, 42, 3)) * (.25 + .75 * smooth(.6, 3.5, d_path))
    # 개울이 판 골짜기
    d = to_line(x, z, STREAM)
    w = stream_width(x)
    y = water_y(x)
    bank = 9.0 + 2.5 * fbm(x * .07, z * .07, 43, 2)
    bed = y - .42 * (1 - (np.minimum(d, w) / w) ** 2.2) - .02
    shore = y + .10 * smooth(w, w + .9, d) + .07 * noise(x * .8, z * .8, 44) * smooth(w, w + 1, d)
    low = np.where(d < w, bed, shore)
    h = low + (np.maximum(h, y + .35) - low) * smooth(w + .8, bank, d)
    # 길은 조금 패여 있다
    h = h - .07 * smooth(.95, .25, d_path) * smooth(w + .4, w + 2, d)
    # 집터는 거의 평평하다
    flat = smooth(10.5, 6.5, np.hypot(x - PLOT[0], z - PLOT[1]))
    h = h * (1 - flat) + float(land_height(PLOT[0], -PLOT[1])) * flat
    # 나무다리의 양 끝은 널과 같은 높이로 돋운다
    bz = stream_z(BRIDGE)
    k = smooth(2.4, 1.1, np.abs(x - BRIDGE - (z - bz) * .13)) * smooth(2.5, 3.1, np.abs(z - bz)) * smooth(7.0, 4.2, np.abs(z - bz))
    h = h * (1 - k) + (y + DECK) * k
    # 유적은 숲 바닥보다 조금 높은 둔덕에 있다
    k = smooth(13.5, 8.2, np.hypot((x - RUIN[0]) * .95, z - RUIN[1]))
    h = h * (1 - k) + (COURT + .05 * fbm(x * .5, z * .5, 45, 2)) * k - .05 * smooth(.8, .2, to_line(x, z, TRAIL)) * (1 - k)
    # 가장자리는 옛 땅 밑으로 들어간다
    edge = np.minimum.reduce([x - WEST, EAST - x, z - FAR])
    old = land_height(x, -z)
    k = smooth(7, 1, edge)
    return h * (1 - k) + (old - .30) * k + .11 * smooth(-45, -41, z)       # 문 앞에서는 옛 땅 위로 살짝 올라온다


def view_line(z):
    """골목에서 성을 바라보는 선. 이 둘레에는 큰 나무를 세우지 않는다"""
    away = -20 - np.asarray(z, float)
    return -2 - 14 * away / 230, 4.0 + .072 * away


def may_grow(x, z):
    """큰 나무가 설 수 있는 정도, 0에서 1"""
    c, w = view_line(z)
    edge = -63.5 - 4 * fbm(np.asarray(x) * .07, np.asarray(x) * .03, 51, 2)
    ok = (z < edge) & (np.abs(x - c) > w) & (path_distance(x, z) > 1.7) & (to_line(x, z, STREAM) > stream_width(x) + 1.0)
    ok &= np.hypot(x - PLOT[0], z - PLOT[1]) > 11.5
    ok &= np.hypot(x - 5, (z + 119)) > 7                # 버섯 빈터
    ok &= np.hypot(x - FISHING[0], z - FISHING[1]) > 4.5
    return np.where(ok, .55 + .45 * (fbm(x * .05, z * .05, 52, 2) > -.25), 0)


def trees():
    """[x, z, 종류, 크기, 돌림]"""
    out, pts = [], []
    for _ in range(14000):
        x, z = RNG.uniform(WEST + 5, EAST - 5), RNG.uniform(FAR + 5, -60)
        if RNG.random() > may_grow(x, z):
            continue
        walkable = WALK[0] < x < WALK[1] and z > WALK[3]
        gap = RNG.uniform(3.0, 4.6) if walkable else RNG.uniform(2.7, 3.6)
        if pts and np.min(np.hypot(*(np.array(pts) - (x, z)).T)) < gap:
            continue
        pts.append((x, z))
        young = RNG.random() < .22
        out.append([x, z, int(RNG.random() < .4), RNG.uniform(.42, .62) if young else RNG.uniform(.80, 1.12), RNG.uniform(0, 2 * np.pi)])
    return np.array(out)


def make_way(woods):
    """유적과 샛길에 선 나무를 걸어갈 수 없는 숲 안쪽으로 옮긴다. 나무의 차례는 그대로여서 다른 나무는 바뀌지 않는다"""
    g = np.random.default_rng(21)
    woods = woods.copy()
    x, z = woods[:, 0], woods[:, 1]
    for i in np.where((np.hypot((x - RUIN[0]) * .95, z - RUIN[1]) < 10.8) | (to_line(x, z, TRAIL) < 1.7) | (np.hypot(x + 37.5, z + 112.5) < 2.2))[0]:
        while True:
            p = np.array([g.uniform(WEST + 5, EAST - 5), g.uniform(FAR + 4, WALK[3] - 2)])
            if may_grow(*p[:, None])[0] and np.min(np.hypot(*(woods[:, :2] - p).T)) > 2.2:
                break
        woods[i, :2] = p
    return woods


def beyond():
    """걸어갈 수 없는 바깥쪽에도 숲이 이어진다. 멀리서만 보이므로 그림으로만 선다"""
    out, pts = [], []
    for _ in range(9000):
        x, z = RNG.uniform(-118, 100), RNG.uniform(-205, -62)
        c, w = view_line(z)
        if (WEST + 4 < x < EAST - 4 and z > FAR + 4) or abs(x - c) < w * 1.15:
            continue
        side = max(WEST - x, x - EAST, FAR - z, 0)
        if RNG.random() < side / 62 or z > -64 - 5 * noise(x * .06, 0, 53) - side * .12:
            continue
        if pts and np.min(np.hypot(*(np.array(pts) - (x, z)).T)) < 4.4 + side * .035:
            continue
        pts.append((x, z))
        out.append([x, z, int(RNG.random() < .4), RNG.uniform(.78, 1.15), RNG.uniform(0, 2 * np.pi)])
    return np.array(out)


def shade(x, z, woods):
    """하늘이 트인 정도: 1이면 들판, 0이면 울창한 숲 밑"""
    from scipy.spatial import cKDTree
    q = np.stack([np.ravel(x), np.ravel(z)], -1)
    d, i = cKDTree(woods[:, :2]).query(q, k=10)
    cover = (np.exp(-(d / (3.1 * woods[i, 3])) ** 2)).sum(1)
    return np.exp(-.95 * cover).reshape(np.shape(x))
