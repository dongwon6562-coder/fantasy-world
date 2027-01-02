"""옛 전쟁의 들에 나오는 적을 빚는 데 같이 쓰는 것. 사람과 트롤의 모형에서 옷과 살을 가져와 성기게 하고, 뼈에 붙는 갑옷과 흙덩이, 풀과 뿌리를 더해
재질이 하나뿐인 한 덩어리로 잇는다. 여럿이 한꺼번에 싸우므로 한 사람을 한 번에 그린다.

UV.x 무엇으로 되었는가(STUFF의 차례), UV.y 저마다 다른 수, 정점 색: R 가림, G 녹이나 물든 정도, B 닳은 정도, CUSTOM0(UV3, UV4) 선 자세의 자리와 위를 보는 정도
"""
import json
import struct
import bpy
import numpy as np
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree
from scipy.spatial import cKDTree

STUFF = ["earth", "cloth", "linen", "iron", "leather", "root", "leaf", "petal", "ember", "bone", "hollow", "mail", "hide", "wood", "brass", "flag", "stone", "skin", "eye", "fur", "gourd", "straw"]
norm = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
ease = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
fbm = lambda p, s, o=3: np.array([noise.fractal(Vector(q) * s, .8, 2.1, o) for q in np.asarray(p, float).reshape(-1, 3)])
A = lambda *k: np.array(k, float)
KINDS, WIDTH = {5120: "i1", 5121: "u1", 5122: "i2", 5123: "u2", 5125: "u4", 5126: "f4"}, dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)


class Base:
    """뼈대가 있는 모형 하나."""
    def __init__(self, path):
        b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; self.j = json.loads(b[20:20 + n]); self.d = b[28 + n:]
        s = self.j["skins"][0]; self.names = [self.j["nodes"][k]["name"] for k in s["joints"]]; self.ibm = self.get(s["inverseBindMatrices"])
        rest = np.linalg.inv(self.ibm.reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)); self.at = {k: r[:3, 3] for k, r in zip(self.names, rest)}
        self.parts = {}
        for m in self.j["meshes"]:
            V, J, W, F, o = [], [], [], [], 0
            for q in m["primitives"]:
                a = q["attributes"]
                if "JOINTS_0" not in a: break
                v = self.get(a["POSITION"]).astype(float); w = self.get(a["WEIGHTS_0"]).astype(float); w = w / w.sum(1, keepdims=True)
                V.append(v); W.append(w); J.append(self.get(a["JOINTS_0"]).astype(int)); F.append(self.get(q["indices"]).reshape(-1, 3).astype(int) + o); o += len(v)
            if V: self.parts[m["name"]] = tuple(np.concatenate(k) for k in (V, J, W, F))
        self.cloud = np.concatenate([p[0] for p in self.parts.values()]); self.cj = np.concatenate([p[1] for p in self.parts.values()]); self.cw = np.concatenate([p[2] for p in self.parts.values()]); self.tree = cKDTree(self.cloud)

    def get(self, i):
        a = self.j["accessors"][i]; v = self.j["bufferViews"][a["bufferView"]]; t = np.dtype(KINDS[a["componentType"]]); c = WIDTH[a["type"]]
        x = np.ndarray((a["count"], c), t, self.d, v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride", 0) or t.itemsize * c, t.itemsize)).copy()
        return x.astype(float) / np.iinfo(t).max if a.get("normalized") else x

    def bone(self, name): return self.names.index(name)

    def scale(self, by, move=None):
        """몸을 키운다. move는 키우기 전에 점을 옮기는 식(살을 찌우거나 턱을 내미는 데 쓴다)."""
        for k, (v, J, W, f) in self.parts.items(): self.parts[k] = ((v if move is None else move(v)) * by, J, W, f)
        self.at = {k: p * by for k, p in self.at.items()}; self.ibm = self.ibm.copy(); self.ibm[:, 12:15] *= by
        for i in self.j["skins"][0]["joints"]:
            if "translation" in self.j["nodes"][i]: self.j["nodes"][i]["translation"] = [q * by for q in self.j["nodes"][i]["translation"]]
        self.cloud = np.concatenate([p[0] for p in self.parts.values()]); self.tree = cKDTree(self.cloud); return self

    def nearest(self, p):
        """가장 가까운 살이나 옷의 뼈 무게."""
        _, k = self.tree.query(p); return self.cj[k], self.cw[k]


class Figure:
    """한 덩어리로 이을 조각들."""
    def __init__(self, base, seed=1): self.b = base; self.bits = []; self.rng = np.random.default_rng(seed)

    def add(self, v, f, stuff, bones=None, rust=.3, worn=.2, smooth=True, two=False):
        """bones: 뼈 이름, (뼈, 뼈, 몫), 또는 (J, W). 없으면 가까운 살을 따른다."""
        v = np.asarray(v, float); f = np.asarray(f, int)
        if f.shape[1] == 4: f = np.r_[f[:, [0, 1, 2]], f[:, [0, 2, 3]]]
        f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
        if bones is None: J, W = self.b.nearest(v)
        elif isinstance(bones, str): J, W = np.tile([self.b.bone(bones), 0, 0, 0], (len(v), 1)), np.tile([1., 0, 0, 0], (len(v), 1))
        elif len(bones) == 3: J, W = np.tile([self.b.bone(bones[0]), self.b.bone(bones[1]), 0, 0], (len(v), 1)), np.tile([1. - bones[2], bones[2], 0, 0], (len(v), 1))
        else: J, W = bones
        s = np.full(len(f), STUFF.index(stuff)) if isinstance(stuff, str) else np.asarray(stuff)
        self.bits.append([v, f, s, J, W, np.broadcast_to(np.asarray(rust, float), len(v)), np.broadcast_to(np.asarray(worn, float), len(v)), smooth, two])

    def wear(self, part, tris, stuff, lumps=0., size=14., swell=0., tear=None, move=None, rust=.3, worn=.15, only=None):
        """모형의 옷이나 살을 성기게 해서 입힌다. lumps 울퉁불퉁한 높이, tear(v)가 참인 데는 찢겨 나갔다. stuff는 이름이나 (면의 가운데 -> 이름 차례)."""
        many = [self.b.parts[k] for k in ([part] if isinstance(part, str) else part)]; o = np.cumsum([0] + [len(m[0]) for m in many]); v, J, W = (np.concatenate([m[k] for m in many]) for k in range(3)); f = np.concatenate([m[3] + a for m, a in zip(many, o)])
        if only is not None: f = f[only(v[f].mean(1))]
        key = np.round(v * 2e4).astype(np.int64); _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True); back = back.ravel(); v, J, W, f = v[first], J[first], W[first], back[f]
        f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
        me = bpy.data.meshes.new("x"); me.from_pydata(v.tolist(), [], f.tolist()); me.update(); ob = bpy.data.objects.new("x", me); bpy.context.scene.collection.objects.link(ob)
        if len(f) > tris: m = ob.modifiers.new("d", "DECIMATE"); m.ratio = tris / len(f)
        got = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); q = np.array([tuple(a.co) for a in got.vertices]); g = np.array([tuple(a.vertices) for a in got.polygons]); bpy.data.objects.remove(ob)
        _, k = cKDTree(v).query(q); J, W = J[k], W[k]; n = normals(q, g)
        if swell or lumps: q = q + n * (swell + (fbm(q, size) * lumps if lumps else np.zeros(len(q))))[:, None]
        if move is not None: q = move(q)
        if tear is not None: g = g[~tear(q[g].mean(1))]
        self.add(q, g, stuff if isinstance(stuff, str) else stuff(q[g].mean(1)), (J, W), rust, worn)

    def mirror(self, start):
        """start부터 더한 왼쪽 조각을 오른쪽에도 단다."""
        for v, f, s, J, W, r, w, sm, two in self.bits[start:]:
            names = self.b.names; to = np.array([names.index(n.replace("left_", "right_")) if n.startswith("left_") else k for k, n in enumerate(names)]); self.bits.append([v * [-1, 1, 1], f[:, ::-1], s, to[J], W, r, w, sm, two])

    def mesh(self, rays=36, far=.16):
        """가림을 재고 하나로 잇는다. 날카로운 모서리는 조각마다 나눈다."""
        V = np.concatenate([b[0] for b in self.bits]); off = np.cumsum([0] + [len(b[0]) for b in self.bits]); F = np.concatenate([b[1] + o for b, o in zip(self.bits, off)])
        S = np.concatenate([b[2] for b in self.bits]); solid = np.concatenate([np.full(len(b[1]), not b[8]) for b in self.bits]); bvh = BVHTree.FromPolygons([Vector(p) for p in V], F[solid].tolist())
        out = []
        for (v, f, s, J, W, r, w, sm, two) in self.bits:
            v2, f2, k = (v, f, np.arange(len(v))) if sm == "locks" else split(v, f, s, 38 if sm else 1); n = normals(v2, f2); t = np.zeros(len(v2)); t[f2.ravel()] = np.repeat(s, 3)
            out.append([v2, n, f2, t, J[k], W[k], r[k], w[k], np.full(len(v2), two), .42 + .58 * (np.arange(len(v2)) % 12 // 3) / 3 if sm == "locks" else np.full(len(v2), -1.)])
        off = np.cumsum([0] + [len(o[0]) for o in out]); F = np.concatenate([o[2] + k for o, k in zip(out, off)]); V, N, T, J, W, R, B, two, known = (np.concatenate([o[k] for o in out]) for k in (0, 1, 3, 4, 5, 6, 7, 8, 9))
        i = np.arange(rays) + .5; ph = np.arccos(np.sqrt(1 - i / rays)); th = np.pi * (1 + 5 ** .5) * i; H = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1); ao = np.ones(len(V))
        for a in range(len(V)):
            if known[a] >= 0: ao[a] = known[a]; continue          # 털 타래는 뿌리 쪽이 어둡다
            m = N[a]; x = np.cross(m, [0, 0, 1.] if abs(m[2]) < .9 else [1., 0, 0]); x /= np.linalg.norm(x) + 1e-9; D = H @ np.stack([x, np.cross(m, x), m]); p = Vector(V[a] + m * .003); ao[a] = 1 - np.mean([bvh.ray_cast(p, Vector(q), far)[0] is not None for q in D])
        lone = self.rng.random(4096)[(np.arange(len(V)) // 64) % 4096]
        return dict(v=V, n=N, f=F, uv=np.c_[(T + .5) / 32, lone], c=np.c_[ao, np.clip(R, 0, 1), np.clip(B, 0, 1), np.ones(len(V))], j=J, w=W)


def posed(base, bits, turns, move=(0, 0, 0)):
    """조각들을 자세에 맞춰 굳힌다. turns {뼈: [x, y, z도]}. 말에 앉은 사람처럼 스스로 움직이지 않을 것에 쓴다."""
    nodes = base.j["nodes"]; joints = base.j["skins"][0]["joints"]; up = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}; rest = {}
    M = {}
    def world(k):
        if k in M: return M[k]
        name = nodes[k].get("name"); p = up.get(k); at = base.at.get(name)
        if at is None: M[k] = np.eye(4) if p is None else world(p); return M[k]
        a = np.radians(turns.get(name, (0, 0, 0))); c, s = np.cos(a), np.sin(a); R = np.array([[c[2], -s[2], 0], [s[2], c[2], 0], [0, 0, 1]]) @ np.array([[c[1], 0, s[1]], [0, 1, 0], [-s[1], 0, c[1]]]) @ np.array([[1, 0, 0], [0, c[0], -s[0]], [0, s[0], c[0]]]); T = np.eye(4); T[:3, :3] = R; T[:3, 3] = at - R @ at; M[k] = (np.eye(4) if p is None else world(p)) @ T; return M[k]
    G = np.array([world(k) for k in joints]); out = []
    for v, f, s, J, W, r, w, sm, two in bits:
        q = np.einsum("nk,nkij->nij", W, G[J]); out.append([np.einsum("nij,nj->ni", q[:, :3, :3], v) + q[:, :3, 3] + np.asarray(move, float), f, s, J, W, r, w, sm, two])
    return out, {n: G[i][:3, :3] @ base.at[n] + G[i][:3, 3] + np.asarray(move, float) for i, n in enumerate(base.names)}


def normals(v, f):
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; m = np.cross(b - a, c - a); n = np.zeros_like(v)
    for k in range(3): np.add.at(n, f[:, k], m)
    return norm(n)


def split(v, f, s, angle):
    """재질이 다르거나 모서리가 날카로운 데서 점을 나눈다."""
    m = norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])); lim = np.cos(np.radians(angle)); by = [[] for _ in v]; V, K, F = [], [], np.zeros_like(f)
    order = np.argsort(f.ravel(), kind="stable"); own = f.ravel()[order]; ends = np.r_[np.nonzero(np.diff(own, prepend=-1))[0], len(own)]
    for a, b in zip(ends[:-1], ends[1:]):
        p = own[a]; groups = []
        for c in order[a:b]:
            t = c // 3
            for g in groups:
                if g[1] == s[t] and m[t] @ norm(g[2]) > lim: g[2] = g[2] + m[t]; F.ravel()[c] = g[0]; break
            else: groups.append([len(V), s[t], m[t].copy()]); F.ravel()[c] = len(V); V.append(v[p]); K.append(p)
    return np.array(V), F, np.array(K)


# ── 모양 ──────────────────────────────────────────────────────────────────────
def grid(P, loop=False):
    k, n = P.shape[:2]; a = np.arange(n if loop else n - 1); b = (a + 1) % n
    return P.reshape(-1, 3), np.concatenate([np.stack([i * n + a, i * n + b, i * n + n + b, i * n + n + a], 1) for i in range(k - 1)])


def shaken(rng, P, much=.42):
    """바둑판 같은 점을 제자리에서 조금씩 흩는다. 찢긴 자리가 네모나지 않게 한다."""
    P = P.copy(); du = np.zeros_like(P); dv = np.zeros_like(P); du[:, 1:-1] = (P[:, 2:] - P[:, :-2]) / 2; dv[1:-1] = (P[2:] - P[:-2]) / 2; return P + du * rng.uniform(-much, much, P.shape[:2])[..., None] + dv * rng.uniform(-much, much, P.shape[:2])[..., None]


def frayed(v, f, hole):
    """네모를 세모 둘로 나누고(대각선은 번갈아) 구멍 난 세모를 버린다."""
    a = np.arange(len(f)) % 2 == 0; t = np.r_[f[a][:, [0, 1, 2]], f[a][:, [0, 2, 3]], f[~a][:, [0, 1, 3]], f[~a][:, [1, 2, 3]]]; return t[~hole(v[t].mean(1))]


def facing(v, f, middle):
    """면이 middle에서 바깥을 보게 한다."""
    q = v[f]; m = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]); return f if (m * (q.mean(1) - middle)).sum() > 0 else f[:, ::-1]


def tube(line, r, n=6, up=(0., 1, .01), flat=1.):
    line = np.asarray(line, float); r = np.broadcast_to(np.asarray(r, float), len(line)); t = norm(np.gradient(line, axis=0)); u = np.asarray(up, float); u = norm(u - t * (t @ u)[:, None]); w = np.cross(t, u); a = np.arange(n) * 2 * np.pi / n
    P = line[:, None] + (u[:, None] * np.cos(a)[None, :, None] * flat + w[:, None] * np.sin(a)[None, :, None]) * r[:, None, None]; v, f = grid(P, True); m = len(v); v = np.r_[v, line[:1], line[-1:]]; a = np.arange(n); b = (a + 1) % n
    f = np.r_[f, np.stack([b, a, np.full(n, m), np.full(n, m)], 1), np.stack([a, b, np.full(n, m + 1), np.full(n, m + 1)], 1) + [(len(line) - 1) * n, (len(line) - 1) * n, 0, 0]]; return v, facing(v, f, line.mean(0)) if len(line) < 4 else f


def lathe(prof, n=16, at=(0, 0, 0), axis=(0, 1, 0), wob=None):
    """돌려 깎은 것. prof는 [반지름, 높이]."""
    y = norm(np.asarray(axis, float)); x = norm(np.cross(y, [0, 0, 1.] if abs(y[2]) < .9 else [1., 0, 0])); z = np.cross(x, y); a = np.arange(n) * 2 * np.pi / n; p = np.asarray(prof, float)
    P = (x * np.sin(a)[None, :, None] + z * np.cos(a)[None, :, None]) * p[:, 0][:, None, None] + y * p[:, 1][:, None, None]; P = P if wob is None else wob(P); v, f = grid(P + np.asarray(at, float), True); return v, f


def clod(at, size, seed, n=7, rows=5):
    """흙덩이."""
    b = np.linspace(.05, np.pi - .05, rows); a = np.arange(n) * 2 * np.pi / n; d = np.stack([np.sin(b)[:, None] * np.cos(a), np.repeat(np.cos(b)[:, None], n, 1), np.sin(b)[:, None] * np.sin(a)], -1); r = 1 + .42 * fbm(d.reshape(-1, 3) + seed * 7.3, 1.3).reshape(rows, n)
    v, f = grid(d * r[..., None] * np.asarray(size) + np.asarray(at), True); return v, facing(v, f, np.asarray(at))


def blades(rng, at, up, count, tall, spread=.5):
    """풀 한 포기. 잎마다 세모 셋."""
    V, F = [], []
    for _ in range(count):
        a = rng.uniform(0, 2 * np.pi); out = A(np.cos(a), 0, np.sin(a)); way = norm(np.asarray(up) + out * rng.uniform(.1, spread)); side = norm(np.cross(way, out)) * rng.uniform(.0035, .006); h = tall * rng.uniform(.55, 1.15); root = np.asarray(at) + out * rng.uniform(0, .016)
        mid = root + way * h * .55; tip = root + way * h + out * h * rng.uniform(.05, .35) - A(0, h * .08, 0); k = len(V); V += [root - side, root + side, mid + side * .8, mid - side * .8, tip]; F += [[k, k + 1, k + 2], [k, k + 2, k + 3], [k + 3, k + 2, k + 4]]
    return np.array(V), np.array(F)


def poppy(rng, at, up, tall, size=.022):
    """양귀비 한 송이: (줄기, 꽃잎)."""
    a = rng.uniform(0, 2 * np.pi); lean = norm(np.asarray(up) + A(np.cos(a), 0, np.sin(a)) * .35); top = np.asarray(at) + lean * tall; stem = tube([at, np.asarray(at) + norm(up) * tall * .55, top], .0018, 3); x = norm(np.cross(lean, [.3, .1, 1])); z = np.cross(lean, x); V, F = [], []
    for k in range(4):
        q = k * np.pi / 2 + rng.uniform(-.15, .15); o = x * np.cos(q) + z * np.sin(q); s = np.cross(lean, o); h = .35 if k % 2 else .60; n = len(V)
        V += [top, top + o * size * .75 + s * size * .75 + lean * size * h, top + o * size * 1.15 + lean * size * (h + .25), top + o * size * .75 - s * size * .75 + lean * size * h]; F += [[n, n + 1, n + 2], [n, n + 2, n + 3]]
    return stem, (np.array(V), np.array(F))


# ── 내보내기 ────────────────────────────────────────────────────────────────────
def save(path, base, skinned, plain):
    """base의 뼈대에 skinned {이름: mesh}를 입히고, plain {이름: mesh}은 뼈 없이 담는다."""
    data, views, accs = bytearray(), [], []

    def put(a, kind, target=34962):
        a = np.ascontiguousarray(a); t = {"<f4": 5126, "<u2": 5123, "<u4": 5125, "|u1": 5121}[a.dtype.str]
        while len(data) % 4: data.append(0)
        views.append(dict(buffer=0, byteOffset=len(data), byteLength=a.nbytes, **({} if target is None else dict(target=target)))); data.extend(a.tobytes()); acc = dict(bufferView=len(views) - 1, componentType=t, count=len(a), type=kind)
        if kind == "VEC3": acc.update(min=[float(q) for q in a.min(0)], max=[float(q) for q in a.max(0)])
        accs.append(acc); return len(accs) - 1

    def prim(m, skin):
        f4 = lambda k: np.asarray(k, "<f4"); at = dict(POSITION=put(f4(m["v"]), "VEC3"), NORMAL=put(f4(m["n"]), "VEC3"), TEXCOORD_0=put(f4(m["uv"]), "VEC2"), TEXCOORD_1=put(f4(m["uv"]), "VEC2"), TEXCOORD_2=put(f4(m["v"][:, :2]), "VEC2"), TEXCOORD_3=put(f4(np.c_[m["v"][:, 2], m["n"][:, 1]]), "VEC2"), COLOR_0=put(f4(m["c"]), "VEC4"))
        if skin: w = m["w"] / m["w"].sum(1, keepdims=True); at.update(JOINTS_0=put(np.asarray(m["j"], "<u2"), "VEC4"), WEIGHTS_0=put(f4(w), "VEC4"))
        return dict(attributes=at, indices=put(np.asarray(m["f"], "<u4").ravel(), "SCALAR", 34963), material=0)
    out = dict(asset=dict(version="2.0"), scene=0, materials=[dict(name="risen", doubleSided=True)], meshes=[], nodes=[]); roots = []
    if base is not None:
        old = base.j; joints = old["skins"][0]["joints"]; keep = {}
        def copy(i):
            n = old["nodes"][i]; new = {k: v for k, v in n.items() if k not in ("mesh", "skin", "children", "extras")}; keep[i] = len(out["nodes"]); out["nodes"].append(new); kids = [copy(c) for c in n.get("children", []) if c in need]
            if kids: new["children"] = kids
            return keep[i]
        parent = {c: i for i, n in enumerate(old["nodes"]) for c in n.get("children", [])}; need = set(joints)
        for i in joints:
            while i in parent: i = parent[i]; need.add(i)
        roots = [copy(i) for i in old["scenes"][old.get("scene", 0)]["nodes"] if i in need]
        out["skins"] = [dict(joints=[keep[i] for i in joints], inverseBindMatrices=put(np.asarray(base.ibm, "<f4"), "MAT4", None))]
    for name, m in skinned.items(): out["meshes"].append(dict(name=name, primitives=[prim(m, True)])); out["nodes"].append(dict(name=name, mesh=len(out["meshes"]) - 1, skin=0)); (out["nodes"][roots[0]].setdefault("children", []) if roots else roots).append(len(out["nodes"]) - 1); print(name, len(m["f"]))
    for name, m in plain.items(): out["meshes"].append(dict(name=name, primitives=[prim(m, False)])); out["nodes"].append(dict(name=name, mesh=len(out["meshes"]) - 1)); roots.append(len(out["nodes"]) - 1); print(name, len(m["f"]))
    while len(data) % 4: data.append(0)
    out.update(scenes=[dict(nodes=roots)], bufferViews=views, accessors=accs, buffers=[dict(byteLength=len(data))]); j = json.dumps(out).encode(); j += b" " * (-len(j) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(data)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(data), 0x004E4942) + bytes(data)); print(path, (28 + len(j) + len(data)) // 1024, "KB")
