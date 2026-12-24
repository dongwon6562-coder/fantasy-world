"""시골 둥근 빵. 껍질 그림을 굽고, 한 입씩 베어 문 모형을 만든다.

/root/bv/bin/python bread.py <bread.glb> <텍스처 폴더>
모형: loaf_0(온전함), loaf_1, loaf_2(베어 문 것). 재질: crust, crumb. 반지름 6.5cm.
"""
import sys
import bpy
import bmesh
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates, zoom
from scipy.spatial import cKDTree

OUT, TEX = sys.argv[1:3]
R, H, N = .065, .058, 1024
rng = np.random.default_rng(8)
G = [rng.standard_normal((48,) * 3) for _ in range(5)]


def noise(p, f, k=0):
    q = (p * f) % 48; return map_coordinates(G[k], q.T, order=1, mode="grid-wrap")


def fbm(p, f, k=0, o=4):
    return sum(noise(p, f * 2 ** i, (k + i) % 5) / 2 ** i for i in range(o))


def shape(d):
    """단위 방향 d에서 빵 겉면의 자리, 칼집의 깊이, 칼집 옆 부푼 정도."""
    flat = np.where(d[:, 1] < 0, .50, 1.0); p = d * np.stack([np.full(len(d), R), H * flat, np.full(len(d), R)], -1)
    lump = fbm(d + 3, 1.6, 0, 3) * .022 + fbm(d + 9, 5.0, 1, 3) * .008
    top = np.clip(d[:, 1] * 1.5 - .15, 0, 1)
    # 십자 칼집: 구우면서 벌어져 속이 드러나고 한쪽 가장자리가 들린다
    wob = fbm(d + 5, 3.0, 2, 3) * .030; a, b = d[:, 0] * .92 + d[:, 2] * .39 + wob, -d[:, 0] * .39 + d[:, 2] * .92 + wob * .8
    cut, lip = np.zeros(len(d)), np.zeros(len(d))
    for s, along in ((a, b), (b, a)):
        w = .115 * np.clip(1 - (np.abs(along) / .80) ** 2, 0, 1) ** .6 + 1e-3; x = s / w
        cut = np.maximum(cut, np.clip(1.25 - np.abs(x), 0, 1) ** .7 * (np.abs(along) < .80)); lip = np.maximum(lip, np.exp(-((np.abs(x) - 1.45) / .33) ** 2) * (.6 + .4 * np.sign(x)) * (np.abs(along) < .78))
    cut *= top; lip *= top
    rough = fbm(d + 1, 17.0, 3, 3)
    h = 1 + lump - cut * (.085 + .012 * rough) + lip * .040 * (1 + .3 * rough)
    p = p * h[:, None]; low = -.30 * H; p[:, 1] = np.where(p[:, 1] < low, low + (p[:, 1] - low) * .12, p[:, 1]); return p, cut, lip, rough   # 바닥은 화덕에 닿아 평평하다


# 껍질 그림: 위에서 내려다본 원에 겉면을 모두 편다
yy, xx = np.mgrid[0:N, 0:N]; u, v = (xx + .5) / N * 2 - 1, (yy + .5) / N * 2 - 1; r = np.minimum(np.hypot(u, v) / .97, 1); cy = 1 - 2 * r * r; s = np.sqrt(np.clip(1 - cy * cy, 0, 1)); q = np.maximum(np.hypot(u, v), 1e-6)
d = np.stack([u / q * s, cy, v / q * s], -1).reshape(-1, 3); p, cut, lip, rough = shape(d)
fine, mid, big = fbm(d + 2, 46, 0, 3), fbm(d + 7, 11, 1, 4), fbm(d + 4, 2.4, 2, 3)
mix = lambda a, b, t: a + (np.array(b) - a) * np.clip(t, 0, 1)[:, None]
srgb = lambda *c: (np.array(c) / 255) ** 2.2
bake = np.clip(.52 + big * .15 + mid * .10 + lip * .55 + (1 - np.abs(d[:, 1])) * -.10 + np.clip(d[:, 1], 0, 1) * .12, 0, 1)
c = mix(np.tile(srgb(214, 158, 88), (N * N, 1)), srgb(146, 78, 31), bake * 1.7); c = mix(c, srgb(84, 40, 17), (bake - .56) * 2.6); c = mix(c, srgb(46, 24, 13), (lip * bake + mid * .12 - .55) * 1.6)
c = mix(c, srgb(230, 190, 128), cut * 1.25 - .15 + mid * .10); c = mix(c, srgb(190, 128, 66), cut * np.clip(mid * .6 + rough * .35, 0, 1))
ring = .5 + .5 * np.sin(np.arccos(np.clip(d[:, 1], -1, 1)) * 26 + mid * .8)   # 발효 바구니가 남긴 밀가루 고리
flour = np.clip((ring - .35) * 1.3 + mid * .38 + fine * .22 - .25, 0, 1) * (1 - np.clip(cut * 1.6, 0, 1)) * (1 - .6 * lip) * np.clip(d[:, 1] * 3 + .2, 0, 1)
c = mix(c, srgb(236, 222, 200), flour * .66); c *= (1 + fine * .055)[:, None]
blister = np.clip(fine * .5 + mid * .3 - .55, 0, 1)
hgt = (np.linalg.norm(p, axis=1) * 1000 + fine * .10 + mid * .16 + blister * .35 + cut * fine * .35).reshape(N, N)
img = np.clip(c, 0, 1).reshape(N, N, 3) ** (1 / 2.2); Image.fromarray((img * 255).astype(np.uint8)).save(f"{TEX}/crust.webp", quality=92)
hp = hgt - gaussian_filter(hgt, 14); g = np.gradient(gaussian_filter(hp, .7)); k = N / (np.pi * R * 1000) * .75; n = np.stack([-g[1] * k, g[0] * k, np.ones_like(hp)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)).save(f"{TEX}/crust_normal.webp", quality=92)

# 속살: 크고 작은 기포가 섞인 이어 붙는 그림
M = 512; yy, xx = np.mgrid[0:M, 0:M]; hole = np.zeros((M, M))
for cnt, rad in ((60, 17), (260, 8), (1300, 3.6)):
    c0 = rng.random((cnt, 2)) * M; dd, i = cKDTree(c0, boxsize=M).query(np.stack([yy.ravel(), xx.ravel()], -1).astype(float)); rr = rad * rng.uniform(.45, 1.25, cnt)[i]; hole = np.maximum(hole, np.clip(1.15 - dd / rr, 0, 1).reshape(M, M) ** .6)
soft = gaussian_filter(rng.standard_normal((M, M)), 1.1, mode="wrap"); soft /= soft.std(); wide = gaussian_filter(rng.standard_normal((M, M)), 22, mode="wrap"); wide /= wide.std()
c = srgb(214, 186, 140) * (1 + .05 * soft + .06 * wide)[..., None]; c = c + (srgb(138, 94, 52) - c) * (hole ** 1.3 * .72)[..., None]
Image.fromarray((np.clip(c, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).save(f"{TEX}/crumb.webp", quality=92)
g = np.gradient(gaussian_filter(-hole * 3.4 + soft * .16, .8, mode="wrap")); n = np.stack([-g[1] * 1.6, g[0] * 1.6, np.ones((M, M))], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)).save(f"{TEX}/crumb_normal.webp", quality=92)

# 모형
bpy.ops.wm.read_factory_settings(use_empty=True)
crust, crumb = bpy.data.materials.new("crust"), bpy.data.materials.new("crumb")
bpy.ops.mesh.primitive_ico_sphere_add(calc_uvs=False, subdivisions=4, radius=1); base = bpy.context.object; base.data.materials.append(crust); base.data.materials.append(crumb)
me = base.data; x = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", x); d = x.reshape(-1, 3); d /= np.linalg.norm(d, axis=1, keepdims=True); d = d[:, [0, 2, 1]] * [1, 1, -1]   # y가 위
p, *_ = shape(d); lift = -p[:, 1].min(); me.vertices.foreach_set("co", np.stack([p[:, 0], -p[:, 2], p[:, 1] + lift], -1).ravel())
rad = np.sqrt(np.clip((1 - d[:, 1]) / 2, 0, 1)) * .97; q = np.maximum(np.hypot(d[:, 0], d[:, 2]), 1e-6); uv = np.stack([.5 + d[:, 0] / q * rad / 2, .5 - d[:, 2] / q * rad / 2], -1)
idx = np.empty(len(me.loops), int); me.loops.foreach_get("vertex_index", idx); lay = me.uv_layers.new(name="uv"); lay.data.foreach_set("uv", uv[idx].ravel()); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.update()
base.name = "loaf_0"


def bite(src, name, balls):
    o = src.copy(); o.data = src.data.copy(); o.name = name; bpy.context.scene.collection.objects.link(o)
    for i, (at, size) in enumerate(balls):
        bpy.ops.mesh.primitive_ico_sphere_add(calc_uvs=False, subdivisions=4, radius=size, location=at); b = bpy.context.object; b.data.materials.append(crumb)
        w = np.empty(len(b.data.vertices) * 3); b.data.vertices.foreach_get("co", w); w = w.reshape(-1, 3); w *= (1 + fbm(w / size + 2 + i, 2.6, 1, 3) * .045 + fbm(w / size + 6, 9, 3, 2) * .022)[:, None]; b.data.vertices.foreach_set("co", w.ravel()); b.data.polygons.foreach_set("use_smooth", [True] * len(b.data.polygons))
        bpy.context.view_layer.objects.active = o; m = o.modifiers.new("b", "BOOLEAN"); m.operation = "DIFFERENCE"; m.solver = "EXACT"; m.material_mode = "TRANSFER"; m.object = b; bpy.ops.object.modifier_apply(modifier="b"); bpy.data.objects.remove(b)
    # 속살은 상자 모양으로 편 UV
    bm = bmesh.new(); bm.from_mesh(o.data); L = bm.loops.layers.uv.active; k = [m.name.split(".")[0] for m in o.data.materials].index("crumb")
    for f in bm.faces:
        if f.material_index == k:
            a = max(range(3), key=lambda t: abs(f.normal[t])); s = [t for t in range(3) if t != a]
            for l in f.loops: l[L].uv = (l.vert.co[s[0]] / .07, l.vert.co[s[1]] / .07)
    bm.to_mesh(o.data); bm.free(); print(name, len(o.data.polygons), [m.name for m in o.data.materials]); return o


# 게임에서 얼굴 쪽은 +z(여기서는 -y)
one = bite(base, "loaf_1", [((.012, -.066, .046), .025), ((-.020, -.060, .048), .024), ((-.004, -.062, .062), .024)])
bite(one, "loaf_2", [((.040, -.030, .046), .030), ((.006, -.036, .044), .031), ((-.032, -.030, .046), .029), ((.020, -.020, .066), .026)])
# 술통 위에 덮은 천: 윗면을 덮고 가장자리로 늘어진다
RT, HALF, K = .333, .47, 121; g = np.linspace(-HALF, HALF, K); X, Z = np.meshgrid(g, g); r = np.hypot(X, Z); a = np.arctan2(Z, X); over = np.clip(r - RT, 0, None)
fold = np.sin(a * 11 + 1.2 * np.sin(a * 2)) * .6 + np.sin(a * 17 + 2) * .4; q = np.where(over > 0, RT + .010 * np.clip(over / .02, 0, 1) + over * .22 + .014 * np.clip(over / .10, 0, 1.3) * (1 + fold), r); k = q / np.maximum(r, 1e-6)
P = np.stack([X * k, -Z * k, -over + .0025 * fbm(np.stack([X, 0 * X, Z], -1).reshape(-1, 3) + 5, 14, 2, 3).reshape(K, K)], -1).reshape(-1, 3); idx = np.arange(K * K).reshape(K, K); F = np.stack([idx[:-1, :-1], idx[1:, :-1], idx[1:, 1:], idx[:-1, 1:]], -1).reshape(-1, 4)
me = bpy.data.meshes.new("cloth__table"); me.from_pydata(P.tolist(), [], F.tolist()); me.polygons.foreach_set("use_smooth", [True] * len(F)); me.uv_layers.new(name="uv").data.foreach_set("uv", np.stack([X, Z], -1).reshape(-1, 2)[F].ravel()); me.materials.append(bpy.data.materials.new("cloth"))
ao = (1 - .55 * np.exp(-(r / .19) ** 6)) * np.where(over > 0, .72 + .28 * np.clip(.5 + .5 * fold, 0, 1), 1); me.color_attributes.new("Color", "FLOAT_COLOR", "POINT").data.foreach_set("color", np.stack([ao, 0 * ao, 0 * ao, 0 * ao + 1], -1).astype(np.float32).ravel())
o = bpy.data.objects.new("cloth__table", me); bpy.context.scene.collection.objects.link(o); print("cloth normal z", np.mean([f.normal.z for f in me.polygons]))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_materials="EXPORT", export_animations=False)
