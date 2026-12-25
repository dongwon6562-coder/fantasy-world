"""한낮의 골목: 뭉게구름이 뜬 하늘과, 낮의 하늘빛과 햇빛으로 섞은 라이트맵.

python day.py sky            하늘을 만든다(굽기 전에)
python day.py light <크기> [square]   assemble.py bake daysky, daysun 뒤에

해는 게임에서 하늘을 따라 움직이므로 그림에서는 지운다. 튕긴 빛은 한낮의 해 하나로 어림한다.
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from assemble import DAY_AZ, GAME, OUT, PLACES
from lightmap import denoise
from sky import PH, write_hdr
from textures import write_import

SKY = "kloofendal_48d_partly_cloudy_puresky"     # 4096 x 2048
SUN_IN_SCAN = (214 / 360, 47.9)
SUN = np.array([4.6, 4.25, 3.6])                 # game/alley/alley.gd의 한낮 햇빛(색 x 세기, 선형)과 같은 값


def sky():
    a = np.load(f"{PH}/hdri/{SKY}.npy").astype(np.float32)
    a = np.minimum(a[::2, ::2], 12)
    h, w, _ = a.shape
    a = np.roll(a, int(round((DAY_AZ / 360 - SUN_IN_SCAN[0]) * w)), 1)
    el = (np.pi / 2 - (np.arange(h) + .5) / h * np.pi)[:, None]
    az = ((np.arange(w) + .5) / w * 2 * np.pi - np.radians(DAY_AZ))[None]
    s = np.radians(SUN_IN_SCAN[1])
    ang = np.degrees(np.arccos(np.clip(np.cos(el) * np.cos(s) * np.cos(az) + np.sin(el) * np.sin(s), -1, 1)))
    lum = a @ np.array([.3, .59, .11], np.float32)
    up = np.broadcast_to(np.degrees(el) > 8, lum.shape)
    # 해 둘레의 눈부심을 각도마다의 보통 밝기로 나누어 지운다
    edges = np.arange(0, 182, 2.0)
    mid = np.array([np.median(lum[up & (ang >= p) & (ang < p + 4)]) if (up & (ang >= p) & (ang < p + 4)).any() else np.nan for p in edges])
    ok = ~np.isnan(mid)
    level = np.median(mid[ok & (edges > 50) & (edges < 110)])
    # 해에서 멀어질수록 줄기만 하게 고른다. 구름 때문에 튀는 자리를 그대로 나누면 하늘에 둥근 띠가 생긴다
    fall = gaussian_filter(np.minimum.accumulate(np.where(edges[ok] < 46, np.maximum(mid[ok] / level, 1), 1)), 2, mode="nearest")
    glare = np.interp(ang, edges[ok], fall)
    a = a / (glare ** .92)[..., None]
    a = np.minimum(a, 5.5)
    lum = a @ np.array([.3, .59, .11], np.float32)
    # 구름은 하얗게, 하늘은 조금 더 깊은 파랑으로
    blue = np.clip((a[..., 2] / np.maximum(a[..., 0], 1e-3) - 1.25) / .9, 0, 1)[..., None]
    a = a * (1 - blue + blue * np.array([.74, .90, 1.12]))
    a = a * (.46 / np.median(lum[: h // 2]))
    e = np.clip(np.degrees(el), 0, 90)[..., None]
    haze = np.exp(-e / 6.0) * .55
    a = (a * (1 - haze) + np.array([.86, .93, 1.02]) * haze).astype(np.float32)
    below = np.degrees(el[:, 0]) < 0
    a[below] = np.array([.16, .16, .10])
    write_hdr(f"{OUT}/day_blender.hdr", np.roll(a, w // 4, 1)[::2, ::2])
    path = f"{GAME}/textures/sky_day.hdr"
    write_hdr(path, a[: h // 2 + h // 32])
    write_import(path, 0, False, False)
    print("day sky mean", a[: h // 2].mean((0, 1)).round(3), "max", a.max().round(2))


def light(size, place="alley"):
    out, game = PLACES[place]
    up, sun = (np.load(f"{out}/lm_{k}_{size}.npy").astype(np.float32) for k in ("daysky", "daysun"))
    a = denoise(up, 1.7) * 1.15 + denoise(sun * SUN.astype(np.float32), 2.2)
    a = np.minimum(a, 10)
    path = f"{game}/textures/daymap.hdr"
    write_hdr(path, a[::-1])
    write_import(path, 0, False, False)
    print("day light 5/50/99%", np.percentile(a[a.sum(-1) > 0].mean(-1), [5, 50, 99]).round(3))


if __name__ == "__main__":
    sky() if sys.argv[1] == "sky" else light(int(sys.argv[2]), *sys.argv[3:])
