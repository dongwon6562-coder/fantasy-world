"""큰 도시에서 들어갈 수 있는 집 셋의 안: 시장의 주점(tv), 시장의 약방(ap), 큰 거리의 초 가게(cd). 짓고 굽는 방법은 아랫마을의 집(../lower)과 같다.

/root/bv/bin/python inside.py geometry | look <이름>:<눈>:<볼 곳>[:각도] ... | bake <sky|sun|lamp|fire> <크기> <샘플> | light <크기> | door
door는 도시 모형에서 이 집들의 문짝을 따로 떼고(tvdoor ...), 부딪히는 벽에 문만큼 틈을 내고, 집 안까지 들어온 땅을 도려낸다. 도시를 다시 만들었을 때만 다시 한다.
"""
import dataclasses
import importlib.util
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, p) for p in ("../lower", "../bakery", "../square", "../alley")]
sys.path.append(os.path.join(HERE, "../inn"))
import build_lower as B   # noqa: E402
import rooms   # noqa: E402
from cottage import turned   # noqa: E402
from layout import shade   # noqa: E402
from room import lathe   # noqa: E402


def by_path(name, path):
    """여러 폴더에 같은 이름의 파일이 있어서 자리로 찾는다."""
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, path))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


I = by_path("lower_inside", "../lower/inside.py")
sys.modules["inside"] = I               # build_lower가 부르는 이름
sys.path.append(HERE)
import houses   # noqa: E402
import town   # noqa: E402

PLACES = {"n1": "tv", "o2": "ap", "w4": "cd"}      # 도시 모형의 이름 → 이 집의 이름


def rows():
    """town.place가 고른 것과 똑같은 집을 다시 고른다. 짓지는 않는다."""
    out = {}
    for i, (name, P, Q, depth, face, base, floors, seen, _) in enumerate(town.rows()):
        if name in PLACES:
            P, Q = np.array(P, float), np.array(Q, float)
            w = np.linalg.norm(Q - P)
            U = (Q - P) / w
            n = np.array([U[1], -U[0]])
            h, _, _ = houses.draw(name, (*P, 0.), np.degrees(np.arctan2(n[1], n[0])), face, w, depth, 7000 + 7 * i, base, floors, seen=seen)
            u, dw, _ = h.doors["F"]
            z = town.level(*(P + U * (u + dw / 2) + n * .3)) + .03
            out[PLACES[name]] = dataclasses.replace(h, name=PLACES[name], at=(*map(float, P), float(z)), opens=True)
    return [out[k] for k in ("tv", "ap", "cd")]


B.L.HOUSES = rows()
B.OUT = B.ROOT + "/city_in"
B.GAME = os.path.join(HERE, "../../game/city/inside")
B.LM = 2048
B.HOME_ALBEDO.update(wax=(.70, .60, .42), jar=(.16, .22, .17), linen=(.62, .57, .48))
Z, F, TIMBER, PLANK = I.Z, I.F, I.TIMBER, I.PLANK
TALLOW, HONEY, RED, GREEN = (.98, .90, .70), (.90, .64, .27), (.46, .10, .07), (.25, .31, .18)
rx = lambda a: [[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]]
ry = lambda a: [[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]


# ---------------------------------------------------------------- 물건
def candle(b, p, r, l, tone=TALLOW, used=False, n=10):
    """선 초. used면 타서 윗부분이 우묵하다. (흘러내린 촛농은 너무 작아 빛 그림에서 검은 줄로 나온다)"""
    p = np.asarray(p, float)
    top = [(r * 1.0, l * .94), (r * .92, l), (r * .55, l - r * .25), (.001, l - r * .3)] if used else [(r, l * .985), (r * .8, l), (.001, l + r * .15)]
    lathe(b, "wax", p, [(r * (1.12 if used else 1.0), 0), (r * 1.01, min(.02, l * .2)), *top], n=n, tile=.6, color=(*tone, 1), group="room")
    b.beam("iron", p + Z * (l - r * .3), p + Z * (l + .014), .0035, .0035, [1, 0, 0], tile=.3, chamfer=.0005, wob=0, group="room")
    return p + Z * (l + .012)


def hung(b, p, l, tone, n=7):
    """심지로 매달린 가는 초 한 자루. p는 막대의 자리."""
    p = np.asarray(p, float)
    lathe(b, "wax", p - Z * (.035 + l), [(.001, 0), (.0095, .008), (.0105, .05), (.0085, l - .01), (.002, l)], n=n, tile=.5, color=(*tone, 1), group="room")
    b.beam("linen", p - Z * .037, p + Z * .004, .003, .003, [1, 0, 0], tile=.3, chamfer=.0005, wob=0, group="room")


def rod_of_candles(b, p, q, l, tone, rng, gap=.055, twin=True):
    """초를 말리는 막대. 심지를 걸쳐 양쪽으로 한 자루씩 드리운다."""
    p, q = np.asarray(p, float), np.asarray(q, float)
    b.beam(TIMBER, p, q, .016, .016, Z, tile=.6, chamfer=.004, wob=.001, group="room", color=shade((1.4, 1.2, .95)))
    way = (q - p) / np.linalg.norm(q - p)
    out = np.cross(way, Z)
    m = int((np.linalg.norm(q - p) - .06) / gap)
    for i in range(m):
        e = p + way * (.03 + gap * (i + .5))
        for s in ((-1, 1) if twin else (1,)):
            hung(b, e + out * s * .017, l * rng.uniform(.95, 1.03), np.array(tone) * rng.uniform(.94, 1.04))


def bottle(b, p, r, l, tone, neck=.4):
    p = np.asarray(p, float)
    lathe(b, "jar", p, [(.001, 0), (r * .96, 0), (r, l * .06), (r * 1.0, l * (.86 - neck)), (r * .75, l * (.95 - neck)), (r * .32, l * (1.04 - neck)), (r * .30, l * .93), (r * .42, l * .95), (r * .42, l), (r * .26, l)], n=14, tile=.5, color=(*tone, 1), group="room")
    lathe(b, "sack", p + Z * l * .985, [(r * .27, 0), (r * .30, l * .05), (.001, l * .055)], n=8, tile=.3, color=(.72, .52, .34, 1), group="room")


def jar(b, p, r, l, tone, cloth):
    """천으로 주둥이를 묶은 항아리."""
    p = np.asarray(p, float)
    lathe(b, "jar", p, [(.001, 0), (r * .82, 0), (r * .98, l * .12), (r, l * .5), (r * .9, l * .78), (r * .74, l * .86)], n=16, tile=.5, color=(*tone, 1), group="room")
    lathe(b, "linen", p + Z * l * .78, [(r * .97, -.012), (r * .90, .010), (r * .80, l * .09), (r * .84, l * .11), (r * .78, l * .16), (r * .45, l * .19), (.001, l * .195)], n=16, tile=.4, color=(*cloth, 1), group="room")
    lathe(b, "rope", p + Z * l * .865, [(r * .80, -.006), (r * .86, 0), (r * .80, .006)], n=16, tile=.12, color=(.8, .6, .4, 1), group="room")


def leaf(b, p, along, across, col):
    """앞뒤가 다 보이는 마른 잎 한 장. 가운데가 살짝 접혔다."""
    n = np.cross(along, across)
    n = n / np.linalg.norm(n) * .004
    q = np.array([p, p + along * .45 - across, p + along, p + along * .45 + across, p + along * .5 + n])
    uv = np.array([[.5, 0], [.4, .1], [.5, .2], [.6, .1], [.5, .1]])
    f = [(0, 1, 4, 3), (4, 1, 2, 3)]
    for s in (1, -1):
        b.add("linen", q - n * .1 * (s < 0), [t[::s] for t in f], uv, uv * .4, (*col, 1), group="room", density=.5)


def bunch(b, p, l, tone, seed, spread=1.0, n=15):
    """거꾸로 매단 마른 풀 한 묶음. p는 묶은 자리."""
    p = np.asarray(p, float)
    rng = np.random.default_rng(seed)
    b.beam("rope", p, p + Z * .10, .006, .006, [1, 0, 0], tile=.12, chamfer=.001, wob=0, group="room", color=(.8, .65, .45, 1))
    lathe(b, "rope", p - Z * .03, [(.012, -.012), (.018, 0), (.012, .012)], n=9, tile=.1, group="room", color=(.8, .65, .45, 1))
    for i in range(n):
        a, r = i * 2.4 + rng.uniform(-.3, .3), .13 * spread * np.sqrt((i + .5) / n)
        d = np.array([np.cos(a), np.sin(a), 0])
        t = np.linspace(0, 1, 5)
        L_ = l * rng.uniform(.75, 1.05)
        pts = p + Z * .04 + np.outer(t ** 1.4 * r, d) - np.outer(t * L_, Z)
        k = rng.uniform(.75, 1.25)
        b.sweep("linen", pts, .006, .005, d, tile=.3, chamfer=.001, wob=0, color=(.42 * k, .36 * k, .20 * k, 1), group="room")
        for j in range(5):          # 줄기에 붙은 잎과 마른 꽃
            c = pts[1] + (pts[4] - pts[1]) * (j + .6) / 5
            e = np.array([np.cos(a + j * 2.1), np.sin(a + j * 2.1), -.9])
            col = np.array(tone) * rng.uniform(.7, 1.25)
            leaf(b, c, e * .062, np.array([-e[1], e[0], .3 * np.sin(j + i)]) * .017 * spread, col)


def string_of(b, p, n, seed):
    """줄줄이 엮은 소시지. 두 끝이 천장에 걸린다."""
    p = np.asarray(p, float)
    rng = np.random.default_rng(seed)
    b.beam("rope", p, p + Z * .12, .006, .006, [1, 0, 0], tile=.12, chamfer=.001, wob=0, group="room")
    for i in range(n):
        s = -1 if i % 2 else 1
        t = np.linspace(-1, 1, 7)
        c = p - Z * (.07 + i * .088)
        pts = c + np.outer(t * .065, [0, s, .35]) + np.outer(-(1 - t ** 2) * .02, Z)
        b.sweep("wax", pts, .036, .036, Z, tile=.4, chamfer=.012, wob=.001, color=(*np.array((.40, .15, .085)) * rng.uniform(.8, 1.2), 1), taper=np.array([.25, .85, 1, 1, 1, .85, .25]), group="room")


def ham(b, p, s, seed):
    """그물에 매단 훈제 다리."""
    p = np.asarray(p, float)
    b.beam("rope", p - Z * .04, p + Z * .2, .008, .008, [1, 0, 0], tile=.12, chamfer=.001, wob=0, group="room")
    lathe(b, "wax", p - Z * .46 * s, [(.001, 0), (.07 * s, .015 * s), (.105 * s, .07 * s), (.112 * s, .15 * s), (.085 * s, .26 * s), (.042 * s, .36 * s), (.030 * s, .42 * s), (.036 * s, .45 * s), (.001, .46 * s)], [.05 * np.sin(seed), .06, 1], 16, .5, (.30, .125, .065, 1), "room")


def mug(b, p, a=0.0, tone=(1.15, .92, .66), hang=False):
    """널을 이어 테를 두른 나무 잔."""
    p = np.asarray(p, float)
    d = np.array([np.cos(a), np.sin(a), 0])
    lathe(b, PLANK, p, [(.001, 0), (.047, 0), (.043, .115), (.037, .115), (.037, .012), (.001, .012)], n=12, tile=.4, color=shade(tone), group="room")
    for z in (.02, .088):
        lathe(b, "iron", p + Z * z, [(.0465, -.006), (.0485, -.005), (.0475, .006), (.045, .007)], n=12, tile=.3, group="room")
    t = np.linspace(0, np.pi, 7)
    b.sweep(TIMBER, p + np.outer(.043 + .034 * np.sin(t), d) + np.outer(.058 - .038 * np.cos(t), Z), .014, .012, np.cross(d, Z), tile=.4, chamfer=.004, wob=0, color=shade(tone), group="room")


def wheel(b, x, y, z, r, n, C):
    """마차 바퀴로 만든 촛대. 돌려주는 것은 불꽃의 자리."""
    t = np.linspace(0, 2 * np.pi, 25)
    ring = np.stack([x + np.cos(t) * r, y + np.sin(t) * r, t * 0 + z], -1)
    b.sweep(TIMBER, ring, .06, .055, Z, tile=.7, chamfer=.010, wob=.001, caps=False, color=shade((1.1, .92, .74)), group="room")
    b.sweep("iron", ring * [1, 1, 1] + (ring - [x, y, z]) * (.034 / r), .008, .045, Z, tile=.5, chamfer=.002, wob=0, caps=False, group="room")
    lathe(b, TIMBER, [x, y, z - .05], [(.001, 0), (.05, 0), (.07, .03), (.07, .08), (.05, .11), (.001, .11)], n=14, tile=.5, color=shade(1.0), group="room")
    for i in range(6):
        a = i * np.pi / 3 + .2
        b.beam(TIMBER, [x + np.cos(a) * .05, y + np.sin(a) * .05, z], [x + np.cos(a) * r, y + np.sin(a) * r, z], .034, .034, Z, tile=.7, chamfer=.008, wob=.001, seed=i, color=shade((1.1, .92, .74)), group="room")
    for i in range(4):          # 네 가닥 사슬이 한 고리로 모인다
        a = i * np.pi / 2 + .5
        b.beam("iron", [x + np.cos(a) * r, y + np.sin(a) * r, z + .02], [x, y, z + .52], .009, .009, [np.cos(a + 1.5), np.sin(a + 1.5), 0], tile=.4, chamfer=.002, wob=.0015, group="room")
    b.beam("iron", [x, y, z + .50], [x, y, C - .12], .012, .012, [1, 0, 0], tile=.4, chamfer=.002, wob=.001, group="room")
    flames = []
    for i in range(n):
        a = i * 2 * np.pi / n
        p = np.array([x + np.cos(a) * r, y + np.sin(a) * r, z + .028])
        lathe(b, "iron", p, [(.001, 0), (.042, .002), (.046, .014), (.030, .010), (.001, .008)], n=12, tile=.3, group="room")
        flames.append(candle(b, p + Z * .008, .017, .10 + .035 * (i * 7 % 3) / 2, used=True))
    return flames


def ladder(b, x, y1, C):
    """위층으로 오르는 가파른 계단. 옆벽(+y)에 기대어 있다."""
    y = y1 - .30
    for s in (-1, 1):
        b.beam(TIMBER, [x + s * .27, y - .72, F], [x + s * .27, y + .12, C + .02], .05, .13, [1, 0, 0], tile=.7, wob=.003, chamfer=.014, seed=s + 5, color=shade((1.3, 1.1, .9)), group="room")
    for i in range(10):
        t = (i + .8) / 10.4
        b.beam(TIMBER, [x - .25, y - .72 + .84 * t, F + (C - F) * t], [x + .25, y - .72 + .84 * t, F + (C - F) * t], .13, .032, Z, tile=.7, wob=.002, chamfer=.008, seed=i, color=shade((1.4, 1.2, .95)), group="room")
    b.panel("dark", [x - .36, y - .34, C - .014], [0, 1, 0], [1, 0, 0], .64, .72, 1, .5, group="room")
    for q, r in (([x - .39, y - .36], [x - .39, y + .3]), ([x + .39, y - .36], [x + .39, y + .3]), ([x - .44, y - .37], [x + .44, y - .37])):
        b.beam(TIMBER, [*q, C - .03], [*r, C - .03], .08, .07, Z, tile=.7, chamfer=.01, wob=.001, group="room", color=shade(.95))
    return x, y - .2, .75, .95, 2.2


def counter(b, p, q, back, top, seed, tone=1.0):
    """손님 쪽에서 본 앞면이 p에서 q까지 가는 판매대. back은 주인 쪽을 가리킨다."""
    p, q, back = (np.asarray(v, float) for v in (p, q, back))
    rng = np.random.default_rng(seed)
    way = (q - p) / np.linalg.norm(q - p)
    l, d = np.linalg.norm(q - p), .60
    at = lambda s, t, z: [*(p + way * s + back * t), F + z]
    kw = dict(tile=.8, wob=.003, chamfer=.012, group="room")
    for i in range(3):
        t = d / 3 * (i + .5) - .06
        b.beam(TIMBER, at(-.06, t, top - .028), at(l + .06, t, top - .028), d / 3 - .004, .056, Z, seg=.12, seed=seed + i, color=(*np.array([1.45, 1.16, .88]) * tone * rng.uniform(.92, 1.06), 1), **kw)
    n = int(l / .2)
    for i in range(n):
        for t in (.03, d - .12):
            b.beam(PLANK, at(l / n * (i + .5), t, 0), at(l / n * (i + .5), t, top - .06), l / n * .985, .03, [*back, 0], .5, tile=1., wob=.001, chamfer=.006, seed=seed + 10 + i, color=shade(.88 * tone, .16, rng), group="room")
    for z in (.06, top - .13):
        b.beam(TIMBER, at(0, .005, z), at(l, .005, z), .05, .11, Z, seed=seed + 60 + int(z * 10), color=shade(.95 * tone), **kw)
    for s in np.linspace(.04, l - .04, max(3, round(l / 1.1))):
        b.beam(TIMBER, at(s, 0, 0), at(s, 0, top - .06), .10, .06, [*back, 0], seed=int(s * 40), color=shade(.95 * tone), **kw)
    for s in (.0, l):
        b.beam(PLANK, at(s, .03, top / 2 - .03), at(s, d - .12, top / 2 - .03), .03, top - .06, Z, tile=1., wob=.001, chamfer=.005, seed=seed + 80, color=shade(.85 * tone), group="room")
    c = p + way * l / 2 + back * (d / 2 - .05)
    w = np.abs(way) * (l + .1) + np.abs(back) * d
    return (*c, *w, top)


def lantern_at(b, put, x, y, z, C, a, s=1.0):
    b.beam("iron", [x, y, C - .10], [x, y, z + .53 * s], .010, .010, [0, 1, 0], tile=.5, chamfer=.002, wob=0, group="room")
    put("wooden_lantern_01", [x, y, z], a, s, group="room")
    return x, y, z + .24 * s


# ---------------------------------------------------------------- 세 집
def tavern(b, h, put, P, rng):
    """문에서 불가까지 긴 식탁, 안쪽 끝에 술통을 뉘어 둔 술청."""
    x0, x1, y0, y1, C = I.bounds(h)
    solid, candles = [], []
    fire = I.hearth(b, h, 4.15)

    def table(x, y, a, s, stools):
        P("WoodenTable_01", x, y, a, s, color=(.8, .74, .70, 1))
        side = abs(np.cos(a)) > .7
        for dx, dy, r in stools:
            P("wooden_stool_02", x + dx, y + dy, r, 2.2)
        solid.append((x, y, *((1.45 * s, .8 * s) if side else (.8 * s, 1.45 * s)), .8))
        return .55 * s
    # 긴 식탁과 바퀴 촛대
    tx, ty = -1.75, 4.15
    t = table(tx, ty, np.pi / 2, 1.42, ((-.82, -.55, .3), (-.84, .45, 1.0), (.84, -.45, .6), (.82, .55, 2.0), (.05, -1.38, .2)))
    candles += wheel(b, tx, ty, 2.06, .46, 8, C)
    for dx, dy, a in ((-.36, -.50, 2.6), (.30, .46, .4), (-.32, .38, 3.4), (.33, -.62, -.5)):
        mug(b, [tx + dx, ty + dy, F + t], a)
    P("carved_wooden_plate", tx + .02, ty - .15, .4, .95, t)
    P("crust_long", tx + .02, ty - .15, .9, .9, t + .02)
    P("ceramic_pot", tx + .10, ty + .30, 1.0, .5, t)
    P("wooden_bowl_02", tx - .22, ty + .72, .2, 1.0, t)
    # 창가 아닌 쪽의 작은 식탁
    sx, sy = x0 + .95, 1.65
    s = table(sx, sy, np.pi / 2, .98, ((.72, -.25, .4), (.70, .35, 1.8), (.05, -.98, .9)))
    candles.append(candle(b, [sx - .05, sy + .1, F + s], .028, .11, used=True))
    lathe(b, "iron", [sx - .05, sy + .1, F + s], [(.001, 0), (.055, 0), (.065, .012), (.055, .008), (.001, .006)], n=14, tile=.3, group="room")
    mug(b, [sx + .18, sy - .22, F + s], .2)
    mug(b, [sx + .20, sy + .34, F + s], -.4)
    for i in range(5):       # 주사위 노름을 하던 자리
        b.beam("linen", [sx + .02 + .035 * i, sy - .12 + .03 * (i % 2), F + s + .007], [sx + .034 + .035 * i, sy - .12 + .03 * (i % 2), F + s + .007], .014, .014, Z, tile=.3, chamfer=.002, wob=0, color=(1.25, 1.2, 1.05, 1), group="room")
    # 술통 식탁
    bx, by = x0 + .72, 6.35
    P("wine_barrel_01", bx, by, .3, 1.0)
    lathe(b, PLANK, [bx, by, F + .93], [(.001, 0), (.37, 0), (.385, .012), (.385, .028), (.37, .04), (.001, .04)], n=26, tile=.9, color=shade((1.3, 1.1, .85)), group="room")
    solid.append((bx, by, .72, .72, 1.0))
    mug(b, [bx + .15, by - .12, F + .97], 1.2)
    mug(b, [bx - .08, by + .16, F + .97], 2.2)
    # 술청
    a0, a1, y = x0 + .04, x1 - 1.02, 7.72
    top = 1.06
    solid.append(counter(b, (a0, y), (a1, y), (0, 1), top, 400))
    for i, x in enumerate((a0 + .75, a0 + 1.65, a0 + 2.55)):
        P("wooden_stool_02", x, y - .38, i * 1.7, 2.3)
    for x, a in ((a0 + .35, .3), (a0 + 1.35, 2.0), (a0 + 1.50, 1.0), (a0 + 3.2, -.7)):
        mug(b, [x, y + .18 + .06 * np.sin(x * 9), F + top], a)
    P("ceramic_pot", a0 + 2.15, y + .30, .6, .62, top)
    P("wooden_bowl_02", a0 + 2.72, y + .26, .6, 1.2, top)
    for i in range(4):
        P("food_apple_01", a0 + 2.72 + .05 * np.cos(i * 1.7), y + .26 + .05 * np.sin(i * 1.7), i, .9, top + .035 + .01 * i, rx(.3 * i))
    candles.append(candle(b, [a1 - .25, y + .22, F + top], .034, .16, used=True))
    candles.append(candle(b, [a1 - .34, y + .27, F + top], .024, .09, HONEY, used=True))
    # 뒷벽: 뉘어 둔 술통과 선반
    kw = dict(tile=.8, wob=.004, chamfer=.014, group="room")
    for yy in (y1 - .82, y1 - .16):
        b.beam(TIMBER, [x0 + .1, yy, F + .30], [x1 - 1.15, yy, F + .30], .12, .12, Z, seed=int(yy * 70), color=shade(.9), **kw)
        for x in np.linspace(x0 + .25, x1 - 1.3, 4):
            b.beam(TIMBER, [x, yy, F], [x, yy, F + .25], .11, .11, [1, 0, 0], seed=int(-x * 30 + yy), color=shade(.9), **kw)
    for i, x in enumerate(np.linspace(x0 + .48, x1 - 1.55, 4)):
        s = .92
        P("wine_barrel_01", x, y1 - .06, 0, s, .36 + .345 * s, rx(np.pi / 2))
        e = np.array([x, y1 - .06 - .93 * s, F + .36 + .345 * s - .22])        # 마개와 꼭지
        lathe(b, TIMBER, e, [(.016, 0), (.018, .06), (.013, .10), (.017, .12), (.001, .125)], [0, -1, 0], 10, .3, shade((1.3, 1.05, .8)), "room")
        b.beam(TIMBER, e + [-.028, -.085, .02], e + [.028, -.085, .02], .012, .014, Z, tile=.3, chamfer=.003, wob=0, color=shade(1.2), group="room")
        P("wooden_bucket_02", x + .02, y1 - 1.0, i * 1.3, .42) if i in (1, 3) else None
    solid.append(((x0 + x1 - 1.05) / 2, y1 - .45, x1 - 1.1 - x0, .95, 1.1))
    for z, sd in ((1.42, 451), (1.84, 461)):
        I.shelf(b, (x0 + .15, y1), (x1 - 1.2, y1), F + z, (0, -1), sd)
        x = x0 + .32
        while x < x1 - 1.4:
            k = rng.random()
            if k < .52:
                mug(b, [x, y1 - .15, F + z + .016], rng.uniform(-2.4, -.8), (1.15, .92, .66) if rng.random() < .7 else (.8, .62, .45))
                x += .155
            elif k < .72:
                bottle(b, [x, y1 - .14, F + z + .016], .043, .27, rng.choice(((.10, .20, .08), (.22, .12, .04), (.09, .11, .10)), axis=0))
                x += .13
            elif k < .88:
                for j in range(3):
                    P("wooden_bowl_02", x + .04, y1 - .15, rng.uniform(0, 6), 1.1 - .05 * j, z + .016 + .035 * j)
                x += .24
            else:
                P("ceramic_pot", x + .03, y1 - .15, rng.uniform(0, 6), .46, z + .016)
                x += .24
    # 술청 위의 들보에 건 잔과 고기
    b.beam(TIMBER, [x0, y + .2, C - .24], [x1 - .8, y + .2, C - .24], .12, .14, Z, seed=88, color=shade(.95), **kw)
    for i in range(9):
        x = a0 + .3 + i * .17
        b.beam("iron", [x, y + .13, C - .30], [x, y + .13, C - .37], .007, .007, [1, 0, 0], tile=.3, chamfer=.001, wob=0, group="room")
        p = np.array([x, y + .13, C - .505])
        mug(b, p, 1.55 + .2 * np.sin(i * 3.1))
    for x, n in ((a0 + 2.05, 6), (a0 + 2.26, 5)):
        string_of(b, [x, y + .2, C - .32], n, int(-x * 10))
    ham(b, [a0 + 2.62, y + .2, C - .34], 1.0, 2)
    ham(b, [a0 + 3.00, y + .2, C - .34], .86, 5)
    solid.append(ladder(b, x1 - .52, y1, C))
    # 문 옆 벽(-y): 접시를 세워 둔 선반, 옷을 거는 못
    I.shelf(b, (x0 + .2, y0), (x1 - 1.6, y0), F + 1.72, (0, 1), 471, .17)
    for i, x in enumerate(np.linspace(x0 + .45, x1 - 1.9, 6)):
        P("carved_wooden_plate", x, y0 + .11, 0, 1.25 - .1 * (i % 2), 1.74 + .13, rx(np.pi / 2 - .16))
    b.beam(TIMBER, [x1 - 1.3, y0 + .02, F + 1.62], [x1 - .15, y0 + .02, F + 1.62], .03, .10, Z, seed=5, color=shade(1.1), **kw)
    for i in range(4):
        b.beam(TIMBER, [x1 - 1.15 + .28 * i, y0 + .03, F + 1.61], [x1 - 1.15 + .28 * i, y0 + .13, F + 1.65], .022, .022, Z, tile=.4, chamfer=.006, wob=.001, seed=i, color=shade(1.2), group="room")
    P("wooden_crate_01", x1 - .42, 6.9, .1, 1.0)
    P("wine_barrel_01", x1 - .45, 2.35, .8, .85)
    solid += [(x1 - .42, 6.9, .6, .6, .6), (x1 - .45, 2.35, .65, .65, .9)]
    P("wicker_basket_01", x1 - .45, 2.35, .4, .9, .79)
    for i in range(7):
        P("crust_long", x1 - .47 + .025 * np.cos(i * 2.2), 2.33 + .03 * np.sin(i * 1.7), i * .5, .75, .88 + .014 * i, rx(.9 + .1 * np.sin(i)))
    lamps = [lantern_at(b, put, -2.6, 1.55, C - .86, C, .35), lantern_at(b, put, x1 - .55, 7.35, C - .80, C, 1.1, .9)]
    return fire, lamps, candles, solid


def drawers(b, x, ya, yb, high, rows_, cols, seed):
    """서랍이 빼곡한 약장. 벽(x)에 붙어 +x를 본다."""
    rng = np.random.default_rng(seed)
    d = .42
    kw = dict(tile=.8, wob=.001, group="room")
    b.beam(TIMBER, [x + d / 2, ya, F + high - .02], [x + d / 2, yb, F + high - .02], d + .05, .045, Z, seed=seed, chamfer=.010, color=shade((1.35, 1.0, .72)), **kw)
    b.beam(TIMBER, [x + d / 2, ya, F + .05], [x + d / 2, yb, F + .05], d, .10, Z, seed=seed + 1, chamfer=.008, color=shade((.9, .68, .5)), **kw)
    for y in (ya + .015, yb - .015):
        b.beam(PLANK, [x + d / 2, y, F + .02], [x + d / 2, y, F + high - .04], d, .03, [0, 1, 0], seed=seed + 2, chamfer=.004, color=shade((1.0, .74, .54)), **kw)
    b.panel("dark", [x + d - .03, ya, F + .1], [0, 1, 0], Z, yb - ya, high - .14, 1, .3, group="room")
    w, t = (yb - ya - .04) / cols, (high - .15) / rows_
    for i in range(rows_):
        for j in range(cols):
            out = .0 if rng.random() > .07 else rng.uniform(.03, .10)
            y, z = ya + .02 + w * (j + .5), F + .11 + t * (i + .5)
            b.beam(PLANK, [x + d - .015 + out, y - w / 2 + .006, z], [x + d - .015 + out, y + w / 2 - .006, z], .028, t - .012, Z, tile=.9, wob=.0006, chamfer=.006, seed=seed + i * 20 + j, color=shade((1.28, .96, .70), .12, rng), group="room")
            b.beam("linen", [x + d + .0005 + out, y - .035, z + t * .22], [x + d + .0005 + out, y + .035, z + t * .22], .002, .024, Z, tile=.4, chamfer=.0004, wob=0, color=(1.15, 1.05, .8, 1), group="room")
            lathe(b, "iron", [x + d - .002 + out, y, z - t * .10], [(.006, 0), (.006, .012), (.014, .018), (.012, .028), (.001, .031)], [1, 0, 0], 8, .2, (1.6, 1.25, .7, 1), "room")
    return x + d / 2, (ya + yb) / 2, d + .05, yb - ya, high


def scales(b, x, y, z):
    """접시저울."""
    p = np.array([x, y, z])
    brass = (2.4, 1.75, .8, 1)
    lathe(b, "iron", p, [(.001, 0), (.075, 0), (.07, .012), (.02, .022), (.010, .05), (.008, .30), (.014, .315), (.001, .335)], n=14, tile=.3, color=brass, group="room")
    b.beam("iron", p + [0, -.17, .285], p + [0, .17, .305], .008, .014, Z, tile=.3, chamfer=.002, wob=0, color=brass, group="room")
    for s, dz in ((-1, .285), (1, .305)):
        c = p + [0, s * .17, dz - .17]
        lathe(b, "iron", c, [(.001, 0), (.035, .003), (.058, .018), (.054, .019), (.033, .007), (.001, .005)], n=14, tile=.3, color=brass, group="room")
        for a in (0, 2.1, 4.2):
            b.beam("iron", c + [.055 * np.cos(a), .055 * np.sin(a), .018], c + Z * .17, .0025, .0025, [np.sin(a), -np.cos(a), 0], tile=.3, chamfer=.0005, wob=0, color=brass, group="room")


def mortar(b, x, y, z, s=1.0):
    p = np.array([x, y, z])
    lathe(b, "rock", p, [(.001, 0), (.062 * s, 0), (.066 * s, .015 * s), (.050 * s, .035 * s), (.078 * s, .085 * s), (.092 * s, .14 * s), (.080 * s, .142 * s), (.058 * s, .07 * s), (.001, .055 * s)], n=20, tile=.4, color=(1.1, 1.1, 1.1, 1), group="room")
    lathe(b, TIMBER, p + [.01, .0, .065 * s], [(.001, 0), (.022 * s, .01), (.018 * s, .05 * s), (.011 * s, .09 * s), (.013 * s, .17 * s), (.001, .185 * s)], [.5, .28, 1], 10, .4, shade((1.3, 1.1, .85)), "room")


HERBS = [(.36, .44, .20), (.50, .46, .24), (.46, .30, .42), (.30, .40, .26), (.62, .48, .18), (.52, .22, .18), (.44, .50, .34)]
JARS = [((.42, .20, .11), (1.0, .94, .8)), ((.70, .60, .44), (.7, .22, .16)), ((.13, .20, .20), (1.0, .9, .7)), ((.22, .26, .12), (.9, .8, .6)), ((.55, .50, .42), (.3, .4, .5))]
GLASS = [(.09, .22, .10), (.26, .13, .03), (.07, .16, .22), (.30, .28, .20), (.24, .05, .06), (.12, .20, .18)]


def shelves_of(b, x, ya, yb, zs, put_one, seed):
    """벽(x)에서 +x로 나온 선반마다 물건을 늘어놓는다. put_one(k, y, z, rng)은 차지한 폭을 돌려준다."""
    rng = np.random.default_rng(seed)
    for i, z in enumerate(zs):
        I.shelf(b, (x, ya), (x, yb), F + z, (1, 0), seed + i * 9, .26)
        y = ya + .08
        while y < yb - .12:
            y += put_one(i, y, F + z + .016, rng, yb - .06)


def apothecary(b, h, put, P, rng):
    """약장과 약병이 한 벽을 채우고, 들보마다 마른 풀이 걸려 있다."""
    x0, x1, y0, y1, C = I.bounds(h)
    solid, candles = [], []
    fire = I.hearth(b, h, 1.75)
    # 불 위의 놋솥
    f = np.array(fire)
    b.beam("iron", [f[0], f[1], F + .55], [f[0], f[1], F + 1.4], .012, .012, [0, 1, 0], tile=.4, chamfer=.002, wob=.001, group="room")
    put("brass_pot_01", [f[0], f[1], F + .38], .4, .95, None, (.75, .7, .66, 1), "room")
    # 약장과 병 선반
    solid.append(drawers(b, x0, 3.65, 6.75, .98, 5, 11, 120))

    def one(i, y, z, r, end):
        k = r.random()
        if i == 0 and k < .75 or i > 0 and k < .42:
            rad = r.uniform(.052, .075)
            if y + rad * 2 > end:
                return 1
            tone, cloth = JARS[int(r.integers(len(JARS)))]
            jar(b, [x0 + .15, y + rad, z], rad, r.uniform(.16, .23), np.array(tone) * r.uniform(.85, 1.15), cloth)
            return rad * 2 + r.uniform(.02, .05)
        rad = r.uniform(.030, .046)
        if y + rad * 2 > end:
            return 1
        bottle(b, [x0 + .13 + r.uniform(-.02, .03), y + rad, z], rad, r.uniform(.16, .26), np.array(GLASS[int(r.integers(len(GLASS)))]) * r.uniform(.8, 1.3), r.uniform(.3, .45))
        return rad * 2 + r.uniform(.012, .04)
    shelves_of(b, x0, 3.62, 7.55, (1.30, 1.66, 2.02, 2.36), one, 131)
    for i, (y, s) in enumerate(((3.95, .1), (4.30, .085), (5.35, .1), (6.45, .095))):
        jar(b, [x0 + .2, y, F + .985], s, s * 2.6, JARS[(i * 2) % 5][0], JARS[(i + 1) % 5][1])
    P("wicker_basket_01", x0 + .21, 4.85, .3, .8, .985)
    # 판매대
    cx, a, e, top = -3.35, 3.95, 7.25, 1.0
    solid.append(counter(b, (cx, a), (cx, e), (-1, 0), top, 500, .92))
    t = F + top
    scales(b, cx - .22, 5.35, t)
    mortar(b, cx - .16, 4.55, t, 1.05)
    book(b, cx - .22, 6.15, t + .003, np.pi / 2 + .1, (.40, .30, .05), (.12, .16, .09))
    for y, r in ((6.72, .034), (6.82, .028), (6.93, .036)):
        bottle(b, [cx - .16 + .08 * np.sin(y * 20), y, t], r, .19, GLASS[int(y * 100) % 6])
    candles.append(candle(b, [cx - .12, 5.78, t], .030, .15, used=True))
    candles.append(candle(b, [cx - .20, 4.15, t], .026, .10, used=True))
    jar(b, [cx - .32, 4.98, t], .062, .17, *JARS[1])
    for i in range(3):       # 종이에 싸 둔 약봉지
        b.rock("linen", [cx - .10 + .02 * i, 5.02 + .11 * i, t + .025], [.09, .075, .05], np.eye(3), 5, .10, .4, 900 + i, (1.1, 1.0, .8, 1), "room")
    # 창가의 작업대
    wx, wy, s = x1 - .62, 2.15, 1.28
    P("WoodenTable_01", wx, wy, np.pi / 2, s, color=(.8, .74, .70, 1))
    solid.append((wx, wy, .8 * s, 1.45 * s, .8))
    w = F + .55 * s
    mortar(b, wx - .08, wy - .35, w, 1.25)
    P("wooden_cutting_board", wx - .10, wy + .15, .2, 1.0, .55 * s)
    for i in range(9):       # 도마 위의 잎
        c = np.array([wx - .10 + .10 * np.cos(i * 2.4) * (i / 9), wy + .15 + .12 * np.sin(i * 2.4) * (i / 9), w + .034 + .002 * i])
        b.sweep("linen", c + np.outer(np.linspace(-.04, .04, 4), [np.cos(i * 1.9), np.sin(i * 1.9), 0]), .030, .003, Z, tile=.2, chamfer=.001, wob=.001, color=(.24, .38, .14, 1), taper=np.array([.2, 1., .8, .1]), group="room")
    P("wooden_bowl_02", wx + .20, wy + .58, .2, 1.2, .55 * s)
    P("wicker_basket_01", wx - .05, wy + .72, .8, .8, .55 * s)
    bottle(b, [wx + .24, wy - .02, w], .05, .24, GLASS[2])
    bottle(b, [wx + .28, wy - .16, w], .036, .19, GLASS[1])
    candles.append(candle(b, [wx + .22, wy - .62, w], .030, .13, HONEY, used=True))
    P("wooden_stool_02", wx - .82, wy - .1, .5, 2.2)
    # 기다리는 사람의 의자와 깔개, 불가의 의자
    P("gallinera_chair", x1 - .55, 4.55, -np.pi / 2 - .15)
    P("gallinera_chair", x1 - .55, 5.35, -np.pi / 2 + .1)
    P("gallinera_chair", x0 + 1.85, 1.15, -1.1)
    solid += [(x1 - .55, 4.95, .6, 1.4, .9), (x0 + 1.85, 1.15, .6, .6, .9)]
    rooms.rug(b, -2.05, 6.0, F, 1.5, 2.2, "room", 5, ((.18, .27, .22), (.78, .68, .46)))
    # 들보에서 드리운 풀: 불가와 판매대 앞, 두 줄
    k = 0
    for x, ya, yb in ((-2.55, 3.2, 7.2), (-4.05, 2.95, 6.9), (-1.35, .8, 3.3)):
        b.beam(TIMBER, [x, ya, C - .30], [x, yb, C - .30], .028, .028, Z, tile=.7, chamfer=.008, wob=.003, seed=k, color=shade((1.4, 1.2, .95)), group="room")
        for y in np.arange(ya + .22, yb - .1, .44 if x != -2.55 else .40):
            for z in (ya + .1, yb - .1):
                b.beam("rope", [x, z, C - .30], [x, z, C - .12], .008, .008, [1, 0, 0], tile=.12, chamfer=.001, wob=0, group="room") if y < ya + .3 else None
            bunch(b, [x, y + .06 * np.sin(k * 2.3), C - .38], .30 + .10 * (k * 5 % 3) / 2, HERBS[k * 3 % 7], 200 + k, .8 + .3 * (k % 3) / 2)
            k += 1
    # 옆벽(+y)의 책과 단지, 위층 계단
    solid.append(ladder(b, x0 + .62, y1, C))
    for z, sd in ((1.36, 551), (1.80, 561)):
        I.shelf(b, (x0 + 1.35, y1), (x1 - .7, y1), F + z, (0, -1), sd)
        x = x0 + 1.5
        while x < x1 - 1.0:
            if rng.random() < .62:          # 세워 꽂은 책
                n = int(rng.integers(3, 7))
                for _ in range(n):
                    th, hh = rng.uniform(.025, .05), rng.uniform(.19, .25)
                    tone = np.array(((.24, .09, .06), (.08, .13, .16), (.18, .14, .07), (.10, .15, .08), (.15, .07, .13))[int(rng.integers(5))]) * 1.3
                    b.beam("sack", [x + th / 2, y1 - .14, F + z + .016], [x + th / 2, y1 - .14, F + z + .016 + hh], th, .16, [0, 1, 0], tile=.5, chamfer=.006, wob=.0005, color=(*tone, 1), group="room")
                    x += th + .003
                x += .05
            else:
                r = rng.uniform(.055, .075)
                jar(b, [x + r, y1 - .14, F + z + .016], r, rng.uniform(.16, .22), *JARS[int(rng.integers(5))])
                x += r * 2 + .05
    P("treasure_chest", x1 - 1.6, y1 - .40, 0, .8)
    solid.append((x1 - 1.6, y1 - .40, .85, .55, .6))
    for x, y, q in ((x0 + 2.3, y1 - .42, 1.0), (x0 + 2.85, y1 - .40, .85)):
        b.rock("sack", [x, y, F + .30 * q], [.48 * q, .44 * q, .64 * q], np.eye(3), 9, .16, .6, int(-x * 90), (1, 1, 1, 1), "room")
    solid.append((x0 + 2.55, y1 - .42, 1.1, .55, .7))
    # 불가 옆벽(-y): 말린 풀 바구니와 물통
    P("wooden_bucket_02", x0 + 1.4, y0 + .35, .4, .75)
    I.shelf(b, (x0 + 1.9, y0), (x1 - 1.5, y0), F + 1.55, (0, 1), 571)
    for i, x in enumerate(np.linspace(x0 + 2.15, x1 - 1.75, 6)):
        if i % 3 == 2:
            P("wicker_basket_01", x, y0 + .15, i, .62, 1.566)
        else:
            jar(b, [x, y0 + .15, F + 1.566], .07, .2, *JARS[i % 5])
    lamps = [lantern_at(b, put, -2.3, 7.75, C - .84, C, .35), lantern_at(b, put, -2.9, 3.55, C - .84, C, 1.0)]
    return fire, lamps, candles, solid


def chandler(b, h, put, P, rng):
    """초를 녹이고 담그는 뒤쪽과, 색색의 초와 등을 늘어놓은 앞쪽."""
    x0, x1, y0, y1, C = I.bounds(h)
    solid, candles = [], []
    fire = I.hearth(b, h, 1.65)
    f = np.array(fire)
    b.beam("iron", [f[0], f[1], F + .55], [f[0], f[1], F + 1.4], .012, .012, [0, 1, 0], tile=.4, chamfer=.002, wob=.001, group="room")
    put("brass_pot_01", [f[0], f[1], F + .36], .4, 1.15, None, (.75, .7, .66, 1), "room")
    # 초를 담그는 통과 틀
    vx, vy = x0 + 2.35, 1.55
    P("wine_barrel_01", vx, vy, .5, .78)
    lathe(b, "wax", [vx, vy, F + .70], [(.23, 0), (.001, .002)], n=20, tile=.6, color=(*HONEY, 1), group="room")
    rod_of_candles(b, [vx - .30, vy - .05, F + .99], [vx + .30, vy - .05, F + .99], .25, HONEY, rng)
    solid.append((vx, vy, .62, .62, .9))
    # 말리는 틀: 옆벽(-y)을 따라 세 층
    fx0, fx1, fy = x0 + 1.55, x1 - .85, y0 + .36
    for x in (fx0, (fx0 + fx1) / 2, fx1):
        for s in (-1, 1):
            b.beam(TIMBER, [x, fy + s * .27, F], [x, fy + s * .05, F + 1.86], .05, .05, [1, 0, 0], tile=.7, wob=.002, chamfer=.010, seed=int(-x * 9 + s), color=shade((1.2, 1.0, .8)), group="room")
        b.beam(TIMBER, [x, fy - .24, F + .30], [x, fy + .24, F + .30], .04, .05, Z, tile=.7, wob=.001, chamfer=.008, color=shade((1.2, 1.0, .8)), group="room")
    for z, sp in ((.98, .16), (1.42, .10), (1.84, .0)):
        for s in ((-1, 1) if sp else (1,)):
            tone = (TALLOW, HONEY, TALLOW)[int(z * 7) % 3]
            for p, q in ((fx0, (fx0 + fx1) / 2), ((fx0 + fx1) / 2, fx1)):
                rod_of_candles(b, [p, fy + s * sp, F + z], [q, fy + s * sp, F + z], .28, tone if p == fx0 else (TALLOW, HONEY, TALLOW)[int(z * 5) % 3], rng, .075)
    solid.append(((fx0 + fx1) / 2, fy, fx1 - fx0 + .1, .62, 1.9))
    # 천장에 걸어 둔 막대
    for x, tone in ((x0 + 1.55, TALLOW), (x0 + 1.95, HONEY)):
        for y in (3.0, 5.6):
            b.beam("rope", [x, y, C - .36], [x, y, C - .10], .008, .008, [1, 0, 0], tile=.12, chamfer=.001, wob=0, group="room")
        rod_of_candles(b, [x, 2.95, C - .37], [x, 5.65, C - .37], .24, tone, rng, .085)
    # 뒷벽의 선반
    tones = [TALLOW, HONEY, TALLOW, RED, HONEY, TALLOW, HONEY, TALLOW, GREEN, HONEY, (.20, .26, .34)]

    def one(i, y, z, r, end):
        k = r.random()
        if k < .16 and i < 2 and y + .30 < end:
            P("wooden_lantern_01", x0 + .16, y + .14, r.uniform(0, 6), .55, z - F)
            return .32
        if k < .30 and y + .16 < end:
            P("wooden_candlestick", x0 + .15, y + .07, r.uniform(0, 6), 1.0, z - F)
            return .18
        tone = np.array(tones[int(r.integers(len(tones)))])
        rad, l, n = ((.036, .12, 3), (.022, .20, 5), (.028, .16, 4), (.050, .10, 2))[int(r.integers(4))]
        for j in range(n):
            for d in (0, 1):
                if y + rad * 2 * (j + 1) < end:
                    candle(b, [x0 + .08 + rad + d * (rad * 2 + .012), y + rad + j * (rad * 2 + .010), z], rad, l * r.uniform(.97, 1.03), tone * r.uniform(.95, 1.05), n=9)
        return n * (rad * 2 + .010) + .06
    shelves_of(b, x0, 3.30, 6.35, (.62, 1.04, 1.46, 1.88, 2.26), one, 231)
    solid.append((x0 + .15, 4.8, .3, 3.1, 1.2))
    # 판매대
    cx, a, e, top = -3.45, 3.15, 5.85, .98
    solid.append(counter(b, (cx, a), (cx, e), (-1, 0), top, 600, 1.05))
    t = F + top
    for y, r, l, tone in ((3.45, .045, .26, TALLOW), (3.58, .036, .18, HONEY), (3.52, .030, .12, RED), (5.55, .05, .20, HONEY), (5.68, .034, .27, TALLOW)):
        candles.append(candle(b, [cx - .10 - .12 * (int(y * 100) % 3) / 2, y, t], r, l, tone, True, 14))
    for j in range(6):           # 묶어 파는 초
        for k in range(3 - j // 3):
            lathe(b, "wax", [cx - .36, 4.55 + .024 * j + .012 * k, t + .012 + .021 * (j // 3 * 0 + k)], [(.001, 0), (.0105, .004), (.0105, .235), (.001, .24)], [1, .04, 0], 8, .5, (*TALLOW, 1), "room")
    lathe(b, "rope", [cx - .24, 4.62, t + .03], [(.075, -.004), (.08, 0), (.075, .004)], [1, 0, 0], 12, .1, group="room")
    book(b, cx - .22, 5.10, t + .003, np.pi / 2 - .1, (.34, .24, .04), (.22, .10, .05))
    P("wooden_bowl_02", cx - .20, 4.10, .2, 1.2, top)
    for i in range(5):           # 밀랍 덩이
        c = np.array([cx - .20 + .035 * np.cos(i * 2.1), 4.10 + .035 * np.sin(i * 2.1), t + .05 + .012 * i])
        b.rock("wax", c, [.05, .045, .035], np.eye(3), 4, .10, .4, 940 + i, (*HONEY, 1), "room")
    # 창 아래의 진열대
    dy0, dy1, dz = 1.05, 5.55, .74
    for j in range(2):
        b.beam(PLANK, [x1 - .12 - .19 * j, dy0, F + dz], [x1 - .12 - .19 * j, dy1, F + dz], .186, .036, Z, tile=.9, wob=.002, chamfer=.008, seed=300 + j, color=shade((1.3, 1.08, .84)), group="room")
    for y in np.linspace(dy0 + .1, dy1 - .1, 5):
        b.beam(TIMBER, [x1 - .34, y, F], [x1 - .34, y, F + dz - .02], .06, .06, [1, 0, 0], tile=.7, wob=.002, chamfer=.010, color=shade(1.0), seed=int(y * 9), group="room")
    solid.append((x1 - .22, (dy0 + dy1) / 2, .44, dy1 - dy0, .8))
    y, r = dy0 + .12, np.random.default_rng(77)
    while y < dy1 - .2:
        k = r.random()
        if k < .28:
            P("wooden_lantern_01", x1 - .22, y + .13, r.uniform(0, 6), .62, dz + .018)
            y += .36
        else:
            tone = np.array(tones[int(r.integers(len(tones)))])
            for j in range(4):
                rad = r.uniform(.024, .05)
                candle(b, [x1 - .13 - .15 * (j % 2), y + rad + .055 * j, F + dz + .018], rad, r.uniform(.08, .26), tone * r.uniform(.92, 1.06))
            y += .34
    # 밀랍 상자, 벌통, 기름통
    P("wooden_crate_01", x0 + .95, y1 - .42, .06, 1.15)
    P("wooden_crate_01", x0 + 3.2, y1 - .42, -.08, 1.1)
    for i in range(7):
        c = np.array([x0 + 3.05 + .16 * (i % 3), y1 - .52 + .14 * (i // 3 % 2), F + .52 + .075 * (i // 5)])
        b.beam("wax", c - [.06, 0, 0], c + [.06, 0, 0], .11, .07, Z, tile=.5, chamfer=.010, wob=.002, seed=i, color=(*np.array(HONEY) * (.85 + .05 * (i % 4)), 1), group="room")
    sk = np.linspace(0, 1, 15)
    lathe(b, "rope", [x0 + 4.05, y1 - .42, F], [(.21 * np.sqrt(max(1 - t_ ** 2.6, 0)) + .008 * np.sin(t_ * 44) + .001, .40 * t_) for t_ in sk], n=22, tile=.14, color=(1.15, .92, .58, 1), group="room")
    solid += [(x0 + .95, y1 - .42, .65, .6, .6), (x0 + 3.6, y1 - .42, 1.4, .55, .6)]
    I.shelf(b, (x0 + 1.5, y1), (x1 - 1.1, y1), F + 1.62, (0, -1), 671)
    for i, x in enumerate(np.linspace(x0 + 1.75, x1 - 1.4, 8)):
        if i % 2:
            P("wooden_lantern_01", x, y1 - .15, i * 1.1, .58, 1.636)
        else:
            for j in range(3):
                candle(b, [x - .07 + .07 * j, y1 - .13 - .03 * (j % 2), F + 1.636], .028, .14 + .05 * j, tones[(i + j) % 11])
    solid.append(ladder(b, x0 + 2.05, y1, C))
    rooms.rug(b, -1.95, 5.75, F, 1.4, 1.9, "room", 5, ((.42, .24, .12), (.82, .66, .36)))
    P("wooden_bucket_02", x0 + 1.35, 2.75, .4, .7)
    lamps = [lantern_at(b, put, -1.75, 5.7, C - .84, C, .35)]
    for x, y, z, s in ((-1.05, 1.75, .80, .8), (-1.35, 3.25, .92, .9), (-1.0, 4.35, .78, .75), (-1.9, 2.45, .74, .7)):
        q = lantern_at(b, put, x, y, C - z, C, y * 2, s)
        if s > .77:
            lamps.append(q)
    return fire, lamps, candles, solid


def book(b, x, y, z, a, size=(.24, .17, .035), tone=(.20, .085, .06)):
    """덮어 둔 장부. 길드의 것과 같다."""
    c, s = np.cos(a), np.sin(a)
    u, p = np.array([c, s, 0]) * size[0] / 2, np.array([x, y, z])
    b.beam("sack", p - u * .96 + Z * size[2] / 2, p + u * .96 + Z * size[2] / 2, size[1] * .94, size[2] * .74, Z, tile=.3, chamfer=.002, wob=0, group="room", color=shade((1.5, 1.4, 1.2)))
    for k in (0, 1):
        b.beam("sack", p - u + Z * (size[2] * k), p + u + Z * (size[2] * k), size[1], .006, Z, tile=.4, chamfer=.002, wob=0, group="room", color=(*tone, 1))


def furnish(b, h, put):
    rng = np.random.default_rng(h.seed + 5)
    P = lambda name, x, y, a=0.0, s=1.0, z=0.0, tilt=None, color=(1, 1, 1, 1): put(name, [x, y, F + z], a, s, tilt, color, "room")
    fire, lamps, candles, solid = {"tv": tavern, "ap": apothecary, "cd": chandler}[h.name](b, h, put, P, rng)
    solid.append((I.bounds(h)[0] + .36, fire[1], .85, 1.85, 2.0))
    return fire, lamps, candles, solid


I.furnish = furnish


def light(size):
    low = by_path("lower_light", "../lower/light.py")
    low.bakery.GAME, low.OUT = B.GAME, B.OUT
    low.main(size, 3.4)


def note():
    """게임이 사람의 자리를 건물 좌표로 읽을 수 있게 집의 자리와 크기, 문을 함께 적는다."""
    path = f"{B.GAME}/homes.json"
    info = json.load(open(path))
    for h in B.L.HOUSES:
        x, y, z = h.at
        u, w, _ = h.doors["F"]
        info[h.name].update(at=[round(x, 3), round(z, 3), round(-y, 3)], depth=round(float(h.D), 3), long=round(float(h.L), 3), door=[round(float(u), 3), w])
    json.dump(info, open(path, "w"), ensure_ascii=False, indent="\t", default=float)


if __name__ == "__main__":
    kind = sys.argv[1]
    if kind == "geometry":
        os.makedirs(B.OUT, exist_ok=True)
        os.makedirs(B.GAME + "/models", exist_ok=True)
        os.makedirs(B.GAME + "/textures", exist_ok=True)
        B.homes()
        note()
    elif kind == "look":
        B.shot(f"{B.OUT}/homes.blend", "look", sys.argv[2:], B.HOME_ALBEDO, False)
    elif kind == "bake":
        B.bake_homes(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]))
    elif kind == "light":
        light(int(sys.argv[2]))
    elif kind == "door":
        import doors
        doors.cut(B.L.HOUSES, PLACES)
