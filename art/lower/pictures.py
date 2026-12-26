"""아랫마을에만 있는 그림: 밀 이삭 카드, 배춧잎, 볏짚.

/root/bv/bin/python pictures.py
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../alley"))
import textures as T   # noqa: E402
from geo import fbm   # noqa: E402

T.T = os.path.join(HERE, "../../game/lower/textures")


def normal(h, depth):
    gy, gx = np.gradient(h)
    n = np.stack([-gx * depth, gy * depth, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 127.5 + 127.5


def wheat():
    """네 칸. 칸마다 밀 줄기 한 줌, 고개 숙인 이삭과 까끄라기."""
    S, W, H = 4, 1024, 512
    im = Image.new("RGB", (W * S, H * S), (150, 118, 58))
    al = Image.new("L", im.size, 0)
    d, a = ImageDraw.Draw(im), ImageDraw.Draw(al)
    rng = np.random.default_rng(5)

    def line(p, w, c):
        p = [tuple(q) for q in p]
        d.line(p, fill=c, width=w, joint="curve")
        a.line(p, fill=255, width=w, joint="curve")
    tone = lambda base, k: tuple(int(np.clip(v * k, 0, 255)) for v in base)
    for cell in range(4):
        x0, cw = cell * W * S / 4, W * S / 4
        for i in range(19):
            root = x0 + cw * rng.uniform(.20, .80)
            top = np.array([np.clip(root + cw * rng.normal(0, .14), x0 + cw * .12, x0 + cw * .88), H * S * rng.uniform(.10, .34)])
            bend = rng.normal(0, .05) * cw
            t = np.linspace(0, 1, 16)
            k = .62 + .55 * i / 19
            xs = root + (top[0] - root) * t ** 1.4 + bend * np.sin(t * np.pi)
            ys = H * S - (H * S - top[1]) * t
            line(np.stack([xs, ys], -1), 7, tone((172, 142, 74), k * rng.uniform(.85, 1.1)))
            if rng.random() < .8:             # 잎
                q = rng.uniform(.2, .6)
                p = np.array([np.interp(q, t, xs), np.interp(q, t, ys)])
                s, u = rng.choice([-1, 1]), np.linspace(0, 1, 9)
                line(np.stack([np.clip(p[0] + s * u * cw * .16, x0 + 12, x0 + cw - 12), p[1] - 200 * u + 260 * u ** 2.2], -1), 11, tone((165, 140, 70), k * .85))
            side = np.sign(rng.normal()) or 1
            nod, n = rng.uniform(.2, .9) * side, 11
            p, ang = top.copy(), -np.pi / 2 + (xs[-1] - xs[-3]) / 200
            for j in range(n):                # 이삭의 낟알
                w = 15 * np.sin(np.pi * (j + 1.4) / (n + 1.8)) ** .6 + 4
                c = tone((214, 172, 86), k * rng.uniform(.82, 1.12))
                for s in (-1, 1):
                    nx, ny = -np.sin(ang) * s, np.cos(ang) * s
                    m = p + np.array([nx, ny]) * w * .62
                    f = np.array([np.cos(ang + s * .42), np.sin(ang + s * .42)])
                    for wide, col in ((int(w * 1.05), tone(c, .72)), (int(w * .7), c)):
                        line([m - f * 9, m + f * 15], max(3, wide), col)
                    e = m + np.array([np.cos(ang + s * .22), np.sin(ang + s * .22)]) * rng.uniform(80, 130)
                    e[0] = np.clip(e[0], x0 + 8, x0 + cw - 8)
                    line([m, e], 3, tone((226, 190, 108), k))
                ang += nod / n
                p = p + np.array([np.cos(ang), np.sin(ang)]) * 19
    im, al = im.resize((W, H), Image.LANCZOS), al.resize((W, H), Image.LANCZOS)
    rgb, m = np.asarray(im, np.float32), np.asarray(al, np.float32)
    T.save("wheat", np.dstack([np.concatenate([T.bleed(rgb[:, :512], m[:, :512]), T.bleed(rgb[:, 512:], m[:, 512:])], 1), np.clip(m * 1.35, 0, 255)]), 88, True, True)


def cabbage():
    n = 512
    v, u = np.mgrid[0:1:n * 1j, 0:1:n * 1j]           # u 폭, v 0이 끝, 1이 밑동
    x, t = (u - .5) * 2, 1 - v
    vein = np.exp(-(np.abs(x) / (.055 * (1.15 - t) + .008)) ** 2)
    for i in range(9):
        b = .05 + i * .10
        for s in (-1, 1):
            y = b + (s * x) * (.55 + .2 * i / 9) - .16 * x * x
            vein = np.maximum(vein, .62 * np.exp(-(np.abs(t - y) / .010) ** 1.3) * (s * x > 0) * np.clip(1.1 - np.abs(x), 0, 1))
    bump = fbm(u * 9, v * 9, 3, 4)
    base = np.array([92, 128, 62.]) * (1 + .22 * bump)[..., None]
    base = base * (1 - .30 * np.clip(.5 - t, 0, 1))[..., None] + np.array([26, 20, 30]) * (np.clip(np.abs(x) - .55, 0, 1) * 1.2 + np.clip(t - .75, 0, 1))[..., None]
    rgb = base * (1 - .75 * vein[..., None]) + np.array([188, 204, 152.]) * .75 * vein[..., None]
    T.save("cabbage", np.dstack([rgb, np.full((n, n), 255.)]), 88, False)
    h = gaussian_filter(bump * 5 + vein * 5, 1.2)
    N = normal(h, 1.6)
    T.save("cabbage_n", np.dstack([N[..., 0], N[..., 1], np.full((n, n), 150.), 225 - 40 * np.clip(-bump, 0, 1)]), 90, True)


def straw():
    S, n = 2, 1024
    rng = np.random.default_rng(8)
    im, hi = Image.new("RGB", (n * S, n * S), (84, 62, 30)), Image.new("L", (n * S, n * S), 10)
    d, g = ImageDraw.Draw(im), ImageDraw.Draw(hi)
    for i in range(15000):
        z = i / 15000
        x, y = rng.uniform(0, n * S, 2)
        a = np.pi / 2 + rng.normal(0, .42)
        l = rng.uniform(90, 330)
        k = (.45 + .65 * z) * rng.uniform(.8, 1.12)
        c = tuple(int(min(255, v * k)) for v in ((205, 166, 88), (188, 150, 80), (212, 182, 112))[rng.integers(3)])
        w = int(rng.integers(4, 9))
        bend = rng.normal(0, 18)
        for ox in (-n * S, 0, n * S):          # 이어 붙여도 티가 나지 않게
            for oy in (-n * S, 0, n * S):
                p = [(x + ox + np.cos(a) * l * (s - .5) + bend * np.sin(s * np.pi), y + oy + np.sin(a) * l * (s - .5)) for s in np.linspace(0, 1, 5)]
                if max(q[0] for q in p) < 0 or min(q[0] for q in p) > n * S or max(q[1] for q in p) < 0 or min(q[1] for q in p) > n * S:
                    continue
                d.line(p, fill=c, width=w)
                g.line(p, fill=int(30 + 220 * z), width=w)
    im, hi = im.resize((n, n), Image.LANCZOS), hi.resize((n, n), Image.LANCZOS)
    h = np.asarray(hi, np.float32) / 255
    T.save("straw", np.asarray(im, np.float32), 86)
    N = normal(gaussian_filter(h, .8, mode="wrap") * 6, .7)
    ao = np.clip(.45 + .75 * gaussian_filter(h, 2, mode="wrap"), 0, 1) * 255
    T.save("straw_n", np.dstack([N[..., 0], N[..., 1], np.full((n, n), 205.), ao]), 90, True)


if __name__ == "__main__":
    os.makedirs(T.T, exist_ok=True)
    wheat(), cabbage(), straw()
