"""구운 빛을 합치고 잡티를 지운다. 노을 때의 빛은 lightmap.hdr, 밤은 nightmap.hdr, 낮은 daymap.hdr, 일렁이는 화덕 빛은 firemap.hdr로 저장한다.

/root/bv/bin/python light.py <크기>
"""
import os
import sys

import numpy as np

from build_room import GAME, OUT   # 골목의 모듈 경로도 함께 잡힌다
from light_tools import calm   # noqa: E402
from lightmap import denoise   # noqa: E402
from sky import write_hdr   # noqa: E402
from textures import write_import   # noqa: E402

SUN = np.array([4.6, 2.15, .72])       # 창으로 드는 노을 (색 x 세기, 선형)


def save(name, a, size):
    path = f"{GAME}/textures/{name}.hdr"
    os.makedirs(os.path.dirname(path), exist_ok=True)
    write_hdr(path, a[::-1])
    write_import(path, 0, False, False)
    lit = a[a.sum(-1) > 0].mean(-1)
    print(name, a.shape, "5/50/99%", np.percentile(lit, [5, 50, 99]).round(3))


def main(size):
    L = {k: np.load(f"{OUT}/lm_{k}_{size}.npy").astype(np.float32) for k in ("sky", "sun", "lamp", "fire")}
    k = size / 2048
    still = denoise(calm(L["sky"]), 1.8 * k) * 3.3 + denoise(L["sun"] * SUN.astype(np.float32), .9 * k) + denoise(np.minimum(L["lamp"], 8), 1.4 * k) * 2.6
    save("lightmap", np.minimum(still, 10), size)
    dark = denoise(calm(L["sky"]), 1.8 * k).mean(-1, keepdims=True) * np.array([.26, .35, .56], np.float32) + denoise(np.minimum(L["lamp"], 8), 1.4 * k) * 3.5
    save("nightmap", np.minimum(dark, 10), size)
    # 낮에는 창으로 흰 하늘빛이 넉넉히 들고, 해가 높아 햇살은 비스듬히 조금만 든다
    noon = denoise(calm(L["sky"]), 1.8 * k).mean(-1, keepdims=True) * np.array([5.0, 5.2, 5.4], np.float32) + denoise(L["sun"] * np.array([2.0, 1.85, 1.55], np.float32), .9 * k)
    noon = noon + denoise(np.minimum(L["lamp"], 8), 1.4 * k) * .8
    save("daymap", np.minimum(noon, 10), size)
    fire = denoise(calm(np.minimum(L["fire"], 14)), 1.9 * k) * 1.9
    # 불빛은 입구만 뜨겁고 방 안에는 너무 약하게 닿는다. 어두운 쪽을 끌어올려 방 전체가 불의 온기를 받게 한다
    level = fire.max(-1, keepdims=True)
    fire = fire * (.62 + 2.6 / (1 + level * 6))
    save("firemap", np.minimum(fire, 12), size)


if __name__ == "__main__":
    main(int(sys.argv[1]))
