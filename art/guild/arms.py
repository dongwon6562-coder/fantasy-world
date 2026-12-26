"""칼과 방패, 고블린의 몽둥이와 식칼을 만든다.

/root/bv/bin/python art/guild/arms.py   -> game/guild/models/arms.glb
손에 쥐는 자리가 원점이고 앞(+z)으로 뻗는다. 칼날의 날은 아래(-y)를 본다. 방패는 앞면이 +z다.
정점 색: R 가림, G 녹슨 정도, B 닳아서 반들거리는 정도.
재질 이름: iron 쇠, wood 나무, leather 가죽.
"""
import os
import bpy
import numpy as np
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/guild/models/arms.glb")
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = np.random.default_rng(5)
fbm = lambda p, s, o=4: np.array([noise.fractal(Vector(q) * s, .8, 2.1, o) for q in p])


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


def put(thing, stuff, part, rust=0., worn=0., sharp=40):
    v, f, uv = part; q = v[f]; q = q - v.mean(0)
    if (np.einsum("ij,ij->i", q[:, 0], np.cross(q[:, 1], q[:, 2])) + np.einsum("ij,ij->i", q[:, 0], np.cross(q[:, 2], q[:, 3]))).sum() < 0: f, uv = f[:, ::-1], uv[:, ::-1]   # 안팎이 뒤집혔으면 바로잡는다
    THINGS.setdefault(thing, []).append([stuff, *(v, f, uv), rust, worn, sharp])


def wrap(z0, z1, r, turns, squash=1.):
    """가죽끈을 감은 손잡이."""
    z = np.linspace(z0, z1, turns * 6 + 1); k = (np.arange(len(z)) % 6) / 6
    def lean(P):
        a = np.arctan2(P[..., 1], P[..., 0]) / (2 * np.pi); t = (P[..., 2] - z0) / (z1 - z0) * turns + a; w = t % 1
        fat = 1 + .10 * np.minimum(1, 6 * np.minimum(w, 1 - w)); P[..., 0] *= fat; P[..., 1] *= fat; return P
    return stick(z, np.full(len(z), r), 24, squash, lean, (8., 8.))


# 몽둥이: 옹이 진 나무뿌리에 못을 박았다
z = np.linspace(-.10, .43, 54); r = .0145 + .029 * np.clip((z - .10) / .28, 0, 1) ** 1.3; r *= 1 - .75 * np.clip((z - .39) / .04, 0, 1) ** 2.5; r[:3] *= (.6, .9, 1.)
def gnarl(P):
    q = P.reshape(-1, 3); k = np.clip((q[:, 2] - .04) / .2, 0, 1); c = np.stack([.016 * np.sin(q[:, 2] * 9 + .4) * k, .012 * np.sin(q[:, 2] * 13) * k, 0 * k], 1)
    d = q * [1, 1, 0]; o = 1 + (.20 * fbm(q, 16) + .07 * fbm(q * [3, 3, .6], 60)) * np.clip(k * 1.3, .15, 1)
    for a, y in ((.6, .24), (2.9, .31), (4.4, .37), (5.5, .20), (1.7, .39)): o += .55 * np.exp(-(((q[:, 2] - y) / .022) ** 2 + ((np.arctan2(q[:, 1], q[:, 0]) - a + np.pi) % (2 * np.pi) - np.pi) ** 2 / .16))
    return (d * o[:, None] + c + q * [0, 0, 1]).reshape(P.shape)
put("club", "wood", stick(z, r, 28, 1., gnarl, (5., 4.)), sharp=70)
put("club", "leather", wrap(-.055, .055, .0165, 7))
body = THINGS["club"][0]; tree = BVHTree.FromPolygons([Vector(a) for a in body[1]], [tuple(dict.fromkeys(f)) for f in body[2].tolist()])
for a, y in ((.1, .30), (1.2, .26), (2.2, .35), (3.3, .28), (4.0, .345), (5.0, .29), (5.9, .37), (.75, .385), (2.7, .395)):
    d = Vector((np.cos(a), np.sin(a), .12)).normalized(); hit = tree.ray_cast(Vector((0, 0, y)) + d * .2, -d)[0]
    q, f, u = stick([-.010, .012, .027, .034], [.0030, .0027, .0021, .0003], 6); put("club", "iron", (spin(q, d, hit), f, u), rust=.85, sharp=50)
# 트롤의 몽둥이: 뿌리째 뽑은 나무
z = np.linspace(-.42, 1.62, 90); r = .062 + .050 * np.clip((z - .1) / 1.2, 0, 1) ** 1.2 + .055 * np.exp(-((z - 1.42) / .17) ** 2); r *= 1 - .8 * np.clip((z - 1.50) / .12, 0, 1) ** 2; r[:3] *= (.75, .93, 1.)
def trunk(P):
    q = P.reshape(-1, 3); k = np.clip((q[:, 2] - .1) / .7, 0, 1); a = np.arctan2(q[:, 1], q[:, 0]); o = 1 + (.12 * fbm(q, 4) + .07 * fbm(q * [3, 3, .5], 14)) * np.clip(k + .35, 0, 1)
    for t, y, w in ((.5, .72, .05), (2.6, .95, .06), (4.3, .60, .05), (5.3, 1.18, .07), (1.6, 1.30, .06), (3.5, 1.40, .07), (.2, 1.46, .06), (4.9, 1.50, .06)): o += .62 * np.exp(-((q[:, 2] - y) / w) ** 2 - ((a - t + np.pi) % (2 * np.pi) - np.pi) ** 2 / .14)
    return (q * [1, 1, 0] * o[:, None] + np.stack([.045 * np.sin(q[:, 2] * 2.6) * k, .035 * np.sin(q[:, 2] * 3.7 + 1) * k, q[:, 2]], 1)).reshape(P.shape)
put("log", "wood", stick(z, r, 40, 1., trunk, (1.6, 1.3)), sharp=70)
for a, y, long, w in ((.5, .72, .16, .022), (2.6, .95, .22, .026), (5.3, 1.18, .19, .028), (1.6, 1.30, .26, .030), (3.5, 1.40, .24, .032), (.2, 1.46, .28, .030), (4.9, 1.50, .23, .028), (2.4, 1.52, .20, .026)):
    t = np.linspace(0, 1, 9); v, f, u = stick(long * t, w * (1 - t) ** .8 + .004, 9, 1., None, (4., 3.)); v[:, 0] += .05 * (v[:, 2] / long) ** 2 * np.sin(y * 9); d = np.array([np.cos(a), np.sin(a), .55]); put("log", "wood", (spin(v, d / np.linalg.norm(d), (np.cos(a) * .10, np.sin(a) * .10, y - .02)), f, u), sharp=70)
# 식칼: 이가 빠지고 녹슨 넓적한 날
z = np.linspace(.055, .345, 60); t = (z - z[0]) / (z[-1] - z[0]); edge = -.030 - .034 * t ** .7; edge += .016 * np.clip((t - .93) / .07, 0, 1) ** 2
for c, w, h in ((.21, .018, .010), (.38, .010, .006), (.55, .026, .013), (.72, .009, .007), (.86, .014, .008)): edge += h * np.maximum(0, 1 - np.abs(t - c) / w)
back = .017 + .004 * np.sin(t * 9) - .014 * np.clip((t - .80) / .2, 0, 1) ** 1.6
v, f, uv = plate(np.c_[z, back, edge, np.full(60, .0026)], lambda t: np.where(t < .62, 1, 1 - (t - .62) / .38 * .94)); v[:, 0] += .0014 * fbm(v, 9) + .006 * np.sin(v[:, 2] * 7)
put("cleaver", "iron", (v, f, uv), rust=.72, sharp=35)
put("cleaver", "wood", stick(np.linspace(-.075, .062, 14), [.010, .0155, .0165, .0160, .0150, .0142, .0138, .0138, .0142, .0150, .0155, .0155, .0150, .0120], 16, .8, None, (7., 5.)))
put("cleaver", "leather", wrap(-.040, .040, .0162, 6, .84))
# 칼: 곧은 양날. 가운데에 홈이 있다
z = np.r_[np.linspace(.052, .72, 40), np.linspace(.735, .815, 12)]; half = .0235 - .0055 * np.clip((z - .05) / .67, 0, 1); half *= np.sqrt(np.clip(1 - ((z - .70) / .1165).clip(0) ** 1.7, .0004, 1))
v, f, uv = plate(np.c_[z, half, -half, .0032 - .0012 * (z - .05) / .76], lambda t: np.minimum(1, (1 - np.abs(2 * t - 1)) * 1.55 + .03) - .42 * np.exp(-((t - .5) / .11) ** 4), 17)
fade = np.clip((v[:, 2] - .50) / .1, 0, 1); y = np.abs(v[:, 1]); wide = np.interp(v[:, 2], z, half); v[:, 0] = np.sign(v[:, 0]) * np.maximum(np.abs(v[:, 0]), fade * np.interp(v[:, 2], z, .0032 - .0012 * (z - .05) / .76) * np.clip(1.25 - y / np.maximum(wide, 1e-4), .03, 1))
put("sword", "iron", (v, f, uv), rust=.06, worn=.8, sharp=28)
q, f, u = stick([-.088, -.080, -.045, 0, .045, .080, .088], [.004, .0085, .0068, .0085, .0068, .0085, .004], 14); q = spin(q, (0, 1, 0), (0, 0, .050)); q[:, 2] += 5.5 * (np.abs(q[:, 1]) ** 2) * 1.2; put("sword", "iron", (q, f, u), rust=.16, worn=.5)
put("sword", "leather", wrap(-.052, .046, .0135, 11, .82))
a = np.linspace(0, np.pi, 13); q, f, u = stick(-.071 - .021 * np.cos(a), .003 + .018 * np.sin(a), 20, .66); put("sword", "iron", (q, f, u), rust=.14, worn=.6)
# 방패: 널빤지 여섯 장, 쇠테와 가운데 쇠 혹
R = .285; dome = lambda x, y: -.055 * (x * x + y * y) / R ** 2
edges = np.linspace(-R, R, 7)
for i in range(6):
    x = np.linspace(edges[i] + .0009, edges[i + 1] - .0009, 7); tone = rng.uniform(-.0025, .0025); rows_f, rows_b = [], []
    for s in np.linspace(-1, 1, 25):
        yy = s * np.sqrt(np.maximum(R ** 2 - x ** 2, 1e-6)); lip = .0022 * np.maximum(0, 1 - np.minimum(x - x[0], x[-1] - x) / .004)
        rows_f.append(np.c_[x, yy, dome(x, yy) + .008 + tone * .4 - lip]); rows_b.append(np.c_[x, yy, dome(x, yy) - .004 + tone * .3 + lip])
    P = np.concatenate([np.array(rows_f), np.array(rows_b)[:, ::-1]], 1); n = P.shape[1]; U = np.concatenate([P[..., 0], P[:, :1, 0]], 1) * 3.2 + i * .37, np.concatenate([P[..., 1], P[:, :1, 1]], 1) * 3.2 + i * .61
    v, f, uv = grid(P, np.stack(U, -1), True); v[:, 2] += .0010 * fbm(v * [4, 1, 1], 14); put("shield", "wood", (v, f[:, ::-1], uv[:, ::-1]), worn=.15, sharp=45)
a = np.linspace(0, 2 * np.pi, 73); prof = np.array([(R - .016, .0105), (R - .004, .0115), (R + .005, .006), (R + .0055, -.004), (R - .003, -.0085), (R - .013, -.0065)])
P = np.array([[(np.cos(b) * p, np.sin(b) * p, dome(p, 0) + h + .0011 * np.sin(b * 11 + 1) * np.sin(b * 5)) for p, h in prof] for b in a]); U = np.stack([np.repeat((a * R * 6)[:, None], 7, 1), np.repeat(np.linspace(0, .3, 7)[None], 73, 0)], -1)
v, f, uv = grid(P, U, True); put("shield", "iron", (v, f, uv), rust=.30, worn=.4, sharp=40)
s = np.linspace(0, 1, 14); prof = [(.078 - .010 * k / 3, .0045 + .0015 * k) for k in range(4)] + [(.062 * np.cos(q), .008 + .046 * np.sin(q)) for q in np.linspace(.10, np.pi / 2 - .02, 11)]
b = np.linspace(0, 2 * np.pi, 33)[:-1]; P = np.array([[(np.cos(q) * p, np.sin(q) * p, h + .006) for q in b] for p, h in prof]); U = np.stack([np.repeat(np.linspace(0, 2, 33)[None], len(prof), 0), np.repeat(np.linspace(0, .7, len(prof))[:, None], 33, 1)], -1)
put("shield", "iron", grid(P, U, True), rust=.22, worn=.6, sharp=40)
for ring, many, up in ((.071, 6, .013), (R - .008, 14, .0115)):
    for k in range(many):
        q = (k + .5) * 2 * np.pi / many; m = np.linspace(0, np.pi / 2, 5); v, f, u = stick(.0045 * np.sin(m) * .8, .0055 * np.cos(m) + .0002, 8); v += [np.cos(q) * ring, np.sin(q) * ring, dome(ring, 0) + up]; put("shield", "iron", (v, f, u), rust=.35, worn=.6)
for y in (-.15, .15):   # 뒤에서 널을 잡아 주는 나무 살
    w = np.sqrt(R ** 2 - y ** 2) - .02; x = np.linspace(-w, w, 21); sec = np.array([(-.016, 0), (-.013, -.010), (.013, -.010), (.016, 0)]); P = np.array([[(p, y + c, dome(p, y) - .0055 + h) for c, h in sec] for p in x]); U = np.stack([np.repeat((np.linspace(0, .15, 5))[None], 21, 0), np.repeat(x[:, None] * 3, 5, 1)], -1); v, f, uv = grid(P, U, True); put("shield", "wood", (v, f, uv), sharp=40)
z = np.linspace(-.125, .125, 41)   # 가죽을 감은 손잡이. 양 끝이 널까지 휘어 붙는다
def bow(P): P[..., 0] *= 1 + .9 * np.clip((np.abs(P[..., 2]) - .085) / .04, 0, 1); return P
v, f, uv = stick(z, .0128 + .001 * np.cos(z * 60), 16, .86, bow, (8., 8.)); v = v[:, [0, 2, 1]] * [1, 1, -1]; v[:, 2] += -.046 + .042 * np.clip((np.abs(v[:, 1]) - .075) / .05, 0, 1) ** 1.6; put("shield", "leather", (v, f, uv), sharp=60)
for y in (-.112, .112):   # 손잡이를 널에 박은 쇠판
    x = np.linspace(-.026, .026, 9); sec = np.array([(-.016, .002), (-.012, -.018), (.012, -.018), (.016, .002)]); P = np.array([[(p, y + c, -.006 + h * np.sqrt(max(1 - (p / .027) ** 4, .02))) for c, h in sec] for p in x]); U = np.stack([np.repeat(np.linspace(0, .2, 5)[None], 9, 0), np.repeat(x[:, None] * 4, 5, 1)], -1); put("shield", "iron", grid(P, U, True), rust=.3, worn=.4, sharp=35)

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
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_normals=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_materials="EXPORT")
