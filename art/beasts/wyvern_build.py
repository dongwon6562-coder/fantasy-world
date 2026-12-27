"""비룡의 살갗을 펴고 날개막, 뿔, 발톱, 이, 배의 비늘판을 달아 내보낸다.  gv python wyvern_build.py <작업 폴더> <출력.glb>"""
import os
import subprocess
import sys

import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree

B, OUT = sys.argv[1:3]
HERE = os.path.dirname(os.path.abspath(__file__))
sys.argv[1:] = [B]
from wyvern_body import BIG, ELBOW, FINGER, HEAD, HIND, LIP, NECK, pull, push, SHOULDER, TAIL, V, WRIST, body, skull, trunk          # noqa: E402

d = np.load(f"{B}/wyvern_mesh.npz")
NAMES = [str(n) for n in d["names"]]
ID = {n: i for i, n in enumerate(NAMES)}
g = np.random.default_rng(5)
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
parts = {}


def put(name, v, f, uv, n, c, w):
    parts.setdefault(name, []).append((v, f, uv, n, c, w))


def noise(p, f):
    p = p * f
    return (np.sin(p[:, 0] * 1.7 + np.sin(p[:, 1] * 2.3)) + np.sin(p[:, 1] * 2.1 + np.sin(p[:, 2] * 1.9)) + np.sin(p[:, 2] * 1.6 + np.sin(p[:, 0] * 2.7))) / 3


# 등뼈를 따라가는 부드러운 줄: 살갗의 그림이 이 줄을 감싸며 돈다. 굵기에 맞춰 비늘도 커지고 작아진다
way = np.array([TAIL[8] + (TAIL[8] - TAIL[7]), *TAIL[::-1], (0, 1.53, -.75), (0, 1.60, -.36), (0, 1.63, .0), (0, 1.66, .34), *NECK, HEAD, HEAD + [0, -.05, 1.2]])
s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(way, axis=0), axis=1))]
fine = np.arange(0, s[-1], .02)
SPINE = np.stack([gaussian_filter1d(np.interp(fine, s, way[:, i]), 9, mode="nearest") for i in range(3)], -1)
SPINE_T = unit(np.gradient(SPINE, axis=0))
TREE = cKDTree(SPINE)


def spine_at(p):
    i = TREE.query(p * [0, 1, 1])[1]
    t = SPINE_T[i]
    l = i * .02 + ((p - SPINE[i]) * t).sum(1)
    up = np.cross(t, [1., 0, 0])
    o = p - SPINE[i]
    return l, np.arctan2(o[:, 0], (o * up).sum(1)), np.linalg.norm(o - (o * t).sum(1)[:, None] * t, axis=1)


def coat(p, n):
    """등은 어두운 잿빛에 얼룩, 배는 누런 흙빛. 등에는 가로로 어두운 띠가 진다"""
    l, k, _ = spine_at(p)
    low = smooth(1.55, 2.6, np.abs(k)) * smooth(.25, -.45, n[:, 1])
    m = noise(p, 3.1) * .5 + noise(p + 3, 8.0) * .5
    c = np.array([.088, .086, .078]) + np.clip(m + .1, 0, 1)[:, None] * np.array([.085, .066, .042])
    side = smooth(.6, 1.7, np.abs(k))[:, None]
    c = c * (1 - side) + (np.array([.160, .132, .098]) * (1 + .4 * m)[:, None]) * side
    band = smooth(.35, .95, np.sin(l * 9.5 + .8 * np.sin(p[:, 0] * 5 + l * 3))) * (1 - smooth(.7, 1.7, np.abs(k))) * .55
    c = c * (1 - band[:, None])
    return c * (1 - low[:, None]) + np.array([.330, .245, .150]) * low[:, None]


def axis_chart(p, a, b, many):
    t = unit(b - a)
    side = unit(np.cross(t, [0, .3, 1.]))
    up = np.cross(side, t)
    o = p - a
    r = np.linalg.norm(o - (o @ t)[:, None] * t, axis=1)
    return -(o @ t) * many / (2 * np.pi * max(np.median(r), .03)), np.arctan2(o @ side, o @ up), many


def unwrap(v, f, n, w):
    """세모마다 등뼈나 팔다리 가운데 하나를 골라 둘러 편다. 이음매에서는 점을 나눈다"""
    groups = [("spine", None)]
    for sd, sg in (("l", 1), ("r", -1)):
        M = V(sg, 1, 1)
        H = [q for _, q in HIND]
        groups += [(f"arm_{sd}", (SHOULDER * M, ELBOW * M, 1)), (f"forearm_{sd}", (ELBOW * M, WRIST * M, 1)), (f"thigh_{sd}", (H[0] * M, H[1] * M, 2)), (f"shin_{sd}", (H[1] * M, H[2] * M, 1)), (f"hock_{sd}", (H[2] * M, H[3] * M, 1))]
    share = np.zeros((len(v), len(groups)))
    for i, (key, _) in enumerate(groups):
        own = [key] if key != "spine" else [q for q in NAMES if q.startswith(("root", "spine", "chest", "neck", "head", "jaw", "tail"))]
        if key.startswith("hock"):
            own += [key.replace("hock", "foot"), key.replace("hock", "toe")]
        if key.startswith("forearm"):
            own += [key.replace("forearm", "wrist")]
        share[:, i] = w[:, [ID[q] for q in own]].sum(1)
    pick = share[f].sum(1).argmax(1)
    U, T = np.zeros((len(v), len(groups))), np.zeros((len(v), len(groups)))
    many = [4] + [c[1][2] for c in groups[1:]]
    l, k, r = spine_at(v)
    trunk = share[:, 0] > .6
    at = np.linspace(0, l.max() + .05, 90)
    wide = np.array([np.median(r[trunk & (np.abs(l - a) < .10)]) if (trunk & (np.abs(l - a) < .10)).sum() > 6 else np.nan for a in at])
    ok = ~np.isnan(wide)
    wide = gaussian_filter1d(np.interp(at, at[ok], wide[ok]), 2.0)
    run = np.r_[0, np.cumsum((at[1] - at[0]) * 4 / (2 * np.pi * (wide[1:] + wide[:-1]) / 2))]
    U[:, 0], T[:, 0] = np.interp(l, at, run), k
    for i, (_, c) in enumerate(groups[1:], 1):
        U[:, i], T[:, i], _ = axis_chart(v, *c)
    th = T[f, pick[:, None]]
    wrap = (th.max(1) - th.min(1) > np.pi)[:, None] & (th < 0)
    key = f.astype(np.int64) * 64 + pick[:, None] * 2 + wrap
    ukey, nf = np.unique(key, return_inverse=True)
    vi, ch, wr = ukey // 64, (ukey % 64) // 2, ukey % 2
    uv = np.stack([(T[vi, ch] / (2 * np.pi) + wr) * np.array(many)[ch], U[vi, ch]], -1)
    return vi, nf.reshape(-1, 3), uv


for k in ("body", "head"):
    v, f, n, w, s = (d[f"{k}/{q}"] for q in "vfnws")
    vi, f, uv = unwrap(v, f, n, w)
    v, n, w, s = v[vi], n[vi], w[vi], s[vi]
    c = coat(v, n)
    if k == "head":
        p = (v - HEAD) / BIG
        p[:, 2] = pull(p[:, 2])
        x = np.abs(p[:, 0])
        low = smooth(-.09, -.13, p[:, 1])[:, None] * smooth(-.2, .1, p[:, 2])[:, None]
        c = c * (1 - low) + np.array([.24, .18, .115]) * low
        dark = np.exp(-(((np.stack([x, p[:, 1], p[:, 2]], -1) - [.105, .048, .214]) / [.05, .040, .066]) ** 2).sum(1))[:, None]
        c = c * (1 - dark * .8)
        inside = (np.abs(p[:, 1] - LIP(p[:, 2])) < .034) * (p[:, 2] > .13) * (p[:, 2] < .625) * (x < np.interp(p[:, 2], [.13, .57, .625], [.066, .032, .014]))
        c = np.where(inside[:, None] > 0, [[.17, .040, .034]], c)
        nose = np.exp(-(((np.stack([x, p[:, 1], p[:, 2]], -1) - [.034, .018, .70]) / [.02, .018, .03]) ** 2).sum(1))[:, None]
        c = c * (1 - .7 * nose)
    put("skin", v, f, uv, n, np.c_[c, s], w)

near = cKDTree(np.concatenate([d["body/v"], d["head/v"]]))
W = np.concatenate([d["body/w"], d["head/w"]])
one = lambda bone: np.eye(len(NAMES))[ID[bone]]
owner = lambda p: W[near.query(p, k=5)[1]].mean(0)


def tube(name, line, r, bones, color, flat=1., way=(0, 1., 0), n=8, uvk=1., ao=None):
    """줄을 따라가는 굽은 대롱: 뿔, 발톱, 이, 손가락뼈. flat은 way 방향의 납작함"""
    line = np.array(line, float)
    m = len(line)
    r = np.broadcast_to(np.array(r, float), m)
    along = unit(np.gradient(line, axis=0))
    side = unit(np.cross(along, way))
    up = np.cross(side, along)
    k = np.linspace(0, 2 * np.pi, n + 1)
    nn = side[:, None] * np.cos(k)[None, :, None] + up[:, None] * np.sin(k)[None, :, None] / flat
    v = line[:, None] + (side[:, None] * np.cos(k)[None, :, None] + up[:, None] * np.sin(k)[None, :, None] * flat) * r[:, None, None]
    i = np.arange(m * (n + 1)).reshape(m, n + 1)
    a, b, c_, e = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]
    f = np.concatenate([np.stack([a, b, c_], -1).reshape(-1, 3), np.stack([a, c_, e], -1).reshape(-1, 3)])
    v, nn = v.reshape(-1, 3), unit(nn.reshape(-1, 3))
    if (np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) * nn[f].sum(1)).sum() < 0:
        f = f[:, ::-1]
    l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
    uv = np.stack([np.tile(k / (2 * np.pi), m), np.repeat(l * uvk, n + 1)], -1)
    w = np.repeat(np.array(bones), n + 1, 0) if np.ndim(bones) == 2 else np.repeat(np.array(bones)[None], len(v), 0)
    c = np.repeat(np.broadcast_to(np.array(color, float), (m, 3)), n + 1, 0)
    put(name, v, f, uv, nn, np.c_[c, np.repeat(np.broadcast_to(1. if ao is None else ao, m), n + 1)], w)


def bent(a, b, bow, m=8):
    """a에서 b로, bow만큼 휜 줄"""
    t = np.linspace(0, 1, m)[:, None]
    a, b = np.array(a, float), np.array(b, float)
    return a + (b - a) * t + np.array(bow) * np.sin(t * np.pi)


taper = lambda r, m=8, k=1.5: r * (1 - np.linspace(0, 1, m) ** k * .97)
HORN0, HORN1 = np.array([.060, .050, .040]), np.array([.30, .245, .170])
tone = lambda m, k=1.6: HORN0 + (HORN1 - HORN0) * np.linspace(0, 1, m)[:, None] ** k
for sd, sg in (("l", 1), ("r", -1)):
    M = V(sg, 1, 1)
    H = lambda x, y, z: HEAD + V(x, y, float(push(z))) * BIG * M
    head, jaw = one("head"), one("jaw")
    # 뒤로 뻗었다가 끝이 들리는 큰 뿔, 그 밑의 작은 뿔들
    t = np.linspace(0, 1, 16)[:, None]
    big = H(.078, .092, .030) + (V(.150, .165, -.60) * t + V(.030, -.060, 0) * np.sin(t * np.pi) + V(0, .085, .02) * t ** 3) * BIG * M
    ring = 1 + .055 * np.sin(np.linspace(0, 1, 16) * 40) * np.linspace(1, .2, 16)
    tube("horn", big, taper(.050, 16, 1.25) * ring, head, tone(16), n=10, uvk=4)
    tube("horn", bent(H(.108, .040, -.010), H(.200, .070, -.265), V(.018, -.02, 0) * M), taper(.026), head, tone(8), n=7, uvk=6)
    tube("horn", bent(H(.118, -.045, .010), H(.205, -.050, -.190), V(.016, -.014, 0) * M), taper(.022), head, tone(8), n=7, uvk=6)
    tube("horn", bent(H(.095, -.120, .030), H(.150, -.165, -.130), V(.012, -.010, 0) * M), taper(.018), jaw, tone(8), n=6, uvk=6)
    for i in range(3):          # 눈 위와 뺨의 가시
        z = .13 + i * .065
        tube("horn", bent(H(.108 - i * .010, .112 - i * .011, z), H(.130 - i * .011, .156 - i * .018, z - .055), V(0, .004, 0), 5), taper(.0135 - i * .002, 5), head, tone(5), n=6, uvk=8)
    for i in range(4):          # 턱 밑의 가시
        z = .12 + i * .13
        tube("horn", bent(H(.060 - i * .010, -.150 + i * .004, z), H(.066 - i * .011, -.190 + i * .010, z - .045), V(0, -.003, 0), 5), taper(.0115 - i * .0015, 5), jaw, tone(5), n=6, uvk=8)
    # 이: 앞쪽 송곳니가 길다. 위아래가 엇갈려 다문 입 밖으로도 보인다
    zs = [.245, .290, .335, .380, .425, .468, .510, .552, .590, .625]
    size = [.020, .026, .034, .029, .036, .050, .036, .042, .064, .040]
    for z, h in zip(zs, size):
        lip = float(LIP(np.array(z)))
        x = np.interp(z, [.24, .60, .66], [.066, .040, .030])
        r = .0055 + h * .115
        c = np.array([.42, .36, .25]) * np.linspace(.62, 1.05, 6)[:, None]
        tube("horn", bent(H(x, lip + .014, z), H(x * 1.02, lip - h, z - h * .22), V(.002, 0, h * .10) * M, 6), taper(r, 6), head, c, n=6, uvk=8)
        z2 = z - .021
        h2 = h * (.80 if z < .56 else 1.0)
        x2 = np.interp(z2, [.22, .58, .64], [.056, .032, .024])
        tube("horn", bent(H(x2, float(LIP(np.array(z2))) - .012, z2), H(x2 * 1.06, lip + h2 * .80, z2 - h2 * .12), V(0, 0, h2 * .10), 6), taper(r * .92, 6), jaw, c, n=6, uvk=8)
    # 눈
    look = unit(V(.86, .10, .42) * M)
    sideways = unit(np.cross([0, 1., 0], look))
    upward = np.cross(look, sideways)
    ks, rs = np.linspace(0, 2 * np.pi, 21), np.linspace(0, 1, 8)
    e = np.array([[np.cos(k) * q, np.sin(k) * q] for q in rs for k in ks])
    bulge = np.sqrt(np.clip(1.06 - (e ** 2).sum(1), 0, 1))
    nn = unit(e[:, :1] * sideways + e[:, 1:] * upward + bulge[:, None] * look)
    v = H(.0800, .042, .216) + nn * .0265 * BIG
    i = np.arange(8 * 21).reshape(8, 21)
    a, b, c_, q = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]
    f = np.concatenate([np.stack([a, b, c_], -1).reshape(-1, 3), np.stack([a, c_, q], -1).reshape(-1, 3)])
    if (np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) * nn[f].sum(1)).sum() < 0:
        f = f[:, ::-1]
    put("eye", v, f, e * .5 + .5, nn, np.ones((len(v), 4)), np.repeat(head[None], len(v), 0))
    # 눈꺼풀: 위쪽은 화난 듯 안으로 기울고, 아래쪽은 얕게 덮는다
    for deep, tilt, sign in ((1.02, -.42, 1), (.62, .10, -1)):
        lean = unit(upward * sign + sideways * tilt * sg)
        cross_ = np.cross(look, lean)
        ang = np.linspace(-.35, np.pi + .35, 15)
        ups = np.linspace(-.25, deep, 6)
        shell = np.array([[np.cos(a) * cross_ * np.cos(b) + lean * np.sin(b) * 0 + (look * np.cos(b) * np.sin(a) + lean * np.sin(b)) for a in ang] for b in np.pi / 2 - ups[::-1]])
        q = H(.0800, .042, .216) + unit(shell) * np.array([.0300, .0300, .0302, .0304, .0304, .0288])[:, None, None] * BIG
        i = np.arange(6 * 15).reshape(6, 15)
        a, b, c_, e = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]
        f = np.concatenate([np.stack([a, b, c_], -1).reshape(-1, 3), np.stack([a, c_, e], -1).reshape(-1, 3)])
        q, nn2 = q.reshape(-1, 3), unit(shell).reshape(-1, 3)
        if (np.cross(q[f[:, 1]] - q[f[:, 0]], q[f[:, 2]] - q[f[:, 0]]) * nn2[f].sum(1)).sum() < 0:
            f = f[:, ::-1]
        put("skin", q, f, np.stack([np.tile(ang / 9, 6), np.repeat(ups / 9, 15)], -1), nn2, np.c_[np.repeat([[.050, .044, .036]], len(q), 0), np.ones(len(q))], np.repeat(head[None], len(q), 0))
    # 발톱
    foot = HIND[3][1]
    for dx, dz, r in ((-.075, .16, .024), (0, .205, .027), (.075, .16, .024)):
        a = V(foot[0] + dx, .052, foot[2] + dz + .012)
        tube("horn", bent(a * M, (a + [dx * .25, -.050, .125]) * M, (0, .028, 0)), taper(r), one(f"toe_{sd}"), tone(8, 1.1) * .8, n=7, uvk=6)
    a = V(foot[0] - .01, .048, foot[2] - .155)
    tube("horn", bent(a * M, (a + [0, -.044, -.085]) * M, (0, .02, 0)), taper(.020), one(f"foot_{sd}"), tone(8, 1.1) * .8, n=7, uvk=6)
    # 손목의 짧은 발톱 셋: 걸을 때 땅을 짚는다
    for q, r in ((V(.03, .035, .15), .030), (V(.115, .005, .115), .026), (V(-.07, .02, .125), .024)):
        a = WRIST + q * .35
        tube("skin", bent(a * M, (WRIST + q * 1.15) * M, (0, .014, 0), 6), np.array([.046, .046, .042, .037, .032, .026]) * r / .030, one(f"wrist_{sd}"), coat(((WRIST + q) * M)[None], V(0, 1, 0)[None])[0], n=8, uvk=5)
        tube("horn", bent((WRIST + q * 1.05) * M, (WRIST + q * 1.9 + [0, -.035, 0]) * M, (0, .020, 0)), taper(r), one(f"wrist_{sd}"), tone(8, 1.1) * .8, n=7, uvk=6)
    # 손가락뼈
    for i, (mid, tip) in enumerate(FINGER):
        ts = np.linspace(0, 1, 10)[:, None]
        l1, l2 = WRIST + (mid - WRIST) * ts, mid + (tip - mid) * ts[1:]
        line = np.concatenate([l1, l2])
        r = np.r_[np.interp(ts[:, 0], [0, .12, .5, .88, 1], [.050, .040, .029, .029, .038]), np.interp(ts[1:, 0], [0, .1, .5, 1], [.037, .026, .017, .005])] * [1.12, 1, .92, .92][i]
        wa, wb = one(f"finger_{i}a_{sd}"), one(f"finger_{i}b_{sd}")
        k = np.r_[np.zeros(9), .5, np.ones(9)][:, None]
        c = np.array([.105, .088, .068]) * (1 + .25 * np.sin(np.linspace(0, 19, 19)))[:, None] * np.linspace(1, .62, 19)[:, None]
        tube("skin", line * M, r, wa * (1 - k) + wb * k, c, n=8, uvk=4)
    # 날개막
    hip = V(.235, 1.56, -1.02)
    flank = V(.27, 1.70, .10)

    def bone_line(i, n):
        mid, tip = FINGER[i]
        u = np.linspace(0, 1, n)
        k = np.linalg.norm(mid - WRIST) / (np.linalg.norm(mid - WRIST) + np.linalg.norm(tip - mid))
        q = np.where((u < k)[:, None], WRIST + (mid - WRIST) * (u / k)[:, None], mid + (tip - mid) * ((u - k) / (1 - k))[:, None])
        e = np.clip((u - k) / .04 + .5, 0, 1)[:, None]
        return q, one(f"finger_{i}a_{sd}") * (1 - e) + one(f"finger_{i}b_{sd}") * e

    def straight(a, b, wa, wb, n):
        u = np.linspace(0, 1, n)[:, None]
        return a + (b - a) * u, wa * (1 - u) + wb * u

    root, chest, sp2 = one("root"), one("chest"), one("spine_2")
    arm, fore, wrist = one(f"arm_{sd}"), one(f"forearm_{sd}"), one(f"wrist_{sd}")
    n1, n2 = 17, 13
    sheets = [(bone_line(0, n1), bone_line(1, n1), .24, None), (bone_line(1, n1), bone_line(2, n1), .22, None), (bone_line(2, n1), bone_line(3, n1), .20, None),
              (bone_line(3, n1), straight(ELBOW, hip, fore * .5 + arm * .5, root, n1), .24, (WRIST, ELBOW, wrist, fore * .5 + arm * .5)),
              (straight(ELBOW, hip, fore * .5 + arm * .5, root, n1), straight(flank, hip, chest * .5 + sp2 * .5, root, n1), .0, (ELBOW, flank, arm, chest * .6 + sp2 * .4))]
    front = np.linspace(0, 1, n1)
    bend = np.where((front < .42)[:, None], SHOULDER + (ELBOW - SHOULDER) * (front / .42)[:, None], ELBOW + (WRIST - ELBOW) * ((front - .42) / .58)[:, None])
    bw = np.where((front < .42)[:, None], arm, fore)
    lead = straight(V(.16, 1.80, .80), WRIST + [-.02, 0, .06], one("neck_1") * .4 + chest * .6, wrist, n1)
    lead = (lead[0] + V(-.05, 0, -.17) * np.sin(front * np.pi)[:, None], lead[1])
    for i, ((pa, wa), (pb, wb), dip, _) in enumerate(sheets + [((bend, bw), lead, 0, None)]):
        t = np.linspace(0, 1, n2)
        edge = 1 - dip * np.sin(t * np.pi) ** .8
        if dip:                    # 오래된 상처로 찢긴 끝
            edge[1:-1] -= np.abs(g.normal(0, .012, n2 - 2))
            for h in g.choice(np.arange(3, n2 - 3), 1):
                edge[h] -= g.uniform(.05, .11)
        u = np.linspace(0, 1, n1)
        P, WW = np.zeros((n1, n2, 3)), np.zeros((n1, n2, len(NAMES)))
        for j in range(n2):
            at = u * edge[j]
            q = lambda arr: np.stack([np.interp(at, u, arr[:, k]) for k in range(arr.shape[1])], -1)
            P[:, j] = q(pa) * (1 - t[j]) + q(pb) * t[j]
            WW[:, j] = q(wa) * (1 - t[j]) + q(wb) * t[j]
        loose = np.sin(t * np.pi)[None] * np.sin(np.clip(u, 0, .8)[:, None] * np.pi / 1.6)
        P[..., 1] += loose * (.09 if i < 5 else .02)
        P = P * M
        i_ = np.arange(n1 * n2).reshape(n1, n2)
        a, b, c_, e = i_[:-1, :-1], i_[:-1, 1:], i_[1:, 1:], i_[1:, :-1]
        f = np.concatenate([np.stack([a, b, c_], -1).reshape(-1, 3), np.stack([a, c_, e], -1).reshape(-1, 3)])
        du, dv = np.gradient(P, axis=0), np.gradient(P, axis=1)
        nn = unit(np.cross(du, dv))
        nn = np.where(nn[..., 1:2] < 0, -nn, nn)
        flat = P.reshape(-1, 3)
        if np.cross(flat[f[:, 1]] - flat[f[:, 0]], flat[f[:, 2]] - flat[f[:, 0]])[:, 1].sum() < 0:
            f = f[:, ::-1]
        rim = np.minimum(np.minimum(t, 1 - t)[None] * 6, 1) * np.ones((n1, 1))
        c = np.array([.070, .048, .036]) * (1 - rim[..., None]) + np.array([.135, .054, .032]) * rim[..., None]
        c = c * (1 - .30 * smooth(.75, 1, u)[:, None, None])
        uv = np.stack([np.abs(P[..., 0]) / 4.9, (P[..., 2] + 2.2) / 3.1], -1)
        put("web", flat, f, uv.reshape(-1, 2), nn.reshape(-1, 3), np.c_[c.reshape(-1, 3), loose.reshape(-1)], WW.reshape(-1, len(NAMES)))

# 혀
p = [HEAD + V(0, -.108 + .010 * np.sin(t * np.pi), .17 + .34 * t) * BIG for t in np.linspace(0, 1, 9)]
tube("skin", p, np.array([.040, .044, .044, .042, .040, .036, .030, .022, .006]) * BIG, one("jaw"), [.21, .060, .055], flat=.34, n=10, uvk=3)

# 등줄기의 가시와 꼬리 끝의 지느러미
top = lambda l: np.array([np.interp(l, np.arange(len(SPINE)) * .02, SPINE[:, i]) for i in range(3)])
ahead = lambda l: unit(np.array([np.interp(l, np.arange(len(SPINE)) * .02, SPINE_T[:, i]) for i in range(3)]))
total = TREE.query(HEAD + [0, 0, .02])[1] * .02
l = total
while l > .55:
    c0, tt = top(l), ahead(l)
    up = np.cross(tt, [1., 0, 0])
    fn = skull if l > total - .1 else body
    r = np.linspace(.01, .65, 260)
    hit = np.where(fn(c0 + r[:, None] * up) > 0)[0]
    base = c0 + up * (r[hit[0]] - .014)
    k = l / total
    h = np.interp(k, [.1, .25, .45, .62, .70, .85, 1.], [.055, .080, .100, .120, .150, .110, .060]) * g.uniform(.88, 1.1)
    line = bent(base, base + up * h - tt * h * .85, up * h * .16, 7)
    tube("horn", line, taper(h * .30, 7, 1.3), owner(base), tone(7) * .9, flat=2.1, way=tt, n=8, uvk=5)
    l -= max(h * .95, .055)
for sg in (-1, 0, 1):
    a = TAIL[8] + [0, 0, .20]
    n_ = 9
    t = np.linspace(0, 1, n_)
    line = a + np.array([sg * .16, .10 if sg == 0 else -.01, -.46]) * t[:, None] + np.array([sg * .075, .05 if sg == 0 else 0, 0]) * np.sin(t * np.pi)[:, None]
    tube("horn", line, np.sin(np.clip(t * .93 + .10, 0, 1) * np.pi) ** .8 * .062 + .002, one("tail_7"), tone(n_) * .85, flat=.16, way=(0, 1., 0) if sg else (1., 0, 0), n=8, uvk=4)

# 턱 밑에서 꼬리까지 이어지는 배의 비늘판
l = total - .12
while l > .75:
    c0, tt = top(l), ahead(l)
    up = np.cross(tt, [1., 0, 0])
    k = l / total
    step = np.interp(k, [.15, .5, .75, 1], [.040, .085, .085, .055])
    span = np.interp(k, [.15, .5, .72, .85, 1], [.75, .66, .62, .60, .66])
    ks = np.pi + np.linspace(-span, span, 9)
    rows = []
    for back, lift in ((.55, .004), (.0, .011), (-.62, .019), (-.70, .006)):
        q = top(l + back * step)
        ring = []
        for a_ in ks:
            o = up * np.cos(a_) + np.array([1., 0, 0]) * np.sin(a_)
            r = np.linspace(.004, .75, 180)
            hit = np.where(trunk(q + r[:, None] * o) > 0)[0]
            fall = 1 - ((a_ - np.pi) / span) ** 4
            ring.append(q + o * (r[hit[0]] + lift * (.25 + .75 * fall) * np.interp(k, [.15, .4], [.5, 1]) - .003))
        rows.append(ring)
    P = np.array(rows)
    m1, m2 = P.shape[:2]
    i_ = np.arange(m1 * m2).reshape(m1, m2)
    a, b, c_, e = i_[:-1, :-1], i_[:-1, 1:], i_[1:, 1:], i_[1:, :-1]
    f = np.concatenate([np.stack([a, b, c_], -1).reshape(-1, 3), np.stack([a, c_, e], -1).reshape(-1, 3)])
    out = unit(P - c0)
    nn = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)))
    nn = np.where((nn * out).sum(-1, keepdims=True) < 0, -nn, nn)
    flat, fn = P.reshape(-1, 3), nn.reshape(-1, 3)
    if (np.cross(flat[f[:, 1]] - flat[f[:, 0]], flat[f[:, 2]] - flat[f[:, 0]]) * fn[f].sum(1)).sum() < 0:
        f = f[:, ::-1]
    c = np.array([.330, .245, .150]) * g.uniform(.86, 1.08) * np.array([.55, 1, 1.05, .5])[:, None, None] * (1 - .45 * np.abs(np.linspace(-1, 1, 9)) ** 3)[None, :, None]
    uv = np.stack([np.tile(np.linspace(0, 1.5, m2), m1), np.repeat(np.linspace(0, .5, m1), m2)], -1)
    put("horn", flat, f, uv, fn, np.c_[np.broadcast_to(c, P.shape).reshape(-1, 3), np.repeat([.45, 1, 1, .5], m2)], np.repeat(owner(P[1, 4])[None], len(flat), 0))
    l -= step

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
np.savez(f"{B}/out/parts.npz", names=NAMES, joints=d["joints"], parents=d["parents"], **out)
if OUT != "-":
    subprocess.run([os.environ.get("BPY", "/root/bv/bin/python"), os.path.join(HERE, "wolf_build.py"), f"{B}/out", OUT], check=True, stdout=subprocess.DEVNULL)
