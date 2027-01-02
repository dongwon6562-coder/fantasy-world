"""숲의 모형과 그림을 만든다. fir.py가 먼저다.

bv python forest.py land        땅, 개울, 나무와 풀이 설 자리: models/land.glb, plan.json
bv python forest.py plants      전나무, 바위, 고사리처럼 여러 번 심는 모형: models/plants.glb
bv python forest.py textures    그림: textures/
bv python forest.py cut         옛 땅과 풀을 숲 자리만큼 도려낸다: ../alley/models/nature.glb
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import glb          # noqa: E402

GAME = os.path.join(HERE, "../../game/forest")
OUT = os.environ.get("OUT_DIR", "/root/build") + "/forest"
rng = np.random.default_rng(7)

# --- 땅 -----------------------------------------------------------------


def land():
    import plan as P
    before = P.trees()
    woods = P.make_way(before)
    m = glb.Model()
    xs, zs = np.arange(P.WEST, P.EAST + 1), np.arange(P.NEAR, P.FAR - 1, -1)
    zs = np.concatenate([[-39.6], zs[1:]]).astype(float)       # 골목의 돌길 밑으로 조금 들어간다
    X, Z = np.meshgrid(xs, zs)
    # 개울가와 오솔길의 선이 또렷하도록 격자점을 옆으로 조금 끌어당긴다
    Y = P.height(X, Z)
    e = .5
    N = np.stack([P.height(X - e, Z) - P.height(X + e, Z), np.full(X.shape, 2 * e), P.height(X, Z - e) - P.height(X, Z + e)], -1)
    open_ = P.shade(X, Z, woods)
    d_path, d_water = np.minimum(P.path_distance(X, Z), P.to_line(X, Z, P.TRAIL) + .35), P.to_line(X, Z, P.STREAM)
    floor = P.smooth(-58, -66, Z + 3 * P.fbm(X * .1, Z * .1, 61, 2))
    floor = floor * (1 - .75 * P.smooth(.55, .95, open_))                       # 볕 드는 빈터에는 풀이 자란다
    C = np.stack([P.smooth(1.35, .35, d_path), floor, P.smooth(1.2, .1, d_water - P.stream_width(X)), .5 + .5 * P.fbm(X * .08, Z * .08, 62, 2)], -1)
    step = 21
    for r in range(0, len(zs) - 1, step):
        for c in range(0, len(xs) - 1, step):
            s = np.s_[r:r + step + 1, c:c + step + 1]
            h, w = X[s].shape
            i = np.arange(h * w).reshape(h, w)
            t = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])
            v = np.stack([X[s], Y[s], Z[s]], -1).reshape(-1, 3)
            mid = v[t].mean(1)
            for a, b, far, near in (P.STAIRWELL, P.CRACK):
                gone = (mid[:, 0] > a) & (mid[:, 0] < b) & (mid[:, 2] > far) & (mid[:, 2] < near)
                t, mid = t[~gone], mid[~gone]
            m.add(f"ground__{r // step}_{c // step}", v, t, v[:, [0, 2]] / 2.4, N[s].reshape(-1, 3), C[s].reshape(-1, 4),
                  np.stack([open_[s], Y[s] - P.water_y(X[s])], -1).reshape(-1, 2))
    water(P, m)
    m.save(f"{GAME}/models/land.glb")
    write_plan(P, woods, before)


def water(P, m):
    """개울을 따라 흐르는 물. 정점 색 R은 깊이, G는 물가에서 떨어진 정도"""
    x = np.arange(P.WEST + 6, P.EAST - 5, .5)
    z = P.stream_z(x)
    way = np.stack([np.gradient(x), np.gradient(z)], -1)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    side = np.stack([-way[:, 1], way[:, 0]], -1)
    k = np.linspace(-1, 1, 9)
    run = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(z)))])
    w = P.stream_width(x) + .55
    px, pz = x[:, None] + side[:, :1] * k * w[:, None], z[:, None] + side[:, 1:] * k * w[:, None]
    y = np.repeat(P.water_y(x)[:, None], 9, 1)
    deep = np.clip((y - P.height(px, pz)) / .5, 0, 1)
    r, c = px.shape
    i = np.arange(r * c).reshape(r, c)
    t = np.concatenate([np.stack([i[:-1, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:]], -1).reshape(-1, 3)])
    v = np.stack([px, y, pz], -1).reshape(-1, 3)
    n = np.cross(v[t[0, 1]] - v[t[0, 0]], v[t[0, 2]] - v[t[0, 0]])
    if n[1] < 0:
        t = t[:, ::-1]
    uv = np.stack([np.repeat(run[:, None], 9, 1), k * w[:, None]], -1).reshape(-1, 2)
    m.add("water", v, t, uv, np.tile([0, 1., 0], (len(v), 1)), np.stack([deep, 1 - np.abs(np.broadcast_to(k, (r, c))), deep * 0, deep * 0 + 1], -1).reshape(-1, 4))


def write_plan(P, woods, before):
    """게임이 읽는 자리: 종류마다 [x, y, z, 돌림, 크기, 트인 정도]를 늘어놓은 것"""
    def rows(x, z, turn, size, sink=0.0):
        x, z = np.asarray(x), np.asarray(z)
        return np.stack([x, P.height(x, z) - sink * size, z, turn, size, P.shade(x, z, woods)], -1)

    def sow(n, want, gap, size, sink=.02):
        """want(x, z)만큼 드물거나 촘촘하게, 서로 gap은 떨어지게 심는다"""
        x, z = rng.uniform(P.WEST + 8, P.EAST - 8, n), rng.uniform(P.FAR + 10, -44, n)
        keep = rng.random(n) < want(x, z)
        x, z = x[keep], z[keep]
        from scipy.spatial import cKDTree
        near = cKDTree(np.stack([x, z], -1)).query_pairs(gap, output_type="ndarray")
        gone = np.zeros(len(x), bool)
        for a, b in near:
            if not gone[a]:
                gone[b] = True
        x, z = x[~gone], z[~gone]
        return rows(x, z, rng.uniform(0, 2 * np.pi, len(x)), rng.uniform(*size, len(x)), sink)

    clear = lambda x, z, path=1.1, wet=.5: (P.path_distance(x, z) > path) & (P.to_line(x, z, P.STREAM) > P.stream_width(x) + wet) \
        & (np.hypot(x - P.PLOT[0], z - P.PLOT[1]) > 9)
    wood = lambda x, z: P.smooth(-61, -67, z)
    open_ = lambda x, z: P.shade(x, z, before)       # 유적이 생기기 전과 같은 자리에 심는다
    clump = lambda x, z, f, seed: P.smooth(-.1, .5, P.fbm(x * f, z * f, seed, 2))
    walk = lambda x, z: (x > P.WALK[0] - 6) & (x < P.WALK[1] + 6) & (z > P.WALK[3] - 6)
    plants = {}
    for k in (0, 1):
        s = woods[:, 2] == k
        plants["fir_" + "ab"[k]] = rows(woods[s, 0], woods[s, 1], woods[s, 4], woods[s, 3], .06)
    out = P.beyond()
    for k in (0, 1):
        s = out[:, 2] == k
        x, z = out[s, 0], out[s, 1]
        plants["out_" + "ab"[k]] = np.stack([x, P.land_height(x, -z) - .1, z, out[s, 4], out[s, 3], np.full(s.sum(), .25)], -1)
    plants["fern"] = sow(16000, lambda x, z: walk(x, z) * clear(x, z, .9, .3) * wood(x, z) * clump(x, z, .13, 71) * .55, .75, (.8, 1.7))
    plants["sapling"] = sow(2600, lambda x, z: clear(x, z, 1.5, 1.0) * wood(x, z) * (.25 + .5 * open_(x, z)) * clump(x, z, .1, 72), 1.7, (.55, 1.6), .03)
    plants["tuft"] = sow(60000, lambda x, z: walk(x, z) * clear(x, z, .85, .1) * P.smooth(-57, -63, z) * (.10 + .9 * open_(x, z) ** 1.5) * .85, .34, (.40, .90), .03)
    near_water = lambda x, z: P.smooth(3.4, 1.9, P.to_line(x, z, P.STREAM)) * (P.to_line(x, z, P.STREAM) > P.stream_width(x) - .5)
    away = lambda x, z: np.hypot(x - P.FISHING[0], z - P.FISHING[1]) > 1.6
    plants["stone"] = sow(5200, lambda x, z: walk(x, z) * (P.path_distance(x, z) > 1.2) * away(x, z) * near_water(x, z) * .5, .8, (.25, .75), .10)
    plants["boulder"] = sow(1300, lambda x, z: clear(x, z, 2.6, .2) * wood(x, z) * clump(x, z, .07, 73) * .35, 4.0, (.6, 1.35), .16)
    # 징검돌
    i = np.argmin(np.hypot(P.LOOP[:, 0] + 17.4, P.LOOP[:, 1] + 99))
    cross = [p for p in P.spline(P.LOOP[max(i - 14, 0):i + 16:4], .1) if P.to_line(*p, P.STREAM) < P.stream_width(p[0]) + .25]
    steps, last = [], None
    for p in cross:
        if last is None or np.hypot(*(p - last)) > .80:
            steps.append(p)
            last = p
    steps = np.array(steps)
    y = P.water_y(steps[:, 0])
    k = len(steps)
    plants["step"] = np.stack([steps[:, 0] + rng.normal(0, .05, k), y + .07, steps[:, 1], rng.uniform(0, 6.3, k), rng.uniform(.88, 1.1, k), P.shade(*steps.T, woods)], -1)
    # 쓰러진 나무와 그루터기: 손으로 고른 자리
    def by_hand(spots, sink):
        a = np.array(spots, float)
        r = rows(a[:, 0], a[:, 1], a[:, 2], a[:, 3])
        r[:, 1] -= sink
        return r
    plants["log"] = by_hand([(-18.6, -84.5, .5, 1.5), (1.8, -114.8, 2.2, 1.7), (15.0, -88.0, 1.3, 1.4), (-9.0, -79.0, 2.7, 1.8), (-26.5, -106.0, .9, 1.6), (9.2, -71.0, .2, 1.5)], .02)
    plants["stump"] = by_hand([(-12.2, -73.8, .3, .75), (-24.0, -86.0, 2.0, .9), (8.2, -118.5, 4.0, .85), (9.0, -79.5, 1.0, .8), (-4.0, -121.0, 5.0, .7), (20.5, -72.8, 2.6, .8), (12.0, -73.3, .8, .7)], .06)
    # 캘 것이 나는 자리: 저마다 비 온 뒤에 돋을 수 있는 곳
    spot = lambda n, want, gap: sow(n, lambda x, z: walk(x, z) * (x > P.WALK[0] + 4) * (x < P.WALK[1] - 4) * (z > P.WALK[3] + 4) * clear(x, z, 1.0, .8) * want(x, z), gap, (.85, 1.2), 0)
    foot = lambda x, z: P.smooth(2.6, .7, np.min(np.hypot(np.subtract.outer(x, before[:, 0]), np.subtract.outer(z, before[:, 1])), 1))
    near_path = lambda x, z: .15 + .85 * P.smooth(11, 3, P.path_distance(x, z))
    grow = {"bolete": spot(3200, lambda x, z: foot(x, z) * near_path(x, z) * .22, 3.4), "chanterelle": spot(3200, lambda x, z: wood(x, z) * near_path(x, z) * clump(x, z, .09, 74) * .10 * (z < -90), 4.5),
            "flyagaric": spot(3200, lambda x, z: foot(x, z) * near_path(x, z) * .10, 5.5), "berry": spot(4000, lambda x, z: wood(x, z) * open_(x, z) * near_path(x, z) * .13, 5.0),
            "thyme": spot(4000, lambda x, z: near_water(x, z + 1.0) * .10 + .02 * open_(x, z) * near_path(x, z), 6.0)}
    # 유적과 샛길에는 심지 않는다
    for group in (plants, grow):
        for k, v in group.items():
            if k.startswith(("fir_", "out_")):
                continue
            x, z = v[:, 0], v[:, 2]
            court = np.maximum(np.abs(x - P.RUIN[0]) - 7.6, np.abs(z - P.RUIN[1]) - 6.6)
            low = k in ("tuft", "fern")          # 풀과 고사리는 무너진 벽 밑까지 자란다
            keep = (court > (0 if low else 1.2)) & (P.to_line(x, z, P.TRAIL) > (.55 if low else 1.2)) & (np.hypot(x + 37.5, z + 112.5) > (.9 if low else 2.5))
            group[k] = v[keep]
    r = lambda a: [round(float(q), 3) for q in np.ravel(a)]
    json.dump(dict(plants={k: r(v) for k, v in plants.items()}, grow={k: r(v) for k, v in grow.items()}, walk=list(P.WALK),
                   plot=r([P.PLOT[0], P.height(*P.PLOT), P.PLOT[1]]), fishing=r([P.FISHING[0], P.height(*P.FISHING), P.FISHING[1]]),
                   bridge=r([P.BRIDGE, P.water_y(P.BRIDGE) + P.DECK, P.stream_z(P.BRIDGE), .13]), path=r(P.LOOP[::4]), stream=r(P.STREAM[::10])),
              open(f"{GAME}/plan.json", "w"), separators=(",", ":"))
    print({k: len(v) for k, v in plants.items()}, {k: len(v) for k, v in grow.items()}, "steps", k)


# --- 심는 모형 -------------------------------------------------------------

REACH = (2.9, 2.9, 2.1, 1.3)            # fir.py가 찍은 가지 네 개의 길이
CARD = (3.0, 1.5)
TREES = {"a": 17.6, "b": 12.9}


def branch(row, root, yaw, pitch, reach, wide, roll, full, dark, sway):
    """가지 하나: 위에서 본 카드와 옆에서 본 카드가 십자로 만난다"""
    s = reach / REACH[row]
    out, up = np.array([np.cos(yaw), 0, np.sin(yaw)]), np.array([0, 1., 0])
    side = np.cross(up, out)
    along = np.linspace(0, 1, 3 if full else 2)
    V, T, UV, N, C = [], [], [], [], []
    for col, ax in ((0, side * np.cos(roll) + up * np.sin(roll)), (1, up * np.cos(roll * .6) - side * np.sin(roll * .6))):
        k = sum(map(len, V))
        for a in along:
            length = a * CARD[0] * s
            bend = np.tan(pitch) * length - .055 * length**2 * (1 if pitch > -.1 else .4)
            p = root + out * length + up * bend
            for e in (-1, 1):
                w = CARD[1] / 2 * s * wide
                V.append((p + ax * e * w)[None])
                UV.append([(col + a) / 2, (row + .5 - e * .5 * .98) / 4])
                n = out * (.35 + .5 * a) + up * (.75 if col == 0 else .6) + ax * e * .16
                N.append(n / np.linalg.norm(n))
                C.append([dark * (.42 + .58 * min(a * 1.5, 1)), a * sway, 0, 1])
        for q in range(len(along) - 1):
            o = k + q * 2
            T += [(o, o + 1, o + 3), (o, o + 3, o + 2)]
    return np.concatenate(V), np.array(T), np.array(UV), np.array(N), np.array(C)


def crown(kind, level):
    """줄기를 돌아가며 층층이 난 가지"""
    g = np.random.default_rng(11 if kind == "a" else 12)
    H = TREES[kind]
    V, T, UV, N, C = [], [], [], [], []
    z, turn, layer = 4.6 if kind == "a" else 3.0, 0.0, 0
    while z < H - .25:
        f = z / H
        reach = (.28 + 3.05 * (1 - f) ** .72) * (.72 + .28 * min(1, (z - 2.2) / 3.0))
        n = 6 if f < .8 else 5
        for i in range(n):
            yaw = turn + i * 2 * np.pi / n + g.normal(0, .22)
            size = reach * g.uniform(.80, 1.12)
            pick = g.random()
            roll, lift, up = g.normal(0, .34), g.normal(-.05, .10), g.uniform(-.22, .22)
            if g.random() < (.22 if f < .22 else .04) or (level and (layer * n + i) % 2):
                continue
            row = (0 if pick < .5 else 1) if size > 2.3 else 2 if size > 1.25 else 3
            pitch = np.interp(f, [.1, .5, .85, 1], [-.30, .02, .42, .85]) + lift
            b = branch(row, np.array([0, z + up, 0]), yaw, pitch, size, 1.75 if level else 1.28, roll, not level, np.interp(f, [.1, .45, .9], [.50, .74, 1]), .25 + .75 * f)
            b[4][:, 2] = g.random()
            k = sum(map(len, V))
            for box, part in zip((V, T, UV, N, C), (b[0], b[1] + k, b[2], b[3], b[4])):
                box.append(part)
        z += np.interp(f, [0, 1], [.62, .36])
        turn += 2.4
        layer += 1
    # 우듬지
    for turn in (0, 1.57):
        b = branch(3, np.array([0, H - 1.05, 0]), turn, 0, 1.3, .8, 0, False, 1, 1)
        out = b[0][:, [0, 2]] @ [np.cos(turn), np.sin(turn)]
        half = np.array([-1, 1, -1, 1]) * .42
        b[0][:4] = np.stack([np.cos(turn) * half, H - 1.05 + out[:4], np.sin(turn) * half], -1)
        k = sum(map(len, V))
        for box, part in zip((V, T, UV, N, C), (b[0][:4], b[1][:2] + k, b[2][:4], b[3][:4], b[4][:4])):
            box.append(part)
    return tuple(np.concatenate(k) for k in (V, T, UV, N, C))


def far_card(i, tall):
    """멀리서 보는 나무: 통째로 찍은 그림 두 장을 엇갈려 세운다"""
    V, T, UV, N, C = [], [], [], [], []
    for turn in (0, np.pi / 2):
        d = np.array([np.cos(turn), 0, np.sin(turn)])
        k = len(V)
        for a, b in ((-1, 0), (1, 0), (1, 1), (-1, 1)):
            V.append(d * a * 5 + [0, b * 20 - .1, 0])
            UV.append([(i + .5 + a * .495) / 3, 1 - b])
            N.append(np.array([d[0] * a * .6, .8, d[2] * a * .6]))
            C.append([.55 + .45 * b, b * .6, .5, 1])
        T += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
    return np.array(V), np.array(T), np.array(UV), np.array(N), np.array(C)


def plants():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = glb.Model()
    white = lambda v: np.ones((len(v), 4))
    for k in "ab":
        for level in (0, 1):
            d = np.load(f"{OUT}/fir_trunk_{k}{level}.npz")
            v, t, uv, n = glb.corners(d["v"], d["t"], d["uv"], d["n"])
            swap = lambda q: q[:, [0, 2, 1]] * [1, 1, -1]
            v, n = swap(v), swap(n)
            c = white(v)
            c[:, 0] = np.interp(v[:, 1], [-.1, .5, 3, 8, 17], [.55, .85, .8, .6, .75])
            uv[:, 1] = 1 - uv[:, 1]
            m.add(f"trunk_{k}__{level}", v, t, uv, n, c)
            v, t, uv, n, c = crown(k, level)
            m.add(f"needle_{k}__{level}", v, t, uv, n, c)
            print("fir", k, level, len(d["t"]), len(t))
        m.add(f"far_{k}__2", *far_card("ab".index(k), 20))
    # 어린 전나무: 짧은 가지 카드로 세운다
    g = np.random.default_rng(5)
    V, T, UV, N, C = [], [], [], [], []
    for z in np.linspace(.10, .92, 6):
        for i in range(4):
            b = branch(3 if z > .5 else 2, np.array([0, z, 0]), i * 1.571 + z * 7 + g.normal(0, .2), .25 + z * .5, (.52 - .42 * z) * g.uniform(.85, 1.15), .9, g.normal(0, .3), False, .6 + .4 * z, z)
            k = sum(map(len, V))
            for box, part in zip((V, T, UV, N, C), (b[0], b[1] + k, b[2], b[3], b[4])):
                box.append(part)
    m.add("sapling__0", *(np.concatenate(k) for k in (V, T, UV, N, C)))
    print("sapling", sum(map(len, T)))

    def leafy(name, part, height):
        v, t, uv, n = part
        c = white(v)
        h = np.clip(v[:, 1] / height, 0, 1)
        c[:, 0], c[:, 1], c[:, 2] = .4 + .6 * h, h**1.5, .4
        m.add(name, v, t, uv, n * .3 + [0, .7, 0], c)
    ferns = glb.scan("fern_02")
    leafy("fern__0", ferns["fern_02_a"], .26)
    # 풀 포기: 들판에 쓰는 카드와 같은 그림
    q = np.array([(-.5, 0), (.5, 0), (.5, 1), (-.5, 1)])
    V, T, UV, C = [], [], [], []
    for i, turn in enumerate((.3, .3 + np.pi / 2)):
        d = np.array([np.cos(turn), 0, np.sin(turn)])
        V.append(q[:, :1] * d + q[:, 1:] * [0, .92, 0])
        UV.append(np.stack([((q[:, 0] + .5) * .98 + .01 + i) * .5, (.985 - q[:, 1] * .975) * .5], -1))
        T += [(i * 4, i * 4 + 1, i * 4 + 2), (i * 4, i * 4 + 2, i * 4 + 3)]
        C.append(np.stack([.45 + .55 * q[:, 1], q[:, 1] * .8, q[:, 1] * 0 + .5, q[:, 1] * 0 + 1], -1))
    V = np.concatenate(V)
    m.add("tuft__0", V, np.array(T), np.concatenate(UV), np.tile([0, 1., 0], (len(V), 1)), np.concatenate(C))

    def solid(name, src, tris, size=1.0, drop=0.0):
        v, t, uv, n = glb.decimate(src, tris)
        v = v * size - [0, drop, 0]
        c = white(v)
        c[:, 0] = np.clip(.55 + (v[:, 1] - np.percentile(v[:, 1], 25)) / .5, .5, 1)
        m.add(name, v, t, uv, n, c)
        print(name, len(t), v.min(0).round(2), v.max(0).round(2))
    rocks = glb.scan("rock_moss_set_01")
    for level, tris in enumerate((1000, 260)):             # 04번은 뾰족해서 멀리서 천막처럼 보였다
        solid(f"boulder__{level}", rocks["rock_moss_set_01_rock06"], tris, 1.0, -.10)
    small = glb.scan("rock_moss_set_02")
    for level, tris in enumerate((240, 60)):
        solid(f"stone__{level}", small["rock_moss_set_02_rock12"], tris)
    solid("step__0", flat_stone(small["rock_moss_set_02_rock10"]), 300)
    solid("log__0", glb.scan("dead_tree_trunk")["dead_tree_trunk"], 1100)
    solid("stump__0", glb.scan("tree_stump_01")["tree_stump_01"], 900)
    # 산딸기 덩굴: 잎은 쐐기풀의 것을 빌린다
    v, t, uv, n = glb.scan("nettle_plant")["nettle_plant_small_b_LOD0"]
    v = (v - [v[:, 0].mean(), 0, v[:, 2].mean()]) * [10, 17, 10]
    g = np.random.default_rng(6)
    parts = []
    for turn, x, z, s in ((0, 0, 0, 1), (2.1, .30, .12, .8), (4.0, -.22, .24, .85)):       # 세 포기가 모여 한 덤불
        spin = np.array([[np.cos(turn), 0, np.sin(turn)], [0, 1, 0], [-np.sin(turn), 0, np.cos(turn)]])
        parts.append((v @ spin.T * s + [x, 0, z], t, uv, n @ spin.T, np.ones((len(v), 4))))
    v, t, uv, n, _ = stack(parts)
    fruit = []
    leaf = v[(v[:, 1] > .12)]
    for at in leaf[g.integers(0, len(leaf), 16)]:
        a, b = np.meshgrid(np.linspace(0, 2 * np.pi, 8), np.linspace(0, np.pi, 5))
        d = np.stack([np.cos(a) * np.sin(b), np.cos(b), np.sin(a) * np.sin(b)], -1).reshape(-1, 3)
        k = np.arange(40).reshape(5, 8)
        q = np.concatenate([np.stack([k[:-1, :-1], k[:-1, 1:], k[1:, 1:]], -1).reshape(-1, 3), np.stack([k[:-1, :-1], k[1:, 1:], k[1:, :-1]], -1).reshape(-1, 3)])
        red = np.array([.52, .02, .03]) * g.uniform(.7, 1.2)
        fruit.append((at + [0, -.012, 0] + d * [.013, .015, .013], q, d[:, :2], d, np.concatenate([red * (.7 + .3 * d[:, 1:2]), np.ones((40, 1))], 1)))
    V, T, UV, N, C = stack(fruit)
    m.add("fruit__0", V, T, UV, N, C)
    leafy("bramble__0", (v, t, uv, n), v[:, 1].max())
    print("bramble", len(t), v.min(0).round(2), v.max(0).round(2))
    for name, make in (("bridge__0", bridge), ("rod__0", rod)):
        v, t, uv, n, c = make()
        m.add(name, v, t, uv, n, c)
    m.save(f"{GAME}/models/plants.glb")


def bar(a, b, w, h, seed=0, up=(0, 1., 0), round_=False, thin=1.0):
    """나무토막 하나. round_면 통나무"""
    a, b, up = np.asarray(a, float), np.asarray(b, float), np.asarray(up, float)
    g = np.random.default_rng(seed)
    along = (b - a) / np.linalg.norm(b - a)
    side = np.cross(up, along)
    side /= np.linalg.norm(side)
    up = np.cross(along, side)
    length = np.linalg.norm(b - a)
    if round_:
        k = np.linspace(0, 2 * np.pi, 11)
        ring = np.stack([np.cos(k) * w / 2, np.sin(k) * h / 2], -1)
    else:
        c = min(w, h) * .12
        x, y = w / 2, h / 2
        ring = np.array([(-x + c, -y), (x - c, -y), (x, -y + c), (x, y - c), (x - c, y), (-x + c, y), (-x, y - c), (-x, -y + c), (-x + c, -y)])
    off, run = g.random(2), np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(ring, axis=0), axis=1))])
    V, T, UV, N, C = [], [], [], [], []
    tone = g.uniform(.72, 1.0)
    for i in range(len(ring) - 1):                       # 면마다 따로 두어 모서리가 살아 있다
        p, q = ring[i], ring[i + 1]
        n = np.array([q[1] - p[1], p[0] - q[0]])
        k = len(V)
        for e, s, r in ((a, 1.0, 0), (b, thin, length)):
            for pt, d in ((p, run[i]), (q, run[i + 1])):
                V.append(e + side * pt[0] * s + up * pt[1] * s)
                UV.append([d / .9 + off[0], r / .9 + off[1]])
                m = pt if round_ else n
                N.append(side * m[0] + up * m[1])
                C.append([tone * (.6 if n[1] < 0 and not round_ else 1), 0, 0, 1])
        T += [(k, k + 1, k + 3), (k, k + 3, k + 2)]
    for e, s, sign in ((a, 1.0, -1), (b, thin, 1)):
        k = len(V)
        for pt in ring[:-1]:
            V.append(e + side * pt[0] * s + up * pt[1] * s)
            UV.append([pt[0] / .5 + off[1], pt[1] / .5 + off[0]])
            N.append(along * sign)
            C.append([tone * .8, 0, 0, 1])
        T += [(k, k + i, k + i + 1) for i in range(1, len(ring) - 2)]
    V, T, N = np.array(V), np.array(T), np.array(N)
    f = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
    wrong = (f * N[T].sum(1)).sum(1) < 0
    T = np.where(wrong[:, None], T[:, ::-1], T)
    return V, T, np.array(UV), N, np.array(C)


def stack(parts):
    out, o = [[] for _ in range(5)], 0
    for p in parts:
        for box, a, shift in zip(out, p, (0, o, 0, 0, 0)):
            box.append(a + shift)
        o += len(p[0])
    return [np.concatenate(k) for k in out]


def bridge():
    """통나무 두 개에 널을 얹은 다리. z를 따라 놓이고, 널의 윗면이 y 0이다"""
    g, L = np.random.default_rng(4), 6.6
    parts = [bar((x, -.17, -L / 2), (x + .03, -.17, L / 2), .24, .24, i, round_=True) for i, x in enumerate((-.42, .42))]
    z = -L / 2 + .12
    while z < L / 2 - .1:
        w = g.uniform(.17, .23)
        parts.append(bar((-.72 + g.normal(0, .03), -.022 + g.normal(0, .004), z + g.normal(0, .008)), (.72 + g.normal(0, .03), -.022 + g.normal(0, .004), z + g.normal(0, .008)), w - .02, .045, 60 + int(z * 9)))
        z += w
    for x in (-.70, .70):
        for z in (-2.7, -.9, .9, 2.7):
            parts.append(bar((x, -.30, z), (x + g.normal(0, .02), .86, z + g.normal(0, .02)), .085, .085, int(z * 7) + 50, up=(0, 0, 1.), round_=True))
        parts.append(bar((x, .80, -2.95), (x, .82, 2.95), .07, .07, 71, round_=True))
    return stack(parts)


def rod():
    """낚싯대: 손잡이가 원점이고 -z로 뻗는다. 끝은 (0, .28, -2.5)"""
    at = [(0, 0, .35), (0, .02, -.4), (0, .075, -1.1), (0, .16, -1.8), (0, .28, -2.5)]
    w = [.032, .027, .020, .013, .006]
    return stack([bar(at[i], at[i + 1], w[i], w[i], 80, round_=True, thin=w[i + 1] / w[i]) for i in range(4)] + [bar((0, -.004, .33), (0, .014, -.10), .040, .040, 81, round_=True)])


def flat_stone(part):
    """딛고 건너기 좋게 윗면을 눌러 놓은 돌. 윗면의 높이가 0이다"""
    v, t, uv, n = part
    v = (v - [v[:, 0].mean(), 0, v[:, 2].mean()]) * [.42, .9, .46]
    top = np.percentile(v[:, 1], 88)
    v[:, 1] = np.where(v[:, 1] > top - .10, top - .10 + (v[:, 1] - top + .10) * .30, v[:, 1])
    v[:, 1] -= np.percentile(v[:, 1], 97)
    return v, t, uv, n


# --- 그림 -----------------------------------------------------------------


def textures():
    import textures as T            # art/alley
    from PIL import Image
    T.T = f"{GAME}/textures"
    ph = T.PH
    T.surface("litter", "forrest_ground_01", 1024)
    T.surface("pebble", "ganges_river_pebbles", 1024)
    for name in ("rock_moss_set_01", "rock_moss_set_02", "dead_tree_trunk"):     # 그루터기의 그림은 빵집 것을 나눠 쓴다
        T.model(name, 1024 if name != "dead_tree_trunk" else 512)
    for k in "ab":
        d = f"{ph}/mod/fir_tree_01/textures/fir_tree_01_trunk_{k}_"
        T.save("trunk_" + k, T.read(d + "diff_1k.jpg", 1024), 86)
        n, r = T.read(d + "nor_gl_1k.jpg", 1024), T.read(d + "arm_1k.jpg", 1024)
        T.save("trunk_" + k + "_n", np.dstack([n[..., 0], n[..., 1], r[..., 1], r[..., 0]]), 88, True)

    def sheet(name, c, quality=90):
        c = c.astype(np.float32)
        a = np.clip(c[..., 3], 0, 1)
        rgb = np.clip(np.where(c[..., 3:] > .02, c[..., :3] / np.maximum(c[..., 3:], .02), 0), 0, 1)
        rgb = np.where(rgb < .0031, rgb * 12.92, 1.055 * np.maximum(rgb, 1e-6) ** (1 / 2.4) - .055) * 255
        side = max(rgb.shape[:2])               # 번지게 하는 계산은 정사각형에서 한다
        full = np.zeros((side, side, 4), np.float32)
        full[:rgb.shape[0], :rgb.shape[1], :3], full[:a.shape[0], :a.shape[1], 3] = rgb, a * 255
        full[..., :3] = T.bleed(full[..., :3], full[..., 3])
        T.save(name, full[:rgb.shape[0], :rgb.shape[1]], quality, True, True)
    d = np.load(f"{OUT}/fir_cards.npz")
    c, n = d["color"].astype(np.float32), d["normal"].astype(np.float32)
    h, w = c.shape[0] // 4, c.shape[1] // 2
    ramp = np.ones(w, np.float32)
    ramp[:int(w * .06)] = 0                 # 잘린 가지 토막이 줄기 옆에 떠 있지 않게
    for q in (0, 1):
        c[:, q * w:(q + 1) * w] *= ramp[None, :, None]
    # 가지마다 위아래 끝의 한 줄을 비워 옆 그림이 새어 들지 않게 한다
    for q in range(4):
        c[q * h:q * h + 6] = c[(q + 1) * h - 6:(q + 1) * h] = 0
    sheet("needles", c)
    a = np.clip(n[..., 3:], 0, 1)
    nn = np.where(a > .05, n[..., :3] / np.maximum(a, .05), .5) * 255
    grey = np.full(a.shape[:2], 255., np.float32)
    small = lambda q: np.asarray(Image.fromarray(np.clip(q, 0, 255).astype(np.uint8)).resize((1024, 1024), Image.LANCZOS)).astype(np.float32)
    T.save("needles_n", small(np.dstack([nn[..., 0], nn[..., 1], grey * .75, grey])), 88, True)
    if os.path.exists(f"{OUT}/fir_far.npz"):
        f = np.load(f"{OUT}/fir_far.npz")["color"].astype(np.float32)
        im = [np.asarray(Image.fromarray(f[..., k]).resize((768, 512), Image.BOX)) for k in range(4)]
        sheet("fir_far", np.dstack(im))


# --- 옛 땅 도려내기 -----------------------------------------------------------


def cut():
    """옛 땅, 들판의 풀, 먼 나무에서 새 숲과 겹치는 삼각형만 뺀다. 여러 번 해도 결과가 같다"""
    import plan as P
    path = os.path.join(HERE, "../../game/alley/models/nature.glb")
    j, data = glb.split(path)
    for node in j["nodes"]:
        name = node.get("name", "")
        kind = name.split("__")
        if "mesh" not in node or not (kind[0] in ("land", "grasscard") or kind[1].startswith("far") or kind[1].startswith("yard")):
            continue
        p = j["meshes"][node["mesh"]]["primitives"][0]
        v = glb.accessor(j, data, p["attributes"]["POSITION"])
        acc = j["accessors"][p["indices"]]
        t = glb.accessor(j, data, p["indices"]).reshape(-1, 3)
        x, z = v[:, 0], v[:, 2]
        if kind[0] == "land":           # 세 점이 모두 새 땅 안쪽에 있는 것만
            gone = ((x > P.WEST + 4) & (x < P.EAST - 4) & (z < P.NEAR - .3) & (z > P.FAR + 4))[t].all(1)
            gone |= ((np.abs(x + 4.4) < 5.5)[t].all(1) & ((z < -40) & (z > -46))[t].any(1))      # 문 앞
        elif kind[0] == "grasscard":
            d = P.path_distance(x, z)
            gone = (((z < -62.5) & (x > P.WEST + 6) & (x < P.EAST - 6)) | ((z < -40) & (d < .95)) | (np.hypot(x - P.PLOT[0], z - P.PLOT[1]) < 9))[t].any(1)
        else:
            gone = ((x > P.WEST - 2) & (x < P.EAST + 2) & (z < -46) & (z > P.FAR - 2))[t].any(1)
        t = t[~gone] if not gone.all() else t[:1] * 0      # 빈 조각은 읽지 못하므로 점 하나로 접어 둔다
        print(name, "-", int(gone.sum()), "=", len(t))
        if not gone.any():
            continue
        o = j["bufferViews"][acc["bufferView"]].get("byteOffset", 0) + acc.get("byteOffset", 0)
        raw = t.ravel().astype(glb.TYPE[acc["componentType"]]).tobytes()
        data[o:o + len(raw)] = raw
        acc["count"] = t.size
        acc.pop("min", None), acc.pop("max", None)
    glb.join(path, j, data[:j["buffers"][0]["byteLength"]])
    # 골목 끝의 문을 막고 있던 보이지 않는 벽
    path = os.path.join(HERE, "../../game/alley/models/collision.glb")
    j, data = glb.split(path)
    p = j["meshes"][0]["primitives"][0]
    v, t = glb.accessor(j, data, p["attributes"]["POSITION"]), glb.accessor(j, data, p["indices"]).reshape(-1, 3)
    wall = (np.abs(v[t][:, :, 2] + 39.2) < .02).all(1)
    print("gate wall", wall.sum())
    acc = j["accessors"][p["indices"]]
    o = j["bufferViews"][acc["bufferView"]].get("byteOffset", 0) + acc.get("byteOffset", 0)
    raw = t[~wall].ravel().astype(glb.TYPE[acc["componentType"]]).tobytes()
    data[o:o + len(raw)] = raw
    acc["count"] = int((~wall).sum() * 3)
    glb.join(path, j, data[:j["buffers"][0]["byteLength"]])


if __name__ == "__main__":
    os.makedirs(f"{GAME}/models", exist_ok=True)
    os.makedirs(f"{GAME}/textures", exist_ok=True)
    sys.path.insert(0, os.path.join(HERE, "../alley"))
    {"land": land, "plants": plants, "textures": textures, "cut": cut}[sys.argv[1]]()
