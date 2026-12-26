"""바위등의 몸: 유적의 지하에 사는, 등이 돌로 덮인 눈먼 짐승. 늑대와 같이 둥근 덩어리를 이어 빚는다.

gv python rock_body.py <작업 폴더>        그다음 rock_build.py
미터, y가 위, 머리는 +z, 왼쪽이 +x. 뼈의 이름은 늑대와 같아서 같은 걸음새를 쓴다. 등까지 약 95cm.
"""
import sys

import numpy as np

B = sys.argv[1]
sys.argv[1:] = [B]
from wolf_body import ball, cone, cut, join, mesh, slope          # noqa: E402

V = lambda *a: np.array(a, float)
JOINTS = [("root", (0, .56, -.46), None), ("spine_1", (0, .62, -.24), "root"), ("spine_2", (0, .65, -.02), "spine_1"), ("chest", (0, .62, .20), "spine_2"),
          ("neck_1", (0, .54, .44), "chest"), ("neck_2", (0, .485, .57), "neck_1"), ("head", (0, .445, .68), "neck_2"), ("jaw", (0, .385, .74), "head")]
TAIL = [(0, .50, -.70), (0, .40, -.86), (0, .30, -1.00), (0, .22, -1.13), (0, .165, -1.25), (0, .13, -1.36)]
JOINTS += [(f"tail_{i}", TAIL[i], "root" if i == 0 else f"tail_{i - 1}") for i in range(5)]
FORE = [("scapula", (.170, .62, .22)), ("arm", (.235, .50, .34)), ("forearm", (.265, .345, .20)), ("wrist", (.265, .165, .27)), ("paw", (.265, .070, .300))]
HIND = [("thigh", (.155, .52, -.48)), ("shin", (.240, .335, -.36)), ("hock", (.225, .175, -.52)), ("foot", (.225, .062, -.475))]
for s, sg in (("l", 1), ("r", -1)):
    JOINTS.append((f"ear_{s}", (.085 * sg, .50, .66), "head"))
    for chain, top, pre in ((FORE, "chest", "f"), (HIND, "root", "h")):
        up = top
        for n, p in chain:
            JOINTS.append((f"{n}_{s}", (p[0] * sg, p[1], p[2]), up))
            up = f"{n}_{s}"
        JOINTS.append((f"{pre}toe_{s}", (p[0] * sg, .022, p[2] + .075), up))
NAMES = [j[0] for j in JOINTS]
ID = {n: i for i, n in enumerate(NAMES)}
AT = np.array([j[1] for j in JOINTS], float)


def body(q):
    x = q.copy()
    x[..., 0] = np.abs(x[..., 0])
    d = ball(x, (0, .53, .16), (.265, .285, .36))
    d = join(d, ball(x, (0, .60, -.08), (.275, .27, .38)), .10)            # 솟은 등
    d = join(d, ball(x, (0, .52, -.44), (.235, .245, .28)), .10)
    d = join(d, ball(x, (0, .40, -.10), (.230, .150, .42)), .08)           # 배
    d = join(d, cone(x, (0, .56, .34), (0, .465, .64), .200, .135, (1.05, .92, 1)), .10)
    d = join(d, cone(x, TAIL[0], TAIL[2], .150, .085, (1.0, .85, 1)), .10)
    d = join(d, cone(x, TAIL[2], TAIL[5], .085, .028, (1.0, .85, 1)), .04)
    s, a, f, w, p = [np.array(c) for _, c in FORE]
    g = cone(x, s + [.0, .02, .0], a, .150, .118, (.80, 1, 1))
    g = join(g, cone(x, a, f, .110, .088, (.92, 1, 1)), .06)
    d = join(d, g, .07)
    l = join(cone(x, f, w, .088, .070), cone(x, w, p, .072, .078), .04)
    d = join(d, l, .05)
    d = join(d, foot(x, p, 1.12), .035)
    t, k, h, m = [np.array(c) for _, c in HIND]
    g = cone(x, t, k, .165, .110, (.78, 1, 1))
    d = join(d, g, .07)
    l = join(cone(x, k, h, .098, .064), cone(x, h, m, .066, .070), .04)
    d = join(d, l, .05)
    d = join(d, foot(x, m, 1.0), .035)
    # 목덜미와 옆구리의 굵은 주름
    fold = .010 * np.sin(x[..., 2] * 46 + x[..., 1] * 9) * np.exp(-((x[..., 2] - .42) / .11) ** 2)
    return d + fold


def foot(x, p, s):
    d = ball(x, p + [0, -.022, .012], (.088 * s, .056, .098 * s))
    for dx in (-.050, 0, .050):
        d = join(d, ball(x, V(p[0] + dx * s, .032, p[2] + .085 * s - abs(dx) * .35), (.030 * s, .030, .044 * s)), .018)
    return np.maximum(d, .001 - x[..., 1])


LIP = lambda z: .388 - .05 * np.clip((z - .72) / .26, 0, 1)


def skull(q):
    """눈이 없고, 이마로 들이받는 넓적한 머리"""
    x = q.copy()
    x[..., 0] = np.abs(x[..., 0])
    d = cone(x, (0, .56, .34), (0, .465, .64), .200, .135, (1.05, .92, 1))
    d = join(d, ball(x, (0, .470, .715), (.135, .110, .150)), .05)
    d = join(d, cone(x, (0, .445, .76), (0, .375, .985), .094, .050, (1.25, .80, 1)), .05)          # 아래로 처진 주둥이
    d = join(d, ball(x, (.092, .425, .74), (.040, .052, .085)), .035)                               # 턱 근육
    d = join(d, ball(x, (.082, .500, .775), (.040, .026, .060)), .03)                               # 눈이 있던 자리의 뼈
    d = cut(d, ball(x, (.104, .470, .800), (.017, .010, .024)), .016)                               # 막혀 버린 눈
    d = join(d, ball(x, (0, .372, 1.010), (.044, .032, .024)), .014)                                # 코
    d = cut(d, cone(x, (.019, .374, 1.036), (.024, .378, 1.012), .0085, .006), .004)
    d = cut(d, cone(x, (.022, .374, 1.030), (.045, .366, 1.006), .005, .002), .004)
    for i in range(5):                                                                             # 콧등의 주름
        z = .84 + i * .030
        d = d + .0035 * np.exp(-((x[..., 2] - z) / .006) ** 2) * (x[..., 1] > LIP(x[..., 2]))
    j = join(cone(x, (.070, .375, .70), (.026, .315, .945), .046, .026), cone(x, (0, .352, .74), (0, .312, .955), .052, .026, (1.2, .7, 1)), .03)
    d = join(d, j, .016)
    gap = np.maximum(np.maximum(np.abs(x[..., 1] - LIP(x[..., 2])) - .0032, .735 - x[..., 2]), x[..., 0] - .16)
    hole = cone(x, (0, LIP(np.array(.80)), .80), (0, LIP(np.array(.94)) , .94), .034, .022, (1.5, .55, 1))
    d = cut(d, gap, .006)
    return cut(d, hole, .004)


def weights(q):
    """점마다 가까운 뼈 토막의 몫"""
    child = {}
    for n, _, up in JOINTS:
        child.setdefault(up, []).append(n)
    W = np.zeros((len(q), len(NAMES)))
    for i, n in enumerate(NAMES):
        ends = [AT[ID[c]] for c in child.get(n, []) if not c.startswith(("thigh", "scapula", "ear", "jaw"))]
        a = AT[i]
        b = ends[0] if ends else a + (V(0, -.05, .22) if n == "head" else V(0, -.05, .20) if n == "jaw" else V(0, 0, .04) if "toe" in n else V(0, -.03, -.11))
        ab = b - a
        t = np.clip(((q - a) @ ab) / (ab @ ab + 1e-9), 0, 1)
        r = np.linalg.norm(q - a - t[:, None] * ab, axis=1)
        wide = .20 if n in ("root", "spine_1", "spine_2", "chest") else .13 if n.startswith(("neck", "head", "thigh", "scapula", "arm")) else .075
        W[:, i] = np.exp(-(r / wide) ** 2 * 2.2) + 1e-12
        if n.endswith(("_l", "_r")):          # 반대쪽 다리에 끌려가지 않게
            W[:, i] *= np.clip(q[:, 0] * (1 if n.endswith("_l") else -1) / .06 + .5, 0, 1)
        if n.startswith("ear"):
            W[:, i] = 0
    jaw = np.clip((LIP(q[:, 2]) - q[:, 1]) / .012 + .5, 0, 1) * np.clip((q[:, 2] - .70) / .05, 0, 1)
    W[:, ID["jaw"]] = 0
    W /= W.sum(1, keepdims=True)
    W *= (1 - jaw)[:, None]
    W[:, ID["jaw"]] = jaw
    return W


if __name__ == "__main__":
    import fast_simplification as fs
    a = mesh(body, (-.46, -.01, -1.45), (.46, .98, .62), .009)
    b = mesh(skull, (-.24, .22, .42), (.24, .78, 1.07), .0045)
    out = {}
    for n, (v, f), fn, count, h in (("body", a, body, 9000, .004), ("head", b, skull, 9000, .0016)):
        if n == "body":                      # 머리와 겹치는 앞쪽은 버린다
            f = f[(v[f][:, :, 2] < .56).all(1)]
        else:
            f = f[(v[f][:, :, 2] > .49).any(1)]
        v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - count / len(f))
        used, f = np.unique(f, return_inverse=True)
        v, f = v[used].astype(float), f.reshape(-1, 3)
        out |= {n + "/v": v, n + "/f": f, n + "/n": slope(fn, v, h), n + "/w": weights(v)}
        print(n, len(v), len(f), v.min(0).round(2), v.max(0).round(2))
    # 돌판을 얹을 자리: 몸을 바깥에서 비춘 점과 법선
    spots = []
    g = np.random.default_rng(4)
    row = 0
    z = -.86
    while z < .80:
        head = z > .58
        many = 9 if not head and z > -.62 else 5
        for i in range(many):
            k = ((i + .5 * (row % 2)) / (many - 1) - .5) * (2.75 if many == 9 else 2.1)
            if abs(k) > (1.45 if many == 9 else 1.05):
                continue
            o = V(0, np.interp(z, [-.86, -.6, 0, .3, .6, .8], [.40, .50, .52, .50, .47, .44]), z + g.normal(0, .015))
            way = V(np.sin(k + g.normal(0, .05)), np.cos(k), 0)
            t = np.linspace(.02, .6, 300)
            val = (skull if head else body)(o + t[:, None] * way)
            hit = np.where(val > 0)[0]
            if len(hit):
                p = o + way * t[hit[0]]
                nn = slope(skull if head else body, p[None], .01)[0]
                size = np.interp(abs(k), [0, 1.5], [.30, .185]) * np.interp(z, [-.86, -.55, 0, .4, .62, .8], [.55, .95, 1.12, .95, .62, .5]) * g.uniform(.88, 1.12)
                spots.append([*p, *nn, size])
        z += .150 if -.6 < z < .5 else .112
        row += 1
    # 꼬리, 팔뚝, 허벅지
    for i in range(5):
        a_, b_ = V(*TAIL[i]), V(*TAIL[i + 1])
        for s in (-1, 0, 1):
            p = (a_ + b_) / 2 + V(s * [.085, .07, .055, .04, .028][i], [.085, .07, .055, .04, .025][i], 0)
            spots.append([*p, s * .75, .8, -.15, [.17, .145, .12, .10, .08][i]])
    for sg in (-1, 1):
        for p, n, size in (((.330, .50, .33), (1, .25, .3), .19), ((.345, .37, .24), (1, .05, .1), .15), ((.335, .23, .27), (1, .0, .3), .115), ((.325, .60, .20), (1, .5, 0), .19),
                           ((.335, .44, -.42), (1, .2, 0), .20), ((.330, .33, -.33), (1, .0, .3), .15), ((.290, .19, -.50), (1, 0, -.1), .10), ((.31, .54, -.52), (1, .55, -.2), .18)):
            spots.append([p[0] * sg, p[1], p[2], n[0] * sg, n[1], n[2], size])
    np.savez(f"{B}/rock_mesh.npz", spots=np.array(spots), names=NAMES, joints=AT, parents=[ID.get(j[2], -1) for j in JOINTS], **out)
    print("plates", len(spots))
