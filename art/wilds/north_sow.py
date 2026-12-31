"""북쪽 산지(north.py)에 숲과 바위를 심고, 온 땅의 그림과 자리를 다시 만든다. wide_sow.py veil, sow가 먼저다.

gv python north_sow.py veil    숲의 짙기 → OUT/veil_all.npz, fields_all.npz
gv python north_sow.py sow     심을 자리 → OUT/plants_all.npz (옛 땅의 것은 plants.npz 그대로)
gv python north_sow.py paint|plan
전나무가 골짜기를 채우고, 해발 90m쯤에서 성겨지다가 끊긴다. 그 위는 바위와 눈이다.
"""
import os
import sys

from scipy import ndimage as nd
from scipy.spatial import cKDTree

import region
import broad_maps as B
import wide as WD
import wide_sow as S
import north as N_
from north import *           # noqa: F403

NEW = SEAM - NZ + 60          # 새로 손대는 줄의 수
LAID = NORTH_LAID             # 사람이 지은 것(north_places.py의 자리)
CLEAR = [(MINE, 74), (ALP, 84), (SPOT["silver"], 17), (SPOT["fort"], 30), (SPOT["stones"], 22), (SPOT["wolf"], 15), (SPOT["ibex"], 16), (SPOT["tower"], 16), (SPOT["sway"], 26), (SPOT["kpass"], 26), (BR, 16), ((1104, -1198), 12), ((1264, -986), 26), ((1953, -1449), 15), ((848, -1323), 27), ((641, -1571), 11), ((986, -919), 10)] + [((q[0], q[1]), q[4] + 2) for q in NORTH_HOMES]


def tops():
    w = np.load(f"{OUT}/whole.npz")
    x, z = np.meshgrid(np.arange(BX, BX + BW + 1, 1.), NZ + np.arange(0, NEW, 1.))
    return w, x, z


def veil():
    w, x, z = tops()
    H, near, level = (w[k][:NEW].astype(float) for k in ("H", "near", "level"))
    f1, f2, mid = fbm(x * .009, z * .009, 821, 4), fbm(x * .03, z * .03, 822, 3), fbm(x * .02, z * .02, 702, 3)
    slope = np.hypot(*np.gradient(nd.gaussian_filter(H, 5)))
    big = nd.distance_transform_edt(np.isnan(level))
    at = lambda p, ax=1., az=1.: np.hypot((x - p[0]) / ax, (z - p[1]) / az)
    tree = f1 + .10 + .35 * f2 + .30 * bell(at((700, -930), 1.3), 210) + .24 * bell(at((330, -1050), 1, 1.6), 200) + .20 * bell(at((1080, -1000), 1, 1.4), 170) + .12 * smooth(30, 8, big) + .25 * smooth(.25, .5, slope)
    tree -= .30 * bell(at(ALP), 250) + .34 * bell(at(MINE), 100)
    wood = smooth(-.10, .14, tree) * smooth(106, 76, H + 22 * f2) * smooth(1.05, .72, slope) * smooth(1.5, 6, near)
    for p, r in CLEAR:
        wood *= smooth(r - 4, r + 10, at(p) + 9 * mid)
    v = np.load(f"{OUT}/veil.npz"); o = OLD - NZ
    pad_ = lambda a, k=0: np.vstack([np.full((o, BW + 1), k, a.dtype), a])
    old = pad_(v["wood"]).astype(float)
    k = smooth(SEAM + 30, SEAM - 100, z + 70 * f1 + 30 * f2) * (1 - 0 * z); k = np.where(z < OLD + 6, 1, k)
    whole = old; whole[:NEW] = wood * k + old[:NEW] * (1 - k)
    brook = np.full(whole.shape, 99.); q = np.ones(x.shape, bool)
    for c in [w[k_] for k_ in w if k_.startswith("water_beck")]:
        q[(c[:, 2] - NZ).round().astype(int).clip(0, NEW - 1), (c[:, 0] - BX).round().astype(int)] = False
    brook[o:] = v["brook"]; brook[:NEW] = np.minimum(brook[:NEW], nd.distance_transform_edt(q))
    bigs = nd.distance_transform_edt(np.isnan(w["level"]))
    np.savez_compressed(f"{OUT}/veil_all.npz", wood=whole.astype(np.float32), first=pad_(v["first"]), brook=brook.astype(np.float32), big=bigs.astype(np.float32))
    f = np.load(f"{OUT}/fields.npz")
    np.savez_compressed(f"{OUT}/fields_all.npz", **{k_: pad_(f[k_]) for k_ in f})
    print("숲", whole[:o].mean().round(2))
    c = np.array([176, 172, 120.]) * np.ones(x.shape + (1,)); r = np.random.default_rng(0).random(x.shape)
    c = np.where((H > 146)[..., None], [226, 230, 238], c); c = np.where((nd.gaussian_filter((r < whole[:NEW] * .025).astype(float), 1.5) > .02)[..., None], [54, 82, 52], c)
    show(H, near, level, "north_veil", c)


def sow():
    w, x, z = tops(); v = np.load(f"{OUT}/veil_all.npz"); base = np.load(f"{OUT}/plants.npz"); f = np.load(f"{OUT}/fields_all.npz")
    H, near, level = (w[k][:NEW].astype(float) for k in ("H", "near", "level"))
    wood, room = v["wood"][:NEW].astype(float), f["room"][:NEW].astype(float)
    was = np.load(f"{OUT}/wide.npz")["H"].astype(float)
    g = np.random.default_rng(1062)
    at = lambda a, x, z: nd.map_coordinates(a, [z - NZ, x - BX], order=1, mode="nearest")
    tilt = np.hypot(*np.gradient(nd.gaussian_filter(H, 1))); lev = nd.grey_dilation(np.where(np.isnan(level), -99, level), 7)
    out, taken = {}, [np.zeros((1, 2)) - 9999]
    TREE = ("elder_a", "elder_b", "oak_a", "oak_b", "fir_a", "fir_b")
    for k in base:                       # 옛 땅의 것. 맞물리는 띠에서만 높이를 맞추고 길과 물에 든 것을 뺀다
        a = base[k].copy(); m = a[:, 2] < SEAM + 40
        b = a[m]; dy = at(H, b[:, 0], b[:, 2]) - nd.map_coordinates(was, [b[:, 2] - OLD, b[:, 0] - BX], order=1, mode="nearest"); b[:, 1] += dy
        ok = (at(near, b[:, 0], b[:, 2]) > (3.4 if k in TREE else 1.6)) | (np.abs(dy) < .05); ok &= (at(H, b[:, 0], b[:, 2]) > at(lev, b[:, 0], b[:, 2]) + .35) | (np.abs(dy) < .05)
        if k in TREE:
            ok &= (np.abs(dy) < .3) | (g.random(len(b)) < at(wood, b[:, 0], b[:, 2]) + .1)
        a = np.vstack([a[~m], b[ok]]); out[k] = [a]
        if k != "fern":
            taken.append(a[a[:, 2] < SEAM + 60][:, [0, 2]])
    lines = np.vstack([w[k][:, [0, 2]] for k in w if k.startswith("way_")]); half = np.concatenate([np.full(len(w[k]), 1.6 if k.endswith("road") else .6) for k in w if k.startswith("way_")])
    trail = cKDTree(lines); off = lambda a, b: (lambda q: q[0] - half[q[1]])(trail.query(np.stack([a, b], -1), workers=-1))
    fresh = smooth(SEAM + 20, SEAM - 110, z)

    def spread(n, want, gap, clear, away=3.0):
        a, b = g.uniform(BX + 5, BX + BW - 5, n), g.uniform(NZ + 4, SEAM + 20, n)
        q = g.random(n) < want(a, b) * at(fresh, a, b); a, b = a[q], b[q]
        q = (at(H, a, b) > at(lev, a, b) + .5) & (off(a, b) > clear) & (at(room, a, b) < .2); a, b = a[q], b[q]
        q = cKDTree(np.vstack(taken)).query(np.stack([a, b], -1), workers=-1)[0] > away; a, b = a[q], b[q]
        gone = np.zeros(len(a), bool)
        for i, j in cKDTree(np.stack([a, b], -1)).query_pairs(gap, output_type="ndarray"):
            if not gone[i]:
                gone[j] = True
        a, b = a[~gone], b[~gone]; taken.append(np.stack([a, b], -1))
        return a, b
    rows = lambda a, b, sink, size: np.stack([a, at(H, a, b) - sink, b, g.uniform(0, 6.28, len(a)), np.broadcast_to(size, len(a)), a * 0], -1)

    def two(names, a, b, sink, s):
        t = g.random(len(a)) < .5
        for name, q in zip(names, (t, ~t)):
            out[name].append(rows(a[q], b[q], sink, s[q]))
    W, T, Y = (lambda a, b: at(wood, a, b)), (lambda a, b: at(tilt, a, b)), (lambda a, b: at(H, a, b))
    N = lambda a, b, f, s, o=2: fbm(a * f, b * f, s, o)
    home = lambda a, b: np.min([np.hypot(a - p[0], b - p[1]) - r for p, r in CLEAR], 0)
    for n, (a, b, wide, deep, t) in enumerate(NORTH_PENS):          # 울타리
        for s in range(4):
            ln, far_ = (2 * wide, deep) if s % 2 == 0 else (2 * deep, wide); m = max(round(ln / 3.0), 1)
            for i in range(m):
                if s == n % 4 and i == m // 2:
                    continue
                u, vv = (i + .5) * ln / m - ln / 2, far_ * (1 if s < 2 else -1); u, vv = (u, vv) if s % 2 == 0 else (vv, u)
                px, pz = np.array([a + u * np.cos(t) + vv * np.sin(t)]), np.array([b - u * np.sin(t) + vv * np.cos(t)])
                if off(px, pz)[0] > 1 and at(H, px, pz)[0] > at(lev, px, pz)[0] + .3:
                    out["rail"].append(np.array([[px[0], at(H, px, pz)[0], pz[0], (t + (np.pi / 2 if s % 2 else 0)) % 6.283, ln / m / 3.0, 0]]))
        q = np.stack(np.meshgrid(np.arange(-wide, wide + 1, 2.), np.arange(-deep, deep + 1, 2.)), -1).reshape(-1, 2); taken.append(q @ np.array([[np.cos(t), -np.sin(t)], [np.sin(t), np.cos(t)]]) + [a, b])
    q = np.array(NORTH_SHADE); out["fir_a"].append(rows(q[::2, 0], q[::2, 1], .2, q[::2, 2])); out["elder_a"].append(rows(q[1::2, 0], q[1::2, 1], .1, q[1::2, 2])); taken.append(q[:, :2])
    q = np.array(NORTH_RICKS); out["rick"].append(rows(q[:, 0], q[:, 1], .05, q[:, 2])); taken.append(q[:, :2])
    # 물가와 낮은 골짜기의 떡갈나무 몇, 나머지는 전나무
    bank = lambda a, b: smooth(3, 6, at(v["big"][:NEW].astype(float), a, b)) * smooth(18, 8, at(v["big"][:NEW].astype(float), a, b)) * .10 * smooth(66, 48, Y(a, b))
    a, b = spread(170000, lambda a, b: np.maximum(W(a, b) * .10 * smooth(60, 44, Y(a, b)), bank(a, b)) * (T(a, b) < .6) * (home(a, b) > 0), 8, 4.6, 4.6)
    two(("oak_a", "oak_b"), a, b, .12, g.uniform(.5, .9, len(a)))
    lone = lambda a, b: .010 * smooth(118, 92, Y(a, b)) * smooth(.05, .3, N(a, b, .014, 852)) * (home(a, b) > 0)
    a, b = spread(420000, lambda a, b: np.maximum(W(a, b) ** 1.2 * .80, lone(a, b)) * (T(a, b) < 1.0), 4.7, 2.8, 3.4)
    high = smooth(60, 104, Y(a, b)); two(("fir_a", "fir_b"), a, b, .3, g.uniform(.55, 1.2, len(a)) * (1 - .45 * high))
    print("전나무", len(a))
    # 바위: 벼랑 밑과 높은 데의 너덜
    rocky = lambda a, b: np.clip(smooth(.5, .9, T(a, b)) * .28 + .10 * smooth(84, 124, Y(a, b)) * smooth(.0, .3, N(a, b, .03, 853)) + .03 * (N(a, b, .05, 854) > .28), 0, 1) * smooth(-8, 4, home(a, b)) * smooth(186, 150, Y(a, b))
    a, b = spread(260000, rocky, 2.6, 1.9, 1.7)
    s = np.minimum(np.exp(g.normal(-.05, .6, len(a))), 3.6); r = rows(a, b, 0, s); r[:, 1] -= (.25 + .75 * T(a, b)) * s; out["block"].append(r)
    a, b = spread(110000, lambda a, b: W(a, b) * .26, 3.4, 1.9, 1.7); out["boulder"].append(rows(a, b, .1, g.uniform(.6, 1.8, len(a))))
    edge = lambda a, b: np.maximum(W(a, b) * .4, smooth(.05, .3, W(a, b)) * smooth(.8, .4, W(a, b)) * .8)
    for k, n, gap, want in (("log", 34000, 15, lambda a, b: W(a, b) * .4), ("stump", 30000, 14, lambda a, b: W(a, b) * .3), ("sapling", 120000, 3.0, edge), ("fern", 560000, 1.0, lambda a, b: W(a, b) * .24 * (N(a, b, .09, 456) > .05) * smooth(88, 66, Y(a, b)))):
        a, b = spread(n, want, gap, 1.3 if k == "fern" else 1.6, .8 if k == "fern" else 1.8); out[k].append(rows(a, b, .05, g.uniform(.7, 1.3, len(a))))
    out = {k: np.vstack(v_) for k, v_ in out.items()}
    np.savez_compressed(f"{OUT}/plants_all.npz", **out)
    print({k: (len(base[k]), len(a)) for k, a in out.items()})


def widen():
    """그림을 만드는 스크립트들이 온 땅을 보게 한다"""
    S.widen()
    region.HOMES.extend(NORTH_HOMES)          # B의 것과 같은 목록이다
    for m in (region, B, WD, S):
        m.BZ = NZ
    region.BD = B.BD = DEEP; S.DEEP = WD.DEEP = DEEP
    def load(*more):
        d = {k: v for f in ("whole", "veil_all") + tuple(q + "_all" for q in more) for k, v in np.load(f"{OUT}/{f}.npz").items()}
        for k, (a, b), r in (("way_highroad", SPOT["sway"], 22.4), ("way_silver", BR, 5.)):          # 다리 밑에는 길을 그리지 않는다
            d[k] = d[k][np.hypot(d[k][:, 0] - a, d[k][:, 2] - b) > r]
        return d
    B.load = load
    B.BALD += [(MINE, 15, .75), (ALP, 12, .6), (SPOT["silver"], 9, .5), (SPOT["fort"], 14, .4), (SPOT["stones"], 7, .31), (SPOT["wolf"], 7, .31), (SPOT["ibex"], 5, .31), (SPOT["tower"], 7, .4), (SPOT["kpass"], 8, .4)]
    S.POND = [(1165, -1240), 130, TARNW, tarn]


def paint():
    widen(); B.paint()


def plan():
    import json
    widen()
    w, old, p, shade = dict(np.load(f"{OUT}/whole.npz")), np.load(f"{OUT}/ground.npz"), np.load(f"{OUT}/plants_all.npz"), np.load(f"{OUT}/shade.npy")
    H = w["H"].astype(float)
    (np.round(H * 128) / 128).astype("<f4").tofile(f"{GAME}/height.bin")
    counts, flat = {}, []
    hidden = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../roads/sites.json")))      # 길가에 숨은 곳. 놓일 자리의 나무와 바위를 비운다
    camps = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../roads/camps.json")))        # 나그네의 쉼터
    for k in p:
        a = p[k].copy()
        for _, hx, hz, _, hr in hidden + camps:
            a = a[np.hypot(a[:, 0] - hx, a[:, 2] - hz) > hr * (1.0 if k in ("fern", "sapling") else 1.25)]
        at = shade[(a[:, 2] - NZ).round().astype(int).clip(0, DEEP), (a[:, 0] - BX).round().astype(int).clip(0, BW)]
        a[:, 5] = np.clip(at * (1.6 if k.startswith("oak") else 1.0) + (.35 if k.startswith("oak") else .08), .1, 1); counts[k] = len(a) * 6; flat.append(a.astype("<f4").ravel())
    np.concatenate(flat).tofile(f"{GAME}/plants.bin")
    r2 = lambda a: [round(float(v), 2) for v in np.ravel(a)]
    ways = {k[4:]: r2(old[k][::4]) for k in old if k.startswith("way_")}; ways.update({k[4:]: r2(w[k][::4]) for k in w if k.startswith("way_")})
    head, tail = w["water_head"], w["water_tail"]
    river = np.vstack([head[:np.hypot(*(head[:, [0, 2]] - old["river"][0, [0, 2]]).T).argmin()], old["river"]])
    outlet = np.vstack([old["outlet"], tail[np.hypot(*(tail[:, [0, 2]] - old["outlet"][-1, [0, 2]]).T).argmin() + 1:]])
    first, then = w["water_auren"], w["water_reach"]; k = np.hypot(*(first[:, [0, 2]] - then[24, [0, 2]]).T).argmin()
    waters = dict(river=(4.0, river), outlet=(4.0, outlet), auren=(10.6, np.vstack([first[:k], then[24:]])), run=(10.6, w["water_run"]), feed=(4.4, w["water_feed"]))
    waters.update({k[6:]: (2.6, w[k]) for k in w if k.startswith(("water_creek", "water_beck"))})
    laid = {k: [list(c), q + ([] if k != "lakeside" else S.shore(H))] for k, (c, q) in {**S.SOUTH_LAID, **LAID}.items()}
    laid.update({"hidden_" + n: [[x, z], [[n, x, z, yaw]]] for n, x, z, yaw, _ in hidden}); laid.update({n: [[x, z], [["waycamp", x, z, yaw]]] for n, x, z, yaw, _ in camps})
    json.dump(dict(area=[BX, NZ, BW, DEEP], plants=counts, ways=ways, waters={k: [h, r2(a[::4])] for k, (h, a) in waters.items()}, lake=[*LAKE, WATER], marsh=[*MARSH, B.MARSH_WATER], mere=[985, 622, 178, WD.MERE_WATER], tarn=[1165, -1240, 118, TARNW], laid=laid), open(f"{GAME}/plan.json", "w"), separators=(",", ":"))
    S.pour(H, waters, old["H"].astype(float))


if __name__ == "__main__":
    globals()[sys.argv[1]]()
