"""묻힌 병사 넷(방패, 창, 활, 나팔)과 그들이 쥐는 것. 싸움터의 흙이 옛 병사를 기억해 다시 빚은 몸이라 살 대신 흙과 뿌리, 풀이 보인다.

/root/bv/bin/python art/war/risen.py   -> game/people/models/risen_*.glb, game/war/models/held.glb
"""
import os
import sys
import bpy
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from clay import A, Base, Figure, blades, clod, ease, facing, fbm, frayed, shaken, grid, lathe, norm, poppy, save, tube, STUFF

bpy.ops.wm.read_factory_settings(use_empty=True)
GAME = os.path.join(HERE, "../../game"); ID = STUFF.index
Z = .045                 # 머리의 가운데


def pick(c, *rules):
    """면의 가운데에 따라 재질을 고른다. rules는 (참인 곳, 이름)."""
    out = np.full(len(c), ID(rules[0][1]))
    for where, name in rules[1:]: out[where] = ID(name)
    return out


def girth(b, a, c, t, ang, bones, front=(0, 0, 1)):
    """a-c를 두른 살과 옷의 반지름."""
    y = norm(c - a); z = norm(A(*front) - y * (A(*front) @ y)); x = np.cross(y, z); on = np.isin(b.cj[np.arange(len(b.cj)), b.cw.argmax(1)], [b.bone(k) for k in bones]); p = b.cloud[on] - a; long = np.linalg.norm(c - a)
    s, u, v = p @ y / long, p @ x, p @ z; r, q = np.hypot(u, v), np.arctan2(u, v); out = np.zeros((len(t), len(ang)))
    for i, ti in enumerate(t):
        for j, aj in enumerate(ang):
            d = (q - aj + np.pi) % (2 * np.pi) - np.pi; w = np.exp(-((s - ti) / .07) ** 2 - (d / .5) ** 2) + 1e-9; out[i, j] = ((w * r ** 6).sum() / w.sum()) ** (1 / 6)
    return a + (c - a) * t[:, None, None] + (x * np.sin(ang)[None, :, None] + z * np.cos(ang)[None, :, None]) * 1.0 * out[..., None], out, (x * np.sin(ang)[:, None] + z * np.cos(ang)[:, None])


def plate(g, P, way, stuff, bones, thick=.006, loop=False, rust=.5, worn=.4, rim=.004):
    """두께와 말린 테가 있는 판."""
    n = P.shape[1]; dent = fbm(P.reshape(-1, 3) + g.rng.uniform(0, 9), 11).reshape(P.shape[:2]); P = P + way[None] * dent[..., None] * .005; v, f = grid(P, loop); mid = P.reshape(-1, 3).mean(0) - way.mean(0) * .05
    g.add(v, facing(v, f, mid), stuff, bones, rust, worn); q = P - way[None] * thick; v, f = grid(q, loop); g.add(v, facing(v, f, mid)[:, ::-1], stuff, bones, .8, 0.)
    for line in [P[0] - way * thick / 2, P[-1] - way * thick / 2] + ([] if loop else [P[:, 0] - way[0] * thick / 2, P[:, -1] - way[-1] * thick / 2]):
        line = np.r_[line, line[:2]] if loop else line; g.add(*tube(line, rim, 4, up=(.3, 1, .2)), stuff, bones, rust, .8)


FULL = np.linspace(-np.pi, np.pi, 15)[:-1]


def greaves(g, stuff="iron", front=1.5):
    b = g.b; k = len(g.bits); ang = np.linspace(-front, front, 9); P, _, w = girth(b, b.at["left_knee"], b.at["left_foot"], np.linspace(.12, .88, 7), ang, ["left_knee"], (.12, 0, 1)); r = np.linspace(0, 1, 7)[:, None, None]
    plate(g, P + w[None] * (.008 + .014 * (1 - r) ** 3 + .010 * r ** 4), w, stuff, "left_knee"); c = b.at["left_knee"] + [0, .012, .040]
    plate(g, np.array([[c + A(np.sin(u) * np.cos(v) * .062, np.sin(v) * .070, np.cos(u) * np.cos(v) * .045 + .010 * np.exp(-(u / .25) ** 2)) for u in np.linspace(-1.5, 1.5, 9)] for v in np.linspace(-1.1, 1.1, 6)]), np.array([norm(A(np.sin(u), 0, np.cos(u))) for u in np.linspace(-1.5, 1.5, 9)]), stuff, ("left_knee", "left_leg", .5))
    for y in (.30, .74): line = b.at["left_knee"] + (b.at["left_foot"] - b.at["left_knee"]) * y; q, _, _ = girth(b, b.at["left_knee"], b.at["left_foot"], A(y), FULL, ["left_knee"], (.12, 0, 1)); q = q[0] + norm(q[0] - line) * .006; g.add(*tube(np.r_[q, q[:2]], .010, 4, flat=1.3), "leather", "left_knee")
    g.mirror(k)


def bracers(g, stuff="iron", t=(.30, .90)):
    b = g.b; k = len(g.bits); P, _, w = girth(b, b.at["left_elbow"], b.at["left_hand"], np.linspace(*t, 6), FULL, ["left_elbow"], (.9, 0, -.4)); r = np.linspace(0, 1, 6)[:, None, None]; plate(g, P + w[None] * (.006 + .010 * (1 - r) ** 2 + .010 * r ** 3), w, stuff, "left_elbow", loop=True); g.mirror(k)


def pauldrons(g, size=.105, layers=3, stuff="iron"):
    b = g.b; k = len(g.bits); sh, el = b.at["left_arm"], b.at["left_elbow"]; way = norm(el - sh); up = norm(A(.75, .66, 0)); side = norm(np.cross(up, [0, 0, 1.])); f = np.cross(side, up)
    for i in range(layers):
        c = sh + way * (.012 + .046 * i) + [.004, .004, 0]; r = size * (1 - .07 * i); lo, hi = (.0, 1.25) if i == 0 else (.85, 1.35)
        P = np.array([[c + (side * np.cos(a) + f * np.sin(a)) * np.sin(e) * r * A(1, 1, .92) + up * np.cos(e) * r * .80 for a in np.linspace(-np.pi, np.pi, 15)[:-1]] for e in np.linspace(max(lo, .05), hi, 7 if i == 0 else 4)]); w = np.array([norm(side * np.cos(a) + f * np.sin(a) + up * .5) for a in np.linspace(-np.pi, np.pi, 15)[:-1]])
        plate(g, P, w, stuff, ("left_arm", "left_shoulder", .5 if i == 0 else .25), loop=True)
    g.mirror(k)


def oval(rows, n=22, push=None):
    """머리를 두르는 고리들. rows는 [높이, 옆 반지름, 앞뒤 반지름, 앞뒤로 옮김]."""
    a = np.linspace(-np.pi, np.pi, n + 1)[:-1]; P = np.array([[A(np.sin(q) * rx, y, Z + dz + np.cos(q) * rz) for q in a] for y, rx, rz, dz in rows]); w = np.stack([np.sin(a), 0 * a + .2, np.cos(a)], 1); return (P if push is None else push(P, a)), norm(w)


def kettle(g):
    """챙이 넓은 솥 모자."""
    P, w = oval([(1.640, .176, .200, 0), (1.652, .150, .172, 0), (1.668, .114, .136, 0), (1.672, .098, .122, 0), (1.700, .097, .120, 0), (1.735, .086, .107, 0), (1.765, .060, .076, 0), (1.780, .026, .034, 0), (1.784, .002, .002, 0)], 24, lambda P, a: P - np.array([0, 1, 0]) * (.016 * np.cos(2 * a)[None] * ease(-P[..., 1], -1.672, -1.640))[..., None])
    plate(g, P, w, "iron", "head", loop=True, rust=.45, worn=.45); g.add(*tube(np.array([[0, 1.674 + .113 * np.cos(t), Z + .124 * np.sin(t)] for t in np.linspace(-1.5, 1.5, 11)]), .008, 5), "iron", "head", .4, .8)
    a = np.linspace(-np.pi, np.pi, 17); g.add(*tube(np.array([[np.sin(q) * .099, 1.680, Z + np.cos(q) * .123] for q in a]), .0055, 4), "brass", "head", .5, .6)


def nasal(g):
    """코를 가리는 쇠가 달린 뾰족한 투구."""
    P, w = oval([(1.648, .096, .121, 0), (1.665, .099, .123, 0), (1.700, .095, .118, 0), (1.740, .080, .098, 0), (1.780, .052, .062, -.004), (1.815, .018, .022, -.008), (1.828, .002, .002, -.008)], 22); plate(g, P, w, "iron", "head", loop=True)
    g.add(*tube(np.array([[0, 1.668, Z + .126], [0, 1.640, Z + .132], [0, 1.610, Z + .142], [0, 1.588, Z + .144]]), [.013, .012, .014, .016], 6, up=(1, 0, 0), flat=1.), "iron", "head", .4, .7)
    for q in (0, np.pi / 2): g.add(*tube(np.array([[np.sin(q) * .099 * np.cos(t), 1.665 + .162 * np.abs(np.sin(t)) ** 1.0, Z + np.cos(q) * .124 * np.cos(t)] for t in np.linspace(0, np.pi, 13)]), .0065, 4), "brass", "head", .55, .5)
    P, w = oval([(1.668, .098, .121, 0), (1.62, .100, .118, -.004), (1.56, .102, .112, -.012), (1.50, .115, .118, -.022), (1.455, .155, .125, -.03)], 26); a = np.abs(np.linspace(-np.pi, np.pi, 27)[:-1]); v, f = grid(P, True); f = f[(np.repeat(a[None], 4, 0) > .95).ravel()]; g.add(v, facing(v, f, A(0, 1.56, Z)), "mail", "head", .5, .3)


def crested(g):
    """볏에 말총이 달리고 볼을 덮는 나팔수의 투구."""
    P, w = oval([(1.560, .094, .100, -.022), (1.62, .098, .116, -.006), (1.665, .100, .124, 0), (1.705, .096, .119, 0), (1.745, .080, .098, 0), (1.775, .050, .064, 0), (1.790, .002, .002, 0)], 26); a = np.abs(np.linspace(-np.pi, np.pi, 27)[:-1])
    v, f = grid(P, True); f = f[~((np.repeat(np.arange(6)[:, None], 26, 1) < 2) & (np.repeat(a[None], 6, 0) < .72)).ravel()]; m = A(0, 1.65, Z); g.add(v, facing(v, f, m), "iron", "head", .4, .5); q = m + (v - m) * .955; g.add(q, facing(q, f, m)[:, ::-1], "iron", "head", .8, 0.)
    g.add(*tube(np.array([[np.sin(t) * .101, 1.668 + .010 * np.cos(t), Z + np.cos(t) * .134 + .020 * np.cos(t)] for t in np.linspace(-1.25, 1.25, 11)]), .008, 5), "brass", "head", .35, .7)
    ridge = np.array([[0, 1.672 + .118 * np.cos(t), Z + .126 * np.sin(-t)] for t in np.linspace(-1.05, 1.45, 12)]); g.add(*tube(ridge, .009, 5), "brass", "head", .35, .7)
    m = 4; t = np.linspace(-1.05, 1.62, 44); P = []                 # 말총: 올마다 길이가 다른 빗자루 같은 볏
    for q in t:
        root = A(0, 1.672 + .116 * np.cos(q), Z - .124 * np.sin(q)); o = norm(root - A(0, 1.665, Z)); h = .072 * (1 + .55 * ease(q, .4, 1.5)) * g.rng.uniform(.72, 1.12); P.append([root + o * h * j / m + A(0, -.35, -1.) * h * .55 * (j / m) ** 2 + A(g.rng.uniform(-1, 1) * .004 * j / m, 0, 0) for j in range(m + 1)])
    P = np.array(P)
    for x in (-.009, -.003, .003, .009): Q = P + A(x, 0, 0) * (1 + 1.2 * np.linspace(0, 1, m + 1))[None, :, None]; Q[:, -1] += g.rng.uniform(-.010, .010, Q[:, -1].shape); v, f = grid(Q); g.add(v, f, "cloth", "head", .55, .1, two=True)


def crawl(g, far, r0, r1):
    """멀리 그은 줄을 살과 옷의 겉으로 당겨 붙인 뿌리."""
    b = g.b; _, k = b.tree.query(far); p = b.cloud[k]; n = norm(far - p)
    if np.linalg.norm(np.diff(p, axis=0), axis=1).max() > .11: return
    for _ in range(2): p[1:-1] = (p[:-2] + p[1:-1] * 2 + p[2:]) / 4
    g.add(*tube(p + n * .004, np.linspace(r0, r1, len(p)), 4), "root", worn=.3)


def rooted(g, seed, arms=3, neck=3):
    """팔과 목을 감고 기어오른 뿌리."""
    b = g.b; r = np.random.default_rng(seed)
    for side in ("left", "right"):
        for lo, hi, a0, n in (("elbow", "hand", .02, arms), ("hand", "hand_middle_1", -.2, 1)):
            p, q = b.at[f"{side}_{lo}"], b.at[f"{side}_{hi}"]
            for _ in range(n):
                t = np.linspace(a0, 1.05, 17); a = r.uniform(0, 6.3) + t * r.uniform(2.2, 5.5) * r.choice([-1, 1]); y = norm(q - p); x = norm(np.cross(y, [0, 0, 1.])); z = np.cross(x, y); far = p + (q - p) * t[:, None] + (x * np.cos(a)[:, None] + z * np.sin(a)[:, None]) * .085
                crawl(g, far, .0062 * r.uniform(.7, 1.2), .0018)
    for _ in range(neck):
        a = r.uniform(-1.6, 1.6); t = np.linspace(0, 1, 15); q = a + t * r.uniform(-1.2, 1.2); far = np.stack([np.sin(q) * .16, 1.44 + t * .15, Z - .02 + np.cos(q) * .16], 1); crawl(g, far, .0060, .0015)


def grown(g, seed, spots, clods=9, grass=7, flowers=3, high=1.0):
    """어깨와 등에 얹힌 흙덩이와 그 위에 자란 풀, 양귀비."""
    b = g.b; r = np.random.default_rng(seed); V = np.concatenate([q[0] for q in g.bits if q[7]]); tree = __import__("scipy.spatial", fromlist=["cKDTree"]).cKDTree(V)
    def top(x, z): k = np.hypot(V[:, 0] - x, V[:, 2] - z) < .035; k &= V[:, 1] < 1.56; return A(x, V[k, 1].max(), z) if k.any() else None
    for i in range(clods + grass + flowers):
        sx, sz, wide = spots[i % len(spots)]; p = top(sx + r.normal(0, wide), sz + r.normal(0, wide * .7))
        if p is None: continue
        J, W = b.nearest(p[None]); hold = lambda v: (np.repeat(J, len(v), 0), np.repeat(W, len(v), 0))
        if i < clods: s = r.uniform(.020, .042); v, f = clod(p - [0, s * .25, 0], A(1.15, .62, 1.1) * s, seed * 31 + i, 6, 5); g.add(v, f, "earth", hold(v), rust=r.uniform(0, 1))
        elif i < clods + grass: v, f = blades(r, p - [0, .004, 0], A(p[0] * .8, 1, (p[2] - .02) * .8), 9, .105 * high); g.add(v, f, "leaf", hold(v), two=True)
        else:
            stem, pet = poppy(r, p, A(p[0] * 1.2, 1, (p[2] - .02)), r.uniform(.09, .15) * high); g.add(*stem, "leaf", hold(stem[0]), two=True); g.add(*pet, "petal", hold(pet[0]), two=True)


def face(g, shape_, lumps=.0045):
    """흙으로 빚은 얼굴. 눈은 비었고 그 속에 작은 불씨가 있다."""
    b = g.b; g.wear(["skin_head", "skin_head__still"], 3600, "earth", lumps=.0065, size=26, swell=.001)
    for s, k in (("left", 1), ("right", -1)):
        e = b.parts[f"eye__{s}"][0]; c = e.mean(0); r = np.ptp(e[:, 0]) / 2; v, f = lathe([(.0002, -r), (r * .7, -r * .7), (r, 0), (r * .7, r * .7), (.0002, r)], 8, c - [0, 0, .006], (0, 1, 0)); g.add(v, f, "hollow", "head"); v, f = lathe([(.0056, 0), (.0042, .0028), (.0002, .0042)], 7, c + [0, -.001, r * .35], (0, 0, 1)); g.add(v, f, "ember", "head")
    v, f = lathe([(.0002, -.02), (.026, -.014), (.030, 0), (.020, .012), (.0002, .016)], 10, A(0, b.at["head"][1] - .010, Z + .062), (0, 0, 1)); g.add(v * 1., f, "earth", "head", rust=1.)


def hem(low, deep, seed, size=9.):
    """옷자락의 찢긴 데."""
    def torn(c):
        a = np.arctan2(c[:, 0], c[:, 2]); q = np.stack([np.sin(a) * .3, 0 * a + seed, np.cos(a) * .3], 1); return (c[:, 1] < low + deep * (.45 + .9 * fbm(q, size)) + .02 * fbm(c, 45)) | (fbm(c + seed, 11) > .60 - .30 * ease(-c[:, 1], -(low + .28), -low))
    return torn


def common(g, legs="linen", boots=True):
    g.wear("cloth__trousers", 1700, legs, lumps=.004, size=20, rust=.6); g.wear("leather__shoes", 700, "leather", lumps=.005, size=26, rust=.8); g.wear("skin_arms", 3400, "earth", lumps=.007, size=26, swell=.001); g.wear("leather__belt", 260, "leather")


NAMES = {}


def shield():
    b = Base(f"{GAME}/people/models/city20.glb"); g = Figure(b, 3); common(g, "mail"); face(g, 0)
    arm = lambda c: np.abs(c[:, 0]) > .165 + .10 * ease(-c[:, 1], -1.42, -1.25) * 0 + .02
    g.wear("cloth__shirt", 2600, lambda c: pick(c, (None, "cloth"), (arm(c), "mail")), lumps=.003, size=18, tear=lambda c: ~arm(c) & (fbm(c, 9) > .52)); g.wear("cloth__shirt", 900, "mail", swell=-.006, only=lambda c: ~arm(c))
    g.wear("cloth__tunic", 1500, "cloth", lumps=.003, tear=hem(.545, .13, 2.)); g.wear("cloth__hood", 1300, "mail", lumps=.002); kettle(g); pauldrons(g); bracers(g); greaves(g); rooted(g, 1); grown(g, 2, [(.13, -.03, .035), (-.13, -.03, .035), (0, -.09, .05)], 10, 7, 3); return b, g.mesh()


def spear():
    b = Base(f"{GAME}/people/models/bandit1.glb"); g = Figure(b, 5); common(g); face(g, 0)
    g.wear("cloth__shirt", 2200, "linen", lumps=.004, size=18); g.wear("cloth__vest", 1900, lambda c: pick(c, (None, "cloth"), (c[:, 0] * np.sign(1) > 0, "cloth")), lumps=.003, tear=lambda c: fbm(c + 3, 8) > .42); g.wear("cloth__vest", 800, "linen", swell=-.005)
    g.wear("cloth__tunic", 1500, "cloth", lumps=.003, tear=hem(.60, .16, 5.)); nasal(g); bracers(g, "leather", (.25, .85)); greaves(g, "iron", 1.2); k = len(g.bits); pauldrons(g, .100, 1); del g.bits[k + (len(g.bits) - k) // 2:]      # 한쪽 어깨만
    rooted(g, 7, 4, 4); grown(g, 9, [(-.13, -.03, .035), (-.08, -.07, .04), (.10, -.05, .04)], 9, 9, 2); return b, g.mesh()


def bow():
    b = Base(f"{GAME}/people/models/bandit2.glb"); g = Figure(b, 8); common(g); face(g, 0)
    g.wear("cloth__shirt", 2400, "linen", lumps=.004, size=18); g.wear("cloth__tunic", 1500, "cloth", lumps=.003, tear=hem(.60, .15, 8.)); g.wear("cloth__veil", 1900, "cloth", lumps=.003, tear=lambda c: fbm(c + 5, 9) > .55); g.wear("leather__satchelstrap", 200, "leather"); bracers(g, "leather", (.20, .92)); greaves(g, "leather", 1.3)
    r = np.random.default_rng(4); sp = b.at["spine_3"]           # 등에 비스듬히 멘 화살통과 박힌 화살
    way = norm(A(-.42, 1, .06)); q0 = sp + [.075, -.13, -.158]; v, f = lathe([(.002, 0), (.040, 0), (.043, .20), (.049, .37), (.044, .372), (.036, .30), (.002, .28)], 11, q0, way); g.add(v, f, "leather", "spine_3", .6)
    for k in range(6):
        o = A(r.uniform(-.026, .026), 0, r.uniform(-.026, .026)); p = q0 + way * .30 + o; e = q0 + way * r.uniform(.43, .50) + o * 1.5; g.add(*tube([p, e], .0035, 4), "wood", "spine_3"); side = norm(np.cross(way, [0, 0, 1.])); fr = np.cross(side, way)
        for u in (side, fr): v = np.array([e, e - way * .075, e - way * .085 + u * .016, e - way * .015 + u * .016, e - way * .085 - u * .016, e - way * .015 - u * .016]); g.add(v, [[0, 1, 2, 3], [0, 1, 4, 5]], "bone", "spine_3", two=True)
    for at, d, bone in ((A(-.09, 1.27, .135), A(-.25, .35, 1.), "spine_3"), (A(.06, 1.12, .150), A(.30, .15, 1.), "spine_2")): g.add(*tube([at - norm(d) * .05, at + norm(d) * .22], .0042, 5), "wood", bone, .6)        # 그날 박힌 화살
    rooted(g, 11, 4, 4); grown(g, 13, [(.12, -.03, .035), (-.12, -.03, .035), (.02, -.09, .05)], 8, 10, 2); return b, g.mesh()


def skirt(g, low, deep, seed):
    """허리에서 늘어진 찢긴 천."""
    b = g.b
    n = 40; a = np.linspace(-np.pi, np.pi, n + 1)[:-1]; rows = np.linspace(0, 1, 13); P = np.array([[A(np.sin(q) * (.176 + .040 * t), .985 - .46 * t, .018 + np.cos(q) * (.150 + .045 * t)) * 1. + A(np.sin(q), 0, np.cos(q)) * .012 * np.sin(q * 9 + 1) * t for q in a] for t in rows]); P[1:] += g.rng.uniform(-.012, .012, P[1:].shape); v, f = grid(P, True); f = facing(v, f, A(0, .8, 0)); f = frayed(v, f, hem(low, deep, seed))
    hips, l, r_ = b.bone("hips"), b.bone("left_leg"), b.bone("right_leg"); t = ease(-v[:, 1], -.95, -.55) * .75; s = ease(v[:, 0], -.07, .07); g.add(v, f, "cloth", (np.stack([0 * t + hips, 0 * t + l, 0 * t + r_, 0 * t], 1).astype(int), np.stack([1 - t, t * s, t * (1 - s), 0 * t], 1)), .4)


def horn():
    b = Base(f"{GAME}/people/models/bandit4.glb"); g = Figure(b, 10); common(g, "mail"); face(g, 0)
    g.wear("cloth__shirt", 1700, "mail", lumps=.002); g.wear("steel__cuirass", 1900, "iron", lumps=.003, size=16, rust=.42, worn=.4); g.wear("steel__mail", 1300, "mail", lumps=.002)
    skirt(g, .56, .15, 3.)
    crested(g); pauldrons(g, .118, 4); bracers(g); greaves(g)
    top = A(.02, 2.52, -.235); foot = A(.02, .98, -.175); g.add(*tube([foot, (top + foot) / 2, top], .0125, 7), "wood", "spine_3", .5); g.add(*lathe([(.012, 0), (.022, .02), (.012, .05), (.018, .08), (.0005, .19)], 8, top), "iron", "spine_3"); g.add(*tube([A(.02, 2.44, -.23), A(-.52, 2.46, -.23)], .009, 5), "wood", "spine_3")       # 등에 꽂은 깃대
    m, k = 17, 25; P = np.array([[A(.0 - .50 * i / (m - 1), 2.445 - 1.02 * j / (k - 1), -.245 - .020 * np.sin(i * .85 + j * .17) * (j / k) - .10 * (j / k) ** 2) for i in range(m)] for j in range(k)]); v, f = grid(shaken(g.rng, P))
    gone = lambda c: (c[:, 1] < 1.43 + .42 * (.45 + .8 * fbm(np.c_[c[:, 0], 0 * c[:, 0], 0 * c[:, 0] + 2], 7)) + .05 * fbm(c, 22)) | (fbm(c, 7) > .46); g.add(v, frayed(v, f, gone)[:, ::-1], "flag", "spine_3", np.repeat(np.linspace(0, 1, k), m), two=True)
    for y in (1.10, 1.33): g.add(*tube([A(-.02, y, -.150), A(.02, y, -.205), A(.06, y, -.150)], .010, 4, flat=1.4), "leather", "spine_3")
    rooted(g, 17, 2, 3); grown(g, 19, [(.15, -.03, .035), (-.15, -.03, .035), (-.02, -.08, .05)], 9, 7, 5); return b, g.mesh()


def greathelm(g):
    """눈구멍만 가로로 난 통투구. 속은 비었고 눈이 있을 데에 불씨만 떠 있다."""
    y = np.array([1.455, 1.50, 1.56, 1.612, 1.640, 1.648, 1.70, 1.745, 1.775, 1.790]); R = [(q, .104 + .010 * ease(-q, -1.52, -1.455) - .018 * ease(q, 1.70, 1.79), .128 + .012 * ease(-q, -1.52, -1.455) - .020 * ease(q, 1.70, 1.79), 0) for q in y]; n = 36
    P, w = oval(R, n, lambda P, a: P + np.stack([0 * a, 0 * a, .022 * np.exp(-(a / .22) ** 2)], 1)[None]); a = np.linspace(-np.pi, np.pi, n + 1)[:-1]; v, f = grid(P, True); row = np.repeat(np.arange(len(y) - 1), n); mid = np.tile(a + np.pi / n, len(y) - 1)
    slit = (row == 3) & (np.abs(mid) < 1.05) & (np.abs(mid) > .09); m = A(0, 1.62, Z); f = f[~slit]; g.add(v, facing(v, f, m), "iron", "head", .45, .45); q = m + (v - m) * .95; g.add(q, facing(q, f, m)[:, ::-1], "iron", "head", .8, 0.)
    v, f = lathe([(.092, 0), (.060, .010), (.0005, .016)], 18, A(0, 1.788, Z)); v[:, 2] = Z + (v[:, 2] - Z) * 1.18; g.add(v, f, "iron", "head", .5, .4)
    v, f = grid(oval([(q, .080, .095, 0) for q in (1.47, 1.62, 1.74)], 16)[0], True); g.add(v, f, "hollow", "head")
    for t in (1.612, 1.640): g.add(*tube(np.array([[np.sin(b) * .106, t, Z + np.cos(b) * .131 + .022 * np.exp(-(b / .22) ** 2)] for b in np.linspace(-1.25, 1.25, 15)]), .0050, 4), "brass", "head", .4, .7)
    g.add(*tube(np.array([[0, q, Z + .153] for q in (1.47, 1.55, 1.61, 1.70, 1.77)]), .0075, 5, up=(1, 0, 0)), "brass", "head", .4, .7)
    for sg in (-1, 1):
        v, f = lathe([(.0085, 0), (.0062, .004), (.0002, .006)], 8, A(sg * .034, 1.625, Z + .100), (0, 0, 1)); g.add(v, f, "ember", "head")
        for r, t in ((0, 0), (1, 0), (0, 1), (1, 1), (2, 0), (2, 1)): v, f = lathe([(.0055, 0), (.0002, .001)], 6, A(sg * (.030 + .017 * r), 1.55 - .022 * t, Z + .134 - .010 * r), (sg * .25, 0, 1)); g.add(v, f, "hollow", "head")
        k = len(g.bits); up = np.linspace(0, 1, 9); g.add(*tube(np.c_[sg * (.085 + .10 * up ** .7), 1.76 + .20 * up ** 1.6, Z - .02 - .05 * up], .016 * (1 - .85 * up), 6), "bone", "head", .4, .3)      # 투구의 뿔


def knight_figure():
    b = Base(f"{GAME}/people/models/bandit4.glb"); g = Figure(b, 21); g.wear("cloth__trousers", 1500, "mail", lumps=.002); g.wear("leather__shoes", 700, "iron", swell=.004, rust=.5); g.wear("skin_arms", 2600, "mail", swell=.003, only=lambda c: (c[:, 1] < 1.30) | (np.abs(c[:, 0]) > .2)); g.wear("leather__belt", 260, "leather")
    g.wear("cloth__shirt", 1500, "mail", lumps=.002); g.wear("steel__cuirass", 2200, "iron", lumps=.002, size=14, rust=.40, worn=.5); g.wear("steel__mail", 1100, "mail", lumps=.002); skirt(g, .50, .17, 6.)
    greathelm(g); pauldrons(g, .125, 5); bracers(g, t=(.10, .95)); greaves(g); k = len(g.bits); hip, kn = b.at["left_leg"], b.at["left_knee"]; ang = np.linspace(-1.5, 1.5, 9); P, _, w = girth(b, hip, kn, np.linspace(.25, .92, 6), ang, ["left_leg"], (.2, 0, 1)); plate(g, P + w[None] * .014, w, "iron", "left_leg"); g.mirror(k)
    t = np.linspace(0, 1, 9); n = 15; P = np.array([[A(np.sin(q) * (.185 + .10 * j), 1.43 - .88 * j, -.045 - np.cos(q) * (.095 + .14 * j) + .012 * np.sin(q * 11) * j) for q in np.linspace(-1.35, 1.35, n)] for j in np.linspace(0, 1, 17)]); v, f = grid(shaken(g.rng, P)); J = np.stack([0 * v[:, 0] + b.bone("spine_3"), 0 * v[:, 0] + b.bone("hips"), 0 * v[:, 0], 0 * v[:, 0]], 1).astype(int); s = ease(-v[:, 1], -1.35, -.95); W = np.stack([1 - s, s, 0 * s, 0 * s], 1)
    g.add(v, frayed(v, f, lambda c: (c[:, 1] < .60 + .30 * (.45 + .8 * fbm(np.c_[c[:, 0], 0 * c[:, 0], 0 * c[:, 0] + 4], 8)) + .05 * fbm(c, 24)) | (fbm(c + 2, 6) > .50)), "flag", (J, W), .55 * ease(-v[:, 1], -1.2, -.6), two=True); return b, g


def knight():
    b, g = knight_figure(); rooted(g, 23, 2, 0); grown(g, 25, [(.15, -.03, .035), (-.15, -.03, .035)], 7, 5, 2); return b, g.mesh()


# ── 손에 쥐는 것. 쥔 자리가 원점이고 +z로 뻗는다 ─────────────────────────────────────────
def loose(make, seed=1, far=.12):
    class Bare: names = ["x"]; nearest = staticmethod(lambda p: (np.zeros((len(p), 4), int), np.tile([1., 0, 0, 0], (len(p), 1)))); bone = staticmethod(lambda n: 0)
    g = Figure(Bare, seed); make(g); return g.mesh(far=far)


def blade(g, z0, z1, wide, thick, notch=5, tip=.12):
    z = np.linspace(z0, z1, 26); w = wide * (1 - .25 * (z - z0) / (z1 - z0)) * np.clip((z1 - z) / tip, .02, 1) ** .6; e = [w * (1 + 0 * z), w * (1 + 0 * z)]
    for k in range(notch): c = g.rng.uniform(z0 + .1, z1 - .1); e[k % 2] = e[k % 2] - g.rng.uniform(.10, .30) * wide * np.exp(-((z - c) / .012) ** 2)
    P = np.array([[A(0, a, q), A(thick, a * .35, q), A(thick * .7, 0, q), A(thick, -b_ * .35, q), A(0, -b_, q), A(-thick, -b_ * .35, q), A(-thick * .7, 0, q), A(-thick, a * .35, q)] for q, a, b_ in zip(z, *e)]); v, f = grid(P, True); g.add(v, facing(v, f, A(0, 0, (z0 + z1) / 2)), "iron", None, .55, np.tile([1, .4, .2, .4] * 2, len(z)), smooth=False)


def sword(g):
    blade(g, .085, .92, .027, .0045); g.add(*tube(np.array([[0, y, .072 + .018 * (y / .11) ** 2] for y in np.linspace(-.115, .115, 9)]), .0095, 6, up=(1, 0, 0)), "iron", None, .5, .5); g.add(*tube([A(0, 0, -.115), A(0, 0, .065)], .0145, 7, up=(1, 0, 0)), "leather", None, .7); g.add(*lathe([(.012, -.012), (.028, -.006), (.030, .006), (.012, .012)], 10, A(0, 0, -.13), (1, 0, 0)), "iron", None, .5, .5)


def pike(g):
    z = np.linspace(-.95, 1.55, 12); g.add(*tube(np.c_[.006 * np.sin(z * 3), .005 * np.cos(z * 2.3), z], .0155, 7, up=(1, 0, 0)), "wood", None, .5); blade(g, 1.62, 1.98, .036, .008, 2, .22); g.add(*lathe([(.017, 0), (.020, .02), (.018, .10), (.010, .14)], 8, A(0, 0, 1.50), (0, 0, 1)), "iron", None, .6)
    for a in (0, 2.1, 4.2): g.add(*tube([A(np.cos(a) * .017, np.sin(a) * .017, 1.44 + .03 * a / 4), A(np.cos(a + 1) * .017, np.sin(a + 1) * .017, 1.49)], .006, 4), "leather", None)
    P = np.array([[A(.014 + .012 * np.sin(j * .7), -.02 - .26 * i / 7 - .03 * j / 6, 1.47 - .15 * j / 6 * (1 - .6 * i / 7) - .012 * i) for j in range(7)] for i in range(8)]); v, f = grid(shaken(g.rng, P)); g.add(v, frayed(v, f, lambda c: fbm(c, 14) > .35 - .5 * ease(-c[:, 1], .12, .30)), "flag", None, np.repeat(np.linspace(0, .5, 8), 7), two=True)
    for k in range(3): g.add(*clod(A(0, 0, -.93 + .05 * k), A(1, 1, 1.5) * (.030 - .006 * k), 3 + k, 6, 5), "earth", None)


def kite(g):
    """위가 둥글고 아래가 뾰족한 큰 방패. 앞이 +z, 쥐는 자리가 원점."""
    m, k = 21, 27; t = np.linspace(-1, 1, k); P = []
    for y in t: wide = .285 * (1 - .10 * ease(y, .55, 1.)) * (1 - ease(-y, .05, 1.02) ** 1.6 * .97); P.append([A(x * wide, y * .50 - .08 + (.045 * (1 - x * x) if y > .99 else 0), .060 - .085 * (x * wide / .285) ** 2 - .035 * y * y) for x in np.linspace(-1, 1, m)])
    P = np.array(P); v, f = grid(shaken(g.rng, P)); n = A(0, 0, 1.)
    def hole(c): return np.any([np.hypot(c[:, 0] - x, (c[:, 1] - y) * .6) < r * (1 + .7 * fbm(c, 25)) for x, y, r in ((.19, .22, .032), (-.14, -.20, .026), (-.25, .36, .045))], axis=0)
    f = frayed(v, f, hole); f = facing(v, f, A(0, 0, -1.)); g.add(v, f, "cloth", None, .5, .25); g.add(v - n * .012, f[:, ::-1], "wood", None, .4)
    rim = np.r_[P[:, 0], P[-1, 1:-1], P[::-1, -1]]; g.add(*tube(rim - n * .006, .0095, 5, up=(0, 0, 1)), "iron", None, .55, .6); mid = P[:, m // 2]; g.add(*tube(mid + n * .004, .008, 5, up=(0, 0, 1)), "iron", None, .5, .7); row = P[18]; g.add(*tube(row + n * .004, .008, 5, up=(0, 0, 1)), "iron", None, .5, .7)
    v, f = lathe([(.070, .0), (.062, .012), (.044, .030), (.020, .040), (.0005, .042)], 14, mid[18] + n * .002, (0, 0, 1)); g.add(v, f, "iron", None, .45, .6); g.add(*tube([A(0, .09, .035), A(0, .06, -.006), A(0, -.06, -.006), A(0, -.09, .035)], .010, 5), "leather", None)
    r = g.rng; 
    for x, y in ((-.12, .10), (.10, -.14)): d = norm(A(r.uniform(-.3, .3), r.uniform(0, .4), 1)); p = A(x, y, .045); g.add(*tube([p - d * .05, p + d * .20], .0042, 4), "wood", None)
    for k in range(5): x = r.uniform(-.2, .2); v, f = clod(A(x, .43, .035), A(1.3, .5, .8) * r.uniform(.015, .028), 50 + k, 6, 4); g.add(v, f, "earth", None)
    for k in range(3): v, f = blades(r, A(r.uniform(-.2, .2), .44, .03), A(0, 1, .2), 6, .08); g.add(v, f, "leaf", None, two=True)


def bugle(g):
    """뿔로 만든 큰 나팔. 입에 대는 데가 원점에서 -z 쪽이다."""
    t = np.linspace(0, 1, 15); line = np.c_[0 * t, .16 * t ** 2.2, -.14 + .62 * t]; rad = .010 + .052 * t ** 1.6; g.add(*tube(line, rad, 10, up=(1, 0, 0)), "bone", None, .5, .4); 
    for k in (0, 5, 10, 14): g.add(*tube([line[k] - [0, 0, .012], line[k] + [0, 0, .012]], rad[k] + .004, 10, up=(1, 0, 0)), "brass", None, .5, .7)
    v, f = lathe([(rad[-1] * .93, 0), (rad[-1] * .5, -.08), (.0005, -.12)], 10, line[-1] + [0, .012, .022], norm(line[-1] - line[-2])); g.add(v, facing(v, f, line[-1] + A(0, 0, .1)), "hollow", None)


def lance(g):
    """말 위에서 겨누는 긴 창. 손막이가 원점 바로 앞에 있다."""
    z = np.linspace(-.75, 3.05, 14); g.add(*tube(np.c_[0 * z, 0 * z, z], .026 - .012 * ease(z, .2, 3.05), 8, up=(1, 0, 0)), "wood", None, .4); v, f = lathe([(.026, 0), (.115, -.10), (.120, -.095), (.034, .06)], 14, A(0, 0, .16), (0, 0, 1)); g.add(v, f, "iron", None, .45, .5, two=True)
    v, f = lathe([(.017, 0), (.026, .03), (.022, .12), (.0005, .30)], 8, A(0, 0, 3.02), (0, 0, 1)); g.add(v, f, "iron", None, .4, .6)
    P = np.array([[A(.02 + .02 * np.sin(j * .8), -.015 - .30 * i / 9 * (1 - .5 * j / 8), 2.92 - .62 * j / 8 - .02 * i) for j in range(9)] for i in range(10)]); v, f = grid(shaken(g.rng, P)); g.add(v, frayed(v, f, lambda c: fbm(c, 9) > .42 - .5 * ease(-c[:, 1], .12, .32)), "flag", None, np.repeat(np.linspace(0, .6, 10), 9), two=True)


HELD = dict(sword=sword, pike=pike, kite=kite, bugle=bugle, lance=lance)
if __name__ == "__main__":
    want = sys.argv[1:] or ["shield", "spear", "bow", "horn", "knight", "held"]
    for k in want:
        if k == "held": os.makedirs(f"{GAME}/war/models", exist_ok=True); save(f"{GAME}/war/models/held.glb", None, {}, {n: loose(m, i) for i, (n, m) in enumerate(HELD.items())})
        else: b, m = globals()[k](); save(f"{GAME}/people/models/risen_{k}.glb", b, {"risen": m}, {})
