"""먼 물: 80m로 토막 난 강과 호수(water*.glb)를 400m 덩이로 잇고 점을 덜어 낸다. 600m 밖에서는 이것만 그린다(wilds.gd의 _lay_water).
물의 모형을 다시 만들면 이것도 다시 돌린다.

python water_far.py <game/wilds/models>          (bpy가 있는 파이썬)
"""
import sys, collections
import bpy
import numpy as np

M = sys.argv[1]; CELL = 400.
bpy.ops.wm.read_factory_settings(use_empty=True)
for f in ("water", "water_white", "water_war"): bpy.ops.import_scene.gltf(filepath=f"{M}/{f}.glb")
groups = collections.defaultdict(list)
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
    c = np.mean([o.matrix_world @ v.co for v in o.data.vertices], 0)
    groups[(o.name.split("__")[0], int(c[0] // CELL), int(-c[1] // CELL))].append(o)
before = after = 0; keep = []
for (kind, i, j), objs in sorted(groups.items()):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    a = objs[0]; bpy.context.view_layer.objects.active = a
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); bpy.ops.object.transform_apply()
    if len(objs) > 1: bpy.ops.object.join()
    before += len(a.data.polygons)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=.004); bpy.ops.object.mode_set(mode="OBJECT")
    m = a.modifiers.new("d", "DECIMATE"); m.ratio = .14; bpy.ops.object.modifier_apply(modifier="d")
    a.name = f"{kind}__far_{i}_{j}".replace("-", "m"); after += len(a.data.polygons); keep.append(a)
bpy.ops.object.select_all(action="DESELECT")
for a in keep: a.select_set(True)
bpy.ops.export_scene.gltf(filepath=f"{M}/water_far.glb", use_selection=True, export_materials="NONE", export_normals=True, export_tangents=False, export_attributes=True, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_yup=True)
print(len(keep), before, "→", after)
