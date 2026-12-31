"""숨은 곳 열둘의 자리를 고른다: 비어 있는 길의 한 토막 곁에서, 길에서 알맞게 떨어지고 고르고 물이 없는 곳. gv python sites.py -> sites.json
sites.json은 [조각, x, z, 보는 쪽, 비울 넓이]. art/wilds/north_sow.py의 plan이 읽어 나무를 비우고 plan.json의 laid에 적는다. 자리를 바꾸면 `bash /root/work/north.sh plan`에 해당하는 plan, pack을 다시 한다."""
import json, os
import numpy as np
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)); W = os.environ.get("OUT_DIR", "/root/build") + "/wilds"
BX, NZ = 64, -1810
w = np.load(f"{W}/whole.npz"); p = np.load(f"{W}/plants_all.npz"); H = w["H"].astype(float); road = json.load(open(f"{HERE}/../../game/wilds/plan.json"))["ways"]
# 조각: [길, 토막의 가운데, 토막의 반지름, 길에서 떨어진 거리, 비울 넓이, 나무가 있는 쪽을 좋아하는 정도]
WANT = dict(colossus=["king", (610, -320), 130, (26, 44), 11, -1], brokenwain=["king", (1790, -250), 170, (7, 12), 5, 0], greatribs=["mineroad", (545, -850), 170, (26, 46), 17, -1], starfall=["vineroad", (1190, 700), 170, (32, 55), 9, .5], barrowsword=["lakeroad", (890, 380), 170, (12, 26), 4, .5],
            hollowlog=["alproad", (1560, -840), 180, (10, 24), 5, 1], coldcamp=["highroad", (880, -1080), 230, (16, 34), 5, 1], wreck=["lakeroad", (850, 545), 140, (10, 90), 6, 0], hermitage=["passroad", (950, -1400), 220, (18, 40), 8, 1], hunterstand=["deer", (600, 510), 170, (12, 26), 4, .5],
            fairyring=["hillroad", (1540, 380), 190, (22, 44), 5, 1], drywell=["marsh", (1810, -90), 150, (12, 28), 4, 0])
CAMPS = dict(a=["king", (500, -310), 200, (7, 13), 6, .3], b=["lakeroad", (1010, 330), 170, (7, 13), 6, .3], c=["mineroad", (640, -720), 170, (7, 13), 6, .3], d=["vineroad", (1330, 690), 190, (7, 13), 6, .3])      # 나그네의 쉼터 넷
WANT.update({"camp_" + k: v for k, v in CAMPS.items()})
X, Z = np.meshgrid(np.arange(BX, BX + H.shape[1]), np.arange(NZ, NZ + H.shape[0])); near = w["near"]; wet = nd.distance_transform_edt(np.isnan(w["level"]))
trees = np.zeros_like(H)
for k in ("fir_a", "fir_b", "oak_a", "oak_b", "elder_a", "elder_b"):
    a = p[k]; np.add.at(trees, ((a[:, 2] - NZ).round().astype(int).clip(0, H.shape[0] - 1), (a[:, 0] - BX).round().astype(int).clip(0, H.shape[1] - 1)), 1)
wood = nd.gaussian_filter(trees, 14) * 100
smooth_ = nd.gaussian_filter(H, 2); out = []
for name, (way, at, R, (lo, hi), r, like) in WANT.items():
    line = np.array(road[way]).reshape(-1, 3)[:, [0, 2]]; m = (np.hypot(X - at[0], Z - at[1]) < R); i = np.argwhere(m); q = np.stack([X[m], Z[m]], 1).astype(float)
    from scipy.spatial import cKDTree
    d, j = cKDTree(line).query(q); k = 2 * r + 1; bump = nd.maximum_filter(H, k)[m] - nd.minimum_filter(H, k)[m]
    cost = bump / r * 3 - like * np.minimum(wood[m], 4) * .15 + np.abs(near[m] - (lo + hi) / 2) / (hi - lo) * .5
    if name == "wreck":                 # 물가에서 2~5m
        dw = nd.distance_transform_edt(np.isnan(w["level"]))[m]; cost = bump / r * 3 + np.abs(dw - 6) * .15; ok = (dw > 4) & (dw < 10) & (near[m] > 9)
    else:
        ok = (d > lo) & (d < hi) & (near[m] > lo * .8) & (wet[m] > r + 5)
    cost[~ok] = 99; b = cost.argmin(); x, z = q[b]; to = line[j[b]] - q[b]
    yaw = float(np.arctan2(to[0], to[1])); yaw += {"greatribs": np.pi / 2 + .3, "wreck": .5, "brokenwain": .15}.get(name, 0)
    out.append([name, float(x), float(z), round(yaw, 2), r]); print(name, x, z, "길에서", round(d[b], 1), "높낮이", round(bump[b], 1), "숲", round(wood[m][b], 2), "값", round(cost[b], 2), "땅", round(H[int(z) - NZ, int(x) - BX], 1))
json.dump([o for o in out if not o[0].startswith("camp_")], open(f"{HERE}/sites.json", "w")); json.dump([o for o in out if o[0].startswith("camp_")], open(f"{HERE}/camps.json", "w"))
