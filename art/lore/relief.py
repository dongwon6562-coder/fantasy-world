"""사람과 고블린과 트롤이 함께 살던 옛 나라의 돋을새김 세 폭. figures.py가 세운 몸의 깊이를 눌러 돌에 새긴다.

python relief.py look            gv로 돌린다. /tmp/relief.jpg에 비스듬한 빛으로 비춘 그림
python relief.py make            game/ruin/textures/relief.webp: 세 폭을 위에서 아래로. 법선 XY, 높이, 가림
"""
import os
import sys
from multiprocessing import Pool

import numba as nb
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "../../game/ruin")
SRC = os.environ.get("OUT_DIR", "/root/build") + "/relief"
WIDE, HIGH, DEEP = 2.7, 1.8, .085          # 한 폭의 크기와 가장 도드라진 높이(m)
W, H = 1536, 1024
PX = W / WIDE
FAR = -1e9


@nb.njit(cache=True)
def raster(t, w, h):
    z = np.full((h, w), FAR, np.float32)
    for i in range(len(t)):
        x0, y0, z0 = t[i, 0]
        x1, y1, z1 = t[i, 1]
        x2, y2, z2 = t[i, 2]
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            continue
        for y in range(max(int(np.ceil(min(y0, y1, y2))), 0), min(int(max(y0, y1, y2)), h - 1) + 1):
            for x in range(max(int(np.ceil(min(x0, x1, x2))), 0), min(int(max(x0, x1, x2)), w - 1) + 1):
                a = ((x1 - x) * (y2 - y) - (x2 - x) * (y1 - y)) / area
                b = ((x2 - x) * (y0 - y) - (x0 - x) * (y2 - y)) / area
                c = 1 - a - b
                if a >= -1e-4 and b >= -1e-4 and c >= -1e-4:
                    d = a * z0 + b * z1 + c * z2
                    if d > z[y, x]:
                        z[y, x] = d
    return z


def soft(d, on, s):
    """on 안에서만 뭉갠다"""
    return gaussian_filter(np.where(on, d, 0), s) / np.maximum(gaussian_filter(on.astype(np.float32), s), 1e-4)


def press(z, base, amp, reach, crisp=1.0):
    """깊이를 얕게 누른다. 큰 모양은 줄이고 옷 주름과 얼굴은 남긴다"""
    on = z > FAR / 2
    if not on.any():
        return z
    lo, hi = np.percentile(z[on], (3, 99.5))
    d = np.where(on, (z - lo) / max(hi - lo, 1e-3), 0)
    big = soft(d, on, 26)
    mid = soft(d, on, 7) - big
    fine = d - soft(d, on, 7)
    scale = (hi - lo) / reach
    h = base + amp * np.clip(big, -.1, 1.1) + crisp * scale * (np.clip(mid, -.25, .25) * 1.15 + np.clip(fine, -.12, .12) * 2.3)
    edge = np.clip(distance_transform_edt(on) / 9, 0, 1)            # 가장자리는 둥글게 깎아 내린다
    return np.where(on, h - .16 * (1 - np.sqrt(1 - (1 - edge)**2)), FAR)


class Panel:
    def __init__(self, seed):
        self.g = np.random.default_rng(seed)
        self.h = np.zeros((H, W), np.float32)
        self.faces = []

    def put(self, z):
        self.h = np.where(z > FAR / 2, np.maximum(z, self.h - .02), self.h)

    def figure(self, name, x, y, size, base, amp=.42, yaw=0.0, crisp=1.0, flip=False):
        t = np.load(f"{SRC}/{name}.npy").astype(np.float64)
        a = np.radians(yaw)
        if flip:
            t = t * (-1, 1, 1)
        t = np.stack([t[..., 0] * np.cos(a) + t[..., 2] * np.sin(a), t[..., 1], -t[..., 0] * np.sin(a) + t[..., 2] * np.cos(a)], -1) * size
        p = np.stack([(t[..., 0] + x) * PX, H - (t[..., 1] + y) * PX, t[..., 2]], -1)
        self.put(press(raster(p, W, H), base, amp, .75 * size, crisp))

    def block(self, x, y, w, h, base, amp=.10, tilt=0.0, r=.012):
        """모서리가 닳은 돌 하나. x, y는 가운데(m)"""
        yy, xx = np.mgrid[0:H, 0:W]
        u, v = xx / PX - x, (H - yy) / PX - y
        c, s = np.cos(np.radians(tilt)), np.sin(np.radians(tilt))
        u, v = u * c + v * s, -u * s + v * c
        inside = np.minimum(w / 2 - np.abs(u), h / 2 - np.abs(v))
        worn = gaussian_filter(self.g.normal(0, 1, (H, W)), 14)
        inside += worn / worn.std() * .0025
        k = np.clip(inside / r, 0, 1)
        self.put(np.where(inside > 0, base + amp * np.sqrt(1 - (1 - k)**2), FAR).astype(np.float32))

    def disc(self, x, y, r, base, amp, squash=1.0):
        yy, xx = np.mgrid[0:H, 0:W]
        q = np.hypot(xx / PX - x, ((H - yy) / PX - y) / squash) / r
        self.put(np.where(q < 1, base + amp * np.sqrt(np.clip(1 - q * q, 0, 1)), FAR).astype(np.float32))

    def frame(self):
        yy, xx = np.mgrid[0:H, 0:W] / PX
        d = np.minimum(np.minimum(xx, WIDE - xx), np.minimum(yy, HIGH - yy))
        rim = np.clip((.075 - d) / .010, 0, 1)
        # 테를 따라 이어지는 물결. 유적의 새긴 돌과 같은 손이다
        along = np.where(np.minimum(xx, WIDE - xx) < np.minimum(yy, HIGH - yy), yy, xx)
        wave = np.abs(d - .040 - .013 * np.sin(along * 2 * np.pi / .15))
        cut = np.clip(1 - wave / .0045, 0, 1)
        self.h = np.where(d < .085, np.maximum(rim * .95 - cut * .22, np.where(d < .075, 0, self.h * 0)), self.h)

    def wear(self, much=1.0):
        """오랜 세월: 도드라진 곳이 닳고, 이가 나가고, 금이 간다"""
        g = self.g
        n = lambda s: (lambda q: q / q.std())(gaussian_filter(g.normal(0, 1, (H, W)), s))
        h = gaussian_filter(self.h, 1.3)
        rub = np.clip(.45 + .5 * n(60), 0, 1)
        h = h * (1 - rub * .5) + gaussian_filter(h, 3.2) * rub * .5
        chips = np.clip(n(9) * .8 + n(30) * .7 - 1.9 + (h - gaussian_filter(h, 20)) * 1.6, 0, .5) * much
        h = h - gaussian_filter(chips, 2.5) * .40
        # 바탕에는 정으로 비껴 다듬은 결이 남고, 몸은 매끈하게 갈았다
        yy, xx = np.mgrid[0:H, 0:W]
        chisel = np.abs(np.mod((xx * .5 + yy + 26 * n(40)) / 13, 1) - .5) * (.6 + .4 * n(24))
        h = np.where((self.h < .03), h + .030 * chisel + .010 * n(3) + .020 * n(22), h + .0035 * n(1.5) + .007 * n(9))
        im = Image.new("L", (W, H))
        d = ImageDraw.Draw(im)
        for _ in range(3):
            x, y = g.uniform(0, W), g.choice([0, H])
            a = np.arctan2(H / 2 - y, W / 2 - x) + g.normal(0, .4)
            for _ in range(int(g.uniform(30, 95))):
                a += g.normal(0, .30)
                q = (x + np.cos(a) * 12, y + np.sin(a) * 12)
                d.line([(x, y), q], fill=255, width=int(g.integers(2, 5)))
                x, y = q
        self.h = (h - gaussian_filter(np.asarray(im) / 255., 1.2) * .16).astype(np.float32)


def build():
    """함께 쌓다"""
    p = Panel(1)
    for r in range(3):                                    # 뒤에 쌓다 만 벽
        for i in range(8):
            x = .06 + i * .37 + (r % 2) * .18
            if r < 2 or 3 < i < 7:
                p.block(x, .20 + r * .19, .355, .18, .10, .07)
    p.figure("troll_carrier", 2.10, .10, .60, .22, .40, -18)
    p.block(2.02, 1.63, .74, .22, .50, .22, 5, .03)
    p.figure("pointer", .42, .10, .80, .30, .36, 12)
    p.block(1.30, 1.40, .46, .22, .40, .26, 0, .03)
    p.figure("lifter", .86, .10, .82, .42, .42, 58)
    p.figure("goblin_lifter", 1.68, .10, .84, .46, .42, -58)
    p.figure("carver", 1.26, .06, .74, .56, .40, 24)
    return p


def feast():
    """한 상에서 먹다"""
    p = Panel(2)
    for x in (.33, 1.35, 2.37):                           # 뒤의 홍예 셋
        for a in np.radians(np.linspace(4, 176, 9)):
            p.block(x + .43 * np.cos(a), 1.12 + .43 * np.sin(a), .13, .125, .06, .06, np.degrees(a) + 90)
    p.figure("toast_troll", 2.10, .16, .58, .20, .42, -24)
    p.figure("toast_woman", 1.62, .30, .76, .28, .40, 6)
    p.figure("toast_goblin2", .30, .40, .84, .30, .40, 10)
    p.figure("toast_old", .62, .30, .74, .26, .38, 6)
    p.figure("toast_man", 1.02, .30, .80, .42, .42, 14)
    p.figure("toast_goblin", 1.62, .40, .86, .46, .42, -10)
    p.block(1.35, .66, 2.36, .10, .74, .16, 0, .012)      # 상
    p.block(1.35, .57, 2.24, .05, .60, .10)
    for x in (.34, 1.35, 2.36):
        p.block(x, .33, .15, .46, .52, .14)
    for x, r, q in ((.55, .10, .55), (1.18, .13, .50), (1.90, .11, .55), (2.22, .07, .9)):      # 빵과 과일
        p.disc(x, .715 + r * q * .5, r, .70, .28, q)
    p.block(1.55, .77, .15, .11, .72, .20, 0, .02)
    return p


def erased():
    """손을 잡고 선 사람들. 누군가 얼굴을 쪼아 냈다"""
    p = Panel(3)
    line = (("hold_elder", .38, .84, 0), ("hold_goblin", .90, .88, 0), ("hold_man", 1.40, .86, 0), ("hold_goblin2", 1.86, .88, 0), ("hold_troll", 2.31, .60, 0))
    for i, (who, x, size, yaw) in enumerate(line):
        p.figure(who, x, .10, size, (.34, .46, .34, .46, .16)[i], .42, yaw)
    p.frame()
    p.wear()
    g = p.g
    heads = [(.38, 1.385, .13), (.90, 1.215, .16), (1.40, 1.43, .13), (1.86, 1.205, .15), (2.31, 1.40, .19)]
    yy, xx = np.mgrid[0:H, 0:W]
    for x, y, r in heads:                                 # 정으로 비껴 친 자국들
        for _ in range(int(58 * (r / .13)**1.4)):
            q = np.sqrt(g.uniform(0, 1)) * r
            a = g.uniform(0, 2 * np.pi)
            cx, cy = (x + q * np.cos(a) * .85) * PX, H - (y + q * np.sin(a) * 1.05) * PX
            t = np.radians(g.normal(38, 14))
            u = (xx - cx) * np.cos(t) + (yy - cy) * np.sin(t)
            v = -(xx - cx) * np.sin(t) + (yy - cy) * np.cos(t)
            long, thin = g.uniform(16, 34), g.uniform(5, 9)
            near = np.clip(1 - (u / long)**2 - (v / thin)**2, 0, 1)
            floor = .30 + .10 * u / long + g.normal(0, .03)
            p.h = np.where(near > 0, np.minimum(p.h, p.h * (1 - np.sqrt(near)) + floor * np.sqrt(near)), p.h)
    return p


def shade(h, light=(-.75, .55, .42)):
    """비스듬한 빛으로 비춘 돌"""
    z = h * DEEP * PX
    gy, gx = np.gradient(z)
    n = np.dstack([-gx, gy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    l = np.array(light) / np.linalg.norm(light)
    d = np.clip(n @ l, 0, 1)
    ao = np.clip(1 - (gaussian_filter(z, 14) - z) * .035, .3, 1.1)
    return np.clip((d * .95 + .10) * ao, 0, 1)


def carve(k):
    p = (build, feast, erased)[k]()
    if k < 2:
        p.frame()
        p.wear()
    return np.clip(p.h, -.12, 1.25)


def panels():
    with Pool(3) as pool:
        return pool.map(carve, range(3))


if __name__ == "__main__":
    if sys.argv[1] == "look":
        os.makedirs(SRC, exist_ok=True)
        hs = panels()
        np.save(f"{SRC}/heights.npy", np.stack(hs))
        im = np.concatenate([shade(h) for h in hs]) ** (1 / 1.6)
        Image.fromarray((im[..., None] * (235, 222, 200)).astype(np.uint8)).resize((1100, 2200)).save("/tmp/relief.jpg")
    else:
        out = []
        for h in panels():
            z = h * DEEP * PX
            gy, gx = np.gradient(z)
            n = np.dstack([-gx, gy, np.ones_like(h)])
            n /= np.linalg.norm(n, axis=-1, keepdims=True)
            ao = np.clip(1 - (gaussian_filter(z, 14) - z) * .035 - (gaussian_filter(z, 4) - z) * .05, .15, 1)
            out.append(np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, np.clip((h + .12) / 1.37, 0, 1), ao]))
        path = f"{GAME}/textures/relief.webp"
        Image.fromarray((np.concatenate(out) * 255).clip(0, 255).astype(np.uint8)).save(path, quality=93, method=4, exact=True)
        if not os.path.exists(path + ".import"):        # 새긴 돌과 같은 방식으로 들인다
            was = open(f"{GAME}/textures/carving.webp.import").read()
            open(path + ".import", "w").write("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n" + was[was.index("[params]"):])
