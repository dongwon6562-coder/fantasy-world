"""깊은 곳의 우두머리 "돌지기"의 갑옷과 큰 칼을 만든다. 몸은 트롤의 뼈대를 빌려 쓰고, 갑옷은 뼈마다 붙는 굳은 조각이다.

/root/bv/bin/python art/guild/warden.py [출력.glb]  
이어서 godot --headless --path game -s ../art/guild/warden.gd -- 출력.glb  -> game/guild/models/warden.res
조각의 이름은 "따라갈 뼈"다. "뼈-1"처럼 숫자가 붙으면 같은 뼈의 다른 조각, 이름이 half_로 시작하면 윗마디와 반씩 따라 돈다.
자리는 트롤 모형이 가만히 선 자세의 좌표 그대로다(왼쪽이 +x, 위가 +y, 앞이 +z). 왼쪽만 만들고 오른쪽은 뒤집는다.
blade는 손에 쥐는 큰 칼. 원점이 손이고 +z로 뻗는다.
정점 색: R 가림, G 녹과 푸른 녹, B 닳아 드러난 쇠.
"""
import json
import os
import struct
import sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from shapes import THINGS, bump, ease, export, fbm, grid, norm, plate, put, rivet, tube, turned, wrap

GAME = os.path.join(HERE, "../../game"); OUT = "/tmp/warden.glb"
rng = np.random.default_rng(31)
A = lambda *k: np.array(k, float)


def read(path):
    """트롤의 살갗의 자리와 저마다 가장 세게 따르는 뼈, 뼈의 자리."""
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); d = b[28 + n:]
    kinds, width = {5120: "i1", 5121: "u1", 5122: "i2", 5123: "u2", 5125: "u4", 5126: "f4"}, dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)

    def get(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t = np.dtype(kinds[a["componentType"]]); c = width[a["type"]]
        return np.ndarray((a["count"], c), t, d, v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride", 0) or t.itemsize * c, t.itemsize)).copy()
    skin = j["skins"][0]; names = [j["nodes"][k]["name"] for k in skin["joints"]]; rest = np.linalg.inv(get(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))
    P, B = [], []
    for m in j["meshes"]:
        if m["name"].startswith("skin_"):
            a = m["primitives"][0]["attributes"]; w = get(a["WEIGHTS_0"]).astype(float); P.append(get(a["POSITION"]).astype(float)); B.append(get(a["JOINTS_0"])[np.arange(len(w)), w.argmax(1)])
    return np.concatenate(P), np.array(names)[np.concatenate(B)], {k: r[:3, 3] for k, r in zip(names, rest)}


SKIN, WHOSE, AT = read(os.path.join(GAME, "people/models/troll.glb"))
J = {k: v for k, v in AT.items()}
for k in AT:             # 살짝 어긋난 두 쪽을 맞춘다
    if k.startswith("left_"): J[k] = (AT[k] + AT["right_" + k[5:]] * [-1, 1, 1]) / 2


def frame(a, b, front):
    """a에서 b로 가는 축과 앞쪽, 옆쪽."""
    y = norm(b - a); z = norm(front - y * (front @ y)); return y, z, np.cross(y, z)


def fit(bones, a, b, t, angle, front=(0, 0, 1), wide=.55, near=.10):
    """축 a-b를 두른 살갗의 반지름. t는 축을 따라 0~1, angle은 앞에서 왼쪽(+x)으로 잰 각도."""
    y, z, x = frame(a, b, A(*front)); long = np.linalg.norm(b - a); on = np.isin(WHOSE, bones); p = SKIN[on]
    if any(k.startswith("left") for k in bones): p = np.r_[p, SKIN[np.isin(WHOSE, ["right" + k[4:] for k in bones if k.startswith("left")])] * [-1, 1, 1]]
    p = p - a; s = p @ y / long; u, v = p @ x, p @ z; r = np.hypot(u, v); q = np.arctan2(u, v); out = np.zeros((len(t), len(angle)))
    for i, ti in enumerate(t):
        dt = (s - ti) / near; k = np.abs(dt) < 3; w0 = np.exp(-dt[k] ** 2 * 2)
        for j, aj in enumerate(angle):
            d = (q[k] - aj + np.pi) % (2 * np.pi) - np.pi; w = w0 * np.exp(-(d / wide) ** 2 * 2) + 1e-9; out[i, j] = (w * r[k] ** 5).sum() / (w * r[k] ** 4).sum()      # 튀어나온 곳을 더 따른다
    return out


def ring(a, b, t, r, angle, front=(0, 0, 1)):
    """축을 두른 점들. r은 (t, angle)."""
    y, z, x = frame(a, b, A(*front)); t = np.asarray(t)[:, None, None]; return a + (b - a) * t + (x * np.sin(angle)[None, :, None] + z * np.cos(angle)[None, :, None]) * r[..., None]


def outward(P, middle):
    du, dv = np.gradient(P, axis=1), np.gradient(P, axis=0); n = norm(np.cross(du, dv)); s = np.sign((n * (P - middle)).sum()); return n * s


def hammered(P, much=.0035, size=5.):
    q = P.reshape(-1, 3); return (fbm(q, size) * much + fbm(q + 7, size * 4) * much * .28).reshape(P.shape[:2])


def turnout(part, n):
    """면이 n 쪽을 보게 한다."""
    v, f, uv = part; q = v[f]; w = np.cross(q[:, 2] - q[:, 0], q[:, 3] - q[:, 1]); return part if (w * n.reshape(-1, 3)[f[:, 0]]).sum() > 0 else (v, f[:, ::-1], uv[:, ::-1])


def thin(line, step):
    """줄을 step 간격으로 성기게 한다."""
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]; k = max(int(s[-1] / step), 3); return np.stack([np.interp(np.linspace(0, s[-1], k), s, line[:, c]) for c in range(3)], 1)


def shell(name, P, thick=.012, closed=False, stuff="dark", trim=(1, 1, 0, 0), roll=.010, rust=.25, middle=None, hits=2, tile=2.4, edge="brass"):
    """두께가 있는 판. trim은 테를 두를 가장자리(첫 줄, 끝 줄, 첫 칸, 끝 칸)."""
    P = np.asarray(P, float); middle = P.reshape(-1, 3).mean(0) if middle is None else middle; n = outward(P, middle)
    if closed:
        ext = np.concatenate([P[:, -1:], P, P[:, :1]], 1); n = outward(ext, middle)[:, 1:-1]
    sink = np.zeros(P.shape[:2])
    for _ in range(hits):                     # 얻어맞아 우그러지고 긁힌 자리
        c = P[rng.integers(P.shape[0]), rng.integers(P.shape[1])]; d = norm(rng.normal(0, 1, 3)); q = P - c; along = q @ d; off = np.linalg.norm(q - along[..., None] * d, axis=-1)
        sink += np.exp(-(off / .012) ** 2 - (along / .07) ** 2) * .006 + np.exp(-(np.linalg.norm(q, axis=-1) / .05) ** 2) * .008
    P = P + n * (hammered(P) - sink)[..., None]; inner = P - n * thick; s = [np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=k), axis=2).mean(1 - k))] for k in (0, 1)]
    down = np.minimum(np.arange(P.shape[0]), np.arange(P.shape[0])[::-1]); across = np.full(P.shape[1], 99) if closed else np.minimum(np.arange(P.shape[1]), np.arange(P.shape[1])[::-1])
    worn = np.clip(.30 + .9 * np.exp(-np.minimum(down[:, None], across[None]) / 1.2) + sink * 45 + .25 * fbm(P.reshape(-1, 3), 9).reshape(sink.shape), 0, 1); rusty = np.clip(rust + .3 * fbm(P.reshape(-1, 3) + 3, 4).reshape(sink.shape), 0, 1)
    if closed: U = np.stack([np.repeat(np.r_[s[1], s[1][-1] + np.linalg.norm(P[0, 0] - P[0, -1])][None], len(P), 0), np.repeat(s[0][:, None], P.shape[1] + 1, 1)], -1) * tile
    else: U = np.stack([np.repeat(s[1][None], len(P), 0), np.repeat(s[0][:, None], P.shape[1], 1)], -1) * tile
    put(name, stuff, turnout(grid(P, U, closed), n), rust=rusty.ravel(), worn=worn.ravel(), sharp=48, sheet=True)
    if closed:                                # 안쪽은 들여다보이는 가장자리만
        for k in (slice(0, 3), slice(-3, None)): put(name, stuff, turnout(grid(inner[k], U[k], True), -n[k]), rust=.6, worn=0., sharp=60, sheet=True)
    else: put(name, stuff, turnout(grid(inner[::2], U[::2], False), -n[::2]), rust=.6, worn=0., sharp=60, sheet=True)
    edges = [(P[0], inner[0], closed), (P[-1], inner[-1], closed)] + ([] if closed else [(P[:, 0], inner[:, 0], False), (P[:, -1], inner[:, -1], False)])
    for (a, b, loop), want in zip(edges, trim):
        if want:
            line = (a + b) / 2; line = np.r_[line[-2:], line, line[:3]] if loop else line
            put(name, edge if want == 1 else stuff, tube(thin(line, .030), roll, 6, 1., norm((a - b).mean(0)) + [1e-3, 0, 0], (5., 5.)), rust=rust, worn=.75, sharp=70)
        else:
            q = np.stack([a, b]); w = grid(q, np.zeros((2, q.shape[1] + loop, 2)), loop); put(name, stuff, w, rust=rust, worn=.9, sharp=60, sheet=True)
    return P, n


def bead(name, at, w, r, stuff):
    m = np.array([0, .7, 1.25]); put(name, stuff, turned(np.r_[np.c_[r * np.cos(m) + .0002, r * .75 * np.sin(m)], [[.0002, r * .75]]], 6, at, w), sharp=70, worn=.8, rust=.2)


def sample(P, i, j):
    a, b = np.floor(i).astype(int), np.floor(j).astype(int); u, w = (i - a)[:, None], (j - b)[:, None]; m = P.shape[1]; at = lambda x, y: P[np.minimum(x, len(P) - 1), y % m]; return (at(a, b) * (1 - w) + at(a, b + 1) * w) * (1 - u) + (at(a + 1, b) * (1 - w) + at(a + 1, b + 1) * w) * u


def studs(name, P, n, row, count, r=.011, stuff="brass", skip=0, lift=.002):
    line, m = P[row], n[row]; s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
    for d in np.linspace(0, s[-1], count + 2 * skip)[skip:count + skip]:
        at = A(*[np.interp(d, s, line[:, k]) for k in range(3)]); w = norm(A(*[np.interp(d, s, m[:, k]) for k in range(3)])); bead(name, at + w * lift, w, r, stuff)


def inlay(name, line, n, r=.006, stuff="rune"):
    """판에 파고 푸른 돌가루를 메운 줄."""
    line = np.asarray(line, float); put(name, stuff, tube(line, r * np.r_[.3, np.ones(len(line) - 2), .3], 5, .42, n, (4., 4.)), sharp=70)


def swirl(name, P, n, i, j, size, turns=1.35, arms=2, r=.006):
    """판 위의 소용돌이 무늬. 유적의 새긴 돌과 같은 모양."""
    c = P[i, j]; w = n[i, j]; x = norm(np.cross([0, 1., 0], w)); y = np.cross(w, x); flat = P.reshape(-1, 3) - c; un, vn = flat @ x, flat @ y; h = flat @ w; near = np.hypot(un, vn) < size * 1.6; m = np.c_[np.ones(near.sum()), un[near], vn[near], un[near] ** 2, vn[near] ** 2, un[near] * vn[near]]; fitd = np.linalg.lstsq(m, h[near], rcond=None)[0]
    for k in range(arms):
        t = np.linspace(.10, 1, 26); a = t * turns * 2 * np.pi + k * 2 * np.pi / arms; u, v = np.cos(a) * t * size, np.sin(a) * t * size; lift = np.c_[np.ones(26), u, v, u * u, v * v, u * v] @ fitd + .004
        inlay(name, c + x * u[:, None] + y * v[:, None] + w * lift[:, None], w, r * 1.0)


FULL = np.linspace(-np.pi, np.pi, 57)[:-1]
TRUNK = ["spine_1", "spine_2", "spine_3", "hips", "neck", "left_shoulder"]

# ── 몸통 ──────────────────────────────────────────────────────────────────────
base, top = A(0, 1.12, .075), A(0, 2.12, .215); far = lambda y: (y - base[1]) / (top[1] - base[1])
ys = np.linspace(1.12, 2.14, 40); R = fit(TRUNK, base, top, far(ys), FULL, wide=.42, near=.07)
R = np.minimum(R, .56); side = np.abs(np.sin(FULL)); R = R * (1 - .10 * side ** 4)[None] * (1 - .17 * np.exp(-((ys - 1.50) / .17) ** 2) + .05 * ease(ys, 1.80, 2.0))[:, None]
body = lambda y: np.stack([np.interp(y, ys, R[:, k]) for k in range(len(FULL))], 1)

y = np.linspace(1.63, 2.10, 24); r = body(y) + .038; keel = np.exp(-(FULL / .10) ** 2); r += keel[None] * .034 * ease(y, 1.60, 1.80)[:, None] * (1 - .6 * ease(y, 1.98, 2.10))[:, None]
r *= 1 + (.05 * np.exp(-(y - 1.63) / .035))[:, None]; r[-6:] *= np.linspace(1, .80, 6)[:, None]; r[-6:] = np.minimum(r[-6:], np.linspace(.46, .30, 6)[:, None]); chest = ring(base, top, far(y), r, FULL)
P, n = shell("spine_3", chest, .016, True, roll=.014, middle=(base + top) / 2 + [0, .2, 0], hits=16); studs("spine_3", P, n, 3, 34, .010)
front = int(np.argmin(np.abs(FULL)))
for sg in (-1, 1): swirl("spine_3", P, n, 13, front + sg * 8, .115, r=.0085)
for sg in (-1, 1):                       # 가슴을 가로지르는 돋을줄
    k = np.linspace(4, 20, 18); j = front + sg * (2.5 + (k - 4) * .80); line = sample(P, k, j) + sample(n, k, j) * .004; put("spine_3", "brass", tube(line, .010, 8, .6, n[12, front], (5., 5.)), worn=.8, rust=.25, sharp=70)
heart = P[14, front] + n[14, front] * .004     # 가슴의 푸른 돌
w = norm(n[14, front]); put("spine_3", "brass", turned([(.074, -.012), (.078, .004), (.072, .016), (.060, .018), (.054, .008), (.0002, .006)], 28, heart, w), worn=.85, rust=.2, sharp=40)
v, f, uv = turned([(.052, .004), (.046, .020), (.030, .032), (.012, .037), (.0002, .038)], 7, heart, w); put("spine_3-1", "core", (v, f, uv), sharp=10)
for a in np.arange(8) * np.pi / 4: x = norm(np.cross([0, 1., 0], w)); rivet("spine_3", heart + (x * np.cos(a) + np.cross(w, x) * np.sin(a)) * .067 + w * .016, w, .006, "dark", worn=.8)
# 목을 두르는 깃: 머리 뒤까지 높이 솟았다
c0, c1 = A(0, 2.02, .24), A(0, 2.26, .36); g = np.linspace(-2.75, 2.75, 57); t = np.linspace(0, 1, 12); hi = .62 + .55 * ease(np.abs(g), .7, 2.4); P = np.array([[c0 + (c1 - c0) * (s * h) + A(np.sin(b) * (.275 + .055 * s), 0, np.cos(b) * (.235 + .045 * s) - .02) for b, h in zip(g, hi)] for s in t]); P, n = shell("spine_3-2", P, .012, False, trim=(0, 1, 1, 1), roll=.011, middle=(c0 + c1) / 2); studs("spine_3-2", P, n, 3, 22, .008)

for k, (bone, lo, up, grow) in enumerate((("spine_2", 1.545, 1.70, .030), ("spine_2-1", 1.445, 1.60, .036), ("spine_1", 1.345, 1.50, .042), ("hips", 1.235, 1.40, .050), ("hips-1", 1.105, 1.29, .066))):       # 배와 허리를 덮는 겹판
    y = np.linspace(lo, up, 13); r = body(np.maximum(y, 1.14)) + grow + .012; r *= 1 + (.045 * np.exp(-(y - lo) / .030))[:, None]; r += keel[None] * .014
    P, n = shell(bone, ring(base, top, far(y), r, FULL), .012, True, trim=(1, 0, 0, 0), roll=.010, middle=ring(base, top, far(y), r * 0, FULL).mean((0, 1)), hits=3); studs(bone, P, n, 4, 30, .0075)
belt = body(np.array([1.385, 1.44])) + .068; mid = ring(base, top, far(np.array([1.385, 1.44])), belt, FULL); line = np.r_[mid.mean(0)[-2:], mid.mean(0), mid.mean(0)[:3]]; put("hips", "leather", tube(line, .032, 10, .35, (1, 0, 1e-3), (4., 4.)), worn=.3, sharp=60); buckle = mid.mean(0)[front] + [0, 0, .014]; put("hips", "brass", turned([(.062, -.01), (.066, .004), (.058, .013), (.040, .015), (.036, .008), (.0002, .010)], 24, buckle, (0, 0, 1)), worn=.8, rust=.2, sharp=40)


# ── 팔과 다리. 왼쪽을 만들고 뒤집는다 ─────────────────────────────────────────────────
def limb(name, bones, a, b, t0, t1, grow, front, angle=FULL, rows=20, flare0=.0, flare1=.0, ridge=.0, closed=True, cap=None, **kw):
    t = np.linspace(t0, t1, rows); r = fit(bones, a, b, t, angle, front, .6, .13) + grow; k = np.linspace(0, 1, rows); r *= 1 + (flare0 * np.exp(-k / .16) + flare1 * np.exp(-(1 - k) / .16))[:, None]; r += (ridge * np.exp(-(((angle + np.pi) % (2 * np.pi) - np.pi) / .16) ** 2))[None]
    return shell(name, ring(a, b, t, r, angle, front), kw.pop("thick", .012), closed, middle=(a + b) / 2, **kw)


sh, el, ha, fi = J["left_arm"], J["left_elbow"], J["left_hand"], J["left_hand_middle_1"]
OUT_ARM = (.8, .2, -.2)
P, n = limb("left_arm", ["left_arm"], sh, el, .30, .86, .026, OUT_ARM, flare1=.05); studs("left_arm", P, n, 3, 20, .008)
P, n = limb("left_elbow", ["left_elbow"], el, ha, .16, .93, .028, (.9, 0, -.4), flare0=.10, flare1=.10, ridge=.018, hits=5, roll=.012); studs("left_elbow", P, n, 3, 18, .009); studs("left_elbow", P, n, -4, 18, .009); swirl("left_elbow", P, n, 10, front, .062, r=.005)
back = norm(np.cross(fi - ha, J["left_hand_pinky_1"] - J["left_hand_index_1"])); back = back * np.sign(back[0]); half = np.linspace(-1.35, 1.35, 23)
P, n = limb("left_hand", ["left_hand", "left_hand_middle_1"], ha, fi, -.22, .30, .030, tuple(back), rows=10, flare0=.18, roll=.009); t = np.linspace(.25, 1.0, 12)
P, n = limb("left_hand-1", ["left_hand", "left_hand_middle_1", "left_hand_ring_1", "left_hand_index_1", "left_hand_pinky_1"], ha, fi, .22, .98, .016, tuple(back), angle=half, rows=12, closed=False, trim=(0, 1, 1, 1), roll=.006); studs("left_hand-1", P, n, -3, 4, .009, "dark", 1)
T_ = [k for k in (1, 2, 3, 4) if f"left_hand_thumb_{k}" in J]; far_ = fi - J["left_hand_thumb_1"]
for k in T_:         # 엄지도 손가락처럼 등에만 얹는다
    a = J[f"left_hand_thumb_{k}"]; last = k == T_[-1]; b = a + (a - J[f"left_hand_thumb_{k - 1}"]) * .38 if last else J[f"left_hand_thumb_{k + 1}"]; way = norm(b - a); up = norm(back * .75 - norm(far_)); up = norm(up - way * (way @ up)); q = np.linspace(-1.55, 1.55, 11); t = np.linspace(-.10, 1.02, 6); R_ = [.050, .045, .038, .034][k - 1]
    P = np.array([[a + (b - a) * s + (up * np.cos(c) + np.cross(way, up) * np.sin(c)) * (R_ * (1 - (.18 * s * s if last else 0)) + .004 * (s < 0)) for c in q] for s in t]); shell(f"left_hand_thumb_{k}", P, .006, False, trim=(1, 1 if last else 0, 0, 0), roll=.004, middle=(a + b) / 2, hits=0)
for f_ in ("index", "middle", "ring", "pinky"):        # 손가락 마디마다 얹은 쇠
    for k in (1, 2):
        a, b = J[f"left_hand_{f_}_{k}"], J[f"left_hand_{f_}_{k + 1}"]; way = norm(b - a); up = norm(back - way * (back @ way)); q = np.linspace(-1.2, 1.2, 9); t = np.linspace(-.08, 1.02, 6); P = np.array([[a + (b - a) * s + (up * np.cos(c) + np.cross(way, up) * np.sin(c)) * (.040 + .004 * (s < 0)) for c in q] for s in t]); shell(f"left_hand_{f_}_{k}", P, .006, False, trim=(1, 0, 0, 0), roll=.004, middle=(a + b) / 2, hits=0)


def dome(name, c, axis, front, r, spread, start=0., squash=(1, 1, 1), turn=(-np.pi, np.pi), point=0., rows=16, cols=41, **kw):
    """둥근 덮개. axis에서 벌어진 각도 start~spread까지."""
    y, z, x = frame(A(0, 0, 0), A(*axis), A(*front)); a = np.linspace(*turn, cols); b = np.linspace(start, spread, rows); s = r * (1 + point * np.exp(-(b / .30) ** 2))
    q = np.sin(b)[:, None, None] * (x * np.sin(a)[None, :, None] * squash[0] + z * np.cos(a)[None, :, None] * squash[2]) + np.cos(b)[:, None, None] * y * squash[1]; return shell(name, c + q * s[:, None, None], kw.pop("thick", .014), False, middle=c, **kw)


# 어깨: 큰 덮개 하나와 팔을 따라 내려가는 겹판 셋
top_way = (.62, .92, .02)
P, n = dome("half_left_arm", sh + [.015, -.015, -.010], top_way, (0, 0, 1), .315, 1.30, .02, (1.08, .80, 1.0), trim=(0, 1, 0, 0), roll=.017, hits=14, thick=.02, rows=22); studs("half_left_arm", P, n, -4, 26, .013)
ways = [int(round(k)) for k in np.linspace(0, 40, 9)[:-1]]
for k in ways: line = P[3:-5, k] + n[3:-5, k] * .003; put("half_left_arm", "brass", tube(line, .0085, 8, .6, n[10, k], (5., 5.)), worn=.8, rust=.3, sharp=70)
for k, (s0, s1, grow) in enumerate(((.02, .30, .080), (.17, .44, .066), (.31, .58, .053))):
    ang = np.linspace(-2.2, 2.2, 45); P, n = limb(f"left_arm-{k + 1}" if k else "half_left_arm-1", ["left_arm", "left_shoulder"], sh, el, s0, s1, grow, OUT_ARM, angle=ang, rows=10, closed=False, trim=(0, 1, 1, 1), flare1=.05, roll=.011, hits=2); studs(f"left_arm-{k + 1}" if k else "half_left_arm-1", P, n, -4, 14, .009, "brass", 1)
P, n = dome("half_left_elbow", el + [.0, -.004, -.004], norm(A(.35, -.05, -1.)), (0, 1, 0), .158, 1.35, .02, (1, 1.0, 1), point=.22, trim=(0, 1, 0, 0), roll=.010, hits=3); studs("half_left_elbow", P, n, -3, 16, .008)

hi, kn, fo, to = J["left_leg"], J["left_knee"], J["left_foot"], J["left_toe_base"]
P, n = limb("left_leg", ["left_leg"], hi, kn, .30, .90, .030, (.25, 0, 1), flare1=.05, hits=4); studs("left_leg", P, n, -4, 22, .009)
for k, (turn, long) in enumerate(((.25, .40), (1.45, .36), (-2.6, .34))):       # 허리에서 늘어진 넓적다리 덮개
    ang = np.linspace(-.62, .62, 19) + turn; t = np.linspace(-.12, long, 16); r = fit(["left_leg", "hips"], hi, kn, np.maximum(t, .10), ang, (0, 0, 1), .6, .13) + (.085 if turn < 1 else .062) + .015 * ease(t, .1, long)[:, None]; pts = ring(hi, kn, t, r, ang); drop = (np.linspace(-1, 1, 19) ** 2)[None] * np.linspace(0, 1, 16)[:, None] * .055; pts[..., 1] += drop
    P, n = shell(f"half_left_leg-{k}" if k else "half_left_leg", pts, .012, False, trim=(0, 1, 1, 1), roll=.010, middle=(hi + kn) / 2, hits=2); studs(f"half_left_leg-{k}" if k else "half_left_leg", P, n, 8, 5, .009, "brass", 1)
P, n = dome("half_left_knee", kn + [0, .0, .010], norm(A(.12, .05, 1)), (0, 1, 0), .180, 1.32, .02, (.95, 1.0, 1.15), point=.20, trim=(0, 1, 0, 0), roll=.011, hits=3); studs("half_left_knee", P, n, -3, 18, .009)
P, n = limb("left_knee", ["left_knee"], kn, fo, .20, .97, .030, (.15, 0, 1), flare0=.05, flare1=.12, ridge=.024, hits=5, roll=.012); studs("left_knee", P, n, -4, 20, .009)
way = norm((to - fo) * [1, 0, 1]); across = np.cross([0, 1., 0], way)
for name, s0, s1, w0, w1, h0, h1 in (("left_foot", -.17, .13, .130, .142, .20, .175), ("left_foot-1", .08, .24, .150, .158, .175, .150), ("left_foot-2", .19, .345, .160, .165, .150, .125), ("left_toe_base", .30, .535, .168, .010, .130, .012)):          # 발등을 덮는 겹판
    ang = np.linspace(-1.52, 1.52, 25); s = np.linspace(s0, s1, 12); k = np.linspace(0, 1, 12); w = w0 + (w1 - w0) * (1 - np.sqrt(1 - k ** 2) if "toe" in name else k); h = h0 + (h1 - h0) * (1 - np.sqrt(1 - k ** 2.4) if "toe" in name else k); c = A(fo[0] + .012, 0.004, fo[2]); P = np.array([[c + way * a + across * np.sin(b) * p + A(0, max(np.cos(b), 0) ** .8 * q, 0) for b in ang] for a, p, q in zip(s, w, h)]); P, n = shell(name, P, .010, False, trim=(1, 0, 2, 2), roll=.008, middle=c + way * (s0 + s1) / 2, hits=1)
heel = np.linspace(np.pi - 1.75, np.pi + 1.75, 25); t = np.linspace(0, 1, 9); P = np.array([[A(fo[0] + .012, .004 + .215 * k, fo[2]) + way * (np.cos(b) * (.215 - .045 * k) + .02) + across * np.sin(b) * (.128 + .008 * k) for b in heel] for k in t]); P, n = shell("left_foot-3", P, .010, False, trim=(2, 1, 0, 0), roll=.008, middle=A(fo[0], .1, fo[2]), hits=2); studs("left_foot-3", P, n, 6, 9, .007, "brass", 1)      # 뒤꿈치
c = A(fo[0] + .012, .0, fo[2]) + way * .17; q = np.linspace(0, 2 * np.pi, 33)[:-1]; ov = np.array([[c + way * np.cos(b) * .35 * k + across * np.sin(b) * .165 * k + [0, h, 0] for b in q] for k, h in ((.02, .001), (.97, .001), (1.0, .012), (.96, .030), (.02, .032))]); put("left_foot", "leather", grid(ov, np.zeros((5, 33, 2)), True), worn=.1, sharp=40)

# ── 투구: 얼굴을 다 가리는 판. 눈썹처럼 내려온 챙 밑으로 눈구멍이 있고, 양쪽에 돌뿔이 솟았다(오른쪽은 부러졌다) ──────────
hc = A(0, 2.235, .66); up = norm(A(0, 1, -.10)); fw = norm(np.cross(A(1, 0, 0), up)); ang = np.linspace(-np.pi, np.pi, 97)[:-1]; edgey = np.abs(ang)
t = np.unique(np.r_[np.linspace(-.255, .040, 22), [.046, .053, .060, .067], np.linspace(.074, .285, 17)]); prof = lambda q: np.interp(t, [-.26, -.18, -.06, .06, .16, .23, .27, .29], q)
rx, rz = prof([.098, .138, .172, .182, .162, .116, .060, .012]), prof([.120, .165, .200, .208, .182, .130, .066, .012]); lens = .030 * edgey[None] ** 1.3 * np.exp(-((t[:, None] - .056) / .12) ** 2) * (edgey[None] < 1.6)      # 줄이 눈꼬리를 따라 내려간다
beak = np.exp(-(ang / .16) ** 2)[None] * (.060 * ease(t, .12, -.10) + .012)[:, None] - np.exp(-((edgey - .60) / .26) ** 2)[None] * (.024 * ease(t, .075, .03) * ease(t, -.26, -.05))[:, None] + ((edgey < 1.5) * .020 * np.cos(np.minimum(edgey, 1.5)) ** .5)[None] * np.exp(-((t - .085) / .022) ** 2)[:, None]
P0 = hc + up * (t[:, None] - lens)[..., None] + (A(1, 0, 0) * np.sin(ang)[None, :, None] * rx[:, None, None] + fw * (np.cos(ang)[None] * rz[:, None] + beak * (np.cos(ang) > 0))[..., None])
n0 = outward(np.concatenate([P0[:, -1:], P0, P0[:, :1]], 1), hc)[:, 1:-1]; P0 = P0 + n0 * hammered(P0, .004, 6.)[..., None]; U0 = np.stack([np.repeat(np.r_[ang, np.pi][None] * .17, len(t), 0), np.repeat(t[:, None], 97, 1)], -1) * 2.4
rowsf, colsf = np.arange(len(t) - 1), np.arange(96); tm, am = (t[1:] + t[:-1]) / 2, np.abs(ang + np.pi / 96); hole = ((tm > .045) & (tm < .068))[:, None] & ((am > .10) & (am < .80))[None]
slots = np.zeros(96, bool); slots[[int(np.argmin(np.abs(ang + np.pi / 96 - q * sg))) for q in (.26, .40, .54, .68) for sg in (-1, 1)]] = True; hole |= ((tm > -.165) & (tm < -.035))[:, None] & slots[None]
v, f, uv = turnout(grid(P0, U0, True), n0); keep = ~hole.ravel(); worn = np.clip(.30 + 14 * np.maximum(beak.ravel(), 0) ** 1.1 * .9 + .25 * fbm(v, 9), 0, 1); put("head", "dark", (v, f[keep], uv[keep]), rust=np.clip(.25 + .3 * fbm(v + 3, 5), 0, 1), worn=worn, sharp=50, sheet=True)
lip = P0 - n0 * .016
for i_, j_ in zip(*np.nonzero(hole)):         # 뚫린 자리의 두께
    q = (j_ + 1) % 96
    for (a, b), (x, y_) in ((((i_, j_), (i_, q)), (-1, 0)), (((i_ + 1, j_), (i_ + 1, q)), (1, 0)), (((i_, j_), (i_ + 1, j_)), (0, -1)), (((i_, q), (i_ + 1, q)), (0, 1))):
        if not hole[(i_ + x) % len(hole), (j_ + y_) % 96]: put("head", "dark", grid(np.array([[P0[a], P0[b]], [lip[a], lip[b]]]), np.zeros((2, 2, 2)), False), rust=.3, worn=.6, sharp=60, sheet=True)
v, f, uv = grid(hc + (P0[::2, ::4] - hc) * .86, np.zeros((len(t[::2]), 25, 2)), True); put("head", "hollow", (v, f, uv), sharp=80, sheet=True)      # 속은 캄캄하다
line = P0[0] + n0[0] * .003; put("head", "brass", tube(thin(np.r_[line, line[:2]], .03), .012, 7, .8, (0, 1, 1e-3), (5., 5.)), worn=.8, rust=.25, sharp=70)
line = P0[:, 48] + n0[:, 48] * .003; put("head", "brass", tube(thin(line[1:], .03), .014, 7, .6, fw, (5., 5.)), worn=.85, rust=.25, sharp=70)
row = int(np.argmin(np.abs(t - .100))); brow = [k for k in range(96) if edgey[k] < 2.2]; line = P0[row, brow] + n0[row, brow] * .004; put("head", "brass", tube(thin(line, .025), .011, 7, .8, (0, 1, 0), (5., 5.)), worn=.85, rust=.25, sharp=70)
q = np.array(brow)[4:-4:5]
for k in q: bead("head", P0[row + 2, k] + n0[row + 2, k] * .002, n0[row + 2, k], .008, "brass")
for sg in (-1, 1): v, f, uv = turned([(.0165, 0), (.014, .004), (.007, .007), (.0002, .008)], 10); v = np.c_[v[:, 0], v[:, 1] * .42 + v[:, 0] * sg * .28, v[:, 2]]; put("head-1", "eye", (hc + up * .036 + A(sg * .083, 0, 0) + fw * .190 + v[:, :1] * A(1, 0, 0) + v[:, 1:2] * up + v[:, 2:] * fw, f, uv), sharp=80)       # 눈구멍 안에서 푸른 불이 본다
for sg, end in ((1, 1.), (-1, .47)):       # 뒤로 휘어 오르는 돌뿔
    b = np.linspace(0, end, int(30 * end) + 2); root = hc + up * .135 + A(sg * .150, 0, 0) - fw * .02; line = root + A(sg, 0, 0) * (.30 * np.sin(b * 1.9))[:, None] + up * (.05 * b + .40 * b ** 1.7)[:, None] - fw * (.20 * np.sin(b * 2.4))[:, None]; rad = .056 * (1 - b) ** .72 + .004; rad *= 1 + .055 * np.sin(b * 95) * (1 - b) + (.03 * rng.normal(0, 1, len(b)) if sg < 0 else 0)
    if sg < 0: line = np.r_[line, line[-1:] + (line[-1:] - line[-2:-1]) * .7]; rad = np.r_[rad, rad[-1] * .45]
    v, f, uv = tube(line, rad, 11, 1., (0, 1., 0), (4., 4.), lambda a: 1 + .10 * np.cos(3 * a + 1)); v += (fbm(v, 11) * .006)[:, None] * norm(v - hc); put("head", "horn", (v, f, uv), sharp=42, worn=.35); put("head", "brass", turned([(.066, -.030), (.072, -.018), (.070, .006), (.060, .016)], 14, root + A(sg, 0, 0) * .012, norm(line[1] - line[0])), worn=.8, rust=.25, sharp=40)


# ── 해진 천: 앞뒤로 늘어진 자락과 등의 망토. 아래로 갈수록 찢어졌다. 정점 색의 G는 흔들리는 정도로 쓴다 ─────────────────
def rag(name, top_line, down, long, rows, seed, billow):
    g = np.random.default_rng(seed); top_line = np.asarray(top_line, float); m = len(top_line); cut = 1 - .30 * np.abs(np.interp(np.arange(m), np.arange(0, m + 3, 3), g.random(len(np.arange(0, m + 3, 3))))) - .16 * g.random(m); t = np.linspace(0, 1, rows); side = norm(top_line[-1] - top_line[0]); out = norm(np.cross(np.asarray(down, float), side)); fold = np.sin(np.linspace(0, 1, m) * m * .95 + g.random() * 6)
    P = np.array([[q + np.asarray(down, float) * (long * c * k) + out * (fold[i] * (.050 if billow == 0 else .032) * k ** .5 + billow * k ** 1.5) + side * (.02 * np.sin(k * 5 + i)) * k for i, (q, c) in enumerate(zip(top_line, cut))] for k in t]); U = np.stack([np.repeat(np.linspace(0, 1, m)[None] * np.linalg.norm(top_line[-1] - top_line[0]), rows, 0), np.repeat(t[:, None] * long, m, 1)], -1) * 2.2
    v, f, uv = grid(P, U, False); put(name, "rag", (v, f, uv), rust=np.repeat(t, m), worn=0., sharp=80, sheet=True)


arc = lambda y_, a0, a1, grow, k: np.array([ring(base, top, far(A(y_)), body(A(y_)) + grow, np.linspace(-np.pi, np.pi, 57)[:-1])[0][int(round((q + np.pi) / (2 * np.pi) * 56)) % 56] for q in np.linspace(a0, a1, k)])
rag("hips-7", arc(1.24, -.62, .62, .085, 15), (0, -1, .02), .80, 18, 3, .03); rag("hips-8", arc(1.24, np.pi - .75, np.pi + .75, .080, 17), (0, -1, -.05), .92, 20, 4, -.05)
cape = arc(2.02, np.pi - 1.15, np.pi + 1.15, .055, 27); rag("spine_3-8", cape, norm(A(0, -1, -.30)), 1.45, 28, 8, .0)


# ── 돌과 이끼: 오래 서 있는 동안 왼 어깨와 등에 돌이 앉았다 ────────────────────────────────────
def lump(name, c, size, seed, way=(0, 1, 0)):
    m, k = 18, 14; a = np.arange(m) * 2 * np.pi / m; b = np.linspace(.02, np.pi - .02, k); d = np.stack([np.sin(b)[:, None] * np.cos(a), np.repeat(np.cos(b)[:, None], m, 1), np.sin(b)[:, None] * np.sin(a)], -1); g = np.random.default_rng(seed); cut = norm(g.normal(0, 1, (11, 3))); h = np.min([np.maximum(.62 + .22 * g.random(), .1) / np.maximum(d @ q, .25) for q in cut], 0); h = np.minimum(h, 1.05) * (1 + .10 * fbm(d.reshape(-1, 3) + seed, 2.2).reshape(k, m)); P = c + d * h[..., None] * np.asarray(size)
    put(name, "stone", grid(P, np.stack([np.repeat(np.linspace(0, 1, m + 1)[None], k, 0), np.repeat(np.linspace(0, .5, k)[:, None], m + 1, 1)], -1) * 1.6, True), sharp=26, worn=.2)


for k, (x, y, z, s) in enumerate(((.10, .21, .04, .105), (.19, .15, -.10, .085), (.02, .23, -.09, .095), (.13, .14, .15, .070), (.23, .07, .04, .062), (-.05, .20, .06, .060))): lump("half_left_arm-9", sh + [x, y, z], A(1, 1.15, 1) * s, 5 + k)
for k in range(9): a = rng.uniform(-.75, .75); yy = rng.uniform(1.80, 2.06); q = ring(base, top, far(A(yy)), body(A(yy)) + .035, FULL)[0][int((a + np.pi + np.pi) / (2 * np.pi) * 56) % 56]; lump("spine_3-9", q, A(1, 1, .8) * rng.uniform(.045, .10), 40 + k)

# ── 큰 칼: 끝이 부러진 넓은 날. 가운데에 푸른 줄을 메웠다 ───────────────────────────────────────
z = np.linspace(.20, 1.98, 90); half_w = .088 + .016 * ease(z, .2, .5) - .010 * ease(z, 1.0, 1.98); e1 = half_w * (1 + .035 * fbm(np.c_[z * 0, z, z * 0], 9)); e2 = half_w * (1 + .035 * fbm(np.c_[z * 0 + 4, z, z * 0], 9))
for c, d, s, w in ((.62, .012, 1, .012), (1.12, .020, -1, .016), (1.40, .015, 1, .010), (1.66, .024, 1, .02), (.93, .010, -1, .009), (1.80, .014, -1, .012)): (e1 if s > 0 else e2)[:] -= d * np.exp(-np.abs((z - c) / w) ** 1.5)          # 이가 나갔다
cutoff = 1.98 - .16 * np.linspace(0, 1, 90)     # 비스듬히 부러진 끝
v, f, uv = plate(np.c_[z, e1, -e2, np.full(90, .0175)], lambda t: np.minimum(1, (1 - np.abs(2 * t - 1)) * 2.6 + .02), 17, 2.4); k = (v[:, 1] / .10 + 1) / 2; last = v[:, 2] > 1.80; v[last, 2] = 1.80 + (v[last, 2] - 1.80) * (1 - .9 * np.clip(k[last], 0, 1)) + .012 * fbm(v[last], 14); v[:, 0] *= 1 - .45 * np.exp(-(v[:, 1] / .022) ** 4) * ease(v[:, 2], 1.62, 1.50); v[:, 0] += .0012 * fbm(v, 12)
put("blade", "dark", (v, f, uv), rust=np.clip(.20 + .35 * fbm(v + 2, 3), 0, 1), worn=np.clip(.35 + .7 * ease(np.abs(v[:, 1]), .055, .085), 0, 1), sharp=30)
for s in (-1, 1): zz = np.linspace(.30, 1.52, 24); inlay("blade", np.c_[np.full(24, s * .0098), 0 * zz, zz], (s, 0, 0), .0085)
for s in (-1, 1):
    for c in np.linspace(.42, 1.40, 8): t = np.linspace(.1, 1, 22); a = t * 5.5 + c * 9; inlay("blade", np.c_[np.full(22, s * .0178), np.cos(a) * t * .030 + .0 + (.048 if int(c * 9) % 2 else -.048), np.sin(a) * t * .030 + c], (s, 0, 0), .0032)
t = np.linspace(-1, 1, 25); put("blade", "dark", tube(np.c_[0 * t, t * .235, .185 + .035 * np.abs(t) ** 2.2], .026 + .012 * np.abs(t) ** 3, 10, .9), rust=.3, worn=.7, sharp=40); put("blade", "brass", turned([(.044, -.03), (.052, -.01), (.054, .02), (.046, .05), (.036, .07)], 20, (0, 0, .175)), worn=.8, rust=.25, sharp=40)
put("blade", "leather", wrap(-.24, .15, .0235, 13, .9), worn=.2); put("blade", "brass", turned([(.024, -.33), (.040, -.325), (.050, -.30), (.048, -.27), (.034, -.245), (.026, -.235)], 18), worn=.8, rust=.25, sharp=40)

v, f, uv = turned([(.150 * np.sin(a) + .0002, -.150 * np.cos(a)) for a in np.linspace(0, np.pi, 9)], 16, sh + A(.02, -.02, 0), A(0, 1., 0)); put("half_left_arm", "leather", (v, f, uv), sharp=80)       # 어깨 틈으로 속이 비어 보이지 않게
for name in [k for k in THINGS if "left_" in k]:       # 오른쪽
    if name.endswith("-9"): continue
    THINGS[name.replace("left_", "right_")] = [[s, v * [-1, 1, 1], f[:, ::-1], uv[:, ::-1], r, w, q] for s, v, f, uv, r, w, q in THINGS[name]]
if __name__ == "__main__": export(sys.argv[1] if len(sys.argv) > 1 else OUT)
