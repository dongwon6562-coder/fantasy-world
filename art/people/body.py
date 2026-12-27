"""사람의 맨몸 만들기. Google GNM(Apache-2.0)의 통계 모형에서 얼굴과 체격을 고른다.

python body.py <GNM 저장소> <faces.npz> <출력.npz> [baker|neighbor|innkeeper|주민.json]
좌표는 GNM 그대로(미터, y가 위, 얼굴은 +z).
"""
import json
import sys
import numpy as np
from scipy.spatial import cKDTree
sys.path.insert(0, sys.argv[1])
from gnm.shape import gnm_numpy as g, gnm_utils  # noqa: E402
sys.path.insert(1, __file__.rsplit("/", 1)[0])
import bones  # noqa: E402

# 사람마다 다른 것. mix: 섞을 얼굴 표본 {번호: 비율}, body: 살집과 남녀 체형 등, pose: 뼈마다의 회전(도)
FINGERS = {"left": (14, 18, 22, 26), "right": (14, 18, 22, 26)}
PEOPLE = {
    "baker": dict(  # 한 다리에 무게를 싣고 편하게 선 자세
        mix={1: .62, 14: .50}, body=(1.25, -1.25, .8), seed=3, smile=1.0, fingers=FINGERS,
        pose=dict(left_arm=(8, 6, -31), right_arm=(4, -10, 27), left_elbow=(-16, -20, -5), right_elbow=(-46, 26, 10), left_hand=(0, 0, -6), right_hand=(-6, 0, 8),
                  hips=(0, 0, 2.5), spine_1=(1, 2, -2.5), spine_2=(1.5, 2, -2), spine_3=(1, 1, -.5), neck=(1, 4, 1.5), head=(1.5, 6, 3.5),
                  left_leg=(-7, 6, 1.5), left_knee=(9, 0, 0), left_foot=(-2, 0, -3), right_leg=(0, -4, -1.5), right_foot=(0, 0, -1))),
    "neighbor": dict(  # 걷기 좋게 곧게 선 자세. 왼팔에는 바구니를 건다
        mix={13: .84, 2: .22}, body=(.05, 1.1, -.2), seed=8, smile=.8, fingers={"left": (30, 34, 36, 38), "right": (16, 20, 24, 28)},
        pose=dict(left_arm=(6, 4, -31), right_arm=(4, -4, 34), left_elbow=(-80, -52, 0), right_elbow=(-15, 12, 4), left_hand=(-6, 0, -8), right_hand=(0, 0, 6),
                  left_leg=(0, 2, -4.5), right_leg=(0, -2, 4.5), left_foot=(0, 0, 4.5), right_foot=(0, 0, -4.5))),
    "innkeeper": dict(  # 야윈 노인. 왼쪽 무릎이 성치 않아 오른 다리에 무게를 싣는다
        mix={10: .66, 17: .46}, body=(-.55, -1.15, 1.0), seed=21, smile=.55, fingers={"left": (16, 20, 24, 28), "right": (18, 22, 26, 30)},
        pose=dict(left_arm=(6, 4, -33), right_arm=(6, -6, 33), left_elbow=(-22, -18, -4), right_elbow=(-24, 18, 5), left_hand=(0, 0, -5), right_hand=(-2, 0, 6),
                  hips=(0, 0, -2), spine_1=(1.5, 0, 1.8), spine_2=(2.5, 0, 1.2), spine_3=(3, 0, .5), neck=(3, -2, -.5), head=(-3, -3, -1),
                  right_leg=(-1, -3, 1), right_foot=(0, 0, 1), left_leg=(-6, 8, -2), left_knee=(9, 0, 0), left_foot=(-3, 0, 4))),
}
# 도구로 만드는 주민의 선 자세. 두 팔을 편하게 내린다. 남자는 발을 조금 벌리고, 노인은 등이 굽었다
_ARMS = dict(left_arm=(6, 4, -32), right_arm=(6, -4, 32), left_elbow=(-20, -16, -4), right_elbow=(-20, 16, 4), left_hand=(0, 0, -5), right_hand=(0, 0, 5))
STANDS = {
    "man": dict(_ARMS, left_leg=(-1, 5, -3.6), left_foot=(1, 0, 3.6), right_leg=(-1, -5, 3.6), right_foot=(1, 0, -3.6), spine_2=(1, 0, 0)),
    "woman": dict(_ARMS, left_leg=(0, 2, -5.6), right_leg=(0, -2, 5.6), left_foot=(0, 0, 5.6), right_foot=(0, 0, -5.6)),
    "goblin": dict(left_arm=(16, 10, -34), right_arm=(16, -10, 34), left_elbow=(-34, -22, -4), right_elbow=(-34, 22, 4), left_hand=(0, 0, -5), right_hand=(0, 0, 5),
                   hips=(6, 0, 0), spine_1=(8, 0, 0), spine_2=(10, 0, 0), spine_3=(9, 0, 0), neck=(-6, 0, 0), head=(-20, 0, 0),
                   left_leg=(-26, 10, -7), left_knee=(36, 0, 0), left_foot=(-16, 0, 5), right_leg=(-26, -10, 7), right_knee=(36, 0, 0), right_foot=(-16, 0, -5)),
    "troll": dict(left_arm=(20, 8, -26), right_arm=(20, -8, 26), left_elbow=(-26, -26, -4), right_elbow=(-26, 26, 4), left_hand=(0, 0, -4), right_hand=(0, 0, 4),
                  hips=(4, 0, 0), spine_1=(8, 0, 0), spine_2=(14, 0, 0), spine_3=(14, 0, 0), neck=(4, 0, 0), head=(-36, 0, 0),
                  left_leg=(-22, 12, 0), left_knee=(28, 0, 0), left_foot=(-10, 0, 0), right_leg=(-22, -12, 0), right_knee=(28, 0, 0), right_foot=(-10, 0, 0)),
    "old": dict(_ARMS, left_leg=(0, 2, -5.6), right_leg=(0, -2, 5.6), left_foot=(0, 0, 5.6), right_foot=(0, 0, -5.6), spine_1=(4, 0, 0), spine_2=(8, 0, 0), spine_3=(9, 0, 0), neck=(-4, 0, 0), head=(-11, 0, 0)),
}


def resident(path):
    """주민 한 사람의 글(game/people/residents/*.json)을 위의 표와 같은 꼴로 바꾼다."""
    m = json.load(open(path, encoding="utf-8"))["make"]
    f = (18, 22, 26, 30)
    return dict(mix={int(i): k for i, k in m["face"].items()}, bones=m.get("bones", {}), vary=m.get("vary", False), body=m["body"], seed=m["seed"], smile=m["smile"], fingers={"left": f, "right": f}, pose=STANDS[m["stand"]])


WHO = sys.argv[4] if len(sys.argv) > 4 else "baker"
ME = resident(WHO) if WHO.endswith(".json") else PEOPLE[WHO]

V4 = g.GNMMajorVersion.V4
body = g.GNM.from_remote(version=V4, variant=g.GNMVariant.BODY)
head = g.GNM.from_remote(version=V4, variant=g.GNMVariant.HEAD)
ix = gnm_utils.region_to_component_indices_map(gnm_utils.BasisType.IDENTITY, body)
hv = np.asarray(body.vertex_group_indices("head"))

# 얼굴: 표본 두 개를 섞어 세상에 없는 한 사람을 만든다
I = np.load(sys.argv[2])["I"]
LM = [l.split() for l in open(sys.argv[1] + "/gnm/shape/data/landmarks/head_sparse_68.txt")]
LM = [l for l in LM if len(l) >= 6]
self_ = sum(I[i] * k for i, k in ME["mix"].items())
SCULPT = bones.Sculptor(head, LM, gnm_utils.region_to_component_indices_map(gnm_utils.BasisType.IDENTITY, head)["head"])
if ME.get("bones"):
    self_ = self_ + SCULPT.solve(ME["bones"])
target = np.asarray(head(identity=self_.astype(np.float32)), float)
# 머리 모형과 몸 모형은 점의 순서가 다르다. 기본형을 겹쳐 놓고 움직인 양을 옮긴다
ht = np.asarray(head.template_vertex_positions, float)
bt = np.asarray(body.template_vertex_positions, float)
shift = bt[body.vertex_group_indices("irises")].mean(0) - ht[head.vertex_group_indices("irises")].mean(0)
dist, near = cKDTree(ht + shift).query(bt[hv], k=6)
iw = 1 / (dist + 1e-6) ** 2
carry = lambda moved: (moved[near] * (iw / iw.sum(1, keepdims=True))[..., None]).sum(1)
target = bt[hv] - shift + carry(target - ht)

idn = np.zeros(body.identity_dim, np.float32)
idn[ix["body"][0]], idn[ix["body"][1]], idn[ix["body"][2]] = ME["body"]   # 살집, 남자(-)와 여자(+) 체형, 키와 비율
idn[ix["skel"]] = np.random.default_rng(ME["seed"]).standard_normal(len(ix["skel"])).astype(np.float32) * .25 @ body.skeletal_pca_mapping
base = np.asarray(body(identity=idn), float)


def similarity(a, b, w):
    ma, mb = (a * w).sum(0) / w.sum(), (b * w).sum(0) / w.sum()
    u, s, vt = np.linalg.svd(((a - ma) * w).T @ (b - mb))
    d = np.diag([1, 1, np.sign(np.linalg.det(u @ vt))])
    r = u @ d @ vt
    k = (s * np.diag(d)).sum() / (((a - ma) ** 2) * w).sum()
    return (lambda x: (x - ma) @ r * k + mb), k


# 목 아래는 몸을, 얼굴은 표본을 따른다
y = base[hv, 1]
jp = np.asarray(body.template_joint_positions)
neck = base[hv, 1].max() - .268
w = np.clip((y - neck) / .07, 0, 1)[:, None]
w = w * w * (3 - 2 * w)
f, k = similarity(target, base[hv], w + 1e-6)
print("scale head->body", k)
fitted = f(target)
v = base.copy()
v[hv] += (fitted - base[hv]) * w
VARY = {}      # 같은 얼굴이라도 도시에서는 사람마다 조금씩 다르다(game/city/crowd_body.gd). 눈은 제자리에 둔다
for nm, want in bones.VARY.items() if ME.get("vary") else ():
    d_ = np.asarray(head(identity=(self_ + SCULPT.solve(want)).astype(np.float32)), float) - np.asarray(head(identity=self_.astype(np.float32)), float)
    d_ = (f(target + carry(d_)) - fitted) * w
    size = np.clip((np.linalg.norm(d_, axis=1, keepdims=True) * 1000 - .25) / .9, 0, 1)      # 조금만 움직이는 뒤통수와 목은 가만히 둔다(표정마다 점을 모두 저장하기 때문이다)
    size = size * np.clip((fitted[:, 2:] - fitted[:, 2].mean() - .004) / .036, 0, 1)          # 귀 뒤와 목은 모자와 옷깃이 맞닿아 있다
    for eye in ("left_eye", "right_eye"):
        size = size * np.clip((np.linalg.norm(fitted - fitted[np.asarray(body.vertex_group(eye))[hv] > .5].mean(0), axis=1, keepdims=True) - .017) / .012, 0, 1)
    VARY[nm] = np.zeros_like(v); VARY[nm][hv] = d_ * size * size * (3 - 2 * size)

# 표정과 자세는 GNM의 뼈대로 준다. 정체성 차이는 휴식 자세에서 더해 둔다
delta = v - base
# 입을 다문 옅은 미소: 표정 공간 안에서 입꼬리와 눈꺼풀이 원하는 자리로 가는 가장 자연스러운 조합을 푼다
h2b = cKDTree(bt).query(ht + shift)[1]
EB = np.asarray(body.expression_basis, float)
en = [str(n) for n in body.expression_names]


def move(region, targets, sigma=.0006, rows=(), extra=()):
    """targets: {얼굴점: (dx, dy, dz) mm}, rows: 두 점의 간격을 지키는 조건, extra: (점, 점, mm 벡터) 간격을 이만큼 바꾼다."""
    c = [i for i, n in enumerate(en) if n.startswith(region)]
    J = {k: sum(EB[c][:, h2b[int(LM[k][2 * j])]] * float(LM[k][2 * j + 1]) for j in range(3)) for k in range(68)}
    A, y = [], []
    for k, t in targets.items():
        for a in range(3):
            if t[a] is not None:
                A.append(J[k][:, a]); y.append(t[a] / 1000)
    for i, j, gap in rows:
        for a in range(3):
            A.append((J[i] - J[j])[:, a] * 2); y.append(gap / 500 if a == 1 else 0)
    for i, j, gap in extra:
        for a in range(3):
            A.append((J[i] - J[j])[:, a] * 2); y.append(gap[a] / 500)
    A, y = np.array(A) / sigma, np.array(y) / sigma
    x = np.linalg.solve(A.T @ A + np.eye(len(c)), A.T @ y)
    e = np.zeros(len(en), np.float32); e[c] = x
    print(region, "size", np.abs(x).max().round(2), "miss mm", np.abs(A @ x - y).max() * sigma * 1000)
    return e


lips = [(61, 67, 0), (62, 66, 0), (63, 65, 0)]


def smile(k):
    return move("lower_face", {48: (-6 * k, 5.5 * k, -2.5 * k), 54: (6 * k, 5.0 * k, -2.5 * k), 33: (0, .4 * k, 0), 8: (0, 0, 0), 62: (0, -.3, -.6 * k)}, rows=lips)


def lids(up, low):
    return move("left_eye", {i: (0, up if i in (37, 38, 43, 44) else low, 0) for i in (37, 38, 40, 41, 43, 44, 46, 47)}) \
        + move("right_eye", {i: (0, up if i in (37, 38, 43, 44) else low, 0) for i in (37, 38, 40, 41, 43, 44, 46, 47)}) * 1.0


names = list(body.joint_names)
rot = np.zeros((body.num_joints, 3), np.float32)


def world(n, axis_angle):
    rot[names.index(n)] = axis_angle


s = np.pi / 180
for n, turn in ME["pose"].items():
    world(n, tuple(t * s for t in turn))
for side, q in (("left", 1), ("right", -1)):
    for fi, c in zip(("index", "middle", "ring", "pinky"), ME["fingers"][side]):
        for j in (1, 2, 3):
            world(f"{side}_hand_{fi}_{j}", (0, 0, -q * c * s))
CALM = smile(ME["smile"]) + lids(1.5, .4)   # 평소 얼굴
local = np.asarray(body.world_aligned_to_bone_aligned_rotations(rot))
body.template_vertex_positions = np.asarray(body.template_vertex_positions) + delta.astype(np.float32)
out = {}
for nm, ex in (("neutral", np.zeros(len(en), np.float32)), ("smile", CALM), ("smile2", smile(1.5) + lids(.9, .9))):
    out[nm] = np.asarray(body(identity=idn, expression=ex, rotations=local))
low = out["smile"][:, 1].min()
for a in out.values():
    a[:, 1] -= low
rest = np.asarray(body(identity=idn))
W = np.asarray(body.skinning_weights)
np.save(sys.argv[3].replace("body.npz", "joints.npy"), np.asarray(body.joint_positions_bind_pose(idn[None]))[0])
np.savez(sys.argv[3], rest=rest, W=W, joints=np.array(names), quads=body.quads, uv=body.quad_uvs_udim, tile=body.quad_udim_tiles,
         idn=idn, local=local, **{"v_" + k: v for k, v in out.items()},
         **{"g_" + n: np.asarray(body.vertex_group(n)) for n in body.vertex_group_names})
print("height", rest[:, 1].max(), W.shape)

# 움직임에 쓸 뼈대와 표정. 표정은 평소 얼굴에서 움직이는 양으로 적는다
low_y = np.array([0, low, 0])
T = np.asarray(body.joint_transforms_world(np.asarray(body.joint_positions_bind_pose(idn[None]))[0], local.astype(np.float32), np.zeros(3, np.float32)))
posed = T[:, :3, 3] - low_y
calm_rest = np.asarray(body(identity=idn, expression=CALM))
at = lambda k: sum(calm_rest[h2b[int(LM[k][2 * j])]] * float(LM[k][2 * j + 1]) for j in range(3))
mm = lambda i, j: (at(i) - at(j)) * 1000


def blink(side):
    pairs = {"left": ((43, 47), (44, 46)), "right": ((37, 41), (38, 40))}[side]
    other = {"left": (42, 45), "right": (36, 39)}[side]
    return move(side + "_eye", {**{b: (0, 1.0, 0) for _, b in pairs}, **{k: (0, 0, 0) for k in other}}, sigma=.0003, extra=[(a, b, -mm(a, b) + (0, -.3, 0)) for a, b in pairs])


def mouth(corner, drop, up, forward, jaw):
    """입술 모양: 입꼬리, 아랫입술, 윗입술, 내밀기, 턱(mm)."""
    x, y = corner
    return move("lower_face", {48: (-x, y, forward * .3), 54: (x, y, forward * .3), 57: (0, -drop, forward), 66: (0, -drop, forward), 65: (0, -drop * .85, forward), 67: (0, -drop * .85, forward),
                               51: (0, up, forward), 62: (0, up, forward), 61: (0, up * .8, forward), 63: (0, up * .8, forward), 8: (0, -jaw, -jaw * .25), 33: (0, 0, 0)})


SHAPES = {"blink_l": blink("left"), "blink_r": blink("right"), "open": mouth((-1.5, -2), 12, .8, 0, 11), "wide": mouth((3, .5), 4.5, 1.0, -.5, 3),
          "round": mouth((-7, -.5), 5, 1.0, 4.5, 4), "grin": smile(1.0) + mouth((2, 1.5), 1.5, 1.2, -.5, 1) + lids(-1.2, 1.4)}


def brows(inner, middle, outer, squeeze, up, low):
    """눈썹의 안쪽, 가운데, 바깥쪽을 올리고(mm), squeeze만큼 가운데로 모은다. up, low는 위아래 눈꺼풀"""
    e = 0
    for side, points, lid in (("left_eye", (26, 25, 24, 23, 22), ((43, 44), (46, 47))), ("right_eye", (17, 18, 19, 20, 21), ((37, 38), (40, 41)))):
        q = 1 if side == "left_eye" else -1
        rise = np.interp(np.linspace(0, 1, 5), [0, .5, 1], [outer, middle, inner])
        e = e + move(side, {**{k: (-q * squeeze * t ** 2, r, None) for k, r, t in zip(points, rise, np.linspace(0, 1, 5))}, **{k: (0, up, None) for k in lid[0]}, **{k: (0, low, None) for k in lid[1]}}, sigma=.0004)
    return e


# 마음에 따라 짓는 표정. glad 크게 웃음, lift 눈썹을 올려 놀람, knit 눈썹을 찌푸림, sour 입꼬리를 내려 꾹 다묾, worry 눈썹 안쪽만 올려 걱정하거나 슬퍼함
SHAPES |= {"glad": mouth((6.5, 6.5), 5.5, 2.6, -1.5, 5) + brows(.6, .8, .6, 0, -1.9, 2.4), "lift": brows(4.6, 5.2, 4.2, 0, 1.5, -.3),
           "knit": brows(-3.6, -2.6, .4, 2.6, -1.1, .9), "sour": move("lower_face", {48: (1, -4.2, -.5), 54: (-1, -4.2, -.5), 57: (0, .9, .6), 8: (0, .5, .5), 33: (0, 0, 0), 51: (0, -.3, -.2)}, rows=lips),
           "worry": brows(4.4, 1.0, -1.8, 2.0, -.7, .5)}
rig = {"posed_joints": posed, "parents": np.asarray(body.joint_parent_indices)}
for nm, ex in SHAPES.items():
    p = np.asarray(body(identity=idn, expression=CALM + ex, rotations=local)); p[:, 1] -= low
    rig["d_" + nm] = p - out["smile"]
    print(nm, "max mm", np.linalg.norm(rig["d_" + nm], axis=1).max() * 1000)
still = np.asarray(body.template_vertex_positions).copy()
for nm, moved in VARY.items():
    body.template_vertex_positions = still + moved.astype(np.float32)
    p = np.asarray(body(identity=idn, expression=CALM, rotations=local)); p[:, 1] -= low
    rig["d_" + nm] = p - out["smile"]
    print(nm, "max mm", np.linalg.norm(rig["d_" + nm], axis=1).max() * 1000)
body.template_vertex_positions = still
np.savez(sys.argv[3].replace("body.npz", "rig.npz"), **rig)

if WHO.endswith(".json"):   # 게임이 알아야 할 자리: 두 눈 사이, 고개가 향한 쪽, 가운데에서 발까지
    hd = np.asarray(body.vertex_group("head")) > .5
    p, q = rest[hd] - rest[hd].mean(0), out["smile"][hd] - out["smile"][hd].mean(0)
    U_, _, Vt = np.linalg.svd(p.T @ q)
    front = np.array([0, 0, 1.]) @ (U_ @ np.diag([1, 1, np.sign(np.linalg.det(U_ @ Vt))]) @ Vt)
    irises = out["smile"][np.asarray(body.vertex_group("irises")) > .5]
    feet = posed[[names.index("left_foot"), names.index("right_foot")]]
    eye, tall = irises.mean(0), float(out["smile"][:, 1].max())
    age = json.load(open(WHO, encoding="utf-8"))["make"].get("child")
    if age:                 # 아이는 build.py가 마지막에 비율을 바꾼다. 게임에는 바뀐 뒤의 자리를 적는다
        import child
        z = np.load(sys.argv[3])
        warp = child.of(age, z, posed, names, lambda n: z["g_" + n] > .5)
        eye, feet, tall = warp(eye[None])[0], warp(feet), float(warp(out["smile"])[:, 1].max())
    json.dump(dict(eyes=eye.round(4).tolist(), face=[round(float(np.degrees(np.arctan2(front[0], front[2]))), 2), round(float(np.degrees(-np.arcsin(front[1]))), 2)],
                   stance=round(float(abs(feet[0, 0] - feet[1, 0]) / 2), 4), height=round(tall, 3)), open(sys.argv[3].replace("body.npz", "measure.json"), "w"))
