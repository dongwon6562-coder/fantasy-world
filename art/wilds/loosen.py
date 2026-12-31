"""밀밭 마을 북쪽에 띠처럼 반듯하게 늘어선 숲을 흩트린다(0.1.64). gv python loosen.py
두 번에 나누어 심은 자리가 겹쳐 빽빽하던 것을 솎고, 남쪽 가장자리를 들쭉날쭉하게 파낸다. unpack.gd가 풀어 둔 것(now/)을 고친다. 원래 것은 now0/에 둔다."""
import os, shutil, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE + "/../mountain"]; from region import OUT, fbm, smooth          # noqa: E402
Image.MAX_IMAGE_PIXELS = None; NOW, WAS = f"{OUT}/now", f"{OUT}/now0"
if not os.path.exists(WAS): shutil.copytree(NOW, WAS)
A, B = -860, -430; z, x = np.mgrid[A:B + 1, 64:2145].astype(float); g = np.random.default_rng(640); n = fbm(x * .0052, z * .0052, 981, 4); f = fbm(x * .02, z * .02, 982, 3)
edge = -585 + 330 * n + 40 * f          # 숲의 남쪽 끝
glade = smooth(.16, .30, fbm(x * .0085 + 7, z * .0085, 983, 3) + .15 * f)
keep = (1 - .94 * smooth(edge - 14, edge + 22, z)) * (1 - .93 * glade); keep += (1 - keep) * .7 * smooth(1180, 1460, x + 120 * n)          # 동쪽은 이미 성기다
near = lambda a, u, v: nd.map_coordinates(a, [v - A, u - 64], order=1, mode="nearest"); fade = smooth(A, A + 70, z) * smooth(B, B - 50, z); KIND = ("oak_a", "oak_b", "fir_a", "fir_b", "sapling", "fern", "log", "stump", "elder_a", "elder_b"); before, after = np.zeros(z.shape), np.zeros(z.shape); done = {}
for k in KIND:
    p = f"{WAS}/plant_{k}.bin"
    if not os.path.exists(p): continue
    a = np.fromfile(p, "<f4").reshape(-1, 6); m = (a[:, 2] > A + 1) & (a[:, 2] < B - 1); q = a[m]; tree = k[:3] in ("oak", "fir"); dense = smooth(-810, -770, q[:, 2]) * smooth(-560, -600, q[:, 2]) * (q[:, 0] > 440) * (q[:, 0] < 1290) * (.42 if tree else .25); ok = g.random(len(q)) < 1 - near(fade, q[:, 0], q[:, 2]) * (1 - near(keep, q[:, 0], q[:, 2]) * (1 - dense)); done[k] = (len(q), int(ok.sum())); np.vstack([a[~m], q[ok]]).astype("<f4").tofile(f"{NOW}/plant_{k}.bin")
    if tree:
        for q_, box in ((q, before), (q[ok], after)): np.add.at(box, ((q_[:, 2] - A).astype(int), (q_[:, 0] - 64).astype(int)), 1)
b, a = nd.gaussian_filter(before, 7), nd.gaussian_filter(after, 7); less = np.clip(1 - a / np.maximum(b, 1e-6), 0, 1) * smooth(.0006, .004, b); less *= smooth(.45, .85, less) * fade; r0 = A + 1810; s = slice(r0, r0 + len(z))
c = np.array(Image.open(f"{WAS}/cover.png")).astype(float); part = c[s]; part[..., 0] *= 1 - less; part[..., 3] += (255 - part[..., 3]) * less; Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(f"{NOW}/cover.png")
u = np.array(Image.open(f"{WAS}/sunny.png")).astype(float); part = u[s]; open_ = np.median(part[c[s][..., 0] < 8], 0); print("볕", open_); part[..., :2] += (open_[:2] - part[..., :2]) * less[..., None]; Image.fromarray(np.clip(u, 0, 255).astype(np.uint8)).save(f"{NOW}/sunny.png")
print(done, "연 땅", round(float((less > .5).sum() / 1e4), 1), "ha")
