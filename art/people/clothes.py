"""옷 만들기. 몸을 부풀려 옷본을 뜨고 Blender 천 시뮬레이션으로 주름을 잡는다.

/root/bv/bin/python clothes.py <작업 폴더> <표정> shirt|trousers|apron|cap|shoes
Blender 좌표: (x, -z, y)
"""
import sys
import bpy  # bmesh와 mathutils보다 먼저 불러야 한다
import bmesh
import numpy as np
from scipy.spatial import cKDTree
from mathutils import Vector
from mathutils.bvhtree import BVHTree

B, FACE, WHAT = sys.argv[1:4]
NECK = .076   # 목둘레의 높이(목 관절 기준)
d = np.load(f"{B}/body.npz"); J = np.load(f"{B}/joints.npy")
conv = lambda a: np.stack([a[..., 0], -a[..., 2], a[..., 1]], -1)
v, r, J = conv(d["v_" + FACE].astype(float)), conv(d["rest"].astype(float)), conv(J)
quads, uv, tile = d["quads"], d["uv"].astype(float), d["tile"]
jn = {str(n): J[i] for i, n in enumerate(d["joints"])}
skin = tile == 1001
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
        cuts.append((Vector(e + ax * .075), Vector(ax), lambda p, sg=sg: p.x * sg > .24))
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

elif WHAT == "apron":
    sv, sf = drape("cloth__shirt"); tv, tf = drape("cloth__trousers")
    V = np.concatenate([v, sv, tv]); F = [list(dict.fromkeys(q)) for q in np.concatenate([body_faces[(d['g_right_hand'] + d['g_left_hand'] + d['g_right_forearm'] + d['g_left_forearm'])[body_faces].max(1) < .5], sf + len(v), tf + len(v) + len(sv)]).tolist()]
    F = [f for f in F if len(f) > 2]; far = (np.abs(V[:, 0]) > .235) & (V[:, 2] > .75)   # 팔은 앞치마가 닿지 않는다
    F = [f for f in F if not far[f].any()]; t = BVHTree.FromPolygons([Vector(a) for a in V], F)
    top, wz, hem = jn["neck"][2] - .135, jn["hips"][2] + .085, .47; yc = jn["hips"][1] - .01
    nz, nx = 96, 72; zs = np.linspace(top, hem, nz); th = np.linspace(-1.75, 1.75, 121); rad = np.zeros((nz, len(th)))
    for i, z in enumerate(zs):
        for j, a in enumerate(th):
            D = Vector((np.sin(a), -np.cos(a), 0)); h = t.ray_cast(Vector((0, yc, z)) + D * .6, -D, .6); rad[i, j] = (.6 - h[3]) if h[0] is not None else 0
    from scipy.ndimage import gaussian_filter
    rad = np.maximum(rad, .10)
    for i in range(1, nz): rad[i] = np.maximum(rad[i], rad[i - 1] - (.0012 if zs[i] < wz else .002))   # 배에서 곧게 떨어진다
    rad = gaussian_filter(rad, (1.2, 3)) + .015
    ring = np.stack([rad * np.sin(th), yc - rad * np.cos(th)], -1); arc = np.concatenate([np.zeros((nz, 1)), np.cumsum(np.linalg.norm(np.diff(ring, axis=1), axis=-1), 1)], 1); arc -= arc[:, [60]]
    half = np.interp(zs, [hem, wz - .02, wz + .05, top], [.335, .315, .215, .128]); P = np.zeros((nz, nx, 3)); UV = np.zeros((nz, nx, 2))
    for i in range(nz):
        s = np.linspace(-half[i], half[i], nx); P[i, :, 0], P[i, :, 1], P[i, :, 2] = np.interp(s, arc[i], ring[i, :, 0]), np.interp(s, arc[i], ring[i, :, 1]), zs[i]; UV[i] = np.stack([s, np.full(nx, zs[i])], -1)
    idx = np.arange(nz * nx).reshape(nz, nx); FF = np.stack([idx[:-1, :-1], idx[1:, :-1], idx[1:, 1:], idx[:-1, 1:]], -1).reshape(-1, 4)
    o = obj("apron", P.reshape(-1, 3), FF); ul = o.data.uv_layers.new(name="uv"); ul.data.foreach_set("uv", UV.reshape(-1, 2)[FF].ravel())
    pin = np.zeros((nz, nx)); pin[0, :5] = pin[0, -5:] = 1; w0 = int(np.argmin(abs(zs - wz))); pin[w0 - 1:w0 + 2, :3] = pin[w0 - 1:w0 + 2, -3:] = 1; pin[w0] = np.maximum(pin[w0], .25); pin[:2] = np.maximum(pin[:2], .85)
    UV[..., 0] *= np.interp(zs, [hem, wz - .10, wz], [1.13, 1.09, 1.0])[:, None]   # 허리 아래는 천이 넉넉해 주름이 진다
    rg = np.random.default_rng(2); P[w0:, :, 1] -= (.006 * np.sin(np.linspace(0, 1, nx)[None] * 52 + 1.3 * np.sin(np.linspace(0, 9, nx))[None]) + .003) * np.linspace(0, 1, nz - w0)[:, None]
    hang(P, UV, pin, t, .0085); o.data.vertices.foreach_set("co", P.astype(np.float32).ravel()); o.data.update()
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
    for sg, c0 in ((-1, A[0, 2]), (1, A[0, -3])):   # 어깨끈: 어깨를 넘어 등에서 엇갈려 허리끈으로 간다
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
    for nm in ("cloth__shirt", "cloth__trousers"):
        z = dict(np.load(f"{B}/part_{nm}.npz")); w = z["v"]; c = 0
        for i in range(len(w)):
            x = Vector((w[i, 0], -w[i, 2], w[i, 1])); q, n, _, dist = at.find_nearest(x, .03)
            if q is None: continue
            n = n if n.dot(q - Vector((0, yc, q.z))) > 0 else -n; h = (x - q).dot(n)
            if h > -.007 and (x - q - n * h).length < .008:
                y = q - n * .007; w[i] = (y.x, y.z, -y.y); c += 1
        if nm == "cloth__shirt":   # 어깨끈 밑의 셔츠도 눌린다
            W2 = np.stack([w[:, 0], -w[:, 2], w[:, 1]], -1); far, _ = cKDTree(np.concatenate(path)).query(W2); i = np.where(far < .022)[0]
            for j in i:
                q, n, _, _ = t0.find_nearest(Vector(W2[j])); y = np.array(q) - np.array(n) * .004 * min(1, (.022 - far[j]) / .006); w[j] = (y[0], y[2], -y[1])
        np.savez(f"{B}/part_{nm}.npz", **z); print(nm, "tucked", c)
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
