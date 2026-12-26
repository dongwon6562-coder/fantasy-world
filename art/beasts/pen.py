"""닭장, 알 낳는 칸, 달걀, 여물통, 울타리 한 칸. 원점은 바닥 가운데, 앞은 -y(게임에서는 +z)이다.

/root/bv/bin/python pen.py             game/beasts/models/pen.glb      이름은 <물건>__<재질>, 재질은 game/kitchen/kit.gd
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
for d in ("../kitchen", "../bakery", "../alley"):
    sys.path.insert(0, os.path.join(HERE, d))
import station   # noqa: E402
from geo import Builder, fbm   # noqa: E402
from room import lathe   # noqa: E402

X, Y, Z = np.eye(3)


def shade(rng, base, k=.14):
    g = 1 + rng.uniform(-k, k)
    return (base[0] * g, base[1] * g, base[2] * g, 1)


OLD, NEW = (1.0, .92, .82), (1.25, 1.1, .9)


def boards(b, group, o, U, V, w, h, n, seed, T=.022, tint=OLD, hole=None):
    """판자를 V 방향으로 세워 w 폭을 채운다. hole은 (u0, u1, v1): 문을 비운다."""
    rng = np.random.default_rng(seed)
    o, U, V = (np.asarray(k, float) for k in (o, U, V))
    N = np.cross(U, V)
    cuts = np.r_[0, np.cumsum(rng.uniform(.8, 1.2, n))]
    cuts *= w / cuts[-1]
    for i in range(n):
        u, a = (cuts[i] + cuts[i + 1]) / 2, cuts[i + 1] - cuts[i]
        top = h(u) if callable(h) else h
        low = hole[2] if hole and hole[0] < u < hole[1] else 0
        b.beam("plank", o + U * u + V * low, o + U * u + V * (top + rng.uniform(-.006, .006)), a - .005, T, N, tile=1., wob=.0015, chamfer=.004, seed=seed + i, color=shade(rng, tint), group=group)


def coop(b):
    rng = np.random.default_rng(2)
    L, D, F, H0, H1, g = 1.7, 1.15, .46, .98, .76, "coop"      # 뒤가 낮은 외쪽 지붕
    kw = dict(tile=.7, wob=.003, chamfer=.010, group=g)
    for x in (-L / 2, L / 2):
        for y, h in ((-D / 2, H0), (D / 2, H1)):
            b.beam("timber", [x, y, -.12], [x, y, F + h], .085, .085, X, seed=int(x * 9 + y * 5) + 20, color=shade(rng, NEW), **kw)
    for y in (-D / 2, D / 2):
        b.beam("timber", [-L / 2, y, F - .03], [L / 2, y, F - .03], .06, .08, Z, seed=int(y * 9) + 40, color=shade(rng, NEW), **kw)
    boards(b, g, [-L / 2, -D / 2, F], Y, X, D, L, 6, 30, .025)
    boards(b, g, [-L / 2 + .03, -D / 2 - .01, F], X, Z, L - .06, H0, 10, 40, hole=(.62, 1.06, .46))
    boards(b, g, [L / 2 - .03, D / 2 + .01, F], -X, Z, L - .06, H1, 10, 60)
    for s in (-1, 1):
        boards(b, g, [s * (L / 2 + .01), s * D / 2 * -1, F], Y * s, Z, D, (lambda u: H0 + (H1 - H0) * u / D) if s > 0 else (lambda u: H1 + (H0 - H1) * u / D), 7, 80 + s)
    slope = np.array([0, D, H1 - H0]) / np.hypot(D, H1 - H0)
    up = np.cross(X, slope)
    for k in range(4):                                         # 겹쳐 덮은 지붕널
        a = np.array([0, -D / 2 - .16, F + H0 + .035 + .03]) + slope * (.17 + k * .335) + up * (.012 * (3 - k) - .01)
        for x0, x1 in ((-L / 2 - .14, -.05 + .1 * (k % 2)), (-.045 + .1 * (k % 2), L / 2 + .14)):
            b.beam("plank", a + X * x0, a + X * x1, .37, .024, up, tile=1., wob=.003, chamfer=.005, seed=100 + k, color=shade(rng, (.92, .84, .74)), group=g)
    b.panel("dark", [-L / 2 + .06, .1, F + .02], X, Z, L - .12, H1 - .05, 1, .5, group=g)     # 안쪽의 어둠
    for x in (.60, 1.08):                                      # 문틀과 위로 밀어 올린 문
        b.beam("timber", [-L / 2 + x, -D / 2 - .035, F - .02], [-L / 2 + x, -D / 2 - .035, F + .90], .045, .03, Y, seed=int(x * 100), color=shade(rng, NEW), **kw)
    boards(b, g, [-L / 2 + .625, -D / 2 - .035, F + .47], X, Z, .43, .42, 3, 120, .018, NEW)
    a, e = np.array([-L / 2 + .84, -D / 2 - .02, F + .01]), np.array([-L / 2 + .84, -D / 2 - 1.05, .0])
    d = (e - a) / np.linalg.norm(e - a)
    n = np.cross(X, d) * -1
    b.beam("plank", a, e, .26, .026, n, tile=1., wob=.002, chamfer=.005, seed=130, color=shade(rng, OLD), group=g)
    for i in range(6):
        c = a + d * (.12 + i * .165) + n * .022
        b.beam("timber", c - X * .12, c + X * .12, .024, .02, n, tile=.5, wob=.001, chamfer=.004, seed=140 + i, color=shade(rng, NEW), group=g)
    straw(b, g, [-L / 2 + .84, -D / 2 + .08, F + .02], .20, 24, 150, flat=True)


def straw(b, group, at, r, n, seed, flat=False, long=1.0):
    """둥지에 깐 짚. 가운데가 오목하고 가닥이 삐져나온다."""
    rng = np.random.default_rng(seed)
    a, t = np.meshgrid(np.linspace(0, 2 * np.pi, 25), np.linspace(0, 1, 8))
    h = np.interp(t, [0, .45, .75, 1], [.028, .034, .085, .0]) * (.5 if flat else 1)
    k = 1 + .12 * fbm(np.cos(a) * 2 + seed, np.sin(a) * 2, seed)
    P = np.stack([at[0] + r * t * k * np.cos(a), at[1] + r * t * k * np.sin(a), at[2] + h * k + .012 * fbm(np.cos(a) * t * 9, np.sin(a) * t * 9 + seed, seed + 1, 2)], -1)
    b.grid("straw", P, np.stack([P[..., 0] * 3, P[..., 1] * 3], -1), color=(1.15, 1.05, .85, 1), group=group)
    for i in range(n):
        q, w = rng.uniform(0, 2 * np.pi), rng.uniform(.45, 1.0) * r
        c = np.array([at[0] + w * np.cos(q), at[1] + w * np.sin(q), at[2] + np.interp(w / r, [0, .45, .75, 1], [.03, .036, .088, .01]) * (.5 if flat else 1)])
        g = q + np.pi / 2 + rng.normal(0, .5)
        v = np.array([np.cos(g), np.sin(g), rng.normal(.05, .18)]) * rng.uniform(.05, .11) * long
        b.beam("straw", c - v, c + v, .004, .004, Z, tile=.3, wob=0, chamfer=.001, seg=1, seed=i, color=shade(rng, (1.5, 1.35, 1.0), .25), group=group)


def nests(b):
    rng = np.random.default_rng(5)
    g, W, D = "nests", .40, .42
    boards(b, g, [-W * 1.5, D / 2, .04], X, Z, W * 3, .52, 7, 200)
    for i in range(4):
        x = (i - 1.5) * W
        boards(b, g, [x, -D / 2, .04], Y, Z, D, lambda u: .36 + .16 * u / D, 3, 220 + i * 5)
    boards(b, g, [-W * 1.5 - .02, -D / 2, .03], Y, X, D, W * 3 + .04, 3, 250)
    b.beam("plank", [-W * 1.5 - .03, -D / 2 - .012, .09], [W * 1.5 + .03, -D / 2 - .012, .09], .12, .022, Y, tile=1., wob=.002, chamfer=.004, seed=260, color=shade(rng, NEW), group=g)
    slope = np.array([0, D, .16]) / np.hypot(D, .16)
    for k in range(3):
        c = np.array([0, -D / 2 - .05, .385]) + slope * (.085 + k * .165) + np.cross(X, slope) * .006 * k
        b.beam("plank", c - X * (W * 1.5 + .07), c + X * (W * 1.5 + .07), .175, .02, np.cross(X, slope), tile=1., wob=.002, chamfer=.004, seed=270 + k, color=shade(rng, (.92, .84, .74)), group=g)
    for i in range(3):
        straw(b, g, [(i - 1) * W, 0, .05], .185, 34, 280 + i)
    for x in (-W * 1.5 + .05, W * 1.5 - .05):
        for y in (-D / 2 + .05, D / 2 - .05):
            b.beam("timber", [x, y, -.12], [x, y, .04], .07, .07, X, tile=.7, wob=.002, chamfer=.008, color=shade(rng, NEW), group=g)


def egg(b, group, at, R, color, s=1.0):
    t = np.linspace(0, np.pi, 11)
    z = -.0285 * np.cos(t)
    r = .0215 * np.sin(t) * (1 - .13 * np.cos(t) * -1)
    n = len(b.parts)
    lathe(b, "egg", [0, 0, 0], np.c_[np.maximum(r, .0002), z] * s, n=14, color=(*color, 1), group=group)
    for p in b.parts[n:]:
        p["v"] = p["v"] @ R.T + at


def rot(ax, a):
    c, s = np.cos(a), np.sin(a)
    i, j = [(1, 2), (2, 0), (0, 1)][ax]
    R = np.eye(3)
    R[i, i] = R[j, j] = c
    R[i, j], R[j, i] = -s, s
    return R


def boiled(b):
    """도마에 올려 써는 삶은 달걀. x를 따라 네 조각이다."""
    white, yolk = (.93, .91, .86, 1), (.93, .60, .13, 1)
    prof = lambda x: .0215 * np.sqrt(np.clip(1 - (x / .0285) ** 2, 0, 1)) * (1 - .13 * x / .0285)
    core = lambda x: np.sqrt(np.clip(.0125 ** 2 - x * x, 0, None))
    cuts = np.linspace(-.0285, .0285, 5)
    for i, (a, c) in enumerate(zip(cuts[:-1], cuts[1:])):
        g, x = f"egg_{i}", np.linspace(a, c - .0004, 6)
        at = [0, 0, .0205]
        lathe(b, "egg", at, np.c_[np.maximum(prof(x), .0002), x], axis=(1, 0, 0), n=16, color=white, group=g)
        for e, s in ((a, 1), (c - .0004, -1)):
            r, k = prof(e), core(e)
            if r < .002:
                continue
            rows = [(.0002, e), (k, e)] if k > .001 else []
            for ring, col in ((rows, yolk), ([(max(k, .0002), e), (r, e)], white)):
                if ring:
                    lathe(b, "egg", at, np.array(ring)[::s], axis=(1, 0, 0), n=16, color=col, group=g)


def trough(b):
    """긴 나무 여물통과 건초."""
    rng = np.random.default_rng(8)
    g, L = "trough", 1.35
    kw = dict(tile=1., wob=.002, chamfer=.006, group=g)
    for s in (-1, 1):
        for k in range(2):
            y, z = s * (.15 + .035 * k), .30 + k * .145
            b.beam("plank", [-L / 2, y, z], [L / 2, y, z], .15, .03, [0, 1, -.22 * s], seed=300 + k + s, color=shade(rng, OLD), **kw)
        b.beam("plank", [s * (L / 2 - .05), -.20, .37], [s * (L / 2 - .05), .20, .37], .29, .03, X, seed=310 + s, color=shade(rng, OLD), **kw)
        for y in (-1, 1):
            b.beam("timber", [s * (L / 2 - .12), y * .24, -.12], [s * (L / 2 - .12), y * .13, .34], .07, .07, X, tile=.7, wob=.003, chamfer=.01, seed=320 + s + y, color=shade(rng, NEW), group=g)
    b.beam("plank", [-L / 2, 0, .23], [L / 2, 0, .23], .26, .03, Z, seed=330, color=shade(rng, OLD), **kw)
    u, v = np.meshgrid(np.linspace(-1, 1, 21), np.linspace(-1, 1, 9))
    P = np.stack([u * (L / 2 - .07), v * .16, .36 + .10 * (1 - v * v) * (1 - u ** 4) + .025 * fbm(u * 6, v * 3, 9)], -1)
    b.grid("straw", P, P[..., :2] * 3, color=(.86, .95, .55, 1), group=g)
    for i in range(70):
        c = np.array([rng.uniform(-.58, .58), rng.uniform(-.15, .15), 0])
        c[2] = .37 + .10 * (1 - (c[1] / .16) ** 2)
        q = rng.uniform(0, 6.3)
        w = np.array([np.cos(q), np.sin(q), rng.normal(.15, .3)]) * rng.uniform(.05, .13)
        b.beam("straw", c - w, c + w, .005, .004, Z, tile=.3, wob=0, chamfer=.001, seg=1, seed=i, color=shade(rng, (1.1, 1.2, .65), .25), group=g)


def feed(b):
    """모이 통에 담긴 밀알과, 바닥에 흩어진 한 줌."""
    rng = np.random.default_rng(3)
    for group, n, r in (("grain", 120, .118), ("scatter", 170, .42)):
        if group == "grain":
            a, t = np.meshgrid(np.linspace(0, 2 * np.pi, 19), np.linspace(0, 1, 5))
            b.grid("egg", np.stack([r * t * np.cos(a), r * t * np.sin(a), .024 * (1 - t * t)], -1), np.stack([a, t], -1), color=(.42, .27, .11, 1), group=group)
        for i in range(n):
            q, w = i * 2.4, r * np.sqrt((i + .5) / n) * (rng.uniform(.5, 1.2) if group == "scatter" else .98)
            c = [w * np.cos(q), w * np.sin(q), .024 * (1 - (w / r) ** 2) + .002 if group == "grain" else .003]
            k = len(b.parts)
            lathe(b, "egg", [0, 0, 0], [(.0002, -.0045), (.0021, -.002), (.0021, .002), (.0002, .0045)], axis=(np.cos(i), np.sin(i), .1), n=5, color=shade(rng, (.62, .42, .19) if group == "grain" else (.92, .70, .34), .25), group=group)
            b.parts[k]["v"] = b.parts[k]["v"] * (1.25 if group == "grain" else 2.0) + c


def rail(b):
    """울타리 한 칸: 말뚝 하나와 오른쪽(+x)으로 이어지는 가로대 둘. 길이 1.9m."""
    rng = np.random.default_rng(12)
    kw = dict(tile=.7, group="rail")
    b.beam("timber", [0, 0, -.35], [.02, -.01, 1.05], .10, .09, X, wob=.007, chamfer=.022, color=shade(rng, (1.5, 1.35, 1.15)), **kw)
    for z in (.40, .80):
        b.beam("timber", [-.07, .06, z], [1.97, .06, z + .02], .045, .085, Z, seg=.7, wob=.006, chamfer=.014, seed=int(z * 50), color=shade(rng, (1.45, 1.3, 1.1)), **kw)
    b.beam("timber", [0, 0, -.35], [.01, .01, 1.02], .10, .09, X, tile=.7, wob=.007, chamfer=.022, seed=9, color=shade(rng, (1.5, 1.35, 1.15)), group="post")


if __name__ == "__main__":
    b = Builder()
    coop(b), nests(b), trough(b), feed(b), rail(b), boiled(b)
    straw(b, "bed", [0, 0, 0], .50, 90, 400, flat=True, long=1.6)
    for i, c in enumerate(((.80, .56, .38), (.90, .74, .58), (.74, .48, .31))):
        egg(b, f"egg{i}", [0, 0, 0], rot(1, 1.45), c, 1.0 + .04 * i)
    station.GAME = os.path.join(HERE, "../../game/beasts/models")
    station.export(b, "pen", sorted({p["group"] for p in b.parts}))
