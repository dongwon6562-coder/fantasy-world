"""동쪽 벌판의 땅. gv python ground.py  →  OUT/ground.npz(높이, 길, 물, 숲)"""
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree

from plan import *          # noqa: F403
import relief as R


def bump(x, z, at, high, r, flat=.3):
    d = np.hypot(x - at[0], z - at[1])
    away = smooth(r * flat, r * .8, d)
    d = d + away * (r * .42 * fbm(x * .02, z * .02, 431, 2) + 5 * fbm(x * .06, z * .06, 432, 2))
    return high * smooth(r, r * flat, d) ** 1.25


def main():
    x, z = grid()
    E = edge(x, z)
    big, mid, low = fbm(x * .0075, z * .0075, 401, 3), fbm(x * .022, z * .022, 402, 3), fbm(x * .07, z * .07, 403, 3)
    plain = 9 + 9.5 * big + 3.0 * mid + .45 * low
    # 서쪽 언덕: 마을과 벌판을 가른다
    line = 158 + 16 * np.sin(z * .017) + 10 * fbm(z * .02, z * 0, 404, 2)
    west = 25 * np.exp(-((x - line) / np.where(x < line, 46, 30)) ** 2) * (1 + .22 * mid) * (1 - .42 * np.exp(-((z - 26) / 20) ** 2))
    # 깊은 숲은 북쪽으로 갈수록 높고 골이 진다
    north = smooth(0, -190, z)
    ridge = 1 - np.abs(fbm(x * .013, z * .013, 405, 3)) * 2.2
    deep = north * (10 + 15 * np.clip(ridge, 0, 1) ** 1.3 + 3.5 * mid)
    H = plain + west + deep + bump(x, z, STONES, 13, 78) + bump(x, z, TOWER, 25, 98, .12)
    # 언덕마다 바위 턱
    q = (H + 1.6 * mid) / 3.4
    f = q - np.floor(q)
    crag = smooth(.12, .42, fbm(x * .017 + 9, z * .017, 406, 3)) * smooth(9, 17, H)
    H = H + crag * 3.4 * (smooth(.32, .68, f) - f) * .8
    k = smooth(0, 52, np.minimum.reduce([x - X0, X0 + SIZE - x, z - Z0, Z0 + SIZE - z]) + 6 * mid)
    H = E * (1 - k) + H * k
    laid = R.rain(H, 26000, 7)
    H = H + .85 * (nd.gaussian_filter(H, 2.0) - H) + .10 * fbm(x * .16, z * .16, 407, 2)

    # 물길: 바닥이 아래로만 흐른다
    def dig(H, line, level, half, depth):
        p = curve(line)
        t = np.arange(len(p)) / (len(p) - 1)
        y = np.interp(t, np.linspace(0, 1, len(level)), level)
        d, i = cKDTree(p).query(np.stack([x.ravel(), z.ravel()], -1))
        d, y = (d.reshape(x.shape) + .8 * mid), y[i].reshape(x.shape)
        bed = y - depth * (1 - smooth(half * .3, half, d)) + smooth(half * .8, half + 1.6, d) * .7
        bank = smooth(half + 16, half + 1.2, d)
        return np.minimum(H, bed + .16 * np.maximum(d - half, 0) + 100 * (d > half + 60)) * bank + H * (1 - bank), np.where(d < half + 1.4, y, np.nan), p, np.interp(t, np.linspace(0, 1, len(level)), level)
    H, w1, p1, y1 = dig(H, RIVER, [17.5, 16.2, 14.6, 12.6, 10.6, 9.0, 7.4, 6.2, 5.3, 4.5, 3.9, 3.4, 3.1, WATER, WATER], 3.6, 1.0)
    H, w2, p2, y2 = dig(H, OUTLET, [WATER, WATER, 2.7, 2.2, 1.6, .8, .2], 3.2, .9)
    d = np.hypot(x - LAKE[0], (z - LAKE[1]) * 1.05) + 26 * fbm(x * .017, z * .017, 421, 3)
    shore = WATER - 3.2 * smooth(LAKE[2], LAKE[2] - 22, d) + .5 * smooth(LAKE[2] - 3, LAKE[2] + 5, d) + .13 * np.maximum(d - LAKE[2], 0)
    b = smooth(LAKE[2] + 30, LAKE[2] + 1, d)
    H = np.minimum(H, shore) * b + H * (1 - b)
    level = np.where(np.isnan(w1), w2, w1)
    level = np.where(d < LAKE[2] + 4, WATER, level)

    w = smooth(112, 93, x)          # 아랫마을의 땅과 이어지고, 겹치는 데서는 그 밑으로 들어간다
    H = H * (1 - w) + village(x, z) * w
    # 길: 가운데 높이를 고르게 하고 양옆을 완만하게 깎는다
    near, ways = np.full(x.shape, 1e9), {}
    for name, line, half in [("road", ROAD, 1.7)] + [(k, v, .9) for k, v in TRAILS.items()]:
        p = curve(line)
        y = nd.map_coordinates(H, [p[:, 1] - Z0, p[:, 0] - X0], order=1, mode="nearest")
        y = nd.gaussian_filter1d(y, 16 if name == "road" else 10, mode="nearest")
        ford = np.zeros(len(p), bool)
        if name != "road":            # 오솔길은 냇물을 얕은 여울로 건넌다
            at = np.clip(np.rint(p - [X0, Z0]).astype(int), 0, SIZE)
            wade = level[at[:, 1], at[:, 0]] - .32
            ford = ~np.isnan(wade) & (nd.map_coordinates(H, [p[:, 1] - Z0, p[:, 0] - X0], order=1, mode="nearest") < wade + .57) & (np.hypot(p[:, 0] - LAKE[0], p[:, 1] - LAKE[1]) > LAKE[2] + 8)
            y[ford] = wade[ford]
        for _ in range(400 if ford.any() else 60):          # 가파른 데를 나눈다
            s = np.diff(y)
            over = np.sign(s) * np.maximum(np.abs(s) - (.085 if name == "road" else .13), 0)
            y[:-1] += over * .5; y[1:] -= over * .5
            y[ford] = wade[ford] if ford.any() else y[ford]
        if name == "road":            # 다리는 물보다 높이 지난다
            m = np.hypot(p[:, 0] - 407, p[:, 1] - 11)
            y = np.where(m < 26, y + (5.6 - y) * smooth(26, 8, m), y)
        dd, i = cKDTree(p).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=14)
        i = np.minimum(i, len(p) - 1)
        dd, yy = dd.reshape(x.shape), y[i].reshape(x.shape)
        w = smooth(half + 5.5, half + .3, dd)
        wet = ~np.isnan(level) & (H < level + .25)
        w = np.where(wet & ~ford[i].reshape(x.shape), 0, w)
        H = H * (1 - w) + (yy - .06 * smooth(half, half * .4, dd)) * w
        near = np.minimum(near, dd - half + .9)
        ways[name] = np.column_stack([p[:, 0], y, p[:, 1]])
    w = smooth(104, 92.4, x)       # 아랫마을의 땅이 끝나는 92에서 턱이 지지 않게 한다
    H = H * (1 - w) + np.maximum(H, village(x, z) + .03) * w
    H = H * smooth(85.5, 89.2, x) + (village(x, z) - .45) * (1 - smooth(85.5, 89.2, x))          # 아랫마을의 땅은 89.5에서 끝난다
    for at, r in ((TOWER, 9), (STONES, 11), (FARM, 13), (GLADE, 7), (LAIR, 10)):          # 터를 고른다
        d = np.hypot(x - at[0], z - at[1])
        here = H[d < r * .8].mean()
        w = smooth(r * 1.7, r, d) * .9
        H = H * (1 - w) + here * w
    np.savez_compressed(f"{OUT}/ground.npz", H=H, near=near, laid=laid, level=level, river=np.column_stack([p1[:, 0], y1, p1[:, 1]]), outlet=np.column_stack([p2[:, 0], y2, p2[:, 1]]), **{"way_" + k: v for k, v in ways.items()})
    print("높이", H.min().round(1), H.max().round(1), {k: (len(v) // 2, v[:, 1].min().round(1), v[:, 1].max().round(1)) for k, v in ways.items()})
    look(H, near, level, x, z)


def look(H, near, level, x, z):
    from PIL import Image
    gz, gx = np.gradient(H)
    s = np.clip(.62 + (-gx - gz) * .8, .1, 1.2)[..., None]
    c = np.where(woods(x, z)[..., None] > .4, [40, 70, 35], [150, 140, 70]) * (.6 + H[..., None] / 70)
    c = np.where(np.hypot(gx, gz)[..., None] > .75, [130, 125, 120], c)
    c = np.where(near[..., None] < 1.2, [215, 190, 140], c)
    c = np.where((~np.isnan(level) & (H < np.nan_to_num(level)))[..., None], [60, 110, 170], c)
    im = Image.fromarray(np.clip(c * s, 0, 255).astype(np.uint8)).resize((1040, 1040))
    im.save(f"{OUT}/look.png")


if __name__ == "__main__":
    main()
