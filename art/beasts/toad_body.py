"""갈대등의 몸: 안개 늪에 사는 수레만 한 두꺼비. 등에 진흙과 이끼가 앉고 갈대가 자라, 물에 잠겨 있으면 작은 섬으로 보인다.

gv python toad_body.py <작업 폴더>        그다음 toad_build.py
앉은 키가 약 1이 되게 빚고 게임에서 키운다. y가 위, 머리는 +z, 왼쪽이 +x. 뼈의 이름은 늑대와 같다.
"""
import sys

import numpy as np

B = sys.argv[1]
sys.argv[1:] = [B]
from kit import skeleton                                          # noqa: E402
from wolf_body import ball, cone, cut, join, mesh                 # noqa: E402

V = lambda *a: np.array(a, float)
SPINE = [("root", .40, -.52), ("spine_1", .50, -.32), ("spine_2", .57, -.10), ("chest", .58, .14), ("neck_1", .58, .30), ("neck_2", .58, .38), ("head", .58, .46), ("jaw", .44, .44)]
TAIL = [(.34, -.70), (.33, -.74), (.32, -.77), (.31, -.79), (.30, -.80), (.29, -.81)]
FORE = [(.28, .50, .24), (.37, .40, .28), (.555, .275, .20), (.500, .085, .40), (.490, .045, .45), (.500, .015, .60)]
HIND = [(.22, .30, -.46), (.585, .400, -.04), (.470, .110, -.560), (.540, .055, -.36), (.640, .015, -.08)]
EARS = [(.30, .70, .30), (.36, .74, .10)]
HEAD_END = (0, .50, 1.00)
J = skeleton(SPINE, TAIL, FORE, HIND, EARS)
P = {n: p for n, p, _ in J}
EYE, EYE_R, LOOK = V(.250, .728, .665), .050, V(.60, .06, .80) / np.linalg.norm(V(.60, .06, .80))
# 넓은 입: 앞은 조금 들리고 눈 뒤까지 찢어졌다가 처진다
TILT = .42                       # 눈꼬리가 바깥 위로 올라간다
LIP = lambda x, z: .500 + .035 * np.clip((z - .55) / .40, 0, 1) - .075 * np.clip((.62 - z) / .22, 0, 1) ** 1.5 - .02 * (np.abs(x) / .4) ** 2


def toes(d, root, tips, r, web):
    """발가락과 그 사이의 물갈퀴"""
    for t in tips:
        t = V(*t)
        mid = root * .45 + t * .55 + [0, .022, 0]
        d = join(d, cone(X, root, mid, r * 1.25, r), .025)
        d = join(d, cone(X, mid, t, r, r * .72), .012)
        d = join(d, ball(X, t, (r * 1.0, r * .85, r * 1.15)), .010)
    for a, b in zip(tips[:-1], tips[1:]):
        a, b = V(*a), V(*b)
        for k in (.35, .55, .72):
            p, q = root + (a - root) * k * web, root + (b - root) * k * web
            d = join(d, cone(X, p + [0, .006, 0], q + [0, .006, 0], .013, .013), .018)
    return d


FRONT = [(.375, .016, .600), (.450, .016, .665), (.545, .016, .660), (.635, .016, .585)]
BACK = [(.500, .016, -.060), (.590, .016, .030), (.690, .016, .050), (.765, .016, -.030), (.790, .016, -.170)]


def trunk(q):
    """다리를 뺀 몸통"""
    x = np.concatenate([np.abs(q[..., :1]), q[..., 1:]], -1)
    d = ball(x, (0, .400, -.12), (.455, .345, .60))
    d = join(d, ball(x, (0, .520, -.16), (.330, .290, .50)), .14)          # 솟은 등
    d = join(d, ball(x, (.200, .310, -.06), (.300, .250, .42)), .12)       # 옆으로 퍼진 배
    d = join(d, ball(x, (0, .470, .22), (.400, .285, .36)), .12)           # 어깨
    d = join(d, ball(x, (0, .400, -.60), (.225, .185, .20)), .10)          # 꽁무니
    d = join(d, ball(x, (.150, .600, -.42), (.090, .100, .130)), .09)      # 엉치뼈의 모서리
    d = join(d, ball(x, (0, .300, .46), (.300, .165, .29)), .09)           # 부푼 목주머니
    return d


def body(q):
    global X
    x = X = np.concatenate([np.abs(q[..., :1]), q[..., 1:]], -1)
    d = trunk(q)
    s, a, f, w, p, _ = [V(*c) for c in FORE]
    l = cone(x, s, a, .150, .118)
    l = join(l, cone(x, a, f, .120, .088), .05)
    l = join(l, cone(x, f, f * .5 + w * .5, .090, .086), .04)              # 굵은 아래팔
    l = join(l, cone(x, f * .5 + w * .5, w, .082, .058), .03)
    l = join(l, ball(x, p + [0, .005, .02], (.078, .042, .075)), .03)
    d = join(d, toes(l, p + [0, .0, .02], FRONT, .026, .45), .05)
    t, k, h, m, _ = [V(*c) for c in HIND]
    l = cone(x, t + [.06, .0, .03], k + [-.03, .0, -.02], .185, .128, (1, .95, 1))       # 통통한 허벅지
    l = join(l, ball(x, k, (.112, .108, .115)), .03)
    g = cone(x, k + [.01, -.04, -.02], k * .45 + h * .55, .108, .092)                    # 접힌 정강이
    g = join(g, cone(x, k * .45 + h * .55, h, .090, .062), .03)
    l = join(l, g, .018)
    g = cone(x, h, m, .062, .056)
    g = join(g, ball(x, m + [.02, -.005, .06], (.088, .040, .105)), .03)
    l = join(l, toes(g, m + [.03, -.005, .06], BACK, .025, .86), .02)
    d = join(d, l, .030)
    # 옆구리와 다리의 주름
    d = d + .0065 * np.sin(x[..., 2] * 40 + x[..., 1] * 22) * np.exp(-((x[..., 0] - .42) / .10) ** 2) * (x[..., 1] < .48) * (np.abs(x[..., 2]) < .5)
    d = d + .009 * np.sin(x[..., 2] * 13 + 2 * np.sin(x[..., 1] * 11)) * np.sin(x[..., 1] * 15 + x[..., 0] * 8)
    return np.maximum(d, .001 - x[..., 1])


SCARS = [(.86, .56, .57, .80, .10), (.70, .40, .52, .54, .15), (.66, .46, .53, .60, .15), (.66, .30, .40, .50, -.20), (.62, .36, .36, .56, -.20)]      # 높이와 앞뒤로 적은 두 끝, 어느 쪽


def skull(q):
    x = np.concatenate([np.abs(q[..., :1]), q[..., 1:]], -1)
    d = ball(x, (0, .470, .22), (.400, .285, .36))
    d = join(d, ball(x, (0, .560, .50), (.405, .200, .36)), .10)                       # 넓적한 머리
    d = join(d, ball(x, (0, .560, .74), (.300, .125, .25)), .08)                       # 뭉툭한 주둥이
    d = join(d, cone(x, (.150, .690, .46), (.105, .625, .88), .075, .040), .07)        # 이마에서 코까지의 능선
    d = join(d, ball(x, (.300, .660, .30), (.105, .085, .190)), .035)                  # 귀 뒤의 독샘
    d = cut(d, ball(x, (0, .735, .56), (.095, .045, .19)), .07)                        # 두 눈 사이의 골
    d = join(d, ball(x, EYE - LOOK * .035, (.108, .088, .115)), .075)                  # 불거진 눈두덩
    e = x - EYE
    r = np.linalg.norm(e, axis=-1)
    d = join(d, r - EYE_R - .013, .02)
    d = join(d, cone(x, (.165, .752, .755), (.345, .835, .600), .036, .040), .030)      # 안쪽으로 처진 눈썹뼈
    d = join(d, ball(x, (.345, .850, .560), (.030, .060, .034)), .022)                  # 뿔처럼 솟은 눈가
    ex = np.cross([0, 1, 0], LOOK); ex = ex / np.linalg.norm(ex); ey = np.cross(LOOK, ex)
    ex, ey = ex * np.cos(TILT) + ey * np.sin(TILT), ey * np.cos(TILT) - ex * np.sin(TILT)
    a, b, c = e @ ex, e @ ey, e @ LOOK
    slit = np.maximum(np.abs(b + .003) - .025 * np.clip(1 - (a / .049) ** 2, 0, 1) ** .6, np.abs(a) - .047)
    d = cut(d, np.maximum(slit, -c), .008)
    d = np.maximum(d, -(r - EYE_R - .0008))
    d = cut(d, ball(x, (.070, .640, .935), (.017, .013, .020)), .010)                  # 콧구멍
    d = join(d, ball(x, (.330, .570, .47), (.018, .052, .052)), .012)                  # 고막
    # 아래턱과 목
    j = ball(x, (0, .425, .56), (.375, .110, .36))
    j = join(j, ball(x, (0, .430, .78), (.270, .080, .19)), .06)
    j = join(j, ball(x, (0, .330, .48), (.290, .150, .29)), .08)
    d = join(d, j, .035)
    lip = LIP(x[..., 0], x[..., 2])
    gap = np.maximum(np.abs(x[..., 1] - lip) - .0085 - .020 * np.clip((x[..., 2] - .55) / .35, 0, 1), .42 - x[..., 2])
    d = d - .012 * np.exp(-((x[..., 1] - lip - .022) / .016) ** 2) * (x[..., 2] > .44)          # 도톰한 입술
    d = cut(d, gap, .007)
    hole = ball(x, (0, .518, .63), (.325, .050, .325))
    d = cut(d, hole, .006)
    for (y0, z0, y1, z1, x0) in SCARS:                                                    # 깊은 흉터. 한쪽에만 있다
        k = np.clip(((x[..., 2] - z0) * (z1 - z0) + (x[..., 1] - y0) * (y1 - y0)) / ((z1 - z0) ** 2 + (y1 - y0) ** 2), 0, 1)
        w = np.hypot(x[..., 2] - z0 - k * (z1 - z0), x[..., 1] - y0 - k * (y1 - y0))
        side = np.sign(x0) * q[..., 0] > abs(x0)
        d = d + side * (.015 * np.exp(-(w / .010) ** 2) - .006 * np.exp(-((w - .022) / .010) ** 2))
    return d + .004 * np.sin(x[..., 2] * 21 + 2 * np.sin(x[..., 0] * 17)) * np.sin(x[..., 0] * 23 + x[..., 1] * 9)


def vertex_normals(v, f):
    n = np.zeros_like(v)
    g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for k in range(3):
        np.add.at(n, f[:, k], g)
    n *= np.sign((n * (v - v.mean(0))).sum())        # 늘 바깥을 본다
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def warts(v, n, rng, count, near):
    """등과 다리의 사마귀. 크기가 저마다 다르고, 등 위쪽과 독샘에 몰려 있다"""
    from scipy.spatial import cKDTree
    keep = 1.0 * (n[:, 1] > -.15) * (v[:, 1] > .10) * near(v)
    i = rng.choice(len(v), count, replace=False, p=keep / keep.sum())
    r = rng.lognormal(np.log(.0150), .52, count).clip(.006, .042)
    out, mark = np.zeros(len(v)), np.zeros(len(v))
    tree = cKDTree(v)
    for c, s in zip(i, r):
        for j in tree.query_ball_point(v[c], s * 1.7):
            t = np.linalg.norm(v[j] - v[c]) / s
            h = np.clip(1 - (t / 1.35) ** 2, 0, 1) ** 1.4
            out[j] = max(out[j], h * s * .62); mark[j] = max(mark[j], h)
    return out, mark


if __name__ == "__main__":
    import fast_simplification as fs
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(21)
    a = mesh(body, (-.90, -.01, -.95), (.90, .98, .78), .0095)
    b = mesh(skull, (-.50, .14, .02), (.50, .94, 1.08), .0062)
    eye = lambda v: np.linalg.norm(np.c_[np.abs(v[:, 0]), v[:, 1:]] - EYE, axis=1) > .105
    out = {}
    for n, (v, f), count, many in (("body", a, 15000, 520), ("head", b, 15000, 260)):
        f = f[(v[f][:, :, 2] < .36).all(1) | (v[f][:, :, 1] < .30).all(1) | (np.abs(v[f][:, :, 0]) > .46).all(1)] if n == "body" else f[(v[f][:, :, 2] > .27).any(1) & (v[f][:, :, 1] > .25).any(1)]
        used, f = np.unique(f, return_inverse=True)
        v, f = v[used].astype(float), f.reshape(-1, 3)
        nn = vertex_normals(v, f)
        lip = (lambda q: (np.abs(q[:, 1] - LIP(q[:, 0], q[:, 2])) > .035) * eye(q) * (.45 + .55 * (q[:, 2] < .62))) if n == "head" else (lambda q: (.25 + .75 * (q[:, 1] > .42)))
        push, mark = warts(v, nn, rng, many, lip)
        v = v + nn * push[:, None]
        nn = vertex_normals(v, f)
        s, g = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - count / len(f))
        near = cKDTree(v).query(s)[1]
        out |= {n + "/v": s.astype(float), n + "/f": g, n + "/n": nn[near], n + "/m": mark[near]}
        print(n, len(s), len(g), s.min(0).round(2), s.max(0).round(2))
    np.savez(f"{B}/toad_mesh.npz", **out)
