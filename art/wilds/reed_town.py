"""안개 갈대밭에 지은 것의 자리(0.1.75). 형식은 lord_town.py와 같다: [조각, x, z, yaw, 크기, 높이]. 물 위의 것은 높이를 적는다(마루는 물낯 + .55)"""
import os
import numpy as np
from scipy import ndimage as nd
D = np.load(os.environ.get("OUT_DIR", "/root/build") + "/wilds/reed.npz"); ox, oz = D["at"]; DECK = .55
at = lambda k, x, z: float(nd.map_coordinates(D[k], [[(z - oz) / 4], [(x - ox) / 4]], order=1)[0])
H, LV = (lambda x, z: at("H", x, z)), (lambda x, z: at("level", x, z)); r_ = lambda v: round(float(v), 2)
S, N, E_, W = 0., 3.14, 1.57, -1.57
VIL, ISLE, BELL, LOTUS, DAM, HERON, EEL, FLY, PEAT, PUMP, WRECK, MUD, HERB, SNAKE, FERRY = (-1895., 2655.), (-2345., 3005.), (-2637., 2950.), (-1530., 2035.), (-1552., 1914.), (-2070., 2330.), (-1716., 2272.), (-1735., 2950.), (-2330., 2500.), (-2826., 2574.), (-2890., 2745.), (-2590., 2720.), (-2178., 3100.), (-2512., 3257.), (-2944., 1692.)
MERE = -3.4; VY = r_(1.26 + DECK)
v = lambda n, x, z, yaw, y=VY: [n, r_(VIL[0] + x), r_(VIL[1] + z), yaw, 1, y]
fl = lambda n, x, z, yaw=0., up=0., size=1: [n, r_(x), r_(z), r_(yaw), size, r_(LV(x, z) + up)]          # 물에 뜬 것
gd = lambda n, x, z, yaw=0., up=0., size=1: [n, r_(x), r_(z), r_(yaw), size, r_(H(x, z) + up)]
A, B, C = "reedhouse_a", "reedhouse_b", "reedhouse_c"


def spread(names, c, rx, rz, k, apart, seed, ok=lambda x, z: True, make=fl):
    g = np.random.default_rng(seed); out = []
    for _ in range(4000):
        if len(out) >= k: break
        a, q = g.uniform(0, 6.283), np.sqrt(g.random()); x, z = c[0] + np.cos(a) * rx * q, c[1] + np.sin(a) * rz * q
        if ok(x, z) and all(np.hypot(x - p[1], z - p[2]) > apart for p in out): out.append(make(names[len(out) % len(names)], x, z, g.uniform(0, 6.28)))
    return out


deep = lambda d: (lambda x, z: H(x, z) < LV(x, z) - d and at("trail", x, z) > 4)
def lamps():          # 등불 길: 길을 따라 번갈아 세운 등불
    out = []
    for k, step, lo, hi in ((4, 11, 0, 999), (0, 13, 0, 80), (5, 14, 0, 120), (3, 13, 0, 110), (8, 15, 90, 150), (7, 14, 120, 212)):
        l = D[f"trail_{k}"]
        for j, i in enumerate(range(lo + 5, min(hi, len(l) - 3), step)):
            one = None
            for s in sorted(range(-5, 6), key=abs):                 # 다른 길이 합쳐지는 곳에서는 길 한가운데를 막지 않는 자리로 비킨다
                for e in ((1, -1) if j % 2 else (-1, 1)):
                    n = min(max(i + s, 2), len(l) - 3); d = l[n + 2, :2] - l[n - 2, :2]; d = d / np.hypot(*d); o = np.array([-d[1], d[0]]) * e; p = l[n, :2] + o * 1.25
                    if one is None and min(np.hypot(*(D[f"trail_{q}"][:, :2] - p).T).min() for q in range(12)) > 1.1: one = ["fenlamp", r_(p[0]), r_(p[1]), r_(np.arctan2(-o[0], -o[1])), 1, r_(l[n, 2] + (.0 if l[n, 3] > .5 else .05))]
            out.append(one)
    return out


LAMPS = lamps(); _L = D["trail_4"]
import json as _j
from pathlib import Path
_b = Path(os.environ.get("OUT_DIR", "/root/build") + "/wilds/boards.json"); BOARDS = _j.loads(_b.read_text()) if _b.exists() else []
_near = lambda q, c, r: np.hypot(q[1] - c[0], q[2] - c[1]) < r
groups = lambda rows, name, size=170: {f"{name}_{int(i)}_{int(j)}": [[r_(np.mean([q[1] for q in s])), r_(np.mean([q[2] for q in s]))], s] for i, j in {(q[1] // size, q[2] // size) for q in rows} for s in [[q for q in rows if (q[1] // size, q[2] // size) == (i, j)]]}
LAID = {
    "fenvillage": [[*VIL], [v("fenplaza", 0, 0, 0.), v("reedhall", -6, 66.3, N), v(C, -20, -42.2, S), v(C, 20, -44.2, S), v(C, 18, 44.2, N), v("fenlamp", -9.6, 1.9, -2.3), v("fenlamp", 9.6, -1.9, .8), v("fenlamp", -4.6, 30., 1.57), v("fenlamp", -3.4, 50., -1.57)]],
    "fenvillage_n": [[VIL[0], VIL[1] - 22], [v(B, -15.2, -6.9, S), v(A, 15.2, -6.2, S), v(A, -30.4, -6.3, S), v(B, 30.6, -6.9, S), v(A, -29.0, -20, E_), v(A, -15.9, -27, W), v(A, 15.6, -24, E_), v(B, 29.5, -22, W), v("peatstack", -6.9, 5.6, .3)]],
    "fenvillage_s": [[VIL[0], VIL[1] + 24], [v(A, 15.5, 6.2, N), v(B, 30.4, 7., N), v(A, -15.2, 6.2, N), v(A, 28.0, 28, W), v(B, 14.6, 24, E_), v(A, -10.6, 20, E_), v(A, 1.9, 33, W)]],
    "fenboats": [[VIL[0], VIL[1] + 10], [fl("reedboat", VIL[0] + x, VIL[1] + z, yaw) for x, z, yaw in ((-2.4, 9.2, 1.5), (6.5, 8.8, 1.7), (11.5, 3.6, .1), (-11.2, -3.5, .2), (1.5, -8.2, 1.4), (-26.6, -33, .3), (23.5, -34, 2.8), (26.5, 12.5, .5), (-3.2, 42, .2), (-44, 3.2, 1.2), (46, 9, 1.5), (-38, 22, .7))]],
    "mistisle": [[*ISLE], [["mistring", *ISLE, .3, 1, r_(H(*ISLE) - .05)], gd("crookwillow", ISLE[0] - 24, ISLE[1] - 15, .4, -.1), gd("crookwillow", ISLE[0] + 23, ISLE[1] + 18, 2.6, -.1), gd("crookwillow", ISLE[0] + 10, ISLE[1] - 30, 4.2, -.1)]],
    "leanbell": [[*BELL], [["leanbell", *BELL, 2.5, 1, r_(H(*BELL) - .15)], fl("reedwreck_b", BELL[0] + 24, BELL[1] + 14, 1.)]],
    "lotuslake": [[*LOTUS], [*[fl("lotusbed", x, z, i * 1.3) for i, (x, z) in enumerate(((-1540, 2108), (-1535, 2097.5), (-1527, 2089.5), (-1523, 2078.5), (-1528, 2068), (-1534, 2058), (-1531, 2046)))], *spread(["lotusbed_b", "lotusbed", "lotusbed_b"], LOTUS, 92, 62, 34, 11.5, 11, lambda x, z: deep(.9)(x, z) and min(np.hypot(x + 1533, z - q) for q in range(2040, 2112, 6)) > 12), fl("reedboat", -1550, 2113, .5)]],
    "beavers": [[*DAM], [fl("beaverdam", *DAM, -.64, .42, 1.25), fl("beaverlodge", DAM[0] + 9, DAM[1] - 17, .4, .2, 1.2), gd("gnawed", DAM[0] - 22, DAM[1] - 4, .7), gd("gnawed", DAM[0] - 30, DAM[1] + 9, 2.9), gd("gnawed", DAM[0] + 20, DAM[1] + 9, 4.)]],
    "heronry": [[*HERON], [*spread(["heronry_a", "heronry_c", "heronry_b"], (HERON[0] + 6, HERON[1]), 52, 52, 13, 13., 21, lambda x, z: H(x, z) < LV(x, z) + .9 and at("trail", x, z) > 6, gd), *spread(["egretstand"], (HERON[0] + 10, HERON[1]), 46, 60, 11, 5., 22, lambda x, z: -.55 < H(x, z) - LV(x, z) < .05, gd)]],
    "eelweir": [[*EEL], [fl("eelweir", *EEL, 2.36, .1, 1.45), fl("reedboat", EEL[0] + 12, EEL[1] - 2, 2.3)]],
    "flypond": [[*FLY], [*[fl("fensnag", FLY[0] + x, FLY[1] + z, yaw) for x, z, yaw in ((-28, -22, .5), (6, 4, 2.), (34, -18, 1.2), (-12, 31, 3.3), (-46, -32, 2.6))], *spread(["huskreed"], FLY, 74, 52, 16, 5., 31, lambda x, z: .9 < LV(x, z) - H(x, z) < 1.75), *spread(["lotusbed_b"], FLY, 60, 42, 10, 12., 32, deep(1.2))]],
    "peatcut": [[*PEAT], [gd("peatwall", PEAT[0] - 8, PEAT[1] - 33, .1), gd("peatwall", PEAT[0] + 8, PEAT[1] - 34, -.05), gd("peatwall", PEAT[0] + 24, PEAT[1] - 32.5, .1), gd("cabin", PEAT[0] - 34, PEAT[1] - 27, .5), gd("sledge", PEAT[0] - 17, PEAT[1] + 4, 1.4), gd("sledge", PEAT[0] + 20, PEAT[1] - 14, .4), gd("coldfire", PEAT[0] - 24, PEAT[1] - 16), *spread(["peatstack"], (PEAT[0], PEAT[1] - 2), 46, 27, 24, 6., 41, lambda x, z: H(x, z) > LV(x, z) + 4.9 and at("trail", x, z) > 2.5, gd)]],
    "fenpumps": [[*PUMP], [[q, x, z, 1.95, 1, r_(LV(x, z) + .45)] for q, x, z in (("fenpump", -2812., 2562.), ("fenpump", -2838., 2594.), ("fenpump", -2850., 2556.))]],
    "shipgrave": [[*WRECK], [fl("deadship", WRECK[0] + 2, WRECK[1] + 8, .9, .4), fl("deadship", WRECK[0] + 40, WRECK[1] - 20, 3.9, .2, .8), *[fl("reedwreck" + b, WRECK[0] + x, WRECK[1] + z, yaw, up) for b, x, z, yaw, up in (("", -22, -14, .4, 0), ("_b", 20, 29, 2.2, .1), ("", 27, 9, 5.2, -.15), ("_b", -25, 18, 1.2, .1), ("", -4, -27, 3.6, .1), ("_b", 12, -33, .9, 0), ("", -12, 39, 2.9, -.1))]]],
    "sinkmud": [[*MUD], [*[gd("mudpool" + b, MUD[0] + x, MUD[1] + z, x * .3) for b, x, z in (("", -17, -12), ("", 9, 14), ("_b", 3, -14), ("", -24, 13), ("_b", -18, 29), ("", 14, -32), ("_b", 20, -3), ("_b", -34, -4))], *[gd("mudmound", MUD[0] + x, MUD[1] + z, x) for x, z in ((-9, -27), (-27, 1), (-9, 24), (21, 10), (-38, 14), (3, -44))], gd("sunkcart", MUD[0] - 16.5, MUD[1] - 11, .7, .05)]],
    "herbhut": [[*HERB], [["herbhut", *HERB, E_, 1, r_(MERE + DECK)], fl("reedboat", HERB[0] + 3, HERB[1] + 6.6, 1.4), gd("fenlamp", HERB[0] + 13, HERB[1] - 2.2, 1.57, .05)]],
    "snakeden": [[*SNAKE], [["snakeden", *SNAKE, N, 1, r_(MERE - .1)]]],
    "fenferry": [[*FERRY], [["jetty", FERRY[0], FERRY[1] - 4, .1, 1, r_(LV(*FERRY) + .45)], gd("fenlamp", FERRY[0] + 3, FERRY[1] + 8, -1.57, .05)]],
    **groups(LAMPS, "fenlamps"), **groups([[n, x, z, 0., 1, y] for n, x, z, y in BOARDS], "fenboards"),
}
BARE = [[*VIL, 92], [*ISLE, 26], [*BELL, 30], [*DAM, 24], [*EEL, 20], [*PEAT, 50], [PUMP[0] - 6, PUMP[1], 34], [*WRECK, 60], [*MUD, 46], [*HERB, 20], [SNAKE[0], SNAKE[1], 18], [*FERRY, 16], *[[float(_L[i, 0]), float(_L[i, 1]), 9.] for i in range(0, len(_L), 7)]]
CLEAR = [[DAM[0], DAM[1], 15], [DAM[0] - 12, DAM[1] + 10, 12], [DAM[0] + 13, DAM[1] - 21, 9], [*EEL, 15], [EEL[0] - 10, EEL[1] + 12, 9], [PUMP[0] - 8, PUMP[1], 32], [*HERB, 15], [HERB[0] + 12, HERB[1], 9], [*MUD, 42], [SNAKE[0], SNAKE[1] - 6, 24], [*FERRY, 12], [HERON[0] - 14, HERON[1], 16], [WRECK[0], WRECK[1], 40]]          # 갈대를 걷어 내는 자리
