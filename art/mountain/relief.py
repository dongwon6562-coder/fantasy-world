"""산의 생김새를 빚는다: 능선을 세우고, 비와 돌사태가 깎게 하고, 오르는 길을 낸다. 자리는 고도 좌표(x 동쪽, z 남쪽).

gv python relief.py            relief.npz(높이, 물길, 쌓인 흙)와 길을 만든다
"""
import os
import sys

import numba as nb
import numpy as np
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../forest"))
import plan as F                                    # noqa: E402
from geo import fbm, noise                          # noqa: E402
from nature import land_height                      # noqa: E402

OUT = os.environ.get("OUT_DIR", "/root/build") + "/mountain"
X0, X1, Z0, Z1 = -440, -56, -270, 150               # 산이 차지하는 네모
PEAK = np.array([-238., -66.])
smooth = F.smooth

# 능선: [x, z, 높이]를 이은 줄. 옆으로 벌어질수록 낮아진다
RIDGES = [
    [(-238, -66, 142), (-226, -96, 116), (-222, -128, 101), (-236, -165, 76), (-262, -205, 42), (-280, -255, 6)],          # 북쪽 등줄기
    [(-238, -66, 142), (-252, -30, 119), (-246, 8, 106), (-262, 50, 74), (-280, 96, 36), (-286, 140, 4)],                  # 남쪽 등줄기
    [(-238, -66, 142), (-210, -54, 107), (-188, -36, 86), (-160, -20, 62), (-126, -10, 33), (-90, 4, 6)],                 # 마을 쪽으로 뻗은 줄기
    [(-222, -128, 101), (-190, -122, 74), (-158, -108, 50), (-122, -104, 25), (-92, -100, 4)],                            # 숲 쪽 줄기
    [(-238, -66, 142), (-280, -76, 98), (-330, -90, 54), (-385, -100, 12)], [(-246, 8, 106), (-300, 10, 60), (-360, 30, 16)],
    [(-246, 8, 106), (-214, 26, 72), (-176, 44, 38), (-138, 56, 10)],
]
# 오르는 길이 꼭 지나는 자리: [x, z, 이름, 평평한 반지름, 높이(None이면 땅 그대로)]
STOPS = [(-59, -53, "foot", 0, None), (-88, -50, "cairn", 3.5, None), (-126, -38, "pines", 5, None), (-150, -60, "hut", 8.5, None), (-172, -82, "bridge_a", 3, 66), (-180, -98, "bridge_b", 3, 66),
         (-202, -112, "ledge", 3.5, None), (-226, -98, "saddle", 5, None), (-217, -62, "nest", 12, 113), (-237, -67, "top", 3.2, 136)]
GORGE = np.array([-176., -90.]), np.array([.894, -.447])          # 흔들다리가 걸린 골: 다리 한가운데와 골이 흘러내리는 쪽


def grid(step=1.0):
    return np.meshgrid(np.arange(X0, X1 + step / 2, step), np.arange(Z0, Z1 + step / 2, step))


def uplift(x, z):
    """깎이기 전의 산"""
    wx, wz = x + 9 * fbm(x * .021, z * .021, 201, 3), z + 9 * fbm(x * .021, z * .021, 202, 3)
    h = np.full(x.shape, -50.)
    for line in RIDGES:
        for (ax, az, ah), (bx, bz, bh) in zip(line, line[1:]):
            t = np.clip(((wx - ax) * (bx - ax) + (wz - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2), 0, 1)
            d = np.hypot(wx - ax - t * (bx - ax), wz - az - t * (bz - az))
            top = ah + t * (bh - ah)
            side = top - 150 * (1 - np.exp(-d / 98))              # 위는 가파르고 밑자락은 완만하다
            h = np.where(h > side, h + np.maximum(0, 1.5 - (h - side)) ** 2 * .15, side + np.maximum(0, 1.5 - (side - h)) ** 2 * .15)
    k = np.clip(h / 70, 0, 1)
    crag = 1 - np.abs(fbm(x * .030 + 3, z * .030, 203, 4)) * 2.2
    h = h + k * (13 * (crag - .55)) + (1.2 + 3 * k) * fbm(x * .07, z * .07, 204, 4)
    return h


@nb.njit(cache=True)
def carve(h, base, up, steps, k, m, dt, talus):
    """물이 모이는 만큼 골이 깊어진다(stream power). 낮은 데부터 차례로 풀어 크게 건너뛰어도 흔들리지 않는다"""
    H, W = h.shape
    n = H * W
    down = np.empty(n, np.int64); far = np.empty(n)
    area = np.empty(n)
    for _ in range(steps):
        f = h.ravel()
        for r in range(H):
            for c in range(W):
                i = r * W + c
                best, to, dist = 0.0, i, 1.0
                if r > 0 and c > 0 and r < H - 1 and c < W - 1:
                    for dr in (-1, 0, 1):
                        for dc in (-1, 0, 1):
                            if dr or dc:
                                d = np.sqrt(dr * dr + dc * dc)
                                s = (f[i] - f[i + dr * W + dc]) / d
                                if s > best:
                                    best, to, dist = s, i + dr * W + dc, d
                down[i], far[i] = to, dist
        order = np.argsort(f)
        area[:] = 1.0
        for q in range(n - 1, -1, -1):
            i = order[q]
            if down[i] != i:
                area[down[i]] += area[i]
        for q in range(n):
            i = order[q]
            j = down[i]
            if j != i:
                e = k * area[i] ** m * dt / far[i]
                f[i] = max((f[i] + up.flat[i] * dt + e * f[j]) / (1 + e), base.flat[i])
                lim = f[j] + talus.flat[i] * far[i]
                if f[i] > lim:
                    f[i] += (lim - f[i]) * .5
    return area.reshape(H, W)


@nb.njit(cache=True)
def rain(h, drops, seed, life=46):
    """빗방울 하나하나가 굴러 내리며 잔골을 파고 흙을 쌓는다"""
    np.random.seed(seed)
    H, W = h.shape
    laid = np.zeros_like(h)
    for _ in range(drops):
        x, y = np.random.random() * (W - 5) + 2, np.random.random() * (H - 5) + 2
        vx = vy = 0.0
        v, water, load = 1.0, 1.0, 0.0
        for _ in range(life):
            c, r = int(x), int(y)
            u, w = x - c, y - r
            a, b, d, e = h[r, c], h[r, c + 1], h[r + 1, c], h[r + 1, c + 1]
            gx, gy = (b - a) * (1 - w) + (e - d) * w, (d - a) * (1 - u) + (e - b) * u
            vx, vy = vx * .30 - gx * .70, vy * .30 - gy * .70
            s = np.sqrt(vx * vx + vy * vy)
            if s < 1e-5:
                break
            vx, vy = vx / s, vy / s
            x2, y2 = x + vx, y + vy
            if x2 < 2 or y2 < 2 or x2 > W - 4 or y2 > H - 4:
                break
            here = a * (1 - u) * (1 - w) + b * u * (1 - w) + d * (1 - u) * w + e * u * w
            c2, r2 = int(x2), int(y2)
            u2, w2 = x2 - c2, y2 - r2
            there = h[r2, c2] * (1 - u2) * (1 - w2) + h[r2, c2 + 1] * u2 * (1 - w2) + h[r2 + 1, c2] * (1 - u2) * w2 + h[r2 + 1, c2 + 1] * u2 * w2
            dh = there - here
            cap = max(-dh, .02) * v * water * 3.2
            if load > cap or dh > 0:
                q = min(dh, load) if dh > 0 else (load - cap) * .25
                load -= q
                for dr, dc, k in ((0, 0, (1 - u) * (1 - w)), (0, 1, u * (1 - w)), (1, 0, (1 - u) * w), (1, 1, u * w)):
                    h[r + dr, c + dc] += q * k; laid[r + dr, c + dc] += q * k
            else:
                q = min((cap - load) * .22, -dh)
                load += q
                for dr in range(-1, 3):
                    for dc in range(-1, 3):
                        k = max(0.0, 1.8 - np.sqrt((dr - w) ** 2 + (dc - u) ** 2))
                        h[r + dr, c + dc] -= q * k / 6.1
            v = np.sqrt(max(v * v - dh * 3.0, .01)); v = min(v, 6.0)
            water *= .975
            x, y = x2, y2
    return laid


def terrace(h, x, z):
    """단단한 층은 절벽으로 서고 무른 층은 비탈로 눕는다"""
    k = np.clip((h - 22) / 30, 0, 1) * np.clip(.5 + 1.3 * fbm(x * .016, z * .016, 221, 2), 0, 1)
    step = 11.5
    q = h / step + 1.1 * fbm(x * .012, z * .012, 222, 2) + .10 * (x + z) / step
    r = q - np.floor(q)
    s = np.where(r < .62, r * .45 / .62, .45 + (r - .62) * .55 / .38)
    return h + (s - r) * step * k * .85


def find_way(h, a, b, step=2):
    """가장 덜 힘든 길. 가파르면 굽이굽이 돌아간다"""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import dijkstra
    g = nd.gaussian_filter(h, 1.6)[::step, ::step]
    H, W = g.shape
    idx = np.arange(H * W).reshape(H, W)
    rows, cols, cost = [], [], []
    gz, gx = np.gradient(g, step)
    side = np.hypot(gx, gz)
    for dr, dc in ((0, 1), (1, 0), (1, 1), (1, -1), (1, 2), (2, 1), (1, -2), (2, -1), (1, 3), (3, 1), (1, -3), (3, -1), (2, 3), (3, 2), (2, -3), (3, -2)):
        A = np.s_[:H - dr, max(0, -dc):W - max(0, dc)]
        B = np.s_[dr:, max(0, dc):W + min(0, dc)]
        run = step * np.hypot(dr, dc)
        tilt = np.abs(g[B] - g[A]) / run
        c = run * (1 + (tilt / .22) ** 4 + .9 * np.clip(side[A], 0, 2) ** 2)
        rows += [idx[A].ravel(), idx[B].ravel()]; cols += [idx[B].ravel(), idx[A].ravel()]; cost += [c.ravel()] * 2
    m = coo_matrix((np.concatenate(cost), (np.concatenate(rows), np.concatenate(cols))), (H * W, H * W)).tocsr()
    cell = lambda p: idx[int(round((p[1] - Z0) / step)), int(round((p[0] - X0) / step))]
    _, back = dijkstra(m, indices=cell(a), return_predecessors=True)
    out, i = [], cell(b)
    while i >= 0:
        out.append((X0 + (i % W) * step, Z0 + (i // W) * step))
        i = back[i]
    return np.array(out[::-1], float)


def level(h, x, z, at, r, y):
    d = np.hypot(x - at[0], z - at[1])
    k = 1 - smooth(r, r + 5.5, d)
    return h * (1 - k) + y * k


def cut_trail(h, x, z):
    """길을 찾아 비탈에 턱을 낸다. (높이, 길의 [x, y, z], 이름 붙은 자리)"""
    ys = {}
    for px, pz, name, r, y in STOPS:
        here = y if y is not None else float(nd.gaussian_filter(h, 3)[int(pz - Z0), int(px - X0)])
        if r:
            h = level(h, x, z, (px, pz), r, here)
        ys[name] = [px, here, pz]
    # 골을 판다. 위쪽은 얕고 아래로 갈수록 깊다
    c, d = GORGE
    t, off = (x - c[0]) * d[0] + (z - c[1]) * d[1], np.abs((x - c[0]) * -d[1] + (z - c[1]) * d[0] + 1.2 * np.sin(((x - c[0]) * d[0] + (z - c[1]) * d[1]) * .22))
    deep = 19 * smooth(-22, 2, t) * (1 - smooth(26, 58, t))
    h = h - deep * (1 - smooth(1.6, 7.2, off)) ** .7
    legs = [np.array([a[:2], b[:2]], float) if a[2] == "bridge_a" else find_way(h, a, b) for a, b in zip(STOPS, STOPS[1:])]
    way = np.concatenate([l if i == 0 else l[1:] for i, l in enumerate(legs)])
    for _ in range(3):              # 모난 데를 둥글린다
        way[1:-1] = way[1:-1] * .5 + (way[:-2] + way[2:]) * .25
    fine = F.spline(way[::2] if len(way) % 2 else np.vstack([way[::2], way[-1]]), .5)
    y = nd.map_coordinates(nd.gaussian_filter(h, 1.2), [fine[:, 1] - Z0, fine[:, 0] - X0], order=1)
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(fine, axis=0).T))])
    over = np.hypot(fine[:, 0] - c[0], fine[:, 1] - c[1]) < 9.2           # 다리 위
    y[over] = 66
    y = nd.gaussian_filter1d(y, 9)
    y[over] = 66
    for _ in range(600):            # 너무 가파른 데를 앞뒤로 나눈다
        g = np.diff(y) / np.maximum(np.diff(run), .05)
        over = np.sign(g) * np.maximum(np.abs(g) - .40, 0) * np.diff(run) * .5
        if np.abs(over).max() < 1e-3:
            break
        y[:-1] += over * .9; y[1:] -= over * .9
    from scipy.spatial import cKDTree
    d, i = cKDTree(fine).query(np.stack([x.ravel(), z.ravel()], -1), distance_upper_bound=12)
    d, i = d.reshape(x.shape), np.minimum(i, len(fine) - 1).reshape(x.shape)
    ty = y[i]
    wide = 1.5
    # 산 쪽은 가파르게 깎고 골짜기 쪽은 돌로 돋운다
    reach = np.where(h > ty, 1.2 + (h - ty) * .30, 1.2 + (ty - h) * .55)
    k = 1 - smooth(wide, wide + np.clip(reach, 1.2, 8), np.where(np.isfinite(d), d, 99))
    k = k * (np.hypot(x - c[0], z - c[1]) > 9.0)
    h = h * (1 - k) + ty * k
    return h, np.column_stack([fine[:, 0], y, fine[:, 1]]), ys, np.where(np.isfinite(d), d, 99)


def main():
    from time import time as now
    x, z = grid()
    old = land_height(x, -z)
    base = np.full(x.shape, -40.)
    h = uplift(x, z)
    low = np.minimum(old, 4) - 1.0
    h = np.log(np.exp((h - low) / 4) + 1) * 4 + low          # 밑자락은 들판으로 부드럽게 풀린다
    h = terrace(h, x, z)
    shape = nd.gaussian_filter(h, 1.6)
    hard = 1.25 + .6 * fbm(x * .02, z * .02, 211, 3) + .4 * np.sin(h * .42 + 3 * fbm(x * .03, z * .03, 212, 3))
    talus = np.clip(hard, .7, 2.6)
    for i in range(14):             # 살짝 깎고 다시 세우기를 되풀이하면 큰 모양은 남고 골과 능선만 또렷해진다
        area = carve(h, base, shape * 0, 4, .017, .46, 1.0, talus)
        h += nd.gaussian_filter(shape - h, 9) * .8
    laid = rain(h, 160000, 5)
    h = nd.gaussian_filter(h, .55)
    # 네모의 가장자리는 옛 땅 밑으로 들어간다
    edge = np.minimum.reduce([x - X0, X1 - x, z - Z0, Z1 - z])
    k = smooth(0, 75, edge) ** .8
    h = np.where(h > old, h * k + (old - .02) * (1 - k), h * smooth(1, 95, edge) + (old - .02) * (1 - smooth(1, 95, edge)))
    h += 9 * np.exp(-((x - PEAK[0]) ** 2 + (z - PEAK[1]) ** 2) / 2 / 9 ** 2)
    h, way, stops, d = cut_trail(h, x, z)
    k = smooth(0, 5, edge)
    h = h * k + (old - .35) * (1 - k)
    run = np.hypot(*np.diff(way[:, [0, 2]], axis=0).T)
    print("top", h.max(), "way", round(run.sum()), "m, steepest", np.abs(np.diff(way[:, 1]) / np.maximum(run, .05)).max().round(2))
    print({k: [round(float(q), 1) for q in v] for k, v in stops.items()})
    np.savez_compressed(f"{OUT}/relief.npz", h=h.astype(np.float32), area=area.astype(np.float32), laid=laid.astype(np.float32), old=old.astype(np.float32), way=way, d=d.astype(np.float32),
                        stops=np.array([stops[s[2]] for s in STOPS]))


if __name__ == "__main__":
    main()
