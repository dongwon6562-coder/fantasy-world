"""쉼터 넷의 바닥을 밟힌 흙으로 만든다. 길의 그림(path.png)에 찍으면 풀이 나지 않는다. art/wilds가 path.png를 다시 만들면 한 번 더 돌린다.
/root/gv/bin/python trodden.py"""
import json, os
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); F = os.path.join(HERE, "../../game/wilds/textures/path.png")
im = np.asarray(Image.open(F)).astype(float); px = 2.0; x0, z0 = 64, -1810          # 한 칸 0.5m
g = np.random.default_rng(3)
for name, x, z, yaw, _ in json.load(open(os.path.join(HERE, "camps.json"))):
    c, s = np.cos(yaw), np.sin(yaw)
    ci, cj = int((x - x0) * px), int((z - z0) * px); R = 18
    jj, ii = np.mgrid[cj - R:cj + R + 1, ci - R:ci + R + 1]; dx, dz = ii / px + x0 - x, jj / px + z0 - z
    lx, lz = c * dx - s * dz, s * dx + c * dz                                        # 쉼터의 좌표. 앞이 +z
    a = np.arctan2(lz, lx); wob = .45 * np.sin(3 * a + g.uniform(0, 6)) + .3 * np.sin(5 * a + g.uniform(0, 6))
    d = np.minimum(np.hypot(lx, lz + .3) - 3.3 - wob, np.hypot(lx - 3.5, lz - 2.95) - 1.5)      # 불 둘레와 가게의 깔개
    v = np.clip(1 - (d + .4) / 1.5, 0, 1) * .80 * 255
    im[jj, ii] = np.maximum(im[jj, ii], v)
Image.fromarray(np.clip(im + .5, 0, 255).astype(np.uint8), "L").save(F)
