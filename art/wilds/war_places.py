"""옛 전쟁의 들(war.py)에 남은 것들(0.1.65). 짓는 법은 places.py와 같다. 앞은 +z. 자리는 war_town.py.

/root/bv/bin/python art/wilds/war_places.py [조각 ...]   -> game/wilds/models/war.glb (조각을 적으면 /tmp/war_some.glb)
조각: keepnorth, keepwest, keepsouth, keepeast, keepgate, keepdonjon, keepchapel, keepyard 무너진 대성채(원점은 성의 가운데), soldierbridge 병사들이 나무로 이어 붙인 다리, pavilion 큰 천막, warbanner 깃발, stakes 말뚝 울, mantlet 화살막이,
     ballista 큰 쇠뇌, trebuchet 부서진 투석기, siegetower 불탄 공성탑, shotpile 돌포탄, weaponrack 창걸이, coldfire 꺼진 모닥불, warmine 땅굴의 입구, scraphouse/scraphigh 방패를 기와처럼 붙인 집, ironforge 대장간, scrapheap 고철 더미, spearfence 창으로 만든 울타리, swordcairn 칼 무덤,
     oathstone 맹세의 돌, lonesword 언덕의 칼, graves 이름 없는 무덤, ogreden 오우거의 굴, ogrefire 화덕, ribs 짐승의 뼈, crowtree 까마귀 나무, shell 지붕이 없는 집, coldbeacon 꺼진 봉화대, 창과 칼과 투구(spike_a~c, blade_a, helm, targe)
"""
import white_places as W5
from white_places import *             # noqa: F403
from white_places import core, craggy, afar, slices, V, H, M, UP, TAU, put, solid, skin, beam, log, block, stone, turn, cut, ring, barrel, barrel as _b, house, face, bar, boards, planked, round_, pierced, rope, crag, gables, wheel, Side, sides, snapshot, rotate_since, cloth, fbm, smooth, footing, door          # noqa: E402
import os
import sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
W5.P_.FINE[:] = [.6, 6]
rng = lambda s: np.random.default_rng(s)


def both(n, surface, P, size=1.2, tone=.7, under=.5):
    """양쪽에서 보이는 천"""
    c = cloth(P, size); v, t, uv, nn, s = c; put(n, surface, (v + nn * .006, t, uv, nn, s), tone=tone); put(n, surface, (v - nn * .006, t[:, ::-1], uv, -nn, s), tone=tone * under)


def heap(n, x, z, count, spread, big, seed, high=.5, y=0.):
    """무너져 쌓인 돌무더기. 가운데가 높다"""
    g = rng(seed)
    for i in range(count):
        q, r = g.uniform(0, TAU), np.sqrt(g.random()); s = big * np.exp(g.normal(-.35, .4)); put(n, "rock", turn(block((s * 1.4, s * .75, s), int(g.integers(9999)), sub=2), g.uniform(0, 6), (x + np.cos(q) * r * spread, y + max(0, 1 - r) * high * g.uniform(.5, 1) + s * .15, z + np.sin(q) * r * spread)), tone=g.uniform(.45, .95))
    if high > 1: solid(n, (x, y + high * .25, z), (spread * 1.0, high * .7, spread * 1.0)); solid(n, (x, y + high * .15, z), (spread * 1.5, high * .3, spread * 1.5), .78)


# ------------------------------------------------------------------ 대성채
RINGS = [(48, 3), (41, 27), (10, 47), (-32, 38), (-50, 2), (-34, -36), (8, -48), (40, -28)]


def curtain(n, i, tops, seed, thick=2.3):
    a, b = V(*RINGS[i]), V(*RINGS[(i + 1) % 8]); L = np.hypot(*(b - a)); w = (b - a) / L; a, b = a + w * 2.2, b - w * 2.2; L -= 4.4; g = rng(seed); holes = [(L * f, .26, 3.2, 4.4) for f in np.arange(5, L - 3, 7.) / L if np.interp(f, np.linspace(0, 1, len(tops)), tops) > 6.4]
    pierced(n, a, b, list(tops), thick, holes, seed, low=-5.); core(n, a, b, list(tops), holes, low=-4.); s = V(-w[1], w[0]); yaw = np.arctan2(-w[1], w[0]); out = -1 if s @ (a + b) > 0 else 1
    for d in np.arange(.6, L, 1.55):          # 성가퀴와 걷는 길
        h = np.interp(d / L, np.linspace(0, 1, len(tops)), tops); p = a + w * d - s * out * (thick / 2 - .3)
        if h > 7.2 and g.random() < .8:
            for k in range(3): put(n, "rock", turn(block((.95, .36, .6), int(g.integers(9999)), sub=2), yaw + g.normal(0, .03), (p[0], h + .22 + .34 * k, p[1])), tone=g.uniform(.55, .95))
    for d in np.arange(2, L, 6.5):          # 받침벽
        h = np.interp(d / L, np.linspace(0, 1, len(tops)), tops)
        if h < 4: continue
        for y in np.arange(-3, h * .62, .62): k = 1 - max(y, 0) / (h * .75); p = a + w * d - s * out * (thick / 2 + .1 + .35 * k); put(n, "rock", turn(block((1.3, .64, .7 + .7 * k), int(g.integers(9999)), sub=2), yaw, (p[0], y, p[1])), tone=g.uniform(.5, .85))
    for d in np.linspace(0, L, 24):          # 허물어진 데는 안팎으로 돌이 흘러내렸다
        h = np.interp(d / L, np.linspace(0, 1, len(tops)), tops)
        if h < 5: p = a + w * d; [heap(n, *(p + s * e * g.uniform(1.2, 3.4)), 7, 2.0, .95, int(g.integers(9999)), 1.0 - h * .1) for e in (-1, 1)]


def stump(n, x, z, R, high, broke, seed, way=0., low=-4.):
    """허물어진 둥근 탑. way 쪽이 broke만큼 무너졌다"""
    g = rng(seed); y = low; row = 0
    while y < high:
        h = g.uniform(.5, .62); m = int(TAU * R / 1.05)
        for i in range(m):
            q = (i + .5 * (row % 2)) / m * TAU; a = np.angle(np.exp(1j * (q - way))); top = high - broke * np.exp(-(a / 1.05) ** 2) + .7 * np.sin(q * 3 + seed)
            if y > top: continue
            put(n, "rock", turn(block((TAU * R / m * 1.13, h * 1.04, 1.15), int(g.integers(9999)), sub=2), -q + np.pi / 2, (x + np.cos(q) * R, y + h / 2, z + np.sin(q) * R)), tone=g.uniform(.45, .92))
        y += h * .97; row += 1
    a = np.linspace(0, TAU, 41)[:, None]; yy = np.linspace(low, 1, 6)[None] * np.array([[1.]]); topq = high - broke * np.exp(-(np.angle(np.exp(1j * (a[:, 0] - way))) / 1.05) ** 2) - .9; k = np.linspace(0, 1, 14)[None]; P = np.stack([x + np.cos(a) * (R - .45) + 0 * k, low + (topq[:, None] - low) * k, z + np.sin(a) * (R - .45) + 0 * k], -1)
    skin(n, "wall", P, 2.3, out=-np.stack([np.cos(a), a * 0, np.sin(a)], -1), tone=.45); f = np.linspace(0, 1, 4)[:, None]; aa = a[:, 0][None]; skin(n, "slab", np.stack(np.broadcast_arrays(x + np.cos(aa) * f * R, .05 + 0 * aa * f, z + np.sin(aa) * f * R), -1), 1.8, out=UP, tone=.5)
    for i in range(16):
        q = i / 16 * TAU; h = high - broke * np.exp(-(np.angle(np.exp(1j * (q - way))) / 1.05) ** 2); solid(n, (x + np.cos(q) * R, (h - 3) / 2, z + np.sin(q) * R), (TAU * R / 16 * 1.1, h + 3, 1.2), -q + np.pi / 2)
    heap(n, x + np.cos(way) * (R + 2.2), z + np.sin(way) * (R + 2.2), int(broke * 7), 4.0, 1.0, seed + 1, 1.7)


def keepnorth():
    n = "keepnorth"; curtain(n, 5, (8.6, 8.2, 8.4, 6.0, 7.6, 8.4), 631); curtain(n, 6, (8.4, 5.2, 2.0, .8, 1.6, 5.6, 8.0), 632); round_(n, *RINGS[6], 4.1, 13.6, rng(1), 5, crown=True)


def keepwest():
    n = "keepwest"; curtain(n, 3, (6.2, 8.2, 8.6, 8.2, 8.6), 633); curtain(n, 4, (8.6, 8.4, 7.0, 8.0, 8.4), 634); round_(n, *RINGS[4], 4.6, 16.5, rng(2), 6, crown=True); stump(n, *RINGS[5], 4.0, 11.5, 6.5, 635, way=2.2)
    x, z = RINGS[4]; W5.cone(n, (x, 17.6, z), 5.0, 6.0, rng(3), rows=14) if False else None
    for i in range(9): q = i / 9 * TAU; put(n, "char", beam((x + np.cos(q) * 4.2, 17.4, z + np.sin(q) * 4.2), (x + np.cos(q) * .5, 22.6 - .5 * (i % 3), z + np.sin(q) * .5), .2, .24, i), tone=.6) if i not in (2, 5) else None


def keepsouth():
    n = "keepsouth"; curtain(n, 1, (8.4, 8.0, 5.0, 2.2, 5.8, 8.2), 636); curtain(n, 2, (7.0, 3.0, .6, -1., .3, 2.4, 6.4), 637); stump(n, *RINGS[2], 4.0, 9.0, 6.5, 638, way=1.4); stump(n, *RINGS[3], 4.3, 12.5, 5.0, 639, way=-.6)


def keepeast():
    n = "keepeast"; curtain(n, 7, (8.2, 8.4, 7.6, 8.0), 640); round_(n, *RINGS[7], 3.9, 12.2, rng(4), 7, crown=False); heap(n, 38, -24, 22, 3.6, .9, 641, .9)


def keepgate():
    """성문: 두 둥근 탑 사이의 높은 문간. 문짝은 뜯겨 나가고 없다(문지기가 들고 다닌다)"""
    n = "keepgate"; g = rng(642); a, b = V(*RINGS[0]), V(*RINGS[1]); L = np.hypot(*(b - a)); w = (b - a) / L; s = V(-w[1], w[0]); s = s * np.sign(s @ (a + b)); yaw = np.arctan2(-w[1], w[0]); m = (a + b) / 2; at = lambda u, v: m + w * u + s * v
    for e in (-1, 1): p = at(e * 6.2, .8); round_(n, *p, 3.6, 12.8 if e < 0 else 10.4, g, 9 + e, crown=e < 0); pierced(n, at(e * 9.3, 0), at(e * (L / 2 - 1), 0), [9, 8.6, 9.], 2.3, [], 643 + e, low=-5.) if L / 2 > 10.5 else None
    for v in (-2.4, 2.2):          # 앞뒤의 무지개문
        for i in range(17): q = (i + .5) / 17 * np.pi; p = at(np.cos(q) * 3.0, v); put(n, "rock", turn(block((1.0, .7, 1.1), int(g.integers(9999)), sub=2), yaw, (p[0], 4.4 + np.sin(q) * 2.9, p[1])), tone=g.uniform(.6, 1))
    pierced(n, at(-3.4, .8), at(3.4, .8), [11., 11.2, 9.6], 4.4, [(3.4, 2.7, -.8, 4.2)], 645, low=-1.); before = snapshot(n)
    for i in range(9): p = at(-2.4 + i * .6, 1.4); put(n, "iron", beam((p[0], 7.4, p[1]), (p[0], 5.2 + .5 * (i % 2), p[1]), .1, .1, i), tone=.7)          # 올라가다 걸린 쇠창살
    for i in range(3): p, q = at(-2.6, 1.4), at(2.6, 1.4); put(n, "iron", beam((p[0], 5.9 + i * .6, p[1]), (q[0], 5.9 + i * .6, q[1]), .08, .1, i), tone=.7)
    for e in (-1, 1):          # 문 위에 걸린 찢어진 깃발
        p = at(e * 6.2, 4.5); u, v = np.meshgrid(np.linspace(-.8, .8, 9), np.linspace(0, 1, 15), indexing="ij"); d = v * (4.2 - 1.3 * np.abs(np.sin(u * 7 + e))); both(n, "azure" if e < 0 else "sable", np.stack([p[0] + w[0] * u + s[0] * .14 * np.sin(v * 8 + u * 3), 9.4 - d, p[1] + w[1] * u + s[1] * .14 * np.sin(v * 8 + u * 3)], -1), .9, .8)
    for i in range(6): q = at(g.uniform(-2, 2), g.uniform(4, 9)); put(n, "timber", beam((q[0], .15, q[1]), (q[0] + g.uniform(-2, 2), .3, q[1] + g.uniform(-2, 2)), .3, .22, i), tone=.5)
    heap(n, *at(5.4, 6.4), 16, 2.4, .8, 646, .8)


def keepdonjon():
    """가운데의 큰 탑. 남서쪽 귀퉁이가 꼭대기까지 갈라져 속의 마루와 계단이 보인다"""
    n = "keepdonjon"; g = rng(650); x0, x1, z0, z1 = -29, -9, -17, 1; T = 2.2
    for k, (a, b, tops) in enumerate((((x0, z0), (x1, z0), (24, 25.4, 25, 26)), ((x1, z0), (x1, z1), (26, 25.2, 23, 19)), ((x1, z1), (x0, z1), (19, 15, 9.5, 4.2, 2.4)), ((x0, z1), (x0, z0), (2.4, 6.5, 14, 20.5, 24)))):
        L = np.hypot(*np.subtract(b, a)); h = lambda f: np.interp(f, np.linspace(0, 1, len(tops)), tops); holes = [(L * f, .5, y, y + 1.7) for y in (6.6, 12.2, 18.0) for f in (.28, .72) if h(f) > y + 4.6]
        if k == 1: holes = [q for q in holes if q[2] > 7] + [(L * .5, 1.2, -.6, 2.6)]
        pierced(n, a, b, list(tops), T, [], 651 + k, low=-3.) if False else None
        seen = {}          # pierced는 한 줄에 구멍 하나만 세로로 뚫으므로 층마다 나누어 쌓는다
        for lv, (lo, hi) in enumerate(((-3., 5.6), (5.6, 11.2), (11.2, 17.0), (17.0, 40.))):
            tp = [min(v, hi) for v in tops]; xs = np.linspace(0, 1, 25); tt = np.minimum(np.interp(xs, np.linspace(0, 1, len(tops)), tops), hi)
            ok = tt > lo + .4
            if not ok.any(): continue
            i0, i1 = np.flatnonzero(ok)[[0, -1]]; A, B_ = V(*a), V(*b); pa, pb = A + (B_ - A) * xs[i0], A + (B_ - A) * xs[i1]
            if i1 - i0 < 2: continue
            hs = [(q[0] - xs[i0] * L, *q[1:]) for q in holes if lo - .1 <= q[2] < hi and xs[i0] * L + .9 < q[0] < xs[i1] * L - .9]; pierced(n, pa, pb, list(tt[i0:i1 + 1]), T, hs, 651 + k * 5 + lv, low=lo); core(n, pa, pb, list(tt[i0:i1 + 1]), hs, low=lo)
        for y in np.arange(-2.6, 26, .56):          # 모서리돌
            for p, top in ((a, tops[0]),):
                if y < top - .4: put(n, "rock", turn(block((1.5, .58, 1.5), int(g.integers(9999)), sub=2), g.normal(0, .02), (p[0], y, p[1])), tone=g.uniform(.6, .95))
    for y, far in ((5.6, 1.), (11.2, .74), (16.9, .5)):          # 남은 마루
        for i in range(int(17 * far)):
            z = z0 + 1.6 + i * .98; reach = x1 - 1.0 if i < 8 else x1 - 1.0; left = x0 + 1 + max(0, (i - 5)) * 1.5 * (1.4 - far) + g.uniform(0, 1.2)
            if left < reach - 1: put(n, "timber", beam((left, y, z), (reach, y, z), .34, .4, i), tone=.4)
            if left < reach - 1: put(n, "plank", beam((left + 1.0, y + .25, z), (reach, y + .25, z), .9, .08, i + 40), tone=g.uniform(.4, .65)); solid(n, ((left + reach) / 2 + .5, y + .1, z), (reach - left - 1, .4, 1.0))
    for i in range(30): f = i / 30; put(n, "slab", turn(block((1.5, .26, .62), i, sub=2), 0, (x1 - 1.9, .1 + f * 5.6, z1 - 1.8 - f * 14.5)), tone=.7); solid(n, (x1 - 1.9, -.4 + f * 5.6, z1 - 1.8 - f * 14.5), (1.6, 1.2, .6))
    heap(n, x0 + 1, z1 + 1, 110, 7.5, 1.35, 660, 3.6); heap(n, x0 - 3, z1 + 5, 40, 5, 1.0, 661, 1.4); heap(n, -18, -7, 30, 5.5, .8, 662, .5)
    for k in range(3): put(n, "timber", beam((x0 + 2 + 3 * k, .6, z1 + 3), (x0 + 6 + 2 * k, 4.4 + k, z1 - 5), .36, .4, k), tone=.35)
    u, v = np.meshgrid(np.linspace(-1.2, 1.2, 11), np.linspace(0, 1, 18), indexing="ij"); d = v * (7.5 - 2.2 * np.abs(np.sin(u * 5))); both(n, "azure", np.stack([x1 + 1.35 + .2 * np.sin(v * 9 + u * 2), 21.5 - d, -10 + u], -1), 1.1, .75)
    skin(n, "cobble", np.stack(np.broadcast_arrays(np.linspace(x0, x1, 9)[:, None], .06, np.linspace(z0, z1, 9)[None]), -1), 1.9, out=UP, tone=.5)


def keepchapel():
    """안마당 북동쪽의 지붕 없는 큰 방. 창틀만 남았다"""
    n = "keepchapel"; g = rng(670); q = [(8, -36), (28, -30), (24, -16), (4, -22)]
    for k, tops in enumerate(((7.2, 7.6, 6.0, 7.4, 7.8), (7.8, 5.0, 8.6, 6.8), (6.0, 2.6, 1.2, 3.4, 6.6), (6.6, 7.4, 7.2))): a, b = q[k], q[(k + 1) % 4]; L = np.hypot(*np.subtract(b, a)); holes = [(L * f, .8, 1.8, 4.0) for f in (.2, .5, .8) if np.interp(f, np.linspace(0, 1, len(tops)), tops) > 6.3] if k in (0,) else [(L / 2, 1.3, -.6, 2.4)] if k == 3 else []; pierced(n, a, b, list(tops), 1.1, holes, 671 + k, low=-2.5); core(n, a, b, list(tops), holes, low=-2.)
    for i in range(4): p = V(6.5 + 5.4 * i, -26.6 + 1.6 * i); [put(n, "rock", turn(block((.9, .55, .9), int(g.integers(999)), sub=2), .28, (p[0], .2 + .54 * j, p[1])), tone=g.uniform(.6, .9)) for j in range(int(3 + 6 * g.random()))]
    heap(n, 16, -25, 26, 6, .75, 675, .4); heap(n, 14, -15, 24, 5, .9, 676, .9)


def keepyard():
    """안마당: 깨진 돌바닥, 불탄 마구간의 뼈대, 우물, 꺾인 창과 방패"""
    n = "keepyard"; g = rng(680); u, v = np.meshgrid(np.linspace(0, 1, 40), np.linspace(0, TAU, 97), indexing="ij"); R = 41 + 2.5 * np.sin(v * 4) + 1.6 * np.sin(v * 9 + 1); X_, Z_ = np.cos(v) * R * u, np.sin(v) * R * u * .92; y = -.13 + 1.0 * fbm(X_ * .085, Z_ * .085, 81, 3) + .16 * smooth(9, 4, np.abs(Z_ - .25 * X_ + 2)) - .35 * smooth(.80, 1., u); skin(n, "cobble", np.stack([X_, y, Z_], -1), 1.9, out=UP, tone=.6)
    for i in range(60): q, r = g.uniform(0, TAU), 40 * np.sqrt(g.random()); s = g.uniform(.3, .8); put(n, "rock", turn(block((s * 1.4, s * .6, s), i, sub=2), g.uniform(0, 3), (np.cos(q) * r, .1, np.sin(q) * r * .9)), tone=g.uniform(.5, .9))
    ring(n, "wall", (22, 0, 4), [(1.5, -.2), (1.5, .9), (1.2, .95), (1.2, -1.)], 22, .8); skin(n, "dark", np.stack(np.broadcast_arrays(22 + np.linspace(0, 1, 3)[:, None] * np.cos(np.linspace(0, TAU, 17))[None] * 1.2, .1, 4 + np.linspace(0, 1, 3)[:, None] * np.sin(np.linspace(0, TAU, 17))[None] * 1.2), -1), 1, out=UP, tone=.2); solid(n, (22, .4, 4), (2.6, 1.2, 2.6))
    for i in range(6):          # 불탄 마구간
        x = -30 + i * 3.4; put(n, "char", beam((x, -.2, 24), (x, 3.4 - .5 * (i % 3), 24), .3, .3, i), tone=.6); put(n, "char", beam((x, -.2, 30), (x + .1, 3.0 if i % 2 else 1.2, 30), .3, .3, i + 9), tone=.6); solid(n, (x, 1.3, 24), (.35, 3, .35))
        if i % 2 == 0: put(n, "char", beam((x, 3.2, 24), (x + .6, .2 if i == 2 else 4.6, 27.4), .2, .24, i), tone=.6)
    put(n, "char", beam((-30, 3.3, 24), (-20, 3.0, 24), .26, .3, 3), tone=.6)
    for i, (x, z, c, r, b_, h) in enumerate(((30, -8, 26, 3.4, .9, 1.0), (-6, 14, 30, 3.6, 1.0, 1.1), (6, -8, 16, 2.6, .7, .5), (14, 30, 34, 4.4, 1.0, 1.3), (-20, 14, 24, 3.2, .8, .9), (33, 16, 18, 2.6, .8, .7), (-4, 34, 26, 3.5, .9, .9))): heap(n, x, z, c, r, b_, 684 + i, h)
    for i in range(26): q, r = g.uniform(0, TAU), 36 * np.sqrt(g.random()); p = (np.cos(q) * r, 0, np.sin(q) * r * .9); (spear(n, (p[0], -.2, p[2]), (p[0] + g.normal(0, .3), 1.9, p[2] + g.normal(0, .3)), i) if i % 3 == 0 else shield(n, (p[0], .22, p[2]), i, i, lean=1.2, surface=("azure", "sable", "driftwood")[i % 3]) if i % 3 == 1 else helmet(n, (p[0], .05, p[2]), i, .8, i))
    for i in range(12): x = -30 + g.uniform(0, 17); z = g.uniform(24, 30); put(n, "char", beam((x, .12, z), (x + g.uniform(-2, 2), .15, z + g.uniform(-2, 2)), .16, .18, i), tone=.6)


# ------------------------------------------------------------------ 다리
def soldierbridge():
    """병사들의 다리: 가운데 무지개가 무너진 돌다리를 통나무 버팀과 널로 이어 놓았다. x를 따라, 원점은 바닥의 높이"""
    n = "soldierbridge"; g = rng(690); P_ = W5.P_; raw, raws, rs = P_.put, P_.skin, P_.solid; HOLE = 7.4
    def bite(mesh, surface):
        v, t, *r = mesh; c = v[t].mean(1); lim = HOLE + .7 * np.sin(c[:, 1] * 2.3) + .5 * np.sin(c[:, 2] * 1.9 + c[:, 1]); keep = (np.abs(c[:, 0]) > lim) | (c[:, 1] < -5.2); return (v, t[keep], *r)
    def put_(piece, surface, mesh, tone=1.0, **k):
        at = np.asarray(mesh[0]).mean(0)
        if surface == "solid": raw(n, surface, mesh, tone=tone, **k); return
        if surface == "rock" and at[1] > .1 and at[1] > 1.4 * fbm(np.array([at[0] * .25]), np.array([np.sign(at[2]) * 9.]), 78, 2)[0] + .7: return
        if surface == "rock" and len(mesh[0]) < 60:
            if abs(at[0]) < HOLE + .4 * np.sin(at[1] * 5 + at[2]) and at[1] > -5.2: return
        else:
            mesh = bite(mesh, surface)
            if not len(mesh[1]): return
        raw(n, surface, mesh, tone=tone * .8, **k)
    def skin_(piece, *a, **k): P_.put, keep = put_, None; W5.W_put = None; raws(n, *a, **k)
    import things as T_
    old = T_.put; T_.put = put_; P_.put, P_.solid = put_, lambda piece, *a, **k: rs(n, *a, **k); P_.skin = lambda piece, *a, **k: raws(n, *a, **k)
    try: P_.span()
    finally: P_.put, P_.skin, P_.solid, T_.put = raw, raws, rs, old
    for z in (-2.2, 0., 2.2): put(n, "timber", log((-9.2, -.45, z), (9.2, -.45, z), .26, int(z * 3), sides=10)[0], tone=.5)
    for i in range(60):
        x = -8.7 + i * .295
        if i in (17, 38): continue
        put(n, "plank", beam((x, -.08 + g.normal(0, .015), -2.75 + g.uniform(-.2, .15)), (x + g.normal(0, .03), -.08 + g.normal(0, .015), 2.75 + g.uniform(-.15, .2)), .285, .09, i), tone=g.uniform(.5, .95))
    for x in (-5.2, 0, 5.2):          # 강바닥에 박은 버팀
        for z in (-2.3, 2.3): put(n, "timber", log((x, -8.6, z * 1.35), (x, -.6, z), .24, int(x + z), sides=10)[0], tone=.45)
        put(n, "timber", log((x, -.75, -2.9), (x, -.75, 2.9), .2, 3, sides=9)[0], tone=.5); put(n, "timber", beam((x, -4.6, -2.9), (x, -1.2, 2.5), .14, .2, 4), tone=.45); put(n, "timber", beam((x, -4.6, 2.9), (x, -1.2, -2.5), .14, .2, 5), tone=.45)
    for e in (-1, 1):          # 밧줄 난간. 방패를 기대 세웠다
        for x in np.arange(-8.4, 8.5, 2.8): put(n, "timber", log((x, -.5, e * 2.75), (x + g.normal(0, .06), 1.05, e * 2.8), .07, int(x * 3), sides=7)[0], tone=.6)
        rope(n, lambda x, e=e: (x, .95 - .16 * np.abs(np.sin(x / 2.8 * np.pi)), e * 2.8), -8.4, 8.4, .03, step=.14); solid(n, (0, .6, e * 2.85), (17.6, 1.2, .16))
    solid(n, (0, -.25, 0), (18.4, .42, 5.6))


# ------------------------------------------------------------------ 진지
def pavilion():
    """장군의 둥근 천막. 한쪽이 찢어져 내려앉았다"""
    n = "pavilion"; g = rng(700); R = 3.6; a = np.linspace(0, TAU, 61); f = np.linspace(0, 1, 16)
    sag = lambda q, k: .16 * np.sin(k * np.pi) + .05 * np.cos(q * 12) * k; droop = lambda q: .9 * np.exp(-(np.angle(np.exp(1j * (q - 2.4))) / .5) ** 2)
    A, F = np.meshgrid(a, f, indexing="ij"); y = 4.9 - 2.6 * F ** .85 - sag(A, F) - droop(A) * F; r = .08 + R * F; both(n, "canvas", np.stack([np.cos(A) * r, y, np.sin(A) * r], -1), 1.3, .85)
    for i in range(60):          # 옆 벽: 문(+z)과 찢어진 쪽은 비었다
        q = a[i]; d = abs(np.angle(np.exp(1j * (q - np.pi / 2)))); b = droop(q)
        if d < .24 or b > .6: continue
        qq, k = np.meshgrid([a[i], a[i + 1]], np.linspace(0, 1, 7), indexing="ij"); fold = .10 * np.sin(qq * 30) * k; hem = .02 + .22 * max(0, np.sin(i * 1.9)) * (g.random() < .4); top = 2.24 - droop(qq); both(n, "canvas", np.stack([np.cos(qq) * (R - .05 + fold), top + (hem - top) * k, np.sin(qq) * (R - .05 + fold)], -1), 1.3, .75)
    for i in range(24):          # 처마의 이빨 무늬
        q0, q1 = i / 24 * TAU, (i + 1) / 24 * TAU; u, k = np.meshgrid(np.linspace(q0, q1, 5), np.linspace(0, 1, 4), indexing="ij"); y0 = 2.30 - droop(u) ; both(n, "canvas", np.stack([np.cos(u) * (R + .06), y0 - k * (.5 - .4 * np.abs((u - q0) / (q1 - q0) - .5) * 2), np.sin(u) * (R + .06)], -1), 1.3, 1.0 if i % 2 else .5)
    put(n, "timber", log((0, -.2, 0), (0, 5.6, 0), .09, 3, sides=9)[0], tone=.6); ring(n, "gold", (0, 5.6, 0), [(0, -.12), (.13, -.03), (.13, .05), (0, .16)], 12, .7)
    for i in range(12):
        q = i / 12 * TAU + .1
        if droop(q) > .5: continue
        p = V(np.cos(q), np.sin(q)); put(n, "rope", log((p[0] * R, 2.28, p[1] * R), (p[0] * (R + 1.9), .05, p[1] * (R + 1.9)), .012, i, sides=5)[0], tone=.7); put(n, "timber", log((p[0] * (R + 1.8), -.1, p[1] * (R + 1.8)), (p[0] * (R + 2.0), .3, p[1] * (R + 2.0)), .03, i, sides=6)[0], tone=.6)
    put(n, "plank", beam((-.9, .74, -1.2), (.9, .74, -1.2), .9, .06, 4), tone=.7); [put(n, "timber", beam((x, -.1, -1.2), (x, .72, -1.2), .08, .7, 3, up=(0, 0, 1.)), tone=.5) for x in (-.7, .7)]; put(n, "canvas", turn(cut((.8, .012, .55), 3, sub=2), .2, (.1, .78, -1.2)), tone=1.2); solid(n, (0, .4, -1.2), (1.9, .9, .9))
    for q in np.arange(.9, 5.4, .5): solid(n, (np.cos(q + np.pi / 2) * R, 1, np.sin(q + np.pi / 2) * R), (1.9, 2, .2), -(q + np.pi / 2) + np.pi / 2)


def warbanner():
    n = "warbanner"; put(n, "driftwood", log((0, -.6, 0), (.16, 5.2, .05), .055, 5, sides=9)[0], tone=.75); put(n, "driftwood", log((-.1, 4.95, .05), (1.75, 4.9, .1), .035, 6, sides=7)[0], tone=.7); u, v = np.meshgrid(np.linspace(0, 1, 15), np.linspace(0, 1, 22), indexing="ij"); long = 3.1 - 1.1 * np.abs(np.sin(u * 11 + .6)) * (.4 + .6 * u); w = .16 * np.sin(v * 7 + u * 4) * v
    both(n, "canvas", np.stack([.15 + u * 1.5, 4.9 - v * long, .08 + w], -1), .9, .8); put(n, "rust", log((.16, 5.2, .05), (.17, 5.75, .05), .03, 2, sides=5)[0], tone=.8)


def stakes():
    """말의 돌격을 막는 말뚝 울"""
    n = "stakes"; g = rng(710); put(n, "timber", log((-3.0, .72, 0), (3.0, .66, 0), .15, 3, sides=10)[0], tone=.55)
    for i in range(11): x = -2.8 + i * .56; e = 1 if i % 2 else -1; put(n, "timber", log((x, -.15, -e * .95), (x + g.normal(0, .05), 1.65 + g.normal(0, .1), e * 1.05), .062, i, sides=7)[0], tone=.6); put(n, "timber", log((x, 1.62, e * 1.03), (x, 1.92, e * 1.26), .028, i, sides=6)[0], tone=.8)
    for x in (-2, 0, 2): ring(n, "rope", (x, .7, 0), [(.16, -.08), (.19, 0), (.16, .08)], 12, .6, 0)
    solid(n, (0, .6, 0), (6.0, 1.4, 1.2))


def mantlet():
    n = "mantlet"; g = rng(711)
    for i in range(8): x = -.98 + i * .28; put(n, "plank", beam((x, .05, .35), (x + g.normal(0, .02), 2.0 - .5 * (g.random() < .25), -.12), .27, .06, i, up=V(0, .2, 1)), tone=g.uniform(.45, .8))
    for y, z in ((.5, .30), (1.5, .06)): put(n, "timber", beam((-1.1, y, z - .09), (1.1, y, z - .09), .12, .1, 4), tone=.5)
    for x in (-.8, .8): put(n, "timber", log((x, 1.5, -.05), (x, -.05, -1.25), .05, 3, sides=7)[0], tone=.55)
    for i in range(6): x, y = g.uniform(-.9, .9), g.uniform(.7, 1.7); z = .35 - .235 * y; put(n, "driftwood", log((x, y, z), (x + g.normal(0, .08), y + .2, z + .62), .009, i, sides=5)[0], tone=.9); put(n, "sack", beam((x, y + .17, z + .5), (x, y + .22, z + .68), .05, .012, i), tone=1.0)
    solid(n, (0, 1, .1), (2.2, 2, .3))


def ballista():
    """수레에 얹은 큰 쇠뇌. 시위는 끊어졌다"""
    n = "ballista"; put(n, "timber", beam((0, 1.15, -1.9), (0, 1.55, 1.9), .26, .28, 3), tone=.55); put(n, "timber", beam((0, 1.33, -1.4), (0, 1.7, 1.7), .10, .06, 4), tone=.7)
    for e in (-1, 1):
        put(n, "timber", beam((e * .55, 1.0, 1.4), (e * .55, 2.1, 1.4), .16, .2, 5), tone=.55); pts = [(e * .55, 1.58, 1.42), (e * 1.2, 1.62, 1.28), (e * 1.75, 1.66, .9), (e * 2.05, 1.68, .45)]; [put(n, "timber", beam(p, q, .12 - .02 * i, .14 - .02 * i, i), tone=.6) for i, (p, q) in enumerate(zip(pts, pts[1:]))]; put(n, "rope", log(pts[-1], (e * 1.7, .3, -.1), .012, 3, sides=5)[0], tone=.8)
        for k in range(5): ring(n, "rope", (e * .55, 1.38 + .1 * k, 1.42), [(.13, -.045), (.16, 0), (.13, .045)], 10, .7)
        put(n, "timber", beam((e * .5, -.1, -.9), (0, 1.25, -.7), .14, .16, 6), tone=.5); put(n, "timber", beam((e * .75, -.1, 1.0), (0, 1.35, .7), .14, .16, 7), tone=.5)
    put(n, "timber", beam((-.62, 2.08, 1.4), (.62, 2.08, 1.4), .16, .14, 8), tone=.55); put(n, "timber", beam((-.62, 1.05, 1.4), (.62, 1.05, 1.4), .16, .14, 9), tone=.55); ring(n, "timber", (0, 1.22, -1.75), [(0, -.5), (.09, -.5), (.09, .5), (0, .5)], 10, .6, 0); put(n, "iron", log((-.7, 1.22, -1.75), (.7, 1.22, -1.75), .025, 3, sides=6)[0], tone=.8)
    wheel(n, V(.95, .5, -.2), .55, .06, np.pi / 2); wheel(n, V(-.95, .14, .9), .55, 1.4, .3); solid(n, (0, 1, 0), (1.6, 2, 3.6))


def trebuchet():
    """큰 투석기: 틀은 서 있지만 던지는 팔이 부러져 땅에 박혔다"""
    n = "trebuchet"; g = rng(720)
    for e in (-1, 1):
        z = e * 1.5; put(n, "timber", beam((-4.2, .2, z), (4.2, .2, z), .36, .4, 3), tone=.5)
        for x in (-2.9, 2.9): put(n, "timber", beam((x, .3, z * 1.0), (0 + .12 * np.sign(x), 6.6, z * .82), .32, .34, int(x + e), up=(0, 0, 1.)), tone=.55)
        put(n, "timber", beam((-1.75, 2.8, z * .95), (1.75, 2.8, z * .95), .22, .26, 5), tone=.5); put(n, "timber", beam((0, .3, z), (0, 6.4, z * .82), .3, .3, 6), tone=.55); put(n, "timber", beam((.2, .3, z * 2.3), (0, 4.4, z * .9), .2, .24, 7), tone=.5)
        solid(n, (0, 1.4, z), (6.2, 2.8, .5)); solid(n, (0, 4.6, z * .85), (1.6, 4, .4))
    for x in (-3.6, -1.2, 1.2, 3.6): put(n, "timber", beam((x, .24, -2.0), (x, .24, 2.0), .3, .3, int(x)), tone=.5)
    put(n, "iron", log((0, 6.5, -1.7), (0, 6.5, 1.7), .11, 3, sides=9)[0], tone=.8)
    put(n, "timber", beam((2.0, 8.4, 0), (-1.7, 4.9, .1), .42, .5, 8), tone=.6)          # 남은 팔
    for i in range(5): put(n, "timber", beam((-1.6, 4.95 + .1 * i, .1 + .1 * (i - 2)), (-2.3 - .3 * g.random(), 4.4 + .12 * i, .1 + .14 * (i - 2)), .08, .1, i), tone=.9)
    put(n, "timber", beam((-3.2, 3.2, .4), (-8.6, .05, 1.6), .36, .42, 9), tone=.55); solid(n, (-6, 1.4, 1), (5.6, .8, .8))
    for x, z in ((1.55, -.62), (1.55, .62), (2.75, -.62), (2.75, .62)): put(n, "iron", log((x + .3, 8.1, z * .4), (x, 5.6, z), .03, 3, sides=5)[0], tone=.7)
    for i in range(6): put(n, "plank", beam((1.3, 4.3 + i * .24, -.75), (1.3, 4.3 + i * .24, .75), .06, .23, i, up=UP), tone=.6); put(n, "plank", beam((3.0, 4.3 + i * .24, -.75), (3.0, 4.3 + i * .24, .75), .06, .23, i, up=UP), tone=.55)
    for e in (-1, 1): [put(n, "plank", beam((1.3, 4.3 + i * .24, e * .75), (3.0, 4.3 + i * .24, e * .75), .06, .23, i, up=UP), tone=.6) for i in range(6)]
    for i in range(12): put(n, "rock", turn(stone((.55, .45, .5), i, sub=2), i, (2.15 + .5 * np.cos(i), 4.6 + .09 * i, .4 * np.sin(i * 2))), tone=g.uniform(.6, .9))
    put(n, "rope", log((-8.2, .5, 1.4), (-9.6, .05, 3.2), .025, 4, sides=5)[0], tone=.7); rope(n, lambda x: (x, .06, 3.2 + .5 * np.sin(x * 1.3)), -11, -9.6, .03, step=.12)


def shotpile():
    n = "shotpile"; g = rng(730)
    for k, m in enumerate((4, 3, 2)):
        for i in range(m):
            for j in range(m): put(n, "rock", turn(stone((.86, .82, .86), int(g.integers(999)), sub=3), g.uniform(0, 3), ((i - m / 2 + .5) * .84, .36 + k * .64, (j - m / 2 + .5) * .84)), tone=g.uniform(.6, .95))
    solid(n, (0, .7, 0), (3.2, 1.6, 3.2))


def siegetower():
    """불탄 공성탑. 앞으로 기울어 서 있다"""
    n = "siegetower"; g = rng(740); lean = lambda x, y, z: (x + .035 * y, y - .3, z + .10 * y); X = 2.3
    for i, (x, z) in enumerate(((-X, -X), (X, -X), (X, X), (-X, X))): top = (12.4, 10.2, 8.8, 11.6)[i]; put(n, "char", beam(lean(x, 0, z), lean(x * .86, top, z * .86), .34, .34, i), tone=.7); solid(n, lean(x * .95, 4, z * .95), (.5, 9, .5))
    for k, y in enumerate((.9, 3.6, 6.3, 9.0)):
        s = 1 - .14 * y / 12; q = [(-X * s, -X * s), (X * s, -X * s), (X * s, X * s), (-X * s, X * s)]
        for i in range(4):
            if (k, i) in ((3, 1), (3, 2), (2, 2)): continue
            a, b = q[i], q[(i + 1) % 4]; put(n, "char", beam(lean(a[0], y, a[1]), lean(b[0], y, b[1]), .26, .28, i + k), tone=.65)
            if g.random() < .8: put(n, "char", beam(lean(a[0], y + .1, a[1]), lean(b[0] * .98, y + 2.6, b[1] * .98), .15, .18, i), tone=.6)
        for i in range(9):
            if g.random() < (.8, .7, .45, .3)[k]: z = (-X + .3 + i * .5) * s; put(n, "char", beam(lean(-X * s, y + .2, z), lean(X * s * g.uniform(.2, 1), y + .2, z), .44, .07, i), tone=g.uniform(.5, 1))
        if k < 3: solid(n, lean(0, y + .1, 0), (4.0, .3, 4.0))
    for i in range(26):          # 남은 널벽과 젖은 가죽
        e, u, y = g.integers(4), g.uniform(-.9, .9), g.uniform(.8, 8.5) ; h = g.uniform(1.2, 2.8); s = 1 - .14 * y / 12; p = {0: (u, -1.04), 1: (1.04, u), 2: (-1.04, u), 3: (u * .5 - .5, 1.04)}[int(e)]; put(n, "char", beam(lean(p[0] * X * s, y, p[1] * X * s), lean(p[0] * X * s, y + h, p[1] * X * s), .42, .06, i, up=V(p[1], 0, p[0]) if False else (0, 0, 1.) if e in (0, 3) else (1., 0, 0)), tone=g.uniform(.5, 1.1))
    for i in range(11): put(n, "char", beam(lean(-.45, 1 + i * .75, .3 + .08 * i), lean(.45, 1 + i * .75, .3 + .08 * i), .06, .06, i), tone=.8)
    for x, z in ((-2.7, -1.6), (2.7, -1.6), (-2.7, 1.7)): wheel(n, V(x, .75, z), .95, .02, np.pi / 2)
    for i in range(14): q = g.uniform(0, TAU); r = g.uniform(2.6, 5.5); put(n, "char", beam((np.cos(q) * r, .1, np.sin(q) * r), (np.cos(q) * r + g.uniform(-1.4, 1.4), .14, np.sin(q) * r + g.uniform(-1.4, 1.4)), .2, .14, i), tone=.7)


def weaponrack():
    n = "weaponrack"; g = rng(750)
    for x in (-1.3, 1.3): put(n, "timber", log((x, -.3, 0), (x, 1.5, 0), .06, 3, sides=8)[0], tone=.6); put(n, "timber", log((x, 1.0, 0), (x, 0, .8), .04, 4, sides=7)[0], tone=.6)
    for y in (.45, 1.35): put(n, "timber", log((-1.5, y, 0), (1.5, y, 0), .045, 5, sides=8)[0], tone=.6)
    for i in range(7): x = -1.1 + i * .36; spear(n, (x, 0, .28), (x + g.normal(0, .05), 2.5, -.2), i)
    shield(n, (-.8, .5, .35), .3, 5); shield(n, (.7, .45, .4), -.2, 6); solid(n, (0, .8, 0), (2.9, 1.7, .6))


def spear(n, a, b, seed, head=.34, surface="driftwood"):
    a, b = V(*a), V(*b); d = (b - a) / np.linalg.norm(b - a); put(n, surface, log(tuple(a), tuple(b), .018, seed, sides=7)[0], tone=.75); s = np.cross(d, UP); s /= np.linalg.norm(s) + 1e-9; u = np.cross(s, d); t = np.array([0, .12, .3, .62, 1.]); w = np.array([.016, .02, .05, .036, .001]); P = np.stack([b + d * head * tt + s * x + u * y for tt, ww in zip(t, w) for x, y in ((-ww, 0), (0, ww * .28 + .006), (ww, 0), (0, -ww * .28 - .006), (-ww, 0))]).reshape(5, 5, 3)
    skin(n, "rust", P, .3, out=np.stack([-s, u, s, -u, -s])[None], tone=.85)


def shield(n, at, yaw, seed, r=.42, lean=.25, surface="driftwood", plain=False):
    """기대 세운 둥근 방패. plain은 벽이나 더미에 수백 개씩 쓰는 가벼운 것"""
    g = rng(seed)
    if plain:
        q, a = np.meshgrid([0, r * .3, r * .9, r], np.linspace(0, TAU, 13), indexing="ij"); P = np.stack([q * np.cos(a), q * np.sin(a), .10 - .45 * q ** 2 + .05 * (q < r * .1)], -1); c, s = np.cos(lean), np.sin(lean); A = np.array([[np.cos(yaw), 0, np.sin(yaw)], [0, 1, 0], [-np.sin(yaw), 0, np.cos(yaw)]]) @ np.array([[1, 0, 0], [0, c, s], [0, -s, c]]); P = P @ A.T + V(*at); o = A @ V(0, 0, 1); skin(n, surface, P[1:3], .8, out=o, tone=g.uniform(.6, 1)); skin(n, "rust", P[:2], .5, out=o, tone=.9); skin(n, "rust", P[2:] + o * .012, .5, out=o, tone=.7); return
    q, a = np.meshgrid(np.linspace(0, r, 7), np.linspace(0, TAU, 21), indexing="ij"); P = np.stack([q * np.cos(a), q * np.sin(a), .09 - .45 * q ** 2], -1); c, s = np.cos(lean), np.sin(lean); R = np.array([[1, 0, 0], [0, c, s], [0, -s, c]]); Y = np.array([[np.cos(yaw), 0, np.sin(yaw)], [0, 1, 0], [-np.sin(yaw), 0, np.cos(yaw)]]); A = Y @ R; P = P @ A.T + V(*at); out = A @ V(0, 0, 1)
    skin(n, surface, P, .8, out=out, tone=g.uniform(.6, .9)); skin(n, "timber", P - out * .02, .8, out=-out, tone=.4)
    for i in range(12): p, w = i / 12 * TAU, (i + 1.1) / 12 * TAU; k = lambda t: tuple(A @ V(np.cos(t) * r, np.sin(t) * r, .012) + V(*at)); put(n, "rust", beam(k(p), k(w), .026, .03, i), tone=.75)
    v = stone((.17, .17, .13), seed, sub=2); put(n, "rust", (v[0] @ A.T + V(*at) + out * .09, v[1], v[2], v[3] @ A.T, v[4]), tone=.85)


def helmet(n, at, seed, tip=0., yaw=0., surface="rust", small=False):
    f, a = np.meshgrid(np.linspace(0, 1, 4 if small else 7), np.linspace(0, TAU, 9 if small else 17), indexing="ij"); r = .135 * np.sin(np.clip(f * 1.9, 0, np.pi / 2)) ; y = .235 * np.cos(f * np.pi / 2 * 1.02); P = np.stack([r * np.cos(a) * .9, y, r * np.sin(a) * 1.12], -1); c, s = np.cos(tip), np.sin(tip); R = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]]); P = turn((P.reshape(-1, 3) @ R.T, None, None, P.reshape(-1, 3), None), yaw, at)[0].reshape(P.shape); o = P - P.mean((0, 1)); skin(n, surface, P, .4, out=o, tone=.85); skin(n, "dark", P * 1 - o * .06, .4, out=-o, tone=.3)


def coldfire():
    n = "coldfire"; g = rng(760)
    for i in range(11): q = i / 11 * TAU; put(n, "rock", turn(stone((.36, .28, .32), i, sub=2), i, (np.cos(q) * .85, .08, np.sin(q) * .85)), tone=.5)
    a = np.linspace(0, TAU, 21); f = np.linspace(0, 1, 5)[:, None]; skin(n, "ash", np.stack(np.broadcast_arrays(np.cos(a)[None] * f * .8, .07 - .05 * f, np.sin(a)[None] * f * .8), -1), 1, out=UP, tone=.5)
    for i in range(5): q = i / 5 * TAU; put(n, "char", log((np.cos(q) * .6, .1, np.sin(q) * .6), (np.cos(q + 2.8) * .25, .2, np.sin(q + 2.8) * .25), .055, i, sides=7)[0], tone=.7)
    for e in (-1, 1): put(n, "timber", log((e * .95, -.2, 0), (e * .9, 1.3, 0), .04, 3, sides=7)[0], tone=.6)
    put(n, "timber", log((-1.1, 1.28, 0), (1.1, 1.26, 0), .03, 4, sides=7)[0], tone=.6); ring(n, "rust", (.1, .72, 0), [(0, -.18), (.17, -.14), (.22, .02), (.19, .14), (.21, .17)], 16, .8); put(n, "iron", log((.1, 1.26, 0), (.1, .9, 0), .01, 3, sides=5)[0], tone=.8)
    for i in range(3): q = i * 2.1 + .7; p = V(np.cos(q) * 2.1, np.sin(q) * 2.1); d = V(-np.sin(q), np.cos(q)); put(n, "bark", log((*(p - d * .8), .2)[0:1] + (.2,) + ((p - d * .8)[1],), ((p + d * .8)[0], .2, (p + d * .8)[1]), .2, i, sides=10)[0], tone=.6)


def warmine():
    """성벽 밑을 파고든 땅굴의 입구"""
    n = "warmine"; g = rng(770)
    for k in range(5):
        z = .4 - k * 1.5; w = 1.35 - .03 * k
        for e in (-1, 1): put(n, "timber", log((e * w, -.4, z), (e * (w - .1), 2.55, z), .16, k + e, sides=9)[0], tone=.5)
        put(n, "timber", log((-1.7, 2.6, z), (1.7, 2.62, z), .18, k, sides=9)[0], tone=.55)
    for e in (-1, 1):
        for i in range(5): put(n, "timber", beam((e * 1.52, .3 + i * .5, .5), (e * 1.44, .3 + i * .5, -5.8), .08, .42, i, up=UP), tone=g.uniform(.3, .5))
        solid(n, (e * 1.55, 1.2, -2.6), (.3, 3.4, 6.4))
    for i in range(12): put(n, "timber", beam((-1.7, 2.84, .5 - i * .52), (1.7, 2.84, .5 - i * .52), .5, .08, i), tone=.4)
    skin(n, "dark", np.array([[(-1.6, -.3, -5.9), (-1.6, 2.9, -5.9)], [(1.6, -.3, -5.9), (1.6, 2.9, -5.9)]], float), 1, out=V(0, 0, 1), tone=.12); solid(n, (0, 1.3, -6.0), (3.4, 3.4, .3))
    skin(n, "ground", np.array([[(-1.5, .02, .9), (-1.5, .02, -5.9)], [(1.5, .02, .9), (1.5, .02, -5.9)]], float), 1.4, out=UP, tone=.35)
    for i, (x, y, z, s) in enumerate(((-3.4, 1.2, -2.2, 3.8), (3.5, 1.3, -2.4, 4.0), (0, 4.6, -3.2, 4.8), (-2.6, 3.7, -2.6, 3.4), (2.7, 3.9, -2.9, 3.6), (-5.6, .6, -2.4, 3.), (5.8, .7, -2.8, 3.2), (0, 3.6, -7, 7.), (-4, 2.2, -5.5, 5.), (4.2, 2.4, -5.6, 5.))): put(n, "cliff", turn(craggy(crag((s * 1.25, s * 1.0, s * .8), 775 + i, 0., (0, 0, 0)), 775 + i, .16), i * 1.3, (x, y - .5, z - .9)), tone=g.uniform(.6, .9)); solid(n, (x, y - .3, z - .2), (s * .85, s * .8, s * .55), 0) if abs(x) > 2.4 or y > 4 else None
    for i in range(8): put(n, "timber", log((-2.6 + .1 * i, .15 + .13 * (i % 3), 2.2), (-3.4 + .1 * i, .15 + .13 * (i % 3), 4.4), .1, i, sides=8)[0], tone=.55)
    heap(n, 3.4, 3.0, 26, 1.7, .5, 790, .8)


# ------------------------------------------------------------------ 쇠쟁기 마을
def armour_wall(n, s, y0, y1, g, holes=(), every=.62):
    """방패와 가슴받이를 기와처럼 겹쳐 붙인 벽"""
    yaw = np.arctan2(s.out[0], s.out[1])
    for r, y in enumerate(np.arange(y0 + .3, y1 - .1, every * .72)):
        for q in np.arange(.35 + .5 * every * (r % 2), s.L - .2, every):
            if any(abs(q - h[0]) < h[1] + .36 and h[2] - .3 < y < h[3] + .3 for h in holes) or g.random() < .10: continue
            shield(n, s.at(q + g.normal(0, .03), y + g.normal(0, .02), .07), yaw, int(g.integers(9999)), r=g.uniform(.31, .40), lean=.12, plain=True, surface=g.choice(["driftwood", "rust", "painted", "azure", "sable", "leather"], p=[.34, .24, .10, .14, .10, .08]))


def scrappy(n, X, Z, seed, upper, **k):
    g = rng(seed); f, h = .4, 2.5; house(n, X, Z, seed, floor=f, high=h, upper=upper, roof="shingle", gable="timber", pitch=1.0, **k); top = f + h
    for i, s in enumerate(sides(X, Z)):
        spots = (k.get("fronts", ()), k.get("backs", ()), k["ends"][0], k["ends"][1])[i]; holes = [(s.L / 2 + q, .75, f + .7, f + 2.0) for q in spots] + ([(s.L / 2 + k.get("entry", 0), .85, f, f + 2.3)] if i == 0 else []); armour_wall(n, s, f + (0 if i else .0), top - .2, g, holes)
    x, z = k.get("entry", 0), Z          # 문 위의 처마는 큰 방패
    for e in (-1, 1): put(n, "timber", beam((x + e * .85, 2.3, z + .1), (x + e * .85, 2.55, z + 1.15), .09, .1, 3), tone=.6); spear(n, (x + e * 1.05, -.1, z + 1.2), (x + e * .95, 2.75, z + 1.0), 5 + e)
    for i in range(5): put(n, "rust", turn(block((.46, .02, 1.1), i, sub=2), 0, (x - .85 + i * .42, 2.62 + .02 * (i % 2), z + .62)), tone=g.uniform(.6, .95))
    helmet(n, (x, 2.72, z + .3), 3, .1, 0.); [spear(n, (X + .35 + .12 * i, 0, -1.2 + .4 * i), (X + .12, 2.6 + .1 * i, -1.2 + .42 * i), i) for i in range(4)]


def scraphouse(): scrappy("scraphouse", 4.2, 3.2, 801, 0.0, fronts=(-2.6, 2.4), backs=(-1.6, 1.8), ends=((.2,), (-.3,)), entry=-.3, stack=(2.4, -.5))
def scraphigh(): scrappy("scraphigh", 4.0, 3.4, 802, 2.2, jut=.35, fronts=(2.2,), backs=(-1.8, 1.4), ends=((-.4,), (.5,)), entry=-1.4, stack=(2.2, -.5))


def ironforge():
    """옛 쇠를 녹여 쟁기를 만드는 대장간. 앞이 트였다"""
    n = "ironforge"; g = rng(803); X, Z = 5.6, 3.6
    for x in (-X, -1.9, 1.9, X):
        for z in (-Z, Z): put(n, "timber", beam((x, -.3, z), (x, 3.3, z), .28, .28, int(x + z)), tone=.55); solid(n, (x, 1.5, z), (.35, 3.6, .35))
        put(n, "timber", beam((x, 3.3, -Z - .3), (x, 3.3, Z + .3), .22, .26, 5), tone=.5)
    for z in (-Z, Z): put(n, "timber", beam((-X - .4, 3.2, z), (X + .4, 3.2, z), .26, .28, 4), tone=.55)
    boards(n, X, Z, 3.35, 6.6, g, surface="shingle", over=.8, gable=.6); gables(n, X, Z, 3.3, 6.5, g, "timber"); s = sides(X, Z)[1]; planked(n, s, -.2, 3.2, g, surface="timber", wide=.5); armour_wall(n, s, .1, 3.1, g); s = sides(X, Z)[3]; planked(n, s, -.2, 3.2, g, surface="timber", wide=.5); armour_wall(n, s, .1, 3.1, g); solid(n, (0, 1.5, -Z), (2 * X, 3.4, .3)); solid(n, (-X, 1.5, 0), (.3, 3.4, 2 * Z))
    x, z = -2.9, -1.9; W5.P_.chimney(n, x, z - .5, -.3, 8.2, g, 1.5, 1.2)          # 큰 화덕
    for e in (-1, 1): put(n, "wall", turn(block((.4, 1.1, 1.5), 3 + e, sub=2), 0, (x + e * .95, .45, z + .5)), tone=.8)
    put(n, "slab", turn(block((2.3, .22, 1.7), 5, sub=2), 0, (x, .95, z + .5)), tone=.6); [put(n, "ember" if i % 2 else "dark", turn(stone((.2, .16, .18), i, sub=2), i, (x + g.uniform(-.55, .55), 1.1, z + .5 + g.uniform(-.4, .5))), tone=1) for i in range(26)]; solid(n, (x, .7, z + .3), (2.4, 1.6, 1.8))
    put(n, "bark", log((-.3, -.2, -.4), (-.3, .55, -.4), .34, 3, sides=14)[0], tone=.6); put(n, "iron", turn(block((.72, .16, .26), 4, sub=2), .1, (-.3, .78, -.4)), tone=1.2); put(n, "iron", turn(block((.34, .16, .2), 6, sub=2), .1, (-.3, .62, -.4)), tone=1.1); solid(n, (-.3, .4, -.4), (.7, 1, .5))
    put(n, "leather", turn(stone((1.0, .62, .8), 7, sub=3), .2, (-4.6, 1.1, -1.5)), tone=.8)          # 풀무
    for i in range(5):          # 다 만든 쟁기
        x_ = 1.4 + i * .85; put(n, "timber", beam((x_, .15, 1.9), (x_ + .1, 1.0, .1), .08, .1, i), tone=.65); u, v = np.meshgrid(np.linspace(0, 1, 6), np.linspace(-1, 1, 5), indexing="ij"); skin(n, "iron", np.stack([x_ + v * .16 * (1 - u) + .05, .06 + .42 * (1 - u) * (1 - .3 * np.abs(v)), 2.0 + u * .5], -1), .5, out=UP, tone=1.3)
    put(n, "plank", beam((2.2, .85, -2.8), (5.2, .85, -2.8), .8, .07, 3), tone=.75); [put(n, "timber", beam((x_, -.1, -2.8), (x_, .8, -2.8), .1, .6, 3, up=(0, 0, 1.)), tone=.5) for x_ in (2.4, 5.0)]; [helmet(n, (2.5 + .42 * i, .89, -2.8 + .1 * (i % 2)), i, .1 * i, i) for i in range(6)]; solid(n, (3.7, .4, -2.8), (3.1, 1, .8))
    junk(n, 4.4, 5.4, 60, 1.5, .9, 805)


def junk(n, x, z, count, spread, high, seed):
    g = rng(seed)
    for i in range(count):
        q, r = g.uniform(0, TAU), np.sqrt(g.random()); p = V(x + np.cos(q) * r * spread, max(0, 1 - r) * high * g.uniform(.6, 1) + .08, z + np.sin(q) * r * spread); k = g.random()
        if k < .28: d = V(g.normal(), g.normal() * .35, g.normal()); d /= np.linalg.norm(d); put(n, "rust", beam(tuple(p), tuple(p + d * g.uniform(.6, .95) + V(0, .05, 0)), .05, .012, i), tone=g.uniform(.6, 1))
        elif k < .48: helmet(n, tuple(p), i, g.uniform(-1.6, 1.6), g.uniform(0, 6), small=True)
        elif k < .72: shield(n, tuple(p + V(0, .12, 0)), g.uniform(0, 6), i, r=g.uniform(.3, .42), lean=g.uniform(.3, 1.2), plain=True, surface=g.choice(["driftwood", "rust", "azure", "sable"]))
        elif k < .88: spear(n, tuple(p), tuple(p + V(g.normal() * .7, g.uniform(.1, .7), g.normal() * .7) + V(0, .1, 0)), i)
        else: ring(n, "rust", tuple(p + V(0, .1, 0)), [(.17, -.2), (.21, 0), (.16, .2), (.12, .26)], 14, .8, int(g.integers(3)))


def scrapheap(): junk("scrapheap", 0, 0, 230, 2.5, 1.7, 806); solid("scrapheap", (0, .5, 0), (3.0, 1.4, 3.0)); wheel("scrapheap", V(1.7, .5, 1.6), .6, .5, .7)


def spearfence():
    n = "spearfence"; g = rng(807)
    for i in range(15): x = -2.9 + i * .415; spear(n, (x, -.35, g.normal(0, .02)), (x + g.normal(0, .05), 1.35 + g.normal(0, .09), g.normal(0, .04)), i)
    for y in (.4, 1.0): put(n, "driftwood", log((-3.05, y, .05), (3.05, y + .03, .05), .03, 3, sides=7)[0], tone=.7)
    shield(n, (-1.2, .75, .1), 0, 4); shield(n, (1.7, .7, .1), 0, 5, surface="azure"); solid(n, (0, .7, 0), (6.1, 1.5, .16))


def sword(n, a, b, seed, wide=.028, surface="rust"):
    """a는 칼끝, b는 자루 끝"""
    a, b = V(*a), V(*b); L = np.linalg.norm(b - a); d = (b - a) / L; s = np.cross(d, V(np.cos(seed * 2.4), .1, np.sin(seed * 2.4))); s /= np.linalg.norm(s); u = np.cross(s, d); t = np.array([0, .10, .78]) * L; w = np.array([.001, wide * .8, wide]); P = np.stack([a + d * tt + s * x + u * y for tt, ww in zip(t, w) for x, y in ((-ww, 0), (0, ww * .22), (ww, 0), (0, -ww * .22), (-ww, 0))]).reshape(3, 5, 3)
    skin(n, surface, P, .3, out=np.stack([-s, u, s, -u, -s])[None], tone=.85); c = a + d * L * .78; put(n, "rust", beam(tuple(c - s * .12), tuple(c + s * .12), .03, .026, seed), tone=.75); put(n, "sack", log(tuple(c), tuple(b), .015, seed, sides=5)[0], tone=.35)


def swordcairn():
    """마을 가운데의 칼 무덤: 들에서 캐낸 칼 가운데 녹이지 못한 것들을 둥글게 기대 세웠다. 꼭대기에 투구 하나"""
    n = "swordcairn"; g = rng(808)
    for i in range(46):
        q, r = i / 46 * TAU * 2, (1.55 if i < 23 else 1.25); s = g.uniform(.45, .8); put(n, "mossy" if i % 3 else "rock", turn(stone((s * 1.3, s * .8, s), i, sub=3), q, (np.cos(q) * r, .12 + .25 * (i >= 23), np.sin(q) * r)), tone=g.uniform(.6, 1))
    put(n, "timber", log((0, -.4, 0), (.03, 3.3, .02), .10, 3, sides=9)[0], tone=.5)
    for i in range(110):
        k = i / 110; q = i * 2.399; r = 1.05 - .75 * k + g.normal(0, .05); y = .30 + 1.75 * k; L = g.uniform(.95, 1.25); sword(n, (np.cos(q) * r, y, np.sin(q) * r), (np.cos(q + .22) * max(r - .42, .05), y + L, np.sin(q + .22) * max(r - .42, .05)), i, g.uniform(.024, .036))
    helmet(n, (.03, 3.32, .02), 3, .12, .4); u, v = np.meshgrid(np.linspace(0, 1, 11), np.linspace(-.5, .5, 5), indexing="ij"); both(n, "azure", np.stack([.10 + u * 1.0, 3.05 + v * .30 * (1 - .5 * u) - .3 * u ** 1.4, .05 + .12 * np.sin(u * 7)], -1), .7, .9)
    for i in range(7): q = i * 1.1 + .4; shield(n, (np.cos(q) * 1.5, .62, np.sin(q) * 1.5), np.pi / 2 - q, i, r=.40, lean=.45, surface=("azure", "driftwood", "sable", "rust")[i % 4])
    solid(n, (0, .8, 0), (3.0, 2.0, 3.0)); solid(n, (0, 2, 0), (1.2, 3.4, 1.2))


# ------------------------------------------------------------------ 들
def oathstone():
    """황제가 멈춰 선 자리. 양쪽의 이름을 새긴 낮은 돌과, 가장 먼저 꽂힌 두 창"""
    n = "oathstone"; g = rng(820); v = craggy(stone((1.7, 3.6, 1.0), 82, sub=5), 82, .10); put(n, "mossy", turn(v, .1, (0, 1.2, 0)), tone=1.1); solid(n, (0, 1.3, 0), (1.4, 3.2, .8), .1)
    for i in range(9): y = .7 + .22 * i; put(n, "rune", beam((-.38 + .06 * np.sin(i * 3), y, .50), (.30 + .08 * np.cos(i * 2), y, .50), .03, .05, i, wear=0), tone=1)
    for i in range(14): q = i / 14 * TAU; s = g.uniform(.4, .7); put(n, "mossy", turn(stone((s * 1.4, s * .7, s), i, sub=3), q, (np.cos(q) * 2.7, .02, np.sin(q) * 2.7)), tone=g.uniform(.7, 1))
    for e, c in ((-1, "azure"), (1, "sable")):
        spear(n, (e * 1.6, -.5, .4), (e * 1.25, 3.4, .1), 4, .5); u, w = np.meshgrid(np.linspace(0, 1, 11), np.linspace(-.5, .5, 7), indexing="ij"); both(n, c, np.stack([e * (1.30 + u * 1.3), 3.0 + w * .7 * (1 - .6 * u) - .5 * u ** 1.5, .12 + .14 * np.sin(u * 6 + w * 2)], -1), .8, .85)
    for i in range(12): q = g.uniform(0, TAU); put(n, "flower", turn(stone((.08, .05, .08), i, sub=2), 0, (np.cos(q) * .9, .12, .75 + .2 * np.sin(q))), tone=1)


def lonesword():
    """붉은 꽃 언덕의 꼭대기에 꽂힌 긴 칼과 투구"""
    n = "lonesword"; g = rng(830); e = np.array([(-.045, 0), (0, .009), (.045, 0), (0, -.009), (-.045, 0)]); y = np.array([-.2, .3, .9, 1.42]); P = np.stack([np.repeat(e[None, :, 0], 4, 0), np.repeat(y[:, None], 5, 1), np.repeat(e[None, :, 1], 4, 0)], -1); skin(n, "iron", P, .3, out=np.array([[(-1, 0, 0), (0, 0, 1), (1, 0, 0), (0, 0, -1), (-1, 0, 0)]], float), tone=1.6)
    put(n, "gold", beam((-.26, 1.44, 0), (.26, 1.44, 0), .05, .05, 3), tone=.8); put(n, "leather", log((0, 1.45, 0), (0, 1.8, 0), .022, 3, sides=8)[0], tone=.8); put(n, "gold", turn(stone((.1, .1, .1), 3, sub=2), 0, (0, 1.85, 0)), tone=.8)
    for i in range(22): q = g.uniform(0, TAU); r = .75 * np.sqrt(g.random()); s = g.uniform(.25, .45); put(n, "mossy", turn(stone((s * 1.3, s * .8, s), i, sub=3), i, (np.cos(q) * r, .22 * (1 - r) + .02, np.sin(q) * r)), tone=g.uniform(.7, 1))
    helmet(n, (.42, .16, .5), 3, .35, .5, "iron"); u, w = np.meshgrid(np.linspace(0, 1, 14), np.linspace(0, 1, 6), indexing="ij"); both(n, "azure", np.stack([.05 + u * .9, 1.40 - .12 * u - w * .28 * (1 - .3 * u), .03 + .13 * np.sin(u * 7 + w)], -1), .7, .9)


def graves():
    """돌을 덮은 이름 없는 무덤 열둘. 투구나 부러진 칼을 얹었다"""
    n = "graves"; g = rng(840)
    for i in range(12):
        x, z = -4.6 + 1.9 * (i % 6) + g.normal(0, .12), -1.7 + 3.4 * (i // 6) + g.normal(0, .15)
        for k in range(20): u, v = g.uniform(-.42, .42), g.uniform(-.95, .95); s = g.uniform(.24, .42); put(n, "mossy" if g.random() < .5 else "rock", turn(stone((s * 1.3, s * .8, s), int(g.integers(999)), sub=2), g.uniform(0, 3), (x + u, .16 * (1 - abs(u) * 1.6) * (1 - abs(v) * .5) + .03, z + v)), tone=g.uniform(.6, 1))
        put(n, "timber", beam((x, -.2, z - 1.15), (x + g.normal(0, .06), 1.0 + g.normal(0, .1), z - 1.2), .11, .05, i), tone=.65); k = i % 4
        if k == 0: helmet(n, (x, .98, z - 1.18), i, g.normal(0, .15), g.uniform(-.5, .5))
        elif k == 1: put(n, "timber", beam((x - .3, .75, z - 1.16), (x + .3, .78, z - 1.16), .09, .045, i), tone=.65)
        elif k == 2: shield(n, (x, .45, z - 1.02), 0, i, r=.33, surface=("azure", "sable", "driftwood")[i % 3])
        else: spear(n, (x + .2, -.2, z - 1.1), (x + .1, 1.6, z - 1.25), i)


def ribs():
    n = "ribs"; g = rng(850); put(n, "bone", log((-2.2, .3, 0), (1.8, .42, 0), .12, 3, sides=8)[0], tone=.8)
    for i in range(8):
        x = -1.9 + i * .44; R = .95 + .35 * np.sin(i / 7 * np.pi)
        for e in (-1, 1):
            if g.random() < .15: continue
            a = np.linspace(1.35, -.35, 7); pts = [(x + .05 * k, .15 + R * np.sin(q) * .95, e * (.1 + R * np.cos(q) * .8)) for k, q in enumerate(a)]; [put(n, "bone", log(p, q, .05 - .004 * k, k, sides=6)[0], tone=.85) for k, (p, q) in enumerate(zip(pts, pts[1:]))]
    v = stone((1.0, .62, .66), 5, sub=3); put(n, "bone", turn(v, .3, (2.7, .28, .2)), tone=.9); [put(n, "bone", log((2.6, .5, e * .3 + .2), (3.1, 1.0, e * .75 + .2), .06, 3, sides=6)[0], tone=.8) for e in (-1, 1)]


def ogreden():
    """오우거가 바위를 쌓아 만든 굴. 앞에 짐승 가죽을 늘어뜨렸다"""
    n = "ogreden"; g = rng(860)
    for i, (x, y, z, s, t) in enumerate(((-3.7, 1.2, 1.4, (2.6, 2.9, 2.4), .1), (-3.5, 1.1, -1.6, (2.8, 2.8, 2.6), -.2), (-3.6, 3.6, .2, (2.9, 2.2, 3.6), .16), (3.8, 1.3, 1.2, (2.7, 3.1, 2.5), -.12), (3.7, 1.1, -1.7, (2.6, 2.7, 2.8), .2), (3.7, 3.7, -.1, (2.7, 2.1, 3.9), -.1), (-1.9, 5.4, -.2, (5.2, 1.5, 4.6), .06), (2.6, 5.5, -.5, (4.8, 1.6, 4.4), -.09), (.2, 6.9, -.8, (4.4, 1.4, 3.4), .3), (0, 2, -4.4, (8.2, 5.4, 3.), 0), (-6.4, .7, 2.2, (2.4, 1.8, 2.1), .5), (6.4, .8, 1.4, (2.3, 2.0, 2.2), -.6), (6.0, .5, 3.6, (1.7, 1.3, 1.5), .3))): put(n, "rock", turn(craggy(block(s, 861 + i, sub=4), 861 + i, .10), t, (x, y, z)), tone=g.uniform(.6, .95))
    for x, z, w, d in ((-3.7, 0, 2.6, 5), (3.8, 0, 2.6, 5), (0, -4.2, 7, 2)): solid(n, (x, 1.8, z), (w, 5, d))
    solid(n, (0, 5, -.4), (8, 1.6, 5.4)); skin(n, "dark", np.array([[(-2.2, -.2, -2.8), (-2.2, 4, -2.8)], [(2.2, -.2, -2.8), (2.2, 4, -2.8)]], float), 1, out=V(0, 0, 1), tone=.15)
    for i in range(3): u, v = np.meshgrid(np.linspace(-.75, .75, 8), np.linspace(0, 1, 12), indexing="ij"); d = v * (2.5 - .6 * np.abs(np.sin(u * 4 + i))); both(n, "leather", np.stack([-1.5 + 1.5 * i + u * (1 - .25 * np.sin(v * 3)), 4.0 - d, 2.35 + .16 * np.sin(v * 5 + u * 3)], -1), 1., .8)
    for i in range(18): q = g.uniform(0, TAU); r = g.uniform(3.4, 6.4); p = (np.cos(q) * r, .08, 2.6 + abs(np.sin(q)) * r * .8); put(n, "bone", log(p, (p[0] + g.uniform(-.6, .6), .12, p[2] + g.uniform(-.6, .6)), .055, i, sides=6)[0], tone=.8)
    for e in (-1, 1): put(n, "bark", log((e * 5.2, -.4, 3.4), (e * 4.9, 3.6, 3.2), .14, 4, sides=8)[0], tone=.6); v = stone((.62, .52, .72), 7, sub=3); put(n, "bone", turn(v, e * .3, (e * 4.9, 3.7, 3.3)), tone=.95); [put(n, "bone", log((e * 4.9 + k * .2, 3.85, 3.2), (e * 4.9 + k * .85, 4.35, 3.0), .06, 3, sides=6)[0], tone=.8) for k in (-1, 1)]


def ogrefire():
    n = "ogrefire"; g = rng(870)
    for i in range(13): q = i / 13 * TAU; put(n, "rock", crag((.95, .8, .85), 871 + i, i, (np.cos(q) * 1.9, .2, np.sin(q) * 1.9)), tone=.5)
    a = np.linspace(0, TAU, 21); f = np.linspace(0, 1, 5)[:, None]; skin(n, "ash", np.stack(np.broadcast_arrays(np.cos(a)[None] * f * 1.7, .12 - .06 * f, np.sin(a)[None] * f * 1.7), -1), 1, out=UP, tone=.5); [put(n, "ember", turn(stone((.3, .2, .26), i, sub=2), i, (g.normal(0, .5), .2, g.normal(0, .5))), tone=1) for i in range(20)]
    for i in range(7): q = i / 7 * TAU; put(n, "char", log((np.cos(q) * 1.4, .15, np.sin(q) * 1.4), (np.cos(q + 2.7) * .4, .55, np.sin(q + 2.7) * .4), .13, i, sides=8)[0], tone=.7)
    for e in (-1, 1): put(n, "bark", log((e * 2.3, -.3, 0), (e * 2.2, 2.5, 0), .12, 3, sides=8)[0], tone=.6); put(n, "bark", log((e * 2.2, 2.3, 0), (e * 2.35, 2.9, .5), .07, 4, sides=7)[0], tone=.6)
    put(n, "bark", log((-2.8, 2.5, .05), (2.8, 2.45, .05), .09, 5, sides=8)[0], tone=.55); put(n, "leather", turn(stone((2.0, .9, .9), 6, sub=4), 0, (0, 2.4, .05)), tone=.55); solid(n, (0, .3, 0), (3.6, .9, 3.6))


def crowtree():
    """벼락 맞은 큰 죽은 나무. 가지마다 까마귀가 앉아 있다(까마귀는 crows.gd가 앉힌다)"""
    n = "crowtree"; g = rng(880); perch = []
    def grow(p, d, L, r, k):
        steps = max(3, int(L / .9)); q = p.copy()
        for i in range(steps):
            d = d + g.normal(0, .16, 3) + V(0, .05 if k < 2 else -.01, 0); d /= np.linalg.norm(d); q2 = q + d * L / steps; r2 = r * (1 - .55 * (i + 1) / steps); mesh = log(tuple(q), tuple(q2 + d * .05), (r * (1 - .55 * i / steps) + r2) / 2, int(g.integers(999)), sides=13 if k == 0 else 9 if k == 1 else 6)[0]; put(n, "deadwood", mesh, tone=g.uniform(.75, 1)); q = q2
            if k < 3 and i >= (1 if k else 2) and g.random() < (.95 if k < 2 else .75):
                for _ in range(2 if k == 0 else 1): s = g.normal(0, 1, 3); s -= s @ d * d; s /= np.linalg.norm(s); nd_ = d * .45 + s * .9 + V(0, .15, 0); grow(q, nd_ / np.linalg.norm(nd_), L * g.uniform(.42, .62), r2 * .62, k + 1)
        if k >= 2: perch.append(q)
    grow(V(0, -.3, 0), V(.06, 1, .03), 9.5, .78, 0)
    for i in range(7): q = i / 7 * TAU + .3; put(n, "deadwood", log((np.cos(q) * .35, .9, np.sin(q) * .35), (np.cos(q) * 2.3, -.25, np.sin(q) * 2.3), .24, i, sides=9)[0], tone=.8)
    for i in range(4): p = perch[i * 3]; put(n, "rope", log(tuple(p), tuple(p - V(0, 1.6, 0)), .012, i, sides=5)[0], tone=.6); helmet(n, tuple(p - V(0, 1.85, 0)), i, .1, i)
    solid(n, (0, 3, 0), (1.3, 7, 1.3)); np.save("/tmp/perch.npy", np.array(perch))


def shell():
    """지붕이 타 없어진 돌집. 벽과 굴뚝만 남아 풀이 덮였다"""
    n = "shell"; g = rng(890); X, Z = 4.4, 3.4
    for k, (a, b, tops, holes) in enumerate((((-X, Z), (X, Z), (3.0, 2.8, 2.4, 1.2, 1.8), [(3.4, .55, -.4, 1.6)]), ((X, Z), (X, -Z), (1.8, 2.8, 5.0, 3.2, 2.6), []), ((X, -Z), (-X, -Z), (2.6, 2.7, .9, 1.6, 2.7), [(6.6, .42, 1.0, 1.7)] if False else []), ((-X, -Z), (-X, Z), (2.7, 3.2, 4.8, 3.0, 3.0), []))): pierced(n, a, b, list(tops), .55, holes, 891 + k, low=-1.4); core(n, a, b, list(tops), holes, low=-1.)
    W5.P_.chimney(n, X - .7, -.4, -.4, 5.8, g, 1.2, .9); heap(n, 1, .5, 34, 2.8, .5, 896, .3); [put(n, "char", beam((-3.6 + 1.7 * i, .2, -2.4), (-2.6 + 1.5 * i, 2.6 if i % 2 else .5, 1.8), .2, .22, i), tone=.65) for i in range(4)]; heap(n, 2.6, -4.2, 18, 1.8, .5, 897, .4)


def coldbeacon():
    n = "coldbeacon"; stump(n, 0, 0, 2.7, 6.8, 3.6, 900, way=.9, low=-2.5); g = rng(901)
    for i in range(18): q, r = g.uniform(0, TAU), 1.7 * np.sqrt(g.random()); put(n, "char", log((np.cos(q) * r, .2, np.sin(q) * r), (np.cos(q) * r + g.normal(0, .5), .6 + g.random(), np.sin(q) * r + g.normal(0, .5)), .1, i, sides=7)[0], tone=.6)
    ring(n, "iron", (3.9, .35, 2.4), [(.8, -.3), (.95, 0), (1.1, .35)], 18, .8, 0)


# ------------------------------------------------------------------ 들에 흩어진 것: 게임이 수백 개를 한꺼번에 놓는다(war_field.gd)
def spike_a(): spear("spike_a", (0, -.45, 0), (.10, 2.05, .06), 3, .36)
def spike_b():
    n = "spike_b"; spear(n, (0, -.45, 0), (-.16, 1.85, .12), 5, .42); u, w = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-.5, .5, 5), indexing="ij"); both(n, "azure", np.stack([-.12 + u * .62, 1.62 + w * .34 * (1 - .7 * u) - .22 * u, .12 + .07 * np.sin(u * 6)], -1), .6, .8)
def spike_d():
    n = "spike_d"; spear(n, (0, -.45, 0), (.14, 1.9, -.08), 6, .42); u, w = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-.5, .5, 5), indexing="ij"); both(n, "sable", np.stack([.12 + u * .62, 1.66 + w * .34 * (1 - .7 * u) - .22 * u, -.08 + .07 * np.sin(u * 6)], -1), .6, .8)
def spike_c(): n = "spike_c"; put(n, "driftwood", log((0, -.4, 0), (.05, .95, .02), .018, 6, sides=7)[0], tone=.75); put(n, "driftwood", log((.05, .95, .02), (.5, .62, .3), .016, 7, sides=6)[0], tone=.7)
def helm(): helmet("helm", (0, -.02, 0), 3, .3)
def targe(): shield("targe", (0, .16, 0), 0, 4, lean=1.15)
def targe_b(): shield("targe_b", (0, .16, 0), 0, 4, lean=1.15, surface="azure")
def targe_k(): shield("targe_k", (0, .16, 0), 0, 4, lean=1.15, surface="sable")
def blade_a():
    n = "blade_a"; e = np.array([(-.028, 0), (0, .006), (.028, 0), (0, -.006), (-.028, 0)]); y = np.array([-.25, 0, .3, .66]); P = np.stack([np.repeat(e[None, :, 0], 4, 0) + y[:, None] * .12, np.repeat(y[:, None], 5, 1), np.repeat(e[None, :, 1], 4, 0)], -1); skin(n, "rust", P, .3, out=np.array([[(-1, 0, 0), (0, 0, 1), (1, 0, 0), (0, 0, -1), (-1, 0, 0)]], float), tone=.9); put(n, "rust", beam((-.04, .67, 0), (.2, .65, 0), .025, .03, 2), tone=.8); put(n, "sack", log((.08, .68, 0), (.10, .84, 0), .014, 2, sides=6)[0], tone=.4)


def lighter(piece):
    """멀리서 볼 모형을 한 번 더 줄인다: 가늘고 긴 부품은 상자로, 작은 돌은 성기게"""
    was = now = 0
    for (p, s), parts in H.S.items():
        if p != piece + "~far" or s == "solid": continue
        for i, q in enumerate(parts):
            size = np.sort(np.ptp(q[0], axis=0)); was += len(q[1]); thin = np.linalg.svd(q[0] - q[0].mean(0), full_matrices=False)[1] / np.sqrt(len(q[0])) if len(q[1]) > 12 else [9, 9, 9]
            if len(q[1]) > 12 and thin[1] < .16 and s in ("timber", "driftwood", "plank", "char", "bark", "deadwood", "iron", "rope", "shingle", "rust") and thin[0] > .15: parts[i] = W5.boxed(q)
            elif len(q[1]) > 12 and size[2] < 1.9 and s in ("rock", "oldrock", "cliff", "mossy", "bone", "wall") and piece != "crowtree": parts[i] = W5.boxed(q)
            now += len(parts[i][1])
    print(piece, "더 가볍게", was, "→", now, flush=True)


 
def crow():
    """앉은 까마귀. 앞은 +z"""
    n = "crow"; put(n, "feather", turn(stone((.15, .16, .34), 3, sub=3), 0, (0, .14, 0)), tone=1); put(n, "feather", turn(stone((.11, .11, .14), 4, sub=2), 0, (0, .26, .15)), tone=1); put(n, "feather", beam((0, .245, .2), (0, .235, .31), .028, .032, 1), tone=.6); put(n, "feather", beam((0, .12, -.12), (0, .05, -.36), .03, .10, 2), tone=.9)
    for e in (-1, 1): put(n, "feather", beam((e * .07, .17, .08), (e * .05, .09, -.26), .03, .11, 3 + e), tone=.8); put(n, "feather", log((e * .03, .08, .02), (e * .03, -.02, .03), .009, 3, sides=4)[0], tone=.5)


def crowwing():
    """나는 까마귀의 몸과 한쪽 날개. 날개는 게임이 젓는다"""
    n = "crowwing"; u, v = np.meshgrid(np.linspace(0, 1, 7), np.linspace(-1, 1, 3), indexing="ij"); both(n, "feather", np.stack([u * .52, .02 * np.sin(u * 3), v * .11 * (1 - .75 * u ** 2.2) - .08 * u ** 1.5], -1), 1, 1., .9)


ALL = [keepnorth, keepwest, keepsouth, keepeast, keepgate, keepdonjon, keepchapel, keepyard, soldierbridge, pavilion, warbanner, stakes, mantlet, ballista, trebuchet, shotpile, siegetower, weaponrack, coldfire, warmine, scraphouse, scraphigh, ironforge, scrapheap, spearfence, swordcairn, oathstone, lonesword, graves, ribs, ogreden, ogrefire, crowtree, shell, coldbeacon, spike_a, spike_b, spike_c, spike_d, helm, targe, targe_b, targe_k, blade_a, crow, crowwing]
if __name__ == "__main__":
    H.S.clear(); want = sys.argv[1:]
    for make in ALL:
        if not want or make.__name__ in want: make(); print(make.__name__, sum(len(q[1]) for (p, s), l in H.S.items() if p == make.__name__ for q in l), flush=True)
    for (p, k), l in list(H.S.items()):          # 대성채는 비바람과 그을음에 더 어둡다
        if p.startswith("keep") and k in ("rock", "wall"): H.S[(p, "old" + k)] = H.S.pop((p, k))
    for n in ("keepnorth", "keepwest", "keepsouth", "keepeast", "keepgate", "keepdonjon", "keepchapel", "keepyard", "soldierbridge", "scraphouse", "scraphigh", "ironforge", "trebuchet", "siegetower", "graves", "shell", "coldbeacon", "scrapheap", "swordcairn", "pavilion", "stakes", "ballista", "spearfence", "crowtree"):
        if not want or n in want: afar(n); lighter(n)
    M.save(os.path.join(HERE, "../../game/wilds/models/war.glb") if not want else "/tmp/war_some.glb")
