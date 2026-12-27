"""숲 너머의 옛 유적: 무너진 마당, 지하로 내려가는 계단, 어두운 방들.

bv python ruin.py model       돌 하나하나를 쌓은 모형과 부딪히는 벽: game/ruin/models/ruin.glb, game/ruin/plan.json
bv python ruin.py textures    그림: game/ruin/textures

마디 이름은 <조각>__<재질>. 자리는 세상의 좌표 그대로다(y가 위). 유적의 자리와 땅의 구멍은 ../forest/plan.py가 정한다.
정점 색: R 가림, G 돌마다 다른 밝기, B 이끼가 낄 만한 정도.
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../forest"))
import glb                              # noqa: E402
import plan as P                        # noqa: E402

GAME = os.path.join(HERE, "../../game/ruin")
TOP = P.COURT                           # 마당의 높이
F1, F2, F3 = -9.4, -10.4, -10.0         # 지하 첫 바닥, 홀, 보물이 있는 단
SCALE = 1.7                             # 그림 한 장이 덮는 길이(m)
S = {}                                  # (조각, 재질): [부품]
SOLID = []                              # 부딪히는 상자
g = np.random.default_rng(77)
A = lambda *k: np.array(k, float)


def put(piece, surface, part):
    S.setdefault((piece, surface), []).append(part)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def quads(V, N, UV, C, idx):
    """네모들을 부품으로. idx는 (n, 4). 법선 쪽이 앞면이 되게 뒤집는다"""
    idx = np.asarray(idx)
    t = np.concatenate([idx[:, [0, 1, 2]], idx[:, [0, 2, 3]]])
    t = t[(t[:, 1] != t[:, 2])]
    f = np.cross(V[t[:, 1]] - V[t[:, 0]], V[t[:, 2]] - V[t[:, 0]])
    # 고도와 glTF는 시계 반대 방향이 앞면이다
    t = np.where(((f * N[t].sum(1)).sum(1) < 0)[:, None], t[:, ::-1], t)
    return V, t, UV, N, C


def join(parts):
    out, o = [[] for _ in range(5)], 0
    for p in parts:
        for box, a, k in zip(out, p, (0, o, 0, 0, 0)):
            box.append(np.asarray(a) + k)
        o += len(p[0])
    return tuple(np.concatenate(k) for k in out)


def rock(middle, size, turn=None, wear=.05, rough=.02, tone=None, moss=1.0, ao=None, faces=range(6)):
    """다듬은 돌 하나. 모서리가 닳아 둥글고 여덟 귀퉁이가 조금씩 어긋나 있다"""
    half = np.asarray(size, float) / 2
    R = np.eye(3) if turn is None else np.asarray(turn, float)
    b = np.minimum(wear / half, .45)
    corner = {}
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                corner[sx, sy, sz] = A(sx, sy, sz) * half + g.normal(0, rough, 3) * np.minimum(half * 4, 1)

    def at(s):
        w = [(1 + s[k] * d) / 2 for k in range(3) for d in (-1, 1)]
        return sum(corner[x, y, z] * w[(x + 1) // 2] * w[2 + (y + 1) // 2] * w[4 + (z + 1) // 2] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1))
    tone = g.uniform(.72, 1.08) if tone is None else tone
    shift = g.random(2)
    V, N, UV, idx = [], [], [], []

    def face_uv(p, k):
        a, c = [i for i in range(3) if i != k]
        q = p[[c, a]] if k == 0 else p[[a, c]]
        return q / SCALE + shift + k * .37

    def quad(points, normals, k):
        o = len(V)
        for p, n in zip(points, normals):
            V.append(p), N.append(n), UV.append(face_uv(p, k))
        idx.append([o, o + 1, o + 2, o + 3])
    axis = np.eye(3)
    inner = lambda k, s, i, a, c, j: at(axis[k] * s + axis[i] * a * (1 - b[i]) + axis[j] * c * (1 - b[j]))
    for f in faces:
        k, s = f // 2, 1 if f % 2 else -1
        i, j = [q for q in range(3) if q != k]
        n = axis[k] * s
        quad([inner(k, s, i, a, c, j) for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [n] * 4, k)
    for k in range(3):                      # 모서리 열둘: 두 면의 법선을 잇는다
        i, j = [q for q in range(3) if q != k]
        for a in (-1, 1):
            for c in (-1, 1):
                if not (i * 2 + (a > 0) in faces or j * 2 + (c > 0) in faces):
                    continue
                e = [at(axis[i] * a + axis[j] * c * (1 - b[j]) + axis[k] * q * (1 - b[k])) for q in (-1, 1)]
                h = [at(axis[j] * c + axis[i] * a * (1 - b[i]) + axis[k] * q * (1 - b[k])) for q in (-1, 1)]
                quad([e[0], e[1], h[1], h[0]], [axis[i] * a, axis[i] * a, axis[j] * c, axis[j] * c], i)
    for sign in np.ndindex(2, 2, 2):         # 꼭짓점 여덟: 모서리 셋이 만나는 세모
        q = np.array(sign) * 2 - 1
        if not any(m * 2 + (q[m] > 0) in faces for m in range(3)):
            continue
        o = len(V)
        for m in range(3):
            p = at(np.array([q[r] * (1 if r == m else 1 - b[r]) for r in range(3)]))
            V.append(p), N.append(axis[m] * q[m]), UV.append(face_uv(p, 1))
        idx.append([o, o + 1, o + 2, o + 2])
    V, N, UV = np.array(V) @ R.T + middle, np.array(N) @ R.T, np.array(UV)
    c = np.ones((len(V), 4))
    c[:, 0] = np.clip(.72 + .28 * (N[:, 1] * .5 + .5), 0, 1) if ao is None else ao(V, N)
    c[:, 1], c[:, 2] = tone, moss
    return quads(V, N, UV, c, idx)


def spin(yaw=0.0, pitch=0.0, roll=0.0):
    c, s = np.cos, np.sin
    Y = np.array([[c(yaw), 0, s(yaw)], [0, 1, 0], [-s(yaw), 0, c(yaw)]])
    X = np.array([[1, 0, 0], [0, c(pitch), -s(pitch)], [0, s(pitch), c(pitch)]])
    Z = np.array([[c(roll), -s(roll), 0], [s(roll), c(roll), 0], [0, 0, 1]])
    return Y @ X @ Z


def masonry(piece, at, U, V, course=.42, length=.85, keep=None, bend=1, out=.022, ao=None, moss=.25, back="dirt", deep=.10, spill=(0, 0, 0, 0)):
    """at(u, v)가 그리는 면을 줄눈을 어긋나게 쌓은 돌로 덮는다. at은 자리를, 법선은 안쪽을 돌려준다"""
    v = V[0]
    rows = max(1, round((V[1] - V[0]) / course))
    tall = (V[1] - V[0]) / rows
    parts = []
    for r in range(rows):
        cuts, u = [U[0]], U[0] + length * g.uniform(.35, 1.0)
        while u < U[1] - length * .35:
            cuts.append(u)
            u += length * g.uniform(.65, 1.35)
        cuts.append(U[1])
        for a, b in zip(cuts, cuts[1:]):
            if keep is not None and not keep((a + b) / 2, v + tall / 2):
                continue
            gap, bev = .008, min(.034, (b - a) * .3, tall * .3)
            push, shift, tone = g.normal(0, out), g.random(2), g.uniform(.74, 1.06)
            su = max(1, int(np.ceil((b - a) / .55))) if bend > 1 else 1
            iu, iv = np.linspace(a + gap + bev, b - gap - bev, su + 1), np.linspace(v + gap + bev, v + tall - gap - bev, bend + 1)
            uu, vv = np.meshgrid(iu, iv)
            tip = g.normal(0, .007, uu.shape)
            p, n = at(uu.ravel(), vv.ravel())
            p = p + n * (push + tip.ravel())[:, None]
            m = lambda i, j: i * (su + 1) + j
            Vx, Nx, UVx = [p], [n], [np.stack([uu.ravel(), vv.ravel()], -1) / SCALE + shift]
            idx = [[m(i, j), m(i, j + 1), m(i + 1, j + 1), m(i + 1, j)] for i in range(bend) for j in range(su)]
            # 네 모서리는 줄눈 안으로 굽어 들어간다
            rim = [(uu[0], vv[0], (0, -1)), (uu[-1], vv[-1], (0, 1)), (uu[:, 0], vv[:, 0], (-1, 0)), (uu[:, -1], vv[:, -1], (1, 0))]
            edge = [tip[0], tip[-1], tip[:, 0], tip[:, -1]]
            for (ru, rv, (du, dv)), te in zip(rim, edge):
                ou, ov = ru + du * bev, rv + dv * bev
                ou = np.clip(ou, a + gap, b - gap) if dv else ou
                p0, n0 = at(ru, rv)
                p1, n1 = at(ou, ov)
                side = unit(at(ru + du * .01, rv + dv * .01)[0] - at(ru - du * .01, rv - dv * .01)[0])
                k = sum(map(len, Vx))
                w = len(ru)
                Vx += [p0 + n0 * (push + te)[:, None], p1 + n1 * (push - bev * .9), at(ou, ov)[0] - n1 * deep]
                Nx += [n0, unit(n0 * .45 + side), side]
                uv0 = np.stack([ru, rv], -1) / SCALE + shift
                UVx += [uv0, np.stack([ou, ov], -1) / SCALE + shift, np.stack([ou + du * .08, ov + dv * .08], -1) / SCALE + shift]
                for q in (0, 1):
                    idx += [[k + q * w + i, k + q * w + i + 1, k + (q + 1) * w + i + 1, k + (q + 1) * w + i] for i in range(w - 1)]
            # 네 귀퉁이를 메운다. rim의 끝점끼리 잇는다
            starts = np.cumsum([len(p)] + [3 * len(e) for e in edge])
            for i, (x, ex) in enumerate(((0, 0), (0, -1), (1, 0), (1, -1))):          # (아래/위, 왼쪽/오른쪽)
                y, w1 = 2 + (ex == -1), len(edge[x])
                w2 = len(edge[y])
                a1 = 0 if ex == 0 else w1 - 1
                a2 = 0 if x == 0 else w2 - 1
                k1, k2 = starts[x] + a1, starts[y] + a2
                idx += [[k1, k1 + w1, k2 + w2, k2], [k1 + w1, k2 + w2, k2 + 2 * w2, k1 + 2 * w1]]
            Vx, Nx, UVx = np.concatenate(Vx), np.concatenate(Nx), np.concatenate(UVx)
            c = np.ones((len(Vx), 4))
            c[:, 0] = ao(Vx, Nx) if ao else 1
            c[len(p):, 0] *= np.tile(np.concatenate([[1.0], [.6], [.15]]), 1)[[(i // 1) % 3 for i in range(3)]][np.concatenate([np.repeat([0, 1, 2], len(e)) for e in edge])]
            c[:, 1], c[:, 2] = tone, moss
            parts.append(quads(Vx, Nx, UVx, c, idx))
        v += tall
    put(piece, "stone", join(parts))
    if back:
        U, V = (U[0] - spill[0], U[1] + spill[1]), (V[0] - spill[2], V[1] + spill[3])         # 벽과 천장이 만나는 틈을 막는다
        nu, nv = max(2, int((U[1] - U[0]) / .8)), max(2, int((V[1] - V[0]) / (.8 if bend == 1 else .3)))
        uu, vv = np.meshgrid(np.linspace(*U, nu + 1), np.linspace(*V, nv + 1))
        p, n = at(uu.ravel(), vv.ravel())
        p = p - n * (.080 + .010 * np.sin(uu.ravel() * 5.1 + vv.ravel() * 3.7))[:, None]
        c = np.ones((len(p), 4))
        c[:, 0], c[:, 1], c[:, 2] = .5 * (ao(p, n) if ao else 1), .9, moss
        m = lambda i, j: i * (nu + 1) + j
        put(piece, back, quads(p, n, np.stack([uu.ravel(), vv.ravel()], -1) / 1.3, c, [[m(i, j), m(i, j + 1), m(i + 1, j + 1), m(i + 1, j)] for i in range(nv) for j in range(nu)]))


def plane(origin, along, up, normal):
    """평평한 면: u는 along, v는 up 쪽"""
    origin, along, up, normal = (np.asarray(k, float) for k in (origin, along, up, normal))
    return lambda u, v: (origin + np.multiply.outer(u, along) + np.multiply.outer(v, up), np.broadcast_to(normal, (len(np.atleast_1d(u)), 3)).copy())


def lathe(middle, rings, n=14, tone=1.0, moss=.4, noise=.008, uv=1.0, sharp=False):
    """돌려 깎은 돌. rings: [(반지름, 높이)]"""
    parts = []
    k = np.linspace(0, 2 * np.pi, n + 1)
    wob = g.normal(0, noise, (len(rings), n + 1))
    wob[:, -1] = wob[:, 0]
    shift = g.random(2)
    for i in range(len(rings) - 1):
        (r0, y0), (r1, y1) = rings[i], rings[i + 1]
        slope = unit(A(y1 - y0, r0 - r1))
        p0 = np.stack([np.cos(k) * (r0 + wob[i]), np.full(n + 1, y0), np.sin(k) * (r0 + wob[i])], -1) + middle
        p1 = np.stack([np.cos(k) * (r1 + wob[i + 1]), np.full(n + 1, y1), np.sin(k) * (r1 + wob[i + 1])], -1) + middle
        nn = np.stack([np.cos(k) * slope[0], np.full(n + 1, slope[1]), np.sin(k) * slope[0]], -1)
        run = max(r0, r1, .05) * k
        flat = abs(slope[1]) > .8
        uvs = [np.stack([q[:, 0] - middle[0], q[:, 2] - middle[2]], -1) / SCALE * uv + shift if flat else np.stack([run, np.full(n + 1, y)], -1) / SCALE * uv + shift for q, y in ((p0, y0), (p1, y1))]
        c = np.ones((2 * (n + 1), 4))
        c[:, 0], c[:, 1], c[:, 2] = .75 + .25 * max(slope[1], 0), tone, moss
        parts.append(quads(np.concatenate([p0, p1]), np.concatenate([nn, nn]), np.concatenate(uvs), c, [[j, j + 1, n + 2 + j, n + 1 + j] for j in range(n)]))
    return join(parts)


def tube(points, r0, r1, n=6, seed=0, tone=1.0):
    """뿌리"""
    p = P.spline(points, .16) if np.shape(points)[1] == 2 else curve(points, .14)
    q = np.random.default_rng(seed)
    p = p + q.normal(0, .006, p.shape)
    m = len(p)
    along = unit(np.gradient(p, axis=0))
    side = unit(np.cross(along, A(.3, .2, 1)))
    up = np.cross(along, side)
    r = np.linspace(r0, r1, m) * (1 + .18 * np.sin(np.arange(m) * .9 + seed))
    r[0] *= .15                             # 끝을 오므려 속이 들여다보이지 않게 한다
    k = np.linspace(0, 2 * np.pi, n + 1)
    nn = side[:, None] * np.cos(k)[None, :, None] + up[:, None] * np.sin(k)[None, :, None]
    v = p[:, None] + nn * r[:, None, None]
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    uv = np.stack([np.broadcast_to(k / 6.283, (m, n + 1)), np.broadcast_to(run[:, None] / .7, (m, n + 1))], -1)
    c = np.ones((m * (n + 1), 4))
    c[:, 0], c[:, 1], c[:, 2] = .85, tone, .3
    i = lambda a, b: a * (n + 1) + b
    return quads(v.reshape(-1, 3), nn.reshape(-1, 3), uv.reshape(-1, 2), c, [[i(a, b), i(a, b + 1), i(a + 1, b + 1), i(a + 1, b)] for a in range(m - 1) for b in range(n)])


def curve(points, step):
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        t = np.linspace(0, 1, max(2, int(np.linalg.norm(p[i + 1] - p[i]) / step)), endpoint=False)[:, None]
        a, b, c, d = p[i - 1:i + 3]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (-a + 3 * b - 3 * c + d) * t**3))
    return np.vstack(out + [p[-2]])


def box(x0, x1, y0, y1, z0, z1, yaw=0.0):
    """부딪히는 상자"""
    SOLID.append([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0, yaw, 0.0])


def ramp(x0, x1, za, ya, zb, yb, thick=.5):
    """za의 높이 ya에서 zb의 높이 yb로 가는 비탈"""
    run, rise = zb - za, yb - ya
    pitch = -np.arctan2(rise, run) if run > 0 else np.arctan2(rise, -run)
    long = np.hypot(run, rise)
    n = unit(A(0, abs(run), -rise * np.sign(run)))
    m = A((x0 + x1) / 2, (ya + yb) / 2, (za + zb) / 2) - n * thick / 2
    SOLID.append([*m, x1 - x0, thick, long + .1, 0.0, pitch])


# --- 마당 -----------------------------------------------------------------

LEFT, RIGHT, BACK, FRONT = -39.3, -24.7, -127.9, -114.1
THICK = .72
GATE = 1.05                             # 정문의 반폭


def ground(x, z):
    return float(P.height(np.array([x]), np.array([z]))[0])


def ruined_wall(a, b, tops, course=.40):
    """a에서 b로 이어지는 무너진 벽. tops: [(0~1, 높이)] 사이를 잇고 돌마다 조금씩 어긋난다"""
    a, b = A(*a), A(*b)
    along, length = unit(b - a), np.linalg.norm(b - a)
    yaw = np.arctan2(-along[1], along[0])
    R = spin(yaw)
    across = A(-along[1], along[0])
    at, high = np.array(tops)[:, 0] * length, np.array(tops)[:, 1]
    r = 0
    while r * course < high.max():
        y = r * course
        u = -g.uniform(0, .5)
        while u < length:
            w = g.uniform(.55, 1.15)
            lo, hi = max(u, 0), min(u + w, length)
            u += w
            if hi - lo < .18:
                continue
            m = (lo + hi) / 2
            top = np.interp(m, at, high) + g.normal(0, .16)
            if y + course * .6 > top:
                continue
            edge = top - y < course * 1.7                 # 맨 위의 돌은 비뚤고 일부는 안쪽으로 밀려 있다
            two = g.random() < .75                          # 앞뒤 두 겹
            for q in ((-.25, .25) if two else (0,)):
                p = a + along * m + across * (q * THICK * 1.0 + g.normal(0, .015 + .05 * edge))
                size = (hi - lo - .012, course - .012 - (.05 * g.random() if edge else 0), THICK * (.5 if two else 1.0) + g.normal(0, .02))
                put("court", "stone", rock(A(p[0], TOP + y + course / 2 - .06, p[1]), size, R @ spin(g.normal(0, .015 + .06 * edge), 0, g.normal(0, .004 + .035 * edge)), wear=.045 + .03 * edge, rough=.012, moss=.7 + .3 * edge,
                                           ao=lambda v, n, y=y: np.clip(.62 + .5 * (v[:, 1] - TOP + .1), .45, 1) * (.8 + .2 * n[:, 1])))
        r += 1
    # 부딪히는 벽: 높이가 비슷한 토막으로
    cuts = np.linspace(0, length, max(2, int(length / 1.2) + 1))
    for lo, hi in zip(cuts, cuts[1:]):
        h = np.interp((lo + hi) / 2, at, high)
        if h > .3:
            m = a + along * (lo + hi) / 2
            SOLID.append([m[0], TOP + h / 2 - .2, m[1], hi - lo + .05, h + .4, THICK + .06, yaw, 0.0])


def scatter(x, z, count, spread, big=.5, y=None, piece="court", moss=1.0):
    """굴러떨어진 돌"""
    for i in range(count):
        d = g.normal(0, spread, 2)
        px, pz = x + d[0], z + d[1]
        s = big * g.uniform(.25, 1.0) * np.exp(-np.hypot(*d) / spread / 3)
        size = A(s * g.uniform(.9, 1.6), s * g.uniform(.55, .9), s * g.uniform(.7, 1.1))
        base = ground(px, pz) if y is None else y
        put(piece, "stone", rock(A(px, base + size[1] * .32, pz), size, spin(g.uniform(0, 6.3), g.normal(0, .22), g.normal(0, .22)), wear=.05 * min(1, s * 2.5), rough=.03, moss=moss))
        if s > .34 and piece == "court":
            SOLID.append([px, base + size[1] * .3, pz, *(size * .85), 0.0, 0.0])


def column(x, z, high, base, capital=False, piece="court", r=.34):
    if capital or high > .8 or True:
        put(piece, "stone", rock(A(x, base + .11, z), (r * 2.9, .26, r * 2.9), wear=.05, moss=.8))
    put(piece, "stone", lathe(A(x, base + .22, z), [(r * 1.28, 0), (r * 1.30, .10), (r * 1.08, .17)], 16, moss=.8))
    y = .38
    while y < high:
        h = min(g.uniform(.55, .75), high - y)
        put(piece, "stone", lathe(A(x + g.normal(0, .012), base + y, z + g.normal(0, .012)), [(r * .93, 0), (r, .03), (r * 1.0, h - .03), (r * .93, h), (.0, h + (.02 if y + h < high - .01 else .05))], 16, g.uniform(.8, 1.05), .6, .010))
        y += h
    if capital:
        put(piece, "stone", lathe(A(x, base + y, z), [(r * .95, 0), (r * 1.05, .08), (r * 1.42, .30), (r * 1.46, .34)], 16, moss=.5))
        put(piece, "stone", rock(A(x, base + y + .43, z), (r * 3.0, .18, r * 3.0), spin(.02), wear=.03, moss=.8))
        y += .52
    SOLID.append([x, base + y / 2, z, r * 1.9, y, r * 1.9, 0.0, 0.0])


def arch(middle, half, spring, ring, thick, base, pieces=11, axis="x", piece="court", drop=(), tone=(.8, 1.05), moss=.6):
    """쐐기돌을 돌려 쌓은 홍예. 문은 axis 쪽으로 벌어져 있다"""
    for i in range(pieces):
        if i in drop:
            continue
        k = np.pi * (i + .5) / pieces
        r = half + ring / 2
        w = np.pi * r / pieces
        o = A(np.cos(k), np.sin(k)) * r
        m = A(middle[0] + (o[0] if axis == "x" else 0), base + spring + o[1], middle[1] + (0 if axis == "x" else o[0]))
        turn = spin(0 if axis == "x" else -np.pi / 2) @ spin(0, 0, k - np.pi / 2)
        key = i == pieces // 2
        put(piece, "stone", rock(m, (w * (1.0 + .16) - .012, ring + (.08 if key else 0), thick + (.05 if key else g.normal(0, .015))), turn, wear=.032, rough=.006, tone=g.uniform(*tone), moss=moss))


def court():
    x0, x1, z0, z1 = LEFT, RIGHT, BACK, FRONT
    mid = P.RUIN[0]
    # 정문과 그 양옆의 벽
    for s in (-1, 1):
        px = mid + s * (GATE + .46)
        for r in range(6):
            put("court", "stone", rock(A(px + g.normal(0, .01), TOP + r * .40 + .14, z1), (.92, .385, .86), spin(g.normal(0, .012)), wear=.045, rough=.012, moss=.6, ao=lambda v, n: np.clip(.6 + .4 * (v[:, 1] - TOP), .5, 1)))
        SOLID.append([px, TOP + 1.6, z1, .95, 3.6, .9, 0.0, 0.0])
        put("court", "stone", rock(A(px - s * .02, TOP + 2.40, z1), (1.08, .16, .98), wear=.035, moss=1))
    arch((mid, z1), GATE, 2.46, .46, .74, TOP, 11)
    ruined_wall((mid - GATE - .92, z1), (x0, z1), [(0, 3.3), (.18, 2.9), (.35, 1.6), (.6, 1.0), (.8, 1.7), (1, 2.3)])
    ruined_wall((mid + GATE + .92, z1), (x1, z1), [(0, 2.2), (.25, 1.0), (.5, .35), (.72, .5), (1, 1.1)])
    ruined_wall((x0, z1), (x0, z0), [(0, 2.3), (.12, 1.7), (.3, .8), (.5, .35), (.62, .9), (.85, 2.4), (1, 3.5)])
    ruined_wall((x1, z1), (x1, z0), [(0, 1.1), (.2, .5), (.45, 0), (.6, .3), (.8, 1.4), (1, 2.2)])
    # 계단 뒤의 높은 벽: 하늘이 비치는 창이 하나 남아 있다
    a, w = -32.0, .62
    ruined_wall((x0, z0), (a - w, z0), [(0, 3.5), (.4, 2.4), (.7, 3.4), (1, 4.3)])
    ruined_wall((a + w, z0), (x1, z0), [(0, 4.2), (.3, 3.2), (.55, 1.5), (.8, 1.0), (1, 2.2)])
    ruined_wall((a - w, z0), (a + w, z0), [(0, 1.35), (1, 1.35)])
    arch((a, z0), w, 2.75, .42, .70, TOP, 7)
    # 기둥: 온전한 것, 부러진 것, 쓰러진 것
    for x, z, h, cap in ((-36.0, -118.2, 2.9, True), (-28.0, -118.2, 1.25, False), (-36.0, -124.2, .75, False), (-28.0, -124.2, 2.3, False)):
        column(x, z, h, TOP, cap)
    R = spin(.62, np.pi / 2)
    for i in range(4):
        m = A(-27.4 + .70 * np.sin(.62) * i * 1.02 + 0.0, TOP + .30, -121.4 + .70 * np.cos(.62) * i * 1.02)
        v, t, uv, n, c = lathe(A(0, -.33, 0), [(0, -.01), (.31, 0), (.335, .03), (.335, .63), (.31, .66), (0, .67)], 16, g.uniform(.8, 1.05), .9, .012)
        Q = spin(0, 0, 0) @ R @ spin(g.uniform(0, 6))
        put("court", "stone", (v @ Q.T + m + A(g.normal(0, .03), 0, 0), t, uv, n @ Q.T, c))
    SOLID.append([-26.8, TOP + .28, -120.55, .62, .62, 2.85, .62, 0.0])
    for x, z, n, spread in ((-25.4, -118.9, 16, .75), (-26.8, -115.0, 14, .7), (-38.6, -120.9, 15, .7), (-36.6, -115.0, 10, .6), (-27.0, -127.2, 14, .7), (-23.6, -120.8, 9, .8), (-35.0, -124.6, 6, .5), (-28.6, -117.0, 5, .4)):
        scatter(x, z, n, spread, .62)
    # 바닥돌: 가장자리로 갈수록 빠지고 흙과 풀이 드러난다
    well = P.STAIRWELL

    def keep(u, v):
        x, z = x0 + u, z0 + v
        if well[0] - .55 < x < well[1] + .55 and well[2] - .3 < z < well[3] + .25:
            return False
        worn = P.fbm(np.array([x * .35]), np.array([z * .35]), 90, 2)[0]
        rim = min(x - x0, x1 - x, z - z0, z1 - z)
        return worn + g.normal(0, .10) < .02 + .16 * min(rim, 2.5) - .10 * (abs(x - mid) > 5)
    masonry("court", plane((x0, TOP + .035, z0), (1, 0, 0), (0, 0, 1), (0, 1, 0)), (.4, x1 - x0 - .4), (.4, z1 - z0 + .3), .72, .95, keep, out=.012, moss=.8, back=None, deep=.12)


def stairs():
    a, b, far, near = P.STAIRWELL
    steps = 22
    rise, run = (TOP - F1) / steps, (near - far) / steps
    for i in range(steps):
        y, z = TOP - i * rise, near - i * run
        for lo, hi in ((a, (a + b) / 2 + g.normal(0, .25)), (None, b)):
            lo = prev if lo is None else lo
            prev = hi
            put("stair", "stone", rock(A((lo + hi) / 2, y - rise * .9 + g.normal(0, .004), z - run / 2 - .03), (hi - lo - .008, rise * 1.8, run + .07), spin(0, g.normal(0, .008), g.normal(0, .008)), wear=.03, rough=.006, moss=.7,
                                       faces=(3, 5), ao=lambda v, n, z=z, run=run: np.where(n[:, 1] > .5, np.clip(.45 + (z - v[:, 2] + .05) * 0 + 1.9 * np.clip(v[:, 2] - (z - run), 0, .3), .4, 1), .75)))
    ramp(a, b, near - .08, TOP + .05, far, F1)
    shade = lambda v, n: np.clip(1.0 - .10 * (TOP - v[:, 1]), .5, 1)
    for x, d in ((a, 1), (b, -1)):
        # 계단을 따라 내려가는 옆벽
        def keep(u, v, x=x):
            return F1 + v + .55 > TOP - (u if d < 0 else near - far - u) / (near - far) * (TOP - F1) - .25 if False else True
        masonry("stair", plane((x, F1 - .1, near if d > 0 else far), (0, 0, -1 if d > 0 else 1), (0, 1, 0), (d, 0, 0)), (0, near - far), (0, TOP - F1 + .12), .40, .8, ao=shade, moss=.55, spill=(.1, .1, .1, 0))
        box(x - .5 if d > 0 else x, x if d > 0 else x + .5, F1 - .2, TOP - .02, far, near)
        # 둘레의 갓돌
        z = near + .1
        while z > far - .2:
            w = g.uniform(.6, .95)
            put("court", "stone", rock(A(x - d * .22, TOP + .10 + g.normal(0, .012), z - w / 2), (.46, .26, w - .02), spin(g.normal(0, .02), 0, g.normal(0, .02)), wear=.04, moss=.9))
            z -= w
        box(x - d * .22 - .23, x - d * .22 + .23, TOP - .2, TOP + .23, far - .3, near + .1)
    # 끝벽과 지하로 들어가는 문
    top = -6.95
    masonry("stair", plane((a, top + .30, far), (1, 0, 0), (0, 1, 0), (0, 0, 1)), (0, b - a), (0, TOP - top - .20), .40, .8, ao=shade, moss=.6, spill=(.1, .1, 0, 0))
    put("stair", "stone", rock(A((a + b) / 2, top + .16, far - .06), (b - a + .1, .34, .46), wear=.04, moss=.6))
    for s in (-1, 1):
        for i in range(6):
            put("stair", "stone", rock(A((a + b) / 2 + s * .93, F1 + .2 + i * .41, far - .12), (.22, .40, .5), wear=.035, moss=.4))
        box((a + b) / 2 + s * .93 - .12, (a + b) / 2 + s * .93 + .12, F1, top, far - .38, far + .12)
    for x in np.arange(a - .5, b + .6, .8):
        put("court", "stone", rock(A(x, TOP + .10, far - .20), (.78, .26, .44), spin(g.normal(0, .02)), wear=.04, moss=.9))
    box(a - .5, b + .5, TOP - .2, TOP + .23, far - .42, far + .02)
    box(a - .5, b + .5, top, TOP, far - .40, far)
    # 계단 틈을 비집고 내려온 뿌리
    for i, (x, z, low, r) in enumerate(((a, -125.2, -7.2, .05), (a, -124.6, -6.3, .035), (b, -126.1, -7.0, .045), (b, -123.4, -5.9, .03), (a, -126.5, -7.9, .03))):
        d = 1 if x == a else -1
        put("stair", "bark", tube([(x - d * .85, TOP - .12, z + .42), (x - d * .45, TOP + .13, z + .22), (x - d * .05, TOP + .24, z), (x + d * .05, TOP - .3, z - .1), (x + d * .045, (TOP + low) / 2, z + .12), (x + d * .06, low, z - .15)], r, r * .25, 6, i))


# --- 지하 -----------------------------------------------------------------

def nook(boxes):
    """방의 구석일수록 어두운 정도. boxes: [(x0, x1, y0, y1, z0, z1)]"""
    x0, x1, y0, y1, z0, z1 = boxes

    def ao(v, n):
        k = np.ones(len(v))
        for i, (lo, hi) in enumerate(((x0, x1), (y0, y1), (z0, z1))):
            d = np.minimum(np.abs(v[:, i] - lo), np.abs(hi - v[:, i]))
            k *= 1 - (.42 if i != 1 else .5) * np.exp(-d / .45) * (1 - np.abs(n[:, i]))
        return k
    return ao


BARE = .06                              # 바닥돌이 빠진 정도


def room(piece, x0, x1, z0, z1, floor, ceil, doors=(), vault=0.0, along="x", crack=None, holes=0.0, tiles=.75):
    """네모난 방. doors: [(어느 벽 'w e n s', 시작, 끝, 위 높이, 문턱)]. vault는 천장이 둥글게 솟은 높이"""
    ao = nook((x0, x1, floor, ceil, z0, z1))
    for side in "wens":
        ends = {"w": (z1, z0), "e": (z0, z1), "n": (x0, x1), "s": (x1, x0)}[side]
        fixed = {"w": x0, "e": x1, "n": z0, "s": z1}[side]
        normal = {"w": (1, 0, 0), "e": (-1, 0, 0), "n": (0, 0, 1), "s": (0, 0, -1)}[side]
        long = abs(ends[1] - ends[0])
        way = np.sign(ends[1] - ends[0])
        spot = (lambda u, y=0.0: (fixed, y, ends[0] + way * u)) if side in "we" else (lambda u, y=0.0: (ends[0] + way * u, y, fixed))
        direction = (0, 0, way) if side in "we" else (way, 0, 0)
        high = ceil + (0 if (along == "x") == (side in "ns") else vault)
        cuts = sorted([sorted((abs(a - ends[0]), abs(b - ends[0]))) + [top, sill] for s, a, b, top, sill in doors if s == side])

        def wall(lo, hi, y0, y1):
            if hi - lo < .06 or y1 - y0 < .06:
                return
            def keep(u, v):
                x, y, z = spot(u, v)
                if vault and high > ceil + 1e-6:          # 둥근 천장 위로 나가는 돌은 두지 않는다
                    q = (u - long / 2) / (long / 2)
                    if y - .2 > ceil + vault * np.sqrt(max(0, 1 - q * q)):
                        return False
                return g.random() > holes
            masonry(piece, plane(spot(0), direction, (0, 1, 0), normal), (lo, hi), (y0, y1), .42, .82, keep, ao=ao, moss=.12,
                    spill=(.16 * (lo < .01), .16 * (hi > long - .01), .16 * (y0 < floor + .01), .16 * (y1 > high - .01)))
            m0, m1 = spot(lo), spot(hi)
            t = .4
            n = A(*normal)
            c = [min(m0[0], m1[0]), max(m0[0], m1[0]), min(m0[2], m1[2]), max(m0[2], m1[2])]
            if side in "we":
                c[0], c[1] = (fixed - t, fixed) if n[0] > 0 else (fixed, fixed + t)
            else:
                c[2], c[3] = (fixed - t, fixed) if n[2] > 0 else (fixed, fixed + t)
            box(c[0], c[1], y0 - .3, y1, c[2], c[3])
        u = 0.0
        for lo, hi, top, sill in cuts:
            wall(u, lo, floor, high)
            wall(lo, hi, top + .26, high)
            if sill > floor + .05:
                wall(lo, hi, floor, sill)
            # 문틀: 두 기둥돌과 인방돌
            m = A(*spot((lo + hi) / 2))
            n, d = A(*normal), A(*direction)
            R = np.stack([d, A(0, 1, 0), np.cross(d, A(0, 1, 0))], 1)
            put(piece, "stone", rock(m + A(0, top + .14, 0) + n * .02, (hi - lo + .34, .30, .30), R, wear=.035, moss=.1, ao=ao))
            for e in (lo - .07, hi + .07):
                y = sill
                while y < top - .02:
                    h = min(g.uniform(.38, .6), top - y)
                    if top - y - h < .15:
                        h = top - y
                    put(piece, "stone", rock(A(*spot(e)) + A(0, y + h / 2, 0) + n * .015, (.20, h - .01, .28), R, wear=.03, moss=.1, ao=ao))
                    y += h
            u = hi
        wall(u, long, floor, high)
    dirty = lambda u, v: g.random() > BARE
    masonry(piece, plane((x0, floor, z0), (1, 0, 0), (0, 0, 1), (0, 1, 0)), (0, x1 - x0), (0, z1 - z0), tiles, 1.0, dirty, out=.008, ao=ao, moss=.2, spill=(.16,) * 4)
    box(x0 - .3, x1 + .3, floor - .5, floor, z0 - .3, z1 + .3)
    roof(piece, x0, x1, z0, z1, ceil, vault, along, crack, ao)


def roof(piece, x0, x1, z0, z1, ceil, vault, along, crack, ao):
    a, b = ((z0, z1) if along == "x" else (x0, x1))
    half, middle = (b - a) / 2, (a + b) / 2
    lo, hi = (x0, x1) if along == "x" else (z0, z1)
    if vault <= 0:
        at = plane((x0, ceil, z0), (1, 0, 0), (0, 0, 1), (0, -1, 0))
        masonry(piece, at, (0, x1 - x0), (0, z1 - z0), .62, 1.3, lambda u, v: g.random() > .03, ao=ao, moss=.1, out=.03, spill=(.16,) * 4)
        return
    R = (half**2 + vault**2) / (2 * vault)            # 활꼴
    top = np.arcsin(half / R)

    def at(u, v):
        u, v = np.atleast_1d(u), np.atleast_1d(v)
        k = v / R - top
        q, y = middle + np.sin(k) * R, ceil + vault - R + np.cos(k) * R
        n0, n1 = -np.sin(k), -np.cos(k)
        o = np.zeros_like(k)
        return (np.stack([lo + u, y, q], -1), np.stack([o, n1, n0], -1)) if along == "x" else (np.stack([q, y, lo + u], -1), np.stack([n0, n1, o], -1))

    def keep(u, v):
        if crack is not None:
            p = at(u, v)[0][0]
            if np.hypot((p[0] - crack[0]) / 1.0, (p[2] - crack[1]) / .85) < .92 + g.normal(0, .10):
                return False
        return g.random() > .015
    masonry(piece, at, (0, hi - lo), (0, 2 * top * R), .40, .75, keep, bend=2, ao=ao, moss=.15, back=None if crack is not None else "dirt", spill=(.16,) * 4)
    if crack is not None:                          # 틈 둘레만 빼고 뒤를 막는다
        nu, nv = int((hi - lo) / .4), int(2 * top * R / .4)
        uu, vv = np.meshgrid(np.linspace(-.16, hi - lo + .16, nu + 1), np.linspace(-.16, 2 * top * R + .16, nv + 1))
        p, n = at(uu.ravel(), vv.ravel())
        p = p - n * .085
        i = np.arange(len(p)).reshape(nv + 1, nu + 1)
        q = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
        mid = p[q].mean(1)
        q = q[np.hypot(mid[:, 0] - crack[0], mid[:, 2] - crack[1]) > .72]
        c = np.ones((len(p), 4))
        c[:, 0], c[:, 2] = .5, .3
        put(piece, "dirt", quads(p, n, np.stack([uu.ravel(), vv.ravel()], -1) / 1.3, c, q))


HALL = (-44.0, -29.5, -119.0, -108.5)
NAVE = (-116.2, -111.3)
PILLARS = (-40.4, -36.75, -33.1)


def pillar(x, z, floor, spring):
    put("hall", "stone", rock(A(x, floor + .14, z), (1.16, .30, 1.16), wear=.05, moss=.2))
    put("hall", "stone", lathe(A(x, floor + .28, z), [(.52, 0), (.53, .09), (.44, .18)], 16, moss=.1))
    y = .46
    while y < spring - floor - .44:
        h = min(g.uniform(.42, .6), spring - floor - .44 - y)
        put("hall", "stone", lathe(A(x + g.normal(0, .008), floor + y, z + g.normal(0, .008)), [(.385, 0), (.415, .025), (.415, h - .025), (.385, h)], 16, g.uniform(.76, 1.05), .1, .008))
        y += h
    y = spring - floor - .44
    put("hall", "stone", lathe(A(x, floor + y, z), [(.40, 0), (.44, .05), (.56, .24), (.57, .27)], 16, moss=.1))
    put("hall", "stone", rock(A(x, spring - .09, z), (1.10, .18, 1.02), wear=.03, moss=.1))
    SOLID.append([x, (floor + spring) / 2, z, .86, spring - floor, .86, 0.0, 0.0])
    SOLID.append([x, (floor + spring) / 2, z, .86, spring - floor, .86, .785, 0.0])


def hall():
    x0, x1, z0, z1 = HALL
    spring, side, crown = -8.35, -7.0, -5.98
    crack = ((P.CRACK[0] + P.CRACK[1]) / 2, (P.CRACK[2] + P.CRACK[3]) / 2)
    ao = nook((x0, x1, F2, side, z0, z1))
    doors = [("n", -43.4, -41.8, -7.05, F1), ("e", -115.2, -112.4, -7.3, F3)]
    # 벽과 바닥은 한 방으로, 천장은 세 칸으로 나눈다
    global roof
    whole, roof = roof, lambda *k: None
    room("hall", x0, x1, z0, z1, F2, side, doors, holes=.015, tiles=.85)
    roof = whole
    for a, b, rise, c in ((z0, NAVE[0], .42, None), (NAVE[0], NAVE[1], crown - side, crack), (NAVE[1], z1, .42, None)):
        roof("hall", x0, x1, a, b, side, rise, "x", c, ao)
        for x, d in ((x0, 1), (x1, -1)):          # 끝벽의 둥근 윗부분
            half, R = (b - a) / 2, (((b - a) / 2)**2 + rise**2) / (2 * rise)
            def keep(u, v, half=half, R=R, rise=rise):
                return v - .12 < rise - R + np.sqrt(max(R * R - (u - half)**2, 0))
            masonry("hall", plane((x, side, b if d > 0 else a), (0, 0, -1 if d > 0 else 1), (0, 1, 0), (d, 0, 0)), (0, b - a), (0, rise), .34, .8, keep, ao=ao, moss=.1)
    for z in NAVE:
        for x in PILLARS:
            pillar(x, z, F2, spring)
        ends = [x0] + list(PILLARS) + [x1]
        for i, (a, b) in enumerate(zip(ends, ends[1:])):
            a += .52 if i else 0
            b -= .52 if i < len(ends) - 2 else 0
            half = (b - a) / 2 - .02
            arch(((a + b) / 2, z), half, spring, .30, .72, 0, 13 if half > 1.2 else 11, piece="hall", tone=(.75, 1.0), moss=.1)
            # 홍예 위를 채운 벽: 앞뒤 두 면
            for s in (-1, 1):
                def keep(u, v, half=half):
                    return np.hypot(u - half, v + .02) > half + .30
                o = A(a, spring, z + s * .33)
                masonry("hall", plane(o, (1, 0, 0), (0, 1, 0), (0, 0, s)), (-.45, b - a + .45), (0, side - spring + (.12 if s * (z - (NAVE[0] + NAVE[1]) / 2) < 0 else .1)), .34, .62, keep, ao=ao, moss=.1, back=None)
                spandrel(a, b, z + s * .29, s, spring, side + .15, half + .16)
    # 홀로 내려서는 계단 다섯
    for i in range(5):
        y = F1 - i * .2
        put("hall", "stone", rock(A(-42.6, y - .2 * .5 - .1, z0 + .15 + i * .3), (2.0, .4, .34), wear=.03, rough=.008, moss=.1))
    ramp(-43.6, -41.6, z0 + .28, F1 + .02, z0 + 1.75, F2)
    # 천장이 무너져 내린 자리: 돌더미와 하늘
    for k in range(26):
        d = g.normal(0, .62, 2)
        s = g.uniform(.16, .52) * np.exp(-np.hypot(*d) / 2.2)
        h = max(0, .42 - .36 * np.hypot(*d))
        put("hall", "stone", rock(A(crack[0] + d[0], F2 + h + s * .2, crack[1] + d[1]), (s * 1.4, s * .8, s), spin(g.uniform(0, 6), g.normal(0, .35), g.normal(0, .35)), wear=.03, rough=.02, moss=1.0))
    SOLID.append([crack[0], F2 + .2, crack[1], 1.35, .55, 1.25, .3, 0.0])
    a, b, far, near = P.CRACK
    low, high = crown - .25, max(ground(x, z) for x in (a, b) for z in (far, near)) + .04
    for o, d, n, w in (((a, low, near), (0, 0, -1), (1, 0, 0), 1), ((b, low, far), (0, 0, 1), (-1, 0, 0), 1), ((a, low, far), (1, 0, 0), (0, 0, 1), 1), ((b, low, near), (-1, 0, 0), (0, 0, -1), 1)):
        uu, vv = np.meshgrid(np.linspace(0, w, 5), np.linspace(0, high - low, 4))
        p, nn = plane(o, d, (0, 1, 0), n)(uu.ravel(), vv.ravel())
        inside = np.where((vv.ravel() > .01) & (vv.ravel() < high - low - .01), g.uniform(-.05, .10, uu.size), 0)
        p = p + nn * inside[:, None]
        c = np.ones((len(p), 4))
        c[:, 0], c[:, 2] = .8, .6
        i = np.arange(20).reshape(4, 5)
        put("hall", "dirt", quads(p, nn, np.stack([uu.ravel(), vv.ravel()], -1), c, np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)))
    for i, (dx, dz, low, r) in enumerate(((-.42, .1, -8.3, .028), (.40, -.2, -7.6, .022), (.1, .44, -8.9, .018), (-.2, -.42, -7.4, .03), (.3, .35, -7.0, .02), (-.45, -.25, -6.9, .016))):
        put("hall", "bark", tube([(crack[0] + dx * 1.6, high - .02, crack[1] + dz * 1.6), (crack[0] + dx, high - .15, crack[1] + dz), (crack[0] + dx * .9, (high + low) / 2, crack[1] + dz * .8 + .06), (crack[0] + dx * .7 + g.normal(0, .08), low, crack[1] + dz * .6)], r, r * .2, 5, 20 + i))
    # 벽을 뚫고 나온 뿌리와 흩어진 돌
    scatter(-31.0, -110.0, 12, .55, .45, F2, "hall", .1)
    scatter(-43.0, -109.8, 9, .5, .4, F2, "hall", .1)
    scatter(-34.6, -118.2, 7, .5, .35, F2, "hall", .1)
    for i, (x, z, y) in enumerate(((x1, -109.7, -7.4), (x1, -110.6, -7.7), (x0, -111.0, -7.2))):
        d = -1 if x == x1 else 1
        put("hall", "bark", tube([(x - d * .2, y + .2, z), (x + d * .08, y, z + .1), (x + d * .10, y - 1.2, z - .15), (x + d * .3, F2 + .10, z + .2), (x + d * 1.1, F2 + .03, z + .5)], .055, .012, 6, 40 + i))


def spandrel(a, b, z, s, spring, top, r):
    """홍예 위 벽의 속. 돌 사이로 뒤가 비쳐 보이지 않게 막는다"""
    m = (a + b) / 2
    k = np.linspace(np.pi, 0, 15)
    lo = np.stack([m + np.cos(k) * r, spring + np.sin(k) * r], -1)
    x = np.concatenate([[a - .45], lo[:, 0], [b + .45]])
    y = np.concatenate([[spring], lo[:, 1], [spring]])
    V = np.concatenate([np.stack([x, y, np.full(17, z)], -1), np.stack([x, np.full(17, top), np.full(17, z)], -1)])
    c = np.ones((34, 4))
    c[:, 0], c[:, 2] = .45, .1
    put("hall", "dirt", quads(V, np.tile(A(0, 0, s), (34, 1)), V[:, :2] / 1.3, c, [[i, i + 1, 18 + i, 17 + i] for i in range(16)]))


def chamber():
    """푸른 돌의 방. 더 깊은 곳(deep.py)으로 가는 동쪽 문은 나중에 냈다. 다른 방의 돌이 바뀌지 않게 문 없이 쌓았을 때와 난수를 맞춘다"""
    global g
    old, solid = {k: len(v) for k, v in S.items()}, len(SOLID)
    where, west, begun = (-29.5, -26.4, -115.2, -112.4, F3, -7.3), ("w", -115.2, -112.4, -6.9, F3), g.bit_generator.state
    room("hall", *where, [west], vault=.42)
    after = g.bit_generator.state
    for k, v in S.items(): del v[old.get(k, 0):]
    del SOLID[solid:]
    g.bit_generator.state = begun
    room("hall", *where, [west, ("e", -114.7, -112.9, -7.9, F3)], vault=.42)
    g.bit_generator.state = after


def under():
    room("rooms", -34.0, -30.0, -130.2, -127.36, F1, -6.6, [("s", -32.83, -31.17, -6.95, F1), ("w", -129.4, -127.7, -7.1, F1)], holes=.02)
    room("rooms", -43.6, -34.0, -129.4, -127.7, F1, -7.1, [("e", -129.4, -127.7, -6.9, F1), ("s", -43.6, -42.0, -7.2, F1)], vault=.30, holes=.03)
    room("rooms", -43.6, -42.0, -127.7, -126.4, F1, -7.0, [("n", -43.6, -42.0, -6.9, F1), ("s", -43.6, -42.0, -6.9, F1)], tiles=.65)
    room("rooms", -45.2, -40.2, -126.4, -121.4, F1, -6.75, [("n", -43.6, -42.0, -7.2, F1), ("s", -43.4, -41.8, -7.2, F1)], vault=.55, along="z", holes=.02)
    room("rooms", -43.4, -41.8, -121.4, -119.0, F1, -7.05, [("n", -43.4, -41.8, -6.9, F1), ("s", -43.4, -41.8, -6.9, F1)], tiles=.65)
    chamber()
    hall()
    # 단으로 오르는 두 단
    for i in range(2):
        put("hall", "stone", rock(A(-29.62 - .3 * (1 - i), F2 + .1 + i * .2 - .1, -113.8), (.36, .4, 2.7), wear=.03, rough=.008, moss=.1))
    ramp_x(-30.65, F2, -29.82, F3 + .02, -115.2, -112.4)
    # 바람의 방에 선 돌
    put("rooms", "stone", rock(A(-44.55, F1 + 1.06, -123.9), (.36, 2.16, 1.36), wear=.05, rough=.006, moss=.2, tone=1.0))
    box(-44.8, -44.3, F1, F1 + 2.1, -124.6, -123.2)
    face(A(-44.360, F1 + 1.16, -123.9), 1.02)
    for z in (-125.6, -122.2):
        put("rooms", "stone", rock(A(-44.7, F1 + .22, z), (.6, .46, .7), spin(.1), wear=.05, moss=.2))
    scatter(-40.9, -121.9, 8, .3, .32, F1, "rooms", .1)
    scatter(-36.5, -127.95, 6, .28, .3, F1, "rooms", .1)
    scatter(-33.5, -129.8, 7, .3, .34, F1, "rooms", .1)
    # 받침돌
    m = A(-28.05, F3, -113.8)
    put("hall", "stone", rock(m + A(0, .09, 0), (.95, .2, .95), wear=.035, moss=0))
    put("hall", "stone", lathe(m + A(0, .18, 0), [(.33, 0), (.34, .05), (.25, .14), (.22, .45), (.25, .68), (.36, .78), (.37, .86), (.35, .88), (.12, .87), (0, .84)], 18, moss=0, noise=.004))
    box(-28.45, -27.65, F3, F3 + 1.05, -114.2, -113.4)


def shell():
    """방들을 덮은 흙. 돌 틈으로 하늘이 새어 보이지 않게 한다"""
    a, b, far, near = P.CRACK
    for x0, x1, z0, z1, y in ((-45.6, -33.5, -130.6, -118.9, -6.02), (-33.5, -29.6, -130.6, -127.42, -6.3), (-44.4, a, -119.4, -108.1, -5.84), (b, -26.0, -119.4, -108.1, -5.84), (a, b, -119.4, far, -5.84), (a, b, near, -108.1, -5.84)):
        c = np.ones((4, 4)) * A(.4, .8, .1, 1)
        v = A(x0, y, z0) + np.array([(0, 0, 0), (x1 - x0, 0, 0), (x1 - x0, 0, z1 - z0), (0, 0, z1 - z0)], float)
        put("hall", "dirt", quads(v, np.tile(A(0, -1., 0), (4, 1)), v[:, [0, 2]] / 1.3, c, [[0, 1, 2, 3]]))
    for x0, z0, x1, z1, n in ((-44.4, -119.4, -44.4, -108.1, (1, 0, 0)), (-26.0, -119.4, -26.0, -108.1, (-1, 0, 0)), (-44.4, -108.1, -26, -108.1, (0, 0, -1)), (-41.0, -119.4, -26, -119.4, (0, 0, 1)), (-45.6, -130.6, -45.6, -118.9, (1, 0, 0)), (-45.6, -130.6, -29.6, -130.6, (0, 0, 1))):
        c = np.ones((4, 4)) * A(.4, .8, .1, 1)
        v = np.array([(x0, -7.6, z0), (x1, -7.6, z1), (x1, -5.8, z1), (x0, -5.8, z0)], float)
        put("hall", "dirt", quads(v, np.tile(A(*n), (4, 1)), v[:, [0, 1]] / 1.3, c, [[0, 1, 2, 3]]))


def ramp_x(xa, ya, xb, yb, z0, z1, thick=.5):
    run, rise = xb - xa, yb - ya
    SOLID.append([(xa + xb) / 2 + rise / np.hypot(run, rise) * thick / 2, (ya + yb) / 2 - run / np.hypot(run, rise) * thick / 2, (z0 + z1) / 2, z1 - z0, thick, np.hypot(run, rise) + .1, np.pi / 2, -np.arctan2(rise, run)])


def face(middle, wide):
    """소용돌이를 새긴 면. +x를 바라본다"""
    n = 9
    u, v = np.meshgrid(np.linspace(-.5, .5, n), np.linspace(-.5, .5, n))
    p = np.stack([np.zeros(n * n), v.ravel() * wide * 1.5, -u.ravel() * wide], -1) + middle
    c = np.ones((n * n, 4))
    i = np.arange(n * n).reshape(n, n)
    put("sign", "carving", quads(p, np.tile(A(1., 0, 0), (n * n, 1)), np.stack([u.ravel() + .5, .5 - v.ravel()], -1), c, np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)))


def loose():
    """따로 움직이는 것: 길을 막은 돌과 뿌리, 화로, 유물. 저마다 제 가운데가 원점이다"""
    out = {}
    z = -120.2
    spots = [(-43.05, .22, .62), (-42.45, .20, .58), (-41.98, .25, .55), (-42.8, .62, .56), (-42.15, .66, .60), (-43.12, .98, .44), (-42.55, 1.05, .52), (-42.0, 1.12, .46), (-42.75, 1.46, .44), (-42.25, 1.52, .42), (-42.98, 1.80, .36), (-42.45, 1.90, .40), (-41.98, 1.72, .34)]
    clog = []
    for i, (x, y, s) in enumerate(spots):
        put(f"clog{i}", "stone", rock(A(0, 0, 0), (s * g.uniform(1.05, 1.35), s * .85, s * g.uniform(.8, 1.1)), wear=.05, rough=.045, moss=.1))
        clog.append([x, F1 + y, z + g.normal(0, .10), round(g.uniform(0, 6.3), 2), round(g.normal(0, .2), 2)])
    for i in range(4):
        k = len(clog)
        pts = [(g.uniform(-.85, -.6), g.uniform(-.7, .9), .28), (g.uniform(-.4, -.1), g.uniform(-.4, .4), .40), (g.uniform(.1, .4), g.uniform(-.4, .4), .38), (g.uniform(.6, .85), g.uniform(-.8, .9), .26)]
        put(f"clog{k}", "bark", join([tube([(a, b + d, c + .03 * j) for a, b, c in pts], .035 - .008 * j, .012, 5, 60 + i * 3 + j) for j, d in enumerate((0, .16, -.13))]))
        clog.append([-42.6, F1 + .45 + i * .42, z, 0.0, 0.0])
    out["clog"] = [np.round(k, 3).tolist() for k in clog]
    # 화로: 돌 받침에 얹은 넓은 그릇
    bowl = [(.30, 0), (.31, .06), (.17, .16), (.14, .52), (.18, .62), (.40, .78), (.47, .92), (.47, .97), (.42, .97), (.34, .86), (0, .80)]
    put("brazier", "stone", lathe(A(0, 0, 0), bowl, 18, .8, 0, .005))
    for i in range(9):
        k = i * .7
        put("brazier", "coal", rock(A(np.cos(k) * .2 * (i % 3) / 2, .88 + .02 * (i % 2), np.sin(k) * .2 * (i % 3) / 2), (.17, .09, .12), spin(k * 2, .2, .3), wear=.03, rough=.02))
    out["braziers"] = [[-35.0, F2, -118.0], [-31.0, F2, -115.95], [-31.0, F2, -111.65]]
    # 유물: 손에 쥘 만한 둥근 돌
    k = np.linspace(-np.pi / 2, np.pi / 2, 15)
    v = lathe(A(0, 0, 0), [(max(np.cos(q), 0) * .062, np.sin(q) * .078) for q in k], 24, 1, 0, 0, 6)
    put("relic", "relic", smooth(v))
    put("tablet", "stone", rock(A(0, 0, 0), (.30, .035, .22), wear=.012, rough=.008, moss=0))
    n = 2
    put("tablet", "carving", quads(np.array([(-.10, .019, -.10), (.10, .019, -.10), (.10, .019, .10), (-.10, .019, .10)], float), np.tile(A(0, 1., 0), (4, 1)), np.array([(0, .16), (1, .16), (1, .84), (0, .84)], float), np.ones((4, 4)), [[0, 1, 2, 3]]))
    put("coin", "silver", lathe(A(0, 0, 0), [(0, -.0012), (.0125, -.0012), (.0135, 0), (.0125, .0012), (.0105, .0009), (0, .0014)], 18, 1, 0, 0, 20))
    return out


def smooth(part):
    v, t, uv, n, c = part
    return v, t, uv, unit(v / A(.062, .078, .062) / A(.062, .078, .062) * .07), c


def model():
    court()
    stairs()
    under()
    shell()
    more = loose()
    m = glb.Model()
    total = {}
    for (piece, surface), parts in S.items():
        v, t, uv, n, c = join(parts)
        if piece == "court":               # 안 보이는 것을 빨리 버리도록 네 토막으로
            mid = v[t].mean(1)
            for i, sel in enumerate(((mid[:, 0] < -32) & (mid[:, 2] < -121), (mid[:, 0] >= -32) & (mid[:, 2] < -121), (mid[:, 0] < -32) & (mid[:, 2] >= -121), (mid[:, 0] >= -32) & (mid[:, 2] >= -121))):
                used, back = np.unique(t[sel], return_inverse=True)
                m.add(f"court{i}__{surface}", v[used], back.reshape(-1, 3), uv[used], n[used], c[used])
        else:
            m.add(f"{piece}__{surface}", v, t, uv, n, c)
        total[piece.rstrip("0123456789")] = total.get(piece.rstrip("0123456789"), 0) + len(t)
    m.save(f"{GAME}/models/ruin.glb")
    print(total, sum(total.values()), "solid", len(SOLID))
    json.dump(dict(solid=[[round(float(q), 3) for q in k] for k in SOLID], well=list(P.STAIRWELL), crack=[*P.CRACK, round(ground(-37.5, -112.5), 3)], floors=[TOP, F1, F2, F3], **more), open(f"{GAME}/plan.json", "w"), separators=(",", ":"))


# --- 그림 -----------------------------------------------------------------

def textures():
    sys.path.insert(0, os.path.join(HERE, "../alley"))
    import textures as T
    from PIL import Image
    from scipy.ndimage import distance_transform_edt, gaussian_filter
    T.T = f"{GAME}/textures"

    def grey(a):
        k = a.mean(-1, keepdims=True)
        return (k + (a - k) * .75) * .92
    T.surface("stone", "rock_boulder_dry", 1024, grey)
    # 새긴 소용돌이: 세 갈래 나선과 둘레의 짧은 금
    n = 512
    big = n * 2
    y, x = np.mgrid[0:big, 0:big] / big * 2 - 1
    y = y * 1.5
    line = np.zeros((big, big), bool)
    from PIL import ImageDraw
    im = Image.new("L", (big, big))
    d = ImageDraw.Draw(im)
    put_ = lambda px, py: ((px + 1) / 2 * big, (py / 1.5 + 1) / 2 * big)
    q = np.random.default_rng(3)
    for arm in range(3):
        k = np.linspace(.25, 1.62 * np.pi, 240)
        r = .08 + .135 * k
        a = k + arm * 2 * np.pi / 3
        pts = [put_(float(rr * np.cos(aa)), float(rr * np.sin(aa) - .12)) for rr, aa in zip(r, a)]
        for w, (p0, p1) in enumerate(zip(pts, pts[1:])):
            d.line([p0, p1], fill=255, width=int(46 - 18 * w / 240))
    for a in np.linspace(0, 2 * np.pi, 25)[:-1]:
        r0, r1 = .80, .80 + (.13 if round(a / (np.pi / 12)) % 2 else .08)
        d.line([put_(np.cos(a) * r0, np.sin(a) * r0 - .12), put_(np.cos(a) * r1, np.sin(a) * r1 - .12)], fill=255, width=22)
    for i, px in enumerate(np.linspace(-.62, .62, 8)):
        d.line([put_(px + q.normal(0, .01), 1.06), put_(px + q.normal(0, .03), 1.06 + q.uniform(.12, .26))], fill=255, width=15)
    d.rectangle([26, 20, big - 27, big - 21], outline=255, width=20)          # 둘레를 판 테
    line = np.asarray(im) > 127
    deep = np.minimum(distance_transform_edt(line), 11) / 11
    worn = gaussian_filter(q.normal(0, 1, (big, big)), 26)
    worn = np.clip(.75 + worn / worn.std() * .22, .25, 1)
    h = -gaussian_filter(deep, 2.5) * worn
    gy, gx = np.gradient(h * 9)
    s = lambda a: np.asarray(Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8)).resize((n, n), Image.LANCZOS)).astype(np.float32)
    T.save("carving", np.dstack([s(.5 - gx), s(.5 + gy), s(-h), s(gaussian_filter(line.astype(float), 14))]), 92, True)


if __name__ == "__main__":
    {"model": model, "textures": textures}[sys.argv[1]]()
