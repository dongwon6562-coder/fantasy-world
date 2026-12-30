"""아우렌펠트의 넓은 땅. gv python broad.py  →  OUT/broad.npz. ground.py가 만든 옛 벌판(ground.npz)을 품는다"""
from scipy import ndimage as nd
from scipy.spatial import cKDTree

from region import *          # noqa: F403
import ground as G
import relief as R


def dig(H, x, z, line, level, half, depth, mid):
    """물길: 물높이는 아래로만 흐르고, 둑은 완만하게 오른다"""
    p = curve(line)
    near = cKDTree(p)
    lev = nd.gaussian_filter1d(np.interp(np.arange(len(p)), near.query(np.array(line, float))[1], level), 8, mode="nearest")
    d, i = near.query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=half + 130, workers=-1)
    y = lev[np.minimum(i, len(p) - 1)].reshape(x.shape)
    d = d.reshape(x.shape) + (.8 if half < 5 else 1.6) * mid
    bed = y - depth * (1 - smooth(half * .3, half, d)) + smooth(half * .8, half + 1.6, d) * .7
    slope = np.where(np.isfinite(d), bed + (.16 if half < 5 else .07) * np.maximum(d - half, 0) + (.009 if half < 5 else .0035) * np.maximum(d - half - 6, 0) ** 2, 1e6)
    wide = half + (16 if half < 5 else 30)
    bank = smooth(wide, half + 1.2, d)
    cap = np.minimum(H, slope)          # 비탈보다 높은 데는 깎는다
    fill = bed + .05 * np.maximum(d - half, 0)          # 물보다 낮은 데는 둑을 돋운다
    H2 = np.where(d < half + 1.6, np.minimum(H, bed), cap)
    up = np.where((d > half + 1.0) & np.isfinite(d), np.maximum(np.minimum(fill, y + .9) - H2, 0), 0) * smooth(wide + 40, wide, np.minimum(d, 1e5))
    H2 = H2 + up
    return H2, np.where(d < half + 1.4, y, np.nan), np.column_stack([p[:, 0], lev, p[:, 1]])


def main():
    old = np.load(f"{OUT}/ground.npz")
    x, z = broad()
    r0, r1 = Z0 - BZ, Z0 - BZ + SIZE + 1
    c0, c1 = X0 - BX, X0 - BX + SIZE + 1
    E = M.far_height(x, z)
    big, mid, low = fbm(x * .0075, z * .0075, 401, 3), fbm(x * .022, z * .022, 402, 3), fbm(x * .07, z * .07, 403, 3)
    field = tilled(x, z)
    H = 9 + (9.5 - 4.5 * field) * big + (3.0 - 1.9 * field) * mid + (.45 - .25 * field) * low
    # 옛 벌판에서 이어지는 것
    line = 158 + 16 * np.sin(z * .017) + 10 * fbm(z * .02, z * 0, 404, 2)
    H += 25 * np.exp(-((x - line) / np.where(x < line, 46, 30)) ** 2) * (1 + .22 * mid) * (1 - .42 * np.exp(-((z - 26) / 20) ** 2)) * smooth(-560, -300, z)
    ridge = 1 - np.abs(fbm(x * .013, z * .013, 405, 3)) * 2.2
    north = smooth(0, -190, z) * smooth(760, 560, x + 40 * mid)
    H += north * (10 + 15 * np.clip(ridge, 0, 1) ** 1.3 + 3.5 * mid)
    H += smooth(-300, -640, z) * (10 + 16 * np.clip(ridge, 0, 1) * smooth(-380, -600, z) + 5 * big) * (1 - .55 * field)          # 북쪽은 어디나 조금씩 높아진다
    H += G.bump(x, z, TOWER, 25, 98, .12)
    # 강 건너: 동쪽으로 갈수록 오르는 황무지와 바위 언덕, 끝에는 산
    moor = smooth(1300, 1720, x + 60 * big)
    crest = 1 - np.abs(fbm(x * .0062 + 3, z * .0062, 506, 4)) * 2.4
    H += moor * (7 + 17 * np.clip(crest, 0, 1) ** 1.4 + 4 * mid)
    wall = smooth(1880, 2120, x + 40 * fbm(x * .01, z * .01, 507, 3))
    peak = 1 - np.abs(fbm(x * .011, z * .011, 508, 5)) * 2.0
    way, _ = seg(KING, x, z)
    H += wall * (46 + 52 * np.clip(peak, 0, 1) ** 1.2) * (.10 + .90 * smooth(12, 96, way + 12 * mid))          # 길은 산 사이로 지난다
    for at, r, high in ((MILL, 120, 13), (ABBEY, 150, 17)):
        H += G.bump(x, z, at, high, r, .16)
    d = np.hypot(x - QUARRY[0], z - QUARRY[1])
    H += G.bump(x, z, (QUARRY[0] - 34, QUARRY[1] - 30), 22, 130, .3)
    for at, r in ((KORNAU, 120), (INN, 60), (ORCHARD, 70)):          # 사람이 사는 터는 고르다
        w = smooth(r * 1.5, r * .5, np.hypot(x - at[0], z - at[1])) * .85
        here = H[np.hypot(x - at[0], z - at[1]) < r * .6].mean()
        H = H * (1 - w) + (here + .8 * mid) * w
    q = (H + 1.6 * mid) / 3.4
    f = q - np.floor(q)
    crag = smooth(.12, .42, fbm(x * .017 + 9, z * .017, 406, 3)) * smooth(9, 17, H) * (1 - field) + .8 * wall * smooth(20, 50, way)
    H = H + np.clip(crag, 0, 1) * 3.4 * (smooth(.32, .68, f) - f) * .8
    k = smooth(0, 60, np.minimum.reduce([x - BX, BX + BW - x, z - BZ, BZ + BD - z]) + 6 * mid)
    H = E * (1 - k) + H * k
    s = old_share(x, z)
    fresh = H.copy()
    laid = R.rain(fresh, 160000, 9)
    fresh = fresh + .85 * (nd.gaussian_filter(fresh, 2.0) - fresh) + .10 * fbm(x * .16, z * .16, 407, 2) * (1 - .6 * field)
    H = fresh          # 옛 벌판은 물길을 판 다음에 겹친다
    laid[r0:r1, c0:c1] = laid[r0:r1, c0:c1] * (1 - s[r0:r1, c0:c1]) + old["laid"] * s[r0:r1, c0:c1]
    # 채석장: 언덕을 계단으로 잘라 냈다
    u, v = x - QUARRY[0], z - QUARRY[1]
    c, sn = np.cos(.7), np.sin(.7)
    a, b = u * c + v * sn, -u * sn + v * c          # a가 커지면 어귀, 작아지면 벽
    floor_ = H[(np.abs(a - 14) < 4) & (np.abs(b) < 14)].mean()
    cut_ = smooth(27, 24, np.abs(b) + 2.0 * mid) * smooth(22, 14, a) * smooth(-34, -30, a + 1.5 * low)
    step = floor_ + 3.6 * (smooth(-9.2, -9.8, a) + smooth(-17.2, -17.8, a) + smooth(-25.2, -25.8, a))
    H = H * (1 - cut_) + np.minimum(H, step + .12 * low) * cut_

    level = np.full(x.shape, np.nan)
    level[r0:r1, c0:c1] = np.where(s[r0:r1, c0:c1] > .5, old["level"], np.nan)
    waters = {}
    AL = [10.5, 9.8, 9.0, 8.2, 7.3, 6.4, 5.5, 4.6, 3.6, 2.7, 1.8, 1.0, .3, -.4, -1.0, -1.5, -1.8]
    keep = s > .98
    a, b = old["river"], old["outlet"]          # 옛 물길의 끝을 그대로 이어받는다
    a, b = a[(a[:, 2] > -246) & (a[:, 2] < -150)][::16], b[(b[:, 0] > 515) & (b[:, 0] < 600)][::16]
    for name, ln, lv, half, deep in (("head", HEAD + [(p[0], p[2]) for p in a], [33, 31, 29, 27.4, 25.6, 24, 22.6, 21.2, 20.0, 19.0, 18.2, 17.4] + list(a[:, 1]), 3.6, 1.0),
                                     ("auren", AUREN, AL, 9.0, 1.9), ("tail", [(p[0], p[2]) for p in b] + TAIL, list(b[:, 1]) + [.2, .05, -.02, -.1, -.3, -.45, -.6, -.7, -.8, -.9, -1.0], 3.4, .9)):
        D, w, p = dig(H, x, z, ln, lv, half, deep, mid)
        if name == "tail":           # 큰 강의 골짜기는 메우지 않는다
            D = np.where(seg(AUREN, x, z)[0] < 60, np.minimum(D, H), D)
        H = D
        level = np.where(np.isnan(level) | (~np.isnan(w) & ~keep), np.where(np.isnan(w), level, w), level)
        waters[name] = p
    H = H * (1 - s)
    H[r0:r1, c0:c1] += old["H"] * s[r0:r1, c0:c1]
    # 늪: 물웅덩이와 마른 둔덕이 섞인다
    d = np.hypot(x - MARSH[0], (z - MARSH[1]) * 1.25) + 30 * fbm(x * .013, z * .013, 509, 3)
    b = smooth(MARSH[2] + 60, MARSH[2] - 4, d)
    pools = MARSH_WATER + .25 + 1.5 * fbm(x * .034, z * .034, 510, 3) + .25 * low
    H = H * (1 - b) + np.maximum(pools, MARSH_WATER - .75) * b
    level = np.where((d < MARSH[2] + 24) & np.isnan(level), MARSH_WATER, level)

    # 길
    near, ways = np.full(x.shape, 1e9), {}
    near[r0:r1, c0:c1] = np.where(s[r0:r1, c0:c1] > .2, old["near"], 1e9)
    lines = [(k, v[0], v[1]) for k, v in LONG.items()] + [(k, v, 1.0) for k, v in SIDE.items()]
    at = lambda A, p, o=1: nd.map_coordinates(A, [p[:, 1] - BZ, p[:, 0] - BX], order=o, mode="nearest")
    for name, ln, half in lines:
        p = curve(ln)
        big_ = half > 1.5
        y = nd.gaussian_filter1d(at(H, p), 22 if big_ else 12, mode="nearest")
        wade = at(np.nan_to_num(nd.grey_dilation(np.where(np.isnan(level), -99, level), 5), nan=-99), p, 0)
        wet = (wade > -90) & (at(H, p) < wade + .6)
        lift = np.where(wet, wade + (.45 if name == "marsh" else -.30), y)          # 늪에는 둑길, 냇물은 여울
        if big_:
            wet[:] = False
        y = np.where(wet, lift, y)
        pins = {"king": [((60, -146), -3.9, 12, 12), ((386, -311), 21.6, 9, 24), ((1243, -254), 7.0, 25, 40), (GATE, None, 14, 30)], "wheat": [((516, 57), float(old["way_road"][-1, 1]), 1, 6)]}.get(name, [])
        for (px, pz), h, r, R_ in pins:          # 다리와 관문은 높이가 정해져 있다
            m = np.hypot(p[:, 0] - px, p[:, 1] - pz)
            h = float(y[m.argmin()]) if h is None else h
            y = y + (h - y[m.argmin()]) * smooth(R_ * 4, r, m)
            y = np.where(m < r, h, y)
        fixed = np.zeros(len(p), bool) | wet
        for (px, pz), h, r, R_ in pins:
            fixed |= np.hypot(p[:, 0] - px, p[:, 1] - pz) < r
        g = {"king": .07, "wheat": .105}.get(name, .10)          # 0.5m마다 이만큼까지만 오르내린다
        low_, top = y.copy(), y.copy()
        for q in (range(1, len(y)), range(len(y) - 2, -1, -1)):
            back = -1 if q.step > 0 else 1
            for j in q:
                low_[j] = min(low_[j], low_[j + back] + g)
                top[j] = max(top[j], top[j + back] - g)
        lean = low_ * .7 + top * .3          # 쌓기보다 깎는다
        y = np.where(fixed, y, nd.gaussian_filter1d(np.where(fixed, y, lean), 14, mode="nearest"))
        if fixed.any():          # 정해진 자리에서도 이 기울기로만 벗어난다
            j = np.arange(len(y))
            e = np.flatnonzero(fixed)
            hi = np.min(y[e][None] + g * np.abs(j[:, None] - e[None]), 1)
            lo_ = np.max(y[e][None] - g * np.abs(j[:, None] - e[None]), 1)
            y = np.where(fixed, y, np.maximum(np.minimum(y, hi), lo_))
        if name == "marsh":
            for q in (range(1, len(y)), range(len(y) - 2, -1, -1)):
                back = -1 if q.step > 0 else 1
                for j in q:
                    y[j] = min(y[j], y[j + back] + .12)
            y = np.where(wet, np.maximum(y, wade + .4), y)
        dd, i = cKDTree(p).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=60, workers=-1)
        i = np.minimum(i, len(p) - 1)
        dd, yy = dd.reshape(x.shape), y[i].reshape(x.shape)
        far_ = np.maximum(dd - half - 1, 0)
        H = np.where(np.isfinite(dd), np.minimum(H, yy + .30 * far_ + .022 * far_ ** 2), H)          # 많이 깎은 데는 비탈을 넓게 둔다
        w = smooth(half + 5 + np.where(np.isfinite(dd), np.clip((yy - H) * 2, 0, 9), 0), half + .4, dd)
        water = ~np.isnan(level) & (H < level + .3) & ~fixed[i].reshape(x.shape)
        w = np.where(water & np.isfinite(dd), 0, w)
        for (px, pz), h, r, R_ in pins[1:3] if name == "king" else []:          # 다리 밑은 그대로 둔다
            w = np.where((np.hypot(x - px, z - pz) < r) & (H < h - .9), 0, w)
        H = H * (1 - w) + (yy - .06 * smooth(half, half * .4, dd)) * w
        near = np.minimum(near, dd - half + .9)
        ways[name] = np.column_stack([p[:, 0], y, p[:, 1]])
    # 마을과 숲 쪽으로 넘어온 데는 땅속으로 숨는다
    H = np.where((z > -128) & (x < X0), np.minimum(H, E) - 14, H)
    # 많이 깎인 산비탈에는 바위 턱과 골을 되살린다
    gz, gx = np.gradient(nd.gaussian_filter(H, 3))
    steep = smooth(.55, .9, np.hypot(gx, gz)) * smooth(7, 16, near) * (1 - s) * smooth(1700, 1850, x)
    q = (H + 2.4 * mid + 1.2 * low + 5 * fbm(x * .03, z * .03, 520, 3)) / 5.2
    f = q - np.floor(q)
    rib = fbm(x * .05, z * .05, 521, 4)
    H = H + steep * (5.2 * (smooth(.25, .6, f) - f) * .85 + 5.0 * rib + 1.2 * low)
    w = smooth(BX + 2, BX + 16, x)          # 큰 도시의 문밖은 그쪽 땅의 밑으로 들어간다
    H = np.where(z > -128, H, (E - .5) * (1 - w) + H * w)
    for at_, r in ((MILL, 11), (SHEPHERD, 10), (FISHER, 9), (ABBEY, 22), (GATE, 13)):
        d = np.hypot(x - at_[0], z - at_[1])
        here = H[d < r * .8].mean()
        w = smooth(r * 1.7, r, d) * .92
        H = H * (1 - w) + here * w
    np.savez_compressed(f"{OUT}/broad.npz", H=H.astype(np.float32), near=near.astype(np.float32), laid=laid.astype(np.float32), level=level.astype(np.float32), **{"water_" + k: v for k, v in waters.items()}, **{"way_" + k: v for k, v in ways.items()})
    print("높이", H.min().round(1), H.max().round(1))
    for k, v in ways.items():
        print(k, (len(v) // 2), "m", v[:, 1].min().round(1), v[:, 1].max().round(1), "기울기", np.abs(np.diff(v[:, 1]) / .5).max().round(2))
    print({k: [float(H[int(p[1] - BZ), int(p[0] - BX)].round(1))] for k, p in dict(kornau=KORNAU, mill=MILL, abbey=ABBEY, quarry=QUARRY, inn=INN, gate=GATE, fisher=FISHER).items()})
    look(H, near, level, x, z)


def look(H, near, level, x, z):
    from PIL import Image
    gz, gx = np.gradient(H)
    s = np.clip(.62 + (-gx - gz) * .8, .1, 1.2)[..., None]
    t = groves(x, z) * open_(x, z) * (1 - (old_share(x, z) > .5)) + woods(x, z) * (old_share(x, z) > .5)
    c = np.where(t[..., None] > .4, [40, 70, 35], [150, 140, 70]) * (.6 + np.clip(H, 0, 70)[..., None] / 90)
    c = np.where((tilled(x, z) > .5)[..., None] & (t[..., None] < .4), c * [1.15, 1.05, .7], c)
    c = np.where(np.hypot(gx, gz)[..., None] > .75, [130, 125, 120], c)
    c = np.where(near[..., None] < 1.8, [235, 205, 150], c)
    c = np.where((~np.isnan(level) & (H < np.nan_to_num(level)))[..., None], [60, 110, 170], c)
    Image.fromarray(np.clip(c * s, 0, 255).astype(np.uint8)).save(f"{OUT}/broad.png")


if __name__ == "__main__":
    main()
