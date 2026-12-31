"""성 안의 빛을 굽고 합친다. 네 장의 뜻은 빵집(../bakery/light.py)과 같다. hall.py가 부른다."""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, p) for p in ("../lower", "../bakery", "../alley")]
import build_lower as B   # noqa: E402

OUT = B.ROOT + "/castle"
GAME = os.path.join(HERE, "../../game/castle")


def scene(kind, albedo):
    """hall.blend를 열고 재질과 빛을 놓는다. kind는 sky, sun, lamp, fire를 +로 이은 것."""
    import bpy
    from mathutils import Vector
    bpy.ops.wm.open_mainfile(filepath=f"{OUT}/hall.blend")
    info = json.load(open(f"{OUT}/hall.json"))
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    bpy.data.objects.remove(bpy.data.objects["collision"])
    for m in bpy.data.materials:
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        df, vc, mx = nt.nodes.new("ShaderNodeBsdfDiffuse"), nt.nodes.new("ShaderNodeVertexColor"), nt.nodes.new("ShaderNodeVectorMath")
        vc.layer_name, mx.operation = "Color", "MULTIPLY"
        mx.inputs[1].default_value = albedo.get(m.name, (.28, .18, .11))
        nt.links.new(vc.outputs[0], mx.inputs[0])
        nt.links.new(mx.outputs[0], df.inputs[0])
        nt.links.new((nt.nodes.new("ShaderNodeBsdfTransparent") if m.name in ("glass", "pool") else df).outputs[0], out.inputs[0])
    w = sc.world = bpy.data.worlds.new("w")
    w.use_nodes = True
    (w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground")).inputs[1].default_value = 0.0

    def light(type_, pos, energy, color=(1, 1, 1), **kw):
        l = bpy.data.lights.new("l", type_)
        l.energy, l.color = energy, color
        for k, v in kw.items():
            setattr(l, k, v)
        o = bpy.data.objects.new("l", l)
        o.location = pos
        sc.collection.objects.link(o)
        return o
    for k in kind.split("+"):
        if k == "sky":
            for q in info["windows"]:
                o = light("AREA", q["at"], (34 if q["small"] else 52) * q["w"] * q["h"] * q.get("power", 1), shape="RECTANGLE", size=q["w"] * .9, size_y=q["h"] * .92)
                o.rotation_euler = Vector(q["way"]).to_track_quat("-Z", "Y").to_euler()
                o.data.spread = np.radians(165)
        if k == "sun":
            o = light("SUN", (0, 0, 5), np.pi, angle=np.radians(1.2))
            o.rotation_euler = (np.radians(90 - 36), 0, np.radians(180 - 150))
        if k == "lamp":
            for p in info["lamps"]:
                light("POINT", p, 10, shadow_soft_size=.04)
            for x, y, z in info["candles"]:
                light("POINT", (x, y, z + .03), 9 if z > 4 else 4.5, shadow_soft_size=.02)
        if k == "fire":
            x, y, z = info["fire"]
            light("POINT", (x, y, z + .22), 230, (1, .40, .10), shadow_soft_size=.30)
            light("POINT", (x - .1, y, z), 70, (1, .30, .06), shadow_soft_size=.14)
    return bpy, sc


def look(shots, albedo):
    from mathutils import Vector
    bpy, sc = scene("sky+sun+lamp+fire", albedo)
    sc.cycles.samples, sc.cycles.max_bounces, sc.cycles.use_denoising = int(os.environ.get("S", 16)), 4, True
    sc.render.resolution_x, sc.render.resolution_y = 800, 450
    sc.view_settings.view_transform, sc.view_settings.exposure = "AgX", 1.6
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.image_settings.file_format = "JPEG"
    for s in shots:
        n, a, c, fov = (s.split(":") + ["70"])[:4]
        a, c = (Vector([float(x) for x in p.split(",")]) for p in (a, c))
        cam.location, cam.rotation_euler = a, (c - a).to_track_quat("-Z", "Y").to_euler()
        cam.data.angle, cam.data.clip_start = np.radians(float(fov)), .03
        sc.render.filepath = f"{OUT}/look_{n}.jpg"
        bpy.ops.render.render(write_still=True)


def bake(kind, size, samples, albedo):
    # 그림은 파일을 연 뒤에 만들어야 남는다
    bpy, sc = scene(kind, albedo)
    img = bpy.data.images.new("lm", size, size, alpha=False, float_buffer=True, is_data=True)
    for m in bpy.data.materials:
        t = m.node_tree.nodes.new("ShaderNodeTexImage")
        t.image, m.node_tree.nodes.active = img, t
    sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.use_adaptive_sampling = samples, False, False
    sc.cycles.max_bounces = sc.cycles.diffuse_bounces = 6
    sc.cycles.sample_clamp_indirect = 8
    obs = list(bpy.data.collections["static"].objects)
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


def pack(size, lamplight=3.2, dim=1.0, least=0.0):
    # dim: 어두운 굴의 밝기를 키우는 배수, least: 가장 어두운 곳의 밝기
    import importlib.util
    spec = importlib.util.spec_from_file_location("bakery_light", os.path.join(HERE, "../bakery/light.py"))
    bakery = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(bakery)
    from light_tools import calm
    from lightmap import denoise
    bakery.GAME = GAME
    sky, sun, lamp, fire = (np.load(f"{OUT}/lm_{k}_{size}.npy").astype(np.float32) for k in ("sky", "sun", "lamp", "fire"))
    # 조각 사이의 빈 점을 가장 가까운 점으로 메운다. 비워 두면 멀리서 볼 때 조각의 가장자리에 검은 줄이 생긴다
    from scipy.ndimage import distance_transform_edt
    far, near = distance_transform_edt((sky + sun + lamp).max(-1) <= 0, return_indices=True)
    sky, sun, lamp, fire = (np.where(far[..., None] < 12, a[near[0], near[1]], np.median(a[far == 0], 0)) for a in (sky, sun, lamp, fire))
    sky, lamp = sky * dim + least, lamp * dim
    k = size / 2048
    sky = denoise(calm(sky), 1.8 * k).mean(-1, keepdims=True)
    lamp = denoise(np.minimum(lamp, 8), 1.4 * k).mean(-1, keepdims=True)
    lamp = lamp * (1 + .9 / (1 + lamp * 10)) * np.array([1.0, .56, .22], np.float32)
    save = lambda name, a: bakery.save(name, np.minimum(a, 10), size)
    save("lightmap", sky * np.array([2.3, 1.65, 1.40], np.float32) + lamp * 2.0)
    save("nightmap", sky * np.array([.26, .35, .56], np.float32) + lamp * lamplight)
    save("daymap", sky * (1 + 2.0 / (1 + sky * 12)) * np.array([2.55, 2.62, 2.75], np.float32) + denoise(sun * np.array([4.2, 3.8, 3.1], np.float32), .9 * k) + lamp * .8)
    fire = denoise(calm(np.minimum(fire, 14)), 1.9 * k) * 1.9
    save("firemap", fire * (.62 + 2.6 / (1 + fire.max(-1, keepdims=True) * 6)))
