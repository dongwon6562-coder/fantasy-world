"""네발짐승에 살, 털, 눈, 뼈의 비율을 붙이는 공통 도구. hoof.py(말, 사슴), cat.py, chick.py가 쓴다."""
import numpy as np
from scipy.sparse import coo_matrix, diags
from scipy.spatial import cKDTree

C = lambda *a: np.array(a, float)
norm = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x) - a) / (b - a), 0, 1))
mix = lambda a, b, t: a + (b - a) * np.clip(t, 0, 1)[:, None]
linear = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
srgb = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - .055)
_blot, _phase = np.random.default_rng(9).normal(0, 1, (40, 3)), np.random.default_rng(10).uniform(0, 7, 40)
noise = lambda q, f: np.sin((q * f) @ _blot.T + _phase).sum(1) / 40 ** .5 / .72


def skeleton(spine, tail, fore, hind, ears):
    """늑대와 같은 이름의 뼈대. fore와 hind는 왼쪽만 적는다. 마지막 줄은 발끝"""
    J = [(n, C(0, y, z), u) for (n, y, z), u in zip(spine, [None, "root", "spine_1", "spine_2", "chest", "neck_1", "neck_2", "head"])]
    J += [(f"tail_{i}", C(0, *p), "root" if i == 0 else f"tail_{i - 1}") for i, p in enumerate(tail[:-1])]
    for s, g in (("l", 1), ("r", -1)):
        for names, chain, top in ((("scapula", "arm", "forearm", "wrist", "paw", "ftoe"), fore, "chest"), (("thigh", "shin", "hock", "foot", "htoe"), hind, "root")):
            up = top
            for n, p in zip(names, chain): J.append((f"{n}_{s}", C(p[0] * g, p[1], p[2]), up)); up = f"{n}_{s}"
    for s, g in (("l", 1), ("r", -1)): J.append((f"ear_{s}", C(ears[0][0] * g, *ears[0][1:]), "head"))
    return J


class Kit:
    def __init__(self, joints, ends, thick, seed=5):
        self.J, self.rng = joints, np.random.default_rng(seed)
        self.names = [n for n, _, _ in joints]; self.id = {n: i for i, n in enumerate(self.names)}; self.P = {n: p for n, p, _ in joints}
        self.ends, self.thick, self.parts = ends, thick, {}
        kid = {"root": "spine_1", "spine_1": "spine_2", "spine_2": "chest", "chest": "neck_1", "neck_1": "neck_2", "neck_2": "head"}; self.seg = []
        for n, p, _ in joints:
            if n in ("jaw",) or n.startswith("scapula"): continue
            e = ends.get(n)
            if e is None:
                k = (kid.get(n) if kid.get(n) in self.P else None) or next((c for c, _, u in joints if u == n), None); e = self.P[k] if k else p + [0, 0, .03]
            self.seg.append((n, p, C(*e)))

    def weights(self, v, f, tail_from, ear, jaw, loops=14, stiff=None):
        """가까운 뼈를 따르는 비율을 셈하고, 면을 따라 고르게 편다. ear(v, 쪽)과 jaw(v)는 0..1"""
        D = np.zeros((len(v), len(self.names)))
        for n, a, b in self.seg:
            if n.startswith("ear"): continue
            ab = b - a; t = np.clip((v - a) @ ab / (ab @ ab), 0, 1); base = n[:-2] if n[-2:] in ("_l", "_r") else n; r = self.thick.get(base, self.thick.get("*", .02))
            w = np.maximum(np.linalg.norm(v - a - t[:, None] * ab, axis=1) - r, 0) + .010 + r * .10
            if n[-2:] in ("_l", "_r"): w = w + 9 * (v[:, 0] * (1 if n.endswith("l") else -1) < -.004)
            if n.startswith("tail"): w = w + 9 * ~tail_from(v)
            D[:, self.id[n]] = 1 / w ** 4
        D /= D.sum(1, keepdims=True)
        if f is not None and loops: D = self.spread(v, f, D, loops)
        if stiff is not None: k = stiff(v)[:, None]; D = D * (1 - k) + k * np.eye(len(self.names))[self.id["head"]]
        for s in ("l", "r"): k = ear(v, s)[:, None]; D = D * (1 - k) + k * np.eye(len(self.names))[self.id[f"ear_{s}"]]
        k = jaw(v)[:, None]; return D * (1 - k) + k * np.eye(len(self.names))[self.id["jaw"]]

    @staticmethod
    def spread(v, f, D, loops):
        _, one, back = np.unique(np.round(v, 5), axis=0, return_index=True, return_inverse=True); back = back.ravel(); g = back[f]; k = len(one)   # 그림의 이음매로 갈라진 점은 하나로 본다
        i = np.r_[g[:, 0], g[:, 1], g[:, 2]]; j = np.r_[g[:, 1], g[:, 2], g[:, 0]]; A = coo_matrix((np.ones(len(i)), (i, j)), (k, k)).tocsr(); A = ((A + A.T) > 0).astype(float); A = diags(1 / np.maximum(np.asarray(A.sum(1)).ravel(), 1)) @ A
        X = D[one]
        for _ in range(loops): X = .5 * X + .5 * (A @ X)
        X /= X.sum(1, keepdims=True) + 1e-12; return X[back]

    def solid(self, name, v, f, n, c, w, uv=None):
        f = np.asarray(f); g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); back = (g * n[f].sum(1)).sum(1) < 0; f = np.where(back[:, None], f[:, ::-1], f)
        o = self.parts.setdefault(name, [[], [], [], [], [], [], 0])
        for k, a in enumerate((v, f + o[6], np.zeros((len(v), 2)) if uv is None else uv, n, c, w)): o[k].append(a)
        o[6] += len(v)

    def one(self, k, n): return np.eye(len(self.names))[np.full(k, self.id[n])]

    def scatter(self, v, f, n, dens, more=()):
        """dens(자리): 1제곱센티미터에 심는 띠의 수. more의 값도 그 자리의 것으로 섞어 준다"""
        t = v[f]; ar = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) / 2 * 1e4; m = self.rng.poisson(ar * dens(t.mean(1))); i = np.repeat(np.arange(len(f)), m)
        a, b = self.rng.random(len(i)), self.rng.random(len(i)); o = a + b > 1; a[o], b[o] = 1 - a[o], 1 - b[o]; w = np.stack([1 - a - b, a, b], -1)[..., None]
        return [(t[i] * w).sum(1), norm((n[f[i]] * w).sum(1))] + [(x[f[i]] * w).sum(1) for x in more]

    def ribbons(self, name, p, n, flow, L, W, lift, col, tip, wt, seg, curl=.12, droop=.25, occ=None, path=None, thin=.62):
        """살갗에 심는 얇은 띠. path를 주면 그 길(점 seg+1개)을 그대로 따른다"""
        rng, k = self.rng, len(p)
        if path is None:
            t = norm(flow - n * (flow * n).sum(1, keepdims=True)); t = norm(t + n * lift[:, None] + rng.normal(0, .055, (k, 3))); bend = rng.normal(0, 1, (k, 3)) * curl
            pts = [p - n * np.interp(L, [.008, .03], [0, .001])[:, None]]; q = p.copy(); dirs = []
            for s in range(seg):
                dirs.append(t); q = q + t * (L / seg)[:, None]; pts.append(q); t = norm(t + bend / seg + C(0, -1, 0) * droop / seg - n * (lift[:, None] * .75 / seg))
            dirs.append(t); pts, dirs = np.stack(pts, 1), np.stack(dirs, 1)
        else: pts = path; dirs = norm(np.gradient(pts, axis=1))
        side = norm(np.cross(dirs, n[:, None] if n.ndim == 2 else n)) if path is not None else np.repeat(norm(norm(np.cross(dirs[:, 0], n)) + n * rng.normal(0, .16, (k, 1)))[:, None], seg + 1, 1)
        hw = side * W[:, None, None] / 2 * np.linspace(1, thin, seg + 1)[None, :, None]
        V = np.stack([pts - hw, pts + hw], 2).reshape(-1, 3); r = (seg + 1) * 2; base = np.arange(k)[:, None] * r + np.arange(seg)[None] * 2; F = np.stack([base, base + 1, base + 3, base, base + 3, base + 2], -1).reshape(-1, 3)
        c = rng.integers(0, 4, k); fl = rng.random(k) < .5; u0, u1 = c / 4 + .008, (c + 1) / 4 - .008; u0, u1 = np.where(fl, u1, u0), np.where(fl, u0, u1); y = np.interp(L, [.006, .030], [.50, 1])[:, None] * np.linspace(1, 0, seg + 1)[None]
        U = np.stack([np.stack([np.repeat(u0[:, None], seg + 1, 1), y], -1), np.stack([np.repeat(u1[:, None], seg + 1, 1), y], -1)], 2).reshape(-1, 2)
        nn = np.repeat(norm((n[:, None] if n.ndim == 2 else n) + dirs * .25), 2, 1).reshape(-1, 3); cc = np.repeat(np.c_[col * rng.uniform(.90, 1.10, (k, 1)) * (1 if occ is None else occ[:, None]), np.clip(tip + rng.normal(0, .16, k) * (tip > .01), 0, 1)], r, 0)
        o = self.parts.setdefault(name, [[], [], [], [], [], [], 0]); w = np.repeat(wt, r, 0) if wt.ndim == 2 else np.repeat(wt, 2, 1).reshape(-1, wt.shape[-1])
        for i, a in enumerate((V, F + o[6], U, nn, cc, w)): o[i].append(a)
        o[6] += len(V)

    def eye(self, at, r, look, name="eye", bone="head"):
        for g in (1, -1):
            m = C(g, 1, 1); th, ph = np.meshgrid(np.linspace(0, np.pi * .62, 11), np.linspace(0, 2 * np.pi, 22)); s = np.stack([np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph), np.cos(th)], -1).reshape(-1, 3); q = np.arange(242).reshape(22, 11)
            f = np.concatenate([np.stack([q[:-1, :-1], q[1:, 1:], q[1:, :-1]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[:-1, 1:], q[1:, 1:]], -1).reshape(-1, 3)]); z = norm(C(*look)); x = norm(np.cross([0, 1, 0], z)); y = np.cross(z, x); wv = s[:, [0]] * x + s[:, [1]] * y + s[:, [2]] * z
            self.solid(name, (C(*at) + wv * r) * m, f, wv * m, np.ones((242, 4)), self.one(242, bone), s[:, :2] * .5 + .5)

    def save(self, path):
        out = {}
        for k, o in self.parts.items():
            for i, a in enumerate("vfuncw"): out[f"{k}/{a}"] = np.concatenate(o[i])
            print(" ", k, len(out[k + "/v"]), "점", len(out[k + "/f"]), "면")
        np.savez(path, names=self.names, joints=np.stack([p for _, p, _ in self.J]), parents=[-1 if u is None else self.id[u] for _, _, u in self.J], **out)


def sample(img, uv):
    """그림의 빛깔(sRGB 0..1)을 자리마다 뽑는다"""
    h, w = img.shape[:2]; x = np.clip((uv[:, 0] % 1) * w - .5, 0, w - 1.001); y = np.clip((1 - uv[:, 1] % 1) * h - .5, 0, h - 1.001); i, j = x.astype(int), y.astype(int); a, b = (x - i)[:, None], (y - j)[:, None]; i1, j1 = np.minimum(i + 1, w - 1), np.minimum(j + 1, h - 1)
    return (img[j, i] * (1 - a) + img[j, i1] * a) * (1 - b) + (img[j1, i] * (1 - a) + img[j1, i1] * a) * b


def shade(v, n, reach=.30, loops=48):
    """몸이 스스로 가린 정도. 점들을 넓적한 조각으로 보고 어림한다"""
    k = max(1, len(v) // 1500); q, m = v[::k], n[::k]; area = np.pi * (1.5 ** 2) * 1.0; o = np.zeros(len(v)); size = cKDTree(q).query(q, 2)[0][:, 1].mean() ** 2 * 1.2
    for i in range(0, len(v), 2000):
        d = q[None] - v[i:i + 2000, None]; l2 = (d ** 2).sum(-1) + 1e-6; l = np.sqrt(l2); u = d / l[..., None]; a = np.clip((u * n[i:i + 2000, None]).sum(-1), 0, 1); b = np.clip(-(u * m[None]).sum(-1), 0, 1); o[i:i + 2000] = (size * a * b / (np.pi * l2 + size) * (l > .02)).sum(1)
    return np.clip(1 - o * 1.1, .30, 1)
