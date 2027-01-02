"""옷 만들기. 몸을 부풀려 옷본을 뜨고 Blender 천 시뮬레이션으로 주름을 잡는다.

/root/bv/bin/python clothes.py <작업 폴더> <표정> shirt|trousers|apron|cap|shoes      (빵집 주인)
                                    ... gown|skirt|veil|shoes                   (이웃 여인)
                                    ... shirt|trousers|vest|apron|shoes   (여관 주인: 조끼가 있으면 허리 앞치마를 두른다)
                                    ... hat   (주민: 챙이 있는 모자. HAT=straw면 밀짚모자, felt면 둥글게 눌러쓴 옛날 펠트 모자)
                                    ... shirt|trousers|cuirass|mail|shoes|helm   (경비병: 가슴받이, 사슬 어깨 덮개, 챙 달린 투구)
                                    ... shirt|tunic|sash|hood|shawl|pouch|satchel|mask   (도시 사람과 산적: 허벅지를 덮는 웃옷 자락, 허리띠, 어깨 덮개가 달린 두건, 숄, 주머니, 가방)
수건의 길이는 VEIL(옆), VEIL_HEM(목 아래)으로 바꾼다.
Blender 좌표: (x, -z, y)
"""
import os
import sys
import bpy  # bmesh와 mathutils보다 먼저 불러야 한다
import bmesh
import numpy as np
from scipy.spatial import cKDTree
from mathutils import Vector
from mathutils.bvhtree import BVHTree

B, FACE, WHAT = sys.argv[1:4]
d = np.load(f"{B}/body.npz"); J = np.load(f"{B}/joints.npy")
conv = lambda a: np.stack([a[..., 0], -a[..., 2], a[..., 1]], -1)
v, r, J = conv(d["v_" + FACE].astype(float)), conv(d["rest"].astype(float)), conv(J)
quads, uv, tile = d["quads"], d["uv"].astype(float), d["tile"]
jn = {str(n): J[i] for i, n in enumerate(d["joints"])}
skin = tile == 1001
LONG = os.environ.get("SLEEVES") == "long"    # 셔츠의 소매를 손목까지
FLUTE = float(os.environ.get("FLUTE", 0))     # 가슴받이에 세운 부챗살 골의 깊이(미터). 적으면 허리도 잘록해진다
NECK = float(os.environ.get("NECK", .076))   # 목둘레의 높이(목 관절 기준)
norm = lambda a: a / np.linalg.norm(a)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def obj(name, V, F):
    me = bpy.data.meshes.new(name); me.from_pydata(np.asarray(V).tolist(), [], [list(map(int, f)) for f in F]); me.update()
    o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); return o


def activate(o):
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o


def pattern(name, faces, cuts, offset, levels=1):
    """몸의 일부를 떼어 평면으로 깨끗하게 자르고(휴식 자세 기준) 부풀린다."""
    used = np.unique(faces); inv = np.zeros(len(r), int); inv[used] = np.arange(len(used))
    o = obj(name, r[used], inv[faces]); me = o.data
    at = me.attributes.new("posed", "FLOAT_VECTOR", "POINT"); at.data.foreach_set("vector", v[used].ravel().astype(np.float32))
    ul = me.uv_layers.new(name="uv"); ul.data.foreach_set("uv", uv_of(faces).ravel())
    bm = bmesh.new(); bm.from_mesh(me)
    for co, no, where in cuts:
        geom = [f for f in bm.faces if where(f.calc_center_median())]
        geom += list({e for f in geom for e in f.edges}) + list({w for f in geom for w in f.verts})
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=no, clear_outer=True, dist=1e-4)
    bm.to_mesh(me); bm.free()
    P = np.zeros(len(me.vertices) * 3, np.float32); me.attributes["posed"].data.foreach_get("vector", P); P = P.reshape(-1, 3)
    me.vertices.foreach_set("co", P.ravel()); me.update()
    n = np.zeros(len(P) * 3, np.float32); me.vertices.foreach_get("normal", n); n = n.reshape(-1, 3)
    me.vertices.foreach_set("co", (P + n * (offset(P) if callable(offset) else offset)[..., None] if callable(offset) else P + n * offset).ravel().astype(np.float32)); me.update()
    if levels:
        m = o.modifiers.new("s", "SUBSURF"); m.levels = levels; activate(o); bpy.ops.object.modifier_apply(modifier="s")
    return o


FUV = {}


def uv_of(faces):
    k = {tuple(q): i for i, q in enumerate(quads.tolist())}
    return np.array([uv[k[tuple(f)]] for f in faces.tolist()])


def collider(name, V, F, thick):
    o = obj(name, V, F); m = o.modifiers.new("c", "COLLISION"); o.collision.thickness_outer = thick; o.collision.cloth_friction = 8; o.collision.damping = .5; return o


def boundary(o):
    bm = bmesh.new(); bm.from_mesh(o.data); loops = []; todo = {e for e in bm.edges if e.is_boundary}
    while todo:
        e = todo.pop(); a, b = e.verts; L = [a.index, b.index]; cur = b
        while True:
            nx = [x for x in cur.link_edges if x in todo]
            if not nx:
                break
            todo.discard(nx[0]); cur = nx[0].other_vert(cur)
            if cur.index == L[0]:
                break
            L.append(cur.index)
        loops.append(L)
    bm.free(); return loops


def co(o):
    a = np.zeros(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", a); return a.reshape(-1, 3).astype(float)


def simulate(o, pin, frames, grow=0., mass=.25, bend=.6, tension=12, selfc=False, quality=6, gap=.003):
    g = o.vertex_groups.new(name="pin")
    for i in np.where(pin > 0)[0]:
        g.add([int(i)], float(pin[i]), "REPLACE")
    m = o.modifiers.new("cloth", "CLOTH"); s, c = m.settings, m.collision_settings
    s.quality = quality; s.mass = mass; s.tension_stiffness = s.compression_stiffness = tension; s.shear_stiffness = tension * .4; s.bending_stiffness = bend
    s.tension_damping = s.compression_damping = 8; s.shear_damping = 5; s.bending_damping = .6; s.air_damping = 2
    s.vertex_group_mass = "pin"; s.pin_stiffness = 1; s.shrink_min = -grow
    c.collision_quality = 4; c.distance_min = gap; c.use_self_collision = selfc; c.self_distance_min = .003
    m.point_cache.frame_start = 1; m.point_cache.frame_end = frames; sc.frame_end = frames
    for f in range(1, frames + 1):
        sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); ev = o.evaluated_get(dg); a = np.zeros(len(ev.data.vertices) * 3, np.float32); ev.data.vertices.foreach_get("co", a)
    o.modifiers.remove(m); o.data.vertices.foreach_set("co", a); o.data.update()


def smooth(o, k=.5, it=2):
    m = o.modifiers.new("sm", "SMOOTH"); m.factor = k; m.iterations = it; activate(o); bpy.ops.object.modifier_apply(modifier="sm")


def trim(o, field):
    """field가 0보다 큰 곳을 그 경계선을 따라 매끈하게 잘라 낸다."""
    bm = bmesh.new(); bm.from_mesh(o.data); val = {w: field(w.co) for w in bm.verts}; cut = set()
    for e in [e for e in bm.edges if val[e.verts[0]] * val[e.verts[1]] < 0]:
        a, b = e.verts
        if val[a] * val[b] >= 0: continue   # 앞에서 경계로 옮겨진 점
        t = val[a] / (val[a] - val[b])
        if t < .04 or t > .96: w = a if t < .04 else b   # 모서리에 아주 가까우면 있던 점을 쓴다
        else: _, w = bmesh.utils.edge_split(e, a, t)
        val[w] = 0.; cut.add(w)
    for f in list(bm.faces):
        c = [w for w in f.verts if w in cut]
        if len(c) == 2 and not any(set(e.verts) == set(c) for e in f.edges): bmesh.utils.face_split(f, c[0], c[1])
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if sum(val[w] for w in f.verts) > 0], context="FACES")
    bmesh.ops.delete(bm, geom=[w for w in bm.verts if not w.link_faces], context="VERTS")
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.to_mesh(o.data); bm.free(); o.data.update()


def tuck(nm, t, gap, reach, outward, slip=.008, only=None):
    """겉옷(t)에 눌리는 속옷을 그 밑으로 밀어 넣는다."""
    z = dict(np.load(f"{B}/part_{nm}.npz")); w = z["v"]; c = 0
    for i in range(len(w)):
        x = Vector((w[i, 0], -w[i, 2], w[i, 1]))
        if only and not only(x): continue
        q, n, _, dist = t.find_nearest(x, reach)
        if q is None: continue
        n = n if n.dot(outward(q)) > 0 else -n; h = (x - q).dot(n)
        if h > -gap and (x - q - n * h).length < slip:
            y = q - n * gap; w[i] = (y.x, y.z, -y.y); c += 1
    np.savez(f"{B}/part_{nm}.npz", **z); print(nm, "tucked", c)


def push_out(o, V, F, gap):
    """시뮬레이션이 놓친 점을 몸 밖으로 밀어낸다."""
    t = BVHTree.FromPolygons([Vector(a) for a in V], [tuple(map(int, f)) for f in F]); a = co(o); c = 0
    for i, p in enumerate(a):
        q, n, _, dist = t.find_nearest(Vector(p))
        if q is not None and dist < .05 and (Vector(p) - q).dot(n) < gap:
            a[i] = np.array(q + n * gap); c += 1
    o.data.vertices.foreach_set("co", a.astype(np.float32).ravel()); o.data.update(); print("pushed", c)


def band(o, loop, prof, lean=0.):
    """옷의 가장자리를 따라 단이나 접어 올린 소매를 붙인다. prof: (바깥, 옷 안쪽 방향으로 얼마나) 목록"""
    a = co(o); L = np.array(loop); p = a[L]; k = len(L)
    n = np.zeros((len(a), 3), np.float32); o.data.vertices.foreach_get("normal", n.ravel()) if False else None
    nn = np.array([o.data.vertices[int(i)].normal for i in L])
    nb = {i: [] for i in loop}; S = set(loop)
    for e in o.data.edges:
        x, y = e.vertices
        if x in S and y not in S: nb[x].append(a[y])
        if y in S and x not in S: nb[y].append(a[x])
    inn = np.array([norm(np.mean(nb[i], 0) - a[i]) if nb[i] else np.zeros(3) for i in loop])
    # 단은 팔이나 목의 축을 기준으로 곧게 두른다
    c0 = p.mean(0); ax = norm(np.linalg.svd(p - c0)[2][2]); ax = ax if ax @ inn.mean(0) > 0 else -ax
    nn = p - c0; nn -= np.outer(nn @ ax, ax); inn = np.tile(ax, (k, 1)) - nn * lean
    inn /= np.linalg.norm(inn, axis=1, keepdims=True); nn /= np.linalg.norm(nn, axis=1, keepdims=True)
    rings = np.array([p + nn * x + inn * y for x, y in prof]); m = len(prof)
    F = [[(j * k + i), (j * k + (i + 1) % k), ((j + 1) * k + (i + 1) % k), ((j + 1) * k + i)] for j in range(m - 1) for i in range(k)]
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[p, p[:1]], axis=0), axis=1))]; h = np.r_[0, np.cumsum([np.hypot(prof[j + 1][0] - prof[j][0], prof[j + 1][1] - prof[j][1]) for j in range(m - 1)])]
    U = [[(s[i], h[j]), (s[i + 1], h[j]), (s[i + 1], h[j + 1]), (s[i], h[j + 1])] for j in range(m - 1) for i in range(k)]
    # 바깥이 앞면이 되도록 감긴 방향을 맞춘다
    q = rings.reshape(-1, 3); j = int(np.argmax([x for x, _ in prof])); j = min(j, m - 2); f0 = np.array(F[j * k:(j + 1) * k]); fn = np.cross(q[f0[:, 2]] - q[f0[:, 0]], q[f0[:, 3]] - q[f0[:, 1]])
    if (fn * nn).sum() < 0:
        F = [f[::-1] for f in F]; U = [x[::-1] for x in U]
    return q, np.array(F), np.array(U)


def save(name, chunks, uvscale=1.0):
    """chunks: (정점, 면 목록, 모서리별 UV(미터 단위))"""
    V, F, U, off = [], [], [], 0
    for a, f, u in chunks:
        f = np.asarray([list(x) + [x[-1]] * (4 - len(x)) for x in f]); u = np.asarray([list(map(tuple, x)) + [tuple(x[-1])] * (4 - len(x)) for x in u])
        V.append(np.asarray(a)); F.append(f + off); U.append(u); off += len(a)
    V = np.concatenate(V); V = np.stack([V[:, 0], V[:, 2], -V[:, 1]], -1)
    np.savez(f"{B}/part_{name}.npz", v=V, f=np.concatenate(F), uv=np.concatenate(U) * uvscale); print(name, len(V), "verts", sum(map(len, F)) * 2, "tris")


def chunk(o, metric=True):
    me = o.data; a = co(o); F = [list(p.vertices) for p in me.polygons]; ul = np.zeros(len(me.loops) * 2, np.float32); me.uv_layers[0].data.foreach_get("uv", ul); ul = ul.reshape(-1, 2)
    U = [ul[p.loop_start:p.loop_start + p.loop_total] for p in me.polygons]
    if metric:   # 천의 올이 어디서나 같은 굵기가 되도록 UV를 미터로 바꾼다(UV 조각마다)
        key = np.array([int(u[:, 0].mean() * 2) + 2 * int(u[:, 1].mean() * 2) for u in U])
        for k in np.unique(key):
            i = np.where(key == k)[0]; e3 = np.array([np.linalg.norm(a[F[j][1]] - a[F[j][0]]) for j in i]); e2 = np.array([np.linalg.norm(U[j][1] - U[j][0]) for j in i])
            s = np.median(e3) / np.median(e2)
            for j in i: U[j] = U[j] * s
    return a, F, U


def ribbon(path, side, width, thick=.0025):
    """길을 따라 놓은 얇은 끈"""
    p = np.array(path); t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); n = np.array(side); n -= t * (n * t).sum(1, keepdims=True); n /= np.linalg.norm(n, axis=1, keepdims=True); s = np.cross(t, n)
    w = np.broadcast_to(width, len(p))[:, None] / 2; R = [p + s * w, p + s * w * .9 + n * thick, p - s * w * .9 + n * thick, p - s * w]; k = len(p); V = np.concatenate(R); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    F = [[j * k + i, j * k + i + 1, (j + 1) * k + i + 1, (j + 1) * k + i] for j in range(3) for i in range(k - 1)]; h = [0, .002, float(np.mean(w)) * 2, float(np.mean(w)) * 2 + .002]
    U = [[(L[i], h[j]), (L[i + 1], h[j]), (L[i + 1], h[j + 1]), (L[i], h[j + 1])] for j in range(3) for i in range(k - 1)]
    return V, F, U


def hang(P, UV, pin, t, gap, steps=170, iters=22, grow=.02):
    """격자 천을 천천히 늘어뜨린다(위치 기반 방식). P를 그 자리에서 바꾼다."""
    X0, vel, w = P.copy(), np.zeros_like(P), (pin < .9).astype(float)[..., None]; pull = np.where((pin > 0) & (pin < .9), pin, 0)[..., None] * .5
    links = []
    for di, dj, k in ((0, 1, 1.), (1, 0, 1.), (1, 1, .5), (1, -1, .5), (0, 2, .10), (2, 0, .10), (0, 4, .05), (4, 0, .05)):
        i0, i1 = slice(0, P.shape[0] - di), slice(di, None); j0, j1 = (slice(0, P.shape[1] - dj), slice(dj, None)) if dj >= 0 else (slice(-dj, None), slice(0, dj))
        rest = np.linalg.norm(UV[i1, j1] - UV[i0, j0], axis=-1) * (1 + (grow if dj else 0)); par = ((np.arange(P.shape[0])[i0] // max(di, 1)) % 2)[:, None] if di else ((np.arange(P.shape[1])[j0] // dj) % 2)[None]
        links.append((i0, j0, i1, j1, rest, k, np.broadcast_to(par, rest.shape), di + abs(dj) > 2 and (di == 0 or dj == 0)))
    for step in range(steps):
        old = P.copy(); vel = vel * .965; vel[..., 2] -= 9.8 * .012; P += vel * .012 * w
        for it in range(iters):
            for i0, j0, i1, j1, rest, k, par, bendy in links:
                for c in (0, 1):
                    D = P[i1, j1] - P[i0, j0]; L = np.linalg.norm(D, axis=-1) + 1e-9; e = (L - rest) / L * k * (par == c)
                    if bendy: e = np.where(L < rest, e, 0)
                    wa, wb = w[i0, j0], w[i1, j1]; q = D * e[..., None] / np.maximum(wa + wb, 1e-6); A = P[i0, j0] + q * wa; P[i0, j0] = A; P[i1, j1] = P[i1, j1] - q * wb
        P += (X0 - P) * pull
        for i, j in np.argwhere(pin < .9):
            x = Vector(P[i, j]); q, n, _, dist = t.find_nearest(x, .06)
            if q is None: continue
            s = (x - q).dot(n)
            if s < gap:
                y = np.array(q + n * gap) if s > -.05 and dist < .05 else P[i, j]; tang = old[i, j] - y; tang -= np.array(n) * (tang @ np.array(n)); P[i, j] = y + tang * .35
        vel = (P - old) / .012 * w


def split_loops(o):
    L = boundary(o); a = co(o); return [(l, a[l].mean(0)) for l in L if len(l) > 12]


body_faces = quads[skin]
def body_col(gap=.002): return collider("body", v, body_faces, gap)
def drape(n): z = np.load(f"{B}/part_{n}.npz"); a = z["v"]; return np.stack([a[:, 0], -a[:, 2], a[:, 1]], -1), z["f"]


if WHAT == "shirt":
    c = r[quads].mean(1); nk = jn["neck"]; waist = jn["hips"][2] + .02
    keep = skin & (c[:, 2] > waist - .08) & (c[:, 2] < nk[2] + .10) & (d["g_right_hand"][quads].max(1) < .5) & (d["g_left_hand"][quads].max(1) < .5)
    # 겉가죽만: 입안과 귀는 높이로 이미 빠진다
    cuts = [(Vector(nk + [0, 0, NECK]), Vector((0, -.62, 1)).normalized(), lambda p: abs(p.x) < .20 and p.z > nk[2] - .15),
            (Vector((0, 0, waist + .028)), Vector((0, 0, -1)), lambda p: abs(p.x) < .30)]
    for s in ("left", "right"):
        e, h = jn[s + "_elbow"], jn[s + "_hand"]; ax = norm(h - e); sg = 1 if s == "left" else -1
        cuts.append((Vector(h - ax * .022) if LONG else Vector(e + ax * .075), Vector(ax), lambda p, sg=sg: p.x * sg > .24))
    arm = lambda P: np.clip((np.abs(P[:, 0]) - .17) / .08, 0, 1)
    o = pattern("shirt", quads[keep], cuts, lambda P: .010 + .010 * arm(P) + .006 * np.clip((nk[2] - .12 - P[:, 2]) / .15, 0, 1) - .012 * np.clip((waist + .03 - P[:, 2]) / .04, 0, 1))
    a = co(o); pin = np.zeros(len(a)); loops = split_loops(o); print("loops", [(len(l), c.round(2).tolist()) for l, c in loops], len(a))
    for l, c0 in loops:
        for i in l: pin[i] = 1
    zw = a[:, 2]; wl = min(c0[2] for _, c0 in loops)
    pin = np.maximum(pin, ((zw < waist + .047) & (np.abs(a[:, 0]) < .25)) * 1.0)
    tv, tf = drape("cloth__trousers"); collider("tr", tv, [list(dict.fromkeys(q)) for q in tf.tolist()], .003); body_col(); simulate(o, pin, 32, grow=.075, mass=.18, bend=.45, tension=14); smooth(o, .4, 1); push_out(o, v, body_faces, .0045)
    out = [chunk(o)]
    for l, c0 in split_loops(o):
        if c0[2] < wl + .03:
            continue
        if abs(c0[0]) < .1:   # 목: 낮은 깃
            out.append(band(o, l, [(-.001, .004), (.002, -.002), (.0035, -.014), (.005, -.029), (.0045, -.0325), (.002, -.033), (.000, -.029), (-.002, -.010), (-.003, .004)], lean=-.95))
        elif LONG:            # 손목까지 오는 소매 끝
            out.append(band(o, l, [(-.002, .006), (.000, -.001), (.0025, -.002), (.003, .004), (.0028, .020), (.001, .023)]))
        else:                 # 소매: 두 번 접어 올림
            out.append(band(o, l, [(-.003, .006), (-.001, -.002), (.003, -.005), (.0075, -.003), (.0095, .006), (.010, .022), (.0095, .038), (.007, .044), (.0035, .042), (.002, .030)]))
    save("cloth__shirt", out)

elif WHAT == "trousers":
    c = r[quads].mean(1); waist = jn["hips"][2] + .02; an = jn["left_foot"][2] + .055
    keep = skin & (c[:, 2] < waist + .10) & (c[:, 2] > an - .06) & (np.abs(c[:, 0]) < .34)
    armhand = (d["g_right_hand"] + d["g_left_hand"] + d["g_right_forearm"] + d["g_left_forearm"])[quads].max(1) > .5; keep &= ~armhand
    cuts = [(Vector((0, 0, waist + .045)), Vector((0, 0, 1)), lambda p: True), (Vector((0, 0, an)), Vector((0, 0, -1)), lambda p: True)]
    o = pattern("trousers", quads[keep], cuts, lambda P: .012 + .014 * np.clip((waist - .1 - P[:, 2]) / .3, 0, 1))
    a = co(o); pin = np.zeros(len(a)); loops = split_loops(o); print("loops", [(len(l), c0.round(2).tolist()) for l, c0 in loops], len(a))
    for l, _ in loops:
        for i in l: pin[i] = 1
    body_col(); simulate(o, pin, 34, grow=.10, mass=.35, bend=1.2, tension=16); smooth(o, .4, 1); push_out(o, v, body_faces, .004)
    save("cloth__trousers", [chunk(o)])

elif WHAT == "vest":   # 앞을 단추로 여민 소매 없는 모직 조끼
    c = r[quads].mean(1); nk = jn["neck"]; hem = jn["hips"][2] - .045; ax = jn["left_arm"][0] + .004
    armhand = (d["g_right_hand"] + d["g_left_hand"] + d["g_right_forearm"] + d["g_left_forearm"])[quads].max(1) > .5
    keep = skin & ~armhand & (c[:, 2] > hem - .06) & (c[:, 2] < nk[2] + .08) & (np.abs(c[:, 0]) < ax + .05)
    vee = nk[2] - .165   # 가슴의 V자 끝
    cuts = [(Vector((0, 0, hem)), Vector((0, 0, -1)), lambda p: True)] + [(Vector((sg * ax, 0, 0)), Vector((sg, 0, 0)), lambda p: True) for sg in (1, -1)]

    def opening(p):   # 앞은 V자로 깊고 뒤는 목덜미까지만 파인 목둘레
        k = np.clip((p.y - nk[1] + .055) / .09, 0, 1); k = k * k * (3 - 2 * k); z0 = vee + (nk[2] + .002 - vee) * k
        return .080 * np.clip((p.z - z0) / (nk[2] + .035 - z0), 0, 1) ** (1 - .45 * k) - abs(p.x) if p.z > z0 else -1e-3 - abs(p.x)
    o = pattern("vest", quads[keep], cuts, lambda P: .019 + .006 * np.clip((jn["hips"][2] + .10 - P[:, 2]) / .1, 0, 1)); back = cKDTree(v)

    def at_rest(x):
        i = back.query(np.array(x))[1]; return Vector(r[i] - v[i] + np.array(x))
    trim(o, lambda x: opening(at_rest(x)))
    a = co(o); pin = np.zeros(len(a)); pin[(a[:, 2] > nk[2] - .06)] = .6; sv, sf = drape("cloth__shirt"); tv, tf = drape("cloth__trousers")
    V = np.concatenate([sv, tv]); F = [q for q in (list(dict.fromkeys(q)) for q in np.concatenate([sf, tf + len(sv)]).tolist()) if len(q) > 2]
    # 안에 받쳐 입은 셔츠의 잔주름은 두꺼운 모직에 비치지 않는다
    smooth(o, .5, 14); push_out(o, V, F, .004); collider("under", V, F, .003); simulate(o, pin, 26, grow=.01, mass=.5, bend=5.0, tension=22); smooth(o, .6, 26)
    A = co(o); t = BVHTree.FromPolygons([Vector(x) for x in A], [tuple(p.vertices) for p in o.data.polygons]); mid = np.array([0, jn["hips"][1], 0])
    for nm in ("cloth__shirt", "cloth__trousers"): tuck(nm, t, .0045, .035, lambda q: q - Vector((0, mid[1], min(q.z, nk[2] - .15))))   # 어깨 위에서는 위쪽이 바깥이다
    tuck("cloth__shirt", t, .0045, .075, lambda q: q - Vector((0, mid[1], min(q.z, nk[2] - .15))), .003, lambda x: x.z > nk[2] - .13 and abs(x.x) < ax - .012)   # 어깨에서 높이 부푼 셔츠는 조끼 위로 비어져 나온다
    m = o.modifiers.new("t", "SOLIDIFY"); m.thickness = .0035; m.offset = -1; m.use_rim_only = True; activate(o); bpy.ops.object.modifier_apply(modifier="t"); out = [chunk(o)]
    # 앞섶과 단추
    front = lambda x, z: t.ray_cast(Vector((x, -.6, z)), Vector((0, 1, 0)), .8)
    zs = np.linspace(vee - .004, hem + .002, 70); q, n = [], []
    for z in zs:
        h = front(.012, z)
        if h[0] is not None: q.append(np.array(h[0])); n.append(np.array([0, -1., 0]))
    q = np.array(q); q[:, 1] -= .0012; out.append(ribbon(q, n, .030, .0022)); save("cloth__vest", out)
    B_ = []
    for z in np.linspace(vee - .028, hem + .055, 7):   # 뿔 단추
        h = front(.010, z)
        if h[0] is None:   # 천이 벌어진 자리
            continue
        k = 14; ang = np.arange(k) * 2 * np.pi / k; cen = np.array(h[0]) + [0, -.0032, 0]; R = [(.0, -.0026), (.0045, -.0022), (.0072, -.0034), (.0085, -.0016), (.0080, .0012)]
        P = np.concatenate([cen + np.stack([np.cos(ang) * a_, 0 * ang + y_, np.sin(ang) * a_], -1) for a_, y_ in R]); FB = [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for j in range(len(R) - 1) for i in range(k)]
        f0 = np.array(FB[k:2 * k]); fn = np.cross(P[f0[:, 2]] - P[f0[:, 0]], P[f0[:, 3]] - P[f0[:, 1]])
        if fn[:, 1].sum() > 0: FB = [f[::-1] for f in FB]
        B_.append((P, FB, [[tuple(P[i][[0, 2]]) for i in f] for f in FB]))
    save("leather__buttons", B_)

elif WHAT == "apron":
    sv, sf = drape("cloth__shirt"); tv, tf = drape("cloth__trousers"); VEST = os.path.exists(f"{B}/part_cloth__vest.npz")
    if VEST:
        gv, gf = drape("cloth__vest"); sf = np.concatenate([sf, gf + len(sv)]); sv = np.concatenate([sv, gv])
    V = np.concatenate([v, sv, tv]); F = [list(dict.fromkeys(q)) for q in np.concatenate([body_faces[(d['g_right_hand'] + d['g_left_hand'] + d['g_right_forearm'] + d['g_left_forearm'])[body_faces].max(1) < .5], sf + len(v), tf + len(v) + len(sv)]).tolist()]
    F = [f for f in F if len(f) > 2]; far = (np.abs(V[:, 0]) > .235) & (V[:, 2] > .75)   # 팔은 앞치마가 닿지 않는다
    F = [f for f in F if not far[f].any()]; t = BVHTree.FromPolygons([Vector(a) for a in V], F)
    top, wz, hem = jn["neck"][2] - .135, jn["hips"][2] + .085, .47
    if VEST: wz = jn["hips"][2] + .065; top, hem = wz, .40   # 가슴받이 없이 허리에서 내려온다
    yc = jn["hips"][1] - .01
    nz, nx = 96, 72; zs = np.linspace(top, hem, nz); th = np.linspace(-1.75, 1.75, 121); rad = np.zeros((nz, len(th)))
    for i, z in enumerate(zs):
        for j, a in enumerate(th):
            D = Vector((np.sin(a), -np.cos(a), 0)); h = t.ray_cast(Vector((0, yc, z)) + D * .6, -D, .6); rad[i, j] = (.6 - h[3]) if h[0] is not None else 0
    from scipy.ndimage import gaussian_filter
    rad = np.maximum(rad, .10)
    for i in range(1, nz): rad[i] = np.maximum(rad[i], rad[i - 1] - (.0012 if zs[i] < wz else .002))   # 배에서 곧게 떨어진다
    rad = gaussian_filter(rad, (1.2, 3)) + .015
    ring = np.stack([rad * np.sin(th), yc - rad * np.cos(th)], -1); arc = np.concatenate([np.zeros((nz, 1)), np.cumsum(np.linalg.norm(np.diff(ring, axis=1), axis=-1), 1)], 1); arc -= arc[:, [60]]
    half = np.interp(zs, [hem, wz], [.36, .33]) if VEST else np.interp(zs, [hem, wz - .02, wz + .05, top], [.335, .315, .215, .128]); P = np.zeros((nz, nx, 3)); UV = np.zeros((nz, nx, 2))
    for i in range(nz):
        s = np.linspace(-half[i], half[i], nx); P[i, :, 0], P[i, :, 1], P[i, :, 2] = np.interp(s, arc[i], ring[i, :, 0]), np.interp(s, arc[i], ring[i, :, 1]), zs[i]; UV[i] = np.stack([s, np.full(nx, zs[i])], -1)
    idx = np.arange(nz * nx).reshape(nz, nx); FF = np.stack([idx[:-1, :-1], idx[1:, :-1], idx[1:, 1:], idx[:-1, 1:]], -1).reshape(-1, 4)
    o = obj("apron", P.reshape(-1, 3), FF); ul = o.data.uv_layers.new(name="uv"); ul.data.foreach_set("uv", UV.reshape(-1, 2)[FF].ravel())
    pin = np.zeros((nz, nx)); pin[0, :5] = pin[0, -5:] = 1; w0 = int(np.argmin(abs(zs - wz))); pin[w0 - 1:w0 + 2, :3] = pin[w0 - 1:w0 + 2, -3:] = 1; pin[w0] = np.maximum(pin[w0], .25); pin[:2] = np.maximum(pin[:2], .85)
    if VEST: pin[:2] = 1
    UV[..., 0] *= np.interp(zs, [hem, wz - .10, wz], [1.04, 1.02, 1.0] if VEST else [1.13, 1.09, 1.0])[:, None]   # 허리 아래는 천이 넉넉해 주름이 진다
    rg = np.random.default_rng(2); P[w0:, :, 1] -= (.006 * np.sin(np.linspace(0, 1, nx)[None] * 52 + 1.3 * np.sin(np.linspace(0, 9, nx))[None]) + .003) * np.linspace(0, 1, nz - w0)[:, None]
    if VEST:   # 허리 앞치마는 천이 곧게 떨어진다. 허리에서 잡힌 주름이 아래로 갈수록 깊어진다
        ph = np.cumsum(rg.uniform(.4, 1.6, nx)); ph = ph / ph[-1] * 2 * np.pi * 7; fall = np.clip((wz - .015 - zs) / (wz - hem), 0, 1)[:, None] ** .7
        wave = (.5 + .5 * np.sin(ph[None] + .6 * np.sin(zs * 7)[:, None])) ** 1.8 * (.7 + .3 * np.sin(ph * .37 + 1))[None]; D = P - np.array([0, yc, 0]); D[..., 2] = 0
        P += D / np.linalg.norm(D, axis=-1, keepdims=True) * (.036 * fall * wave)[..., None]
    else: hang(P, UV, pin, t, .0085)
    o.data.vertices.foreach_set("co", P.astype(np.float32).ravel()); o.data.update()
    m = o.modifiers.new("t", "SOLIDIFY"); m.thickness = .0022; m.offset = 1; activate(o); bpy.ops.object.modifier_apply(modifier="t")
    A = co(o)[:nz * nx].reshape(nz, nx, 3); out = [chunk(o, False)]; t0 = t2 = BVHTree.FromPolygons([Vector(a) for a in V], F)

    def hug(pts, gap):
        q, n = [], []
        for x in pts:
            c, no, _, _ = t2.find_nearest(Vector(x)); q.append(np.array(c) + np.array(no) * gap); n.append(np.array(no))
        q, n = np.array(q), np.array(n)
        for _ in range(6):
            q[1:-1] = (q[:-2] + q[2:] + 2 * q[1:-1]) / 4; n[1:-1] = (n[:-2] + n[2:] + 2 * n[1:-1]) / 4
        return q, n
    nk = jn["neck"]; path = []
    for sg, c0 in () if VEST else ((-1, A[0, 2]), (1, A[0, -3])):   # 어깨끈: 어깨를 넘어 등에서 엇갈려 허리끈으로 간다
        K = np.array([c0 + [0, -.002, -.012], c0 + [0, .012, .05], nk + [sg * .125, -.03, .06], nk + [sg * .125, .03, .06], [sg * .075, .16, nk[2] - .06], [0, .17, nk[2] - .19], [-sg * .10, .17, wz]])
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(K, axis=0), axis=1))]; x = np.linspace(0, L[-1], 90); q, n = hug(np.stack([np.interp(x, L, K[:, i]) for i in range(3)], -1), .0100); q[0] = K[0]; out.append(ribbon(q, n, .022)); path.append(q)
    t3 = BVHTree.FromPolygons([Vector(x) for x in np.concatenate([V, A.reshape(-1, 3)])], F + [[int(i) + len(V) for i in q] for q in FF])
    t2 = t3; a = np.linspace(-np.pi, np.pi, 90); g = np.stack([.24 * np.sin(a), yc - .24 * np.cos(a), wz + .004 * np.cos(a)], -1); D = np.stack([-np.sin(a), np.cos(a), 0 * a], -1); q = []
    for x, y in zip(g, D):
        h = t3.ray_cast(Vector(x) + Vector(-y * .1), Vector(y), .5); q.append(np.array(h[0]) - y * .0015 if h[0] is not None else x)
    q = np.array(q); cen = np.array([0, yc, 0]); rr = np.linalg.norm((q - cen)[:, :2], axis=1)
    for _ in range(3): rr = np.maximum(rr, (np.roll(rr, 1) + np.roll(rr, -1)) / 2)     # 팽팽한 끈은 파인 곳을 건너뛴다
    q[:, :2] = cen[:2] - D[:, :2] * rr[:, None]; out.append(ribbon(q, -D, .026))
    # 앞치마에 눌리는 셔츠와 바지는 그만큼 안으로 들어간다
    at = BVHTree.FromPolygons([Vector(x) for x in P.reshape(-1, 3)], [tuple(map(int, q)) for q in FF])
    for nm in ("cloth__shirt", "cloth__trousers") + (("cloth__vest", "leather__buttons") if VEST else ()):
        tuck(nm, at, .007, .03, lambda q: q - Vector((0, yc, q.z)))
    if path:   # 어깨끈 밑의 셔츠도 눌린다
        z = dict(np.load(f"{B}/part_cloth__shirt.npz")); w = z["v"]; W2 = np.stack([w[:, 0], -w[:, 2], w[:, 1]], -1); far, _ = cKDTree(np.concatenate(path)).query(W2)
        for j in np.where(far < .022)[0]:
            q, n, _, _ = t0.find_nearest(Vector(W2[j])); y = np.array(q) - np.array(n) * .004 * min(1, (.022 - far[j]) / .006); w[j] = (y[0], y[2], -y[1])
        np.savez(f"{B}/part_cloth__shirt.npz", **z)
    save("cloth__apron", out[:1]); save("leather__straps", out[1:])

elif WHAT == "cap":
    hs = (d["g_head"] > .5) & (d["g_skin_exterior"] > .5) if "g_skin_exterior" in d else d["g_head"] > .5
    H = v[hs]; ztop = H[:, 2].max(); up = norm(np.array([0, .30, 1.])); fw = norm(np.array([0, -1., .30])); sd = np.array([1., 0, 0])
    ear = v[d["g_ears"] > .5]; c = np.array([0, H[H[:, 2] > ztop - .10][:, 1].mean(), ztop - .083]); q = H - c
    ht = bvh = BVHTree.FromPolygons([Vector(a) for a in v], [tuple(map(int, f)) for f in body_faces])
    k = 144; a = np.linspace(0, 2 * np.pi, k, endpoint=False); D = np.outer(np.sin(a), sd) + np.outer(np.cos(a), fw)

    def ringat(h, gap):
        o = []
        for x in D:
            e = Vector(c + up * h); z = ht.ray_cast(e + Vector(x) * .25, -Vector(x), .25); o.append((.25 - z[3]) if z[0] is not None else .02)
        o = np.array(o)
        for _ in range(10): o = (np.roll(o, 1) + np.roll(o, -1) + 2 * o) / 4
        return o + gap
    b0, b1 = ringat(0, .0045), ringat(.036, .0055); rings = []; heights = [(.0, b0 - .003), (.0, b0), (.017, (b0 + b1) / 2 + .001), (.036, b1), (.038, b1 - .002)]
    for h, R in heights: rings.append(c + up * h + D * R[:, None])
    V0 = np.concatenate(rings); m = len(heights); F0 = [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for j in range(m - 1) for i in range(k)]
    sl = np.linspace(0, .62, k + 1); U0 = [[(sl[i], j * .012), (sl[i + 1], j * .012), (sl[i + 1], (j + 1) * .012), (sl[i], (j + 1) * .012)] for j in range(m - 1) for i in range(k)]
    # 부푼 윗부분: 넉넉한 천을 띠에 모아 주름지게 한다
    prof = [(.029, 1.03), (.041, 1.07), (.050, 1.12), (.061, 1.17), (.074, 1.17), (.086, 1.09), (.095, .95), (.102, .77), (.106, .57), (.108, .36), (.109, .16)]
    pr = np.array(prof); s = np.linspace(0, len(pr) - 1, 34); hh, rr = np.interp(s, range(len(pr)), pr[:, 0]), np.interp(s, range(len(pr)), pr[:, 1]); rng = np.random.default_rng(6)
    wav = sum(rng.uniform(.3, 1) * np.sin(a * f + rng.uniform(0, 6)) for f in (17, 23, 29, 37)) / 3
    big = sum(rng.uniform(.4, 1) * np.sin(a * f + rng.uniform(0, 6)) for f in (3, 5, 7, 9)) / 3; back = np.clip(-np.cos(a), 0, 1) ** 1.5
    fold = np.sign(wav) * np.abs(wav) ** .7
    P = np.concatenate([c + up * (h - back * .020 * np.sin(np.pi * min(1, j / 22)) + big * .008 * np.sin(np.pi * j / 33))[:, None] + D * (b1 * x * (1 + .030 * fold * min(1, j / 3) * max(0, 1 - j / 30) + .040 * big * np.sin(np.pi * j / 33) + .06 * back * np.sin(np.pi * min(1, j / 24))))[:, None] for j, (h, x) in enumerate(zip(hh, rr))]); n = len(hh)
    P = np.r_[P, [c + up * .1092]]; F = [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for j in range(n - 1) for i in range(k)] + [[(n - 1) * k + i, (n - 1) * k + (i + 1) % k, n * k] for i in range(k)]
    o = obj("cap", P, F); ul = o.data.uv_layers.new(name="uv"); q = P - c; UV = np.stack([q @ sd, q @ fw], -1); rad = np.linalg.norm(UV, axis=1, keepdims=True); UV = UV / (rad + 1e-9) * (np.r_[np.repeat(np.cumsum(np.r_[0, np.hypot(np.diff(hh), np.diff(rr) * .09)]), k), 0][:, None] * -1 + .17)
    ul.data.foreach_set("uv", np.concatenate([UV[f].ravel() for f in F]))
    save("cloth__cap", [(V0, F0, U0), chunk(o, False)])

elif WHAT == "hat":   # 챙이 있는 모자. 펠트는 정수리가 앞뒤로 눌리고, 밀짚은 둥글다
    straw = os.environ.get("HAT") == "straw"; H = v[d["g_head"] > .5]; ztop = H[:, 2].max(); up = norm(np.array([0, .16, 1.])); fw = norm(np.array([0, -1., .16])); sd = np.array([1., 0, 0]); c = np.array([0, H[H[:, 2] > ztop - .10][:, 1].mean(), ztop - .078])
    ht = BVHTree.FromPolygons([Vector(a) for a in v], [tuple(map(int, f)) for f in body_faces]); k = 112; a = np.linspace(0, 2 * np.pi, k, endpoint=False); D = np.outer(np.sin(a), sd) + np.outer(np.cos(a), fw)

    def head_ring(h):
        o = []
        for x in D:
            z = ht.ray_cast(Vector(c + up * h + x * .25), -Vector(x), .25); o.append((.25 - z[3]) if z[0] is not None else .02)
        o = np.array(o)
        for _ in range(10): o = (np.roll(o, 1) + np.roll(o, -1) + 2 * o) / 4
        return o
    felt = os.environ.get("HAT") == "felt"      # 둥글게 눌러쓴 옛날 펠트 모자. 뒤쪽 챙은 위로 접혀 있다
    b0 = head_ring(0) + .010; rg = np.random.default_rng(4); bend = .010 * np.cos(2 * a + .3) + .006 * np.sin(3 * a + 1) + .004 * np.sin(5 * a); brim = .078 if straw else .040 if felt else .060
    if felt: bend = .004 * np.sin(3 * a + 1) + .003 * np.sin(5 * a + 2) + .006 + .046 * np.clip(-np.cos(a) * .9 + .35, 0, 1) - .016 * np.clip(np.cos(a), 0, 1)
    crown = [(0, 1.0), (.030, 1.0), (.058, .965), (.080, .87), (.092, .70), (.097, .45), (.098, .15)] if straw else [(0, 1.0), (.022, 1.04), (.046, 1.03), (.068, .96), (.086, .82), (.098, .60), (.104, .34), (.106, .10), (.1062, .004)] if felt else [(0, 1.0), (.030, .985), (.062, .94), (.088, .86), (.104, .72), (.106, .50), (.100, .28), (.096, .08)]
    t = np.linspace(0, len(crown) - 1, 26); hh, rr = np.interp(t, range(len(crown)), [x for x, _ in crown]), np.interp(t, range(len(crown)), [x for _, x in crown])
    rings = []
    for s_ in (1., .985, .8, .6, .4, .2, .05): rings.append(c + D * (b0 + brim * s_)[:, None] + up * ((bend - .012 + .010 * np.cos(a * 2)) * s_ ** 1.5 + (.0 if s_ < 1 else -.0015))[:, None])   # 챙의 윗면
    for h, x in zip(hh, rr):
        dent = 0 if straw else (.004 * np.sin(a + .8) + .0025 * np.sin(3 * a)) * np.clip((h - .03) / .05, 0, 1) * min(1, x * 1.6) if felt else .020 * np.clip(1 - np.abs(np.sin(a)) * b0 * x / .030, 0, 1) * np.clip((h - .085) / .015, 0, 1)
        rings.append(c + D * (b0 * x * (1 + .012 * np.sin(3 * a + h * 40)))[:, None] + up * (h - dent)[:, None] if not np.isscalar(dent) else c + D * (b0 * x)[:, None] + up * h)
    top = np.concatenate(rings); m = len(rings); under = np.concatenate([rings[i] - up * .0035 for i in range(0, 7)] + [c + D * (b0 - .004)[:, None] + up * .012]); n = 8
    dist = np.r_[0, np.cumsum([np.linalg.norm(rings[i + 1] - rings[i], axis=1).mean() for i in range(m - 1)])]
    F0 = [[j * k + i, (j + 1) * k + i, (j + 1) * k + (i + 1) % k, j * k + (i + 1) % k] for j in range(m - 1) for i in range(k)]; F1 = [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for j in range(n - 1) for i in range(k)]
    U = lambda rows, off: [[(i * .0062, off[j]), (i * .0062, off[j + 1]), (i * .0062 + .0062, off[j + 1]), (i * .0062 + .0062, off[j])] for j in range(rows - 1) for i in range(k)]; U1 = [[u[0], u[3], u[2], u[1]] for u in U(n, np.arange(n) * .012)]
    fn = np.cross(top[F0[3 * k][2]] - top[F0[3 * k][0]], top[F0[3 * k][3]] - top[F0[3 * k][1]])
    if fn @ up < 0: F0 = [f[::-1] for f in F0]; F1 = [f[::-1] for f in F1]
    save("cloth__hat", [(top, F0, U(m, dist)), (under, F1, U1)])
    q = c + D * (b0 + .0022)[:, None] + up * .017; q = np.r_[q, q[:1]]; save("leather__hatband", [ribbon(q, np.r_[D, D[:1]], .018, .002)])

elif WHAT == "cuirass":   # 망치로 두드려 편 가슴받이와 등판. 허리는 가죽띠로 조인다
    from scipy.ndimage import gaussian_filter
    sv, sf = drape("cloth__shirt"); tv, tf = drape("cloth__trousers"); nk = jn["neck"]; V = np.concatenate([sv, tv]); arm_x = jn["left_arm"][0]
    F = [q for q in (list(dict.fromkeys(q)) for q in np.concatenate([sf, tf + len(sv)]).tolist()) if len(q) > 2]
    far = np.abs(V[:, 0]) > arm_x + .012; t = BVHTree.FromPolygons([Vector(a) for a in V], [f for f in F if not far[f].any()])
    wz, top, hem = jn["hips"][2] + .075, nk[2] - .035, jn["hips"][2] - .055; yc = jn["hips"][1] + .005
    nz, nt = 64, 144; zs = np.linspace(top, hem, nz); th = np.linspace(-np.pi, np.pi, nt, endpoint=False); rad = np.zeros((nz, nt))
    for i, z in enumerate(zs):
        for j, a in enumerate(th):
            D = Vector((np.sin(a), -np.cos(a), 0)); h = t.ray_cast(Vector((0, yc, z)) + D * .6, -D, .6); rad[i, j] = (.6 - h[3]) if h[0] is not None else 0
    rad = np.maximum(rad, .085); soft = gaussian_filter(rad, (3.5, 4), mode=("nearest", "wrap")); rad = gaussian_filter(np.maximum(rad, soft), (5, 6), mode=("nearest", "wrap")) + .004   # 셔츠의 주름이 쇠판에 배어 나오지 않게 고르게 편다
    front = np.clip(np.cos(th), 0, 1); up = np.clip((zs - wz) / (top - wz), 0, 1)[:, None]
    rad = rad + .013 + .016 * front[None] ** 2 * np.clip(np.sin(np.pi * np.clip(up * 1.05, 0, 1)), 0, 1) ** .8   # 가운데가 불룩해 칼끝이 미끄러진다
    rad += .005 * np.exp(-(th / .07) ** 2)[None] * np.clip(up * 6, 0, 1) * np.clip((1 - up) * 6, 0, 1)      # 가슴 한가운데의 능선
    low = np.clip((wz - zs) / (wz - hem), 0, 1)[:, None]; rad += .026 * low ** 1.2 + .004 * (np.floor(low * 2.999) % 2) * (low > 0)      # 허리 아래로 벌어지는 두 단
    if FLUTE:
        k = np.clip((zs - wz) / (top - wz), 0, 1)[:, None]; rad += .013 * np.sin(np.pi * np.clip(k * .9 + .08, 0, 1)) - .022 * np.exp(-((zs[:, None] - wz - .015) / .070) ** 2) + .020 * np.clip((wz - zs) / (wz - hem), 0, 1)[:, None]
        fan = th / (.42 + .58 * k[:, 0][:, None]); rad += FLUTE * (np.abs(np.sin(fan * 4.6)) ** .6 - .7) * np.clip(1.25 - np.abs(fan) / .95, 0, 1) * np.clip(k * 5, 0, 1) * np.clip((.80 - k) * 7, 0, 1)
    P = np.stack([rad * np.sin(th), yc - rad * np.cos(th), np.repeat(zs[:, None], nt, 1)], -1); idx = np.arange(nz * nt).reshape(nz, nt); nx_ = np.roll(idx, -1, 1)
    FF = np.stack([idx[:-1], idx[1:], nx_[1:], nx_[:-1]], -1).reshape(-1, 4); arc = np.linspace(0, .95, nt + 1); UV = np.stack([np.stack([np.broadcast_to(arc[:-1], (nz - 1, nt)), np.repeat(zs[:-1, None], nt, 1)], -1), np.stack([np.broadcast_to(arc[:-1], (nz - 1, nt)), np.repeat(zs[1:, None], nt, 1)], -1),
        np.stack([np.broadcast_to(arc[1:], (nz - 1, nt)), np.repeat(zs[1:, None], nt, 1)], -1), np.stack([np.broadcast_to(arc[1:], (nz - 1, nt)), np.repeat(zs[:-1, None], nt, 1)], -1)], 2).reshape(-1, 4, 2)
    o = obj("cuirass", P.reshape(-1, 3), FF); o.data.uv_layers.new(name="uv").data.foreach_set("uv", UV.ravel())
    pit = nk[2] - .185   # 겨드랑이
    trim(o, lambda x: abs(x.x) - (arm_x - .012 + .10 * float(np.clip((pit + .03 - x.z) / .05, 0, 1)) ** 1.5))
    m = o.modifiers.new("t", "SOLIDIFY"); m.thickness = .003; m.offset = -1; activate(o); bpy.ops.object.modifier_apply(modifier="t")
    save("steel__cuirass", [chunk(o, False)])
    A = BVHTree.FromPolygons([Vector(x) for x in P.reshape(-1, 3)], [tuple(map(int, q)) for q in FF])
    for nm in ("cloth__shirt", "cloth__trousers"): tuck(nm, A, .006, .04, lambda q: q - Vector((0, yc, q.z)))
    i = int(np.argmin(abs(zs - wz))); q = np.r_[P[i], P[i][:1]]; n = np.r_[P[i] - [0, yc, zs[i]], P[i][:1] - [0, yc, zs[i]]]; n /= np.linalg.norm(n, axis=1, keepdims=True); out = [ribbon(q + n * .002, n, .042, .0035)]
    k0 = nt // 2; c = P[i, k0] + [0, -.0062, 0]; w, h_, b = .034, .031, .0045   # 앞의 네모난 쇠고리
    ring = [np.array([[sx * w, 0, sz * h_], [sx * (w - b), 0, sz * (h_ - b)]]) for sx, sz in ((1, 1), (1, -1), (-1, -1), (-1, 1))]; Q = np.concatenate([np.stack([a * 1.0 + c, a + c - [0, .004, 0]]).reshape(-1, 3) for a in ring]); FB = []
    for a in range(4):
        x, y = a * 4, (a + 1) % 4 * 4; FB += [[x + 3, y + 3, y + 2, x + 2], [x + 2, y + 2, y, x], [y + 1, y + 3, x + 3, x + 1]]
    save("leather__belt", out); save("steel__buckle", [(Q, FB, [[tuple(Q[i][[0, 2]]) for i in f] for f in FB])])

elif WHAT == "mail":   # 목과 어깨를 덮는 사슬. 가슴받이 위에 걸친다
    c = r[quads].mean(1); nk = jn["neck"]; keep = skin & (c[:, 2] > nk[2] - .26) & (c[:, 2] < nk[2] + .13) & (np.abs(c[:, 0]) < jn["left_arm"][0] + .13)
    reach = lambda p: nk[2] - .118 - .022 * np.clip(abs(p.x) / .16, 0, 1)
    cuts = [(Vector(nk + [0, 0, .080]), Vector((0, -.55, 1)).normalized(), lambda p: abs(p.x) < .16 and p.z > nk[2] - .10)] + [(Vector((sg * (jn["left_arm"][0] + .085), 0, 0)), Vector((sg, 0, -.25)).normalized(), lambda p: True) for sg in (1, -1)]
    o = pattern("mail", quads[keep], cuts, .020); back = cKDTree(v); trim(o, lambda x: reach(x) - .045 - x.z)
    sv, sf = drape("cloth__shirt"); cv, cf = drape("steel__cuirass"); V = np.concatenate([sv, cv]); F = [q for q in (list(dict.fromkeys(q)) for q in np.concatenate([sf, cf + len(sv)]).tolist()) if len(q) > 2]
    side = lambda f: np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]]) @ (V[list(f)].mean(0) - [0, nk[1], V[f[0]][2]]) > 0; F = [f for f in F if f[0] < len(sv) or side(f)]   # 쇠판의 안쪽 면에 걸리면 사슬이 거꾸로 밀려 들어간다
    for k_ in range(5): smooth(o, .6, 14 - 2 * k_); push_out(o, V, F, .014)
    smooth(o, .5, 5); trim(o, lambda x: reach(x) - x.z)   # 넉넉히 늘어뜨린 다음 끝을 가지런히 자른다
    A = BVHTree.FromPolygons([Vector(x) for x in co(o)], [tuple(p.vertices) for p in o.data.polygons])
    rims = [l for l, _ in split_loops(o)]
    # 원뿔처럼 등 뒤를 갈라 편다. 고리의 크기가 어디서나 비슷해야 사슬로 보인다
    from scipy.sparse import coo_matrix, diags
    from scipy.sparse.csgraph import dijkstra
    M = co(o); E = np.array([e.vertices for e in o.data.edges]); L3 = np.linalg.norm(M[E[:, 0]] - M[E[:, 1]], axis=1); G = coo_matrix((np.r_[L3, L3], (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), (len(M), len(M))).tocsr()
    neck = max((l for l in rims if abs(M[l].mean(0)[0]) < .06), key=lambda l: M[l][:, 2].mean()); slant = dijkstra(G, indices=neck, min_only=True) * .93; N_ = diags(1 / np.asarray((G > 0).sum(1)).ravel()) @ (G > 0).astype(float)
    for _ in range(30): slant = .5 * slant + .5 * (N_ @ slant)
    slant += .105; turn = np.arctan2(M[:, 0], nk[1] - M[:, 1]); U_ = []
    for f in o.data.polygons:
        g = turn[list(f.vertices)]; g = g[0] + (g - g[0] + np.pi) % (2 * np.pi) - np.pi; r_ = slant[list(f.vertices)]; U_.append(np.stack([r_ * np.sin(.70 * g), r_ * np.cos(.70 * g)], -1))
    o.data.uv_layers[0].data.foreach_set("uv", np.concatenate(U_).astype(np.float32).ravel()); q = np.array([np.linalg.norm(u[1] - u[0]) / np.linalg.norm(M[f.vertices[1]] - M[f.vertices[0]]) for u, f in zip(U_, o.data.polygons)]); print("mail stretch", np.percentile(q, (5, 50, 95)).round(2))
    m = o.modifiers.new("t", "SOLIDIFY"); m.thickness = .004; m.offset = -1; m.use_rim_only = True; activate(o); bpy.ops.object.modifier_apply(modifier="t"); save("steel__mail", [chunk(o, False)])
    M = co(o); rim = cKDTree(np.concatenate([M[l] for l in rims]))
    for nm in ("cloth__shirt", "steel__cuirass"):   # 사슬에 덮인 천과 쇠는 들어낸다. 목둘레의 깃과 소매는 남긴다
        z = dict(np.load(f"{B}/part_{nm}.npz")); w = np.stack([z["v"][:, 0], -z["v"][:, 2], z["v"][:, 1]], -1); near, at = cKDTree(M).query(w); off = rim.query(M[at])[0]
        gone = (near < .095) & (off > (.022 if nm == "cloth__shirt" else .050)) & (w[:, 2] < nk[2] + .045); fk = ~gone[z["f"]].all(1); z["f"], z["uv"] = z["f"][fk], z["uv"][fk]; np.savez(f"{B}/part_{nm}.npz", **z); print(nm, "covered", (~fk).sum())
        tuck(nm, A, .009, .03, lambda q: q - Vector((0, nk[1], min(q.z, nk[2] - .15)))) if nm != "cloth__shirt" else None

elif WHAT == "helm":   # 챙이 비스듬히 내려온 투구
    H = v[d["g_head"] > .5]; ztop = H[:, 2].max(); tip = float(os.environ.get("TIP", .10)); up = norm(np.array([0, tip, 1.])); fw = norm(np.array([0, -1., tip])); sd = np.array([1., 0, 0]); c = np.array([0, H[H[:, 2] > ztop - .10][:, 1].mean(), ztop - .080])
    ht = BVHTree.FromPolygons([Vector(a) for a in v], [tuple(map(int, f)) for f in body_faces]); k = 128; a = np.linspace(0, 2 * np.pi, k, endpoint=False); D = np.outer(np.sin(a), sd) + np.outer(np.cos(a), fw); b0 = []
    for x in D:
        z = ht.ray_cast(Vector(c + x * .25), -Vector(x), .25); b0.append((.25 - z[3]) if z[0] is not None else .08)
    b0 = np.array(b0)
    for _ in range(14): b0 = (np.roll(b0, 1) + np.roll(b0, -1) + 2 * b0) / 4
    b0 = b0 + .014; brim = lambda s: c + D * (b0 + .062 * s)[:, None] - up * (.034 * s ** 1.25)
    t = np.linspace(0, np.pi / 2 - .03, 22); keel = np.exp(-(np.sin(a) / .10) ** 2)   # 정수리의 능선
    rings = [brim(1) - up * .004, brim(1.02) - up * .001, brim(1.02) + up * .0035, brim(.97) + up * .0045, brim(.92) + up * .001] + [brim(s) for s in (.75, .5, .25, .06)] + [c + D * (b0 * np.cos(x) ** .72)[:, None] + up * (.112 * np.sin(x) ** 1.05 + .0060 * keel * np.sin(x) ** 2)[:, None] for x in t]
    top = np.concatenate(rings); m = len(rings); under = np.concatenate([brim(1) - up * .004] + [brim(s) - up * .003 for s in (.7, .4, .1)] + [c + D * (b0 - .005)[:, None] + up * .02]); n = 5
    dist = np.r_[0, np.cumsum([np.linalg.norm(rings[i + 1] - rings[i], axis=1).mean() for i in range(m - 1)])]
    F0 = [[j * k + i, (j + 1) * k + i, (j + 1) * k + (i + 1) % k, j * k + (i + 1) % k] for j in range(m - 1) for i in range(k)]; F1 = [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for j in range(n - 1) for i in range(k)]
    f0 = F0[14 * k]; fn = np.cross(top[f0[2]] - top[f0[0]], top[f0[3]] - top[f0[1]])
    if fn @ D[0] < 0: F0 = [f[::-1] for f in F0]; F1 = [f[::-1] for f in F1]
    turn = lambda f, off: [[(np.sin(a[i % k]) * off[i // k], np.cos(a[i % k]) * off[i // k]) for i in q] for q in f]   # 정수리에서 둥글게 펴야 무늬가 늘어나지 않는다
    out = [(top, F0, turn(F0, dist[-1] - dist + .01)), (under, F1, turn(F1, .30 - np.arange(n) * .02))]
    q = c + D * (b0 + .0008)[:, None] + up * .010; q = np.r_[q, q[:1]]; out.append(ribbon(q, np.r_[D, D[:1]], .020, .0022))
    for x in np.linspace(0, 2 * np.pi, 14, endpoint=False) + .22:   # 테를 박은 못
        i = int(x / (2 * np.pi) * k) % k; e = D[i]; s = np.cross(up, e); p0 = c + e * (b0[i] + .0028) + up * .010; kk = 10; g = np.arange(kk) * 2 * np.pi / kk
        R = np.concatenate([p0 + np.outer(np.cos(g), s) * w + np.outer(np.sin(g), up) * w + e * h_ for w, h_ in ((.0052, 0), (.0042, .0020), (.0020, .0032), (.0003, .0034))]); FB = [[j * kk + i, j * kk + (i + 1) % kk, (j + 1) * kk + (i + 1) % kk, (j + 1) * kk + i] for j in range(3) for i in range(kk)]
        out.append((R, FB, [[(g[f_ % kk] * .004, (f_ // kk) * .002) for f_ in f] for f in FB]))
    save("steel__helm", out)
    ch = v[d["g_head"] > .5]; low = ch[ch[:, 2] < ztop - .17]; chin = low[np.argmin(low[:, 1] + low[:, 2] * .6)]; pts = []   # 턱끈
    for x in np.linspace(-1, 1, 41):
        e = np.array([0, c[1] - .005 + (chin[1] + .022 - c[1]) * (1 - abs(x)) ** .8, 0]); z = c[2] - .02 - (c[2] - .02 - chin[2] + .012) * (1 - abs(x) ** 2.2); g = np.array([np.sign(x) * abs(x) ** .55 * .085, e[1], z]); h = ht.find_nearest(Vector(g)); pts.append((np.array(h[0]) + np.array(h[1]) * .0045, np.array(h[1])))
    P = np.array([x for x, _ in pts]); N = np.array([x for _, x in pts])
    for _ in range(4): P[1:-1] = (P[:-2] + P[2:] + 2 * P[1:-1]) / 4; N[1:-1] = (N[:-2] + N[2:] + 2 * N[1:-1]) / 4
    save("leather__chinstrap", [ribbon(P, N, .013, .002)])

elif WHAT == "shoes":
    out = []
    for s, sg in (("left", 1), ("right", -1)):
        an = jn[s + "_foot"]; keep = skin & (r[quads].mean(1)[:, 2] < .215) & (r[quads].mean(1)[:, 0] * sg > 0); f = quads[keep]; u, inv = np.unique(f, return_inverse=True)
        o = obj("shoe" + s, v[u], inv.reshape(f.shape)); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary]); bm.to_mesh(o.data); bm.free(); activate(o)
        m = o.modifiers.new("d", "DISPLACE"); m.strength = .009; m.mid_level = 0
        m = o.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = .006
        m = o.modifiers.new("s", "SMOOTH"); m.factor = .5; m.iterations = 14
        m = o.modifiers.new("d2", "DISPLACE"); m.strength = .004; m.mid_level = 0
        for x in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=x.name)
        a = co(o); z0 = .0; toe = a[:, 1] < a[:, 1].min() + .11; hz = np.clip((a[:, 2] - .03) / .10, 0, 1)
        a[:, 2] = np.maximum(a[:, 2], .013); c2 = a.mean(0)
        o.data.vertices.foreach_set("co", a.astype(np.float32).ravel()); o.data.update()
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bisect_plane(bm, geom=bm.faces[:] + bm.edges[:] + bm.verts[:], plane_co=(0, 0, .185), plane_no=(0, 0, 1), clear_outer=True); bm.to_mesh(o.data); bm.free()
        m = o.modifiers.new("dec", "DECIMATE"); m.ratio = .45; bpy.ops.object.modifier_apply(modifier="dec")
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=1.2, island_margin=.01); bpy.ops.object.mode_set(mode="OBJECT")
        A, F, U = chunk(o, False); e = np.median([np.linalg.norm(A[f[1]] - A[f[0]]) / (np.linalg.norm(x[1] - x[0]) + 1e-9) for f, x in zip(F, U)]); out.append((A, F, [x * e for x in U]))
        # 밑창
        from scipy.spatial import ConvexHull
        low = A[A[:, 2] < .045][:, :2]; h = low[ConvexHull(low).vertices]; k = 72; cl = np.r_[h, h[:1]]; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(cl, axis=0), axis=1))]
        t = np.linspace(0, L[-1], k, endpoint=False); e = np.stack([np.interp(t, L, cl[:, i]) for i in range(2)], -1)
        for _ in range(6): e = (np.roll(e, 1, 0) + np.roll(e, -1, 0) + 2 * e) / 4
        tn = norm(np.roll(e, -1, 0) - np.roll(e, 1, 0)); no = np.stack([tn[:, 1], -tn[:, 0]], -1); cc = e.mean(0)
        ring = lambda g, z, q=1.: np.c_[cc + (e + no * g - cc) * q, np.full(k, z)]
        L = [ring(-.004, .0), ring(.0015, .002), ring(.002, .010), ring(.0005, .0145), ring(-.004, .017), ring(-.004, .019, .5), ring(-.004, .019, .02)]; V1 = np.concatenate(L)
        F1 = [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for j in range(len(L) - 1) for i in range(k)]; U1 = [[(i * .009, j * .006), ((i + 1) * .009, j * .006), ((i + 1) * .009, (j + 1) * .006), (i * .009, (j + 1) * .006)] for j in range(len(L) - 1) for i in range(k)]; out.append((V1, F1, U1))
    save("leather__shoes", out)

elif WHAT == "gown":   # 몸에 맞는 긴소매 웃옷. 치마와는 허리띠 밑에서 만난다
    c = r[quads].mean(1); nk = jn["neck"]; waist = jn["hips"][2] + .115
    keep = skin & (c[:, 2] > waist - .10) & (c[:, 2] < nk[2] + .10) & (d["g_right_hand"][quads].max(1) < .5) & (d["g_left_hand"][quads].max(1) < .5)
    cuts = [(Vector(nk + [0, 0, .066]), Vector((0, -.66, 1)).normalized(), lambda p: abs(p.x) < .20 and p.z > nk[2] - .20),
            (Vector((0, 0, waist)), Vector((0, 0, -1)), lambda p: abs(p.x) < .30)]
    for s, sg in (("left", 1), ("right", -1)):
        e, h = jn[s + "_elbow"], jn[s + "_hand"]; ax = norm(h - e)
        cuts.append((Vector(h - ax * .022), Vector(ax), lambda p, sg=sg: p.x * sg > .24))
    arm = lambda P: np.clip((np.abs(P[:, 0]) - .15) / .06, 0, 1)
    o = pattern("gown", quads[keep], cuts, lambda P: .007 + .009 * arm(P))
    a = co(o); pin = np.zeros(len(a)); loops = split_loops(o); print("loops", [(len(l), c0.round(2).tolist()) for l, c0 in loops], len(a))
    for l, _ in loops:
        for i in l: pin[i] = 1
    body_col(); simulate(o, pin, 24, grow=.03, mass=.22, bend=1.2, tension=16)
    for _ in range(3): smooth(o, .5, 2); push_out(o, v, body_faces, .006)
    m = o.modifiers.new("dec", "DECIMATE"); m.ratio = .42; m.use_collapse_triangulate = False; activate(o); bpy.ops.object.modifier_apply(modifier="dec")
    out, linen = [chunk(o)], []
    for l, c0 in split_loops(o):
        if c0[2] < waist + .03 and abs(c0[0]) < .1: continue   # 허리는 치마가 덮는다
        if abs(c0[0]) < .1:   # 목둘레의 단, 그 안으로 보이는 속옷
            out.append(band(o, l, [(-.001, .004), (.0015, .000), (.0025, -.004), (.0025, .012), (.001, .015)], lean=-.6))
            linen.append(band(o, l, [(-.003, .012), (-.0035, -.004), (-.0035, -.013), (-.0045, -.0145), (-.006, -.013), (-.006, .010)], lean=-.6))
        else:                 # 소매 끝
            out.append(band(o, l, [(-.002, .006), (.000, -.001), (.0025, -.002), (.003, .004), (.0028, .020), (.001, .023)]))
            linen.append(band(o, l, [(-.003, .010), (-.0025, -.006), (-.0020, -.0150), (-.0035, -.0165), (-.005, -.013), (-.005, .008)]))
    save("cloth__gown", out); save("cloth__chemise", linen)

elif WHAT == "skirt":
    hv = (d["g_right_hand"] + d["g_left_hand"] + d["g_right_forearm"] + d["g_left_forearm"]) > .5
    bf = body_faces[~hv[body_faces].any(1)]; far = np.abs(v[:, 0]) > .225; bf = bf[~far[bf].any(1)]
    t = BVHTree.FromPolygons([Vector(a) for a in v], [tuple(map(int, f)) for f in bf]); wz, hem = jn["hips"][2] + .125, .045; yc = jn["hips"][1] + .01
    nz, nx = 72, 208; zs = wz - (wz - hem) * np.linspace(0, 1, nz) ** .9; th = np.linspace(0, 2 * np.pi, nx, endpoint=False); D = np.stack([np.sin(th), -np.cos(th), 0 * th], -1); rad = np.zeros((nz, nx))
    for i, z in enumerate(zs):
        for j in range(nx):
            h = t.ray_cast(Vector((0, yc, z)) + Vector(D[j]) * .6, -Vector(D[j]), .6); rad[i, j] = .6 - h[3] if h[0] is not None else 0
    from scipy.ndimage import gaussian_filter
    for i in range(1, nz): rad[i] = np.maximum(rad[i], rad[i - 1] - .0004)
    rad = gaussian_filter(rad, (1.5, 4), mode=("nearest", "wrap")) + .011; k = np.linspace(0, 1, nz)[:, None]
    rg = np.random.default_rng(5); ph = np.cumsum(rg.uniform(.6, 1.4, nx)); ph = ph / ph[-1] * 2 * np.pi
    rad += k * float(os.environ.get("BELL", .135)) + np.minimum(k * 5, 1) * .0045 * np.sin(ph * 30)[None] + k * .022 * np.sin(ph * 15 + .6)[None]
    P = np.stack([rad * D[:, 0], yc + rad * D[:, 1], np.broadcast_to(zs[:, None], rad.shape)], -1); idx = np.arange(nz * nx).reshape(nz, nx); nxt = np.roll(idx, -1, 1)
    FF = np.stack([idx[:-1], idx[1:], nxt[1:], nxt[:-1]], -1).reshape(-1, 4); arc = np.linspace(0, 2.3, nx + 1); dn = np.linspace(0, wz - hem, nz) * 1.02
    UV = np.stack([np.stack([arc[:-1][None].repeat(nz - 1, 0), dn[:-1, None].repeat(nx, 1)], -1), np.stack([arc[:-1][None].repeat(nz - 1, 0), dn[1:, None].repeat(nx, 1)], -1),
                   np.stack([arc[1:][None].repeat(nz - 1, 0), dn[1:, None].repeat(nx, 1)], -1), np.stack([arc[1:][None].repeat(nz - 1, 0), dn[:-1, None].repeat(nx, 1)], -1)], 2).reshape(-1, 4, 2)
    o = obj("skirt", P.reshape(-1, 3), FF); ul = o.data.uv_layers.new(name="uv"); ul.data.foreach_set("uv", UV.ravel())
    pin = np.zeros((nz, nx)); pin[:3] = 1; pin[3:7] = np.linspace(.7, .1, 4)[:, None]
    collider("body", v, bf, .004); simulate(o, pin.ravel(), 46, mass=.45, bend=2.2, tension=20, quality=7); smooth(o, .35, 1); push_out(o, v, bf, .006)
    A = co(o); F = [list(p.vertices) for p in o.data.polygons]; ring = A.reshape(nz, nx, 3)[-1]; inner = ring + np.stack([-D[:, 0], -D[:, 1], 0 * th], -1) * .004; up = inner + [0, 0, .03]
    # 접어 넣은 밑단
    q = np.concatenate([ring, inner - [0, 0, .001], up]); HF = [[j * nx + i, (j + 1) * nx + i, (j + 1) * nx + (i + 1) % nx, j * nx + (i + 1) % nx] for j in range(2) for i in range(nx)]
    HU = [[(arc[i], j * .02), (arc[i], j * .02 + .02), (arc[i + 1], j * .02 + .02), (arc[i + 1], j * .02)] for j in range(2) for i in range(nx)]
    save("cloth__skirt", [(A, F, UV), (q, HF, HU)])
    # 허리에 두른 앞치마: 치마의 주름을 그대로 따라 덮는다
    a3 = A.reshape(nz, nx, 3); nn = np.zeros_like(A); f = np.array(F); fn = np.cross(A[f[:, 2]] - A[f[:, 0]], A[f[:, 3]] - A[f[:, 1]])
    for j in range(4): np.add.at(nn, f[:, j], fn)
    nn /= np.linalg.norm(nn, axis=1, keepdims=True); nn = nn.reshape(nz, nx, 3); nn *= np.sign((nn * D[None]).sum(-1, keepdims=True))
    m = int(nx * .19); cols = np.arange(-m, m + 1); rows = np.where(zs > .27)[0]; g = a3[rows][:, cols % nx]; gn = nn[rows][:, cols % nx]
    for _ in range(3): g[:, 1:-1] = (g[:, :-2] + g[:, 2:] + 2 * g[:, 1:-1]) / 4   # 빳빳한 아마포라 주름이 덜 깊다
    base = a3[rows][:, cols % nx]; dig = ((base - g) * gn).sum(-1, keepdims=True); g = g + gn * (np.maximum(dig, 0) + .0045)
    h, w = g.shape[:2]; back = g - gn * .002; ii = np.arange(h * w).reshape(h, w); AF = np.stack([ii[:-1, :-1], ii[1:, :-1], ii[1:, 1:], ii[:-1, 1:]], -1).reshape(-1, 4).tolist(); su = cols * 2.3 / nx; sv = dn[rows]
    AU = [[(su[j], sv[i]), (su[j], sv[i + 1]), (su[j + 1], sv[i + 1]), (su[j + 1], sv[i])] for i in range(h - 1) for j in range(w - 1)]
    rim = np.concatenate([ii[:, 0], ii[-1, 1:], ii[::-1, -1][1:]]); e = np.concatenate([g.reshape(-1, 3)[rim], back.reshape(-1, 3)[rim]]); k = len(rim)
    EF = [[i, i + k, i + k + 1, i + 1] for i in range(k - 1)]; EU = [[(i * .01, 0), (i * .01, .003), (i * .01 + .01, .003), (i * .01 + .01, 0)] for i in range(k - 1)]
    save("cloth__waistapron", [(g.reshape(-1, 3), AF, AU), (e, EF, EU)])
    # 허리띠
    tt = BVHTree.FromPolygons([Vector(x) for x in np.concatenate([A, g.reshape(-1, 3)])], [list(map(int, q)) for q in F] + [[int(i) + len(A) for i in q] for q in AF])
    a = np.linspace(-np.pi, np.pi, 100); E = np.stack([np.sin(a), -np.cos(a), 0 * a], -1); bz = wz - .004; rr = []
    for x in E:
        best = 0
        for dz in (-.012, 0, .012):
            o0 = Vector((0, yc, bz + dz)); h = tt.ray_cast(o0 + Vector(x) * .24, -Vector(x), .24); best = max(best, .24 - h[3] if h[0] is not None else .1)
        rr.append(best)
    rr = np.array(rr); rr = np.minimum(rr, np.median(rr) * 1.5)
    for _ in range(4): rr = np.maximum(rr, (np.roll(rr, 1) + np.roll(rr, -1)) / 2)
    q = np.array([0, yc, bz]) + E * (rr + .002)[:, None]; save("leather__belt", [ribbon(q, E, .030, .003)])

elif WHAT == "veil":   # 머리에 얹어 어깨로 늘어뜨린 아마포 수건
    H = v[(d["g_head"] > .5)]; ztop = H[:, 2].max(); face = H[H[:, 2] > ztop - .16]; yf = face[:, 1].min(); xw = np.abs(H[(H[:, 2] > ztop - .11) & (H[:, 2] < ztop - .06)][:, 0]).max()
    nu, nv = 92, 88; R = xw + .012; topz = ztop + .008; side = float(os.environ.get("VEIL", .225)); L = np.pi * R + 2 * side; s = np.linspace(-L / 2, L / 2, nu); a = np.clip(s, -np.pi * R / 2, np.pi * R / 2) / R; down = np.maximum(np.abs(s) - np.pi * R / 2, 0)
    X, Z = R * np.sin(a), topz - R + R * np.cos(a) - down; w = np.linspace(0, .62, nv); P = np.zeros((nv, nu, 3)); lean = np.clip((topz - Z) / .16, 0, 1.6)
    P[..., 0] = X * (1 + .10 * np.clip(down / .3, 0, 1)); P[..., 1] = yf + float(os.environ.get("VEIL_FRONT", .046)) + lean * .052 + w[:, None]; P[..., 2] = Z - .02 * np.clip(w / .1, 0, 1)[:, None] * 0
    P[..., 2] += np.clip(1 - w[:, None] / .05, 0, 1) * -.012 * np.cos(a); idx = np.arange(nu * nv).reshape(nv, nu); FF = np.stack([idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:], idx[1:, :-1]], -1).reshape(-1, 4)
    UV = np.stack(np.meshgrid(s, w), -1).reshape(-1, 2)[FF]; o = obj("veil", P.reshape(-1, 3), FF); ul = o.data.uv_layers.new(name="uv"); ul.data.foreach_set("uv", UV.ravel())
    pin = np.zeros((nv, nu)); pin[:2, np.abs(a) < 1.35] = 1; pin[2:8, np.abs(a) < .8] = .4
    # 뒤로 갈수록 정수리에 붙어 있도록 관통을 막아 주는 충돌체는 머리와 웃옷이다
    low = (v[:, 2] > jn["neck"][2] - .26) & (np.abs(v[:, 0]) < .26); bf = body_faces[low[body_faces].all(1)]
    n = np.zeros_like(v); fn = np.cross(v[bf[:, 2]] - v[bf[:, 0]], v[bf[:, 3]] - v[bf[:, 1]])
    for j in range(4): np.add.at(n, bf[:, j], fn)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; vb = v + n * (.004 + .012 * np.clip((jn["neck"][2] + .05 - v[:, 2]) / .04, 0, 1))[:, None]   # 어깨는 옷 두께만큼
    c = obj("head", vb, bf); m = c.modifiers.new("dec", "DECIMATE"); m.ratio = .3; m.use_collapse_triangulate = True; activate(c); bpy.ops.object.modifier_apply(modifier="dec"); m = c.modifiers.new("c", "COLLISION"); c.collision.thickness_outer = .004; c.collision.cloth_friction = 12; c.collision.damping = .5
    simulate(o, pin.ravel(), 50, mass=.16, bend=2.0, tension=12, quality=5); smooth(o, .5, 6); push_out(o, vb, bf, .003)
    a = co(o).reshape(nv, nu, 3); k = np.clip((w - .10) / .12, 0, 1)[:, None, None] * .5   # 뒤쪽의 엉킨 주름을 편다
    for _ in range(70): a[1:-1, 1:-1] += k[1:-1] * ((a[:-2, 1:-1] + a[2:, 1:-1] + a[1:-1, :-2] + a[1:-1, 2:]) / 4 - a[1:-1, 1:-1])
    o.data.vertices.foreach_set("co", a.astype(np.float32).ravel()); o.data.update(); push_out(o, vb, bf, .003)
    import bmesh   # 넉넉히 늘어뜨린 다음 밑단을 고르게 자른다
    bm = bmesh.new(); bm.from_mesh(o.data); hem = jn["neck"][2] - float(os.environ.get("VEIL_HEM", .115))
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, hem), plane_no=(0, .10, 1), clear_inner=True)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.to_mesh(o.data); bm.free(); o.data.update(); print("veil faces", len(o.data.polygons))
    save("cloth__veil", [chunk(o, False)])

ARMS = d["g_right_hand"] + d["g_left_hand"] + d["g_right_forearm"] + d["g_left_forearm"] + (np.abs(r[:, 0]) > jn["left_arm"][0] + .035)


def worn(names, trunk=False):
    """입고 있는 옷들을 한 덩어리로. trunk면 팔에 걸친 데를 뺀다. (점, 면)"""
    V, F, k = [], [], 0; near = cKDTree(v)
    for n in names:
        if not os.path.exists(f"{B}/part_{n}.npz"): continue
        a, f = drape(n); f = [q for q in (list(dict.fromkeys(q)) for q in f.tolist()) if len(q) > 2]
        if trunk: out = ARMS[near.query(a)[1]] > .5; f = [q for q in f if not out[q].any()]
        V.append(a); F += [[i + k for i in q] for q in f]; k += len(a)
    return np.concatenate(V), F


def tree(V, F): return BVHTree.FromPolygons([Vector(a) for a in V], [tuple(map(int, f)) for f in F])


OVER = ["cloth__shirt", "cloth__trousers", "cloth__tunic", "cloth__vest", "cloth__gown", "cloth__skirt", "cloth__waistapron", "cloth__apron"]

if WHAT == "tunic":   # 허리띠 밑으로 허벅지까지 내려오는 웃옷 자락
    from scipy.ndimage import gaussian_filter
    V, F = worn(["cloth__shirt", "cloth__trousers"], True); t = tree(V, F); wz = jn["hips"][2] + .075; yc = jn["hips"][1] + .01; hem = jn["left_knee"][2] + float(os.environ.get("TUNIC", .13))
    nz, nx = 34, 168; zs = np.linspace(wz, hem, nz); th = np.linspace(0, 2 * np.pi, nx, endpoint=False); D = np.stack([np.sin(th), -np.cos(th), 0 * th], -1); rad = np.zeros((nz, nx))
    for i, z in enumerate(zs):
        for j in range(nx):
            h = t.ray_cast(Vector((0, yc, z)) + Vector(D[j]) * .5, -Vector(D[j]), .5); rad[i, j] = .5 - h[3] if h[0] is not None else 0
    for i in range(1, nz): rad[i] = np.maximum(rad[i], rad[i - 1] - .0006)
    rad = gaussian_filter(rad, (1.2, 3), mode=("nearest", "wrap")) + .007; k = np.linspace(0, 1, nz)[:, None]; rg = np.random.default_rng(7); ph = np.cumsum(rg.uniform(.5, 1.5, nx)); ph = ph / ph[-1] * 2 * np.pi
    rad += k * .050 + np.minimum(k * 4, 1) * .003 * np.sin(ph * 22)[None] + k * .013 * np.sin(ph * 11 + .6)[None]
    P = np.stack([rad * D[:, 0], yc + rad * D[:, 1], np.broadcast_to(zs[:, None], rad.shape)], -1); idx = np.arange(nz * nx).reshape(nz, nx); nxt = np.roll(idx, -1, 1)
    FF = np.stack([idx[:-1], idx[1:], nxt[1:], nxt[:-1]], -1).reshape(-1, 4); arc = np.linspace(0, 1.35, nx + 1); dn = np.linspace(0, wz - hem, nz) * 1.02
    box = lambda i0, i1, j0, j1: np.stack([np.stack([j0, i0], -1), np.stack([j0, i1], -1), np.stack([j1, i1], -1), np.stack([j1, i0], -1)], 2)
    A0, A1 = arc[:-1][None].repeat(nz - 1, 0), arc[1:][None].repeat(nz - 1, 0); UV = box(dn[:-1, None].repeat(nx, 1), dn[1:, None].repeat(nx, 1), A0, A1).reshape(-1, 4, 2)
    o = obj("tunic", P.reshape(-1, 3), FF); o.data.uv_layers.new(name="uv").data.foreach_set("uv", UV.ravel()); pin = np.zeros((nz, nx)); pin[:2] = 1; pin[2:5] = np.array([.6, .3, .1])[:, None]
    collider("under", V, F, .004); simulate(o, pin.ravel(), 36, mass=.35, bend=2.0, tension=18); smooth(o, .5, 6); push_out(o, V, F, .006); smooth(o, .5, 3)
    A = co(o); F_ = [list(p.vertices) for p in o.data.polygons]; ring = A.reshape(nz, nx, 3)[-1]; inner = ring - D * .0035; q = np.concatenate([ring, inner, inner + [0, 0, .022]])
    HF = [[j * nx + i, (j + 1) * nx + i, (j + 1) * nx + (i + 1) % nx, j * nx + (i + 1) % nx] for j in range(2) for i in range(nx)]; HU = [[(arc[i], j * .02), (arc[i], j * .02 + .02), (arc[i + 1], j * .02 + .02), (arc[i + 1], j * .02)] for j in range(2) for i in range(nx)]
    save("cloth__tunic", [(A, F_, UV), (q, HF, HU)])

elif WHAT == "sash":   # 웃옷 위로 두른 가죽 허리띠와 늘어진 끝
    if all(os.path.exists(f"{B}/part_cloth__{n}.npz") for n in ("vest", "tunic")):   # 조끼 밑의 자락은 안으로 밀어 넣는다
        for _ in range(2): tuck("cloth__tunic", tree(*drape("cloth__vest")), .009, .045, lambda q: q - Vector((0, jn["hips"][1], q.z)))
    V, F = worn(OVER, True); t = tree(V, F); yc = jn["hips"][1] + .01; bz = jn["hips"][2] + .068; a = np.linspace(-np.pi, np.pi, 110); E = np.stack([np.sin(a), -np.cos(a), 0 * a], -1); rr = []
    for x in E: rr.append(max(.4 - h[3] if h[0] is not None else 0 for h in (t.ray_cast(Vector((0, yc, bz + dz)) + Vector(x) * .4, -Vector(x), .4) for dz in (-.014, 0, .014))))
    rr = np.array(rr); rr = np.minimum(np.where(rr > 0, rr, np.median(rr)), np.median(rr) * 1.4)
    for _ in range(5): rr = np.maximum(rr, (np.roll(rr, 1) + np.roll(rr, -1)) / 2)
    q = np.array([0, yc, bz]) + E * (rr + .002)[:, None]; at = lambda g: q[int(np.argmin(np.abs(a - g)))]
    s = np.linspace(0, 1, 9); p0 = at(.14) + [0, -.004, 0]; tail = p0 + np.stack([.012 * s, -.006 - .010 * np.sin(s * 2.2), .012 - .165 * s], -1); tail[0] += [0, .004, 0]
    save("leather__belt", [ribbon(q, E, .034, .0032), ribbon(tail, np.tile([0, -1., 0], (9, 1)), .026, .0028)])
    c = at(.0) + [0, -.0045, 0]; k = 40; g = np.linspace(0, 2 * np.pi, k, endpoint=False); sq = lambda w, h: np.stack([w * np.sign(np.cos(g)) * np.abs(np.cos(g)) ** .5, 0 * g, h * np.sign(np.sin(g)) * np.abs(np.sin(g)) ** .5], -1)
    R = [sq(.019, .021), sq(.0215, .0235) - [0, .003, 0], sq(.024, .026)]; P = c + np.concatenate(R); FB = [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for j in range(2) for i in range(k)]; save("steel__buckle", [(P, FB, [[tuple(P[i][[0, 2]]) for i in f] for f in FB])])

elif WHAT in ("hood", "shawl"):   # 어깨를 덮는 천. 두건은 목 뒤로 젖혀 놓고, 숄은 등에서 세모로 내려와 가슴에서 묶는다
    from scipy.ndimage import gaussian_filter, grey_dilation, gaussian_filter1d
    HOOD = WHAT == "hood"; nk = jn["neck"]; C = nk - [0, -.005, .13 if HOOD else .19]; V, F = worn(["cloth__shirt", "cloth__vest", "cloth__gown"]); bf = np.asarray(body_faces); bf = bf[(v[bf][:, :, 2].max(1) < nk[2] + .075)]
    t = tree(np.concatenate([V, v]), list(F) + [list(q + len(V)) for q in bf]); nx, nz = 176, 90; g = np.linspace(0, 2 * np.pi, nx, endpoint=False); D = np.stack([np.sin(g), -np.cos(g), 0 * g], -1); up = np.array([0, 0, 1.]); po = np.linspace(.12, 2.62, nz)
    R = np.full((nz, nx), np.nan)      # 가슴 속 한 점에서 사방으로 내다본 가장 바깥쪽
    for i, q in enumerate(po):
        for j in range(nx):
            x = D[j] * np.sin(q) + up * np.cos(q); h = t.ray_cast(Vector(C + x * .7), -Vector(x), .69); R[i, j] = .7 - h[3] if h[0] is not None else np.nan
    for j in range(nx): ok = ~np.isnan(R[:, j]); R[:, j] = np.interp(po, po[ok], R[ok, j])
    S = gaussian_filter(grey_dilation(R, (3, 3), mode="nearest"), (1.6, 4.0), mode=("nearest", "wrap")); S = np.maximum(S, R + .002); S = gaussian_filter(S, (.8, 1.6), mode=("nearest", "wrap")) + .008
    side = np.abs(np.sin(g)); back = np.clip(-np.cos(g), 0, 1); front = np.clip(np.cos(g), 0, 1); wide_ = .006 + .010 * front ** 2
    if HOOD: low = nk[2] - .165 - .030 * side ** 2 + .005 * np.sin(g * 5 + 1)
    else: low = nk[2] - .175 - .020 * side ** 2 - .205 * np.clip(1 - np.abs(np.angle(np.exp(1j * (g - np.pi)))) / 1.15, 0, 1) + .004 * np.sin(g * 6)
    n1 = 44; P = np.zeros((n1, nx, 3)); RH, Z = S * np.sin(po)[:, None], C[2] + S * np.cos(po)[:, None]; A0, A1 = np.zeros(nx), np.zeros(nx)
    for i in range(1, nz): RH[i] = np.where(Z[i] < nk[2] - .02, np.maximum(RH[i], RH[i - 1] - .18 * np.maximum(Z[i - 1] - Z[i], 0)), RH[i])
    for j in range(nx):      # 목에서 벗어나는 자리(A0)부터 자락 끝(A1)까지
        rh, z = RH[:, j], Z[:, j]; goal = rh[int(np.where(z < nk[2] + .062)[0][0])] + wide_[j]; k = max(np.where((rh > goal) & (z < nk[2] + .058))[0][0] - 1, 0); A0[j] = k + np.clip((goal - rh[k]) / (rh[k + 1] - rh[k] + 1e-9), 0, 1)
        k = np.where(z < low[j])[0]; k = k[0] - 1 if len(k) else nz - 2; A1[j] = k + np.clip((low[j] - z[k]) / (z[k + 1] - z[k] - 1e-9), 0, 1)
    A0, A1 = gaussian_filter1d(A0, 5, mode="wrap"), gaussian_filter1d(A1, 2, mode="wrap")
    for j in range(nx):
        f = np.linspace(A0[j], A1[j], 200); rr, zz = np.interp(f, np.arange(nz), RH[:, j]), np.interp(f, np.arange(nz), Z[:, j]); L = np.r_[0, np.cumsum(np.hypot(np.diff(rr), np.diff(zz)))]; e = np.linspace(0, L[-1], n1); P[:, j] = C * [1, 1, 0] + D[j] * np.interp(e, L, rr)[:, None] + up * np.interp(e, L, zz)[:, None]
    P = gaussian_filter(P, (1., 1.5, 0), mode=("nearest", "wrap", "nearest"))

    def normals(P):
        n = np.cross(np.gradient(P, axis=0), np.roll(P, -1, 1) - np.roll(P, 1, 1)); n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9; return n if (n * D).sum() > 0 else -n
    N0 = normals(P); dep = np.linspace(0, 1, n1)[:, None]; wv = np.sin(g * 13 + 1.6 * np.sin(g * 3 + .5))[None] * .0075 + np.sin(g * 8 + 1 + dep * 1.2) * .0055 + np.sin(g * 21 + 2 * np.sin(g * 2))[None] * .0025; P = P + N0 * (dep ** 1.2 * (wv + .012))[..., None]
    if not HOOD: P = P + N0 * (.0035 * np.sin(dep * 24 + 3 * np.sin(g)[None]) * np.clip(1 - dep * 2.2, 0, 1) + .004 * np.clip(1 - dep * 5, 0, 1))[..., None]      # 목둘레의 잔주름
    N0 = normals(P); idx = np.arange(n1 * nx).reshape(n1, nx); nxt = np.roll(idx, -1, 1); Q = np.stack([idx[:-1], idx[1:], nxt[1:], nxt[:-1]], -1).reshape(-1, 4); al = np.linspace(0, np.linalg.norm(np.diff(P[-1], axis=0), axis=1).sum(), nx + 1); dn = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=-1).mean(1))]
    uv_ = lambda y: [[(y[i + a_], al[j + b_]) for a_, b_ in ((0, 0), (1, 0), (1, 1), (0, 1))] for i in range(len(y) - 1) for j in range(nx)]
    rim = lambda ring, nr, into: (np.concatenate([ring, ring - nr * .005, ring - nr * .005 + into]), [[k_ * nx + j, (k_ + 1) * nx + j, (k_ + 1) * nx + (j + 1) % nx, k_ * nx + (j + 1) % nx] for k_ in range(2) for j in range(nx)], uv_([0, .006, .026]))
    e = P[-4] - P[-1]; e = e / np.linalg.norm(e, axis=-1, keepdims=True) * .018; o1 = rim(P[-1], N0[-1], e); o2 = rim(P[0], N0[0], -up * .016); out = [(P.reshape(-1, 3), Q.tolist(), uv_(dn)), o1, (o2[0], [f[::-1] for f in o2[1]], o2[2])]; A = tree(P.reshape(-1, 3), Q)
    if HOOD:   # 젖혀 놓은 두건: 덮개 위에 얹힌 두툼한 고리가 등 쪽에서 자루처럼 처진다
        k = 30; ph = np.linspace(0, 2 * np.pi, k, endpoint=False); b = gaussian_filter1d(back ** 1.4, 5, mode="wrap"); ln = np.linalg.norm(np.diff(P, axis=0), axis=-1); G = np.zeros((nx, k, 3)); w1 = .004 * np.sin(g * 5 + .7) + .003 * np.sin(g * 9 + 2)
        for j in range(nx):
            L = np.r_[0, np.cumsum(ln[:, j])]; s0 = .024 + .058 * b[j] + w1[j]; at_ = lambda M: np.array([np.interp(s0, L, M[:, j, q]) for q in range(3)]); c, n = at_(P), norm(at_(N0)); tg = norm(np.cross(n, np.cross(D[j], up))); tg = tg if tg[2] < 0 else -tg
            al_, th_ = .027 + .046 * b[j] + w1[j] * .5, .0165 + .012 * b[j] + w1[j] * .3; sag = .25 * b[j] * np.sin(ph) * np.clip(np.cos(ph), 0, 1); fold = 1 + .10 * np.sin(ph * 3 + g[j] * 4 + 1.5 * np.sin(g[j] * 3)) * np.clip(np.sin(ph) + .3, 0, 1); G[j] = c + n * (th_ * .72) + np.outer(np.cos(ph) * al_ * fold, tg) + np.outer((np.sin(ph) + sag) * th_ * fold, n)
        G = gaussian_filter(G, (1.6, .8, 0), mode=("wrap", "wrap", "nearest")); GV = G.reshape(-1, 3); FB = [[j * k + i, ((j + 1) % nx) * k + i, ((j + 1) % nx) * k + (i + 1) % k, j * k + (i + 1) % k] for j in range(nx) for i in range(k)]
        f0 = np.array(FB); fn = np.cross(GV[f0[:, 2]] - GV[f0[:, 0]], GV[f0[:, 3]] - GV[f0[:, 1]]); FB = [f[::-1] for f in FB] if (fn * (GV[f0].mean(1) - G.mean(1)[f0[:, 0] // k])).sum() < 0 else FB; out.append((GV, FB, [[((i + di) * .008, (j + dj) * .0055) for dj, di in ((0, 0), (1, 0), (1, 1), (0, 1))] for j in range(nx) for i in range(k)]))
    else:      # 매듭과 두 끝
        h = A.ray_cast(Vector((.004, -.6, nk[2] - .150)), Vector((0, 1, 0)), .8)[0]; c0 = np.array(h) + [0, -.010, 0]; th, ph = np.linspace(0, np.pi, 10), np.linspace(0, 2 * np.pi, 18, endpoint=False)
        K = c0 + np.stack([.025 * np.outer(np.sin(th), np.cos(ph)), .016 * np.outer(np.sin(th), np.sin(ph)), .020 * np.outer(np.cos(th), np.ones(18))], -1) * (1 + .10 * np.sin(ph * 3 + th[:, None] * 4))[..., None]; K = K.reshape(-1, 3)
        KF = [[j * 18 + i, (j + 1) * 18 + i, (j + 1) * 18 + (i + 1) % 18, j * 18 + (i + 1) % 18] for j in range(9) for i in range(18)]; out.append((K, KF, [[((i + di) * .005, (j + dj) * .006) for dj, di in ((0, 0), (1, 0), (1, 1), (0, 1))] for j in range(9) for i in range(18)]))
        T = tree(V, F)
        for sg, long in ((1, .150), (-1, .125)):
            s = np.linspace(0, 1, 12); x = c0[0] + sg * (.008 + .045 * s); z = c0[2] - long * s; y = []
            for x_, z_ in zip(x, z):
                q = T.ray_cast(Vector((x_, -.6, z_)), Vector((0, 1, 0)), .8)[0]; y.append((q[1] if q is not None else c0[1]) - .009)
            y = np.array(y); y[:2] = c0[1] - .004; y = np.minimum.accumulate(y[::-1])[::-1] * .5 + y * .5; out.append(ribbon(np.stack([x, y - .004 * np.sin(s * 6), z], -1), np.tile([sg * .25, -1., 0], (12, 1)), .020 + .040 * np.sin(np.clip(s * 1.25, 0, 1) * np.pi / 2) - .030 * np.clip(s - .8, 0, 1) * 5, .003))
    save(f"cloth__{WHAT}", out)
    for nm in ("cloth__shirt", "cloth__gown", "cloth__vest", "cloth__chemise"):      # 덮인 옷은 밑으로 밀어 넣는다
        if os.path.exists(f"{B}/part_{nm}.npz"): tuck(nm, A, .007, .03, lambda q: q - Vector((0, nk[1], min(q.z, nk[2] - .15))))

elif WHAT == "mask":   # 코 위로 끌어올려 뒤통수에서 묶은 복면. 앞자락은 턱 밑으로 세모나게 늘어진다
    from scipy.ndimage import gaussian_filter
    H = v[d["g_head"] > .5]; nose = H[np.argmin(H[:, 1])]; yc = nose[1] + .105; nx, nz = 128, 40; g = np.linspace(0, 2 * np.pi, nx, endpoint=False); D = np.stack([np.sin(g), -np.cos(g), 0 * g], -1)
    f_ = (1 + np.cos(g)) / 2; hi = nose[2] + .017 * f_ ** 3 - .012 * (1 - f_); lo = hi - .046 - .105 * f_ ** 2.2; t = np.linspace(0, 1, nz)[:, None]; Z = hi + (lo - hi) * t
    tt = BVHTree.FromPolygons([Vector(a) for a in v], [tuple(map(int, f)) for f in body_faces]); R = np.zeros((nz, nx))
    for i in range(nz):
        for j in range(nx):
            h = tt.ray_cast(Vector((0, yc, Z[i, j])) + Vector(D[j]) * .3, -Vector(D[j]), .3); R[i, j] = .3 - h[3] if h[0] is not None else 0
    ear = np.abs(np.abs(np.angle(np.exp(1j * g))) - np.pi / 2) < .62       # 귀는 천에 눌린다
    R[:, ear] = np.minimum(R[:, ear], .092)
    for i in range(1, nz): R[i] = np.maximum(R[i], R[i - 1] - (.0010 + .0026 * t[i, 0]) * f_ - .004 * (1 - f_))
    R = np.maximum(gaussian_filter(R, (1.5, 2.2), mode=("nearest", "wrap")), R - .0015) + .0046 + .0050 * f_ ** .7      # 찡그리거나 소리칠 때 입이 뚫고 나오지 않게 앞을 띄운다
    side = np.sin(g); R += t * f_ * (.0045 * np.sin(g * 11 + 2 * t) + .0030 * np.sin(g * 19 + 1)) + .0022 * np.sin(t * 26 + 5 * np.abs(side)) * np.abs(side) ** .5 * (1 - .4 * t)      # 묶은 쪽으로 당겨진 주름
    P = np.stack([R * D[:, 0], yc + R * D[:, 1], Z], -1); idx = np.arange(nz * nx).reshape(nz, nx); nxt = np.roll(idx, -1, 1); Q = np.stack([idx[:-1], idx[1:], nxt[1:], nxt[:-1]], -1).reshape(-1, 4).tolist()
    al, dn = np.linspace(0, .58, nx + 1), np.linspace(0, .16, nz); uv_ = lambda y: [[(y[i + a_], al[j + b_]) for a_, b_ in ((0, 0), (1, 0), (1, 1), (0, 1))] for i in range(len(y) - 1) for j in range(nx)]
    n = D; hem = lambda ring, up: (np.concatenate([ring, ring - n * .0035, ring - n * .0035 + [0, 0, up]]), [[k_ * nx + j, (k_ + 1) * nx + j, (k_ + 1) * nx + (j + 1) % nx, k_ * nx + (j + 1) % nx] for k_ in range(2) for j in range(nx)], uv_([0, .004, .02]))
    low, top_ = hem(P[-1], .016), hem(P[0], -.012); out = [(P.reshape(-1, 3), Q, uv_(dn)), low, (top_[0], [f[::-1] for f in top_[1]], top_[2])]
    c0 = P[nz // 2, nx // 2] + [0, .008, 0]; th, ph = np.linspace(0, np.pi, 8), np.linspace(0, 2 * np.pi, 14, endpoint=False)      # 매듭과 두 끝
    K = c0 + np.stack([.017 * np.outer(np.sin(th), np.cos(ph)), .012 * np.outer(np.sin(th), np.sin(ph)), .014 * np.outer(np.cos(th), np.ones(14))], -1); out.append((K.reshape(-1, 3), [[j * 14 + i, j * 14 + (i + 1) % 14, (j + 1) * 14 + (i + 1) % 14, (j + 1) * 14 + i] for j in range(7) for i in range(14)], [[((i + di) * .005, (j + dj) * .005) for dj, di in ((0, 0), (0, 1), (1, 1), (1, 0))] for j in range(7) for i in range(14)]))
    for sg, long in ((1, .085), (-1, .065)):
        s = np.linspace(0, 1, 9); out.append(ribbon(np.stack([c0[0] + sg * (.006 + .030 * s), c0[1] + .010 + .010 * np.sin(s * 3), c0[2] - long * s], -1), np.tile([sg * .3, 1., 0], (9, 1)), .014 + .022 * np.sin(s * np.pi * .55), .0025))
    save("cloth__mask", out)

elif WHAT == "pouch":   # 허리띠에 매단 가죽 주머니
    V, F = worn(OVER + ["leather__belt"], True); t = tree(V, F); yc = jn["hips"][1] + .01; g = float(os.environ.get("POUCH", .75)); x = np.array([np.sin(g), -np.cos(g), 0]); side = np.array([np.cos(g), np.sin(g), 0]); bz = jn["hips"][2] + .06
    h = max(.5 - q[3] for q in (t.ray_cast(Vector((0, yc, bz - z)) + Vector(x) * .5, -Vector(x), .5) for z in (0, .04, .08)) if q[0] is not None); c = np.array([0, yc, bz - .058]) + x * (h + .013); th, ph = np.linspace(0, np.pi, 18), np.linspace(0, 2 * np.pi, 32, endpoint=False)
    Z = np.cos(th); w = np.sin(th) ** .7 * (1 - .32 * np.clip(Z, 0, 1) ** 1.2 + .06 * np.clip(-Z, 0, 1)); fold = 1 + .05 * np.clip(Z + .2, 0, 1)[:, None] * np.sin(ph * 9)[None]
    P = c + (np.outer(w, np.cos(ph)) * fold * .046)[..., None] * side + (np.outer(w, np.sin(ph)) * fold * .024)[..., None] * x + (Z * .055)[:, None, None] * np.array([0, 0, 1.]); P = P.reshape(-1, 3); k = 32
    FB = [[j * k + i, (j + 1) * k + i, (j + 1) * k + (i + 1) % k, j * k + (i + 1) % k] for j in range(17) for i in range(k)]; f0 = np.array(FB[8 * k:9 * k]); fn = np.cross(P[f0[:, 2]] - P[f0[:, 0]], P[f0[:, 3]] - P[f0[:, 1]])
    FB = [f[::-1] for f in FB] if (fn * (P[f0].mean(1) - c)).sum() < 0 else FB; U = [[((i + di) * .006, (j + dj) * .007) for dj, di in ((0, 0), (1, 0), (1, 1), (0, 1))] for j in range(17) for i in range(k)]
    s = np.linspace(-1, 1, 14); flap = c + x * (.0255 * np.sqrt(np.clip(1 - (s * .55) ** 2, 0, 1)))[:, None] + side * 0 + np.outer(-s * .034 + .016, [0, 0, 1.]); loop = lambda sg: c + side * sg * .016 + np.stack([x * y_ + np.array([0, 0, z_]) for y_, z_ in ((-.004, .040), (.004, .060), (.000, .078), (-.012, .086))])
    save("leather__pouch", [(P, FB, U), ribbon(flap, np.tile(x, (14, 1)), .070, .003)] + [ribbon(loop(sg), np.tile(x, (4, 1)), .012, .0025) for sg in (-1, 1)])

elif WHAT == "satchel":   # 어깨에 비스듬히 멘 천 가방
    V, F = worn(OVER + ["cloth__hood", "cloth__shawl", "leather__belt"], True); t = tree(V, F); nk = jn["neck"]; sg = float(os.environ.get("SIDE", 1)); a0 = np.array([sg * .088, nk[1] + .012, nk[2] - .005]); a1 = np.array([-sg * .185, jn["hips"][1] + .01, jn["hips"][2] - .02])
    mid = (a0 + a1) / 2; up = norm(a0 - a1); up[1] = 0; up = norm(up); y = np.array([0, 1., 0]); g = np.linspace(0, 2 * np.pi, 120); pts, ns = [], []; from scipy.ndimage import gaussian_filter1d
    for q in g:
        x = up * np.cos(q) + y * np.sin(q); w_ = np.cross(up, y); h = [.6 - h[3] for h in (t.ray_cast(Vector(mid + x * .6 + w_ * o_), -Vector(x), .6) for o_ in (-.017, 0, .017)) if h[0] is not None]; pts.append(max(h) if h else np.nan); ns.append(x)
    pts, ns = np.array(pts), np.array(ns); ok = ~np.isnan(pts); pts = np.interp(g, g[ok], pts[ok]); L = mid + ns * pts[:, None]
    for _ in range(12):      # 팽팽한 끈은 움푹한 데를 건너뛴다
        Q = (np.roll(L[:-1], 1, 0) + np.roll(L[:-1], -1, 0)) / 2; far = ((Q - mid) * ns[:-1]).sum(1) > ((L[:-1] - mid) * ns[:-1]).sum(1); L[:-1][far] = Q[far]; L[-1] = L[0]
    L = np.stack([gaussian_filter1d(L[:-1, q], 2, mode='wrap') for q in range(3)], -1); L = np.r_[L, L[:1]]; strap = ribbon(L + ns * .006, ns, .034, .003); h = t.ray_cast(Vector((-sg * .6, a1[1], a1[2] - .07)), Vector((sg, 0, 0)), .6)[0]; c = np.array([(h[0] if h is not None else -sg * .19) - sg * .032, a1[1] + .005, a1[2] - .085])
    n_, k = 15, 40; ph = np.linspace(0, 2 * np.pi, k, endpoint=False); e = lambda q, w: np.sign(q) * np.abs(q) ** w; zz = np.linspace(1, -1, n_); wide = (1 - np.abs(zz) ** 5 * .45) * (1 + .05 * -zz)
    P = c + np.stack([np.outer(wide, e(np.sin(ph), .75)) * .030 * (1 + .25 * np.clip(-zz, -.3, 1))[:, None], np.outer(wide, e(np.cos(ph), .55)) * .115, np.repeat(zz[:, None] * .092, k, 1) - .010 * np.cos(ph)[None] ** 2 * (1 - zz[:, None]) * .5], -1); P += .0025 * np.sin(P[..., [1]] * 90 + P[..., [2]] * 50); P = P.reshape(-1, 3); P = np.r_[P, [P[:k].mean(0)], [P[-k:].mean(0)]]
    FB = [[j * k + i, (j + 1) * k + i, (j + 1) * k + (i + 1) % k, j * k + (i + 1) % k] for j in range(n_ - 1) for i in range(k)] + [[len(P) - 2, i, (i + 1) % k, (i + 1) % k] for i in range(k)] + [[len(P) - 1, (n_ - 1) * k + (i + 1) % k, (n_ - 1) * k + i, (n_ - 1) * k + i] for i in range(k)]
    f0 = np.array(FB[7 * k:8 * k]); fn = np.cross(P[f0[:, 2]] - P[f0[:, 0]], P[f0[:, 3]] - P[f0[:, 1]]); FB = [f[::-1] for f in FB] if (fn * (P[f0].mean(1) - c)).sum() < 0 else FB; U = [[(float(P[i][1]), float(P[i][2])) for i in f] for f in FB]
    s = np.linspace(0, 1, 12); out = -sg * np.array([.012, .0335, .037, .038, .038, .038, .038, .0385, .039, .039, .0385, .037]); top = np.array([.094, .092, .080, .066, .052, .038, .024, .010, -.004, -.016, -.026, -.034]); flap = c + np.stack([out, 0 * s, top], -1); nn_ = np.stack([-sg * np.minimum(s * 6, 1), 0 * s, 1 - np.minimum(s * 6, 1)], -1) + 1e-6
    save("cloth__satchel", [(P, FB, U), ribbon(flap, nn_, .215, .003)]); save("leather__satchelstrap", [strap])
