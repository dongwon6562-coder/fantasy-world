"""이끼엄니의 몸: 숲에 사는 집채만 한 늙은 멧돼지. 늑대와 같이 둥근 덩어리를 이어 빚는다.

gv python tusker_body.py <작업 폴더>        그다음 tusker_build.py
어깨 높이가 약 1이 되게 빚고 게임에서 네 배로 키운다. y가 위, 머리는 +z, 왼쪽이 +x. 뼈의 이름은 늑대와 같다.
"""
import sys

import numpy as np

B = sys.argv[1]
sys.argv[1:] = [B]
from kit import skeleton                                          # noqa: E402
from wolf_body import ball, cone, cut, join, mesh, slope          # noqa: E402

V = lambda *a: np.array(a, float)
SPINE = [("root", .74, -.50), ("spine_1", .81, -.28), ("spine_2", .87, -.04), ("chest", .85, .20), ("neck_1", .79, .44), ("neck_2", .72, .58), ("head", .655, .72), ("jaw", .52, .84)]
TAIL = [(.80, -.785), (.72, -.835), (.63, -.86), (.54, -.87), (.45, -.87), (.36, -.865)]
FORE = [(.195, .84, .22), (.245, .60, .35), (.250, .43, .235), (.238, .205, .285), (.238, .070, .305), (.238, .015, .40)]
HIND = [(.150, .68, -.50), (.225, .455, -.395), (.205, .250, -.615), (.205, .070, -.575), (.205, .015, -.485)]
EARS = [(.125, .775, .735), (.265, .90, .665)]
HEAD_END = (0, .42, 1.30)
J = skeleton(SPINE, TAIL, FORE, HIND, EARS)
P = {n: p for n, p, _ in J}
EYE, EYE_R, LOOK = V(.1235, .640, .968), .0165, V(.86, .10, .42) / np.linalg.norm(V(.86, .10, .42))
LIP = lambda z: np.interp(z, [.82, .95, 1.10, 1.30], [.545, .478, .436, .398])


def body(q):
    x = q.copy()
    x[..., 0] = np.abs(x[..., 0])
    d = ball(x, (0, .650, .12), (.300, .335, .43))
    d = join(d, ball(x, (0, .800, .16), (.185, .255, .36)), .12)            # 어깨의 혹
    d = join(d, ball(x, (0, .600, -.20), (.275, .270, .40)), .12)           # 배
    d = join(d, ball(x, (0, .640, -.50), (.215, .255, .29)), .12)           # 엉덩이
    d = join(d, cone(x, (0, .88, .12), (0, .80, -.52), .10, .075), .10)     # 등줄기
    d = join(d, cone(x, (0, .74, .34), (0, .640, .74), .250, .185, (.95, 1.08, 1)), .12)
    d = join(d, ball(x, (0, .47, .36), (.175, .150, .20)), .10)             # 앞가슴
    d = join(d, cone(x, (0, TAIL[0][0], TAIL[0][1]), (0, TAIL[2][0], TAIL[2][1]), .034, .024), .04)
    d = join(d, cone(x, (0, TAIL[2][0], TAIL[2][1]), (0, TAIL[5][0], TAIL[5][1]), .024, .013), .02)
    s, a, f, w, p, _ = [V(*c) for c in FORE]
    g = cone(x, s + [.02, -.02, 0], a + [.0, .02, -.02], .150, .125, (.72, 1, 1))      # 어깨판
    g = join(g, cone(x, a + [0, .02, -.03], f + [0, .01, 0], .115, .088, (.85, 1, 1)), .06)
    d = join(d, g, .06)
    l = cone(x, f + [0, .02, -.01], f * .5 + w * .5, .098, .076, (.95, 1, 1))
    l = join(l, cone(x, f * .5 + w * .5, w, .070, .060), .03)
    l = join(l, ball(x, w, (.066, .072, .068)), .02)                        # 앞무릎
    l = join(l, cone(x, w, p + [0, .02, -.005], .056, .056), .03)
    d = join(d, l, .035)
    d = join(d, ankle(x, p, 1.0), .02)
    t, k, h, m, _ = [V(*c) for c in HIND]
    g = cone(x, t + [.02, -.02, 0], k + [-.01, .02, 0], .190, .118, (.66, 1, 1))
    g = join(g, cone(x, t + [.01, -.08, -.08], k * .4 + h * .6, .130, .055, (.62, 1, 1)), .07)
    d = join(d, g, .07)
    l = join(cone(x, k, k * .4 + h * .6, .105, .066, (.85, 1, 1)), cone(x, k * .4 + h * .6, h, .064, .055), .03)
    l = join(l, ball(x, h + [0, .015, -.012], (.046, .058, .050)), .02)     # 뒤꿈치
    l = join(l, cone(x, h, m + [0, .02, 0], .053, .053), .03)
    d = join(d, l, .035)
    d = join(d, ankle(x, m, .95), .02)
    # 목덜미와 겨드랑이의 굵은 주름, 살의 울퉁불퉁함
    fold = .0075 * np.sin(x[..., 2] * 44 + x[..., 1] * 12) * np.exp(-((x[..., 2] - .52) / .10) ** 2) * (x[..., 1] < .75)
    lump = .006 * np.sin(x[..., 2] * 17 + 2 * np.sin(x[..., 1] * 13)) * np.sin(x[..., 1] * 19 + x[..., 0] * 9)
    return d + fold + lump


def ankle(x, p, s):
    """굽 위의 두툼한 발목과 뒤에 달린 며느리발톱"""
    d = ball(x, p + [0, .012, .004], (.060 * s, .050, .064 * s))
    d = join(d, ball(x, p + [0, -.010, .030], (.058 * s, .035, .055 * s)), .02)
    return d


def skull(q):
    x = q.copy()
    x[..., 0] = np.abs(x[..., 0])
    d = cone(x, (0, .74, .34), (0, .640, .74), .250, .185, (.95, 1.08, 1))
    d = join(d, ball(x, (0, .665, .80), (.160, .165, .190)), .07)
    d = join(d, cone(x, (0, .640, .92), (0, .475, 1.255), .134, .078, (1.0, 1.06, 1)), .06)     # 긴 주둥이
    d = join(d, cone(x, (0, .765, .74), (0, .560, 1.12), .060, .038, (1.2, 1, 1)), .05)          # 이마에서 콧등
    d = join(d, ball(x, (.118, .560, .84), (.075, .118, .130)), .05)                             # 턱 근육
    d = join(d, cone(x, (.100, .692, .885), (.116, .674, .990), .042, .028), .025)                # 눈썹뼈
    d = join(d, cone(x, (.120, .585, .93), (.088, .520, 1.10), .036, .022), .035)                # 광대
    d = join(d, ball(x, (.152, .560, .985), (.024, .028, .026)), .022)                           # 늙은 수컷의 혹
    d = join(d, ball(x, (.108, .505, 1.115), (.032, .042, .055)), .025)                          # 엄니가 밀어 올린 입술
    d = join(d, ball(x, (.086, .475, 1.195), (.022, .030, .040)), .02)
    d = cut(d, ball(x, (.160, .640, .985), (.030, .018, .026)), .02)                            # 눈구멍
    e = x - EYE
    r = np.linalg.norm(e, axis=-1)
    d = join(d, r - EYE_R - .0055, .014)                                                         # 눈꺼풀
    ex = np.cross([0, 1, 0], LOOK); ex = ex / np.linalg.norm(ex); ey = np.cross(LOOK, ex)
    a, b, c = e @ ex, e @ ey, e @ LOOK
    slit = np.maximum(np.abs(b + .001) - .0100 * np.clip(1 - (a / .0175) ** 2, 0, 1) ** .6, np.abs(a) - .0168)
    d = cut(d, np.maximum(slit, -c), .0025)
    d = np.maximum(d, -(r - EYE_R - .0004))
    # 코: 넓적한 판과 콧구멍
    n = V(0, .440, 1.290)
    tilt = V(0, -.22, .975)
    o = x - n
    along = o @ tilt
    up = o[..., 1] - along * tilt[1]
    disc = np.sqrt((o[..., 0] / 1.12) ** 2 + (up * 1.08) ** 2)
    d = join(d, np.maximum(disc - .078, np.abs(along) - .013), .016)
    d = cut(d, cone(x, (.032, .444, 1.33), (.036, .452, 1.268), .0165, .012, (.9, 1.25, 1)), .006)
    for i in range(7):                                                                           # 콧등의 주름
        z = 1.03 + i * .031
        d = d + .0022 * np.exp(-((x[..., 2] - z - (.52 - x[..., 1]) * .5) / .0075) ** 2) * (x[..., 1] > LIP(x[..., 2]) + .02)
    # 아래턱
    j = cone(x, (.095, .500, .82), (.048, .385, 1.15), .082, .044)
    j = join(j, cone(x, (0, .460, .86), (0, .372, 1.205), .082, .040, (1.25, .85, 1)), .04)
    d = join(d, j, .022)
    gap = np.maximum(np.maximum(np.abs(x[..., 1] - LIP(x[..., 2])) - .0032, .985 - x[..., 2]), x[..., 0] - .22)
    d = cut(d, gap, .006)
    hole = cone(x, (0, LIP(1.02), 1.02), (0, LIP(1.21), 1.21), .036, .026, (1.7, .62, 1))
    return cut(d, hole, .004)


if __name__ == "__main__":
    import fast_simplification as fs
    a = mesh(body, (-.45, -.01, -.95), (.45, 1.12, .95), .0105)
    b = mesh(skull, (-.30, .28, .52), (.30, 1.0, 1.36), .0052)
    out = {}
    for n, (v, f), fn, count, h in (("body", a, body, 12000, .004), ("head", b, skull, 15000, .002)):
        f = f[(v[f][:, :, 2] < .655).all(1)] if n == "body" else f[(v[f][:, :, 2] > .60).any(1)]
        v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - count / len(f))
        used, f = np.unique(f, return_inverse=True)
        v, f = v[used].astype(float), f.reshape(-1, 3)
        out |= {n + "/v": v, n + "/f": f, n + "/n": slope(fn, v, h)}
        print(n, len(v), len(f), v.min(0).round(2), v.max(0).round(2))
    np.savez(f"{B}/tusker_mesh.npz", **out)
