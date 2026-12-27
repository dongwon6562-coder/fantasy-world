"""칼과 방패, 고블린의 몽둥이와 식칼을 만든다.

/root/bv/bin/python art/guild/arms.py [출력.glb]   -> game/guild/models/arms.glb
손에 쥐는 자리가 원점이고 앞(+z)으로 뻗는다. 칼날의 날은 아래(-y)를 본다. 방패는 앞면이 +z다.
정점 색: R 가림, G 녹슨 정도, B 닳아서 반들거리는 정도.
재질 이름: iron 쇠, wood 나무, leather 가죽.
"""
import os
import sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shapes import THINGS, export, fbm, grid, plate, put, rng, spin, stick, wrap
from mathutils import Vector      # bpy를 부른 다음에야 찾을 수 있다
from mathutils.bvhtree import BVHTree

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/guild/models/arms.glb")

# 몽둥이: 옹이 진 나무뿌리에 못을 박았다
z = np.linspace(-.10, .43, 54); r = .0145 + .029 * np.clip((z - .10) / .28, 0, 1) ** 1.3; r *= 1 - .75 * np.clip((z - .39) / .04, 0, 1) ** 2.5; r[:3] *= (.6, .9, 1.)
def gnarl(P):
    q = P.reshape(-1, 3); k = np.clip((q[:, 2] - .04) / .2, 0, 1); c = np.stack([.016 * np.sin(q[:, 2] * 9 + .4) * k, .012 * np.sin(q[:, 2] * 13) * k, 0 * k], 1)
    d = q * [1, 1, 0]; o = 1 + (.20 * fbm(q, 16) + .07 * fbm(q * [3, 3, .6], 60)) * np.clip(k * 1.3, .15, 1)
    for a, y in ((.6, .24), (2.9, .31), (4.4, .37), (5.5, .20), (1.7, .39)): o += .55 * np.exp(-(((q[:, 2] - y) / .022) ** 2 + ((np.arctan2(q[:, 1], q[:, 0]) - a + np.pi) % (2 * np.pi) - np.pi) ** 2 / .16))
    return (d * o[:, None] + c + q * [0, 0, 1]).reshape(P.shape)
put("club", "wood", stick(z, r, 28, 1., gnarl, (5., 4.)), sharp=70)
put("club", "leather", wrap(-.055, .055, .0165, 7))
body = THINGS["club"][0]; tree = BVHTree.FromPolygons([Vector(a) for a in body[1]], [tuple(dict.fromkeys(f)) for f in body[2].tolist()])
for a, y in ((.1, .30), (1.2, .26), (2.2, .35), (3.3, .28), (4.0, .345), (5.0, .29), (5.9, .37), (.75, .385), (2.7, .395)):
    d = Vector((np.cos(a), np.sin(a), .12)).normalized(); hit = tree.ray_cast(Vector((0, 0, y)) + d * .2, -d)[0]
    q, f, u = stick([-.010, .012, .027, .034], [.0030, .0027, .0021, .0003], 6); put("club", "iron", (spin(q, d, hit), f, u), rust=.85, sharp=50)
# 트롤의 몽둥이: 뿌리째 뽑은 나무
z = np.linspace(-.42, 1.62, 90); r = .062 + .050 * np.clip((z - .1) / 1.2, 0, 1) ** 1.2 + .055 * np.exp(-((z - 1.42) / .17) ** 2); r *= 1 - .8 * np.clip((z - 1.50) / .12, 0, 1) ** 2; r[:3] *= (.75, .93, 1.)
def trunk(P):
    q = P.reshape(-1, 3); k = np.clip((q[:, 2] - .1) / .7, 0, 1); a = np.arctan2(q[:, 1], q[:, 0]); o = 1 + (.12 * fbm(q, 4) + .07 * fbm(q * [3, 3, .5], 14)) * np.clip(k + .35, 0, 1)
    for t, y, w in ((.5, .72, .05), (2.6, .95, .06), (4.3, .60, .05), (5.3, 1.18, .07), (1.6, 1.30, .06), (3.5, 1.40, .07), (.2, 1.46, .06), (4.9, 1.50, .06)): o += .62 * np.exp(-((q[:, 2] - y) / w) ** 2 - ((a - t + np.pi) % (2 * np.pi) - np.pi) ** 2 / .14)
    return (q * [1, 1, 0] * o[:, None] + np.stack([.045 * np.sin(q[:, 2] * 2.6) * k, .035 * np.sin(q[:, 2] * 3.7 + 1) * k, q[:, 2]], 1)).reshape(P.shape)
put("log", "wood", stick(z, r, 40, 1., trunk, (1.6, 1.3)), sharp=70)
for a, y, long, w in ((.5, .72, .16, .022), (2.6, .95, .22, .026), (5.3, 1.18, .19, .028), (1.6, 1.30, .26, .030), (3.5, 1.40, .24, .032), (.2, 1.46, .28, .030), (4.9, 1.50, .23, .028), (2.4, 1.52, .20, .026)):
    t = np.linspace(0, 1, 9); v, f, u = stick(long * t, w * (1 - t) ** .8 + .004, 9, 1., None, (4., 3.)); v[:, 0] += .05 * (v[:, 2] / long) ** 2 * np.sin(y * 9); d = np.array([np.cos(a), np.sin(a), .55]); put("log", "wood", (spin(v, d / np.linalg.norm(d), (np.cos(a) * .10, np.sin(a) * .10, y - .02)), f, u), sharp=70)
# 식칼: 이가 빠지고 녹슨 넓적한 날
z = np.linspace(.055, .345, 60); t = (z - z[0]) / (z[-1] - z[0]); edge = -.030 - .034 * t ** .7; edge += .016 * np.clip((t - .93) / .07, 0, 1) ** 2
for c, w, h in ((.21, .018, .010), (.38, .010, .006), (.55, .026, .013), (.72, .009, .007), (.86, .014, .008)): edge += h * np.maximum(0, 1 - np.abs(t - c) / w)
back = .017 + .004 * np.sin(t * 9) - .014 * np.clip((t - .80) / .2, 0, 1) ** 1.6
v, f, uv = plate(np.c_[z, back, edge, np.full(60, .0026)], lambda t: np.where(t < .62, 1, 1 - (t - .62) / .38 * .94)); v[:, 0] += .0014 * fbm(v, 9) + .006 * np.sin(v[:, 2] * 7)
put("cleaver", "iron", (v, f, uv), rust=.72, sharp=35)
put("cleaver", "wood", stick(np.linspace(-.075, .062, 14), [.010, .0155, .0165, .0160, .0150, .0142, .0138, .0138, .0142, .0150, .0155, .0155, .0150, .0120], 16, .8, None, (7., 5.)))
put("cleaver", "leather", wrap(-.040, .040, .0162, 6, .84))
# 칼: 곧은 양날. 가운데에 홈이 있다
z = np.r_[np.linspace(.052, .72, 40), np.linspace(.735, .815, 12)]; half = .0235 - .0055 * np.clip((z - .05) / .67, 0, 1); half *= np.sqrt(np.clip(1 - ((z - .70) / .1165).clip(0) ** 1.7, .0004, 1))
v, f, uv = plate(np.c_[z, half, -half, .0032 - .0012 * (z - .05) / .76], lambda t: np.minimum(1, (1 - np.abs(2 * t - 1)) * 1.55 + .03) - .42 * np.exp(-((t - .5) / .11) ** 4), 17)
fade = np.clip((v[:, 2] - .50) / .1, 0, 1); y = np.abs(v[:, 1]); wide = np.interp(v[:, 2], z, half); v[:, 0] = np.sign(v[:, 0]) * np.maximum(np.abs(v[:, 0]), fade * np.interp(v[:, 2], z, .0032 - .0012 * (z - .05) / .76) * np.clip(1.25 - y / np.maximum(wide, 1e-4), .03, 1))
put("sword", "iron", (v, f, uv), rust=.06, worn=.8, sharp=28)
q, f, u = stick([-.088, -.080, -.045, 0, .045, .080, .088], [.004, .0085, .0068, .0085, .0068, .0085, .004], 14); q = spin(q, (0, 1, 0), (0, 0, .050)); q[:, 2] += 5.5 * (np.abs(q[:, 1]) ** 2) * 1.2; put("sword", "iron", (q, f, u), rust=.16, worn=.5)
put("sword", "leather", wrap(-.052, .046, .0135, 11, .82))
a = np.linspace(0, np.pi, 13); q, f, u = stick(-.071 - .021 * np.cos(a), .003 + .018 * np.sin(a), 20, .66); put("sword", "iron", (q, f, u), rust=.14, worn=.6)
# 방패: 널빤지 여섯 장, 쇠테와 가운데 쇠 혹
R = .285; dome = lambda x, y: -.055 * (x * x + y * y) / R ** 2
edges = np.linspace(-R, R, 7)
for i in range(6):
    x = np.linspace(edges[i] + .0009, edges[i + 1] - .0009, 7); tone = rng.uniform(-.0025, .0025); rows_f, rows_b = [], []
    for s in np.linspace(-1, 1, 25):
        yy = s * np.sqrt(np.maximum(R ** 2 - x ** 2, 1e-6)); lip = .0022 * np.maximum(0, 1 - np.minimum(x - x[0], x[-1] - x) / .004)
        rows_f.append(np.c_[x, yy, dome(x, yy) + .008 + tone * .4 - lip]); rows_b.append(np.c_[x, yy, dome(x, yy) - .004 + tone * .3 + lip])
    P = np.concatenate([np.array(rows_f), np.array(rows_b)[:, ::-1]], 1); n = P.shape[1]; U = np.concatenate([P[..., 0], P[:, :1, 0]], 1) * 3.2 + i * .37, np.concatenate([P[..., 1], P[:, :1, 1]], 1) * 3.2 + i * .61
    v, f, uv = grid(P, np.stack(U, -1), True); v[:, 2] += .0010 * fbm(v * [4, 1, 1], 14); put("shield", "wood", (v, f[:, ::-1], uv[:, ::-1]), worn=.15, sharp=45)
a = np.linspace(0, 2 * np.pi, 73); prof = np.array([(R - .016, .0105), (R - .004, .0115), (R + .005, .006), (R + .0055, -.004), (R - .003, -.0085), (R - .013, -.0065)])
P = np.array([[(np.cos(b) * p, np.sin(b) * p, dome(p, 0) + h + .0011 * np.sin(b * 11 + 1) * np.sin(b * 5)) for p, h in prof] for b in a]); U = np.stack([np.repeat((a * R * 6)[:, None], 7, 1), np.repeat(np.linspace(0, .3, 7)[None], 73, 0)], -1)
v, f, uv = grid(P, U, True); put("shield", "iron", (v, f, uv), rust=.30, worn=.4, sharp=40)
s = np.linspace(0, 1, 14); prof = [(.078 - .010 * k / 3, .0045 + .0015 * k) for k in range(4)] + [(.062 * np.cos(q), .008 + .046 * np.sin(q)) for q in np.linspace(.10, np.pi / 2 - .02, 11)]
b = np.linspace(0, 2 * np.pi, 33)[:-1]; P = np.array([[(np.cos(q) * p, np.sin(q) * p, h + .006) for q in b] for p, h in prof]); U = np.stack([np.repeat(np.linspace(0, 2, 33)[None], len(prof), 0), np.repeat(np.linspace(0, .7, len(prof))[:, None], 33, 1)], -1)
put("shield", "iron", grid(P, U, True), rust=.22, worn=.6, sharp=40)
for ring, many, up in ((.071, 6, .013), (R - .008, 14, .0115)):
    for k in range(many):
        q = (k + .5) * 2 * np.pi / many; m = np.linspace(0, np.pi / 2, 5); v, f, u = stick(.0045 * np.sin(m) * .8, .0055 * np.cos(m) + .0002, 8); v += [np.cos(q) * ring, np.sin(q) * ring, dome(ring, 0) + up]; put("shield", "iron", (v, f, u), rust=.35, worn=.6)
for y in (-.15, .15):   # 뒤에서 널을 잡아 주는 나무 살
    w = np.sqrt(R ** 2 - y ** 2) - .02; x = np.linspace(-w, w, 21); sec = np.array([(-.016, 0), (-.013, -.010), (.013, -.010), (.016, 0)]); P = np.array([[(p, y + c, dome(p, y) - .0055 + h) for c, h in sec] for p in x]); U = np.stack([np.repeat((np.linspace(0, .15, 5))[None], 21, 0), np.repeat(x[:, None] * 3, 5, 1)], -1); v, f, uv = grid(P, U, True); put("shield", "wood", (v, f, uv), sharp=40)
z = np.linspace(-.125, .125, 41)   # 가죽을 감은 손잡이. 양 끝이 널까지 휘어 붙는다
def bow(P): P[..., 0] *= 1 + .9 * np.clip((np.abs(P[..., 2]) - .085) / .04, 0, 1); return P
v, f, uv = stick(z, .0128 + .001 * np.cos(z * 60), 16, .86, bow, (8., 8.)); v = v[:, [0, 2, 1]] * [1, 1, -1]; v[:, 2] += -.046 + .042 * np.clip((np.abs(v[:, 1]) - .075) / .05, 0, 1) ** 1.6; put("shield", "leather", (v, f, uv), sharp=60)
for y in (-.112, .112):   # 손잡이를 널에 박은 쇠판
    x = np.linspace(-.026, .026, 9); sec = np.array([(-.016, .002), (-.012, -.018), (.012, -.018), (.016, .002)]); P = np.array([[(p, y + c, -.006 + h * np.sqrt(max(1 - (p / .027) ** 4, .02))) for c, h in sec] for p in x]); U = np.stack([np.repeat(np.linspace(0, .2, 5)[None], 9, 0), np.repeat(x[:, None] * 4, 5, 1)], -1); put("shield", "iron", grid(P, U, True), rust=.3, worn=.4, sharp=35)

# 허수아비: 칼을 익히는 데 쓴다. 서 있는 기둥(post)과 흔들리는 몸(dummy). z가 위쪽이고 앞은 -y다
rng = np.random.default_rng(31)
def rough(k, s): return lambda P: (P.reshape(-1, 3) * np.c_[1 + k * fbm(P.reshape(-1, 3), s), 1 + k * fbm(P.reshape(-1, 3) + 5, s), np.ones(P.shape[0] * P.shape[1])]).reshape(P.shape)
put("post", "wood", stick(np.linspace(-.25, .62, 22), np.r_[np.full(20, .062), .058, .048], 14, 1., rough(.10, 6), (2., 1.6)), sharp=60)
for a in (.5, 2.6, 4.7):          # 기둥을 받치는 버팀목
    d = np.array([-np.cos(a) * .52, -np.sin(a) * .52, .62]); d /= np.linalg.norm(d); v, f, u = stick(np.linspace(0, .62, 9), np.full(9, .030), 9, .8, rough(.12, 9), (3., 2.)); put("post", "wood", (spin(v, d, (np.cos(a) * .42, np.sin(a) * .42, -.03)), f, u), sharp=60)
put("dummy", "wood", stick(np.linspace(.10, 1.78, 30), np.full(30, .044), 12, 1., rough(.10, 6), (2., 1.6)), sharp=60)
v, f, u = stick(np.linspace(-.52, .52, 24), np.r_[.026, np.full(22, .034), .026], 11, 1., rough(.14, 7), (3., 2.)); put("dummy", "wood", (spin(v, (1, 0, 0), (0, 0, 1.36)), f, u), sharp=60)
def stuffed(P):      # 짚을 채워 울퉁불퉁하고 끈으로 묶은 데가 잘록하다
    q = P.reshape(-1, 3); o = 1 + .16 * fbm(q, 4.5) + .05 * fbm(q, 17); a = np.arctan2(q[:, 1], q[:, 0])
    for h, w in ((.80, .020), (1.12, .014), (1.43, .018)):
        near = np.exp(-((q[:, 2] - h - .012 * np.sin(a * 2)) / w) ** 2); far = np.exp(-((q[:, 2] - h) / .07) ** 2); o *= 1 - .08 * near - .035 * np.abs(np.sin(a * 9 + h * 7)) * far
    return (q * np.c_[o, o, np.ones(len(q))]).reshape(P.shape)
z = np.linspace(.66, 1.52, 74); t = (z - .66) / .86; r = .168 * np.clip(1 - np.abs(2 * t - 1) ** 7, 0, 1) ** .5 * (.80 + .30 * t ** 1.4) + .028      # 어깨가 넓고 허리가 가늘다
put("dummy", "sack", stick(z, r, 44, .74, stuffed, (3.2, 3.0)), sharp=75)
for side in (-1, 1):              # 팔: 막대에 감아 묶은 자루
    a = np.linspace(0, .33, 30); t = a / .33; w = .070 * np.clip(1 - np.abs(2 * t - 1) ** 6, 0, 1) ** .5 * (1.12 - .30 * t) * (1 - .22 * np.exp(-((t - .90) / .05) ** 2)) + .016
    v, f, u = stick(a, w, 22, .92, lambda P: (P.reshape(-1, 3) * np.c_[np.repeat(1 + .16 * fbm(P.reshape(-1, 3) + side, 9)[:, None], 2, 1), np.ones(P.size // 3)]).reshape(P.shape), (3.2, 3.0)); put("dummy", "sack", (spin(v, (side, 0, -.03), (side * .13, 0, 1.37)), f, u), sharp=75)
def face(P):
    q = P.reshape(-1, 3); o = 1 + .12 * fbm(q, 8) + .04 * fbm(q, 24); o *= 1 - .20 * np.exp(-((q[:, 2] - 1.575) / .020) ** 2); return (q * np.c_[o, o, np.ones(len(q))]).reshape(P.shape)
z = np.linspace(1.52, 1.86, 44); t = (z - 1.53) / .32; r = np.where(z < 1.575, .062, .118 * np.sqrt(np.clip(1 - np.abs(2 * np.clip((z - 1.57) / .28, 0, 1) - 1) ** 2.4, .02, 1)) + .012)
put("dummy", "sack", stick(z, r, 34, .94, face, (3.2, 3.0)), sharp=75)
for h, w in ((.80, .149), (1.12, .165), (1.43, .176), (1.575, .066)):      # 묶은 밧줄 두 바퀴
    for k in (-.5, .5):
        b = np.linspace(0, 2 * np.pi, 61); o = np.linspace(0, 2 * np.pi, 8)[:-1]; P = np.array([[((w + .0085 * np.cos(e)) * np.cos(c) * 1.03, (w + .0085 * np.cos(e)) * np.sin(c) * (.765 if h < 1.5 else .97), h + .012 * np.sin(c * 2) + k * .017 + .0085 * np.sin(e)) for e in o] for c in b]); U = np.stack([np.repeat((b * w * 9)[:, None], 8, 1), np.repeat(np.linspace(0, .35, 8)[None], 61, 0)], -1); put("dummy", "rope", grid(P, U, True), sharp=70)
for at, d, many, long in (((-.53, 0, 1.36), (-1, 0, -.25), 46, .20), ((.53, 0, 1.36), (1, 0, -.25), 46, .20), ((0, 0, .70), (0, 0, -1), 90, .24), ((0, 0, 1.86), (0, 0, 1), 26, .12), ((0, -.02, 1.52), (0, -1, -.3), 18, .10)):      # 삐져나온 짚
    for k in range(many):
        e = np.array(d) + rng.normal(0, .34, 3); e /= np.linalg.norm(e); l = long * rng.uniform(.55, 1.2); wide = .10 if many == 90 else .022
        v, f, u = stick(np.linspace(0, l, 5), [.0032, .0030, .0026, .0020, .0006], 3); v[:, 0] += rng.uniform(-.25, .25) * v[:, 2] ** 2 * 4; put("dummy", "straw", (spin(v, e, np.array(at) + rng.normal(0, 1, 3) * [.012 if abs(d[0]) else wide, wide * .8, wide if abs(d[0]) else .012]), f, u), sharp=80)

export(sys.argv[1] if len(sys.argv) > 1 else OUT)
