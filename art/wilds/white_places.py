"""하얀 절벽과 나루(white.py)에 사람이 세운 것들(0.1.64). 짓는 법은 places.py와 같다. 앞은 +z.

/root/bv/bin/python art/wilds/white_places.py [조각 ...]   -> game/wilds/models/white.glb (조각을 적으면 /tmp/white_some.glb)
조각: townhouse, townhigh 나루 읍의 이층집과 삼층집, shipinn 여관 "세 돛", netloft 그물 다락, warehouse 부두의 창고(박공이 물 쪽), customs 물세를 받는 종루, quay 돌부두(x를 따라 116m), harbourcrane 사람이 바퀴를 밟아 돌리는 기중기,
     halls 지붕 있는 장터, slipway 짓고 있는 배, riverboat 돛을 감은 강배, ferryboat 줄을 당겨 건너는 나룻배, beacon 절벽 위의 하얀 봉화 등대, beehouse 벌치기의 집, hives 짚으로 엮은 벌통, swingtree 꽃 언덕의 그네와 걸상,
     riverfort 강 속의 요새, oldspan 난간이 무너진 다리, mossring 늙은 숲의 이끼 돌문, whitearch 백악의 무지개문, stack 물가에 홀로 선 하얀 기둥, limekiln 석회 가마
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import north_places as N_               # noqa: E402
from north_places import *              # noqa: F403,E402
from north_places import crag, gables, rope          # noqa: E402
from places import round_, pierced, pile, planked, boards, chimney, face, footing, window, door, bar, Side, house, framing, wheel          # noqa: E402
import places as P_                     # noqa: E402
V = lambda *a: np.array(a, float)


def quarter(piece, make):
    """make()로 지은 것을 직각으로 돌린다: 옆면(+x)이던 박공이 앞(+z)을 본다"""
    before = snapshot(piece); make(); rotate_since(piece, before)


def sign(name, x, y, z, make, long=1.5):
    """벽에서 앞으로 내민 간판"""
    put(name, "timber", beam((x, y, z), (x, y, z + long), .11, .11, 4), tone=.6); put(name, "timber", beam((x, y - .6, z), (x, y - .05, z + long * .55), .08, .08, 5), tone=.6)
    for q in (.45, .9): put(name, "iron", log((x, y - .04, z + long * q), (x, y - .26, z + long * q), .012, 1, sides=5)[0], tone=.8)
    for i in range(4): put(name, "painted", beam((x, y - .34 - i * .15, z + long * .34), (x, y - .34 - i * .15, z + long), .05, .145, 20 + i, up=UP), tone=.9)
    make(x, y - .56, z + long * .67)


def townhouse():
    house("townhouse", 4.6, 3.6, 501, floor=.5, high=2.7, upper=2.4, jut=.45, roof="tile", fronts=(-3.0, 2.2), backs=(-2.4, 1.6), ends=((.4,), (-.6,)), entry=-.5, stack=(2.6, -.6), pitch=1.15, stone_floor=True)
    pile("townhouse", (2.4, 0, -4.1), 10)


def townhigh():
    """삼층집: 위층마다 조금씩 더 나온다"""
    n = "townhigh"; g = np.random.default_rng(502); X, Z, f, h = 4.0, 3.7, .55, 2.8
    footing(n, X, Z, f, g); y = f + h
    for i, s in enumerate(sides(X, Z)):
        holes = [(s.L / 2 + q, .46, f + .8, f + 1.95) for q in ((-2.2, 2.1), (-1.6, 1.4), (.3,), ())[i]]; face(n, "wall", s.a, s.b, f, y, s.out, 2.3, .9, 60 + i, rough=.05); bar(n, s, 0, y - .1, s.L, y - .1, .24, .16, i)
        for q in holes: window(n, s, q[0], q[1], q[2], q[3], g)
    door(n, sides(X, Z)[0], X - .1, .55, f + 2.1, g, lo=f); put(n, "rock", turn(block((1.8, .24, 1.0), 63, sub=3), .02, (-.1, f - .3, Z + .62)), tone=.75)
    for k in range(2):
        X0, Z0_, X, Z = X, Z, X + .14, Z + .42; y0 = y + .1; y = y0 + (2.45, 2.2)[k]
        for x in np.arange(-X0 + .1, X0, .62):
            for s in (-1, 1): put(n, "timber", beam((x, y0 - .08, s * (Z0_ - .3)), (x, y0 - .08, s * (Z + .1)), .16, .18, int(x * 9 + k), size=.9), tone=.6)
        skin(n, "plank", np.array([[(-X, y0, -Z), (-X, y0, Z)], [(X, y0, -Z), (X, y0, Z)]], float), 1.5, out=-UP, tone=.4)
        for i, s in enumerate(sides(X, Z)):
            m = max(2, round(s.L / 2.5)); holes = [((q + .5) / m * s.L, .42, y0 + .7, y0 + 1.7) for q in range(m)]; face(n, "plaster" if k == 0 else "white", s.a, s.b, y0, y, s.out, 1.8, .92, 70 + i + 5 * k); framing(n, s, y0, y, g, holes, 1.15)
            for q in holes: window(n, s, q[0], q[1], q[2], q[3], g, k == 0)
    ridge = y + Z * 1.25; before = None
    for e in (-1, 1):
        s = Side((e * X, e * Z), (e * X, -e * Z), (e, 0)); face(n, "white", s.a, s.b, y - .12, ridge, s.out, 1.8, .88, 90 + e, top=lambda t: y - .1 + (ridge - y) * (1 - abs(t * 2 - 1)), dark=False); bar(n, s, 0, y, s.L, y, .22, .14, 5); bar(n, s, s.L / 2, y, s.L / 2, ridge - .1, .18, .10, 6)
        for k in (-1, 1): bar(n, s, s.L / 2 + k * s.L * .47, y + .05, s.L / 2, ridge - .06, .2, .12, 7 + k); bar(n, s, s.L / 2 + k * s.L * .28, y, s.L / 2 + k * s.L * .28, y + (ridge - y) * .42, .14, .08, 9 + k)
        window(n, s, s.L / 2, .34, y + .8, y + 1.7, g, False)
    boards(n, X, Z, y + .05, ridge + .05, g, surface="tile"); chimney(n, -2.4, .5, y - .2, ridge + .8, g); solid(n, (0, y / 2 - .4, 0), (8.2, y + .8, 7.6)); solid(n, (0, 6, 0), (2 * X, 5.2, 2 * Z)); solid(n, (0, y + 1.2, 0), (2 * X, 2.6, Z))


def shipinn():
    """여관 "세 돛": 긴 이층집과 앞으로 나온 박공, 돛배 간판, 앞마당의 탁자"""
    n = "shipinn"; g = np.random.default_rng(503)
    house(n, 9.2, 4.4, 503, floor=.5, high=3.1, upper=2.7, jut=.5, roof="tile", fronts=(-7.4, -5.2, 3.4, 5.6, 7.6), backs=(-6.5, -3, 1.2, 5.6), ends=((-1.8, 1.6), (.2,)), entry=-.6, stack=(6.0, -.7), pitch=1.0, stone_floor=True); chimney(n, -6.2, .8, 7.2, 12.4, g)
    y1 = 6.4; X, Z = 2.5, 6.3; ridge = y1 + 3.1          # 앞으로 나온 박공방. 기둥 둘이 받친다
    for x in (-X + .15, X - .15): put(n, "timber", beam((x, -.2, Z - .2), (x, 3.7, Z - .2), .3, .3, int(x * 9)), tone=.6); solid(n, (x, 1.6, Z - .2), (.4, 3.6, .4))
    for s, L in ((Side((-X, Z), (X, Z), (0, 1)), 5.0), (Side((X, Z), (X, 4.4), (1, 0)), 1.9), (Side((-X, 4.4), (-X, Z), (-1, 0)), 1.9)):
        holes = [(1.45, .5, 4.4, 5.6), (3.55, .5, 4.4, 5.6)] if L > 3 else []; face(n, "white", s.a, s.b, 3.7, y1, s.out, 1.8, .92, 40, dark=False); framing(n, s, 3.7, y1, g, holes, 1.2)
        for q in holes: window(n, s, q[0], q[1], q[2], q[3], g)
    s = Side((-X, Z), (X, Z), (0, 1)); face(n, "white", s.a, s.b, y1 - .1, ridge, s.out, 1.8, .9, 44, top=lambda t: y1 + (ridge - y1) * (1 - abs(2 * t - 1)), dark=False); bar(n, s, 2.5, y1, 2.5, ridge - .1, .18, .1, 6); bar(n, s, 0, y1, 5, y1, .22, .14, 7); window(n, s, 2.5, .36, y1 + .7, y1 + 1.5, g, False)
    for k in (-1, 1):
        bar(n, s, 2.5 + k * 2.45, y1, 2.5, ridge - .05, .2, .12, 8 + k); m = 13
        for j in range(m):          # 박공방의 지붕
            f0, f1 = j / m, (j + 1.2) / m
            for i in range(24):
                z = Z + .5 - i * .27; top = 11.0
                put(n, "tile", beam((k * 2.95 * f0, ridge + .12 - (ridge - y1) * 1.18 * f0, z), (k * 2.95 * f1, ridge + .12 - (ridge - y1) * 1.18 * f1, z), .255, .035, i * 3 + j, up=V(k * .8, .7, 0), wear=0), tone=g.uniform(.55, 1))
    skin(n, "plank", np.array([[(-X, 3.72, 4.3), (-X, 3.72, Z)], [(X, 3.72, 4.3), (X, 3.72, Z)]], float), 1.5, out=-UP, tone=.4)
    def ship(x, y, z):          # 돛 셋을 단 배
        for e in (-1, 1):
            put(n, "gold", turn(stone((.03, .09, .52), 3, sub=2), 0, (x + e * .035, y - .15, z)), tone=.9)
            for i, h in enumerate((.18, .24, .16)): put(n, "gold", beam((x + e * .035, y - .1, z - .17 + i * .17), (x + e * .035, y - .1 + h, z - .17 + i * .17), .02, .12, i, wear=0), tone=1)
    sign(n, 4.6, 3.4, 4.6, ship, 1.7)
    for x in (-8.0, -4.8, 4.0, 7.0):
        put(n, "plank", beam((x, .78, 7.4), (x + 2.0, .78, 7.4), .75, .06, 7), tone=.8); solid(n, (x + 1, .4, 7.4), (2.0, .9, 1.7))
        for q in (.25, 1.75): put(n, "timber", beam((x + q, -.1, 7.4), (x + q, .75, 7.4), .1, .5, 8, up=(0, 0, 1.)), tone=.6)
        for z in (6.65, 8.15):
            put(n, "plank", beam((x, .46, z), (x + 2.0, .46, z), .30, .05, 9), tone=.75)
            for q in (.25, 1.75): put(n, "timber", beam((x + q, -.1, z), (x + q, .44, z), .07, .22, 8, up=(0, 0, 1.)), tone=.6)


def hoist(n, y, z):
    """박공 끝의 도르래와 매달린 짐"""
    put(n, "timber", beam((0, y, z - 1.2), (0, y, z + 1.5), .22, .24, 3), tone=.6); ring(n, "timber", (0, y - .26, z + 1.3), [(0, -.05), (.16, -.05), (.12, 0), (.16, .05), (0, .05)], 14, .6, 0)
    put(n, "rope", log((0, y - .3, z + 1.45), (0, 2.4, z + 1.45), .022, 3, sides=5)[0], tone=.7); put(n, "sack", turn(stone((.8, .75, .7), 4, sub=3), .3, (0, 2.0, z + 1.45)), tone=.7)


def warehouse():
    n = "warehouse"; g = np.random.default_rng(504)
    def make():
        X, Z, f, h, u = 5.6, 4.3, .4, 3.3, 2.9; y1, y2 = f + h, f + h + u; ridge = y2 + Z * 1.15
        for i, s in enumerate(sides(X, Z)):
            big = [(s.L / 2, 1.3, f, f + 2.7)] if i == 2 else []; face(n, "wall", s.a, s.b, -2.2, y1, s.out, 2.3, .85, 10 + i, rough=.05)
            for q in np.arange(.4, s.L, 2.6): put(n, "rock", turn(block((.6, 3.4, .5), int(q * 9 + i), sub=3), np.arctan2(s.out[0], s.out[1]), s.at(q, 1.5, .05)), tone=.75)
            for q in ((-3, 0, 3), (-3, 0, 3), (), ())[i]: window(n, s, s.L / 2 + q, .36, f + 1.7, f + 2.5, g, False)
            if i == 2:          # 물 쪽의 큰 문과 이층의 짐문
                for lo, hi, w in ((f, f + 2.7, 1.3), (y1 + .2, y1 + 2.2, .9)):
                    skin(n, "dark", np.array([[s.at(s.L / 2 - w, lo, .03), s.at(s.L / 2 - w, hi, .03)], [s.at(s.L / 2 + w, lo, .03), s.at(s.L / 2 + w, hi, .03)]]), out=s.o3, tone=.2)
                    for e in (-1, 1):
                        for k in range(5): bar(n, s, s.L / 2 + e * (w + .12 + k * .23 * w / 1.2), lo + .05, s.L / 2 + e * (w + .12 + k * .23 * w / 1.2), hi - .05, .22 * w / 1.2, .05, k, .6 + .06 * k, "painted", .16)
                        bar(n, s, s.L / 2 + e * (w + .02), lo - .05, s.L / 2 + e * (w + .02), hi + .1, .2, .2, 5, .6, off=.06)
                    bar(n, s, s.L / 2 - w - .3, hi + .1, s.L / 2 + w + .3, hi + .1, .24, .22, 6, .6, off=.07)
            planked(n, s, y1, y2, g, surface="timber", holes=[(s.L / 2, .9, y1 + .2, y1 + 2.2)] if i == 2 else ())
            bar(n, s, 0, y1, s.L, y1, .28, .2, i, off=.05)
            for q in np.linspace(.1, s.L - .1, 5): bar(n, s, q, y1, q, y2, .2, .13, int(q * 7), .45, off=.06)
        gables(n, X, Z, y2, ridge, g, "timber"); boards(n, X, Z, y2 + .05, ridge + .05, g, surface="tile", gable=.8); solid(n, (0, y2 / 2 - .8, 0), (2 * X, y2 + 1.6, 2 * Z)); solid(n, (0, y2 + 1.2, 0), (2 * X, 2.6, Z))
    quarter(n, make); hoist(n, 9.6, 5.6)
    for i, (x, z, k) in enumerate(((-3.4, 6.5, 0), (-2.7, 7.1, 0), (-3.1, 6.7, 1), (3.0, 6.6, 0), (3.8, 6.9, 0))): barrel(n, (x, .5 + .92 * k, z), seed=i)
    for i in range(7): put(n, "sack", turn(stone((.75, .38, .5), i, sub=3), g.uniform(0, 3), (2.6 + .5 * (i % 3), .16 + .3 * (i // 3), 8.0 + .1 * (i % 2))), tone=g.uniform(.6, 1))


def netloft():
    """그물 다락: 아래는 트여 있고 위에는 그물을 넌다"""
    n = "netloft"; house(n, 5.0, 3.8, 505, floor=.45, high=2.7, upper=2.5, jut=.4, roof="shingle", fronts=(-3.2, 2.4), backs=(-2, 2), ends=((0,), (.4,)), entry=0., stack=(3.0, -.4), pitch=1.05, gable="timber"); g = np.random.default_rng(6)
    for x in (-4.4, 0, 4.4): put(n, "timber", log((x, 5.2, 4.2), (x, 5.35, 6.3), .07, int(x), sides=7)[0], tone=.6)
    put(n, "timber", log((-4.8, 5.4, 6.1), (4.8, 5.4, 6.1), .06, 3, sides=7)[0], tone=.6)
    for i in range(34):          # 늘어뜨린 그물
        x = -4.4 + i * .265; d = 1.7 + .5 * np.sin(i * .35) + .1 * g.random(); put(n, "rope", log((x, 5.4, 6.1), (x + .12 * np.sin(i), 5.4 - d, 6.15), .008, i, sides=3, ends=False)[0], tone=.5)
        for k in range(6):
            if i < 33: put(n, "rope", log((x, 5.2 - k * .28, 6.12), (x + .265, 5.14 - k * .28 - .05 * (i % 2), 6.12), .006, k, sides=3, ends=False)[0], tone=.5)
    for i in range(9): put(n, "cap", turn(stone((.14, .11, .14), i, sub=2), i, (-4 + i, 3.55 + .3 * np.sin(i), 6.16)), tone=.9)


def customs():
    """물세를 받는 집: 네모난 돌탑과 종, 뾰족한 푸른 지붕"""
    n = "customs"; g = np.random.default_rng(506); X = 3.4
    for i, s in enumerate(sides(X, X)):
        face(n, "wall", s.a, s.b, -2.4, 9.4, s.out, 2.3, .95, 20 + i, rough=.05)
        for y in np.arange(-.2, 9.3, .46): put(n, "rock", turn(block((.8, .44, .8), int(g.integers(9999)), sub=2), g.normal(0, .02), s.at(0, y + .1, -.32)), tone=g.uniform(.65, 1))
        for y in (3.3, 6.4): bar(n, s, -.1, y, s.L + .1, y, .22, .24, 3, .9, "rock", .06)
        for q in ((-1.6, 1.6), (0,), (-1.2, 1.2), (0,))[i]: window(n, s, X + q, .42, 1.3, 2.5, g)
        for q in (-1.3, 1.3): window(n, s, X + q, .42, 4.3, 5.6, g)
        for q in (-1, 1):          # 종루의 트인 창
            skin(n, "dark", np.array([[s.at(X + q * 1.2 - .7, 7.0, .04), s.at(X + q * 1.2 - .7, 8.9, .04)], [s.at(X + q * 1.2 + .7, 7.0, .04), s.at(X + q * 1.2 + .7, 8.9, .04)]]), out=s.o3, tone=.12)
            for k in range(5): a = k / 4 * np.pi; put(n, "rock", turn(block((.36, .3, .5), k, sub=2), np.arctan2(s.out[0], s.out[1]), s.at(X + q * 1.2 + np.cos(a) * .75, 8.75 + np.sin(a) * .4, .1)), tone=.9)
    door(n, sides(X, X)[0], X, .62, 2.5, g, lo=.2)
    for a in range(4):          # 지붕
        c, s_ = np.cos(a * np.pi / 2), np.sin(a * np.pi / 2); u, f = np.meshgrid(np.linspace(-1, 1, 15), np.linspace(0, 1, 16), indexing="ij"); r = (X + .7) * (1 - f) ** 1.25 + .03; y = 9.3 + 6.4 * f; x_, z_ = u * r, r; skin(n, "slate", np.stack([x_ * c + z_ * s_, y, -x_ * s_ + z_ * c], -1), 1.4, out=V(s_, .5, c), tone=.9)
    put(n, "gold", log((0, 15.5, 0), (0, 17.0, 0), .05, 3, sides=7)[0], tone=.9); put(n, "gold", beam((-.9, 16.5, 0), (.6, 16.5, 0), .03, .28, 4, wear=0), tone=.9); solid(n, (0, 5, 0), (2 * X + .1, 14, 2 * X + .1))
    put(n, "painted", beam((-1.6, 3.55, X + .12), (1.6, 3.55, X + .12), .08, .5, 3, up=UP), tone=.9)


def quay():
    """돌을 쌓은 부두. x를 따라 116m, 앞(+z)이 강 쪽. 원점의 높이는 바닥이다"""
    n = "quay"; g = np.random.default_rng(507); L, F, T = 58., 6.0, -8.5
    for i in range(int(2 * L / 1.05)):          # 앞면의 큰 돌
        for k in range(12):
            y = -.42 - k * .5; x = -L + (i + .5 * (k % 2)) * 1.05
            if x < L: put(n, "rock", turn(block((1.06, .52, .7), int(g.integers(9999)), sub=1), 0, (x, y, F - .2 + g.normal(0, .02) - .02 * k)), tone=g.uniform(.45, .85) * (.75 if y < -3 else 1))
        x = -L + i * 1.05; put(n, "slab", turn(block((1.04, .26, 1.0), int(g.integers(9999)), sub=2), 0, (x, -.05, F - .4)), tone=g.uniform(.7, 1))
    x, z = np.meshgrid(np.linspace(-L, L, 117), np.linspace(-9.5, F - .8, 17), indexing="ij"); skin(n, "cobble", np.stack([x, .03 + .04 * fbm(x * .5, z * .5, 3, 2) - .5 * smooth(-7.4, -9.5, z), z], -1), 1.9, out=UP, tone=.85)
    solid(n, (0, -4.0, -1.8), (2 * L, 8.06, 15.6))
    for e in (-1, 1): s = Side((e * L, F), (e * L, -9.5), (e, 0)); face(n, "wall", s.a, s.b, T, .0, s.out, 2.3, .8, 5 + e, rough=.05)
    for i, x in enumerate(np.arange(-54, 55, 9.0)):          # 배를 매는 돌말뚝과 쇠고리
        ring(n, "rock", (x, 0, F - .75), [(.26, -.1), (.24, .5), (.32, .62), (.30, .82), (.12, .92), (0, .93)], 14, .8); solid(n, (x, .4, F - .75), (.5, 1, .5))
        for k in range(3): a = np.linspace(0, TAU, 13); r = .29 + .03 * k; pts = [(x + np.cos(q) * r, .2 + .09 * k, F - .75 + np.sin(q) * r) for q in a]; [put(n, "rope", log(p, q, .035, k, sides=5, ends=False)[0], tone=.7) for p, q in zip(pts, pts[1:])]
        put(n, "timber", log((x + 3, -7, F + .35), (x + 3, .5, F + .35), .17, i, sides=9)[0], tone=.4)
    for x in (-30, 6, 40):          # 물로 내려가는 돌계단
        for k in range(12): put(n, "slab", turn(block((2.2, .34, .5), int(x + k), sub=2), 0, (x - 3 + k * .5, -.25 - k * .32, F + .55)), tone=.7); solid(n, (x - 3 + k * .5, -.25 - k * .32 - .5, F + .55), (.6, 1.3, 1.2))


def harbourcrane():
    """나루의 큰 기중기: 두 사람이 안에 들어가 밟는 바퀴 둘, 널을 두른 몸, 앞으로 내민 팔"""
    n = "harbourcrane"; g = np.random.default_rng(508); X, Z = 2.4, 2.9
    for i, s in enumerate(sides(X, Z)):
        for q in (.15, s.L - .15): bar(n, s, q, -.3, q, 8.4, .36, .36, int(q * 5 + i), .5, off=0)
        for y in (.2, 3.3, 5.6, 8.3): bar(n, s, 0, y, s.L, y, .28, .28, int(y), .5, off=0)
        for a, b in ((.3, 3.2), (5.7, 8.2)): bar(n, s, .2, a, s.L - .2, b, .2, .16, 7, .5); 
        planked(n, s, 3.4, 8.3, g, surface="timber", holes=[(s.L / 2, .5, 5.8, 6.8)] if i < 2 else ())
    ridge = 11.2; gables(n, X, Z, 8.3, ridge, g, "timber"); boards(n, X, Z, 8.35, ridge, g, surface="shingle", row=.36, over=.6)
    for e in (-1, 1):          # 밟는 바퀴
        R = 1.55; a = np.linspace(0, TAU, 27); x0 = e * (X + .75)
        for i in range(26):
            p, q = (np.cos(a[i]) * R, np.sin(a[i]) * R), (np.cos(a[i + 1]) * R, np.sin(a[i + 1]) * R)
            for d in (-.45, .45): put(n, "timber", beam((x0 + d, 2.0 + p[1], p[0]), (x0 + d, 2.0 + q[1], q[0]), .10, .22, i, up=V(1, 0, 0), wear=0), tone=.55)
            put(n, "plank", beam((x0 - .45, 2.0 + p[1] * .96, p[0] * .96), (x0 + .45, 2.0 + p[1] * .96, p[0] * .96), .30, .04, i, up=V(0, p[1], p[0]), wear=0), tone=.7)
        for i in range(0, 26, 5): put(n, "timber", beam((x0 - .45, 2.0, 0), (x0 - .45, 2.0 + np.sin(a[i]) * R, np.cos(a[i]) * R), .09, .12, i, up=V(1, 0, 0), wear=0), tone=.5); put(n, "timber", beam((x0 + .45, 2.0, 0), (x0 + .45, 2.0 + np.sin(a[i]) * R, np.cos(a[i]) * R), .09, .12, i, up=V(1, 0, 0), wear=0), tone=.5)
        solid(n, (x0, 1.8, 0), (1.1, 3.8, 3.2))
    put(n, "timber", log((-3.6, 2.0, 0), (3.6, 2.0, 0), .17, 3, sides=11)[0], tone=.5)
    for s in (-.5, .5): put(n, "timber", beam((s, 6.6, -1.5), (s * .5, 12.2, 8.6), .30, .34, 4), tone=.55); put(n, "timber", beam((s, 4.6, 2.9), (s * .7, 9.4, 5.4), .22, .24, 5), tone=.5)
    ring(n, "timber", (0, 12.1, 8.5), [(0, -.12), (.42, -.12), (.32, 0), (.42, .12), (0, .12)], 18, .6, 0); put(n, "rope", log((0, 12.1, 8.9), (0, 3.2, 8.9), .035, 3, sides=6)[0], tone=.7); put(n, "rope", log((0, 12.4, 8.3), (0, 2.2, 0), .035, 4, sides=6)[0], tone=.7)
    for i in range(4): barrel(n, (-.4 + .8 * (i % 2), 2.2, 8.5 + .75 * (i // 2)), seed=i)
    for a, b in (((-.7, 1.72, 8.2), (0, 3.2, 8.9)), ((.7, 1.72, 8.2), (0, 3.2, 8.9)), ((-.7, 1.72, 9.6), (0, 3.2, 8.9)), ((.7, 1.72, 9.6), (0, 3.2, 8.9))): put(n, "rope", log(a, b, .02, 3, sides=5)[0], tone=.7)
    for i in range(6): put(n, "plank", beam((-.95, 1.7, 8.05 + i * .33), (.95, 1.7, 8.05 + i * .33), .3, .06, i), tone=.8)
    solid(n, (0, 4, 0), (4.6, 9, 5.6))


def halls():
    """장터: 굵은 기둥이 받친 큰 기와지붕, 그 밑의 가게 자리"""
    n = "halls"; g = np.random.default_rng(509)
    X, Z, y = 5.6, 4.0, 3.7
    for x in (-X, -1.9, 1.9, X):
        for z in (-Z, Z):
            put(n, "timber", beam((x, -.3, z), (x, y, z), .34, .34, int(x * 3 + z)), tone=.55); put(n, "rock", turn(block((.75, .4, .75), int(x * 7 + z), sub=2), 0, (x, .08, z)), tone=.8); solid(n, (x, 1.5, z), (.45, 4, .45))
            for e in (-1, 1):
                if abs(x + e) < X + .5: put(n, "timber", beam((x, 2.6, z), (x + e * 1.0, y - .05, z), .16, .2, 3), tone=.5)
    for z in (-Z, Z): put(n, "timber", beam((-X - .4, y + .05, z), (X + .4, y + .05, z), .3, .32, 4), tone=.55)
    for x in (-X, -1.9, 1.9, X): put(n, "timber", beam((x, y + .1, -Z - .3), (x, y + .1, Z + .3), .26, .3, 5), tone=.5); put(n, "timber", beam((x, y + .1, 0), (x, y + 3.9, 0), .24, .24, 6), tone=.5)
    boards(n, X, Z, y + .25, y + 4.5, g, surface="tile", over=.8, gable=.7)
    for k, (x, z, w) in enumerate(((-3.8, -1.8, 2.6), (0, -1.8, 2.6), (3.8, -1.8, 2.6), (-3.8, 1.9, 2.6), (3.8, 1.9, 2.6))):          # 좌판
        put(n, "plank", beam((x - w / 2, .85, z), (x + w / 2, .85, z), 1.1, .07, k), tone=.8); solid(n, (x, .45, z), (w, .95, 1.1))
        for e in (-1, 1): put(n, "timber", beam((x + e * w * .42, -.1, z), (x + e * w * .42, .82, z), .12, .9, 8, up=(0, 0, 1.)), tone=.55)
        put(n, ("rug", "canvas", "rope", "canvas", "rug")[k], turn(cut((w * .98, .012, 1.14), k, sub=2), 0, (x, .895, z)), tone=.9)
        for i in range(16):
            u, v = x + g.uniform(-w * .42, w * .42), z + g.uniform(-.4, .4)
            if k == 0: put(n, "cheese", turn(stone((.12, .11, .12), i, sub=2), i, (u, .96, v)), tone=g.uniform(.6, 1))
            if k == 1: put(n, "iron", turn(stone((.34, .05, .09), i, sub=2), g.normal(1.57, .2), (u, .93 + .01 * i % .06, v)), tone=1.6)          # 생선
            if k == 2: put(n, "clay", turn(stone((.18, .24, .18), i, sub=2), i, (u, 1.0, v)), tone=g.uniform(.6, 1))
            if k == 3: put(n, "leafy", turn(stone((.2, .17, .2), i, sub=2), i, (u, .98, v)), tone=g.uniform(.7, 1.1))
            if k == 4: put(n, ("rug", "canvas", "flower")[i % 3], turn(cut((.44, .10, .3), i, sub=2), g.normal(0, .1), (u, .95 + .1 * (i % 2), v)), tone=g.uniform(.7, 1))
    for i in range(5): barrel(n, (-5.0 + .75 * i, .46, .2 * (i % 2) - 3.2), seed=i)


def hull(n, L, W, H_, y0, planks=True, ribs=0, surface="driftwood", tone=.75, upto=1.0):
    """배의 몸. x를 따라 놓이고 뱃머리는 +x"""
    u = np.linspace(-1, 1, 33); q = np.linspace(-1, 1, 15); w = W * (1 - np.clip(np.abs(u), 0, 1) ** 2.8) ** .75 * np.where(u < 0, 1 - .15 * u * -1, 1) + .06; keel = y0 + .9 * H_ * np.abs(u) ** 4; rim = y0 + H_ * (1 + .30 * u ** 2 + .12 * np.maximum(u, 0) ** 2)
    P = np.stack(np.broadcast_arrays(u[:, None] * L, keel[:, None] + (rim - keel)[:, None] * upto * np.abs(q)[None] ** 1.7, w[:, None] * np.sign(q)[None] * np.abs(q)[None] ** .5), -1)
    if planks:
        for off, o in ((0, -1), (.06, 1)):
            v, t, uv, nn, s = cloth(P + V(0, off, 0), 1.5, np.clip(.45 + .55 * np.abs(q)[None], .4, 1).repeat(33, 0)); d = np.stack(np.broadcast_arrays(0 * u[:, None], 0 * q[None] - .3 * 1, q[None] + 0 * u[:, None]), -1).reshape(-1, 3) * -o; nn = np.where((nn * d).sum(1, keepdims=True) * -1 > 0, nn, -nn) if False else np.where((nn[:, 1:2] * o) < 0, -nn, nn); put(n, surface, (v, H.fix(v, t, nn), uv, nn, s), tone=tone)
        for k in (0, 14, 1, 13, 2, 12):
            for i in range(32): put(n, "timber", beam(P[i, k] + V(0, 0, np.sign(q[k]) * .03), P[i + 1, k] + V(0, 0, np.sign(q[k]) * .03), .12 if k in (0, 14) else .05, .14 if k in (0, 14) else .07, i, wear=0), tone=.5)
    for i in np.linspace(2, 30, ribs).astype(int) if ribs else []:
        for k in range(14): put(n, "timber", beam(P[i, k], P[i, k + 1], .16, .16, i, up=V(1, 0, 0), wear=0), tone=.75)
    return P


def slipway():
    """배를 짓는 비탈: 갈비뼈만 선 배와 받침목, 톱질하는 틀. 물은 +z 쪽"""
    n = "slipway"; g = np.random.default_rng(510); before = snapshot(n)
    P = hull(n, 8.2, 2.3, 2.6, .9, planks=False, ribs=13); hull(n, 8.2, 2.34, 2.6, .88, upto=.34, tone=.95, surface="plank")
    put(n, "timber", beam((-8.0, .92, 0), (7.4, .92, 0), .3, .34, 3), tone=.7); put(n, "timber", beam((7.2, .9, 0), (8.3, 4.9, 0), .28, .3, 4), tone=.7); put(n, "timber", beam((-7.9, .9, 0), (-8.3, 4.3, 0), .28, .3, 4), tone=.7)
    for x in np.arange(-7, 8, 2.0):
        put(n, "timber", log((x, .42, -2.6), (x, .42, 2.6), .2, int(x), sides=9)[0], tone=.5)
        for e in (-1, 1): put(n, "timber", log((x, -.2, e * 3.6), (x, 2.4, e * 2.15), .08, int(x) + e, sides=7)[0], tone=.6)
    for e in (-1, 1):          # 발판
        for x in np.arange(-6, 7, 3.0): put(n, "timber", log((x, -.2, e * 3.3), (x, 3.4, e * 3.3), .08, 3, sides=7)[0], tone=.6)
        for k in range(3): put(n, "plank", beam((-6.6, 2.2, e * (3.1 + k * .27)), (6.6, 2.2, e * (3.1 + k * .27)), .26, .06, k), tone=.8)
        solid(n, (0, 1.6, e * 2.4), (15, 4, 2.4))
    solid(n, (0, 1.5, 0), (16, 3, 3)); rotate_since(n, before)
    for i in range(9): put(n, "plank", beam((5.2 + .1 * (i % 3), .14 + .09 * (i // 3), -5 + .4 * (i % 3)), (5.0 + .1 * (i % 3), .14 + .09 * (i // 3), 2 + .4 * (i % 3)), .34, .08, i), tone=g.uniform(.7, 1))
    for i in range(5): put(n, "timber", log((-6.5 + .55 * (i % 3), .25 + .45 * (i // 3), -5.5), (-6.5 + .55 * (i % 3), .25 + .45 * (i // 3), 2.5), .26, i, sides=10)[0], tone=.6)


def riverboat():
    """짐을 싣고 바다까지 다니는 강배. x를 따라 13m, 돛은 활대에 감겨 있다. 원점은 물"""
    n = "riverboat"; g = np.random.default_rng(511); hull(n, 6.6, 1.9, 1.65, -.7, tone=.6)
    x, z = np.meshgrid(np.linspace(-5.6, 5.4, 23), np.linspace(-1, 1, 7), indexing="ij"); w = 1.72 * (1 - np.clip(np.abs(x / 6.6), 0, 1) ** 2.8) ** .75; skin(n, "plank", np.stack([x, .28 + .10 * (x / 5) ** 2, z * w], -1), 1.4, out=UP, tone=.75); solid(n, (0, -.1, 0), (11, .95, 3.2)); [solid(n, (0, .7, e * 1.75), (9.4, 1.0, .2)) for e in (-1, 1)]
    put(n, "timber", log((.6, -.3, 0), (.6, 9.6, 0), .15, 3, sides=11)[0], tone=.6); put(n, "timber", log((.72, 7.6, -3.3), (.72, 7.6, 3.3), .09, 4, sides=8)[0], tone=.6)
    u, a = np.meshgrid(np.linspace(-3.1, 3.1, 40), np.linspace(0, TAU, 11), indexing="ij"); r = .24 + .05 * np.sin(u * 7) ; skin(n, "canvas", np.stack([.84 + np.cos(a) * r, 7.4 + np.sin(a) * r * .9 - .05 * np.sin(u * 7), u], -1), .9, out=np.stack([np.cos(a), np.sin(a), 0 * a], -1), tone=.85)          # 감아 둔 돛
    for q in np.arange(-2.8, 3, .8): ring(n, "rope", (.8, 7.45, q), [(.30, -.03), (.32, 0), (.30, .03)], 10, .7, 2)
    for a, b in (((.6, 9.3, 0), (6.4, 1.5, 0)), ((.6, 9.3, 0), (-6.2, 1.5, 0)), ((.6, 8.9, 0), (-.8, 1.0, 1.85)), ((.6, 8.9, 0), (-.8, 1.0, -1.85)), ((.6, 8.9, 0), (1.6, 1.0, 1.85)), ((.6, 8.9, 0), (1.6, 1.0, -1.85))): put(n, "rope", log(a, b, .018, 3, sides=4, ends=False)[0], tone=.6)
    for i, (x, z) in enumerate(((2.6, .5), (2.6, -.4), (3.3, .2), (-.8, .9), (-.9, -.9))): barrel(n, (x, .78, z), seed=i)
    for i in range(8): put(n, "sack", turn(stone((.8, .4, .5), i, sub=3), g.uniform(0, 3), (-2.2 - .55 * (i % 3), .52 + .32 * (i // 3), -.5 + .5 * (i % 2))), tone=g.uniform(.6, 1))
    for s in (-1, 1): put(n, "timber", beam((-5.6, .4, s * .85), (-5.6, 2.3, s * .85), .1, .1, 3), tone=.5); put(n, "timber", beam((-3.9, .4, s * 1.2), (-3.9, 2.3, s * 1.0), .1, .1, 3), tone=.5)
    a, x = np.meshgrid(np.linspace(0, np.pi, 11), np.linspace(-5.8, -3.6, 5), indexing="ij"); skin(n, "canvas", np.stack([x, 1.75 + np.sin(a) * .95, np.cos(a) * 1.15], -1), .9, out=np.stack([0 * a, np.sin(a), np.cos(a)], -1), tone=.7); skin(n, "canvas", np.stack([x, 1.73 + np.sin(a) * .93, np.cos(a) * 1.13], -1), .9, out=-np.stack([0 * a, np.sin(a), np.cos(a)], -1), tone=.4)
    put(n, "timber", beam((-6.6, 1.9, 0), (-7.1, -.9, 0), .1, .7, 4, up=V(1, 0, 0)), tone=.5); put(n, "timber", log((-6.6, 1.9, 0), (-4.6, 2.0, .3), .05, 3, sides=6)[0], tone=.6)


def ferryboat():
    """사람과 말을 함께 싣는 넓은 나룻배. x를 따라 7m"""
    n = "ferryboat"; g = np.random.default_rng(512)
    for i in range(24): put(n, "plank", beam((-3.5 + i * .3, .30, -1.5), (-3.5 + i * .3, .30, 1.5), .29, .07, i), tone=g.uniform(.6, 1))
    for z in (-1.55, 1.55): put(n, "timber", beam((-3.7, .12, z), (3.7, .12, z), .2, .75, 3, up=UP), tone=.55); put(n, "timber", beam((-3.0, 1.15, z), (3.0, 1.15, z), .08, .08, 3), tone=.6); [put(n, "timber", beam((x, .3, z), (x, 1.2, z), .1, .1, 4), tone=.6) for x in (-3, -1.5, 0, 1.5, 3)]
    for e in (-1, 1): put(n, "plank", beam((e * 3.6, .28, 0), (e * 4.8, .55, 0), 2.7, .08, 5, up=UP), tone=.75); ring(n, "iron", (e * 2.6, 1.5, -1.5), [(.05, -.08), (.16, -.08), (.1, 0), (.16, .08), (.05, .08)], 12, .8, 0)
    solid(n, (0, .12, 0), (7.4, .5, 3.0)); [solid(n, (0, .8, z), (6.2, .9, .12)) for z in (-1.55, 1.55)]


def beacon():
    """하얀 봉화 등대: 백악으로 쌓은 둥근 탑, 꼭대기의 쇠바구니에 불이 탄다. 곁에 지기의 집"""
    n = "beacon"; g = np.random.default_rng(513); a = np.linspace(0, TAU, 41); y = np.linspace(-2.5, 15.5, 38); R = 3.5 - 1.15 * np.clip(y / 15.5, 0, 1) ** .8 + .35 * np.clip(1 - y / 1.2, 0, 1); skin(n, "whitewash", np.stack([np.cos(a)[:, None] * R, np.broadcast_to(y, (41, 38)), np.sin(a)[:, None] * R], -1), 1, out=np.stack([np.cos(a), a * 0, np.sin(a)], -1)[:, None], ao=np.broadcast_to(np.clip(.6 + .4 * y / 2, .6, 1), (41, 38)), tone=1, uv=np.stack(np.broadcast_arrays((a * 3 / 2.3)[:, None], -y[None] / 2.3), -1))
    for yy, r in ((3.9, 3.1), (9.6, 2.65)): ring(n, "rock", (0, yy, 0), [(r - .1, -.16), (r + .16, -.1), (r + .16, .1), (r - .1, .16)], 40, .9)
    for i in range(22): q = i / 22 * TAU; put(n, "rock", turn(block((.4, .7, .9), i, sub=2), -q + np.pi / 2, (np.cos(q) * 2.75, 15.1, np.sin(q) * 2.75)), tone=g.uniform(.7, 1))
    ring(n, "slab", (0, 15.5, 0), [(0, 0), (3.35, 0), (3.4, .12), (3.35, .26), (0, .26)], 40, .85)
    for i in range(20):
        q = i / 20 * TAU; p = (np.cos(q) * 3.2, np.sin(q) * 3.2); q1 = (i + 1) / 20 * TAU; put(n, "iron", log((p[0], 15.7, p[1]), (p[0], 16.8, p[1]), .035, i, sides=6)[0], tone=.7); put(n, "iron", log((p[0], 16.8, p[1]), (np.cos(q1) * 3.2, 16.8, np.sin(q1) * 3.2), .035, i, sides=6)[0], tone=.7)
    ring(n, "wall", (0, 15.7, 0), [(1.1, 0), (1.0, 1.5), (1.25, 1.7), (1.2, 1.9), (0, 1.9)], 24, .8)
    for i in range(14):          # 쇠바구니
        q = i / 14 * TAU; put(n, "iron", log((np.cos(q) * .55, 17.6, np.sin(q) * .55), (np.cos(q) * 1.05, 18.9, np.sin(q) * 1.05), .035, i, sides=5)[0], tone=.6)
    for r, yy in ((.72, 18.0), (1.05, 18.9)): ring(n, "iron", (0, yy, 0), [(r, -.05), (r + .05, 0), (r, .05)], 24, .6)
    for i in range(26): q, r = g.uniform(0, TAU), .75 * np.sqrt(g.random()); put(n, "ember" if i % 3 == 0 else "dark", turn(stone((.36, .26, .3), i, sub=2), q, (np.cos(q) * r, 18.0 + .7 * g.random() * (1 - r), np.sin(q) * r)), tone=1 if i % 3 == 0 else .4)
    for i in range(6): q = i / 6 * TAU + .5; put(n, "timber", log((np.cos(q) * 2.0, 15.7, np.sin(q) * 2.0), (np.cos(q) * 2.0, 20.6, np.sin(q) * 2.0), .1, i, sides=7)[0], tone=.6)
    cone(n, (0, 20.3, 0), 2.75, 3.3, g); put(n, "gold", log((0, 23.4, 0), (0, 24.6, 0), .04, 3, sides=6)[0], tone=.9); put(n, "gold", beam((-.5, 24.3, 0), (.42, 24.3, 0), .025, .2, 4, wear=0), tone=.9)
    for yy, q in ((5.5, .3), (8, 2.2), (11.5, 4.3), (12.6, 1.2)): r = np.interp(yy, y, R) + .02; c, s = np.cos(q), np.sin(q); window(n, Side((c * r - s * .7, s * r + c * .7), (c * r + s * .7, s * r - c * .7), (c, s)), .7, .32, yy, yy + 1.2, g, False)
    door(n, Side((-1, 3.62), (1, 3.62), (0, 1)), 1.0, .58, 2.4, g, lo=.1)
    [solid(n, (0, 7, 0), (5.6, 19, 5.6), q) for q in (0, np.pi / 4)]; m = snapshot(n); house(n, 3.4, 2.6, 514, floor=.4, high=2.4, roof="tile", fronts=(1.6,), backs=(-1, 1.2), ends=((.2,), ()), entry=-.8, stack=(2.2, -.3), gable="white", stone_floor=True)
    shift(n, m, V(6.4, 0, -.6))


def cone(n, at, R, high, g, rows=12):
    """돌판을 둘러 얹은 뾰족지붕"""
    a = np.linspace(0, TAU, 25); f = np.linspace(0, 1, 6)[:, None]; skin(n, "plank", np.stack(np.broadcast_arrays(at[0] + np.cos(a)[None] * R * (1 - f), at[1] + f * high, at[2] + np.sin(a)[None] * R * (1 - f)), -1), 1, out=-UP, tone=.35)
    for j in range(rows):
        f0, f1 = j / rows, min(1, (j + 1.35) / rows); m = max(6, int(TAU * R * (1 - f0) / .42))
        for i in range(m):
            q = (i + .5 * (j % 2)) / m * TAU + g.normal(0, .01); p = lambda f, up: (at[0] + np.cos(q) * (R * (1 - f) + .03), at[1] + f * high + up, at[2] + np.sin(q) * (R * (1 - f) + .03))
            put(n, "slate", beam(p(f0, .06), p(f1, .02), TAU * R * (1 - (f0 + f1) / 2) / m * 1.12 + .02, .035, i * 7 + j, up=V(np.cos(q), .8, np.sin(q)), wear=0), tone=g.uniform(.6, 1.1))


def shift(piece, before, by):
    for k, parts in H.S.items():
        if k[0] == piece or (isinstance(k, str) and k.startswith(piece + "__")):
            for i in range(before.get(k, 0), len(parts)): p = list(parts[i]); p[0] = p[0] + by; parts[i] = tuple(p)


def beehouse():
    house("beehouse", 4.0, 2.8, 515, fronts=(1.8,), backs=(-1.4, 1.2), ends=((.3,), (-.4,)), entry=-1.0, stack=(2.6, -.3), gable="white"); g = np.random.default_rng(3)
    for i in range(70): x = g.uniform(-3.8, 3.8); y = g.uniform(.5, 2.6); put("beehouse", ("flower", "leafy", "bloom")[i % 3], turn(stone((.18, .16, .12), i, sub=1), i, (x, y if abs(x + 1) > .8 else 2.75, 2.92)), tone=g.uniform(.7, 1.1))          # 벽을 타고 오른 꽃


def hives():
    """긴 걸상 위의 짚 벌통 넷과 비를 막는 널"""
    n = "hives"
    for z in (-.35, .35): put(n, "timber", beam((-2.2, .55, z), (2.2, .55, z), .3, .08, 3), tone=.7)
    for x in (-1.9, 0, 1.9): put(n, "timber", beam((x, -.2, -.45), (x, .52, -.45), .12, .12, 4), tone=.6); put(n, "timber", beam((x, -.2, .45), (x, .52, .45), .12, .12, 4), tone=.6); put(n, "timber", beam((x, .5, -.62), (x, 1.85, -.62), .1, .1, 4), tone=.6)
    for i in range(5): put(n, "shingle", beam((-2.4, 1.98 - .11 * i, -.75 + .34 * i), (2.4, 1.98 - .11 * i, -.75 + .34 * i), .38, .04, i, up=V(0, 1, .3)), tone=.7)
    for x in (-1.9, 1.9): put(n, "timber", beam((x, 1.5, .65), (x, .5, .5), .08, .08, 4), tone=.6)
    for i, x in enumerate((-1.6, -.55, .5, 1.55)):
        prof = []; 
        for k in range(10): r = .40 * np.sqrt(max(1 - (k / 10) ** 2.4, 0)); prof += [(r * .95, k * .072), (r + .02, k * .072 + .036)]
        ring(n, "straw", (x, .6, 0), prof + [(.05, .75), (.04, .84), (0, .85)], 18, .85 + .05 * (i % 3), 1, .5); put(n, "dark", turn(stone((.12, .08, .05), i, sub=2), 0, (x, .68, .39)), tone=.1)
    solid(n, (0, .8, 0), (4.8, 1.8, 1.3))


def swingtree():
    """꽃 언덕의 그네: 굵은 나무틀에 밧줄을 맨 널. 곁에 돌걸상"""
    n = "swingtree"
    for e in (-1, 1):
        for z in (-1.1, 1.1): put(n, "timber", log((e * 1.9, -.3, z), (e * 1.6, 3.6, 0), .10, int(e + z), sides=9)[0], tone=.7)
        solid(n, (e * 1.75, 1.5, 0), (.3, 3.4, 1.4))
    put(n, "timber", log((-2.1, 3.6, 0), (2.1, 3.6, 0), .12, 3, sides=9)[0], tone=.7); g = np.random.default_rng(9)
    for i in range(90): q = i / 90; e = -1 if i % 2 else 1; x = e * (1.95 - .35 * q); y = 3.6 * g.random(); f = i % 5; put(n, ("bloom", "leafy", "leafy", "flower", "bloom")[f], turn(stone((.15, .13, .15), i, sub=1), i, (e * (1.9 - .3 * y / 3.6), y, (1.1 - 1.1 * y / 3.6) * (1 if g.random() < .5 else -1))), tone=g.uniform(.7, 1.1))
    for i in range(50): put(n, ("bloom", "leafy", "flower")[i % 3], turn(stone((.16, .15, .16), i, sub=1), i, (g.uniform(-2, 2), 3.65 + g.normal(0, .06), g.normal(0, .08))), tone=g.uniform(.7, 1.1))
    m = snapshot(n)
    for e in (-1, 1): put(n, "rope", log((e * .36, 3.5, 0), (e * .36, .62, .1), .022, 3, sides=6)[0], tone=.8)
    put(n, "plank", beam((-.5, .60, .1), (.5, .60, .1), .3, .05, 3), tone=.9)
    put(n, "slab", turn(block((1.9, .16, .55), 4, sub=3), 0, (4.2, .46, .6)), tone=.9); [put(n, "rock", turn(block((.35, .5, .5), 5, sub=2), 0, (4.2 + e * .65, .2, .6)), tone=.8) for e in (-1, 1)]; solid(n, (4.2, .3, .6), (1.9, .6, .6))


def riverfort():
    """강 속의 요새: 섬을 두른 성벽과 네 귀의 탑, 가운데의 부서진 본채. 길은 x를 따라 서문에서 동문으로 지난다"""
    n = "riverfort"; g = np.random.default_rng(516); X, Z, T = 17.0, 25.0, 1.7
    for k, (a, b, tops) in enumerate((((-X, -2.6), (-X, -Z), (7.4, 7.0, 6.2, 6.8, 7.4)), ((-X, Z), (-X, 2.6), (6.8, 3.0, 1.6, 4.6, 7.4)), ((X, -Z), (X, -2.6), (5.8, 6.6, 7.0, 3.4, 7.0)), ((X, 2.6), (X, Z), (7.4, 7.0, 5.0, 1.2, 4.0)), ((-X, -Z), (X, -Z), (7.2, 6.8, 7.4, 6.2, 2.4, 5.6)), ((X, Z), (-X, Z), (4.0, 1.0, 2.8, 6.2, 7.2, 6.8)))): L = np.hypot(*np.subtract(b, a)); pierced(n, a, b, list(tops), T, [(L * f, .34, 2.6, 3.7) for f in (.3, .7) if L > 18], 60 + k, low=-4.6); core(n, a, b, list(tops), [(L * f, .34, 2.6, 3.7) for f in (.3, .7) if L > 18])
    for x, z, h, c in ((-X, -Z, 11.5, True), (X, -Z, 8.0, False), (-X, Z, 7.2, False), (X, Z, 5.0, False)): round_(n, x, z, 3.1, h, g, int(x + z), crown=c)
    for e in (-1, 1):          # 동서의 문
        for s in (-1, 1): round_(n, e * X, s * 4.4, 1.9, 9.2 if e * s < 0 else 7.0, g, 7 + e + s, crown=e * s < 0)
        for i in range(11): q = (i + .5) / 11 * np.pi; put(n, "rock", turn(block((2.1, .62, .62), int(g.integers(9999)), sub=2), 0, (e * X, 3.6 + np.sin(q) * 2.2, np.cos(q) * 2.7)), tone=g.uniform(.6, 1))
        for i in range(7): put(n, "iron", beam((e * X + .3, 5.6, -1.8 + i * .6), (e * X + .3, 4.3 + .3 * (i % 2), -1.8 + i * .6), .09, .09, i), tone=.6)
    # 본채: 남쪽의 큰 네모 탑. 물 쪽 귀퉁이가 무너졌다
    for k, (a, b, tops) in enumerate((((-7, 6), (7, 6), (14, 14.6, 14.2, 13.8)), ((7, 6), (7, 19), (13.8, 13, 8.6, 5.4)), ((7, 19), (-7, 19), (5.4, 3.2, 6.6, 12.4)), ((-7, 19), (-7, 6), (12.4, 13.6, 14.2, 14)))): L = np.hypot(*np.subtract(b, a)); pierced(n, a, b, list(tops), 1.5, ([(L / 2, .95, -.6, 2.0)] if k == 0 else []) + [(L * f, .42, 7.2, 8.8) for f in (.25, .75) if k in (0, 3)], 80 + k, low=-3.0); core(n, a, b, list(tops), ([(L / 2, .95, -.6, 2.0)] if k == 0 else []) + ([(L * f, .42, 7.2, 8.8) for f in (.25, .75)] if k == 3 else []))
    for y in (5.4, 10.2):
        for i in range(6): put(n, "timber", beam((-6.6, y, 8 + i * 2.0), (6.6 if i < 3 else 1.5 - i * .8, y - (0 if i < 3 else .3 * i), 8 + i * 2.0), .32, .36, i), tone=.4)
    for i in range(16): put(n, "plank", beam((-6.4, 5.65, 7.0 + i * .38), (2.0 + 2 * np.sin(i), 5.65, 7.0 + i * .38), .36, .07, i), tone=g.uniform(.4, .7))
    for x0, z0, x1, z1, h in ((-13, -20, -4, -20, 3.4), (-13, -20, -13, -11, 2.8), (-13, -11, -4, -11, 1.6), (5, -19, 13, -19, 4.2), (13, -19, 13, -10, 3.2), (5, -10, 13, -10, 1.2)): pierced(n, (x0, z0), (x1, z1), [h, h * .7, h * 1.1, h * .5], .9, [], int(abs(x0 * 3 + z1)), low=-1.2)
    for i in range(170):
        x, z = g.uniform(-1, 1, 2) * (X - 1, Z - 1)
        if abs(z) < 2.4: continue
        near = min(X - abs(x), Z - abs(z), np.hypot(x - 7, z - 17) * .8)
        if g.random() > np.exp(-near / 2.6) + .06: continue
        s = g.uniform(.35, 1.0); put(n, "rock", turn(block((s * 1.4, s * .7, s), i, sub=2), g.uniform(0, 3), (x, s * .15, z)), tone=g.uniform(.5, .95))
    for q in range(4): put(n, "canvas" if q % 2 else "rug", np_flag(q), tone=.7)
    xx, zz = np.meshgrid(np.linspace(-X + .8, X - .8, 23), np.linspace(-Z + .8, Z - .8, 33), indexing="ij"); skin(n, "cobble", np.stack([xx, .04 + .05 * fbm(xx * .4, zz * .4, 8, 2), zz], -1), 1.9, out=UP, tone=.6)
    solid(n, (0, -2.0, 0), (2 * X, 4.0, 2 * Z)); ring(n, "wall", (-8, 0, -4.6), [(1.2, -.2), (1.2, .8), (.95, .85), (.95, -1.0)], 20, .8); skin(n, "pool", np.stack([-8 + np.linspace(0, 1, 3)[:, None] * np.cos(np.linspace(0, TAU, 17))[None] * .95, .35 + 0 * np.ones((3, 17)), -4.6 + np.linspace(0, 1, 3)[:, None] * np.sin(np.linspace(0, TAU, 17))[None] * .95], -1), 1, out=UP); solid(n, (-8, .3, -4.6), (2.2, 1.2, 2.2))


def core(n, a, b, tops, holes=(), low=-1.):
    """벽 속의 막. 돌 사이의 가는 틈으로 볕이 새지 않게 한다"""
    a, b = V(*a), V(*b); L = np.hypot(*(b - a)); cut_ = sorted({0., L, *np.linspace(0, L, 13), *(q for h in holes for q in (h[0] - h[1] - .12, h[0] + h[1] + .12))}); top = lambda s: np.interp(s / L, np.linspace(0, 1, len(tops)), tops) - .5
    for s0, s1 in zip(cut_, cut_[1:]):
        h = [h for h in holes if abs((s0 + s1) / 2 - h[0]) < h[1] + .12]; spans = [(low, h[0][2] - .1), (h[0][3] + .55, None)] if h else [(low, None)]
        for lo, hi in spans:
            P = np.array([[(*(a + (b - a) * s / L), lo), (*(a + (b - a) * s / L), top(s) if hi is None else hi)] for s in (s0, s1)])[..., [0, 2, 1]]
            if P[:, 1, 1].min() > lo: skin(n, "wall", P, 2.3, out=V(0, 0, 1), tone=.3)


def np_flag(k):
    """탑에 걸린 찢어진 깃발"""
    x, z, y, e = ((-17, -2.1, 6.6, -1), (17, 2.1, 6.4, 1), (-17, 6.6, 6.2, -1), (-6.0, 5.1, 12.5, 0))[k]; u, v = np.meshgrid(np.linspace(-.55, .55, 7), np.linspace(0, 1, 12), indexing="ij"); d = v * (2.6 - .7 * np.abs(np.sin(u * 9))); w = .12 * np.sin(v * 7 + u * 4)
    P = np.stack([x + e * (2.0 + w), y - d, z + u], -1) if e else np.stack([x + u, y - d, z - w], -1); c = cloth(P, .9); return (np.vstack([c[0], c[0]]), np.vstack([c[1], c[1][:, ::-1] + len(c[0])]), np.vstack([c[2], c[2]]).reshape(-1, 2) if np.ndim(c[2]) == 2 else np.concatenate([c[2], c[2]]).reshape(-1, 2), np.vstack([c[3], -c[3]]), np.concatenate([c[4], c[4]]))


def oldspan():
    """요새의 다리: 아우렌 다리와 같은 때에 지었지만 난간이 무너지고 이끼가 덮였다"""
    n = "oldspan"; g = np.random.default_rng(7); raw, raws, rs = P_.put, P_.skin, P_.solid
    def put_(piece, surface, mesh, tone=1.0, **k):
        at = np.asarray(mesh[0]).mean(0)
        if surface == "rock" and at[1] > .1:
            left = 1.3 * fbm(np.array([at[0] * .22]), np.array([np.sign(at[2]) * 9.]), 77, 2)[0] + .75          # 자리마다 남은 난간의 높이
            if at[1] > left: return
        raw(n, surface, mesh, tone=tone * .85, **k)
    P_.put, P_.skin, P_.solid = put_, lambda piece, *a, **k: raws(n, *a, **k), lambda piece, *a, **k: rs(n, *a, **k)
    try: P_.span()
    finally: P_.put, P_.skin, P_.solid = raw, raws, rs


def craggy(mesh, seed, much=.12):
    """매끈한 돌을 비바람에 패인 돌로"""
    v, t, uv, n, c = mesh; k = 1.5 * fbm(v[:, 0] * 1.3 + v[:, 2] * .7, v[:, 1] * .8, seed, 4) + .8 * fbm(v[:, 1] * 2.6, v[:, 0] * 2.2 - v[:, 2] * 1.7, seed + 1, 3); v2 = v + n * (k * much)[:, None]; f = np.cross(v2[t[:, 1]] - v2[t[:, 0]], v2[t[:, 2]] - v2[t[:, 0]]); key = np.unique(v.round(3), axis=0, return_inverse=True)[1].ravel(); m = np.zeros((key.max() + 1, 3)); [np.add.at(m, key[t[:, i]], f) for i in range(3)]; m = m[key]; m /= np.linalg.norm(m, axis=1)[:, None] + 1e-9; m = np.where((m * n).sum(1, keepdims=True) < 0, -m, m); return v2, t, uv, m, c * np.clip(.85 + .5 * k, .5, 1)


def mossring():
    """늙은 숲의 이끼 돌문: 두 선돌이 서로 기대어 문이 되고, 그 밑에서 샘이 솟는다. 글자가 희미하게 빛난다"""
    n = "mossring"; g = np.random.default_rng(518)
    for e in (-1, 1): A = spin3(0, 0, e * .20); v = craggy(stone((2.0, 7.6, 1.5), 60 + e, sub=5), 60 + e, .16); put(n, "mossy", (v[0] @ A.T + V(e * 2.1, 2.7, 0), v[1], v[2], v[3] @ A.T, v[4]), tone=.9); solid(n, (e * 2.3, 2.4, 0), (1.7, 6, 1.4))
    put(n, "mossy", turn(craggy(stone((6.2, 1.5, 1.9), 63, sub=5), 63, .16), .05, (0, 6.3, 0)), tone=.95)
    for e in (-1, 1):
        for k in range(7): c = V(e * (2.0 - .1 * k) + (.0), 1.2 + k * .6, .74); put(n, "rune", beam(tuple(c - V(.12, .1 * np.sin(k), 0)), tuple(c + V(.12, .1 * np.sin(k), 0)), .04, .05, k, wear=0), tone=1); put(n, "rune", beam(tuple(c - V(0, .16, 0)), tuple(c + V(0, .16, 0)), .035, .05, k, up=V(0, 0, 1), wear=0), tone=1)
    a = np.linspace(0, TAU, 25); f = np.linspace(0, 1, 4)[:, None]; skin(n, "pool", np.stack(np.broadcast_arrays(np.cos(a)[None] * f * 2.3, .10 + 0 * f * a[None], 2.4 + np.sin(a)[None] * f * 1.9), -1), 1, out=UP)
    for i in range(30): q = i / 30 * TAU; r = 2.45 + .15 * np.sin(i * 3); s = g.uniform(.4, .8); put(n, "mossy", turn(stone((s * 1.3, s * .8, s), i, sub=3), g.uniform(0, 3), (np.cos(q) * r, .08, 2.4 + np.sin(q) * r * .84)), tone=g.uniform(.7, 1))
    for i in range(7): q = i / 7 * np.pi + .2; h = g.uniform(1.2, 2.4); put(n, "mossy", turn(craggy(stone((1.5, h + 1, .95), 80 + i, sub=4), 80 + i, .13), -q, (np.cos(q) * 7.5, h / 2 - .3, 2 + np.sin(q) * 6.5)), tone=.85); solid(n, (np.cos(q) * 7.5, h / 2, 2 + np.sin(q) * 6.5), (.9, h, .7), -q)


def spin3(ax, ay, az):
    c, s = np.cos, np.sin; return np.array([[c(az), -s(az), 0], [s(az), c(az), 0], [0, 0, 1.]])


def lump(n, P, seed, out, size=3.0):
    """백악의 결: 켜켜이 가로줄이 지고 부싯돌이 박혔다"""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]; r = .55 * fbm(x * .3 + z * .2, y * .3, seed, 4) + .22 * np.sin(y * 2.1 + 2 * fbm(x * .15, z * .15, seed + 1, 2)) + .16 * fbm((x + z) * 1.1, y * 1.6, seed + 2, 3); P = P + out * r[..., None]; h = np.linalg.norm(out[..., [0, 2]], axis=-1)
    skin(n, "chalk", P, size, out=out, ao=np.clip(.72 + .5 * r, .5, 1), tone=1.0)


def whitearch():
    """물가로 뻗은 백악의 무지개문. x를 따라 24m, 구멍의 높이 11m"""
    n = "whitearch"; t, a = np.meshgrid(np.linspace(0, 1, 44), np.linspace(0, TAU, 30), indexing="ij"); q = t * np.pi; cx, cy = -np.cos(q) * 9.6, np.sin(q) ** .8 * 12.6 - 1.5; w, h = 3.1 + 1.6 * np.abs(np.cos(q)) ** 2, 2.6 + 1.3 * np.abs(np.cos(q)); nx, ny = -np.cos(q), np.sin(q); out = np.stack([nx * np.cos(a), ny * np.cos(a), np.sin(a)], -1)
    sq = lambda v: np.sign(v) * np.abs(v) ** .75; P = np.stack([cx + nx * sq(np.cos(a)) * h, cy + ny * sq(np.cos(a)) * h, sq(np.sin(a)) * w], -1); lump(n, P, 71, out)
    for e in (-1, 1): solid(n, (e * 9.8, 3, 0), (6.6, 12, 6.8))
    solid(n, (0, 11.4, 0), (15, 4.4, 5.4)); g = np.random.default_rng(3); [put(n, "chalk", turn(stone((s * 1.4, s, s * 1.2), i, sub=3), i, (x, s * .2, z)), tone=.95) for i, (x, z, s) in enumerate(zip(g.uniform(-15, 15, 26), g.uniform(-7, 7, 26), g.uniform(.5, 2.0, 26))) if abs(x) > 5]


def stack():
    n = "stack"; y, a = np.meshgrid(np.linspace(-2, 21, 40), np.linspace(0, TAU, 34), indexing="ij"); r = 3.6 - .075 * y + 1.6 * np.exp(-(y + 2) / 2.2) - 1.2 * np.exp(-((y - 4) / 2.6) ** 2); r = r * np.clip(1 - np.maximum(y - 19.4, 0) / 2.0, .0, 1); out = np.stack([np.cos(a), .15 + 0 * a + (y > 19.5), np.sin(a)], -1); lump(n, np.stack([np.cos(a) * r * 1.25 + .3 * np.sin(y * .3), np.minimum(y, 20.2), np.sin(a) * r * .9], -1), 72, out); solid(n, (0, 8, 0), (6.4, 22, 4.8))


def limekiln():
    """석회 가마: 비탈에 기댄 둥근 돌탑과 아궁이 둘, 하얀 가루가 덮였다"""
    n = "limekiln"; g = np.random.default_rng(521); round_(n, 0, 0, 3.4, 6.2, g, 9, crown=False, surface="wall"); ring(n, "rock", (0, 6.2, 0), [(3.2, -.1), (3.75, 0), (3.75, .4), (3.0, .45), (2.6, -1.2)], 36, .9); ring(n, "dark", (0, 5.4, 0), [(2.8, 0), (0, .1)], 20, .1)
    for q in (np.pi / 2, np.pi / 2 - 1.5, np.pi / 2 + 1.5):
        c, s = np.cos(q), np.sin(q); sd = Side((c * 3.62 - s * 1.0, s * 3.62 + c * 1.0), (c * 3.62 + s * 1.0, s * 3.62 - c * 1.0), (c, s)); skin(n, "dark", np.array([[sd.at(.2, 0, .02), sd.at(.2, 1.7, .02)], [sd.at(1.8, 0, .02), sd.at(1.8, 1.7, .02)]]), out=sd.o3, tone=.1); skin(n, "ember", np.array([[sd.at(.5, .02, .06), sd.at(.5, .5, .04)], [sd.at(1.5, .02, .06), sd.at(1.5, .5, .04)]]), out=sd.o3, tone=1, uv=np.array([[[0, 1.], [0, 0]], [[1, 1], [1, 0]]]))
        for i in range(8): a = (i + .5) / 8 * np.pi; put(n, "rock", turn(block((.42, .5, .6), i, sub=2), np.arctan2(c, s), sd.at(1 + np.cos(a) * 1.05, 1.2 + np.sin(a) * .85, .05)), tone=g.uniform(.6, 1))
    for i in range(60): q, r = g.uniform(0, TAU), 2.0 * np.sqrt(g.random()); s = g.uniform(.25, .6); put(n, "chalk", turn(stone((s * 1.2, s, s), i % 17, sub=2), q, (6.2 + np.cos(q) * r, max(.05, 1.0 - .5 * r), 1.5 + np.sin(q) * r)), tone=.95)


def paved(n, x0, x1, z0, z1, seed):
    """돌을 깐 길. 가장자리는 들쭉날쭉하고 흙 속으로 묻힌다"""
    nx, nz = int((x1 - x0) * 1.6), int((z1 - z0) * 2.2); x, z = np.meshgrid(np.linspace(x0, x1, nx), np.linspace(z0, z1, nz), indexing="ij"); d = np.minimum(np.minimum(x - x0, x1 - x), np.minimum(z - z0, z1 - z)) - .35; d += .9 * fbm(x * .5, z * .5, seed, 3) * smooth(-.35, .9, d)
    crown = .10 * (1 - ((z - (z0 + z1) / 2) / ((z1 - z0) / 2)) ** 2) + .05 * fbm(x * .7, z * .7, seed + 1, 3); skin(n, "cobble", np.stack([x, np.minimum(crown + .02, -.02 + d * .35) - .10 * smooth(.1, -.3, d), z], -1), 1.7, out=UP, tone=.8, uv=np.stack([x, z], -1) / 1.7)


def pave(): paved("pave", -47, 47, -3.6, 3.6, 531)
def square(): paved("square", -14, 21, -17, 15, 541)


def crates():
    n = "crates"; g = np.random.default_rng(551)
    for x, y, z, w, h, r in ((0, 0, 0, 1.0, .8, .1), (1.1, 0, .1, .9, .7, -.15), (.15, .8, .05, .8, .6, .35), (-1.0, 0, .3, .8, .9, .3), (.4, 0, 1.1, .7, .5, .6)):
        put(n, "plank", turn(cut((w, h, w * .8), int(x * 9), sub=2), r, (x, y + h / 2, z)), tone=g.uniform(.6, .9)); c, s = np.cos(r), np.sin(r)
        for u in (-.42, .42):
            for q in (-.42, .42): X, Z = u * w * 1.04, q * w * .84; put(n, "timber", beam((x + X * c + Z * s, y, z - X * s + Z * c), (x + X * c + Z * s, y + h, z - X * s + Z * c), .08, .08, 3), tone=.7)
        for yy in (.06, h - .06): put(n, "timber", beam((x - w * .5 * c + w * .43 * s, y + yy, z + w * .5 * s + w * .43 * c), (x + w * .5 * c + w * .43 * s, y + yy, z - w * .5 * s + w * .43 * c), .05, .08, 4), tone=.7)
    for i in range(4): put(n, "sack", turn(stone((.7, .4, .5), i, sub=3), g.uniform(0, 3), (1.8 + .35 * (i % 2), .17 + .3 * (i // 2), .7 + .3 * (i % 2))), tone=g.uniform(.6, 1))
    solid(n, (.2, .5, .3), (2.8, 1.2, 1.6))


def lamp():
    """길가의 등: 나무 기둥 끝에 매단 등롱"""
    n = "lamp"; put(n, "timber", beam((0, -.4, 0), (0, 3.5, 0), .16, .16, 3), tone=.55); put(n, "rock", turn(block((.5, .35, .5), 4, sub=2), .3, (0, .1, 0)), tone=.8); put(n, "timber", beam((0, 3.35, -.1), (0, 3.35, .85), .10, .10, 4), tone=.55); put(n, "timber", beam((0, 2.8, 0), (0, 3.3, .5), .07, .07, 5), tone=.55)
    put(n, "iron", log((0, 3.3, .75), (0, 3.08, .75), .012, 1, sides=5)[0], tone=.8); ring(n, "iron", (0, 2.62, .75), [(.12, 0), (.13, .03), (.10, .04)], 8, .8); ring(n, "iron", (0, 3.0, .75), [(.15, 0), (.10, .07), (.02, .13)], 8, .8)
    for i in range(4): q = i / 4 * TAU + .78; put(n, "iron", log((np.cos(q) * .11, 2.63, .75 + np.sin(q) * .11), (np.cos(q) * .12, 3.0, .75 + np.sin(q) * .12), .010, i, sides=4)[0], tone=.8)
    put(n, "ember", turn(stone((.12, .24, .12), 5, sub=2), 0, (0, 2.8, .75)), tone=1); solid(n, (0, 1.6, 0), (.2, 3.6, .2))


def laundry():
    """빨랫줄: 장대 둘 사이에 넌 천"""
    n = "laundry"; g = np.random.default_rng(553)
    for x in (-2.7, 2.7): put(n, "timber", log((x, -.3, 0), (x + .05, 2.3, 0), .05, int(x), sides=7)[0], tone=.7)
    pts = [(x, 2.2 - .22 * (1 - (x / 2.7) ** 2), 0) for x in np.linspace(-2.7, 2.7, 13)]; [put(n, "rope", log(a, b, .010, 2, sides=4, ends=False)[0], tone=.7) for a, b in zip(pts, pts[1:])]
    for k, (x, w, h) in enumerate(((-1.95, .9, 1.2), (-.9, .7, .8), (0, .8, 1.35), (.95, .7, .7), (1.8, .8, 1.1))):
        u, v = np.meshgrid(np.linspace(-.5, .5, 9), np.linspace(0, 1, 10), indexing="ij"); top = 2.2 - .22 * (1 - ((x + u * w) / 2.7) ** 2); P = np.stack([x + u * w * (1 - .06 * v), top - v * h, .05 * np.sin(u * 14 + k) * v + .10 * np.sin(v * 3 + k) * v], -1); a = cloth(P, .9)
        for sgn in (1, -1): put(n, ("canvas", "rug", "canvas", "painted", "canvas")[k], (a[0] + a[3] * .004 * sgn, a[1] if sgn > 0 else a[1][:, ::-1], a[2], a[3] * sgn, a[4]), tone=(1, .8, .9, .8, .95)[k])


def stall():
    """천막을 친 가게 자리. 천의 빛깔은 자리마다 다르다(canvas가 바뀐다)"""
    n = "stall"; g = np.random.default_rng(554)
    for x in (-1.4, 1.4):
        for z, h in ((-.9, 2.5), (.9, 2.1)): put(n, "timber", beam((x, -.3, z), (x, h, z), .09, .09, int(x + z)), tone=.65)
    u, v = np.meshgrid(np.linspace(-1.6, 1.6, 17), np.linspace(-1.05, 1.25, 9), indexing="ij"); y = 2.52 - (v + .9) / 1.8 * .42 - .07 * np.cos(u / 1.6 * np.pi * 1.5) ** 2 * (1 - np.abs(v) * .5); P = np.stack([u, y, v], -1); skin(n, "canvas", P + V(0, .01, 0), .9, out=UP, tone=1.); skin(n, "canvas", P, .9, out=-UP, tone=.5)
    f = np.stack([u[:, :4], 2.52 - (1.25 + .9) / 1.8 * .42 - np.linspace(0, 1, 4)[None] * (.24 + .05 * np.sign(np.sin(u[:, :4] * 7.8))), 1.25 + .01 * v[:, :4]], -1); skin(n, "canvas", f, .9, out=V(0, 0, 1), tone=.95)
    put(n, "plank", beam((-1.45, .86, .55), (1.45, .86, .55), .85, .06, 3), tone=.8)
    for x in (-1.3, 0, 1.3): put(n, "timber", beam((x, -.1, .55), (x, .83, .55), .10, .7, 4, up=(0, 0, 1.)), tone=.6)
    for i, (x, what, tone) in enumerate(((-1.1, "cheese", 1), (-.45, "grape", 1.4), (.25, "leafy", 1), (.95, "cap", 1.2))):
        put(n, "plank", turn(cut((.58, .14, .5), i, sub=2), 0, (x, .95, .55)), tone=.6)
        for k in range(12): put(n, what, turn(stone((.13, .12, .13), k, sub=2), k, (x - .19 + .13 * (k % 4), 1.04 + .03 * (k % 2), .40 + .14 * (k // 4))), tone=tone * g.uniform(.7, 1.1))
    barrel(n, (-.9, .46, -.6), seed=2); solid(n, (0, .5, .5), (3.0, 1.1, .9))


def boxed(q):
    """작은 부품 하나를 여섯 면의 상자로. 면의 법선에서 축을 찾는다"""
    v, t, uv, n, c = q; f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); a = np.linalg.norm(f, axis=1); u = f / (a[:, None] + 1e-12)
    pick = lambda w: u[np.argmax([(w * a * (np.abs(u @ k) > .97)).sum() for k in u[:48]])]
    x = pick(np.ones(len(a))); y = pick(np.abs(u @ x) < .3); y = y - x * (x @ y); y /= np.linalg.norm(y) + 1e-9; B_ = np.stack([x, y, np.cross(x, y)]); r = v @ B_.T; lo, hi = r.min(0), r.max(0); d = hi - lo; V_, T_, U_, N_2 = [], [], [], []
    for k in range(3):
        i, j = [m for m in range(3) if m != k]
        for s in (-1, 1):
            o = len(V_) * 4; e = np.zeros((4, 3)); e[:, k] = hi[k] if s > 0 else lo[k]; e[:, i] = [lo[i], hi[i], hi[i], lo[i]]; e[:, j] = [lo[j], lo[j], hi[j], hi[j]]; w = e @ B_; m_ = np.tile(B_[k] * s, (4, 1)); tri = np.array([[0, 1, 2], [0, 2, 3]])
            if np.cross(w[1] - w[0], w[2] - w[0]) @ m_[0] * (1 if WIND else -1) < 0: tri = tri[:, ::-1]
            V_.append(w); T_.append(tri + o); U_.append(np.stack([e[:, i], e[:, j]] if d[i] >= d[j] else [e[:, j], e[:, i]], -1) / .8 + uv[0]); N_2.append(m_)
    return np.vstack(V_), np.vstack(T_), np.vstack(U_), np.vstack(N_2), np.repeat(np.asarray(c).mean(0, keepdims=True), 24, 0)


q_ = cut((1, 1, 1), 1); WIND = (np.cross(q_[0][q_[1][:, 1]] - q_[0][q_[1][:, 0]], q_[0][q_[1][:, 2]] - q_[0][q_[1][:, 0]]) * q_[3][q_[1][:, 0]]).sum() > 0          # 이 저장소의 면이 도는 쪽


def afar(piece):
    """멀리서 볼 모형: 깎인 모서리와 기왓장의 골을 접는다. <조각>~far__<재질>"""
    was = now = 0
    for (p, s), parts in list(H.S.items()):
        if p != piece or s == "solid": continue
        out = []
        for q in parts:
            v, t, uv, n, c = q; k = len(v) // 3; was += len(t); size = np.sort(np.ptp(v, axis=0))
            if len(v) % 3 == 0 and k > 40 and s in ("tile", "shingle", "slate") and len(t) >= 2 * (k - 2):          # 기와 한 켜: (자리, 세 줄)
                i = np.unique(np.r_[np.arange(0, k, 10), k - 1]); a = np.arange(3)[None] + i[:, None] * 3; g_ = np.arange(len(i) * 3).reshape(-1, 3); T_ = np.concatenate([np.stack([g_[:-1, j], g_[1:, j], g_[1:, j + 1], g_[:-1, j + 1]], -1).reshape(-1, 4) for j in (0, 1)]); T_ = np.concatenate([T_[:, [0, 1, 2]], T_[:, [0, 2, 3]]])
                V_, N_2 = v[a.ravel()], n[a.ravel()]; f = np.cross(V_[T_[:, 1]] - V_[T_[:, 0]], V_[T_[:, 2]] - V_[T_[:, 0]]); T_ = np.where(((f * N_2[T_[:, 0]]).sum(1) > 0)[:, None] == WIND, T_, T_[:, ::-1]); q = (V_, T_, uv[a.ravel()], N_2, c[a.ravel()])
            elif 12 < len(t) and (len(v) == 24 or len(v) % 16 == 0 and len(t) == len(v) - 20) and size[0] < .9: q = boxed(q)
            now += len(q[1]); out.append(q)
        H.S[(piece + "~far", s)] = out
    print(piece, "멀리", was, "→", now, flush=True)


def slices(piece, step):
    """긴 것은 x를 따라 토막 낸다. 가까운 토막만 자세히 그리려고: <조각>__<재질>~<번호>"""
    for (p, s), parts in list(H.S.items()):
        if p.split("~")[0] != piece or s == "solid" or len(parts) < 40: continue
        del H.S[(p, s)]
        for q in parts: H.S.setdefault((p, f"{s}~{int((q[0][:, 0].mean() + 400) // step)}"), []).append(q)


ALL = [pave, square, crates, lamp, laundry, stall, townhouse, townhigh, shipinn, warehouse, netloft, customs, quay, harbourcrane, halls, slipway, riverboat, ferryboat, beacon, beehouse, hives, swingtree, riverfort, oldspan, mossring, whitearch, stack, limekiln]
if __name__ == "__main__":
    H.S.clear(); want = sys.argv[1:]
    for make in ALL:
        if not want or make.__name__ in want: make(); print(make.__name__, flush=True)
    for n in ("townhouse", "townhigh", "shipinn", "netloft", "warehouse", "customs", "halls", "slipway", "harbourcrane", "quay", "riverfort", "oldspan", "beehouse"):
        if not want or n in want: afar(n)
    for n in ("quay", "oldspan"): slices(n, 29.)
    M.save(os.path.join(HERE, "../../game/wilds/models/white.glb") if not want else "/tmp/white_some.glb")
