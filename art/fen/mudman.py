"""진흙 사람: fen_beasts.py가 빚은 덩어리(mud.npz)에 산적의 뼈대를 붙이고, 등에 갈대와 박힌 칼, 묻힌 것들을 꽂는다. 재질은 묻힌 병사(art/war)와 같다.

/root/bv/bin/python art/fen/mudman.py <작업 폴더>   -> game/people/models/mudman.glb
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__)); WORK = sys.argv[1]; [sys.path.insert(0, os.path.join(HERE, p)) for p in ("../lord", "../war")]
import numpy as np
from foes import A, Base, Figure, GAME, lathe, norm, save, straws, tube
b = Base(f"{GAME}/people/models/bandit1.glb"); g = Figure(b, 75); d = np.load(WORK + "/mud.npz"); v, f = d["v"].astype(float), d["f"]
SEG = [("hips", "spine_1", 1.), ("spine_1", "spine_2", 1.), ("spine_2", "spine_3", 1.), ("spine_3", "neck", 1.), ("neck", "head", .8), ("head", None, .75)]
for s in ("left", "right"): SEG += [(f"{s}_shoulder", f"{s}_arm", 1.), (f"{s}_arm", f"{s}_elbow", 1.), (f"{s}_elbow", f"{s}_hand", 1.), (f"{s}_hand", None, 1.), (f"{s}_leg", f"{s}_knee", 1.), (f"{s}_knee", f"{s}_foot", 1.), (f"{s}_foot", f"{s}_toe_base", 1.)]
D = []
for a, e, k in SEG:
    p = b.at[a]; q = b.at[e] if e else p + (A(0, .16, .03) if a == "head" else A(0, -.14, .10)); t = np.clip(((v - p) @ (q - p)) / ((q - p) @ (q - p)), 0, 1); r = np.linalg.norm(v - p - t[:, None] * (q - p), axis=1) * k; side = 1 if a.startswith("left") else -1 if a.startswith("right") else 0
    D.append(r + (np.clip(-v[:, 0] * side + .0, 0, 1) * 4 if side else 0) + (.06 if "shoulder" in a else 0))
D = np.array(D).T; names = [a for a, _, _ in SEG]; D[:, [i for i, a in enumerate(names) if a.split('_')[-1] in ('leg', 'knee', 'foot')]] += 9; arm = [i for i, a in enumerate(names) if 'arm' in a or 'elbow' in a or 'hand' in a]; D[np.ix_(np.abs(v[:, 0]) < .19, arm)] += .3; low = (v[:, 1] < .52) | ((v[:, 1] < .95) & (np.hypot(v[:, 0], v[:, 2] + .08) < .155 + .33 * (1 - np.clip(v[:, 1] / 1.05, 0, 1)) ** 2.3 + .035)); D[np.ix_(low, arm)] += 9; W = 1 / (D + .012) ** 5; o = np.argsort(-W, 1)[:, :4]; W = np.take_along_axis(W, o, 1); W /= W.sum(1, keepdims=True); J = np.array([b.bone(a) for a, _, _ in SEG])[o]
isarm = (np.isin(J, [b.bone(names[i]) for i in arm]) * W).sum(1); lo = f[(np.ptp(isarm[f], axis=1) > .25) & (v[f][:, :, 1].mean(1) < 1.02)]; f = f[~((np.ptp(isarm[f], axis=1) > .25) & (v[f][:, :, 1].mean(1) < 1.02))]; print('떼어 낸 면', len(lo))          # 손끝이 치마에 붙은 데를 떼어 낸다
q = v[f].mean(1); n = norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])); g.add(v, f, "earth", (J, W), .5, .1)
for s in (-1, 1): g.add(*lathe([(.0005, -.011), (.010, -.006), (.013, 0), (.010, .006), (.0005, .011)], 8, A(s * .043 + .004, 1.648, .140)), "ember", "head")          # 깊은 눈구멍 속의 불
r = g.rng
for i in range(22):          # 등과 어깨에 자란 갈대
    p = A(r.uniform(-.24, .24), r.uniform(1.24, 1.50), -.17 + r.normal(0, .03)); L = r.uniform(.15, .45); w = norm(A(r.normal(0, .25) + p[0], 1, -.45 + r.normal(0, .2))); c = [p - w * .05, p + w * L * .5, p + w * L + A(0, -.06, -.05)]; g.add(*tube(c, [.0055, .004, .0012], 5), "straw" if i % 3 else "root", "spine_3", .5)
    if i % 5 == 0: g.add(*tube([p + w * L * .86, p + w * (L * .86 + .07)], [.012, .011], 7), "root", "spine_3", .5)
for i in range(16):          # 몸에 박힌 뿌리와 나뭇가지
    k = int(r.integers(len(v))); m = norm(v[k] - A(0, v[k][1], 0)); L = r.uniform(.06, .17); d_ = norm(m + r.normal(0, .5, 3)); tv, tf = tube([v[k] - d_ * .04, v[k] + d_ * L * .5 + A(0, .01, 0), v[k] + d_ * L + A(0, -.02, 0)], [.011, .008, .001], 5); g.add(tv, tf, "root", (np.repeat(J[k][None], len(tv), 0), np.repeat(W[k][None], len(tv), 0)), .5)
# 등에 비스듬히 꽂힌 녹슨 칼, 가슴에 묻힌 투구 조각과 갈비뼈
x = norm(A(.35, .80, -.45)); p = A(-.06, 1.34, -.14); g.add(*tube([p, p + x * .20, p + x * .42], [.022, .022, .020], 4, flat=.25), "iron", "spine_3", .95, .1); g.add(*tube([p + x * .42 + A(-.09, .03, 0), p + x * .42 + A(.09, -.03, 0)], [.013, .013], 6), "iron", "spine_3", .9); g.add(*tube([p + x * .42, p + x * .56], [.015, .014], 7), "leather", "spine_3", .5); g.add(*lathe([(.0005, -.02), (.020, 0), (.0005, .02)], 8, p + x * .58), "iron", "spine_3", .9)
for i in range(4): y = 1.20 - i * .055; g.add(*tube([A(.02, y, .142), A(.08, y + .010, .142), A(.145, y - .015, .095), A(.185, y - .04, .02)], [.010, .012, .011, .006], 6), "bone", "spine_2" if i > 1 else "spine_3", .6)
g.add(*tube([A(-.335, 1.00, -.01), A(-.33, 1.12, -.05)], [.105, .135], 14, flat=.9), "iron", "right_elbow", .95, .1, two=True)
save(f"{GAME}/people/models/mudman.glb", b, {"risen": g.mesh(28)}, {}); print("mudman", sum(len(q[1]) for q in g.bits))
