"""서쪽 영주의 땅 사람들이 지닌 것: 로데리크의 어깨와 팔의 판, 목받이. 매사냥할 때 내가 끼는 두꺼운 장갑. 호박 파이 한 조각.

/root/bv/bin/python art/lord/gear.py   -> game/lord/models/gear.glb
장갑은 주먹의 한가운데가 원점이고 팔꿈치 쪽이 +z, 손등이 +y다.
"""
import os
import sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [f"{HERE}/../castle", f"{HERE}/../guild"]
from plates import knight
from shapes import export, grid, put, tube, turned

GAME = f"{HERE}/../../game/"
knight(GAME + "people/models/roderik.glb", "roderik_", "gold", 1.18)

# 장갑: 나팔처럼 벌어진 목, 불룩한 손등, 말아 쥔 네 손가락과 엄지
put("hawkglove", "leather", turned([(.030, -.045), (.040, -.030), (.045, -.005), (.043, .025), (.036, .050), (.037, .075), (.047, .120), (.060, .175), (.070, .225), (.0735, .232), (.0705, .236), (.060, .225), (.045, .16), (.030, .11)], 28), worn=.5)
for k in range(4):
    x = -.030 + .0200 * k; r = .0118 - .0010 * abs(k - 1.2)
    put("hawkglove", "leather", tube([(x, .030, -.018), (x * 1.04, .029, -.046), (x * 1.04, .012, -.064), (x, -.012, -.062), (x * .95, -.030, -.044), (x * .9, -.034, -.022)], [r * 1.05, r * 1.1, r, r, r * .95, r * .7], 12), worn=.7)
put("hawkglove", "leather", tube([(.038, .004, .014), (.050, -.006, -.014), (.044, -.022, -.040), (.022, -.032, -.058), (.002, -.034, -.064)], [.014, .0145, .0130, .0120, .0090], 12), worn=.7)
a = np.linspace(0, 2 * np.pi, 41)
for z, r, h in ((.050, .0375, .0020), (.226, .0722, .0026)): put("hawkglove", "leather", tube(np.stack([np.cos(a) * r, np.sin(a) * r, np.full(41, z)], 1), h, 6, 1., (0, 0, 1)), worn=.6)
put("hawkglove", "leather", tube([(.0, -.055, .02), (.012, -.085, .03), (.006, -.125, .025), (.016, -.165, .032)], [.003, .0026, .0026, .002], 6), worn=.5)          # 매의 발목끈
export(GAME + "lord/models/gear.glb")
