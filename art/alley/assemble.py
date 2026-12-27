"""조각을 모아 라이트맵을 굽고 Godot용 glb로 내보낸다.

사용: python assemble.py models | geometry | bake <sky|sun|lamp|daysky|daysun> <크기> <샘플>
"""
import os
import sys

import bpy
import numpy as np

import inn
import layout
import nature
from geo import PH
from layout import ARCH_Y, HALF, HOUSE_Y, Y0, Y1, center, ground
from tree import arrays

OUT = os.environ.get("OUT_DIR", "/root/build")
GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/alley")
PLACES = {"alley": (OUT, GAME), "square": (OUT + "/square", GAME + "/../square"), "lower": (OUT + "/lower", GAME + "/../lower"),
          "city": (OUT + "/city", GAME + "/../city")}      # 구운 빛을 두는 곳과 게임의 폴더
LM = 2048
SUN_AZ, SUN_EL = 24.0, 12.5   # 골목 방향에서 오른쪽으로 잰 각도, 고도
DAY_AZ, DAY_EL = 114.0, 48.0  # 한낮의 해

PLANTS = {   # 이름: (모형, 물체 이름, 목표 삼각형 수)
    "g_tiny": ("grass_medium_01", "tiny_a", 50), "g_small": ("grass_medium_01", "small_b", 150),
    "g_mid": ("grass_medium_01", "mid_b", 230), "g_tall": ("grass_medium_01", "tall_b", 200),
    "b_a": ("grass_bermuda_01", "medium_e", 48), "b_b": ("grass_bermuda_01", "medium_f", 60),
    "fern_a": ("fern_02", "fern_02_b", 2400), "fern_b": ("fern_02", "fern_02_a", 800),
    "celandine_a": ("celandine_01", "_a_", 330), "celandine_b": ("celandine_01", "_b_", 330),
    "dandelion": ("dandelion_01", "_c_", 1500), "nettle": ("nettle_plant", "tall_b", 1200),
    "weed": ("weed_plant_02", "_b_", 900), "peri": ("periwinkle_plant", "_05_", 900),
}
PROPS = {"wine_barrel_01": 5000, "wooden_crate_01": 4500, "wooden_bucket_01": 3500, "wooden_lantern_01": 6000,
         "wicker_basket_01": 7000, "planter_box_01": 4000, "wooden_stool_01": 3000}


def decimated(ob, target):
    n = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if n > target * 1.1:
        md = ob.modifiers.new("d", "DECIMATE")
        md.ratio = target / n
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me = ev.to_mesh()
    v, t, l, m, uv = arrays(me)
    nor = np.empty(len(me.loops) * 3)
    me.corner_normals.foreach_get("vector", nor)
    M = np.array(ob.matrix_world)
    v = v @ M[:3, :3].T + M[:3, 3]
    v2, t2, uv2 = nature.split_corners(v, t, uv[l])
    return v2, t2, uv2, m


def models():
    os.makedirs(OUT, exist_ok=True)
    save, done = {}, {}
    for key, (model, part, target) in PLANTS.items():
        done.setdefault(model, []).append((key, part, target))
    for model, items in done.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=f"{PH}/mod/{model}/{model}.gltf")
        for key, part, target in items:
            ob = next(o for o in bpy.data.objects if o.type == "MESH" and part in o.name)
            v, t, uv, _ = decimated(ob, target)
            v = v - [*((v[:, :2].min(0) + v[:, :2].max(0)) / 2 if len(v) > 40 else v[0, :2]), 0]
            save[key + "_v"], save[key + "_t"], save[key + "_uv"] = v, t, uv
            print(key, len(t))
    for model, target in PROPS.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=f"{PH}/mod/{model}/{model}.gltf")
        V, T, UV, G, off = [], [], [], [], 0
        obs = [o for o in bpy.data.objects if o.type == "MESH"]
        total = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in obs)
        for ob in obs:
            glass = [i for i, m in enumerate(ob.data.materials) if "glass" in m.name]
            v, t, uv, m = decimated(ob, max(60, target * sum(len(p.vertices) - 2 for p in ob.data.polygons) / total))
            V.append(v), T.append(t + off), UV.append(uv), G.append(np.isin(m, glass))
            off += len(v)
        save[model + "_v"], save[model + "_t"], save[model + "_uv"], save[model + "_g"] = map(np.concatenate, (V, T, UV, G))
        print(model, sum(map(len, T)), save[model + "_v"].min(0), save[model + "_v"].max(0))
    np.savez_compressed(f"{OUT}/models.npz", **save)


def place_props(b, f, d):
    def put(name, pos, yaw=0, scale=1.0, lie=False):
        v, t, uv, g = (d[f"{name}_{k}"] for k in ("v", "t", "uv", "g"))
        v = v * scale
        if lie:
            v = np.stack([v[:, 2], v[:, 0], v[:, 1] - v[:, 1].min()], -1)
        R = np.array([[np.cos(yaw), -np.sin(yaw), 0], [np.sin(yaw), np.cos(yaw), 0], [0, 0, 1]])
        v = v @ R.T + pos
        uvw = np.stack([uv[:, 0] % 1.0001, uv[:, 1] % 1.0001], -1)
        size = {"wine_barrel_01": 1.6, "wooden_crate_01": 1.3}.get(name, .9) * scale
        used = t[~g]
        b.parts.append(dict(mat=name, v=v, f=used, uv=uv, lm=uvw * size, density=1.0, c=np.ones((len(v), 4)), group="props"))
        if g.any():
            b.parts.append(dict(mat="lampglass", v=v, f=t[g], uv=uv, lm=uvw * .1, density=1.0, c=np.ones((len(v), 4)), group="props"))
    ya = HOUSE_Y[0]
    put("wine_barrel_01", (-1.36, ya + 4.75, .05), .4)
    put("wine_barrel_01", (-1.40, ya + 3.0, .05), 2.1, 1.02)
    put("wooden_crate_01", (-1.44, ya + .75, .06), 1.62, 1.1)
    put("wicker_basket_01", (-1.44, ya + .78, .06 + .385), 1.4)
    put("wooden_bucket_01", (-1.30, ya + 2.35, .05), .7, 1.0)
    put("wooden_stool_01", (-1.38, ya + 6.95, .06), .5)
    put("wine_barrel_01", (1.32, 1.7, .05), 1.0, .98)
    put("wooden_bucket_01", (1.28, .95, .05), 2.2)
    put("wooden_crate_01", (1.33, -2.2, .06), 1.5, 1.15)
    at = lambda x, y, z: inn.place((x, y, z))     # 여관 앞. 좌표는 건물에 붙어 있다
    put("wine_barrel_01", at(.42, 3.0, -.10), 1.3, .95)
    put("wooden_bucket_01", at(.40, 5.75, -.33), .2)
    put("wooden_crate_01", at(.36, 8.35, -.62), np.pi / 2 + inn.ANGLE, 1.1)
    put("planter_box_01", at(.30, 1.95, .03), np.pi / 2 + inn.ANGLE, .92)
    flowers = [at(.30 + dx, 1.95 + dy, .37) for dx, dy in zip(np.random.default_rng(8).uniform(-.1, .1, 16), np.linspace(-.36, .36, 16))]
    for y in (ya + 7.77,):
        put("planter_box_01", (-1.50, y, .68), np.pi / 2, .92)
    rng = np.random.default_rng(4)
    n = 16
    P = np.stack([np.full(n, -1.50) + rng.uniform(-.1, .1, n), ya + 7.77 + np.linspace(-.36, .36, n), np.full(n, .68 + .34)], -1)
    f.scatter("periwinkle_plant", models_of(d, "peri"), P, rng.uniform(0, 6.28, n), rng.uniform(.9, 1.4, n), "plants", rng, up=.4)
    f.scatter("periwinkle_plant", models_of(d, "peri"), np.array(flowers), rng.uniform(0, 6.28, n), rng.uniform(.9, 1.4, n), "plants", rng, up=.4)
    for p, q, w in (([0, 5.42, 1.98], [.36, 5.42, 1.98], .022), ([.02, 5.42, 1.76], [.24, 5.42, 1.97], .016)):
        b.beam("iron", at(*p), at(*q), w, w, chamfer=.004, wob=0, tile=.5, group="props")
    put("wooden_lantern_01", at(.31, 5.42, 1.44), .4)
    # 문 옆의 등불과 쇠 걸이
    layout_iron = lambda *a, **k: b.beam("iron", *a, **k)
    for x, y, z, s in ((-1.75, ya + 6.72, 2.02, 1), (1.75, 1.2 + 15, 1.72, -1)):
        x = x + float(center(y))
        z = z + float(ground(y))
        layout_iron([x - s * .05, y, z], [x + s * .36, y, z], .022, .022, chamfer=.004, wob=0, tile=.5, group="props")
        layout_iron([x + s * .02, y, z - .22], [x + s * .24, y, z - .01], .016, .016, chamfer=.003, wob=0, tile=.5, group="props")
        put("wooden_lantern_01", (x + s * .31, y, z - .54), .6 * s)


def models_of(d, key):
    v, t, uv = d[key + "_v"], d[key + "_t"], d[key + "_uv"]
    return v, t, uv, nature.vertex_normals(v, t)


def make_object(name, parts, static, col):
    off = np.cumsum([0] + [len(p["v"]) for p in parts])
    v = np.concatenate([p["v"] for p in parts])
    key = "f" if static else "t"
    faces = [p[key] + o for p, o in zip(parts, off)]
    corners = np.concatenate([f.ravel() for f in faces])
    sizes = np.concatenate([np.full(len(f), f.shape[1]) for f in faces])
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.ravel())
    me.loops.add(len(corners))
    me.loops.foreach_set("vertex_index", corners)
    me.polygons.add(len(sizes))
    me.polygons.foreach_set("loop_start", np.concatenate([[0], np.cumsum(sizes)[:-1]]))
    me.update(calc_edges=True)
    uv = np.concatenate([p["uv"] for p in parts])
    me.uv_layers.new(name="UVMap").uv.foreach_set("vector", uv[corners].ravel())
    if static:
        uv2 = np.concatenate([p["uv2"] for p in parts])
        me.uv_layers.new(name="Lightmap").uv.foreach_set("vector", uv2[corners].ravel())
    ca = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    ca.data.foreach_set("color", np.concatenate([p["c"] for p in parts])[corners].ravel())
    me.color_attributes.active_color = ca
    me.polygons.foreach_set("use_smooth", np.ones(len(sizes), bool))
    if static:
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0004)
        bm.to_mesh(me)
        bm.free()
        me.set_sharp_from_angle(angle=np.radians(80 if parts[0]["mat"] in ("stone", "stone2", "cobble") else 42))
    else:
        me.normals_split_custom_set_from_vertices(np.concatenate([p["n"] for p in parts]).tolist())
    ob = bpy.data.objects.new(name, me)
    m = bpy.data.materials.get(parts[0]["mat"]) or bpy.data.materials.new(parts[0]["mat"])
    me.materials.append(m)
    col.objects.link(ob)
    return ob


def geometry():
    d = np.load(f"{OUT}/models.npz")
    b, f = layout.build(), nature.Foliage()
    place_props(b, f, d)
    nature.grow(f, {k: models_of(d, k) for k in PLANTS})
    print("texel", b.pack(LM, .02))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cols = {}
    for cname, parts, static in (("static", b.parts, True), ("nature", f.parts, False)):
        c = cols[cname] = bpy.data.collections.new(cname)
        bpy.context.scene.collection.children.link(c)
        groups = {}
        for p in parts:
            ym = p["v"][:, 1].mean()
            chunk = int((ym - Y0) // (5 if p["group"] in ("grass", "plants") else 12)) if p["group"] in ("street", "walls", "wallback", "grass", "plants", "ivy", "meadow") else 0
            if p["group"] == "far":
                chunk = int((p["v"][:, 0].mean() + 150) // 75)
            groups.setdefault((p["mat"], p["group"], chunk), []).append(p)
        tris = {}
        for (mat, g, k), ps in groups.items():
            ob = make_object(f"{mat}__{g}_{k}", ps, static, c)
            tris[mat] = tris.get(mat, 0) + sum(len(p["f" if static else "t"]) * (p["f"].shape[1] - 2 if static else 1) for p in ps)
        print(cname, sum(tris.values()), tris)
    # 충돌용 단순 모형
    q, t = [], []
    def strip(pts):
        base = sum(map(len, q))
        q.append(np.asarray(pts, float).reshape(-1, 3))
        for i in range(len(pts) - 1):
            a = base + i * 2
            t.extend([(a, a + 1, a + 3), (a, a + 3, a + 2)])
    ys = np.linspace(Y0, Y1, 49)
    for s in (-1, 1):      # 광장으로 나가는 문의 두께와 열린 문짝
        strip([[(s * 1.22, y, -1), (s * 1.22, y, 4)] for y in (Y0 + .55, Y0 - .1)])
    strip([[(center(y) - 2.4, y, ground(y) + .02), (center(y) + 2.4, y, ground(y) + .02)] for y in ys])
    door = sorted(float(inn.place((0, y, 0))[1]) for y in inn.DOOR[:2])     # 여관 문
    a, c = HOUSE_Y[0] + 5.35, HOUSE_Y[0] + 6.4   # 빵집 문이 있는 자리는 비워 둔다
    for s, part in ((1, ys), (-1, [*ys[ys < a], a]), (-1, [c, *ys[(ys > c) & (ys < door[0])], door[0]]), (-1, [door[1], *ys[ys > door[1]]])):
        strip([[(center(y) + s * HALF, y, ground(y) - 1), (center(y) + s * HALF, y, ground(y) + 4)] for y in part])
    for x0, x1, y in ((-3, -1.22, Y0 + .3), (1.22, 3, Y0 + .3), (-5, 2, Y1 - .8)):
        strip([[(x, y, -4), (x, y, 4)] for x in (x0, x1)])
    cx, gz = float(center(ARCH_Y)), float(ground(ARCH_Y))
    for s in (-1, 1):
        strip([[(cx + s * a, ARCH_Y + dy, gz - 1), (cx + s * a, ARCH_Y + dy, gz + 4)] for a, dy in ((2, -.45), (1.05, -.45), (1.05, .45), (2, .45))])
    for x, y, w, l, h in ((-1.4, 8.35, .8, .8, .9), (-1.4, 6.6, .8, .8, .9), (-1.45, 4.35, .5, .95, .8), (1.34, 1.7, .8, .8, .9), (1.33, -2.2, .5, 1.0, .5), (-1.3, 5.95, .4, .4, .4), (1.28, .95, .4, .4, .4)):
        c4 = [(x - w / 2, y - l / 2), (x + w / 2, y - l / 2), (x + w / 2, y + l / 2), (x - w / 2, y + l / 2), (x - w / 2, y - l / 2)]
        strip([[(*p, -.1), (*p, 2.5)] for p in c4])
    me = bpy.data.meshes.new("collision")
    me.from_pydata(np.concatenate(q).tolist(), [], t)
    c = bpy.data.collections.new("collision")
    bpy.context.scene.collection.children.link(c)
    c.objects.link(bpy.data.objects.new("collision", me))
    bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/alley.blend", compress=False)
    os.makedirs(GAME + "/models", exist_ok=True)
    for name in ("static", "nature", "collision"):
        for o in bpy.data.objects:
            o.select_set(o.name in bpy.data.collections[name].objects)
        bpy.ops.export_scene.gltf(filepath=f"{GAME}/models/{name}.glb", use_selection=True, export_format="GLB",
                                  export_tangents=False, export_image_format="NONE", export_animations=False,
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_yup=True)
        print(name, os.path.getsize(f"{GAME}/models/{name}.glb") // 1024, "KB")


ALBEDO = dict(cobble=(.20, .17, .13), stone=(.24, .21, .16), stone2=(.33, .28, .21), rock=(.27, .23, .18), plaster=(.52, .46, .36),
              timber=(.09, .065, .045), plank=(.12, .09, .065), tile=(.8, .8, .8), tileflat=(.3, .15, .09), iron=(.04, .04, .04),
              glass=(.02, .02, .02), land=(.11, .11, .05),
              linen=(.45, .42, .36), sack=(.30, .24, .15), rope=(.3, .24, .15), water=(.01, .015, .015), dark=(.01, .01, .01))   # 이 줄은 광장에만 있다


PLANT_MATS = {v[0] for v in PLANTS.values()} | {"ivy", "grasscard", "castle"}


def bake(kind, size, samples, blend=f"{OUT}/alley.blend", out_dir=OUT, beside=f"{OUT}/square/square.blend", albedo=ALBEDO, ready=None):
    """blend의 static에 빛을 굽는다. beside의 물체도 그림자를 드리우고 빛을 튕기지만 굽지는 않는다.
    ready는 굽기 전에 장면에 손을 대는 함수. 구울 물체의 목록을 받아 돌려준다."""
    bpy.ops.wm.open_mainfile(filepath=blend)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising = samples, False
    sc.cycles.max_bounces = sc.cycles.diffuse_bounces = 4
    sc.cycles.use_adaptive_sampling = False
    for name in ("nature",):
        for o in list(bpy.data.collections[name].objects):
            if not (o.name.startswith("bark") or o.name.startswith("land") or o.name.startswith("leafcard__tree")):
                bpy.data.objects.remove(o)
    bpy.data.objects.remove(bpy.data.objects["collision"])
    mine = list(bpy.data.collections["static"].objects)
    if beside and os.path.exists(beside):
        with bpy.data.libraries.load(beside) as (there, here):
            here.objects = [n for n in there.objects if "__" in n and n.split("__")[0] not in PLANT_MATS and not n.startswith("land")]
        for o in here.objects:
            sc.collection.objects.link(o)
    if ready:
        mine = ready(mine)
    img = bpy.data.images.new("lm", size, size, alpha=False, float_buffer=True, is_data=True)
    for m in bpy.data.materials:
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img
        nt.nodes.active = t
        df = nt.nodes.new("ShaderNodeBsdfDiffuse")
        df.inputs[0].default_value = (*albedo.get(m.name.split(".")[0], (.18, .13, .08)), 1)
        src = df
        base = m.name.split(".")[0]      # 옆 장면에서 온 재질에는 .001이 붙는다
        if base in ("tile", "timber", "plank", "rock", "linen", "plaster"):
            vc, mx = nt.nodes.new("ShaderNodeVertexColor"), nt.nodes.new("ShaderNodeVectorMath")
            vc.layer_name, mx.operation = "Color", "MULTIPLY"
            nt.links.new(vc.outputs[0], mx.inputs[0])
            mx.inputs[1].default_value = albedo[base]
            nt.links.new(mx.outputs[0], df.inputs[0])
        if kind == "lamp" and base in ("glass", "lampglass"):
            src = nt.nodes.new("ShaderNodeEmission")
            src.inputs[0].default_value = (1, .50, .17, 1)
            src.inputs[1].default_value = 5.0 if base == "glass" else 60.0
        if base == "leafcard":   # 잎 카드는 반쯤 비치는 가림막으로 둔다
            tr, mix = nt.nodes.new("ShaderNodeBsdfTransparent"), nt.nodes.new("ShaderNodeMixShader")
            df.inputs[0].default_value = (.12, .16, .05, 1)
            mix.inputs[0].default_value = .45
            nt.links.new(tr.outputs[0], mix.inputs[1])
            nt.links.new(df.outputs[0], mix.inputs[2])
            src = mix
        nt.links.new(src.outputs[0], out.inputs[0])
    w = sc.world = bpy.data.worlds.new("w")
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground")
    if kind in ("sky", "daysky"):
        e = w.node_tree.nodes.new("ShaderNodeTexEnvironment")
        e.image = bpy.data.images.load(f"{OUT}/{'sky' if kind == 'sky' else 'day'}_blender.hdr")
        w.node_tree.links.new(e.outputs[0], bg.inputs[0])
        bg.inputs[1].default_value = 1.0
    else:
        bg.inputs[1].default_value = 0.0
    if kind in ("sun", "daysun"):
        az, el = (SUN_AZ, SUN_EL) if kind == "sun" else (DAY_AZ, DAY_EL)
        l = bpy.data.lights.new("sun", "SUN")
        l.energy, l.angle = np.pi, np.radians(1.5)   # 수직으로 받는 면이 1이 되게
        o = bpy.data.objects.new("sun", l)
        o.rotation_euler = (np.radians(90 - el), 0, np.radians(180 - az))
        sc.collection.objects.link(o)
    obs = mine
    for o in bpy.data.objects:
        o.select_set(o in obs)
    for o in obs:
        o.data.uv_layers.active = o.data.uv_layers["Lightmap"]
        o.data.uv_layers["Lightmap"].active_render = True
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()      # 물체마다 장면을 다시 읽지 않게 한 덩어리로 굽는다
    passes = {"INDIRECT"} if kind in ("sun", "daysun") else {"DIRECT", "INDIRECT"}
    bpy.ops.object.bake(type="DIFFUSE", pass_filter=passes, margin=3, use_clear=True, uv_layer="Lightmap")
    a = np.empty(size * size * 4, np.float32)
    img.pixels.foreach_get(a)
    np.save(f"{out_dir}/lm_{kind}_{size}.npy", a.reshape(size, size, 4)[..., :3].astype(np.float16))
    print(kind, "mean", a.reshape(-1, 4)[:, :3].mean(0))


if __name__ == "__main__":
    {"models": models, "geometry": geometry}.get(sys.argv[1], lambda: bake(sys.argv[2], int(sys.argv[3]), int(sys.argv[4])))()
