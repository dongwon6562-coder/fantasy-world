"""들판용 풀 카드. 스캔한 풀과 들꽃을 빽빽이 심어 옆에서 찍는다. 결과: OUT/foliage/cards_grass.npz"""
import os

import bpy
import numpy as np

PH = os.environ.get("PH_DIR", "/root/ph")
OUT = os.environ.get("OUT_DIR", "/root/build") + "/foliage"
SIZE = 512


def cutout(name, normal):
    """색 또는 법선을 그대로 내보내고 투명도 지도를 따르는 재질."""
    m = bpy.data.materials.new("cut")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    new, link = nt.nodes.new, nt.links.new
    out, em, tr, mix = (new("ShaderNode" + k) for k in ("OutputMaterial", "Emission", "BsdfTransparent", "MixShader"))
    alpha = new("ShaderNodeTexImage")
    path = f"{PH}/mod/{name}/alpha.png"
    alpha.image = bpy.data.images.load(path)
    alpha.image.colorspace_settings.name = "Non-Color"
    link(alpha.outputs[0], mix.inputs[0])
    link(tr.outputs[0], mix.inputs[1])
    link(em.outputs[0], mix.inputs[2])
    link(mix.outputs[0], out.inputs[0])
    if normal:
        em.inputs[0].default_value = (.5, .5, 1, 1)
    else:
        t = new("ShaderNodeTexImage")
        d = f"{PH}/mod/{name}/textures/"
        t.image = bpy.data.images.load(next(d + x for x in os.listdir(d) if x.startswith(name + "_diff")))
        link(t.outputs[0], em.inputs[0])
    return m


def main():
    rng = np.random.default_rng(3)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    models = {}
    for name in ("grass_medium_01", "dandelion_01", "celandine_01", "periwinkle_plant"):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=f"{PH}/mod/{name}/{name}.gltf")
        models[name] = [o for o in set(bpy.data.objects) - before if o.type == "MESH"]
        mat = cutout(name, False)
        for o in models[name]:
            o.data.materials.clear()
            o.data.materials.append(mat)
            o.hide_render = True
    pick = lambda name, *keys: [o for o in models[name] if any(k in o.name for k in keys)]
    tall, mid = pick("grass_medium_01", "tall"), pick("grass_medium_01", "mid", "large")
    flowers = [(pick("dandelion_01", "_a_", "_b_"), 1.5), (pick("celandine_01", "_c_", "_d_"), 1.5),
               (pick("periwinkle_plant", "_02_", "_03_"), .95)]
    sc = bpy.context.scene
    sc.render.engine, sc.cycles.samples = "CYCLES", 32
    sc.cycles.transparent_max_bounces = 64
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = SIZE
    sc.view_settings.view_transform = "Raw"
    sc.render.image_settings.file_format, sc.render.image_settings.color_depth = "OPEN_EXR", "32"
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", .6
    cam.location, cam.rotation_euler = (0, -3, .285), (np.pi / 2, 0, 0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    atlas = np.zeros((SIZE * 2, SIZE * 2, 4), np.float32)
    for cell in range(4):
        made = []

        def plant(src, x, y, s):
            o = bpy.data.objects.new("p", src.data)
            o.location, o.scale = (x, y, 0), (s, s, s)
            o.rotation_euler = (rng.normal(0, .1), rng.normal(0, .1), rng.uniform(0, 6.28))
            sc.collection.objects.link(o)
            made.append(o)
        for _ in range(26):
            x = rng.normal(0, .115)
            plant(tall[rng.integers(len(tall))], np.clip(x, -.2, .2), rng.uniform(-.1, .1), rng.uniform(.8, 1.75) * (1 - 1.6 * abs(x)))
        for _ in range(9):
            plant(mid[rng.integers(len(mid))], rng.uniform(-.17, .17), rng.uniform(-.1, .1), rng.uniform(.8, 1.3))
        if cell == 3:
            for _ in range(9):
                src, s = flowers[rng.integers(3)]
                plant(src[rng.integers(len(src))], rng.uniform(-.17, .17), rng.uniform(-.14, -.02), s * rng.uniform(.9, 1.4))
        sc.render.filepath = "/tmp/grass.exr"
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(sc.render.filepath)
        a = np.empty(SIZE * SIZE * 4, np.float32)
        im.pixels.foreach_get(a)
        bpy.data.images.remove(im)
        y, x = (cell // 2) * SIZE, (cell % 2) * SIZE
        atlas[y:y + SIZE, x:x + SIZE] = a.reshape(SIZE, SIZE, 4)[::-1]
        for o in made:
            bpy.data.objects.remove(o)
    np.savez_compressed(f"{OUT}/cards_grass.npz", color=atlas)


if __name__ == "__main__":
    main()
