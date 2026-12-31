"""다 만든 어른의 몸을 아이의 비율로 바꾼다. 옷, 털, 뼈대, 표정이 모두 같은 틀로 함께 줄어들어 서로 어긋나지 않는다.

얼굴 모형에는 어른만 들어 있다. 아이는 키에 견줘 머리가 크고, 눈이 크고, 코와 턱이 작다.
"""
import numpy as np

HEIGHT = {6: 1.15, 7: 1.21, 8: 1.27, 9: 1.32, 10: 1.38, 11: 1.43, 12: 1.49}


class Child:
    """marks: 선 자세에서의 목 관절, 정수리 높이, 두 눈의 가운데, 코끝, 턱 끝."""

    def __init__(self, age, neck, top, eyes, nose, chin):
        self.neck, self.eyes, self.nose, self.chin = (np.asarray(a, float) for a in (neck, eyes, nose, chin))
        t = np.clip((age - 6) / 6, 0, 1)
        self.head = .885 + .05 * t
        self.body = (HEIGHT[age] - self.head * (top - self.neck[1])) / self.neck[1]
        self.narrow = .15 - .05 * t                    # 어깨를 좁히는 정도
        self.big, self.jaw, self.small = .17 - .06 * t, .17 - .06 * t, .26 - .10 * t      # 눈을 키우고, 턱과 코를 줄이는 정도

    def face(self, p):
        """얼굴 안의 비율. 어른 크기의 자리에서 셈한다."""
        q = p.copy()
        mid = self.eyes.mean(0)
        low = np.clip((mid[1] - p[:, 1]) / (mid[1] - self.chin[1]), 0, 1.6)
        near = np.clip((p[:, 1] - self.neck[1] + .02) / .07, 0, 1)            # 목으로 갈수록 원래대로
        s = low * low * (3 - 2 * np.minimum(low, 1)) * near
        q[:, 1] += np.minimum(low, 1.15) * (mid[1] - self.chin[1]) * self.jaw * near
        q[:, 0] = mid[0] + (q[:, 0] - mid[0]) * (1 - .045 * np.minimum(s, 1))
        q[:, 2] -= .008 * np.minimum(s, 1) * np.clip((p[:, 2] - mid[2] + .05) / .05, 0, 1)      # 턱이 덜 나온다
        # 이마는 높고 둥글다
        up = np.clip((p[:, 1] - mid[1] - .015) / .06, 0, 1) * np.clip((p[:, 2] - mid[2] + .06) / .06, 0, 1)
        q[:, 2] += .005 * np.sin(np.pi * np.clip(up, 0, 1)) * near
        n = self.nose - [0, -.004, .016]
        k = np.exp(-(((p - n) / [.025, .024, .024]) ** 2).sum(1) / 2)[:, None]
        q += (n - p) * [.80, .30, .55] * self.small * k
        for e in self.eyes:
            r = p - e
            k = np.exp(-(r ** 2).sum(1) / (2 * .026 ** 2))[:, None]
            q += r * self.big * k
        for sg in (-1, 1):          # 통통한 볼
            c = np.array([mid[0] + sg * .040, mid[1] - .046, mid[2] - .012])
            k = np.exp(-((p - c) ** 2).sum(1) / (2 * .020 ** 2))[:, None]
            q += np.array([sg * .0035, 0, .0035]) * k
        return q

    def __call__(self, p):
        p = np.asarray(p, float)
        q = self.face(p)
        slim = 1 - .10 * np.exp(-((p[:, 1] - self.neck[1] - .015) / .045) ** 2) * (np.abs(p[:, 0]) < .12)      # 목도 가늘다
        q[:, 0] *= slim
        p = np.stack([p[:, 0] * slim, p[:, 1], p[:, 2]], -1)
        w = np.clip((p[:, 1] - self.neck[1] + .035) / .075, 0, 1)
        w = w * w * (3 - 2 * w)
        # 어깨는 목과 높이가 비슷해도 머리가 아니라 몸을 따른다
        side = np.clip((np.abs(p[:, 0]) - .060) / .065, 0, 1)
        low = np.clip((self.neck[1] + .095 - p[:, 1]) / .05, 0, 1)
        w = (w * (1 - side * side * (3 - 2 * side) * low * low * (3 - 2 * low)))[:, None]
        n = self.neck
        whole = p * self.body
        # 아이는 어깨가 좁다
        up = np.clip((p[:, 1] / n[1] - .58) / .30, 0, 1)
        whole[:, 0] *= 1 - self.narrow * up * up * (3 - 2 * up)
        return whole * (1 - w) + (n * self.body + (q - n) * self.head) * w

    def turn(self, p, d):
        """표정이 움직이는 양 d를 새 비율에 맞춘다."""
        e = 1e-2
        return (self(p + d * e) - self(p)) / e


def of(age, d, posed, names, group):
    """body.npz의 d와 자세 잡은 관절에서 틀을 만든다. age가 "goblin"이면 고블린의 틀이다."""
    if str(age).startswith("goblin"):
        import goblin
        return goblin.of(d, posed, names, group, age)
    if age == "troll":
        import troll
        return troll.of(d, posed, names, group)
    v = np.asarray(d["v_smile"], float)
    at = lambda n: v[group(n)]
    nose = at("nose_region")
    neck = posed[names.index("neck")]
    skin = at("skin_exterior")
    return Child(age, neck, skin[:, 1].max(), [at("left_eye").mean(0), at("right_eye").mean(0)], nose[np.argmax(nose[:, 2])], [0, at("chin_region")[:, 1].min(), 0])
