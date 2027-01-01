"""빚어 만드는 것: 돌 얼굴. gv python wood_sculpt.py → OUT/stoneface.npz (v, t, n)"""
import os
import numpy as np
from skimage.measure import marching_cubes
from scipy import ndimage as nd
from concept import fbm
OUT = os.environ.get("OUT_DIR", "/root/build") + "/wilds"


def ell(p, c, r): q = (p - np.array(c)) / np.array(r); k = np.linalg.norm(q, axis=-1); return (k - 1) * min(r)
def join(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def cut(a, b, k): return -join(-a, b, k)


def face(s, name):
    """눈을 감은 늙은 얼굴. 땅에서 비스듬히 솟았다. 앞은 +z, 높이 9m쯤"""
    x, y, z = np.meshgrid(np.arange(-5.2, 5.2, s), np.arange(-1.5, 10.6, s), np.arange(-5, 5.4, s), indexing="ij"); p = np.stack([x, y, z], -1); e = np.abs(x); m = np.stack([e, y, z], -1)
    d = ell(p, (0, 5.2, -.7), (3.7, 5.2, 3.9)); d = join(d, ell(p, (0, 2.2, .6), (2.7, 3.0, 2.7)), 1.0)          # 머리와 턱
    d = join(d, ell(m, (1.55, 6.55, 2.35), (1.5, .48, .75)), .45)          # 눈두덩의 뼈
    d = join(d, ell(p, (0, 7.4, 2.0), (2.5, 1.2, .9)), .8)
    d = cut(d, ell(m, (1.45, 5.65, 3.15), (1.0, .62, .75)), .35)          # 눈구멍
    d = join(d, ell(m, (1.42, 5.55, 2.50), (.78, .50, .55)), .12)          # 감은 눈
    d = cut(d, ell(m, (1.42, 5.30, 3.08), (.74, .055, .25)), .08)
    d = join(d, ell(p, (0, 5.0, 3.15), (.52, 1.7, .72)), .40); d = join(d, ell(p, (0, 3.95, 3.72), (.62, .52, .62)), .30); d = join(d, ell(m, (.55, 3.85, 3.35), (.42, .36, .45)), .2)          # 코
    d = cut(d, ell(m, (.34, 3.55, 3.75), (.17, .15, .3)), .1)
    d = join(d, ell(m, (1.95, 4.35, 2.25), (.85, .75, .7)), .6)          # 광대
    d = cut(d, ell(m, (1.05, 3.0, 3.35), (.14, 1.1, .5)), .35)          # 입가의 주름
    d = join(d, ell(p, (0, 2.75, 3.1), (1.05, .25, .5)), .2); d = join(d, ell(p, (0, 2.25, 3.0), (.9, .30, .5)), .2); d = cut(d, ell(p, (0, 2.52, 3.55), (1.1, .07, .5)), .1)          # 다문 입
    d = join(d, ell(p, (0, 1.2, 2.75), (.95, .7, .6)), .5)
    d = join(d, ell(m, (3.55, 5.0, -.5), (.45, 1.1, .8)), .25)          # 귀
    for k in range(9):          # 수염과 머리는 골이 진 덩이로 흘러내린다
        a = -1.0 + k * .25; d = join(d, ell(p, (a * 2.3, .2 + .9 * abs(a), 2.3 - .9 * a * a), (.34, 1.7, .5)), .22)
    for k in range(3): d = cut(d, ell(m, (.5, 7.25 + k * .5, 2.95 - .25 * k), (1.3, .05, .3)), .16)
    f = lambda q, seed: fbm(q[..., 0] * 1.0 + q[..., 2] * .9 + seed, q[..., 1] * 1.3 - q[..., 2] * .6, seed, 4); d = d + .16 * f(p, 71) + .10 * f(p * 2.7, 72) + .35 * np.maximum(f(p * .45, 73) - .25, 0)
    for n_, o in (((.8, .5, .3), 5.6), ((-.9, .25, .1), 4.9)): n_ = np.array(n_) / np.linalg.norm(n_); d = np.maximum(d, (p - np.array([0, 4.5, 0])) @ n_ - o + 1.3)          # 떨어져 나간 데
    crack = np.abs(x - .9 - .35 * np.sin(y * 1.7) - .25 * (y - 7)) ; d = np.maximum(d, -np.maximum(crack - .05, np.maximum(4.9 - y, -(d + .5))))          # 이마에 간 금
    v, t, n, _ = marching_cubes(d, 0, spacing=(s, s, s)); v += [-5.2, -1.5, -5]; np.savez(f"{OUT}/{name}.npz", v=v, t=t, n=n); print("돌 얼굴", len(t))


if __name__ == "__main__": face(.17, "stoneface"); face(.34, "stoneface_far")
