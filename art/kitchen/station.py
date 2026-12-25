"""여관 벽난로의 부엌살림과 나르는 짐을 만든다.

/root/bv/bin/python station.py             game/kitchen/models/{station,loads}.glb
이름은 <물건>__<재질>. 물건마다 자기 원점이 있다: 솥은 걸고리에 닿는 손잡이 꼭대기, 걸대는 벽에 박힌 기둥의 밑동,
칼과 국자는 자루 가운데(날은 +x, 칼날은 +y), 나머지는 바닥 가운데. Blender 좌표(z가 위)에서 만든다.
"""
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
for d in ("../bakery", "../alley"):
    sys.path.insert(0, os.path.join(HERE, d))
import assemble as alley   # noqa: E402
from geo import PH, Builder, fbm   # noqa: E402
from room import lathe   # noqa: E402

GAME = os.path.join(HERE, "../../game/kitchen/models")
SCANS = {"wooden_cutting_board": 700, "wooden_bowl_02": 1100, "wooden_spoon": 900, "wooden_bucket_01": 1900, "wooden_crate_01": 1500, "wicker_basket_01": 3600, "food_apple_01": 1000}


def scans():
    save = {}
    for model, target in SCANS.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=f"{PH}/mod/{model}/{model}.gltf")
        obs = [o for o in bpy.data.objects if o.type == "MESH"]
        total = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in obs)
        V, T, UV, off = [], [], [], 0
        for ob in obs:
            v, t, uv, _ = alley.decimated(ob, max(60, target * sum(len(p.vertices) - 2 for p in ob.data.polygons) / total))
            V.append(v), T.append(t + off), UV.append(uv)
            off += len(v)
        v = np.concatenate(V)
        v = v - [*((v[:, :2].min(0) + v[:, :2].max(0)) / 2), v[:, 2].min()]
        save[model] = v, np.concatenate(T), np.concatenate(UV)
        print(model, len(save[model][1]), np.ptp(v, 0).round(3))
    return save


def rod(b, group, mat, pts, r, n=10, tile=.4, color=(1, 1, 1, 1)):
    """둥근 쇠막대. r은 점마다 달라도 된다."""
    P = np.asarray(pts, float)
    T = np.gradient(P, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    X = np.cross(T[0], [.13, .97, .2])
    r = np.broadcast_to(np.asarray(r, float), len(P))
    a = np.linspace(0, 2 * np.pi, n + 1)
    G = []
    for i in range(len(P)):
        X = X - T[i] * (X @ T[i])
        X /= np.linalg.norm(X)
        Y = np.cross(T[i], X)
        G.append(P[i] + r[i] * (np.cos(a)[:, None] * X + np.sin(a)[:, None] * Y))
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    b.grid(mat, np.array(G), np.stack(np.broadcast_arrays(a[None] * r.mean() / tile, s[:, None] / tile), -1), color=color, group=group)


def build(d):
    b = Builder()
    rng = np.random.default_rng(4)

    def put(group, name, pos=(0, 0, 0), yaw=0.0, scale=1.0, tilt=None, color=(1, 1, 1, 1)):
        v, t, uv = d[name]
        v = v * scale
        if tilt is not None:
            v = v @ np.array(tilt, float).T
        R = np.array([[np.cos(yaw), -np.sin(yaw), 0], [np.sin(yaw), np.cos(yaw), 0], [0, 0, 1]])
        b.parts.append(dict(mat=name, v=v @ R.T + np.asarray(pos, float), f=t, uv=uv, lm=uv, density=1.0, c=np.tile(np.asarray(color, float), (len(v), 1)), group=group))
    wood = lambda k=.1, base=(1.25, 1.05, .85): (*np.array(base) * rng.uniform(1 - k, 1 + k), 1)
    # 도마를 올려 둔 작은 상: 판자 셋, 다리 넷, 가로대
    top, W, L = .80, .58, .64
    for i in range(3):
        y = (i - 1) * W / 3
        b.beam("timber", [-L / 2 + rng.uniform(-.008, .008), y, top - .022], [L / 2 + rng.uniform(-.008, .008), y, top - .022], W / 3 - .004, .044, seg=.08, seed=20 + i, tile=.7, wob=.002, chamfer=.007, color=wood(), group="table")
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.beam("timber", [sx * (L / 2 - .05), sy * (W / 2 - .05), 0], [sx * (L / 2 - .075), sy * (W / 2 - .07), top - .04], .055, .055, [1, 0, 0], seg=.12, seed=int(40 + sx * 3 + sy), tile=.7, wob=.003, chamfer=.009, color=wood(.1, (.95, .82, .70)), group="table")
        b.beam("timber", [sx * (L / 2 - .072), -W / 2 + .05, top - .085], [sx * (L / 2 - .072), W / 2 - .05, top - .085], .035, .08, seed=int(60 + sx), tile=.7, wob=.002, chamfer=.006, color=wood(.1, (.95, .82, .70)), group="table")
        b.beam("timber", [-L / 2 + .06, sx * (W / 2 - .062), top - .085], [L / 2 - .06, sx * (W / 2 - .062), top - .085], .03, .08, seed=int(70 + sx), tile=.7, wob=.002, chamfer=.006, color=wood(.1, (.95, .82, .70)), group="table")
    # 소금 통
    lathe(b, "clay", [0, 0, 0], [(0, .0), (.030, .0), (.036, .012), (.036, .045), (.030, .058), (.033, .064), (.029, .064), (.027, .056), (.030, .040), (.0, .040)], n=20, tile=.16, group="salt", color=(1.1, 1.0, .9, 1))
    n = 14
    x, y = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, n))
    k = np.maximum(np.abs(x), np.abs(y)) / np.maximum(np.hypot(x, y), 1e-6)
    x, y = x * k * .0295, y * k * .0295
    P = np.stack([x, y, .047 + .006 * (1 - (np.hypot(x, y) / .03)**2) + .0022 * fbm(x * 160, y * 160, 3)], -1)
    b.grid("salt", P, np.stack([x, y], -1) / .1, group="salt")
    # 솥: 배가 부른 무쇠 솥과 활 모양 손잡이. 바깥에서 테를 넘어 안바닥까지 한 줄로 돌린다
    H, z0 = .205, -.445
    out = [(.0, 0), (.055, .001), (.095, .010), (.130, .032), (.152, .066), (.160, .102), (.156, .140), (.145, .168), (.139, .182), (.147, .192), (.151, .199), (.149, H), (.142, H)]
    ins = [(.136, .199), (.133, .186), (.138, .166), (.148, .138), (.152, .102), (.144, .070), (.122, .040), (.088, .019), (.050, .011), (.0, .010)]
    for name, prof, color in (("pot", out, (1, 1, 1, 1)), ("potinside", [out[-1]] + ins, (.8, .8, .8, 1))):
        lathe(b, "iron", [0, 0, z0], prof, n=40, tile=.42, group=name, color=color)
    for z, r in ((.112, .1625), (.176, .1435)):       # 솥 몸의 띠
        a = np.linspace(0, 2 * np.pi, 41)
        rod(b, "pot", "iron", np.stack([np.cos(a) * r, np.sin(a) * r, np.full(41, z0 + z)], -1), .0035, 6)
    for i in range(3):
        q = i * 2.094 + .5
        rod(b, "pot", "iron", [[np.cos(q) * r, np.sin(q) * r, z0 + z] for r, z in ((.108, .022), (.122, .004), (.130, -.018), (.133, -.038))], [.017, .014, .011, .012], 10)
    t = np.linspace(0, np.pi, 25)
    rim = z0 + H - .012
    rod(b, "pot", "iron", np.stack([-np.cos(t) * .166, 0 * t, rim + np.sin(t)**.72 * (0 - rim)], -1), .0048 + .0018 * np.exp(-((t - np.pi / 2) / .3)**2), 8)
    for s in (-1, 1):
        q = np.linspace(-.5, 3.64, 12)
        rod(b, "pot", "iron", np.stack([s * (.152 + .015 * np.sin(q)), .013 * np.cos(q), np.full(12, rim)], -1), .0048, 8)
    # 걸대: 기둥, 가로대, 버팀쇠, 소용돌이 끝, 걸고리
    A = .555
    rod(b, "crane", "iron", [[0, 0, z] for z in np.linspace(.06, 1.0, 8)], .0165, 10)
    for z in (.16, .88):
        lathe(b, "iron", [0, 0, z - .02], [(.017, 0), (.028, .003), (.028, .037), (.017, .04)], n=14, tile=.4, group="cranewall")
        b.beam("iron", [0, 0, z], [.02, .11, z], .012, .030, seed=int(z * 10), tile=.4, wob=.001, chamfer=.003, group="cranewall")
    b.beam("iron", [-.012, 0, .962], [A + .02, 0, .962], .017, .034, seg=.08, seed=5, tile=.4, wob=.0008, chamfer=.003, group="crane")
    q = np.linspace(0, 1, 14)
    rod(b, "crane", "iron", np.stack([.40 * q**1.5, 0 * q, .52 + .425 * q**.75], -1), .0105, 8)
    q = np.linspace(0, 4.6, 18)
    rod(b, "crane", "iron", np.stack([A + .02 + .028 * np.sin(q) * (1 - q / 7), 0 * q, .962 + .028 - .028 * np.cos(q) * (1 - q / 9)], -1), .0062 * (1 - q / 9), 8)
    q = np.linspace(0, 1, 20)
    rod(b, "crane", "iron", np.stack([A - .02 + .020 * np.sin(q * 2 * np.pi), 0 * q, .985 - .098 * q + .0 * q], -1), .0052, 8)
    # 칼: 대장간에서 두드린 식칼. 날은 +x로 뻗고 칼날은 +y를 본다
    s = np.linspace(0, 1, 26)
    spine = -.012 + .010 * s**3
    edge = spine + .046 * np.minimum(1, (1 - s**7) * 1.0) * (1 - .10 * s) + .0005
    x = .058 + .185 * s
    th = .0015 * (1 - .6 * s)
    rows = []
    for f, z in ((0, 0), (.02, 1), (.5, .95), (.80, .7), (1, 0)):
        rows.append(np.stack([x, spine + (edge - spine) * f, th * z], -1))
    P = np.array(rows)
    M = P * [1, 1, -1]
    uv = np.stack([P[..., 0], P[..., 1]], -1) / .12
    b.grid("steel", P, uv, group="knife", flip=False, color=(1, 1, 1, 1))
    b.grid("steel", M, uv, group="knife", flip=True)
    rod(b, "knife", "steel", [[.046, -.004, 0], [.056, -.002, 0], [.066, .002, 0]], [.0075, .0065, .0035], 10, .1)
    t = np.linspace(-.062, .048, 14)
    rr = .0118 + .0022 * np.cos((t + .062) / .11 * 2 * np.pi) + .0008 * np.sin(t * 90)
    P = np.stack([t, -.002 + .003 * np.cos(t * 30), 0 * t], -1)
    rod(b, "knife", "timber", np.r_[[P[0] - [.003, 0, 0]], P, [P[-1] + [.002, 0, 0]]], np.r_[.002, rr, .004], 12, .35, (1.0, .78, .58, 1))
    for x0 in (-.035, .02):
        lathe(b, "steel", [x0, -.001, -.0132], [(.0, 0), (.0032, .0004), (.0032, .026), (0, .0264)], n=8, tile=.1, group="knife")
    # 국자 대신 긴 나무 주걱, 그릇, 도마
    v, t, uv = d["wooden_spoon"]
    ax = int(np.ptp(v, 0).argmax())
    if ax == 1:
        v = np.stack([v[:, 1], -v[:, 0], v[:, 2]], -1)
    wide = [np.ptp(v[(v[:, 0] > np.quantile(v[:, 0], a)) & (v[:, 0] <= np.quantile(v[:, 0], e)), 1]) for a, e in ((0, .2), (.8, 1))]
    if wide[0] > wide[1]:                      # 넓은 쪽이 +x로
        v = v * [-1, -1, 1]
    v = v * (.36 / np.ptp(v[:, 0]))
    v = v - [v[:, 0].min() + .085, (v[:, 1].min() + v[:, 1].max()) / 2, np.median(v[v[:, 0] < v[:, 0].min() + .15][:, 2])]
    b.parts.append(dict(mat="wooden_spoon", v=v, f=t, uv=uv, lm=uv, density=1., c=np.ones((len(v), 4)), group="spoon"))
    put("bowl", "wooden_bowl_02", scale=1.0)
    size = np.ptp(d["wooden_cutting_board"][0], 0)
    print("board", size, "bowl", np.ptp(d["wooden_bowl_02"][0], 0))
    put("board", "wooden_cutting_board", yaw=np.pi / 2 if size[1] > size[0] else 0, scale=.40 / max(size[:2]))
    # 짐: 물통, 못질한 나무 상자, 사과 바구니
    put("bucket", "wooden_bucket_01")
    c = d["wooden_crate_01"][0]
    k = .42 / np.ptp(c, 0)[:2].max()
    put("crate", "wooden_crate_01", scale=k, color=(1, .95, .88, 1))
    s = np.ptp(d["wicker_basket_01"][0], 0)
    k = .36 / s[:2].max()
    put("basket", "wicker_basket_01", scale=k)
    v, t, uv = d["food_apple_01"]
    d["food_apple_01"] = v - (v.min(0) + v.max(0)) / 2, t, uv
    for i in range(17):                                     # 바구니 안에 두 겹으로 담은 사과
        q = i * 2.4
        x, y = ((i % 4 - 1.5) * .074, (i // 4 - 1) * .073) if i < 12 else (((i - 12) % 3 - 1 + (i > 14) * .5) * .074, ((i - 12) // 3 - .5) * .072)
        put("apples", "food_apple_01", [x + .004 * np.cos(q), y + .004 * np.sin(q), .046 if i < 12 else .100], q, .92, [[1, 0, 0], [0, np.cos(q), -np.sin(q)], [0, np.sin(q), np.cos(q)]])
    return b


def export(b, name, groups):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sets = {}
    for p in b.parts:
        if p["group"] in groups:
            p["uv2"] = p["lm"]
            sets.setdefault((p["group"], p["mat"]), []).append(p)
    for (g, m), ps in sets.items():
        o = alley.make_object(f"{g}__{m}", ps, True, bpy.context.scene.collection)
        o.data.uv_layers.remove(o.data.uv_layers["Lightmap"])
        print(name, g, m, sum(len(p["f"]) * (p["f"].shape[1] - 2) for p in ps))
    bpy.ops.export_scene.gltf(filepath=f"{GAME}/{name}.glb", export_format="GLB", export_yup=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_animations=False, export_image_format="NONE")
    print(name, os.path.getsize(f"{GAME}/{name}.glb") // 1024, "KB")


if __name__ == "__main__":
    b = build(scans())
    loads = ("bucket", "crate", "basket", "apples")
    export(b, "station", {p["group"] for p in b.parts} - set(loads))
    export(b, "loads", loads)
