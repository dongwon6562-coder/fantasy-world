"""마을, 숲, 도시, 산이 선 옛 땅 밑에 까는 밑땅의 높이(old_land.npz). gv python old_land.py <옛 땅의 부딪히는 면을 4m마다 잰 oldraw.npz>
옛 땅이 있는 자리에서는 그 밑(지하 유적보다도 낮은 데)으로 숨고, 빈 자리는 둘레의 높이로 메운다. 마을의 남쪽은 밭이 끝나는 z 66까지만 옛 땅이고 그 너머는 나라의 땅이다."""
import os, sys
import numpy as np
from scipy import ndimage as nd
f = np.load(sys.argv[1]); o, m = f["o"], f["m"]; h_, w_ = o.shape; X, Z = np.meshgrid(-1200 + np.arange(w_) * 4., -1300 + np.arange(h_) * 4.); town = (X > -62) & (X < 72) & (Z > -306)
body = (m > -900) & ~(town & (Z > 65)); rect = town & (Z < 66); zone = (X > -442) & (X < -54) & (Z > -272) & (Z < 152) | rect | body
# 옛 땅이 끝나는 자리의 높이를 바깥으로 편다. 지하가 있는 데는 위쪽을 읽는다
lip = lambda x, z: np.interp(x, [8, 18, 28, 38, 48, 58, 68, 78, 88], [.1, .3, .75, 1.35, 2.05, 2.75, 3.45, 4.05, 4.1]) * np.interp(z, [44, 50, 56, 62, 66, 80], [0, .1, .55, .95, 1.02, 1.1])
top = np.where(town & (X > 8) & (Z > 44) & (Z < 66), lip(X, Z), o); top = np.where((X > -62) & (X < 140) & (Z > 65) | (X > -62) & (X < 16) & (Z > -36) & ~body, -999, top); top = np.where((X > -100) & (X <= -54) & (Z > -36) & (Z < 152), np.where(body, m, -999), top)          # 벌판이 땅 밑에 묻어 둔 구덩이는 재지 않는다
i = nd.distance_transform_edt(top < -900, return_distances=False, return_indices=True); O = nd.gaussian_filter(top[i[0], i[1]], 1.6)
j = nd.distance_transform_edt(~body, return_distances=False, return_indices=True); B = nd.minimum_filter(m[j[0], j[1]], 5) - 2.; B = np.where(rect & ~body, np.minimum(B, O) - 9, B); pocket = rect & ~body & (Z > -36) & (X < 16)
deep = np.clip(nd.distance_transform_edt(zone) * 4 / 14, 0, 1); G = np.where(zone, O * (1 - deep) + B * deep, O); G = np.where(pocket, O - .3, G); calm = -1.9 + 1.68 * (lambda k: k * k * (3 - 2 * k))(np.clip((Z + 38) / 22, 0, 1)); k = np.clip((-X - 14) / 32, 0, 1); k = k * k * (3 - 2 * k); G = np.where(pocket, np.minimum(G, calm + (G - calm) * k), G)          # 빈 자리가 첫 골목과 빵집, 광장의 바닥보다 높으면 안 된다(0.1.67~0.1.71에서 골목이 묻혔다. 시험은 묻힌 점을 센다)
south = (X > 12) & (X < 90) & (Z > 58) & (Z < 84); G = np.where(south, lip(X, Z) - .12 * (Z < 66), G)
d = nd.distance_transform_edt(~zone) * 4; np.savez_compressed(os.path.dirname(os.path.abspath(__file__)) + "/old_land.npz", h=np.clip((G + 80) / .02, 0, 65535).astype(np.uint16), d=np.clip(d, 0, 65535).astype(np.uint16)); print(G.min(), G.max(), d.max())
