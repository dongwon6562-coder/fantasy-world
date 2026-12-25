"""죽은 이를 기리는 꽃과 초, 경비병의 칼을 만든다.

/root/bv/bin/python keepsakes.py <game/people/models 폴더>
정점 색 R은 가림. UV는 미터 단위(천과 쇠의 재질이 함께 쓴다). Blender 좌표에서 만들고 glTF가 y를 위로 돌린다.
"""
import sys
import bpy
import numpy as np

OUT = sys.argv[1]; rng = np.random.default_rng(12); norm = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-9)


def start(): bpy.ops.wm.read_factory_settings(use_empty=True); return {}


def put(parts, name, V, F, U, ao=None):
    V = np.asarray(V, float); parts.setdefault(name, [[], [], [], [], 0]); p = parts[name]
    p[0].append(V); p[1] += [[i + p[4] for i in f] for f in F]; p[2] += U; p[3].append(np.ones(len(V)) if ao is None else ao); p[4] += len(V)


def tube(path, rad, k=8, cap=True):
    """길을 따라 굵기가 변하는 관. rad가 (n, 2)이면 납작한 관이다."""
    P = np.asarray(path, float); n = len(P); T = norm(np.gradient(P, axis=0)); X = np.cross(T[0], [0, 0, 1.]); X = norm(X if np.linalg.norm(X) > .1 else np.cross(T[0], [1., 0, 0])); R = np.broadcast_to(np.asarray(rad, float).reshape(n, -1), (n, 2)); a = np.arange(k) * 2 * np.pi / k; V = []
    for i in range(n):
        X = norm(X - T[i] * (X @ T[i])); Y = np.cross(T[i], X); V.append(P[i] + np.outer(np.cos(a) * R[i, 0], X) + np.outer(np.sin(a) * R[i, 1], Y))
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; w = 2 * np.pi * R.mean() / k
    F = [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for j in range(n - 1) for i in range(k)]; U = [[(i * w, L[j]), ((i + 1) * w, L[j]), ((i + 1) * w, L[j + 1]), (i * w, L[j + 1])] for j in range(n - 1) for i in range(k)]
    if cap:
        F += [list(range(k))[::-1], [(n - 1) * k + i for i in range(k)]]; U += [[(np.cos(x) * R[0, 0], np.sin(x) * R[0, 1]) for x in a[::-1]], [(np.cos(x) * R[-1, 0], np.sin(x) * R[-1, 1]) for x in a]]
    return np.concatenate(V), F, U


def finish(parts, file, flat=()):
    for name, (V, F, U, A, _) in parts.items():
        me = bpy.data.meshes.new(name); me.from_pydata(np.concatenate(V).tolist(), [], F); me.polygons.foreach_set("use_smooth", [name not in flat] * len(F)); me.uv_layers.new(name="uv").data.foreach_set("uv", np.array([c for u in U for q in u for c in q], np.float32))
        ao = np.concatenate(A); me.color_attributes.new("Color", "FLOAT_COLOR", "POINT").data.foreach_set("color", np.c_[ao, ao, ao, np.ones(len(ao))].astype(np.float32).ravel()); me.materials.append(bpy.data.materials.new(name)); me.validate()
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); print(file, name, sum(len(f) - 2 for f in F))
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{file}.glb", export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_animations=False)


# 꽃과 초. 검은 천 위에 꽃다발 하나와 키가 다른 초 셋
P = start(); n = 30; g = np.linspace(-1, 1, n); X, Y = np.meshgrid(g * .33, g * .25, indexing="ij"); r = np.maximum(np.abs(g)[:, None], np.abs(g)[None])
Z = .006 + .007 * (np.sin(X * 31 + 2 * np.sin(Y * 13)) * np.sin(Y * 23 + 1.3) + .6 * np.sin(X * 57 + Y * 41)) * (.35 + .65 * r); Z = np.maximum(Z, .002); X, Y = X * (1 + .05 * np.sin(Y * 19 + 1)), Y * (1 + .07 * np.sin(X * 17))
I = np.arange(n * n).reshape(n, n); F = np.stack([I[:-1, :-1], I[1:, :-1], I[1:, 1:], I[:-1, 1:]], -1).reshape(-1, 4).tolist(); C = np.stack([X, Y, Z], -1).reshape(-1, 3); put(P, "cloth__pall", C, F, [[tuple(C[i, :2]) for i in f] for f in F])
for x, y, h, rad in ((.19, .10, .125, .024), (.245, .03, .080, .027), (.135, .155, .055, .022)):   # 녹아내린 초
    t = np.linspace(0, 1, 12); prof = np.r_[[(rad * 1.45, .004), (rad * 1.25, .009)], np.c_[rad * (1.04 - .06 * t), .012 + t * (h - .012)], [(rad * .80, h + .001), (rad * .55, h - .005), (.0015, h - .006)]]; k = 20; a = np.arange(k) * 2 * np.pi / k; drip = 1 + .10 * np.clip(np.sin(a * 3 + x * 90), 0, 1) ** 3
    V = np.concatenate([np.stack([x + np.cos(a) * q * drip, y + np.sin(a) * q * drip, np.full(k, z) - (.012 * np.sin(a + x * 40) if j > 10 else 0)], -1) for j, (q, z) in enumerate(prof)]); m = len(prof)
    F = [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for j in range(m - 1) for i in range(k)]; put(P, "wax", V, F, [[(V[i, 0], V[i, 2]) for i in f] for f in F]); put(P, "wick", *tube([[x, y, h - .008], [x, y, h + .004], [x + .002, y, h + .011]], [.0012, .0012, .0009], 5))
tie = np.array([-.03, -.055, .030])
for i in range(17):   # 들꽃: 끈으로 묶은 자리에서 부챗살로 벌어진다
    s = (i / 16 - .5); e = tie + [-.19 + .05 * abs(s) + rng.normal(0, .014), s * .23 + .05 + rng.normal(0, .012), .010 + rng.uniform(0, .045)]; root = tie + [.13 + rng.uniform(-.02, .02), -s * .06 - .03, -.012 + rng.uniform(-.006, .01)]
    q = np.linspace(0, 1, 9)[:, None]; mid = tie + rng.normal(0, .005, 3); path = (1 - q) ** 2 * root + 2 * q * (1 - q) * (mid * 1.5 - (root + e) * .25) + q ** 2 * e; path[:, 2] = np.maximum(path[:, 2], .012); put(P, "stem", *tube(path, np.linspace(.0021, .0013, 9), 5))
    way = norm(path[-1] - path[-2]) + [0, 0, .75]; way = norm(way); A = norm(np.cross(way, [0, 1., .2])); B = np.cross(way, A); kind = "petal__pale" if i % 3 else "petal__violet"; size = rng.uniform(.015, .021) * (1 if i % 3 else .85); m = 9 if i % 3 else 5; c = path[-1]
    for layer in range(2):
        for j in range(m):
            f = (j + layer * .5) * 2 * np.pi / m + rng.normal(0, .08); d = np.cos(f) * A + np.sin(f) * B; w = np.cross(way, d); L = size * (1 - .25 * layer) * rng.uniform(.9, 1.1); wd = L * (.34 if i % 3 else .62); up = .25 + .45 * layer + rng.normal(0, .08)
            row = [(0, .25, 0), (.45, .95, .10), (.85, .80, .20), (1.05, .18, .16)]; V = [c + d * L * t_ + way * L * (up * t_ + z_ - .35 * t_ ** 2) + w * wd * b_ * sg for t_, b_, z_ in row for sg in (-1, 1)]; put(P, kind, V, [[0, 1, 3, 2], [2, 3, 5, 4], [4, 5, 7, 6]], [[(0, 0)] * 4] * 3, np.array([.55, .55, .8, .8, 1, 1, 1, 1]))
    V, F, U = tube([c - way * .002, c + way * .004, c + way * .007], [.0045, .0050, .0022], 8); put(P, "petal__heart", V, F, U)
    for j in range(2):   # 잎
        k_ = rng.integers(3, 7); o = path[k_]; d = norm(norm(path[k_ + 1] - path[k_]) + rng.normal(0, .55, 3) * [1, 1, .4]); w = norm(np.cross(d, [0, 0, 1.])); L = rng.uniform(.030, .050); V = [o + d * L * t_ + w * L * b_ * sg + [0, 0, .25 * L * t_ * (1 - t_)] for t_, b_ in ((0, .02), (.35, .13), (.7, .10), (1, .01)) for sg in (-1, 1)]; put(P, "stem", V, [[0, 1, 3, 2], [2, 3, 5, 4], [4, 5, 7, 6]], [[(0, 0)] * 4] * 3)
a = np.linspace(0, 2 * np.pi, 15); put(P, "cloth__tie", *tube(np.stack([tie[0] + .004 * np.sin(a), tie[1] + .017 * np.cos(a), tie[2] + .015 * np.sin(a)], -1), np.tile([.0015, .0075], (15, 1)), 6))
finish(P, "memorial")

# 칼: 칼집에 든 채 허리에 매단다. 원점은 칼집 어귀, 칼끝은 -z
P = start(); t = np.linspace(0, 1, 10); w = .0245 - .008 * t ** 2.2
put(P, "leather__scabbard", *tube(np.c_[0 * t, .010 * t ** 2, -.72 * t], np.c_[w, np.full(10, .0085)], 14))
put(P, "steel__chape", *tube([[0, .0085, -.655], [0, .0098, -.70], [0, .0102, -.727], [0, .0103, -.737]], [[.0205, .0105], [.0190, .0105], [.0130, .0085], [.0040, .0040]], 14)); put(P, "steel__chape", *tube([[0, 0, .004], [0, 0, -.034]], [[.0262, .0110], [.0258, .0106]], 14))
x = np.linspace(-1, 1, 13); put(P, "steel__guard", *tube(np.c_[x * .098, 0 * x, .016 - .012 * np.abs(x) ** 2.4], np.c_[.0066 + .0016 * np.abs(x) ** 3, .0066 + .0022 * np.abs(x) ** 3], 10))
z = np.linspace(.022, .118, 40); put(P, "leather__grip", *tube(np.c_[0 * z, 0 * z, z], np.c_[.0135 + .0012 * np.sin((z - .022) / .096 * np.pi) + .0008 * np.sin(z * 900), .0098 + .0010 * np.sin((z - .022) / .096 * np.pi) + .0008 * np.sin(z * 900)], 12))
q = np.linspace(0, np.pi, 12); put(P, "steel__guard", *tube(np.c_[0 * q, -.0135 * np.cos(q), 0 * q + .139], np.maximum(.0225 * np.sin(q) ** .55, .001), 18))
for y in (-.045, -.155): put(P, "leather__scabbard", *tube(np.c_[np.sin(a) * 0 + .028 * np.cos(a), .013 * np.sin(a), y + 0 * a], np.tile([.0022, .0075], (15, 1)), 6))
finish(P, "sword")
