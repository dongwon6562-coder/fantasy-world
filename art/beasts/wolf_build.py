"""늑대의 부품에 뼈대를 달아 GLB로 내보낸다.

/root/bv/bin/python wolf_build.py <작업 폴더> <출력.glb>
뼈의 축은 모두 모델 축에 맞춘다(사람과 같다).
"""
import sys
import bpy
import numpy as np

B, OUT = sys.argv[1:3]; d = np.load(f"{B}/parts.npz"); N, J, U = [str(n) for n in d["names"]], d["joints"], d["parents"]
bl = lambda a: np.stack([a[..., 0], -a[..., 2], a[..., 1]], -1)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
arm = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig")); sc.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode="EDIT")
for n, p in zip(N, bl(J)):
    b = arm.data.edit_bones.new(n); b.head = p; b.tail = p + [0, .03, 0]; b.roll = 0
for n, u in zip(N, U):
    if u >= 0: arm.data.edit_bones[n].parent = arm.data.edit_bones[N[u]]
bpy.ops.object.mode_set(mode="OBJECT")
for name in dict.fromkeys(k.split("/")[0] for k in d.files if "/" in k):
    v, f, uv, n, c, w = [d[f"{name}/{k}"] for k in "vfuncw"]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    me = bpy.data.meshes.new(name); me.vertices.add(len(v)); me.vertices.foreach_set("co", bl(v).astype(np.float32).ravel()); me.loops.add(f.size); me.loops.foreach_set("vertex_index", f.ravel().astype(np.int32)); me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(0, f.size, 3, dtype=np.int32)); me.update(calc_edges=True)
    me.polygons.foreach_set("use_smooth", [True] * len(f)); me.uv_layers.new(name="uv").data.foreach_set("uv", np.c_[uv[:, 0], 1 - uv[:, 1]][f.ravel()].astype(np.float32).ravel())
    if f"{name}/u2" in d.files:           # 빚은 자리의 좌표를 함께 넣는 것(갈대등)
        me.uv_layers.new(name="uv2").data.foreach_set("uv", (d[f"{name}/u2"] * [1, -1] + [0, 1])[f.ravel()].astype(np.float32).ravel())
    me.color_attributes.new("Color", "FLOAT_COLOR", "POINT").data.foreach_set("color", c.astype(np.float32).ravel()); me.normals_split_custom_set_from_vertices(bl(n).tolist())
    me.materials.append(bpy.data.materials.new(name)); ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob); ob.parent = arm; ob.modifiers.new("Rig", "ARMATURE").object = arm
    top = np.argsort(-w, 1)[:, :4]; tw = np.take_along_axis(w, top, 1); tw[tw < .01] = 0; tw = (tw / tw.sum(1, keepdims=True) * 64).round() / 64
    for j in np.unique(top[tw > 0]):
        g = ob.vertex_groups.new(name=N[j]); a = np.where(top == j, tw, 0).sum(1)
        for x in np.unique(a[a > 0]): g.add(np.where(a == x)[0].tolist(), float(x), "REPLACE")
    print(name, len(v), len(f))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_normals=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_materials="EXPORT", export_animations=False, export_skins=True, export_morph=False, export_def_bones=False, export_influence_nb=4)
