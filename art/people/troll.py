"""다 만든 어른의 몸을 트롤의 비율로 바꾼다. 고블린(goblin.py)과 같은 방식이다.

트롤: 키 2.5 m. 산만 한 어깨와 굽은 등, 무릎까지 오는 굵은 팔, 짧은 다리, 어깨 사이에 파묻힌 작은 머리, 튀어나온 아래턱.
"""
import numpy as np
from goblin import bump, ease


class Troll:
    def __init__(self, neck, top, eyes, nose, chin, ears, arms, hips, legs, tall=2.5):
        self.neck, self.eyes, self.nose, self.chin, self.ears, self.arms, self.hips, self.legs = (np.asarray(a, float) for a in (neck, eyes, nose, chin, ears, arms, hips, legs))
        self.body = tall / top * 1.10
        self.head = self.body * .90

    def face(self, p):
        q = p.copy(); mid = self.eyes.mean(0); n = self.nose
        near = ease((p[:, 1] - self.neck[1] + .01) / .06); front = ease((p[:, 2] - mid[2] + .075) / .07)
        up = ease((p[:, 1] - mid[1] - .010) / .08) * near       # 낮고 뒤로 넘어간 이마
        q[:, 1] -= up * np.maximum(p[:, 1] - mid[1] - .010, 0) * .42; q[:, 2] -= up * .030 * front
        low = ease((mid[1] - .040 - p[:, 1]) / .050) * near       # 넓고 크게 튀어나온 턱
        q[:, 0] += (p[:, 0] - mid[0]) * .34 * low; q[:, 2] += low * front * .030; q[:, 1] -= low * front * .010
        for e, sg in zip(self.eyes, (1, -1)):
            r = p - e; k = np.exp(-(r ** 2).sum(1) / (2 * .020 ** 2))[:, None]
            q += -r * .20 * k + np.array([-sg * .002, 0, -.0050]) * k          # 작고 깊이 박힌 눈
            q += np.array([0, -.0050, .0190]) * bump(p, e + [-sg * .002, .022, .010], [.026, .0095, .018])     # 처마 같은 눈두덩
            q += np.array([-sg * .0030, -.0110, .0100]) * bump(p, e + [-sg * .016, .017, .012], [.011, .0085, .016])      # 찌푸린 미간
            q -= np.array([0, 0, .0045]) * bump(p, e + [-sg * .003, -.017, .008], [.018, .006, .014])
            q += np.array([sg * .013, .003, .014]) * bump(p, e + [sg * .017, -.032, .004], [.014, .012, .017])
            q -= np.array([sg * .011, 0, .010]) * bump(p, e + [sg * .020, -.060, -.004], [.012, .014, .016])
        q[:, 2] += .012 * bump(p, np.array([mid[0], mid[1] + .020, mid[2] + .02]), [.012, .008, .02])[:, 0]
        whole = np.exp(-((p[:, 0] - n[0]) / .024) ** 4) * ease((p[:, 2] - n[2] + .042) / .03) * ease((p[:, 1] - n[1] + .022) / .010) * ease((mid[1] + .012 - p[:, 1]) / .025)
        q[:, 0] += (p[:, 0] - n[0]) * whole * .85 * ease((n[1] + .030 - p[:, 1]) / .03)      # 넓적하게 눌린 코
        q[:, 2] -= whole * np.maximum(p[:, 2] - n[2] + .016, 0) * .30
        q[:, 1] -= .004 * whole * ease((n[1] + .015 - p[:, 1]) / .02)
        for y in (.018, .029):
            q[:, 2] += .0035 * np.exp(-((p[:, 1] - n[1] - y) / .0034) ** 2 / 2 - ((p[:, 0] - n[0]) / .016) ** 2 / 2) * ease((p[:, 2] - n[2] + .035) / .02)
        lips = np.exp(-((p[:, 1] - n[1] + .028) / .014) ** 2 / 2) * ease((p[:, 2] - n[2] + .055) / .03); q[:, 0] += (p[:, 0] - n[0]) * lips * .46; q[:, 1] -= lips * .010 * np.clip(np.abs(p[:, 0] - n[0]) / .026, 0, 1.2) ** 2.2
        under = bump(p, np.array([n[0], n[1] - .040, n[2] - .012]), [.030, .008, .018])[:, 0]; q[:, 2] += under * .008; q[:, 1] += under * .003
        rng = np.random.default_rng(4)       # 돌덩이 같은 혹
        for _ in range(40):
            c = np.array([rng.uniform(-.07, .07), rng.uniform(self.chin[1], mid[1] + .09)]); size = rng.uniform(.0035, .0075)
            if min(np.linalg.norm(c - e[:2]) for e in self.eyes) < .022 or abs(c[1] - n[1] + .028) < .009: continue
            q[:, 2] += np.exp(-((p[:, 0] - c[0]) ** 2 + (p[:, 1] - c[1]) ** 2) / (2 * size ** 2)) * front * near * size * .6
        for c, sg in zip(self.ears, (1, -1)):       # 짧고 두꺼운 귀. 끝은 뒤로 접혔다
            out = (p[:, 0] - c[0]) * sg; k = np.exp(-(((p[:, 1] - c[1]) / .040) ** 4 + ((p[:, 2] - c[2]) / .034) ** 4)) * ease(out / .012)
            q += (k * np.clip(out / .021, 0, 1.2))[:, None] * np.array([sg * .034, .010, -.040])
        return q

    def __call__(self, p):
        p = np.asarray(p, float); n, B = self.neck, self.body; q = self.face(p)
        way = self.eyes.mean(0) + [0, 0, -.09] - n; way = way / np.linalg.norm(way); r = p - n; up = r @ way
        w = ease((up + .015) / .075) * (1 - ease((np.linalg.norm(r - up[:, None] * way, axis=1) - .10) / .06) * ease((.10 - up) / .05))
        thick = (1 + .55 * (1 - ease((up - .01) / .09)) * ease((up + .06) / .05))[:, None]      # 목은 머리보다 굵다
        q = q + (r - up[:, None] * way) * (thick - 1); w = w[:, None]
        whole = p.copy(); hy, ny = self.hips[1], n[1]; t = (p[:, 1] - hy) / (ny - hy)
        reach = np.zeros(len(p)); arm = np.zeros((len(p), 3))
        for (sh, el, hand), sg in zip(self.arms, (1, -1)):
            a1, a2 = el - sh, hand - el; l1, l2 = np.linalg.norm(a1), np.linalg.norm(a2); a1, a2 = a1 / l1, a2 / l2
            s1 = np.clip((p - sh) @ a1, -.03, l1); d1 = np.linalg.norm(p - sh - s1[:, None] * a1, axis=1); s2 = np.clip((p - el) @ a2, 0, l2 + .20); d2 = np.linalg.norm(p - el - s2[:, None] * a2, axis=1)
            low = (d2 < d1); d = np.where(low, d2, d1); side = ease((p[:, 0] * sg - abs(sh[0]) * .72) / (abs(sh[0]) * .42)) * ease((.175 - d) / .04)
            on = np.where(low[:, None], el + s2[:, None] * a2, sh + s1[:, None] * a1); s = np.where(low, l1 + s2, s1) / (l1 + l2)      # 팔의 가운데 줄과 어깨에서 잰 정도
            fat = np.interp(s, [0, .25, .48, .62, .80, .97, 1.08, 1.4], [.42, .60, .60, .74, .66, .36, .44, .42])
            long = np.where(low[:, None], a1 * l1 * .20 + a2 * np.minimum(s2, l2)[:, None] * .30, a1 * np.maximum(s1, 0)[:, None] * .20)
            hold = ease((s2 - l2 + .01) / .05) * low      # 손은 통째로 키운다
            grow = (p - on) * fat[:, None] * (1 - hold)[:, None] + (p - hand) * .46 * hold[:, None]
            arm += (long + grow + np.array([sg * .062, .018, .012])) * side[:, None]; reach = np.maximum(reach, side)
        body = ease((t + .25) / .3) * (1 - ease((t - 1.02) / .12)); mid_z = np.interp(t, [0, .5, 1], [self.hips[2], self.hips[2] - .01, n[2] - .02])
        wide = np.interp(t, [-.2, 0, .35, .75, 1.0, 1.1], [.22, .26, .34, .42, .30, .10])
        trunk = np.stack([p[:, 0] * wide, 0 * t, (p[:, 2] - mid_z) * (wide + .08)], 1) * body[:, None]
        trunk += np.array([0, -.010, .105]) * bump(p, np.array([0, hy + .13, .10]), [.13, .10, .09]) * (1 - reach)[:, None]        # 처진 배
        trunk += np.array([0, .060, -.085]) * bump(p, np.array([0, ny - .06, n[2] - .10]), [.15, .10, .10])         # 굽은 등의 혹
        rng = np.random.default_rng(6); back = ease((mid_z - .015 - p[:, 2]) / .05) * ease((t - .45) / .2)       # 등과 어깨에 솟은 바위 같은 혹
        for _ in range(46):
            c = np.array([rng.uniform(-.20, .20), ny + rng.uniform(-.26, .05)]); size = rng.uniform(.011, .024); d2 = ((p[:, 0] - c[0]) ** 2 + (p[:, 1] - c[1]) ** 2) / size ** 2
            trunk += (back * np.exp(-d2 ** 2 / 3) * size * .85)[:, None] * np.array([c[0] * 1.5, .45, -1])
        whole += trunk * (1 - .6 * reach)[:, None] + arm
        for (hip, knee, foot), sg in zip(self.legs, (1, -1)):       # 짧고 굵은 다리, 넓은 발
            s = np.clip((hip[1] - p[:, 1]) / (hip[1] - foot[1]), 0, 1); y = [hip, knee, foot]; k = (hip[1] - knee[1]) / (hip[1] - foot[1])
            c = np.stack([np.interp(s, [0, k, 1], [q_[i] for q_ in y]) for i in (0, 2)], 1); side = ease(p[:, 0] * sg / .03 + .5) * ease((hip[1] + .02 - p[:, 1]) / .10) * (1 - reach)
            fat = np.interp(s, [0, .3, k, .75, .90, 1], [.26, .36, .46, .54, .50, .42]); whole[:, 0] += (p[:, 0] - c[:, 0]) * fat * side + sg * np.interp(s, [0, k, 1], [.060, .085, .118]) * side; whole[:, 2] += (p[:, 2] - c[:, 1]) * fat * side
        whole[:, 1] -= .16 * np.minimum(p[:, 1], hy) * ease(p[:, 1] / .12)      # 다리가 짧은 만큼 몸 전체가 내려온다
        whole *= B; seat = (n + [0, .020, .045]) * B - [0, .16 * hy * B, 0]
        return whole * (1 - w) + (seat + (q - n) * self.head) * w

    def turn(self, p, d):
        e = 1e-2
        return (self(p + d * e) - self(p)) / e


def of(d, posed, names, group):
    v = np.asarray(d["v_smile"], float); at = lambda n: v[group(n)]; j = lambda n: posed[names.index(n)]
    nose, skin = at("nose_region"), at("skin_exterior"); head = skin[skin[:, 1] > j("neck")[1] + .02]; eyes = [at("left_eye").mean(0), at("right_eye").mean(0)]
    band = head[np.abs(head[:, 1] - eyes[0][1] + .02) < .03]; ears = []
    for sg in (1, -1):
        tip = band[np.argmax(band[:, 0] * sg)]; ears.append([tip[0] - sg * .021, eyes[0][1] - .012, tip[2] + .004])
    limbs = lambda *a: [tuple(j(f"{s}_{n}") for n in a) for s in ("left", "right")]
    return Troll(j("neck"), skin[:, 1].max(), eyes, nose[np.argmax(nose[:, 2])], [0, at("chin_region")[:, 1].min(), 0], ears, limbs("arm", "elbow", "hand"), j("hips"), limbs("leg", "knee", "foot"))
