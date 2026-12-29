"""늑대의 몸: 둥근 덩어리를 부드럽게 이어 근육과 뼈대를 빚고 면으로 바꾼다.

python wolf_body.py <작업 폴더>
미터, y가 위, 머리는 +z, 늑대의 왼쪽이 +x. 어깨 높이 약 80cm. 털이 덮을 두께만큼 살은 마르게 만든다.
"""
import sys
import numpy as np

B = sys.argv[1]
DOG = sys.argv[-1] == "dog"        # 마을 개: 같은 뼈대에 주둥이가 짧고 이마가 솟았다
V = lambda *a: np.array(a, float)
# 뼈: 이름, 시작 자리, 부모
JOINTS = [("root", (0, .66, -.42), None), ("spine_1", (0, .675, -.24), "root"), ("spine_2", (0, .675, -.04), "spine_1"), ("chest", (0, .67, .14), "spine_2"),
          ("neck_1", (0, .70, .28), "chest"), ("neck_2", (0, .770, .375), "neck_1"), ("head", (0, .840, .468), "neck_2"), ("jaw", (0, .805, .557), "head")]
TAIL = [(0, .67, -.545), (0, .60, -.60), (0, .51, -.635), (0, .42, -.655), (0, .33, -.665), (0, .25, -.67)]
JOINTS += [(f"tail_{i}", TAIL[i], "root" if i == 0 else f"tail_{i-1}") for i in range(5)]
FORE = [("scapula", (.050, .70, .20)), ("arm", (.082, .52, .315)), ("forearm", (.080, .425, .195)), ("wrist", (.074, .205, .215)), ("paw", (.074, .060, .232))]
HIND = [("thigh", (.070, .625, -.44)), ("shin", (.096, .415, -.335)), ("hock", (.080, .215, -.535)), ("foot", (.080, .055, -.495))]
for s, sg in (("l", 1), ("r", -1)):
    for chain, top, pre in ((FORE, "chest", "f"), (HIND, "root", "h")):
        up = top
        for n, p in chain:
            nm = f"{n}_{s}"; JOINTS.append((nm, (p[0] * sg, p[1], p[2]), up)); up = nm
        for t in range(1):
            tip = (p[0] * sg, .016, p[2] + .052); JOINTS.append((f"{pre}toe_{s}", tip, up))
P = {n: V(*p) for n, p, _ in JOINTS}


def cone(q, a, b, ra, rb, flat=(1, 1, 1)):
    f = 1 / np.array(flat); q, a, b = q * f, np.array(a) * f, np.array(b) * f
    ab = b - a; t = np.clip(((q - a) @ ab) / (ab @ ab), 0, 1); return np.linalg.norm(q - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)


def ball(q, c, r):
    r = np.array(r, float); k = (q - np.array(c)) / r; l = np.linalg.norm(k, axis=-1); g = np.linalg.norm(k / r, axis=-1); return l * (l - 1) / (g + 1e-9)


def join(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)


cut = lambda a, b, k: -join(-a, b, k)


def body(q):
    x = q.copy(); x[..., 0] = np.abs(x[..., 0])   # 양쪽이 같다
    d = ball(x, (0, .565, .10), (.126, .190, .30))
    d = join(d, ball(x, (0, .50, .24), (.085, .115, .125)), .06)           # 앞가슴
    d = join(d, ball(x, (0, .615, -.20), (.098, .112, .24)), .08)          # 잘록한 배
    d = join(d, cone(x, (0, .705, .20), (0, .695, -.42), .050, .055), .07)   # 등줄기
    d = join(d, ball(x, (0, .635, -.42), (.092, .105, .145)), .07)          # 엉덩이
    d = join(d, cone(x, (0, .655, .22), (0, .795, .435), .125, .086, (.88, 1, 1)), .07)
    d = join(d, cone(x, (0, .60, .28), (0, .75, .43), .088, .066), .05)
    d = join(d, cone(x, TAIL[0], TAIL[2], .034, .024), .04); d = join(d, cone(x, TAIL[2], TAIL[5], .024, .010), .02)
    s, a, f, w, p = [np.array(c) for _, c in FORE]
    g = cone(x, s + [.018, .0, 0], a + [.008, .01, -.015], .058, .064, (.72, 1, 1)); g = join(g, cone(x, a, f + [0, .01, -.005], .056, .046, (.85, 1, 1)), .04)
    g = join(g, cone(x, a + [0, .06, -.08], f + [0, .02, -.01], .055, .036, (.6, 1, 1)), .04)
    d = join(d, g, .035)
    l = cone(x, f + [0, .012, -.012], f + [0, -.02, -.004], .034, .034); l = join(l, cone(x, f + [0, -.01, .006], f * .45 + w * .55, .039, .028), .02)
    l = join(l, cone(x, f * .45 + w * .55, w, .028, .0245), .015); l = join(l, ball(x, w, (.027, .031, .028)), .012); l = join(l, cone(x, w, p, .0235, .0225, (1.05, 1, 1)), .012)
    d = join(d, l, .022); d = join(d, paw(x, p, 1.06), .012)
    t, k, h, m = [np.array(c) for _, c in HIND]
    g = cone(x, t + [.006, -.01, .0], k + [-.012, .02, -.010], .092, .060, (.62, 1, 1)); g = join(g, cone(x, t + [0, -.04, -.07], k * .45 + h * .55 + [0, .02, 0], .070, .030, (.58, 1, 1)), .05)
    d = join(d, g, .045); d = join(d, ball(x, k + [0, .0, .004], (.034, .044, .034)), .045)
    l = cone(x, k, k * .4 + h * .6, .046, .026, (.85, 1, 1)); l = join(l, cone(x, k * .4 + h * .6, h, .024, .018), .015); l = join(l, cone(x, h + [0, .035, -.018], h + [0, -.012, -.010], .0125, .0165), .014)
    l = join(l, cone(x, h, m, .0230, .0215), .014); d = join(d, l, .022); d = join(d, paw(x, m, .96), .012)
    return d


def paw(x, p, s):
    d = ball(x, p + [0, -.022, .018], (.029 * s, .024, .036))
    for i, (dx, dz) in enumerate(((-.020, .040), (-.0075, .053), (.0075, .053), (.020, .040))):   # 발가락 넷
        c = V(p[0] + dx * s, .0155, p[2] + dz); d = join(d, cone(x, c + [0, .010, -.022], c + [0, -.001, .006], .0105 * s, .0105 * s), .006)
    d = join(d, ball(x, p + [0, -.045, .010], (.021 * s, .011, .020)), .008)
    return np.maximum(d, .001 - x[..., 1])


EYE = V(.0315, .8585, .6545) if not DOG else V(.0320, .8590, .6550); EYE_R = .0118 if not DOG else .0138; LOOK = V(.50, .05, .86) / np.linalg.norm(V(.50, .05, .86)) if not DOG else V(.40, .04, .91) / np.linalg.norm(V(.40, .04, .91))
# 눈꼬리는 바깥 위로 치켜 올라간다
EX = np.cross([0, 1, 0], LOOK); EX /= np.linalg.norm(EX); EY = np.cross(LOOK, EX); TILT = np.radians(22 if not DOG else 9)
EX, EY = EX * np.cos(TILT) + EY * np.sin(TILT), EY * np.cos(TILT) - EX * np.sin(TILT)


HEAD_AT, HEAD_SCALE, HEAD_MOVE = V(0, .825, .50), 1.19, V(0, -.008, -.045)   # 머리를 키우고 옮긴다
SHORT = .74 if DOG else 1.          # 눈 앞의 주둥이를 이만큼 줄인다


def _snout(p, k):
    p = np.array(p, float); z = p[..., 2]; p[..., 2] = np.where(z > .655, .655 + (z - .655) * k, z); return p


grow = lambda p: (_snout(p, SHORT) - HEAD_AT) * HEAD_SCALE + HEAD_AT + HEAD_MOVE
small = lambda q: _snout((q - HEAD_AT - HEAD_MOVE) / HEAD_SCALE + HEAD_AT, 1 / SHORT)


lipline = lambda z: .8145 + .0022 * np.clip((z - .70) / .06, 0, 1)   # 위아래 입술이 만나는 높이


def skull(q):
    q = small(q)
    x = q.copy(); x[..., 0] = np.abs(x[..., 0])
    d = ball(x, (0, .852, .575), (.061, .056, .085))
    d = join(d, cone(x, (0, .655, .24), (0, .815, .50), .115, .070, (.86, 1, 1)), .05)
    d = join(d, ball(x, (.040, .832, .612), (.029, .030, .050)), .025)                   # 광대와 턱 근육
    d = join(d, cone(x, (0, .842, .640), (0, .8345, .752), .0375, .0235, (.94, 1, 1)), .016)   # 주둥이 위
    d = join(d, cone(x, (.015, .826, .655), (.0125, .8235, .752), .027, .0175), .012)         # 윗입술
    d = join(d, ball(x, (.029, .8745 if not DOG else .8765, .640 if not DOG else .628), (.020, .0115, .024)), .012)                    # 눈썹뼈
    if DOG: d = join(d, ball(x, (0, .876, .600), (.050, .040, .052)), .03)             # 둥근 이마
    if not DOG: d = cut(d, ball(x, (0, .893, .640), (.010, .010, .045)), .016)                       # 이마 가운데 골
    d = cut(d, ball(x, (.034, .862, .672), (.014, .011, .012)), .012)
    e = q.copy(); e[..., 0] = np.abs(e[..., 0]) - EYE[0]; e[..., 1] -= EYE[1]; e[..., 2] -= EYE[2]; r = np.linalg.norm(e, axis=-1)
    d = join(d, r - EYE_R - .0022, .006)                                              # 눈꺼풀
    ex, ey, ez = e @ EX, e @ EY, e @ LOOK
    slit = np.maximum(np.abs(ey + .0006) - (.0047 if not DOG else .0088) * np.clip(1 - (ex / .0130) ** 2, 0, 1) ** .6, np.abs(ex) - (.0122 if not DOG else .0128))
    d = cut(d, np.maximum(slit, -ez), .0012); d = np.maximum(d, -(r - EYE_R - .0002))
    d = join(d, ball(x, (0, .8405, .7735), (.0160, .0128, .0120)), .006)                 # 코
    d = cut(d, cone(x, (.0075, .8405, .7865), (.0110, .8395, .778), .0030, .0025), .002); d = cut(d, cone(x, (.0110, .839, .7805), (.0165, .8375, .775), .0025, .001), .0015)
    d = cut(d, cone(x, (0, .835, .787), (0, .817, .780), .0010, .0010), .0015)
    j = cone(x, (.027, .806, .600), (.011, .800, .725), .025, .0145); j = join(j, cone(x, (0, .800, .66), (0, .7995, .738), .020, .0145), .012)
    hole = cone(x, (0, .816, .645), (0, .8165, .748), .0145, .0115, (1.15, .75, 1))         # 입안
    gapy = lipline(x[..., 2])
    gap = np.maximum(np.maximum(np.abs(x[..., 1] - gapy) - .0014, .633 - x[..., 2]), x[..., 0] - .06)
    d = join(d, j, .012); d = cut(d, gap, .0035); d = cut(d, hole, .002)
    return d


def slope(fn, v, h=.0008):   # 덩어리 식에서 바로 구한 법선
    g = np.stack([fn(v + h * e) - fn(v - h * e) for e in np.eye(3)], -1); return g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-12)


def mesh(fn, lo, hi, step):
    from skimage.measure import marching_cubes
    ax = [np.arange(a, b, step) for a, b in zip(lo, hi)]; out = np.zeros([len(a) for a in ax], np.float32)
    for i in range(0, len(ax[0]), 16):
        out[i:i + 16] = fn(np.stack(np.meshgrid(ax[0][i:i + 16], ax[1], ax[2], indexing="ij"), -1))
    v, f, _, _ = marching_cubes(out, 0.0); return v * step + np.array(lo), f[:, ::-1]


if __name__ == "__main__":
    a = mesh(body, (-.20, -.01, -.75), (.20, .92, .52), .005); b = mesh(skull, (-.13, .66, .36), (.13, .95, .81), .0020)
    for n, (v, f) in (("body", a), ("head", b)): print(n, len(v), len(f))
    import fast_simplification as fs
    a, b = (fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - n / len(f)) for (v, f), n in ((a, 12000), (b, 24000)))
    np.savez(f"{B}/mesh.npz", bv=a[0], bf=a[1], bn=slope(body, a[0].astype(float), .002), hv=b[0], hf=b[1], hn=slope(skull, b[0].astype(float))); print("bbox", a[0].min(0), a[0].max(0), len(a[1]), len(b[1]))
