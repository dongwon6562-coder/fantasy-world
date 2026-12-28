"""갑옷을 입은 팔. 플레이어의 팔(art/people/player_arm.py)이 쥔 자세마다 장갑과 팔 보호대, 소매를 만든다.

/root/bv/bin/python art/guild/arm_gear.py <자세.npz들이 있는 폴더>   -> game/people/models/arm_gear.glb
자세는 cup, grip, claw, hold, draw. 이름은 <자세>_<갑옷>__<부품>이고, 원점은 팔 모형과 같다.
leather 가죽 갑옷: 장갑, 끈으로 조인 팔 보호대, 두툼한 천 소매. mail 사슬 갑옷: 장갑, 손등의 쇠판, 쇠살을 댄 팔 보호대, 사슬 소매.
"""
import os
import sys
import bpy
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/people/models/arm_gear.glb")
norm = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
ease = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
bpy.ops.wm.read_factory_settings(use_empty=True)
ICO = np.array([[np.cos(x) * np.sqrt(1 - y * y), y, np.sin(x) * np.sqrt(1 - y * y)] for y, x in zip(1 - 2 * (np.arange(40) + .5) / 40, np.arange(40) * 2.39996)])
K = 72; A = np.linspace(0, 2 * np.pi, K, endpoint=False)


def sheet(P, close=True):
    """줄마다 이은 면과, 미터로 잰 UV."""
    m, n = P.shape[:2]; j = np.arange(n if close else n - 1); b = (j + 1) % n; f = np.concatenate([np.stack([i * n + j, i * n + b, i * n + n + b, i * n + n + j], 1) for i in range(m - 1)])
    down = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=2).mean(1))]; Q = np.concatenate([P, P[:, :1]], 1); around = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=1), axis=2).mean(0))]
    uv = np.concatenate([np.stack([np.stack([around[j], np.full(len(j), down[i])], -1), np.stack([around[j + 1], np.full(len(j), down[i])], -1), np.stack([around[j + 1], np.full(len(j), down[i + 1])], -1), np.stack([around[j], np.full(len(j), down[i + 1])], -1)], 1) for i in range(m - 1)])
    return P.reshape(-1, 3), f, uv


def box_uv(v, f):
    """평평하게 펴서 붙인다."""
    q = v[f]; n = np.abs(np.cross(q[:, 2] - q[:, 0], q[:, 3] - q[:, 1])); k = n.argmax(1); return np.stack([np.where(k[:, None] == 0, q[..., 1], q[..., 0]), np.where(k[:, None] == 2, q[..., 1], q[..., 2])], -1)


def dress(folder, pose):
    d = np.load(f"{folder}/{pose}.npz"); v, q, el, wr = d["v"], d["f"], d["elbow"], d["wrist"]; ax = norm(el - wr); L = np.linalg.norm(el - wr); rng = np.random.default_rng(12)
    tree = BVHTree.FromPolygons([Vector(a) for a in v], [tuple(map(int, a)) for a in q]); X = norm(np.cross(ax, [0, 1, 0])); Y = np.cross(ax, X); D = np.outer(np.cos(A), X) + np.outer(np.sin(A), Y)      # Y는 손등 쪽
    st = np.linspace(.14, 1.80, 120); rad = np.array([[(lambda h: .16 - h[3] if h[0] is not None else .04)(tree.ray_cast(Vector(wr + ax * L * min(max(s, .20), .90) + x * .16), Vector(-x), .16)) for x in D] for s in st])
    for _ in range(10): rad = (np.roll(rad, 1, 1) + np.roll(rad, -1, 1) + 2 * rad) / 4
    base = lambda s: np.stack([np.interp(s, st, rad[:, i]) for i in range(K)], -1)
    ring = lambda s, r: wr + ax * (np.asarray(s)[:, None, None] * L) + D[None] * r[..., None]
    folds = lambda s, f0, seed: sum(np.random.default_rng(seed + k).uniform(.4, 1) * np.sin(s[:, None] * w * f0 + A[None] * m + np.random.default_rng(seed + k).uniform(0, 6)) for k, (w, m) in enumerate(((38, 1), (55, 2), (71, 1), (29, 3)))) / 3
    parts = {}

    def add(name, part):
        v, f, uv = part
        if name in ("steel__buckle", "cloth__stitch"):      # 닫힌 작은 것은 겉이 밖을 보게 한다
            c = v[f] - v.mean(0)
            if (np.einsum("ij,ij->i", c[:, 0], np.cross(c[:, 1], c[:, 2])) + np.einsum("ij,ij->i", c[:, 0], np.cross(c[:, 2], c[:, 3]))).sum() < 0: f, uv = f[:, ::-1], uv[:, ::-1]
        parts.setdefault(name, []).append((v, f, uv))

    def shell(s, r, thick, name, lip=.0016):
        """양 끝이 말린 통."""
        r = r + lip * (np.exp(-((s - s[0]) / .02) ** 2) + np.exp(-((s - s[-1]) / .02) ** 2))[:, None]; P = np.concatenate([ring(s[:1] + .02, r[:1] - thick), ring(s[:1], r[:1] - thick * .6), ring(s, r), ring(s[-1:], r[-1:] - thick * .6), ring(s[-1:] - .02, r[-1:] - thick)]); add(name, sheet(P))

    def band(s0, wide, r, name, thick=.0022):
        s = np.array([-.5, -.5, -.42, 0, .42, .5, .5]) * wide / L + s0; h = np.array([-.001, thick * .6, thick, thick * 1.1, thick, thick * .6, -.001]); add(name, sheet(ring(s, r(s) + h[:, None])))

    def block(at, out, along, size, name, k=8):
        """모서리를 둥글린 작은 판."""
        out = norm(out); along = norm(along - out * (along @ out)); side = np.cross(out, along); a = np.linspace(0, 2 * np.pi, k + 1)[:-1] + np.pi / k; e = lambda c: np.sign(c) * np.abs(c) ** .35; rows = []
        for h, g in ((-.5, 1.), (.25, 1.), (.5, .82), (.5, .02)): rows.append(at + np.outer(e(np.cos(a)) * g * size[0], side) + np.outer(e(np.sin(a)) * g * size[1], along) + out * h * size[2])
        add(name, sheet(np.array(rows)))

    def buckle(s0, r, turn):
        i = int(round((turn % (2 * np.pi)) / (2 * np.pi) * K)) % K; at = (wr + ax * s0 * L + D[i] * (r(np.array([s0]))[0, i] + .0035)); out, side = D[i], np.cross(ax, D[i]); t = np.linspace(0, 2 * np.pi, 29); e = lambda c: np.sign(c) * np.abs(c) ** .5; line = at + np.outer(e(np.cos(t)) * .0085, ax) + np.outer(e(np.sin(t)) * .0070, side) + out * .0012; a = np.linspace(0, 2 * np.pi, 8)[:-1]; tan = norm(np.gradient(line, axis=0)); w = np.cross(tan, out)
        add("steel__buckle", sheet(line[:, None] + .0015 * (np.cos(a)[None, :, None] * out + np.sin(a)[None, :, None] * w[:, None]))); block(at + out * .002, out, side, (.0011, .0085, .0018), "steel__buckle")

    # 장갑: 손의 겉을 조금 부풀리고 손가락 뿌리에서 자른다
    n = np.zeros_like(v); z = np.cross(v[q[:, 2]] - v[q[:, 0]], v[q[:, 3]] - v[q[:, 1]]); [np.add.at(n, q[:, k], z) for k in range(4)]; n = norm(n); far = (v - wr) @ -ax; fwd = -ax
    bm = bmesh.new(); vs = [bm.verts.new(p) for p in v + n * (.0016 + .0012 * ease(-far, .0, .05))[:, None]]
    for x in q.tolist():
        try: bm.faces.new([vs[i] for i in dict.fromkeys(x)])
        except ValueError: pass
    hand = np.array([0, 0, -1.]); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=Vector(wr + hand * .086), plane_no=Vector(hand), clear_outer=True); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=Vector(wr + ax * L * .34), plane_no=Vector(ax), clear_outer=True)
    bm.verts.ensure_lookup_table(); left, best = set(bm.verts), []
    while left:           # 말아 쥔 손가락 끝은 버리고 손바닥에 붙은 것만 남긴다
        todo = [left.pop()]; mine = []
        while todo:
            x = todo.pop(); mine.append(x)
            for e in x.link_edges:
                y = e.other_vert(x)
                if y in left: left.discard(y); todo.append(y)
        best = max(best, mine, key=len)
    bmesh.ops.delete(bm, geom=[x for x in bm.verts if x not in set(best)], context="VERTS"); edge = [e for e in bm.edges if e.is_boundary]; new = bmesh.ops.extrude_edge_only(bm, edges=edge)["geom"]; bm.normal_update()
    for x in new:
        if isinstance(x, bmesh.types.BMVert): near = tree.find_nearest(x.co)[0]; x.co = near + (near - x.co) * .8
    bm.verts.index_update(); gv = np.array([tuple(x.co) for x in bm.verts]); gf = np.array([([y.index for y in x.verts] + [x.verts[-1].index])[:4] for x in bm.faces]); bm.free(); glove = (gv, gf, box_uv(gv, gf))
    out = {}
    for kind in ("leather", "mail"):
        parts = {}; add("leather__glove", glove)
        tight = lambda s: base(s) + .0065 + .0030 * ease(s, .3, 1.)[:, None]
        if kind == "leather":
            s = np.linspace(.22, 1.02, 30); shell(s, tight(s) + .0005 * folds(s, 1., 3), .0040, "leather__bracer")
            plate = np.linspace(.27, .97, 22); arc = (np.arange(K) > K * .06) & (np.arange(K) < K * .44); r = tight(plate) + .0034 + .0010 * np.exp(-((np.arange(K) - K * .25) / 2.4) ** 2); P = ring(plate, r)[:, arc]; inner = ring(plate, r - .0034)[:, arc]; Q = np.concatenate([inner[:, :1], P, inner[:, -1:]], 1); Q = np.concatenate([inner[:1, [0] + list(range(arc.sum())) + [-1]], Q, inner[-1:, [0] + list(range(arc.sum())) + [-1]]]); add("leather__plate", sheet(Q, False))      # 바깥쪽에 덧댄 두꺼운 가죽
            for h in (.34, .60, .86): band(h, .016, lambda s: tight(s) + .0036 * 1.0, "leather__belt"); buckle(h, lambda s: tight(s) + .0046, 2 * np.pi * .04)
            for c in (.085, .415):          # 바늘땀
                i = int(c * K)
                for h in np.linspace(.29, .95, 24): at = wr + ax * h * L + D[i] * (np.interp(h, st, rad[:, i]) + .0065 + .0030 * ease(h, .3, 1.) + .0036); block(at, D[i], ax, (.0007, .0024, .0012), "cloth__stitch")
            s = np.linspace(.94, 1.78, 44); r = base(s) + .012 + .020 * ease(s, .94, 1.12)[:, None] + .0060 * folds(s, 1., 5) * ease(s, .94, 1.05)[:, None]; add("cloth__padded", sheet(ring(s, r)))
        else:
            s = np.linspace(.22, 1.0, 26); shell(s, tight(s), .0036, "leather__bracer")
            for i, c in enumerate(np.linspace(.03, .47, 6)):      # 길게 댄 쇠살
                h = np.linspace(.26, .95, 14); w = np.arange(-2, 3); idx = (int(c * K) + w) % K; r = tight(h)[:, idx] + .0030 + .0014 * (1 - (w / 2.) ** 2)[None]; r[0] -= .0018; r[-1] -= .0018; P = wr + ax * (h[:, None, None] * L) + D[idx][None] * r[..., None]; low = wr + ax * (h[:, None, None] * L) + D[idx][None] * (r - .0030)[..., None]; add("steel__splint", sheet(np.concatenate([low[:, :1], P, low[:, -1:]], 1), False))
                for y in (.30, .60, .91): j = int(c * K) % K; block(wr + ax * y * L + D[j] * (np.interp(y, st, rad[:, j]) + .0065 + .0030 * ease(y, .3, 1.) + .0046), D[j], ax, (.0024, .0024, .0022), "steel__buckle")
            for h in (.36, .80): band(h, .014, lambda s: tight(s) + .0050, "leather__belt"); buckle(h, lambda s: tight(s) + .0062, 2 * np.pi * .52)
            back = Y; side = norm(np.cross(fwd, back))
            for i, (a, wide, long) in enumerate(((.012, .034, .034), (.036, .037, .034), (.060, .038, .034))):     # 손등의 쇠판 석 장
                u, w = np.meshgrid(np.linspace(-1, 1, 15), np.linspace(-.5, .5, 7)); P = []
                for uu, ww in zip(u.ravel(), w.ravel()):
                    o = wr + np.array([0, 0, -1.]) * (a + ww * long) + side * uu * wide; hit = tree.ray_cast(Vector(o + back * .09), Vector(-back), .16); P.append(np.array(hit[0]) if hit[0] is not None else np.full(3, np.nan))
                P = np.array(P).reshape(7, 15, 3); H = (P - wr) @ back; H = np.where(np.isfinite(H), H, np.nan); mid = np.nanmedian(H[:, 5:10]); flat = mid - .010 * np.linspace(-1, 1, 15) ** 2; H = np.fmax(np.nan_to_num(H, nan=-1), flat[None]) ; H = np.minimum(H, mid + .004) + .0046 - .0012 * i + .0022 * w; base_p = wr + np.array([0, 0, -1.]) * (a + w * long)[..., None] + side * (u * wide)[..., None]; base_p = base_p - ((base_p - wr) @ back)[..., None] * back; P = base_p + back * H[..., None]; low = P - back * .0022; ringed = np.concatenate([low[:, :1], P, low[:, -1:]], 1); ringed = np.concatenate([np.concatenate([low[:1, :1], low[:1], low[:1, -1:]], 1), ringed, np.concatenate([low[-1:, :1], low[-1:], low[-1:, -1:]], 1)]); add("steel__hand", sheet(ringed, False))
                for uu in (1, 13): block(P[3, uu], back, fwd, (.0022, .0022, .0022), "steel__buckle")
            s = np.linspace(.88, 1.80, 48); r = base(s) + .0145 + .022 * ease(s, .92, 1.25)[:, None] + .0052 * folds(s, .8, 9) * ease(s, .90, 1.05)[:, None]; r[0] -= .006; add("steel__mail", sheet(ring(s, r)))
        out[kind] = parts
    for kind, parts in out.items():
        root = bpy.data.objects.new(f"{pose}_{kind}", None); bpy.context.scene.collection.objects.link(root); joined = {}
        for name, some in parts.items():
            off, V, F, U = 0, [], [], []
            for a, b, c in some: V.append(a); F.append(b + off); U.append(c); off += len(a)
            joined[name] = (np.concatenate(V), np.concatenate(F), np.concatenate(U))
        allv, allf, off = [v], [tuple(map(int, x)) for x in q], len(v)
        for a, b, _ in joined.values(): allv.append(a); allf += [tuple(dict.fromkeys(x)) for x in (b + off).tolist()]; off += len(a)
        allf = [x for x in allf if len(x) > 2]; shade = BVHTree.FromPolygons([Vector(a) for a in np.concatenate(allv)], allf)
        for name, (p, f, uv) in joined.items():
            n = np.zeros_like(p); z = np.cross(p[f[:, 2]] - p[f[:, 0]], p[f[:, 3]] - p[f[:, 1]]); [np.add.at(n, f[:, k], z) for k in range(4)]; n = norm(n)
            c = wr + np.outer((p - wr) @ ax, ax)
            if name.split("__")[1] in ("bracer", "padded", "mail", "belt", "plate", "splint", "glove") and (n * (p - c)).sum() < 0 or name == "steel__hand" and (n @ Y).sum() < 0: f, uv, n = f[:, ::-1], uv[:, ::-1], -n
            ao = np.array([1 - np.mean([shade.ray_cast(Vector(a + b * .0012), Vector(e), .06)[0] is not None for e in ICO[ICO @ b > .05]]) if b @ b > .5 else .6 for a, b in zip(p, n)])
            keep = [list(dict.fromkeys(range(4))) if len(set(x)) == 4 else [i for i in range(4) if x[i] not in x[:i]] for x in f.tolist()]; good = [i for i, k in enumerate(keep) if len(k) > 2]
            me = bpy.data.meshes.new(f"{pose}_{kind}__{name}"); me.from_pydata(np.stack([p[:, 0], -p[:, 2], p[:, 1]], -1).tolist(), [], [[int(f[i][k]) for k in keep[i]] for i in good]); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.uv_layers.new(name="uv").data.foreach_set("uv", np.concatenate([uv[i][keep[i]] for i in good]).astype(np.float32).ravel()); me.set_sharp_from_angle(angle=np.radians(50))
            me.color_attributes.new("Color", "FLOAT_COLOR", "POINT").data.foreach_set("color", np.c_[ao, 0 * ao, 0 * ao, np.ones(len(p))].astype(np.float32).ravel()); me.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name)); ob = bpy.data.objects.new(me.name, me); bpy.context.scene.collection.objects.link(ob); ob.parent = root; print(ob.name, len(p), "ao %.2f" % ao.mean())


for pose in ("grip", "hold", "cup", "claw", "draw"): dress(sys.argv[1], pose)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_animations=False)
