"""갈대등의 살갗을 칠하고 등의 진흙, 이끼, 갈대, 부들, 개구리밥, 혀, 눈을 단다.  bv python toad_build.py <작업 폴더> <출력.glb>"""
import os
import subprocess
import sys

import numpy as np
from scipy.spatial import cKDTree

B, OUT = sys.argv[1:3]
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv[1:] = [B]
from kit import C, Kit, mix, noise, norm, shade, step                              # noqa: E402
from toad_body import EYE, EYE_R, HEAD_END, J, LIP, LOOK, P, SCARS, TAIL, trunk                   # noqa: E402

d = np.load(f"{B}/toad_mesh.npz")
K = Kit(J, {"head": HEAD_END, "tail_4": (0, *TAIL[5])},
        {"root": .26, "spine_1": .30, "spine_2": .32, "chest": .30, "neck_1": .26, "neck_2": .24, "head": .24, "thigh": .13, "shin": .10, "arm": .10, "forearm": .08, "hock": .06, "wrist": .055, "foot": .05, "paw": .05, "ftoe": .04, "htoe": .04, "*": .04}, 11)
rng = K.rng
jaw = lambda q: step(.006, -.006, q[:, 1] - LIP(q[:, 0], q[:, 2])) * step(.40, .56, q[:, 2]) * step(.20, .34, q[:, 1])
bv, bf, bn, bm, hv, hf, hn, hm = [d[k] for k in ("body/v", "body/f", "body/n", "body/m", "head/v", "head/f", "head/n", "head/m")]
A, N, M = np.concatenate([bv, hv]), np.concatenate([bn, hn]), np.concatenate([bm, hm])
O = shade(A, N)
W = K.weights(A, None, lambda q: np.zeros(len(q), bool), lambda q, s: np.zeros(len(q)), jaw, 0, lambda q: step(.36, .50, q[:, 2]) * step(.24, .36, q[:, 1]))
# 접힌 뒷다리에 닿아 있는 배는 다리를 따라가지 않는다. 뛸 때 살가죽이 늘어나 걸리지 않게 몸통의 뼈로 돌린다
near = step(.075, .015, trunk(A))
for k, n in enumerate(K.names):
    if n.split("_")[0] in ("shin", "hock", "foot", "htoe", "thigh"):
        lost = W[:, k] * near * (.55 if n.startswith("thigh") else 1); W[:, k] -= lost
        back = np.clip((A[:, 2] + .52) / .42, 0, 1); W[:, K.id["root"]] += lost * (1 - back); W[:, K.id["spine_2"]] += lost * back
W = np.concatenate([K.spread(bv, bf, W[:len(bv)], 12), W[len(bv):]])
TREE = cKDTree(A)

OLIVE, PEAT, OCHRE, PALE, MOSS, MUD = C(.028, .029, .014), C(.007, .007, .005), C(.085, .046, .017), C(.125, .100, .062), C(.040, .062, .012), C(.050, .036, .022)


def mound(q, n):
    """진흙과 이끼가 쌓인 정도: 등의 위쪽"""
    w = noise(q, 8) * .5 + noise(q, 21) * .5
    return step(.42, .85, n[:, 1] + .20 * w) * step(.60, .70, q[:, 1] + .035 * w) * step(.36, .22, q[:, 2]) * step(-.66, -.48, q[:, 2])


def paint(q, n, m):
    """RGB와 젖은 정도"""
    w = noise(q, 6) * .5 + noise(q, 17) * .5
    c = mix(np.tile(OLIVE, (len(q), 1)), PEAT, step(-.35, .45, w))                                  # 얼룩무늬
    c = mix(c, OCHRE, step(.30, 1.0, noise(q + 3.1, 9)) * .45)
    c = mix(c, OCHRE * 1.25, m * .60)                                                             # 사마귀의 꼭대기는 밝다
    under = step(.25, -.45, n[:, 1] + .10 * w) * step(.52, .36, q[:, 1])
    c = mix(c, PALE * (.85 + .25 * noise(q, 30))[:, None], under * .80)
    c = mix(c, PEAT * 1.5, under * step(.35, .9, noise(q, 26)) * .55)                              # 배의 잔 얼룩
    band = step(.35, .85, np.sin(q[:, 2] * 22 + q[:, 0] * 14 + w)) * (np.abs(q[:, 0]) > .44)       # 다리의 띠
    c = mix(c, PEAT, band * .55 * (1 - under))
    mud = step(.16, .03, q[:, 1] + .03 * w)
    c = mix(c, MUD, mud * .7)
    top = mound(q, n)
    c = mix(c, mix(np.tile(MUD * .8, (len(q), 1)), MOSS, .5 + .4 * noise(q, 12)), top * .92)
    wet = (.62 - .30 * m + .10 * w) * (1 - top * .8)
    return np.clip(c * (1 + .10 * noise(q, 70)[:, None]), .003, .9), np.clip(wet, .03, .85)


flat = lambda q, n: np.stack([np.where(np.abs(n[:, 0]) > .6, q[:, 2], q[:, 0]), np.where(np.abs(n[:, 0]) > .6, q[:, 1], q[:, 2])], -1) * 2.6
c, wet = paint(bv, bn, bm)
K.solid("skin", bv, bf, bn, np.c_[c * O[:len(bv), None], wet], W[:len(bv)], flat(bv, bn))
c, wet = paint(hv, hn, hm)
near = np.linalg.norm(np.c_[np.abs(hv[:, 0]), hv[:, 1:]] - EYE, axis=1)
c = mix(c, C(.060, .018, .010), np.exp(-(near / .066) ** 6) * .75)                         # 눈꺼풀의 밝은 테
c = mix(c, PEAT, np.exp(-((hv[:, 1] - .60 + (hv[:, 2] - .6) * .1) / .035) ** 2) * step(.52, .40, hv[:, 2]) * .5)
off = hv[:, 1] - LIP(hv[:, 0], hv[:, 2])
c = mix(c, PALE * .8, step(-.005, -.045, off) * step(.38, .50, hv[:, 2]) * .5)
c = mix(c, C(.030, .020, .014), np.exp(-(off / .010) ** 2) * step(.42, .47, hv[:, 2]) * .9)
for y0, z0, y1, z1, x0 in SCARS:                                                               # 아물지 않은 흉터
    k = np.clip(((hv[:, 2] - z0) * (z1 - z0) + (hv[:, 1] - y0) * (y1 - y0)) / ((z1 - z0) ** 2 + (y1 - y0) ** 2), 0, 1)
    gash = np.exp(-(np.hypot(hv[:, 2] - z0 - k * (z1 - z0), hv[:, 1] - y0 - k * (y1 - y0)) / .0105) ** 2) * (.55 + .45 * noise(hv, 40)).clip(.15, 1) * (np.sign(x0) * hv[:, 0] > abs(x0))
    c = mix(c, C(.085, .026, .020), gash * .80)
inside = (np.abs(off) < .060) & (hv[:, 2] > .42) & (np.linalg.norm(np.c_[hv[:, 0] / .338, (hv[:, 1] - .518) / .068, (hv[:, 2] - .63) / .340], axis=1) < 1.0) & (hn[:, 1] * np.sign(off) < .35)
c[inside] = (C(.150, .030, .026) * (.05 + .90 * step(.46, .82, hv[:, 2]))[:, None])[inside]
pit = step(.022, .012, np.linalg.norm((np.c_[np.abs(hv[:, 0]), hv[:, 1:]] - [.070, .640, .935]), axis=1))
c = mix(c, C(.006, .005, .004), pit)
wet = np.where(inside, .75, wet * (1 - pit))
K.solid("skin", hv, hf, hn, np.c_[c * O[len(bv):, None], wet], W[len(bv):], flat(hv, hn))


def grid(m, n):
    i = np.arange(m * n).reshape(m, n)
    return np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])


def tube(name, line, r, color, w, n=7, wet=0.):
    line = np.asarray(line, float); m = len(line); r = np.broadcast_to(np.asarray(r, float), m)
    along = norm(np.gradient(line, axis=0)); side = norm(np.cross(along, [.03, .2, 1.])); up = np.cross(along, side); k = np.linspace(0, 2 * np.pi, n)
    nn = side[:, None] * np.cos(k)[None, :, None] + up[:, None] * np.sin(k)[None, :, None]
    v = line[:, None] + nn * r[:, None, None]
    c = np.repeat(np.broadcast_to(np.asarray(color, float), (m, 3)), n, 0)
    K.solid(name, v.reshape(-1, 3), grid(m, n), nn.reshape(-1, 3), np.c_[c, np.full(m * n, wet)], np.repeat(np.asarray(w)[None], m * n, 0), np.stack([np.tile(k / 6.28, m), np.repeat(np.linspace(0, 1, m), n)], -1))


# ---------- 등의 갈대와 풀. 색의 A는 바람에 흔들리는 정도(끝으로 갈수록 크다) ----------
def blade(p, way, tall, wide, bend, col, w, seg=6):
    way = norm(C(*way)); side = norm(np.cross(way, rng.normal(0, 1, 3))); lean = norm(np.cross(side, way))
    t = np.linspace(0, 1, seg + 1)
    line = p + way * (t * tall)[:, None] + lean * (t ** 2 * bend * tall)[:, None] - C(0, 1, 0) * (t ** 3 * abs(bend) * tall * .45)[:, None]
    half = side * (wide * (1 - t ** 1.7) * np.interp(t, [0, .2], [.6, 1]))[:, None]
    fold = lean * (wide * .30)
    v = np.stack([line - half, line - fold * (1 - t)[:, None], line + half], 1).reshape(-1, 3)
    nn = np.repeat(norm(lean + way * .2)[None], len(v), 0)
    cc = mix(np.tile(C(*col) * .55, (seg + 1, 1)), C(*col) * 1.15, t)
    K.solid("reed", v, grid(seg + 1, 3), nn, np.c_[np.repeat(cc, 3, 0) * rng.uniform(.8, 1.2), np.repeat(t ** 1.5, 3)], np.repeat(w[None], len(v), 0), np.stack([np.tile([0, .5, 1], seg + 1), np.repeat(t, 3)], -1))


top = mound(bv, bn)
seat = np.flatnonzero(top > .55)
GREEN, STRAW, SEDGE = C(.085, .115, .030), C(.240, .185, .085), C(.050, .080, .018)
clumps = seat[rng.permutation(len(seat))][:15]
for j, i in enumerate(clumps):                       # 갈대 다발
    base, w = bv[i], W[i]
    for _ in range(rng.integers(7, 13)):
        p = base + C(rng.normal(0, .028), -.012, rng.normal(0, .028))
        way = C(rng.normal(0, .16) + base[0] * .35, 1, rng.normal(0, .16))
        blade(p, way, rng.uniform(.24, .56) * (1.15 if j < 6 else .75), rng.uniform(.0060, .0105), rng.uniform(.10, .55) * rng.choice([-1, 1]), mix(GREEN[None], STRAW, np.array([rng.uniform(0, 1) ** 1.6]))[0], w, 7)
    if j < 7:                                         # 부들
        for _ in range(rng.integers(1, 3)):
            way = norm(C(rng.normal(0, .10) + base[0] * .25, 1, rng.normal(0, .10))); tall = rng.uniform(.46, .68)
            t = np.linspace(0, 1, 6)[:, None]
            line = base + way * t * tall + C(rng.normal(0, .05), 0, rng.normal(0, .05)) * t ** 2
            tube("reed", line, np.linspace(.0052, .0030, 6), C(.130, .130, .045), w, 6, .55)
            e, u = line[-1], norm(line[-1] - line[-2])
            tube("reed", [e - u * .100, e - u * .094, e - u * .05, e - u * .004, e], [.003, .0145, .0165, .0145, .003], C(.075, .036, .016), w, 8, .85)
            tube("reed", [e, e + u * .055], [.0030, .0010], STRAW, w, 5, .95)
for i in seat[rng.permutation(len(seat))][:330]:      # 짧은 사초
    blade(bv[i] - C(0, .006, 0), bn[i] + C(rng.normal(0, .35), .7, rng.normal(0, .35)), rng.uniform(.035, .115), rng.uniform(.004, .008), rng.uniform(.2, .8), mix(SEDGE[None], STRAW * .8, np.array([rng.uniform(0, .5)]))[0], W[i], 4)
for i in rng.choice(np.flatnonzero((bn[:, 1] > .25) & (bv[:, 1] > .30)), 260):       # 몸에 붙은 개구리밥
    n = norm(bn[i] + rng.normal(0, .10, 3)); a = norm(np.cross(n, rng.normal(0, 1, 3))); b = np.cross(n, a); r = rng.uniform(.0055, .0105); k = np.linspace(0, 2 * np.pi, 8)[:-1]
    v = np.r_[[bv[i] + n * .0075], bv[i] + n * .0055 + (a * np.cos(k)[:, None] + b * np.sin(k)[:, None]) * r]
    K.solid("weed", v, np.array([[0, 1 + q, 1 + (q + 1) % 7] for q in range(7)]), np.repeat(n[None], 8, 0), np.c_[np.tile(C(.105, .165, .030) * rng.uniform(.6, 1.2), (8, 1)), np.full(8, .5)], np.repeat(W[i][None], 8, 0), np.zeros((8, 2)))
# 등에 걸린 물풀 줄기
for _ in range(15):
    i = rng.choice(np.flatnonzero((bn[:, 1] > .05) & (bv[:, 1] > .42) & (np.abs(bv[:, 0]) > .20) & (np.abs(bv[:, 2]) < .5)))
    p, line, ws = bv[i].copy(), [], W[i]
    for _ in range(14):
        k = TREE.query(p)[1]; line.append(A[k] + N[k] * .006)
        g = C(np.sign(A[k][0]) * .30, -1, rng.normal(0, .3)); g = norm(g - N[k] * (g @ N[k])); p = A[k] + g * .028
        if A[k][1] < .20: break
    if len(line) > 5:
        line = np.array(line)
        for _ in range(3): line[1:-1] = line[1:-1] * .5 + (line[:-2] + line[2:]) * .25
        tube("weed", line, np.linspace(.0065, .0025, len(line)), C(.040, .062, .014), W[TREE.query(line[len(line) // 2])[1]], 5, .7)

# ---------- 혀: 게임에서 늘어나므로 따로 둔다. z로 1만큼 뻗은 모양 ----------
m, n = 34, 19
t = np.r_[np.linspace(0, .92, 12), 1 - .08 * np.cos(np.linspace(0, np.pi / 2, 23)[1:])]; k = np.linspace(0, 2 * np.pi, n)
tip = np.sqrt(np.clip(1 - (np.clip(t - .965, 0, 1) / .0352) ** 2, .0004, 1)); wide = np.interp(t, [0, .10, .80, .92, .965, 1], [.060, .046, .034, .036, .066, .066]) * tip; thick = np.interp(t, [0, .80, .92, .965, 1], [.030, .022, .024, .040, .040]) * tip
v = np.stack([np.cos(k)[None] * wide[:, None], np.sin(k)[None] * thick[:, None], np.repeat(t[:, None], n, 1)], -1).reshape(-1, 3)
nn = norm(np.stack([np.cos(k)[None] / wide[:, None], np.sin(k)[None] / thick[:, None], np.repeat(-np.gradient(np.log(tip), t)[:, None], n, 1)], -1).reshape(-1, 3))
K.solid("tongue", v, grid(m, n), nn, np.c_[np.repeat(mix(np.tile(C(.085, .017, .016), (m, 1)), C(.110, .024, .022), step(.75, .95, t)), n, 0), np.full(m * n, .8)], K.one(m * n, "root"), np.stack([np.tile(k / 6.28, m), np.repeat(t * 3, n)], -1))
# ---------- 이빨: 안으로 굽은 가는 송곳니가 두 줄. 아래의 것은 턱을 따라 움직인다 ----------
HEAD, JAW = np.eye(len(K.names))[K.id["head"]], np.eye(len(K.names))[K.id["jaw"]]
rim = lambda a, k: C(np.sin(a) * .355 * k, 0, .545 + np.cos(a) * .400 * k)
def fang(at, way, tall, wide, w):
    t = np.linspace(0, 1, 7); way = norm(way); back = norm(C(-at[0], 0, .45 - at[2]))
    line = at + way * (t * tall)[:, None] + back * (t ** 2 * tall * .38)[:, None]
    col = mix(np.tile(C(.120, .070, .034), (7, 1)), C(.420, .350, .220), step(.0, .55, t)) * rng.uniform(.65, 1.05)
    tube("fang", line, wide * (1 - t ** 1.6 * .96), col, w, 8, .6)
for row, (k, many) in enumerate(((.985, 30), (.86, 22))):
    for a in np.linspace(-1.50, 1.50, many):
        for up, w in ((1, HEAD), (-1, JAW)):
            if rng.random() < .10: continue                                   # 빠진 자리
            b = a + rng.normal(0, .022) + (.05 if up < 0 else 0); at = rim(b, k); y = LIP(at[0], at[2])
            big = 1 + 1.15 * np.exp(-((abs(b) - (.42 if up > 0 else .27)) / .09) ** 2)      # 큰 송곳니
            at[1] = y + up * (.026 + .012 * step(.6, .9, at[2]))
            fang(at, C(rng.normal(0, .14), -up, rng.normal(.10, .12)), rng.uniform(.040, .064) * big * (.8 if row else 1), .0085 * big ** .5, w)
# 입술 사이에 늘어진 침
for a in (-.95, -.52, -.12, .30, .74, 1.10):
    at = rim(a, 1.0); y = LIP(at[0], at[2]); tall = rng.uniform(.05, .15)
    tube("drool", [at + C(0, y + .02, .004), at + C(.002, y - tall * .5, .010), at + C(0, y - tall, .008), at + C(0, y - tall - .012, .008)], [.0045, .0016, .0034, .0010], C(.30, .30, .22), HEAD, 6, .95)

# ---------- 등에 박힌 것: 삼킨 사람들의 녹슨 칼과 부러진 창, 뼈 ----------
own = lambda p: W[TREE.query(p)[1]]
IRON, WOOD, BONE = C(.075, .038, .022), C(.075, .055, .038), C(.300, .255, .170)
def blade_in(p, way, tall):
    way = norm(C(*way)); s = norm(np.cross(way, [.3, .1, 1])); f = np.cross(s, way); w = own(p)
    t = np.array([-.05, .55, .62]) * tall
    v = np.concatenate([[p + way * u + s * .020 * a + f * .005 * b for a, b in ((-1, 0), (0, 1), (1, 0), (0, -1), (-1, 0))] for u in t[:2]])
    nn = np.tile(np.stack([norm(-s + f), f, norm(s - f), -f, norm(-s - f)]), (2, 1))
    K.solid("iron", v, grid(2, 5), nn, np.c_[np.tile(IRON, (10, 1)) * rng.uniform(.7, 1.3, (10, 1)), np.full(10, .25)], np.repeat(w[None], 10, 0), v[:, :2] * 4)
    a = p + way * .56 * tall
    tube("iron", [a - s * .075, a, a + s * .075], [.010, .012, .010], IRON * .8, w, 7, .25)
    tube("iron", [a, a + way * .13], [.011, .010], WOOD * .7, w, 7, .2); tube("iron", [a + way * .125, a + way * .150], [.018, .014], IRON, w, 7, .25)
for x0, z0, way, tall in ((.23, -.05, (.55, 1, .25), .42), (-.20, -.38, (-.45, 1, -.5), .38), (-.30, .10, (-.9, .9, .3), .34)):
    i = np.argmin(np.hypot(bv[:, 0] - x0, bv[:, 2] - z0) - bv[:, 1] * .3); blade_in(bv[i], way, tall)
for x0, z0, way in ((.12, -.45, (.3, 1, -.7)), (-.10, .08, (-.2, 1, .1))):
    i = np.argmin(np.hypot(bv[:, 0] - x0, bv[:, 2] - z0) - bv[:, 1] * .3); p = bv[i]; way = norm(C(*way))
    tube("iron", [p - way * .03, p + way * .25, p + way * .50], [.012, .012, .011], WOOD, own(p), 7, .1)
    for _ in range(4): tube("iron", [p + way * .49, p + way * rng.uniform(.52, .60) + rng.normal(0, .008, 3)], [.006, .001], WOOD * 1.6, own(p), 5, .1)
for _ in range(16):                                    # 등의 진흙에 묻힌 뼈
    i = seat[rng.integers(len(seat))]; p = bv[i]; a = norm(C(rng.normal(), .35 + rng.random(), rng.normal())); L = rng.uniform(.05, .13)
    tube("fang", [p - a * .02, p + a * L * .5 + rng.normal(0, .006, 3), p + a * L, p + a * (L + .012)], [.010, .0075, .012, .005], BONE * rng.uniform(.5, .9), W[i], 7, .2)
K.eye(EYE, EYE_R, LOOK)
os.makedirs(f"{B}/toad", exist_ok=True)
K.save(f"{B}/toad/parts.npz")
z = dict(np.load(f"{B}/toad/parts.npz"))               # 몸이 휘어도 돌기가 미끄러지지 않게, 살갗에는 빚은 자리를 UV와 UV2에 넣는다
z["skin/u"], z["skin/u2"] = z["skin/v"][:, :2], np.c_[z["skin/v"][:, 2], np.zeros(len(z["skin/v"]))]
np.savez(f"{B}/toad/parts.npz", **z)
subprocess.run([sys.executable, os.path.join(HERE, "wolf_build.py"), f"{B}/toad", OUT], check=True, stdout=subprocess.DEVNULL)
