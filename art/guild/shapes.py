"""칼과 방패를 만드는 데 같이 쓰는 모양들. arms.py와 gear.py가 불러 쓴다."""
import bpy
import numpy as np
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

bpy.ops.wm.read_factory_settings(use_empty=True)
rng = np.random.default_rng(5)
fbm = lambda p, s, o=4: np.array([noise.fractal(Vector(q) * s, .8, 2.1, o) for q in p])
norm = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
bump = lambda x, c, w: np.exp(-((x - c) / w) ** 2)
ease = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))


def grid(P, U, wrap):
    """줄지어 놓인 고리(k, n, 3)를 이은 면."""
    k, n = P.shape[:2]; a = np.arange(n if wrap else n - 1); b = (a + 1) % n
    f = np.concatenate([np.stack([i * n + a, i * n + b, i * n + n + b, i * n + n + a], 1) for i in range(k - 1)])
    j = np.arange(len(a)); uv = np.concatenate([np.stack([U[i, j], U[i, j + 1], U[i + 1, j + 1], U[i + 1, j]], 1) for i in range(k - 1)])
    return P.reshape(-1, 3), f, uv


def stick(z, r, n=20, squash=1., wob=None, scale=(6., 3.)):
    """z를 따라 굵기 r인 막대. 양 끝을 막는다."""
    z, r = np.asarray(z, float), np.asarray(r, float); a = np.arange(n) * 2 * np.pi / n
    P = np.stack([np.cos(a)[None] * r[:, None], np.sin(a)[None] * r[:, None] * squash, np.repeat(z[:, None], n, 1)], -1)
    if wob is not None: P = wob(P)
    u = np.linspace(0, 1, n + 1); U = np.stack([np.repeat(u[None] * 2 * np.pi * r.max() * scale[0], len(z), 0), np.repeat(z[:, None] * scale[1], n + 1, 1)], -1)
    v, f, uv = grid(P, U, True); caps = []
    for ring, at in ((np.arange(n)[::-1], P[0].mean(0)), (np.arange(n) + (len(z) - 1) * n, P[-1].mean(0))):
        c = len(v); v = np.r_[v, at[None]]; g = np.stack([ring, np.roll(ring, -1), np.full(n, c), np.full(n, c)], 1); f = np.r_[f, g]; uv = np.r_[uv, (v[g][..., :2] * scale[0])]
    return v, f, uv


def plate(line, depth, n=9, scale=8.):
    """납작한 날. line은 z마다 [z, 등의 y, 날의 y, 등의 두께 절반], depth(t)는 등에서 날까지의 두께 모양."""
    rows = []
    for z, back, edge, thick in line:
        t = np.linspace(0, 1, n); y = back + (edge - back) * t; x = thick * depth(t)
        rows.append(np.r_[np.c_[x, y, np.full(n, z)], np.c_[-x, y, np.full(n, z)][::-1]])
    P = np.array(rows); m = P.shape[1]; around = np.concatenate([np.linspace(0, 1, n), np.linspace(1, 0, n), [0]])
    U = np.stack([around[None] * (P[:, :1, 1] - P[:, n - 1:n, 1]) * scale, np.repeat(P[:, :1, 2], m + 1, 1) * scale], -1)
    v, f, uv = grid(P, U, True)
    for k in (0, len(P) - 1):
        q = np.arange(n - 1); s = k * m; cap = np.stack([s + q, s + q + 1, s + m - 2 - q, s + m - 1 - q], 1); cap = cap if k == 0 else cap[:, ::-1]; f = np.r_[f, cap]; uv = np.r_[uv, v[cap][..., :2] * scale]
    return v, f, uv


def spin(q, axis, at=(0, 0, 0)):
    """z를 따라 만든 것을 axis 쪽으로 눕혀 at에 놓는다."""
    m = np.array(Vector((0, 0, 1)).rotation_difference(Vector(axis)).to_matrix()); return q @ m.T + np.asarray(at)


THINGS = {}


def put(thing, stuff, part, rust=0., worn=0., sharp=40, sheet=False):      # sheet: 한 겹짜리 면은 준 방향 그대로 둔다
    v, f, uv = part; q = v[f]; q = q - v.mean(0)
    if (np.einsum("ij,ij->i", q[:, 0], np.cross(q[:, 1], q[:, 2])) + np.einsum("ij,ij->i", q[:, 0], np.cross(q[:, 2], q[:, 3]))).sum() < 0 and not sheet: f, uv = f[:, ::-1], uv[:, ::-1]   # 안팎이 뒤집혔으면 바로잡는다
    THINGS.setdefault(thing, []).append([stuff, *(v, f, uv), rust, worn, sharp])


def wrap(z0, z1, r, turns, squash=1.):
    """가죽끈을 감은 손잡이."""
    z = np.linspace(z0, z1, turns * 6 + 1); k = (np.arange(len(z)) % 6) / 6
    def lean(P):
        a = np.arctan2(P[..., 1], P[..., 0]) / (2 * np.pi); t = (P[..., 2] - z0) / (z1 - z0) * turns + a; w = t % 1
        fat = 1 + .10 * np.minimum(1, 6 * np.minimum(w, 1 - w)); P[..., 0] *= fat; P[..., 1] *= fat; return P
    return stick(z, np.full(len(z), r), 24, squash, lean, (8., 8.))


def tube(line, r, n=12, squash=1., up=(1., 0, 0), scale=(6., 6.), shape=None):
    """휜 줄을 따라가는 막대. r은 굵기, squash는 up 쪽의 납작함."""
    line = np.asarray(line, float); r = np.broadcast_to(np.asarray(r, float), len(line)); t = norm(np.gradient(line, axis=0)); u = np.asarray(up, float); u = norm(u - t * (t @ u)[:, None]); w = np.cross(t, u)
    a = np.arange(n) * 2 * np.pi / n; k = np.ones(n) if shape is None else shape(a)
    P = line[:, None] + (u[:, None] * (np.cos(a) * k)[None, :, None] * squash + w[:, None] * (np.sin(a) * k)[None, :, None]) * r[:, None, None]
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]; U = np.stack([np.repeat(np.linspace(0, 1, n + 1)[None] * 2 * np.pi * r.max() * scale[0], len(line), 0), np.repeat(s[:, None] * scale[1], n + 1, 1)], -1)
    v, f, uv = grid(P, U, True)
    for ring, at in ((np.arange(n)[::-1], P[0].mean(0)), (np.arange(n) + (len(line) - 1) * n, P[-1].mean(0))):
        c = len(v); v = np.r_[v, at[None]]; g = np.stack([ring, np.roll(ring, -1), np.full(n, c), np.full(n, c)], 1); f = np.r_[f, g]; uv = np.r_[uv, v[g][..., 1:] * scale[0]]
    return v, f, uv


def turned(prof, n=20, at=(0, 0, 0), axis=(0, 0, 1), scale=5.):
    """돌려 깎은 것. prof는 [반지름, 높이]."""
    p = np.asarray(prof, float); v, f, uv = stick(p[:, 1], np.maximum(p[:, 0], 2e-4), n, 1., None, (scale, scale)); return spin(v, axis, at), f, uv


def rivet(thing, at, axis, r=.005, stuff="iron", **kw):
    m = np.linspace(0, np.pi / 2, 5); put(thing, stuff, turned(np.c_[r * np.cos(m) + .0002, r * .75 * np.sin(m)], 8, at, axis), sharp=70, **kw)


def export(out):
    """THINGS에 모은 것을 물건마다, 재질마다 나누어 가림을 재고 내보낸다."""
    rng = np.random.default_rng(0); i = np.arange(40) + .5; ph = np.arccos(np.sqrt(1 - i / 40)); th = np.pi * (1 + 5 ** .5) * i; H = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1)
    for thing, parts in THINGS.items():
        off, V, F = 0, [], []
        for p in parts: V.append(p[1]); F += [tuple(dict.fromkeys(x)) for x in (p[2] + off).tolist()]; off += len(p[1])
        bvh = BVHTree.FromPolygons([Vector(a) for a in np.concatenate(V)], F); root = bpy.data.objects.new(thing, None); bpy.context.scene.collection.objects.link(root)
        for stuff in dict.fromkeys(p[0] for p in parts):
            mine = [p for p in parts if p[0] == stuff]; off = 0; V, F, UV, C, corner = [], [], [], [], []
            for _, v, f, uv, rust, worn, sharp in mine:
                keep = [[j for j in range(4) if x[j] not in x[:j]] for x in f.tolist()]
                F += [[x[j] + off for j in k] for x, k in zip(f.tolist(), keep)]; UV += [uv[a][k] for a, k in enumerate(keep)]; V.append(v); C.append(np.c_[np.full(len(v), rust), np.full(len(v), worn)]); off += len(v)
            V, C = np.concatenate(V), np.concatenate(C); me = bpy.data.meshes.new(f"{thing}__{stuff}"); me.from_pydata([(a, -c, b) for a, b, c in V.tolist()], [], F); me.update()
            me.uv_layers.new(name="uv").data.foreach_set("uv", np.concatenate(UV).astype(np.float32).ravel()); no = np.array([tuple(q.normal) for q in me.vertices]); no = np.stack([no[:, 0], no[:, 2], -no[:, 1]], 1); ao = np.ones(len(V))
            for a in range(len(V)):
                N = no[a]; T = np.cross(N, [0, 0, 1.] if abs(N[2]) < .9 else [1., 0, 0]); T /= np.linalg.norm(T) + 1e-9; D = H @ np.stack([T, np.cross(N, T), N]); ao[a] = 1 - np.mean([bvh.ray_cast(Vector(V[a] + N * .0012), Vector(q), .09)[0] is not None for q in D])
            ca = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); ca.data.foreach_set("color", np.c_[ao, C, np.ones(len(V))].astype(np.float32).ravel())
            me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.set_sharp_from_angle(angle=np.radians(mine[0][6]))
            me.materials.append(bpy.data.materials.get(stuff) or bpy.data.materials.new(stuff)); ob = bpy.data.objects.new(f"{thing}__{stuff}", me); bpy.context.scene.collection.objects.link(ob); ob.parent = root; print(ob.name, len(V), len(F))
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_normals=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_materials="EXPORT")
