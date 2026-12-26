"""트롤의 살갗. 몸의 자리(미터)로 무늬를 정해, 머리와 몸통과 팔다리의 그림이 이음매 없이 이어진다.

/root/gv/bin/python troll_skin.py <작업 폴더> <출력 폴더>
"""
import sys
import cv2
import numpy as np
from PIL import Image
from scipy.interpolate import LinearNDInterpolator, NearestNDInterpolator
from scipy.ndimage import map_coordinates

box, out = sys.argv[1:3]; N = 1024
d = np.load(f"{box}/body.npz", allow_pickle=True); rest, quads, uv, tile = d["rest"].astype(float), d["quads"], d["uv"].astype(float), d["tile"]; hc = uv.mean(1); g = lambda n: d["g_" + n] > .5
nose = rest[g("nose_region")]; tip = nose[np.argmax(nose[:, 2])]; eyes = [rest[g(s + "_eye")].mean(0) for s in ("left", "right")]
grids = {}


def noise(p, size, seed):
    if seed not in grids: grids[seed] = np.random.default_rng(seed).standard_normal((48, 48, 48)).astype(np.float32)
    x = map_coordinates(grids[seed], [(p[..., i] / size) for i in range(3)], order=1, mode="wrap"); return x / .55


def cells(p, size, seed):
    """갈라진 돌의 무늬. 0은 금이 간 자리."""
    rng = np.random.default_rng(seed); q = p / size + np.stack([noise(p, size * .8, seed + 40 + i) for i in range(3)], -1) * .18; c = np.floor(q); a = np.full(p.shape[:2], 9.); b = a.copy(); t = rng.random((17, 17, 17, 3))
    for i in np.ndindex(3, 3, 3):
        n = c + np.array(i) - 1; k = (n % 17).astype(int); f = np.linalg.norm(n + t[k[..., 0], k[..., 1], k[..., 2]] - q, axis=-1); b = np.minimum(b, np.maximum(a, f)); a = np.minimum(a, f)
    return b - a


for part, (u0, v0) in dict(head=(0, .5), body=(0, 0), arms=(.5, .5), legs=(.5, 0)).items():
    sel = (tile == 1001) & ((hc[:, 0] > .5) == (u0 > 0)) & ((hc[:, 1] > .5) == (v0 > 0)); U = (uv[sel].reshape(-1, 2) - [u0, v0]) * 2; P = rest[quads[sel].ravel()]
    _, one = np.unique((U * 4096).round(), axis=0, return_index=True); U, P = U[one], P[one]; x, y = np.meshgrid((np.arange(256) + .5) / 256, 1 - (np.arange(256) + .5) / 256); at = np.stack([x, y], -1)
    pos = LinearNDInterpolator(U, P)(at); hole = np.isnan(pos[..., 0]); pos[hole] = NearestNDInterpolator(U, P)(at[hole]); p = cv2.resize(pos.astype(np.float32), (N, N), interpolation=cv2.INTER_CUBIC)
    big, mid, small = noise(p, .11, 1) * .6 + noise(p, .05, 2) * .4, noise(p, .022, 3), noise(p, .007, 4) * .6 + noise(p, .0034, 5) * .5
    crack, plate = cells(p, .034, 6), cells(p, .012, 7); up = np.clip((p[..., 1] - .95) / .45, 0, 1); behind = np.clip((.02 - p[..., 2]) / .06, 0, 1)
    hard = np.clip(.55 + .4 * big + .5 * behind * up, 0, 1)      # 돌처럼 굳은 정도
    if part == "head": hard = hard * np.clip(1.5 - np.exp(-((p - tip) ** 2).sum(-1) / .06 ** 2) * 1.0, .3, 1)
    lines = np.exp(-(crack / .055) ** 2) * hard; fine = np.exp(-(plate / .10) ** 2) * (1 - .5 * hard); h = -lines * 1.5 - fine * .55 + small * .30 + mid * .35
    c = np.array([.150, .150, .118]) * np.exp(big[..., None] * np.array([.24, .20, .24]) + mid[..., None] * .12 + small[..., None] * .09); warm = np.clip(noise(p, .08, 8) - .4, 0, 1)[..., None]; c = c * (1 - warm * .4) + np.array([.17, .125, .085]) * warm * .4
    c *= np.exp(-(lines * 1.25 + fine * .55)[..., None]); moss = np.clip(noise(p, .045, 9) * .55 + noise(p, .012, 10) * .35 + up * 1.7 * (.35 + behind) - 1.15, 0, 1)
    if part in ("arms", "legs"): moss *= .6
    if part == "head": moss = moss * np.clip((p[..., 1] - eyes[0][1] - .05) / .04 + behind, 0, 1)
    c = c * (1 - moss[..., None] * .9) + np.array([.060, .092, .022]) * np.exp(small * .35 + noise(p, .0025, 11) * .25)[..., None] * moss[..., None] * .9; h += moss * (.5 + noise(p, .0028, 12) * .5); red = np.zeros((N, N))
    if part == "head":
        photo = cv2.resize(np.asarray(Image.open(f"{box}/head_color.png").convert("RGB"), np.float32) / 255, (N, N), interpolation=cv2.INTER_AREA) ** 2.2; l = photo.mean(-1); det = l / cv2.GaussianBlur(l, (0, 0), 22)
        face = np.clip(1.4 - np.linalg.norm((p - tip - [0, .02, -.02]) / [.075, .085, .07], axis=-1), 0, 1); c *= (1 + (np.clip(det, .5, 1.4) - 1) * face * .9)[..., None]; h += np.log(np.clip(det, .5, 1.5)) * 1.8 * face
        blob = lambda q, s: np.exp(-(((p - q) / s) ** 2).sum(-1)); c *= np.exp(-sum(blob(e + [0, -.002, .012], [.026, .018, .03]) for e in eyes)[..., None] * np.array([.95, 1.05, 1.0])); c = c * (1 - blob(tip, [.022, .018, .03])[..., None] * .5) + np.array([.17, .10, .075]) * blob(tip, [.022, .018, .03])[..., None] * .5; c *= np.exp(-blob(tip + [0, -.028, -.012], [.036, .008, .03])[..., None] * np.array([.6, 1., .9]))
    h = h.astype(np.float32); gx, gy = cv2.Sobel(h, cv2.CV_32F, 1, 0, scale=1 / 8), cv2.Sobel(h, cv2.CV_32F, 0, 1, scale=1 / 8); n = np.stack([-gx * 2.0, gy * 2.0, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    save = lambda a, name, q: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(f"{out}/troll_{part}_{name}.webp", quality=q)
    save(np.clip(c, 0, 1) ** (1 / 2.2), "color", 90); save(n * .5 + .5, "normal", 90); save(np.stack([1 - lines * .5 - fine * .2, .74 + .1 * moss - .06 * small, red], -1), "orm", 88); print(part, c.mean((0, 1)).round(3))
