"""밀가루 자루: 밀가루가 든 덩어리에 삼베 통을 씌우고 목을 졸라 생기는 주름을 천 시뮬레이션으로 만든다.

/root/bv/bin/python sacks.py <0|1|2>   (결과: $OUT_DIR/sack_<번호>.npz)
"""
import os
import sys

import bpy
import numpy as np

OUT = os.environ.get("OUT_DIR", "/root/build/bakery")
AROUND, ROWS, FRAMES = 104, 78, 64


def fill(rng, radius, height, lean):
    """자루 속 밀가루: 아래가 퍼지고 어깨가 둥근 울퉁불퉁한 덩어리."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=5, radius=1)
    ob = bpy.context.object
    me = ob.data
    p = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", p)
    p = p.reshape(-1, 3)
    q = p / (np.abs(p) ** np.array([2.3, 2.3, 2.9])).sum(1, keepdims=True) ** (1 / 2.5)
    k = rng.uniform(-1, 1, (7, 3)) * 2.4
    lump = sum(np.sin(p @ w + i * 1.7) for i, w in enumerate(k)) * .014
    h = (q[:, 2] + 1) / 2
    wide = 1.0 + .07 * np.sin(np.pi * np.clip(h * 1.15, 0, 1)) - .30 * np.clip(h - .62, 0, 1) ** 1.5 * 2
    r = radius * wide * (1 + lump)
    me.vertices.foreach_set("co", np.stack([q[:, 0] * r + lean[0] * h, q[:, 1] * r + lean[1] * h,
                                            .008 + np.clip(h, 0, 1) * height * (1 + lump)], -1).ravel())
    ob.modifiers.new("c", "COLLISION")
    ob.collision.thickness_outer, ob.collision.cloth_friction = .003, 12


def simulate(seed, radius, height, neck, lean, drop):
    """neck은 졸라맬 높이의 비율. 통의 윗부분은 묶은 끈 위로 벌어진 자락이 된다."""
    rng = np.random.default_rng(seed)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.frame_end = FRAMES
    a = np.linspace(0, 2 * np.pi, AROUND, endpoint=False)
    z = np.linspace(0, height, ROWS)
    # 바닥은 둥근 원판, 옆은 통
    rings = [(radius * t, .002) for t in np.linspace(.08, .94, 11)] + [(radius, h + .012) for h in z]
    v = [(0, 0, .002)] + [(r * np.cos(t), r * np.sin(t), h) for r, h in rings for t in a]
    f = [(0, 1 + (i + 1) % AROUND, 1 + i) for i in range(AROUND)]
    for k in range(len(rings) - 1):
        o = 1 + k * AROUND
        f += [(o + i, o + (i + 1) % AROUND, o + AROUND + (i + 1) % AROUND, o + AROUND + i) for i in range(AROUND)]
    me = bpy.data.meshes.new("sack")
    me.from_pydata(v, [], f)
    ob = bpy.data.objects.new("sack", me)
    sc.collection.objects.link(ob)
    tie = 11 + int(ROWS * neck)
    ring = [1 + k * AROUND + i for k in (tie, tie + 1, tie + 2) for i in range(AROUND)]
    pin = ob.vertex_groups.new(name="pin")
    pin.add(ring, 1.0, "REPLACE")
    # 목이 점점 졸라지고 조금 내려앉는다
    ob.shape_key_add(name="Basis")
    key = ob.shape_key_add(name="tied")
    co = np.array(v)
    for i in ring:
        t = np.arctan2(co[i, 1], co[i, 0])
        r = .030 + .007 * np.sin(t * 9 + seed) + .004 * rng.random()
        key.data[i].co = (r * np.cos(t) + lean[0], r * np.sin(t) + lean[1], co[i, 2] - drop)
    key.value = 0
    key.keyframe_insert("value", frame=2)
    key.value = 1
    key.keyframe_insert("value", frame=42)
    cloth = ob.modifiers.new("cloth", "CLOTH")
    s = cloth.settings
    s.quality, s.mass = 7, .30
    s.tension_stiffness = s.compression_stiffness = 22
    s.shear_stiffness, s.bending_stiffness = 6, .25
    s.vertex_group_mass = "pin"
    s.effector_weights.gravity = 1.0
    c = cloth.collision_settings
    c.use_self_collision, c.self_distance_min, c.distance_min = True, .003, .004
    cloth.point_cache.frame_end = FRAMES
    bpy.ops.mesh.primitive_plane_add(size=4, location=(0, 0, 0))
    bpy.context.object.modifiers.new("c", "COLLISION")
    fill(rng, radius * .97, height * neck - drop - .035, lean)
    for fr in range(1, FRAMES + 1):
        sc.frame_set(fr)
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    out = np.array([p.co[:] for p in ev.to_mesh().vertices])
    # 격자 꼴로 돌려준다: (줄, 둘레 + 1, 3)
    grid = out[1:].reshape(len(rings), AROUND, 3)
    grid = np.concatenate([grid, grid[:, :1]], 1)
    print("sack", seed, out.min(0).round(3), out.max(0).round(3), "tie", grid[tie].mean(0).round(3))
    return grid[8:], tie - 8


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    k = int(sys.argv[1])
    grid, tie = simulate(*[(1, .215, .84, .80, (.02, .0), .11), (2, .20, .72, .79, (-.02, .03), .10),
                           (3, .235, .90, .82, (.03, -.03), .12)][k])
    np.savez_compressed(f"{OUT}/sack_{k}.npz", grid=grid, tie=tie)
