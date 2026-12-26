"""여관 안을 조립하고 빛을 구워 Godot용 glb로 내보낸다. 차례는 README.md에 있다.

/root/bv/bin/python build_inn.py models | geometry | bake <sky|lamp|fire> <크기> <샘플> [lower|upper]
"""
import os
import sys

os.environ.setdefault("OUT_DIR", "/root/build/inn")
import bpy   # noqa: E402
import numpy as np   # noqa: E402

import rooms   # noqa: E402  골목과 빵집의 모듈 경로를 먼저 잡는다
import assemble as alley   # noqa: E402
import build_room as bakery   # noqa: E402
import inn   # noqa: E402
import room   # noqa: E402
from geo import PH, Builder   # noqa: E402
from layout import shade   # noqa: E402
from rooms import BAR, BAR_Y, BED, C, CANDLES, CORRIDOR, FIRE_W, FIRE_X, FIRE_Y, LANTERNS, MX, MY, ROOM_DOOR, STAIR, STEPS, U, UC, XB, XF, XR, YA, YB, YG   # noqa: E402

OUT = os.environ["OUT_DIR"]
GAME = os.path.join(rooms.HERE, "../../game/inn")
SIZE = 2048
PROPS = {"WoodenTable_01": 952, "wooden_stool_02": 900, "treasure_chest": 6500, "painted_wooden_nightstand": 470, "spinning_wheel_01": 7000,
         "gallinera_chair": 3800, "wooden_bucket_02": 1500, "wine_barrel_01": 3600, "wooden_lantern_01": 4000, "wooden_candlestick": 1800,
         "ceramic_pot": 1400, "wooden_bowl_02": 900, "carved_wooden_plate": 700, "brass_pot_01": 1500, "wicker_basket_01": 4500, "food_apple_01": 300, "yellow_onion": 300,
         "wooden_crate_01": 2500}
FLOORS = {"lower": ("hall", "front_door"), "upper": ("loft", "mine", "room_door")}     # 구운 빛은 층마다 한 장


def models():
    """소품을 휴대폰용으로 줄인다. 바닥 가운데가 원점이다."""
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
    np.savez_compressed(f"{OUT}/models.npz", **save)


def props(b, info, d):
    rng = np.random.default_rng(27)

    def put(name, pos, yaw=0.0, scale=1.0, tilt=None, color=(1, 1, 1, 1), group="hall"):
        v, t, uv, g = (d[f"{name}_{k}"] for k in ("v", "t", "uv", "g"))
        v = v * scale
        if tilt is not None:
            v = v @ np.array(tilt, float).T
        R = np.array([[np.cos(yaw), -np.sin(yaw), 0], [np.sin(yaw), np.cos(yaw), 0], [0, 0, 1]])
        v = v @ R.T + pos
        uvw = np.stack([uv[:, 0] % 1.0001, uv[:, 1] % 1.0001], -1)
        area = np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1).sum() / 2
        for faces, mat, size in ((t[~g], name, np.sqrt(area) * 1.1), (t[g], "lampglass", .1)):
            if len(faces):
                b.parts.append(dict(mat=mat, v=v, f=faces, uv=uv, lm=uvw * size, density=1.0, c=np.tile(np.asarray(color, float), (len(v), 1)), group=group))

    rx = lambda a: [[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]]
    ry = lambda a: [[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]
    top, zs = info["bar"]
    # 긴 탁자와 걸상
    put("WoodenTable_01", [-1.62, 6.95, 0], np.pi / 2, 1.34, color=(.8, .74, .70, 1))
    for x, y, a in ((-.86, 6.35, .2), (-.90, 7.05, 1.5), (-.84, 7.70, .5), (-2.42, 6.30, .9), (-2.38, 7.15, .1)):
        put("wooden_stool_02", [x, y, 0], a, 2.35)
    put("wooden_bowl_02", [-1.42, 7.05, .737], .4, 1.4)
    put("carved_wooden_plate", [-1.78, 6.98, .737], .2, 1.0)
    put("ceramic_pot", [-1.50, 6.50, .737], 2.1, .55)
    # 작은 탁자
    put("WoodenTable_01", [-2.90, 4.05, 0], .06, .92, [[1, 0, 0], [0, 1, 0], [0, 0, 1.39]], color=(.72, .66, .62, 1))
    for x, y, a in ((-3.28, 4.55, .3), (-2.45, 4.56, 1.2)):
        put("wooden_stool_02", [x, y, 0], a, 2.1)
    # 불 가의 의자
    put("gallinera_chair", [-4.05, 7.95, 0], .94, 1.0)       # 방 안을 본다. 음유시인이 앉는다
    put("gallinera_chair", [-4.10, 6.02, 0], -2.5, 1.0)
    # 술청 위와 뒤
    put("ceramic_pot", [-3.85, BAR_Y - .02, top], .3, .62)
    put("wooden_bowl_02", [-1.75, BAR_Y - .06, top], 1.4, 1.5)
    for i in range(6):
        put("food_apple_01", [-1.75 + np.cos(i * 2.1) * .055, BAR_Y - .06 + np.sin(i * 2.1) * .055, top + .035 + .012 * i], i, .9, rx(rng.uniform(-.5, .5)))
    for i, x in enumerate((-3.72, -3.08, -2.44, -1.82)):      # 눕힌 술통
        put("wine_barrel_01", [x, YA + .74, .62], .0, .62, np.array(rx(np.pi / 2)))
        lathe_tap(b, x, YA + .80)
    x = BAR[0] + .28
    k = 0
    while x < BAR[1] - .2:
        for j, z in enumerate(zs):
            r = rng.random()
            y = YA + .16
            if r < .42:
                put("ceramic_pot", [x + rng.uniform(-.03, .03), y, z], rng.uniform(0, 6), rng.uniform(.40, .52))
            elif r < .62:
                put("wooden_bowl_02", [x, y, z], rng.uniform(0, 6), 1.15)
                put("wooden_bowl_02", [x, y, z + .035], rng.uniform(0, 6), 1.08)
            elif r < .80:
                put("carved_wooden_plate", [x, y - .06, z + .012], 0, .85, rx(1.32))
            elif r < .90:
                put("brass_pot_01", [x, y, z], rng.uniform(0, 6), .55)
        x += .285
        k += 1
    # 벽과 구석
    put("spinning_wheel_01", [-2.95, 8.18, 0], .6, 1.0)
    put("wooden_bucket_02", [-4.95, 8.15, 0], .4, .75)
    put("wicker_basket_01", [-3.35, 8.32, 0], 1.0, 1.0)
    put("wooden_crate_01", [-5.55, 4.10, 0], .1, 1.0)
    put("wine_barrel_01", [-5.60, 3.10, 0], .8, .95)
    # 벽난로 선반
    m = 1.42
    for name, y, a, s in (("ceramic_pot", 7.62, 1.0, .48), ("brass_pot_01", 7.18, .4, .62), ("ceramic_pot", 6.52, 2.0, .40)):
        put(name, [FIRE_X + .03, y, m], a, s)
    put("carved_wooden_plate", [FIRE_X - .03, 6.86, m + .02], 0, .95, ry(1.32))
    # 들보에 건 양파와 말린 풀
    for x, y, n in ((-3.40, 3.30, 11), (-3.40, 3.55, 8), (-3.40, 6.05, 9)):
        z0 = C - .44
        b.beam("rope", [x, y, z0 + .05], [x, y, z0 - .055 * n], .012, .012, [0, 1, 0], tile=.15, chamfer=.003, wob=.002, group="hall")
        for i in range(n):
            a = i * 2.3
            put("yellow_onion", [x + np.cos(a) * .036, y + np.sin(a) * .036, z0 - .055 * i - .07], a, rng.uniform(.8, 1.0), np.array(rx(np.sin(a) * .8)) @ np.array(ry(-np.cos(a) * .8)))
    # 등불과 촛대
    for x, y, z in LANTERNS:
        g = "loft" if z > U else "hall"
        b.beam("iron", [x, y, (UC if z > U else C) - .10], [x, y, z + .53], .010, .010, [0, 1, 0], tile=.5, chamfer=.002, wob=0, group=g)
        put("wooden_lantern_01", [x, y, z], .35, group=g)
    for x, y, z in CANDLES:
        put("wooden_candlestick", [x, y, z], .5, group="mine" if z > U else "hall")
    # 내 방
    put("painted_wooden_nightstand", [CANDLES[1][0] - .02, CANDLES[1][1], U], np.pi, 1.0, color=(.85, .82, .78, 1), group="mine")
    # 옮길 수 있는 가구는 굽지 않는다. art/home/goods.py가 따로 만들고 game/home이 놓는다


def lathe_tap(b, x, y):
    """술통의 나무 꼭지."""
    c = [x, y + .005, .50]
    room.lathe(b, "timber", c, [(.022, 0), (.024, .03), (.016, .05), (.018, .12), (.0, .125)], axis=(0, 1, 0), n=10, group="hall", color=shade((1.4, 1.2, 1.0)))
    room.lathe(b, "timber", [x, y + .085, .50], [(.0, -.03), (.010, -.028), (.010, .035), (.022, .045), (.022, .06), (0, .065)], n=8, group="hall", color=shade((1.4, 1.2, 1.0)))


def collision():
    q, t = [], []

    def strip(pts):
        base = sum(map(len, q))
        q.append(np.asarray(pts, float).reshape(-1, 3))
        for i in range(len(pts) - 1):
            a = base + i * 2
            t.extend([(a, a + 1, a + 3), (a, a + 3, a + 2)])

    def fence(pts, z0, z1):
        strip([[(*p, z0), (*p, z1)] for p in pts])

    def box(x, y, w, l, z0, z1):
        fence([(x - w / 2, y - l / 2), (x + w / 2, y - l / 2), (x + w / 2, y + l / 2), (x - w / 2, y + l / 2), (x - w / 2, y - l / 2)], z0, z1)
    a, c, top = inn.DOOR
    strip([[(x, YA, 0), (x, YB, 0)] for x in (XB, XF + .02)])
    strip([[(x, a, z), (x, c, z)] for x, z in ((XF + .02, 0), (XF + .42, 0), (XF + .95, -.16))])
    fence([(XF, a), (XF, YA), (XB, YA), (XB, YB), (XF, YB), (XF, c)], -.3, C)
    for y in (a, c):
        fence([(XF, y), (.0, y)], -.3, top)
    sx, s0, s1 = STAIR
    strip([[(XB, y, z), (sx, y, z)] for y, z in ((s1 + .10, 0), (s0, U))])                     # 계단은 비탈로 오른다
    fence([(sx, s1 + .05), (sx, s0)], 0, U + 1.1)
    fence([(sx, YA - .1), (sx, YA)], 0, .1)
    # 2층 바닥: 계단 구멍을 비운다
    wx = MX - .14
    strip([[(x, YG, U), (x, s0, U)] for x in (XB, wx)])
    strip([[(x, s0, U), (x, CORRIDOR, U)] for x in (sx, wx)])
    strip([[(x, YG, U), (x, MY, U)] for x in (wx, XR)])
    strip([[(x, s1 + .1, U), (x, CORRIDOR, U)] for x in (XB, sx)])
    p, r, h = ROOM_DOOR
    fence([(wx, p), (wx, YG), (XB, YG), (XB, CORRIDOR), (wx, CORRIDOR), (wx, r)], U - .3, UC)
    fence([(sx + .05, s0), (sx + .05, s1 + .16), (XB, s1 + .16)], U, U + 1.1)
    fence([(MX, p), (MX, YG), (XR, YG), (XR, MY), (MX, MY), (MX, r)], U - .3, UC)
    for y in (p, r):
        fence([(wx, y), (MX, y)], U - .1, U + h)
    # 가구
    box((BAR[0] + BAR[1]) / 2, BAR_Y, BAR[1] - BAR[0] + .1, .62, 0, 1.3)
    box((BAR[0] + BAR[1]) / 2, YA + .4, BAR[1] - BAR[0], .82, 0, 2)
    box(-1.62, 6.95, .92, 2.45, 0, .9)
    box(-2.90, 4.05, 1.68, .64, 0, .8)
    for x, y in ((-.88, 7.05), (-2.40, 6.75)):
        box(x, y, .42, 1.7, 0, .6)
    box(-2.87, 4.55, 1.2, .32, 0, .6)
    box(-3.55, 5.02, .3, .3, 0, C)
    box((XB + FIRE_X) / 2 + .06, FIRE_Y, FIRE_X - XB + .24, FIRE_W + .1, 0, 2)
    box(-4.05, 7.95, .62, .62, 0, 1)
    box(-4.10, 6.04, .60, .56, 0, 1)
    box(-3.1, 8.3, 1.0, .75, 0, 1)
    box(-5.4, 8.35, 1.4, .7, 0, 1)
    box(*BED, 1.2, 2.1, U, U + 1)
    box(CANDLES[1][0], CANDLES[1][1], .52, .52, U, U + .8)
    return np.concatenate(q), t


def geometry():
    b, info = rooms.build()
    props(b, info, np.load(f"{OUT}/models.npz"))
    for name, sets in FLOORS.items():
        part = Builder()
        part.parts = [p for p in b.parts if p["group"] in sets]
        for p in part.parts:
            p["density"] *= {"dark": .1, "loft": .8}.get(p["mat"], .8 if p["group"] == "loft" else 1.0)
        print(name, "texel", part.pack(SIZE, .008))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("static")
    bpy.context.scene.collection.children.link(col)
    groups, tris = {}, {}
    for p in b.parts:
        groups.setdefault((p["mat"], p["group"]), []).append(p)
    for (mat, g), ps in groups.items():
        alley.make_object(f"{mat}__{g}", ps, True, col)
        tris[g] = tris.get(g, 0) + sum(len(p["f"]) * (p["f"].shape[1] - 2) for p in ps)
    print("tris", sum(tris.values()), tris, len(groups), "objects")
    v, t = collision()
    me = bpy.data.meshes.new("collision")
    me.from_pydata(v.tolist(), [], t)
    c = bpy.data.collections.new("collision")
    bpy.context.scene.collection.children.link(c)
    c.objects.link(bpy.data.objects.new("collision", me))
    bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/inn.blend", compress=False)
    os.makedirs(GAME + "/models", exist_ok=True)
    for name, out in (("static", "rooms"), ("collision", "collision")):
        for o in bpy.data.objects:
            o.select_set(o.name in bpy.data.collections[name].objects)
        bpy.ops.export_scene.gltf(filepath=f"{GAME}/models/{out}.glb", use_selection=True, export_format="GLB", export_tangents=False, export_image_format="NONE",
                                  export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_yup=True)
        print(out, os.path.getsize(f"{GAME}/models/{out}.glb") // 1024, "KB")


ALBEDO = {**bakery.ALBEDO, "linen": (.72, .68, .60), "wool": (.30, .16, .10), "rug": (.30, .20, .14), "ember": (.05, .04, .04)}


def scene(kind):
    """재질과 빛을 놓는다. 굽기와 미리 보기가 함께 쓴다."""
    sc = bpy.context.scene
    for m in bpy.data.materials:
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        out, df = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeBsdfDiffuse")
        vc, mx = nt.nodes.new("ShaderNodeVertexColor"), nt.nodes.new("ShaderNodeVectorMath")
        vc.layer_name, mx.operation = "Color", "MULTIPLY"
        mx.inputs[1].default_value = ALBEDO.get(m.name, (.26, .17, .11))
        nt.links.new(vc.outputs[0], mx.inputs[0])
        nt.links.new(mx.outputs[0], df.inputs[0])
        nt.links.new(df.outputs[0], out.inputs[0])
        if m.name in ("glass", "lampglass", "casement"):
            nt.links.new(nt.nodes.new("ShaderNodeBsdfTransparent").outputs[0], out.inputs[0])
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
    if "sky" in kind:        # 창마다 바깥 하늘만 한 빛 판
        flat = [((XF + .22, (a + c) / 2, (e + f) / 2), (0, np.pi / 2, 0), f - e, c - a, 1.0) for a, c, e, f in inn.FRONT_WINDOWS]
        a, c, e, f = inn.MY_FRONT
        flat.append(((XR + .14, (a + c) / 2, (e + f) / 2), (0, np.pi / 2, 0), f - e, c - a, 1.0))
        a, c, e, f = inn.MY_END
        flat.append((((a + c) / 2, YG - .24, (e + f) / 2), (np.pi / 2, 0, 0), c - a, f - e, 1.9))
        for pos, turn, sx, sy, k in flat:
            o = light("sky", "AREA", pos, 20 * k * sx * sy, (1, 1, 1), shape="RECTANGLE", size=sx, size_y=sy)
            o.rotation_euler = turn
            o.data.spread = np.radians(168)
        light("stairwell", "AREA", (-5.6, 3.2, UC - .05), 1.2, (1, 1, 1), shape="RECTANGLE", size=.8, size_y=2.5)
    if "lamp" in kind:
        for x, y, z in LANTERNS:
            light("lantern", "POINT", (x, y, z + .24), 8, (1, 1, 1), shadow_soft_size=.05)
        for x, y, z in CANDLES:
            light("candle", "POINT", (x, y, z + .27), 2.6, (1, 1, 1), shadow_soft_size=.015)
    if "fire" in kind:
        light("fire", "POINT", (FIRE_X - .30, FIRE_Y, .38), 58, (1, 1, 1), shadow_soft_size=.16)
        light("coals", "POINT", (FIRE_X - .24, FIRE_Y + .2, .16), 20, (1, 1, 1), shadow_soft_size=.08)
    return sc


PROBES = [np.linspace(MX + .14, XR - .14, 9), np.linspace(YG + .14, MY - .14, 8), np.linspace(U + .06, UC - .20, 6)]


def probes(kind, samples):
    """내 방에 띄운 작은 주사위들의 여섯 면에 빛을 굽는다. 옮길 수 있는 물건은 이 빛을 받는다. 차례는 +x -x +y -y +z -z"""
    bpy.ops.wm.open_mainfile(filepath=f"{OUT}/inn.blend")
    bpy.data.objects.remove(bpy.data.objects["collision"])
    sc = scene(kind)
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.use_adaptive_sampling = samples, False, False
    sc.cycles.max_bounces = sc.cycles.diffuse_bounces = 6
    sc.cycles.sample_clamp_indirect = 8
    at = np.stack(np.meshgrid(*PROBES, indexing="ij"), -1).reshape(-1, 3)
    side = int(np.ceil(np.sqrt(len(at) * 6)))
    V, F, uv = [], [], []
    for i, p in enumerate(at):
        for k in range(6):
            n = np.zeros(3)
            n[k // 2] = 1 - 2 * (k % 2)
            a = np.roll(np.abs(n), 1)
            c = np.cross(n, a)
            j = i * 6 + k
            F.append([len(V) + q for q in range(4)])
            V += [p + .012 * (n + a * s + c * t) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            uv += [((j % side + s) / side, (j // side + t) / side) for s, t in ((0, 0), (1, 0), (1, 1), (0, 1))]
    me = bpy.data.meshes.new("probes")
    me.from_pydata(np.array(V).tolist(), [], F)
    me.uv_layers.new(name="Lightmap").data.foreach_set("uv", np.array(uv).ravel())
    o = bpy.data.objects.new("probes", me)
    sc.collection.objects.link(o)
    m = bpy.data.materials.new("probe")
    m.use_nodes = True
    me.materials.append(m)
    img = bpy.data.images.new("lm", side * 4, side * 4, alpha=False, float_buffer=True, is_data=True)
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = img
    m.node_tree.nodes.active = t
    for q in bpy.data.objects:
        q.select_set(q == o)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, margin=0, use_clear=True, uv_layer="Lightmap")
    a = np.empty((side * 4)**2 * 4, np.float32)
    img.pixels.foreach_get(a)
    a = a.reshape(side, 4, side, 4, 4)[..., :3].mean((1, 3, 4)).ravel()[:len(at) * 6].reshape(*map(len, PROBES), 6)
    np.save(f"{OUT}/probes_{kind}.npy", a)
    print("probes", kind, a.shape, np.percentile(a, [1, 50, 99]).round(4))


def bake(kind, size, samples, only=None):
    bpy.ops.wm.open_mainfile(filepath=f"{OUT}/inn.blend")
    bpy.data.objects.remove(bpy.data.objects["collision"])
    sc = scene(kind)
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.use_adaptive_sampling = samples, False, False
    sc.cycles.max_bounces = sc.cycles.diffuse_bounces = 6
    sc.cycles.sample_clamp_indirect = 8
    nodes = []
    for m in bpy.data.materials:
        t = m.node_tree.nodes.new("ShaderNodeTexImage")
        m.node_tree.nodes.active = t
        nodes.append(t)
    for name, sets in FLOORS.items():
        if only not in (None, name):
            continue
        obs = [o for o in bpy.data.collections["static"].objects if o.name.split("__")[1].split(".")[0] in sets]
        img = bpy.data.images.new("lm", size, size, alpha=False, float_buffer=True, is_data=True)
        for t in nodes:
            t.image = img
        for o in bpy.data.objects:
            o.select_set(o in obs)
        for o in obs:
            o.data.uv_layers.active = o.data.uv_layers["Lightmap"]
            o.data.uv_layers["Lightmap"].active_render = True
        bpy.context.view_layer.objects.active = obs[0]
        bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, margin=3, use_clear=True, uv_layer="Lightmap")
        a = np.empty(size * size * 4, np.float32)
        img.pixels.foreach_get(a)
        np.save(f"{OUT}/lm_{name}_{kind}_{size}.npy", a.reshape(size, size, 4)[..., :3].astype(np.float16))
        print(name, kind, "mean", a.reshape(-1, 4)[:, :3].mean(0))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    if sys.argv[1] == "models":
        models()
    elif sys.argv[1] == "geometry":
        geometry()
    elif sys.argv[1] == "probes":
        probes(sys.argv[2], int(sys.argv[3]))
    else:
        bake(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), *sys.argv[5:])
