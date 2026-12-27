"""축제의 악기: 북과 피리. 이졸데의 류트(art/people/lute.py)와 같은 나무 재질을 입는다.

bv python instruments.py    game/events/models/drum.glb, flute.glb
북은 +z가 가죽, 가운데가 0. 피리는 불는 구멍이 0이고 -x로 뻗는다.
"""
import os

import bpy
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/events/models")


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def turn(name, rows, n=32, axis="z", hollow=False, uv=.6):
    """[높이, 반지름]을 돌려 만든 모양. axis가 x면 -x로 뻗는다."""
    P = np.array(rows, float)
    a = np.linspace(0, 2 * np.pi, n + 1)
    h, r = P[:, 0, None], P[:, 1, None]
    X, Y, H = r * np.cos(a), r * np.sin(a), np.broadcast_to(h, (len(P), n + 1))
    V = np.stack([X, Y, H], -1) if axis == "z" else np.stack([-H, X, Y], -1)
    along = np.concatenate([[0], np.cumsum(np.hypot(np.diff(P[:, 0]), np.diff(P[:, 1])))])
    UV = np.stack(np.broadcast_arrays(a[None] * max(P[:, 1].max(), .02) * uv, along[:, None] * uv), -1)
    i = np.arange(len(P) * (n + 1)).reshape(len(P), n + 1)
    F = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    if axis == "x":
        F = F[:, ::-1]
    me = bpy.data.meshes.new(name)
    me.from_pydata([(x, -z, y) for x, y, z in V.reshape(-1, 3).tolist()], [], F.tolist())      # 게임의 y 위, z 앞으로 나가게
    layer = me.uv_layers.new()
    flat = UV.reshape(-1, 2)
    for lp in me.loops:
        layer.data[lp.index].uv = flat[lp.vertex_index]
    me.shade_smooth()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def out(name):
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB", export_materials="NONE", export_animations=False, export_yup=True)
    print(name, os.path.getsize(f"{OUT}/{name}.glb") // 1024, "KB", sum(len(o.data.polygons) for o in bpy.data.objects))


def drum():
    start()
    R = .205
    turn("wood__back", [(-.05, R - .012), (-.05, R), (-.046, R + .004), (.040, R + .004), (.046, R + .001), (.048, R - .010), (-.05, R - .012)], 48)
    turn("wood__skin", [(.049, R - .004), (.050, R * .7), (.050, .001)], 40, uv=1.2)               # 가죽
    turn("wood__skin2", [(.020, R + .0055), (.049, R + .0055), (.050, R - .002)], 48, uv=1.2)       # 테로 넘긴 가죽
    for z in (.012,):
        turn("wood__dark", [(z - .006, R + .005), (z - .006, R + .009), (z + .006, R + .009), (z + .006, R + .005)], 48)
    # 채: 손잡이가 -y 쪽
    turn("wood__stick", [(-.13, .0), (-.13, .008), (-.06, .006), (.07, .0055), (.085, .010), (.10, .014), (.115, .010), (.12, .0)], 12)
    out("drum")


def flute():
    start()
    turn("wood__neck", [(-.060, .0), (-.060, .0105), (-.052, .0125), (-.02, .0118), (.02, .0116), (.20, .0112), (.36, .0102), (.42, .0105), (.432, .0125), (.440, .0118), (.440, .006), (.41, .006)], 18, "x")
    for i, at in enumerate((-.035, .10, .30)):
        turn(f"wood__dark{i}", [(at - .006, .0118), (at - .005, .0136), (at + .005, .0136), (at + .006, .0116)], 18, "x")
    out("flute")


if __name__ == "__main__":
    drum()
    flute()
