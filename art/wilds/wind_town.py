"""바람 언덕(0.1.68)에서 정해 둔 자리. 장소마다의 조각(LAID), 큰 나무와 작은 나무를 비우는 터. 게임의 x, z와 높이(m)"""
from math import cos, sin, pi
from wood_town import strew
TOWN = (-545, 2625)
SPRINGS = [(-870, 3800, 22), (-815, 3842, 17), (-900, 3862, 15), (-850, 3905, 20)]
LEVEL = (8.81, 7.87, 7.42, 6.46)          # 온천마다의 물 높이(wind.py가 찍는 값)
TOMB = (-250, 3350, 49.9)                 # 봉분의 가운데와 널방 바닥의 높이
NEST = (-758, 2598, 160.1)
ARCH = (-452, 2288, 122.0)
EDGE = dict(wing=(-500, 3076), nest=(-758, 2572), gate=(-452, 2276))          # 벼랑의 끝(wind.py의 CLIFF, LEDGE)
H_ = lambda k, x, z, yaw: [k, x, z, yaw]
HOMES = [H_("woolhouse", -514, 2584, 1.16), H_("woolhouse_b", -572, 2584, 1.21), H_("woolhigh", -568, 2667, 1.28), H_("woolhouse_b", -526, 2674, 1.35), H_("woolhouse", -544, 2669, 1.32), H_("woolhouse_b", -498, 2591, 1.16), H_("woolhouse_b", -559, 2596, 1.19), H_("woolhouse", -530, 2634, 1.21), H_("woolhigh", -589, 2621, 1.16), H_("woolhouse", -498, 2649, 1.26), H_("woolhouse", -516, 2647, 1.24), H_("woolhouse_b", -508, 2679, 1.38), H_("woolhigh", -548, 2684, 1.41)]
LAID = {
    "wooltown": [[*TOWN], [["terracewalls", *TOWN, 0, 1, 75.0], ["weavehall", -480, 2602, 1.16]] + HOMES + [["dyerack", -478, 2622, 1.2], ["dyerack", -484, 2631, 1.2], ["dyevats", -474, 2590, 1.2], ["shearbench", -536, 2620, 1.2], ["windmast", -549, 2614, .2], ["windmast", -500, 2622, 1.1], ["windmast", -584, 2650, 2.0], ["trough", -533, 2612, 1.2], ["well", -546, 2640, .4], ["barrels", -563, 2604, 1.2], ["wagon", -547.5, 2581, .5], ["cart", -506, 2598, 1.9], ["store", -492, 2662, 1.28], ["fold", -470, 2640, 1.3]]],
    "griffin": [[NEST[0], NEST[1]], [["griffinnest", NEST[0], NEST[1], .2], ["cliffnest", *EDGE["nest"], 0, 1, 0]]],
    "windgate": [[ARCH[0], ARCH[1]], [["windarch", ARCH[0], ARCH[1], .18], ["cliffgate", *EDGE["gate"], 0, 1, 0], ["windmast", -470, 2309, .4]]],
    "singing": [[-625, 2810], [[("singstone_a", "singstone_b", "singstone_c", "singstone_a", "singstone_b")[i % 5], round(-625 + cos(a) * (11.5 + .8 * sin(i * 2.3)), 1), round(2810 + sin(a) * (11.5 + .8 * sin(i * 2.3)), 1), round(pi / 2 - a + .12 * sin(i * 5), 2)] for i, a in ((i, i / 11 * 2 * pi + .2) for i in range(11))] + [["singstone_a", -625, 2808, .5], ["windmast", -641, 2822, .3]]],
    "wingcliff": [[-500, 3076], [["cliffwing", *EDGE["wing"], 0, 1, 0], ["wingdeck", -498.2, 3074.6, -.95], ["windmast", -489, 3066, .6], ["cabin", -478, 3060, -.8]]],
    "gianttomb": [[TOMB[0], TOMB[1]], [["gianttomb", *TOMB[:2], 0, 1, TOMB[2]], ["giantbier", TOMB[0] - 17, TOMB[1], 1.571, 1, TOMB[2]], ["giantribs", -324, 3350, 0]]],
    "steam": [[-855, 3852], [["springrims", -855, 3852, 0, 1, 0], ["bathhouse", -845, 3770, -.1], ["spring", -832, 3866, 0], ["barrels", -838, 3772, .4]]],
    "tornmill": [[-235, 2690], [["tornmill", -235, 2690, .5], ["millruin", -235, 2690, .5]]],
    "fold2": [[-1340, 2560], [["chalethigh", -1352, 2546, .9], ["cheesehut", -1326, 2540, .2], ["fold", -1330, 2572, .6], ["fold", -1356, 2574, 2.4], ["shearbench", -1340, 2552, .4], ["trough", -1338, 2566, .2], ["windmast", -1345, 2536, .3]]],
    "kites": [[-300, 2975], [["kitepost", -304, 2970, .4], ["kitepost", -294, 2980, 1.2], ["kitepost", -306, 2984, 2.1], ["kitepost", -290, 2966, 3.0], ["tent", -284, 2976, -1.2], ["windmast", -299, 2960, .5]]],
    "kitchen": [[-590, 3560], [["giantkitchen", -590, 3560, .5]]],
    "still": [[-1080, 3030], [["stillbells", -1080, 3030, 0]]],
    "echo": [[-980, 2400], [["echocave", -961, 2418, -2.36]]],
}
# 큰 나무를 심지 않는 터와 작은 나무도 비우는 터: x, z, 반지름
CLEAR = []
BARE = [[*TOWN, 92], [NEST[0], NEST[1], 22], [ARCH[0], ARCH[1], 26], [-625, 2810, 26], [-500, 3076, 46], [TOMB[0], TOMB[1], 82], [-324, 3350, 40], [-855, 3852, 66], [-845, 3772, 16], [-235, 2690, 24], [-1340, 2558, 46], [-300, 2975, 40], [-590, 3560, 30], [-1080, 3030, 12], [-962, 2417, 20]]
