"""성 아래 도시를 조립하고 빛을 구워 Godot용 glb로 내보낸다. 차례는 README.md에 있다.

/root/bv/bin/python build_city.py geometry | look <이름>:<눈>:<볼 곳>[:각도] ... | bake <sky|sun|lamp|stall|daysky|daysun> <크기> <샘플>
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE] + [os.path.join(HERE, p) for p in ("../lower", "../square", "../bakery", "../forest", "../alley")]
import bpy   # noqa: E402

import assemble as alley   # noqa: E402
import build_lower as BL   # noqa: E402
import nature   # noqa: E402
import town as C   # noqa: E402
import town_plan as T   # noqa: E402
from build_square import placer   # noqa: E402
from cottage import footprint   # noqa: E402
from geo import fbm, noise   # noqa: E402

ROOT = os.environ.get("OUT_DIR", "/root/build")
OUT = ROOT + "/city"
GAME = os.path.join(HERE, "../../game/city")
LM = 3072
ALBEDO = {**BL.ALBEDO, "roofing": (.26, .14, .095), "pool": (.05, .07, .07), "crust": (.38, .19, .08), "crust_long": (.38, .19, .08)}


def soil(b):
    """해자 밖의 들과 집들 뒤의 땅. 정점 색의 뜻은 아랫마을과 같다."""
    def patch(xs, ys, baked):
        X, Y = np.meshgrid(xs, ys)
        z = T.ground_at(X, Y)
        d, _ = T.road_at(X, Y)
        dirt = T.smooth(2.1, 1.2, d + .5 * fbm(X * .7, Y * .7, 311)) * (Y < 152)
        dirt = np.maximum(dirt, T.smooth(160, 163, Y) * (.75 + .3 * fbm(X * .3, Y * .3, 5)))
        dirt = np.maximum(dirt, T.smooth(.8, 2.0, np.minimum(Y - T.MOAT[0], T.MOAT[1] - Y)))
        a = np.zeros_like(X)
        if baked:
            a = np.clip(np.minimum(np.minimum(X - xs[0], xs[-1] - X) / 5, (Y - ys[0]) / 4), 0, 1)
        c = np.stack([np.clip(dirt, 0, 1), dirt * 0, .5 + .5 * fbm(X * .22, Y * .22, 331, 3), a], -1)
        b.grid("soil", np.stack([X, Y, z], -1), np.stack([X, Y], -1) / 1.9, np.stack([X, Y], -1) if baked else np.zeros((*X.shape, 2)), c, group="soil", density=.30 if baked else 1.0)
    n = lambda a, c, s: np.linspace(a, c, max(2, int(round((c - a) / s)) + 1))
    x0, x1, y0, y1 = T.WALLS
    g = T.AXIS
    patch(n(g - 13, g + 13, .4), n(140, T.GATE[0], .4), True)
    patch(n(x0 - 26, g - 13, 1.6), n(137, 166, 1.0), False)
    patch(n(g + 13, x1 + 26, 1.6), n(137, 166, 1.0), False)
    patch(n(g - 13, g + 13, 1.0), n(137, 140, 1.0), False)
    for xs, ys in ((n(x0, -15.5, 3), n(166, y1, 3)), (n(-6.0, x1, 3), n(166, y1, 3)), (n(-15.5, -6.0, 3), n(252, y1, 3)),
                   (n(x0 - 26, x0, 3), n(166, y1, 4)), (n(x1, x1 + 26, 3), n(166, y1, 4))):
        patch(xs, ys, False)
    # 해자의 물
    for a, c in ((x0 - 10, g - 2.72), (g - 2.72, g + 2.72), (g + 2.72, x1 + 10)):
        X, Y = np.meshgrid(np.linspace(a, c, 6), np.linspace(T.MOAT[0] - .8, T.MOAT[1] + .8, 4))
        P = np.stack([X, Y, np.full_like(X, T.WATER)], -1)
        b.grid("pool", P, P[..., :2] / 2, P[..., :2] * 0, group="moat", density=.05)


def grow(f, m):
    rng = np.random.default_rng(252)
    for i, (x, y) in enumerate(T.TREES):
        nature.tree(f, "tree_small_02", (x, y, C.level(x, y) + .05), i * 2.1, 1.75, 140 + i, f"tree{i}", card=.58, low=True)
    ga, gb = [], []
    # 집 밑과 돌 틈의 풀
    for (p, q, _) in C.FRONTS:
        p, q = np.array(p), np.array(q)
        w = np.linalg.norm(q - p)
        U = (q - p) / w
        N = np.array([U[1], -U[0]])
        for t in rng.random(int(w * 7)):
            a = p + U * w * t + N * (.10 + abs(rng.normal(0, .10)))
            if noise(a[0] * .8, a[1] * .8, 31) > -.1:
                ga.append(a)
    ga = np.array(ga)
    for _ in range(1200):
        x, y = rng.uniform(T.MARKET[0], T.MARKET[1]), rng.uniform(T.MARKET[2], T.MARKET[3])
        if fbm(x * .45, y * .45, 23) * 2.6 - 1.5 > .15:
            gb.append((x, y))
    gb = np.array(gb) if gb else np.zeros((0, 2))
    for P, names, s in ((ga, ("g_small", "g_mid", "b_a", "b_b", "g_tiny"), (1.0, 1.8)), (gb, ("g_tiny",), (1.0, 1.6))):
        if len(P):
            P = np.c_[P, T.paved(P[:, 0], P[:, 1]) + .02]
            pick = rng.integers(0, len(names), len(P))
            for i, nm in enumerate(names):
                k = pick == i
                BL.split_scatter(f, "grass_bermuda_01" if nm[0] == "b" else "grass_medium_01", m[nm], P[k], rng.uniform(0, 6.28, k.sum()), rng.uniform(*s, k.sum()), "grass", rng)
    side = np.c_[ga, T.paved(ga[:, 0], ga[:, 1]) + .02]
    for nm, mat, n, s in (("fern_b", "fern_02", 7, .7), ("dandelion", "dandelion_01", 12, 1.1), ("nettle", "nettle_plant", 10, 1.3), ("weed", "weed_plant_02", 14, 1.0)):
        q = side[rng.integers(0, len(side), n)]
        BL.split_scatter(f, mat, m[nm], q, rng.uniform(0, 6.28, n), rng.uniform(.75, 1.2, n) * s, "plants", rng, up=.55)
    fl = np.array(C.FLOWERS)
    BL.split_scatter(f, "periwinkle_plant", m["peri"], fl, rng.uniform(0, 6.28, len(fl)), rng.uniform(.9, 1.4, len(fl)), "plants", rng, up=.4)
    # 성문 밖의 들풀
    n = 5200
    P = np.stack([rng.uniform(-60, 40, n), rng.uniform(139.5, 163.5, n)], -1)
    d, _ = T.road_at(P[:, 0], P[:, 1])
    keep = (d > 1.9) & ((P[:, 1] < T.MOAT[0] - .3) | (P[:, 1] > T.MOAT[1] + 1.0) & (np.abs(P[:, 0] - T.AXIS) > 10)) & (rng.random(n) < np.clip(1.25 - np.abs(P[:, 0] - T.AXIS) / 50, .25, 1))
    P = P[keep]
    f.tufts(np.c_[P, T.ground_at(P[:, 0], P[:, 1]) - .03], rng)
    # 담쟁이: 성문 서쪽 탑과 성벽
    y0 = T.WALLS[2]

    def wall(u, v):
        return np.stack([T.AXIS - 9.5 - u, np.full_like(u, y0 - .09), v - 4.9], -1), np.tile([0, -1., .1], (len(u), 1))
    nature.ivy(f, wall, [(rng.uniform(1, 9), 0) for _ in range(34)], 120, rng, "ivy", bounds=lambda u, v: v < 6.4 and 0 < u < 11)
    h = C.HOUSES[11]
    from cottage import turned

    def house(u, v):
        return turned(np.stack([u - h.D, np.full_like(u, -.06), v], -1), h.at, h.yaw), turned(np.tile([0, -1., .1], (len(u), 1)), (0, 0), h.yaw)
    nature.ivy(f, house, [(rng.normal(.35, .2), 0) for _ in range(14)], 60, rng, "ivy", bounds=lambda u, v: v < 2.7 and 0 < u < 1.0)


def collect(b, f):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for cname, parts, static in (("static", b.parts, True), ("nature", f.parts, False)):
        c = bpy.data.collections.new(cname)
        bpy.context.scene.collection.children.link(c)
        groups, tris = {}, {}
        for p in parts:
            mid = p["v"].mean(0)
            chunk = 0
            g = p["group"]
            if g in ("soil", "grass", "plants", "meadow", "props", "walls", "bridge", "signs", "flags", "slabs", "street") or g.startswith("field"):
                size = {"street": 9, "grass": 12, "plants": 12, "walls": 26}.get(g, 18)
                chunk = int((mid[0] + 100) // size) * 100 + int((mid[1] - 130) // size)
            elif g == "stalls":
                chunk = int(np.argmin([np.hypot(mid[0] - s["at"][0], mid[1] - s["at"][1]) for s in C.STALLS]))
            elif g == "castle":
                chunk = int(mid[0] > T.CASTLE[0])
            if g.startswith("field"):
                g = "meadow"
            groups.setdefault((p["mat"], g, chunk), []).append(p)
        for (mat, g, k), ps in groups.items():
            alley.make_object(f"{mat}__{g}_{k}", ps, static, c)
            tris[g] = tris.get(g, 0) + sum(len(p["f" if static else "t"]) * (p["f"].shape[1] - 2 if static else 1) for p in ps)
        print(cname, sum(tris.values()), len(groups), dict(sorted(tris.items(), key=lambda q: -q[1])))


def walls():
    """부딪히는 모형과 걸을 수 있는 땅."""
    w = BL.Walls()

    def sheet(xs, ys, z, keep=None):
        X, Y = np.meshgrid(xs, ys)
        i = np.arange(X.size).reshape(X.shape)
        t = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])
        w.add(np.stack([X, Y, z(X, Y)], -1).reshape(-1, 3), t)
    ax = T.AXIS
    n = lambda a, c, s: np.linspace(a, c, int(round((c - a) / s)) + 1)
    sheet(n(ax - 26, ax + 26, 1), n(137, T.MOAT[0] - 1.6, 1), lambda x, y: T.ground_at(x, y) + .015)
    sheet(n(ax - 3, ax + 3, 1), n(T.MOAT[0] - 1.9, 170, 1), lambda x, y: T.profile(y) + .02)
    m = T.MARKET
    sheet(n(-24, 4, 1), n(169, m[2], 1), lambda x, y: T.paved(x, y) + .02)
    sheet(n(-37, m[1] + 2, 1), n(m[2], m[3] + 1, 1), lambda x, y: T.paved(x, y) + .02)
    x0, x1, y0, y1 = T.STAIRS
    w.add([(x0 - .6, y0 - .1, T.LOW + .06), (x1 + .6, y0 - .1, T.LOW + .06), (x1 + .6, y1, T.HIGH), (x0 - .6, y1, T.HIGH)], [(0, 1, 2), (0, 2, 3)])
    c = T.COURT
    w.add([(c[0], c[2], T.HIGH), (c[1], c[2], T.HIGH), (c[1], c[3] + 2, T.HIGH), (c[0], c[3] + 2, T.HIGH)], [(0, 1, 2), (0, 2, 3)])
    half, W = 2.7, 6
    w.fence([(ax - half + .36, T.MOAT[0] - 1.8), (ax - half + .36, T.GATE[0]), (ax - 2.12, T.GATE[0]), (ax - 2.12, T.GATE[1]), (float(T.road_x(169)) - T.STREET, T.GATE[1])], high=8)
    w.fence([(ax + half - .36, T.MOAT[0] - 1.8), (ax + half - .36, T.GATE[0]), (ax + 2.12, T.GATE[0]), (ax + 2.12, T.GATE[1]), (float(T.road_x(169)) + T.STREET, T.GATE[1])], high=8)
    # 들판의 끝: 해자 앞과 양옆. 숲은 forest.gd가 막는다
    w.fence([(ax - half + .36, T.MOAT[0] - 1.8), (ax - 15, T.MOAT[0] - 1.8), (ax - 15, 129)], high=8)
    w.fence([(ax + half - .36, T.MOAT[0] - 1.8), (ax + 15, T.MOAT[0] - 1.8), (ax + 15, 129)], high=8)
    for p, q, depth in C.FRONTS:
        p, q = np.array(p), np.array(q)
        U = (q - p) / np.linalg.norm(q - p)
        N = np.array([U[1], -U[0]])
        p, q = p + N * .06, q + N * .06
        w.fence([p - N * depth, p, q, q - N * depth], high=9)
    x, a, c_ = T.LANE
    w.fence([(-13, a + .05), (x + .15, a + .05), (x + .15, c_ - .05), (-13, c_ - .05)], high=9)
    for s in C.SOLID:
        if s[0] == "ring":
            w.ring(s[1], s[2], s[3], 8)
        elif s[0] == "box":
            w.box(*s[1:5], high=6)
        else:
            _, x, y, dx, dy, yaw = s
            from cottage import turned
            q = turned([[-dx / 2, -dy / 2, 0], [dx / 2, -dy / 2, 0], [dx / 2, dy / 2, 0], [-dx / 2, dy / 2, 0], [-dx / 2, -dy / 2, 0]], (x, y), yaw)
            w.fence(q)
    c = T.COURT
    w.fence([(T.STAIRS[0] - .35, c[2] + .3), (c[0] + .4, c[2] + .3), (c[0] + .4, c[3]), (c[1] - .4, c[3]), (c[1] - .4, c[2] + .3), (T.STAIRS[1] + .35, c[2] + .3)], high=9)
    w.fence([(T.MARKET[0] - .5, T.MARKET[3]), (T.STAIRS[0] - .3, T.MARKET[3])], high=6)
    w.fence([(T.STAIRS[1] + .3, T.MARKET[3]), (T.MARKET[1] + 1, T.MARKET[3])], high=6)
    w.fence([(-13.6, T.MARKET[2]), (-20.3, T.MARKET[2])], high=6)
    w.fence([(2.7, T.MARKET[2]), (-6.4, T.MARKET[2])], high=6)
    return w


LIGHT = {"food_apple_01": 90, "yellow_onion": 80, "crust": 260, "crust_long": 260, "wicker_basket_01": 1300, "brass_pot_01": 520, "brass_pan_01": 420, "wooden_bowl_02": 260, "carved_wooden_plate": 200, "ceramic_pot": 560,
         "wooden_crate_01": 800, "wine_barrel_01": 1800, "wooden_bucket_01": 1300, "wooden_stool_01": 1300, "planter_box_01": 900}


def lighten(m):
    """가판대에 수백 개씩 놓이는 물건의 삼각형을 줄인다."""
    import glb
    for name, most in LIGHT.items():
        if len(m[name + "_t"]) > most:
            v, t, uv, _ = glb.decimate((m[name + "_v"].astype(float), m[name + "_t"].astype(int), m[name + "_uv"].astype(float), None), most)
            m[name + "_v"], m[name + "_t"], m[name + "_uv"], m[name + "_g"] = v, t, uv, np.zeros(len(t), bool)
            print(name, len(t))


def geometry():
    m = {**BL.models()}
    more = np.load(f"{ROOT}/bakery/models.npz")
    m = {**{k: more[k] for k in more.files if k.startswith(("crust", "brass_pan"))}, **m}
    lighten(m)
    b = C.build(placer(m))
    soil(b)
    f = nature.Foliage()
    grow(f, {k: alley.models_of(m, k) for k in alley.PLANTS})
    area = 0
    for p in b.parts:                                  # 멀거나 높아서 자세히 볼 수 없는 곳은 성기게 굽는다
        mid, g = p["v"].mean(0), p["group"]
        k = 1.0
        if g == "walls":
            k = .5 if abs(mid[0] - T.AXIS) < 26 and mid[1] < 170 else .10
        elif g in ("belfry", "castle"):
            k = .6
        elif p["mat"] in ("roofing", "dark") or p["mat"] == "plank" and p["lm"].max(0).prod() > 3:
            k = .5
        elif mid[2] > float(T.profile(mid[1])) + 3.2 and g not in ("street", "stairs", "slabs"):
            k = .62
        p["density"] = p["density"] * k
        area += np.prod(p["lm"].max(0) * p["density"] + .10)
    print("texel", round(b.pack(LM, np.sqrt(area / (LM ** 2 - 60 * len(b.parts)) * 1.15)), 4), "area", round(area), "parts", len(b.parts))
    collect(b, f)
    w = walls()
    w.make()
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/city.blend", compress=False)
    r = lambda v: np.round(np.asarray(v, float), 3).tolist()
    info = dict(lanterns=C.LANTERNS, smokes=r(C.SMOKES), fires=C.FIRES, stalls=C.STALLS, doors=[r(d) for d in C.DOORS], benches=[r(d) for d in C.BENCHES], pennants=C.PENNANTS, fronts=C.FRONTS, solid=[list(s) for s in C.SOLID])
    json.dump(info, open(f"{OUT}/plan.json", "w"), indent=1, default=float)
    BL.export(GAME + "/models", [(n, n) for n in ("static", "nature", "collision")])


def cut():
    """도시가 들어선 자리의 옛 들판, 먼 나무, 안개 너머에 세워 두었던 옛 성을 치운다. 여러 번 해도 된다."""
    import glb
    game = os.path.join(HERE, "../../game")
    x0, x1, y0, y1 = T.WALLS
    inside = lambda x, y, m: (x > x0 + m) & (x < x1 - m) & (y > y0 + m) & (y < y1 + 8 - m)
    field = lambda x, y: (np.abs(x - T.AXIS) < 11) & (y > 137) & (y < y0 + 4)      # 성문 앞의 들. 나무가 성문을 가리지 않게 한다

    def old(name, v, t):
        kind = name.split("__")
        x, y = v[:, 0], -v[:, 2]
        if kind[0] == "castle":
            return np.ones(len(t), bool)
        if kind[0] == "grasscard" or (len(kind) > 1 and kind[1].startswith(("far", "yard"))):
            return (inside(x, y, -4) | field(x, y) | (np.abs(y - 156) < 6))[t].any(1)
        return None
    path = f"{game}/alley/models/nature.glb"
    BL.thin_out(path, old)
    j, data = glb.split(path)
    for m in j["meshes"]:                                   # 옛 들판은 도시의 땅 밑으로 누른다
        if not m["name"].startswith("land"):
            continue
        acc = j["accessors"][m["primitives"][0]["attributes"]["POSITION"]]
        v = glb.accessor(j, data, m["primitives"][0]["attributes"]["POSITION"]).astype(np.float32).copy()
        x, y = v[:, 0], -v[:, 2]
        low = (x > x0 - 22) & (x < x1 + 22) & (y > 139.5) & (y < y1 - 2)
        v[low, 1] = np.minimum(v[low, 1], -14)
        o, raw = j["bufferViews"][acc["bufferView"]].get("byteOffset", 0) + acc.get("byteOffset", 0), v.tobytes()
        data[o:o + len(raw)] = raw
        print("누른 점", int(low.sum()))
    glb.join(path, j, bytes(data))
    path = f"{game}/forest/models/land.glb"                 # 숲의 땅에는 북쪽으로 가는 길을 내고, 들판과 겹치는 끝자락은 숨긴다
    j, data = glb.split(path)
    from plan import height as forest
    for m in j["meshes"]:
        at = m["primitives"][0]["attributes"]
        if m["name"].startswith("water") or "COLOR_0" not in at:
            continue
        v, c = glb.accessor(j, data, at["POSITION"]).copy(), glb.accessor(j, data, at["COLOR_0"]).copy()
        x, y = v[:, 0], -v[:, 2]
        d, _ = T.road_at(x, y)
        full = np.iinfo(c.dtype).max if c.dtype.kind == "u" else 1.0
        way = T.smooth(1.7, .6, d) * (y > 114)
        c[:, 0] = np.maximum(c[:, 0], (way * full).astype(c.dtype))
        v[y > 141.2, 1] = np.minimum(v[y > 141.2, 1], -14)
        for key, a in (("POSITION", v), ("COLOR_0", c)):
            acc = j["accessors"][at[key]]
            view = j["bufferViews"][acc["bufferView"]]
            o, step = view.get("byteOffset", 0) + acc.get("byteOffset", 0), view.get("byteStride", 0)
            assert not step or step == a.strides[0]
            data[o:o + a.nbytes] = a.tobytes()
        print(m["name"], "길을 낸 점", int((way > 0).sum()))
    glb.join(path, j, bytes(data))
    path = f"{game}/forest/plan.json"
    plan = json.load(open(path))
    for kind, rows in plan["plants"].items():
        a = np.array(rows, float).reshape(-1, 6)
        x, y = a[:, 0], -a[:, 2]
        d, _ = T.road_at(x, y)
        room = {"fir_a": 2.6, "fir_b": 2.6, "out_a": 9, "out_b": 9, "boulder": 2.4, "log": 2.4, "stump": 2.0, "sapling": 1.9, "fern": 1.35, "tuft": 1.0, "stone": 1.2}.get(kind, 0)
        gone = inside(x, y, -5) | (np.abs(y - 156) < 6) | (y > 100) & (d < room) | field(x, y) & (kind.startswith(("out", "fir")))
        if gone.any():
            print(kind, "치운 것", int(gone.sum()), "/", len(a))
            keep = [i for i in range(len(a)) if not gone[i]]
            plan["plants"][kind] = [n for i in keep for n in rows[i * 6:i * 6 + 6]]
    rng = np.random.default_rng(19)                         # 숲의 끝에서 해자까지, 풀이 듬성한 들
    a = np.array(plan["plants"]["tuft"], float).reshape(-1, 6)
    a = a[a[:, 2] > -131.4]
    x, y = rng.uniform(-34, 13, 5200), rng.uniform(131.4, 151, 5200)
    d, _ = T.road_at(x, y)
    ok = (d > 1.25) & (rng.random(5200) < .35 + .65 * T.smooth(.35, .6, fbm(x * .2, y * .2, 77) * .5 + .5))
    x, y, z = x[ok], y[ok], np.where(y < 139.5, forest(x, -y), T.ground_at(x, y))[ok]
    new = np.c_[x, z, -y, rng.uniform(0, 6.28, len(x)), rng.uniform(.75, 1.35, len(x)), np.full(len(x), .95)]
    plan["plants"]["tuft"] = np.concatenate([a, new]).round(3).ravel().tolist()
    json.dump(plan, open(path, "w"), separators=(",", ":"))


def stall_lamps(blend):
    """가판 지붕 아래에 매단 등불의 빛을 넣는다. 등불의 모형은 게임이 밤에만 보여 준다(game/city/city_air.gd와 자리가 같아야 한다)"""
    bpy.ops.wm.open_mainfile(filepath=blend)
    for i, one in enumerate(json.load(open(f"{OUT}/plan.json"))["stalls"]):
        lamp = bpy.data.lights.new(f"stall{i}", "POINT")
        lamp.energy, lamp.color, lamp.shadow_soft_size = 7.0, (1, .50, .17), .05
        o = bpy.data.objects.new(f"stall{i}", lamp)
        a = np.radians(one["yaw"])
        o.location = np.array(one["at"]) + [.3 * np.cos(a), .3 * np.sin(a), 2.0]
        bpy.context.scene.collection.objects.link(o)
    for m in bpy.data.materials:             # 창과 다른 등불은 끈다
        if m.name.split(".")[0] in ("glass", "lampglass"):
            m.name = "dim_" + m.name
    bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/city_lamp.blend")
    return f"{OUT}/city_lamp.blend"


if __name__ == "__main__":
    kind = sys.argv[1]
    BL.OUT = OUT
    if kind == "geometry":
        geometry()
    elif kind == "cut":
        cut()
    elif kind == "look":
        BL.shot(f"{OUT}/city.blend", "look", sys.argv[2:], ALBEDO)
    elif kind == "bake":
        what, size, samples = sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
        if what == "stall":      # 가판의 등불만 따로 굽는다. night.py가 세기를 맞춰 더한다
            os.makedirs(f"{OUT}/stall", exist_ok=True)
            alley.bake("lamp", size, samples, stall_lamps(f"{OUT}/city.blend"), f"{OUT}/stall", None, ALBEDO)
        else:
            alley.bake(what, size, samples, f"{OUT}/city.blend", OUT, None, ALBEDO)
