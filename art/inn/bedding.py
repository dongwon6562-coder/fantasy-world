"""내 방 침대의 이부자리: 짚을 넣은 요, 그 위에 떨어뜨린 홑이불과 담요, 베개. 천 시뮬레이션으로 자연스러운 주름을 만든다.

/root/bv/bin/python bedding.py      (결과: $OUT_DIR/bedding.npz, 침대 가운데가 원점, 머리 쪽이 +y, 요의 바닥이 z = 0)
"""
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../alley"))
from geo import fbm   # noqa: E402

OUT = os.environ.get("OUT_DIR", "/root/build/inn")
W, LONG, THICK = .98, 1.92, .20      # 요


def grid_object(name, P, flip=False):
    r, c = P.shape[:2]
    i = np.arange(r * c).reshape(r, c)
    f = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    f = f[:, ::-1] if flip else f
    me = bpy.data.meshes.new(name)
    me.from_pydata(P.reshape(-1, 3).tolist(), [], f.tolist())
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def solid(ob, friction=14, thick=.004):
    ob.modifiers.new("c", "COLLISION")
    ob.collision.thickness_outer, ob.collision.cloth_friction = thick, friction


def cushion(w, l, h, n, m, lump, seed, power=.42):
    """모서리가 눌린 폭신한 덩어리. 위아래 면을 하나의 고리로 잇는다."""
    a = np.linspace(-np.pi, np.pi, 2 * n + 1)
    t = np.linspace(-1, 1, m)
    A, T = np.meshgrid(a, t)
    s = lambda v, p: np.sign(v) * np.abs(v) ** p
    end = np.clip(1 - np.abs(T) ** 7, 0, 1) ** .5
    x = s(np.cos(A), power) * w / 2 * (1 - .05 * np.abs(T) ** 4)
    z = s(np.sin(A), .8) * h / 2 * end
    z = z * (1 + lump * fbm(x * 5 + seed, T * l * 2.6, seed) * (z > 0))
    return np.stack([x, T * l / 2, z + h / 2], -1)


def drape(name, P, frames, mass, bend, shrink=0.0):
    ob = grid_object(name, P)
    m = ob.modifiers.new("cloth", "CLOTH")
    s = m.settings
    s.quality, s.mass, s.air_damping = 8, mass, 1.5
    s.tension_stiffness = s.compression_stiffness = 18
    s.shear_stiffness, s.bending_stiffness = 6, bend
    s.shrink_min = shrink
    c = m.collision_settings
    c.use_self_collision, c.self_distance_min, c.distance_min = True, .004, .005
    m.point_cache.frame_end = frames
    return ob


def settle(ob, frames, shape):
    sc = bpy.context.scene
    sc.frame_end = frames
    for fr in range(1, frames + 1):
        sc.frame_set(fr)
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    out = np.array([v.co[:] for v in ev.to_mesh().vertices]).reshape(*shape, 3)
    ob.modifiers.clear()
    for v, p in zip(ob.data.vertices, out.reshape(-1, 3)):
        v.co = p
    solid(ob)
    sc.frame_set(1)
    return out


def sheet(x0, x1, y0, y1, z, res, seed):
    x, y = np.meshgrid(np.arange(x0, x1 + res / 2, res), np.arange(y0, y1 + res / 2, res))
    return np.stack([x + .012 * fbm(x * 3, y * 3, seed), y + .012 * fbm(x * 3 + 9, y * 3, seed), z + .03 * fbm(x * 4, y * 4, seed + 5)], -1)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    out = {}
    mat = cushion(W, LONG, THICK, 22, 40, .26, 4)
    pil = cushion(.66, .40, .17, 20, 26, .22, 9, .62)
    # 베개는 가운데가 눌려 있고 머리판에 조금 기댄다
    pil[..., 2] -= .035 * np.exp(-((pil[..., 0] / .16) ** 2 + (pil[..., 1] / .12) ** 2)) * (pil[..., 2] > .07)
    tilt = np.radians(14)
    y, z = pil[..., 1].copy(), pil[..., 2].copy()
    pil[..., 1], pil[..., 2] = y * np.cos(tilt) - z * np.sin(tilt) + LONG / 2 - .20, y * np.sin(tilt) + z * np.cos(tilt) + THICK + .035
    out["mattress"], out["pillow"] = mat, pil
    solid(grid_object("mattress", mat, True))
    box = bpy.data.meshes.new("frame")       # 침대 틀. 이불자락이 그 밖으로 늘어진다
    e = [(-W / 2 - .05, W / 2 + .05), (-LONG / 2 - .03, LONG / 2 + .03), (-.30, .07)]
    v = [(e[0][i], e[1][j], e[2][k]) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    box.from_pydata(v, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    ob = bpy.data.objects.new("frame", box)
    bpy.context.scene.collection.objects.link(ob)
    solid(ob)
    P = sheet(-.72, .72, -.95, .93, THICK + .035, .026, 1)
    out["sheet"] = settle(drape("sheet", P, 60, .22, .10, -.05), 60, P.shape[:2])
    P = sheet(-.84, .84, -1.06, .36, THICK + .10, .026, 2)
    out["blanket"] = settle(drape("blanket", P, 70, .45, .7, -.055), 70, P.shape[:2])
    P = sheet(-.74, .74, .14, .42, THICK + .15, .024, 3)
    out["fold"] = settle(drape("fold", P, 50, .22, .10, -.06), 50, P.shape[:2])
    np.savez_compressed(f"{OUT}/bedding.npz", **out)
    print({k: (a.shape, a.reshape(-1, 3).min(0).round(2).tolist(), a.reshape(-1, 3).max(0).round(2).tolist()) for k, a in out.items()})


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    main()
