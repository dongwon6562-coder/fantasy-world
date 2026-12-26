"""다 만든 어른의 몸을 고블린의 비율로 바꾼다. 아이(child.py)와 같은 방식이라 옷, 뼈대, 표정이 함께 따라온다.

고블린: 키 1.25 m, 큰 머리, 옆으로 뻗은 뾰족한 귀, 박쥐 같은 들창코, 넓은 입, 튀어나온 눈두덩, 긴 팔과 큰 손.
"""
import numpy as np


def bump(p, c, s):
    return np.exp(-(((p - c) / s) ** 2).sum(1) / 2)[:, None]


def ease(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


class Goblin:
    """neck, hands, shoulders: 선 자세의 관절. ears: 두 귀의 점들의 가운데와 붙은 자리의 x."""

    def __init__(self, neck, top, eyes, nose, chin, ears, arms, tall=1.24):
        self.neck, self.eyes, self.nose, self.chin, self.ears, self.arms = (np.asarray(a, float) for a in (neck, eyes, nose, chin, ears, arms))
        self.head = 1.06
        self.body = (tall - self.head * (top - self.neck[1])) / self.neck[1]

    def face(self, p):
        q = p.copy()
        mid = self.eyes.mean(0)
        near = ease((p[:, 1] - self.neck[1] + .01) / .06)
        front = ease((p[:, 2] - mid[2] + .075) / .07)
        # 머리통은 낮고 뒤로 넘어간다
        up = ease((p[:, 1] - mid[1] - .012) / .09) * near
        q[:, 1] -= up * np.maximum(p[:, 1] - mid[1] - .012, 0) * .24
        q[:, 2] -= up * .020 * front
        # 턱은 넓고 짧고, 앞으로 나온다
        low = ease((mid[1] - .028 - p[:, 1]) / .055) * near
        q[:, 0] += (p[:, 0] - mid[0]) * .13 * low
        q[:, 1] += low * .010
        q[:, 2] += low * front * .009
        # 눈두덩은 튀어나오고 눈은 조금 크고 멀다
        for e, sg in zip(self.eyes, (1, -1)):
            r = p - e
            k = np.exp(-(r ** 2).sum(1) / (2 * .021 ** 2))[:, None]
            q += r * .24 * k + np.array([sg * .0035, 0, -.0015]) * k
            brow = bump(p, e + [-sg * .004, .021, .012], [.020, .0075, .016])
            q += np.array([0, -.0035, .0095]) * brow
            cheek = bump(p, e + [sg * .017, -.031, .004], [.013, .011, .016])
            q += np.array([sg * .006, .002, .0055]) * cheek
            hollow = bump(p, e + [sg * .020, -.058, -.006], [.012, .015, .016])
            q -= np.array([sg * .0075, 0, .004]) * hollow
        # 코: 박쥐처럼 짧고 넓적하고, 끝이 들려 콧구멍이 앞을 본다
        n = self.nose
        whole = np.exp(-((p[:, 0] - n[0]) / .019) ** 4) * ease((p[:, 2] - n[2] + .040) / .03) * ease((p[:, 1] - n[1] + .022) / .010) * ease((mid[1] + .012 - p[:, 1]) / .025)
        q[:, 2] -= whole * np.maximum(p[:, 2] - n[2] + .020, 0) * .55
        tip = bump(p, n + [0, -.003, -.004], [.013, .010, .014])[:, 0]
        q[:, 1] += tip * .0105
        q[:, 0] += (p[:, 0] - n[0]) * whole * .42 * ease((n[1] + .020 - p[:, 1]) / .02)
        for y in (.016, .025, .034):         # 콧등의 주름
            ridge = np.exp(-((p[:, 1] - n[1] - y) / .0028) ** 2 / 2 - ((p[:, 0] - n[0]) / .013) ** 2 / 2) * ease((p[:, 2] - n[2] + .035) / .02)
            q[:, 2] += ridge * .0022
        # 입은 옆으로 넓다
        lips = np.exp(-((p[:, 1] - n[1] + .026) / .013) ** 2 / 2) * ease((p[:, 2] - n[2] + .055) / .03)
        q[:, 0] += (p[:, 0] - n[0]) * lips * .24
        # 귀: 바깥, 뒤, 위로 길게 뽑아 끝을 모은다
        for c, sg in zip(self.ears, (1, -1)):
            out = (p[:, 0] - c[0]) * sg
            k = np.exp(-(((p[:, 1] - c[1]) / .040) ** 4 + ((p[:, 2] - c[2]) / .034) ** 4)) * ease(out / .012)
            far = k * np.clip(out / .021, 0, 1.25)
            pull = far[:, None] * np.array([sg * .088, .030, -.034])
            thin = .80 * ease(far)
            along = np.stack([p[:, 0], c[1] + .008 + (p[:, 1] - c[1]) * (1 - thin), c[2] + (p[:, 2] - c[2]) * (1 - thin)], -1)
            q += (along - p) * ease(k)[:, None] + pull
        return q

    def __call__(self, p):
        p = np.asarray(p, float)
        n = self.neck
        q = self.face(p)
        # 어깨는 목과 높이가 비슷해도 몸을 따른다
        way = self.eyes.mean(0) + [0, 0, -.09] - n
        way = way / np.linalg.norm(way)
        r = p - n
        up = r @ way
        w = ease((up + .015) / .075) * (1 - ease((np.linalg.norm(r - up[:, None] * way, axis=1) - .10) / .06) * ease((.10 - up) / .05))
        # 목은 몸에 맞는 굵기에서 머리에 맞는 굵기로 이어진다
        slim = (self.body / self.head + (1 - self.body / self.head) * ease((up - .015) / .10))[:, None]
        q = q - (r - up[:, None] * way) * (1 - slim)
        w = w[:, None]
        whole = p * self.body
        # 팔은 길고 손은 크다. 어깨는 좁고 배가 나왔다
        for (sh, hand), sg in zip(self.arms, (1, -1)):
            axis = hand - sh
            long = np.linalg.norm(axis); axis = axis / long
            t = (p - sh) @ axis / long
            off = np.linalg.norm((p - sh) - (t * long)[:, None] * axis, axis=1)
            side = ease((p[:, 0] * sg - abs(sh[0]) * .55) / (abs(sh[0]) * .5)) * ease((.20 - .06 * np.clip(t, 0, 1) - off) / .04)
            side = np.maximum(side, ease((.24 - np.linalg.norm(p - hand - axis * .06, axis=1)) / .05) * ease((p[:, 0] * sg - abs(hand[0]) + .075) / .02) * ease((t - .75) / .1))      # 굽은 팔꿈치 너머의 손가락까지
            whole += (axis * long * self.body * .24) * (np.clip(t - .12, 0, .88) / .88 * side)[:, None]
            k = ease((t - .93) / .10) * side
            c = hand * self.body + axis * long * self.body * .24
            whole += (whole - c) * .30 * k[:, None]
        belly = bump(p, np.array([0, n[1] * .69, .10]), [.10, .085, .10])
        whole += np.array([0, -.006, .035]) * belly
        foot = ease((.10 - p[:, 1]) / .05)
        whole[:, 2] += foot * np.maximum(p[:, 2], 0) * .22
        return whole * (1 - w) + (n * self.body + (q - n) * self.head) * w

    def turn(self, p, d):
        """표정이 움직이는 양 d를 새 비율에 맞춘다."""
        e = 1e-2
        return (self(p + d * e) - self(p)) / e


def of(d, posed, names, group):
    v = np.asarray(d["v_smile"], float)
    at = lambda n: v[group(n)]
    nose, skin, j = at("nose_region"), at("skin_exterior"), lambda n: posed[names.index(n)]
    head = skin[skin[:, 1] > j("neck")[1] + .02]
    eyes = [at("left_eye").mean(0), at("right_eye").mean(0)]
    band = head[np.abs(head[:, 1] - eyes[0][1] + .02) < .03]
    ears = []
    for sg in (1, -1):
        tip = band[np.argmax(band[:, 0] * sg)]
        ears.append([tip[0] - sg * .021, eyes[0][1] - .012, tip[2] + .004])
    return Goblin(j("neck"), skin[:, 1].max(), eyes, nose[np.argmax(nose[:, 2])], [0, at("chin_region")[:, 1].min(), 0], ears,
                  [(j("left_arm"), j("left_hand")), (j("right_arm"), j("right_hand"))])
