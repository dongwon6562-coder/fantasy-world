"""MakeHuman 피부 사진(CC0)을 GNM 얼굴의 UV로 옮긴다.

/root/bv/bin/python skin_transfer.py <body.npz> <mh.npz> <GNM landmarks txt> <출력.npz> <크기>
머리 UV는 1001 타일의 왼쪽 위 1/4이다.
"""
import sys
from multiprocessing import Pool
import bpy  # noqa: F401  mathutils를 쓰려면 먼저 불러야 한다
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.interpolate import RBFInterpolator
from scipy.spatial import cKDTree

d, mh = np.load(sys.argv[1]), np.load(sys.argv[2])
N = int(sys.argv[5])
v, quads, uv, tile = d["rest"].astype(float), d["quads"], d["uv"], d["tile"]
mv, mf, mt, mft = mh["v"], mh["f"], mh["vt"], mh["ft"]
top = mv[np.unique(mf)][:, 1].max()

# 정면 그림(1000픽셀 = 0.24 m)에서 고른 MakeHuman 쪽 얼굴점
R = {27: (500, 440), 28: (500, 485), 29: (500, 530), 30: (500, 578), 31: (455, 625), 32: (478, 630), 33: (500, 632),
     36: (316, 440), 37: (345, 422), 38: (385, 424), 39: (415, 447), 40: (385, 457), 41: (345, 455),
     48: (392, 720), 49: (425, 695), 50: (470, 678), 51: (500, 684), 57: (500, 773), 58: (465, 770), 59: (425, 752),
     61: (455, 719), 62: (500, 721), 66: (500, 725), 67: (455, 723), 8: (500, 872)}
mirror = {31: 35, 32: 34, 36: 45, 37: 44, 38: 43, 39: 42, 40: 47, 41: 46, 48: 54, 49: 53, 50: 52, 58: 56, 59: 55, 61: 63, 67: 65}
for a, b in mirror.items():
    R[b] = (1000 - R[a][0], R[a][1])
L = [l.split() for l in open(sys.argv[3]) if l.strip() and not l.startswith("#")]
L = [l for l in L if len(l) >= 6]
gl = {i: sum(v[int(l[2 * j])] * float(l[2 * j + 1]) for j in range(3)) for i, l in enumerate(L)}

# 정점 번호는 머리 모형 기준이므로 몸 모형의 번호로 바꾼 값을 쓴다
hm = np.load(sys.argv[1].replace("body.npz", "head2body.npy"))
gl = {i: sum(v[hm[int(l[2 * j])]] * float(l[2 * j + 1]) for j in range(3)) for i, l in enumerate(L)}


def tree(verts, faces):
    return BVHTree.FromPolygons([Vector(p) for p in verts], [tuple(dict.fromkeys(f)) for f in faces.tolist()])


mid = mt[mft].mean(1)
inner = (mid[:, 0] < .16) & (mid[:, 1] > .5) & (mid[:, 1] < .66) | (mid[:, 0] > .74) & (mid[:, 1] < .16)  # 눈구멍과 입안
use = (mv[mf][:, :, 1] > top - .36).all(1) & ~inner
mhead, mheadt = mf[use], mft[use]
bt = tree(mv, mhead)
A, B = [], []
for i, (x, y) in R.items():
    p = Vector(((x - 500) * .00024, top - .135 - (y - 500) * .00024, 1))
    if i in (36, 39, 42, 45, 37, 38, 40, 41, 43, 44, 46, 47, 48, 54, 61, 62, 63, 65, 66, 67):
        q = mv[np.unique(mhead)]
        q = q[q[:, 2] > .02]
        k = np.argmin(((q[:, :2] - np.array(p)[:2]) ** 2).sum(1) - q[:, 2] * 2e-4)
        A.append(q[k])
    else:
        A.append(np.array(bt.ray_cast(p, Vector((0, 0, -1)))[0]))
    B.append(gl[i])
ears = np.where(d["g_ears"] > 0)[0]
mu = np.unique(mhead)
for s in (1, -1):
    e = v[ears[v[ears, 0] * s > 0]]
    m = mv[mu]
    m = m[(m[:, 0] * s > .0745) & (m[:, 1] > top - .185) & (m[:, 1] < top - .09)]
    for f in (lambda q: q[:, 1], lambda q: -q[:, 1], lambda q: q[:, 0] * s, lambda q: -q[:, 2]):
        A.append(m[np.argmax(f(m))]); B.append(e[np.argmax(f(e))])
A, B = np.array(A), np.array(B)
print("landmarks", len(A), "residual before", np.linalg.norm((A - A.mean(0)) - (B - B.mean(0)), axis=1).mean())

skin = (tile == 1001) & (d["g_head"][quads] > 0).all(1)
gq = quads[skin]
ext = d["g_skin_exterior"] > 0
gq_ext = gq[ext[gq].all(1)]
gt = tree(v, gq_ext)


def warp_fit(A, B, smooth):
    return RBFInterpolator(A, B, kernel="thin_plate_spline", smoothing=smooth, neighbors=min(len(A), 90))


def normals(verts, faces):
    n = np.zeros_like(verts)
    fn = np.cross(verts[faces[:, 2]] - verts[faces[:, 0]], verts[faces[:, 3]] - verts[faces[:, 1]])
    for k in range(4):
        np.add.at(n, faces[:, k], fn)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


W = mv.copy()
W[mu] = warp_fit(A, B, 1e-7)(mv[mu])
# 가까운 면을 찾아 조금씩 붙여 나간다
pts = mu[mv[mu, 1] > top - .30]
rng = np.random.default_rng(0)
for it in range(6):
    n = normals(W, mhead)
    S, D = [], []
    for i in rng.permutation(pts)[:1400]:
        co, no, _, dist = gt.find_nearest(Vector(W[i]))
        if co is None or dist > (.02 if it < 2 else .012) or np.dot(n[i], no) < .75:
            continue
        S.append(i); D.append(np.array(co))
    S, D = np.array(S), np.array(D)
    err = np.linalg.norm(W[S] - D, axis=1)
    print("icp", it, len(S), "mean mm", err.mean() * 1000, "p95", np.percentile(err, 95) * 1000)
    keep = cKDTree(A).query(mv[S])[0] > .004
    f = RBFInterpolator(np.r_[A, mv[S][keep]], np.r_[B, D[keep]], kernel="thin_plate_spline", smoothing=3e-7, neighbors=60)
    W[mu] = f(mv[mu])
mt_tri = tree(W, mhead)

# 텍셀마다 얼굴 위의 자리를 구한다
hu = uv[skin].copy()
hu[:, :, 0] *= 2
hu[:, :, 1] = (hu[:, :, 1] - .5) * 2
P = np.full((N, N, 3), np.nan, np.float32)
for f, t in zip(gq, hu):
    x, y = t[:, 0] * N - .5, (1 - t[:, 1]) * N - .5
    x0, x1, y0, y1 = int(np.floor(x.min())), int(np.ceil(x.max())), int(np.floor(y.min())), int(np.ceil(y.max()))
    X, Y = np.meshgrid(np.arange(max(x0, 0), min(x1, N - 1) + 1), np.arange(max(y0, 0), min(y1, N - 1) + 1))
    for a, b, c in ((0, 1, 2), (0, 2, 3)):
        den = (y[b] - y[c]) * (x[a] - x[c]) + (x[c] - x[b]) * (y[a] - y[c])
        if abs(den) < 1e-12:
            continue
        l0 = ((y[b] - y[c]) * (X - x[c]) + (x[c] - x[b]) * (Y - y[c])) / den
        l1 = ((y[c] - y[a]) * (X - x[c]) + (x[a] - x[c]) * (Y - y[c])) / den
        l2 = 1 - l0 - l1
        m = (l0 > -.02) & (l1 > -.02) & (l2 > -.02)
        P[Y[m], X[m]] = (l0[m, None] * v[f[a]] + l1[m, None] * v[f[b]] + l2[m, None] * v[f[c]])


def bary_uv(p, fi):
    f, t = mhead[fi], mheadt[fi]
    best = None
    for a, b, c in ((0, 1, 2), (0, 2, 3)):
        e0, e1, e2 = W[f[b]] - W[f[a]], W[f[c]] - W[f[a]], p - W[f[a]]
        d00, d01, d11, d20, d21 = e0 @ e0, e0 @ e1, e1 @ e1, e2 @ e0, e2 @ e1
        den = d00 * d11 - d01 * d01
        if den < 1e-20:
            continue
        s, u = (d11 * d20 - d01 * d21) / den, (d00 * d21 - d01 * d20) / den
        q = min(s, u, 1 - s - u)
        if best is None or q > best[0]:
            best = (q, (1 - s - u) * mt[t[a]] + s * mt[t[b]] + u * mt[t[c]])
    return best[1] if best else mt[t[0]]


def rows(r):
    o = np.full((len(r), N, 2), np.nan, np.float32)
    for k, y in enumerate(r):
        for x in np.where(~np.isnan(P[y, :, 0]))[0]:
            p = P[y, x]
            co, _, fi, _ = mt_tri.find_nearest(Vector(p.tolist()))
            o[k, x] = bary_uv(np.array(co), fi)
    return o


if __name__ == "__main__":
    ch = np.array_split(np.arange(N), 16)
    with Pool(4) as pool:
        U = np.concatenate(pool.map(rows, ch))
    np.savez(sys.argv[4], uv=U, pos=P)
    print("done", np.isnan(U[..., 0]).mean())
