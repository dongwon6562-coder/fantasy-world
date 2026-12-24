"""스캔한 나무(수백만 폴리곤)를 휴대폰용으로 줄인다.

줄기와 굵은 가지는 폴리곤을 줄이고, 잎은 진짜 잎 무더기를 찍은 카드로 바꾼다.
결과: OUT/tree_cards.png(색과 투명도), OUT/tree_cards_n.png(법선), OUT/<나무>.npz
"""
import os
import sys

import bpy
import numpy as np
from scipy.cluster.vq import kmeans2
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

PH = os.environ.get("PH_DIR", "/root/ph")
OUT = os.environ.get("OUT_DIR", "/root/build") + "/foliage"
CARD = 512


def arrays(me):
    me.calc_loop_triangles()
    n = len(me.loop_triangles)
    tri, loops, mat = np.empty(n * 3, int), np.empty(n * 3, int), np.empty(n, int)
    me.loop_triangles.foreach_get("vertices", tri)
    me.loop_triangles.foreach_get("loops", loops)
    me.loop_triangles.foreach_get("material_index", mat)
    v = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", v)
    uv = np.empty(len(me.loops) * 2)
    me.uv_layers[0].uv.foreach_get("vector", uv)
    return v.reshape(-1, 3), tri.reshape(-1, 3), loops.reshape(-1, 3), mat, uv.reshape(-1, 2)


def mesh_from(v, tri, uv, name):
    me = bpy.data.meshes.new(name)
    me.from_pydata(v.tolist(), [], tri.tolist())
    layer = me.uv_layers.new(name="UVMap")
    layer.uv.foreach_set("vector", uv.reshape(-1, 2).ravel())
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def emission(name, image=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out, em = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeEmission")
    nt.links.new(em.outputs[0], out.inputs[0])
    if image:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(image)
        nt.links.new(t.outputs[0], em.inputs[0])
    else:   # 카메라가 -Y를 보므로 법선을 (x, z, -y)로 바꿔 저장한다
        g, s, c = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeSeparateXYZ"), nt.nodes.new("ShaderNodeCombineXYZ")
        nt.links.new(g.outputs["Normal"], s.inputs[0])
        for axis, slot, k in ((0, 0, .5), (2, 1, .5), (1, 2, -.5)):
            a = nt.nodes.new("ShaderNodeMath")
            a.operation = "MULTIPLY_ADD"
            a.inputs[1].default_value, a.inputs[2].default_value = k, .5
            nt.links.new(s.outputs[axis], a.inputs[0])
            nt.links.new(a.outputs[0], c.inputs[slot])
        nt.links.new(c.outputs[0], em.inputs[0])
    return m


def split(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f"{PH}/mod/{name}/{name}.gltf")
    me = next(o for o in bpy.data.objects if o.type == "MESH").data
    v, tri, loops, mat, uv = arrays(me)
    names = [m.name for m in me.materials]
    leaf = np.isin(mat, [i for i, n in enumerate(names) if "leaves" in n])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return names, v, tri, loops, mat, uv, leaf


def main(name, clusters, wood_tris, cards, suffix=""):
    names, v, tri, loops, mat, uv, leaf = split(name)
    lt = tri[leaf]
    n = len(v)
    _, lab = connected_components(coo_matrix((np.ones(len(lt) * 2), (np.r_[lt[:, 0], lt[:, 1]], np.r_[lt[:, 1], lt[:, 2]])), (n, n)), False)
    cen = v[lt].mean(1)
    area = np.linalg.norm(np.cross(v[lt[:, 1]] - v[lt[:, 0]], v[lt[:, 2]] - v[lt[:, 0]]), axis=1)
    ids, inv = np.unique(lab[lt[:, 0]], return_inverse=True)
    size = np.bincount(inv)
    c = np.stack([np.bincount(inv, cen[:, k]) / size for k in range(3)], 1)
    print(name, names, "leaf tris", len(lt), "islands", len(ids), "leaf area", round(area.sum() / 2, 1), flush=True)
    rng = np.random.default_rng(1)
    k, which = kmeans2(c, c[rng.choice(len(c), clusters, replace=False)], iter=12, minit="matrix")
    cnt = np.bincount(which, minlength=clusters)
    rad = np.sqrt(np.bincount(which, ((c - k[which]) ** 2).sum(1), clusters) / np.maximum(cnt, 1))
    good = cnt > 3
    print("cluster radius", np.percentile(rad[good], [10, 50, 90]))

    sc = bpy.context.scene
    if cards:
        half = .17
        out = np.zeros((CARD * 2, CARD * 2, 4), np.float32)
        nor = np.zeros_like(out)
        density = np.array([(np.abs(c - p).max(1) < half * .8).sum() for p in k])
        picks = rng.permutation(np.argsort(-density)[: max(12, clusters // 6)])[:4]
        sc.render.engine = "CYCLES"
        sc.cycles.samples = 24
        sc.render.film_transparent = True
        sc.render.resolution_x = sc.render.resolution_y = CARD
        sc.view_settings.view_transform = "Raw"
        sc.render.image_settings.file_format = "OPEN_EXR"
        sc.render.image_settings.color_depth = "32"
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        cam.data.type, cam.data.ortho_scale = "ORTHO", half * 2
        sc.collection.objects.link(cam)
        sc.camera = cam
        for q, p in enumerate(picks):
            d = c - k[p]
            r = np.linalg.norm(d * [1, 1.2, 1], axis=1) + rng.normal(0, .03, len(d))
            keep_i = (r < half * .95) & (rng.random(len(d)) < .5)   # 틈으로 하늘이 보이게 솎는다
            sel = keep_i[inv]
            t = lt[sel]
            used, ri = np.unique(t, return_inverse=True)
            ob = mesh_from(v[used] - k[p], ri.reshape(-1, 3), uv[loops[leaf][sel]], "leaf")
            wood = ~leaf & (np.abs(v[tri].mean(1) - k[p]).max(1) < half * .7)
            objs = [ob]
            if wood.any():
                used, ri = np.unique(tri[wood], return_inverse=True)
                objs.append(mesh_from(v[used] - k[p], ri.reshape(-1, 3), uv[loops[wood]], "wood"))
            tex = f"{PH}/mod/{name}/textures/{name}"
            cam.location, cam.rotation_euler = (0, -3, 0), (np.pi / 2, 0, 0)
            for pas, buf in (("c", out), ("n", nor)):
                for o, im in zip(objs, ("leaves_diff", "branches_diff" if "island" in name else "branch_diff")):
                    o.data.materials.clear()
                    path = f"{tex}_{im}_1k.jpg"
                    o.data.materials.append(emission("m", path if pas == "c" else None))
                sc.render.filepath = f"/tmp/card_{pas}.exr"
                bpy.ops.render.render(write_still=True)
                im = bpy.data.images.load(sc.render.filepath)
                a = np.empty(CARD * CARD * 4, np.float32)
                im.pixels.foreach_get(a)
                bpy.data.images.remove(im)
                y, x = (q // 2) * CARD, (q % 2) * CARD
                buf[y:y + CARD, x:x + CARD] = a.reshape(CARD, CARD, 4)[::-1]
            for o in objs:
                bpy.data.objects.remove(o)
        np.savez_compressed(f"{OUT}/cards_{name}.npz", color=out, normal=nor)

    wt, wl, wm = tri[~leaf], loops[~leaf], mat[~leaf]
    res = {}
    for m in np.unique(wm):
        s = wm == m
        used, ri = np.unique(wt[s], return_inverse=True)
        ob = mesh_from(v[used], ri.reshape(-1, 3), uv[wl[s]], "wood")
        budget = wood_tris * (.6 if "branch" not in names[m] else .4)
        md = ob.modifiers.new("d", "DECIMATE")
        md.ratio = min(1, budget / s.sum())
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        a, t, l, _, u = arrays(ev)
        res[f"wood{m}_v"], res[f"wood{m}_t"], res[f"wood{m}_uv"] = a, t, u[l]
        print("  ", names[m], s.sum(), "->", len(t))
        bpy.data.objects.remove(ob)
    np.savez_compressed(f"{OUT}/{name}{suffix}.npz", centers=k[good], radius=rad[good], count=cnt[good],
                        names=np.array(names), leaf_mean=c.mean(0), **res)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    extra = sys.argv[4] if len(sys.argv) > 4 else ""
    main(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), extra == "cards", "_low" if extra == "low" else "")
