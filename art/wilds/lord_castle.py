"""영주의 성(서쪽 영주의 땅, 0.1.74): 성벽과 탑, 문루, 큰 탑과 큰 집, 예배당. lord_places.py가 부른다. 원점은 성 마당의 가운데, 동쪽(+x)이 문"""
import numpy as np
from river_places import *          # noqa: F403
from river_places import V, H, UP, TAU, put, solid, skin, beam, log, block, stone, turn, ring, rod, fbm, both, rng, cone, face, bar, door, boards, sides, Side, cut, chimney, P1, window, lantern
from wind_places import banner

STONE, ROOF = "wall", "slate"
# 성벽의 모서리(탑이 서는 데). 첫째와 마지막 사이가 동쪽의 문
RING = [(45, 10), (33, 35), (4, 46), (-26, 41), (-46, 20), (-48, -12), (-30, -38), (2, -46), (33, -34), (45, -12)]
HIGH = 9.2          # 성벽의 높이


def slates(n, surface, P, D, O, tone, W_):
    """얇은 돌기와: 한 장에 윗면과 아랫단 두 면. P 아랫단 가운데, D 위로 가는 벡터, O 바깥, W_ 옆으로 반폭 벡터"""
    k = len(P); u = O * .055; a, b, c, d = P - W_ + u, P + W_ + u, P + W_ + D + O * .012, P - W_ + D + O * .012; v = np.stack([a, b, c, d, a, b, b - u * 1.5, a - u * 1.5], 1); nn = np.repeat(np.stack([O, -D / np.linalg.norm(D, axis=1)[:, None]], 1), 4, 1); t = (np.arange(k)[:, None, None] * 8 + np.array([[(0, 1, 2), (0, 2, 3), (4, 5, 6), (4, 6, 7)]])).reshape(-1, 3); v, nn = v.reshape(-1, 3), nn.reshape(-1, 3); q = np.linalg.norm(D, axis=1) / 1.1; g_ = (np.arange(k) * .37) % 1; w = np.linalg.norm(W_, axis=1) * 2 / 1.1; uv = np.stack([np.stack([g_, g_ + w, g_ + w, g_, g_, g_ + w, g_ + w, g_], 1), np.stack([g_ * 3 + q, g_ * 3 + q, g_ * 3, g_ * 3, g_, g_, g_ + .05, g_ + .05], 1)], -1).reshape(-1, 2); put(n, surface, (v, H.fix(v, t, nn), uv, nn, np.repeat(tone, 8) * np.tile([.85, .85, 1, 1, .5, .5, .5, .5], k)), tone=1.)


def roofcone(n, at, R, high, g, rows=12, surface="slate"):
    """돌기와를 두른 뾰족지붕"""
    P, D, O, T_, W_ = [], [], [], [], []; sl = np.hypot(R, high)
    for j in range(rows):
        f0, f1 = j / rows, min(1, (j + 1.12) / rows); m = max(6, int(TAU * R * (1 - f0) / .42)); q = (np.arange(m) + .5 * (j % 2)) / m * TAU; c, e = np.cos(q), np.sin(q); r0, r1 = R * (1 - f0), R * (1 - f1); P.append(np.stack([at[0] + c * r0, np.full(m, at[1] + f0 * high) - g.uniform(0, .05, m), at[2] + e * r0], -1)); D.append(np.stack([c * (r1 - r0), np.full(m, (f1 - f0) * high), e * (r1 - r0)], -1)); O.append(np.stack([c * high / sl, np.full(m, R / sl), e * high / sl], -1)); W_.append(np.stack([-e, 0 * c, c], -1) * (np.pi * (r0 + .35 * (r1 - r0)) / m)); T_.append(g.uniform(.6, 1.1, m))
    slates(n, surface, *(np.concatenate(k) for k in (P, D, O, T_, W_))); a = np.linspace(0, TAU, 33); f = np.linspace(0, 1, 4)[:, None]; skin(n, surface, np.stack(np.broadcast_arrays(at[0] + np.cos(a)[None] * (R - .03) * (1 - f), at[1] + f * high, at[2] + np.sin(a)[None] * (R - .03) * (1 - f)), -1), 1.2, out=UP, tone=.5); skin(n, "plank", np.stack(np.broadcast_arrays(at[0] + np.cos(a)[None] * R * (1 - f[:2]), at[1] + .02 + 0 * f[:2] * a[None], at[2] + np.sin(a)[None] * R * (1 - f[:2])), -1), 1, out=-UP, tone=.3)


def quoin(n, s, x, y0, y1, g, w=.95, d=.55):
    for k in range(int((y1 - y0) / .5)): put(n, "rock", turn(block((w if k % 2 else w * .7, .48, d), int(g.integers(9999)), sub=1), np.arctan2(s.out[0], s.out[1]), s.at(x, y0 + .25 + k * .5, -d / 2 + .09)), tone=g.uniform(.7, 1))


def arrow(n, s, x, y, h=1.5):
    """활 쏘는 좁은 틈과 그 둘레의 돌"""
    skin(n, "dark", np.array([[s.at(x - .07, y, .09), s.at(x - .07, y + h, .09)], [s.at(x + .07, y, .09), s.at(x + .07, y + h, .09)]]), out=s.o3, tone=.06); skin(n, "dark", np.array([[s.at(x - .26, y + h * .55, .09), s.at(x - .26, y + h * .55 + .13, .09)], [s.at(x + .26, y + h * .55, .09), s.at(x + .26, y + h * .55 + .13, .09)]]), out=s.o3, tone=.06)
    for e in (-1, 1):
        for k in range(3): put(n, "rock", turn(block((.3, h / 3 - .02, .2), k + int(y * 7), sub=1), np.arctan2(s.out[0], s.out[1]), s.at(x + e * (.24 if k != 1 else .42), y + h * (k + .5) / 3, .02)), tone=.9)


def lancets(n, s, x, lo, hi, half=.42, g=None, lights=1, tracery=True):
    """뾰족한 돌창: 유리, 돌테, 가운데 기둥, 위의 둥근 살"""
    k = 15; u = np.linspace(-half, half, k); top = hi + np.sqrt(np.clip((2 * half) ** 2 - (np.abs(u) + half) ** 2, 0, None)) * .92; P = np.stack([np.stack([s.at(x + a, lo, .03), s.at(x + a, b, .03)]) for a, b in zip(u, top)]); skin(n, "pane", P, 1., out=s.o3, tone=.85, uv=np.stack([np.stack([np.full(2, (a + half) / .8), np.array([-lo, -b]) / .8], -1) for a, b in zip(u, top)]))
    yaw = np.arctan2(s.out[0], s.out[1])
    for e in (-1, 1):
        for j in range(max(2, int((hi - lo) / .55))): m = max(2, int((hi - lo) / .55)); put(n, "rock", turn(block((.2, (hi - lo) / m - .01, .3), j, sub=1), yaw, s.at(x + e * (half + .09), lo + (j + .5) * (hi - lo) / m, .07)), tone=.92)
    for a, b in zip(range(0, k - 1, 2), range(2, k, 2)): p, q = s.at(x + u[a] * 1.14, top[a] + .07, .09), s.at(x + u[b] * 1.14, top[b] + .07, .09); put(n, "rock", beam(p, q, .28, .2, a, up=s.o3, wear=.01), tone=.95)
    bar(n, s, x - half - .25, lo - .07, x + half + .25, lo - .07, .16, .36, 5, .95, "rock", .1)
    for i in range(1, lights): q = -half + 2 * half * i / lights; bar(n, s, x + q, lo, x + q, hi + .25, .09, .12, 3, .95, "rock", .05)
    if tracery and half > .5: [put(n, "rock", beam(s.at(x + np.cos(a) * half * .42, hi + half * .55 + np.sin(a) * half * .42, .07), s.at(x + np.cos(b) * half * .42, hi + half * .55 + np.sin(b) * half * .42, .07), .1, .09, 1, up=s.o3, wear=0), tone=.95) for a, b in zip(np.linspace(0, TAU, 13)[:-1], np.linspace(0, TAU, 13)[1:])]
    for y in np.arange(lo + .6, hi, .6): bar(n, s, x - half, y, x + half, y, .025, .03, 2, .4, "iron", .05)


def crown(n, s, y, g, step=1.5, corbel=True):
    """벽 윗머리: 받침돌, 내민 난간벽, 성가퀴"""
    yaw = np.arctan2(s.out[0], s.out[1]); m = max(2, round(s.L / step)); w = s.L / m
    if corbel: [put(n, "rock", turn(block((.34, .62, .62), k, sub=1), yaw, s.at((k + .5) * w / 2, y - .42, .18)), tone=.8) for k in range(2 * m)]; bar(n, s, -.2, y + .02, s.L + .2, y + .02, .3, .62, 4, .92, "rock", .22)
    face(n, STONE, s.a + s.out * .42, s.b + s.out * .42, y + .1, y + .95, s.out, 2.3, .95, 7, dark=False); b = Side(s.b + s.out * .02, s.a + s.out * .02, -s.out); face(n, STONE, b.a, b.b, y + .1, y + .95, b.out, 2.3, .75, 8, dark=False); bar(n, s, 0, y + .97, s.L, y + .97, .12, .5, 4, .9, "rock", .2)
    for k in range(m): put(n, "rock", turn(block((w * .56, .9, .46), int(g.integers(9999)), sub=2), yaw, s.at((k + .5) * w, y + 1.44, .22)), tone=g.uniform(.75, 1)); put(n, "slab", turn(block((w * .62, .13, .58), k, sub=1), yaw, s.at((k + .5) * w, y + 1.94, .22)), tone=.9)


def curtain(n, a, b, seed, high=HIGH, low=-5.):
    """성벽 한 자락: 비스듬한 밑동, 활 틈, 받침돌과 성가퀴, 안쪽의 걷는 길"""
    g = rng(seed); a, b = V(*a), V(*b); w = (b - a) / np.hypot(*(b - a)); o = V(w[1], -w[0]); o = o if o @ (a + b) > 0 else -o; T = 1.15; s = Side(a + o * T, b + o * T, o); i_ = Side(b - o * T, a - o * T, -o); yaw = np.arctan2(-w[1], w[0])
    face(n, STONE, s.a, s.b, low, high, s.out, 2.3, .97, seed % 40, rough=.09); face(n, STONE, i_.a, i_.b, low + 3, high, i_.out, 2.3, .85, seed % 40 + 3, rough=.07)
    P = np.stack([np.stack([s.at(t, y, k) for y, k in ((low, 1.5), (-.4, .75), (1.5, .06))]) for t in np.linspace(0, s.L, max(3, int(s.L / 1.5)))]); skin(n, STONE, P, 2.3, out=s.o3 + [0, .3, 0], tone=.85)          # 밑동
    bar(n, s, 0, 1.55, s.L, 1.55, .16, .2, 3, .95, "rock", .05); crown(n, s, high, g)
    for x in np.arange(3.2, s.L - 2, 4.4): arrow(n, s, x, 4.1)
    m = max(2, int(s.L / 2.4)); [put(n, "slab", turn(block((s.L / m - .01, .2, 2.5), k + seed, sub=1), yaw, tuple(V(*(a + w * (k + .5) * s.L / m), 0)[[0, 2, 1]] + UP * high)), tone=g.uniform(.7, .95)) for k in range(m)]
    for x in np.arange(1.2, s.L - .5, 2.4): put(n, "rock", turn(block((.4, .7, .8), int(x * 9), sub=1), yaw, i_.at(x, high - .5, .2)), tone=.8)
    c = (a + b) / 2; solid(n, (c[0], (high + low) / 2, c[1]), (s.L, high - low, 2 * T), yaw); p = c + o * .95; solid(n, (p[0], high + .9, p[1]), (s.L, 1.8, .5), yaw)


def tower(n, x, z, R, high, seed, roof=1., low=-5., floors=(4.2, 8.6), flag=None, skirt=True):
    """둥근 탑. roof: 뾰족지붕의 높이(반지름의 몇 배), 0이면 성가퀴만"""
    g = rng(seed); a = np.linspace(0, TAU, 45); y = np.r_[low, -.4, np.linspace(1.2, high, max(8, int(high / 1.1)))]; r = np.r_[R + 1.2, R + .6, np.full(len(y) - 2, R)] if skirt else np.full(len(y), R); q = .05 * fbm(a[:, None] * R * 1.3, y[None] * 1.5, seed, 3); P = np.stack([x + np.cos(a)[:, None] * (r + q), np.broadcast_to(y, (45, len(y))), z + np.sin(a)[:, None] * (r + q)], -1); ao = np.broadcast_to(np.clip(.5 + .5 * (y + .3) / 1.5, .45, 1) * np.where(y > high - 1.2, .78, 1), P.shape[:2])
    skin(n, STONE, P, 2.3, out=np.stack([np.cos(a), a * 0, np.sin(a)], -1)[:, None], tone=.97, ao=ao, uv=np.stack(np.broadcast_arrays(a[:, None] * R / 2.3, -y / 2.3), -1)); m = max(8, round(TAU * R / 1.25)); at = lambda k, rr, yy: (x + np.cos(k / m * TAU) * rr, yy, z + np.sin(k / m * TAU) * rr)
    if skirt: ring(n, "rock", (x, 1.25, z), [(R, -.1), (R + .16, -.08), (R + .16, .1), (R, .14)], 32, .92)
    for f in floors:
        if f > high - 2: continue
        ring(n, "rock", (x, f - .9, z), [(R, -.1), (R + .12, -.08), (R + .12, .08), (R, .1)], 32, .95)
        for k in range(5): q = k / 5 * TAU + f * .7 + seed; o = V(np.cos(q), np.sin(q)); s = Side(V(x, z) + o * R * .985 + V(o[1], -o[0]) * .5, V(x, z) + o * R * .985 - V(o[1], -o[0]) * .5, o); (arrow(n, s, .5, f) if f < 7 else lancets(n, s, .5, f - .1, f + 1.2, .3, g, 1, False))
    for k in range(m): put(n, "rock", turn(block((.36, .66, .66), k, sub=1), -k / m * TAU + np.pi / 2, at(k, R + .16, high - .4)), tone=.8)
    ring(n, "rock", (x, high + .1, z), [(R - .2, -.16), (R + .52, -.16), (R + .52, .14), (R - .2, .14)], 32, .9); h = 1.1 if not roof else 1.7
    rr = R + .42; skin(n, STONE, np.stack([np.stack([x + np.cos(a) * rr, np.full(45, v), z + np.sin(a) * rr], -1) for v in (high + .1, high + h)], 1), 2.3, out=np.stack([np.cos(a), a * 0, np.sin(a)], -1)[:, None], tone=.93); skin(n, STONE, np.stack([np.stack([x + np.cos(a) * (rr - .4), np.full(45, v), z + np.sin(a) * (rr - .4)], -1) for v in (high + .1, high + h)], 1), 2.3, out=-np.stack([np.cos(a), a * 0, np.sin(a)], -1)[:, None], tone=.6)
    f = np.linspace(0, 1, 4)[:, None]; skin(n, "slab", np.stack(np.broadcast_arrays(x + np.cos(a)[None] * f * rr, high + .18 + 0 * a[None] * f, z + np.sin(a)[None] * f * rr), -1), 1.8, out=UP, tone=.7)
    if roof:
        for k in range(m): q = at(k + .5, rr + .01, high + 1.05); o = V(np.cos((k + .5) / m * TAU), np.sin((k + .5) / m * TAU)); s = Side(V(q[0], q[2]) + V(o[1], -o[0]) * .3, V(q[0], q[2]) - V(o[1], -o[0]) * .3, o); skin(n, "dark", np.array([[s.at(.08, high + .75, .03), s.at(.08, high + 1.35, .03)], [s.at(.52, high + .75, .03), s.at(.52, high + 1.35, .03)]]), out=s.o3, tone=.1)
        roofcone(n, (x, high + h - .1, z), rr + .55, roof * R, g, max(8, int(roof * R * 1.5)), ROOF); t = high + h - .1 + roof * R; rod(n, "gold", (x, t - .3, z), (x, t + 1.5, z), .045, 6, .9); ring(n, "gold", (x, t + .25, z), [(0, -.16), (.16, 0), (0, .16)], 10, .9)
        if flag: u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-1, 1, 4), indexing="ij"); both(n, flag, np.stack([x + .05 + u * 2.3, t + 1.2 + v * .42 * (1 - u * .8) - .2 * u + .1 * np.sin(u * 7), z + .2 * np.sin(u * 6)], -1), 1, 1, .8)
    else:
        for k in range(0, m, 2): put(n, "rock", turn(block((TAU * rr / m * 1.1, .9, .46), int(g.integers(9999)), sub=2), -k / m * TAU + np.pi / 2, at(k, rr - .2, high + h + .42)), tone=g.uniform(.75, 1))
    for q in (0, np.pi / 4): solid(n, (x, (high + low) / 2, z), (R * 1.78, high - low, R * 1.78), q)
    if not skirt: return
    solid(n, (x, -1.5, z), (R * 2.1, 5., R * 2.1), .4)


def castlewall(n="castlewall"):
    for i in range(len(RING) - 1):
        a, b = V(*RING[i]), V(*RING[i + 1]); w = (b - a) / np.hypot(*(b - a)); curtain(n, a + w * (2.6 if i else -1.), b - w * (2.6 if i < len(RING) - 2 else -1.), 2600 + i * 7)
    for i, (x, z) in enumerate(RING[1:-1]): tall = i % 2 == 0; tower(n, x, z, 3.5 if tall else 3.1, 13.6 if tall else 11.4, 2700 + i, (2.5 if tall else 0.), flag="wool_red" if tall else None)
    for i, d in ((1, 6.), (5, 8.)):          # 성벽으로 오르는 돌층계
        a, b = V(*RING[i]), V(*RING[i + 1]); w = (b - a) / np.hypot(*(b - a)); o = V(w[1], -w[0]); o = -o if o @ (a + b) > 0 else o; a = a + w * d + o * 2.05; b = a + w * 15.5; L = 15.5; yaw = np.arctan2(-w[1], w[0]); m = int(HIGH / .3)
        for k in range(m): p = a + w * (k + .5) * L / m; put(n, "slab", turn(block((L / m * 1.3, .32, 1.7), k, sub=1), yaw, (p[0], (k + .5) * HIGH / m, p[1])), tone=.8); put(n, "rock", turn(block((L / m * 1.02, (k + .5) * HIGH / m + .6, 1.5), k + 50, sub=1), yaw, (p[0], ((k + .5) * HIGH / m - .7) / 2, p[1])), tone=.75) if k > 1 else None; solid(n, (p[0], (k + .9) * HIGH / m / 2 - .3, p[1]), (L / m * 1.2, (k + .9) * HIGH / m + .6, 1.7), yaw)


def castlegate(n="castlegate"):
    """문루: 두 둥근 탑 사이의 높은 무지개문, 올려 둔 쇠창살, 활짝 연 문짝. 앞은 +x"""
    g = rng(2611); cx = 46.; cz = -1.; W = 3.1; D = 4.6
    for e in (-1, 1): tower(n, cx + 1.2, cz + e * 7.0, 3.9, 15.6, 2612 + e, 2.5, flag="wool_gold"); q = RING[0] if e > 0 else RING[-1]; curtain(n, (cx, cz + e * 10.4), (q[0], q[1] + e * .4), 2615 + e) if abs(q[1] - cz) > 10.6 else None
    for xx, o in ((cx + D, 1), (cx - D, -1)):          # 앞뒤의 벽: 무지개문을 뚫는다
        z = np.linspace(-W, W, 25); lo = 4.2 + np.sqrt(np.clip((2 * W) ** 2 - (np.abs(z) + W) ** 2, 0, None)) * .82; top = 12.4; skin(n, STONE, np.stack([np.stack([np.full(25, xx), lo * (1 - f) + top * f, cz + z], -1) for f in np.linspace(0, 1, 9)], 1), 2.3, out=V(o, 0, 0), tone=.95, uv=np.stack([np.stack([z, -(lo * (1 - f) + top * f)], -1) / 2.3 for f in np.linspace(0, 1, 9)], 1))
        for e in (-1, 1): a, b = cz + e * W, cz + e * 5.; face(n, STONE, (xx, min(a, b)), (xx, max(a, b)), -4, top, (o, 0), 2.3, .95, 20 + e)
        for k in range(24): i = k / 23 * 24; zz = np.interp(i, range(25), z); yy = np.interp(i, range(25), lo); put(n, "rock", turn(block((.5, .72, .62), k, sub=2), np.pi / 2, (xx + o * .05, yy + .28, cz + zz * 1.09)), tone=g.uniform(.8, 1))
        s = Side((xx, cz + 5.) if o > 0 else (xx, cz - 5.), (xx, cz - 5.) if o > 0 else (xx, cz + 5.), (o, 0)); crown(n, s, top, g)
        for q in (-1.7, 1.7): lancets(n, s, 5 + q, 9.0, 10.6, .38, g, 1)
        put(n, "gold", turn(stone((1.5, 1.8, .3), 4, sub=3), np.pi / 2, (xx + o * .16, 8.3, cz)), tone=.8); put(n, "wool_red", turn(stone((1.2, 1.5, .36), 4, sub=3), np.pi / 2, (xx + o * .2, 8.3, cz)), tone=.8)          # 방패 문장
    z = np.linspace(-W, W, 25); lo = 4.2 + np.sqrt(np.clip((2 * W) ** 2 - (np.abs(z) + W) ** 2, 0, None)) * .82; skin(n, STONE, np.stack([np.stack([np.full(25, x), lo, cz + z], -1) for x in np.linspace(cx - D, cx + D, 9)], 0), 2.3, out=-UP, tone=.42)
    for e in (-1, 1):
        s = Side((cx - D, cz + e * W) if e < 0 else (cx + D, cz + e * W), (cx + D, cz + e * W) if e < 0 else (cx - D, cz + e * W), (0, -e)); face(n, STONE, s.a, s.b, -2, 4.4, s.out, 2.3, .6, 31 + e); lantern(n, (cx + 1.5, 3.1, cz + e * (W - .25))); solid(n, (cx, 4.5, cz + e * (W + 1.5)), (2 * D, 17, 3.))
        for i in range(8): put(n, "plank", beam((cx - D - .2 - i * .33, .1, cz + e * (W + .05)), (cx - D - .2 - i * .33, 5.6 + .9 * np.cos(i / 8 * 1.5), cz + e * (W + .05)), .32, .12, i), tone=g.uniform(.6, .9))          # 안으로 연 문짝
        for y in (1.1, 3.0, 4.9): put(n, "iron", beam((cx - D - .05, y, cz + e * (W - .03)), (cx - D - 2.6, y, cz + e * (W - .03)), .05, .16, 2), tone=.7)
        solid(n, (cx - D - 1.4, 2.5, cz + e * (W + .05)), (2.7, 6, .2)); banner(n, "wool_red" if e < 0 else "wool_gold", (cx + 5.25, 11.4, cz + e * 7.0), 1.7, 6.2, (0, 0, 1), e + 2)
    for i in range(13): zz = -W + .24 + i * (2 * W - .48) / 12; put(n, "iron", beam((cx + 2.9, 4.4 + .1 * (i % 2), cz + zz), (cx + 2.9, 8.9, cz + zz), .07, .09, i), tone=.7)
    for y in (4.9, 5.7, 6.5): put(n, "iron", beam((cx + 2.9, y, cz - W), (cx + 2.9, y, cz + W), .09, .1, 2), tone=.7)
    solid(n, (cx, 10.6, cz), (2 * D, 5.2, 2 * W)); skin(n, "slab", np.array([[(cx - D, 12.5, cz - 5), (cx - D, 12.5, cz + 5)], [(cx + D, 12.5, cz - 5), (cx + D, 12.5, cz + 5)]], float), 1.8, out=UP, tone=.8)
    x, z = np.meshgrid(np.linspace(-9, 9, 19), np.linspace(-3.6, 3.6, 9), indexing="ij"); skin(n, "cobble", np.stack([cx + x, .07 + .04 * fbm(x, z, 3, 2) - .25 * (np.abs(x) > 8.4), cz + z], -1), 1.9, out=UP, tone=.75)


def steep(n, X, Z, y, rise, at, g, surface=ROOF, over=.5):
    """가파른 맞배지붕. 마루는 x 방향"""
    at = np.array(at, float); L = np.hypot(Z, rise); rows = int(L / .55); P, D, O, T_, W_ = [], [], [], [], []
    for e in (-1, 1):
        d = V(0, rise, -e * Z) / L; o = V(0, Z, e * rise) / L; a = at + V(0, y, e * Z) - d * over
        for j in range(rows + 1): m = int(2 * X / .40); x = -X + (np.arange(m) + .5 * (j % 2)) * 2 * X / m + X / m; x = np.clip(x, -X + X / m, X - X / m); P.append(a + d * (j * (L + over) / (rows + 1)) + np.stack([x, 0 * x, 0 * x], -1) - d * g.uniform(0, .05, m)[:, None]); D.append(np.tile(d * (L + over) / (rows + 1) * 1.12, (m, 1))); O.append(np.tile(o, (m, 1))); W_.append(np.tile(V(X / m * .985, 0, 0), (m, 1))); T_.append(g.uniform(.6, 1.1, m))
        skin(n, surface, np.stack([np.stack([p - V(X, 0, 0), p + V(X, 0, 0)]) for p in (a - o * .03, a + d * (L + over) - o * .03)]), 1.3, out=o, tone=.5); skin(n, "plank", np.stack([np.stack([p - V(X, 0, 0), p + V(X, 0, 0)]) for p in (a - o * .1, a + d * (over + .6) - o * .1)]), 1.3, out=-o, tone=.35)
    slates(n, surface, *(np.concatenate(k) for k in (P, D, O, T_, W_)))
    for x in np.arange(-X, X, 1.1): put(n, "slab", turn(block((1.08, .3, .34), int(x * 9), sub=1), 0, (at[0] + x + .5, at[1] + y + rise + .18, at[2])), tone=.8)


def stepgable(n, x, Z, y, rise, o, cz, g):
    """층층이 올린 박공벽. x의 면에서 o 쪽을 본다"""
    m = 9; hh = (rise + 1.3) / m
    for k in range(m):
        w = Z * (1 - k / m) + .25
        for d in (0, 1): e = o if not d else -o; xx = x if not d else x - o * .7; a, b = (w, -w) if e > 0 else (-w, w); face(n, STONE, (xx, cz + a), (xx, cz + b), y + k * hh - .02, y + (k + 1) * hh, (e, 0), 2.3, .95, 50 + k, dark=False, rough=.03)
        for e in (-1, 1): put(n, "slab", turn(block((.95, .18, Z / m + .4), k, sub=2), 0, (x - o * .35, y + (k + 1) * hh + .05, cz + e * (w - Z / m / 2))), tone=.95); skin(n, STONE, np.array([[(x - o * .7, y + k * hh, cz + e * w), (x - o * .7, y + (k + 1) * hh, cz + e * w)], [(x, y + k * hh, cz + e * w), (x, y + (k + 1) * hh, cz + e * w)]]), 2.3, out=V(0, 0, e), tone=.85)
    t = y + m * hh; put(n, "rock", turn(block((.6, 1.2, .6), 3, sub=2), 0, (x - o * .35, t + .7, cz)), tone=1); ring(n, "gold", (x - o * .35, t + 1.6, cz), [(0, -.3), (.26, 0), (0, .5)], 10, .9)


def castlehall(n="castlehall"):
    """큰 집(문을 마주 보는 박공에 장미창)과 그 뒤에 솟은 큰 탑"""
    g = rng(2640); x0, x1, Z, top = -20., 11., 7., 11.5; cz = -1.; S_ = [Side((x0, cz + Z), (x1, cz + Z), (0, 1)), Side((x1, cz - Z), (x0, cz - Z), (0, -1)), Side((x1, cz + Z), (x1, cz - Z), (1, 0))]
    for i, s in enumerate(S_):
        face(n, STONE, s.a, s.b, -1.5, top, s.out, 2.3, .98, 60 + i, rough=.04); bar(n, s, -.1, 1.2, s.L + .1, 1.2, .2, .22, 3, .95, "rock", .06); bar(n, s, -.1, top - .15, s.L + .1, top - .15, .34, .4, 3, .92, "rock", .12); quoin(n, s, .35, -1, top, g); quoin(n, s, s.L - .35, -1, top, g)
        if i < 2:
            for k in range(5):
                q = (k + .5) * s.L / 5; lancets(n, s, q, 3.8, 7.9, .82, g, 2)
                if k: x = k * s.L / 5; yaw = np.arctan2(s.out[0], s.out[1]); [put(n, "rock", turn(block((1.0, .98, d), int(x * 7 + y), sub=1), yaw, s.at(x, y, d / 2)), tone=g.uniform(.75, .95)) for y in np.arange(-.8, 9.6, 1.0) for d in [1.5 if y < 3.4 else 1.05 if y < 7 else .6]]; put(n, "slab", turn(block((1.15, .24, 1.0), k, sub=1), yaw, s.at(x, 9.9, .3)), tone=.9); solid(n, tuple(s.at(x, 3, .6)), (1.0, 9, 1.2), yaw)
    s = S_[2]; steep(n, (x1 - x0) / 2, Z, top + .1, 9.5, ((x0 + x1) / 2 - .5, 0, cz), g); stepgable(n, x1, Z, top, 9.5, 1, cz, g)
    for q in (-3.9, 3.9): lancets(n, s, Z + q, 3.9, 7.4, .72, g, 2)
    yaw = np.pi / 2; c = None          # 장미창
    a = np.linspace(0, TAU, 33); f = np.linspace(0, 1, 3)[:, None]; skin(n, "pane", np.stack([np.stack([np.full(33, x1 + .05), 14.4 + np.sin(a) * 2.1 * k, cz - np.cos(a) * 2.1 * k], -1) for k in (0, .5, 1)]), 1., out=V(1, 0, 0), tone=.95, uv=np.stack([np.stack([np.cos(a), np.sin(a)], -1) * k * 2 for k in (0, .5, 1)]))
    for r, w in ((2.2, .34), (1.25, .15), (.45, .15)): [put(n, "rock", beam((x1 + .12, 14.4 + np.sin(p) * r, cz + np.cos(p) * r), (x1 + .12, 14.4 + np.sin(q) * r, cz + np.cos(q) * r), .24, w, 2, up=V(1, 0, 0), wear=0), tone=.97) for p, q in zip(np.linspace(0, TAU, 25)[:-1], np.linspace(0, TAU, 25)[1:])]
    for k in range(12): q = k / 12 * TAU; put(n, "rock", beam((x1 + .11, 14.4 + np.sin(q) * .45, cz + np.cos(q) * .45), (x1 + .11, 14.4 + np.sin(q) * 2.1, cz + np.cos(q) * 2.1), .2, .1, k, up=V(1, 0, 0), wear=0), tone=.95)
    lancets(n, s, Z, 17.9, 18.9, .3, g, 1, False)
    for k in range(3): r = 1.5 + k * .28; z = np.linspace(-1, 1, 15) * r; lo = 2.9 + np.sqrt(np.clip((2 * r) ** 2 - (np.abs(z) + r) ** 2, 0, None)) * .9; [put(n, "rock", beam((x1 + .55 - k * .05 * 0 - .18 * (2 - k), lo[i], cz + z[i]), (x1 + .55 - .18 * (2 - k), lo[i + 1], cz + z[i + 1]), .3, .28, i, up=V(1, 0, 0), wear=.01), tone=.9) for i in range(14)]; [put(n, "rock", log((x1 + .55 - .18 * (2 - k), 0, cz + e * r), (x1 + .55 - .18 * (2 - k), 2.95, cz + e * r), .14, k, sides=9)[0], tone=.95) for e in (-1, 1)]
    door(n, s, Z, 1.3, 3.7, g, surface="plank"); solid(n, ((x0 + x1) / 2, 8, cz), (x1 - x0, 19, 2 * Z))
    for k in range(5): put(n, "slab", turn(block((.62, .22, 6.6 - k * .3), k, sub=2), 0, (x1 + .7 + (4 - k) * .5, -.02 + k * .15, cz)), tone=.85); solid(n, (x1 + .7 + (4 - k) * .25, -.1 + k * .15, cz), (.5 * (5 - k) + .6, .3, 6.4))
    for e in (-1, 1): banner(n, "wool_red" if e < 0 else "wool_gold", (x1 + .5, 9.6, cz + e * 5.9), 1.15, 5.2, (0, 0, 1), e + 5); lantern(n, (x1 + .9, 2.9, cz + e * 2.7))
    # 큰 탑
    kx, K, tall = -27.5, 7.6, 31.
    for i, (a, b, o) in enumerate((((kx - K, cz + K), (kx + K, cz + K), (0, 1)), ((kx + K, cz - K), (kx - K, cz - K), (0, -1)), ((kx + K, cz + K), (kx + K, cz - K), (1, 0)), ((kx - K, cz - K), (kx - K, cz + K), (-1, 0)))):
        s = Side(a, b, o); face(n, STONE, a, b, -1.5, tall, o, 2.3, .97, 70 + i, rough=.05); quoin(n, s, .4, -1.3, tall - 1, g, 1.2, .7); quoin(n, s, s.L - .4, -1.3, tall - 1, g, 1.2, .7)
        for y in (6.6, 13.6, 20.6, 26.6): bar(n, s, -.12, y, s.L + .12, y, .26, .28, 3, .95, "rock", .07)
        for y, h, w, l in ((8.4, 2.0, .42, 1), (15.2, 2.8, .7, 2), (22.0, 2.6, .7, 2)): [lancets(n, s, s.L / 2 + q, y, y + h, w, g, l) for q in ((-3.6, 0, 3.6) if l == 1 else (-2.9, 2.9))]
        crown(n, s, tall, g, 1.6)
    skin(n, "slab", np.array([[(kx - K, tall + .1, cz - K), (kx - K, tall + .1, cz + K)], [(kx + K, tall + .1, cz - K), (kx + K, tall + .1, cz + K)]], float), 1.8, out=UP, tone=.7); solid(n, (kx, tall / 2 - 1, cz), (2 * K, tall + 2.5, 2 * K)); Q = 5.4
    for i, (a, b, o) in enumerate((((-Q, Q), (Q, Q), (0, 1)), ((Q, -Q), (-Q, -Q), (0, -1)))): face(n, STONE, V(*a) + [kx, cz], V(*b) + [kx, cz], tall, tall + 3.2, o, 2.3, .9, 80 + i, dark=False); s = Side(V(*a) + [kx, cz], V(*b) + [kx, cz], o); [lancets(n, s, q, tall + .9, tall + 1.9, .3, g, 1, False) for q in (2.4, 5.4, 8.4)]
    steep(n, Q, Q, tall + 3.2, 8.5, (kx, 0, cz), g); [stepgable(n, kx + o * Q, Q, tall, 11.7, o, cz, g) for o in (-1, 1)]
    for x, z, R, h, r in ((kx - K, cz + K, 1.9, tall + 3.5, 3.4), (kx - K, cz - K, 1.9, tall + 3.5, 3.4), (kx + K, cz - K, 1.9, tall + 3.5, 3.4), (kx + K + .5, cz + K + .6, 3.0, tall + 10.5, 3.6)): tower(n, x, z, R, h, int(x * z) % 97 + 2660, r, low=-3. if R > 2 else tall - 9, floors=(8.8, 14.5, 20., 26., 32.) if R > 2 else (tall - 3.,), flag="wool_red" if R > 2 else None, skirt=R > 2)
    for x, z in ((kx - K, cz + K), (kx - K, cz - K), (kx + K, cz - K)): ring(n, "rock", (x, tall - 9.6, z), [(.2, -2.2), (.9, -1.5), (1.5, -.7), (2.05, 0), (2.05, .7), (1.9, .75)], 24, .9)


def castlechapel(n="castlechapel"):
    """마당 북쪽의 예배당: 뾰족창과 가는 첨탑. 앞은 +x. 원점은 성의 원점과 같다"""
    g = rng(2690); x0, x1, Z, top, cz = -6., 12., 4.4, 7.4, -27.
    for i, s in enumerate((Side((x0, cz + Z), (x1, cz + Z), (0, 1)), Side((x1, cz - Z), (x0, cz - Z), (0, -1)), Side((x1, cz + Z), (x1, cz - Z), (1, 0)), Side((x0, cz - Z), (x0, cz + Z), (-1, 0)))):
        face(n, STONE, s.a, s.b, -1.2, top, s.out, 2.3, .98, 90 + i, rough=.04); bar(n, s, 0, top - .1, s.L, top - .1, .26, .3, 3, .92, "rock", .1); bar(n, s, 0, .9, s.L, .9, .16, .18, 3, .95, "rock", .05); quoin(n, s, .3, -1, top, g, .8); quoin(n, s, s.L - .3, -1, top, g, .8)
        if i < 2: [lancets(n, s, (k + .5) * s.L / 4, 2.3, 5.0, .58, g, 2) for k in range(4)]; [put(n, "rock", turn(block((.7, .98, d), int(x * 7 + y), sub=1), np.arctan2(s.out[0], s.out[1]), s.at(x, y, d / 2)), tone=.88) for x in np.arange(1, 4) * s.L / 4 for y in np.arange(-.8, 6, 1.) for d in [1. if y < 3 else .6]]
        if i == 2: door(n, s, Z, .9, 2.7, g, surface="painted"); lancets(n, s, Z, 4.6, 7.0, .8, g, 2)
    steep(n, (x1 - x0) / 2 - .3, Z, top, 6.2, ((x0 + x1) / 2, 0, cz), g); [stepgable(n, x, Z, top, 6.2, o, cz, g) for x, o in ((x1, 1), (x0, -1))]; solid(n, ((x0 + x1) / 2, 5, cz), (x1 - x0, 13, 2 * Z))
    t = top + 6.2; [face(n, STONE, s.a + [3, cz], s.b + [3, cz], t - 1.6, t + 3.2, s.out, 2.3, .95, 96, dark=False) or lancets(n, s, 1., t + .6, t + 1.9, .36, g, 1, False) for s in sides(1., 1.)]; roofcone(n, (3, t + 3.2, cz), 1.6, 7.4, g, 12, ROOF); rod(n, "gold", (3, t + 10.4, cz), (3, t + 11.8, cz), .04, 6, .9)


CASTLE = [castlewall, castlegate, castlehall, castlechapel]
