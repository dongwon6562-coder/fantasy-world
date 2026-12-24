"""선반에 놓을 길쭉한 빵: 비스듬한 칼집이 벌어진 껍질 그림과 모형.

/root/bv/bin/python loaves.py   (모형: $OUT_DIR/loaves.npz, 그림: game/bakery/textures/crust_long*.webp)
"""
import os

import bpy
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

OUT = os.environ.get("OUT_DIR", "/root/build/bakery")
TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/bakery/textures")
SIZE = np.array([.165, .062, .068])   # 반지름: 길이, 높이, 폭
N = 1024
rng = np.random.default_rng(21)
GRID = [rng.standard_normal((48,) * 3) for _ in range(5)]


def fbm(p, f, k=0, octaves=4):
    return sum(map_coordinates(GRID[(k + i) % 5], (p * f * 2**i % 48).T, order=1, mode="grid-wrap") / 2**i
               for i in range(octaves))


def surface(d):
    """단위 방향 d의 겉면 자리와 칼집 깊이, 칼집 옆이 들린 정도. d의 둘째 축이 위."""
    q = d / (np.abs(d) ** np.array([2.6, 2.0, 2.0])).sum(1, keepdims=True) ** (1 / 2.2)
    p = q * SIZE
    p[:, 1] *= np.where(d[:, 1] < 0, .5, 1)
    m = p * 9
    lump = fbm(m + 3, 1.2, 0, 3) * .030 + fbm(m + 9, 4, 1, 3) * .010
    top = np.clip(d[:, 1] * 1.6 - .1, 0, 1)
    x, z = p[:, 0], p[:, 2]
    cut, lip = np.zeros(len(d)), np.zeros(len(d))
    for c in (-.092, -.031, .031, .092):   # 비스듬한 칼집 네 개
        s = (x - c) * .82 - z * .57 + fbm(m + 5, 2.5, 2, 3) * .0022
        along = ((x - c) * .57 + z * .82) / .056
        w = .0088 * np.clip(1 - along**2, 0, 1) ** .6 + 1e-5
        t = s / w
        cut = np.maximum(cut, np.clip(1.25 - np.abs(t), 0, 1) ** .7 * (np.abs(along) < 1))
        lip = np.maximum(lip, np.exp(-((np.abs(t) - 1.5) / .4) ** 2) * (.55 + .45 * np.sign(t)) * (np.abs(along) < .95))
    cut, lip = cut * top, lip * top
    rough = fbm(m + 1, 13, 3, 3)
    n = p / SIZE**2
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    p = p * (1 + lump)[:, None] + n * ((lip * .0042 - cut * .0060) * (1 + .25 * rough))[:, None]
    low = -.30 * SIZE[1]
    p[:, 1] = np.where(p[:, 1] < low, low + (p[:, 1] - low) * .12, p[:, 1])
    return p, cut, lip, rough, m


def srgb(*c):
    return (np.array(c) / 255) ** 2.2


def blend(a, b, t):
    return a + (np.asarray(b) - a) * np.clip(t, 0, 1)[:, None]


def save(name, a):
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(f"{TEX}/{name}.webp", quality=92)


def paint():
    yy, xx = np.mgrid[0:N, 0:N]
    u, v = (xx + .5) / N * 2 - 1, (yy + .5) / N * 2 - 1
    q = np.maximum(np.hypot(u, v), 1e-6)
    r = np.minimum(q / .97, 1)
    cy = 1 - 2 * r * r
    s = np.sqrt(np.clip(1 - cy * cy, 0, 1))
    d = np.stack([u / q * s, cy, v / q * s], -1).reshape(-1, 3)
    p, cut, lip, rough, m = surface(d)
    fine, mid, big = fbm(m + 2, 34, 0, 3), fbm(m + 7, 8, 1, 4), fbm(m + 4, 1.8, 2, 3)
    bake = np.clip(.56 + big * .15 + mid * .10 + lip * .5 + np.clip(d[:, 1], 0, 1) * .12 + np.clip((np.abs(d[:, 0]) - .6) * .35, 0, .12), 0, 1)
    c = blend(np.tile(srgb(212, 152, 82), (N * N, 1)), srgb(150, 80, 32), bake * 1.7)
    c = blend(c, srgb(86, 41, 17), (bake - .58) * 2.6)
    c = blend(c, srgb(46, 24, 13), (lip * bake + mid * .12 - .55) * 1.6)
    c = blend(c, srgb(232, 192, 130), cut * 1.25 - .15 + mid * .10)
    c = blend(c, srgb(190, 128, 66), cut * np.clip(mid * .6 + rough * .35, 0, 1))
    flour = np.clip(mid * .55 + big * .35 + fine * .25 - .1, 0, 1) * (1 - np.clip(cut * 1.6, 0, 1)) * np.clip(d[:, 1] * 3, 0, 1)
    c = blend(c, srgb(236, 222, 200), flour * .55) * (1 + fine * .055)[:, None]
    save("crust_long", np.clip(c, 0, 1).reshape(N, N, 3) ** (1 / 2.2))
    h = (lip * 4.2 - cut * 6.0 + fine * .10 + mid * .16 + cut * fine * .3).reshape(N, N)
    h = gaussian_filter(h - gaussian_filter(h, 14), .7)
    g = np.gradient(h)
    n = np.stack([-g[1] * 2.0, g[0] * 3.2, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    # 방의 재질과 같은 꾸밈: 법선 XY, 거칠기, 가림
    ao = np.clip(1 - cut * .35, 0, 1).reshape(N, N)
    Image.fromarray((np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, np.full((N, N), .62), ao]) * 255).astype(np.uint8)).save(
        f"{TEX}/crust_long_n.webp", quality=92, exact=True)


def model():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=1, calc_uvs=False)
    me = bpy.context.object.data
    d = np.array([v.co[:] for v in me.vertices])
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    t = np.array([p.vertices[:] for p in me.polygons])
    # d는 (길이, 위, 폭). Blender 좌표로는 (x, -폭, 위)
    p = surface(d)[0]
    p[:, 1] -= p[:, 1].min()
    rad = np.sqrt(np.clip((1 - d[:, 1]) / 2, 0, 1)) * .97
    q = np.maximum(np.hypot(d[:, 0], d[:, 2]), 1e-6)
    uv = np.stack([.5 + d[:, 0] / q * rad / 2, .5 - d[:, 2] / q * rad / 2], -1)
    v = np.stack([p[:, 0], -p[:, 2], p[:, 1]], -1)
    n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    if (n * (v[t].mean(1) - v.mean(0))).sum() < 0:
        t = t[:, ::-1]
    np.savez_compressed(f"{OUT}/loaves.npz", v=v, t=t, uv=uv)
    print("loaf", v.min(0).round(3), v.max(0).round(3), len(t))


if __name__ == "__main__":
    os.makedirs(TEX, exist_ok=True)
    paint()
    model()
