"""broad.npz를 게임이 읽는 그림과 자리로 바꾼다. broad.py가 먼저다.

gv python broad_maps.py fields  밭의 칸을 나눈다 → OUT/fields.npz
gv python broad_maps.py sow     나무, 바위, 울타리, 볏가리를 심을 자리 → OUT/plants.npz (옛 벌판의 것은 plan_old.json에서 그대로 가져온다)
gv python broad_maps.py paint   바닥의 그림(relief, cover, sunny, path, crop) → game/wilds/textures
gv python broad_maps.py plan    높이, 심을 자리, 길, 물 → game/wilds/height.bin, plants.bin, plan.json, models/water.glb
그다음 godot --headless --path game -s ../art/wilds/pack.gd
"""
import json

from scipy import ndimage as nd
from scipy.spatial import cKDTree

from region import *          # noqa: F403
import glb

BALD = []                     # 넓힌 땅의 맨땅(wide_sow.py가 채운다)
WHEAT_, STUBBLE, PLOUGH, GREENS, PASTURE = 1, 2, 3, 4, 5


def load(*more):
    out = {}
    for f in ("broad",) + more:
        d = np.load(f"{OUT}/{f}.npz")
        out.update({k: d[k] for k in d})
    return out


def fields():
    d = load()
    H, near, level = d["H"].astype(float), d["near"], d["level"]
    x, z = broad()
    g = np.random.default_rng(41)
    a = -.10
    wx, wz = x + 16 * fbm(x * .009, z * .009, 521, 2), z + 16 * fbm(x * .009, z * .009, 522, 2)
    u, v = wx * np.cos(a) - wz * np.sin(a), wx * np.sin(a) + wz * np.cos(a)
    cols = [500.]
    while cols[-1] < 1300:
        cols.append(cols[-1] + g.uniform(84, 150))
    c = np.searchsorted(cols, u)
    cell = np.zeros(x.shape, int)
    n, kind, turn = 1, [0], [0.]
    for i in range(1, len(cols) + 1):
        rows = [-900.]
        while rows[-1] < 420:
            rows.append(rows[-1] + g.uniform(34, 86))
        r = np.searchsorted(rows, v)
        cell = np.where(c == i, n + r, cell)
        for _ in range(len(rows) + 1):
            kind.append(int(g.choice([1, 2, 3, 4, 5], p=[.42, .16, .13, .10, .19])))
            turn.append((a if g.random() < .7 else a + np.pi / 2) % np.pi)
        n += len(rows) + 1
    kind, turn = np.array(kind), np.array(turn)
    gz, gx = np.gradient(nd.gaussian_filter(H, 2))
    lev = nd.grey_dilation(np.where(np.isnan(level), -99, level), 15)
    good = (tilled(x, z) > .5) & (near > 3.4) & (groves(x, z) * open_(x, z) < .25) & (open_(x, z) > .5) & (np.hypot(gx, gz) < .24) & (H > lev + .9)
    good = nd.binary_opening(good, iterations=3)
    edge = (nd.grey_dilation(cell, 3) != nd.grey_erosion(cell, 3)) | ~good
    # 조각난 자투리 밭은 풀밭으로 둔다
    room = nd.distance_transform_edt(~edge)
    lab, m = nd.label(good & (room > 1.2))
    size = np.bincount(lab.ravel())
    keep = size[lab] > 500
    room = np.where(good & keep & (lab > 0), room, 0)
    k = np.where(room > 0, kind[cell], 0)
    rim = good & (nd.grey_dilation(cell, 3) != nd.grey_erosion(cell, 3))          # 밭과 밭 사이의 둑
    np.savez_compressed(f"{OUT}/fields.npz", room=room.astype(np.float32), kind=k.astype(np.uint8), turn=turn[cell].astype(np.float32), cell=cell.astype(np.int32), rim=rim)
    print("밭", len(np.unique(cell[room > 0])), {t: round(float((k == t).sum()) / 1e4, 1) for t in range(1, 6)}, "ha")
    from PIL import Image
    im = np.array(Image.open(f"{OUT}/broad.png")).astype(float)
    tone = np.array([[0, 0, 0], [215, 175, 70], [190, 165, 105], [110, 80, 55], [90, 125, 60], [130, 145, 70]], float)
    im = np.where((room > 1)[..., None], im * .3 + tone[k] * .8, im)
    im[near < 1.8] = [240, 215, 165]
    Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save(f"{OUT}/fields.png")


def sow():
    d = load("fields")
    H, near, level = d["H"].astype(float), d["near"], d["level"]
    x, z = broad()
    g = np.random.default_rng(78)
    old = json.load(open(f"{HERE}/plan_old.json"))["plants"]
    at = lambda a, x, z: nd.map_coordinates(a, [z - BZ, x - BX], order=1, mode="nearest")
    gz, gx = np.gradient(H)
    tilt = nd.gaussian_filter(np.hypot(gx, gz), 1)
    lev = nd.grey_dilation(np.where(np.isnan(level), -99, level), 7)
    share = old_share(x, z)
    room, rim = d["room"].astype(float), d["rim"].astype(float)
    wood = groves(x, z) * open_(x, z)
    inside = lambda a, b: (a > BX + 24) & (a < BX + BW - 4) & (b > BZ + 4) & (b < BZ + BD - 4)
    lines = np.vstack([d[k][:, [0, 2]] for k in d if k.startswith("way_")])
    trail = cKDTree(lines)
    wide = np.concatenate([np.full(len(d[k]), 1.6 if k in ("way_king", "way_wheat") else .5) for k in d if k.startswith("way_")])
    off = lambda a, b: (lambda q: q[0] - wide[q[1]])(trail.query(np.stack([a, b], -1), workers=-1))
    out, taken = {}, [np.zeros((1, 2)) - 9999]
    # 옛 벌판에서 그대로 두는 것
    for k, a in old.items():
        a = np.array(a).reshape(-1, 6)
        a = a[(at(share, a[:, 0], a[:, 2]) > .98) & (off(a[:, 0], a[:, 2]) > (3.4 if k[:4] in ("elde", "oak_", "fir_") else 1.4))]
        a = a[np.abs(at(H, a[:, 0], a[:, 2]) - a[:, 1]) < (1.0 if k == "block" else .7)]
        out[k] = [a]
        if k not in ("fern",):
            taken.append(a[:, [0, 2]])

    def spread(n, want, gap, clear, away=3.0, field=False, box=None):
        lo, hi = ((BX + 24, BZ + 4), (BX + BW - 4, BZ + BD - 4)) if box is None else box
        a, b = g.uniform(lo[0], hi[0], n), g.uniform(lo[1], hi[1], n)
        keep = g.random(n) < want(a, b)
        a, b = a[keep], b[keep]
        keep = (at(share, a, b) < .98) & (at(H, a, b) > at(lev, a, b) + .6) & (off(a, b) > clear)
        if not field:
            keep &= at(room, a, b) < .2
        a, b = a[keep], b[keep]
        keep = cKDTree(np.vstack(taken)).query(np.stack([a, b], -1), workers=-1)[0] > away
        a, b = a[keep], b[keep]
        gone = np.zeros(len(a), bool)
        for i, j in cKDTree(np.stack([a, b], -1)).query_pairs(gap, output_type="ndarray"):
            if not gone[i]:
                gone[j] = True
        a, b = a[~gone], b[~gone]
        taken.append(np.stack([a, b], -1))
        return a, b

    def rows(a, b, sink, size, way=None):
        return np.stack([a, at(H, a, b) - sink, b, g.uniform(0, 6.28, len(a)) if way is None else way, np.broadcast_to(size, len(a)), a * 0], -1)

    def two(names, a, b, sink, s, p=.5):
        t = g.random(len(a)) < p
        for name, q in zip(names, (t, ~t)):
            out.setdefault(name, []).append(rows(a[q], b[q], sink, s[q]))
    W = lambda a, b: at(wood, a, b)
    T = lambda a, b: at(tilt, a, b)
    N = lambda a, b, f, s, o=2: fbm(a * f, b * f, s, o)
    clear = lambda a, b: at(open_(x, z), a, b)
    op = open_(x, z)
    clear = lambda a, b: at(op, a, b)
    deep = lambda a, b: smooth(620, 540, a) * smooth(-420, -300, b + 60 * N(a, b, .02, 451))          # 깊은 숲의 자락에만 큰 나무
    a, b = spread(150000, lambda a, b: W(a, b) * deep(a, b) * (T(a, b) < .75), 7.8, 3.0)
    two(("elder_a", "elder_b"), a, b, .15, g.uniform(.78, 1.2, len(a)), .55)
    # 벌판의 떡갈나무: 숲, 밭둑, 길가, 그리고 홀로 선 것
    def oaks(a, b):
        wood_ = W(a, b) * (1 - deep(a, b)) * (.62 + .3 * (N(a, b, .02, 531) > 0))
        bank = at(nd.gaussian_filter(rim, 1.0), a, b) * .16 * smooth(-.1, .25, N(a, b, .011, 532))
        lone = .006 + .05 * smooth(.05, .5, N(a, b, .012, 452))
        return np.maximum.reduce([wood_, bank, lone * clear(a, b)]) * (T(a, b) < .55)
    a, b = spread(150000, oaks, 8.4, 5.2, 5.0)
    two(("oak_a", "oak_b"), a, b, .12, g.uniform(.62, 1.2, len(a)))
    # 강을 따라 선 작은 나무
    line = np.vstack([d[k][:, [0, 2]] for k in ("water_auren", "water_tail", "water_head")])
    shore = cKDTree(line)
    big_ = np.concatenate([np.full(len(d["water_auren"]), 10.5), np.full(len(d["water_tail"]) + len(d["water_head"]), 4.8)])
    def bankside(a, b):
        q, i = shore.query(np.stack([a, b], -1), workers=-1)
        q = q - big_[i]
        return smooth(1.0, 2.5, q) * smooth(13, 5, q) * smooth(-.15, .2, N(a, b, .02, 533)) * .30
    a, b = spread(90000, bankside, 7.0, 5.0, 4.6)
    two(("oak_a", "oak_b"), a, b, .12, g.uniform(.5, .85, len(a)))
    conifer = lambda a, b: np.maximum(smooth(-470, -600, b + 60 * N(a, b, .012, 534)), smooth(1500, 1800, a + 120 * N(a, b, .012, 535)))
    a, b = spread(260000, lambda a, b: np.maximum(W(a, b) * (.10 + .85 * conifer(a, b)), .05 * smooth(1880, 1960, a) * (T(a, b) < .8)) * (T(a, b) < .95), 4.2, 2.6, 3.4)
    two(("fir_a", "fir_b"), a, b, .3, g.uniform(.55, 1.15, len(a)))
    q = np.array(SHADE)
    two(("oak_a", "oak_b"), q[:, 0], q[:, 1], .1, q[:, 2])
    taken.append(q[:, :2])
    # 과수원: 줄 맞춰 심은 낮은 나무
    q = np.stack(np.meshgrid(np.arange(-34, 35, 7.6), np.arange(-26, 27, 7.6)), -1).reshape(-1, 2)
    a, b = ORCHARD[0] + q[:, 0] * .96 + q[:, 1] * .28 + g.normal(0, .35, len(q)), ORCHARD[1] - q[:, 0] * .28 + q[:, 1] * .96 + g.normal(0, .35, len(q))
    keep = (off(a, b) > 2.6) & (g.random(len(a)) < .93)
    two(("oak_a", "oak_b"), a[keep], b[keep], .1, g.uniform(.36, .46, keep.sum()))
    taken.append(np.stack([a, b], -1))
    # 밭의 볏단과 낟가리, 울타리와 산울타리
    kind = d["kind"].astype(float)
    k_at = lambda a, b: d["kind"][(b - BZ).round().astype(int).clip(0, BD), (a - BX).round().astype(int).clip(0, BW)]
    a, b = spread(160000, lambda a, b: (k_at(a, b) == STUBBLE) * (at(room, a, b) > 4) * .8, 6.4, 3.0, 4.0, True)
    t = g.random(len(a)) < .10
    out["stook"], out["rick"] = [rows(a[~t], b[~t], .03, g.uniform(.85, 1.15, (~t).sum()))], [rows(a[t], b[t], .1, g.uniform(.85, 1.2, t.sum()))]
    a, b = spread(9000, lambda a, b: (k_at(a, b) == PASTURE) * (at(room, a, b) > 6) * .12, 24, 6, 6, True)
    out["rick"].append(rows(a, b, .1, g.uniform(.8, 1.2, len(a))))
    out["rail"], out["hedge"] = edging(d, H, x, z, g, off, at, taken)
    for n, (a, b, w, e, t) in enumerate(GARDENS):          # 텃밭을 두른 울타리. 한 칸은 드나드는 데다
        for s in range(4):
            ln, far = (2 * w, e) if s % 2 == 0 else (2 * e, w)
            m = max(round(ln / 3.0), 1)
            for i in range(m):
                if s == n % 4 and i == m // 2:
                    continue
                u, v = (i + .5) * ln / m - ln / 2, far * (1 if s < 2 else -1)
                u, v = (u, v) if s % 2 == 0 else (v, u)
                p, r = (a + u * np.cos(t) + v * np.sin(t), b - u * np.sin(t) + v * np.cos(t)), t + (np.pi / 2 if s % 2 else 0)
                out["hedge" if n % 3 == 1 else "rail"].append(np.array([[p[0], float(at(H, np.array([p[0]]), np.array([p[1]]))[0]), p[1], r % 6.283, .62 if n % 3 == 1 else ln / m / 3.0, 0]]))
    # 바위
    rocky = lambda a, b: np.clip(smooth(.45, .8, T(a, b)) * .30 + .05 * (N(a, b, .05, 454) > .25) * (1 - at(tilled(x, z), a, b)) + .06 * smooth(1700, 1900, a), 0, 1)
    till = tilled(x, z)
    rocky = lambda a, b: np.clip(smooth(.45, .8, T(a, b)) * .30 + .05 * (N(a, b, .05, 454) > .25) * (1 - at(till, a, b)) + .05 * smooth(1700, 1900, a), 0, 1) * np.maximum(clear(a, b), (np.hypot(a - QUARRY[0], b - QUARRY[1]) < 34) * .7)
    a, b = spread(150000, rocky, 2.4, 1.8, 1.6)
    s = np.minimum(np.exp(g.normal(-.1, .55, len(a))) * np.where(a > 1800, 1.35, 1), 3.4)
    r = rows(a, b, 0, s); r[:, 1] -= (.25 + .75 * T(a, b)) * s
    out["block"].append(r)
    a, b = spread(60000, lambda a, b: W(a, b) * .30, 3.4, 1.9, 1.7)
    out["boulder"].append(rows(a, b, .1, g.uniform(.6, 1.7, len(a))))
    for k, n, gap, want in (("log", 16000, 15, .4), ("stump", 14000, 14, .3), ("sapling", 60000, 2.8, .5), ("fern", 330000, 1.0, .26)):
        a, b = spread(n, lambda a, b: W(a, b) * want * (1 if k != "fern" else N(a, b, .09, 456) > .05), gap, 1.3 if k == "fern" else 1.6, .8 if k == "fern" else 1.8)
        out[k].append(rows(a, b, .05, g.uniform(.7, 1.3, len(a))))
    a, b = spread(60000, lambda a, b: bankside(a, b) * 1.2, 2.6, 1.6, 1.8)
    out["sapling"].append(rows(a, b, .05, g.uniform(.6, 1.1, len(a))))
    out = {k: np.vstack(v) for k, v in out.items()}
    np.savez_compressed(f"{OUT}/plants.npz", **out)
    print({k: len(a) for k, a in out.items()})


def paint():
    from PIL import Image
    d = load("fields", "plants")
    H, near, level = d["H"].astype(float), d["near"].astype(float), d["level"]
    x, z = broad()
    F = np.where((x < 91) & (z > -60) & (z < 270), village(x, z), H)
    N = np.stack([-np.gradient(F, 1., axis=1), np.ones_like(F), -np.gradient(F, 1., axis=0)], -1)
    N /= np.linalg.norm(N, axis=-1, keepdims=True)
    fine = nd.zoom(F, (2 * np.array(F.shape) - 1) / np.array(F.shape), order=1, grid_mode=False)
    fx, fz = broad(.5)
    sky, first, last = (a[::2, ::2] for a in M.sky_and_sun(fine, fx, fz))
    # 길은 0.5m 그림에서 다시 재어 매끈하게 한다
    path = np.zeros(fine.shape, np.float32)
    ways = {k[4:]: d[k] for k in d if k.startswith("way_")}
    first_ = np.load(f"{OUT}/ground.npz")
    ways.update({"old_" + k[4:]: first_[k] for k in first_ if k.startswith("way_")})
    rough = .35 * fbm(fx * .3, fz * .3, 441, 2)
    for k, w in ways.items():
        half = {"king": 2.1, "wheat": 1.7, "old_road": 1.7}.get(k, 1.5 if k.endswith("road") else .75)
        p = w[:, [0, 2]]
        lo, hi = p.min(0) - 6, p.max(0) + 6
        c0, r0 = np.maximum(((lo - [BX, BZ]) * 2).astype(int), 0)
        c1, r1 = ((hi - [BX, BZ]) * 2).astype(int) + 1
        box = (slice(r0, r1), slice(c0, c1))
        q, _ = cKDTree(p).query(np.stack([fx[box].ravel(), fz[box].ravel()], -1), distance_upper_bound=5, workers=-1)
        q = q.reshape(fx[box].shape) + rough[box]
        path[box] = np.maximum(path[box], np.where(np.isfinite(q), smooth(half + .5, half - .5, q), 0) * (1 if half > 1 else .8))
    def around(at, r):
        a, b = max(int((at[0] - r - BX) * 2), 0), max(int((at[1] - r - BZ) * 2), 0)
        return slice(b, b + int(4 * r) + 2), slice(a, a + int(4 * r) + 2)
    bald = [(TOWER, 5.4, .31), (STONES, 2.6, .31), (FARM, 5.6, .31), ((FARM[0] - 6.5, FARM[1] - 7.5), 1.6, .31), (LAIR, 9, .31), (MILL, 7.5, .5), (SHEPHERD, 6.5, .31), (FISHER, 6, .31), (INN, 15, .55), (KORNAU, 11, .8), (GATE, 11, .5), (QUARRY, 17, .28)] + BALD
    for at, r, much in bald:
        b_ = around(at, r + 8)
        path[b_] = np.maximum(path[b_], much * smooth(r + 1.2, r - .6, np.hypot(fx[b_] - at[0], fz[b_] - at[1]) + 5 * rough[b_]))
    # 마당: 풀은 짧게 밟혀 있고, 벽 둘레와 문 앞은 흙이 드러났다
    roads = np.vstack([w[:, [0, 2]] for k, w in ways.items() if not k.startswith("old_")])
    lawn = .8 * fbm(fx * .05, fz * .05, 445, 2)
    path = np.maximum(path, .215 * smooth(92, 70, np.hypot(fx - 862, fz + 285) + 14 * lawn))
    path = np.maximum(path, .215 * smooth(44, 30, np.hypot(fx - 1486, fz + 222) + 10 * lawn))
    for hx, hz, yaw, front, r in HOMES:
        a = np.array([hx + np.sin(yaw) * front, hz + np.cos(yaw) * front])
        b = roads[np.hypot(*(roads - a).T).argmin()]
        b_ = around((hx, hz), r + 6 + np.hypot(*(b - a)))
        X, Z, some = fx[b_], fz[b_], rough[b_]
        q = np.hypot(X - hx, Z - hz)
        path[b_] = np.maximum(path[b_], .42 * smooth(r * .85, r * .5, q + 7 * some))
        t = np.clip(((X - a[0]) * (b - a)[0] + (Z - a[1]) * (b - a)[1]) / ((b - a) @ (b - a) + 1e-6), 0, 1)
        path[b_] = np.maximum(path[b_], .72 * smooth(1.15, .35, np.hypot(X - a[0] - t * (b - a)[0], Z - a[1] - t * (b - a)[1]) + 1.6 * some))
    path = np.where(in_garden(fx, fz) > .2, 0, path)
    path = np.maximum(path, .19 * smooth(17, 11, np.hypot(fx - BATTLE[0], fz - BATTLE[1])))
    n1, n2 = fbm(x * .06, z * .06, 442, 3), fbm(x * .24, z * .24, 443, 3)
    slope = nd.gaussian_filter(N[..., 1], .7)
    bare = smooth(.83, .70, slope + .05 * n2 + .03 * n1)
    dig_ = np.hypot(x - QUARRY[0], z - QUARRY[1])
    bare = np.maximum(bare, .75 * smooth(30, 20, dig_ + 8 * n1))
    lev = np.where(np.isnan(level), -99, level)
    wet = smooth(.75, .1, F - nd.grey_dilation(lev, 5) + .25 * n2)
    crown = np.zeros(H.shape)
    for k, r in (("elder_a", 7.5), ("elder_b", 7), ("fir_a", 2.8), ("fir_b", 2.8), ("oak_a", 6), ("oak_b", 5.5)):
        a, one = d[k], np.zeros(H.shape)
        np.add.at(one, ((a[:, 2] - BZ).round().astype(int), (a[:, 0] - BX).round().astype(int)), a[:, 4] ** 2)
        crown += nd.gaussian_filter(one, r * .55) * (r * r * 1.9)
    s = old_share(x, z)
    wood = d["wood"] if "wood" in d else woods(x, z) * s + groves(x, z) * open_(x, z) * (1 - s)
    litter = np.maximum(smooth(.62, .30, np.exp(-crown * 1.05)), smooth(.35, .75, wood + .25 * fbm(x * .07, z * .07, 455, 2)))
    shade = np.minimum(np.exp(-crown * 1.05), 1 - .62 * smooth(.3, .8, wood))
    d["room"] = d["room"] * 1.0
    beds = in_garden(x, z)
    for n, (a, b, w, e, t) in enumerate(GARDENS):
        on = (np.hypot(x - a, z - b) < 14) & (beds > 0)
        d["kind"][on], d["turn"][on], d["room"][on] = (GREENS if n % 4 else PLOUGH), t % np.pi, beds[on] + 1.0
    litter = litter * smooth(1.5, .3, d["room"])
    byte = lambda *a: np.clip(np.dstack(a) * 255 + .5, 0, 255).astype(np.uint8)
    T = f"{GAME}/textures"
    Image.fromarray(byte(N[..., 0] * .5 + .5, N[..., 2] * .5 + .5, sky)).save(f"{T}/relief.png")
    Image.fromarray(byte(litter, bare, wet, np.clip(shade, .1, 1)), "RGBA").save(f"{T}/cover.png")
    Image.fromarray(byte(np.clip((first + .1) / 1.2, 0, 1), np.clip((last + .1) / 1.2, 0, 1), first * 0)).save(f"{T}/sunny.png")
    Image.fromarray(np.clip(path * 255 + .5, 0, 255).astype(np.uint8), "L").save(f"{T}/path.png")
    Image.fromarray(byte(smooth(.4, 2.2, d["room"]), d["kind"] / 8, d["turn"] / np.pi)).save(f"{T}/crop.png")
    # 밭이 든 칸(4m): 0 없음, 1 섞임, 2 가득
    full = ((d["room"] > .5) & (d["kind"] < 5))[:BD, :BW].reshape(BD // 4, 4, BW // 4, 4)
    Image.fromarray(((full.any((1, 3)).astype(np.uint8) + full.all((1, 3))) * 100).astype(np.uint8), "L").save(f"{T}/cells.png")
    np.save(f"{OUT}/shade.npy", shade.astype(np.float32))
    print("그림", relief_size(T))


def relief_size(T):
    return {f: os.path.getsize(f"{T}/{f}") // 1024 for f in ("relief.png", "cover.png", "sunny.png", "path.png", "crop.png")}


def plan():
    d, old = load(), np.load(f"{OUT}/ground.npz")
    p = np.load(f"{OUT}/plants.npz")
    shade = np.load(f"{OUT}/shade.npy")
    H = d["H"].astype(float)
    (np.round(H * 128) / 128).astype("<f4").tofile(f"{GAME}/height.bin")
    counts, flat = {}, []
    for k in p:
        a = p[k].copy()
        at = shade[(a[:, 2] - BZ).round().astype(int).clip(0, BD), (a[:, 0] - BX).round().astype(int).clip(0, BW)]
        a[:, 5] = np.clip(at * (1.6 if k.startswith("oak") else 1.0) + (.35 if k.startswith("oak") else .08), .1, 1)
        counts[k] = len(a) * 6
        flat.append(a.astype("<f4").ravel())
    np.concatenate(flat).tofile(f"{GAME}/plants.bin")
    r2 = lambda a: [round(float(v), 2) for v in np.ravel(a)]
    ways = {k[4:]: r2(old[k][::4]) for k in old if k.startswith("way_")}
    ways.update({k[4:]: r2(d[k][::4]) for k in d if k.startswith("way_")})
    head, tail = d["water_head"], d["water_tail"]
    river = np.vstack([head[:np.hypot(*(head[:, [0, 2]] - old["river"][0, [0, 2]]).T).argmin()], old["river"]])
    outlet = np.vstack([old["outlet"], tail[np.hypot(*(tail[:, [0, 2]] - old["outlet"][-1, [0, 2]]).T).argmin() + 1:]])
    waters = dict(river=(4.0, river), outlet=(4.0, outlet), auren=(10.6, d["water_auren"]))
    json.dump(dict(area=[BX, BZ, BW, BD], plants=counts, ways=ways, waters={k: [w, r2(a[::4])] for k, (w, a) in waters.items()}, lake=[*LAKE, WATER], marsh=[*MARSH, MARSH_WATER]),
              open(f"{GAME}/plan.json", "w"), separators=(",", ":"))
    pour(H, waters, old["H"].astype(float))


def pour(H, waters, small):
    """강과 호수와 늪의 물. 정점 색: R 깊이, G 물살의 세기. UV는 물길을 따라 잰 미터"""
    import maps
    m, n = glb.Model(), {}
    x, z = broad()
    lake = np.hypot(x - LAKE[0], z - LAKE[1]) < LAKE[2] + 14
    calm_lake = smooth(LAKE[2] - 4, LAKE[2] + 14, np.hypot(x - LAKE[0], z - LAKE[1]))
    for name, (half, line) in list(waters.items()) + [("marsh", (0, None)), ("lake", (0, None))]:
        step = 2 if name == "auren" else 1
        if line is not None:
            xy = line[:, [0, 2]]
            run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(xy, axis=0).T))])
            q, i = cKDTree(xy).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=half + 6, workers=-1)
            i = np.minimum(i, len(line) - 1).reshape(x.shape); q = q.reshape(x.shape)
            Y = line[i, 1]
            ahead = np.gradient(xy, axis=0); ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
            side = (x - xy[i, 0]) * -ahead[i, 1] + (z - xy[i, 1]) * ahead[i, 0]
            uv, calm = np.stack([run[i], side], -1), np.ones(x.shape)
            on = (q < half + 3) & (H < Y + .5)
            if name in ("river", "outlet"):          # 호수로 드나드는 데서는 물살이 잦아든다
                on &= ~(lake & (calm_lake < .5))
                calm = np.where(lake, calm_lake, 1.); Y = np.where(lake, WATER, Y)
            if name == "outlet":          # 큰 강에 닿으면 멈춘다
                on &= cKDTree(waters["auren"][1][:, [0, 2]]).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=9, workers=-1)[0].reshape(x.shape) > 8.5
        else:
            far = np.hypot(x - MARSH[0], z - MARSH[1]) < MARSH[2] + 40
            Y = np.full(x.shape, MARSH_WATER if name == "marsh" else WATER)
            on = (far if name == "marsh" else lake & (calm_lake < .5)) & (H < Y + .4)
            uv, calm = np.stack([x, z], -1), np.zeros(x.shape) if name == "marsh" else calm_lake
        o, X, Z, Y, h, u2, ca = (a[::step, ::step] for a in (on, x, z, Y, H, uv, calm))
        cells = (o[:-1, :-1] & o[1:, :-1] & o[:-1, 1:] & o[1:, 1:]) if step == 1 else (o[:-1, :-1] | o[1:, :-1] | o[:-1, 1:] | o[1:, 1:]) & (nd.maximum_filter(np.where(np.isnan(Y), -99, 1), 3)[:-1, :-1] > 0)
        wide = o.shape[1]
        part = "river" if line is not None else name
        big = 80 // step
        for r in range(0, o.shape[0], big):
            for c in range(0, wide, big):
                rr, cc = np.nonzero(cells[r:r + big, c:c + big])
                if not len(rr):
                    continue
                idx = (rr + r) * wide + cc + c
                t = np.concatenate([np.stack([idx, idx + 1, idx + wide + 1], -1), np.stack([idx, idx + wide + 1, idx + wide], -1)])
                k, inv = np.unique(t, return_inverse=True)
                a, b = k // wide, k % wide
                deep = np.clip(Y[a, b] - h[a, b], 0, 1)
                m.add(f"{part}__{name}_{r}_{c}", np.stack([X[a, b], Y[a, b], Z[a, b]], -1), inv.reshape(-1, 3)[:, ::-1], u2[a, b], np.tile([0, 1., 0], (len(k), 1)), np.stack([deep, ca[a, b], deep * 0, deep * 0 + 1], -1))
                n[name] = n.get(name, 0) + len(t)
    maps.lane(m, small)
    m.save(f"{GAME}/models/water.glb")
    print("물", n)


def edging(d, H, x, z, g, off, at, taken):
    """풀밭을 두른 울타리와 밭둑의 산울타리. 밭의 경계를 따라 3m씩 잇는다"""
    room, kind = d["room"], d["kind"]
    hold = nd.maximum_filter((kind == PASTURE) & (room > 1), 7)
    rail, hedge = [], []
    r, c = np.nonzero(d["rim"] & (d["near"] > 5))
    pts = np.stack([c + BX, r + BZ], -1).astype(float)
    tree = cKDTree(pts)
    used = np.zeros(len(pts), bool)
    busy = cKDTree(np.vstack(taken))
    long = 3.0
    for s in g.permutation(len(pts)):
        if used[s]:
            continue
        p, way = pts[s], None
        for _ in range(60):
            near = tree.query_ball_point(p, 4.2)
            used[tree.query_ball_point(p, 2.4)] = True
            q = pts[near] - p
            far = np.hypot(*q.T)
            ok = (far > 2.0) & ~used[near]
            if way is not None:
                ok &= (q @ way) > far * .6
            if not ok.any():
                break
            q = q[ok].mean(0) if way is not None else q[ok][0]
            way = q / (np.hypot(*q) + 1e-9)
            m = p + way * long / 2
            i, j = int(m[1] - BZ), int(m[0] - BX)
            if busy.query(m)[0] > 2.2 and off(m[None, 0], m[None, 1])[0] > 3.0:
                patch = fbm(m[0] * .008, m[1] * .008, 541, 2)
                row = [m[0], float(at(H, m[None, 0], m[None, 1])[0]), m[1], np.arctan2(-way[1], way[0]) % 6.283, 1.0, 0]
                if hold[i, j]:
                    if g.random() > .06:
                        rail.append(row)
                elif patch > -.02 and g.random() > .10:
                    row[4] = g.uniform(.85, 1.2)
                    hedge.append(row)
            p = p + way * long
    return [np.array(rail).reshape(-1, 6)], [np.array(hedge).reshape(-1, 6)]


if __name__ == "__main__":
    globals()[sys.argv[1]]()
