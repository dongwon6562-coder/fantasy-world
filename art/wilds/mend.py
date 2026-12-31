"""unbox.py land 다음에 한 번. 걸어 보다가 걸린 두 곳을 고친다: 갔다가 되돌아오며 다른 높이로 깎인 외딴 길의 굽이, 요새 동쪽 문 안의 흙턱. 읍의 집이 선 자리도 고른다(비탈에 놓여 문 앞의 디딤돌이 떠 있었다).
whiteB.npz, allB_H.npy(unbox.py가 낸 것의 사본)를 읽고 white.npz, all_H.npy를 쓴다."""
import os
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree

OUT = os.environ.get("OUT_DIR", "/root/build") + "/wilds"; X0, NZ, Z0 = 64, -1810, 1162
H = np.load(f"{OUT}/allB_H.npy").astype(float); d = dict(np.load(f"{OUT}/whiteB.npz")); smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
way = d["way_lone"].astype(float); near = np.hypot(way[:, 0] - 1318, way[:, 2] - 2518) < 62; i, j = np.where(near)[0][[0, -1]]
a, b = way[i], way[j]; ta, tb = way[i] - way[i - 6], way[j + 6] - way[j]; k = np.linalg.norm((b - a)[[0, 2]]) * .55; ta, tb = ta / np.linalg.norm(ta[[0, 2]]) * k, tb / np.linalg.norm(tb[[0, 2]]) * k
t = np.linspace(0, 1, 400)[:, None]; curve = (1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * (a + ta) + 3 * (1 - t) * t ** 2 * (b - tb) + t ** 3 * b
s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(curve[:, [0, 2]], axis=0).T))]); u = np.arange(0, s[-1], .75); curve = np.stack([np.interp(u, s, curve[:, q]) for q in range(3)], 1); curve[:, 1] = a[1] + (b[1] - a[1]) * smooth(0, 1, u / s[-1])
print("굽이", a.round(1), "→", b.round(1), "길이", round(s[-1]), "m 오름", round(b[1] - a[1], 1))
z, x = np.mgrid[2400:2640, 1220:1420].astype(float); box = (slice(2400 - NZ, 2640 - NZ), slice(1220 - X0, 1420 - X0)); h = H[box]
hole = smooth(76, 50, np.hypot(x - 1318, z - 2518)); mark = np.ones(h.shape, bool); old = way[i:j]; mark[(old[:, 2] - 2400).astype(int), (old[:, 0] - 1220).astype(int)] = False
scar = hole * smooth(22, 9, nd.distance_transform_edt(mark)); fill = nd.gaussian_filter(h * (1 - scar) + 0, 12) / np.maximum(nd.gaussian_filter(1 - scar, 12), 1e-3); h = h * (1 - scar) + (fill + .5 * (h - nd.gaussian_filter(h, 3)).clip(-.5, .5)) * scar
q, n = cKDTree(curve[:, [0, 2]]).query(np.stack([x.ravel(), z.ravel()], -1)); q, n = q.reshape(x.shape), n.reshape(x.shape); y = curve[n, 1]; w = smooth(1.8 + np.abs(h - y) * 2.4, 1.8, q)
h = h * (1 - w) + y * w; H[box] = h; new = np.concatenate([way[:i], curve, way[j:]])
z, x = np.mgrid[2430:2465, 922:946].astype(float); box = (slice(2430 - NZ, 2465 - NZ), slice(922 - X0, 946 - X0)); H[box] = np.where(np.abs(z - 2447) < 9, np.minimum(H[box], -3.12), H[box])
from white_town import HOMES_          # noqa: E402
z, x = np.mgrid[1840:2220, 880:1300].astype(float); box = (slice(1840 - NZ, 2220 - NZ), slice(880 - X0, 1300 - X0)); h = H[box].copy()
flat = smooth(15, 0, np.maximum(np.abs(z - 1942.6) - 20, np.abs(x - 1172) - 54).clip(0)); h = h * (1 - flat) - 2.97 * flat          # 큰길의 두 줄
def pad(h, x, z, q):
    r = np.hypot(x - q[0], z - q[1]); y = -2.97 if (q[0], q[1]) == (1244, 1876) else float(np.median(h[r < 6])); w = smooth(q[4] + 9, q[4] + 1, r); return h * (1 - w) + y * w
for q in HOMES_:
    if 1850 < q[1] < 2210 and 890 < q[0] < 1270 and not (abs(q[1] - 1942.6) < 20 and q[0] > 1118): h = pad(h, x, z, q)
lv = np.isnan(d["level"][1840 - Z0:2220 - Z0, 880 - X0:1300 - X0]); dry = smooth(2, 10, nd.distance_transform_edt(lv)); H[box] = H[box] * (1 - dry) + h * dry
for q in HOMES_:
    if q[0] > 1300 and q[0] != 1440 or q[0] < 890 or q[1] < 1850:
        u, v = int(q[0]), int(q[1]); z, x = np.mgrid[v - 30:v + 31, u - 30:u + 31].astype(float); box = (slice(v - 30 - NZ, v + 31 - NZ), slice(u - 30 - X0, u + 31 - X0)); H[box] = pad(H[box], x, z, q)
d["way_lone"] = new.astype(np.float32); d["H"] = H[Z0 - NZ:].astype(np.float32)
mark = np.ones(d["H"].shape, bool); [mark.__setitem__(((v[:, 2] - Z0).round().astype(int).clip(0, mark.shape[0] - 1), (v[:, 0] - X0).round().astype(int).clip(0, mark.shape[1] - 1)), False) for c, v in d.items() if c.startswith("way_")]
far = nd.distance_transform_edt(mark); b_ = (slice(2430 - Z0, 2600 - Z0), slice(1240 - X0, 1400 - X0)); d["near"][b_] = far[b_]
g = np.hypot(*np.gradient(H[2440 - NZ:2600 - NZ, 1240 - X0:1400 - X0])); print("가장 가파른 데", g.max().round(2))
np.savez_compressed(f"{OUT}/white.npz", **d); np.save(f"{OUT}/all_H.npy", H.astype(np.float32))
