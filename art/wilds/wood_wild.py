"""고목 숲의 마을 밖 장소들(0.1.67). wood_places.py가 불러 쓴다. 앞은 +z, 원점은 땅.
motherwood 속이 빈 어미 나무, motherin 그 속(나선 길, 버섯, 거미줄, 꼭대기 방), fallen 쓰러진 거목, webgate_a/_b 나무 사이의 큰 거미줄, cocoons 고치와 알, shroom_a~c 빛나는 버섯, stoneface 돌 얼굴, lookout 숲지기의 망대,
witchhut 마녀의 오두막, cauldron 솥, logpile, sawpit, giantstump, loghaul 벌목장, rottree, rotpool 검게 썩은 숲, drownhouse, drownbell 잠긴 마을, bloomring 꽃과 샘, bearbones"""
import glb          # noqa: F401
import oak
from wood_places import *             # noqa: F403
from wood_places import rod, lantern, ringwall, cone, pol, rng, sling
from north_places import crag
WOODS = os.environ.get("OUT_DIR", "/root/build") + "/wilds"
RAW = lambda n, s, v, t, uv, nn, c: H.S.setdefault((n, s), []).append((v, t, uv, nn, c))


def sheet_(n, surface, P, size, out, ao=None, tone=.8, keep=None):
    """격자 면. keep은 남길 칸"""
    v, t, uv, nn, s = cloth(P, size, ao); O = np.broadcast_to(out, P.shape).reshape(-1, 3); nn = np.where((nn * O).sum(1, keepdims=True) < 0, -nn, nn); t = H.fix(v, t, nn)
    if keep is not None:
        h, w = P.shape[:2]; i, j = np.divmod(t, w); a, b = i.min(1), j.min(1); t = t[keep[a, b]]
    put(n, surface, (v, t, uv, nn, s), tone=tone)


def endcap(n, x, y, z, R, e, tone=1.):
    """통나무의 자른 면. 나이테 그림 한 장이 꼭 맞는다"""
    a = np.linspace(0, TAU, 17); Q = np.stack([np.stack([np.full(17, x + .01 * e), y + np.sin(a) * R * f, z + np.cos(a) * R * f], -1) for f in (.01, 1)], 0); skin(n, "logend", Q, 1, out=V(e, 0, 0), tone=tone, uv=np.stack([.5 + (Q[..., 2] - z) / R * .48, .5 + (Q[..., 1] - y) / R * .48], -1))


def web(n, c, out, size, up=UP, seed=0, sag=.08):
    """거미줄 한 장"""
    o = np.array(out, float); o /= np.linalg.norm(o); s = np.cross(up, o); s /= np.linalg.norm(s); u = np.cross(o, s); k = np.linspace(-1, 1, 7); a, b = np.meshgrid(k, k, indexing="ij"); sx, sy = (size, size) if np.isscalar(size) else size
    P = np.array(c, float) + s * (a * sx / 2)[..., None] + u * (b * sy / 2)[..., None] + o * (sag * sx * (1 - a * a) * (1 - b * b))[..., None]; uv = np.stack([a / 2 + .5, .5 - b / 2], -1)
    if seed % 2: uv = uv[..., ::-1]
    skin(n, "web", P, 1, out=o, tone=1, uv=uv)


def shroom(n, at, h, R, seed, lean=.1, seg=18, lit=True, cap="mushcap"):
    """버섯 하나: 굽은 대, 갓, 빛나는 주름"""
    g = rng(seed); x, y, z = at; q = g.uniform(0, TAU); b = V(np.cos(q), 0, np.sin(q)) * lean * h; f = np.linspace(0, 1, 7); C = np.array([x, y, z]) + np.outer(f, [0, h, 0]) + np.outer(f ** 2, b); r = R * (.20 + .13 * (1 - f) ** 2 + .03 * f ** 6); a = np.linspace(0, TAU, max(seg // 2, 7)); rr = V
    P = C[:, None] + np.stack([np.cos(a)[None] * r[:, None], 0 * a[None] * r[:, None], np.sin(a)[None] * r[:, None]], -1); skin(n, "mushstem", P, .8, out=P - C[:, None], ao=np.broadcast_to((.45 + .55 * f)[:, None], P.shape[:2]), tone=g.uniform(.8, 1.1)); a = np.linspace(0, TAU, seg + 1); wob = 1 + .07 * np.cos(3 * a + seed) + .04 * np.cos(5 * a + 2 * seed); top = C[-1]
    t = np.linspace(0, 1, 11)[:, None]; rad = np.sin(t * 1.62) / np.sin(1.62); P = top + np.stack(np.broadcast_arrays(np.cos(a)[None] * rad * R * wob, R * .62 * np.cos(t * 1.62) - .05 * R + .05 * R * np.cos(3 * a + seed)[None] * t, np.sin(a)[None] * rad * R * wob), -1); skin(n, cap, P, .9, out=np.stack(np.broadcast_arrays(np.cos(a)[None] * t, 1.2 - t, np.sin(a)[None] * t), -1), tone=g.uniform(.75, 1.15))
    t = np.linspace(0, 1, 4)[:, None]; P = top + np.stack(np.broadcast_arrays(np.cos(a)[None] * (.16 + .83 * t) * R * wob, -.02 * R - .10 * R * t + .05 * R * np.cos(3 * a + seed)[None] * t, np.sin(a)[None] * (.16 + .83 * t) * R * wob), -1); skin(n, "glint" if lit else "mushstem", P, .5, out=-UP, tone=.9)
    if lit:
        for i in range(int(6 + 5 * R)): q, e = g.uniform(0, TAU), g.uniform(.15, .85); e_ = np.sin(e * 1.62); s = R * g.uniform(.03, .08); put(n, "glint", turn(stone((s * 2, s, s * 2), i % 5, sub=1), 0, tuple(top + V(np.cos(q) * e_ * R, R * .62 * np.cos(e * 1.62) - .04 * R, np.sin(q) * e_ * R))), tone=1)


def shroom_a(): shroom("shroom_a", (0, -.1, 0), 4.6, 2.3, 1, .12, 40); [shroom("shroom_a", (np.cos(i * 2.1) * 1.5, -.05, np.sin(i * 2.1) * 1.5), .5 + .35 * i, .32 + .14 * i, 10 + i, .15, 14) for i in range(3)]; solid("shroom_a", (0, 1.6, 0), (1.1, 3.6, 1.1))
def shroom_b(): shroom("shroom_b", (0, -.08, 0), 2.3, 1.15, 2, .18, 30); [shroom("shroom_b", (np.cos(i * 1.7 + 1) * .9, -.05, np.sin(i * 1.7 + 1) * .9), .3 + .2 * i, .2 + .09 * i, 20 + i, .2, 12) for i in range(4)]; solid("shroom_b", (0, .9, 0), (.6, 2, .6))
def shroom_c():
    g = rng(33)
    for i in range(11): q, r = g.uniform(0, TAU), 1.3 * np.sqrt(g.random()); k = g.uniform(.25, 1); shroom("shroom_c", (np.cos(q) * r, -.03, np.sin(q) * r), .75 * k, .32 * k, 30 + i, .22, 10)


# ---- 어미 나무 ----
HIGH, FLOOR = 36., 31.
def girth(y): return np.interp(y, [-2, 0, 3, 8, 15, 24, 30, 34, 37], [11.6, 11.2, 10.0, 9.0, 8.5, 9.0, 10.6, 12.2, 12.8])
inner = lambda y: girth(y) - 1.7
DOOR = (1.75, 4.9)          # 반폭, 높이
A0, A1 = .75, .75 + TAU * 2.9          # 나선 길의 처음과 끝


def shell(n, R, m, ys, k0, fine, outward, tone):
    """줄기의 겉이나 속. 문 자리는 비운다. 마지막 줄의 자리를 돌려준다"""
    u = np.linspace(-np.pi, np.pi, m + 1); P = np.zeros((len(ys), m + 1, 3)); b = u[m // 2 + k0]
    for i, y in enumerate(ys):
        r = R(y); w = np.arcsin(min(DOOR[0] * np.interp(y, [0, 3.2, DOOR[1]], [1, .92, .40]) / r, .9)) if y <= DOOR[1] + 1e-6 else np.interp(y, [DOOR[1], DOOR[1] + 4], [np.arcsin(DOOR[0] * .40 / r), b]); a = np.where(np.abs(u) <= b, u / b * w, np.sign(u) * (w + (np.abs(u) - b) / (np.pi - b) * (np.pi - w)))
        rr = r + fine(a, y); P[i] = np.stack([np.sin(a) * rr, np.full(m + 1, y), np.cos(a) * rr], -1)
    c = np.arange(m); keep = ~((np.abs(c + .5 - m // 2)[None] < k0) & (ys[:-1, None] < DOOR[1] - 1e-6)); O = P * np.array([1, 0, 1]) * (1 if outward else -1); v, t, uv, nn, s = cloth(P, 1, None); nn = np.where((nn * O.reshape(-1, 3)).sum(1, keepdims=True) < 0, -nn, nn); t = H.fix(v, t, nn); i, j = np.divmod(t, m + 1); t = t[keep[i.min(1), j.min(1)]]
    uv = np.stack(np.broadcast_arrays(u[None] * 9.5 / 3.0, ys[:, None] / 4.2), -1).reshape(-1, 2); ao = np.clip(.5 + .5 * (ys[:, None] + 1) / 4, .5, 1) * np.ones((1, m + 1)) if outward else np.interp(ys, [0, 3, 20, 31, 36], [.5, .42, .36, .8, 1.])[:, None] * np.ones((1, m + 1)); put(n, "oldbark" if outward else "heartwood", (v, t, uv, nn, ao.ravel()), tone=tone); return P, m // 2 - k0, m // 2 + k0


def motherwood():
    """살아 있는 가장 늙은 나무. 속이 비어 나선 길로 꼭대기의 방까지 오른다"""
    n = "motherwood"; g = rng(950); top = lambda a: 1.3 * np.cos(3 * a + 1) + .9 * np.cos(7 * a) + .5 * np.cos(13 * a + 2)
    ridge = lambda a, y: .42 * np.abs(np.cos(a * 11 + .9 * np.sin(y * .16) + .5 * np.sin(a * 3))) ** .7 + .16 * np.cos(a * 29 + y * .35) + .30 * fbm(a * 4 + 5, a * 0 + y * .25, 951, 4); lobes = [(i / 9 * TAU + g.normal(0, .12) + .35, g.uniform(3.5, 6.5), g.uniform(.13, .2)) for i in range(9)]; lobes = [q for q in lobes if abs(np.angle(np.exp(1j * q[0]))) > .42]
    def outer(a, y):
        r = ridge(a, y)
        for c, L, w in lobes: d = np.angle(np.exp(1j * (a - c))); r = r + L * np.exp(-max(y + .5, 0) / 3.6) * np.exp(-(d / (w * (1 + .05 * y))) ** 2)
        return r
    for tag, m, ys, k0 in (("", 216, np.unique(np.r_[np.linspace(-2, DOOR[1], 16), np.linspace(DOOR[1], HIGH, 46)]), 7), ("@far", 64, np.unique(np.r_[np.linspace(-2, DOOR[1], 6), np.linspace(DOOR[1], HIGH, 14)]), 2)):
        P, a, b = shell(n + tag, girth, m, ys, k0, lambda q, y: outer(q, y), True, .9); Q, a2, b2 = shell(n + tag, inner, m, ys, k0, lambda q, y: -.30 * np.abs(np.cos(q * 9 + y * .2)) - .2 * fbm(q * 5, q * 0 + y * .4, 953, 3), False, .62); k = ys <= DOOR[1] + 1e-6
        for c, o in ((a, 1), (b, -1)): sheet_(n + tag, "oldbark", np.stack([P[k, c], P[k, c] * .5 + Q[k, c] * .5, Q[k, c]], 1), 2.4, V(o, 0, 0), tone=.55)          # 문의 옆면
        i = k.sum() - 1; sheet_(n + tag, "oldbark", np.stack([P[i, a:b + 1], Q[i, a:b + 1]], 1), 2.4, -UP, tone=.4); sheet_(n + tag, "oldbark", np.stack([P[-1], (P[-1] + Q[-1]) / 2 + UP * .8, Q[-1]], 1), 2.4, UP, tone=.9)          # 문 위와 꼭대기의 테두리
    # 위의 굵은 가지와 잎
    class Crown(oak.Tree):
        def grow(self):
            for i in range(9): a = i / 9 * TAU + self.g.normal(0, .12); tilt = (.55, .95, .78)[i % 3]; self.branch(np.array([np.sin(a) * 11.4, 33.0 + (i % 3) * 1.0, np.cos(a) * 11.4]), oak.norm(np.array([np.sin(a) * np.sin(tilt), np.cos(tilt), np.cos(a) * np.sin(tilt)])), self.g.uniform(17, 23), (1.9, 1.5, 1.7)[i % 3], 1)
            for i in range(11): a = i * 2.4 + .8; y = self.g.uniform(19, 31); self.branch(np.array([np.sin(a), 0, np.cos(a)]) * (girth(y) - .3) + UP * y, oak.norm(np.array([np.sin(a), .25, np.cos(a)])), self.g.uniform(7, 12), self.g.uniform(.5, .9), 2)
    t = Crown(97, wild=.15, rise=.10, depth=3)
    for tag, sides, keep, step, share, size in (("@near", 14, .16, 2, .62, 4.4), ("@far", 7, .4, 4, .26, 6.8)):
        w = t.wood(sides, keep, step); w = list(w); w[4][:, 2] = .9; w[1] = w[1][~inroom(w[0][w[1]].mean(1), 1.0)]; RAW(n + tag, "oldbark", *w); l = list(t.leaves(share, size)); l[1] = l[1][~inroom(l[0][l[1]].mean(1), 2.6)]; RAW(n + tag, "bigleaf", *l)          # 꼭대기 방에 들어온 잎은 뺀다; print("  어미 나무의 가지", tag, len(w[1]), "잎", len(l[1]), "꼭대기", l[0][:, 1].max().round(1))
    for i in range(70):          # 밑동의 이끼와 선반 버섯
        a = g.uniform(.3, TAU - .3); y = g.uniform(.5, 13) ** 1.0; r = girth(y) + outer(np.array(a), y) - .15; s = g.uniform(.35, 1.1); q = np.linspace(-1.5, 1.5, 9); f = np.linspace(0, 1, 4)[:, None]; c = V(np.sin(a) * r, y, np.cos(a) * r); o, sd = V(np.sin(a), 0, np.cos(a)), V(np.cos(a), 0, -np.sin(a)); P = c + (np.cos(q)[None] * f * s * .8)[..., None] * o + (np.sin(q)[None] * f * s)[..., None] * sd
        skin(n, "mushcap", P + UP * (.14 * s * (1 - f ** 2))[..., None], .8, out=UP, tone=.9); skin(n, "mushstem", P - UP * .05 * s, .8, out=-UP, tone=.7)
    q = np.linspace(0, TAU, 97)          # 지붕: 오그라든 나무가 덮고, 가운데의 구멍으로 빛이 든다
    for tag, m in (("", 12), ("@far", 5)):
        f = np.linspace(1, 0, m)[:, None]; r = 2.5 + .7 * np.cos(3 * q + 1)[None] * (1 - f) + .4 * np.cos(7 * q)[None] * (1 - f) + (inner(HIGH) + .9 - 2.5) * f; fold = .22 * np.abs(np.cos(q * 13 + f * 5)) + .25 * fbm(np.sin(q)[None] * r * .8, np.cos(q)[None] * r * .8, 957, 3); y = dome(r)
        P = np.stack(np.broadcast_arrays(np.sin(q)[None] * r, y + fold, np.cos(q)[None] * r), -1); skin(n + tag, "oldbark", P, 2.4, out=-UP, tone=.5, uv=P[..., [0, 2]] / 2.4); sheet_(n + tag, "oldbark", P + UP * .7, 2.4, UP, tone=.9); sheet_(n + tag, "oldbark", np.stack([P[-1], P[-1] + UP * .35, P[-1] + UP * .7], 0), 2.4, -np.stack([np.sin(q), 0 * q, np.cos(q)], -1), tone=.7)
    # 부딪히는 면: 겉과 속의 벽
    for R, m in ((lambda y: girth(y) + .3, 26), (inner, 26)):
        ys = np.array([-1.5, DOOR[1] - .3, 14., 24., 31., 36.5]); a = np.linspace(np.arcsin(DOOR[0] / 9.5), TAU - np.arcsin(DOOR[0] / 9.5), m); P = np.array([[(np.sin(q) * R(y), y, np.cos(q) * R(y)) for q in a] for y in ys]); skin(n, "solid", P, 1)
        for i in range(1, 5): y0, y1 = ys[i], ys[i + 1]; w = np.arcsin(DOOR[0] / 9.5); skin(n, "solid", np.array([[(np.sin(q) * R(y), y, np.cos(q) * R(y)) for q in (-w, w)] for y in (y0, y1)]), 1)
    for e in (-1, 1): skin(n, "solid", np.array([[(e * DOOR[0], y, z) for z in (7.5, 11.5)] for y in (-1, 5.)]), 1)
    for c, L, w in lobes: r = 10.4 + L * .45; solid(n, (np.sin(c) * r, .6, np.cos(c) * r), (1.5, 3.2, L + .5), c)


def spiral(f): a = A0 + (A1 - A0) * f; return a, .12 + (FLOOR - .12) * f


def dome(r): return HIGH - .5 + 5.2 * np.sqrt(np.clip(1 - (r / (inner(HIGH) + .9)) ** 2, 0, 1))          # 꼭대기 방의 지붕


def inroom(p, more): r = np.hypot(p[:, 0], p[:, 2]); return (p[:, 1] > FLOOR - 1) & (r < np.where(p[:, 1] < HIGH, inner(np.minimum(p[:, 1], HIGH)), 99) + more) & (p[:, 1] < dome(r) + more)


def motherin():
    """어미 나무의 속"""
    n = "motherin"; g = rng(960); a = np.linspace(0, TAU, 41); f = np.linspace(0, 1, 9)[:, None]; r = f * 9.6; skin(n, "litter", np.stack(np.broadcast_arrays(np.sin(a)[None] * r, .05 + .10 * fbm(np.sin(a)[None] * r * .6, np.cos(a)[None] * r * .6, 961, 3), np.cos(a)[None] * r), -1), 2.0, out=UP, tone=.8, uv=np.stack([np.sin(a)[None] * r, np.cos(a)[None] * r], -1) / 2.0)          # 바닥
    N = 300; W_ = 2.7
    for i in range(N):          # 벽에서 돋은 널과 버섯의 턱
        (p, h), (q, k) = spiral(i / N), spiral((i + 1) / N); R = inner(h) + .25; r0 = R - W_ + g.uniform(-.12, .08); w = (q - p) * (R - W_ / 2) + .03; put(n, "driftwood", beam(V(np.sin(p) * r0, h - .05, np.cos(p) * r0), V(np.sin(p) * R, h - .05 + .03, np.cos(p) * R), w, .09, i, up=UP), tone=g.uniform(.4, .85))
        if i % 6 == 0: put(n, "heartwood", beam(V(np.sin(p) * (R + .2), h - 2.1, np.cos(p) * (R + .2)), V(np.sin(p) * (r0 + .25), h - .12, np.cos(p) * (r0 + .25)), .24, .28, i), tone=.5)
        if i % 9 == 0: rod(n, "driftwood", V(np.sin(p) * (r0 + .1), h - .1, np.cos(p) * (r0 + .1)), V(np.sin(p) * (r0 + .1), h + 1.0, np.cos(p) * (r0 + .1)), .06, 6, .6)
        if i % 9 == 0 and i + 9 <= N and (i // 9) % 5 != 3: (p2, h2) = spiral((i + 9) / N); r2 = inner(h2) + .25 - W_ + .1; [rod(n, "rope", V(np.sin(p + (p2 - p) * e / 3) * (r0 + .1), h + (h2 - h) * e / 3 + yy - .10 * np.sin(np.pi * e / 3), np.cos(p + (p2 - p) * e / 3) * (r0 + .1)), V(np.sin(p + (p2 - p) * (e + 1) / 3) * (r2 + .0), h + (h2 - h) * (e + 1) / 3 + yy - .10 * np.sin(np.pi * (e + 1) / 3), np.cos(p + (p2 - p) * (e + 1) / 3) * r2), .032, 5, .7) for e in range(3) for yy in (.92,)]
    K = 78
    for i in range(K):          # 밟는 면과 난간
        (p, h), (q, k) = spiral(i / K), spiral((i + 1) / K); R, R2 = inner(h) + .3, inner(k) + .3; v = np.array([(np.sin(p) * (R - W_ - .1), h, np.cos(p) * (R - W_ - .1)), (np.sin(q) * (R2 - W_ - .1), k, np.cos(q) * (R2 - W_ - .1)), (np.sin(q) * R2, k, np.cos(q) * R2), (np.sin(p) * R, h, np.cos(p) * R)]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))
        if (i * N // K // 9) % 5 != 3 and i < K - 1: skin(n, "solid", np.array([[v[0], v[0] + UP * 1.1], [v[1], v[1] + UP * 1.1]]), 1)
    # 꼭대기 방의 바닥. 길이 올라오는 데는 뚫려 있다
    hole = (A1 - 1.15, A1 + .02); m = 72; b = np.linspace(hole[1], hole[0] + TAU, m + 1); RR = inner(FLOOR) + .25; inner_r = RR - W_ - .15
    for tag, a_, r0, r1 in (("ring", b, inner_r, RR), ("disc", np.linspace(0, TAU, m + 1), .0, inner_r)):
        f = np.linspace(0, 1, 4 if tag == "ring" else 8)[:, None]; rr = r0 + (r1 - r0) * f; yy = lambda a_, rr: FLOOR - .02 + .07 * fbm(np.sin(a_)[None] * rr * .7, np.cos(a_)[None] * rr * .7, 963, 3)
        P = np.stack(np.broadcast_arrays(np.sin(a_)[None] * rr, yy(a_, rr), np.cos(a_)[None] * rr), -1); skin(n, "litter", P, 2.2, out=UP, tone=.8, uv=P[..., [0, 2]] / 2.2); skin(n, "heartwood", P - UP * .45, 2.5, out=-UP, tone=.5)
        Q = np.array([[(np.sin(q) * r_, FLOOR, np.cos(q) * r_) for r_ in (r0, r1)] for q in a_[::4]]); skin(n, "solid", Q, 1)
    c = np.linspace(hole[0], hole[1], 9); skin(n, "heartwood", np.array([[(np.sin(q) * inner_r, FLOOR + yy, np.cos(q) * inner_r) for yy in (.06, -.45)] for q in c]), 1.5, out=np.stack([np.sin(c), 0 * c, np.cos(c)], -1)[:, None], tone=.6); skin(n, "heartwood", np.array([[(np.sin(hole[0]) * r_, FLOOR + yy, np.cos(hole[0]) * r_) for yy in (.06, -.45)] for r_ in (inner_r, RR)]), 1.5, out=V(np.cos(hole[0]), 0, -np.sin(hole[0])), tone=.6)
    for i in range(13): q0, q1 = [hole[0] + (hole[1] - .25 - hole[0]) * k / 12 for k in (i, i + 1)]; i < 12 and [rod(n, "driftwood", V(np.sin(q0) * (inner_r - .15), FLOOR + yy, np.cos(q0) * (inner_r - .15)), V(np.sin(q1) * (inner_r - .15), FLOOR + yy, np.cos(q1) * (inner_r - .15)), .05, 6, .6) for yy in (.95, .5)]; i % 3 == 0 and rod(n, "driftwood", V(np.sin(q0) * (inner_r - .15), FLOOR - .1, np.cos(q0) * (inner_r - .15)), V(np.sin(q0) * (inner_r - .15), FLOOR + 1.1, np.cos(q0) * (inner_r - .15)), .07, 6, .6)
    skin(n, "solid", np.array([[(np.sin(q) * (inner_r - .15), FLOOR + yy, np.cos(q) * (inner_r - .15)) for yy in (0, 1.1)] for q in np.linspace(hole[0], hole[1] - .25, 5)]), 1)
    # 빛나는 버섯, 거미줄, 알과 고치
    for i in range(46):
        f = g.uniform(.0, .97); p, h = spiral(f); R = inner(h) - .15; up = g.uniform(.6, 5.5); y = min(h + up, 30); R = inner(y) - .25; s = g.uniform(.25, .8); q = np.linspace(-1.5, 1.5, 9); e = np.linspace(0, 1, 4)[:, None]; c = V(np.sin(p) * R, y, np.cos(p) * R); o, sd = -V(np.sin(p), 0, np.cos(p)), V(np.cos(p), 0, -np.sin(p)); P = c + (np.cos(q)[None] * e * s * .9)[..., None] * o + (np.sin(q)[None] * e * s)[..., None] * sd
        skin(n, "mushcap", P + UP * (.16 * s * (1 - e ** 2))[..., None], .8, out=UP, tone=.9); skin(n, "glint", P - UP * .06 * s, .8, out=-UP, tone=.9)
    for i in range(16): q, r = g.uniform(1.2, TAU - 1.2), g.uniform(3.2, 7.6); shroom(n, (np.sin(q) * r, .05, np.cos(q) * r), g.uniform(.5, 2.1), g.uniform(.25, .85), 970 + i, .15, 13)
    for i, (f, up, tilt, s) in enumerate(((.16, 3.2, .9, 4.5), (.30, 3.6, 1.1, 5.0), (.42, 3.0, .8, 4.0), (.55, 3.8, 1.2, 5.2), (.68, 3.4, .9, 5.5), (.80, 3.2, 1.0, 5.0), (.90, 2.0, 1.1, 4.0))):
        p, h = spiral(f); R = inner(h) - 1.6; web(n, V(np.sin(p) * R, h + up, np.cos(p) * R), (np.sin(p) * .7, -tilt, np.cos(p) * .7), s, V(np.cos(p), .1, -np.sin(p)), i, .12)
    for i, (y, s) in enumerate(((9.5, 8.5), (17.5, 9.5), (25.5, 9.0))): web(n, (g.uniform(-1, 1), y, g.uniform(-1, 1)), (.15 * (i - 1), 1, .12), s, V(1, 0, .3 * i), i, -.10)          # 가운데를 가로지르는 줄
    for i in range(9): q = i / 9 * TAU + .3; y = FLOOR + g.uniform(2.5, 4.3); R = inner(y) - .9; web(n, V(np.sin(q) * R, y, np.cos(q) * R), (-np.sin(q), g.uniform(-.5, .1), -np.cos(q)), g.uniform(4, 5.5), UP, i)
    for i in range(44):          # 알 무더기
        k = i % 4; q = (A1 + 1.3, A1 + 2.6, A1 + 3.7, A1 + 4.7)[k] + g.normal(0, .14); R = inner(FLOOR) - .6 - abs(g.normal(0, .55)); s = g.uniform(.34, .7); put(n, "silk", turn(stone((s, s * 1.25, s), i % 7, sub=3), i, (np.sin(q) * R, FLOOR + s * .45 + .35 * (i % 3 == 0), np.cos(q) * R)), tone=g.uniform(.4, .7))
    for i in range(12): cocoon(n, *(lambda q, y, L: ((np.sin(q) * (inner(y) - 1.5), y, np.cos(q) * (inner(y) - 1.5)), L))(g.uniform(0, TAU), g.uniform(FLOOR + 3.2, FLOOR + 4.6), g.uniform(.8, 1.7)), 980 + i)
    for i in range(6): p, h = spiral(.12 + i * .14); cocoon(n, (np.sin(p + .2) * (inner(h) - 2.9), h + 4.2, np.cos(p + .2) * (inner(h) - 2.9)), 1.5, 990 + i)


def cocoon(n, top, L, seed):
    """줄에 매달린 고치"""
    g = rng(seed); x, y, z = top; R = .26 * L; f = np.linspace(0, 1, 11); a = np.linspace(0, TAU, 12); r = R * np.sin(np.pi * np.clip(f, .03, .97)) ** .6 * (1 + .15 * np.sin(f * 7 + seed)); P = np.stack(np.broadcast_arrays(x + np.cos(a)[None] * (r[:, None] + .02 * np.sin(a * 5 + f[:, None] * 20)), y - f[:, None] * L * 1.25, z + np.sin(a)[None] * r[:, None]), -1); skin(n, "silk", P, .5, out=P - np.array([x, y - .6 * L, z]), ao=np.broadcast_to(.6 + .4 * np.sin(f * 26 + a[:, None] * 2).T ** 2, P.shape[:2]), tone=g.uniform(.7, 1)); rod(n, "silk", (x, y - .03, z), (x + g.normal(0, .2), y + g.uniform(1.2, 2.6), z + g.normal(0, .2)), .014, 4, 1)


def fallen():
    """쓰러진 거목. x를 따라 42m, 속이 비어 걸어서 지나간다"""
    n = "fallen"; g = rng(1001); X = np.linspace(-21, 21, 64); a = np.linspace(0, TAU, 49); R = lambda x: np.interp(x, [-21, -17, 0, 21], [4.5, 3.6, 3.3, 2.7]); mid = lambda x: np.interp(x, [-21, 21], [2.55, 1.9]); open_ = lambda x, q: (abs(x - 5) < 3.4 - 1.5 * abs(np.angle(np.exp(1j * (q - 1.35))))) | ((abs(x + 9) < 1.8) & (abs(np.angle(np.exp(1j * (q - 1.9)))) < .5))
    for tag, sx, sa in (("", 1, 1), ("@far", 4, 4)):
        for k, o in ((1.0, 1), (.76, -1)):
            x, q = X[::sx], a[::sa]; r = np.array([[R(u) * k + o * (.16 * abs(np.cos(w * 8 + .1 * u)) + .07 * np.cos(w * 21)) for w in q[:-1]] for u in x]) + .22 * fbm(x[:, None] * .5, q[None, :-1] * 3, 1002, 3); r = np.hstack([r, r[:, :1]]); P = np.stack(np.broadcast_arrays(x[:, None] + .25 * np.sin(q * 5)[None] * (np.abs(x[:, None]) > 20.5), mid(x)[:, None] + np.sin(q)[None] * r, np.cos(q)[None] * r), -1)
            if o < 0: P[..., 1] = np.maximum(P[..., 1], .22 + .06 * np.sin(x * 2.1)[:, None])
            keep = ~np.array([[open_(u, w) for w in (q[:-1] + q[1:]) / 2] for u in (x[:-1] + x[1:]) / 2]); O = np.stack(np.broadcast_arrays(0 * x[:, None], np.sin(q)[None], np.cos(q)[None]), -1) * o; v, t, uv, nn, s = cloth(P, 1, None); nn = np.where((nn * O.reshape(-1, 3)).sum(1, keepdims=True) < 0, -nn, nn); t = H.fix(v, t, nn); i, j = np.divmod(t, len(q)); t = t[keep[i.min(1), j.min(1)]]; uv = np.stack(np.broadcast_arrays(q[None] * 3.2 / 2.2, x[:, None] / 3.2), -1).reshape(-1, 2); put(n + tag, "mossbark" if o > 0 else "heartwood", (v, t, uv, nn, np.full(len(v), 1. if o > 0 else .5)), tone=.9 if o > 0 else .7)
        for e in (0, -1): x = X[e]; q = a[::sa]; sheet_(n + tag, "heartwood", np.stack([np.stack([np.full(len(q), x), mid(x) + np.sin(q) * R(x) * f, np.cos(q) * R(x) * f], -1) for f in (.78, .9, 1.02)], 1), 1, V(1 if e else -1, 0, 0), tone=1.1)
    for i in range(15):          # 하늘로 들린 뿌리
        q = i / 15 * TAU + g.normal(0, .1); L = g.uniform(2.2, 5.5); p = V(-20.5, mid(-21) + np.sin(q) * 3.9, np.cos(q) * 3.9); d = V(-.55, np.sin(q), np.cos(q)); d /= np.linalg.norm(d); r = g.uniform(.3, .55)
        for k in range(6): d2 = d + g.normal(0, .25, 3) + V(-.05, -.02, 0); d2 /= np.linalg.norm(d2); e = p + d2 * L / 6; r2 = r * .78; (e[1] > -.6) and put(n, "mossbark", log(tuple(p), tuple(e + d2 * .08), (r, r2), i + k, sides=9)[0] if False else log(tuple(p), tuple(e + d2 * .08), (r + r2) / 2, i + k, sides=8, ends=k == 5)[0], tone=.75); p, d, r = e, d2, r2
    for i in range(9):          # 부러진 가지의 밑동
        x = g.uniform(-15, 19); q = g.uniform(.3, 2.8); o = V(.45, np.sin(q), np.cos(q)) + g.normal(0, .15, 3); o /= np.linalg.norm(o); p = V(x, mid(x), 0) + V(0, np.sin(q), np.cos(q)) * R(x) * .9; r = g.uniform(.3, .55); L = g.uniform(.7, 1.7); b_ = np.linspace(0, TAU, 15); sd = np.cross(o, UP); sd /= np.linalg.norm(sd); u_ = np.cross(sd, o); rows = [(-.3, 1.7), (.15, 1.2), (.5, 1.0), (L, .86)]; P = np.array([[p + o * (t + (.35 * abs(np.sin(w * 2.5 + i)) if k == 3 else 0)) + (sd * np.cos(w) + u_ * np.sin(w)) * r * f for w in b_] for k, (t, f) in enumerate(rows)]); skin(n, "mossbark", P, 1.5, out=P - p, tone=.85); skin(n, "heartwood", np.stack([P[-1], np.repeat((P[-1].mean(0) - o * .3)[None], 15, 0)]), 1, out=o, tone=.9)
    for i in range(34): x = g.uniform(-19, 20); q = g.choice([-1, 1]) * g.uniform(.1, 1.1) + np.pi / 2; e = R(x) + .2; s = g.uniform(.2, .55); put(n, "leafy", turn(stone((s * 2.2, s * .5, s * 2.2), i % 9, sub=2), i, (x, mid(x) + np.sin(q) * e - .1, np.cos(q) * e)), tone=g.uniform(.5, 1.1))
    for i in range(20): x = g.uniform(-18, 19); e = g.choice([-1, 1]); shroom(n, (x, g.uniform(.15, .3), e * g.uniform(1.0, 1.9)), g.uniform(.15, .6), g.uniform(.1, .3), 1010 + i, .2, 9)
    for x0, x1 in zip(np.linspace(-21, 21, 13)[:-1], np.linspace(-21, 21, 13)[1:]):          # 부딪히는 면
        x = (x0 + x1) / 2
        for q in np.linspace(0, TAU, 13)[:-1]:
            if open_(x, q): continue
            k = .88 * R(x); solid_(n, V(x, mid(x), 0), q, k, x1 - x0 + .1, 2 * np.pi * k / 12 + .1, .26 * R(x))
        v = np.array([(x0, .22, -1.9), (x1, .22, -1.9), (x1, .22, 1.9), (x0, .22, 1.9)]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))
    for e, s_ in ((-21, -1), (21, 1)): v = np.array([(e, .22, -1.9), (e + s_ * 1.6, -.5, -1.9), (e + s_ * 1.6, -.5, 1.9), (e, .22, 1.9)]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4))); skin(n, "litter", v[[0, 1, 3, 2]].reshape(2, 2, 3).transpose(1, 0, 2), 1, out=UP, tone=.9)


def solid_(n, c, q, r, long, wide, thick):
    """x축 둘레로 q만큼 돌린 상자"""
    o, s = V(0, np.sin(q), np.cos(q)), V(0, np.cos(q), -np.sin(q)); X = V(1, 0, 0); v = np.array([c + o * (r + e * thick / 2) + s * w * wide / 2 + X * l * long / 2 for l in (-1, 1) for e in (-1, 1) for w in (-1, 1)]); t = np.array([(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)]); put(n, "solid", (v, t, v[:, :2], v * 0 + [0, 1, 0], np.ones(8)))


def webgate_(n, seed, wide, high):
    """벼랑 같은 바위 둘과 그 사이에 친 큰 거미줄"""
    g = rng(seed)
    for e in (-1, 1):
        for k, (x, s) in enumerate(((wide / 2 + 1.4, (3.6, high * 1.25, 3.8)), (wide / 2 + 3.9, (3.4, high * .8, 4.4)), (wide / 2 + .7, (2.0, high * .35, 2.4)))): put(n, "mossy", crag(s, seed * 3 + k + e, k + e, (e * x, s[1] * .32, (k - .5) * 1.1)), tone=g.uniform(.55, .8)); solid(n, (e * x, s[1] * .32, (k - .5) * 1.1), (s[0] * .78, s[1] * .9, s[2] * .78), k + e)
    web(n, (.3, high * .56, 0), (.05, .08, 1), (wide + 3.0, high * 1.05), UP, seed); web(n, (-wide * .34, high * .30, .9), (.5, .2, 1), wide * .62, UP, seed + 1); web(n, (wide * .30, high * .78, -.8), (-.4, -.3, 1), wide * .7, UP, seed)
    for i in range(3): cocoon(n, (g.uniform(-wide * .35, wide * .35), high * g.uniform(.55, .9), g.uniform(-.3, .5)), g.uniform(.9, 1.7), seed + i)
def webgate_a(): webgate_("webgate_a", 1100, 7.0, 7.5)
def webgate_b(): webgate_("webgate_b", 1110, 5.0, 5.5)


def cocoons():
    """땅에 쌓인 고치와 알, 뼈"""
    n = "cocoons"; g = rng(1120)
    for i in range(24): q, r = g.uniform(0, TAU), 2.2 * np.sqrt(g.random()); s = g.uniform(.3, .62); put(n, "silk", turn(stone((s, s * 1.2, s), i % 7, sub=3), i, (np.cos(q) * r, s * .4, np.sin(q) * r)), tone=g.uniform(.65, 1))
    for i in range(3): q = i * 2.1; x, z = np.cos(q) * 2.4, np.sin(q) * 2.4; put(n, "silk", turn(stone((.62, .55, 1.75), 40 + i, sub=3), q + .6, (x, .26, z)), tone=.85)
    for i in range(16): x, z, q, l = g.uniform(-3, 3), g.uniform(-3, 3), g.uniform(0, 3), g.uniform(.15, .45); rod(n, "bone", (x, .04, z), (x + np.cos(q) * l, .07, z + np.sin(q) * l), .022, 5, .9)
    web(n, (0, .14, 0), (.02, 1, .03), 6.4, V(1, 0, 0), 3, .0)


def stoneface():
    for tag, name in (("", "stoneface"), ("@far", "stoneface_far")):
        d = np.load(f"{WOODS}/{name}.npz"); v, t, nn = d["v"], d["t"], d["n"]; f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); nn = nn * np.sign((f * nn[t[:, 0]]).sum(1).mean()) if False else nn; c = np.array([0, 4.5, -.5]); nn = nn * np.sign((nn * (v - c)).sum(1).mean()); t = H.fix(v, t, nn); a = np.abs(nn); uv = np.where((a[:, 0] > a[:, 2])[:, None], v[:, [2, 1]], v[:, [0, 1]]) / 3.0; uv = np.where((a[:, 1] > .75)[:, None], v[:, [0, 2]] / 3.0, uv); hollow = np.clip(.55 + .09 * (v[:, 1]) + 0 * v[:, 0], .5, 1); put("stoneface" + tag, "mossy", (v, t, uv, nn, hollow), tone=1.05)
    n = "stoneface"; g = rng(1130); solid(n, (0, 4, -.6), (6.2, 9, 6.4)); solid(n, (0, 1.8, 1.6), (4, 5, 2.4))
    for i in range(16): q = g.uniform(-2.2, 2.2); r = g.uniform(5, 8); s = g.uniform(.5, 1.5); put(n, "mossy", crag((s * 1.4, s, s), 60 + i, i, (np.sin(q) * r, s * .2, np.cos(q) * r - .5)), tone=g.uniform(.7, 1))


def flight(n, A, B, wide, g):
    """A에서 B로 오르는 나무 계단"""
    A, B = np.array(A, float), np.array(B, float); d = B - A; L = np.hypot(d[0], d[2]); w = V(-d[2], 0, d[0]) / L; m = max(int(abs(d[1]) / .2), 2)
    for i in range(m): p = A + d * (i + .5) / m; put(n, "driftwood", beam(p - w * wide, p + w * wide, L / m + .06, .06, i, up=UP), tone=g.uniform(.5, .95))
    for e in (-1, 1):
        put(n, "timber", beam(A + w * e * (wide - .05) - UP * .12, B + w * e * (wide - .05) - UP * .12, .09, .24, 3, up=UP), tone=.5); rod(n, "driftwood", A + w * e * wide + UP * .95, B + w * e * wide + UP * .95, .045, 6, .7)
        for i in range(0, m + 1, 5): p = A + d * i / m + w * e * wide; rod(n, "driftwood", p - UP * .1, p + UP * .97, .04, 5, .7)
        q = [A + w * e * wide, B + w * e * wide]; skin(n, "solid", np.array([[q[0], q[0] + UP * 1.1], [q[1], q[1] + UP * 1.1]]), 1)
    v = np.array([A - w * wide, B - w * wide, B + w * wide, A + w * wide]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4)))


def treewatch():
    """숲지기의 망대. 계단 다섯 줄로 15m 위의 마루에 오른다"""
    n = "treewatch"; g = rng(1140); top = 15.; at = lambda y: 3.5 - 1.1 * y / top
    for sx in (-1, 1):
        for sz in (-1, 1): put(n, "timber", log((sx * at(-1), -1, sz * at(-1)), (sx * at(top + 3), top + 2.6, sz * at(top + 3)), .24, int(sx + 2 * sz + 5), sides=12)[0], tone=.6); solid(n, (sx * at(5), 6, sz * at(5)), (.5, 14, .5))
    for y in np.arange(2.5, top, 2.5):
        r = at(y)
        for a, b in (((-r, -r), (r, -r)), ((r, -r), (r, r)), ((r, r), (-r, r)), ((-r, r), (-r, -r))): put(n, "timber", log((a[0], y, a[1]), (b[0], y, b[1]), .12, int(y), sides=9)[0], tone=.55); r2 = at(y - 2.5) / r; rod(n, "timber", (a[0] * r2, y - 2.5, a[1] * r2), (b[0], y, b[1]), .08, 7, .5)
    # 네 벽을 도는 계단과 모서리의 참
    R = 5.0; c = [(R, R), (R, -R), (-R, -R), (-R, R)]; h = np.linspace(0, top, 6)
    for i in range(5):
        a, b = np.array(c[i % 4], float), np.array(c[(i + 1) % 4], float); d = (b - a) / np.linalg.norm(b - a); A, B = a + d * .9, b - d * .9
        if i == 0: A = a - d * .9
        if i == 4: B = a + d * 5.0
        flight(n, (A[0], h[i] - (.5 if i == 0 else 0), A[1]), (B[0], h[i + 1], B[1]), .85, g)
        if i < 4:
            y = h[i + 1]
            for k in range(7): x = b[0] - .9 + .3 * k; put(n, "driftwood", beam((x, y - .03, b[1] - .95), (x, y - .03, b[1] + .95), .28, .06, k, up=UP), tone=g.uniform(.5, .9))
            solid(n, (b[0], y - .1, b[1]), (1.95, .2, 1.95)); o = np.sign(b); put(n, "timber", beam((b[0] - o[0] * 2.2, y - 2.6, b[1] - o[1] * 2.2), (b[0], y - .1, b[1]), .2, .2, i), tone=.5)
            for p, q in (((o[0] * .95, -.95 * o[1]), (o[0] * .95, .95 * o[1])), ((-.95 * o[0], o[1] * .95), (.95 * o[0], o[1] * .95))): rod(n, "driftwood", (b[0] + p[0], y + .95, b[1] + p[1]), (b[0] + q[0], y + .95, b[1] + q[1]), .045, 6, .7); skin(n, "solid", np.array([[(b[0] + p[0], y + e, b[1] + p[1]), (b[0] + q[0], y + e, b[1] + q[1])] for e in (0, 1.1)]), 1)
    for k in range(7): z = -.13 - .28 * k; put(n, "driftwood", beam((4.05, top - .03, z), (R + .95, top - .03, z), .27, .06, k, up=UP), tone=g.uniform(.5, .9))          # 마지막 참
    solid(n, (4.95, top - .15, -.99), (2.0, .2, 1.9)); put(n, "timber", beam((2.9, top - 2.4, -1), (R + .8, top - .12, -1), .2, .2, 3), tone=.5)
    for p, q in (((R + .9, 0), (R + .9, -1.9)), ((R + .9, -1.9), (4.1, -1.9)), ((4.1, -1.9), (4.1, -4.1))):
        for yy in (1.02, .55): rod(n, "driftwood", (p[0], top + yy, p[1]), (q[0], top + yy, q[1]), .05, 6, .7)
        rod(n, "driftwood", (q[0], top - .1, q[1]), (q[0], top + 1.05, q[1]), .06, 6, .7); skin(n, "solid", np.array([[(p[0], top, p[1]), (p[0], top + 1.1, p[1])], [(q[0], top, q[1]), (q[0], top + 1.1, q[1])]]), 1)
    X = 4.1
    for k in range(34): x = -X + (k + .5) * 2 * X / 34; put(n, "driftwood", beam((x, top - .03, -X), (x, top - .03, X), 2 * X / 34 - .01, .07, k, up=UP), tone=g.uniform(.5, 1))
    for e in np.linspace(-X + .2, X - .2, 5): put(n, "timber", beam((-X, top - .2, e), (X, top - .2, e), .2, .24, 3, up=UP), tone=.45)
    solid(n, (0, top - .12, 0), (2 * X, .24, 2 * X)); f0 = c[0][0]
    for a, b, gap in (((X, X), (X, -X), True), ((X, -X), (-X, -X), False), ((-X, -X), (-X, X), False), ((-X, X), (X, X), False)):          # 난간. 계단이 닿는 +x 쪽은 반만
        a, b = np.array(a), np.array(b); a = a + (b - a) * (.0 if not gap else 0); b = a + (b - a) * (1 if not gap else .36)
        m = int(np.linalg.norm(b - a) / 1.0) + 1
        for k in range(m + 1): p = a + (b - a) * k / m; rod(n, "driftwood", (p[0], top, p[1]), (p[0], top + 1.05, p[1]), .06, 6, .7)
        for yy in (1.02, .55): rod(n, "driftwood", (a[0], top + yy, a[1]), (b[0], top + yy, b[1]), .05, 6, .7)
        mid = (a + b) / 2; solid(n, (mid[0], top + .55, mid[1]), (abs(b - a)[0] + .1, 1.15, abs(b - a)[1] + .1))
    from places import boards
    boards(n, 2.9, 2.9, top + 2.55, top + 4.9, g, surface="shingle", row=.36, over=.7, gable=.6)
    for s in (-1, 1): H_ = top + 2.55; put(n, "timber", beam((-3.4, H_, s * 2.7), (3.4, H_, s * 2.7), .18, .2, 4), tone=.5); [put(n, "timber", beam((e * 3.3, H_, s * 3.3), (e * 3.3, top + 4.85, 0), .12, .18, 5), tone=.5) for e in (-1, 1)]
    put(n, "timber", beam((-3.4, top + 4.75, 0), (3.4, top + 4.75, 0), .16, .2, 6), tone=.5); lantern(n, (0, top + 3.6, 0), .16); rod(n, "rope", (0, top + 4.0, 0), (0, top + 4.7, 0), .015, 4)
    put(n, "driftwood", turn(cut((2.0, .1, .7), 3, sub=2), 0, (-1.4, top + .78, -3.2)), tone=.8); [put(n, "timber", turn(cut((.1, .78, .6), 3, sub=1), 0, (-1.4 + e * .8, top + .39, -3.2)), tone=.6) for e in (-1, 1)]; put(n, "canvas", turn(cut((.8, .012, .5), 3, sub=1), .1, (-1.5, top + .84, -3.2)), tone=.9); barrel(n, (-3.1, top + .46, 2.9), seed=4)
    put(n, "iron", turn(stone((.34, .30, .34), 2, sub=3), 0, (1.9, top + 1.25, 3.3)), tone=.8); rod(n, "timber", (1.9, top, 3.3), (1.9, top + 1.15, 3.3), .07, 7)          # 봉화 그릇


def bend(n, k, sway_):
    """조각 전체를 위로 갈수록 기울이고 휜다"""
    for (p, s), parts in H.S.items():
        if p.split("@")[0] == n and s != "solid":
            for i, q in enumerate(parts): v = q[0].copy(); y = np.maximum(v[:, 1], 0); v[:, 0] += k * y ** 1.55 + sway_ * np.sin(y * .9); v[:, 2] -= k * .5 * y ** 1.4; parts[i] = (v,) + tuple(q[1:])


def witchhut():
    """마녀의 오두막: 늙은 그루터기 위에 앉은 비뚤어진 집"""
    n = "witchhut"; g = rng(1150); ringwall(n, 2.75, 11, 1.1, 3.6, g, (2, 4, 7, 9)); cone(n, (0, 3.3, 0), 3.9, 6.4, g, rows=15, tone=.8)
    for i in range(11): a = (i + .5) / 11 * TAU; p, q = pol(a, 2.8), pol(a, 3.6); put(n, "timber", beam((p[0], 2.8, p[1]), (q[0], 3.45, q[1]), .1, .12, i), tone=.5)
    for y0, r0, r1 in ((.0, 3.6, 3.25), (.55, 3.25, 3.3)): a = np.linspace(0, TAU, 41); sheet_(n, "mossbark", np.stack([np.stack([np.sin(a) * (r + .22 * np.abs(np.cos(a * 7))), np.full(41, y), np.cos(a) * (r + .22 * np.abs(np.cos(a * 7)))], -1) for y, r in ((y0 - .3 if y0 == 0 else y0, r0), (y0 + .55, r1))], 0), 2.0, np.stack([np.sin(a), 0 * a, np.cos(a)], -1)[None], tone=.8)
    a = np.linspace(0, TAU, 33); skin(n, "driftwood", np.stack([np.stack([np.sin(a) * r, np.full(33, 1.12), np.cos(a) * r], -1) for r in (0, 1.8, 3.5)], 0), 1.5, out=UP, tone=.7)
    for i in range(10):          # 뻗은 뿌리
        q = i / 10 * TAU + .32
        for k in range(5): f0, f1 = k / 5, (k + 1) / 5; p = lambda f: V(np.sin(q + .3 * f) * (3.0 + 2.8 * f), .9 * max(1 - f, 0) ** 1.6 - .12, np.cos(q + .3 * f) * (3.0 + 2.8 * f)); put(n, "mossbark", log(tuple(p(f0)), tuple(p(f1 + .03)), .42 * (1 - .75 * f0), i, sides=8, ends=k == 4)[0], tone=.8)
    for k in range(5): put(n, "driftwood", beam((-.75, .16 + k * .22, 5.0 - k * .36), (.75, .16 + k * .22, 5.0 - k * .36), .4, .09, k, up=UP), tone=.7)
    v = np.array([(-.9, -.1, 5.4), (.9, -.1, 5.4), (.9, 1.14, 3.3), (-.9, 1.14, 3.3)]); put(n, "solid", (v, np.array([(0, 1, 2), (0, 2, 3)]), v[:, [0, 2]], np.tile(UP, (4, 1)), np.ones(4))); [solid(n, (0, .5, 0), (5.2, 1.24, 5.2), q) for q in (0, np.pi / 4)]
    c = (1.5, 3.9, -1.4); put(n, "oldrock", log((c[0], c[1], c[2]), (c[0] + .1, 7.6, c[2]), .36, 3, sides=9)[0], tone=.6); [put(n, "oldrock", turn(block((.42, .28, .34), i, sub=2), i, (c[0] + np.cos(i * 1.3) * .28, 4.6 + .22 * i, c[2] + np.sin(i * 1.3) * .28)), tone=g.uniform(.5, .9)) for i in range(15)]
    for i in range(16): q = -1.3 + i * .05 + (.0 if i < 8 else 1.9); p = pol(q, 3.35); put(n, ("leafy", "bloom", "straw", "leafy")[i % 4], turn(stone((.11, .40, .11), i % 5, sub=2), i, (p[0], 2.75, p[1])), tone=g.uniform(.5, 1.2)); rod(n, "rope", (p[0], 2.9, p[1]), (p[0], 3.25, p[1]), .008, 4)
    for i in range(5): p = pol(.55 + i * .11, 3.45); rod(n, "rope", (p[0], 2.6 - .1 * (i % 2), p[1]), (p[0], 3.3, p[1]), .006, 4); put(n, "bone", turn(stone((.10, .13, .12), i, sub=2), i, (p[0], 2.5 - .1 * (i % 2), p[1])), tone=1)
    p = pol(.42, 3.3); lantern(n, (p[0], 3.0, p[1]), .13); bend(n, .012, .05)
    for i in range(18): q = g.uniform(0, TAU); r = g.uniform(3.9, 5.6); shroom(n, (np.sin(q) * r, -.03, np.cos(q) * r), g.uniform(.15, .5), g.uniform(.1, .28), 1160 + i, .2, 10, i % 3 == 0, "cap" if i % 3 else "mushcap")


def cauldron():
    """세 발에 건 솥과 숯불, 곁의 탁자"""
    n = "cauldron"; g = rng(1170)
    for i in range(3): q = i / 3 * TAU; rod(n, "driftwood", (np.cos(q) * 1.15, -.1, np.sin(q) * 1.15), (0, 2.25, 0), .05, 7, .7)
    rod(n, "iron", (0, 1.15, 0), (0, 2.2, 0), .015, 5, .8); ring(n, "iron", (0, .42, 0), [(.05, 0), (.34, .05), (.50, .24), (.52, .44), (.43, .62), (.48, .68), (.44, .66), (.40, .55)], 22, .9); ring(n, "brew", (0, .96, 0), [(.43, .0), (.01, .01)], 20, 1); rod(n, "driftwood", (.1, .8, .1), (.5, 1.7, .35), .022, 6)
    for i in range(11): q = i / 11 * TAU; put(n, "rock", turn(block((.34, .24, .26), i, sub=2), -q, (np.cos(q) * .78, .06, np.sin(q) * .78)), tone=g.uniform(.4, .8))
    for i in range(7): q = i * .9; rod(n, "char", (np.cos(q) * .6, .06, np.sin(q) * .6), (-np.cos(q) * .1, .16, 0), .05, 6, .8)
    skin(n, "ember", np.array([[(-.42, .11, -.42), (-.42, .11, .42)], [(.42, .11, -.42), (.42, .11, .42)]]), 1, out=UP, tone=1, uv=np.array([[[0, .8], [0, .5]], [[1, .8], [1, .5]]]))
    put(n, "driftwood", turn(cut((1.7, .09, .7), 3, sub=2), .1, (2.1, .78, -.4)), tone=.7); [rod(n, "driftwood", (2.1 + e * .7, -.1, -.4 + f * .25), (2.1 + e * .68, .76, -.4 + f * .22), .05, 6) for e in (-1, 1) for f in (-1, 1)]; solid(n, (2.1, .4, -.4), (1.7, .85, .7), .1); solid(n, (0, .5, 0), (1.1, 1.1, 1.1))
    for i in range(7): x = 1.5 + i * .19; put(n, ("clay", "flower", "leafy", "bone", "grape")[i % 5], turn(stone((.13, .17 + .05 * (i % 3), .13), i, sub=2), i, (x, .91, -.4 + .18 * (-1) ** i)), tone=g.uniform(.7, 1.2))


def logpile():
    """쌓아 둔 통나무"""
    n = "logpile"; g = rng(1180)
    for r, m in enumerate((6, 5, 4, 2)):
        for i in range(m): R = g.uniform(.38, .46); z = (i - (m - 1) / 2) * .92; y = .42 + r * .78; x0, x1 = -4.2 + g.uniform(-.3, .3), 4.2 + g.uniform(-.3, .3); put(n, "mossbark", log((x0, y, z), (x1, y, z), R, r * 7 + i, sides=14, ends=False)[0], tone=g.uniform(.7, 1.1)); [endcap(n, x, y, z, R * .99, e, g.uniform(.8, 1.1)) for x, e in ((x0, -1), (x1, 1))]
    for e in (-1, 1):
        for x in (-2.8, 2.8): rod(n, "timber", (x, -.5, e * 2.95), (x, 1.9, e * 2.95), .1, 8)
    solid(n, (0, .8, 0), (8.6, 1.8, 5.6)); solid(n, (0, 2.2, 0), (8.5, 1.5, 3.0))


def sawpit():
    """큰 통나무를 켜는 틀과 지붕"""
    n = "sawpit"; g = rng(1190); from_ = -5.5
    for x in (-3.6, 0, 3.6):
        for z in (-2.6, 2.6): put(n, "timber", log((x, -.6, z), (x, 3.5, z), .16, int(x + z), sides=10)[0], tone=.6); solid(n, (x, 1.6, z), (.35, 4, .35))
        put(n, "timber", beam((x, 3.45, -2.9), (x, 3.45, 2.9), .18, .22, 2), tone=.55)
    from places import boards
    boards(n, 3.9, 2.7, 3.5, 5.4, g, surface="shingle", row=.38, over=.7, gable=.5); put(n, "timber", beam((-4.3, 5.25, 0), (4.3, 5.25, 0), .16, .2, 6), tone=.5)
    for x in (-2.2, 2.2): put(n, "timber", beam((x, .1, -1.2), (x + .0, 1.5, .2), .18, .2, 1), tone=.5); put(n, "timber", beam((x, .1, 1.2), (x, 1.5, -.2), .18, .2, 2), tone=.5); put(n, "timber", beam((x, 1.25, -1.0), (x, 1.25, 1.0), .2, .2, 3), tone=.5)
    put(n, "mossbark", log((-4.6, 1.85, 0), (4.4, 1.85, 0), .56, 9, sides=18, ends=False)[0], tone=.95); [endcap(n, x, 1.85, 0, .55, e) for x, e in ((-4.6, -1), (4.4, 1))]; put(n, "chalet", turn(cut((4.6, .50, 1.14), 3, sub=2), 0, (-2.3, 2.18, 0)), tone=1.1); solid(n, (0, 1.5, 0), (9, 2.0, 1.2))
    skin(n, "iron", np.array([[(.05, .7, -.1), (.05, 3.0, -.1)], [(.05, .7, .16), (.05, 3.0, .16)]]), 1, out=V(1, 0, 0), tone=1.2); skin(n, "iron", np.array([[(.04, .7, -.1), (.04, 3.0, -.1)], [(.04, .7, .16), (.04, 3.0, .16)]]), 1, out=V(-1, 0, 0), tone=1.2); [rod(n, "driftwood", (.05, y, -.35), (.05, y, .4), .035, 6) for y in (.7, 3.0)]
    for i in range(9): put(n, "chalet", beam((5.6 + .02 * i, .08 + i * .07, -1.6), (5.6 - .03 * i, .08 + i * .07, 2.4), .42, .055, i), tone=g.uniform(.8, 1.25))
    for i in range(150): q, r = g.uniform(0, TAU), 1.9 * np.sqrt(g.random()); put(n, "chalet", turn(cut((.10, .02, .05), i % 9, sub=0) if False else block((.12, .03, .06), i % 9, sub=1), g.uniform(0, 3), (np.cos(q) * r, .03 + .28 * max(0, 1 - r / 1.4), np.sin(q) * r)), tone=g.uniform(.9, 1.4))


def giantstump():
    """베어 낸 거목의 그루터기. 도끼가 박혀 있다"""
    n = "giantstump"; g = rng(1200); a = np.linspace(0, TAU, 49); R = lambda y: 2.1 + 1.5 * np.exp(-max(y, 0) / .5); lob = .16 * np.cos(a * 7 + 1) + .09 * np.cos(a * 15); P = np.array([[(np.sin(q) * (R(y) * (1 + l * min(1.6, .5 + 1.5 * np.exp(-max(y, 0) / .6)))), y, np.cos(q) * (R(y) * (1 + l * min(1.6, .5 + 1.5 * np.exp(-max(y, 0) / .6))))) for q, l in zip(a, lob)] for y in (-.4, 0, .25, .6, 1.0, 1.35)]); P[-1, :, 1] += .05 * np.sin(a * 9); v, t, uv, nn, s = cloth(P, 1, None); O = (P * [1, 0, 1]).reshape(-1, 3); nn = np.where((nn * O).sum(1, keepdims=True) < 0, -nn, nn); put(n, "mossbark", (v, H.fix(v, t, nn), np.stack(np.broadcast_arrays(a[None] * 2.3 / 1.5, P[..., 1] / 1.5), -1).reshape(-1, 2), nn, s), tone=.95)
    Q = np.stack([P[-1] * [f, 1, f] + [0, .02 * (1 - f), 0] for f in (1, .5, .02)], 0); uv = np.stack([.5 + Q[..., 0] / 4.9, .5 + Q[..., 2] / 4.9], -1); skin(n, "logend", Q, 1, out=UP, tone=1.1, uv=uv); [solid(n, (0, .5, 0), (3.6, 1.75, 3.6), q) for q in (0, np.pi / 4)]
    rod(n, "driftwood", (.4, 1.45, .3), (1.25, 2.05, .75), .028, 7, .9); put(n, "iron", turn(cut((.09, .30, .24), 2, sub=2), .5, (.42, 1.46, .31)), tone=1.3)


def loghaul():
    """통나무를 끄는 수레"""
    n = "loghaul"; g = rng(1210)
    for x in (-2.2, 2.2):
        for e in (-1, 1): wheel(n, V(x, .62, e * 1.05), .62, 0, 0)
        put(n, "timber", beam((x, .62, -1.1), (x, .62, 1.1), .14, .16, 2), tone=.5); put(n, "timber", beam((x, .82, -.8), (x, .82, .8), .2, .2, 3), tone=.5)
    put(n, "timber", beam((-2.6, .74, 0), (4.6, .70, 0), .16, .16, 4), tone=.55); put(n, "mossbark", log((-4.0, 1.42, 0), (3.6, 1.42, 0), .52, 5, sides=16, ends=False)[0], tone=.9); [endcap(n, x, 1.42, 0, .51, e) for x, e in ((-4.0, -1), (3.6, 1))]; solid(n, (0, .95, 0), (7.6, 1.9, 1.7))
    for x in (-2.0, 1.9):
        b = np.linspace(-.6, np.pi + .6, 9); [rod(n, "rope", (x, 1.42 + np.sin(b[i]) * .55, np.cos(b[i]) * .55), (x, 1.42 + np.sin(b[i + 1]) * .55, np.cos(b[i + 1]) * .55), .03, 5) for i in range(8)]


def rottree():
    """검게 썩어 죽은 나무. 가지는 비틀렸고 검은 진이 흐른다"""
    n = "rottree"; g = rng(1220)
    import giant
    class Rot(giant.Giant):
        def walk(self, at, way, long, r0, r1, wild, rise, step=.5): return oak.Tree.walk(self, at, way, long, r0, r1, wild, rise, step)          # 줄기도 비틀린다
    t = Rot(seed=61, high=17., r=1.45, fork=6, spread=1.15, limb=12., rise=.0, wild=.34, flare=1.6, lean=.05, low=0); w = t.wood(14, .12, 1); w = list(w); K = .40; w[0] = w[0] * K; w[2] = w[2] * 1.0; w[4][:, 2] = .8; RAW(n, "rotwood", *w); print("  썩은 나무", len(w[1]), w[0].max(0).round(1)); solid(n, (0, 3, 0), (1.3, 7, 1.3))
    b = w[0]; low = b[(b[:, 1] > .8) & (b[:, 1] < 7)]
    for i in range(22): p = low[g.integers(len(low))]; o = np.array([p[0], 0, p[2]]); o /= np.linalg.norm(o) + 1e-6; L = g.uniform(.25, .9); rod(n, "ooze", p - o * .03, p - o * .035 - UP * L, g.uniform(.02, .05), 6, 1)          # 검은 진


def rotpool():
    """검은 물웅덩이와 부푼 혹"""
    n = "rotpool"; g = rng(1230); a = np.linspace(0, TAU, 33); w = 1 + .22 * np.cos(2 * a + 1) + .12 * np.cos(5 * a); skin(n, "ooze", np.stack([np.stack([np.cos(a) * r * w, np.full(33, .07 - .03 * (r > 2.8)), np.sin(a) * r * w], -1) for r in (0, 1.5, 2.7, 3.1)], 0), 2, out=UP, tone=1)
    for i in range(26): q, r = g.uniform(0, TAU), g.uniform(2.4, 3.8); s = g.uniform(.15, .6); put(n, "rotwood" if i % 3 else "ooze", turn(stone((s * 1.3, s, s * 1.2), i % 9, sub=3), i, (np.cos(q) * r, s * .15, np.sin(q) * r)), tone=g.uniform(.6, 1.1))
    for i in range(12): q = g.uniform(0, TAU); r = g.uniform(2.2, 3.6); shroom(n, (np.cos(q) * r, 0, np.sin(q) * r), g.uniform(.2, .55), g.uniform(.1, .25), 1240 + i, .25, 9, False, "rotwood")


def drownhouse():
    """물에 잠긴 집. 바닥은 물 밑 4.4m, 지붕은 반쯤 벗겨졌다"""
    n = "drownhouse"; g = rng(1250); X, Z, y1, ridge = 4.6, 3.3, 4.1, 7.6
    for s in (Side((-X, Z), (X, Z), (0, 1)), Side((X, -Z), (-X, -Z), (0, -1)), Side((X, Z), (X, -Z), (1, 0)), Side((-X, -Z), (-X, Z), (-1, 0))):
        P = np.array([[s.at(t, y, .04 * np.sin(t * 3 + y * 2)) for y in np.linspace(-.5, y1, 7)] for t in np.linspace(0, s.L, 12)]); skin(n, "oldwall", P, 2.3, out=s.o3, tone=.8); skin(n, "dark", P - s.o3 * .2, 2.3, out=-s.o3, tone=.4); bar(n, s, 0, y1, s.L, y1, .24, .2, 3, .45, off=.03)
        for t in (s.L * .28, s.L * .72): skin(n, "dark", np.array([[s.at(t - .4, 2.3, .06), s.at(t - .4, 3.4, .06)], [s.at(t + .4, 2.3, .06), s.at(t + .4, 3.4, .06)]]), 1, out=s.o3, tone=.05)
    for e in (-1, 1): s = Side((e * X, e * Z), (e * X, -e * Z), (e, 0)); planked(n, s, y1, ridge, g, top=lambda t: y1 + (ridge - y1) * (1 - abs(2 * t - 1)) - g.uniform(0, .25), surface="driftwood")
    for i in range(11):          # 드러난 서까래
        x = -X + .2 + i * (2 * X - .4) / 10
        for e in (-1, 1): g.random() > .1 and put(n, "driftwood", beam((x, y1 - .15, e * (Z + .55)), (x + g.normal(0, .05), ridge - .05, 0), .12, .16, i), tone=g.uniform(.35, .6))
    put(n, "driftwood", beam((-X - .5, ridge, 0), (X + .5, ridge - .12, 0), .18, .2, 4), tone=.5); rows = 11; gone = [(-2.4, .55, 1.5, 1), (2.9, .8, 1.3, 1), (1.0, .35, 1.9, -1), (-3.6, .85, 1.2, -1), (.2, .9, .9, 1)]
    for e in (-1, 1):
        for j in range(rows):
            f0, f1 = j / rows, min(1, (j + 1.35) / rows)
            for i in range(40):
                x = -X - .4 + (i + .5) * (2 * X + .8) / 40; f = (f0 + f1) / 2
                if any(s == e and ((x - a) / w) ** 2 + ((f - b) * 2.2 / w) ** 2 < 1 + g.uniform(-.25, .25) for a, b, w, s in gone) or g.random() < .05: continue
                p = lambda f, up: (x + g.normal(0, .01), y1 - .2 + (ridge - y1 + .2) * f + up, e * (Z + .7) * (1 - f)); put(n, "mossshingle", beam(p(f0, .15), p(f1, .10), .26, .035, i * 3 + j, up=V(0, .8, e)), tone=g.uniform(.5, 1.05))
    for s in (-1, 1): solid(n, (0, (y1 + ridge) / 2, s * Z * .35), (2 * X, ridge - y1, Z * .8))
    solid(n, (0, 2, 0), (2 * X, 4.2, 2 * Z)); put(n, "oldrock", log((2.6, 3.9, -1.1), (2.6, 8.4, -1.1), .48, 3, sides=8)[0], tone=.5); [put(n, "oldrock", turn(block((.5, .34, .46), i, sub=2), i * .8, (2.6 + np.cos(i * 1.57 + .4 * (i // 4)) * .36, 6.9 + .32 * (i // 4), -1.1 + np.sin(i * 1.57 + .4 * (i // 4)) * .36)), tone=g.uniform(.45, .85)) for i in range(19)]


def drownbell():
    """물 위로 반만 솟은 예배당의 종탑. 종은 아직 매달려 있다. 물은 4.4m"""
    n = "drownbell"; g = rng(1260); R, T_ = 2.7, .75; c = [(-R, R), (R, R), (R, -R), (-R, -R)]
    for i in range(4): pierced(n, c[i], c[(i + 1) % 4], [13.6, 13.9, 13.5], T_, [(R, .78, 9.3, 11.6), (R, .30, 5.6, 6.7)], 1261 + i)
    for (x, z) in c:
        for y in np.arange(-.4, 13.7, .62): put(n, "oldwall", turn(block((1.0, .58, 1.0), int(g.integers(999)), sub=2), g.normal(0, .03), (x * .97, y + .3, z * .97)), tone=g.uniform(.6, .95))
    for y in (8.7, 13.7): put(n, "oldrock", turn(block((6.7, .34, 6.7), int(y), sub=4), 0, (0, y, 0)), tone=.7) if y > 9 else [put(n, "oldrock", beam((c[i][0] * 1.12, y, c[i][1] * 1.12), (c[(i + 1) % 4][0] * 1.12, y, c[(i + 1) % 4][1] * 1.12), .3, .3, i), tone=.7) for i in range(4)]
    a = np.linspace(0, TAU, 5) + np.pi / 4
    for e in range(4):          # 네모진 뾰족지붕
        p0, p1 = [V(np.sin(a[e + k]) * 4.9, 13.8, np.cos(a[e + k]) * 4.9) for k in (0, 1)]; ap = V(.25, 20.4, -.1)
        for j in range(17):
            f0, f1 = j / 17, min(1, (j + 1.4) / 17); m = max(2, int(6.9 * (1 - f0) / .34)); o = np.cross(p1 - p0, ap - p0); o /= np.linalg.norm(o); o = o if o[1] > 0 else -o
            for i in range(m):
                t = (i + .5) / m
                if g.random() < .06 or (e == 1 and .25 < f0 < .55 and t > .5): continue
                b = lambda f: (p0 + (p1 - p0) * t) * (1 - f) + ap * f; put(n, "mossshingle", beam(b(f0) + o * .10, b(f1) + o * .05, 6.9 * (1 - f0) / m * 1.08, .04, i + j, up=o), tone=g.uniform(.5, 1.05))
        sheet_(n, "dark", np.array([[p0 * (1 - f) + ap * f, p1 * (1 - f) + ap * f] for f in (0, .5, .98)]), 2, -V(*((p0 + p1) / 2 * [1, 0, 1])), tone=.3)
    rod(n, "iron", (.25, 20.2, -.1), (.25, 22.3, -.1), .05, 7, .8); rod(n, "iron", (-.3, 21.6, -.1), (.8, 21.6, -.1), .045, 7, .8)
    put(n, "timber", beam((-2.5, 12.6, 0), (2.5, 12.6, 0), .3, .34, 3), tone=.5); ring(n, "bronze", (0, 10.6, 0), [(.92, 0), (.86, .05), (.72, .35), (.60, .8), (.55, 1.15), (.42, 1.42), (.12, 1.52), (.1, 1.95)], 26, .9); rod(n, "iron", (0, 10.45, 0), (0, 11.8, 0), .05, 6); put(n, "iron", turn(stone((.24, .3, .24), 2, sub=2), 0, (0, 10.5, 0)), tone=.8)
    put(n, "driftwood", turn(cut((5.0, .12, 5.0), 3, sub=3), 0, (0, 9.1, 0)), tone=.6); solid(n, (0, 9.1, 0), (5, .2, 5)); [solid(n, (e * 2.55, 4, 0), (.8, 10.4, 5.6)) or solid(n, (0, 4, e * 2.55), (5.6, 10.4, .8)) for e in (-1, 1)]
    for i in range(26): q = i * .24; rod(n, "rope", (.5 + .1 * np.sin(q), 9.2 - .22 * i, 2.95), (.5 + .1 * np.sin(q + .24), 9.2 - .22 * (i + 1), 2.95 + .002 * i), .03, 5) if i < 22 else None          # 창에서 드리운 밧줄


def bloomring():
    """하얀 사슴의 빈터: 가운데의 맑은 샘과 이끼 낀 돌, 둘레의 꽃"""
    n = "bloomring"; g = rng(1270); a = np.linspace(0, TAU, 33); f = np.linspace(0, 1, 4)[:, None]; w = 1 + .1 * np.cos(3 * a)[None]; skin(n, "pool", np.stack(np.broadcast_arrays(np.cos(a)[None] * f * 3.0 * w, .10 + 0 * f * a[None], np.sin(a)[None] * f * 2.5 * w), -1), 1, out=UP)
    for i in range(34): q = i / 34 * TAU; r = 3.05 * (1 + .1 * np.cos(3 * q)) + .1 * np.sin(i * 5); s = g.uniform(.35, .8); put(n, "mossy", turn(stone((s * 1.4, s * .8, s), i % 11, sub=3), g.uniform(0, 3), (np.cos(q) * r, .05, np.sin(q) * r * .84)), tone=g.uniform(.8, 1.05))
    put(n, "mossy", crag((3.2, 3.4, 2.2), 1271, .4, (-.4, .9, -3.9)), tone=1); solid(n, (-.4, 1, -3.9), (2.5, 3, 1.8)); put(n, "mossy", crag((1.9, 1.7, 1.6), 1272, 1.4, (1.9, .3, -3.6)), tone=.95)
    for i in range(520):
        q, r = g.uniform(0, TAU), 3.7 + 12 * g.random() ** .8; x, z = np.cos(q) * r, np.sin(q) * r; h = g.uniform(.18, .55); col = ("bloom", "petal", "petal", "gold_f", "petal")[int((np.sin(x * .5) + np.cos(z * .43) + 2 + g.uniform(-.5, .5)) * 1.1) % 5]; k = g.uniform(.05, .10); d = V(g.normal(0, .07), 0, g.normal(0, .07)); rod(n, "leafy", (x, -.05, z), (x + d[0], h, z + d[2]), .006, 3, .9, far=False); c = V(x, h, z) + d; b = np.linspace(0, TAU, 6)
        v = np.vstack([c - UP * k * .35, np.stack([c[0] + np.cos(b[:5] + i) * k, np.full(5, c[1] + k * .25), c[2] + np.sin(b[:5] + i) * k], -1)]); t = np.array([(0, 1 + j, 1 + (j + 1) % 5) for j in range(5)]); nn = np.tile(UP, (6, 1)); put(n, col, (v, H.fix(v, t, nn), v[:, [0, 2]], nn, np.r_[.5, np.ones(5)]), tone=g.uniform(.8, 1.2))


def bearbones():
    """곰의 굴 앞: 뼈, 발톱에 긁힌 나무"""
    n = "bearbones"; g = rng(1280)
    for i in range(26): x, z, q, l = g.uniform(-3, 3), g.uniform(-2.5, 2.5), g.uniform(0, 3), g.uniform(.15, .5); rod(n, "bone", (x, .05, z), (x + np.cos(q) * l, .08, z + np.sin(q) * l), g.uniform(.018, .035), 6, .9)
    for k in range(6): a = np.linspace(.1, 2.6, 8); x = -.8 + k * .28; [rod(n, "bone", (x, .05 + np.sin(a[i]) * .5, np.cos(a[i]) * .42), (x, .05 + np.sin(a[i + 1]) * .5, np.cos(a[i + 1]) * .42), .024, 5, .9) for i in range(7)]
    put(n, "mossbark", log((3.4, -.4, -1.2), (3.2, 4.2, -1.4), .42, 7, sides=14)[0], tone=.9); solid(n, (3.3, 1.9, -1.3), (.9, 4.4, .9))
    for i in range(5): x = 3.16 + i * .11; rod(n, "chalet", (x, 2.5 + .05 * i, -.93), (x + .05, 1.5 + .05 * i, -.88), .02, 5, 1.3)


WILD = [motherwood, motherin, fallen, webgate_a, webgate_b, cocoons, shroom_a, shroom_b, shroom_c, stoneface, treewatch, witchhut, cauldron, logpile, sawpit, giantstump, loghaul, rottree, rotpool, drownhouse, drownbell, bloomring, bearbones]
FARS = ["treewatch", "witchhut", "sawpit", "drownhouse", "drownbell"]
