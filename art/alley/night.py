"""밤의 골목: 별과 은하수가 뜬 하늘, 달빛과 등불로 다시 섞은 라이트맵.

python night.py <라이트맵 크기> [square]
노을 때 구운 빛 세 장을 그대로 쓰므로 새로 굽지 않는다. 달은 해가 지던 자리에 떠서 그림자의 방향이 같다.
"""
import os
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from assemble import GAME, PLACES, SUN_AZ
from lightmap import denoise
from sky import PH, write_hdr
from textures import write_import

SKY = "qwantani_night_puresky"     # 4096 x 2048
MOON_IN_SCAN = 230 / 360           # 원본에서 달이 있는 자리


def sky():
    a = np.load(f"{PH}/hdri/{SKY}.npy").astype(np.float32)
    h, w, _ = a.shape
    a = np.roll(a, int(round((SUN_AZ / 360 - MOON_IN_SCAN) * w)), 1)
    lum = a @ np.array([.3, .59, .11], np.float32)
    el = (np.pi / 2 - (np.arange(h) + .5) / h * np.pi)[:, None]
    az = ((np.arange(w) + .5) / w * 2 * np.pi - np.radians(SUN_AZ))[None]
    toward = np.clip((np.cos(el) * np.cos(np.radians(16)) * np.cos(az) + np.sin(el) * np.sin(np.radians(16))) * .5 + .5, 0, 1)
    wide = gaussian_filter(lum, 60, mode=("nearest", "wrap"))
    soft = gaussian_filter(lum, 2.2, mode=("nearest", "wrap"))
    milky = np.clip(gaussian_filter(lum, 5, mode=("nearest", "wrap")) / np.maximum(wide, 1e-4) - 1, 0, 1.5)   # 은하수와 옅은 구름
    star = np.clip(np.clip(lum - soft * 1.12, 0, None) / np.maximum(wide, .2) - .25, 0, None) * .8                                       # 별만 남긴다
    e = np.degrees(el)
    base = np.array([.016, .027, .062]) + np.array([.030, .036, .050]) * np.exp(-np.clip(e, 0, 90) / 14)[..., None]
    glow = np.array([.16, .19, .25]) * (toward[..., None] ** 40) + np.array([.030, .040, .065]) * (toward[..., None] ** 5)
    tint = a / np.maximum(lum, 1e-4)[..., None]
    fade = np.clip(e / 14, 0, 1)[..., None] * (1 - .9 * toward[..., None] ** 24)
    out = base + glow + milky[..., None] * np.array([.055, .058, .075]) * fade + np.minimum(star[..., None] * 1.5, 3.5) * (tint * .6 + .4) * fade
    path = f"{GAME}/textures/sky_night.hdr"
    write_hdr(path, out[: h // 2 + h // 32])
    write_import(path, 0, False, False)
    print("night sky", out[: h // 2].mean((0, 1)).round(3), "stars", int((star > .4).sum()))


def light(size, place="alley"):
    out, game = PLACES[place]
    day, sun, lamp = (np.load(f"{out}/lm_{k}_{size}.npy").astype(np.float32) for k in ("sky", "sun", "lamp"))
    extra = f"{out}/stall/lm_lamp_{size}.npy"      # 큰 도시의 가판에 건 등불은 따로 구워 더 밝게 더한다
    if os.path.exists(extra):
        lamp = lamp + np.load(extra).astype(np.float32) * 2.2
    grey = day.mean(-1, keepdims=True)
    a = denoise(grey, 1.7) * np.array([.20, .27, .42], np.float32) + denoise(sun.mean(-1, keepdims=True), 2.2) * np.array([.22, .29, .42], np.float32)
    a = a + denoise(np.minimum(lamp, 12), 1.3) * 1.15
    a = np.minimum(a, 10)
    path = f"{game}/textures/nightmap.hdr"
    write_hdr(path, a[::-1])
    write_import(path, 0, False, False)
    print("night light 5/50/99%", np.percentile(a[a.sum(-1) > 0].mean(-1), [5, 50, 99]).round(3))


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sky()
    light(int(sys.argv[1]), *sys.argv[2:])
