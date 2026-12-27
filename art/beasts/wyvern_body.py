"""비룡의 몸: 바람 부는 산꼭대기에 사는, 앞다리가 날개인 용. 늑대와 같이 둥근 덩어리를 이어 빚는다.

gv python wyvern_body.py <작업 폴더>        그다음 wyvern_build.py
미터, y가 위, 머리는 +z, 왼쪽이 +x. 코에서 꼬리 끝까지 약 7m, 펼친 날개 약 9m, 어깨 높이 약 1.9m.
기준 자세는 날개를 옆으로 편 모습이다. 걸을 때는 날개를 접고 손목으로 땅을 짚는다.
"""
import sys

import numpy as np

B = sys.argv[1]
sys.argv[1:] = [B]
from wolf_body import ball, cone, cut, join, mesh, slope          # noqa: E402

V = lambda *a: np.array(a, float)
HEAD = V(0, 2.46, 1.94)
BIG = 1.26                         # 머리의 크기
SHORT = .80                        # 눈 앞쪽 주둥이를 줄인 정도
pull = lambda z: np.where(z > .2, .2 + (z - .2) / SHORT, z)       # 실제 자리에서 빚을 때의 자리로
push = lambda z: np.where(z > .2, .2 + (z - .2) * SHORT, z)
NECK = [V(0, 1.80, .78), V(0, 1.98, 1.10), V(0, 2.18, 1.38), V(0, 2.36, 1.66)]
TAIL = [V(0, 1.50, -1.12), V(0, 1.45, -1.54), V(0, 1.40, -1.98), V(0, 1.35, -2.42), V(0, 1.30, -2.86), V(0, 1.26, -3.30), V(0, 1.22, -3.74), V(0, 1.19, -4.18), V(0, 1.17, -4.60)]
JOINTS = [("root", (0, 1.52, -.75), None), ("spine_1", (0, 1.62, -.36), "root"), ("spine_2", (0, 1.70, .0), "spine_1"), ("chest", (0, 1.74, .34), "spine_2")]
JOINTS += [(f"neck_{i + 1}", NECK[i], "chest" if i == 0 else f"neck_{i}") for i in range(4)]
JOINTS += [("head", HEAD, "neck_4"), ("jaw", HEAD + V(0, -.085, .05) * BIG, "head")]
JOINTS += [(f"tail_{i}", TAIL[i], "root" if i == 0 else f"tail_{i - 1}") for i in range(8)]
SHOULDER, ELBOW, WRIST = V(.33, 1.80, .42), V(1.02, 1.82, -.20), V(2.05, 1.80, .46)
# 손가락: 손목에서 가운데 마디, 끝
FINGER = [(V(3.30, 1.88, .40), V(4.62, 1.78, -.30)), (V(3.08, 1.87, -.34), V(3.98, 1.76, -1.42)), (V(2.56, 1.86, -.72), V(2.98, 1.75, -1.98)), (V(2.02, 1.84, -.60), V(1.78, 1.74, -1.86))]
HIND = [("thigh", V(.23, 1.44, -.72)), ("shin", V(.42, 1.00, -.34)), ("hock", V(.41, .48, -.86)), ("foot", V(.41, .085, -.66))]
for s, sg in (("l", 1), ("r", -1)):
    M = V(sg, 1, 1)
    JOINTS += [(f"arm_{s}", SHOULDER * M, "chest"), (f"forearm_{s}", ELBOW * M, f"arm_{s}"), (f"wrist_{s}", WRIST * M, f"forearm_{s}")]
    for i, (a, b) in enumerate(FINGER):
        JOINTS += [(f"finger_{i}a_{s}", (WRIST + (a - WRIST) * .03) * M, f"wrist_{s}"), (f"finger_{i}b_{s}", a * M, f"finger_{i}a_{s}")]
    up = "root"
    for n, p in HIND:
        JOINTS.append((f"{n}_{s}", p * M, up))
        up = f"{n}_{s}"
    JOINTS.append((f"toe_{s}", (HIND[3][1] + [0, -.055, .16]) * M, up))
NAMES = [j[0] for j in JOINTS]
ID = {n: i for i, n in enumerate(NAMES)}
AT = np.array([j[1] for j in JOINTS], float)


def fold(x, c, way, wide, gap, deep):
    """살갗의 접힌 주름"""
    t = (x - c) @ np.array(way)
    return deep * np.sin(t * 2 * np.pi / gap) * np.exp(-np.sum(((x - c) / wide) ** 2, -1))


def neck(x):
    d = cone(x, (0, 1.70, .42), NECK[1], .300, .195, (.88, 1, 1))
    d = join(d, cone(x, NECK[1], NECK[3], .195, .150, (.88, 1, 1)), .10)
    d = join(d, cone(x, NECK[3], HEAD + [0, -.01, .02], .142, .128, (.92, 1, 1)), .08)
    d = join(d, cone(x, (.10, 1.78, .72), HEAD + [.075, -.03, -.06], .075, .050), .05)      # 목 옆의 힘줄
    d = join(d, cone(x, (.045, 1.52, .80), HEAD + [.030, -.115, .00], .066, .046), .06)
    return d


def trunk(q):
    """팔다리를 뺀 몸통과 목과 꼬리"""
    x = q.copy()
    x[..., 0] = np.abs(x[..., 0])
    d = ball(x, (0, 1.60, .24), (.335, .40, .56))                                    # 가슴통
    d = join(d, ball(x, (0, 1.40, .42), (.20, .27, .34)), .12)                        # 나는 짐승의 두꺼운 앞가슴
    d = join(d, ball(x, (0, 1.58, -.32), (.275, .30, .48)), .14)                      # 잘록한 허리
    d = join(d, ball(x, (0, 1.53, -.82), (.265, .27, .40)), .12)                      # 엉덩이
    d = join(d, cone(x, (0, 1.92, .36), (0, 1.70, -.95), .085, .075), .12)            # 등줄기
    d = join(d, cone(x, (.17, 1.86, .52), (.13, 1.74, -.55), .10, .07), .10)          # 등 근육
    d = join(d, neck(x), .12)
    r = [.215, .172, .140, .113, .090, .070, .052, .037, .022]
    for i in range(8):
        d = join(d, cone(x, TAIL[i], TAIL[i + 1], r[i], r[i + 1], (.92, 1, 1)), .012 if i else .14)
    d = join(d, cone(x, (.10, 1.50, -.95), TAIL[2] + [.075, .02, 0], .13, .055), .08)       # 꼬리 뿌리의 근육
    return d


def body(q):
    x = q.copy()
    x[..., 0] = np.abs(x[..., 0])
    d = trunk(x)
    # 날개의 어깨와 팔
    d = join(d, ball(x, SHOULDER + [-.02, .0, -.03], (.20, .19, .27)), .10)
    d = join(d, cone(x, (.18, 1.45, .50), SHOULDER + [.22, -.03, -.17], .165, .085), .10)    # 가슴에서 팔로 가는 힘살
    d = join(d, cone(x, (.14, 1.90, .10), SHOULDER + [.20, .05, -.20], .11, .075), .09)
    g = join(cone(x, SHOULDER, SHOULDER * .45 + ELBOW * .55, .155, .128, (1, .95, 1)), cone(x, SHOULDER * .45 + ELBOW * .55, ELBOW, .126, .082), .06)
    g = join(g, cone(x, SHOULDER + [.12, -.02, -.20], ELBOW + [-.06, 0, -.03], .085, .050), .05)
    g = join(g, ball(x, ELBOW, (.080, .076, .080)), .04)
    a = ELBOW * .6 + WRIST * .4
    g = join(g, cone(x, ELBOW + [.05, 0, .02], a, .100, .088), .05)
    g = join(g, cone(x, a, WRIST, .084, .054), .05)
    g = join(g, cone(x, ELBOW + [.02, .02, .06], a + [.05, .01, .06], .055, .030), .04)
    g = join(g, ball(x, WRIST, (.080, .066, .078)), .04)
    d = join(d, g, .07)
    # 뒷다리
    t, k, h, m = [p for _, p in HIND]
    g = cone(x, t + [.03, 0, 0], k + [-.01, .03, -.02], .255, .140, (.74, 1, 1))
    g = join(g, cone(x, t + [.03, -.04, -.12], k * .4 + h * .6, .185, .072, (.68, 1, 1)), .09)
    d = join(d, g, .11)
    d = join(d, ball(x, k + [0, 0, .015], (.082, .100, .085)), .07)
    l = join(cone(x, k, k * .5 + h * .5, .128, .086, (.9, 1, 1)), cone(x, k * .5 + h * .5, h, .084, .060), .04)
    l = join(l, cone(x, h + [0, .16, -.045], h + [0, -.03, -.03], .026, .042), .035)          # 뒤꿈치 힘줄
    l = join(l, cone(x, h, m, .068, .070), .035)
    d = join(d, l, .05)
    d = join(d, foot(x, m), .035)
    # 주름: 겨드랑이, 무릎 뒤, 목덜미, 옆구리의 갈비
    d = d + fold(x, V(.30, 1.55, .10), (.25, .1, 1), (.20, .22, .30), .135, .006)
    d = d + fold(x, V(.0, 1.80, .92), (0, .55, .83), (.4, .30, .16), .105, .005)
    d = d + fold(x, k * .7 + t * .3 + [0, -.12, -.22], (0, .9, -.3), (.2, .12, .12), .085, .004)
    d = d + fold(x, ELBOW + [.0, 0, .12], (.8, 0, .55), (.12, .2, .10), .075, .003)
    return d


def foot(x, p):
    d = ball(x, p + [0, -.012, .015], (.080, .062, .100))
    for dx, dz, r in ((-.075, .16, .034), (0, .205, .037), (.075, .16, .034)):                # 앞발가락 셋
        a, b = p + [dx * .45, .0, .04], V(p[0] + dx, .046, p[2] + dz)
        m = (a + b) / 2 + [0, .024, 0]
        d = join(d, join(cone(x, a, m, r * 1.05, r), cone(x, m, b, r, r * .82), .015), .025)
        d = join(d, ball(x, m, (r * 1.12, r * 1.05, r * 1.1)), .012)
    d = join(d, cone(x, p + [0, -.01, -.05], V(p[0] - .01, .042, p[2] - .15), .036, .026), .025)   # 뒷발가락
    return np.maximum(d, .001 - x[..., 1])


LIP = lambda z: -.082 - .020 * np.clip(z / .7, 0, 1) + .010 * np.sin(np.clip(z - .10, 0, 1) * 12.5) * np.clip((z - .1) / .2, 0, 1)      # 물결치는 입술 선(머리 뼈에서 잰 높이)


def skull(q):
    x = q.copy()
    x[..., 0] = np.abs(x[..., 0])
    base = neck(x) / BIG
    x = (x - HEAD) / BIG
    x[..., 2] = pull(x[..., 2])
    d = join(base, ball(x, (0, .018, .065), (.124, .112, .175)), .05)
    d = join(d, cone(x, (0, .012, .18), (0, -.036, .640), .110, .066, (.98, .86, 1)), .06)       # 긴 주둥이
    d = join(d, cone(x, (0, .070, .22), (0, .004, .640), .036, .026), .035)                       # 콧등 마루
    d = join(d, ball(x, (0, -.024, .668), (.062, .050, .062)), .03)
    d = join(d, cone(x, (0, -.055, .690), (0, -.092, .708), .026, .012, (1.2, 1, 1)), .02)            # 부리처럼 굽은 코끝                                # 코
    d = join(d, ball(x, (.030, .012, .665), (.026, .022, .042)), .018)                              # 콧구멍 둔덕
    d = join(d, cone(x, (.094, .094, .07), (.073, .060, .315), .037, .020), .020)                    # 눈두덩
    d = join(d, cone(x, (.105, -.008, .16), (.075, -.030, .42), .036, .016), .025)                  # 광대
    d = join(d, ball(x, (.098, -.062, .075), (.050, .078, .115)), .035)                             # 턱 근육
    d = join(d, cone(x, (.080, -.052, .13), (.036, -.074, .655), .030, .024), .02)                   # 윗입술
    d = cut(d, ball(x, (.114, .045, .216), (.032, .0195, .042)), .012)                              # 눈구멍
    d = cut(d, ball(x, (.036, .016, .708), (.0095, .0085, .022)), .006)
    d = cut(d, cone(x, (.036, .016, .695), (.052, .024, .660), .0075, .003), .005)
    # 콧등의 비늘 혹
    for i in range(6):
        z = .30 + i * .058
        d = join(d, ball(x, (.026 - i * .001, .078 - (z - .22) * .155, z), (.0135, .012, .022)), .008)
    j = join(cone(x, (.084, -.112, .045), (.036, -.121, .625), .056, .028), cone(x, (0, -.130, .06), (0, -.128, .640), .060, .032, (1.25, .85, 1)), .035)
    j = join(j, ball(x, (0, -.126, .655), (.042, .031, .036)), .02)                                 # 턱 끝
    d = join(d, j, .014)
    lip = LIP(x[..., 2])
    gap = np.maximum(np.maximum(np.abs(x[..., 1] - lip) - .0045, .10 - x[..., 2]), x[..., 0] - .2)
    hole = cone(x, (0, -.095, .29), (0, -.106, .59), .044, .028, (1.1, .62, 1))
    d = cut(d, gap, .007)
    d = cut(d, hole, .006)
    d = d + fold(x, V(0, -.13, -.04), (0, .2, 1), (.3, .09, .09), .040, .0022)
    return d * BIG


CHILD = {}
for n_, _, up_ in JOINTS:
    CHILD.setdefault(up_, []).append(n_)


def weights(q, head=False):
    """점마다 가까운 뼈 토막의 몫"""
    W = np.zeros((len(q), len(NAMES)))
    side = q[:, 0]
    for i, n in enumerate(NAMES):
        if n.startswith("finger"):
            continue
        ends = [AT[ID[c]] for c in CHILD.get(n, []) if not c.startswith(("thigh", "arm", "jaw", "finger"))]
        a = AT[i]
        b = ends[0] if ends else a + (V(0, 0, .5) if n == "head" else V(0, -.03, .4) if n == "jaw" else V(0, 0, .05) if "toe" in n else TAIL[8] - TAIL[7] if n == "tail_7" else V(0, 0, 0))
        if n == "root":
            b = TAIL[0]
        ab = b - a
        t = np.clip(((q - a) @ ab) / (ab @ ab + 1e-9), 0, 1)
        r = np.linalg.norm(q - a - t[:, None] * ab, axis=1)
        wide = .42 if n in ("root", "spine_1", "spine_2", "chest") else .25 if n.startswith(("neck", "head", "thigh")) else .20 if n.startswith("arm") else .13
        if n.startswith("tail"):
            wide = .24 - .02 * int(n[-1])
        W[:, i] = np.exp(-(r / wide) ** 2 * 2.4) + 1e-14
        if n.endswith(("_l", "_r")):
            W[:, i] *= np.clip(side * (1 if n.endswith("_l") else -1) / .10 + .3, 0, 1)
    W[:, ID["jaw"]] = 0
    p = (q - HEAD) / BIG
    p[:, 2] = pull(p[:, 2])
    W[p[:, 2] > .16] = np.eye(len(NAMES))[ID["head"]]
    jaw = np.clip((LIP(p[:, 2]) - p[:, 1]) / .010 + .5, 0, 1) * np.clip((p[:, 2] - .03) / .09, 0, 1)
    W /= W.sum(1, keepdims=True)
    W *= (1 - jaw)[:, None]
    W[:, ID["jaw"]] = jaw
    return W


def shade(fn, v, n):
    """몸이 스스로 가리는 정도(1이 환함)"""
    s = np.ones(len(v))
    for h, k in ((.03, .30), (.08, .30), (.18, .28), (.40, .20)):
        s -= k * np.clip(1 - fn(v + n * h) / h, 0, 1)
    return np.clip(s, .12, 1)


if __name__ == "__main__":
    import fast_simplification as fs
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    a = mesh(body, (-2.20, -.02, -4.70), (2.20, 2.70, 2.10), .022)
    b = mesh(skull, (-.26, 2.02, 1.62), (.26, 2.72, 2.90), .0075)
    out = {}
    for n, (v, f), fn, count, h in (("body", a, body, 26000, .008), ("head", b, skull, 15000, .003)):
        f = f[(v[f][:, :, 2] < 1.80).all(1)] if n == "body" else f[(v[f][:, :, 2] > 1.74).any(1)]
        whole = connected_components(coo_matrix((np.ones(f.size), (f.ravel(), np.roll(f, 1, 1).ravel())), shape=(len(v), len(v))))[1]
        f = f[whole[f[:, 0]] == np.bincount(whole[f[:, 0]]).argmax()]      # 떨어져 나간 부스러기는 버린다
        v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - count / len(f))
        used, f = np.unique(f, return_inverse=True)
        v, f = v[used].astype(float), f.reshape(-1, 3)
        nn = slope(fn, v, h)
        out |= {n + "/v": v, n + "/f": f, n + "/n": nn, n + "/w": weights(v), n + "/s": shade(fn, v, nn)}
        print(n, len(v), len(f), v.min(0).round(2), v.max(0).round(2))
    np.savez(f"{B}/wyvern_mesh.npz", names=NAMES, joints=AT, parents=[ID.get(j[2], -1) for j in JOINTS], **out)
