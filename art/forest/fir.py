"""스캔한 전나무(수백만 폴리곤)에서 가지를 찍어 휴대폰용 카드로 만든다.

bv python fir.py cards        가지 네 개를 위와 옆에서 찍은 그림: OUT/fir_cards.npz
bv python fir.py far           먼 나무 세 그루를 통째로 찍은 그림: OUT/fir_far.npz
bv python fir.py trunks       줄기 밑동을 줄인다: OUT/fir_trunk_<a|b><0|1>.npz
"""
import json
import os
import sys

import numpy as np

PH = os.environ.get("PH_DIR", "/root/ph")
OUT = os.environ.get("OUT_DIR", "/root/build") + "/forest"
NAME = "fir_tree_01"
LONG, WIDE = 3.0, 1.5                 # 카드 한 장이 담는 가지의 길이와 폭(미터)
W, H = 1024, 512


def gltf(want):
    j = json.load(open(f"{PH}/mod/{NAME}/{NAME}.gltf"))
    data = np.memmap(f"{PH}/mod/{NAME}/{NAME}.bin", np.uint8, "r")

    def read(i):
        a = j["accessors"][i]
        view = j["bufferViews"][a["bufferView"]]
        t = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a["componentType"]]
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        o = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        n = a["count"] * k * np.dtype(t).itemsize
        return np.frombuffer(data[o:o + n].tobytes(), t).reshape(-1, k)

    out = {}
    for node in j["nodes"]:
        if "mesh" in node:
            for p in j["meshes"][node["mesh"]]["primitives"]:
                if "TEXCOORD_0" not in p["attributes"]:
                    continue
                key = (node["name"].split("_")[3], j["materials"][p["material"]]["name"].replace(NAME + "_", ""))
                if key not in want:
                    continue
                v = read(p["attributes"]["POSITION"])[:, [0, 2, 1]] * [1, -1, 1]     # z가 위
                out[key] = v, read(p["indices"]).reshape(-1, 3).astype(int), read(p["attributes"]["TEXCOORD_0"]) * [1, -1] + [0, 1]
    return out


def studio(w, h, scale):
    """하얀 하늘 밑에서 정면으로 찍는 사진관. 잎 사이의 그늘이 그림에 함께 담긴다."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 48
    sc.cycles.diffuse_bounces = 2
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.view_settings.view_transform = "Raw"
    sc.render.image_settings.file_format = "OPEN_EXR"
    sc.render.image_settings.color_depth = "32"
    sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale, cam.data.clip_end = "ORTHO", scale, 100
    sc.collection.objects.link(cam)
    sc.camera = cam
    return sc, cam


def material(image, normal=False):
    import bpy
    m = bpy.data.materials.new("m")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    if not normal:
        tex, skin = nt.nodes.new("ShaderNodeTexImage"), nt.nodes.new("ShaderNodeBsdfDiffuse")
        tex.image = bpy.data.images.load(image, check_existing=True)
        nt.links.new(tex.outputs[0], skin.inputs[0])
    else:                                   # 카메라에서 본 법선
        skin = nt.nodes.new("ShaderNodeEmission")
        g, tr, a = (nt.nodes.new("ShaderNode" + k) for k in ("NewGeometry", "VectorTransform", "VectorMath"))
        tr.vector_type, tr.convert_from, tr.convert_to = "NORMAL", "WORLD", "CAMERA"
        nt.links.new(g.outputs["Normal"], tr.inputs[0])
        a.operation = "MULTIPLY_ADD"
        a.inputs[1].default_value, a.inputs[2].default_value = (.5, .5, -.5), (.5, .5, .5)
        nt.links.new(tr.outputs[0], a.inputs[0])
        nt.links.new(a.outputs[0], skin.inputs[0])
    nt.links.new(skin.outputs[0], out.inputs[0])
    return m


def model(v, t, uv):
    import bpy
    me = bpy.data.meshes.new("b")
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", np.asarray(v, np.float32).ravel())
    n = len(t)
    me.loops.add(n * 3)
    me.loops.foreach_set("vertex_index", t.ravel().astype(np.int32))
    me.polygons.add(n)
    me.polygons.foreach_set("loop_start", np.arange(n, dtype=np.int32) * 3)
    me.uv_layers.new(name="UVMap").uv.foreach_set("vector", uv[t.ravel()].astype(np.float32).ravel())
    me.update()
    ob = bpy.data.objects.new("b", me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def shoot(sc, w, h):
    import bpy
    sc.render.filepath = f"/tmp/fir_{os.getpid()}.exr"
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(sc.render.filepath)
    px = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(px)
    bpy.data.images.remove(im)
    return px.reshape(h, w, 4)


def far():
    import bpy
    from mathutils import Matrix, Vector
    w, h, tall = 512, 1024, 20.0
    out = np.zeros((h, w * 3, 4), np.float16)
    for i, k in enumerate("abc"):
        sc, cam = studio(w, h, tall)
        sc.cycles.samples = 24
        got = gltf([(k, m) for m in ("twig", "bark", "dead_branches", "trunk_" + k)])
        for (_, m), (v, t, uv) in got.items():
            print(k, m, len(t), flush=True)
            ob = model(v, t, uv)
            ob.data.materials.append(material(f"{PH}/mod/{NAME}/textures/{NAME}_{m.replace("dead_branches", "bark")}_diff_1k.jpg"))
        cam.matrix_world = Matrix.Translation(Vector((0, -40, tall / 2 - .1))) @ Matrix.Rotation(np.pi / 2, 4, "X")
        out[:, i * w:(i + 1) * w] = shoot(sc, w, h)[::-1]
    np.savez_compressed(f"{OUT}/fir_far.npz", color=out)


def cards():
    import bpy
    from mathutils import Matrix, Vector
    parts = gltf([("a", "twig"), ("a", "bark")])
    v, t, uv = parts[("a", "twig")]
    bv, bt, buv = parts[("a", "bark")]
    c = v[t[::40, 0]]            # 자리를 고르는 데는 일부면 충분하다
    r, az, z = np.hypot(c[:, 0], c[:, 1]), np.arctan2(c[:, 1], c[:, 0]), c[:, 2]
    # 가지가 또렷하게 뻗은 자리를 고른다: 긴 가지 둘, 중간 하나, 짧은 우듬지 가지 하나
    picks = []
    for low, high, reach in ((3.5, 8.0, 2.9), (3.5, 8.0, 2.9), (8.0, 12.0, 2.1), (12.5, 16.0, 1.3)):
        best = None
        for h in np.arange(low, high, .25):
            for a in np.arange(-np.pi, np.pi, .2):
                s = (np.abs(z - h - .0 * r) < .55) & (np.abs((az - a + np.pi) % (2 * np.pi) - np.pi) < .24)
                far = (s & (r > reach * .75) & (r < reach * 1.1)).sum()
                if (best is None or far > best[0]) and all(abs(h - p[1]) > .8 or abs(a - p[2]) > .5 for p in picks):
                    best = far, h, a, reach
        picks.append(best)
        print("branch", best, flush=True)
    sc, cam = studio(W, H, LONG)

    tex = f"{PH}/mod/{NAME}/textures/{NAME}"
    sheet = {k: np.zeros((H * 4, W * 2, 4), np.float32) for k in "cn"}
    for row, (_, h, a, reach) in enumerate(picks):
        rot = np.array([[np.cos(a), np.sin(a), 0], [-np.sin(a), np.cos(a), 0], [0, 0, 1]])
        obs = []
        for (vv, tt, uu), im in (((v, t, uv), "twig"), ((bv, bt, buv), "bark")):
            m = vv[tt[:, 0]]
            rr, aa = np.hypot(m[:, 0], m[:, 1]), np.arctan2(m[:, 1], m[:, 0])
            wide = np.clip(.62 / np.maximum(rr, .3), .1, .75)         # 줄기 가까이는 넓게, 끝은 좁게
            s = (np.abs(m[:, 2] - h) < .5) & (np.abs((aa - a + np.pi) % (2 * np.pi) - np.pi) < wide) & (rr > .12)
            tri = tt[s]
            used, ri = np.unique(tri, return_inverse=True)
            p = (vv[used] - [0, 0, h]) @ rot.T
            ob = model(p, ri.reshape(-1, 3), uu[used])
            obs.append((ob, im))
            print(row, im, len(tri), flush=True)
        for col, turn in enumerate((Matrix.Identity(3), Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))))):    # 위에서, 옆에서
            cam.matrix_world = Matrix.Translation(turn @ Vector((LONG / 2, 0, 6))) @ turn.to_4x4()
            for kind in "cn":
                for ob, im in obs:
                    ob.data.materials.clear()
                    ob.data.materials.append(material(f"{tex}_{im}_diff_1k.jpg", kind == "n"))
                sc.cycles.samples = 48 if kind == "c" else 16
                sheet[kind][(3 - row) * H:(4 - row) * H, col * W:(col + 1) * W] = shoot(sc, W, H)
        for ob, _ in obs:
            bpy.data.objects.remove(ob)
    np.savez_compressed(f"{OUT}/fir_cards.npz", color=sheet["c"][::-1].astype(np.float16), normal=sheet["n"][::-1].astype(np.float16), reach=[p[3] for p in picks])


def trunks():
    import bpy
    parts = gltf([("a", "trunk_a"), ("b", "trunk_b")])
    for k in "ab":
        v, t, uv = parts[(k, "trunk_" + k)]
        bpy.ops.wm.read_factory_settings(use_empty=True)
        me = bpy.data.meshes.new("t")
        me.from_pydata(v.tolist(), [], t.tolist())
        layer = me.uv_layers.new(name="UVMap")
        layer.uv.foreach_set("vector", uv[t.ravel()].astype(np.float32).ravel())
        ob = bpy.data.objects.new("t", me)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        for i, ratio in enumerate((1400, 260)):
            m = ob.modifiers.new("d", "DECIMATE")
            m.ratio = ratio / len(t)
            ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
            ev.calc_loop_triangles()
            n = len(ev.loop_triangles)
            co, tri, lp, u = np.empty(len(ev.vertices) * 3, np.float32), np.empty(n * 3, np.int32), np.empty(n * 3, np.int32), np.empty(len(ev.loops) * 2, np.float32)
            ev.vertices.foreach_get("co", co)
            ev.loop_triangles.foreach_get("vertices", tri)
            ev.loop_triangles.foreach_get("loops", lp)
            ev.uv_layers[0].uv.foreach_get("vector", u)
            no = np.empty(len(ev.vertices) * 3, np.float32)
            ev.vertices.foreach_get("normal", no)
            np.savez(f"{OUT}/fir_trunk_{k}{i}.npz", v=co.reshape(-1, 3), t=tri.reshape(-1, 3), uv=u.reshape(-1, 2)[lp].reshape(-1, 3, 2), n=no.reshape(-1, 3))
            print(k, i, n, co.reshape(-1, 3).min(0).round(2), co.reshape(-1, 3).max(0).round(2))
            ob.modifiers.clear()


if __name__ == "__main__":
    {"cards": cards, "far": far, "trunks": trunks}[sys.argv[1]]()
