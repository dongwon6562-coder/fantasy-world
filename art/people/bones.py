"""얼굴 뼈대를 사람마다 다르게 다듬는다. body.py가 쓴다.

코, 턱, 광대, 이마를 밀리미터로 적으면, GNM의 얼굴 공간 안에서 그 자리로 가는 가장 자연스러운 얼굴을 푼다.
점을 직접 밀지 않으므로 콧방울과 입술, 눈꺼풀이 함께 따라 움직이고 얼굴이 찌그러지지 않는다.
"""
import numpy as np

# 얼굴점 68개: 0~16 턱선(8이 턱 끝), 17~21과 22~26 눈썹, 27~30 콧등, 31~35 콧방울, 36~41과 42~47 눈, 48~67 입
RIGHT = {0: 16, 1: 15, 2: 14, 3: 13, 4: 12, 5: 11, 6: 10, 7: 9, 17: 26, 18: 25, 19: 24, 20: 23, 21: 22, 31: 35, 32: 34, 48: 54, 49: 53, 50: 52, 59: 55, 58: 56, 60: 64, 61: 63, 67: 65}
# 특징마다 1mm를 적었을 때 점이 가는 쪽 [바깥, 위, 앞]. 짝이 있는 점은 오른쪽만 적는다
MOVES = {
    "nose_long": {30: (0, -1, 0), 31: (0, -.9, 0), 32: (0, -1, 0), 33: (0, -1, 0), 29: (0, -.6, 0), 28: (0, -.3, 0)},
    "nose_out": {30: (0, 0, 1), 33: (0, 0, .6), 32: (0, 0, .5), 29: (0, 0, .8), 28: (0, 0, .5), 27: (0, 0, .25)},
    "nose_wide": {31: (1, 0, 0), 32: (.5, 0, 0)},
    "nose_hump": {28: (0, 0, 1), 29: (0, 0, .7), 27: (0, 0, .3), 30: (0, -.3, 0)},
    "nose_up": {30: (0, 1, .3), 33: (0, .4, 0)},
    "jaw_wide": {3: (.7, 0, 0), 4: (1, 0, 0), 5: (1, 0, 0), 6: (.8, 0, 0), 7: (.4, 0, 0)},
    "chin_long": {8: (0, -1, 0), 7: (0, -.95, 0), 6: (0, -.7, 0), 5: (0, -.4, 0), 57: (0, -.25, 0), 58: (0, -.25, 0)},
    "chin_out": {8: (0, 0, 1), 7: (0, 0, .8), 6: (0, 0, .4)},
    "cheek_wide": {0: (.6, 0, 0), 1: (1, 0, 0), 2: (.8, 0, 0), 3: (.3, 0, 0)},
    "brow_out": {17: (0, 0, .6), 18: (0, 0, 1), 19: (0, 0, 1), 20: (0, 0, 1), 21: (0, 0, 1), 27: (0, 0, .7)},
    "brow_low": {17: (0, -.8, 0), 18: (0, -1, 0), 19: (0, -1, 0), 20: (0, -1, 0), 21: (0, -1, 0)},
    "eye_big": {37: (0, .6, 0), 38: (0, .6, 0), 40: (0, -.4, 0), 41: (0, -.4, 0)},
    "eye_tilt": {36: (0, 1, 0), 39: (0, -.4, 0)},
    "eye_apart": {36: (1, 0, 0), 37: (1, 0, 0), 38: (1, 0, 0), 39: (1, 0, 0), 40: (1, 0, 0), 41: (1, 0, 0), 17: (.7, 0, 0), 18: (.8, 0, 0), 19: (.8, 0, 0), 20: (.8, 0, 0), 21: (.8, 0, 0)},
    "mouth_wide": {48: (1, 0, 0), 60: (1, 0, 0), 49: (.5, 0, 0), 59: (.5, 0, 0)},
    "mouth_low": {k: (0, -1, 0) for k in (48, 49, 50, 51, 57, 58, 59, 60, 61, 62, 66, 67)},
    "lips_full": {50: (0, .8, .5), 51: (0, .8, .5), 49: (0, .4, .2), 57: (0, -1, .6), 58: (0, -.9, .5), 59: (0, -.4, .2)},
}

# 게임에서 사람마다 -1~1로 섞는 얼굴의 차이. 눈의 자리는 건드리지 않는다
VARY = {
    "be_nose": {"nose_long": 2.5, "nose_out": 3.5, "nose_hump": 2.5, "nose_wide": -1.5},
    "be_jaw": {"jaw_wide": 5, "chin_long": 2, "chin_out": 2.5, "hollow": -1},
    "be_gaunt": {"hollow": 6, "cheek_wide": 2.5, "chin_long": 3.5, "lips_full": -1.5},
    "be_brow": {"brow_out": 3.5, "brow_low": 2.5, "mouth_wide": 3},
}


def points(want):
    """적은 특징들을 얼굴점마다의 움직임(mm)으로 모은다."""
    t = np.zeros((68, 3))
    for name, much in want.items():
        for k, way in MOVES[name].items():
            t[k] += np.array(way) * (-1, 1, 1) * much      # 오른쪽 점은 -x가 바깥이다
            if k in RIGHT:
                t[RIGHT[k]] += np.array(way) * much
    return t


class Sculptor:
    def __init__(self, head, marks, part):
        """head: GNM 머리 모형, marks: 68점의 [점, 비율]들, part: 얼굴에 쓰는 성분의 번호"""
        self.part, self.head = part, head
        basis = np.asarray(head.vertex_identity_basis, float)[part]
        pull = lambda b: np.stack([sum(b[:, int(m[2 * j])] * float(m[2 * j + 1]) for j in range(3)) for m in marks], 1)
        self.J = pull(basis)                                   # (성분, 68, 3)
        self.gaunt = [np.asarray(head.vertex_group(s + "_cheek_region")) > .5 for s in ("right", "left")]
        self.cheek = np.stack([basis[:, g].mean(1) for g in self.gaunt], 1)

    def solve(self, want, soft=.0011):
        """want: {특징: mm}. hollow는 볼이 꺼지는 정도. 바뀐 만큼의 성분을 돌려준다."""
        want = dict(want); hollow = want.pop("hollow", 0.)
        t = points(want) / 1000
        sure = np.where(np.abs(t) > 0, 1., .45)                  # 적지 않은 점은 느슨하게 제자리를 지킨다
        A = (self.J * sure).reshape(len(self.J), -1).T; y = (t * sure).ravel()
        for i, side in enumerate((-1, 1)):
            A = np.r_[A, self.cheek[:, i].T * 1.6]; y = np.r_[y, np.array([-side * hollow, 0, -hollow * .8]) / 1000 * 1.6]
        A, y = A / soft, y / soft
        x = np.zeros(self.head.identity_dim); x[self.part] = np.linalg.solve(A.T @ A + np.eye(A.shape[1]), A.T @ y)
        return x
