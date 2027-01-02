"""성 사람들이 옷 위에 걸친 것: 털 깃, 바닥까지 끌리는 망토, 금실로 수놓은 띠, 레이스 깃. 이미 만든 사람의 모형에 맞춰 짓는다.

/root/bv/bin/python court_dress.py <낼 폴더> <이름> [<자세.json> ...]
자세(뼈마다의 행렬)는 게임에서 앉은 채로, 선 채로 재어 온다(court_pose.txt). 망토는 그 자세의 몸과 의자 위에 천 시뮬레이션으로 걸친 다음,
뼈의 무게로 거꾸로 풀어 모형의 자세로 되돌려 담는다. 그래서 게임에서는 다른 옷과 똑같이 뼈를 따라 움직인다.
내는 것은 <이름>.json 하나: 조각마다 {what, pose, p, n, uv, f, ao, t, b, w}. court_dress.gd가 game/castle/dress/<이름>.res로 묶는다.
"""
import json
import os
import subprocess
import sys

import bpy  # mathutils보다 먼저
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.ndimage import gaussian_filter, gaussian_filter1d
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, f"{HERE}/../people")
GLB = f"{HERE}/../../game/people/models/%s.glb"
norm = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
CHAIR = {"throne": (.48, .44 * 1.12, .19, .44 * 1.12 + .28 * 1.12), "red": (.45, .40, .18, .40 + .30)}   # 팔걸이의 옆 자리, 앉는 판의 높이, 앉은 사람이 의자 가운데에서 나온 거리, 팔걸이의 높이
# fur: 깃의 털 길이, cape: 망토의 [옆 폭의 배율, 길이(바닥에서)], bands: 금실 띠, ruff: 레이스 깃
STYLE = {
    "julian": dict(fur=True, cape=.012, front=.074, hem=.105, cuff="fur", ruff=False),
    "hartmann": dict(fur=True, cape=.030, front=.062, hem=.085, cuff="fur", ruff=False),
    "ottilie": dict(fur=False, cape=None, front=.052, hem=.070, cuff="band", ruff=True),
    "siegrid": dict(fur=False, cape=.26, front=0, hem=0, cuff="", ruff=False),
    # 사신들(art/envoys). 이즈릭은 늑대 털 깃과 수놓은 앞섶, 베른하르트는 무릎 아래까지 오는 흰 망토
    "izrik": dict(fur=True, cape=None, front=.050, hem=.055, cuff="band", ruff=False),
    "bernhard": dict(fur=False, cape=.20, front=0, hem=0, cuff="", ruff=False),
    "agnes": dict(fur=True, deep=.60, cape=None, front=.064, hem=.095, cuff="fur", ruff=False),          # 서쪽의 영주
}
out = []


def keep(what, pose, P, N, UV, F, ao, W, names, t=None):
    best = np.argsort(-W, 1)[:, :4]
    w = np.take_along_axis(W, best, 1)
    w = w / w.sum(1, keepdims=True)
    out.append(dict(what=what, pose=pose, p=P.round(5).ravel().tolist(), n=N.round(4).ravel().tolist(), uv=UV.round(5).ravel().tolist(), f=np.asarray(F)[:, ::-1].ravel().tolist(),
                    ao=np.round(ao, 3).tolist(), t=(np.zeros(len(P)) if t is None else t).round(3).tolist(), b=best.ravel().tolist(), w=w.round(4).ravel().tolist(), names=names))
    print(what, pose, len(P), "점", len(F), "삼각형", flush=True)


def tree_of(parts):
    V = np.concatenate([p for p, _, _ in parts])
    k, F = 0, []
    for p, f, _ in parts:
        F.append(f + k)
        k += len(p)
    F = np.concatenate(F)
    return BVHTree.FromPolygons(V.tolist(), F.tolist()), V, F


def sheet(G, wrap=False, out_=None):
    """점의 그물 G(k, n, 3)를 법선과 삼각형으로. out_ 쪽이 겉이다"""
    k, n = G.shape[:2]
    if wrap:
        G = np.concatenate([G, G[:, :1]], 1)
    a, b = np.gradient(G, axis=0), np.gradient(G, axis=1)
    if wrap:
        b[:, 0] = b[:, -1] = (G[:, 1] - G[:, -2]) / 2
    N = norm(np.cross(a, b))
    i = np.arange(G.shape[0] * G.shape[1]).reshape(G.shape[:2])
    q0, q1, q2, q3 = i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]
    F = np.concatenate([np.stack([q0, q1, q2], -1).reshape(-1, 3), np.stack([q0, q2, q3], -1).reshape(-1, 3)])
    if out_ is not None and (N * out_(G)).sum() < 0:
        N, F = -N, F[:, ::-1]
    P = G.reshape(-1, 3)
    return P, N.reshape(-1, 3), F


def occlude(tree, P, N, far=.12, count=24):
    """가림: 가까이에 옷이나 몸이 있는 쪽의 비율"""
    i = np.arange(count) + .5
    ph, th = np.arccos(np.sqrt(1 - i / count)), np.pi * (1 + 5 ** .5) * i
    H = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1)
    ao = np.ones(len(P))
    for j, (p, n) in enumerate(zip(P, N)):
        a = np.cross(n, [0, 0, 1.] if abs(n[2]) < .9 else [1., 0, 0])
        a /= np.linalg.norm(a)
        D = H @ np.stack([a, np.cross(n, a), n])
        hit = sum(tree.ray_cast(Vector(p + n * .004), Vector(d), far)[0] is not None for d in D)
        ao[j] = 1 - .85 * hit / count
    return ao


def main():
    folder, who, poses = sys.argv[1], sys.argv[2], sys.argv[3:]
    st = STYLE[who]
    os.makedirs(folder, exist_ok=True)
    keep_argv, sys.argv = sys.argv, ["cape.py", folder]
    import cape
    from sleeves import drape
    sys.argv = keep_argv
    m = cape.Model(GLB % who)
    names, nJ = m.names, len(m.names)
    J = m.joint
    worn = [n for n in m.mesh if n.startswith(("cloth__", "leather__belt", "steel__")) and n not in ("cloth__waistapron",)]
    cloth = [m.mesh[n] for n in worn]
    body = [m.mesh[n] for n in ("skin_head", "skin_arms") if n in m.mesh]
    tree, V, F = tree_of(cloth + body)
    U, Wu = np.concatenate([p for p, _, _ in cloth]), np.concatenate([w for _, _, w in cloth])
    nk, hip = J["neck"], J["hips"]
    size = (nk[2] - hip[2]) / .50
    outward = lambda G: G - np.array([hip[0], hip[1], 0]) * [1, 1, 0] - G * [0, 0, 1]
    axis_y = float(hip[1])
    # ── 앞섶과 밑단의 금실 띠 ─────────────────────────────────────────
    skirt = m.mesh.get("cloth__skirt")
    if st["front"]:
        zs = np.linspace(nk[2] + .015, skirt[0][:, 2].min() + st["hem"] * .9, 150)
        xs = np.linspace(-.5, .5, 9) * st["front"]
        dress = tree_of([m.mesh[n] for n in ("cloth__gown", "cloth__skirt")])[0]
        G = np.full((len(zs), len(xs), 3), np.nan)
        for i, z in enumerate(zs):
            for j, x in enumerate(xs):
                h = dress.ray_cast(Vector((x, axis_y - .8, z)), Vector((0, 1, 0)), .9)
                if h[0] is not None:
                    G[i, j] = h[0]
        ok = ~np.isnan(G[..., 0]).any(1)
        G, zs = G[ok], zs[ok]
        G[..., 1] = np.minimum(gaussian_filter(G[..., 1], (2.0, 1.2), mode="nearest"), G[..., 1]) - .0040
        P, N, Fq = sheet(G, False, lambda g: np.broadcast_to([0, -1., 0], g.shape))
        run = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G[:, 4], axis=0), axis=1))]
        uv = np.stack([np.repeat(run[:, None] / st["front"], len(xs), 1), np.repeat(np.linspace(0, 1, len(xs))[None], len(zs), 0)], -1).reshape(-1, 2)
        keep("band", "", P, N, uv, Fq, occlude(tree, P, N), drape(P, U, Wu), names)
    if st["hem"]:
        low = skirt[0][:, 2].min()
        only = tree_of([skirt])[0]
        th = np.linspace(0, 2 * np.pi, 220, endpoint=False)
        D = np.stack([np.sin(th), -np.cos(th), 0 * th], -1)
        c = np.array([skirt[0][:, 0].mean(), axis_y, 0])
        G = np.zeros((7, len(th), 3))
        for i, z in enumerate(np.linspace(low + .004, low + .004 + st["hem"], 7)):
            for j in range(len(th)):
                h = only.ray_cast(Vector(c + D[j] * .9 + [0, 0, z]), Vector(-D[j]), .9)
                G[i, j] = np.array(h[0]) + D[j] * .0045 if h[0] is not None else c + D[j] * .3 + [0, 0, z]
        P, N, Fq = sheet(G, True, lambda g: outward(g))
        ring = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.concatenate([G[0], G[0, :1]]), axis=0), axis=1))]
        ring = ring / ring[-1] * round(ring[-1] / st["hem"])          # 무늬가 뒤에서 딱 이어진다
        uv = np.stack([np.repeat(ring[None], 7, 0), np.repeat(np.linspace(1, 0, 7)[:, None], len(ring), 1)], -1).reshape(-1, 2)
        keep("band", "", P, N, uv, Fq, occlude(tree, P, N), drape(P, U, Wu), names)
    # ── 소매 끝 ───────────────────────────────────────────────────
    if st["cuff"]:
        gown = m.mesh["cloth__gown"]
        for side in ("left", "right"):
            e, h = J[side + "_elbow"], J[side + "_hand"]
            ax = norm(h - e)
            a0 = norm(np.cross(ax, [0, 1., 0]))
            a1 = np.cross(ax, a0)
            mine = gown[2][:, [i for i, n in enumerate(names) if n.startswith(side) and any(q in n for q in ("elbow", "hand"))]].sum(1) > .6     # 허리께의 몸통에 닿지 않게 그 팔의 소매만 본다
            near = tree_of([(gown[0], gown[1][mine[gown[1]].all(1)], gown[2])])[0]
            L = np.linalg.norm(h - e)
            fur = st["cuff"] == "fur"
            rows = np.linspace(L - .024, L - (.080 if fur else .070), 7)
            ph = np.linspace(0, 2 * np.pi, 36, endpoint=False)
            G = np.zeros((7, 36, 3))
            for i, s in enumerate(rows):
                for j, q in enumerate(ph):
                    d = a0 * np.cos(q) + a1 * np.sin(q)
                    hit = near.ray_cast(Vector(e + ax * s + d * .13), Vector(-d), .13)
                    r = .13 - hit[3] if hit[0] is not None else np.nan
                    G[i, j] = [r, s, q]
            r = G[..., 0]
            r = np.where(np.isnan(r), np.nanmedian(r), r)
            r = gaussian_filter(np.minimum(r, np.median(r) * 1.35), (1, 1.5), mode=("nearest", "wrap")) + (.006 if fur else .004)
            if fur:
                r = r + .007 * np.sin(np.linspace(0, np.pi, 7))[:, None]
            G = e + ax * rows[:, None, None] + r[..., None] * (a0 * np.cos(ph)[:, None] + a1 * np.sin(ph)[:, None])[None]
            P, N, Fq = sheet(G, True, lambda g: g - (e + ax * ((g - e) @ ax)[..., None]))
            round_ = np.linspace(0, .28, 37)
            uv = np.stack([np.repeat(round_[None], 7, 0) / (1 if fur else .070), np.repeat(np.linspace(0, .06 if fur else 1, 7)[:, None], 37, 1)], -1).reshape(-1, 2)
            w = drape(P, gown[0][mine], gown[2][mine])
            shells("fur", P, N, uv, Fq, occlude(tree, P, N), w, names) if fur else keep("band", "", P, N, uv, Fq, occlude(tree, P, N), w, names)
    # ── 어깨를 덮는 털 깃. 겨울 덮개와 같은 방법으로 짓는다 ───────────────────────
    if st["fur"]:
        env = dict(os.environ)
        env.pop("LONG", None)
        env["DEEP"] = str(st.get("deep", 1))
        subprocess.run([sys.executable, f"{HERE}/../people/cape.py", folder + "/cape", os.path.abspath(GLB % who)], check=True, env=env)
        q = json.load(open(f"{folder}/cape/{who}.json"))
        g = lambda k, n: np.array(q[k], float).reshape(-1, n)
        P, N = cape.turn(g("p", 3)), cape.turn(g("n", 3))
        w = np.zeros((len(P), nJ))
        np.put_along_axis(w, g("b", 4).astype(int), g("w", 4), 1)
        P = P + N * .011                                   # 망토가 이 밑으로 들어간다
        shells("fur", P, N, g("uv", 2), g("f", 3).astype(int)[:, ::-1], np.array(q["ao"]), w, names)
        cloth.append((P, g("f", 3).astype(int)[:, ::-1], w))
    # ── 목에 두른 주름 레이스 ─────────────────────────────────────────
    if st["ruff"]:
        ph = np.linspace(0, 2 * np.pi, 480, endpoint=False)
        head = tree_of(body[:1])[0]
        base = []
        for q in ph:
            d = np.array([np.sin(q), -np.cos(q), 0])
            c = nk + np.array([0, -.010, .052 * size + .020 * -np.cos(q) * -1 * -1])
            hit = head.ray_cast(Vector(c + d * .2), Vector(-d), .2)
            base.append(.2 - hit[3] if hit[0] is not None else .06)
        base = gaussian_filter1d(np.minimum(np.array(base), .085), 14, mode="wrap") + .006
        folds, rows = 30, np.linspace(0, 1, 7)
        G = np.zeros((7, 480, 3))
        for i, k in enumerate(rows):
            wave = np.sin(ph * folds)
            r = base + k * .074 * size
            z = nk[2] + (.044 + .022 * k) * size + .0165 * wave * min(1, k * 2.2 + .25) - .020 * np.cos(ph)
            G[i] = np.stack([nk[0] + np.sin(ph) * r, nk[1] - .010 - np.cos(ph) * r, z], -1)
        P, N, Fq = sheet(G, True, lambda g: np.broadcast_to([0, 0, 1.], g.shape))
        uv = np.stack([np.repeat(np.linspace(0, .9, 481)[None], 7, 0), np.repeat((rows * .05)[:, None], 481, 1)], -1).reshape(-1, 2)
        w = np.zeros((len(P), nJ))
        w[:, names.index("neck")] = .75
        w[:, names.index("spine_3")] = .25
        dip = np.tile(np.r_[np.sin(ph * folds), 0], 7)
        keep("lace", "", P, N, uv, Fq, (.82 + .18 * dip) * np.repeat(.62 + .38 * rows, 481), w, names)
    # ── 망토 ────────────────────────────────────────────────────
    if st["cape"] is not None:
        for path in poses:
            mantle(who, path, st, m, cloth, body, names)
    if st["fur"]:                 # 털 깃에 덮인 윗부분은 들어낸다. 남겨 두면 깃을 뚫고 나온다
        for one in out:
            if one["what"] in ("mantle", "trim"):
                z = np.array(one["p"]).reshape(-1, 3)[:, 2]
                f = np.array(one["f"]).reshape(-1, 3)
                one["f"] = f[(z[f] < nk[2] - .185 * size).any(1)].ravel().tolist()
    json.dump(out, open(f"{folder}/{who}.json", "w"))


SHELLS = 9


def shells(what, P, N, uv, F, ao, w, names):
    k = len(P)
    t = np.repeat(np.linspace(0, 1, SHELLS), k)
    keep(what, "", np.tile(P, (SHELLS, 1)), np.tile(N, (SHELLS, 1)), np.tile(uv, (SHELLS, 1)), np.concatenate([F + i * k for i in range(SHELLS)]), np.tile(ao, SHELLS), np.tile(w, (SHELLS, 1)), names, t)


def mantle(who, path, st, m, cloth, body, names):
    pose = os.path.basename(path)[:-5].split("_")[-1]
    data = json.load(open(path))
    M = np.stack([np.array(data["bones"][n]).reshape(3, 4) for n in names])                 # 게임의 축(y가 위)
    turn = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0.]])
    M = np.concatenate([turn @ M[:, :, :3] @ turn.T, turn @ M[:, :, 3:]], 2)
    bend = lambda p, w: np.einsum("vb,bij,vj->vi", w, M[:, :, :3], p) + w @ M[:, :, 3]
    parts = [(bend(p, w), f, w) for p, f, w in cloth + body if len(p)]
    hands = [i for i, n in enumerate(names) if any(k in n for k in ("elbow", "hand", "thumb", "index", "middle", "ring", "pinky"))]
    seat = CHAIR.get(pose)
    at = lambda n: M[names.index(n), :, :3] @ m.joint[n] + M[names.index(n), :, 3]
    nk, hip = at("neck"), at("hips")
    size = (m.joint["neck"][2] - m.joint["hips"][2]) / .50
    # 몸: 천이 걸리지 않게 두 팔은 뺀다(망토는 팔 뒤로 넘긴다)
    V, F, k = [], [], 0
    for p, f, w in parts:
        ok = ~((w[:, hands].sum(1) > .5)[f].any(1))
        V.append(p)
        F.append(f[ok] + k)
        k += len(p)
    V, F = np.concatenate(V), np.concatenate(F)
    skin = BVHTree.FromPolygons(V.tolist(), F.tolist())
    # 어깨에 놓을 첫 줄: 앞은 쇄골 바깥에서, 뒤는 목덜미 밑으로
    nu, L = 97, 0
    u = np.linspace(-1, 1, nu)
    th = u * np.radians(152 if st["fur"] else 88)               # 0이 등 쪽
    D = np.stack([np.sin(th), np.cos(th), 0 * th], -1)
    top = []
    for d in D:
        c = nk + np.array([0, 0, -.105 * size])
        way = norm(d + np.array([0, 0, .62]))
        h = skin.ray_cast(Vector(c + way * .6), Vector(-way), .6)
        top.append(np.array(h[0]) + way * .003 if h[0] is not None else c + way * .15)
    top = np.array(top)
    top = gaussian_filter1d(top, 2.5, axis=0, mode="nearest")
    # 밑단까지의 길이만큼 바깥으로 비스듬히 펼쳐 놓고 떨어뜨린다
    floor = 0.
    fall = top[:, 2] - (floor + st["cape"])
    if seat is None:
        long_ = fall + (.10 * np.clip(np.cos(th), 0, 1) if st["cape"] < .1 else 0)
    else:       # 앉으면 등 쪽은 깔고 앉은 데까지만, 앞자락은 팔걸이 안쪽으로 흘러 의자 앞에 떨어진다
        long_ = np.interp(np.abs(u), [0, .42, .60, 1], [nk[2] - seat[1] - .06, nk[2] - seat[1] + .02, 1.05, 1.22])
        long_ = gaussian_filter1d(long_, 4, mode="nearest")
    rows = 74
    k = np.linspace(0, 1, rows)[:, None, None]
    flare = norm(D * [1, 1, 0]) * .30 + np.array([0, 0, -1.])
    if seat is not None:
        flare = np.stack([np.sin(th) * .16, np.cos(th) * .10 - .22 * np.clip(-np.cos(th) + .1, 0, 1), -np.ones(nu)], -1)
    G = top[None] + k * long_[None, :, None] * norm(flare)[None]
    if seat is not None:            # 의자 판과 팔걸이 위로 들어 올려 놓고 시작한다
        G[..., 2] = np.maximum(G[..., 2], np.where(np.abs(G[..., 1] - hip[1]) < .3, seat[1] + .16 + .02 * k[..., 0], G[..., 2]))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene

    def obj(name, v, f):
        me = bpy.data.meshes.new(name)
        me.from_pydata(np.asarray(v).tolist(), [], np.asarray(f).tolist() if not isinstance(f, list) else f)
        me.update()
        o = bpy.data.objects.new(name, me)
        sc.collection.objects.link(o)
        return o

    def solid(o, gap, rub=12.):
        o.modifiers.new("c", "COLLISION")
        o.collision.thickness_outer, o.collision.cloth_friction, o.collision.use_culling = gap, rub, False
    solid(obj("body", V, F), .006)

    def box(x0, x1, y0, y1, z0, z1):
        v = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
        solid(obj("box", v, [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]), .006)
    box(-3, 3, -3, 3, -.2, 0)
    if seat is not None:
        x, z, ahead, arm = seat
        mid = hip[1] + ahead - .0                                  # 의자 가운데는 앉은 사람의 뒤쪽(+y)
        box(-x, x, mid - .40, mid + .30, .0, z + .035)
        for s in (-1, 1):
            box(min(s * (x - .07), s * (x + .07)), max(s * (x - .07), s * (x + .07)), mid - .42, mid + .40, .0, arm)
        box(-x, x, mid + .27, mid + .40, .0, 1.9)
    i = np.arange(rows * nu).reshape(rows, nu)
    FF = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4)
    o = obj("mantle", G.reshape(-1, 3), FF)
    # 천의 본: 위는 좁고 아래는 넓은 부채꼴. 넓을수록 주름이 깊다
    around = np.r_[0, np.cumsum(np.linalg.norm(np.diff(top, axis=0), axis=1))]
    wide = 1 + k[..., 0] * (1.15 if seat is None else .75)
    key = o.shape_key_add(name="Basis")
    rest = o.shape_key_add(name="rest")
    R = np.stack([(around - around[-1] / 2)[None] * wide * 1.04, 0 * wide * around[None], -k[..., 0] * long_[None]], -1)
    rest.data.foreach_set("co", R.reshape(-1, 3).astype(np.float32).ravel())
    rest.value = 0
    g = o.vertex_groups.new(name="pin")
    g.add(i[:2].ravel().tolist(), 1., "REPLACE")
    g.add(i[2:5].ravel().tolist(), .25, "REPLACE")
    c = o.modifiers.new("cloth", "CLOTH")
    s = c.settings
    s.quality, s.mass, s.air_damping = 6, .40, 2.0
    s.tension_stiffness = s.compression_stiffness = 22
    s.shear_stiffness, s.bending_stiffness = 8, 1.6
    s.vertex_group_mass, s.pin_stiffness = "pin", 3
    s.rest_shape_key = rest
    c.collision_settings.collision_quality, c.collision_settings.distance_min = 3, .005
    c.collision_settings.use_self_collision, c.collision_settings.self_distance_min = True, .004
    frames = int(os.environ.get("FRAMES", 60))
    sc.frame_end = frames
    c.point_cache.frame_end = frames
    for fr in range(1, frames + 1):
        sc.frame_set(fr)
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    A = np.array([v.co for v in e.data.vertices]).reshape(rows, nu, 3)
    A[2:] = gaussian_filter(A, (.7, .7, 0), mode="nearest")[2:]
    print(who, pose, "망토", A.reshape(-1, 3).min(0).round(2), A.reshape(-1, 3).max(0).round(2), flush=True)
    np.save(f"/tmp/mantle_{who}_{pose}.npy", A)
    # 무게: 위는 어깨와 등을, 아래로 갈수록 골반을 따른다
    Wp = np.concatenate([w for _, _, w in parts])
    from sleeves import drape
    pin = drape(top, V, Wp)
    pin[:, hands] = 0
    pin /= pin.sum(1, keepdims=True)
    low = np.zeros(len(names))
    low[names.index("hips")] = 1
    mix = np.clip(k * 2.6 - .10, 0, 1)
    mix = mix * mix * (3 - 2 * mix)
    W = (pin[None] * (1 - mix) + low * mix).reshape(-1, len(names))
    X = np.einsum("vb,bij->vij", W, M[:, :, :3])
    back = lambda p: np.linalg.solve(X, (p - W @ M[:, :, 3])[..., None])[..., 0]
    tree = BVHTree.FromPolygons(np.concatenate([V, A.reshape(-1, 3)]).tolist(), [list(map(int, f)) for f in F] + (FF + len(V)).tolist())
    out_ = lambda g: g - np.array([nk[0], nk[1], 0]) - g * [0, 0, 1]
    P, N, T = sheet(A, False, out_)
    way = np.linalg.solve(np.linalg.inv(X).transpose(0, 2, 1), N[..., None])[..., 0] if False else norm(np.einsum("vji,vj->vi", X, N))
    ao = occlude(tree, P, N, .16, 20)
    uv = np.stack([R[..., 0], -R[..., 2]], -1).reshape(-1, 2)
    keep("mantle", pose, back(P), way, uv, T, ao, W, names)
    # 가장자리에 수놓은 띠: 두 앞자락과 밑단
    from scipy.ndimage import map_coordinates
    wideness = .085 if st["fur"] else .060
    pick = lambda field, a, b: np.stack([map_coordinates(field[..., q], [a, b], order=1, mode="nearest") for q in range(field.shape[-1])], -1)
    Nf, Wf, Xf = N.reshape(rows, nu, 3), W.reshape(rows, nu, -1), None
    for edge in ("l", "r", "hem"):
        n1 = 6
        if edge == "hem":
            b = np.linspace(0, nu - 1, nu * 2)
            step = np.array([np.interp(q, np.arange(nu), long_) for q in b]) / (rows - 1)
            a = (rows - 1) - np.linspace(0, 1, n1)[:, None] * wideness / step[None]
            b = np.broadcast_to(b, a.shape)
        else:
            a = np.linspace(0, rows - 1, rows * 2)
            step = np.interp(a, np.arange(rows), np.linalg.norm(R[:, 1] - R[:, 0], axis=-1))
            q = np.linspace(0, 1, n1)[:, None] * wideness / step[None]
            b = q if edge == "l" else nu - 1 - q
            a = np.broadcast_to(a, b.shape)
        for face in (1, -1):      # 겉과 안
            Q, Nq, Wq = pick(A, a, b), norm(pick(Nf, a, b)) * face, pick(Wf, a, b)
            Q = Q + Nq * .0035
            Pq, _, Tq = sheet(Q, False, lambda g_: Nq)
            Wq = Wq.reshape(-1, len(names))
            Xq = np.einsum("vb,bij->vij", Wq, M[:, :, :3])
            run = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pick(R, a, b)[0], axis=0), axis=1))]
            uv = np.stack([np.repeat(run[None] / wideness, n1, 0), np.repeat(np.linspace(0, 1, n1)[:, None], len(run), 1)], -1).reshape(-1, 2)
            Nq = Nq.reshape(-1, 3)
            ao = occlude(tree, Pq, Nq, .16, 16)
            keep("trim", pose, np.linalg.solve(Xq, (Pq - Wq @ M[:, :, 3])[..., None])[..., 0], norm(np.einsum("vji,vj->vi", Xq, Nq)), uv, Tq, ao, Wq, names)


main()
