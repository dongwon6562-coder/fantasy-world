"""양: 산양(ibex.py)처럼 암사슴(doe.glb)의 얼굴과 다리를 짧고 다부지게 바꾸고, 몸통은 새로 빚은 두툼한 양털로 덮는다.

/root/gv/bin/python sheep.py ../../game/beasts/models/doe.glb <작업 폴더>        그다음 wolf_build.py <작업 폴더> ../../game/beasts/models/sheep.glb
"coat_wool"의 UV와 UV2에는 쉬는 자세의 자리(x, y)와 (z, 가림)를 넣어, wool.gdshader가 이음매 없이 털을 그린다. "antler"는 숫양만 보여 준다.
"""
import json
import struct
import sys

import numpy as np

from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

from kit import C, Kit, linear, noise, norm, step

SRC, B = sys.argv[1:3]
raw = open(SRC, "rb").read(); n = struct.unpack("<I", raw[12:16])[0]; G = json.loads(raw[20:20 + n]); BIN = raw[28 + n:]
KIND = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}; WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def get(i):
    a = G["accessors"][i]; b = G["bufferViews"][a["bufferView"]]; t = KIND[a["componentType"]]; k = WIDE[a["type"]]; at = b.get("byteOffset", 0) + a.get("byteOffset", 0); wide = b.get("byteStride", 0) or k * t().itemsize
    d = np.lib.stride_tricks.as_strided(np.frombuffer(BIN, np.uint8)[at:], (a["count"], wide), (wide, 1))[:, :k * t().itemsize].copy().view(t).reshape(-1, k); return d / np.iinfo(t).max if a.get("normalized") else d


skin = G["skins"][0]; names = [G["nodes"][j]["name"] for j in skin["joints"]]; bind = get(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1); P = {k: np.linalg.inv(m)[:3, 3] for k, m in zip(names, bind)}
up = {}
for j in skin["joints"]:
    for c in G["nodes"][j].get("children", []): up[G["nodes"][c]["name"]] = G["nodes"][j]["name"]
J = [(k, P[k], up.get(k)) for k in sorted(names, key=lambda k: (lambda d: d(d, k))(lambda d, x: 0 if x not in up else 1 + d(d, up[x])))]
NEXT = {"root": "spine_1", "spine_1": "spine_2", "spine_2": "chest", "chest": "neck_1", "neck_1": "neck_2", "neck_2": "head"}
for a, b in (("arm", "forearm"), ("forearm", "wrist"), ("wrist", "paw"), ("paw", "ftoe"), ("thigh", "shin"), ("shin", "hock"), ("hock", "foot"), ("foot", "htoe")):
    for s in "lr": NEXT[f"{a}_{s}"] = f"{b}_{s}"


def stretch(k, long, wide):
    """그 뼈를 따라 long배, 둘레로 wide배"""
    t = norm(P[NEXT[k]] - P[k]) if k in NEXT else C(0, 0, 1); return np.eye(3) * wide + np.outer(t, t) * (long - wide)


def lop(k):
    """양의 귀는 옆으로 누워 처진다"""
    g = 1 if k.endswith("l") else -1; a = np.radians(-62) * g; c, s = np.cos(a), np.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]]) * .74


def shape(front, back):
    S = {}
    for k in names:
        base = k[:-2] if k[-2:] in ("_l", "_r") else k
        S[k] = {"root": np.diag([1.34, 1.20, .92]), "spine_1": np.diag([1.38, 1.22, .92]), "spine_2": np.diag([1.38, 1.24, .92]), "chest": np.diag([1.40, 1.22, .95]), "scapula": np.diag([1.30, 1.10, 1.]), "head": np.diag([1.34, 1.16, .80]), "jaw": np.diag([1.20, 1.15, .84])}.get(base)
        if S[k] is None:
            S[k] = stretch(k, .62, 1.35) if base.startswith("neck") else lop(k) if base.startswith("ear") else np.diag([1.2, .7, .9]) if base.startswith("tail") else \
                stretch(k, front, 1.30) if base in ("arm", "forearm", "wrist") else stretch(k, back, 1.30) if base in ("thigh", "shin", "hock") else np.diag([1.45, 1., 1.25])
    Q = {}
    for k, p, u in J: Q[k] = p if u is None else Q[u] + S[u] @ (p - P[u])
    return S, Q


back = .60
for _ in range(30):            # 네 발이 같은 땅을 딛게 다리의 길이를 맞춘다
    front = .60
    for _ in range(30): S, Q = shape(front, back); front -= (Q["paw_l"][1] - Q["foot_l"][1] - (P["paw_l"][1] - P["foot_l"][1])) * -.8 if False else 0; front += (Q["paw_l"][1] - Q["foot_l"][1]) * .8
    break
S, Q = shape(front, back); drop = Q["ftoe_l"][1] - .018; Q = {k: q - C(0, drop, 0) for k, q in Q.items()}; mid = (Q["paw_l"][2] + Q["foot_l"][2]) / 2; was = (P["paw_l"][2] + P["foot_l"][2]) / 2; Q = {k: q + C(0, 0, was - mid) for k, q in Q.items()}
print("앞다리", round(front, 3), "어깨", Q["chest"].round(3), "머리", Q["head"].round(3), "발", Q["ftoe_l"].round(3), Q["htoe_l"].round(3))
K = Kit([(k, Q[k], u) for k, _, u in J], {}, {"*": .02}); M, A, A0 = np.stack([S[k] for k in names]), np.stack([Q[k] for k in names]), np.stack([P[k] for k in names]); order = [names.index(k) for k in K.names]

# ---------- 양털: 통 모양을 부드럽게 이어 붙이고 뭉친 털의 울퉁불퉁한 결을 새긴다 ----------
q = lambda k, x=0., y=0., z=0.: Q[k] + C(x, y, z)
LIMB = [(q("root", 0, -.075, -.07), q("spine_2", 0, -.095, 0), .245, .262), (q("spine_2", 0, -.095, 0), q("chest", 0, -.075, .02), .262, .248), (q("chest", 0, -.02, .02), q("neck_1", 0, .0, .02), .205, .175), (q("neck_1", 0, -.01, .02), q("neck_2", 0, .0, 0), .168, .140), (q("neck_2", 0, .01, 0), q("head", 0, .035, -.035), .135, .096), (q("head", 0, .05, -.03), q("head", 0, .085, .035), .066, .052),
        (q("tail_0", 0, -.03, .02), q("tail_0", 0, -.24, -.050), .060, .038)]
for g in "lr": LIMB += [(Q[f"thigh_{g}"] + C(0, .02, -.01), Q[f"thigh_{g}"] * .35 + Q[f"shin_{g}"] * .65, .165, .085), (Q[f"arm_{g}"] + C(0, .03, 0), Q[f"arm_{g}"] * .35 + Q[f"forearm_{g}"] * .65, .140, .074)]


def fleece(p):
    D = []
    for a, b, r0, r1 in LIMB:
        ab = b - a; t = np.clip((p - a) @ ab / (ab @ ab + 1e-9), 0, 1); D.append(np.linalg.norm(p - a - t[:, None] * ab, axis=1) - (r0 + (r1 - r0) * t))
    D = np.stack(D); k = .035; return -k * np.log(np.exp(-D / k).sum(0))


ws = np.concatenate([np.stack([a, b]) for a, b, _, _ in LIMB]); lo, hi = ws.min(0) - .27, ws.max(0) + .27; h = .019; dims = np.ceil((hi - lo) / h).astype(int); grid = np.stack(np.meshgrid(*[lo[i] + np.arange(dims[i]) * h for i in range(3)], indexing="ij"), -1).reshape(-1, 3)
field = np.concatenate([fleece(c) for c in np.array_split(grid, 40)]); near = np.abs(field) < .09
sv, _, _, _ = marching_cubes(field.reshape(dims), 0, spacing=(h, h, h)); sv += lo; rng = np.random.default_rng(7); seeds = []
for p in rng.permutation(sv):          # 털 뭉치의 한가운데
    if len(seeds) < 1 or len(seeds) < 1500 and np.min(np.linalg.norm(np.array(seeds) - p, axis=1)) > .034: seeds.append(p)
tree = cKDTree(np.array(seeds)); dd, _ = tree.query(grid[near], k=2); lump = np.clip((dd[:, 1] - dd[:, 0]) / .034, 0, 1) ** .6; sag = 1 + .5 * step(.1, -.1, grid[near, 1] - Q["root"][1] + .1); field[near] -= (lump * .020 - .008) * sag + .012 * noise(grid[near], 7)
v, f, _, _ = marching_cubes(field.reshape(dims), 0, spacing=(h, h, h)); v += lo; fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); nn = np.zeros_like(v); [np.add.at(nn, f[:, i], fn) for i in range(3)]; nn = norm(nn); e = .004; grad = np.stack([fleece(v + np.eye(3)[i] * e) - fleece(v - np.eye(3)[i] * e) for i in range(3)], -1); nn *= np.sign((nn * grad).sum(1).sum() or 1)
dd, _ = tree.query(v, k=2); crease = np.clip((dd[:, 1] - dd[:, 0]) / .030, 0, 1); shade_ = (.42 + .58 * crease ** .7) * (.72 + .28 * step(-.9, .3, nn[:, 1]))
WV, WF, WN, WA = v, f, nn, shade_

skin_v, skin_w, parts = [], [], []
for node in G["nodes"]:
    if "mesh" not in node: continue
    key = node["name"]
    for pr in G["meshes"][node["mesh"]]["primitives"]:
        a = pr["attributes"]; v, nn, uv, c = get(a["POSITION"]).astype(float), get(a["NORMAL"]).astype(float), get(a["TEXCOORD_0"]).astype(float), get(a["COLOR_0"]).astype(float); w = np.zeros((len(v), len(names))); np.add.at(w, (np.arange(len(v))[:, None], get(a["JOINTS_0"]).astype(int)), get(a["WEIGHTS_0"]).astype(float))
        rel = v[:, None] - A0[None]; new = np.einsum("vb,vbi->vi", w, A[None] + np.einsum("bij,vbj->vbi", M, rel)); nn = norm(np.einsum("vb,bij,vj->vi", w, np.linalg.inv(M).transpose(0, 2, 1), nn)); f = get(pr["indices"]).reshape(-1, 3)
        if key == "coat_body": skin_v.append(new); skin_w.append(w)
        deep = fleece(new); gone = (deep[f] < (-.016 if key.startswith("coat") else -.002)).all(1) if key != "eye" else np.zeros(len(f), bool)      # 양털 속에 묻힌 살과 털은 뺀다
        f = f[~gone]; use = np.unique(f); back_ = np.zeros(len(v), int); back_[use] = np.arange(len(use)); f = back_[f]; new, nn, uv, c, w = new[use], nn[use], uv[use], c[use], w[use]
        if key.startswith("fur"): c[:, :3] = (np.clip(c[:, :3] @ C(.30, .55, .15), 0, None) ** .72 * .75)[:, None] * C(.30, .255, .22)
        K.parts.setdefault(key, [[], [], [], [], [], [], 0]); o = K.parts[key]
        for i, x in enumerate((new, f + o[6], uv, nn, c if c.shape[1] == 4 else np.c_[c, np.ones(len(c))], w[:, order])): o[i].append(x)
        o[6] += len(new)
skin_v, skin_w = np.concatenate(skin_v), np.concatenate(skin_w); dist, at = cKDTree(skin_v).query(WV, k=12); g = 1 / (dist + .01) ** 2; WW = np.einsum("vk,vkb->vb", g / g.sum(1, keepdims=True), skin_w[at])
hd = step(-.01, .03, WV[:, 2] - Q["head"][2] + .05) * step(-.03, .02, WV[:, 1] - Q["head"][1]); one = np.eye(len(names))[names.index("head")]; WW = WW * (1 - hd)[:, None] + hd[:, None] * one
for s in "lr": WW[:, names.index("head")] += WW[:, names.index(f"ear_{s}")]; WW[:, names.index(f"ear_{s}")] = 0
WW = Kit.spread(WV, WF, WW, 10); W = WW[:, order]
K.solid("coat_wool", WV, WF, WN, np.c_[np.repeat(WA[:, None], 3, 1), np.ones(len(WV))], W, WV[:, :2])

# ---------- 털 뭉치의 겉으로 삐져나온 곱슬 올 ----------
p, n, ao, rig = K.scatter(WV, WF, WN, lambda m: np.full(len(m), .13), (WA[:, None], W)); ao = ao[:, 0]; k = len(p); L = K.rng.uniform(.020, .036, k); t = norm(np.cross(n, K.rng.normal(0, 1, (k, 3)))); b = np.cross(n, t); s = np.linspace(0, 1, 4); turn = K.rng.uniform(2.4, 4.4, k)[:, None] * s; rad = (L * .30)[:, None]
path = p[:, None] - n[:, None] * .004 + n[:, None] * (s * L[:, None] * .75)[..., None] + t[:, None] * (np.sin(turn) * rad)[..., None] + b[:, None] * ((1 - np.cos(turn)) * rad)[..., None]
K.ribbons("fur_wool", p, n, None, L, K.rng.uniform(.013, .021, k), None, np.tile(linear(C(.80, .75, .65)), (k, 1)) * (.55 + .45 * ao)[:, None], np.zeros(k), rig, 3, path=path, thin=.45)

# ---------- 숫양의 말린 뿔 ----------
for g in (1, -1):
    k, m = 110, 12; s = np.linspace(0, 1, k); ang = np.radians(100) + s * np.radians(430); R = .105 * (1 - .52 * s); mid_ = Q["head"] + C(.060, .050, -.030); p = np.stack([mid_[0] + .115 * s ** 1.3, mid_[1] + np.sin(ang) * R, mid_[2] + .02 + np.cos(ang) * R], -1); way = norm(np.gradient(p, axis=0)); r = .030 * (1 - s ** 1.4 * .86)
    side = norm(p - (mid_ + C(0, 0, .02)) * C(0, 1, 1) - p * C(1, 0, 0)); side = norm(side - way * (side * way).sum(1, keepdims=True)); wide = np.cross(side, way); th = np.arange(m) / m * 2 * np.pi; ring = (np.maximum(0, np.cos(s * 26 * 2 * np.pi)) ** 2) * step(1., .8, s); rad = r[:, None] * (1 + .12 * ring[:, None])
    v = (p[:, None] + side[:, None] * (np.cos(th)[None] * rad)[..., None] + wide[:, None] * (np.sin(th)[None] * rad * 1.15)[..., None]).reshape(-1, 3); qd = np.arange(k * m).reshape(k, m); r_ = np.roll(qd, -1, 1); f = np.concatenate([np.stack([qd[:-1], r_[:-1], r_[1:]], -1).reshape(-1, 3), np.stack([qd[:-1], r_[1:], qd[1:]], -1).reshape(-1, 3)])
    nn = norm(v - np.repeat(p, m, 0)); c = np.repeat(.78 + .30 * ring, m)[:, None] * np.repeat(np.linspace(.8, 1.05, k), m)[:, None]; K.solid("antler", v * C(g, 1, 1), f, nn * C(g, 1, 1), np.c_[c * C(1., .93, .82), np.zeros(len(v))], K.one(len(v), "head"), np.stack([np.repeat(s * 3, m), np.tile(th / 6.283 * .5, k)], -1))
K.save(f"{B}/parts.npz"); z = dict(np.load(f"{B}/parts.npz")); z["coat_wool/u2"] = np.stack([WV[:, 2], WA], -1); np.savez(f"{B}/parts.npz", **z)
