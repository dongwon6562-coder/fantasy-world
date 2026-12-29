"""산에 사람과 짐승이 남긴 것.

/root/bv/bin/python art/mountain/things.py   -> game/mountain/models/things.glb
마디 이름은 <조각>__<재질>, 원점은 땅이고 y가 위다. 짜 맞추는 방법은 통나무집(art/house/house.py)과 같다.
조각: cairn 돌무더기, pole 꼭대기의 장대와 천, hut 목동의 산막, bridge 흔들다리(z를 따라 0에서 SPAN까지), nest 비룡의 둥지, egg 알, bones 먹고 남은 뼈, sign 길 어귀의 팻말
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "../house"), os.path.join(HERE, "../forest")]
import glb                              # noqa: E402
import house as H                       # noqa: E402

H.S.clear()
put, log, beam, turn, cloth, stone = H.put, H.log, H.beam, H.turn, H.cloth, H.stone
SPAN, SAG = 17.9, .85


def stick(piece, a, b, r, seed, surface="bark", tone=None, sides=6, crook=.6):
    body, _ = log(a, b, r, seed, sides=sides, step=.45, ends=False, size=.5)
    v, t, uv, n, s = body
    k = np.sin(v[:, 1] * 3 + v[:, 0] * 4 + seed) * r * crook
    put(piece, surface, (v + np.c_[k, .5 * k, k * .7], t, uv, n, s), tone=tone)


def block(size, seed, sub=2):
    """켜로 쪼개진 납작하고 모난 돌"""
    v, t, uv, n, s = stone((2, 2, 2), seed, sub=sub)
    g = np.random.default_rng(seed + 1)
    v = np.sign(v) * np.abs(v / np.abs(v).max(0)) ** .42
    v = v * (1 + .10 * np.sin(v[:, [1, 2, 0]] * 2.3 + g.uniform(0, 6, 3)))
    v[:, 1] += .16 * v[:, 0] * g.normal() + .12 * v[:, 2] * g.normal()
    v = v / np.abs(v).max(0) * np.array(size) / 2
    f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    n = np.zeros_like(v)
    for i in range(3):
        np.add.at(n, t[:, i], f)
    n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9
    side = np.abs(n).argmax(1)
    uv = np.stack([np.where(side == 0, v[:, 2], v[:, 0]), np.where(side == 1, v[:, 2], v[:, 1])], -1) / .8 + g.random(2) * 5
    return v, H.fix(v, t, n), uv, n, np.clip(.62 + .38 * n[:, 1], .35, 1)


def rope(piece, P, r, tone=.6, sides=5):
    for i in range(len(P) - 1):
        put(piece, "sack", log(P[i], P[i + 1], r, 5, sides=sides, ends=False)[0], tone=tone)


def pile(piece, height, wide, seed):
    """납작한 돌을 돌려 가며 쌓은 돌탑"""
    g = np.random.default_rng(seed)
    y, i = -.12, 0
    while y < height:
        k = 1 - y / height * .86
        r = wide * k
        n = max(1, round(r * 6.283 / .42)) if r > .16 else 1
        thick = g.uniform(.13, .19) * (.6 + .4 * k)
        for j in range(n):
            a = (j + .5 * (i % 2)) / n * 6.283 + g.normal(0, .10)
            w = g.uniform(.36, .50) * (.55 + .45 * k)
            d = r - w * .34 if n > 1 else 0
            put(piece, "rock", turn(block((w * 1.15, thick * 1.12, w), seed * 91 + i * 17 + j), a + g.normal(0, .3), (np.cos(a) * d, y + thick / 2, np.sin(a) * d)), tone=g.uniform(.55, 1))
        if n > 1:
            put(piece, "rock", turn(block((r * 1.6, thick * 1.1, r * 1.6), seed * 7 + i), i * .8, (0, y + thick / 2, 0)), tone=.5)
        y += thick * .86
        i += 1


def hut():
    """돌담을 두르고 판자 지붕에 돌을 눌러 놓은 산막. 문은 +z 쪽으로 트여 있다"""
    g = np.random.default_rng(6)
    X, Z, T, W = 2.05, 1.60, .44, 1.75
    for y0, a, b in [(-.35, (-X, Z), (-.52, Z)), (-.35, (.52, Z), (X, Z)), (-.35, (X, Z), (X, -Z)), (-.35, (X, -Z), (-X, -Z)), (-.35, (-X, -Z), (-X, Z))]:
        a, b = np.array(a), np.array(b)
        length = np.linalg.norm(b - a)
        way = (b - a) / length
        out = np.array([way[1], -way[0]]) * (1 if np.dot([way[1], -way[0]], (a + b) / 2) > 0 else -1)
        m = (a + b) / 2
        put("hut", "rock", beam((a[0], (y0 + W) / 2, a[1]), (b[0], (y0 + W) / 2, b[1]), T * .62, W - y0, 3, wear=0, size=.8), tone=.32)
        y, row = y0, 0
        while y < W - .02:
            thick = g.uniform(.15, .22)
            for side in (-1, 1):
                d = -.08 - .12 * (row % 2)
                while d < length + .04:
                    w = g.uniform(.26, .52)
                    p = a + way * min(d + w / 2, length) + out * side * T * .30
                    put("hut", "rock", turn(block((w * 1.03, thick * 1.06, T * .62), int(g.integers(9999)), sub=1 if side < 0 else 2), np.arctan2(-way[1], way[0]) + g.normal(0, .07), (p[0], y + thick / 2 + g.normal(0, .008), p[1])), tone=g.uniform(.55, 1))
                    d += w * .94
            y += thick * .92
            row += 1
    # 문틀과 지붕
    for s in (-1, 1):
        stick("hut", (s * .50, -.2, Z), (s * .49, W + .02, Z), .075, 20 + s, "log", .8, 9, .2)
    put("hut", "log", log((-.95, W + .02, Z), (.95, W + .02, Z), .10, 23, sides=9)[0], tone=.8)
    rise = .92
    for s in (-1, 1):          # 박공은 널로 막았다
        for i in range(12):
            z = -Z + (i + .5) * 2 * Z / 12
            h = rise * (1 - abs(z) / (Z + .42))
            put("hut", "plank", beam((s * (X - .02), W - .06, z), (s * (X - .02), W + h - .03, z), .26, .03, 40 + i, up=(1., 0, 0)), tone=g.uniform(.5, .85))
    for x in (-X - .1, -1.0, 0, 1.0, X + .1):
        for s in (-1, 1):
            put("hut", "log", log((x, W + rise - .06, 0), (x, W - .16, s * (Z + .42)), .060, 60 + int(x * 7) + s, sides=8)[0], tone=.7)
    put("hut", "log", log((-X - .4, W + rise - .06, 0), (X + .4, W + rise - .06, 0), .075, 70, sides=9)[0], tone=.7)
    for s in (-1, 1):
        for q in range(5):
            f0, f1 = q / 5 - .03, (q + 1) / 5 + .05
            n = 15
            for i in range(n):
                x = -X - .42 + (i + .5) * (2 * X + .84) / n + g.normal(0, .012)
                p = lambda f, u: np.array([x, W + rise + .045 - f * (rise + .13) + u, s * f * (Z + .50)])
                put("hut", "shingle", beam(p(f0, .012), p(f1, .055 + g.uniform(0, .012)), (2 * X + .84) / n - .012, .022, int(g.integers(9999)), up=(0, 1., 0)), tone=g.uniform(.5, 1))
        for i in range(9):      # 바람에 날아가지 않게 눌러 둔 돌
            x, f = -X + .1 + i * 2 * X / 8.6 + g.normal(0, .08), g.uniform(.25, .92) if i % 2 else .86
            put("hut", "rock", turn(stone((g.uniform(.20, .32), .13, .22), 700 + i + s, sub=2), g.uniform(0, 3), (x, W + rise + .13 - f * (rise + .13), s * f * (Z + .5))), tone=g.uniform(.5, .9))
    # 안: 짚자리, 걸상, 장작, 화덕
    v, t, uv, n, s = H.pillowy(1.9, .85, .22, 3, 14, 12, .5, .02)
    put("hut", "straw", (v + [-.85, .04, -.95], t, uv, n, s * .8), tone=.8)
    x, z = np.meshgrid(np.linspace(-1.75, -.2, 22), np.linspace(-1.32, -.55, 14), indexing="ij")
    put("hut", "wool", cloth(np.stack([x + .02 * np.sin(z * 9), .335 + .010 * np.sin(x * 21 + z * 8) + .012 * np.sin(z * 25), z + .03 * np.sin(x * 11)], -1), .5), tone=.7)
    for i in range(14):
        k = i % 5
        y = .06 + (i // 5) * .115
        body, end = log((1.62, y, -1.15 + k * .125 + .06 * (i // 5 % 2)), (1.22, y, -1.15 + k * .125 + .06 * (i // 5 % 2)), .056, 300 + i, sides=8, step=.2, size=.5)
        put("hut", "bark", body, tone=.8), put("hut", "logend", end, tone=.9)
    put("hut", "plank", beam((1.25, .40, -.35), (1.25, .40, .75), .30, .05, 91), tone=.8)
    for z in (-.2, .6):
        put("hut", "timber", beam((1.25, -.1, z), (1.25, .38, z), .24, .06, 92, up=(0, 0, 1.)), tone=.7)
    for i in range(9):
        a = i / 9 * 6.283
        put("hut", "rock", turn(stone((.20, .17, .17), 500 + i), a, (np.cos(a) * .34, .03, .15 + np.sin(a) * .34)), tone=g.uniform(.4, .75))
    x, z = np.meshgrid(np.linspace(-1, 1, 11), np.linspace(-1, 1, 11), indexing="ij")
    put("hut", "ash", cloth(np.stack([x * .32, .03 + .03 * (1 - np.minimum(np.hypot(x, z), 1) ** 2), .15 + z * .32], -1), .5))
    for i in range(5):
        a = i * 1.257 + .3
        p = np.array([np.cos(a), 0, np.sin(a)])
        put("hut", "char", log(p * .30 + [0, .06, .15], p * .03 + [0, .17, .15], .032, 510 + i, sides=7, step=.12, size=.4)[0], tone=.8)


def bridge():
    """밧줄 네 가닥에 널을 엮은 다리"""
    g = np.random.default_rng(2)
    dip = lambda z: -SAG * 4 * (z / SPAN) * (1 - z / SPAN)
    n = int(SPAN / .285)
    for i in range(n):
        z = (i + .5) * SPAN / n
        if i in (17, 41):       # 빠진 널
            continue
        tilt = g.normal(0, .012)
        put("bridge", "plank", beam((-.62 + g.normal(0, .03), dip(z) + .02 - tilt, z), (.62 + g.normal(0, .03), dip(z) + .02 + tilt, z + g.normal(0, .015)), .245 * g.uniform(.86, 1.04), .042, 800 + i), tone=g.uniform(.45, 1))
    zs = np.linspace(0, SPAN, 31)
    for s in (-1, 1):
        rope("bridge", np.stack([np.full(31, s * .50), dip(zs) - .022, zs], -1), .026)
        hand = np.stack([s * (.66 + .05 * np.sin(zs * .9)), dip(zs) + 1.02 + .05 * np.cos(zs * 1.3), zs], -1)
        hand[0], hand[-1] = [s * .62, 1.22, -.35], [s * .62, 1.22, SPAN + .35]
        rope("bridge", hand, .021)
        for i in range(1, 30):
            a, b = np.array([s * .60, dip(zs[i]) + .0, zs[i]]), hand[i]
            rope("bridge", [a, b + [0, 0, .10 * (-1) ** i]], .009, .7, 4)
        for z in (-.35, SPAN + .35):
            stick("bridge", (s * .66, -1.2, z), (s * .62, 1.42, z), .105, abs(int(z) + s) + 3, "log", .75, 9, .1)
            for q in range(4):
                put("bridge", "sack", log((s * .62 - .115, 1.17 + q * .032, z - .09), (s * .62 + .115, 1.19 + q * .032, z + .09), .017, q, sides=5, ends=False)[0], tone=.5)
            put("bridge", "rock", turn(stone((.5, .4, .45), abs(int(z * 3) + s) + 5), .4 * s, (s * .92, .02, z)), tone=.7)
            rope("bridge", [np.array([s * .62, 1.2, z]), np.array([s * 1.0, .0, z + (1.9 if z > 1 else -1.9)])], .020)


def nest():
    g = np.random.default_rng(9)
    R = 2.35
    for i in range(210):        # 부러뜨려 온 나무를 둥글게 엮었다
        a, k = g.uniform(0, 6.283), g.random()
        r = R + g.normal(0, .28)
        y = .06 + .62 * k * np.exp(-((r - R) / .42) ** 2)
        l = g.uniform(.9, 2.2) * (1.15 - .4 * k)
        way = np.array([-np.sin(a), g.normal(0, .10), np.cos(a)]) + np.array([np.cos(a), 0, np.sin(a)]) * g.normal(-.05, .28)
        way /= np.linalg.norm(way)
        c = np.array([np.cos(a) * r, y, np.sin(a) * r])
        stick("nest", c - way * l / 2, c + way * l / 2, g.uniform(.020, .062) * (1.1 - .4 * k), i, "driftwood" if g.random() < .72 else "bark", g.uniform(.5, 1), 6, 1.3)
    u, w = np.meshgrid(np.linspace(0, 6.2832, 37), np.linspace(0, 1, 13), indexing="ij")
    y = .10 + .42 * w ** 3 + .04 * np.sin(u * 7 + w * 9) * w + .03 * np.sin(u * 13 - w * 14)
    put("nest", "straw", cloth(np.stack([np.cos(u) * w * 2.05, y, np.sin(u) * w * 2.05], -1), .7, np.clip(.55 + .3 * w, 0, 1)), tone=.7)
    for i in range(150):
        a, r = g.uniform(0, 6.283), g.uniform(.4, 2.2)
        p = np.array([np.cos(a) * r, .12 + .42 * (r / 2.05) ** 3 + .03, np.sin(a) * r])
        put("nest", "straw", log(p, p + np.array([g.normal(0, .22), g.uniform(.0, .10), g.normal(0, .22)]), .0045, i, sides=4, ends=False)[0], tone=g.uniform(.6, 1))


def egg():
    a, k = np.meshgrid(np.linspace(0, 6.2832, 25), np.linspace(0, np.pi, 17), indexing="ij")
    r = .155 * np.sin(k) * (1 + .13 * np.cos(k)) * (1 + .010 * np.sin(a * 5 + k * 7))
    P = np.stack([np.cos(a) * r, .19 - .215 * np.cos(k), np.sin(a) * r], -1)
    v, t, uv, n, s = cloth(P, .4)
    n = np.where((n * (v - [0, .19, 0])).sum(1, keepdims=True) < 0, -n, n)
    put("egg", "shell", (v, H.fix(v, t, n), uv, n, np.clip(.5 + v[:, 1] * 2, 0, 1)), tone=.9)


def bone(piece, P, r, seed, knob=1.7, surface="bone"):
    P = np.asarray(P, float)
    n = len(P)
    k = np.linspace(0, 1, n)
    R = r * (1 + (knob - 1) * (np.exp(-(k / .10) ** 2) + np.exp(-((1 - k) / .10) ** 2)))
    along = np.gradient(P, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    side = np.cross(along, [.31, .9, .2])
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    up = np.cross(side, along)
    a = np.linspace(0, 6.2832, 8)
    V = P[:, None] + (side[:, None] * np.cos(a)[None, :, None] + up[:, None] * np.sin(a)[None, :, None]) * R[:, None, None]
    v, t, uv, nn, s = cloth(V, .4)
    nn = np.where((nn * (v - np.repeat(P, 8, 0))).sum(1, keepdims=True) < 0, -nn, nn)
    put(piece, surface, (v, H.fix(v, t, nn), uv, nn, s), tone=np.random.default_rng(seed).uniform(.65, 1))


def bones():
    """산양의 갈비와 등뼈, 흩어진 다리뼈, 뿔 달린 머리뼈"""
    g = np.random.default_rng(4)
    for i in range(9):
        z = i * .13
        bone("bones", [(0, .13 + .02 * np.sin(z * 4), z - .06), (0, .15 + .02 * np.sin(z * 4), z), (0, .13 + .02 * np.sin(z * 4), z + .06)], .030, i, 1.3)
        bone("bones", [(0, .15, z), (0, .23, z - .03)], .010, i, 1.1)
        for s in (-1, 1):
            if (i, s) in ((3, 1), (6, -1)):
                continue
            q = np.linspace(0, 1, 9)[:, None]
            w = .26 * np.sin(np.pi * (.35 + i / 14))
            bone("bones", np.c_[s * w * np.sin(q * 2.2) * 1.25, .15 + .10 * np.sin(q * 3.0) + .20 * q * (.7 + .3 * np.sin(i)), z + .10 * q + .02 * np.sin(q * 5 + i)], .0115, i * 3 + s + 1, 1.25)
    for i, (x, z, a, l, r) in enumerate(((.75, .1, .5, .34, .020), (.95, .55, 2.0, .30, .018), (-.8, .75, 1.1, .36, .021), (-.55, -.45, 2.7, .24, .015), (.45, -.62, .2, .28, .016))):
        d = np.array([np.cos(a), 0, np.sin(a)]) * l / 2
        c = np.array([x, .028, z])
        bone("bones", [c - d, c - d * .3 + [0, .01, 0], c + d * .3 + [0, .01, 0], c + d], r, 50 + i, 1.6)
    # 머리뼈
    at = np.array([-.62, .0, 1.35])
    a, k = np.meshgrid(np.linspace(0, 6.2832, 17), np.linspace(0, 1, 14), indexing="ij")
    w = np.interp(k, [0, .12, .35, .55, .8, 1], [.02, .070, .078, .052, .040, .012])
    h = np.interp(k, [0, .12, .35, .55, .8, 1], [.02, .070, .082, .062, .040, .012])
    eye = np.exp(-(((k - .43) / .055) ** 2 + ((np.abs(np.abs(a - np.pi / 2) - np.pi / 2 + .25)) / .45) ** 2))
    P = np.stack([np.cos(a) * w * (1 - .75 * eye), .085 + np.sin(a) * h * (1 - .15 * eye), k * .34], -1)
    v, t, uv, n, s = cloth(P, .4, 1 - .85 * eye)
    n = np.where((n * (v - np.stack([0 * k, 0 * k + .085, k * .34], -1).reshape(-1, 3))).sum(1, keepdims=True) < 0, -n, n)
    put("bones", "bone", turn((v, H.fix(v, t, n), uv, n, s), 2.2, at), tone=.95)
    for s in (-1, 1):
        q = np.linspace(0, 1, 12)
        L = np.stack([s * (.035 + .10 * q + .06 * np.sin(q * 3)), .15 + .12 * np.sin(q * 2.9), .09 - .22 * q ** 1.1], -1)
        c, z = np.cos(2.2), np.sin(2.2)
        L = L @ np.array([[c, 0, z], [0, 1, 0], [-z, 0, c]]).T + at
        for i in range(11):
            put("bones", "horn", log(L[i], L[i + 1], .024 * (1 - q[i]) ** .7 + .003, 7, sides=7, ends=False, size=.3)[0], tone=.8)


def pole():
    put("pole", "log", log((0, -.4, 0), (.05, 3.3, 0), .050, 5, sides=9)[0], tone=.8)
    g = np.random.default_rng(12)
    for i, (y, l, h, kind) in enumerate(((3.05, 1.5, .40, "banner"), (2.45, .95, .26, "banner"))):       # 해진 천. u가 장대에서 먼 쪽
        u, w = np.meshgrid(np.linspace(0, 1, 23), np.linspace(-.5, .5, 9), indexing="ij")
        end = l * (1 - .20 * np.abs(np.sin(w * 11 + i)) * u ** 3)
        P = np.stack([.05 + u * end, y + w * h * (1 - .35 * u) - .10 * u ** 2, .03 * np.sin(u * 7 + w * 2) * u], -1)
        v, t, uv, n, s = cloth(P, .6)
        put("pole", kind, (v, t, np.c_[uv[:, 0], u.ravel()], n, s), tone=(.95, .75)[i])
    for q in range(5):
        put("pole", "sack", log((-.06, 2.9 + q * .06, -.05), (.12, 2.92 + q * .06, .05), .010, q, sides=5, ends=False)[0], tone=.5)


def sign():
    put("sign", "log", log((0, -.5, 0), (.03, 1.65, 0), .065, 8, sides=10)[0], tone=.8)
    put("sign", "logend", log((0, -.5, 0), (.03, 1.65, 0), .065, 8, sides=10)[1], tone=.8)
    for y, l, a in ((1.42, .92, .05), (1.14, .70, -.35)):
        d = np.array([np.cos(a), .02, np.sin(a)])
        c = np.array([.02, y, .075])
        put("sign", "plank", beam(c - d * .22, c + d * l, .20, .035, int(y * 9), up=(0, 0, 1.)), tone=.85)
        q = c + d * l
        for s in (-1, 1):
            put("sign", "plank", beam(q + [0, s * .055, 0], q + d * .17, .10, .034, 7 + s, up=(0, 0, 1.)), tone=.85)


def save(path):
    """모아 둔 부품을 조각과 재질마다 하나로 묶어 내보낸다"""
    m = glb.Model()
    names = sorted({s for _, s in H.S})
    m.j["materials"] = [{"name": n} for n in names]
    for (piece, surface), parts in H.S.items():
        o, V = 0, [[] for _ in range(5)]
        for p in parts:
            for box, a, k in zip(V, p, (0, 1, 0, 0, 0)):
                box.append(a + o if k else a)
            o += len(p[0])
        v, t, uv, n, c = (np.concatenate(a) for a in V)
        n = n / (np.linalg.norm(n, axis=1)[:, None] + 1e-9)
        m.add(f"{piece}__{surface}", v, t, uv, n, c)
        m.j["meshes"][-1]["primitives"][0]["material"] = names.index(surface)
        print(f"{piece}__{surface}", len(t), v.min(0).round(2), v.max(0).round(2))
    m.save(path)


if __name__ == "__main__":
    pile("cairn", 1.75, .62, 3)
    hut(), bridge(), nest(), egg(), bones(), pole(), sign()
    save(os.path.join(HERE, "../../game/mountain/models/things.glb"))
