"""내 방에 놓는 것: 옮길 수 있는 가구와 리네트, 군터에게서 사는 물건.

/root/bv/bin/python goods.py      game/home/models/home.glb
이름은 <물건>__<재질>. 바닥이나 상에 놓는 것은 원점이 바닥 가운데, 벽에 거는 것은 벽에 닿는 면의 가운데다.
앞은 -y(게임에서 +z). 먼저 ../inn/build_inn.py models(가구)와 woven.py(그림)를 돌린다.
"""
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
for d in ("../kitchen", "../bakery", "../alley"):
    sys.path.insert(0, os.path.join(HERE, d))
import assemble as alley   # noqa: E402
import station   # noqa: E402
from geo import PH, Builder, fbm   # noqa: E402
from room import lathe   # noqa: E402

station.GAME = os.path.join(HERE, "../../game/home/models")
INN = os.environ.get("INN_DIR", "/root/build/inn")
CREAM, TEAL, HONEY, UMBER, CLAY = ((.86, .80, .66), (.13, .30, .28), (.62, .36, .12), (.20, .11, .06), (.60, .30, .17))


def tube(b, mat, pts, radii, color, group, n=9, tile=.2):
    """점들을 따라가는 둥근 관."""
    pts, radii = np.asarray(pts, float), np.broadcast_to(radii, len(pts)).astype(float)
    T = np.gradient(pts, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    side = np.cross(T, [0, 0, 1.0]) if np.abs(T[:, 2]).max() < .95 else np.cross(T, [0, 1.0, 0])
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    up = np.cross(side, T)
    a = np.linspace(0, 2 * np.pi, n + 1)
    P = pts[:, None] + radii[:, None, None] * (np.cos(a)[None, :, None] * side[:, None] + np.sin(a)[None, :, None] * up[:, None])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    uv = np.stack(np.broadcast_arrays(a[None] * radii.max() / tile, s[:, None] / tile), -1)
    b.grid(mat, P, uv, uv, color, group=group, flip=True)


def turned(b, mat, profile, group, paint=None, at=(0, 0, 0), n=32, tile=.25, wobble=.0):
    """물레로 빚은 그릇. paint(높이, 둘레 각도, 반지름)는 유약의 빛깔."""
    pr = np.asarray(profile, float)
    a = np.linspace(0, 2 * np.pi, n + 1)
    r = pr[:, :1] * (1 + wobble * fbm(np.cos(a)[None] * 1.5 + pr[:, 1:] * 9, np.sin(a)[None] * 1.5, 3))
    P = np.stack([r * np.cos(a), r * np.sin(a), np.broadcast_to(pr[:, 1:], r.shape)], -1) + np.asarray(at, float)
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pr, axis=0).T))])
    R = pr[:, 0].max()
    c = np.ones((*r.shape, 4))
    if paint is not None:
        c[..., :3] = paint(np.broadcast_to(pr[:, 1:], r.shape), np.broadcast_to(a[None], r.shape), r)
    uv = np.stack(np.broadcast_arrays(a[None] * R / tile, s[:, None] / tile), -1)
    b.grid(mat, P, uv, uv, c, group=group)


def spline(points, n):
    """몇 점을 지나는 매끈한 옆모습."""
    from scipy.interpolate import PchipInterpolator
    p = np.asarray(points, float)
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    t = np.linspace(0, s[-1], n)
    return np.stack([PchipInterpolator(s, p[:, 0])(t), PchipInterpolator(s, p[:, 1])(t)], -1)


def dip(line, seed, glaze, bare, drip=.012):
    """유약에 담갔다 꺼낸 자국: line 위는 유약, 아래는 흙이 드러난다."""
    def paint(z, a, r):
        edge = line + drip * (fbm(np.cos(a) * 2.2, np.sin(a) * 2.2, seed) + .6 * np.abs(np.sin(a * 5 + seed))**6)
        k = np.clip((z - edge) / .003 + .5, 0, 1)[..., None]
        shade = 1 + .22 * fbm(np.cos(a) * 3, z * 14 + np.sin(a) * 3, seed + 5)
        thick = 1 - .25 * np.exp(-np.abs(z - edge) / .010)
        return (np.array(bare) * (1 - k) + np.array(glaze) * (thick * k[..., 0])[..., None] * k) * shade[..., None]
    return paint


def furniture(b):
    d = np.load(f"{INN}/models.npz")
    for thing, name, scale, color, yaw in (("table", "WoodenTable_01", .92, (.80, .72, .66), 0), ("stool", "wooden_stool_02", 2.3, (1, 1, 1), 0), ("chest", "treasure_chest", .92, (.85, .8, .75), 0),
                                      ("bucket", "wooden_bucket_02", .62, (1, 1, 1), 0), ("bowl", "wooden_bowl_02", 1.9, (1, 1, 1), 0), ("pot", "ceramic_pot", .60, (1, 1, 1), 0)):
        v, t, uv = (d[f"{name}_{k}"] for k in ("v", "t", "uv"))
        v = v * scale
        b.parts.append(dict(mat=name, v=v, f=t, uv=uv, lm=uv, density=1., c=np.tile([*color, 1.], (len(v), 1)), group=thing))
        print(thing, np.ptp(v, 0).round(3), len(t))


def rugs(b):
    # 전부터 방에 있던 낡은 줄무늬 깔개
    for name, w, l, mat, nu, nv in (("oldrug", .75, 1.5, "rug", 16, 34), ("starrug", 1.12, 1.96, "starrug", 18, 34)):
        u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv))
        lift = .011 + .005 * fbm(u * 4, v * 6, 6) + .004 * np.maximum(fbm(u * 1.7 + 4, v * 2.4, 9), 0)
        edge = np.maximum(np.abs(u - .5), np.abs(v - .5)) > .495
        P = np.stack([(u - .5) * w + .008 * fbm(v * 4, u * 2, 2), (v - .5) * l, np.where(edge, .001, lift)], -1)
        c = np.ones((nv, nu, 4))
        if name == "oldrug":
            k = np.abs(v - .5) * 2
            stripe = ((k > .80) & (k < .90)) | ((k > .60) & (k < .65)) | (k < .06)
            c[..., :3] = np.where(stripe[..., None], (.95, .82, .58), (.35, .48, .62))
            uv = np.stack([u * w / .8, v * l / .8], -1)
        else:
            uv = np.stack([u, 1 - v], -1)
        b.grid(mat, P, uv, uv, c, group=name)
        rng = np.random.default_rng(3)
        for end in (-1, 1):                                    # 끝의 술
            n = int(w / .017)
            x = (np.arange(n) + .5) / n * w - w / 2
            root = np.stack([x, np.full(n, end * (l / 2 - .004)), np.full(n, .010)], -1)
            tip = root + np.stack([rng.normal(0, .008, n), end * rng.uniform(.045, .065, n), np.full(n, -.008)], -1)
            half = np.array([.0052, 0, 0])
            V = np.stack([root - half, root + half, tip + half * .7, tip - half * .7], 1).reshape(-1, 3)
            F = [tuple(np.array([0, 1, 2, 3][::end * -1 or 1]) + i * 4) for i in range(n)]
            k = np.repeat(rng.uniform(.8, 1.05, (n, 1)), 4, 0)
            col = np.concatenate([k * ((.95, .85, .62) if name == "starrug" else (.80, .72, .55)), np.ones((n * 4, 1))], 1)
            b.parts.append(dict(mat="linen", v=V, f=np.array(F), uv=V[:, :2] * 4, lm=V[:, :2], density=1., c=col, group=name))


def shop(b):
    """가판에만 놓는 모습: 둘둘 만 깔개와 개어 놓은 커튼."""
    turns, n, l = 3.2, 74, 1.12
    a = np.linspace(0, turns * 2 * np.pi, n)
    r = .030 + .0105 * a / (2 * np.pi) * 1.9
    y = np.linspace(-l / 2, l / 2, 12)
    s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(r * np.cos(a)), np.diff(r * np.sin(a))))])
    X, A = np.broadcast_to(y[:, None], (12, n)), np.broadcast_to(a, (12, n))
    P = np.stack([X + .004 * np.sin(A), r * np.cos(A), r.max() + r * np.sin(A)], -1)
    for lift, flip, tone in ((0, True, 1.0), (-.006, False, .62)):       # 바깥은 뒷면의 흐린 무늬가 보인다
        Q = P + np.stack([np.zeros_like(A), lift * np.cos(A), lift * np.sin(A)], -1)
        uv = np.stack([y[:, None] / l + .5 + 0 * A, .5 + (s - s[-1] / 2) / 1.96 + 0 * A], -1)
        b.grid("starrug", Q, uv, uv, (tone, tone, tone, 1), group="roll", flip=flip)
    for x in (-.30, .30):                                      # 묶은 끈
        t = np.linspace(0, 2 * np.pi, 25)
        ring = np.stack([np.full(25, x), (r.max() + .003) * np.cos(t), r.max() + (r.max() + .003) * np.sin(t)], -1)
        tube(b, "linen", ring, .004, (.75, .60, .38, 1), "roll", 6)
    fold(b, "fold", "linen", .31, .30, 5, (.80, .50, .20, 1), 5)


def fold(b, group, mat, W0, L0, layers, tone, seed):
    """개어 쌓은 천."""
    rng = np.random.default_rng(seed)
    z = 0.0
    for i in range(layers):
        W, L_, h = W0 + rng.uniform(-.008, .008), L0 + rng.uniform(-.008, .008), .030
        a = np.linspace(0, 2 * np.pi, 33)
        sx = np.sign(np.cos(a)) * np.abs(np.cos(a))**.16 * W / 2       # 접힌 자리가 둥근 네모
        sz = np.sign(np.sin(a)) * np.abs(np.sin(a))**.42 * h / 2
        y = np.linspace(-L_ / 2, L_ / 2, 9)
        X, Y = np.meshgrid(sx, y)
        Z = np.broadcast_to(sz, X.shape) * (1 - .25 * (np.abs(Y) / (L_ / 2))**6) + z + h / 2 + .004 * fbm(X * 7, Y * 7, i + 2)
        s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(sx), np.diff(sz)))])
        uv = np.stack(np.broadcast_arrays(s[None] / .62, y[:, None] / .62 + i * .13), -1)
        b.grid(mat, np.stack([X, Y, Z], -1), uv, uv, tone, group=group, flip=True)
        for end in (0, -1):                                    # 양 끝의 막음: 겹겹이 접힌 자락
            ring = np.stack([X[end], Y[end], Z[end]], -1)
            mid = np.stack([X[end], Y[end], np.full(33, z + h / 2)], -1)
            P = np.stack([ring, mid * .5 + ring * .5, mid])
            uv2 = np.stack([P[..., 0] / .62, P[..., 2] / .2], -1)
            c = np.tile(np.asarray(tone, float), (3, 33, 1))
            c[1, :, :3] *= .80
            c[2, :, :3] *= .45
            b.grid(mat, P, uv2, uv2, c, group=group, flip=end == 0)
        z += h - .004


def blankets(b):
    """개어 놓은 담요. 펴면 침대의 담요가 이 빛깔로 바뀐다. 물빛은 게임이 입힌다."""
    for name in ("blanket_blue", "blanket_green"):
        fold(b, name, "wool", .43, .33, 4, (1, 1, 1, 1), len(name))


def hanging(b):
    """벽걸이: 나무 막대에 고리로 건 천. 아래로 갈수록 잔잔하게 물결친다."""
    w, h = 1.02, 1.305
    top = h / 2
    u, v = np.meshgrid(np.linspace(0, 1, 29), np.linspace(0, 1, 23))
    y = -.022 - .012 * np.sin(u * 19 + .7) * v**.7 * (1 - .3 * v) - .010 * fbm(u * 3, v * 1.5, 12) * v
    P = np.stack([(u - .5) * w * (1 - .012 * v), y, top - v * h], -1)
    uv = np.stack([u, 1 - v], -1)
    c = np.ones((23, 29, 4))
    c[..., :3] *= (1 + 1.6 * np.gradient(y, axis=1) / (w / 28))[..., None].clip(.7, 1.15)
    b.grid("tapestry", P, uv, uv, c, group="tapestry", flip=True)
    P2 = P + [0, .004, 0]
    b.grid("linen", P2, uv * 1.5, uv, (.5, .42, .32, 1), group="tapestry")
    wood = (1.3, 1.05, .8, 1)
    lathe(b, "timber", [-w / 2 - .075, -.024, top + .030], [(.0, 0), (.019, .006), (.021, .016), (.012, .030), (.0115, .034), (.0115, w + .116), (.012, w + .120), (.021, w + .134), (.019, w + .144), (0, w + .150)], (1, 0, 0), 10, .5, wood, "tapestry")
    for i in range(9):
        x = (i / 8 - .5) * (w - .07)
        t = np.linspace(0, 2 * np.pi, 13)
        r = np.stack([np.zeros(13), .0165 * np.cos(t), .030 * np.sin(t)], -1) + [x, -.024, top + .018]
        q = np.stack([r - [.017, 0, 0], r + [.017, 0, 0]], 1)
        uv = np.stack(np.meshgrid([0, .1], t / 20), -1)
        b.grid("linen", q, uv, uv, (.62, .20, .12, 1), group="tapestry")
    # 아래 끝의 술
    rng = np.random.default_rng(6)
    n = 58
    x = (np.arange(n) + .5) / n * w * .985 - w * .4925
    yy = np.interp((x / w + .5), u[0], y[-1])
    root = np.stack([x, yy, np.full(n, -h / 2 + .003)], -1)
    tip = root + np.stack([rng.normal(0, .004, n), rng.normal(0, .003, n), -rng.uniform(.05, .062, n)], -1)
    half = np.array([.0062, 0, 0])
    V = np.stack([root - half, root + half, tip + half * .8, tip - half * .8], 1).reshape(-1, 3)
    col = np.concatenate([np.repeat(rng.uniform(.8, 1.05, (n, 1)), 4, 0) * (.80, .55, .24), np.ones((n * 4, 1))], 1)
    b.parts.append(dict(mat="linen", v=V, f=np.arange(n * 4).reshape(-1, 4)[:, ::-1], uv=V[:, [0, 2]] * 4, lm=V[:, [0, 2]], density=1., c=col, group="tapestry"))


def curtain(b):
    """길 쪽 창에 다는 커튼. 원점은 창의 가운데 위, 벽에 닿는 면. 양옆으로 걷어 끈으로 묶었다."""
    w, h = 1.36, 1.24
    dye = np.array([.80, .50, .20])
    lathe(b, "timber", [-w / 2 - .06, -.150, .17], [(.0, 0), (.020, .008), (.023, .022), (.013, .036), (.012, .04), (.012, w + .08), (.013, w + .084), (.023, w + .098), (.020, w + .112), (0, w + .12)], (1, 0, 0), 10, .5, (1.2, 1.0, .78, 1), "curtain")
    for s in (-1, 1):
        b.beam("timber", [s * w * .48, 0, .17], [s * w * .48, -.162, .17], .026, .034, color=(1.1, .92, .74, 1), group="curtain", tile=.6, chamfer=.005, wob=.001)
    nu, nv = 57, 26
    u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv))
    tie = .62                                                  # 끈을 묶은 높이
    d = v - tie
    waist = np.exp(-(d / .17)**2)
    for s in (-1, 1):
        width = .56 * (1 - .20 * v) * (1 - .66 * waist) * (1 + .12 * np.clip(d, 0, 1))
        outer = w / 2 - .02 - .03 * waist
        fold = np.sin(u * 2 * np.pi * 6.5 + .5 * fbm(u * 3, v * 1.2, 20 + s) + s)
        deep = (.030 + .012 * v) * (1 - .45 * waist)
        x = outer - width * u - .05 * np.sin(np.pi * np.clip(v / tie, 0, 1)) * u * 0
        y = -.150 + deep * fold - .02 * waist - .014 * fbm(u * 2, v * 3, 31) - .055 * np.clip((v - .66) / .14, 0, 1)   # 창턱 앞으로 드리운다
        z = .165 - v * h - .035 * u * waist
        P = np.stack([s * x, y, z], -1)
        uv = np.stack([u * 1.5, v * h / .62], -1)
        c = np.ones((nv, nu, 4))
        c[..., :3] = dye * (1 + .30 * -fold * .6 + .05 * fbm(u * 9, v * 9, 8))[..., None].clip(.55, 1.25)
        hem = v > .955
        c[hem, :3] = np.array([.52, .16, .10]) * (1 - .18 * fold[hem])[:, None]
        b.grid("linen", P, uv, uv, c, group="curtain", flip=s < 0)
        back = c.copy()
        back[..., :3] *= .72
        b.grid("linen", P + [0, .0035, 0], uv, uv, back, group="curtain", flip=s > 0)
        t = np.linspace(0, 2 * np.pi, 17)
        cx, cw = s * (w / 2 - .133), .100
        ring = np.stack([cx + cw * np.cos(t), -.172 + .052 * np.sin(t), .165 - tie * h - .02 + .012 * np.cos(t) * s], -1)
        q = np.stack([ring - [0, 0, .017], ring + [0, 0, .017]], 1)
        uv = np.stack(np.meshgrid([0, .1], t / 6), -1)
        b.grid("linen", q, uv, uv, (.50, .15, .10, 1), group="curtain", flip=True)
        b.grid("linen", q, uv, uv, (.50, .15, .10, 1), group="curtain")
        for i in range(7):
            x0 = s * (w / 2 - .025 - .54 * i / 6)
            t2 = np.linspace(0, 2 * np.pi, 11)
            tube(b, "iron", np.stack([np.full(11, x0), -.150 + .019 * np.cos(t2), .168 + .019 * np.sin(t2)], -1), .0026, (1, 1, 1, 1), "curtain", 5)


def leaf(V, F, C, base, way, length, width, color, bend=.3):
    """가운데가 접힌 잎 하나."""
    way = way / np.linalg.norm(way)
    side = np.cross(way, [0, 0, 1.0])
    side /= max(np.linalg.norm(side), 1e-6)
    up = np.cross(side, way)
    i = sum(map(len, V))
    t = np.array([0, .35, .7, 1.0])
    mid = base + way * (t * length)[:, None] - np.array([0, 0, 1.0]) * (bend * length * t**2)[:, None]
    wd = np.array([.25, 1, .75, .04]) * width / 2
    pts = np.stack([mid - side * wd[:, None] + up * wd[:, None] * .35, mid, mid + side * wd[:, None] + up * wd[:, None] * .35], 1).reshape(-1, 3)
    V.append(pts)
    F += [(i + r * 3 + k, i + r * 3 + k + 1, i + r * 3 + k + 4, i + r * 3 + k + 3) for r in range(3) for k in range(2)]
    C.append(np.repeat(np.array(color)[None] * np.array([[.75], [.95], [1.05], [1.1]]), 3, 0).reshape(-1, 3))


def flowers(b, group, mouth, seed):
    """들꽃 한 줌: 흰 데이지, 파란 수레국화, 노란 미나리아재비."""
    rng = np.random.default_rng(seed)
    V, F, C = [], [], []

    def petals(at, up, n, r0, r1, wd, color, cup, layers=1, notch=False):
        u = np.cross(up, [.3, 1, .2])
        u /= np.linalg.norm(u)
        w = np.cross(up, u)
        for l in range(layers):
            for k in range(n):
                a = (k + l * .5) * 2 * np.pi / n + rng.normal(0, .06)
                o, s = np.cos(a) * u + np.sin(a) * w, -np.sin(a) * u + np.cos(a) * w
                i = sum(map(len, V))
                lift = cup * (1 + l * .8)
                len_ = r1 * rng.uniform(.9, 1.06) * (1 - .22 * l)
                half = wd / 2
                q = [at + o * r0 - s * half * .4, at + o * r0 + s * half * .4, at + o * len_ * .62 + s * half + up * lift * .5 * r1, at + o * len_ + s * half * (.9 if notch else .45) + up * lift * r1,
                     at + o * len_ * (.86 if notch else 1.04) + up * lift * r1 * .9, at + o * len_ - s * half * (.9 if notch else .45) + up * lift * r1, at + o * len_ * .62 - s * half + up * lift * .5 * r1]
                V.append(np.array(q))
                F.append((i, i + 1, i + 2, i + 6))
                F.append((i + 6, i + 2, i + 3, i + 5))
                F.append((i + 5, i + 3, i + 4))
                C.append(np.array([.80, .80, 1, 1.04, 1.04, 1.04, 1])[:, None] * np.array(color) * rng.uniform(.9, 1.05))

    def eye(at, up, r, color):
        u = np.cross(up, [.3, 1, .2])
        u /= np.linalg.norm(u)
        w = np.cross(up, u)
        i = sum(map(len, V))
        a = np.arange(8) * np.pi / 4
        ring = lambda k, z: at + (np.cos(a)[:, None] * u + np.sin(a)[:, None] * w) * r * k + up * z * r
        V.append(np.concatenate([ring(1, .0), ring(.72, .55), [at + up * r * .75]]))
        F.extend((i + k, i + (k + 1) % 8, i + 8 + (k + 1) % 8, i + 8 + k) for k in range(8))
        F.extend((i + 8 + k, i + 8 + (k + 1) % 8, i + 16) for k in range(8))
        C.append(np.concatenate([np.repeat([np.array(color) * .7], 8, 0), np.repeat([np.array(color)], 8, 0), [np.array(color) * 1.15]]))
    n = 19
    for i in range(n):
        a, t = i * 2.4, np.sqrt((i + .5) / n)
        kind = ("daisy", "corn", "daisy", "butter", "corn")[i % 5]
        lean = .62 * t
        way = np.array([np.cos(a) * lean, np.sin(a) * lean, 1.0])
        h = rng.uniform(.17, .25) * (1.12 - .30 * t)
        p0 = np.array([np.cos(a), np.sin(a), 0]) * mouth[0] * .6 * t + [0, 0, mouth[1] - .035]
        s = np.linspace(0, 1, 6)[:, None]
        stem = p0 + way * h * s + np.array([np.cos(a), np.sin(a), -.35]) * (s**2.2) * .045 * t + rng.normal(0, .003, (6, 3)) * s
        tube(b, "leafy", stem, np.linspace(.0019, .0013, 6), (.23, .33, .12, 1), group, 5)
        up = stem[-1] - stem[-2]
        up = up / np.linalg.norm(up) + np.array([np.cos(a), np.sin(a), 0]) * .35 * t + rng.normal(0, .12, 3)
        up /= np.linalg.norm(up)
        at = stem[-1]
        if kind == "daisy":
            petals(at, up, 15, .005, rng.uniform(.020, .024), .0072, (.92, .90, .84), .12)
            eye(at, up, .0068, (.86, .56, .06))
        elif kind == "corn":
            petals(at, up, 9, .002, .019, .010, (.13, .20, .62), .55, 2, True)
            eye(at, up, .0055, (.20, .09, .36))
        else:
            petals(at, up, 5, .001, .0125, .0130, (.90, .66, .05), .75)
            eye(at, up, .0035, (.70, .55, .06))
        for k in (1, 2, 3):
            if rng.random() < .62:
                q = rng.uniform(0, 6.3)
                leaf(V, F, C, stem[k], np.array([np.cos(q), np.sin(q), .9]), rng.uniform(.03, .065), rng.uniform(.006, .012), (.20, .31, .11))
    for i in range(12):                                        # 입 둘레로 늘어진 풀잎
        a = i * 2 * np.pi / 12 + rng.normal(0, .2)
        leaf(V, F, C, np.array([np.cos(a) * mouth[0] * .6, np.sin(a) * mouth[0] * .6, mouth[1] - .01]), np.array([np.cos(a), np.sin(a), 1.1]), rng.uniform(.09, .15), .010, (.22, .34, .12), .75)
    v, c = np.concatenate(V), np.concatenate(C)
    for size in (3, 4):
        f = np.array([q for q in F if len(q) == size])
        b.parts.append(dict(mat="leafy", v=v, f=f, uv=v[:, :2] * 3, lm=v[:, :2], density=1., c=np.concatenate([c, np.ones((len(c), 1))], 1), group=group))


def vase(b):
    pr = np.concatenate([spline([(.0, .0), (.040, .0), (.046, .006), (.066, .055), (.070, .085), (.050, .135), (.030, .168), (.030, .182), (.040, .200)], 30), [(.0395, .203), (.036, .202)], spline([(.036, .2), (.026, .18), (.026, .165), (.040, .14)], 5)])
    base = dip(.050, 3, TEAL, CLAY)

    def paint(z, a, r):
        c = base(z, a, r)
        band = np.clip(1 - np.abs(z - .118) / .009, 0, 1) * (np.abs(np.sin(a * 9 + z * 200)) > .55)
        return c + (np.array(CREAM) * .9 - c) * (np.clip(band * 3, 0, 1) * .8)[..., None]
    turned(b, "glaze", pr, "vase", paint, n=36, wobble=.008)
    flowers(b, "vase", (.036, .20), 21)


def candle(b):
    """세 갈래 놋쇠 촛대(스캔). 초는 새로 빚는다."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f"{PH}/mod/brass_candleholders/brass_candleholders.gltf")
    o = bpy.data.objects["brass_candleholder_02"]
    names = [m.name for m in o.data.materials]
    v, t, uv, m = alley.decimated(o, 5200)
    t, m = t[np.array(["flame" not in q for q in names])[m]], m[np.array(["flame" not in q for q in names])[m]]
    wax = np.array([q.endswith("_candles") for q in names])[m]
    print("candle", names, v.min(0).round(3), v.max(0).round(3), len(t), wax.sum())
    keep = t[~wax]
    q = v[keep.ravel()]
    mid = (q.min(0) + q.max(0)) / 2
    v = v - [mid[0], mid[1], q[:, 2].min()]
    # 초가 꽂히는 자리
    cups = []
    if wax.any():
        w = v[t[wax].ravel()]
        for c in np.unique((w[:, 0] / .04).round()):
            s = w[np.abs(w[:, 0] / .04 - c) < 1]
            cups.append((*((s[:, :2].min(0) + s[:, :2].max(0)) / 2), s[:, 2].min(), s[:, 2].max()))
    print("cups", np.round(cups, 3))
    b.parts.append(dict(mat="brass", v=v, f=keep, uv=uv, lm=uv, density=1., c=np.ones((len(v), 4)), group="candle"))
    b.parts.append(dict(mat="wax", v=v, f=t[wax], uv=uv, lm=uv, density=1., c=np.tile([.86, .78, .60, 1], (len(v), 1)), group="candle"))


def teaset(b):
    d = np.load(f"{INN}/models.npz")
    v, t, uv = (d[f"carved_wooden_plate_{k}"] for k in ("v", "t", "uv"))
    v = v * [1.45, 1.10, .8]
    b.parts.append(dict(mat="carved_wooden_plate", v=v, f=t, uv=uv, lm=uv, density=1., c=np.tile([.9, .8, .7, 1], (len(v), 1)), group="teaset"))
    z = .012
    paint = dip(.030, 11, HONEY, CLAY, .010)
    at = np.array([-.055, .02, z])
    turned(b, "glaze", spline([(.0, .0), (.042, .0), (.046, .005), (.068, .040), (.066, .070), (.046, .096), (.035, .102), (.034, .106)], 22), "teaset", lambda q, a, r: paint(q - z, a, r), at, 30)
    turned(b, "glaze", spline([(.040, .101), (.040, .106), (.026, .116), (.010, .121), (.006, .125), (.010, .132), (.010, .138), (.0, .142)], 14), "teaset", lambda q, a, r: np.array(HONEY) * (.9 + .2 * fbm(a, q * 40, 4))[..., None], at, 22)
    s = np.linspace(0, 1, 9)[:, None]
    p = [np.array(q, float) for q in ((.055, 0, .045), (.098, 0, .055), (.088, 0, .092), (.122, 0, .108))]
    bez = (1 - s)**3 * p[0] + 3 * s * (1 - s)**2 * p[1] + 3 * s**2 * (1 - s) * p[2] + s**3 * p[3]
    R = lambda q: np.stack([q[:, 0] * np.cos(-.5) - q[:, 1] * np.sin(-.5), q[:, 0] * np.sin(-.5) + q[:, 1] * np.cos(-.5), q[:, 2]], -1)
    tube(b, "glaze", at + R(bez), np.linspace(.017, .0075, 9), (*HONEY, 1), "teaset", 11)
    p = [np.array(q, float) for q in ((-.052, 0, .088), (-.150, 0, .115), (-.120, 0, .030), (-.060, 0, .030))]
    bez = (1 - s)**3 * p[0] + 3 * s * (1 - s)**2 * p[1] + 3 * s**2 * (1 - s) * p[2] + s**3 * p[3]
    tube(b, "glaze", at + R(bez), .0062, (*(np.array(HONEY) * .9), 1), "teaset", 9)
    for i, (x, y) in enumerate(((.085, .045), (.075, -.062))):
        cup = dip(.020, 14 + i, HONEY, CLAY, .006)
        turned(b, "glaze", np.concatenate([spline([(.0, 0), (.020, 0), (.023, .004), (.034, .030), (.036, .056)], 12), [(.0350, .058), (.0330, .056)], spline([(.033, .056), (.031, .030), (.020, .010), (.0, .008)], 8)]), "teaset", lambda q, a, r: cup(q - z, a, r), [x, y, z], 24)
        turned(b, "glaze", [(.0, .040), (.0318, .040)], "teaset", lambda q, a, r: np.broadcast_to((.20, .075, .02), (*r.shape, 3)), [x, y, z], 24)


def jar(b):
    """허리까지 오는 항아리에 꽂은 밀 이삭."""
    pr = np.concatenate([spline([(.0, .0), (.095, .0), (.102, .010), (.150, .14), (.165, .24), (.140, .34), (.098, .395), (.092, .41), (.108, .435)], 34), [(.108, .441), (.100, .441)], spline([(.100, .44), (.086, .415), (.090, .39), (.12, .34)], 6)])
    base = dip(.20, 7, (.30, .20, .10), CLAY, .05)

    def paint(z, a, r):
        c = base(z, a, r)
        for q in (.300, .312):
            c = c * (1 - .35 * np.clip(1 - np.abs(z - q) / .004, 0, 1))[..., None]
        return c
    turned(b, "glaze", pr, "jar", paint, n=40, tile=.4, wobble=.012)
    rng = np.random.default_rng(17)
    V, F, C = [], [], []
    for i in range(26):
        a, t = i * 2.4, np.sqrt((i + .5) / 26)
        s = np.linspace(0, 1, 8)[:, None]
        way = np.array([np.cos(a) * .42 * t, np.sin(a) * .42 * t, 1])
        h = rng.uniform(.42, .60)
        stem = np.array([np.cos(a), np.sin(a), 0]) * .055 * t + [0, 0, .37] + way * h * s + np.array([np.cos(a), np.sin(a), -.5]) * s**2.6 * rng.uniform(.03, .12) * (.3 + t)
        straw = np.array([.72, .52, .22]) * rng.uniform(.8, 1.1)
        tube(b, "leafy", stem, np.linspace(.0022, .0015, 8), (*(straw * .8), 1), "jar", 4)
        d_ = stem[-1] - stem[-2]
        d_ /= np.linalg.norm(d_)
        u = np.cross(d_, [.2, .9, .3])
        u /= np.linalg.norm(u)
        w = np.cross(d_, u)
        for k in range(11):                                    # 낟알과 까끄라기
            for q in range(2):
                o = (u if k % 2 else w) * (1 if q else -1)
                at = stem[-1] + d_ * k * .0072 + o * .0042 * (1 - k / 16)
                n0 = sum(map(len, V))
                e = np.cross(d_, o)
                tip = at + d_ * .012 + o * .003
                V.append(np.array([at - d_ * .003, at + e * .0034 + d_ * .004, at + o * .0040 + d_ * .004, at - e * .0034 + d_ * .004, tip, tip + (d_ + o * .28) * rng.uniform(.04, .06), at + e * .0008 + d_ * .008]))
                F.extend([(n0, n0 + 1, n0 + 2), (n0, n0 + 2, n0 + 3), (n0 + 1, n0 + 4, n0 + 2), (n0 + 2, n0 + 4, n0 + 3), (n0 + 4, n0 + 5, n0 + 6)])
                C.append(np.repeat([straw * rng.uniform(.85, 1.15)], 7, 0))
    v, c = np.concatenate(V), np.concatenate(C)
    b.parts.append(dict(mat="leafy", v=v, f=np.array(F), uv=v[:, :2] * 3, lm=v[:, :2], density=1., c=np.concatenate([c, np.ones((len(c), 1))], 1), group="jar"))


def dish(b):
    """벽에 거는 접시. 물레 축이 벽에서 방 쪽으로 온다."""
    r = np.concatenate([np.linspace(0, .062, 4), [.072, .080, .088], np.linspace(.095, .128, 4), [.1335, .1345, .131]])
    z = np.concatenate([np.full(4, .012), [.013, .016, .0195], np.linspace(.0215, .030, 4), [.0315, .029, .025]])
    a = np.linspace(0, 2 * np.pi, 45)
    P = np.stack([r[:, None] * np.cos(a), -np.broadcast_to(z[:, None], (len(r), 45)), r[:, None] * np.sin(a)], -1)
    uv = np.stack([.5 + P[..., 0] / .27, .5 - P[..., 2] / .27], -1)
    b.grid("plate", P, uv, uv, (1, 1, 1, 1), group="dish", flip=False)
    r2, z2 = np.array([.131, .095, .062, .055, .0]), np.array([.025, .014, .005, .001, .001])
    P = np.stack([r2[:, None] * np.cos(a), -np.broadcast_to(z2[:, None], (5, 45)), r2[:, None] * np.sin(a)], -1)
    b.grid("glaze", P, P[..., [0, 2]] * 3, P[..., [0, 2]], (.70, .60, .45, 1), group="dish")


if __name__ == "__main__":
    os.makedirs(station.GAME, exist_ok=True)
    b = Builder()
    for make in (furniture, rugs, blankets, shop, hanging, curtain, vase, candle, teaset, jar, dish):
        make(b)
    station.export(b, "home", {p["group"] for p in b.parts})
