"""깃털이 난 큰 짐승 둘: 그리핀과 칼깃새. 살은 늑대처럼 덩어리로 빚고, 깃은 한 장 한 장 얇은 판으로 심는다.

gv python plumed.py griffin|bladebird|cockatrice <작업 폴더>        그다음 bv python wolf_build.py <작업 폴더> <출력.glb>
그리핀은 어깨 높이 약 0.8m로 빚어 게임에서 키우고, 칼깃새는 제 크기(등 높이 1.5m, 머리 2.3m)로 빚는다.
날개는 뼈마다 깃의 묶음(부채)을 따로 달아, 접으면 깃이 모두 뒤로 눕는다.
"""
import sys
import numpy as np
WHAT, B = sys.argv[1:3]
sys.argv[1:] = [B]
from wolf_body import ball, cone, cut, join, mesh, slope, V          # noqa: E402
from kit import Kit, norm, noise, step                              # noqa: E402
import fast_simplification as fs                                     # noqa: E402

g = np.random.default_rng(11)
UP = V(0, 1, 0)
half = lambda q: np.concatenate([np.abs(q[..., :1]), q[..., 1:]], -1)
near = lambda p, a, b: np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)


def hug(fn, v, n):
    s = np.ones(len(v))
    for h in (.01, .03, .08): s -= .24 * np.clip(1 - fn(v + n * h) / h, 0, 1)
    return np.clip(s, .22, 1)


def skin(fn, lo, hi, st, count):
    v, f = mesh(fn, V(*lo), V(*hi), st)
    if len(f) > count: v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - count / len(f))
    k, f = np.unique(f, return_inverse=True); v, f = v[k].astype(float), f.reshape(-1, 3); return v, f, slope(fn, v, st * .4)


def tube(line, r, n=8, flat=1.):
    line = np.asarray(line, float); r = np.broadcast_to(r, len(line)); t = norm(np.gradient(line, axis=0)); u = norm(np.cross(t, [.31, .2, .93])); w = np.cross(t, u); a = np.linspace(0, 2 * np.pi, n + 1)
    o = np.cos(a)[None, :, None] * u[:, None] + np.sin(a)[None, :, None] * w[:, None] * flat; v = (line[:, None] + o * r[:, None, None]).reshape(-1, 3); m = n + 1
    i = (np.arange(len(line) - 1)[:, None] * m + np.arange(n)[None]).ravel(); f = np.r_[np.stack([i, i + 1, i + m + 1], 1), np.stack([i, i + m + 1, i + m], 1)]; return v, f, norm(o.reshape(-1, 3)), np.stack([np.tile(np.linspace(0, 1, m), len(line)), np.repeat(np.linspace(0, 1, len(line)), m)], 1)


def feathers(K, name, p, d, n, L, W, col, tip, w, seg=4, droop=.10, cup=.16, point=.5, root=.45, wave=0.):
    """깃 여러 장. p 뿌리, d 뻗는 쪽, n 윗면, L 길이, W 폭, col 뿌리 쪽 빛깔, tip 끝 쪽 빛깔, point 끝이 뾰족한 정도(0 둥긂)"""
    k = len(p); d = norm(d); n = norm(n - d * (n * d).sum(1, keepdims=True)); s = np.cross(d, n); t = np.linspace(0, 1, seg + 1)
    prof = np.where(t < .5, root + (1 - root) * np.sin(np.pi * t), 1.) * np.sqrt(np.clip(1 - np.clip((t - .52) / .48, 0, 1) ** (2.6 - 1.4 * point), 0, 1)); prof[-1] = .10 * (1 - point) + .02
    L, W = np.broadcast_to(L, k)[:, None, None], np.broadcast_to(W, k)[:, None, None]; T = t[None, :, None]
    mid = p[:, None] + d[:, None] * L * T - n[:, None] * L * droop * T ** 2 + s[:, None] * L * wave * np.sin(T * 3)
    e = s[:, None] * W * .5 * prof[None, :, None]; low = n[:, None] * W * cup * prof[None, :, None]
    P = np.stack([mid - e - low, mid, mid + e - low], 2)                                         # k, seg+1, 3
    N0 = norm(n[:, None] + d[:, None] * 2 * droop * T); N_ = np.stack([norm(N0 - s[:, None] * .45), N0, norm(N0 + s[:, None] * .45)], 2)
    r = (seg + 1) * 3; b = (np.arange(k)[:, None, None] * r + np.arange(seg)[None, :, None] * 3 + np.arange(2)[None, None]).ravel(); F = np.r_[np.stack([b, b + 1, b + 4], 1), np.stack([b, b + 4, b + 3], 1)]
    U = np.stack(np.broadcast_arrays(np.array([0, .5, 1.])[None, None] , t[None, :, None] + g.integers(0, 50, k)[:, None, None]), -1).reshape(-1, 2)
    m = np.clip((T - .25) / .6, 0, 1)[..., None]; c = (col[:, None, None] * (1 - m) + tip[:, None, None] * m) * g.uniform(.86, 1.12, (k, 1, 1, 1)); c = np.broadcast_to(c, (k, seg + 1, 3, 3)).reshape(-1, 3)
    ao = np.broadcast_to(.42 + .58 * np.clip(T * 1.9, 0, 1), (k, seg + 1, 3)).reshape(-1, 1)
    o = K.parts.setdefault(name, [[], [], [], [], [], [], 0])
    for q, a in enumerate((P.reshape(-1, 3), F + o[6], U, N_.reshape(-1, 3), np.c_[c, ao], np.repeat(w, r, 0))): o[q].append(a)
    o[6] += k * r


def plumage(K, name, v, f, n, w, dens, flow, size, color, lift=.16, keep=None, **more):
    """살갗을 덮는 겹깃. size(p) → 길이, 폭. color(p, n) → 뿌리, 끝"""
    p, nn, ww = K.scatter(v, f, n, dens, [w]); d = flow(p, nn); d = d - nn * (d * nn).sum(1, keepdims=True); d = norm(norm(d) + g.normal(0, .07, (len(p), 3)) + nn * lift)
    L, W = size(p); L = L * g.uniform(.85, 1.15, len(p)); a, b = color(p, nn); feathers(K, name, p - nn * .003, d, nn, L, W, a, b, ww, **{**dict(seg=3, droop=.14, cup=.10, point=.25, root=.7), **more}); print(name, len(p))


def claw(K, name, base, way, long, r, w, col, curl=.55):
    way = norm(V(*way)); t = np.linspace(0, 1, 7); line = base + way * long * t[:, None] - UP * long * curl * t[:, None] ** 2; v, f, n, uv = tube(line, r * (1 - t ** 1.5) + .0006, 7); K.solid(name, v, f, n, np.c_[np.tile(col, (len(v), 1)) * (.7 + .6 * np.repeat(t, 8))[:, None], np.full(len(v), .9)], np.repeat(w[None], len(v), 0), uv)


def griffin():
    BROWN, GOLD, PALE, SLATE, TAWNY = V(.046, .027, .015), V(.235, .125, .042), V(.52, .43, .29), V(.026, .023, .023), V(.235, .135, .058); YEL, HORN = V(.30, .195, .050), V(.030, .026, .024)
    HEAD, BIG = V(0, .990, .490), 1.42
    J = [("root", V(0, .62, -.42), None), ("spine_1", V(0, .64, -.24), "root"), ("spine_2", V(0, .655, -.04), "spine_1"), ("chest", V(0, .67, .14), "spine_2"), ("neck_1", V(0, .74, .285), "chest"), ("neck_2", V(0, .870, .395), "neck_1"), ("head", HEAD, "neck_2"), ("jaw", HEAD + V(0, -.020, .055) * BIG, "head")]
    T_ = [V(0, .645, -.60), V(0, .585, -.70), V(0, .495, -.78), V(0, .405, -.86), V(0, .345, -.96), V(0, .33, -1.08)]
    J += [(f"tail_{i}", T_[i], "root" if i == 0 else f"tail_{i - 1}") for i in range(5)]
    FORE = [("scapula", V(.065, .71, .20)), ("arm", V(.108, .52, .315)), ("forearm", V(.112, .41, .195)), ("wrist", V(.108, .175, .235)), ("paw", V(.108, .045, .245))]; HIND = [("thigh", V(.085, .60, -.44)), ("shin", V(.120, .395, -.325)), ("hock", V(.105, .195, -.525)), ("foot", V(.105, .050, -.475))]
    W = [V(.085, .755, .175), V(.40, .815, .030), V(.80, .865, .175), V(1.10, .865, .085)]
    fan = {"ter": ("wing_a", W[0] * .35 + W[1] * .65), "sec_0": ("wing_b", W[1] * .78 + W[2] * .22), "sec_1": ("wing_b", W[1] * .30 + W[2] * .70), "pri_0": ("wing_c", W[2] + [.04, 0, -.01]), "pri_1": ("wing_c", W[2] * .55 + W[3] * .45), "pri_2": ("wing_c", W[3])}
    for s, sg in (("l", 1), ("r", -1)):
        M = V(sg, 1, 1)
        for chain, top, pre in ((FORE, "chest", "f"), (HIND, "root", "h")):
            up = top
            for n, p in chain: J.append((f"{n}_{s}", p * M, up)); up = f"{n}_{s}"
            J.append((f"{pre}toe_{s}", (p + [0, -.028, .075]) * M, up))
        J.append((f"ear_{s}", HEAD + V(.040 * sg, .050, -.030) * BIG, "head"))
        for i, n in enumerate("abc"): J.append((f"wing_{n}_{s}", W[i] * M, "chest" if i == 0 else f"wing_{'abc'[i - 1]}_{s}"))
        for n, (up, p) in fan.items(): J.append((f"{n}_{s}", p * M, f"{up}_{s}"))
    K = Kit(J, {"head": HEAD + [0, 0, .12], "tail_4": T_[5]}, {"root": .14, "spine_1": .13, "spine_2": .14, "chest": .15, "neck_1": .10, "neck_2": .075, "head": .07, "thigh": .09, "arm": .065, "shin": .04, "forearm": .035, "*": .02}); ID = K.id; E = np.eye(len(K.names))
    K.seg = [q for q in K.seg if not q[0].startswith(("ter", "sec", "pri", "wing"))]

    def legs(x):
        s, a, f, w, p = [q for _, q in FORE]
        d = join(cone(x, s + [.010, 0, 0], a + [0, .02, -.02], .085, .078, (.72, 1, 1)), cone(x, a + [0, .01, -.01], f + [0, .01, 0], .070, .050, (.85, 1, 1)), .05)
        d = join(d, cone(x, f, f * .45 + w * .55, .043, .027), .03); d = join(d, cone(x, f * .45 + w * .55, w, .026, .024), .02); d = join(d, ball(x, w, (.029, .030, .030)), .012); d = join(d, cone(x, w, p, .025, .027), .012)
        for dx, dz in ((-.050, .088), (.002, .118), (.052, .090), (.012, -.072)):          # 독수리의 발: 앞 셋, 뒤 하나
            tip = V(p[0] + dx, .020, p[2] + dz); m = (p + tip) / 2 + [0, .016, 0]; d = join(d, join(cone(x, p + [0, -.012, 0], m, .024, .0195), cone(x, m, tip, .0195, .0150), .010), .014); d = join(d, ball(x, m, (.0215, .0205, .0225)), .006)
        t, k, h, m = [q for _, q in HIND]
        e = join(cone(x, t + [.008, -.01, 0], k + [-.012, .025, -.010], .125, .078, (.66, 1, 1)), cone(x, t + [0, -.04, -.08], k * .45 + h * .55, .090, .038, (.62, 1, 1)), .06); e = join(e, ball(x, k, (.046, .056, .046)), .045)
        l = join(cone(x, k, k * .4 + h * .6, .058, .036, (.88, 1, 1)), cone(x, k * .4 + h * .6, h, .034, .027), .02); l = join(l, cone(x, h + [0, .045, -.022], h + [0, -.01, -.010], .015, .022), .018); l = join(l, cone(x, h, m, .031, .031), .018); e = join(e, l, .03)
        paw = ball(x, m + [0, -.014, .020], (.044, .034, .054))
        for dx, dz in ((-.032, .058), (-.011, .076), (.012, .076), (.033, .058)): paw = join(paw, ball(x, V(m[0] + dx, .023, m[2] + dz), (.0155, .019, .024)), .008)
        return d, np.maximum(join(e, paw, .02), .001 - x[..., 1])

    def body(q):
        x = half(q); d = ball(x, (0, .575, .115), (.150, .205, .30)); d = join(d, ball(x, (0, .565, .28), (.118, .155, .135)), .07)          # 깊은 가슴
        d = join(d, ball(x, (0, .605, -.17), (.112, .132, .27)), .09); d = join(d, ball(x, (0, .615, -.42), (.118, .128, .165)), .08); d = join(d, cone(x, (0, .735, .17), (0, .695, -.44), .060, .062), .08)
        d = join(d, cone(x, (0, .665, .22), (0, .80, .335), .150, .128, (.92, 1, 1)), .08); d = join(d, cone(x, (0, .80, .335), HEAD + [0, -.02, -.03], .126, .084, (.92, 1, 1)), .05); d = join(d, ball(x, (.085, .715, .16), (.065, .075, .13)), .06)          # 날개를 치는 어깨
        for i in range(5): d = join(d, cone(x, T_[i], T_[i + 1], .036 - .0045 * i, .0315 - .0045 * i), .012 if i else .05)
        a, b = legs(x); d = join(d, a, .05); return join(d, b, .055)

    H = lambda *p: HEAD + V(*p)

    def skull(q):
        x = half(q); d = ball(x, H(0, .018, .010), (.064, .060, .082)); d = join(d, cone(x, H(0, -.06, -.06), H(0, .0, .0), .066, .056), .04); d = join(d, cone(x, H(0, .010, .050), H(0, .004, .105), .046, .034), .03)
        d = join(d, cone(x, H(.046, .040, .018), H(.030, .034, .088), .016, .010), .012); d = join(d, ball(x, H(.040, -.020, .045), (.022, .026, .040)), .025); return cut(d, ball(x, H(.053, .016, .058), (.016, .013, .019)), .008)

    def upper(q):
        x = half(q); d = cone(x, H(0, .006, .080), H(0, .004, .140), .035, .028, (.80, 1, 1)); d = join(d, cone(x, H(0, .004, .140), H(0, -.022, .186), .026, .015, (.72, 1, 1)), .012); d = join(d, cone(x, H(0, -.022, .186), H(0, -.062, .193), .0135, .0025, (.75, 1, 1)), .010)
        d = join(d, cone(x, H(.022, -.014, .070), H(.010, -.020, .150), .010, .008), .010); d = np.maximum(d, -(x[..., 1] - (HEAD[1] - .024 - .05 * np.clip((x[..., 2] - HEAD[2] - .15) / .04, 0, 1)) + 0 * d)); return cut(d, ball(x, H(.026, .012, .110), (.007, .0055, .011)), .004)
    lower = lambda q: (lambda x: np.maximum(join(cone(x, H(.012, -.036, .050), H(.004, -.038, .140), .014, .0095), cone(x, H(0, -.038, .060), H(0, -.036, .158), .014, .0070), .012), x[..., 1] - (HEAD[1] - .0265)))(half(q))

    v, f, n = skin(body, (-.24, -.01, -1.12), (.24, 1.06, .56), .0095, 26000); w = K.weights(v, f, lambda q: q[:, 2] < -.55, lambda q, s: np.zeros(len(q)), lambda q: np.zeros(len(q)), 16); ao = hug(body, v, n)
    k = noise(v, 9.) * .5 + noise(v, 23.) * .5; c = TAWNY * (1 + .16 * k)[:, None]; low = step(.15, -.75, n[:, 1]) * step(.38, .50, v[:, 1]); c = c * (1 - .0 * low[:, None]) + (V(.46, .36, .22) - c) * (.55 * low)[:, None]
    spine = step(.045, .0, np.abs(v[:, 0])) * step(.4, .9, n[:, 1]); c = c * (1 - .45 * spine[:, None]); ends = step(.20, .05, v[:, 1]) * (v[:, 2] < -.2); c = c * (1 - .35 * ends[:, None]); tail = step(-.95, -1.05, v[:, 2]); c = c * (1 - .7 * tail[:, None])
    front = (v[:, 2] > .02) & (v[:, 1] < .40) & (np.abs(v[:, 0]) > .05); leg = front[f].all(1); uvs = np.stack([np.arctan2(v[:, 0] - np.sign(v[:, 0]) * .11, v[:, 2] - .23) * .5, v[:, 1] * 3.4], 1)
    K.solid("coat", v, f[~leg], n, np.c_[c, ao], w, np.stack([v[:, 2] * 1. + v[:, 1] * .35, np.arctan2(v[:, 0], v[:, 1] - .6) * .2], 1)); mix_ = step(.40, .33, v[:, 1])[:, None]; K.solid("scute", v, f[leg], n, np.c_[(c * (1 - mix_) + YEL * (1 + .15 * k)[:, None] * mix_), ao], w, uvs)
    hv, hf, hn = skin(skull, (-.10, .90, .36), (.10, 1.12, .62), .0042, 5200); one = lambda m, b: np.repeat(E[ID[b]][None], m, 0); hc = np.tile(PALE * .8, (len(hv), 1)); K.solid("coat", hv, hf, hn, np.c_[hc, hug(skull, hv, hn)], K.weights(hv, hf, lambda q: np.zeros(len(q), bool), lambda q, s: np.zeros(len(q)), lambda q: np.zeros(len(q)), 6), hv[:, :2] * 2)
    for fn, lo, hi, b, cnt in ((upper, (-.05, -.10, .03), (.05, .06, .21), "head", 3200), (lower, (-.04, -.07, .02), (.04, .0, .18), "jaw", 1200)):
        bv, bf, bn = skin(fn, HEAD + lo, HEAD + hi, .0026, cnt); z = bv[:, 2] - HEAD[2]; cere = step(.112, .098, z)[:, None]; K.solid("horn", bv, bf, bn, np.c_[YEL * 1.1 * cere + (HORN + V(.16, .14, .11) * step(.15, .10, z)[:, None]) * (1 - cere), np.full(len(bv), .9)], one(len(bv), b), np.stack([z * 4, bv[:, 1] * 3], 1))
    K.eye(H(.0475, .0165, .0585), .0150, (.80, .06, .60))

    for s, sg in (("l", 1), ("r", -1)):
        M = V(sg, 1, 1)
        for (q, pre), cl in (((FORE[4][1], "ftoe"), ((-.050, .088), (.002, .118), (.052, .090), (.012, -.072))), ((HIND[3][1], "htoe"), ((-.032, .080), (-.011, .098), (.012, .098), (.033, .080)))):
            for dx, dz in cl: big = pre == "ftoe"; claw(K, "horn", (V(q[0] + dx, .024 if big else .020, q[2] + dz)) * M, (dx * sg * 3, .15, dz * 8 if big else 1), .050 if big else .022, .0125 if big else .006, E[ID[f"{pre}_{s}"]], HORN)
        # 날개의 팔
        for i, (a, b, r0, r1, bone) in enumerate(((W[0], W[1], .052, .034, "wing_a"), (W[1], W[2], .036, .024, "wing_b"), (W[2], W[3], .024, .012, "wing_c"))):
            av, af, an, auv = tube(np.linspace(a * M, b * M, 7), np.linspace(r0, r1, 7), 9, .8); tt = np.repeat(np.linspace(0, 1, 7), 10); ww = E[ID[f"{bone}_{s}"]][None] * np.ones((len(av), 1))
            if i: bl = np.clip(.5 - tt * 3, 0, .5)[:, None]; ww = ww * (1 - bl) + bl * E[ID[f"wing_{'abc'[i - 1]}_{s}"]]
            else: bl = np.clip(.8 - tt * 3, 0, .8)[:, None]; ww = ww * (1 - bl) + bl * E[ID["chest"]]
            K.solid("coat", av, af, an, np.c_[np.tile(BROWN, (len(av), 1)), np.full(len(av), .7)], ww, auv)
        # 날개깃: 첫째 줄(손), 둘째 줄(팔뚝), 어깨 줄
        P, D, L_, W_, F_ = [], [], [], [], []
        for i in range(10): t = i / 9; P.append(W[2] + (W[3] - W[2]) * (.08 + .92 * t)); a = np.radians(12 + 72 * t ** 1.05); D.append(V(np.sin(a), 0, -np.cos(a))); L_.append([.50, .55, .60, .645, .68, .70, .705, .68, .62, .52][i]); W_.append(.098 - .025 * t); F_.append("pri_0" if t < .34 else "pri_1" if t < .72 else "pri_2")
        for i in range(11): t = i / 10; P.append(W[1] + (W[2] - W[1]) * (.02 + .95 * t)); a = np.radians(-4 + 14 * t); D.append(V(np.sin(a), 0, -np.cos(a))); L_.append(.43 + .05 * t); W_.append(.100); F_.append("sec_0" if t < .46 else "sec_1")
        for i in range(6): t = i / 5; P.append(W[0] + (W[1] - W[0]) * (.28 + .70 * t)); a = np.radians(-10 + 6 * t); D.append(V(np.sin(a), 0, -np.cos(a))); L_.append(.34 + .08 * t); W_.append(.105); F_.append("ter")
        P, D, L_, W_ = map(np.array, (P, D, L_, W_)); nn = np.tile(UP, (len(P), 1)) + D[:, ::-1] * 0 + V(-.10, 0, 0); w_ = np.array([E[ID[f"{q}_{s}"]] for q in F_]); order = np.linspace(.004, -.004, len(P))[:, None] * UP
        pale = np.tile(V(.34, .27, .18), (len(P), 1)); dark = np.tile(SLATE, (len(P), 1)); dark[10:] = BROWN * .9; pale[10:] = BROWN * 1.9
        feathers(K, "flight", (P + order) * M, D * M, nn * M, L_, W_, pale, dark, w_, seg=8, droop=.07, cup=.10, point=.55, root=.35)
        for row, (k0, k1, out, c0, c1, lift) in enumerate(((.60, .80, .0, BROWN * 1.3, V(.36, .28, .18), .012), (.36, .86, -.02, BROWN * 1.5, GOLD * .75, .020), (.20, .9, -.035, GOLD * .7, GOLD * 1.15, .027))):          # 덮깃 세 겹, 위와 아래
            for top in (1, -1):
                for j in range(2 if row else 1):
                    q = P + D * (L_ * (-.0 if row == 0 else .02 - .05 * j))[:, None] + V(0, 0, .022 * row + .012 * j) + D[:, [2, 1, 0]] * V(-1, 0, 1) * (j * .04) + UP * (lift * top + .004 * j)
                    feathers(K, "flight", q * M, D * M, nn * top * M, L_ * k0, W_ * k1 * 1.12, np.tile(c0, (len(P), 1)), np.tile(c1 if top > 0 else c1 * .5 + PALE * .5, (len(P), 1)), w_, seg=4, droop=.05, cup=.16, point=.15, root=.7)
        m = 70; tt = g.random(m); seg_ = g.integers(0, 3, m); a_ = np.array([W[i] for i in seg_]); b_ = np.array([W[i + 1] for i in seg_]); q = a_ + (b_ - a_) * tt[:, None]; an = g.uniform(-1.9, 1.9, m); nr = np.stack([0 * an, np.cos(an), np.sin(an)], 1); rr = np.interp(seg_ + tt, [0, 1, 2, 3], [.050, .034, .023, .012])[:, None]
        feathers(K, "flight", (q + nr * rr) * M, np.tile(V(.15, 0, -1), (m, 1)) * M + nr * .25 * M, nr * M, .105, .070, np.tile(GOLD * .6, (m, 1)), np.tile(GOLD * 1.1, (m, 1)), np.array([E[ID[f"wing_{'abc'[i]}_{s}"]] for i in seg_]), seg=3, droop=.10, cup=.14, point=.15, root=.7)
        for i in range(6): e = HEAD + V(.040 + .003 * (i % 2), .046 - .004 * i, .004 - .011 * i); feathers(K, "plume", (e * M)[None], (V(.16 + .05 * (i % 3), .62 - .07 * i, -1) * M)[None], (V(.8, .6, .2) * M)[None], .115 - .009 * i, .022, GOLD[None] * .9, BROWN[None] * .8, E[ID[f"ear_{s}"]][None], seg=4, droop=-.12, cup=.25, point=.9)          # 귀깃

    # 가슴과 목과 머리의 겹깃. 뒤로 갈수록 성겨지며 사자의 털로 바뀐다
    edge = lambda p: step(-.10, .12, p[:, 2] + (p[:, 1] - .65) * .55 + .03 * noise(p, 14.)) * step(.335, .40, p[:, 1])
    flow = lambda p, nn: np.stack([p[:, 0] * .6, np.interp(p[:, 2], [.1, .42], [-.50, -1.0]), np.interp(p[:, 1], [.5, .95], [-.75, -.55])], 1)
    def tone(p, nn):
        u = np.clip((p[:, 1] - .74) / .22, 0, 1) ** 1.2; b = step(.16, .30, p[:, 2]) * step(.80, .55, p[:, 1]); k = g.uniform(0, 1, len(p)) ** 2; r = BROWN * 1.15 + (GOLD * 1.05 - BROWN * 1.15) * u[:, None]; r = r + (GOLD * .62 - r) * (b * (.15 + .55 * k))[:, None]; r = r + (PALE * .95 - r) * (step(.90, 1.02, p[:, 1]) * .75)[:, None]; return r * .55, r * 1.2 + V(.02, .012, .005)
    plumage(K, "plume", v, f, n, w, lambda p: edge(p) * np.interp(p[:, 1], [.4, .6, .9], [.16, .16, .34]), flow, lambda p: (np.interp(p[:, 1], [.4, .62, .85, 1.], [.095, .125, .130, .085]), np.interp(p[:, 1], [.4, .62, .85, 1.], [.046, .056, .042, .032])), tone, point=.6, droop=.10)
    hw = K.weights(hv, hf, lambda q: np.zeros(len(q), bool), lambda q, s: np.zeros(len(q)), lambda q: np.zeros(len(q)), 6)
    bare = lambda p: step(.105, .085, p[:, 2] - HEAD[2]) * step(.014, .024, np.linalg.norm(half(p) - H(.050, .0165, .060), axis=1))
    plumage(K, "plume", hv, hf, hn, hw, lambda p: 1.15 * bare(p), lambda p, nn: np.stack([p[:, 0] * 1.2, np.interp(p[:, 1] - HEAD[1], [-.04, .05], [-.55, .10]), np.full(len(p), -1.)], 1), lambda p: (np.interp(p[:, 2] - HEAD[2], [-.06, .09], [.060, .022]), np.interp(p[:, 2] - HEAD[2], [-.06, .09], [.026, .013])), lambda p, nn: (np.tile(PALE * .62, (len(p), 1)), np.tile(PALE * 1.15, (len(p), 1))), lift=.10)
    for s in (1, -1):          # 사나운 눈썹
        for i in range(6): e = H(.050 - .002 * i, .036 + .001 * i, .070 - .014 * i); feathers(K, "plume", (e * V(s, 1, 1))[None], V(.25 * s, .10, -1)[None], V(.5 * s, .9, 0)[None], .050, .020, BROWN[None] * 1.2, GOLD[None], E[ID["head"]][None], seg=3, droop=.05, cup=.1, point=.4)
    # 꼬리 끝의 술과 사자의 갈기가 남은 털
    m = 260; t = g.random(m); q = T_[4] + (T_[5] - T_[4]) * (.35 + .75 * t)[:, None]; r = norm(g.normal(0, 1, (m, 3))); K.ribbons("fur", q + r * .012, r, np.tile(norm(T_[5] - T_[4]), (m, 1)), g.uniform(.10, .19, m), np.full(m, .020), np.full(m, .40), np.tile(V(.045, .028, .018), (m, 1)), np.zeros(m), np.repeat(E[ID["tail_4"]][None], m, 0), 3, droop=.45)
    dens = lambda p: .16 * step(.40, .46, p[:, 1]) * step(.20, .0, np.abs(p[:, 2] + .12)) * step(.10, .0, p[:, 0] * 0 + np.abs(p[:, 1] - .46)) + .10 * step(.05, -.08, p[:, 2]) * step(-.30, -.1, p[:, 2])
    p, nn, ww, cc = K.scatter(v, f, n, dens, [w, c]); K.ribbons("fur", p, nn, np.tile(V(0, -.35, -1), (len(p), 1)), g.uniform(.035, .065, len(p)), np.full(len(p), .014), np.full(len(p), .22), cc * 1.05, np.zeros(len(p)), ww, 2)
    for o in K.parts.values():          # 머리를 뼈째 키운다
        for a, w_ in zip(o[0], o[5]): a += (BIG - 1) * w_[:, [ID[q] for q in ("head", "jaw", "ear_l", "ear_r")]].sum(1, keepdims=True) * (a - HEAD)
    K.save(f"{B}/parts.npz")


def cockatrice():
    """돌닭: 수탉의 머리와 깃, 뱀의 꼬리. 칼깃새와 같은 뼈대에 꼬리뼈만 넷을 더한다"""
    bladebird(True)


def bladebird(cock=False):
    """칼깃새: 날지 못하고 달리는 큰 새. 날개와 꼬리의 깃이 쇠처럼 얇고 날카롭다"""
    BLUE, STEEL, BUFF, INK, RED = V(.022, .028, .038), V(.22, .245, .27), V(.30, .20, .105), V(.014, .015, .018), V(.19, .022, .016); BIG = 1.62; HORN, LEGC = V(.075, .065, .055), V(.16, .13, .10)
    if cock: BLUE, STEEL, BUFF, INK, RED, HORN, LEGC = V(.010, .022, .018), V(.095, .070, .024), V(.120, .030, .010), V(.007, .010, .009), V(.105, .006, .005), V(.050, .036, .020), V(.120, .088, .034)
    TAIL = [V(0, 1.20, -.50), V(0, 1.12, -.80), V(0, .92, -1.10), V(0, .68, -1.38), V(0, .50, -1.72), V(0, .46, -2.08), V(0, .52, -2.42)]
    N1, N2, N3, HEAD = V(0, 1.40, .30), V(0, 1.60, .47), V(0, 1.82, .53), V(0, 2.03, .60)
    J = [("root", V(0, 1.14, -.18), None), ("spine", V(0, 1.20, .06), "root"), ("neck_1", N1, "spine"), ("neck_2", N2, "neck_1"), ("neck_3", N3, "neck_2"), ("head", HEAD, "neck_3"), ("jaw", HEAD + V(0, -.045, .07) * BIG, "head"), ("tail_0", V(0, 1.20, -.50), "root"), ("tail_1", V(0, 1.23, -.66), "tail_0")]
    if cock: J = J[:-2] + [(f"tail_{i}", TAIL[i], f"tail_{i - 1}" if i else "root") for i in range(6)]
    LEG = [V(.145, 1.05, -.10), V(.215, .80, .16), V(.190, .44, -.13), V(.190, .075, .02)]; S, X, Y = V(.235, 1.27, .16), V(.33, 1.17, -.10), V(.335, 1.19, -.28)
    for s, sg in (("l", 1), ("r", -1)):
        M = V(sg, 1, 1); J += [(f"thigh_{s}", LEG[0] * M, "root"), (f"shin_{s}", LEG[1] * M, f"thigh_{s}"), (f"hock_{s}", LEG[2] * M, f"shin_{s}"), (f"foot_{s}", LEG[3] * M, f"hock_{s}"), (f"htoe_{s}", (LEG[3] + [0, -.04, .11]) * M, f"foot_{s}"), (f"wing_a_{s}", S * M, "spine"), (f"wing_b_{s}", X * M, f"wing_a_{s}"), (f"fan_0_{s}", (X * .6 + Y * .4) * M, f"wing_b_{s}"), (f"fan_1_{s}", Y * M, f"wing_b_{s}"), (f"ear_{s}", HEAD + V(.05 * sg, .08, -.05) * BIG, "head")]
    K = Kit(J, {"head": HEAD + [0, 0, .2], **({"tail_5": TAIL[6]} if cock else {"tail_1": V(0, 1.25, -.75)})}, {"root": .24, "spine": .25, "neck_1": .13, "neck_2": .09, "neck_3": .07, "head": .09, "thigh": .10, "shin": .06, "hock": .03, "*": .03}); ID = K.id; E = np.eye(len(K.names)); K.seg = [(n, a, (N1 if n == "spine" else b)) for n, a, b in K.seg if not n.startswith(("wing", "fan"))]
    H = lambda *p: HEAD + V(*p)

    def body(q):
        x = half(q); d = ball(x, (0, 1.17, .02), (.235, .255, .42)); d = join(d, ball(x, (0, 1.16, .22), (.185, .225, .22)), .10); d = join(d, ball(x, (0, 1.17, -.34), (.15, .16, .26)), .10); d = join(d, cone(x, (0, 1.19, -.45), (0, 1.235, -.70), .085, .035), .08)
        if cock:
            for i in range(6): d = join(d, cone(x, TAIL[i], TAIL[i + 1], (.125, .105, .086, .068, .050, .034)[i], (.105, .086, .068, .050, .034, .014)[i]), .05 if i else .10)
        d = join(d, cone(x, (0, 1.27, .20), N1, .20, .175, (.9, 1, 1)), .10); d = join(d, cone(x, N1, N2, .170, .138, (.9, 1, 1)), .05); d = join(d, cone(x, N2, N3, .136, .116, (.92, 1, 1)), .04); d = join(d, cone(x, N3, HEAD + [0, -.01, -.02], .114, .092), .03); return join(d, leg(x), .07)

    def leg(x):
        t, k, h, m = LEG; d = cone(x, t + [.0, .02, 0], k + [0, .03, -.02], .205, .115, (.70, 1, 1)); d = join(d, cone(x, k + [0, .0, -.01], k * .45 + h * .55, .108, .048), .05); d = join(d, cone(x, k * .45 + h * .55, h, .046, .036), .02); d = join(d, ball(x, h, (.037, .042, .040)), .02)
        d = join(d, cone(x, h, m, .036, .034), .015); d = join(d, ball(x, m + [0, -.012, .01], (.040, .036, .046)), .015)
        for dx, dz in ((-.085, .165), (.0, .215), (.085, .165), (.0, -.085)): tip = V(m[0] + dx, .024, m[2] + dz); mid = (m + tip) / 2 + [0, .014, 0]; d = join(d, join(cone(x, m + [0, -.02, 0], mid, .032, .026), cone(x, mid, tip, .026, .018), .01), .016)
        return np.maximum(d, .001 - x[..., 1])

    def skull(q):
        x = half(q); d = ball(x, H(0, .010, .0), (.074, .078, .105)); d = join(d, cone(x, H(0, -.09, -.03), H(0, -.02, -.01), .074, .066), .04); d = join(d, cone(x, H(0, .0, .05), H(0, -.004, .13), .058, .050), .04); d = join(d, cone(x, H(.050, .046, -.010), H(.038, .046, .095), .020, .013), .014); d = join(d, ball(x, H(.046, -.040, .03), (.030, .034, .055)), .03); return cut(d, ball(x, H(.066, .016, .048), (.018, .016, .022)), .010)

    def upper(q):          # 도끼 같은 부리
        x = half(q); d = cone(x, H(0, .004, .10), H(0, .006, .225), .058, .050, (.52, 1, 1)); d = join(d, cone(x, H(0, .006, .225), H(0, -.045, .315), .048, .026, (.46, 1, 1)), .02); d = join(d, cone(x, H(0, -.045, .315), H(0, -.120, .325), .024, .004, (.5, 1, 1)), .016); d = join(d, cone(x, H(0, .050, .09), H(0, .046, .22), .018, .010, (.7, 1, 1)), .02)
        d = np.maximum(d, -(x[..., 1] - (HEAD[1] - .038 - .10 * np.clip((x[..., 2] - HEAD[2] - .27) / .05, 0, 1)))); return cut(d, ball(x, H(.032, .018, .150), (.009, .007, .018)), .005)
    lower = lambda q: (lambda x: np.maximum(join(cone(x, H(.018, -.058, .06), H(.005, -.056, .23), .020, .013), cone(x, H(0, -.060, .08), H(0, -.052, .265), .020, .009), .015), x[..., 1] - (HEAD[1] - .0405)))(half(q))
    v, f, n = skin(body, (-.36, -.01, -2.55 if cock else -.80), (.36, 2.22, .68), .0155, 20000); none = lambda q, s=0: np.zeros(len(q)); w = K.weights(v, f, lambda q: q[:, 2] < -.42, none, none, 14); ao = hug(body, v, n); k = noise(v, 6.)
    low = (v[:, 1] < .62) | (cock & (v[:, 2] < -.72)); lf = low[f].all(1); c = BLUE * 1.5 * (1 + .2 * k)[:, None]; K.solid("coat", v, f[~lf], n, np.c_[c, ao], w, np.stack([v[:, 2], v[:, 1]], 1)); m_ = np.maximum(step(.62, .52, v[:, 1]), cock * step(-.60, -.86, v[:, 2]))[:, None]; LEGC = np.where((v[:, 2] < -.5)[:, None], V(.085, .10, .035) + (V(.30, .25, .11) - V(.085, .10, .035)) * step(.1, -.6, n[:, 1])[:, None], LEGC); K.solid("scute", v, f[lf], n, np.c_[c * (1 - m_) + LEGC * (1 + .2 * k)[:, None] * m_, ao], w, np.where((cock & (v[:, 2] < -.6))[:, None], np.stack([np.arctan2(v[:, 0], v[:, 1] - np.interp(v[:, 2], [-2.4, -1.72, -1.1, -.5], [.52, .5, .92, 1.2])) * .32, v[:, 2] * 1.5], 1), np.stack([np.arctan2(v[:, 0] - np.sign(v[:, 0]) * .19, v[:, 2] + .05) * .5, v[:, 1] * 1.5], 1)))
    hv, hf, hn = skin(skull, (-.13, HEAD[1] - .16, .42), (.13, HEAD[1] + .14, .80), .0055, 5000); hw = K.weights(hv, hf, lambda q: np.zeros(len(q), bool), none, none, 6); face = step(.0, .05, hv[:, 2] - HEAD[2]) * step(.06, .03, hv[:, 1] - HEAD[1]); hc = BLUE * 1.5 + (RED - BLUE * 1.5) * face[:, None]; K.solid("coat", hv, hf, hn, np.c_[hc, hug(skull, hv, hn)], hw, hv[:, :2])
    for fn, lo, hi, b, cnt in ((upper, (-.06, -.16, .03), (.06, .09, .35), "head", 3000), (lower, (-.05, -.11, .03), (.05, -.02, .29), "jaw", 1200)):
        bv, bf, bn = skin(fn, HEAD + lo, HEAD + hi, .0040, cnt); z = bv[:, 2] - HEAD[2]; K.solid("horn", bv, bf, bn, np.c_[HORN * (1.6 - 2.6 * np.clip(z - .08, 0, .25))[:, None], np.full(len(bv), .9)], np.repeat(E[ID[b]][None], len(bv), 0), np.stack([z * 2.4, bv[:, 1] * 2], 1))
    K.eye(H(.0600, .0170, .0500), .0185, (.86, .04, .50))
    flow = lambda p, nn: np.stack([p[:, 0] * .3, np.interp(p[:, 2], [-.3, .1, .40], [-.10, -.45, -1.0]), np.interp(p[:, 1], [1.1, 1.5], [-1., -.45])], 1)
    def tone(p, nn):
        u = step(.10, -.6, nn[:, 1]) * step(1.55, 1.25, p[:, 1]); r = BLUE * 1.3 + (BUFF - BLUE * 1.3) * (u * .9)[:, None]; col = step(1.44, 1.52, p[:, 1]) * step(1.66, 1.56, p[:, 1]) * .8; r = r * (1 - col[:, None]) + BUFF * 1.25 * col[:, None]; return r * .7, r * 1.15 + STEEL * .16 * (1 - u)[:, None]
    plumage(K, "plume", v, f, n, w, lambda p: step(.66, .74, p[:, 1]) * (step(-.80, -.66, p[:, 2]) if cock else 1) * np.interp(p[:, 1], [.7, 1.2, 1.6, 2.], [.11, .070, .12, .20]), flow, lambda p: (np.interp(p[:, 1], [.7, 1.2, 1.6, 2.05], [.13, .21, .20, .15]), np.interp(p[:, 1], [.7, 1.2, 1.6, 2.05], [.060, .088, .058, .042])), tone, point=.8)
    plumage(K, "plume", hv, hf, hn, hw, lambda p: .55 * step(.055, .02, p[:, 2] - HEAD[2] - .55 * np.clip(p[:, 1] - HEAD[1] - .03, 0, .1)), lambda p, nn: np.stack([p[:, 0], np.interp(p[:, 1] - HEAD[1], [-.06, .06], [-.6, .12]), np.full(len(p), -1.)], 1), lambda p: (np.full(len(p), .068), np.full(len(p), .030)), lambda p, nn: (np.tile(BLUE, (len(p), 1)), np.tile(BLUE * 2.4 + STEEL * .15, (len(p), 1))), lift=.10)
    if cock:          # 붉은 볏과 턱볏
        def comb(q):
            x = half(q); d = cone(x, H(0, .060, -.095), H(0, .058, .100), .030, .024, (.55, 1, 1))
            for i, (z, h) in enumerate(((.100, .060), (.055, .105), (.005, .140), (-.050, .150), (-.100, .120), (-.140, .070))): d = join(d, cone(x, H(0, .060, z * .9), H(0, .060 + h, z - .030), .027, .010, (.50, 1, 1)), .012)
            e = join(ball(x, H(.026, -.105, .085), (.015, .050, .030)), ball(x, H(.030, -.155, .090), (.017, .036, .026)), .02); e = join(e, ball(x, H(.060, -.045, .005), (.014, .034, .028)), .01); return np.minimum(d, e)
        cv, cf, cn = skin(comb, HEAD + (-.10, -.22, -.20), HEAD + (.10, .24, .16), .0050, 4200); bump = noise(cv, 70.); K.solid("coat", cv, cf, cn, np.c_[np.tile(RED, (len(cv), 1)) * (1 + .22 * bump)[:, None], np.full(len(cv), .9)], np.repeat(E[ID["head"]][None], len(cv), 0), cv[:, 1:] * 2)
    for i in range(0 if cock else 9): a = (i - 4) / 4; feathers(K, "blade", (HEAD + V(.018 * a, .072 - .010 * abs(a), -.045 - .018 * abs(a)))[None], V(.28 * a, .85 - .25 * abs(a), -1.)[None], V(1., .1 * a, 0)[None] if i % 2 else V(-1., 0, 0)[None], .30 - .07 * abs(a), .030, BLUE[None], STEEL[None] * .9, E[ID["head"]][None], seg=5, droop=.0, cup=.08, point=1., root=.5)          # 볏
    for s, sg in (("l", 1), ("r", -1)):
        M = V(sg, 1, 1)
        for dx, dz in ((-.085, .165), (.0, .215), (.085, .165), (.0, -.085)): claw(K, "horn", V(LEG[3][0] + dx, .030, LEG[3][2] + dz) * M, (dx * sg * 2, .15, np.sign(dz)), .070, .016, E[ID[f"htoe_{s}"]], INK)
        for a, b, r0, r1, bone in ((S, X, .075, .050, "wing_a"), (X, Y, .050, .022, "wing_b")): av, af, an, auv = tube(np.linspace(a * M, b * M, 6), np.linspace(r0, r1, 6), 9, .8); K.solid("coat", av, af, an, np.c_[np.tile(BLUE * 1.4, (len(av), 1)), np.full(len(av), .7)], np.repeat(E[ID[f"{bone}_{s}"]][None], len(av), 0), auv)
        P, D, L_, F_ = [], [], [], []
        for i in range(13): t = i / 12; P.append(X * (1 - t) + Y * t + V(.012 * (i % 2), .055 - .11 * t * 0 - .012 * i, 0)); D.append(V(.10 + .05 * t, .06 - .32 * t, -1)); L_.append(.62 + .34 * np.sin(np.pi * (.10 + .6 * t))); F_.append("fan_0" if i < 6 else "fan_1")
        P, D, L_ = map(np.array, (P, D, L_)); m = len(P); nn = np.tile(V(1, .15, .1), (m, 1)); w_ = np.array([E[ID[f"{q}_{s}"]] for q in F_])
        feathers(K, "flight" if cock else "blade", P * M, D * M, nn * M, L_ * (1.12 if cock else 1), .165 if cock else .082, np.tile(INK * 2, (m, 1)), np.tile(STEEL, (m, 1)), w_, seg=7, droop=-.06, cup=.07, point=1., root=.40)
        m = 46; t = g.random(m); q = S + (X - S) * t[:, None] * 1.3 + V(.045, 0, 0); q[:, 1] += g.uniform(-.09, .08, m); feathers(K, "plume", q * M, np.tile(V(.06, -.30, -1), (m, 1)) * M, np.tile(V(1, .2, .1), (m, 1)) * M, .20, .085, np.tile(BLUE, (m, 1)), np.tile(BLUE * 2.2 + STEEL * .2, (m, 1)), np.repeat(E[ID[f"wing_a_{s}"]][None], m, 0), seg=3, droop=.05, cup=.12, point=.3, root=.7)
    if cock:
        for i in range(15): a = (i - 7) / 7; feathers(K, "plume", V(.05 * a, 1.27 - .03 * abs(a), -.52)[None], V(.34 * a, 1.05 - .25 * abs(a), -1)[None], V(-.3 * a, .8, 1)[None], .98 - .30 * abs(a), .085, BLUE[None] * .8, (BLUE * 2.2 + STEEL * .45 if i % 3 else BUFF)[None], E[ID["tail_0"]][None], seg=8, droop=.62, cup=.10, point=.9, root=.5)          # 휘어 늘어진 꼬리깃
        for i in range(26):          # 뱀 꼬리의 등가시
            t = .9 + 5.0 * i / 25; k = int(t); q = TAIL[k] + (TAIL[min(k + 1, 6)] - TAIL[k]) * (t - k); rad = np.interp(t, [0, 6], [.12, .018]); claw(K, "horn", q + V(0, rad * .8, 0), (0, 1, -.9), .11 - .013 * t, .016 - .0018 * t, E[ID[f"tail_{min(k, 5)}"]], INK * 2, .15)
        claw(K, "horn", TAIL[6] - V(0, 0, -.03), (0, .25, -1), .16, .020, E[ID["tail_5"]], INK, .1)
    for i in range(0 if cock else 13): a = (i - 6) / 6; feathers(K, "blade", (V(.045 * a, 1.245 - .035 * abs(a), -.66))[None], V(.62 * a, .30 - .18 * abs(a), -1)[None], V(-.25 * a, 1, .3)[None], .80 - .18 * abs(a), .096, INK[None] * 2, STEEL[None], E[ID["tail_1"]][None], seg=7, droop=-.06, cup=.07, point=1., root=.4)
    for o in K.parts.values():
        for a, w_ in zip(o[0], o[5]): a += (BIG - 1) * w_[:, [ID[q] for q in ("head", "jaw", "ear_l", "ear_r")]].sum(1, keepdims=True) * (a - HEAD)
    K.save(f"{B}/parts.npz")


def falcon(sit=False, quail=False):
    """사냥매. 네 배로 크게 빚어 게임에서 4분의 1로 줄인다. falcon은 날개를 편 몸, falconsit은 장갑 위에 앉은 몸(발밑이 원점)"""
    SLATE, PALE, INK, CREAM, GOLD_ = V(.060, .072, .092), V(.17, .195, .235), V(.014, .015, .019), V(.60, .53, .41), V(.55, .33, .035)
    if quail: SLATE, PALE, INK, CREAM, GOLD_ = V(.115, .068, .034), V(.34, .235, .135), V(.050, .028, .014), V(.42, .32, .21), V(.33, .10, .045)          # 자고새: 갈빛, 짧은 날개와 꼬리
    tilt = np.radians(-52.) if sit else 0.; c, s_ = np.cos(tilt), np.sin(tilt); R = np.array([[1, 0, 0], [0, c, -s_], [0, s_, c]]); O = V(0, .66, -.02) if sit else V(0, 0, 0); T = lambda *p: R @ V(*p) + O
    HEAD = V(0, 1.30, .36) if sit else V(0, .07, .66); H = lambda *p: HEAD + V(*p)
    J = [("root", T(0, 0, -.1), None), ("spine", T(0, .02, .18), "root"), ("head", HEAD, "spine"), ("tail", T(0, .02, -.50), "root"), ("jaw", HEAD + V(0, -.04, .08), "head"), ("ear_l", HEAD + V(.05, .1, 0), "head"), ("ear_r", HEAD + V(-.05, .1, 0), "head")]; S, X, Y, E_ = V(.17, .10, .24), V(.58, .13, .06), V(1.02, .13, .30), V(1.30, .13, .20)
    if quail: X, Y, E_ = (S + (q - S) * .58 for q in (X, Y, E_))
    short = .66 if quail else 1.
    for s, sg in (("l", 1), ("r", -1)):
        M = V(sg, 1, 1); J += [(f"leg_{s}", T(.12, -.12, -.14) * M, "root"), (f"wing_a_{s}", (T(.2, .1, .2) if sit else S) * M, "spine"), (f"wing_b_{s}", (T(.25, .1, .1) if sit else X) * M, f"wing_a_{s}"), (f"wing_c_{s}", (T(.3, .1, 0) if sit else Y) * M, f"wing_b_{s}")]
    K = Kit(J, {"head": HEAD + [0, 0, .2], "tail": T(0, .02, -.9)}, {"root": .25, "spine": .25, "head": .12, "*": .05}); ID = K.id; E = np.eye(len(K.names)); K.seg = [(n, a, b) for n, a, b in K.seg if not n.startswith(("wing", "leg"))]; one = lambda n, k: np.repeat(E[ID[n]][None], k, 0)
    back = lambda q: (q - O) @ R

    def body(q):
        x = half(back(q)); d = ball(x, (0, -.01, .12), (.235, .225, .34)); d = join(d, ball(x, (0, .0, -.22), (.170, .165, .36)), .12); d = join(d, cone(half(q), T(0, .03, .30), HEAD + [0, -.02, -.03], .175, .125), .10)
        if sit: d = join(d, cone(half(q), T(.10, -.12, -.10), V(.115, .20, .03), .135, .055), .05)
        return d

    def skull(q):
        x = half(q); d = ball(x, H(0, .015, .01), (.125, .120, .145)); d = join(d, cone(x, H(0, -.01, .08), H(0, -.022, .155), .075, .055), .05); d = join(d, cone(x, H(.085, .062, .02), H(.060, .058, .13), .028, .016), .025); return cut(d, ball(x, H(.100, .022, .078), (.030, .026, .034)), .014)

    def beak(q):
        x = half(q); d = cone(x, H(0, -.012, .13), H(0, -.018, .205), .048, .036, (.75, 1, 1)); d = join(d, cone(x, H(0, -.018, .205), H(0, -.058, .245), .034, .018, (.6, 1, 1)), .02); d = join(d, cone(x, H(0, -.058, .245), H(0, -.105, .238), .017, .003, (.7, 1, 1)), .012); return join(d, cone(x, H(0, -.050, .12), H(0, -.056, .20), .028, .012), .006)
    none = lambda q, s=0: np.zeros(len(q)); no = lambda q: np.zeros(len(q), bool)
    v, f, n = skin(body, (-.42, -.1 if sit else -.35, -.95), (.42, 1.5 if sit else .40, .80), .016, 5000); w = K.weights(v, f, no, none, none, 8); K.solid("coat", v, f, n, np.c_[np.tile(SLATE, (len(v), 1)), hug(body, v, n)], w, v[:, 1:])
    hv, hf, hn = skin(skull, HEAD + (-.2, -.2, -.2), HEAD + (.2, .2, .26), .008, 3000); K.solid("coat", hv, hf, hn, np.c_[np.tile(INK * 1.6, (len(hv), 1)), hug(skull, hv, hn)], one("head", len(hv)), hv[:, :2])
    bv, bf, bn = skin(beak, HEAD + (-.09, -.16, .05), HEAD + (.09, .07, .30), .0052, 1800); z = bv[:, 2] - HEAD[2]; k = step(.150, .175, z)[:, None]; K.solid("horn", bv, bf, bn, np.c_[GOLD_ * (1 - k) + V(.050, .055, .065) * k, np.full(len(bv), .9)], one("head", len(bv)), np.stack([z * 2, bv[:, 1] * 2], 1))
    for sg in (-1, 1): a = np.linspace(0, 2 * np.pi, 15); rv, rf, rn, ruv = tube(np.stack([np.full(15, sg * .108), .022 + .034 * np.sin(a), .080 + .034 * np.cos(a)], 1) + HEAD, .0065, 6); K.solid("horn", rv, rf, rn, np.c_[np.tile(GOLD_, (len(rv), 1)), np.ones(len(rv))], one("head", len(rv)), ruv)
    K.eye(H(.0930, .0220, .0780), .0290, (.90, .03, .42))

    def tone(p, nn):
        q = back(p); m = nn @ R; u = step(.15, -.35, m[:, 1]) if not sit else step(-.15, .25, nn[:, 2]); dark = g.random(len(p)) < .42; r = SLATE + (CREAM - SLATE) * u[:, None]; e = PALE * .9 + (CREAM * .95 - PALE * .9) * u[:, None]; e = np.where((dark & (u > .5))[:, None], V(.10, .075, .055), e); return r, e
    flow = (lambda p, nn: np.tile(R @ V(0, 0, -1), (len(p), 1)))
    plumage(K, "plume", v, f, n, w, lambda p: np.full(len(p), .030), flow, lambda p: (np.interp(back(p)[:, 2], [-.5, .1, .5], [.22, .16, .11]), np.interp(back(p)[:, 2], [-.5, .1, .5], [.090, .068, .050])), tone, lift=.10, point=.35)

    def mask(p, nn):          # 검은 머리와 콧수염 무늬, 흰 뺨
        q = np.abs(p - HEAD); z, y = p[:, 2] - HEAD[2], p[:, 1] - HEAD[1]; must = (np.abs(z - .065) < .030) & (y < .0); pale = (y < .010) & ~must; a = np.where(pale[:, None], CREAM, INK * 2); return a, np.where(pale[:, None], CREAM * 1.05, SLATE * .8)
    plumage(K, "plume", hv, hf, hn, one("head", len(hv)), lambda p: .009 * step(.135, .115, p[:, 2] - HEAD[2]), lambda p, nn: np.stack([p[:, 0] * .3, -.35 + 0 * p[:, 0], np.full(len(p), -1.)], 1), lambda p: (np.full(len(p), .075), np.full(len(p), .032)), mask, lift=.06)
    for s, sg in (("l", 1), ("r", -1)):
        M = V(sg, 1, 1)
        if sit:
            for z, sz in ((.045, 1), (.0, 1)): pass
            foot = V(.115, .03, .05); av, af, an, auv = tube([V(.115, .22, .03), V(.115, .10, .035), foot], [.040, .030, .034], 9); K.solid("scute", av * M, af[:, ::sg], an * M, np.c_[np.tile(GOLD_, (len(av), 1)), np.full(len(av), .9)], one(f"leg_{s}", len(av)), auv)
            for dx, dz in ((-.06, .17), (.0, .20), (.06, .17), (.0, -.10)):
                tip = foot + V(dx, -.035, dz); av, af, an, auv = tube([foot, (foot + tip) / 2 + [0, .022, 0], tip], [.026, .024, .018], 8); K.solid("scute", av * M, af[:, ::sg], an * M, np.c_[np.tile(GOLD_, (len(av), 1)), np.full(len(av), .9)], one(f"leg_{s}", len(av)), auv); claw(K, "horn", tip * M, (dx * sg, .1, np.sign(dz)), .060, .014, E[ID[f"leg_{s}"]], INK, .9)
            sh = np.array([T(.245, .10, .20), T(.245, .13, -.02), T(.20, .15, -.22)]); way = norm(R @ V(-.10, .03, -1)); up = norm(V(.92, .15, -.25))          # 접은 날개: 긴 깃이 아래, 덮깃이 그 위에
            def row(m, a, b, L0, L1, W, out, c0, c1, name="flight", pt=.5): t = np.linspace(0, 1, m); P = np.array([a * (1 - q) + b * q for q in t]) + up * out * np.linspace(1, 1.6, m)[:, None]; feathers(K, name, P * M, np.tile(way, (m, 1)) * M + np.c_[np.zeros(m), np.zeros(m), np.linspace(.0, .10, m)], np.tile(up, (m, 1)) * M, np.linspace(L0, L1, m), W, np.tile(c0, (m, 1)), np.tile(c1, (m, 1)), one(f"wing_a_{s}", m), seg=7, droop=.10, cup=.10, point=pt, root=.6)
            row(8, sh[1] - up * .01, sh[2], 1.06, .92, .13, .0, INK * 1.6, INK * 2.2, pt=.8); row(11, sh[0] + R @ V(0, -.13, 0), sh[2], .66, .60, .14, .016, SLATE, PALE); row(11, sh[0] + R @ V(0, -.15, .02), sh[2] + R @ V(0, .02, .08), .42, .38, .12, .030, SLATE, PALE * 1.1, "plume")
            m = 70; a, b = g.random(m), g.random(m); P = sh[0] + (sh[2] - sh[0]) * a[:, None] * .75 + (R @ V(.03, -.30, .05)) * (b[:, None] - .25) + up * .045; feathers(K, "plume", P * M, np.tile(way, (m, 1)) * M, np.tile(up, (m, 1)) * M, .20, .080, np.tile(SLATE, (m, 1)), np.tile(PALE, (m, 1)), one(f"wing_a_{s}", m), seg=3, droop=.14, cup=.12, point=.2, root=.7)
            continue
        for a, b, r0, r1, bone in ((S, X, .075, .050, "wing_a"), (X, Y, .050, .038, "wing_b"), (Y, E_, .036, .016, "wing_c")): av, af, an, auv = tube(np.linspace(a, b, 5), np.linspace(r0, r1, 5), 9, .8); K.solid("coat", av * M, af[:, ::sg], an * M, np.c_[np.tile(SLATE, (len(av), 1)), np.full(len(av), .8)], one(f"{bone}_{s}", len(av)), auv)
        def fan(P, D, L_, W, bones, c0, c1, up=1., lift=0., name="flight", **more): P, D = np.array(P), np.array(D); m = len(P); feathers(K, name, (P + [0, lift, 0]) * M, D * M, np.tile(V(0, up, .05), (m, 1)) * M, np.array(L_), W, np.tile(c0, (m, 1)), np.tile(c1, (m, 1)), np.array([E[ID[f"{q}_{s}"]] for q in bones]), **{**dict(seg=7, droop=.04, cup=.05, point=.45, root=.6), **more})
        t = np.linspace(0, 1, 10); ang = np.radians(np.interp(t, [0, 1], [82, 14])); P1 = Y + (E_ - Y) * t[:, None]; D1 = np.stack([np.cos(ang), 0 * ang, -np.sin(ang)], 1); L1 = np.interp(t, [0, .8, 1], [.62, 1.02, .98]) * short
        u = np.linspace(0, 1, 13); P2 = np.where(u[:, None] < .55, Y + (X - Y) * (u[:, None] / .55), X + (S - X) * ((u[:, None] - .55) / .45)); D2 = np.stack([.10 - .16 * u, 0 * u - .02, -np.ones(13)], 1); b2 = ["wing_b" if q < .6 else "wing_a" for q in u]; L2 = np.interp(u, [0, 1], [.60, .50])
        fan(P1, D1, L1, .135, ["wing_c"] * 10, INK * 1.8, INK * 2.4, point=.85); fan(P2, D2, L2, .150, b2, SLATE * .8, PALE * .8)
        for L, lift, c1, W in ((.55, .020, PALE, .115), (.34, .036, PALE * 1.1, .095), (.20, .050, SLATE * 1.5, .080)): fan(P1, D1, L1 * L, W, ["wing_c"] * 10, SLATE * .8, c1 * .85, lift=lift, name="plume"); fan(P2, D2, L2 * L * 1.15, W * 1.15, b2, SLATE, c1, lift=lift, name="plume")
        for L, lift, W in ((.62, -.018, .12), (.36, -.034, .10), (.20, -.048, .085)): dark = CREAM * .8; fan(P1, D1, L1 * L, W, ["wing_c"] * 10, CREAM, V(.22, .18, .14), up=-1., lift=lift, name="plume"); fan(P2, D2, L2 * L * 1.1, W * 1.15, b2, CREAM, V(.28, .23, .17), up=-1., lift=lift, name="plume")
    for i in range(12): a = (i - 5.5) / 5.5; fanw = .10 if sit else .42; feathers(K, "flight", T(.055 * a, .03 - .02 * abs(a), -.48)[None], (R @ V(fanw * a, -.02, -1))[None], (R @ V(-.15 * a, 1, .0))[None], (.80 - .07 * abs(a)) * (.42 if quail else 1), .125, SLATE[None], (PALE if i % 2 else SLATE * 1.3)[None], one("tail", 1), seg=7, droop=.03, cup=.05, point=.1, root=.55)
    K.save(f"{B}/parts.npz")


def falconsit():
    falcon(True)


def partridge():
    falcon(False, True)


{"griffin": griffin, "falcon": falcon, "falconsit": falconsit, "partridge": partridge, "bladebird": bladebird, "cockatrice": cockatrice}[WHAT]()
