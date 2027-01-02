"""겨울에 어깨에 두르는 두꺼운 양모 덮개를 이미 만든 사람의 모형에 맞춰 짓는다. 옷감의 그림은 다른 양모 옷과 나눠 쓴다.

/root/bv/bin/python cape.py <낼 폴더> <모형.glb> ...      뒤에 cape.gd로 game/people/capes/<이름>.res를 만든다
LONG=.62를 붙이면 장비 화면에 걸어 둘 긴 망토(long, long_collar)를 만든다
가슴 속 한 점에서 사방으로 내다본 겉옷의 겉면을 따라 천을 두르고, 목에는 말아 접은 깃을 얹는다(clothes.py의 두건과 같은 방법).
"""
import json, os, struct, sys, zlib
import bpy  # mathutils보다 먼저
import numpy as np
from scipy.ndimage import gaussian_filter, gaussian_filter1d, grey_dilation
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from sleeves import KIND, WIDE, drape

NX, N1, KNOT = 84, 20, 14
UNDER = ("cloth__shirt", "cloth__vest", "cloth__gown", "cloth__chemise", "cloth__tunic", "cloth__apron", "cloth__padded", "leather__straps", "leather__plate", "steel__cuirass", "steel__mail", "skin_arms")
UP = np.array([0, 0, 1.])
LONG = float(os.environ.get("LONG", 0))
DEEP = float(os.environ.get("DEEP", 1))      # 자락이 내려오는 깊이. 1이면 가슴께, .6이면 어깨만 덮는다


def smooth(a, b, x):
    k = np.clip((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)


class Model:
    def __init__(self, path):
        raw = open(path, "rb").read(); size = struct.unpack("<I", raw[12:16])[0]; self.j = json.loads(raw[20:20 + size]); self.raw, self.at = raw, 28 + size
        skin = self.j["skins"][0]; self.names = [self.j["nodes"][n]["name"] for n in skin["joints"]]
        inv = np.linalg.inv(self.view(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))
        self.joint = {n: turn(inv[i, :3, 3]) for i, n in enumerate(self.names)}; self.mesh = {}
        for m in self.j["meshes"]:
            one = m["primitives"][0]; a = one["attributes"]; w = np.zeros((self.j["accessors"][a["POSITION"]]["count"], len(self.names))); js, ws = self.view(a["JOINTS_0"]), self.view(a["WEIGHTS_0"]); top = 1. if ws.dtype == np.float32 else np.iinfo(ws.dtype).max
            for k in range(js.shape[1]): np.add.at(w, (np.arange(len(w)), js[:, k]), ws[:, k] / top)
            self.mesh[m["name"]] = turn(self.view(a["POSITION"]).astype(float)), self.view(one["indices"]).reshape(-1, 3).astype(int), w

    def view(self, i):
        a = self.j["accessors"][i]; v = self.j["bufferViews"][a["bufferView"]]; kind = np.dtype(KIND[a["componentType"]]); n = WIDE[a["type"]]
        return np.ndarray((a["count"], n), kind, self.raw, self.at + v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride") or kind.itemsize * n, kind.itemsize))


def turn(p):      # y가 위인 좌표를 z가 위인 좌표로
    return np.stack([p[..., 0], -p[..., 2], p[..., 1]], -1)


def back(p):
    return np.stack([p[..., 0], p[..., 2], -p[..., 1]], -1)


def ring_faces(n, m, close=False):
    return np.array([[j + i * m, j + (i + 1) % n * m, (j + 1) % m + (i + 1) % n * m, (j + 1) % m + i * m] for i in range(n if close else n - 1) for j in range(m)])


def cape(path):
    who = os.path.basename(path)[:-4]; m = Model(path); rng = np.random.default_rng(zlib.crc32(who.encode()))
    nk, hip = m.joint["neck"], m.joint["hips"]; size = (nk[2] - hip[2]) / .50
    parts = [m.mesh[n] for n in UNDER if n in m.mesh]; head = m.mesh["skin_head"]; low_ = head[0][head[1]][:, :, 2].max(1) < nk[2] + .06 * size
    P0 = [p for p, _, _ in parts] + [head[0]]; F0, k = [], 0
    for (p, f, _) in parts: F0.append(f + k); k += len(p)
    F0.append(head[1][low_] + k); V, F = np.concatenate(P0), np.concatenate(F0)
    if "cloth__veil" in m.mesh:       # 머릿수건의 자락은 덮개 밑에 넣는다
        p, f, _ = m.mesh["cloth__veil"]; f = f[p[f][:, :, 2].max(1) < nk[2] + .03 * size]; F = np.concatenate([F, f + len(V)]); V = np.concatenate([V, p])
    t = BVHTree.FromPolygons(V.tolist(), F.tolist())
    C = nk + np.array([0, .005, -.15]) * size; nz = 80; g = np.linspace(0, 2 * np.pi, NX, endpoint=False); D = np.stack([np.sin(g), -np.cos(g), 0 * g], -1); po = np.linspace(.12, 2.75, nz)
    R = np.full((nz, NX), np.nan); far = .75 * size
    for i, q in enumerate(po):
        for j in range(NX):
            x = D[j] * np.sin(q) + UP * np.cos(q); h = t.ray_cast(Vector(C + x * far), Vector(-x), far - .01); R[i, j] = far - h[3] if h[0] is not None else np.nan
    for j in range(NX): ok = ~np.isnan(R[:, j]); R[:, j] = np.interp(po, po[ok], R[ok, j])
    S = gaussian_filter(grey_dilation(R, (3, 3), mode=("nearest", "wrap")), (1.4, 2.2), mode=("nearest", "wrap")); S = np.maximum(S, R + .002); S = gaussian_filter(S, (.8, 1.0), mode=("nearest", "wrap")) + .013
    side, rear, front = np.abs(np.sin(g)), np.clip(-np.cos(g), 0, 1), np.clip(np.cos(g), 0, 1); wide = .008 + .008 * front ** 2
    low = nk[2] - size * DEEP * (.235 + .015 * side ** 2 + .075 * rear ** 1.5 + .020 * front ** 4) + .005 * np.sin(g * 5 + rng.uniform(0, 6))
    RH, Z = S * np.sin(po)[:, None], C[2] + S * np.cos(po)[:, None]
    for i in range(1, nz): RH[i] = np.where(Z[i] < nk[2] - .02, np.maximum(RH[i], RH[i - 1] - .12 * np.maximum(Z[i - 1] - Z[i], 0)), RH[i])
    A0, A1 = np.zeros(NX), np.zeros(NX)
    for j in range(NX):
        rh, z = RH[:, j], Z[:, j]; near = np.where(z < nk[2] + .058 * size)[0][0]; goal = min(rh[near], .078 * size) + wide[j]; k = np.where(rh > goal)[0]      # 어깨가 높은 옆쪽에서도 깃은 목에 붙는다
        k = max((k[0] if len(k) else near + 2) - 1, 0); A0[j] = k + np.clip((goal - rh[k]) / (abs(rh[k + 1] - rh[k]) + 1e-9), 0, 1)
        k = np.where(z < low[j])[0]; k = k[0] - 1 if len(k) else nz - 2; A1[j] = k + np.clip((low[j] - z[k]) / (z[k + 1] - z[k] - 1e-9), 0, 1)
    A0, A1 = gaussian_filter1d(A0, 2.5, mode="wrap"), gaussian_filter1d(A1, 1.2, mode="wrap"); P = np.zeros((N1, NX, 3))
    for j in range(NX):
        f = np.linspace(A0[j], A1[j], 160); rr, zz = np.interp(f, np.arange(nz), RH[:, j]), np.interp(f, np.arange(nz), Z[:, j]); L = np.r_[0, np.cumsum(np.hypot(np.diff(rr), np.diff(zz)))]; e = np.linspace(0, L[-1], N1); P[:, j] = C * [1, 1, 0] + D[j] * np.interp(e, L, rr)[:, None] + UP * np.interp(e, L, zz)[:, None]
    P = gaussian_filter(P, (.6, .8, 0), mode=("nearest", "wrap", "nearest"))

    def normals(P):
        n = np.cross(np.gradient(P, axis=0), np.roll(P, -1, 1) - np.roll(P, 1, 1)); n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9; return n if (n * D).sum() > 0 else -n
    N = normals(P); dep = np.linspace(0, 1, N1)[:, None]; a = rng.uniform(0, 6, 3)
    wave = np.sin(g * 11 + a[0] + 1.6 * np.sin(g * 3 + a[1])) * .0080 + np.sin(g * 7 + a[2] + dep * 1.2) * .0065
    P = P + N * (dep ** 1.2 * (wave + .013))[..., None]; N = normals(P)
    if LONG:      # 자락을 무릎께까지 늘어뜨린다. 내려갈수록 주름이 깊다
        k = np.linspace(0, 1, 27)[1:, None]; fold = np.sin(g * 11 + a[0] + 1.6 * np.sin(g * 3 + a[1])) * .034 + np.sin(g * 5 + a[2]) * .020
        P = np.concatenate([P, P[-1][None] - UP * (LONG * k)[..., None] + D[None] * (.03 * k + fold[None] * k ** .8 - .02 * np.sin(k * np.pi))[..., None]]); N = normals(P)
    # 자락의 두께: 밖으로 도톰하게 말아 안으로 접는다
    e = P[-3] - P[-1]; e = e / np.linalg.norm(e, axis=-1, keepdims=True); rim = np.stack([P[-1], P[-1] - e * .005 - N[-1] * .004, P[-1] - N[-1] * .010, P[-1] - N[-1] * .011 + e * .030]); Q = np.concatenate([P, rim[1:]]); arc = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=-1).mean(1))]; around = np.linspace(0, np.linalg.norm(np.diff(P[-1], axis=0), axis=1).sum(), NX + 1)
    out = [grid(Q, arc, around, lambda c: c * [1, 1, 0] + [0, 0, 0], C)]
    # 목을 두르는 깃
    L = np.r_[[np.zeros(NX)], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=-1), 0)]; ph = np.linspace(0, 2 * np.pi, KNOT, endpoint=False); G = np.zeros((KNOT, NX, 3)); b = gaussian_filter1d(rear, 3, mode="wrap"); w1 = .004 * np.sin(g * 5 + a[0]) + .003 * np.sin(g * 9 + a[1]); mid = np.zeros((NX, 3))
    for j in range(NX):
        s = .020 + .018 * b[j]; at = lambda M: np.array([np.interp(s, L[:, j], M[:, j, q]) for q in range(3)]); c, n = at(P), at(N); n = n / np.linalg.norm(n); tg = np.cross(n, np.cross(D[j], UP)); tg /= np.linalg.norm(tg); tg = tg if tg[2] < 0 else -tg
        al, th = (.032 + .010 * b[j] + w1[j] * .6) * size ** .5, (.021 + .005 * b[j] + w1[j] * .4) * size ** .5; fold = 1 + .10 * np.sin(ph * 3 + g[j] * 4 + 1.5 * np.sin(g[j] * 3 + a[2])) * np.clip(np.sin(ph) + .3, 0, 1); mid[j] = c + n * th * .7
        G[:, j] = mid[j] + np.outer(np.cos(ph) * al * fold, tg) + np.outer(np.sin(ph) * th * fold, n)
    G = gaussian_filter(G, (.4, .8, 0), mode=("wrap", "wrap", "nearest")); G = np.concatenate([G, G[:1]]); out.append(grid(G, np.arange(KNOT + 1) * .011, np.arange(NX + 1) * .0072, None, None, G[:-1].mean(0)))
    # 무게는 밑의 옷을 따른다. 어깨 덮개는 팔꿈치 아래를 모른다
    U = np.concatenate([p for p, _, _ in parts]); W = np.concatenate([w for _, _, w in parts]).copy(); names = m.names
    bad = [i for i, n in enumerate(names) if any(k in n for k in ("elbow", "hand", "thumb", "index", "middle", "ring", "pinky"))]
    for i in bad: W[:, names.index(names[i].split("_")[0] + "_arm")] += W[:, i]; W[:, i] = 0
    arrays = {"p": [], "n": [], "uv": [], "f": [], "c": []}; k = 0
    for i, (p, n, uv, f) in enumerate(out):
        arrays["p"].append(p); arrays["n"].append(n); arrays["uv"].append(uv); arrays["f"].append(f + k); arrays["c"].append(np.full(len(p), i)); k += len(p)
    p, n, uv, f, c = (np.concatenate(arrays[q]) for q in ("p", "n", "uv", "f", "c"))
    w = drape(p, U, W); q = np.round(p, 4); _, inv = np.unique(q, axis=0, return_inverse=True)
    best = np.argsort(-w, 1)[:, :4]; kept = np.take_along_axis(w, best, 1); kept /= kept.sum(1, keepdims=True)
    if LONG:
        who = "long"
    low_shade = np.where(c == 0, 1 - .45 * np.exp(-((p[:, 2] - (nk[2] + .01)) / .035) ** 2), 1 - .35 * smooth(.2, -.6, n[:, 2]))    # 깃 밑의 그늘
    if LONG:
        for i, name in enumerate(("long", "long_collar")):
            on = c == i; f1 = f[on[f[:, 0]]] - np.where(on)[0][0]; json.dump({"who": name, "p": back(p[on]).round(5).ravel().tolist(), "n": back(n[on]).round(4).ravel().tolist(), "uv": uv[on].round(4).ravel().tolist(), "f": f1[:, ::-1].ravel().tolist(), "ao": low_shade[on].round(3).tolist(), "b": [0] * int(on.sum() * 4), "w": [1., 0., 0., 0.] * int(on.sum())}, open(f"{sys.argv[1]}/{name}.json", "w"))
        return
    json.dump({"who": who, "p": back(p).round(5).ravel().tolist(), "n": back(n).round(4).ravel().tolist(), "uv": uv.round(4).ravel().tolist(), "f": f[:, ::-1].ravel().tolist(), "ao": low_shade.round(3).tolist(), "b": best.ravel().tolist(), "w": kept.round(4).ravel().tolist()}, open(f"{sys.argv[1]}/{who}.json", "w"))
    print(who, "size", round(size, 2), "tris", len(f), "long", round(P[-1, :, 2].min() - nk[2], 3))


def grid(Q, arc, around, _, middle, axis=None):
    """점의 그물을 이음매가 갈라진 삼각형으로. 법선은 바깥을 본다"""
    n1, nx = Q.shape[:2]; W = np.concatenate([Q, Q[:, :1]], 1)
    closed = np.allclose(Q[0], Q[-1]); du = np.gradient(Q, axis=0)
    if closed: du[0] = du[-1] = Q[1] - Q[-2]
    n = np.cross(du, np.roll(Q, -1, 1) - np.roll(Q, 1, 1)); n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
    want = Q - (axis[None] if axis is not None else middle); flip = (n * want).sum() < 0; n = -n if flip else n; N = np.concatenate([n, n[:, :1]], 1); uv = np.stack(np.meshgrid(around, arc), -1)
    i = np.arange(n1 * (nx + 1)).reshape(n1, nx + 1); a, b, c, d = i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]; f = np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([a, c, d], -1).reshape(-1, 3)])
    P = W.reshape(-1, 3); face = np.cross(P[f[:, 1]] - P[f[:, 0]], P[f[:, 2]] - P[f[:, 0]]); f = f[:, ::-1] if (face * N.reshape(-1, 3)[f[:, 0]]).sum() < 0 else f
    return P, N.reshape(-1, 3), uv.reshape(-1, 2), f


os.makedirs(sys.argv[1], exist_ok=True)
for path in sys.argv[2:]:
    cape(path)
