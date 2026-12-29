"""동쪽 벌판의 배치. 다른 스크립트가 모두 여기를 본다. 단위 m, 게임 좌표(x 동쪽, z 남쪽)"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
for p in ("../alley", "../forest", "../mountain"):
    sys.path.insert(0, os.path.join(HERE, p))
from geo import fbm          # noqa: E402

GAME = os.path.join(HERE, "../../game/wilds")
OUT = os.environ.get("OUT_DIR", "/root/build") + "/wilds"
X0, Z0, SIZE = 84, -250, 520            # 새 땅의 네모. 격자는 1m
CHUNK = 40

# 큰길: 아랫마을의 밭 사이에서 언덕 고개를 넘어 다리와 망루까지
ROAD = [(80, 40), (92, 41), (108, 36), (126, 42), (142, 33), (156, 25), (170, 24), (184, 32), (203, 40), (226, 37), (252, 30), (280, 27), (308, 31), (336, 29), (362, 20),
        (383, 13), (408, 11), (432, 14), (456, 26), (482, 33), (505, 44), (516, 57)]
TRAILS = {
    "woods": [(336, 29), (333, 8), (322, -14), (318, -36), (326, -58), (318, -80), (300, -100), (296, -124), (308, -146), (334, -160), (362, -164), (392, -178), (420, -176), (446, -160), (468, -158)],
    "stones": [(252, 30), (250, 52), (262, 78), (266, 104), (258, 128), (264, 146), (272, 160)],
    "farm": [(203, 40), (210, 62), (214, 84), (220, 103)],
    "lake": [(308, 31), (322, 54), (344, 74), (366, 92), (384, 108)],
    "field": [(322, 54), (315, 68), (316, 84), (326, 98)],
    "back": [(296, -124), (270, -112), (246, -90), (238, -62), (240, -30), (236, 2), (226, 37)],
}
RIVER = [(398, -251), (404, -226), (396, -204), (404, -184), (414, -150), (404, -124), (384, -100), (378, -74), (390, -50), (408, -30), (412, -8), (407, 11), (400, 32), (404, 54), (416, 76), (424, 100)]
OUTLET = [(446, 158), (462, 178), (486, 190), (512, 204), (540, 210), (572, 226), (605, 236)]
LANE = [(58.6, 26.4), (61.6, 28.0), (63.2, 31.5), (63.7, 36.5), (67.5, 40.6), (74, 41.4), (82, 41), (90, 41), (95, 40.4)]          # 아랫마을의 밭 사이로 난 길
LAKE = (424, 130, 40)                   # 가운데와 반지름
WATER = 3.0                             # 호수의 물높이
TOWER = (520, 62, 34.0)                 # 망루의 언덕: 자리와 높이
STONES = (276, 168, 21.0)               # 선돌이 둘러선 언덕
FARM = (222, 112)                       # 버려진 농가
BATTLE = (330, 112)                     # 옛 싸움터
GLADE = (296, -128)                     # 큰 나무가 선 빈터
LAIR = (486, -162)                      # 깊은 숲 끝의 바위굴


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grid(step=1.0):
    a = np.arange(0, SIZE + step / 2, step)
    return np.meshgrid(X0 + a, Z0 + a)


def curve(points, step=.5):
    """점들을 부드럽게 잇는 선"""
    from scipy.interpolate import splev, splprep
    p = np.array(points, float)
    tck, u = splprep(p.T, s=0, k=3)
    q = np.stack(splev(np.linspace(0, 1, 4000), tck), -1)
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(q, axis=0).T))])
    t = np.arange(0, run[-1], step)
    return np.stack([np.interp(t, run, q[:, i]) for i in (0, 1)], -1)


def edge(x, z):
    """이 땅이 없을 때의 언덕. 네모의 가장자리는 여기에 이어진다(mountain.py far와 같다)"""
    from nature import land_height
    away = np.hypot(x + 60, z + 60)
    return land_height(x, -z) + smooth(300, 800, away) * (22 * fbm(x * .0045, z * .0045, 261, 3) - 10)


def village(x, z):
    """아랫마을 쪽에 이미 깔린 땅의 높이(art/lower/lower.py의 ground_at에서 길 바깥)"""
    from nature import land_height
    y = -z
    t = np.clip((x - 22) / 40, 0, 1)
    mine = .07 - 1.0 * t * t * (3 - 2 * t) + .10 * fbm(x * .11, y * .11, 301, 3)
    k = np.clip(np.maximum(np.maximum(17.4 - x, x - 84), np.maximum(-50 - y, y + 4)) / 9, 0, 1)
    return mine * (1 - k) + (land_height(x, y) + .03) * k


def woods(x, z):
    """깊은 숲의 짙기"""
    n = fbm(x * .018, z * .018, 411, 3)
    deep = smooth(-14, -44, z + 48 * n) * smooth(176, 214, x + 60 * n)
    deep = np.maximum(deep, smooth(500, 540, x + 26 * n) * smooth(20, -14, z + 20 * n))
    clear = smooth(9, 17, np.hypot(x - GLADE[0], z - GLADE[1]) + 3 * n) * smooth(9, 15, np.hypot(x - LAIR[0] + 6, z - LAIR[1]) + 3 * n)
    grove = smooth(.17, .27, fbm(x * .02 + 4, z * .02, 412, 3)) * .8 * smooth(14, 24, np.hypot(x - FARM[0], z - FARM[1])) * smooth(16, 26, np.hypot(x - STONES[0], z - STONES[1])) * smooth(14, 40, np.hypot(x - TOWER[0], z - TOWER[1])) * smooth(20, 34, np.hypot(x - BATTLE[0], z - BATTLE[1])) * smooth(14, 40, z - np.interp(x, [80, 200, 360, 520], [40, 40, 18, 50]))          # 벌판의 작은 숲들
    return np.maximum(deep, grove * smooth(100, 130, x)) * clear
