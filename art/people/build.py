"""빵집 주인의 부품을 모아 GLB로 내보낸다.

/root/bv/bin/python build.py <작업 폴더> <출력.glb> [표정]
정점 색: R 가림(AO), G 얇은 정도(귀, 콧방울), B 자유.
"""
import glob
import os
import sys
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

B, OUT = sys.argv[1], sys.argv[2]
FACE = sys.argv[3] if len(sys.argv) > 3 else "smile"
d = np.load(f"{B}/body.npz")
v, r, quads, uv, tile = d["v_" + FACE].astype(float), d["rest"].astype(float), d["quads"], d["uv"].astype(float), d["tile"]
g = lambda n: d["g_" + n] > .5
parts = []  # (이름, 정점, 면, 모서리별 UV, 정점 법선 또는 None, 정점 색 G/B)


def compact(name, faces, fuv, extra=None):
    u, inv = np.unique(faces, return_inverse=True)
    parts.append([name, v[u], inv.reshape(faces.shape), fuv, None, extra[u] if extra is not None else np.zeros((len(u), 2))])


def quad(u):  # 1001 타일의 1/4칸을 0..1로 편다
    return lambda a: (a - np.array(u)) * 2


skin = tile == 1001
hc = uv.mean(1)
thin = np.zeros((len(v), 2)); thin[g("ears"), 0] = 1
nose = r[g("nose_region")]; tip = nose[np.argmax(nose[:, 2])]
wing = np.exp(-(((np.abs(r[:, 0]) - .017) / .008) ** 2 + ((r[:, 1] - tip[1] + .006) / .01) ** 2)) * g("nose_region"); thin[:, 0] = np.maximum(thin[:, 0], wing * .22)
chest = v[quads][:, :, 1].mean(1)
rc = r[quads].mean(1); J = np.load(f"{B}/joints.npy"); JN = [str(n) for n in d["joints"]]
head = skin & (hc[:, 0] < .5) & (hc[:, 1] > .5) & (rc[:, 1] > J[JN.index("neck")][1] - .085) & (np.abs(rc[:, 0]) < np.where(rc[:, 1] < J[JN.index("neck")][1] + .02, .092, .135))   # 옷 속은 뺀다
socket = (g("mouth_sock")[quads]).all(1)
compact("skin_head", quads[head & ~socket], quad((0, .5))(uv[head & ~socket]), thin)
arms = skin & (hc[:, 0] > .5) & (hc[:, 1] > .5)
for sd, sg in (("left", 1), ("right", -1)):
    e, h = J[JN.index(sd + "_elbow")], J[JN.index(sd + "_hand")]; ax = (h - e) / np.linalg.norm(h - e)
    arms &= ~((rc[:, 0] * sg > 0) & ((rc - e) @ ax < .01))
compact("skin_arms", quads[arms], quad((.5, .5))(uv[arms]), thin)
# 눈: 눈알 중심에서 본 방향을 그대로 UV로 쓴다
for side in ("left", "right"):
    e = g(side + "_eye"); ins, ext = e & g("eye_interiors"), e & g("eye_exteriors")
    scl = r[ins & g("scleras")] if (ins & g("scleras")).any() else r[ins]
    A = np.c_[2 * scl, np.ones(len(scl))]; s = np.linalg.lstsq(A, (scl ** 2).sum(1), rcond=None)[0]
    c, R = s[:3], np.sqrt(s[3] + s[:3] @ s[:3])
    iris = r[ins & g("irises")]; ax = iris.mean(0) - c; ax /= np.linalg.norm(ax)
    rad = np.linalg.norm((iris - c) - np.outer((iris - c) @ ax, ax), axis=1).max()
    X = np.cross([0, 1, 0], ax); X /= np.linalg.norm(X); Y = np.cross(ax, X)
    print(side, "eye centre", c.round(4), "R", R.round(5), "iris", rad.round(5), "axis", ax.round(3))
    front = (r - c) @ ax > -.2 * R
    for nm, sel in (("eye", ins), ("cornea", ext)):
        q = quads[(sel & front)[quads].all(1)]
        p = r[q] - c
        compact(f"{nm}__{side}", q, np.stack([(p @ X) / R, (p @ Y) / R], -1) * .5 + .5)
for f in sorted(glob.glob(f"{B}/part_*.npz")):   # 옷과 털
    z = np.load(f, allow_pickle=True)
    parts.append([os.path.basename(f)[5:-4], z["v"], z["f"], z["uv"], z["n"] if "n" in z else None, z["c"] if "c" in z else np.zeros((len(z["v"]), 2))])

# 가림: 반구로 쏜 빛줄기 가운데 막히지 않은 비율
solid = [p for p in parts if not p[0].startswith(("hair", "cornea", "lash"))]
off, VV, FF = 0, [], []
for p in solid:
    VV.append(p[1]); FF.append(p[2] + off); off += len(p[1])
VV = np.concatenate(VV)
bvh = BVHTree.FromPolygons([Vector(a) for a in VV], [tuple(dict.fromkeys(f)) for a in FF for f in a.tolist()])
rng = np.random.default_rng(0); k = 28
i = np.arange(k) + .5; ph = np.arccos(np.sqrt(1 - i / k)); th = np.pi * (1 + 5 ** .5) * i
H = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1)


def normals(p, f):
    n = np.zeros_like(p)
    if f.shape[1] == 4:
        a = np.cross(p[f[:, 2]] - p[f[:, 0]], p[f[:, 3]] - p[f[:, 1]])
    else:
        a = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    for j in range(f.shape[1]):
        np.add.at(n, f[:, j], a)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


bpy.ops.wm.read_factory_settings(use_empty=True)
for name, p, f, fuv, n, c in parts:
    nn = normals(p, f) if n is None else n
    ao = np.ones(len(p))
    if not name.startswith(("cornea",)):
        step = max(1, len(p) // 30000)
        for a in range(0, len(p)):
            N = nn[a]; T = np.cross(N, [0, 0, 1.] if abs(N[2]) < .9 else [1., 0, 0]); T /= np.linalg.norm(T); BB = np.cross(N, T)
            D = H @ np.stack([T, BB, N]); o = Vector(p[a] + N * .0015); hit = 0
            for q in D:
                h = bvh.ray_cast(o, Vector(q), .35)
                if h[0] is not None:
                    hit += 1 - (h[3] / .35) ** .5 * .6
            ao[a] = 1 - hit / k
    me = bpy.data.meshes.new(name)
    P = np.stack([p[:, 0], -p[:, 2], p[:, 1]], -1)
    me.from_pydata(P.tolist(), [], [list(dict.fromkeys(x)) for x in f.tolist()])
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    keep = np.concatenate([np.arange(f.shape[1]) if len(set(x)) == f.shape[1] else [j for j in range(f.shape[1]) if x[j] not in x[:j]] for x in f.tolist()]).astype(int)
    rowi = np.concatenate([[j] * len(set(x)) for j, x in enumerate(f.tolist())])
    me.uv_layers.new(name="uv").data.foreach_set("uv", fuv[rowi, keep].ravel())
    ca = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", np.c_[ao, c, np.ones(len(p))].astype(np.float32).ravel())
    me.normals_split_custom_set_from_vertices(np.stack([nn[:, 0], -nn[:, 2], nn[:, 1]], -1).tolist())
    m = bpy.data.materials.get(name.split("__")[0]) or bpy.data.materials.new(name.split("__")[0]); me.materials.append(m)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, me))
    print(name, len(p), len(f), "ao", ao.mean().round(2))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_normals=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_materials="EXPORT", export_animations=False)
