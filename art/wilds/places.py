"""넓은 땅에 사람이 세운 것들. 모두 치수만으로 짜 맞춘다.

/root/bv/bin/python art/wilds/places.py [조각 ...]   -> game/wilds/models/places.glb
마디 이름은 <조각>__<재질>, 원점은 땅이고 y가 위다. solid는 부딪히기만 하는 면이다. 앞은 +z.
조각: cottage, farmhouse, longhouse 초가집 셋, barn 헛간, store 곡식 창고, inn 여관, stable 여관의 마구간, mill 풍차의 몸, sails 풍차의 날개(원점은 굴대), span 세 무지개 돌다리(x를 따라),
     nave 수도원의 회당, belfry 종탑, cloister 회랑, gate 관문, fold 양 우리, cabin 낚시꾼의 집, jetty 나루, boat 배, crane 채석장의 기중기, blocks 잘라 낸 돌, scarecrow 허수아비, wagon 짐수레, milestone 이정표 돌, trough 물통, shrine 길가의 작은 사당, woodpile 장작더미
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import things as W                      # noqa: E402
from things import H, M, TAU, beam, block, cloth, fbm, log, put, rubble, skin, smooth, solid, stone, turn, wall, wheel          # noqa: E402
UP = np.array([0, 1., 0])
_rng = np.random.default_rng
np.random.default_rng = lambda seed=None: _rng(None if seed is None else abs(int(seed)))


def block(size, seed, sub=2, edge=.035):
    """다듬은 돌 하나. 여섯 면이 반듯하고 모서리만 조금 닳았다"""
    g = np.random.default_rng(seed + 3)
    h = np.array(size, float) / 2
    e = np.minimum(edge * g.uniform(.7, 1.5), h * .4)
    c = np.array([(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float)
    wob = g.normal(0, 1, (8, 3)) * np.minimum(h * .07, .022)
    v, n = [], []
    for k in range(3):                                  # 면마다 네 점: 다른 두 쪽으로만 모서리만큼 들어간다
        inn = np.ones(3); inn[k] = 0
        v.append(c * (h - e * inn) + wob); m = np.zeros((8, 3)); m[:, k] = c[:, k]; n.append(m)
    v, n, t = np.vstack(v), np.vstack(n), []
    idx = {tuple(p): i for i, p in enumerate(c.astype(int))}
    for k in range(3):
        a, b = [q for q in range(3) if q != k]
        for s in (-1, 1):
            q = []
            for u, w in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                p = [0, 0, 0]; p[k], p[a], p[b] = s, u, w; q.append(idx[tuple(p)] + 8 * k)
            t += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
        for u in (-1, 1):                               # k를 따라 난 모서리
            for w in (-1, 1):
                p0, p1 = [0, 0, 0], [0, 0, 0]
                p0[k], p0[a], p0[b] = -1, u, w; p1[k], p1[a], p1[b] = 1, u, w
                i, j = idx[tuple(p0)], idx[tuple(p1)]
                t += [(i + 8 * a, j + 8 * a, j + 8 * b), (i + 8 * a, j + 8 * b, i + 8 * b)]
    t += [(i, i + 8, i + 16) for i in range(8)]
    k = np.repeat([0, 1, 2], 8)
    uv = np.stack([np.where(k == 0, v[:, 2], v[:, 0]), np.where(k == 1, v[:, 2], v[:, 1])], -1) / .8 + g.random(2) * 5
    return v, H.fix(v, np.array(t), n), uv, n, np.clip(.72 + .28 * n[:, 1], .5, 1)


FACE = .35          # 벽면을 나누는 칸(m). 멀리서 볼 모형을 지을 때 크게 바꾼다


def face(piece, surface, a, b, y0, y1, out, size=1.6, tone=.92, seed=0, top=None, dark=True, rough=.012, cut=()):
    """두 점 사이에 선 벽면. top(t)이 있으면 윗선이 그 높이까지 간다. cut: 뚫을 네모 (처음, 끝, 아래, 위)"""
    a, b, out = np.array(a, float), np.array(b, float), np.array(out, float)
    L = np.linalg.norm(b - a)
    xs = np.unique(np.concatenate([np.linspace(0, L, max(int(L / FACE), 1 if FACE > 1 else 2) + 1)] + [np.array(c[:2]) for c in cut]))
    ys = np.unique(np.concatenate([np.linspace(0, 1, max(int((y1 - y0) / FACE), 1 if FACE > 1 else 2) + 1)] + ([np.clip((np.array(c[2:]) - y0) / (y1 - y0), 0, 1) for c in cut] if top is None else [])))
    hi = np.full(len(xs), y1, float) if top is None else np.array([top(x / L) for x in xs])
    y = y0 + (hi[:, None] - y0) * ys[None]
    base = a + (b - a) * (xs / L)[:, None]
    n = rough * fbm(xs[:, None] * 2.3 + seed * 3, y * 2.3, seed + 5, 3)
    P = np.stack([base[:, None, 0] + out[0] * n, y, base[:, None, 1] + out[1] * n], -1)
    ao = np.clip(.55 + .45 * (y - y0 + .2) / .8, .55, 1) if dark else np.ones(y.shape)
    ao = ao * np.clip(.45 + (hi[:, None] - y) / .7, .5, 1)
    uv = np.stack(np.broadcast_arrays(xs[:, None] / size, -y / size), -1)
    v, t, u, nn, s = cloth(P, size, ao)
    o = np.array([out[0], 0, out[1]])
    nn = np.where((nn @ o)[:, None] < 0, -nn, nn)
    t = H.fix(v, t, nn)
    if cut:
        w = len(ys)
        c = (xs[t // w].mean(1), y.reshape(-1)[t].mean(1))
        for q in cut:
            t = t[~((c[0] > q[0]) & (c[0] < q[1]) & (c[1] > q[2]) & (c[1] < q[3]))]
            c = (xs[t // w].mean(1), y.reshape(-1)[t].mean(1))
    put(piece, surface, (v, t, uv.reshape(-1, 2), nn, s), tone=tone)


class Side:
    """벽 한 면의 틀: 벽을 따라 잰 x와 높이 y를 자리로 바꾼다"""
    def __init__(self, a, b, out):
        self.a, self.b, self.out = np.array(a, float), np.array(b, float), np.array(out, float)
        self.L = np.linalg.norm(self.b - self.a)
        self.way = (self.b - self.a) / self.L

    def at(self, x, y, off=0.0):
        p = self.a + self.way * x + self.out * off
        return np.array([p[0], y, p[1]])

    @property
    def o3(self):
        return np.array([self.out[0], 0, self.out[1]])


def bar(piece, s, x0, y0, x1, y1, w=.18, d=.10, seed=0, tone=None, surface="timber", off=.02):
    """벽 앞에 조금 나온 나무"""
    put(piece, surface, beam(s.at(x0, y0, off), s.at(x1, y1, off), d, w, seed, up=np.cross(s.at(x1, y1) - s.at(x0, y0), s.o3), wear=.006), tone=tone if tone is not None else .55 + .4 * ((seed * 37) % 10) / 10)


def framing(piece, s, y0, y1, g, holes, step=1.35, brace=True):
    """기둥과 가로대와 버팀대. holes는 (가운데, 반폭, 아래, 위)"""
    n = max(2, round(s.L / step))
    xs = np.linspace(.09, s.L - .09, n + 1)
    for q in holes:                       # 기둥은 창문 옆으로 비킨다
        for i in range(1, n):
            if abs(xs[i] - q[0]) < q[1] + .12:
                xs[i] = q[0] + (q[1] + .12) * (1 if xs[i] >= q[0] else -1)
    for i, x in enumerate(xs):
        bar(piece, s, x, y0, x, y1, .19, .10, int(g.integers(999)))
    bar(piece, s, 0, y0 + .09, s.L, y0 + .09, .20, .12, int(g.integers(999)))
    bar(piece, s, 0, y1 - .10, s.L, y1 - .10, .21, .13, int(g.integers(999)))
    mid = (y0 + y1) / 2 + .1
    for i in range(n):
        a, b = xs[i], xs[i + 1]
        if b - a < .35:
            continue
        blocked = any(q[0] + q[1] > a + .05 and q[0] - q[1] < b - .05 for q in holes)
        if not blocked:
            bar(piece, s, a, mid, b, mid, .15, .08, int(g.integers(999)))
            if brace and (i in (0, n - 1) or g.random() < .3):
                up = i < n / 2
                bar(piece, s, a if up else b, y0 + .2, b if up else a, mid - .08, .15, .085, int(g.integers(999)))


def window(piece, s, x, half, lo, hi, g, shutters=True, deep=.10):
    """창: 어두운 속, 틀, 창살, 열어 둔 덧문"""
    for k, (surf, off) in enumerate((("pane", .035),)):
        P = np.array([[s.at(x - half, lo, off), s.at(x - half, hi, off)], [s.at(x + half, lo, off), s.at(x + half, hi, off)]])
        skin(piece, surf, P, 1.0, out=s.o3, tone=.8, uv=np.array([[[0, 1.], [0, 0]], [[1, 1], [1, 0]]]))
    for a, b, c, d in ((x - half, lo - .05, x - half, hi + .05), (x + half, lo - .05, x + half, hi + .05), (x - half - .1, hi, x + half + .1, hi)):
        bar(piece, s, a, b, c, d, .09, .13, int(g.integers(999)), .7, off=.05)
    bar(piece, s, x - half - .14, lo, x + half + .14, lo, .08, .20, int(g.integers(999)), .8, off=.07)
    for q in np.linspace(-half, half, max(2, round(half * 2 / .32)) + 1)[1:-1]:
        bar(piece, s, x + q, lo, x + q, hi, .035, .04, 3, .5, off=.05)
    bar(piece, s, x - half, (lo + hi) / 2, x + half, (lo + hi) / 2, .035, .04, 4, .5, off=.05)
    if shutters:
        for e in (-1, 1):
            w = half * .94
            for i in range(3):
                q = x + e * (half + .08 + w * (i + .5) / 3)
                bar(piece, s, q, lo + .01, q, hi - .01, w / 3 - .008, .028, int(g.integers(999)), .75, "painted", .085)
            for y in (lo + .16, hi - .16):
                bar(piece, s, x + e * (half + .10), y, x + e * (half + .06 + w), y, .06, .025, 5, .55, "painted", .11)


def door(piece, s, x, half, top, g, arch=False, step=True, lo=0.0, surface="plank"):
    n = max(3, round(half * 2 / .19))
    P = np.array([[s.at(x - half, lo, .0), s.at(x - half, top, .0)], [s.at(x + half, lo, .0), s.at(x + half, top, .0)]])
    skin(piece, "dark", P, out=s.o3, tone=.3)
    for i in range(n):
        q = x - half + (i + .5) * 2 * half / n
        bar(piece, s, q, lo + .03, q, top - .02, 2 * half / n - .008, .05, int(g.integers(999)), g.uniform(.6, .95), surface, .035)
    for y in (lo + .35, top - .4):
        bar(piece, s, x - half + .04, y, x + half - .04, y, .12, .035, 7, .6, surface, .075)
        bar(piece, s, x - half + .02, y, x + half * .55, y, .045, .012, 7, .8, "iron", .10)
    put(piece, "iron", H.log(s.at(x + half * .72, lo + 1.0, .07), s.at(x + half * .72, lo + 1.0, .13), .035, 3, sides=8)[0], tone=.8)
    for e in (-1, 1):
        bar(piece, s, x + e * (half + .07), lo - .02, x + e * (half + .07), top + .06, .15, .18, 11 + e, .7, off=.05)
    bar(piece, s, x - half - .24, top + .10, x + half + .24, top + .10, .20, .21, 13, .75, off=.055)
    if step:
        put(piece, "rock", turn(block((half * 2 + .6, .20, .62), int(g.integers(999)), sub=3), np.arctan2(s.out[0], s.out[1]), s.at(x, lo - .06, .36)), tone=.8)


def footing(piece, X, Z, high, g, low=-.8):
    """돌을 쌓은 밑동"""
    for a, b in (((-X, Z), (X, Z)), ((X, Z), (X, -Z)), ((X, -Z), (-X, -Z)), ((-X, -Z), (-X, Z))):
        a, b = np.array(a, float), np.array(b, float)
        way = (b - a) / np.linalg.norm(b - a); out = np.array([way[1], -way[0]])
        out = out if out @ (a + b) > 0 else -out
        L = np.linalg.norm(b - a)
        face(piece, "wall", a + out * .06, b + out * .06, low, high, out, 2.3, .85, int(g.integers(99)), rough=.05)
        d = 0
        while d < L:
            w = g.uniform(.3, .62)
            p = a + way * min(d + w / 2, L - .1) + out * .05
            put(piece, "rock", turn(block((w, .16, .34), int(g.integers(9999)), sub=2), np.arctan2(-way[1], way[0]), (p[0], high - .02, p[1])), tone=g.uniform(.55, 1))
            d += w


def thatch(piece, X, Z, eave, ridge, g, over=.55, gable=.45, thick=.34, surface="straw"):
    """초가지붕: 두툼하고 처마가 둥글다. 용마루에는 띠를 엮어 눌렀다"""
    L = X + gable
    n = max(int(2 * L / .28), 8)
    xs = np.linspace(-L, L, n + 1)
    slope = (ridge - eave) / Z
    ez, ey = Z + over, eave - over * slope
    sag = .10 * np.sin((xs + L) / (2 * L) * np.pi) * -1 + .04 * fbm(xs * .5, xs * 0, int(g.integers(99)), 2)
    prof = []                                        # 처마 밑에서 용마루까지 (바깥으로 나간 정도, 높이)
    nrm = np.array([slope, 1.]) / np.hypot(slope, 1)      # (z, y)
    for f in np.linspace(0, 1, 12):
        z, y = ez * (1 - f), ey + (ridge - ey) * f
        prof.append((z + nrm[0] * thick * (1 - .35 * f), y + nrm[1] * thick * (1 - .1 * f) - .12 * np.sin(f * np.pi)))
    under = [(ez * .80, ey + ez * .2 * slope - .02), (ez + .02, ey - .03), (ez + nrm[0] * thick * .55 + .03, ey - .02 + nrm[1] * thick * .15), (ez + nrm[0] * thick * .98, ey + nrm[1] * thick * .55)]
    prof = np.array(under + prof)
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(prof, axis=0).T))])
    for s in (-1, 1):
        P = np.zeros((n + 1, len(prof), 3))
        P[..., 0] = xs[:, None]
        bump = .05 * fbm(xs[:, None] * 1.1 + 5 * s, run[None] * .9, 81, 3) + .022 * fbm(xs[:, None] * 7, run[None] * .9, 82, 2)
        P[..., 1] = prof[None, :, 1] + sag[:, None] * np.clip(run / run[-1], 0, 1)[None] + bump * nrm[1]
        P[..., 2] = s * (prof[None, :, 0] + bump * nrm[0])
        ao = np.where(np.arange(len(prof)) < 2, .32, np.where(np.arange(len(prof)) < 4, .7, 1.0))[None].repeat(n + 1, 0) * np.clip(.85 + 2.2 * bump, .6, 1)
        uv = np.stack(np.broadcast_arrays(xs[:, None] / 1.1, run[None] / 1.1), -1)
        v, t, u, nn, sh = cloth(P, 1, ao)
        o = np.stack(np.broadcast_arrays(0 * xs[:, None], np.where(np.arange(len(prof)) < 2, -1., .8)[None], s * .6), -1).reshape(-1, 3)
        nn = np.where((nn * o).sum(1, keepdims=True) < 0, -nn, nn)
        put(piece, surface, (v, H.fix(v, t, nn), uv.reshape(-1, 2), nn, sh), tone=.9)
        for e in (0, -1):                            # 박공 쪽의 두께
            top = P[e, 3:]
            low = np.stack([top[:, 0], top[:, 1] - thick * 1.12, top[:, 2] - s * thick * .1], -1)
            Q = np.stack([top + [np.sign(xs[e]) * .03, 0, 0], low], 1)
            skin(piece, surface, Q, 1.1, out=np.array([np.sign(xs[e]), 0, 0]), ao=np.stack([np.full(len(top), .85), np.full(len(top), .45)], 1), tone=.75)
        for i in range(int(2 * L / .085)):          # 처마 끝에 늘어진 짚
            x = -L + (i + g.random()) * .085
            y = np.interp(x, xs, P[:, 3, 1])
            z = np.interp(x, xs, P[:, 3, 2])
            long = g.uniform(.10, .24)
            v = np.array([(x - .03, y, z), (x + .03, y, z), (x + g.normal(0, .02), y - long, z - s * long * .35)])
            u0 = g.random(2)
            put(piece, surface, (v, np.array([(0, 1, 2)]), np.array([u0, u0 + [.06, 0], u0 + [.03, long]]), np.tile([0, .5, s * .87], (3, 1)), np.array([.9, .9, .55])), tone=g.uniform(.7, 1))
    r = np.linspace(0, np.pi, 7)                     # 용마루
    top = ridge + thick * .92
    P = np.stack(np.broadcast_arrays(xs[:, None], top - .20 + sag[:, None] + .28 * np.sin(r)[None] + .02 * fbm(xs[:, None] * 5, r[None] * 2, 83, 2), .46 * np.cos(r)[None]), -1)
    skin(piece, surface, P, 1.1, out=np.stack([r * 0, np.sin(r) + .1, np.cos(r)], -1)[None], tone=.62)
    for s in (-1, 1):
        for i, x in enumerate(np.arange(-L + .2, L - .3, .42)):
            y = top - .20 + np.interp(x, xs, sag)
            z0, z1 = (.44, .20) if i % 2 else (.20, .44)
            q = lambda z: y + .28 * np.sqrt(max(1 - (z / .47) ** 2, 0)) + .03
            put(piece, "bark", log((x, q(z0), s * z0), (x + .42, q(z1), s * z1), .014, i, sides=5, ends=False)[0], tone=.7)
    return top


def boards(piece, X, Z, eave, ridge, g, over=.5, gable=.4, surface="tile", row=.30, wide=.24):
    """널이나 기와를 켜켜이 얹은 지붕"""
    L = X + gable
    slope = np.hypot(Z + over, (ridge - eave) * (Z + over) / Z)
    drop = (ridge - eave) * (Z + over) / Z
    m = int(slope / row)
    for s in (-1, 1):
        P = np.array([[(-L, ridge, 0), (-L, ridge - drop, s * (Z + over))], [(L, ridge, 0), (L, ridge - drop, s * (Z + over))]], float)
        skin(piece, "plank", P, 1.5, out=np.array([0, -1., 0]), tone=.35)
        for j in range(m + 1):
            f0, f1 = max(j - .25, 0) / m, min((j + 1.02) / m, 1.02)
            n = int(2 * L / wide)
            xs = np.linspace(-L, L, n * 2 + 1) + (wide / 2 if j % 2 else 0) * .5
            h = .055 + .012 * fbm(xs * 3 + j, xs * 0 + j * 1.7, 91, 2)
            P = np.stack([np.stack([xs, ridge + (.02 if k == 0 else 1) * h - drop * f - (0 if k < 2 else .05), xs * 0 + s * ((Z + over) * f + .02 * (k == 2))], -1) for k, f in ((0, f0), (1, f1), (2, f1))], 1)
            P[..., 1] += .012 * (np.arange(len(xs)) % 2)[:, None]
            uv = np.stack(np.broadcast_arrays(xs[:, None] / 1.9, (np.array([f0, f1, f1 + .02]) * slope / 1.9)[None]), -1)
            skin(piece, surface, P, 1, out=np.array([0, .8, s * .6]), ao=np.array([.45, 1, .6])[None].repeat(len(xs), 0) * (.8 + .2 * g.random((len(xs), 1))), tone=.85, uv=uv)
    for i in range(int(2 * L / .34)):
        put(piece, surface, turn(block((.40, .12, .30), int(g.integers(9999)), sub=2), g.normal(0, .04), (-L + (i + .5) * .34, ridge + .08, 0)), tone=g.uniform(.6, 1))
    for e in (-1, 1):
        for s in (-1, 1):
            put(piece, "timber", beam((e * (L - .04), ridge - .10, 0), (e * (L - .04), ridge - drop - .06, s * (Z + over)), .06, .22, 5, up=UP), tone=.6)


def chimney(piece, x, z, low, top, g, w=.72, d=.72):
    y = low
    while y < top:
        h = g.uniform(.20, .28)
        for sx in (-1, 1):
            for sz in (-1, 1):
                put(piece, "rock", turn(block((w * .56, h * 1.08, d * .56), int(g.integers(9999)), sub=2), g.normal(0, .05), (x + sx * w * .24, y + h / 2, z + sz * d * .24)), tone=g.uniform(.5, .95))
        y += h * .95
    put(piece, "rock", turn(block((w * 1.35, .12, d * 1.35), 9, sub=3), .03, (x, top + .04, z)), tone=.7)
    put(piece, "dark", turn(block((w * .5, .1, d * .5), 10, sub=2), 0, (x, top + .10, z)), tone=.2)


def house(piece, X, Z, seed, floor=.45, high=2.6, pitch=1.05, roof="thatch", fronts=(), backs=(), ends=((), ()), entry=0.0, stack=None, upper=0.0, jut=.35, gable="plaster", stone_floor=False):
    """기둥을 세우고 흙을 바른 집. fronts, backs, ends는 창의 자리(벽을 따라 가운데에서 잰 x). upper가 있으면 이층이 앞뒤로 조금 나온다"""
    g = np.random.default_rng(seed)
    footing(piece, X, Z, floor, g)
    y0, y1 = floor, floor + high
    sides = lambda X, Z: (Side((-X, Z), (X, Z), (0, 1)), Side((X, -Z), (-X, -Z), (0, -1)), Side((X, Z), (X, -Z), (1, 0)), Side((-X, -Z), (-X, Z), (-1, 0)))
    for i, s in enumerate(sides(X, Z)):
        spots = (fronts, backs, ends[0], ends[1])[i]
        holes = [(s.L / 2 + q, .42, y0 + .85, y0 + 1.85) for q in spots]
        if i == 0:
            holes.append((s.L / 2 + entry, .52, y0, y0 + 2.0))
        if stone_floor:
            face(piece, "wall", s.a, s.b, y0, y1, s.out, 2.3, .9, seed + i, rough=.05)
            bar(piece, s, 0, y1 - .12, s.L, y1 - .12, .24, .16, i)
        else:
            face(piece, "plaster", s.a, s.b, y0, y1, s.out, 1.8, .9, seed + i)
            framing(piece, s, y0, y1, g, holes)
        for q in spots:
            window(piece, s, s.L / 2 + q, .42, y0 + .85, y0 + 1.85, g)
    door(piece, sides(X, Z)[0], X + entry, .50, y0 + 2.0, g, lo=y0)
    put(piece, "rock", turn(block((1.7, .22, 1.0), seed + 3, sub=3), .02, (entry, y0 - .30, Z + .62)), tone=.75)
    X1, Z1 = X, Z
    if upper:
        X1, Z1 = X + .12, Z + jut
        for x in np.arange(-X + .1, X, .62):         # 이층을 받치는 들보
            for s in (-1, 1):
                put(piece, "timber", beam((x, y1 + .02, s * (Z - .3)), (x, y1 + .02, s * (Z1 + .10)), .16, .18, int(x * 9), size=.9), tone=.6)
        P = np.array([[(-X1, y1 + .1, -Z1), (-X1, y1 + .1, Z1)], [(X1, y1 + .1, -Z1), (X1, y1 + .1, Z1)]], float)
        skin(piece, "plank", P, 1.5, out=-UP, tone=.4)
        y2 = y1 + .1
        y1 = y2 + upper
        for i, s in enumerate(sides(X1, Z1)):
            count = max(2, round(s.L / 2.6))
            spots = [(k + .5) / count * s.L for k in range(count)]
            holes = [(q, .40, y2 + .75, y2 + 1.75) for q in spots]
            face(piece, "plaster", s.a, s.b, y2, y1, s.out, 1.8, .92, seed + 9 + i)
            framing(piece, s, y2, y1, g, holes, 1.2)
            for q in spots:
                window(piece, s, q, .40, y2 + .75, y2 + 1.75, g)
    ridge = y1 + Z1 * pitch
    for e in (-1, 1):                                # 박공
        s = Side((e * X1, e * Z1), (e * X1, -e * Z1), (e, 0))
        peak = lambda t: y1 - .1 + (ridge - y1) * (1 - abs(t * 2 - 1))
        face(piece, gable, s.a, s.b, y1 - .12, ridge, s.out, 1.8, .88, seed + 20 + e, top=peak, dark=False)
        bar(piece, s, 0, y1, s.L, y1, .22, .14, 5)
        bar(piece, s, s.L / 2, y1, s.L / 2, ridge - .1, .18, .10, 6)
        for k in (-1, 1):
            bar(piece, s, s.L / 2 + k * s.L * .47, y1 + .05, s.L / 2, ridge - .06, .20, .12, 7 + k)
            bar(piece, s, s.L / 2, y1 + .15, s.L / 2 + k * s.L * .25, y1 + (ridge - y1) * .46, .14, .08, 9 + k)
        if ridge - y1 > 2.6:
            window(piece, s, s.L / 2 + .55 * 0, .30, y1 + .55, y1 + 1.2, g, False)
    if roof == "thatch":
        top = thatch(piece, X1, Z1, y1, ridge, g)
    else:
        boards(piece, X1, Z1, y1 + .05, ridge + .05, g, surface=roof); top = ridge
    if stack is not None:
        chimney(piece, stack[0], stack[1], y1 - .2 if abs(stack[0]) < X - .2 else -.5, top + .75, g)
    solid(piece, (0, (y1 - .8) / 2, 0), (2 * X + .1, y1 + .8, 2 * Z + .1))
    if upper:
        solid(piece, (0, floor + high + upper / 2, 0), (2 * X1, upper, 2 * Z1))
    for s in (-1, 1):
        solid(piece, (0, (y1 + ridge) / 2, s * Z1 * .35), (2 * X1, ridge - y1, Z1 * .8))


def cottage():
    house("cottage", 3.7, 2.5, 101, fronts=(1.7,), backs=(-1.2, 1.3), ends=((0.3,), ()), entry=-1.0, stack=(2.3, -.3))
    pile("cottage", (-2.6, 0, -3.1), 9)


def farmhouse():
    house("farmhouse", 5.4, 3.0, 102, fronts=(-3.6, 2.0, 3.9), backs=(-3.4, 0, 3.2), ends=((-.9, .9), (.8,)), entry=-.6, stack=(-2.4, .2), pitch=1.1)
    pile("farmhouse", (3.2, 0, -3.6), 12)


def longhouse():
    house("longhouse", 6.6, 2.7, 103, high=2.35, fronts=(-4.8, -2.4, 3.0, 5.0), backs=(-4.2, 2.0), ends=((0,), (.4,)), entry=.6, stack=(4.6, -.2), pitch=1.15)
    pile("longhouse", (-3.6, 0, -3.25), 14)


def pile(piece, at, n):
    """벽에 기대 쌓은 장작"""
    g = np.random.default_rng(int(n))
    for i in range(n * 3):
        r, k = i // n, i % n
        body, end = log((at[0] + (k - n / 2) * .15 + .07 * (r % 2), .08 + r * .125, at[2] - .22), (at[0] + (k - n / 2) * .15 + .07 * (r % 2), .08 + r * .125, at[2] + .24), g.uniform(.055, .072), i, sides=7, step=.3, size=.5)
        put(piece, "bark", body, tone=.8), put(piece, "logend", end, tone=g.uniform(.7, 1))


def planked(piece, s, y0, y1, g, top=None, holes=(), wide=.24, surface="plank"):
    """세로 널을 댄 벽"""
    n = int(s.L / wide)
    for i in range(n):
        x = (i + .5) * s.L / n
        hi = y1 if top is None else top(x / s.L)
        cuts = [(q[2], q[3]) for q in holes if abs(x - q[0]) < q[1]]
        runs = [(y0, cuts[0][0]), (cuts[0][1], hi)] if cuts else [(y0, hi)]
        for a, b in runs:
            if b - a > .1:
                bar(piece, s, x, a - g.uniform(0, .04), x, b, s.L / n - .012, .035, int(g.integers(9999)), g.uniform(.5, 1), surface, .02)


def barn():
    g = np.random.default_rng(104)
    X, Z, y0, y1 = 6.6, 3.7, .35, 3.3
    footing("barn", X, Z, y0, g)
    ridge = y1 + Z * 1.1
    F, B, R, L = Side((-X, Z), (X, Z), (0, 1)), Side((X, -Z), (-X, -Z), (0, -1)), Side((X, Z), (X, -Z), (1, 0)), Side((-X, -Z), (-X, Z), (-1, 0))
    gate_ = (X, 1.65, -1, 3.0)
    for s, holes in ((F, [gate_]), (B, []), (R, []), (L, [])):
        planked("barn", s, y0 - .1, y1 + .1, g, holes=holes)
        for x in np.linspace(.1, s.L - .1, max(round(s.L / 2.2), 2) + 1):
            if not holes or abs(x - X) > 1.8:
                bar("barn", s, x, y0, x, y1, .22, .10, int(x * 7), .5, off=.06)
        if s is not F:
            bar("barn", s, 0, (y0 + y1) / 2, s.L, (y0 + y1) / 2, .18, .08, 3, .5, off=.06)
    for e in (-1, 1):
        s = Side((e * X, e * Z), (e * X, -e * Z), (e, 0))
        planked("barn", s, y1, ridge, g, top=lambda t: y1 + (ridge - y1) * (1 - abs(2 * t - 1)))
        bar("barn", s, 0, y1, s.L, y1, .22, .12, 4, .5, off=.07)
    # 안이 들여다보이는 큰 문: 문짝은 활짝 열려 있다
    P = np.array([[(-X + .1, .06, -Z + .1), (-X + .1, .06, Z - .1)], [(X - .1, .06, -Z + .1), (X - .1, .06, Z - .1)]], float)
    skin("barn", "ground", P, 1.6, out=UP, tone=.5)
    skin("barn", "straw", np.stack(np.broadcast_arrays(np.linspace(-X + .3, X - .3, 40)[:, None], .10 + 1.5 * np.clip(np.abs(np.linspace(-1, 1, 40)[:, None]) - .32, 0, 1) ** .6 * np.clip((1.0 - np.linspace(0, 1, 14)[None]) * 1.4, 0, 1) + .08 * fbm(np.linspace(0, 9, 40)[:, None], np.linspace(0, 5, 14)[None], 5, 3), np.linspace(-Z + .2, 1.4, 14)[None]), -1), 1.1, out=UP, tone=.6)
    for e in (-1, 1):
        a = np.array([e * 1.72, Z + .06])
        w = a + np.array([e * 1.45, .55])
        s = Side(a, w, (-.3 * e * 0, 1.0))
        planked("barn", s, .18, 2.95, g)
        bar("barn", s, .05, .5, s.L - .05, 2.6, .14, .05, 5, .55, off=.06)
        for y in (.5, 2.6):
            bar("barn", s, .02, y, s.L - .02, y, .15, .05, 6, .55, off=.065)
        bar("barn", F, X + e * 1.72, 0, X + e * 1.72, 3.1, .24, .22, 7, .55, off=.04)
    bar("barn", F, X - 1.95, 3.1, X + 1.95, 3.1, .26, .24, 8, .55, off=.05)
    thatch("barn", X, Z, y1, ridge, g, over=.7, gable=.5)
    for p, q in (((-X, 1.6, 0), (.12, 3.8, 2 * Z)), ((X, 1.6, 0), (.12, 3.8, 2 * Z)), ((0, 1.6, -Z), (2 * X, 3.8, .12)), ((-(X + 1.7) / 2, 1.6, Z), (X - 1.7, 3.8, .14)), (((X + 1.7) / 2, 1.6, Z), (X - 1.7, 3.8, .14)), ((0, 3.6, Z), (3.4, 1.0, .14))):
        solid("barn", p, q)
    for s in (-1, 1):
        solid("barn", (-X * .62, .5, -1.4), (4.6, 1.6, 3.6)), solid("barn", (X * .62, .5, -1.4), (4.6, 1.6, 3.6))
        solid("barn", (0, (y1 + ridge) / 2 + .3, s * Z * .4), (2 * X, (ridge - y1) * .9, Z * .7))


def store():
    """쥐가 오르지 못하게 버섯돌 위에 올린 곡식 창고"""
    g = np.random.default_rng(105)
    X, Z, y0, y1 = 2.3, 1.9, .95, 3.0
    for x in (-X + .25, 0, X - .25):
        for z in (-Z + .25, Z - .25):
            put("store", "rock", turn(block((.42, .95, .42), int(g.integers(999)), sub=2), g.uniform(0, 3), (x, .25, z)), tone=.8)
            put("store", "rock", turn(stone((.82, .26, .82), int(g.integers(999)), sub=3), g.uniform(0, 3), (x, .80, z)), tone=.9)
    for z in (-Z, 0, Z):
        put("store", "timber", beam((-X - .1, y0, z), (X + .1, y0, z), .2, .2, 3), tone=.5)
    for s in (Side((-X, Z), (X, Z), (0, 1)), Side((X, -Z), (-X, -Z), (0, -1)), Side((X, Z), (X, -Z), (1, 0)), Side((-X, -Z), (-X, Z), (-1, 0))):
        planked("store", s, y0 + .05, y1, g)
        for x in (.1, s.L / 2, s.L - .1):
            if s.out[1] != 1 or x != s.L / 2:
                bar("store", s, x, y0, x, y1, .18, .1, 3, .5, off=.06)
    door("store", Side((-X, Z), (X, Z), (0, 1)), X, .42, y1 - .2, g, step=False, lo=y0 + .1)
    ridge = y1 + Z * 1.15
    for e in (-1, 1):
        planked("store", Side((e * X, e * Z), (e * X, -e * Z), (e, 0)), y1, ridge, g, top=lambda t: y1 + (ridge - y1) * (1 - abs(2 * t - 1)))
    thatch("store", X, Z, y1, ridge, g, over=.45, gable=.35, thick=.28)
    for i in range(4):
        put("store", "plank", beam((-.5, .12 + i * .24, Z + 1.15 - i * .27), (.5, .12 + i * .24, Z + 1.15 - i * .27), .26, .05, i), tone=.7)
    solid("store", (0, 1.6, 0), (2 * X, 4.4, 2 * Z))


def inn():
    """길가 여관: 돌로 쌓은 아래층, 나온 이층, 기와지붕, 간판과 걸상"""
    house("inn", 7.4, 4.0, 106, floor=.40, high=2.9, upper=2.5, jut=.45, roof="tile", fronts=(-5.4, -3.2, 2.6, 5.2), backs=(-4.5, -1.2, 2.2, 5.2), ends=((-1.6, 1.6), (0,)), entry=-.4, stack=(4.6, -.6), pitch=.92, stone_floor=True)
    g = np.random.default_rng(1)
    chimney("inn", -5.2, .7, 5.8, 10.8, g)
    F = Side((-7.4, 4.0), (7.4, 4.0), (0, 1))
    put("inn", "timber", beam((1.3, 3.05, 4.0), (1.3, 3.05, 5.75), .13, .13, 4), tone=.6)
    put("inn", "timber", beam((1.3, 2.35, 4.02), (1.3, 3.0, 4.9), .09, .09, 5), tone=.6)
    for z in (4.95, 5.6):
        put("inn", "iron", log((1.3, 2.98, z), (1.3, 2.72, z), .012, 1, sides=5)[0], tone=.8)
    for i in range(4):
        put("inn", "painted", beam((1.3, 2.66 - i * .16, 4.85), (1.3, 2.66 - i * .16, 5.70), .05, .155, 20 + i, up=UP), tone=.95)
    for s in (-1, 1):           # 밀 이삭 간판
        for k in range(5):
            for e in (-1, 1):
                put("inn", "gold", turn(stone((.03, .10, .055), k, sub=2), 0, (1.3 + s * .035, 2.24 + k * .075, 5.275 + e * (.04 + .012 * k))), tone=.9)
        put("inn", "gold", log((1.3 + s * .032, 2.10, 5.275), (1.3 + s * .032, 2.62, 5.275), .009, 1, sides=5)[0], tone=.9)
    for x in (-6.4, 3.6):        # 바깥 걸상과 탁자
        put("inn", "plank", beam((x, .78, 6.1), (x + 2.2, .78, 6.1), .75, .06, 7), tone=.8)
        for q in (.25, 1.95):
            put("inn", "timber", beam((x + q, -.1, 6.1), (x + q, .75, 6.1), .1, .5, 8, up=(0, 0, 1.)), tone=.6)
        for z in (5.35, 6.85):
            put("inn", "plank", beam((x, .46, z), (x + 2.2, .46, z), .30, .05, 9), tone=.75)
            for q in (.25, 1.95):
                put("inn", "timber", beam((x + q, -.1, z), (x + q, .44, z), .07, .22, 8, up=(0, 0, 1.)), tone=.6)
        solid("inn", (x + 1.1, .4, 6.1), (2.2, .9, 1.8))


def stable():
    """한쪽이 트인 마구간"""
    g = np.random.default_rng(107)
    X, Z = 4.8, 2.3
    footing("stable", X, Z, .15, g)
    B, R, L = Side((X, -Z), (-X, -Z), (0, -1)), Side((X, Z), (X, -Z), (1, 0)), Side((-X, -Z), (-X, Z), (-1, 0))
    lean = lambda t: 3.2 - .9 * t
    planked("stable", B, .1, 2.35, g), planked("stable", R, .1, 3, g, top=lean), planked("stable", L, .1, 3, g, top=lambda t: 3.2 - .9 * (1 - t))
    for x in np.linspace(-X, X, 5):
        put("stable", "timber", beam((x, -.2, Z), (x, 3.15, Z), .2, .2, int(x)), tone=.55)
        put("stable", "timber", beam((x, 3.28, Z + .6), (x, 2.28, -Z - .4), .14, .18, 3), tone=.55)
        if abs(x) < X:
            planked("stable", Side((x, Z), (x, -Z), (1, 0)), .1, 1.4, g)
    put("stable", "timber", beam((-X - .1, 3.15, Z), (X + .1, 3.15, Z), .2, .22, 4), tone=.55)
    for j in range(9):
        f0, f1 = j / 9 - .02, (j + 1) / 9 + .03
        for i in range(int((2 * X + 1) / .3)):
            x = -X - .5 + (i + .5) * .3
            p = lambda f, u: np.array([x, 3.42 - 1.05 * f + u, Z + .7 - f * (2 * Z + 1.2)])
            put("stable", "shingle", beam(p(f0, .05), p(f1, .01), .285, .022, int(g.integers(9999)), up=UP), tone=g.uniform(.5, 1))
    P = np.array([[(-X, .05, -Z), (-X, .05, Z)], [(X, .05, -Z), (X, .05, Z)]], float)
    skin("stable", "straw", P, 1.3, out=UP, tone=.55)
    for x in np.linspace(-X, X, 5)[:-1] + 1.2:
        put("stable", "plank", beam((x - .8, 1.0, -Z + .3), (x + .8, 1.0, -Z + .3), .45, .05, 3), tone=.6)
        put("stable", "plank", beam((x - .8, 1.2, -Z + .55), (x + .8, 1.2, -Z + .55), .04, .35, 4), tone=.65)
        put("stable", "straw", turn(stone((1.4, .4, .4), int(x * 9), sub=3), 0, (x, 1.18, -Z + .28)), tone=.8)
    solid("stable", (0, 1.2, -Z), (2 * X, 2.8, .16)), solid("stable", (-X, 1.4, 0), (.16, 3.2, 2 * Z)), solid("stable", (X, 1.4, 0), (.16, 3.2, 2 * Z)), solid("stable", (0, 2.95, 0), (2 * X + .8, .2, 2 * Z + 1))
    for x in np.linspace(-X, X, 5)[1:-1]:
        solid("stable", (x, .7, 0), (.12, 1.6, 2 * Z))


def mill():
    """돌로 쌓은 풍차. 나무 갓이 얹혀 있고 날개의 굴대는 +z로 나온다(높이 10.1, 앞으로 3.05)"""
    g = np.random.default_rng(108)
    R, Rt, high, W_ = 3.6, 2.45, 9.0, 60
    a = np.linspace(0, TAU, W_ + 1)
    y = np.linspace(-1.0, high, 34)
    r = R + (Rt - R) * np.clip(y / high, 0, 1) ** .9 + .18 * np.clip(1 - (y + 1) / 1.6, 0, 1)
    P = np.stack([np.cos(a)[:, None] * (r[None] + .035 * fbm(np.cos(a)[:, None] * 5, np.sin(a)[:, None] * 5 + y[None] * 1.3, 45, 3)), np.broadcast_to(y, (W_ + 1, len(y))), np.sin(a)[:, None] * (r[None] + .035 * fbm(np.cos(a)[:, None] * 5, np.sin(a)[:, None] * 5 + y[None] * 1.3, 45, 3))], -1)
    uv = np.stack(np.broadcast_arrays((a * 3.1 / 2.3)[:, None], -y[None] / 2.3), -1)
    o = np.stack([np.cos(a), a * 0, np.sin(a)], -1)[:, None]
    skin("mill", "white", P, 1, out=o, ao=np.broadcast_to(np.clip(.6 + .4 * y / 1.2, .6, 1) * np.clip(.5 + (high - y) / 1.0, .55, 1), P.shape[:2]), tone=.95, uv=uv)
    for k in range(26):                               # 밑동과 회가 떨어진 자리의 돌
        q = k / 26 * TAU
        for j in range(3):
            yy = -.2 + j * .3
            rr = R + .10 - j * .03
            put("mill", "rock", turn(block((.86, .32, .3), int(g.integers(9999)), sub=2), -q + np.pi / 2, (np.cos(q + j * .12) * rr, yy, np.sin(q + j * .12) * rr)), tone=g.uniform(.55, 1))
    s = Side((-1.2, R - .10), (1.2, R - .10), (0, 1))
    door("mill", s, 1.2, .55, 2.15, g, lo=.05)
    for yy, back in ((3.6, .0), (6.3, .0)):
        z = R + (Rt - R) * (yy / high) ** .9
        for way in (0, 2.1, 4.2):
            c, k = np.sin(way), np.cos(way)
            t = Side((c * z - k * .6, k * z + c * .6), (c * z + k * .6, k * z - c * .6), (c, k))
            window("mill", t, .6, .30, yy, yy + .75, g, False)
    # 난간 두른 마루
    for k in range(40):
        q = (k + .5) / 40 * TAU
        put("mill", "plank", beam((np.cos(q) * 2.6, 3.25, np.sin(q) * 2.6), (np.cos(q) * 4.35, 3.22, np.sin(q) * 4.35), .52, .05, k), tone=g.uniform(.6, 1))
        if k % 4 == 0:
            put("mill", "timber", beam((np.cos(q) * 3.1, 1.9, np.sin(q) * 3.1), (np.cos(q) * 4.1, 3.15, np.sin(q) * 4.1), .14, .14, k), tone=.6)
            put("mill", "timber", beam((np.cos(q) * 4.25, 3.2, np.sin(q) * 4.25), (np.cos(q) * 4.25, 4.15, np.sin(q) * 4.25), .09, .09, k), tone=.65)
        w = q + TAU / 40
        for h in (3.68, 4.12):
            put("mill", "timber", beam((np.cos(q) * 4.25, h, np.sin(q) * 4.25), (np.cos(w) * 4.25, h, np.sin(w) * 4.25), .06, .07, k), tone=.7)
    # 갓: 널을 두른 배 모양
    f = np.linspace(0, 1, 9)[:, None]
    b = np.linspace(0, TAU, 41)[None]
    rr = (Rt + .32) * np.cos(f * np.pi / 2) ** .62
    cap = np.stack(np.broadcast_arrays(np.cos(b) * rr, high + .15 + 2.5 * np.sin(f * np.pi / 2) ** .9, np.sin(b) * rr * 1.12), -1)
    skin("mill", "shingle", cap, 1.3, out=np.stack(np.broadcast_arrays(np.cos(b), f + .1, np.sin(b)), -1), ao=.75 + .25 * f * np.ones((9, 41)), tone=.8)
    for k in range(36):
        q = k / 36 * TAU
        put("mill", "timber", beam((np.cos(q) * (Rt + .34), high + .02, np.sin(q) * (Rt + .34) * 1.12), (np.cos(q + .18) * (Rt + .34), high + .02, np.sin(q + .18) * (Rt + .34) * 1.12), .16, .26, k), tone=.6)
    skin("mill", "dark", np.stack(np.broadcast_arrays(np.cos(b) * f * 2.7, high - .1 + 0 * b * f, np.sin(b) * f * 2.9), -1), out=-UP, tone=.3)
    put("mill", "timber", log((0, 10.1, 1.0), (0, 10.1, 3.35), .22, 5, sides=12)[0], tone=.6)
    put("mill", "timber", beam((-.75, 9.75, 2.5), (.75, 9.75, 2.5), .3, .4, 4), tone=.55)
    put("mill", "timber", beam((0, 9.9, -2.6), (0, 3.6, -5.6), .16, .16, 6), tone=.6)          # 갓을 돌리는 긴 장대
    for e in (-1, 1):
        put("mill", "timber", beam((e * 1.5, 9.6, -2.0), (0, 3.7, -5.5), .11, .11, 7 + e), tone=.6)
    for i in range(16):
        q, w = i / 16 * TAU, (i + .5) / 16 * TAU
        solid("mill", (np.cos(w) * 3.1, 4.4, np.sin(w) * 3.1), (.9 if abs(np.angle(np.exp(1j * (w - np.pi / 2)))) > .01 else .9, 11, 1.4), -w)
    k = np.linspace(0, TAU, 33)
    v = np.vstack([np.stack([np.cos(k) * q, k * 0 + 3.27, np.sin(k) * q], -1) for q in (2.6, 4.35)]); i = np.arange(32)
    put("mill", "solid", (v, np.concatenate([np.stack([i, i + 1, i + 34], -1), np.stack([i, i + 34, i + 33], -1)]), v[:, :2], v * 0 + UP, np.ones(len(v))))


def sails():
    """날개 넷. 살마다 천을 반쯤 폈다. z가 앞"""
    g = np.random.default_rng(109)
    put("sails", "timber", log((0, 0, -.25), (0, 0, .32), .30, 3, sides=12)[0], tone=.5)
    for k in range(4):
        q = k * np.pi / 2 + .3
        c, s = np.cos(q), np.sin(q)
        at = lambda r, w, z=0.0: np.array([c * r - s * w, s * r + c * w, .12 + z])
        put("sails", "timber", beam(at(-.2, 0), at(7.3, 0), .19, .17, k, up=(0, 0, 1.)), tone=.65)
        for i in range(17):
            r = 1.5 + i * .355
            put("sails", "plank", beam(at(r, -.35, .02), at(r, 1.45, .10), .055, .03, i, up=(0, 0, 1.)), tone=g.uniform(.6, .9))
        for w, z in ((-.35, .02), (.55, .065), (1.45, .10)):
            put("sails", "plank", beam(at(1.4, w, z), at(7.25, w, z), .05, .035, 30, up=(0, 0, 1.)), tone=.8)
        u, w = np.meshgrid(np.linspace(1.5, 7.2, 26), np.linspace(.04, 1.42, 9), indexing="ij")
        z = .10 + .05 * (w - .04) + .05 * np.sin(u * 8.8) * .5 + .05 * np.sin(np.pi * (w - .04) / 1.38)
        P = np.stack([c * u - s * w, s * u + c * w, .12 + z], -1)
        for o in (1,):
            v, t, uv, n, sh = cloth(P, 1.2)
            n = np.where(n[:, 2:] < 0, -n, n)
            put("sails", "canvas", (v, H.fix(v, t, n), uv, n, .75 + .25 * np.sin(u.ravel() * 8.8) * .5 + .1), tone=.9)


def span():
    """아우렌 강을 건너는 세 무지개 돌다리. x를 따라 -26에서 26까지, 원점은 가운데 물 위 3m의 길바닥"""
    g = np.random.default_rng(110)
    W_, L, D = 2.7, 26.0, 7.5
    R, pier = 5.4, 1.35
    mids = np.array([-(2 * R + 2 * pier), 0, 2 * R + 2 * pier]) * .98
    crown = lambda x: .75 * np.cos(np.clip(x / L, -1, 1) * np.pi / 2) ** 1.4 - .1
    spring = -3.9

    def under(x):
        out = np.full(np.shape(x), -D, float)
        for m in mids:
            q = np.abs(x - m) < R
            out = np.where(q, spring + 3.25 * np.sqrt(np.clip(1 - ((x - m) / R) ** 2, 0, 1)), out)
        return out
    x = np.unique(np.concatenate([np.linspace(-L, L, 150)] + [np.linspace(m - R, m + R, 44) for m in mids] + [np.array([m - R - .002, m + R + .002]) for m in mids]))
    for s in (-1, 1):
        r = np.linspace(0, 1, 18)
        y = under(x)[:, None] + (crown(x) - under(x))[:, None] * r
        P = np.stack(np.broadcast_arrays(x[:, None], y, s * (W_ + .32) + s * .035 * fbm(x[:, None] * 1.7, y * 1.7, 61, 3)), -1)
        skin("span", "wall", P, out=np.array([0, 0, s]), ao=np.clip(.5 + .5 * r + 0 * y, .45, 1) * np.where(y < -5, .7, 1), tone=.9, uv=np.stack(np.broadcast_arrays(x[:, None] / 2.3, -y / 2.3), -1))
        for m in mids:
            for q in np.linspace(.05, np.pi - .05, 33):
                c = np.array([m + np.cos(q) * (R + .20), spring + np.sin(q) * 3.45])
                z = np.pi / 2 - np.arctan2(np.sin(q) * R, np.cos(q) * 3.25)
                A = np.array([[np.cos(z), np.sin(z), 0], [-np.sin(z), np.cos(z), 0], [0, 0, 1]])
                v = block((.52, .62, .42), int(g.integers(9999)), sub=2)
                put("span", "rock", (v[0] @ A.T + [c[0], c[1], s * (W_ + .26)], v[1], v[2], v[3] @ A.T, v[4]), tone=g.uniform(.6, 1))
        for k in (-1, 1):                            # 물살을 가르는 뾰족한 다릿기둥
            px = k * (R + pier) * .98
            tip = np.array([px, s * (W_ + 2.3)])
            for e in (-1, 1):
                a = np.array([px + e * (pier + .1), s * (W_ + .25)])
                f, h = np.meshgrid(np.linspace(0, 1, 7), np.linspace(-D, -.15, 16), indexing="ij")
                P = np.stack([a[0] + (tip[0] - a[0]) * f, h, a[1] + (tip[1] - a[1]) * f], -1)
                skin("span", "wall", P, out=np.array([e * .8, 0, s * .6]), ao=np.clip(.55 + .5 * (h + 5) / 4, .45, 1), tone=.85, uv=np.stack([f * 1.1, -h / 2.3], -1))
            v = np.array([(px - pier - .15, -.12, s * (W_ + .2)), (px + pier + .15, -.12, s * (W_ + .2)), (px, -.12, s * (W_ + 2.45))])
            put("span", "rock", (v, H.fix(v, np.array([(0, 1, 2)]), v * 0 + UP), v[:, [0, 2]] / 1.5, v * 0 + UP, np.ones(3)), tone=.8)
            solid("span", (px, -3.8, s * (W_ + 1.0)), (2.2, 7.2, 1.8))
    for m in mids:
        q = np.linspace(0, np.pi, 33)
        P = np.stack(np.broadcast_arrays((m + np.cos(q) * R)[:, None], (spring + np.sin(q) * 3.25)[:, None], np.linspace(-W_ - .3, W_ + .3, 9)[None]), -1)
        skin("span", "wall", P, out=np.stack([-np.cos(q), -np.sin(q), 0 * q], -1)[:, None], ao=np.full(P.shape[:2], .42), tone=.7)
    for px in [k * (R + pier) * .98 for k in (-1, 1)] + [-L, L]:          # 다릿기둥의 안쪽 면
        for e in (-1, 1):
            P = np.stack(np.broadcast_arrays(px + e * (pier + .14) if abs(px) < L else np.sign(px) * (L - 2.8) * 0 + mids[0 if px < 0 else 2] + np.sign(px) * R, np.linspace(-D, spring, 8)[:, None], np.linspace(-W_ - .3, W_ + .3, 9)[None]), -1)
            skin("span", "wall", P, out=np.array([e if abs(px) < L else -np.sign(px), 0, 0]), ao=np.full(P.shape[:2], .45), tone=.7)
    zz = np.linspace(-W_ - .22, W_ + .22, 11)
    P = np.stack(np.broadcast_arrays(x[:, None], crown(x)[:, None] + .02 * fbm(x[:, None], zz[None], 62, 2), zz[None]), -1)
    skin("span", "cobble", P, out=UP, tone=.85, uv=np.stack([P[..., 0], P[..., 2]], -1) / 1.9)
    put("span", "solid", (P.reshape(-1, 3), cloth(P, 1)[1], P.reshape(-1, 3)[:, :2], P.reshape(-1, 3) * 0 + UP, np.ones(P.shape[0] * P.shape[1])))
    for s in (-1, 1):
        d = -L + .3
        while d < L:
            w = g.uniform(.62, .95)
            for k in range(3):
                put("span", "rock", turn(block((w * 1.03, .32, .46), int(g.integers(9999)), sub=2), g.normal(0, .02), (d + w / 2 + (.2 if k == 1 else 0), crown(d) + .14 + .30 * k, s * (W_ + .10))), tone=g.uniform(.55, 1))
            put("span", "rock", turn(block((w * 1.05, .14, .60), int(g.integers(9999)), sub=2), 0, (d + w / 2, crown(d) + 1.06, s * (W_ + .10))), tone=g.uniform(.7, 1))
            d += w
        solid("span", (0, .9, s * (W_ + .12)), (2 * L, 2.6, .42))
        for e in (-1, 1):                            # 다리 끝의 돌기둥
            for k in range(6):
                put("span", "rock", turn(block((.85, .36, .85), int(g.integers(9999)), sub=2), g.normal(0, .03), (e * (L + .1), -.4 + k * .34, s * (W_ + .15))), tone=g.uniform(.6, 1))
            put("span", "rock", turn(stone((1.0, .55, 1.0), 31, sub=3), .2, (e * (L + .1), 1.72, s * (W_ + .15))), tone=.9)
            solid("span", (e * (L + .1), .7, s * (W_ + .15)), (.9, 2.6, .9))


def lancet(piece, s, x, half, lo, hi, g, depth=.7):
    """뾰족한 무지개 창의 테두리 돌. hi는 무지개가 시작하는 높이"""
    for e in (-1, 1):
        y = lo
        while y < hi - .05:
            h = g.uniform(.28, .4)
            p = s.at(x + e * (half + .08), y + h / 2)
            put(piece, "rock", turn(block((.34, h * 1.04, depth + .16), int(g.integers(9999)), sub=2), np.arctan2(-s.way[1], s.way[0]), p), tone=g.uniform(.6, 1))
            y += h
        for q in np.linspace(.06, 1.0, 6):           # 두 원이 만나 뾰족해진다
            a = q * np.arccos(.5)
            px, py = -e * half + e * 2 * half * np.cos(a), hi + 2 * half * np.sin(a)
            p = s.at(x + px + e * .08, py)
            put(piece, "rock", turn(block((.36, .40, depth + .16), int(g.integers(9999)), sub=2), np.arctan2(-s.way[1], s.way[0]), p), tone=g.uniform(.6, 1))


FINE = [.22, 12]          # 돌벽의 그물눈(m)과 줄의 수. 큰 성은 성기게 짠다(war_places.py)


def pierced(piece, a, b, tops, thick, holes, seed, low=-.6):
    """창이 뚫린 돌벽. holes: (가운데, 반폭, 아래, 무지개가 시작하는 높이)"""
    g = np.random.default_rng(seed)
    a, b = np.array(a, float), np.array(b, float)
    L = np.linalg.norm(b - a); way = (b - a) / L; side = np.array([-way[1], way[0]])
    xs = np.unique(np.concatenate([np.linspace(0, L, int(L / FINE[0]) + 1)] + [np.linspace(q[0] - q[1], q[0] + q[1], 11) for q in holes] + [np.clip([q[0] - q[1] - .002, q[0] + q[1] + .002], 0, L) for q in holes]))
    top = np.interp(xs, np.linspace(0, L, len(tops)), tops)
    top = top + .16 * np.round(fbm(xs * 1.6 + seed, xs * 0, seed + 3, 2) * 2.4)

    def arch_(x, q):          # 구멍의 윗선
        d = np.abs(x - q[0])
        return np.where(d < q[1], q[3] + np.sqrt(np.clip((2 * q[1]) ** 2 - (d + q[1]) ** 2, 0, None)), -99)
    for s in (-1, 1):
        lo_, hi_ = np.full(len(xs), low), top.copy()
        parts = [(lo_, hi_)]
        for q in holes:          # 구멍마다 아래와 위로 나눈다
            inside = np.abs(xs - q[0]) <= q[1] + 1e-6
            up = arch_(xs, q)
            seg_ = np.flatnonzero(inside)
            parts.append((np.where(inside, np.minimum(up, top), np.nan), np.where(inside, top, np.nan)))
            parts[0] = (parts[0][0], np.where(inside, np.minimum(q[2], top), parts[0][1]))
        for lo2, hi2 in parts:
            ok = ~np.isnan(lo2)
            i = np.flatnonzero(ok)
            rows = np.linspace(0, 1, FINE[1])
            y = lo2[i][:, None] + (np.maximum(hi2[i], lo2[i]) - lo2[i])[:, None] * rows
            base = a + way * xs[i][:, None] + side * s * thick / 2
            n = .03 * fbm(xs[i][:, None] * 1.6 + 9 * s, y * 1.6, 17 + seed, 3)
            P = np.stack([base[:, None, 0] + side[0] * s * n, y, base[:, None, 1] + side[1] * s * n], -1)
            v, t, u, nn, sh = cloth(P, 1, np.clip(.45 + .55 * (y + .1) / 1.1, .45, 1))
            o = np.array([side[0] * s, 0, side[1] * s])
            nn = np.where((nn @ o)[:, None] < 0, -nn, nn)
            t = H.fix(v, t, nn)
            jump = xs[i][t // FINE[1]]          # 한 칸에 높이가 갑자기 바뀌는 데는 잇지 않는다
            hh = hi2[i][t // FINE[1]]
            t = t[(np.ptp(jump, axis=1) < max(.5, FINE[0] * 1.3)) & (np.ptp(hh, axis=1) < 1.2)]
            put(piece, "wall", (v, t, np.stack(np.broadcast_arrays(xs[i][:, None] / 2.3, -y / 2.3), -1).reshape(-1, 2), nn, sh), tone=.9)
    S_ = Side(a, b, side)
    for q in holes:
        lancet(piece, S_, q[0], q[1], q[2], q[3], g, thick)
        put(piece, "rock", turn(block((q[1] * 2 + .5, .2, thick + .3), int(g.integers(999)), sub=3), np.arctan2(-way[1], way[0]), S_.at(q[0], q[2] - .06)), tone=.8)
    for x in np.arange(.2, L, .42):
        y = np.interp(x, xs, top)
        for k in (-1, 1):
            p = a + way * x + side * k * thick * .25
            put(piece, "rock", turn(block((g.uniform(.4, .6), .26, thick * .6), int(g.integers(9999)), sub=2), np.arctan2(-way[1], way[0]) + g.normal(0, .1), (p[0], y + .04, p[1])), tone=g.uniform(.5, 1))
    yaw = np.arctan2(-way[1], way[0])
    edges = [0] + [v for q in sorted(holes) for v in (q[0] - q[1], q[0] + q[1])] + [L]
    for i in range(0, len(edges), 2):
        x0, x1 = edges[i], edges[i + 1]
        h = np.interp((x0 + x1) / 2, xs, top)
        p = a + way * (x0 + x1) / 2
        solid(piece, (p[0], (h + low) / 2, p[1]), (x1 - x0, h - low, thick), yaw)
    for q in holes:
        if q[2] > .3:
            p = a + way * q[0]
            solid(piece, (p[0], (q[2] + low) / 2, p[1]), (2 * q[1], q[2] - low, thick), yaw)


def pillar(piece, x, z, high, g, r=.42):
    y = -.3
    put(piece, "rock", turn(block((r * 2.9, .4, r * 2.9), int(g.integers(999)), sub=3), 0, (x, .05, z)), tone=.8)
    while y < high:
        h = g.uniform(.42, .6)
        a = np.linspace(0, TAU, 13)
        P = np.stack(np.broadcast_arrays(x + np.cos(a)[:, None] * r, np.array([y, y + .03, y + h - .03, y + h])[None], z + np.sin(a)[:, None] * r), -1)
        P[:, [0, 3], 0] = x + (P[:, [0, 3], 0] - x) * .94; P[:, [0, 3], 2] = z + (P[:, [0, 3], 2] - z) * .94
        skin(piece, "menhir", P, 1.4, out=np.stack([np.cos(a), a * 0, np.sin(a)], -1)[:, None], tone=g.uniform(.75, 1))
        y += h
    put(piece, "menhir", turn(block((r * 2.1, .22, r * 2.1), int(g.integers(999)), sub=2), g.uniform(0, 3), (x, high + .02, z)), tone=.8)
    solid(piece, (x, high / 2, z), (r * 1.8, high + .4, r * 1.8))


def nave():
    """지붕이 사라진 회당. x를 따라 24m, 제단은 +x 끝, 문은 -x 끝"""
    g = np.random.default_rng(111)
    X, Z, T = 12.0, 5.2, .85
    windows_ = lambda L, skip=(): [(q, .72, 1.9, 4.3) for i, q in enumerate(np.arange(2.6, L - 1.5, 3.8)) if i not in skip]
    pierced("nave", (-X, Z), (X, Z), [7.4, 7.6, 7.2, 5.6, 4.4, 6.6, 7.6], T, windows_(24, (3,)), 1)
    pierced("nave", (X, -Z), (-X, -Z), [7.5, 6.9, 3.2, 1.2, 1.0, 2.2, 5.6, 7.3], T, windows_(24, (2, 3, 4)), 2)
    pierced("nave", (-X, -Z), (-X, Z), [7.2, 9.4, 11.6, 9.8, 7.4], T, [(Z, 1.15, -.6, 2.5), (2.0, .5, 2.2, 4.0), (2 * Z - 2.0, .5, 2.2, 4.0)], 3)
    # 제단 쪽은 여덟모의 절반으로 둥글다
    c = [np.array([X + 4.6 * np.sin(q), -Z * .92 * np.cos(q)]) for q in np.linspace(0, np.pi, 6)]
    for i in range(5):
        L = np.linalg.norm(c[i + 1] - c[i])
        pierced("nave", c[i], c[i + 1], [[7.4, 7.8], [7.8, 8.2], [8.2, 7.6], [7.4, 5.0], [4.2, 6.6]][i], T, [(L / 2, .55, 1.8, 4.8)], 10 + i)
    for i, x in enumerate(np.arange(-X + 2.6 + 1.9, X, 3.8)):
        for z in (-2.7, 2.7):
            pillar("nave", x, z, [4.6, 3.0, 1.1, 4.8, 2.2, 4.4][(i * 2 + int(z > 0)) % 6], g)
    for i in range(70):                                # 풀 사이에 남은 바닥돌
        p = (g.uniform(-X + .8, X + 2.5), g.uniform(-Z + .8, Z - .8))
        put("nave", "slab", turn(block((g.uniform(.8, 1.2), .12, g.uniform(.7, 1.0)), 400 + i, sub=2), g.choice([0, np.pi / 2]) + g.normal(0, .05), (p[0], .01 + g.uniform(-.03, .02), p[1])), tone=g.uniform(.6, 1))
    put("nave", "menhir", turn(block((1.0, 1.0, 2.3), 5, sub=4), 0, (X + 1.2, .45, 0)), tone=.9)
    put("nave", "menhir", turn(block((1.3, .2, 2.7), 6, sub=4), .02, (X + 1.2, 1.04, 0)), tone=1)
    solid("nave", (X + 1.2, .5, 0), (1.3, 1.3, 2.7))
    rubble("nave", 1.5, -Z - .4, 60, 2.6, .75, 21), rubble("nave", 5.4, -3.4, 40, 2.0, .6, 22), rubble("nave", 2.5, Z + 1.0, 26, 1.6, .55, 23), rubble("nave", -5, 1.2, 14, 1.4, .4, 24)
    for x in np.arange(-X + .7, X, 3.8):               # 바깥을 받치는 벽
        for s in (-1, 1):
            if s < 0 and -3 < x < 8:
                continue
            for k in range(11):
                d = 1.5 - .10 * k
                put("nave", "rock", turn(block((.85, .48, d), int(g.integers(9999)), sub=2), g.normal(0, .02), (x, -.2 + k * .46, s * (Z + T / 2 + d / 2 - .1))), tone=g.uniform(.55, 1))
            solid("nave", (x, 2, s * (Z + .9)), (.9, 5, 1.2))


def belfry():
    """네모난 종탑. 위쪽 모서리 하나가 무너졌다"""
    g = np.random.default_rng(112)
    R, T = 2.6, .8
    c = [(-R, R), (R, R), (R, -R), (-R, -R)]
    tops = [[14.6, 15.0, 14.2], [14.0, 12.4, 9.2], [8.4, 7.2, 9.6], [10.4, 13.2, 14.8]]
    for i in range(4):
        holes = [(R, .62, 10.0, 11.6)] if i in (0, 3) else []
        holes = holes + [(R, .28, 5.0, 6.2)]
        if i == 1:
            holes = [(R, .28, 5.0, 6.2), (R, .75, -.6, 1.9)][1:]
        pierced("belfry", c[i], c[(i + 1) % 4], tops[i], T, holes, 30 + i)
    for i, (x, z) in enumerate(c):
        h = [14.4, 14.6, 8.4, 10.2][i]
        y = -.3
        while y < h:
            k = g.uniform(.36, .5)
            put("belfry", "rock", turn(block((g.uniform(.95, 1.2), k * 1.04, g.uniform(.95, 1.2)), int(g.integers(9999)), sub=2), g.normal(0, .02), (x * 1.03, y + k / 2, z * 1.03)), tone=g.uniform(.6, 1))
            y += k
    rubble("belfry", 3.6, -3.6, 60, 2.4, .8, 33)
    for y in (4.2, 9.2):
        for z in (-1.2, .2, 1.6):
            put("belfry", "char", beam((-R, y, z), (R * (.2 if z < 0 else .9), y - (.0 if z > 0 else .3), z), .24, .26, int(z * 9)), tone=.6)


def cloister():
    """안뜰을 두른 낮은 회랑의 한쪽. 기둥이 줄지어 섰다"""
    g = np.random.default_rng(113)
    W.wall("cloister", (-7, 0), (7, 0), [.75, .8, .7, .78], .55, seed=4)
    for i, x in enumerate(np.arange(-6.6, 7, 1.65)):
        h = [2.5, 2.5, 2.4, 1.1, .4, 1.8, 2.5, 2.5, 2.4][i % 9]
        for z in (-.13, .13):
            a = np.linspace(0, TAU, 9)
            P = np.stack(np.broadcast_arrays(x + np.cos(a)[:, None] * .10, np.linspace(.75, .75 + h, 4)[None], z + np.sin(a)[:, None] * .10), -1)
            skin("cloister", "menhir", P, 1.2, out=np.stack([np.cos(a), a * 0, np.sin(a)], -1)[:, None], tone=.95)
        if h > 2.3:
            put("cloister", "menhir", turn(block((.42, .24, .60), int(g.integers(999)), sub=2), 0, (x, .75 + h, 0)), tone=.9)
        nxt = [2.5, 2.5, 2.4, 1.1, .4, 1.8, 2.5, 2.5, 2.4][(i + 1) % 9]
        if h > 2.3 and nxt > 2.3 and i < 8:
            for q in np.linspace(.15, np.pi - .15, 8):
                put("cloister", "rock", turn(block((.30, .30, .46), int(g.integers(999)), sub=2), 0, (x + .825 + np.cos(q) * .80, .85 + h + np.sin(q) * .80, 0)), tone=g.uniform(.6, 1))
            put("cloister", "wall", beam((x, h + 1.98, 0), (x + 1.65, h + 1.98, 0), .44, .55, 3, wear=0, size=2.3), tone=.85)


def round_(piece, x, z, R, high, g, seed, crown=True, surface="wall"):
    """둥근 탑과 성가퀴"""
    n = 48
    a = np.linspace(0, TAU, n + 1)
    y = np.linspace(-2.5, high, 30)
    rr = R + .28 * np.clip(1 - (y + .5) / 1.6, 0, 1) + (.30 * smooth(high - 1.6, high - 1.0, y) if crown else 0)
    P = np.stack([x + np.cos(a)[:, None] * rr, np.broadcast_to(y, (n + 1, 30)), z + np.sin(a)[:, None] * rr], -1)
    skin(piece, surface, P, 1, out=np.stack([np.cos(a), a * 0, np.sin(a)], -1)[:, None], ao=np.broadcast_to(np.clip(.5 + .5 * y / 1.4, .5, 1) * np.where((y > high - 2.2) & (y < high - 1.4), .7, 1), P.shape[:2]), tone=.9, uv=np.stack(np.broadcast_arrays((a * R / 2.3)[:, None], -y[None] / 2.3), -1))
    f = np.linspace(0, 1, 4)[:, None]
    skin(piece, "slab", np.stack(np.broadcast_arrays(x + np.cos(a)[None] * f * (R + .3), high + 0 * a[None] * f, z + np.sin(a)[None] * f * (R + .3)), -1), 1.8, out=UP, tone=.7)
    if crown:
        m = round(TAU * R / 1.05)
        for i in range(m * 2):
            q = i / (m * 2) * TAU
            for k in range(4 if i % 2 else 2):
                put(piece, "rock", turn(block((TAU * (R + .1) / (m * 2) * 1.05, .36, .55), int(g.integers(9999)), sub=2), -q + np.pi / 2, (x + np.cos(q) * (R + .05), high + .16 + k * .34, z + np.sin(q) * (R + .05))), tone=g.uniform(.6, 1))
    solid(piece, (x, high / 2 - 1, z), (R * 1.75, high + 4, R * 1.75))
    solid(piece, (x, high / 2 - 1, z), (R * 1.75, high + 4, R * 1.75), np.pi / 4)


def gate():
    """아우렌펠트의 동쪽 끝. 길은 x를 따라 지나고 문은 닫혀 있다. 두 탑과 양옆으로 산까지 이어진 벽"""
    g = np.random.default_rng(114)
    for z in (-5.0, 5.0):
        round_("gate", 0, z, 2.7, 13.0, g, 1)
        for yy, q in ((4.5, np.pi), (8.6, np.pi), (4.5, 2.2), (8.6, 4.1)):
            c, s = np.cos(q), np.sin(q)
            t = Side((c * 2.66 - s * .4, z + s * 2.66 + c * .4), (c * 2.66 + s * .4, z + s * 2.66 - c * .4), (c, s))
            P = np.array([[t.at(.29, yy, .06), t.at(.29, yy + 1.5, .06)], [t.at(.51, yy, .06), t.at(.51, yy + 1.5, .06)]])
            skin("gate", "dark", P, out=t.o3, tone=.25)
            for e in (.22, .58):
                bar("gate", t, e, yy - .1, e, yy + 1.6, .14, .12, 3, .8, "rock", .05)
        # 붉고 푸른 긴 깃발
        u, w = np.meshgrid(np.linspace(0, 1, 26), np.linspace(-.65, .65, 9), indexing="ij")
        zc = z - np.sign(z) * 0
        P = np.stack([-3.02 - .12 * np.sin(u * 7 + w * 2) * u, 11.4 - u * 5.4 - .25 * np.abs(w) * 0, zc + w], -1)
        v, t_, uv, n, s = cloth(P, 1)
        put("gate", "flag", (v, t_, np.c_[(w.ravel() + .65) / 1.3, u.ravel()], np.where(n[:, :1] > 0, -n, n), s), tone=.95)
        put("gate", "timber", beam((-3.0, 11.5, z - .85), (-3.0, 11.5, z + .85), .09, .09, 3), tone=.6)
    # 문 위의 방
    top = 9.2
    for x, s in ((-1.7, -1), (1.7, 1)):
        xs = np.sort(np.concatenate([np.linspace(-3.3, 3.3, 51), [-1.901, -1.899, 1.899, 1.901]]))
        lo = np.where(np.abs(xs) < 1.9, 3.3 + np.sqrt(np.clip(3.8 ** 2 - (np.abs(xs) + 1.9) ** 2, 0, None)) * .62, -2.5)
        r = np.linspace(0, 1, 16)
        y = lo[:, None] + (top - lo)[:, None] * r
        P = np.stack(np.broadcast_arrays(x + s * .03 * fbm(xs[:, None] * 1.7, y * 1.7, 5, 3), y, xs[:, None]), -1)
        v, t_, u, n, sh = cloth(P, 1, np.clip(.6 + .5 * r + 0 * y, .5, 1))
        n = np.where(n[:, :1] * s < 0, -n, n)
        t_ = H.fix(v, t_, n)
        t_ = t_[np.ptp(lo[t_ // 16], axis=1) < 3]
        put("gate", "wall", (v, t_, np.stack(np.broadcast_arrays(xs[:, None] / 2.3, -y / 2.3), -1).reshape(-1, 2), n, sh), tone=.9)
        for e in (-1, 1):
            for k in range(8):
                put("gate", "rock", turn(block((.5, .44, .42), int(g.integers(9999)), sub=2), 0, (x + s * .05, .1 + k * .42, e * 2.05)), tone=g.uniform(.6, 1))
            for q in np.linspace(.08, 1, 8):
                a = q * np.arccos(.5)
                put("gate", "rock", turn(block((.5, .44, .42), int(g.integers(9999)), sub=2), 0, (x + s * .05, 3.4 + 3.8 * np.sin(a) * .64, e * (-1.9 + 3.8 * np.cos(a) + .1))), tone=g.uniform(.6, 1))
        for i, z in enumerate(np.arange(-2.4, 2.5, .53)):
            for k in range(3 if i % 2 else 2):
                put("gate", "rock", turn(block((.5, .36, .52), int(g.integers(9999)), sub=2), 0, (x, top + .16 + k * .34, z)), tone=g.uniform(.6, 1))
    skin("gate", "slab", np.array([[(-1.7, top, -3.3), (-1.7, top, 3.3)], [(1.7, top, -3.3), (1.7, top, 3.3)]], float), 1.8, out=UP, tone=.7)
    for e in (-1, 1):                                # 무지개 밑의 옆면
        skin("gate", "wall", np.stack(np.broadcast_arrays(np.linspace(-1.7, 1.7, 7)[:, None], np.linspace(-2, 3.6, 9)[None], e * 1.9), -1), 2.3, out=np.array([0, 0, -e]), ao=np.full((7, 9), .5), tone=.7)
    a = np.linspace(-1, 1, 21)
    P = np.stack(np.broadcast_arrays(np.linspace(-1.7, 1.7, 7)[None], (3.3 + np.sqrt(np.clip(3.8 ** 2 - (np.abs(a) * 1.9 + 1.9) ** 2, 0, None)) * .62)[:, None], (a * 1.9)[:, None]), -1)
    skin("gate", "wall", P, 2.3, out=-UP, ao=np.full((21, 7), .4), tone=.6)
    # 쇠살문과 두꺼운 문짝
    for z in np.arange(-1.75, 1.8, .35):
        h = 3.3 + np.sqrt(max(3.8 ** 2 - (abs(z) + 1.9) ** 2, 0)) * .62
        put("gate", "iron", beam((-.9, -.05, z), (-.9, h, z), .075, .075, 3, wear=0), tone=.9)
    for y in np.arange(.4, 4.6, .55):
        put("gate", "iron", beam((-.93, y, -1.9), (-.93, y, 1.9), .06, .075, 3, wear=0), tone=.8)
    for i in range(16):
        z = -1.9 + (i + .5) * 3.8 / 16
        h = 3.3 + np.sqrt(max(3.8 ** 2 - (abs(z) + 1.9) ** 2, 0)) * .62
        put("gate", "timber", beam((.35, -.05, z), (.35, h, z), .10, .225, i, up=(0, 0, 1.)), tone=g.uniform(.45, .75))
    for y in (.7, 2.0, 3.4):
        put("gate", "iron", beam((.27, y, -1.85), (.27, y, 1.85), .02, .14, 3, wear=0), tone=.8)
    put("gate", "timber", beam((.18, 1.35, -1.9), (.18, 1.35, 1.9), .16, .24, 9), tone=.6)
    solid("gate", (-.3, 3, 0), (1.6, 7, 4.2)), solid("gate", (0, 7.6, 0), (3.4, 3.4, 5.2))
    # 산까지 이어진 벽
    for s in (-1, 1):
        for i in range(3):
            z0, z1 = s * (7.2 + i * 6.0), s * (7.2 + (i + 1) * 6.0 + .3)
            up = i * 4.2
            h = 8.0 + up
            for x, e in ((-1.0, -1), (1.0, 1)):
                face("gate", "wall", (x, min(z0, z1)), (x, max(z0, z1)), -9 + up * .6, h, (e, 0), 2.3, .9, i + 5, rough=.05)
            skin("gate", "slab", np.array([[(-1, h, z0), (-1, h, z1)], [(1, h, z0), (1, h, z1)]], float), 1.8, out=UP, tone=.7)
            face("gate", "wall", (-1, z0), (1, z0), h - 5, h, (0, -s), 2.3, .9, 3, rough=.03)
            for k, z in enumerate(np.arange(min(z0, z1) + .3, max(z0, z1), .55)):
                for j in range(3 if k % 2 else 2):
                    put("gate", "rock", turn(block((.45, .36, .56), int(g.integers(9999)), sub=2), 0, (-.85, h + .16 + j * .34, z)), tone=g.uniform(.6, 1))
            solid("gate", (0, h / 2 - 1.5, (z0 + z1) / 2), (2, h + 5, 6.2))


def fold():
    """돌담을 둥글게 두른 양 우리. 어귀는 +z"""
    a = np.linspace(np.pi / 2 + .22, np.pi / 2 + TAU - .22, 15)
    p = np.stack([np.cos(a) * 6.2, np.sin(a) * 5.2], -1)
    for i in range(14):
        W.wall("fold", p[i], p[i + 1], [1.05, 1.15, 1.0], .5, seed=60 + i, low=-.6)
    for e in (0, -1):
        put("fold", "driftwood", log((p[e][0], -.4, p[e][1] + .3), (p[e][0], 1.5, p[e][1] + .3), .09, 3, sides=8)[0], tone=.8)
    for y in (.35, .7, 1.05):
        put("fold", "driftwood", beam((p[0][0] - .1, y, p[0][1] + .4), (p[0][0] - 2.3, y - .05, p[0][1] + 1.6), .04, .13, int(y * 9), up=UP), tone=.8)


def cabin():
    g = np.random.default_rng(115)
    X, Z, y0, y1 = 2.9, 2.2, .35, 2.45
    footing("cabin", X, Z, y0, g)
    F = Side((-X, Z), (X, Z), (0, 1))
    for s, holes in ((F, [(1.8, .5, -1, 2.2), (4.3, .4, 1.15, 1.95)]), (Side((X, -Z), (-X, -Z), (0, -1)), [(3, .4, 1.15, 1.95)]), (Side((X, Z), (X, -Z), (1, 0)), []), (Side((-X, -Z), (-X, Z), (-1, 0)), [])):
        planked("cabin", s, y0, y1, g, holes=holes, surface="driftwood")
        for x in (.09, s.L - .09):
            bar("cabin", s, x, y0 - .1, x, y1, .2, .13, 3, .5, off=.06)
        for q in holes:
            if q[2] > 0:
                window("cabin", s, q[0], .4, 1.15, 1.95, g)
    door("cabin", F, 1.8, .47, 2.2, g, lo=y0)
    ridge = y1 + Z * .85
    for e in (-1, 1):
        planked("cabin", Side((e * X, e * Z), (e * X, -e * Z), (e, 0)), y1 - .05, ridge, g, top=lambda t: y1 + (ridge - y1) * (1 - abs(2 * t - 1)), surface="driftwood")
    boards("cabin", X, Z, y1 + .03, ridge + .03, g, surface="shingle", row=.36, over=.55)
    chimney("cabin", X + .35, -.4, -.4, ridge + .7, g, .9, .9)
    for i in range(6):                                # 벽에 널어 둔 그물
        put("cabin", "sack", log((-X - .10, 2.1 - .06 * abs(i - 2.5), -1.5 + i * .55), (-X - .14, .9 + .2 * (i % 2), -1.4 + i * .5), .010, i, sides=4, ends=False)[0], tone=.7)
    solid("cabin", (0, 1.4, 0), (2 * X, 4, 2 * Z)), solid("cabin", (X + .35, 1.4, -.4), (.95, 4, .95))


def jetty():
    """z를 따라 물로 나간 나루. 12m"""
    g = np.random.default_rng(116)
    for i in range(46):
        put("jetty", "driftwood", beam((-1.0 + g.normal(0, .03), .55, i * .26), (1.0 + g.normal(0, .03), .55, i * .26), .235, .05, i), tone=g.uniform(.55, 1))
    for z in np.arange(.4, 12, 2.3):
        for x in (-.95, .95):
            put("jetty", "driftwood", log((x, -3, z), (x, .95 if z > 5 else .55, z), .11, int(z * 9 + x), sides=9)[0], tone=.6)
        put("jetty", "driftwood", beam((-1.1, .42, z), (1.1, .42, z), .14, .18, 3), tone=.6)
    solid("jetty", (0, .45, 5.8), (2.05, .26, 12))


def boat():
    """작은 거룻배. x를 따라 3.8m"""
    u = np.linspace(-1, 1, 25)
    q = np.linspace(-1, 1, 13)
    half = .66 * (1 - np.abs(u) ** 2.6) ** .7 + .03
    keel = -.10 + .34 * np.abs(u) ** 3
    rim = .42 + .16 * u ** 2
    y = keel[:, None] + (rim - keel)[:, None] * np.abs(q)[None] ** 1.8
    P = np.stack(np.broadcast_arrays(u[:, None] * 1.9, y, half[:, None] * np.sign(q)[None] * np.abs(q)[None] ** .55), -1)
    for off, o in ((0, -1), (.035, 1)):
        Q = P + np.array([0, off, 0])
        v, t, uv, n, s = cloth(Q, 1.2, np.clip(.5 + .5 * np.abs(q)[None], .5, 1).repeat(25, 0) if o > 0 else None)
        n = np.where((n[:, 1:2] * o) < 0, -n, n)
        put("boat", "driftwood", (v, H.fix(v, t, n), uv, n, s), tone=.75)
    for s in (-1, 1):
        for i in range(24):
            a, b = P[i, 0 if s < 0 else -1], P[i + 1, 0 if s < 0 else -1]
            put("boat", "timber", beam(a, b, .06, .06, 2, wear=0), tone=.7)
    for x in (-.9, .1, 1.0):
        w = np.interp(x / 1.9, u, half) * .95
        put("boat", "plank", beam((x, .34, -w), (x, .34, w), .24, .035, 3), tone=.7)
    put("boat", "driftwood", log((-1.2, .47, .3), (1.3, .50, -.2), .025, 4, sides=6)[0], tone=.8)
    solid("boat", (0, .2, 0), (3.4, .7, 1.2))


def crane():
    """돌을 들어 올리던 나무 기중기. 밧줄 끝에 돌이 매달려 있다"""
    for a in (0, 2.09, 4.19):
        put("crane", "timber", beam((np.cos(a) * 1.7, -.3, np.sin(a) * 1.7), (np.cos(a) * .12, 5.4, np.sin(a) * .12), .24, .24, int(a * 9)), tone=.6)
    put("crane", "timber", beam((-1.6, 4.1, 0), (3.6, 6.6, 0), .22, .26, 3), tone=.65)
    put("crane", "timber", beam((0, 5.4, 0), (0, 6.1, 0), .3, .3, 4), tone=.6)
    put("crane", "timber", log((-.9, 1.2, -.75), (-.9, 1.2, .75), .20, 5, sides=11)[0], tone=.7)
    for i in range(6):
        put("crane", "sack", log((-.9 + .215 * np.cos(i), 1.2 + .215 * np.sin(i), -.25 + i * .09), (-.9 + .215 * np.cos(i + 3), 1.2 + .215 * np.sin(i + 3), -.25 + i * .09), .022, i, sides=5)[0], tone=.6)
    put("crane", "sack", log((-.9, 1.4, 0), (-1.2, 4.3, 0), .02, 6, sides=5)[0], tone=.6)
    put("crane", "sack", log((3.5, 6.5, 0), (3.5, 1.9, 0), .02, 7, sides=5)[0], tone=.6)
    put("crane", "menhir", turn(block((1.0, .7, .8), 8, sub=3), .4, (3.5, 1.45, 0)), tone=1)
    solid("crane", (0, 1.6, 0), (1.9, 3.8, 1.9)), solid("crane", (3.5, 1.45, 0), (1, .8, .9))


def blocks():
    g = np.random.default_rng(117)
    for x, y, z, r in ((0, .38, 0, .1), (1.5, .38, .2, -.05), (.8, 1.12, .1, .2), (-1.6, .36, .7, .5), (.6, .36, 1.7, 1.2)):
        put("blocks", "menhir", turn(block((g.uniform(1.2, 1.5), .76, g.uniform(.8, 1.0)), int(g.integers(999)), sub=3), r, (x, y, z)), tone=g.uniform(.85, 1))
    solid("blocks", (.4, .6, .3), (3.4, 1.4, 1.6))


def scarecrow():
    put("scarecrow", "driftwood", log((0, -.4, 0), (.04, 1.9, 0), .04, 1, sides=7)[0], tone=.7)
    put("scarecrow", "driftwood", log((-.85, 1.42, .02), (.85, 1.50, .02), .03, 2, sides=7)[0], tone=.7)
    u, a = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, TAU, 17), indexing="ij")
    r = .17 + .10 * u + .02 * np.sin(a * 5 + u * 6)
    skin("scarecrow", "sack", np.stack([np.cos(a) * r, 1.52 - u * .85, np.sin(a) * r * .7], -1), .7, out=np.stack([np.cos(a), a * 0, np.sin(a)], -1), tone=.55)
    for s in (-1, 1):
        r = .075 + .02 * np.sin(a * 3)
        skin("scarecrow", "sack", np.stack([s * (.1 + u * .62), 1.45 + .03 * s * u - .05 * u ** 2 + np.cos(a) * r, .02 + np.sin(a) * r], -1), .7, out=np.stack([a * 0, np.cos(a), np.sin(a)], -1), tone=.6)
        for i in range(7):
            put("scarecrow", "straw", log((s * .70, 1.44, 0), (s * (.86 + .02 * i), 1.30 + .04 * i, .05 * (i - 3)), .012, i, sides=4)[0], tone=.9)
    put("scarecrow", "sack", (lambda v: (v[0] + [.02, 1.74, .0], *v[1:]))(stone((.27, .32, .27), 5, sub=3)), tone=.9)
    r, a = np.meshgrid(np.linspace(0, 1, 6), np.linspace(0, TAU, 19), indexing="ij")
    skin("scarecrow", "straw", np.stack([.02 + np.cos(a) * r * .36, 2.02 - .22 * r ** .7 + .02 * np.sin(a * 4) * r, np.sin(a) * r * .36], -1), .5, out=UP, tone=.7)
    solid("scarecrow", (0, 1, 0), (.4, 2, .4))


def wagon():
    """건초를 실은 네 바퀴 수레"""
    g = np.random.default_rng(118)
    for i in range(6):
        put("wagon", "plank", beam((-1.7, .88, -.62 + i * .25), (1.7, .88, -.62 + i * .25), .235, .05, i), tone=g.uniform(.6, 1))
    for s in (-1, 1):
        for y in (1.05, 1.35):
            put("wagon", "plank", beam((-1.75, y, s * (.74 + .1 * (y - 1))), (1.75, y, s * (.74 + .1 * (y - 1))), .04, .16, 9, up=UP), tone=.75)
        for x in (-1.6, 0, 1.6):
            put("wagon", "timber", beam((x, .8, s * .72), (x, 1.7, s * .86), .07, .07, 5), tone=.7)
        for x in (-1.1, 1.15):
            W.wheel("wagon", np.array([x, .52, s * .95]), .52, .02 * s, 0)
    for x in (-1.1, 1.15):
        put("wagon", "timber", log((x, .52, -.95), (x, .52, .95), .06, 3, sides=8)[0], tone=.6)
    put("wagon", "timber", beam((1.6, .6, 0), (4.0, .35, 0), .09, .09, 4), tone=.7)
    u, w = np.meshgrid(np.linspace(-1, 1, 24), np.linspace(-1, 1, 16), indexing="ij")
    h = np.clip((1 - np.abs(u) ** 4) * (1 - np.abs(w) ** 3), 0, 1) ** .5
    P = np.stack([u * 1.78 * (.92 + .08 * h), .92 + 1.15 * h + .09 * fbm(u * 3, w * 3, 5, 3), w * .86 * (.9 + .15 * h)], -1)
    skin("wagon", "straw", P, 1.0, out=UP, ao=.55 + .45 * h, tone=.85)
    solid("wagon", (0, .9, 0), (3.6, 2, 1.9))


def milestone():
    v, t, uv, n, s = stone((2, 2, 2), 9, sub=4)
    v = np.sign(v) * np.abs(v / np.abs(v).max(0)) ** .5
    p = np.stack([v[:, 0] * .21, (v[:, 1] + 1) * .55 - .25, v[:, 2] * .14], -1)
    put("milestone", "menhir", (p, H.fix(p, t, n), p[:, [0, 1]] / 1.4, n, np.clip(.5 + p[:, 1], .4, 1)), tone=.95)
    solid("milestone", (0, .4, 0), (.42, 1, .3))


def trough():
    for z in (-.32, .32):
        put("trough", "rock", turn(block((2.0, .62, .18), int(z * 9) + 5, sub=3), 0, (0, .30, z)), tone=.85)
    for x in (-.95, .95):
        put("trough", "rock", turn(block((.18, .62, .66), int(x * 9) + 25, sub=3), 0, (x, .30, 0)), tone=.8)
    skin("trough", "dark", np.array([[(-.9, .48, -.27), (-.9, .48, .27)], [(.9, .48, -.27), (.9, .48, .27)]], float), out=UP, tone=.6)
    solid("trough", (0, .3, 0), (2.0, .7, .8))


def shrine():
    """길가의 작은 사당: 돌기둥 위의 지붕 달린 감실"""
    put("shrine", "rock", turn(block((1.1, .3, 1.1), 1, sub=3), .1, (0, .05, 0)), tone=.8)
    put("shrine", "menhir", turn(block((.42, 1.2, .42), 2, sub=3), 0, (0, .75, 0)), tone=.95)
    put("shrine", "menhir", turn(block((.72, .14, .62), 3, sub=3), 0, (0, 1.40, 0)), tone=.95)
    for x in (-.26, .26):
        put("shrine", "timber", beam((x, 1.45, 0), (x, 2.02, 0), .07, .44, 4, up=(0, 0, 1.)), tone=.7)
    put("shrine", "timber", beam((0, 1.45, -.20), (0, 2.1, -.20), .5, .05, 5, up=(0, 0, 1.)), tone=.6)
    for s in (-1, 1):
        for j in range(4):
            put("shrine", "shingle", beam((s * .10 * j, 2.34 - .1 * j, 0), (s * (.10 * j + .16), 2.22 - .11 * j, 0), .72, .03, j, up=UP), tone=.7)
    put("shrine", "menhir", turn(stone((.16, .34, .12), 6, sub=3), 0, (0, 1.64, .02)), tone=1)
    solid("shrine", (0, 1, 0), (.9, 2.4, .8))


ALL = [cottage, farmhouse, longhouse, barn, store, inn, stable, mill, sails, span, nave, belfry, cloister, gate, fold, cabin, jetty, boat, crane, blocks, scarecrow, wagon, milestone, trough, shrine]
if __name__ == "__main__":
    H.S.clear()
    want = sys.argv[1:]
    for make in ALL:
        if not want or make.__name__ in want:
            make()
    M.save(os.path.join(HERE, "../../game/wilds/models/places.glb") if not want else "/tmp/places_some.glb")
