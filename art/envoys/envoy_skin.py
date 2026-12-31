"""말하는 고블린의 머리 살갗. art/guild/goblin_skin.py와 같은 방법이되 사람마다 다르게 칠한다.

/root/gv/bin/python art/envoys/envoy_skin.py <이름> ...   -> game/people/textures/<이름>_head_color.webp
들의 고블린은 때가 끼고 눈에 흉터가 있지만, 이들은 씻고 산다. 늙은 사신은 검버섯과 옅은 빛, 약초꾼은 주근깨와 밝은 빛, 석수는 돌가루와 어두운 빛이다.
"""
import sys
import cv2
import numpy as np
from PIL import Image

T = "/home/user/fantasy-world/game/people/textures/"
# seed, tone 전체의 빛깔, dirt 얼룩, red 코와 귀의 붉은 기, spot 반점의 짙기, shade 눈가의 그늘, dust 돌가루, paint 우르가쉬의 사신이 이마와 볼에 긋는 흰 흙 줄
KIN = {
    "izrik": dict(seed=31, tone=[.76, .73, .72], dirt=.35, red=.55, spot=1.3, shade=1.0, dust=0, paint=1, scalp=1),
    "pelka": dict(seed=12, tone=[.86, .92, .74], dirt=.25, red=.85, spot=.45, shade=.45, dust=0, paint=0, scalp=0),
    "dorg": dict(seed=77, tone=[.60, .62, .60], dirt=.6, red=.45, spot=.8, shade=.9, dust=.18, paint=0, scalp=1),
}
for name in sys.argv[1:]:
    k = KIN[name]
    box = f"/root/build/resident_{name}/"
    a = np.asarray(Image.open(box + "head_color.png").convert("RGB"), np.float32) / 255
    N, pos, rng = a.shape[0], np.load(box + "head_pos.npy"), np.random.default_rng(k["seed"])

    def noise(n):
        x = cv2.resize(rng.standard_normal((n, n)).astype(np.float32), (N, N), interpolation=cv2.INTER_CUBIC)
        return x / x.std()

    z = np.load(f"/root/build/{'neighbor' if name == 'pelka' else 'baker'}/body.npz", allow_pickle=True)      # 그림의 자리(head_pos)는 살갗 사진을 옮겨 둔 사람의 것이다
    r, g = z["rest"].astype(float), lambda n: z["g_" + n] > .5
    nose = r[g("nose_region")]
    tip = nose[np.argmax(nose[:, 2])]
    eyes = [r[g(s + "_eye")].mean(0) for s in ("left", "right")]
    blob = lambda p, s: np.exp(-(((pos - p) / s) ** 2).sum(-1)).astype(np.float32)
    dark = lambda c, m, col: c * np.exp(-m[..., None] * np.array(col, np.float32))
    c = a ** 2.2
    if k["scalp"]:                                                                   # 머리털 자국을 지운다
        bald = np.clip((pos[..., 1] - eyes[0][1] - .035) / .02, 0, 1)
        bald = np.maximum(bald, np.clip((tip[2] - .075 - pos[..., 2]) / .02, 0, 1) * (np.abs(pos[..., 0]) < .082) * np.clip((pos[..., 1] - tip[1] + .03) / .02, 0, 1))[..., None]
        soft, wide = cv2.GaussianBlur(c, (0, 0), 14 * N / 2048), cv2.GaussianBlur(c, (0, 0), 90 * N / 2048)
        face = np.median(c[(np.abs(pos[..., 0]) < .05) & (pos[..., 2] > tip[2] - .05)], 0)
        c = c * (1 - bald) + face * .92 * np.clip(soft / wide, .8, 1.2) * np.exp(noise(500) * .035)[..., None] * bald
    c = dark(c, (np.clip(noise(26) * .6 + noise(70) * .4 - .75, 0, 1) * np.clip((pos[..., 1] - tip[1] - .02) / .06, 0, 1) + np.clip(noise(120) - 1.3, 0, 1) * .7) * k["spot"], [.83, .60, .83])
    warm = blob(tip, [.020, .016, .03]) * .9 + np.clip((np.abs(pos[..., 0]) - .078) / .012, 0, 1) * .8 + sum(blob(e + [0, -.012, .01], [.020, .010, .03]) for e in eyes) * .4
    warm = warm + sum(blob(e + [s * .016, -.032, .01], [.018, .014, .03]) for e, s in zip(eyes, (1, -1))) * .35
    c = c * (1 + k["red"] * warm[..., None] * np.array([.75, .05, .10], np.float32))
    c = dark(c, sum(blob(e + [0, .006, .012], [.024, .016, .03]) for e in eyes) * k["shade"], [.7, .75, .6])
    c = c * np.array(k["tone"], np.float32)
    c = dark(c, np.clip(noise(12) * .5 + noise(33) * .5 - .1, 0, 1.4) * k["dirt"], [.42, .36, .42])
    fold = blob(tip + [0, .030, -.012], [.012, .012, .02]) * .4 + sum(blob(tip + [s * .021, -.014, -.018], [.005, .014, .02]) + blob(e + [s * .017, -.056, 0], [.012, .017, .03]) * .6 + blob(e + [-s * .004, -.015, .008], [.017, .007, .02]) for e, s in zip(eyes, (1, -1)))
    c = dark(c, fold * (.4 + .6 * k["shade"]) * .9, [.85, .95, .75])
    c = dark(c, blob(tip + [0, -.027, -.012], [.034, .0065, .03]), [.45, 1.1, .8])
    if k["dust"]:
        dust = np.clip(noise(22) * .55 + noise(55) * .35 + noise(200) * .2 - .1, 0, 1.2) * k["dust"] * .5
        c = c * (1 - dust[..., None]) + np.array([.30, .29, .27], np.float32) * dust[..., None]
    if k["paint"]:                                                                   # 이마의 세로 줄 하나, 볼의 가로 줄 둘. 손가락으로 그어 가장자리가 거칠다
        front, rough = np.clip((pos[..., 2] - tip[2] + .085) / .02, 0, 1), noise(260) * .0011 + noise(60) * .0007
        line = lambda across, along, half, wide_: np.clip((wide_ - np.abs(across + rough)) / .0012, 0, 1) * np.clip((half - np.abs(along + rough * 2)) / .004, 0, 1) * front
        m = line(pos[..., 0] - tip[0], pos[..., 1] - eyes[0][1] - .050, .026, .0042)
        for e, s in zip(eyes, (1, -1)):
            for down in (-.031, -.042):
                m = np.maximum(m, line(pos[..., 1] - e[1] - down - .12 * (pos[..., 0] - e[0]) * s, pos[..., 0] - e[0] - s * .008, .017 - (down < -.04) * .004, .0028))
        m = m * np.clip(.80 + noise(170) * .22, .2, .95)
        c = c * (1 - m[..., None]) + np.array([.56, .52, .44], np.float32) * m[..., None]
    out = (c.clip(0, 1) ** (1 / 2.2) * 255 + .5).astype(np.uint8)
    Image.fromarray(out).resize((1024, 1024), Image.LANCZOS).save(f"{T}{name}_head_color.webp", quality=93)
    print(name, "head", np.median(c.reshape(-1, 3), 0).round(3))
