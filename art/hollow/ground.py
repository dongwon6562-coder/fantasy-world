"""안개 속 빈터의 땅. 숲의 땅에서 네모 하나를 도려내고 더 촘촘한 땅과 연못을 끼운다.

bv python art/hollow/ground.py
  -> game/forest/models/land.glb (네모를 도려냄), game/forest/plan.json (나무와 풀을 옮김), game/hollow/models/ground.glb, game/hollow/plan.json
숲의 땅(art/forest/forest.py land)을 다시 만들었으면 이것도 다시 돌린다. 여러 번 돌려도 같다.
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "../forest")]
import glb                              # noqa: E402
import plan as P                        # noqa: E402

GAME = os.path.join(HERE, "../../game")
SQUARE = (12, 31, -130, -109)                    # 도려내는 네모: x 둘, z 둘
MIDDLE, CLEAR = np.array([21.2, -118.6]), 7.4    # 빈터
HOUSE, WAY = np.array([24.3, -121.3]), -.86      # 고목 집의 자리와 문이 바라보는 쪽
POND, WIDE, DEEP = np.array([17.9, -121.6]), 2.9, .62
ISLE = np.array([17.7, -122.0])
WALK = P.spline([(9.6, -108.4), (12.4, -110.6), (15.6, -112.6), (18.4, -114.6), (20.6, -117.2), (22.2, -119.2)])      # 숲길에서 집 앞까지의 흔적
STEP = 1 / 3


def base(x, z):
    """숲의 땅(1m 격자)이 그리는 높이"""
    x0, z0 = np.floor(x), np.floor(z)
    fx, fz = x - x0, z - z0
    a, b, c, d = P.height(x0, z0 + 1), P.height(x0 + 1, z0 + 1), P.height(x0, z0), P.height(x0 + 1, z0)      # 가까운 쪽(z가 큰 쪽)이 윗줄
    u = 1 - fz                                  # 윗줄에서 내려온 만큼
    return np.where(fx >= u, a + (b - a) * fx + (d - b) * u, a + (c - a) * u + (d - c) * fx)


LEVEL = float(np.mean(P.height(*(MIDDLE[:, None] + np.random.default_rng(1).normal(0, 3, (2, 200))))))
WATER = LEVEL - .20


def rim(x, z):
    """연못의 가장자리에서 안쪽이 음수"""
    a = np.arctan2(z - POND[1], x - POND[0])
    return np.hypot(x - POND[0], z - POND[1]) - WIDE * (1 + .10 * np.sin(a * 2 + 1) + .06 * np.sin(a * 5 + .4))


def height(x, z):
    old = base(x, z)
    r = np.hypot(x - MIDDLE[0], z - MIDDLE[1])
    r = np.minimum(r, np.hypot(x - POND[0], z - POND[1]) + 2.6)
    k = P.smooth(CLEAR + 1.8, CLEAR - 2.2, r)
    new = LEVEL + .10 * P.fbm(x * .35, z * .35, 81, 3) + .03 * P.noise(x * 1.7, z * 1.7, 82)
    near = np.hypot(x - HOUSE[0], z - HOUSE[1])
    new = new + (LEVEL + .06 - new) * P.smooth(3.6, 2.5, near) + .16 * np.exp(-((near - 2.9) / .5) ** 2) * 0
    d = P.to_line(x, z, WALK)
    new = new - .05 * P.smooth(.6, .15, d)
    e = rim(x, z)
    bowl = WATER - DEEP * (1 - np.clip(1 + e / WIDE, 0, 1) ** 2.4)
    isle = np.exp(-(np.hypot(x - ISLE[0], z - ISLE[1]) / .55) ** 4)
    bowl = bowl * (1 - isle) + (WATER + .13 + .02 * P.noise(x * 3, z * 3, 83)) * isle
    shore = np.maximum(np.minimum(new, WATER + .05 + .10 * np.maximum(e, 0)), WATER + .015)
    new = np.where(e < 0, bowl, shore + (new - shore) * P.smooth(.4, 2.2, e))
    h = old + (new - old) * k
    h = h - .05 * P.smooth(.6, .15, d) * (1 - k)
    x0, x1, z0, z1 = SQUARE
    edge = np.minimum.reduce([x - x0, x1 - x, z - z0, z1 - z])
    return old + (h - old) * P.smooth(.05, 1.2, edge)


def lay(woods):
    x0, x1, z0, z1 = SQUARE
    xs, zs = np.linspace(x0, x1, round((x1 - x0) / STEP) + 1), np.linspace(z1, z0, round((z1 - z0) / STEP) + 1)
    X, Z = np.meshgrid(xs, zs)
    Y = height(X, Z)
    e = .2
    N = np.stack([height(X - e, Z) - height(X + e, Z), np.full(X.shape, 2 * e), height(X, Z - e) - height(X, Z + e)], -1)
    edge = np.minimum.reduce([X - x0, x1 - X, Z - z0, z1 - Z])[..., None]
    old = np.stack([P.height(X - .5, Z) - P.height(X + .5, Z), np.ones(X.shape), P.height(X, Z - .5) - P.height(X, Z + .5)], -1)
    unit = lambda q: q / np.linalg.norm(q, axis=-1, keepdims=True)
    N = unit(unit(N) + (unit(old) - unit(N)) * P.smooth(1.2, 0, edge))
    open_ = P.shade(X, Z, woods)
    old_open = P.shade(X, Z, woods)
    d_path = np.minimum(P.path_distance(X, Z), P.to_line(X, Z, WALK) + .30)
    d_path = np.minimum(d_path, np.maximum(np.hypot(X - HOUSE[0], Z - HOUSE[1]) - 2.7, .0) + .25)
    floor = 1 - .75 * P.smooth(.55, .95, old_open)
    floor = np.minimum(floor, 1 - .85 * P.smooth(CLEAR, CLEAR - 3, np.hypot(X - MIDDLE[0], Z - MIDDLE[1])))
    e = rim(X, Z)
    water = np.where(e < 3, Y - WATER, Y - P.water_y(X))
    C = np.stack([P.smooth(1.35, .35, d_path) * (e > .3), floor, np.maximum(P.smooth(.45, -.15, e), P.smooth(1.2, .1, P.to_line(X, Z, P.STREAM) - P.stream_width(X))), .5 + .5 * P.fbm(X * .08, Z * .08, 62, 2)], -1)
    h, w = X.shape
    i = np.arange(h * w).reshape(h, w)
    t = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])
    v = np.stack([X, Y, Z], -1).reshape(-1, 3)
    m = glb.Model()
    m.add("ground", v, t, v[:, [0, 2]] / 2.4, N.reshape(-1, 3), C.reshape(-1, 4), np.stack([open_, water], -1).reshape(-1, 2))
    # 연못의 물: 가운데에서 퍼지는 고리. 정점 색은 숲의 개울과 같다
    a, q = np.meshgrid(np.linspace(0, 2 * np.pi, 49), np.linspace(0, 1, 9), indexing="ij")
    r = WIDE * (1 + .10 * np.sin(a * 2 + 1) + .06 * np.sin(a * 5 + .4)) + .25
    px, pz = POND[0] + np.cos(a) * r * q, POND[1] + np.sin(a) * r * q
    deep = np.clip((WATER - height(px, pz)) / .5, 0, 1)
    h, w = px.shape
    i = np.arange(h * w).reshape(h, w)
    t = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])
    v = np.stack([px, np.full(px.shape, WATER), pz], -1).reshape(-1, 3)
    if np.cross(v[t[5, 1]] - v[t[5, 0]], v[t[5, 2]] - v[t[5, 0]])[1] < 0:
        t = t[:, ::-1]
    m.add("water", v, t, v[:, [0, 2]], np.tile([0, 1., 0], (len(v), 1)), np.stack([deep, 1 - q, deep * 0, deep * 0 + 1], -1).reshape(-1, 4))
    os.makedirs(f"{GAME}/hollow/models", exist_ok=True)
    m.save(f"{GAME}/hollow/models/ground.glb")


def cut():
    """숲의 땅에서 네모 안의 삼각형을 뺀다"""
    path = f"{GAME}/forest/models/land.glb"
    j, data = glb.split(path)
    gone = 0
    for mesh in j["meshes"]:
        for prim in mesh["primitives"]:
            v, a = glb.accessor(j, data, prim["attributes"]["POSITION"]), j["accessors"][prim["indices"]]
            if v[:, 1].std() == 0 or mesh["name"] == "water":
                continue
            t = glb.accessor(j, data, prim["indices"]).reshape(-1, 3)
            mid = v[t].mean(1)
            inside = (mid[:, 0] > SQUARE[0]) & (mid[:, 0] < SQUARE[1]) & (mid[:, 2] > SQUARE[2]) & (mid[:, 2] < SQUARE[3])
            if inside.any():
                gone += inside.sum()
                keep = t[~inside]
                view = j["bufferViews"][a["bufferView"]]
                o = view.get("byteOffset", 0) + a.get("byteOffset", 0)
                raw = keep.astype(t.dtype).tobytes()
                data[o:o + len(raw)] = raw
                a["count"] = int(keep.size)
    glb.join(path, j, data)
    print("도려낸 삼각형", gone)


def far_off(x, z):
    """빈터와 거기로 가는 흔적에서 떨어진 정도. 0보다 작으면 비워야 한다"""
    return np.minimum.reduce([np.hypot(x - MIDDLE[0], z - MIDDLE[1]) - CLEAR, np.hypot(x - POND[0], z - POND[1]) - WIDE - 1.6, np.hypot(x - HOUSE[0], z - HOUSE[1]) - 4.0, P.to_line(x, z, WALK) - 1.3])


def sow():
    path = f"{GAME}/forest/plan.json"
    d = json.load(open(path))
    rows = {k: np.array(v).reshape(-1, 6) for k, v in d["plants"].items()}
    grow = {k: np.array(v).reshape(-1, 6) for k, v in d["grow"].items()}
    g = np.random.default_rng(33)
    firs = np.concatenate([rows["fir_a"], rows["fir_b"]])
    moved = 0
    for k in ("fir_a", "fir_b"):                 # 나무의 차례는 그대로 두고 걸어갈 수 없는 숲 안쪽으로 옮긴다
        for i in np.where(far_off(rows[k][:, 0], rows[k][:, 2]) < 0)[0]:
            while True:
                x, z = g.uniform(P.WEST + 8, P.EAST - 6), g.uniform(P.FAR + 4, P.WALK[3] - 2.5)
                if (x < -26 or x > 6) and np.min(np.hypot(firs[:, 0] - x, firs[:, 2] - z)) > 2.2:
                    break
            rows[k][i, :3] = x, P.height(x, z) - .06 * rows[k][i, 4], z
            firs = np.concatenate([firs, rows[k][i:i + 1]])
            moved += 1
    woods = np.concatenate([np.c_[r[:, 0], r[:, 2], r[:, 0] * 0, r[:, 4]] for r in (rows["fir_a"], rows["fir_b"])])
    for group in (rows, grow):
        for k, v in group.items():
            if k.startswith(("fir_", "out_")):
                continue
            x, z = v[:, 0], v[:, 2]
            low = k in ("tuft", "fern")
            bare = np.minimum.reduce([rim(x, z) - .15, np.hypot(x - HOUSE[0], z - HOUSE[1]) - 2.9, P.to_line(x, z, WALK) - .45])
            keep = (bare > 0) if low else (far_off(x, z) > 0)
            group[k] = v = v[keep]
            here = (v[:, 0] > SQUARE[0]) & (v[:, 0] < SQUARE[1]) & (v[:, 2] > SQUARE[2]) & (v[:, 2] < SQUARE[3])
            if here.any():
                v[here, 1] = height(v[here, 0], v[here, 2]) - {"tuft": .02, "fern": .02}.get(k, .03) * v[here, 4]
                v[here, 5] = P.shade(v[here, 0], v[here, 2], woods)
    # 빈터에는 풀이 자란다
    if not d.get("hollow"):
        n = 1500
        x, z = g.uniform(SQUARE[0], SQUARE[1], n), g.uniform(SQUARE[2], SQUARE[3], n)
        keep = (np.hypot(x - MIDDLE[0], z - MIDDLE[1]) < CLEAR + 1.5) & (rim(x, z) > .15) & (np.hypot(x - HOUSE[0], z - HOUSE[1]) > 2.9) & (P.to_line(x, z, WALK) > .5) & (P.fbm(x * .5, z * .5, 84, 2) > -.25)
        x, z = x[keep], z[keep]
        size = g.uniform(.35, .8, len(x))
        rows["tuft"] = np.concatenate([rows["tuft"], np.stack([x, height(x, z) - .02 * size, z, g.uniform(0, 6.28, len(x)), size, P.shade(x, z, woods)], -1)])
        a = g.uniform(0, 6.283, 26)
        x, z = MIDDLE[0] + np.cos(a) * g.uniform(6.6, 8.8, 26), MIDDLE[1] + np.sin(a) * g.uniform(6.6, 8.8, 26)
        ok = (rim(x, z) > .4) & (P.to_line(x, z, WALK) > 1.2) & (np.hypot(x - HOUSE[0], z - HOUSE[1]) > 3.2)
        x, z = x[ok], z[ok]
        size = g.uniform(.9, 1.6, len(x))
        rows["fern"] = np.concatenate([rows["fern"], np.stack([x, height(x, z) - .02, z, g.uniform(0, 6.28, len(x)), size, P.shade(x, z, woods)], -1)])
    r = lambda a: [round(float(q), 3) for q in np.ravel(a)]
    d["plants"], d["grow"], d["hollow"] = {k: r(v) for k, v in rows.items()}, {k: r(v) for k, v in grow.items()}, True
    json.dump(d, open(path, "w"), separators=(",", ":"))
    print("옮긴 나무", moved, "풀", len(rows["tuft"]))
    # 길잡이 표식을 새길 나무: 숲길에서 빈터까지 양옆에서 고른다
    alive = np.concatenate([rows["fir_a"], rows["fir_b"]])
    marks = []
    for at in (.06, .30, .54, .78):
        p = WALK[int(at * len(WALK) * .62)]
        i = min((q for q in range(len(alive)) if q not in marks and alive[q, 4] > .6), key=lambda q: np.hypot(alive[q, 0] - p[0], alive[q, 2] - p[1]))
        marks.append(i)
    json.dump(dict(marks=[r([alive[i, 0], alive[i, 1], alive[i, 2], alive[i, 4]]) for i in marks], house=r([HOUSE[0], LEVEL + .06, HOUSE[1], WAY]), pond=r([POND[0], WATER, POND[1], WIDE]), isle=r([ISLE[0], WATER + .13, ISLE[1]]),
                   middle=r([MIDDLE[0], LEVEL, MIDDLE[1]]), walk=r(WALK[::4]), ring=r([[x, float(height(np.array([x]), np.array([z]))[0]), z] for x, z in [(MIDDLE[0] + np.cos(a) * 10.4, MIDDLE[1] + np.sin(a) * 10.4) for a in np.linspace(0, 2 * np.pi, 24, endpoint=False)]])),
              open(f"{GAME}/hollow/plan.json", "w"), separators=(",", ":"))
    print(open(f"{GAME}/hollow/plan.json").read()[:700])
    return woods


if __name__ == "__main__":
    lay(sow())
    cut()
