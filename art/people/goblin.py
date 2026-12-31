"""다 만든 어른의 몸을 고블린의 비율로 바꾼다. 아이(child.py)와 같은 방식이라 옷, 뼈대, 표정이 함께 따라온다.

고블린: 키 1.25 m, 큰 머리, 옆으로 뻗은 뾰족한 귀, 박쥐 같은 들창코, 넓은 입, 튀어나온 눈두덩, 긴 팔과 큰 손.
"""
import numpy as np


def bump(p, c, s):
    return np.exp(-(((p - c) / s) ** 2).sum(1) / 2)[:, None]


def ease(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


# 고블린도 저마다 다르게 생겼다. tall 키, head 머리 크기, seed와 warts 사마귀, frown 찌푸림, corner 입꼬리(+면 처지고 -면 웃는다),
# slant 눈꼬리, ear 귀의 [옆, 위, 뒤], nose 코의 넓이, wide 어깨와 몸통의 넓이, belly 배, eye 눈의 크기, jaw 턱의 넓이
KINDS = {
    "goblin": dict(tall=1.24, head=1.06, seed=8, warts=46, frown=1., corner=1., slant=1., ear=(.092, .044, -.044), nose=1., wide=0., belly=1., eye=.20, jaw=1.),
    "goblin_old": dict(tall=1.20, head=1.03, seed=31, warts=58, frown=.45, corner=.35, slant=-.15, ear=(.104, -.012, -.040), nose=1.15, wide=-.04, belly=.5, eye=.12, jaw=.4),
    "goblin_trader": dict(tall=1.14, head=1.02, seed=12, warts=9, frown=.10, corner=-.75, slant=.55, ear=(.098, .062, -.030), nose=.62, wide=-.05, belly=.35, eye=.34, jaw=.1),
    "goblin_mason": dict(tall=1.56, head=1.10, seed=77, warts=30, frown=.70, corner=.45, slant=.2, ear=(.062, .020, -.040), nose=1.35, wide=.20, belly=1.5, eye=.08, jaw=1.7),
}


class Goblin:
    """neck, hands, shoulders: 선 자세의 관절. ears: 두 귀의 점들의 가운데와 붙은 자리의 x."""

    def __init__(self, neck, top, eyes, nose, chin, ears, arms, kind="goblin"):
        self.k = KINDS[kind]; tall = self.k["tall"]
        self.neck, self.eyes, self.nose, self.chin, self.ears, self.arms = (np.asarray(a, float) for a in (neck, eyes, nose, chin, ears, arms))
        self.head = self.k["head"]
        self.body = (tall - self.head * (top - self.neck[1])) / self.neck[1]

    def face(self, p):
        q = p.copy(); K = self.k
        mid = self.eyes.mean(0)
        near = ease((p[:, 1] - self.neck[1] + .01) / .06)
        front = ease((p[:, 2] - mid[2] + .075) / .07)
        # 머리통은 낮고 뒤로 넘어간다
        up = ease((p[:, 1] - mid[1] - .012) / .09) * near
        q[:, 1] -= up * np.maximum(p[:, 1] - mid[1] - .012, 0) * .24
        q[:, 2] -= up * .020 * front
        # 턱은 넓고 짧고, 앞으로 나온다
        low = ease((mid[1] - .028 - p[:, 1]) / .055) * near
        jaw = np.clip((mid[1] - .070 - p[:, 1]) / .045, 0, 1)
        q[:, 0] += (p[:, 0] - mid[0]) * (.12 * K["jaw"] * low - .34 * jaw * jaw * near)
        q[:, 2] += low * front * .006 + jaw * jaw * front * near * .016
        q[:, 1] -= jaw * jaw * front * near * .004
        # 눈두덩은 튀어나오고 눈은 조금 크고 멀다
        for e, sg in zip(self.eyes, (1, -1)):
            r = p - e
            k = np.exp(-(r ** 2).sum(1) / (2 * .021 ** 2))[:, None]
            slant = np.stack([-r[:, 1] * sg, r[:, 0] * sg, 0 * r[:, 0]], 1) * .30 * K["slant"]      # 눈꼬리가 치켜 올라간다
            q += (r * K["eye"] + slant) * k + np.array([sg * .0035, 0, -.0060]) * k
            # 눈살을 찌푸려 안쪽 눈썹이 콧등으로 몰리고 바깥쪽은 솟는다
            q += np.array([-sg * .0030, -.0125, .0150]) * K["frown"] * bump(p, e + [-sg * .015, .019, .012], [.011, .0085, .016])
            q += np.array([0, -.0010, .0120]) * (.4 + .6 * K["frown"]) * bump(p, e + [sg * .004, .022, .010], [.013, .0070, .016])
            q += np.array([sg * .002, .0060, .0060]) * K["frown"] * bump(p, e + [sg * .024, .021, -.002], [.011, .0085, .016])
            q -= np.array([0, 0, .0050]) * bump(p, e + [-sg * .004, -.017, .008], [.018, .0060, .014])       # 눈 밑이 패었다
            cheek = bump(p, e + [sg * .018, -.031, .004], [.013, .009, .016])
            q += np.array([sg * .0095, .003, .0100]) * cheek
            hollow = bump(p, e + [sg * .017, -.056, .000], [.012, .015, .020])
            q -= np.array([sg * .0130, 0, .0095]) * hollow
            fold = bump(p, self.nose + [sg * .021, -.014, -.018], [.0045, .013, .014])       # 코 옆에서 입가로 내려오는 골
            q -= np.array([0, 0, .0050]) * fold
        # 코: 박쥐처럼 짧고 넓적하고, 끝이 들려 콧구멍이 앞을 본다
        n = self.nose
        whole = np.exp(-((p[:, 0] - n[0]) / .019) ** 4) * ease((p[:, 2] - n[2] + .040) / .03) * ease((p[:, 1] - n[1] + .022) / .010) * ease((mid[1] + .012 - p[:, 1]) / .025)
        q[:, 2] -= whole * np.maximum(p[:, 2] - n[2] + .020, 0) * .55
        tip = bump(p, n + [0, -.003, -.004], [.013, .010, .014])[:, 0]
        q[:, 1] += tip * .0105
        q[:, 0] += (p[:, 0] - n[0]) * whole * .42 * K["nose"] * ease((n[1] + .020 - p[:, 1]) / .02)
        for y in (.016, .025, .034):         # 콧등의 주름
            ridge = np.exp(-((p[:, 1] - n[1] - y) / .0028) ** 2 / 2 - ((p[:, 0] - n[0]) / .013) ** 2 / 2) * ease((p[:, 2] - n[2] + .035) / .02)
            q[:, 2] += ridge * .0042 * min(1., K["frown"] + .1)
        # 입은 옆으로 넓다
        lips = np.exp(-((p[:, 1] - n[1] + .026) / .013) ** 2 / 2) * ease((p[:, 2] - n[2] + .055) / .03)
        q[:, 0] += (p[:, 0] - n[0]) * lips * .40
        q[:, 1] -= lips * .0095 * K["corner"] * np.clip(np.abs(p[:, 0] - n[0]) / .026, 0, 1.2) ** 2.2      # 입꼬리가 처졌다
        rng = np.random.default_rng(K["seed"])       # 사마귀와 혹
        for _ in range(K["warts"]):
            c = np.array([rng.uniform(-.065, .065), rng.uniform(self.chin[1], mid[1] + .085), mid[2] + .03]); size = rng.uniform(.0028, .0052)
            if min(np.linalg.norm(c[:2] - e[:2]) for e in self.eyes) < .021: continue
            near2 = np.exp(-((p[:, 0] - c[0]) ** 2 + (p[:, 1] - c[1]) ** 2) / (2 * size ** 2)) * front * near
            q[:, 2] += near2 * size * .55
        # 귀: 바깥, 뒤, 위로 길게 뽑아 끝을 모은다
        for c, sg in zip(self.ears, (1, -1)):
            out = (p[:, 0] - c[0]) * sg
            k = np.exp(-(((p[:, 1] - c[1]) / .040) ** 4 + ((p[:, 2] - c[2]) / .034) ** 4)) * ease(out / .012)
            far = k * np.clip(out / .021, 0, 1.25)
            pull = far[:, None] * np.array([sg * K["ear"][0], K["ear"][1], K["ear"][2]])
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
        if self.k["wide"]:                      # 어깨와 몸통의 넓이. 팔은 통째로 옆으로 옮긴다
            half = abs(self.arms[0][0][0]) * self.body
            high = ease((p[:, 1] - n[1] * .30) / (n[1] * .35))
            whole[:, 0] += np.clip(whole[:, 0], -half, half) * self.k["wide"] * high
            whole[:, 2] += np.clip(whole[:, 2], -.2, .2) * self.k["wide"] * .8 * high * ease((half * 1.05 - np.abs(whole[:, 0]) / (1 + self.k["wide"])) / .04)
        belly = bump(p, np.array([0, n[1] * .69, .10]), [.10, .085, .10])
        whole += np.array([0, -.006, .035]) * self.k["belly"] * belly
        foot = ease((.10 - p[:, 1]) / .05)
        whole[:, 2] += foot * np.maximum(p[:, 2], 0) * .22
        return whole * (1 - w) + (n * self.body + (q - n) * self.head) * w

    def turn(self, p, d):
        """표정이 움직이는 양 d를 새 비율에 맞춘다."""
        e = 1e-2
        return (self(p + d * e) - self(p)) / e


def of(d, posed, names, group, kind="goblin"):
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
                  [(j("left_arm"), j("left_hand")), (j("right_arm"), j("right_hand"))], kind)
