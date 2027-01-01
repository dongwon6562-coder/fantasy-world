"""고목 숲(0.1.67)에서 정해 둔 자리. 나무 위 마을의 나무와 마루와 다리, 큰 나무를 심지 않는 터, 장소마다의 조각(LAID). 게임의 x, z와 높이(m)"""
from math import atan2, cos, hypot, sin, pi
CX, CZ, CY = -470, 1030, 30.          # 높은가지 마을의 원점. 마루와 다리의 모형은 여기서 잰다
# 나무: 이름, x, z, 돌림, 마루의 높이, 마루의 반지름, 위에 선 것
TREES = [("hall", -446, 1013, .4, 40.0, 10.2, "highhall"), ("rim", -428, 1040, 1.9, 39.4, 7.6, "ringhouse"), ("far", -403, 1023, 3.1, 41.2, 7.6, "ringhouse_b"), ("square", -453, 1047, 4.4, 40.0, 8.6, ""), ("west", -501, 1028, 5.2, 40.0, 7.6, "ringhouse_b"),
         ("nest", -523, 1008, .9, 41.8, 7.4, "ringhouse"), ("low", -497, 1064, 2.6, 38.6, 7.6, "ringhouse"), ("east", -421, 1069, 3.7, 38.2, 7.4, "ringhouse_b"), ("edge", -528, 1046, 1.2, 42.0, 7.4, "ringhouse_c")]
AT = {t[0]: t for t in TREES}
GATES = {"gate_e": (-474.5, 1000.5, 38.45), "gate_w": (-487.5, 1001.5, 38.9)}          # 다리가 큰길에서 떠나는 데
BRIDGES = [("gate_e", "hall"), ("gate_w", "west"), ("hall", "square"), ("hall", "far"), ("hall", "rim"), ("rim", "far"), ("square", "rim"), ("rim", "east"), ("square", "low"), ("west", "nest"), ("west", "low"), ("nest", "edge"), ("edge", "low")]
STAIR = (75, -161, 29.3)          # 광장의 계단: 마루와 만나는 쪽(도), 도는 각, 땅의 높이


def ends(a, b):
    """다리의 두 끝: (x, 높이, z) 둘"""
    p = [(GATES[k] if k in GATES else (AT[k][1], AT[k][2], AT[k][4])) for k in (a, b)]; L = hypot(p[1][0] - p[0][0], p[1][1] - p[0][1]); w = ((p[1][0] - p[0][0]) / L, (p[1][1] - p[0][1]) / L); out = []
    for k, q, s in ((a, p[0], 1), (b, p[1], -1)): r = 0 if k in GATES else AT[k][5] - .12; out.append((q[0] + w[0] * r * s, q[2], q[1] + w[1] * r * s))
    return out


def facing(k):
    """집의 문은 가장 가까운 다리 쪽을 본다"""
    for a, b in BRIDGES:
        if k in (a, b): o = b if k == a else a; q = GATES.get(o) or AT[o][1:3]; return atan2(q[0] - AT[k][1], q[1] - AT[k][2])


LAID = {"hightown": [[CX, CZ], [["highdecks", CX, CZ, 0, 1, CY], ["highbridges", CX, CZ, 0, 1, CY]] + [[t[6], t[1], t[2], round(facing(t[0]), 3), 1, t[4]] for t in TREES if t[6]] + [["bowbench", -449.2, 1050.6, .8, 1, 40.0]]]}
def strew(pieces, x, z, r0, r1, n, seed, apart=2.2):
    """둥글게 흩어 놓는다"""
    import numpy as np
    g = np.random.default_rng(seed); out = []
    for _ in range(4000):
        q, r = g.uniform(0, 2 * pi), (r0 * r0 + (r1 * r1 - r0 * r0) * g.random()) ** .5; u = x + cos(q) * r, z + sin(q) * r
        if len(out) < n and all(hypot(u[0] - o[1], u[1] - o[2]) > apart for o in out): out.append([pieces[g.integers(len(pieces))], round(u[0], 1), round(u[1], 1), round(g.uniform(0, 6.28), 2)])
    return out


WATER = 12.6          # 잠긴 마을의 물 높이
BED = WATER - 4.45
LAID.update({
    "mother": [[-150, 1290], [["motherwood", -150, 1290, -1.15, 1, 37.55], ["motherin", -150, 1290, -1.15, 1, 37.55]]],
    "fallen": [[-545, 1330], [["fallen", -545, 1330, 2.2, 1, 15.5]]],
    "web": [[-640, 480], [["webgate_a", -634, 462, .1], ["webgate_b", -627, 486, 1.0], ["webgate_a", -641, 503, -.3], ["webgate_b", -630, 440, -.3], ["webgate_b", -648, 520, .2], ["webgate_a", -622, 424, -.5], ["webgate_b", -620, 503, 1.4], ["cocoons", -627, 471, .4], ["cocoons", -634, 492, 2.0], ["cocoons", -640, 514, 1.0], ["den", -652, 478, 1.3]]],
    "glow": [[-1150, 1010], strew(["shroom_a"], -1152, 1012, 4, 30, 9, 1, 8) + strew(["shroom_b"], -1152, 1012, 3, 36, 17, 2, 4) + strew(["shroom_c"], -1152, 1012, 2, 40, 34, 3, 3)],
    "stag": [[-1190, 610], [["bloomring", -1190, 610, .3]]],
    "face": [[-830, 870], [["stoneface", -824, 861, -.55]]],
    "treewatch": [[-390, 770], [["treewatch", -390, 770, .4, 1, 117.1]]],
    "witch": [[-120, 1610], [["witchhut", -120, 1610, -1.0], ["cauldron", -129, 1606, .4], ["barrels", -115, 1617, .8]]],
    "camp": [[-70, 470], [["sawpit", -66, 462, .2], ["logpile", -50, 474, 1.3], ["logpile", -86, 452, .5], ["logpile", -44, 462, 1.35], ["loghaul", -76, 480, .6], ["giantstump", -60, 484, 0], ["giantstump", -92, 470, 2], ["giantstump", -74, 444, 4], ["giantstump", -98, 488, 1], ["chalet", -56, 496, 2.9], ["chalethigh", -78, 500, 3.0], ["chalet", -102, 456, 1.3], ["store", -40, 486, -1.4], ["wagon", -68, 490, 1.9], ["trough", -84, 490, .3], ["barrels", -51, 489, .3]] + strew(["giantstump"], -72, 470, 26, 50, 14, 9, 7)],
    "rot": [[-340, 1810], [["rotpool", -340, 1810, .4], ["rotpool", -358, 1796, 2.2], ["rotpool", -322, 1828, 4.0]] + [["rottree", *q] for q in ((-334, 1798, .3), (-352, 1812, 2.2), (-322, 1812, 4.1), (-344, 1828, 5.5), (-366, 1806, 1.2), (-330, 1842, 3.0), (-306, 1800, .8), (-350, 1782, 4.8), (-378, 1824, 2.7), (-312, 1834, 5.9), (-362, 1842, .1), (-326, 1778, 3.6))]],
    "drowned": [[-930, 1440], [["drownbell", -930, 1440, .35, 1, BED], ["drownhouse", -911, 1421, .6, 1, BED], ["drownhouse", -947, 1418, -.5, 1, BED - .7], ["drownhouse", -900, 1448, 1.5, 1, BED - .3], ["drownhouse", -957, 1446, 1.9, 1, BED + .2], ["drownhouse", -938, 1468, 2.9, 1, BED - .9], ["drownhouse", -916, 1470, 3.5, 1, BED - .2], ["drownhouse", -972, 1426, 1.0, 1, BED - 1.2], ["drownhouse", -925, 1398, .1, 1, BED - .5]]],
    "bellman": [[-930, 1300], [["cabin", -931, 1292, 0], ["jetty", -926, 1306.5, 0, 1, 12.55], ["boat", -923.6, 1313.5, 1.45, 1, WATER - .12], ["handbell", -934.5, 1302, .2]]],
    "bearden": [[-960, 300], [["den", -960, 297, .1], ["bearbones", -959, 306, .4]]],
})

# 큰 나무를 심지 않는 터: x, z, 반지름
CLEAR = [(-470, 1036, 74), (-150, 1290, 46), (-120, 1610, 20), (-70, 470, 46), (-545, 1330, 30), (-640, 480, 30), (-1150, 1010, 30), (-1190, 610, 34), (-830, 870, 26), (-390, 770, 22), (-340, 1810, 30), (-1010, 1800, 20), (-960, 300, 16), (-930, 1302, 20)]
# 작은 나무도 비우는 데(마루와 다리 밑, 장소의 마당)
BARE = [[-470, 1036, 64]] + [[t[1], t[2], t[5] + 5.5] for t in TREES] + [[(p[0] + q[0]) / 2, (p[2] + q[2]) / 2, 8] for p, q in (ends(a, b) for a, b in BRIDGES)] + [[x, z, r] for x, z, r in ((-150, 1290, 38), (-120, 1610, 9), (-545, 1330, 14), (-830, 870, 12), (-1150, 1010, 10), (-70, 470, 42), (-1190, 610, 30), (-390, 770, 12), (-340, 1810, 30), (-960, 300, 10), (-930, 1302, 16), (-640, 480, 12))]
