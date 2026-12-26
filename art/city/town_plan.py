"""성 아래 도시의 자리: 숲 너머에서 성까지. 골목과 같은 좌표를 쓴다(+y가 북쪽의 성, 게임에서는 z = -y).

들길 → 해자 위의 돌다리 → 성문 → 큰 거리 → 시장 → 계단 → 성 앞마당. 집이 들어선 벽은 HOUSES에 앞면의 두 끝으로 적는다.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, p) for p in ("../forest", "../bakery", "../square", "../alley")]
from geo import fbm                   # noqa: E402
from nature import land_height        # noqa: E402

AXIS = -10.8                                       # 성문의 가운데
MOAT = (152.6, 159.4)                              # 해자가 차지하는 y
GATE = (161.0, 168.6)                              # 성문 건물의 앞과 뒤
WALLS = (-66.0, 46.0, 164.0, 268.0)                # 도시를 두른 성벽: 서, 동, 남, 북
MARKET = (-33.0, 9.0, 205.0, 238.0)                # 시장의 네모
STAIRS = (-22.4, -11.6, 238.0, 244.4)              # 성으로 오르는 계단
COURT = (-29.0, -5.0, 244.4, 252.6)                # 성 앞마당
CASTLE = np.array([-17.0, 258.0])
LOW, HIGH = -1.05, 2.75                            # 시장과 성 앞마당의 높이
WATER = -6.0
FOUNTAIN = (-13.5, 221.0)
TREES = [(-27.6, 210.6), (3.6, 232.4)]
ROAD = np.array([(-7.0, 116.6), (-8.6, 121), (-10.8, 128), (-12.2, 136), (-11.6, 144), (AXIS, 152), (AXIS, 161), (AXIS, 169), (-11.2, 176), (-10.0, 184), (-8.6, 192), (-9.0, 199), (-10.6, 206), (-12.6, 213)], float)
STREET = 3.9                                       # 큰 거리의 반폭
LANE = (-27.0, 187.4, 189.8)                       # 서쪽 샛골목: 막다른 끝의 x, 양쪽의 y
# 앞면이 거리나 시장을 보는 집들. (이름, 왼쪽 끝, 오른쪽 끝(집을 마주 보고), 깊이, 앞모습 F긴면 A박공, 층, 겉, 빛깔...)
# 서쪽 집은 마주 보면 남쪽이 왼쪽이다


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def road_at(x, y):
    """길 가운데 선까지의 거리와 길을 따라 온 거리(0~1)."""
    x, y = np.asarray(x, float), np.asarray(y, float)
    best, along = np.full(np.broadcast(x, y).shape, 1e9), np.zeros(np.broadcast(x, y).shape)
    n = len(ROAD) - 1
    for i, (a, c) in enumerate(zip(ROAD[:-1], ROAD[1:])):
        e = c - a
        t = np.clip(((x - a[0]) * e[0] + (y - a[1]) * e[1]) / (e @ e), 0, 1)
        d = np.hypot(x - a[0] - e[0] * t, y - a[1] - e[1] * t)
        along = np.where(d < best, (i + t) / n, along)
        best = np.minimum(best, d)
    return best, along


def road_x(y):
    return np.interp(y, ROAD[:, 1], ROAD[:, 0])


def profile(y):
    """길을 따라가는 땅의 높이."""
    return np.interp(y, [140, 151, 160, 170, 176, 190, 203, 210, 238], [-6.0, -4.75, -4.4, -4.25, -3.9, -2.55, -1.30, LOW, LOW])


def paved(x, y):
    """돌을 깐 길과 시장의 높이."""
    x, y = np.asarray(x, float), np.asarray(y, float)
    away = np.minimum(np.abs(x - road_x(y)) / STREET, 1.15)
    crown = -.05 * (away ** 2) * smooth(209, 203, y)                      # 거리는 가운데가 조금 높다
    r = np.hypot(x - FOUNTAIN[0], y - FOUNTAIN[1])
    return profile(y) + crown + .10 * smooth(4, 16, r) * smooth(204, 212, y) * smooth(239, 236, y)


def ground_at(x, y):
    """도시 밖의 들과, 집들 뒤의 땅."""
    x, y = np.asarray(x, float), np.asarray(y, float)
    old = land_height(x, y)
    d, _ = road_at(x, y)
    # 들길 둘레를 길 높이에 맞춘다
    k = smooth(9.0, 2.0, d) * smooth(134, 144, y)
    h = old * (1 - k) + profile(np.maximum(y, 140)) * k
    inside = smooth(160, 163, y)
    h = h * (1 - inside) + (profile(y) - .22 + smooth(240, 262, y) * 3.0) * inside
    # 해자
    side = np.minimum(y - MOAT[0], MOAT[1] - y)
    cut = smooth(-1.6, 1.5, side)
    h = h * (1 - cut) + (WATER - 1.1) * cut
    h = h - .05 * smooth(1.6, .3, d) * (y < 151)
    # 숲의 땅과 만나는 자리에서는 밑으로 숨는다. 길은 숲길 위로 이어진다
    from plan import height as forest
    near = smooth(141.5, 138.5, y)
    return h * (1 - near) + (forest(x, -y) - .35) * near
