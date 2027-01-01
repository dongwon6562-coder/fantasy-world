"""큰 강과 다리 도시에 지은 것의 자리. 모형은 river_places.py와 다른 *_places.py. [조각, x, z, 앞이 바라보는 쪽(0은 남쪽, pi/2는 동쪽)]. 높이를 정해 두는 것은 뒤에 1과 높이를 적는다.
거리의 집은 STREETS를 따라 늘어놓고 river.npz(땅)로 물과 겹침을 살핀다. gv python river_town.py [그림] 으로 확인"""
import os, sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__)); N, S, E_, W = 3.1416, 0., 1.5708, -1.5708
ISLE = (-1702., -236.)
STREETS = dict(          # 이름: (폭의 반, 선, 집을 놓을 쪽: 1은 가는 방향의 오른쪽, -1은 왼쪽)
    main=(3.6, [(-1626, -236), (-1606, -239), (-1590, -243), (-1576, -246), (-1535, -247.5)], (-1,)),
    north=(3.1, [(-1597, -246), (-1597.5, -280), (-1597, -309)], (-1, 1)),
    kai=(2.8, [(-1634, -250), (-1637, -275), (-1643, -296)], (1,)),
    canal=(2.7, [(-1633, -203.5), (-1604, -207.5), (-1578, -212.5), (-1552, -217.5), (-1532, -226)], (1,)),
    south=(3.1, [(-1600, -207), (-1601, -180), (-1604, -150), (-1610, -118), (-1624, -84), (-1634, -62)], (-1, 1)),
    lower=(3.0, [(-1634.5, -204), (-1640, -180), (-1647, -152), (-1641, -126), (-1636, -104)], (-1,)),
    cross=(2.8, [(-1643, -133), (-1606, -134), (-1575, -137), (-1548, -143), (-1530, -152)], (-1, 1)),
    east=(2.8, [(-1552, -217), (-1548, -190), (-1547, -165), (-1548, -143)], (-1, 1)),
    westend=(3.4, [(-1778, -236), (-1794, -229), (-1804, -205), (-1808, -182)], (-1, 1)),
    westlane=(2.7, [(-1793, -231), (-1808, -246), (-1810, -270)], (-1, 1)))
SIZE = dict(gabled_a=(4.6, 3.3), gabled_b=(4.4, 3.5), gabled_c=(5.4, 3.2), gabled_d=(5.6, 3.9))
KIND = ["gabled_a:ochre", "gabled_c", "gabled_b:rose", "gabled_a", "gabled_d:sage", "gabled_c:ochre", "gabled_b", "gabled_a:rose", "gabled_c:sage", "gabled_d:ochre", "gabled_b:sage", "gabled_c:rose"]
SQUARE = (-1576., -176., 17., 15.)          # 장터의 가운데와 반폭


def ground():
    d = np.load(os.environ.get("OUT_DIR", "/root/build") + "/wilds/river.npz"); ox, oz = d["at"]; from scipy import ndimage as nd
    return {k: (lambda x, z, a=d[k]: nd.map_coordinates(a, [(np.atleast_1d(np.asarray(z, float)) - oz) / 4, (np.atleast_1d(np.asarray(x, float)) - ox) / 4], order=1)) for k in ("H", "rd", "town", "level")}, d


def along(l, step):
    l = np.array(l, float); s = np.r_[0, np.cumsum(np.hypot(*np.diff(l, axis=0).T))]; t = np.arange(0, s[-1] + 1e-6, step); p = np.stack([np.interp(t, s, l[:, k]) for k in (0, 1)], -1); w = np.gradient(p, axis=0); return p, w / np.hypot(*w.T)[:, None]


def rect(x, z, yaw, hx, hz, k=5):
    """집이 차지한 네모의 점들. hx 옆 반, hz 앞뒤 반"""
    u, v = np.meshgrid(np.linspace(-hx, hx, k), np.linspace(-hz, hz, k)); c, s = np.cos(yaw), np.sin(yaw); return np.stack([x + u * c + v * s, z - u * s + v * c], -1).reshape(-1, 2)


def houses():
    G, _ = ground(); g = np.random.default_rng(69); out, took = [], [(-1576., -176., 0., SQUARE[2] + 1, SQUARE[3] + 1)]; lines = [(h, along(l, 1.)[0]) for h, l, _ in STREETS.values()]; n = 0
    inside = lambda p, q: (np.abs((p[:, 0] - q[0]) * np.cos(q[2]) - (p[:, 1] - q[1]) * np.sin(q[2])) < q[3] + .35) & (np.abs((p[:, 0] - q[0]) * np.sin(q[2]) + (p[:, 1] - q[1]) * np.cos(q[2])) < q[4] + .35)
    for name, (half, l, sides) in STREETS.items():
        p, w = along(l, .5)
        for side in sides:
            i = 3
            while i < len(p):
                kind = KIND[(n * 5 + len(out)) % len(KIND)]; hz, hx = SIZE[kind.split(":")[0]]; placed = False; m = min(i + int(hx / .5), len(p) - 1); q, d = p[m], w[m]; o = np.array([-d[1], d[0]]) * side; c = q + o * (half + hz + .5); yaw = np.arctan2(-o[0], -o[1]); pts = rect(c[0], c[1], yaw, hx, hz, 7)
                ok = G["rd"](*pts.T).min() > 2.6 and G["town"](*pts.T).min() > .42 and np.ptp(G["H"](*pts.T)) < 1.5 and not any(inside(pts, t).any() or inside(rect(*t, 7), (c[0], c[1], yaw, hx, hz)).any() for t in took) and all(np.hypot(*(pts[:, None] - r[None]).transpose(2, 0, 1)).min() > h - .1 for h, r in lines) and not ((np.abs(pts[:, 0] + 1545) < 52) & (np.abs(pts[:, 1] + 330) < 40)).any() and np.hypot(*(pts - [-1596, -218]).T).min() > 6
                if ok: out.append([kind, round(float(c[0]), 2), round(float(c[1]), 2), round(float(yaw), 4)]); took.append((c[0], c[1], yaw, hx, hz)); i = m + int((hx + g.choice([.35, .5, 2.4], p=[.5, .25, .25])) / .5) + 1; n += 1
                else: n += 1; i += 2
    return out


TOWN_ = houses() if os.path.exists(os.environ.get("OUT_DIR", "/root/build") + "/wilds/river.npz") else []
import river_places_data as D          # 다리 위의 집 자리


def onbridge():
    out = [["bigspan", *ISLE, 0., 1, 0.], ["islekeep", *ISLE, 0., 1, 0.]]; tint = ["", ":ochre", ":rose", ":sage"]; kind = ["spanhouse_a", "spanhouse_b", "spanhouse_c"]; n = 0
    for x, k in D.HOUSES_ON:
        if abs(abs(x) - 47.2) < .1: out.append(["spanarch" + (":ochre" if x > 0 else ""), ISLE[0] + x, ISLE[1], 0., 1, 2.4]); continue
        for e in (-1, 1): n += 1; out.append([kind[(n + k) % 3] + tint[(n * 3 + k) % 4], ISLE[0] + x, ISLE[1] + e * 5.75, S if e < 0 else N, 1, 2.4])
    return out


part = lambda f: [q for q in TOWN_ if f(q[1], q[2])]
LAID = {"bridgetown": [[-1702, -236], onbridge()], "townquay": [[-1600, -220], [["townpave", -1600., -220., 0., 1, 0.], ["quaywalls", -1600., -220., 0., 1, 0.], ["canalspan", -1600.5, -216.2, E_ + .03, 1, .72], ["canalspan", -1552., -227.5, E_ + .25, 1, .80]]],
        "townwest": [[-1800, -230], part(lambda x, z: x < -1700)], "townnorth": [[-1590, -275], part(lambda x, z: x > -1700 and z < -228)], "townmid": [[-1590, -185], part(lambda x, z: x > -1700 and -228 <= z < -150)], "townsouth": [[-1590, -115], part(lambda x, z: x > -1700 and z >= -150)]}
# ---- 거리와 장터의 살림, 다른 장소 열셋 ----
MILLS = ((-1465, -288, -2.30, 1, .17), (-1435, -312, -2.18, -1, .67), (-1405, -336, -2.06, 1, .78), (-1388, -345, -2.0, -1, .58), (-1360, -368, -1.87, 1, .46), (-1345, -372, -1.82, -1, .42), (-1305, -387, -1.68, 1, .26))


def mills():
    """물레방아 일곱. 물레가 개울의 가장자리에 걸리게 놓는다"""
    G, _ = ground(); out = []
    for i, (x, z, level, side, _) in enumerate(MILLS):
        a = np.array([MILLS[max(i - 1, 0)][:2], MILLS[min(i + 1, 6)][:2]], float); d = (a[1] - a[0]) / np.hypot(*(a[1] - a[0])); o = np.array([d[1], -d[0]]) * side; t = np.arange(0, 14, .25); q = np.array([x, z]) + np.outer(t, o); edge = t[np.argmax(G["rd"](*q.T) > 0)]; c = np.array([x, z]) + o * (edge - 1.2 + 4.55); n = -o; out.append(["watermill", round(float(c[0]), 2), round(float(c[1]), 2), round(float(np.arctan2(-n[1], n[0])), 4), 1, round(level + .85, 2)])
    return out


def lamps():
    """거리의 등불: 길의 양옆에 번갈아"""
    G, _ = ground(); out = []
    for name, (half, l, _) in STREETS.items():
        p, w = along(l, 13.); [out.append(["lamp", round(float(q[0] - d[1] * (half - .35) * e), 2), round(float(q[1] + d[0] * (half - .35) * e), 2), round(float(np.arctan2(d[1] * e, -d[0] * e)), 3)]) for i, (q, d) in enumerate(zip(p, w)) for e in [1 if i % 2 else -1] if i and G["rd"](*(q + np.array([-d[1], d[0]]) * (half - .35) * e)[:, None])[0] > 1.5 and all(np.hypot(*(along(m, 1.)[0] - (q + np.array([-d[1], d[0]]) * (half - .35) * e)).T).min() > h - .5 for k, (h, m, _) in STREETS.items() if k != name) and all(np.hypot(q[0] - o[1], q[1] - o[2]) > 6 for o in out)]
    return out


sx, sz = SQUARE[:2]; TINT = ("", ":rug", ":sage", ":canvas", ":ochre")
STALLS = [["stall" + TINT[i % 5], sx - 12 + 6. * (i % 5), sz + (11.2 if i < 5 else -11.2), N if i < 5 else S] for i in range(10) if i not in (2, 7)]
MARKET = (-1690., -101.)
LAID.update({
    "townsquare": [[sx, sz], [["halls", sx, sz, 0.], *STALLS, ["well", sx + 13.5, sz + 1, .3], ["wagon", sx - 14, sz + 1.5, 1.4], ["crates", sx - 13, sz - 4, .4], ["barrels", sx + 13, sz - 4.5, 1.1], *lamps()]],
    "floatmarket": [[*MARKET], [["marketfloat", *MARKET, 0., 1, -2.98], *[[f"marketboat_{'abc'[i % 3]}", MARKET[0] + x, MARKET[1] + z, yaw, 1, -2.98] for i, (x, z, yaw) in enumerate(((11, -7.6, 1.95), (14.5, 9.2, -1.2), (4.2, -6.4, .6), (-7.5, -1.6, 2.45), (-15, 6.5, 2.2), (-11.5, 9.8, 1.0), (-12.6, -11, 1.9), (3.5, 6.8, -2.6), (25, .8, 1.9), (-6.6, -20.5, .5)))]]],
    "cistern": [[-1545, -330], [["cistern", -1545., -330., 0., 1, -1.6]]],
    "sevenmills": [[-1385, -345], mills()],
    "rafters": [[-1745, -690], [["cabin", -1735, -690, W], ["hut", -1738, -706, -1.2], ["tent", -1744, -672, -2.0], ["logpile", -1752, -703, .3], ["logpile", -1726, -676, 1.2], ["loghaul", -1758, -682, 1.2], ["sawpit", -1724, -706, .4], ["barrels", -1747, -684, .6], ["jetty", -1769, -692, -1.5708, 1, -1.07], ["lograft", -1779, -698, .05, 1, -1.05], ["lograft", -1776, -672, -.12, 1, -1.05], ["lamp", -1760, -694, -1.57], ["netrack", -1752, -716, .8]]],
    "twinisle": [[-1985, -1440], [["shrine", -1985, -1446, 0.], ["bigwillow", -1974, -1424, .4], ["bigwillow", -1996, -1470, 2.1], ["bigwillow", -1981, -1398, 4.], ["bloomring", -1985, -1446, 0.]]],
    "turtles": [[-1947, -880], [["turtles", -1947, -880, 0., 1, -.56]]],
    "thieves": [[-1852, -520], [["tent", -1862, -514, 1.3], ["tent:sable", -1864, -527, .9], ["hut", -1874, -519, 1.5], ["crates", -1853, -527, .4], ["crates", -1850, -512, 1.9], ["barrels", -1856, -530, .2], ["coldfire", -1856, -519, 0.], ["jetty", -1838, -520, 1.5708, 1, -1.63], ["weaponrack", -1866, -520, 1.4]]],
    "lampbank": [[-1868, 196], [["lampracks", -1877, 197, -1.45], ["bigwillow", -1868, 176, 1.], ["bigwillow", -1876, 222, 3.], ["bigwillow", -1852, 212, 5.], ["shrine", -1858, 196, -1.5708], ["jetty", -1886, 184, -1.5708, 1, -4.02]]],
    "yellowfield": [[-2290, -130], [["beehouse", -2302, -142, .6], ["hives", -2284, -150, .4], ["hives", -2276, -144, .2], ["hives", -2292, -156, .6], ["swingtree", -2262, -112, 1.], ["wagon", -2290, -124, 2.]]],
    "oldduct": [[-1873, 475], [["oldduct", -1873, 475, 0., 1, 0.]]],
    "willows": [[-2200, 300], [["bigwillow", x, z, i * 1.3] for i, (x, z) in enumerate(((-2180, 262), (-2177, 286), (-2186, 314), (-2200, 338), (-2208, 300), (-2202, 272), (-2054, 276), (-2050, 306), (-2044, 334)))] + [["swingtree", -2220, 318, .5]]],
    "sunkship": [[-2246, 690], [["deadship", -2242, 690, 1.25, 1, -4.75], ["netrack", -2196, 704, .4], ["hut", -2190, 690, -1.57]]],
    "whirlpool": [[-2440, 985], [["poolrocks", -2440, 985, 0., 1, -7.18], ["greatribs", -2466, 972, .7, 1, -9.6], ["jetty", -2392, 1018, 2.3, 1, -7.18], ["hunterstand", -2380, 1046, -2.]]],
})
# 큰 나무를 심지 않고 작은 나무도 비우는 터: x, z, 반지름
BARE = [[-1800, -230, 46], [-1590, -215, 92], [-1590, -115, 66], [-1530, -250, 40], [-1545, -330, 54], [-1540, -160, 40], *[[round(q[1], 1), round(q[2], 1), 12] for q in LAID["sevenmills"][1]], [-1745, -690, 36], [-1985, -1440, 14], [-1858, -520, 17], [-1866, 196, 26], [-2290, -130, 36], [-2190, 300, 18], [-2192, 694, 14], [-2385, 1030, 16], *[[x, z, 12] for x, z in ((-1706, 538), (-1754, 520), (-1802, 502), (-1850, 484), (-1898, 466), (-1946, 448), (-1994, 430), (-2040, 412))]]
ALL_ = [q for _, w in LAID.values() for q in w]

if __name__ == "__main__":
    from PIL import Image, ImageDraw
    G, d = ground(); x, z = np.meshgrid(np.arange(-1860, -1480, .5), np.arange(-400, -40, .5)); c = np.where((G["rd"](x, z) < 0)[..., None], [90, 140, 190], np.where((G["town"](x, z) > .5)[..., None], [220, 205, 170], [150, 175, 110])).astype(np.uint8); im = Image.fromarray(c).resize((1520, 1440)); q = ImageDraw.Draw(im); P = lambda u, v: ((u + 1860) * 4, (v + 400) * 4)
    for h, l, _ in STREETS.values(): q.line([P(*p) for p in l], fill=(150, 130, 100), width=int(h * 8))
    for k, hx, hz, yaw, *_ in ALL_:
        b = k.split(":")[0]; w = SIZE.get(b, (2.4, 3.9) if "spanhouse" in b else None)
        if w: a = rect(hx, hz, yaw, w[1], w[0], 2)[[0, 1, 3, 2]]; q.polygon([P(*p) for p in a], fill=(180, 90, 60), outline=(40, 20, 10)); q.line([P(hx, hz), P(hx + np.sin(yaw) * w[0], hz + np.cos(yaw) * w[0])], fill=(255, 255, 0), width=3)
    for i in range(int(d["walls"])): q.line([P(*p) for p in d[f"wall_{i}"]], fill=(60, 60, 70), width=4)
    im.save(sys.argv[1] if len(sys.argv) > 1 else "/tmp/town.png"); print("집", len(TOWN_))
