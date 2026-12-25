"""여관에서 새로 쓰는 재질과 소품의 그림을 게임용으로 줄이고 묶는다. 골목이나 빵집과 같은 것은 그쪽 그림을 쓴다.

/root/bv/bin/python surfaces.py
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../alley"))
import textures as tex   # noqa: E402

tex.T = os.path.join(HERE, "../../game/inn/textures")


def grey(a):
    return np.repeat((a @ [.3, .59, .11])[..., None], 3, -1)


def even(level):
    """무늬는 남기고 전체의 밝기와 빛깔을 맞춘다."""
    return lambda a: grey(a) / grey(a).mean() * np.array(level, float)


if __name__ == "__main__":
    os.makedirs(tex.T, exist_ok=True)
    tex.surface("linen", "rough_linen", 1024, even((214, 206, 190)))
    tex.surface("wool", "fabric_pattern_05", 1024, lambda a: a * [.86, .52, .42])
    tex.surface("rug", "dirty_carpet", 1024, even((150, 142, 130)))
    for name in ("WoodenTable_01", "wooden_stool_02", "treasure_chest", "painted_wooden_nightstand", "spinning_wheel_01", "gallinera_chair"):
        tex.model(name, 1024)
    tex.model("wooden_bucket_02", 512)
