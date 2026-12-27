"""한 사람만의 주름과 살결. skin_maps.py가 쓴다.

피부 사진은 여럿이 나눠 쓰므로, 저마다의 이마 주름, 눈가 주름, 팔자 주름, 눈 밑 그늘, 점, 얽은 자국을 그림 위에 새로 그린다.
얼굴점(lm_px.npy)은 2048 그림에서의 자리이고, 누구나 같다.
"""
import cv2
import numpy as np

SIDES = ((36, 39, 31, 48, 17, 21, -1), (45, 42, 35, 54, 26, 22, 1))      # 눈꼬리, 눈머리, 콧방울, 입꼬리, 눈썹 바깥과 안쪽, 바깥쪽


class Creases:
    def __init__(self, N, marks, seed):
        self.N, self.k, self.m = N, N / 2048, marks.astype(float)
        self.r = np.random.default_rng(seed)
        self.groove, self.swell = np.zeros((N, N), np.float32), np.zeros((N, N), np.float32)

    def line(self, pts, deep, wide=2.6):
        """부드러운 곡선 하나. 양 끝으로 갈수록 얕고 가늘다. 골의 옆은 조금 부푼다"""
        pts = np.array(pts, float); t = np.linspace(0, 1, len(pts)); u = np.linspace(0, 1, 160)
        path = np.stack([np.polyval(np.polyfit(t, pts[:, i], min(3, len(pts) - 1)), u) for i in (0, 1)], 1)
        n = 9; a = np.interp(u * (n - 1), np.arange(n), self.r.normal(0, 1, n)); path[:, 1] += a * 1.3
        broken = np.interp(u * (n - 1), np.arange(n), self.r.uniform(.55, 1, n))
        one, side = np.zeros_like(self.groove), np.zeros_like(self.groove)
        for i in range(len(u) - 1):
            s = np.sin(np.pi * np.clip(u[i], .03, .97)) ** .7 * broken[i]
            p, q = [tuple((path[j] * self.k * 16).round().astype(int).tolist()) for j in (i, i + 1)]
            cv2.line(one, p, q, float(s), max(1, int(round(wide * self.k * (.6 + .6 * s)))), cv2.LINE_AA, 4)
            cv2.line(side, p, q, float(s), max(2, int(round(wide * self.k * 4.5))), cv2.LINE_AA, 4)
        self.groove = np.maximum(self.groove, cv2.GaussianBlur(one, (0, 0), .9 * self.k) * deep)
        self.swell = np.maximum(self.swell, cv2.GaussianBlur(side, (0, 0), 5 * self.k) * deep)

    def forehead(self, much):
        a, b = self.m[17:27, 0].min() + 20, self.m[17:27, 0].max() - 20; top = self.m[17:27, 1].min()
        for i in range(int(round(2 + 2.4 * much))):
            y = top - 42 - i * self.r.uniform(27, 36); x0, x1 = a + self.r.uniform(0, 90), b - self.r.uniform(0, 90)
            dip = self.r.uniform(2, 12)
            self.line([(x0, y + 10), (x0 + (x1 - x0) * .28, y - 5), ((x0 + x1) / 2, y + dip), (x0 + (x1 - x0) * .72, y - 5), (x1, y + 10)], much * self.r.uniform(.5, .95), 3.0)

    def frown(self, much):
        x, y = self.m[21:23, 0].mean(), self.m[21:23, 1].mean()
        for s in (-1, 1):
            if self.r.random() < .85:
                e = self.r.uniform(13, 21) * s; self.line([(x + e, y - 34), (x + e * .8, y - 8), (x + e * 1.05, y + 22)], much * self.r.uniform(.5, 1), 3.0)

    def eyes(self, much):
        for out, inn, *_, s in SIDES:
            c, d = self.m[out], self.m[inn]
            for a in np.linspace(-.55, .75, int(round(2 + 3 * much))) + self.r.normal(0, .07, int(round(2 + 3 * much))):
                long = self.r.uniform(34, 70) * (.6 + .5 * much); st = np.array([s * 16, a * 20]); way = np.array([np.cos(a) * s, np.sin(a)])
                self.line([c + st, c + st + way * long * .5 + [0, 3], c + st + way * long + [0, 8]], much * self.r.uniform(.4, .8), 2.0)
            for low in (30, 46):      # 눈 밑
                self.line([d + [s * 6, low * .5], (c + d) / 2 + [0, low + 6], c + [-s * 12, low * .75]], much * self.r.uniform(.35, .65), 2.4)

    def cheeks(self, much):
        for *_, wing, lip, _, _, s in SIDES:
            w, l = self.m[wing], self.m[lip]
            self.line([w + [s * 12, -26], w + [s * 34, 8], l + [s * 34, -34], l + [s * 38, 8]], min(1.2, much * self.r.uniform(.9, 1.15)), 3.8)
            if much > .55:
                self.line([l + [s * 8, 6], l + [s * 20, 40], l + [s * 20, 82]], much * self.r.uniform(.4, .8), 3.0)

    def spots(self, count, low, high, size):
        """점이나 얽은 자국. 볼과 이마, 턱에 흩어진다"""
        o = np.zeros_like(self.groove); x0, x1 = self.m[1, 0] + 60, self.m[15, 0] - 60; y0, y1 = self.m[17:27, 1].min() - 110, self.m[8, 1] - 30
        while count > 0:
            p = np.array([self.r.uniform(x0, x1), self.r.uniform(y0, y1)])
            if min(np.linalg.norm((p - self.m[i:j].mean(0)) / q) for i, j, q in ((36, 42, (70, 48)), (42, 48, (70, 48)), (48, 68, (125, 45)))) < 1: continue      # 눈과 입은 피한다
            cv2.ellipse(o, tuple((p * self.k).round().astype(int).tolist()), tuple(max(1, int(round(self.r.uniform(*size) * self.k * q))) for q in (1, self.r.uniform(.7, 1))), float(self.r.uniform(0, 180)), 0, 360, float(self.r.uniform(low, high)), -1, cv2.LINE_AA); count -= 1
        return cv2.GaussianBlur(o, (0, 0), 1.1 * self.k)

    def under_eyes(self):
        o = np.zeros_like(self.groove)
        for out, inn, *_ in SIDES:
            c = (self.m[out] * .42 + self.m[inn] * .58 + [0, 34]) * self.k; cv2.ellipse(o, tuple(c.round().astype(int).tolist()), (int(46 * self.k), int(17 * self.k)), 0, 0, 360, 1., -1)
        return cv2.GaussianBlur(o, (0, 0), 11 * self.k)

    def beard(self):
        """깎은 수염 자리"""
        half = [(548, 700), (590, 720), (610, 860), (650, 975), (740, 1050), (840, 1070), (900, 1040), (940, 1016), (985, 1022), (1024, 1026)]
        low = [(1024, 1330), (880, 1325), (740, 1290), (610, 1200), (545, 1090), (525, 960), (530, 820)]
        o = np.zeros_like(self.groove)
        for flip in (0, 1):
            cv2.fillPoly(o, [np.array([((2047 - x if flip else x) * self.k, y * self.k) for x, y in half + low]).round().astype(np.int32)], 1.)
        o = cv2.GaussianBlur(o, (0, 0), 16 * self.k); lips = np.zeros_like(o); cv2.fillPoly(lips, [(self.m[48:60] * self.k).round().astype(np.int32)], 1.)
        return o * (1 - np.clip(cv2.GaussianBlur(cv2.dilate(lips, np.ones((int(9 * self.k) | 1,) * 2)), (0, 0), 4 * self.k), 0, 1))
