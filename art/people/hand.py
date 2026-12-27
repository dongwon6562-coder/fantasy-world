"""나눠 쓰는 손과 팔의 그림을 얼굴빛에 맞추는 값(make.skin.hand)을 재어 주민의 글에 적는다.

python hand.py <이름> ...     (resident.py의 skin 단계 다음에)
"""
import json
import os
import sys
import numpy as np
from PIL import Image

GAME = os.path.abspath(f"{os.path.dirname(os.path.abspath(__file__))}/../../game/people")
BUILD = os.environ.get("BUILD", "/root/build")


def light(path):
    return (np.asarray(Image.open(path).convert("RGB")).astype(float) / 255) ** 2.2


for name in sys.argv[1:]:
    spec = f"{GAME}/residents/{name}.json"
    whole = json.load(open(spec, encoding="utf-8"))
    make = whole["make"]
    face = light(f"{BUILD}/resident_{name}/head_color.png")
    k = face.shape[0] / 2048
    part = lambda y0, y1, x0, x1: np.median(face[int(y0 * k):int(y1 * k), int(x0 * k):int(x1 * k)].reshape(-1, 3), 0)
    look = (part(860, 960, 700, 860) + part(500, 600, 900, 1150)) / 2          # 볼과 이마
    arms = np.median(light(f"{GAME}/textures/{'neighbor_' if make['sex'] == 'woman' else ''}arms_color.webp")[::4, ::4].reshape(-1, 3), 0)
    make["skin"]["hand"] = [round(float(x), 3) for x in look / arms * (.97, .96, .95)]
    print(name, make["skin"]["hand"])
    json.dump(whole, open(spec, "w", encoding="utf-8"), ensure_ascii=False, indent="\t")
