"""바람 언덕에서 빚어 만드는 것: 바람의 문(돌 아치), 구멍 난 노래하는 돌 셋, 벼랑 셋의 바위 벽, 언덕 마을의 돌담이 설 자리.
gv python wind_sculpt.py → OUT/wind_*.npz. wind.py를 먼저 돌린다"""
import os
import numpy as np
from skimage.measure import marching_cubes
from scipy import ndimage as nd
import wind as W
from wood_sculpt import OUT, ell, join, cut
from concept import fbm, smooth


def save(name, v, t, n=None):
    if n is None:
        f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); n = np.zeros_like(v); [np.add.at(n, t[:, i], f) for i in range(3)]; n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    np.savez(f"{OUT}/wind_{name}.npz", v=v.astype(np.float32), t=t, n=n.astype(np.float32)); print(name, len(t))


def box(lo, hi, s): return np.stack(np.meshgrid(*[np.arange(a, b, s) for a, b in zip(lo, hi)], indexing="ij"), -1)


def rough(p, seed, k=1., layer=.16):
    """켜가 지고 세로로 터진 바위의 거죽"""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; f = lambda a, s: fbm(x * a + z * a * .8 + s, y * a * 1.2 - z * a * .5, seed + int(s), 4); q = (y * .62 + .10 * x + .5 * f(.25, 3)) % 1
    return k * (.55 * f(.33, 1) + .28 * f(1.0, 2) + .10 * f(2.8, 4) + layer * (smooth(.0, .16, q) * smooth(1, .7, q) - .6))


def arch(s, name):
    """바람의 문: 폭 24m, 높이 16m. 앞은 z"""
    lo, hi = (-15, -3, -6), (15, 18, 6); p = box(lo, hi, s); x, y, z = p[..., 0], p[..., 1], p[..., 2]
    R = np.hypot(x / 10.4, (y + 1.5) / 14.8); thick = 3.1 + 1.0 * np.abs(x / 12) ** 2 + .5 * (x < 0); ring = np.hypot((R - 1) * 11.5, z * (1.0 - .18 * smooth(8, 15, y))) - thick * .92
    d = join(ring, ell(p, (-11.2, 1.5, .5), (4.6, 6.5, 4.6)), 2.2); d = join(d, ell(p, (11.6, .5, -.4), (4.0, 4.6, 4.2)), 1.8); d = join(d, ell(p, (-2.5, 15.2, 0), (5.0, 1.7, 2.9)), 1.6)
    d = cut(d, ell(p, (7.3, 11.0, 0), (1.5, 2.2, 9)), .8); w_, gap = worley(np.hypot(x, y) / 4.2 + .6 * fbm(x * .2, y * .2, 1502, 2) + (z > 0) * 7.3, np.arctan2(y, x) * 3.1 + z * .12, 1503); d = d + rough(p, 1501, 1.0, .05) - 1.1 * (w_ - .5) + .55 * smooth(.16, 0, gap); v, t, n, _ = marching_cubes(d, 0, spacing=(s,) * 3); save(name, v + lo, t, n)


def stones(s, tag):
    """노래하는 돌: 바람이 판 구멍이 뚫린 선돌"""
    for i, (w, h, e, holes) in enumerate((((1.25, 3.6, .62)), ((1.0, 2.9, .70)), ((1.5, 2.3, .60))) if False else ((1.25, 3.7, .62, ((.10, 4.9, .52, .80), (-.42, 2.5, .30, .36), (.50, 3.2, .16, .2))), (1.0, 2.9, .66, ((-.12, 3.6, .40, .56), (.30, 2.2, .20, .25))), (1.55, 2.3, .62, ((.35, 2.5, .62, .50), (-.75, 1.9, .22, .28), (-.1, 1.2, .14, .16))))):
        lo, hi = (-w * 1.7, -.9, -e * 2.3), (w * 1.7, h * 2 + .5, e * 2.3); p = box(lo, hi, s); x, y, z = p[..., 0], p[..., 1], p[..., 2]; b = .10 * y * (-1) ** i; q = np.stack([x - b, y, z], -1); k = np.array([w, h, e]); u = np.abs((q - [0, h - .3, 0]) / k); d = ((u[..., 0] ** 3.4 + u[..., 1] ** 5 + u[..., 2] ** 3) ** (1 / 3.6) - 1) * e
        for hx, hy, rx, ry in holes: H = (np.hypot((q[..., 0] - hx) / rx, (y - hy) / ry) - 1) * min(rx, ry) - .30 * np.clip(np.abs(z) / e, 0, 1.6) ** 2; d = cut(d, H, .16)
        d = d + rough(p * 2.4, 1520 + i, .16, .09); v, t, n, _ = marching_cubes(d, 0, spacing=(s,) * 3); save(f"stone{i}{tag}", v + lo, t, n)


def worley(u, v, seed):
    """금 간 덩이: 덩이마다의 값과, 금까지의 거리"""
    g = np.random.default_rng(seed); P = g.random((64, 64, 3)); i, j = np.floor(u).astype(int), np.floor(v).astype(int); a = np.full(u.shape, 9.); b = a.copy(); w = a * 0
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1): c = P[(i + di) % 64, (j + dj) % 64]; d = np.hypot(i + di + .15 + .7 * c[..., 0] - u, j + dj + .15 + .7 * c[..., 1] - v); near = d < a; b = np.where(near, a, np.minimum(b, d)); w = np.where(near, c[..., 2], w); a = np.minimum(a, d)
    return w, b - a


def cliffs(height):
    """땅의 벼랑을 따라 모난 바위를 입힌다. 모형의 원점은 벼랑의 끝(CLIFF, LEDGE), 높이 0은 바다가 아니라 게임의 0"""
    for name, (at, way), wide in (("wing", W.CLIFF, 74), ("nest", W.LEDGE[0], 33), ("gate", W.LEDGE[1], 37)):
        c, s_ = np.cos(way), np.sin(way)
        for tag, du, dv in (("", .42, .55), ("_far", 1.7, 2.2)):
            V = np.arange(-wide, wide + .1, dv); U = np.arange(-9, 40, .35); vv, uu = np.meshgrid(V, U, indexing="ij"); X = at[0] + uu * c - vv * s_; Z = at[1] + uu * s_ + vv * c; Y = nd.gaussian_filter(height(X, Z), (2.2 / dv, 3)); slope = -np.gradient(Y, .35, axis=1); rows = int(44 / du); P = np.zeros((len(V), rows, 3)); edge = np.zeros((len(V), rows))
            for i in range(len(V)):          # 비탈을 따라 잰 길이로 고르게 나눈다: 가파른 데의 위아래로 조금 더
                steep = np.where(slope[i] > .75)[0]; a, b = (steep[0] - 5, steep[-1] + 7) if len(steep) > 3 else (22, 42); a, b = max(a, 0), min(b, len(U) - 1); r = np.r_[0, np.cumsum(np.hypot(np.diff(U[a:b]), np.diff(Y[i, a:b])))]; q = np.linspace(0, r[-1], rows); P[i, :, 0], P[i, :, 1] = np.interp(q, r, U[a:b]), np.interp(q, r, Y[i, a:b]); P[i, :, 2] = V[i]; edge[i] = smooth(0, 2.6, q) * smooth(r[-1], r[-1] - 2.4, q) * smooth(7, 17, r[-1])
            P[..., 0] = nd.gaussian_filter(P[..., 0], (1.6 / dv, 0)); P[..., 1] = nd.gaussian_filter(P[..., 1], (1.6 / dv, 0)); y, v = P[..., 1], P[..., 2]; bend = 1.6 * fbm(v * .07, y * .05, 1541, 3)
            big, gap = worley(v / 7.5 + bend * .3, y / 11. + .03 * v, 1542); mid, g2 = worley(v / 2.5 + bend, y / 1.9 + .06 * v, 1543); out = 2.9 * big + 1.15 * mid + .5 * fbm(v * .5, y * .5, 1544, 4) + .12 * fbm(v * 2.1, y * 2.1, 1545, 3) - .9 * smooth(.10, 0, gap) - .45 * smooth(.14, 0, g2)
            ledge = (y / 4.6 + .25 * fbm(v * .06, y * 0, 1546, 2)) % 1; out += .8 * smooth(.0, .15, ledge) * smooth(1, .55, ledge); off = -.55 + (out + .5) * edge; side = smooth(wide, wide - 9, np.abs(V))[:, None]; off = off * side - 1.2 * (1 - side); tn = np.gradient(P[..., :2], axis=1); tn /= np.linalg.norm(tn, axis=-1, keepdims=True) + 1e-9
            P[..., 0] += -tn[..., 1] * off; P[..., 1] += tn[..., 0] * off; m, k = P.shape[:2]; I = np.arange(m * k).reshape(m, k); T = np.concatenate([np.stack([I[:-1, :-1], I[1:, :-1], I[1:, 1:]], -1).reshape(-1, 3), np.stack([I[:-1, :-1], I[1:, 1:], I[:-1, 1:]], -1).reshape(-1, 3)])
            Q = np.stack([P[..., 0] * c - P[..., 2] * s_, P[..., 1], P[..., 0] * s_ + P[..., 2] * c], -1).reshape(-1, 3); f = np.cross(Q[T[:, 1]] - Q[T[:, 0]], Q[T[:, 2]] - Q[T[:, 0]])
            if (f @ [c, .3, s_]).mean() < 0: T = T[:, ::-1]
            shade = np.clip(.95 - .55 * smooth(.16, 0, gap) - .4 * smooth(.16, 0, g2) + .10 * mid, .25, 1).ravel(); save(f"cliff_{name}{tag}", Q, T); d = dict(np.load(f"{OUT}/wind_cliff_{name}{tag}.npz")); np.savez(f"{OUT}/wind_cliff_{name}{tag}.npz", shade=shade.astype(np.float32), **d)
        print(name, "벼랑의 높이", round(float(P[..., 1].max()), 1), round(float(P[..., 1].min()), 1))


def walls(d, height):
    """층진 마을의 비탈 밑동을 따라 쌓은 돌담의 줄. 길이 지나는 데는 비운다"""
    from skimage.measure import find_contours
    H = d["H"]; ox, oz = d["at"]; i0, j0 = int((2530 - oz) / 4), int((-660 - ox) / 4); h = nd.zoom(H[i0:i0 + 46, j0:j0 + 52], 4, order=1); near = nd.zoom(np.minimum(d["trail"], d["road"])[i0:i0 + 46, j0:j0 + 52], 4, order=1); sm = nd.gaussian_filter(h, 2.); gz, gx = np.gradient(sm); k = (45 / 46 * 4 * 46 + 3 - 3) and (4 * 45) / (h.shape[0] - 1); out = []
    for level in np.arange(60, 128, 7.5):
        for l in find_contours(sm, level + 1.1):
            p = np.stack([ox + j0 * 4 + l[:, 1] * (4 * 51) / (h.shape[1] - 1), oz + i0 * 4 + l[:, 0] * k], -1); q = nd.map_coordinates(near, l.T, order=1); steep = nd.map_coordinates(np.hypot(gx, gz), l.T, order=1); ok = (q > 3.2) & (steep > .32) & (np.hypot((p[:, 0] + 545) / 1.25, p[:, 1] - 2625) < 74); g = nd.map_coordinates(np.stack([gx, gz])[0], l.T, order=1), nd.map_coordinates(gz, l.T, order=1)
            for lab in range(1, nd.label(ok)[1] + 1):
                m = nd.label(ok)[0] == lab
                if m.sum() > 9: out.append(np.column_stack([p[m], height(*p[m].T), g[0][m], g[1][m]]))
    out = [nd.gaussian_filter1d(o, 2, axis=0)[::2] for o in out]; np.savez(f"{OUT}/wind_walls.npz", **{f"w{i}": o for i, o in enumerate(out)}); print("돌담", len(out), "줄", round(sum(np.hypot(*np.diff(o[:, :2], axis=0).T).sum() for o in out)), "m")


if __name__ == "__main__":
    d = np.load(OUT + "/wind.npz"); ox, oz = d["at"]; height = lambda x, z: nd.map_coordinates(d["H"], [(np.asarray(z) - oz) / 4, (np.asarray(x) - ox) / 4], order=1)
    import sys; want = sys.argv[1:] or ["arch", "stones", "cliffs", "walls"]
    if "arch" in want: arch(.26, "arch"); arch(.8, "arch_far")
    if "stones" in want: stones(.085, ""); stones(.24, "_far")
    if "cliffs" in want: cliffs(height)
    if "walls" in want: walls(d, height)
