"""숲거미와 거미 어미: 몸과 다리를 마디마다 따로 빚고 센털을 심는다. 게임이 다리를 놓는다.

gv python spider_parts.py <작업 폴더> <출력.glb>
미터, y가 위, 앞이 +z, 왼쪽이 +x. 조각마다 제 관절이 원점이다. 다리 마디는 +x로 뻗는다.
살갗(hide.gdshader): RGB 색, A 젖은 정도. 털(fur.gdshader): RGB 색, A 털끝이 검은 정도.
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
rng = np.random.default_rng(67)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
norm = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
mix = lambda a, b, t: a + (b - a) * np.clip(t, 0, 1)[:, None]
half = lambda q: np.stack([np.abs(q[..., 0]), q[..., 1], q[..., 2]], -1)
BLACK, UMBER, RUST, SAND, BONE = V(.012, .010, .009), V(.040, .026, .016), V(.145, .062, .022), V(.27, .185, .105), V(.50, .44, .34)


def lump(x, f, s):
    q = x * f + s
    return (np.sin(q[..., 0] * 1.7 + np.sin(q[..., 1] * 2.3)) + np.sin(q[..., 1] * 2.1 + np.sin(q[..., 2] * 1.9)) + np.sin(q[..., 2] * 1.6 + np.sin(q[..., 0] * 2.7))) / 3


# ---------- 몸 ----------
def head(mother):
    def fn(q):
        x = half(q)
        d = ball(x, (0, 0, -.02), (.215, .125, .27)); d = join(d, ball(x, (0, .055, .185), (.135, .110, .150)), .05)       # 넓은 등딱지와 솟은 머리
        d = cut(d, cone(x, (.02, .150, .02), (.150, .085, .17), .018, .010), .03); d = cut(d, ball(x, (0, .135, -.06), (.016, .030, .060)), .03)
        for a in (.35, .95, 1.55, 2.15): d = cut(d, cone(x, (.03, .14, -.05), (np.sin(a) * .22, .075, -.05 + np.cos(a) * .25), .006, .012), .025)   # 사방으로 퍼진 골
        for a in (.62, 1.18, 1.74, 2.30): d = join(d, ball(x, (np.sin(a) * .185, -.045, -.02 + np.cos(a) * .20), (.070, .060, .062)), .025)         # 다리가 붙는 둔덕
        d = join(d, ball(x, (.046, .098, .300), (.036, .036, .024)), .014)
        if mother:          # 가시 돋은 관
            for a, z, l in ((.055, .165, .17), (.120, .08, .15), (.150, -.05, .13), (.090, -.17, .12)): d = join(d, cone(x, (a, .110, z), (a * 1.55, .110 + l, z - .07), .030, .002), .02)
        return d + .0022 * lump(q, 46, 3)
    return fn


def belly(mother):
    def fn(q):
        x = half(q)
        d = join(cone(x, (0, .0, .03), (0, .03, -.10), .035, .050), ball(x, (0, .105, -.44), (.285, .255, .385)), .06); d = join(d, ball(x, (0, .165, -.34), (.215, .190, .24)), .08)
        if mother:          # 알을 밴 배: 울룩불룩하다
            d = ball(x, (0, .15, -.55), (.40, .37, .50)); d = join(d, cone(x, (0, .0, .03), (0, .05, -.15), .035, .07), .07)
            for i in range(34): a, t = i * 2.399, 1 - 2 * (i + .5) / 34; r = (1 - t * t) ** .5; c = V(abs(np.cos(a) * r) * .36, .15 + t * .33, -.55 + np.sin(a) * r * .44); d = join(d, ball(x, c, (.085, .085, .085)), .035)
        z = -.80 if not mother else -1.02
        for a, l in ((.030, .09), (.055, .06)): d = join(d, cone(x, (a, .03, z + .02), (a * 1.3, .0, z - l), .026, .008), .015)          # 실 나오는 데
        return d + .004 * lump(q, 24, 5)
    return fn


def jaw(q):
    d = join(cone(q, (.0, 0, 0), (.006, -.105, .050), .050, .047), cone(q, (.006, -.105, .05), (.0, -.160, .052), .045, .030), .02)
    return d + .0015 * lump(q, 60, 1)


def fang(q):
    line = [V(0, -.150, .060), V(.002, -.215, .066), V(-.006, -.275, .040), V(-.016, -.315, .0)]; r = [.024, .018, .011, .0012]; d = cone(q, line[0], line[1], r[0], r[1])
    for i in (1, 2): d = join(d, cone(q, line[i], line[i + 1], r[i], r[i + 1]), .006)
    return d


# ---------- 다리 ----------
FEMUR, TIBIA, FOOT = .46, .50, .56
femur = lambda q: join(join(ball(q, (.0, 0, 0), (.050, .048, .046)), cone(q, (.03, 0, 0), (FEMUR - .04, .008, 0), .046, .036), .02), ball(q, (FEMUR, .004, 0), (.040, .038, .036)), .02) + .0015 * lump(q, 50, 2)
tibia = lambda q: join(join(cone(q, (.0, 0, 0), (.13, .012, 0), .036, .034), cone(q, (.13, .012, 0), (TIBIA - .03, 0, 0), .035, .023), .02), ball(q, (TIBIA, 0, 0), (.026, .025, .024)), .012) + .0012 * lump(q, 60, 4)
foot = lambda q: join(cone(q, (0, 0, 0), (FOOT * .68, .004, 0), .023, .0150), cone(q, (FOOT * .66, .004, 0), (FOOT - .03, 0, 0), .0160, .0120), .008)


def hooks(q):
    x = np.stack([q[..., 0], q[..., 1], np.abs(q[..., 2])], -1); return join(cone(x, (FOOT - .035, .002, .006), (FOOT - .004, -.004, .012), .006, .004), cone(x, (FOOT - .004, -.004, .012), (FOOT + .008, -.026, .013), .004, .0006), .003)


# ---------- 빛깔 ----------
def paint(kind, p, n, mother):
    w = lump(p, 9, 2) * .5 + lump(p, 27, 4) * .4; x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]; k = len(p)
    if kind == "head":
        c = mix(np.tile(UMBER, (k, 1)), SAND * .8, ss(.085, .15, x + w * .02 - .04 * ss(.05, .2, z)) * ss(.19, .13, x) * (n[:, 1] > 0)); c = mix(c, BLACK, ss(.0, -.5, n[:, 1]))
        if mother: c = mix(mix(np.tile(BLACK * 1.3, (k, 1)), SAND * .55, ss(.05, .14, y + w * .02) * .5), RUST, ss(.20, .30, y) * .5)
        return c
    if kind == "belly":
        c = mix(np.tile(UMBER * 1.1, (k, 1)), BLACK, ss(.05, -.06, y + w * .02)); t = (-z - .12) / .66          # 등의 잎 무늬와 갈매기 줄
        leaf = ss(.20, .15, x - .05 * np.sin(t * 19) * ss(.1, .3, t) + w * .012) * (n[:, 1] > .1); c = mix(c, BLACK * 1.5, leaf * .85); c = mix(c, SAND * 1.1, np.exp(-((x - .175 + .05 * np.sin(t * 19) * -1 + w * .012) / .020) ** 2) * (n[:, 1] > .05) * ss(.02, .15, t))
        chev = np.exp(-((((t * 5.2 + x * 5.5) % 1) - .5) / .16) ** 2) * ss(.135, .09, x) * ss(.30, .45, t); c = mix(c, RUST * 1.5, chev * (n[:, 1] > .2)); c = mix(c, SAND, np.exp(-(x / .020) ** 2) * ss(.42, .2, t) * (n[:, 1] > .2))
        if mother:
            lum = ss(.35, .95, lump(p, 14, 8)); c = mix(np.tile(V(.060, .042, .030), (k, 1)), V(.34, .24, .14), lum * .75); c = mix(c, V(.20, .15, .10), ss(.10, -.25, y + w * .05) * .55); c = mix(c, BLACK * 1.2, ss(.26, .44, y + w * .05 + .1 * np.sin(z * 21)) * .9); c = mix(c, RUST, np.exp(-((y - .31 + w * .05) / .04) ** 2) * .7)
        return c
    t = p[:, 0] / {"femur": FEMUR, "tibia": TIBIA, "foot": FOOT}.get(kind, 1.)          # 다리의 고리 무늬
    band = {"femur": ss(.62, .72, t + w * .03) * ss(.98, .90, t), "tibia": ss(.18, .26, t + w * .03) * ss(.52, .44, t + w * .03) + ss(.86, .94, t), "foot": ss(.08, .16, t) * ss(.44, .34, t + w * .03)}.get(kind, 0 * x)
    c = mix(np.tile(UMBER, (k, 1)), BLACK, .4 + w * .4); return mix(c, (RUST if kind != "foot" else SAND) * 1.15, band * .9)


# ---------- 털: 살갗에 심은 얇은 띠(늑대와 같은 그림) ----------
def hair(name, v, f, n, per, long_, flow, kind, mother, lift, seg=2, wide=1., far=1.):
    t = v[f]; ar = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) / 2 * 1e4; m = rng.poisson(ar * per); i = np.repeat(np.arange(len(f)), m); a, b = rng.random(len(i)), rng.random(len(i)); o = a + b > 1; a[o], b[o] = 1 - a[o], 1 - b[o]
    w = np.stack([1 - a - b, a, b], -1)[..., None]; p, nn = (t[i] * w).sum(1), norm((n[f[i]] * w).sum(1)); k = len(p); L = long_(p) * rng.uniform(.55, 1.35, k); g = flow(p, nn)
    d = norm(norm(g - nn * (g * nn).sum(1, keepdims=True)) + nn * lift + rng.normal(0, .14, (k, 3))); side = norm(np.cross(d, nn) + nn * rng.normal(0, .5, (k, 1))); W = np.interp(L, [.01, .05, .12], [.0060, .0115, .017]) * wide
    pts = [p - nn * .001]; q = p
    for s in range(seg): q = q + d * (L / seg)[:, None]; d = norm(d - nn * .22 * lift + V(0, -.10, 0)); pts.append(q)
    P = np.stack(pts, 1); hw = side[:, None] * W[:, None, None] / 2 * np.linspace(1, .55, seg + 1)[None, :, None]; vv = np.stack([P - hw, P + hw], 2).reshape(-1, 3); r = (seg + 1) * 2
    base = np.arange(k)[:, None] * r + np.arange(seg)[None] * 2; F = np.stack([base, base + 1, base + 3, base, base + 3, base + 2], -1).reshape(-1, 3); c4 = rng.integers(0, 4, k); y = np.linspace(1, 0, seg + 1)[None].repeat(k, 0)
    U = np.stack([np.stack([np.repeat((c4 / 4 + .01)[:, None], seg + 1, 1), y], -1), np.stack([np.repeat((c4 / 4 + .24)[:, None], seg + 1, 1), y], -1)], 2).reshape(-1, 2); col = paint(kind, p, nn, mother) * rng.uniform(.8, 1.35, (k, 1)) * 1.15; occ = np.clip(.72 + .30 * nn[:, 1], .45, 1)[:, None]
    M.add(name, vv, F, U, np.repeat(norm(nn + .2 * norm(g)), r, 0), np.repeat(np.c_[np.clip(col * occ, .003, .9), np.full(k, .25)], r, 0)); print(name, len(F), flush=True)


def add(name, fn, lo, hi, step, count, kind, mother=False, wet=.35, color=None):
    v, f = mesh(fn, V(*lo), V(*hi), step)
    if len(f) > count: v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - count / len(f))
    used, f = np.unique(f, return_inverse=True); v, f = v[used].astype(float), f.reshape(-1, 3); n = slope(fn, v, step * .35); g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); flip = (g * n[f].sum(1)).sum(1) < 0; f[flip] = f[flip][:, ::-1]
    c = paint(kind, v, n, mother) * .75 if color is None else np.tile(color, (len(v), 1)); s = np.ones(len(v))
    for h in (.01, .03, .07): s -= .22 * np.clip(1 - fn(v + n * h) / h, 0, 1)
    M.add(name, v, f, np.stack([v[:, 0] + v[:, 1], v[:, 2] + v[:, 1]], -1), n, np.c_[c * np.clip(s, .2, 1)[:, None], np.full(len(v), wet)]); print(name, len(f), v.min(0).round(2), v.max(0).round(2), flush=True); return v, f, n


along = lambda p, n: np.tile(V(1, 0, 0), (len(p), 1)); back = lambda p, n: np.tile(V(0, .05, -1), (len(p), 1))
for m, t in ((False, ""), (True, "_b")):
    b = add("head" + t, head(m), (-.34, -.16, -.34), (.34, .34, .40), .0075, 5200, "head", m, .45); hair("head_hair" + t, *b, .22 if not m else .14, lambda p: .035 + .030 * ss(.1, -.2, p[:, 2]), back, "head", m, .55)
    b = add("belly" + t, belly(m), (-.52, -.34, -1.18), (.52, .60, .10), .0125, 6500, "belly", m, .30 if not m else .08)
    hair("belly_hair" + t, *b, .17 if not m else .05, lambda p: .060 + .025 * ss(-.5, -.8, p[:, 2]), back, "belly", m, .50, 2, 1.25)
add("jaw", jaw, (-.09, -.22, -.08), (.09, .08, .13), .0055, 800, "jaw", color=UMBER * .8, wet=.5)
add("fang", fang, (-.05, -.34, -.03), (.05, -.10, .11), .0040, 420, "fang", color=V(.05, .012, .008), wet=1.)
eyes = lambda q: np.min([ball(half(q), c, (r, r, r)) for c, r in (((.046, .104, .310), .0300), ((.105, .100, .268), .0200), ((.050, .158, .225), .0160), ((.108, .142, .175), .0150))], 0)
add("eyes", eyes, (-.15, .05, .13), (.15, .19, .36), .0042, 1500, "eyes", color=V(.006, .005, .005), wet=1.)
for name, fn, L, r, cnt in (("femur", femur, FEMUR, .07, 420), ("tibia", tibia, TIBIA, .055, 360), ("foot", foot, FOOT, .035, 260)):
    b = add(name, fn, (-.07, -r, -r), (L + .06, r, r), .0065 if name != "foot" else .0045, cnt, name); hair(name + "_hair", *b, .50 if name != "foot" else .75, lambda p, L=L: np.full(len(p), .050 if name != "foot" else .036), along, name, False, .75, 1, 1.1)
add("hooks", hooks, (FOOT - .05, -.035, -.025), (FOOT + .015, .015, .025), .0022, 160, "hooks", color=BLACK, wet=.8)
M.save(OUT)
