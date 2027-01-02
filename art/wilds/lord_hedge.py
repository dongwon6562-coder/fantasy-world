"""네모지게 다듬은 산울타리의 겉: 작은 회양목 잎 만사천 장을 겹쳐 그린 이음매 없는 그림(색, 법선+거칠기+가림). gv python"""
import os, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
N = 1024; g = np.random.default_rng(3301); Z = np.full((N, N), -9.); C = np.zeros((N, N, 3)); K = 14000; A = np.zeros((N, N))
depth = np.sort(g.uniform(0, 1, K) ** .8)
for i in range(K):
    L = g.uniform(15, 26); W = L * g.uniform(.42, .58); a = g.uniform(0, 2 * np.pi); tx, ty = g.normal(0, .55, 2); r = int(L) + 2; y, x = np.mgrid[-r:r + 1, -r:r + 1]; u, v = (x * np.cos(a) + y * np.sin(a)) / L, (-x * np.sin(a) + y * np.cos(a)) / W
    half = np.sqrt(np.clip(1 - u ** 2, 0, 1)) * (1 - .25 * u); m = (np.abs(v) < half) & (np.abs(u) < 1)
    z = depth[i] * 46 + (tx * x + ty * y) * .55 - 5 * v ** 2 + 2.2 * np.exp(-(v / .10) ** 2) * 0 - 2.0 * np.exp(-(v / .09) ** 2); cx, cy = g.integers(0, N, 2); yy, xx = (y + cy) % N, (x + cx) % N; w = m & (z > Z[yy, xx]); q = yy[w], xx[w]; Z[q] = z[w]
    young = g.uniform() < .16 * depth[i]; base = np.array([.30, .42, .10]) if young else np.array([.105, .205, .055]) * g.uniform(.75, 1.3) * np.array([g.uniform(.85, 1.25), 1, g.uniform(.8, 1.2)]); C[q] = base * (1 + .35 * np.exp(-(v[w] / .10) ** 2))[:, None] * (.9 + .15 * np.abs(v[w]))[:, None]
f = lambda h, s: gaussian_filter(h, s, mode="wrap"); ao = np.clip(.5 + (Z - f(Z, 14)) / 34, .08, 1) * np.clip((Z + 4) / 44, .15, 1) ** .6; S = f(Z, .8); dx = (np.roll(S, -1, 1) - np.roll(S, 1, 1)) * .5; dy = (np.roll(S, -1, 0) - np.roll(S, 1, 0)) * .5; n = np.stack([-dx * .55, dy * .55, np.ones_like(dx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
c = np.clip(C * (.35 + .75 * ao[..., None]), 0, 1) ** (1 / 2.2) * 255; out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/wilds/textures/")
Image.fromarray(c.astype(np.uint8)).save(out + "hedge.webp", quality=88); Image.fromarray((np.dstack([n[..., :2] * .5 + .5, .42 + .3 * (1 - ao), ao]) * 255).clip(0, 255).astype(np.uint8), "RGBA").save(out + "hedge_n.webp", quality=90, exact=True)
