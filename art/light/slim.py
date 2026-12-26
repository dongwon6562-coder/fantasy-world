"""배경 모형에서 작은 소품과 기와의 삼각형을 덜어 낸다. 라이트맵 자리(UV2)는 그대로 지킨다.

사용: python slim.py alley | square | lower   (static.glb를 고쳐 쓴다. assemble.py나 build_square.py 다음에 한 번만. 이미 덜어 낸 부품은 건너뛴다)
"""
import math
import os
import sys

import bpy

PLACE = sys.argv[-1]
FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game", PLACE, "models/static.glb")
KEEP = {   # 남기는 비율. 재질의 요철이 자잘한 모양을 대신하는 것들. 술통은 줄이면 테두리가 깨진다
    "tile": .50, "wooden_lantern_01": .35, "wicker_basket_01": .40, "yellow_onion": .40, "food_apple_01": .45, 
    "wooden_crate_01": .50, "planter_box_01": .45, "wooden_bucket_01": .50, "wooden_bowl_02": .50, "ceramic_pot": .55, "wooden_stool_01": .60,
}
if PLACE == "city":       # 도시는 넓어서 벽의 자잘한 굴곡까지 덜어 낸다. 요철은 재질이 맡는다
    KEEP.update({"plaster": .26, "stone": .50, "stone2": .55, "rock": .60, "timber": .62, "roofing": .60, "cobble": .62, "plank": .70, "linen": .60, "iron": .70})
HIGH = {"belfry": .34, "walls": .45, "castle": .60, "keep": .55}      # 가까이 갈 수 없는 묶음

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=FILE)
before = after = 0
for ob in [o for o in bpy.data.objects if o.type == "MESH"]:
    count = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    before += count
    ratio = KEEP.get(ob.name.split("__")[0])
    if PLACE == "city" and ob.name.split("__")[1].rsplit("_", 1)[0] in HIGH:
        ratio = min(ratio or 1, HIGH[ob.name.split("__")[1].rsplit("_", 1)[0]])
    if ratio and not ob.get("slim"):
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        weld = ob.modifiers.new("w", "WELD")   # 법선 때문에 갈라진 점을 붙여야 틈이 벌어지지 않는다
        weld.merge_threshold = 1e-5
        md = ob.modifiers.new("d", "DECIMATE")
        md.ratio = ratio
        for name in ("w", "d"):
            bpy.ops.object.modifier_apply(modifier=name)
        if ob.data.has_custom_normals:
            bpy.ops.mesh.customdata_custom_splitnormals_clear()
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(42), keep_sharp_edges=False)
        ob.select_set(False)
        ob["slim"] = 1
        now = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        print(f"{ob.name:40s} {count:6d} -> {now}")
        count = now
    after += count
print("합", before, "->", after)
bpy.ops.export_scene.gltf(filepath=FILE, export_format="GLB", export_tangents=False, export_image_format="NONE", export_animations=False, export_yup=True, export_extras=True,
                          export_vertex_color="ACTIVE", export_all_vertex_colors=False)
