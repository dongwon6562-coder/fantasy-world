"""막을 수 없는 공격을 알리는 소리. 낮은 숨이 빨려 들었다가 쇠가 짧게 운다.

python art/guild/menace_sound.py   -> game/guild/sounds/menace.ogg
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from soundlab import T, noise, ring, thump, mix, save

s = .62
rise = noise(.16, 300, 2400) * (T(.16) / .16) ** 2
bell = ring(s, [(311, .8), (466, .55), (739, .5), (1108, .3), (2217, .12)], 8.0)
save("menace", mix((rise, 0, .5), (bell, .13, .9), (thump(.5, 58, 9), .13, 1.3)), .7)
