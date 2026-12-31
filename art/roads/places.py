"""길가에 숨은 곳 열둘(0.1.63). 짓는 법은 ../wilds/places.py와 같다. 원점은 땅, 앞은 +z.

/root/bv/bin/python art/roads/places.py [조각 ...]   -> game/roads/models/hidden.glb (조각을 적으면 /tmp/hidden_some.glb)
조각: colossus 쓰러진 황제의 석상(statue.py가 만든 머리와 손), starfall 별돌이 떨어진 구덩이, barrowsword 이름 없는 기사의 무덤, hollowlog 속이 빈 큰 통나무, coldcamp 버려진 야영지, wreck 뭍에 올라온 배,
     hermitage 바위 밑의 은둔자의 자리, hunterstand 사냥꾼의 망대, fairyring 버섯이 둥글게 난 자리, drywell 마른 우물, brokenwain 길가에 부서진 마차, greatribs 아주 큰 짐승의 뼈
재질 가운데 cap(버섯 갓)과 glint(스스로 빛나는 푸른 돌)만 새것이다.
"""
import os
import sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../wilds"))
from north_places import *              # noqa: F403,E402
import north_places as N_              # noqa: E402
from north_places import crag as _crag  # noqa: E402
from places import thatch, planked, boards, bar, Side, block as cut          # noqa: E402,F401
bone = M.bone
_stone = N_.stone


def crag(size, seed, yaw, at, sub=4):
    """north_places의 바위를 더 성기게. 길가의 것은 가까이서만 본다"""
    N_.stone = lambda z, k, sub=sub, _s=sub: _stone(z, k, sub=_s if max(z) > .6 else 2)
    try:
        return _crag(size, seed, yaw, at)
    finally:
        N_.stone = _stone

STATUE = os.environ.get("STATUE", "/root/build/statue.npz")


def spin(ax, ay, az):
    c, s = np.cos, np.sin
    X = np.array([[1, 0, 0], [0, c(ax), -s(ax)], [0, s(ax), c(ax)]]); Y = np.array([[c(ay), 0, s(ay)], [0, 1, 0], [-s(ay), 0, c(ay)]]); Z = np.array([[c(az), -s(az), 0], [s(az), c(az), 0], [0, 0, 1]])
    return Y @ X @ Z


def boxed(v, t, n, size):
    """면마다 가장 마주 보는 쪽에서 그림을 비춘다"""
    f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); k = np.abs(f).argmax(1); key = t * 3 + k[:, None]
    u, i = np.unique(key, return_inverse=True); q, a = u // 3, u % 3; p = v[q]
    uv = np.where((a == 0)[:, None], p[:, [2, 1]], np.where((a == 1)[:, None], p[:, [0, 2]], p[:, [0, 1]])) / size
    return p, i.reshape(-1, 3), uv, n[q]


def carved(piece, name, R, at, tone=.95, size=2.6, surface="menhir"):
    d = np.load(STATUE); v = d[name + "_v"].astype(float) @ R.T + np.array(at); n = d[name + "_n"] @ R.T; t = d[name + "_t"]
    c = v.mean(0); shade = np.clip(.62 + .38 * n[:, 1], .4, 1) * np.clip(.55 + v[:, 1] * .4, .5, 1)
    hollow = np.clip(1 - 9 * np.maximum(-curve(v, t, n), 0), .35, 1)
    p, t, uv, n2 = boxed(v, t, n, size); i = np.unique(d[name + "_t"] * 0)          # noqa: F841
    from scipy.spatial import cKDTree
    s = (shade * hollow)[cKDTree(v).query(p)[1]]
    put(piece, surface, (p, H.fix(p, t, n2), uv, n2, s), tone=tone)
    return c


def curve(v, t, n):
    """오목한 곳은 음수: 이웃의 한가운데가 겉보다 바깥에 있다"""
    m = np.zeros_like(v); k = np.zeros(len(v))
    for a, b in ((0, 1), (1, 2), (2, 0)):
        for i, j in ((a, b), (b, a)):
            np.add.at(m, t[:, i], v[t[:, j]]); np.add.at(k, t[:, i], 1)
    return -((m / np.maximum(k, 1)[:, None] - v) * n).sum(1)


def tuft(piece, x, z, g, n=9, h=.5, y=0.0):
    for i in range(n):
        a, l = g.uniform(0, TAU), h * g.uniform(.6, 1.2); w = .012; r = g.uniform(.05, .22)
        p0 = np.array([x + np.cos(a) * r * .5, y - .03, z + np.sin(a) * r * .5]); p1 = p0 + [np.cos(a) * l * .35, l, np.sin(a) * l * .35]; s = np.array([-np.sin(a), 0, np.cos(a)]) * w
        skin(piece, "straw", np.array([[p0 - s, p0 + s], [(p0 + p1) / 2 + [0, l * .1, 0] - s, (p0 + p1) / 2 + [0, l * .1, 0] + s], [p1 - s * .2, p1 + s * .2]]), .5, out=np.array([np.cos(a), .4, np.sin(a)]), tone=g.uniform(.5, .9))


def colossus():
    """쓰러진 석상: 땅에 반쯤 묻힌 머리, 하늘을 받치듯 솟은 손, 흩어진 몸통의 돌"""
    g = np.random.default_rng(501)
    R = spin(-.42, .30, .34)
    LOW = -1.15
    carved("colossus", "head", R, (0, LOW, 0))
    for i in range(16):                 # 돌에 새긴 관: 머리를 두른 띠와 뾰족한 끝. 셋은 부러졌다
        q = i / 16 * TAU; rx, rz = 2.02, 2.42; c = np.array([np.sin(q) * rx, 4.02, .10 + np.cos(q) * rz]); yaw = np.arctan2(np.sin(q) * rz, np.cos(q) * rx)
        if i in (9, 10, 11):
            continue
        v, t, uv, n, s = turn(cut((.86, .52, .34), 520 + i, sub=2), yaw, c); put("colossus", "rock", (v @ R.T + [0, LOW, 0], t, uv, n @ R.T, s), tone=g.uniform(.75, 1))
        if i % 2 == 0 and i not in (2, 12):
            h = .95 if i else 1.3; tip = np.array([[-.3, 0, -.12], [.3, 0, -.12], [.3, 0, .12], [-.3, 0, .12], [0, h, 0]]); f = np.array([(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)])
            p = tip[f].reshape(-1, 3); nn = np.repeat(np.cross(tip[f][:, 1] - tip[f][:, 0], tip[f][:, 2] - tip[f][:, 0]), 3, 0); nn /= np.linalg.norm(nn, axis=1, keepdims=True); nn *= np.sign((nn * (p - [0, h / 3, 0])).sum(1, keepdims=True)); tt = np.arange(12).reshape(-1, 3)
            v, t, uv, n, s = turn((p, H.fix(p, tt, nn), p[:, [0, 1]] / 2, nn, np.ones(12)), yaw, c + [0, .22, 0]); put("colossus", "rock", (v @ R.T + [0, LOW, 0], t, uv, n @ R.T, s), tone=.9)
    solid("colossus", (0, .9, -.4), (3.6, 3.6, 4.2), .3); solid("colossus", (-.3, 2.5, -1.2), (3.0, 2.4, 3.0), .3)
    carved("colossus", "hand", spin(-.10, 2.5, -.16), (6.4, -1.5, 2.6)); solid("colossus", (6.4, .9, 2.6), (1.4, 4.6, 1.5), .4)
    for x, z, s, k in ((-5.2, -2.6, (3.4, 2.3, 2.6), 1), (-7.6, 1.2, (2.2, 1.6, 1.9), 2), (3.6, -4.8, (4.2, 2.6, 2.8), 3), (9.6, -2.0, (2.0, 1.3, 1.6), 4), (-3.6, 4.4, (1.5, .9, 1.2), 5)):      # 몸통이던 돌
        v = turn(crag(s, 530 + k, 0, (0, 0, 0)), k * 1.3, (x, s[1] * .18, z)); put("colossus", "menhir", v, tone=g.uniform(.7, .95)); solid("colossus", (x, s[1] * .2, z), (s[0] * .85, s[1] * .9, s[2] * .85), k * 1.3)
    for k in range(3):                 # 옷자락의 주름이 남은 토막
        for j in range(7):
            put("colossus", "menhir", turn(cut((.42, 1.5 - .2 * k, 2.4 - .3 * k), 560 + k * 9 + j, sub=2), .5 + k, (-5.0 + j * .40 * np.cos(.5 + k) - k * 1.2, .30 + .10 * (j % 2), 3.4 - j * .40 * np.sin(.5 + k) - k * 5.2)), tone=.65 + .25 * (j % 2))
        solid("colossus", (-3.9 - k * 1.2, .3, 3.0 - k * 5.2), (2.4, 1.4, 2.2), .5 + k)
    put("colossus", "slab", turn(cut((3.0, .5, 1.5), 590, sub=3), -.25, (1.6, .12, 5.4)), tone=.95); solid("colossus", (1.6, .1, 5.4), (3.0, .5, 1.5), -.25)      # 이름이 지워진 받침돌
    for i in range(11):
        x = -1.1 + i * .22; put("colossus", "dark", beam((1.6 + x * .97, .38, 5.4 + x * .25 - .2), (1.6 + x * .97, .38, 5.4 + x * .25 + (.1 if i % 3 else .25)), .035, .012, i, wear=0), tone=.25)
    for i in range(26):
        q, r = g.uniform(0, TAU), g.uniform(4, 10); tuft("colossus", np.cos(q) * r, np.sin(q) * r, g, 7, .6)


def starfall():
    """별돌이 떨어진 구덩이: 둘레로 밀려 올라간 흙과 갈라진 바위, 가운데의 푸른 돌"""
    g = np.random.default_rng(502); n = 48
    a, r = np.meshgrid(np.linspace(0, TAU, n + 1), np.linspace(0, 1, 13), indexing="ij"); rr = r * 6.6
    lip = 1 + .10 * np.sin(a * 3 + 1) + .06 * np.sin(a * 7)
    y = -.10 + .95 * np.exp(-((rr - 4.3 * lip) / 1.05) ** 2) - .0 * r; y = np.where(rr < 4.3, y * np.clip((rr / (4.3 * lip)), 0, 1) ** 2 + .06, y - .28 * np.clip((rr - 5.2) / 1.4, 0, 1))
    y += .10 * fbm(np.cos(a) * rr * .9, np.sin(a) * rr * .9, 5, 3) * np.clip(rr, 0, 1)
    skin("starfall", "ash", np.stack([np.cos(a) * rr, y, np.sin(a) * rr], -1), 1.6, out=UP, ao=np.clip(.45 + .13 * rr, .3, 1), tone=.95)
    put("starfall", "iron", crag((1.5, 1.15, 1.25), 5, .4, (0, .38, 0)), tone=1); solid("starfall", (0, .4, 0), (1.2, 1.1, 1.0))
    for i in range(9):                  # 돌 틈의 푸른 결정
        q = i / 9 * TAU + g.uniform(-.2, .2); u = np.array([np.cos(q) * g.uniform(.5, .9), g.uniform(.5, 1.0), np.sin(q) * g.uniform(.5, .9)]); u /= np.linalg.norm(u); p = np.array([0, .36, 0]) + u * [.55, .42, .48]; l = g.uniform(.22, .55)
        put("starfall", "glint", log(tuple(p), tuple(p + u * l), g.uniform(.04, .085), i, sides=6)[0], tone=g.uniform(.6, 1)); put("starfall", "glint", log(tuple(p + u * l * .98), tuple(p + u * l * 1.25), .018, i, sides=6)[0], tone=1)
    for i in range(24):
        q, d = g.uniform(0, TAU), g.uniform(3.4, 6.8); s = g.uniform(.25, .95); put("starfall", "rock", crag((s * 1.4, s * g.uniform(.6, 1.2), s), 40 + i, g.uniform(0, 3), (np.cos(q) * d, .15 * s + (.5 if 3.7 < d < 5 else 0), np.sin(q) * d)), tone=g.uniform(.35, .8))
        if s > .7:
            solid("starfall", (np.cos(q) * d, .4, np.sin(q) * d), (s, s * .9, s * .8))
    for i in range(7):                  # 그을려 바깥으로 쓰러진 나무
        q = i / 7 * TAU + g.uniform(-.25, .25); d = g.uniform(6.8, 8.0); l = g.uniform(3.0, 5.4); p = np.array([np.cos(q) * d, .28, np.sin(q) * d]); e = p + np.array([np.cos(q) * l, g.uniform(-.05, .15), np.sin(q) * l])
        put("starfall", "ash", log(tuple(p), tuple(e), g.uniform(.13, .22), i, sides=9)[0], tone=.65)
        for k in range(4):
            f = .35 + k * .17; b = p + (e - p) * f; w = np.array([-np.sin(q), .5, np.cos(q)]) * (1 if k % 2 else -1); w[1] = .6; put("starfall", "ash", log(tuple(b), tuple(b + w * g.uniform(.5, 1.1) + [np.cos(q) * .4, 0, np.sin(q) * .4]), .04, k, sides=6)[0], tone=.6)
        solid("starfall", tuple((p + e) / 2), (l, .5, .4), -q)


def barrowsword():
    """이름 없는 기사의 무덤: 돌무더기에 꽂힌 칼과 걸린 투구, 시든 화환"""
    g = np.random.default_rng(503)
    for i in range(46):
        q, r = g.uniform(0, TAU), np.sqrt(g.random()); x, z = np.cos(q) * r * .75, np.sin(q) * r * 1.35; s = g.uniform(.24, .44); h = .52 * (1 - r ** 2)
        put("barrowsword", "rock", crag((s * 1.4, s * .75, s), 70 + i, g.uniform(0, 3), (x, h * g.uniform(.5, 1), z)), tone=g.uniform(.32, .62))
    solid("barrowsword", (0, .22, 0), (1.5, .6, 2.6))
    put("barrowsword", "menhir", turn(stone((.95, 1.9, .34), 3, sub=4), .05, (0, .70, -1.75)), tone=.68); solid("barrowsword", (0, .7, -1.75), (.9, 1.7, .35))
    put("barrowsword", "iron", beam((0, .30, -.15), (.05, 1.42, -.22), .062, .012, 3, up=(0, 0, 1.), wear=0), tone=2.4)
    put("barrowsword", "rust", beam((-.18, 1.42, -.22), (.27, 1.44, -.22), .045, .035, 4, wear=0), tone=.7); put("barrowsword", "bark", log((.05, 1.44, -.22), (.057, 1.62, -.232), .020, 3, sides=8)[0], tone=.6); put("barrowsword", "rust", turn(stone((.08, .07, .08), 3, sub=2), 0, (.058, 1.65, -.234)), tone=1.2)
    a, k = np.meshgrid(np.linspace(0, TAU, 21), np.linspace(0, 1, 9), indexing="ij"); rr = .135 * np.sqrt(np.clip(1 - np.clip(k - .35, 0, 1) ** 2 / .43, 0, 1)); c = np.array([.42, .42, .35])      # 투구
    P = np.stack([np.cos(a) * rr, k * .29, np.sin(a) * rr * 1.18], -1) @ spin(.5, .7, .35).T + c
    skin("barrowsword", "iron", P, .4, out=P - (c + [0, .1, 0]), tone=1.9)
    M_ = spin(.5, .7, .35)
    for y0, r0, w0 in ((.0, .137, .030), (.135, .139, .022)):          # 가장자리와 눈구멍 위의 쇠띠
        q = np.linspace(0, TAU, 17); C = np.stack([np.cos(q) * r0, np.full(17, y0 + .012), np.sin(q) * r0 * 1.18], -1) @ M_.T + c
        for i in range(16):
            put("barrowsword", "rust", log(tuple(C[i]), tuple(C[i + 1]), w0 * .42, i, sides=6, ends=False)[0], tone=1.3)
    for sx in (-1, 1):
        put("barrowsword", "dark", log(tuple(np.array([sx * .022, .105, .157]) @ M_.T + c), tuple(np.array([sx * .088, .105, .128]) @ M_.T + c), .010, 1, sides=6)[0], tone=.2)
    put("barrowsword", "rust", log(tuple(np.array([0, .0, .166]) @ M_.T + c), tuple(np.array([0, .26, .09]) @ M_.T + c), .012, 1, sides=6)[0], tone=1.3)
    for i in range(16):                 # 화환
        q = i / 16 * TAU; p = np.array([np.cos(q) * .24, .92 + np.sin(q) * .24, -1.55]); put("barrowsword", "leafy" if i % 4 else "flower", turn(stone((.10, .07, .06), i, sub=1), q, tuple(p)), tone=g.uniform(.4, .8))
    for x, z in ((-1.0, .9), (1.05, -.7), (-.95, -1.5), (.9, 1.5)):
        tuft("barrowsword", x, z, g, 10, .5)


def hollowlog():
    """속이 빈 큰 통나무. x를 따라 누웠고 앞(+z)에 구멍이 났다"""
    g = np.random.default_rng(504); n, m = 27, 23
    f, k = np.meshgrid(np.linspace(0, 1, n), np.linspace(-1, 1, m), indexing="ij"); gap = smooth(.62, .50, np.abs(k - .02)); start = -.26 + gap * 1.20; a = start + (TAU - .28 - start) * f; x = k * 3.6; R = .98 + .10 * fbm(a * 2, k * 4, 5, 3) + .16 * np.clip(np.abs(k) - .8, 0, 1)
    rag = .22 * np.sin(k * 9) + .14 * np.sin(k * 23); a2 = a + rag * .45 * gap * smooth(.12, 0, f)
    for o, rr, tone, mat in ((1, R, .85, "bark"), (-1, R - .15, .34, "bark")):
        P = np.stack([x, .78 + np.sin(a2) * rr * .92, np.cos(a2) * rr], -1); skin("hollowlog", mat, P, 1.4, out=o * np.stack([a * 0, np.sin(a2), np.cos(a2)], -1), tone=tone, ao=np.clip(.6 + .4 * np.sin(a2), .35, 1) if o > 0 else None)
    for e in (-1, 1):                   # 부러진 끝
        P = np.stack([np.stack([e * (3.6 + (0 if j else .0) + .0 * a[:, 0]), .78 + np.sin(a2[:, 0]) * (R[:, 0 if e < 0 else -1] - .15 * j) * .92, np.cos(a2[:, 0]) * (R[:, 0 if e < 0 else -1] - .15 * j)], -1) for j in (0, 1)], 1); skin("hollowlog", "timber", P, .6, out=np.array([e, 0, 0.]), tone=1)
    for i, (x0, q, l) in enumerate(((-2.3, 1.9, .55), (.9, 1.5, 1.5), (2.6, 2.3, .8))):          # 부러진 가지. 끝으로 갈수록 가늘고 휜다
        p = np.array([x0, .78 + np.sin(q) * .86, np.cos(q) * .9]); w = np.array([.25, np.sin(q), np.cos(q)]); r = .15
        for k in range(5):
            e = p + w * l / 5; put("hollowlog", "bark", log(tuple(p), tuple(e), r, i * 5 + k, sides=8)[0], tone=.7); p, r, w = e - w * .02, r * .80, w + g.normal(0, .16, 3)
        put("hollowlog", "timber", turn(stone((r * 2.2, r * 1.6, r * 2.2), i, sub=1), 0, tuple(p)), tone=1)
    for i in range(12):                 # 이끼와 버섯
        q, x0 = g.uniform(.7, 2.0), g.uniform(-3.2, 3.2); put("hollowlog", "leafy", turn(stone((g.uniform(.3, .8), .10, g.uniform(.2, .4)), i, sub=2), 0, (x0, .78 + np.sin(q) * .95, np.cos(q) * .95)), tone=g.uniform(.35, .7))
    skin("hollowlog", "straw", np.array([[(-1.7, .10, -.55), (-1.7, .10, .75)], [(1.5, .10, -.55), (1.5, .10, .75)]], float), .9, out=UP, tone=.6)
    put("hollowlog", "canvas", turn(stone((.55, .26, .34), 6, sub=3), .3, (-1.35, .24, -.15)), tone=.6)
    solid("hollowlog", (0, 1.55, -.15), (7.0, .35, 1.2)); solid("hollowlog", (0, .8, -.90), (7.0, 1.6, .25)); solid("hollowlog", (-2.75, .8, .3), (1.7, 1.6, 1.5)); solid("hollowlog", (2.75, .8, .3), (1.7, 1.6, 1.5))


def coldcamp():
    """버려진 야영지: 주저앉은 천막, 식은 모닥불과 냄비, 넘어진 의자"""
    g = np.random.default_rng(505)
    for s in (-1, 1):
        u, w = np.meshgrid(np.linspace(-1.6, 1.6, 17), np.linspace(0, 1, 11), indexing="ij"); top = np.interp(u, [-1.6, .3, 1.6], [1.85, 1.35, .28]); P = np.stack([u, top * (1 - w) - .12 * np.sin(w * np.pi) + .04 * np.sin(u * 9 + w * 5), -1.6 + s * (.1 + 1.35 * w)], -1)
        for o in (1, -1):
            skin("coldcamp", "canvas", P - [0, .02 * (o < 0), 0], 1.2, out=np.array([0, .7 * o, s * .7 * o]), tone=.62 if o > 0 else .3)
    put("coldcamp", "bark", log((-1.65, -.2, -1.6), (-1.62, 2.0, -1.6), .05, 1, sides=7)[0], tone=.7); put("coldcamp", "bark", log((1.2, .10, -1.9), (2.6, .14, -.7), .045, 2, sides=7)[0], tone=.7)
    for i in range(11):
        q = i / 11 * TAU; put("coldcamp", "rock", crag((.34, .24, .28), 90 + i, q, (np.cos(q) * .62, .07, 1.4 + np.sin(q) * .62)), tone=g.uniform(.3, .7))
    skin("coldcamp", "ash", np.stack([np.cos(np.linspace(0, TAU, 17))[:, None] * np.array([[0, .55]]), np.full((17, 2), .04), 1.4 + np.sin(np.linspace(0, TAU, 17))[:, None] * np.array([[0, .55]])], -1), .6, out=UP, tone=.7)
    for i in range(5):
        q = i * 1.3; put("coldcamp", "ash", log((np.cos(q) * .05, .10, 1.4 + np.sin(q) * .05), (np.cos(q) * .5, .07, 1.4 + np.sin(q) * .5), .045, i, sides=7)[0], tone=.5)
    ring("coldcamp", "iron", (1.35, .02, 1.75), [(0, .0), (.17, .0), (.22, .10), (.21, .24), (.23, .26), (.20, .25), (.20, .10), (0, .04)], 18, 1)
    put("coldcamp", "driftwood", log((-1.5, .20, .9), (-1.0, .22, 2.5), .19, 4, sides=10)[0], tone=.8); solid("coldcamp", (-1.25, .2, 1.7), (.45, .5, 1.7), -.3)
    put("coldcamp", "canvas", turn(stone((.95, .22, .42), 6, sub=3), .8, (.35, .10, -.35)), tone=.45); solid("coldcamp", (-.6, .6, -1.6), (2.0, 1.4, 1.9))
    for i in range(3):                  # 땅에 박힌 화살
        x, z = g.uniform(-1.4, 1.4), g.uniform(-.2, 2.8); put("coldcamp", "plank", log((x, -.05, z), (x + .22, .62, z - .12), .008, i, sides=5)[0], tone=.8); put("coldcamp", "canvas", beam((x + .18, .50, z - .10), (x + .22, .63, z - .12), .05, .004, i, wear=0), tone=.9)


def wreck():
    """뭍에 올라온 부서진 배. 뱃머리는 +x, 옆으로 기울었다"""
    g = np.random.default_rng(506); R = spin(.42, 0, .05); L = 3.4
    k, a = np.meshgrid(np.linspace(-1, 1, 25), np.linspace(-1.25, 1.25, 15), indexing="ij"); W = 1.05 * np.clip(1 - np.abs(k) ** 2.6, .03, 1) ** .6; D = .95 * np.clip(1 - .35 * np.abs(k) ** 3, 0, 1); rise = .55 * np.clip(np.abs(k) - .55, 0, 1) ** 1.5 * 2
    P = np.stack([k * L, D * (1 - np.cos(a)) * .92 + rise, np.sin(a) * W], -1); hole = (np.abs(k - .25) < .19) & (a > .1) & (a < .95)
    for i in range(14):                 # 널 한 줄씩. 뚫린 자리는 비운다
        for lo, hi in ((0, 25),) if not hole[:, i].any() else ((0, np.argmax(hole[:, i]) + 1 + i % 2), (25 - np.argmax(hole[::-1, i]) - 1 - i % 2, 25)):
            Q = P[lo:hi, i:i + 2].copy(); Q[:, 0] += (P[lo:hi, i] - P[lo:hi, i + 1]) * .06
            for o in (1, -1):
                out = np.stack([Q[..., 0] * 0, Q[..., 1] - 1.0, Q[..., 2]], -1) * o; skin("wreck", "driftwood", (Q - .03 * (o < 0) * np.sign(out) * .5) @ R.T, 1.1, out=out @ R.T, tone=g.uniform(.6, 1) if o > 0 else .45)
    for x in np.linspace(-2.7, 2.7, 8):  # 갈비
        i = int((x / L + 1) / 2 * 24); q = P[i] @ R.T
        for j in range(0, 14, 2):
            put("wreck", "timber", log(tuple(q[j] * [1, 1, .94] + [0, .03, 0]), tuple(q[j + 2] * [1, 1, .94] + [0, .03, 0]), .045, j, sides=6)[0], tone=.7)
    put("wreck", "timber", log(tuple(np.array([.4, .1, 0]) @ R.T), tuple(np.array([.9, 2.5, .3]) @ R.T), .085, 3, sides=9)[0], tone=.75); put("wreck", "timber", log((1.4, .12, 2.4), (4.4, .10, 1.5), .07, 5, sides=9)[0], tone=.75)
    u, w = np.meshgrid(np.linspace(0, 1, 13), np.linspace(0, 1, 9), indexing="ij"); C = np.stack([1.6 + 2.4 * u, .16 + .10 * np.sin(u * 8 + w * 5) + .06 * np.sin(w * 13), 2.3 - .8 * u + 1.4 * w * (1 - .3 * u)], -1); skin("wreck", "canvas", C, 1.2, out=UP, tone=.7)
    barrel("wreck", (-2.6, .30, 2.0), .32, .85, 0, 2); put("wreck", "plank", turn(cut((.75, .45, .5), 4), .6, (-1.3, .2, 2.3)), tone=.7)
    solid("wreck", (0, .55, -.2), (5.8, 1.2, 1.7)); solid("wreck", (-2.6, .3, 2.0), (.85, .6, .6))


def hermitage():
    """바위 처마 밑의 은둔자의 자리. 앞은 +z"""
    g = np.random.default_rng(507)
    for x, y, z, s, k in ((-3.3, 1.2, -1.0, (3.0, 4.2, 4.6), 1), (3.4, 1.0, -1.2, (3.2, 3.8, 4.4), 2), (0, 3.25, -1.1, (8.4, 2.3, 5.0), 3), (-2.0, 1.2, -4.1, (6.4, 5.4, 3.0), 4), (2.2, 1.2, -4.3, (6.2, 5.2, 3.0), 8), (5.4, .3, 1.5, (1.7, 1.4, 1.5), 5), (-5.0, .3, 1.7, (1.5, 1.2, 1.7), 6), (1.4, 4.6, -2.2, (4.2, 2.0, 3.4), 7)):
        put("hermitage", "rock", crag(s, 740 + k, k * .4, (x, y, z)), tone=g.uniform(.44, .62)); solid("hermitage", (x, y, z), (s[0] * .8, s[1] * .84, s[2] * .78), k * .4 if k in (5, 6, 7) else 0)
    put("hermitage", "straw", turn(stone((1.9, .34, .95), 8, sub=3), 0, (-.75, .13, -2.2)), tone=.8); put("hermitage", "canvas", turn(stone((1.35, .20, .85), 9, sub=3), .05, (-.5, .28, -2.2)), tone=.55)
    for y in (.75, 1.25):               # 바위에 걸친 선반과 책, 병
        put("hermitage", "plank", beam((.35, y, -2.75), (1.9, y, -2.75), .30, .04, 3), tone=.8)
        for i in range(8):
            h = g.uniform(.16, .28); x = .45 + i * .17
            if g.random() < .75:
                put("hermitage", ["timber", "painted", "flower", "canvas"][i % 4], turn(cut((.05 + .05 * g.random(), h, .19), i), 0, (x, y + .02 + h / 2, -2.75)), tone=.6)
    put("hermitage", "plank", turn(cut((.85, .06, .55), 5), .1, (1.35, .62, -1.1)), tone=.85); put("hermitage", "driftwood", log((1.35, 0, -1.1), (1.35, .6, -1.1), .16, 4, sides=10)[0], tone=.7); solid("hermitage", (1.35, .35, -1.1), (.8, .7, .5))
    put("hermitage", "canvas", turn(cut((.34, .035, .25), 7), .25, (1.30, .665, -1.08)), tone=1.1); ring("hermitage", "cheese", (1.62, .65, -1.2), [(0, 0), (.028, 0), (.026, .10), (0, .11)], 10, .9)
    for i in range(9):
        q = i / 9 * TAU; put("hermitage", "rock", crag((.3, .2, .24), 760 + i, q, (-.6 + np.cos(q) * .5, .08, .1 + np.sin(q) * .5)), tone=.45)
    for i in range(60):                 # 날을 세어 벽에 그은 금
        c, r = i // 5 % 6, i // 30; j = i % 5; x = -1.55 + c * .24 + j * .035; y = 1.55 - r * .3
        put("hermitage", "canvas", beam((x, y, -2.93), (x + .01, y + .2, -2.92), .010, .02, i, wear=0) if j < 4 else beam((x - .16, y + .04, -2.91), (x, y + .16, -2.91), .010, .02, i, wear=0), tone=.9)


def hunterstand():
    """나무 다리 넷 위의 망대와 사다리. 오르는 곳은 +z"""
    g = np.random.default_rng(508); T = 3.3
    for sx in (-1, 1):
        for sz in (-1, 1):
            put("hunterstand", "bark", log((sx * 1.35, -.4, sz * 1.25), (sx * .95, T + 1.05, sz * .85), .09, sx + sz, sides=9)[0], tone=.8); solid("hunterstand", (sx * 1.15, T / 2, sz * 1.05), (.25, T, .25))
    for s in (-1, 1):
        put("hunterstand", "bark", log((-1.3, .5, s * 1.2), (1.05, 2.6, s * .95), .05, 3, sides=7)[0], tone=.7); put("hunterstand", "bark", log((s * 1.3, .5, 1.2), (s * 1.05, 2.6, -.95), .05, 4, sides=7)[0], tone=.7)
        put("hunterstand", "bark", log((-1.25, T - .08, s * .95), (1.25, T - .08, s * .95), .07, 5, sides=8)[0], tone=.8)
    for i in range(10):
        put("hunterstand", "plank", beam((-1.25, T + .02, -1.1 + i * .245), (1.25, T + .02, -1.1 + i * .245), .22, .045, i), tone=g.uniform(.6, 1))
    for y in (.45, .9):
        for a, b in (((-1.0, -.9), (1.0, -.9)), ((-1.0, -.9), (-1.0, .9)), ((1.0, -.9), (1.0, .9))):
            put("hunterstand", "bark", log((a[0], T + y, a[1]), (b[0], T + y, b[1]), .035, 6, sides=7)[0], tone=.8)
    for i in range(26):                 # 잎이 마른 가지로 가렸다
        x = g.uniform(-1.0, 1.0); p = np.array([x, T + g.uniform(.0, .3), -.95]); put("hunterstand", "leafy", log(tuple(p), tuple(p + [g.uniform(-.3, .3), g.uniform(.5, .9), g.uniform(-.2, 0)]), .02, i, sides=5)[0], tone=g.uniform(.5, .9))
    for s in (-1, 1):
        put("hunterstand", "bark", log((s * .27, -.2, 2.35), (s * .24, T + .5, 1.12), .045, 7, sides=7)[0], tone=.85)
    for i in range(10):
        f = (i + .5) / 10; put("hunterstand", "bark", log((-.27, f * (T + .2), 2.28 - 1.12 * f), (.27, f * (T + .2), 2.28 - 1.12 * f), .026, i, sides=6)[0], tone=.8)
    solid("hunterstand", (0, T - .02, 0), (2.5, .14, 2.3)); solid("hunterstand", (0, T + .5, -.95), (2.1, 1.0, .08)); solid("hunterstand", (-1, T + .5, 0), (.08, 1.0, 1.9)); solid("hunterstand", (1, T + .5, 0), (.08, 1.0, 1.9))
    put("hunterstand", "canvas", turn(stone((.5, .3, .35), 6, sub=3), .3, (-.65, T + .18, -.55)), tone=.55); ring("hunterstand", "plank", (.6, T + .05, -.5), [(0, 0), (.17, 0), (.16, .38), (0, .38)], 12, .8)


def fairyring():
    """버섯이 둥글게 난 자리. 밤에는 갓 밑이 푸르게 빛난다"""
    g = np.random.default_rng(509)
    for i in range(44):
        q = i / 44 * TAU + g.normal(0, .05); r = 2.7 + g.normal(0, .13); h = g.uniform(.10, .30); w = h * g.uniform(.42, .62); x, z = np.cos(q) * r, np.sin(q) * r; b = g.normal(0, .03, 2)
        put("fairyring", "bone", log((x, -.03, z), (x + b[0], h, z + b[1]), h * .10 + .006, i, sides=7)[0], tone=.95)
        ring("fairyring", "cap", (x + b[0], h - w * .15, z + b[1]), [(w, 0), (w * .96, w * .18), (w * .72, w * .45), (w * .36, w * .60), (0, w * .64)], 12, g.uniform(.6, 1), 1, .4)
        ring("fairyring", "glint", (x + b[0], h - w * .15, z + b[1]), [(0, w * .10), (w * .6, w * .04), (w, 0)], 12, .5, 1, .4)
    put("fairyring", "menhir", turn(stone((1.0, .55, .8), 5, sub=4), .4, (0, .10, 0)), tone=.95); solid("fairyring", (0, .15, 0), (.85, .5, .65))
    for i in range(7):
        q = i / 7 * TAU; put("fairyring", "glint", turn(stone((.05, .018, .05), i, sub=2), 0, (np.cos(q) * .24, .37, np.sin(q) * .18)), tone=.6)


def drywell():
    """마른 우물. 밑바닥에서 무엇이 빛난다"""
    g = np.random.default_rng(510)
    for k in range(5):
        for i in range(12):
            q = (i + .5 * (k % 2)) / 12 * TAU
            if k == 4 and i in (2, 3, 4, 5) or k == 3 and i in (3, 4):
                continue
            put("drywell", "rock", turn(cut((.50, .23, .32), k * 20 + i), -q + np.pi / 2 + g.normal(0, .03), (np.cos(q) * .86, .05 + k * .225, np.sin(q) * .86)), tone=g.uniform(.5, 1))
    a, y = np.meshgrid(np.linspace(0, TAU, 25), np.linspace(-6, .1, 9), indexing="ij"); skin("drywell", "wall", np.stack([np.cos(a) * .70, y, np.sin(a) * .70], -1), 1.4, out=-np.stack([np.cos(a), a * 0, np.sin(a)], -1), ao=np.clip(.15 + .14 * (y + 6), .04, 1), tone=.8)
    a, r = np.meshgrid(np.linspace(0, TAU, 17), [0, .7], indexing="ij"); skin("drywell", "dark", np.stack([np.cos(a) * r, r * 0 + .30, np.sin(a) * r], -1), 1, out=UP, tone=.05)
    for i in range(8):
        q = g.uniform(0, TAU); put("drywell", "glint", turn(stone((.05, .02, .05), i, sub=2), 0, (np.cos(q) * g.uniform(0, .5), .32, np.sin(q) * g.uniform(0, .5))), tone=1)
    for s in (-1, 1):
        put("drywell", "timber", beam((s * .98, -.2, 0), (s * .94, 2.0 if s < 0 else 1.35, .02), .13, .13, s), tone=.7)
    put("drywell", "timber", log((-1.1, 1.92, 0), (.5, .95, .5), .06, 4, sides=8)[0], tone=.7)
    for i, (x, z) in enumerate(((1.6, .7), (1.3, 1.3), (-1.5, .9), (1.9, -.3))):
        put("drywell", "rock", turn(cut((.5, .24, .34), 80 + i), i, (x, .08, z)), tone=.75)
    solid("drywell", (0, .5, 0), (2.0, 1.1, 2.0)); tuft("drywell", -1.4, -.6, g, 12, .6); tuft("drywell", 1.2, -1.2, g, 12, .5)


def brokenwain():
    """길가에 부서진 마차: 바퀴 하나가 빠져 기운 지붕 마차와 쏟아진 짐"""
    g = np.random.default_rng(511); R = spin(0, 0, 0) @ spin(.24, 0, .10); at = np.array([0, .12, 0])
    def P(v): return np.array(v, float) @ R.T + at
    def B(a, b, w, d, s, up=UP, surface="plank", tone=.8): put("brokenwain", surface, beam(tuple(P(a)), tuple(P(b)), w, d, s, up=tuple(np.array(up, float) @ R.T)), tone=tone)
    for i in range(6): B((-1.8, .85, -.65 + i * .26), (1.8, .85, -.65 + i * .26), .245, .05, i, tone=g.uniform(.5, .9))
    for s in (-1, 1):
        for k in range(4):
            if s > 0 and k == 2: continue
            B((-1.8, 1.02 + k * .23, s * .80), (1.8 if not (s > 0 and k > 1) else .3, 1.02 + k * .23, s * .82), .035, .21, k + 3, tone=g.uniform(.5, .85), surface="painted" if k % 2 else "plank")
        for x in (-1.75, 0, 1.75): B((x, .8, s * .78), (x, 1.85, s * .84), .08, .08, 5, surface="timber", tone=.65)
    for x in (-1.6, -.55, .5):          # 휘장의 살과 찢어진 휘장
        q = np.linspace(0, np.pi, 11); C = [P((x, 1.8 + np.sin(b) * .95, np.cos(b) * .84)) for b in q]
        for a, b in zip(C, C[1:]): put("brokenwain", "timber", log(tuple(a), tuple(b), .024, 3, sides=6)[0], tone=.8)
    u, q = np.meshgrid(np.linspace(-1.65, .55, 14), np.linspace(.35, np.pi, 15), indexing="ij"); C = np.stack([u, 1.82 + np.sin(q) * .96 - .06 * np.abs(np.sin(u * 3)), np.cos(q) * .86], -1); C[q < .9] += np.stack([0 * u, -.25 + .1 * np.sin(u * 7), .16 + .05 * u], -1)[q < .9]
    for o in (1, -1): skin("brokenwain", "canvas", (C - .015 * (o < 0)) @ R.T + at, 1.2, out=(o * np.stack([u * 0, np.sin(q), np.cos(q)], -1)) @ R.T, tone=.75 if o > 0 else .35)
    for x, s in ((-1.15, -1), (1.2, -1), (-1.15, 1)): W_.wheel("brokenwain", P((x, .52, s * .98)), .54, .24, 0)
    W_.wheel("brokenwain", np.array([2.0, .10, 2.1]), .54, 1.5, .4)
    B((1.8, .7, 0), (3.6, .1, .3), .10, .10, 4, surface="timber")
    for i, (x, z, s) in enumerate(((-.6, 1.9, .55), (.4, 2.3, .45), (-1.7, 2.2, .5), (1.2, 1.6, .4))):
        put("brokenwain", "plank", turn(cut((s * 1.3, s * .8, s), 40 + i), i * 1.1, (x, s * .3, z)), tone=.75)
        if s > .48: solid("brokenwain", (x, s * .3, z), (s * 1.3, s * .8, s), i * 1.1)
    barrel("brokenwain", (-2.6, .30, 1.4), .30, .8, 2, 1)
    for i in range(3): put("brokenwain", "sack", turn(stone((.62, .34, .42), 20 + i, sub=3), i, (.9 - i * .5, .14, 2.9 + .2 * i)), tone=.8)
    solid("brokenwain", (0, 1.2, 0), (3.7, 2.6, 1.9))


def greatribs():
    """아주 큰 짐승의 뼈: 땅에서 솟은 갈비 아홉 쌍과 등뼈, 반쯤 묻힌 머리뼈. 머리는 +x"""
    g = np.random.default_rng(512)
    for i in range(9):
        x = -7.5 + i * 1.75; k = np.sin((i + 1.2) / 10.4 * np.pi); h, w = 1.6 + 3.9 * k, 1.2 + 2.3 * k
        put("greatribs", "bone", turn(stone((1.05, .95, .95), 20 + i, sub=3), 0, (x, .15 + .25 * k, 0)), tone=g.uniform(.5, .75)); solid("greatribs", (x, .3, 0), (1.0, .9, .9))
        bone("greatribs", [(x, .5, 0), (x - .1, 1.25 + .4 * k, 0)], .13, i)
        for s in (-1, 1):
            if (i, s) in ((3, 1), (7, -1)): f = .45
            else: f = 1.0
            q = np.linspace(0, 1, 13)[:max(3, int(13 * f))]; a = q * 2.55
            Q = np.stack([x + .35 * np.sin(q * 3) + .2 * q, .25 + (1 - np.cos(a)) * h * .54, s * np.sin(a) * w * 1.05], -1)
            bone("greatribs", Q, .16 + .07 * k, i * 2 + s, knob=1.15)
            for j in range(0, len(Q) - 3, 3): solid("greatribs", tuple((Q[j] + Q[j + 3]) / 2), (.5, abs(Q[j + 3][1] - Q[j][1]) + .4, abs(Q[j + 3][2] - Q[j][2]) + .3))
    for i in range(7):                  # 꼬리
        s = .85 - i * .10; put("greatribs", "bone", turn(stone((s, s * .8, s * .8), 40 + i, sub=3), i * .1, (-8.9 - i * .95, .10 - .02 * i, .10 * i * i * .5)), tone=g.uniform(.5, .72))
    # 머리뼈: 길쭉한 주둥이와 눈구멍, 뒤로 뻗은 뿔
    n, m = 33, 29; k, a = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, TAU, m), indexing="ij"); wid = np.interp(k, [0, .12, .3, .45, .7, .92, 1], [.05, .78, 1.15, .82, .62, .50, .06]); hig = np.interp(k, [0, .12, .3, .45, .7, .92, 1], [.05, .72, .95, .70, .46, .36, .05]); c, s = np.cos(a), np.sin(a)
    X = k * 4.3; Y = .62 + s * hig * np.where(s < 0, .55, 1); Z = c * wid
    for ex, ez, r in ((1.45, .80, .36), (1.45, -.80, .36), (3.75, .22, .15), (3.75, -.22, .15), (2.35, .62, .24), (2.35, -.62, .24)):        # 눈구멍과 콧구멍
        d = np.exp(-(((X - ex) / r) ** 2 + ((Z - ez) / r) ** 2) * 1.2) * (s > -.2); Y -= d * .30 * (abs(ez) < .5); Z -= np.sign(ez) * d * .42 * (abs(ez) > .5); Y -= d * .10
    V = np.stack([X, Y + .04 * fbm(X * 2, a, 3, 3), Z], -1) @ spin(.12, 0, -.10).T + [8.9, .05, .2]; dark = np.clip(1 - 2.6 * np.clip(np.abs(c) * wid - np.abs(Z), 0, 1), .15, 1)
    skin("greatribs", "bone", V, 1.6, out=V - V.mean(1, keepdims=True), ao=np.clip(.45 + .5 * s, .3, 1) * dark, tone=.72)
    for e in (-1, 1):
        q = np.linspace(0, 1, 9); bone("greatribs", np.stack([10.0 - q * 2.9, 1.15 + 1.5 * q - .5 * q * q, e * (.55 + 1.1 * q)], -1), .17, 3 + e, knob=.8, surface="horn")
        for i in range(9): put("greatribs", "bone", log((10.7 + i * .27, .62, e * (.62 - .02 * i)), (10.74 + i * .27, .62 - g.uniform(.25, .42), e * (.64 - .02 * i)), .05, i, sides=6)[0], tone=.8)
    solid("greatribs", (11.0, .6, .2), (4.0, 1.3, 1.9))
    for i in range(24):
        q, r = g.uniform(0, TAU), g.uniform(2, 6); tuft("greatribs", np.cos(q) * r * 1.7, np.sin(q) * r, g, 7, .55)


def waycamp():
    """나그네들이 돌아가며 쓰는 길가의 쉼터: 돌을 두른 불자리, 앉는 통나무 셋, 비스듬한 천막, 장작더미. 앞(+z)이 길 쪽"""
    g = np.random.default_rng(521)
    for i in range(12):
        q = i / 12 * TAU; put("waycamp", "rock", crag((.33, .26, .27), 130 + i, q, (np.cos(q) * .64, .07, np.sin(q) * .64)), tone=g.uniform(.25, .75))
    skin("waycamp", "ash", np.stack([np.cos(np.linspace(0, TAU, 17))[:, None] * np.array([[0, .57]]), np.full((17, 2), .04), np.sin(np.linspace(0, TAU, 17))[:, None] * np.array([[0, .57]])], -1), .6, out=UP, tone=.55)
    for i in range(5):
        q = i * 1.27; put("waycamp", "ash", log((np.cos(q) * .06, .16, np.sin(q) * .06), (np.cos(q) * .50, .07, np.sin(q) * .50), .05, i, sides=8)[0], tone=.45)
    for x, z, q, L, s in ((-1.8, .1, .12, 1.7, 5), (1.8, .1, -.16, 1.6, 6), (0, -1.8, np.pi / 2, 1.9, 7)):        # 앉는 통나무
        d = np.array([np.sin(q), 0, np.cos(q)]) * L / 2; a, b = np.array([x, .20, z]) - d, np.array([x, .21, z]) + d
        put("waycamp", "bark", log(tuple(a), tuple(b), .22, s, sides=14)[0], tone=.85); put("waycamp", "logend", log(tuple(a - d * .004), tuple(b + d * .004), .205, s, sides=14)[0], tone=.9)
        solid("waycamp", (x, .2, z), (.42, .42, L), q)
    for s in (-1, 1):                    # 비스듬한 천막: 앞이 높고 뒤가 땅에 박혔다
        put("waycamp", "bark", log((s * 1.45, -.2, -2.75), (s * 1.42, 1.95, -2.7), .05, 3 + s, sides=8)[0], tone=.75)
        put("waycamp", "bark", log((s * 1.42, 1.86, -2.7), (s * 1.5, .02, -4.75), .038, 6 + s, sides=7)[0], tone=.7)
        put("waycamp", "rope", log((s * 1.42, 1.88, -2.7), (s * 2.25, .02, -1.9), .012, 1, sides=5)[0], tone=.7); put("waycamp", "bark", log((s * 2.22, .22, -1.93), (s * 2.27, -.1, -1.88), .025, 2, sides=6)[0], tone=.6)
    put("waycamp", "bark", log((-1.7, 1.90, -2.7), (1.7, 1.88, -2.7), .042, 9, sides=8)[0], tone=.8)
    u, w = np.meshgrid(np.linspace(-1.55, 1.55, 25), np.linspace(0, 1, 17), indexing="ij"); sag = np.sin(w * np.pi) * (.10 + .05 * np.cos(u * 2.1)); lap = np.clip((.06 - w) / .06, 0, 1)
    P = np.stack([u * (1 + .03 * w), 1.93 * (1 - w) + .03 - sag + .025 * np.sin(u * 7 + w * 6) * w - .16 * lap, -2.7 - 2.05 * w + .05 * lap], -1)
    for o in (1, -1): skin("waycamp", "canvas", P - [0, .018 * (o < 0), 0], 1.3, out=np.array([0, .75 * o, -.65 * o]), tone=.72 if o > 0 else .38, ao=.75 + .25 * np.sin(u * 7 + w * 6))
    for x, a, n in ((.55, 0, 5), (-.75, 1, 6)):    # 마른 풀 잠자리와 담요
        put("waycamp", "sack", turn(stone((.62, .16, 1.45), 40 + a, sub=3), .06 * n - .3, (x, .07, -3.55)), tone=.6)
    put("waycamp", "canvas", turn(stone((.52, .22, .26), 43, sub=3), .2, (.55, .20, -4.0)), tone=.5)
    for i in range(12):                  # 장작더미
        r = i // 5 if i < 9 else 2; k = i - (0, 5, 9)[r]; y = .09 + r * .155; z = -2.25 + (k + .5 * r) * .185
        put("waycamp", "bark", log((2.55, y, z), (3.25, y + g.uniform(-.01, .01), z + g.uniform(-.03, .03)), .085, i + 3, sides=9)[0], tone=g.uniform(.6, .95)); put("waycamp", "logend", log((2.545, y, z), (3.255, y, z), .078, i + 3, sides=9)[0], tone=g.uniform(.7, 1))
    solid("waycamp", (2.9, .25, -1.9), (.75, .5, 1.0))
    for a, b in (((-3.3, -.3, .9), (-3.3, .98, .9)), ((-3.3, -.3, 2.7), (-3.3, .96, 2.7)), ((-3.3, .88, .6), (-3.3, .86, 3.0))): put("waycamp", "bark", log(a, b, .055, 4, sides=8)[0], tone=.75)        # 말을 매는 가로대
    solid("waycamp", (-3.3, .5, 1.8), (.14, 1.0, 2.3))
    ring("waycamp", "iron", (.95, .02, -.85), [(0, .0), (.17, .0), (.22, .10), (.21, .24), (.23, .26), (.20, .25), (.20, .10), (0, .04)], 18, 1)


def wares():
    """그리젤다가 펼친 가게: 깔개 위의 물건들과 사람만 한 등짐. 앞(+z)이 손님 쪽"""
    g = np.random.default_rng(522)
    u, w = np.meshgrid(np.linspace(-1.15, 1.15, 25), np.linspace(-.68, .68, 15), indexing="ij"); skin("wares", "rug", np.stack([u, .035 + .012 * np.sin(u * 9) * np.sin(w * 7), w + .03 * np.sin(u * 5)], -1), 1.1, out=UP, tone=.95)
    lid = lambda x, z, prof, surface, s: ring("wares", surface, (x, .045, z), prof, 18, s)
    lid(-.85, -.30, [(0, 0), (.09, 0), (.14, .10), (.13, .20), (.07, .27), (.075, .31), (.055, .31), (.05, .26), (0, .24)], "clay", 1); lid(-.55, -.38, [(0, 0), (.07, 0), (.10, .08), (.09, .15), (.05, .20), (.055, .23), (.04, .23), (0, .18)], "clay", 2)
    lid(-.80, .12, [(0, 0), (.13, .0), (.20, .09), (.19, .10), (.12, .03), (0, .03)], "gold", 3); lid(-.42, .02, [(0, 0), (.06, 0), (.025, .04), (.022, .20), (.06, .22), (.055, .24), (0, .23)], "gold", 4)
    ring("wares", "iron", (-.10, .045, -.34), [(0, .0), (.13, .0), (.17, .08), (.16, .18), (.18, .20), (.15, .19), (.15, .08), (0, .04)], 18, 1)
    for i, (x, z, a) in enumerate(((.22, -.32, .2), (.42, -.36, -.1), (.62, -.30, .3), (.30, -.10, 1.2))): put("wares", ("canvas", "flower", "painted", "canvas")[i], turn(stone((.26, .13, .17), 60 + i, sub=3), a, (x, .10, z)), tone=(.9, .8, .8, .6)[i])        # 접은 천
    for i in range(5): put("wares", "iron", beam((-.15 + i * .13, .055, .30), (-.13 + i * .13 + g.uniform(-.03, .03), .055, .56), .028, .010, i, wear=0), tone=.9); put("wares", "timber", log((-.15 + i * .13, .06, .22), (-.15 + i * .13, .06, .32), .016, i, sides=7)[0], tone=.8)        # 칼 다섯
    for i in range(14): put("wares", "gold" if i % 3 else "iron", turn(stone((.045, .02, .045), 70 + i, sub=2), i, (.72 + (i % 5) * .075, .06, .12 + (i // 5) * .10)), tone=.95)
    for i in range(3): put("wares", "sack", turn(stone((.20, .20, .20), 90 + i, sub=3), i, (.95 - i * .02, .13, -.42 + i * .19)), tone=.8)
    # 등짐: 나무 지게에 상자와 말아 놓은 담요와 냄비가 주렁주렁
    x0, z0 = 1.95, -.35
    for s in (-1, 1): put("wares", "timber", log((x0 + s * .24, 0, z0 + .16), (x0 + s * .20, 1.62, z0 - .06), .032, 3 + s, sides=8)[0], tone=.8); put("wares", "timber", log((x0 + s * .24, .02, z0 - .42), (x0 + s * .21, 1.05, z0 + .03), .026, 6 + s, sides=7)[0], tone=.7)
    for y in (.32, .8, 1.3): put("wares", "timber", log((x0 - .30, y, z0 + .09 - y * .1), (x0 + .30, y, z0 + .09 - y * .1), .022, 5, sides=7)[0], tone=.75)
    for i, (y, w_, h_, d_, k) in enumerate(((.52, .56, .36, .34, "plank"), (.88, .50, .30, .30, "painted"), (1.16, .54, .22, .30, "plank"))): put("wares", k, turn(cut((w_, h_, d_), 80 + i), .05 * i, (x0, y, z0 - .20)), tone=.8)
    for i, (y, k) in enumerate(((1.38, "flower"), (1.56, "canvas"), (1.72, "sack"))): put("wares", k, log((x0 - .40 + .04 * i, y, z0 - .17), (x0 + .40 - .05 * i, y + .02, z0 - .19), .105, 20 + i, sides=12)[0], tone=.85)
    for i, (dx, y) in enumerate(((-.36, .92), (.37, .74), (.36, 1.12), (-.35, .56))): ring("wares", ("iron", "gold", "clay", "iron")[i], (x0 + dx, y - .12, z0 - .10), [(0, .0), (.07, .0), (.10, .06), (.095, .14), (.08, .15), (.08, .06), (0, .03)], 14, i); put("wares", "rope", log((x0 + dx, y + .02, z0 - .10), (x0 + dx * .75, y + .22, z0 - .08), .007, i, sides=5)[0], tone=.7)
    for a, b in (((x0 - .28, 1.5, z0 + .0), (x0 + .28, .3, z0 + .02)), ((x0 + .28, 1.5, z0), (x0 - .28, .3, z0 + .02))): put("wares", "rope", log(a, b, .010, 2, sides=5)[0], tone=.7)
    solid("wares", (x0, .85, z0 - .15), (.7, 1.7, .55))


def wain():
    """길을 오가는 짐마차. 앞(말 쪽)이 +z. 바퀴는 따로(wainwheel) 만들어 굴린다. 바퀴 자리: x ±.92, z -1.05 / 1.15, 높이 .54"""
    g = np.random.default_rng(523); hoop = np.linspace(0, np.pi, 11)
    for i in range(6): put("wain", "plank", beam((-.65 + i * .26, .85, -1.8), (-.65 + i * .26, .85, 1.8), .245, .05, i), tone=g.uniform(.55, .95))
    for s in (-1, 1):
        for k in range(3): put("wain", "painted" if k == 1 else "plank", beam((s * (.80 + .02 * k), 1.0 + k * .23, -1.82), (s * (.80 + .02 * k), 1.0 + k * .23, 1.82), .035, .21, k + 3, up=UP), tone=g.uniform(.6, .9))
        for z in (-1.75, -.6, .6, 1.75): put("wain", "timber", beam((s * .86, .78, z), (s * .90, 1.66, z), .07, .07, 5), tone=.7)
    for z, k in ((-1.82, 3), (1.82, 2)):
        for i in range(k): put("wain", "plank", beam((-.82, 1.0 + i * .23, z), (.82, 1.0 + i * .23, z), .035, .21, i + 9, up=UP), tone=.75)
    for z in (-1.5, -.75, 0, .75):       # 휘장의 살과 휘장
        for a, b in zip(hoop, hoop[1:]): put("wain", "timber", log((np.cos(a) * .86, 1.62 + np.sin(a) * .92, z), (np.cos(b) * .86, 1.62 + np.sin(b) * .92, z), .02, 3, sides=6)[0], tone=.8)
    v, q = np.meshgrid(np.linspace(-1.62, .88, 31), np.linspace(-.06, np.pi + .06, 23), indexing="ij"); dip = .055 * np.abs(np.sin((v + 1.5) / .75 * np.pi)) * np.clip(np.sin(q) + .2, 0, 1); C = np.stack([np.cos(q) * (.885 - dip), 1.60 + np.sin(q) * (.95 - dip), v], -1)
    for o in (1, -1): skin("wain", "canvas", C - .015 * (o < 0), 1.3, out=o * np.stack([np.cos(q), np.sin(q), v * 0], -1), tone=.95 if o > 0 else .45)
    for z in (-1.05, 1.15): put("wain", "timber", log((-.90, .54, z), (.90, .54, z), .055, 3, sides=8)[0], tone=.6); put("wain", "timber", beam((-.55, .70, z), (.55, .70, z), .12, .22, 4), tone=.6)
    put("wain", "timber", beam((0, .70, -1.2), (0, .70, 1.4), .11, .11, 6), tone=.6)
    for s in (-1, 1): put("wain", "timber", log((s * .46, .78, 1.65), (s * .50, .98, 4.25), .045, 7 + s, sides=9)[0], tone=.8); put("wain", "timber", log((s * .46, .78, 1.65), (s * .40, .72, 1.1), .05, 3, sides=8)[0], tone=.7)        # 말의 양옆을 지나는 채
    put("wain", "plank", beam((-.78, 1.30, 1.45), (.78, 1.30, 1.45), .34, .05, 8, up=UP), tone=.85)
    barrel("wain", (-.42, 1.24, -1.25), .27, .7, 2, 0); barrel("wain", (.35, 1.24, -1.3), .27, .7, 3, 0)
    for i, (x, y, z, s) in enumerate(((-.35, 1.10, -.3, .5), (.38, 1.12, -.25, .55), (.1, 1.45, -.4, .42), (-.3, 1.08, .55, .45))): put("wain", "plank", turn(cut((s * 1.2, s * .8, s), 40 + i), i * .3, (x, y - .02, z)), tone=.8)
    for i in range(4): put("wain", "sack", turn(stone((.55, .30, .40), 20 + i, sub=3), i, (.38 - (i % 2) * .7, 1.02 + .2 * (i // 2), .8 + .12 * i)), tone=.85)
    for s in (-1, 1): put("wain", "rope", log((s * .90, 1.5, -.9), (s * .90, 1.45, .3), .012, 1, sides=5)[0], tone=.7)
    ring("wain", "iron", (-.96, 1.05, .2), [(0, .0), (.09, .0), (.12, .08), (.11, .16), (.09, .16), (.09, .06), (0, .03)], 14, 2)
    solid("wain", (0, 1.3, 0), (1.8, 2.5, 3.7))


def wainwheel():
    """구르는 바퀴: 쇠테를 두른 테, 살 열둘, 굴통. 축은 x"""
    a = np.linspace(0, TAU, 37)[:, None]
    for surface, prof, tone in (("timber", [(.44, -.04), (.44, .04), (.515, .042), (.515, -.042), (.44, -.04)], .8), ("iron", [(.514, -.036), (.54, -.034), (.54, .034), (.514, .036)], .8)):
        q = np.array(prof)
        for k in range(len(q) - 1):
            r, x = q[k:k + 2, 0][None], q[k:k + 2, 1][None]; P = np.stack([x + 0 * a, np.cos(a) * r, np.sin(a) * r], -1); d = q[k + 1] - q[k]; nr, nx = (-d[1], d[0]) if k in (0,) and surface == "timber" else (d[1], -d[0])
            mid = np.array([q[:, 0].mean(), 0]); m = q[k:k + 2].mean(0) - mid; s_ = 1 if nr * m[0] + nx * m[1] >= 0 else -1
            skin("wainwheel", surface, P, .5, out=np.stack([0 * a + nx * s_, np.cos(a) * nr * s_, np.sin(a) * nr * s_], -1), tone=tone)
    for i in range(12):
        t = i / 12 * TAU; put("wainwheel", "timber", log((.02, np.cos(t) * .07, np.sin(t) * .07), (0, np.cos(t) * .46, np.sin(t) * .46), .022, i, sides=7)[0], tone=.75)
    put("wainwheel", "timber", log((-.13, 0, 0), (.13, 0, 0), .095, 3, sides=12)[0], tone=.65)
    for x in (-.10, .10): put("wainwheel", "iron", log((x - .015, 0, 0), (x + .015, 0, 0), .102, 4, sides=14)[0], tone=.8)


def harness():
    """짐말의 마구: 목둘레의 두툼한 가슴걸이, 등을 넘어 끌채를 받치는 띠, 수레까지 가는 끈. 좌표는 말의 것(머리가 +z)"""
    up = np.array([0, .74, -.31]); up /= np.linalg.norm(up); mid = np.array([0, 1.30, .66]); a = np.linspace(0, TAU, 41)
    ring = np.stack([np.cos(a) * .262, 0 * a, 0 * a], -1) + mid + np.outer(np.sin(a) * .40 * (1 + .06 * np.sin(a)), up)
    fat = (.050 + .014 * np.clip(-np.sin(a), 0, 1))[:, None, None]; c = np.linspace(0, TAU, 13); ax = np.cross([1, 0, 0], up)
    tube = (np.cos(c)[None, :, None] * ((ring - mid) / np.linalg.norm(ring - mid, axis=1)[:, None])[:, None] + np.sin(c)[None, :, None] * ax[None, None])
    skin("harness", "leather", ring[:, None] + tube * fat, .3, out=tube, tone=.6)
    for s_ in (-1, 1):                    # 가슴걸이에 덧댄 나무 멍에와 놋쇠 고리
        b = np.linspace(-1.05, 1.15, 13); arc = np.stack([s_ * np.cos(b) * .305, 0 * b, 0 * b], -1) + mid + np.outer(np.sin(b) * .43, up) + [0, .01, .03]
        o = arc - mid; o /= np.linalg.norm(o, axis=1)[:, None]; w = np.cos(c)[None, :, None] * o[:, None] + np.sin(c)[None, :, None] * ax[None, None]
        skin("harness", "timber", arc[:, None] + w * .021, .3, out=w, tone=.6)
        put("harness", "gold", turn(stone((.05, .05, .05), 3, sub=2), 0, (s_ * .315, 1.22, .70)), tone=.8)
        put("harness", "leather", log((s_ * .315, 1.22, .68), (s_ * .43, .98, -1.25), .013, 5, sides=5)[0], tone=.45)
    b = np.linspace(0, np.pi, 19)         # 등띠. 납작하다
    for k in range(18):
        P = np.array([[np.cos(b[k + i]) * .425, 1.0 + np.sin(b[k + i]) ** .8 * .585, .06 + w] for i in (0, 1) for w in (-.045, .045)])
        P = P.reshape(2, 2, 3); m = P.reshape(-1, 3).mean(0) - [0, 1.1, .06]; m[2] = 0; skin("harness", "leather", P, .4, out=np.broadcast_to(m / np.linalg.norm(m), P.shape), tone=.5)
        skin("harness", "leather", P - m / np.linalg.norm(m) * .012, .4, out=-np.broadcast_to(m / np.linalg.norm(m), P.shape), tone=.35)


def pouch():
    """길에 떨어진 돈주머니"""
    p = stone((.13, .10, .12), 5, sub=3); put("pouch", "sack", turn(p, 0, (0, .045, 0)), tone=.75); put("pouch", "sack", turn(stone((.05, .05, .05), 6, sub=3), 0, (.055, .085, .01)), tone=.65)
    put("pouch", "rope", log((.02, .07, -.05), (.075, .075, .06), .006, 1, sides=5)[0], tone=.6)
    for i in range(4): put("pouch", "gold", turn(stone((.028, .007, .028), 9 + i, sub=2), i, (.10 + .035 * i, .008 + .002 * i, .05 * np.sin(i * 2.4))), tone=1)


import places as P_                     # noqa: E402
import things as W_                     # noqa: E402
HIDDEN = [colossus, starfall, barrowsword, hollowlog, coldcamp, wreck, hermitage, hunterstand, fairyring, drywell, brokenwain, greatribs, waycamp, wares, wain, wainwheel, harness, pouch]
if __name__ == "__main__":
    H.S.clear(); want = sys.argv[1:]
    for make in HIDDEN:
        if not want or make.__name__ in want:
            make(); print(make.__name__, flush=True)
    os.makedirs(os.path.join(HERE, "../../game/roads/models"), exist_ok=True)
    M.save(os.path.join(HERE, "../../game/roads/models/hidden.glb") if not want else "/tmp/hidden_some.glb")
