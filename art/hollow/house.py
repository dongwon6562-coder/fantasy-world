"""천 년 묵은 전나무의 밑동을 파서 만든 스승의 집.

bv python art/hollow/house.py   -> game/hollow/models/house.glb
마디 이름은 <조각>__<재질>. 원점은 문지방 높이의 땅이고 문은 +z를 본다. 짜 맞추는 방법은 통나무집(art/house/house.py)과 같다.
조각: tree 고목과 문틀, room 방 안의 것, leaf 문짝, lamp 문가의 등, bench 연못가의 걸상, beds 약초밭, bloom 연못 섬의 흰 꽃
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "../house"), os.path.join(HERE, "../forest"), os.path.join(HERE, "../alley")]
import glb                              # noqa: E402
import house as H                       # noqa: E402
from geo import fbm, noise              # noqa: E402

H.S.clear()
put, log, beam, turn, cloth, stone = H.put, H.log, H.beam, H.turn, H.cloth, H.stone
INNER, CEILING, FLOOR = 2.12, 2.62, .10
DOOR, TOP = .50, 2.02                              # 문의 반폭, 높이
WINDOWS = [(1.32, 1.52, .33), (-1.42, 1.60, .30), (2.75, 3.75, .26)]          # 돌아간 각도(문에서), 높이, 반지름


def block(size, seed, sub=2):
    """켜로 쪼개진 납작하고 모난 돌. art/mountain/things.py와 같다"""
    v, t, uv, n, s = stone((2, 2, 2), seed, sub=sub)
    g = np.random.default_rng(seed + 1)
    v = np.sign(v) * np.abs(v / np.abs(v).max(0)) ** .42
    v = v * (1 + .10 * np.sin(v[:, [1, 2, 0]] * 2.3 + g.uniform(0, 6, 3)))
    v[:, 1] += .16 * v[:, 0] * g.normal() + .12 * v[:, 2] * g.normal()
    v = v / np.abs(v).max(0) * np.array(size) / 2
    f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    n = np.zeros_like(v)
    for i in range(3):
        np.add.at(n, t[:, i], f)
    n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9
    side = np.abs(n).argmax(1)
    uv = np.stack([np.where(side == 0, v[:, 2], v[:, 0]), np.where(side == 1, v[:, 2], v[:, 1])], -1) / .8 + g.random(2) * 5
    return v, H.fix(v, t, n), uv, n, np.clip(.62 + .38 * n[:, 1], .35, 1)


smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def radius(a, y):
    """고목의 겉. a는 문(+z)에서 +x 쪽으로 잰 각도"""
    x, z = np.sin(a) * 2, np.cos(a) * 2
    lean = 2.62 - .13 * np.maximum(y, 0) + .012 * np.maximum(y, 0) ** 2
    lobes = 0
    for c, w, s in ((.62, .26, 1.0), (-.70, .30, .85), (1.75, .28, .9), (-1.75, .24, .72), (2.55, .30, 1.2), (-2.60, .28, 1.0), (3.14, .2, .7)):
        d = np.angle(np.exp(1j * (a - c - .10 * np.sin(y * 1.1 + c))))
        lobes = lobes + s * np.exp(-(d / (w * (1 + .25 * np.maximum(y, 0)))) ** 2)
    r = lean + lobes * (.95 * np.exp(-np.maximum(y + .25, 0) / .55) + .24 * np.exp(-np.maximum(y, 0) / 3.2))
    warp = 1.6 * fbm(x * .8, y * .30 + z * .8, 91, 3)
    k = a * 21 / (2 * np.pi) * 2 * np.pi / 2.0
    ridge = np.abs(np.sin(k + warp * 2.2 + .5 * np.sin(y * .9)))
    fine = np.abs(np.sin(k * 2.6 + warp * 5 + y * .4))
    r = r + .27 * (ridge ** .8 - .55) + .08 * (fine - .5) + .16 * fbm(x * 1.6 + 5, y * .8 + z * 1.6, 92, 3)
    flat = smooth(.95, .62, np.abs(np.angle(np.exp(1j * a))) * 2.5 / 1.0) * smooth(2.9, 2.2, y)       # 문 둘레는 고르다
    return r * (1 - flat) + (2.52 + .02 * fine) * flat


def crest(a):
    """부러진 꼭대기의 높이"""
    return 6.2 + 1.1 * np.sin(a + 2.4) + .55 * np.sin(a * 3 + 1) + .40 * np.abs(np.sin(a * 7.0 + 1)) + .25 * np.sin(a * 13)


def ring_mesh(rad, a, y, flip, size=(1.25, 1.7), drop=None, tone=.8, surface="bark", shade=None, piece="tree"):
    A, Q = np.meshgrid(a, y, indexing="ij")
    Yv = drop(A, Q) if drop else Q
    R = rad(A, Yv)
    P = np.stack([np.sin(A) * R, Yv, np.cos(A) * R], -1)
    du, dv = np.gradient(P, axis=0), np.gradient(P, axis=1)
    if abs(a[-1] - a[0] - 2 * np.pi) < 1e-6:
        du[0] = du[-1] = (P[1] - P[-2]) / 2
    n = np.cross(du, dv)
    n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
    out = np.stack([np.sin(A), 0 * A, np.cos(A)], -1)
    n = np.where((n * out).sum(-1, keepdims=True) * flip < 0, -n, n)
    turns = round(2 * np.pi * 2.5 / size[0])
    uv = np.stack([A / (2 * np.pi) * turns, Yv / size[1]], -1)
    k = np.arange(P.shape[0] * P.shape[1]).reshape(P.shape[:2])
    T = np.concatenate([np.stack([k[:-1, :-1], k[1:, :-1], k[1:, 1:]], -1).reshape(-1, 3), np.stack([k[:-1, :-1], k[1:, 1:], k[:-1, 1:]], -1).reshape(-1, 3)])
    v = P.reshape(-1, 3)
    ma, my = A.reshape(-1)[T].mean(1), v[T][:, :, 1].mean(1)
    ma = np.angle(np.exp(1j * ma))
    mr = np.hypot(v[T][:, :, 0], v[T][:, :, 2]).mean(1)
    gone = (np.abs(np.sin(ma) * mr) < DOOR + .02) & (np.cos(ma) > 0) & (my < TOP + .03)
    for c, h, r in WINDOWS:
        gone |= np.hypot(np.angle(np.exp(1j * (ma - c))) * mr, my - h) < r + .02
    T = T[~gone]
    s = np.ones(len(v)) if shade is None else shade(A, Yv, P, n).reshape(-1)
    put(piece, surface, (v, H.fix(v, T, n.reshape(-1, 3)), uv.reshape(-1, 2), n.reshape(-1, 3), s), tone=tone)


def lit(v, n=None):
    """방 안에 드는 빛: 문과 창에서 멀수록 어둡다"""
    s = .16
    for p, w, d in [((0, 1.1, 2.3), 1.9, (0, 0, -1))] + [((np.sin(c) * 2.3, h, np.cos(c) * 2.3), np.pi * r * r * 2.2, (-np.sin(c), 0, -np.cos(c))) for c, h, r in WINDOWS if h < CEILING]:
        q = v - np.array(p)
        far = (q ** 2).sum(-1)
        s = s + w * np.clip((q * np.array(d)).sum(-1) / np.sqrt(far + 1e-6), 0, 1) / (3.14 * far + 1.2) * .75
    return np.clip(s, 0, .85)


def inside(surface, part, tone=None, piece="room"):
    v, t, uv, n, s = part
    put(piece, surface, (v, t, uv, n, s * lit(v)), tone=tone)


def tree():
    a = np.linspace(-np.pi, np.pi, 289)
    q = np.concatenate([[-.6, -.3], np.linspace(-.1, 1, 34)])
    grow = lambda A, Q: np.where(Q < 0, Q, Q * crest(A))
    def ao(A, Y, P, n):
        r = np.hypot(P[..., 0], P[..., 2])
        wide = sum(np.roll(r[:-1], k, 0) for k in range(-4, 5)) / 9
        groove = np.clip((r[:-1] - wide) / .11, -1, 1)
        return np.clip(np.concatenate([groove, groove[:1]]) * .36 + .74, .22, 1) * (.5 + .5 * smooth(-.2, .8, Y))

    old = lambda A, Y, P, n: np.clip((.42 + .58 * smooth(1.9, 3.0, np.hypot(P[..., 0], P[..., 2]) + .22 * np.maximum(Y, 0))) * (.45 + .55 * smooth(-.2, .8, Y)), .25, 1)
    ring_mesh(radius, a, q, 1, drop=grow, tone=.90, shade=ao, size=(.95, 1.35))
    # 부러진 꼭대기의 안쪽과 이끼 낀 바닥
    crown = lambda A, Q: 4.7 + Q * (crest(A) - 4.7)
    ring_mesh(lambda A, Y: radius(A, Y) - .34 - .10 * np.abs(np.sin(A * 9)) - .5 * smooth(5.8, 4.7, Y), a[::3], np.linspace(0, 1, 7), -1, drop=crown, tone=.7, surface="heart", shade=lambda A, Y, P, n: .35 + .6 * smooth(4.7, 6.4, Y))
    A, Q = np.meshgrid(a[::6], np.linspace(0, 1, 8), indexing="ij")
    P = np.stack([np.sin(A) * Q * 1.75, 4.82 + .22 * fbm(np.sin(A) * Q * 2, np.cos(A) * Q * 2, 5, 3) + .15 * (1 - Q), np.cos(A) * Q * 1.75], -1)
    put("tree", "earth", cloth(P, 1.0), tone=.8)
    # 방의 벽: 끌로 깎은 속살
    r_in = lambda A, Y: INNER - .10 * smooth(1.7, CEILING, Y) + .020 * np.sin(A * 47 + 3 * np.sin(Y * 5)) * np.sin(Y * 9 + A * 6) + .03 * fbm(np.sin(A) * 3, Y * 2 + np.cos(A) * 3, 93, 2)
    ring_mesh(r_in, np.linspace(-np.pi, np.pi, 145), np.linspace(FLOOR - .06, CEILING + .1, 22), -1, size=(1.1, 1.3), tone=.9, surface="heart", piece="room",
              shade=lambda A, Y, P, n: lit(P) * (.55 + .45 * smooth(0, .5, Y - FLOOR)) * (.6 + .4 * smooth(0, .45, CEILING - Y)))
    # 문틀: 굵은 나무로 두께를 덮는다
    for s in (-1, 1):
        put("tree", "timber", beam((s * (DOOR + .05), -.12, 2.30), (s * (DOOR + .035), TOP + .02, 2.30), .15, .66, 21 + s, up=(0, 0, 1.)), tone=.85)
    put("tree", "timber", beam((-DOOR - .2, TOP + .09, 2.32), (DOOR + .2, TOP + .06, 2.32), .72, .20, 24), tone=.75)
    put("tree", "rock", turn(stone((1.25, .24, .75), 31, flat=.7), .05, (0, -.04, 2.72)), tone=.8)
    put("tree", "timber", beam((-DOOR, .03, 2.24), (DOOR, .03, 2.24), .5, .10, 25), tone=.7)
    for c, h, r in WINDOWS:              # 둥근 창: 테두리와 십자 살
        out, side = np.array([np.sin(c), 0, np.cos(c)]), np.array([np.cos(c), 0, -np.sin(c)])
        far = float(radius(np.array([c]), np.array([h]))[0])
        g = np.linspace(0, 2 * np.pi, 25)
        deep = np.linspace(INNER - .06, far + .07, 6)
        G, D = np.meshgrid(g, deep, indexing="ij")
        P = out * D[..., None] + side * (np.cos(G) * r)[..., None] + np.array([0, 1., 0]) * (h + np.sin(G) * r)[..., None]
        v, t, uv, n, s = cloth(P, .7)
        mid = np.outer(deep, out)[None].repeat(25, 0).reshape(-1, 3) + [0, h, 0]
        n = np.where(((mid - v) * n).sum(1, keepdims=True) < 0, -n, n)
        put("tree", "timber", (v, H.fix(v, t, n), uv, n, s * .6), tone=.8)
        for d, w in ((far + .05, .075), (INNER - .05, .06)):
            for i in range(16):
                p = [out * d + side * np.cos(q) * (r + .02) + np.array([0, h + np.sin(q) * (r + .02), 0]) for q in (g[0] + i * np.pi / 8, g[0] + (i + 1.06) * np.pi / 8)]
                put("tree", "timber", beam(p[0], p[1], w * 1.3, w, 40 + i, up=out), tone=.9)
        d = far - .10
        put("tree", "timber", beam(out * d + [0, h - r, 0], out * d + [0, h + r, 0], .035, .035, 9, up=out), tone=.7)
        put("tree", "timber", beam(out * d - side * r + [0, h, 0], out * d + side * r + [0, h, 0], .035, .035, 9, up=out), tone=.7)
        a_, b_ = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(-1, 1, 9), indexing="ij")
        x, y = a_ * np.sqrt(1 - b_ ** 2 / 2), b_ * np.sqrt(1 - a_ ** 2 / 2)
        P = out * (d - .01) + side * (x * r)[..., None] + np.array([0, 1., 0]) * (h + y * r)[..., None]
        v, t, uv, n, s = cloth(P, .5)
        put("tree", "glass", (v, t, np.stack([x.ravel(), y.ravel()], -1), np.tile(out, (len(v), 1)), s), tone=1.0)
    # 문 위의 너와 처마
    g = np.random.default_rng(3)
    for i, s in enumerate((-1, 1)):
        put("tree", "timber", log((s * .82, 2.22, 2.35), (s * .92, 2.12, 3.45), .05, 60 + i, sides=8)[0], tone=.8)
        put("tree", "timber", log((s * .80, 1.55, 2.50), (s * .90, 2.10, 3.20), .035, 62 + i, sides=7)[0], tone=.8)
    for r in range(6):
        for i in range(9):
            x = -1.12 + (i + .5) * .25 + g.normal(0, .012)
            f0, f1 = r / 6 - .04, (r + 1) / 6 + .07
            p = lambda f, u: np.array([x * (1 + .06 * f), 2.66 - .50 * f + u - .05 * abs(x), 2.28 + 1.32 * f])
            put("tree", "shingle", beam(p(f0, .012), p(f1, .05 + g.uniform(0, .012)), .236, .022, int(g.integers(9999)), up=(0, 1., 0)), tone=g.uniform(.5, 1))
    # 굴뚝: 왼쪽 뒤에서 껍질을 뚫고 나온다
    c = -2.35
    for i in range(9):
        r = 2.55 + .05 * i
        for j in range(5):
            b = j / 5 * 6.283 + i * .6
            put("tree", "rock", turn(block((.34, .20, .26), 100 + i * 7 + j, 1), b, (np.sin(c) * r + np.cos(b) * .20, 3.15 + i * .19, np.cos(c) * r + np.sin(b) * .20)), tone=g.uniform(.5, .9))
    # 부러진 가지와 선반버섯
    for b, y, l, r in ((1.9, 3.9, 1.5, .20), (-1.15, 4.6, 1.1, .16), (.45, 5.0, .8, .13), (2.9, 5.2, 1.3, .15)):
        d = np.array([np.sin(b), .45, np.cos(b)])
        p = d * [1.7, 0, 1.7] + [0, y - .4, 0]
        body, end = log(p, p + d * (l + .6), r, int(y * 9), sides=11)
        v, t, uv, n, s = body
        k = np.clip(((v - p) @ d) / (d @ d) / (l + .6), 0, 1)[:, None]
        v = v + (p + d * k * (l + .6) - v) * k * .45
        put("tree", "bark", (v, t, uv * [1, .6], n, s), tone=.75)
        put("tree", "heart", (end[0] + (p + d * (l + .6) - end[0]) * .45 * (np.linalg.norm(end[0] - p, axis=1) > .5)[:, None], *end[1:]), tone=.8)
    for b, y, w in ((.98, 1.0, .20), (1.03, 1.25, .15), (.93, .78, .13), (-1.06, 2.35, .19), (-1.0, 2.6, .14), (-.95, 2.15, .12), (2.0, 1.4, .22), (2.08, 1.72, .17)):
        r = float(radius(np.array([b]), np.array([y]))[0]) - .13
        w = w * 1.45
        u, k = np.meshgrid(np.linspace(-1.45, 1.45, 11), np.linspace(0, 1, 5), indexing="ij")
        top = np.stack([np.sin(u) * w * k * 1.25, .060 * (1 - k ** 2) + .012 * np.sin(u * 5) * k, np.cos(u) * w * k], -1)
        for P, dark in ((top, 1.0), (top * [1, -.9, 1] - [0, .006, 0], .5)):
            v, t, uv, n, s = cloth(P, .3)
            if dark < 1:
                n = -np.abs(n) * [0, 1, 0] + n * [1, 0, 1]
            put("tree", "fungus", turn((v, H.fix(v, t, n), uv, n, s * dark * np.interp(np.hypot(v[:, 0], v[:, 2]) / w, [0, .7, 1.1], [.6, .8, 1])), b, (np.sin(b) * r, y, np.cos(b) * r)), tone=.9)


def jar(x, y, z, r, h, seed, surface="glass_jar"):
    k = np.linspace(0, 1, 11)
    prof = r * np.interp(k, [0, .05, .5, .68, .80, .9, 1], [.85, 1, 1.02, .85, .5, .46, .56])
    a, q = np.meshgrid(np.linspace(0, 2 * np.pi, 13), np.arange(11), indexing="ij")
    v, t, uv, n, s = cloth(np.stack([np.cos(a) * prof[q], k[q] * h, np.sin(a) * prof[q]], -1), .2)
    n = np.where((n * (v * [1, 0, 1])).sum(1, keepdims=True) < 0, -n, n)
    inside(surface, (v + [x, y, z], H.fix(v, t, n), uv, n, s), tone=np.random.default_rng(seed).uniform(.5, 1))
    inside("bark", log((x, y + h * .94, z), (x, y + h * 1.08, z), r * .42, seed, sides=7)[0], tone=.8)
    inside("logend", log((x, y + h * .94, z), (x, y + h * 1.08, z), r * .42, seed, sides=7)[1], tone=.9)


def bundle(p, l, seed, surface="herb", piece="room", put_in=None):
    """거꾸로 매단 약초 다발"""
    g = np.random.default_rng(seed)
    for i in range(20):
        d = np.array([g.normal(0, .22), -1, g.normal(0, .22)])
        q = np.array(p) + d * l * g.uniform(.6, 1)
        side = np.cross(d, g.normal(0, 1, 3))
        side = side / np.linalg.norm(side) * g.uniform(.018, .04)
        m = (np.array(p) + q) / 2 + g.normal(0, .015, 3)
        V = np.array([p, m + side, q, m - side])
        n = np.cross(V[1] - V[0], V[3] - V[0])
        n = n / (np.linalg.norm(n) + 1e-9)
        part = (V, np.array([(0, 1, 2), (0, 2, 3)]), np.array([(0, 0), (.5, .5), (0, 1), (-.5, .5)]) * .3 + g.random(2), np.tile(n * .4 + [0, .6, 0], (4, 1)), np.array([.6, .9, 1, .9]))
        (inside if put_in is None else put_in)(surface, part, tone=g.uniform(.5, 1), piece=piece)
    (inside if put_in is None else put_in)("sack", log(np.array(p) + [0, .16, 0], np.array(p) - [0, .06, 0], .012, seed, sides=5, ends=False)[0], tone=.7, piece=piece)


def room():
    g = np.random.default_rng(11)
    n = 17                              # 마루: 둥근 방에 맞춰 자른 널
    for i in range(n):
        x = -INNER + (i + .5) * 2 * INNER / n
        z = np.sqrt(max(INNER ** 2 - x ** 2, .02)) + .05
        inside("plank", beam((x, FLOOR - .02, -z), (x, FLOOR - .02, z), 2 * INNER / n - .006, .045, 300 + i, up=(0, 1., 0)), tone=g.uniform(.6, .95))
        inside("plank", beam((x, CEILING + .05, -z), (x, CEILING + .05, z), 2 * INNER / n - .002, .04, 340 + i, up=(0, 1., 0)), tone=g.uniform(.45, .75))
    for z in (-1.15, 0.05, 1.2):
        x = np.sqrt(INNER ** 2 - z ** 2)
        inside("log", log((-x, CEILING - .08, z), (x, CEILING - .08, z), .085, 370 + int(z * 9), sides=9)[0], tone=.6)
    # 화덕: 왼쪽 뒤
    c = -2.35
    at = np.array([np.sin(c), 0, np.cos(c)]) * 1.62
    face = c + np.pi
    for y in range(9):
        for i in range(11):
            u = (i + .5 * (y % 2)) / 10 - .5
            b = u * 2.9 + np.pi
            r = .60 - (.10 if y > 5 else 0)
            p = np.array([np.sin(b) * r * 1.05, FLOOR + .09 + y * .16, np.cos(b) * r * .78])
            inside("rock", turn(turn(block((.25, .165, .21), 400 + y * 13 + i, 1), b, p), face, at), tone=g.uniform(.45, .85))
    for i in range(7):                  # 화덕 위의 가리개
        for y in range(6):
            r = .55 - y * .05
            b = (i / 6 - .5) * 3.6
            p = np.array([np.sin(b) * r, FLOOR + 1.45 + y * .17, np.cos(b) * r * .62 - .12])
            inside("rock", turn(turn(block((.35, .175, .22), 600 + y * 13 + i, 1), b, p), face, at), tone=g.uniform(.4, .8))
    # 돌 사이를 메운 진흙: 안에서 보이는 면과 가리개의 바깥 면
    for low, high, wide, middle, r0, r1, deep, back, way in ((0, 1.02, 3.1, np.pi, .555, .555, .78, 0, -1), (.98, 1.52, 3.1, np.pi, .455, .455, .78, 0, -1), (1.36, 2.42, 3.8, 0, .60, .30, .62, -.12, 1)):
        q, y = np.meshgrid(np.linspace(-.5, .5, 25), np.linspace(0, 1, 9), indexing="ij")
        b = q * wide + middle
        r = r0 + (r1 - r0) * y
        v, t, uv, n, k = cloth(np.stack([np.sin(b) * r * 1.03, FLOOR + low + (high - low) * y, np.cos(b) * r * deep + back], -1), .5)
        out = np.stack([np.sin(b), b * 0, np.cos(b)], -1).reshape(-1, 3) * way
        n = np.where((n * out).sum(1, keepdims=True) < 0, -n, n)
        inside("rock", turn((v, H.fix(v, t, n), uv, n, k), face, at), tone=.42)
    for s in (-1, 1):
        inside("rock", turn(block((.30, .46, .30), 700 + s), face, tuple(at + turn((np.array([[s * .46, .30, .22]]), 0, 0, np.zeros((1, 3)), 0), face)[0][0])), tone=.7)
    for i in range(4):
        q = turn((np.array([[-.24, FLOOR + .07 + .07 * (i > 2), .05 + i * .07], [.24, FLOOR + .06 + .10 * (i > 2), .12 + (i * 3 % 4) * .05]]), 0, 0, np.zeros((2, 3)), 0), face, at)[0]
        inside("char", log(q[0], q[1], .045, 720 + i, sides=7, ends=False)[0], tone=.8)
    x, z = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(-1, 1, 9), indexing="ij")
    inside("ash", turn(cloth(np.stack([x * .4, FLOOR + .02 + .03 * (1 - np.minimum(np.hypot(x, z), 1)), z * .3 + .1], -1), .5), face, at))
    # 냄비
    pot = at + np.array([0, FLOOR + .52, 0])
    a, q = np.meshgrid(np.linspace(0, 2 * np.pi, 17), np.linspace(0, 1, 9), indexing="ij")
    r = .19 * np.sin(np.clip(q * 2.2, 0, 2.2)) ** .7 + .01
    v, t, uv, n, s = cloth(np.stack([np.cos(a) * r, q * .24 - .10, np.sin(a) * r], -1), .4)
    n = np.where((n * (v - [0, .02, 0])).sum(1, keepdims=True) < 0, -n, n)
    inside("iron", (v + pot, H.fix(v, t, n), uv, n, s), tone=.8)
    inside("iron", log(pot + [0, .12, 0], pot + [0, .95, 0], .009, 3, sides=5, ends=False)[0], tone=.7)
    # 침상: 오른쪽 뒤 벽을 따라
    bed = lambda p: turn(p, 2.45, (np.sin(2.35) * 1.34, 0, np.cos(2.35) * 1.34))
    for s in (-1, 1):
        inside("log", bed(log((-.92, FLOOR + .28, s * .34), (.92, FLOOR + .28, s * .34), .05, 800 + s, sides=8)[0]), tone=.8)
        for x in (-.86, .86):
            inside("log", bed(log((x, FLOOR - .02, s * .34), (x, FLOOR + .48, s * .34), .05, 810 + s, sides=8)[0]), tone=.8)
    v, t, uv, n, s = H.pillowy(1.80, .72, .16, 3, 16, 12, .4, .01)
    inside("linen", bed((v + [0, FLOOR + .28, 0], t, uv, n, s)), tone=.9)
    v, t, uv, n, s = H.pillowy(.36, .56, .13, 5, 12, 12, .42, .008)
    inside("linen", bed((v + [-.68, FLOOR + .41, 0], t, uv, n, s)), tone=1.0)
    u, w = np.meshgrid(np.linspace(-.42, .90, 26), np.linspace(-1, 1, 24), indexing="ij")
    over = np.maximum(np.abs(w) * .55 - .385, 0)
    P = np.stack([u, FLOOR + .505 + .012 * np.sin(u * 17 + w * 6) + .010 * np.sin(w * 13) - over * 1.0, np.sign(w) * np.minimum(np.abs(w) * .55, .415) + .01 * np.sin(u * 21) * (over > 0)], -1)
    inside("wool", bed(cloth(P, .5, np.clip(1 - over, .5, 1))), tone=.95)
    # 창가의 탁자와 걸상
    t0 = np.array([1.20, 0, .52])
    a, q = np.meshgrid(np.linspace(0, 2 * np.pi, 25), np.linspace(0, 1, 4), indexing="ij")
    v, t, uv, n, s = cloth(np.stack([np.cos(a) * q * .46, 0 * a + FLOOR + .72, np.sin(a) * q * .46], -1), 1.0)
    inside("plank", (v + t0, t, v[:, [0, 2]] / .9, np.tile([0, 1., 0], (len(v), 1)), s), tone=.95)
    v, t, uv, n, s = cloth(np.stack([np.cos(a) * .46, FLOOR + .72 - q * .05, np.sin(a) * .46], -1), 1.0)
    n = np.stack([np.cos(a), 0 * a, np.sin(a)], -1).reshape(-1, 3)
    inside("plank", (v + t0, H.fix(v, t, n), uv, n, s), tone=.6)
    inside("log", log(t0 + [0, FLOOR, 0], t0 + [0, FLOOR + .69, 0], .10, 850, sides=10)[0], tone=.7)
    for i, (x, z) in enumerate(((.55, .95), (.45, -.35))):
        body, end = log((x, FLOOR, z), (x, FLOOR + .42, z), .17, 860 + i, sides=14, step=.2)
        inside("bark", body, tone=.8), inside("logend", end, tone=.9)
    # 선반: 왼쪽 앞 벽. 병과 책
    for y in (1.02, 1.42, 1.82):
        for i in range(6):
            b0, b1 = -1.05 - .0 + -i * .0, 0
        for i in range(5):
            b0, b1 = -.62 - i * .115, -.62 - (i + 1) * .115
            p = [np.array([np.sin(b) * (INNER - .13), FLOOR + y, np.cos(b) * (INNER - .13)]) for b in (b0 + .004, b1 - .004)]
            inside("plank", beam(p[0], p[1], .24, .028, int(y * 10) + i), tone=.75)
        for i in range(8):
            b = -.66 - i * .072 + g.normal(0, .006)
            r = INNER - .14 + g.normal(0, .02)
            p = (np.sin(b) * r, FLOOR + y + .015, np.cos(b) * r)
            if y > 1.7 and i > 3 or y < 1.1 and i < 3:          # 책
                h = g.uniform(.19, .27)
                d = np.array([np.sin(b), 0, np.cos(b)])
                inside("book", beam(np.array(p), np.array(p) + [0, h, 0], .17, g.uniform(.035, .06), 900 + i, up=(np.cos(b), 0, -np.sin(b))), tone=g.uniform(.35, 1))
            else:
                jar(*p, g.uniform(.038, .062), g.uniform(.12, .22), int(y * 100) + i)
    jar(t0[0] + .12, FLOOR + .725, t0[2] - .14, .05, .17, 5)
    jar(t0[0] + .22, FLOOR + .725, t0[2] + .02, .036, .12, 6)
    v, t, uv, n, s = H.pillowy(.36, .27, .05, 6, 14, 12, .25, .001)          # 펼쳐 둔 책
    v[:, 1] -= .022 * np.exp(-(v[:, 0] / .025) ** 2)
    inside("linen", turn((v, t, uv, n, s), .5, t0 + [-.14, FLOOR + .725, .06]), tone=.95)
    for i, (x, z, l) in enumerate(((-.9, 1.2, .34), (-.45, 1.2, .40), (.35, 1.2, .36), (.85, 1.2, .30), (-1.2, .05, .38), (-.5, .05, .32), (.15, .05, .42), (1.35, .05, .33), (.7, -1.15, .36), (0, -1.15, .30))):
        bundle((x, CEILING - .17, z), l, 40 + i, "herb" if i % 3 else "dried")
    # 짜서 만든 둥근 깔개
    a, q = np.meshgrid(np.linspace(0, 2 * np.pi, 37), np.linspace(0, 1, 13), indexing="ij")
    P = np.stack([np.cos(a) * q * .82, FLOOR + .012 + .006 * np.abs(np.sin(q * 26)), np.sin(a) * q * .82], -1)
    v, t, uv, n, s = cloth(P, .4)
    inside("wool", (v + [-.12, 0, .12], t, np.stack([(a * q * 2.2).ravel(), (q * 2.4).ravel()], -1), n, s), tone=.62)


def outside():
    # 문짝: 경첩이 원점, +x로 뻗는다
    w, h = 2 * DOOR - .03, TOP - .05
    H.planks("leaf", 0, w, .05, h, 0, .045, .16, 0, 60)
    for y in (.34, 1.62):
        put("leaf", "iron", beam((-.01, y, .028), (w * .74, y, .028), .010, .045, 63), tone=.8)
    put("leaf", "timber", beam((.05, .98, -.036), (w - .05, .98, -.036), .032, .12, 61), tone=.8)
    a = np.linspace(0, 2 * np.pi, 13)
    for i in range(12):
        p = [np.array([w - .13 + np.cos(q) * .055, 1.0 + np.sin(q) * .055, .045]) for q in (a[i], a[i + 1])]
        put("leaf", "iron", log(p[0], p[1], .009, 5, sides=5, ends=False)[0], tone=.7)
    # 등: 처마에 매단다. 위 고리가 원점
    put("lamp", "iron", log((0, 0, 0), (0, -.14, 0), .006, 1, sides=5, ends=False)[0], tone=.7)
    for y, r in ((-.14, .075), (-.36, .085)):
        put("lamp", "iron", log((0, y, 0), (0, y - .025, 0), r, 2, sides=12)[0], tone=.7), put("lamp", "iron", log((0, y, 0), (0, y - .025, 0), r, 2, sides=12)[1], tone=.7)
    for i in range(4):
        b = i * np.pi / 2 + .4
        put("lamp", "iron", log((np.cos(b) * .068, -.16, np.sin(b) * .068), (np.cos(b) * .076, -.36, np.sin(b) * .076), .006, 3, sides=5, ends=False)[0], tone=.7)
    put("lamp", "linen", log((0, -.36, 0), (0, -.28, 0), .022, 4, sides=8)[0], tone=1)
    # 연못가의 걸상: 쪼갠 통나무
    for z in (-.55, .55):
        put("bench", "rock", block((.34, .44, .32), 11 + int(z * 9))[:1] + block((.34, .44, .32), 11 + int(z * 9))[1:], tone=.7)
        v, t, uv, n, s = H.S[("bench", "rock")][-1][:4] + (None,)
        H.S[("bench", "rock")][-1] = (v + [0, .14, z], *H.S[("bench", "rock")][-1][1:])
    put("bench", "timber", beam((0, .39, -.85), (0, .39, .85), .38, .12, 14), tone=.95)
    # 약초밭: 돌로 두른 둔덕
    g = np.random.default_rng(8)
    x, z = np.meshgrid(np.linspace(-1, 1, 21), np.linspace(-1, 1, 13), indexing="ij")
    P = np.stack([x * 1.25, .16 * (np.clip(1 - x ** 6, 0, 1) * np.clip(1 - z ** 6, 0, 1)) + .03 * np.sin(z * 9) + .02 * noise(x * 6, z * 5, 3) - .02, z * .62], -1)
    put("beds", "earth", cloth(P, .7), tone=.55)
    for i in range(22):
        b = i / 22 * 6.283
        px, pz = np.sign(np.cos(b)) * abs(np.cos(b)) ** .6 * 1.32, np.sign(np.sin(b)) * abs(np.sin(b)) ** .6 * .70
        put("beds", "rock", turn(stone((.30, .19, .20), 60 + i), b * 2, (px, .05, pz)), tone=g.uniform(.5, .9))


tree(), room(), outside()
m = glb.Model()
names = sorted({s for _, s in H.S})
m.j["materials"] = [{"name": n} for n in names]
total = 0
for (piece, surface), parts in H.S.items():
    o, V = 0, [[] for _ in range(5)]
    for p in parts:
        for box, a, k in zip(V, p, (0, 1, 0, 0, 0)):
            box.append(np.asarray(a) + o if k else np.asarray(a))
        o += len(p[0])
    v, t, uv, n, c = (np.concatenate(a) for a in V)
    n = n / (np.linalg.norm(n, axis=1)[:, None] + 1e-9)
    m.add(f"{piece}__{surface}", v, t, uv, n, c)
    m.j["meshes"][-1]["primitives"][0]["material"] = names.index(surface)
    total += len(t)
    print(f"{piece}__{surface}", len(t), v.min(0).round(2), v.max(0).round(2))
print("모두", total)
m.save(os.path.join(HERE, "../../game/hollow/models/house.glb"))
