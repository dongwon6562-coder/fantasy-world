"""산적 소굴. 서쪽 전나무 숲 깊은 곳에 뾰족한 통나무를 둘러 박고, 망루와 두목의 차양, 훔친 짐을 늘어놓았다.

/root/bv/bin/python art/guild/den.py          -> game/den/models/den.glb, game/den/plan.json
/root/bv/bin/python art/guild/den.py clear    -> game/forest/plan.json에서 소굴 자리의 나무와 풀을 옮긴다(한 번만 하면 되고, 다시 돌려도 달라지지 않는다)
땅의 높이는 art/forest/plan.py에서 읽는다. 모든 자리는 한가운데(MIDDLE)에서 잰 것이고 y는 한가운데의 땅에서 잰다.
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import camp as C                        # noqa: E402
import plan as P                        # noqa: E402   (art/forest)

H, put, log, beam, turn, cloth, stone, stick, rope = C.H, C.put, C.log, C.beam, C.turn, C.cloth, C.stone, C.stick, C.rope
MIDDLE = np.array([-36.0, -74.0])
GATE, GAP = np.radians(-20.0), np.radians(163.0)        # 문과, 부서진 틈이 있는 쪽. 동쪽(+x)이 0, 남쪽(+z)이 90도
OPEN, SLIP = 1.45, .62                                    # 문과 틈의 반 너비
BASE = float(P.height(*MIDDLE[:, None])[0])
rnd = np.random.default_rng(46)


def ground(x, z):
    return float(P.height(np.array([MIDDLE[0] + x]), np.array([MIDDLE[1] + z]))[0]) - BASE


def ring(a):
    return 8.6 + .45 * np.sin(a * 2 + .6) + .30 * np.sin(a * 3 + 2.0)


def spot(a, r=None):
    r = ring(a) if r is None else r
    x, z = np.cos(a) * r, np.sin(a) * r
    return np.array([x, ground(x, z), z])


def side(a):
    return "wall%d" % (int(np.floor((a % (2 * np.pi)) / (np.pi / 3))) % 6)


def stake(piece, foot, top, r, seed, cut=.38, broken=False):
    """끝을 도끼로 깎은 통나무. 부러진 것은 끝이 갈라졌다"""
    g = np.random.default_rng(seed)
    foot, top = np.asarray(foot, float), np.asarray(top, float)
    along = (top - foot) / np.linalg.norm(top - foot)
    neck = top - along * cut
    put(piece, "bark", log(foot, neck, r, seed, sides=8, step=.75, ends=False, size=.55)[0], tone=g.uniform(.55, .95))
    n = 6 if not broken else 7
    _, _, sx, sy, _ = H.frame(foot, top)
    a = np.linspace(0, 2 * np.pi, n + 1) + g.uniform(0, 6.28)
    low = neck + np.outer(np.cos(a), sx) * r * .99 + np.outer(np.sin(a), sy) * r * .99
    tip = top + sx * g.normal(0, .15) * r + sy * g.normal(0, .15) * r
    V, N, U, T = [], [], [], []
    for i in range(n):           # 깎은 면마다 따로 각이 진다
        peak = tip if not broken else low[i] * .55 + low[i + 1] * .45 + along * g.uniform(.03, .30) - (low[i] - neck) * .3
        tri = np.array([low[i], low[i + 1], peak])
        m = np.cross(tri[1] - tri[0], tri[2] - tri[0])
        m = m / (np.linalg.norm(m) + 1e-9)
        m = -m if m @ (tri.mean(0) - neck - along * cut * .3) < 0 else m
        k = len(V)
        V += list(tri); N += [m] * 3; U += [[0, 0], [.18, 0], [.09, cut / .55]]; T.append((k, k + 1, k + 2))
    V, N, T = np.array(V), np.array(N), np.array(T)
    put(piece, "hewn", (V, H.fix(V, T, N), np.array(U) + g.random(2), N, np.full(len(V), .95)), tone=g.uniform(.6, .95))


def far_from(a, b):
    return abs((a - b + np.pi) % (2 * np.pi) - np.pi)


def wall():
    a, posts = 0.0, []
    while a < 2 * np.pi:
        posts.append(a)
        a += rnd.uniform(.235, .285) / ring(a)
    for i, a in enumerate(posts):
        r = ring(a)
        if far_from(a, GATE) * r < OPEN + .12:
            continue
        gap = far_from(a, GAP) * r
        p = spot(a, r + rnd.normal(0, .035))
        lean = np.array([rnd.normal(0, .05), 0, rnd.normal(0, .05)])
        if gap < SLIP:
            if i % 2:
                stake(side(a), p - [0, .3, 0], p + [0, rnd.uniform(.12, .32), 0] + lean * .2, rnd.uniform(.10, .13), i, .10, True)
            continue
        high = rnd.uniform(2.45, 3.05) - (.5 * (gap < SLIP + .5))
        stake(side(a), p - [0, .35, 0], p + [0, high, 0] + lean, rnd.uniform(.115, .155), i)
    # 안쪽에서 묶은 가로대. 두 줄이고 말뚝마다 끈으로 묶었다
    marks = np.linspace(0, 2 * np.pi, 31)
    for h in (.75, 1.85):
        for i in range(30):
            q = [marks[i] - .012, marks[i + 1] + .012]
            if any(far_from(k, GATE) * ring(k) < OPEN for k in np.linspace(*q, 5)) or any(far_from(k, GAP) * ring(k) < SLIP + .05 for k in np.linspace(*q, 5)):
                continue
            e = [spot(k, ring(k) - .20) + [0, h + rnd.normal(0, .03), 0] for k in q]
            put(side(marks[i] + .1), "bark", log(e[0], e[1], .055, 700 + i, sides=7, step=.8, ends=False, size=.5)[0], tone=.7)
            for t in (.2, .7):
                c = e[0] + (e[1] - e[0]) * t
                out = np.array([c[0], 0, c[2]]) / np.hypot(c[0], c[2])
                put(side(marks[i] + .1), "sack", log(c - out * .062 - [0, .07, 0], c - out * .062 + [0, .07, 0], .014, 3, sides=5, ends=False)[0], tone=.6)


def gate():
    along = np.array([-np.sin(GATE), 0, np.cos(GATE)])
    out = np.array([np.cos(GATE), 0, np.sin(GATE)])
    mid = spot(GATE)
    feet = []
    for s in (-1, 1):
        p = mid + along * s * (OPEN + .05)
        p[1] = ground(p[0], p[2])
        feet.append(p)
        body, end = log(p - [0, .5, 0], p + [0, 3.65, 0], .165, 900 + s, sides=12, step=.5, size=.6)
        put("gate", "bark", body, tone=.8), put("gate", "logend", end)
        for k in range(4):
            q = p + [0, 2.92 + k * .035, 0]
            for j in range(6):
                b0, b1 = j * 1.0472, (j + 1) * 1.0472
                put("gate", "sack", log(q + .18 * np.array([np.cos(b0), 0, np.sin(b0)]), q + .18 * np.array([np.cos(b1), .02, np.sin(b1)]), .016, j, sides=5, ends=False)[0], tone=.6)
    body, end = log(feet[0] - along * .55 + [0, 3.02, 0] + out * .19, feet[1] + along * .60 + [0, 3.10, 0] + out * .19, .10, 905, sides=10, step=.5, size=.6)
    put("gate", "bark", body, tone=.75), put("gate", "logend", end)
    # 안으로 열어젖힌 문짝. 통나무를 엮었다
    hinge = feet[0] - out * .15
    way = -out * .93 - along * .36
    way /= np.linalg.norm(way)
    for i in range(10):
        p = hinge + way * (.12 + i * .245)
        g0 = ground(p[0], p[2])
        stake("gate", [p[0], max(g0, hinge[1]) + .07, p[2]], [p[0] + rnd.normal(0, .015), hinge[1] + rnd.uniform(2.35, 2.6), p[2]], .105, 920 + i, .28)
    n = np.array([way[2], 0, -way[0]])
    for h, tilt in ((.65, 0), (1.95, 0), (.75, 1.1)):
        put("gate", "timber", beam(hinge + n * .13 + [0, h, 0] + way * .08, hinge + n * .13 + [0, h + tilt, 0] + way * 2.4, .11, .05, 940 + int(h * 9), up=n))
    # 들보에 걸린 붉은 천. 아랫단이 찢겼다
    for s, w, long in ((-.62, .62, 1.05), (.48, .50, .72)):
        u, k = np.meshgrid(np.linspace(-1, 1, 21), np.linspace(0, 1, 19), indexing="ij")
        torn = 1 - .16 * (np.sin(u * 9 + s * 5) * .5 + .5) ** 2 - .10 * (np.sin(u * 23) > .4)
        top = (feet[0] + feet[1]) / 2 + along * s + [0, 2.98, 0] + out * .30
        pts = top[None, None] + along * (u * w / 2 * (1 - .10 * k))[..., None] + np.array([0, -1., 0]) * (k * long * torn)[..., None] + out * (.035 * np.sin(u * 7 + k * 5) * k + .02)[..., None]
        put("gate", "banner", cloth(pts, .5, np.clip(1 - .35 * k + .2 * np.sin(u * 7 + k * 5) * k, .4, 1)), tone=.9)
    # 문 앞의 가시 울짱
    for j, (o, s, yaw) in enumerate(((2.3, -2.1, .3), (2.7, 2.3, -.35))):
        c = mid + out * o + along * s
        c[1] = ground(c[0], c[2])
        d = along * np.cos(yaw) + out * np.sin(yaw)
        put("gate", "bark", log(c - d * .95 + [0, .48, 0], c + d * .95 + [0, .50, 0], .07, 960 + j, sides=8, step=.4)[0], tone=.7)
        e = np.cross(d, [0, 1., 0])
        for i in range(7):
            q = c + d * (-.8 + i * .27) + [0, .49, 0]
            for m in (-1, 1):
                w = e * m * .72 + [0, 1.0, 0]
                stake("gate", q - w * .62, q + w * .62, .034, 970 + i * 2 + m + j * 40, .20)


def tower():
    """망루. 사다리와 가죽 지붕이 있고, 바깥쪽 난간이 높다"""
    c = spot(GATE + .62, 6.55)
    yaw = -(GATE + .62)
    w, up = .82, 2.62
    ax, az = np.array([np.cos(yaw), 0, -np.sin(yaw)]), np.array([np.sin(yaw), 0, np.cos(yaw)])      # ax가 바깥쪽
    at = lambda x, y, z: c + ax * x + az * z + np.array([0, y, 0])
    for x in (-w, w):
        for z in (-w, w):
            f = at(x * 1.22, 0, z * 1.22)
            f[1] = ground(f[0], f[2]) - .4
            body, end = log(f, at(x, up + 2.02, z), .085, int(1000 + x * 3 + z * 7), sides=9, step=.6, size=.5)
            put("tower", "bark", body, tone=.8), put("tower", "logend", end)
    for a, b in (((-w, -w), (w, -w)), ((-w, w), (w, w)), ((-w, -w), (-w, w)), ((w, -w), (w, w))):
        for s in (0, 1):         # 엇댄 버팀목
            p, q = (a, b) if s else (b, a)
            put("tower", "bark", log(at(p[0] * 1.16, .5, p[1] * 1.16), at(q[0] * 1.04, up - .25, q[1] * 1.04), .040, 1010 + s + int(a[0] * 5), sides=7, step=.7, ends=False)[0], tone=.6)
        put("tower", "log", log(at(a[0] * 1.12, up - .10, a[1] * 1.12), at(b[0] * 1.12, up - .10, b[1] * 1.12), .065, 1020 + int(a[1] * 5), sides=8, step=.6)[0], tone=.7)
    for i in range(9):
        z = -w * 1.1 + (i + .5) * 2.2 * w / 9
        put("tower", "plank", beam(at(-w * 1.18, up, z), at(w * 1.18, up, z), 2.2 * w / 9 - .012, .045, 1030 + i), tone=rnd.uniform(.55, .85))
    for x0, z0, x1, z1, hs in ((w, -w, w, w, (.35, .62, .92)), (-w, w, w, w, (.5, .92)), (-w, -w, w, -w, (.5, .92))):
        for h in hs:
            put("tower", "bark", log(at(x0, up + h, z0), at(x1, up + h, z1), .038, 1050 + int(h * 30), sides=7, step=.6, ends=False)[0], tone=.75)
    u, k = np.meshgrid(np.linspace(-1, 1, 21), np.linspace(-1, 1, 17), indexing="ij")                 # 앞이 높은 가죽 지붕
    y = up + 1.93 + .16 * u - .10 * (1 - u ** 2) * (1 - k ** 2) + .03 * C.noise(u * 3, k * 3, 4)
    put("tower", "hide", cloth(np.stack([c[0] + ax[0] * u * 1.12 + az[0] * k * 1.12, c[1] + y, c[2] + ax[2] * u * 1.12 + az[2] * k * 1.12], -1), .8), tone=.75)
    for s in (-.24, .24):        # 사다리
        f = at(-w * 1.95, 0, s)
        f[1] = ground(f[0], f[2]) - .1
        put("tower", "log", log(f, at(-w * 1.02, up + .75, s), .035, 1070 + int(s * 9), sides=7, step=.6)[0], tone=.7)
    for i in range(8):
        t = (i + .8) / 10.2
        a, b = at(-w * 1.95 + w * .93 * t * 1.0, 0, -.27), at(-w * 1.95 + w * .93 * t * 1.0, 0, .27)
        g0 = ground(*at(-w * 1.95, 0, 0)[[0, 2]]) - .1
        y = g0 + (c[1] + up + .75 - g0) * t
        put("tower", "log", log([a[0], y, a[2]], [b[0], y, b[2]], .022, 1080 + i, sides=6, step=.4)[0], tone=.8)
    return c, yaw, up


def hall():
    """두목의 자리: 훔친 돛천으로 친 큰 차양과 곰 가죽을 덮은 의자, 판자 상"""
    a = GATE + np.pi + .35
    c = spot(a, 5.55)
    yaw = np.arctan2(-c[0], -c[2])          # 앞(+z)이 마당 한가운데를 본다
    place = lambda part: (lambda v, t, uv, n, s: (v + c, t, uv, n, s))(*turn(part, yaw))
    add = lambda surface, part, tone: put("hall", surface, place(part), tone=tone)
    W, L, F, B = 4.3, 3.1, 2.55, 1.25
    drop = lambda x, z: ground(*(turn((np.array([[x, 0, z]]), None, None, np.zeros((1, 3)), None), yaw)[0][0] + c)[[0, 2]]) - c[1]
    for x in (-W / 2, 0, W / 2):
        for z, h in ((L / 2, F), (-L / 2, B)):
            body, end = log((x, drop(x, z) - .35, z), (x + rnd.normal(0, .04), h + .10, z), .062, int(1100 + x * 9 + z), sides=9, step=.6, size=.5)
            add("bark", body, .8), add("logend", end, .8)
    for z, h in ((L / 2, F), (-L / 2, B)):
        add("bark", log((-W / 2 - .25, h + .02, z), (W / 2 + .25, h + .05, z), .052, 1120 + int(h * 9), sides=8, step=.6, ends=False)[0], .75)
    u, k = np.meshgrid(np.linspace(-1, 1, 49), np.linspace(-1, 1, 33), indexing="ij")       # 기둥 사이에서 처진 천
    hang = (1 - (np.abs(u) * 2 % 1 * 2 - 1) ** 2) * (1 - k ** 2)
    y = (F + B) / 2 + (F - B) / 2 * k + .09 - .22 * hang + .02 * C.noise(u * 4, k * 3, 2)
    tail = np.clip((k - .90) / .10, 0, 1)
    y -= tail * (.26 + .10 * np.sin(u * 17) + .05 * np.sin(u * 41))
    add("sail", cloth(np.stack([u * (W / 2 + .28), y, k * (L / 2 + .16) + tail * .05], -1), .9, np.clip(.75 + .25 * k - .2 * hang + .25 * tail, .4, 1)), .9)
    u, k = np.meshgrid(np.linspace(-1, 1, 41), np.linspace(0, 1, 13), indexing="ij")
    add("sail", cloth(np.stack([u * (W / 2 + .26), (B + .08) * (1 - k) + .05 * k + drop(0, -L / 2) * k, -L / 2 - .16 - .16 * k + .05 * np.sin(u * 14) * k], -1), .9, np.clip(.8 - .4 * k, .3, 1)), .65)
    # 깔개와 의자
    u, k = np.meshgrid(np.linspace(-1, 1, 23), np.linspace(-1, 1, 17), indexing="ij")
    x, z = u * 1.35, k * .95 - .1
    yy = np.array([[drop(p, q) for p, q in zip(r, s)] for r, s in zip(x, z)])
    add("rug", cloth(np.stack([x, yy + .068 + .012 * np.sin(u * 11 + k * 4), z], -1), .7), .9)
    s = np.array([0, drop(0, -.55), -.55])
    for x in (-.36, .36):
        for z, h in ((.28, .66), (-.28, 1.28)):
            body, end = log(s + [x, -.05, z], s + [x, h, z - (.10 if h > 1 else 0)], .048, int(1140 + x * 9 + z * 5), sides=9, step=.4)
            add("log", body, .55), add("logend", end, .7)
        add("log", log(s + [x, .64, -.33], s + [x, .66, .36], .042, 1150, sides=8, step=.4)[0], .55)
        add("log", log(s + [x, .40, -.33], s + [x, .40, .30], .036, 1152, sides=8, step=.4, ends=False)[0], .5)
    for i in range(4):
        add("plank", beam(s + [-.38, .42, -.24 + i * .165], s + [.38, .42, -.24 + i * .165], .155, .035, 1160 + i), .6)
    for i in range(3):
        add("plank", beam(s + [-.36, .66 + i * .21, -.31 - i * .035], s + [.36, .66 + i * .21, -.31 - i * .035], .18, .03, 1165 + i, up=(0, 0, 1)), .6)
    u, k = np.meshgrid(np.linspace(-1, 1, 25), np.linspace(0, 1, 33), indexing="ij")       # 등받이에서 앉는 판을 지나 앞으로 늘어진 털가죽
    path = np.array([[1.36, -.45], [1.30, -.36], [.90, -.31], [.50, -.22], [.47, .10], [.45, .30], [.25, .40], [.06, .46]])
    q = np.interp(k, np.linspace(0, 1, 8), path[:, 0]), np.interp(k, np.linspace(0, 1, 8), path[:, 1])
    edge = .34 + .05 * np.sin(k * 21) + .04 * np.sin(k * 9 + 2)
    add("fur", cloth(np.stack([s[0] + u * edge, s[1] + q[0] + .02 + .012 * np.sin(u * 9 + k * 13), s[2] + q[1] + .015], -1), .45, np.clip(.8 + .2 * np.sin(k * 30 + u * 7), .5, 1)), .85)
    # 통 위에 널을 걸친 상
    for x in (1.15, 1.95):
        b = np.array([x, drop(x, .35), .35])
        r = np.interp(np.linspace(0, 1, 9), [0, .5, 1], [.20, .245, .20])
        a_, k_ = np.meshgrid(np.linspace(0, 2 * np.pi, 21), np.linspace(0, 1, 9), indexing="ij")
        add("timber", C.tube(np.stack([b[0] + np.cos(a_) * r[None] * (1 + .012 * np.sign(np.sin(a_ * 9))), b[1] + k_ * .66, b[2] + np.sin(a_) * r[None]], -1), np.stack([0 * a_ + b[0], b[1] + k_ * .66, 0 * a_ + b[2]], -1), .6), .7)
        for h in (.09, .22, .46, .59):
            for j in range(12):
                g0, g1 = j * .5236, (j + 1) * .5236
                R = np.interp(h / .66, [0, .5, 1], [.20, .245, .20]) + .006
                add("iron", beam(b + [np.cos(g0) * R, h, np.sin(g0) * R], b + [np.cos(g1) * R, h, np.sin(g1) * R], .008, .035, 2, wear=.0005), .8)
    t0 = drop(1.55, .35) + .70
    for i in range(4):
        add("plank", beam([.80, t0, .08 + i * .19], [2.34, t0 + .01, .08 + i * .19], .182, .035, 1190 + i), rnd.uniform(.5, .8))
    return c, yaw, float(t0)


def goods():
    """훔친 짐: 궤짝과 자루, 통"""
    spots = []
    for a, r, k in ((GATE + 2.05, 6.7, 0), (GATE - .92, 6.6, 1)):
        c = spot(a, r)
        start = {q: len(p) for q, p in H.S.items()}
        name = "goods%d" % k
        if k == 0:
            C.scanned(name, "wooden_crate_01", 900, (0, -.02, 0), .2, 1.15, "wooden_crate_01", .75)
            C.scanned(name, "wooden_crate_01", 900, (.72, -.03, .22), 1.1, 1.05, "wooden_crate_01", .65)
            C.scanned(name, "wooden_crate_01", 900, (.30, .52, .06), .6, .95, "wooden_crate_01", .8, .04)
            C.sack(name, (-.62, -.03, .35), .50, .66, .4, 31), C.sack(name, (-.45, -.03, .82), .44, .52, 1.9, 32, .15, .7), C.sack(name, (.28, -.03, .85), .46, .56, 3.0, 33, -.1, .85, "linen")
        else:
            C.sack(name, (0, -.03, 0), .54, .72, .8, 41), C.sack(name, (.52, -.03, .16), .47, .60, 2.6, 42, .12, .8, "linen"), C.sack(name, (-.42, -.03, .40), .44, .50, .1, 43, -.12, .7)
            C.scanned(name, "wicker_basket_01", 1600, (.35, -.01, .72), .9, 1.05, "wicker_basket_01", .75)
            C.scanned(name, "wooden_crate_01", 900, (-.95, -.03, -.10), .5, 1.1, "wooden_crate_01", .7)
        yaw = np.arctan2(-c[0], -c[2])
        for q, parts in H.S.items():
            if q[0] == name:
                for i in range(start.get(q, 0), len(parts)):
                    v, t, uv, n, s = turn(parts[i], yaw)
                    parts[i] = (v + c, t, uv, n, s)
        spots.append((c, yaw))
    return spots


def rack():
    """창을 기대 세우는 시렁. 창은 게임에서 꽂는다"""
    c = spot(GATE - 2.12, 7.35)
    yaw = np.arctan2(-c[0], -c[2])
    place = lambda part: (lambda v, t, uv, n, s: (v + c, t, uv, n, s))(*turn(part, yaw))
    for x in (-.85, .85):
        for z in (-.26, .26):
            put("rack", "bark", place(log((x, -.25, z), (x, 1.18, z * .12), .036, int(1300 + x * 5 + z * 9), sides=7, step=.4)[0]), tone=.7)
    for h, z in ((1.08, 0), (.30, .19)):
        put("rack", "bark", place(log((-1.02, h, z), (1.02, h + .02, z), .036, 1310 + int(h * 9), sides=7, step=.4)[0]), tone=.8)
    return c, yaw


def yard():
    """짓밟혀 풀이 없어진 마당. 땅을 따라 얇게 덮고 가장자리는 흙 속으로 들어간다"""
    a, k = np.meshgrid(np.linspace(0, 2 * np.pi, 73), np.linspace(0, 1, 25), indexing="ij")
    r = (ring(a) - .35 + .22 * np.sin(a * 7) + .15 * np.sin(a * 13 + 1)) * k
    x, z = np.cos(a) * r, np.sin(a) * r
    way = 0.0
    y = P.height(MIDDLE[0] + x, MIDDLE[1] + z) - BASE + np.interp(k, [0, .86, .97, 1], [.035, .035, -.03, -.12]) + way
    y += .010 * C.noise(x * 1.7, z * 1.7, 5) * (k < .9)
    flat = lambda part: (part[0], part[1], part[0][:, [0, 2]] / 1.7, part[3], part[4])       # 바닥의 그림은 위에서 내려다본 대로
    put("yard", "mud", flat(cloth(np.stack([x, y, z], -1), 1.6, np.clip(.72 + .3 * C.noise(x * .6, z * .6, 7), .45, 1))), tone=.9)
    s = np.linspace(0, 1, 23)            # 문에서 숲으로 나가는 발자국 길
    p0, out = spot(GATE), np.array([np.cos(GATE), np.sin(GATE)])
    side_ = np.array([-out[1], out[0]])
    u, w = np.meshgrid(np.linspace(-1, 1, 9), s, indexing="ij")
    wide = 1.25 - .75 * w + .12 * np.sin(w * 17)
    bend = .9 * np.sin(w * 2.6)
    x = p0[0] + out[0] * (w * 6.2 - 1.0) + side_[0] * (u * wide + bend)
    z = p0[2] + out[1] * (w * 6.2 - 1.0) + side_[1] * (u * wide + bend)
    y = P.height(MIDDLE[0] + x, MIDDLE[1] + z) - BASE + .038 - .11 * np.abs(u) ** 3 - .14 * np.clip((w - .7) / .3, 0, 1) ** 2
    put("yard", "mud", flat(cloth(np.stack([x, y, z], -1), 1.6, np.full(x.shape, .8))), tone=.85)


def clear():
    """소굴 안과 문 앞의 나무를 걸어갈 수 없는 숲으로 옮기고, 마당의 풀을 치운다. 울타리 바깥은 그대로다"""
    path = os.path.join(HERE, "../../game/forest/plan.json")
    d = json.load(open(path))
    g = np.random.default_rng(47)
    fir = {k: np.array(d["plants"][k]).reshape(-1, 6) for k in ("fir_a", "fir_b")}
    every = np.concatenate([q[:, [0, 2]] for q in fir.values()])
    out = MIDDLE + np.array([np.cos(GATE), np.sin(GATE)]) * 10.5

    def inside(x, z, more=0.0):
        a = np.arctan2(z - MIDDLE[1], x - MIDDLE[0])
        return np.hypot(x - MIDDLE[0], z - MIDDLE[1]) < ring(a) + more
    moved = 0
    for q in fir.values():
        for i in np.where(inside(q[:, 0], q[:, 2], .9) | (np.hypot(q[:, 0] - out[0], q[:, 2] - out[1]) < 2.6))[0]:
            while True:
                p = np.array([g.uniform(P.WEST + 5, P.WALK[0] - 1.5), g.uniform(-128, -66)])
                if P.may_grow(*p[:, None])[0] and np.min(np.hypot(*(every - p).T)) > 1.9:
                    break
            q[i, [0, 2]] = p
            q[i, 1] = float(P.height(*p[:, None])[0]) - .1
            every = np.vstack([every, p])
            moved += 1
    for k, q in fir.items():
        d["plants"][k] = [round(float(a), 3) for a in q.ravel()]
    gone = {}
    for k, wide in (("fern", 6), ("sapling", 6), ("tuft", 6), ("stone", 6), ("boulder", 6), ("log", 6), ("stump", 6)):
        q = np.array(d["plants"][k])
        w = STRIDE.get(k, wide)
        q = q.reshape(-1, w)
        door = MIDDLE + np.array([np.cos(GATE), np.sin(GATE)]) * 12.0      # 문 앞도 틔운다
        on = (inside(q[:, 0], q[:, 2], .15 if k in ("fern", "tuft") else .8) | (k not in ("tuft", "stone")) & (np.hypot(q[:, 0] - door[0], q[:, 2] - door[1]) < 3.6)) & ~((k == "tuft") & (g.random(len(q)) < .05))
        gone[k] = int(on.sum())
        d["plants"][k] = [round(float(a), 3) for a in q[~on].ravel()]
    for k, q in d["grow"].items():
        q = np.array(q).reshape(-1, 6)
        on = inside(q[:, 0], q[:, 2], .3)
        gone[k] = int(on.sum())
        d["grow"][k] = [round(float(a), 3) for a in q[~on].ravel()]
    json.dump(d, open(path, "w"), separators=(",", ":"))
    print("옮긴 나무", moved, "치운 것", gone)


STRIDE = {}
if __name__ == "__main__":
    if sys.argv[1:] == ["clear"]:
        clear()
        sys.exit()
    H.S.clear()
    wall(), gate(), yard()
    t, h, g, r = tower(), hall(), goods(), rack()
    where = lambda c: [round(float(k), 3) for k in np.asarray(c) + [MIDDLE[0], BASE, MIDDLE[1]]]
    os.makedirs(os.path.join(HERE, "../../game/den/models"), exist_ok=True)
    C.save("den/models/den.glb")
    shut = [[round(float(np.cos(a) * ring(a)), 3), round(float(np.sin(a) * ring(a)), 3)] for a in np.linspace(0, 2 * np.pi, 41)[:-1]]
    beds = [(GATE + 1.36, 6.3, .15), (GATE + 2.68, 6.5, -.25), (GATE - 1.50, 6.3, -.1)]                   # 천막. 모형은 야영지의 것(camp.glb)
    tents = [[where(spot(a, r)), round(float(np.arctan2(-np.cos(a), -np.sin(a)) + t), 4)] for a, r, t in beds]
    json.dump({"tents": tents, "middle": where([0, 0, 0]), "gate": where(spot(GATE)), "gate_yaw": round(float(GATE), 4), "slip": where(spot(GAP)), "ring": shut, "open": OPEN, "gap": SLIP, "gap_yaw": round(float(GAP), 4),
               "tower": [where(t[0]), round(float(t[1]), 4), t[2]], "hall": [where(h[0]), round(float(h[1]), 4), round(h[2], 3)], "goods": [[where(c), round(float(y), 4)] for c, y in g], "rack": [where(r[0]), round(float(r[1]), 4)]},
              open(os.path.join(HERE, "../../game/den/plan.json"), "w"), separators=(",", ":"))
