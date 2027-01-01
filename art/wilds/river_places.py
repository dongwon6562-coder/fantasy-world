"""큰 강과 다리 도시(river.py)의 장소(0.1.69). 짓는 법은 places.py와 같다. 앞은 +z. 자리는 river_town.py.

/root/bv/bin/python art/wilds/river_places.py [조각 ...]   -> game/wilds/models/river.glb (조각을 적으면 /tmp/river_some.glb)
"""
import os, sys
import numpy as np
from wind_places import *            # noqa: F403
from wind_places import V, H, M, UP, TAU, put, solid, skin, beam, log, block, stone, turn, ring, rod, fbm, both, merge, lantern, rng, afar, lighter, slices
HERE = os.path.dirname(os.path.abspath(__file__))


def skiff():
    """플레이어가 젓는 배(game/wilds/rowboat.gd). 앞은 -z, 원점은 물낯의 가운데. 바닥널이 물보다 조금 높아 안으로 물이 비치지 않는다"""
    n = "skiff"; g = rng(2201); L = 2.55; u = np.linspace(-1, 1, 33); k = np.linspace(0, 1, 9)
    half = np.where(u > 0, .86 * (1 - np.clip(u, 0, 1) ** 3.2 * .36), .86 * (1 - np.abs(np.clip(u, -1, 0)) ** 2.3) ** .75 + .015); rim = .50 + .20 * np.clip(-u, 0, 1) ** 2.2 + .07 * np.clip(u, 0, 1) ** 2; keel = -.20 + .42 * np.clip(-u, 0, 1) ** 3.4 + .10 * np.clip(u, 0, 1) ** 2
    def side(e, o):          # 겹쳐 댄 널 네 줄
        rows = []
        for j in range(5):
            for lip in ((0, 1) if 0 < j < 4 else (0,)): t = j / 4; rows.append((t, .022 * (1 - lip) * (1 if o > 0 else .4) if j else 0))
        return np.stack([np.stack([e * (half * (.50 + .50 * t ** .62) + b * o), keel + (rim - keel) * t, u * L], -1) for t, b in rows], 1)
    for e in (-1, 1):
        for o in (1, -1):
            P = side(e, o); P[..., 0] -= e * (.035 if o < 0 else 0); uv = np.stack(np.broadcast_arrays(u[:, None] * L / 1.3, np.linspace(0, 1.5, P.shape[1])[None]), -1); skin(n, "plank", P, out=V(e * o, 0, 0), tone=.62 if o > 0 else .72, uv=uv, ao=np.clip(.55 + .5 * (P[..., 1] + .1), .35, 1))
        for i in range(32): a = V(e * (half[i] - .01), rim[i] + .012, u[i] * L); b = V(e * (half[i + 1] - .01), rim[i + 1] + .012, u[i + 1] * L); put(n, "timber", beam(a, b, .075, .05, i % 3, wear=0), tone=.55)
        for z in np.arange(-1.7, 2.3, .58):
            h, r, q = (np.interp(z / L, u, w) for w in (half, rim, keel)); put(n, "timber", beam((e * (h - .055), r - .02, z), (e * (h * .64), .05, z), .05, .045, int(z * 9) % 5), tone=.55)
        z = -.38; h = np.interp(z / L, u, half); put(n, "timber", beam((e * (h - .02), .56, z - .17), (e * (h - .02), .56, z + .17), .09, .05, 3), tone=.5); rod(n, "iron", (e * (h - .02), .56, z), (e * (h - .02), .68, z), .012, 6, .6)
        for q in (-.05, .05): rod(n, "iron", (e * (h - .02), .66, z), (e * (h - .02), .77, z + q), .010, 6, .6)
    P = np.stack([np.stack([np.linspace(-1, 1, 7) * .86 * .64 * f, np.full(7, y), np.full(7, L)], -1) for f, y in ((.8, -.10), (1.15, .12), (1.42, .34), (1.55, .565))]); P[..., 0] *= .99; both(n, "plank", P, 1.3, .6, .7); put(n, "timber", beam((-.56, .57, L), (.56, .57, L), .07, .06, 4), tone=.5)
    for i in range(7):          # 바닥널
        x = -.48 + i * .16; z0 = -1.75 + .35 * (abs(x) / .48) ** 2; put(n, "plank", beam((x, .035, z0), (x, .035, 2.42), .152, .03, i), tone=g.uniform(.60, .85))
    w = np.interp(np.linspace(-.94, .97, 20), u, half * .80); skin(n, "plank", np.stack([np.stack([w * f, np.full(20, .030), np.linspace(-.94, .97, 20) * L], -1) for f in (-1, 1)], 1), 1.3, out=UP, tone=.45)
    for z, y in ((.62, .40), (1.95, .42), (-1.35, .44)):
        h = np.interp(z / L, u, half) - .07; put(n, "plank", beam((-h, y, z), (h, y, z), .27, .04, int(z * 5)), tone=.85); put(n, "timber", beam((0, .04, z), (0, y, z), .07, .07, 3), tone=.55)
    put(n, "timber", log((0, -.10, -2.38), (0, .86, -2.66), .055, 4, sides=8)[0], tone=.5)          # 뱃머리
    for i in range(3): q = np.linspace(0, TAU, 15); r = .17 - .022 * i; c = [(np.cos(a) * r + .22, .075 + .032 * i, -1.62 + np.sin(a) * r) for a in q]; [rod(n, "rope", c[j], c[j + 1], .017, 5, .75) for j in range(14)]
    rod(n, "rope", (.12, .15, -1.75), (.0, .70, -2.55), .012, 5, .75)
    bucket = [(.11, 0), (.135, .24), (.12, .24), (.10, .03), (.0, .03)]; ring(n, "timber", (-.30, .05, 1.35), bucket, 14, .7)
    lantern(n, 0, .80, -2.50, 0) if False else None
    solid(n, (0, .0, 0), (1.2, .12, 4.6))


def oar():
    """노 하나. 원점은 놋좆에 걸리는 자리, 손잡이는 -x, 물갈퀴는 +x"""
    n = "oar"; put(n, "driftwood", log((-.52, 0, 0), (1.45, 0, 0), .026, 5, sides=9)[0], tone=.9); put(n, "driftwood", log((-.66, 0, 0), (-.50, 0, 0), .020, 6, sides=8)[0], tone=1.1); put(n, "leather", log((-.10, 0, 0), (.12, 0, 0), .034, 7, sides=9)[0], tone=.6)
    t = np.linspace(0, 1, 9); w = .075 * np.clip(np.sin(np.pi * np.clip(t * .62 + .14, 0, 1)), 0, 1) ** .6 * np.array([.35, .7, .95, 1, 1, 1, 1, .97, .8])
    for e in (-1, 1): q = np.linspace(-1, 1, 5); P = np.stack(np.broadcast_arrays(1.38 + .62 * t[:, None], w[:, None] * q[None] * 1.05, e * (.016 * (1 - .6 * t[:, None]) * (1 - .6 * q[None] ** 2))), -1); skin(n, "driftwood", P, .6, out=V(0, 0, e), tone=.9)


# ---- 다리 도시의 집 ----
import north_places as NP
from north_places import cut
from places import Side, face, framing, window, door, bar, boards, chimney, footing
from south_places import sides, snapshot, barrel


def front(n, make):
    """+x를 보고 지은 것을 +z로 돌린다"""
    was = snapshot(n); make()
    for k, parts in H.S.items():
        if k[0].split("@")[0] != n: continue
        for i in range(was.get(k, 0), len(parts)): p = list(parts[i]); v, m = np.array(p[0]), np.array(p[3]); p[0], p[3] = np.stack([-v[:, 2], v[:, 1], v[:, 0]], -1), np.stack([-m[:, 2], m[:, 1], m[:, 0]], -1); parts[i] = tuple(p)


def tallhouse(n, X, Z, seed, floor=.35, highs=(2.9, 2.5, 2.3), upper="white", step=True, timbered=True, shop=True, back=0., rise=1.12, entry=.9, low=-.8, stack=True, jut=.0):
    """좁고 높은 집. 박공이 거리(+z)를 본다. X 앞뒤 반, Z 옆 반. step이면 벽돌을 층층이 올린 계단 박공, 아니면 널을 댄 박공. back: 뒤쪽 위층이 이만큼 강 위로 나온다"""
    g = rng(seed)
    def make():
        y = floor + highs[0]; S_ = sides(X, Z)
        if low < 0: footing(n, X, Z, floor, g, low)
        for i, s in enumerate(S_):
            holes = {2: [(s.L * .30, .78, floor + .75, floor + 2.25)] if shop else [(s.L * .30, .5, floor + .9, floor + 2.1)], 3: [(s.L * .5, .42, floor + .9, floor + 1.9)], 0: [], 1: []}[i]; face(n, "wall", s.a, s.b, min(floor, low + .6), y, s.out, 2.3, .92, seed % 50 + i, rough=.05)
            for q in holes: window(n, s, *q, g, i != 2)
            bar(n, s, 0, y - .08, s.L, y - .08, .26, .2, i, .5)
            for q in (.1, s.L - .1):
                for k in range(int(highs[0] / .5)): put(n, "rock", turn(block((.62, .46, .3), int(g.integers(9999)), sub=1), np.arctan2(s.out[0], s.out[1]), s.at(q, floor + .25 + k * .5, .02)), tone=g.uniform(.65, 1))
        s = S_[2]; door(n, s, s.L * .5 + entry, .56, floor + 2.15, g, lo=floor, surface="painted" if seed % 2 else "plank"); put(n, "rock", turn(block((1.5, .24, .9), seed, sub=2), np.pi / 2, (X + .5, floor - .2, -(s.L * .5 + entry - Z))), tone=.8)
        if shop:          # 가게의 널 차양과 내놓은 물건 선반
            c = s.L * .30; q0, q1 = s.at(c - 1.0, floor + 2.55, .05), s.at(c + 1.0, floor + 2.55, .05); o = V(1, 0, 0)
            both(n, ("wool_red", "wool_blue", "wool_gold", "wool_green")[seed % 4], np.stack([np.stack([q0 * (1 - u) + q1 * u + o * (w * 1.15) - UP * (w * .55 + .05 * np.sin(u * 9) * w) for w in np.linspace(0, 1, 4)]) for u in np.linspace(0, 1, 9)]), .9, 1, .7)
            put(n, "plank", beam(s.at(c - .9, floor + .72, .32), s.at(c + .9, floor + .72, .32), .5, .05, 3), tone=.8)
            for k in range(5): put(n, ("clay", "cheese", "turnip", "sack", "gold_f")[(k + seed) % 5], turn(stone((.15, .13, .15), k, sub=2), k, s.at(c - .7 + k * .34, floor + .82, .34)), tone=.9)
        for k, h in enumerate(highs[1:]):          # 위층
            y0, y = y, y + h; x1 = X + jut * (k + 1); xb = X + back
            fs = (Side((-xb, Z), (x1, Z), (0, 1)), Side((x1, -Z), (-xb, -Z), (0, -1)), Side((x1, Z), (x1, -Z), (1, 0)), Side((-xb, -Z), (-xb, Z), (-1, 0)))
            for i, s in enumerate(fs):
                m = {0: 0, 1: 0, 2: 3 if Z > 3 else 2, 3: 2}[i]; holes = [((q + .5) / m * s.L, .40, y0 + .65, y0 + 1.75) for q in range(m)]; brick = step and i == 2
                face(n, "wall" if brick else upper, s.a, s.b, y0, y, s.out, 2.3 if brick else 1.8, .95, seed % 40 + 9 * k + i, rough=.03 if brick else .012)
                if timbered and not brick: framing(n, s, y0, y, g, holes, 1.3)
                for q in holes: window(n, s, *q, g, i == 2 or k == 0)
                if brick:
                    for q in holes: put(n, "rock", turn(block((1.1, .22, .22), int(q[0] * 9) + k, sub=2), np.pi / 2, s.at(q[0], q[3] + .12, .04)), tone=.95); put(n, "rock", turn(block((1.1, .12, .26), int(q[0] * 7) + k, sub=2), np.pi / 2, s.at(q[0], q[2] - .08, .06)), tone=.9)
                    bar(n, s, -.05, y0 + .02, s.L + .05, y0 + .02, .20, .16, 3, .9, "rock", .06)
            if jut and not k or back and not k: skin(n, "plank", np.array([[(-xb, y0 - .02, -Z), (-xb, y0 - .02, Z)], [(x1, y0 - .02, -Z), (x1, y0 - .02, Z)]]), 1.5, out=-UP, tone=.35); [put(n, "timber", beam((-xb, y0 - .10, q), (x1, y0 - .10, q), .16, .2, int(q * 9), size=.9), tone=.5) for q in np.linspace(-Z + .12, Z - .12, 6)]
        x1, xb = X + jut * (len(highs) - 1), X + back; ridge = y + Z * rise
        if step:          # 계단 박공: 지붕보다 조금 높은 앞벽
            m = 5; hh = (ridge + .55 - y) / m
            for k in range(m):
                w = Z * (1 - k / m) + .02; s = Side((x1, w), (x1, -w), (1, 0)); face(n, "wall", s.a, s.b, y + k * hh - .02, y + (k + 1) * hh, s.out, 2.3, .95, 30 + k, dark=False, rough=.03); b_ = Side((x1 - .34, -w), (x1 - .34, w), (-1, 0)); face(n, "wall", b_.a, b_.b, y + k * hh - .02, y + (k + 1) * hh, b_.out, 2.3, .7, 36 + k, dark=False)
                for e in (-1, 1): w2 = Z / m; put(n, "rock", turn(block((.56, .16, w2 + .22), k * 3 + e, sub=2), 0, (x1 - .17, y + (k + 1) * hh + .06, e * (w - w2 / 2 + .03))), tone=g.uniform(.8, 1)); skin(n, "wall", np.array([[(x1 - .34, y + k * hh, e * w), (x1 - .34, y + (k + 1) * hh, e * w)], [(x1, y + k * hh, e * w), (x1, y + (k + 1) * hh, e * w)]]), 2.3, out=V(0, 0, e), tone=.85)
            s = Side((x1, Z), (x1, -Z), (1, 0)); window(n, s, Z, .42, y + .5, y + 1.55, g, False); put(n, "rock", turn(block((1.2, .2, .22), 5, sub=2), np.pi / 2, s.at(Z, y + 1.68, .05)), tone=.95); ring(n, "iron", (x1 + .05, y + hh * 3.4, 0), [(.0, 0), (.26, 0), (.26, .05), (.0, .05)], 12, .6, 0) if seed % 3 == 0 else None
        for e, xx in ((1, x1), (-1, -xb)):
            if e > 0 and step: continue
            s = Side((xx, e * Z), (xx, -e * Z), (e, 0)); face(n, upper, s.a, s.b, y - .05, ridge, s.out, 1.8, .9, 44 + e, top=lambda t: y + (ridge - y) * (1 - abs(2 * t - 1)), dark=False); bar(n, s, 0, y, s.L, y, .22, .14, 5); bar(n, s, s.L / 2, y, s.L / 2, ridge - .1, .18, .1, 6)
            for k in (-1, 1): bar(n, s, s.L / 2 + k * s.L * .48, y + .03, s.L / 2, ridge - .05, .2, .12, 7 + k)
            window(n, s, s.L / 2, .34, y + .6, y + 1.5, g, False)
        c = (x1 - xb) / 2; was = {k: len(v) for k, v in H.S.items() if k[0] == n}; boards(n, (x1 + xb) / 2 - (.18 if step else 0), Z, y + .04, ridge + .04, g, over=.42, gable=.0 if step else .4, surface="tile"); off = V(c - (.18 if step else 0), 0, 0)
        for k, parts in H.S.items():
            if k[0] == n:
                for i in range(was.get(k, 0), len(parts)): q = list(parts[i]); q[0] = np.array(q[0]) + off; parts[i] = tuple(q)
        if stack: chimney(n, -X * .35, Z * .45, y, ridge + .7, g, .66, .66)
        if back:          # 강 위로 내민 몸을 받치는 버팀목
            for q in (-Z + .2, 0, Z - .2): put(n, "timber", beam((-xb + .2, floor + highs[0] - .15, q), (-X - .05, floor - 1.9, q), .22, .22, int(q * 5)), tone=.5); put(n, "timber", beam((-xb + .15, floor + highs[0] - .2, q), (-X, floor + highs[0] - .2, q), .2, .24, 4), tone=.5)
        solid(n, (0, (y + low) / 2, 0), (2 * X + .1, y - low, 2 * Z)); solid(n, (c, (floor + highs[0] + ridge) / 2, 0), (x1 + xb, ridge - floor - highs[0], 2 * Z * .9))
    front(n, make)


def lite(n, X, Z, seed, floor=.35, highs=(2.9, 2.5, 2.3), upper="white", step=True, back=0., rise=1.12, entry=.9, low=-.8, jut=.0, roof="tile", **_):
    """아주 멀리서 볼 집: 면 몇 장. 게임은 이것을 한꺼번에(MultiMesh) 그린다(river_land.gd)"""
    L = n + "~lite"
    def quad(surface, a, b, c, d, out, size, tone=.85, ao=1.): w, h = np.linalg.norm(V(*b) - V(*a)), np.linalg.norm(V(*d) - V(*a)); skin(L, surface, np.array([[a, d], [b, c]], float), size, out=V(*out), tone=tone, uv=np.array([[(0, h / size), (0, 0)], [(w / size, h / size), (w / size, 0)]]), ao=np.array([[ao, 1.], [ao, 1.]]))
    def wall(surface, s, y0, y1, size, tone=.85, ao=1., off=0.): quad(surface, s.at(0, y0, off), s.at(s.L, y0, off), s.at(s.L, y1, off), s.at(0, y1, off), s.o3, size, tone, ao)
    def strip(surface, s, x0, y0, x1, y1, w, tone=.5, off=.05): a, b = V(x0, y0), V(x1, y1); d = b - a; d /= np.linalg.norm(d); m = V(-d[1], d[0]) * w / 2; quad(surface, s.at(*(a - m), off), s.at(*(b - m), off), s.at(*(b + m), off), s.at(*(a + m), off), s.o3, 1., tone)
    def make():
        y = floor + highs[0]; S_ = sides(X, Z)
        for s in S_: wall("wall", s, low, y, 2.3, .85, .6); strip("timber", s, 0, y - .08, s.L, y - .08, .28)
        s = S_[2]; strip("dark", s, s.L * .5 + entry, floor, s.L * .5 + entry, floor + 2.1, 1.1); strip("pane", s, s.L * .3, floor + .75, s.L * .3, floor + 2.2, 1.4)
        for k, h in enumerate(highs[1:]):
            y0, y = y, y + h; x1, xb = X + jut * (k + 1), X + back
            for i, s in enumerate((Side((-xb, Z), (x1, Z), (0, 1)), Side((x1, -Z), (-xb, -Z), (0, -1)), Side((x1, Z), (x1, -Z), (1, 0)), Side((-xb, -Z), (-xb, Z), (-1, 0)))):
                brick = step and i == 2; wall("wall" if brick else upper, s, y0, y, 2.3 if brick else 1.8); m = (0, 0, 3 if Z > 3 else 2, 2)[i]
                for q in range(m): strip("pane", s, (q + .5) / m * s.L, y0 + .65, (q + .5) / m * s.L, y0 + 1.75, .8)
                if brick: strip("rock", s, 0, y0, s.L, y0, .2, .8); continue
                for a in (y0 + .1, y - .1): strip("timber", s, 0, a, s.L, a, .2)
                for a in np.linspace(.1, s.L - .1, max(3, round(s.L / 1.5) + 1)): strip("timber", s, a, y0, a, y, .17)
                strip("timber", s, .2, y0 + .2, 1.2, y - .2, .15); strip("timber", s, s.L - .2, y0 + .2, s.L - 1.2, y - .2, .15)
        ridge = y + Z * rise; x1, xb = X + jut * (len(highs) - 1), X + back
        for e, xx in ((1, x1), (-1, -xb)):
            s = Side((xx, e * Z), (xx, -e * Z), (e, 0))
            if e > 0 and step:
                hh = (ridge + .55 - y) / 5
                for k in range(5): w = Z * (1 - k / 5); a, b = s.L / 2 - w, s.L / 2 + w; quad("wall", s.at(a, y + k * hh, 0), s.at(b, y + k * hh, 0), s.at(b, y + (k + 1) * hh, 0), s.at(a, y + (k + 1) * hh, 0), s.o3, 2.3); [strip("rock", s, q, y + (k + 1) * hh, q + e2 * Z / 5, y + (k + 1) * hh, .18, .9) for q, e2 in ((a, 1), (b, -1))]
                b_ = Side((xx - .3, -Z), (xx - .3, Z), (-1, 0)); skin(L, "wall", np.array([[b_.at(0, y, 0), b_.at(s.L / 2, ridge + .5, 0)], [b_.at(s.L, y, 0), b_.at(s.L / 2, ridge + .5, 0)]]), 2.3, out=b_.o3, tone=.7)
            else: skin(L, upper, np.array([[s.at(0, y, 0), s.at(s.L / 2, ridge, 0)], [s.at(s.L, y, 0), s.at(s.L / 2, ridge, 0)]]), 1.8, out=s.o3, tone=.85); [strip("timber", s, s.L / 2 + k * s.L * .48, y, s.L / 2, ridge - .05, .2) for k in (-1, 1)]; strip("timber", s, s.L / 2, y, s.L / 2, ridge, .17)
            strip("pane", s, s.L / 2, y + .55, s.L / 2, y + 1.5, .75)
        for e in (-1, 1): o = .42; g1 = 0. if step else .4; quad(roof, (-xb - .4, y - o * rise, e * (Z + o)), (x1 + g1, y - o * rise, e * (Z + o)), (x1 + g1, ridge + .1, 0), (-xb - .4, ridge + .1, 0), (0, .7, e * .7), 1.5, .8)
        for s in sides(.33, .33): a, b = s.a + [-X * .35, Z * .45], s.b + [-X * .35, Z * .45]; t = Side(a, b, s.out); wall("rock", t, y, ridge + .7, 1.)
    front(L, make)


_tall = tallhouse
def tallhouse(n, *a, **k): _tall(n, *a, **k); lite(n, *a, **k); coarse(n, lambda m: _tall(m, *a, **k))


def coarse(n, make):
    """멀리서 볼 모형을 큰 벽면으로 다시 짓고, 깎인 모서리와 기왓골을 접는다"""
    m = n + "@c"; P1.FACE = 2.6; make(m); P1.FACE = .35; afar(m); lighter(m)
    for (p, s), parts in list(H.S.items()):
        if p == m + "~far": H.S[(n + "~far", s)] = parts
        if p == m or p.startswith((m + "@", m + "~")): del H.S[(p, s)]


def gabled_a(): tallhouse("gabled_a", 4.6, 3.3, 2301)
def gabled_b(): tallhouse("gabled_b", 4.4, 3.5, 2312, highs=(2.9, 2.6), shop=False, entry=-.7); pass
def gabled_c(): tallhouse("gabled_c", 4.6, 3.2, 2303, highs=(3.0, 2.5, 2.3), step=False, jut=.38)
def gabled_d(): tallhouse("gabled_d", 5.0, 3.9, 2305, highs=(3.1, 2.6, 2.4), step=False, jut=.28, entry=1.5, rise=1.25)
def spanhouse_a(): tallhouse("spanhouse_a", 2.4, 3.9, 2321, floor=.12, highs=(2.8, 2.4), step=True, back=1.2, low=-.1, entry=1.3, rise=.95)
def spanhouse_b(): tallhouse("spanhouse_b", 2.4, 3.9, 2322, floor=.12, highs=(2.8, 2.4, 2.2), step=False, back=1.2, jut=.22, low=-.1, entry=1.3, rise=.95)
def spanhouse_c(): tallhouse("spanhouse_c", 2.4, 3.9, 2323, floor=.12, highs=(2.8, 2.5), step=False, back=1.4, jut=.3, low=-.1, entry=-1.2, rise=1.1)


def spanarch(): spanarch_("spanarch"); coarse("spanarch", spanarch_)
def spanarch_(n):
    """거리 위를 가로지르는 집. 밑으로 사람과 수레가 지난다. 거리는 x 방향"""
    g = rng(2331); X, Z, y0 = 3.4, 7.9, 4.1; S_ = sides(X, Z)
    for e in (-1, 1):          # 양쪽의 받침 방
        for s in (Side((-X, e * 3.15), (X, e * 3.15), (0, -e)), Side((-X, e * 4.7), (X, e * 4.7), (0, e)), Side((X, e * 3.15), (X, e * 4.7), (1, 0)), Side((-X, e * 3.15), (-X, e * 4.7), (-1, 0))): face(n, "wall", s.a, s.b, -.2, y0, s.out, 2.3, .9, 3 + e, rough=.05)
        door(n, Side((-X, -3.15), (X, -3.15), (0, 1)) if e < 0 else Side((X, 3.15), (-X, 3.15), (0, -1)), X + .9, .55, 2.25, g, lo=.1); solid(n, (0, 1.9, e * 3.95), (2 * X, 4.4, 1.6))
        for q in (-X + .2, 0, X - .2): put(n, "timber", beam((q, y0 - .1, e * (Z - .2)), (q, -1.6, e * 4.65), .24, .24, int(q * 3)), tone=.5)
        for x in (-X, X):          # 아치의 돌
            for k in range(9): a = k / 8 * np.pi / 2; put(n, "rock", turn(block((.36, .5, .42), k, sub=1), 0, (x, 2.5 + 1.35 * np.sin(a), e * (1.75 + 1.4 * np.cos(a)))), tone=g.uniform(.75, 1))
    for x, o in ((-X, -1), (X, 1)):
        z_ = np.linspace(-3.15, 3.15, 25); lo = 2.5 + 1.25 * np.sqrt(np.clip(1 - (z_ / 3.15) ** 2, 0, 1)); skin(n, "wall", np.stack([np.stack([np.full(25, x), lo * (1 - f) + y0 * f, z_], -1) for f in (0, 1)], 1), 2.3, out=V(o, 0, 0), tone=.9)
    a = np.linspace(0, np.pi, 17); skin(n, "wall", np.stack([np.stack([np.full(17, x), 2.5 + 1.25 * np.sin(a), 3.15 * np.cos(a)], -1) for x in (-X, 0, X)], 0), 2.3, out=-UP, tone=.5)
    skin(n, "plank", np.array([[(-X, y0, -Z), (-X, y0, Z)], [(X, y0, -Z), (X, y0, Z)]], float), 1.5, out=-UP, tone=.35); y = y0
    for k, h in enumerate((2.5, 2.3)):
        y1, y = y, y + h
        for i, s in enumerate(S_): m = 2 if i < 2 else 5; holes = [((q + .5) / m * s.L, .42, y1 + .65, y1 + 1.75) for q in range(m)]; face(n, "white", s.a, s.b, y1, y, s.out, 1.8, .95, 60 + i + 4 * k); framing(n, s, y1, y, g, holes, 1.35); [window(n, s, *q, g, k == 0) for q in holes]
    ridge = y + 3.6
    def roof():
        for e in (-1, 1): s = Side((e * Z, e * X), (e * Z, -e * X), (e, 0)); face(n, "white", s.a, s.b, y - .05, ridge, s.out, 1.8, .9, 70 + e, top=lambda t: y + (ridge - y) * (1 - abs(2 * t - 1)), dark=False); [bar(n, s, X + k * X * .97, y, X, ridge - .05, .2, .12, 7 + k) for k in (-1, 1)]; window(n, s, X, .36, y + .6, y + 1.6, g, False)
        boards(n, Z, X, y + .04, ridge + .04, g, over=.45, surface="slate")
    front(n, roof); put(n, "wall", cut((1.6, 4.6, 1.6), 3), tone=.9) if False else None
    for s, o in ((-1, 3), (1, 5)): chimney(n, s * 1.2, o, ridge - 2.0, ridge + .9, g, .7, .7)
    solid(n, (0, (y0 + ridge) / 2 - .6, 0), (2 * X, ridge - y0 - 1.2, 2 * Z))
    both(n, "azure", np.stack([np.stack([X + .12 + .12 * np.sin(w * 7 + t * 4), 7.9 - 2.6 * t, w + .0 * t], -1) for w in np.linspace(-.6, .6, 4) for t in [np.linspace(0, 1, 7)]]), 1, 1, .8); rod(n, "timber", (X + .1, 7.95, -.75), (X + .1, 7.95, .75), .04, 6, .6)


def bigspan():
    """집이 늘어선 큰 다리의 몸: 여섯 무지개와 섬을 지나는 둑길. x를 따라 -76~76, 높이는 게임의 높이 그대로(마루 2.4, 물낯 -2.7)"""
    n = "bigspan"; g = rng(2341); L, W_, top, D, spring, R = 76., 4.6, 2.4, -10., -1.9, 7.35; mids = [e * q for e in (-1, 1) for q in (28.5, 47.5, 66.5)]; x = np.unique(np.concatenate([np.linspace(-L, L, 381)] + [[m - R, m + R, m - R + .01, m + R - .01] for m in mids])); under = np.full(x.shape, D)
    for m in mids: q = np.abs(x - m) < R; under = np.where(q, spring + 3.3 * np.sqrt(np.clip(1 - ((x - m) / R) ** 2, 0, 1)), under)
    f = np.linspace(0, 1, 14)
    for e in (-1, 1): y = under[:, None] * (1 - f) + (top - .02) * f; skin(n, "wall", np.stack([np.repeat(x[:, None], 14, 1), y, e * (W_ + .06 * fbm(x[:, None] * .6, y * .6, 7, 3))], -1), 2.3, out=V(0, 0, e), tone=.9, ao=np.clip(.45 + (y + 4) / 5, .35, 1), uv=np.stack(np.broadcast_arrays(x[:, None] / 2.3, -y / 2.3), -1))
    for m in mids:
        a = np.linspace(0, np.pi, 25); P = np.stack([np.stack([m + R * np.cos(a), spring + 3.3 * np.sin(a), np.full(25, z)], -1) for z in np.linspace(-W_, W_, 6)], 1); skin(n, "wall", P, 2.3, out=np.stack([-np.cos(a), -np.sin(a), 0 * a], -1)[:, None], tone=.5)
        for e in (-1, 1):
            for k in range(25): b = (k + .5) / 25 * np.pi; v = turn(block((.55, .92, .5), int(g.integers(9999)), sub=1), 0, (0, 0, 0)); c_, s_ = np.cos(b - np.pi / 2), np.sin(b - np.pi / 2); rot = lambda p: np.stack([p[:, 0] * c_ - p[:, 1] * s_, p[:, 0] * s_ + p[:, 1] * c_, p[:, 2]], -1); put(n, "rock", (rot(v[0]) + [m + (R + .38) * np.cos(b), spring + (3.3 + .38) * np.sin(b), e * (W_ + .02)], v[1], v[2], rot(v[3]), v[4]), tone=g.uniform(.7, 1))
        for k in (-1, 1): skin(n, "wall", np.array([[(m + k * R, D, -W_), (m + k * R, D, W_)], [(m + k * R, spring, -W_), (m + k * R, spring, W_)]], float), 2.3, out=V(-k, 0, 0), tone=.5)
    for m in [e * q for e in (-1, 1) for q in (19., 38, 57, 76)]:          # 물살을 가르는 뾰족한 다릿발
        for e in (-1, 1):
            if abs(m) in (19, 76) and False: continue
            a = V(m - 2.3, e * W_), V(m, e * (W_ + 3.1)), V(m + 2.3, e * W_)
            for p, q in zip(a, a[1:]):
                w = q - p; o = V(w[1], 0, -w[0]) * e * (1 if True else -1); o = o if o @ V((p + q)[0] / 2 - m, 0, (p + q)[1] / 2 - e * W_) > 0 else -o; t = np.linspace(0, 1, 7)[:, None]; yy = np.linspace(D, -.7, 16)[None]; P = np.stack(np.broadcast_arrays(p[0] + w[0] * t, yy, p[1] + w[1] * t), -1); skin(n, "wall", P, 2.3, out=o, tone=.85, ao=np.broadcast_to(np.clip(.4 + (yy + 4) / 4, .35, 1), P.shape[:2]))
                skin(n, "slate", np.stack([np.stack([V(p[0], -.7, p[1]) * (1 - u) + V(q[0], -.7, q[1]) * u for u in (0, .5, 1)]), np.stack([V(m + (p[0] + w[0] * u - m) * .25, 1.2, e * (W_ + .05)) for u in (0, .5, 1)])], 1), 1.4, out=UP, tone=.9)
            solid(n, (m, -5.3, e * (W_ + .9)), (3.4, 9.2, 2.2))
    z = np.linspace(-W_, W_, 15); xx = np.linspace(-L - 1.5, L + 1.5, 205); skin(n, "cobble", np.stack([np.repeat(xx[:, None], 15, 1), np.broadcast_to(top + .07 * (1 - (z / 3.2) ** 2) * (np.abs(z) < 3.2), (205, 15)) + .03 * fbm(xx[:, None] * .7, z[None] * .7, 5, 3), np.broadcast_to(z, (205, 15))], -1), 1.9, out=UP, tone=.85)
    for m in [-75.3] + [e * q for e in (-1, 1) for q in (19., 38, 57)] + [75.3]: solid(n, (m, -3.9, 0), (4.3 if abs(m) < 70 else 2.4, 12.4, 2 * W_))
    solid(n, (0, -3.9, 0), (36, 12.4, 2 * W_)); [solid(n, (e * 47.5, 1.9, 0), (57, .9, 2 * W_)) for e in (-1, 1)]
    for m in mids: [solid(n, (m + k * (R - .8), .2, 0), (1.9, 3.4, 2 * W_)) for k in (-1, 1)]
    for lo, hi, es in GAPS:          # 집이 없는 데의 난간
        for e in es:
            for i in range(int((hi - lo) / .95) + 1):
                q = lo + .45 + i * .95
                if q < hi: put(n, "rock", turn(block((.95, .98, .42), int(g.integers(9999)), sub=2), 0, (q, top + .47, e * (W_ - .22))), tone=g.uniform(.65, .95)); put(n, "slab", turn(block((.97, .16, .60), int(g.integers(9999)), sub=2), 0, (q, top + 1.02, e * (W_ - .22))), tone=g.uniform(.75, 1))
            solid(n, ((lo + hi) / 2, top + .5, e * (W_ - .2)), (hi - lo, 1.2, .5))
    for q in (-71, -20.5, 20.5, 71):
        for e in (-1, 1): put(n, "rock", turn(block((.7, 1.9, .7), int(q + e), sub=2), 0, (q, top + .9, e * (W_ - .3))), tone=.9); rod(n, "iron", (q, top + 1.8, e * (W_ - .3)), (q, top + 2.9, e * (W_ - .3)), .035, 6, .6); lantern(n, (q, top + 3.0, e * (W_ - .3)), .16)


from river_places_data import HOUSES_ON, GAPS          # noqa: E402


def islekeep(): islekeep_("islekeep"); coarse("islekeep", islekeep_)
def islekeep_(n):
    """강 속 바위섬의 성탑. 다리의 길(x 방향)이 밑을 지난다. 마루 2.4, 섬의 땅 1.2쯤"""
    g = rng(2351); X, Z, top = 6.4, 7.4, 27.; wing = 3.3
    for i, s in enumerate(sides(X, Z)):
        hole = [(s.L / 2 - wing, s.L / 2 + wing, -9, 7.2)] if i > 1 else []
        face(n, "wall", s.a, s.b, -1.5, top, s.out, 2.3, .95, 20 + i, rough=.07, cut=[(a, b, -1.5, d) for a, b, c, d in hole])
        for e in (0, 1):
            for k in range(57): put(n, "rock", turn(block((.95, .5, .9), int(g.integers(9999)), sub=1), g.normal(0, .02), s.at(e * s.L, -1.3 + k * .5, -.30)), tone=g.uniform(.6, 1))
        for y in (8.2, 15.0, 21.4): bar(n, s, -.15, y, s.L + .15, y, .26, .3, 3, .9, "rock", .08)
        for y, w in ((10., 1.5), (17, 1.7), (23, 1.2)):
            for q in ((-3, 0, 3) if i < 2 else (-3.8, 0, 3.8)): window(n, s, s.L / 2 + q, .48, y, y + w, g, False); [put(n, "rock", turn(block((.34, .4, .3), k, sub=1), np.arctan2(s.out[0], s.out[1]), s.at(s.L / 2 + q + np.cos(a) * .62, y + w + np.sin(a) * .42, .08)), tone=.95) for k, a in enumerate(np.linspace(0, np.pi, 6))]
        if i > 1:          # 문의 무지개
            for k in range(17): a = (k + .5) / 17 * np.pi; put(n, "rock", turn(block((.5, .62, .8), k, sub=2), np.arctan2(s.out[0], s.out[1]), s.at(s.L / 2 + np.cos(a) * 3.45, 5.0 + np.sin(a) * 2.3, .06)), tone=g.uniform(.75, 1))
            z_ = np.linspace(-wing, wing, 25); lo = 5.0 + 2.2 * np.sqrt(np.clip(1 - (z_ / wing) ** 2, 0, 1)); skin(n, "wall", np.stack([np.stack([np.full(25, s.out[0] * X), lo * (1 - f) + 7.25 * f, z_], -1) for f in (0, 1)], 1), 2.3, out=V(s.out[0], 0, 0), tone=.9)
        for k in range(int(s.L / 1.5) + 1): put(n, "rock", turn(block((.8, 1.1, .6), int(g.integers(9999)), sub=2), np.arctan2(s.out[0], s.out[1]), s.at(.2 + k * 1.5, top + .9, .22)), tone=g.uniform(.7, 1)); put(n, "rock", turn(block((.5, .8, .9), k, sub=1), np.arctan2(s.out[0], s.out[1]), s.at(.2 + k * 1.5, top - .75, .2)), tone=.8)
        bar(n, s, -.5, top - .1, s.L + .5, top - .1, .4, .8, 4, .9, "rock", .25)
    a = np.linspace(0, np.pi, 17); skin(n, "wall", np.stack([np.stack([np.full(17, x), 5. + 2.2 * np.sin(a), wing * np.cos(a)], -1) for x in np.linspace(-X, X, 7)], 0), 2.3, out=-UP, tone=.45)
    for e in (-1, 1): s = Side((-X, e * wing), (X, e * wing), (0, -e)); face(n, "wall", s.a, s.b, 2.2, 5.05, s.out, 2.3, .6, 9 + e, rough=.05); solid(n, (0, top / 2, e * (wing + Z) / 2), (2 * X, top + 4, Z - wing)); door(n, s, X, .62, 4.7, g, lo=2.4)
    solid(n, (0, 17.5, 0), (2 * X, 20.5, 2 * Z))
    for i in range(4):          # 파란 지붕
        c, s_ = np.cos(i * np.pi / 2), np.sin(i * np.pi / 2); A, B = ((X, Z) if i % 2 else (Z, X)); u, f = np.meshgrid(np.linspace(-1, 1, 15), np.linspace(0, 1, 18), indexing="ij"); k = (1 - f) ** 1.18 * .93 + .004; x_, z_, y = u * (X if i % 2 == 0 else Z) * k, (Z if i % 2 == 0 else X) * k, top + .3 + 17. * f; skin(n, "bluetile", np.stack([x_ * c + z_ * s_, y, -x_ * s_ + z_ * c], -1), 1.4, out=V(s_, .4, c), tone=.95)
        for q in (.0,): d = V(s_, 0, c); w = V(c, 0, -s_); b_ = d * (Z if i % 2 == 0 else X) * .74 + UP * (top + 2.4); put(n, "wall", tuple([(lambda v: v[0] + b_)(cut((1.9, 2.3, 1.9), i)), *cut((1.9, 2.3, 1.9), i)[1:]]), tone=.9); skin(n, "dark", np.array([[b_ + d * .97 - w * .4 - UP * .6, b_ + d * .97 - w * .4 + UP * .7], [b_ + d * .97 + w * .4 - UP * .6, b_ + d * .97 + w * .4 + UP * .7]]), out=d, tone=.2); cone(n, tuple(b_ + UP * 1.1), 1.45, 2.6, g, rows=6, surface="slate")
    rod(n, "gold", (0, top + 17, 0), (0, top + 20.2, 0), .07, 8, .9); both(n, "azure", np.stack([np.stack([.05 + u * 2.6 + 0 * w, top + 19.9 - .9 * w - .25 * u + .12 * np.sin(u * 6), .22 * np.sin(u * 5) + 0 * w], -1) for u in np.linspace(0, 1, 9) for w in [np.linspace(0, 1, 4)]]), 1, 1, .8)
    for e in (-1, 1):
        for q in (-1, 1): x, z = e * X, q * Z; P1.round_(n, x, z, 1.75, top + 2.6, g, int(40 + e + 2 * q)) if False else None; a = np.linspace(0, TAU, 21); yy = np.r_[top - 7, np.linspace(top - 5.4, top + 3.4, 12)]; rr = np.r_[.25, np.full(12, 1.7)]; skin(n, "wall", np.stack([x + np.cos(a)[:, None] * rr, np.broadcast_to(yy, (21, 13)), z + np.sin(a)[:, None] * rr], -1), 2.3, out=np.stack([np.cos(a), a * 0, np.sin(a)], -1)[:, None], tone=.95, uv=np.stack(np.broadcast_arrays(a[:, None] * 1.7 / 2.3, -yy / 2.3), -1)); cone(n, (x, top + 3.3, z), 2.15, 5.4, g, rows=10, surface="slate"); rod(n, "gold", (x, top + 8.6, z), (x, top + 9.6, z), .04, 6, .9)
    # 섬을 두른 성벽
    m = 76
    for i in range(m):
        t0, t1 = i / m * TAU, (i + 1) / m * TAU; p = lambda t, k=0.: V(np.cos(t) * (16.6 + k), 0, np.sin(t) * (42.5 + k)); a, b = p(t0), p(t1); c = (a + b) / 2
        if abs(c[2]) < 5.2 or c[2] > 41.6: continue          # 다리가 지나는 데와 남쪽 물가의 문
        w = b - a; ln = np.linalg.norm(w); w /= ln; o = V(w[2], 0, -w[0]); o = o if o @ c > 0 else -o; hi = 5.2
        for r, k, tone in ((o * .55, 1, .95), (-o * .55, -1, .75)): y = np.linspace(-3.4 if k > 0 else 0, hi, 12); t = np.linspace(0, 1, 5); P = np.stack([np.stack([a + w * ln * u + r + o * .06 * fbm(np.full(12, (a + w * ln * u) @ V(.6, 0, .6)), y * .6, 9, 2)[:, None] * k + UP * y[:, None] for u in t])])[0]; skin(n, "wall", P, 2.3, out=o * k, tone=tone, uv=np.stack(np.broadcast_arrays((i * 3.3 + t[:, None] * ln) / 2.3, -y / 2.3), -1), ao=np.broadcast_to(np.clip(.5 + (y + 2) / 4, .4, 1), (5, 12)))
        yaw = np.arctan2(-w[2], w[0]); put(n, "slab", turn(block((ln + .05, .22, 1.3), i, sub=2), yaw, tuple(c + UP * hi)), tone=.85); put(n, "rock", turn(block((ln * .5, .95, .5), i + 3, sub=2), yaw, tuple(c + o * .38 + UP * (hi + .55))), tone=g.uniform(.7, 1)); solid(n, tuple(c + UP * 1.4), (ln, 8.6, 1.2), yaw)
    for k in range(9): put(n, "slab", turn(block((2.6, .30, .42), k, sub=2), 0, (-10.3, 2.28 - k * .14, W4 + .25 + k * .40)), tone=.8)          # 다리에서 섬의 뜰로 내려가는 계단
    solid(n, (-10.3, 1.75, W4 + 1.9), (2.6, .5, 4.0))
    for k in range(12): put(n, "slab", turn(block((4.0, .32, .62), k + 20, sub=2), 0, (0, .95 - k * .30, 43.2 + k * .55)), tone=.75); solid(n, (0, .95 - k * .30 - .4, 43.2 + k * .55), (4.0, 1.1, .7))


W4 = 4.6


def canalspan():
    """운하에 걸친 작은 돌다리. x를 따라 건넌다. 원점은 거리의 바닥"""
    n = "canalspan"; g = rng(2361); L, W_ = 9.6, 1.9; x = np.linspace(-L, L, 49); deck = 1.5 * np.clip(1 - (x / L) ** 2, 0, 1) ** .9 + .03; un = np.where(np.abs(x) < 5.6, -2.3 + 3.2 * np.sqrt(np.clip(1 - (x / 5.6) ** 2, 0, 1)), -5.); f = np.linspace(0, 1, 7)
    for e in (-1, 1): y = np.minimum(un, deck - .1)[:, None] * (1 - f) + (deck[:, None] + .75) * f; skin(n, "wall", np.stack([np.repeat(x[:, None], 7, 1), y, np.full(y.shape, e * (W_ + .32))], -1), 2.3, out=V(0, 0, e), tone=.9); y = deck[:, None] + np.array([0., .75]); skin(n, "wall", np.stack([np.repeat(x[:, None], 2, 1), y, np.full(y.shape, e * W_)], -1), 2.3, out=V(0, 0, -e), tone=.8); [put(n, "slab", turn(block((.84, .15, .5), i, sub=2), 0, (x[i * 2] + .4, np.interp(x[i * 2] + .4, x, deck) + .8, e * (W_ + .16))), tone=g.uniform(.75, 1)) for i in range(24)]
    a = np.linspace(0, np.pi, 17); skin(n, "wall", np.stack([np.stack([5.6 * np.cos(a), -2.3 + 3.2 * np.sin(a), np.full(17, z)], -1) for z in (-2.2, 0, 2.2)], 1), 2.3, out=-UP, tone=.5); skin(n, "cobble", np.stack([np.stack([x, deck, np.full(49, z)], -1) for z in np.linspace(-W_, W_, 5)], 1), 1.9, out=UP, tone=.85)
    for i in range(16): u0, u1 = -L + i * 1.2, -L + (i + 1) * 1.2; a_, b_ = np.interp([u0, u1], x, deck); c = (u0 + u1) / 2; v = np.array([(u, y, z) for u, y in ((u0, a_ - .5), (u1, b_ - .5), (u1, b_), (u0, a_)) for z in (-W_, W_)], float); t = np.array([(0, 2, 1), (1, 2, 3), (4, 6, 5), (5, 6, 7), (6, 0, 7), (7, 0, 1), (2, 4, 3), (3, 4, 5), (0, 6, 2), (2, 6, 4), (1, 3, 7), (3, 5, 7)]); put(n, "solid", (v, t, v[:, :2], np.tile(UP, (8, 1)).astype(float), np.ones(8))); [solid(n, (c, (a_ + b_) / 2 + .3, e * (W_ + .16)), (1.2, 1.3, .32)) for e in (-1, 1)]


# ---- 땅을 따라가는 것: 거리에 깐 돌과 강가의 돌둑. 원점은 (-1600, 0, -220), 높이는 게임의 높이 ----
import river_town as RT
AT = V(-1600., 0, -220.)
GR, LAND = RT.ground()


def ribbon(n, l, half, seed, lift=.07, size=1.9, surface="cobble"):
    """거리에 깐 돌. 가장자리는 들쭉날쭉하게 흙에 묻힌다"""
    p, w = RT.along(l, 1.); q = np.linspace(-1, 1, 9); o = np.stack([-w[:, 1], w[:, 0]], -1); e = half + .5 + .35 * fbm(np.arange(len(p))[:, None] * .4, np.array([[0., 9.]]), seed, 3); off = np.where(q < 0, e[:, :1], e[:, 1:]) * q; x = p[:, :1] + o[:, :1] * off; z = p[:, 1:] + o[:, 1:] * off
    y = GR["H"](x, z) + lift + .05 * (1 - q ** 2) + .03 * fbm(x * .7, z * .7, seed + 1, 3) - .30 * np.clip((np.abs(q) - .80) / .2, 0, 1) ** 1.5; skin(n, surface, np.stack([x, y, z], -1) - AT, size, out=UP, tone=.85, uv=np.stack([x, z], -1) / size)


def townpave():
    n = "townpave"
    for k, (half, l, _) in enumerate(RT.STREETS.values()): ribbon(n, l, half + 1.2, 2400 + k * 3)
    cx, cz, hx, hz = RT.SQUARE; hx, hz = hx + 4.5, hz + 4.5; x, z = np.meshgrid(np.linspace(cx - hx, cx + hx, 35), np.linspace(cz - hz, cz + hz, 31), indexing="ij"); e = np.minimum(hx - np.abs(x - cx), hz - np.abs(z - cz)); skin(n, "cobble", np.stack([x, GR["H"](x, z) + .09 + .03 * fbm(x * .7, z * .7, 2431, 3) - .3 * np.clip(1 - e / 1.2, 0, 1) ** 1.5, z], -1) - AT, 1.9, out=UP, tone=.85, uv=np.stack([x, z], -1) / 1.9)


STEPS_AT = [(-1645, -176), (-1643, -112), (-1578, -221), (-1650, -300), (-1766, -222), (-1612, -228)]          # 물로 내려가는 계단


def quaywalls():
    """강가와 운하의 돌둑: 큰 돌을 쌓은 앞면, 널돌을 덮은 윗면, 배를 매는 말뚝, 물로 내려가는 계단"""
    n = "quaywalls"; g = rng(2441)
    for k in range(int(LAND["walls"])):
        l = LAND[f"wall_{k}"].astype(float); p, w = RT.along(l, 1.6); o = np.stack([-w[:, 1], w[:, 0]], -1); m = p[len(p) // 2]; o = o if GR["rd"](*(m + o[len(p) // 2] * 2)) < GR["rd"](*(m - o[len(p) // 2] * 2)) else -o
        from scipy import ndimage as nd
        o = nd.gaussian_filter1d(o, 1.2, axis=0, mode="nearest"); o /= np.hypot(*o.T)[:, None]; face_ = p + o * 3.3; top = nd.gaussian_filter1d(np.maximum(.9, GR["H"](*(p - o * 4.5).T) + .08), 2, mode="nearest"); lev = GR["level"](*face_.T)
        for i in range(len(p) - 1):
            a, b = face_[i], face_[i + 1]; d = b - a; L_ = np.hypot(*d); yaw = np.arctan2(-d[1], d[0]); c = (a + b) / 2; out = o[i]
            if L_ < .12: continue
            for r in range(int((top[i] - lev[i] + 1.3) / .72) + 1):
                y = top[i] - .50 - r * .72; u = .5 * (r % 2); q = a * (1 - u) + b * u + d * 0; put(n, "rock", turn(block((L_ * 1.01, .74, .7), int(g.integers(9999)), sub=1), yaw, (q[0] + d[0] / 2 - out[0] * .3 - AT[0], y, q[1] + d[1] / 2 - out[1] * .3 - AT[2])), tone=g.uniform(.45, .85) * (.72 if y < lev[i] + .5 else 1))
            put(n, "slab", turn(block((L_ * 1.01, .26, 1.0), int(g.integers(9999)), sub=2), yaw, (c[0] - out[0] * .42 - AT[0], top[i] - .05, c[1] - out[1] * .42 - AT[2])), tone=g.uniform(.7, 1))
            if i % 3 == 0: j = min(i + 3, len(p) - 1); e = face_[j] - a; c2 = (a + face_[j]) / 2 - out * 3.3; solid(n, (c2[0] - AT[0], (top[i] + top[j]) / 2 - 3.5, c2[1] - AT[2]), (np.hypot(*e) + .25, 7., 6.6), np.arctan2(-e[1], e[0]))
        q = np.linspace(.8, 7.5, 6); x = face_[:, :1] - o[:, :1] * q; z = face_[:, 1:] - o[:, 1:] * q; y = np.maximum(top[:, None] + .05, np.where(q > 5, GR["H"](x, z) + .08, -9)) + .03 * fbm(x * .7, z * .7, 2451, 3) - .35 * (q > 7); skin(n, "cobble", np.stack([x, y, z], -1) - AT, 1.9, out=UP, tone=.85, uv=np.stack([x, z], -1) / 1.9)
        for i in range(3, len(p) - 4, 6): x, z = face_[i] - o[i] * .8 - AT[[0, 2]]; ring(n, "rock", (x, top[i], z), [(.24, -.1), (.22, .5), (.30, .60), (.28, .78), (.12, .86), (0, .87)], 12, .8); solid(n, (x, top[i] + .4, z), (.5, 1, .5)); a = face_[i + 2] + o[i] * .12 - AT[[0, 2]]; put(n, "timber", log((a[0], lev[i] - 3, a[1]), (a[0], top[i] - .1, a[1]), .15, i, sides=8)[0], tone=.4)
        for at in STEPS_AT:
            i = int(np.hypot(*(face_ - at).T).argmin())
            if np.hypot(*(face_[i] - at)) > 9 or i + 14 >= len(p) or i < 3: continue
            s = 0.
            for r in range(int((top[i] - lev[i] - .25) / .24) + 1): j = i + s / 1.6; f = int(j); u = j - f; c = face_[f] * (1 - u) + face_[f + 1] * u + o[f] * .85; yaw = np.arctan2(-w[f][1], w[f][0]); y = top[i] - .18 - r * .24; put(n, "slab", turn(block((.56, .30, 1.7), r, sub=2), yaw, (c[0] - AT[0], y, c[1] - AT[2])), tone=g.uniform(.65, .9)); solid(n, (c[0] - AT[0], y - 1.3, c[1] - AT[2]), (.60, 2.9, 1.7), yaw); s += .44
            f = int(i + s / 1.6) + 1; c = face_[f] + o[f] * .95; put(n, "slab", turn(block((2.6, .34, 2.0), 7, sub=3), np.arctan2(-w[f][1], w[f][0]), (c[0] - AT[0], lev[i] + .16, c[1] - AT[2])), tone=.75); solid(n, (c[0] - AT[0], lev[i] - .9, c[1] - AT[2]), (2.6, 2.4, 2.0), np.arctan2(-w[f][1], w[f][0])); print("계단", at, "→", c.round(1))


# ---- 나머지 장소 ----
def hull(n, L, w, seed, rim=.55, surface="plank", tone=.65):
    """크고 작은 나무배의 몸. 앞은 -z, 원점은 물낯"""
    u = np.linspace(-1, 1, 25); half = w * (1 - np.abs(u) ** 2.6) ** .7 + .02; top = rim + .28 * np.abs(u) ** 2.4; keel = -.24 + .40 * np.abs(u) ** 3; t = np.array([0, .3, .6, .8, 1.])
    for e in (-1, 1):
        for o in (1, -1): P = np.stack([np.stack([e * (half * (.48 + .52 * k ** .6) - .035 * (o < 0)), keel + (top - keel) * k, u * L], -1) for k in t], 1); skin(n, surface, P, out=V(e * o, 0, 0), tone=tone if o > 0 else tone + .1, uv=np.stack(np.broadcast_arrays(u[:, None] * L / 1.3, t[None] * 1.5), -1))
        for i in range(0, 24, 2): put(n, "timber", beam((e * half[i], top[i], u[i] * L), (e * half[i + 2], top[i + 2], u[i + 2] * L), .08, .06, i % 3, wear=0), tone=.5)
        for z in np.arange(-L * .7, L * .8, .8): h, r = np.interp(z / L, u, half), np.interp(z / L, u, top); put(n, "timber", beam((e * (h - .05), r, z), (e * h * .6, .06, z), .06, .05, int(z * 9) % 5), tone=.5)
    h = np.interp(np.linspace(-.9, .9, 15), u, half * .8); skin(n, "plank", np.stack([np.stack([h * f, np.full(15, .05), np.linspace(-.9, .9, 15) * L], -1) for f in (-1, 0, 1)], 1), 1.2, out=UP, tone=.7)
    for e in (-1, 1): put(n, "timber", log((0, -.1, e * L * .97), (0, rim + .55, e * (L * 1.03)), .06, 4, sides=8)[0], tone=.5)
    solid(n, (0, .1, 0), (w * 1.7, .7, L * 1.75))


def awning(n, dye, w, z0, z1, high=2.1, other="wool_white"):
    """줄무늬 천을 씌운 배의 지붕"""
    for z in (z0, z1): [rod(n, "driftwood", (e * w, .4, z), (e * w * .96, high, z), .035, 7, .8) for e in (-1, 1)]; rod(n, "driftwood", (-w, high, z), (w, high, z), .03, 6, .8)
    k = 8; a = np.linspace(-1, 1, 9)
    for i in range(k): q = np.linspace(i / k, (i + 1) / k, 3); P = np.stack([np.stack([a * (w + .22), high + .42 * (1 - a ** 2) - .30 * np.clip(np.abs(a) - .86, 0, 1) / .14 - .05 * np.sin(f * np.pi), np.full(9, z0 - .25 + (z1 - z0 + .5) * f)], -1) for f in q]); both(n, dye if i % 2 else other, P, .9, 1., .65)


def heaps(n, goods, at, g, r=.11, m=14):
    """바구니에 수북이 담은 물건"""
    x, y, z = at; ring(n, "sack", (x, y, z), [(.0, .02), (.20, .02), (.27, .20), (.30, .22), (.27, .24), (.0, .17)], 12, .75)
    for i in range(m): a = i * 2.4; q = .20 * np.sqrt(i / m); put(n, goods, turn(stone((r, r * .9, r), i % 7, sub=2), i, (x + np.cos(a) * q, y + .26 + .10 * (1 - i / m), z + np.sin(a) * q)), tone=g.uniform(.7, 1.1))


def marketboat_a():
    """물 위의 시장의 배: 과일과 채소"""
    n = "marketboat_a"; g = rng(2501); hull(n, 3.1, .95, 1); awning(n, "wool_red", .80, -.7, 1.5)
    for i, (k, x, z) in enumerate((("cap", -.42, -1.6), ("turnip", .36, -1.5), ("gold_f", -.05, -2.1), ("cheese", -.45, .0), ("leafy", .42, .1), ("cap", .42, .8), ("turnip", -.42, .8))): heaps(n, k, (x, .08, z), g)
def marketboat_b():
    """천과 옷감"""
    n = "marketboat_b"; g = rng(2502); hull(n, 3.3, .95, 2); awning(n, "wool_blue", .80, -1.0, 1.4)
    for i in range(14): c = DYES[i % 6]; x, z = -.5 + .5 * (i % 3), -1.9 + .62 * (i // 3); put(n, c, log((x - .2, .20 + .2 * (i % 2), z), (x + .2, .20 + .2 * (i % 2), z), .11, i, sides=9)[0], tone=.9)
    for i in range(5): both(n, DYES[i], np.stack([np.stack([np.full(4, -.62 + .31 * i) + np.linspace(0, .24, 4), np.full(4, 2.02 - h), np.full(4, -1.02) + .05 * np.sin(h * 5 + i)], -1) for h in np.linspace(0, .85, 6)]), .7, 1, .8)
def marketboat_c():
    """물고기와 항아리. 지붕이 없고 등불을 달았다"""
    n = "marketboat_c"; g = rng(2503); hull(n, 2.9, .90, 3); rod(n, "driftwood", (0, .1, -1.0), (0, 2.5, -1.0), .04, 7); rod(n, "driftwood", (0, 2.4, -1.0), (0, 2.4, -.3), .025, 6); lantern(n, (0, 2.0, -.35), .13)
    for i in range(7): x, z = (-.38, .0, .38)[i % 3], -.4 + .55 * (i // 3); ring(n, "clay", (x, .06, z), [(.0, 0), (.13, 0), (.20, .20), (.17, .38), (.10, .44), (.13, .50), (.10, .50), (.07, .42)], 14, .7 + .1 * (i % 4))
    for i in range(16): x, z = -.4 + .16 * (i % 6), -1.75 + .22 * (i // 6); put(n, "slate", turn(stone((.07, .05, .26), i % 5, sub=2), .3 * (i % 3) - .3, (x, .16 + .03 * (i % 2), z)), tone=1.5); put(n, "plank", beam((-.55, .10, -1.55), (.55, .10, -1.55), .7, .05, 3), tone=.6) if i == 0 else None
    for i in range(3): heaps(n, "slate", (-.4 + .4 * i, .08, 1.5), g, .09)


DECKS = [(-1656, -113.4, -1671, -108, 1.3), (-1671, -108, -1690, -101, 1.3), (-1690, -101, -1706, -92, 1.2), (-1690, -101, -1700, -116, 1.2), (-1676, -106, -1682, -91, 1.1), (-1690, -101, -1690, -101, 3.6)]          # 물 위의 시장의 뗏목 길: 두 끝과 폭의 반
FLOAT = (-1690., -101.)


def marketfloat():
    """물 위의 시장의 바닥: 통나무와 통에 얹은 널 길. 원점은 FLOAT의 물낯"""
    n = "marketfloat"; g = rng(2511)
    for k, (x0, z0, x1, z1, w) in enumerate(DECKS):
        a, b = V(x0 - FLOAT[0], 0, z0 - FLOAT[1]), V(x1 - FLOAT[0], 0, z1 - FLOAT[1])
        if np.allclose(a, b): a, b = V(-w, 0, 0), V(w, 0, 0)
        d = b - a; L = np.linalg.norm(d); d /= L; o = V(-d[2], 0, d[0]); m = int(L / .30); y = .34 + .012 * k
        for i in range(m): c = a + d * (i + .5) * L / m; e = g.uniform(-.06, .06); put(n, "plank", beam(c - o * (w + e) + UP * y, c + o * (w - e) + UP * y, .28, .055, int(g.integers(99)), up=UP), tone=g.uniform(.5, .9))
        for e in (-.75, 0, .75): put(n, "driftwood", log(tuple(a + o * w * e + UP * .14 - d * .2), tuple(b + o * w * e + UP * .14 + d * .2), .17, k, sides=9)[0], tone=.6)
        for i in range(int(L / 3) + 1): [barrel(n, tuple(a + d * min(i * 3 + .5, L - .4) + o * e * (w - .1) + UP * .02), .30, .8, 0 if abs(d[0]) > .7 else 2, i) for e in (-1, 1)] if k < 5 else None
        solid(n, tuple((a + b) / 2 + UP * .12), (L + .4, .52, 2 * w), np.arctan2(-d[2], d[0]))
        for i in range(int(L / 5.) + 1):
            p = a + d * min(i * 5. + .6, L - .3) + o * (w + .1) * (1 if i % 2 else -1); put(n, "timber", log(tuple(p - UP * 4.5), tuple(p + UP * 2.6), .10, i, sides=8)[0], tone=.45); solid(n, tuple(p + UP), (.25, 3.2, .25))
            q = p - o * .55 * (1 if i % 2 else -1); rod(n, "driftwood", p + UP * 2.45, q + UP * 2.45, .03, 6, .7); lantern(n, tuple(q + UP * 2.02), .13)
    for i in range(5): x, z = 2.2 * np.cos(i * 1.26 + .4), 2.2 * np.sin(i * 1.26 + .4); heaps(n, ("cap", "cheese", "turnip", "leafy", "gold_f")[i], (x, .40, z), g)
    barrel(n, (0, .85, 0), seed=3); barrel(n, (.8, .85, .3), seed=4)


CIST = V(-1537., -1.6, -330.)


def cistern():
    """도시 밑의 물 저장고: 서쪽(-x)으로 난 굴과, 돌기둥 서른둘이 물에 잠긴 큰 방. 언덕은 땅이 쌓는다. 원점은 방의 가운데, 바닥의 높이"""
    n = "cistern"; g = rng(2601); X, Z = 25., 15.; cols = [(x, z) for x in np.arange(-21, 22, 6.) for z in (-9, -3, 3, 9)]
    def col(x, z): prof = [(.78, -.6), (.78, .5), (.66, .62), (.70, .78), (.50, .92), (.46, 2.2), (.44, 4.1), (.50, 4.25), (.47, 4.35), (.72, 4.85), (.80, 4.9), (.80, 5.15)]; ring(n, "travertine", (x, 0, z), prof, 14, g.uniform(.55, .9)); solid(n, (x, 2.4, z), (1.1, 6, 1.1))
    for x, z in cols: col(x, z)
    R = 2.6
    def arch(a, b):          # 기둥과 기둥 사이의 무지개
        a, b = V(a[0], 5.1, a[1]), V(b[0], 5.1, b[1]); d = b - a; L = np.linalg.norm(d); d /= L; o = V(-d[2], 0, d[0]); t = np.linspace(0, np.pi, 11); c = (a + b) / 2; r = L / 2 - .38; lo = np.stack([c + d * r * np.cos(k) + UP * 1.35 * np.sin(k) for k in t]); hi = np.stack([c + d * (L / 2) * np.cos(k) + UP * 1.75 for k in t])
        skin(n, "oldwall", np.stack([lo - o * .42, lo + o * .42], 1), 1.6, out=-UP, tone=.7)
        for e in (-1, 1): skin(n, "oldwall", np.stack([lo + o * .42 * e, hi + o * .42 * e], 1), 1.6, out=o * e, tone=.8)
    xs = [-X] + list(np.arange(-21, 22, 6.)) + [X]; zs = [-Z, -9, -3, 3, 9, Z]
    for z in zs[1:-1]: [arch((a, z), (b, z)) for a, b in zip(xs, xs[1:])]
    for x in xs[1:-1]: [arch((x, a), (x, b)) for a, b in zip(zs, zs[1:])]
    gx, gz = np.meshgrid(np.linspace(-X, X, 67), np.linspace(-Z, Z, 41), indexing="ij"); near = lambda v, k: np.abs(np.asarray(v)[..., None] - np.array(k)).min(-1); h = np.maximum(np.sqrt(np.clip(1 - (1 - np.minimum(near(gx, xs), 3) / 3) ** 2, 0, 1)), np.sqrt(np.clip(1 - (1 - np.minimum(near(gz, zs), 3) / 3) ** 2, 0, 1))) * 0 + np.minimum(near(gx, xs), 3) / 3 * np.minimum(near(gz, zs), 3) / 3; skin(n, "oldwall", np.stack([gx, 6.75 + 1.3 * h ** .6, gz], -1), 1.8, out=-UP, tone=.5)
    for s in (Side((-X, -Z), (X, -Z), (0, 1)), Side((X, Z), (-X, Z), (0, -1)), Side((X, -Z), (X, Z), (-1, 0))): face(n, "oldwall", s.a, s.b, -.6, 7.2, s.out, 2., .75, 7, rough=.10)
    for e in (-1, 1): face(n, "oldwall", (-X, e * 2.9), (-X, e * Z), -.6, 7.2, (1, 0), 2., .75, 8 + e, rough=.10)
    f = np.linspace(0, np.pi, 15); skin(n, "oldwall", np.array([[(-X, 3.2 + 1.5 * np.sin(k), 2.9 * np.cos(k)), (-X, 7.2, 2.9 * np.cos(k))] for k in f]), 2., out=V(1, 0, 0), tone=.7)
    skin(n, "dark", np.array([[(-X, -.52, -Z), (-X, -.52, Z)], [(X, -.52, -Z), (X, -.52, Z)]], float), 2, out=UP, tone=.25); skin(n, "stillwater", np.stack([gx[::3, ::2], 0 * gx[::3, ::2] + .12, gz[::3, ::2]], -1), 2, out=UP, tone=1)
    WALK = [(-X, 19, -1.5, 1.5), (-10.5, -7.5, -Z, Z), (7.5, 10.5, -Z, Z), (17.5, X, -5.5, 5.5)]          # 물 위로 난 돌길과 끝의 단
    for k, (x0, x1, z0, z1) in enumerate(WALK):
        y = .48 + (.35 if k == 3 else 0)
        for a in np.arange(x0, x1 - .1, 1.5):
            for b in np.arange(z0, z1 - .1, 1.5): put(n, "slab", turn(block((1.47, .34, 1.47), int(g.integers(9999)), sub=1), g.normal(0, .012), (a + .75, y - .17 + g.uniform(-.02, .02), b + .75)), tone=g.uniform(.5, .9))
        for a, b, o, L in (((x0, z0), (x1, z0), (0, -1), 0), ((x0, z1), (x1, z1), (0, 1), 0), ((x0, z0), (x0, z1), (-1, 0), 0), ((x1, z0), (x1, z1), (1, 0), 0)): face(n, "oldwall", a, b, -.55, y - .1, o, 1.6, .6, 3, rough=.05)
        solid(n, ((x0 + x1) / 2, y - .5, (z0 + z1) / 2), (x1 - x0, 1., z1 - z0))
    solid(n, (17.1, .3, 0), (.8, .7, 3.)); put(n, "slab", turn(block((.8, .3, 3.), 5, sub=2), 0, (17.1, .5, 0)), tone=.8)
    solid(n, (0, -.95, 0), (2 * X, .8, 2 * Z)); [solid(n, (0, 3.2, e * (Z + .5)), (2 * X + 2, 9, 1.)) for e in (-1, 1)]; solid(n, (X + .5, 3.2, 0), (1., 9, 2 * Z)); [solid(n, (-X - .4, 3.2, e * (Z + 2.9) / 2), (.9, 9, Z - 2.9)) for e in (-1, 1)]
    # 물을 토하는 큰 돌 얼굴
    put(n, "oldrock", turn(stone((4.6, 5.6, 2.6), 5, sub=4), np.pi / 2, (X - .2, 3.0, 0)), tone=.8)
    for e in (-1, 1): put(n, "dark", turn(stone((.62, .5, .5), 3, sub=3), 0, (X - 1.42, 3.9, e * .85)), tone=.1); put(n, "ember", turn(stone((.16, .16, .16), 3, sub=2), 0, (X - 1.66, 3.9, e * .85)), tone=1); put(n, "oldrock", turn(stone((.9, .5, 1.5), 7 + e, sub=3), .2 * e, (X - 1.45, 4.5, e * .9)), tone=.9); put(n, "oldrock", turn(stone((.8, 1.2, .8), 9 + e, sub=3), 0, (X - 1.4, 2.5, e * 1.5)), tone=.85)
    put(n, "oldrock", turn(stone((.9, 1.5, .8), 4, sub=3), 0, (X - 1.7, 3.3, 0)), tone=.9); put(n, "dark", turn(stone((.5, .8, 1.3), 2, sub=3), 0, (X - 1.42, 1.95, 0)), tone=.1); ring(n, "oldrock", (X - 2.6, .8, 0), [(0, .0), (1.5, .0), (1.7, .55), (1.45, .6), (1.3, .2), (0, .18)], 22, .8); solid(n, (X - 1.9, 1.2, 0), (3.2, 2, 3.2)); skin(n, "stillwater", np.stack([np.stack([X - 2.6 + np.cos(a) * r, 1.28 + 0 * a, np.sin(a) * r], -1) for a in [np.linspace(0, TAU, 19)] for r in (.01, 1.45)]), 2, out=UP)
    # 굴
    xs_ = np.linspace(-X - .1, -47.5, 24); fy = lambda x: np.interp(x, [-47.5, -45, -29, -25], [2.38, 2.30, .48, .48])
    for e in (-1, 1): P = np.stack([np.stack([np.full(8, x), np.linspace(fy(x) - .6, fy(x) + 2.75, 8), e * (2.9 + .06 * np.sin(np.arange(8) * 1.7 + x))], -1) for x in xs_]); skin(n, "oldwall", P, 2., out=V(0, 0, -e), tone=.75, uv=np.stack([P[..., 0], -P[..., 1]], -1) / 2.)
    skin(n, "oldwall", np.stack([np.stack([np.full(13, x), fy(x) + 2.7 + 1.6 * np.sin(k), 2.9 * np.cos(k)], -1) for x in xs_ for k in [np.linspace(0, np.pi, 13)]]), 2., out=-UP, tone=.6)
    for i, x in enumerate(np.arange(-47.2, -25, .62)): put(n, "slab", turn(block((.66, .34, 5.9), i, sub=2), 0, (x, fy(x) - .15, 0)), tone=g.uniform(.5, .85)); solid(n, (x, fy(x) - .5, 0), (.66, 1.04, 5.9))
    for e in (-1, 1): solid(n, (-36.2, 3.2, e * 3.4), (22.5, 8, 1.))
    y0 = fy(-47.5)          # 굴의 어귀: 큰 돌로 짠 문
    for e in (-1, 1):
        for k in range(8): put(n, "rock", turn(block((1.5, .78, 1.3 + .3 * (k % 2)), int(g.integers(9999)), sub=3), 0, (-47.6, y0 - .5 + k * .76, e * (3.6 + .1 * (k % 2)))), tone=g.uniform(.7, 1))
        for k in range(5): put(n, "rock", turn(block((1.4, 1.1 + .1 * k, 1.9), int(g.integers(9999)), sub=3), .1 * e, (-46.9 + .25 * k, y0 + .1 + 0 * k + (2.9 - k * .55) * .5, e * (5.1 + k * 1.5))), tone=.85); solid(n, (-46.6, y0 + .7, e * 7.4), (1.6, 3.4 - .2, 7.4))
        solid(n, (-47.6, y0 + 2.4, e * 3.7), (1.5, 6.5, 1.5))
    for k in range(13): a = (k + .5) / 13 * np.pi; put(n, "rock", turn(block((1.5, .85, .95), k, sub=3), 0, (-47.6, y0 + 2.75 + np.sin(a) * 2.0, np.cos(a) * 3.25)), tone=g.uniform(.75, 1))
    put(n, "rock", turn(block((1.6, .6, 8.6), 3, sub=3), 0, (-47.5, y0 + 5.6, 0)), tone=.95)
    a = np.linspace(0, np.pi, 17); arc = np.stack([np.full(17, -47.35), y0 + 2.7 + 1.7 * np.sin(a), np.cos(a) * 2.95], -1); hi = np.stack([np.full(17, -47.35), np.full(17, y0 + 5.5), np.cos(a) * 4.2], -1); skin(n, "oldwall", np.stack([arc * (1 - f) + hi * f for f in (0, .5, 1)], 1), 2., out=V(-1, 0, 0), tone=.8); put(n, "rock", turn(block((1.3, .9, 7.2), 5, sub=3), 0, (-47.3, y0 + 5.15, 0)), tone=.8); skin(n, "oldwall", np.stack([arc * (1 - f) + hi * f + V(.9, 0, 0) for f in (0, .5, 1)], 1), 2., out=V(1, 0, 0), tone=.5)
    for e in (-1, 1):          # 어귀로 드는 길의 옹벽
        for i in range(8):
            x = -48.9 - i * 1.75; top = 3.9 - .44 * i
            for r in range(int(top / .62) + 1): put(n, "rock", turn(block((1.77, .64, .8), int(g.integers(9999)), sub=2), 0, (x + .5 * (r % 2), y0 - .15 + r * .62, e * (4.55 + .05 * (r % 2)))), tone=g.uniform(.65, 1))
            put(n, "slab", turn(block((1.8, .2, 1.05), i, sub=2), 0, (x, y0 + .2 + int(top / .62) * .62, e * 4.55)), tone=.9); solid(n, (x, y0 + top / 2 - .3, e * 4.75), (1.8, top + .8, 1.1))
    # 언덕의 지붕
    H_, o_ = LAND["H"].astype(float), LAND["at"]; x, z = np.meshgrid(np.arange(-52, 36.1, 2.), np.arange(-26, 26.1, 2.), indexing="ij"); y = GR["H"](x + CIST[0], z + CIST[2]) - CIST[1]; slot = np.minimum(np.maximum(np.abs(x) - 31.5, np.abs(z) - 22), np.maximum(np.maximum(-49 - x, x + 22), np.abs(z) - 10)); mask = slot < 0; fill = np.where(mask, y[~mask].max() * .8, y); from scipy import ndimage as nd
    for _ in range(900): fill = np.where(mask, nd.convolve(fill, np.array([[0, .25, 0], [.25, 0, .25], [0, .25, 0]]), mode="nearest"), y)
    fill = np.where(mask, fill + 1.0 * np.clip(-slot / 8, 0, 1), fill); need = np.where((np.abs(x) < 27.5) & (np.abs(z) < 17.5), 8.7, np.where((x < -20) & (x > -47.9) & (np.abs(z) < 5), 2.38 * 0 + np.interp(x, [-47.5, -29], [7.6, 6.5]), -9)); fill = np.maximum(fill, need); fill = np.where(mask, nd.gaussian_filter(fill, .7), fill - .25 * (slot < 3)); from scipy.interpolate import RegularGridInterpolator
    P = np.stack([x, fill, z], -1); keep = slot < 2.1; idx = np.arange(x.size).reshape(x.shape); q = np.array([(idx[i, j], idx[i + 1, j], idx[i + 1, j + 1], idx[i, j + 1]) for i in range(x.shape[0] - 1) for j in range(x.shape[1] - 1) if keep[i:i + 2, j:j + 2].all() and not (x[i, j] < -47.5 and np.abs(z[i, j] + 1) < 5.5)]); v = P.reshape(-1, 3); gy, gz_ = np.gradient(fill, 2.); nn = np.stack([-gy, np.ones_like(gy), -gz_], -1); nn /= np.linalg.norm(nn, axis=-1)[..., None]; t = H.fix(v, np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]), nn.reshape(-1, 3)); put(n, "roofturf", (v, t, v[:, [0, 2]] / 1.6, nn.reshape(-1, 3), np.ones(len(v))), tone=.42); put(n, "solid", (v, t, v[:, [0, 2]], nn.reshape(-1, 3), np.ones(len(v)))); put(n, "dark", (v - UP * .25, t[:, ::-1], v[:, [0, 2]], -nn.reshape(-1, 3), np.ones(len(v))), tone=.05)
    lid = RegularGridInterpolator((x[:, 0], z[0]), fill, bounds_error=False, fill_value=None)
    for e in (-1, 1):          # 어귀의 벽과 언덕의 지붕 사이를 막는 돌벽
        for x_, in_ in ((-46.3, 4.2), (-45.7, 4.2)):
            w, h = np.meshgrid(np.linspace(in_, 11.6, 9), np.linspace(0, 1, 5), indexing="ij"); top = lid(np.stack([np.full_like(w, -45.95), e * w], -1)) + .18
            skin(n, "oldwall", np.stack([np.full_like(w, x_), y0 - .8 + (top - y0 + .8) * h, e * w], -1), 2., out=V(-1 if x_ < -46 else 1, 0, 0), tone=.75)
        w = np.linspace(4.6, 11.6, 9); top = lid(np.stack([np.full(9, -45.95), e * w], -1)) + .18
        for k in range(8): put(n, "slab", turn(block((.95, .18, .93), 40 + k, sub=2), 0, (-46.0, (top[k] + top[k + 1]) / 2, e * (w[k] + w[k + 1]) / 2)), tone=.85)
    for x_, z_ in ((-12, -4.6), (-12, 4.6), (9, -12.2), (9, 12.2), (20, -4.4), (20, 4.4), (-9, 12.2), (-9, -12.2)): ring(n, "bronze", (x_, .48 if abs(x_) != 20 else .83, z_), [(.26, 0), (.22, .05), (.05, .15), (.05, 1.0), (.16, 1.08), (.34, 1.30), (.30, 1.32), (.0, 1.16)], 14, .8)
    for (p, s), parts in H.S.items():          # 안으로 들수록 어둡다
        if p.split("@")[0] == n and s not in ("solid", "roofturf", "ember", "stillwater"):
            for q in parts: q[4][:, 0] *= np.where(q[0][:, 0] > -46.9, np.interp(q[0][:, 0], [-47, -40, -30, -20], [1., .55, .30, .22]), 1.)


def sodtuft():
    """언덕의 지붕에 심는 풀 한 포기(river_land.gd가 흩어 심는다). 땅의 풀은 땅의 높이만 따라 서기 때문에 지붕에는 따로 심는다. 수천 포기가 서니 잎 하나가 앞뒤 삼각형 둘뿐이다"""
    g = rng(2619); m = 18; p = g.normal(0, .24, (m, 2)); a = g.uniform(0, TAU, m); hi = g.uniform(.16, .58, m); w = g.uniform(.010, .019, m); lean = g.normal(0, .3, (m, 2)) * hi[:, None]; side = np.stack([np.cos(a), np.zeros(m), np.sin(a)], -1) * w[:, None]
    o = np.stack([p[:, 0], np.full(m, -.06), p[:, 1]], -1); tip = o + np.stack([lean[:, 0], hi, lean[:, 1]], -1)
    v = np.stack([o - side, o + side, tip], 1).reshape(-1, 3); b = np.arange(m)[:, None] * 3; t = np.concatenate([b + q for q in ((0, 1, 2), (1, 0, 2))]); up = np.tile(V(0., 1., 0.), (len(v), 1))
    put("sodtuft", "roofgrass", (v, t, v[:, [0, 2]] / 1.6, up, np.ones(len(v))), tone=1.); H.S[("sodtuft", "roofgrass")][-1][4][:] *= (np.repeat(g.uniform(.55, 1.15, m), 3) * np.tile([.5, .5, 1.1], m))[:, None]


def turtles():
    """거북 여울의 징검돌: 등이 갈라진 거북 같은 돌 아홉. 원점은 물 가운데의 물낯, x를 따라 건넌다"""
    n = "turtles"; g = rng(2621)
    for i in range(23):
        x = -37.4 + i * 3.4; z = 1.0 * np.sin(i * 1.9); w = g.uniform(1.5, 1.9); u, a = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, TAU, 25), indexing="ij"); r = u ** .8 * w * (1 + .05 * np.sin(a * 3 + i)); cell = np.abs(np.sin(a * 3)) * np.clip(u * 3 - .8, 0, 1) + np.abs(np.sin(u * 7.5)); y = .30 * (1 - u ** 3.2) - 1.0 * u ** 7 + .035 * np.minimum(cell, 1)
        skin(n, "oldrock", np.stack([x + np.cos(a) * r * .86, y, z + np.sin(a) * r * 1.1], -1), 1.5, out=UP, tone=g.uniform(.6, .8), ao=np.clip(.55 + .45 * np.minimum(cell, 1), .5, 1)); put(n, "mossy", turn(stone((.5, .36, .62), i % 7, sub=3), 0, (x + g.uniform(-.3, .3), .05, z + w * 1.15 * (1 if i % 2 else -1))), tone=.85); solid(n, (x, -.45, z), (w * 1.5, 1.44, w * 1.9))


def lampracks():
    """등불 띄우는 강가: 물가의 돌단과 종이 등불을 건 시렁. 앞(+z)이 물 쪽"""
    n = "lampracks"; g = rng(2631)
    for i in range(7):
        for k in range(4): put(n, "slab", turn(block((1.7, .30, 1.1), i * 7 + k, sub=2), g.normal(0, .02), (-5.1 + i * 1.7, .05 - k * .24, 2.2 + k * 1.05)), tone=g.uniform(.6, .9))
    for k in range(4): solid(n, (0, .05 - k * .24 - .35, 2.2 + k * 1.05), (12, 1.0, 1.1))
    for e, x0 in ((-1, -6.6), (1, 2.6)):
        for x in (x0, x0 + 4.): put(n, "timber", beam((x, -.4, 0), (x, 2.7, 0), .14, .14, 3), tone=.55); solid(n, (x, 1, 0), (.2, 3, .2))
        for y in (1.55, 2.5): rod(n, "timber", (x0 - .3, y, 0), (x0 + 4.3, y, 0), .04, 7, .6)
        for i in range(10): x = x0 + .25 + (i % 5) * .88; y = 2.5 if i < 5 else 1.55; rod(n, "rope", (x, y, 0), (x, y - .16, 0), .006, 3, .7); ring(n, "glowpaper", (x, y - .52, 0), [(.0, 0), (.10, .0), (.15, .10), (.15, .26), (.10, .36), (.0, .36)], 10, 1.)
    put(n, "plank", beam((-1.6, .78, -1.2), (1.6, .78, -1.2), .8, .06, 3), tone=.8); [put(n, "timber", beam((x, -.2, -1.2), (x, .75, -1.2), .1, .6, 3, up=(0, 0, 1.)), tone=.6) for x in (-1.3, 1.3)]; solid(n, (0, .4, -1.2), (3.2, .9, .9))
    for i in range(6): x = -1.3 + i * .5; put(n, "plank", turn(block((.3, .04, .3), i, sub=1), i, (x, .84, -1.2)), tone=.9); ring(n, "glowpaper", (x, .86, -1.2), [(.10, 0), (.13, .12), (.12, .22), (.10, .22), (.10, .02), (0, .02)], 9, 1.)


def floatlamp():
    """강에 띄운 종이 등불 하나"""
    n = "floatlamp"; put(n, "plank", turn(block((.34, .05, .34), 2, sub=1), .3, (0, .02, 0)), tone=.9); ring(n, "glowpaper", (0, .05, 0), [(.11, 0), (.14, .13), (.13, .25), (.11, .25), (.11, .02), (0, .02)], 9, 1.)


DUCT = [(-1706, 538), (-2040, 412)]


def oldduct():
    """무너진 물길다리: 골짜기를 건너던 높은 돌기둥과 무지개. 군데군데 끊겼다. 원점은 (-1873, 0, 475), 높이는 게임의 높이"""
    n = "oldduct"; g = rng(2641); a, b = (V(q[0] + 1873, 0, q[1] - 475) for q in DUCT); d = b - a; L = np.linalg.norm(d); d /= L; o = V(-d[2], 0, d[0]); yaw = np.arctan2(-d[2], d[0]); m = 15; step = L / (m - 1); top = 17.; gone = (4, 9); low = {5: 6.5, 10: 5., 14: 8.}
    at = lambda i: a + d * step * i
    for i in range(m):
        if i in gone:
            c = at(i); y = GR["H"](c[0] - 1873, c[2] + 475)[0]
            for k in range(13): s = g.uniform(.7, 2.0); p = c + d * g.normal(0, 5) + o * g.normal(0, 3.5); y = GR["H"](p[0] - 1873, p[2] + 475)[0]; put(n, "oldrock" if k % 2 else "mossy", turn(block((s * 1.4, s, s), k, sub=3), g.uniform(0, 3), (p[0], y + s * .25, p[2])), tone=g.uniform(.65, 1)); solid(n, (p[0], y + s * .2, p[2]), (s * 1.2, s, s * .9))
            continue
        c = at(i); y0 = GR["H"](c[0] - 1873, c[2] + 475)[0]; h = low.get(i, top); rows = int((h - y0 + 1.5) / .95)
        for r in range(rows):
            y = y0 - 1.0 + r * .95; taper = 1 - .25 * r * .95 / 20; w, t = 3.0 * taper, 2.5 * taper; broken = i in low and r > rows - 3
            for e in (-1, 1): put(n, "oldrock", turn(block((w / 2 + .02, .97, t), int(g.integers(9999)), sub=2), yaw + g.normal(0, .01), tuple(c + d * e * w / 4 + UP * (y + .48))), tone=g.uniform(.6, 1)) if not (broken and g.random() < .45) else None
        solid(n, (c[0], (y0 + h) / 2, c[2]), (2.7, h - y0, 2.3), yaw)
        if i + 1 < m and i + 1 not in gone and i not in low and i + 1 not in low:          # 무지개와 그 위의 물길
            r = step / 2 - 1.25; mid = (at(i) + at(i + 1)) / 2; spr = top - r - .4; k = np.linspace(0, np.pi, 19); lo = np.stack([mid + d * r * np.cos(q) + UP * (spr + r * np.sin(q)) for q in k]); hi = np.stack([mid + d * (step / 2) * np.cos(q) * 1. + UP * (top + .6) for q in k]); skin(n, "oldwall", np.stack([lo - o * 1.1, lo + o * 1.1], 1), 2., out=-UP, tone=.6)
            for e in (-1, 1):
                skin(n, "oldwall", np.stack([lo * (1 - f) + hi * f + o * 1.1 * e for f in (0, .5, 1)], 1), 2., out=o * e, tone=.85)
                for j in range(16): q = (j + .5) / 16 * np.pi; c_, s_ = np.cos(q - np.pi / 2), np.sin(q - np.pi / 2); v = block((step / 2 * np.pi / 16 * .95, .8, .5), int(g.integers(9999)), sub=1); rot = np.stack([v[0][:, 0] * c_ - v[0][:, 1] * s_, v[0][:, 0] * s_ + v[0][:, 1] * c_, v[0][:, 2]], -1); nr = np.stack([v[3][:, 0] * c_ - v[3][:, 1] * s_, v[3][:, 0] * s_ + v[3][:, 1] * c_, v[3][:, 2]], -1); put(n, "oldrock", turn((rot, v[1], v[2], nr, v[4]), yaw, tuple(mid + d * (r + .35) * np.cos(q) + UP * (spr + (r + .35) * np.sin(q)) + o * 1.05 * e)), tone=g.uniform(.7, 1))
        if i not in low and i + 1 < m and i + 1 not in gone and i + 1 not in low:
            for e in (-1, 1): [put(n, "oldrock", turn(block((step / 6 + .02, 1.0, .5), int(g.integers(9999)), sub=2), yaw, tuple(at(i) + d * step * (j + .5) / 6 + o * .85 * e + UP * (top + 1.05))), tone=g.uniform(.65, 1)) for j in range(6) if g.random() < .93]
            put(n, "oldrock", turn(block((step, .5, 2.5), i, sub=2), yaw, tuple((at(i) + at(i + 1)) / 2 + UP * (top + .5))), tone=.7)


def bigwillow():
    """버들: 굵은 줄기에서 물가로 휘어 늘어진 가지와 가는 잎"""
    n = "bigwillow"; g = rng(2651); ends = []
    def limb(p, d, L, r, k):
        for i in range(4): d = d + g.normal(0, .10, 3) + UP * (.10 if k == 0 else -.03); d /= np.linalg.norm(d); q = p + d * L / 4; put(n, "mossbark", log(p, q + d * .05, (r, r * .86), i + k * 7, sides=max(6, 13 - k * 3), ends=False)[0], tone=g.uniform(.8, 1)); p, r = q, r * .86
        if k < 2: [limb(p, d * .55 + V(np.cos(a), g.uniform(.25, .7), np.sin(a)) * .85, L * g.uniform(.72, .95), r * .66, k + 1) for a in np.arange(5 if k == 0 else 3) * TAU / (5 if k == 0 else 3) + g.uniform(0, 6)]
        ends.append((p, d)); ends.append((p - d * L * .35, d))
    limb(V(0, -.5, 0), V(.10, 1, .05), 3.6, .62, 0); solid(n, (0, 1.6, 0), (1.1, 4.4, 1.1))
    for p, d in ends:
        if p[1] < 3.4: continue
        for j in range(13):
            a = g.uniform(0, TAU); out = V(np.cos(a), 0, np.sin(a)); s = p + out * g.uniform(0, .9) + UP * g.uniform(-.2, .5); L = min(g.uniform(2.2, 5.2), s[1] - g.uniform(.35, 1.3)); R_ = g.uniform(.5, 1.5)
            if L < .8: continue
            t = np.linspace(0, 1, 6); c = s + out * (R_ * np.sqrt(t))[:, None] + UP * (.35 * np.sin(t * 2.2) - L * t ** 1.5)[:, None]; w = V(-out[2], 0, out[0]) * g.uniform(.22, .36); P = np.stack([c - w * (1 - .5 * t[:, None]), c + w * (1 - .5 * t[:, None])], 1); v, tt, uv, nn, sh = H_cloth(P); uv = np.stack(np.broadcast_arrays(np.array([0., 1.])[None] * .5 + .5 * g.integers(2), t[:, None] * L / 2.6), -1).reshape(-1, 2); nn = np.tile(out * .6 + UP * .8, (len(v), 1)) / 1.0; c_ = np.ones((len(v), 4)); c_[:, 0] = np.repeat(np.linspace(.75, 1, 6), 2); c_[:, 1] = np.repeat(t, 2); c_[:, 2] = g.uniform(.75, 1.15)
            RAW(n, "willow", v, np.concatenate([tt, tt[:, ::-1]]), uv, nn, c_)



def H_cloth(P):
    """두 줄짜리 띠를 세모로"""
    m = len(P); v = P.reshape(-1, 3); i = np.arange(m - 1) * 2; return v, np.concatenate([np.stack([i, i + 1, i + 3], -1), np.stack([i, i + 3, i + 2], -1)]), None, None, None


def lograft():
    """뗏목꾼의 뗏목: 통나무 열둘을 엮고 가운데에 거적 집을 얹었다. 앞은 -z, 원점은 물낯"""
    n = "lograft"; g = rng(2661)
    for i in range(12): x = -2.3 + i * .42; L = g.uniform(5.2, 6.2); put(n, "mossbark", log((x, .05, -L + g.uniform(-.3, .3)), (x + g.normal(0, .03), .05, L), (.23, .19), i, sides=10)[0], tone=g.uniform(.75, 1)); put(n, "logend", log((x, .05, -L - .32), (x, .05, -L - .30), .19, i, sides=10)[0], tone=.9) if False else None
    for z in (-4.2, -1.4, 1.4, 4.2): put(n, "timber", log((-2.6, .30, z), (2.6, .30, z), .09, int(z), sides=8)[0], tone=.6); [rod(n, "rope", (x - .1, .02, z - .12), (x + .1, .36, z + .12), .02, 5, .7) for x in np.arange(-2.3, 2.4, .42)]
    solid(n, (0, .0, 0), (5., .56, 10.6)); put(n, "timber", log((0, .3, -5.2), (.1, 1.2, -5.2), .07, 3, sides=7)[0], tone=.6); rod(n, "driftwood", (.05, 1.15, -3.6), (.2, .1, -8.4), .05, 7, .8); put(n, "plank", beam((.15, .25, -7.6), (.25, -.05, -8.9), .32, .04, 4), tone=.8)
    for z in (.2, 2.4): u = np.linspace(0, np.pi, 9); [rod(n, "driftwood", (1.25 * np.cos(a), .3 + 1.5 * np.sin(a), z), (1.25 * np.cos(b), .3 + 1.5 * np.sin(b), z), .03, 5) for a, b in zip(u, u[1:])]
    u = np.linspace(0, np.pi, 13); both(n, "canvas", np.stack([np.stack([1.3 * np.cos(u), .3 + 1.55 * np.sin(u), np.full(13, z)], -1) for z in np.linspace(0, 2.6, 6)]), 1.1, .8, .5)
    for i in range(3): barrel(n, (-1.6 + .8 * i, .76, 3.9), seed=i)


def poolrocks():
    """소용돌이 못의 바위: 물 위로 솟은 넓적한 바위 다섯. 원점은 못의 가운데의 물낯"""
    n = "poolrocks"; g = rng(2671)
    for i, (q, r, s) in enumerate(((.4, 34, 5.2), (1.75, 30, 4.4), (2.9, 36, 5.6), (4.2, 31, 4.6), (5.4, 35, 5.0))):
        x, z = np.cos(q) * r, np.sin(q) * r; put(n, "cliff", crag((s * 1.5, 7.5, s * 1.2), 2672 + i, q, (x, -2.95, z), sub=4), tone=.85); solid(n, (x, -2.9, z), (s * 1.16, 6.9, s * .95), q); put(n, "cliff", crag((s * .6, 5., s * .5), 2682 + i, q + 1, (x + np.cos(q + 1.6) * s * .8, -2.4, z + np.sin(q + 1.6) * s * .8), sub=4), tone=.75)
        for k in range(1 + i % 2 * 2): a = q + 2.1 * k + 2.4; h = 9 + 4 * ((i + k) % 3); c = (x + np.cos(a) * s * (.95 + .5 * k), h * .5 - 5, z + np.sin(a) * s * (.95 + .5 * k)); put(n, "cliff", crag((s * .55, h, s * .5), 2700 + i * 5 + k, a, c, sub=4), tone=.7); solid(n, c, (s * .42, h * .92, s * .38), a)
        for k in range(5): put(n, "mossy", turn(stone((.8, .3, .7), k, sub=3), k, (x + g.normal(0, s * .25), .50, z + g.normal(0, s * .2))), tone=.8)


def deadship():
    """강바닥에 옆으로 누운 큰 배: 부러진 돛대와 뱃전이 물 위로 솟았다. 원점은 물낯, 배는 x를 따라"""
    n = "deadship"; g = rng(2681); L = 11.5; u = np.linspace(-1, 1, 31); q = np.linspace(-1, 1, 13); half = 2.7 * (1 - np.abs(u) ** 2.8) ** .75 + .05; keel = -1.6 + 1.2 * np.abs(u) ** 3; rim = 1.3 + .9 * np.abs(u) ** 2; roll = .52; c, s = np.cos(roll), np.sin(roll); tip = .05
    def R(p): x, y, z = p[..., 0], p[..., 1], p[..., 2]; y2, z2 = y * c - z * s, y * s + z * c; return np.stack([x * np.cos(tip) - y2 * np.sin(tip), x * np.sin(tip) + y2 * np.cos(tip) - .9, z2], -1)
    for e in (-1, 1):
        for i in range(9):          # 널. 군데군데 떨어져 나갔다
            f0, f1 = i / 9, (i + .94) / 9; a = 0
            while a < 30:
                b = min(a + int(g.integers(4, 11)), 30)
                if g.random() > (.10 + .25 * (i > 5)) * (1.5 if e > 0 else .6): w = lambda f: np.stack([u[a:b + 1] * L, keel[a:b + 1] + (rim - keel)[a:b + 1] * f ** 1.5, e * half[a:b + 1] * f ** .55], -1); P = R(np.stack([w(max(f0, .01)), w(f1)], 1)); both(n, "driftwood", P, 1.2, .55, .6)
                a = b
        for x in np.linspace(-.9, .9, 15): h, r, k = np.interp(x, u, half), np.interp(x, u, rim), np.interp(x, u, keel); f = np.linspace(.05, 1.12, 7); p = R(np.stack([np.full(7, x * L), k + (r - k) * f ** 1.5, e * (h - .12) * np.minimum(f, 1) ** .55], -1)); [put(n, "timber", beam(a_, b_, .17, .2, i, up=V(1, 0, 0), wear=0), tone=.42) for i, (a_, b_) in enumerate(zip(p, p[1:]))]
    for i in range(26): x = -L * .72 + i * .62; w = np.interp(x / L, u, half) * .93; g.random() < .8 and put(n, "driftwood", beam(tuple(R(V(x, .55, -w))), tuple(R(V(x, .55, w * (1 if g.random() < .7 else .3)))), .58, .07, i), tone=g.uniform(.45, .7))
    put(n, "driftwood", log(tuple(R(V(-1, -1, 0))), tuple(R(V(-.6, 7.2, .2))), (.24, .17), 3, sides=11)[0], tone=.7); rod(n, "driftwood", R(V(-.8, 5.2, -2.6)), R(V(-.8, 5.0, 2.9)), .10, 8, .7); u2, w2 = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 6), indexing="ij"); both(n, "canvas", R(np.stack([-.8 + .3 * np.sin(u2 * 5 + w2 * 3), 5.1 - w2 * (1.2 + 1.9 * np.abs(np.sin(u2 * 5.3))), -2.5 + 5.2 * u2], -1)), 1.2, .5, .6)
    put(n, "timber", log(tuple(R(V(L * .9, .9, 0))), tuple(R(V(L * 1.32, 2.5, 0))), (.18, .11), 4, sides=9)[0], tone=.5)
    for i in range(5): barrel(n, tuple(R(V(-6 + i * 1.3, .98, .9 + .5 * (i % 2)))), .33, .9, 0, i)
    for k in range(5): x = -8 + k * 4.; p = R(V(x, .45, 0)); solid(n, tuple(p + UP * .0), (4.1, .5, 3.2)); [solid(n, tuple(R(V(x, .2, e * 2.3))), (4.1, 2.0, .5)) for e in (-1, 1)]


ALL = [skiff, oar, gabled_a, gabled_b, gabled_c, gabled_d, spanhouse_a, spanhouse_b, spanhouse_c, spanarch, bigspan, islekeep, canalspan, townpave, quaywalls, marketboat_a, marketboat_b, marketboat_c, marketfloat, cistern, sodtuft, turtles, lampracks, floatlamp, oldduct, bigwillow, lograft, poolrocks, deadship]
FARS = ["bigspan", "canalspan", "quaywalls", "marketboat_a", "marketboat_b", "marketboat_c", "marketfloat", "turtles", "lampracks", "oldduct", "lograft", "poolrocks", "deadship"]


def main():
    H.S.clear(); want = sys.argv[1:]
    for make in ALL:
        if not want or make.__name__ in want: make(); print(make.__name__, sum(len(q[1]) for (p, s), ps in H.S.items() if p.split("@")[0] == make.__name__ and "far" not in p for q in ps), flush=True)
    for n in FARS:
        if not want or n in want: afar(n); lighter(n)
    merge()
    for n in ("quaywalls", "townpave", "bigspan", "oldduct"): slices(n, 26.)
    M.save(os.path.join(HERE, "../../game/wilds/models/river.glb") if not want else "/tmp/river_some.glb")


if __name__ == "__main__":
    import river_places; river_places.main()
