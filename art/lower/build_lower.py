"""아랫마을을 조립하고 빛을 구워 Godot용 glb로 내보낸다. 차례는 README.md에 있다.

/root/bv/bin/python build_lower.py geometry | homes | look <이름>:<눈>:<볼 곳>[:각도] | look_homes ... | bake <sky|sun|lamp|daysky|daysun> <크기> <샘플> | bake_homes <sky|sun|lamp|fire> <크기> <샘플> | cut
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "../square"), os.path.join(HERE, "../bakery"), os.path.join(HERE, "../alley")]
import bpy   # noqa: E402

import assemble as alley   # noqa: E402
import lower as L   # noqa: E402
import nature   # noqa: E402
from build_square import placer   # noqa: E402
from cottage import footprint, turned   # noqa: E402
from geo import fbm, noise   # noqa: E402

ROOT = os.environ.get("OUT_DIR", "/root/build")
OUT = ROOT + "/lower"
GAME = os.path.join(HERE, "../../game/lower")
LM = 2048
ALBEDO = {**alley.ALBEDO, "soil": (.13, .11, .07), "straw": (.40, .31, .15), "bark_block": (.20, .14, .09), "steel": (.15, .15, .15), "ember": (.1, .03, .01)}


def soil(b):
    """땅 한 장. 정점 색: R 흙길, G 갈아 놓은 밭, B 얼룩, A 구운 빛을 쓰는 정도."""
    x0, x1, y0, y1 = L.CORE

    def patch(xs, ys, baked):
        X, Y = np.meshgrid(xs, ys)
        z = L.ground_at(X, Y)
        dirt, field = L.dirt_at(X, Y), L.field_at(X, Y)
        dirt = np.where(X < x0 + .8, 1, dirt)
        # 이랑: 배추밭은 동서로, 밀밭은 낮게
        z = z + field * np.where(X < 63, .075 * np.cos((Y - L.CABBAGE[2]) * 2 * np.pi / .8), .03 * np.cos(X * 9))
        z = z + .018 * fbm(X * 1.6, Y * 1.6, 321, 3) * np.clip(dirt + .4, 0, 1)
        d, _ = L.lane_at(X, Y)
        z = z - .030 * np.exp(-((d - .72) / .16) ** 2) * dirt * (np.hypot(X - L.YARD[0], Y - L.YARD[1]) > 4)       # 수레바퀴 자국
        edge = np.minimum(np.minimum(X - x0, x1 - X) / 5, np.minimum(Y - y0, y1 - Y) / 5)
        a = np.clip(np.where(X < x0 + 5, np.minimum(np.minimum(Y - y0, y1 - Y) / 5, 1), edge), 0, 1) if baked else np.zeros_like(X)
        c = np.stack([dirt, field, .5 + .5 * fbm(X * .22, Y * .22, 331, 3), a], -1)
        P = np.stack([X, Y, z], -1)
        b.grid("soil", P, np.stack([X, Y], -1) / 1.9, np.stack([X, Y], -1) if baked else np.zeros((*X.shape, 2)), c, group="soil", density=.42 if baked else 1.0)
    nx, ny = 6, 5
    ex, ey = np.linspace(x0, x1, nx + 1), np.linspace(y0, y1, ny + 1)
    for i in range(nx):
        for j in range(ny):
            mid = np.array([(ex[i] + ex[i + 1]) / 2, (ey[j] + ey[j + 1]) / 2])
            near = L.lane_at(*mid)[0] < 7
            res = .16 if near else .32
            patch(np.linspace(ex[i], ex[i + 1], int((ex[i + 1] - ex[i]) / res) + 1), np.linspace(ey[j], ey[j + 1], int((ey[j + 1] - ey[j]) / res) + 1), True)
    o = L.OUTER
    n = lambda a, c: np.linspace(a, c, max(2, int((c - a) / .9) + 1))
    for xs, ys in ((n(x1, o[1]), n(o[2], o[3])), (n(x0, x1), n(o[2], y0)), (n(x0, x1), n(y1, o[3])), (np.linspace(12.2, x0, 24), np.linspace(-21.6, -18.6, 17))):
        patch(xs, ys, False)


def blocked(px, py, margin):
    """집, 대장간, 헛간의 안쪽인가."""
    hit = np.zeros(np.shape(px), bool)
    for c in [footprint(h) for h in L.HOUSES] + [L.smithy_box(), L.barn_box()]:
        hit |= L.inside(np.asarray(c)[:, :2], px, py, margin)
    return hit


def split_scatter(f, mat, model, P, yaw, scale, group, rng, **k):
    cell = (P[:, 0] // 9).astype(int)
    for i in np.unique(cell):
        s = cell == i
        f.scatter(mat, model, P[s], yaw[s], scale[s], group, rng, **k)


def cards(f, mat, P, w, h, group, rng, turns=2, cells=4, lean=.06, normal=(0, 0, 1.)):
    """엇갈려 세운 카드. 그림은 가로로 cells칸이다."""
    q = np.array([(-.5, 0), (.5, 0), (.5, 1), (-.5, 1)])
    cell = (P[:, 0] // 9).astype(int) * 100 + (P[:, 1] // 9).astype(int)
    for g in np.unique(cell):
        p = P[cell == g]
        k = len(p)
        yaw, size, col = rng.uniform(0, np.pi, k), rng.uniform(.85, 1.15, k), rng.random((k, 1))
        V, UV, C = [], [], []
        for t in range(turns):
            a = yaw + t * np.pi / turns
            d = np.stack([np.cos(a), np.sin(a), 0 * a], -1)
            tip = np.concatenate([rng.normal(0, lean, (k, 2)), np.ones((k, 1))], 1)
            V.append(p[:, None] + size[:, None, None] * (q[None, :, :1] * d[:, None] * w + q[None, :, 1:] * tip[:, None] * h))
            n = rng.integers(0, cells, k)
            UV.append(np.stack([(n[:, None] + .02 + (q[:, 0] + .5) * .96) / cells, .01 + q[None, :, 1].repeat(k, 0) * .98], -1))
            c = np.ones((k, 4, 4))
            c[..., 0], c[..., 1], c[..., 2] = .35 + .65 * q[:, 1], q[:, 1], col
            C.append(c)
        V, UV, C = map(np.concatenate, (V, UV, C))
        t = (np.array([(0, 1, 2), (0, 2, 3)])[None] + np.arange(len(V))[:, None, None] * 4).reshape(-1, 3)
        f.add(mat, V.reshape(-1, 3), t, UV.reshape(-1, 2), np.tile(normal, (len(V) * 4, 1)), C.reshape(-1, 4), group)


def cabbages(f, rng):
    """이랑마다 심은 배추. 겉잎이 벌어진 둥근 포기."""
    c = L.CABBAGE
    V, T, N, C, UV = [], [], [], [], []
    for r, y in enumerate(np.arange(c[2] + .8, c[3] - .3, .8)):
        for x in np.arange(c[0] + .6, c[1] - .4, .62):
            if rng.random() < .1 or (r % 5 == 4):
                continue
            size = rng.uniform(.75, 1.1)
            o = np.array([x + rng.normal(0, .05), y + rng.normal(0, .04), L.level(x, y) + .07])
            hue = rng.random()
            for ring, (count, long, up, wide) in enumerate(((6, .30, .30, .26), (5, .26, .95, .27), (4, .22, 1.35, .25))):
                for i in range(count):
                    a = i * 2 * np.pi / count + ring * .7 + rng.normal(0, .15)
                    s, t = np.meshgrid(np.linspace(-1, 1, 5), np.linspace(0, 1, 4))
                    e = up * (1 - .45 * t) + rng.normal(0, .1)
                    reach = long * (t * np.cos(e) + .12)
                    lift = long * np.sin(e) * t * 1.15 + .035 * s * s * (1 + t) + .012 * np.sin(s * 7 + i) * t
                    w = wide * np.sin(np.pi * np.clip(.10 + .68 * t, 0, 1)) ** .7 * .72
                    p = np.stack([reach * np.cos(a) - s * w * np.sin(a), reach * np.sin(a) + s * w * np.cos(a), lift], -1) * size + o
                    base = sum(map(len, V))
                    idx = np.arange(20).reshape(4, 5)
                    q = np.concatenate([np.stack([idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:]], -1).reshape(-1, 3), np.stack([idx[:-1, :-1], idx[1:, 1:], idx[1:, :-1]], -1).reshape(-1, 3)])
                    pp = p.reshape(-1, 3)
                    nn = nature.vertex_normals(pp, q)
                    nn *= np.sign(nn[:, 2:].mean() + 1e-6)
                    V.append(pp), T.append(q + base), N.append(nn * .6 + [0, 0, .4]), UV.append(np.stack([s * .5 + .5, 1 - t], -1).reshape(-1, 2))
                    k = np.ones((20, 4))
                    k[:, 0] = np.clip(.42 + .5 * t.ravel() + .1 * ring, 0, 1)
                    k[:, 1], k[:, 2] = 0, hue
                    C.append(k)
    f.add("cabbage", *(np.concatenate(k) for k in (V, T, UV, N, C)), "crop")


def grow(f, m):
    rng = np.random.default_rng(152)
    z = L.ground_at
    # 마당의 큰 나무와 집 뒤의 나무들
    at = lambda x, y, s=.1: (x, y, float(z(x, y)) - s)
    nature.tree(f, "island_tree_01", at(*L.TREE), 2.3, 1.45, 121, "oak", card=.52)
    for i, (x, y, s) in enumerate(((24.5, -10.5, 1.5), (43.5, -12.0, 1.7), (31.0, -40.2, 1.6), (44.5, -41.5, 1.8), (20.0, -35.0, 1.5), (62.8, -12.6, 1.5), (54.0, -45.5, 1.7), (35.5, -9.8, 1.4))):
        nature.tree(f, "tree_small_02", at(x, y), i * 1.7, s, 130 + i, f"back{i}", keep=.8, card=.62, low=True)
    # 짧은 풀: 길가, 집 밑, 담 밑에 많고 멀수록 성기다
    n = 5200
    P = np.stack([rng.uniform(L.CORE[0], 66, n), rng.uniform(-46, -8, n)], -1)
    d, _ = L.lane_at(P[:, 0], P[:, 1])
    dirt, field = L.dirt_at(P[:, 0], P[:, 1]), L.field_at(P[:, 0], P[:, 1])
    near = np.exp(-np.clip(d - 1.6, 0, 99) / 5.5)
    keep = (dirt < .55) & (field < .2) & ~blocked(P[:, 0], P[:, 1], .06) & (rng.random(n) < near * (.45 + .8 * (noise(P[:, 0] * .5, P[:, 1] * .5, 33) * .5 + .5)))
    edge = []
    for c in [footprint(h) for h in L.HOUSES] + [L.barn_box()]:
        c = np.asarray(c)[:, :2]
        for a, e in zip(c, np.roll(c, -1, 0)):
            w = np.linalg.norm(e - a)
            o = np.array([e[1] - a[1], a[0] - e[0]]) / w
            t = rng.random(int(w / .13))
            edge.append(a + (e - a) * t[:, None] + o * (.12 + np.abs(rng.normal(0, .14, (len(t), 1)))))
    edge = np.concatenate(edge)
    edge = edge[(L.dirt_at(edge[:, 0], edge[:, 1]) < .8) & ~blocked(edge[:, 0], edge[:, 1], .04)]
    P = np.concatenate([P[keep], edge])
    P = np.c_[P, z(P[:, 0], P[:, 1]) + .01]
    pick = rng.integers(0, 7, len(P))
    for i, nm in enumerate(("g_small", "g_mid", "g_tall", "b_a", "b_b", "g_small", "g_tiny")):
        s = pick == i
        split_scatter(f, "grass_bermuda_01" if nm[0] == "b" else "grass_medium_01", m[nm], P[s], rng.uniform(0, 6.28, s.sum()), rng.uniform(1.2, 2.3, s.sum()), "grass", rng)
    side = P[len(P) - len(edge):]
    for nm, mat, n, s in (("fern_b", "fern_02", 8, .8), ("celandine_a", "celandine_01", 20, 1.0), ("dandelion", "dandelion_01", 8, 1.1), ("nettle", "nettle_plant", 13, 1.4), ("weed", "weed_plant_02", 12, 1.0)):
        q = side[rng.integers(0, len(side), n)]
        split_scatter(f, mat, m[nm], q, rng.uniform(0, 6.28, n), rng.uniform(.75, 1.2, n) * s, "plants", rng, up=.55)
    fl = np.array(L.FLOWERS)
    split_scatter(f, "periwinkle_plant", m["peri"], fl, rng.uniform(0, 6.28, len(fl)), rng.uniform(.9, 1.4, len(fl)), "plants", rng, up=.4)
    # 들풀 카드: 풀밭 전체
    n = 5200
    P = np.stack([rng.uniform(18, 90, n), rng.uniform(-66, 16, n)], -1)
    d, _ = L.lane_at(P[:, 0], P[:, 1])
    keep = (L.dirt_at(P[:, 0], P[:, 1]) < .15) & (L.field_at(P[:, 0], P[:, 1]) < .05) & ~blocked(P[:, 0], P[:, 1], .5) & (d > 3.3) & (rng.random(n) < .35 + .65 * np.clip((d - 3) / 8, 0, 1))
    for c in (L.CABBAGE,):
        keep &= ~((P[:, 0] > c[0] - 1) & (P[:, 0] < c[1] + 1) & (P[:, 1] > c[2] - 1) & (P[:, 1] < c[3] + 1))
    P = P[keep]
    f.tufts(np.c_[P, z(P[:, 0], P[:, 1]) - .03], rng)
    # 밀밭
    w = L.WHEAT
    X, Y = np.meshgrid(np.arange(w[0], w[1], .34), np.arange(w[2], w[3], .34))
    P = np.stack([X.ravel(), Y.ravel()], -1) + rng.normal(0, .07, (X.size, 2))
    P = P[(L.lane_at(P[:, 0], P[:, 1])[0] > 1.3)]
    cards(f, "wheat", np.c_[P, z(P[:, 0], P[:, 1]) - .02], .52, 1.0, "crop", rng)
    cabbages(f, rng)
    h = L.HOUSES[2]

    def wall(u, v):
        return turned(np.stack([-u, np.full_like(u, -.06), v], -1), h.at, h.yaw), turned(np.tile([0, -1., .1], (len(u), 1)), (0, 0), h.yaw)
    nature.ivy(f, wall, [(rng.normal(4.4, .45), 0) for _ in range(20)], 60, rng, "ivy", bounds=lambda u, v: v < 2.45 and 3.4 < u < 5.6)


def collect(b, f, rooms=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for cname, parts, static in (("static", b.parts, True), ("nature", f.parts if f else [], False)):
        c = bpy.data.collections.new(cname)
        bpy.context.scene.collection.children.link(c)
        groups, tris = {}, {}
        for p in parts:
            mid = p["v"].mean(0)
            chunk = 0
            if p["group"] in ("soil", "grass", "plants", "crop", "props", "fence") or p["group"].startswith("field"):
                size = 9 if p["group"] in ("grass", "plants", "crop") else 14
                chunk = int((mid[0] - 10) // size) * 10 + int((mid[1] + 72) // size)
            g = "meadow" if p["group"].startswith("field") else p["group"]
            groups.setdefault((p["mat"], g, chunk), []).append(p)
        for (mat, g, k), ps in groups.items():
            alley.make_object(f"{mat}__{g}_{k}", ps, static, c)
            tris[g] = tris.get(g, 0) + sum(len(p["f" if static else "t"]) * (p["f"].shape[1] - 2 if static else 1) for p in ps)
        print(cname, sum(tris.values()), len(groups), tris)


class Walls:
    """부딪히는 모형."""

    def __init__(self):
        self.q, self.t = [], []

    def add(self, v, t):
        n = sum(map(len, self.q))
        self.q.append(np.asarray(v, float))
        self.t.extend((np.asarray(t) + n).tolist())

    def fence(self, points, low=-2, high=4):
        points = [tuple(p[:2]) for p in points]
        for a, c in zip(points[:-1], points[1:]):
            self.add([(*a, low), (*c, low), (*c, high), (*a, high)], [(0, 1, 2), (0, 2, 3)])

    def ring(self, x, y, r, n=10, high=4):
        self.fence([(x + r * np.cos(a), y + r * np.sin(a)) for a in np.linspace(0, 2 * np.pi, n + 1)], high=high)

    def box(self, x, y, w, d, high=4):
        w, d = w / 2, d / 2
        self.fence([(x - w, y - d), (x + w, y - d), (x + w, y + d), (x - w, y + d), (x - w, y - d)], high=high)

    def make(self):
        me = bpy.data.meshes.new("collision")
        me.from_pydata(np.concatenate(self.q).tolist(), [], self.t)
        c = bpy.data.collections.new("collision")
        bpy.context.scene.collection.children.link(c)
        c.objects.link(bpy.data.objects.new("collision", me))


def export(folder, names):
    os.makedirs(folder, exist_ok=True)
    for name, col in names:
        for o in bpy.data.objects:
            o.select_set(o.name in bpy.data.collections[col].objects)
        bpy.ops.export_scene.gltf(filepath=f"{folder}/{name}.glb", use_selection=True, export_format="GLB", export_tangents=False, export_image_format="NONE",
                                  export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_yup=True)
        print(name, os.path.getsize(f"{folder}/{name}.glb") // 1024, "KB")


def models():
    return {**np.load(f"{ROOT}/models.npz"), **np.load(f"{ROOT}/inn/models.npz")}


def geometry():
    m = models()
    b, forge = L.build(placer(m))
    soil(b)
    f = nature.Foliage()
    grow(f, {k: alley.models_of(m, k) for k in alley.PLANTS})
    print("texel", round(b.pack(LM, .03), 4))
    collect(b, f)
    w = Walls()
    X, Y = np.meshgrid(np.arange(11.4, 90, 1.1), np.arange(-62, 14, 1.1))
    i = np.arange(X.size).reshape(X.shape)
    t = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])
    cx, cy = X.ravel()[t].mean(1), Y.ravel()[t].mean(1)
    t = t[(cx > 14.6) | (np.abs(cy + 20.1) < 2.4)]
    w.add(np.stack([X, Y, L.ground_at(X, Y) + .015], -1).reshape(-1, 3), t)
    for h in L.HOUSES:
        c = footprint(h, .04)
        if h.opens:                     # 문이 있는 앞면은 문만 비워 둔다
            u, dw, _ = h.doors["F"]
            e = [turned([.04, y, 0], h.at, h.yaw)[:2] for y in (-.04, u, u + dw, h.L + .04)]
            back = [turned([-h.D - .04, y, 0], h.at, h.yaw)[:2] for y in (-.04, h.L + .04)]
            w.fence([e[1], e[0], back[0], back[1], e[3], e[2]], high=6)
        else:
            w.fence([*c, c[0]], high=6)
    s = lambda pts: turned([[*p, 0] for p in pts], L.SMITHY[:2], L.SMITHY[2])
    D, W = L.SMITHY_D, L.SMITHY_L
    w.fence(s([(-.5, 0), (-D, 0), (-D, W), (-.5, W), (-.5, W - .34), (-D + .34, W - .34), (-D + .34, .34), (-.5, .34), (-.5, 0)]))
    fx, fy = -D + .95, 1.25
    w.fence(s([(-D + .3, fy - .78), (fx + .55, fy - .78), (fx + .55, fy + .78), (fx + .32, fy + .78), (fx + .32, fy + 2.3), (-D + .3, fy + 2.3)]))
    w.fence(s([(-3.1, W - .3), (-3.1, W - .95), (-1.0, W - .95), (-1.0, W - .3)]))
    for x, y, r in ((-1.75, 2.35, .34), (-.95, .95, .42), (-2.15, 1.35, .36), (-.14, .12, .16), (-.14, W / 2, .16), (-.14, W - .12, .16)):
        w.ring(*s([(x, y)])[0][:2], r, 8)
    c = L.barn_box(.05)
    w.fence([*c, c[0]])
    x, y, a, ww, ll = 33.0, -28.3, np.degrees(np.radians(-14)), .95, 2.5
    w.fence(turned([[-ww / 2, -ll / 2, 0], [ww / 2, -ll / 2, 0], [ww / 2, ll / 2, 0], [-ww / 2, ll / 2, 0], [-ww / 2, -ll / 2, 0]], (x, y), a))
    w.ring(*L.TREE, .45, 8)
    for x, y, r in ((27.0, -20.9, .42), (38.55, -22.4, .42), (45.6, -22.6, .42), (56.0, -22.6, .42), (29.4, -27.4, .42), (45.55, -23.5, .45), (21.0, -24.9, .45), (56.6, -23.4, .45), (56.4, -36.4, .2), (30.1, -31.4, .1), (26.0, -33.0, .1)):
        w.ring(x, y, r, 6)
    w.fence(turned([[-.95, -.7, 0], [1.75, -.7, 0], [1.75, .7, 0], [-.95, .7, 0], [-.95, -.7, 0]], (53.4, -27.9), 200))
    w.ring(*turned([1.5, 6.6, 0], L.BARN[:2], L.BARN[2])[:2], 1.05, 9)
    h = L.HOUSES[1]
    for c in (((.86, 7.8), (1.7, 7.8), (1.7, 10.1), (.86, 10.1), (.86, 7.8)),):
        w.fence(turned([[*p, 0] for p in c], h.at, h.yaw))
    c, g = L.CABBAGE, L.WHEAT
    w.fence([(c[0] + 1.6, c[3] + .6), (c[1] + .6, c[3] + .6), (c[1] + .6, c[2] - .6), (c[0] - .6, c[2] - .6), (c[0] - .6, c[3] + .6)], high=1.2)
    # 갈 수 있는 곳의 가장자리: 집 뒤 풀밭, 말 우리(울타리는 game/beasts/animals.gd가 세운다), 밀밭 끝
    w.fence([(12.2, -18.95), (18.0, -18.95), (18.6, -12.2), (20.6, -10.6), (27.9, -13.0), (46.0, -9.4), (56.2, -9.4), (56.2, -5.6), (63.8, -5.6), (63.8, -12.4), (82.5, -12.4), (82.5, -36.6), (64.7, -36.6)])       # 여기로 동쪽 벌판에 나간다
    w.fence([(62.6, -59.5), (62.6, -43.1), (49.4, -43.1), (44, -39.5), (31, -37.5), (22, -34.0), (18.6, -30.0), (18.0, -21.25), (12.2, -21.25)])
    w.fence([(12.1, -18.95), (12.1, -8.12)])
    w.make()
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/lower.blend", compress=False)
    info = dict(lanterns=L.LANTERNS, smokes=np.round(L.SMOKES, 2).tolist(), forge=np.round(forge, 3).tolist(),
                houses={h.name: dict(at=[*h.at], yaw=h.yaw, L=h.L, D=h.D, door=h.doors["F"], front=np.round(L.door_at(h, .7), 3).tolist()) for h in L.HOUSES})
    json.dump(info, open(f"{OUT}/plan.json", "w"), indent=1, default=float)
    print(json.dumps(info, default=float))
    export(GAME + "/models", [(n, n) for n in ("static", "nature", "collision")])


def homes():
    """들어갈 수 있는 집 셋의 안. 셋이 라이트맵 한 장을 나눠 쓴다."""
    import inside as I
    b, w, info, d = I.Builder(), Walls(), {}, models()
    more = np.load(f"{ROOT}/bakery/models.npz")       # 빵과 도마는 빵집의 것
    d = {**{k: more[k] for k in more.files if k.startswith(("crust", "wooden_cutting_board"))}, **d}
    for h in [h for h in L.HOUSES if h.opens]:
        fire, lamps, candles, solid = I.build(b, h, placer(d))
        x0, x1, y0, y1, C = I.bounds(h)
        out = lambda *p: np.round(turned(p, h.at, h.yaw), 3).tolist()
        info[h.name] = dict(fire=out(*fire), lamps=[out(*p) for p in lamps], candles=[out(*p) for p in candles], middle=out((x0 + x1) / 2, (y0 + y1) / 2, 0),
                            half=[(x1 - x0) / 2, (y1 - y0) / 2], floor=h.at[2] + I.F, ceiling=h.at[2] + C, windows=[], solid=[[*out(x, y, 0)[:2], a, c] for x, y, a, c, _ in solid],
                            hinge=out(-.2, h.doors["F"][0], 0), other=out(-.2, h.doors["F"][0] + h.doors["F"][1], 0))
        for side, (o, U, ww) in (("F", ([-.12, 0], [0, 1], h.L)), ("A", ([-h.D, .12], [1, 0], h.D)), ("B", ([0, h.L - .12], [-1, 0], h.D))):
            for u, a, lo, hi, door in I.holes(h)[side]:
                if not door:
                    c = np.array(o) + np.array(U) * (u + a / 2)
                    info[h.name]["windows"].append(out(*c, (lo + hi) / 2))
        u, dw, _ = h.doors["F"]
        t = lambda pts: turned([[*p, 0] for p in pts], h.at, h.yaw)[:, :2]
        w.fence(t([(0, u), (x1, u), (x1, y0), (x0, y0), (x0, y1), (x1, y1), (x1, u + dw), (0, u + dw)]), high=5)
        fl = turned([[x0, y0, I.F], [x1, y0, I.F], [x1, y1, I.F], [x0, y1, I.F], [x1, u, I.F], [.02, u, I.F], [.02, u + dw, I.F], [x1, u + dw, I.F], [.55, u, -.06], [.55, u + dw, -.06]], h.at, h.yaw)
        w.add(fl, [(0, 1, 2), (0, 2, 3), (4, 5, 6), (4, 6, 7), (5, 8, 9), (5, 9, 6)])
        for x, y, a, c, _ in solid:
            w.fence(t([(x - a / 2, y - c / 2), (x + a / 2, y - c / 2), (x + a / 2, y + c / 2), (x - a / 2, y + c / 2), (x - a / 2, y - c / 2)]))
    print("texel", round(b.pack(LM, .012), 4))
    collect(b, None)
    w.make()
    bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/homes.blend", compress=False)
    json.dump(info, open(f"{OUT}/homes.json", "w"), indent=1, default=float)
    print(json.dumps(info, default=float))
    export(GAME + "/models", [("rooms", "static"), ("rooms_collision", "collision")])
    game = lambda p: [round(float(p[0]), 3), round(float(p[2]), 3), round(-float(p[1]), 3)]
    out = {}
    for name, q in info.items():
        h = next(h for h in L.HOUSES if h.name == name)
        out[name] = {k: game(q[k]) for k in ("fire", "middle", "hinge", "other")} | {k: [game(p) for p in q[k]] for k in ("lamps", "candles", "windows")} | {
            "half": q["half"], "floor": q["floor"], "ceiling": q["ceiling"], "yaw": round(h.yaw, 3)}
    json.dump(out, open(GAME + "/homes.json", "w"), ensure_ascii=False, indent="\t")


HOME_ALBEDO = {**dict(stone2=(.40, .33, .25), plaster=(.62, .54, .42), timber=(.12, .085, .06), plank=(.17, .12, .085), clay=(.36, .20, .13), rock=(.32, .27, .21), iron=(.05, .05, .05),
                      dark=(.02, .015, .01), sack=(.45, .35, .22), linen=(.62, .57, .48), wool=(.32, .18, .13), rug=(.30, .2, .14), rope=(.4, .3, .2), crust_long=(.38, .19, .08))}


def shells():
    """구울 때만 쓰는 바깥 껍데기. 창 자리만 뚫려 있다."""
    import inside as I
    v, f = [], []

    def quad(h, pts):
        n = len(v)
        v.extend(turned(np.array(pts, float), h.at, h.yaw).tolist())
        f.append((n, n + 1, n + 2, n + 3))
    for h in [h for h in L.HOUSES if h.opens]:
        x0, x1, y0, y1, C = I.bounds(h)
        x0, x1, y0, y1, lo, hi = x0 - .12, x1 + .12, y0 - .12, y1 + .12, -.05, C + .14
        for z in (lo, hi):
            quad(h, [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)])
        quad(h, [(x0, y0, lo), (x0, y1, lo), (x0, y1, hi), (x0, y0, hi)])
        for side, at in (("F", lambda t, z: (x1, t, z)), ("A", lambda t, z: (t - h.D, y0, z)), ("B", lambda t, z: (-t, y1, z))):
            cut = sorted(q for q in I.holes(h)[side] if not q[4])
            e = [-.3, *sum(([u, u + w] for u, w, *_ in cut), []), (h.L if side == "F" else h.D) + .3]
            for i, (p, q) in enumerate(zip(e[:-1], e[1:])):
                for r, s in ([(lo, hi)] if i % 2 == 0 else [(lo, cut[i // 2][2]), (cut[i // 2][3], hi)]):
                    quad(h, [at(p, r), at(q, r), at(q, s), at(p, s)])
    me = bpy.data.meshes.new("blocker")
    me.from_pydata(v, [], f)
    m = bpy.data.materials.new("blocker")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0, 0, 0, 1)
    me.materials.append(m)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("blocker", me))


def bake_homes(kind, size, samples):
    import inside as I
    bpy.ops.wm.open_mainfile(filepath=f"{OUT}/homes.blend")
    info = json.load(open(f"{OUT}/homes.json"))
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.use_adaptive_sampling = samples, False, False
    sc.cycles.max_bounces = sc.cycles.diffuse_bounces = 6
    sc.cycles.sample_clamp_indirect = 8
    bpy.data.objects.remove(bpy.data.objects["collision"])
    obs = list(bpy.data.collections["static"].objects)
    img = bpy.data.images.new("lm", size, size, alpha=False, float_buffer=True, is_data=True)
    for m in bpy.data.materials:
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        out, t = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeTexImage")
        t.image, nt.nodes.active = img, t
        df, vc, mx = nt.nodes.new("ShaderNodeBsdfDiffuse"), nt.nodes.new("ShaderNodeVertexColor"), nt.nodes.new("ShaderNodeVectorMath")
        vc.layer_name, mx.operation = "Color", "MULTIPLY"
        mx.inputs[1].default_value = HOME_ALBEDO.get(m.name, (.28, .18, .11))
        nt.links.new(vc.outputs[0], mx.inputs[0])
        nt.links.new(mx.outputs[0], df.inputs[0])
        nt.links.new((nt.nodes.new("ShaderNodeBsdfTransparent") if m.name in ("glass", "lampglass") else df).outputs[0], out.inputs[0])
    w = sc.world = bpy.data.worlds.new("w")
    w.use_nodes = True
    (w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground")).inputs[1].default_value = 0.0

    def light(type_, pos, energy, color=(1, 1, 1), **kw):
        l = bpy.data.lights.new("l", type_)
        l.energy, l.color = energy, color
        for k, v in kw.items():
            setattr(l, k, v)
        o = bpy.data.objects.new("l", l)
        o.location = pos
        sc.collection.objects.link(o)
        return o
    shells()
    from mathutils import Vector
    for h in [h for h in L.HOUSES if h.opens]:
        q = info[h.name]
        if kind == "sky":
            for side, way, at in (("F", (-1, 0, 0), lambda u: (.0, u)), ("A", (0, 1, 0), lambda u: (u - h.D, 0)), ("B", (0, -1, 0), lambda u: (-u, h.L))):
                for u, a, lo, hi, door in I.holes(h)[side]:
                    if not door:
                        o = light("AREA", turned([*at(u + a / 2), (lo + hi) / 2], h.at, h.yaw), 26 * a * (hi - lo) / .75, shape="RECTANGLE", size=a, size_y=hi - lo)
                        o.rotation_euler = Vector(turned(way, (0, 0), h.yaw)).to_track_quat("-Z", "Z").to_euler()
                        o.data.spread = np.radians(165)
        if kind == "lamp":
            for x, y, z in q["lamps"]:
                light("POINT", (x, y, z), 10, shadow_soft_size=.04)
            for x, y, z in q["candles"]:
                light("POINT", (x, y, z + .02), 2.6, shadow_soft_size=.015)
        if kind == "fire":
            x, y, z = q["fire"]
            light("POINT", (x, y, z + .10), 58, (1, .40, .10), shadow_soft_size=.16)
            light("POINT", (x, y, z - .10), 20, (1, .30, .06), shadow_soft_size=.08)
    if kind == "sun":
        o = light("SUN", (0, 0, 5), np.pi, angle=np.radians(1.2))
        o.rotation_euler = (np.radians(90 - 36), 0, np.radians(180 - 150))
    for o in bpy.data.objects:
        o.select_set(o in obs)
    for o in obs:
        o.data.uv_layers.active = o.data.uv_layers["Lightmap"]
        o.data.uv_layers["Lightmap"].active_render = True
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, margin=3, use_clear=True, uv_layer="Lightmap")
    a = np.empty(size * size * 4, np.float32)
    img.pixels.foreach_get(a)
    np.save(f"{OUT}/lm_home_{kind}_{size}.npy", a.reshape(size, size, 4)[..., :3].astype(np.float16))
    print(kind, "mean", a.reshape(-1, 4)[:, :3].mean(0))


def thin_out(path, gone):
    """glb에서 gone(이름, 점, 삼각형)이 참인 삼각형만 뺀다. 여러 번 해도 결과가 같다."""
    sys.path.insert(0, os.path.join(HERE, "../forest"))
    import glb
    j, data = glb.split(path)
    for node in j["nodes"]:
        if "mesh" not in node:
            continue
        p = j["meshes"][node["mesh"]]["primitives"][0]
        v = glb.accessor(j, data, p["attributes"]["POSITION"])
        acc = j["accessors"][p["indices"]]
        t = glb.accessor(j, data, p["indices"]).reshape(-1, 3)
        out = gone(node.get("name", ""), v, t)
        if out is None or not out.any():
            continue
        print(os.path.basename(path), node.get("name"), "-", int(out.sum()), "=", int((~out).sum()))
        t = t[~out] if not out.all() else t[:1] * 0
        o = j["bufferViews"][acc["bufferView"]].get("byteOffset", 0) + acc.get("byteOffset", 0)
        raw = t.ravel().astype(glb.TYPE[acc["componentType"]]).tobytes()
        data[o:o + len(raw)] = raw
        acc["count"] = t.size
        acc.pop("min", None), acc.pop("max", None)
    glb.join(path, j, data[:j["buffers"][0]["byteLength"]])


def cut():
    """아랫마을 자리에 있던 옛 들판과 먼 나무를 도려내고, 광장의 막힌 널문을 연다."""
    game = os.path.join(HERE, "../../game")
    x0, x1, y0, y1 = L.OUTER

    def field(name, v, t):
        kind = name.split("__")
        x, y = v[:, 0], -v[:, 2]
        if kind[0] == "land":
            return ((x > 15.5) & (x < x1 - 1) & (y > y0 + 1) & (y < y1 - 1))[t].all(1)
        if kind[0] == "grasscard" or (len(kind) > 1 and kind[1].startswith(("far", "yard"))):
            return ((x > 14.6) & (x < x1 - 2) & (y > y0 + 4) & (y < y1 - 4))[t].any(1)
        return None
    thin_out(f"{game}/alley/models/nature.glb", field)
    # 통로의 길보다 솟은 옛 들판은 길 아래로 누른다
    sys.path.insert(0, os.path.join(HERE, "../forest"))
    import glb as packed
    path = f"{game}/alley/models/nature.glb"
    j, data = packed.split(path)
    acc = j["accessors"][next(m for m in j["meshes"] if m["name"].startswith("land"))["primitives"][0]["attributes"]["POSITION"]]
    v = packed.accessor(j, data, j["accessors"].index(acc)).astype(np.float32).copy()
    v[(v[:, 0] > 14) & (v[:, 0] < 18.6) & (v[:, 2] > 17.4) & (v[:, 2] < 23) & (v[:, 1] > -.3), 1] = -.35
    o, raw = j["bufferViews"][acc["bufferView"]].get("byteOffset", 0) + acc.get("byteOffset", 0), v.tobytes()
    data[o:o + len(raw)] = raw
    packed.join(path, j, bytes(data))
    leaf = lambda name, v, t: None if name.startswith(("cobble", "timber")) else ((np.abs(v[:, 0] - 12.35) < .16) & (np.abs(v[:, 2] - 20.1) < 1.095) & (v[:, 1] > .03) & (v[:, 1] < 2.12))[t].all(1)
    for part in ("static", "shade"):
        thin_out(f"{game}/square/models/{part}.glb", leaf)
    # 광장을 두른 보이지 않는 벽에 문만큼 틈을 낸다
    sys.path.insert(0, os.path.join(HERE, "../forest"))
    import glb
    path = f"{game}/square/models/collision.glb"
    j, data = glb.split(path)
    p = j["meshes"][0]["primitives"][0]
    acc = j["accessors"][p["attributes"]["POSITION"]]
    v, t = glb.accessor(j, data, p["attributes"]["POSITION"]).copy(), glb.accessor(j, data, p["indices"]).reshape(-1, 3)
    wall = (np.abs(v[t][:, :, 0] - 12.1) < .01).all(1)
    if not (v[t[wall]][:, :, 2] < 10).any():
        return print("벽에는 이미 틈이 있다")
    mine = np.unique(t[wall])
    if np.isin(t[~wall], mine).any():
        raise SystemExit("벽의 점을 다른 면도 쓴다")
    v[mine[v[mine, 2] < 10], 2] = 21.25          # 나머지 반쪽은 아랫마을의 collision이 맡는다
    o = j["bufferViews"][acc["bufferView"]].get("byteOffset", 0) + acc.get("byteOffset", 0)
    raw = v.astype(np.float32).tobytes()
    data[o:o + len(raw)] = raw
    glb.join(path, j, data[:j["buffers"][0]["byteLength"]])
    print("벽의 점", len(mine))


def shot(blend, name, shots, albedo, sun=True):
    bpy.ops.wm.open_mainfile(filepath=blend)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.max_bounces, sc.cycles.use_denoising = 12, 2 if sun else 4, True
    sc.render.resolution_x, sc.render.resolution_y = 800, 450
    sc.view_settings.view_transform = "AgX"
    for o in bpy.data.collections["collision"].objects:
        o.hide_render = True
    for m in bpy.data.materials:
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        out, df = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeBsdfDiffuse")
        nt.links.new(df.outputs[0], out.inputs[0])
        leaf = m.name in ("leafcard", "ivy", "cabbage", "grasscard", "wheat") or m.name.startswith(("grass", "fern", "cel", "dand", "nett", "weed", "peri"))
        if leaf:
            df.inputs[0].default_value = (.30, .22, .07, 1) if m.name == "wheat" else (.05, .09, .02, 1)
            continue
        vc, mx = nt.nodes.new("ShaderNodeVertexColor"), nt.nodes.new("ShaderNodeVectorMath")
        vc.layer_name, mx.operation = "Color", "MULTIPLY"
        mx.inputs[1].default_value = albedo.get(m.name, (.18, .13, .08))
        nt.links.new(vc.outputs[0], mx.inputs[0])
        if m.name == "soil":
            sep, mix = nt.nodes.new("ShaderNodeSeparateColor"), nt.nodes.new("ShaderNodeMixRGB")
            nt.links.new(vc.outputs[0], sep.inputs[0])
            nt.links.new(sep.outputs[0], mix.inputs[0])
            mix.inputs[1].default_value, mix.inputs[2].default_value = (.08, .11, .04, 1), (.20, .15, .10, 1)
            nt.links.new(mix.outputs[0], df.inputs[0])
        else:
            nt.links.new(mx.outputs[0], df.inputs[0])
    w = sc.world = bpy.data.worlds.new("w")
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (.55, .7, 1, 1), 1.8 if sun else 3.0
    l = bpy.data.lights.new("sun", "SUN")
    l.energy, l.angle = 7.0, .02
    o = bpy.data.objects.new("sun", l)
    o.rotation_euler = (np.radians(48), 0, np.radians(180 - 114))
    sc.collection.objects.link(o)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    from mathutils import Vector
    for s in shots:
        n, a, c, fov = (s.split(":") + ["70"])[:4]
        a, c = (Vector([float(x) for x in p.split(",")]) for p in (a, c))
        if not sun:
            p = bpy.data.lights.new("fill", "POINT")
            p.energy, p.shadow_soft_size = 60, .3
            q = bpy.data.objects.new("fill", p)
            q.location = a + Vector((0, 0, .5))
            sc.collection.objects.link(q)
        cam.location, cam.rotation_euler = a, (c - a).to_track_quat("-Z", "Y").to_euler()
        cam.data.angle = np.radians(float(fov))
        cam.data.clip_start = .03
        sc.render.filepath = f"{OUT}/{name}_{n}.jpg"
        sc.render.image_settings.file_format = "JPEG"
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    kind = sys.argv[1]
    if kind == "geometry":
        geometry()
    elif kind == "look":
        shot(f"{OUT}/lower.blend", "look", sys.argv[2:], ALBEDO)
    elif kind == "homes":
        homes()
    elif kind == "cut":
        cut()
    elif kind == "look_homes":
        shot(f"{OUT}/homes.blend", "home", sys.argv[2:], HOME_ALBEDO, False)
    elif kind == "bake_homes":
        bake_homes(sys.argv[2], int(sys.argv[3]), min(int(sys.argv[4]), {"lamp": 110, "fire": 110}.get(sys.argv[2], 999)))      # 작은 불에서 오는 빛은 잡티가 적다
    elif kind == "bake":
        alley.bake(sys.argv[2], int(sys.argv[3]), min(int(sys.argv[4]), 100 if sys.argv[2] == "lamp" else 999), f"{OUT}/lower.blend", OUT, f"{ROOT}/square/square.blend", ALBEDO)
