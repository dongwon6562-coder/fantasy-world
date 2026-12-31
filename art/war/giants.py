"""오우거, 성문의 문지기, 빈 기사의 말. 몸은 트롤과 말의 모형을 다시 빚는다.

/root/bv/bin/python art/war/giants.py [ogre gate horse held]
"""
import os
import sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from risen import GAME, HELD, blade, girth, kite, knight_figure, loose, plate
from clay import A, Base, Figure, blades, clod, ease, facing, fbm, frayed, grid, lathe, norm, poppy, posed, save, shaken, tube

FULL = np.linspace(-np.pi, np.pi, 25)[:-1]


def block(g, at, size, turn=0., stuff="stone", bones=None, seed=0, rough=.012):
    """모서리가 닳은 돌덩이."""
    m = 4; P = []; s = np.asarray(size) / 2
    for y in np.linspace(-1, 1, m + 1): ring = [(x, -1) for x in np.linspace(-1, 1, m + 1)[:-1]] + [(1, z) for z in np.linspace(-1, 1, m + 1)[:-1]] + [(x, 1) for x in np.linspace(1, -1, m + 1)[:-1]] + [(-1, z) for z in np.linspace(1, -1, m + 1)[:-1]]; P.append([A(x, y, z) for x, z in ring])
    P = np.array(P); r = np.linalg.norm(P, axis=-1, keepdims=True); P = P * (1 - .09 * np.clip(r - 1.15, 0, 1)); P = P * s; q = P.reshape(-1, 3); P = P + (fbm(q + seed * 3.1, 6).reshape(P.shape[:2]) * rough)[..., None] * norm(P)
    c, n = np.cos(turn), np.sin(turn); P = P @ np.array([[c, 0, -n], [0, 1, 0], [n, 0, c]]); v, f = grid(P, True); k = len(v); v = np.r_[v, P[0].mean(0)[None], P[-1].mean(0)[None]]; a = np.arange(P.shape[1]); b = (a + 1) % P.shape[1]; o = (len(P) - 1) * P.shape[1]
    f = np.r_[f, np.stack([a, b, np.full(len(a), k), np.full(len(a), k)], 1), np.stack([a + o, b + o, np.full(len(a), k + 1), np.full(len(a), k + 1)], 1)]; v2 = v; m0 = v2.mean(0); t = np.r_[f[:, [0, 1, 2]], f[:, [0, 2, 3]]]; t = t[(t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]; w = np.cross(v2[t[:, 1]] - v2[t[:, 0]], v2[t[:, 2]] - v2[t[:, 0]]); bad = (w * (v2[t].mean(1) - m0)).sum(1) < 0; t[bad] = t[bad][:, ::-1]
    g.add(v2 + np.asarray(at), t, stuff, bones, .4, .3)


def chain(g, line, r=.030, bones=None, stuff="iron"):
    """늘어진 쇠사슬."""
    line = np.asarray(line, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]; n = max(int(s[-1] / (r * 2.3)), 2); P = np.stack([np.interp(np.linspace(0, s[-1], n), s, line[:, k]) for k in range(3)], 1); d = norm(np.gradient(P, axis=0))
    for i, (p, t) in enumerate(zip(P, d)):
        x = norm(np.cross(t, [.3, .2, 1])); y = np.cross(t, x); x = x if i % 2 else y; a = np.linspace(0, 2 * np.pi, 9); g.add(*tube(p + t * np.cos(a)[:, None] * r * 1.45 + x * np.sin(a)[:, None] * r * .85, r * .27, 4, up=np.cross(t, x) + 1e-3), stuff, bones, .6, .4)


def hang(g, a, b, sag, n=9): t = np.linspace(0, 1, n)[:, None]; return a + (b - a) * t - A(0, 1, 0) * sag * 4 * t * (1 - t)


def ogre():
    head = A(0, 2.16, .42)
    def fat(p):
        q = p.copy(); arm = ease(np.abs(p[:, 0]), .42, .58) * ease(p[:, 1], 1.0, 1.3)
        d = (p - A(0, 1.44, .10)) / A(.46, .40, .40); k = np.exp(-(d ** 2).sum(1) * .9) * (1 - arm); q += k[:, None] * (p - A(0, 1.52, .02)) * A(.42, .12, .62); q[:, 1] -= .07 * k * ease(p[:, 2], .1, .5)         # 늘어진 배
        h = ease((p[:, 1] - 2.02) * 1.6 + (p[:, 2] - .40) * 1.6, 0, .22) * (1 - ease(np.abs(p[:, 0]), .20, .30))
        r = q - head; low = ease(-p[:, 1], -2.24, -2.12); q = q + h[:, None] * (r * .20 + low[:, None] * (r * A(.42, .10, .10) + A(0, -.018, .055))); q[:, 1] -= h * .05 * ease(p[:, 1], 2.30, 2.42); return q
    b = Base(f"{GAME}/people/models/troll.glb").scale(1.30, fat); g = Figure(b, 31)
    g.wear(["skin_head", "skin_head__still", "skin_body", "skin_arms", "skin_legs"], 15000, "skin", lumps=.013, size=7)
    g.wear("cloth__trousers", 2400, "hide", lumps=.016, size=7, swell=.012, rust=.7)
    for s in ("left", "right"): g.wear(f"eye__{s}", 200, "eye")
    g.wear("mouth__lower", 600, "bone"); g.wear("mouth__upper", 600, "bone"); g.wear("mouth__sock", 200, "hollow"); g.wear("mouth__fangs", 200, "bone")
    H = b.at["head"]; teeth = b.parts["mouth__lower"][0]; low = A(0, np.percentile(teeth[:, 1], 60), np.percentile(teeth[:, 2], 90))
    for sg, long in ((1, .23), (-1, .13)): t = np.linspace(0, 1, 9); base = low + A(sg * .105, -.03, -.015); g.add(*tube(base + np.c_[sg * .05 * np.sin(t * 2.2), long * t, .05 * np.sin(t * 2.6) + .02 * t], .030 * (1 - .85 * t ** 1.6), 8, up=(0, 0, 1)), "bone", "head", .5, .3)        # 위로 솟은 엄니. 하나는 부러졌다
    # 어깨에 두른 털가죽: 올마다 길이가 다른 자락
    J = b.at; ang = np.linspace(-2.55, 2.55, 58); c0 = A(0, J["neck"][1] - .02, J["neck"][2] - .16); top = np.array([c0 + A(np.sin(a) * .52, .02 - .10 * abs(np.sin(a)) ** 2, -np.cos(a) * .40) for a in ang])
    d, k = b.tree.query(top + A(0, .3, 0) + norm(top - c0) * .05); P = []
    for j, q in enumerate(np.linspace(0, 1, 11)):
        row = c0 + A(0, .06, 0) + (top - c0) * (.42 + .95 * q) - A(0, 1, 0) * (.30 * q ** 1.6)[..., None] * 1. if False else np.array([c0 + A(np.sin(a) * (.30 + .42 * q), .10 - .52 * q ** 1.7, -np.cos(a) * (.22 + .32 * q)) for a in ang]); P.append(row)
    P = np.array(P); flat = P.reshape(-1, 3); inner = c0 - A(0, .35, .05); way = norm(flat - inner); _, k = b.tree.query(flat); near = b.cloud[k]; depth = ((flat - near) * norm(near - inner)).sum(1); P = (flat + norm(near - inner) * np.maximum(.035 - depth, 0)[:, None]).reshape(P.shape) + g.rng.normal(0, .010, P.shape); v, f = grid(P); cut = np.repeat(.78 + .22 * g.rng.random(58), 1)
    g.add(v, frayed(v, f, lambda c: fbm(c, 5) > .60), "fur", None, .6, .1, two=True)
    for a, q in zip(P[-1], P[-3]):
        for _ in range(3): o = g.rng.normal(0, .022, 3); g.add(*tube([q + o, a + o, a + o * 1.5 + A(0, -g.rng.uniform(.06, .17), 0) + (a - q) * .3], [.018, .016, .002], 4), "fur", None, .5)
    # 싸움터에서 주운 방패를 밧줄에 꿰어 배와 어깨에 찼다
    n = len(g.bits); belt = b.at["hips"] + A(0, .16, 0); a = np.linspace(-np.pi, np.pi, 41); far = np.stack([np.sin(a) * 1.1, 0 * a, np.cos(a) * 1.3], 1) + belt; ring = []
    trunk = np.concatenate([b.parts[k][0] for k in ("skin_body", "cloth__trousers")]); trunk = trunk[np.abs(trunk[:, 1] - belt[1]) < .10]; ph = np.arctan2(trunk[:, 0], trunk[:, 2] - belt[2])
    for q in a: w = np.abs((ph - q + np.pi) % (2 * np.pi) - np.pi) < .16; ring.append(np.percentile(np.hypot(trunk[w, 0], trunk[w, 2] - belt[2]), 97) if w.any() else .6)
    ring = np.array(ring); line = belt + np.stack([np.sin(a) * (ring + .03), .02 * np.sin(a * 5) - .03 * np.cos(a), np.cos(a) * (ring + .03)], 1)
    for o in (0, .045): g.add(*tube(line + A(0, o, 0) + g.rng.normal(0, .004, line.shape), .026, 6), "root", ("hips", "spine_1", .4), .3)
    def shield(at, out, up, size, bones, dark):
        s = loose(kite, 77 + len(g.bits)); z = norm(out); x = norm(np.cross(up, z)); y = np.cross(z, x); from clay import STUFF; ids = np.floor(s["uv"][:, 0] * 32).astype(int); tri = ids[s["f"][:, 0]]
        if dark: tri = np.where(tri == STUFF.index("cloth"), STUFF.index("wood"), tri)
        keep = ~np.isin(tri, [STUFF.index("leaf"), STUFF.index("earth")]); p = s["v"] * size; g.add(np.asarray(at) + x * p[:, :1] + y * p[:, 1:2] + z * p[:, 2:], s["f"][keep], tri[keep], bones, .6, .3)
    at = lambda q, up, out: belt + A(np.sin(q) * (np.interp(q, a, ring) + out), up, np.cos(q) * (np.interp(q, a, ring) + out))
    shield(at(-.42, -.26, .06), A(-.42, .05, 1), A(.10, 1, 0), 1.02, ("hips", "spine_1", .3), False); shield(at(.50, -.22, .05), A(.55, .05, 1), A(-.12, 1, 0), .95, ("hips", "spine_1", .3), True); shield(at(1.75, -.30, .06), A(1, 0, -.1), A(0, 1, .15), .92, "hips", False)
    sh = b.at["right_arm"]; shield(sh + A(-.16, .12, .06), A(-1, .75, .35), A(-.5, 1, 0), 1.05, ("right_arm", "right_shoulder", .5), True)
    c = b.at["left_arm"] + A(.13, .12, 0); z = norm(A(.85, .75, .15)); x = norm(np.cross([0, 0, 1.], z)); y = np.cross(z, x); q = np.linspace(0, 2 * np.pi, 21); bone = ("left_arm", "left_shoulder", .5)          # 왼 어깨에는 수레바퀴
    g.add(*tube(c + (x * np.cos(q)[:, None] + y * np.sin(q)[:, None]) * .36, .030, 6, up=z), "wood", bone, .4, .3); g.add(*tube(c + (x * np.cos(q)[:, None] + y * np.sin(q)[:, None]) * .388, .012, 4, up=z), "iron", bone, .7, .3); v, f = lathe([(.05, -.05), (.075, -.02), (.075, .06), (.045, .09), (.0005, .09)], 10, c, z); g.add(v, f, "wood", bone, .4)
    for k in range(9):
        if k == 4: continue
        w = x * np.cos(k * .698) + y * np.sin(k * .698); g.add(*tube([c + w * .05, c + w * .35], .017, 5, up=z), "wood", bone, .4)
    for s in ("left", "right"):          # 팔목에 감은 사슬과 가죽
        e, h = b.at[f"{s}_elbow"], b.at[f"{s}_hand"]; P, _, w = girth(b, e, h, np.linspace(.62, .92, 4), FULL, [f"{s}_elbow"], (.9 if s == "left" else -.9, 0, -.4)); plate(g, P + w[None] * .012, w, "leather", f"{s}_elbow", .012, True, rim=.010); P, _, w = girth(b, e, h, np.linspace(.66, .88, 21), np.linspace(0, 6 * np.pi, 21), [f"{s}_elbow"], (.9 if s == "left" else -.9, 0, -.4)); chain(g, np.array([P[i, i] + w[i] * .035 for i in range(21)]), .024, f"{s}_elbow")
    neck = b.at["neck"]; t = np.linspace(-1.9, 1.9, 9)       # 목에 건 이빨과 투구
    necklace = np.stack([np.sin(t) * .36, neck[1] - .12 - .30 * np.cos(t * .8), neck[2] + .10 + np.cos(t) * .42], 1); _, k = b.tree.query(necklace); necklace = b.cloud[k] + norm(b.cloud[k] - A(0, neck[1] - .4, neck[2] - .25)) * .03; g.add(*tube(necklace, .010, 5), "leather", "spine_3")
    for p in necklace[1:-1]: g.add(*tube([p, p + A(0, -.07, .015), p + A(0, -.12, .005)], [.016, .013, .002], 5), "bone", "spine_3", .5)
    return b, g.mesh(24, .35)


def gate():
    b = Base(f"{GAME}/people/models/troll.glb").scale(1.42); g = Figure(b, 41); k = 1.42
    g.wear(["skin_body", "skin_head__still"], 3200, "earth", lumps=.018, size=6, only=lambda c: c[:, 1] < 3.10); g.wear("skin_legs", 2600, "mail", lumps=.008, size=6); g.wear("skin_arms", 4600, lambda c: np.where((np.abs(c[:, 0]) < .95) & (c[:, 1] > 2.35), 11, 0), lumps=.014, size=8); g.wear("cloth__trousers", 2600, "cloth", lumps=.014, size=6, swell=.018, rust=.6)
    base, top = A(0, 1.12, .075) * k, A(0, 2.12, .215) * k; trunk = ["spine_1", "spine_2", "spine_3", "hips", "neck", "left_shoulder", "right_shoulder"]
    P, _, w = girth(b, base, top, np.linspace(.46, .98, 9), FULL, trunk); plate(g, P * 1. + w[None] * .060, w, "iron", "spine_3", .02, True, .5, .4, .020)                     # 가슴판
    for i, (lo, up, bone) in enumerate(((.33, .50, "spine_2"), (.21, .37, "spine_1"), (.08, .25, "hips"), (-.06, .12, "hips"))): P, _, w = girth(b, base, top, np.linspace(lo, up, 4), FULL, trunk); s = np.linspace(1, 0, 4)[:, None, None]; plate(g, P + w[None] * (.062 + .012 * i + .02 * s), w, "iron", bone, .016, True, .55, .35, .016)
    P, _, w = girth(b, base, top, np.linspace(.02, .08, 3), FULL, trunk); g.add(*tube(np.r_[P[1], P[1][:2]] + np.r_[w, w[:2]] * .15, .045, 6, flat=1.), "leather", "hips", .6)
    # 배 앞에 매단 성문의 자물쇠
    c = base + A(0, .06, .92); block(g, c, (.30, .26, .09), 0, "iron", "hips", 3, .003); q = np.linspace(-1.57, 1.57, 9); g.add(*tube(np.c_[np.sin(q) * .10, .13 + .12 * np.cos(q), 0 * q] + c, .022, 6, up=(0, 0, 1)), "iron", "hips", .5, .6); v, f = lathe([(.030, 0), (.0005, .002)], 8, c + A(0, .02, .047), (0, 0, 1)); g.add(v, f, "hollow", "hips"); g.add(c + np.array([[-.012, .02, .049], [.012, .02, .049], [.018, -.07, .049], [-.018, -.07, .049]]), [[0, 1, 2, 3]], "hollow", "hips", two=True)
    # 어깨: 성벽의 이빨 돌을 그대로 이고 있다
    for sg, s in ((1, "left"), (-1, "right")):
        sh = b.at[f"{s}_arm"]; bone = (f"{s}_arm", f"{s}_shoulder", .55); c = sh + A(sg * .08, .17, -.02)
        for x, y, z, w_, h, d, t in ((0, .02, 0, .62, .20, .66, .1), (.02, .19, .20, .46, .17, .22, .05), (.02, .20, -.19, .48, .20, .24, .16), (.14, .36, .21, .22, .20, .20, .1), (-.14, .37, -.18, .21, .22, .20, .2), (.16, .37, -.19, .18, .17, .20, -.1)): block(g, c + A(sg * x, y, z), (w_, h, d), sg * t, "stone", bone, len(g.bits), .020)
        P, _, w = girth(b, sh, b.at[f"{s}_elbow"], np.linspace(.30, .80, 5), FULL, [f"{s}_arm"], (sg * .8, .2, -.2)); plate(g, P + w[None] * .045, w, "iron", f"{s}_arm", .014, True, .55, .4, .014)
        P, _, w = girth(b, b.at[f"{s}_elbow"], b.at[f"{s}_hand"], np.linspace(.14, .92, 6), FULL, [f"{s}_elbow"], (sg * .9, 0, -.4)); plate(g, P + w[None] * (.035 + .02 * np.abs(np.linspace(-1, 1, 6))[:, None, None]), w, "iron", f"{s}_elbow", .014, True, .5, .45, .016)
        P, _, w = girth(b, b.at[f"{s}_knee"], b.at[f"{s}_foot"], np.linspace(.12, .92, 6), FULL, [f"{s}_knee"], (sg * .15, 0, 1)); plate(g, P + w[None] * (.040 + .03 * np.abs(np.linspace(-1, 1, 6))[:, None, None]), w, "iron", f"{s}_knee", .014, True, .55, .4, .016)
        c = b.at[f"{s}_knee"] + A(0, .02, .16); v, f = lathe([(.17, -.04), (.16, .03), (.10, .09), (.03, .12), (.0005, .19)], 12, c, (sg * .2, .05, 1)); g.add(v, f, "iron", (f"{s}_knee", f"{s}_leg", .5), .5, .5)
        for u in range(3): r = g.rng; chain(g, hang(g, sh + A(sg * (.20 - .14 * u), .16, .30), b.at["spine_3"] + A(sg * .10 * u, .22 - .16 * u, .60), .10 + .04 * u), .036, "spine_3")
    # 머리: 탑을 뒤집어쓴 듯한 투구. 얼굴 자리에는 내리닫이 쇠창살이 있고 그 속이 캄캄하다
    H = A(0, 3.13, .84); n = 28; a = np.linspace(-np.pi, np.pi, n + 1)[:-1]; ys = np.array([-.27, -.20, .16, .22, .23, .30, .31, .44]); rs = np.array([.250, .225, .225, .235, .275, .275, .262, .262])
    P = np.array([[H + A(np.sin(q) * r, y, np.cos(q) * r * 1.08) for q in a] for y, r in zip(ys, rs)]); v, f = grid(P, True); row = np.repeat(np.arange(7), n); mid = np.tile(a + np.pi / n, 7); f = f[~((row == 1) & (np.abs(mid) < .92)) & ~((row == 6) & (np.floor((mid + np.pi) / (2 * np.pi) * 14).astype(int) % 2 == 0))]; m = H; g.add(v, facing(v, f, m), "iron", "head", .5, .4); q = m + (v - m) * A(.93, 1, .93); g.add(q, facing(q, f, m)[:, ::-1], "iron", "head", .8, 0.)
    g.add(*lathe([(.255, .29), (.12, .335), (.0005, .35)], 18, H), "iron", "head", .6, .2); v, f = lathe([(.200, -.24), (.200, .20), (.0005, .21)], 14, H); g.add(v, f, "hollow", "head")
    for q in np.linspace(-.78, .78, 7): p = H + A(np.sin(q) * .232, 0, np.cos(q) * .252); g.add(*tube([p + A(0, .18, 0), p + A(0, -.18, 0), p + A(0, -.30, .012)], [.017, .017, .002], 5), "iron", "head", .5, .6)
    for y in (-.09, .05): g.add(*tube(np.array([H + A(np.sin(q) * .236, y, np.cos(q) * .257) for q in np.linspace(-.95, .95, 11)]), .015, 5), "iron", "head", .5, .6)
    for sg in (-1, 1): v, f = lathe([(.026, 0), (.019, .010), (.0002, .015)], 9, H + A(sg * .085, .005, .205), (0, 0, 1)); g.add(v, f, "ember", "head")
    # 쇠창살 문의 뾰족한 살을 등에 졌다
    B = b.at["spine_3"] + A(0, .05, -.62)
    for i, x in enumerate(np.linspace(-.55, .55, 6)): g.add(*tube([B + A(x, -.75, .10), B + A(x, .55 + .12 * (i % 3), -.05), B + A(x, .78 + .12 * (i % 3), -.07)], [.034, .034, .003], 6), "iron", "spine_3", .65, .3)
    for y in (-.45, -.02, .38): g.add(*tube([B + A(-.62, y, .05), B + A(.62, y, .05)], .030, 5), "iron", "spine_3", .65, .3)
    r = np.random.default_rng(5); V = np.concatenate([q[0] for q in g.bits])       # 돌 위에 자란 풀과 담쟁이
    for i in range(34):
        s = r.choice([-1, 1]); x, z = s * r.uniform(.50, 1.02), .42 + r.normal(0, .22); near = np.hypot(V[:, 0] - x, V[:, 2] - z) < .06
        if not near.any(): continue
        p = A(x, V[near, 1].max(), z); bone = ("left_arm" if s > 0 else "right_arm", "left_shoulder" if s > 0 else "right_shoulder", .55)
        if i < 24: g.add(*blades(r, p - A(0, .01, 0), A(s * .3, 1, 0), 12, .20), "leaf", bone, two=True)
        else: st, pe = poppy(r, p, A(s * .2, 1, .1), r.uniform(.16, .26), .036); g.add(*st, "leaf", bone, two=True); g.add(*pe, "petal", bone, two=True)
    return b, g.mesh(24, .4)


def horse():
    b = Base(f"{GAME}/beasts/models/horse.glb"); g = Figure(b, 51); w = lambda names: np.isin(b.parts["coat_body"][1][np.arange(len(b.parts["coat_body"][0])), b.parts["coat_body"][2].argmax(1)], [b.bone(k) for k in names])
    V = b.parts["coat_body"][0]; from scipy.spatial import cKDTree; tree = cKDTree(V); who = lambda c, names: w(names)[tree.query(c)[1]]; J = b.at
    g.wear("coat_body", 5600, "earth", lumps=.016, size=9, swell=.002)
    body = ["root", "spine_1", "spine_2", "chest", "scapula_l", "scapula_r", "thigh_l", "thigh_r", "neck_1"]; zs = (J["root"][2] - .33, J["chest"][2] + .22); belly = J["spine_1"][1] - .02
    g.wear("coat_body", 3200, "cloth", lumps=.006, size=9, swell=.030, only=lambda c: who(c, body) & (c[:, 1] > belly - .20) & (c[:, 2] > zs[0]) & (c[:, 2] < zs[1] + .1), tear=lambda c: fbm(c, 5) > .55)
    for sg in (-1, 1):                 # 양옆으로 늘어진 마갑의 천
        Z_ = np.linspace(zs[0] + .02, zs[1], 34); rows = 17; P = np.zeros((rows, 34, 3)); hold = []
        for i, z in enumerate(Z_):
            s = (np.abs(V[:, 2] - z) < .05) & (V[:, 0] * sg > 0) & (V[:, 1] > belly - .22) & (V[:, 1] < belly + .30); x = np.abs(V[s, 0]).max() + .034 if s.any() else .25
            for j in range(rows): t = j / (rows - 1); P[j, i] = A(sg * (x + .035 * t + .022 * np.sin(i * 1.25) * t), belly - .02 - .74 * t, z)
        v, f = grid(shaken(g.rng, P)); Jt, Wt = b.nearest(P[0]); g.add(v, frayed(v, f, lambda c: (c[:, 1] < .42 + .40 * (.45 + .8 * fbm(np.c_[c[:, 2], 0 * c[:, 0] + sg, 0 * c[:, 0]], 5)) + .05 * fbm(c, 20)) | (fbm(c + sg, 6) > .44)), "flag", (np.tile(Jt, (rows, 1)), np.tile(Wt, (rows, 1))), np.repeat(np.linspace(0, .55, rows), 34), two=True)
    g.wear("coat_body", 900, "iron", swell=.016, rust=.5, worn=.45, only=lambda c: who(c, ["head"]) & (c[:, 2] > J["head"][2] - .02) & (np.abs(c[:, 0]) < .10) & (c[:, 1] > J["jaw"][1] - .12 - (c[:, 2] - J["jaw"][2]) * .55)); nose = V[(np.abs(V[:, 0]) < .03) & w(["head"])]; hi = nose[np.argmax(nose[:, 1] + nose[:, 2] * .35)]
    front = nose[np.argmin(np.abs(nose[:, 1] - (J["head"][1] - .08)) + 10 * (nose[:, 2] < J["head"][2] + .05))]; g.add(*tube([front, front + norm(A(0, .55, 1)) * .26], [.026, .001], 7), "iron", "head", .4, .6)       # 이마의 뿔쇠
    for i, (lo, up) in enumerate(((.0, .28), (.22, .50), (.44, .72), (.66, .95))):             # 목을 덮은 겹판
        p0, p1 = J["neck_1"], J["head"]; bone = ["neck_1", "neck_1", "neck_2", "neck_2"][i]; a = np.linspace(-1.75, 1.75, 13); P, _, w_ = girth(b, p0, p1, np.linspace(lo, up, 4), a, ["neck_1", "neck_2", "head", "chest"], (0, 1, -.8)); plate(g, P + w_[None] * (.022 + .010 * np.linspace(1, 0, 4)[:, None, None]), w_, "iron", bone, .008, False, .55, .4, .007)
    for sg in (-1, 1): e = b.parts["eye"][0]; e = e[e[:, 0] * sg > 0].mean(0); v, f = lathe([(.024, -.008), (.021, .006), (.0005, .013)], 9, e, (sg, .1, .25)); g.add(v, f, "ember", "head")
    r = np.random.default_rng(2); crest = [J["neck_1"], J["neck_2"], J["head"]]
    for i in range(46):                # 갈기와 꼬리는 풀뿌리와 마른 풀이다
        t = r.uniform(0, 1.9); k = int(t); p = crest[k] + (crest[min(k + 1, 2)] - crest[k]) * (t - k); far = p + A(0, .5, -.45); q = b.cloud[b.tree.query(far)[1]]; s = r.choice([-1, 1]); long = r.uniform(.16, .34); g.add(*tube([q, q + A(s * .05, .03, -.03), q + A(s * .10, -long * .5, -.04), q + A(s * .11, -long, -.02)], [.007, .008, .005, .001], 4), "root" if i % 3 else "leaf", ["neck_1", "neck_2", "head"][k], .5)
    tail = [J[f"tail_{k}"] for k in range(5)]; tail.append(tail[-1] * 2 - tail[-2])
    for i in range(30): o = r.normal(0, .035, (6, 3)) * np.array([.3, .7, 1, 1.2, 1.3, 1.5])[:, None]; L = np.array(tail) + o; L = L[: r.integers(4, 7)]; J_ = np.repeat(np.array([b.bone(f"tail_{min(q, 4)}") for q in range(len(L))]), 4); rad = np.linspace(.013, .003, len(L)); v, f = tube(L, rad, 4); jj = np.zeros((len(v), 4), int); jj[:len(J_), 0] = J_; jj[len(J_):, 0] = [J_[0], J_[-1]]; g.add(v, f, "root" if i % 3 else "leaf", (jj, np.tile([1., 0, 0, 0], (len(v), 1))), .5)
    # 안장과 굳은 자세의 기사
    kb, kg = knight_figure(); s2 = J["spine_2"]; back = V[(np.abs(V[:, 0]) < .04) & (np.abs(V[:, 2] - (s2[2] - .08)) < .05), 1].max(); sz = s2[2] - .08
    P = np.array([[A(np.sin(q) * (.26 + .02 * abs(z) * 3), back + .015 + .05 * np.cos(q) - .30 * (1 - np.cos(q)) + (.16 * ease(-z, .16, .26) + .13 * ease(z, .16, .26)) * np.cos(q) ** 2, sz + z) for q in np.linspace(-1.35, 1.35, 13)] for z in np.linspace(-.27, .27, 11)]); v, f = grid(P); g.add(v, facing(v, f, A(0, back - .3, sz)), "leather", "spine_2", .4, .5, two=True)
    turns = {"left_leg": (-62, 0, 0), "right_leg": (-62, 0, 0), "left_knee": (74, 0, 0), "right_knee": (74, 0, 0), "left_foot": (-8, 0, 0), "right_foot": (-8, 0, 0), "spine_1": (5, 0, 0), "right_arm": (22, 0, -14), "right_elbow": (-88, 0, 0), "left_arm": (-24, 0, 6), "left_elbow": (-58, -20, 0), "neck": (-4, 0, 0)}
    for s, sg in (("left", 1), ("right", -1)): turns[f"{s}_leg"] = (-58, 0, sg * 24); turns[f"{s}_knee"] = (72, 0, -sg * 10)
    bits, at = posed(kb, kg.bits, turns, (0, back + .10 - kb.at["hips"][1], sz - .02)); one = b.bone("spine_2")
    for q in bits: g.add(q[0], q[1], q[2], "spine_2", q[5], q[6], q[7], q[8])
    print("손", at["right_hand"].round(3), at["right_hand_middle_1"].round(3), "왼손", at["left_hand"].round(3), "등뼈", s2.round(3))
    bit = b.at["jaw"] + A(0, -.02, .16)
    for sg in (-1, 1): g.add(*tube(np.array([at["left_hand_middle_1"] + A(sg * .02, 0, 0), (at["left_hand"] + J["neck_2"]) / 2 + A(sg * .16, .05, 0), J["head"] + A(sg * .12, -.12, .05)]), .008, 4), "leather", "spine_2")
    return b, g.mesh(24, .3)


def trunk(g):
    """오우거의 통나무. 가지가 부러졌고, 맞은 칼과 창이 박혀 있다."""
    z = np.linspace(-.55, 2.75, 20); rad = .10 + .075 * ease(z, .1, 1.4) + .07 * ease(z, 2.2, 2.75); wob = np.c_[.04 * np.sin(z * 1.4), .03 * np.cos(z * 1.9), z]; v, f = tube(wob, rad, 13, up=(1, 0, 0)); p = v[:-2]; c = np.repeat(wob, 13, 0); p[:] = c + (p - c) * (1 + .22 * fbm(p * A(1, 1, .25), 5))[:, None]; g.add(v, f, "wood", None, .4, .2)
    for a, zz, l in ((.6, 1.1, .30), (2.6, 1.5, .22), (4.4, 1.9, .34), (1.6, 2.2, .26), (3.4, 2.45, .30), (5.4, 2.5, .34), (.2, 2.6, .3)): d = A(np.cos(a), np.sin(a), .35); p = A(0, 0, zz) + d * .10; g.add(*tube([p, p + d * l * .5, p + d * l + A(0, 0, .04)], [.05, .040, .018], 6), "wood", None, .4)
    for zz in (1.35, 2.05): r = float(np.interp(zz, z, rad)) + .012; g.add(*tube(np.array([[np.cos(a) * r + .04 * np.sin(zz * 1.4), np.sin(a) * r, zz] for a in np.linspace(0, 2 * np.pi, 15)]), .024, 5, up=(0, 0, 1), flat=1.6), "iron", None, .6, .4)
    s = loose(__import__("risen").sword, 3)
    from clay import STUFF
    for zz, a, t in ((1.72, 1.1, .5), (2.32, 2.9, -.4)): d = norm(A(np.cos(a), np.sin(a), t)); x = norm(np.cross(d, [0, 0, 1.])); y = np.cross(d, x); p = s["v"] - A(0, 0, .42); g.add(A(0, 0, zz) - d * .1 - (x * p[:, :1] + y * p[:, 1:2] + d * p[:, 2:]) * .8, s["f"], np.floor(s["uv"][s["f"][:, 0], 0] * 32).astype(int), None, .7, .2)
    for k in range(5): g.add(*clod(A(np.cos(k * 1.3) * .17, np.sin(k * 1.3) * .17, 2.70), A(1, 1, .8) * .09, k), "earth", None)


def door(g):
    """성문 한 짝. 문지기가 왼팔에 방패처럼 든다. 앞이 +z, 쥐는 자리가 원점."""
    W, top, low = .78, 1.25, -1.55; r = np.random.default_rng(6); n = 6
    for i in range(n):
        x0, x1 = -W + 2 * W * i / n + .008, -W + 2 * W * (i + 1) / n - .008; arch = top + .28 * np.cos((x0 + x1) / 2 / W * 1.25); end = low + r.uniform(0, .28); ys = np.linspace(end, arch, 11); P = np.array([[A(x0, y, .10), A((x0 + x1) / 2, y, .115), A(x1, y, .10), A(x1, y, .0), A(x0, y, .0)] for y in ys]) + r.normal(0, .004, (11, 5, 3)); v, f = grid(P, True); k = len(v); v = np.r_[v, P[0].mean(0)[None], P[-1].mean(0)[None]]; a = np.arange(5); b = (a + 1) % 5; f = np.r_[f, np.stack([a, b, 0 * a + k, 0 * a + k], 1), np.stack([a + 50, b + 50, 0 * a + k + 1, 0 * a + k + 1], 1)]; g.add(v, facing(v, f, A((x0 + x1) / 2, 0, .05)), "wood", None, .3 + .1 * (i % 3), r.uniform(0, .3), smooth=False)
    for y in (-1.02, -.10, .82):
        P = np.array([[A(x, y + s * .065, .122 + .012 * (1 - abs(s))) for s in (-1, 0, 1)] for x in np.linspace(-W, W, 9)]); v, f = grid(P); g.add(v, facing(v, f, A(0, y, 0)), "iron", None, .55, .4)
        for x in np.linspace(-W + .08, W - .08, 7): v, f = lathe([(.030, 0), (.024, .016), (.0005, .024)], 7, A(x, y, .130), (0, 0, 1)); g.add(v, f, "iron", None, .5, .7)
    edge = np.r_[[[-W, y, .06] for y in np.linspace(low + .1, top + .09, 6)], [[x, top + .29 * np.cos(x / W * 1.25), .06] for x in np.linspace(-W, W, 9)[1:-1]], [[W, y, .06] for y in np.linspace(top + .09, low + .1, 6)]]; g.add(*tube(edge, .040, 6, up=(0, 0, 1)), "iron", None, .55, .4)
    c = A(.38, -.12, .17); a = np.linspace(0, 2 * np.pi, 15); g.add(*tube(c + np.c_[np.sin(a) * .13, np.cos(a) * .13 - .10, 0 * a + .02], .020, 6, up=(0, 0, 1)), "iron", None, .4, .7)
    for y in (.5, -.5): chain(g, hang(g, A(-W * .9, y + .3, .14), A(W * .9, y + .2, .14), .28, 11), .034)
    for x, y, d in ((-.3, .5, (.2, .1, 1)), (.15, .95, (-.2, .3, 1)), (.5, .35, (.1, -.2, 1)), (-.5, -.55, (-.2, .2, 1)), (-.1, -.7, (.1, .1, 1))): d = norm(A(*d)); p = A(x, y, .11); g.add(*tube([p, p + d * .30], .006, 4), "wood", None, .5)
    g.add(*tube([A(0, .20, .02), A(0, .16, -.10), A(0, -.16, -.10), A(0, -.20, .02)], .030, 6), "iron", None, .6)
    for i in range(12): g.add(*blades(r, A(r.uniform(-.7, .7), top + .16 + .1 * r.random(), .05), A(0, 1, .2), 8, .16), "leaf", None, two=True)


def gatebar(g):
    """문지기의 무기: 성문을 가로지르던 빗장에 쇠를 씌운 것."""
    z = np.linspace(-.75, 2.35, 13); s = .070 + .040 * ease(z, .35, .6); P = np.array([[A(x * w, y * w, q) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for q, w in zip(z, s)]) + g.rng.normal(0, .004, (13, 4, 3)); v, f = grid(P, True); k = len(v); v = np.r_[v, P[-1].mean(0)[None], P[0].mean(0)[None]]; a = np.arange(4); b = (a + 1) % 4; f = np.r_[f, np.stack([a + 48, b + 48, 0 * a + k, 0 * a + k], 1), np.stack([a, b, 0 * a + k + 1, 0 * a + k + 1], 1)]; g.add(v, facing(v, f, A(0, 0, .8)), "wood", None, .4, .3, smooth=False)
    for q in (.62, 1.10, 1.58, 2.04, 2.30): w = .126; L = np.array([[-w, -w, q], [w, -w, q], [w, w, q], [-w, w, q], [-w, -w, q], [w, -w, q]]); g.add(*tube(L, .030, 4, up=(0, 0, 1), flat=1.5), "iron", None, .5, .5)
    for q in (1.34, 1.82, 2.18):
        for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0)): v, f = lathe([(.045, 0), (.030, .05), (.0005, .19)], 6, A(0, 0, q) + A(*d) * .11, d); g.add(v, f, "iron", None, .45, .6)
    g.add(*tube(np.c_[0 * z[:4], 0 * z[:4], np.linspace(-.35, .30, 4)], .100, 8, up=(1, 0, 0)), "leather", None, .5); chain(g, hang(g, A(0, .1, -.70), A(0, -.25, -1.0), .1, 5), .032)


HELD.update(trunk=trunk, door=door, gatebar=gatebar)
OUT = dict(ogre=("people/models/ogre", ogre), gate=("people/models/gatekeeper", gate), horse=("war/models/warhorse", horse))
if __name__ == "__main__":
    for k in sys.argv[1:] or [*OUT, "held"]:
        if k == "held": save(f"{GAME}/war/models/held.glb", None, {}, {n: loose(m, i, .2) for i, (n, m) in enumerate(HELD.items())})
        else: b, m = OUT[k][1](); save(f"{GAME}/{OUT[k][0]}.glb", b, {"risen": m}, {})
