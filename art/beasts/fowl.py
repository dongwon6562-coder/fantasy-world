"""암탉과 수탉: 받아 온 모형(CC0)의 살을 매끄럽게 나누고, 쓰는 움직임만 골라 구워서 내보낸다.

/root/bv/bin/python -I fowl.py <hen|cock> <모형.blend> <출력.glb> <그림 폴더>
뼈의 이름과 움직임의 이름을 알아보기 쉽게 바꾼다. 부리의 살과 깃털은 그림 한 장을 함께 쓴다.
"""
import os
import sys

import bpy
import numpy as np

WHO, SRC, OUT, TEX = sys.argv[1:5]
SPEC = {"hen": dict(body="Chicken", skip=["Cylinder"], color="UV-Texture.png", normal="Chicken-tex", acts={"Stand": "stand", "Idle1": "idle", "Idle2": "look", "Walk": "walk", "Eating": "eat", "BeginPecking": "peck_in", "Pecking1": "peck", "Pecking2": "peck_b", "EndPecking": "peck_out", "Dying": "die"}),
        "cock": dict(body="Rooster", skip=[], color="UV", normal=None, acts={"Standing": "stand", "Idle1": "idle", "Idle2": "look", "Walking": "walk", "Pecking.Begin": "peck_in", "Pecking.001": "peck", "Pecking.002": "peck_b", "Pecking.End": "peck_out", "Screaming": "crow", "Dying": "die"})}[WHO]
bpy.ops.wm.open_mainfile(filepath=SRC, load_ui=False, use_scripts=False); sc = bpy.context.scene
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
for o in list(bpy.data.objects):
    if o.type in ("LIGHT", "CAMERA") or o.name in SPEC["skip"]: bpy.data.objects.remove(o)
for name, new in ((SPEC["body"], "coat"), ("Eyes", "eye")):
    o = bpy.data.objects[name]; o.name = o.data.name = new
    rig = next(m for m in o.modifiers if m.type == "ARMATURE"); o.modifiers.remove(rig)
    if new == "coat":
        m = o.modifiers.new("sub", "SUBSURF"); m.levels = m.render_levels = 1; m.boundary_smooth = "PRESERVE_CORNERS"
        dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); o.modifiers.clear(); o.data = me; me.name = new
    o.modifiers.new("rig", "ARMATURE").object = arm; me = o.data
    keep = "UVMap"
    for u in [u.name for u in me.uv_layers if u.name != keep]: me.uv_layers.remove(me.uv_layers[u])
    me.materials.clear(); me.materials.append(bpy.data.materials.new(new)); me.polygons.foreach_set("material_index", [0] * len(me.polygons)); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    n = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get("normal", n); n = n.reshape(-1, 3); co = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    ao = np.clip(.80 + .30 * n[:, 2], .45, 1) if new == "coat" else np.ones(len(n))
    for c in list(me.color_attributes): me.color_attributes.remove(c)
    me.color_attributes.new("Color", "FLOAT_COLOR", "POINT").data.foreach_set("color", np.c_[ao, ao, ao, np.zeros(len(ao))].astype(np.float32).ravel())
    print(new, len(me.vertices), sum(len(p.vertices) - 2 for p in me.polygons), co.min(0), co.max(0))
for a in list(bpy.data.actions):
    if a.name in SPEC["acts"]: a.name = SPEC["acts"][a.name]; a.use_fake_user = True
    else: bpy.data.actions.remove(a)
sc.render.fps = 24
for im, name in ((SPEC["color"], WHO), (SPEC["normal"], WHO + "_n")):
    if im:
        with open(f"{TEX}/{name}.png", "wb") as f: f.write(bpy.data.images[im].packed_file.data)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_normals=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_materials="EXPORT", export_image_format="NONE", export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True, export_frame_step=2, export_optimize_animation_size=True, export_skins=True, export_morph=False, export_def_bones=False, export_influence_nb=4)
