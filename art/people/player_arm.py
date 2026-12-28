"""플레이어의 손: 손바닥을 위로 하고 빵을 받쳐 든 오른팔과 소매(cup), 자루를 쥔 손(grip), 재료를 누르는 손(claw), 짐의 옆을 받치는 손(hold), 활시위를 세 손가락에 건 손(draw).

1) python player_arm.py mesh <GNM 저장소> <arm.npz> [cup|grip|claw|hold|draw]
2) /root/bv/bin/python player_arm.py glb <arm.npz> <arm.glb>
원점은 빵 바닥의 가운데, y가 위(손바닥이 보는 쪽), -z가 손끝 쪽. 왼손은 게임에서 좌우로 뒤집어 쓴다.
"""
import sys
import numpy as np

norm = lambda a: a / np.linalg.norm(a, axis=-1, keepdims=True)
if sys.argv[1] == "mesh":
    sys.path.insert(0, sys.argv[2])
    from gnm.shape import gnm_numpy as g
    b = g.GNM.from_remote(version=g.GNMMajorVersion.V4, variant=g.GNMVariant.BODY); names = [str(n) for n in b.joint_names]
    rot = np.zeros((b.num_joints, 3), np.float32); s = np.pi / 180
    pose = sys.argv[4] if len(sys.argv) > 4 else "cup"
    CURL = {"hold": ((6, 16, 12), (8, 17, 13), (11, 19, 14), (15, 20, 15)), "cup": ((10, 24, 16), (13, 26, 18), (17, 28, 20), (22, 28, 20)),
            "grip": ((52, 78, 44), (62, 84, 48), (68, 84, 50), (72, 82, 50)),
            "claw": ((34, 52, 36), (38, 56, 38), (42, 56, 38), (46, 52, 36)), "draw": ((22, 74, 40), (26, 78, 40), (32, 78, 42), (54, 84, 50))}[pose]
    THUMB = {"hold": (), "cup": (), "grip": ((30, 30, 0), (40, 0, 0), (40, 0, 0)), "claw": ((14, 0, 0), (12, 0, 0), (12, 0, 0)), "draw": ((22, 22, 0), (26, 0, 0), (34, 0, 0))}[pose]
    for j, turn in enumerate(THUMB): rot[names.index(f"right_hand_thumb_{j + 1}")] = np.array(turn) * s
    for f, c in zip(("index", "middle", "ring", "pinky"), CURL):
        for j in range(3): rot[names.index(f"right_hand_{f}_{j + 1}")] = (0, 0, c[j] * s)
    rot[names.index("right_hand_index_1")] += np.array([0, -5, 0]) * s; rot[names.index("right_hand_pinky_1")] += np.array([0, 9, 0]) * s; rot[names.index("right_hand_ring_1")] += np.array([0, 4, 0]) * s
    idn = np.zeros(b.identity_dim, np.float32)
    from gnm.shape import gnm_utils
    ix = gnm_utils.region_to_component_indices_map(gnm_utils.BasisType.IDENTITY, b); idn[ix["body"][1]] = -1.0
    loc = np.asarray(b.world_aligned_to_bone_aligned_rotations(rot)); v = np.asarray(b(identity=idn, rotations=loc)).astype(float)
    J = np.asarray(b.joint_transforms_world(np.asarray(b.joint_positions_bind_pose(idn[None]))[0], loc.astype(np.float32), np.zeros(3, np.float32)))[:, :3, 3]
    j = lambda n: J[names.index("right_" + n)]
    q, uv, tile = np.asarray(b.quads), np.asarray(b.quad_uvs_udim), np.asarray(b.quad_udim_tiles); W = np.asarray(b.skinning_weights); ids = [names.index(n) for n in names if n.startswith(("right_hand", "right_elbow"))]
    keep = (W[ids].sum(0) > .5)[q].all(1) & (tile == 1001)
    fwd = norm(j("hand_middle_1") - j("hand")); up = norm(np.cross(j("hand_index_1") - j("hand"), j("hand_pinky_1") - j("hand")))
    if up[1] > 0: up = -up                      # 쉬는 자세의 손바닥은 아래를 본다
    up = norm(up - fwd * (up @ fwd)); side = np.cross(fwd, up); M = np.stack([side, up, -fwd], 1)
    o = j("hand_middle_1") * .78 + j("hand") * .22; p = (v - o) @ M
    palm = p[np.unique(q[keep])]; near = palm[(np.abs(palm[:, 0]) < .035) & (np.abs(palm[:, 2]) < .035)]; p[:, 1] -= near[:, 1].max() - .004
    u, inv = np.unique(q[keep], return_inverse=True)
    el, wr = [((j(n) - o) @ M) - [0, near[:, 1].max() - .004, 0] for n in ("elbow", "hand")]
    np.savez(sys.argv[3], pose=pose, v=p[u], f=inv.reshape(-1, 4), uv=(uv[keep] - .5) * 2, elbow=el, wrist=wr); print("verts", len(u), "elbow", el, "wrist", wr, "det", np.linalg.det(M))
    if pose == "draw":                          # 시위가 걸리는 곳: 굽힌 가운뎃마디의 안쪽
        for n in ("index", "middle", "ring"): print(n, *[(((j(f"hand_{n}_{k}") - o) @ M) - [0, near[:, 1].max() - .004, 0]).round(4) for k in (1, 2, 3)])
else:
    import bpy
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    d = np.load(sys.argv[2]); v, f, uv, el, wr = d["v"], d["f"], d["uv"], d["elbow"], d["wrist"]; ax = norm(el - wr); rng = np.random.default_rng(4)
    t = BVHTree.FromPolygons([Vector(a) for a in v], [tuple(map(int, a)) for a in f]); L = np.linalg.norm(el - wr)
    X = norm(np.cross(ax, [0, 1, 0])); Y = np.cross(ax, X); k = 72; a = np.linspace(0, 2 * np.pi, k, endpoint=False); D = np.outer(np.cos(a), X) + np.outer(np.sin(a), Y)
    st = np.linspace(.30, 1.02, 54) if str(d["pose"]) == "cup" else np.linspace(.30, 1.75, 84); rad = np.array([[(lambda h: .16 - h[3] if h[0] is not None else .04)(t.ray_cast(Vector(wr + ax * L * min(s, .90) + x * .16), Vector(-x), .16)) for x in D] for s in st])
    for _ in range(8): rad = (np.roll(rad, 1, 1) + np.roll(rad, -1, 1) + 2 * rad) / 4
    F = sum(rng.uniform(.4, 1) * np.sin(st[:, None] * w + a[None] * m + rng.uniform(0, 6)) for w, m in ((38, 1), (55, 2), (71, 1), (29, 3))) / 3     # 팔을 따라 접힌 주름
    out = rad + .009 + .012 * np.clip((st - .30) / .72, 0, 1)[:, None] + .0045 * np.sign(F) * np.abs(F) ** .7
    prof = [(st[0] + .012, rad[0] + .003), (st[0], rad[0] + .006), (st[0] - .004, rad[0] + .0085)]                     # 말려 들어간 끝단
    R = np.concatenate([np.stack([p[1] for p in prof]), out]); S = np.r_[[p[0] for p in prof], st]
    sv = (wr + ax * (S[:, None, None] * L) + D[None] * R[..., None]).reshape(-1, 3); m = len(S); sf = np.array([[i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j] for i in range(m - 1) for j in range(k)])
    ln = np.r_[0, np.cumsum(np.abs(np.diff(S)) * L + 1e-4)]; su = np.array([[(j * .0045, ln[i]), ((j + 1) * .0045, ln[i]), ((j + 1) * .0045, ln[i + 1]), (j * .0045, ln[i + 1])] for i in range(m - 1) for j in range(k)])
    c0 = sv[sf].mean(1); nn = np.cross(sv[sf[:, 2]] - sv[sf[:, 0]], sv[sf[:, 3]] - sv[sf[:, 1]]); ce = wr + np.outer((c0 - wr) @ ax, ax)
    if (nn * (c0 - ce)).sum() < 0: sf, su = sf[:, ::-1], su[:, ::-1]
    hide = ((v - wr) @ ax)[f].min(1) < L * .40; f, uv = f[hide], uv[hide]
    # 가림: 빵이 얹힌 손바닥은 어둡다
    ico = np.array([[np.cos(x) * np.sqrt(1 - y * y), y, np.sin(x) * np.sqrt(1 - y * y)] for y, x in zip(1 - 2 * (np.arange(40) + .5) / 40, np.arange(40) * 2.39996)]); allv = np.r_[v, sv]; allf = [tuple(map(int, q)) for q in f] + [tuple(int(i) + len(v) for i in q) for q in sf]
    tt = BVHTree.FromPolygons([Vector(x) for x in allv], allf)

    def ao(p, n, loaf):
        r = np.zeros(len(p))
        for i in range(len(p)):
            o = Vector(p[i] + n[i] * .002); w = ico @ n[i]; s = 0
            for q, c in zip(ico, w):
                if c <= 0: continue
                hit = tt.ray_cast(o, Vector(q), .25)[0] is not None
                if loaf and not hit:
                    e = (np.array(o) - [0, .030, 0]) / [.063, .030, .063]; q2 = q / [.063, .030, .063]; B = e @ q2; hit = B < 0 and B * B - (q2 @ q2) * (e @ e - 1) > 0
                s += c * (0 if hit else 1)
            r[i] = s / max(w[w > 0].sum(), 1e-6)
        return r
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name, p, q, u in (("skin_arms", v, f, uv), ("cloth__sleeve", sv, sf, su)):
        n = np.zeros_like(p); z = np.cross(p[q[:, 2]] - p[q[:, 0]], p[q[:, 3]] - p[q[:, 1]])
        for j in range(4): np.add.at(n, q[:, j], z)
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
        me = bpy.data.meshes.new(name); me.from_pydata(np.stack([p[:, 0], -p[:, 2], p[:, 1]], -1).tolist(), [], q.tolist()); me.polygons.foreach_set("use_smooth", [True] * len(q)); me.uv_layers.new(name="uv").data.foreach_set("uv", np.ascontiguousarray(u).ravel())
        ca = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); o = ao(p, n, name == "skin_arms" and str(d["pose"]) == "cup"); ca.data.foreach_set("color", np.c_[o, 0 * o, 0 * o, np.ones(len(p))].astype(np.float32).ravel()); me.materials.append(bpy.data.materials.new(name.split("__")[0]))
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, me)); print(name, len(p), "ao", o.mean())
    bpy.ops.export_scene.gltf(filepath=sys.argv[3], export_format="GLB", export_yup=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_animations=False)
