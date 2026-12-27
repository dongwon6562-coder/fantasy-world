"""비룡의 비늘과 날개막 그림.  gv python wyvern_skin.py <그림을 둘 폴더>
비늘: RG 법선, B 틈의 그늘, A 비늘마다의 밝기. 날개막: RG 법선, B 두께(핏줄과 가죽), A 얼룩
"""
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

OUT = sys.argv[1]
g = np.random.default_rng(3)


def normal(h, k, mode="wrap"):
    h = gaussian_filter(h, .8, mode=mode)
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True)


def cloud(n, f, seed):
    r = np.random.default_rng(seed)
    y, x = np.mgrid[0:n, 0:n] / n * 2 * np.pi
    s = np.zeros((n, n))
    for _ in range(14):
        a, b = r.integers(-f, f + 1, 2)
        s += np.cos(a * x + b * y + r.uniform(0, 7)) / 3
    return s


# 비늘: 엇갈려 놓은 씨앗마다 하나씩. 뒤쪽 끝이 들려 다음 비늘을 덮는다
N, C = 1024, 14
rows = 16
seed = np.array([[(i + .5 * (j % 2)) / C, j / rows] for j in range(rows) for i in range(C)])
seed = (seed + g.normal(0, .0085, seed.shape)) % 1
big = g.uniform(.0, .010, len(seed))
tiled = np.concatenate([seed + [a, b] for a in (-1, 0, 1) for b in (-1, 0, 1)])
who = np.tile(np.arange(len(seed)), 9)
y, x = np.mgrid[0:N, 0:N] / N
warp = np.stack([x + .004 * cloud(N, 6, 1), y + .004 * cloud(N, 6, 2)], -1).reshape(-1, 2)
near, idx = cKDTree(tiled * [1, .92]).query(warp * [1, .92], k=3)
near = near - big[who[idx]]
o = np.argsort(near, 1)
near, idx = np.take_along_axis(near, o, 1), np.take_along_axis(idx, o, 1)
gap = (near[:, 1] - near[:, 0]).reshape(N, N)
rel = (warp - tiled[idx[:, 0]]).reshape(N, N, 2) * C
own = who[idx[:, 0]].reshape(N, N)
dome = np.clip(gap / .030, 0, 1) ** .55
keel = np.exp(-(rel[..., 0] / .10) ** 2) * np.clip(1 - np.abs(rel[..., 1]) * 1.3, 0, 1)          # 비늘 가운데의 결
tilt = .45 * rel[..., 1]
h = dome * (1 + tilt) + .16 * keel * dome + .030 * cloud(N, 40, 5) * dome + .035 * cloud(N, 90, 6)
n = normal(h, 5.5)
ao = np.clip(gaussian_filter(np.clip(gap / .016, 0, 1), 1.2, mode="wrap") * .75 + .25, 0, 1)
tone = np.clip(.5 + .16 * g.normal(0, 1, len(seed))[own] + .07 * cloud(N, 60, 8) + .10 * keel - .10 * rel[..., 1], 0, 1)
Image.fromarray((np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, ao, tone]) * 255).astype(np.uint8), "RGBA").save(f"{OUT}/wyvern_scale.webp", quality=92, exact=True)

# 날개막: x 0~4.9m, z -2.2~0.9m (아래가 v=0)
sys.argv[1:] = ["/tmp"]
from wyvern_body import ELBOW, FINGER, V, WRIST          # noqa: E402
W, H = 1536, 1024
draw_w, draw_h = W * 2, H * 2
im = Image.new("L", (draw_w, draw_h))
dr = ImageDraw.Draw(im)
px = lambda p: (p[0] / 4.9 * draw_w, (1 - (p[1] + 2.2) / 3.1) * draw_h)
hip = np.array([.235, -1.02])
flat = lambda p: np.array([p[0], p[2]])
lines = [np.array([flat(WRIST) + (flat(a) - flat(WRIST)) * t for t in np.linspace(0, 1, 12)] + [flat(a) + (flat(b) - flat(a)) * t for t in np.linspace(.08, 1, 12)]) for a, b in FINGER]
lines.append(np.array([flat(ELBOW) + (hip - flat(ELBOW)) * t for t in np.linspace(0, 1, 24)]))
lines.append(np.array([np.array([.27, .10]) + (hip - [.27, .10]) * t for t in np.linspace(0, 1, 24)]))


def vein(p, way, wide, left, depth):
    while left > 0 and wide > .7:
        way = way + g.normal(0, .13)
        q = p + np.array([np.cos(way), np.sin(way)]) * .030
        dr.line([px(p), px(q)], fill=int(min(255, 90 + wide * 22)), width=max(1, round(wide)))
        p, wide, left = q, wide * .965, left - .030
        if depth < 4 and g.random() < .24:
            vein(p, way + g.choice([-1, 1]) * g.uniform(.45, .95), wide * .62, left * g.uniform(.4, .85), depth + 1)


for a, b in zip(lines[:-1], lines[1:]):
    for near_, other, s in ((a, b, 1), (b, a, -1)):
        for i in range(2, 22, 2):
            p = near_[i]
            along = near_[min(i + 1, 23)] - near_[i - 1]
            across = other[i] - p
            to = along / np.linalg.norm(along) * 1.1 + across / (np.linalg.norm(across) + 1e-6) * g.uniform(.5, 1.0)
            vein(p, np.arctan2(to[1], to[0]), 9.5 * (1 - i / 34), np.linalg.norm(across) * 1.3 + .12, 0)
v = np.asarray(im.resize((W, H), Image.LANCZOS), np.float32) / 255
v = np.clip(v * .75 + gaussian_filter(v, 2.2) * .8, 0, 1)
y, x = np.mgrid[0:H, 0:W]
r = np.random.default_rng(9)
grain = gaussian_filter(r.normal(0, 1, (H, W)), 1.3) * 2.2 + gaussian_filter(r.normal(0, 1, (H, W)), 3.5) * 5
fold = np.sin(np.hypot(x - WRIST[0] / 4.9 * W, y - (1 - (WRIST[2] + 2.2) / 3.1) * H) / 5.2 + gaussian_filter(r.normal(0, 1, (H, W)), 22) * 60) * .5
blot = gaussian_filter(r.normal(0, 1, (H, W)), 26) * 45 + gaussian_filter(r.normal(0, 1, (H, W)), 7) * 7
n = normal(v * .9 + grain * .13 + fold * .10, 3.2, "nearest")
Image.fromarray((np.clip(np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, v, .5 + .2 * blot]), 0, 1) * 255).astype(np.uint8), "RGBA").save(f"{OUT}/wyvern_web.webp", quality=90, exact=True)
