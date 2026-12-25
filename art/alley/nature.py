"""나무, 담쟁이, 풀, 먼 들판과 성. 라이트맵을 쓰지 않는 것들."""
import os

import numpy as np
from scipy.cluster.vq import kmeans2
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

from geo import fbm, noise, unit
import inn
from layout import ARCH_Y, HALF, HOUSE_D, HOUSE_Y, Y0, Y1, center, ground, left_height, right_height

OUT = os.environ.get("OUT_DIR", "/root/build")
LEAF_GAP = .3   # 잎 무더기가 이보다 멀면 끊긴 것으로 본다(미터)
CARD_CELLS = [(x, y) for y in range(2) for x in range(2)]


class Foliage:
    """정점 색: R 가림, G 흔들림, B 색 변화."""

    def __init__(self):
        self.parts = []

    def add(self, mat, v, t, uv, n, color, group):
        self.parts.append(dict(mat=mat, v=np.asarray(v, float), t=np.asarray(t, int), uv=np.asarray(uv, float),
                               n=np.asarray(n, float), c=np.asarray(color, float), group=group))

    def scatter(self, mat, model, positions, yaw, scale, group, rng, up=.75, tilt=.08, sway=1.0):
        """같은 식물 모형을 여러 자리에 심어 한 덩어리로 합친다."""
        positions = np.asarray(positions)
        chunk = ((positions[:, 1] - Y0) // 5).astype(int)
        if len(np.unique(chunk)) > 1:   # 안 보이는 구간을 건너뛸 수 있게 5미터마다 나눈다
            for i in np.unique(chunk):
                s = chunk == i
                self.scatter(mat, model, positions[s], yaw[s], scale[s], group, rng, up, tilt, sway)
            return
        v0, t0, uv0, n0 = model
        k = len(positions)
        cy, sy = np.cos(yaw), np.sin(yaw)
        R = np.zeros((k, 3, 3))
        R[:, 0, 0], R[:, 0, 1], R[:, 1, 0], R[:, 1, 1], R[:, 2, 2] = cy, -sy, sy, cy, 1
        tl = rng.normal(0, tilt, (k, 2))
        R[:, 0, 2], R[:, 1, 2] = tl[:, 0], tl[:, 1]
        v = np.einsum("kij,nj->kni", R, v0) * scale[:, None, None] + np.asarray(positions)[:, None]
        n = np.einsum("kij,nj->kni", R, n0) * (1 - up) + np.array([0, 0, up])
        h = np.clip(v0[:, 2] / max(v0[:, 2].max(), 1e-3), 0, 1)
        c = np.ones((k, len(v0), 4))
        c[..., 0] = .35 + .65 * h
        c[..., 1] = h**1.5 * np.clip(scale[:, None] * v0[:, 2].max() / .3, 0, 1) * sway
        c[..., 2] = rng.random((k, 1))
        t = (t0[None] + np.arange(k)[:, None, None] * len(v0)).reshape(-1, 3)
        self.add(mat, v.reshape(-1, 3), t, np.tile(uv0, (k, 1)), n.reshape(-1, 3), c.reshape(-1, 4), group)

    def cards(self, P, size, outward, rng, group, ao, sway=1.0, mat="leafcard", cells=CARD_CELLS):
        """잎 무더기 카드. 법선을 나무 바깥쪽으로 부풀려 덩어리처럼 빛을 받게 한다."""
        k = len(P)
        N = outward * .55 + rng.normal(0, 1, (k, 3)) * [1, 1, .55]
        N /= np.linalg.norm(N, axis=1, keepdims=True)
        A = np.cross(N, rng.normal(0, .35, (k, 3)) + [0, 0, 1])
        A /= np.linalg.norm(A, axis=1, keepdims=True)
        B = np.cross(A, N) * -1
        B *= np.sign(B[:, 2:]) + (B[:, 2:] == 0)
        q = np.array([(-1, -1), (1, -1), (1, 1), (-1, 1)]) * .5
        v = P[:, None] + (q[None, :, :1] * A[:, None] + q[None, :, 1:] * B[:, None]) * np.asarray(size)[:, None, None]
        cell = np.array(cells)[rng.integers(0, len(cells), k)]
        uv = (np.stack([q[:, 0] + .5, .5 - q[:, 1]], -1)[None] * .98 + .01 + cell[:, None]) * .5
        uv[..., 1] = 1 - uv[..., 1]
        flip = rng.random(k) < .5
        uv[flip] = uv[flip][:, [1, 0, 3, 2]]
        n = np.repeat(outward[:, None], 4, 1) + (v - P[:, None]) / np.asarray(size)[:, None, None] * .7
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        c = np.ones((k, 4, 4))
        c[..., 0], c[..., 1], c[..., 2] = np.asarray(ao)[:, None], sway, rng.random((k, 1))
        t = (np.array([(0, 1, 2), (0, 2, 3)])[None] + np.arange(k)[:, None, None] * 4).reshape(-1, 3)
        self.add(mat, v.reshape(-1, 3), t, uv.reshape(-1, 2), n.reshape(-1, 3), c.reshape(-1, 4), group)


    def tufts(self, P, rng):
        """풀 무더기 카드 두 장을 엇갈려 세운다. 꽃은 군데군데 모여 핀다."""
        far = np.clip((np.abs(P[:, 1]) - 25) / 80, 0, 1)
        size = rng.uniform(.75, 1.25, len(P)) * (1 + far * 1.1)
        bloom = noise(P[:, 0] * .16, P[:, 1] * .16, 88) > .28
        cell = np.where(bloom & (rng.random(len(P)) < .55), 3, rng.integers(0, 3, len(P)))
        yaw = rng.uniform(0, np.pi, len(P))
        q = np.array([(-.5, 0), (.5, 0), (.5, 1), (-.5, 1)])
        for i in np.unique((P[:, 1] + 20) // 14):
            s = (P[:, 1] + 20) // 14 == i
            V, UV, C = [], [], []
            for turn in (0, np.pi / 2):
                d = np.stack([np.cos(yaw[s] + turn), np.sin(yaw[s] + turn), 0 * yaw[s]], -1)
                V.append(P[s][:, None] + size[s][:, None, None] * (q[None, :, :1] * d[:, None] + q[None, :, 1:] * np.array([0, 0, .92])))
                uv = np.stack([(q[:, 0] + .5) * .98 + .01, .985 - q[:, 1] * .975], -1)[None] + np.stack([cell[s] % 2, cell[s] // 2], -1)[:, None]
                uv = uv * .5
                uv[..., 1] = 1 - uv[..., 1]
                UV.append(uv)
                c = np.ones((s.sum(), 4, 4))
                c[..., 0], c[..., 1], c[..., 2] = .45 + .55 * q[:, 1], q[:, 1] * .8, rng.random((s.sum(), 1))
                C.append(c)
            V, UV, C = (np.concatenate(k) for k in (V, UV, C))
            t = (np.array([(0, 1, 2), (0, 2, 3)])[None] + np.arange(len(V))[:, None, None] * 4).reshape(-1, 3)
            self.add("grasscard", V.reshape(-1, 3), t, UV.reshape(-1, 2), np.tile([0, 0, 1.], (len(V) * 4, 1)), C.reshape(-1, 4), f"field{int(i)}")


def split_corners(v, t, uv):
    """모서리마다 다른 UV를 정점별 UV로 바꾼다."""
    key = np.concatenate([t.reshape(-1, 1), np.round(uv.reshape(-1, 2) * 8192)], 1)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    return v[t.reshape(-1)[first]], inv.reshape(-1, 3), uv.reshape(-1, 2)[first]


def vertex_normals(v, t):
    f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    n = np.zeros_like(v)
    for i in range(3):
        np.add.at(n, t[:, i], f)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def covered(v, t, uv, leaves):
    """잎을 버린 자리에 홀로 남아 허공에 떠 보이는 가지 조각을 버린다."""
    part = connected_components(coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (len(v),) * 2), False)[1]
    gap = np.full(part.max() + 1, np.inf)
    np.minimum.at(gap, part, cKDTree(leaves).query(v)[0])
    low, high = np.full((len(gap), 3), np.inf), np.full((len(gap), 3), -np.inf)
    np.minimum.at(low, part, v)
    np.maximum.at(high, part, v)
    keep = ((high - low).max(1) > .7) | (low[:, 2] < .8)   # 줄기와 큰 가지는 그대로 둔다
    keep = (keep | (gap < LEAF_GAP * .6))[part[t[:, 0]]]
    return t[keep], uv[keep]


def tree(f, name, pos, yaw, scale, seed, group, keep=1.0, card=.62, low=False):
    d = np.load(f"{OUT}/foliage/{name}{'_low' if low else ''}.npz")
    rng = np.random.default_rng(seed)
    R = np.array([[np.cos(yaw), -np.sin(yaw), 0], [np.sin(yaw), np.cos(yaw), 0], [0, 0, 1]])
    pos = np.asarray(pos, float)
    if low and pos[1] > 110:   # 안개 속 나무는 기둥 하나면 충분하다
        a = np.linspace(0, 2 * np.pi, 6)
        ring = np.stack([np.cos(a), np.sin(a)], -1)
        v = np.concatenate([np.c_[ring * r, np.full(6, z)] for r, z in ((.13, -.6), (.05, 3.0))])
        i = np.arange(5)[:, None]
        f.add("bark_tree_small_02_trunk", v * scale + pos, np.concatenate([i + [0, 1, 7], i + [0, 7, 6]]),
              np.c_[np.tile(a / 6, 2), v[:, 2] / 2], np.c_[np.tile(ring, (2, 1)), np.zeros(12)],
              np.tile([.7, 0, .5, 1], (12, 1)), group)
    c = d["centers"]
    near = cKDTree(c)   # 큰 덩어리와 이어지지 않아 허공에 뜬 잎은 버린다
    part = connected_components(near.sparse_distance_matrix(near, LEAF_GAP))[1]
    c = c[np.bincount(part)[part] >= 60]
    for i, nm in enumerate(d["names"]):
        if f"wood{i}_v" in d and not (low and pos[1] > 110):
            v, t, uv = split_corners(d[f"wood{i}_v"], *covered(d[f"wood{i}_v"], d[f"wood{i}_t"], d[f"wood{i}_uv"], c))
            n = vertex_normals(v, t)
            col = np.ones((len(v), 4))
            col[:, 0] = .75
            col[:, 1] = np.clip((v[:, 2] - 1.5) / 3, 0, 1) * .5
            f.add("bark_" + str(nm), v @ R.T * scale + pos, t, uv, n @ R.T, col, group)
    c = c[rng.random(len(c)) < keep]
    mid = np.array([*np.median(c[:, :2], 0), np.percentile(c[:, 2], 35)])
    ext = np.percentile(np.linalg.norm(c - mid, axis=1), 90)
    c = np.concatenate([c, c[rng.random(len(c)) < .85] + rng.normal(0, .09, 3)])
    out = (c - mid) / ext
    far = np.linalg.norm(out, axis=1)
    o = out / np.maximum(far[:, None], 1e-6)
    # 나무 전체가 공 하나처럼 보이지 않도록 가지 뭉치마다 따로 빛을 받게 한다
    lobes, which = kmeans2(c, c[rng.choice(len(c), 9 if low else 22, replace=False)], iter=8, minit="matrix")
    local = c - lobes[which]
    reach = np.sqrt((local ** 2).sum(1).mean()) * 1.4
    ao = .3 + .7 * far * (.75 + .35 * np.clip(out[:, 2], -1, 1))
    ao *= .82 + .3 * np.clip((local * (o + [0, 0, .6])).sum(1) / reach, -.6, 1)
    n = o * .5 + local / reach * .75 + rng.normal(0, .16, c.shape) + [0, 0, .12]
    size = rng.uniform(.75, 1.2, len(c)) * card
    # 바깥으로 삐져나온 잔가지. 윤곽이 매끈한 공이 되는 것을 막는다
    s = (far > .72) & (far < 1.2) & (o[:, 2] > -.3) & (rng.random(len(c)) < (.3 if low else .4))
    grow = rng.uniform(.15, .45, (s.sum(), 1)) * card
    c = np.concatenate([c, c[s] + grow * (o[s] + rng.normal(0, .35, (s.sum(), 3)) + [0, 0, .15])])
    size = np.concatenate([size, rng.uniform(.4, .7, s.sum()) * card])
    n, ao = np.concatenate([n, n[s]]), np.concatenate([ao, ao[s] * 1.05])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
    f.cards(c @ R.T * scale + pos, size * scale, n @ R.T, rng, group, np.clip(ao, .22, 1), sway=.6)


def ivy(f, surface, starts, steps, rng, group, leaf=(.055, .11), spread=.55, step=.05, bounds=None):
    """벽을 타고 오르는 담쟁이. surface(u, v)는 벽 위의 점과 법선을 준다."""
    pts = []
    for u, v in starts:
        ang = rng.normal(np.pi / 2, .5)
        p = np.array([u, v], float)
        n = int(steps * rng.uniform(.5, 1.2))
        for _ in range(n):
            ang += rng.normal(0, .35) + (np.pi / 2 - ang) * .06
            p = p + step * np.array([np.cos(ang), np.sin(ang)])
            if bounds and not bounds(*p):
                break
            for _ in range(rng.integers(2, 5)):
                pts.append(p + rng.normal(0, .06 * spread * 2, 2))
    pts = np.array(pts)
    if bounds:
        pts = pts[[bool(bounds(*p)) for p in pts]]
    P, N = surface(pts[:, 0], pts[:, 1])
    k = len(P)
    size = rng.uniform(*leaf, k)
    P = P + N * rng.uniform(.012, .06, k)[:, None]
    n = N + rng.normal(0, .42, (k, 3)) + [0, 0, .25]
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    d = np.array([0, 0, -1.]) + rng.normal(0, .55, (k, 3))
    d -= (d * n).sum(1, keepdims=True) * n
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    s = np.cross(n, d)
    # 가운데 잎맥을 따라 살짝 접힌 잎
    loc = np.array([(0, -.5, .12), (0, 0, 0), (0, .5, .12), (1, -.5, .02), (1, 0, -.1), (1, .5, .02)])
    q = np.array([(0, 1, 4), (0, 4, 3), (1, 2, 5), (1, 5, 4)])
    V = P[:, None] + size[:, None, None] * ((loc[None, :, :1] - .15) * d[:, None] + loc[None, :, 1:2] * s[:, None] + loc[None, :, 2:] * n[:, None])
    cell = np.array([(0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (0, 2)])[rng.integers(0, 7, k)]
    old = rng.random(k) < .02
    cell[old] = (1, 2)
    uv = (np.stack([loc[:, 0], loc[:, 1] + .5], -1)[None] * .94 + .03 + cell[:, None]) / 3
    uv[..., 1] = 1 - uv[..., 1]
    c = np.ones((k, 6, 4))
    c[..., 0] = rng.uniform(.55, 1, (k, 1))
    c[..., 1] = loc[None, :, 0] * .25
    c[..., 2] = rng.random((k, 1))
    nn = np.repeat((n * .6 + N * .4)[:, None], 6, 1)
    t = (q[None] + np.arange(k)[:, None, None] * 6).reshape(-1, 3)
    f.add("ivy", V.reshape(-1, 3), t, uv.reshape(-1, 2), nn.reshape(-1, 3), c.reshape(-1, 4), group)


SQUARE = (-14.5, 14.5, -36.0, -7.9)      # 마을 광장(../square)이 차지하는 네모. 이 안에는 심지 않는다


def in_square(x, y, margin=0.0):
    return (x > SQUARE[0] - margin) & (x < SQUARE[1] + margin) & (y > SQUARE[2] - margin) & (y < SQUARE[3] + margin)


def land_height(x, y):
    """골목 바깥 땅. 아치 너머로는 골짜기로 내려갔다가 먼 언덕으로 올라간다."""
    x, y = np.asarray(x, float), np.asarray(y, float)
    d = np.abs(x - center(np.clip(y, Y0, Y1)))
    base = ground(np.clip(y, Y0, 48))
    t = np.clip((y - 34) / 120, 0, 1)
    base = base * (1 - t) + -7 * (t * t * (3 - 2 * t)) + np.minimum(0, base) * t * 0
    far = np.clip((np.hypot(x * .9, y) - 130) / 190, 0, 1)
    hills = far**1.4 * (26 + 20 * fbm(x * .006 + 3, y * .006, 71, 3)) + far * 5 * fbm(x * .03, y * .03, 72)
    swell = .5 * fbm(x * .06, y * .06, 73, 3) * np.clip((d - 4) / 10, 0, 1) * (1 + 2 * t)
    side = np.clip((d - 14) / 60, 0, 1) ** 1.5 * 4 * (1 - t)
    under = -1.6 * np.clip(inn.depth_inside(x, y) / .35, 0, 1) - .7 * np.clip((2.1 - d) / .25, 0, 1) * (y < Y1 - .2) * (y > Y0 - .5) - .7 * in_square(x, y, -.5)
    return base + hills + swell + side + under + .06


def land(f):
    a = np.concatenate([-np.geomspace(260, 2.2, 50), np.linspace(-2.0, 2.0, 9), np.geomspace(2.2, 260, 50)])
    yy = np.concatenate([-np.geomspace(140, 38, 10), np.linspace(-36.6, -9, 35), np.linspace(-8, 48, 70), 48 + np.geomspace(1, 300, 64)])
    X, Y = np.meshgrid(a, yy)
    X = X + center(np.clip(Y, Y0, Y1))
    Z = land_height(X, Y)
    v = np.stack([X, Y, Z], -1).reshape(-1, 3)
    r, c = X.shape
    i = np.arange(r * c).reshape(r, c)
    t = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1).reshape(-1, 3),
                        np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 3)])
    col = np.ones((len(v), 4))
    # 밭과 풀밭이 섞인 들판
    field = np.floor(fbm(v[:, 0] * .012 + 9, v[:, 1] * .02, 91, 2) * 5) / 5
    col[:, 0], col[:, 1] = .5 + .5 * field, .5 + .5 * fbm(v[:, 0] * .08, v[:, 1] * .08, 92)
    f.add("land", v, t, v[:, :2] / 2.6, vertex_normals(v, t), col, "land")


def castle(f, pos, scale=1.0):
    """안개 너머로 윤곽만 보이는 언덕 위의 성."""
    rng = np.random.default_rng(2)
    V, T, C = [], [], []

    def lathe(x, y, prof, n=18, col=(1, 0, 0, 1)):
        a = np.linspace(0, 2 * np.pi, n + 1)
        base = sum(map(len, V))
        V.append(np.concatenate([np.stack([x + r * np.cos(a), y + r * np.sin(a), np.full(n + 1, z)], -1) for r, z in prof]))
        C.append(np.tile(col, (len(prof) * (n + 1), 1)))
        for j in range(len(prof) - 1):
            i = base + j * (n + 1) + np.arange(n)[:, None]
            T.append(np.concatenate([i + [0, 1, n + 2], i + [0, n + 2, n + 1]]))

    def box(x0, x1, y0, y1, z0, z1):
        base = sum(map(len, V))
        V.append(np.array([(x, y, z) for z in (z0, z1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))], float))
        C.append(np.tile((1, 0, 0, 1), (8, 1)))
        T.append(base + np.array([(0, 1, 5), (0, 5, 4), (1, 2, 6), (1, 6, 5), (2, 3, 7), (2, 7, 6), (3, 0, 4), (3, 4, 7), (4, 5, 6), (4, 6, 7)]))

    for x, y, r, h, roof in ((0, 0, 4.2, 38, 13), (-11, -3, 3.2, 25, 10), (10, -2, 3.4, 28, 10), (-20, 4, 3.6, 17, 8),
                             (21, 3, 3.8, 19, 9), (5, 7, 2.2, 33, 9), (-5, 8, 2.6, 29, 9), (15, 9, 2.0, 23, 7)):
        lathe(x, y, [(r * 1.1, -14), (r, 2), (r * .95, h - 2.4), (r * 1.18, h - 1.4), (r * 1.18, h)])
        lathe(x, y, [(r * 1.38, h - .1), (r * .75, h + roof * .42), (.04, h + roof)], col=(0, 0, 0, 1))
        for k in range(int(h / 7)):
            a = -np.pi / 2 + rng.uniform(-.9, .9)
            lathe(x + np.cos(a) * r * .97, y + np.sin(a) * r * .97, [(.32, h * .35 + k * 5), (.32, h * .35 + k * 5 + 1.5)], 4, (0, 1, 0, 1))
    for (x0, x1, y0, h) in ((-20, 0, -1, 13), (0, 21, -1, 14), (-11, 10, 2, 20)):
        box(x0, x1, y0, y0 + 2.5, -14, h)
        for x in np.arange(x0 + .6, x1 - .6, 2.2):
            box(x, x + 1.2, y0, y0 + .8, h - .2, h + 1.3)
    v = np.concatenate(V)
    t = np.concatenate(T)
    v = v * scale + pos
    f.add("castle", v, t, v[:, [0, 2]] / 4, vertex_normals(v, t), np.concatenate(C), "castle")


def grow(f, models):
    rng = np.random.default_rng(42)
    wall_side = lambda y: 1.0
    # 담 밑과 돌 틈의 풀
    pos, kind = [], []
    for side in (-1, 1):
        for y in np.arange(Y0 + .6, Y1, .034):
            if side < 0 and (HOUSE_Y[0] + 5.2 < y < HOUSE_Y[0] + 6.6 or 32.0 < y < 33.5):
                continue
            clump = noise(y * .8, side * 5, 31) * .5 + .5
            if rng.random() > .25 + .85 * clump:
                continue
            off = HALF - .02 - abs(rng.normal(0, .13)) * (.6 + clump)
            pos.append((center(y) + side * off, y, ground(y) + .055))
            kind.append(clump)
    for _ in range(500):   # 길 가운데의 작은 풀
        y, x = rng.uniform(Y0 + 1, Y1), rng.uniform(-1.3, 1.3)
        if fbm(x * .8, y * .8, 21) * 2.6 - 1.25 > .1:
            pos.append((center(y) + x, y, ground(y) + .02))
            kind.append(-1)
    pos, kind = np.array(pos), np.array(kind)
    near = np.where(kind < 0, 0, np.where(rng.random(len(pos)) < .22 + kind * .4, 1, 2))
    names = {0: ["g_tiny"], 1: ["g_tall", "g_small", "g_mid"], 2: ["g_small", "b_a", "b_b", "g_tiny"]}
    for k, opts in names.items():
        pick = rng.integers(0, len(opts), len(pos))
        for i, nm in enumerate(opts):
            s = (near == k) & (pick == i)
            if s.any():
                mat = "grass_bermuda_01" if nm[0] == "b" else "grass_medium_01"
                f.scatter(mat, models[nm], pos[s], rng.uniform(0, 6.28, s.sum()), rng.uniform(1.2, 2.3, s.sum()), "grass", rng)
    # 고사리, 애기똥풀, 민들레, 쐐기풀, 일일초
    def along(n, lo, hi, side, inset=(.12, .3)):
        y = rng.uniform(lo, hi, n)
        return np.stack([center(y) + side * (HALF - rng.uniform(*inset, n)), y, ground(y) + .05], -1)
    for nm, mat, spots in (
            ("fern_a", "fern_02", [(3, 6, 14, 1), (3, 14, 23, -1), (2, -6, 2, 1)]),
            ("fern_b", "fern_02", [(2, 8, 13, 1), (2, 15, 23, -1), (2, -7, 1, -1), (2, 17, 23, 1)]),
            ("celandine_a", "celandine_01", [(16, 0, 6, 1), (12, -6, 3, -1), (20, 13, 22, -1), (12, 14, 22, 1)]),
            ("celandine_b", "celandine_01", [(18, -3, 12, 1), (14, -6, 3, -1), (16, 13, 22, -1)]),
            ("dandelion", "dandelion_01", [(4, -4, 10, 1), (3, 5, 8, -1), (3, 14, 22, 1)]),
            ("nettle", "nettle_plant", [(9, 2, 5, 1), (7, 13, 16, -1), (6, 19, 23, 1)]),
            ("weed", "weed_plant_02", [(6, -5, 14, 1), (5, -5, 3, -1), (4, 13, 20, -1)])):
        P = np.concatenate([along(*s[:3], s[3]) for s in spots])
        sc = {"fern_a": 1.1, "fern_b": .75, "nettle": 2.6, "dandelion": 1.0, "weed": 1.3}.get(nm, 1.05)
        f.scatter(mat, models[nm], P, rng.uniform(0, 6.28, len(P)), rng.uniform(.75, 1.2, len(P)) * sc, "plants", rng, up=.55)
    # 담 위의 풀
    P = []
    for _ in range(150):
        side = rng.choice([-1, 1])
        y = rng.uniform(Y0 + .5, ARCH_Y - .5)
        if side < 0 and HOUSE_Y[0] - .2 < y < HOUSE_Y[1] + .2 or noise(y * .7, side * 3, 8) < -.1:
            continue
        h = right_height(y) if side > 0 else float(left_height(y))
        P.append((center(y) + side * (HALF + rng.uniform(.0, .4)), y, ground(y) + h + .1))
    f.scatter("grass_medium_01", models["g_small"], np.array(P), rng.uniform(0, 6.28, len(P)), rng.uniform(.6, 1.1, len(P)), "grass", rng)

    # 담쟁이: 오른쪽 담, 집 모서리, 아치
    def right_wall(u, v):
        h = right_height(u)
        over = np.clip(v - h, 0, .55)
        P = np.stack([center(u) + HALF - .06 + over * 1.0, u, ground(u) + np.minimum(v, h + .12)], -1)
        N = np.stack([-np.where(v < h, 1.0, .25), u * 0, np.where(v < h, .1, 1.0)], -1)
        return P, N / np.linalg.norm(N, axis=1, keepdims=True)
    st = [(rng.normal(6.0, .8), 0) for _ in range(24)] + [(rng.normal(15.8, 1.0), 0) for _ in range(20)] + [(rng.normal(-3.2, .7), 0) for _ in range(12)] + [(rng.normal(3.4, .4), 0) for _ in range(8)]
    ivy(f, right_wall, st, 62, rng, "ivy", bounds=lambda u, v: v < 2.55 and u < ARCH_Y - .4)
    left_wall = lambda u, v: (np.stack([center(u) - HALF + .06 - np.clip(v - 1.85, 0, .5), u, ground(u) + np.minimum(v, 1.98)], -1),
                              np.stack([np.ones_like(u), u * 0, .2 + (v > 1.85) * 1.5], -1) / 1.2)
    ivy(f, left_wall, [(rng.normal(19.6, 1.4), 0) for _ in range(20)], 55, rng, "ivy", bounds=lambda u, v: v < 2.05 and 12.8 < u < ARCH_Y - .4)
    arch = lambda u, v: (np.stack([center(ARCH_Y) + u, np.full_like(u, ARCH_Y - .47), ground(ARCH_Y) + v], -1),
                         np.tile([0, -1., .1], (len(u), 1)))
    inside = lambda u, v: (abs(u) > 1.15 and v < 1.8) or np.hypot(u, v - 1.75) > 1.2
    ivy(f, arch, [(rng.normal(1.9, .3), 0) for _ in range(16)], 90, rng, "ivy", bounds=lambda u, v: v < 4.3 and abs(u) < 2.65 and inside(u, v))
    corner = lambda u, v: (np.stack([-HALF - u, np.full_like(u, HOUSE_Y[0] - .06), v], -1), np.tile([0, -1., .1], (len(u), 1)))
    ivy(f, corner, [(rng.normal(1.5, .5), 0) for _ in range(20)], 48, rng, "ivy", bounds=lambda u, v: v < 2.45 and u > .05 and not (1.5 < u < 2.7 and v > .9))

    # 나무
    T = lambda x, y: (x, y, float(land_height(x, y)) - .1)
    tree(f, "island_tree_01", T(4.9, 13.2), 2.2, 1.55, 1, "tree1", card=.5)
    tree(f, "tree_small_02", T(4.6, 18.6), .8, 1.55, 2, "tree2", card=.62)
    tree(f, "island_tree_01", T(-5.4, 17.8), .4, 1.45, 3, "tree3", card=.5)
    tree(f, "tree_small_02", T(-7.6, -1.6), 2.8, 1.45, 4, "tree4", card=.62)
    tree(f, "tree_small_02", T(17.6, -22.4), 1.4, 1.5, 5, "tree5", card=.62)
    tree(f, "island_tree_01", T(-16.6, -10.2), 5.0, 1.5, 6, "tree6", card=.5)
    tree(f, "tree_small_02", T(6.6, 1.6), 4.0, 1.15, 7, "tree7", card=.62)
    # 담 너머 풀밭과 들꽃
    M = []
    while len(M) < 9000:
        if rng.random() < .55:   # 아치 너머 들판
            y = 26 + 85 * rng.random() ** 1.5
            x = float(center(min(y, Y1))) + rng.uniform(-1, 1) * (9 + (y - 26) * .62)
        else:                    # 골목 양옆
            y, side = rng.uniform(-13, 30), rng.choice([-1, 1])
            x = float(center(np.clip(y, Y0, Y1))) + side * (HALF + .75 + 17 * rng.random() ** 1.5)
        off = abs(x - float(center(np.clip(y, Y0, Y1))))
        if in_square(x, y) or inn.depth_inside(x, y) > -.4 or off < HALF + .75 and Y0 < y < Y1 + .4 or (x < -HALF and x > -HALF - HOUSE_D - .8 and HOUSE_Y[0] - .8 < y < HOUSE_Y[1] + .8):
            continue
        if noise(x * .22, y * .22, 61) + rng.uniform(-.5, .5) < -.55:
            continue
        M.append((x, y, float(land_height(x, y)) - .04))
    f.tufts(np.array(M), rng)
    k = 0
    for _ in range(4000):
        x, y = rng.uniform(-150, 150), rng.uniform(34, 290)
        d = abs(x - center(min(y, Y1)))
        dens = noise(x * .02, y * .02, 55) + (.35 if y > 150 else 0)
        if d < 5.5 or dens < .25 or (abs(x + 2) < 14 and y < 120) or (abs(x + 16) < 30 and 215 < y < 262):
            continue
        s = rng.uniform(1.1, 2.4)
        tree(f, "tree_small_02", T(x, y), rng.uniform(0, 6.28), s, 100 + k, "far", keep=.24 if y < 120 else .09, card=1.15 if y < 120 else 1.9, low=True)
        k += 1
        if k > 230:
            break
    for i in range(60):   # 옆 뜰의 덤불
        side = rng.choice([-1, 1])
        y = rng.uniform(-14, 44)
        x = center(np.clip(y, Y0, Y1)) + side * rng.uniform(5.5, 16)
        if in_square(x, y, 2.0) or inn.depth_inside(x, y) > -1.6 or side < 0 and HOUSE_Y[0] - 2 < y < HOUSE_Y[1] + 1 and abs(x) < 10:
            continue
        tree(f, "tree_small_02", T(x, y), rng.uniform(0, 6.28), rng.uniform(.7, 1.3), 500 + i, "yard", keep=.22, card=1.2, low=True)
    for i in range(34):   # 광장의 집들 뒤로 보이는 나무
        t = rng.uniform(np.radians(150), np.radians(390))
        r = rng.uniform(26, 46)
        x, y = r * np.cos(t), -20 + r * np.sin(t)
        tree(f, "tree_small_02", T(x, y), rng.uniform(0, 6.28), rng.uniform(1.5, 2.3), 700 + i, "far", keep=.24, card=1.15, low=True)
    land(f)
    castle(f, (-17, 248, float(land_height(-17, 248)) + 1), 1.0)
