"""받아 온 동물 모형(CC0)을 펼쳐 놓은 자세로 꺼낸다. 살을 한 번 더 나누어 각진 곳을 없앤다.

/root/bv/bin/python -I take.py <모형.blend> <자세 이름 또는 -> <나누는 횟수> <키(m)> <출력.npz> [뺄 물체,...]
출력: 물체마다 v f u n m(재질 번호), 뼈마다 시작과 끝. 미터, y가 위, 머리가 +z, 왼쪽이 +x. 그림은 출력 옆에 png로 둔다.
"""
import os
import sys

import bpy
import numpy as np

SRC, POSE, SUB, TALL, OUT = sys.argv[1], sys.argv[2], int(sys.argv[3]), float(sys.argv[4]), sys.argv[5]
SKIP = sys.argv[6].split(",") if len(sys.argv) > 6 else []
bpy.ops.wm.open_mainfile(filepath=SRC, load_ui=False, use_scripts=False)
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
if POSE == "-":
    arm.data.pose_position = "REST"
else:
    act = bpy.data.actions[POSE]; arm.animation_data_create(); arm.animation_data.action = act; arm.animation_data.action_slot = act.slots[0]
    bpy.context.scene.frame_set(int(act.frame_range[0]))
objs = [o for o in bpy.data.objects if o.type == "MESH" and o.name not in SKIP]
for o in objs:
    for m in list(o.modifiers):
        if m.type != "ARMATURE": o.modifiers.remove(m)
    if SUB: m = o.modifiers.new("sub", "SUBSURF"); m.levels = m.render_levels = SUB; m.boundary_smooth = "PRESERVE_CORNERS"; m.uv_smooth = "PRESERVE_BOUNDARIES"
bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); out = {}; whole = []
for o in objs:
    e = o.evaluated_get(dg); me = e.to_mesh(); me.calc_loop_triangles(); M = np.array(e.matrix_world)
    v = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get("co", v); v = v.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]
    n = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get("normal", n); n = n.reshape(-1, 3) @ np.linalg.inv(M[:3, :3]); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    k = len(me.loop_triangles); lt = np.zeros(k * 3, int); me.loop_triangles.foreach_get("loops", lt); lv = np.zeros(len(me.loops), int); me.loops.foreach_get("vertex_index", lv); mt = np.zeros(k, int); me.loop_triangles.foreach_get("material_index", mt)
    uv = np.zeros((len(me.loops), 2)); lay = me.uv_layers.get("UVMap") or (me.uv_layers[0] if me.uv_layers else None)
    if lay: u = np.zeros(len(me.loops) * 2); lay.data.foreach_get("uv", u); uv = u.reshape(-1, 2)
    key = np.c_[lv, np.round(uv * 65536)]; _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True); back = back.ravel()
    out[o.name + "/v"], out[o.name + "/n"], out[o.name + "/u"], out[o.name + "/f"], out[o.name + "/m"], out[o.name + "/p"] = v[lv[first]], n[lv[first]], uv[first], back[lt].reshape(-1, 3), mt, lv[first]
    print(o.name, len(first), k, [m.name if m else None for m in o.data.materials]); whole.append(v)
names = [b.name for b in arm.pose.bones]; A = np.array(arm.matrix_world); head = np.array([list(b.head) for b in arm.pose.bones]) @ A[:3, :3].T + A[:3, 3]; tail = np.array([list(b.tail) for b in arm.pose.bones]) @ A[:3, :3].T + A[:3, 3]
low, high = np.concatenate(whole).min(0), np.concatenate(whole).max(0); s = TALL / (high[2] - low[2]); mid = np.array([0, 0, low[2]])
fix = lambda p: np.stack([(p[:, 0] - mid[0]) * s, (p[:, 2] - mid[2]) * s, -(p[:, 1] - mid[1]) * s], -1)
for k in list(out):
    if k.endswith("/v"): out[k] = fix(out[k])
    if k.endswith("/n"): q = out[k]; out[k] = np.stack([q[:, 0], q[:, 2], -q[:, 1]], -1)
np.savez(OUT, bones=names, head=fix(head), tail=fix(tail), scale=s, **out)
for i in bpy.data.images:
    if i.size[0] and i.packed_file:
        with open(f"{os.path.splitext(OUT)[0]}_{i.name.split('.')[0].replace(' ', '')}.png", "wb") as f: f.write(i.packed_file.data)
        print(" 그림", i.name)
