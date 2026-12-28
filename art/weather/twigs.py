"""겨울나무의 잔가지 그림. 잎이 지면 잎 무더기의 카드(leafcard)가 이 그림으로 바뀌어 앙상한 가지가 된다.

    python art/weather/twigs.py          -> game/weather/textures/twigs.webp
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../game/weather/textures/twigs.webp")
CELL, FINE = 512, 3          # 카드 한 장의 크기, 그릴 때의 배율


def grow(draw, rng, x, y, way, length, wide, depth):
    """구불구불 자라며 갈라지는 가지 하나"""
    steps = max(3, int(length / 26))
    for i in range(steps):
        way += rng.normal(0, .13)
        nx, ny = x + math.cos(way) * length / steps, y - math.sin(way) * length / steps
        w = wide * (1 - .55 * i / steps)
        tone = int(rng.uniform(62, 92))
        draw.line([(x, y), (nx, ny)], fill=(tone, int(tone * .84), int(tone * .70), 255), width=max(5, round(w)))
        draw.ellipse([nx - w / 2, ny - w / 2, nx + w / 2, ny + w / 2], fill=(tone, int(tone * .84), int(tone * .70), 255))
        x, y = nx, ny
        if depth and rng.random() < .16:
            grow(draw, rng, x, y, way + rng.choice([-1, 1]) * rng.uniform(.45, .95), length * rng.uniform(.38, .62), w * .70, depth - 1)
    if depth:
        for side in (-.35, .30)[:1 + (depth > 1)]:
            grow(draw, rng, x, y, way + side + rng.normal(0, .1), length * .5, wide * .50, depth - 1)


def main():
    sheet = Image.new("RGBA", (CELL * 2, CELL * 2))
    for q in range(4):
        rng = np.random.default_rng(40 + q)
        big = Image.new("RGBA", (CELL * FINE, CELL * FINE), (74, 62, 52, 0))
        draw = ImageDraw.Draw(big)
        n = CELL * FINE
        for k in range(2):       # 밑동에서 갈라져 퍼지는 두 가지
            grow(draw, rng, n * .5, n * .97, math.pi / 2 + (k - .5) * .75 + rng.normal(0, .08), n * .50, 9 * FINE, 3)
        edge = np.asarray(big).copy()
        edge[:2 * FINE], edge[-1:], edge[:, :2 * FINE], edge[:, -2 * FINE:] = 0, 0, 0, 0
        edge[..., :3][edge[..., 3] == 0] = (74, 62, 52)
        sheet.paste(Image.fromarray(edge).resize((CELL, CELL), Image.BOX), ((q % 2) * CELL, (q // 2) * CELL))
    sheet.save(OUT, quality=86, exact=True, method=6)
    print("덮은 넓이", (np.asarray(sheet)[..., 3] > 127).mean().round(3))


main()
