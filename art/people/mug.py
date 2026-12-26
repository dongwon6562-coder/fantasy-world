"""주점의 나무 술잔: 널을 둘러 쇠테로 조인 잔과 손잡이, 거품이 오른 맥주.

bv python mug.py    game/people/models/mug.glb. 바닥 가운데가 0, 손잡이는 +x 쪽이다
"""
import os

import bpy
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/people/models/mug.glb")
HIGH, N, STAVES = .132, 44, 11


def add(name, P, tile, close=True):
    """고리처럼 둘러 놓은 점들(h, w, 3)을 면으로 잇는다."""
    h, w = P.shape[:2]
    i = np.arange(h * w).reshape(h, w)
    F = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    along = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, 0], axis=0), axis=1))]
    across = np.linspace(0, 1, w) * np.linalg.norm(np.diff(P[h // 2], axis=0), axis=1).sum()
    uv = np.stack(np.broadcast_arrays(across[None] * tile, along[:, None] * tile), -1).reshape(-1, 2)
    me = bpy.data.meshes.new(name)
    me.from_pydata([(x, -z, y) for x, y, z in P.reshape(-1, 3)], [], F.tolist())
    layer = me.uv_layers.new()
    for lp in me.loops:
        layer.data[lp.index].uv = uv[lp.vertex_index]
    me.shade_smooth()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def turned(name, line, tile, seams=0.):
    """옆모습(반지름, 높이)을 한 바퀴 돌린다. seams만큼 널 사이가 팬다."""
    a = np.linspace(0, 2 * np.pi, N + 1)
    groove = 1 - seams * np.clip(1 - np.abs(((a * STAVES / (2 * np.pi)) % 1) - .5) * -2 - 1.72, 0, 1)
    P = np.array([[(r * g * np.cos(t), y, r * g * np.sin(t)) for t, g in zip(a, groove)] for r, y in line])
    return add(name, P[::-1], tile)


def sweep(name, path, wide, thick, tile):
    """길을 따라 네모난 단면을 민다."""
    path = np.array(path, float)
    way = np.gradient(path, axis=0)
    way /= np.linalg.norm(way, axis=1)[:, None]
    out = np.stack([way[:, 1], -way[:, 0], 0 * way[:, 0]], -1)
    a = np.linspace(0, 2 * np.pi, 13)
    c, s = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** .6, np.sign(np.sin(a)) * np.abs(np.sin(a)) ** .6
    P = path[:, None] + out[:, None] * (c * thick)[None, :, None] + np.array([0, 0, 1.]) * (s * wide)[None, :, None]
    return add(name, P, tile)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    r = lambda y: .0475 - .007 * y / HIGH
    side = [(.001, 0), (r(0) - .003, 0), (r(0), .003)] + [(r(y), y) for y in np.linspace(.01, HIGH - .004, 7)] + [(r(HIGH) - .002, HIGH), (r(HIGH) - .006, HIGH - .001), (r(HIGH) - .008, HIGH - .006), (r(.10) - .008, .10)]
    parts = [turned("wood__stave", side, 4., .035)]
    t = np.linspace(0, 1, 15)
    curve = np.stack([.040 + .046 * np.sin(np.pi * t) ** .55, .022 + .088 * t, 0 * t], -1)
    parts.append(sweep("wood__stave2", curve, .0085, .0055, 4.))
    bands = [turned(f"steel__string{k}", [(r(y) - .002, y - .0075), (r(y) + .0014, y - .007), (r(y + .001) + .0014, y + .007), (r(y) - .002, y + .0075)], 8.) for k, y in enumerate((.018, .108))]
    rng = np.random.default_rng(3)
    a = np.linspace(0, 2 * np.pi, N + 1)
    rings = []
    for k, q in enumerate(np.linspace(1, .02, 9)):
        bump = rng.normal(0, .0011, N + 1)
        bump[-1] = bump[0]
        rings.append(np.stack([(r(.12) - .0065) * q * np.cos(a), .119 + .005 * (1 - q ** 4) + bump, (r(.12) - .0065) * q * np.sin(a)], -1))
    add("foam", np.array(rings)[::-1], 9.)
    for group in (parts, bands):
        bpy.ops.object.select_all(action="DESELECT")
        for o in group:
            o.select_set(True)
        bpy.context.view_layer.objects.active = group[0]
        bpy.ops.object.join()
    bands[0].name = "steel__string"
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_materials="NONE", export_animations=False, export_yup=True)
    print(sum(len(o.data.polygons) * 2 for o in bpy.data.objects), "삼각형")


main()
