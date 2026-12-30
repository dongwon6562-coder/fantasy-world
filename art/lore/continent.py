"""아르벨론 대륙의 그림 지도. 높낮이를 셈해 비스듬히 눕혀 보고, 그 위에 물감과 펜으로 숲, 밭, 모래, 성을 그린다. 이름은 게임이 적는다.

python continent.py [그림]       gv로 돌린다. 기본은 game/notebook/continent.webp
"""
import os
import sys

import cv2
import numba as nb
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "../../game/notebook/continent.webp")
W, H = 2372, 1352                 # 수첩의 두 쪽 593 x 338 포인트의 네 배
g = np.random.default_rng(12)
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
U, V = X / W, Y / H
A = W / H
# 나라의 자리(가로, 세로). notebook의 world_map.gd와 같게
LANDS = dict(kardun=(.40, .23), ordenheim=(.69, .19), silvaren=(.185, .43), aurenfeld=(.41, .60), belmare=(.27, .83), azharan=(.70, .77), urgash=(.845, .46), caelum=(.565, .425))
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def noise(scale, octaves=5, ridged=False, gain=.5):
    out, amp, all_ = np.zeros((H, W), np.float32), 1., 0.
    for _ in range(octaves):
        k = cv2.resize(g.uniform(-1, 1, (int(H / scale) + 4, int(W / scale) + 4)).astype(np.float32), (int((int(W / scale) + 4) * scale), int((int(H / scale) + 4) * scale)), interpolation=cv2.INTER_CUBIC)[:H, :W]
        k = 1 - 2 * np.abs(k) if ridged else k
        out += amp * k
        all_ += amp
        amp, scale = amp * gain, max(scale / 2, 1.5)
    return out / all_


def near(name, rx, ry=None):
    x, y = LANDS[name]
    return np.exp(-(((U - x) / rx)**2 + ((V - y) / (ry or rx * A))**2))


def curve(points, n=400):
    """점들을 부드럽게 잇는다"""
    p = np.array([points[0]] + list(points) + [points[-1]], float)
    out = []
    for i in range(1, len(p) - 2):
        t = np.linspace(0, 1, n // (len(p) - 3), endpoint=False)[:, None]
        a, b, c, d = p[i - 1:i + 3]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3))
    return np.concatenate(out + [p[-2:-1]]) * (W, H)


def land():
    """바다 위의 땅의 모양. 0이 물가다"""
    d = 1 - (np.abs((U - .51) / .435)**2.5 + np.abs((V - .505) / .425)**2.5)
    d += noise(330, 6) * .62 + noise(90, 5) * .16
    d -= .95 * np.exp(-(((U - .17) / .075)**2 + ((V - .985) / .15)**2))        # 벨마레의 만
    d -= .75 * np.exp(-(((U - .40) / .055)**2 + ((V - 1.0) / .10)**2))
    d -= .55 * np.exp(-(((U - .555) / .05)**2 + ((V - .02) / .12)**2))         # 북쪽 바다의 협만
    d -= .6 * np.exp(-(((U - .98) / .05)**2 + ((V - .70) / .12)**2))
    for x, y, r in ((.095, .87, .020), (.135, .93, .014), (.06, .77, .012), (.20, .955, .012), (.945, .83, .017), (.055, .20, .014)):
        d = np.maximum(d, .5 * (1 - np.hypot((U - x) * A, V - y) / (r * A)) + noise(40, 4) * .5)
    for name in LANDS:
        d += .5 * near(name, .07)
    return d


def heights(d):
    on = step(0, .5, d)
    ridge = np.clip(noise(150, 6, True, .55) * .75 + .42, 0, 1.2)
    crag = np.clip(noise(70, 5, True, .6) * .7 + .45, 0, 1.2)
    north = near("kardun", .19, .15) * step(.42, .24, V + noise(200, 3) * .05)
    spine = np.exp(-((U - .60 - .05 * np.sin(V * 9)) / .035)**2) * step(.36, .22, V)                 # 카르둔과 오르덴하임 사이
    edge = np.exp(-((np.hypot((U - .845) * 1.0, (V - .46) * .6) - .105) / .030)**2) * step(.70, .80, U)      # 우르가쉬를 두른 검은 산
    south = np.exp(-(((U - .555) / .030)**2 + ((V - .72) / .13)**2))
    west = np.exp(-(((U - .285) / .020)**2 + ((V - .42) / .13)**2)) * .5
    h = on * (north * ridge * 1.15 + spine * ridge * .75 + edge * crag * .85 + south * ridge * .5 + west * ridge * .6)
    h += on * near("ordenheim", .10, .11) * .10 * (1 + np.floor(noise(110, 3) * 3) * .35)
    dunes = np.abs(np.sin((U * .8 + V * A * .55) * 175 + noise(130, 3) * 9))
    h += on * near("azharan", .125, .16) * dunes * .030
    h += on * (.02 + .035 * np.clip(noise(120, 4), 0, 1))
    return h.astype(np.float32)


RIVERS = [
    [(.405, .30), (.385, .37), (.41, .44), (.375, .52), (.385, .60), (.345, .69), (.315, .77), (.285, .855), (.245, .905)],
    [(.522, .487), (.50, .512), (.475, .53), (.43, .565), (.385, .60)],
    [(.20, .34), (.225, .43), (.20, .52), (.13, .57), (.06, .60)],
    [(.655, .28), (.70, .34), (.735, .27), (.80, .20), (.88, .16)],
    [(.752, .545), (.742, .58), (.77, .64), (.86, .68), (.95, .69)],
]
ROADS = [
    [(.565, .425), (.51, .50), (.41, .60)], [(.41, .60), (.36, .68), (.31, .76), (.27, .83)], [(.41, .60), (.46, .48), (.445, .36), (.40, .23)],
    [(.565, .425), (.62, .33), (.655, .25), (.69, .19)], [(.565, .425), (.69, .43), (.78, .47), (.845, .46)], [(.565, .425), (.61, .57), (.65, .67), (.70, .77)],
    [(.41, .60), (.33, .55), (.27, .49), (.185, .43)],
]


@nb.njit(cache=True)
def tilt(color, high, k):
    """뒤에서 앞으로 땅을 세워 그린다. 앞의 산이 뒤를 가리면 그 테두리에 먹선이 남는다"""
    h, w = high.shape
    out = color.copy()
    ink = np.zeros((h, w), np.float32)
    for x in range(w):
        top = h
        for y in range(h - 1, -1, -1):                # 앞에서 뒤로 가며 아직 안 가린 자리만
            s = int(y - high[y, x] * k)
            if s < top:
                if s < 0:
                    s = 0
                jump = top - s
                for q in range(s, top):
                    out[q, x] = color[y, x]
                top = s
            elif s > top + 3 and y > 2:
                ink[max(top - 1, 0):top + 1, x] = np.maximum(ink[max(top - 1, 0):top + 1, x], min((s - top) / 14., 1.))
    return out, ink


class Pen:
    """부드러운 선과 면. 네 배로 그리는 대신 cv2의 고운 선을 쓴다"""
    def __init__(self, im):
        self.im = im

    def fill(self, pts, color, line=None, wide=1):
        p = (np.array(pts, float) * 16).astype(np.int32)
        cv2.fillPoly(self.im, [p], color, cv2.LINE_AA, 4)
        if line is not None:
            cv2.polylines(self.im, [p], True, line, wide, cv2.LINE_AA, 4)

    def line(self, pts, color, wide=1):
        cv2.polylines(self.im, [(np.array(pts, float) * 16).astype(np.int32)], False, color, wide, cv2.LINE_AA, 4)

    def oval(self, x, y, rx, ry, color, line=None, wide=1):
        a = np.linspace(0, 2 * np.pi, 28)
        self.fill(np.stack([x + rx * np.cos(a), y + ry * np.sin(a)], -1), color, line, wide)


INK = (.20, .125, .075)


def tower(p, x, y, w, h, wall, roof, peak=1.3, flag=None):
    dark = tuple(c * .72 for c in wall)
    p.fill([(x - w / 2, y), (x - w / 2, y - h), (x + w / 2, y - h), (x + w / 2, y)], wall)
    p.fill([(x + w * .08, y), (x + w * .08, y - h), (x + w / 2, y - h), (x + w / 2, y)], dark)
    p.line([(x - w / 2, y), (x - w / 2, y - h), (x + w / 2, y - h), (x + w / 2, y)], INK, 1)
    if roof is not None:
        r = w * .66
        p.fill([(x - r, y - h), (x, y - h - w * peak), (x + r, y - h)], roof)
        p.fill([(x + r * .1, y - h), (x, y - h - w * peak), (x + r, y - h)], tuple(c * .72 for c in roof))
        p.line([(x - r, y - h), (x, y - h - w * peak), (x + r, y - h), (x - r, y - h)], INK, 1)
        if flag is not None:
            t = y - h - w * peak
            p.line([(x, t), (x, t - 17)], INK, 2)
            p.fill([(x, t - 17), (x + 15, t - 13), (x, t - 8)], flag, INK, 1)
    else:
        for k in np.linspace(-.42, .42, 3):
            p.fill([(x + k * w - w * .11, y - h), (x + k * w - w * .11, y - h - 5), (x + k * w + w * .11, y - h - 5), (x + k * w + w * .11, y - h)], wall, INK, 1)
    if h > 26:
        p.line([(x - w * .18, y - h * .62), (x - w * .18, y - h * .62 + 7)], INK, 1)


def wall(p, x0, x1, y, h, c):
    p.fill([(x0, y), (x0, y - h), (x1, y - h), (x1, y)], c, INK, 2)
    for k in np.arange(x0 + 4, x1 - 4, 11):
        p.fill([(k, y - h), (k, y - h - 5), (k + 6, y - h - 5), (k + 6, y - h)], c, INK, 1)


def houses(p, x, y, n, rx, ry, roofs, walls=(.86, .80, .68)):
    spots = sorted([(x + g.normal(0, rx), y + g.normal(0, ry)) for _ in range(n)], key=lambda q: q[1])
    for a, b in spots:
        s = g.uniform(6, 9)
        r = np.array(roofs) * g.uniform(.85, 1.1)
        p.fill([(a - s, b), (a - s, b - s * .8), (a + s, b - s * .8), (a + s, b)], walls, INK, 1)
        p.fill([(a - s * 1.2, b - s * .8), (a - s * .6, b - s * 1.7), (a + s * .7, b - s * 1.7), (a + s * 1.25, b - s * .8)], tuple(r), INK, 1)


def shadow(im, x, y, rx, ry, much=.45):
    k = np.exp(-(((X - x - rx * .25) / rx)**2 + ((Y - y) / ry)**2) * 1.3)[..., None] * much
    im *= 1 - k * (1 - np.array([.42, .34, .30], np.float32))


def places(im, up):
    """나라마다의 큰 도시"""
    p = Pen(im)
    at = lambda n: (LANDS[n][0] * W, LANDS[n][1] * H - up(*LANDS[n]))
    stone, pale = (.74, .69, .60), (.90, .87, .80)
    # 아우렌부르크: 붉은 지붕의 성과 마을
    x, y = at("aurenfeld")
    shadow(im, x, y + 8, 105, 32)
    houses(p, x, y + 14, 22, 46, 12, (.72, .36, .27))
    wall(p, x - 38, x + 38, y - 4, 20, stone)
    for dx, w, h in ((-38, 17, 40), (38, 17, 40), (-15, 20, 62), (14, 22, 80)):
        tower(p, x + dx, y - 4, w, h, stone, (.74, .40, .36), 1.45, (.25, .42, .66) if h > 70 else None)
    houses(p, x + 2, y + 26, 11, 52, 6, (.76, .40, .29))
    # 아벤탈: 저녁 골짜기의 작은 마을
    a, b = x - 98, y + 58
    shadow(im, a, b + 4, 42, 15, .35)
    houses(p, a, b, 8, 18, 5, (.70, .38, .28))
    tower(p, a + 4, b - 4, 10, 26, pale, (.45, .30, .26), 1.6)
    # 카르둔: 산에 박힌 쇠 요새와 굴뚝 연기
    x, y = at("kardun")
    iron = (.46, .46, .49)
    for dx, t in ((-24, 0), (30, 1)):
        for k in range(16):
            f = k / 15
            r = 5 + 17 * f
            sx, sy = x + dx + 26 * f + 7 * np.sin(k * .9 + t * 2), y - 62 - 74 * f
            m = np.exp(-(((X - sx) / r)**2 + ((Y - sy) / (r * .75))**2))[..., None] * .5 * (1 - f)
            im[:] = im * (1 - m) + np.array([.40, .37, .36], np.float32) * m
    shadow(im, x, y + 6, 78, 24)
    wall(p, x - 54, x + 54, y, 26, iron)
    for dx, w, h in ((-54, 22, 42), (54, 22, 42), (-24, 15, 62), (30, 15, 62), (3, 32, 54)):
        tower(p, x + dx, y, w, h, iron, None)
    p.oval(x + 3, y - 4, 9, 13, (.80, .47, .24), INK)
    # 오르덴하임: 흰 대성당과 쌍둥이 첨탑
    x, y = at("ordenheim")
    shadow(im, x, y + 8, 84, 25)
    houses(p, x, y + 12, 12, 44, 7, (.40, .43, .50), pale)
    p.fill([(x - 26, y), (x - 26, y - 36), (x, y - 62), (x + 26, y - 36), (x + 26, y)], pale, INK)
    p.oval(x, y - 33, 9, 9, (.36, .50, .70), INK)
    for dx in (-30, 30):
        tower(p, x + dx, y, 17, 58, pale, (.38, .42, .52), 2.9, (.93, .90, .84))
    p.fill([(x - 7, y), (x - 7, y - 13), (x, y - 20), (x + 7, y - 13), (x + 7, y)], INK)
    # 벨마레: 항구, 등대, 배
    x, y = at("belmare")
    shadow(im, x, y + 8, 88, 24)
    houses(p, x, y + 4, 24, 50, 13, (.82, .55, .30), (.95, .89, .76))
    tower(p, x + 6, y - 6, 22, 40, (.93, .86, .70), (.30, .55, .58), 1.0, (.90, .70, .22))
    p.oval(x + 32, y - 28, 14, 14, (.88, .68, .26), INK)
    tower(p, x + 32, y - 4, 26, 18, (.93, .86, .70), None)
    a, b = x - 78, y + 34
    tower(p, a, b, 12, 48, (.93, .90, .84), (.75, .30, .24), .9)
    # 아즈하란: 둥근 지붕과 반쯤 묻힌 기둥
    x, y = at("azharan")
    sand = (.87, .73, .50)
    shadow(im, x, y + 8, 84, 23, .38)
    wall(p, x - 42, x + 42, y, 18, sand)
    for dx, r in ((-28, 12), (28, 12), (0, 22)):
        p.fill([(x + dx - r, y - 14), (x + dx - r, y - 22 - r * .6), (x + dx + r, y - 22 - r * .6), (x + dx + r, y - 14)], sand, INK)
        a = np.linspace(np.pi, 2 * np.pi, 16)
        dome = [(x + dx + r * 1.08 * np.cos(t), y - 22 - r * .6 + r * 1.15 * np.sin(t)) for t in a]
        dome.insert(8, (x + dx, y - 22 - r * .6 - r * 1.55))
        p.fill(dome, (.28, .54, .58), INK)
    for dx, h in ((-48, 64), (48, 64)):
        tower(p, x + dx, y, 9, h, sand, (.28, .54, .58), 1.6)
    for i, (dx, dy, t) in enumerate(((74, 26, .25), (88, 34, -.2), (104, 25, .12), (60, 40, -.35))):
        a, b = x + dx, y + dy
        p.fill([(a - 4, b), (a - 4 + 26 * t, b - 26), (a + 4 + 26 * t, b - 26), (a + 4, b)], (.80, .68, .48), INK)
    # 실바렌: 큰 나무
    x, y = at("silvaren")
    shadow(im, x, y + 6, 74, 22)
    p.fill([(x - 15, y + 4), (x - 7, y - 26), (x - 9, y - 58), (x + 9, y - 58), (x + 7, y - 26), (x + 17, y + 4)], (.36, .25, .16), INK)
    for dx, dy, r in ((-34, -58, 26), (34, -60, 26), (0, -52, 26), (-18, -82, 28), (20, -84, 28), (0, -104, 24)):
        p.oval(x + dx, y + dy, r, r * .80, (.16, .27, .15), INK)
        p.oval(x + dx - r * .18, y + dy - r * .18, r * .72, r * .52, (.25, .39, .19))
        p.oval(x + dx - r * .30, y + dy - r * .30, r * .36, r * .24, (.37, .52, .25))
    for dx, dy in ((-20, -44), (14, -40), (30, -52), (-4, -70)):
        p.oval(x + dx, y + dy, 3.2, 3.2, (1., .83, .42))
    # 우르가쉬: 엄니 문과 가죽 지붕
    x, y = at("urgash")
    shadow(im, x, y + 8, 88, 25)
    for a, b, s in sorted(((x + dx, y + dy, s) for dx, dy, s in ((-52, 0, 17), (-30, -12, 15), (34, -10, 16), (56, 2, 18), (-66, 18, 14), (70, 20, 14), (0, -18, 20))), key=lambda q: q[1]):
        p.fill([(a - s, b), (a - s * .25, b - s * 1.7), (a + s * .25, b - s * 1.7), (a + s, b)], (.50, .33, .22), INK)
        p.fill([(a + s * .15, b), (a + s * .05, b - s * 1.7), (a + s * .25, b - s * 1.7), (a + s, b)], (.36, .23, .16))
        for k in (-.35, 0, .35):
            p.line([(a, b - s * 1.6), (a + k * s * .8, b - s * 2.1)], INK, 2)
    for m in (-1, 1):
        t = np.linspace(0, 1, 16)
        c = np.stack([x + m * (30 - 27 * t**1.8), y + 16 - 78 * np.sin(t * np.pi / 2)], -1)
        r = 8.5 * (1 - t) + .6
        p.fill(np.concatenate([c - np.stack([r, 0 * r], -1), (c + np.stack([r, 0 * r], -1))[::-1]]), (.88, .83, .70), INK)
    p.oval(x, y + 8, 6, 9, (.80, .47, .24), INK)
    # 카엘룸: 호수 위의 하얀 도시, 비어 있는 높은 탑
    x, y = at("caelum")
    white = (.95, .945, .925)
    glow = np.exp(-(((X - x) / 120)**2 + ((Y - y + 45) / 92)**2))[..., None]
    im[:] = im + glow * .22 * (1 - im)
    wall(p, x - 46, x + 46, y, 15, white)
    for dx, w, h in ((-46, 14, 30), (46, 14, 30), (-27, 15, 50), (27, 15, 50), (-12, 14, 70), (13, 14, 66)):
        tower(p, x + dx, y, w, h, white, (.62, .68, .74), 1.7)
    tower(p, x, y - 4, 19, 104, white, None)
    p.fill([(x - 11, y - 108), (x - 11, y - 122), (x - 5, y - 116), (x, y - 126), (x + 5, y - 114), (x + 11, y - 119), (x + 11, y - 108)], white, INK)


def main():
    d = land()
    # 카엘룸의 호수
    cx, cy = LANDS["caelum"]
    lake = np.hypot((U - cx) * A, (V - cy - .008) * 1.45) + noise(110, 5) * .055
    isle = np.hypot((U - cx) * A, (V - cy) * 1.7) + noise(50, 4) * .022
    river = np.zeros((H, W), np.float32)
    for r in RIVERS:
        c = curve(r)
        c[:, 0] += 5 * np.sin(np.arange(len(c)) * .11) + 3 * np.sin(np.arange(len(c)) * .27)
        for i in range(len(c) - 1):
            cv2.line(river, tuple((c[i] * 16).astype(int)), tuple((c[i + 1] * 16).astype(int)), 1., int(3 + 7 * i / len(c)), cv2.LINE_AA, 4)
    h = heights(d)
    water = np.maximum(river, np.clip((.115 - lake) * 90, 0, 1) * np.clip((isle - .058) * 90, 0, 1))
    away = cv2.distanceTransform((water < .5).astype(np.uint8), cv2.DIST_L2, 5)
    h *= step(0, 60, away) * .93 + .07
    for n in LANDS:                                       # 도시가 앉을 자리를 고른다
        q = np.hypot((U - LANDS[n][0]) * A, V - LANDS[n][1])
        k = step(.03, .10, q)
        h = h * k + (blur(h, 60) * .8) * (1 - k)
    h = h.astype(np.float32)

    # 물감: 땅의 빛깔
    paper = np.array([.90, .82, .66], np.float32)
    grain = noise(9, 4)
    wash = noise(170, 5)
    c = np.ones((H, W, 3), np.float32) * np.array([.70, .67, .42], np.float32)
    mix = lambda c, color, k: c * (1 - k[..., None]) + np.array(color, np.float32) * k[..., None]
    c = mix(c, (.80, .72, .44), near("aurenfeld", .13, .17) * .85)                      # 익은 밀밭
    c = mix(c, (.36, .44, .27), np.clip(near("silvaren", .12, .22) * 1.4, 0, 1))
    c = mix(c, (.87, .74, .49), np.clip(near("azharan", .15, .19) * 1.5, 0, 1))
    c = mix(c, (.50, .37, .30), np.clip(near("urgash", .12, .20) * 1.35, 0, 1))
    c = mix(c, (.66, .69, .58), near("ordenheim", .12, .14) * .8)
    c = mix(c, (.74, .73, .55), near("belmare", .10, .12) * .7)
    c *= 1 + wash[..., None] * .16
    rock = step(.09, .30, h)
    c = mix(c, (.60, .53, .45), rock * .85)
    c = mix(c, (.42, .34, .32), rock * np.clip(near("urgash", .15, .26) * 1.6, 0, 1))
    snow = step(.34, .52, h + noise(26, 4) * .10) * step(.50, .30, V) + near("kardun", .20, .16) * .55 * step(.40, .20, V)
    c = mix(c, (.945, .95, .96), np.clip(snow, 0, 1) * step(.60, .85, 1 - np.clip(near("urgash", .15, .26), 0, 1)))
    # 밭: 조각보처럼 나뉜 빛깔
    fx, fy = X + noise(60, 2) * 18, Y + noise(60, 2) * 18
    ang = .45
    cell = np.floor((fx * np.cos(ang) + fy * np.sin(ang)) / 36) * 131 + np.floor((-fx * np.sin(ang) + fy * np.cos(ang)) / 24) * 71
    tone = np.modf(np.abs(np.sin(cell) * 43758.5453))[0]
    furrow = .5 + .5 * np.sin((fx * np.cos(ang + tone * 3) + fy * np.sin(ang + tone * 3)) * .9)
    farm = np.clip(near("aurenfeld", .095, .125) * 1.7 - .35 + noise(80, 3) * .5, 0, 1) * (1 - rock)
    crops = np.array([(.86, .74, .40), (.62, .64, .33), (.78, .63, .36), (.70, .70, .42)], np.float32)[(tone * 3.99).astype(int)]
    c = c * (1 - farm[..., None] * .75) + crops * (.90 + .13 * furrow[..., None]) * farm[..., None] * .75

    # 비스듬한 빛과 깊은 데의 그늘
    k = 210.
    gy, gx = np.gradient(blur(h, 1.1) * k)
    n = np.dstack([-gx, -gy, np.ones_like(h) * .85])
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    lit = n @ (np.array([-.66, -.30, .69], np.float32))
    low = blur(h, 22) - h
    shade = np.clip(.42 + .92 * np.clip(lit, 0, 1) - np.clip(low, 0, 1) * 1.1, .24, 1.28)
    warm = np.dstack([shade**.92, shade, shade**1.13 * .985])
    c = c * warm
    # 산등성이를 따라 내리긋는 펜 자국
    hatch = np.clip(np.sin((X + noise(30, 2) * 26 + gy * 1.2) * 1.15) * .5 + .3, 0, 1) * step(.60, .25, lit) * step(.10, .24, h)
    c *= 1 - .34 * hatch[..., None]
    # 강과 호수, 물가
    blue = np.array([.36, .50, .54], np.float32)
    c = c * (1 - water[..., None]) + blue * (1 + .10 * grain[..., None]) * water[..., None]
    bank = np.clip(1 - np.abs(water - .5) * 2.4, 0, 1)
    c *= 1 - .45 * bank[..., None]
    # 길: 점선
    for r in ROADS:
        q = curve(r, 700)
        q += np.stack([7 * np.sin(np.arange(len(q)) * .031), 5 * np.sin(np.arange(len(q)) * .047)], -1) * np.sin(np.linspace(0, np.pi, len(q)))[:, None]
        far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(q, axis=0).T))])
        for a in np.arange(0, far[-1], 17):
            s = [np.array([np.interp(t, far, q[:, 0]), np.interp(t, far, q[:, 1])]) for t in (a, min(a + 9, far[-1]))]
            cv2.line(c, tuple((s[0] * 16).astype(int)), tuple((s[1] * 16).astype(int)), (.42, .22, .13), 3, cv2.LINE_AA, 4)

    # 바다: 물가에서 멀어질수록 깊어지는 물빛과 물결 선
    sea = d < 0
    out = cv2.distanceTransform(sea.astype(np.uint8), cv2.DIST_L2, 5)
    deep = step(0, 260, out)
    s = np.array([.60, .68, .63], np.float32) * (1 - deep[..., None]) + np.array([.37, .49, .51], np.float32) * deep[..., None]
    s = s * (1 + .10 * wash[..., None] + .05 * grain[..., None])
    for i, r in enumerate((9, 21, 36, 55)):               # 물가를 따라 도는 가는 선
        s *= 1 - (.34 - .07 * i) * np.clip(1.5 - np.abs(out + noise(24, 2) * 2 - r), 0, 1)[..., None]
    wave = np.clip(np.sin(Y * .34 + noise(110, 3) * 5) * 8 - 7.0, 0, 1) * step(.15, .5, noise(60, 3)) * deep
    s *= 1 - .22 * wave[..., None]
    c = np.where(sea[..., None], s, c)
    shore = np.clip(1.9 - np.abs(cv2.distanceTransform((~sea).astype(np.uint8), cv2.DIST_L2, 5) + out), 0, 1)
    c = c * (1 - shore[..., None] * .85) + np.array(INK, np.float32) * shore[..., None] * .85
    h[sea] = 0
    c, ink = tilt(c.astype(np.float32), h, k)
    ink = blur(ink, .8)
    c = c * (1 - np.clip(ink, 0, 1)[..., None] * .75) + np.array(INK, np.float32) * np.clip(ink, 0, 1)[..., None] * .75

    # 나무: 뒤에서 앞으로
    up = lambda u, v: float(h[int(np.clip(v, 0, .999) * H), int(np.clip(u, 0, .999) * W)] * k)
    p = Pen(c := np.ascontiguousarray(c.astype(np.float32)))
    dens = np.clip(near("silvaren", .105, .20) * 1.7, 0, 1) + .20 * step(.12, .5, noise(120, 4)) * step(.9, .5, near("azharan", .17, .21) * 2) * (1 - farm)
    dens *= (h < .16) * (d > .06) * (away > 13) * (1 - np.clip(near("urgash", .12, .20) * 1.5, 0, 1))
    for n_ in LANDS:
        q = np.hypot((U - LANDS[n_][0]) * A, (V - LANDS[n_][1]) * 1.4)
        dens *= q > (.060 if n_ == "silvaren" else .082)
    dens *= np.hypot((U - .3687) * A, (V - .6429) * 1.6) > .045       # 아벤탈
    spots = g.uniform(0, 1, (15000, 2))
    keep = [q for q in spots if g.uniform() < dens[int(q[1] * H), int(q[0] * W)]]
    for u, v in sorted(keep, key=lambda q: q[1]):
        x, y = u * W, v * H - up(u, v)
        s = g.uniform(6.5, 11)
        t = g.uniform(.8, 1.15)
        pine = v < .36 or g.uniform() < .35
        if pine:
            p.fill([(x - s * .62, y), (x, y - s * 2.3), (x + s * .62, y)], (.17 * t, .26 * t, .17 * t), INK, 1)
            p.fill([(x - s * .50, y - 1), (x, y - s * 2.2), (x - s * .02, y - 1)], (.31 * t, .41 * t, .24 * t))
        else:
            p.oval(x, y - s * .85, s, s * .85, (.22 * t, .30 * t, .15 * t), INK, 1)
            p.oval(x - s * .25, y - s * 1.08, s * .62, s * .48, (.40 * t, .49 * t, .23 * t))
    bare = c.copy()
    places(c, up)
    # 성과 마을도 같은 물감으로: 빛깔을 누그러뜨리고 종이 결이 비치게 한다
    on = np.clip(np.abs(c - bare).max(-1) * 12, 0, 1)[..., None]
    soft = c * .60 + c.mean(-1, keepdims=True) * np.array([1.08, .97, .80], np.float32) * .40
    soft = soft * (1 + .10 * grain[..., None] + .12 * wash[..., None] + .07 * noise(5, 2)[..., None])
    c[:] = c * (1 - on) + (soft * .86 + bare * .14) * on
    # 벨마레의 배
    for x, y, m in ((.165, .885, 1.0), (.115, .815, .75), (.215, .945, .7), (.345, .955, .8)):
        a, b, s = x * W, y * H, 17 * m
        p.fill([(a - s, b - 4), (a - s * .7, b + s * .32), (a + s * .7, b + s * .32), (a + s * 1.1, b - 6)], (.42, .27, .17), INK)
        p.line([(a, b - 3), (a, b - s * 1.9)], INK, 2)
        p.fill([(a - 2, b - s * 1.8), (a - s * .95, b - s * .5), (a - 2, b - s * .4)], (.94, .89, .78), INK)
        p.fill([(a + 2, b - s * 1.8), (a + s * .95, b - s * .55), (a + 2, b - s * .4)], (.90, .83, .70), INK)
    # 나침반
    x, y, r = .925 * W, .165 * H, 66
    for q in range(16):
        a = q * np.pi / 8
        long = r * (1 if q % 4 == 0 else .68 if q % 2 == 0 else .42)
        t = np.array([np.sin(a), -np.cos(a)])
        m = np.array([-t[1], t[0]]) * (r * .13 if q % 2 == 0 else r * .06)
        o = np.array([x, y])
        p.fill([o, o + t * r * .16 + m, o + t * long], (.93, .86, .70), INK, 1)
        p.fill([o, o + t * r * .16 - m, o + t * long], (.45, .16, .11) if q == 0 else (.24, .16, .11), INK, 1)
    for q in (.46, .50):
        a = np.linspace(0, 2 * np.pi, 60)
        p.line(np.stack([x + r * q * np.cos(a), y + r * q * np.sin(a)], -1), INK, 2)

    # 종이와 세월: 물감이 스민 종이 결, 접힌 자국, 바랜 가장자리
    c = np.clip(c, 0, 1)
    c = c * (.86 + .14 * paper / paper.max()) * (1 + .045 * grain[..., None] + .02 * noise(3, 2)[..., None])
    edge = np.minimum(np.minimum(X, W - X), np.minimum(Y, H - Y))
    fade = step(74, 8, edge + noise(80, 4) * 46)
    old = paper * (1 + .05 * grain[..., None]) * (1 - .10 * np.clip(noise(120, 4), 0, 1)[..., None])
    c = c * (1 - fade[..., None]) + old * fade[..., None]
    fold = np.clip(1 - np.abs(X - W / 2) / 34, 0, 1)**2
    c *= 1 - .34 * fold[..., None]
    c *= (1 - .16 * step(300, 0, edge))[..., None]
    im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).resize((1779, 1014), Image.LANCZOS)
    im.save(OUT, quality=90, method=5)
    im.save("/tmp/continent.jpg", quality=90)


main()
