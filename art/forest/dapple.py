"""나뭇잎 사이로 새는 볕의 그림. 잔가지 그림을 층층이 겹쳐 이어 붙는 네모(10m)로 만든다. gv python dapple.py → game/forest/textures/dapple.png"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.environ.get("OUT_DIR", "/root/build"); S, WIDE = 512, 10.0
g = np.random.default_rng(8); im = Image.open(f"{OUT}/wilds/canopy.png").getchannel("A"); h = im.size[0] // 2
parts = [im.crop((x, y, x + h, y + h)) for x in (0, h) for y in (0, h)]; light = np.ones((S, S))
for count, size, soft in ((26, 1.5, .8), (30, 2.0, 1.6), (26, 2.8, 3.2)):          # 낮은 가지의 그늘은 또렷하고 높은 가지의 그늘은 번진다
    lay = np.zeros((S, S))
    for _ in range(count):
        p = np.asarray(parts[g.integers(4)].resize((int(size / WIDE * S),) * 2, Image.BOX).rotate(g.uniform(0, 360), expand=True)) / 255.; a, b = g.integers(0, S, 2)
        i, j = (a + np.arange(p.shape[0])) % S, (b + np.arange(p.shape[1])) % S; lay[np.ix_(i, j)] = np.maximum(lay[np.ix_(i, j)], p)
    light *= 1 - .86 * nd.gaussian_filter(lay, soft, mode="wrap")
light += .25 * nd.gaussian_filter(light, 22, mode="wrap") + 1e-4 * g.random((S, S)); rank = np.empty(S * S); rank[np.argsort(light.ravel())] = (np.arange(S * S) + .5) / (S * S)
from scipy.special import erfinv
n = np.clip(.5 + .157 * np.sqrt(2) * erfinv(2 * rank - 1), 0, 1).reshape(S, S)          # 밝기의 퍼짐은 전에 쓰던 value_noise와 같게
Image.fromarray((n * 255 + .5).astype(np.uint8)).save(os.path.join(HERE, "../../game/forest/textures/dapple.png"))
