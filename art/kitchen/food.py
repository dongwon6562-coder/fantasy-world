"""썰 수 있는 재료를 만든다. 재료마다 칼이 지나갈 자리에서 미리 잘라 두고, 잘린 면에는 속살 그림을 입힌다.

/root/gv/bin/python food.py paint          속살과 껍질 그림
/root/bv/bin/python food.py glb            game/kitchen/models/food.glb
조각 이름은 <재료>_<번호>__<skin|flesh>. 칼은 x축을 따라 왼쪽(-x)에서 오른쪽으로 썰어 나간다. 바닥은 z = 0.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../alley"))
GAME = os.path.join(HERE, "../../game/kitchen")
PH = os.environ.get("PH_DIR", "/root/ph")
CELLS = ["onion", "carrot", "turnip", "apple", "root"]           # 속살 그림의 칸
CUTS = {"onion": 7, "carrot": 9, "turnip": 7, "apple": 6, "root": 6, "thyme": 6}


# ---------------------------------------------------------------- 그림
def noise(rng, n, cells):
    from scipy.ndimage import zoom
    a = rng.random((cells + 1, cells + 1))
    a[-1], a[:, -1] = a[0], a[:, 0]
    return zoom(a, n / (cells + 1), order=3)[:n, :n] * 2 - 1


def flesh():
    """칼에 잘린 면. 칸마다 반지름 0.42의 동그라미 안에 그린다."""
    from PIL import Image
    n, rng = 512, np.random.default_rng(5)
    y, x = np.mgrid[0:n, 0:n] / n - .5
    out, nor = [], []
    f = lambda c, s=.5: sum(noise(rng, n, c * 2**i) * s**i for i in range(3)) / 1.6
    smooth = lambda a, b, t: np.clip((t - a) / (b - a), 0, 1)**2 * (3 - 2 * np.clip((t - a) / (b - a), 0, 1))
    for kind in CELLS:
        wx, wy = x + .012 * f(3), y + .012 * f(3)
        r, a = np.hypot(wx, wy) / .42, np.arctan2(wy, wx)
        h = np.zeros((n, n))
        if kind == "onion":
            rr = r + .035 * np.sin(a + 1) + .018 * f(5)
            t = rr * 8.5
            ring = np.abs((t % 1) - .5) * 2                 # 1이면 켜 사이의 막
            c = np.array([.90, .90, .80]) * (1 - .10 * smooth(.2, 1, r))[..., None]
            c = c + (np.array([.72, .76, .55]) - c) * (smooth(.70, .97, ring) * (.45 + .3 * f(7)))[..., None]
            c = c * (1 - .16 * smooth(.90, 1, ring))[..., None]
            c = c + (np.array([.74, .80, .50]) - c) * (.55 * smooth(.28, .05, r))[..., None]
            c = c + (np.array([.62, .36, .14]) - c) * smooth(.955, .985, r)[..., None]
            h = -smooth(.80, 1, ring) * .8
        elif kind == "carrot":
            star = .40 + .05 * np.sin(a * 5 + 1) + .03 * np.sin(a * 11) + .02 * f(6)
            c = np.array([.92, .36, .05]) * (1 + .10 * f(9))[..., None]
            core = smooth(star + .03, star - .03, r)
            c = c + (np.array([.98, .56, .14]) - c) * (core * (.75 + .25 * np.cos(a * 14)))[..., None]
            c = c * (1 - .28 * np.exp(-((r - star) / .035)**2))[..., None]
            c = c * (1 - .10 * (np.sin(a * 46 + 5 * f(5)) > .5) * (1 - core))[..., None]
            c = c + (np.array([.70, .24, .04]) - c) * smooth(.93, .99, r)[..., None]
            h = f(24) * .5 - np.exp(-((r - star) / .035)**2)
        elif kind == "turnip":
            c = np.array([.93, .91, .84]) * (1 + .035 * f(10) - .05 * smooth(.3, .9, r))[..., None]
            c = c * (1 - .05 * (np.sin(a * 38 + 4 * f(4)) > .55) * smooth(.2, .7, r))[..., None]
            c = c + (np.array([.80, .74, .62]) - c) * (.8 * np.exp(-((r - .90) / .018)**2))[..., None]
            c = c + (np.array([.60, .34, .42]) - c) * (smooth(.955, .99, r) * .75)[..., None]
            h = f(26) * .5
        elif kind == "apple":
            c = np.array([.95, .90, .68]) * (1 + .03 * f(9))[..., None]
            petal = np.abs(np.cos(a * 2.5))**.6
            edge = .30 + .10 * petal
            c = c * (1 - .16 * np.exp(-((r - edge) / .02)**2))[..., None]
            hole = smooth(.05, .02, np.abs(r - .15) - .055 * np.cos(a * 5).clip(0, 1) + .05 * (np.cos(a * 5) < .3))
            c = c + (np.array([.62, .46, .22]) - c) * (hole * .8)[..., None]
            for k in range(5):
                p = k * 2 * np.pi / 5
                u, v = wx / .42 - .16 * np.cos(p), wy / .42 - .16 * np.sin(p)
                u, v = u * np.cos(p) + v * np.sin(p), -u * np.sin(p) + v * np.cos(p)
                seed = smooth(1.05, .9, np.hypot(u / .060, v / .032))
                c = c + (np.array([.20, .085, .035]) - c) * seed[..., None]
            c = c + (np.array([.60, .10, .06]) - c) * smooth(.975, .995, r)[..., None]
            h = f(28) * .35 - hole
        else:
            c = np.array([.86, .72, .34]) * (1 + .10 * f(8))[..., None]
            dots = np.maximum(noise(rng, n, 60), 0)**2
            c = c * (1 - .35 * dots)[..., None]
            c = c + (np.array([.70, .52, .20]) - c) * (.7 * np.exp(-((r - .82) / .02)**2))[..., None]
            c = c + (np.array([.46, .33, .18]) - c) * smooth(.94, .985, r)[..., None]
            h = f(30) * .7 - dots
        gy, gx = np.gradient(h)
        k = 1.6
        N = np.stack([-gx * k * 8, gy * k * 8, np.ones_like(gx)], -1)
        N /= np.linalg.norm(N, axis=-1, keepdims=True)
        rough = {"onion": .26, "carrot": .38, "turnip": .36, "apple": .40, "root": .5}[kind] + .08 * f(12)
        out.append(np.clip(c, 0, 1))
        nor.append(np.dstack([N[..., :2] * .5 + .5, rough, np.ones((n, n))]))
    blank = [np.zeros((n, n, k)) + .5 for k in (3, 4)]
    put = lambda cells, b: np.concatenate([np.concatenate(cells[:3], 1), np.concatenate([*cells[3:], b], 1)], 0)
    return put(out, blank[0]), put(nor, blank[1])


def skin(kind):
    """당근과 순무의 껍질. 가로는 둘레, 세로는 길이."""
    rng = np.random.default_rng({"carrot": 3, "turnip": 9}[kind])
    from scipy.ndimage import gaussian_filter
    h, w = 512, 512
    g = lambda sy, sx: (lambda a: a / a.std())(gaussian_filter(rng.standard_normal((h, w)), (sy, sx), mode="wrap"))
    v = np.linspace(0, 1, h)[:, None] * np.ones((1, w))          # 0 꼭지, 1 끝
    if kind == "carrot":
        lines = np.zeros((h, w))
        for _ in range(90):                                      # 가로로 패인 잔주름
            y0, x0, l = rng.integers(h), rng.integers(w), rng.integers(20, 130)
            xs = (x0 + np.arange(l)) % w
            ys = (y0 + 2.5 * np.sin(np.arange(l) / 25 + rng.random() * 6)).astype(int) % h
            lines[ys, xs] += np.sin(np.linspace(0, np.pi, l)) * rng.uniform(.4, 1)
        lines = gaussian_filter(lines, (1.1, .6), mode="wrap") * 2.4
        c = np.array([.84, .30, .045]) * (1 + .055 * g(2, 26) + .05 * g(30, 30))[..., None]
        c = c * (1 - .42 * np.clip(lines, 0, 1))[..., None]
        c = c + (np.array([.34, .33, .10]) - c) * (np.clip((.05 - v) / .05, 0, 1)**.6 * .8)[..., None]
        c = c + (np.array([.42, .25, .12]) - c) * np.clip(.12 * g(7, 9) - .10, 0, .5)[..., None]
        H, rough = -lines + .05 * g(2, 20), .46 + .10 * np.clip(lines, 0, 1)
    else:
        edge = v + .035 * g(14, 9)
        top = np.clip((.42 - edge) / .18, 0, 1)[..., None]
        c = np.array([.88, .85, .75]) * (1 + .022 * g(3, 20))[..., None]
        c = c + (np.array([.42, .12, .26]) * (1 + .13 * g(5, 14))[..., None] - c) * top**1.3
        c = c + (np.array([.45, .34, .20]) - c) * np.clip(.16 * g(3, 24) - .20, 0, .6)[..., None]
        c = c + (np.array([.40, .42, .16]) - c) * (np.clip((.07 - v) / .05, 0, 1) * .8)[..., None]
        H, rough = .10 * g(2, 26), .36 + .03 * g(6, 6)
    gy, gx = np.gradient(H)
    N = np.stack([-gx * 1.1, gy * 1.1, np.ones_like(gx)], -1)
    N /= np.linalg.norm(N, axis=-1, keepdims=True)
    return np.clip(c, 0, 1), np.dstack([N[..., :2] * .5 + .5, np.broadcast_to(rough, (h, w)), np.ones((h, w))])


def paint():
    from PIL import Image
    import shutil
    T = GAME + "/textures"
    sib = open(os.path.join(HERE, "../../game/bakery/textures/yellow_onion.webp.import")).read()
    sib_n = open(os.path.join(HERE, "../../game/bakery/textures/yellow_onion_n.webp.import")).read()

    def imports(name, text):
        keep = text[text.index("[params]"):]
        open(f"{T}/{name}.webp.import", "w").write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://kitchen/textures/{name}.webp"\n\n' + keep)
    for name, (c, d), size in (("flesh", flesh(), (1536, 1024)), ("carrot", skin("carrot"), (512, 512)), ("turnip", skin("turnip"), (512, 512))):
        for a, s, t in ((c, "", sib), (d, "_n", sib_n)):
            im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
            im.resize(size, Image.LANCZOS).save(f"{T}/{name}{s}.webp", quality=90, method=4, exact=True)
            imports(name + s, t)
    d = f"{PH}/mod/food_ginger_01/textures/food_ginger_01_"
    read = lambda p, m: np.asarray(Image.open(p).convert(m).resize((512, 512), Image.LANCZOS)) / 255.
    rough = read(d + "rough_1k.jpg", "L")
    nm = read(d + "nor_gl_1k.jpg", "RGB")
    for a, s, t in ((read(d + "diff_1k.jpg", "RGB"), "", sib), (np.dstack([nm[..., :2], rough, np.ones_like(rough)]), "_n", sib_n)):
        Image.fromarray((a * 255).astype(np.uint8)).save(f"{T}/root{s}.webp", quality=90, method=4, exact=True)
        imports("root" + s, t)


# ---------------------------------------------------------------- 모양
def turned(prof, k, wob, seed):
    """x축을 따라 돌려 깎은 채소. prof는 (x, 반지름)의 줄."""
    rng = np.random.default_rng(seed)
    pr = np.asarray(prof, float)
    a = np.linspace(0, 2 * np.pi, k + 1)
    s = np.linspace(0, 1, len(pr))
    ph = rng.uniform(0, 6, 6)
    R = pr[:, 1:] * (1 + wob * (np.sin(2 * a + ph[0] + s[:, None] * 2) * .6 + np.sin(3 * a + ph[1] - s[:, None] * 3) * .4))
    bend = pr[:, 1].max() * .10 * np.sin(s * 3 + ph[2])
    V = np.stack([np.broadcast_to(pr[:, :1], R.shape), np.cos(a) * R + bend[:, None], np.sin(a) * R], -1)
    I = np.arange(len(pr) * (k + 1)).reshape(len(pr), k + 1)
    F = np.stack([I[:-1, :-1], I[:-1, 1:], I[1:, 1:], I[1:, :-1]], -1).reshape(-1, 4)
    UV = np.stack(np.broadcast_arrays(a[None] / (2 * np.pi), 1 - s[:, None]), -1).reshape(-1, 2)
    return V.reshape(-1, 3), F, UV


def thyme():
    """향초 한 묶음. 줄기마다 마주난 작은 잎. 잎과 줄기는 가운데의 x로 조각이 정해진다."""
    rng = np.random.default_rng(8)
    V, F, C, X = [], [], [], []

    def quad(p, c):
        i = len(V)
        V.extend(p), C.extend(c), F.append([i, i + 1, i + 2, i + 3]), X.append(np.mean([q[0] for q in p]))
    for s in range(15):
        y0, z0, fan = rng.normal(0, .009), abs(rng.normal(0, .006)) + .004, rng.normal(0, .10)
        L = rng.uniform(.105, .135)
        t = np.linspace(0, 1, 15)
        path = np.stack([-.062 + t * L, y0 + fan * (t * L) * t + .004 * np.sin(t * 5 + s), z0 + .010 * t * rng.uniform(.2, 1.4) + .003 * np.sin(t * 7 + s * 2)], -1)
        for i in range(14):
            p, q = path[i], path[i + 1]
            d = (q - p) / np.linalg.norm(q - p)
            u, w = np.cross(d, [0, 0, 1.]), np.array([0, 0, 1.])
            r = .0009 * (1 - .5 * t[i])
            for a, b in ((u, w), (w, -u), (-u, -w), (-w, u)):
                k = np.array([.20, .13, .08]) if i < 6 else np.array([.16, .20, .08])
                quad([p + a * r, p + b * r, q + b * r, q + a * r], [k] * 4)
            if i < 2:
                continue
            for m in range(4):
                ang = i * 1.57 + m * np.pi / 2 + rng.normal(0, .3)
                out = np.cos(ang) * u + np.sin(ang) * w
                e = out * .85 + d * rng.uniform(.3, .8)
                e /= np.linalg.norm(e)
                side = np.cross(e, d)
                side /= np.linalg.norm(side) + 1e-9
                l = rng.uniform(.0052, .0088) * (1 - .35 * t[i])
                o = p + (q - p) * rng.random()
                g = np.array([.095, .165, .055]) * rng.uniform(.65, 1.35) + np.array([.03, .03, .0]) * rng.random()
                quad([o, o + e * l * .5 + side * l * .26, o + e * l, o + e * l * .5 - side * l * .26], [g * .6, g, g * 1.25, g])
    V = np.array(V)
    V[:, 2] -= V[:, 2].min()
    return V, np.array(F), np.array(C), np.array(X)


def glb():
    import bpy
    import bmesh
    import assemble as alley
    whole = {}
    for kind, model, target, scale in (("onion", "yellow_onion", 2600, 1.0), ("apple", "food_apple_01", 2200, 1.0), ("root", "food_ginger_01", 2600, None)):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=f"{PH}/mod/{model}/{model}.gltf")
        ob = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.polygons))
        v, t, uv, _ = alley.decimated(ob, target)
        print(kind, "scan", len(t), np.ptp(v, 0).round(3))
        if kind != "root":
            v = np.stack([v[:, 2], v[:, 1], -v[:, 0]], -1)          # 꼭지가 +x를 보게 눕힌다
        else:
            k = int(np.ptp(v, 0).argmax())
            v = v[:, [k, (k + 1) % 3, (k + 2) % 3]]
        v = v * (scale or .135 / np.ptp(v[:, 0]))
        whole[kind] = v - (v.min(0) + v.max(0)) / 2, t, uv
    t = np.linspace(0, 1, 30)
    whole["carrot"] = turned(np.r_[[[-.098, .0004], [-.096, .0045], [-.0945, .009]], np.c_[-.093 + .180 * t, .0205 * (1 - t**2.6)**.55 * (1 - .52 * t) + .0012 * np.sin(t * 40)][:-1], [[.088, .0004]]], 26, .035, 1)
    a = np.linspace(0, np.pi, 24)
    whole["turnip"] = turned(np.r_[[[-.040, .0004], [-.039, .008]], np.c_[-.033 * np.cos(a), .040 * np.sin(a)**.80 + .0025][:-2], [[.037, .0055], [.046, .0028], [.060, .0010], [.066, .0003]]], 30, .035, 4)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = {}

    def emit(name, mat, V, F, UV, color=None, smooth=True):
        me = bpy.data.meshes.new(name)
        me.from_pydata(np.asarray(V).tolist(), [], [list(map(int, f)) for f in F])
        me.uv_layers.new(name="uv").data.foreach_set("uv", np.asarray(UV, np.float32).ravel())
        c = np.ones((len(V), 4), np.float32)
        if color is not None:
            c[:, :3] = color
        me.color_attributes.new("Color", "FLOAT_COLOR", "POINT").data.foreach_set("color", c.ravel())
        me.polygons.foreach_set("use_smooth", [smooth] * len(me.polygons))
        mats.setdefault(mat, bpy.data.materials.new(mat))
        me.materials.append(mats[mat])
        o = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(o)
        return len(me.loops) - 2 * len(me.polygons)
    for kind, (V, F, UV) in whole.items():
        n = CUTS[kind]
        lo, hi = V[:, 0].min(), V[:, 0].max()
        V = V - [0, 0, V[:, 2].min()]
        at = np.linspace(lo, hi, n + 1)
        if kind in ("onion", "turnip", "apple"):          # 끝은 두껍게
            at = lo + (hi - lo) * np.r_[0, np.linspace(.16, .84, n - 1), 1]
        cell = CELLS.index(kind)
        cx, cy = (cell % 3 + .5) / 3, 1 - (cell // 3 + .5) / 2
        tris = 0
        for i in range(n):
            bm = bmesh.new()
            layer = bm.loops.layers.uv.new("uv")
            vs = [bm.verts.new(p) for p in V]
            for k, f in enumerate(F):
                try:
                    face = bm.faces.new([vs[j] for j in f])
                except ValueError:
                    continue
                for j, l in zip(f, face.loops):
                    l[layer].uv = UV[j]
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-5)
            caps = set()
            for x, way in ((at[i], -1), (at[i + 1], 1)):
                if (way < 0 and i == 0) or (way > 0 and i == n - 1):
                    continue
                got = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(x, 0, 0), plane_no=(way, 0, 0), clear_outer=True, dist=1e-6)
                near, seen = {}, set()
                for e in got["geom_cut"]:
                    if isinstance(e, bmesh.types.BMEdge):
                        for p, q in (tuple(e.verts), tuple(e.verts)[::-1]):
                            near.setdefault(p, []).append(q)
                loops = []
                for first in near:
                    if first in seen:
                        continue
                    stack, group = [first], []
                    seen.add(first)
                    while stack:
                        p = stack.pop()
                        group.append(np.array(p.co))
                        for q in near[p]:
                            if q not in seen:
                                seen.add(q)
                                stack.append(q)
                    loops.append(np.array(group))
                biggest = max(np.ptp(g, 0).max() for g in loops)
                for ring in loops:                          # 잘린 고리마다 가운데에서 부챗살로 메운다
                    if np.ptp(ring, 0).max() < biggest * .3 or len(ring) < 6:
                        continue
                    mid = (ring.min(0) + ring.max(0)) / 2
                    d = (ring - mid)[:, 1:]
                    ang = np.arctan2(d[:, 1], d[:, 0])
                    order = np.argsort(ang)
                    ang, R = ang[order], np.linalg.norm(d, axis=1)[order]
                    far = np.array([max(R[np.abs((ang - q + np.pi) % (2 * np.pi) - np.pi) < .16]) for q in ang])
                    ok = R > far * .80                      # 안쪽에 겹친 점은 버린다
                    ang, R = ang[ok], R[ok]
                    rows = [[bm.verts.new((x, mid[1] + np.cos(q) * r * k, mid[2] + np.sin(q) * r * k)) for q, r in zip(ang, R)] for k in (1, .5)]
                    c = bm.verts.new((x, mid[1], mid[2]))
                    uv = lambda q, k: (cx + np.cos(q) * .415 * k / 3, cy + np.sin(q) * .415 * k / 2)
                    m = len(ang)
                    for j in range(m):
                        j2 = (j + 1) % m
                        for vs_, us in (((rows[0][j], rows[0][j2], rows[1][j2], rows[1][j]), ((j, 1), (j2, 1), (j2, .5), (j, .5))), ((rows[1][j], rows[1][j2], c), ((j, .5), (j2, .5), (j, 0)))):
                            face = bm.faces.new(vs_ if way > 0 else vs_[::-1])
                            caps.add(face)
                            for l, (w, k) in zip(face.loops, us if way > 0 else us[::-1]):
                                l[layer].uv = uv(ang[w], k)
            bm.normal_update()
            for part, pick in (("skin", [f for f in bm.faces if f not in caps]), ("flesh", [f for f in bm.faces if f in caps])):
                if not pick:
                    continue
                P, Q, U = [], [], []
                index = {}
                for f in pick:
                    q = []
                    for l in f.loops:
                        if l.vert not in index:
                            index[l.vert] = len(P)
                            P.append(tuple(l.vert.co))
                        q.append(index[l.vert])
                        U.append(tuple(l[layer].uv))
                    Q.append(q)
                tris += emit(f"{kind}_{i}__{part}", kind if part == "skin" else "flesh", P, Q, U, smooth=part == "skin")
            bm.free()
        print(kind, "tris", tris, "cuts", (at * 1000).round(1))
    V, F, C, X = thyme()
    at = np.linspace(X.min() - .001, X.max() + .001, CUTS["thyme"] + 1)
    for i in range(CUTS["thyme"]):
        pick = F[(X >= at[i]) & (X < at[i + 1])]
        ids, inv = np.unique(pick, return_inverse=True)
        print("thyme", i, emit(f"thyme_{i}__skin", "thyme", V[ids], inv.reshape(-1, 4), np.zeros((pick.size, 2)), C[ids], False))
    bpy.ops.export_scene.gltf(filepath=GAME + "/models/food.glb", export_format="GLB", export_yup=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_animations=False, export_image_format="NONE")
    print(os.path.getsize(GAME + "/models/food.glb") // 1024, "KB")


if __name__ == "__main__":
    {"paint": paint, "glb": glb}[sys.argv[1]]()
