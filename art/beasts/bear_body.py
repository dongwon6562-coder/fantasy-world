"""검은 멧곰의 몸. 늑대와 같은 뼈 이름과 머리 좌표를 쓰되, 어깨의 혹, 굵은 다리, 땅에 붙는 발바닥, 넓은 머리를 따로 빚는다.

python bear_body.py <작업 폴더>, 이어서 wolf_fur.py <작업 폴더> <그림> bear, wolf_build.py
미터, 어깨 높이 약 84cm로 빚고 게임에서 키운다.
"""
import sys
import numpy as np
import wolf_body as W
from wolf_body import ball, cone, join, cut, mesh, slope, V

B, DOG, BEAR = sys.argv[1], False, True
JOINTS = [("root", (0, .60, -.40), None), ("spine_1", (0, .625, -.23), "root"), ("spine_2", (0, .645, -.04), "spine_1"), ("chest", (0, .66, .14), "spine_2"),
          ("neck_1", (0, .67, .30), "chest"), ("neck_2", (0, .69, .41), "neck_1"), ("head", (0, .705, .52), "neck_2"), ("jaw", (0, .665, .615), "head")]
TAIL = [(0, .60, -.60), (0, .575, -.625), (0, .55, -.64), (0, .53, -.65), (0, .51, -.655), (0, .49, -.66)]
JOINTS += [(f"tail_{i}", TAIL[i], "root" if i == 0 else f"tail_{i-1}") for i in range(5)]
FORE = [("scapula", (.085, .69, .19)), ("arm", (.140, .49, .285)), ("forearm", (.150, .355, .175)), ("wrist", (.138, .115, .205)), ("paw", (.138, .045, .225))]
HIND = [("thigh", (.110, .53, -.40)), ("shin", (.150, .315, -.305)), ("hock", (.135, .095, -.475)), ("foot", (.135, .038, -.415))]
for s, sg in (("l", 1), ("r", -1)):
    for chain, top, pre in ((FORE, "chest", "f"), (HIND, "root", "h")):
        up = top
        for n, p in chain: nm = f"{n}_{s}"; JOINTS.append((nm, (p[0] * sg, p[1], p[2]), up)); up = nm
        JOINTS.append((f"{pre}toe_{s}", (p[0] * sg, .018, p[2] + .07), up))
P = {n: V(*p) for n, p, _ in JOINTS}
TAIL_END, NECK, CUT = V(0, .49, -.66), (.54, .61), (.535, .495)
THICK = {"root": .17, "spine_1": .18, "spine_2": .20, "chest": .20, "neck_1": .16, "neck_2": .13, "head": .09, "thigh": .11, "arm": .085, "shin": .05, "forearm": .05}


def body(q):
    x = q.copy(); x[..., 0] = np.abs(x[..., 0])
    d = ball(x, (0, .500, .08), (.195, .225, .36)); d = join(d, ball(x, (0, .700, .13), (.105, .105, .20)), .10)                       # 가슴통과 어깨의 혹
    d = join(d, ball(x, (0, .455, -.14), (.190, .175, .32)), .10); d = join(d, ball(x, (0, .520, -.37), (.178, .190, .215)), .09)       # 배와 엉덩이
    d = join(d, neck(x), .07); d = join(d, cone(x, TAIL[0], TAIL[5], .045, .024), .04)
    s, a, f, w, p = [np.array(c) for _, c in FORE]
    g = cone(x, s + [.005, 0, 0], a + [.0, .02, -.02], .095, .098, (.75, 1, 1)); g = join(g, cone(x, a, f + [0, .01, 0], .088, .074, (.88, 1, 1)), .05); d = join(d, g, .06)
    l = join(cone(x, f + [0, .01, -.008], f * .5 + w * .5, .072, .058), cone(x, f * .5 + w * .5, w, .058, .050), .02); d = join(d, join(l, cone(x, w, p, .050, .048), .02), .035); d = join(d, paw(x, p, 1.), .02)
    t, k, h, m = [np.array(c) for _, c in HIND]
    g = cone(x, t + [.004, -.01, .0], k + [-.005, .03, -.01], .135, .090, (.68, 1, 1)); g = join(g, cone(x, t + [0, -.05, -.08], k * .5 + h * .5, .10, .055, (.7, 1, 1)), .06); d = join(d, g, .07)
    l = join(cone(x, k, k * .35 + h * .65, .078, .052, (.9, 1, 1)), cone(x, k * .35 + h * .65, h, .052, .044), .02); d = join(d, join(l, cone(x, h, m, .044, .042), .02), .035); return join(d, paw(x, m, .96), .02)


def neck(x):
    d = cone(x, (0, .630, .20), (0, .690, .50), .165, .120, (.95, 1, 1)); return join(d, cone(x, (0, .53, .24), (0, .635, .52), .125, .090), .06)


def toes(s): return [(dx * s, dz) for dx, dz in ((-.047, .052), (-.025, .070), (0, .077), (.025, .071), (.046, .054))]


def paw(x, p, s):
    d = ball(x, p + [0, -.012, .010], (.060 * s, .036, .062))
    for dx, dz in toes(s): c = V(p[0] + dx, .021, p[2] + dz); d = join(d, cone(x, c + [0, .012, -.030], c + [0, 0, .004], .0175, .0160), .008)
    d = join(d, ball(x, p + [0, -.030, -.015], (.050 * s, .016, .050)), .012); return np.maximum(d, .001 - x[..., 1])


EYE, EYE_R = V(.0330, .8565, .6480), .0082; LOOK = V(.42, .03, .91) / np.linalg.norm(V(.42, .03, .91))
EX = np.cross([0, 1, 0], LOOK); EX /= np.linalg.norm(EX); EY = np.cross(LOOK, EX)
HEAD_AT, HEAD_SCALE, HEAD_MOVE, SHORT = V(0, .825, .50), 1.46, V(0, -.135, .045), .74
W.SHORT = SHORT
grow = lambda p: (W._snout(p, SHORT) - HEAD_AT) * HEAD_SCALE + HEAD_AT + HEAD_MOVE
small = lambda q: W._snout((q - HEAD_AT - HEAD_MOVE) / HEAD_SCALE + HEAD_AT, 1 / SHORT)
lipline = W.lipline


def skull(q):
    o = q.copy(); o[..., 0] = np.abs(o[..., 0]); q = small(q); x = q.copy(); x[..., 0] = np.abs(x[..., 0])
    d = ball(x, (0, .850, .565), (.078, .064, .088)); d = join(d, ball(x, (.046, .828, .598), (.038, .040, .058)), .03)                    # 둥글고 넓은 머리, 두꺼운 볼
    d = join(d, ball(x, (0, .880, .596), (.050, .034, .050)), .03)                                                                # 이마
    d = join(d, cone(x, (0, .840, .640), (0, .8330, .748), .0430, .0300, (.98, 1, 1)), .020); d = join(d, cone(x, (.020, .826, .650), (.0165, .8230, .748), .032, .0215), .014)
    d = join(d, ball(x, (.030, .8705, .636), (.022, .0100, .022)), .012)
    e = q.copy(); e[..., 0] = np.abs(e[..., 0]) - EYE[0]; e[..., 1] -= EYE[1]; e[..., 2] -= EYE[2]; r = np.linalg.norm(e, axis=-1)
    d = join(d, r - EYE_R - .0022, .006); ex, ey, ez = e @ EX, e @ EY, e @ LOOK
    slit = np.maximum(np.abs(ey) - .0056 * np.clip(1 - (ex / .0090) ** 2, 0, 1) ** .6, np.abs(ex) - .0086); d = cut(d, np.maximum(slit, -ez), .0012); d = np.maximum(d, -(r - EYE_R - .0002))
    d = join(d, ball(x, (0, .8410, .7725), (.0200, .0155, .0130)), .006)
    d = cut(d, cone(x, (.0090, .8410, .7875), (.0135, .8400, .778), .0038, .003), .002); d = cut(d, cone(x, (.0135, .8395, .7805), (.0205, .8375, .774), .003, .001), .0015); d = cut(d, cone(x, (0, .834, .788), (0, .817, .780), .0011, .0011), .0015)
    j = cone(x, (.032, .804, .600), (.0145, .800, .725), .030, .0175); j = join(j, cone(x, (0, .799, .66), (0, .7990, .736), .024, .0170), .012)
    hole = cone(x, (0, .816, .645), (0, .8165, .748), .0155, .0125, (1.25, .75, 1)); gap = np.maximum(np.maximum(np.abs(x[..., 1] - lipline(x[..., 2])) - .0014, .633 - x[..., 2]), x[..., 0] - .07)
    d = join(d, j, .012); d = cut(d, gap, .0035); d = cut(d, hole, .002); return join(d * HEAD_SCALE, neck(o) + .004 + .6 * np.maximum(o[..., 2] - .50, 0), .05)


if __name__ == "__main__":
    import fast_simplification as fs
    a = mesh(body, (-.28, -.01, -.72), (.28, .90, .60), .006); b = mesh(skull, (-.20, .42, .40), (.20, .90, .95), .0027)
    a, b = (fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - n / len(f)) for (v, f), n in ((a, 12000), (b, 20000)))
    np.savez(f"{B}/mesh.npz", bv=a[0], bf=a[1], bn=slope(body, a[0].astype(float), .002), hv=b[0], hf=b[1], hn=slope(skull, b[0].astype(float))); print("bbox", a[0].min(0), a[0].max(0), b[0].min(0), b[0].max(0), len(a[1]), len(b[1]))
