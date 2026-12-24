"""이웃 여인의 팔에 거는 바구니. Poly Haven의 바구니를 줄이고, 꼬아 만든 손잡이와 안에 깐 아마포를 더한다.

/root/bv/bin/python basket.py <작업 폴더> <wicker_basket_01.gltf>
"""
import sys
import bpy
import numpy as np

B, SRC = sys.argv[1:3]
d, rig = np.load(f"{B}/body.npz"), np.load(f"{B}/rig.npz")
J = {str(n): p for n, p in zip(d["joints"], rig["posed_joints"])}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
o = next(x for x in bpy.data.objects if x.type == "MESH")
m = o.modifiers.new("d", "DECIMATE"); m.ratio = .38
me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); me.calc_loop_triangles()
v = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", v); v = v.reshape(-1, 3)
f = np.array([t.vertices[:] for t in me.loop_triangles]); uv = np.array([[me.uv_layers[0].uv[i].vector[:] for i in t.loops] for t in me.loop_triangles])
K = .76
v = v * K; top = v[:, 2].max()
parts = [(np.c_[f, f[:, 2]], np.concatenate([uv, uv[:, 2:]], 1), v)]
# 손잡이: 가는 가지 셋을 꼬아 짧은 쪽을 가로지른다
rim = v[(v[:, 2] > top - .012)]; half, rise = np.abs(rim[np.abs(rim[:, 0]) < .03][:, 1]).max() - .004, .175
patch = uv.reshape(-1, 2)[np.argmax(v[f.ravel(), 2])]
n, k = 54, 7; t = np.linspace(-.14, 1.14, n); a = np.pi * np.clip(t, 0, 1)
path = np.stack([0 * t, -half * np.cos(a), top + rise * np.sin(a) ** .8 - np.maximum(-t, 0) * .45 - np.maximum(t - 1, 0) * .45], -1)
tan = np.gradient(path, axis=0); tan /= np.linalg.norm(tan, axis=1, keepdims=True); X = np.tile([1., 0, 0], (n, 1)); Y = np.cross(tan, X)
for s in range(3):
    w = t * 34 + s * 2 * np.pi / 3; c = path + (X * np.cos(w)[:, None] + Y * np.sin(w)[:, None]) * .0052; e = np.linspace(0, 2 * np.pi, k, endpoint=False)
    p = c[:, None] + (X[:, None] * np.cos(e)[None, :, None] + Y[:, None] * np.sin(e)[None, :, None]) * .0050; i = np.arange(n * k).reshape(n, k); j = np.roll(i, -1, 1)
    F = np.stack([i[:-1], j[:-1], j[1:], i[1:]], -1).reshape(-1, 4); q = patch + np.stack([(F % k) * .0012, (F // k) * .0009], -1); parts.append((F, q, p.reshape(-1, 3)))
# 안에 깐 아마포: 가운데가 살짝 솟고 가장자리는 테두리에 걸친다
rng = np.random.default_rng(4); g = 40; x, y = np.meshgrid(np.linspace(-1, 1, g), np.linspace(-1, 1, g)); hx, hy = np.abs(v[:, 0]).max() - .010, half - .004
r = np.maximum(np.abs(x), np.abs(y)); fold = sum(rng.uniform(.4, 1) * np.sin(x * rng.uniform(-9, 9) + y * rng.uniform(-9, 9) + rng.uniform(0, 6)) for _ in range(7)) / 4
z = top - .040 + .016 * (1 - r ** 2) + fold * .011 * (1 - r ** 8) + .026 * np.clip((r - .80) / .20, 0, 1) ** 1.5
c = np.stack([x * hx * (1 - .10 * np.abs(y) ** 6), y * hy * (1 - .10 * np.abs(x) ** 6), z], -1); i = np.arange(g * g).reshape(g, g); LF = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
cloth = (LF, np.stack([x * hx, y * hy], -1).reshape(-1, 2)[LF], c.reshape(-1, 3))

# 팔뚝 위에 손잡이를 얹고, 엉덩이에 기대어 바깥으로 기운다
e, h = J["left_elbow"], J["left_hand"]; ax = (h - e) / np.linalg.norm(h - e); hold = e + (h - e) * .42 + [0, .040, 0]
fw = np.array([ax[0], 0, ax[2]]); fw /= np.linalg.norm(fw); sd = np.cross([0, 1., 0], fw); tilt = np.radians(15)
S, U = sd * np.cos(tilt) + np.array([0, np.sin(tilt), 0]), -sd * np.sin(tilt) + np.array([0, np.cos(tilt), 0])   # 바구니의 옆과 위
put = lambda p: hold + np.outer(p[:, 0], fw) + np.outer(p[:, 1], S) + np.outer(p[:, 2] - (top + rise), U)


def save(name, chunks):
    V, F, UV, off = [], [], [], 0
    for f, u, p in chunks:
        V.append(put(p)); F.append(f + off); UV.append(u); off += len(p)
    V, F, UV = np.concatenate(V), np.concatenate(F), np.concatenate(UV)
    np.savez(f"{B}/part_{name}.npz", v=V, f=F[:, ::-1] if np.linalg.det(np.stack([fw, S, U])) < 0 else F, uv=UV[:, ::-1] if np.linalg.det(np.stack([fw, S, U])) < 0 else UV); print(name, len(V), "verts", len(F), "faces", V.min(0).round(3), V.max(0).round(3))


save("wicker__basket", parts); save("cloth__liner", [cloth])
