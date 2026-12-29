"""서리귀: 얼음 동굴에 사는, 눈이 없고 소리로 사냥하는 짐승. 뼈의 이름은 늑대와 같아 같은 걸음새를 쓴다.

gv python gaunt_body.py <작업 폴더> <출력.glb>
미터, y가 위, 머리는 +z, 왼쪽이 +x. 앞다리가 길어 어깨(약 0.95m)가 엉덩이보다 높고, 굶주려 갈비와 등뼈가 드러난다.
정점 색: RGB 살빛, A 몸이 스스로 가린 정도
"""
import os
import subprocess
import sys

import numpy as np

B, OUT = sys.argv[1:3]
HERE = os.path.dirname(os.path.abspath(__file__))
sys.argv[1:] = [B]
from wolf_body import ball, cone, cut, join, mesh, slope          # noqa: E402

V = lambda *a: np.array(a, float)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
HEAD = V(0, .93, .60)
JOINTS = [("root", (0, .70, -.46), None), ("spine_1", (0, .78, -.26), "root"), ("spine_2", (0, .85, -.04), "spine_1"), ("chest", (0, .86, .18), "spine_2"),
          ("neck_1", (0, .87, .34), "chest"), ("neck_2", (0, .905, .47), "neck_1"), ("head", HEAD, "neck_2"), ("jaw", HEAD + [0, -.045, .045], "head")]
TAIL = [(0, .66, -.58), (0, .60, -.65), (0, .53, -.70), (0, .46, -.74), (0, .39, -.77), (0, .33, -.79)]
JOINTS += [(f"tail_{i}", TAIL[i], "root" if i == 0 else f"tail_{i - 1}") for i in range(5)]
FORE = [("scapula", (.080, .93, .20)), ("arm", (.150, .76, .36)), ("forearm", (.165, .53, .17)), ("wrist", (.150, .195, .26)), ("paw", (.150, .060, .285))]
HIND = [("thigh", (.095, .66, -.46)), ("shin", (.150, .45, -.27)), ("hock", (.130, .24, -.52)), ("foot", (.130, .052, -.47))]
for s, sg in (("l", 1), ("r", -1)):
    JOINTS.append((f"ear_{s}", HEAD + V(.070 * sg, .070, -.015), "head"))
    for chain, top, pre in ((FORE, "chest", "f"), (HIND, "root", "h")):
        up = top
        for n, p in chain:
            JOINTS.append((f"{n}_{s}", (p[0] * sg, p[1], p[2]), up))
            up = f"{n}_{s}"
        JOINTS.append((f"{pre}toe_{s}", (p[0] * sg, .018, p[2] + .075), up))
NAMES = [j[0] for j in JOINTS]
ID = {n: i for i, n in enumerate(NAMES)}
AT = np.array([np.array(j[1], float) for j in JOINTS])


def body(q):
    x = q.copy()
    x[..., 0] = np.abs(x[..., 0])
    y, z = x[..., 1], x[..., 2]
    d = ball(x, (0, .735, .14), (.142, .205, .27))                                  # 좁고 깊은 가슴통
    d = join(d, ball(x, (0, .765, -.13), (.105, .105, .24)), .08)                    # 배가 등에 붙었다
    d = join(d, ball(x, (0, .67, -.44), (.100, .100, .135)), .06)
    d = join(d, cone(x, (0, .915, .26), (0, .885, -.02), .040, .034), .05)           # 솟은 등줄기
    d = join(d, cone(x, (0, .885, -.02), (0, .725, -.52), .034, .030), .05)
    for i in range(15):                                                              # 등뼈 마디
        t = i / 14
        p = V(0, np.interp(t, [0, .35, .62, 1], [.965, .935, .860, .745]), .33 - .88 * t)
        d = join(d, ball(x, p, (.017, .026, .017)), .016)
    # 갈비: 옆구리를 비스듬히 두른 골
    side = ss(.045, .11, x[..., 0]) * ss(.95, .86, y) * ss(.52, .62, y) * ss(-.12, -.04, z) * ss(.36, .28, z)
    d = d - .0105 * side * np.cos((z - .42 * (y - .72)) * 2 * np.pi / .052)
    hip = ball(x, (.078, .725, -.42), (.036, .046, .060))                            # 튀어나온 골반
    d = join(d, hip, .03)
    d = join(d, neck(x), .05)
    d = join(d, cone(x, TAIL[0], TAIL[2], .030, .018), .04)
    d = join(d, cone(x, TAIL[2], TAIL[5], .018, .005), .015)
    s, a, f, w, p = [np.array(c) for _, c in FORE]
    g = cone(x, s + [.020, .02, -.02], a, .050, .050, (.62, 1, 1))                    # 어깨뼈
    g = join(g, cone(x, a, f + [0, .02, 0], .050, .036, (.85, 1, 1)), .03)
    g = join(g, cone(x, a + [0, .06, -.10], f + [0, .04, -.01], .044, .028, (.6, 1, 1)), .03)
    d = join(d, g, .035)
    g = join(g, cone(x, a + [.020, .02, .02], a * .35 + f * .65 + [.016, 0, .012], .024, .010), .010)      # 갈라진 힘살
    g = join(g, cone(x, a + [-.022, .03, .0], a * .4 + f * .6 + [-.016, 0, .0], .024, .010), .010)
    l = join(ball(x, f, (.036, .040, .036)), cone(x, f, f * .5 + w * .5, .034, .021), .02)
    l = join(l, cone(x, f + [0, .02, -.022], f + [0, .035, -.052], .020, .009), .012)                 # 뾰족한 팔꿈치
    l = join(l, cone(x, f + [.020, -.02, .012], f * .55 + w * .45 + [.012, 0, .012], .017, .006), .008)
    l = join(l, cone(x, f * .5 + w * .5, w, .021, .018), .015)
    l = join(l, cone(x, f + [.012, -.03, .018], w + [.006, .05, .012], .010, .007), .007)          # 힘줄
    l = join(l, ball(x, w, (.028, .030, .027)), .015)
    d = join(d, l, .020)
    d = join(d, hand(x, w, p, 1.0), .014)
    t, k, h, m = [np.array(c) for _, c in HIND]
    g = cone(x, t + [.0, .0, .0], k, .074, .044, (.62, 1, 1))
    g = join(g, cone(x, t + [0, -.05, -.06], k * .5 + h * .5, .052, .022, (.55, 1, 1)), .04)
    d = join(d, g, .035)
    d = join(d, cone(x, t + [.030, .02, .05], k + [.012, .05, .01], .026, .012), .012)
    d = join(d, ball(x, k, (.033, .042, .036)), .025)
    l = join(cone(x, k, k * .4 + h * .6, .036, .022), cone(x, k * .4 + h * .6, h, .021, .018), .015)
    l = join(l, cone(x, h + [0, .06, -.020], h + [0, -.01, -.012], .009, .015), .012)
    l = join(l, cone(x, h, m, .020, .021), .012)
    d = join(d, l, .020)
    return join(d, hand(x, h, m, .84), .012)


def neck(x):
    d = cone(x, (0, .84, .26), (0, .905, .56), .080, .052, (.80, 1, 1))
    for y0, y1 in ((.80, .86), (.90, .93)):
        d = join(d, cone(x, (.050, y0, .30), (.030, y1 + .02, .56), .018, .012), .012)
    return join(d, cone(x, (0, .79, .30), (0, .865, .55), .024, .020), .02)


def hand(x, w, p, s):
    """길고 마디진 손가락 셋"""
    d = join(cone(x, w, p + [0, -.005, .0], .021 * s, .024 * s), ball(x, p + [0, -.012, .010], (.034 * s, .022, .036 * s)), .015)
    for dx, l in ((-.030, .080), (0, .100), (.030, .082)):
        a, m, b = p + [dx * .7 * s, -.008, .025], p + [dx * 1.25 * s, .006, .030 + l * .5 * s], V(p[0] + dx * 1.6 * s, .017, p[2] + .025 + l * s)
        g = join(cone(x, a, m, .0135 * s, .0125 * s), cone(x, m, b, .0120 * s, .0095 * s), .004)
        g = join(g, ball(x, m, (.0155 * s, .0145 * s, .0155 * s)), .005)
        d = join(d, g, .008)
    return np.maximum(d, .001 - x[..., 1])


LIP = lambda z: -.046 - .16 * np.clip(z - .06, 0, 1) + .012 * np.sin(np.clip(z - .06, 0, .2) * 24)      # 귀밑까지 찢어진 입


def skull(q):
    x = q.copy()
    x[..., 0] = np.abs(x[..., 0])
    base = neck(x)
    x = x - HEAD
    y, z = x[..., 1], x[..., 2]
    d = join(base, ball(x, (0, .020, .040), (.080, .078, .115)), .035)
    d = join(d, cone(x, (0, .000, .10), (0, -.040, .238), .058, .024, (1.0, .95, 1)), .035)
    d = join(d, cone(x, (.050, -.004, .085), (.022, -.034, .235), .020, .012), .014)                 # 광대뼈
    d = join(d, cone(x, (.044, .062, .070), (.026, .030, .165), .017, .011), .016)                   # 눈썹뼈
    d = cut(d, ball(x, (.060, .024, .122), (.019, .015, .023)), .018)                                 # 살로 덮인 눈구멍
    d = join(d, cone(x, (0, .040, .11), (0, .006, .215), .016, .010), .012)                         # 콧등뼈
    d = cut(d, cone(x, (.0085, -.012, .275), (.0140, .008, .205), .0085, .0062), .006)                   # 해골 같은 콧구멍
    for i in range(6):                                                                               # 이마와 코의 주름
        z0 = .105 + i * .024
        d = d + .0036 * np.exp(-((z + .35 * x[..., 0] - z0) / .0045) ** 2) * ss(-.03, .01, y)
    j = join(cone(x, (.050, -.062, .045), (.020, -.090, .222), .024, .013), cone(x, (0, -.082, .07), (0, -.092, .230), .026, .014, (1.2, .8, 1)), .018)
    j = join(j, cone(x, (.058, -.030, .025), (.050, -.066, .055), .022, .020), .015)
    d = join(d, j, .008)
    lip = LIP(z)
    d = cut(d, np.maximum(np.maximum(np.abs(y - lip) - .0052, .050 - z), x[..., 0] - .12), .004)
    d = cut(d, cone(x, (0, -.056, .09), (0, -.075, .235), .036, .022, (1.05, .60, 1)), .004)
    return d


def ear(q):
    """박쥐 같은 큰 귀(왼쪽): 얇은 막을 연골 살이 받친다"""
    a, up, out = HEAD + V(.062, .062, -.010), V(.56, .80, -.22), V(.62, -.30, .72)
    up, out = up / np.linalg.norm(up), out - up * (out @ up) / (up @ up)
    out /= np.linalg.norm(out)
    n = np.cross(up, out)
    p = q - a
    u, v, w = p @ up, p @ out, p @ n
    t = np.clip(u / .30, 0, 1)
    wide = .088 * np.sin(np.clip(t * .90 + .13, 0, 1) * np.pi) ** .7 * (1 - .25 * t) + .003
    w = w - .55 * v ** 2 / .09 + .012 * np.sin(t * 9)                                       # 오목하게 말린 귀
    d = np.maximum(np.abs(w) - .0042, np.maximum(np.abs(v + .010 * t) - wide * (1 + .07 * np.sin(u * 95)), np.maximum(u - .30, -u - .02)))
    for k in (-.75, -.25, .25, .75):
        d = join(d, np.sqrt(np.maximum((v - k * wide), 0) ** 2 + np.minimum(v - k * wide, 0) ** 2 + (w - .003) ** 2) - .0040 * (1 - .6 * t) + 9. * (u > .29) + 9. * (u < 0), .004)
    d = join(d, cone(q, a + [-.02, -.025, 0], a + up * .06, .026, .012), .018)
    return d


def weights(q, only=None):
    if only:
        w = np.zeros((len(q), len(NAMES)))
        w[:, ID[only]] = 1
        return w
    child = {}
    for n, _, up in JOINTS:
        child.setdefault(up, []).append(n)
    W = np.zeros((len(q), len(NAMES)))
    for i, n in enumerate(NAMES):
        ends = [AT[ID[c]] for c in child.get(n, []) if not c.startswith(("thigh", "scapula", "ear", "jaw"))]
        a = AT[i]
        b = ends[0] if ends else a + (V(0, -.03, .22) if n == "head" else V(0, -.03, .18) if n == "jaw" else V(0, 0, .06) if "toe" in n else V(0, -.05, -.02))
        ab = b - a
        t = np.clip(((q - a) @ ab) / (ab @ ab + 1e-9), 0, 1)
        r = np.linalg.norm(q - a - t[:, None] * ab, axis=1)
        wide = .13 if n in ("root", "spine_1", "spine_2", "chest") else .085 if n.startswith(("neck", "head", "thigh", "scapula", "arm")) else .045
        W[:, i] = np.exp(-(r / wide) ** 2 * 2.2) + 1e-13
        if n.endswith(("_l", "_r")):
            W[:, i] *= np.clip(q[:, 0] * (1 if n.endswith("_l") else -1) / .05 + .5, 0, 1)
        if n.startswith("ear"):
            W[:, i] = 0
    p = q - HEAD
    W[(p[:, 2] > .02) & (p[:, 1] > -.12)] = np.eye(len(NAMES))[ID["head"]]
    jaw = np.clip((LIP(p[:, 2]) - p[:, 1]) / .010 + .5, 0, 1) * np.clip((p[:, 2] - .012) / .05, 0, 1)
    W[:, ID["jaw"]] = 0
    W /= W.sum(1, keepdims=True)
    W *= (1 - jaw)[:, None]
    W[:, ID["jaw"]] = jaw
    return W


def noise(p, f):
    p = p * f
    return (np.sin(p[:, 0] * 1.7 + np.sin(p[:, 1] * 2.3)) + np.sin(p[:, 1] * 2.1 + np.sin(p[:, 2] * 1.9)) + np.sin(p[:, 2] * 1.6 + np.sin(p[:, 0] * 2.7))) / 3


def shade(fn, v, n):
    s = np.ones(len(v))
    for h, k in ((.015, .30), (.05, .30), (.14, .30)):
        s -= k * np.clip(1 - fn(v + n * h) / h, 0, 1)
    return np.clip(s, .12, 1)


def skin(v, n, ao):
    """핏기 없는 살. 뼈가 드러난 데는 희고, 배와 손발 끝은 푸르게 얼었다. 가는 핏줄이 비친다"""
    c = np.array([.300, .262, .258]) * (1 + .30 * noise(v, 9) + .16 * noise(v, 31))[:, None]
    cold = np.clip(ss(.40, .05, v[:, 1]) + ss(.1, -.7, n[:, 1]) * .35, 0, 1)[:, None]
    c = c * (1 - cold) + np.array([.135, .150, .205]) * cold
    vein = np.exp(-(noise(v + .03 * np.stack([noise(v, 23)] * 3, -1), 17) / .085) ** 2) * ss(-.5, .1, noise(v, 7))
    c = c * (1 - .72 * vein[:, None] * np.array([1, .80, .40]))
    raw = ss(.25, .75, noise(v + 5, 6.5))[:, None]                                  # 벌겋게 튼 자리
    c = c * (1 - .5 * raw * np.array([.1, 1, .9]))
    return c * (.30 + .70 * ao[:, None])


import fast_simplification as fs          # noqa: E402
parts = {}


def put(name, v, f, uv, n, c, w):
    parts.setdefault(name, []).append((v, f, uv, n, c, w))


def turned(v, f, n):
    k = (np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) * n[f].sum(1)).sum(1) < 0
    f = f.copy()
    f[k] = f[k][:, ::-1]
    return f


for n_, fn, lo, hi, step, count, h in (("body", body, (-.26, -.01, -.86), (.26, 1.03, .52), .0062, 15000, .003), ("head", skull, (-.13, .76, .36), (.13, 1.06, .92), .0030, 15000, .0014), ("ear", ear, (.0, .92, .44), (.34, 1.30, .80), .0030, 2600, .0014)):
    v, f = mesh(fn, lo, hi, step)
    if n_ == "body":
        f = f[(v[f][:, :, 2] < .47).all(1)]
    elif n_ == "head":
        f = f[(v[f][:, :, 2] > .42).any(1)]
    v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - count / len(f))
    used, f = np.unique(f, return_inverse=True)
    v, f = v[used].astype(float), f.reshape(-1, 3)
    n = slope(fn, v, h)
    f = turned(v, f, n)
    ao = shade(fn, v, n)
    c = skin(v, n, ao)
    p = v - HEAD
    if n_ == "head":                      # 입 안과 잇몸
        wet = ((np.abs(p[:, 1] - LIP(p[:, 2])) < .016) & (p[:, 2] > .055) & (np.abs(p[:, 0]) < .055))[:, None]
        c = np.where(wet, np.array([.175, .040, .050]), c)
    if n_ == "ear":
        c = c * .8 + np.array([.10, .035, .045])
    uv = np.stack([np.where(np.abs(n[:, 0]) > .6, v[:, 2], v[:, 0]), np.where(np.abs(n[:, 0]) > .6, v[:, 1], v[:, 2])], -1) * 2.2
    for sg in ((1, -1) if n_ == "ear" else (1,)):
        M = V(sg, 1, 1)
        put("skin" if n_ != "ear" else "ear", v * M, f if sg > 0 else f[:, ::-1], uv, n * M, np.c_[c, ao], weights(v * M, None if n_ != "ear" else "ear_l" if sg > 0 else "ear_r"))
    print(n_, len(v), len(f), v.min(0).round(2), v.max(0).round(2), flush=True)


def spike(at, tip, r, bone, color, bend=(0, 0, 0), n=7, m=6):
    at, tip, bend = V(*at), V(*tip), V(*bend)
    t = np.linspace(0, 1, m)
    line = at + (tip - at) * t[:, None] + bend * np.sin(t * np.pi)[:, None]
    along = np.gradient(line, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    side = np.cross(along, [.02, .9, .43])
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    up = np.cross(along, side)
    k = np.linspace(0, 2 * np.pi, n, endpoint=False)
    nn = side[:, None] * np.cos(k)[None, :, None] + up[:, None] * np.sin(k)[None, :, None]
    v = (line[:, None] + nn * (r * (1 - t ** 1.5 * .97))[:, None, None]).reshape(-1, 3)
    nn = nn.reshape(-1, 3)
    i = np.arange(m * n).reshape(m, n)
    a, b, c, e = i[:-1], np.roll(i, -1, 1)[:-1], np.roll(i, -1, 1)[1:], i[1:]
    f = turned(v, np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([a, c, e], -1).reshape(-1, 3)]), nn)
    w = np.zeros((len(v), len(NAMES)))
    w[:, ID[bone]] = 1
    put("horn", v, f, np.stack([np.tile(k, m), np.repeat(t, n) * .3], -1), nn, np.c_[np.repeat(np.array(color)[None] * (.45 + .55 * t)[:, None], n, 0), np.ones(len(v))], w)


g = np.random.default_rng(8)
for s, sg in (("l", 1), ("r", -1)):
    for p, bone, k, l in ((FORE[4][1], f"ftoe_{s}", 1.0, .072), (HIND[3][1], f"htoe_{s}", .84, .045)):          # 긴 발톱
        for dx, ln in ((-.030, .080), (0, .100), (.030, .082)):
            z = p[2] + .025 + ln * k
            spike((sg * (p[0] + dx * 1.6 * k), .019, z - .008), (sg * (p[0] + dx * 2.1 * k), .003, z + l), .0088, bone, (.070, .060, .058), (0, .013, 0))
    for i in range(9):                                       # 바늘 같은 이
        z = .078 + i * .0205
        x = np.interp(z, [.05, .15, .25], [.047, .036, .017])
        long = (.030, .026, .034, .028, .040, .030, .036, .048, .034)[i] * g.uniform(.9, 1.1)
        spike(HEAD + V(sg * x, LIP(z) + .010, z), HEAD + V(sg * x * .95, LIP(z) - long * .74, z + .004), .0044, "head", (.40, .36, .27), (0, 0, .002), 6, 5)
        z -= .010
        spike(HEAD + V(sg * x * .88, LIP(z) - .012, z), HEAD + V(sg * x * .9, LIP(z) + long * .62, z + .003), .0040, "jaw", (.42, .38, .28), (0, 0, .002), 6, 5)
out = {}
for name, ps in parts.items():
    o, acc = 0, [[] for _ in range(6)]
    for p in ps:
        for box, a, k in zip(acc, p, (0, o, 0, 0, 0, 0)):
            box.append(np.asarray(a) + k)
        o += len(p[0])
    for key, box in zip("vfuncw", acc):
        out[f"{name}/{key}"] = np.concatenate(box)
    print(name, len(out[f"{name}/v"]), len(out[f"{name}/f"]))
os.makedirs(f"{B}/out", exist_ok=True)
np.savez(f"{B}/out/parts.npz", names=NAMES, joints=AT, parents=[ID.get(j[2], -1) for j in JOINTS], **out)
subprocess.run([os.environ.get("BPY", "/root/bv/bin/python"), os.path.join(HERE, "wolf_build.py"), f"{B}/out", OUT], check=True, stdout=subprocess.DEVNULL)
