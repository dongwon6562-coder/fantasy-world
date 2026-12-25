"""구운 빛(하늘, 해가 튕긴 빛, 등불)을 합치고 잡티를 지워 lightmap.hdr로 저장한다.

python lightmap.py <크기> [square]
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from assemble import PLACES
from sky import write_hdr
from textures import write_import

SUN = np.array([5.00, 2.38, 0.77])   # game/alley/alley.tscn의 해 빛(색 x 세기, 선형)과 같은 값


def denoise(a, sigma=1.1):
    """빈 자리(0)를 섞지 않는 흐림. 밝기 차이가 큰 경계는 덜 섞는다."""
    m = (a.sum(-1, keepdims=True) > 0).astype(np.float32)
    w = gaussian_filter(m, (sigma, sigma, 0))
    b = gaussian_filter(a * m, (sigma, sigma, 0)) / np.maximum(w, 1e-4)
    return np.where(w > .02, b, 0)


def main(size, place="alley"):
    out, game = PLACES[place]
    L = [np.load(f"{out}/lm_{k}_{size}.npy").astype(np.float32) for k in ("sky", "sun", "lamp")]
    # 붉은 하늘은 어두우므로 그늘이 까맣게 뭉개지지 않게 하늘빛을 조금 올린다
    a = denoise(L[0], 1.7) * 1.45 + denoise(L[1] * SUN.astype(np.float32), 2.2) + denoise(np.minimum(L[2], 12), 1.3) * .55
    a = np.minimum(a, 10)
    print("min/median/max of filled", [round(float(x), 3) for x in np.percentile(a[a.sum(-1) > 0].mean(-1), [5, 50, 99])])
    path = f"{game}/textures/lightmap.hdr"
    write_hdr(path, a[::-1])
    write_import(path, 0, False, False)


if __name__ == "__main__":
    main(int(sys.argv[1]), *sys.argv[2:])
