"""말하는 고블린의 눈: 사람 눈의 결에 호박빛을 입히고, 눈동자는 세로로 조금 길다. 들의 고블린처럼 붉게 타지 않는다.

/root/gv/bin/python art/envoys/envoy_eyes.py   -> game/people/textures/eye_amber.webp, eye_dimgold.webp
"""
import cv2
import numpy as np
from PIL import Image

T = "/home/user/fantasy-world/game/people/textures/"
src = np.asarray(Image.open(T + "eye_green.webp").convert("RGB"), np.float32) / 255
n = src.shape[0]
y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n - .5
for name, deep, light, white, slit in (("amber", (.20, .075, .012), (.86, .52, .13), (.80, .74, .56), .50), ("dimgold", (.17, .11, .045), (.74, .62, .36), (.74, .68, .52), .62)):
    k = 1.16                                                                 # 홍채가 사람보다 크다
    a = cv2.remap(src, (x / k + .5) * n, (y / k + .5) * n, cv2.INTER_CUBIC)
    r = np.hypot(x, y) / k
    lum = a.mean(-1)
    ring = np.clip((r - .055) / .19, 0, 1)
    t = np.clip((lum - .10) / .38, 0, 1) * .75 + .25 * (1 - ring)
    iris = (np.array(deep) * (1 - t[..., None]) + np.array(light) * t[..., None]) * (1 - .65 * np.clip((r - .205) / .045, 0, 1))[..., None]
    pupil = np.clip((1 - np.hypot(x / (.072 * k * slit), y / (.105 * k))) / .10, 0, 1)
    iris = iris * (1 - pupil[..., None]) + .006 * pupil[..., None]
    edge = np.clip((.253 - r) / .010, 0, 1)[..., None]
    out = a * np.array(white) * 1.12 * (1 - edge) + iris * edge
    Image.fromarray((out.clip(0, 1) * 255 + .5).astype(np.uint8)).save(f"{T}eye_{name}.webp", quality=93)
    imp = open(T + "eye_goblin.webp.import").read().split("\n")
    open(f"{T}eye_{name}.webp.import", "w").write("\n".join(l for l in imp if not l.startswith(("uid=", "path", "dest_files", "source_file"))))
