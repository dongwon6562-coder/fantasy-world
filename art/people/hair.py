"""털 만들기: 눈썹, 속눈썹, 수염, 모자 밑 머리카락을 얇은 띠로 심는다.

python hair.py <작업 폴더> <표정> <hair.webp> [baker|neighbor|innkeeper|주민.json]
여관 주인은 콧수염과 구레나룻을 기르고, 이마가 벗어진 센 머리를 뒤로 빗어 넘긴다. 이웃 여인은 수염 없이, 가운데 가르마를 타서 빗어 넘긴 머리를 심는다. 띠 그림(hair.webp)은 strands.py가 만들고 모두가 함께 쓴다.
주민은 글에 적은 대로 고른다. 머리: capped(모자 밑) back(벗어진 머리를 뒤로) veiled(수건 밑 가르마) short(짧은 머리) bun(뒤로 틀어 올림) crown(땋아서 머리에 두르고 틀어 올림) long(가운데 가르마에서 목까지 물결치는 머리), 수염: full whiskers stubble none
"""
import json
import os
import sys
import cv2
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

B, FACE, TEX = sys.argv[1:4]; WHO = sys.argv[4] if len(sys.argv) > 4 else "baker"
# 수염, 머리, 눈썹의 센 정도, 전체의 센 정도(손으로 만든 사람은 아래에 저마다 적혀 있다), 띠의 수
STYLE = {"baker": ("full", "capped", .22), "neighbor": ("none", "veiled", .36), "innkeeper": ("whiskers", "back", .60)}
OWN = json.load(open(WHO, encoding="utf-8"))["make"]["hair"] if WHO.endswith(".json") else {}
BEARD, HEAD, BROW = (OWN["beard"], OWN["head"], OWN["grey"]) if OWN else STYLE[WHO]
CROWN = HEAD == "crown"; LONG = HEAD == "braid"; HEAD = "bun" if CROWN or LONG else HEAD; MANE = HEAD == "mane"; HEAD = "long" if MANE else HEAD       # mane: 어깨 너머 가슴까지 풀어 내린 여자의 긴 머리
GREY = OWN.get("grey"); THIN = OWN.get("thin", .62) if OWN else 1.   # 주민은 띠를 덜 심고 대신 넓힌다
d = np.load(f"{B}/body.npz"); LM = np.load(f"{B}/lm_px.npy") / 2
v, quads, uv, tile = d["v_" + FACE].astype(float), d["quads"], d["uv"].astype(float), d["tile"]
N = 1024; rng = np.random.default_rng(11)
norm = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
fn = np.cross(v[quads[:, 2]] - v[quads[:, 0]], v[quads[:, 3]] - v[quads[:, 1]]); vn = np.zeros_like(v)
for k in range(4):
    np.add.at(vn, quads[:, k], fn)
vn = norm(vn)
# 표정을 지은 얼굴의 자리와 법선을 UV 그림에 담는다
sel = (tile == 1001) & (uv.mean(1)[:, 0] < .5) & (uv.mean(1)[:, 1] > .5) & ~(d["g_mouth_sock"][quads] > .5).all(1)
P = np.full((N, N, 3), np.nan); NN = np.zeros((N, N, 3)); ear = np.zeros((N, N), np.float32)
ge = (d["g_ears"] > .5).astype(float)
for f, t in zip(quads[sel], uv[sel]):
    x, y = t[:, 0] * 2 * N - .5, (1 - (t[:, 1] - .5) * 2) * N - .5
    X, Y = np.meshgrid(np.arange(max(int(x.min()), 0), min(int(x.max()) + 1, N - 1) + 1), np.arange(max(int(y.min()), 0), min(int(y.max()) + 1, N - 1) + 1))
    for a, b, c in ((0, 1, 2), (0, 2, 3)):
        den = (y[b] - y[c]) * (x[a] - x[c]) + (x[c] - x[b]) * (y[a] - y[c])
        if abs(den) < 1e-12:
            continue
        l0 = ((y[b] - y[c]) * (X - x[c]) + (x[c] - x[b]) * (Y - y[c])) / den; l1 = ((y[c] - y[a]) * (X - x[c]) + (x[a] - x[c]) * (Y - y[c])) / den; l2 = 1 - l0 - l1
        m = (l0 > -.02) & (l1 > -.02) & (l2 > -.02)
        w = lambda q: l0[m, None] * q[f[a]] + l1[m, None] * q[f[b]] + l2[m, None] * q[f[c]]
        P[Y[m], X[m]] = w(v); NN[Y[m], X[m]] = w(vn); ear[Y[m], X[m]] = w(ge[:, None])[:, 0]
ok = ~np.isnan(P[..., 0])
area = np.zeros((N, N))   # 텍셀 하나의 실제 넓이
gx, gy = np.gradient(P, axis=1), np.gradient(P, axis=0); area = np.nan_to_num(np.linalg.norm(np.cross(gx, gy), axis=-1)); area[area > 4e-6] = 0

# 고개를 돌린 만큼 빗는 방향도 함께 돌린다
hd = d["g_head"] > .5; a0, b0 = d["rest"][hd].astype(float), v[hd]; U_, _, Vt = np.linalg.svd((a0 - a0.mean(0)).T @ (b0 - b0.mean(0))); TURN = U_ @ np.diag([1, 1, np.sign(np.linalg.det(U_ @ Vt))]) @ Vt
MM = .00048   # 얼굴 앞쪽에서 텍셀 하나의 길이
SGN = np.sign(np.nansum((P[540, 560:600] - P[540, 424:464]) @ TURN.T @ np.array([1., 0, 0])))   # UV 오른쪽이 얼굴의 어느 쪽인가
side_of = lambda x: np.where(x >= 511.5, SGN, -SGN)


def poly(pts, soft):
    m = np.zeros((N, N), np.float32); p = np.array(pts, float) / 2
    for q in (p, np.c_[1023 - p[:, 0], p[:, 1]]):
        cv2.fillPoly(m, [q.round().astype(np.int32)], 1.0)
    return cv2.GaussianBlur(m, (0, 0), soft)


def scatter(mask, density):
    """density: 1제곱센티미터에 심는 띠의 수"""
    w = np.where(ok & (mask > .22), mask * area, 0); n = int(w.sum() * 1e4 * density * THIN)
    i = rng.choice(N * N, n, p=(w / w.sum()).ravel()); y, x = np.divmod(i, N)
    p = P[y, x] + (gx[y, x] * rng.uniform(-.5, .5, (n, 1)) + gy[y, x] * rng.uniform(-.5, .5, (n, 1)))
    good = ~np.isnan(p[:, 0]); return p[good], norm(NN[y, x])[good], x[good], y[good]


out = {}


def ribbons(name, p, n, flow, length, width, lift, curl, droop, seg=5, grey=0., var=None):
    flow = flow @ TURN; width = width / THIN ** .7
    if GREY is not None: grey = np.clip(GREY + (grey - np.mean(grey)), 0, 1)
    k = len(p); t = norm(flow - n * (flow * n).sum(1, keepdims=True)); t = norm(t + n * lift[:, None])
    bend = rng.normal(0, 1, (k, 3)) * curl; pts = [p - n * .0004]; q = p.copy(); dirs = []
    for s in range(seg):
        dirs.append(t); q = q + t * (length / seg)[:, None]; pts.append(q)
        t = norm(t + bend / seg + np.array([0, -1, 0]) * droop / seg - n * (lift[:, None] * .9 / seg))
    dirs.append(t); pts = np.stack(pts, 1); dirs = np.stack(dirs, 1)
    roll = rng.normal(0, .35, (k, 1)); side = norm(np.cross(dirs[:, 0], n)); side = norm(side + n * roll)
    taper = np.linspace(1, .55, seg + 1)[None, :, None]
    a, b = pts - side[:, None] * width[:, None, None] / 2 * taper, pts + side[:, None] * width[:, None, None] / 2 * taper
    V = np.stack([a, b], 2).reshape(-1, 3)
    nn = np.repeat(n, (seg + 1) * 2, 0)
    base = np.arange(k)[:, None] * (seg + 1) * 2 + np.arange(seg)[None] * 2
    F = np.stack([base, base + 1, base + 3, base + 2], -1).reshape(-1, 4)
    col = rng.integers(0, 4, k); y = np.linspace(1, 0, seg + 1)
    u0, u1 = col / 4 + .01, (col + 1) / 4 - .01
    UV = np.zeros((k, seg, 4, 2))
    for s in range(seg):
        UV[:, s] = np.stack([np.stack([u0, np.full(k, y[s])], -1), np.stack([u1, np.full(k, y[s])], -1), np.stack([u1, np.full(k, y[s + 1])], -1), np.stack([u0, np.full(k, y[s + 1])], -1)], 1)
    g = np.clip(grey + rng.normal(0, .22, k), 0, 1) if np.isscalar(grey) or len(grey) == k else grey
    c = np.repeat(np.c_[g, rng.random(k)], (seg + 1) * 2, 0)
    if name not in out:
        out[name] = [[], [], [], [], [], 0, []]
    o = out[name]; o[0].append(V); o[1].append(F + o[5]); o[2].append(UV.reshape(-1, 4, 2)); o[3].append(nn); o[4].append(c); o[5] += len(V); o[6].append(np.repeat(p, (seg + 1) * 2, 0))


R = lambda k, m, s: np.clip(rng.normal(m, s, k), m * .45, m * 1.7)
mir = lambda a: [(2047 - x, y) for x, y in a]
# 수염
beard = poly([(548, 640), (592, 640), (606, 850), (640, 965), (720, 1035), (830, 1068), (905, 1072), (918, 1100), (955, 1128), (1000, 1132), (1024, 1125), (1025, 1385), (860, 1372), (700, 1322), (590, 1232), (532, 1120), (512, 1000), (524, 870)], 9)
beard *= 1 - np.clip(poly([(945, 1090), (1024, 1090), (1025, 1150), (985, 1148), (945, 1125)], 4) * 1.4, 0, 1)
lip = poly([(912, 1086), (950, 1056), (988, 1046), (1025, 1044), (1025, 1120), (985, 1122), (945, 1112)], 2) > .3
beard[lip | (poly([(925, 1080), (1025, 1080), (1025, 1158), (975, 1156), (935, 1132)], 3) > .12)] = 0
# 아랫입술 바로 밑은 비워 둔다
must = poly([(1025, 1012), (975, 1014), (935, 1004), (905, 1030), (882, 1080), (893, 1120), (922, 1092), (950, 1064), (988, 1052), (1025, 1052)], 4); must[lip] = 0
if BEARD == "full":
    p, n, x, y = scatter(beard, 27 / THIN ** 1.4); m = (np.abs(x - 512) > 60) | (y > 580) | (y < 520); p, n, x, y = p[m], n[m], x[m], y[m]; k = len(p); sg = side_of(x)
    chin = np.exp(-(((x - 512) / 150) ** 2 + ((y - 620) / 60) ** 2)); edge = np.clip(beard[y, x], .25, 1)
    ribbons("hair__beard", p, n, np.stack([sg * .10 * (1 - chin), -np.ones(k), .25 + chin * .3], -1) + rng.normal(0, .18, (k, 3)), R(k, .0085, .0030) * (1 + chin * 1.1) * edge, R(k, .0023, .0006) * THIN ** .7, R(k, .50, .18), .55, .45, seg=4, grey=.34 + chin * .30)
    p, n, x, y = scatter(must, 62 / THIN ** 1.4); m = (np.abs(x - 512) > 62) | (y < 531); p, n, x, y = p[m], n[m], x[m], y[m]; k = len(p); sg = side_of(x); mid = np.clip(np.abs(x - 511.5) * MM / .012, 0, 1)
    ribbons("hair__beard", p, n, np.stack([sg * (.25 + .85 * mid), -.95 + .15 * mid, .25 * np.ones(k)], -1) + rng.normal(0, .14, (k, 3)), R(k, .0105, .002), R(k, .0018, .0004) * THIN ** .7, R(k, .42, .14), .36, .40, seg=4, grey=.40)
elif BEARD == "whiskers":
    stubble = beard; beard = beard * poly([(480, 600), (600, 600), (612, 760), (585, 905), (500, 905)], 7)   # 구레나룻만 기른다
    p, n, x, y = scatter(beard, 26); k = len(p); sg = side_of(x); edge = np.clip(beard[y, x], .3, 1)
    ribbons("hair__beard", p, n, np.stack([sg * .12, -np.ones(k), -.12 * np.ones(k)], -1) + rng.normal(0, .15, (k, 3)), R(k, .0090, .002) * edge, R(k, .0024, .0005), R(k, .34, .10), .30, .30, seg=4, grey=.84)
    p, n, x, y = scatter(must, 105); m = (np.abs(x - 512) > 60) | (y < 531); p, n, x, y = p[m], n[m], x[m], y[m]; k = len(p); sg = side_of(x); mid = np.clip(np.abs(x - 511.5) * MM / .014, 0, 1)
    ribbons("hair__beard", p, n, np.stack([sg * (.22 + .70 * mid), -1.0 + .05 * mid, .30 * np.ones(k)], -1) + rng.normal(0, .12, (k, 3)), R(k, .0135, .0025), R(k, .0016, .0003), R(k, .40, .10), .24, .50, grey=.86)
else:
    stubble = beard; beard, must = beard * 0, must * 0
LOCKS = {"short": (.010, .62, .0065), "back": (.009, .45, .0030), "bun": (.012, .46, .0050), "veiled": (.010, .38, .0030), "long": (.011, .50, .0050)}
MAN = HEAD not in ("veiled", "bun") and not MANE
# 눈썹. brow: [두께, 숱, 아치(+는 솟고 -는 처진다)]
THICK, DENSE, ARCH = OWN.get("brow", (1., 1., 0.))
for a in (LM[17:22], LM[22:27]):
    s = rng.random(int((560 if MAN else 300) * (THIN + 1) / 2 * DENSE)) ** .9; inner = a[-1][0] < 512
    q = a if inner else a[::-1]                       # 바깥쪽에서 안쪽으로
    xs, ys = np.interp(s, np.linspace(0, 1, 5), q[:, 0]), np.interp(s, np.linspace(0, 1, 5), q[:, 1])
    th = np.interp(s, [0, .25, .7, 1], [1.2, 3.0, 4.6, 4.2]) * (1 if MAN else .72) * THICK; off = rng.normal(0, .5, len(s)); ys = ys - 1 + off * th - ARCH * np.interp(s, [0, .3, .65, 1], [-1.5, 4, 2, -1]); xs = xs + rng.normal(0, 1.5, len(s)) + (3 if inner else -3)
    yi, xi = ys.round().astype(int), xs.round().astype(int); p, n = P[yi, xi] + rng.normal(0, .0002, (len(s), 3)), norm(NN[yi, xi]); k = len(p); sg = side_of(xi)
    ribbons("hair__brow", p, n, np.stack([sg * (1.0 - .75 * np.clip((s - .75) / .25, 0, 1)), .55 * s ** 2 * 1.4 - off * .35 - .15, 0 * s], -1) + rng.normal(0, .12, (k, 3)), R(k, .0082 if MAN else .0062, .0014) * np.interp(s, [0, .3, 1], [.7, 1, .85]), R(k, .0010 if MAN else .00055, .0001), R(k, .16, .06), .16, .12, seg=4, grey=BROW)
# 속눈썹: 눈꺼풀 가장자리를 따라
for side, up, lo in ((-1, (36, 37, 38, 39), (36, 41, 40, 39)), (1, (45, 44, 43, 42), (45, 46, 47, 42))):
    for idx, L, cnt in ((up, .0085, 95), (lo, .0050, 60)):
        a = LM[list(idx)]; s = np.sort(rng.uniform(.03, .9, cnt)); isup = idx is up
        xs, ys = np.interp(s, [0, .36, .72, 1], a[:, 0]), np.interp(s, [0, .36, .72, 1], a[:, 1])
        yi, xi = ys.round().astype(int), xs.round().astype(int); p = P[yi, xi]
        good = ~np.isnan(p[:, 0]); p, s = p[good], s[good]; k = len(p)
        o = np.stack([side * np.interp(s, [0, 1], [.75, -.15]), np.full(k, .25 if isup else -.55), np.ones(k)], -1) + rng.normal(0, .10, (k, 3))
        n = norm(np.stack([0 * s, np.full(k, 1. if isup else -1.), .35 * np.ones(k)], -1))
        ribbons("lash__" + ("r" if side < 0 else "l"), p, n, o, R(k, L, L * .12) * np.interp(s, [0, .3, 1], [1, 1, .7]), R(k, .0011, .0002), np.full(k, .05), .10, -.75 if isup else .25, seg=4, grey=.1)
def lock(pts, ns, root, spread, tight, swell):
    """가까운 띠끼리 끝으로 갈수록 모아 타래를 짓는다. spread: 타래 사이의 거리, tight: 모이는 정도, swell: 타래마다 다르게 뜨는 높이"""
    k, steps = pts.shape[:2]; lead = rng.permutation(k)[:max(4, int(k * min(1, (.0016 / spread) ** 2 * 6)))]
    mine = lead[cKDTree(root[lead]).query(root)[1]]; t = np.linspace(0, 1, steps)[None, :, None] ** 1.3
    high = rng.random(k)[mine][:, None, None] * swell * np.minimum(1, np.linspace(0, 2, steps))[None, :, None]
    return pts[mine] + (pts - pts[mine]) * (1 - tight * t) + ns * high


def combed(layers, length, flow, inside):
    """두피를 따라 눕혀 빗은 머리. layers: (1제곱센티미터의 띠 수, 뜬 높이, 띠의 너비, 센 정도)"""
    flat = ok & (cv2.dilate(ear, np.ones((5, 5))) < .1); surf, sn = P[flat], norm(NN[flat]); near = cKDTree(surf)
    shell = ok & (ear > .3); shellp, shelln = P[shell], norm(NN[shell]); face = shelln @ TURN.T @ np.array([1., 0, 0]) * np.sign((shellp - hc) @ TURN.T @ np.array([1., 0, 0])) > .1; bowl = cKDTree(shellp[face])     # 귓바퀴의 바깥을 보는 쪽
    for density, off, wid, tone in layers:
        if GREY is not None: tone = GREY + (tone - layers[1][3]) * .5
        p, n, x, y = scatter(scalp * low, density); m = inside(p); p, n = p[m], n[m]; k = len(p); sg = np.sign((p - hc) @ TURN.T @ np.array([1., 0, 0])); sg[sg == 0] = 1
        if HEAD == "bun":   # 반대쪽에서 가르마를 넘어와, 가르마에 맨살이 넓게 드러나지 않게 한다
            f = flow(sg, p) @ TURN; f = norm(f - n * (f * n).sum(1, keepdims=True)); j = near.query(p - f * rng.uniform(.006, .016, (k, 1)))[1]; p, n = surf[j] + sn[j] * .0012, sn[j]
        seg, q, pts, dirs, ns = 6, p.copy(), [p - n * .0006], [], [n]; L = R(k, length, length * .165); wob = rng.normal(0, .17 if HEAD != "short" and off > .007 else .10, (k, 3))      # 가장 바깥은 잔머리가 흩어진다
        hang = rng.uniform(.8, 1.2, k)[:, None] * [0, 1, 0] + [1, 0, 1]
        for i in range(seg):
            f = (flow(sg, q) * hang) @ TURN + wob; m = ns[-1]; t = norm(f - m * (f * m).sum(1, keepdims=True)); dirs.append(t)
            q = q + t * (L / seg)[:, None]; j = near.query(q)[1]; m = sn[j]; lift = off * min(1, (i + 1) / 3) * rng.uniform(.8, 1.2, k); q = surf[j] + (q - surf[j]) - m * ((q - surf[j]) * m).sum(1, keepdims=True) + m * lift[:, None]
            pts.append(q); ns.append(m)
        dirs.append(dirs[-1]); pts, dirs, ns = np.stack(pts, 1), np.stack(dirs, 1), np.stack(ns, 1)
        clear = (bowl.query(pts.reshape(-1, 3))[0].reshape(k, -1) > .0085).all(1) & (bowl.query(p)[0] > .0130)         # 귓속과 귓바퀴 위를 지나는 띠는 뺀다
        pts, dirs, ns, L, p = pts[clear], dirs[clear], ns[clear], L[clear], p[clear]; k = len(p); pts = lock(pts, ns, p, *(LOCKS[HEAD])); side = norm(np.cross(dirs, ns)); w = R(k, wid / THIN ** .7, wid * .2)[:, None, None] * np.interp(np.linspace(0, 1, seg + 1), [0, .5, .8, 1], [.75, 1, .80, .35])[None, :, None] / 2
        V = np.stack([pts - side * w, pts + side * w], 2).reshape(-1, 3); base = np.arange(k)[:, None] * (seg + 1) * 2 + np.arange(seg)[None] * 2; F = np.stack([base, base + 1, base + 3, base + 2], -1).reshape(-1, 4)
        cc = rng.integers(0, 4, k); u0, u1, yy = cc / 4 + .01, (cc + 1) / 4 - .01, np.linspace(1, .12, seg + 1); UV = np.zeros((k, seg, 4, 2))
        for s in range(seg):
            UV[:, s] = np.stack([np.stack([a, np.full(k, yy[b])], -1) for a, b in ((u0, s), (u1, s), (u1, s + 1), (u0, s + 1))], 1)
        o = out.setdefault("hair__head", [[], [], [], [], [], 0, []]); o[0].append(V); o[1].append(F + o[5]); o[2].append(UV.reshape(-1, 4, 2)); o[3].append(np.repeat(ns, 2, 1).reshape(-1, 3))
        o[4].append(np.repeat(np.c_[np.clip(tone + rng.normal(0, .14, k), 0, 1), rng.random(k)], (seg + 1) * 2, 0)); o[5] += len(V); o[6].append(np.repeat(p, (seg + 1) * 2, 0))


# 모자 밑 옆머리와 뒷머리
scalp = poly([(548, 660), (590, 655), (625, 540), (690, 420), (770, 330), (1025, 285), (1025, -40), (-40, -40), (-40, 1185), (120, 1175), (250, 1060), (300, 1010), (300, 640), (420, 590), (500, 620)], 7)
if HEAD == "back":   # 관자놀이가 깊이 벗어졌다
    scalp = poly([(548, 660), (590, 655), (618, 545), (650, 430), (672, 330), (735, 268), (815, 268), (910, 312), (1025, 330), (1025, -40), (-40, -40), (-40, 1185), (120, 1175), (250, 1060), (300, 1010), (300, 640), (420, 590), (500, 620)], 9)
if HEAD in ("veiled", "bun", "short", "long"):   # 이마의 머리선이 더 낮고 둥글다
    scalp = np.maximum(scalp, poly([(560, 760), (600, 720), (632, 610), (700, 505), (800, 435), (1025, 402), (1025, 200), (500, 200), (480, 700)], 5))
    if HEAD == "bun" or MANE: scalp = np.maximum(scalp, poly([(560, 820), (610, 800), (650, 690), (728, 590), (822, 528), (1025, 500), (1025, 200), (500, 200), (480, 700)], 5))   # 수건이 가리지 않아 이마가 넓어 보인다
scalp *= 1 - np.clip(cv2.dilate(ear, np.ones((7, 7))), 0, 1)
low = np.nan_to_num(P[..., 1]) < v[d["g_head"] > .5][:, 1].max() - .055
def plait(path, pn, fat=1., slim=1.):
    """세 갈래로 땋은 머리를 길을 따라 놓는다. pn은 길마다 바깥쪽, fat은 굵기, slim은 끝의 가늘기."""
    at = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]; ways = norm(np.gradient(path, axis=0)); across = norm(np.cross(ways, pn)); turn = 2 * np.pi / (.046 * fat)
    for strand in range(3):
        k, seg = int(620 * (1 + THIN) / 2 * at[-1] / .42), 6; L = R(k, .034, .005); s0 = rng.uniform(-.004, at[-1] - .02, k); a0 = rng.uniform(0, 2 * np.pi, k); ss = np.clip(s0[:, None] + np.linspace(0, 1, seg + 1)[None] * L[:, None], 0, at[-1]); ph = ss * turn + strand * 2 * np.pi / 3
        I = lambda M: np.stack([np.interp(ss, at, M[:, j]) for j in range(3)], -1); thin_ = (np.clip(np.minimum(ss, at[-1] - ss) / .03, .45, 1) * np.interp(ss, [0, at[-1] * .55, at[-1]], [1, 1, slim]))[..., None]; mid = I(path) + I(across) * np.sin(ph)[..., None] * .0095 * fat * thin_ + I(pn) * (.0075 + .0042 * np.sin(2 * ph))[..., None] * fat * thin_
        ns = norm(I(across) * np.cos(a0)[:, None, None] + I(pn) * np.sin(a0)[:, None, None]); pts = mid + ns * .0070 * fat * thin_ * rng.uniform(.88, 1.08, (k, 1, 1)); side = norm(np.cross(np.gradient(pts, axis=1), ns)); w = R(k, .0062, .0012)[:, None, None] / 2; V = np.stack([pts - side * w, pts + side * w], 2).reshape(-1, 3)
        base = np.arange(k)[:, None] * (seg + 1) * 2 + np.arange(seg)[None] * 2; F = np.stack([base, base + 1, base + 3, base + 2], -1).reshape(-1, 4); cc = rng.integers(0, 4, k); u0, u1, yy = cc / 4 + .01, (cc + 1) / 4 - .01, np.linspace(.98, .30, seg + 1)
        UV = np.stack([np.stack([np.stack([a_, np.full(k, yy[b])], -1) for a_, b in ((u0, s), (u1, s), (u1, s + 1), (u0, s + 1))], 1) for s in range(seg)], 1)
        o = out["hair__head"]; o[0].append(V); o[1].append(F + o[5]); o[2].append(UV.reshape(-1, 4, 2)); o[3].append(np.repeat(ns, 2, 1).reshape(-1, 3)); o[4].append(np.repeat(np.c_[np.clip((GREY or 0) + .1 + rng.normal(0, .14, k), 0, 1), rng.random(k)], (seg + 1) * 2, 0)); o[5] += len(V); o[6].append(np.repeat(I(path)[:, 0] - I(pn)[:, 0] * .004, (seg + 1) * 2, 0))


def flowing(layers, length, swell):
    """가르마에서 두피를 따라 내려오다가, 귀 밑부터는 물결치며 목까지 늘어지는 머리. layers는 combed와 같다."""
    flat = ok & (cv2.dilate(ear, np.ones((5, 5))) < .1); surf, sn = P[flat], norm(NN[flat]); near = cKDTree(surf); all_ = cKDTree(v); seg = 18 if MANE else 13
    for density, off, wid, tone in layers:
        if GREY is not None: tone = GREY + (tone - layers[1][3]) * .5
        p, n, x, y = scatter(scalp * low, density); m = (p[:, 1] > eyes - .09) & ((p[:, 2] < eyefront - .016) | (p[:, 1] > eyes + .040)); p, n = p[m], n[m]
        k = len(p); X = (p - hc) @ TURN.T @ np.array([1., 0, 0]) - .006; sg = np.where(X >= 0, 1., -1.)
        high = np.clip((p[:, 1] - eyes) / .11, 0, 1); L = R(k, length, length * .08) * (.80 + .30 * high); q = p.copy(); t = None; pts, dirs, ns = [p - n * .0006], [], [n]
        seed = cKDTree(p[::max(1, k // 70)]).query(p)[1]; ph = rng.uniform(0, 6.3, seed.max() + 1)[seed] + rng.normal(0, .25, k); lean = rng.normal(0, .10, (seed.max() + 1, 3))[seed] + rng.normal(0, .05, (k, 3))
        for i in range(seg):
            m = ns[-1]; rel = (q - hc) @ TURN.T; up = np.clip((q[:, 1] - eyes - .020) / .055, 0, 1)[:, None]; back_ = np.clip((.030 - rel[:, 2]) / .07, 0, 1)
            top = np.stack([sg * (1 - .55 * back_), -.35 - .5 * back_, -.42 - .25 * back_], -1) @ TURN; fall = np.stack([sg * .03, -np.ones(k), np.where(rel[:, 2] > .02, -.38, -.02)], -1); f = top * up + fall * (1 - up) + lean
            f = norm(f if t is None else t * .45 + norm(f) * .75); free = q[:, 1] < eyes + .012
            f = np.where(free[:, None], f, norm(f - m * (f * m).sum(1, keepdims=True))); t = f; q = q + f * (L / seg)[:, None]
            j = near.query(q)[1]; m1 = sn[j]; lift = off * min(1, (i + 1) / 3); on = surf[j] + (q - surf[j]) - m1 * ((q - surf[j]) * m1).sum(1, keepdims=True) + m1 * lift
            s = np.clip((q[:, 1] - eyes - .005) / .03, 0, 1)[:, None]; q = on * s + q * (1 - s)
            dist, j = all_.query(q); away = vn[j]; deep = ((q - v[j]) * away).sum(1); want = off + swell * np.clip((eyes + .03 - q[:, 1]) / .05, 0, 1) * np.clip((q[:, 1] - eyes + .19) / .10, .35, 1); want = want + (.030 * np.clip((eyes - .13 - q[:, 1]) / .05, 0, 1) if MANE else 0); short_ = np.clip(want - deep, 0, .04 if MANE else .03) * (dist < .05); q = q + away * short_[:, None]
            out_ = norm(np.stack([q[:, 0] - hc[0], 0 * sg, q[:, 2] - hc[2] + .02], -1)); down = np.clip((eyes - q[:, 1]) / .10, 0, 1); q = q + out_ * (np.sin(ph + q[:, 1] * 95) * .0045 * down)[:, None]
            pts.append(q.copy()); dirs.append(norm(pts[-1] - pts[-2])); ns.append(norm(m1 * s + out_ * (1 - s)))
        dirs.append(dirs[-1]); pts, dirs, ns = np.stack(pts, 1), np.stack(dirs, 1), np.stack(ns, 1)
        if MANE:       # 얼굴 앞을 지나는 가닥은 뺀다
            keep = ~((np.abs(pts[..., 0] - hc[0]) < .066) & (pts[..., 2] > eyefront - .034) & (pts[..., 1] < eyes + .045) & (pts[..., 1] > eyes - .15)).any(1) & ~((np.abs(pts[..., 0] - hc[0]) < .050) & (pts[..., 2] > hc[2] - .005) & (pts[..., 1] < eyes - .09)).any(1); pts, dirs, ns, p, L, sg = pts[keep], dirs[keep], ns[keep], p[keep], L[keep], sg[keep]; k = len(p)
        pts = lock(pts, ns, p, *(LOCKS[HEAD]))
        if MANE:       # 뭉치면서 목 앞으로 넘어온 가닥도 뺀다
            keep = ~((np.abs(pts[..., 0] - hc[0]) < .064) & (pts[..., 2] > hc[2] - .012) & (pts[..., 1] < eyes - .085)).any(1); pts, ns, p, L, sg = pts[keep], ns[keep], p[keep], L[keep], sg[keep]; k = len(p)
        dirs = norm(np.gradient(pts, axis=1))
        side = norm(np.cross(dirs, ns)); w = R(k, wid / THIN ** .7, wid * .2)[:, None, None] * np.interp(np.linspace(0, 1, seg + 1), [0, .3, .8, 1], [.75, 1, .85, .30])[None, :, None] / 2
        V = np.stack([pts - side * w, pts + side * w], 2).reshape(-1, 3); base = np.arange(k)[:, None] * (seg + 1) * 2 + np.arange(seg)[None] * 2; F = np.stack([base, base + 1, base + 3, base + 2], -1).reshape(-1, 4)
        cc = rng.integers(0, 4, k); u0, u1, yy = cc / 4 + .01, (cc + 1) / 4 - .01, np.linspace(1, .06, seg + 1); UV = np.stack([np.stack([np.stack([a, np.full(k, yy[b])], -1) for a, b in ((u0, s), (u1, s), (u1, s + 1), (u0, s + 1))], 1) for s in range(seg)], 1)
        o = out.setdefault("hair__head", [[], [], [], [], [], 0, []]); o[0].append(V); o[1].append(F + o[5]); o[2].append(UV.reshape(-1, 4, 2)); o[3].append(np.repeat(ns, 2, 1).reshape(-1, 3))
        o[4].append(np.repeat(np.c_[np.clip(tone + rng.normal(0, .14, k), 0, 1), rng.random(k)], (seg + 1) * 2, 0)); o[5] += len(V); low_ = np.clip((eyes - .10 - pts[..., 1:2]) / .07, 0, 1) * MANE; o[6].append(np.repeat((p[:, None] * (1 - low_) + pts * low_).reshape(-1, 3), 2, 0))


if HEAD == "capped":
    p, n, x, y = scatter(scalp * low, 15)
    m = np.linalg.norm(p - v[d["g_mouth_sock"] > .5].mean(0), axis=1) > .075; p, n, x, y = p[m], n[m], x[m], y[m]   # 입안도 이 칸에 펼쳐져 있어 뺀다
    k = len(p); sg = side_of(x)
    ribbons("hair__head", p, n, np.stack([sg * .05, -.85 * np.ones(k), -.75 * np.ones(k)], -1) + rng.normal(0, .14, (k, 3)), R(k, .021, .005), R(k, .0050, .0010), R(k, .24, .08), .22, .15, seg=4, grey=.30)
elif HEAD == "back":   # 두피를 따라 뒤로 빗어 넘긴 짧지 않은 센 머리
    hc = v[d["g_head"] > .5].mean(0); eyes, eyefront = v[d["g_left_eye"] > .5][:, 1].mean(), v[d["g_left_eye"] > .5][:, 2].max(); low = np.nan_to_num(P[..., 1]) > eyes - .085
    combed(((3.2, .0014, .0110, .66), (2.4, .0036, .0095, .78), (1.6, .0056, .0065, .90)), .058, lambda sg, q: np.stack([sg * .16, np.where(q[:, 1] > eyes + .05, .10, -.62), -.85 * np.ones(len(q))], -1), lambda p: (p[:, 1] > eyes - .085) & (p[:, 2] < eyefront - .02))
elif HEAD == "short":   # 옆 가르마에서 넘긴 짧은 머리. 정수리는 앞으로 쓸리고 옆과 뒤는 아래로 눕는다
    H = v[d["g_head"] > .5]; hc = H.mean(0); eyes, eyefront, crown = v[d["g_left_eye"] > .5][:, 1].mean(), v[d["g_left_eye"] > .5][:, 2].max(), H[:, 1].max(); low = np.nan_to_num(P[..., 1]) > eyes - .095

    def swept(sg, q):
        up = np.clip((q[:, 1] - eyes - .035) / .05, 0, 1); x = (q - hc) @ TURN.T @ np.array([1., 0, 0]); fore = np.clip((q[:, 2] - hc[2]) / .06, -1, 1)
        top = np.stack([np.where(x > -.028, .85, -.75) * (1 - .85 * np.clip(fore * 1.6, 0, 1)),   # 앞머리는 갈라지지 않고 이마로 내려온다
                         -.10 - .25 * np.clip(fore, 0, 1), .45 + .25 * fore], -1); side = np.stack([sg * .1, -np.ones(len(q)), np.where(q[:, 2] > hc[2], .15, -.35)], -1)
        return top * up[:, None] + side * (1 - up[:, None])
    combed(((4.2, .0020, .0110, .2), (3.8, .0050, .0095, .3), (3.2, .0085, .0080, .4), (2.0, .0120, .0065, .5)), .051, swept, lambda p: (p[:, 1] > eyes - .095) & ((p[:, 2] < eyefront - .012) | (p[:, 1] > eyes + .045)))
elif HEAD == "long":
    H = v[d["g_head"] > .5]; hc = H.mean(0); eyes, eyefront = v[d["g_left_eye"] > .5][:, 1].mean(), v[d["g_left_eye"] > .5][:, 2].max(); low = np.nan_to_num(P[..., 1]) > eyes - .095
    if MANE:           # 정수리에서 귀 위까지는 두피에 붙여 빗는다
        HEAD = "bun"; combed(((3.0, .0022, .0095, .10), (2.8, .0050, .0085, .20), (1.6, .0080, .0060, .30)), .085, lambda sg, q: np.stack([sg * .95, -.55 * np.ones(len(q)), -.42 * np.ones(len(q))], -1), lambda p: p[:, 1] > eyes + .005); HEAD = "long"
    flowing(((2.0, .0020, .0120, .10), (1.9, .0050, .0105, .20), (1.5, .0085, .0085, .32), (.7, .0115, .0060, .42)) if MANE else ((3.0, .0020, .0120, .10), (2.8, .0050, .0105, .20), (2.2, .0085, .0085, .32), (1.0, .0115, .0060, .42)), *((.36, .016) if MANE else (.205, .012)))
elif HEAD == "bun":   # 가르마에서 뒤로 모아 틀어 올린다
    H = v[d["g_head"] > .5]; hc = H.mean(0); eyes = v[d["g_left_eye"] > .5][:, 1].mean(); high = eyes + .030; ring = H[np.abs(H[:, 1] - high) < .01]
    knot = np.array([hc[0], high, ring[:, 2].min() - .012]); low = np.nan_to_num(P[..., 1]) > eyes - .115; back = np.array([0, .25, -1.]) @ TURN; back /= np.linalg.norm(back)

    def gathered(sg, q):
        to = norm(knot - q); near = np.clip((knot[2] + .16 - q[:, 2]) / .10, 0, 1)[:, None]; part = np.stack([sg * .9, -.30 * np.ones(len(q)), -.75 * np.ones(len(q))], -1)
        return (part * (1 - near) + to * near) @ TURN.T
    combed(((3.0, .0020, .0095, .10), (2.8, .0044, .0080, .18), (2.0, .0068, .0055, .28), (.35, .0088, .0036, .32)), .080, gathered, lambda p: (p[:, 1] > eyes - .115) & ((p[:, 1] > eyes - .05) | (p[:, 2] < hc[2] + .005)))
    # 머리선에서 삐져나온 짧은 잔머리. 이마와 머리의 경계가 모자처럼 또렷하지 않게 한다
    line = ((scalp > .12) & (scalp < .75) & ~(cv2.dilate(ear, np.ones((9, 9))) > .1)).astype(float)
    p, n, x, y = scatter(line * low, 30); m = (p[:, 1] > eyes - .03) & (p[:, 2] > hc[2] - .02); p, n = p[m], n[m]; k = len(p); sg = np.sign((p - hc) @ TURN.T @ np.array([1., 0, 0])); sg[sg == 0] = 1
    ribbons("hair__head", p, n, gathered(sg, p) @ TURN + rng.normal(0, .28, (k, 3)), R(k, .013 if "brow" not in OWN else .007, .0025), R(k, .0013, .0003), R(k, .16, .06), .10, .20, seg=4, grey=.24 if GREY is None else GREY)
    # 틀어 올린 머리: 굵은 타래가 가운데를 두 바퀴 감는다
    A = norm(np.cross(back, [1., 0, 0])); C = np.cross(A, back)
    for turn, (major, minor, lift, n) in enumerate(((.030, .0165, .006, 420), (.012, .0150, .020, 220))):
        k = int(n * (1 + THIN) / 2); a0, f0 = rng.uniform(0, 2 * np.pi, k), rng.uniform(0, 2 * np.pi, k); seg = 6; t = np.linspace(0, 1, seg + 1)[None]; a = a0[:, None] + t * 1.5; f = f0[:, None] + t * .9
        out_ = np.cos(a)[..., None] * C + np.sin(a)[..., None] * A; ns = np.cos(f)[..., None] * out_ + np.sin(f)[..., None] * back; pts = knot + back * lift + out_ * major + ns * (minor * rng.uniform(.88, 1.06, (k, 1)))[..., None]
        side = norm(np.cross(np.gradient(pts, axis=1), ns)); w = R(k, .0072, .0014)[:, None, None] / 2; V = np.stack([pts - side * w, pts + side * w], 2).reshape(-1, 3)
        base = np.arange(k)[:, None] * (seg + 1) * 2 + np.arange(seg)[None] * 2; F = np.stack([base, base + 1, base + 3, base + 2], -1).reshape(-1, 4); cc = rng.integers(0, 4, k); u0, u1, yy = cc / 4 + .01, (cc + 1) / 4 - .01, np.linspace(.98, .25, seg + 1)
        UV = np.stack([np.stack([np.stack([a_, np.full(k, yy[b])], -1) for a_, b in ((u0, s), (u1, s), (u1, s + 1), (u0, s + 1))], 1) for s in range(seg)], 1)
        o = out["hair__head"]; o[0].append(V); o[1].append(F + o[5]); o[2].append(UV.reshape(-1, 4, 2)); o[3].append(np.repeat(ns, 2, 1).reshape(-1, 3)); o[4].append(np.repeat(np.c_[np.clip((GREY or 0) + rng.normal(0, .14, k), 0, 1), rng.random(k)], (seg + 1) * 2, 0)); o[5] += len(V); o[6].append(np.repeat(np.repeat(knot[None] + [0, 0, .03], k, 0), (seg + 1) * 2, 0))
    if CROWN:      # 세 갈래로 땋은 머리를 귀 뒤에서 정수리 앞으로 둘러 올린다
        flat = ok & (cv2.dilate(ear, np.ones((5, 5))) < .1); top = P[flat]; tn = norm(NN[flat]); g = np.linspace(-1.62, 1.62, 260); c0 = np.array([hc[0], eyes + .004, hc[2] - .012]); lean = norm(np.array([0, 1., .16])); path, pn = [], []
        rel = top - c0; far = np.linalg.norm(rel, axis=1); un = rel / far[:, None]; look = cKDTree(un)
        for q in g:
            i = look.query(norm(np.array([1., 0, 0]) * np.sin(q) + lean * np.cos(q)), k=30)[1]; path.append(top[i].mean(0)); pn.append(norm(tn[i].mean(0)))
        from scipy.ndimage import gaussian_filter1d
        path, pn = gaussian_filter1d(np.array(path), 6, axis=0, mode="nearest"), norm(gaussian_filter1d(np.array(pn), 8, axis=0, mode="nearest"))
        plait(path, pn)
    if LONG:       # 목덜미에서 하나로 땋아 왼어깨 앞으로 늘어뜨린다. 젖혀 놓은 두건 위에 얹히게 살에서 조금 띄운다
        from scipy.ndimage import gaussian_filter1d
        path = [knot + [0, -.004, -.004]]
        def front(x, y):
            near = v[(np.abs(v[:, 0] - hc[0] - x) < .022) & (np.abs(v[:, 1] - y) < .022)]; return near[:, 2].max()
        shoulder = lambda x: v[(np.abs(v[:, 0] - hc[0] - x) < .015) & (v[:, 1] < eyes - .12) & (np.abs(v[:, 2] - hc[2] + .02) < .05)][:, 1].max()
        path += [np.array([hc[0] + .022, eyes - .060, knot[2] + .004]), np.array([hc[0] + .058, eyes - .120, hc[2] - .070])]
        path += [np.array([hc[0] + .092, shoulder(.092) + .050, hc[2] - .020])]
        for x, dy in ((.100, .055), (.098, .110), (.092, .170), (.088, .230), (.086, .290), (.085, .345)):
            y = shoulder(.092) - dy; path.append(np.array([hc[0] + x, y, front(x, y) + .040 - .012 * min(dy / .2, 1)]))
        path = np.array(path); q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]; g = np.linspace(0, q[-1], 220); path = gaussian_filter1d(np.stack([np.interp(g, q, path[:, j]) for j in range(3)], -1), 9, axis=0, mode="nearest")
        core = np.stack([np.full(220, hc[0] + .03), path[:, 1] - .06, np.full(220, hc[2] - .01)], -1); pn = norm(gaussian_filter1d(norm(path - core), 8, axis=0, mode="nearest"))
        plait(path, pn, 1.45, .62)
else:   # 가운데 가르마에서 귀 뒤로, 두피를 따라 빗어 넘긴다
    low = np.nan_to_num(P[..., 2]) > np.nanpercentile(P[scalp > .5][:, 2], 38)   # 나머지는 머릿수건이 덮는다
    hc = v[d["g_head"] > .5].mean(0); eyes = v[d["g_left_eye"] > .5][:, 1].mean()   # 입안도 이 칸에 펼쳐져 있어 높이로 뺀다
    combed(((2.6, .0012, .0095, .10), (2.4, .0030, .0085, .18), (1.8, .0044, .0055, .28)), .085, lambda sg, q: np.stack([sg * .85, -.55 * np.ones(len(q)), -.62 * np.ones(len(q))], -1), lambda p: p[:, 1] > eyes - .055)
for nm, (V, F, U, NNN, C, _, RT) in out.items():
    np.savez(f"{B}/part_{nm}.npz", v=np.concatenate(V), f=np.concatenate(F), uv=np.concatenate(U), n=np.concatenate(NNN), c=np.concatenate(C), root=np.concatenate(RT)); print(nm, sum(map(len, F)) * 2, "tris")

NAME = "head_color.webp" if WHO == "baker" else os.path.basename(WHO).split(".")[0] + "_head_color.webp"
# 털 밑의 살갗에 그늘과 짧은 털을 그려, 띠 사이로 맨살이 비치지 않게 한다
skin = np.asarray(Image.open(f"{B}/head_color.png").convert("RGB")).astype(np.float32) / 255; M = skin.shape[0]
under = cv2.resize(cv2.GaussianBlur(np.maximum(np.maximum(beard * (1 - lip), must), scalp * low * .8).astype(np.float32), (0, 0), 6), (M, M))
if BEARD in ("whiskers", "stubble"): under = np.maximum(under, cv2.resize(stubble * (.22 if BEARD == "whiskers" else .34), (M, M)))   # 며칠 깎지 않은 턱
hairs = np.zeros((M, M), np.float32); ys, xs = np.where(rng.random((M, M)) < under * .035)
for x, y in zip(xs.tolist(), ys.tolist()):
    cv2.line(hairs, (x, y), (x + int(rng.integers(-3, 4)), y + int(rng.integers(4, 10))), float(rng.uniform(.4, 1)), 1, cv2.LINE_AA)
shade = np.clip(under * (.24 if HEAD == "back" else .42) + hairs * .30, 0, .75)[..., None]
face = Image.fromarray((np.clip(skin * (1 - shade * np.array([.62, .66, .66])), 0, 1) * 255).astype(np.uint8))
if OWN and HEAD != "back":   # 머리밑은 머리카락 빛으로 물들인다. 뿌리 사이로 흰 살이 비치면 가발처럼 보인다
    dark, light = (np.array(c, np.float32) for c in json.load(open(WHO, encoding="utf-8"))["hair"][:2]); root = (dark ** 1.25 * .8 * (1 - GREY * .5) + .20 * GREY * .5) ** (1 / 2.2)
    crown = cv2.resize(cv2.GaussianBlur((scalp * low).astype(np.float32), (0, 0), 5), (M, M)); grain = cv2.GaussianBlur(rng.random((M, M)).astype(np.float32), (0, 0), 1.6); grain = (grain - grain.mean()) / grain.std()
    cover = np.clip(np.clip(crown * 1.5 - .25, 0, 1) * (.88 + .06 * grain), 0, .96)[..., None]
    face = Image.fromarray((np.clip(skin * (1 - shade * np.array([.62, .66, .66])) * (1 - cover) + root * cover, 0, 1) * 255).astype(np.uint8))
if "brow" in OWN:   # 눈썹 밑의 살갗도 털빛으로 물들인다. 띠만으로는 멀리서 눈썹이 사라진다
    dark = np.array(json.load(open(WHO, encoding="utf-8"))["hair"][0], np.float32); root = (dark * (1 - GREY * .6) + .22 * GREY * .6) ** (1 / 2.2); ink = np.zeros((M, M), np.float32); u = np.linspace(0, 1, 5)
    for a in (LM[17:22], LM[22:27]):
        q = a if a[-1][0] < 512 else a[::-1]; s = np.linspace(.04, .99, 60); mid = np.interp(s, u, q[:, 1]) - 1 - ARCH * np.interp(s, [0, .3, .65, 1], [-1.5, 4, 2, -1]); th = np.interp(s, [0, .25, .7, 1], [1.2, 3.0, 4.6, 4.2]) * (1 if MAN else .72) * THICK * .85
        side = np.stack([np.interp(s, u, q[:, 0]) + (3 if a[-1][0] < 512 else -3), mid], -1); ring = np.r_[side - np.c_[0 * th, th], (side + np.c_[0 * th, th])[::-1]] * M / 1024
        cv2.fillPoly(ink, [ring.round().astype(np.int32)], 1.)
    grain = cv2.GaussianBlur(rng.random((M, M)).astype(np.float32), (0, 0), 1.2); grain = (grain - grain.mean()) / grain.std()
    ink = np.clip(cv2.GaussianBlur(ink, (0, 0), 2.6 * M / 1024) * (.52 + .16 * grain) * min(DENSE, 1.4), 0, .85)[..., None]; now = np.asarray(face).astype(np.float32) / 255
    face = Image.fromarray((np.clip(now * (1 - ink) + root * ink, 0, 1) * 255).astype(np.uint8))
if OWN: face = face.resize((1024, 1024), Image.LANCZOS)
face.save(os.path.join(os.path.dirname(TEX), NAME), quality=93)
