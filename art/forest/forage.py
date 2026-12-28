"""숲에서 얻는 것: 버섯 셋, 산딸기, 송어, 사슴고기. 도마에서 썰 수 있게 미리 조각내 둔다.

gv python forage.py        -> game/kitchen/models/forage.glb
마디 이름은 kitchen/food.glb와 같다: 재료_조각번호. 재료는 x축으로 누워 있고 바닥이 y 0이다. 색은 정점에 칠한다.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "../alley"))
import glb                      # noqa: E402

rng = np.random.default_rng(3)


def noise(p, seed):
    """부드러운 얼룩. p는 (n, 3)"""
    g = np.random.default_rng(seed)
    k, a = g.normal(0, 1, (7, 3)), g.uniform(0, 6.28, 7)
    return np.sin(p @ k.T + a).mean(1)


def lathe(profile, cuts, flesh, seg=16, steps=22, flat=(1, 1), bend=0.0, wob=.04, seed=1, paint=None):
    """x축으로 돌린 몸을 cuts에서 잘라 조각마다 (정점, 삼각형, 법선, 색)으로 돌려준다.
    profile은 (x, 반지름, 색). x는 커지기만 한다"""
    px, pr = np.array([p[0] for p in profile]), np.array([p[1] for p in profile])
    pc = np.array([p[2] for p in profile], float)
    ends = [px[0], *cuts, px[-1]]
    a = np.linspace(0, 2 * np.pi, seg + 1)
    out = []

    def ring(x):
        r = np.interp(x, px, pr)[:, None]
        p = np.stack([np.repeat(x[:, None], seg + 1, 1), np.cos(a) * r, np.sin(a) * r], -1)
        w = 1 + wob * noise(np.stack([p[..., 0] * 60, np.broadcast_to(np.cos(a) * 2, r.shape[:1] + a.shape), np.broadcast_to(np.sin(a) * 2, r.shape[:1] + a.shape)], -1).reshape(-1, 3), seed).reshape(p.shape[:2])
        w[:, -1] = w[:, 0]
        p[..., 1] *= w * flat[0]
        p[..., 2] *= w * flat[1]
        p[..., 1] += bend * ((x - px[0]) / (px[-1] - px[0]))[:, None] ** 2
        return p
    for i in range(len(ends) - 1):
        lo, hi = ends[i], ends[i + 1]
        x = np.unique(np.concatenate([[lo, hi], px[(px > lo) & (px < hi)], np.linspace(lo, hi, max(3, int(steps * (hi - lo) / (px[-1] - px[0]))))]))
        p = ring(x)
        c = np.stack([np.interp(x, px, pc[:, k]) for k in range(3)], -1)[:, None].repeat(seg + 1, 1)
        if paint:
            c = paint(p, c, a)
        dx, da = np.gradient(p, axis=0), np.gradient(p, axis=1)
        da[:, 0] = da[:, -1] = p[:, 1] - p[:, -2]
        n = np.cross(da, dx)
        out_ = p - np.stack([p[..., 0], np.full(p.shape[:2], bend) * (((x - px[0]) / (px[-1] - px[0])) ** 2)[:, None], 0 * p[..., 0]], -1)
        flip = np.sign((n * (out_ + 1e-7)).sum(-1, keepdims=True))
        n = n * np.where(flip == 0, 1, flip)
        bad = np.linalg.norm(n, axis=-1) < 1e-12
        n[bad] = [1, 0, 0]
        k = np.arange(len(x) * (seg + 1)).reshape(len(x), -1)
        t = np.concatenate([np.stack([k[:-1, :-1], k[1:, 1:], k[:-1, 1:]], -1).reshape(-1, 3), np.stack([k[:-1, :-1], k[1:, :-1], k[1:, 1:]], -1).reshape(-1, 3)])
        V, T, N, C = [p.reshape(-1, 3)], [t], [n.reshape(-1, 3)], [c.reshape(-1, 3)]
        for x0, sign, real in ((lo, -1, i > 0), (hi, 1, i < len(ends) - 2)):       # 썰린 면
            if not real:
                continue
            edge = ring(np.array([x0]))[0]
            mid = edge[:-1].mean(0)
            rr = np.array([0, .5, .88, 1.0])
            disc = mid + (edge[None] - mid) * rr[:, None, None]
            o = sum(map(len, V))
            q = np.arange(len(rr) * (seg + 1)).reshape(len(rr), -1) + o
            V.append(disc.reshape(-1, 3))
            T.append(np.concatenate([np.stack([q[:-1, :-1], q[1:, 1:], q[:-1, 1:]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[1:, :-1], q[1:, 1:]], -1).reshape(-1, 3)]))
            N.append(np.tile([sign, 0, 0.], (len(rr) * (seg + 1), 1)))
            tone = np.array(flesh)[None] * np.array([.94, 1, .97, .8])[:, None]
            C.append(np.repeat(tone, seg + 1, 0))
        out.append([np.concatenate(k) for k in (V, T, N, C)])
    return out


def ball(at, r, color, n=6, seed=0, squash=1.0):
    a, b = np.meshgrid(np.linspace(0, 2 * np.pi, 2 * n + 1), np.linspace(0, np.pi, n + 1))
    d = np.stack([np.cos(a) * np.sin(b), np.cos(b), np.sin(a) * np.sin(b)], -1)
    k = np.arange(d.shape[0] * d.shape[1]).reshape(d.shape[:2])
    t = np.concatenate([np.stack([k[:-1, :-1], k[:-1, 1:], k[1:, 1:]], -1).reshape(-1, 3), np.stack([k[:-1, :-1], k[1:, 1:], k[1:, :-1]], -1).reshape(-1, 3)])
    v = np.asarray(at) + d.reshape(-1, 3) * [r, r * squash, r]
    return [v, t, d.reshape(-1, 3), np.tile(np.asarray(color, float), (len(v), 1)) * (.72 + .28 * d.reshape(-1, 3)[:, 1:2])]


def merge(parts):
    V, T, N, C, o = [], [], [], [], 0
    for v, t, n, c in parts:
        V.append(v), T.append(t + o), N.append(n), C.append(c)
        o += len(v)
    return [np.concatenate(k) for k in (V, T, N, C)]


def bolete():
    stem, brown, pore, rim = (.62, .52, .36), (.20, .085, .030), (.55, .47, .24), (.30, .15, .06)

    def paint(p, c, a):
        k = noise(p.reshape(-1, 3) * 160, 5).reshape(p.shape[:2])[..., None]
        return c * (1 + .28 * k)
    return lathe([(0, .004, stem), (.004, .017, stem), (.025, .021, stem), (.055, .015, stem), (.076, .013, stem), (.080, .030, pore), (.086, .047, pore), (.090, .050, rim),
                  (.100, .046, brown), (.112, .034, brown), (.120, .016, brown), (.122, .001, brown)], (.030, .062, .096), (.86, .80, .64), wob=.05, bend=.004, seed=2, paint=paint)


def chanterelle():
    low, gold, lip = (.62, .36, .07), (.80, .42, .04), (.86, .48, .06)

    def paint(p, c, a):
        ridge = .82 + .18 * np.cos(a * 16)[None, :, None]
        return c * np.where((p[..., :1] > .02) & (p[..., :1] < .066), ridge, 1)
    s = lathe([(0, .003, low), (.003, .009, low), (.030, .010, low), (.050, .017, gold), (.064, .031, gold), (.070, .037, lip), (.072, .030, lip), (.0725, .001, gold)],
              (.026, .052), (.90, .66, .26), wob=.10, seed=8, bend=.006, paint=paint)
    v = s[-1][0]                                    # 가운데가 오목한 깔때기 모양
    top = v[:, 0] > .0700
    r = np.hypot(v[:, 1] - .006, v[:, 2])
    v[top, 0] -= .017 * np.clip(1 - r[top] / .036, 0, 1)
    return s


def flyagaric():
    stem, red, gill, rim = (.80, .77, .68), (.62, .030, .012), (.82, .78, .66), (.66, .10, .03)
    s = lathe([(0, .004, stem), (.004, .016, stem), (.014, .015, stem), (.05, .010, stem), (.066, .017, stem), (.068, .010, stem), (.084, .009, stem), (.087, .030, gill), (.090, .043, gill),
               (.093, .045, rim), (.102, .040, red), (.112, .028, red), (.118, .012, red), (.1195, .001, red)], (.030, .060, .098), (.90, .87, .80), wob=.03, seed=4)
    warts = []
    for _ in range(26):                             # 하얀 점
        x, a = rng.uniform(.095, .117), rng.uniform(0, 6.28)
        r = np.interp(x, [.093, .102, .112, .118], [.045, .040, .028, .012])
        warts.append(ball((x, np.cos(a) * r, np.sin(a) * r), rng.uniform(.0018, .0038), (.88, .85, .74), 3))
    s[3] = merge([s[3]] + [w for w in warts if w[0][:, 0].mean() > .098])
    s[2] = merge([s[2]] + [w for w in warts if w[0][:, 0].mean() <= .098])
    return s


def berry():
    """작은 알갱이가 뭉친 산딸기. 한 줌을 네 조각으로 나눈다"""
    groups = []
    spots = [(-.030, 0, -.010), (-.028, 0, .014), (-.008, 0, .020), (-.009, 0, -.004), (.013, 0, -.014), (.012, 0, .010), (.033, 0, .000), (-.002, .015, .006)]
    for g in ((0, 1), (2, 3, 7), (4, 5), (6,)):
        parts = []
        for i in g:
            red = np.array([.50, .015, .030]) * rng.uniform(.8, 1.25)
            for lat in np.linspace(-1.1, 1.3, 5):
                m = max(3, int(round(7 * np.cos(lat))))
                for q in range(m):
                    a = q / m * 6.28 + lat * 2
                    d = np.array([np.cos(a) * np.cos(lat), np.sin(lat) * 1.1, np.sin(a) * np.cos(lat)])
                    parts.append(ball(np.array(spots[i]) + [0, .011, 0] + d * .0078, .0036, red * rng.uniform(.9, 1.1), 3))
        groups.append(merge(parts))
    return groups


def trout():
    back, side, belly = np.array([.11, .115, .06]), np.array([.36, .31, .19]), np.array([.66, .60, .50])
    dots = np.random.default_rng(9).uniform([.045, 0], [.25, 1], (70, 2))

    def paint(p, c, a):
        up = np.cos(a)[None, :, None]
        c = side + (back - side) * np.clip(up * 1.6 - .1, 0, 1) + (belly - side) * np.clip(-up * 1.7 - .25, 0, 1)
        c = np.broadcast_to(c, p.shape).copy()
        q = np.stack([p[..., 0] / .012, np.broadcast_to(a / .42, p.shape[:2])], -1)
        for x, s in dots:                            # 옆구리의 검고 붉은 점
            for turn in (.35 + s * 1.5, 6.283 - .35 - s * 1.5):
                d = np.hypot((p[..., 0] - x) / .0030, (a[None] - turn) / .105)
                spot = np.clip(1.5 - d, 0, 1)[..., None]
                c = c * (1 - spot) + spot * (np.array([.30, .05, .03]) if s > .72 else np.array([.05, .045, .03]))
        eye = np.hypot((p[..., 0] - .022) / .0042, np.minimum(np.abs(a - 1.15), np.abs(a - 5.13)) / .24)[..., None]
        c = np.where(eye < 1, np.where(eye < .55, .01, .55), c)
        return c
    s = lathe([(0, .002, side), (.006, .012, side), (.022, .020, side), (.055, .027, side), (.105, .031, side), (.160, .027, side), (.215, .016, side), (.255, .0095, side), (.275, .012, side), (.279, .002, side)],
              (.060, .108, .156, .206), (.80, .40, .27), seg=44, steps=80, flat=(1.12, .62), wob=.01, seed=3, paint=paint)

    def fin(points, color):
        p = np.array([(x, y, 0) for x, y in points], float)
        k = len(p)
        t = np.array([(0, i, i + 1) for i in range(1, k - 1)])
        c = np.tile(np.array(color), (k, 1))
        c[0] *= .7
        return [p, t, np.tile([0, .3, 1.], (k, 1)), c]
    tail = fin([(.262, 0), (.285, .020), (.322, .044), (.312, .018), (.309, 0), (.312, -.018), (.322, -.044), (.285, -.020)], (.30, .24, .13))
    s[4] = merge([s[4], tail, fin([(.232, .012), (.240, .024), (.250, .026), (.246, .010)], (.34, .15, .06)), fin([(.205, -.018), (.218, -.040), (.238, -.036), (.236, -.012)], (.38, .24, .12))])
    s[2] = merge([s[2], fin([(.112, .032), (.124, .060), (.146, .054), (.154, .030)], (.24, .20, .10))])
    s[1] = merge([s[1], fin([(.070, -.020), (.082, -.044), (.100, -.040), (.096, -.026)], (.42, .28, .14))])
    return s


def venison():
    red, dark, fat, skin = np.array([.27, .040, .032]), np.array([.13, .022, .020]), np.array([.72, .60, .46]), np.array([.40, .17, .13])

    def paint(p, c, a):
        q = p.reshape(-1, 3)
        rough = lambda k, j: noise(q * np.array(k), j).reshape(p.shape[:2])[..., None]
        grain = rough([18, 260, 260], 5) + .6 * rough([30, 420, 420], 7)      # 결은 길이를 따라 간다
        wet = rough([70, 60, 60], 6)
        c = red + (dark - red) * np.clip(.40 + grain * .8 + wet * .6, 0, 1)
        cap = np.clip((np.cos(a - .5)[None, :, None] - .86 + wet * .22 + rough([24, 130, 130], 9) * .16) * 7, 0, 1)      # 위쪽 가장자리의 기름
        c = c * (1 - cap) + (fat * .85 + (skin - fat) * np.clip(.25 + grain * .5, 0, .6)) * cap
        film = np.clip(rough([26, 120, 120], 8) * 3.2 - 1.7, 0, 1) * .45      # 은빛 막
        return np.clip(c * (1 - film) + skin * 1.15 * film, 0, 1)
    return lathe([(0, .004, red), (.006, .022, red), (.022, .034, red), (.060, .043, red), (.105, .045, red), (.150, .039, red), (.176, .027, red), (.186, .012, red), (.189, .003, red)],
                 (.040, .076, .112, .148), (.33, .048, .040), seg=72, steps=80, flat=(.74, 1.12), bend=-.004, wob=.09, seed=12, paint=paint)


def main():
    m = glb.Model()
    m.j["materials"] = [{"name": "forage"}]
    for name, make in (("bolete", bolete), ("chanterelle", chanterelle), ("flyagaric", flyagaric), ("berry", berry), ("trout", trout), ("venison", venison)):
        slices = make()
        low = min(s[0][:, 1].min() for s in slices)
        mid = np.mean([min(s[0][:, 0].min() for s in slices), max(s[0][:, 0].max() for s in slices)])
        for i, (v, t, n, c) in enumerate(slices):
            v = v - [mid, low, 0]
            f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])     # 감긴 쪽을 법선에 맞춘다
            wrong = (f * n[t].sum(1)).sum(1) < 0
            t = np.where(wrong[:, None], t[:, ::-1], t)
            m.add(f"{name}_{i}", v, t, v[:, :2] * 10, n, np.concatenate([np.clip(c, 0, 1), np.ones((len(c), 1))], 1))
            m.j["meshes"][-1]["primitives"][0]["material"] = 0
        print(name, len(slices), "slices", sum(len(s[1]) for s in slices), "tris")
    m.save(os.path.join(HERE, "../../game/kitchen/models/forage.glb"))


main()
