"""서쪽 영주의 땅의 적 셋: 밤에 걷는 허수아비, 받침돌에서 내려오는 돌 기사, 옛 성의 검은 기수와 그 말. 묻힌 병사(art/war)와 같은 도구와 재질을 쓴다.

/root/bv/bin/python art/lord/foes.py [scarecrow stoneknight blackrider nightmare held]
   -> game/people/models/{scarecrow,stoneknight,blackrider}.glb, game/lord/models/{nightmare,held}.glb
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, "../war"))
import bpy
import numpy as np
import risen as R
import giants as G
from clay import A, Base, Figure, facing, fbm, frayed, shaken, grid, lathe, norm, save, tube, ease
bpy.ops.wm.read_factory_settings(use_empty=True)
GAME = os.path.join(HERE, "../../game"); Z = .035


# ── 허수아비 ──────────────────────────────────────────────────────────────────
def inside(x, y):
    """파낸 얼굴(앞에서 본 자리, 머리 한가운데가 0): 치켜뜬 눈 둘, 코, 톱니 입"""
    a = np.abs(x); eye = (y > .006 + .35 * (a - .030)) & (y < .050 + .55 * (a - .058)) & (a > .024) & (a < .090); nose = (a < .013 * np.clip((.000 - y) / .03, 0, 1)) & (y < .0) & (y > -.028)
    low = -.088 + 2.6 * x ** 2; top = -.040 + 1.4 * x ** 2; tooth = .020 * (np.abs(((x / .036) % 1) - .5) * 2); mouth = (y > low + tooth) & (y < top - .018 * (np.abs(((x / .036 + .5) % 1) - .5) * 2)) & (a < .100); return eye | nose | mouth


def gourd(g, c):
    """호박 머리. 파낸 얼굴 속에 불씨가 있다"""
    n, m = 190, 92; a = np.linspace(-np.pi, np.pi, n + 1)[:-1]; u = np.linspace(.07, np.pi - .07, m); rib = 1 - .075 * np.abs(np.cos(a * 4.5 + .4)) ** 6
    P = np.array([[A(np.sin(q) * .150 * np.sin(t) ** .82 * r_, .118 * np.cos(t) * (1 - .0 * r_) - .012 * np.exp(-(t / .35) ** 2) * 2, np.cos(q) * .142 * np.sin(t) ** .82 * r_) for q, r_ in zip(a, rib)] for t in u]); P += fbm(P.reshape(-1, 3), 9).reshape(m, n)[..., None] * .006 * norm(P)
    v, f = grid(P, True); q = v[f].mean(1); hole = inside(q[:, 0], q[:, 1]) & (q[:, 2] > 0); worn = np.repeat(rib[None], m, 0).ravel(); worn = np.clip((worn - .925) / .075, 0, 1); f = facing(v, f, A(0, 0, 0)); g.add(v + c, f[~hole], "gourd", "head", .25, worn)
    w = v * .87; g.add(w + c, f[~hole][:, ::-1], "gourd", "head", .05, .9)          # 두꺼운 속살
    e = np.concatenate([np.sort(f[~hole][:, [i, (i + 1) % 4]], 1) for i in range(4)]); k, cnt = np.unique(e, axis=0, return_counts=True); rim = k[(cnt == 1)]; rim = rim[(v[rim].mean(1)[:, 2] > .02)]; L = len(v); g.add(np.r_[v, w] + c, np.c_[rim[:, 0], rim[:, 1], rim[:, 1] + L, rim[:, 0] + L], "gourd", "head", .05, 1., two=True)
    s, t = lathe([(.0005, -.075), (.070, -.06), (.100, 0), (.070, .06), (.0005, .075)], 14, c + [0, -.008, .0]); g.add(s, t, "ember", "head")
    line = c + np.array([[0, .088, 0], [.004, .125, -.004], [.020, .155, -.006], [.045, .168, .0]]); g.add(*tube(line, [.022, .016, .014, .018], 7), "root", "head", .5)


def straws(g, at, way, count, long, spread, bone=None, r=.0032):
    """한데서 삐져나온 짚"""
    for _ in range(count):
        d = norm(np.asarray(way, float) + g.rng.normal(0, spread, 3)); p = np.asarray(at, float) + g.rng.normal(0, .018, 3); L = long * g.rng.uniform(.5, 1.25); bend = g.rng.normal(0, .25, 3) * L + A(0, -.18 * L, 0); hold = bone or tuple(np.repeat(q, 15, 0) for q in g.b.nearest(p[None])); v, f = tube([p - d * .05, p + d * L * .5 + bend * .25, p + d * L + bend], [r, r, r * .5], 4); g.add(v, f, "straw", hold if isinstance(hold, str) else (np.repeat(hold[0][:1], len(v), 0), np.repeat(hold[1][:1], len(v), 0)))


def hat(g, c):
    """챙이 늘어지고 꼭대기가 꺾인 넓은 모자"""
    rows = [(.255, .050, 0), (.215, .066, 0), (.150, .080, 0), (.124, .088, 0), (.112, .130, .004), (.096, .185, .012), (.070, .225, .020), (.045, .252, .020), (.024, .275, .004), (.006, .290, -.02)]; rows = [(r, y, z) for r, y, z in rows]; a = np.linspace(-np.pi, np.pi, 41)[:-1]
    P = np.array([[A(np.sin(q) * r * (1 + .05 * np.sin(3 * q)) + max(0, y - .2) * .55, y + .020 * np.cos(2 * q) * (r > .14) - .035 * np.cos(q + .6) * (r > .2), np.cos(q) * r - max(0, y - .2) * .9 + z) for q in a] for r, y, z in rows]); v, f = grid(shaken(g.rng, P, .2), True); f = facing(v, f, A(0, .0, 0)); f = frayed(v, f, lambda k: (np.hypot(k[:, 0], k[:, 2]) > .19) & (fbm(k + 4, 13) > .30)); g.add(v + c, f, "leather", "head", .5, .3, two=True)
    g.add(*tube(np.array([c + A(np.sin(q) * .124, .100, np.cos(q) * .124) for q in np.linspace(-np.pi, np.pi, 25)]), .010, 5, flat=1.5), "cloth", "head", .5, .3); straws(g, c + [.11, .11, .02], (.6, .6, .2), 7, .12, .3, "head")


def scarecrow():
    b = Base(f"{GAME}/people/models/bandit1.glb"); g = Figure(b, 61); torn = lambda seed, much: lambda c: fbm(c + seed, 8) > much
    g.wear("cloth__trousers", 1700, "linen", lumps=.010, size=14, swell=.008, tear=torn(4., .46)); g.wear("cloth__trousers", 900, "straw", lumps=.006, size=30, swell=-.004); g.wear("leather__shoes", 700, "leather", lumps=.008, size=22, swell=.004, rust=.8)
    g.wear("cloth__shirt", 2400, "linen", lumps=.012, size=12, swell=.014, tear=torn(2., .42)); g.wear("cloth__shirt", 1300, "straw", lumps=.008, size=28, swell=.002); g.wear("cloth__tunic", 1900, "cloth", lumps=.006, swell=.018, tear=R.hem(.50, .22, 4.)); g.wear("leather__belt", 260, "straw", swell=.02, lumps=.008, size=40)
    a = np.linspace(0, 2 * np.pi, 27)[:-1]; P = np.array([[A(np.sin(q) * rx, y, zc + np.cos(q) * rz) for q in a] for y, rx, rz, zc in ((.90, .135, .105, .02), (.98, .145, .112, .02), (1.08, .140, .108, .015), (1.18, .150, .112, .01), (1.28, .162, .115, .0), (1.38, .150, .100, -.005), (1.46, .085, .070, .0))]); v, f = grid(P + .014 * fbm(P.reshape(-1, 3), 22).reshape(P.shape[:2])[..., None] * norm(P * A(1, 0, 1)), True); g.add(v, facing(v, f, A(0, 1.15, 0)), "straw")          # 속을 채운 짚
    for _ in range(70): q = g.rng.uniform(0, 6.28); y = g.rng.uniform(.95, 1.36); straws(g, A(np.sin(q) * .145, y, .01 + np.cos(q) * .105), (np.sin(q), .25, np.cos(q)), 1, .07, .5)
    for s, sg in (("left", 1), ("right", -1)):          # 막대 팔뚝과 나뭇가지 손
        at = lambda k: b.at[f"{s}_{k}"]; e, h = at("elbow"), at("hand"); g.add(*tube(np.array([e + (h - e) * t + A(.006 * np.sin(t * 7), .005 * np.cos(t * 9), 0) for t in np.linspace(-.1, 1.05, 7)]), [.024, .023, .021, .020, .020, .022, .026], 8), "root", f"{s}_elbow", .4, .3)
        for k in ("thumb", "index", "middle", "ring", "pinky"):
            j = [at(f"hand_{k}_{i}") for i in (1, 2, 3, 4)]; d = norm(j[3] - j[2]); pts = [h * .6 + j[0] * .4, j[0], j[1], j[2], j[3], j[3] + d * .035 + A(0, -.006, 0), j[3] + d * .070 + A(0, -.022, 0)]; v, f = tube(pts, [.012, .011, .0105, .009, .0075, .005, .0012], 6)
            bones = [f"{s}_hand", f"{s}_hand", f"{s}_hand_{k}_1", f"{s}_hand_{k}_2", f"{s}_hand_{k}_3", f"{s}_hand_{k}_3", f"{s}_hand_{k}_3"]; J = np.zeros((len(v), 4), int); J[:42, 0] = np.repeat([b.bone(q) for q in bones], 6); J[42:, 0] = [b.bone(bones[0]), b.bone(bones[-1])]; W = np.zeros((len(v), 4)); W[:, 0] = 1; g.add(v, f, "root", (J, W), .4, .5)
        straws(g, e + (h - e) * .30, h - e, 34, .16, .38, f"{s}_elbow"); c = e + (h - e) * .24; d = norm(h - e); x = norm(np.cross(d, [0, 0, 1.])); y = np.cross(d, x); g.add(*tube(np.array([c + (x * np.cos(q) + y * np.sin(q)) * .050 for q in np.linspace(0, 6.5, 15)]), .007, 5), "straw", f"{s}_elbow", .2)
        k, fo = at("knee"), at("foot"); straws(g, k + (fo - k) * .78, fo - k, 30, .14, .45, f"{s}_knee")
    c = A(0, b.at["head"][1] + .072, Z + .012); gourd(g, c); hat(g, c + [0, .022, -.006]); nk = b.at["neck"]; straws(g, nk + [0, .05, 0], (0, .0, .0), 90, .17, 1.0, "neck"); g.add(*lathe([(.085, -.05), (.062, .0), (.060, .05), (.070, .09)], 14, nk + [0, .01, .006]), "linen", "neck", .5, two=True); g.add(*tube(np.array([nk + A(np.sin(q) * .068, .028, .006 + np.cos(q) * .068) for q in np.linspace(0, 6.5, 19)]), .008, 5), "straw", "neck")
    g.add(*tube([A(-.62, 1.405, -.135), A(0, 1.43, -.150), A(.62, 1.40, -.135)], [.022, .026, .020], 8), "wood", "spine_3", .4, .3); g.add(*tube([A(0, .62, -.19), A(.01, 1.2, -.165), A(-.005, 1.60, -.15)], [.026, .028, .022], 8), "wood", "spine_3", .4, .3)          # 등에 그대로 남은 십자 막대
    for sg in (-1, 1): straws(g, A(sg * .20, 1.44, .02), (sg, .7, 0), 20, .12, .5)
    line = np.array([[.17, 1.42, .06], [.06, 1.30, .17], [-.08, 1.10, .18], [-.16, .98, .08]]); g.add(*tube(np.stack([np.interp(np.linspace(0, 3, 13), range(4), line[:, k]) for k in range(3)], 1), .010, 5), "straw", "spine_2")
    return b, g.mesh(28)


# ── 돌 기사 ──────────────────────────────────────────────────────────────────
def bare_helm(g):
    """뿔이 없는 통투구"""
    k = len(g.bits); R_helm(g); horn = [i for i in range(k, len(g.bits)) if (g.bits[i][2] == R.ID("bone")).all()]; [g.bits.pop(i) for i in horn[::-1]]


R_helm = R.greathelm


def stoneknight():
    R.greathelm = bare_helm; b, g = R.knight_figure(); R.greathelm = R_helm
    for v, x, z in ((1, .13, -.02), (-1, .12, -.05)): R.grown(g, 71 + v, [(v * x, z, .04)], 3, 5, 0, .8)
    return b, g.mesh(28)


# ── 검은 기수 ─────────────────────────────────────────────────────────────────
def crowned(g):
    """쇠가시 관을 두른 검은 투구. 얼굴은 아래로 길게 갈라진 틈뿐이다"""
    bare_helm(g)
    for q in np.linspace(-np.pi, np.pi, 12)[:-1]:
        tall = .15 + .07 * np.cos(q * .5) ** 2 + .05 * (abs(q) < .1); p = A(np.sin(q) * .100, 1.745, Z + .01 + np.cos(q) * .122); o = A(np.sin(q), 0, np.cos(q)); g.add(*tube([p - A(0, .03, 0), p + o * .030 + A(0, tall * .4, 0), p + o * .012 + A(0, tall, 0)], [.017, .014, .0008], 6), "iron", "head", .2, .7)
    g.add(*tube(np.array([[np.sin(q) * .106, 1.738, Z + .01 + np.cos(q) * .129] for q in np.linspace(-np.pi, np.pi, 27)]), .014, 6), "iron", "head", .2, .7)
    for i, y in enumerate((1.49, 1.525, 1.56)): [g.add(*tube([A(s * .014, y, Z + .150), A(s * .050, y + .012, Z + .132), A(s * .082, y + .030, Z + .098)], [.006, .008, .003], 5), "iron", "head", .2, .7) for s in (-1, 1)]


def cloak(g):
    """무릎 아래까지 끌리는 넓은 검은 망토"""
    b = g.b; n, m = 27, 27; P = np.array([[A(np.sin(q) * (.215 + .20 * j), 1.475 - 1.30 * j, -.030 - np.cos(q) * (.115 + .22 * j) + (.022 + .02 * j) * np.sin(q * 9) * j) for q in np.linspace(-1.75, 1.75, n)] for j in np.linspace(0, 1, m)]); v, f = grid(shaken(g.rng, P)); s = ease(-v[:, 1], -1.35, -.95); J = np.zeros((len(v), 4), int); J[:, 0] = b.bone("spine_3"); J[:, 1] = b.bone("hips"); W = np.stack([1 - s, s, 0 * s, 0 * s], 1)
    g.add(v, frayed(v, f, lambda c: (c[:, 1] < .16 + .42 * (.40 + .9 * fbm(np.c_[np.arctan2(c[:, 0], -c[:, 2]) * .4, 0 * c[:, 0], 0 * c[:, 0] + 3], 9)) + .05 * fbm(c, 24)) | (fbm(c + 8, 6) > .56)), "flag", (J, W), .62 * ease(-v[:, 1], -1.2, -.3), two=True)
    q = np.linspace(-1.9, 1.9, 19); g.add(*tube(np.array([A(np.sin(a) * .185, 1.478 + .012 * np.cos(a * 3), -.010 - np.cos(a) * .120) for a in q]), .030, 7), "fur", "spine_3", .4)          # 털 깃


def black_figure():
    R.greathelm = crowned; b, g = R.knight_figure(); R.greathelm = R_helm; old = [i for i, q in enumerate(g.bits) if (q[2] == R.ID("flag")).all()]; [g.bits.pop(i) for i in old[::-1]]; cloak(g)
    k = len(g.bits); sh = b.at["left_arm"]
    for u, t, L in ((.75, .9, .19), (1.15, .45, .15), (.35, 1.2, .14)): d = norm(A(np.cos(u) * .9, np.sin(t), .25 * np.sin(u * 5))); p = sh + A(.005, .0, 0) + d * .085; g.add(*tube([p, p + d * L * .5 + A(0, .01, 0), p + d * L + A(0, .035, 0)], [.022, .015, .0008], 6), "iron", ("left_arm", "left_shoulder", .5), .2, .7)
    c = b.at["left_elbow"]; g.add(*tube([c + [0, 0, -.02], c + [.01, .01, -.09], c + [.01, .04, -.15]], [.030, .018, .0008], 6), "iron", "left_elbow", .2, .7); g.mirror(k); return b, g


def blackrider():
    b, g = black_figure(); return b, g.mesh(28)


def flames(g, b):
    """불타는 갈기와 꼬리, 발굽의 불씨"""
    J = b.at; r = g.rng; crest = [J["neck_1"], J["neck_2"], J["head"]]
    for i in range(120):
        t = r.uniform(.1, 1.95); k = int(t); p = crest[k] + (crest[min(k + 1, 2)] - crest[k]) * (t - k); q = b.cloud[b.tree.query(p + A(0, .5, -.45))[1]] + r.normal(0, .012, 3); L = r.uniform(.16, .38); w = A(r.normal(0, .05), L * .62, -L * .5); s = r.uniform(-1, 1) * .04; g.add(*tube([q, q + w * .35 + A(s, .01, 0), q + w * .7 - A(s, 0, .02), q + w * 1.05], [.011, .013, .008, .0006], 4), "ember" if i % 3 else "hollow", ["neck_1", "neck_2", "head"][k])
    tail = np.array([J[f"tail_{k}"] for k in range(5)])
    for i in range(46): k = int(r.integers(0, 5)); p = tail[k] + r.normal(0, .03, 3); w = A(r.normal(0, .07), -.05 - .10 * k * .3, -.26 - .05 * k) * r.uniform(.7, 1.4); g.add(*tube([p, p + w * .5 + A(r.normal(0, .03), .05, 0), p + w], [.014, .012, .0006], 4), "ember" if i % 3 else "hollow", f"tail_{k}")
    for sg in (-1, 1): g.add(*tube([J["head"] + A(sg * .05, .11, .03), J["head"] + A(sg * .13, .24, -.03), J["head"] + A(sg * .12, .38, -.15)], [.030, .020, .001], 7), "iron", "head", .2, .7)          # 마면갑의 뿔


def nightmare():
    def done(self, rays=36, far=.16):
        if "jaw" in self.b.at and "tail_0" in self.b.at: 
            for q in self.bits: q[2] = np.where(q[2] == R.ID("earth"), R.ID("fur"), q[2])          # 검은 털의 말
            flames(self, self.b)
        return mesh(self, rays, far)
    mesh = Figure.mesh; keep = G.knight_figure; G.knight_figure = black_figure; Figure.mesh = done
    try: return G.horse()
    finally: Figure.mesh = mesh; G.knight_figure = keep


# ── 손에 쥐는 것 ───────────────────────────────────────────────────────────────
def blackblade(g):
    """검은 기수의 두 손 검. 날의 골에 불씨가 흐른다"""
    R.blade(g, .16, 1.52, .052, .0075, 7, .22)
    for s in (-1, 1): g.add(*tube(np.array([[s * .0072, .004 * np.sin(z * 9), z] for z in np.linspace(.20, 1.22, 12)]), .0045, 4), "ember", None)
    g.add(*tube(np.array([[0, y, .135 + .06 * (abs(y) / .21) ** 2.4] for y in np.linspace(-.21, .21, 13)]), [.008, .013, .015, .016, .017, .019, .022, .019, .017, .016, .015, .013, .008], 7, up=(1, 0, 0)), "iron", None, .2, .7); g.add(*tube([A(0, 0, -.30), A(0, 0, .12)], .0165, 8, up=(1, 0, 0)), "leather", None, .6)
    for z in np.linspace(-.27, .09, 9): g.add(*tube(np.array([[np.cos(a) * .017, np.sin(a) * .017, z] for a in np.linspace(0, 6.4, 9)]), .0035, 4, up=(0, 0, 1)), "brass", None)
    g.add(*lathe([(.0005, -.055), (.022, -.045), (.034, -.02), (.030, .01), (.016, .025)], 9, A(0, 0, -.32), (0, 0, 1)), "iron", None, .2, .7); [g.add(*tube([A(0, s * .05, .155), A(0, s * .072, .20), A(0, s * .060, .27)], [.010, .010, .001], 5, up=(1, 0, 0)), "iron", None, .2, .7) for s in (-1, 1)]


def pitchfork(g):
    z = np.linspace(-.95, 1.05, 10); g.add(*tube(np.c_[.008 * np.sin(z * 3), .006 * np.cos(z * 2.3), z], .0165, 7, up=(1, 0, 0)), "wood", None, .5); g.add(*lathe([(.018, 0), (.022, .02), (.017, .12)], 8, A(0, 0, .98), (0, 0, 1)), "iron", None, .7)
    for y in (-.10, 0, .10): g.add(*tube([A(0, 0, 1.06), A(0, y * .9, 1.13), A(-.01, y * 1.05, 1.28), A(.012, y, 1.50)], [.010, .010, .008, .0012], 6, up=(1, 0, 0)), "iron", None, .7, .5)


HELD = dict(blackblade=blackblade, pitchfork=pitchfork)
if __name__ == "__main__":
    for k in sys.argv[1:] or ["scarecrow", "stoneknight", "blackrider", "nightmare", "held"]:
        os.makedirs(f"{GAME}/lord/models", exist_ok=True)
        if k == "held": save(f"{GAME}/lord/models/held.glb", None, {}, {n: R.loose(m, i + 9) for i, (n, m) in enumerate(HELD.items())}); continue
        b, m = globals()[k](); save(f"{GAME}/{'lord' if k == 'nightmare' else 'people'}/models/{k}.glb", b, {"risen": m}, {})
