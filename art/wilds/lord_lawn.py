"""영주의 땅의 장소들(0.1.74): 시합장, 미로, 매 탑, 사냥터, 들장미, 백조의 집, 호박밭, 벌통, 까마귀 탑, 줄다리, 돌 기사, 별똥별. lord_places.py가 부른다. 앞은 +z"""
import os
import numpy as np
from lord_castle import *          # noqa: F403
from lord_castle import V, H, UP, TAU, put, solid, skin, beam, log, block, stone, turn, ring, rod, fbm, both, rng, cone, face, bar, door, boards, sides, Side, cut, lantern, banner, tower, lancets, STONE
from wood_wild import RAW
from war_places import heap, stump
from wind_places import crag, arc, line
import lord_town as T
OUT = os.environ.get("OUT_DIR", "/root/build") + "/wilds"


def cards(n, surface, P, O, size, g, tilt=.32, ao=None):
    """잎 무리 한 장씩. P 자리, O 바라볼 쪽. 그림 넷 가운데 하나"""
    k = len(P); O = O + g.normal(0, tilt, O.shape); O /= np.linalg.norm(O, axis=1)[:, None]; a = g.uniform(0, TAU, k); r = np.cross(O, V(0, 1, .01)); r /= np.linalg.norm(r, axis=1)[:, None]; u = np.cross(O, r); r, u = r * np.cos(a)[:, None] + u * np.sin(a)[:, None], u * np.cos(a)[:, None] - r * np.sin(a)[:, None]; s = size * g.uniform(.75, 1.2, k)[:, None] / 2
    v = np.stack([P - r * s - u * s, P + r * s - u * s, P + r * s + u * s, P - r * s + u * s], 1); q = g.integers(0, 2, (k, 2)) * .5; uv = np.stack([q + [.0, .5], q + [.5, .5], q + [.5, 0], q + [0, 0]], 1); t = np.arange(k)[:, None, None] * 4 + np.array([[(0, 1, 2), (0, 2, 3)]]); nn = np.repeat((O * .6 + UP * .55)[:, None], 4, 1); nn /= np.linalg.norm(nn, axis=-1)[..., None]
    c = np.ones((k, 4, 4)); c[..., 0] = (np.ones(k) if ao is None else ao)[:, None] * g.uniform(.8, 1.1, k)[:, None]; c[..., 1] = .35; c[..., 2] = g.uniform(.2, 1, k)[:, None]; RAW(n, surface, v.reshape(-1, 3), t.reshape(-1, 3), uv.reshape(-1, 2), nn.reshape(-1, 3), c.reshape(-1, 4))


def rosette(n, c, o, r, g, col="rosebloom"):
    """장미 한 송이"""
    o = np.array(o, float); o /= np.linalg.norm(o); a = np.cross(o, V(.3, .1, 1)); a /= np.linalg.norm(a); b = np.cross(o, a); vs, ts, sh = [], [], []
    for j, (rr, up, m) in enumerate(((1., .0, 6), (.62, .28, 5), (.3, .45, 4))):
        q = np.arange(m) / m * TAU + j; k = len(vs); vs.append(c + o * r * (up - .25)); sh.append(.45); [(vs.append(c + (a * np.cos(x) + b * np.sin(x)) * r * rr + o * r * (up + .22)), sh.append(1.)) for x in q]; ts += [(k, k + 1 + i, k + 1 + (i + 1) % m) for i in range(m)]
    v, t = np.array(vs), np.array(ts); nn = np.tile(o, (len(v), 1)); put(n, col, (v, H.fix(v, t, nn), v[:, [0, 2]] * 3, nn, np.array(sh)), tone=g.uniform(.75, 1.15))


def stat(n, name, at=(0, 0, 0), yaw=0., surface="oldrock", size=1., tone=1.):
    """돌로 굳힌 몸(lord_cast.py)"""
    d = np.load(f"{OUT}/lord_{name}.npz"); v, t, nn = d["v"].astype(float) * size, d["t"], d["n"].astype(float); a = np.abs(nn); k = a.argmax(1); uv = np.stack([np.where(k == 0, v[:, 2], v[:, 0]), np.where(k == 1, v[:, 2], v[:, 1])], -1) / .9; c, s = np.cos(yaw), np.sin(yaw); R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]); v, nn = v @ R.T + at, nn @ R.T; put(n, surface, (v, H.fix(v, t, nn), uv, nn, d["shade"]), tone=tone)


# ------------------------------------------------------------------ 마상 시합장
def tiltyard():
    """가운데의 긴 가름대와 둘레의 울타리. 길이는 x 방향"""
    n = "tiltyard"; g = rng(2801); L = 38.
    for i in range(39): x = -L + 2. * i; put(n, "timber", beam((x, -.5, 0), (x, 1.42, 0), .17, .17, i), tone=.6)
    for i in range(38):          # 두 빛깔의 널
        x = -L + 2. * i; [put(n, "door_red" if (i + k) % 2 else "painted_w", beam((x + .02, .42 + k * .36, .0), (x + 1.98, .42 + k * .36, .0), .07, .33, i * 3 + k), tone=g.uniform(.8, 1.05)) for k in range(3)]
    for a in range(0, 38, 2): x = -L + 2. * a; put(n, "timber", beam((x, 1.47, 0), (x + 4, 1.47, 0), .22, .1, a), tone=.75)
    solid(n, (0, .7, 0), (2 * L, 1.7, .25)); hx, hz = 47., 11.5; pts = []
    for s in np.arange(0, 1, 1 / 76): a = s * TAU; c, d = np.cos(a), np.sin(a); pts.append((np.sign(c) * abs(c) ** .45 * hx, np.sign(d) * abs(d) ** .45 * hz))
    for i, (p, q) in enumerate(zip(pts, pts[1:] + pts[:1])):
        p, q = V(*p), V(*q); m = (p + q) / 2; w = np.hypot(*(q - p))
        if abs(m[0]) > hx - 1.2 and abs(m[1]) < 4.5: continue          # 말이 드나드는 문
        for k in range(max(1, round(w / 2.4))): f = k / max(1, round(w / 2.4)); z = p + (q - p) * f; put(n, "driftwood", log((z[0], -.5, z[1]), (z[0], 1.25, z[1]), .07, i, sides=7)[0], tone=.7)
        for y in (.6, 1.12): put(n, "driftwood", beam((p[0], y, p[1]), (q[0], y, q[1]), .06, .14, i, up=UP), tone=g.uniform(.6, .9))
        solid(n, (m[0], .6, m[1]), (w, 1.4, .15), -np.arctan2(*(q - p)[::-1]))


def grandstand():
    """영주의 관람석: 층층 걸상과 줄무늬 차일, 문장을 건 난간. 앞은 +z"""
    n = "grandstand"; g = rng(2811); X = 11.
    for k in range(4):
        y, z = .9 + k * .62, 1.6 - k * 1.35; [put(n, "plank", beam((-X + i * 2.75, y, z + d), (-X + (i + 1) * 2.75 - .02, y, z + d), .42, .07, i * 7 + k), tone=g.uniform(.6, .9)) for i in range(8) for d in (-.5, 0, .5)]; [put(n, "timber", beam((x, -.4, z), (x, y, z), .16, .16, k), tone=.5) for x in np.linspace(-X + .1, X - .1, 7)]; face(n, "plank", (-X, z + .72), (X, z + .72), y - .6 if k else 0, y + .02, (0, 1), 1.5, .5, k, dark=False); solid(n, (0, y / 2, z - .1), (2 * X, y, 1.45))
        if abs(k - 1.5) < 2: [put(n, "timber", beam((a, y + .42, z - .25), (b, y + .42, z - .25), .36, .07, k), tone=.75) for a, b in ((-X + .3, -3.2), (3.2, X - .3))]
    for x in np.linspace(-X, X, 7): put(n, "timber", beam((x, -.4, 2.5), (x, 5.3, 2.5), .16, .16, 3), tone=.65); put(n, "timber", beam((x, -.4, -3.4), (x, 6.6, -3.4), .18, .18, 4), tone=.6); put(n, "timber", beam((x, 5.3, 2.6), (x, 6.6, -3.5), .12, .16, 5), tone=.6); put(n, "gold", stone((.16, .2, .16), 2, sub=2)[:1] and turn(stone((.16, .2, .16), 2, sub=2), 0, (x, 5.45, 2.5)), tone=.9)
    for i in range(22):          # 줄무늬 차일
        a, b = -X - .3 + i * (2 * X + .6) / 22, -X - .3 + (i + 1) * (2 * X + .6) / 22; u, w = np.meshgrid(np.linspace(a, b, 3), np.linspace(0, 1, 9), indexing="ij"); col = "wool_red" if i % 2 else "wool_white"; both(n, col, np.stack([u, 6.68 - 1.3 * w - .16 * np.sin(w * np.pi) - .05 * np.cos(u * 3.43), -3.6 + w * 6.5], -1), 1, 1, .6); w = w; both(n, col, np.stack([u, 5.36 - w * (.62 - .3 * np.abs((u - a) / (b - a) - .5)), 2.92 + .05 * np.sin(u * 2 + w * 3)], -1), 1, .95, .7)
    both(n, "wool_red", np.stack([np.stack([np.linspace(-X, X, 23), np.full(23, 6.5 - 5.2 * f), np.full(23, -3.55) + .12 * np.sin(np.linspace(0, 60, 23))], -1) for f in np.linspace(0, 1, 6)], 1), 1.3, .75, .7)
    for i in range(7): x = -9 + 3. * i; both(n, ("wool_gold", "wool_blue", "wool_red", "wool_green")[i % 4], np.stack([np.stack([x + u * (1.1 * (1 - max(0, f - .6) * 1.6)), np.full(5, 1.62 - f * 1.45), np.full(5, 2.64) + .03 * np.sin(u * 4)], -1) for u in [np.linspace(-1, 1, 5)] for f in np.linspace(0, 1, 7)]), .9, 1, .7)
    put(n, "timber", beam((-X, 1.66, 2.52), (X, 1.66, 2.52), .16, .14, 2), tone=.7); solid(n, (0, .9, 2.52), (2 * X, 1.7, .2))
    for x, s in ((-1.05, 1.), (1.05, .86)):          # 영주의 자리 둘
        y, z = 1.55, .2; put(n, "timber", turn(cut((.95, .12, .85), 3, sub=2), 0, (x, y + .5, z)), tone=.7); put(n, "rug", turn(cut((.82, .1, .74), 3, sub=2), 0, (x, y + .6, z)), tone=.9); put(n, "timber", turn(cut((.98, 1.9 * s, .12), 4, sub=2), 0, (x, y + .9 * s, z - .42)), tone=.7); put(n, "rug", turn(cut((.72, 1.2 * s, .06), 4, sub=2), 0, (x, y + 1.15 * s, z - .34)), tone=.9); [put(n, "timber", beam((x + e * .44, y, z + .3), (x + e * .44, y + .95, z + .3), .1, .1, 2), tone=.65) or put(n, "timber", beam((x + e * .44, y + .95, z - .4), (x + e * .44, y + .95, z + .38), .1, .08, 2), tone=.7) or put(n, "gold", turn(stone((.15, .15, .15), 3, sub=2), 0, (x + e * .44, y + 1.9 * s, z - .42)), tone=.9) for e in (-1, 1)]
    both(n, "rug", np.stack([np.stack([u, np.full(5, y), np.full(5, z)], -1) for u in [np.linspace(-.9, .9, 5)] for y, z in ((.92, 2.3), (.95, 1.1), (1.55, .95), (1.58, -.4))]), .8, .9)


def joustrack():
    """창을 세워 둔 걸이와 방패"""
    n = "joustrack"; g = rng(2821)
    for x in (-1.9, 1.9): put(n, "timber", beam((x, -.3, 0), (x, 1.9, 0), .13, .13, 2), tone=.6); put(n, "timber", beam((x, .05, -.6), (x, .05, .6), .14, .12, 3), tone=.55)
    for y in (.45, 1.75): put(n, "timber", beam((-1.95, y, 0), (1.95, y, 0), .1, .12, 4), tone=.65)
    for i in range(9):
        x = -1.6 + .4 * i; a, b = V(x, .02, .38), V(x + g.normal(0, .03), 3.5, -.12); d = (b - a) / np.linalg.norm(b - a); cols = (("wool_red", "wool_white"), ("wool_blue", "wool_gold"), ("wool_green", "wool_white"))[i % 3]
        for k in range(9): p, q = a + (b - a) * k / 9, a + (b - a) * (k + 1) / 9; rod(n, cols[k % 2], tuple(p), tuple(q), .034 - .0015 * k, 8, .95)
        ring(n, "iron", tuple(a + (b - a) * .24), [(.03, -.03), (.13, .0), (.04, .06)], 10, .7); put(n, "iron", log(b, b + d * .12, (.03, .04), 3, sides=7)[0], tone=.8)
    for i, c in enumerate(("wool_red", "wool_gold", "wool_blue")): x = -1.3 + i * 1.3; u, f = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(0, 1, 9), indexing="ij"); w = .32 * np.sqrt(np.clip(1 - np.clip((f - .35) / .65, 0, 1) ** 1.8, 0, 1)); both(n, c, np.stack([x + u * w, 1.35 - f * .85, .50 + .10 * (1 - u ** 2) + .1 * f], -1), .6, 1, .4)
    solid(n, (0, .9, 0), (4, 1.9, .9))


def tentstripe(n="tentstripe", dye=("wool_gold", "wool_blue")):
    """기사의 둥근 천막: 빛깔 두 가지로 이어 붙인 줄무늬"""
    g = rng(2831); R = 3.0; m = 16; out = lambda c: dye[c % 2]
    for i in range(m):
        q = np.linspace(i / m, (i + 1) / m, 4) * TAU; f = np.linspace(0, 1, 9); A, F = np.meshgrid(q, f, indexing="ij"); sc = .10 * (1 - np.cos((A * m) % TAU)) * .5; r = .06 + (R + .25) * F; both(n, out(i), np.stack([np.cos(A) * r, 5.4 - 3.0 * F ** .74 - sc * F, np.sin(A) * r], -1), 1, 1, .5); K = np.linspace(0, 1, 4); A, F = np.meshgrid(q, K, indexing="ij"); both(n, out(i + 1), np.stack([np.cos(A) * (R + .27), 2.42 - F * (.5 - .3 * np.abs(((A * m / TAU) % 1) - .5)), np.sin(A) * (R + .27)], -1), 1, 1, .6)
        if 3 <= i <= 4: continue
        K = np.linspace(0, 1, 6); A, F = np.meshgrid(np.linspace(i / m, (i + 1) / m, 7) * TAU, K, indexing="ij"); both(n, out(i), np.stack([np.cos(A) * (R + .07 * np.sin(A * 48) * F), 2.45 * (1 - F) + .02, np.sin(A) * (R + .07 * np.sin(A * 48) * F)], -1), 1, .95, .5); a = (i + .5) / m * TAU; solid(n, (np.cos(a) * R, 1.1, np.sin(a) * R), (TAU * R / m, 2.4, .2), -a + np.pi / 2)
    for e in (3, 5):          # 젖혀 묶은 문자락
        a = e / m * TAU; s = 1 if e == 3 else -1; u, f = np.meshgrid(np.linspace(0, 1, 5), np.linspace(0, 1, 7), indexing="ij"); w = .5 * (1 - .75 * np.sin(np.clip(f, 0, .6) / .6 * np.pi / 2)) + .25 * np.clip(f - .6, 0, 1); both(n, dye[0], np.stack([np.cos(a + s * u * w * .5) * (R + .05 + .1 * u), 2.4 * (1 - f), np.sin(a + s * u * w * .5) * (R + .05 + .1 * u)], -1), 1, .9, .6)
    put(n, "timber", log((0, 0, 0), (0, 6.3, 0), .07, 2, sides=8)[0], tone=.6); ring(n, "gold", (0, 5.5, 0), [(0, -.1), (.15, 0), (0, .16)], 10, .9); u, v = np.meshgrid(np.linspace(0, 1, 7), np.linspace(-1, 1, 4), indexing="ij"); both(n, "wool_red", np.stack([.05 + u * 1.3, 6.1 + v * .22 * (1 - u * .9) + .05 * np.sin(u * 7), .1 * np.sin(u * 6)], -1), 1, 1, .8)
    for i in range(12): a = (i + .25) / 12 * TAU; c, s = np.cos(a), np.sin(a); put(n, "rope", log((c * (R + .2), 2.35, s * (R + .2)), (c * (R + 1.8), .05, s * (R + 1.8)), .012, i, sides=4)[0], tone=.7)
    put(n, "plank", beam((-.5, .5, -1.9), (.9, .5, -1.9), .7, .08, 3), tone=.7); put(n, "rug", turn(cut((2.6, .04, 1.9), 3, sub=2), .1, (0, .03, -.2)), tone=.8)


def tentstripe_b(): tentstripe("tentstripe_b", ("wool_white", "wool_red"))
def tentstripe_c(): tentstripe("tentstripe_c", ("wool_white", "wool_green"))


def quintain():
    """창 연습용 허수: 도는 가로대, 한쪽은 방패, 한쪽은 모래주머니"""
    n = "quintain"; put(n, "timber", beam((0, -.5, 0), (0, 2.1, 0), .22, .22, 2), tone=.6); [put(n, "timber", beam((c * 1.1, 0, s * 1.1), (0, .9, 0), .12, .12, 3), tone=.55) for c, s in ((1, 0), (-1, 0), (0, 1), (0, -1))]; put(n, "timber", beam((-1.4, 2.16, 0), (1.5, 2.16, 0), .14, .14, 4), tone=.7); ring(n, "iron", (0, 2.1, 0), [(.14, -.05), (.18, 0), (.14, .05)], 12, .7)
    u, f = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(0, 1, 9), indexing="ij"); w = .38 * np.sqrt(np.clip(1 - np.clip((f - .35) / .65, 0, 1) ** 1.8, 0, 1)); both(n, "wool_red", np.stack([-1.4 + u * w, 2.2 - f * 1.0, .10 + .08 * (1 - u ** 2)], -1), .6, 1, .5); put(n, "rope", log((1.4, 2.1, 0), (1.4, 1.5, 0), .02, 3, sides=5)[0], tone=.7); put(n, "sack", turn(stone((.42, .6, .42), 5, sub=3), 0, (1.4, 1.2, 0)), tone=.8); solid(n, (0, 1.2, 0), (.6, 2.6, .6))


# ------------------------------------------------------------------ 미로 정원
RINGS_ = [9., 15., 21., 27., 33., 39., 45.]


def maze_plan():
    """둥근 미로. 바깥의 문(북쪽)에서 가운데까지 길은 하나. [(반지름 차례, 시작 각, 끝 각)], [(각, 안쪽 차례)]"""
    g = np.random.default_rng(23); k = [8, 8, 16, 16, 16, 24, 24][:6]; cells = {(r, i) for r in range(6) for i in range(k[r])}; near = lambda c: [(c[0], (c[1] + 1) % k[c[0]]), (c[0], (c[1] - 1) % k[c[0]])] + [(r, i) for r in (c[0] - 1, c[0] + 1) if 0 <= r < 6 for i in range(k[r]) if min(abs((i + .5) / k[r] - (c[1] + .5) / k[c[0]]), 1 - abs((i + .5) / k[r] - (c[1] + .5) / k[c[0]])) < .5 / max(k[r], k[c[0]]) - 1e-9 + .5 / k[c[0]] * (k[r] > k[c[0]])]
    seen, todo, open_ = {(0, 3)}, [(0, 3)], set()
    while todo:
        c = todo[-1]; free = [q for q in near(c) if q not in seen]
        if not free: todo.pop(); continue
        q = free[g.integers(len(free))]; seen.add(q); todo.append(q); open_ |= {(c, q), (q, c)}
    return k, open_


def hedge(n, pts, g, high=2.5, wide=.62):
    """네모지게 다듬은 산울타리 한 줄"""
    pts = np.array(pts, float); s = np.r_[0, np.cumsum(np.hypot(*np.diff(pts, axis=0).T))]; L = s[-1]; m = max(2, int(L / 1.5) + 1); t = np.linspace(0, L, m); p = np.stack([np.interp(t, s, pts[:, k]) for k in (0, 1)], -1); w = np.gradient(p, axis=0); w /= np.hypot(*w.T)[:, None]; o = np.stack([-w[:, 1], w[:, 0]], -1); prof = [(-wide, -.3), (-wide, high - .25), (-wide * .7, high), (wide * .7, high), (wide, high - .25), (wide, -.3)]
    P = np.stack([np.stack([p[:, 0] + o[:, 0] * a, np.full(m, b), p[:, 1] + o[:, 1] * a], -1) for a, b in prof], 1); v, tt, uv, nn, sh = H.cloth(P, 1.2) if hasattr(H, "cloth") else __import__("things").cloth(P, 1.2); c = np.repeat(np.stack([p[:, 0], np.full(m, high / 2), p[:, 1]], -1), 6, 0); nn = np.where(((v - c) * nn).sum(1)[:, None] < 0, -nn, nn); put(n, "hedgewall", (v, H.fix(v, tt, nn), uv, nn, np.tile([.5, .9, 1, 1, .9, .5], m)), tone=1.)
    for e in (0, -1): q = P[e]; o3 = V(*(w[e] * (1 if e else -1)))[[0, 2, 1]] if False else np.array([w[e][0] * (1 if e else -1), 0, w[e][1] * (1 if e else -1)]); tt = np.array([(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 5)]); nn = np.tile(o3, (6, 1)); put(n, "hedgewall", (q, H.fix(q, tt, nn), q[:, [0, 1]] + q[:, [2, 2]] * [1, 0], nn, np.full(6, .6)), tone=1.)
    A, O, S = [], [], []
    for e in (-1, 1):
        for y in (.5, 1.25, 2.0, 2.42): j = g.uniform(0, L, max(2, int(L / .6))) if L < 2 else (np.arange(int(L / .6)) + g.uniform(.2, .8)) * L / int(L / .6); q = np.stack([np.interp(j, t, p[:, k]) for k in (0, 1)], -1); oo = np.stack([np.interp(j, t, o[:, k]) for k in (0, 1)], -1) * e; A.append(np.stack([q[:, 0] + oo[:, 0] * (wide + .03), y + g.normal(0, .12, len(j)), q[:, 1] + oo[:, 1] * wide], -1)); O.append(np.stack([oo[:, 0], np.full(len(j), .15 + .5 * (y > 2)), oo[:, 1]], -1)); S.append(np.full(len(j), .55 + .42 * y / 2.4))
    j = np.arange(0, L, .42); q = np.stack([np.interp(j, t, p[:, k]) for k in (0, 1)], -1); A.append(np.stack([q[:, 0], np.full(len(j), high + .02), q[:, 1]], -1)); O.append(np.tile(UP * 1.5, (len(j), 1))); S.append(np.ones(len(j))); cards(n, "hedge", np.concatenate(A), np.concatenate(O), .62, g, tilt=.16, ao=np.concatenate(S))
    for a, b in zip(range(0, m - 1), range(1, m)): c = (p[a] + p[b]) / 2; d = p[b] - p[a]; solid(n, (c[0], high / 2 + .5, c[1]), (np.hypot(*d) + .1, high + 1.4, 2 * wide + .1), -np.arctan2(d[1], d[0]))


def maze():
    n = "maze"; g = rng(2841); k, open_ = maze_plan(); R = RINGS_; arc_ = lambda r, a, b: [(np.cos(q) * r, np.sin(q) * r) for q in np.linspace(a, b, max(3, int(abs(b - a) * r / 1.5) + 1))]
    for r in range(7):          # 둥근 줄: 안쪽 칸과 바깥 칸이 트였으면 비운다
        m = 48 if r else 8; shut = []
        for i in range(48):
            f = (i + .5) / 48
            if r == 0: gap = int(f * 8) == 3 and abs(f * 8 - 3.5) < .34
            elif r == 6: gap = abs(f - .75) < .5 / 48 * 2.2          # 북쪽의 문
            else: a, b = (r - 1, int(f * k[r - 1])), (r, int(f * k[r])); w = max(k[r], k[r - 1]); mid = (int(f * w) + .5) / w; gap = (a, b) in open_ and abs(f - mid) * TAU * R[r] < 2.4
            shut.append(not gap)
        if all(shut): hedge(n, arc_(R[r], 0, TAU), g); continue
        st = next(i for i in range(48) if not shut[i - 1] and shut[i]); i = 0
        while i < 48:
            if not shut[(st + i) % 48]: i += 1; continue
            j = i
            while j < 48 and shut[(st + j) % 48]: j += 1
            hedge(n, arc_(R[r], (st + i) / 48 * TAU, (st + j) / 48 * TAU), g); i = j
    for r in range(6):          # 가로막은 줄
        for i in range(k[r]):
            if ((r, i), (r, (i + 1) % k[r])) in open_: continue
            a = (i + 1) / k[r] * TAU; hedge(n, [(np.cos(a) * (R[r] + .5), np.sin(a) * (R[r] + .5)), (np.cos(a) * (R[r + 1] - .5), np.sin(a) * (R[r + 1] - .5))], g)
    # 가운데: 분수와 걸상
    a = np.linspace(0, TAU, 33)
    for rr, y0, y1 in ((2.6, -.3, .62), (2.9, -.3, .22)): ring(n, "slab", (0, 0, 0), [(rr - .38, y0), (rr + .08, y0), (rr, y1 - .06), (rr + .12, y1 - .05), (rr + .12, y1 + .04), (rr - .38, y1 + .04), (rr - .38, .1)], 32, .95)
    f = np.linspace(0, 1, 4)[:, None]; skin(n, "pool", np.stack(np.broadcast_arrays(np.cos(a)[None] * f * 2.24, .46 + 0 * f * a[None], np.sin(a)[None] * f * 2.24), -1), 1, out=UP); ring(n, "slab", (0, 0, 0), [(.5, 0), (.34, .5), (.22, 1.1), (.3, 1.35), (1.15, 1.62), (1.22, 1.74), (1.1, 1.74), (.2, 1.5), (.16, 2.1), (.28, 2.3), (.18, 2.5)], 24, 1.); stat(n, "deer", (0, 2.4, 0), .6, "slab", .62); solid(n, (0, .5, 0), (5, 1.4, 5)); solid(n, (0, .5, 0), (5, 1.4, 5), np.pi / 4)
    for i in range(6): q = i / 6 * TAU + .3; c, s = np.cos(q) * 6.3, np.sin(q) * 6.3; put(n, "slab", turn(block((1.9, .16, .55), i, sub=2), -q + np.pi / 2, (c, .5, s)), tone=.9); [put(n, "slab", turn(block((.22, .5, .5), i, sub=1), -q + np.pi / 2, (c + np.sin(q) * e * .7, .2, s - np.cos(q) * e * .7)), tone=.8) for e in (-1, 1)]; solid(n, (c, .3, s), (1.9, .6, .5), -q + np.pi / 2)
    x, z = np.meshgrid(np.linspace(-8, 8, 17), np.linspace(-8, 8, 17), indexing="ij"); rr = np.hypot(x, z); q = np.minimum(1, 8. / np.maximum(rr, .01)); skin(n, "cobble", np.stack([x * q, .05 + .02 * fbm(x, z, 3, 2), z * q], -1), 1.6, out=UP, tone=.85)
    for e in (-1, 1): hedge(n, [(e * 3.6, -45), (e * 3.6, -48.5)], g, 3.2, .8); ring(n, "slab", (e * 2.3, 0, -47.6), [(.3, 0), (.24, .2), (.2, .9), (.34, 1.05), (.44, 1.2), (.1, 1.2)], 14, .95); cards(n, "hedge", V(e * 2.3, 1.55, -47.6) + g.normal(0, .18, (14, 3)), g.normal(0, 1, (14, 3)), .8, g)


# ------------------------------------------------------------------ 매사냥 탑
def hawktower():
    """매를 기르는 둥근 탑: 꼭대기에 나무 회랑과 홰"""
    n = "hawktower"; g = rng(2861); tower(n, 0, 0, 3.4, 15.5, 2862, 0., floors=(4.6, 9., 12.4)); R, y = 5.3, 15.7
    for i in range(20): a = i / 20 * TAU; c, s = np.cos(a), np.sin(a); put(n, "timber", beam((c * 3., y, s * 3.), (c * R, y, s * R), .18, .2, i), tone=.55); put(n, "timber", beam((c * 3.45, y - 1.7, s * 3.45), (c * (R - .4), y - .05, s * (R - .4)), .15, .15, i), tone=.5); put(n, "timber", beam((c * R * .98, y, s * R * .98), (c * R * .98, y + 1.1, s * R * .98), .1, .1, i), tone=.65) if i % 2 == 0 else None
    for i in range(60): a, b = (i + .5) / 60 * TAU, 0; c, s = np.cos(a), np.sin(a); put(n, "plank", beam((c * 3.3, y + .14, s * 3.3), (c * (R + .1), y + .14, s * (R + .1)), .47, .06, i), tone=g.uniform(.6, .95))
    for h in (.6, 1.1): [put(n, "timber", beam((np.cos(p) * R * .98, y + h, np.sin(p) * R * .98), (np.cos(q) * R * .98, y + h, np.sin(q) * R * .98), .07, .09, 2), tone=.7) for p, q in zip(np.linspace(0, TAU, 21)[:-1], np.linspace(0, TAU, 21)[1:])]
    for i in range(6): a = i / 6 * TAU + .2; c, s = np.cos(a), np.sin(a); put(n, "timber", beam((c * 2.9, y, s * 2.9), (c * 2.9, y + 3.6, s * 2.9), .18, .18, i), tone=.6)
    cone(n, (0, y + 3.5, 0), 4.4, 6.2, g, rows=12, surface="shingle"); rod(n, "iron", (0, y + 9.5, 0), (0, y + 11.3, 0), .04, 6, .7); s = 1; u, v = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(0, 1, 3), indexing="ij"); both(n, "gold", np.stack([u * .75, y + 10.9 + .28 * np.abs(u) ** .6 * (1 - .4 * v) - .25 * v * (1 - np.abs(u)), .0 * u], -1), 1, 1, .8)          # 매 모양의 바람개비
    s_ = Side((1.6, 3.38), (-1.6, 3.38), (0, 1)); s_ = Side((-.8, 3.36), (.8, 3.36), (0, 1)); door(n, s_, .8, .62, 2.2, g, surface="plank")


def mews():
    """매 막사: 그늘진 지붕 밑의 홰에 앉은 매들"""
    n = "mews"; g = rng(2871); X, Z = 5.2, 2.0
    for x in np.linspace(-X + .2, X - .2, 5): put(n, "timber", beam((x, -.4, Z - .2), (x, 2.5, Z - .2), .17, .17, 2), tone=.6); put(n, "timber", beam((x, -.4, -Z + .1), (x, 3.3, -Z + .1), .17, .17, 3), tone=.55); put(n, "timber", beam((x, 2.5, Z), (x, 3.3, -Z), .14, .16, 4), tone=.55)
    face(n, "plank", (X, -Z), (-X, -Z), 0, 3.3, (0, -1), 1.5, .7, 3); face(n, "plank", (-X, -Z + .06), (X, -Z + .06), 0, 3.3, (0, 1), 1.5, .45, 4)
    for j in range(8):
        for i in range(21): z = Z + .5 - j * .62; yy = lambda q: 2.72 + (Z - q) * .2; put(n, "shingle", beam((-X - .3 + i * .53, yy(z) + .05, z), (-X - .3 + i * .53, yy(z - .75) + .02, z - .75), .56, .04, i * 9 + j), tone=g.uniform(.55, 1.05))
    for i in range(6): x = -4.2 + 1.68 * i; put(n, "timber", log((x, 0, .2), (x, 1.15, .2), .045, i, sides=8)[0], tone=.6); put(n, "timber", log((x - .34, 1.18, .2), (x + .34, 1.18, .2), .05, i, sides=9)[0], tone=.75); put(n, "rug", log((x - .22, 1.18, .2), (x + .22, 1.18, .2), .062, i, sides=9, ends=False)[0], tone=.8)
    solid(n, (0, 1.5, -Z), (2 * X, 3.4, .25)); put(n, "plank", beam((2.0, .8, -1.5), (4.8, .8, -1.5), .6, .07, 3), tone=.7); [put(n, "leather", turn(stone((.2, .12, .16), i, sub=2), i, (2.3 + i * .45, .9, -1.5)), tone=.9) for i in range(5)]


def falcon():
    """홰에 앉은 매. 원점은 발밑"""
    n = "falcon"; u, a = np.meshgrid(np.linspace(0, 1, 11), np.linspace(0, TAU, 13), indexing="ij"); r = np.interp(u, [0, .12, .35, .62, .74, .86, 1], [.02, .05, .085, .078, .052, .055, .012]); y = .02 + u * .40; lean = -.10 * (1 - u) ** 1.5 + .02 * u; skin(n, "quill", np.stack([np.cos(a) * r, y, np.sin(a) * r * 1.05 + lean], -1), .3, out=np.stack([np.cos(a), a * 0, np.sin(a)], -1), tone=.95)
    v, t = np.meshgrid(np.linspace(-.9, .9, 7), np.linspace(.15, .62, 5), indexing="ij"); rr = np.interp(t, [0, .12, .35, .62], [.02, .05, .085, .078]) + .004; skin(n, "petal", np.stack([np.sin(v) * rr, .02 + t * .40, np.cos(v) * rr * 1.05 - .10 * (1 - t) ** 1.5 + .02 * t], -1), .3, out=V(0, 0, 1), tone=.75)
    for e in (-1, 1): k, w = np.meshgrid(np.linspace(0, 1, 7), np.linspace(-1, 1, 5), indexing="ij"); both(n, "sable", np.stack([e * (.088 - .05 * k ** 2 + .006 * (1 - w ** 2)), .29 - k * .34, -.02 - .02 * k + w * .055 * (1 - k ** 2 * .8) - .10 * k], -1), .3, 1.3, 1); put(n, "gold", log((e * .03, .0, 0), (e * .035, .07, -.01), .012, 2, sides=6)[0], tone=.9); put(n, "dark", turn(stone((.02, .02, .02), 1, sub=2), 0, (e * .036, .375, .045)), tone=.1)
    k, w = np.meshgrid(np.linspace(0, 1, 4), np.linspace(-1, 1, 3), indexing="ij"); both(n, "sable", np.stack([w * .035, .06 - .22 * k, -.09 - .07 * k], -1), .3, 1.3, 1); put(n, "iron", log((0, .372, .06), (0, .35, .088), (.014, .003), 1, sides=6)[0], tone=.8)


# ------------------------------------------------------------------ 사냥터, 들장미, 연못
def hidestretch():
    n = "hidestretch"; g = rng(2881)
    for x in (-1.1, 1.1): put(n, "driftwood", log((x, -.4, 0), (x * 1.02, 2.3, -.1), .06, 2, sides=7)[0], tone=.7)
    for y in (.3, 2.15): put(n, "driftwood", log((-1.3, y, -.05), (1.3, y, -.05), .05, 3, sides=7)[0], tone=.7)
    a, r = np.meshgrid(np.linspace(0, TAU, 25), np.linspace(0, 1, 6), indexing="ij"); w = .78 + .12 * np.cos(4 * a) + .05 * np.cos(7 * a); both(n, "hide", np.stack([np.cos(a) * r * w, 1.22 + np.sin(a) * r * w * 1.02, .03 * np.sin(r * 5)], -1), .8, 1, .7); [put(n, "rope", log((np.cos(q) * .84, 1.22 + np.sin(q) * .84, 0), (np.clip(np.cos(q) * 1.6, -1.1, 1.1), np.clip(1.22 + np.sin(q) * 1.6, .3, 2.15), -.04), .008, 2, sides=4)[0], tone=.7) for q in np.arange(12) / 12 * TAU]; solid(n, (0, 1.2, 0), (2.4, 2.4, .2))


def antlerpost():
    """사냥터의 문: 사슴뿔을 얽어 올린 통나무 문"""
    n = "antlerpost"; g = rng(2891)
    for e in (-1, 1): put(n, "timber", log((e * 2.2, -.6, 0), (e * 2.15, 4.2, 0), .2, e + 3, sides=11)[0], tone=.6); solid(n, (e * 2.2, 2, 0), (.45, 4.6, .45)); put(n, "timber", beam((e * 2.2, 3.1, 0), (e * 1.3, 4.05, 0), .15, .15, 2), tone=.6)
    put(n, "timber", log((-3.0, 4.1, 0), (3.0, 4.15, 0), .19, 7, sides=11)[0], tone=.65)
    def antler(p, e, s, tilt):          # 한쪽 뿔: 밖으로 벌었다 위로 굽는 줄기에 가지 넷
        q = np.linspace(0, 1, 9); w = np.stack([e * (.10 + .62 * np.sin(q * 1.9)), .95 * q ** 1.25, -.10 * np.sin(q * 3) + .22 * q * tilt], -1) * s + p
        for a in range(8): put(n, "bone", log(w[a], w[a + 1] + (w[a + 1] - w[a]) * .1, (.042 * s * (1 - a * .09), .042 * s * (1 - (a + 1) * .09)), a, sides=7, ends=False)[0], tone=.75)
        for a, L, o in ((1, .34, .9), (3, .30, .5), (5, .36, .25), (6, .26, .1)): d = V(-e * .15, 1., .35 + o * .3); d /= np.linalg.norm(d); m = w[a] + d * L * s * .55 + V(e * .03, 0, .04) * s; put(n, "bone", log(w[a], m, (.028 * s, .020 * s), a, sides=6, ends=False)[0], tone=.8); put(n, "bone", log(m, w[a] + d * L * s + V(-e * .03, .03, 0) * s, (.020 * s, .004), a, sides=6, ends=False)[0], tone=.95)
    for i in range(5): x = -2.2 + 1.1 * i; z = 1.35 if i == 2 else g.uniform(.72, .95); [antler(V(x, 4.34, .05), e, z, .3) for e in (-1, 1)]; put(n, "bone", turn(stone((.2 * z, .22 * z, .36 * z), i, sub=3), 0, (x, 4.33, .12)), tone=.85)
    for e in (-1, 1): [antler(V(e * 2.2, 1.9 + .8 * k_, .2), f, .55, 1.) for k_ in range(2) for f in (-1, 1)]; lantern(n, (e * 1.6, 3.1, .1))


def rosebush(n="rosebush", seed=2901, R=1.25, high=1.5, white=False):
    g = rng(seed); k = int(64 * R); d = g.normal(size=(k, 3)); d[:, 1] = np.abs(d[:, 1]) * .8; d /= np.linalg.norm(d, axis=1)[:, None]; P = d * V(R, high, R) * g.uniform(.72, 1, (k, 1)); cards(n, "hedge", P + UP * .1, d, 1.0, g, ao=.5 + .5 * np.clip(P[:, 1] / high, 0, 1))
    for i in range(7): a = g.uniform(0, TAU); q = V(np.cos(a) * R * 1.15, high * g.uniform(.5, 1.15), np.sin(a) * R * 1.15); pts = arc(V(0, 0, 0), q, -.5, 6); [put(n, "mossbark", log(pts[j], pts[j + 1], .022, i, sides=5, ends=False)[0], tone=.7) for j in range(len(pts) - 1)]; rosette(n, q, UP + q * .3, .10, g)
    for i in range(int(46 * R)): d = g.normal(size=3); d[1] = abs(d[1]) * .9; d /= np.linalg.norm(d); rosette(n, d * V(R, high, R) * 1.06 + UP * .12, d + UP * .3, g.uniform(.065, .12), g, "petal" if white and i % 3 else "rosebloom")
    solid(n, (0, high * .4, 0), (R * 1.1, high * .8, R * 1.1))


def rosebush_b(): rosebush("rosebush_b", 2902, 1.9, 1.9, True)


def rosegate():
    """들장미에 덮인 옛 돌문과 허물어진 담"""
    n = "rosegate"; g = rng(2911)
    for e in (-1, 1):
        for y in np.arange(-.6, 3.0, .5): put(n, "oldrock", turn(block((1.05, .5, 1.05), int(g.integers(999)), sub=2), g.normal(0, .03), (e * 1.9, y + .25, 0)), tone=g.uniform(.7, 1))
        for i in range(8): x = e * (2.7 + i * .62); h = 2.4 - i * .26 + g.uniform(-.2, .2); [put(n, "oldrock", turn(block((.66, .42, .7), int(g.integers(999)), sub=2), g.normal(0, .06), (x, y, g.normal(0, .03))), tone=g.uniform(.6, 1)) for y in np.arange(-.3, h, .42)]
        solid(n, (e * 4.4, .7, 0), (5.2, 2.6, .8)); heap(n, e * 7.4, .6, 16, 1.6, .6, 2912 + e, .5)
    for i in range(13): a = (i + .5) / 13 * np.pi; put(n, "oldrock", turn(block((.66, .62, 1.0), i, sub=2), 0, (np.cos(a) * 1.9, 3.0 + np.sin(a) * 1.5, 0)), tone=g.uniform(.7, 1))
    A = []; [A.append(V(np.cos(a) * 2.1, 3.1 + np.sin(a) * 1.9, g.uniform(-.5, .5))) for a in g.uniform(.1, 3.05, 42)]; [A.append(V(e * g.uniform(1.7, 2.5), g.uniform(.3, 3.2), g.choice([-.6, .6]))) for e in (-1, 1) for _ in range(22)]; [A.append(V(e * x, max(.3, 2.3 - (x - 2.6) * .42) * g.uniform(.5, 1.05), g.choice([-.45, .45]))) for e in (-1, 1) for x in g.uniform(2.6, 7, 34)]; A = np.array(A); O = np.stack([A[:, 0] * .1, np.full(len(A), .5), np.sign(A[:, 2])], -1); cards(n, "hedge", A, O, 1.0, g, ao=np.full(len(A), .85)); [rosette(n, p + V(0, .1, .32 * np.sign(p[2])) + g.normal(0, .18, 3) * [1, 1, .2], V(0, .4, np.sign(p[2])), g.uniform(.07, .13), g) for p in A for _ in range(2)]
    line(n, "mossbark", [(-2.1, 0, .6), (-2.2, 1.5, .62), (-1.9, 3, .6), (-.8, 4.5, .5), (.6, 4.7, .5)], .05, 6, .7)


def stoneman(): n = "stoneman"; stat(n, "man"); put(n, "oldrock", turn(stone((1.1, .22, .95), 3, sub=3), 0, (0, -.03, 0)), tone=.8); solid(n, (0, .9, 0), (.6, 1.9, .6))


def stonedeer(): n = "stonedeer"; stat(n, "deer"); solid(n, (0, .7, .2), (.5, 1.5, 1.7)); put(n, "oldrock", turn(stone((.9, .2, 1.5), 4, sub=3), 0, (0, -.04, .1)), tone=.8)


def swanhouse():
    """연못 위의 하얀 백조집"""
    n = "swanhouse"; g = rng(2921); X, Z = 1.5, 1.2
    for i in range(12): put(n, "driftwood", beam((-2.4, .12, -1.9 + i * .34), (2.4, .12, -1.9 + i * .34), .32, .09, i), tone=g.uniform(.6, .95))
    for x in (-2.0, 2.0): [put(n, "driftwood", log((x, -3.2, z), (x, .6, z), .10, 3, sides=8)[0], tone=.55) for z in (-1.6, 1.6)]
    for i, s in enumerate(sides(X, Z)): face(n, "whitewash", s.a, s.b, .15, 1.6, s.out, 1.5, .95, i, cut=[(s.L / 2 - .42, s.L / 2 + .42, .15, 1.15)] if i == 0 else ()); i == 0 and skin(n, "dark", np.array([[s.at(s.L / 2 - .45, .15, -.3), s.at(s.L / 2 - .45, 1.2, -.3)], [s.at(s.L / 2 + .45, .15, -.3), s.at(s.L / 2 + .45, 1.2, -.3)]]), out=s.o3, tone=.1); [bar(n, s, q, .15, q, 1.6, .12, .08, 3) for q in (.05, s.L - .05)]
    boards(n, X, Z, 1.6, 2.7, g, over=.35, gable=.3, surface="shingle"); [skin(n, "whitewash", np.array([[(e * X, 1.55, -Z), (e * X, 2.65, 0)], [(e * X, 1.55, Z), (e * X, 2.65, 0)]]), 1.5, out=V(e, 0, 0), tone=.9) for e in (-1, 1)]; solid(n, (0, 1, 0), (2 * X, 2, 2 * Z)); solid(n, (0, .05, 0), (4.8, .25, 3.9))


# ------------------------------------------------------------------ 호박밭, 벌, 까마귀
def swan():
    """물에 뜬 백조. 원점은 물 높이의 몸 가운데, 앞은 +z"""
    from scipy.interpolate import CubicSpline
    n = "swan"; K = np.array([(-.80, .33, .008, .03), (-.66, .27, .05, .10), (-.45, .17, .15, .20), (-.15, .12, .21, .265), (.15, .13, .20, .25), (.38, .22, .15, .17), (.47, .36, .088, .095), (.44, .54, .057, .057), (.37, .72, .046, .046), (.37, .90, .041, .041), (.45, 1.02, .042, .040), (.55, 1.03, .054, .046), (.64, .99, .040, .034), (.69, .965, .022, .024)])
    q = np.r_[0, np.cumsum(np.hypot(*np.diff(K[:, :2], axis=0).T))]; t = np.linspace(0, q[-1], 64); f = CubicSpline(q, K)(t); d = np.gradient(f[:, :2], axis=0); d /= np.hypot(*d.T)[:, None]; a = np.linspace(0, TAU, 21)[None]; up = np.stack([-d[:, 1], d[:, 0]], -1); c, s_ = np.cos(a), np.sin(a); ry, rx = np.maximum(f[:, 2:3], .004), np.maximum(f[:, 3:4], .004); P = np.stack([c * rx, f[:, 1:2] + s_ * ry * up[:, 1:], f[:, :1] + s_ * ry * up[:, :1]], -1); O = np.stack([c + 0 * ry, s_ * up[:, 1:], s_ * up[:, :1]], -1); skin(n, "swandown", P, .35, out=O, tone=np.clip(.86 + .14 * O[..., 1], .6, 1).ravel())
    for e in (-1, 1):          # 등 위로 살짝 부푼 날개: 깃 세 층
        for k, (z0, z1, lift, w) in enumerate([(.30, -.64, .0, .30), (.30, -.38, .016, .24), (.28, -.10, .03, .18)]):
            u, v = np.meshgrid(np.linspace(0, .9, 37), np.linspace(0, 1, 17), indexing="ij"); z = z0 + (z1 - z0) * u; rx_ = np.interp(z, K[:7, 0], K[:7, 3]); ry_ = np.interp(z, K[:7, 0], K[:7, 2]); cy = np.interp(z, K[:7, 0], K[:7, 1]); wide = np.sin(np.clip(u * 1.08 + .10, 0, 1) ** .7 * np.pi) ** .5; an = .28 + (1 - v) * wide * 1.20; r = 1.13 + lift * 3 + .05 * np.sin(v * np.pi) + .035 * np.abs(np.sin(v * np.pi * (4 - k) + u * 2)) + .10 * u ** 2; P = np.stack([e * np.cos(an) * rx_ * r, cy + np.sin(an) * ry_ * r + .05 * u * (1 + k * .2), z], -1); both(n, "swandown", P, .35, 1.0 - .05 * k, .95)
    put(n, "swanbill", log((0, .985, .66), (0, .945, .80), (.026, .012), 1, sides=8)[0], tone=1.); put(n, "dark", turn(stone((.045, .035, .03), 1, sub=2), 0, (0, 1.005, .672)), tone=.1)
    for e in (-1, 1): put(n, "dark", turn(stone((.016, .016, .016), 1, sub=1), 0, (e * .036, 1.03, .615)), tone=.1)


def pumpkins(n="pumpkins", seed=2931, k=13):
    """호박 한 이랑: 덩굴과 넓은 잎, 골이 진 호박"""
    g = rng(seed)
    for i in range(k):
        x, z = g.uniform(-3.4, 3.4), g.uniform(-2.2, 2.2); r = g.uniform(.2, .48); u, a = np.meshgrid(np.linspace(0, np.pi, 9), np.linspace(0, TAU, 33), indexing="ij"); rb = r * np.sin(u) ** .8 * (1 - .15 * np.abs(np.cos(a * 5)) ** 5); y = r * .78 * (1 - np.cos(u) * (1 - .18 * np.exp(-(u / .4) ** 2))) * .92; skin(n, "pumpkin", np.stack([x + np.cos(a) * rb, 1.5 * r - y * 1.0 - .02, z + np.sin(a) * rb], -1), .6, out=np.stack([np.cos(a) * np.sin(u), np.cos(u), np.sin(a) * np.sin(u)], -1), tone=g.uniform(.7, 1.15), ao=.55 + .45 * (.5 + .5 * np.cos(u)) * (1 - .62 * np.abs(np.cos(a * 5)) ** 5)); put(n, "mossbark", log((x, r * 1.2, z), (x + .05, r * 1.2 + .14, z + .03), (.035, .025), i, sides=6)[0], tone=.8); r > .36 and solid(n, (x, r * .5, z), (r * 1.3, r, r * 1.3))
    for i in range(9):          # 땅을 기는 덩굴
        a = g.uniform(0, TAU); p = np.cumsum(np.vstack([[g.uniform(-3, 3), g.uniform(-2, 2)], [(np.cos(a + .5 * np.sin(j * 1.1 + i)) * .5, np.sin(a + .5 * np.sin(j * 1.1 + i)) * .5) for j in range(7)]]), 0); line(n, "leafy", [(q[0], .035 + .03 * (j % 2), q[1]) for j, q in enumerate(p)], .017, 3, .8)
    for i in range(120):
        x, z = g.uniform(-4, 4), g.uniform(-2.8, 2.8); h, s = g.uniform(.07, .24), g.uniform(.15, .31); b = np.linspace(0, TAU, 9)[:-1]; rr = s * (1 + .16 * np.cos(b * 5)); t_ = g.normal(0, .16, 2); v = np.vstack([V(x, h, z), np.stack([x + np.cos(b) * rr, h + .05 + np.cos(b) * rr * t_[0] + np.sin(b) * rr * t_[1], z + np.sin(b) * rr], -1)]); t = np.array([(0, 1 + j, 1 + (j + 1) % 8) for j in range(8)]); nn = np.tile(UP, (9, 1)); put(n, "leafy", (v, H.fix(v, t, nn), v[:, [0, 2]] * 2, nn, np.r_[.6, np.ones(8)]), tone=g.uniform(.9, 1.7)); rod(n, "leafy", (x, -.02, z), (x, h, z), .008, 3, .8, far=False)


def pumpkins_b(): pumpkins("pumpkins_b", 2932, 9)


def scareking():
    """호박 머리를 얹은 키 큰 허수아비"""
    n = "scareking"; g = rng(2941); put(n, "driftwood", log((0, -.5, 0), (.05, 2.5, 0), .05, 1, sides=8)[0], tone=.7); put(n, "driftwood", log((-1.1, 1.95, .02), (1.1, 2.05, .02), .038, 2, sides=7)[0], tone=.7); u, a = np.meshgrid(np.linspace(0, 1, 13), np.linspace(0, TAU, 25), indexing="ij"); hem = 1 - .18 * (np.sin(a * 7) > .2) * (u > .9)
    both(n, "sable", np.stack([np.cos(a) * (.16 + .30 * u + .04 * np.sin(a * 6) * u), 2.05 - u * 1.55 * hem, np.sin(a) * (.12 + .26 * u + .04 * np.cos(a * 5) * u)], -1), .9, 1.5, .8)
    for e in (-1, 1): k, b = np.meshgrid(np.linspace(0, 1, 7), np.linspace(0, TAU, 11), indexing="ij"); both(n, "sable", np.stack([e * (.1 + k * .85), 2.0 - .1 * k + np.cos(b) * (.08 + .1 * k) - .12 * k * (np.cos(b) < 0), np.sin(b) * (.08 + .06 * k)], -1), .8, 1.5, .8); [put(n, "straw", log((e * .9, 1.98, .02), (e * (1.15 + .02 * i), 1.8 + .06 * i, .06 * (i - 3)), .010, i, sides=4)[0], tone=.9) for i in range(7)]
    r = .30; u, a = np.meshgrid(np.linspace(0, np.pi, 11), np.linspace(0, TAU, 41), indexing="ij"); rb = r * np.sin(u) ** .8 * (1 - .15 * np.abs(np.cos(a * 5)) ** 5); skin(n, "pumpkin", np.stack([.04 + np.cos(a) * rb, 2.66 + np.cos(u) * r * .84, np.sin(a) * rb], -1), .6, out=np.stack([np.cos(a) * np.sin(u), np.cos(u), np.sin(a) * np.sin(u)], -1), tone=.95)
    for q, y, w, h in ((-.34, 2.74, .085, .075), (.34, 2.74, .085, .075), (0, 2.64, .04, .05)): c = np.stack([.04 + np.sin(q + np.array([-1, 1, 0]) * w / r) * (r + .012), y + np.array([-h, -h, h]) * .8, np.cos(q + np.array([-1, 1, 0]) * w / r) * (r + .012)], -1); t = np.array([(0, 1, 2)]); nn = np.tile(V(np.sin(q), 0, np.cos(q)), (3, 1)); put(n, "dark", (c, H.fix(c, t, nn), c[:, :2], nn, np.ones(3)), tone=.1)
    m = np.linspace(-.72, .72, 13); up = 2.52 + .05 * np.abs(m) + .03 * (np.arange(13) % 2); lo = up - .07 - .02 * (np.arange(13) % 2); skin(n, "dark", np.stack([np.stack([.04 + np.sin(m) * (r + .004), y, np.cos(m) * (r + .004)], -1) for y in (lo, up)], 1), out=V(0, 0, 1), tone=.1)
    b, k = np.meshgrid(np.linspace(0, TAU, 21), np.linspace(0, 1, 6), indexing="ij"); both(n, "sack", np.stack([.04 + np.cos(b) * (.02 + .44 * k ** 2 + .1 * k), 3.35 - .46 * np.minimum(k * 1.3, 1) + .03 * np.sin(b * 3) * k, np.sin(b) * (.02 + .44 * k ** 2 + .1 * k)], -1), .6, .6, .5); solid(n, (0, 1.3, 0), (.5, 2.8, .5))


def skeprow():
    """짚으로 엮은 벌통을 얹은 선반과 지붕"""
    n = "skeprow"; g = rng(2951); X = 2.8
    for x in (-X, 0, X): put(n, "timber", beam((x, -.4, -.35), (x, 2.5, -.35), .13, .13, 2), tone=.6); put(n, "timber", beam((x, -.4, .4), (x, 2.1, .4), .12, .12, 3), tone=.6)
    for y in (.55, 1.45): [put(n, "plank", beam((-X - .1, y, z), (X + .1, y, z), .36, .06, int(y * 9)), tone=.7) for z in (-.2, .2)]
    for j in range(4): [put(n, "shingle", beam((-X - .2 + i * .5, 2.2 - .0 + (.55 - z) * .32 + .05, z), (-X - .2 + i * .5, 2.2 + (.55 - z + .45) * .32, z - .45), .48, .04, i + j * 20), tone=g.uniform(.5, 1)) for i in range(13) for z in [.7 - j * .36]]
    for y in (.58, 1.48):
        for i in range(4):
            x = -2.1 + 1.4 * i
            for k in range(8): r = .27 * np.sqrt(max(0, 1 - (k / 8.4) ** 2.4)); ring(n, "straw", (x, y + .03 + k * .066, 0), [(r, -.035), (r + .03, 0), (r, .035)], 14, g.uniform(.75, 1.1))
            put(n, "straw", turn(stone((.26, .12, .26), 2, sub=3), 0, (x, y + .54, 0)), tone=.9)
            put(n, "dark", turn(stone((.1, .07, .04), 2, sub=2), 0, (x, y + .07, .29)), tone=.1)
    solid(n, (0, 1.1, 0), (2 * X, 2.3, .9))


def crowtower():
    """허물어진 망루. 위가 부러지고 마른 나무가 벽을 뚫고 자랐다"""
    n = "crowtower"; g = rng(2961); stump(n, 0, 0, 4.0, 15.5, 7.5, 2962, .6); heap(n, 5.5, 4.0, 60, 5., 1.1, 2963, 1.6)
    def limb(p, d, L, r, k):
        for i in range(4): d = d + g.normal(0, .16, 3) + UP * .06; d /= np.linalg.norm(d); q = p + d * L / 4; put(n, "deadwood", log(p, q + d * .05, (r, r * .82), i + k * 5, sides=max(5, 10 - 2 * k), ends=False)[0], tone=.6); p, r = q, r * .82
        if k < 3: [limb(p, d * .6 + g.normal(0, .6, 3) + UP * .2, L * .68, r * .7, k + 1) for _ in range(3)]
    limb(V(-1.2, 0, -.8), V(.1, 1, .05), 9., .42, 0)
    for y in (5.2, 9.6): [put(n, "timber", beam((-3.4, y, z), (1.5 - y * .1, y, z), .26, .3, int(z * 3 + 9)), tone=.35) for z in (-2, -1, 0, 1)]


# ------------------------------------------------------------------ 줄다리
def ropespan():
    """깊은 골짜기에 건 긴 줄다리. 원점은 가운데, z를 따라 간다(자리와 방향은 lord_town). 양 끝의 높이가 다르다"""
    n = "ropespan"; g = rng(2971); L = T.SPAN / 2; up = T.RISE / 2; deep = 4.2; y = lambda s: up * s / L - deep * (1 - (s / L) ** 2); m = int(2 * L / .34)
    for i in range(m):
        s = -L + (i + .5) * .34
        if i in (61, 62, 118, 171, 172, 209): continue
        w = .92 + g.uniform(-.06, .07); t = g.normal(0, .03); put(n, "driftwood", beam((-w, y(s) + t * .4, s), (w, y(s) - t * .4, s + t), .28, .055, i, up=UP), tone=g.uniform(.45, 1))
    for e in (-1, 1):
        for h, x, r in ((-.07, .8, .05), (1.12, 1.1, .055), (.55, .98, .026)): q = np.linspace(-L, L, 46); line(n, "rope", [(e * x, y(s) + h, s) for s in q], r, 6 if r > .03 else 4, .75)
        for s in np.arange(-L + .5, L, 1.0): put(n, "rope", log((e * .84, y(s) - .06, s), (e * 1.1, y(s) + 1.13, s), .015, 2, sides=4, ends=False)[0], tone=.7)
        for s0 in (-1, 1):
            z, b = s0 * (L + .3), s0 * up; put(n, "timber", log((e * 1.3, b - 3, z), (e * 1.25, b + 2.7, z), .22, 3, sides=11)[0], tone=.55); solid(n, (e * 1.3, b, z), (.5, 5.4, .5)); put(n, "rope", log((e * 1.25, b + 1.4, z), (e * 2.1, b - .15, z + s0 * 5), .05, 3, sides=6, ends=False)[0], tone=.7); put(n, "cliff", turn(stone((1.5, 1.0, 1.2), int(5 + e), sub=3), e, (e * 2.2, b + .1, z + s0 * 5.3)), tone=.8)
    for s0 in (-1, 1):
        z, b = s0 * (L + .3), s0 * up; put(n, "timber", log((-1.6, b + 2.55, z), (1.6, b + 2.55, z), .15, 5, sides=9)[0], tone=.55); put(n, "slab", turn(block((3.2, .6, 1.8), 7, sub=3), 0, (0, b - .3, z + s0 * .7)), tone=.8); solid(n, (0, b - .3, z + s0 * .7), (3.2, .62, 1.9)); lantern(n, (1.0, b + 2.0, z))
        for k, c in enumerate(("wool_red", "canvas", "wool_gold")): u, w = np.meshgrid(np.linspace(0, 1, 7), np.linspace(-.13, .13, 3), indexing="ij"); both(n, c, np.stack([-.9 + k * .55 + w, b + 2.4 - u * .85, z + .07 * np.sin(u * 5 + k)], -1), .5, .9, .7)
    k = 36
    for i in range(k):
        a, b = -L + i * 2 * L / k, -L + (i + 1) * 2 * L / k; v = np.array([(-1.02, y(a) + .03, a - .02), (-1.02, y(b) + .03, b + .02), (1.02, y(b) + .03, b + .02), (1.02, y(a) + .03, a - .02)]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4))); [solid(n, (e * 1.12, (y(a) + y(b)) / 2 + .6, (a + b) / 2), (.1, 1.5, b - a + .1)) for e in (-1, 1)]


# ------------------------------------------------------------------ 돌 기사, 별똥별
def greathelm(n, c, lean, kind, s="oldrock", tone=1.):
    """돌로 깎은 투구. c는 목의 자리"""
    a = np.linspace(0, TAU, 25); prof = [(.085, -.04), (.135, .0), (.142, .12), (.138, .20), (.125, .27), (.075, .315), (.0, .33)]; P = np.stack([np.stack([np.cos(a) * r, np.full(25, y), np.sin(a) * r * 1.16], -1) for r, y in prof], 1); w = np.clip(np.sin(a), 0, 1)[:, None] ** 3; P[..., 2] += .03 * w; R = np.array([[1, 0, 0], [0, np.cos(lean), -np.sin(lean)], [0, np.sin(lean), np.cos(lean)]]); P = P @ R.T + c; skin(n, s, P, .6, out=P - (np.array(c) + UP * .12), tone=tone); at = lambda q: np.array(q) @ R.T + c
    for x0, x1, y0, y1 in ((-.10, -.014, .165, .183), (.014, .10, .165, .183)): q = np.linspace(x0, x1, 4); skin(n, "dark", np.stack([at(np.stack([q, np.full(4, y), np.sqrt(np.clip(1 - (q / .142) ** 2, 0, 1)) * .165 + .040], -1)) for y in (y0, y1)], 1), out=at((0, .1, 1)) - np.array(c), tone=.1)
    put(n, s, beam(at((0, .02, .200)), at((0, .29, .182)), .035, .03, 2, up=at((0, .1, 1)) - np.array(c)), tone=tone)
    if kind == 1: [put(n, s, log(at((e * .12, .24, 0)), at((e * .24, .36, 0)), (.03, .022), 2, sides=7)[0], tone=tone) or put(n, s, log(at((e * .24, .36, 0)), at((e * .25, .50, .02)), (.022, .006), 2, sides=7)[0], tone=tone) for e in (-1, 1)]
    if kind == 2: u, v = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(0, 1, 4), indexing="ij"); both(n, s, at(np.stack([0 * u, .29 + .13 * v * (1 - u ** 2 * .5) - .06 * np.abs(u), u * (.15 + .03 * v)], -1)), .5, tone, 1)


def statue(n, pose, kind, broke=False):
    g = rng(sum(map(ord, n))); S = 1.38; h = 1.15
    for k, (w, y, hh) in enumerate(((1.75, -.15, .6), (1.45, .4, .5), (1.3, .9, .5), (1.5, 1.12, .16))): put(n, "oldrock", turn(block((w, hh, w), k + len(n), sub=3), 0, (0, y, 0)), tone=g.uniform(.75, .95))
    stat(n, pose, (0, 1.18, 0), 0, "oldrock", S, 1.); solid(n, (0, 1.4, 0), (1.3, 3.6, 1.3)); top = dict(guard=(0, 1.50, .02), salute=(0, 1.50, .02), kneel=(0, 1.27, .10))[pose]
    if not broke: greathelm(n, tuple(np.array(top) * S + UP * 1.18), .10 if pose != "kneel" else .42, kind)
    else: greathelm(n, (1.05, .12, .8), 1.3, kind)          # 머리가 떨어졌다
    def sword(p, q, w=.085): p, q = np.array(p), np.array(q); d = (q - p) / np.linalg.norm(q - p); c = p + (q - p) * .22; s = np.cross(d, V(0, .2, 1)); s /= np.linalg.norm(s); put(n, "oldrock", beam(c, q, w * 1.4, .035, 3, up=np.cross(d, s)), tone=.95); put(n, "oldrock", beam(c - s * .30, c + s * .30, .07, .06, 2, up=np.cross(d, s)), tone=.9); put(n, "oldrock", log(p, c, .03, 2, sides=7)[0], tone=.9); put(n, "oldrock", turn(stone((.1, .1, .1), 2, sub=2), 0, tuple(p)), tone=.9)
    y = 1.18
    if pose == "guard": sword((0, y + 1.16 * S + .12, .36 * S), (0, y + .02, .40 * S))
    if pose == "kneel": sword((0, y + 1.12 * S, .44 * S), (0, y + .0, .52 * S))
    if pose == "salute": sword((-.27 * S, y + 1.20 * S, .30 * S), (-.33 * S, y + 2.20 * S, .20 * S)); u, f = np.meshgrid(np.linspace(-1, 1, 11), np.linspace(0, 1, 11), indexing="ij"); w = .36 * np.sqrt(np.clip(1 - np.clip((f - .35) / .65, 0, 1) ** 1.8, 0, 1)); both(n, "oldrock", np.stack([.27 * S + u * w, y + 1.0 * S - f * 1.15, .40 * S + .09 * (1 - u ** 2)], -1), .7, .95, .8)
    for i in range(9): a = g.uniform(0, TAU); put(n, "mossy", turn(stone((g.uniform(.1, .3), .05, g.uniform(.1, .25)), i, sub=2), a, (np.cos(a) * .6, 1.2, np.sin(a) * .6)), tone=.9)


def knight_a(): statue("knight_a", "guard", 0)
def knight_b(): statue("knight_b", "salute", 2)
def knight_c(): statue("knight_c", "kneel", 1)
def knight_d(): statue("knight_d", "guard", 1, True)


def plinth():
    """기사가 걸어 내려간 빈 받침돌. 발자국만 남았다"""
    n = "plinth"; [put(n, "oldrock", turn(block((w, hh, w), k + 3, sub=3), .04, (0, y, 0)), tone=.85) for k, (w, y, hh) in enumerate(((1.75, -.15, .6), (1.45, .4, .5), (1.3, .9, .5), (1.5, 1.12, .16)))]; solid(n, (0, .5, 0), (1.5, 1.5, 1.5)); [put(n, "dark", turn(stone((.14, .03, .3), 2, sub=2), e * .1, (e * .2, 1.2, .05)), tone=.25) for e in (-1, 1)]


def starstone():
    """구덩이 한가운데 박힌 별똥별: 검게 녹은 돌의 틈에서 푸른빛이 난다"""
    n = "starstone"; g = rng(2991)
    for i, (s, p, q) in enumerate((((4.6, 5.0, 4.0), (0, .9, 0), .3), ((2.8, 3.0, 2.6), (2.3, .3, 1.2), 1.1), ((2.2, 2.2, 2.0), (-2.2, .1, 1.3), 2.), ((1.8, 1.6, 1.8), (.4, .0, 2.7), .5))): put(n, "starstone", crag(s, 2992 + i, q, p), tone=g.uniform(.8, 1.1)); solid(n, p, [k * .8 for k in s], q)
    for i in range(30):          # 틈에서 자란 푸른 결정: 무리 지어 밖으로 뻗는다
        c = i // 5; a = c / 6 * TAU + .5 + g.normal(0, .22); el = (.35, 1.1, .6, 1.3, .25, .8)[c] + g.normal(0, .16); d = V(np.cos(a) * np.cos(el), np.sin(el), np.sin(a) * np.cos(el)); p = V(0, .7, 0) + d * V(2.1, 2.2, 1.8) * .78; L = g.uniform(.9, 2.3) * (1 if i % 5 == 0 else .6); w = L * .12; q = p + d * L * .74; put(n, "glint", log(p, q, (w * .8, w), i, sides=6, ends=False)[0], tone=.9); put(n, "glint", log(q, p + d * L, (w, .004), i, sides=6, ends=False)[0], tone=1.1)
    for i in range(40): a = g.uniform(0, TAU); r = g.uniform(3, 15); s = g.uniform(.15, .8) * (1 - r / 26); put(n, "starstone", turn(stone((s * 1.3, s, s), i % 9, sub=2), i, (np.cos(a) * r, .1 + max(0, (r - 8) * .12), np.sin(a) * r)), tone=.9)
    for i in range(7): a = i / 7 * TAU + g.uniform(-.3, .3); line(n, "glint", [(np.cos(a + .08 * np.sin(k * 2.2 + i)) * r, .06 + max(0, (r - 8) * .12), np.sin(a + .08 * np.sin(k * 2.2 + i)) * r) for k, r in enumerate(np.linspace(2.6, g.uniform(6, 11), 7))], .035, 4, .8)
    for k, l in H.S.items():          # 사람 키의 두 배가 넘게
        if k[0] == n: [np.multiply(q[0], 1.75, out=q[0]) for q in l]


def scorch():
    """별똥별의 열에 녹아 유리가 된 검은 바닥. 밖으로 튄 줄기가 별 모양"""
    n = "scorch"; A = V(T.STAR[0], T.G["H"](*np.array(T.STAR)[:, None])[0], T.STAR[1]); a, r = np.meshgrid(np.linspace(0, TAU, 97), np.linspace(0, 1, 15), indexing="ij"); R = 17. + 11. * np.abs(np.sin(a * 4.5 + .6 * np.sin(a * 2))) ** 5 + 1.5 * np.sin(a * 3 + 1); x, z = A[0] + np.cos(a) * r * R, A[2] + np.sin(a) * r * R; f = fbm(x * .6, z * .6, 2995, 4); skin(n, "starstone", np.stack([x, T.G["H"](x, z) + .05 + .22 * np.clip(f, -.2, 1) * (1 - r) - .24 * np.clip((r - .72) / .28, 0, 1) ** 1.3 - .10 * r * np.clip(-f * 3, 0, 1), z], -1) - A, 1.6, out=UP, tone=.75)


def knightyard():
    """돌 기사들이 선 옛 마당: 어긋난 판돌, 허물어진 담, 동쪽과 서쪽의 무지개문"""
    n = "knightyard"; g = rng(2971); A = V(T.YARD[0], T.h(*T.YARD), T.YARD[1]); hh = lambda x, z: T.G["H"](np.array([x + A[0]]), np.array([z + A[2]]))[0] - A[1]
    for i, x in enumerate(np.arange(-20.4, 20.5, 1.7)):
        for j, z in enumerate(np.arange(-14.45, 14.5, 1.7)):
            o = .85 * (i % 2); q = max(abs(x) / 21, abs(z + o * .5) / 15)
            if g.random() < .05 + .55 * max(0, q - .55) / .45: continue
            put(n, "oldrock", turn(block((1.62, .26, 1.62), int(g.integers(9999)), sub=2), g.normal(0, .025), (x, hh(x, z + o) - .05 + g.normal(0, .025), z + o)), tone=g.uniform(.55, .95))
    for e in (-1, 1):          # 긴 쪽의 담: 군데군데 허물어졌다
        for k, x in enumerate(np.arange(-20, 20.1, 1.15)):
            top = 2.3 * np.clip(.35 + .75 * np.sin(x * .33 + e * 1.3) + .3 * np.sin(x * 1.1), .0, 1); base = hh(x, e * 16)
            for y in np.arange(-.4, top, .52): put(n, "oldrock", turn(block((1.2, .53, .8), int(g.integers(9999)), sub=2), g.normal(0, .03), (x + .5 * (int(y * 2) % 2), base + y + .2, e * 16 + g.normal(0, .03))), tone=g.uniform(.6, 1))
            if top > .7: solid(n, (x, base + top / 2, e * 16), (1.2, top + .5, .8))
            elif k % 3 == 0: heap(n, x, e * 15.4, 7, 1.3, .5, 2972 + k, .3, base)
        X = e * 22.5; b = hh(X, 0)          # 짧은 쪽의 문
        for s_ in (-1, 1):
            for y in np.arange(-.6, 3.4, .5): put(n, "oldrock", turn(block((1.1, .5, 1.1), int(g.integers(999)), sub=2), g.normal(0, .03), (X, b + y + .25, s_ * 2.3)), tone=g.uniform(.65, 1))
            solid(n, (X, b + 1.6, s_ * 2.3), (1.1, 4.4, 1.1))
            for k in range(7): H_ = 2.6 - .33 * k + g.uniform(-.2, .2); [put(n, "oldrock", turn(block((.8, .53, 1.25), int(g.integers(999)), sub=2), g.normal(0, .04), (X, b + y + .2, s_ * (3.5 + k * 1.15))), tone=g.uniform(.6, 1)) for y in np.arange(-.4, H_, .52)]; solid(n, (X, b + H_ / 2, s_ * (3.5 + k * 1.15)), (.8, H_ + .4, 1.2))
        for i in range(14): a = (i + .5) / 14 * np.pi; (e > 0 or i < 5 or i > 11) and put(n, "oldrock", turn(block((.95, .66, .74), i, sub=2), 0, (X, b + 3.3 + np.sin(a) * 2.0, np.cos(a) * 2.3)), tone=g.uniform(.7, 1))


def lordpave():
    """성 아래 마을의 거리와 작은 광장에 깐 돌. 원점은 마을의 가운데, 높이는 땅의 높이 그대로"""
    n = "lordpave"; h_ = T.G["H"]; A = V(T.TOWNC[0], 0, T.TOWNC[1])
    for k, (half, l, _) in enumerate(T.STREETS.values()):
        p, w = T.RT.along(l, 1.); q = np.linspace(-1, 1, 9); o = np.stack([-w[:, 1], w[:, 0]], -1); e = half + 1.3 + .35 * fbm(np.arange(len(p))[:, None] * .4, np.array([[0., 9.]]), 3100 + k, 3); f = np.where(q < 0, e[:, :1], e[:, 1:]) * q; x, z = p[:, :1] + o[:, :1] * f, p[:, 1:] + o[:, 1:] * f; skin(n, "cobble", np.stack([x, h_(x, z) + .08 + .05 * (1 - q ** 2) + .03 * fbm(x * .7, z * .7, 3101, 3) - .30 * np.clip((np.abs(q) - .8) / .2, 0, 1) ** 1.5, z], -1) - A, 1.9, out=UP, tone=.85, uv=np.stack([x, z], -1) / 1.9)
    a, r = np.meshgrid(np.linspace(0, TAU, 49), np.linspace(0, 1, 15), indexing="ij"); R = 15.5 + 1.2 * np.sin(3 * a) + .5 * np.sin(7 * a); x, z = A[0] + np.cos(a) * r * R, A[2] + np.sin(a) * r * R * .92; skin(n, "cobble", np.stack([x, h_(x, z) + .11 + .03 * fbm(x * .7, z * .7, 3102, 3) - .32 * np.clip((r - .9) / .1, 0, 1) ** 1.5, z], -1) - A, 1.9, out=UP, tone=.85, uv=np.stack([x, z], -1) / 1.9)


def castleyard():
    """성 안마당의 돌길: 성문에서 큰 방으로, 우물과 마구간으로 갈라진다. 원점은 안마당의 가운데"""
    n = "castleyard"; g = rng(3341)
    for k, (half, l) in enumerate([(3.0, [(48, -1), (36, -1), (24, -2), (11, -3)]), (1.7, [(26, -2), (25, -8), (24, -14)]), (1.9, [(22, -1), (17, 9), (8, 20), (5, 25)]), (1.5, [(14, -3), (13, -14), (4, -24)])]):
        p, w = T.RT.along(np.array(l, float), .8); q = np.linspace(-1, 1, 9); o = np.stack([-w[:, 1], w[:, 0]], -1); f = q * (half + .5 * fbm(np.arange(len(p))[:, None] * .5, q[None] * 0 + 9 * (q > 0), 3342 + k, 3)); x, z = p[:, :1] + o[:, :1] * f, p[:, 1:] + o[:, 1:] * f; skin(n, "cobble", np.stack([x, .07 + .012 * k + .04 * (1 - q ** 2) + .025 * fbm(x * .7, z * .7, 3343, 3) - .22 * np.clip((np.abs(q) - .8) / .2, 0, 1) ** 1.5, z], -1), 1.9, out=UP, tone=.85, uv=np.stack([x, z], -1) / 1.9)


LAWN = [lordpave, scorch, knightyard, castleyard, swan, tiltyard, grandstand, joustrack, tentstripe, tentstripe_b, tentstripe_c, quintain, maze, hawktower, mews, falcon, hidestretch, antlerpost, rosebush, rosebush_b, rosegate, stoneman, stonedeer, swanhouse, pumpkins, pumpkins_b, scareking, skeprow, crowtower, ropespan, knight_a, knight_b, knight_c, knight_d, plinth, starstone]
