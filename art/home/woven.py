"""리네트의 천과 군터의 유약에 쓸 그림을 그린다. 무늬는 실 한 올씩 놓아 짠 것처럼 만든다.

/root/bv/bin/python woven.py      game/home/textures/{starrug,tapestry,plate,glaze,brass}.webp 와 _n
"""
import os
import sys

import numpy as np
from scipy.ndimage import gaussian_filter, zoom

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../alley"))
import textures as tex   # noqa: E402

tex.T = os.path.join(HERE, "../../game/home/textures")
RED, BLUE, GOLD, CREAM, GREEN, DARK = (np.array(c, float) for c in ((.46, .105, .075), (.085, .135, .235), (.70, .46, .16), (.74, .66, .50), (.17, .24, .12), (.075, .055, .05)))


def wave(rng, h, w, s):
    a = gaussian_filter(rng.standard_normal((h, w)), s, mode="wrap")
    return a / a.std()


def normal(H, k, rough, ao):
    gy, gx = np.gradient(H)
    N = np.stack([-gx * k, gy * k, np.ones_like(gx)], -1)
    N /= np.linalg.norm(N, axis=-1, keepdims=True)
    return np.dstack([N[..., :2] * .5 + .5, np.broadcast_to(rough, H.shape), np.broadcast_to(ao, H.shape)])


def weave(picture, k, seed, knots):
    """picture는 한 칸이 실 한 올. knots면 짧은 털, 아니면 가로로 누운 씨실."""
    rng = np.random.default_rng(seed)
    h, w = picture.shape[:2]
    # 물들인 실은 한 타래마다 빛깔이 조금씩 다르다. 가로로 이어진 얼룩(abrash)도 그래서 생긴다
    lot = np.repeat(rng.normal(0, .035, (h // 9 + 1, 1)), 9, 0)[:h] + rng.normal(0, .075, (h, w))
    c = picture * (1 + lot + .05 * wave(rng, h, w, (22, 30)))[..., None]
    c = np.repeat(np.repeat(c, k, 0), k, 1)
    H_, W_ = h * k, w * k
    y, x = np.mgrid[:H_, :W_]
    if knots:
        jx, jy = zoom(rng.normal(0, .9, (h, w)), k, order=1), zoom(rng.normal(0, .9, (h, w)), k, order=1)
        u, v = ((x + jx) % k + .5) / k * 2 - 1, ((y + jy) % k + .5) / k * 2 - 1
        up = np.sqrt(np.clip(1 - .62 * (u * u + v * v), 0, 1)) + .16 * wave(rng, H_, W_, .8)
    else:
        over = ((x // k) % 2 * .5)
        v = ((y / k + over) % 1) * 2 - 1
        u = (x % k + .5) / k * 2 - 1
        up = np.sqrt(np.clip(1 - .75 * v * v, 0, 1)) * (1 - .22 * u * u) + .07 * wave(rng, H_, W_, (.6, 2.2))
    ao = np.clip(.45 + .62 * up, .3, 1)
    c = np.clip(c * (.80 + .24 * up)[..., None], 0, 1)
    return c, normal(up * 1.0, 1.1, .93, ao)


def geometric(h, w, y, x):
    """가운데에서 잰 칸 거리로 그리는 별무늬 깔개."""
    c = np.empty((h, w, 3))
    c[:] = RED
    ay, ax = np.abs(y), np.abs(x)
    d = lambda cy, cx: (np.abs(y - cy), np.abs(x - cx))

    def star(cy, cx, r, a, b_, inner):
        p, q = d(cy, cx)
        box, dia = np.maximum(p, q), p + q
        s = (box <= r * .72) | (dia <= r)
        c[s] = a
        s = (box <= r * .56) | (dia <= r * .78)
        c[s] = b_
        s = (box <= r * .30) | (dia <= r * .42)
        c[s] = inner
        c[(p <= .6) & (q <= .6)] = DARK
        for t in (0, 1):                                      # 여덟 갈래 사이의 가는 선
            m = (p <= .6, q <= .6)[t] & (dia <= r * .78) & (dia > r * .42)
            c[m] = a
    # 바탕의 작은 꽃점
    m = ((y.astype(int) // 1 + 400) % 14 == 0) & ((x.astype(int) + 400 + ((y.astype(int) + 400) // 14 % 2) * 7) % 14 == 0)
    for dy, dx in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
        c[np.roll(np.roll(m, dy, 0), dx, 1)] = GOLD
    for k, (a, b_, i) in zip((-1, 0, 1), ((BLUE, CREAM, RED), (CREAM, BLUE, GOLD), (BLUE, CREAM, RED))):
        dia = np.maximum(np.abs(y - k * 58) * 1.0, 0) + ax * 1.15       # 계단처럼 깎은 큰 마름모
        step = np.floor(dia / 3) * 3
        c[step <= 45], c[step <= 42], c[step <= 36] = DARK, GOLD, (BLUE if k == 0 else GREEN)
        star(k * 58, 0, 23, a, b_, i)
    for sy in (-1, 1):
        for sx in (-1, 1):
            star(sy * 29, sx * 44, 10, GOLD, BLUE, CREAM)
            star(sy * 88, sx * 44, 10, GOLD, BLUE, CREAM)
    # 테두리 세 겹
    e = np.minimum(h / 2 - ay, w / 2 - ax)
    side = (h / 2 - ay) < (w / 2 - ax)
    along = np.where(side, x, y)
    c[e < 23] = DARK
    c[e < 22] = CREAM
    t = np.abs((along + 400) % 8 - 4)
    c[(e < 22) & (e >= 18) & (t < e - 17.5)] = RED
    c[e < 18] = DARK
    c[e < 17] = BLUE
    t = np.abs((along + 408) % 16 - 8)
    k = np.abs(e - 11.5)
    c[(e < 17) & (e >= 6) & (t + k < 6.5)] = GOLD
    c[(e < 17) & (e >= 6) & (t + k < 4.5)] = RED
    c[(e < 17) & (e >= 6) & (t + k < 1.6)] = CREAM
    c[(e < 17) & (e >= 6) & (np.abs(t - 8) + k < 2.2)] = CREAM
    c[e < 6] = DARK
    c[e < 5] = GOLD
    c[(e < 5) & (e >= 1) & ((along + e + 400) % 6 < 3)] = RED
    c[e < 1.5] = DARK
    return c


FINE = 2                         # 벽걸이는 실이 이만큼 더 가늘다


def night(h, w):
    """벽걸이: 마을 위로 별 하나가 떨어지는 밤."""
    rng = np.random.default_rng(4)
    y, x = np.mgrid[:h * FINE, :w * FINE] / FINE
    c = np.empty((h * FINE, w * FINE, 3))
    band = np.floor(y / 15 + .7 * np.sin(x / 23 + y / 40) + .4 * np.sin(x / 11))      # 물결치는 하늘의 띠
    t = np.clip(band / 10, 0, 1)[..., None]
    c[:] = np.array([.045, .065, .15]) * (1 - t) + np.array([.17, .22, .33]) * t
    c *= (1 + .14 * (band % 2 - .5))[..., None]
    for _ in range(46):
        sy, sx = rng.integers(18, int(h * .55)), rng.integers(20, w - 20)
        p, q = np.abs(y - sy - .25), np.abs(x - sx - .25)
        if rng.random() < .4:
            c[(p + q < 1.6) & (np.minimum(p, q) < .4)] = GOLD
        c[p + q < .8] = CREAM * 1.1
    # 떨어지는 별: 여덟 갈래와 휘어진 꼬리
    sy, sx = h * .33, w * .36
    for i, col in ((0, GOLD), (1, CREAM), (2, np.array([.62, .30, .12]))):
        u = np.clip((x - sx) / (w * .62), 0, 1)
        path = sy - 62 * u**.8 + (i - 1) * (3 + 7 * u)
        m = (np.abs(y - path) < 2.6 * (1 - u) + .4) & (x > sx) & (u < .93 - .12 * i)
        c[m] = col
    p, q = np.abs(y - sy), np.abs(x - sx)
    r, a = np.hypot(y - sy, x - sx), np.arctan2(y - sy, x - sx)
    ray = 7 + 12 * np.abs(np.cos(a * 2))**7 + 6 * np.abs(np.sin(a * 2))**9
    c[r < ray + 1.6], c[r < ray] = np.array([.55, .25, .09]), GOLD * 1.12
    c[r < ray * .55], c[r < 3] = CREAM * 1.12, GOLD
    # 언덕 셋
    for base, amp, f, col, s in ((.60, 9, 34, np.array([.10, .15, .17]), 1), (.70, 7, 25, np.array([.11, .17, .10]), 2.2), (.84, 5, 30, GREEN * .8, .4)):
        top = h * base + amp * np.sin(x / f + s) + amp * .4 * np.sin(x / f * 2.7 + s * 3)
        m = y > top
        c[m] = col * (1 + .16 * ((np.floor((y - top) / 5) % 2)[m] - .5))[:, None]
        c[(y > top) & (y < top + 1.2)] = col * 1.7

    # 집들: 회벽과 나무 뼈대, 불 켜진 창
    def house(cx, base, bw, bh, roof, wall):
        c[(y >= base - bh) & (y < base) & (np.abs(x - cx) < bw)] = wall
        for q_ in (-bw + .5, -bw / 3, bw / 3, bw - .5):
            c[(y >= base - bh) & (y < base) & (np.abs(x - cx - q_) < .8)] = DARK
        for z in (0, bh * .5, bh - 1):
            c[(np.abs(y - base + z + .5) < .8) & (np.abs(x - cx) < bw)] = DARK
        rh = bw * 1.25
        u = (base - bh - y) / rh
        m = (u >= 0) & (u < 1) & (np.abs(x - cx) < (bw + 3) * (1 - u))
        c[m] = roof * (1 + .3 * ((np.floor(y / 2) % 2)[m] - .5))[:, None]
        for q_ in (-bw * .66, bw * .66):
            c[(np.abs(x - cx - q_) < 1.7) & (np.abs(y - base + bh * .75) < 2)] = GOLD * 1.25
        c[(np.abs(x - cx) < 2) & (y < base) & (y > base - bh * .42)] = np.array([.20, .09, .05])
    clay = np.array([.40, .15, .09])
    for a_ in ((44, .735, 9, 14, clay, CREAM * .72), (68, .715, 11, 17, BLUE * 1.5, CREAM * .82), (152, .74, 10, 14, clay * .9, CREAM * .7), (128, .725, 9, 18, BLUE * 1.4, CREAM * .8), (98, .765, 14, 22, clay * 1.15, CREAM * .92)):
        house(a_[0], round(h * a_[1]), *a_[2:])
    for cx, base, s in ((26, .80, 15), (172, .82, 17), (84, .80, 8), (118, .81, 9)):      # 나무
        b = h * base
        c[(np.abs(x - cx) < 1.2) & (y < b) & (y > b - s)] = DARK * 1.4
        m = np.hypot((x - cx) / (s * .62), (y - b + s * 1.35) / (s * .85)) < 1
        c[m] = (GREEN * 1.15) * (1 + .5 * (((x + y) % 4 < 2)[m] - .5))[:, None]
    m = (y > h * .84 + 5 * np.sin(x / 30 + .4)) & (((x + 7 * (y // 7 % 2)) % 14 < 1.5) & (y % 7 < 1.5))       # 풀밭의 꽃
    c[m] = np.where((x[m] % 3 < 1.5)[:, None], RED * 1.5, CREAM)
    # 테두리
    e = np.minimum(np.minimum(y, h - 1 - y), np.minimum(x, w - 1 - x))
    side = np.minimum(y, h - 1 - y) < np.minimum(x, w - 1 - x)
    along = np.where(side, x - w / 2, y - h / 2)
    c[e < 14], c[e < 13] = GOLD, RED * .95
    t, k = np.abs((along + 400) % 12 - 6), np.abs(e - 7.5)
    c[(e < 13) & (t + k < 5.2)] = GOLD
    c[(e < 13) & (t + k < 3.4)] = BLUE
    c[(e < 13) & (t + k < 1.2)] = CREAM
    c[e < 2.5] = GOLD * .8
    c[e < 1.5] = DARK
    return c


def plate(n=512):
    rng = np.random.default_rng(8)
    y, x = np.mgrid[:n, :n] / (n - 1) * 2 - 1
    r, a = np.hypot(x, y), np.arctan2(y, x)
    r = r + .006 * wave(rng, n, n, 9)
    paint = np.zeros((n, n))
    brush = lambda d, w: np.clip((w - np.abs(d)) / .012 + .5, 0, 1)
    paint = np.maximum(paint, brush(r - .93, .016))
    paint = np.maximum(paint, brush(r - .67, .010))
    paint = np.maximum(paint, brush(r - .645, .004))
    for k in range(16):                                       # 테두리의 붓 자국
        p = (a - k * np.pi / 8 + np.pi) % (2 * np.pi) - np.pi
        u, v = (r - .80) / .10, p * r / .075
        paint = np.maximum(paint, np.clip((1 - u * u - (v - .3 * u)**2) * 6, 0, 1))
    for k in range(8):                                        # 가운데의 여덟 갈래 별꽃
        p = (a - k * np.pi / 4 + np.pi) % (2 * np.pi) - np.pi
        u, v = (r * np.cos(p) - .33) / .22, r * np.sin(p) / .075
        paint = np.maximum(paint, np.clip((1 - u * u - v * v / np.clip(1.1 - .5 * u, .3, 2)) * 5, 0, 1) * (.72 + .28 * (np.abs(v) > .25)))
        p = (a - (k + .5) * np.pi / 4 + np.pi) % (2 * np.pi) - np.pi
        paint = np.maximum(paint, np.clip((.030 - np.hypot(r * np.cos(p) - .52, r * np.sin(p))) / .008, 0, 1))
    paint = np.maximum(paint, brush(r - .075, .010))
    paint = np.clip(paint * (.86 + .13 * wave(rng, n, n, 2) + .10 * wave(rng, n, n, 11)), 0, 1)
    c = np.array([.80, .755, .65]) * (1 + .022 * wave(rng, n, n, 24) + .008 * wave(rng, n, n, 2))[..., None]
    c = c + (np.array([.085, .15, .33]) * (1 + .15 * wave(rng, n, n, 6))[..., None] - c) * (paint * .92)[..., None]
    spot = np.clip(wave(rng, n, n, 1.6) - 3.0, 0, 1)          # 유약에 박힌 쇳물 점
    c = c * (1 - .7 * spot)[..., None]
    crack = np.clip((.05 - np.abs(wave(rng, n, n, 7))) / .05, 0, 1) * .05
    return np.clip(c * (1 - crack)[..., None], 0, 1), normal(wave(rng, n, n, 14) * .5 + paint * .2, 1.0, .22 + .05 * paint, 1.0)


def glaze(n=256):
    rng = np.random.default_rng(5)
    c = np.ones((n, n, 3)) * .82 * (1 + .035 * wave(rng, n, n, 6) + .02 * wave(rng, n, n, 1.2))[..., None]
    c = c * (1 - .55 * np.clip(wave(rng, n, n, 1.3) - 2.4, 0, 1))[..., None]
    return np.clip(c, 0, 1), normal(wave(rng, n, n, (3, 14)) * .35, 1.0, .30 + .03 * wave(rng, n, n, 8), 1.0)


if __name__ == "__main__":
    os.makedirs(tex.T, exist_ok=True)
    h, w = 224, 128
    y, x = np.mgrid[:h, :w]
    for name, (c, d) in dict(starrug=weave(geometric(h, w, y - h / 2 + .5, x - w / 2 + .5), 6, 1, True), tapestry=weave(night(256, 200), 3, 2, False), plate=plate(), glaze=glaze()).items():
        srgb = np.clip(c, 0, 1)**(1 / 2.2) if name in ("starrug", "tapestry") else c
        tex.save(name, (srgb * 255).astype(np.float32), 88)
        tex.save(name + "_n", (np.clip(d, 0, 1) * 255).astype(np.float32), 90, True)
        print(name, c.shape)
    d = f"{tex.PH}/mod/brass_candleholders/textures/brass_candleholders_02_"
    n, arm = tex.read(d + "nor_gl_1k.jpg", 512), tex.read(d + "arm_1k.jpg", 512)
    tex.save("brass", tex.read(d + "diff_1k.jpg", 512), 88)
    tex.save("brass_n", np.dstack([n[..., 0], n[..., 1], arm[..., 1], arm[..., 0]]), 90, True)
