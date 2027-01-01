"""물에 빠져 죽은 이들 둘(man, hag). 강이 삼킨 사람이 물풀을 두르고 밤마다 걸어 나온다. 묻힌 병사(art/war)와 같은 도구와 재질을 쓴다.

/root/bv/bin/python art/river/drowned.py   -> game/people/models/drowned_*.glb
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, "../war"))
import bpy
import numpy as np
from clay import A, Base, Figure, facing, fbm, lathe, norm, save, tube, clod
bpy.ops.wm.read_factory_settings(use_empty=True)
MODELS = os.path.join(HERE, "../../game/people/models")


def ribbon(g, root, way, long, wide, stuff, hold, n=7, curl=.02):
    """늘어진 물풀 한 가닥이나 젖은 머리카락 한 묶음. 살에 붙어 흘러내린다."""
    r = g.rng; t = np.linspace(0, 1, n); way = norm(np.asarray(way, float)); line = np.asarray(root) + way * (.045 * np.sin(t * 2.2))[:, None] + A(0, -1, 0) * (long * t ** 1.15)[:, None] + np.stack([curl * np.sin(t * r.uniform(3, 7) + r.uniform(0, 6)) * t, 0 * t, curl * np.sin(t * r.uniform(3, 7)) * t], 1)
    d, k = g.b.tree.query(line); p = g.b.cloud[k]; n_ = norm(line - p); line = np.where((d < .012)[:, None], p + n_ * .012, line)
    side = norm(np.cross(way, [0, 1, 0])); a = r.uniform(-.6, .6); side = norm(side * np.cos(a) + way * np.sin(a)); w = wide * np.sin(np.clip(t * .86 + .14, 0, 1) * np.pi) ** .6 * (1 + .3 * np.sin(t * 15))
    v = np.concatenate([line - side * w[:, None], line + side * w[:, None]]); i = np.arange(n - 1); f = np.stack([i, i + 1, i + n + 1, i + n], 1); J, W = (g.b.nearest(v) if hold is None else (None, None))
    g.add(v, f, stuff, hold if hold is not None else (np.repeat(J[:1], len(v), 0), np.repeat(W[:1], len(v), 0)), rust=r.uniform(0, 1), two=True)


def face(g, deep):
    """부어오른 얼굴: 꺼진 눈구멍에 흐린 눈, 벌어진 검은 입."""
    b = g.b
    def sag(q):
        q = q.copy(); m = np.exp(-(((q[:, 1] - 1.545) / .030) ** 2 + (q[:, 0] / .035) ** 2)) * (q[:, 2] > .07); q[:, 1] -= .018 * m * (q[:, 1] < 1.553)          # 처진 턱
        for s, k in (("left", 1), ("right", -1)):
            e = b.parts[f"eye__{s}"][0].mean(0); d = np.linalg.norm((q - e) * [1, 1.15, .6], axis=1); q[:, 2] -= deep * np.exp(-(d / .021) ** 2)
        c = np.exp(-(((np.abs(q[:, 0]) - .045) / .020) ** 2 + ((q[:, 1] - 1.575) / .030) ** 2)) * (q[:, 2] > .05); q[:, 2] -= .009 * c; return q
    g.wear(["skin_head", "skin_head__still"], 6000, "skin", lumps=.0035, size=30, move=sag, rust=.2)
    for s in ("left", "right"):
        e = b.parts[f"eye__{s}"][0]; c = e.mean(0); r = np.ptp(e[:, 0]) / 2; v, f = lathe([(.0002, -r), (r * .7, -r * .7), (r, 0), (r * .7, r * .7), (.0002, r)], 10, c - [0, 0, .012], (0, 1, 0)); g.add(v, f, "hollow", "head")
        v, f = lathe([(.0078, 0), (.0058, .0035), (.0002, .0052)], 9, c + [0, -.001, r * .22], (0, 0, 1)); g.add(v, f, "ember", "head")
    v, f = lathe([(.0002, -.016), (.019, -.010), (.022, 0), (.017, .010), (.0002, .013)], 12, A(0, 1.545, b.parts["mouth__upper"][0][:, 2].max() - .004), (0, 0, 1)); v[:, 1] = 1.541 + (v[:, 1] - 1.545) * .85; g.add(v, f, "hollow", "head")
    for s in range(-3, 4):
        if abs(s) != 2: x = s * .0048; z = b.parts["mouth__upper"][0][:, 2].max() + .006 - .004 * abs(s) / 3; g.add(*tube([A(x, 1.556, z), A(x * 1.05, 1.547, z + .001)], [.0024, .0016], 4, up=(1, 0, 0)), "bone", "head", .8)


def hair(g, count, long, fall):
    """젖어 얼굴과 어깨에 달라붙은 머리."""
    b = g.b; head = b.parts["skin_head__still"][0]; top = head[:, 1].max(); mid = A(0, top - .09, .035)
    for i in range(count):
        a = g.rng.uniform(-np.pi, np.pi); h = g.rng.uniform(.25, 1.25); d = A(np.sin(a) * np.sin(h), np.cos(h), np.cos(a) * np.sin(h)); front = np.cos(a) * np.sin(h) > .45
        if front and g.rng.random() > fall: continue
        root = mid + d * A(.088, .098, .108); ribbon(g, root, A(d[0], .1, d[2]), long * g.rng.uniform(.55, 1.1) * (.62 if front else 1), g.rng.uniform(.006, .013), "fur", "head" if front or long < .2 else None, 8, .012)
    V, F, _, _ = b.parts["skin_head__still"]; cap = V[F].mean(1); g.wear("skin_head__still", 700, "fur", swell=.006, lumps=.004, only=lambda c: (c[:, 1] > 1.645) | ((c[:, 1] > 1.56) & (c[:, 2] < .005)))


def weeds(g, spots, count, long):
    for i in range(count):
        x, y, z = spots[i % len(spots)]; p = A(x, y, z) + g.rng.normal(0, .035, 3); _, k = g.b.tree.query(p); q = g.b.cloud[k]; d = norm(q - A(0, q[1], .01)); ribbon(g, q + d * .012, d, long * g.rng.uniform(.5, 1.2), g.rng.uniform(.006, .015), "leaf", None, 8, .03)


def barnacles(g, count):
    b = g.b
    for i in range(count):
        k = g.rng.integers(len(b.cloud)); p = b.cloud[k]
        if p[1] > 1.45 or p[1] < .25: continue
        d = norm(p - A(0, p[1], .01)); s = g.rng.uniform(.006, .014); v, f = lathe([(s, 0), (s * .62, s * .9), (s * .35, s * .8), (.0002, s * .2)], 7, p + d * .004, d); g.add(v, f, "bone", (np.repeat(b.cj[k][None], len(v), 0), np.repeat(b.cw[k][None], len(v), 0)), .7)


torn = lambda seed, much, low=None, deep=.1: lambda c: (fbm(c + seed, 8) > much) | ((c[:, 1] < low + deep * (.4 + fbm(c * [1, .2, 1] + seed, 16))) if low is not None else False)


def body(name, seed, deep):
    b = Base(f"{MODELS}/{name}.glb"); g = Figure(b, seed); face(g, deep); g.wear("skin_arms", 4200, "skin", lumps=.004, size=30, rust=.2)
    for side in ("left", "right"):          # 길게 자란 손톱
        for k in ("index", "middle", "ring", "pinky", "thumb"): a, c = b.at[f"{side}_hand_{k}_3"], b.at[f"{side}_hand_{k}_4"]; w = norm(c - a); g.add(*tube([c - w * .006, c + w * .012, c + w * .026 + A(0, -.006, 0)], [.0052, .0040, .0006], 5), "bone", f"{side}_hand_{k}_3", .8)
    return b, g


def man():
    b, g = body("bandit1", 31, .010); g.wear("cloth__shirt", 1500, "skin", swell=-.007, lumps=.004, size=24); g.wear("cloth__shirt", 2400, "linen", lumps=.004, tear=torn(2., .12)); g.wear("cloth__trousers", 1300, "skin", swell=-.008, lumps=.004, size=20); g.wear("cloth__trousers", 2000, "cloth", lumps=.004, tear=torn(5., .42, .20, .30))
    g.wear("cloth__vest", 1900, "leather", lumps=.003, tear=torn(3., .30)); g.wear("leather__shoes", 800, "leather", lumps=.005, size=26, rust=.9); g.wear("leather__belt", 260, "leather")
    hair(g, 76, .24, .55); weeds(g, [(.15, 1.42, 0), (-.15, 1.42, 0), (0, 1.42, -.1), (.2, 1.2, -.05), (-.12, .95, .12), (.1, 1.2, .14), (.06, 1.70, .02), (-.06, 1.69, 0)], 56, .46); barnacles(g, 60)
    line = np.array([[.16, 1.40, .10], [.05, 1.22, .175], [-.10, 1.05, .175], [-.19, .95, .06]]); t = np.linspace(0, 3, 16); q = np.stack([np.interp(t, range(4), line[:, k]) for k in range(3)], 1); _, k = b.tree.query(q); g.add(*tube(b.cloud[k] + norm(b.cloud[k] - A(0, 1.2, 0)) * .010, .011, 6), "root", None, .8)          # 몸에 감긴 닻줄
    return b, g.mesh()


def hag():
    b, g = body("bandit3", 37, .012); g.wear("cloth__shirt", 1600, lambda c: np.where(np.abs(c[:, 0]) < .19, 1, 17), swell=-.007, lumps=.004, size=24); g.wear("cloth__shirt", 2400, "linen", lumps=.004, tear=torn(8., .22)); g.wear("cloth__trousers", 1300, "skin", swell=-.008, lumps=.004, size=20); g.wear("cloth__trousers", 1700, "linen", lumps=.004, tear=torn(6., .30, .30, .34)); g.wear("cloth__tunic", 1600, "cloth", lumps=.003, tear=torn(1., .34, .62, .16)); g.wear("leather__shoes", 800, "skin", lumps=.006, size=22, swell=-.004); g.wear("leather__belt", 260, "root")
    hair(g, 84, .46, .62); weeds(g, [(.14, 1.43, 0), (-.14, 1.43, 0), (0, 1.0, .15), (.16, .95, 0), (-.16, .95, 0), (-.22, 1.15, -.05)], 36, .50); barnacles(g, 50); return b, g.mesh()


for k in sys.argv[1:] or ("man", "hag"): b, m = globals()[k](); save(f"{MODELS}/drowned_{k}.glb", b, {"risen": m}, {})
