"""주민과 동물의 초상: faces_views.gd가 찍은 얼굴을 갈색 펜과 연한 물감의 스케치로 바꿔 한 장에 모은다.

python faces.py <찍은 폴더> <그림을 둘 폴더> [add]      add는 이미 있는 faces.webp의 맨 뒤에 새 줄로 덧붙인다
출력: faces.webp(투명한 바탕, 한 칸 200, 가로 8칸), faces.json(이름마다 칸 번호. 게임에서는 notebook/face.gd의 ORDER와 차례가 같아야 한다)
"""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image

SRC, OUT = sys.argv[1:3]
CELL, ACROSS, BIG = 200, 8, 640
rng = np.random.default_rng(3)
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
Y, X = np.mgrid[0:BIG, 0:BIG].astype(np.float32)
r = lambda n: cv2.resize(rng.normal(0, 1, (n, n)).astype(np.float32), (BIG, BIG), interpolation=cv2.INTER_CUBIC)
bend, grain, wash_ = [r(26) * 1.6, r(26) * 1.6], r(320), r(9)


def lines(g, s, k, sharp, floor):
    """굵기가 다른 두 흐림의 차이로 선을 뽑는다(XDoG)."""
    d = blur(g, s) * (1 + k) - blur(g, s * 1.7) * k
    return np.clip(np.where(d > floor, 1, 1 + np.tanh(sharp * (d - floor))), 0, 1)


def sketch(path):
    a = np.array(Image.open(path).convert("RGB")).astype(np.float32) / 255
    body = np.clip(blur((a.min(-1) < .985).astype(np.float32), 1.2) * 1.6 - .3, 0, 1)
    g = a @ np.array([.3, .59, .11], np.float32)
    lo, hi = np.percentile(g[body > .5], [2, 97])
    hi = min(hi, np.percentile(g[body > .5], 60) * 1.35)          # 흰 머릿수건 때문에 얼굴이 검게 뭉치지 않게 한다
    g = np.where(body > .5, np.clip((g - lo) / (hi - lo), 0, 1), 1)
    g = np.clip(g, 0, 1) ** .8
    flat = cv2.bilateralFilter(g.astype(np.float32), 9, .16, 7)
    pen = 1 - lines(flat, 1.5, 14., 5., .60) * (1 - .35 * (1 - lines(flat, 3.2, 12, 4, .55)))
    pen = cv2.remap(pen, X + bend[0], Y + bend[1], cv2.INTER_LINEAR)
    tone = blur(flat, 3)
    for angle, level, gap, power in ((52, .56, 7.5, .5), (52, .36, 7.5, .6), (-35, .22, 8.5, .6)):       # 어두울수록 빗금이 겹친다
        t = np.radians(angle)
        s = (X * np.cos(t) + Y * np.sin(t) + bend[0] * 2.2) / gap
        line = np.clip(1.25 - np.abs(s - np.round(s)) * gap / 1.05, 0, 1)
        pen = np.maximum(pen, line * np.clip((level - tone) * 7, 0, 1) * power)
    pen = np.clip(pen * (.92 + .10 * grain), 0, 1) * body
    rim = np.clip(np.abs(cv2.Laplacian(blur(body, 1.6), cv2.CV_32F)) * 9, 0, 1)
    pen = np.maximum(pen, rim * .85)
    color = blur(cv2.bilateralFilter(a.astype(np.float32), 9, .2, 9), 5)
    color = np.clip(color * .86 + .15, 0, 1)
    grey = color.mean(-1, keepdims=True)
    color = np.clip(grey + (color - grey) * .85, 0, 1)
    # 어깨 아래는 붓질이 끝나듯 흐려진다
    low = np.clip((BIG * (.93 + .015 * bend[0]) - Y) / (BIG * .20), 0, 1) * np.clip(np.minimum(X, BIG - X) / 40, 0, 1)
    wet = np.clip(body * low * (.62 + .10 * wash_), 0, 1)
    ink = pen * np.clip(low * 1.7, 0, 1)
    alpha = 1 - (1 - ink) * (1 - wet)
    sepia = np.array([.20, .125, .075], np.float32)
    rgb = (sepia * ink[..., None] + color * (wet * (1 - ink))[..., None]) / np.maximum(alpha, 1e-3)[..., None]
    out = np.dstack([rgb, alpha])
    pre = np.dstack([rgb * alpha[..., None], alpha])
    small = cv2.resize(pre, (CELL, CELL), interpolation=cv2.INTER_AREA)
    small[..., :3] /= np.maximum(small[..., 3:], 1e-3)
    return np.clip(small, 0, 1), out


if __name__ == "__main__":
    names = sorted(f[:-4] for f in os.listdir(SRC) if f.endswith(".png"))
    rows = -(-len(names) // ACROSS)
    page = np.zeros((rows * CELL, ACROSS * CELL, 4), np.float32)
    start = 0
    if "add" in sys.argv:
        old = np.array(Image.open(f"{OUT}/faces.webp").convert("RGBA")).astype(np.float32) / 255
        start = old.shape[0] // CELL * ACROSS
        page = np.concatenate([old, page])
        names = [None] * start + names
    for i, n in enumerate(names):
        if n is None:
            continue
        page[i // ACROSS * CELL:(i // ACROSS + 1) * CELL, i % ACROSS * CELL:(i % ACROSS + 1) * CELL] = sketch(f"{SRC}/{n}.png")[0]
    Image.fromarray((page * 255).astype(np.uint8), "RGBA").save(f"{OUT}/faces.webp", quality=90, method=6)
    json.dump({n: i for i, n in enumerate(names) if n}, open(f"{OUT}/faces.json", "w"), indent="\t")
    print(len(names), page.shape, os.path.getsize(f"{OUT}/faces.webp") // 1024, "KB")
