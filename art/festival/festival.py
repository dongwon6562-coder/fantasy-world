"""광장의 축제. 등불 줄, 모닥불, 잔칫상, 악사의 자리, 과녁 놀이를 지어 내보내고 빛을 굽는다. 차례는 README.md에 있다.

/root/bv/bin/python festival.py geometry | bake <festival|square> <sky|sun|lamp|daysky|daysun|feast> <크기> <샘플> | light <크기>
좌표는 광장과 같다: +y가 골목 쪽, x가 오른쪽. 게임에서는 z = -y.
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "../square"), os.path.join(HERE, "../bakery"), os.path.join(HERE, "../alley")]

from geo import Builder, fbm, unit   # noqa: E402
from layout import IRON, PLANK, ROCK, TIMBER, shade   # noqa: E402
from room import lathe   # noqa: E402
from square import slope   # noqa: E402

ROOT = os.environ.get("OUT_DIR", "/root/build")
OUT = ROOT + "/festival"
GAME = os.path.join(HERE, "../../game/events")
Z = np.array([0, 0, 1.])
FIRE = (.9, -14.3)
POLES = {"a": (-2.75, -10.3), "b": (4.55, -10.7), "c": (4.75, -15.9), "d": (-2.9, -17.2), "e": (-3.3, -26.9), "g": (4.2, -19.0)}
HIGH = 4.25                                     # 장대의 높이
TABLES = ((.6, -23.4), (.6, -26.2))
LONG, WIDE, TOP = 3.7, .82, .76                 # 잔칫상
BENCH, SIT = .70, .45
STAGE = (-4.75, -11.75)                         # 악사들이 앉는 낮은 마루
LOGS = (4.75, -17.2)                           # 쌓아 둔 장작. 춤추는 자리를 비켜 둔다
BARREL = (-4.9, -27.2)
BOOTH = (-10.55, -28.35)
RED, GOLD, BLUE, GREEN, CREAM = (.60, .10, .07), (.86, .56, .12), (.14, .27, .40), (.24, .36, .15), (.92, .84, .68)
rng = np.random.default_rng(7)
LAMPS = []                                      # [자리, 세기]
SPREAD = {}                                     # 게임이 알아야 하는 자리


def ground(x, y):
    return float(slope(x, y)) + .02


def at(x, y, z=0.0):
    return np.array([x, y, ground(x, y) + z])


def sheaf(b, foot, h=.95, r=.10, lean=(0, 0), seed=0):
    """밀 한 단. 허리를 끈으로 묶고 위아래가 벌어진다."""
    g = np.random.default_rng(seed)
    foot = np.asarray(foot, float)
    for i in range(24):
        t, k = g.uniform(0, 2 * np.pi), np.sqrt(g.random())
        d = np.array([np.cos(t), np.sin(t), 0]) * k
        top = foot + d * r * 2.2 + Z * h * g.uniform(.90, 1.05) + np.array([*lean, 0]) * h
        mid = foot + d * r * .55 + Z * h * .48 + np.array([*lean, 0]) * h * .45
        low = foot + d * r * 1.25
        tone = (*np.array([1.05, .80, .42]) * g.uniform(.75, 1.15), 1)
        b.sweep("straw", [low, mid, top - (top - mid) * .16], .007, .007, [.3, .9, .1], tile=.3, chamfer=.002, wob=0, caps=False, color=tone, group="sheaf")
        e = unit(top - mid)
        lathe(b, "straw", top - e * .10, [(.003, 0), (.014, .03), (.013, .09), (.001, .15)], e, 4, .1, (*np.array([1.15, .82, .38]) * g.uniform(.8, 1.1), 1), "sheaf", density=.5)
    lathe(b, "rope", foot + Z * h * .46 + np.array([*lean, 0]) * h * .43, [(r * .60, 0), (r * .70, .02), (r * .70, .05), (r * .60, .07)], n=12, tile=.12, group="sheaf")


def ribbon(b, top, length, way, color, seed, width=.055):
    """장대에서 늘어진 댕기."""
    g = np.random.default_rng(seed)
    n = 9
    t = np.linspace(0, 1, n)
    way = unit([*way, 0])
    side = np.cross(way, Z)
    p = np.asarray(top, float) + way * (.05 + .10 * np.sin(t * 5 + g.uniform(0, 6)) * t + .10 * t)[:, None] - Z * (length * t)[:, None] + side * (.05 * np.sin(t * 7 + g.uniform(0, 6)) * t)[:, None]
    twist = .8 * np.sin(t * 4 + g.uniform(0, 6))
    w = side * np.cos(twist)[:, None] + way * np.sin(twist)[:, None]
    P = np.stack([p - w * width / 2, p + w * width / 2])
    uv = np.stack(np.broadcast_arrays(np.array([[0], [width]]), (t * length)[None]), -1)
    for flip in (0, 1):
        b.grid("linen", P + (.002 if flip else 0), uv * 1.5, uv, (*color, 1), flip=bool(flip), group="ribbon", density=.6)


def pole(b, name, h=HIGH):
    x, y = POLES[name]
    p = at(x, y)
    b.sweep(TIMBER, p + Z * np.linspace(-.1, h, 9)[:, None], .105, .105, [0, 1, 0], tile=.8, chamfer=.03, wob=.004, seed=ord(name), color=shade((1.75, 1.45, 1.1)), taper=np.linspace(1.05, .72, 9), group="poles")
    for i in range(9):                       # 발치를 괸 돌
        t = i / 9 * 2 * np.pi
        b.rock(ROCK, p + [.17 * np.cos(t), .17 * np.sin(t), .05], [.15, .13, .15], np.eye(3), 4, .12, 1.2, 40 + i + ord(name), shade(.95, .15, rng), "poles")
    for i in range(5):                       # 끈을 감은 자리
        lathe(b, "rope", p + Z * (h - .32 + i * .03), [(.050, 0), (.062, .015), (.050, .03)], n=10, tile=.12, group="poles")
    for i in range(3):
        t = i * 2.1 + ord(name)
        sheaf(b, p + [.05 * np.cos(t), .05 * np.sin(t), h - .55], .92, .085, (.22 * np.cos(t), .22 * np.sin(t)), ord(name) * 10 + i)
    for i, c in enumerate((RED, GOLD, CREAM, BLUE)):
        t = i * 1.57 + ord(name) * .7
        ribbon(b, p + Z * (h - .30), 1.0 + .3 * (i % 2), (np.cos(t), np.sin(t)), c, i + ord(name) * 5)
    for i in range(2):
        t = ord(name) * 1.3 + i * 2.4
        sheaf(b, p + [.30 * np.cos(t), .30 * np.sin(t), 0], 1.05, .11, (-.12 * np.cos(t), -.12 * np.sin(t)), ord(name) * 20 + i)
    return p + Z * (h - .28)


def paper(b, top, size=1.0, tone=0):
    """등불 하나. 밀랍을 먹인 천을 나무 테에 씌웠다. top은 끈이 닿는 자리. 천은 게임에서 스스로 빛난다."""
    h, r = .30 * size, .125 * size
    c = np.asarray(top, float) - Z * (.10 * size + h)
    prof = [(r * .70, 0), (r * .92, h * .16), (r * 1.02, h * .42), (r * 1.0, h * .66), (r * .86, h * .88), (r * .66, h)]
    lathe(b, "paper", c, prof, n=14, tile=1.0, color=(tone, rng.random(), 1, 1), group="lamps", density=.3)
    for z, k in ((0, .72), (h, .68)):
        lathe(b, TIMBER, c + Z * (z - .008), [(r * k - .006, 0), (r * k + .007, 0), (r * k + .007, .016), (r * k - .006, .016)], n=12, tile=.3, color=(1.2, .9, .6, 1), group="lamps", density=.3)
    for i in range(3):
        t = i * 2.1
        b.beam("rope", c + [r * .66 * np.cos(t), r * .66 * np.sin(t), h], np.asarray(top, float), .005, .005, [.6, .8, 0], seg=1, tile=.1, chamfer=.001, wob=0, caps=False, group="lamps")
    LAMPS.append(((c + Z * h * .5).round(3).tolist(), round(size, 2)))


def string(b, p, q, sag, every=1.25, flags=False, size=1.0, seed=0):
    """두 점 사이에 늘어진 줄. 등불이나 세모 깃발을 단다."""
    p, q = np.asarray(p, float), np.asarray(q, float)
    span = np.linalg.norm(q - p)
    t = np.linspace(0, 1, max(9, int(span / .35)))
    curve = lambda u: p + (q - p) * np.asarray(u)[..., None] - Z * (4 * sag * np.asarray(u) * (1 - np.asarray(u)))[..., None]
    b.sweep("rope", curve(t), .016, .016, Z, tile=.12, chamfer=.004, wob=0, caps=False, group="strings")
    if flags:
        n = int(span / .30)
        tones = (RED, CREAM, GOLD, BLUE, CREAM, GREEN)
        d = unit((q - p) * [1, 1, 0])
        for i in range(n):
            u = (i + .5) / n
            a, c = curve(np.array(u - .115 / span)), curve(np.array(u + .115 / span))
            low = curve(np.array(u)) - Z * .27
            P = np.stack([np.stack([a + (c - a) * s for s in (0, .5, 1)]), np.stack([(a + low) / 2, (a + c) / 4 + low / 2, (c + low) / 2]), np.stack([low, low, low])])
            uv = np.stack(np.broadcast_arrays(np.array([[0, .5, 1.]]), np.array([[0], [.5], [1.]])), -1)
            b.grid("flag", P, uv, uv * .22, (*tones[(i + seed) % 6], 1), group="flags", density=.5)
        return
    n = max(1, int(round(span / every)))
    for i in range(n):
        u = (i + .5) / n
        paper(b, curve(np.array(u)), size * rng.uniform(.9, 1.12), (i + seed) % 3)


def fire(b):
    """모닥불: 둥글게 두른 돌, 세워 기댄 통나무, 아래의 숯."""
    c = at(*FIRE)
    g = np.random.default_rng(3)
    for i in range(15):
        t = i / 15 * 2 * np.pi
        ax = [np.array([np.cos(t), np.sin(t), 0]), np.array([-np.sin(t), np.cos(t), 0]), Z]
        b.rock(ROCK, c + ax[0] * .80 + Z * .08, [.28 * g.uniform(.85, 1.15), .33 * g.uniform(.85, 1.1), .27 * g.uniform(.8, 1.2)], ax, 6, .14, 1.4, 60 + i, shade((.62, .57, .52), .18, g), "fire")
    b.rock("dark", c + Z * .02, [1.35, 1.35, .10], np.eye(3), 9, .2, .7, 80, (1, 1, 1, 1), "fire")
    for i in range(11):
        t = i / 11 * 2 * np.pi + g.uniform(-.12, .12)
        d = np.array([np.cos(t), np.sin(t), 0])
        low, top = c + d * g.uniform(.50, .60) + Z * .03, c - d * .06 + Z * g.uniform(.98, 1.25) + np.array([-d[1], d[0], 0]) * g.uniform(-.1, .1)
        burn = np.linspace(1, .22, 6)[:, None]
        n = 9
        col = np.ones((6, n, 4))
        col[..., :3] = (np.array([1.5, 1.2, .92]) * g.uniform(.8, 1.1)) * burn[:, None]
        w = g.uniform(.085, .125)
        b.sweep("bark_block" if i % 3 else TIMBER, low + (top - low) * np.linspace(0, 1, 6)[:, None], w, w, [.2, .3, .9], tile=.6, chamfer=w * .32, wob=.006, seed=90 + i, color=col, group="fire", caps=False)
    for i in range(7):                       # 옆에 쌓아 둔 장작
        x, y, z = -.24 + .16 * (i if i < 4 else i - 3.5), 0, .07 + (.13 if i > 3 else 0)
        o = at(*LOGS)
        b.sweep("bark_block", [o + [x, -.42, z], o + [x, .0, z], o + [x + .01, .42, z]], .14, .14, Z, tile=.6, chamfer=.045, wob=.008, seed=110 + i, color=shade(1.2, .15, g), group="fire")
    SPREAD["fire"] = c.round(3).tolist()


LOAF = None


def loaf(b, p, yaw, s=1.0, long=1.0):
    n, m = 13, 9
    a, q = np.meshgrid(np.linspace(0, 2 * np.pi, n), np.linspace(.001, np.pi, m))
    x, y, z = np.sin(q) * np.cos(a), np.sin(q) * np.sin(a), np.cos(q)
    V = np.stack([x * .15 * long, y * .095, (np.sign(z) * np.abs(z) ** .8 * .062) + .055], -1) * s
    r = np.sqrt((1 - z) / 2) * .97
    uv = np.stack([.5 + .5 * r * np.cos(a), .5 + .5 * r * np.sin(a)], -1)
    c, t = np.cos(yaw), np.sin(yaw)
    V = V @ np.array([[c, t, 0], [-t, c, 0], [0, 0, 1]]) + p
    b.grid("crust_long", V, uv, np.stack([a * .1, q * .08], -1), group="food", flip=True, density=.8)


def candle(b, p, h=.12):
    lathe(b, "linen", p, [(.0, 0), (.022, 0), (.021, h - .012), (.018, h), (.004, h - .004)], n=9, tile=.3, color=(1.5, 1.35, 1.0, 1), group="food", density=.6)
    lathe(b, IRON, p - Z * .004, [(.0, 0), (.052, 0), (.055, .012), (.024, .010)], n=11, tile=.3, group="food", density=.6)
    SPREAD.setdefault("candles", []).append((p + Z * (h + .004)).round(3).tolist())


def table(b, put, k):
    """긴 잔칫상과 양쪽의 긴 의자. 흰 천을 덮고 먹을 것을 차린다."""
    x0, y0 = TABLES[k]
    c = at(x0, y0)
    g = np.random.default_rng(20 + k)
    kw = dict(tile=.8, wob=.003, chamfer=.010, group="tables")
    for s in (-1, 1):
        x = s * (LONG / 2 - .42)
        for t in (-1, 1):
            b.beam(TIMBER, c + [x, t * .33, 0], c + [x, -t * .20, TOP - .06], .075, .075, [1, 0, 0], seed=k * 9 + t + 2, color=shade((1.4, 1.2, 1.0)), **kw)
        b.beam(TIMBER, c + [x, -.36, TOP - .07], c + [x, .36, TOP - .07], .07, .07, Z, seed=k + 3, color=shade((1.4, 1.2, 1.0)), **kw)
    b.beam(TIMBER, c + [-LONG / 2 + .42, 0, .34], c + [LONG / 2 - .42, 0, .34], .06, .07, Z, seed=k + 5, color=shade((1.4, 1.2, 1.0)), **kw)
    for i in range(4):
        y = (i - 1.5) * .202
        b.beam(PLANK, c + [-LONG / 2, y, TOP - .02], c + [LONG / 2, y, TOP - .02], .198, .038, Z, tile=1., wob=.002, chamfer=.006, seed=30 + i + k * 7, color=shade((1.3, 1.15, .95), .1, g), group="tables")
    # 천: 위는 평평하고 가장자리에서 떨어져 주름이 진다
    u, v = np.meshgrid(np.linspace(-LONG / 2 - .015, LONG / 2 + .015, 75), np.concatenate([np.linspace(-1, -.001, 6), np.linspace(0, 1, 7), np.linspace(1.001, 2, 6)]))
    hang = np.where(v < 0, -v, np.where(v > 1, v - 1, 0))
    side = np.where(v < 0, -1, np.where(v > 1, 1, 0))
    y = (np.clip(v, 0, 1) - .5) * (WIDE + .02) + side * (.012 + hang * (.030 + .028 * np.sin(u * 13 + side) * hang + .012 * np.sin(u * 29 + 2 * side)))
    z = TOP + .004 + .002 * fbm(u * 6, v * 5, 5 + k) - hang * (.27 + .015 * np.sin(u * 5 + k))
    band = np.where((hang > .70) & (hang < .86), 1., 0.)[..., None]
    base = np.array([1.0, .95, .84]) * (1 - band) + np.array([.55, .10, .08]) * band
    col = np.concatenate([base * (.95 + .05 * fbm(u * 3, v * 3, 9)[..., None]), np.ones_like(band)], -1)
    along = np.cumsum(np.concatenate([[0], np.where(np.diff(v[:, 0]) > 0, np.where((v[1:, 0] <= 0) | (v[1:, 0] > 1), np.diff(v[:, 0]) * .27, np.diff(v[:, 0]) * WIDE), 0)]))
    uv = np.stack([u, np.broadcast_to(along[:, None], u.shape)], -1)
    P = c + np.stack([u, y, z], -1)
    b.grid("linen", P, uv / .8, uv, col, group="tables")
    b.grid("linen", P - np.stack([0 * u, side * .008, 0 * u + .003], -1), uv / .8, uv, col * [.8, .8, .8, 1], flip=True, group="tables", density=.3)
    for s in (-1, 1):                        # 긴 의자
        y = s * BENCH
        for i in range(2):
            b.beam(PLANK, c + [-LONG / 2 + .05, y + (i - .5) * .155, SIT - .02], c + [LONG / 2 - .05, y + (i - .5) * .155, SIT - .02], .15, .04, Z, tile=1., wob=.002, chamfer=.008, seed=61 + i + k * 5 + s, color=shade((1.35, 1.15, .95), .12, g), group="tables")
        for x in (-LONG / 2 + .4, LONG / 2 - .4):
            for t in (-1, 1):
                b.beam(TIMBER, c + [x, y + t * .11, 0], c + [x, y + t * .06, SIT - .04], .055, .055, [1, 0, 0], seed=70 + k, color=shade((1.3, 1.1, .9)), **kw)
    top = TOP + .006
    P = lambda name, x, y, a=0.0, s=1.0, z=0.0: put(name, c + [x, y, top + z], a, s, group="food")
    # 가운데 줄: 빵, 사과 바구니, 촛불, 과일 그릇
    for x in (-1.45, .15, 1.40):
        candle(b, c + [x + .05 * k, .02, top], g.uniform(.09, .15))
    for j, (x, yaw) in enumerate(((-1.12, .3), (-.98, 1.2), (.62, -.4), (.80, .7))):
        loaf(b, c + [x, .06 * (-1) ** j, top], yaw + k, g.uniform(.9, 1.1))
    P("carved_wooden_plate", -.55, .02, .3, 1.35)
    for i in range(5):
        a = i * 1.256
        P("food_apple_01", -.55 + .075 * np.cos(a), .02 + .075 * np.sin(a), a, 1.0, .018)
    P("food_apple_01", -.55, .02, 1, 1.0, .075)
    P("wicker_basket_01", 1.10, .05, .7, .62)
    for i in range(6):
        a = i * 1.05
        P("food_apple_01", 1.10 + .06 * np.cos(a), .05 + .06 * np.sin(a), a, .95, .075)
    P("wooden_bowl_02", -.18, .03, 0, 1.45)
    P("wooden_bowl_02", .40, -.02, 1, 1.25)
    lathe(b, "crust", c + [.40, -.02, top + .035], [(.0, .030), (.04, .028), (.075, .010), (.08, .0)], n=12, tile=.3, color=(.9, .7, .5, 1), group="food")
    lathe(b, "ceramic_jug", c + [-.80 + .05 * k, -.20, top], [(.0, .0), (.055, .0), (.085, .05), (.088, .10), (.060, .17), (.048, .21), (.060, .235), (.052, .232), (.042, .205)], n=16, tile=.5, color=(1, 1, 1, 1), group="food")
    seats = []
    for s in (-1, 1):
        for i in range(5):
            x = -1.42 + i * .71
            seats.append(dict(seat=[round(x0 + x, 3), round(-(y0 + s * BENCH), 3)], look=[round(x0 + x, 3), round(-y0, 3)], mug=[round(x0 + x + .19 * s, 3), round(-(y0 + s * .27), 3)]))
            P("carved_wooden_plate", x - .02 * s, s * .27, i, .78)
            if (i + k) % 2:
                loaf(b, c + [x - .02 * s, s * .27, top + .014], i * 2.0, .42, .8)
            elif i % 3 == 0:
                P("food_apple_01", x - .02 * s, s * .27, i, .9, .014)
    SPREAD.setdefault("seats", []).extend(seats)
    SPREAD["table"] = round(float(ground(x0, y0)) + TOP, 3)


def stage(b, put):
    """악사들의 낮은 마루. 짚단과 통에 둘러싸였다."""
    x, y = STAGE
    c = at(x, y)
    kw = dict(tile=.8, wob=.003, chamfer=.012, group="stage")
    w, d, h = 2.7, 1.55, .20
    for sx in (-1, 0, 1):
        b.beam(TIMBER, c + [sx * (w / 2 - .1), -d / 2, h - .10], c + [sx * (w / 2 - .1), d / 2, h - .10], .10, .16, Z, seed=5 + sx, color=shade((1.2, 1.0, .85)), **kw)
    for i in range(8):
        yy = -d / 2 + .1 + i * .194
        b.beam(PLANK, c + [-w / 2, yy, h - .02], c + [w / 2, yy, h - .02], .19, .04, Z, tile=1., wob=.002, chamfer=.007, seed=15 + i, color=shade((1.3, 1.12, .92), .14, rng), group="stage")
    spots = []
    for i, (sx, sy) in enumerate(((-.85, .05), (.05, .22), (.90, .0))):
        put("wooden_stool_01", c + [sx, sy, h], i, .95, group="stage")
        spots.append([round(x + sx, 3), round(-(y + sy), 3)])
    SPREAD["stage"] = dict(at=spots, floor=round(float(c[2]) + h, 3))
    for i, (sx, sy) in enumerate(((-1.55, .6), (-1.60, -.55), (1.62, .72))):
        for j in range(2):
            sheaf(b, at(x + sx + .13 * j, y + sy + .1 * j), 1.1, .12, (.06 * (-1) ** j, .05), 300 + i * 3 + j)
    put("wine_barrel_01", at(x - .55, y + 1.12), .4, .95, group="stage")


def barrel(b, put):
    """맥주통을 괴어 놓은 받침."""
    x, y = BARREL
    c = at(x, y)
    kw = dict(tile=.8, wob=.003, chamfer=.012, group="barrel")
    for s in (-1, 1):
        for t in (-1, 1):
            b.beam(TIMBER, c + [s * .42, t * .36, 0], c + [s * .34, t * .28, .62], .08, .08, [0, 1, 0], seed=s + t + 3, color=shade((1.3, 1.1, .9)), **kw)
        b.beam(TIMBER, c + [s * .34, -.42, .62], c + [s * .34, .42, .62], .09, .10, Z, seed=s + 5, color=shade((1.3, 1.1, .9)), **kw)
    for k, dy in enumerate((-.0,)):
        tilt = [[0, 0, 1], [0, 1, 0], [-1, 0, 0]]
        put("wine_barrel_01", c + [-.45, dy, 1.02], 0, .98, tilt, group="barrel")
    lathe(b, TIMBER, c + [.46, 0, .74], [(.0, .14), (.022, .14), (.026, .0), (.022, -.02)], (1, 0, 0), 8, .3, (1.6, 1.3, 1.0, 1), "barrel")
    b.beam(TIMBER, c + [.54, 0, .72], c + [.54, 0, .84], .02, .03, [1, 0, 0], tile=.3, chamfer=.004, wob=0, group="barrel")
    put("wooden_bucket_01", at(x + .62, y), .4, 1.0, group="barrel")
    SPREAD["barrel"] = [x, -y]


def booth(b, put):
    """사과 던지기: 뒤를 천으로 막고 선반에 나무 병을 세우는 자리. 병은 게임이 놓는다."""
    x, y = BOOTH
    c = at(x, y)
    kw = dict(tile=.8, wob=.003, chamfer=.012, group="booth")
    W = 2.3
    for s in (-1, 1):
        b.beam(TIMBER, c + [-.30, s * W / 2, 0], c + [-.30, s * W / 2, 2.35], .09, .09, [1, 0, 0], seed=s + 3, color=shade((1.4, 1.2, 1.0)), **kw)
        b.beam(TIMBER, c + [.30, s * W / 2, 0], c + [.30, s * W / 2, 2.12], .09, .09, [1, 0, 0], seed=s + 7, color=shade((1.4, 1.2, 1.0)), **kw)
        b.beam(TIMBER, c + [-.38, s * W / 2, 2.36], c + [.62, s * W / 2, 1.98], .07, .08, Z, seed=s + 9, color=shade((1.4, 1.2, 1.0)), **kw)
    for i, (zz, dx) in enumerate(((.95, .10), (1.42, -.14))):
        b.beam(PLANK, c + [dx, -W / 2, zz - .02], c + [dx, W / 2, zz - .02], .24, .045, Z, tile=1., wob=.002, chamfer=.008, seed=40 + i, color=shade((1.3, 1.1, .92)), group="booth")
    for i in range(3):                       # 아래를 가린 널
        b.beam(PLANK, c + [.22, -W / 2, .22 + i * .26], c + [.22, W / 2, .22 + i * .26], .03, .25, Z, tile=1., wob=.002, chamfer=.006, seed=50 + i, color=shade((1.05, .92, .78), .12, rng), group="booth")
    from square import cloth
    i0 = len(b.parts)
    cloth(b, (c + [.66, W / 2 + .15, 2.03], c + [.66, -W / 2 - .15, 2.03], c + [-.42, -W / 2 - .15, 2.42], c + [-.42, W / 2 + .15, 2.42]), .05, ((.92, .84, .68), (.60, .12, .08)), 77)
    u, v = np.meshgrid(np.linspace(0, 1, 33), np.linspace(0, 1, 9))
    F = c + np.stack([-.33 + .03 * np.sin(u * 23) * (.3 + v), (u - .5) * W, 2.28 - v * 2.0], -1)
    for s in (0, 1):
        b.grid("linen", F - [.006 * s, 0, 0], np.stack([u * W, v * 2], -1), np.stack([u * W, v * 2], -1), (.16, .25, .36, 1), flip=not s, group="stalls", density=.6)
    for p in b.parts[i0:]:
        p["group"] = "booth"
    put("wicker_basket_01", at(x + 2.55, y + .85), .4, 1.1, group="booth")
    for i in range(12):
        t, r = i * 2.4, .17 * np.sqrt((i + .5) / 12)
        put("food_apple_01", at(x + 2.55 + r * np.cos(t), y + .85 + r * np.sin(t), .15 + .02 * (i % 3)), t, 1.0, group="booth")
    SPREAD["booth"] = dict(shelves=[[round(x + .10, 3), round(float(c[2]) + .95, 3), -y], [round(x - .14, 3), round(float(c[2]) + 1.42, 3), -y]], stand=[round(x + 3.1, 3), -y], wide=W - .3)
    paper(b, c + [.55, W / 2, 1.98], .9, 1)
    paper(b, c + [.55, -W / 2, 1.98], .9, 0)


def arch(b):
    """골목에서 들어서는 문에 세운 밀단의 아치."""
    y = -8.85
    n = 25
    t = np.linspace(0, 1, n)
    x = np.where(t < .32, -1.42, np.where(t > .68, 1.42, 0))
    a = np.clip((t - .32) / .36, 0, 1) * np.pi
    x = np.where((t >= .32) & (t <= .68), -1.42 * np.cos(a), x)
    z = np.where(t < .32, t / .32 * 2.15, np.where(t > .68, (1 - t) / .32 * 2.15, 2.15 + .72 * np.sin(a)))
    P = np.stack([x, np.full(n, y), z + ground(0, y)], -1)
    b.sweep(TIMBER, P, .07, .07, [0, 1, 0], tile=.8, chamfer=.02, wob=.004, color=shade((1.3, 1.1, .9)), group="arch")
    g = np.random.default_rng(12)
    for i in range(230):                      # 밀이삭과 들꽃을 촘촘히 엮는다
        u = g.random() * (n - 1)
        k = min(int(u), n - 2)
        p = P[k] + (P[k + 1] - P[k]) * (u - k)
        if p[2] < .9 and g.random() < .5:
            continue
        along = unit(P[k + 1] - P[k]) * (1 if x[k] <= 0 or t[k] < .5 else -1)
        q = g.uniform(0, 2 * np.pi)
        out = np.array([0, 1, 0]) * np.cos(q) + np.cross(along, [0, 1, 0]) * np.sin(q)
        d = unit(along * .8 + out * g.uniform(.35, .8))
        s = p + out * .035
        l = g.uniform(.16, .26)
        b.sweep("straw", [s, s + d * l * .5, s + d * l + Z * -.01], .006, .006, [.3, .2, .9], tile=.3, chamfer=.002, wob=0, caps=False, color=(*np.array([1.0, .78, .40]) * g.uniform(.75, 1.15), 1), group="arch")
        lathe(b, "straw", s + d * l * .9, [(.003, 0), (.013, .02), (.014, .06), (.007, .10), (.001, .13)], d, 5, .1, (*np.array([1.1, .80, .36]) * g.uniform(.8, 1.1), 1), "arch", density=.5)
        if i % 4 == 0:
            tone = ((1.5, .95, .12), (.95, .10, .06), (1.5, 1.4, 1.2), (.22, .28, .85))[i // 4 % 4]
            o = p + out * .075
            for j in range(6):
                h = j / 6 * 2 * np.pi
                e1 = unit(np.cross(out, along))
                e = along * np.cos(h) + e1 * np.sin(h)
                w = unit(np.cross(out, e))
                Q = np.stack([np.stack([o - w * .004, o + w * .004]), np.stack([o + e * .022 - w * .014 + out * .008, o + e * .022 + w * .014 + out * .008]), np.stack([o + e * .042 - w * .008 + out * .003, o + e * .042 + w * .008 + out * .003])])
                fuv = np.stack(np.broadcast_arrays(np.array([[0, .02]]), np.array([[0], [.02], [.04]])), -1)
                b.grid("linen", Q, fuv * 3, fuv, (*tone, 1), flip=True, group="arch", density=.5)
                b.grid("linen", Q, fuv * 3, fuv, (*tone, 1), group="arch", density=.5)
            b.rock("straw", o + out * .008, [.018, .018, .012], np.eye(3), 3, .1, .1, i, (1.2, .8, .2, 1), "arch")
    for s, c in ((-1, RED), (1, RED), (-1, GOLD), (1, GOLD), (-1, CREAM), (1, CREAM)):
        ribbon(b, [s * (1.42 + (.03 if c == GOLD else 0)), y + .05, 2.15 + ground(0, y)], 1.0 + (.25 if c == GOLD else .1), (s, .4), c, int(abs(s * 7 + sum(c) * 10)))
    top = P[n // 2]
    paper(b, top - Z * .06, 1.25, 1)
    for s in (-1, 1):
        paper(b, [s * .92, y, top[2] - .26], .95, 0)
        for j in range(3):
            sheaf(b, at(s * (1.62 + .12 * j), y - .1 * j), 1.15, .12, (-.05 * s, .04 * j), 400 + j + s * 7)


def build(props):
    b = Builder()
    put = props(b)
    fire(b)
    top = {k: pole(b, k) for k in POLES}
    wall = lambda x, y, z: np.array([x, y, z])
    string(b, top["a"], top["b"], .55, 1.2, seed=0)
    string(b, top["b"], top["c"], .40, 1.2, seed=1)
    string(b, top["c"], top["d"], .60, 1.2, seed=2)
    string(b, top["d"], top["a"], .55, 1.25, seed=0)
    string(b, top["a"], wall(-12.42, -12.6, 4.1), .75, 1.35, seed=1)
    string(b, top["d"], wall(-11.95, -19.4, 4.2), .7, 1.4, seed=2)
    string(b, top["c"], wall(12.2, -16.6, 4.3), .6, 1.4, seed=0)
    string(b, top["g"], wall(12.05, -23.2, 4.1), .6, 1.4, seed=1)
    string(b, top["d"], top["e"], .8, 1.3, seed=2)
    string(b, top["g"], top["e"], .85, 1.2, seed=1)
    string(b, top["g"], wall(5.3, -31.55, 4.5), .85, 1.35, seed=0)
    string(b, top["e"], wall(3.4, -31.6, 4.5), .55, 1.3, seed=2)
    string(b, top["e"], wall(-12.0, -26.0, 4.5), .7, 1.4, seed=0)
    string(b, top["c"], top["g"], .25, 1.3, seed=1)
    for p, q, s, k in ((top["a"], wall(-5.6, -30.75, 7.6), 1.4, 0), (top["b"], wall(12.15, -14.4, 4.6), .5, 2), (top["g"], wall(-5.2, -30.75, 7.9), 1.0, 3), (top["b"] + Z * .1, top["d"] + Z * .1, .35, 1), (top["a"] + Z * .1, top["c"] + Z * .1, .35, 4)):
        string(b, p, q, s, flags=True, seed=k)
    for k in range(2):
        table(b, put, k)
    stage(b, put)
    barrel(b, put)
    booth(b, put)
    arch(b)
    for p in b.parts:                        # 가는 짚과 끈은 빛을 성기게 받아도 된다
        if p["mat"] in ("straw", "rope"):
            p["density"] = min(p["density"], .3)
    return b


def boxes():
    """부딪히는 것들: [가운데 x, z, 반폭, 반깊이, 도는 각도]"""
    out = [[x, -y, .16, .16, 0] for x, y in POLES.values()]
    out += [[x, -y, LONG / 2 + .02, BENCH + .16, 0] for x, y in TABLES]
    out += [[STAGE[0], -STAGE[1], 1.4, .82, 0], [BARREL[0], -BARREL[1], .55, .48, 0], [BOOTH[0], -BOOTH[1], .42, 1.25, 0], [BOOTH[0] + 2.55, -BOOTH[1] - .85, .28, .28, 0], [FIRE[0], -FIRE[1], .95, .95, 0], [LOGS[0], -LOGS[1], .42, .46, 0]]
    return out


def geometry():
    import bpy
    import assemble as alley
    import build_square
    models = {**np.load(f"{ROOT}/models.npz"), **np.load(f"{ROOT}/inn/models.npz")}
    b = build(build_square.placer(models))
    print("texel", round(b.pack(1024, .02), 4))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    c = bpy.data.collections.new("static")
    bpy.context.scene.collection.children.link(c)
    for name in ("nature", "collision"):
        bpy.context.scene.collection.children.link(bpy.data.collections.new(name))
    bpy.data.collections["collision"].objects.link(bpy.data.objects.new("collision", bpy.data.meshes.new("collision")))
    groups, tris = {}, {}
    for p in b.parts:
        m = p["v"].mean(0)
        chunk = int(m[1] < -20) if p["group"] in ("lamps", "strings", "flags", "poles", "sheaf", "ribbon") else 0
        groups.setdefault((p["mat"], p["group"], chunk), []).append(p)
    for (mat, g, k), ps in groups.items():
        alley.make_object(f"{mat}__{g}_{k}", ps, True, c)
        tris[f"{mat} {g}"] = tris.get(f"{mat} {g}", 0) + sum(len(p["f"]) * 2 for p in ps)
    print(sum(tris.values()), len(groups), tris)
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(GAME + "/models", exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/festival.blend", compress=False)
    for o in bpy.data.objects:
        o.select_set(o.name in c.objects)
    bpy.ops.export_scene.gltf(filepath=f"{GAME}/models/festival.glb", use_selection=True, export_format="GLB", export_tangents=False, export_image_format="NONE",
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_yup=True)
    flip = lambda p: [p[0], p[2], -p[1]]
    SPREAD["candles"] = [flip(p) for p in SPREAD["candles"]]
    SPREAD["fire"] = flip(SPREAD["fire"])
    SPREAD["lamps"] = [[*np.round(flip(p), 3).tolist(), s] for p, s in LAMPS]
    SPREAD["blocks"] = [[round(float(v), 3) for v in r] for r in boxes()]
    json.dump(SPREAD, open(f"{GAME}/festival.json", "w"), separators=(",", ":"))
    print(len(LAMPS), "등불", os.path.getsize(f"{GAME}/models/festival.glb") // 1024, "KB")


def bake(who, kind, size, samples):
    """festival은 축제의 물건에, square는 광장에 굽는다. feast가 등불과 모닥불의 빛이다."""
    import bpy
    import assemble as alley
    mine, other = (f"{OUT}/festival.blend", f"{ROOT}/square/square.blend") if who == "festival" else (f"{ROOT}/square/square.blend", f"{OUT}/festival.blend")
    out = f"{OUT}/{who}"
    os.makedirs(out, exist_ok=True)
    albedo = dict(alley.ALBEDO, straw=(.42, .30, .13), paper=(.5, .4, .25), flag=(.3, .2, .15), crust_long=(.3, .17, .07), crust=(.3, .17, .07), ceramic_jug=(.25, .16, .1), bark_block=(.10, .07, .05))
    spread = json.load(open(f"{GAME}/festival.json"))

    def point(p, power, radius, color):
        l = bpy.data.lights.new("feast", "POINT")
        l.energy, l.shadow_soft_size, l.color = power, radius, color
        o = bpy.data.objects.new("feast", l)
        o.location = (p[0], -p[2], p[1])
        bpy.context.scene.collection.objects.link(o)

    def kindle(baked):
        """등불과 불을 켠다. 등불의 천은 스스로 빛나므로 빼 둔다."""
        for o in list(bpy.data.objects):
            if o.name.startswith("paper__"):
                baked = [q for q in baked if q != o]
                bpy.data.objects.remove(o)
        for x, y, z, s in spread["lamps"]:
            point((x, y, z), 14.0 * s * s, .09, (1, .55, .22))
        for x, y, z in spread["candles"]:
            point((x, y + .03, z), 1.0, .015, (1, .52, .19))
        x, y, z = spread["fire"]
        for h, w in ((.42, 400), (.85, 380), (1.35, 220)):
            point((x, y + h, z), w, .28, (1, .42, .12))
        return baked
    alley.bake(kind, size, samples, mine, out, other, albedo, kindle if kind == "feast" else None)


def light(size):
    """구운 빛을 게임의 그림으로 합친다. 낮, 노을, 밤의 빛과, 등불을 켰을 때 더할 빛(feast)."""
    from lightmap import SUN, denoise
    from sky import write_hdr
    from textures import write_import
    import day
    def read(who, kind, n):
        return np.load(f"{OUT}/{who}/lm_{kind}_{n}.npy").astype(np.float32)
    os.makedirs(GAME + "/textures", exist_ok=True)

    def write(name, a):
        write_hdr(f"{GAME}/textures/{name}.hdr", np.minimum(a, 10)[::-1])
        write_import(f"{GAME}/textures/{name}.hdr", 0, False, False)
        print(name, np.percentile(a[a.sum(-1) > 0].mean(-1), [5, 50, 99]).round(3))
    write("feast_square", denoise(np.minimum(read("square", "feast", 2048), 12), 1.2))
    write("feast_festival", denoise(np.minimum(read("festival", "feast", size), 12), 1.0))
    if os.path.exists(f"{OUT}/festival/lm_sky_{size}.npy"):
        sky, sun, lamp = (read("festival", k, size) for k in ("sky", "sun", "lamp"))
        write("lightmap", denoise(sky, 1.4) * 1.45 + denoise(sun * SUN.astype(np.float32), 1.6) + denoise(np.minimum(lamp, 12), 1.0) * .55)
        grey = lambda a: a.mean(-1, keepdims=True)
        write("nightmap", denoise(grey(sky), 1.4) * np.array([.20, .27, .42], np.float32) + denoise(grey(sun), 1.6) * np.array([.22, .29, .42], np.float32) + denoise(np.minimum(lamp, 12), 1.0) * 1.15)
        write("daymap", denoise(read("festival", "daysky", size), 1.4) * 1.15 + denoise(read("festival", "daysun", size) * day.SUN.astype(np.float32), 1.6))


if __name__ == "__main__":
    if sys.argv[1] == "geometry":
        geometry()
    elif sys.argv[1] == "bake":
        bake(sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5]))
    else:
        light(int(sys.argv[2]))
