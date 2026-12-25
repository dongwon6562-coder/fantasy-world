"""구운 빛 세 장(하늘, 등불, 벽난로)의 밝기를 그림 하나의 빨강, 초록, 파랑에 담는다. 빛깔과 세기는 게임이 때에 맞춰 곱한다.

/root/bv/bin/python light.py <크기>
"""
import os
import sys

import numpy as np

from build_inn import FLOORS, GAME, OUT   # 골목과 빵집의 모듈 경로도 함께 잡힌다
from light_tools import calm   # noqa: E402
from lightmap import denoise   # noqa: E402
from sky import write_hdr   # noqa: E402
from textures import write_import   # noqa: E402


def main(size):
    k = size / 2048
    for name in FLOORS:
        sky, lamp, fire = (np.load(f"{OUT}/lm_{name}_{x}_{size}.npy").astype(np.float32) for x in ("sky", "lamp", "fire"))
        one = lambda a, s: denoise(calm(a), s * k).mean(-1)
        still = one(np.minimum(sky, 6), 1.9)
        lamp = one(np.minimum(lamp, 8), 1.6)
        fire = one(np.minimum(fire, 14), 1.9)
        lamp = lamp * 6 / (1 + lamp * 4.5) + .028      # 등불은 약하게 구워졌으므로 키우고, 등불 바로 밑도 아주 캄캄하지는 않게 한다
        if name == "lower":
            still = still * (.9 + 1.5 / (1 + still * 10))     # 어둑한 주점의 구석에 눈이 익은 만큼
        fire = fire * (.62 + 2.6 / (1 + fire * 6))      # 불빛이 방 구석까지 닿게 어두운 쪽을 끌어올린다
        a = np.minimum(np.stack([still, lamp, fire], -1), 12)
        path = f"{GAME}/textures/light_{name}.hdr"
        os.makedirs(os.path.dirname(path), exist_ok=True)
        write_hdr(path, a[::-1])
        write_import(path, 0, False, False)
        lit = a[a.sum(-1) > 0]
        print(name, "5/50/99%", np.percentile(lit, [5, 50, 99], axis=0).round(3).tolist())


if __name__ == "__main__":
    main(int(sys.argv[1]))
