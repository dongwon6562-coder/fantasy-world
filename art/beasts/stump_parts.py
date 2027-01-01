"""걷는 그루터기: 썩은 숲에서 일어난 나무 밑동. 몸통과 뿌리 다리, 가지 팔을 마디마다 따로 빚는다.

gv python stump_parts.py <작업 폴더> <출력.glb>
미터, y가 위, 앞이 +z. 팔다리 마디는 +x로 뻗고 제 관절이 원점이다.
정점 색(places.gdshader): R 가림, B 밝기. 조각 이름 뒤의 __은 입히는 것.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[2]
sys.argv[1:] = [sys.argv[1]]
from wolf_body import ball, cone, cut, join, mesh, slope          # noqa: E402
sys.path.insert(0, os.path.join(HERE, "../forest"))
import glb          # noqa: E402
import fast_simplification as fs          # noqa: E402

V = lambda *a: np.array(a, float)
M = glb.Model()
rng = np.random.default_rng(31)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
norm = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
half = lambda q: np.stack([np.abs(q[..., 0]), q[..., 1], q[..., 2]], -1)
TAU = 2 * np.pi


def lump(x, f, s):
    q = x * f + s
    return (np.sin(q[..., 0] * 1.7 + np.sin(q[..., 1] * 2.3)) + np.sin(q[..., 1] * 2.1 + np.sin(q[..., 2] * 1.9)) + np.sin(q[..., 2] * 1.6 + np.sin(q[..., 0] * 2.7))) / 3


TOP = 2.05


def radius(y, a):
    r = np.interp(y, [-.1, .15, .55, 1.05, 1.55, 2.6], [.46, .50, .43, .40, .45, .41])
    return r + .035 * np.sin(a * 5 + 1.1 * y) + .022 * np.sin(a * 11 - 2.0 * y + 1) + .012 * np.sin(a * 23 + 3 * y)          # 세로로 난 골


def crown(a): return TOP + .30 * np.sin(a + 2.6) + .13 * np.sin(a * 3 + .5) + .10 * np.abs(np.sin(a * 6.5)) + .07 * np.abs(np.sin(a * 11 + 1))          # 부러진 윗동


def trunk(q):
    x, y, z = q[..., 0], q[..., 1], q[..., 2]; bow = .10 * np.sin((y - .3) * 1.3); z = z - bow; a = np.arctan2(x, z); r = np.hypot(x, z)
    d = np.maximum((r - radius(y, a)) * .85, (y - crown(a)) * .6); d = np.maximum(d, -.10 - y)
    d = cut(d, np.maximum(r - radius(y, a) + .11, (1.55 + .12 * np.sin(a * 4)) - y), .03)                                       # 속이 빈 윗동
    h = np.stack([np.abs(x), y, z], -1)
    d = join(d, cone(h, (.06, 1.60, .44), (.29, 1.74, .36), .060, .050), .05)                                                       # 눈두덩: 안쪽이 낮아 노려본다
    d = join(d, cone(h, (.05, 1.42, .44), (.25, 1.34, .38), .050, .030), .05)
    d = cut(d, ball(h, (.155, 1.535, .47), (.088, .062, .17)), .03)                                                              # 눈구멍
    u = np.clip(x / .27, -1, 1); line = 1.09 + .075 * u * u + .030 * np.sin(x * 47) + .018 * np.sin(x * 90 + 1); gap = (.075 - .05 * u * u) + .022 * np.sin(x * 61 + 2)          # 삐죽삐죽 갈라진 입
    d = cut(d, np.maximum(np.maximum(np.abs(y - line) - gap, np.abs(x) - .285), .20 - z), .018)
    for c, e, s in (((.47, 1.52, .02), (.66, 1.62, .03), .15), ((.36, .12, .0), (.52, .06, .0), .17)): d = join(d, cone(h, c, e, s, s * .85), .10)          # 어깨와 엉덩이의 옹이
    for c, e, s in (((-.28, 1.95, -.12), (-.62, 2.55, -.30), .085), ((.24, 1.92, -.20), (.36, 2.30, -.42), .070), ((-.57, 2.46, -.28), (-.55, 2.78, -.22), .045)): d = join(d, cone(q, c, e, s, s * .35), .05)   # 남은 가지
    d = join(d, ball(q, (.33, .78, .28), (.13, .15, .11)), .05); d = join(d, ball(q, (-.34, .62, .20), (.10, .12, .10)), .05)                 # 혹
    return d + .010 * lump(q, 13, 2) + .005 * lump(q, 34, 5)


def limb(L, r0, r1, seed, twigs=(), swell=.0):
    def fn(q):
        x = np.clip(q[..., 0] / L, 0, 1); p = q.copy(); p[..., 1] = p[..., 1] - .05 * np.sin(x * np.pi) * L * np.sin(seed); p[..., 2] = p[..., 2] - .05 * np.sin(x * np.pi) * L * np.cos(seed * 1.7)
        a = np.arctan2(p[..., 1], p[..., 2]); d = cone(p, (0, 0, 0), (L, 0, 0), r0, r1) - .10 * r0 * np.sin(a * 5 + x * 4) - .05 * r0 * np.sin(a * 9 - x * 7)
        d = join(d, ball(p, (0, 0, 0), (r0 * 1.12,) * 3), .03); d = join(d, ball(p, (L * .55, r0 * .35, r0 * .25), (r0 * .9, r0 * .7, r0 * .7)), .03)
        for t, v, r in twigs: d = join(d, cone(p, (t * L, 0, 0), V(t * L, 0, 0) + V(*v), r, .004), .02)
        return d + .004 * lump(q, 26, seed)
    return fn


def claws(L):
    """다리 끝의 뿌리 셋과 팔 끝의 손가락 넷"""
    def fn(q):
        d = cone(q, (0, 0, 0), (L * .45, 0, 0), .085, .060)
        for i, a in enumerate((-.55, 0., .55)): m = V(L * .74, .035, np.sin(a) * L * .26); d = join(d, join(cone(q, (L * .36, 0, 0), m, .055, .036), cone(q, m, V(L * 1.02, -.02, np.sin(a) * L * .55), .036, .006), .015), .03)
        return d + .004 * lump(q, 30, 4)
    return fn


def hand(q):
    d = join(ball(q, (.03, 0, 0), (.12, .10, .12)), cone(q, (0, 0, 0), (.16, 0, 0), .085, .09), .04)
    for a, l in ((-.50, .46), (-.17, .58), (.17, .56), (.50, .44)):
        k = V(.12 + l * .48, .055, np.sin(a) * (.14 + l * .42)); d = join(d, cone(q, (.10, 0, np.sin(a) * .15), k, .050, .034), .03); d = join(d, cone(q, k, V(.12 + l, -.09, np.sin(a) * (.10 + l * .62)), .034, .005), .012)
    k = V(.17, -.10, -.17); d = join(d, cone(q, (.02, 0, -.06), k, .050, .034), .03); d = join(d, cone(q, k, (.36, -.17, -.13), .034, .005), .012)
    return d + .004 * lump(q, 30, 9)


def add(name, fn, lo, hi, step, count, axis, tile=1.0, tone=.95, reach=.12):
    v, f = mesh(fn, V(*lo), V(*hi), step)
    if len(f) > count: v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - count / len(f))
    used, f = np.unique(f, return_inverse=True); v, f = v[used].astype(float), f.reshape(-1, 3); n = slope(fn, v, step * .35); g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); flip = (g * n[f].sum(1)).sum(1) < 0; f[flip] = f[flip][:, ::-1]
    s = np.ones(len(v))
    for h in (.1, .35, 1.): s -= .30 * np.clip(1 - fn(v + n * h * reach) / (h * reach), 0, 1)
    if axis == "y": a = np.arctan2(v[:, 0], v[:, 2]) / TAU; long_, girth = v[:, 1], 2.6
    else: a = np.arctan2(v[:, 1], v[:, 2]) / TAU; long_, girth = v[:, 0], .7
    # 둘레를 펴서 입힌다. 뒤쪽 이음매를 넘는 삼각형은 점을 따로 둔다
    u = np.round(girth * tile) * a; w = long_ * tile; t = u[f]; span = np.round(girth * tile); wrap = (t.max(1) - t.min(1)) > span * .5; f2 = f.copy(); extra = []
    for i in np.where(wrap)[0]:
        for k in range(3):
            if u[f[i, k]] < 0: f2[i, k] = len(v) + len(extra); extra.append(f[i, k])
    extra = np.array(extra, int); v2, n2, s2 = (np.concatenate([x, x[extra]]) for x in (v, n, s)); uv = np.stack([np.concatenate([u, u[extra] + span]), np.concatenate([w, w[extra]])], -1)
    M.add(name, v2, f2, uv, n2, np.c_[np.clip(s2, .12, 1), np.zeros(len(v2)), np.full(len(v2), tone), np.ones(len(v2))]); print(name, len(f2), v.min(0).round(2), v.max(0).round(2), flush=True); return v, f, n


def cards(name, where, size, seed):
    """잎 무더기: 그림의 네 칸 가운데 하나"""
    g = np.random.default_rng(seed); P, F, U, N, C = [], [], [], [], []
    for c, k in where:
        for _ in range(k):
            d = norm(g.normal(0, 1, 3) + V(0, .8, 0)); a = norm(np.cross(d, g.normal(0, 1, 3))); b = np.cross(d, a); s = size * g.uniform(.7, 1.25); o = V(*c) + g.normal(0, .12, 3); i, j = g.integers(0, 2, 2) * .5
            F.append(np.array([(0, 1, 2), (0, 2, 3)]) + len(P) * 4); P.append(np.stack([o - a * s - b * s, o + a * s - b * s, o + a * s + b * s, o - a * s + b * s])); U.append(np.array([(i, j), (i + .5, j), (i + .5, j + .5), (i, j + .5)])); N.append(np.tile(norm(d + V(0, .6, 0)), (4, 1))); C.append(np.tile([.9, .5, .9, 1], (4, 1)))
    M.add(name, np.concatenate(P), np.concatenate(F), np.concatenate(U), np.concatenate(N), np.concatenate(C)); print(name, len(P) * 2)


add("trunk__mossbark", trunk, (-.95, -.16, -.75), (.95, 2.95, .80), .0165, 11000, "y", 1.0)
# 눈구멍과 입 속의 빛
for name, c, r in (("eye", (.150, 1.528, .375), (.030, .024, .026)),):
    fn = lambda q: ball(half(q), c, r); add(name + "__glow", fn, (-.20, 1.48, .33), (.20, 1.58, .42), .0045, 500, "y")
add("maw__dark", lambda q: ball(q, (0, 1.10, .26), (.26, .12, .05)), (-.3, .9, .15), (.3, 1.3, .36), .016, 400, "y")
# 층층이 돋은 버섯
def shelves(q):
    d = np.full(q.shape[:-1], 9.)
    for x, y, z, r in ((.36, .98, -.22, .17), (.42, 1.12, -.16, .13), (.33, 1.24, -.28, .10), (-.42, 1.30, .05, .15), (-.38, 1.17, .17, .11), (-.30, .42, .36, .12), (-.20, 1.86, .33, .10)): d = np.minimum(d, np.maximum(ball(q, (x, y, z), (r, r * .32, r)), y - r * .12 - q[..., 1]))
    return d
add("shelf__mushstem", shelves, (-.65, .3, -.5), (.65, 2.0, .6), .011, 2400, "y", 2., 1.05, .05)
HIP = .55; SHIN = .62; ROOT = .62
add("femur__mossbark", limb(HIP, .150, .115, 1.3, ((.5, (.16, .16, .05), .030),)), (-.22, -.24, -.24), (HIP + .2, .32, .24), .013, 900, "x", 1.5)
add("tibia__mossbark", limb(SHIN, .115, .080, 2.4, ((.4, (.14, -.02, .15), .024), (.7, (.12, .10, -.06), .018))), (-.18, -.2, -.2), (SHIN + .15, .24, .26), .012, 800, "x", 1.5)
add("foot__mossbark", claws(ROOT), (-.12, -.14, -.42), (ROOT + .06, .14, .42), .011, 900, "x", 1.5)
add("arm__mossbark", limb(.80, .125, .090, .7, ((.45, (.22, .20, .03), .030), (.75, (.16, .10, -.12), .020))), (-.2, -.22, -.24), (1.05, .36, .22), .012, 900, "x", 1.5)
add("fore__mossbark", limb(.86, .100, .078, 3.6, ((.35, (.26, .16, .10), .026), (.62, (.22, .14, -.10), .020))), (-.16, -.2, -.22), (1.0, .32, .24), .011, 900, "x", 1.5)
add("hand__mossbark", hand, (-.14, -.24, -.48), (.76, .16, .48), .0095, 1500, "x", 1.5)
cards("leaf__bigleaf", (((-.58, 2.66, -.24), 7), ((.36, 2.32, -.44), 4), ((-.3, 2.05, -.2), 3)), .26, 3)
M.save(OUT)
