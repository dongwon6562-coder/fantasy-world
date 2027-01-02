"""마상 시합에 나서는 말의 옷과 기사, 창. 묻힌 병사와 같은 도구로 빚고, 재질은 깨끗한 쇠와 두 빛깔의 천(risen.gdshader의 clean)이다.

/root/bv/bin/python art/lord/joust.py [caparison jouster joustheld]
   caparison  말 모형(beasts/models/horse.glb)의 뼈대에 그대로 붙는 마갑의 천과 얼굴쇠, 목의 겹판
   jouster    안장에 앉은 기사 한 벌. 등뼈(spine_2) 하나에 붙는다
   joustheld  두 빛깔로 감은 창, 부러진 토막, 창끝
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, "../war")]
import bpy
import numpy as np
import risen as R
import giants as G
from foes import GAME, bare_helm, R_helm, Z
from clay import A, Base, Figure, facing, fbm, grid, lathe, norm, save, tube, ease
ID = R.ID


twice = lambda kind: np.r_[kind, kind]          # 네모 하나가 세모 둘이 된다


def two(f, rows, cols, by):
    """두 빛깔로 나눈 천. by(줄, 칸)이 참인 데는 둘째 빛깔"""
    i, j = np.divmod(np.arange(len(f)), cols); return twice(np.where(by(i, j), ID("linen"), ID("flag")))


def caparison():
    b = Base(f"{GAME}/beasts/models/horse.glb"); g = Figure(b, 91); V, JJ, WW = b.parts["coat_body"][:3]; J = b.at
    main = JJ[np.arange(len(V)), WW.argmax(1)]; w = lambda names: np.isin(main, [b.bone(k) for k in names]); from scipy.spatial import cKDTree; tree = cKDTree(V); who = lambda c, names: w(names)[tree.query(c)[1]]
    body = ["root", "spine_1", "spine_2", "chest", "scapula_l", "scapula_r", "thigh_l", "thigh_r", "neck_1"]; zs = (J["root"][2] - .33, .60); belly = J["spine_1"][1] - .02
    g.wear("coat_body", 5200, lambda c: np.where(np.floor((c[:, 2] - zs[0]) / .30).astype(int) % 2, ID("linen"), ID("cloth")), lumps=.003, size=7, swell=.026, rust=.1, only=lambda c: who(c, body) & (c[:, 1] > np.where(c[:, 2] > .55, 1.22, 1.33)) & (c[:, 2] > zs[0]) & (c[:, 2] < .92))
    n, rows = 61, 19
    for sg in (-1, 1):
        q = np.linspace(zs[0] + .01, zs[1] + .03, n); P = np.zeros((rows, n, 3)); wide = []
        for z in q: s = (np.abs(V[:, 2] - z) < .05) & (V[:, 0] * sg > 0) & (V[:, 1] > belly - .22) & (V[:, 1] < belly + .30); wide.append(np.abs(V[s, 0]).max() + .036 if s.any() else .25)
        wide = np.convolve(np.pad(wide, 3, "edge"), np.ones(7) / 7, "valid")
        for i, z in enumerate(q):
            dag = .055 * np.abs(np.sin((z - zs[0]) / .15 * np.pi / 2))          # 아랫단의 둥근 톱니
            for j in range(rows): t = j / (rows - 1); P[j, i] = A(sg * (wide[i] + .05 * t + .030 * np.sin(i * .62 + .8 * np.sin(i * .21)) * t ** .8), belly + .05 - (.70 + dag) * t, z)
        v, f = grid(P); stripe = np.floor((q[:-1] + .0025 - zs[0]) / .30).astype(int) % 2; Jt, Wt = b.nearest(P[0])
        kind = two(f, rows - 1, n - 1, lambda i, j: (stripe[j] == 1) ^ (i >= rows - 4)); g.add(v, f, kind, (np.tile(Jt, (rows, 1)), np.tile(Wt, (rows, 1))), np.repeat(np.linspace(0, .50, rows), n), two=True)
    a = np.linspace(-1.62, 1.62, 47); P = np.zeros((rows, 47, 3))          # 가슴을 두른 앞자락
    for i, q in enumerate(a):
        for j in range(rows): t = j / (rows - 1); k = 1 + .17 * t + .030 * np.sin(q * 9) * t; P[j, i] = A(np.sin(q) * (.375 + .01 * t) * k, 1.44 + .05 * np.cos(q) - (.62 + .045 * np.abs(np.sin(q * 7.3))) * t, .50 + np.cos(q) * .43 * k)
    v, f = grid(P); Jt, Wt = b.nearest(P[0] * A(.8, 1, 1)); g.add(v, f, two(f, rows - 1, 46, lambda i, j: ((j // 6) % 2 == 1) ^ (i >= rows - 4)), (np.tile(Jt, (rows, 1)), np.tile(Wt, (rows, 1))), np.repeat(np.linspace(0, .45, rows), 47), two=True)
    # 얼굴쇠와 목의 겹판
    g.wear("coat_body", 1500, "iron", swell=.014, rust=.1, worn=.5, only=lambda c: who(c, ["head"]) & (c[:, 2] > J["head"][2] - .02) & (np.abs(c[:, 0]) < .10) & (c[:, 1] > J["jaw"][1] - .12 - (c[:, 2] - J["jaw"][2]) * .55)); nose = V[(np.abs(V[:, 0]) < .03) & w(["head"])]
    front = nose[np.argmin(np.abs(nose[:, 1] - (J["head"][1] - .08)) + 10 * (nose[:, 2] < J["head"][2] + .05))]; g.add(*tube([front, front + norm(A(0, .55, 1)) * .11], [.016, .001], 7), "iron", "head", .1, .8)
    for i, (lo, up) in enumerate(((.0, .28), (.22, .50), (.44, .72), (.66, .95))):
        bone = ["neck_1", "neck_1", "neck_2", "neck_2"][i]; a = np.linspace(-1.75, 1.75, 17); P, _, w_ = G.girth(b, J["neck_1"], J["head"], np.linspace(lo, up, 4), a, ["neck_1", "neck_2", "head", "chest"], (0, 1, -.8)); G.plate(g, P + w_[None] * (.022 + .010 * np.linspace(1, 0, 4)[:, None, None]), w_, "iron", bone, .008, False, .1, .6, .007)
    top = V[(np.abs(V[:, 0]) < .03) & w(["head"])]; top = top[np.argmax(top[:, 1])]; r = np.random.default_rng(4)          # 정수리의 깃 다발
    for k in range(26): d = norm(A(r.normal(0, .22), 1, -.25 + r.normal(0, .2))); L = r.uniform(.14, .24); o = top + A(0, .0, -.01); g.add(*tube([o, o + d * L * .5, o + d * L * .85 + A(0, -.005, -.04), o + d * L + A(0, -.05, -.10)], [.004, .013, .012, .001], 5, flat=.5), "cloth" if k % 2 else "linen", "head", .1)
    return b, g.mesh(24, .3)


def shield(g, at, out, up, bone):
    """위가 반듯하고 아래가 뾰족한 방패. 넷으로 나눈 두 빛깔에 놋쇠 테"""
    m, k = 23, 27; t = np.linspace(-1, 1, k); z = norm(out); x = norm(np.cross(up, z)); y = np.cross(z, x); P = []
    for q in t: wide = .255 * (1 - ease(-q, -.10, 1.02) ** 1.7 * .97); P.append([A(u * wide, q * .34, .05 - .075 * (u * wide / .255) ** 2 - .03 * q * q) for u in np.linspace(-1, 1, m)])
    P = np.array(P); v, f = grid(P); i, j = np.divmod(np.arange(len(f)), m - 1); kind = np.where((i < 15) ^ (j < (m - 1) // 2), ID("linen"), ID("cloth")); into = lambda p: np.asarray(at) + x * p[:, :1] + y * p[:, 1:2] + z * p[:, 2:]; v = into(v)
    f2 = facing(v, f, np.asarray(at) - z); g.add(v, f2, twice(kind), bone, .05, .2); g.add(v - z * .014, f2[:, ::-1], "wood", bone, .2)
    rim = np.concatenate([P[0], P[1:, -1], P[-1, ::-1][1:], P[::-1, 0][1:]]); g.add(*tube(into(rim), .010, 6), "brass", bone, .1, .8)
    v, f = lathe([(.050, .0), (.045, .025), (.022, .040), (.0005, .044)], 16, into(A(0, 2 / 27 * .34, .05)[None])[0], z); g.add(v, f, "brass", bone, .1, .9)


def crest(g):
    """투구 꼭대기의 깃 다발과 뒤로 날리는 두건"""
    bare_helm(g); r = np.random.default_rng(8); c = A(0, 1.785, Z)
    for k in range(40): d = norm(A(r.normal(0, .16), 1, -.12 + r.normal(0, .16))); L = r.uniform(.20, .34); g.add(*tube([c, c + d * L * .45, c + d * L * .8 + A(0, 0, -.05), c + d * L + A(0, -.07, -.15), c + d * L * .95 + A(0, -.18, -.22)], [.004, .014, .015, .011, .001], 5, flat=.5), "linen" if k % 3 == 0 else "cloth", "head", .1)
    g.add(*lathe([(.030, -.01), (.040, .01), (.026, .05)], 12, c), "brass", "head", .1, .8)


def surcoat(kb, kg):
    """갑옷 위에 입은 소매 없는 겉옷"""
    ring = np.linspace(-np.pi, np.pi, 41)
    P = np.array([[A(np.sin(q) * (rx + fl * .018 * np.sin(q * 7)), y, zc + np.cos(q) * (rz + fl * .018 * np.sin(q * 7))) for q in ring[:-1]] for y, rx, rz, zc, fl in ((1.40, .168, .150, .012, 0), (1.30, .200, .170, .012, 0), (1.18, .192, .165, .012, 0), (1.06, .182, .160, .012, .2), (.98, .195, .170, .012, .5), (.88, .225, .195, .012, 1), (.76, .255, .225, .012, 1.6))]); v, f = grid(P, True); i, j = np.divmod(np.arange(len(f)), 40); f = facing(v, f, A(0, 1.1, 0)); kg.add(v, f, twice(np.where((j < 20) ^ (i > 2), ID("cloth"), ID("linen"))), None if False else (np.tile([kb.bone("spine_2"), 0, 0, 0], (len(v), 1)), np.tile([1., 0, 0, 0], (len(v), 1))), .1, two=True)
    kg.add(*tube(np.array([[np.sin(q) * .197, 1.03, .012 + np.cos(q) * .174] for q in ring]), .016, 6), "leather", "spine_2", .1, .3)


def jouster():
    hb = Base(f"{GAME}/beasts/models/horse.glb"); g = Figure(hb, 92); V = hb.parts["coat_body"][0]; J = hb.at
    R.greathelm = crest; keep = G.knight_figure if hasattr(G, "knight_figure") else None; kb, kg = R.knight_figure(); R.greathelm = R_helm; old = [i for i, q in enumerate(kg.bits) if (q[2] == ID("flag")).all()]; [kg.bits.pop(i) for i in old[::-1]]
    surcoat(kb, kg)
    s2 = J["spine_2"]; back = V[(np.abs(V[:, 0]) < .04) & (np.abs(V[:, 2] - (s2[2] - .08)) < .05), 1].max(); sz = s2[2] - .08
    P = np.array([[A(np.sin(q) * (.28 + .02 * abs(z) * 3), back + .035 + .05 * np.cos(q) - .30 * (1 - np.cos(q)) + (.20 * ease(-z, .16, .26) + .17 * ease(z, .16, .26)) * np.cos(q) ** 2, sz + z) for q in np.linspace(-1.35, 1.35, 17)] for z in np.linspace(-.27, .27, 15)]); v, f = grid(P); g.add(v, facing(v, f, A(0, back - .3, sz)), "leather", "spine_2", .1, .3, two=True)
    turns = {"left_foot": (-8, 0, 0), "right_foot": (-8, 0, 0), "spine_1": (8, 0, 0), "right_arm": (22, 0, -14), "right_elbow": (-88, 0, 0), "left_arm": (-30, 0, 6), "left_elbow": (-62, -20, 0), "neck": (-4, 0, 0)}
    for s, sg in (("left", 1), ("right", -1)): turns[f"{s}_leg"] = (-58, 0, sg * 24); turns[f"{s}_knee"] = (72, 0, -sg * 10)
    bits, at = G.posed(kb, kg.bits, turns, (0, back + .12 - kb.at["hips"][1], sz - .02))
    for q in bits: g.add(q[0], q[1], q[2], "spine_2", np.minimum(q[5], .15), q[6], q[7], q[8])
    hand = at["left_hand"]; shield(g, hand + A(.05, .10, .09), A(.42, .05, 1), A(0, 1, -.06), "spine_2")
    for sg in (-1, 1): g.add(*tube(np.array([at["left_hand_middle_1"] + A(sg * .02, 0, 0), (hand + J["neck_2"]) / 2 + A(sg * .16, .05, 0), J["head"] + A(sg * .12, -.12, .05)]), .008, 4), "leather", "spine_2", .1)
    print("손", at["right_hand"].round(3), at["right_hand_middle_1"].round(3), "방패", (hand + A(.05, .10, .09)).round(3), "머리", at["head"].round(3), "가슴", at["spine_3"].round(3))
    return hb, g.mesh(24, .3)


def joustman():
    """말에서 떨어질 때의 같은 기사. 사람의 뼈대로 움직인다"""
    R.greathelm = crest; kb, kg = R.knight_figure(); R.greathelm = R_helm; old = [i for i, q in enumerate(kg.bits) if (q[2] == ID("flag")).all()]; [kg.bits.pop(i) for i in old[::-1]]; surcoat(kb, kg); return kb, kg.mesh(24)


# ── 창. 쥔 자리가 원점이고 +z로 뻗는다 ─────────────────────────────────────────────────
def shaft(g, lo, hi, bands):
    """두 빛깔로 감아 오른 나무 창자루"""
    rad = lambda z: np.interp(z, [-.80, -.14, -.07, .07, .14, .5, 3.1], [.036, .032, .021, .021, .034, .037, .020]); n = 16; z = np.linspace(lo, hi, bands + 1); q = np.linspace(0, 2 * np.pi, n + 1)[:-1]; P = np.array([[A(np.cos(u) * rad(k), np.sin(u) * rad(k), k) for u in q] for k in z]); v, f = grid(P, True); i, j = np.divmod(np.arange(len(f)), n); g.add(v, facing(v, f, v.mean(0)) if False else f, twice(np.where(((j + i * 2) // 8) % 2, ID("linen"), ID("cloth"))), None, .05, .3, two=True)


def crown_tip(g, at=3.08):
    """시합에 쓰는 뭉툭한 창끝. 세 갈래라 찌르지 않고 걸린다"""
    g.add(*lathe([(.021, -.07), (.027, -.06), (.027, .0), (.034, .03), (.0005, .04)], 14, A(0, 0, at), (0, 0, 1)), "iron", None, .05, .8); [g.add(*tube([A(np.cos(q) * .018, np.sin(q) * .018, at + .02), A(np.cos(q) * .034, np.sin(q) * .034, at + .055), A(np.cos(q) * .038, np.sin(q) * .038, at + .085)], [.013, .012, .007], 7), "iron", None, .05, .8) for q in (1.57, 3.66, 5.76)]


def guard(g):
    v, f = lathe([(.030, .03), (.075, .02), (.125, -.045), (.132, -.085), (.126, -.082), (.070, .0), (.030, .015)], 28, A(0, 0, .17), (0, 0, 1)); g.add(v, f, "iron", None, .05, .7, two=True); g.add(*tube(np.array([[np.cos(q) * .130, np.sin(q) * .130, .087] for q in np.linspace(0, 2 * np.pi, 29)]), .006, 5, up=(0, 0, 1)), "brass", None, .05, .8)


def joustlance(g): shaft(g, -.80, 3.04, 64); guard(g); crown_tip(g)


def splinters(g, at, way):
    for k in range(13): q = g.rng.uniform(0, 6.28); r = g.rng.uniform(.006, .026); L = g.rng.uniform(.06, .24); p = A(np.cos(q) * r, np.sin(q) * r, at - way * .03); g.add(*tube([p, p + A(np.cos(q) * .006, np.sin(q) * .006, way * L * .5), p + A(np.cos(q) * .02, np.sin(q) * .02, way * L)], [.009, .006, .0006], 4, up=(1, 0, 0)), "wood", None, .1, .9)


def brokenlance(g): shaft(g, -.80, 1.42, 37); guard(g); splinters(g, 1.42, 1)
def lancebit(g): shaft(g, 1.9, 2.5, 10); splinters(g, 2.5, 1); splinters(g, 1.9, -1)
def lancetip(g): shaft(g, 2.55, 3.04, 9); splinters(g, 2.55, -1); crown_tip(g)
def splint(g): p = A(0, 0, 0); g.add(*tube([A(0, 0, -.11), A(.006, 0, 0), A(0, .004, .12)], [.001, .009, .0006], 4, up=(1, 0, 0)), "wood", None, .1, .9)


HELD = dict(joustlance=joustlance, brokenlance=brokenlance, lancebit=lancebit, lancetip=lancetip, splint=splint)
if __name__ == "__main__":
    for k in sys.argv[1:] or ["caparison", "jouster", "joustman", "joustheld"]:
        if k == "joustheld": save(f"{GAME}/lord/models/joustheld.glb", None, {}, {n: R.loose(m, i + 19) for i, (n, m) in enumerate(HELD.items())}); continue
        b, m = globals()[k](); save(f"{GAME}/{'people' if k == 'joustman' else 'lord'}/models/{k}.glb", b, {"risen": m}, {}); print(k, len(m["f"]))
