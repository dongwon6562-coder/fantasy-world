"""고양이: 둥근 덩어리로 몸을 빚고, 줄무늬 털을 심는다.

python cat.py <작업 폴더>    (cat_parts.npz를 쓴다. 다음은 wolf_build.py)
미터, y가 위, 머리가 +z. 어깨 높이 약 25cm.
"""
import sys

import numpy as np

sys.argv = [sys.argv[0], sys.argv[1]]
from kit import C, Kit, linear, mix, noise, norm, shade, skeleton, step  # noqa: E402
from wolf_body import ball, cone, cut, join, mesh, slope  # noqa: E402

B = sys.argv[1]
TAIL = [(.235, -.175), (.215, -.225), (.190, -.275), (.165, -.322), (.145, -.368), (.130, -.415)]
FORE = [(.022, .235, .085), (.032, .170, .115), (.032, .135, .070), (.030, .045, .085), (.030, .018, .092), (.030, .008, .112)]
HIND = [(.026, .205, -.135), (.040, .135, -.100), (.032, .066, -.165), (.032, .020, -.140), (.032, .008, -.118)]
EARS = [(.0225, .3200, .184), (.036, .354, .182)]
J = skeleton([("root", .225, -.135), ("spine_1", .235, -.070), ("spine_2", .235, 0), ("chest", .225, .065), ("neck_1", .240, .115), ("neck_2", .262, .145), ("head", .285, .170), ("jaw", .280, .197)], TAIL, FORE, HIND, EARS)
EYE, ER, LOOK = C(.0158, .3010, .2160), .0088, norm(C(.36, .05, .93))
EX = norm(np.cross([0, 1, 0], LOOK)); EY = np.cross(LOOK, EX); a = np.radians(14); EX, EY = EX * np.cos(a) + EY * np.sin(a), EY * np.cos(a) - EX * np.sin(a)
fold = lambda q: np.concatenate([np.abs(q[..., :1]), q[..., 1:]], -1)


def paw(x, p, s=1.):
    d = ball(x, p + C(0, -.004, .006), (.0118 * s, .0125, .0150))
    for dx, dz in ((-.0078, .0145), (-.0028, .0185), (.0028, .0185), (.0078, .0145)): d = join(d, ball(x, C(p[0] + dx * s, .0068, p[2] + dz), (.0046, .0062, .0072)), .003)
    return np.maximum(d, .0004 - x[..., 1])


def body(q):
    x = fold(q); d = ball(x, (0, .200, .062), (.046, .060, .085)); d = join(d, ball(x, (0, .200, -.035), (.046, .053, .100)), .03); d = join(d, ball(x, (0, .205, -.130), (.042, .052, .056)), .03)
    d = join(d, cone(x, (0, .240, .085), (0, .242, -.140), .020, .022), .03); d = join(d, cone(x, (0, .228, .085), (0, .284, .165), .040, .031), .025)
    for i in range(5): d = join(d, cone(x, (0, *TAIL[i]), (0, *TAIL[i + 1]), .0128 - i * .0008, .0120 - i * .0008), .006 if i else .02)
    s, a, f, w, p = [C(*c) for c in FORE[:5]]; g = join(cone(x, s, a, .026, .022, (.75, 1, 1)), cone(x, a, f, .021, .0165), .015); d = join(d, g, .018); l = join(cone(x, f, f * .4 + w * .6, .0155, .0112), cone(x, f * .4 + w * .6, w, .0112, .0100), .006); l = join(l, cone(x, w, p, .0100, .0095), .005); d = join(d, l, .010); d = join(d, paw(x, p), .005)
    t, k, h, m = [C(*c) for c in HIND[:4]]; g = cone(x, t, k, .038, .024, (.66, 1, 1)); g = join(g, cone(x, t + C(0, -.02, -.02), k * .4 + h * .6, .026, .011, (.7, 1, 1)), .018); d = join(d, g, .018); l = join(cone(x, k, h, .0175, .0092), cone(x, h + C(0, .006, -.004), m, .0088, .0095), .006); d = join(d, l, .010); return join(d, paw(x, m, .95), .005)


def skull(q):
    x = fold(q); d = ball(x, (0, .3015, .188), (.0350, .0310, .0370)); d = join(d, cone(x, (0, .245, .120), (0, .284, .168), .036, .029), .018); d = join(d, ball(x, (.0195, .2895, .197), (.0165, .0150, .0200)), .010)
    d = join(d, cone(x, (0, .3045, .208), (0, .2950, .2325), .0125, .0066), .009); d = join(d, ball(x, (.0070, .2852, .2310), (.0086, .0068, .0090)), .0045); d = join(d, ball(x, (0, .2775, .2265), (.0085, .0058, .0095)), .005)
    d = join(d, ball(x, (0, .2925, .2372), (.0040, .0027, .0026)), .0025); d = cut(d, cone(x, (0, .2905, .2408), (0, .2835, .2405), .0006, .0006), .001)
    line = .2815 - .0012 * np.cos(x[..., 0] * 230.); gap = np.maximum(np.maximum(np.abs(x[..., 1] - line) - .0006, .217 - x[..., 2]), x[..., 0] - .0165); d = cut(d, gap, .0014)
    e = x - EYE; r = np.linalg.norm(e, axis=-1); d = join(d, r - ER - .0010, .005); ex, ey, ez = e @ EX, e @ EY, e @ LOOK; slit = np.maximum(np.abs(ey) - .0052 * np.clip(1 - (ex / .0090) ** 2, 0, 1) ** .55, np.abs(ex) - .0086); d = cut(d, np.maximum(slit, -ez), .0008); return np.maximum(d, -(r - ER - .0001))


bv, bf = mesh(body, (-.075, -.004, -.44), (.075, .31, .19), .0021); hv, hf = mesh(skull, (-.05, .235, .115), (.05, .345, .250), .0009)
import fast_simplification as fs  # noqa: E402
(bv, bf), (hv, hf) = [fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - n / len(f)) for v, f, n in ((bv, bf, 9000), (hv, hf, 13000))]
bv, hv = bv.astype(float), hv.astype(float); bn, hn = slope(body, bv, .001), slope(skull, hv, .0004); print("살", len(bf), len(hf))
K = Kit(J, {"head": (0, .29, .23), "tail_4": (0, *TAIL[5])}, {"root": .045, "spine_1": .045, "spine_2": .048, "chest": .048, "neck_1": .036, "neck_2": .030, "head": .028, "thigh": .030, "arm": .020, "*": .010})
no = lambda v, *a: np.zeros(len(v)); tail = lambda v: v[:, 2] < -.165; stiff = lambda v: step(.155, .180, v[:, 2] + (v[:, 1] - .28) * .4); jaw = lambda v: step(.2820, .2805, v[:, 1]) * step(.205, .220, v[:, 2])

# ---------- 무늬: 누런 줄무늬에 흰 가슴과 발 ----------
BASE, DARK, PALE, WHITE = linear(C(.62, .43, .27)), linear(C(.38, .22, .12)), linear(C(.76, .62, .46)), linear(C(.86, .82, .76))
wave = lambda t: step(-.15, .55, np.sin(t))


def coat(q, n, head):
    x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]; k = len(q); w = noise(q, 26) * .5 + noise(q, 70) * .3; c = mix(np.tile(BASE, (k, 1)), PALE, step(.190, .150, y + w * .008) * (y > .12) * .7)
    side = wave(z * 210 + w * 1.6 + (y - .2) * 26 * np.sign(z + .02)) * step(.165, .200, y + w * .006); spine = step(.012, .006, x + w * .002) * step(.24, .25, y); limbs = wave(y * 330 + w * 1.4) * step(.17, .15, y) * step(.02, .03, x); ring = np.linalg.norm(q[:, 1:] - C(*TAIL[0]), axis=1); rings = wave(ring * 190 + w) * (z < -.18)
    c = mix(c, DARK, np.clip(side * (z > -.18) * .85 + spine * .8 + limbs * .55 + rings * .8, 0, .92)); bib = step(.085, .110, z + (y - .16) * .5) * step(.030, .018, x + w * .004) * step(.3, -.2, n[:, 1] - n[:, 2] * .8) * step(.275, .262, y); c = mix(c, WHITE, np.clip(bib + step(.042, .032, y + w * .004) + step(.150, .143, y) * (x < .03) * (np.abs(z) < .10) * .8 + (z < -.180) * step(.21, .222, ring), 0, 1))
    if head:
        f = step(.150, .172, z); h = mix(np.tile(BASE, (k, 1)), PALE, step(.300, .290, y) * .4); m = wave(x * 640 + .9 + w * .8) * step(.306, .314, y) * step(.228, .218, z) * step(.170, .180, z); eye = np.linalg.norm(np.c_[x, y, z] - EYE, axis=1); stripe = np.exp(-((y - .2985 + (z - .205) * .25) / .0022) ** 2) * step(.212, .200, z) + np.exp(-((y - .2890 + (z - .205) * .25) / .0020) ** 2) * step(.205, .195, z)
        h = mix(h, DARK, np.clip(m * .85 + stripe * .7, 0, .9)); h = mix(h, PALE * 1.15, np.exp(-((eye - .0118) / .0025) ** 2) * .75); h = mix(h, WHITE, np.clip(step(.2925, .2885, y + w * .001) * step(.198, .212, z) + step(.0050, .0025, x) * step(.226, .232, z) * .0, 0, 1)); c = mix(c, h, f)
    return np.clip(c * (1 + w[:, None] * .14), .004, .95)


def groom(q, n, head):
    x, y, z = q.T; sg = np.sign(x); k = len(q); f = np.tile(C(0, -.35, -1.), (k, 1)); f[:, 0] += sg * .1; leg = step(.135, .110, y) * (np.abs(x) > .012); f = mix(f, np.tile(C(0, -1., -.15), (k, 1)), leg); tl = z < -.180; f[tl] = C(0, -.45, -1.)
    neck = step(.095, .130, z); f = mix(f, np.tile(C(0, -.8, -.6), (k, 1)), neck); L = np.full(k, .0150) + .004 * step(.17, .15, y) - .0075 * leg; L[tl] = .0185; L += .003 * neck; L *= 1 - .45 * step(.03, .015, y)
    if head:
        h = step(.155, .180, z); g = np.stack([sg * (.25 + .5 * step(.215, .19, z)), np.where(y > .305, .5, -.35) * step(.232, .215, z), -np.ones(k)], -1); f = mix(f, g, h); cheek = step(.212, .195, z) * step(.302, .288, y) * step(.015, .028, np.abs(x)); L = L * (1 - h) + h * (np.interp(z, [.18, .205, .225, .24], [.0095, .0065, .0036, .0022]) + .008 * cheek)
    return norm(f), L


wb = K.weights(bv, bf, tail, no, no, 6); wh = K.weights(hv, hf, tail, no, jaw, 3, stiff)
ob, oh = shade(bv, bn), np.clip(.8 + .25 * hn[:, 1], .55, 1)
K.solid("skin", bv, bf, bn, np.c_[coat(bv, bn, False) * .55 * ob[:, None], np.zeros(len(bv))], wb)
c = coat(hv, hn, True) * .62; x, y, z = np.abs(hv[:, 0]), hv[:, 1], hv[:, 2]; nose = step(.2355, .2368, z) * step(.2882, .2890, y - x * .45) * step(.2948, .2936, y) * step(.0044, .0036, x); lip = np.exp(-((y - (.2815 - .0012 * np.cos(x * 230))) / .0011) ** 2) * step(.216, .220, z) * (x < .0175); e = np.linalg.norm(np.c_[x, y, z] - EYE, axis=1); lid = np.exp(-(e / .0104) ** 10)
c = mix(c, linear(C(.66, .38, .34)), nose); c = mix(c, linear(C(.30, .16, .13)), np.maximum(lip * .85, lid * .85)); K.solid("skin", hv, hf, hn, np.c_[c, np.maximum(nose * .5, lip * .2)], wh)
for name, share, wide in (("fur_far", .20, 2.3), ("fur_near", .30, 1.55)):
    dens = lambda m: share * np.interp(groom(m, np.tile(C(0, 1., 0), (len(m), 1)), False)[1], [.005, .008, .015, .022], [22, 14, 8.0, 6.5]) * (m[:, 2] < .152) * (m[:, 1] > .004)
    p, n, w = K.scatter(bv, bf, bn, dens, (wb,)); k = len(p); f, L = groom(p, n, False); L *= K.rng.uniform(.7, 1.25, k); K.ribbons(name, p, n, f, L, np.interp(L, [.004, .010, .02], [.0026, .0050, .0072]) * wide, np.full(k, .16) + .2 * (p[:, 2] < -.18), coat(p, n, False), np.zeros(k), w, 2, .16, .15, np.clip(.75 + .25 * n[:, 1], .5, 1))
    def dens(m):
        bare = (m[:, 2] > .2358) & (m[:, 1] > .2886) & (m[:, 1] < .2942) & (np.abs(m[:, 0]) < .0040); mouth = (np.abs(m[:, 1] - .2808) < .0010) & (m[:, 2] > .216) & (np.abs(m[:, 0]) < .017); return share * np.interp(m[:, 2], [.15, .18, .21, .235], [12, 20, 46, 80]) * ~bare * ~mouth * (np.linalg.norm(np.abs(m * C(1, 0, 0)) + m * C(0, 1, 1) - EYE, axis=1) > .0098) * (m[:, 2] > .138)
    p, n, w = K.scatter(hv, hf, hn, dens, (wh,)); k = len(p); f, L = groom(p, n, True); L *= K.rng.uniform(.7, 1.25, k); K.ribbons(name, p, n, f, L, np.interp(L, [.002, .005, .012, .02], [.0012, .0021, .0042, .0060]) * wide, np.full(k, .20), coat(p, n, True), np.zeros(k), w, 2, .16, .05, np.clip(.8 + .2 * n[:, 1], .6, 1))
# 귀
for sd, sg in (("l", 1), ("r", -1)):
    b = C(EARS[0][0] * sg, *EARS[0][1:]); up = norm(C(.30 * sg, 1, -.06)); fwd = norm(C(.42 * sg, .10, .90)); fwd = norm(fwd - up * (fwd @ up)); ac = np.cross(up, fwd); u, t = np.meshgrid(np.linspace(-1, 1, 13), np.linspace(-.30, 1, 13)); T = np.clip(t, 0, 1); wd = .0215 * np.clip(1 - T ** 1.35, .02, 1) ** .85; deep = .0135 * (1 - T) ** .7 + .001; H = .034
    base = b + up * (t * H)[..., None] + ac * (u * wd)[..., None] - fwd * ((1 - u ** 2) * deep)[..., None]; nn = norm(np.cross(np.gradient(base, axis=1), np.gradient(base, axis=0))); nn *= np.sign((nn * fwd).sum(-1).mean()); q = np.arange(169).reshape(13, 13); fa = np.concatenate([np.stack([q[:-1, :-1], q[:-1, 1:], q[1:, 1:]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[1:, 1:], q[1:, :-1]], -1).reshape(-1, 3)])
    vi, vo = base.reshape(-1, 3), (base - nn * .0011 * (1 - u[..., None] ** 8)).reshape(-1, 3); nn = nn.reshape(-1, 3); w = K.one(169, "ear_" + sd) * step(-.2, .1, t.ravel())[:, None]; w += K.one(169, "head") * (1 - w.sum(1, keepdims=True)); ci = np.tile(linear(C(.74, .47, .40)), (169, 1)) * (.35 + .65 * np.maximum(T.ravel(), np.abs(u.ravel())))[:, None]; co = np.tile(BASE * .8, (169, 1)); co = mix(co, DARK, T.ravel() ** 2 * .6)
    K.solid("skin", vi, fa, nn, np.c_[ci, np.zeros(169)], w); K.solid("skin", vo, fa[:, ::-1], -nn, np.c_[co, np.zeros(169)], w)
    p, n, ww, cc = K.scatter(vo, fa[:, ::-1], -nn, lambda m: np.full(len(m), 45.), (w, co)); k = len(p); K.ribbons("fur_near", p, n, np.tile(up, (k, 1)), K.rng.uniform(.0035, .006, k), np.full(k, .0026), np.full(k, .15), cc * 1.4, np.zeros(k), ww, 2, .1, 0)
    side = np.abs(u.ravel()[fa]).min(1) > .45; p, n, ww = K.scatter(vi, fa[side], nn, lambda m: np.full(len(m), 14.), (w,)); k = len(p); inward = norm(b + up * .012 - p); K.ribbons("fur_near", p, n, inward + up * .5, K.rng.uniform(.007, .013, k), np.full(k, .0026), np.full(k, .4), np.tile(PALE * .55, (k, 1)), np.zeros(k), ww, 2, .2, 0)
# 수염
k = 14
for sg in (1, -1):
    p = np.c_[sg * K.rng.uniform(.010, .015, k), K.rng.uniform(.283, .289, k), K.rng.uniform(.229, .234, k)]; way = norm(np.c_[np.full(k, sg * 1.), K.rng.uniform(-.25, .25, k), K.rng.uniform(-.45, .05, k)]); L = K.rng.uniform(.035, .055, k); s = np.linspace(0, 1, 5)[None, :, None]; pts = p[:, None] + way[:, None] * L[:, None, None] * s - C(0, .009, 0) * s ** 2; o = np.stack([pts - C(0, .00022, 0) * (1.2 - s), pts + C(0, .00022, 0) * (1.2 - s)], 2).reshape(-1, 3); g = np.arange(k)[:, None] * 10 + np.arange(4)[None] * 2; f = np.stack([g, g + 1, g + 3, g, g + 3, g + 2], -1).reshape(-1, 3); K.solid("whisker", o, f, np.tile(C(0, .6, .8), (len(o), 1)), np.c_[np.tile(C(.75, .73, .70), (len(o), 1)), np.zeros(len(o))], K.one(len(o), "head"))
K.eye(EYE, ER, LOOK); K.save(f"{B}/parts.npz")
