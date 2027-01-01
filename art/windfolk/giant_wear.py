"""언덕 거인이 걸친 것(찢긴 풍차의 돛, 양가죽, 방울, 통나무)과 무덤의 거인(뼈, 청동, 이끼, 선돌 망치).

/root/bv/bin/python art/windfolk/giant_wear.py [gear barrow arms]    뼈는 barrow_bones.py가 먼저 만든다
사람의 크기(키 1.75m)로 빚고 게임에서 네 배 넘게 키운다.
"""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, "../war"))
WHAT = sys.argv[1:]; sys.argv[1:] = []
import giants as G                                   # noqa: E402
from giants import block, chain, hang                # noqa: E402
from risen import GAME, girth, plate, loose          # noqa: E402
from clay import A, Base, Figure, blades, clod, ease, facing, fbm, frayed, grid, lathe, norm, save, shaken, tube, STUFF          # noqa: E402
BONES = "/root/build/barrow/bones.npz"
TRUNK = ["hips", "spine_1", "spine_2", "spine_3", "left_shoulder", "right_shoulder", "neck"]


def drape(g, P, stuff, hole=None, lift=.012, seed=0, bones=None, rust=.4, worn=.1):
    """몸 위에 두른 천. 가장 바깥의 살과 옷보다 lift만큼 밖에 둔다"""
    b = g.b; q = P.reshape(-1, 3).copy()
    for _ in range(2):
        d, k = b.tree.query(q, k=60); near = b.cloud[k]; out = q - A(0, 1, 0) * q[:, 1:2] - A(0, 0, -.005); out = norm(out * [1, 0, 1]); side = near - q[:, None]; along = (side * out[:, None]).sum(2); across = np.linalg.norm(side - along[..., None] * out[:, None], axis=2); push = np.where(across < .028, along, -9).max(1); q = q + out * np.maximum(push + lift, 0)[:, None]
    P = q.reshape(P.shape); P[:, 1:-1] = (P[:, :-2] + P[:, 1:-1] * 2 + P[:, 2:]) / 4
    v, f = grid(shaken(g.rng, P, .25)); f = frayed(v, f, hole) if hole is not None else f; g.add(v, f, stuff, bones(v) if callable(bones) else bones, rust, worn, two=True); return P


def mixed(b, v, names):
    """{뼈: 몫} → J, W"""
    J = np.zeros((len(v), 4), int); W = np.zeros((len(v), 4))
    for i, (n, w) in enumerate(names): J[:, i] = b.bone(n); W[:, i] = w
    return J, W / W.sum(1, keepdims=True)


def pelt(g, top, rows, fall, out, stuff="fur", bones=None, seed=0, length=.05, lift=.02):
    """목에서 늘어진 털가죽. top 윗가장자리, fall 늘어지는 길이, out 벌어지는 쪽"""
    t = np.linspace(0, 1, rows); P = np.array([top + out * (q ** .7)[..., None] - A(0, 1, 0) * (fall * q ** 1.4)[..., None] if False else top + out * q ** .7 - A(0, 1, 0) * (fall[:, None] * q ** 1.4) for q in t]); P = P + g.rng.normal(0, .005, P.shape); P = drape(g, P, stuff, None, lift, seed, bones, .6)
    locks(g, P, stuff, bones, length); return P


def locks(g, P, stuff, bones, length, many=5.5, curl=.35):
    """천 위에 심은 털 타래. 얇은 띠라 가볍다"""
    r = g.rng; v, f = grid(P); t = v[np.r_[f[:, [0, 1, 2]], f[:, [0, 2, 3]]]]; c = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); area = np.linalg.norm(c, axis=1) / 2; n = int(area.sum() * 1e3 * many); k = r.choice(len(t), n, p=area / area.sum()); u = r.random((n, 2)); u[u.sum(1) > 1] = 1 - u[u.sum(1) > 1]; p = t[k, 0] + (t[k, 1] - t[k, 0]) * u[:, :1] + (t[k, 2] - t[k, 0]) * u[:, 1:]
    up = norm(p * [1, 0, 1] + 1e-6); way = norm(A(0, -1, 0) + up * r.uniform(.05, .45, (n, 1)) + r.normal(0, .28, (n, 3)) * [1, .3, 1]); side = norm(np.cross(way, up)); L = length * r.uniform(.55, 1.35, n)[:, None]; w = r.uniform(.0060, .0135, n)[:, None]; V = []; bend = side * r.normal(0, curl, (n, 1))
    for q, s_ in ((0, .8), (.38, 1.), (.72, .7), (1., .08)): m = p + way * L * q + up * L * (.16 * np.sin(q * 2.6)) + bend * L * q * q - A(0, 1, 0) * L * .18 * q * q; V += [m - side * w * s_, m + up * w * .55 * s_, m + side * w * s_]
    V = np.stack(V, 1); F = np.array([[i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3] for i in range(3) for j in range(2)]); F = (np.arange(n)[:, None, None] * 12 + F[None]).reshape(-1, 4); V = V.reshape(-1, 3); g.add(V, F, stuff, bones(V) if callable(bones) else bones, .35, two=True, smooth="locks")


def rope(g, line, r0=.0052, bone=None, strands=2, turn=95.):
    """꼰 밧줄"""
    line = np.asarray(line, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]; n = max(int(s[-1] / .017), 6); t = np.linspace(0, s[-1], n); L = np.stack([np.interp(t, s, line[:, k]) for k in range(3)], 1); d = norm(np.gradient(L, axis=0)); x = norm(np.cross(d, [.13, .97, .21])); y = np.cross(d, x)
    for k in range(strands): a = t * turn + k * 2 * np.pi / strands; v, f = tube(L + (x * np.cos(a)[:, None] + y * np.sin(a)[:, None]) * r0 * .55, r0 * .62, 4); g.add(v, f, "root", bone(v) if callable(bone) else bone, .3, .3)


def bell(g, at, r, bone, lean=(0, 0, 0)):
    v, f = lathe([(r * .25, 0), (r * .62, -r * .12), (r * .74, -r * .8), (r, -r * 1.55), (r * .92, -r * 1.55), (r * .6, -r * .5)], 12, at, norm(A(0, 1, 0) + A(*lean))); g.add(v, f, "brass", bone, .02, .95); v, f = lathe([(.0005, -r * 1.75), (r * .2, -r * 1.6), (.0005, -r * 1.4)], 6, at); g.add(v, f, "iron", bone, .6); a = np.linspace(-1.6, 1.6, 7); g.add(*tube(at + np.c_[np.sin(a) * r * .22, np.cos(a) * r * .3, 0 * a], r * .07, 4, up=(0, 0, 1)), "iron", bone, .6)


def gear():
    b = Base(f"{GAME}/people/models/hillgiant.glb"); g = Figure(b, 17); J = b.at; r = g.rng
    # 등에 두른 풍차의 돛. 어깨에서 밧줄로 묶고 무릎까지 늘어진다
    a = np.linspace(-1.95, 1.95, 41); rows = np.linspace(0, 1, 27); P = []
    for q in rows:
        wide = .205 + .10 * ease(q, 0, .25) + .05 * q; deep = .135 + .07 * ease(q, 0, .2) + .10 * q; fold = .016 * np.sin(a * 9 + 1.3) * ease(q, .08, .5) + .010 * np.sin(a * 17 + q * 3) * q; y = 1.455 - .92 * q - .03 * np.cos(a * 5) * q + .03 * (1 - np.cos(a)) * (1 - q)
        P.append(np.stack([np.sin(a) * (wide + fold), y, -np.cos(a) * (deep + fold) - .015], 1))
    P = np.array(P); torn = lambda c: (c[:, 1] < .60 + .17 * fbm(np.c_[np.arctan2(c[:, 0], -c[:, 2]) * 2, 0 * c[:, 0], 0 * c[:, 0] + 3], 1.7)) | (fbm(c + 4, 6) > .62) | ((np.abs(np.sin(np.arctan2(c[:, 0], -c[:, 2]) * 3.1 + 1)) < .09) & (c[:, 1] < .95 + .2 * fbm(c * [1, 0, 1] + 8, 3)))
    cloak = lambda v: mixed(b, v, [("spine_3", ease(v[:, 1], 1.10, 1.32)), ("spine_1", ease(v[:, 1], .92, 1.10) * (1 - ease(v[:, 1], 1.10, 1.32)) + 1e-4), ("hips", (1 - ease(v[:, 1], .92, 1.10)) * .999)])
    Q = drape(g, P, "linen", torn, .030, 0, cloak, .5)
    for row in (0,): rope(g, Q[row], .0070, "spine_3")
    for k in (9, 20, 31):          # 돛에 달린 나무 살의 도막
        L = Q[3:19, k] * 1.; L = L + norm(L * [1, 0, 1]) * .016; L = L[:: 5]; g.add(*tube(L, .0095, 5), "wood", cloak(tube(L, .0095, 5)[0]), .3)
    # 어깨의 양가죽
    a = np.linspace(-2.75, 2.75, 46); top = np.stack([np.sin(a) * .098, 1.475 + .020 * np.cos(a), -np.cos(a) * .090 - .002], 1); out = np.stack([np.sin(a) * (.150 + .03 * np.abs(np.sin(a))), 0 * a, -np.cos(a) * .105], 1); hold = lambda v: (lambda s: mixed(b, v, [("spine_3", 1 - s), ("left_shoulder", s * (v[:, 0] > 0)), ("right_shoulder", s * (v[:, 0] <= 0))]))(.75 * ease(np.abs(v[:, 0]), .09, .19))
    pelt(g, top, 9, .20 + .07 * np.cos(a * 2.) + .05 * r.random(46), out, "fur", hold, 2, .058, .014)
    # 허리: 털가죽 두르개와 밧줄, 양 방울, 머리뼈
    c = J["hips"] + A(0, .085, 0); ang = np.linspace(-np.pi, np.pi, 41)[:-1]; R, rad, w = girth(b, J["hips"] + A(0, -.06, 0), J["spine_2"], np.array([.30, .55, .80]), ang, TRUNK); ring = lambda q, o=0: c + np.stack([np.sin(q) * (np.interp(q, ang, rad[1], period=2 * np.pi) + o), 0 * q, np.cos(q) * (np.interp(q, ang, rad[1], period=2 * np.pi) + o)], -1)
    a = np.linspace(-np.pi, np.pi, 53); low = lambda v: (lambda s: mixed(b, v, [("hips", 1 - s), ("left_leg", s * (v[:, 0] > 0)), ("right_leg", s * (v[:, 0] <= 0))]))(.62 * ease(-v[:, 1], -.90, -.68) * ease(np.abs(v[:, 0]), .0, .06))
    pelt(g, ring(a, .016), 9, .29 + .05 * np.sin(a * 3 + 1) + .05 * r.random(53), np.stack([np.sin(a) * .045, 0 * a, np.cos(a) * .050], 1), "fur", low, 5, .060, .012)
    for o, y in ((.034, -.004), (.037, .006), (.036, .016), (.035, .026), (.033, .036), (.034, .046)): rope(g, ring(np.linspace(-np.pi, np.pi, 45), o) + A(0, y, 0) + r.normal(0, .0012, (45, 3)), .0060, "hips")
    for q, s in ((-.55, .040), (-.20, .030), (.28, .050), (.62, .033), (1.9, .036)): p = ring(np.array([q]), .082)[0]; rope(g, [p + A(0, .02, 0), p - A(0, .020, 0), p - A(0, .055, 0)], .0032, "hips"); bell(g, p - A(0, .065, 0), s, "hips", (np.sin(q) * .1, 0, np.cos(q) * .1))
    # 가슴을 비스듬히 지르는 밧줄과 큰 종
    own = b.cj[np.arange(len(b.cj)), b.cw.argmax(1)]; body = np.isin(own, [b.bone(k) for k in TRUNK[:4]]); C = b.cloud[body]
    for o in (0, .014):          # 어깨에서 허리로 비스듬히
        t = np.linspace(0, 1, 30); L = []
        for q in t: y_ = 1.43 - .40 * q; x_ = -.125 + .27 * q; near = (np.abs(C[:, 1] - y_) < .02) & (np.abs(C[:, 0] - x_) < .03) & (C[:, 2] > 0); L.append([x_ + o, y_ + o * .7, (C[near, 2].max() if near.any() else .12) + .012])
        L = np.array(L); L[1:-1] = (L[:-2] + L[1:-1] * 2 + L[2:]) / 4; rope(g, L, .0062, None)
    # 팔뚝과 정강이에 감은 가죽, 밧줄
    for s, sg in (("left", 1), ("right", -1)):
        full = np.linspace(-np.pi, np.pi, 19)[:-1]; P_, _, w = girth(b, J[f"{s}_elbow"], J[f"{s}_hand"], np.linspace(.22, .92, 7), full, [f"{s}_elbow"], (sg * .9, 0, -.4)); plate(g, P_ + w[None] * .008, w, "leather", f"{s}_elbow", .006, True, rim=.004)
        for t0 in (.34, .56, .78): t = np.linspace(-np.pi, np.pi, 15); q = J[f"{s}_elbow"] + (J[f"{s}_hand"] - J[f"{s}_elbow"]) * t0; i = np.interp(t, full, np.arange(18)).astype(int) % 18; ringp = np.array([P_[int(round((t0 - .22) / .70 * 6)), k] + w[k] * .011 for k in range(18)]); ringp = np.r_[ringp, ringp[:2]]; [rope(g, ringp + norm(J[f"{s}_hand"] - J[f"{s}_elbow"]) * .008 * k, .0042, f"{s}_elbow") for k in range(3)]
        full = np.linspace(-np.pi, np.pi, 23)[:-1]; P_, _, w = girth(b, J[f"{s}_knee"], J[f"{s}_foot"], np.linspace(.16, .98, 8), full, [f"{s}_knee", f"{s}_foot"], (sg * .12, 0, 1)); q = P_ + w[None] * (.016 + .010 * np.linspace(0, 1, 8)[:, None, None] ** 2); v, f = grid(q, True); g.add(v, facing(v, f, (J[f"{s}_knee"] + J[f"{s}_foot"]) / 2), "fur", f"{s}_knee", .5)
        locks(g, np.concatenate([q, q[:, :2]], 1), "fur", lambda v, s=s: mixed(b, v, [(f"{s}_knee", 1.)]), .050)
        for t0 in (1.6, 3.4, 5.2): i = int(t0); L = (q[i] * (1 - t0 + i) + q[i + 1] * (t0 - i)) + w * .012; L = np.r_[L, L[:2]]; [rope(g, L + A(0, .009 * k, 0), .0048, f"{s}_knee") for k in range(2)]
    return b, g.mesh(14, .10)


def barrow():
    b = Base(f"{GAME}/people/models/hillgiant.glb"); z = np.load(BONES); g = Figure(b, 23); J = b.at; r = g.rng; B = z["v"]
    g.add(z["v"], z["f"], "bone", (z["j"], z["w"]), .30 + .3 * fbm(z["v"], 7), .35)
    bones_at = Base.__new__(Base); bones_at.__dict__.update(b.__dict__); from scipy.spatial import cKDTree; bones_at.cloud = B; bones_at.cj = z["j"]; bones_at.cw = z["w"]; bones_at.tree = cKDTree(B); g.b = bones_at
    H = J["head"] + A(0, .098, .016)
    for s in (1, -1):          # 눈 속의 불
        v, f = lathe([(.0002, -.012), (.011, -.007), (.014, 0), (.010, .007), (.0002, .011)], 9, H + A(.037 * s, -.014, .074), (0, 0, 1)); g.add(v, f, "ember", "head")
    for k in range(7): v, f = clod(A(r.normal(0, .018), 1.24 + .016 * k, .035 + r.normal(0, .014)), A(1, 1.5, 1) * r.uniform(.014, .026), 50 + k, 12, 9); g.add(v, f, "ember", "spine_3")          # 갈비뼈 속의 불씨
    # 왕관: 청동 띠에 선돌처럼 솟은 조각
    a = np.linspace(-np.pi, np.pi, 33); ringy = lambda y, k: np.stack([np.sin(a) * (.094 * k), H[1] + y + .012 * np.cos(a), H[2] - .010 + np.cos(a) * .112 * k], 1)
    P = np.array([ringy(.034, 1.05), ringy(.046, 1.07), ringy(.060, 1.05), ringy(.072, 1.0)]); w = norm(np.stack([np.sin(a), 0 * a, np.cos(a)], 1)); plate(g, P[:, :-1], w[:-1], "brass", "head", .006, True, .55, .5, .0045)
    for i, q in enumerate(np.linspace(-np.pi, np.pi, 12)[:-1] + .28):
        tall = .060 + .045 * (.5 + .5 * np.cos(q)) + r.uniform(-.008, .012); tall *= .45 if i in (3, 7) else 1; p = A(np.sin(q) * .097, H[1] + .064 + .012 * np.cos(q), H[2] - .010 + np.cos(q) * .116); o = norm(A(np.sin(q), 0, np.cos(q))); s_ = np.cross(A(0, 1, 0), o); up = norm(A(0, 1, 0) + o * .16); m = np.array([[p + s_ * u * .0135 * (1 - .45 * t) + up * tall * t + o * .007 * e for u, e in ((-1, 1), (1, 1), (1, -1), (-1, -1))] for t in (0, .35, .7, 1)]); v, f = grid(m, True); f = np.r_[f, [[12, 13, 14, 15]]]; g.add(v, facing(v, f, m.reshape(-1, 3).mean(0)), "brass", "head", .6, .4)
    # 어깨의 청동 덮개와 찢긴 망토, 목걸이
    for s, sg in (("left", 1), ("right", -1)):
        sh, el = J[f"{s}_arm"], J[f"{s}_elbow"]; up = norm(A(sg * .55, .84, 0)); side = norm(np.cross(up, [0, 0, 1.])); f_ = np.cross(side, up)
        for i in range(3 if s == "left" else 1):
            c = sh + A(sg * .012 * i, .006 - .034 * i, 0); q = np.linspace(-np.pi, np.pi, 21)[:-1]; R_ = .082 - .004 * i; lo, hi = (.05, 1.25) if i == 0 else (.80, 1.30); P = np.array([[c + (side * np.cos(t) + f_ * np.sin(t)) * np.sin(e) * R_ + up * np.cos(e) * R_ * .85 for t in q] for e in np.linspace(lo, hi, 7 if i == 0 else 4)]); w = np.array([norm(side * np.cos(t) + f_ * np.sin(t) + up * .5) for t in q]); plate(g, P, w, "brass", (f"{s}_arm", f"{s}_shoulder", .5), .006, True, .6, .35, .005)
        e, h = J[f"{s}_elbow"], J[f"{s}_hand"]; q = np.linspace(-np.pi, np.pi, 15)[:-1]; y = norm(h - e); x = norm(np.cross(y, [0, 0, 1.])); zz = np.cross(x, y); w = x * np.cos(q)[:, None] + zz * np.sin(q)[:, None]; P = np.array([e + (h - e) * t + w * R_ for t, R_ in zip(np.linspace(.42, .90, 5), (.046, .042, .039, .038, .042))]); plate(g, P, w, "brass", f"{s}_elbow", .005, True, .6, .4, .0045)
    a = np.linspace(-1.75, 1.75, 35); rows = np.linspace(0, 1, 24); P = np.array([np.stack([np.sin(a) * (.185 + .035 * q + .012 * np.sin(a * 8 + 2) * q), 1.445 - .98 * q + .02 * (1 - np.cos(a)), -np.cos(a) * (.125 + .09 * q + .014 * np.sin(a * 8 + 2) * q) - .025], 1) for q in rows])
    hole = lambda c: (c[:, 1] < .66 + .26 * fbm(np.c_[np.arctan2(c[:, 0], -c[:, 2]) * 2, 0 * c[:, 0], 0 * c[:, 0] + 9], 1.9)) | (fbm(c + 7, 5) > .40) | ((np.abs(np.sin(np.arctan2(c[:, 0], -c[:, 2]) * 4.3)) < .12) & (c[:, 1] < 1.1)); cloak = lambda v: mixed(b, v, [("spine_3", ease(v[:, 1], 1.10, 1.32)), ("spine_1", ease(v[:, 1], .92, 1.10) * (1 - ease(v[:, 1], 1.10, 1.32)) + 1e-4), ("hips", (1 - ease(v[:, 1], .92, 1.10)) * .999)]); v, f = grid(shaken(r, P, .3)); g.add(v, frayed(v, f, hole), "cloth", cloak(v), .7, .1, two=True)
    t = np.linspace(-2.0, 2.0, 17); neck = np.stack([np.sin(t) * .120, 1.425 - .075 * (.5 + .5 * np.cos(t)), .015 + np.cos(t) * .125], 1); g.add(*tube(neck, .0125, 7), "brass", "spine_3", .35, .7)          # 굵게 꼰 목고리
    for e_ in (neck[0], neck[-1]): v, f = lathe([(.0005, -.022), (.020, -.012), (.022, .008), (.0005, .022)], 9, e_); g.add(v, f, "brass", "spine_3", .35, .7)
    # 허리띠와 가죽 자락
    c = A(0, 1.005, -.005); q = np.linspace(-np.pi, np.pi, 33); belt = c + np.stack([np.sin(q) * .158, .006 * np.sin(q * 3), np.cos(q) * .108], 1); P = np.array([belt + A(0, y, 0) for y in (-.022, 0, .022)]); w = norm(np.stack([np.sin(q), 0 * q, np.cos(q)], 1)); plate(g, P[:, :-1], w[:-1], "leather", "hips", .007, True, .6); v, f = lathe([(.052, 0), (.046, .012), (.030, .016), (.026, .024), (.0005, .028)], 16, c + A(0, 0, .110), (0, 0, 1)); g.add(v, f, "brass", "hips", .4, .6)
    for i, t_ in enumerate(np.linspace(-np.pi, np.pi, 23)[:-1]):
        if r.random() < .22: continue
        p = c + A(np.sin(t_) * .163, -.02, np.cos(t_) * .113); o = norm(A(np.sin(t_), 0, np.cos(t_))); s_ = np.cross(A(0, 1, 0), o); L = r.uniform(.16, .30); m = np.array([[p + s_ * u * .019 + A(0, -L * k, 0) + o * (.020 * k) for u in (-1, 0, 1)] for k in np.linspace(0, 1, 5)]); v, f = grid(m); leg = "left_leg" if np.sin(t_) > 0 else "right_leg"; s2 = .5 * np.repeat(np.linspace(0, 1, 5), 3) * abs(np.sin(t_)); g.add(v, f, "leather", mixed(b, v, [("hips", 1 - s2), (leg, s2 + 1e-5)]), .6, two=True); v, f = lathe([(.0125, 0), (.008, .004), (.0005, .005)], 7, m[-1, 1] + o * .002, o); g.add(v, f, "brass", mixed(b, v, [("hips", .5), (leg, .5)]), .5)
    # 뼈를 감은 뿌리와 어깨에 얹힌 흙, 풀, 이끼
    solid = g.b
    for s in ("left", "right"):
        for lo, hi, n in (("arm", "elbow", 2), ("leg", "knee", 2), ("knee", "foot", 2)):
            p, q_ = J[f"{s}_{lo}"], J[f"{s}_{hi}"]
            for _ in range(n): t = np.linspace(-.02, 1.02, 19); an = r.uniform(0, 6.3) + t * r.uniform(4, 9) * r.choice([-1, 1]); y = norm(q_ - p); x = norm(np.cross(y, [0, 0, 1.])); zz = np.cross(x, y); far = p + (q_ - p) * t[:, None] + (x * np.cos(an)[:, None] + zz * np.sin(an)[:, None]) * .034; g.add(*tube(far, np.linspace(.0062, .0022, 19), 4), "root", f"{s}_{lo}", worn=.3)
    for _ in range(6): t = np.linspace(0, 1, 13); an = r.uniform(-1.4, 1.4) + t * r.uniform(-1, 1); far = np.stack([np.sin(an) * .175, 1.15 + .27 * t, .03 + np.cos(an) * (.155 - .05 * t)], 1); _, k = solid.tree.query(far); g.add(*tube(B[k] * .6 + far * .4, np.linspace(.006, .002, 13), 4), "root", "spine_3", worn=.3)
    for i in range(26):
        sg = r.choice([-1, 1]); x_, z_ = sg * r.uniform(.04, .20), r.uniform(-.10, .03); k = (np.hypot(B[:, 0] - x_, B[:, 2] - z_) < .03) & (B[:, 1] < 1.5) & (B[:, 1] > 1.2)
        if not k.any(): continue
        top = A(x_, B[k, 1].max() + .004, z_); bone = ("left_" if x_ > 0 else "right_") + "shoulder"
        if i < 13: v, f = clod(top, A(1.3, .6, 1.2) * r.uniform(.016, .030), 90 + i, 7, 5); g.add(v, f, "earth", bone, rust=r.random())
        else: v, f = blades(r, top, A(x_, 1, z_), 9, .085); g.add(v, f, "leaf", bone, two=True)
    g.b = b; return b, g.mesh(24, .12)


def log(g):
    """뿌리째 뽑은 나무. 사람의 크기로 길이 1.25m(게임에서 5m). z가 앞, 손은 0에 놓인다"""
    r = g.rng; z = np.linspace(-.26, .98, 24) * 1.; rad = .030 + .034 * ease(z, .05, .75) + .006 * fbm(np.c_[z * 0, z * 0, z], 5); P = np.array([[A(np.cos(q) * s * (1 + .10 * np.sin(q * 5 + k * .3)) + .018 * np.sin(k * .35), np.sin(q) * s * (1 + .08 * np.cos(q * 4)) + .014 * np.cos(k * .28), zz) for q in np.linspace(0, 2 * np.pi, 15)[:-1]] for k, (zz, s) in enumerate(zip(z, rad))]); v, f = grid(P, True); n = len(v); v = np.r_[v, P[0].mean(0)[None], P[-1].mean(0)[None] + A(0, 0, .03)]; a = np.arange(14); c = (a + 1) % 14; f = np.r_[f, np.stack([a, c, 0 * a + n, 0 * a + n], 1), np.stack([a + 23 * 14, c + 23 * 14, 0 * a + n + 1, 0 * a + n + 1], 1)[:, ::-1]]; g.add(v, facing(v, f, A(0, 0, .4)), "wood", None, .5, .25)
    for i in range(17):          # 뽑혀 나온 뿌리
        q = r.uniform(0, 6.28); o = A(np.cos(q), np.sin(q), 0); L = r.uniform(.10, .24); t = np.linspace(0, 1, 7)[:, None]; w = norm(o + A(0, 0, r.uniform(.05, .9))); g.add(*tube(A(0, 0, .96) + o * .045 + w * L * t + np.cross(w, [.3, .5, .2]) * .09 * np.sin(t * 3 + i) * t, np.linspace(.020, .003, 7), 5), "wood", None, .6)
    for i in range(9): v, f = clod(A(r.normal(0, .045), r.normal(0, .045), .97 + r.uniform(-.03, .07)), A(1, 1, 1) * r.uniform(.022, .045), 200 + i, 7, 5); g.add(v, f, "earth", None, rust=r.random())
    for z_, q, L in ((.30, .6, .13), (.47, 3.4, .10), (.62, 5.2, .15), (.18, 2.2, .07)): o = A(np.cos(q), np.sin(q), 0); g.add(*tube([o * .03 + A(0, 0, z_), o * (.05 + L * .5) + A(0, 0, z_ - .03), o * (.05 + L) + A(0, 0, z_ - .07)], [.015, .012, .008], 6), "wood", None, .4)
    q = np.linspace(0, 2 * np.pi * 24, 400); rope(g, np.c_[np.cos(q) * .0345, np.sin(q) * .0345, np.linspace(-.17, .10, 400)], .0050)


def maul(g):
    """선돌을 나무 자루에 쇠띠로 묶은 망치"""
    r = g.rng; g.add(*tube(np.c_[.006 * np.sin(np.linspace(0, 5, 12)), .006 * np.cos(np.linspace(0, 4, 12)), np.linspace(-.34, .92, 12)], .021, 9, up=(1, 0, 0)), "wood", None, .4, .5)
    q = np.linspace(0, 2 * np.pi * 26, 420); g.add(*tube(np.c_[np.cos(q) * .0225, np.sin(q) * .0225, np.linspace(-.24, .16, 420)], .0062, 4, up=(0, 0, 1), flat=1.5), "leather", None, .4)
    m = 9; h = np.linspace(-1, 1, 11); a = np.linspace(0, 2 * np.pi, 17)[:-1]; P = np.array([[A(.095 * (1 - .22 * abs(y) ** 3) * np.sign(np.cos(q)) * abs(np.cos(q)) ** .6, y * .225, .80 + .080 * (1 - .18 * abs(y) ** 3) * np.sign(np.sin(q)) * abs(np.sin(q)) ** .6) for q in a] for y in h]); n = P - A(0, 0, .80); P = P + norm(n * [1, .2, 1]) * (fbm(P.reshape(-1, 3), 9).reshape(P.shape[:2]) * .016)[..., None]; v, f = grid(P, True); k = len(v); v = np.r_[v, P[0].mean(0)[None] - A(0, .018, 0), P[-1].mean(0)[None] + A(0, .018, 0)]; i = np.arange(16); c = (i + 1) % 16; f = np.r_[f, np.stack([c, i, 0 * i + k, 0 * i + k], 1), np.stack([i + 160, c + 160, 0 * i + k + 1, 0 * i + k + 1], 1)]; g.add(v, facing(v, f, A(0, 0, .8)), "stone", None, .5, .4)
    for y in (-.085, .085):
        q = np.linspace(0, 2 * np.pi, 17); g.add(*tube(np.c_[.104 * np.sign(np.cos(q)) * abs(np.cos(q)) ** .6, 0 * q + y, .80 + .090 * np.sign(np.sin(q)) * abs(np.sin(q)) ** .6], .013, 5, up=(0, 1, 0), flat=1.5), "brass", None, .55, .5)
    for i in range(7):          # 돌에 새긴 소용돌이
        pass
    for s in (1, -1): t = np.linspace(0, 4.2 * np.pi, 46); rr = .006 + .0034 * t; g.add(*tube(np.c_[s * (.1005 + 0 * t), np.sin(t) * rr * 1.0, .80 + np.cos(t) * rr], .0042, 4, up=(1, 0, 0)), "ember", None)
    for i in range(6): v, f = blades(r, A(r.uniform(-.05, .05), .225, .80 + r.uniform(-.05, .05)), A(0, 1, 0), 7, .07); g.add(v, f, "leaf", None, two=True)


if __name__ == "__main__":
    os.makedirs(f"{GAME}/wind/models", exist_ok=True)
    for k in WHAT or ["gear", "barrow", "arms"]:
        if k == "gear": b, m = gear(); save(f"{GAME}/wind/models/hillgear.glb", b, {"gear": m}, {})
        elif k == "barrow": b, m = barrow(); save(f"{GAME}/people/models/barrow.glb", b, {"barrow": m}, {})
        else: save(f"{GAME}/wind/models/giantarms.glb", None, {}, {"log": loose(log, 3, .2), "maul": loose(maul, 4, .2)})
