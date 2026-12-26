"""바위등의 등에 돌판을 얹고 발톱과 이를 달아 내보낸다.  bv python rock_build.py <작업 폴더> <출력.glb>"""
import os
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../forest"))
import glb          # noqa: E402

B, OUT = sys.argv[1:3]
d = np.load(f"{B}/rock_mesh.npz")
NAMES = [str(n) for n in d["names"]]
ID = {n: i for i, n in enumerate(NAMES)}
g = np.random.default_rng(12)
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
parts = {}


def put(name, v, f, uv, n, c, w):
    parts.setdefault(name, []).append((v, f, uv, n, c, w))


def noise(p, f):
    p = p * f
    return (np.sin(p[:, 0] * 1.7 + np.sin(p[:, 1] * 2.3)) + np.sin(p[:, 1] * 2.1 + np.sin(p[:, 2] * 1.9)) + np.sin(p[:, 2] * 1.6 + np.sin(p[:, 0] * 2.7))) / 3


# 살갗: 등은 검은 잿빛, 배는 옅다. 정점 색 A는 돌판 밑에서 새어 나오는 열
spots = d["spots"]
from scipy.spatial import cKDTree          # noqa: E402
near = cKDTree(spots[:, :3])
for k in ("body", "head"):
    v, f, n, w = (d[f"{k}/{q}"] for q in "vfnw")
    belly = np.clip(-n[:, 1] * .9 + (.42 - v[:, 1]) * 1.2, 0, 1) * (np.abs(v[:, 0]) < .24) * (v[:, 2] < .5)
    base = np.array([.085, .076, .070]) * (1 + .35 * noise(v, 17))[:, None]
    c = base * (1 - belly[:, None]) + np.array([.20, .150, .118]) * belly[:, None]
    mouth = (np.abs(v[:, 0]) < .062) * (v[:, 2] > .74) * (np.abs(v[:, 1] - (.388 - .05 * np.clip((v[:, 2] - .72) / .26, 0, 1))) < .018) * (n[:, 2] < .7)
    if k == "head":
        c = np.where(mouth[:, None] > 0, [[.16, .045, .035]], c)
        nose = np.exp(-np.linalg.norm((v - [0, .372, 1.02]) / [.05, .035, .03], axis=1) ** 2)[:, None]
        c = c * (1 - nose) + np.array([.030, .022, .020]) * nose
    away = near.query(v)[0]
    heat = np.clip(1.15 - away / .15, 0, 1) * np.clip(n[:, 1] + .7, 0, 1) * np.clip((v[:, 1] - .22) / .15, 0, 1) + belly * .6
    uv = np.stack([np.where(np.abs(n[:, 0]) > .6, v[:, 2], v[:, 0]), np.where(np.abs(n[:, 0]) > .6, v[:, 1], v[:, 2])], -1) * 1.6
    put("skin", v, f, uv, n, np.c_[c, np.clip(heat, 0, 1)], w)

# 돌판: 이끼 낀 바위 스캔을 납작하게 눌러 비늘처럼 겹친다
rocks = glb.scan("rock_moss_set_02")
slabs = []
for key in ("rock08", "rock10", "rock12", "rock09"):
    v, t, uv, n = glb.decimate(rocks["rock_moss_set_02_" + key], 210)
    v = v - [(v[:, 0].min() + v[:, 0].max()) / 2, np.percentile(v[:, 1], 35), (v[:, 2].min() + v[:, 2].max()) / 2]
    v = v / max(np.ptp(v[:, 0]), np.ptp(v[:, 2]))
    slabs.append((v, t, uv, n))
W = np.concatenate([d["body/w"], d["head/w"]])
P = cKDTree(np.concatenate([d["body/v"], d["head/v"]]))
for i, (x, y, z, nx, ny, nz, size) in enumerate(spots):
    v, t, uv, n = slabs[g.integers(len(slabs))]
    up = unit(np.array([nx, ny, nz]) + g.normal(0, .07, 3))
    back = unit(np.array([0, -.15, -1.]) - up * np.dot(up, [0, -.15, -1.]))
    up = unit(up + back * .22 * (z < .55))                         # 뒤쪽 끝이 들려 다음 판을 덮는다
    back = unit(back - up * np.dot(up, back))
    R = np.stack([np.cross(up, back), up, back], 1)
    turn = g.integers(0, 4) * np.pi / 2 + g.normal(0, .3)
    q = np.array([[np.cos(turn), 0, np.sin(turn)], [0, 1, 0], [-np.sin(turn), 0, np.cos(turn)]])
    s = np.array([size * 1.12, size * g.uniform(.62, .85), size * 1.18])
    vv = (v @ q.T * s) @ R.T + [x, y, z] + up * size * .015
    nn = unit((n @ q.T / s) @ R.T)
    w = W[P.query([x, y, z], k=6)[1]].mean(0)
    top = np.argsort(-w)[:2]                                       # 돌은 휘지 않으니 통째로 움직인다
    w = np.where(np.isin(np.arange(len(w)), top), w, 0)
    w /= w.sum()
    tone = g.uniform(.72, 1.05)
    put("rock", vv, t, uv, nn, np.c_[np.full(len(vv), tone), np.clip((v[:, 1] + .12) / .2, .25, 1), g.random() * np.ones(len(vv)), np.ones(len(vv))], np.repeat(w[None], len(vv), 0))


def horn(at, tip, r, bone, color, bend=0., name="skin", n=8, m=7):
    """발톱과 이: 굽은 뿔"""
    at, tip = np.array(at, float), np.array(tip, float)
    t = np.linspace(0, 1, m)
    line = at + (tip - at) * t[:, None] + np.array([0, 1., 0]) * (np.sin(t * np.pi) * bend)[:, None]
    along = unit(np.gradient(line, axis=0))
    side = unit(np.cross(along, [0.02, 1., .03]))
    up = np.cross(along, side)
    k = np.linspace(0, 2 * np.pi, n, endpoint=False)
    rr = r * (1 - t ** 1.6 * .97)
    nn = side[:, None] * np.cos(k)[None, :, None] * 1.0 + up[:, None] * np.sin(k)[None, :, None]
    v = line[:, None] + nn * rr[:, None, None] * np.where(np.abs(np.sin(k)) > .5, .8, 1.)[None, :, None]
    i = np.arange(m * n).reshape(m, n)
    a, b, c_, e = i[:-1], np.roll(i, -1, 1)[:-1], np.roll(i, -1, 1)[1:], i[1:]
    f = np.concatenate([np.stack([a, b, c_], -1).reshape(-1, 3), np.stack([a, c_, e], -1).reshape(-1, 3)])
    v, nn = v.reshape(-1, 3), nn.reshape(-1, 3)
    cr = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if (cr * nn[f].sum(1)).sum() < 0:
        f = f[:, ::-1]
    w = np.zeros((len(v), len(NAMES)))
    w[:, ID[bone]] = 1
    shade = np.repeat(.55 + .45 * t, n)[:, None]
    put(name, v, f, v[:, :2] * 3, nn, np.c_[np.array(color) * shade, np.zeros(len(v))], w)


for s, sg in (("l", 1), ("r", -1)):
    for px, pz, bone, k in ((.265, .300, f"ftoe_{s}", 1.12), (.225, -.475, f"htoe_{s}", 1.0)):
        for dx in (-.050, 0, .050):
            z = pz + .115 * k - abs(dx) * .35
            horn((sg * (px + dx * k), .034, z - .012), (sg * (px + dx * k * 1.25), .004, z + (.105 if bone[0] == "f" else .070)), .0195, bone, (.17, .135, .10), .020)
    for i, (x, z, r, h) in enumerate(((.062, .815, .0125, .034), (.056, .855, .0115, .030), (.048, .895, .012, .036), (.030, .935, .010, .026))):
        lip = .388 - .05 * np.clip((z - .72) / .26, 0, 1)
        horn((sg * x, lip + .012, z), (sg * x * .96, lip - h * .52, z + .004), r, "head", (.34, .28, .20))
        horn((sg * x * .86, lip - .014, z - .018), (sg * x * .84, lip + h * .40, z - .012), r * .9, "jaw", (.40, .33, .24))

out = {}
for name, ps in parts.items():
    o, acc = 0, [[] for _ in range(6)]
    for p in ps:
        for box, a, k in zip(acc, p, (0, o, 0, 0, 0, 0)):
            box.append(np.asarray(a) + k)
        o += len(p[0])
    for key, box in zip("vfuncw", (acc[0], acc[1], acc[2], acc[3], acc[4], acc[5])):
        out[f"{name}/{key}"] = np.concatenate(box)
    print(name, len(out[f"{name}/v"]), len(out[f"{name}/f"]))
os.makedirs(f"{B}/rock", exist_ok=True)
np.savez(f"{B}/rock/parts.npz", names=NAMES, joints=d["joints"], parents=d["parents"], **out)
subprocess.run([sys.executable, os.path.join(HERE, "wolf_build.py"), f"{B}/rock", OUT], check=True, stdout=subprocess.DEVNULL)
