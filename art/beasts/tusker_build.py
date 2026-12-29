"""이끼엄니의 살갗을 칠하고 억센 털, 이끼, 고사리, 바위, 부러진 창, 엄니를 단다.  bv python tusker_build.py <작업 폴더> <출력.glb>"""
import os
import subprocess
import sys

import numpy as np
from scipy.spatial import cKDTree

B, OUT = sys.argv[1:3]
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../forest"))
sys.argv[1:] = [B]
import glb                                                                         # noqa: E402
from kit import C, Kit, mix, noise, norm, shade, step                              # noqa: E402
from tusker_body import EARS, EYE, EYE_R, HEAD_END, J, LIP, LOOK, P, TAIL          # noqa: E402

d = np.load(f"{B}/tusker_mesh.npz")
K = Kit(J, {"head": HEAD_END, "tail_4": (0, *TAIL[5])},
        {"root": .24, "spine_1": .26, "spine_2": .28, "chest": .28, "neck_1": .24, "neck_2": .20, "head": .15, "thigh": .15, "shin": .085, "arm": .12, "forearm": .070, "hock": .050, "wrist": .052, "foot": .05, "paw": .05, "*": .045}, 7)
rng = K.rng
WOUND = C(0, 1.03, .02)              # 오래된 창이 박힌 자리. 등의 맨 위 조금 뒤

jaw = lambda q: step(.004, -.004, q[:, 1] - LIP(q[:, 2])) * step(.965, 1.04, q[:, 2])
tail_from = lambda q: (q[:, 2] < -.775) & (np.abs(q[:, 0]) < .055)
stiff = lambda q: step(.70, .80, q[:, 2] + (q[:, 1] - .6) * .12)
bv, bf, bn, hv, hf, hn = [d[k] for k in ("body/v", "body/f", "body/n", "head/v", "head/f", "head/n")]
V, N = np.concatenate([bv, hv]), np.concatenate([bn, hn])
O = shade(V, N)
W = K.weights(V, None, tail_from, lambda q, s: np.zeros(len(q)), jaw, 0, stiff)
W = np.concatenate([K.spread(bv, bf, W[:len(bv)], 10), W[len(bv):]])
TREE = cKDTree(V)
own = lambda p, k=4: W[TREE.query(p, k=k)[1]].mean(1) if np.ndim(p) == 2 else W[TREE.query(p, k=k)[1]].mean(0)

UMBER, BLACK, ASH, MUD, FLESH = C(.066, .043, .026), C(.017, .013, .010), C(.105, .088, .068), C(.135, .098, .062), C(.150, .090, .070)
MOSS = C(.052, .070, .015)


def top(q, n):
    """이끼가 앉은 정도: 등과 어깨 위, 목덜미"""
    w = noise(q, 9) * .5 + noise(q, 24) * .5
    return step(.25, .80, n[:, 1] + .22 * w) * step(.74, .90, q[:, 1] + .05 * w) * step(.80, .60, q[:, 2]) * step(-.72, -.45, q[:, 2] + .06 * w)


def scar(q):
    return np.linalg.norm((q - WOUND) * C(1, .5, .8), axis=1)


def coat(q, n):
    w = noise(q, 7) * .5 + noise(q, 21) * .4
    c = mix(np.tile(UMBER, (len(q), 1)), BLACK, .55 + .22 * w)
    c = mix(c, ASH, step(.3, 1.4, w + .3 * step(.55, .35, q[:, 1])) * .35)
    c = mix(c, ASH * 1.1, step(.95, 1.25, q[:, 2]) * .38)                                      # 늙어 희끗한 주둥이
    return np.clip(c * (1 + .14 * noise(q, 60)[:, None]), .004, .9)


def hide(q, n, o):
    """털 밑의 살갗. A는 젖은 정도"""
    w = noise(q, 11) * .5 + noise(q, 34) * .5
    c = mix(coat(q, n) * .85, FLESH * .55, .25 + .2 * w)
    mud = step(.40, .16, q[:, 1] + .07 * w)
    c = mix(c, MUD * (.8 + .3 * w)[:, None], mud * .85)
    wet = .10 * mud
    c = mix(c, MOSS * .55, top(q, n) * .8)
    old = step(.080, .035, scar(q) + .012 * w)
    c = mix(c, C(.074, .043, .034) * (.85 + .35 * noise(q, 90))[:, None], old)                    # 아문 흉터의 맨살
    return np.clip(c, .004, .9), wet


# ---------- 살갗 ----------
o = O[:len(bv)]
c, wet = hide(bv, bn, o)
flat = lambda q, n: np.stack([np.where(np.abs(n[:, 0]) > .6, q[:, 2], q[:, 0]), np.where(np.abs(n[:, 0]) > .6, q[:, 1], q[:, 2])], -1) * 3.2
K.solid("skin", bv, bf, bn, np.c_[c * o[:, None], wet], W[:len(bv)], flat(bv, bn))
o = O[len(bv):]
c, wet = hide(hv, hn, o)
x = np.abs(hv[:, 0])
nose = step(1.262, 1.280, hv[:, 2] + (hv[:, 1] - .44) * -.22) * step(.115, .095, np.linalg.norm(hv[:, :2] - [0, .445], axis=1))
c = mix(c, C(.105, .062, .052) * (1 + .25 * noise(hv, 60))[:, None], nose)
c = mix(c, C(.012, .008, .007), step(.026, .014, np.linalg.norm((np.c_[x, hv[:, 1:]] - [.033, .447, 1.30]) * [1, .8, .35], axis=1)) * nose)
lips = np.exp(-((hv[:, 1] - LIP(hv[:, 2])) / .012) ** 2) * step(.95, .99, hv[:, 2])
c = mix(c, C(.040, .024, .022), lips * .85)
mouth = lambda q: (np.abs(q[:, 1] - LIP(q[:, 2])) < .034) & (np.abs(q[:, 0]) < .078) & (q[:, 2] > .97) & (q[:, 2] < 1.235)
inside = mouth(hv) | ((np.abs(hv[:, 1] - LIP(hv[:, 2])) < .009) & (np.abs(hn[:, 1]) > .55) & (hv[:, 2] > .93) & (hv[:, 2] < 1.25)) | ((np.abs(hv[:, 1] - LIP(hv[:, 2])) < .012) & (hn[:, 2] > .5) & (hv[:, 2] < 1.03))
c[inside] = (C(.105, .026, .024) * (.10 + .90 * step(1.02, 1.17, hv[:, 2]))[:, None])[inside]          # 목구멍 쪽은 어둡다
near_eye = np.linalg.norm(np.c_[x, hv[:, 1:]] - EYE, axis=1)
c = mix(c, C(.030, .020, .018), np.exp(-(near_eye / .034) ** 4) * .9)
pit = step(.030, .018, np.linalg.norm((np.c_[x, hv[:, 1:]] - [.034, .448, 1.285]) * [1, .8, .45], axis=1))
c = mix(c, C(.006, .004, .004), pit)
K.solid("skin", hv, hf, hn, np.c_[c * o[:, None], np.maximum(np.maximum(wet, nose * .60), lips * .10) * (1 - pit) * (1 - inside) + inside * .22 * step(1.06, 1.18, hv[:, 2])], W[len(bv):], flat(hv, hn))

# 귀: 찢기고 털이 난 큰 귀
for s, g in (("l", 1), ("r", -1)):
    b, tip = C(*EARS[0]) * C(g, 1, 1), C(*EARS[1]) * C(g, 1, 1)
    up = norm(tip - b)
    fwd = norm(C(.55 * g, .05, .84))
    fwd = norm(fwd - up * (fwd @ up))
    across = np.cross(up, fwd)
    H, wide = .215, .078
    u, t = np.meshgrid(np.linspace(-1, 1, 15), np.linspace(-.20, 1, 19))
    T = np.clip(t, 0, 1)
    wd = wide * np.clip(1 - T ** 2.1, .02, 1) ** .75 * (1 + .16 * np.sin(T * 3))
    torn = .030 * np.exp(-(((T - (.62 if g > 0 else .42)) / .05) ** 2)) * (u * g > .5)
    deep = .062 * (1 - T) ** .7 + .008
    base = b + up * (t * H)[..., None] + across * (u * (wd - torn))[..., None] - fwd * ((1 - u ** 2) * deep)[..., None] + fwd * (T ** 2 * .035)[..., None]
    nn = norm(np.cross(np.gradient(base, axis=1), np.gradient(base, axis=0)))
    nn = nn * np.sign((nn * fwd).sum(-1).mean())
    q = np.arange(15 * 19).reshape(19, 15)
    fa = np.concatenate([np.stack([q[:-1, :-1], q[:-1, 1:], q[1:, 1:]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[1:, 1:], q[1:, :-1]], -1).reshape(-1, 3)])
    vi, vo, nn = base.reshape(-1, 3), (base - nn * .007 * (1 - u[..., None] ** 8)).reshape(-1, 3), nn.reshape(-1, 3)
    n285 = len(vi)
    w = K.one(n285, "ear_" + s) * step(-.15, .15, t.ravel())[:, None]
    w += K.one(n285, "head") * (1 - w.sum(1, keepdims=True))
    dim = (.40 + .60 * np.maximum(T.ravel(), np.abs(u.ravel())))[:, None]
    K.solid("skin", vi, fa, nn, np.c_[np.tile(FLESH * .62, (n285, 1)) * dim, np.zeros(n285)], w, vi[:, :2] * 3)
    K.solid("skin", vo, fa, -nn, np.c_[np.tile(UMBER * .7, (n285, 1)), np.zeros(n285)], w, vi[:, :2] * 3)
    for side, count in ((-nn, 520), (nn, 200)):
        i = rng.integers(0, n285, count)
        i = i[t.ravel()[i] > -.1]
        k = len(i)
        L = rng.uniform(.022, .045, k)
        K.ribbons("fur_near" if count < 300 else "fur_far", (vo if count > 300 else vi)[i], side[i], np.tile(up, (k, 1)) + across * u.ravel()[i][:, None] * .5, L, rng.uniform(.010, .017, k), np.full(k, .18), np.tile(UMBER, (k, 1)) * rng.uniform(.5, 1.6, (k, 1)), np.full(k, .3), w[i], 2, .1, .1)


# ---------- 털 ----------
def groom(q, n):
    x, y, z = q.T
    g = np.sign(x)
    k = len(q)
    f = np.tile(C(0, -.42, -1.), (k, 1))
    f[:, 0] += g * .10
    leg = step(.46, .36, y)
    f = mix(f, np.tile(C(0, -1., -.20), (k, 1)), leg)
    side = step(.80, .62, y) * (1 - leg)
    f = mix(f, np.tile(C(0, -.95, -.62), (k, 1)), side * .7)
    head = step(.72, .84, z)
    f = mix(f, np.stack([g * .18, .30 * np.ones(k), -np.ones(k)], -1), head)
    beard = head * step(.52, .44, y + (z - .9) * .30)
    f = mix(f, np.tile(C(0, -1., -.45), (k, 1)), beard)
    L = np.full(k, .074) + .026 * step(.60, .85, y) + .030 * step(.52, .42, y) * (1 - leg)          # 배 밑으로 늘어진 털
    L = L * (1 - leg) + .034 * leg
    L = L * (1 - head) + head * np.interp(z, [.72, .9, 1.05, 1.25], [.066, .044, .030, .016])
    L = L + beard * .040 * step(1.20, 1.02, z)
    return norm(f), L * rng.uniform(.65, 1.25, k), head, leg


for v, f, n, w, oc, key in ((bv, bf, bn, W[:len(bv)], O[:len(bv)], "body"), (hv, hf, hn, W[len(bv):], O[len(bv):], "head")):
    for layer, share, wide in (("fur_far", .30, 1.5), ("fur_near", .62, .62)):
        def dens(q):
            z = q[:, 2]
            ax = np.c_[np.abs(q[:, 0]), q[:, 1:]]
            base = .52 * np.interp(z, [.8, 1.0, 1.25], [1, 2.0, 4.2])
            hoof = q[:, 1] > .075
            keep = (np.linalg.norm(ax - EYE, axis=1) > .036) & (z + (q[:, 1] - .44) * -.22 < 1.262) & (np.abs(q[:, 1] - LIP(z)) > .012 - .1 * (z < .97)) & ~mouth(q) & (scar(q) > .052)
            only = (z < .645) if key == "body" else (z > .615)
            return share * base * hoof * keep * only
        p, nn, ww, oo = K.scatter(v, f, n, dens, (w, oc[:, None]))
        fl, L, head, leg = groom(p, nn)
        col = coat(p, nn)
        m = top(p, nn)
        col = mix(col, MOSS * rng.uniform(.6, 1.5, (len(p), 1)), m * (rng.random(len(p)) < .72))
        L = L * (1 - .45 * m)
        mud = step(.32, .12, p[:, 1] + .05 * noise(p, 30))
        col = mix(col, MUD, mud * .75)
        lift = .16 + .10 * step(.5, .9, p[:, 1]) - .06 * leg
        K.ribbons(layer, p, nn, fl, L, np.interp(L, [.01, .03, .06, .10], [.008, .017, .026, .034]) * wide, lift, np.clip(col, .004, .9), .35 * (1 - m) * (1 - mud), ww, 3 if key == "body" else 2, .14, .22, np.clip(.45 + .55 * oo[:, 0], .4, 1))

# 갈기: 이마에서 어깨의 혹을 넘어 허리까지 곧추선 센털
z = np.linspace(-.42, .84, 90)
crest = np.array([V[m][np.argmax(V[m][:, 1])] * C(0, 1, 1) for m in ((np.abs(V[:, 2] - a) < .025) & (np.abs(V[:, 0]) < .04) for a in z)])
for layer, k, wide in (("mane_far", 1300, 1.5), ("mane_near", 2400, .62)):
    s = rng.uniform(0, 1, k)
    i = s * 88
    j = i.astype(int)
    root = crest[j] + (crest[j + 1] - crest[j]) * (i - j)[:, None]
    spread = np.interp(root[:, 2], [-.42, 0, .5, .84], [.030, .065, .075, .035])
    off = rng.normal(0, 1, k) * spread
    root[:, 0] = off
    i2 = TREE.query(root)[1]
    root = V[i2] * .5 + root * .5
    root[:, 1] = np.minimum(root[:, 1], V[i2][:, 1] + .004)
    keep = scar(root) > .058
    root, off, i2 = root[keep], off[keep], i2[keep]
    k = len(root)
    L = np.interp(root[:, 2], [-.42, -.15, .15, .55, .84], [.07, .15, .25, .24, .10]) * rng.uniform(.55, 1.2, k)
    way = np.c_[off * 6 + rng.normal(0, .18, k), np.interp(root[:, 2], [-.4, .3, .8], [.55, .85, .8]) + rng.normal(0, .15, k), -np.ones(k) * .9]
    g = rng.random(k)
    col = mix(np.tile(BLACK * 1.2, (k, 1)), UMBER * 1.3, g ** 1.5 * .9)
    col = mix(col, ASH * 1.0, (g > .88) * .7)
    K.ribbons(layer, root, N[i2], way, L, rng.uniform(.020, .036, k) * wide, np.full(k, .75), col, np.full(k, .15), W[i2], 4, .22, .55, np.interp(g, [0, 1], [.7, 1]))
# 꼬리 술과 턱수염
k = 150
t = rng.uniform(.55, 1, k)
line = np.array([(0, *a) for a in TAIL])
i = np.minimum((t * 5).astype(int), 4)
root = line[i] + (line[i + 1] - line[i]) * (t * 5 - i)[:, None]
out_ = norm(rng.normal(0, 1, (k, 3)) * C(1, .1, 1))
w = np.zeros((k, len(K.names)))
w[np.arange(k), [K.id[f"tail_{a}"] for a in i]] = 1
K.ribbons("fur_far", root + out_ * .010, out_, np.tile(C(0, -1, -.2), (k, 1)), rng.uniform(.08, .17, k), rng.uniform(.016, .028, k), np.full(k, .12), np.tile(BLACK * 1.5, (k, 1)), np.zeros(k), w, 3, .15, .3)

# ---------- 이끼 ----------
# 등에 두툼하게 앉은 이끼 뭉치. 짧고 촘촘한 띠를 세워 심는다
p, nn, ww = K.scatter(bv, bf, bn, lambda q: 2.0 * step(.80, .92, q[:, 1]) * (scar(q) > .062) * (q[:, 2] < .62), (W[:len(bv)],))
m = top(p, nn) * step(-.4, .5, noise(p, 13))
keep = rng.random(len(p)) < m
p, nn, ww = p[keep], nn[keep], ww[keep]
k = len(p)
K.ribbons("moss", p + nn * .004, nn, rng.normal(0, 1, (k, 3)), rng.uniform(.020, .036, k), rng.uniform(.014, .026, k), np.full(k, 1.1), np.tile(MOSS, (k, 1)) * rng.uniform(.55, 1.55, (k, 1)) * C(1.05, 1, 1), np.zeros(k), ww, 2, .3, .25)


# ---------- 바위, 고사리 ----------
def rigid(at):
    """돌과 풀은 휘지 않으니 가까운 뼈 하나를 통째로 따른다"""
    w = own(C(*at))
    w = np.where(w >= np.sort(w)[-2], w, 0)
    return w / w.sum()


rocks = glb.scan("rock_moss_set_02")
slabs = []
for key in ("rock08", "rock10", "rock12", "rock09"):
    v, t, uv, n = glb.decimate(rocks["rock_moss_set_02_" + key], 260)
    v = v - [(v[:, 0].min() + v[:, 0].max()) / 2, np.percentile(v[:, 1], 35), (v[:, 2].min() + v[:, 2].max()) / 2]
    slabs.append((v / max(np.ptp(v[:, 0]), np.ptp(v[:, 2])), t, uv, n))


def surface(x, z):
    """등 위의 한 점과 법선"""
    m = np.where((np.abs(bv[:, 0] - x) < .05) & (np.abs(bv[:, 2] - z) < .05) & (bn[:, 1] > .1))[0]
    i = m[np.argmin((bv[m, 0] - x) ** 2 + (bv[m, 2] - z) ** 2)]
    return bv[i], bn[i]


def frame(up, turn):
    a = norm(np.cross(up, C(np.sin(turn), 0, np.cos(turn))))
    return np.stack([a, up, np.cross(a, up)], 1)


for i, (x, z, size) in enumerate(((.135, .16, .125), (-.150, .06, .150), (.170, -.16, .105), (-.120, -.33, .115), (.075, -.40, .080), (-.185, .27, .090), (.205, .02, .075), (-.05, -.20, .060))):
    at, up = surface(x, z)
    v, t, uv, n = slabs[i % 4]
    R = frame(norm(up + rng.normal(0, .08, 3)), rng.uniform(0, 6.3))
    s = C(size, size * .80, size)
    vv = (v * s) @ R.T + at - up * size * .08
    K.solid("rock", vv, t, norm((n / s) @ R.T), np.c_[np.full(len(vv), rng.uniform(.75, 1.0)), np.clip((v[:, 1] + .12) / .2, .25, 1), np.zeros(len(vv)), np.ones(len(vv))], np.repeat(rigid(at)[None], len(vv), 0), uv)
fern = glb.decimate(glb.scan("fern_02")["fern_02_a"], 900)
v, t, uv, n = fern
v = v - [np.median(v[:, 0]), v[:, 1].min(), np.median(v[:, 2])]
v = v / max(np.ptp(v[:, 0]), np.ptp(v[:, 2]))
for i, (x, z, size) in enumerate(((.10, .30, .24), (-.13, .19, .30), (.165, .06, .26), (-.17, -.08, .22), (.10, -.27, .25), (-.06, -.43, .20), (-.20, -.22, .19), (.19, -.34, .20), (-.10, .42, .17), (.15, .43, .15))):
    at, up = surface(x, z)
    R = frame(norm(up + C(0, .5, 0)), rng.uniform(0, 6.3))
    vv = (v * size) @ R.T + at - up * .008
    K.solid("fern", vv, t, norm(norm(vv - at) * .5 + C(0, 1, 0)), np.c_[np.tile(C(1, 1, 1) * rng.uniform(.32, .52), (len(vv), 1)), np.ones(len(vv))], np.repeat(rigid(at)[None], len(vv), 0), uv)


# ---------- 창과 화살 ----------
def tube(name, line, r, color, w, n=9, wet=0., dirt=None, uvk=1., mark=0):
    line = np.asarray(line, float)
    m = len(line)
    r = np.broadcast_to(np.asarray(r, float), m)
    along = norm(np.gradient(line, axis=0))
    side = norm(np.cross(along, [.03, .2, 1.]))
    for i in range(1, m):                                   # 꼬이지 않게 앞 마디의 옆을 이어받는다
        side[i] = norm(side[i - 1] - along[i] * (side[i - 1] @ along[i]))
    up = np.cross(along, side)
    k = np.linspace(0, 2 * np.pi, n)
    nn = side[:, None] * np.cos(k)[None, :, None] + up[:, None] * np.sin(k)[None, :, None]
    v = line[:, None] + nn * r[:, None, None]
    i = np.arange(m * n).reshape(m, n)
    f = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])
    t = np.linspace(0, 1, m)
    c = np.broadcast_to(np.asarray(color, float), (m, 3)) if np.ndim(color) != 1 else np.tile(np.asarray(color, float), (m, 1))
    c = np.repeat(c, n, 0) * (1 + .12 * rng.normal(0, 1, (m * n, 1)))
    run = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
    uv = np.stack([np.tile(k / (2 * np.pi), m), np.repeat(run * uvk, n)], -1) + [mark, 0]
    K.solid(name, v.reshape(-1, 3), f, nn.reshape(-1, 3), np.c_[np.clip(c, .004, .95), np.full(m * n, wet)], np.repeat(np.asarray(w)[None], m * n, 0) if np.ndim(w) == 1 else np.repeat(w, n, 0), uv)


WOOD, IRON = C(.130, .098, .068), C(.105, .070, .050)


def shaft(at, way, length, r, bone=None, broken=True, name="spear", mark=0):
    at, way = C(*at), norm(C(*way))
    w = rigid(at) if bone is None else np.eye(len(K.names))[K.id[bone]]
    t = np.linspace(-.05, 1, 22 if r > .012 else 9)
    line = at + way * (t * length)[:, None] + norm(np.cross(way, [0, 1, .1])) * (np.sin(t * 3) * length * .012)[:, None]
    tube(name, line, r * (1 - .12 * t + .05 * np.sin(t * 17 + r * 900)), WOOD, w, 14 if r > .012 else 8, mark=mark)
    if broken:                                              # 부러진 끝의 가시
        for a in range(5):
            side = norm(np.cross(way, rng.normal(0, 1, 3)))
            b = line[-1] + side * r * .6
            tube(name, [b - way * r, b + way * r * rng.uniform(1.5, 5)], [r * .35, r * .05], WOOD * 1.7, w, 5, mark=mark)
    return w


# 맨 위의 큰 창. 오래전 누군가 거의 잡을 뻔했다. 여기가 약한 곳이다
w = shaft(WOUND - C(0, .03, 0), (.10, 1, -.28), .40, .0125, "spine_2", mark=10)               # 10을 더한 것은 밀어 넣으면 함께 내려간다
tube("spear", [WOUND + C(0, .012, -.006), WOUND + C(.004, .050, -.016)], [.019, .017], IRON, w, 9)          # 창날의 목
q = norm(C(.10, 1, -.28))                                   # 자루에 촘촘히 감긴 삭은 가죽끈. 끝은 풀려 늘어졌다
sx = norm(np.cross(q, [0, .1, 1])); sy = np.cross(q, sx)
for low, high, turns, thick in ((.150, .222, 13, .0032), (.262, .276, 3, .0030)):
    k = np.linspace(0, turns * 2 * np.pi, turns * 12)
    h = np.linspace(low, high, len(k))[:, None]
    c0 = WOUND - C(0, .03, 0) + q * h + norm(np.cross(q, [0, 1, .1])) * np.sin(h / .40 * 3) * .0048      # 휜 자루를 따라간다
    rr = .0128 + .0006 * np.sin(k * 3.7)
    tube("spear", c0 + sx * (np.cos(k) * rr)[:, None] + sy * (np.sin(k) * rr)[:, None], thick * (1 + .15 * np.sin(k * 1.9)), C(.085, .042, .026), w, 6, mark=10)
for a, long in ((0.4, .070), (2.2, .045), (4.0, .085)):
    d = sx * np.cos(a) + sy * np.sin(a); t = np.linspace(0, 1, 8)[:, None]
    tube("spear", WOUND - C(0, .03, 0) + q * .150 + norm(np.cross(q, [0, 1, .1])) * .0043 + d * .0140 + d * .016 * t - C(0, 1, 0) * long * t ** 1.3 + sx * .004 * np.sin(t * 7), .0026 * (1 - .5 * t[:, 0]), C(.075, .040, .026), w, 5, mark=10)
for at, way, length, r in (((.215, -.05), (.9, .75, -.4), .26, .0095), ((-.20, .30), (-1, .55, -.25), .20, .0095), ((.13, -.50), (.6, .9, -.7), .22, .009), ((-.23, -.30), (-1, .35, -.5), .13, .009)):
    p0, up = surface(*at)
    shaft(p0, way, length, r)
for at, way in (((.24, .18), (1, .5, .2)), ((-.24, .02), (-1, .6, .1)), ((-.18, -.48), (-.8, .7, -.5)), ((.10, .50), (.6, 1, .1))):
    p0, up = surface(*at)
    shaft(p0, way, .125, .0035, broken=False)

# ---------- 엄니, 굽, 이, 눈 ----------
IVORY, STAIN = C(.40, .31, .185), C(.070, .045, .026)


def curve(points, m):
    q = np.array(points, float)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
    t = np.linspace(0, s[-1], m)
    out = np.stack([np.interp(t, s, q[:, i]) for i in range(3)], -1)
    for _ in range(int(m * .9)):
        out[1:-1] = out[1:-1] * .5 + (out[:-2] + out[2:]) * .25
    return out


BIG = [(.080, .440, 1.085), (.128, .452, 1.135), (.190, .470, 1.190), (.255, .530, 1.250), (.292, .635, 1.290), (.285, .750, 1.285), (.245, .850, 1.240)]
SMALL = [(.095, .505, 1.075), (.140, .500, 1.105), (.180, .535, 1.125), (.190, .595, 1.120)]
for s, g in (("l", 1), ("r", -1)):
    m = C(g, 1, 1)
    line = curve(BIG, 30) * m
    t = np.linspace(0, 1, 30)
    r = .0400 * (1 - t ** 2.2 * .96) * (1 - .10 * np.exp(-((t - .5) / .1) ** 2))
    col = mix(np.tile(STAIN, (30, 1)), IVORY, step(.05, .85, t + .10 * np.sin(t * 23))) * (1 - .25 * step(.85, 1, t))[:, None]
    head = np.eye(len(K.names))[K.id["head"]]
    tube("tusk_" + s, line, r, col, head, 15, .3, uvk=1.2)
    cut_at = 9                                              # 부러지고 남는 밑동
    tube("stump_" + s, line[:cut_at], r[:cut_at] * .985, col[:cut_at], head, 13, .3, uvk=1.2)
    e = norm(line[cut_at - 1] - line[cut_at - 2])
    for a in range(9):
        off = norm(np.cross(e, rng.normal(0, 1, 3))) * r[cut_at - 1] * rng.uniform(.1, .75)
        tube("stump_" + s, [line[cut_at - 1] + off - e * .012, line[cut_at - 1] + off + e * rng.uniform(.008, .045)], [r[cut_at] * .42, .002], IVORY * 1.15, head, 6, .2)
    line = curve(SMALL, 12) * m
    t = np.linspace(0, 1, 12)
    tube("horn", line, .024 * (1 - t ** 2 * .95), mix(np.tile(STAIN, (12, 1)), IVORY * .9, step(.1, .7, t)), head, 10, .3, uvk=1.2)
    # 두 갈래 굽과 며느리발톱
    for bone, toe, k in (("paw", f"ftoe_{s}", 1.08), ("foot", f"htoe_{s}", .98)):
        c0 = P[f"{bone}_{s}"]
        w = np.eye(len(K.names))[K.id[toe]] * .85 + np.eye(len(K.names))[K.id[f"{bone}_{s}"]] * .15
        for dx in (-1, 1):
            th, ph = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 2 * np.pi, 15), indexing="ij")
            a = .036 * k * (1 - .32 * th)
            z0 = c0[2] + .030 + .010 * th
            v = np.stack([c0[0] + dx * .033 * k + np.cos(ph) * a * .92 + dx * (1 - th) * .006, .002 + th * .078, z0 + np.sin(ph) * a * np.where(np.sin(ph) > 0, 1.85, 1.15) + (1 - th) * .018], -1).reshape(-1, 3)
            i = np.arange(135).reshape(9, 15)
            f = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])
            nn = norm(np.stack([np.cos(ph), np.full(ph.shape, .25), np.sin(ph)], -1).reshape(-1, 3))
            K.solid("horn", v, f, nn, np.c_[np.tile(C(.070, .054, .040), (135, 1)) * (.55 + .8 * th.reshape(-1, 1)), np.full(135, .2)], np.repeat(w[None], 135, 0), np.stack([ph.ravel() / 6.28, th.ravel() * .25], -1))
            b = C(c0[0] + dx * .040, .088, c0[2] - .055)
            tube("horn", [b + C(0, .02, .02), b, b + C(dx * .006, -.034, -.012)], [.016, .017, .004], C(.060, .046, .034), np.eye(len(K.names))[K.id[f"{bone}_{s}"]], 8, .2)
    for i, z0 in enumerate(np.linspace(1.06, 1.21, 6)):     # 아랫니와 윗니
        x0 = .050 - i * .004
        tube("horn", [(g * x0, LIP(z0) + .016, z0), (g * x0, LIP(z0) - .008, z0 + .002)], [.0105, .004], IVORY * .7, head, 6, .3)
        tube("horn", [(g * x0 * .9, LIP(z0) - .016, z0 + .014), (g * x0 * .9, LIP(z0) + .008, z0 + .016)], [.0105, .004], IVORY * .75, np.eye(len(K.names))[K.id["jaw"]], 6, .3)
th, ph = np.meshgrid(np.linspace(0, np.pi, 13), np.linspace(0, 2 * np.pi, 17), indexing="ij")          # 혀
b = np.stack([np.sin(th) * np.cos(ph), np.cos(th), np.sin(th) * np.sin(ph)], -1).reshape(-1, 3)
v = b * C(.040, .013, .100) + C(0, 0, 1.115)
v[:, 1] += LIP(v[:, 2]) - .016 - .008 * np.exp(-(v[:, 0] / .010) ** 2) * (b[:, 1] > 0)
i = np.arange(13 * 17).reshape(13, 17)
f = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])
K.solid("skin", v, f, norm(b / C(.040, .013, .100)), np.c_[np.tile(C(.21, .070, .062), (len(v), 1)) * (.5 + .5 * step(1.03, 1.16, v[:, 2]))[:, None], np.full(len(v), .22)], K.one(len(v), "jaw"), v[:, [0, 2]] * 3)
K.eye(EYE, EYE_R, LOOK)
os.makedirs(f"{B}/tusker", exist_ok=True)
K.save(f"{B}/tusker/parts.npz")
subprocess.run([sys.executable, os.path.join(HERE, "wolf_build.py"), f"{B}/tusker", OUT], check=True, stdout=subprocess.DEVNULL)
