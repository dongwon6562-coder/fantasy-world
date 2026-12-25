"""시장 가판에 쌓아 둔 채소와 약초. 골라 살 수 있는 것이라 가판과 따로 만든다.

/root/bv/bin/python market.py              game/kitchen/models/market.glb   (food.py glb 다음에)
원점은 무더기를 담는 바구니의 밑바닥(당근은 상자 뚜껑) 가운데. Blender 좌표(z가 위)에서 만든다.
"""
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import station   # noqa: E402
from station import alley, Builder   # noqa: E402
from food import thyme, turned   # noqa: E402

GAME = station.GAME
WHOLE = {"onion": ("yellow_onion", 230), "apple": ("food_apple_01", 220), "root": ("food_ginger_01", 260)}      # 스캔과 삼각형 수


def wholes():
    save = {}
    for kind, (model, target) in WHOLE.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=f"{station.PH}/mod/{model}/{model}.gltf")
        ob = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.polygons))
        v, t, uv, _ = alley.decimated(ob, target)
        if kind == "root":
            k = int(np.ptp(v, 0).argmax())
            v = v[:, [k, (k + 1) % 3, (k + 2) % 3]]
            v = v * .135 / np.ptp(v[:, 0])
        save[kind] = v - (v.min(0) + v.max(0)) / 2, t, uv
    bpy.ops.wm.read_factory_settings(use_empty=True)       # 멀리서 보는 것이라 나르는 바구니보다 성기다
    bpy.ops.import_scene.gltf(filepath=f"{station.PH}/mod/wicker_basket_01/wicker_basket_01.gltf")
    v, t, uv, _ = alley.decimated(max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.polygons)), 1760)
    v = v - [*((v[:, :2].min(0) + v[:, :2].max(0)) / 2), v[:, 2].min()]
    save["wicker_basket_01"] = v * .36 / np.ptp(v, 0)[:2].max(), t, uv
    t = np.linspace(0, 1, 9)                               # food.py의 당근과 순무를 성기게 다시 깎는다
    save["carrot"] = turned(np.r_[[[-.098, .0004], [-.095, .009]], np.c_[-.093 + .180 * t, .0205 * (1 - t**2.6)**.55 * (1 - .52 * t) + .0012 * np.sin(t * 40)][:-1], [[.088, .0004]]], 11, .035, 1)
    a = np.linspace(0, np.pi, 10)
    save["turnip"] = turned(np.r_[[[-.040, .0004], [-.039, .008]], np.c_[-.033 * np.cos(a), .040 * np.sin(a)**.80 + .0025][:-1], [[.039, .0045], [.066, .0003]]], 13, .035, 4)
    return save


def rot(ax, a):
    c, s = np.cos(a), np.sin(a)
    i, j = [(1, 2), (2, 0), (0, 1)][ax]
    R = np.eye(3)
    R[i, i] = R[j, j] = c
    R[i, j], R[j, i] = -s, s
    return R


FLOOR = .062                     # 바구니에 깐 천의 바닥 높이


def cloth():
    """바구니 안에 두른 거친 천. 성긴 바구니 틈으로 속이 비어 보이지 않게 한다"""
    n, rng = 44, np.random.default_rng(5)
    a = np.arange(n) / n * 2 * np.pi
    e = 2 / 7.                                              # 모서리가 둥근 네모
    ring = np.c_[.176 * np.sign(np.cos(a)) * np.abs(np.cos(a))**e, .134 * np.sign(np.sin(a)) * np.abs(np.sin(a))**e]
    fold = np.convolve(np.tile(rng.normal(0, 1, n), 3), [.3, .6, .3], "same")[n:2 * n]
    rows = [(.05, FLOOR, 0, 1), (.55, FLOOR, 0, 1), (.90, FLOOR, 0, .8), (.925, .006, .1, .8), (.94, .040, .2, .85), (.955, .070, .3, .9), (.972, .100, .6, 1.0)]
    v = np.concatenate([np.c_[ring * (k + .010 * w * fold[:, None]), np.full(n, z) + .0035 * w * np.roll(fold, 3)] for k, z, w, _ in rows])
    c = np.concatenate([np.repeat(np.clip(g + .05 * w * fold, .5, 1.1)[:, None], 3, 1) for _, _, w, g in rows])
    f = []
    for r in range(len(rows) - 1):
        for i in range(n):
            j = (i + 1) % n
            f += [[r * n + i, r * n + n + i, r * n + n + j], [r * n + i, r * n + n + j, r * n + j]]
    return v, np.array(f), np.c_[c, np.ones(len(c))]


def build(d):
    b = Builder()
    rng = np.random.default_rng(12)

    def put(group, kind, at, R, s=1.0):
        v, t, uv = d[kind]
        k = rng.uniform(.86, 1.10)
        b.parts.append(dict(mat=kind, v=v * s @ R.T + np.asarray(at, float), f=t, uv=uv, lm=uv, density=1., c=np.tile([k, k, k, 1.], (len(v), 1)), group=group))
    v, t, uv = d["wicker_basket_01"]
    b.parts.append(dict(mat="wicker_basket_01", v=v, f=t, uv=uv, lm=uv, density=1., c=np.ones((len(v), 4)), group="basket"))
    v, t, c = cloth()
    b.parts.append(dict(mat="sack", v=v, f=t, uv=np.c_[v[:, 0] + v[:, 2], v[:, 1] + v[:, 2]] * 3, lm=v[:, :2] * 0, density=1., c=c, group="basket"))
    for group, kind in (("apples", "apple"), ("onions", "onion"), ("turnips", "turnip")):       # 천 위에 네 줄, 그 위에 소복이
        tall = np.sort(np.ptp(d[kind][0], 0))[1]
        for i in range(18):
            low = i < 12
            x, y = ((i % 4 - 1.5) * .073, (i // 4 - 1) * .071) if low else (((i - 12) % 3 - 1) * .071, ((i - 12) // 3 - .5) * .070)
            at = [x + rng.normal(0, .005), y + rng.normal(0, .004), FLOOR + tall * (.44 if low else 1.12) + rng.normal(0, .003)]
            put(group, kind, at, rot(2, i * 2.4) @ (rot(1, rng.uniform(.7, 1.5)) if kind == "turnip" else rot(0, rng.uniform(-.7, .7))), rng.uniform(.88, 1.0))
    L = np.ptp(d["carrot"][0], 0)
    for i in range(17):                                    # 상자 위에 나란히 눕힌 당근
        row = 0 if i < 8 else 1 if i < 14 else 2
        j, m = (i, 8) if row == 0 else (i - 8, 6) if row == 1 else (i - 14, 3)
        turn = np.pi * (j % 2) + rng.normal(0, .07)
        put("carrots", "carrot", [rng.normal(0, .012), (j - (m - 1) / 2) * .040, L[2] * .5 + row * .026], rot(2, turn) @ rot(0, rng.uniform(0, 6)), rng.uniform(.9, 1.08))
    for i in range(20):                                    # 손가락처럼 갈라진 쓴 뿌리
        r, a = .120 * np.sqrt((i + .5) / 20), i * 2.4
        put("roots", "root", [r * np.cos(a) * 1.1, r * np.sin(a) * .8, FLOOR + .018 + .045 * (1 - (r / .13)**2)], rot(2, a * 1.7) @ rot(0, rng.uniform(-.5, .5)), rng.uniform(.75, .95))
    V, F, C, _ = thyme()
    V = V - [*((V[:, :2].min(0) + V[:, :2].max(0)) / 2), 0]
    keep = np.arange(len(F)) % 9 < 2                      # 멀리서 보니 잎을 덜어 낸다
    for i in range(12):
        r, a = .105 * np.sqrt((i + .5) / 12), i * 2.4
        R = rot(2, a) @ rot(1, rng.uniform(-.9, -.3))      # 끝이 밖으로 벌어지게 꽂는다
        b.parts.append(dict(mat="thyme", v=V * 1.45 @ R.T + [r * np.cos(a) * 1.35, r * np.sin(a), .068 + rng.uniform(0, .02)], f=F[keep], uv=V[:, :2] * 0, lm=V[:, :2] * 0, density=1., c=np.concatenate([np.repeat(C, 1, 0) * rng.uniform(.8, 1.2), np.ones((len(C), 1))], 1), group="herbs"))
    return b


if __name__ == "__main__":
    b = build(wholes())
    station.export(b, "market", ("apples", "onions", "carrots", "turnips", "roots", "herbs", "basket"))
