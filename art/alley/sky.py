"""스캔한 하늘을 노을 색으로 보정하고 해를 골목 방향에 맞춘다."""
import os
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from assemble import OUT, SUN_AZ, GAME

PH = os.environ.get("PH_DIR", "/root/ph")


def write_hdr(path, a):
    a = np.maximum(a, 1e-9)
    m = a.max(-1)
    e = np.floor(np.log2(m)) + 1
    rgbe = np.concatenate([np.clip(a * np.exp2(8 - e)[..., None], 0, 255), (e + 128)[..., None]], -1).astype(np.uint8)
    with open(path, "wb") as f:
        f.write(b"#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y %d +X %d\n" % a.shape[:2])
        f.write(rgbe.tobytes())


def main():
    a = np.load(f"{PH}/hdri/kloppenheim_06_puresky.npy").astype(np.float32)
    h, w, _ = a.shape
    src = 220 / 360   # 원본에서 해가 있는 자리
    a = np.roll(a, int(round((SUN_AZ / 360 - src) * w)), 1)
    az = (np.arange(w) + .5) / w * 2 * np.pi - np.radians(SUN_AZ)
    el = np.pi / 2 - (np.arange(h) + .5) / h * np.pi
    El, Az = np.meshgrid(el, az, indexing="ij")
    cosang = np.cos(El) * np.cos(np.radians(12)) * np.cos(Az) + np.sin(El) * np.sin(np.radians(12))
    near = np.clip(cosang * .5 + .5, 0, 1) ** 3
    low = np.exp(-np.clip(np.degrees(El), 0, 90) / 16)
    warm = np.clip(.25 * low + .65 * near + .5 * near * low, 0, 1)[..., None]
    lum = a @ np.array([.3, .59, .11], np.float32)
    # 밝기는 스캔한 구름에서 가져오고, 색은 해와의 거리와 높이에 따라 노을로 다시 입힌다
    base = gaussian_filter(lum, (h / 14, w / 14), mode=("nearest", "wrap"))
    cloud = np.clip(lum / np.maximum(base, 1e-4), .35, 2.2)          # 구름의 결
    e = np.clip(np.degrees(El), 0, 90)
    stops = np.array([0, 7, 17, 34, 60, 90])
    sunny = np.array([(1.55, .50, .13), (1.42, .50, .17), (1.10, .46, .26), (.62, .37, .37), (.34, .29, .42), (.24, .25, .42)])
    away = np.array([(.46, .29, .33), (.50, .31, .37), (.42, .30, .42), (.30, .27, .43), (.23, .24, .41), (.20, .22, .39)])
    ramp = lambda c: np.stack([np.interp(e, stops, c[:, i]) for i in range(3)], -1)
    k = (np.clip(cosang * .5 + .5, 0, 1) ** 2.2)[..., None]
    a = ramp(away) * (1 - k) + ramp(sunny) * k
    # 해 쪽 구름은 가장자리가 불붙은 듯 밝고, 두꺼운 곳은 보랏빛으로 가라앉는다
    bright, thick = np.clip(cloud - 1, 0, 1.2)[..., None], np.clip(1 - cloud, 0, .65)[..., None]
    a = a * (1 + bright * np.array([1.0, .62, .38])) * (1 - thick * np.array([.72, .85, .62]))
    disc = np.exp(-np.degrees(np.arccos(np.clip(cosang, -1, 1))) / 5.5)[..., None]
    a = (a + disc * np.array([2.6, 1.25, .42])).astype(np.float32)
    below = np.degrees(El) < 0
    a[below] *= .35
    write_hdr(f"{OUT}/sky_blender.hdr", np.roll(a, w // 4, 1)[::4, ::4])
    os.makedirs(GAME + "/textures", exist_ok=True)
    write_hdr(f"{GAME}/textures/sky.hdr", a[: h // 2 + h // 32])   # 지평선 아래는 버린다
    print("upper mean", a[: h // 2].mean((0, 1)))


if __name__ == "__main__":
    main()
