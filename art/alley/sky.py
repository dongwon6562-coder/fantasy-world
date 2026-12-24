"""스캔한 하늘을 노을 색으로 보정하고 해를 골목 방향에 맞춘다."""
import os
import sys

import numpy as np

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
    # 밝은 구름은 살구색, 그늘진 구름과 높은 하늘은 푸른 보라색으로
    gold, dusk = np.array([1.50, .78, .34]), np.array([.80, .80, 1.04])
    mixed = a * .45 + lum[..., None] * .55
    a = (mixed * gold) * warm + (a * .8 + lum[..., None] * .2) * dusk * (1 - warm)
    # 해 반대편 지평선 위에는 분홍빛 띠
    belt = (np.exp(-((np.degrees(El) - 9) / 9) ** 2) * (1 - near) * .75)[..., None]
    a = a * (1 - belt) + (a * .4 + lum[..., None] * .6) * np.array([1.22, .80, .86]) * belt
    a = a * .78
    a = np.where(a > 2, 2 + (a - 2) * .35, a)
    a = np.minimum(a, 6).astype(np.float32)
    below = np.degrees(El) < 0
    a[below] *= .35
    write_hdr(f"{OUT}/sky_blender.hdr", np.roll(a, w // 4, 1)[::4, ::4])
    os.makedirs(GAME + "/textures", exist_ok=True)
    write_hdr(f"{GAME}/textures/sky.hdr", a[: h // 2 + h // 32])   # 지평선 아래는 버린다
    print("upper mean", a[: h // 2].mean((0, 1)))


if __name__ == "__main__":
    main()
