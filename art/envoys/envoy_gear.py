"""사신들이 지닌 것: 이즈릭의 지팡이와 뼈 목걸이, 도르그의 망치, 세 고블린의 귀고리, 베른하르트의 갑옷 판과 가슴의 문장.

/root/bv/bin/python art/envoys/envoy_gear.py   -> game/envoys/models/gear.glb
지팡이와 망치는 쥐는 자리가 원점이고 z로 자란다. 나머지는 그 사람의 모형에 대고 만들어 모형의 좌표를 그대로 쓴다.
"""
import os
import sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [f"{HERE}/../castle", f"{HERE}/../guild"]
from plates import BVHTree, Vector, cape, knight
from shapes import bump, ease, export, fbm, norm, plate, put, stick, tube, turned

GAME = f"{HERE}/../../game/"
FOLK = GAME + "people/models/%s.glb"
OUT = GAME + "envoys/models/gear.glb"
TAU = 2 * np.pi
rng = np.random.default_rng(11)


def load(who):
    m = cape.Model(FOLK % who)
    J = {k: cape.back(q) for k, q in m.joint.items()}
    return m, J


def tree(m, names):
    V, F, k = [], [], 0
    for n, (p, f, _) in m.mesh.items():
        if n.startswith(names):
            V.append(cape.back(p)); F.append(f + k); k += len(p)
    V = np.concatenate(V)
    return BVHTree.FromPolygons(V.tolist(), np.concatenate(F).tolist()), V


def binding(thing, stuff, line, r, turns, thick, wide=.8):
    """막대를 촘촘히 감은 끈"""
    a = np.linspace(0, TAU * turns, turns * 14)
    k = a / a[-1] * (len(line) - 1)
    at = np.stack([np.interp(k, np.arange(len(line)), line[:, i]) for i in range(3)], -1)
    way = norm(np.gradient(at, axis=0)); x = norm(np.cross(way, [0, 1., .01])); y = np.cross(way, x)
    put(thing, stuff, tube(at + (x * np.cos(a)[:, None] + y * np.sin(a)[:, None]) * r, thick, 6, wide, (0, 0, 1)), sharp=80)


# ── 지팡이: 뒤틀린 산사나무, 꼭대기의 갈래에 끼워 묶은 왕의 뿔 조각 ─────────────────────────────
z = np.linspace(-.78, .62, 60)
sway = lambda t: np.stack([.013 * np.sin(t * 5.1 + .4) + .006 * np.sin(t * 13), .010 * np.sin(t * 6.3 + 2.0) + .004 * np.sin(t * 17), t], -1)
core = sway(z)
v, f, uv = tube(core, .0125 + .0035 * ease(z, .1, .6) + .0016 * np.sin(z * 31) * (np.sin(z * 9) > 0), 18, 1., (0, 1, 0))
v = v + norm(v - np.stack([np.interp(v[:, 2], z, core[:, i]) for i in range(2)] + [v[:, 2]], -1)) * (fbm(v, 26.)[:, None] * .0022)
put("envoy_staff", "wood", (v, f, uv), worn=.35, sharp=60)
for at, s in ((-.42, .010), (-.05, .011), (.33, .012), (.50, .013)):                       # 가지를 쳐 낸 옹이
    c = sway(np.array([at]))[0]; a = rng.uniform(0, TAU); put("envoy_staff", "wood", turned([(s * 1.05, -.004), (s, .006), (s * .75, .011), (.0002, .012)], 12, c + np.array([np.cos(a), np.sin(a), 0]) * .008, (np.cos(a), np.sin(a), .35)), worn=.5, sharp=60)
top = sway(np.array([.60]))[0]
for s in (-1, 1):                                                                         # 두 갈래
    q = np.linspace(0, 1, 16)
    line = top + np.stack([s * (.050 * np.sin(q * 1.75)), .004 * np.sin(q * 6), .150 * q], -1)
    put("envoy_staff", "wood", tube(line, .0125 * (1 - .52 * q) + .0009 * np.sin(q * 25), 12, 1., (0, 1, 0)), worn=.35, sharp=60)
# 뿔: 밑은 톱으로 자른 자리, 끝은 부러져 닳았다. 갈래 사이에서 활처럼 휘어 솟는다
q = np.linspace(0, 1, 46); turn = q * 1.75
line = top + np.array([-.006, 0, .028]) + np.stack([.155 * (1 - np.cos(turn)) - .010 * q, .020 * np.sin(q * 3.0), .235 * np.sin(turn) * .92], -1)
r = .0345 * (1 - q) ** .62 + .0035
rings = 1 + .045 * np.maximum(0, np.sin(q * 62)) * (1 - q * .8)                              # 뿔의 나이테 마디
v, f, uv = tube(line, r * rings, 26, .84, (0, 1, 0))
v = v + fbm(v, 60.)[:, None] * .0007
put("envoy_staff", "darkhorn", (v, f, uv), worn=.45, sharp=70)
way = norm(line[1] - line[0])
put("envoy_staff", "bone", turned([(.0002, .0030), (.0135, .0030), (.0265, .0026), (.0325, .0014), (.0335, -.0010)], 26, line[0], -way), worn=.3, sharp=60)      # 톱으로 자른 단면
for k0, w in ((7, .0060), (17, .0048)):                                                      # 은 테 둘
    t_ = norm(line[k0 + 1] - line[k0 - 1]); put("envoy_staff", "silver", turned([(r[k0] * 1.00, -w), (r[k0] * 1.13, -w), (r[k0] * 1.16, 0), (r[k0] * 1.09, w), (r[k0] * .96, w)], 30, line[k0], t_), worn=.45, sharp=45)
binding("envoy_staff", "rope", np.stack([top + [0, 0, .010], top + [0, 0, .062]]), .024, 9, .0036)
binding("envoy_staff", "leather", sway(np.linspace(-.075, .085, 12)), .0150, 22, .0036, .55)       # 쥐는 자리
put("envoy_staff", "iron", turned([(.0002, -.815), (.006, -.812), (.0125, -.775), (.0158, -.735), (.0158, -.705), (.0140, -.704)], 14), rust=.4, worn=.5, sharp=45)


def ribbon(thing, stuff, at, long, wide, phase, spread):
    s = np.linspace(0, 1, 26); mid = at + np.stack([spread[0] * s + .012 * np.sin(s * 5 + phase) * s, spread[1] * s + .012 * np.cos(s * 4 + phase) * s, -long * s], -1)
    side = norm(np.stack([np.cos(phase + s * 1.6), np.sin(phase + s * 1.6), 0 * s], -1)) * wide * (1 - .15 * s[:, None])
    G = np.stack([mid - side, mid - side * .3 + [0, .001, 0], mid + side * .3, mid + side], 1); k, n = G.shape[:2]; i = np.arange((k - 1) * n).reshape(k - 1, n)[:, :-1].ravel()
    f = np.stack([i, i + 1, i + n + 1, i + n], -1); u = np.stack([np.tile(np.arange(n), k) * .3 * wide * 12, np.repeat(s * long * 8, n)], -1); V = G.reshape(-1, 3)
    for face in (f, f[:, ::-1]): put(thing, stuff, (V, face, u[face]), sharp=80, sheet=True)


for m, (long, wide) in enumerate(((.31, .017), (.25, .014), (.19, .013))):                    # 싸우러 온 것이 아니라는 흰 천
    ribbon("envoy_staff", "sack", top + [.018 * np.cos(m * 2.1), .018 * np.sin(m * 2.1), .035], long, wide, m * 2.2, (.030 * np.cos(m * 2.1), .030 * np.sin(m * 2.1)))
for m, long in enumerate((.10, .135, .085)):                                                 # 줄에 꿴 이빨과 구슬
    a = 1.0 + m * 2.0; p = top + [.024 * np.cos(a), .024 * np.sin(a), .012]; e = p + [.012 * np.cos(a), .012 * np.sin(a), -long]
    put("envoy_staff", "leather", tube(np.stack([p, (p + e) / 2 + [.004, 0, 0], e]), .0011, 5, 1., (0, 1, 0)), sharp=80)
    s = np.linspace(0, 1, 10); put("envoy_staff", "bone", tube(e + np.stack([.006 * s ** 2, 0 * s, -.036 * s], -1), .0052 * (1 - s) ** .7 + .0006, 8, .8, (0, 1, 0)), worn=.4, sharp=80)
    put("envoy_staff", ("garnet", "silver", "bone")[m], turned([(.0004, -.006), (.0052, -.003), (.0060, 0), (.0052, .003), (.0004, .006)], 10, e + [0, 0, .010]), sharp=80)

# ── 도르그의 돌망치 ────────────────────────────────────────────────────
v, f, uv = stick(np.linspace(-.10, .30, 24), .0145 + .003 * bump(np.linspace(-.10, .30, 24), -.10, .05), 14, .8, None)
put("mason_maul", "wood", (v, f, uv), worn=.5, sharp=60)
s = np.linspace(-.075, .075, 9); v, f, uv = stick(s, .038 * (1 + .10 * np.abs(s / .075) ** 3), 8, .92); v = np.stack([v[:, 2], v[:, 1], v[:, 0] + .275], -1); v = v + fbm(v, 30.)[:, None] * .0012
put("mason_maul", "iron", (v, f, uv), rust=.35, worn=.6, sharp=30)

if all(os.path.exists(FOLK % w) for w in ("izrik", "pelka", "dorg", "bernhard")):
    # ── 이즈릭의 가슴: 뼈와 청동 조각을 세 줄로 꿴 목걸이. 가운데에 일곱 왕의 약속을 뜻하는 일곱 구슬 고리 ─────────
    m, J = load("izrik"); nk = J["neck"]; tall = nk[1] / 1.0
    V, F, k = [], [], 0
    for n in ("cloth__gown", "skin_head"): p, f, _ = m.mesh[n]; V.append(cape.back(p)); F.append(f + k); k += len(p)
    fur = f"{os.environ.get('DRESS', '/tmp/dress')}/izrik.json"      # 목걸이는 털 깃 위에 놓인다. art/castle/court_dress.py를 먼저 돌린다
    if os.path.exists(fur):
        import json
        for one in json.load(open(fur)):
            if one["what"] == "fur":
                c = one["t"].count(0.); q = np.array(one["p"]).reshape(-1, 3)[:c] + np.array(one["n"]).reshape(-1, 3)[:c] * .010; g = np.array(one["f"]).reshape(-1, 3); V.append(np.c_[q[:, 0], q[:, 2], -q[:, 1]]); F.append(g[(g < c).all(1)] + k); k += c
    chest = BVHTree.FromPolygons(np.concatenate(V).tolist(), [list(map(int, f)) for g in F for f in g])
    for row, (drop, half, bits) in enumerate(((.085, .082, 15), (.125, .096, 19), (.170, .108, 23))):
        pts = []
        for a in np.linspace(-1, 1, 81):
            x = half * np.sin(a * np.pi / 2) ** 1; y = nk[1] + .012 - (drop + .012) * (1 - np.abs(a) ** 2.4)
            h = chest.ray_cast(Vector((nk[0] + x, y, .6)), Vector((0, 0, -1)), 1.2)
            pts.append(np.array(h[0]) + [0, 0, .005 + .001 * row] if h[0] is not None else [nk[0] + x, y, nk[2] + .03])
        pts = np.array(pts)
        for _ in range(6): pts[1:-1] = pts[1:-1] * .5 + (pts[:-2] + pts[2:]) * .25
        put("envoy_beads", "leather", tube(pts, .0012, 5, 1., (0, 0, 1)), sharp=80)
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
        for b in range(bits):
            d = (b + .5) / bits * s[-1]; p = np.array([np.interp(d, s, pts[:, i]) for i in range(3)]); q = np.array([np.interp(d + .003, s, pts[:, i]) for i in range(3)]); along = norm(q - p); down = norm(np.array([0, -1., .12]))
            if b % 2 == row % 2: put("envoy_beads", "bone", tube(p + down * np.linspace(-.004, .020 + .004 * row, 7)[:, None], np.array([.0022, .0036, .0042, .0040, .0033, .0021, .0006]), 7, .55, (0, 0, 1)), worn=.4, sharp=80)
            else: put("envoy_beads", "brass" if b % 4 < 2 else "garnet", turned([(.0004, -.0042), (.0036, -.0026), (.0043, 0), (.0036, .0026), (.0004, .0042)], 9, p, along), worn=.4, sharp=80)
    c = pts[40] + [0, -.034, .003]; h = chest.ray_cast(Vector((c[0], c[1], .6)), Vector((0, 0, -1)), 1.2); c[2] = h[0][2] + .007 if h[0] is not None else c[2]
    a = np.linspace(0, TAU, 40); put("envoy_beads", "silver", tube(c + np.stack([np.sin(a) * .021, np.cos(a) * .021, 0 * a], -1), .0024, 8, 1., (0, 0, 1)), worn=.5, sharp=80)
    for b in range(7): put("envoy_beads", "silver" if b else "darkhorn", turned([(.0004, .0040), (.0032, .0028), (.0044, .0004), (.0036, -.0020)], 10, c + [np.sin(b * TAU / 7) * .021, np.cos(b * TAU / 7) * .021, .001], (0, 0, 1)), sharp=80)

    # ── 귀고리: 귀 끝에서 삼분의 일쯤 들어온 자리에 꿴 고리 ───────────────────────────────
    for who, rings, stuff in (("izrik", (.42, .55, .68), "silver"), ("pelka", (.45, .60), "brass"), ("dorg", (.5,), "iron")):
        m, J = load(who); _, V = tree(m, ("skin_head",)); mid = J["head"][0]
        for sg in (1, -1):
            if who == "dorg" and sg > 0: continue
            side = V[:, 0] * sg; ear = V[(side > np.percentile(side, 90))]; tip = ear[np.argmax(ear[:, 0] * sg)]; root = np.array([mid + sg * .082 * (J["head"][1] / J["head"][1]), 0, 0])
            for k in rings:
                x = root[0] + (tip[0] - root[0]) * k; near = V[np.abs(V[:, 0] - x) < .006]
                if len(near) < 3: continue
                low = near[np.argmin(near[:, 1])]; R = .0085 if who != "pelka" else .0100
                a = np.linspace(0, TAU, 25); put(who + "_rings", stuff, tube(low + [0, -.0035, 0] + np.stack([0 * a, np.cos(a) * R * .9 - R * .4, np.sin(a) * R * .75], -1), .0013, 6, 1., (1, 0, 0)), worn=.4, sharp=80)

    # ── 베른하르트: 갑옷 판과, 흰 겉옷에 검은 천으로 기운 문장(맹세의 고리와 곧게 선 칼) ─────────────────
    m, J = knight(FOLK % "bernhard", "bernhard_", "dark", 1.32)
    t, _ = tree(m, ("cloth__shirt",)); c = J["neck"] + np.array([0, -.285, 0])
    on = lambda x, y: (lambda h: h[0][2] if h[0] is not None else .12)(t.ray_cast(Vector((c[0] + x, c[1] + y, .6)), Vector((0, 0, -1)), 1.2))
    from scipy.ndimage import gaussian_filter, map_coordinates
    n = 90; gx, gy = np.linspace(-.105, .105, n), np.linspace(-.135, .135, n); Z = gaussian_filter(np.vectorize(on)(*np.meshgrid(gx, gy)), 2.2)
    deep = lambda x, y: map_coordinates(Z, [(y + .135) / .27 * (n - 1), (x + .105) / .21 * (n - 1)], order=1, mode="nearest") + .0030

    def patch(X, Y):                                                                     # 줄지은 점(k, m)을 옷의 겉면에 붙인 천 조각
        P = np.stack([c[0] + X, c[1] + Y, deep(X, Y)], -1); k, m_ = X.shape; i = np.arange(k * m_).reshape(k, m_); f = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
        V = P.reshape(-1, 3); q = V[f[0]]
        if np.cross(q[1] - q[0], q[2] - q[0])[2] < 0: f = f[:, ::-1]
        put("bernhard_badge", "black", (V, f, np.stack([X, Y], -1).reshape(-1, 2)[f] * 5), sharp=80, sheet=True)

    rr = np.linspace(.0615, .0785, 4)
    for lo, hi in ((.20, np.pi - .20), (np.pi + .20, TAU - .20)):                          # 칼이 고리를 가르고 지나간다
        t_ = np.linspace(lo, hi, 44); patch(np.sin(t_)[:, None] * rr, np.cos(t_)[:, None] * rr)
    bar = lambda ys, ws: patch(np.asarray(ws)[:, None] * np.linspace(-1, 1, 4), np.repeat(np.asarray(ys)[:, None], 4, 1))
    y = np.r_[np.linspace(-.118, -.055, 9), np.linspace(-.045, .058, 12)]; bar(y, np.clip((y + .1185) / .06, .02, 1) * .0080)
    x = np.linspace(-.040, .040, 14); w = .0052 + .0030 * (np.abs(x) / .040) ** 2; patch(np.repeat(x[:, None], 3, 1), .062 + w[:, None] * np.linspace(-1, 1, 3))
    bar(np.linspace(.064, .100, 6), np.full(6, .0052)); t_ = np.linspace(-np.pi / 2, np.pi / 2, 12); bar(.108 + .0108 * np.sin(t_), .0110 * np.cos(t_) + .0002)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
export(OUT)
