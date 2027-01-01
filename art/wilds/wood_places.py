"""고목 숲(wood.py)의 장소(0.1.67). 짓는 법은 places.py와 같다. 앞은 +z. 자리는 wood_town.py.

/root/bv/bin/python art/wilds/wood_places.py [조각 ...]   -> game/wilds/models/wood.glb (조각을 적으면 /tmp/wood_some.glb)
조각: highdecks, highbridges 높은가지 마을의 마루와 다리(원점은 wood_town의 CX, CY, CZ), ringhouse(_b, _c), highhall 줄기를 둘러싼 집(원점은 나무의 가운데, 마루의 높이)
"""
import war_places as W6
from war_places import *             # noqa: F403
from war_places import V, H, cloth, wheel, pierced, M, UP, TAU, put, solid, skin, beam, log, block, stone, turn, cut, ring, barrel, bar, planked, window, door, Side, rope, fbm, smooth, afar, lighter, slices, both, boxed
import os
import sys
import numpy as np
import wood_town as T
HERE = os.path.dirname(os.path.abspath(__file__))
rng = lambda s: np.random.default_rng(s)
pol = lambda a, r: np.array([np.sin(a) * r, np.cos(a) * r])          # 각도 0은 +z


def rod(n, surface, p, q, r, sides=5, tone=.7, far=True):
    """가벼운 둥근 막대와 밧줄. 멀리서는 세 면이다. <조각>@near, <조각>@far에 모았다가 merge()가 옮긴다"""
    p, q = np.array(p, float), np.array(q, float); L = np.linalg.norm(q - p); d = (q - p) / L; u = np.cross(d, UP if abs(d[1]) < .9 else V(1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(u, d)
    for tag, m in (("@near", sides), ("@far", 3)) if far else (("@near", sides),):
        a = np.linspace(0, TAU, m + 1); N_ = np.cos(a)[:, None] * u + np.sin(a)[:, None] * w; v = np.concatenate([p + N_ * r, q + N_ * r]); k = np.arange(m); t = np.concatenate([np.stack([k, k + 1, k + m + 2], -1), np.stack([k, k + m + 2, k + m + 1], -1)])
        if (np.cross(v[t[0, 1]] - v[t[0, 0]], v[t[0, 2]] - v[t[0, 0]]) @ N_[0] > 0) != W6.W5.WIND: t = t[:, ::-1]
        uv = np.stack([np.tile(a / TAU * max(TAU * r / 1.2, .06), 2), np.r_[np.zeros(m + 1), np.full(m + 1, L / 1.2)]], -1)[:, ::-1] + (p[0] + p[2]) * .37; put(n + tag, surface, (v, t, uv, np.concatenate([N_, N_]), np.ones(len(v))), tone=tone)


def merge():
    for (p, s), parts in list(H.S.items()):
        if "@" in p: n, tag = p.split("@"); H.S.setdefault((n + ("~far" if tag == "far" else ""), s), []).extend(parts); del H.S[(p, s)]


def cone(n, at, R, high, g, rows=12, upto=1.0, surface="shingle", tone=1.0):
    """너와를 둘러 얹은 뾰족지붕"""
    a = np.linspace(0, TAU, 25); f = np.linspace(0, upto, 6)[:, None]; skin(n, "plank", np.stack(np.broadcast_arrays(at[0] + np.cos(a)[None] * R * (1 - f), at[1] + f * high, at[2] + np.sin(a)[None] * R * (1 - f)), -1), 1, out=-UP, tone=.35)
    for j in range(int(rows * upto)):
        f0, f1 = j / rows, min(1, (j + 1.4) / rows); m = max(6, int(TAU * R * (1 - f0) / .40))
        for i in range(m):
            q = (i + .5 * (j % 2)) / m * TAU + g.normal(0, .012); s = g.normal(0, .02); p = lambda f, up: (at[0] + np.cos(q + s * (1 - f)) * (R * (1 - f) + .03), at[1] + f * high + up, at[2] + np.sin(q + s * (1 - f)) * (R * (1 - f) + .03))
            put(n, surface, beam(p(f0 - g.uniform(0, .012), .07), p(f1, .02), TAU * R * (1 - (f0 + f1) / 2) / m * 1.12 + .02, .04, i * 7 + j, up=V(np.cos(q), .8, np.sin(q)), wear=0), tone=tone * g.uniform(.55, 1.12))


def lantern(n, p, r=.13):
    """매단 등불"""
    x, y, z = p; put(n, "iron", log((x, y, z), (x, y + .42, z), .012, 1, sides=4, ends=False)[0], tone=.7); put(n, "iron", turn(cut((r * 2.3, .05, r * 2.3), 1, sub=1), 0, (x, y, z)), tone=.8); put(n, "iron", turn(cut((r * 1.9, .05, r * 1.9), 1, sub=1), 0, (x, y - .34, z)), tone=.8)
    for a, b, o in (((-r, -r), (r, -r), (0, 0, -1)), ((-r, r), (r, r), (0, 0, 1)), ((-r, -r), (-r, r), (-1, 0, 0)), ((r, -r), (r, r), (1, 0, 0))):
        skin(n, "pane", np.array([[(x + a[0], y - .32, z + a[1]), (x + a[0], y - .02, z + a[1])], [(x + b[0], y - .32, z + b[1]), (x + b[0], y - .02, z + b[1])]]), 1, out=np.array(o, float), tone=1, uv=np.array([[[0, .9], [0, .6]], [[.3, .9], [.3, .6]]]))


def ringwall(n, R, m, y0, y1, g, holes, entry=0):
    """줄기를 둘러싼 판자벽. holes: 창을 낼 면의 번호. 0번 면이 앞(+z)이고 문이 난다"""
    for k in range(m):
        a = k / m * TAU; h = TAU / m / 2; A, B = pol(a - h, R), pol(a + h, R); s = Side(A, B, pol(a, 1)); half = .34; hole = [(s.L / 2, half, y0 + .95, y0 + 1.75)] if k in holes else []
        if k == entry: hole = [(s.L / 2, .47, y0, y0 + 2.02)]
        planked(n, s, y0, y1, g, holes=hole, surface="plank", wide=.22); skin(n, "dark", np.array([[s.at(0, y0, -.06), s.at(0, y1, -.06)], [s.at(s.L, y0, -.06), s.at(s.L, y1, -.06)]]), 1, out=s.o3, tone=.25)
        bar(n, s, 0, y0, 0, y1 + .1, .17, .17, k, .5, off=.05); bar(n, s, 0, y1 - .03, s.L, y1 - .03, .16, .14, k + 3, .5, off=.06); bar(n, s, 0, y0 + .08, s.L, y0 + .08, .15, .12, k + 5, .45, off=.05)
        if k in holes: window(n, s, *hole[0], g, True)
        if k == entry: door(n, s, s.L / 2, .46, y0 + 2.0, g, step=False, lo=y0 + .03)
        q = pol(a, R - .05); solid(n, (q[0], (y0 + y1) / 2, q[1]), (s.L + .05, y1 - y0, .2), a)


def ringhouse_(n, seed, R, high, pitch, holes, extra):
    g = rng(seed); m = 14; ringwall(n, R, m, 0, high, g, holes); cone(n, (0, high - .32, 0), R + 1.05, pitch, g, rows=13)
    for k in range(m):          # 처마를 받치는 까치발
        a = (k + .5) / m * TAU; p, q = pol(a, R + .05), pol(a, R + .92); put(n, "timber", beam((p[0], high - .75, p[1]), (q[0], high - .16, q[1]), .10, .12, k), tone=.5)
    b = pol(.33, R + .55); lantern(n, (b[0], high - .45, b[1]))
    a = TAU * .36; c = pol(a, R - .5)          # 굴뚝
    put(n, "iron", log((c[0], high, c[1]), (c[0] * 1.02, high + 3.3, c[1] * 1.02), .15, 2, sides=10)[0], tone=.8); ring(n, "iron", (c[0] * 1.02, high + 3.3, c[1] * 1.02), [(.27, 0), (.02, .22)], 10, .7)
    if "box" in extra:          # 창 밑의 꽃 상자
        for k in holes[:3]:
            a = k / m * TAU; p = pol(a, R + .28); put(n, "plank", turn(cut((.95, .22, .26), k, sub=2), a, (p[0], .82, p[1])), tone=.6)
            for i in range(16): u = pol(a + g.uniform(-.1, .1), R + .28 + g.uniform(-.09, .09)); put(n, ("leafy", "leafy", "flower", "bloom")[i % 4], turn(stone((.11, .10, .11), i % 7, sub=1), i, (u[0], .97 + g.uniform(0, .10), u[1])), tone=g.uniform(.7, 1.2))
    if "wood" in extra:
        for i in range(26): a = -1.15 + (i % 7) * .035 * 1.2; p = pol(a, R + .35); q = pol(a, R + .85); y = .10 + .17 * (i // 7); put(n, "logend", log((p[0], y, p[1]), (q[0], y, q[1]), .08, i, sides=7)[0], tone=g.uniform(.6, 1))
    if "barrel" in extra: p = pol(.62, R + .5); barrel(n, (p[0], .46, p[1]), seed=3); p = pol(.80, R + .45); put(n, "sack", turn(stone((.5, .62, .42), 3, sub=3), .8, (p[0], .27, p[1])), tone=.9)
    if "herb" in extra:          # 처마에 널어 말리는 약풀
        for i in range(12): p = pol(-.9 + i * .055, R + .62); put(n, "leafy", turn(stone((.10, .34, .10), i % 5, sub=2), i, (p[0], high - .62, p[1])), tone=g.uniform(.5, 1.3)); rod(n, "rope", (p[0], high - .48, p[1]), (p[0], high - .24, p[1]), .008, 4, .7)


def ringhouse(): ringhouse_("ringhouse", 901, 4.15, 2.55, 5.4, (2, 4, 7, 10, 12), ("box", "wood"))
def ringhouse_b(): ringhouse_("ringhouse_b", 902, 3.95, 2.75, 6.2, (2, 5, 8, 11), ("barrel", "herb"))
def ringhouse_c(): ringhouse_("ringhouse_c", 903, 3.7, 2.45, 4.9, (1, 3, 5, 7, 9, 11, 13), ("barrel", "box"))


def highhall():
    """마을의 큰 집: 두 층의 둥근 지붕, 앞에 지붕을 이은 현관"""
    n = "highhall"; g = rng(905); m = 18; ringwall(n, 6.3, m, 0, 3.1, g, (2, 4, 6, 8, 10, 12, 14, 16)); cone(n, (0, 2.8, 0), 7.5, 7.2, g, rows=17, upto=.56)
    ringwall(n, 3.9, 12, 5.3, 7.3, g, (1, 3, 5, 7, 9, 11), entry=-1); cone(n, (0, 7.0, 0), 5.0, 5.6, g, rows=12)
    for k in range(m): a = (k + .5) / m * TAU; p, q = pol(a, 6.35), pol(a, 7.35); put(n, "timber", beam((p[0], 2.3, p[1]), (q[0], 2.95, q[1]), .13, .15, k), tone=.5)
    for e in (-1, 1):
        rod(n, "timber", (e * 1.25, 0, 8.9), (e * 1.2, 2.55, 8.9), .15, 10, .6); put(n, "timber", beam((e * 1.25, 2.55, 6.1), (e * 1.25, 2.55, 9.3), .18, .2, 4), tone=.55); solid(n, (e * 1.25, 1.2, 8.9), (.35, 2.5, .35)); lantern(n, (e * 1.25, 2.1, 9.15), .14)
        for i in range(8):
            for j in range(5): f0, f1 = j / 5, (j + 1.4) / 5; z = 6.0 + (i + .5) * .44; put(n, "shingle", beam((e * 1.85 * (1 - f0), 2.45 + 1.5 * f0 + .05, z), (e * 1.85 * (1 - min(f1, 1)), 2.45 + 1.5 * min(f1, 1), z), .42, .04, i * 5 + j, up=(0, 0, 1.)), tone=g.uniform(.5, 1.1))
    put(n, "timber", beam((0, 3.93, 5.8), (0, 3.93, 9.55), .16, .18, 7), tone=.5); put(n, "timber", beam((-1.7, 2.62, 9.3), (0, 3.9, 9.3), .12, .16, 8), tone=.55); put(n, "timber", beam((1.7, 2.62, 9.3), (0, 3.9, 9.3), .12, .16, 9), tone=.55)
    for i in range(5):          # 지붕마루에 세운 사슴뿔
        for e in (-1, 1): a = i / 4; put(n, "bone", log((e * (.05 + .62 * a), 4.0 + .9 * a ** .6, 9.4), (e * (.05 + .62 * (a + .25)), 4.0 + .9 * (a + .25) ** .6, 9.4), .05 * (1 - .6 * a), i, sides=6)[0], tone=1); i % 2 and put(n, "bone", log((e * (.05 + .62 * a), 4.0 + .9 * a ** .6, 9.4), (e * (.62 * a - .1), 4.45 + .9 * a ** .6, 9.45), .03, i, sides=5)[0], tone=1)
    for e in (-1, 1):          # 늘어뜨린 푸른 천
        u, w = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-.42, .42, 5), indexing="ij"); both(n, "sage", np.stack([e * 2.6 + w, 2.55 - 1.75 * u - .12 * (1 - np.abs(w) / .42) * (u > .99), 6.42 + .03 * np.sin(w * 9 + u * 3)], -1), .6, 1)


def bowbench():
    """활 만드는 자리: 깎는 걸상, 깎다 만 활대, 기대 세운 활과 활대"""
    n = "bowbench"; g = rng(931)
    put(n, "timber", beam((-.75, .46, 0), (.75, .46, 0), .30, .09, 3, up=UP), tone=.95)
    for x, z in ((-.62, -.16), (-.62, .16), (.62, -.16), (.62, .16)): rod(n, "driftwood", (x, .43, z * .7), (x * 1.08, 0, z * 1.5), .032, 7, .8)
    put(n, "timber", beam((.10, .70, 0), (.66, .52, 0), .20, .05, 5, up=UP), tone=1.05); put(n, "timber", beam((.28, .30, 0), (.28, .86, 0), .05, .09, 6), tone=.8); put(n, "timber", beam((.28, .84, -.11), (.28, .84, .11), .09, .08, 7, up=UP), tone=.8)
    rod(n, "driftwood", (-.55, .68, .03), (.95, .72, -.02), .019, 7, 1.15)          # 깎는 중인 활대
    for i in range(46):          # 대팻밥
        x, z = g.normal(.1, .5), g.normal(0, .38); a = g.uniform(0, 6.3); c, s_ = np.cos(a) * .05, np.sin(a) * .05; put(n, "driftwood", beam((x - c, .012 + .01 * (i % 3), z - s_), (x + c, .016, z + s_), .018, .004, i, up=UP), tone=g.uniform(1.0, 1.3))
    for x in (-.95, .95): rod(n, "timber", (x, 0, -1.15), (x, 1.55, -1.25), .045, 7, .6)
    for y in (.45, 1.45): rod(n, "timber", (-1.05, y, -1.18 - .06 * y), (1.05, y, -1.18 - .06 * y), .035, 7, .65)
    for i, x in enumerate((-.72, -.42, -.12, .2, .5, .76)):
        if i % 2:          # 다 된 활: 휘고 줄이 걸렸다
            q = [(x + .16 * np.sin(np.pi * t) - .04, .04 + 1.62 * t, -1.02 - .17 * t) for t in np.linspace(0, 1, 11)]
            for a, b in zip(q[:-1], q[1:]): t = (a[1] - .85) / .81; rod(n, "driftwood", a, b, .017 - .008 * abs(t), 7, .75)
            rod(n, "rope", q[0], q[-1], .003, 4, 1.2)
        else: rod(n, "driftwood", (x, .02, -.98), (x + g.uniform(-.04, .04), 1.72 + g.uniform(-.1, .12), -1.19), .020, 7, g.uniform(.95, 1.2))
    solid(n, (0, .3, 0), (1.5, .6, .4), 0); solid(n, (0, .8, -1.15), (2.1, 1.6, .3), 0)


def handbell():
    """종지기가 뭍에 걸어 둔 작은 종과 걸상"""
    n = "handbell"
    for x in (-.55, .55): rod(n, "timber", (x * 1.15, -.2, 0), (x, 1.95, 0), .06, 8, .6); rod(n, "timber", (x * 1.1, .9, 0), (x * .35, 1.86, 0), .032, 7, .55)
    put(n, "timber", beam((-.75, 1.98, 0), (.75, 1.98, 0), .12, .12, 2, up=UP), tone=.6)
    m, k = 20, 9; r = np.interp(np.linspace(0, 1, k), [0, .12, .5, .85, 1], [.03, .085, .12, .17, .205]); y = 1.80 - np.linspace(0, 1, k) * .36
    a = np.linspace(0, TAU, m + 1); V = np.array([(r[j] * np.cos(q), y[j], r[j] * np.sin(q)) for j in range(k) for q in a]); N = np.array([(np.cos(q), .3, np.sin(q)) for j in range(k) for q in a]); N /= np.linalg.norm(N, axis=1, keepdims=True)
    F = np.array([t for j in range(k - 1) for i in range(m) for t in (((j * (m + 1) + i), (j * (m + 1) + i + 1), ((j + 1) * (m + 1) + i)), ((j * (m + 1) + i + 1), ((j + 1) * (m + 1) + i + 1), ((j + 1) * (m + 1) + i)))]); U = np.array([(q * .2, j * .06) for j in range(k) for q in a])
    put(n, "bronze", (V, F, U, N, np.ones(len(V)))); put(n, "bronze", (V * [.96, 1, .96], F[:, ::-1], U, -N, np.full(len(V), .5)))
    rod(n, "rope", (0, 1.50, 0), (0, .85, .02), .010, 6, .9); rod(n, "rope", (0, 1.95, 0), (0, 1.78, 0), .02, 6, .7)
    put(n, "timber", beam((1.0, .44, .25), (1.95, .44, .25), .32, .07, 4, up=UP), tone=.8)
    for x in (1.1, 1.85): put(n, "timber", beam((x, -.1, .25), (x, .42, .25), .28, .07, 5), tone=.6)
    solid(n, (0, 1, 0), (1.3, 2, .25), 0); solid(n, (1.47, .25, .25), (1, .5, .35), 0)


def highdecks():
    """나무마다 두른 마루와 난간, 받치는 빗기둥, 땅에서 올라오는 계단"""
    n = "highdecks"; g = rng(910); rail = {}; 
    for a, b in T.BRIDGES:
        e = T.ends(a, b)
        for k, p in zip((a, b), e):
            if k in T.AT: rail.setdefault(k, []).append(np.arctan2(p[0] - T.AT[k][1], p[2] - T.AT[k][2]))
    stair = stairway()
    rail["square"].append(stair[0])
    for name, x, z, _, y, R, _ in T.TREES:
        cx, cz, cy = x - T.CX, z - T.CZ, y - T.CY; m = int(TAU * R / .62); r0 = 1.72
        for i in range(m):          # 널: 바퀴살처럼 깐다
            a = (i + .5) / m * TAU; w = TAU * R / m
            for j, (q0, q1) in enumerate(((r0 if i % 3 == 0 else R * .55 if i % 3 == 1 else R * .32, R * .68), (R * .66, R + g.uniform(-.04, .10)))):
                k = (.35 if j == 0 else .84) * w; p, q = pol(a, q0), pol(a, q1)
                for e in ((0,) if j == 0 else (-.25, .25)):
                    d = pol(a + np.pi / 2, e * w * .96); put(n, "driftwood", beam((cx + p[0] + d[0] * .7, cy - .035 + g.uniform(-.008, .008), cz + p[1] + d[1] * .7), (cx + q[0] + d[0], cy - .035 + g.uniform(-.01, .01), cz + q[1] + d[1]), (w * .80 * (q0 + q1) / 2 / R + .05) if j == 0 else w * .49, .07, i * 5 + j, up=UP), tone=g.uniform(.5, 1.05))
        M_ = 20; a_ = np.linspace(0, TAU, M_ + 1)
        for rr, yy, w in ((R - .25, -.19, .2), (R * .6, -.19, .2)):          # 마루 밑의 테
            for i in range(M_): p, q = pol(a_[i], rr), pol(a_[i + 1], rr); put(n, "timber", beam((cx + p[0], cy + yy, cz + p[1]), (cx + q[0], cy + yy, cz + q[1]), w, .22, i, up=UP), tone=.5)
        for i in range(10):          # 줄기에서 뻗은 빗기둥
            a = (i + .3) / 10 * TAU; p, q = pol(a, 1.35), pol(a, R - .35); put(n, "timber", beam((cx + p[0], cy - R * .62, cz + p[1]), (cx + q[0], cy - .28, cz + q[1]), .22, .24, i), tone=g.uniform(.38, .6)); p = pol(a, 1.2); put(n, "timber", beam((cx + p[0], cy - .32, cz + p[1]), (cx + q[0], cy - .32, cz + q[1]), .18, .18, i + 20, up=UP), tone=.45)
        for k in range(7):          # 줄기에 감은 밧줄
            b = np.linspace(0, TAU, 15)
            for i in range(14): p, q = pol(b[i], 1.80 + .02 * (k % 2)), pol(b[i + 1], 1.80 + .02 * (k % 2)); rod(n, "rope", (cx + p[0], cy - R * .62 - .25 + k * .09, cz + p[1]), (cx + q[0], cy - R * .62 - .25 + k * .09, cz + q[1]), .05, 5, .7)
        for i in range(M_):          # 밟는 면
            p = [pol(a_[i], .6), pol(a_[i + 1], .6), pol(a_[i + 1], R + .08), pol(a_[i], R + .08)]
            for yy, o in ((0, 0), (-.25, 1)): v = np.array([(cx + q[0], cy + yy, cz + q[1]) for q in p]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))
        gone = rail.get(name, []); m = int(TAU * R / .55); free = lambda a: all(abs(np.angle(np.exp(1j * (a - q)))) * R > 1.02 for q in gone); tops = []
        for i in range(m):          # 난간
            a = i / m * TAU; b = (i + 1) / m * TAU; p, q = pol(a, R - .10), pol(b, R - .10)
            if free(a) and i % 3 == 0 or free(a) != free(b): rod(n, "driftwood", (cx + p[0], cy - .2, cz + p[1]), (cx + p[0], cy + 1.10 + g.uniform(-.03, .08), cz + p[1]), .065, 7, g.uniform(.5, .9))
            if free(a) and free(b):
                for yy, rr in ((1.02, .055), (.55, .032)): rod(n, "driftwood", (cx + p[0], cy + yy, cz + p[1]), (cx + q[0], cy + yy + g.normal(0, .01), cz + q[1]), rr, 6, g.uniform(.55, .85))
                if i % 2: rod(n, "driftwood", (cx + p[0], cy + .02, cz + p[1]), (cx + p[0], cy + 1.0, cz + p[1]), .022, 5, .7)
                c = (p + q) / 2; solid(n, (cx + c[0], cy + .55, cz + c[1]), (.62, 1.25, .12), (a + b) / 2)
            elif free(a) != free(b):
                rod(n, "driftwood", (cx + p[0], cy, cz + p[1]), (cx + p[0], cy + 2.1, cz + p[1]), .09, 8, .6); w = pol(a, R - .42); rod(n, "driftwood", (cx + p[0], cy + 2.0, cz + p[1]), (cx + w[0], cy + 2.02, cz + w[1]), .04, 6, .6); lantern(n, (cx + w[0], cy + 1.58, cz + w[1]), .11)
    # 광장의 마루: 종과 긴 의자, 좌판
    x, z, y = T.AT["square"][1] - T.CX, T.AT["square"][2] - T.CZ, T.AT["square"][4] - T.CY
    for k in range(9): a = k / 9 * TAU + .2; p = pol(a, 2.55); put(n, "driftwood", turn(cut((1.72, .09, .46), k, sub=2), a, (x + p[0], y + .46, z + p[1])), tone=.8); put(n, "timber", turn(cut((.12, .42, .34), k, sub=1), a, (x + p[0], y + .22, z + p[1])), tone=.5)
    for k in range(9): a = k / 9 * TAU + .2; p = pol(a, 2.5); solid(n, (x + p[0], y + .24, z + p[1]), (1.7, .5, .5), a)
    stairs(n, *stair[1:])


def stairway():
    """광장의 나무를 도는 계단: 마루의 어느 쪽에서 만나는지와 길"""
    x, z, y, R = T.AT["square"][1] - T.CX, T.AT["square"][2] - T.CZ, T.AT["square"][4] - T.CY, T.AT["square"][5] + .78; a1 = np.radians(T.STAIR[0]); a0 = a1 + np.radians(T.STAIR[1])
    return a1, x, z, y, R, a0, a1, T.STAIR[2] - T.CY


def stairs(n, x, z, y, R, a0, a1, low):
    g = rng(911); m = int((y - low) / .19); at = lambda i: (a0 + (a1 - a0) * i / m, low + (y - low) * i / m)
    for i in range(m + 1):
        a, h = at(i); p, q = pol(a, R - .78), pol(a, R + .78); put(n, "driftwood", beam((x + p[0], h - .04, z + p[1]), (x + q[0], h - .04, z + q[1]), abs(a1 - a0) * R / m + .07, .07, i, up=UP), tone=g.uniform(.5, 1))
        if i % 5 == 0:
            for e in (-1, 1):
                w = pol(a, R + e * .78); rod(n, "driftwood", (x + w[0], h - .3, z + w[1]), (x + w[0], h + 1.08, z + w[1]), .05, 6, .7)
                if i + 5 <= m: b, h2 = at(i + 5); w2 = pol(b, R + e * .78); [rod(n, "driftwood", (x + w[0], h + yy, z + w[1]), (x + w2[0], h2 + yy, z + w2[1]), rr, 6, .7) for yy, rr in ((1.0, .05), (.5, .03))]; c = (w + w2) / 2; solid(n, (x + c[0], (h + h2) / 2 + .55, z + c[1]), (np.hypot(*(w2 - w)) + .05, 1.5, .1), (a + b) / 2)
        if i % 10 == 0 and i: c = pol(a, 1.5); w = pol(a, R + .55); put(n, "timber", beam((x + c[0], h - 3.2, z + c[1]), (x + w[0], h - .22, z + w[1]), .17, .19, i), tone=.45); c = pol(a, 1.3); put(n, "timber", beam((x + c[0], h - .2, z + c[1]), (x + w[0], h - .2, z + w[1]), .15, .15, i + 1, up=UP), tone=.45)
        for e in (-1, 1):
            if i < m: b, h2 = at(i + 1); w, w2 = pol(a, R + e * .62), pol(b, R + e * .62); put(n, "timber", beam((x + w[0], h - .16, z + w[1]), (x + w2[0], h2 - .16, z + w2[1]), .09, .24, i, up=UP), tone=.5)
    k = 24
    for i in range(k):
        f0, f1 = i / k * m, (i + 1) / k * m; (a, h), (b, h2) = at(f0), at(f1); v = np.array([(x + q[0], hh, z + q[1]) for q, hh in ((pol(a, R - .8), h), (pol(b, R - .8), h2), (pol(b, R + .8), h2), (pol(a, R + .8), h))]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))


def sling(n, A, B, seed, wide=.72, sag=.055, lamps=True):
    """A에서 B로 건너는 흔들다리. 가운데가 길이의 sag만큼 처진다"""
    g = rng(seed); A, B = np.array(A, float), np.array(B, float); flat = B - A; flat[1] = 0; L = np.linalg.norm(flat); d = flat / L; s = np.array([-d[2], 0, d[0]]); deep = L * sag; at = lambda t: A + d * t * L + np.array([0, (B[1] - A[1]) * t - deep * 4 * t * (1 - t), 0]); N = int(L / .29)
    for i in range(N):
        t = (i + .5) / N; p = at(t)
        if 3 < i < N - 3 and g.random() < .03: continue
        k = g.normal(0, .02); w = wide + g.uniform(-.04, .07); put(n, "driftwood", beam(p - s * w + d * k - UP * .03, p + s * w - d * k - UP * .03, .235, .05, i, up=UP), tone=g.uniform(.45, 1.05))
    K = max(int(L / 1.1), 4); top = lambda t: .98 + .16 * (2 * t - 1) ** 2
    for e in (-1, 1):
        f = lambda t: at(t) + s * e * (wide + .10) + UP * top(t); low = lambda t: at(t) + s * e * (wide - .05) - UP * .08
        [rod(n, "rope", f(i / (2 * K)), f((i + 1) / (2 * K)), .036, 6, .75) for i in range(2 * K)]
        for i in range(K):
            t0, t1 = i / K, (i + 1) / K; rod(n, "rope", low(t0), low(t1), .04, 6, .6); m_ = lambda t: (f(t) + low(t)) / 2; rod(n, "rope", m_(t0), m_(t1), .018, 5, .7)
            rod(n, "rope", low(t0), f(t0), .014, 4, .7); put(n, "rope", log(low(t0), f((t0 + t1) / 2), .010, i, sides=4, ends=False)[0], tone=.7)
            c = (at(t0) + at(t1)) / 2 + s * e * (wide + .10); solid(n, c + UP * .6, (L / K + .06, 1.5, .08), np.arctan2(-d[2], d[0]))
        if lamps and L > 14:
            for t in (.3, .7): p = f(t); lantern(n, p - UP * .42 + s * e * .02, .09)
    for i in range(16):
        p, q = at(i / 16), at((i + 1) / 16); v = np.array([p - s * (wide + .1), q - s * (wide + .1), q + s * (wide + .1), p + s * (wide + .1)]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))
    return d, s


def highbridges():
    n = "highbridges"
    for i, (a, b) in enumerate(T.BRIDGES):
        A, B = [np.array([p[0] - T.CX, p[1] - T.CY, p[2] - T.CZ]) for p in T.ends(a, b)]; d, s = sling(n, A, B, 920 + i)
        for k, E, e, o in ((a, A, 1, B), (b, B, -1, A)):          # 마루에 턱 없이 오르는 짧은 비탈
            if k in T.GATES: continue
            L = np.hypot(*(B - A)[[0, 2]]); t = 1.1 / L; low = E[1] + (o[1] - E[1]) * t - L * .055 * 4 * t * (1 - t); p, q, r = E + d * e * 1.1, E + d * e * .25, E - d * e * .3; p[1] = low; q[1] = E[1] + .015; r[1] = E[1] + .015
            for p, q in ((p, q), (q, r)): v = np.array([p - s * .8, q - s * .8, q + s * .8, p + s * .8]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))
        if a in T.GATES:          # 큰길에서 오르는 어귀: 기둥 둘과 가로대, 흙에 닿는 널
            for e in (-1, 1): p = A + s * e * .95; rod(n, "timber", p - UP * 2.2, p + UP * 2.75, .17, 10, .6); solid(n, p, (.4, 5, .4)); lantern(n, p + UP * 1.75 - d * .30, .13)
            rod(n, "timber", A - s * 1.35 + UP * 2.55, A + s * 1.35 + UP * 2.62, .13, 9, .55)
            for k in range(7): p = A - d * (.15 + k * .30); put(n, "driftwood", beam(p - s * .85 - UP * (.04 + .03 * k), p + s * .85 - UP * (.04 + .03 * k), .28, .07, k, up=UP), tone=.7)
            p, q = A - d * 3.0 - UP * .55, A; v = np.array([p - s, q - s, q + s, p + s]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))
            for k, col in enumerate(("sage", "canvas", "rug", "canvas", "sage")):
                u, w = np.meshgrid(np.linspace(0, 1, 5), np.linspace(-.12, .12, 3), indexing="ij"); both(n, col, (A + UP * 2.5)[None, None] + s[None, None] * (w + (k - 2) * .36)[..., None] - UP[None, None] * (u * .62)[..., None] + d[None, None] * (.05 * np.sin(u * 4 + k))[..., None], .5, 1)


ALL = [highdecks, highbridges, bowbench, handbell, ringhouse, ringhouse_b, ringhouse_c, highhall]


def main():
    import wood_wild as X
    H.S.clear(); want = sys.argv[1:]
    for make in ALL + X.WILD:
        if not want or make.__name__ in want: make(); print(make.__name__, sum(len(q[1]) for (p, s), ps in H.S.items() if p.split("@")[0] == make.__name__ and "far" not in p for q in ps), flush=True)
    for n in ["ringhouse", "ringhouse_b", "ringhouse_c", "highhall", "highdecks", "highbridges"] + X.FARS:
        if not want or n in want: afar(n); lighter(n)
    merge()
    for n in ("highdecks", "highbridges"): slices(n, 24.)
    M.save(os.path.join(HERE, "../../game/wilds/models/wood.glb") if not want else "/tmp/wood_some.glb")


if __name__ == "__main__":
    import wood_places; wood_places.main()
