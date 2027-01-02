"""서쪽 영주의 땅 사람들이 지닌 것: 로데리크의 어깨와 팔의 판, 목받이, 아그네스의 가는 금관. 매사냥할 때 내가 끼는 두꺼운 장갑.

/root/bv/bin/python art/lord/gear.py   -> game/lord/models/gear.glb
장갑은 주먹의 한가운데가 원점이고 팔꿈치 쪽이 +z, 손등이 +y다.
"""
import os
import sys
import numpy as np
from scipy.ndimage import gaussian_filter1d, maximum_filter1d

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [f"{HERE}/../castle", f"{HERE}/../guild"]
from plates import BVHTree, Vector, cape, knight
from shapes import export, grid, put, tube, turned

GAME = f"{HERE}/../../game/"
knight(GAME + "people/models/roderik.glb", "roderik_", "gold", 1.18)

# 아그네스의 가는 금관: 이마와 땋은 머리를 두르는 띠, 앞에 푸른 돌 하나와 작은 잎
m = cape.Model(GAME + "people/models/agnes.glb"); V, F, k = [], [], 0
for n in ("skin_head", "skin_head__still", "hair__head"):
    p, f, _ = m.mesh[n]; V.append(cape.back(p)); F.append(f + k); k += len(p)
V, F = np.concatenate(V), np.concatenate(F); t = BVHTree.FromPolygons(V.tolist(), F.tolist()); eye = cape.back(m.mesh["eye__left"][0]).mean(0)
o = np.array([0, eye[1] + .058, eye[2] - .085]); q = np.linspace(0, 2 * np.pi, 97); tilt = .30; r = []
ray = lambda a: np.array([np.sin(a), tilt * (1 - np.cos(a)) * .5 * .35, np.cos(a)])
for a in q:
    d = ray(a) / np.linalg.norm(ray(a)); h = t.ray_cast(Vector(o + d * .3), Vector(-d), .3); r.append(.3 - h[3] if h[0] is not None else .09)
r = gaussian_filter1d(maximum_filter1d(np.array(r[:-1]), 5, mode="wrap"), 2.5, mode="wrap") + .0015; r = np.r_[r, r[:1]]; D = np.stack([ray(a) / np.linalg.norm(ray(a)) for a in q]); line = o + D * r[:, None]
for y, h in ((-.0050, .0013), (.0050, .0013)): put("agnes_circlet", "gold", tube(line + [0, y, 0], h, 6, 1., (0, 1, 0)), worn=.5, sharp=80)
B = np.stack([line + [0, -.005, 0], line + D * .0006, line + [0, .005, 0], line + [0, .005, 0] - D * .001, line + [0, -.005, 0] - D * .001, line + [0, -.005, 0]]); put("agnes_circlet", "gold", grid(B, np.stack([np.repeat((q * .5)[None], 6, 0), np.repeat(np.linspace(0, .06, 6)[:, None], 97, 1)], -1), False), worn=.5, sharp=50)
dome = np.linspace(0, np.pi / 2, 7); front = line[0] + [0, .002, .0008]
put("agnes_circlet", "azure", turned(np.c_[.0068 * np.cos(dome) + .0002, .0044 * np.sin(dome)], 16, front, (0, .1, 1)), sharp=80); put("agnes_circlet", "gold", turned([(.0070, -.001), (.0084, .0006), (.0080, .0020), (.0068, .0016)], 18, front, (0, .1, 1)), worn=.5, sharp=60)
for s in (-1, 1):
    for k_, (i, h) in enumerate(((3, .013), (6, .009), (9, .006))):
        b = line[s * i if s > 0 else 96 - i]; z = np.linspace(0, 1, 9); put("agnes_circlet", "gold", tube(b + np.stack([s * .004 * np.sin(z * 2.4), .004 + h * z, .0006 * z], 1), .0022 * np.sin(np.pi * np.clip(z * .86 + .12, 0, 1)) + .0002, 8, .5, (0, 0, 1)), worn=.6, sharp=80)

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
