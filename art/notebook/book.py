"""펼친 가죽 수첩, 책갈피, 짧은 펜 그림들.

python book.py <그림을 둘 폴더>
출력: book.webp(가죽 표지와 두 쪽), tab.webp(천 책갈피), marks.webp(가로로 늘어선 펜 그림: 잎, 빈 잎, 칸, 표시한 칸, 핀, 나, 별, 밑줄)
"""
import sys

import cv2
import numpy as np
from PIL import Image

OUT = sys.argv[1]
W, H = 1728, 1024                 # 화면의 641 x 380 포인트
rng = np.random.default_rng(8)
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)


def noise(scale, octaves=3, w=W, h=H):
    out, amp = np.zeros((h, w), np.float32), 1.
    for _ in range(octaves):
        g = rng.normal(0, 1, (int(h / scale) + 3, int(w / scale) + 3)).astype(np.float32)
        out += amp * cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC)
        amp, scale = amp * .5, max(scale / 2, 1)
    return out


def box(x0, y0, x1, y1, r):
    """둥근 네모까지의 거리. 안쪽이 음수."""
    cx, cy, hx, hy = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
    qx, qy = np.abs(X - cx) - hx, np.abs(Y - cy) - hy
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def lit(height, strength):
    """높낮이에 왼쪽 위의 빛을 비춘다."""
    gy, gx = np.gradient(height)
    n = np.dstack([-gx * strength, -gy * strength, np.ones_like(height)])
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    l = np.array([-.42, -.55, .72], np.float32)
    return np.clip(n @ (l / np.linalg.norm(l)), 0, 1)


def leather():
    cells = np.zeros((H, W), np.float32) + 9
    pts = rng.uniform([0, 0], [W, H], (26000, 2)).astype(int)
    seed = np.ones((H, W), np.uint8)
    seed[pts[:, 1], pts[:, 0]] = 0
    d = cv2.distanceTransform(seed, cv2.DIST_L2, 5)
    grain = blur(np.clip(d, 0, 9), 1.)
    edge = box(6, 6, W - 6, H - 6, 34)
    height = -grain * .32 + noise(240, 3) * 5 + np.minimum(-edge, 16) * .9
    shade = lit(height, .55)
    worn = np.clip(noise(120, 4) * .22 + np.exp(-np.abs(edge) / 14) * .7, 0, 1)
    base = np.array([.33, .175, .085]) * (1 - worn[..., None]) + np.array([.60, .38, .21]) * worn[..., None]
    c = base * (.35 + 1.0 * shade[..., None]) + (np.clip(shade - .82, 0, 1) ** 1.5 * 1.2)[..., None]
    # 가장자리의 바느질
    path = np.abs(box(24, 24, W - 24, H - 24, 24))
    along = np.where((Y < 40) | (Y > H - 40), X, Y)
    stitch = np.clip(2.6 - path, 0, 1) * np.clip(8.5 - np.abs((along % 25) - 12.5), 0, 1)
    groove = np.clip(1 - path / 7, 0, 1)
    c *= (1 - .5 * groove)[..., None]
    c = c * (1 - stitch[..., None]) + np.array([.80, .66, .44]) * stitch[..., None]
    return c, np.clip(.5 - edge, 0, 1)


def pages():
    mid = W / 2
    c, a = leather()
    for side in (-1, 1):
        u = (X - mid) * side                    # 가운데에서 바깥으로
        x1 = W / 2 - 40
        for k in range(9, -1, -1):              # 아래에 겹친 낱장들
            out = x1 - 14 + k * 1.9 + noise(300, 1) * .5
            top, low = 40 + 9 - k * 0.9, H - 40 - 12 + k * 1.5
            part = (u >= 0) & (u < out) & (Y > top) & (Y < low)
            tone = .80 - .05 * (k % 3) - .016 * k
            c[part] = np.array([.93, .84, .67]) * tone
            rim = part & ((out - u < 1.4) | (low - Y < 1.4))
            c[rim] *= .62
        fibre = noise(3, 2) * .010 + blur(rng.normal(0, 1, (H, W)).astype(np.float32), .7) * .012
        stain = np.clip(noise(330, 3) - .95, 0, 1) * .8
        bend = np.clip(u / (W / 2), 0, 1)
        # 가운데로 갈수록 종이가 말려 들어간다
        shade = 1 - .60 * np.exp(-u / 17) - .20 * np.exp(-u / 80) + .05 * np.exp(-((u - 190) / 120) ** 2) - (.03 if side > 0 else .055) * bend ** 3
        paper = np.array([.935, .865, .715]) * (1 + fibre + noise(210, 3) * .013)[..., None]
        paper *= 1 - stain[..., None] * np.array([.05, .085, .13])
        out = x1 - 16 + noise(60, 2) * .7
        near = np.minimum(np.minimum(out - u, Y - 50), H - 54 - Y)
        paper *= 1 - np.exp(-np.clip(near, 0, None) / 24)[..., None] * np.array([.10, .15, .22])
        paper *= np.clip(shade, 0, 1.05)[..., None]
        part = np.clip(near + .5, 0, 1)[..., None] * (u >= 0)[..., None]
        c = c * (1 - part) + paper * part
        for x, y, r in ((.62, .84, 34), (.80, .13, 20)) if side > 0 else ((.70, .10, 26),):        # 물 얼룩
            d = np.hypot(u - x * W / 2, Y - y * H) + noise(40, 2) * 3
            ring = np.exp(-((d - r) / 3.2) ** 2) * .07 + (d < r) * .02
            c *= 1 - ring[..., None] * np.array([.7, 1, 1.3]) * part
    # 책등의 실
    for y in np.linspace(120, H - 120, 5):
        t = np.clip(2.4 - np.abs(X - mid), 0, 1) * np.clip(30 - np.abs(Y - y), 0, 1)
        c = c * (1 - t[..., None]) + np.array([.82, .72, .55]) * t[..., None] * .8
    c = np.clip(c, 0, 1)
    save("book", np.dstack([c, a]), 90)


def tab():
    """천으로 만든 책갈피. 색은 게임에서 곱한다."""
    w, h = 176, 148
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    weave = .5 + .5 * np.sin(x * 1.25) * np.sin(y * 1.25)
    c = .80 + .13 * weave + noise(40, 3, w, h) * .025
    c *= 1 - .45 * np.exp(-x / 13)
    edge = np.minimum(np.minimum(y - 4, h - 5 - y), w - 6 - x) + noise(6, 2, w, h) * .6
    stitch = np.clip(1.6 - np.abs(edge - 10), 0, 1) * (np.where(edge == np.minimum(edge, w - 6 - x), x + y, x) % 13 < 8)
    c = c * (1 - .35 * stitch)
    c *= 1 - .3 * np.exp(-np.clip(edge, 0, None) / 4)
    save("tab", np.dstack([np.clip(c, 0, 1)] * 3 + [np.clip(edge + .5, 0, 1)]), 90)


def marks():
    n, s, k = 8, 96, 4
    page = np.zeros((s, s * n), np.float32)
    fill = np.zeros((s, s * n), np.float32)

    def pen(i, pts, wide=5., closed=False, to=page):
        c = np.zeros((s * k, s * k), np.uint8)
        p = np.asarray(pts, float) * k
        cv2.polylines(c, [np.round(p * 16).astype(np.int32).reshape(-1, 1, 2)], closed, 255, int(wide * k), cv2.LINE_AA, 4)
        to[:, i * s:(i + 1) * s] = np.maximum(to[:, i * s:(i + 1) * s], cv2.resize(c, (s, s), interpolation=cv2.INTER_AREA) / 255)

    def full(i, pts):
        c = np.zeros((s * k, s * k), np.uint8)
        cv2.fillPoly(c, [np.round(np.asarray(pts, float) * k * 16).astype(np.int32).reshape(-1, 1, 2)], 255, cv2.LINE_AA, 4)
        fill[:, i * s:(i + 1) * s] = np.maximum(fill[:, i * s:(i + 1) * s], cv2.resize(c, (s, s), interpolation=cv2.INTER_AREA) / 255)

    t = np.linspace(0, 1, 30)
    half = np.c_[48 + 25 * np.sin(np.pi * t ** .8), 84 - 72 * t]
    leaf = np.vstack([half, np.c_[96 - half[:, 0], half[:, 1]][::-1]])
    for i in (0, 1):
        pen(i, leaf, 3.6, True)
        pen(i, [(48, 92), (48.6, 60), (47.6, 26)], 3)
        for y in (68, 53, 39):
            for e in (-1, 1):
                pen(i, [(48, y), (48 + e * 13, y - 11)], 2)
    full(0, leaf)
    square = [(18, 20), (76, 17), (79, 77), (17, 79)]
    for i in (2, 3):
        pen(i, square, 4.4, True)
    pen(3, [(26, 47), (43, 67), (60, 36), (90, 6)], 8)
    a = np.linspace(np.pi * .82, np.pi * 2.18, 30)
    pin = np.vstack([np.c_[48 + 25 * np.cos(a), 36 + 25 * np.sin(a)], [(48, 90)]])
    pen(4, pin, 4.4, True)
    full(4, pin)
    b = np.linspace(0, 6.4, 24)
    pen(4, np.c_[48 + 8.5 * np.cos(b), 36 + 8.5 * np.sin(b)], 4)
    arrow = [(48, 8), (78, 82), (48, 66), (18, 82)]
    pen(5, arrow, 5, True)
    full(5, arrow)
    star = [(48 + (40 if i % 2 == 0 else 16) * np.sin(i * np.pi / 5), 50 - (40 if i % 2 == 0 else 16) * np.cos(i * np.pi / 5)) for i in range(10)]
    pen(6, star, 4, True)
    full(6, star)
    pen(7, [(10, 50), (30, 46), (55, 52), (86, 47)], 4)
    ink = np.array([.19, .115, .07])
    paints = [(.42, .53, .22), (1, 1, 1), (1, 1, 1), (1, 1, 1), (.74, .20, .13), (.16, .34, .55), (.87, .64, .20), (1, 1, 1)]
    out = np.zeros((s, s * n, 4), np.float32)
    for i, paint in enumerate(paints):
        part = slice(i * s, (i + 1) * s)
        p, f = page[:, part], fill[:, part] * (.86 + .10 * noise(20, 2, s, s))
        a = 1 - (1 - p) * (1 - np.clip(f, 0, 1))
        out[:, part, :3] = (ink * p[..., None] + np.array(paint) * (np.clip(f, 0, 1) * (1 - p))[..., None]) / np.maximum(a, 1e-3)[..., None]
        out[:, part, 3] = a
    out[..., :3][out[..., 3] < .004] = ink
    save("marks", out, 95)


def save(name, a, quality):
    im = Image.fromarray(np.clip(a * 255 + .5, 0, 255).astype(np.uint8), "RGBA")
    im.save(f"{OUT}/{name}.webp", quality=quality, method=6, exact=True)
    print(name, im.size)


pages(), tab(), marks()
