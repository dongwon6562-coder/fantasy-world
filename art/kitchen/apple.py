"""한 입씩 베어 문 사과. 이가 지나간 공 안의 껍질을 공의 면까지 밀어 넣고 속살 그림을 입힌다.

/root/bv/bin/python apple.py               game/kitchen/models/apple.glb   (bitten0 통사과, bitten1, bitten2)
"""
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../alley"))
import assemble as alley   # noqa: E402
from geo import PH, noise   # noqa: E402

GAME = os.path.join(HERE, "../../game/kitchen/models")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=f"{PH}/mod/food_apple_01/food_apple_01.gltf")
ob = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.polygons))
v, t, uv, _ = alley.decimated(ob, 5200)
v = v - [*((v[:, :2].min(0) + v[:, :2].max(0)) / 2), v[:, 2].min()]
bpy.ops.wm.read_factory_settings(use_empty=True)
skin, flesh = bpy.data.materials.new("food_apple_01"), bpy.data.materials.new("flesh")
BITES = [[], [(.060, .010, .049, .029), (.056, -.027, .044, .024)],
         [(.064, .008, .047, .038), (.054, -.032, .044, .029), (.044, .044, .046, .030), (.054, .008, .078, .026)]]
for i, balls in enumerate(BITES):
    V, hit = v.copy(), np.zeros(len(v))
    for x, y, z, r in balls:
        d = V - [x, y, z]
        l = np.linalg.norm(d, axis=1)
        n = d / l[:, None]
        a = np.arctan2(n[:, 1], n[:, 2])
        rr = r * (1 + .035 * np.abs(np.sin(a * 4)) + .03 * noise(n[:, 0] * 9 + x * 90, n[:, 1] * 9 + n[:, 2] * 7, 3))   # 앞니 자국
        inside = l < rr
        V[inside] = np.array([x, y, z]) + n[inside] * rr[inside][:, None]
        hit[inside] = 1
    cut = hit[t].sum(1) >= 2
    me = bpy.data.meshes.new(f"bitten{i}__apple")
    me.from_pydata(V.tolist(), [], t.tolist())
    U = uv[t].copy()
    P = V[t]
    U[cut] = np.stack([.5 / 3 + P[cut][..., 1] * 1.4, .25 + .10 + (P[cut][..., 2] - .045) * 1.6], -1)      # 속살 그림의 사과 칸, 씨가 없는 자리
    me.uv_layers.new(name="uv").data.foreach_set("uv", U.astype(np.float32).ravel())
    me.polygons.foreach_set("use_smooth", [True] * len(t))
    me.color_attributes.new("Color", "FLOAT_COLOR", "POINT").data.foreach_set("color", np.ones(len(V) * 4, np.float32))
    me.materials.append(skin), me.materials.append(flesh)
    me.polygons.foreach_set("material_index", cut.astype(np.int32))
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(me.name, me))
    print(me.name, len(t), cut.sum())
bpy.ops.export_scene.gltf(filepath=GAME + "/apple.glb", export_format="GLB", export_yup=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_animations=False, export_image_format="NONE")
