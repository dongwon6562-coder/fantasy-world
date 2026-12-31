"""농지에 놓는 것: 볏단, 낟가리, 나무 울타리, 산울타리. 칸마다 많이 심으므로 거리마다 가벼운 모형을 함께 만든다.

/root/bv/bin/python art/wilds/fields.py   -> game/wilds/models/fields.glb   마디 이름은 <종류>_<재질>__<단계>
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, p) for p in ("../mountain", "../house", "../forest", "../alley")]
import glb                              # noqa: E402
import house as H                       # noqa: E402
from geo import fbm                     # noqa: E402
TAU, UP = 2 * np.pi, np.array([0, 1., 0])
norm = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)
m = glb.Model()


def join(parts):
    V, T, U, N, C, b = [], [], [], [], [], 0
    for v, t, u, n, c in parts:
        V.append(v), T.append(np.asarray(t) + b), U.append(u), N.append(n), C.append(c if np.ndim(c) == 2 else np.stack([c, c * 0, c * 0 + .85, c * 0 + 1], -1))
        b += len(v)
    return [np.concatenate(a) for a in (V, T, U, N, C)]


def lathe(points, sides, wave, seed, size=1.1):
    """돌려 깎은 짚더미. 결은 위에서 아래로 흐른다"""
    p = np.array(points, float)
    a = np.linspace(0, TAU, sides + 1)
    r = p[:, 0:1] * (1 + wave * fbm(np.cos(a)[None] * 2 + seed, np.sin(a)[None] * 2 + p[:, 1:2] * 1.3, seed, 3))
    r[:, -1] = r[:, 0]
    y = p[:, 1:2] + wave * .5 * fbm(np.cos(a)[None] * 3, np.sin(a)[None] * 3 + p[:, 1:2], seed + 1, 2) * (p[:, 1:2] > .1)
    y[:, -1] = y[:, 0]
    P = np.stack([r * np.cos(a), y, r * np.sin(a)], -1)
    dv, da = np.gradient(P, axis=0), np.gradient(P, axis=1)
    da[:, 0] = da[:, -1] = (P[:, 1] - P[:, -2]) / 2
    n = norm(np.cross(da, dv)); n *= np.sign((n * np.stack([np.cos(a), a * 0 + .4, np.sin(a)], -1)[None]).sum(-1, keepdims=True) + 1e-6)
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    turns = max(1, round(TAU * p[:, 0].max() / size))
    uv = np.stack(np.broadcast_arrays(a[None] / TAU * turns, run[:, None] / size), -1)
    i = np.arange(P[..., 0].size).reshape(P.shape[:2])
    t = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])
    v, n = P.reshape(-1, 3), n.reshape(-1, 3)
    ao = np.clip(.45 + .5 * v[:, 1] + .25 * n[:, 1], .4, 1)
    return v, H.fix(v, t, n), uv.reshape(-1, 2), n, ao


def wisps(center, r0, r1, y0, y1, count, seed, wide=.05, long=.42):
    """겉에 삐져나온 지푸라기 다발"""
    g = np.random.default_rng(seed)
    V, T, U, N, C = [], [], [], [], []
    for i in range(count):
        a, k = g.uniform(0, TAU), g.random()
        r = r0 + (r1 - r0) * k
        o = np.array([np.cos(a), 0, np.sin(a)])
        p = np.array(center) + o * r + UP * (y0 + (y1 - y0) * k)
        way = norm(o * g.uniform(.2, .8) + UP * g.uniform(-1, .2) + g.normal(0, .3, 3)) * long * g.uniform(.5, 1.2)
        s = norm(np.cross(way, o)) * wide * g.uniform(.5, 1.3)
        b = len(V) * 3
        V.append([p - s - o * .04, p + s - o * .04, p + way]); T.append([b, b + 1, b + 2])
        u = g.random(2)
        U.append([u, u + [.10, 0], u + [.05, .4]]); N.append([norm(o + UP * .4)] * 3); C.append([g.uniform(.6, 1)] * 3)
    v, t, n = np.concatenate(V), np.array(T), np.concatenate(N)
    both = np.concatenate([t, t[:, ::-1]])
    return v, both, np.concatenate(U), n, np.concatenate(C)


def stook():
    """밀단 여덟을 맞세운 것"""
    g = np.random.default_rng(4)
    for level, (sides, count, hair) in enumerate(((10, 8, 26), (6, 8, 5), (6, 0, 0))):
        parts = []
        if count == 0:
            v = lathe([(.62, -.05), (.44, .6), (.36, .95), (.58, 1.35), (.05, 1.42)], sides, .12, 3)
            parts.append(v)
        for i in range(count):
            a = i / 8 * TAU + g.normal(0, .06) if level == 0 else i / 8 * TAU
            o = np.array([np.cos(a), 0, np.sin(a)])
            foot, top = o * .52, o * .16 + UP * 1.02
            body = lathe([(.17, -.03), (.145, .35), (.085, .72), (.13, 1.0), (.21, 1.28), (.12, 1.40), (.0, 1.42)] if level == 0 else [(.18, -.03), (.09, .72), (.20, 1.28), (.0, 1.40)], sides, .10, 7 + i, .7)
            lean = norm(top - foot)
            side = norm(np.cross(lean, [0, 0, 1.] if abs(lean[2]) < .9 else [1., 0, 0])); third = np.cross(side, lean)
            R = np.stack([side, lean, third], 0)
            v, n = body[0] @ R + foot, body[3] @ R
            parts.append((v, H.fix(v, body[1], n), body[2], n, np.clip(body[4] * (.75 + .3 * (n @ o)), .3, 1)))
            if hair:
                w = wisps((0, 0, 0), .16, .20, 1.1, 1.38, hair, 50 + i, .012, .24)
                parts.append((w[0] @ R + foot, w[1], w[2], w[3] @ R, w[4]))
        m.add(f"stook_straw__{level}", *join(parts))


def rick():
    """풀밭 구석에 쌓아 둔 큰 낟가리. 가운데 장대가 솟아 있다"""
    line = [(1.55, -.1), (1.78, .45), (1.86, 1.0), (1.72, 1.6), (1.38, 2.2), (.85, 2.75), (.32, 3.1), (.0, 3.2)]
    fine = np.array(line); s = np.linspace(0, len(line) - 1, 24)
    fine = np.stack([np.interp(s, range(len(line)), fine[:, k]) for k in (0, 1)], -1)
    for level, (p, sides, hair) in enumerate(((fine, 28, 420), (fine[::3], 12, 50), (line[::2] + [line[-1]], 7, 0))):
        parts = [lathe(p, sides, .13, 21)]
        if hair:
            parts += [wisps((0, 0, 0), 1.70, 1.80, .1, 1.3, hair // 2, 31, .035, .5), wisps((0, 0, 0), 1.72, .5, 1.5, 2.9, hair // 2, 32, .035, .5)]
        m.add(f"rick_straw__{level}", *join(parts))
    pole = H.log((0, 2.6, 0), (.05, 4.0, .03), .045, 5, sides=7)[0]
    m.add("rick_pole__0", *join([pole]))


def rail():
    """쪼갠 나무로 두른 3m 울타리 한 칸"""
    for level in range(2):
        g = np.random.default_rng(8)
        parts = []
        for x in (-1.5,):
            parts.append(H.beam((x, -.5, 0), (x + .03, 1.18, .02), .13, .11, 3, wear=.01 if level == 0 else 0))
        for y, d in ((.36, .03), (.70, -.02), (1.02, .02)):
            if level == 0:
                parts.append(H.beam((-1.62, y, .06), (1.62, y + d, .05 + g.normal(0, .02)), .05, .13, int(y * 90), up=UP, wear=.012))
            else:
                b = H.beam((-1.62, y, .06), (1.62, y + d, .06), .05, .13, 2, up=UP, wear=0)
                parts.append(b)
        m.add(f"rail_wood__{level}", *join([(v, t, u, n, s * g.uniform(.6, 1)) for v, t, u, n, s in parts]))


def hedge():
    """밭둑의 산울타리 한 도막(3.2m). 잎 무더기 카드로 채운다"""
    for level, (count, size) in enumerate(((210, .74), (60, 1.25), (20, 1.9))):
        g = np.random.default_rng(12)
        V, T, U, N, C = [], [], [], [], []
        for i in range(count):
            p = np.array([g.uniform(-1.7, 1.7), 0, 0])
            a = g.uniform(0, np.pi); r = np.sqrt(g.uniform(.3, 1))
            top = 1.55 + .30 * np.sin(p[0] * 2.1 + 1) + .15 * np.sin(p[0] * 5)
            y = .15 + abs(np.sin(a)) * r * (top - .15) if g.random() < .7 else g.uniform(.1, 1.0)
            half = .72 * (1 - .25 * y / top)
            p += [0, y, np.cos(a) * r * half]
            o = norm(np.array([g.normal(0, .25), np.sin(a) * .9 + .15, np.cos(a)]))
            face = norm(o * .6 + g.normal(0, .5, 3))
            s = norm(np.cross(face, g.normal(0, 1, 3))); u = np.cross(face, s)
            z = size * g.uniform(.75, 1.2) / 2
            v = p + np.array([-s - u, s - u, s + u, -s + u]) * z
            v[:, 1] = np.maximum(v[:, 1], -.12)
            k = g.integers(4); b = len(V) * 4
            V.append(v); T.append([[b, b + 1, b + 2], [b, b + 2, b + 3]]); U.append((np.array([[0, 1], [1, 1], [1, 0], [0, 0]]) + [k % 2, k // 2]) / 2)
            N.append(norm(o + (v - p) / z * .28))
            ao = np.clip(.25 + .5 * y / top + .3 * r, .2, 1)
            C.append(np.tile([ao, .35 * y / top, g.random(), 1], (4, 1)))
        m.add(f"hedge_leaf__{level}", *[np.concatenate(a) for a in (V, T, U, N, C)])


def vine():
    """포도 덩굴 한 도막(3m): 말뚝과 뒤틀린 줄기, 위로 뻗은 잎, 그 밑에 늘어진 송이"""
    for level in range(2):
        g = np.random.default_rng(31)
        parts = [H.beam((-1.5, -.5, 0), (-1.48, 1.72, .01), .075, .075, 4, wear=.006 if level == 0 else 0)]
        for x in (-.75, .75):
            parts.append(H.log((x, -.2, 0), (x + g.normal(0, .06), .72, g.normal(0, .04)), .038, 6, sides=6 if level == 0 else 4)[0])
            if level == 0:
                parts.append(H.log((x, .68, 0), (x + .72, .84, .02), .02, 7, sides=5)[0]); parts.append(H.log((x, .68, 0), (x - .72, .82, -.02), .02, 8, sides=5)[0])
        m.add(f"vine_wood__{level}", *join(parts))
    for level, (count, size) in enumerate(((130, .52), (40, .95), (12, 1.6))):
        g = np.random.default_rng(32)
        V, T, U, N, C = [], [], [], [], []
        for i in range(count):
            p = np.array([g.uniform(-1.5, 1.5), g.uniform(.72, 1.78), 0])
            top = 1 - abs(p[1] - 1.2) / 1.1
            p[2] = g.normal(0, .17) * top
            o = norm(np.array([g.normal(0, .25), .35 + .5 * (p[1] - .9), np.sign(p[2] + 1e-6)]))
            face = norm(o * .7 + g.normal(0, .45, 3))
            s = norm(np.cross(face, g.normal(0, 1, 3))); u = np.cross(face, s)
            z = size * g.uniform(.7, 1.15) / 2
            v = p + np.array([-s - u, s - u, s + u, -s + u]) * z
            k = g.integers(4); b = len(V) * 4
            V.append(v); T.append([[b, b + 1, b + 2], [b, b + 2, b + 3]]); U.append((np.array([[0, 1], [1, 1], [1, 0], [0, 0]]) + [k % 2, k // 2]) / 2)
            N.append(norm(o + (v - p) / z * .28))
            C.append(np.tile([np.clip(.40 + .4 * (p[1] - .7), .3, 1), .25 * p[1] / 1.8, g.random(), 1], (4, 1)))
        m.add(f"vine_leaf__{level}", *[np.concatenate(a) for a in (V, T, U, N, C)])
    g = np.random.default_rng(33)
    V, T, U, N, C = [], [], [], [], []
    ball = np.array([[0, 1, 0], [0, -1, 0], [1, 0, 0], [-1, 0, 0], [0, 0, 1], [0, 0, -1]], float)
    tri = np.array([[0, 4, 2], [0, 2, 5], [0, 5, 3], [0, 3, 4], [1, 2, 4], [1, 5, 2], [1, 3, 5], [1, 4, 3]])
    for i in range(15):                  # 송이: 알 열여덟
        at = np.array([g.uniform(-1.4, 1.4), g.uniform(.66, .98), g.choice([-1, 1]) * g.uniform(.06, .17)])
        for j in range(18):
            t = j / 18
            r = .055 * (1 - t) ** .7 + .008
            q = at + [r * np.cos(j * 2.4), -.17 * t, r * np.sin(j * 2.4)]
            b = len(V) * 6
            V.append(q + ball * .0145); T.append(tri + b); U.append(np.zeros((6, 2))); N.append(ball); C.append(np.tile([.75 - .3 * t, g.random(), 0, 1], (6, 1)))
    m.add("vine_grape__0", *[np.concatenate(a) for a in (V, T, U, N, C)])


stook(), rick(), rail(), hedge(), vine()
m.save(os.path.join(HERE, "../../game/wilds/models/fields.glb"))
print("fields")
