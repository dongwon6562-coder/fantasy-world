"""무덤의 거인의 뼈. 사람의 뼈대 하나에 맞춰 뼈를 하나씩 빚는다. `gv python barrow_bones.py <거인.glb> <나올.npz>` 다음에 giant_wear.py"""
import json, os, struct, sys
import numpy as np
SRC, OUT = sys.argv[1:3]; sys.argv[1:] = [os.path.dirname(OUT)]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../beasts"))
from wolf_body import ball, cone, cut, join, mesh, V          # noqa: E402
from kit import norm, noise          # noqa: E402
import fast_simplification as fs          # noqa: E402

b = open(SRC, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); d = b[28 + n:]; s = j["skins"][0]; a = j["accessors"][s["inverseBindMatrices"]]; v = j["bufferViews"][a["bufferView"]]
m = np.frombuffer(d, "<f4", a["count"] * 16, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, 4, 4).transpose(0, 2, 1); AT = {j["nodes"][k]["name"]: np.linalg.inv(q.astype(float))[:3, 3] for k, q in zip(s["joints"], m)}
P, F, W, off = [], [], [], 0; names = list(AT)
half = lambda q: np.concatenate([np.abs(q[..., :1]), q[..., 1:]], -1)
union = lambda *k: np.minimum.reduce(k)
def blend(k, *d):
    o = d[0]
    for e in d[1:]: o = join(o, e, k)
    return o


def put(fn, pts, pad, st, count, bone, mirror=True, rough=.0025):
    """bone: 이름 또는 점에서 {이름: 몫}을 셈하는 식"""
    global off
    pts = np.array(pts); lo, hi = pts.min(0) - pad, pts.max(0) + pad; v, f = mesh(fn, lo, hi, st)
    if len(f) > count: v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - count / len(f))
    k, f = np.unique(f, return_inverse=True); v = v[k].astype(float); f = f.reshape(-1, 3); t = v[f]; nn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); vn = np.zeros_like(v)
    for i in range(3): np.add.at(vn, f[:, i], nn)
    v = v - norm(vn) * (noise(v, 38.) * rough)[:, None]
    for sg in ((1, -1) if mirror else (1,)):
        w = np.zeros((len(v), len(names)), np.float32)
        for who, much in ((bone, 1.),) if isinstance(bone, str) else bone(v): w[:, names.index(who.replace("left_", "right_") if sg < 0 else who)] += much
        P.append(v * [sg, 1, 1]); F.append((f[:, ::-1] if sg > 0 else f) + off); W.append(w); off += len(v)


L = lambda k: AT["left_" + k] * 1.
def shaft(x, a, b, r, ends=1.7, bow=(0, 0, 0)):
    """양 끝이 굵은 긴뼈"""
    a, b, bow = map(np.asarray, (a, b, bow)); t = norm(b - a); q = [a, a * .8 + b * .2 + bow * .6, (a + b) / 2 + bow, a * .2 + b * .8 + bow * .6, b]; o = [cone(x, q[i], q[i + 1], r * (1.25 if i == 0 else 1), r * (1.25 if i == 3 else 1)) for i in range(4)]; side = norm(np.cross(t, [0, 0, 1.])) * r * .8
    return blend(r * 1.1, *o, ball(x, a + side, [r * ends * .8] * 3), ball(x, a - side, [r * ends * .8] * 3), ball(x, b + side, [r * ends * .85] * 3), ball(x, b - side, [r * ends * .85] * 3))


# 머리뼈: 눈두덩이 두껍고 턱이 넓다
H = AT["head"] + V(0, .098, .016)
def skull(q):
    x = half(q); d = ball(x, H + V(0, .020, -.012), (.090, .088, .108)); d = join(d, ball(x, H + V(0, -.010, .050), (.066, .056, .060)), .03)
    d = join(d, cone(x, H + V(.012, .012, .098), H + V(.070, .010, .066), .017, .014), .014); d = join(d, cone(x, H + V(.030, -.040, .092), H + V(.082, -.026, .030), .013, .010), .014); d = join(d, cone(x, H + V(.082, -.026, .030), H + V(.086, -.020, -.030), .010, .012), .012)
    d = join(d, ball(x, H + V(0, -.062, .074), (.040, .030, .038)), .022); d = cut(d, ball(x, H + V(.037, -.014, .100), (.023, .019, .034)), .007); d = cut(d, cone(x, H + V(.004, -.022, .125), H + V(.012, -.046, .125), .007, .011), .004)
    d = cut(d, ball(x, H + V(.076, .0, .025), (.022, .030, .030)), .012); return cut(d, ball(x, H + V(0, -.085, .0), (.050, .032, .050)), .010)
put(skull, [H - .10, H + V(.1, .1, .12)], .03, .0045, 5200, "head", False, .002)
def jaw(q):
    x = half(q); d = cone(x, H + V(.074, -.030, .004), H + V(.066, -.112, .022), .014, .017); d = join(d, cone(x, H + V(.066, -.112, .022), H + V(.022, -.142, .104), .016, .019, (1, 1.15, 1)), .014); d = join(d, cone(x, H + V(.022, -.142, .104), H + V(0, -.142, .110), .019, .021, (1, 1.1, 1)), .010); return d
put(jaw, [H + V(-.08, -.16, 0), H + V(.08, -.05, .12)], .03, .0045, 1800, "head", False, .002)
def teeth(q):
    o = []
    for i in range(7):
        t = (i - 3) / 3; c = V(.040 * np.sin(t * 1.35), 0, .070 + .036 * np.cos(t * 1.35)); big = 1.5 if abs(i - 3) == 2 else 1.; o.append(cone(q, H + c + V(0, -.078, 0), H + c + V(0, -.078 - .019 * big, .002), .0062, .0035)); o.append(cone(q, H + c * V(.95, 0, .97) + V(0, -.128, 0), H + c * V(.95, 0, .97) + V(0, -.128 + .019 * big, 0), .0062, .0035))
    return union(*o)
put(teeth, [H + V(-.05, -.13, .03), H + V(.05, -.075, .11)], .012, .0035, 1700, "head", False, 0.)

# 등뼈와 갈비뼈
sp = [AT[k] for k in ("hips", "spine_1", "spine_2", "spine_3", "neck", "head")]; ys = np.array([p[1] for p in sp]); back = lambda y: V(0, y, np.interp(y, [.90, 1.02, 1.15, 1.30, 1.43, 1.53, 1.60], [-.045, -.030, -.040, -.075, -.060, -.020, .004]))
def along(v):
    k = np.interp(v[:, 1], ys, np.arange(6)); i = np.clip(k.astype(int), 0, 4); t = np.clip((k - i - .55) / .9 + .5, 0, 1) if False else k - i; return [(nm, np.where(i == q, 1 - t, 0) + np.where(i == q - 1, t, 0)) for q, nm in enumerate(("hips", "spine_1", "spine_2", "spine_3", "neck", "head"))]
Y = np.r_[np.linspace(.94, 1.40, 13), np.linspace(1.435, 1.585, 5)]
for i, y in enumerate(Y):
    r = .032 if y < 1.1 else .027 if y < 1.42 else .030; c = back(y); near_ = along(c[None]); own = [(k, float(w[0])) for k, w in near_]
    put(lambda q: (lambda x: blend(.010, ball(x, c, (r * 1.25, .0165, r)), cone(x, c + V(0, -.004, -r), c + V(0, -.026, -r * 2.5), .0085, .0055), cone(x, c + V(r, 0, -.008), c + V(r * 2.1, .004, -.022), .008, .006)))(half(q)), [c - r * 2.5, c + r * 2.2], .01, .0055, 700, lambda v, own=own: own, False, .0015)
RIB = np.linspace(1.395, 1.155, 10)
for i, y in enumerate(RIB):
    c = back(y); wide = [.090, .122, .146, .162, .172, .178, .180, .176, .166, .150][i]; deep = [.082, .104, .122, .136, .146, .152, .154, .150, .140, .120][i]; drop = .050 + .010 * i; end = [1.24, 1.22, 1.20, 1.19, 1.17, 1.13, 1.06, .96, .80, .62][i] if i != 4 else .70       # 하나는 부러졌다
    t = np.linspace(0, np.pi * min(end, 1.) * .965, 13); line = np.stack([np.sin(t) * wide, y - drop * (1 - np.cos(t)) * .62 + .012 * np.sin(t), c[2] + .012 + deep * (1 - np.cos(t)) * .92], 1); r = .0098
    put(lambda q: blend(.006, *[cone(q, line[k], line[k + 1], r, r, (1, 1, 1)) for k in range(12)]), line, .02, .0046, 1300, ("spine_3" if i < 7 else "spine_2"), True, .0015)
put(lambda q: (lambda x: blend(.014, ball(x, V(0, 1.372, .105), (.032, .026, .012)), ball(x, V(0, 1.30, .150), (.024, .060, .011)), ball(x, V(0, 1.21, .186), (.018, .050, .010))))(q), [V(-.03, 1.15, .09), V(.03, 1.40, .20)], .02, .0045, 1400, "spine_3", False)
# 빗장뼈와 어깨뼈
A_ = L("arm"); put(lambda q: blend(.010, cone(q, V(.022, 1.388, .100), V(.085, 1.408, .085), .012, .010), cone(q, V(.085, 1.408, .085), A_ + V(-.018, .030, .012), .010, .013)), [V(.02, 1.37, .03), A_ + V(0, .03, .10)], .025, .0055, 500, "left_shoulder")
sc = V(.105, 1.335, -.105); ax = norm(V(.55, -.18, .80)); nz = norm(np.cross(ax, V(.35, 1, 0))); ay = np.cross(nz, ax)
def blade(q):
    u = np.stack([(q - sc) @ ax, (q - sc) @ ay, (q - sc) @ nz], -1); d = np.maximum(ball(u, V(0, 0, 0), (.060, .088, .012)), -99); d = join(d, cone(q, sc + ay * .045 - ax * .035 - nz * .008, A_ + V(-.004, .034, -.020), .0085, .012), .012); return join(d, ball(q, A_ + V(-.030, .004, -.010), (.018, .026, .018)), .015)
put(blade, [sc - .10, sc + .10, A_], .03, .0055, 1100, "left_shoulder")
# 팔과 손
E_, N_ = L("elbow"), L("hand"); put(lambda q: blend(.012, shaft(q, A_ + V(.006, .0, 0), E_ + V(0, .012, .004), .0195), ball(q, A_, (.033, .033, .033))), [A_, E_], .05, .0045, 2400, "left_arm")
o = norm(np.cross(N_ - E_, [0, 0, 1.])); f_ = norm(np.cross(o, N_ - E_)); put(lambda q: shaft(q, E_ + o * .016, N_ - o * .014 + (E_ - N_) * .06, .0125, 1.6, o * .012), [E_, N_], .045, .0042, 1700, "left_elbow"); put(lambda q: join(shaft(q, E_ - o * .012, N_ + o * .016 + (E_ - N_) * .08, .0115, 1.5, -o * .012), ball(q, E_ + (E_ - N_) * .07 - f_ * .006, (.019, .020, .019)), .01), [E_ + (E_ - N_) * .1, N_], .045, .0042, 1700, "left_elbow")
K1 = {k: L(f"hand_{k}_1") for k in ("index", "middle", "ring", "pinky")}; put(lambda q: blend(.006, *[ball(q, N_ * (1 - t) + K1[k] * t + V(0, 0, 0), (.0115, .0110, .0115)) for k in K1 for t in (.05, .24)], *[cone(q, N_ * .70 + p * .30, p, .0085, .0100) for p in K1.values()]), [N_, *K1.values()], .03, .0045, 1500, "left_hand")
for k in ("index", "middle", "ring", "pinky", "thumb"):
    q4 = [L(f"hand_{k}_{i}") for i in (1, 2, 3, 4)]
    for i in range(3): p0, p1 = q4[i], q4[i + 1]; r = .0098 - .0012 * i; put(lambda q: blend(.004, cone(q, p0, p1, r * .85, r * .72), ball(q, p0, (r * 1.2,) * 3), ball(q, p1, (r, r, r))), [p0, p1], .018, .0034, 320, f"left_hand_{k}_{i + 1}", True, .0005)
# 골반과 다리
T, Kn, Ft, To = L("leg"), L("knee"), L("foot"), L("toe_base")
def pelvis(q):
    x = half(q); c = V(.088, .965, -.012); ax_ = norm(V(.85, .18, .50)); nz_ = norm(np.cross(ax_, V(.30, 1, .0))); ay_ = np.cross(nz_, ax_); u = np.stack([(x - c) @ ax_, (x - c) @ ay_, (x - c) @ nz_], -1); d = ball(u, V(0, 0, 0), (.070, .072, .0135)); d = join(d, cone(x, V(.045, 1.015, -.055), V(.128, 1.022, .020), .013, .014), .016)
    d = join(d, ball(x, V(0, .965, -.062), (.040, .062, .020)), .02); d = join(d, ball(x, T + V(.0, .004, -.002), (.034, .034, .034)), .022); d = join(d, cone(x, T + V(-.012, -.010, .018), V(0, .872, .052), .015, .016), .018); d = join(d, cone(x, V(.030, .865, .046), T + V(-.012, -.075, -.018), .013, .017), .016); return join(d, cone(x, T + V(-.012, -.075, -.018), T + V(0, -.01, -.02), .017, .018), .016)
put(pelvis, [V(-.15, .82, -.09), V(.15, 1.04, .08)], .02, .0060, 2600, "hips", False)
knee = Kn + V(0, .012, 0); put(lambda q: blend(.014, shaft(q, T + V(.040, -.030, 0), knee, .0225, 1.75, V(.004, 0, .014)), cone(q, T, T + V(.040, -.030, 0), .019, .021), ball(q, T, (.027, .027, .027))), [T, knee], .06, .006, 1500, "left_leg")
put(lambda q: shaft(q, Kn + V(-.004, -.020, .004), Ft + V(-.004, .020, .004), .0190, 1.75, V(0, 0, .010)), [Kn, Ft], .05, .006, 1100, "left_knee"); put(lambda q: shaft(q, Kn + V(.036, -.035, -.012), Ft + V(.030, .012, -.008), .0095, 1.5), [Kn, Ft], .05, .0055, 600, "left_knee"); put(lambda q: ball(q, Kn + V(0, .012, .042), (.022, .026, .014)), [Kn + V(0, .01, .04)], .035, .0055, 160, "left_knee")
put(lambda q: blend(.012, ball(q, Ft + V(0, -.012, .006), (.026, .026, .032)), cone(q, Ft + V(0, -.035, -.010), Ft + V(0, -.052, -.055), .022, .024), *[cone(q, Ft + V(.004 * i, -.018, .025), To + V(-.032 + .021 * i, .002 - .002 * i, 0), .012, .0105) for i in range(4)]), [Ft + V(0, -.06, -.07), To + V(.05, 0, .01)], .035, .0055, 1500, "left_foot")
put(lambda q: union(*[blend(.004, cone(q, To + V(-.032 + .021 * i, -.002, .004), To + V(-.034 + .024 * i, -.006, .050 - .005 * i), .0095, .0080), ball(q, To + V(-.034 + .024 * i, -.006, .050 - .005 * i), (.0095, .008, .0125))) for i in range(4)]), [To + V(-.04, 0, 0), To + V(.045, 0, .06)], .02, .0050, 800, "left_toe_base")
P, F, W = np.concatenate(P), np.concatenate(F), np.concatenate(W); order = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, order, 1); w4 /= w4.sum(1, keepdims=True); np.savez(OUT, v=P, f=F, j=order, w=w4, names=np.array(names), at=np.array([AT[k] for k in names])); print("뼈", len(P), len(F))
