"""양털의 이어지는 무늬: 작은 곱슬을 겹쳐 그려 높이를 만들고, R,G에 기울기, B에 밝기를 넣는다.   /root/gv/bin/python wool_tile.py ../../game/beasts/textures/wool.webp"""
import sys

import cv2
import numpy as np
from PIL import Image

N = 1024; rng = np.random.default_rng(3); h = np.zeros((N, N), np.float32); t = np.linspace(0, 1, 26)
for i in range(5200):
    lift = i / 5200; c = rng.uniform(0, N, 2); a = rng.uniform(0, 6.28); r = rng.uniform(13, 30); w = a + t * rng.uniform(3.5, 6.5) * rng.choice([-1, 1]); p = c + np.stack([np.cos(w), np.sin(w)], -1) * (r * (1 - .55 * t))[:, None] + np.outer(t, rng.normal(0, 22, 2)); lo, hi = p.min(0) - 8, p.max(0) + 8
    for dx in (-N, 0, N):
        for dy in (-N, 0, N):
            if hi[0] + dx < 0 or lo[0] + dx > N or hi[1] + dy < 0 or lo[1] + dy > N: continue
            q = ((p + (dx, dy)) * 16).astype(np.int32).reshape(-1, 1, 2); tone = .30 + .55 * lift + rng.uniform(-.1, .1)
            for wide, k in ((7, .62), (5, .85), (2, 1.)): cv2.polylines(h, [q], False, float(tone * k), wide, cv2.LINE_AA, 4)
b = cv2.copyMakeBorder(h, 32, 32, 32, 32, cv2.BORDER_WRAP); soft = cv2.GaussianBlur(b, (0, 0), 1.6); low = cv2.GaussianBlur(b, (0, 0), 14); d = soft - .6 * low; gx, gy = cv2.Sobel(d, cv2.CV_32F, 1, 0)[32:-32, 32:-32], cv2.Sobel(d, cv2.CV_32F, 0, 1)[32:-32, 32:-32]; lum = np.clip(.5 + (soft - low)[32:-32, 32:-32] * 1.5, 0, 1)
im = np.stack([.5 - gx * 1.1, .5 - gy * 1.1, lum], -1); im = cv2.resize(np.float32(np.clip(im, 0, 1)), (512, 512), interpolation=cv2.INTER_AREA); Image.fromarray(np.uint8(im * 255)).save(sys.argv[1], quality=90)
