"""이미 만든 몸(갑옷 입은 이, 나그네, 사슴, 말)을 자세를 잡아 돌로 굳힌다: 뜰의 돌 기사, 들장미 골짜기의 돌이 된 것들. bv python lord_cast.py [이름 ...] → OUT/wilds/lord_<이름>.npz (v, t, n, shade)"""
import os, sys
import bpy, numpy as np
from mathutils import Matrix, Vector
HERE = os.path.dirname(os.path.abspath(__file__)); G = HERE + "/../../game/"; OUT = os.environ.get("OUT_DIR", "/root/build") + "/wilds"
# 자세: 뼈마다 바라볼 쪽. x는 그 몸의 왼쪽(+), y는 뒤(+), z는 위
GUARD = dict(left_arm=(.30, -.32, -.9), left_elbow=(-.58, -.66, -.02), right_arm=(-.30, -.32, -.9), right_elbow=(.58, -.66, -.02), left_leg=(.10, 0, -1), right_leg=(-.10, 0, -1), head=(0, -.14, 1))
SALUTE = dict(left_arm=(.34, -.10, -.95), left_elbow=(-.05, -.75, -.55), right_arm=(-.34, -.10, -.95), right_elbow=(-.10, -.55, .84), left_leg=(.10, 0, -1), right_leg=(-.10, 0, -1), head=(.05, -.05, 1))
KNEEL = dict(left_leg=(.14, -.98, -.10), left_knee=(0, .06, -1), right_leg=(-.10, .10, -1), right_knee=(0, 1, -.06), spine_1=(0, -.22, 1), head=(0, -.55, .9), left_arm=(.34, -.45, -.8), left_elbow=(-.5, -.75, .1), right_arm=(-.34, -.45, -.8), right_elbow=(.5, -.75, .1))
FRIGHT = dict(left_arm=(.45, -.6, .25), left_elbow=(-.45, -.25, .86), right_arm=(-.55, -.55, -.1), right_elbow=(.35, -.5, .8), spine_2=(.10, .22, 1), head=(.18, .25, 1), left_leg=(.10, -.35, -1), left_knee=(0, .15, -1), right_leg=(-.10, .32, -1), right_knee=(0, .45, -1))
CAST = dict(guard=("people/models/risen_knight.glb", GUARD, 9000), salute=("people/models/risen_knight.glb", SALUTE, 9000), kneel=("people/models/risen_knight.glb", KNEEL, 9000),
            man=("people/models/bandit1.glb", FRIGHT, 9000), deer=("beasts/models/doe.glb", {}, 6000))


def aim(rig, name, way):
    b = rig.pose.bones.get(name)
    if not b: return
    kid = next((c for c in b.children if c.name.split("_")[-1] not in ("1",)), None); tip = (kid.matrix.translation if kid else b.tail); m = b.matrix; d = (tip - m.translation).normalized(); q = d.rotation_difference(Vector(way).normalized()); b.matrix = Matrix.Translation(m.translation) @ q.to_matrix().to_4x4() @ Matrix.Translation(-m.translation) @ m; bpy.context.view_layer.update()


def cast(name):
    path, pose, keep = CAST[name]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=G + path); rig = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    if rig:
        rig.animation_data_clear(); [setattr(b, "matrix_basis", Matrix()) for b in rig.pose.bones]; bpy.context.view_layer.update(); order = [b.name for b in rig.pose.bones]
        for b in sorted(pose, key=order.index): aim(rig, b, pose[b])
    parts = [o for o in bpy.data.objects if o.type == "MESH" and o.name != "Icosphere" and not o.hide_render]; print(name, [(o.name, len(o.data.polygons)) for o in parts]); dg = bpy.context.evaluated_depsgraph_get(); V, T, k = [], [], 0
    for o in parts:
        if any(w in o.name.lower() for w in ("hair", "lash", "brow", "eye", "fur", "cards", "far")): continue
        e = o.evaluated_get(dg); m = e.to_mesh(); m.calc_loop_triangles(); v = np.empty(len(m.vertices) * 3); m.vertices.foreach_get("co", v); v = v.reshape(-1, 3) @ np.array(o.matrix_world)[:3, :3].T + np.array(o.matrix_world)[:3, 3]; t = np.empty(len(m.loop_triangles) * 3, int); m.loop_triangles.foreach_get("vertices", t); V.append(v); T.append(t.reshape(-1, 3) + k); k += len(v)
    v, t = np.concatenate(V), np.concatenate(T); me = bpy.data.meshes.new("c"); me.from_pydata(v.tolist(), [], t.tolist()); ob = bpy.data.objects.new("c", me); bpy.context.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; [o.select_set(o == ob) for o in bpy.data.objects]
    for kind, kw in (("WELD", dict(merge_threshold=.0012)), ("DECIMATE", dict(ratio=min(1, keep / max(1, len(t)))))): m = ob.modifiers.new("m", kind); [setattr(m, a, b) for a, b in kw.items()]; bpy.ops.object.modifier_apply(modifier="m")
    if "risen" in path:          # 투구와 어깨에 자란 풀과 가시는 떼어 낸다
        import bmesh; bm = bmesh.new(); bm.from_mesh(ob.data); seen, gone = set(), []
        for q in bm.verts:
            if q in seen: continue
            part, todo = [], [q]; seen.add(q)
            while todo: a = todo.pop(); part.append(a); [(seen.add(b), todo.append(b)) for b in (e.other_vert(a) for e in a.link_edges) if b not in seen]
            if len(part) < 90 and max(a.co.z for a in part) > 1.45: gone += part
        bmesh.ops.delete(bm, geom=gone, context="VERTS"); bm.to_mesh(ob.data); bm.free()
    me = ob.data; me.calc_loop_triangles(); v = np.array([q.co[:] for q in me.vertices]); n = np.array([q.normal[:] for q in me.vertices]); t = np.array([q.vertices[:] for q in me.loop_triangles]); tree = __import__("mathutils").bvhtree.BVHTree.FromPolygons(v.tolist(), t.tolist())
    rng = np.random.default_rng(1); rays = rng.normal(size=(20, 3)); rays /= np.linalg.norm(rays, axis=1)[:, None]; ao = np.array([np.mean([tree.ray_cast(Vector(p + q * .012), Vector(r if r @ q > 0 else -r), .28)[0] is None for r in rays]) for p, q in zip(v, n)])
    v = np.stack([v[:, 0], v[:, 2] - v[:, 2].min(), -v[:, 1]], -1); n = np.stack([n[:, 0], n[:, 2], -n[:, 1]], -1); np.savez(f"{OUT}/lord_{name}.npz", v=v.astype(np.float32), t=t, n=n.astype(np.float32), shade=(.38 + .62 * ao ** 1.2).astype(np.float32)); print(name, len(t), v.min(0).round(2), v.max(0).round(2))


for n in sys.argv[1:] or CAST: cast(n)
