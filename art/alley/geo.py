"""골목 장면의 기하를 만드는 작은 도구 모음. 단위는 미터, Blender 좌표(Z가 위)."""
import os
import numpy as np
from PIL import Image

PH = os.environ.get("PH_DIR", "/root/ph")
_height_cache = {}


def height_map(name, size=512):
    """스캔 재질의 높이 맵을 평균 0, 대략 -0.5에서 0.5 범위로 읽는다."""
    if name not in _height_cache:
        image = Image.open(f"{PH}/tex/{name}/Displacement.png")
        a = np.asarray(image).astype(np.float32)
        if a.ndim == 3:
            a = a[..., 0]
        step = a.shape[0] // size
        a = a[: size * step, : size * step].reshape(size, step, size, step).mean((1, 3))
        lo, hi = np.percentile(a, [2, 98])
        a = np.clip((a - lo) / (hi - lo), 0, 1)
        _height_cache[name] = a - a.mean()
    return _height_cache[name]


def sample(a, u, v):
    """반복되는 텍스처를 선형 보간으로 읽는다. v는 위쪽이 +."""
    h, w = a.shape
    x = (u % 1.0) * w - 0.5
    y = ((1.0 - v) % 1.0) * h - 0.5
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - x0, y - y0
    g = lambda i, j: a[j % h, i % w]
    return (g(x0, y0) * (1 - fx) + g(x0 + 1, y0) * fx) * (1 - fy) + (
        g(x0, y0 + 1) * (1 - fx) + g(x0 + 1, y0 + 1) * fx) * fy


def _hash(ix, iy, seed):
    h = (ix * 374761393 + iy * 668265263 + seed * 144665) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0


def noise(x, y, seed=0):
    """부드러운 값 노이즈, -1에서 1."""
    x, y = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float))
    ix, iy = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64)
    fx, fy = x - ix, y - iy
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a = _hash(ix, iy, seed) * (1 - fx) + _hash(ix + 1, iy, seed) * fx
    b = _hash(ix, iy + 1, seed) * (1 - fx) + _hash(ix + 1, iy + 1, seed) * fx
    return (a * (1 - fy) + b * fy) * 2 - 1


def fbm(x, y, seed=0, octaves=4):
    return sum(noise(np.asarray(x) * 2**i, np.asarray(y) * 2**i, seed + i) * 0.5**i for i in range(octaves)) / 1.9


def unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


class Builder:
    """재질별로 조각을 모은다. 조각마다 라이트맵용 직사각형 자리를 하나씩 받는다."""

    def __init__(self):
        self.parts = []

    def add(self, mat, verts, faces, uv, chart, color=(1, 1, 1, 1), group="main", density=1.0):
        verts = np.asarray(verts, float).reshape(-1, 3)
        chart = np.asarray(chart, float).reshape(-1, 2)
        chart = chart - chart.min(0)
        color = np.broadcast_to(np.asarray(color, float), (len(verts), 4))
        self.parts.append(dict(mat=mat, v=verts, f=np.asarray(faces, int).reshape(-1, 4),
                               uv=np.asarray(uv, float).reshape(-1, 2), lm=chart, density=density,
                               c=color, group=group))

    def grid(self, mat, P, uv, chart=None, color=(1, 1, 1, 1), mask=None, group="main", flip=False, density=1.0):
        """P는 (행, 열, 3). mask는 남길 칸 (행-1, 열-1)."""
        r, c = P.shape[:2]
        idx = np.arange(r * c).reshape(r, c)
        q = np.stack([idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:], idx[1:, :-1]], -1)
        q = q[mask] if mask is not None else q.reshape(-1, 4)
        if flip:
            q = q[:, ::-1]
        if chart is None:
            s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[r // 2], axis=0), axis=1))])
            t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[:, c // 2], axis=0), axis=1))])
            chart = np.stack(np.broadcast_arrays(s[None, :], t[:, None]), -1)
        if np.ndim(color) == 3:
            color = np.asarray(color).reshape(-1, 4)
        self.add(mat, P, q, uv, chart, color, group, density)

    def panel(self, mat, origin, U, V, w, h, tile, res=0.05, disp=0.0, height=None, openings=(), uvoff=(0, 0),
              keep=None, taper=False, color=(1, 1, 1, 1), bulge=None, group="main"):
        """평평한 벽. openings는 (u0, u1, v0, v1) 구멍. 바깥 방향은 U x V."""
        U, V = unit(U), unit(V)
        N = np.cross(U, V)
        us = _lines(w, res, [o[0] for o in openings] + [o[1] for o in openings])
        vs = _lines(h, res, [o[2] for o in openings] + [o[3] for o in openings])
        u, v = np.meshgrid(us, vs)
        tu, tv = u / tile + uvoff[0], v / tile + uvoff[1]
        d = sample(height_map(height), tu, tv) * disp if height else np.zeros_like(u)
        if taper:
            edge = np.minimum(np.minimum(u, w - u), np.minimum(v, h - v))
            d = d * np.clip(edge / 0.06, 0, 1)
        if bulge is not None:
            d = d + bulge(u, v)
        P = np.asarray(origin, float) + u[..., None] * U + v[..., None] * V + d[..., None] * N
        cu, cv = (u[:-1, :-1] + u[1:, 1:]) / 2, (v[:-1, :-1] + v[1:, 1:]) / 2
        mask = np.ones(cu.shape, bool)
        for a, b, c0, c1 in openings:
            mask &= ~((cu > a) & (cu < b) & (cv > c0) & (cv < c1))
        if keep is not None:
            mask &= keep(cu, cv)
        self.grid(mat, P, np.stack([tu, tv], -1), np.stack([u, v], -1), color, mask, group)

    def sweep(self, mat, points, w, d, up=(0, 0, 1), tile=1.0, chamfer=0.015, color=(1, 1, 1, 1), wob=0.006,
              seed=0, caps=True, taper=None, group="main"):
        """모서리를 깎은 나무 부재를 점들을 따라 만든다. w는 옆, d는 up 방향 두께."""
        pts = np.asarray(points, float)
        rng = np.random.default_rng(seed)
        T = np.gradient(pts, axis=0) if len(pts) > 2 else np.repeat((pts[1] - pts[0])[None], 2, 0)
        T = T / np.linalg.norm(T, axis=1, keepdims=True)
        S = np.cross(T, np.asarray(up, float))
        S /= np.linalg.norm(S, axis=1, keepdims=True)
        W = np.cross(S, T)
        a, b, k = w / 2, d / 2, min(chamfer, w / 3, d / 3)
        ring = np.array([(-a + k, -b), (a - k, -b), (a, -b + k), (a, b - k), (a - k, b), (-a + k, b), (-a, b - k),
                         (-a, -b + k), (-a + k, -b)])
        length = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
        per = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(ring, axis=0), axis=1))])
        scale = np.ones(len(pts)) if taper is None else np.asarray(taper, float)
        j = rng.normal(0, wob, (len(pts), 9))
        j[:, 8] = j[:, 0]
        r = ring[None] * (scale[:, None, None]) + np.sign(ring)[None] * j[..., None]
        P = pts[:, None] + r[..., :1] * S[:, None] + r[..., 1:] * W[:, None]
        off = rng.random(2)
        uv = np.stack(np.broadcast_arrays(per[None] / tile + off[0], length[:, None] / tile + off[1]), -1)
        lm = np.stack(np.broadcast_arrays(per[None], length[:, None]), -1)
        self.grid(mat, P, uv, lm, color, group=group, flip=True)
        if caps:
            for end, sgn in ((0, -1), (-1, 1)):
                v = P[end, :8]
                q = np.array([(0, 1, 2, 3), (0, 3, 4, 7), (4, 5, 6, 7)])
                self.add(mat, v, q if sgn < 0 else q[:, ::-1], ring[:8] / tile + off, ring[:8], color, group)

    def beam(self, mat, p0, p1, w, d, up=(0, 0, 1), seg=0.4, **kw):
        p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
        n = max(2, int(np.linalg.norm(p1 - p0) / seg) + 1)
        self.sweep(mat, p0 + (p1 - p0) * np.linspace(0, 1, n)[:, None], w, d, up, **kw)

    def rock(self, mat, center, size, axes=np.eye(3), n=5, rough=0.12, tile=1.6, seed=0, color=(1, 1, 1, 1),
             group="main", density=0.6):
        """모서리가 닳은 돌덩이. 부풀린 육면체 여섯 면."""
        rng = np.random.default_rng(seed)
        off, size = rng.random(2), np.asarray(size, float)
        t = np.linspace(-1, 1, n)
        a, b = np.meshgrid(t, t)
        for ax in range(3):
            for s in (-1, 1):
                c = np.zeros((n, n, 3))
                c[..., ax] = s
                c[..., (ax + 1) % 3], c[..., (ax + 2) % 3] = a * s, b
                r = np.linalg.norm(c, axis=-1, keepdims=True)
                p = c / (np.abs(c) ** 7).sum(-1, keepdims=True) ** (1 / 7)
                q = p * 1.7 + seed * 3.1
                k = 1 + rough * (noise(q[..., 0] + q[..., 2] * .7, q[..., 1] - q[..., 2] * .6, seed)
                                 + .5 * noise(q[..., 0] * 2.3 - q[..., 2], q[..., 1] * 2.3 + q[..., 2], seed + 5))
                P = p * k[..., None] * size / 2
                e = [size[(ax + 1) % 3], size[(ax + 2) % 3]]
                loc = np.stack([(a * s + 1) / 2 * e[0], (b + 1) / 2 * e[1]], -1)
                self.grid(mat, np.asarray(center) + P @ np.asarray(axes, float), loc / tile + off, loc, color,
                          group=group, density=density)

    def pack(self, size, texel):
        """라이트맵 자리를 선반 방식으로 채운다. 넘치면 texel을 키워 다시 한다."""
        pad = 2
        while True:
            dims = []
            for p in self.parts:
                e = p["lm"].max(0) * p["density"] / texel
                dims.append(np.ceil(np.maximum(e, 1)).astype(int) + 1)
            rot = [d[1] > d[0] for d in dims]
            order = sorted(range(len(dims)), key=lambda i: -min(dims[i]))
            x = y = shelf = 0
            pos, ok = {}, True
            for i in order:
                w, h = (dims[i][::-1] if rot[i] else dims[i]) + 2 * pad
                if w > size:
                    ok = False
                    break
                if x + w > size:
                    x, y, shelf = 0, y + shelf, 0
                shelf = max(shelf, h)
                if y + shelf > size:
                    ok = False
                    break
                pos[i] = (x + pad, y + pad)
                x += w
            if ok:
                break
            texel *= 1.04
        for i, p in enumerate(self.parts):
            uv = p["lm"] * p["density"] / texel
            uv = uv[:, ::-1] if rot[i] else uv
            p["uv2"] = (uv + np.array(pos[i]) + 0.5) / size
        return texel


def _lines(length, res, cuts):
    n = max(1, int(round(length / res)))
    x = np.linspace(0, length, n + 1)
    for c in cuts:
        if 0 < c < length:
            x[np.abs(x[1:-1] - c).argmin() + 1] = c
    return np.unique(x)
