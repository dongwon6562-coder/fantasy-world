"""전나무 가지를 바늘잎 하나하나까지 모형으로 만들어 위와 옆에서 찍는다. 끝이 잘리지 않고 그림 안에서 끝난다.

bv python bough.py <줄 0~3>   OUT/bough_<줄>.npz
bv python bough.py join       OUT/fir_cards.npz (forest.py maps가 읽는다)
"""
import os
import sys

import numpy as np

import fir as F

LONG, WIDE, W, H, OUT = F.LONG, F.WIDE, F.W, F.H, F.OUT
REACH = (2.9, 2.9, 2.1, 1.3)
norm = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def grow(row):
    """가지 하나: x가 뻗는 쪽, y가 옆, z가 위. 곁가지는 옆으로 펴지며 아래로 처진다"""
    g = np.random.default_rng(300 + row); L = REACH[row] - .06; runs = []

    def run(at, way, long, r, droop, level, age):
        n = max(int(long / .03), 3); P, D, b = [at], norm(way), 0.
        for i in range(n):
            b = b * .8 + g.normal(0, .035 if level else .012) - (0 if level else .10 * D[1] + .05 * P[-1][1]); D = norm(D + [-D[1] * b, D[0] * b, -droop * (.4 + 1.2 * i / n) / n * 2 + g.normal(0, .012)]); P.append(P[-1] + D * long / n)
        P = np.array(P); runs.append((P, np.linspace(r, r * .3, n + 1), level, age)); return P, n

    P, n = run(np.array([.02, 0, 0]), np.array([1, 0, .10]), L, .016, .05 if row < 3 else -.05, 0, 0)
    f, side = .10 if row < 2 else .06, 1
    while f < .985:
        j = min(int(f * n), n - 1); D = norm(P[j + 1] - P[j]); side = -side
        shape = (.34 + .66 * np.sin(np.pi * np.clip(f * .86 + .10, 0, 1)) ** .9) * (1 - f ** 6 * .55)
        long = min(.60 * (L / 2.84) ** .6, (L - P[j][0]) * .95 + .05) * shape * g.uniform(.78, 1.16)
        a = side * g.uniform(.72, 1.0)
        Q, m = run(P[j], np.array([D[0] * np.cos(a) - D[1] * np.sin(a), D[0] * np.sin(a) + D[1] * np.cos(a), g.normal(-.05, .16)]), long, .006, g.uniform(.25, .75), 1, f)
        h, s2 = .22, side
        while h < .95 and long > .12:
            i = min(int(h * m), m - 1); E = norm(Q[i + 1] - Q[i]); s2 = -s2; c = s2 * g.uniform(.6, .95)
            run(Q[i], np.array([E[0] * np.cos(c) - E[1] * np.sin(c), E[0] * np.sin(c) + E[1] * np.cos(c), g.normal(-.10, .22)]), long * g.uniform(.28, .46) * (1.15 - .6 * h), .0035, g.uniform(.2, .8), 2, f)
            h += g.uniform(.030, .050) / long
        f += g.uniform(.0125, .020) * 2.84 / L * (.8 if row > 1 else 1)
    return g, runs


def render(row):
    import bpy
    from mathutils import Matrix, Vector
    g, runs = grow(row); NV, NC, WV, WT = [], [], [], []
    for P, R, level, age in runs:
        seg = np.linalg.norm(np.diff(P, axis=0), axis=1).sum(); k = int(seg / (.0017 if level else .0030)); t = np.sort(g.random(k)); i = np.minimum((t * (len(P) - 1)).astype(int), len(P) - 2); u = t * (len(P) - 1) - i
        at, D = P[i] + (P[i + 1] - P[i]) * u[:, None], norm(P[i + 1] - P[i])
        s = norm(np.cross(D, np.array([0, 0, 1.]))); up = np.cross(s, D); a = g.uniform(-.55, np.pi + .55, k)          # 바늘은 옆과 위로 난다
        out = norm(D * g.uniform(.55, 1.0, k)[:, None] + s * np.cos(a)[:, None] + up * (np.sin(a) * .62)[:, None]); long = g.uniform(.022, .038, k) * (1.1 - .35 * t)
        flat = norm(np.cross(out, g.normal(0, 1, (k, 3)))) * g.uniform(.0021, .0032, k)[:, None]
        NV.append(np.stack([at - flat, at + flat, at + out * long[:, None]], 1)); tip = np.clip((t - .72) / .28, 0, 1)[:, None] * (level > 0)
        q = np.array([.030, .068, .030]) * (1 - tip) + np.array([.085, .135, .038]) * tip; NC.append((q * g.uniform(.75, 1.3, k)[:, None])[:, None].repeat(3, 1))
        D = norm(np.gradient(P, axis=0)); s = norm(np.cross(D, [0, 0, 1.])); up = np.cross(s, D); a = np.linspace(0, 2 * np.pi, 6)[:-1]
        v = (P[:, None] + (np.cos(a)[None, :, None] * s[:, None] + np.sin(a)[None, :, None] * up[:, None]) * R[:, None, None]).reshape(-1, 3); i = sum(map(len, WV)) + np.arange(len(P) * 5).reshape(-1, 5); j = np.roll(i, -1, 1)
        WV.append(v); WT += [np.stack([i[:-1], i[1:], j[1:]], -1).reshape(-1, 3), np.stack([i[:-1], j[1:], j[:-1]], -1).reshape(-1, 3)]
    NV, NC = np.concatenate(NV).reshape(-1, 3), np.concatenate(NC).reshape(-1, 3); print(row, "바늘", len(NV) // 3, flush=True)
    sheet = {k: np.zeros((H, W * 2, 4), np.float32) for k in "cn"}
    for kind in "cn":
        sc, cam = F.studio(W, H, LONG); sc.cycles.samples = 40 if kind == "c" else 12
        for v, t, c in ((NV, np.arange(len(NV)).reshape(-1, 3), NC), (np.concatenate(WV), np.concatenate(WT), None)):
            ob = F.model(v, t, np.zeros((len(v), 2)))
            if kind == "n":
                m = F.material(None, True)
            else:
                m = bpy.data.materials.new("l"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); o, d = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeBsdfDiffuse"); d.inputs[0].default_value = (.075, .050, .032, 1)
                if c is not None:
                    at = ob.data.color_attributes.new("c", "FLOAT_COLOR", "POINT"); at.data.foreach_set("color", np.column_stack([c, np.ones(len(c))]).astype(np.float32).ravel()); q = nt.nodes.new("ShaderNodeVertexColor"); q.layer_name = "c"; nt.links.new(q.outputs[0], d.inputs[0])
                nt.links.new(d.outputs[0], o.inputs[0])
            ob.data.materials.append(m)
        for col, turn in enumerate((Matrix.Identity(3), Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))))):
            cam.matrix_world = Matrix.Translation(turn @ Vector((LONG / 2, 0, 6))) @ turn.to_4x4()
            sheet[kind][:, col * W:(col + 1) * W] = F.shoot(sc, W, H)[::-1]
    np.savez_compressed(f"{OUT}/bough_{row}.npz", **{k: v.astype(np.float16) for k, v in sheet.items()})


if __name__ == "__main__":
    if sys.argv[1] == "join":
        d = [np.load(f"{OUT}/bough_{r}.npz") for r in range(4)]; np.savez_compressed(f"{OUT}/fir_cards.npz", color=np.concatenate([q["c"] for q in d]), normal=np.concatenate([q["n"] for q in d]), reach=REACH)
    else:
        render(int(sys.argv[1]))
