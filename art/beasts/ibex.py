"""산양: 이미 만든 암사슴(doe.glb)의 살과 털을 뼈마다 늘이고 줄여 다부진 몸으로 바꾸고, 마디진 큰 뿔과 턱수염을 새로 붙인다.

/root/gv/bin/python ibex.py ../../game/beasts/models/doe.glb <작업 폴더>        그다음 wolf_build.py <작업 폴더> ../../game/beasts/models/ibex.glb
"antler"는 숫양의 큰 뿔, "antler_small"은 암양의 짧은 뿔이다. 게임이 하나만 보여 준다.
"""
import json
import struct
import sys

import numpy as np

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


def shape(front, back):
    S = {}
    for k in names:
        base = k[:-2] if k[-2:] in ("_l", "_r") else k
        S[k] = {"root": np.diag([1.34, 1.20, .92]), "spine_1": np.diag([1.38, 1.22, .92]), "spine_2": np.diag([1.38, 1.24, .92]), "chest": np.diag([1.40, 1.22, .95]), "scapula": np.diag([1.30, 1.10, 1.]), "head": np.diag([1.20, 1.10, .84]), "jaw": np.diag([1.20, 1.15, .84])}.get(base)
        if S[k] is None:
            S[k] = stretch(k, .74, 1.55) if base.startswith("neck") else np.eye(3) * .8 if base.startswith("ear") else np.diag([1.2, .7, .9]) if base.startswith("tail") else \
                stretch(k, front, 1.42) if base in ("arm", "forearm", "wrist") else stretch(k, back, 1.40) if base in ("thigh", "shin", "hock") else np.diag([1.45, 1., 1.25])
    Q = {}
    for k, p, u in J: Q[k] = p if u is None else Q[u] + S[u] @ (p - P[u])
    return S, Q


back = .74
for _ in range(30):            # 네 발이 같은 땅을 딛게 다리의 길이를 맞춘다
    front = .74
    for _ in range(30): S, Q = shape(front, back); front -= (Q["paw_l"][1] - Q["foot_l"][1] - (P["paw_l"][1] - P["foot_l"][1])) * -.8 if False else 0; front += (Q["paw_l"][1] - Q["foot_l"][1]) * .8
    break
S, Q = shape(front, back); drop = Q["ftoe_l"][1] - .018; Q = {k: q - C(0, drop, 0) for k, q in Q.items()}; mid = (Q["paw_l"][2] + Q["foot_l"][2]) / 2; was = (P["paw_l"][2] + P["foot_l"][2]) / 2; Q = {k: q + C(0, 0, was - mid) for k, q in Q.items()}
print("앞다리", round(front, 3), "어깨", Q["chest"].round(3), "머리", Q["head"].round(3), "발", Q["ftoe_l"].round(3), Q["htoe_l"].round(3))
K = Kit([(k, Q[k], u) for k, _, u in J], {}, {"*": .02}); M, A, A0 = np.stack([S[k] for k in names]), np.stack([Q[k] for k in names]), np.stack([P[k] for k in names]); order = [names.index(k) for k in K.names]
for node in G["nodes"]:
    if "mesh" not in node: continue
    key = node["name"]; o = [[], [], [], [], [], [], 0]
    for pr in G["meshes"][node["mesh"]]["primitives"]:
        a = pr["attributes"]; v, nn, uv, c = get(a["POSITION"]).astype(float), get(a["NORMAL"]).astype(float), get(a["TEXCOORD_0"]).astype(float), get(a["COLOR_0"]).astype(float); w = np.zeros((len(v), len(names))); np.add.at(w, (np.arange(len(v))[:, None], get(a["JOINTS_0"]).astype(int)), get(a["WEIGHTS_0"]).astype(float))
        rel = v[:, None] - A0[None]; new = np.einsum("vb,vbi->vi", w, A[None] + np.einsum("bij,vbj->vbi", M, rel)); nn = norm(np.einsum("vb,bij,vj->vi", w, np.linalg.inv(M).transpose(0, 2, 1), nn)); f = get(pr["indices"]).reshape(-1, 3)
        # 털빛: 등은 회갈색, 등줄기와 다리는 짙고, 배와 엉덩이 안쪽은 밝다
        leg = step(.46, .30, new[:, 1]) * (np.abs(new[:, 0]) > .02); ridge = step(.035, .012, np.abs(new[:, 0])) * step(.72, .80, new[:, 1]) * (new[:, 2] < Q["neck_2"][2]); belly = step(.52, .45, new[:, 1]) * (1 - leg) * (np.abs(new[:, 2]) < .35); hd = w[:, names.index("head")] + w[:, names.index("jaw")]
        flank = step(.62, .54, new[:, 1]) * (1 - belly) * (1 - leg)
        if key.startswith("fur"):
            c[:, :3] = (np.clip(c[:, :3] @ C(.30, .55, .15), 0, None) ** .72 * .75)[:, None] * C(.88, .66, .47)      # 살갗을 물들이는 셈(coat.gdshaderinc의 wash)과 같아야 얼룩지지 않는다
        dark = 1 - .62 * leg - .50 * ridge - .28 * flank - .25 * step(.35, .8, hd) * step(Q["head"][2] + .10, Q["head"][2] + .17, new[:, 2])
        if key.startswith("fur"): dark = .55 + .45 * dark
        c[:, :3] = c[:, :3] * dark[:, None] * (1 + (.12 if key.startswith("fur") else .55) * belly)[:, None] * (1 + .10 * noise(new, 9)[:, None])
        if key == "eye": c = get(a["COLOR_0"]).astype(float)
        for i, x in enumerate((new, f + o[6], uv, nn, c if c.shape[1] == 4 else np.c_[c, np.ones(len(c))], w[:, order])): o[i].append(x)
        o[6] += len(v)
    K.parts[key] = o

# ---------- 뿔: 뒤로 크게 휘고, 앞쪽에 마디가 불거진다 ----------
def horn(name, long, thick, turn, knots):
    top = Q["head"] + C(0, .085, .035)
    for g in (1, -1):
        k, m = 96, 12; s = np.linspace(0, 1, k); ang = np.radians(68) + s * turn; way = np.stack([np.full(k, .16) + .20 * s, np.sin(ang), np.cos(ang)], -1); way = norm(way); p = np.cumsum(way, 0) * long / k + top + C(.040, 0, 0); r = thick * (1 - s ** 1.6 * .82) * (1 - .9 * step(.95, 1.0, s))
        side = norm(np.cross(way, C(1, 0, 0))); wide = norm(np.cross(side, way)); th = np.arange(m) / m * 2 * np.pi; bump = (np.maximum(0, np.cos(s * knots * 2 * np.pi)) ** 3) * step(1., .85, s) * step(0, .05, s)
        face = np.maximum(0, np.cos(th)); rad = r[:, None] * (1 + .10 * np.cos(th * 2)[None]) * (1 + .30 * bump[:, None] * face[None] ** 1.5); front = side if (side[0] @ C(0, 0, 1)) > 0 else -side
        v = p[:, None] + front[:, None] * (np.cos(th)[None] * rad * 1.22)[..., None] + wide[:, None] * (np.sin(th)[None] * rad * .86)[..., None]; q = np.arange(k * m).reshape(k, m); r_ = np.roll(q, -1, 1); f = np.concatenate([np.stack([q[:-1], r_[:-1], r_[1:]], -1).reshape(-1, 3), np.stack([q[:-1], r_[1:], q[1:]], -1).reshape(-1, 3)])
        v = v.reshape(-1, 3); fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); nn = np.zeros_like(v); [np.add.at(nn, f[:, i], fn) for i in range(3)]; nn = norm(nn); nn *= np.sign((nn * (v - np.repeat(p, m, 0))).sum(1))[:, None]
        c = (.80 + .30 * bump[:, None] * face[None] - .25 * (np.maximum(0, -np.cos(s * knots * 2 * np.pi)) ** 2)[:, None] * face[None]).reshape(-1, 1) * np.repeat(np.linspace(1.0, .62, k), m)[:, None]; uv = np.stack([np.repeat(s * 3, m), np.tile(th / 6.283 * .5, k)], -1)
        K.solid(name, v * C(g, 1, 1), f, nn * C(g, 1, 1), np.c_[c * C(1., .93, .82), np.zeros(len(v))], K.one(len(v), "head"), uv)


horn("antler", .78, .036, np.radians(128), 11)
horn("antler_small", .24, .017, np.radians(52), 6)

# ---------- 턱수염 ----------
k = 420; at = Q["jaw"] + C(0, -.055, .085); root = at + K.rng.normal(0, 1, (k, 3)) * C(.014, .006, .030); L = K.rng.uniform(.09, .17, k); t = norm(np.c_[K.rng.normal(0, .12, k), -np.ones(k), K.rng.normal(-.18, .12, k)]); path = root[:, None] + t[:, None] * (np.linspace(0, 1, 5)[None, :, None] * L[:, None, None]); path[..., 2] -= np.linspace(0, 1, 5)[None] ** 2 * .03
K.ribbons("mane", root, norm(root - at + C(0, 0, .02)), None, L, K.rng.uniform(.005, .010, k), None, np.tile(linear(C(.27, .20, .15)), (k, 1)), np.zeros(k), K.one(k, "jaw"), 4, path=path, thin=.5)
K.save(f"{B}/parts.npz")
