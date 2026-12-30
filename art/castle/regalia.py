"""성 사람들이 몸에 지닌 것: 어린 왕의 큰 왕관, 공작의 어깨 사슬, 시종장의 열쇠 꾸러미.

/root/bv/bin/python art/castle/regalia.py   -> game/castle/models/regalia.glb
왕관은 머리 가운데가 원점이고 위가 +y, 앞이 +z다. 사슬은 하르트만의 모형에 대고 만들어 모형의 좌표를 그대로 쓴다.
"""
import os
import sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, f"{HERE}/../guild")
from shapes import export, norm, plate, put, spin, stick, tube, turned

OUT = f"{HERE}/../../game/castle/models/regalia.glb"; DUKE = f"{HERE}/../../game/people/models/hartmann.glb"
TAU = 2 * np.pi; RX, RZ = .0935, .1130          # 왕관의 반지름. 아버지의 것이라 열여섯 살의 머리보다 크다


def around(a, out=0.):
    return np.stack([np.sin(a) * (RX + out), 0 * a, np.cos(a) * (RZ + out)], -1)


def upright(part, at, out, tilt=.0):
    """z로 자란 판을 세워, 두께가 바깥(out)을 보게 놓는다."""
    v, f, uv = part; up = norm(np.array([0, 1., 0]) + np.asarray(out) * tilt); out = norm(out - up * (out @ up)); side = np.cross(up, out)
    return np.asarray(at) + v[:, :1] * out + v[:, 1:2] * side + v[:, 2:] * up, f, uv


# ── 왕관: 넓은 띠, 위아래의 테, 큰 잎 넷과 작은 잎 넷, 붉은 돌과 진주 ─────────────────────────
a = np.linspace(0, TAU, 121)
band = np.stack([np.c_[around(a, o)[:, 0], np.full(121, y), around(a, o)[:, 2]] for o, y in ((0, -.017), (.0030, -.017), (.0036, 0), (.0030, .017), (0, .017), (-.0004, 0), (0, -.017))])
k, n = band.shape[:2]; i, j = np.meshgrid(np.arange(k - 1), np.arange(n - 1), indexing="ij"); f = np.stack([i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j], -1).reshape(-1, 4)
U = np.stack([np.repeat(np.linspace(0, 4, n)[None], k, 0), np.repeat(np.linspace(0, .5, k)[:, None], n, 1)], -1).reshape(-1, 2)
put("crown", "gold", (band.reshape(-1, 3), f, U[f]), worn=.5, sharp=40)
for y, r in ((-.0175, .0032), (.0175, .0028)):
    line = around(a, .0018); line[:, 1] = y
    tw = np.linspace(0, TAU, 601)                 # 꼰 금줄
    for s in (0, 1):
        q = around(tw, .0022 + .0014 * np.cos(tw * 70 + s * np.pi)); q[:, 1] = y + .0014 * np.sin(tw * 70 + s * np.pi); put("crown", "gold", tube(q, r * .6, 6, 1., (0, 1, 0)), worn=.6, sharp=80)
lens = lambda t: np.sqrt(np.clip(4 * t * (1 - t), 0, 1)) * .8 + .2 * (t > 0) * (t < 1)
for m in range(8):
    b = m * TAU / 8; big = m % 2 == 0; h = .052 if big else .030; at = around(np.array([b]), .0016)[0] + [0, .017, 0]; out = norm(np.array([np.sin(b) / RX, 0, np.cos(b) / RZ]))
    t = np.linspace(0, 1, 22); w = h * (.13 + .17 * np.exp(-((t - .62) / .20) ** 2) + .10 * np.exp(-(t / .10) ** 2)) * np.sqrt(np.clip(1 - t ** 6, .001, 1))
    put("crown", "gold", upright(plate([[z, -q, q, .0019] for z, q in zip(t * h, w)], lens), at, out, .10), worn=.6, sharp=50)
    if big:
        for s in (-1, 1):                         # 옆으로 휜 잎
            side = np.cross([0, 1., 0], out); q = np.linspace(0, 1, 16); mid = at + out * (.0010 + .006 * q)[:, None] + side * (s * (.004 + .0135 * np.sin(q * 2.0)))[:, None] + np.array([0, 1., 0]) * (h * (.18 + .42 * q - .26 * q ** 4))[:, None]
            put("crown", "gold", tube(mid, .0030 * (1 - .45 * q) * (1 + .5 * np.exp(-((q - .9) / .1) ** 2)), 8, .6, out), worn=.6, sharp=80)
        dome = np.linspace(0, np.pi / 2, 6); put("crown", "garnet", turned(np.c_[.0066 * np.cos(dome) + .0002, .0046 * np.sin(dome)], 14, at - [0, .017, 0] + out * .0020, out), sharp=80)
        put("crown", "gold", turned([(.0064, -.001), (.0086, -.001), (.0086, .0016), (.0066, .0022)], 14, at - [0, .017, 0] + out * .0018, out), worn=.7, sharp=50)
    else:
        put("crown", "pearl", turned([(.0002, -.0034), (.0024, -.0024), (.0034, 0), (.0024, .0024), (.0002, .0034)], 10, at - [0, .017, 0] + out * .0036, out), sharp=80)
    tip = at + [0, h * 1.0, 0] + out * h * .10; put("crown", "pearl", turned([(.0002, -.0032), (.0023, -.0023), (.0032, 0), (.0023, .0023), (.0002, .0032)], 10, tip, (0, 1, 0)), sharp=80)
put("crown", "velvet", turned([(RX - .002, -.014), (RX - .004, .008), (.055, .018), (.0002, .022)], 40, (0, 0, 0), (0, 1, 0)), sharp=80)      # 안에 댄 붉은 천
v = np.array(__import__("shapes").THINGS["crown"][-1][1]); v[:, 2] *= RZ / RX; __import__("shapes").THINGS["crown"][-1][1] = v

# ── 열쇠 꾸러미: 큰 고리에 열쇠 일곱 ──────────────────────────────────────────
b = np.linspace(0, TAU, 49); put("keys", "iron", tube(np.c_[np.cos(b) * .030, np.sin(b) * .030, 0 * b], .0021, 8, 1., (0, 0, 1)), worn=.7, sharp=80)
rng = np.random.default_rng(5)
for m in range(7):
    lean = (m - 3) * .15 + rng.normal(0, .03); way = np.array([np.sin(lean), -np.cos(lean), .06 * (m % 3 - 1)]); way = norm(way); at = np.array([np.sin(lean) * .030, -np.cos(lean) * .030, .0045 * (m - 3)]); L = .062 + .026 * rng.random(); side = norm(np.cross(way, [0, 0, 1.]))
    stuff = "brass" if m in (2, 5) else "iron"; c = at + way * .010
    put("keys", stuff, tube(c + np.cos(b)[:, None] * side * .0095 + np.sin(b)[:, None] * way * .0115, .0021, 8, 1., (0, 0, 1)), worn=.7, sharp=80)
    put("keys", stuff, tube(np.stack([c + way * (.011 + L * q) for q in np.linspace(0, 1, 5)]), .0024, 8, 1., (0, 0, 1)), worn=.7, sharp=80)
    for q in (.80, .93): put("keys", stuff, tube(np.stack([c + way * (.011 + L * q), c + way * (.011 + L * q) + side * (.011 if q > .9 else .008)]), .0026, 4, .5, (0, 0, 1)), worn=.6, sharp=30)
put("keys", "leather", tube([[0, .030, 0], [0, .055, .004], [0, .080, .006]], .006, 6, .35, (0, 0, 1)), sharp=80)

# ── 공작의 어깨 사슬: 어깨와 가슴에 대고 고리를 하나씩 놓는다 ─────────────────────────────
if os.path.exists(DUKE):
    import bpy
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=DUKE); new = [o for o in bpy.data.objects if o not in before]; V, F, off = [], [], 0
    for o in new:
        if o.type != "MESH" or any(w in o.name.lower() for w in ("hair", "brow", "lash", "eye")): continue
        q = np.array([o.matrix_world @ x.co for x in o.data.vertices]); V.append(np.c_[q[:, 0], q[:, 2], -q[:, 1]]); F += [[c + off for c in p.vertices] for p in o.data.polygons]; off += len(q); print(o.name, len(q), V[-1].min(0).round(2), V[-1].max(0).round(2))
    fur = f"{os.environ.get('DRESS', '/tmp/dress')}/hartmann.json"      # 사슬은 털 깃 위에 놓인다. court_dress.py를 먼저 돌린다
    if os.path.exists(fur):
        import json
        for one in json.load(open(fur)):
            if one["what"] == "fur":
                k = one["t"].count(0.); q = np.array(one["p"]).reshape(-1, 3)[:k] + np.array(one["n"]).reshape(-1, 3)[:k] * .009; g = np.array(one["f"]).reshape(-1, 3); V.append(np.c_[q[:, 0], q[:, 2], -q[:, 1]]); F += (g[(g < k).all(1)] + off).tolist(); off += k
    V = np.concatenate(V); tree = BVHTree.FromPolygons([Vector(x) for x in V], F); top = V[:, 1].max()
    for o in new: bpy.data.objects.remove(o)
    tall = top / 1.75; c = np.array([0, 1.40, .005]) * tall; line = []
    for t in np.linspace(0, TAU, 241):                                              # 목 뒤에서 어깨를 넘어 가슴 가운데까지
        x = np.sin(t) * .150; f = (1 - np.cos(t)) / 2; aim = np.array([x, (1.455 - .22 * f ** 1.5) - .02 * abs(np.sin(t)), 0]) * tall; way = norm(np.array([.25 * np.sin(t), .95 - .75 * f, -.55 + 1.55 * f])); hit = tree.ray_cast(Vector(aim + way * .6), Vector(-way), 1.)
        line.append(np.array(hit[0]) + np.array(hit[1]) * .004 if hit[0] is not None else aim)
    line = np.array(line)
    for _ in range(14): line[1:-1] = line[1:-1] * .5 + (line[:-2] + line[2:]) * .25
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]; count = int(s[-1] / .034) // 2 * 2; print("chain", s[-1].round(3), count, line[120].round(3))
    for m in range(count + 1):
        p, q0, q1 = (np.array([np.interp(np.clip(m / count * s[-1] + d, 0, s[-1]), s, line[:, i]) for i in range(3)]) for d in (0, -.012, .012)); way = norm(q1 - q0); near = tree.find_nearest(Vector(p)); out = np.array(near[1]); out = norm(out - way * (out @ way)); out = out if out @ (p - c) > 0 else -out; side = np.cross(way, out)
        if m % 2 == 0:                                                             # 둥근 장식
            put("chain", "gold", turned([(.0002, .0040), (.0050, .0034), (.0062, .0014), (.0098, .0020), (.0116, .0004), (.0116, -.0018), (.0002, -.0018)], 18, p + out * .0022, out), worn=.6, sharp=45)
            put("chain", "garnet" if m % 4 == 0 else "gold", turned([(.0002, .0066), (.0030, .0054), (.0044, .0030)], 10, p + out * .0022, out), sharp=80)
        else:
            for w in (-1, 1): put("chain", "gold", tube(np.stack([p + way * (.0085 * np.cos(z)) + side * (w * .0034 + .0040 * np.sin(z)) + out * .0014 for z in b[::3]]), .0014, 6, 1., out), worn=.7, sharp=80)
    p = line[120]; out = norm(np.array(tree.find_nearest(Vector(p))[1])); down = norm(np.array([0, -1., 0]) + out * out[1]); side = np.cross(down, out); hang = p + down * .040; hit = tree.ray_cast(Vector(hang + np.array([0, .02, .3])), Vector((0, 0, -1)), 1.); hang[2] = hit[0][2] + .006 if hit[0] is not None else hang[2]
    put("chain", "gold", tube(np.stack([hang + side * np.sin(z) * .027 - down * np.cos(z) * .030 for z in np.linspace(0, TAU, 41)]), .0030, 8, .8, out), worn=.6, sharp=80)
    put("chain", "gold", turned([(.0002, .0016), (.0235, .0008), (.0255, -.0012), (.0002, -.0012)], 28, hang, out), worn=.6, sharp=45)
    for x, d in ((-1, 0), (0, 0), (1, 0)):                                          # 다발 셋: 공작의 표시
        q = np.linspace(-1, 1, 12); put("chain", "gold", tube(np.stack([hang + side * (x * .010 * z) - down * (.017 * z) + out * (.0030 + .0006 * abs(x)) for z in q]), .0019 * (1 + .4 * np.abs(q)), 6, .7, out), worn=.8, sharp=80)
    put("chain", "garnet", turned([(.0002, .0062), (.0034, .0052), (.0050, .0022)], 12, hang + out * .0016, out), sharp=80)

# ── 기사의 갑옷: 어깨받이, 팔꿈치와 팔뚝의 판, 목받이. 지크리트의 소매에 대고 만든다 ─────────────────────
KNIGHT = f"{HERE}/../../game/people/models/siegrid.glb"
if os.path.exists(KNIGHT):
    argv, sys.argv = sys.argv, ["cape.py", "/tmp/none"]
    sys.path.insert(0, f"{HERE}/../people")
    import cape
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    from scipy.ndimage import gaussian_filter, gaussian_filter1d
    from shapes import grid
    sys.argv = argv
    m = cape.Model(KNIGHT); J = {k: cape.back(q) for k, q in m.joint.items()}
    shirt = m.mesh["cloth__shirt"]; sv = cape.back(shirt[0]); arms = [i for i, n in enumerate(m.names) if any(k in n for k in ("arm", "elbow", "hand", "shoulder"))]

    def tree_for(side):
        w = shirt[2][:, [i for i in arms if m.names[i].startswith(side)]].sum(1) > .25; f = shirt[1][w[shirt[1]].any(1)]; return BVHTree.FromPolygons(sv.tolist(), f.tolist())

    def shell(thing, tree, o, ax, face, rows, spread, lift, thick=.0022, n=41, stuff="steel", rim="gold", full=False, fat=None):
        """축(o, ax)을 두르는 쇠판. rows는 축을 따라간 자리, spread는 face 쪽에서 좌우로 두르는 각도, lift는 자리마다 옷에서 뜨는 높이"""
        rows = np.asarray(rows, float); lift = np.broadcast_to(lift, len(rows)); a0 = norm(face - ax * (face @ ax)); a1 = np.cross(ax, a0); ph = np.linspace(-spread, spread, n) if not full else np.linspace(-np.pi, np.pi, n); r = np.full((len(rows), n), np.nan)
        for i, s in enumerate(rows):
            for j, q in enumerate(ph):
                d = a0 * np.cos(q) + a1 * np.sin(q); h = tree.ray_cast(Vector(o + ax * s + d * .16), Vector(-d), .155); r[i, j] = .16 - h[3] if h[0] is not None else np.nan
        mid = np.nanmedian(r); r = np.where(np.isnan(r), mid, r); r = np.clip(r, mid * .75, mid * 1.45) if fat is None else np.clip(r, fat[0], fat[1]); r = gaussian_filter(r, (1.2, 3), mode=("nearest", "wrap" if full else "nearest")); r += lift[:, None]
        edge = 1 if full else np.sqrt(np.clip(1 - np.abs(ph / spread) ** 8, 0, 1)); D = a0 * np.cos(ph)[:, None] + a1 * np.sin(ph)[:, None]; at = lambda q: o + ax * rows[:, None, None] + q[..., None] * D[None]
        P = np.concatenate([at(r), at(r - thick * edge)[::-1], at(r)[:1]]); U = np.stack([np.repeat((ph * mid)[None], len(P), 0), np.repeat(np.r_[rows, rows[::-1], rows[:1]][:, None], n, 1)], -1) * 5
        out = grid(P, U, False); put(thing, stuff, out, worn=.35, sharp=35)
        for i in (0, -1) if full else (-1,): put(thing, rim, tube(at(r)[i], .0024, 6, 1., (0, 1, 0)), worn=.5, sharp=80)
        return at(r), r

    for side, sg in (("left", 1), ("right", -1)):
        t = tree_for(side); s0, e, h = J[side + "_arm"], J[side + "_elbow"], J[side + "_hand"]; up = norm(e - s0); low = norm(h - e); L0, L1 = np.linalg.norm(e - s0), np.linalg.norm(h - e); name = "plates_" + side
        face = norm(np.array([sg * 1., .55, .05]))
        q = np.linspace(0, 1, 9)
        shell(name + "_up", t, s0, up, face, -.052 + .088 * q, 1.95, .010 + .030 * np.sin(np.pi * np.clip(q * .78 + .16, 0, 1)) ** .7, fat=(.035, .085))      # 둥근 어깨
        for k in range(3): shell(name + "_up", t, s0, up, face, .026 + .030 * k + .042 * np.linspace(0, 1, 5), 1.78 - .14 * k, np.linspace(.020, .025, 5) - .003 * k, fat=(.035, .080))
        c = s0 + up * .002 + face * .092; put(name + "_up", "gold", turned([(.0002, .010), (.006, .009), (.010, .005), (.016, .004), (.019, .000), (.0002, -.002)], 18, c, face), worn=.6, sharp=45)
        shell(name + "_low", t, e, low, np.array([sg * 1., 0, 0]), np.linspace(.050, L1 - .020, 12), 0, .0065 + .012 * np.linspace(1, 0, 12) ** 4 + .009 * np.linspace(0, 1, 12) ** 6, full=True)       # 팔뚝
        back_ = norm(-(norm(s0 - e) + norm(h - e)) + np.array([sg * .5, 0, 0])); hit = t.ray_cast(Vector(e + back_ * .16), Vector(-back_), .2); tip = np.array(hit[0]) if hit[0] is not None else e + back_ * .045
        z = np.linspace(0, 1, 9); put(name + "_low", "steel", turned([(.0002, .021), *[(.046 * np.sin(k * np.pi / 2), .021 * np.cos(k * np.pi / 2) ** .8 + .001) for k in z[1:]], (.050, -.006), (.046, -.008), (.0002, -.004)], 28, tip - back_ * .004, back_), worn=.35, sharp=35)       # 팔꿈치
        put(name + "_low", "gold", turned([(.0002, .005), (.004, .004), (.007, 0), (.0002, -.001)], 12, tip + back_ * .016, back_), worn=.6, sharp=45)
    # 가슴의 표시: 금으로 새긴 이삭 셋과 왕관
    c_ = m.mesh["steel__cuirass"]; plate_ = BVHTree.FromPolygons(cape.back(c_[0]).tolist(), c_[1].tolist()); y0 = J["neck"][1] - .205; x0 = J["neck"][0]
    on = lambda x, y, out=.001: (lambda h_: np.array(h_[0]) + np.array([0, 0, out]) if h_[0] is not None else np.array([x0 + x, y0 + y, .15]))(plate_.ray_cast(Vector((x0 + x, y0 + y, .6)), Vector((0, 0, -1)), .9))
    for lean in (-1, 0, 1):
        g = np.linspace(-.055, .060 - .010 * abs(lean), 14); X = lean * (.012 + .30 * (g + .035)); put("badge", "gold", tube(np.array([on(a, b_) for a, b_ in zip(X, g)]), .0021, 6, .7, (0, 0, 1)), worn=.5, sharp=80)
        for k in range(6):
            y = .000 + .011 * k - .008 * abs(lean); x = lean * (.012 + .30 * (y + .035))
            for e_ in (-1, 1) if k < 5 else (0,):
                way = norm(np.array([.55 * e_ + .30 * lean, 1., .10])); a_ = on(x + e_ * .0035, y); put("badge", "gold", turned([(.0002, 0), (.0034, .005), (.0040, .009), (.0024, .015), (.0002, .021)], 8, a_, way), worn=.5, sharp=80)
    q = np.linspace(-.030, .030, 15); put("badge", "gold", tube(np.array([on(a, -.022, .003) for a in q]), .0032, 6, .8, (0, 0, 1)), worn=.5, sharp=80)
    q = np.linspace(-.026, .026, 15); put("badge", "gold", tube(np.array([on(a, .084) for a in q]), .0030, 6, .8, (0, 0, 1)), worn=.5, sharp=80)
    for k in range(5): put("badge", "gold", tube(np.array([on((k - 2) * .0125, .084 + z_) for z_ in np.linspace(0, (.022, .015, .028, .015, .022)[k], 5)]), np.linspace(.0036, .0012, 5), 6, .8, (0, 0, 1)), worn=.5, sharp=80)
    # 목받이
    whole = [m.mesh[k] for k in ("skin_head", "cloth__shirt")]; k0 = len(whole[0][0]); vv = np.concatenate([cape.back(whole[0][0]), sv]); ff = np.concatenate([whole[0][1], whole[1][1] + k0]); keep_ = (vv[ff][:, :, 1].max(1) < J["neck"][1] + .075); t = BVHTree.FromPolygons(vv.tolist(), ff[keep_].tolist())
    o = J["neck"] + np.array([0, 0, .004]); s = np.array([.052, .040, .026, .010, -.006, -.022, -.040, -.058]); r = np.zeros((len(s), 73)); ph = np.linspace(-np.pi, np.pi, 73)
    for i, y in enumerate(s):
        for j, q in enumerate(ph):
            d = np.array([np.sin(q), 0, np.cos(q)]); hit = t.ray_cast(Vector(o + [0, y, 0] + d * .3), Vector(-d), .3); r[i, j] = .3 - hit[3] if hit[0] is not None else .07
    r = np.minimum(r, np.array([.074, .074, .078, .086, .100, .122, .150, .172])[:, None]); r = np.maximum(gaussian_filter(r, (1, 3), mode=("nearest", "wrap")), .058) + np.array([.013, .009, .008, .010, .012, .014, .016, .018])[:, None]
    P = np.stack([o + [0, y - .020 * np.cos(ph).clip(0) * (y < 0), 0] if False else np.stack([o[0] + np.sin(ph) * r[i], np.full(73, o[1] + y) - .012 * np.cos(ph), o[2] + np.cos(ph) * r[i]], -1) for i, y in enumerate(s)]); I = P.copy(); I[..., [0, 2]] = o[[0, 2]] + (P[..., [0, 2]] - o[[0, 2]]) * .965
    Q = np.concatenate([P, I[::-1], P[:1]]); U = np.stack([np.repeat((ph * .09)[None], len(Q), 0), np.repeat(np.r_[s, s[::-1], s[:1]][:, None], 73, 1)], -1) * 5; put("gorget", "steel", grid(Q, U, False), worn=.35, sharp=35)
    for i in (0, -1): put("gorget", "gold", tube(P[i], .0028, 6, 1., (0, 1, 0)), worn=.5, sharp=80)
export(OUT)
