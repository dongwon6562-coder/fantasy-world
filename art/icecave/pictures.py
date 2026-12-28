"""얼음과 눈의 그림.  gv python pictures.py <ambientCG를 푼 폴더>  -> game/icecave/textures

ice.webp   R 속의 금과 기포(Ice001), G 더 깊은 금(Ice003), B 눈의 결(Snow006)
ice_n.webp RG 녹아 파인 겉면의 법선, B 서리의 거칠기, A 눈의 높낮이
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

SRC, OUT = sys.argv[1], os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/icecave/textures")
os.makedirs(OUT, exist_ok=True)
N = 1024
read = lambda n, k: np.asarray(Image.open(f"{SRC}/{n}/{n}_1K-JPG_{k}.jpg").convert("L"), float) / 255
even = lambda a: np.clip((a - np.percentile(a, .5)) / (np.percentile(a, 99.5) - np.percentile(a, .5)), 0, 1)
soft = lambda a, s: gaussian_filter(a, s, mode="wrap")
one, two, snow = read("Ice001", "Color"), read("Ice003", "Color"), read("Snow006", "Displacement")
two = two - soft(two, 60)
g = np.random.default_rng(4)


def cups(count, seed):
    p = np.random.default_rng(seed).random((count, 2))
    t = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    y, x = np.mgrid[:N, :N] / N
    d = cKDTree(t).query(np.stack([y, x], -1).reshape(-1, 2), 2)[0].reshape(N, N, 2) * np.sqrt(count)
    return np.minimum(d[..., 0] ** 2, .5)                 # 우묵한 바닥에서 모서리로 솟는다


h = soft(cups(60, 1), 4) * 1.0 + soft(cups(420, 2), 2) * .22 + soft(g.normal(size=(N, N)), 1.2) * .035 + soft(g.normal(size=(N, N)), 7) * .35
s = h * 34
n = np.stack([-(np.roll(s, -1, 1) - np.roll(s, 1, 1)) / 2, (np.roll(s, -1, 0) - np.roll(s, 1, 0)) / 2, np.ones((N, N))], -1)
n /= np.linalg.norm(n, axis=-1, keepdims=True)
frost = even(soft(g.normal(size=(N, N)), 22) + .5 * soft(g.normal(size=(N, N)), 6) * 6 / 22 * 3)
byte = lambda *a: Image.fromarray((np.clip(np.dstack(a), 0, 1) * 255 + .5).astype(np.uint8))
byte(even(one), even(two), even(snow - soft(snow, 80))).save(OUT + "/ice.webp", quality=92, method=6)
byte(n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, frost, even(snow - soft(snow, 80))).save(OUT + "/ice_n.webp", quality=94, method=6, exact=True)
print(np.abs(n[..., :2]).mean(), one.mean())
