"""빵집 안을 조립하고 빛을 구워 Godot용 glb로 내보낸다. 차례는 README.md에 있다.

/root/bv/bin/python build_room.py models | geometry | bake <sky|sun|lamp|fire> <크기> <샘플>
"""
import os
import sys

import bpy
import numpy as np

import room   # 골목의 모듈 경로를 먼저 잡는다
import assemble as alley
from geo import PH
from room import C, F, MOUTH_Z, OVEN_X, OVEN_Y, WINDOWS, X0, X1, YA, YB, Z

OUT = os.environ.get("OUT_DIR", "/root/build/bakery")
GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/bakery")
SIZE = 2048
PROPS = {"wooden_bowl_02": 2400, "brass_pan_01": 2200, "brass_pot_01": 2600, "wooden_candlestick": 3200, "ceramic_pot": 3000, "wooden_cutting_board": 500,
         "food_apple_01": 500, "yellow_onion": 500, "wooden_spoon": 900, "wooden_axe_03": 1500, "carved_wooden_plate": 900, "tree_stump_01": 3500,
         "wine_barrel_01": 5000, "wooden_crate_01": 4500, "wooden_bucket_01": 3500, "wooden_lantern_01": 5000, "wicker_basket_01": 7000, "wooden_stool_01": 3000}


def bottomless(v, t, uv):
    """바닥의 꼭짓점을 둘러싼 면은 그림 자리를 통째로 덮어 구운 빛을 가린다. 선반에 닿아 보이지 않으니 뺀다."""
    a, c, e = uv[t[:, 0]], uv[t[:, 1]], uv[t[:, 2]]
    span = np.max([np.linalg.norm(a - c, axis=1), np.linalg.norm(c - e, axis=1), np.linalg.norm(e - a, axis=1)], 0)
    return t[~((span > .25) & (v[t].mean(1)[:, 2] < v[:, 2].max() * .3))]


def models():
    save = {}
    for model, target in PROPS.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=f"{PH}/mod/{model}/{model}.gltf")
        obs = [o for o in bpy.data.objects if o.type == "MESH"]
        total = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in obs)
        V, T, UV, G, off = [], [], [], [], 0
        for ob in obs:
            glass = [i for i, m in enumerate(ob.data.materials) if "glass" in m.name]
            v, t, uv, m = alley.decimated(ob, max(60, target * sum(len(p.vertices) - 2 for p in ob.data.polygons) / total))
            V.append(v), T.append(t + off), UV.append(uv), G.append(np.isin(m, glass))
            off += len(v)
        v = np.concatenate(V)
        v = v - [*((v[:, :2].min(0) + v[:, :2].max(0)) / 2), v[:, 2].min()]
        save[model + "_v"], save[model + "_t"], save[model + "_uv"], save[model + "_g"] = v, np.concatenate(T), np.concatenate(UV), np.concatenate(G)
        print(model, len(save[model + "_t"]), np.ptp(v, 0).round(3))
    bpy.ops.wm.read_factory_settings(use_empty=True)   # 플레이어가 먹는 둥근 빵도 선반에 놓는다
    bpy.ops.import_scene.gltf(filepath=os.path.join(GAME, "../people/models/bread.glb"))
    ob = next(o for o in bpy.data.objects if o.name.startswith("loaf_0"))
    v, t, uv, _ = alley.decimated(ob, 1300)
    v = v - [0, 0, v[:, 2].min()]
    save.update(crust_v=v, crust_t=bottomless(v, t, uv), crust_uv=uv)
    d = np.load(f"{OUT}/loaves.npz")
    save.update(crust_long_v=d["v"], crust_long_t=bottomless(d["v"], d["t"], d["uv"]), crust_long_uv=d["uv"])
    for name in ("crust", "crust_long"):
        save[name + "_g"] = np.zeros(len(save[name + "_t"]), bool)
        print(name, len(save[name + "_t"]))
    np.savez_compressed(f"{OUT}/models.npz", **save)


def props(b, info, d):
    rng = np.random.default_rng(17)

    def put(name, pos, yaw=0.0, scale=1.0, tilt=None, color=(1, 1, 1, 1), group="props"):
        v, t, uv, g = (d[f"{name}_{k}"] for k in ("v", "t", "uv", "g"))
        v = v * scale
        if tilt is not None:
            v = v @ np.array(tilt, float).T
        R = np.array([[np.cos(yaw), -np.sin(yaw), 0], [np.sin(yaw), np.cos(yaw), 0], [0, 0, 1]])
        v = v @ R.T + pos
        uvw = np.stack([uv[:, 0] % 1.0001, uv[:, 1] % 1.0001], -1)
        area = np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1).sum() / 2
        for faces, mat, size in ((t[~g], name, np.sqrt(area) * 1.25), (t[g], "lampglass", .1)):
            if len(faces):
                b.parts.append(dict(mat=mat, v=v, f=faces, uv=uv, lm=uvw * size, density=1.0, c=np.tile(np.asarray(color, float), (len(v), 1)), group=group))

    rx = lambda a: [[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]]
    ry = lambda a: [[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]
    top = info["top"]
    # 작업대 위: 반죽, 그릇, 도마의 빵, 촛대
    for i, (x, y) in enumerate(((-4.72, 7.72), (-4.53, 7.74), (-4.35, 7.71), (-4.70, 7.53), (-4.51, 7.55), (-4.33, 7.53))):
        room.dough(b, [x + rng.uniform(-.01, .01), y + rng.uniform(-.01, .01), top], .066, .066, 40 + i, f"dough{i}")
    room.dough(b, [-4.02, 7.60, top], .165, .10, 60)
    put("wooden_bowl_02", [-3.42, 7.68, top], .4, 2.3)
    room.dough(b, [-3.42, 7.68, top + .045], .115, .11, 61)
    put("wooden_cutting_board", [-3.25, 7.24, top], .15, .95)
    put("crust_long", [-3.27, 7.24, top + .037], .22)
    put("wooden_candlestick", [-4.84, 7.24, top], .5)
    put("ceramic_pot", [-4.52, 7.23, top], .8, .42)
    put("wooden_spoon", [-4.23, 7.25, top + .001], 1.2, .9)
    # 선반의 빵
    x0, x1, zs = info["shelves"]
    y = YB - .28
    for i, z in enumerate(zs):
        x = x0 + .10
        k = 0
        while x < x1 - .1:
            if abs(x - (x0 + x1) / 2) < .1:
                x = (x0 + x1) / 2 + .1
            if i in (0, 3):
                s = rng.uniform(1.45, 1.75)
                if rng.random() < .9:
                    put("crust", [x + .11, y + rng.uniform(-.03, .03), z], rng.uniform(0, 6.28), s, color=room.shade(1, .14, rng))
                    if i == 0 and k % 2 and x < x1 - .4:
                        put("crust", [x + .22, y + .02, z + .085], rng.uniform(0, 6.28), s * .95, ry(rng.uniform(-.1, .1)), room.shade(1, .14, rng))
                x += .245
            elif i == 1:
                if rng.random() < .93:
                    put("crust_long", [x + .08, y + rng.uniform(-.02, .02), z], np.pi / 2 + rng.uniform(-.12, .12), rng.uniform(.98, 1.1), color=room.shade(1, .14, rng))
                x += .168
            else:
                # 손에 들 수 있는 작은 빵. 앞줄 가운데 셋은 게임에서 집어 갈 수 있게 따로 묶는다
                for row in (.075, -.075):
                    take = row < 0 and 5 <= k <= 7
                    if take or rng.random() < .9:
                        put("crust", [x + .06, y + row + rng.uniform(-.012, .012), z], rng.uniform(0, 6.28), rng.uniform(.98, 1.08), color=room.shade(1, .14, rng),
                            group=f"take{k - 5}" if take else "props")
                x += .150
            k += 1
    # 화덕 위 들보 선반
    m = F + 1.72 + .135
    for name, yy, yaw, s in (("ceramic_pot", OVEN_Y - .78, 1.0, .45), ("carved_wooden_plate", OVEN_Y - .33, .2, .85), ("brass_pot_01", OVEN_Y + .72, .4, .62), ("wooden_candlestick", OVEN_Y + .30, 0, .9)):
        if name == "carved_wooden_plate":
            put(name, [OVEN_X - .02, yy, m + .02], 0, s, ry(1.32))
        else:
            put(name, [OVEN_X + .02, yy, m], yaw, s)
    # 왼쪽 벽
    put("brass_pan_01", [-4.25, YA + .135, F + 1.36], 0, .95, np.array(rx(-np.pi / 2)) @ np.array([[-1, 0, 0], [0, -1, 0], [0, 0, 1.]]))
    put("wine_barrel_01", [-6.12, 6.92, F], 1.1)
    put("wooden_bucket_01", [-5.72, 7.35, F], .4)
    put("ceramic_pot", [-2.72, YA + .15, F + 1.436], 2.2, .42)
    put("wooden_bowl_02", [-3.02, YA + .15, F + 1.436], 1.0, 1.25)
    put("wooden_crate_01", [-2.55, 6.85, F], np.pi / 2 + .06, 1.05)
    for i in range(13):
        a = i * 2.4
        put("food_apple_01", [-2.55 + np.cos(a) * .035 * i**.5 * 1.7, 6.85 + np.sin(a) * .055 * i**.5 * 1.7, F + .30 - .004 * i], a, .85, rx(rng.uniform(-.5, .5)))
    put("wooden_stool_01", [-3.55, 8.35, F], .6)
    # 오른쪽 구석: 바구니 속 길쭉한 빵, 장작 패는 그루터기
    put("wicker_basket_01", [-2.42, 10.55, F], 1.5, 1.05)
    put("tree_stump_01", [-5.72, 11.15, F - .03], .8, .34)
    put("wooden_axe_03", [-5.70, 11.13, F + .13], .6, 1.0, ry(.62))
    # 천장 보에 건 양파 타래와 등불
    for (x, yy, n) in ((-4.35, 11.05, 11), (-4.35, 11.32, 9)):
        z0 = C - .43
        b.beam("rope", [x + .14, yy, z0 + .05], [x + .14, yy, z0 - .055 * n], .012, .012, [0, 1, 0], tile=.15, chamfer=.003, wob=.002, group="props")
        for i in range(n):
            a = i * 2.3
            put("yellow_onion", [x + .14 + np.cos(a) * .036, yy + np.sin(a) * .036, z0 - .055 * i - .07], a, rng.uniform(.8, 1.0), np.array(rx(np.sin(a) * .8)) @ np.array(ry(-np.cos(a) * .8)))
    b.beam("iron", [-3.75, 7.62, C - .17], [-3.75, 7.62, C - .42], .010, .010, [0, 1, 0], tile=.5, chamfer=.002, wob=0, group="props")
    put("wooden_lantern_01", [-3.75, 7.62, C - .95], .35)


def geometry():
    b, info = room.build()
    props(b, info, np.load(f"{OUT}/models.npz"))
    print("texel", b.pack(SIZE, .007))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("static")
    bpy.context.scene.collection.children.link(col)
    groups, tris = {}, {}
    for p in b.parts:
        g = p["group"] if p["group"] not in ("props", "room") else "room"
        groups.setdefault((p["mat"], g), []).append(p)
    for (mat, g), ps in groups.items():
        alley.make_object(f"{mat}__{g}", ps, True, col)
        tris[mat] = tris.get(mat, 0) + sum(len(p["f"]) * (p["f"].shape[1] - 2) for p in ps)
    print("tris", sum(tris.values()), tris)
    # 부딪히는 모형: 바닥, 벽, 큰 가구
    q, t = [], []

    def strip(pts):
        base = sum(map(len, q))
        q.append(np.asarray(pts, float).reshape(-1, 3))
        for i in range(len(pts) - 1):
            a = base + i * 2
            t.extend([(a, a + 1, a + 3), (a, a + 3, a + 2)])
    strip([[(x, YA, F), (x, YB, F)] for x in (X1, X0 + .02)])
    a, c, _ = room.DOOR
    strip([[(x, a, z), (x, c, z)] for x, z in ((X0 + .02, F), (X0 + .3, F), (X0 + .85, .06))])      # 문지방에서 골목으로 내려가는 비탈
    wall = [(X0, a), (X0, YA), (X1, YA), (X1, YB), (X0, YB), (X0, c)]
    strip([[(x, y, F - .3), (x, y, C)] for x, y in wall])
    for y in (a, c):
        strip([[(X0, y, F - .3), (X0, y, C)], [(X0 + .31, y, F - .3), (X0 + .31, y, C)]])
    for x, y, w, l, h in ((-4.0, 7.5, 2.04, .92, .9), ((X1 + OVEN_X) / 2 + .1, OVEN_Y, 1.5, 2.1, 2.2), (-4.45, YB - .2, 2.8, .5, 2), (X1 + .25, 11.2, .55, 1.4, 1.2),
                          (-2.65, 11.5, 1.0, 1.0, .7), (-6.12, 6.92, .85, .85, .9), (-5.72, 7.35, .4, .4, .4), (-2.55, 6.8, .8, .75, .5), (-2.42, 10.55, .5, .5, .4), (-5.72, 11.15, .55, .55, .5)):
        pts = [(x - w / 2, y - l / 2), (x + w / 2, y - l / 2), (x + w / 2, y + l / 2), (x - w / 2, y + l / 2), (x - w / 2, y - l / 2)]
        strip([[(*p, F - .2), (*p, 2.4)] for p in pts])
    me = bpy.data.meshes.new("collision")
    me.from_pydata(np.concatenate(q).tolist(), [], t)
    c = bpy.data.collections.new("collision")
    bpy.context.scene.collection.children.link(c)
    c.objects.link(bpy.data.objects.new("collision", me))
    bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/bakery.blend", compress=False)
    os.makedirs(GAME + "/models", exist_ok=True)
    for name, out in (("static", "room"), ("collision", "collision")):
        for o in bpy.data.objects:
            o.select_set(o.name in bpy.data.collections[name].objects)
        bpy.ops.export_scene.gltf(filepath=f"{GAME}/models/{out}.glb", use_selection=True, export_format="GLB", export_tangents=False, export_image_format="NONE",
                                  export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_yup=True)
        print(out, os.path.getsize(f"{GAME}/models/{out}.glb") // 1024, "KB")


ALBEDO = dict(stone2=(.40, .33, .25), plaster=(.62, .54, .42), timber=(.12, .085, .06), plank=(.17, .12, .085), brick=(.34, .18, .11), clay=(.36, .20, .13), rock=(.32, .27, .21),
              iron=(.05, .05, .05), glass=(.05, .03, .02), dark=(.02, .015, .01), sack=(.45, .35, .22), dough=(.75, .66, .52), crust=(.40, .20, .08), crust_long=(.38, .19, .08))
SUN_FROM = np.array([.80, .60, .30])   # 창으로 드는 해가 있는 쪽. 작업대에 햇살이 떨어지게 정했다


def blocker():
    """구울 때만 쓰는 바깥 껍데기. 벽과 천장이 만나는 틈으로 햇빛이 새지 않게 한다."""
    e, x = .10, X0 + .15
    lo, hi = (X1 - e, YA - e, F - .08), (x, YB + e, C + .12)
    corner = lambda i: tuple((hi if i >> k & 1 else lo)[k] for k in range(3))
    v = [corner(i) for i in range(8)]
    f = [(0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4)]
    # 골목 쪽 면은 창 자리만 뚫는다
    edges = [lo[1], *sum(([c, d] for c, d, _, _ in WINDOWS), []), hi[1]]
    for i, (a, b) in enumerate(zip(edges[:-1], edges[1:])):
        _, _, z0, z1 = WINDOWS[0]
        for p, q in ([(lo[2], hi[2])] if i % 2 == 0 else [(lo[2], z0), (z1, hi[2])]):
            n = len(v)
            v += [(x, a, p), (x, b, p), (x, b, q), (x, a, q)]
            f.append((n, n + 1, n + 2, n + 3))
    me = bpy.data.meshes.new("blocker")
    me.from_pydata(v, [], f)
    m = bpy.data.materials.new("blocker")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0, 0, 0, 1)
    me.materials.append(m)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("blocker", me))


def bake(kind, size, samples):
    bpy.ops.wm.open_mainfile(filepath=f"{OUT}/bakery.blend")
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.use_adaptive_sampling = samples, False, False
    sc.cycles.max_bounces = sc.cycles.diffuse_bounces = 6
    sc.cycles.sample_clamp_indirect = 8
    bpy.data.objects.remove(bpy.data.objects["collision"])
    obs = list(bpy.data.collections["static"].objects)
    img = bpy.data.images.new("lm", size, size, alpha=False, float_buffer=True, is_data=True)
    for m in bpy.data.materials:
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        out, t = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeTexImage")
        t.image, nt.nodes.active = img, t
        df = nt.nodes.new("ShaderNodeBsdfDiffuse")
        vc, mx = nt.nodes.new("ShaderNodeVertexColor"), nt.nodes.new("ShaderNodeVectorMath")
        vc.layer_name, mx.operation = "Color", "MULTIPLY"
        mx.inputs[1].default_value = ALBEDO.get(m.name, (.28, .18, .11))
        nt.links.new(vc.outputs[0], mx.inputs[0])
        nt.links.new(mx.outputs[0], df.inputs[0])
        nt.links.new(df.outputs[0], out.inputs[0])
        # 유리는 햇빛과 등불을 막지 않는다
        if m.name in ("glass", "lampglass"):
            tr = nt.nodes.new("ShaderNodeBsdfTransparent")
            nt.links.new(tr.outputs[0], out.inputs[0])
    w = sc.world = bpy.data.worlds.new("w")
    w.use_nodes = True
    (w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground")).inputs[1].default_value = 0.0

    def light(name, type_, pos, energy, color, **kw):
        l = bpy.data.lights.new(name, type_)
        l.energy, l.color = energy, color
        for k, v in kw.items():
            setattr(l, k, v)
        o = bpy.data.objects.new(name, l)
        o.location = pos
        sc.collection.objects.link(o)
        return o
    blocker()
    if kind == "sky":        # 창마다 바깥 하늘만 한 빛 판
        for c, d, z0, z1 in WINDOWS:
            o = light("sky", "AREA", (X0 + .22, (c + d) / 2, (z0 + z1) / 2), 26, (1.0, .74, .60), shape="RECTANGLE", size=z1 - z0, size_y=d - c)
            o.rotation_euler = (0, np.pi / 2, 0)
            o.data.spread = np.radians(165)
    if kind == "sun":
        from mathutils import Vector
        o = light("sun", "SUN", (0, 0, 5), np.pi, (1, 1, 1), angle=np.radians(1.2))
        o.rotation_euler = Vector(SUN_FROM).to_track_quat("Z", "Y").to_euler()
    if kind == "lamp":
        light("lantern", "POINT", (-3.75, 7.62, C - .95 + .24), 9, (1, .56, .22), shadow_soft_size=.04)
        light("candle", "POINT", (-4.84, 7.24, F + .84 + .25), 2.4, (1, .55, .2), shadow_soft_size=.015)
        light("candle2", "POINT", (OVEN_X + .02, OVEN_Y + .30, F + 1.855 + .225), 2.4, (1, .55, .2), shadow_soft_size=.015)
    if kind == "fire":
        light("fire", "POINT", (OVEN_X - .55, OVEN_Y - .18, MOUTH_Z + .20), 60, (1, .40, .10), shadow_soft_size=.14)
        light("coals", "POINT", (OVEN_X - .40, OVEN_Y + .22, MOUTH_Z + .10), 22, (1, .30, .06), shadow_soft_size=.08)
    for o in bpy.data.objects:
        o.select_set(o in obs)
    for o in obs:
        o.data.uv_layers.active = o.data.uv_layers["Lightmap"]
        o.data.uv_layers["Lightmap"].active_render = True
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, margin=3, use_clear=True, uv_layer="Lightmap")
    a = np.empty(size * size * 4, np.float32)
    img.pixels.foreach_get(a)
    np.save(f"{OUT}/lm_{kind}_{size}.npy", a.reshape(size, size, 4)[..., :3].astype(np.float16))
    print(kind, "mean", a.reshape(-1, 4)[:, :3].mean(0))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    {"models": models, "geometry": geometry}.get(sys.argv[1], lambda: bake(sys.argv[2], int(sys.argv[3]), int(sys.argv[4])))()
