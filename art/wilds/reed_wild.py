"""안개 갈대밭(0.1.75)의 저절로 있는 것과 옛것: 안개섬의 돌들, 기운 종탑과 그 아래의 잠긴 예배당, 연꽃, 비버의 둑, 백로의 나무, 통발, 배들의 무덤, 진흙밭, 머리 셋의 굴. reed_places.py가 부른다"""
import numpy as np
from reed_village import *          # noqa: F403
from reed_village import V, H, UP, TAU, put, solid, skin, beam, log, block, stone, turn, ring, rod, fbm, both, rng, lantern, line, sheaf, H_tri, eelbasket, platform, walkway
from lord_old import vault, rib
from places import face
from scipy.interpolate import CubicSpline


def tube(n, s, pts, r, seed, sides=11, tone=.7, ends=False):
    """굵기가 변하는 구불구불한 것"""
    for i, (a, b) in enumerate(zip(pts, pts[1:])): put(n, s, log(tuple(a), tuple(np.array(b) + (np.array(b) - a) * .05), (r[i], r[i + 1]), seed + i, sides=sides, ends=ends)[0], tone=tone)


def bog(k, seed, R):
    """물가의 마른 나무 하나: 가지가 적고 껍질이 벗겨졌다"""
    n = f"heronry_{k}"; g = rng(seed); nests = []
    def limb(p, d, L, r, lv):
        q = [np.array(p, float)]; rr = [r]
        for i in range(5): d = d + g.normal(0, .13, 3) + UP * (.05 if lv else .10); d /= np.linalg.norm(d); q.append(q[-1] + d * L / 5); rr.append(r * (1 - .13 * (i + 1)))
        tube(n, "deadwood", q, rr, int(g.integers(99)), max(6, 12 - lv * 3), g.uniform(.75, 1)); nests.append((q[-1], rr[-1], lv)) if lv else None
        if lv < 2:
            for a in np.arange([4, 3][lv]) * TAU / [4, 3][lv] + g.uniform(0, 6): j = int(g.integers(2, 6)); limb(q[j], d * .35 + V(np.cos(a), g.uniform(.15, .7), np.sin(a)), L * g.uniform(.42, .62), rr[j] * .55, lv + 1)
    limb(V(0, -1.2, 0), V(*g.normal(0, .10, 3)) + UP, R, .42, 0); solid(n, (0, 2, 0), (.7, 6, .7))
    for a in range(5): b = a / 5 * TAU + g.normal(0, .2); tube(n, "deadwood", [V(np.cos(b) * .2, .5, np.sin(b) * .2), V(np.cos(b) * .8, .0, np.sin(b) * .8), V(np.cos(b) * 1.5, -.5, np.sin(b) * 1.5)], (.22, .15, .07), a, 8, .8)
    top = sorted([q for q in nests if q[2] == 1], key=lambda q: -q[0][1])[:3]
    for i, (p, r, _) in enumerate(top):          # 둥지와 그 위의 백로
        for j in range(70): a = g.uniform(0, TAU); c = p + V(np.cos(a) * .42, g.uniform(-.05, .24), np.sin(a) * .42); e = V(-np.sin(a), g.normal(0, .22), np.cos(a)) * g.uniform(.25, .5); rod(n, "deadwood", c - e, c + e, .011, 4, g.uniform(.4, .8), far=j % 4 == 0)
        ring(n, "hay", tuple(p - UP * .02), [(0, .08), (.3, .12), (.42, .24), (.38, .02), (0, -.06)], 11, .6); egret(n, p + UP * .17, g.uniform(0, TAU), 1. if i else .55)


def egret(n, at, yaw, stand=1., s=1.):
    """흰 백로. 서 있거나(1) 둥지에 앉는다(0.55)"""
    c, w = np.cos(yaw), np.sin(yaw); T = lambda p: np.stack([at[0] + s * (p[..., 0] * c + p[..., 2] * w), at[1] + s * (p[..., 1] - .62 * (1 - stand)), at[2] + s * (-p[..., 0] * w + p[..., 2] * c)], -1)
    K = np.array([(-.44, .52, .006, .05), (-.30, .58, .05, .07), (-.10, .67, .10, .105), (.10, .74, .10, .095), (.22, .82, .055, .055), (.25, .93, .034, .034), (.17, 1.04, .028, .028), (.15, 1.16, .025, .025), (.22, 1.25, .030, .027), (.30, 1.255, .030, .025), (.36, 1.24, .014, .014)]); q = np.r_[0, np.cumsum(np.hypot(*np.diff(K[:, :2], axis=0).T))]; t = np.linspace(0, q[-1], 30); f = CubicSpline(q, K)(t); d = np.gradient(f[:, :2], axis=0); d /= np.hypot(*d.T)[:, None]; a = np.linspace(0, TAU, 12)[None]; up = np.stack([-d[:, 1], d[:, 0]], -1); ry, rx = np.maximum(f[:, 2:3], .004), np.maximum(f[:, 3:4], .004)
    P = np.stack([np.cos(a) * rx, f[:, 1:2] + np.sin(a) * ry * up[:, 1:], f[:, :1] + np.sin(a) * ry * up[:, :1]], -1); o = np.stack([np.broadcast_to(np.cos(a), P.shape[:2]), np.sin(a) * up[:, 1:], np.sin(a) * up[:, :1]], -1); z = V(0, 0, 0); rot = lambda m: np.stack([m[..., 0] * c + m[..., 2] * w, m[..., 1], -m[..., 0] * w + m[..., 2] * c], -1); skin(n, "swandown", T(P), .4, out=rot(o), tone=.95)
    B = lambda *p: tuple(T(np.array(p, float))); put(n, "swanbill", log(B(0, 1.24, .35), B(0, 1.215, .53), (.014 * s, .003), 1, sides=6, ends=False)[0], tone=1.1)
    if stand > .8:
        for e in (-.04, .04): rod(n, "dark", B(e, .60, .0), B(e * 1.1, .30, .05), .010 * s, 5, .2); rod(n, "dark", B(e * 1.1, .30, .05), B(e, .0, .0), .009 * s, 5, .2)


def heronry_a(): bog("a", 3401, 9.5)
def heronry_b(): bog("b", 3411, 7.5)
def heronry_c(): bog("c", 3423, 8.6)
heronry_a.__name__, heronry_b.__name__, heronry_c.__name__ = "heronry_a", "heronry_b", "heronry_c"


def egretstand(): egret("egretstand", V(0, 0, 0), 0.)


def mistring():
    """안개섬의 꼭대기: 사람 키 두 배의 굽은 돌 아홉과 가운데의 납작한 돌상. 안쪽 면에 물결무늬가 새겨졌다"""
    n = "mistring"; g = rng(3431)
    for k in range(9):
        a = k / 9 * TAU + .2; c = V(np.cos(a) * 9.6, 0, np.sin(a) * 9.6); inn = V(-np.cos(a), 0, -np.sin(a)); side = V(-np.sin(a), 0, np.cos(a)); h = g.uniform(3.6, 5.2) * (.45 if k == 5 else 1); f = np.linspace(-.25, 1, 15); b = np.linspace(0, TAU, 19)
        w = .85 * (1 - .45 * np.clip(f, 0, 1) ** 2.2); th = .42 * (1 - .4 * np.clip(f, 0, 1)); lean = inn[None] * (np.clip(f, 0, 1) ** 2 * 1.15)[:, None] + UP[None] * (f * h)[:, None]
        sq = lambda q: np.sign(q) * np.abs(q) ** .6; P = c + lean[:, None] + side * (w[:, None] * sq(np.cos(b))[None])[..., None] + inn * (th[:, None] * sq(np.sin(b))[None])[..., None]; P = P + .07 * fbm(P[..., 0] * 1.3 + k * 7, P[..., 1] * 1.3, 11 + k, 3)[..., None] * inn; o = side * np.cos(b)[None, :, None] + inn * np.sin(b)[None, :, None] + UP * .1; skin(n, "mossy" if k % 3 else "oldrock", P, 2., out=np.broadcast_to(o, P.shape), tone=.85)
        put(n, "oldrock", turn(stone((w[-1] * 2.1, .3, th[-1] * 2.2), k, sub=3), -a + np.pi / 2, tuple(c + lean[-1])), tone=.9); solid(n, tuple(c + UP * h * .45), (1.4, h * 1.1, 1.), -a + np.pi / 2)
        for j in range(3 if k != 5 else 1):          # 새긴 물결
            y = h * (.30 + .2 * j); r = .20; q = np.linspace(0, 2.1 * TAU, 26); face_ = c + inn * (.47 * (1 - .4 * y / h) + 1.15 * (y / h) ** 2 + .03) + UP * y; line(n, "rune", [face_ + side * np.cos(u) * r * u / 13.2 + UP * np.sin(u) * r * u / 13.2 for u in q], .017, 4, 1.)
    for j in range(3): put(n, "oldrock", turn(block((3.4 - j * .8, .34, 2.6 - j * .6), 7 + j, sub=3, edge=.06), .2 * j, (0, .05 + j * .33, 0)), tone=.85)
    solid(n, (0, .5, 0), (2.6, 1.1, 2.0)); ring(n, "bronze", (0, .88, 0), [(.0, .0), (.25, .0), (.48, .14), (.55, .26), (.51, .26), (.43, .16), (0, .07)], 20, .8)
    for k in range(22): a, r = g.uniform(0, TAU), g.uniform(3, 15); s = g.uniform(.3, .9); put(n, "mossy", turn(stone((s * 1.3, s * .7, s), k, sub=3), a, (np.cos(a) * r, s * .1, np.sin(a) * r)), tone=.8)


def crookwillow():
    """안개섬의 늙은 나무: 몸이 비틀려 누운 마른 버들에 이끼가 늘어졌다"""
    n = "crookwillow"; g = rng(3441)
    def limb(q, r, lv):
        tube(n, "mossbark", q, np.linspace(r, r * .45, len(q)), int(g.integers(99)), 14 - lv * 3, g.uniform(.8, 1))
        for p in q[2:]:
            if lv < 2:
                for a in g.uniform(0, TAU, 2): d = V(np.cos(a), g.uniform(.3, .9), np.sin(a)); L = (2.6, 1.4)[lv]; m = [np.array(p, float)]; [m.append(m[-1] + (d := (d + g.normal(0, .25, 3)) / 1.05) / np.linalg.norm(d) * L / 4) for _ in range(4)]; limb(m, r * .38, lv + 1)
            if p[1] > 2:
                for _ in range(5): s = V(*p) + V(*g.normal(0, .3, 3)); L = g.uniform(.5, 1.7); w = V(*g.normal(0, 1, 3)) * V(1, 0, 1); w *= .07 / np.linalg.norm(w); t = np.linspace(0, 1, 4)[:, None]; c = s - UP * L * t; both(n, "moss", np.stack([c - w * (1 - t * .7), c + w * (1 - t * .7)], 1), .5, g.uniform(.6, .9), .8)
    limb([V(0, -.4, 0), V(.2, 1.1, .1), V(.9, 2.2, .3), V(2.1, 2.9, .2), V(3.3, 3.9, -.3), V(4.1, 5.3, -.5)], .75, 0); limb([V(.5, 1.6, .2), V(-.3, 3.0, .5), V(-1.3, 4.1, .9), V(-1.9, 5.5, .8)], .42, 0)
    for k in range(7): a = k * .9; tube(n, "mossbark", [V(np.cos(a) * .4, .5, np.sin(a) * .4), V(np.cos(a) * 1.3, .12, np.sin(a) * 1.3), V(np.cos(a + .2) * 2.5, -.3, np.sin(a + .2) * 2.5)], (.34, .2, .08), k, 9, .85)
    solid(n, (.3, 1.2, .1), (1.3, 2.8, 1.2))


def leanbell():
    """물가에 가라앉으며 기운 종탑. 문은 +z. 안의 층계로 내려가면 잠긴 예배당이다(fen_land.gd)"""
    import places as P0
    n = "leanbell"; g = rng(3451); W_, h = 2.6, 15.5; tilt, yaw = .155, .6; c_, s_ = np.cos(tilt), np.sin(tilt); was = {k: len(v) for k, v in H.S.items()}
    for (a, b, o) in (((-W_, W_), (W_, W_), (0, 1)), ((W_, -W_), (-W_, -W_), (0, -1)), ((W_, W_), (W_, -W_), (1, 0)), ((-W_, -W_), (-W_, W_), (-1, 0))):
        front = o == (0, 1); inner = V(o[0], 0, o[1])
        if front: face(n, "oldwall", a, (-.85, W_), -2, 2.6, o, 2.3, .8, 3, rough=.07); face(n, "oldwall", (.85, W_), b, -2, 2.6, o, 2.3, .8, 4, rough=.07); face(n, "oldwall", a, b, 2.5, 10.6, o, 2.3, .8, 5, rough=.07)
        else: face(n, "oldwall", a, b, -2, 10.6, o, 2.3, .8, int(5 + o[0] * 2 + o[1]), rough=.07)
        t = V(b[0] - a[0], 0, b[1] - a[1]) / (2 * W_)          # 종이 걸린 층: 네 쪽의 무지개 창
        for e in (-1, 1): q0, q1 = (-W_, -1.15) if e < 0 else (1.15, W_); face(n, "oldwall", tuple((t * q0 + inner * W_)[[0, 2]]), tuple((t * q1 + inner * W_)[[0, 2]]), 10.5, 14.2, o, 2.3, .8, 8 + e, rough=.07)
        u = np.linspace(-1.15, 1.15, 13); lo = 12.6 + np.sqrt(np.clip(1.15 ** 2 - u ** 2, 0, 1.4)); skin(n, "oldwall", np.stack([np.stack([t * x + inner * W_ + UP * (y * (1 - f) + 14.25 * f) for f in (0, .5, 1)]) for x, y in zip(u, lo)]), 2.3, out=inner, tone=.8)
        skin(n, "oldwall", np.stack([np.stack([t * x + inner * (W_ - .55) + UP * (y * (1 - f) + 14.25 * f) for f in (0, 1)]) for x, y in zip(u, lo)]), 2.3, out=-inner, tone=.4)
        for y in (2.9, 6.8, 10.4, 14.2):
            for k in range(6): (front and y < 3 and k in (2, 3)) or put(n, "oldrock", turn(block((W_ / 3 + .03, .34, .5), int(g.integers(9999)), sub=2), np.arctan2(o[0], o[1]), tuple(t * (-W_ + (k + .5) * W_ / 3) + inner * (W_ + .08) + UP * y)), tone=g.uniform(.65, .95))
        for e in (-1, 1):
            for k in range(28): put(n, "oldrock", turn(block((.75 if k % 2 else .5, .54, .5), int(g.integers(9999)), sub=1), np.arctan2(o[0], o[1]), tuple(t * e * (W_ - .2) + inner * (W_ - .15) + UP * (-1.5 + k * .56))), tone=g.uniform(.6, .95))
    for a, b in ((-.85, 1), (.85, 1)):
        for k in range(5): put(n, "oldrock", turn(block((.42, .52, .8), int(g.integers(9999)), sub=2), 0, (a * 1.18, .2 + k * .52, W_ - .1)), tone=.85)
    for k in range(7): a = np.pi * (k + .5) / 7; put(n, "oldrock", turn(block((.46, .46, .8), k, sub=2), 0, (np.cos(a) * 1.0, 2.55 + np.sin(a) * .65, W_ - .1)), tone=.85)
    skin(n, "dark", np.array([[(-.9, -.6, W_ - .7), (-.9, 3.2, W_ - .7)], [(.9, -.6, W_ - .7), (.9, 3.2, W_ - .7)]]), out=V(0, 0, 1), tone=.03)
    for k in range(4):          # 반쯤 벗겨진 지붕
        a = k * np.pi / 2; d, o = V(np.sin(a), 0, np.cos(a)), V(np.cos(a), 0, -np.sin(a)); put(n, "timber", beam(tuple((d + o) * W_ + UP * 14.3), (0, 19.6, 0), .2, .2, k), tone=.45)
        for j in range(15):
            f0 = j / 15; w = (W_ + .25) * (1 - f0)
            for i in range(max(1, int(2 * w / .55))): x = -w + (i + .5) * 2 * w / max(1, int(2 * w / .55)); (g.random() < (.55 if k == 1 else .12) or (k == 2 and j > 9)) or put(n, "slate", beam(tuple(d * w + o * x + UP * (14.2 + f0 * 5.4)), tuple(d * (w - (W_ + .25) / 15 * 1.25) + o * x + UP * (14.2 + (f0 + 1.25 / 15) * 5.4)), .50, .05, int(g.integers(99)), up=d), tone=g.uniform(.55, .9))
    put(n, "timber", beam((-W_, 14.3, 0), (W_, 14.3, 0), .3, .3, 3), tone=.45)
    solid(n, (0, 6.5, -W_ + .3), (5.2, 17, .7)); [solid(n, (e * (W_ - .3), 6.5, 0), (.7, 17, 5.2)) for e in (-1, 1)]; [solid(n, (e * 1.72, 1.5, W_ - .3), (1.75, 7, .8)) for e in (-1, 1)]; solid(n, (0, 8.5, W_ - .3), (5.2, 11, .8)); solid(n, (0, -.25, 0), (5., .5, 5.))
    for k, parts in H.S.items():          # 기울인다
        if k[0].split("@")[0] != n: continue
        for i in range(was.get(k, 0), len(parts)):
            p = list(parts[i])
            for f in (0, 3): v = np.array(p[f], float); x, y, z = v.T; y = y + (1.0 if f == 0 else 0); p[f] = np.stack([x * c_ + y * s_, -x * s_ + y * c_ - (1.0 if f == 0 else 0), z], -1)
            parts[i] = tuple(p)
    for k in range(26): a, r = g.uniform(0, TAU), g.uniform(3.6, 9); s = g.uniform(.35, 1.1); abs(a - np.pi / 2) < .45 or (put(n, "oldrock" if k % 3 else "mossy", turn(block((s * 1.4, s * .8, s), k, sub=3), g.uniform(0, 3), (np.cos(a) * r, -.1 + s * .2, np.sin(a) * r)), tone=g.uniform(.6, .9)), solid(n, (np.cos(a) * r, s * .2, np.sin(a) * r), (s * 1.3, s, s)))
    for (a, b, hh, sd) in (((3.2, -3.5), (14.5, -5.2), 2.3, 3), ((14.5, -5.2), (15.2, 1.6), 1.6, 4), ((3.5, 3.9), (9.5, 3.0), 1.2, 5)):          # 가라앉은 회당의 벽
        t = V(b[0] - a[0], 0, b[1] - a[1]); L = np.linalg.norm(t); t /= L; yaw_ = np.arctan2(-t[2], t[0])
        for i in range(int(L / .95)):
            hq = hh * (.45 + .55 * abs(np.sin(i * 1.3 + sd)))
            for j in range(int((hq + 1.8) / .5)): put(n, "oldrock", turn(block((.94, .5, .8), int(g.integers(9999)), sub=2), yaw_ + g.normal(0, .02), (a[0] + t[0] * (i + .5) * .95, -1.8 + j * .5, a[1] + t[2] * (i + .5) * .95)), tone=g.uniform(.55, .9))
        solid(n, ((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2), (L, hh * 1.5, .8), yaw_)


CX, CZ, CH = 17., 8.5, 7.2          # 잠긴 예배당의 반폭과 높이. 원점은 바닥, 물은 바닥에서 .5
def drownedchapel():
    """종탑 밑의 잠긴 예배당: 기둥 열둘, 무릎까지 찬 물, 떨어진 큰 종, 동쪽 끝의 제단. 들어오는 층계는 서쪽(-x)"""
    n = "drownedchapel"; g = rng(3461)
    for e in (-1, 1): face(n, "oldwall", (-CX, e * CZ) if e < 0 else (CX, e * CZ), (CX, e * CZ) if e < 0 else (-CX, e * CZ), -.4, 5.4, (0, -e), 2.3, .62, 5 + e, rough=.09); solid(n, (0, 4, e * (CZ + 1)), (2 * CX + 4, 12, 2))
    for e in (-1, 1): face(n, "oldwall", (e * CX, -CZ), (e * CX, CZ), -.4, 9, (-e, 0), 2.3, .6, 9 + e, rough=.09); solid(n, (e * (CX + 1), 4, 0), (2, 12, 2 * CZ + 4))
    vault(n, -CX, CX, 0, 4.3, 4.6, 3.6, .5); [vault(n, -CX, CX, e * 6.4, 2.1, 4.4, 1.7, .4) for e in (-1, 1)]; xs = np.linspace(-13.5, 13.5, 6)
    for x in xs:
        for e in (-1, 1):
            c = (x, 0, e * 4.3); gone = (e > 0 and abs(x - xs[3]) < .1); ring(n, "oldrock", c, [(1.0, -.3), (1.0, .3), (.80, .5), (.62, .6), (.58, 1.9 if gone else 4.0), (.50 if gone else .76, 2.05 if gone else 4.2), (.0 if gone else .95, 2.1 if gone else 4.5), (.0 if gone else .95, 2.1 if gone else 4.75)], 16, .75); solid(n, (x, 2, e * 4.3), (1.2, 6, 1.2)); rib(n, (x, 0, e * 6.4), 2.1, 4.4, 1.6, 2, g)
        rib(n, (x, 0, 0), 4.2, 4.6, 3.5, 2, g, .6)
    for a, b in zip(xs, xs[1:]): [(rib(n, ((a + b) / 2, 0, e * 4.3), 2.7, 4.5, 1.7, 0, g, .7), skin(n, "oldwall", np.stack([np.stack([np.full(2, x), np.array([4.5 + 1.65 * np.sqrt(max(0, 1 - ((x - (a + b) / 2) / 2.7) ** 2)), 8.2]), np.full(2, e * 4.3 - s * .3)], -1) for x in np.linspace(a, b, 11)]), 2.3, out=V(0, 0, -s), tone=.5)) for e in (-1, 1) for s in (-1, 1)]
    for i in range(3): r = V(xs[3] - 1.2 + i * 1.3, .35, 4.9 + i * .9); put(n, "oldrock", log(tuple(r), tuple(r + V(1.0, .12 * i, .5)), .58, i, sides=14)[0], tone=.7); solid(n, tuple(r + V(.5, 0, .25)), (1.5, 1.1, 1.2))          # 무너진 기둥의 토막
    for a in np.arange(-CX, CX, 2.): [put(n, "slab", turn(block((1.95, .26, 1.84), int(g.integers(9999)), sub=1), g.normal(0, .02), (a + 1, -.10 + g.uniform(-.06, .05), -CZ + .94 + k * 1.89)), tone=g.uniform(.4, .7)) for k in range(9)]
    solid(n, (0, -.5, 0), (2 * CX + 2, 1., 2 * CZ + 2)); sx, sz = np.meshgrid(np.linspace(-CX, CX, 2), np.linspace(-CZ, CZ, 2), indexing="ij"); skin(n, "dark", np.stack([sx, 0 * sx - .2, sz], -1), 2, out=UP, tone=.1)
    for k in range(9): w = 3.4; x = -CX + .5 + k * .46; put(n, "slab", turn(block((.56, .30, w), k, sub=2), 0, (x, 2.55 - k * .30, 0)), tone=g.uniform(.55, .8)); solid(n, (x, 1.2 - k * .30 / 1 * .5 - .1, 0), (.5, 2.55 - k * .30 + .55, w)) if False else solid(n, (x, (2.70 - k * .30) / 2, 0), (.48, 2.70 - k * .30, w))          # 들어오는 층계
    skin(n, "dark", np.array([[(-CX + .12, 2.7, -1.1), (-CX + .12, 5.1, -1.1)], [(-CX + .12, 2.7, 1.1), (-CX + .12, 5.1, 1.1)]]), out=V(1, 0, 0), tone=.03); [put(n, "oldrock", turn(block((.5, .5, .5), k, sub=2), 0, (-CX + .15, 2.9 + .5 * (k % 5), (-1.3 if k < 5 else 1.3))), tone=.8) for k in range(10)]; [put(n, "oldrock", turn(block((.5, .5, .62), k, sub=2), 0, (-CX + .15, 5.3, -1.0 + k * .66)), tone=.8) for k in range(4)]
    for j in range(3): put(n, "oldrock", turn(block((6.5 - j * 1.1, .36, 9 - j * 1.6), j, sub=3), 0, (13.9 + j * .5, .1 + j * .34, 0)), tone=.75); solid(n, (13.9 + j * .5, .1 + j * .34, 0), (6.5 - j * 1.1, .36, 9 - j * 1.6))          # 제단
    put(n, "oldrock", turn(block((1.1, 1.0, 2.6), 5, sub=3), 0, (15., 1.45, 0)), tone=.9); solid(n, (15., 1.4, 0), (1.2, 1.1, 2.7)); [ring(n, "bronze", (15., 1.95, z), [(.14, 0), (.05, .06), (.04, .34), (.10, .38), (.10, .42), (0, .42)], 10, .8) for z in (-1.0, 1.0)]
    for k in range(40): a = V(g.uniform(-CX + 4, CX - 5), .15, g.uniform(-CZ + .5, CZ - .5)); s = g.uniform(.2, .6); put(n, "oldrock", turn(block((s * 1.4, s, s), k, sub=2), g.uniform(0, 3), tuple(a)), tone=g.uniform(.5, .8))
    for k in range(34):          # 천장의 틈에서 내려온 뿌리
        x, z = g.uniform(-15, 13), g.normal(0, 2.2); y = 4.6 + 3.5 * np.sqrt(max(0, 1 - (z / 4.3) ** 2)); L = g.uniform(.8, 3.0); q = [V(x, y + .1, z)]; [q.append(q[-1] + V(g.normal(0, .12), -L / 5, g.normal(0, .12))) for _ in range(5)]; tube(n, "deadwood", q, np.linspace(.045, .008, 6), k, 5, .5)


def fallenbell():
    """떨어진 큰 종. 물에 반쯤 잠겨 기울었다. 때리면 운다(fen_land.gd). 원점은 바닥"""
    n = "fallenbell"; prof = [(1.28, 0), (1.30, .08), (1.16, .30), (.98, .7), (.86, 1.2), (.78, 1.7), (.66, 2.0), (.40, 2.18), (0, 2.24)]; was = {}
    ring(n, "bronze", (0, 0, 0), prof, 36, .9); ring(n, "bronze", (0, 0, 0), [(r * .93, y) for r, y in prof[:-1]], 30, .3); [ring(n, "bronze", (0, y, 0), [(r, 0), (r + .03, .02), (r + .03, .06), (r, .08)], 36, .8) for r, y in ((1.06, .48), (.845, 1.28), (.80, 1.56))]
    for e in (-1, 1): line(n, "bronze", [(e * .10, 2.2, -.2), (e * .22, 2.5, 0), (e * .10, 2.2, .2)], .06, 8, .8)
    solid(n, (0, 1., 0), (1.9, 2.1, 1.9)); c, s = np.cos(.30), np.sin(.30)
    for k, parts in H.S.items():
        if k[0].split("@")[0] == n:
            for i in range(len(parts)):
                p = list(parts[i])
                for f in (0, 3): x, y, z = np.array(p[f], float).T; p[f] = np.stack([x * c - y * s, x * s + y * c + (.05 if f == 0 else 0), z], -1)
                parts[i] = tuple(p)


def lotusbed(n="lotusbed", seed=3471, big=5, small=16, blooms=6, R=4.6):
    """물 위의 연잎과 꽃. 원점은 물낯"""
    g = rng(seed); placed = []
    def pad(x, z, r):
        a0 = np.linspace(.16, TAU - .16, 37); a = a0 + g.uniform(0, TAU); q = np.array([0, .25, .55, .85, .965, 1.])[:, None]; rim = .085 * (r > .6) * np.clip((q - .93) / .07, 0, 1); rr = r * q * (1 + .018 * np.cos(a * 7)[None] + .012 * np.cos(a * 17 + 1)[None]); P = np.stack(np.broadcast_arrays(x + np.cos(a)[None] * rr, .025 + rim * r + .012 * np.cos(a * 11)[None] * q, z + np.sin(a)[None] * rr), -1); uv = np.stack([.5 + .485 * q * np.cos(a0)[None], .5 + .485 * q * np.sin(a0)[None]], -1); skin(n, "lilypad", P, 1.2, out=UP, uv=uv, tone=g.uniform(.75, 1.05), ao=np.broadcast_to(np.clip(.65 + .4 * q, .6, 1), (6, 37)))
        r > 1.1 and solid(n, (x, -.04, z), (r * 1.55, .14, r * 1.55))
    for i in range(big + small):
        for _ in range(60):
            r = g.uniform(1.2, 1.75) if i < big else g.uniform(.22, .55); a, d = g.uniform(0, TAU), R * np.sqrt(g.random()); x, z = np.cos(a) * d, np.sin(a) * d
            if all(np.hypot(x - q[0], z - q[1]) > (r + q[2]) * 1.02 for q in placed): placed.append((x, z, r)); pad(x, z, r); break
    for i in range(blooms):
        for _ in range(60):
            a, d = g.uniform(0, TAU), R * np.sqrt(g.random()); x, z = np.cos(a) * d, np.sin(a) * d
            if all(np.hypot(x - q[0], z - q[1]) > q[2] + .12 for q in placed): break
        h = g.uniform(.16, .55); s = g.uniform(.16, .27); placed.append((x, z, s)); rod(n, "leafy", (x, -.3, z), (x, h, z), .018, 6, .8); ring(n, "gold_f", (x, h + .04, z), [(.05 * s * 4, 0), (.055 * s * 4, .05), (0, .06)], 9, 1.)
        for lay, (m, op, L) in enumerate(((7, .35, .85), (9, .75, 1.), (10, 1.15, 1.02))):          # 꽃잎 세 겹
            for k in range(m):
                b = (k + .5 * (lay % 2)) / m * TAU + g.normal(0, .06); o, w = V(np.cos(b), 0, np.sin(b)), V(-np.sin(b), 0, np.cos(b)); t = np.linspace(0, 1, 6)[:, None]; an = op * (.65 + .5 * t); c = V(x, h, z) + (o * np.sin(an) + UP * np.cos(an) * .95) * (t * s * L * 1.25); wd = w * (s * .27 * np.sin(np.pi * (t * .86 + .10)) ** .8); P = np.stack([c - wd, c - (o * np.cos(an) - UP * np.sin(an)) * s * .05, c + wd], 1); both(n, "lotuspetal" if t is not None else "", P, .5, .98 - .10 * (2 - lay), .85)


def lotusbed_b(): lotusbed("lotusbed_b", 3481, 2, 26, 9, 4.2)


def beaverdam():
    """비버가 나뭇가지와 진흙으로 막은 둑. x를 따라 22m. 원점은 윗물의 물낯"""
    n = "beaverdam"; g = rng(3491); L = 11.; y = lambda u: 3.0 * (u / L) ** 2 * .35; P = np.stack([np.stack([np.full(9, u), .30 + y(u) * .0 + np.array([-2.2, -1.1, -.3, 0., .05, -.0, -.25, -.7, -1.3]) + .12 * fbm(np.full(9, u), np.arange(9) * .6, 4, 3), 2.4 * np.sin(u / L * 1.2) ** 2 * 1.2 + np.array([3.6, 2.2, 1.2, .5, 0, -.5, -1.0, -1.7, -2.6])], -1) for u in np.linspace(-L, L, 45)]); skin(n, "peat", P[:, ::-1], 1.2, out=UP, tone=.7)
    zc = lambda u: 2.4 * np.sin(u / L * 1.2) ** 2 * 1.2
    for i in range(640):
        u = g.uniform(-L, L); d = g.normal(.1, .95); z = zc(u) + d; h = .46 - .45 * max(abs(d - 0) - .4, 0) * (1.0 if d > 0 else 1.2) + g.uniform(-.06, .16); a = g.normal(0 if g.random() < .6 else 1.3, .5); e = V(np.cos(a), g.normal(0, .16), np.sin(a)) * g.uniform(.4, 1.3); r = g.uniform(.018, .065); c = V(u, h, z); put(n, "driftwood" if i % 3 else "deadwood", log(tuple(c - e), tuple(c + e), (r, r * .7), i % 90, sides=6)[0], tone=g.uniform(.5, 1))
    for k in range(11): solid(n, (-10 + k * 2., -.55, zc(-10 + k * 2.)), (2.1, 1.8, 2.4))


def beaverlodge():
    """비버의 집: 물 위로 솟은 가지 무더기. 원점은 물낯"""
    n = "beaverlodge"; g = rng(3495); ring(n, "peat", (0, 0, 0), [(3.1, -1.), (2.7, 0), (2.0, .75), (1.1, 1.3), (0, 1.5)], 18, .6)
    for i in range(330): a, f = g.uniform(0, TAU), g.random(); r = 2.95 * np.sqrt(f); c = V(np.cos(a) * r, 1.62 * (1 - (r / 3.1) ** 1.7), np.sin(a) * r); d = V(np.cos(a + g.normal(0, .6)), -.45 * r / 2, np.sin(a + g.normal(0, .6))); e = d / np.linalg.norm(d) * g.uniform(.4, 1.1); rr = g.uniform(.02, .06); put(n, "driftwood" if i % 3 else "deadwood", log(tuple(c - e), tuple(c + e), (rr, rr * .7), i % 90, sides=6)[0], tone=g.uniform(.5, 1))
    solid(n, (0, .2, 0), (4.2, 1.6, 4.2))


def gnawed():
    """비버가 갉아 낸 그루터기와 쓰러진 나무"""
    n = "gnawed"; g = rng(3497)
    for k, (x, z, r) in enumerate(((0, 0, .20), (1.9, 1.2, .14), (-1.6, 1.7, .16))): ring(n, "mossbark", (x, -.2, z), [(r * 1.25, 0), (r, .3), (r, .55)], 10, .8); ring(n, "heartwood", (x, .33, z), [(r, 0), (r * .2, .30), (0, .34)], 10, 1.1)
    put(n, "mossbark", log((.3, .35, .2), (6.2, .5, 2.6), (.19, .09), 3, sides=10)[0], tone=.8); put(n, "heartwood", log((.05, .42, .1), (.32, .36, .21), (.03, .18), 3, sides=10)[0], tone=1.1); [put(n, "deadwood", log((2.5 + k * .8, .45, 1.1 + k * .33), (3.0 + k * .8 + g.normal(0, .3), .9 + g.uniform(0, .6), 1.1 + k * .33 + g.normal(0, .9)), (.05, .015), k, sides=6)[0], tone=.8) for k in range(5)]; solid(n, (3.2, .4, 1.4), (6, .5, .5), -.38)


def eelweir():
    """장어를 잡는 바자울: 물살을 모으는 V자 울타리와 그 끝의 큰 통발. 물은 -z로 흘러든다. 원점은 물낯"""
    n = "eelweir"; g = rng(3501)
    for e in (-1, 1):
        a, b = V(e * 7.5, 0, 8.5), V(e * .65, 0, 0); m = 19
        for i in range(m + 1): p = a + (b - a) * i / m; put(n, "driftwood", log(tuple(p - UP * 2), tuple(p + UP * g.uniform(.45, .75)), .055, i, sides=7)[0], tone=g.uniform(.5, .9))
        for y in np.arange(-.6, .42, .085): line(n, "driftwood", [a + (b - a) * i / (2 * m) + UP * y + V(.07, 0, .07 * e) * (1 if (i // 2 + int(y * 12)) % 2 else -1) for i in range(0, 2 * m + 1)], .026, 4, g.uniform(.55, .9))
        solid(n, tuple((a + b) / 2), (np.linalg.norm(b - a), 1.6, .2), np.arctan2(-(b - a)[2], (b - a)[0]))
    eelbasket(n, (0, -.02, -.1), -np.pi / 2, 2.6); eelbasket(n, (.0, .12, -.1), -np.pi / 2, 2.3); walkway(n, [(-9.5, .5, 8.9), (-7.6, .5, 8.5), (-1.0, .5, .9), (1.0, .5, .9)], .42, 3502)


def fensnag():
    """물에 누운 이끼 낀 통나무와 솟은 가지: 큰잠자리가 앉는다"""
    n = "fensnag"; g = rng(3511); tube(n, "mossbark", [V(-4.5, -.5, .4), V(-2, .15, 0), V(1, .35, -.1), V(3.6, .05, .3)], (.34, .48, .42, .3), 3, 13, .85, True); tube(n, "deadwood", [V(-1, .3, 0), V(-.7, 1.5, .4), V(-.1, 2.6, .5), V(.2, 3.5, .2)], (.20, .15, .10, .05), 5, 9, .9); tube(n, "deadwood", [V(-.7, 1.5, .4), V(-1.7, 2.3, .9), V(-2.3, 2.6, 1.0)], (.10, .07, .03), 6, 7, .9); tube(n, "deadwood", [V(1.8, .4, 0), V(2.3, 1.4, -.6), V(3.1, 2.1, -.8)], (.14, .09, .04), 7, 7, .9)
    for k in range(60): u = g.uniform(-4, 3.4); a = g.uniform(.3, 2.8); p = V(u, .2 + .42 * np.sin(a), .40 * np.cos(a)); L = g.uniform(.1, .5); w = V(.05, 0, 0); t = np.linspace(0, 1, 3)[:, None]; c = p - UP * L * t; both(n, "moss", np.stack([c - w * (1 - t), c + w * (1 - t)], 1), .5, g.uniform(.5, .9), .8)
    solid(n, (-.3, .1, 0), (8, .8, .8))


def huskreed():
    """큰잠자리가 벗어 놓고 간 허물이 붙은 갈대"""
    n = "huskreed"; g = rng(3515)
    for k in range(5): x, z = g.normal(0, .35, 2); sheaf(n, (x, -1, z), (x + g.normal(0, .1), 2.8, z + g.normal(0, .1)), .035, k, 2, .8, 6)
    b = [V(0, 1.0 + i * .13, .16 + .03 * np.sin(i)) for i in range(10)]; tube(n, "husk", b, [.03, .05, .055, .055, .06, .06, .08, .11, .10, .07], 3, 9, 1.); put(n, "husk", turn(stone((.15, .13, .15), 3, sub=3), 0, (0, 2.27, .18)), tone=1.)
    for e in (-1, 1):
        for k in range(3): line(n, "husk", [(e * .06, 1.95 - k * .09, .2), (e * .24, 2.05 - k * .12, .28), (e * .14, 1.9 - k * .16, .03)], .012, 4, 1.)


def reedwreck(n="reedwreck", seed=3521, L=5.2):
    """갈대가 뚫고 자란 낡은 강배. 원점은 물낯"""
    g = rng(seed); u = np.linspace(-1, 1, 25); half = 1.35 * (1 - np.abs(u) ** 2.6) ** .75 + .04; keel = -.7 + .7 * np.abs(u) ** 3; rim = .55 + .5 * np.abs(u) ** 2; c, s = np.cos(.24), np.sin(.24); R = lambda p: np.stack([p[..., 0], p[..., 1] * c - p[..., 2] * s + .10 + .05 * p[..., 0], p[..., 1] * s + p[..., 2] * c], -1)
    for e in (-1, 1):
        for i in range(6):
            f0, f1 = i / 6, (i + .93) / 6; a = 0
            while a < 24:
                b = min(a + int(g.integers(4, 10)), 24)
                if g.random() > .05 + .22 * (i > 4) * (e > 0): w = lambda f: np.stack([u[a:b + 1] * L, keel[a:b + 1] + (rim - keel)[a:b + 1] * f ** 1.4, e * half[a:b + 1] * f ** .55], -1); both(n, "driftwood", R(np.stack([w(max(f0, .01)), w(f1)], 1)), 1.2, .6, .6)
                a = b
        for x in np.linspace(-.85, .85, 9): h, r, k = np.interp(x, u, half), np.interp(x, u, rim), np.interp(x, u, keel); f = np.linspace(.05, 1.12, 6); p = R(np.stack([np.full(6, x * L), k + (r - k) * f ** 1.4, e * (h - .07) * np.minimum(f, 1) ** .55], -1)); [put(n, "timber", beam(tuple(a_), tuple(b_), .09, .11, i % 5, wear=0), tone=.5) for i, (a_, b_) in enumerate(zip(p, p[1:]))]
    for x in (-2.6, -.4, 2.0): w = np.interp(x / L, u, half) * .95; put(n, "driftwood", beam(tuple(R(V(x, .35, -w))), tuple(R(V(x, .35, w))), .3, .05, 3), tone=.7)
    put(n, "driftwood", log(tuple(R(V(.9, -.5, 0))), tuple(R(V(1.3, 4.6, .5))), (.12, .07), 3, sides=9)[0], tone=.7)
    for k in range(6): x, z = g.uniform(-3.4, 3.4), g.uniform(-.7, .7); sheaf(n, (x, -1, z), (x + g.normal(0, .25), g.uniform(1.6, 2.6), z + g.normal(0, .25)), .05, k, 1, .8, 6)
    solid(n, (0, -.1, 0), (9, 1.0, 2.2))


def reedwreck_b(): reedwreck("reedwreck_b", 3531, 3.9)


def mudmound():
    """부글거리는 진흙 봉우리 몇"""
    n = "mudmound"; g = rng(3541)
    for k, (x, z, r, h) in enumerate(((0, 0, 1.5, .75), (2.3, 1.1, .9, .42), (-1.9, 1.7, 1.1, .5), (-.4, -2.2, .7, .3))): P = [(r * 1.7, -.15), (r * 1.15, .05), (r * .75, h * .55), (r * .42, h * .95), (r * .30, h), (r * .2, h * .86), (0, h * .80)]; ring(n, "mudwet", (x, 0, z), P, 22, .8); solid(n, (x, h * .3, z), (r * 1.3, h * .8, r * 1.3))


def mudpool(n="mudpool", seed=3543, R=7.5):
    """꺼지는 진흙 웅덩이: 번들거리는 낯과 가라앉는 테"""
    g = rng(seed); a = np.linspace(0, TAU, 49); q = np.array([0, .25, .5, .7, .85, .95, 1.06, 1.2])[:, None]; r = R * (1 + .16 * np.sin(a * 2 + seed) + .09 * np.sin(a * 5 + 1) + .04 * np.sin(a * 11))[None] * q; y = np.array([.10, .10, .09, .09, .08, .17, .14, -.45])[:, None] + .02 * np.sin(a * 7)[None] * (q > .9); P = np.stack(np.broadcast_arrays(np.cos(a)[None] * r, y, np.sin(a)[None] * r), -1); skin(n, "mudwet", P[:6], 2.2, out=UP, tone=.7); skin(n, "peat", P[4:], 1.4, out=UP, tone=.75)
    for k in range(16): b, d = g.uniform(0, TAU), R * .8 * np.sqrt(g.random()); s = g.uniform(.10, .34); ring(n, "mudwet", (np.cos(b) * d, .085, np.sin(b) * d), [(s * 1.35, 0), (s, .02), (s * .86, s * .34), (s * .5, s * .55), (0, s * .62)], 12, g.uniform(.8, 1.1))
    for k in range(3): b = g.uniform(0, TAU); c = V(np.cos(b), 0, np.sin(b)) * R * .5; put(n, "deadwood", log(tuple(c - UP * .3), tuple(c + V(g.normal(0, .5), g.uniform(.6, 1.3), g.normal(0, .5))), (.09, .03), k, sides=7)[0], tone=.6)


def mudpool_b(): mudpool("mudpool_b", 3549, 5.)


def sunkcart():
    """진흙에 반쯤 빠진 수레와 통"""
    n = "sunkcart"; g = rng(3545); R = lambda x, y, z: (x * .96 - y * .28, x * .28 + y * .96 - .25, z)
    for i in range(6): put(n, "driftwood", beam(R(-1.3, .55, -.6 + i * .24), R(1.3, .55, -.6 + i * .24), .22, .05, i), tone=g.uniform(.5, .8))
    for e in (-.66, .66): [put(n, "driftwood", beam(R(-1.3, y, e), R(1.3, y, e), .20, .05, 3), tone=.6) for y in (.72, .95)]; [put(n, "timber", beam(R(np.cos(k / 12 * TAU) * .62 + .2, .5 + np.sin(k / 12 * TAU) * .62, e * 1.25), R(np.cos((k + 1) / 12 * TAU) * .62 + .2, .5 + np.sin((k + 1) / 12 * TAU) * .62, e * 1.25), .08, .09, k, wear=0), tone=.5) for k in range(12)]; [rod(n, "timber", R(.2, .5, e * 1.25), R(np.cos(k / 8 * TAU) * .6 + .2, .5 + np.sin(k / 8 * TAU) * .6, e * 1.25), .028, 5, .5) for k in range(8)]; put(n, "timber", beam(R(-1.2, .5, e * .8), R(-3.0, .75, e * .6), .08, .09, 3), tone=.5)
    barrel(n, (1.9, -.2, 1.4), .33, .9, None, 4); solid(n, (0, .4, 0), (2.8, 1.0, 1.7))


def snakeden():
    """머리 셋의 굴: 언덕 밑을 파고든 바위 처마와 어두운 물굴, 둘레의 뼈. 앞(+z)이 웅덩이"""
    n = "snakeden"; g = rng(3551)
    th = np.linspace(-.04, np.pi + .04, 41)          # 굴을 감싼 바위 언덕: 굴 입구에서 부풀었다가 뒤로 낮아진다
    t = np.linspace(0, 1, 19); rx = np.interp(t, [0, .06, .2, .5, .8, 1], [3.7, 4.9, 7.2, 9.4, 8.6, 5.5]); ry = np.interp(t, [0, .06, .2, .5, .8, 1], [3.5, 4.8, 6.6, 6.9, 4.6, .6]); z = np.interp(t, [0, .06, .2, .5, .8, 1], [1.2, 1.5, .6, -4.5, -10.5, -15.])
    lump = fbm(th[None] * 2.6 + 3, t[:, None] * 5.2, 77, 5); step = np.round(lump * 3.2) / 3.2 * .55 + lump * .45; g_ = (.25 + .75 * np.clip(t * 6, 0, 1))[:, None]; rr = 1 + .42 * step * g_; P = np.stack([-np.cos(th)[None] * rx[:, None] * rr, np.sin(th)[None] * ry[:, None] * rr - .5, z[:, None] + 1.5 * fbm(th[None] * 3.1, t[:, None] * 3 + 9, 78, 4) * g_], -1); o = P - V(0, -1, -6); skin(n, "cliff", P, 3.2, out=o / np.linalg.norm(o, axis=-1)[..., None], tone=.9)
    q = np.linspace(0, 1, 8); R = lambda f: 3.7 - 1.0 * f; I = np.stack([np.stack([-np.cos(th) * R(f) * (1 + .12 * f * np.sin(th * 5 + f * 6)), np.sin(th) * R(f) * .95 - .5, np.full(41, 1.25 - 9. * f)], -1) for f in q]); skin(n, "cliff", I, 3.2, out=-(I - V(0, 1, 0)) * V(1, 1, 0) / 4, tone=.35, ao=np.broadcast_to(np.linspace(.9, .05, 8)[:, None], (8, 41)))
    x, y = np.meshgrid(np.linspace(-3, 3, 2), np.linspace(-3, 3, 2), indexing="ij"); skin(n, "dark", np.stack([x, y, 0 * x - 7.6], -1), 2, out=V(0, 0, 1), tone=.02)
    for i in range(7): a = np.pi * (i + .5) / 7; solid(n, (np.cos(a) * 6.3, np.sin(a) * 5.4 - .5, -4.5), (4.2, 3.0, 11.), 0) if 0 < i < 6 else solid(n, (np.cos(a) * 6.3, .6, -4.5), (4.6, 5., 11.), 0)
    solid(n, (0, 1.5, -10.), (13, 6, 5))
    for k in range(26):          # 둘레에 굴러 떨어진 바위
        a = g.choice([g.uniform(-.5, .25), g.uniform(np.pi - .25, np.pi + .5)]) if k < 14 else g.uniform(0, np.pi); r = g.uniform(8.5, 12.5); p = V(np.cos(a) * r, g.uniform(-.8, .3), -np.sin(a) * r * 1.2 + 1); s = g.uniform(.8, 2.6); put(n, "mossy" if k % 2 else "cliff", turn(stone((s * 1.5, s * 1.1, s * 1.2), k, sub=3), g.uniform(0, 6), tuple(p)), tone=g.uniform(.6, .95)); solid(n, tuple(p), (s * 1.3, s * .8, s), g.uniform(0, 3))
    for k in range(34):          # 입구에 늘어진 이끼와 뿌리
        a = g.uniform(.25, np.pi - .25); p = V(-np.cos(a) * 3.75, np.sin(a) * 3.5 - .45, 1.35); L = g.uniform(.4, 1.7) * np.sin(a); w = V(.07, 0, 0); u = np.linspace(0, 1, 4)[:, None]; c = p - UP * L * u; both(n, "moss", np.stack([c - w * (1 - u * .7), c + w * (1 - u * .7)], 1), .5, g.uniform(.5, .9), .8)
    for k in range(13):          # 큰 짐승의 갈비뼈
        s0 = V(7.5, .1, 4.5); z = k * .42; h = 1.5 * np.sin((k + 2) / 16 * np.pi); [line(n, "bone", [s0 + V(e * .1, h * .15, z), s0 + V(e * h * .75, h * .55, z), s0 + V(e * h * .55, h * 1.05, z + .1)], .045, 6, .9) for e in (-1, 1)]; put(n, "bone", turn(stone((.25, .2, .32), k, sub=2), 0, tuple(s0 + V(0, .1, z))), tone=.9)
    for k in range(18): a = V(g.uniform(-9, 9), .1, g.uniform(3, 9)); e = V(g.normal(), .1, g.normal()) * .35; line(n, "bone", [a - e, a + e], .035, 6, .85)


WILDS_ = [heronry_a, heronry_b, heronry_c, egretstand, mistring, crookwillow, leanbell, drownedchapel, fallenbell, lotusbed, lotusbed_b, beaverdam, beaverlodge, gnawed, eelweir, fensnag, huskreed, reedwreck, reedwreck_b, mudmound, mudpool, mudpool_b, sunkcart, snakeden]
