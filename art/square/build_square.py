"""마을 광장을 조립하고 빛을 구워 Godot용 glb로 내보낸다. 차례는 README.md에 있다.

/root/bv/bin/python build_square.py geometry | look <이름> <x,y,z> <x,y,z> [폭] | bake <sky|sun|lamp|daysky|daysun> <크기> <샘플>
골목(../alley)의 models와 geometry를 먼저 돌려 둔다. 두 곳은 서로의 그림자와 튕긴 빛을 받는다.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "../bakery"), os.path.join(HERE, "../alley")]
import bpy   # noqa: E402

import assemble as alley   # noqa: E402
import nature   # noqa: E402
import square   # noqa: E402
from cottage import footprint   # noqa: E402
from geo import fbm, noise   # noqa: E402

ROOT = os.environ.get("OUT_DIR", "/root/build")
OUT = ROOT + "/square"
GAME = os.path.join(HERE, "../../game/square")
LM = 2048


def placer(models):
    def for_builder(b):
        def put(name, pos, yaw=0.0, scale=1.0, tilt=None, color=(1, 1, 1, 1), group="props"):
            v, t, uv, g = (models[f"{name}_{k}"] for k in ("v", "t", "uv", "g"))
            v = v * scale
            if tilt is not None:
                v = v @ np.array(tilt, float).T
            v = v @ np.array([[np.cos(yaw), -np.sin(yaw), 0], [np.sin(yaw), np.cos(yaw), 0], [0, 0, 1]]).T + pos
            uvw = np.stack([uv[:, 0] % 1.0001, uv[:, 1] % 1.0001], -1)
            area = np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1).sum() / 2
            for faces, mat, size in ((t[~g], name, np.sqrt(area) * 1.05), (t[g], "lampglass", .1)):
                if len(faces):
                    b.parts.append(dict(mat=mat, v=v, f=faces, uv=uv, lm=uvw * size, density=1.0, c=np.tile(np.asarray(color, float), (len(v), 1)), group=group))
        return put
    return for_builder


def grow(f, m, flowers):
    """큰 나무, 담 밑의 풀, 돌 틈의 풀, 화분의 꽃, 담쟁이."""
    rng = np.random.default_rng(52)
    z = lambda x, y: square.slope(x, y)
    x, y = square.TREE
    nature.tree(f, "island_tree_01", (x, y, float(z(x, y)) - .08), 1.1, 1.75, 21, "oak", card=.5)
    P, near = [], []
    prints = [footprint(h) for h in square.HOUSES]

    def inside(px, py, margin):
        q = np.array([px, py])
        for c in prints:
            e = np.roll(c, -1, 0) - c
            d = e[:, 0] * (q[1] - c[:, 1]) - e[:, 1] * (q[0] - c[:, 0])
            if (d / np.linalg.norm(e, axis=1) > -margin).all():
                return True
        return abs(px - square.TOWER[0]) < 1.9 + margin and abs(py - square.TOWER[1]) < 1.9 + margin
    edge = []
    for c in prints:             # 집 밑을 따라
        for a, d in zip(c, np.roll(c, -1, 0)):
            n = int(np.linalg.norm(d - a) / .06)
            o = np.array([d[1] - a[1], a[0] - d[0]]) / np.linalg.norm(d - a)
            for t in rng.random(n):
                edge.append(a + (d - a) * t + o * (.10 + abs(rng.normal(0, .13))))
    for t in rng.random(560):    # 낮은 담 밑
        edge.append(np.array([-11.7 + 23.4 * t, -8.25 - abs(rng.normal(0, .14))]))
    for p in edge:
        q = noise(p[0] * .8, p[1] * .8, 31) * .5 + .5
        if square.X0 < p[0] < square.X1 and square.Y0 < p[1] < square.Y1 and not (abs(p[0]) < 1.5 and p[1] > -9) and rng.random() < .15 + .85 * q and not inside(*p, .05):
            P.append((*p, float(z(*p)) + .03))
            near.append(q)
    for t, r in zip(rng.uniform(0, 6.28, 90), rng.uniform(.3, .95, 90)):    # 나무 뿌리 둘레
        P.append((x + r * np.cos(t), y + r * np.sin(t), float(z(x, y)) + .03))
        near.append(.6)
    for _ in range(900):         # 돌 틈
        px, py = rng.uniform(square.X0, square.X1), rng.uniform(square.Y0, square.Y1)
        if square.dirt(px, py) > .25 and not inside(px, py, .1):
            P.append((px, py, float(z(px, py)) + .02))
            near.append(-1)
    P, near = np.array(P), np.array(near)
    which = np.where(near < 0, 0, np.where(rng.random(len(P)) < .2 + near * .35, 1, 2))
    names = {0: ["g_tiny"], 1: ["g_tall", "g_small", "g_mid"], 2: ["g_small", "b_a", "b_b", "g_tiny"]}
    for k, options in names.items():
        pick = rng.integers(0, len(options), len(P))
        for i, nm in enumerate(options):
            s = (which == k) & (pick == i)
            if s.any():
                f.scatter("grass_bermuda_01" if nm[0] == "b" else "grass_medium_01", m[nm], P[s], rng.uniform(0, 6.28, s.sum()), rng.uniform(1.1, 2.1, s.sum()), "grass", rng)
    side = P[near >= 0]
    for nm, mat, n, s in (("fern_b", "fern_02", 7, .75), ("celandine_a", "celandine_01", 34, 1.05), ("celandine_b", "celandine_01", 30, 1.05), ("dandelion", "dandelion_01", 9, 1.0), ("nettle", "nettle_plant", 9, 2.4), ("weed", "weed_plant_02", 8, 1.3)):
        q = side[rng.choice(len(side), n, replace=False)]
        f.scatter(mat, m[nm], q, rng.uniform(0, 6.28, n), rng.uniform(.75, 1.2, n) * s, "plants", rng, up=.55)
    f.scatter("periwinkle_plant", m["peri"], flowers, rng.uniform(0, 6.28, len(flowers)), rng.uniform(.9, 1.4, len(flowers)), "plants", rng, up=.4)
    # 담쟁이: 종탑의 앞면과 첫 집의 모서리
    tx, ty, hw = *square.TOWER, square.TOWER_W / 2
    up = lambda u, v: (np.stack([tx + u, np.full_like(u, ty + hw + .10 + .10 * np.clip(1 - v / 3, 0, 1).mean()), v], -1), np.tile([0, 1., .1], (len(u), 1)))
    nature.ivy(f, up, [(rng.normal(-1.45, .22), 0) for _ in range(20)], 105, rng, "ivy", bounds=lambda u, v: v < 5.2 and -1.8 < u < -.72 + .1 * v)
    h = square.HOUSES[0]
    from cottage import turned
    def corner(u, v):
        p = turned(np.stack([-u, np.full_like(u, h.L + .06), v], -1), h.at, h.yaw)
        return p, turned(np.tile([0, 1., .1], (len(u), 1)), (0, 0), h.yaw)
    nature.ivy(f, corner, [(rng.normal(.7, .35), 0) for _ in range(18)], 50, rng, "ivy", bounds=lambda u, v: v < 2.4 and 0 < u < 2.05)


def geometry():
    models = {**np.load(f"{ROOT}/models.npz"), **np.load(f"{ROOT}/inn/models.npz")}
    b, smokes, flowers = square.build(placer(models))
    f = nature.Foliage()
    grow(f, {k: alley.models_of(models, k) for k in alley.PLANTS}, flowers)
    print("texel", round(b.pack(LM, .02), 4))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cols = {}
    for cname, parts, static in (("static", b.parts, True), ("nature", f.parts, False)):
        c = cols[cname] = bpy.data.collections.new(cname)
        bpy.context.scene.collection.children.link(c)
        groups, tris = {}, {}
        for p in parts:
            mid = p["v"].mean(0)
            chunk = 0
            if p["group"] in ("street", "walls", "grass", "plants"):          # 안 보이는 구간을 건너뛸 수 있게 네모로 나눈다
                chunk = int((mid[0] - square.X0) // 6.3) * 10 + int((mid[1] - square.Y0) // 6.4)
            elif p["group"] == "stalls":
                chunk = int(np.argmin([np.hypot(mid[0] - s[1][0], mid[1] - s[1][1]) for s in square.STALLS]))
            groups.setdefault((p["mat"], p["group"], chunk), []).append(p)
        for (mat, g, k), ps in groups.items():
            alley.make_object(f"{mat}__{g}_{k}", ps, static, c)
            tris[mat] = tris.get(mat, 0) + sum(len(p["f" if static else "t"]) * (p["f"].shape[1] - 2 if static else 1) for p in ps)
        print(cname, sum(tris.values()), len(groups), tris)
    q, t = [], []

    def fence(points, low=-1, high=4):          # 세로로 선 벽
        points = [tuple(p[:2]) for p in points]
        for a, c in zip(points[:-1], points[1:]):
            n = sum(map(len, q))
            q.append(np.array([(*a, low), (*c, low), (*c, high), (*a, high)], float))
            t.extend([(n, n + 1, n + 2), (n, n + 2, n + 3)])
    ring = lambda x, y, r, n=12: [(x + r * np.cos(a), y + r * np.sin(a)) for a in np.linspace(0, 2 * np.pi, n + 1)]
    xs, ys = np.linspace(square.X0 - 3, square.X1 + 3, 12), np.linspace(square.Y0 - 3, square.Y1, 14)
    X, Y = np.meshgrid(xs, ys)
    n = sum(map(len, q))
    q.append(np.stack([X, Y, square.slope(X, Y) + .025], -1).reshape(-1, 3))
    i = np.arange(X.size).reshape(X.shape)
    t.extend((n + np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])).tolist())
    for h in square.HOUSES:
        c = footprint(h, .04)
        fence([*c, c[0]])
    tx, ty = square.TOWER
    r = square.TOWER_W / 2 + .15
    fence([(tx - r, ty - r), (tx + r, ty - r), (tx + r, ty + r), (tx - r, ty + r), (tx - r, ty - r)])
    fence([(-1.25, -7.6), (-1.25, -8.12), (-11.9, -8.12), (-11.9, -33.0), (12.1, -33.0), (12.1, -21.25)])
    fence([(12.1, -8.12), (1.25, -8.12), (1.25, -7.6)])       # 아랫마을 문의 북쪽 벽은 ../lower의 collision에 있다
    fence(ring(*square.WELL, 1.0))
    fence(ring(*square.TREE, 1.66, 8))
    for _, at, yaw, *_ in square.STALLS:
        fence(square.turned([[.86, -1.45, 0], [.86, 1.45, 0], [-.82, 1.45, 0], [-.82, -1.45, 0], [.86, -1.45, 0]], at, yaw))
    fence(square.turned([[-.95, -.7, 0], [1.75, -.7, 0], [1.75, .7, 0], [-.95, .7, 0], [-.95, -.7, 0]], (-8.9, -30.6), 38))
    fence(square.turned([[-.15, -.85, 0], [.15, -.85, 0], [.15, .85, 0], [-.15, .85, 0], [-.15, -.85, 0]], (-2.6, -29.2), 78))
    for x, y, r in ((8.9, -13.4, .42), (9.6, -14.1, .42), (-10.6, -23.6, .42), (10.9, -30.2, .42), (10.2, -30.7, .42), (-3.2, -9.0, .42), (8.7, -11.2, .5), (9.5, -18.7, .5), (6.9, -28.2, .5), (7.5, -28.5, .5), (-10.9, -12.6, .5)):
        fence(ring(x, y, r, 6))
    me = bpy.data.meshes.new("collision")
    me.from_pydata(np.concatenate(q).tolist(), [], t)
    c = bpy.data.collections.new("collision")
    bpy.context.scene.collection.children.link(c)
    c.objects.link(bpy.data.objects.new("collision", me))
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(GAME + "/models", exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/square.blend", compress=False)
    print("등불", square.LANTERNS)
    print("굴뚝", np.round(smokes, 2).tolist())
    for name in ("static", "nature", "collision"):
        for o in bpy.data.objects:
            o.select_set(o.name in bpy.data.collections[name].objects)
        bpy.ops.export_scene.gltf(filepath=f"{GAME}/models/{name}.glb", use_selection=True, export_format="GLB", export_tangents=False, export_image_format="NONE",
                                  export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_yup=True)
        print(name, os.path.getsize(f"{GAME}/models/{name}.glb") // 1024, "KB")


def look(shots):
    """모양만 빨리 본다: 빛깔을 대충 입혀 작게 그린다."""
    bpy.ops.wm.open_mainfile(filepath=f"{OUT}/square.blend")
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.max_bounces, sc.cycles.use_denoising = 12, 2, True
    sc.render.resolution_x, sc.render.resolution_y = 800, 450
    sc.view_settings.view_transform = "AgX"
    for o in bpy.data.collections["collision"].objects:
        o.hide_render = True
    for m in bpy.data.materials:
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        out, df = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeBsdfDiffuse")
        vc, mx = nt.nodes.new("ShaderNodeVertexColor"), nt.nodes.new("ShaderNodeVectorMath")
        vc.layer_name, mx.operation = "Color", "MULTIPLY"
        nt.links.new(vc.outputs[0], mx.inputs[0])
        leaf = m.name in alley.PLANTS or m.name in ("leafcard", "ivy") or m.name.startswith(("grass", "fern", "cel", "dand", "nett", "weed", "peri"))
        mx.inputs[1].default_value = (.05, .09, .02) if leaf else alley.ALBEDO.get(m.name, (.18, .13, .08))
        nt.links.new((mx if not leaf and m.name != "cobble" else mx).outputs[0], df.inputs[0]) if not leaf and m.name != "cobble" else setattr(df.inputs[0], "default_value", (*mx.inputs[1].default_value, 1))
        nt.links.new(df.outputs[0], out.inputs[0])
    w = sc.world = bpy.data.worlds.new("w")
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (.55, .7, 1, 1), .9
    l = bpy.data.lights.new("sun", "SUN")
    l.energy, l.angle = 4.0, .02
    o = bpy.data.objects.new("sun", l)
    o.rotation_euler = (np.radians(48), 0, np.radians(180 - 60))
    sc.collection.objects.link(o)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    from mathutils import Vector
    for s in shots:
        name, a, c, fov = (s.split(":") + ["70"])[:4]
        a, c = (Vector([float(x) for x in p.split(",")]) for p in (a, c))
        cam.location, cam.rotation_euler = a, (c - a).to_track_quat("-Z", "Y").to_euler()
        cam.data.angle = np.radians(float(fov))
        sc.render.filepath = f"{OUT}/look_{name}.jpg"
        sc.render.image_settings.file_format = "JPEG"
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    if sys.argv[1] == "geometry":
        geometry()
    elif sys.argv[1] == "look":
        look(sys.argv[2:])
    else:
        alley.bake(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), f"{OUT}/square.blend", OUT, f"{ROOT}/alley.blend")
