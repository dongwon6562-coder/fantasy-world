"""성벽 안쪽의 다듬은 돌. 그림은 Poly Haven의 rock_wall_08(CC0).

/root/bv/bin/python stone.py
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../alley"))
import textures as T   # noqa: E402

T.T = os.path.join(HERE, "../../game/castle/textures")

if __name__ == "__main__":
    T.surface("ashlar", "rock_wall_08", 1024)
