"""사람의 부품을 모아 GLB로 내보낸다.

/root/bv/bin/python build.py <작업 폴더> <출력.glb> [표정] [뺄 부품,뺄 부품] [아이의 나이]
마지막 인자를 주면(없으면 "-") 도구로 만드는 주민으로 보고 천의 삼각형을 줄인다.
치마(part_cloth__skirt)가 있으면 치마를 움직일 뼈 여덟(skirt_0..7, 앞에서 왼쪽으로 돈다)을 더한다.
정점 색: R 가림(AO), G 얇은 정도(귀, 콧방울), B 자유.
"""
import glob
import os
import sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import sleeves
from mathutils import Vector
from scipy.sparse import coo_matrix, diags
from scipy.spatial import cKDTree
from mathutils.bvhtree import BVHTree

B, OUT = sys.argv[1], sys.argv[2]
FACE = sys.argv[3] if len(sys.argv) > 3 else "smile"
d = np.load(f"{B}/body.npz")
v, r, quads, uv, tile = d["v_" + FACE].astype(float), d["rest"].astype(float), d["quads"], d["uv"].astype(float), d["tile"]
g = lambda n: d["g_" + n] > .5
rig = np.load(f"{B}/rig.npz"); SHAPES = [k[2:] for k in rig.files if k.startswith("d_")]
LONG = os.path.exists(f"{B}/part_cloth__skirt.npz")   # 긴소매 옷과 치마
parts = []  # [이름, 정점, 면, 모서리별 UV, 정점 법선 또는 None, 정점 색 G/B, 몸 정점 번호 또는 뿌리 자리]


def compact(name, faces, fuv, extra=None):
    u, inv = np.unique(faces, return_inverse=True)
    parts.append([name, v[u], inv.reshape(faces.shape), fuv, None, extra[u] if extra is not None else np.zeros((len(u), 2)), u])


def quad(u):  # 1001 타일의 1/4칸을 0..1로 편다
    return lambda a: (a - np.array(u)) * 2


def normals(p, f):
    n = np.zeros_like(p)
    if f.shape[1] == 4:
        a = np.cross(p[f[:, 2]] - p[f[:, 0]], p[f[:, 3]] - p[f[:, 1]])
    else:
        a = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    for j in range(f.shape[1]):
        np.add.at(n, f[:, j], a)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


skin = tile == 1001; BEAST = sys.argv[5] if sys.argv[5:] and not sys.argv[5].isdigit() else ""; GOB = BEAST.startswith("goblin"); TEAR = BEAST in ("goblin", "goblin_mason"); RAGS, BARE = GOB, BEAST == "troll"      # 들의 고블린은 넝마를, 트롤은 허리에 두른 것만 입는다
hc = uv.mean(1)
thin = np.zeros((len(v), 2)); thin[g("ears"), 0] = 1
nose = r[g("nose_region")]; tip = nose[np.argmax(nose[:, 2])]
wing = np.exp(-(((np.abs(r[:, 0]) - .017) / .008) ** 2 + ((r[:, 1] - tip[1] + .006) / .01) ** 2)) * g("nose_region"); thin[:, 0] = np.maximum(thin[:, 0], wing * .22)
chest = v[quads][:, :, 1].mean(1)
rc = r[quads].mean(1); J = np.load(f"{B}/joints.npy"); JN = [str(n) for n in d["joints"]]
head = skin & (hc[:, 0] < .5) & (hc[:, 1] > .5) & (rc[:, 1] > J[JN.index("neck")][1] - .085) & (np.abs(rc[:, 0]) < np.where(rc[:, 1] < J[JN.index("neck")][1] + .02, .092, .135))   # 옷 속은 뺀다
if BARE: head = skin & (hc[:, 0] < .5) & (hc[:, 1] > .5)
socket = (g("mouth_sock")[quads]).all(1)
compact("skin_head", quads[head & ~socket], quad((0, .5))(uv[head & ~socket]), thin)
arms = skin & (hc[:, 0] > .5) & (hc[:, 1] > .5)
for sd, sg in (("left", 1), ("right", -1)):
    e, h = J[JN.index(sd + "_elbow")], J[JN.index(sd + "_hand")]; ax = (h - e) / np.linalg.norm(h - e)
    arms &= ~((rc[:, 0] * sg > 0) & ((rc - e) @ ax < (np.linalg.norm(h - e) * .84 if LONG else -.14 if RAGS else .01)))
if BARE: arms = skin & (hc[:, 0] > .5) & (hc[:, 1] > .5)
compact("skin_arms", quads[arms], quad((.5, .5))(uv[arms]), thin)
if BARE:
    trunk_ = skin & (hc[:, 0] < .5) & (hc[:, 1] < .5); compact("skin_body", quads[trunk_], quad((0, 0))(uv[trunk_]), thin)
if RAGS or BARE:   # 찢어진 바지 아래의 맨다리와 맨발
    bare = skin & (hc[:, 0] > .5) & (hc[:, 1] < .5) & (rc[:, 1] < (.75 if BARE else .66))
    compact("skin_legs", quads[bare], quad((.5, 0))(uv[bare]), thin)
# 입안: 볼 안쪽, 이, 혀
mouth_part = np.zeros((len(v), 2)); mouth_part[g("teeth"), 0] = 1; mouth_part[g("gums"), 1] = 1
for _ in range(2):   # 이와 잇몸의 경계를 부드럽게
    m = np.zeros_like(mouth_part); c = np.zeros((len(v), 1)); q = mouth_part[quads].mean(1)
    for j in range(4): np.add.at(m, quads[:, j], q); np.add.at(c, quads[:, j], 1)
    mouth_part = m / np.maximum(c, 1)
for nm, sel in (("mouth__sock", g("mouth_sock")), ("mouth__upper", g("upper_teeth_and_gums")), ("mouth__lower", g("lower_teeth_and_gums")), ("mouth__tongue", g("tongue"))):
    f = sel[quads].all(1); compact(nm, quads[f], uv[f], mouth_part)
# 눈: 눈알 중심에서 본 방향을 그대로 UV로 쓴다
for side in ("left", "right"):
    e = g(side + "_eye"); ins, ext = e & g("eye_interiors"), e & g("eye_exteriors")
    scl = r[ins & g("scleras")] if (ins & g("scleras")).any() else r[ins]
    A = np.c_[2 * scl, np.ones(len(scl))]; s = np.linalg.lstsq(A, (scl ** 2).sum(1), rcond=None)[0]
    c, R = s[:3], np.sqrt(s[3] + s[:3] @ s[:3])
    iris = r[ins & g("irises")]; ax = iris.mean(0) - c; ax /= np.linalg.norm(ax)
    rad = np.linalg.norm((iris - c) - np.outer((iris - c) @ ax, ax), axis=1).max()
    X = np.cross([0, 1, 0], ax); X /= np.linalg.norm(X); Y = np.cross(ax, X)
    print(side, "eye centre", c.round(4), "R", R.round(5), "iris", rad.round(5), "axis", ax.round(3))
    front = (r - c) @ ax > -.2 * R
    for nm, sel in (("eye", ins), ("cornea", ext)):
        q = quads[(sel & front)[quads].all(1)]
        p = r[q] - c
        compact(f"{nm}__{side}", q, np.stack([(p @ X) / R, (p @ Y) / R], -1) * .5 + .5)
SKIP = sys.argv[4].split(",") if len(sys.argv) > 4 else None
KEEP = {"cloth__shirt": 9000, "cloth__trousers": 6000, "cloth__vest": 7000, "cloth__apron": 6000, "cloth__gown": 9000, "cloth__skirt": 9000, "cloth__waistapron": 3600, "cloth__veil": 5500, "leather__shoes": 3600, "cloth__chemise": 1600, "cloth__cap": 5000, "steel__cuirass": 6500, "steel__mail": 4500, "steel__helm": 7000,
        "cloth__tunic": 3600, "cloth__hood": 5600, "cloth__shawl": 4200, "cloth__mask": 3000, "leather__pouch": 700, "cloth__satchel": 1000, "leather__satchelstrap": 500}   # 주민 옷의 삼각형 수


def lighten(name, z):
    """주름을 남기며 삼각형을 줄인다. UV의 이음매는 지킨다."""
    f = [list(dict.fromkeys(x)) for x in z["f"].tolist()]; n = sum(len(x) - 2 for x in f)
    if n <= KEEP.get(name, n): return z["v"], z["f"], z["uv"]
    me = bpy.data.meshes.new(name); me.from_pydata(z["v"].tolist(), [], f); keep = np.concatenate([[x.index(q) for q in dict.fromkeys(x)] for x in z["f"].tolist()]).astype(int); row = np.repeat(np.arange(len(f)), [len(x) for x in f])
    me.uv_layers.new(name="uv").data.foreach_set("uv", z["uv"][row, keep].astype(np.float32).ravel()); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    m = o.modifiers.new("dec", "DECIMATE"); m.ratio = KEEP[name] / n; m.use_collapse_triangulate = True; e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    p, t, u = np.zeros(len(e.vertices) * 3, np.float32), np.zeros(len(e.loops), np.int32), np.zeros(len(e.loops) * 2, np.float32); e.vertices.foreach_get("co", p); e.loops.foreach_get("vertex_index", t); e.uv_layers[0].data.foreach_get("uv", u); bpy.data.objects.remove(o)
    print(name, n, "->", len(t) // 3); t, u = t.reshape(-1, 3), u.reshape(-1, 3, 2).astype(float); return p.reshape(-1, 3).astype(float), t[:, [0, 1, 2, 2]], u[:, [0, 1, 2, 2]]


for f in sorted(glob.glob(f"{B}/part_*.npz")):   # 옷과 털
    z = np.load(f, allow_pickle=True); nm = os.path.basename(f)[5:-4]
    if SKIP is not None:
        if nm in SKIP: continue
        if "n" not in z: z = dict(zip(("v", "f", "uv"), lighten(nm, z)))
    parts.append([os.path.basename(f)[5:-4], z["v"], z["f"], z["uv"], z["n"] if "n" in z else None, z["c"] if "c" in z else np.zeros((len(z["v"]), 2)), z["root"] if "root" in z else z["v"]])

# 앞치마나 조끼에 늘 덮여 보이지 않는 옷은 뺀다. 남겨 두면 멀리서 모형이 간단해질 때 겉옷을 뚫고 나온다
P_ = {p[0]: p for p in parts}
near_ = cKDTree(v); arm_ = d["W"].astype(float).T[:, [any(w in str(n) for w in ("elbow", "hand")) for n in d["joints"]]].sum(1) > .3      # 소매는 팔을 들면 보이므로 숨기지 않는다
for over, unders, behind, back in (("cloth__tunic", ("cloth__shirt", "cloth__trousers"), True, 0.), ("cloth__vest", ("cloth__shirt", "cloth__trousers", "cloth__tunic"), True, 0.), ("steel__cuirass", ("cloth__shirt", "cloth__trousers"), True, 0.), ("steel__mail", ("cloth__shirt", "steel__cuirass"), True, 0.), ("cloth__apron", ("cloth__shirt", "cloth__vest", "cloth__trousers"), False, .018)):
    if over not in P_: continue
    ap = P_[over]; cover = BVHTree.FromPolygons([Vector(a) for a in ap[1]], [tuple(dict.fromkeys(f)) for f in ap[2].tolist()])
    for nm in unders:
        if nm not in P_: continue
        p, f = P_[nm][1], P_[nm][2]; n = normals(p, f); hid = np.zeros(len(p), bool)
        for i in range(len(p)):
            for w in (n[i], -n[i]):   # 천은 두 겹이라 안쪽 면도 바깥으로 쏜다
                out = w @ (p[i] - [0, p[i][1], .02]) > 0 if behind else w[2] > .15
                if out and cover.ray_cast(Vector(p[i] - w * .004), Vector(w), .03 if behind else .06)[0] is not None: hid[i] = True
            if not behind and n[i][2] > -.2 and all(cover.ray_cast(Vector(p[i] - [0, 0, .004]), Vector(q), .4)[0] is not None for q in ((0, 0, 1), (.35, 0, .94), (-.35, 0, .94))): hid[i] = True   # 앞과 비스듬한 쪽에서 모두 가린 자리
        if nm == "cloth__shirt": hid &= ~arm_[near_.query(p)[1]]
        p[hid] -= [0, 0, back]   # 남는 가장자리도 앞치마에서 물러난다
        a, b = f.ravel(), np.roll(f, 1, 1).ravel(); show = ~hid
        for _ in range(3):   # 가장자리는 넉넉히 남긴다
            s2 = show.copy(); np.logical_or.at(s2, a, show[b]); np.logical_or.at(s2, b, show[a]); show = s2
        keep = show[f].any(1); print(over, nm, "hidden faces", (~keep).sum(), "of", len(f)); P_[nm][2], P_[nm][3] = f[keep], P_[nm][3][keep]

if LONG:   # 두꺼운 모직은 가슴 아래에 달라붙지 않고 허리까지 곧게 내려온다
    p = P_["cloth__gown"][1]; ids = np.where(g("skin_exterior"))[0]; wl = d["W"].astype(float).T[ids][:, [any(w in n for w in ("arm", "elbow", "hand")) for n in JN]].sum(1)
    y0, y1 = P_["cloth__skirt"][1][:, 1].max() - .02, 1.27; on = (wl[cKDTree(v[ids]).query(p)[1]] < .3) & (p[:, 2] > .02) & (np.abs(p[:, 0]) < .17)
    gx, gy = np.linspace(-.17, .17, 35), np.linspace(y0, y1, 28); deep = np.full((35, 28), -1.); t = cKDTree(p[on][:, :2])
    for i, x in enumerate(gx):
        for j, y in enumerate(gy):
            near = t.query_ball_point([x, y], .014); deep[i, j] = p[on][near, 2].max() if near else p[on][t.query([x, y])[1], 2]
    hull = deep.copy()
    for i in range(35):   # 옆에서 본 윤곽의 볼록 껍질
        for a in range(28):
            for b in range(a + 2, 28): hull[i, a:b + 1] = np.maximum(hull[i, a:b + 1], np.linspace(deep[i, a], deep[i, b], b - a + 1))
    from scipy.ndimage import gaussian_filter, map_coordinates
    more = gaussian_filter(hull - deep, 1.2); w = np.clip((.17 - np.abs(p[:, 0])) / .05, 0, 1) * np.clip((p[:, 2] - .02) / .04, 0, 1)
    p[on, 2] += (map_coordinates(more, [(p[on, 0] + .17) / .34 * 34, (p[on, 1] - y0) / (y1 - y0) * 27], order=1, mode="constant") * w[on]) * .9; print("gown", more.max().round(3))

if TEAR:   # 들의 고블린은 주워 입은 옷이 해지고 찢어졌다
    from torn import tear, ragged
    joint = lambda n: rig["posed_joints"][JN.index(n)].astype(float)
    side = {n: (joint("left_" + n), joint("right_" + n)) for n in ("knee", "foot", "arm", "elbow")}

    def trousers(q):
        o = np.full(len(q), 9.)
        for k in (0, 1):
            knee, foot = side["knee"][k], side["foot"][k]; on = (q[:, 0] > 0) == (knee[0] > 0)
            down = np.clip((knee[1] - q[:, 1]) / (knee[1] - foot[1]), 0, 1); mid = knee + (foot - knee) * down[:, None]
            hem = foot[1] + (.10, .17)[k] + ragged(np.arctan2(q[:, 0] - mid[:, 0], q[:, 2] - mid[:, 2]), 3 + k, .11); o = np.where(on, q[:, 1] - hem, o)
        d = (q - (side["knee"][0] + [.01, .03, .06])) / [.034, .024, .05]; return np.minimum(o, (np.linalg.norm(d, axis=1) - 1 - .3 * np.sin(d[:, 0] * 7)) * .024)

    def cuffs(q):
        o = np.full(len(q), 9.)
        for k in (0, 1):
            top, low = side["arm"][k], side["elbow"][k]; ax = low - top; long = np.linalg.norm(ax); ax /= long; t = (q - top) @ ax; off = q - top - t[:, None] * ax
            u = np.cross(ax, [0, 0, 1.]); u /= np.linalg.norm(u); on = (np.abs(q[:, 0]) > np.abs(top[0]) + .01) & (np.linalg.norm(off, axis=1) < .13) & (t > long * .3)
            o = np.where(on, long * (.97, .80)[k] - ragged(np.arctan2(off @ np.cross(ax, u), off @ u), 13 + k, .07) - t, o)
        return o

if BARE:
    from torn import tear, ragged
    joint = lambda n: rig["posed_joints"][JN.index(n)].astype(float)
    def kilt(q):
        o = np.full(len(q), 9.)
        for k, s_ in enumerate(("left", "right")):
            knee, hip = joint(s_ + "_knee"), joint(s_ + "_leg"); on = (q[:, 0] > 0) == (knee[0] > 0); o = np.where(on, q[:, 1] - knee[1] - .02 - ragged(np.arctan2(q[:, 0] - knee[0], q[:, 2] - knee[2]), 31 + k, .17), o)
        return o
    tear(P_["cloth__trousers"], kilt)
if BEAST == "goblin_mason": tear(P_["cloth__trousers"], trousers); tear(P_["cloth__shirt"], cuffs)      # 일하느라 소매와 바짓단만 해졌다
if BEAST == "goblin":
    low = P_["cloth__vest"][1][:, 1].min()
    tear(P_["cloth__trousers"], trousers); tear(P_["cloth__shirt"], cuffs)
    tear(P_["cloth__vest"], lambda q: q[:, 1] - low - .012 - ragged(np.arctan2(q[:, 0], q[:, 2]), 21, .07))

AGE = (int(sys.argv[5]) if sys.argv[5].isdigit() else sys.argv[5]) if len(sys.argv) > 5 else 0
if AGE:   # 어른으로 다 입힌 다음에 통째로 아이나 고블린의 비율로 바꾼다
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import child
    warp = child.of(AGE, d, rig["posed_joints"].astype(float), JN, g); rig = {k: rig[k] for k in rig.files}
    for k in SHAPES: rig["d_" + k] = warp.turn(v, rig["d_" + k].astype(float))
    rig["posed_joints"] = warp(rig["posed_joints"]); v = warp(v)
    for p in parts:
        if p[0] in ("cloth__skirt", "cloth__waistapron"):       # 아이의 치마는 정강이까지만 온다
            top = P_["cloth__skirt"][1][:, 1].max(); p[1][:, 1] = top - (top - p[1][:, 1]) * .80
        p[1] = warp(p[1])
        if p[6].ndim == 2: p[6] = warp(p[6])
    if BEAST:      # 입술 밖으로 들쭉날쭉 솟은 이빨. 입 안의 이와 같은 재질을 쓴다
        lip = v[g("lower_lip_region") & g("skin_exterior")]
        high = v[g("upper_lip_region") & g("skin_exterior")]
        # [가운데에서 옆으로, 길이, 굵기, 아래에서 위로 솟는가]
        rows = ((.0300, .058, .0100, 1), (-.0290, .047, .0098, 1), (.0120, .012, .0050, 1), (-.0140, .015, .0052, 1), (-.0010, .010, .0045, 1), (.0205, .013, .0050, 0), (-.0200, .011, .0050, 0)) if BARE else ((.0235, .023, .0044, 1), (-.0225, .0185, .0042, 1), (.0135, .0105, .0030, 1), (-.0105, .0125, .0030, 1), (.0035, .0080, .0026, 1), (-.0185, .0085, .0027, 1), (.0300, .0110, .0030, 1),
                                                         (.0180, .0125, .0030, 0), (-.0160, .0145, .0031, 0), (.0080, .0085, .0025, 0), (-.0050, .0075, .0025, 0), (-.0285, .0110, .0029, 0))
        if BEAST == "goblin_old": rows = ((.0235, .017, .0042, 1), (-.0225, .007, .0046, 1), (.0135, .0060, .0028, 1), (-.0160, .0090, .0030, 0))      # 늙어서 한쪽 엄니가 부러졌다
        if BEAST == "goblin_trader": rows = ((.0225, .0105, .0032, 1), (-.0220, .0095, .0031, 1), (.0120, .0070, .0026, 0), (-.0110, .0065, .0026, 0))
        if BEAST == "goblin_mason": rows = ((.0250, .026, .0052, 1), (-.0240, .024, .0050, 1), (.0110, .0070, .0034, 1), (-.0120, .0065, .0034, 1))
        for k_, (side_, long, fat, rises) in enumerate(rows):
            if BARE: side_, long, fat = side_ * warp.head, long * warp.head, fat * warp.head
            sg, up, rim = np.sign(side_), 1 if rises else -1, lip if rises else high
            near = rim[np.abs(rim[:, 0] - side_) < (.007 if BARE else .0035)]; foot = near[np.argmax(up * near[:, 1] + near[:, 2])] - np.array([0, up * .0042, .0024 if rises else .0040]) * ((1 + fat * 130) if BARE else 1)
            t, a = np.linspace(0, 1, 7), np.arange(8) * np.pi / 4
            wide = fat * (1 - t ** 1.6) + .0003; bend = np.stack([(sg * (.30 if BARE else .16) * (long > .015) + .10 * np.sin(k_ * 2.4)) * long * t ** 2, up * long * t, .0030 * np.sin(np.pi * t * .8) * (1 if rises else .5)], 1)
            ring = (foot + bend)[:, None] + np.stack([np.cos(a), 0 * a, np.sin(a)], -1)[None] * wide[:, None, None]
            i, j = np.meshgrid(np.arange(6), np.arange(8), indexing="ij"); k = (j + 1) % 8
            f = np.stack([i * 8 + j, i * 8 + 8 + j, i * 8 + 8 + k, i * 8 + k], -1).reshape(-1, 4); f = f if rises else f[:, ::-1]
            parts.append([f"mouth__fang_{k_}", ring.reshape(-1, 3), f, np.zeros((len(f), 4, 2)), None, np.tile([1., 0.], (56, 1)), ring.reshape(-1, 3)])
        fangs = [p for p in parts if p[0].startswith("mouth__fang")]; parts = [p for p in parts if not p[0].startswith("mouth__fang")]; step = np.cumsum([0] + [len(p[1]) for p in fangs])
        parts.append(["mouth__fangs", np.concatenate([p[1] for p in fangs]), np.concatenate([p[2] + o for p, o in zip(fangs, step)]), np.concatenate([p[3] for p in fangs]), None, np.concatenate([p[5] for p in fangs]), np.concatenate([p[6] for p in fangs])])

# 가림: 반구로 쏜 빛줄기 가운데 막히지 않은 비율
SPARE = ("cloth__hood", "cloth__shawl", "cloth__satchel", "leather__satchelstrap")      # 두르지 않은 사람도 있어(game/city/crowd.gd) 다른 옷에 그늘을 남기지 않는다


def shelter(solid):
    off, VV, FF = 0, [], []
    for p in solid:
        VV.append(p[1]); FF.append(p[2] + off); off += len(p[1])
    return BVHTree.FromPolygons([Vector(a) for a in np.concatenate(VV)], [tuple(dict.fromkeys(f)) for a in FF for f in a.tolist()])


solid = [p for p in parts if not p[0].startswith(("hair", "cornea", "lash"))]
bvh = shelter([p for p in solid if p[0] not in SPARE]); full = shelter(solid) if any(p[0] in SPARE for p in solid) else bvh
rng = np.random.default_rng(0); k = 28
i = np.arange(k) + .5; ph = np.arccos(np.sqrt(1 - i / k)); th = np.pi * (1 + 5 ** .5) * i
H = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1)


W = d["W"].astype(float).T
PJ, PAR = rig["posed_joints"].astype(float), rig["parents"].astype(int); SKIRT = 8
waist = np.array([.02, 1.0, .015])   # 앞치마가 매달리는 허리
if AGE: waist = warp(waist[None])[0]
if LONG:
    top = P_["cloth__skirt"][1]; waist = np.array([top[:, 0].mean(), top[:, 1].max(), top[top[:, 1] > top[:, 1].max() - .05][:, 2].mean()])
if LONG or "cloth__apron" in P_:
    ang = np.arange(SKIRT) * 2 * np.pi / SKIRT
    PJ = np.r_[PJ, waist + np.stack([np.sin(ang) * .13, 0 * ang - .03, np.cos(ang) * .11], -1) * (warp.body if AGE else 1)]; PAR = np.r_[PAR, np.zeros(SKIRT, int)]; W = np.c_[W, np.zeros((len(W), SKIRT * 2))]
    fold = np.mean([PJ[JN.index(s + "_knee")][1] for s in ("left", "right")]) + .02 * (PJ[JN.index("head")][1] / 1.5)      # 앉으면 무릎에서 꺾여 내려오는 자락
    hem = PJ[-SKIRT:].copy(); hem[:, 1] = fold; PJ = np.r_[PJ, hem]; PAR = np.r_[PAR, 64 + np.arange(SKIRT)]
    JN = JN + [f"skirt_{i}" for i in range(SKIRT)] + [f"hem_{i}" for i in range(SKIRT)]
skin_ids = np.where(g("skin_exterior"))[0]; tree = cKDTree(v[skin_ids])
limb = np.array([any(w in n for w in ("arm", "elbow", "hand", "shoulder")) for n in JN]); legs = np.array([any(w in n for w in ("leg", "knee", "foot", "toe")) for n in JN])


trunk_ids = skin_ids[W[skin_ids][:, limb].sum(1) < .3]; trunk = cKDTree(v[trunk_ids])


def follow(q, k, t=(tree, skin_ids)):   # 가까운 살갗을 따라 움직이게 할 비율
    dist, i = t[0].query(q, k=k); w = 1 / (dist + .004) ** 2; return t[1][i], w / w.sum(1, keepdims=True)


def weights(name, src, f):
    if src.ndim == 1:
        return W[src]
    if name in ("cloth__cap", "cloth__hat", "leather__hatband", "steel__helm", "cloth__mask"):
        return np.eye(len(JN))[np.full(len(src), JN.index("head"))]
    if name.startswith(("wicker", "cloth__liner")):
        return np.eye(len(JN))[np.full(len(src), JN.index("left_elbow"))]
    if name in ("cloth__skirt", "cloth__waistapron", "hang"):   # 허리에서는 엉덩이를, 아래로 갈수록 둘레의 치마 뼈를 따른다
        o = np.zeros((len(src), len(JN))); down = np.clip((waist[1] - .03 - src[:, 1]) / .22, 0, 1); down = down * down * (3 - 2 * down); a = np.arctan2(src[:, 0] - waist[0], src[:, 2] - waist[2]) / (2 * np.pi) * SKIRT % SKIRT; k0 = a.astype(int) % SKIRT; q = a - a.astype(int); q = q * q * (3 - 2 * q)
        r_ = np.arange(len(src)); o[r_, 64 + k0] += down * (1 - q); o[r_, 64 + (k0 + 1) % SKIRT] += down * q; o[:, 0] = 1 - down
        bent = np.clip((fold + .05 - src[:, 1]) / .10, 0, 1); bent = (bent * bent * (3 - 2 * bent))[:, None]; o[:, 64 + SKIRT:64 + 2 * SKIRT] = o[:, 64:64 + SKIRT] * bent; o[:, 64:64 + SKIRT] *= 1 - bent
        return o
    if name in ("leather__pouch", "cloth__satchel"):   # 허리에 매달린 것은 엉덩이만 따른다
        return np.eye(len(JN))[np.zeros(len(src), int)]
    if name == "cloth__tunic":   # 웃옷 자락은 허리에서 엉덩이를, 아래로 갈수록 양쪽 허벅지를 나누어 따른다
        o = np.zeros((len(src), len(JN))); hip = PJ[JN.index("left_leg")]; mid = PJ[0][0]; k = np.clip((PJ[0][1] + .04 - src[:, 1]) / .26, 0, 1); k = k * k * (3 - 2 * k) * .92; q = np.clip((src[:, 0] - mid) / (2 * abs(hip[0] - mid) * 1.25) + .5, 0, 1); q = q * q * (3 - 2 * q)
        o[:, 0] = 1 - k; o[:, JN.index("left_leg")] = k * q; o[:, JN.index("right_leg")] = k * (1 - q); return o
    if name == "cloth__veil":
        o = np.zeros((len(src), len(JN))); nk = PJ[JN.index("neck")][1]; k = np.clip((src[:, 1] - nk + .02) / .16, 0, 1); k = k * k * (3 - 2 * k); o[:, JN.index("head")] = k; o[:, JN.index("spine_3")] = 1 - k
        return o
    armless = name in ("cloth__apron", "leather__straps", "cloth__trousers", "cloth__vest", "leather__buttons", "leather__belt", "steel__cuirass", "steel__buckle", "leather__satchelstrap")   # 옆에 늘어뜨린 손에 끌려가지 않게
    i, w = follow(src, 4 if name.startswith(("hair", "lash")) else 60, (trunk, trunk_ids) if armless else (tree, skin_ids))
    if not name.startswith(("hair", "lash")):   # 옆구리 천이 가까이 있는 팔에 끌려가지 않게, 같은 쪽을 보는 살갗만 따른다
        w = w * np.clip((vn[i] * normals(src, f)[:, None]).sum(-1), .0, 1) ** 2 + 1e-9; w /= w.sum(1, keepdims=True)
    o = (W[i] * w[..., None]).sum(1)
    if armless:
        o[:, limb] = 0; o[:, 3] += 1e-4
        if name == "cloth__apron":   # 앞치마 자락은 다리가 아니라 허리에 매달린다
            o[:, 0] += o[:, legs].sum(1); o[:, legs] = 0
    o /= o.sum(1, keepdims=True)
    if name.startswith(("cloth", "leather", "steel")):   # 이웃끼리 고르게 편다
        a, b = f.ravel(), np.roll(f, 1, 1).ravel(); M = coo_matrix((np.ones(len(a) * 2), (np.r_[a, b], np.r_[b, a])), (len(o), len(o))).tocsr(); M = diags(1 / np.maximum(np.asarray(M.sum(1)).ravel(), 1)) @ M
        for _ in range(30): o = .5 * o + .5 * (M @ o)
    if name == "cloth__apron":
        h = weights("hang", src, f); k = h[:, [0]]; o = o * k + h * (1 - k); o[:, 0] -= k[:, 0] * (1 - k[:, 0]); o = np.maximum(o, 0); o /= o.sum(1, keepdims=True)
    return o


def shapes(name, src):
    if name.startswith(("cloth", "steel", "leather__belt", "leather__shoes", "leather__straps", "leather__buttons", "leather__hatband", "skin_arms", "hair__head", "wicker")): return {}
    i, w = (None, None) if src.ndim == 1 else follow(src, 4)
    o = {k: rig["d_" + k][src] if src.ndim == 1 else (rig["d_" + k][i] * w[..., None]).sum(1) for k in SHAPES}
    return {k: a for k, a in o.items() if np.linalg.norm(a, axis=1).max() > .0004}


vn = normals(v, quads)
bpy.ops.wm.read_factory_settings(use_empty=True)
bl = lambda a: np.stack([a[..., 0], -a[..., 2], a[..., 1]], -1)
arm = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig")); bpy.context.scene.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
TALL = float(os.environ.get("TALL", 1))      # 다 만든 사람을 통째로 키우는 배율(make.tall)
for n, p in zip(JN, bl(PJ) * TALL):   # 뼈의 축을 모두 세상 축에 맞춰, 게임에서 돌리는 축이 헷갈리지 않게 한다
    b = arm.data.edit_bones.new(n); b.head = p; b.tail = p + [0, .03, 0]; b.roll = 0
for n, pj in zip(JN, PAR):
    if pj >= 0: arm.data.edit_bones[n].parent = arm.data.edit_bones[JN[pj]]
bpy.ops.object.mode_set(mode="OBJECT")
for name, p, f, fuv, n, c, src in parts:
    nn = normals(p, f) if n is None else n
    ao = np.ones(len(p))
    if not name.startswith(("cornea",)):
        step = max(1, len(p) // 30000)
        for a in range(0, len(p)):
            N = nn[a]; T = np.cross(N, [0, 0, 1.] if abs(N[2]) < .9 else [1., 0, 0]); T /= np.linalg.norm(T); BB = np.cross(N, T)
            D = H @ np.stack([T, BB, N]); o = Vector(p[a] + N * .0015); hit = 0
            for q in D:
                h = (full if name in SPARE else bvh).ray_cast(o, Vector(q), .35)
                if h[0] is not None:
                    hit += 1 - (h[3] / .35) ** .5 * .6
            ao[a] = 1 - hit / k
    if name == "hair__head": ao = np.maximum(ao, .55)       # 옷 위로 늘어진 머리가 새까맣게 뭉치지 않게 한다
    me = bpy.data.meshes.new(name)
    P = np.stack([p[:, 0], -p[:, 2], p[:, 1]], -1) * TALL
    me.from_pydata(P.tolist(), [], [list(dict.fromkeys(x)) for x in f.tolist()])
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    keep = np.concatenate([np.arange(f.shape[1]) if len(set(x)) == f.shape[1] else [j for j in range(f.shape[1]) if x[j] not in x[:j]] for x in f.tolist()]).astype(int)
    rowi = np.concatenate([[j] * len(set(x)) for j, x in enumerate(f.tolist())])
    me.uv_layers.new(name="uv").data.foreach_set("uv", fuv[rowi, keep].ravel())
    ca = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", np.c_[ao, c, np.ones(len(p))].astype(np.float32).ravel())
    me.normals_split_custom_set_from_vertices(np.stack([nn[:, 0], -nn[:, 2], nn[:, 1]], -1).tolist())
    m = bpy.data.materials.get(name.split("__")[0]) or bpy.data.materials.new(name.split("__")[0]); me.materials.append(m)
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); ob.parent = arm; ob.modifiers.new("Rig", "ARMATURE").object = arm
    o = weights(name, src, f)
    if name in sleeves.CLOTHS: o, _ = sleeves.fix(p, f, o, JN, PJ)
    if name == "cloth__shawl":
        under = next(q for q in parts if q[0] in ("cloth__gown", "cloth__shirt"))
        o = sleeves.drape(p, under[1], sleeves.fix(under[1], under[2], weights(under[0], under[6], under[2]), JN, PJ)[0])
    top = np.argsort(-o, 1)[:, :4]; tw = np.take_along_axis(o, top, 1); tw /= tw.sum(1, keepdims=True)
    for j in np.unique(top[tw > .004]):
        vg = ob.vertex_groups.new(name=JN[j]); hit = (top == j) & (tw > .004); i = np.where(hit.any(1))[0]
        for a, w in zip(i.tolist(), (tw * hit).sum(1)[i].tolist()): vg.add([a], w, "REPLACE")
    sh = shapes(name, src)
    if sh:
        ob.shape_key_add(name="Basis")
        for sk, a in sh.items():
            key = ob.shape_key_add(name=sk, from_mix=False); key.data.foreach_set("co", (P + bl(a) * TALL).astype(np.float32).ravel())
    print("   shapes ao", list(sh))
    print(name, len(p), len(f), "ao", ao.mean().round(2))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_normals=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_materials="EXPORT", export_animations=False, export_skins=True, export_morph=True, export_morph_normal=False, export_def_bones=False, export_influence_nb=4)

import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from split import split
split(OUT)   # 표정에 안 움직이는 머리 뒤쪽을 떼어 용량을 줄인다
