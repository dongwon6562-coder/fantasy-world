"""강악어 등가죽 무늬 한 장(되풀이된다). 갑옷에만 쓴다.   /root/gv/bin/python art/guild/crochide.py"""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur
N = 384; rng = np.random.default_rng(69); y, x = np.mgrid[0:N, 0:N] / N; W = lambda a, s: blur(a, s, mode="wrap")
n1 = W(rng.normal(0, 1, (N, N)), 9); n1 /= n1.std(); n2 = W(rng.normal(0, 1, (N, N)), 2.2); n2 /= n2.std(); H = np.zeros((N, N)); tone = np.zeros((N, N)); R, C = 5, 4
yy = y * R + .05 * n1; r = np.floor(yy); xx = x * C + .5 * (r % 2) * 0 + .045 * np.roll(n1, 99, 1); c = np.floor(xx); u, v = (xx - c) * 2 - 1, (yy - r) * 2 - 1; jit = rng.random((R + 3, C + 3)); j = jit[(r % R).astype(int), (c % C).astype(int)]
edge = np.clip(1 - np.maximum(np.abs(u) ** 3.2 + np.abs(v) ** 3.2, 0), 0, 1) ** .45; keel = np.exp(-(u / .17) ** 2) * np.clip(1 - np.abs(v * .92 - .12) ** 2.2, 0, 1); H = edge * (.55 + .18 * j) + .85 * keel * edge + .035 * n2 * edge + .05 * n1
pit = W((rng.random((N, N)) > .995).astype(float), 1.3); H -= pit / pit.max() * .18; gap = 1 - np.clip(edge * 2.2, 0, 1)
tone = .52 + .16 * (j - .5) + .22 * keel * edge + .05 * n1 + .05 * n2 - .34 * gap; col = np.clip(tone, .04, 1)[..., None] * np.array([1.0, .97, .88]); d = "game/people/textures/"
gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * 9; gy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) * 9; n = np.stack([-gx, gy, np.ones_like(H)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..", d); Image.fromarray((col * 255).astype("uint8")).save(root + "crochide.webp", quality=88); Image.fromarray(((n * .5 + .5) * 255).astype("uint8")).save(root + "crochide_normal.webp", quality=92)
