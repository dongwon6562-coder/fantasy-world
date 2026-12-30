"""ground.npz를 게임이 읽는 그림과 자리로 바꾼다. ground.py가 먼저다.

gv python maps.py all    height.bin, 바닥의 그림(relief, cover, sunny), 물(water.glb), 심을 자리(plan.json)
그다음 godot --headless --path game -s ../art/wilds/pack.gd  (height.bin → height.res)
"""
import json

from scipy import ndimage as nd
from scipy.spatial import cKDTree

from plan import *          # noqa: F403
import glb
import mountain as M


def load():
    d = np.load(f"{OUT}/ground.npz")
    return {k: d[k] for k in d}


def all():
    from PIL import Image
    d = load()
    H, near, level = d["H"].astype(float), d["near"], d["level"]
    x, z = grid()
    fx, fz = grid(.5)
    up = lambda a, o=1: nd.map_coordinates(a, [(fz - Z0), (fx - X0)], order=o, mode="nearest")
    F = up(H, 3)
    F = np.where(fx < 91, village(fx, fz), F)          # 아랫마을의 땅 밑으로 숨는 턱은 그늘과 비탈에 넣지 않는다
    N = np.stack([-np.gradient(F, .5, axis=1), np.ones_like(F), -np.gradient(F, .5, axis=0)], -1)
    N /= np.linalg.norm(N, axis=-1, keepdims=True)
    sky, first, last = M.sky_and_sun(F, fx, fz)
    # 길은 0.5m 그림에서 다시 재어 매끈하게 한다
    path = np.zeros(F.shape)
    q = np.stack([fx.ravel(), fz.ravel()], -1)
    for k in d:
        if k.startswith("way_"):
            half = 1.7 if k == "way_road" else .75
            dd, _ = cKDTree(d[k][:, [0, 2]]).query(q, distance_upper_bound=4)
            dd = dd.reshape(F.shape) + .35 * fbm(fx * .3, fz * .3, 441, 2)
            path = np.maximum(path, np.where(np.isfinite(dd), smooth(half + .5, half - .5, dd), 0) * (1 if k == "way_road" else .8))
    for at, r in ((TOWER, 5.4), (STONES, 2.6), (FARM, 5.6), ((FARM[0] - 6.5, FARM[1] - 7.5), 1.6), (LAIR, 9), ((407, 11), 0)):          # 풀이 나지 않는 자리
        path = np.maximum(path, .31 * smooth(r + .8, r, np.hypot(fx - at[0], fz - at[1])))
    path = np.maximum(path, .19 * smooth(17, 11, np.hypot(fx - BATTLE[0], fz - BATTLE[1])))          # 싸움터의 풀은 낮다
    n1, n2 = fbm(fx * .06, fz * .06, 442, 3), fbm(fx * .24, fz * .24, 443, 3)
    slope = nd.gaussian_filter(N[..., 1], 1.4)
    bare = smooth(.83, .70, slope + .05 * n2 + .03 * n1)
    lev = np.where(np.isnan(level), -99, level)
    dry = F - up(nd.grey_dilation(lev, 9))
    wet = smooth(.75, .1, dry + .25 * n2)
    trees = sow(H, d, x, z)
    # 나무 밑의 그늘과 낙엽
    crown = np.zeros(H.shape)
    for k, r in (("elder_a", 7.5), ("elder_b", 7), ("fir_a", 2.8), ("fir_b", 2.8), ("oak_a", 6), ("oak_b", 5.5)):
        a = trees[k]
        one = np.zeros(H.shape)
        np.add.at(one, ((a[:, 2] - Z0).round().astype(int), (a[:, 0] - X0).round().astype(int)), a[:, 4] ** 2)
        crown += nd.gaussian_filter(one, r * .55) * (r * r * 1.9)
    open_ = np.exp(-crown * 1.05)
    litter = np.maximum(smooth(.62, .30, open_), smooth(.35, .75, woods(x, z) + .25 * fbm(x * .07, z * .07, 455, 2)))
    open_ = np.minimum(open_, 1 - .62 * smooth(.3, .8, woods(x, z)))
    byte = lambda *a: np.clip(np.dstack(a) * 255 + .5, 0, 255).astype(np.uint8)
    Image.fromarray(byte(N[..., 0] * .5 + .5, N[..., 2] * .5 + .5, sky, path), "RGBA").save(f"{GAME}/textures/relief.png")
    Image.fromarray(byte(up(litter), bare, wet, np.clip(up(open_), .1, 1)), "RGBA").save(f"{GAME}/textures/cover.png")
    Image.fromarray(byte(np.clip((first + .1) / 1.2, 0, 1), np.clip((last + .1) / 1.2, 0, 1), first * 0)[::2, ::2], "RGB").save(f"{GAME}/textures/sunny.png")
    H.astype("<f4").tofile(f"{GAME}/height.bin")
    op = lambda a: open_[(a[:, 2] - Z0).round().astype(int).clip(0, SIZE), (a[:, 0] - X0).round().astype(int).clip(0, SIZE)]
    for k, a in trees.items():
        a[:, 5] = np.clip(op(a) * (1.6 if k.startswith("oak") else 1.0) + (.35 if k.startswith("oak") else .08), .1, 1)
    r2 = lambda a: [round(float(v), 2) for v in np.ravel(a)]
    ways = {k[4:]: r2(d[k][::4]) for k in d if k.startswith("way_")}
    json.dump(dict(area=[X0, Z0, SIZE], plants={k: r2(a) for k, a in trees.items()}, ways=ways, river=r2(d["river"][::4]), outlet=r2(d["outlet"][::4]), lake=[*LAKE, WATER]),
              open(f"{GAME}/plan.json", "w"), separators=(",", ":"))
    print({k: len(a) for k, a in trees.items()}, "숲", (litter > .5).mean().round(2))
    water(H, d, x, z)


def sow(H, d, x, z):
    g = np.random.default_rng(77)
    lines = np.vstack([d[k][:, [0, 2]] for k in d if k.startswith("way_")])
    road, trail = cKDTree(d["way_road"][:, [0, 2]]), cKDTree(lines)
    lev = nd.grey_dilation(np.where(np.isnan(d["level"]), -99, d["level"]), 7)
    gz, gx = np.gradient(H)
    tilt = nd.gaussian_filter(np.hypot(gx, gz), 1)
    at = lambda a, x, z: nd.map_coordinates(a, [z - Z0, x - X0], order=1, mode="nearest")
    off = lambda x, z: trail.query(np.stack([x, z], -1))[0]
    dry = lambda x, z: at(H, x, z) > at(lev, x, z) + .7
    spots = [(TOWER, 13), (STONES, 14), (FARM, 17), (GLADE, 9), (LAIR, 9), (BATTLE, 16), ((407, 11), 11)]
    free = lambda x, z: np.logical_and.reduce([x > 105] + [np.hypot(x - p[0], z - p[1]) > r for p, r in spots])
    taken = [np.zeros((1, 2)) - 999]

    def spread(n, want, gap, clear, away=3.0):
        a, b = g.uniform(X0 + 3, X0 + SIZE - 3, n), g.uniform(Z0 + 3, Z0 + SIZE - 3, n)
        keep = (g.random(n) < want(a, b)) & dry(a, b) & free(a, b) & (off(a, b) > clear)
        a, b = a[keep], b[keep]
        keep = cKDTree(np.vstack(taken)).query(np.stack([a, b], -1))[0] > away
        a, b = a[keep], b[keep]
        gone = np.zeros(len(a), bool)
        for i, j in cKDTree(np.stack([a, b], -1)).query_pairs(gap, output_type="ndarray"):
            if not gone[i]:
                gone[j] = True
        a, b = a[~gone], b[~gone]
        taken.append(np.stack([a, b], -1))
        return a, b

    def rows(a, b, sink, size):
        return np.stack([a, at(H, a, b) - sink, b, g.uniform(0, 6.28, len(a)), size, a * 0], -1)
    out = {}
    deep = lambda a, b: smooth(-20, -60, b + 20 * fbm(a * .02, b * .02, 451, 2))
    big = lambda a, b: woods(a, b) * (at(tilt, a, b) < .75)
    a, b = spread(60000, lambda a, b: big(a, b) * deep(a, b), 7.6, 2.8)
    t = g.random(len(a)) < .55
    s = g.uniform(.78, 1.22, len(a))
    out["elder_a"], out["elder_b"] = rows(a, b, .15, s)[t], rows(a, b, .15, s)[~t]
    out["elder_a"] = np.vstack([out["elder_a"], rows(np.array([GLADE[0]]), np.array([GLADE[1]]), .3, np.array([1.75]))])          # 빈터의 가장 큰 나무
    lone = lambda a, b: smooth(.0, .5, fbm(a * .012 + 3, b * .012, 452, 2)) * .10
    a, b = spread(26000, lambda a, b: np.maximum(big(a, b) * (1 - deep(a, b)) * .9, lone(a, b) * (at(tilt, a, b) < .55)), 7.5, 4.0, 5.0)
    t = g.random(len(a)) < .5
    s = g.uniform(.65, 1.2, len(a))
    out["oak_a"], out["oak_b"] = rows(a, b, .12, s)[t], rows(a, b, .12, s)[~t]
    a, b = spread(26000, lambda a, b: woods(a, b) * (at(tilt, a, b) < .95) * np.where(b < -10, .3 + .7 * smooth(-.2, .3, fbm(a * .03, b * .03, 453, 2)), .12), 3.8, 2.0, 3.4)
    t = g.random(len(a)) < .5
    s = g.uniform(.55, 1.12, len(a))
    out["fir_a"], out["fir_b"] = rows(a, b, .3, s)[t], rows(a, b, .3, s)[~t]
    # 바위: 가파른 데와 벌판 군데군데
    a, b = spread(30000, lambda a, b: np.clip(smooth(.45, .8, at(tilt, a, b)) * .35 + .05 * (fbm(a * .05, b * .05, 454, 2) > .25), 0, 1), 2.2, 1.8, 1.6)
    s = np.minimum(np.exp(g.normal(-.1, .55, len(a))), 3.2)
    out["block"] = rows(a, b, 0, s); out["block"][:, 1] -= (.25 + .75 * at(tilt, a, b)) * s
    a, b = spread(9000, lambda a, b: woods(a, b) * .35, 3.0, 1.9, 1.7)
    s = g.uniform(.6, 1.7, len(a))
    out["boulder"] = rows(a, b, .1, s)
    for kind, n, gap, want in (("log", 2600, 14, .4), ("stump", 2200, 13, .3), ("sapling", 9000, 2.6, .55), ("fern", 60000, .9, .30)):
        a, b = spread(n, lambda a, b: woods(a, b) * want * (1 if kind != "fern" else fbm(a * .09, b * .09, 456, 2) > .05), gap, 1.3 if kind == "fern" else 1.6, .8 if kind == "fern" else 1.8)
        out[kind] = rows(a, b, .05, g.uniform(.7, 1.3, len(a)))
    return out


def water(H, d, x, z):
    """강과 호수의 물. 정점 색: R 깊이, G 물살의 세기. UV는 물길을 따라 잰 미터"""
    from collections import OrderedDict
    m = glb.Model()
    line = np.vstack([d["river"], d["outlet"]])
    mouth = len(d["river"])
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(d["river"][:, [0, 2]], axis=0).T))])
    run2 = 400 + np.concatenate([[0], np.cumsum(np.hypot(*np.diff(d["outlet"][:, [0, 2]], axis=0).T))])
    run = np.concatenate([run, run2])
    dd, i = cKDTree(line[:, [0, 2]]).query(np.stack([x.ravel(), z.ravel()], -1))
    dd, i = dd.reshape(x.shape), i.reshape(x.shape)
    lake = np.hypot(x - LAKE[0], z - LAKE[1]) < LAKE[2] + 14
    ahead = np.vstack([np.gradient(d["river"][:, [0, 2]], axis=0), np.gradient(d["outlet"][:, [0, 2]], axis=0)])
    ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
    side = (x - line[i, 0]) * -ahead[i, 1] + (z - line[i, 2]) * ahead[i, 0]
    calm = np.where(lake, smooth(LAKE[2] - 4, LAKE[2] + 14, np.hypot(x - LAKE[0], z - LAKE[1])), 1.0)
    Y = np.where(lake, WATER, line[i, 1])
    on = np.where(lake, H < WATER + .5, (dd < 7) & (H < Y + .5))
    uv = np.stack([run[i], side], -1)
    uv = np.where(calm[..., None] < .5, np.stack([x, z], -1), uv)
    cells = on[:-1, :-1] & on[1:, :-1] & on[:-1, 1:] & on[1:, 1:]
    kind = calm[:-1, :-1] < .5
    n = 0
    for part, take in (("lake", cells & kind), ("river", cells & ~kind)):
        for r in range(0, SIZE, 80):
            for c in range(0, SIZE, 80):
                rr, cc = np.nonzero(take[r:r + 80, c:c + 80])
                if not len(rr):
                    continue
                rr += r; cc += c
                idx = rr * (SIZE + 1) + cc
                t = np.concatenate([np.stack([idx, idx + 1, idx + SIZE + 2], -1), np.stack([idx, idx + SIZE + 2, idx + SIZE + 1], -1)])
                u, inv = np.unique(t, return_inverse=True)
                a, b = u // (SIZE + 1), u % (SIZE + 1)
                v = np.stack([x[a, b], Y[a, b], z[a, b]], -1)
                w = uv[a, b] if part == "river" else np.stack([x[a, b], z[a, b]], -1)
                deep = np.clip((Y[a, b] - H[a, b]) / 1.0, 0, 1)
                t = inv.reshape(-1, 3)[:, ::-1]
                m.add(f"{part}__{r}_{c}", v, t, w, np.tile([0, 1., 0], (len(v), 1)), np.stack([deep, calm[a, b], deep * 0, deep * 0 + 1], -1))
                n += len(t)
    lane(m, H)
    m.save(f"{GAME}/models/water.glb")
    print("물", n)


def lane(m, H):
    # 아랫마을의 밭 사이로 난 길: 땅에 얹는 얇은 띠. 정점 색 R은 가장자리에서 옅어지는 정도
    p = curve(LANE, .3)
    ahead = np.gradient(p, axis=0); ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
    t = np.linspace(0, 1, len(p))
    half = (.62 + 1.55 * smooth(.35, .9, t))[:, None]
    s = np.linspace(-1, 1, 7)[None]
    a, b = p[:, 0:1] - ahead[:, 1:2] * s * half, p[:, 1:2] + ahead[:, 0:1] * s * half
    hh = nd.map_coordinates(H, [(b - Z0).clip(0), (a - X0).clip(0)], order=1, mode="nearest")
    y = np.maximum(np.where(a < 92.05, soil(a, b), -9), hh) + .03 + .02 * smooth(83, 85, a) * smooth(95, 90, a)
    fade = (1 - np.abs(s) ** 3) * smooth(0, .06, t)[:, None] * smooth(1, .93, t)[:, None]
    idx = np.arange(a.size).reshape(a.shape)
    tri = np.concatenate([np.stack([idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:]], -1).reshape(-1, 3), np.stack([idx[:-1, :-1], idx[1:, 1:], idx[1:, :-1]], -1).reshape(-1, 3)])
    v = np.stack([a, y, b], -1).reshape(-1, 3)
    if np.cross(v[tri[0, 1]] - v[tri[0, 0]], v[tri[0, 2]] - v[tri[0, 0]])[1] < 0:
        tri = tri[:, ::-1]
    m.add("lane__0", v, tri, v[:, [0, 2]], np.tile([0, 1., 0], (len(v), 1)), np.stack([fade, fade * 0, fade * 0, fade * 0 + 1], -1).reshape(-1, 4))


def soil(x, z):
    """아랫마을에 깔린 땅(lower/models/static.glb의 soil)의 높이를 삼각형에서 바로 읽는다"""
    j, data = glb.split(os.path.join(HERE, "../../game/lower/models/static.glb"))
    t = []
    for node in j["nodes"]:
        if node.get("name", "").startswith("soil") and "mesh" in node:
            for p in j["meshes"][node["mesh"]]["primitives"]:
                t.append(glb.accessor(j, data, p["attributes"]["POSITION"])[glb.accessor(j, data, p["indices"]).reshape(-1, 3)])
    t = np.concatenate(t).astype(float)
    a, b, c = (q[t[..., 0].max(1) > x.min() - 1] for q in (t[:, 0], t[:, 1], t[:, 2]))
    det = (b[:, 2] - c[:, 2]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 2] - c[:, 2])
    det[abs(det) < 1e-9] = 1e-9
    out = np.full(x.shape, -9.)
    for i in np.ndindex(x.shape):
        u = ((b[:, 2] - c[:, 2]) * (x[i] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (z[i] - c[:, 2])) / det
        v = ((c[:, 2] - a[:, 2]) * (x[i] - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z[i] - c[:, 2])) / det
        k = (u > -1e-5) & (v > -1e-5) & (u + v < 1 + 1e-5)
        if k.any():
            out[i] = (u * a[:, 1] + v * b[:, 1] + (1 - u - v) * c[:, 1])[k].max()
    return out


def cut():
    """새 땅에 덮이는 옛 들판과 먼 나무를 골목의 모형에서 걷어 낸다. 여러 번 해도 된다"""
    from region import BD, BW, BX, BZ
    path = os.path.join(HERE, "../../game/alley/models/nature.glb")
    j, data = glb.split(path)
    for node in j["nodes"]:
        name = node.get("name", "")
        if "mesh" not in node or not (name.startswith("land") or "__far_" in name):
            continue
        for p in j["meshes"][node["mesh"]]["primitives"]:
            q = glb.accessor(j, data, p["attributes"]["POSITION"])
            a = j["accessors"][p["indices"]]
            t = glb.accessor(j, data, p["indices"]).reshape(-1, 3).copy()
            c = q[t]
            inside = ((c[..., 0] > X0 + 9) | (c[..., 0] > 76) & (c[..., 2] < -133) | (c[..., 0] > 80) & (c[..., 2] > -17) & (c[..., 2] < 67)) & (c[..., 0] < BX + BW - 5) & (c[..., 2] > BZ + 5) & (c[..., 2] < BZ + BD - 5)
            gone = inside.all(1) if name.startswith("land") else inside.any(1)
            t[gone] = 0
            view = j["bufferViews"][a["bufferView"]]
            o = view.get("byteOffset", 0) + a.get("byteOffset", 0)
            data[o:o + t.nbytes] = t.tobytes()
            print(name, "gone", gone.sum(), "of", len(t))
    glb.join(path, j, data)


if __name__ == "__main__":
    globals()[sys.argv[1]]()
