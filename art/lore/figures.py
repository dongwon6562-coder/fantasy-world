"""벽화에 새길 사람과 고블린과 트롤을 세운다. 게임의 몸을 자세만 바꾸어 세모꼴 덩어리로 적어 둔다.

python figures.py [이름...]      bv로 돌린다. /root/build/relief/<이름>.npy (n, 3, 3). x 오른쪽, y 위, z 보는 쪽
"""
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.join(HERE, "../../game/people/models")
OUT = os.environ.get("OUT_DIR", "/root/build") + "/relief"
SKIP = ("cornea", "lash", "mouth__sock", "mouth__tongue", "Icosphere")


def V(x, y, z):
    """몸의 왼쪽, 위, 앞을 블렌더의 축으로"""
    return Vector((x, -z, y))


class Body:
    def __init__(self, name):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=f"{MODELS}/{name}.glb")
        self.rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
        self.bones = self.rig.pose.bones

    def turn(self, bone, q):
        b = self.bones[bone]
        h = b.head.copy()
        b.matrix = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ b.matrix
        bpy.context.view_layer.update()

    def aim(self, bone, child, way):
        now = self.bones[child].head - self.bones[bone].head
        self.turn(bone, now.rotation_difference(V(*way)))

    def arm(self, side, upper, lower, hand=None):
        self.aim(f"{side}_arm", f"{side}_elbow", upper)
        self.aim(f"{side}_elbow", f"{side}_hand", lower)
        self.aim(f"{side}_hand", f"{side}_hand_middle_1", hand or lower)

    def reach(self, side, spot, elbow=(.5, -1, -.2)):
        """손이 spot(왼쪽, 위, 앞)에 닿게 팔을 굽힌다"""
        b = self.bones
        o, e, h = b[f"{side}_arm"].head.copy(), b[f"{side}_elbow"].head.copy(), b[f"{side}_hand"].head.copy()
        a, c = (e - o).length, (h - e).length
        to = V(*spot) - o
        far = min(to.length, (a + c) * .995)
        to.normalize()
        k = (a * a + far * far - c * c) / (2 * a * far)
        side_way = V(elbow[0] * (1 if side == "left" else -1), elbow[1], elbow[2])
        side_way = (side_way - to * side_way.dot(to)).normalized()
        up = to * k + side_way * np.sqrt(max(1 - k * k, 0))
        self.turn(f"{side}_arm", (e - o).rotation_difference(up))
        e, h = b[f"{side}_elbow"].head.copy(), b[f"{side}_hand"].head.copy()
        self.turn(f"{side}_elbow", (h - e).rotation_difference(o + to * far - e))

    def leg(self, side, upper, lower):
        self.aim(f"{side}_leg", f"{side}_knee", upper)
        self.aim(f"{side}_knee", f"{side}_foot", lower)

    def bend(self, forward=0.0, side=0.0, twist=0.0, head=(0.0, 0.0, 0.0)):
        """윗몸을 앞으로, 옆으로, 비틀어(도)"""
        for b in ("spine_1", "spine_2", "spine_3"):
            self.turn(b, Quaternion(V(1, 0, 0), np.radians(forward / 3)) @ Quaternion(V(0, 0, 1), np.radians(side / 3)) @ Quaternion(V(0, 1, 0), np.radians(twist / 3)))
        for b in ("neck", "head"):
            self.turn(b, Quaternion(V(1, 0, 0), np.radians(head[0] / 2)) @ Quaternion(V(0, 1, 0), np.radians(head[1] / 2)) @ Quaternion(V(0, 0, 1), np.radians(head[2] / 2)))

    def curl(self, side, much=60):
        b = self.bones
        o = b[f"{side}_hand"].head
        axis = (b[f"{side}_hand_index_1"].head - b[f"{side}_hand_pinky_1"].head).normalized()
        if side == "right":
            axis = -axis
        for f in ("index", "middle", "ring", "pinky"):
            for k in (1, 2, 3):
                self.turn(f"{side}_hand_{f}_{k}", Quaternion(axis, np.radians(much * (.8 if k == 3 else 1))))

    def at(self, bone):
        p = self.bones[bone].head
        return np.array([p.x, p.z, -p.y])

    def soup(self, skip=()):
        deps = bpy.context.evaluated_depsgraph_get()
        out = []
        for o in bpy.data.objects:
            if o.type != "MESH" or o.name.startswith(SKIP + tuple(skip)):
                continue
            e = o.evaluated_get(deps)
            m = e.to_mesh()
            m.calc_loop_triangles()
            v = np.empty(len(m.vertices) * 3, np.float32)
            m.vertices.foreach_get("co", v)
            v = v.reshape(-1, 3) @ np.array(o.matrix_world.to_3x3()).T + np.array(o.matrix_world.translation)
            t = np.empty(len(m.loop_triangles) * 3, np.int32)
            m.loop_triangles.foreach_get("vertices", t)
            out.append(v[t.reshape(-1, 3)])
        p = np.concatenate(out)
        return np.stack([p[..., 0], p[..., 2], -p[..., 1]], -1).astype(np.float32)


def horns(b, size=.16, spread=.6):
    """이마 옆에서 돋아 뒤로 굽은 뿔 한 쌍"""
    head, neck = b.at("head"), b.at("neck")
    up = (head - neck) / np.linalg.norm(head - neck)
    eye = (b.at("left_eye") + b.at("right_eye")) / 2
    left = b.at("left_eye") - b.at("right_eye")
    gap = np.linalg.norm(left)
    left /= gap
    front = np.cross(left, up)
    out = []
    for s in (-1, 1):
        k = np.linspace(0, 1, 22)
        a = k * 3.6
        o = eye + up * gap * 1.05 + left * s * gap * .95 - front * gap * .55
        c = [o + left * s * size * (spread * q + .1 * np.sin(w)) + up * size * (np.sin(w) * .95) + front * size * (-(1 - np.cos(w)) * .85) for q, w in zip(k, a)]
        c = np.array(c)
        r = size * .27 * (1 - k * .86) * (1 + .10 * np.sin(k * 60))
        ring = np.linspace(0, 2 * np.pi, 11)
        d = np.gradient(c, axis=0)
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        n1 = np.cross(d, left)
        n1 /= np.linalg.norm(n1, axis=1, keepdims=True)
        n2 = np.cross(d, n1)
        p = c[:, None] + r[:, None, None] * (np.cos(ring)[None, :, None] * n1[:, None] + np.sin(ring)[None, :, None] * n2[:, None])
        q = np.stack([p[:-1, :-1], p[:-1, 1:], p[1:, 1:], p[1:, :-1]], 2).reshape(-1, 4, 3)
        out += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
    return np.concatenate(out).astype(np.float32)


def lifter():              # 돌의 왼쪽을 받쳐 든 사람
    b = Body("fritz")
    b.bend(6, 0, 0, (-14, 0, 0))
    b.leg("left", (.10, -1, .35), (.0, -1, -.25))
    b.leg("right", (-.12, -1, -.25), (0, -1, -.45))
    for s, k in (("left", 1), ("right", -1)):
        b.reach(s, (.17 * k, 1.40, .44), (.6, -.6, .5))
        b.aim(f"{s}_hand", f"{s}_hand_middle_1", (0, .75, .65))
    return b.soup()


def goblin_lifter():       # 오른쪽을 받친 고블린
    b = Body("goblin")
    b.bend(4, 0, 0, (-20, 0, 0))
    b.leg("left", (.15, -1, .40), (.02, -1, -.30))
    b.leg("right", (-.15, -1, -.20), (0, -1, -.45))
    for s, k in (("left", 1), ("right", -1)):
        b.reach(s, (.16 * k, 1.36, .30), (.7, .2, .6))
        b.aim(f"{s}_hand", f"{s}_hand_middle_1", (0, .8, .6))
    return np.concatenate([b.soup(), horns(b, .13)])


def troll_carrier():       # 어깨에 돌을 멘 트롤
    b = Body("troll")
    b.bend(12, 4, 0, (-6, 20, 0))
    b.arm("left", (.55, .55, .35), (-.55, .75, .15))
    b.arm("right", (-.45, -.75, .35), (.05, -.6, .8))
    b.leg("left", (.22, -1, .35), (.0, -1, -.2))
    b.leg("right", (-.28, -1, -.15), (-.05, -1, -.35))
    return b.soup()


def pointer():             # 손을 들어 자리를 가리키는 여자
    b = Body("helga")
    b.bend(-3, 0, 8, (-8, 10, 0))
    b.arm("left", (.80, .25, .45), (.85, .45, .35))
    b.arm("right", (-.30, -.9, .1), (.45, -.35, .75))
    b.curl("right", 30)
    return b.soup()


def carver():              # 무릎 꿇고 돌을 쪼는 고블린
    b = Body("goblin")
    b.bend(22, 0, 0, (8, 0, 0))
    b.leg("left", (.12, -.25, 1), (.0, -1, -.05))
    b.leg("right", (-.12, -1, .1), (0, -.12, -1))
    b.arm("left", (.25, -.5, .8), (-.25, -.1, 1))
    b.arm("right", (-.55, .3, .5), (.1, .95, .5))
    b.curl("left", 70)
    b.curl("right", 70)
    return b.soup()


def cup(b, side, r=.045, h=.12):
    o = (b.at(f"{side}_hand_middle_2") + b.at(f"{side}_hand_thumb_2")) / 2
    return can(o + (0, -.02, 0), r, h, 1.18)


def can(o, r, h, flare=1.0, n=20):
    a = np.linspace(0, 2 * np.pi, n + 1)
    lo, hi = [np.stack([np.cos(a) * k + o[0], np.full(n + 1, o[1] + y), np.sin(a) * k + o[2]], -1) for k, y in ((r, 0), (r * flare, h))]
    top = np.broadcast_to(np.array(o) + (0, h, 0), (n, 3))
    return np.concatenate([np.stack([lo[:-1], lo[1:], hi[1:]], 1), np.stack([lo[:-1], hi[1:], hi[:-1]], 1), np.stack([hi[:-1], hi[1:], top], 1)]).astype(np.float32)


def toaster(name, side, up, turn=0, lean=4, horn=0.0, other=None, twist=0):
    b = Body(name)
    k = 1 if side == "left" else -1
    o = "right" if side == "left" else "left"
    b.bend(lean, 0, twist, (-6, turn, 0))
    b.arm(side, (.75 * k, up - .45, .5), (.55 * k, up + .15, .4), (.2 * k, 1, .3))
    b.curl(side, 62)
    b.arm(o, *(other or ((-.30 * k, -.85, .35), (.35 * k, -.10, .9))))
    parts = [b.soup(), cup(b, side)]
    if horn:
        parts.append(horns(b, horn))
    return np.concatenate(parts)


def holder(name, wide, high, turn=0, tilt=0, horn=0.0, front=.16):
    """양옆 사람과 손을 잡고 선 사람. 손은 옆으로 wide, 위로 high에 있다"""
    b = Body(name)
    b.bend(0, 0, 0, (0, turn, tilt))
    for s, k in (("left", 1), ("right", -1)):
        b.reach(s, (wide * k, high, front), (.9, -.4, -.3))
        b.aim(f"{s}_hand", f"{s}_hand_middle_1", (.35 * k, -.8, .35))
        b.curl(s, 45)
    parts = [b.soup()]
    if horn:
        parts.append(horns(b, horn))
    return np.concatenate(parts)


LIST = dict(
    lifter=lifter, goblin_lifter=goblin_lifter, troll_carrier=troll_carrier, pointer=pointer, carver=carver,
    toast_man=lambda: toaster("konrad", "left", .55, 26), toast_goblin=lambda: toaster("goblin", "right", .95, -24, 0, .14),
    toast_woman=lambda: toaster("ida", "right", .30, -20, 6), toast_troll=lambda: toaster("troll", "left", .02, 24, 14),
    toast_old=lambda: toaster("berta", "left", .25, 22, 8), toast_goblin2=lambda: toaster("goblin", "left", .5, 30, 0, .10),
    hold_man=lambda: holder("jan", .33, .84, 12), hold_goblin=lambda: holder("goblin", .30, .80, -8, 0, .14),
    hold_woman=lambda: holder("elsa", .33, .84, 8), hold_goblin2=lambda: holder("goblin", .30, .80, 14, 6, .11),
    hold_troll=lambda: holder("troll", .52, 1.16, 8, front=.75), hold_elder=lambda: holder("irma", .33, .84, -10, front=.22),
)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or LIST:
        p = LIST[name]()
        np.save(f"{OUT}/{name}.npy", p)
        print("FIG", name, len(p), p.reshape(-1, 3).min(0).round(2), p.reshape(-1, 3).max(0).round(2), flush=True)
