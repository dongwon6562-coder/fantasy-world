"""쓰러진 석상의 머리와 손. 사람 만드는 도구의 몸(body.npz)을 돌로 새긴 것처럼 고친다. /root/gv/bin/python statue.py <body.npz> <statue.npz>
특정한 사람의 얼굴이 아니다(얼굴은 GNM이 섞어 만든 것)."""
import sys
import numpy as np
import fast_simplification as fs
z = np.load(sys.argv[1], allow_pickle=True); v = z["v_neutral"].astype(float); q = z["quads"]
T = np.vstack([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def normals(v, t):
    n = np.zeros_like(v); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    for i in range(3):
        np.add.at(n, t[:, i], f)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def part(mask):
    t = T[mask[T].all(1)]; t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
    u, t = np.unique(t, return_inverse=True); return u, t.reshape(-1, 3)


def noise(p, f, s=0.):
    p = p * f + s
    return (np.sin(p[:, 0] * 1.7 + np.sin(p[:, 1] * 2.3 + s)) + np.sin(p[:, 1] * 2.1 + np.sin(p[:, 2] * 1.9)) + np.sin(p[:, 2] * 1.6 + np.sin(p[:, 0] * 2.7 + s))) / 3


def weld(p, t):
    k, i = np.unique(np.round(p, 5), axis=0, return_inverse=True); t = i.reshape(-1)[t]; t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]; return k, t


on = lambda g: z["g_" + g] > .5
# 머리
u, t = part(on("head") & (on("skin_exterior") | on("eyes")) & ~on("mouth_sock"))
p = v[u].copy(); ear = on("ears")[u]; n = normals(p, t)
x, y, w = p.T
ang = np.arctan2(x, w - .035)
line = np.maximum(np.maximum(y - 1.630 - .012 * np.cos(ang * 5), np.minimum(.066 - w, y - 1.560)), np.minimum(.018 - w, y - 1.405))
hair = smooth(-.002, .006, line) * (1 - ear * smooth(.02, .03, w + .004))
flow = ang * 24 + 2.6 * np.sin(y * 85 + ang * 2) + 1.3 * np.sin(y * 190)
curl = np.abs(np.sin(flow)) ** .7
p += n * (hair * (.0095 + .0075 * curl))[:, None]
chin = smooth(1.512, 1.496, y) * smooth(.030, .065, w) * smooth(1.392, 1.42, y); lip = np.exp(-((x / .036) ** 2 + ((y - 1.507) / .016) ** 2) * 1.0) * (y > 1.49)
moust = np.exp(-(((np.abs(x) - .020) / .016) ** 2 + ((y - (1.5245 - .32 * np.abs(x))) / .0055) ** 2)) * (w > .11)
chin *= 1 - np.clip(lip, 0, 1)
strand = np.abs(np.sin(x * 330 + 2.1 * np.sin(y * 120 + np.sign(x)))) ** .7
p += n * (chin * (.012 + .008 * strand) + moust * (.006 + .003 * strand))[:, None] + np.array([0, -.35, .55]) * (chin * .034)[:, None]
g = (p - [0, 1.40, .03]) * 17.0                       # 턱 밑이 원점
tip = g @ np.array([0, -.25, .97]); cut = np.quantile(tip[on("nose_region")[u]], .80); over = np.maximum(tip - cut, 0) * on("nose_region")[u]
g -= over[:, None] * np.array([0, -.25, .97])         # 코끝이 깨졌다
m = normals(g, t); g += m * (.045 * noise(g, 1.7) + .022 * noise(g, 5.3, 2.) + .010 * noise(g, 14., 5.))[:, None]
g, t = weld(g, t); gv, gt = fs.simplify(g.astype(np.float32), t.astype(np.int32), 1 - 11000 / len(t))
gone = (gv[gt].mean(1) @ np.array([-.75, .45, -.5])) > 2.75 + .22 * noise(gv[gt].mean(1), 1.3)      # 뒤통수 한 조각이 떨어져 나갔다
gt = gt[~gone]
out = dict(head_v=gv, head_t=gt, head_n=normals(gv.astype(float), gt))
# 손
hand = on("left_hand") | on("left_forearm"); u, t = part(hand & on("skin_exterior")); p = v[u].copy(); wrist = v[u][on("left_forearm")[u]]
top = v[u][on("left_hand")[u]].mean(0); low = wrist[np.argmin(np.linalg.norm(wrist - v[u].max(0), axis=1))]; el = wrist[wrist[:, 1] > np.quantile(wrist[:, 1], .9)].mean(0)
up = top - el; up /= np.linalg.norm(up); a = np.cross(up, [0, 0, 1.]); a /= np.linalg.norm(a); b = np.cross(a, up)
g = np.stack([(p - el) @ a, (p - el) @ up, (p - el) @ b], -1) * 17
m = normals(g, t); g += m * (.03 * noise(g, 2.1) + .015 * noise(g, 6.1, 1.))[:, None]
g, t = weld(g, t); gv, gt = fs.simplify(g.astype(np.float32), t.astype(np.int32), 1 - min(4200, len(t) - 1) / len(t))
out.update(hand_v=gv, hand_t=gt, hand_n=normals(gv.astype(float), gt))
np.savez(sys.argv[2], **out)
for k in ("head", "hand"):
    print(k, out[k + "_v"].min(0).round(2), out[k + "_v"].max(0).round(2), len(out[k + "_t"]))
