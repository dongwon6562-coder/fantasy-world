"""기와지붕 한 장 그림: 한 변에 여덟 줄, 여덟 장씩. 이어 붙여도 티가 나지 않는다. (gv 파이썬)

python pictures.py
"""
import os

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../game/city/textures")
N, K = 1024, 8                       # 그림의 크기, 기와의 수


def main():
    rng = np.random.default_rng(4)
    y, x = np.mgrid[0:N, 0:N] / N * K
    row = np.floor(y).astype(int)
    shift = (row % 2) * .5
    col = np.floor(x + shift).astype(int) % K
    u, v = (x + shift) % 1 - .5, y % 1          # v = 0이 위(겹친 쪽), 1이 아래 끝
    jit = rng.normal(0, 1, (K, K, 4))
    j = jit[row, col]
    edge = .5 - np.abs(u + j[..., 0] * .012)
    tip = 1 - v - .06 * np.clip(1 - edge / .16, 0, 1) - .03 * (1 + j[..., 1] * .5)
    body = np.clip(edge / .035, 0, 1) * np.clip(tip / .03, 0, 1)
    arch = np.sqrt(np.clip(1 - (u / .5) ** 2, 0, 1))
    noise = lambda s, seed: (lambda a: (a - a.mean()) / a.std())(gaussian_filter(np.random.default_rng(seed).normal(size=(N, N)), s, mode="wrap"))
    h = body * (.45 * arch + .55 * v + .05 * j[..., 2]) + .012 * noise(2, 1) + .03 * noise(9, 2)
    base = np.array([.40, .200, .130])
    tone = np.clip(1 + .17 * jit[..., 3], .6, 1.5)[row, col]
    warm = (1 + .045 * jit[..., :3])[row, col]
    a = base * tone[..., None] * warm
    old = (jit[..., 1] > 1.35)[row, col]
    a = np.where(old[..., None], np.array([.27, .22, .19]) * tone[..., None], a)
    a = a * (1 + .10 * noise(1.2, 3) + .10 * noise(14, 4))[..., None]
    lichen = np.clip(noise(11, 5) * .8 + noise(3, 6) * .5 - 1.35, 0, 1)[..., None]
    a = a * (1 - lichen * .7) + np.array([.36, .35, .24]) * lichen * .7
    streak = np.clip(noise((30, 3), 7) - .7, 0, 1)[..., None] * .35
    a = a * (1 - streak)
    ao = np.clip(gaussian_filter(body, 5, mode="wrap") * 1.15 - .15, .15, 1) * (.55 + .45 * np.clip(v * 3, 0, 1))
    a = a * (.45 + .55 * body)[..., None]
    srgb = np.where(a < .0031308, a * 12.92, 1.055 * np.clip(a, 0, 1) ** (1 / 2.4) - .055)
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 11
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 11
    n = np.stack([-gx, gy, np.ones_like(gx)], -1)       # 초록은 그림의 위쪽이 +
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    rough = np.clip(.78 + .06 * noise(3, 8) + .1 * lichen[..., 0], 0, 1)
    os.makedirs(OUT, exist_ok=True)
    save = lambda p, q, name, **k: Image.fromarray((np.clip(p, 0, 1) * 255).round().astype(np.uint8), q).save(f"{OUT}/{name}.webp", method=4, **k)
    save(srgb, "RGB", "roofing", quality=90)
    save(np.dstack([n[..., :2] * .5 + .5, rough, ao]), "RGBA", "roofing_n", quality=92, exact=True)
    for name in ("roofing", "roofing_n"):
        with open(f"{OUT}/{name}.webp.import", "w") as f:
            f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=true\nmipmaps/generate=true\n')


if __name__ == "__main__":
    main()
