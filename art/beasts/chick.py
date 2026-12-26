"""병아리: 솜털이 보송한 작은 몸. 뼈는 몸통, 머리, 날개 둘, 다리 둘.

python chick.py <작업 폴더>    (parts.npz를 쓴다. 다음은 wolf_build.py)
"""
import sys

import numpy as np

sys.argv = [sys.argv[0], sys.argv[1]]
from kit import C, Kit, linear, mix, noise, norm, shade, step  # noqa: E402
from wolf_body import ball, cone, join, mesh, slope  # noqa: E402

J = [("root", C(0, .046, 0), None), ("head", C(0, .064, .012), "root")] + [(f"{n}_{s}", C(x * g, y, z), "root") for s, g in (("l", 1), ("r", -1)) for n, x, y, z in (("wing", .020, .056, .004), ("leg", .011, .032, .000))]
K = Kit(J, {}, {}); fold = lambda q: np.concatenate([np.abs(q[..., :1]), q[..., 1:]], -1); EYE = C(.0118, .0835, .0250)


def body(q):
    x = fold(q); d = ball(x, (0, .047, -.001), (.0235, .0215, .0285)); d = join(d, ball(x, (0, .055, .013), (.0165, .0175, .0165)), .010); d = join(d, ball(x, (0, .0800, .0185), (.0140, .0135, .0150)), .008); d = join(d, ball(x, (0, .052, -.028), (.008, .008, .010)), .010); return join(d, ball(x, (.0215, .050, -.002), (.0055, .010, .0165)), .003)


v, f = mesh(body, (-.04, .015, -.05), (.04, .105, .045), .0014); import fast_simplification as fs  # noqa: E401,E402
v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - 3600 / len(f)); v = v.astype(float); n = slope(body, v, .0005)


def weights(q):
    w = np.zeros((len(q), len(K.names))); h = step(.060, .070, q[:, 1] + q[:, 2] * .3); w[:, K.id["head"]] = h
    for s, g in (("l", 1), ("r", -1)): w[:, K.id["wing_" + s]] = step(.0205, .0235, q[:, 0] * g) * (1 - h)
    w[:, 0] = 1 - w.sum(1); return w


YOLK, CREAM, BROWN = linear(C(.93, .76, .36)), linear(C(.95, .87, .62)), linear(C(.72, .52, .26)); col = lambda q: mix(mix(np.tile(YOLK, (len(q), 1)), CREAM, step(.050, .032, q[:, 1]) * .8 + step(.0, 1, noise(q, 110)) * .3), BROWN, step(.009, .003, np.abs(q[:, 0])) * step(.055, .063, q[:, 1]) * step(.022, .008, q[:, 2]) * .55)
K.solid("skin", v, f, n, np.c_[col(v) * .55 * shade(v, n)[:, None], np.zeros(len(v))], weights(v))
for name, dens, wide in (("fur_far", 16., 2.1), ("fur_near", 34., 1.5)):
    bare = lambda m: (np.linalg.norm(np.abs(m * C(1, 0, 0)) + m * C(0, 1, 1) - EYE, axis=1) > .0036) & (np.linalg.norm(m - C(0, .080, .0335), axis=1) > .0040); p, nn = K.scatter(v, f, n, lambda m: dens * bare(m)); k = len(p); head = step(.066, .074, p[:, 1]); L = (.0088 * (1 - head) + .0055 * head) * K.rng.uniform(.6, 1.3, k)
    K.ribbons(name, p, nn, np.tile(C(0, -.55, -1), (k, 1)), L, np.interp(L, [.003, .010], [.0022, .0042]) * wide, np.full(k, .42), np.clip(col(p), 0, .95), np.zeros(k), weights(p), 2, .5, .1, np.clip(.75 + .25 * nn[:, 1], .5, 1))


def tube(a, b, ra, rb, c, bone, m=8, wet=.35):
    a, b = C(*a), C(*b); z = norm(b - a); x = norm(np.cross(z, C(.1, .2, 1))); y = np.cross(z, x); t, o = np.meshgrid(np.linspace(0, 1, 5), np.linspace(0, 2 * np.pi, m + 1), indexing="ij"); r = ra + (rb - ra) * t; r[-1] *= .2; u = np.cos(o)[..., None] * x + np.sin(o)[..., None] * y; p = (a + (b - a) * t[..., None] + u * r[..., None]).reshape(-1, 3); q = np.arange(5 * (m + 1)).reshape(5, m + 1); g = np.concatenate([np.stack([q[:-1, :-1], q[1:, 1:], q[:-1, 1:]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[1:, :-1], q[1:, 1:]], -1).reshape(-1, 3)]); K.solid("skin", p, g, u.reshape(-1, 3), np.c_[np.tile(linear(C(*c)), (len(p), 1)), np.full(len(p), wet)], K.one(len(p), bone))


HORN = (.80, .55, .34)
tube((0, .0805, .0305), (0, .0790, .0400), .0033, .0008, HORN, "head"); tube((0, .0785, .0300), (0, .0780, .0378), .0028, .0008, HORN, "head")
for s, g in (("l", 1), ("r", -1)):
    b = "leg_" + s; tube((.011 * g, .034, 0), (.0115 * g, .017, -.004), .0040, .0019, HORN, b); tube((.0115 * g, .018, -.004), (.0115 * g, .0025, .001), .0018, .0016, HORN, b)
    for dx, dz in ((-.006, .012), (0, .015), (.006, .012), (0, -.008)): tube((.0115 * g, .0024, .001), (.0115 * g + dx, .0010, .001 + dz), .0014, .0006, HORN, b, 6)
K.eye(EYE, .0031, (.93, .05, .30)); K.save(f"{sys.argv[1]}/parts.npz")
