"""바람 언덕에서 얻는 것으로 만드는 무기 둘과 무덤의 거인이 끼고 있던 고리.

/root/bv/bin/python art/guild/wind_gear.py   -> game/wind/models/gear.glb
plumes 칼깃 짝단검(하나만 만들고 두 손에 쥔다), titan 거인 뼈 대검, armring 거인의 고리(장비 화면에서만 보인다). 자리와 정점 색은 weapons.py와 같다.
"""
import os
import sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shapes
from shapes import bump, ease, export, fbm, norm, plate, put, rivet, tube, turned, wrap

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/wind/models/gear.glb"); rng = np.random.default_rng(6801); TAU = 2 * np.pi


def ring(thing, stuff, z, r, wide=.006, fat=.0025, **kw): put(thing, stuff, turned([(r, -wide / 2), (r + fat, -wide * .32), (r + fat, wide * .32), (r, wide / 2)], 18, (0, 0, z)), **kw)


def fang(root, way, long, r, bend, n=9, k=14):
    t = np.linspace(0, 1, k); way, bend = norm(np.asarray(way, float)), np.asarray(bend, float); line = np.asarray(root) + way * (t * long)[:, None] + bend * (long * .42 * t ** 2)[:, None]
    return tube(line, r * np.r_[.72, .92, (1 - t[2:]) ** .62 + .02], n, .82, np.cross(way, bend) + 1e-4, (4., 4.))


# ── 칼깃 짝단검: 쇠처럼 굳은 깃 한 장. 깃대가 등뼈가 되고 깃가지의 결이 날까지 비스듬히 달린다 ──────────────────
z = np.r_[np.linspace(.050, .300, 46), np.linspace(.304, .372, 20)]; t = (z - .050) / .322; arc = .020 * t ** 2.2; wide = .0135 + .0125 * np.sin(np.pi * np.clip(t * .95 + .05, 0, 1)) ** .8; tip = ease(t, .58, 1.) ** 1.3
up, low = arc + wide * .42 * (1 - tip * .96), arc - wide * (1 - tip * .985)
v, f, uv = plate(np.c_[z, up, low, .0036 - .0020 * t], lambda t: np.minimum(1, (1 - np.abs(2 * t - 1)) * 1.1 + .04), 27); mid = np.interp(v[:, 2], z, arc); d = v[:, 1] - mid
v[:, 0] += np.sign(v[:, 0]) * .00042 * np.sin((v[:, 2] * 1.0 - np.abs(d) * 1.5) * 760) * ease(np.abs(d), .002, .006); cut = np.maximum(0, np.sin((v[:, 2] - np.abs(d) * 1.5) * 92 + np.where(d > 0, 1.7, 0))) ** 26; v[:, 1] -= np.where(d < 0, -1, 1) * cut * .0030 * ease(np.abs(d) / .02, .5, 1); put("plumes", "steel", (v, f, uv), worn=.92, sharp=34)
k = np.linspace(0, 1, 40); put("plumes", "darkhorn", tube(np.c_[0 * k, np.interp(.02 + k * .31, z, arc), .02 + k * .31], .0052 * (1 - .82 * k), 10, 1.15), worn=.5, sharp=70)
for s in (-1, 1):
    for i in range(3): put("plumes", "feather", plate(np.c_[np.linspace(.060, .004 - i * .016, 9), s * (.006 + .012 * np.sin(np.linspace(0, 2.6, 9)) + .003 * i) + .003, s * (.002 + .004 * np.linspace(0, 1, 9)), np.full(9, .0016)][:, [0, 1, 2, 3]] if s > 0 else np.c_[np.linspace(.060, .004 - i * .016, 9), s * (.002 + .004 * np.linspace(0, 1, 9)), s * (.006 + .012 * np.sin(np.linspace(0, 2.6, 9)) + .003 * i) - .003, np.full(9, .0016)], lambda t: np.minimum(1, (1 - np.abs(2 * t - 1)) * 2 + .05), 9), worn=.4, sharp=60)
ring("plumes", "brass", .040, .0125, .012, .0030, worn=.6); put("plumes", "leather", wrap(-.062, .034, .0122, 11, .84)); ring("plumes", "brass", -.066, .0120, .008, .0026, worn=.6)
put("plumes", "darkhorn", fang((0, 0, -.066), (0, 0, -1), .046, .0125, (0, .7, 0), 11, 13), worn=.5, sharp=80)

# ── 거인 뼈 대검: 거인의 팔뼈를 세로로 갈라 날로 세우고, 날을 따라 검은 쇠 이빨을 박았다 ─────────────────────────
z = np.r_[np.linspace(.075, 1.080, 64), np.linspace(1.090, 1.262, 22)]; t = (z - .075) / 1.187; w = .078 - .012 * np.sin(np.pi * np.clip(t * 1.1, 0, 1)) + .020 * ease(t, .74, .93); knob = .012 * bump(t, .90, .05); tip = ease(t, .93, 1.) ** 1.6; up = w * .50 + knob; low = -w * .50; up = up * (1 - tip * .72); low = low * (1 - tip * .45)
v, f, uv = plate(np.c_[z, up, low, .0200 - .0100 * t + .006 * bump(t, .90, .07)], lambda t: np.sqrt(np.clip(1 - np.abs(2 * t - 1) ** 2.6, .03, 1)), 27); v[:, 0] += np.sign(v[:, 0]) * .0016 * fbm(v * [0, 1, .22], 42); hollow = np.exp(-((v[:, 1] - .006) / .0105) ** 2) * ease(v[:, 2], .20, .30) * (1 - ease(v[:, 2], .86, .98)); v[:, 0] *= 1 - .58 * hollow; v[:, 1] += .0022 * fbm(v * [0, 0, 1], 26); put("titan", "bone", (v, f, uv), worn=.45, sharp=60)
for i in range(13):        # 날을 따라 박은 쇠 이빨
    c = .215 + i * .0735; y0 = np.interp(c, z, low); long = .034 + .006 * np.sin(i * 2.3); base = np.array([-.030, -.018, 0, .018, .030]) * 1.12; q = np.linspace(-.033, .033, 15); edge = y0 + .016 - (.016 + long * np.clip(1 - np.abs((q + .008) / .036) ** 1.5, 0, 1)); put("titan", "steel", plate(np.c_[c + q, np.full(15, y0 + .018), edge, np.full(15, .0062)], lambda t: 1 - .95 * t, 9), rust=.05, worn=.9, sharp=26); [rivet("titan", (s * (.0118 - .004 * i / 13), y0 + .009, c), (s, 0, 0), .0038, "dark", worn=.6) for s in (-1, 1)]
for h, r in ((.110, .046), (.150, .045), (.560, .038), (.585, .038)):        # 금 간 데를 조인 쇠띠
    a = np.linspace(0, TAU, 33); put("titan", "dark", tube(np.c_[np.cos(a) * .0225 * (1 - h * .35), np.sin(a) * r, 0 * a + h], .0044, 7, .9, (0, 0, 1)), rust=.08, worn=.6, sharp=40)
for i in range(7):         # 밑동에 묶은 털가죽
    b = i * TAU / 7; d = np.array([np.cos(b) * .6, np.sin(b), 0]); k = np.linspace(0, 1, 7); put("titan", "hide", tube(d * .032 + np.outer(k, d * .014) + np.c_[0 * k, -.014 * k ** 2, .100 - k * (.09 + .02 * (i % 3))], .0062 * (1 - .8 * k), 6, .5), sharp=70)
put("titan", "dark", turned([(.0200, 0), (.0340, .008), (.0370, .028), (.0340, .052), (.0290, .066)], 18, (0, 0, .034)), rust=.1, worn=.6, sharp=32); put("titan", "back", wrap(-.335, .032, .0180, 21, .84)); [ring("titan", "dark", h, .0176, .014, .0034, worn=.6) for h in (-.150, -.338)]
put("titan", "bone", turned([(.0150, .004), (.0250, -.006), (.0330, -.024), (.0310, -.044), (.0190, -.058), (.0003, -.062)], 14, (0, 0, -.342)), worn=.5, sharp=50)

# ── 거인의 고리: 사람 허리띠만 한 굵은 청동 고리. 앞에 짐승 머리 둘이 마주 보고, 띠에는 이름을 새겼다 ─────────────────
b = np.linspace(.20, TAU - .20, 120) + np.pi / 2; p = np.c_[np.cos(b) * .105, np.sin(b) * .105, .006 * np.sin(b * 2)]; put("armring", "brass", tube(p, .0150 + .0016 * np.sin(b * 46) * ((np.abs(b - np.pi * 1.5) > .9)), 16, 1.5, (0, 0, 1), (6, 5)), rust=.18, worn=.75, sharp=55)
for s in (-1, 1):
    a = np.pi / 2 + s * .20; o = np.array([np.cos(a), np.sin(a), 0]) * .105; w = np.array([np.sin(a), -np.cos(a), 0]) * s; put("armring", "brass", turned([(.0165, -.012), (.0225, 0), (.0235, .010), (.0185, .020), (.0130, .028), (.0060, .033), (.0003, .034)], 18, o - w * .012 * 0, w), rust=.1, worn=.8, sharp=40)
    for e in (-1, 1): put("armring", "garnet", turned([(.0042, 0), (.0034, .0024), (.0002, .0034)], 10, o + w * .010 + np.array([0, 0, e * .0205]), (0, 0, e)), worn=0, sharp=90); put("armring", "brass", fang(o + np.array([0, 0, e * .014]) - w * .004, (np.array([0, 0, e]) * .6 - w), .030, .0060, tuple(np.array([0, 0, e]) * .5), 9, 12), worn=.7, sharp=60)
for i in range(15):        # 띠에 새긴 글자
    a = np.pi * 1.5 + (i - 7) * .125; o = np.array([np.cos(a), np.sin(a), 0]); u = np.array([-np.sin(a), np.cos(a), 0])
    for (x0, y0), (x1, y1) in (((0, -.011), (0, .011)), ((0, .008), (.005, .002)), ((0, -.002), (-.005 * (1 if i % 2 else -1), -.008)))[: 2 + i % 2]: k = np.linspace(0, 1, 4)[:, None]; put("armring", "dark", tube(o * .1188 + (u * x0 + [0, 0, y0]) * (1 - k) + (u * x1 + [0, 0, y1]) * k, .0011, 5), sharp=70)
export(OUT)
