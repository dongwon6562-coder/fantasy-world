"""연잎의 그림: 가운데서 갈라져 나가는 잎맥, 얼룩, 벌레 먹은 자국. → game/wilds/textures/lily.webp, lily_n.webp(법선 XY, 거칠기, 가림)"""
import pathlib, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur
OUT = pathlib.Path(__file__).resolve().parents[2] / "game/wilds/textures"
N = 512; g = np.random.default_rng(5); TAU = 2 * np.pi
acc = np.zeros((N, N))
def vein(p, a, L, w, lv):
    n = max(int(L * N * 1.3), 4); bend = g.normal(0, .25)
    q = p[None] + np.stack([np.cos(a + bend * np.linspace(0, 1, n)), np.sin(a + bend * np.linspace(0, 1, n))], -1) * np.linspace(0, L, n)[:, None]
    i = np.clip((q * N).astype(int), 0, N - 1); np.maximum.at(acc, (i[:, 1], i[:, 0]), w * np.linspace(1, .45, n))
    if lv < 3:
        for s in (-1, 1): vein(q[-1], a + bend + s * g.uniform(.16, .30), L * g.uniform(.55, .72), w * .62, lv + 1)
for k in range(17): vein(np.array([.5, .5]), .22 + (TAU - .44) * k / 16, g.uniform(.17, .22), 1., 0)
line = blur(acc, .9) * 3.2 + blur(acc, 2.2) * 3.2
noise = lambda s: (lambda x: (x - x.mean()) / x.std())(blur(g.normal(size=(N, N)), s, mode="wrap"))
y, x = np.mgrid[0:N, 0:N] / N - .5; r = np.hypot(x, y) / .485
base = np.array([.098, .215, .050]); new = np.array([.19, .29, .085]); old = np.array([.30, .24, .075]); red = np.array([.23, .085, .060])
m = lambda a, b, t: a + (b - a) * np.clip(t, 0, 1)[..., None]
c = m(np.broadcast_to(base, (N, N, 3)), new, .35 + .16 * noise(30) + .10 * noise(7)) * (1 + .07 * noise(2)[..., None])
c = m(c, np.array([.27, .37, .15]), line * .55)
c = m(c, old, (noise(22) * .6 + noise(6) * .5 - 1.35) * 1.6 + np.clip(r - .9, 0, 1) * 3)
c = m(c, red, (r - .955) * 22)
c = m(c, np.array([.07, .05, .02]), (noise(3.2) - 2.9) * 2.5)
h = line * 1.3 - blur(line, 14) * 2.2 + .12 * noise(5) + .03 * noise(1.5); h = blur(h, 1.1)
dy, dx = np.gradient(h); k = 2.6; nz = 1 / np.sqrt(1 + (dx * k) ** 2 + (dy * k) ** 2)
srgb = lambda v: np.where(v < .0031308, v * 12.92, 1.055 * np.clip(v, 1e-6, 1) ** (1 / 2.4) - .055)
b = lambda v: (np.clip(v, 0, 1) * 255 + .5).astype(np.uint8)
Image.fromarray(b(srgb(c))).save(OUT / "lily.webp", quality=92)
Image.fromarray(np.dstack([b(.5 - dx * k * nz * .5), b(.5 + dy * k * nz * .5), b(.34 + .08 * noise(9)), b(.92 - blur(line, 3) * .1)])).save(OUT / "lily_n.webp", quality=92)
