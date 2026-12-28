"""들어가는 세 집의 간판 그림: 낡은 널판에 손으로 칠한 그림과 글씨. 세 장을 위아래로 이어 한 장에 담는다.

python signs.py      game/city/textures/signs.webp, signs_n.webp   (주점, 약방, 초 가게의 차례)
글씨는 게임이 쓰는 고운바탕(OFL)이고 나머지는 모두 여기서 그린다.
"""
import os

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game")
W, H, K = 640, 448, 3                 # 한 장의 크기와, 크게 그렸다가 줄이는 배수
CREAM, GOLD, RED, GREEN, BLUE, DARK = (226, 208, 166), (205, 152, 62), (142, 44, 32), (74, 104, 58), (66, 92, 104), (40, 26, 18)
SIGNS = (("주 점", (96, 34, 26), "mug"), ("약 방", (44, 66, 50), "leaf"), ("초 가게", (52, 58, 74), "candle"))
rng = np.random.default_rng(11)
noise = lambda n, m=None: cv2.resize(rng.normal(0, 1, (m or n, n)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)


def curve(d, pts, width, fill):
    pts = [(x * K, y * K) for x, y in pts]
    d.line(pts, fill=fill, width=int(width * K), joint="curve")
    for x, y in (pts[0], pts[-1]):
        r = width * K / 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def shape(d, pts, fill, edge=DARK, width=4):
    pts = [(x * K, y * K) for x, y in pts]
    d.polygon(pts, fill=fill)
    d.line([*pts, pts[0], pts[1]], fill=edge, width=width * K, joint="curve")


def mug(d, cx, cy):
    curve(d, [(cx + 62 + 44 * np.sin(t), cy + 8 - 46 * np.cos(t)) for t in np.linspace(.1, 3.04, 24)], 20, DARK)
    curve(d, [(cx + 62 + 44 * np.sin(t), cy + 8 - 46 * np.cos(t)) for t in np.linspace(.1, 3.04, 24)], 12, GOLD)
    shape(d, [(cx - 66, cy - 62), (cx + 66, cy - 62), (cx + 58, cy + 84), (cx - 58, cy + 84)], (150, 98, 44))
    for x in (-33, 0, 33):
        curve(d, [(cx + x, cy - 58), (cx + x * .9, cy + 82)], 2.5, (88, 52, 24))
    for y in (-30, 54):
        shape(d, [(cx - 66, cy + y), (cx + 66, cy + y), (cx + 65, cy + y + 15), (cx - 65, cy + y + 15)], (92, 84, 74), width=2)
    foam = [(cx - 74 + 25 * i, cy - 68 - 11 * (i % 2) - 6 * np.sin(i * 2.1), 23 + 4 * (i % 3)) for i in range(7)]
    for grow, tone in ((4, DARK), (0, CREAM)):
        for x, y, r in foam:
            r += grow
            d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=tone)
    curve(d, [(cx - 42, cy - 52), (cx - 43, cy - 18)], 15, CREAM)


def leaf(d, cx, cy):
    curve(d, [(cx - 4 + 10 * np.sin(t * 2.2), cy + 98 - 190 * t) for t in np.linspace(0, 1, 20)], 7, (128, 138, 78))
    for i in range(7):
        t = .16 + .12 * i
        s, l = (1 if i % 2 else -1), 86 - 7 * i
        x, y = cx - 4 + 10 * np.sin(t * 2.2), cy + 98 - 190 * t
        a = -.62
        u = np.array([s * np.cos(a), np.sin(a)])
        n = np.array([-u[1], u[0]])
        q = np.linspace(0, 1, 14)
        half = np.sin(np.pi * q ** .8) * l * .24
        rim = np.concatenate([np.outer(q * l, u) + np.outer(half, n), (np.outer(q * l, u) - np.outer(half, n))[::-1]]) + [x, y]
        shape(d, [tuple(p) for p in rim], (118, 150, 84), width=3)
        curve(d, [(x, y), tuple(np.array([x, y]) + u * l * .86)], 2.5, (70, 96, 50))
    for x, y in ((0, -112), (-15, -98), (16, -99)):
        d.ellipse([(cx + x - 11) * K, (cy + y - 11) * K, (cx + x + 11) * K, (cy + y + 11) * K], fill=(196, 178, 210), outline=DARK, width=3 * K)


def candle(d, cx, cy):
    for r, tone in ((62, (78, 74, 72)), (43, (128, 104, 68))):
        d.ellipse([(cx - r) * K, (cy - 66 - r) * K, (cx + r) * K, (cy - 66 + r) * K], fill=tone)
    shape(d, [(cx - 27, cy - 24), (cx + 27, cy - 24), (cx + 29, cy + 78), (cx - 29, cy + 78)], CREAM)
    for x, l in ((-20, 44), (4, 28), (21, 60)):
        curve(d, [(cx + x, cy - 20), (cx + x, cy - 20 + l)], 11, (238, 226, 194))
    shape(d, [(cx - 70, cy + 78), (cx + 70, cy + 78), (cx + 50, cy + 98), (cx - 50, cy + 98)], GOLD)
    t = np.linspace(0, 1, 18)
    side = 19 * np.sin(np.pi * t ** .62)
    flame = [(cx + s, cy - 32 - 66 * u) for s, u in zip(side, t)] + [(cx - s, cy - 32 - 66 * u) for s, u in zip(side[::-1], t[::-1])]
    shape(d, flame, (238, 176, 66), (150, 70, 26), 3)
    curve(d, [(cx, cy - 22), (cx, cy - 46)], 4, DARK)


def paint(name, ground, what):
    im = Image.new("RGBA", (W * K, H * K), (*ground, 255))
    d = ImageDraw.Draw(im)
    for inset, width, tone in ((20, 7, GOLD), (33, 2.5, CREAM)):
        d.rounded_rectangle([inset * K, inset * K, (W - inset) * K, (H - inset) * K], 22 * K, outline=tone, width=int(width * K))
    {"mug": mug, "leaf": leaf, "candle": candle}[what](d, W / 2, 162)
    font = ImageFont.truetype(f"{GAME}/ui/GowunBatang-Bold.ttf", 104 * K)
    box = d.textbbox((0, 0), name, font=font)
    x, y = W * K / 2 - (box[0] + box[2]) / 2, 346 * K - (box[1] + box[3]) / 2
    d.text((x + 4 * K, y + 4 * K), name, font=font, fill=DARK, stroke_width=2 * K, stroke_fill=DARK)
    d.text((x, y), name, font=font, fill=(234, 204, 138), stroke_width=int(1.5 * K), stroke_fill=(234, 204, 138))
    return np.asarray(im.convert("RGB").resize((W, H), Image.LANCZOS), np.float32) / 255


if __name__ == "__main__":
    plank = np.asarray(Image.open(f"{GAME}/alley/textures/plank.webp").convert("RGB"), np.float32) / 255
    bumps = np.asarray(Image.open(f"{GAME}/alley/textures/plank_n.webp").convert("RGBA"), np.float32) / 255
    page, page_n = [], []
    for i, sign in enumerate(SIGNS):
        at = (slice(90 + 190 * i, 90 + 190 * i + H), slice(40 + 130 * i, 40 + 130 * i + W))
        wood, bump = plank[at], bumps[at].copy()
        grain = wood.mean(-1)
        grain = (grain - cv2.GaussianBlur(grain, (0, 0), 14)) / .07
        # 결의 튀어나온 데와 모서리에서 칠이 먼저 벗겨진다
        edge = np.minimum.reduce([*np.broadcast_arrays(np.arange(W)[None], np.arange(W)[::-1][None], np.arange(H)[:, None], np.arange(H)[::-1][:, None])]).astype(np.float32)
        worn = grain * .55 + noise(14) * .55 + noise(60) * .45 + np.clip(1 - edge / 26, 0, 1) * 1.6
        left = 1 - np.clip((worn - 1.25) / .7, 0, 1) * .85
        color = paint(*sign) * (1 + .07 * noise(9) + .05 * np.clip(grain, -2, 2))[..., None]
        color = color * (1 - .16 * np.clip(np.linspace(-.3, 1, H)[:, None] + .3 * noise(20), 0, 1))[..., None]      # 빗물 자국
        page.append(np.clip(wood * [.62, .50, .40] * (1 - left[..., None]) + color * left[..., None], 0, 1))
        bump[..., 2] = bump[..., 2] * (1 - left) + .52 * left
        page_n.append(bump)
    for name, a in (("signs", page), ("signs_n", page_n)):
        a = (np.clip(np.concatenate(a), 0, 1) * 255).astype(np.uint8)
        Image.fromarray(a).save(f"{GAME}/city/textures/{name}.webp", quality=92, method=6)
        src = open(f"{GAME}/city/textures/roofing{'_n' if name.endswith('_n') else ''}.webp.import").read()
        with open(f"{GAME}/city/textures/{name}.webp.import", "w") as f:
            f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n' + src[src.index("[params]"):])
