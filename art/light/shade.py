"""배경의 그림자만 드리우는 가벼운 모형을 만든다.

사용: python shade.py alley | square | lower | city   (static.glb를 읽어 같은 폴더에 shade.glb를 쓴다)
이어진 조각마다 볼록한 것(들보, 널빤지, 술통)은 껍데기로 바꾸고, 울퉁불퉁한 것(돌벽)은 줄인다.
"""
import os
import sys

import bpy
import bmesh   # bpy를 먼저 불러야 찾을 수 있다
import numpy as np

PLACE = sys.argv[-1]
FOLDER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game", PLACE, "models")
# game/alley/alley.gd의 _dress에서 그림자를 드리우지 않는 것
NO_SHADE = {"tile", "glass", "lampglass", "land", "castle", "cobble", "food_apple_01", "yellow_onion", "wicker_basket_01", "ceramic_pot",
            "wooden_bowl_02", "carved_wooden_plate", "brass_pot_01", "iron", "rope", "water", "dark", "soil", "ember", "linen", "roofing", "pool"}
KEEP = 0.14      # 돌벽처럼 볼록하지 않은 조각에 남기는 삼각형의 비율
FULL = 1.35      # 껍데기의 부피가 원래의 이 배를 넘으면 볼록하다고 보지 않는다
FLAT = 12        # 면이 이만큼뿐인 열린 조각은 그대로 둔다
SMALL = 0.30     # 이보다 작은 조각은 늘 껍데기로 바꾼다(미터)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=f"{FOLDER}/static.glb")
before = after = 0
for ob in [o for o in bpy.data.objects if o.type == "MESH"]:
    key, group = ob.name.split("__")[0], ob.name.split("__")[1].split("_")[0]
    count = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if key in NO_SHADE or group in ("far", "street", "wallback", "indoor", "door", "shut") or "door" in group or (key == "stone" and group == "walls") or count < 300:
        bpy.data.objects.remove(ob)
        continue
    before += count
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0008)
    bm.verts.ensure_lookup_table()
    seen, out = set(), bmesh.new()
    rough = []
    for first in bm.verts:
        if first.index in seen:
            continue
        stack, part = [first], []
        seen.add(first.index)
        while stack:
            v = stack.pop()
            part.append(v)
            for e in v.link_edges:
                w = e.other_vert(v)
                if w.index not in seen:
                    seen.add(w.index)
                    stack.append(w)
        faces = {f for v in part for f in v.link_faces}
        if len(faces) < 4:
            rough.append((part, faces))
            continue
        P = np.array([v.co for v in part])
        size = np.ptp(P, 0).max()
        c = P.mean(0)
        volume = abs(sum(np.dot(np.array(f.verts[0].co) - c, np.cross(np.array(f.verts[i].co) - c, np.array(f.verts[i + 1].co) - c)) for f in faces for i in range(1, len(f.verts) - 1))) / 6
        one = bmesh.new()
        for p in P:
            one.verts.new(p)
        res = bmesh.ops.convex_hull(one, input=one.verts)
        bmesh.ops.delete(one, geom=[v for v in one.verts if not v.link_faces], context="VERTS")
        hull = abs(one.calc_volume())
        if len(one.faces) and (size < SMALL or (volume > 0 and hull / volume < FULL)):
            if len(one.faces) > 20:
                bmesh.ops.dissolve_limit(one, angle_limit=0.45, verts=one.verts, edges=one.edges)
                bmesh.ops.triangulate(one, faces=one.faces)
            m = {v: out.verts.new(v.co) for v in one.verts}
            for f in one.faces:
                try:
                    out.faces.new([m[v] for v in f.verts])
                except ValueError:   # 겹친 면
                    pass
        else:
            rough.append((part, faces))
        one.free()
    for part, faces in [r for r in rough if len(r[1]) <= FLAT]:      # 지붕 밑의 판자처럼 몇 장뿐인 면은 줄이면 구멍이 난다
        m = {v: out.verts.new(v.co) for v in part}
        for f in faces:
            out.faces.new([m[v] for v in f.verts])
    rough = [r for r in rough if len(r[1]) > FLAT]
    if rough:
        rest = bmesh.new()
        m = {}
        for part, faces in rough:
            for f in faces:
                for v in f.verts:
                    if v not in m:
                        m[v] = rest.verts.new(v.co)
                try:
                    rest.faces.new([m[v] for v in f.verts])
                except ValueError:
                    pass
        me = bpy.data.meshes.new("r")
        rest.to_mesh(me)
        o2 = bpy.data.objects.new("r", me)
        bpy.context.collection.objects.link(o2)
        md = o2.modifiers.new("d", "DECIMATE")
        md.ratio = KEEP
        ev = o2.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        out.from_mesh(ev)
        bpy.data.objects.remove(o2)
    name = ob.name
    me = bpy.data.meshes.new(name)
    out.to_mesh(me)
    ob.data = me
    n = sum(len(p.vertices) - 2 for p in me.polygons)
    after += n
    print(f"{name:42s} {count:6d} -> {n}")
    bm.free(), out.free()
print("합", before, "->", after)
bpy.ops.export_scene.gltf(filepath=f"{FOLDER}/shade.glb", export_format="GLB", export_normals=False, export_texcoords=False, export_materials="NONE", export_animations=False, export_yup=True)
