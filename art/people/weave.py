"""천과 가죽의 이어 붙는 무늬. python weave.py <출력 폴더>  (R 밝기, G 높이로 만든 법선은 *_normal)"""
import sys
import cv2
import numpy as np
from PIL import Image
n = 512; rng = np.random.default_rng(5); y, x = np.mgrid[0:n, 0:n]
blur = lambda a, s: cv2.GaussianBlur(np.pad(a, 40, mode="wrap").astype(np.float32), (0, 0), s)[40:-40, 40:-40]


def normal(h, s):
    q = np.pad(h, 2, mode="wrap").astype(np.float32); gx, gy = cv2.Sobel(q, cv2.CV_32F, 1, 0, scale=1 / 8)[2:-2, 2:-2], cv2.Sobel(q, cv2.CV_32F, 0, 1, scale=1 / 8)[2:-2, 2:-2]
    o = np.stack([-gx * s, gy * s, np.ones_like(gx)], -1); return o / np.linalg.norm(o, axis=-1, keepdims=True)


def save(name, h, tone, s):
    Image.fromarray((np.dstack([tone] * 3).clip(0, 1) * 255).astype(np.uint8)).save(f"{sys.argv[1]}/{name}.webp", quality=92)
    Image.fromarray(((normal(h, s) * .5 + .5) * 255).astype(np.uint8)).save(f"{sys.argv[1]}/{name}_normal.webp", quality=94)


# 리넨: 굵기가 고르지 않은 평직. 그림 한 장이 약 4센티미터
k = 48; p = n / k; tw, tf = rng.normal(1, .22, k), rng.normal(1, .22, k)
wob = blur(rng.standard_normal((n, n)), 14) * 26
u, w = (x + wob) / p, (y + np.roll(wob.T, 99, 0)) / p; iu, iw = np.floor(u).astype(int) % k, np.floor(w).astype(int) % k
a, b = np.abs(np.sin(np.pi * u)) ** .6 * tw[iu], np.abs(np.sin(np.pi * w)) ** .6 * tf[iw]; up = (iu + iw) % 2 == 0
h = np.where(up, a * (.75 + .25 * np.abs(np.sin(np.pi * w))), b * (.75 + .25 * np.abs(np.sin(np.pi * u)))); h = blur(h, .8); slub = blur(rng.standard_normal((n, n)), 1.2)
save("linen", h + slub * .3, .55 + .32 * (h - h.mean()) / h.std() * .5 + blur(rng.standard_normal((n, n)), 3) * .5, 2.0)
# 모직: 능직에 보풀
d = np.sin(2 * np.pi * (x * 40 + y * 40) / n) * .5 + .5; fz = blur(rng.standard_normal((n, n)), 1.4) * 2 + blur(rng.standard_normal((n, n)), 5) * 3
save("wool", blur(d, 1) * .6 + fz * .25, .5 + .14 * (d - .5) + fz * .10, 1.8)
# 가죽
from scipy.spatial import cKDTree
pt = rng.random((1500, 2)) * n; dd, _ = cKDTree(pt, boxsize=n).query(np.stack([y.ravel(), x.ravel()], -1).astype(float), k=2); e = (dd[:, 1] - dd[:, 0]).reshape(n, n); cr = np.clip(e / 4, 0, 1) ** .6; sc = blur(rng.standard_normal((n, n)), 9) * 9
save("leather", blur(cr, 1) + sc * .15, .5 + .1 * (cr - .6) + sc * .10, 1.6)
