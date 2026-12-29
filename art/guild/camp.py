"""고블린의 살림과, 트롤이 부순 수레.

/root/bv/bin/python art/guild/camp.py   -> game/guild/models/camp.glb
마디 이름은 <조각>__<재질>, 원점은 땅이고 y가 위다. 짜 맞추는 방법은 통나무집(art/house/house.py)과 같다.
조각: tent 천막, fire 모닥불 자리와 솥, loot 훔쳐 온 것 더미, scare 훔쳐 온 허수아비, stump 고기 써는 그루터기, cart 부서진 수레, wheel 떨어진 바퀴
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "../house"), os.path.join(HERE, "../forest")]
import glb                              # noqa: E402
import house as H                       # noqa: E402

H.S.clear()
put, log, beam, turn, cloth, stone = H.put, H.log, H.beam, H.turn, H.cloth, H.stone
noise = lambda x, y, s: np.sin(x * 3.1 + s) * np.sin(y * 4.3 + s * 2) * .5 + np.sin(x * 7.7 - s + y * 2.1) * .3 + np.sin(y * 11.3 + x * 5.1 + s * 3) * .2


def stick(piece, a, b, r, seed, surface="bark"):
    body, _ = log(a, b, r, seed, sides=8, step=.22, ends=False, size=.5)
    end = log(a, b, r, seed, sides=8, step=.22, size=.5)[1]
    v, t, uv, n, s = body
    k = np.sin(v[:, 1] * 6 + seed) * r * .5                 # 곧은 나무는 쓰지 않는다
    put(piece, surface, (v + np.c_[k, 0 * k, k * .7], t, uv, n, s))
    put(piece, "logend", end)


def rope(piece, a, b, sag=.05, r=.007):
    a, b = np.asarray(a, float), np.asarray(b, float)
    s = np.linspace(0, 1, 9)
    P = a + (b - a) * s[:, None] - np.outer(4 * s * (1 - s), [0, sag, 0])
    for i in range(8):
        put(piece, "sack", log(P[i], P[i + 1], r, 5, sides=5, ends=False)[0], tone=.6)


def tent(front, back, wide, long, seed):
    """막대 네 개와 마룻대에 해진 가죽과 자루 천을 걸쳤다. 앞(+z)은 트여 있다"""
    g = np.random.default_rng(seed)
    for z, h in ((long / 2, front), (-long / 2, back)):
        for s in (-1, 1):
            foot = np.array([s * wide / 2 * .92, -.25, z + .05 * s])
            stick("tent", foot, [-s * .16, h + .22, z], .026, seed + int(z * 10) + s)
        for i in range(3):          # 묶은 끈
            put("tent", "sack", log((-.05, h - .02 + i * .017, z - .03), (.05, h + .01 + i * .017, z + .035), .012, i, sides=5, ends=False)[0], tone=.55)
    stick("tent", (0, front + .02, long / 2 + .22), (0, back + .02, -long / 2 - .18), .024, seed + 9)
    u, w = np.meshgrid(np.linspace(-1, 1, 45), np.linspace(-1, 1, 37), indexing="ij")
    a = np.abs(u)
    top = front + (back - front) * (.5 - w / 2)
    hem = .06 + .10 * noise(u * 2, w * 6, seed) + .07 * np.sin(w * 19 + np.sign(u) * 2)            # 아랫단이 들쭉날쭉하다
    sag = .13 * np.sin(np.pi * a) * (1 - w ** 2) + .025 * noise(u * 3, w * 4, seed + 1)
    y = top * (1 - a) + hem * a - sag * .8 + .02
    x = np.sign(u) * (a * wide / 2 * 1.05) * (1 + .03 * np.sin(w * 13)) - np.sign(u) * sag * .55
    z = w * (long / 2 + .13) + .05 * noise(w, u * 5, seed + 2) + .04 * a * np.sin(u * 5)
    ao = np.clip(.62 + .4 * (1 - a) + .2 * noise(u * 4, w * 3, seed), .4, 1)
    put("tent", "hide", cloth(np.stack([x, y, z], -1), .8, ao), tone=.95)
    # 뒤를 막은 자락
    u, w = np.meshgrid(np.linspace(-1, 1, 15), np.linspace(0, 1, 13), indexing="ij")
    put("tent", "hide", cloth(np.stack([u * wide / 2 * w * .98, back * (1 - w) + .04 * w, -long / 2 - .05 - .05 * np.sin(w * 3 + u * 4) * w], -1), .8, np.clip(1 - .4 * w, .4, 1)), tone=.70)
    # 기운 자국
    for i in range(5):
        s, c0, c1, q = g.choice((-1, 1)), g.uniform(.25, .75), g.uniform(-.7, .6), g.uniform(.10, .17)
        u, w = np.meshgrid(np.linspace(-q, q, 7) * 1.3, np.linspace(-q, q, 7), indexing="ij")
        aa, ww = c0 + u + .02 * np.sin(w * 60), c1 + w * 1.4 + .02 * np.sin(u * 50)
        sg = .13 * np.sin(np.pi * aa) * (1 - ww ** 2) + .025 * noise(s * aa * 3, ww * 4, seed + 1)
        tp = front + (back - front) * (.5 - ww / 2)
        hm = .06 + .10 * noise(s * aa * 2, ww * 6, seed) + .07 * np.sin(ww * 19 + s * 2)
        P = np.stack([s * (aa * wide / 2 * 1.05) * (1 + .03 * np.sin(ww * 13)) - s * sg * .55, tp * (1 - aa) + hm * aa - sg * .8 + .02, ww * (long / 2 + .13) + .05 * noise(ww, s * aa * 5, seed + 2) + .04 * aa * np.sin(s * aa * 5)], -1)
        put("tent", ("sack", "linen", "wool")[i % 3], cloth(P + [s * .012, .012, 0], .5), tone=(.75, .45, .55)[i % 3])
    # 깔고 자는 것: 짚과 훔친 담요
    v, t, uv, n, s = H.pillowy(wide * .62, long * .8, .12, seed, 14, 18, .5, .02)
    put("tent", "straw", (v + [.02, .02, -.05], t, uv, n, s * .7), tone=.8)
    x, z = np.meshgrid(np.linspace(-.34, .30, 14), np.linspace(-.55, .28, 18), indexing="ij")
    put("tent", "wool", cloth(np.stack([x + .03 * np.sin(z * 9), .15 + .018 * np.sin(x * 21 + z * 8) + .014 * np.sin(z * 25), z + .03 * np.sin(x * 11)], -1), .5), tone=.6)


def fire():
    g = np.random.default_rng(3)
    for i in range(11):
        a = i / 11 * 6.283 + g.normal(0, .06)
        w = g.uniform(.15, .24)
        put("fire", "rock", turn(stone((w, w * .8, w * .85), 40 + i), a, (np.cos(a) * .47, .03, np.sin(a) * .47)), tone=g.uniform(.45, .8))
    x, z = np.meshgrid(np.linspace(-1, 1, 15), np.linspace(-1, 1, 15), indexing="ij")
    r = np.minimum(np.hypot(x, z), 1)
    put("fire", "ash", cloth(np.stack([x * .43, .035 + .04 * (1 - r ** 2) + .012 * noise(x * 6, z * 6, 1), z * .43], -1), .5), tone=1.0)
    for i in range(6):
        a = i * 1.047 + .2
        p = np.array([np.cos(a), 0, np.sin(a)])
        body, end = log(p * .40 + [0, .07, 0], p * .03 + [0, .19 + .02 * (i % 2), 0], .040, 60 + i, sides=9, step=.12, size=.4)
        put("fire", "char", body, tone=.9), put("fire", "char", end, tone=.6)
    # 솥걸이와 솥
    for s in (-1, 1):
        stick("fire", (s * .74, -.25, .04), (s * .70, 1.02, 0), .024, 70 + s)
        stick("fire", (s * .70, .93, 0), (s * .70 + s * .03, 1.13, .09), .016, 74 + s)
    stick("fire", (-.86, 1.04, .01), (.88, 1.03, 0), .019, 78)
    v, t, uv, n = glb.decimate(next(iter(glb.scan("brass_pot_01").values())), 1500)
    lo, hi = v.min(0), v.max(0)
    k = .36 / (hi - lo)[0]
    c = (lo + hi) / 2
    base = .50
    put("fire", "pot", ((v - [c[0], lo[1], c[2]]) * k + [0, base, 0], H.fix(v, t, n), uv, n, np.ones(len(v))), tone=.55)
    top = base + (hi - lo)[1] * k
    for s in (-1, 1):
        rope("fire", (s * .15, top - .03, 0), (s * .02, 1.03, 0), 0, .005)
    for i, (x, z, l) in enumerate(((1.25, .55, .95), (-1.15, .75, 1.05), (.2, -1.35, 1.1))):       # 걸터앉는 통나무
        a = np.arctan2(z, x) + np.pi / 2
        d = np.array([np.cos(a), 0, np.sin(a)]) * l / 2
        body, end = log(np.array([x, .10, z]) - d, np.array([x, .11, z]) + d, .125, 80 + i, sides=11, step=.2, size=.7)
        put("fire", "bark", body), put("fire", "logend", end)
    for i in range(9):              # 먹다 버린 뼈 대신 순무 꼭지와 장작 조각
        a, r = g.uniform(0, 6.28), g.uniform(.65, 1.15)
        p = np.array([np.cos(a) * r, .02, np.sin(a) * r])
        put("fire", "logend" if i % 2 else "bark", beam(p, p + np.array([g.normal(0, .08), .008, g.normal(0, .08)]), .035, .02, i))


def tube(P, middle, size, ao=None):
    """둥글게 만 천. 겉이 늘 바깥을 본다"""
    v, t, uv, n, s = cloth(P, size, ao)
    n = np.where((n * (v - np.asarray(middle).reshape(-1, 3))).sum(1, keepdims=True) < 0, -n, n)
    return v, H.fix(v, t, n), uv, n, s


def sack(piece, at, w, h, yaw, seed, lean=0.0, tone=.9, surface="sack"):
    """배가 부른 자루. 목을 끈으로 묶었다"""
    a, k = np.meshgrid(np.linspace(0, 2 * np.pi, 25), np.linspace(0, 1, 22), indexing="ij")
    r = np.interp(k, [0, .04, .16, .45, .72, .84, .88, .93, 1], [0, .40, .49, .50, .37, .15, .09, .13, .19]) * w
    r = r * (1 + .07 * np.sin(a * 3 + seed) * np.sin(k * 5) + .05 * np.sin(a * 7 + k * 9 + seed) * k + .10 * np.sin(a * 9) * (k > .8))
    y = np.interp(k, [0, .04, .16, .45, .72, .84, .88, .93, 1], [0, .0, .10, .42, .72, .84, .88, .93, 1]) * h
    P = np.stack([np.cos(a) * r + lean * y * y / h, y, np.sin(a) * r * .86], -1)
    ao = np.clip(.45 + k * 1.2, .45, 1) * np.where((k > .84) & (k < .91), .6, 1)
    v, t, uv, n, s = cloth(P, .5, ao)
    out = v - [0, h * .4, 0]
    n = np.where((n * out).sum(1, keepdims=True) < 0, -n, n)
    put(piece, surface, turn((v, H.fix(v, t, n), uv, n, s), yaw, at), tone=tone)
    q = np.linspace(0, 6.283, 13)
    for i in range(12):
        p = [np.array([np.cos(b) * .10 * w + lean * .77 * h, h * .88, np.sin(b) * .09 * w]) for b in (q[i], q[i + 1])]
        put(piece, "hide", turn(log(p[0], p[1], .008, 3, sides=5, ends=False)[0], yaw, at), tone=.6)


def turnip(piece, at, r, seed):
    g = np.random.default_rng(seed)
    a, k = np.meshgrid(np.linspace(0, 6.2832, 13), np.linspace(0, 1, 10), indexing="ij")
    y = np.interp(k, [0, .15, .5, .85, 1], [-1.5, -.9, 0, .72, .8]) * r
    q = np.interp(k, [0, .15, .5, .85, 1], [.02, .45, 1, .5, .0]) * r
    P = np.stack([np.cos(a) * q, y, np.sin(a) * q], -1)
    v, t, uv, n, s = cloth(P, .3)
    n = np.where((n * v).sum(1, keepdims=True) < 0, -n, n)
    tilt = g.uniform(0, 6.28)
    c, k2 = np.cos(1.3), np.sin(1.3)
    R = np.array([[1, 0, 0], [0, c, -k2], [0, k2, c]])
    put(piece, "turnip", turn((v @ R.T, H.fix(v @ R.T, t, n @ R.T), uv, n @ R.T, s), tilt, at), tone=g.uniform(.8, 1))


def scanned(piece, name, target, at, yaw, scale, surface, tone=1.0, tilt=0.0):
    v, t, uv, n = glb.decimate(max(glb.scan(name).values(), key=lambda part: len(part[1])), target)
    lo, hi = v.min(0), v.max(0)
    v = (v - [(lo + hi)[0] / 2, lo[1], (lo + hi)[2] / 2]) * scale
    c, k = np.cos(tilt), np.sin(tilt)
    R = np.array([[c, -k, 0], [k, c, 0], [0, 0, 1]])
    v, n = v @ R.T, n @ R.T
    put(piece, surface, turn((v, H.fix(v, t, n), uv, n, np.clip(.55 + (v[:, 1] - v[:, 1].min()) * 2.5, 0, 1)), yaw, at), tone=tone)


def loot():
    sack("loot", (0, -.02, 0), .52, .70, .3, 1), sack("loot", (.50, -.02, .12), .46, .58, 1.4, 2, .12, .75), sack("loot", (-.12, -.02, .47), .42, .50, 2.2, 3, -.15, .82, "linen")
    scanned("loot", "wooden_crate_01", 900, (-.66, -.02, -.05), .35, 1.0, "wooden_crate_01", .75)
    scanned("loot", "wicker_basket_01", 1600, (.62, -.01, .68), .5, 1.0, "wicker_basket_01", .8, .12)
    for i, (x, y, z) in enumerate(((.55, .20, .66), (.66, .21, .72), (.62, .24, .60), (.28, .055, .85), (.05, .05, .95), (.93, .05, .42), (-.36, .05, .80), (.42, .05, 1.02))):
        turnip("loot", (x, y, z), .062 - .006 * (i % 3), i)


def scare():
    """발터의 밭에서 통째로 뽑아 온 허수아비"""
    stick("scare", (0, -.4, 0), (.05, 1.75, .02), .03, 200, "log")
    stick("scare", (-.62, 1.24, 0), (.66, 1.33, .03), .022, 201, "log")
    a, k = np.meshgrid(np.linspace(0, 6.2832, 21), np.linspace(0, 1, 15), indexing="ij")
    r = np.interp(k, [0, .5, .9, 1], [.27, .20, .17, .07]) * (1 + .10 * np.sin(a * 5 + k * 4))
    y = .72 + k * .68 + .05 * np.sin(a * 3) * (k < .05)
    put("scare", "sack", cloth(np.stack([np.cos(a) * r + .035, y, np.sin(a) * r * .7], -1), .5, np.clip(.6 + k * .5, 0, 1)), tone=.62)
    for s in (-1, 1):
        a, k = np.meshgrid(np.linspace(0, 6.2832, 13), np.linspace(0, 1, 9), indexing="ij")
        r = .075 + .035 * k + .012 * np.sin(a * 4 + k * 6)
        x = s * (.12 + k * .42) + .035
        y = 1.285 + .035 * s * k - .03 * k
        fold = .010 * np.sin(k * 16 + a * 2)
        put("scare", "sack", tube(np.stack([x, y + np.cos(a) * (r + fold) - .035 * k * (np.cos(a) < 0), np.sin(a) * (r + fold)], -1), np.stack([x, y, 0 * x], -1), .5), tone=.55)
        g = np.random.default_rng(5 + s)
        for i in range(12):
            p = np.array([s * .53 + .035, 1.28 + .035 * s, 0]) + g.normal(0, .03, 3) * [0, 1, 1]
            put("scare", "straw", log(p, p + np.array([s * g.uniform(.10, .2), g.normal(-.03, .04), g.normal(0, .04)]), .004, i, sides=4, ends=False)[0], tone=.9)
    a, k = np.meshgrid(np.linspace(0, 6.2832, 19), np.linspace(0, 1, 13), indexing="ij")
    r = np.sin(np.clip(k * .95 + .05, 0, 1) * np.pi) ** .6 * .125 * (1 + .05 * np.sin(a * 3 + 1) + .05 * np.sin(a * 11) * (k < .25) + .03 * np.sin(k * 14 + a))
    v, t, uv, n, s = cloth(np.stack([np.cos(a) * r + .045, 1.40 + k * .27, np.sin(a) * r], -1), .4)
    n = np.where((n * (v - [.045, 1.53, 0])).sum(1, keepdims=True) < 0, -n, n)
    put("scare", "sack", (v, H.fix(v, t, n), uv, n, s), tone=.95)
    for x in (-.045, .045):          # 숯으로 그린 눈
        for q in (-1, 1):
            put("scare", "char", beam((.045 + x - .016, 1.55 - .016 * q, .119), (.045 + x + .016, 1.55 + .016 * q, .119), .007, .008, 4), tone=.4)
    put("scare", "char", beam((-.005, 1.475, .118), (.10, 1.483, .116), .010, .010, 4), tone=.4)
    a, k = np.meshgrid(np.linspace(0, 6.2832, 25), np.linspace(0, 1, 11), indexing="ij")
    r = np.interp(k, [0, .45, .55, 1], [.27, .135, .125, .03])
    y = np.interp(k, [0, .45, .55, 1], [1.605, 1.635, 1.66, 1.83]) + .025 * np.sin(a * 2 + 1) * (k < .4) * (1 - k * 2)
    put("scare", "straw", cloth(np.stack([np.cos(a) * r + .05 + .05 * k, y, np.sin(a) * r], -1), .35), tone=.75)


def stump():
    v, t, uv, n = glb.decimate(glb.scan("tree_stump_01")["tree_stump_01"], 1600)
    lo, hi = v.min(0), v.max(0)
    k = .80 / (hi - lo)[0]
    put("stump", "tree_stump_01", ((v - [(lo + hi)[0] / 2, lo[1], (lo + hi)[2] / 2]) * k + [0, -.04, 0], H.fix(v, t, n), uv, n, np.ones(len(v))), tone=.9)


def wheel(piece, at, tilt, yaw, R=.52, broken=0):
    parts = []
    m = 14
    for i in range(m):
        if broken and i in range(2, 2 + broken):
            continue
        a, b = i / m * 6.2832, (i + 1) / m * 6.2832 - .012
        parts.append(("timber", beam((np.cos(a) * R, 0, np.sin(a) * R), (np.cos(b) * R, 0, np.sin(b) * R), .075, .07, i, wear=.001), .8 + .1 * (i % 3)))
        parts.append(("iron", beam((np.cos(a) * (R + .043), 0, np.sin(a) * (R + .043)), (np.cos(b) * (R + .043), 0, np.sin(b) * (R + .043)), .010, .066, i, wear=.0005), .8))
    for i in range(10):
        a = (i + .5) / 10 * 6.2832
        far = R * (.45 if broken and i in range(1, 1 + broken) else .95)
        parts.append(("timber", beam((np.cos(a) * .07, 0, np.sin(a) * .07), (np.cos(a) * far, 0, np.sin(a) * far), .045, .045, 40 + i, wear=.001), .9))
    b, e = log((0, -.11, 0), (0, .11, 0), .085, 3, sides=14)
    parts += [("log", b, .6), ("logend", e, .6)]
    c, k = np.cos(tilt), np.sin(tilt)
    M = np.array([[1, 0, 0], [0, c, -k], [0, k, c]])
    for surface, (v, t, uv, n, s), tone in parts:
        put(piece, surface, turn((v @ M.T, t, uv, n @ M.T, s), yaw, at), tone=tone)


def cart():
    """옆으로 자빠진 수레. 한쪽 널이 부러져 짐이 쏟아졌다"""
    g = np.random.default_rng(11)
    first = {k: len(v) for k, v in H.S.items()}
    L, W = 2.1, 1.15
    for i in range(6):
        x = -W / 2 + (i + .5) * W / 6
        cut = L / 2 if i not in (3, 4) else g.uniform(.1, .5)
        put("cart", "plank", beam((x, 0, -L / 2), (x, 0, cut), W / 6 - .008, .035, 300 + i), tone=g.uniform(.6, .9))
    for s in (-1, 1):
        put("cart", "timber", beam((s * .36, -.07, -L / 2 - .05), (s * .36, -.07, L / 2 + (1.25 if s < 0 else .35)), .09, .10, 310 + s))
        for h in range(3):
            if s > 0 and h == 2:
                continue
            put("cart", "plank", beam((s * W / 2, .12 + h * .16, -L / 2), (s * W / 2, .12 + h * .16, L / 2 if not (s > 0 and h) else .2), .03, .15, 320 + h + s, up=(0, 1, 0)), tone=g.uniform(.6, .9))
        for z in (-.95, 0, .95):
            put("cart", "timber", beam((s * (W / 2 + .03), -.05, z), (s * (W / 2 + .03), .55 if s < 0 else .32, z), .05, .06, 330 + int(z * 4), up=(0, 0, 1)))
    for h in range(3):
        put("cart", "plank", beam((-W / 2, .12 + h * .16, -L / 2), (W / 2, .12 + h * .16, -L / 2), .03, .15, 340 + h), tone=g.uniform(.6, .9))
    put("cart", "timber", beam((-W / 2 - .28, -.16, .1), (W / 2 + .28, -.16, .1), .08, .08, 345))
    wheel("cart", (-W / 2 - .17, -.16, .1), np.pi / 2, np.pi / 2)
    # 통째로 옆으로 기울인다
    c, k = np.cos(-1.02), np.sin(-1.02)
    M = np.array([[c, -k, 0], [k, c, 0], [0, 0, 1]])
    for key, parts in H.S.items():
        if key[0] == "cart":
            for i in range(first.get(key, 0), len(parts)):
                v, t, uv, n, col = parts[i]
                parts[i] = (v @ M.T + [0, .47, 0], t, uv, n @ M.T, col)
    for i in range(9):              # 흩어진 널조각
        p = np.array([g.uniform(.5, 1.9), .025, g.uniform(-1.2, 1.5)])
        a, l = g.uniform(0, 6.28), g.uniform(.25, .75)
        put("cart", "plank", beam(p, p + np.array([np.cos(a) * l, g.uniform(-.01, .05), np.sin(a) * l]), .13, .03, 360 + i), tone=g.uniform(.55, .9))
    sack("cart", (1.05, -.02, .3), .50, .64, .5, 11, .22, .85), sack("cart", (1.45, -.02, -.35), .46, .55, 2.0, 12, .3, .75)
    scanned("cart", "wooden_crate_01", 900, (.95, .02, -.95), .8, 1.0, "wooden_crate_01", .8, .25)


def save(path, skip=()):
    m = glb.Model()
    names = sorted({s for p, s in H.S if p not in skip})
    m.j["materials"] = [{"name": n} for n in names]
    for (piece, surface), parts in H.S.items():
        if piece in skip:
            continue
        o, V = 0, [[] for _ in range(5)]
        for p in parts:
            for box, a, k in zip(V, p, (0, 1, 0, 0, 0)):
                box.append(a + o if k else a)
            o += len(p[0])
        v, t, uv, n, c = (np.concatenate(a) for a in V)
        n = n / (np.linalg.norm(n, axis=1)[:, None] + 1e-9)
        m.add(f"{piece}__{surface}", v, t, uv, n, c)
        m.j["meshes"][-1]["primitives"][0]["material"] = names.index(surface)
        print(f"{piece}__{surface}", len(t), v.min(0).round(2), v.max(0).round(2))
    m.save(os.path.join(HERE, "../../game", path))


if __name__ == "__main__":
    tent(1.42, 1.02, 1.75, 1.85, 21)
    fire(), loot(), scare(), stump(), cart()
    wheel("wheel", (0, .06, 0), .10, 0, broken=3)
    save("guild/models/camp.glb")
