"""왕과 귀족의 옷에 쓰는 그림 두 장: 금실 수(gilt)와 털(fur).

/root/gv/bin/python art/castle/robe_art.py   -> game/castle/textures/{gilt,fur}.webp
gilt: R 가장자리 띠(가로로 이어 붙는 덩굴), G 흩뿌린 무늬 하나(왕관 아래 묶은 이삭), B 옷감에 짜 넣은 무늬(사방으로 이어 붙는다)
fur: R 올의 길이, G 털이 뭉친 정도, B 올마다 다른 밝기. 사방으로 이어 붙는다
"""
import os
import cv2
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/castle/textures")
N, S = 512, 4
M = N * S


def pad():
    return np.zeros((M, M), np.uint8)


def curve(img, pts, wide, wrap=True):
    """굵기가 바뀌는 줄. 가로로 넘친 것은 반대쪽에 잇는다"""
    pts = np.asarray(pts, float) * M
    wide = np.broadcast_to(np.asarray(wide, float) * M, len(pts))
    for dx in (-M, 0, M) if wrap else (0,):
        for (x, y), w in zip(pts, wide):
            cv2.circle(img, (int(x + dx), int(y)), max(int(w / 2), 1), 255, -1, cv2.LINE_AA)


def leaf(img, at, way, long, wide, wrap=True):
    t = np.linspace(0, 1, 60)
    d = np.array([np.cos(way), np.sin(way)])
    bend = np.array([-d[1], d[0]])
    curve(img, np.asarray(at) + np.outer(t * long, d) + np.outer(np.sin(t * 2.2) * long * .16, bend), wide * np.sin(np.pi * np.clip(t * .92 + .05, 0, 1)) ** .8 + .002, wrap)


def border():
    img = pad()
    x = np.linspace(0, 1, 900)
    for y, w in ((.05, .035), (.95, .035), (.125, .012), (.875, .012)):
        curve(img, np.c_[x, np.full(900, y)], w)
    for i in range(24):                                    # 꼰 줄
        for y in (.088, .912):
            leaf(img, [(i + .1) / 24, y + .016], -.75, .045, .017)
    curve(img, np.c_[x, .5 + .17 * np.sin(x * 2 * np.pi)], .030)
    for half in (0, 1):                                    # 덩굴에서 말려 나온 가지와 꽃
        sg = 1 if half else -1
        c = np.array([.25 + .5 * half, .5 + sg * .045 * -1])
        a = np.linspace(0, 1.75 * np.pi, 160)
        r = .175 * (1 - a / a[-1] * .62)
        curve(img, c + np.c_[r * np.cos(a * sg + np.pi * .9), r * np.sin(a * sg + np.pi * .9) * .95], .026 * (1 - a / a[-1] * .4))
        for k in range(6):
            leaf(img, c, k * np.pi / 3, .062, .040)
        for k in range(3):
            q = .06 + half * .5 + k * .17
            leaf(img, [q, .5 + .17 * np.sin(q * 2 * np.pi)], (-1 if (k + half) % 2 else 1) * 1.05, .15, .062)
    return img


def motif():
    img = pad()
    for lean, at in ((0, .5), (-.42, .40), (.42, .60)):    # 이삭 셋
        way = -np.pi / 2 + lean
        d = np.array([np.cos(way), np.sin(way)])
        foot = np.array([.5 - lean * .10, .80])
        t = np.linspace(0, 1, 120)
        curve(img, foot + np.outer(t * .46, d), .016, False)
        for k in range(6):
            p = foot + d * (.20 + k * .050)
            for e in (-1, 1):
                leaf(img, p, way + e * .52, .085, .040, False)
        leaf(img, foot + d * .48, way, .09, .036, False)
    curve(img, np.c_[np.linspace(.42, .58, 40), .70 + .02 * np.sin(np.linspace(0, np.pi, 40))], .040, False)
    for e in (-1, 1):
        curve(img, np.array([.5 + e * .035, .78]) + np.c_[e * np.linspace(0, .06, 30), np.linspace(0, .12, 30) ** 1.2], .018, False)
    y = .195                                                # 위의 작은 왕관
    curve(img, np.c_[np.linspace(.40, .60, 60), np.full(60, y)], .030, False)
    for k in range(5):
        x = .405 + k * .0475
        h = .105 if k == 2 else .085 if k % 2 == 0 else .060
        curve(img, np.c_[np.full(30, x), np.linspace(y, y - h, 30)], np.linspace(.030, .008, 30), False)
        curve(img, [[x, y - h - .008]], .026, False)
    return img


def damask():
    img = pad()

    def both(draw):
        for ox, oy in ((0, 0), (.5, .5)):
            for wx in (-1, 0, 1):
                for wy in (-1, 0, 1):
                    draw(np.array([ox + wx, oy + wy]))

    def one(o):
        t = np.linspace(0, 1, 200)
        for e in (-1, 1):                                  # 뾰족한 달걀꼴 틀
            curve(img, o + np.c_[.5 + e * .235 * np.sin(np.pi * t) ** 1.2, t * .98 + .01], .020 + .014 * np.sin(np.pi * t), False)
        for k in range(-3, 4):                             # 부채 모양 꽃
            leaf(img, o + [.5, .60], -np.pi / 2 + k * .40, .24 - abs(k) * .026, .060, False)
        for e in (-1, 1):
            leaf(img, o + [.5, .63], np.pi / 2 + e * .9, .17, .058, False)
            leaf(img, o + [.5, .66], np.pi / 2 + e * .45, .16, .040, False)
        curve(img, [o + [.5, .61]], .060, False)
    both(one)
    return img


small = lambda a: cv2.resize(a, (N, N), interpolation=cv2.INTER_AREA)
Image.fromarray(np.dstack([small(border()), small(motif()), small(damask())])).save(f"{OUT}/gilt.webp", lossless=True)

rng = np.random.default_rng(4)
blur = lambda a, s: cv2.GaussianBlur(np.pad(a, 60, mode="wrap").astype(np.float32), (0, 0), s)[60:-60, 60:-60]
flat = lambda a: (np.argsort(np.argsort(a.ravel())) / a.size).reshape(a.shape)
tone, high = np.zeros((N, N), np.float32), np.zeros((N, N), np.float32)
clump = flat(blur(rng.standard_normal((N, N)), 13))
count = 15000                                              # 올 하나는 화소 서너 개
for x, y, h, b in zip(rng.integers(0, N, count), rng.integers(0, N, count), rng.random(count), rng.random(count)):
    r = 1 + int(h < .5)
    for dx in (-N, 0, N):
        for dy in (-N, 0, N):
            if -4 < x + dx < N + 4 and -4 < y + dy < N + 4:
                q = np.zeros(1)
                y0, y1, x0, x1 = max(y + dy - r, 0), min(y + dy + r + 1, N), max(x + dx - r, 0), min(x + dx + r + 1, N)
                if y1 > y0 and x1 > x0:
                    yy, xx = np.mgrid[y0:y1, x0:x1]
                    v = (.35 + .65 * h) * np.clip(1.15 - np.hypot(yy - y - dy, xx - x - dx) / (r + .6), 0, 1)
                    over = v > high[y0:y1, x0:x1]
                    high[y0:y1, x0:x1][over] = v[over]
                    tone[y0:y1, x0:x1][over] = b
Image.fromarray((np.dstack([high, clump, tone]).clip(0, 1) * 255).astype(np.uint8)).save(f"{OUT}/fur.webp", lossless=True)
