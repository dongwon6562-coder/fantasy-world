"""가까이서만 보이는 모공 무늬(이어 붙는 512 그림)를 만든다. python pores.py <출력.webp>"""
import sys
import cv2
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
g = np.random.default_rng(3); n = 512
yy, xx = np.mgrid[0:n, 0:n]
d, _ = cKDTree(g.random((900, 2)) * n, boxsize=n).query(np.stack([yy.ravel(), xx.ravel()], -1).astype(float), k=2)
d1, e = d[:, 0].reshape(n, n), (d[:, 1] - d[:, 0]).reshape(n, n)
h = np.clip(e / 6, 0, 1) ** .5 * .7 - np.exp(-(d1 / 2.2) ** 2) * .8
h = cv2.GaussianBlur(np.pad(h, 8, mode="wrap").astype(np.float32), (0, 0), 1.2)
gx, gy = cv2.Sobel(h, cv2.CV_32F, 1, 0, scale=1 / 8)[8:-8, 8:-8], cv2.Sobel(h, cv2.CV_32F, 0, 1, scale=1 / 8)[8:-8, 8:-8]
o = np.stack([-gx * 2, gy * 2, np.ones_like(gx)], -1); o /= np.linalg.norm(o, axis=-1, keepdims=True)
Image.fromarray(((o * .5 + .5) * 255).astype("uint8")).save(sys.argv[1], quality=95)
