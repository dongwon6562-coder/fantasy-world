"""빵집 안에서 새로 쓰는 재질과 소품의 그림을 게임용으로 줄이고 묶는다. 골목과 같은 것은 골목의 그림을 쓴다.

/root/bv/bin/python surfaces.py
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../alley"))
import textures as tex   # noqa: E402

tex.T = os.path.join(HERE, "../../game/bakery/textures")

if __name__ == "__main__":
    os.makedirs(tex.T, exist_ok=True)
    tex.surface("brick", "castle_brick_02_red", 2048)
    tex.surface("sack", "hessian_230", 1024)
    tex.surface("bark", "bark_brown_02", 1024)
    for name in ("wooden_bowl_02", "brass_pan_01", "brass_pot_01", "wooden_candlestick", "ceramic_pot", "wooden_cutting_board", "carved_wooden_plate", "wooden_axe_03",
                 "tree_stump_01"):
        tex.model(name, 1024)
    for name in ("food_apple_01", "yellow_onion", "wooden_spoon"):
        tex.model(name, 512)
    for name in ("crust_long", "crust_long_n"):
        tex.write_import(f"{tex.T}/{name}.webp", 2, name.endswith("_n"), True)
