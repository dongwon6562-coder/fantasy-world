"""서리지네: 얼음 동굴의 호수 밑에 사는 거대한 지네. 마디와 다리를 하나씩 따로 빚고 게임이 이어 붙인다.

gv python creeper_parts.py <작업 폴더> <출력.glb>
미터, y가 위, 앞이 +z, 왼쪽이 +x. 조각마다 제 관절이 원점이다. 마디 하나는 앞뒤로 0.62m, 몸의 폭은 약 1.1m.
정점 색: R 가림, G 마디 사이의 무른 살(빛이 비친다), B 서리가 앉을 만한 정도, A 껍질마다의 밝기
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[2]
sys.argv[1:] = [sys.argv[1]]
from wolf_body import ball, cone, cut, join, mesh, slope          # noqa: E402
sys.path.insert(0, os.path.join(HERE, "../forest"))
import glb          # noqa: E402
import fast_simplification as fs          # noqa: E402

V = lambda *a: np.array(a, float)
M = glb.Model()
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def lump(x, f, s):
    q = x * f + s
    return (np.sin(q[..., 0] * 1.7 + np.sin(q[..., 1] * 2.3)) + np.sin(q[..., 1] * 2.1 + np.sin(q[..., 2] * 1.9)) + np.sin(q[..., 2] * 1.6 + np.sin(q[..., 0] * 2.7))) / 3


def roof(x, seed):
    """등딱지의 높이와 둘레. 가운데는 살짝 솟고 양쪽에 앞뒤로 긴 골이 둘, 뒤로 갈수록 들려 다음 마디를 덮는다"""
    a, z = np.abs(x[..., 0]), x[..., 2]
    wide = .600 + .060 * ss(.30, -.34, z) - .16 * ss(.12, .40, z) ** 2
    t = np.clip(a / wide, 0, 1.3)
    top = .265 * np.sqrt(np.clip(1 - t ** 2.3, 0, 1)) - .075 * np.maximum(t - .97, 0)
    top = top + .050 * ss(.05, -.40, z) - .060 * ss(.18, .40, z)
    top = top - .030 * np.exp(-((a - .20 - .05 * z) / .028) ** 2) * ss(.36, .2, np.abs(z)) + .016 * np.exp(-(a / .035) ** 2)
    top = top - .018 * np.exp(-((z + .235 + .05 * t * t) / .020) ** 2)                 # 뒤쪽 테두리의 골
    top = top + .012 * lump(x * [1, 0, 1], 9, seed) + .006 * lump(x * [1, 0, 1], 24, seed + 3)
    return top, wide


def shell(seed, chip=0.):
    def fn(q):
        a, z = np.abs(q[..., 0]), q[..., 2]
        top, wide = roof(q, seed)
        thick = .026 + .012 * ss(.5, .9, a / wide)
        d = np.abs(q[..., 1] - top + thick) - thick
        d = d * np.interp(a / wide, [0, .6, .9, 1.05], [1, .82, .5, .42])
        back = -.375 - .055 * ss(.25, .95, a / wide) + .020 * np.sin(a * 23 + seed)                # 뒤 끝은 양옆이 뾰족하게 뻗는다
        side = np.maximum(a - wide, np.maximum(z - .345, back - z))
        if chip:
            side = np.maximum(side, chip - np.linalg.norm((q - V(.56, .12, -.36)) * [1, .8, 1], axis=-1) + .02 * lump(q, 30, 5))
        d = -join(-d, -side, .02)
        for i in range(3):                                                     # 가장자리의 가시
            z0 = .16 - i * .20
            tip = V(.765 + .02 * i, -.055 + .02 * i, z0 - .17)
            x = np.stack([a, q[..., 1], z], -1)
            d = join(d, cone(x, (.54, .040, z0), tip, .044, .003), .020)
        return d
    return fn


def core(q):
    """껍질 밑의 살: 마디 사이에서 주름지며 드러난다"""
    x = np.stack([np.abs(q[..., 0]), q[..., 1], q[..., 2]], -1)
    d = cone(x * [1, 1.55, 1], (0, .02, -.34), (0, .02, .34), .40, .385)
    d = d + .014 * np.cos(x[..., 2] * 2 * np.pi / .085) * ss(.16, .30, np.abs(x[..., 2] + .02))
    # 배딱지
    b = np.maximum(np.maximum(np.abs(q[..., 1] + .235 - .04 * (x[..., 0] / .3) ** 2) - .022, x[..., 0] - .30), np.abs(q[..., 2]) - .235)
    d = join(d, b + .004 * np.sin(x[..., 0] * 60), .015)
    # 다리가 붙는 둔덕
    d = join(d, ball(x, (.40, -.075, .02), (.125, .095, .15)), .05)
    return d


UPPER, LOWER, CLAW = .66, .66, .52


def femur(q):
    d = join(ball(q, (.0, 0, 0), (.095, .085, .095)), cone(q, (.03, 0, 0), (UPPER, 0, 0), .066, .050, (1, 1.1, .85)), .05)
    d = join(d, cone(q, (.16, .03, 0), (.50, .02, 0), .062, .050), .04)
    d = join(d, ball(q, (UPPER, 0, 0), (.066, .062, .058)), .03)
    for u, s in ((.30, .10), (.44, .12), (.57, .11)):
        d = join(d, cone(q, (u, .05, 0), (u + .06, .05 + s, -.01), .020, .002), .012)
    return d + .003 * lump(q, 38, 1)


def tibia(q):
    d = cone(q, (0, 0, 0), (LOWER, 0, 0), .052, .034, (1, 1.05, .85))
    d = join(d, cone(q, (.08, .012, 0), (.34, .010, 0), .054, .040), .03)
    d = join(d, ball(q, (LOWER, 0, 0), (.044, .042, .040)), .02)
    for u, s in ((.20, .07), (.34, .08), (.48, .08), (.60, .06)):
        d = join(d, cone(q, (u, -.03, .0), (u + .05, -.03 - s, .01), .014, .0015), .010)
    return d + .002 * lump(q, 44, 2)


def claw(q):
    line = [V(0, 0, 0), V(.18, .012, 0), V(.36, 0, 0), V(CLAW, -.055, 0)]
    r = [.034, .027, .017, .002]
    d = np.full(q.shape[:-1], 9.)
    for i in range(3):
        d = join(d, cone(q, line[i], line[i + 1], r[i], r[i + 1]), .008) if i else cone(q, line[0], line[1], r[0], r[1])
    return d + .0012 * lump(q, 60, 3)


def head(q):
    """납작하고 넓은 머리판. 옆에 홑눈이 뭉쳐 있고 앞에 더듬이 자리가 둘 있다. 관절(목)이 원점이다"""
    x = np.stack([np.abs(q[..., 0]), q[..., 1], q[..., 2]], -1)
    d = ball(x, (0, .015, .40), (.47, .165, .47))
    d = join(d, ball(x, (0, .06, .27), (.40, .165, .33)), .08)
    d = join(d, ball(x, (.16, .02, .74), (.17, .085, .15)), .06)                                  # 앞이마의 두 둔덕
    d = cut(d, cone(x, (0, .20, .55), (0, .07, .92), .035, .050), .05)                            # 이마의 골
    d = cut(d, cone(x, (.185, .205, .14), (.13, .155, .62), .012, .008), .03)
    d = join(d, cone(x, (.395, .085, .52), (.27, .085, .72), .055, .042), .035)                      # 눈 위의 뼈
    d = cut(d, ball(x, (.205, .035, .885), (.052, .048, .05)), .02)                                 # 더듬이 구멍
    rim = np.abs(np.linalg.norm((x - V(0, .02, .40)) / [.47, .20, .47], axis=-1) - .97) - .05
    d = np.where(q[..., 1] < .02, join(d, np.maximum(rim * .3, np.abs(q[..., 1] + .02) - .02), .02), d)
    for i, (a0, z0, l) in enumerate(((.455, .24, .16), (.470, .40, .13), (.435, .55, .10))):          # 뺨의 가시
        d = join(d, cone(x, (a0 - .05, .02, z0), (a0 + l * .8, .015, z0 - l * .9), .042, .003), .018)
    # 아래: 입과 큰턱
    d = cut(d, ball(x, (0, -.16, .60), (.22, .13, .26)), .04)
    d = join(d, ball(x, (0, -.10, .22), (.33, .13, .24)), .05)
    for z0 in (.02, .10):
        for a0 in (.10, .26):
            d = join(d, cone(x, (a0, .155 - a0 * .2, z0 + .02), (a0 + .03, .330 - a0 * .3, z0 - .19), .042, .003), .02)
    return d + .004 * lump(q, 26, 7) + .002 * lump(q, 60, 8)


def jaws(q):
    """입 안의 큰턱과 작은턱(왼쪽만)"""
    d = join(cone(q, (.17, -.10, .55), (.085, -.135, .76), .055, .038), cone(q, (.085, -.135, .76), (.012, -.145, .80), .036, .008), .02)
    for i in range(4):
        a = V(.075 - .018 * i, -.150, .775 + .006 * i)
        d = join(d, cone(q, a, a + [-.018, -.035, .018], .012, .002), .006)
    d = join(d, cone(q, (.13, -.17, .52), (.055, -.20, .70), .042, .022), .02)
    d = join(d, cone(q, (.055, -.20, .70), (.075, -.215, .82), .020, .006), .01)
    return d


def hook(q):
    """머리 밑에서 앞으로 휘어 나온 독턱(왼쪽). 뿌리가 원점이고 +z로 뻗다가 안으로 굽는다"""
    line = [V(0, 0, 0), V(.14, -.02, .20), V(.165, -.03, .42), V(.085, -.05, .62), V(-.075, -.085, .74)]
    r = [.135, .125, .088, .052, .004]
    d = cone(q, line[0], line[1], r[0], r[1], (1, .85, 1))
    for i in range(1, 4):
        d = join(d, cone(q, line[i], line[i + 1], r[i], r[i + 1], (1, .85, 1)), .03 if i < 2 else .012)
    for p, s in ((V(.10, -.02, .10), .16), (V(.13, -.03, .33), .11)):
        d = join(d, cone(q, p + [.04, .03, 0], p + [.10 + s * .3, .05 + s * .5, -.04], .030, .003), .02)
    for i in range(3):
        p = line[2] + (line[3] - line[2]) * (.1 + .33 * i)
        d = join(d, cone(q, p + [-.05, 0, 0], p + [-.11, -.012, .02], .018, .002), .008)
    d = d + .008 * np.exp(-(np.linalg.norm(q - line[2], axis=-1) - .11) ** 2 / .0002) * 0
    return d + .003 * lump(q, 34, 4)


def eyes(q):
    x = np.stack([np.abs(q[..., 0]), q[..., 1], q[..., 2]], -1)
    d = 9.
    for c, r in (((.400, .052, .585), .034), ((.372, .040, .665), .030), ((.415, .010, .640), .026), ((.330, .050, .725), .024)):
        d = np.minimum(d, ball(x, c, (r, r, r)))
    return d


def rump(q):
    """꼬리의 끝마디"""
    x = np.stack([np.abs(q[..., 0]), q[..., 1], q[..., 2]], -1)
    d = ball(x, (0, .05, -.10), (.36, .17, .36))
    d = join(d, cone(x, (0, .10, -.28), (0, .15, -.62), .10, .012), .06)
    d = join(d, cone(x, (.20, .06, -.26), (.24, .08, -.52), .06, .006), .04)
    return d + .005 * lump(q, 22, 9)


def feeler(q):
    """더듬이 한 마디. +z로 뻗는다"""
    d = cone(q, (0, 0, 0), (0, 0, .20), .030, .027)
    for i in range(3):
        d = join(d, ball(q, (0, 0, .03 + i * .068), (.036, .036, .026)), .010)
    return d


def shade(fn, v, n, reach):
    s = np.ones(len(v))
    for h, k in ((.10, .30), (.3, .30), (1., .30)):
        s -= k * np.clip(1 - fn(v + n * h * reach) / (h * reach), 0, 1)
    return np.clip(s, .15, 1)


def add(name, fn, lo, hi, step, count, reach=.2, soft=None, frost=None, near=None):
    v, f = mesh(fn, np.array(lo, float), np.array(hi, float), step)
    if len(f) > count:
        v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - count / len(f))
    used, f = np.unique(f, return_inverse=True)
    v, f = v[used].astype(float), f.reshape(-1, 3)
    n = slope(fn, v, step * .35)
    face = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    flip = (face * n[f].sum(1)).sum(1) < 0
    f[flip] = f[flip][:, ::-1]
    c = np.stack([shade(near or fn, v, n, reach), np.zeros(len(v)) if soft is None else soft(v, n), np.clip(n[:, 1], 0, 1) if frost is None else frost(v, n), .5 + .28 * lump(v, 5, 2)], -1)
    M.add(name, v, f, np.stack([v[:, 0] + v[:, 1] * .3, v[:, 2] + v[:, 1] * .3], -1), n, np.clip(c, 0, 1))
    print(name, len(v), len(f), v.min(0).round(2), v.max(0).round(2), flush=True)


flesh = lambda v, n: np.clip(ss(.17, .27, np.abs(v[:, 2] + .02)) * (.55 + .45 * np.cos(v[:, 2] * 2 * np.pi / .085)) + .35 * ss(.3, .42, np.abs(v[:, 0])) * (v[:, 1] > -.1), 0, 1)
rime = lambda v, n: np.clip(n[:, 1] * 1.1 - .1, 0, 1) * (.45 + .55 * ss(-.05, -.36, v[:, 2]))
for i, chip in enumerate((0., .17, 0.)):
    both = lambda q, i=i: np.minimum(shell(1. + i * 4)(q), core(q))
    add(f"shell{i}", shell(1. + i * 4, chip), (-.90, -.16, -.56), (.90, .36, .40), .0135, 3600, .2, None, rime, both)
add("core", core, (-.58, -.33, -.80), (.58, .34, .80), .0165, 2600, .25, flesh, lambda v, n: np.zeros(len(v)), lambda q: np.minimum(core(q), shell(1.)(q)))
add("femur", femur, (-.12, -.12, -.12), (.76, .26, .12), .0100, 720, .1)
add("tibia", tibia, (-.08, -.18, -.08), (.74, .10, .08), .0085, 640, .08)
add("claw", claw, (-.05, -.08, -.05), (.55, .06, .05), .0065, 340, .05)
add("head", head, (-.66, -.28, -.22), (.66, .36, .98), .0115, 8000, .2)
add("eyes", eyes, (-.47, -.05, .50), (.47, .11, .78), .0070, 900, .1, lambda v, n: np.ones(len(v)))
add("jaws", jaws, (-.02, -.26, .40), (.25, -.02, .86), .0070, 1500, .08, lambda v, n: np.full(len(v), .15))
add("hook", hook, (-.17, -.17, -.17), (.36, .18, .78), .0100, 2600, .15, lambda v, n: ss(.14, .02, np.linalg.norm(v, axis=1)) * .8)
add("rump", rump, (-.42, -.16, -.68), (.42, .28, .30), .0120, 1600, .2)
add("feeler", feeler, (-.05, -.05, -.05), (.05, .05, .25), .0080, 220, .05)
M.save(OUT)
