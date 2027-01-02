"""참나무 잔가지를 잎 하나하나까지 모형으로 만들어 찍은 그림. 성기게 벌어진 잎 사이로 하늘이 보이게 한다.

bv python spray.py <0~3>   OUT/spray_<k>.npz (color, normal)
gv python spray.py sheet   textures/canopy.webp, canopy_n.webp, OUT/canopy.png
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.environ.get("OUT_DIR", "/root/build") + "/wilds"
S, WIDE = 1024, 1.36                 # 그림 한 칸의 화소와 담는 폭(m)


def norm(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def leaf():
    """물결 모양 가장자리의 참나무 잎 한 장. 길이 1, 잎맥을 따라 접히고 끝이 처진다"""
    t = np.linspace(0, 1, 15)
    half = (.05 + .225 * np.sin(np.pi * np.clip(t * .93 + .03, 0, 1) ** 1.25)) * (1 + .20 * np.cos(t * 2 * np.pi * 4.2 + 2.6)) * np.clip((1.02 - t) * 7, 0, 1) * np.clip(t * 9 + .12, 0, 1)
    u = np.array([-1, -.5, 0, .5, 1.])
    v = np.stack([t[:, None].repeat(5, 1), half[:, None] * u[None], .16 * half[:, None] ** .9 * np.abs(u)[None] - .20 * t[:, None] ** 2 + .05 * t[:, None]], -1)
    i = np.arange(15 * 5).reshape(15, 5)
    f = np.concatenate([np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 3)])
    vein = np.clip(1 - np.abs(u) * 3.2, 0, 1)[None].repeat(15, 0)
    return v.reshape(-1, 3), f, vein.ravel()


def grow(seed):
    g = np.random.default_rng(seed)
    leaves, woods = [], []

    def twig(at, way, long, r, level):
        n = max(int(long / .035), 3)
        P, D, bend = [at], way, 0.
        for i in range(n):
            bend = bend * .8 + g.normal(0, .065)
            D = norm(D + np.array([-D[1], D[0], 0]) * bend + np.array([0, 0, g.normal(0, .05)]))
            P.append(P[-1] + D * long / n)
        P = np.array(P); woods.append((P, np.linspace(r, r * .45, n + 1)))
        side = 1 if g.random() < .5 else -1
        if level < 2:
            f = .16 if level == 0 else .22
            while f < .97:
                j = min(int(f * n), n - 1); D = norm(P[j + 1] - P[j]); side = -side
                a = side * g.uniform(.6, 1.05)
                out = np.array([D[0] * np.cos(a) - D[1] * np.sin(a), D[0] * np.sin(a) + D[1] * np.cos(a), g.normal(.0, .30)])
                twig(P[j], norm(out), long * g.uniform(.36, .56) * (1.10 - .45 * f), r * .55, level + 1)
                f += g.uniform(.10, .17) if level == 0 else g.uniform(.20, .32)
        if level > 0:
            f = .25
            while f < 1.0:
                j = min(int(f * n), n - 1); D = norm(P[j + 1] - P[j]); side = -side
                put(P[j], D, side * g.uniform(.6, 1.3))
                f += g.uniform(.050, .085) / long
        for k in range(4):
            put(P[-1], norm(P[-1] - P[-2]), (k - 1.5) * .55 + g.normal(0, .15))

    def put(at, D, a):
        way = norm(np.array([D[0] * np.cos(a) - D[1] * np.sin(a), D[0] * np.sin(a) + D[1] * np.cos(a), g.normal(.05, .28)]))
        up = norm(np.array([g.normal(0, .42), g.normal(0, .42), 1.]))
        s = norm(np.cross(up, way)); up = np.cross(way, s)
        leaves.append((at + way * .010, way, s, up, g.uniform(.062, .108), g.random(), g.random()))
    twig(np.array([g.normal(0, .05), -.60, 0]), norm(np.array([g.normal(0, .18), 1, 0])), 1.0, .008, 0)
    for side in (-1, 1):
        twig(np.array([.02 * side, -.50, -.05]), norm(np.array([side * g.uniform(.75, 1.1), .8, -.05])), g.uniform(.58, .74), .006, 1 if g.random() < .0 else 0)
    # 그림 한가운데에 꼭 맞게 옮기고 줄인다
    q = np.array([l[0] + l[1] * l[4] * .6 for l in leaves])[:, :2]; lo, hi = q.min(0), q.max(0); mid = np.array([*(lo + hi) / 2, 0]); k = (WIDE - .14) / (hi - lo).max()
    return [((a - mid) * k, w, s, u, z * max(k, .9), *r) for a, w, s, u, z, *r in leaves], [((P - mid) * k, R) for P, R in woods]


def snug(n):
    """네모난 칸을 고르게 채우는 가지인가"""
    q = np.array([l[0] for l in grow(n)[0]])[:, :2]; w = np.ptp(q, 0)
    return w.min() / w.max() > .88 and (np.histogram2d(*q.T, bins=5)[0] > 3).mean() > .74


def render(k):
    import bpy
    sys.path.insert(0, os.path.join(HERE, "../forest"))
    import fir as F
    from mathutils import Matrix, Vector
    good = [n for n in range(60, 190) if snug(n)]; leaves, woods = grow(good[k])
    lv, lf, vein = leaf()
    V = np.concatenate([a + (lv[:, :1] * w + lv[:, 1:2] * s + lv[:, 2:] * u) * z for a, w, s, u, z, _, _ in leaves])
    T = np.concatenate([lf + i * len(lv) for i in range(len(leaves))])
    tone = np.array([(q, r) for *_, q, r in leaves]).repeat(len(lv), 0)
    base = np.array([.060, .115, .022]) * (1 - tone[:, :1]) + np.array([.115, .175, .030]) * tone[:, :1]
    base = np.where(tone[:, 1:] > .985, base * [1.5, 1.1, .7], base) * (.85 + .3 * tone[:, 1:])
    base = base * (1 + .55 * np.tile(vein, len(leaves))[:, None])
    WV, WT = [], []
    for P, R in woods:
        D = norm(np.gradient(P, axis=0)); s = norm(np.cross(D, [0, 0, 1.])); u = np.cross(s, D); a = np.linspace(0, 2 * np.pi, 6)[:-1]
        v = (P[:, None] + (np.cos(a)[None, :, None] * s[:, None] + np.sin(a)[None, :, None] * u[:, None]) * R[:, None, None]).reshape(-1, 3)
        b = sum(map(len, WV)); i = b + np.arange(len(P) * 5).reshape(-1, 5); j = np.roll(i, -1, 1)
        WV.append(v); WT += [np.stack([i[:-1], i[1:], j[1:]], -1).reshape(-1, 3), np.stack([i[:-1], j[1:], j[:-1]], -1).reshape(-1, 3)]
    out = {}
    for mode in ("color", "normal"):
        sc, cam = F.studio(S, S, WIDE)
        sc.cycles.samples = 40 if mode == "color" else 12
        for v, t, c in ((V, T, base), (np.concatenate(WV), np.concatenate(WT), None)):
            ob = F.model(v, t, np.zeros((len(v), 2)))
            ob.data.polygons.foreach_set("use_smooth", [True] * len(t))
            if mode == "normal":
                m = F.material(None, True)
            else:
                m = bpy.data.materials.new("l"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
                o, d = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeBsdfDiffuse")
                if c is not None:
                    at = ob.data.color_attributes.new("c", "FLOAT_COLOR", "POINT"); at.data.foreach_set("color", np.column_stack([c, np.ones(len(c))]).astype(np.float32).ravel())
                    q = nt.nodes.new("ShaderNodeVertexColor"); q.layer_name = "c"; nt.links.new(q.outputs[0], d.inputs[0])
                else:
                    d.inputs[0].default_value = (.085, .062, .042, 1)
                nt.links.new(d.outputs[0], o.inputs[0])
            ob.data.materials.append(m)
        cam.matrix_world = Matrix.Translation(Vector((0, 0, 5)))
        out[mode] = F.shoot(sc, S, S)[::-1]
    np.savez_compressed(f"{OUT}/spray_{k}.npz", **{a: b.astype(np.float16) for a, b in out.items()})
    print(k, "잎", len(leaves), "덮음", round(float((out["color"][..., 3] > .5).mean()), 3))


def sheet():
    from PIL import Image
    sys.path.insert(0, HERE)
    import oak  # noqa: F401
    import textures as T
    T.T = os.path.join(HERE, "../../game/wilds/textures")
    col, nor = np.zeros((2 * S, 2 * S, 4), np.float32), np.zeros((2 * S, 2 * S, 3), np.float32)
    yy, xx = np.mgrid[:S, :S]
    rim = np.clip((S / 2 - 6 - np.maximum(abs(yy - S / 2), abs(xx - S / 2))) / 4, 0, 1)
    for k in range(4):
        d = np.load(f"{OUT}/spray_{k}.npz"); c, n = d["color"].astype(np.float32), d["normal"].astype(np.float32)
        a = np.clip(c[..., 3], 0, 1) * rim; rgb = c[..., :3] / np.maximum(c[..., 3:], 1e-3)
        rgb = np.where(rgb < .0031, rgb * 12.92, 1.055 * np.maximum(rgb, 1e-6) ** (1 / 2.4) - .055)
        q = np.s_[(k // 2) * S:(k // 2 + 1) * S, (k % 2) * S:(k % 2 + 1) * S]
        flat = n[..., :3] / np.maximum(n[..., 3:], 1e-3)
        col[q] = np.dstack([np.asarray(T.bleed((np.clip(rgb, 0, 1) * 255).astype(np.float32), a * 255))[..., :3], a * 255])
        nor[q] = np.asarray(T.bleed((np.clip(flat, 0, 1) * 255).astype(np.float32), a * 255))[..., :3]
    T.save("canopy", np.clip(col, 0, 255).astype(np.uint8), 90); T.save("canopy_n", np.clip(nor, 0, 255).astype(np.uint8), 90)
    Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).save(f"{OUT}/canopy.png"); print("평균", [round(float(col[..., i][col[..., 3] > 128].mean())) for i in range(3)])


if __name__ == "__main__":
    sheet() if sys.argv[1] == "sheet" else render(int(sys.argv[1]))
