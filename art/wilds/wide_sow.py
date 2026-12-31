"""넓힌 땅(wide.py)에 숲과 밭과 포도밭을 앉힌다.

gv python wide_sow.py veil    숲의 짙기와 밭의 칸 → OUT/veil.npz
gv python wide_sow.py sow     심을 자리 → OUT/plants.npz (이미 있던 땅의 것은 plants_base.npz에서 골라 쓴다)
gv python wide_sow.py paint|plan   broad_maps.py의 같은 일을 넓힌 땅으로
숲은 가파르고 높은 데와 물가에서 짙어지고 가장자리로 갈수록 성기다. 밭은 비탈을 따라 난 칸을 통째로 쓰거나 버리므로 둘레가 들쭉날쭉하다.
"""
import sys

from scipy import ndimage as nd
from scipy.spatial import cKDTree

import region
import broad_maps as B
from wide import *            # noqa: F403

VINES = 6                     # 포도밭: 바닥은 풀밭이고 덩굴 줄이 선다
CLEAR = [(SEE, 92), (VINE, 84), (SPOT["deer"], 15), (SPOT["boar"], 17), (SPOT["char"], 17), (SPOT["cave"], 13), (SPOT["tomb"], 15), (SPOT["mill"], 17), (SPOT["spring"], 13), (SPOT["bandit"], 19), ((801, 1276), 30), (BRIDGE, 26)]


def pad(a, v=0):
    out = np.full((DEEP + 1, BW + 1), v, a.dtype)
    out[:a.shape[0]] = a
    return out


def half(f, a, s=4):
    """성긴 격자에서 셈한 부드러운 값을 1m 격자로"""
    x, z = wide_(s)
    v = f(x, z)
    return nd.zoom(v, (np.array(a) - 1) / (np.array(v.shape) - 1) + 0, order=1, grid_mode=False) if False else nd.map_coordinates(v, np.meshgrid(np.arange(a[0]) / s, np.arange(a[1]) / s, indexing="ij"), order=1, mode="nearest")


def veil():
    w = np.load(f"{OUT}/wide.npz")
    H, near, level = w["H"].astype(float), w["near"].astype(float), w["level"]
    x, z = wide_()
    sh = x.shape
    n = lambda f, s, o=3: half(lambda a, b: fbm(a * f, b * f, s, o), sh, 2 if f > .03 else 4)
    hum, mid, low = n(.009, 709, 4), n(.02, 702), n(.06, 703, 2)
    slope = np.hypot(*np.gradient(nd.gaussian_filter(H, 6)))
    face = np.gradient(nd.gaussian_filter(H, 14))[0]
    creek = [w[k][:, [0, 2]] for k in w if k.startswith("water_creek")]
    big = nd.distance_transform_edt(np.isnan(level))
    q = np.ones(sh, bool)
    for c in creek:
        q[(c[:, 1] - BZ).round().astype(int).clip(0, DEEP), (c[:, 0] - BX).round().astype(int).clip(0, BW)] = False
    brook = nd.distance_transform_edt(q)
    # 이미 있던 땅
    o = pad(old_share(*broad()))
    first = pad((woods(*broad()) * old_share(*broad()) + groves(*broad()) * open_(*broad()) * (1 - old_share(*broad()))).astype(np.float32))
    free = pad(open_(*broad()).astype(np.float32), 1)
    fb = np.load(f"{OUT}/fields_base.npz")
    room, kind, turn, cell, rim = (pad(fb[k]) for k in ("room", "kind", "turn", "cell", "rim"))
    # 네모난 밀밭: 마을에서 먼 칸부터 들쭉날쭉 버리고, 버린 칸의 얼마는 작은 숲이 된다
    far_ = np.hypot((x - 885) / 345, (z + 175) / 400) + .85 * hum + .3 * mid
    m = room > .5
    size = np.maximum(np.bincount(cell[m], minlength=cell.max() + 1), 1)
    score = np.bincount(cell[m], far_[m], cell.max() + 1) / size
    luck = np.random.default_rng(12).random(cell.max() + 1)
    drop = (score > .86) | (luck < .07)
    room = np.where(drop[cell], 0, room)
    # 남은 밭도 물가와 언덕 쪽은 안으로 파고든다
    bite = smooth(.95, 1.12, far_ + .25 * low)
    room = np.where(bite > .5, 0, room)
    patch = drop[cell] & (cell > 0) & (luck[cell] > .45) & m
    patch = nd.gaussian_filter((nd.binary_erosion(patch, iterations=7)).astype(float), 9)
    # 숲
    home = np.min([np.hypot(x - p[0], z - p[1]) for p in (SEE, VINE)], 0)
    tree = 1.25 * smooth(.14, .42, slope) + .70 * smooth(18, 46, H) + .55 * smooth(26, 8, brook) + .30 * smooth(34, 12, big) + 1.15 * hum - .12 - .75 * smooth(420, 160, home + 80 * mid)
    tree += .75 * smooth(600, 420, x + 130 * hum) + .55 * smooth(1690, 1830, x + 130 * hum) + .45 * smooth(1000, 1160, z + 140 * hum)
    blur = nd.gaussian_filter(first, 26)
    was = .30 + 1.05 * (blur - .5) + .75 * hum + .30 * mid + .55 * smooth(.16, .45, slope) + .9 * patch + .25 * smooth(30, 10, big)
    was = np.maximum(was, .1 + first * .55 * (o > .02))
    s = smooth(170, 330, z + 70 * mid)
    tree = np.maximum(tree * s + (was + .22) * (1 - s), 0)
    tree = np.maximum(tree, (.4 + .5 * blur) * smooth(330, 230, z + 60 * mid) * smooth(.35, .6, blur))
    wood = smooth(.40, .74, tree + .16 * low + .10 * mid)          # 가장자리는 60m쯤에 걸쳐 성겨진다
    wood = np.maximum(wood, first * (o > .02))
    wood = np.where((z < 270) & (o <= .02), wood * free, wood)
    wood *= smooth(1.5, 6, near)
    for p, r in CLEAR:
        d = np.hypot(x - p[0], z - p[1]) + 9 * mid
        wood *= smooth(r - 4, r + 10, d)
    # 남쪽의 밭과 포도밭
    x_, z_ = x + 26 * hum + 9 * mid, z + 26 * n(.009, 717) + 7 * low
    ux, uz = (x_ * np.cos(.45) + z_ * np.sin(.45)) * .56, (-x_ * np.sin(.45) + z_ * np.cos(.45)) * 1.25
    box = (slice(960, None), slice(None))
    g = np.random.default_rng(5)
    U = np.stack([ux[box], uz[box]], -1)
    sd = np.stack([g.uniform(U[..., 0].min(), U[..., 0].max(), 1700), g.uniform(U[..., 1].min(), U[..., 1].max(), 1700)], -1)
    small = U[::6, ::6].reshape(-1, 2)
    for _ in range(2):
        i = cKDTree(sd).query(small)[1]
        k = np.bincount(i, minlength=len(sd))
        sd = np.where(k[:, None] > 0, np.stack([np.bincount(i, small[:, j], len(sd)) for j in (0, 1)], -1) / np.maximum(k, 1)[:, None], sd)
    dd, i = cKDTree(sd).query(U.reshape(-1, 2), k=2, workers=-1)
    own = i[:, 0].reshape(U.shape[:2])
    c_ = np.bincount(own.ravel(), minlength=len(sd))
    mean = lambda A: (np.bincount(own.ravel(), np.asarray(A)[box].ravel().astype(float), len(sd)) / np.maximum(c_, 1))
    mw, ms, mh = mean(wood), mean(slope), mean(hum)
    dry = (big > 15) & (brook > 6) & (near > 3.2) & (wood < .3) & (slope < .42) & (H > MERE_WATER + 1.2)
    farm = (ms < .14) & (mw < .4) & (mean(np.hypot(x - SEE[0], z - SEE[1])) + 220 * mh < 350)
    farm |= (ms < .13) & (mw < .3) & (mean(z) < 420) & (mean(x) + 200 * mh > 620) & (mean(x) < 1120)
    vine = (ms > .05) & (ms < .36) & (mean(face) < .08) & (mean(np.hypot(x - VINE[0], z - VINE[1])) + 260 * mh < 300) & (mw < .5) & ~farm
    luck = g.random(len(sd))
    farm &= luck > .10
    vine &= luck > .06
    keep = np.ones(sh, bool)
    for p, r in ((SEE, 74), (VINE, 34), (SPOT["char"], 22), (SPOT["mill"], 20)) + tuple(((q[0], q[1]), q[4] + 3) for q in SOUTH_HOMES) + tuple(((q[0], q[1]), q[2] + 4) for q in SOUTH_GARDENS):
        keep &= np.hypot(x - p[0], z - p[1]) + 10 * mid > r
    good = nd.binary_opening((dry & keep)[box] & (farm | vine)[own] & (z[box] > 240), iterations=3)
    line = nd.grey_dilation(own, 3) != nd.grey_erosion(own, 3)
    rm = nd.distance_transform_edt(good & ~line)
    lab, k = nd.label(rm > 1.2)
    rm = np.where(np.bincount(lab.ravel())[lab] > 420, rm, 0) * (lab > 0)
    kinds = g.choice([1, 2, 3, 4, 5], len(sd), p=[.34, .14, .13, .12, .27])
    kinds = np.where(vine & (g.random(len(sd)) > .10), VINES, kinds)
    gz, gx = np.gradient(nd.gaussian_filter(H, 12))
    along = np.arctan2(mean(gz), mean(gx))          # 이랑과 덩굴 줄은 비탈을 가로지른다
    base = cell.max() + 1
    new = (rm > 0) & (room[box] <= 0)
    room[box] = np.where(new, rm, room[box])
    kind[box] = np.where(new, kinds[own], kind[box])
    turn[box] = np.where(new, (along[own] + np.pi / 2) % np.pi, turn[box])
    cell[box] = np.where(good & (cell[box] == 0) | new, own + base, cell[box])
    # 밭의 귀퉁이를 둥글린다
    on = room > 0
    core = nd.distance_transform_edt(on) > 11
    on &= nd.distance_transform_edt(~core) < 11.5
    room = np.where(on, np.minimum(room, nd.distance_transform_edt(on)), 0)
    kind = np.where(room > 0, kind, 0)
    rim = (rim | pad(np.zeros((1, BW + 1), bool)))
    rim[box] |= good & line
    rim &= nd.maximum_filter(room > 0, 9)
    wood = np.where(room > 0, 0, wood * smooth(0, 5, nd.distance_transform_edt(room <= 0)))
    np.savez_compressed(f"{OUT}/fields.npz", room=room.astype(np.float32), kind=kind.astype(np.uint8), turn=turn.astype(np.float32), cell=cell.astype(np.int32), rim=rim)
    np.savez_compressed(f"{OUT}/veil.npz", wood=wood.astype(np.float32), first=first.astype(np.float32), brook=brook.astype(np.float32), big=big.astype(np.float32))
    print("숲", wood.mean().round(2), {t: round(float((kind == t).sum()) / 1e4, 1) for t in range(1, 7)}, "ha")
    tone = np.array([[176, 178, 118], [214, 178, 80], [196, 172, 112], [122, 94, 68], [104, 136, 70], [140, 156, 84], [150, 112, 120]], float)
    c = tone[kind]
    c = np.where(rim[..., None], [84, 104, 52], c)
    r = np.random.default_rng(0).random(sh)
    c = np.where((nd.gaussian_filter((r < wood * .012).astype(float), 1.8) > .02)[..., None], [58, 82, 42], c)
    show(H, near, level, "veil", c)


def sow():
    w, f, v = (dict(np.load(f"{OUT}/{k}.npz")) for k in ("wide", "fields", "veil"))
    H, near, level, wood, first = w["H"].astype(float), w["near"].astype(float), w["level"], v["wood"].astype(float), v["first"].astype(float)
    was = np.load(f"{OUT}/broad_base.npz")["H"].astype(float)
    base = np.load(f"{OUT}/plants_base.npz")
    room, rim, kind = f["room"].astype(float), f["rim"], f["kind"]
    x, z = wide_()
    g = np.random.default_rng(161)
    at = lambda a, x, z: nd.map_coordinates(a, [z - BZ, x - BX], order=1, mode="nearest")
    tilt = np.hypot(*np.gradient(nd.gaussian_filter(H, 1)))
    lev = nd.grey_dilation(np.where(np.isnan(level), -99, level), 7)
    near0 = np.load(f"{OUT}/broad_base.npz")["near"].astype(float)
    TREE = ("elder_a", "elder_b", "oak_a", "oak_b", "fir_a", "fir_b")
    FARM_ = ("stook", "rick", "rail", "hedge")
    out, taken = {}, [np.zeros((1, 2)) - 9999]
    room0 = np.load(f"{OUT}/fields_base.npz")["room"]
    for k in base:                       # 이미 있던 것: 땅이 달라진 만큼 올리거나 내리고, 길과 물과 새 밭에 든 것, 버린 밭의 것, 성겨진 숲의 나무는 뺀다
        a = base[k].copy()
        a[:, 1] += at(H, a[:, 0], a[:, 2]) - at(was, a[:, 0], a[:, 2])
        n_, n0 = at(near, a[:, 0], a[:, 2]), at(near0, a[:, 0], a[:, 2])
        ok = (n_ > (3.6 if k in TREE else 1.6)) | (n_ > n0 - .3)
        ok &= (H[(a[:, 2] - BZ).round().astype(int), (a[:, 0] - BX).round().astype(int)] > at(lev, a[:, 0], a[:, 2]) + .35) | (np.abs(at(H, a[:, 0], a[:, 2]) - at(was, a[:, 0], a[:, 2])) < .12)
        if k in FARM_:
            r_ = nd.maximum_filter(room, 9)
            home = np.array([[q[0], q[1]] for q in region.GARDENS])
            ok &= (at(r_, a[:, 0], a[:, 2]) > .4) | (at(nd.maximum_filter(room0, 9), a[:, 0], a[:, 2]) < .3) | (cKDTree(home).query(a[:, [0, 2]])[0] < 14)
        elif k != "block":
            new, old = at(wood, a[:, 0], a[:, 2]), at(first, a[:, 0], a[:, 2])
            thin = np.where(old > .3, np.clip((new + .12) / np.maximum(old, .1), 0, 1), 1)
            ok &= (g.random(len(a)) < thin) & (at(room, a[:, 0], a[:, 2]) < .4)
        else:
            ok &= at(tilt, a[:, 0], a[:, 2]) > np.minimum(.40, .8 * at(np.hypot(*np.gradient(nd.gaussian_filter(was, 1))), a[:, 0], a[:, 2]))          # 언덕이 부드러워진 데의 바위
        out[k] = [a[ok]]
        if k != "fern":
            taken.append(a[ok][:, [0, 2]])
        print(k, len(a), ok.sum(), end="; ")
    print()
    # 새로 심을 데: 남쪽 전부와, 이미 있던 땅에서 숲이 짙어진 만큼
    south = smooth(238, 262, z + 8 * fbm(x * .03, z * .03, 811, 2))
    more = np.clip((wood - first) / np.maximum(wood, .05), 0, 1) * (first < .9)
    share = np.where(z > 270, 1, np.maximum(south, more * (wood > .1)))
    grow = wood * share
    lines = np.vstack([w[k][:, [0, 2]] for k in w if k.startswith("way_")])
    broad_ = np.concatenate([np.full(len(w[k]), 1.6 if k in ("way_king", "way_wheat") or k.endswith("road") else .6) for k in w if k.startswith("way_")])
    trail = cKDTree(lines)
    off = lambda a, b: (lambda q: q[0] - broad_[q[1]])(trail.query(np.stack([a, b], -1), workers=-1))
    lo, hi = (BX + 5, BZ + 4), (BX + BW - 5, SOUTH - 5)

    def spread(n, want, gap, clear, away=3.0, field=False):
        a, b = g.uniform(lo[0], hi[0], n), g.uniform(lo[1], hi[1], n)
        keep = g.random(n) < want(a, b)
        a, b = a[keep], b[keep]
        keep = (at(H, a, b) > at(lev, a, b) + .5) & (off(a, b) > clear)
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
            out[name].append(rows(a[q], b[q], sink, s[q]))
    W, T = lambda a, b: at(grow, a, b), lambda a, b: at(tilt, a, b)
    N = lambda a, b, f, s, o=2: fbm(a * f, b * f, s, o)
    S_ = lambda a, b: at(south, a, b)
    # 큰 나무는 서쪽 깊은 골짜기의 개울가, 전나무는 높은 데, 나머지는 떡갈나무
    old_wood = lambda a, b: smooth(480, 330, a + 90 * N(a, b, .01, 812)) * smooth(480, 620, b + 90 * N(a, b, .01, 813))
    high = lambda a, b: smooth(26, 52, at(H, a, b) + 26 * N(a, b, .012, 534))
    a, b = spread(120000, lambda a, b: W(a, b) * old_wood(a, b) * (1 - .8 * high(a, b)) * (T(a, b) < .75), 8.2, 3.2)
    two(("elder_a", "elder_b"), a, b, .15, g.uniform(.72, 1.15, len(a)), .55)
    hedge_ = nd.gaussian_filter(rim.astype(float), 1.0)
    brook, big = v["brook"].astype(float), v["big"].astype(float)
    def oaks(a, b):
        wood_ = W(a, b) ** 1.3 * (1 - old_wood(a, b)) * (1 - .8 * high(a, b)) * (.45 + .45 * (N(a, b, .02, 531) > 0))
        bank = at(hedge_, a, b) * .14 * smooth(-.1, .25, N(a, b, .011, 532)) * S_(a, b)
        lone = (.004 + .035 * smooth(.05, .5, N(a, b, .012, 452))) * S_(a, b)
        side = np.maximum(smooth(16, 5, at(brook, a, b)) * .30, smooth(3, 6, at(big, a, b)) * smooth(20, 9, at(big, a, b)) * .20 * smooth(-.15, .2, N(a, b, .02, 533))) * S_(a, b)
        home = np.min([np.hypot(a - p[0], b - p[1]) - r for p, r in CLEAR], 0)
        return np.maximum.reduce([wood_, bank, lone, side]) * (T(a, b) < .6) * smooth(-2, 6, home)
    a, b = spread(230000, oaks, 7.6, 5.0, 4.6)
    two(("oak_a", "oak_b"), a, b, .12, g.uniform(.55, 1.2, len(a)) * (.75 + .25 * at(wood, a, b)))
    a, b = spread(300000, lambda a, b: W(a, b) * (.05 + .75 * high(a, b)) * (T(a, b) < .95), 4.4, 2.8, 3.4)
    two(("fir_a", "fir_b"), a, b, .3, g.uniform(.5, 1.15, len(a)))
    # 밭
    k_at = lambda a, b: kind[(b - BZ).round().astype(int).clip(0, DEEP), (a - BX).round().astype(int).clip(0, BW)]
    a, b = spread(200000, lambda a, b: (k_at(a, b) == B.STUBBLE) * (at(room, a, b) > 4) * .8 * (b > 235), 6.4, 3.0, 4.0, True)
    t = g.random(len(a)) < .10
    out["stook"].append(rows(a[~t], b[~t], .03, g.uniform(.85, 1.15, (~t).sum()))); out["rick"].append(rows(a[t], b[t], .1, g.uniform(.85, 1.2, t.sum())))
    a, b = spread(12000, lambda a, b: (k_at(a, b) == B.PASTURE) * (at(room, a, b) > 6) * .12 * (b > 235), 24, 6, 6, True)
    out["rick"].append(rows(a, b, .1, g.uniform(.8, 1.2, len(a))))
    cut = (z > 235)
    rail, hedge = B.edging(dict(room=np.where(cut, room, 0), kind=kind, rim=rim & cut, near=near), H, x, z, g, off, at, taken)
    out["rail"] += rail; out["hedge"] += hedge
    # 포도 덩굴: 밭마다 비탈을 가로질러 줄을 맞춘다
    vines = []
    for c in np.unique(f["cell"][kind == VINES]):
        r_, c_ = np.nonzero((f["cell"] == c) & (kind == VINES))
        if len(r_) < 200:
            continue
        px, pz = c_ + BX, r_ + BZ
        q = float(f["turn"][r_[0], c_[0]]); d, e = np.array([np.cos(q), np.sin(q)]), np.array([-np.sin(q), np.cos(q)])
        m = np.array([px.mean(), pz.mean()])
        L = np.hypot(np.ptp(px), np.ptp(pz)) / 2 + 3
        u, t = np.meshgrid(np.arange(-L, L, 3.0), np.arange(-L, L, 3.1))
        p = m + u.ravel()[:, None] * d + t.ravel()[:, None] * e
        ok = (p[:, 0] > BX) & (p[:, 0] < BX + BW) & (p[:, 1] > BZ) & (p[:, 1] < SOUTH)
        p = p[ok]
        ok = (at(room * ((f["cell"] == c)), p[:, 0], p[:, 1]) > 1.6) & (off(p[:, 0], p[:, 1]) > 2.4) & (g.random(len(p)) < .97)
        p = p[ok]
        up = (at(H, *(p + d * 1.5).T) - at(H, *(p - d * 1.5).T)) / 3
        vines.append(np.stack([p[:, 0], at(H, *p.T), p[:, 1], np.full(len(p), -q % 6.283), g.uniform(.92, 1.08, len(p)), up * 0], -1)[np.abs(up) < .30])
    out["vine"] = [np.vstack(vines)]
    q = np.array(SOUTH_SHADE)
    out["oak_a"].append(rows(q[::2, 0], q[::2, 1], .1, q[::2, 2])); out["oak_b"].append(rows(q[1::2, 0], q[1::2, 1], .1, q[1::2, 2])); taken.append(q[:, :2])
    for n, (a, b, wide, deep, t) in enumerate(SOUTH_GARDENS):          # 텃밭 울타리
        for s in range(4):
            ln, far_ = (2 * wide, deep) if s % 2 == 0 else (2 * deep, wide)
            m = max(round(ln / 3.0), 1)
            for i in range(m):
                if s == n % 4 and i == m // 2:
                    continue
                u, vv = (i + .5) * ln / m - ln / 2, far_ * (1 if s < 2 else -1)
                u, vv = (u, vv) if s % 2 == 0 else (vv, u)
                px, pz, r = a + u * np.cos(t) + vv * np.sin(t), b - u * np.sin(t) + vv * np.cos(t), t + (np.pi / 2 if s % 2 else 0)
                out["rail"].append(np.array([[px, float(at(H, np.array([px]), np.array([pz]))[0]), pz, r % 6.283, ln / m / 3.0, 0]]))
        ring_ = np.stack(np.meshgrid(np.arange(-wide, wide + 1, 2.), np.arange(-deep, deep + 1, 2.)), -1).reshape(-1, 2)
        taken.append(ring_ @ np.array([[np.cos(t), -np.sin(t)], [np.sin(t), np.cos(t)]]) + [a, b])
    taken.append(np.array([(x_ + dx, z_ + dz) for x_, z_, _, _, r in SOUTH_HOMES for dx in np.arange(-r, r + 1, 2.5) for dz in np.arange(-r, r + 1, 2.5) if np.hypot(dx, dz) < r]))
    # 바위와 숲 바닥
    rocky = lambda a, b: np.clip(smooth(.45, .8, T(a, b)) * .30 + .035 * (N(a, b, .05, 454) > .28) * S_(a, b) * (1 + 1.5 * at(wood, a, b)) + .06 * smooth(9, 3, at(brook, a, b)) * S_(a, b), 0, 1) * np.maximum(S_(a, b), smooth(.5, .8, T(a, b)))
    a, b = spread(230000, rocky, 2.4, 1.8, 1.6)
    s = np.minimum(np.exp(g.normal(-.15, .55, len(a))), 3.2)
    r = rows(a, b, 0, s); r[:, 1] -= (.25 + .75 * T(a, b)) * s
    out["block"].append(r)
    a, b = spread(100000, lambda a, b: W(a, b) * .28, 3.4, 1.9, 1.7)
    out["boulder"].append(rows(a, b, .1, g.uniform(.6, 1.7, len(a))))
    edge = lambda a, b: np.maximum(W(a, b) * .5, smooth(.05, .3, W(a, b)) * smooth(.8, .4, W(a, b)) * .9)
    for k, n, gap, want in (("log", 34000, 15, lambda a, b: W(a, b) * .4), ("stump", 30000, 14, lambda a, b: W(a, b) * .3), ("sapling", 130000, 2.8, edge), ("fern", 640000, 1.0, lambda a, b: W(a, b) * .26 * (N(a, b, .09, 456) > .05))):
        a, b = spread(n, want, gap, 1.3 if k == "fern" else 1.6, .8 if k == "fern" else 1.8)
        out[k].append(rows(a, b, .05, g.uniform(.7, 1.3, len(a))))
    out = {k: np.vstack(v) for k, v in out.items()}
    np.savez_compressed(f"{OUT}/plants.npz", **out)
    print({k: len(a) for k, a in out.items()})



def widen():
    """broad_maps.py가 넓힌 땅을 보게 한다"""
    region.BD = B.BD = DEEP
    for name, more in (("HOMES", SOUTH_HOMES), ("GARDENS", SOUTH_GARDENS)):
        if len(getattr(region, name)) == len(getattr(B, name)):
            getattr(region, name).extend(more)          # B의 것과 같은 목록이다
    B.load = lambda *more: {k: v for f in ("wide", "veil") + more for k, v in np.load(f"{OUT}/{f}.npz").items()}
    B.BALD += [(SPOT["char"], 9, .7), (SPOT["mill"], 7, .5), (SPOT["bandit"], 9, .45), (SPOT["spring"], 6, .31), (SPOT["tomb"], 6, .31), ((1934, 941), 4.5, .31), (SPOT["cave"], 5, .31), (SEE, 13, .75), (VINE, 13, .75)]


def paint():
    widen()
    B.paint()


def plan():
    import glb, json
    widen()
    w, old = dict(np.load(f"{OUT}/wide.npz")), np.load(f"{OUT}/ground.npz")
    p, shade = np.load(f"{OUT}/plants.npz"), np.load(f"{OUT}/shade.npy")
    H = w["H"].astype(float)
    (np.round(H * 128) / 128).astype("<f4").tofile(f"{GAME}/height.bin")
    counts, flat = {}, []
    for k in p:
        a = p[k].copy()
        at = shade[(a[:, 2] - BZ).round().astype(int).clip(0, DEEP), (a[:, 0] - BX).round().astype(int).clip(0, BW)]
        a[:, 5] = np.clip(at * (1.6 if k.startswith("oak") else 1.0) + (.35 if k.startswith("oak") else .08), .1, 1)
        counts[k] = len(a) * 6
        flat.append(a.astype("<f4").ravel())
    np.concatenate(flat).tofile(f"{GAME}/plants.bin")
    r2 = lambda a: [round(float(v), 2) for v in np.ravel(a)]
    ways = {k[4:]: r2(old[k][::4]) for k in old if k.startswith("way_")}
    ways.update({k[4:]: r2(w[k][::4]) for k in w if k.startswith("way_")})
    head, tail = w["water_head"], w["water_tail"]
    river = np.vstack([head[:np.hypot(*(head[:, [0, 2]] - old["river"][0, [0, 2]]).T).argmin()], old["river"]])
    outlet = np.vstack([old["outlet"], tail[np.hypot(*(tail[:, [0, 2]] - old["outlet"][-1, [0, 2]]).T).argmin() + 1:]])
    first, then = w["water_auren"], w["water_reach"]
    k = np.hypot(*(first[:, [0, 2]] - then[24, [0, 2]]).T).argmin()
    waters = dict(river=(4.0, river), outlet=(4.0, outlet), auren=(10.6, np.vstack([first[:k], then[24:]])), run=(10.6, w["water_run"]))
    for k in w:
        if k.startswith("water_creek"):
            waters[k[6:]] = (2.6, w[k])
    json.dump(dict(area=[BX, BZ, BW, DEEP], plants=counts, ways=ways, waters={k: [h, r2(a[::4])] for k, (h, a) in waters.items()}, lake=[*LAKE, WATER], marsh=[*MARSH, B.MARSH_WATER], mere=[985, 622, 178, MERE_WATER], laid={k: [list(c), q + ([] if k != "lakeside" else shore(H))] for k, (c, q) in SOUTH_LAID.items()}),
              open(f"{GAME}/plan.json", "w"), separators=(",", ":"))
    pour(H, waters, old["H"].astype(float))


def shore(H):
    """호숫가의 나루와 배와 배 창고: 물이 닿는 자리를 찾아 놓는다. 높이는 물에서 잰다"""
    out = []
    for z, what in ((622, "boathouse"), (640, "jetty"), (658, "boathouse"), (675, "jetty"), (606, "boat"), (649, "boat"), (668, "boat")):
        row = H[int(z - BZ)]
        x = next(q for q in range(815, 900) if row[q - BX] < MERE_WATER)
        gz, gx = H[int(z - BZ) + 6, x - BX] - H[int(z - BZ) - 6, x - BX], H[int(z - BZ), x + 5 - BX] - H[int(z - BZ), x - 5 - BX]
        yaw = float(np.arctan2(-gx, -gz))
        off = {"boathouse": 3.6, "jetty": -1.2, "boat": 2.2}[what]
        out.append([what, round(x + float(np.sin(yaw)) * off, 1), round(z + float(np.cos(yaw)) * off, 1), round(yaw + (.9 if what == "boat" else 0), 2), "water"])
    return out


POND = None                   # 북쪽의 하늘 호수(north_sow.py): [(가운데), 둘레, 물높이, 물가까지의 거리를 재는 함수]


def pour(H, waters, small):
    """물. broad_maps.pour와 같은 셈을 물마다 둘레의 네모에서만 한다. 거울 호수는 "mere"라는 이름의 호수다"""
    import glb, maps
    m, n = glb.Model(), {}
    X0_, Z0_ = wide_()
    whole = {}
    ends = cKDTree(np.vstack([waters["auren"][1], waters["run"][1]])[:, [0, 2]])
    dl0 = {}
    for name, (half, line) in list(waters.items()) + [("marsh", (0, None)), ("lake", (0, None)), ("mere", (0, None))] + ([("tarn", (0, None))] if POND else []):
        if line is not None:
            lo, hi = line[:, [0, 2]].min(0) - 24, line[:, [0, 2]].max(0) + 24
        else:
            c, r = {"marsh": (MARSH[:2], MARSH[2] + 40), "lake": (LAKE[:2], LAKE[2] + 14), "mere": ((985, 622), 190), "tarn": POND and POND[:2]}[name]
            lo, hi = np.array(c) - r, np.array(c) + r
        a = np.maximum(((lo - [BX, BZ]) // 2 * 2).astype(int), 0); b = np.minimum((hi - [BX, BZ]).astype(int), [BW, DEEP])
        box = (slice(a[1], b[1] + 1), slice(a[0], b[0] + 1))
        x, z, h = X0_[box], Z0_[box], H[box]
        flat = np.stack([x.ravel(), z.ravel()], -1)
        step = 2 if name in ("auren", "run", "mere", "tarn") else 1
        lake = np.hypot(x - LAKE[0], z - LAKE[1])
        calm_lake = smooth(LAKE[2] - 4, LAKE[2] + 14, lake)
        dm = POND[3](x, z) if POND and box[0].start + BZ < -770 else mere(x, z)
        flows = name in ("auren", "run", "feed") or name.startswith(("creek", "beck"))
        if line is not None:
            xy = line[:, [0, 2]]
            run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(xy, axis=0).T))])
            q, i = cKDTree(xy).query(flat, distance_upper_bound=half + 6, workers=-1)
            i = np.minimum(i, len(line) - 1).reshape(x.shape); q = q.reshape(x.shape)
            Y = line[i, 1]
            ahead = np.gradient(xy, axis=0); ahead /= np.linalg.norm(ahead, axis=1, keepdims=True) + 1e-9
            side = (x - xy[i, 0]) * -ahead[i, 1] + (z - xy[i, 1]) * ahead[i, 0]
            uv, calm = np.stack([run[i], side], -1), np.ones(x.shape)
            on = (q < half + (3 if half > 3 else 1.6)) & (h < Y + .5)
            if name in ("river", "outlet"):
                on &= ~((lake < LAKE[2] + 14) & (calm_lake < .5))
                calm = np.where(lake < LAKE[2] + 14, calm_lake, 1.); Y = np.where(lake < LAKE[2] + 14, WATER, Y)
            if flows:          # 거울 호수로 드나드는 데
                k = smooth(-8, 26, dm)
                on &= dm > -4
                calm = calm * k; Y = (POND[2] if POND and box[0].start + BZ < -770 else MERE_WATER) * (1 - k) + Y * k
            if name == "outlet" or name.startswith(("creek", "beck")):
                on &= (cKDTree(np.vstack([waters[k_][1][::2] for k_ in ("auren", "feed", "river")])[:, [0, 2]]) if name.startswith("beck") else ends).query(flat, distance_upper_bound=9, workers=-1)[0].reshape(x.shape) > (4 if name.startswith("beck") else 8.5)
        else:
            Y = np.full(x.shape, {"marsh": B.MARSH_WATER, "lake": WATER, "mere": MERE_WATER, "tarn": POND and POND[2]}[name])
            dm0 = dm < 4
            on = {"marsh": np.hypot(x - MARSH[0], z - MARSH[1]) < MARSH[2] + 40, "lake": (lake < LAKE[2] + 14) & (calm_lake < .5), "mere": dm0, "tarn": dm0}[name] & (h < Y + .4)
            uv, calm = np.stack([x, z], -1), {"marsh": np.zeros(x.shape), "lake": calm_lake, "mere": smooth(-60, 10, dm) * .5, "tarn": smooth(-50, 10, dm) * .4}[name]
        o, X, Z, Y, h, u2, ca = (v[::step, ::step] for v in (on, x, z, Y, h, uv, calm))
        cells = (o[:-1, :-1] & o[1:, :-1] & o[:-1, 1:] & o[1:, 1:]) if step == 1 else (o[:-1, :-1] | o[1:, :-1] | o[:-1, 1:] | o[1:, 1:])
        edge = dm[::step, ::step]; edge = (edge[:-1, :-1] + edge[1:, 1:] + edge[1:, :-1] + edge[:-1, 1:]) / 4
        if name in ("mere", "tarn"):                 # 강과 호수는 칸을 나누어 가진다. 겹치면 두 번 비쳐 톱니가 보인다
            cells &= edge <= 0
        elif flows:
            cells &= edge > 0
        if name == "auren":                # 폭포가 떨어지는 데는 비운다. 물줄기는 따로 만든다(north_places.py)
            cells &= np.max([Y[:-1, :-1], Y[1:, :-1], Y[:-1, 1:], Y[1:, 1:]], 0) - np.min([Y[:-1, :-1], Y[1:, :-1], Y[:-1, 1:], Y[1:, 1:]], 0) < 1.2
        wide = o.shape[1]
        part = "river" if line is not None else "marsh" if name == "marsh" else "lake"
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


if __name__ == "__main__":
    globals()[sys.argv[1]]()
