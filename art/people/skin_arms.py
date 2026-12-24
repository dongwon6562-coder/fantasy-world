"""MakeHuman 손과 팔의 피부 사진을 GNM 팔의 UV(1001 타일의 오른쪽 위 1/4)로 옮긴다.

/root/bv/bin/python skin_arms.py <body.npz> <joints.npy> <base.obj> <mh.npz> <출력.npz> <크기>
"""
import sys
from multiprocessing import Pool
import bpy  # noqa: F401
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.interpolate import RBFInterpolator
from scipy.spatial import cKDTree

d, gj, mh, N = np.load(sys.argv[1]), np.load(sys.argv[2]), np.load(sys.argv[4]), int(sys.argv[6])
v, quads, uv, tile = d["rest"].astype(float), d["quads"], d["uv"], d["tile"]
names = [str(n) for n in d["joints"]]
mv, mf, mt, mft = mh["v"], mh["f"], mh["vt"], mh["ft"]
cube, g = {}, ""
for l in open(sys.argv[3]):
    p = l.split()
    if p and p[0] == "g":
        g = p[1]
    elif p and p[0] == "f" and g.startswith("joint"):
        cube.setdefault(g, set()).update(int(x.split("/")[0]) - 1 for x in p[1:])
mj = {k[6:]: mv[list(s)].mean(0) for k, s in cube.items()}
norm = lambda a: a / np.linalg.norm(a)
FING = ("thumb", "index", "middle", "ring", "pinky")


def frame(J):
    """관절마다 뼈 방향, 손등 방향, 옆 방향의 점을 더해 비틀림까지 맞춘다."""
    back = norm(np.cross(J["index1"] - J["hand"], J["pinky1"] - J["hand"]))
    out = []
    for f in FING:
        for k in (1, 2, 3, 4):
            p = J[f"{f}{k}"]
            t = norm(J[f"{f}{min(k + 1, 4)}"] - J[f"{f}{max(k - 1, 1)}"])
            b = back
            if f == "thumb":
                b = norm(np.cross(t, norm(np.cross(back, norm(J["index1"] - J["thumb1"])))))
                b = b if b @ back > 0 else -b
            b = norm(b - t * (b @ t)); s = np.cross(t, b)
            r = .008 if k < 4 else .005
            out += [p, p + b * r, p - b * r, p + s * r, p - s * r]
    t = norm(J["hand"] - J["elbow"]); b = norm(back - t * (back @ t)); s = np.cross(t, b)
    for a in (0, .25, .5, .75, 1):
        p = J["elbow"] * (1 - a) + J["hand"] * a
        out += [p, p + b * .025, p - b * .025, p + s * .025, p - s * .025]
    t2 = norm(J["elbow"] - J["arm"])
    out += [J["elbow"] - t2 * .1, J["elbow"] - t2 * .2]
    return np.array(out)


def normals(verts, faces):
    n = np.zeros_like(verts); fn = np.cross(verts[faces[:, 2]] - verts[faces[:, 0]], verts[faces[:, 3]] - verts[faces[:, 1]])
    for k in range(4):
        np.add.at(n, faces[:, k], fn)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def bvh(verts, faces):
    return BVHTree.FromPolygons([Vector(p) for p in verts], [tuple(dict.fromkeys(f)) for f in faces.tolist()])


P = np.full((N, N, 3), np.nan, np.float32); side_of = np.zeros((N, N), np.int8); M = {}
for si, (gs, ms, sg) in enumerate((("left", "l", 1), ("right", "r", -1))):
    G = {"arm": gj[names.index(gs + "_arm")], "elbow": gj[names.index(gs + "_elbow")], "hand": gj[names.index(gs + "_hand")]}
    H = {"arm": mj[f"{ms}-shoulder"], "elbow": mj[f"{ms}-elbow"], "hand": mj[f"{ms}-hand"]}
    for fi, f in enumerate(FING):
        for k in (1, 2, 3, 4):
            G[f"{f}{k}"] = gj[names.index(f"{gs}_hand_{f}_{k}")]; H[f"{f}{k}"] = mj[f"{ms}-finger-{fi + 1}-{k}"]
    A, B = frame(H), frame(G)
    ex = H["elbow"][0] * sg - .13
    use = (mv[mf][:, :, 0] * sg > ex).all(1)
    F, FT = mf[use], mft[use]; mu = np.unique(F)
    skin = (tile == 1001) & (uv[:, :, 0].mean(1) > .5) & (uv[:, :, 1].mean(1) > .5) & (v[quads][:, :, 0].mean(1) * sg > 0)
    gq = quads[skin]; gt = bvh(v, gq)
    W = mv.copy(); W[mu] = RBFInterpolator(A, B, kernel="thin_plate_spline", smoothing=1e-7)(mv[mu])
    rng = np.random.default_rng(0)
    for it in range(5):
        n = normals(W, F); S, D = [], []
        for i in rng.permutation(mu)[:1800]:
            co, no, _, dist = gt.find_nearest(Vector(W[i]))
            if dist > (.012 if it < 2 else .006) or np.dot(n[i], no) < .7:
                continue
            S.append(i); D.append(np.array(co))
        S, D = np.array(S), np.array(D)
        print(gs, it, len(S), "mm", np.linalg.norm(W[S] - D, axis=1).mean() * 1000)
        W[mu] = RBFInterpolator(np.r_[A, mv[S]], np.r_[B, D], kernel="thin_plate_spline", smoothing=1e-6, neighbors=50)(mv[mu])
    M[si + 1] = (W, F, FT, bvh(W, F))
    hu = (uv[skin] - .5) * 2
    for f, t in zip(gq, hu):
        x, y = t[:, 0] * N - .5, (1 - t[:, 1]) * N - .5
        X, Y = np.meshgrid(np.arange(max(int(x.min()), 0), min(int(x.max()) + 1, N - 1) + 1), np.arange(max(int(y.min()), 0), min(int(y.max()) + 1, N - 1) + 1))
        for a, b, c in ((0, 1, 2), (0, 2, 3)):
            den = (y[b] - y[c]) * (x[a] - x[c]) + (x[c] - x[b]) * (y[a] - y[c])
            if abs(den) < 1e-12:
                continue
            l0 = ((y[b] - y[c]) * (X - x[c]) + (x[c] - x[b]) * (Y - y[c])) / den
            l1 = ((y[c] - y[a]) * (X - x[c]) + (x[a] - x[c]) * (Y - y[c])) / den
            l2 = 1 - l0 - l1; m = (l0 > -.02) & (l1 > -.02) & (l2 > -.02)
            P[Y[m], X[m]] = l0[m, None] * v[f[a]] + l1[m, None] * v[f[b]] + l2[m, None] * v[f[c]]
            side_of[Y[m], X[m]] = si + 1


def rows(r):
    o = np.full((len(r), N, 2), np.nan, np.float32)
    for k, y in enumerate(r):
        for x in np.where(side_of[y] > 0)[0]:
            W, F, FT, t = M[side_of[y, x]]
            co, _, fi, _ = t.find_nearest(Vector(P[y, x].tolist())); p = np.array(co); f, tt = F[fi], FT[fi]; best = (-9, mt[tt[0]])
            for a, b, c in ((0, 1, 2), (0, 2, 3)):
                e0, e1, e2 = W[f[b]] - W[f[a]], W[f[c]] - W[f[a]], p - W[f[a]]
                d00, d01, d11, d20, d21 = e0 @ e0, e0 @ e1, e1 @ e1, e2 @ e0, e2 @ e1; den = d00 * d11 - d01 * d01
                if den < 1e-22:
                    continue
                s, u = (d11 * d20 - d01 * d21) / den, (d00 * d21 - d01 * d20) / den; q = min(s, u, 1 - s - u)
                if q > best[0]:
                    best = (q, (1 - s - u) * mt[tt[a]] + s * mt[tt[b]] + u * mt[tt[c]])
            o[k, x] = best[1]
    return o


if __name__ == "__main__":
    with Pool(4) as pool:
        U = np.concatenate(pool.map(rows, np.array_split(np.arange(N), 16)))
    np.savez(sys.argv[5], uv=U, pos=P)
