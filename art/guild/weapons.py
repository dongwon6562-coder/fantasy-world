"""창, 양손검, 단검.

/root/bv/bin/python art/guild/weapons.py [출력.glb]   -> game/guild/models/weapons.glb
자리와 정점 색은 gear.py와 같다. 오른손이 쥐는 자리가 원점이고 앞(+z)으로 뻗으며, 외날의 날은 아래(-y)를 본다.
spear 물푸레 창, lance 비룡 발톱 창, great 양손검, tomb 푸른 쇠 대검, ivory 엄니 대검, dirk 짝단검, sliver 서리 발톱(짝). 단검은 하나만 만들고 두 손에 쥔다.
"""
import os
import sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shapes import bump, ease, export, fbm, grid, norm, plate, put, rivet, tube, turned, wrap

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/guild/models/weapons.glb")
rng = np.random.default_rng(4401)


def fang(root, way, long, r, bend, n=9, k=14):
    t = np.linspace(0, 1, k); way, bend = norm(np.asarray(way, float)), np.asarray(bend, float)
    line = np.asarray(root) + way * (t * long)[:, None] + bend * (long * .42 * t ** 2)[:, None]
    return tube(line, r * np.r_[.72, .92, (1 - t[2:]) ** .62 + .02], n, .82, np.cross(way, bend) + 1e-4, (4., 4.))


def ring(thing, stuff, z, r, wide=.006, fat=.0025, **kw):
    put(thing, stuff, turned([(r, -wide / 2), (r + fat, -wide * .32), (r + fat, wide * .32), (r, wide / 2)], 18, (0, 0, z)), **kw)


def shaft(thing, z0, z1, r, seed, stuff="wood", waves=1.):
    """손으로 깎은 자루. 곧지만 조금씩 굵기가 다르고 옹이가 있다."""
    z = np.linspace(z0, z1, 64); bend = .0022 * waves * np.sin(z * 3.1 + seed); line = np.c_[bend, .0016 * waves * np.cos(z * 2.3 + seed), z]
    thick = r * (1 + .035 * np.sin(z * 9 + seed) + .05 * bump(z, z0 + (z1 - z0) * .31, .02) + .04 * bump(z, z0 + (z1 - z0) * .72, .015)); put(thing, stuff, tube(line, thick, 14, .97, (1, 0, 0), (5., 2.2)), worn=.5, sharp=60)


# ── 물푸레 창: 잎사귀 모양의 날, 자루를 감싸는 긴 물미와 붉은 끈 ──────────────────────────────
shaft("spear", -.78, .992, .0158, 1.)
z = np.r_[np.linspace(1.090, 1.300, 34), np.linspace(1.306, 1.372, 16)]; t = (z - 1.090) / .282; half = .0095 + .0245 * np.sin(np.pi * np.clip(t * 1.02 + .02, 0, 1) ** .72) ** 1.1; half *= np.clip(1 - ease(t, .55, 1.) ** 1.6, .012, 1)
v, f, uv = plate(np.c_[z, half, -half, .0078 - .0052 * t], lambda t: np.minimum(1, (1 - np.abs(2 * t - 1)) ** .85 * .75 + .30 * (np.abs(2 * t - 1) < .16) + .03), 23); put("spear", "steel", (v, f, uv), worn=.95, sharp=24)
put("spear", "steel", turned([(.0176, 0), (.0186, .004), (.0186, .012), (.0172, .018), (.0150, .070), (.0118, .108), (.0098, .125)], 18, (0, 0, .985)), rust=.05, worn=.65, sharp=40)
for s in (-1, 1): put("spear", "steel", tube(np.c_[np.full(9, s * .0164), np.zeros(9), np.linspace(.800, .992, 9)], .0056, 8, .34, (1, 0, 0)), rust=.08, worn=.6, sharp=50); [rivet("spear", (s * .0184, 0, h), (s, 0, 0), .0030, "brass", worn=.6) for h in (.825, .900, .970)]
z = np.linspace(-.115, .115, 8 * 6 + 1); put("spear", "red", wrap(.690, .790, .0172, 9, 1.)); put("spear", "leather", wrap(-.110, .110, .0176, 13, 1.)); put("spear", "leather", wrap(.400, .560, .0174, 10, 1.))
for i in range(11):      # 날 아래에 늘어진 붉은 끈 자락
    b = i * 2 * np.pi / 11 + rng.uniform(-.2, .2); q = np.linspace(0, 1, 7); d = np.array([np.cos(b), np.sin(b), 0]); long = rng.uniform(.075, .135)
    put("spear", "red", tube(d * .0165 + np.outer(q, d * .026 * rng.uniform(.6, 1.3)) + np.c_[0 * q, -.055 * q ** 2, .700 - q * long], .0030 * (1 - .5 * q), 5, .5), sharp=70)
put("spear", "steel", turned([(.0170, .030), (.0176, .024), (.0172, 0), (.0110, -.030), (.0040, -.052), (.0004, -.056)], 14, (0, 0, -.780)), rust=.12, worn=.5, sharp=45)

# ── 비룡 발톱 창: 검게 그을린 자루에 비늘 가죽을 감고, 비룡의 발톱을 날로 세웠다 ─────────────────────
shaft("lance", -.80, .975, .0166, 4., "horn", 1.6)
z = np.r_[np.linspace(1.040, 1.330, 40), np.linspace(1.338, 1.430, 16)]; t = (z - 1.040) / .39; arc = -.018 * np.sin(np.pi * t) + .030 * t ** 2.6; w = .046 * (1 - .30 * t) + .012 * bump(t, .22, .13); tip = ease(t, .62, 1.) ** 1.2; back = arc + .021; edge = back - w * (1 - tip * .985)
v, f, uv = plate(np.c_[z, back, edge, .0098 - .0064 * t], lambda t: np.sqrt(np.clip(1 - (2 * t - .8).clip(-1, 1) ** 2 * .90, .02, 1)), 19); v[:, 0] += np.sign(v[:, 0]) * .0007 * fbm(v * [0, 1, .3], 60); part = (np.interp(v[:, 2], z, back) - v[:, 1]) / w.max(); v[:, 0] *= 1 - .40 * np.exp(-((part - .34) / .07) ** 2) * (1 - ease((v[:, 2] - 1.04) / .39, .5, .7)); put("lance", "bone", (v, f, uv), worn=.6, sharp=40)
v, f, uv = plate(np.c_[z[:-2], (edge + .012 * (1 - tip))[:-2], edge[:-2], (.0060 - .0034 * t)[:-2]], lambda t: 1 - .95 * t, 9); put("lance", "steel", (v, f, uv), worn=.95, sharp=30)
for s, long in ((1, .115), (-1, .090)): put("lance", "horn", fang((0, s * .012, 1.010), (0, s, .42), long, .0125, (0, -s * .15, .85), 11, 16), worn=.45, sharp=80); put("lance", "brass", turned([(.0130, -.004), (.0146, -.001), (.0142, .005), (.0118, .007)], 14, (0, s * .021, 1.014), (0, s, .42)), worn=.6)
put("lance", "dark", turned([(.0182, 0), (.0202, .006), (.0202, .020), (.0186, .030), (.0190, .070), (.0165, .096), (.0100, .110)], 18, (0, 0, .955)), rust=.05, worn=.6, sharp=40)
for h in (.968, 1.012): ring("lance", "brass", h, .0198, .007, .0022, worn=.6)
put("lance", "drake", wrap(-.120, .120, .0186, 12, 1.)); put("lance", "drake", wrap(.390, .580, .0184, 10, 1.)); put("lance", "drake", wrap(.840, .950, .0180, 7, 1.))
for i in range(5):      # 매단 깃과 이빨
    b = -np.pi / 2 + (i - 2) * .5; d = np.array([np.cos(b), np.sin(b), 0]); put("lance", "leather", tube([d * .019 + [0, 0, .850], d * .028 + [0, -.016, .835], d * .030 + [0, -.040, .828]], .0014, 5), sharp=80); put("lance", "bone", fang(d * .030 + [0, -.038, .828], (.2 * np.cos(b), -1, -.2), .026 + .006 * (i % 2), .0045, (0, 0, .5), 8, 9), worn=.5, sharp=80)
put("lance", "horn", fang((0, 0, -.795), (0, 0, -1), .070, .0165, (0, -.35, 0), 11, 14), worn=.5, sharp=80); ring("lance", "brass", -.792, .0168, .010, .0024, worn=.6)

# ── 양손검: 두 손으로 쥐는 긴 자루, 날밑의 갈고리, 물결 없는 넓은 날 ─────────────────────────────
z = np.r_[np.linspace(.085, 1.110, 58), np.linspace(1.122, 1.255, 18)]; t = (z - .085) / 1.17; half = .0335 - .0085 * t; half *= np.sqrt(np.clip(1 - ((z - 1.095) / .1605).clip(0) ** 1.6, .0004, 1)); half = np.where(z < .235, .0215, half); half = half * (1 - .0) ; thick = .0050 - .0021 * t
v, f, uv = plate(np.c_[z, half, -half, thick], lambda t: np.minimum(1, (1 - np.abs(2 * t - 1)) * 1.15 + .03), 23); y = np.abs(v[:, 1]); groove = (1 - ease(v[:, 2], .72, .82)) * ease(v[:, 2], .20, .24)
v[:, 0] *= 1 - .55 * groove * np.exp(-((y - .0075) / .0036) ** 4); put("great", "steel", (v, f, uv), worn=.92, sharp=24)
for s in (-1, 1):       # 날밑의 갈고리와 넓은 칼막이
    v, f, uv = plate(np.c_[np.linspace(.212, .262, 9), s * np.r_[.020, .028, .040, .050, .056, .057, .052, .043, .034], s * np.full(9, .0185), np.full(9, .0052)], lambda t: (1 - .9 * (1 - t) ** 2) if s > 0 else (1 - .9 * (1 - t) ** 2), 9); put("great", "steel", (v, f, uv), worn=.85, sharp=26)
    q = np.linspace(0, 1, 22); line = np.c_[0 * q, s * (.006 + .150 * q), .060 + .012 * np.sin(np.pi * q) + .016 * q ** 3]; put("great", "dark", tube(line, .0100 - .0028 * q + .0062 * ease(q, .84, .97) - .0045 * ease(q, .97, 1), 14, .82), rust=.05, worn=.7, sharp=45)
    a = np.linspace(-.3, np.pi + .3, 19); put("great", "dark", tube(np.c_[s * (.010 + .034 * np.sin(a).clip(0)), .036 * np.cos(a), .060 + .010 * np.sin(a)], .0042, 9, 1.), rust=.05, worn=.7, sharp=50)      # 옆으로 두른 고리
put("great", "dark", tube([[0, -.030, .060], [0, 0, .0615], [0, .030, .060]], [.0112, .0140, .0112], 14, 1.02), rust=.05, worn=.6, sharp=50)
put("great", "leather", plate(np.c_[np.linspace(.070, .205, 10), np.full(10, .0232), np.full(10, -.0232), np.full(10, .0070)], lambda t: (1 - np.abs(2 * t - 1) ** 3) * .92 + .08, 11), sharp=50); [put("great", "brass", tube(np.c_[.0078 * np.cos(a), .0240 * np.sin(a), 0 * a + h], .0022, 6), worn=.6, sharp=70) for h in (.082, .196) for a in [np.linspace(0, 2 * np.pi, 25)]]
put("great", "leather", wrap(-.300, .050, .0158, 21, .82)); [ring("great", "dark", h, .0150, .010, .0030, worn=.7) for h in (-.125, .046, -.300)]
put("great", "dark", turned([(.0130, .006), (.0160, 0), (.0225, -.016), (.0265, -.036), (.0240, -.052), (.0130, -.063), (.0070, -.066), (.0075, -.072), (.0003, -.076)], 12, (0, 0, -.304)), rust=.05, worn=.8, sharp=25)

# ── 푸른 쇠 대검: 유적의 문짝 같은 날. 네모진 끝, 가운데로 새긴 글자를 따라 빛이 흐른다 ───────────────────
z = np.r_[np.linspace(.080, 1.090, 60), np.linspace(1.100, 1.205, 14)]; t = (z - .080) / 1.125; half = .052 - .004 * t + .003 * np.sin(z * 11) * 0; up = half * (1 - .80 * ease(z, 1.090, 1.205)); down = half * (1 - .12 * ease(z, 1.150, 1.205)); neck = ease(z, .080, .150); up *= .42 + .58 * neck; down *= .42 + .58 * neck
for c, w, h, side in ((.36, .020, .007, 1), (.66, .014, .005, -1), (.83, .026, .009, 1), (.99, .012, .004, -1)): dent = h * np.maximum(0, 1 - np.abs(z - c) / w); up, down = (up - dent, down) if side > 0 else (up, down - dent)
v, f, uv = plate(np.c_[z, up, -down, .0076 - .0022 * t], lambda t: np.minimum(1, (1 - np.abs(2 * t - 1)) * 2.4 + .03), 25); mid = np.abs(v[:, 1]); v[:, 0] *= 1 - .38 * (mid < .017) * ease(v[:, 2], .17, .19) * (1 - ease(v[:, 2], .98, 1.0)); v[:, 0] += np.sign(v[:, 0]) * .0005 * fbm(v * [0, 1, 1], 40); put("tomb", "azure", (v, f, uv), worn=.45, sharp=22)
core = np.clip((z - .150) / .06, .0, 1) ** .6 * np.clip((1.085 - z) / .05, 0, 1) ** .6; k = core > .02; v, f, uv = plate(np.c_[z[k], (.0335 * core)[k], (-.0335 * core)[k], (.0084 - .0022 * t)[k]], lambda t: np.minimum(1, (1 - np.abs(2 * t - 1)) * 9 + .1), 25); v[:, 0] *= 1 - .26 * (np.abs(v[:, 1]) < .0175) * ease(v[:, 2], .185, .20) * (1 - ease(v[:, 2], .98, .99)); v[:, 0] += np.sign(v[:, 0]) * .0006 * fbm(v * [0, 1, 1], 36); put("tomb", "dark", (v, f, uv), rust=.05, worn=.45, sharp=24)      # 가운데를 덮은 검은 쇠
for s in (-1, 1):
    for i in range(13):      # 세운 획 하나에 곁가지를 붙여 새긴 글자
        c = .215 + i * .058; x = s * (.0063 - .0016 * (c - .08) / 1.1); h = .0125; side = rng.choice([-1, 1]); kind = i * 5 % 6; strokes = [[(-h, 0), (h, 0)]]
        strokes += [[[(h * .5, 0), (0, .017 * side)]], [[(h, 0), (h * .1, .016 * side)], [(h * .1, 0), (-h * .8, .016 * side)]], [[(h, .015 * side), (-h * .2, 0)], [(h, -.015 * side), (-h * .2, 0)]], [[(h * .4, 0), (-h * .1, .013 * side)], [(-h * .1, .013 * side), (-h * .7, 0)]], [[(h * .6, -.010), (h * .6, .010)], [(-h * .6, -.010), (-h * .6, .010)]], [[(h, 0), (h * .2, .015 * side)], [(h * .2, .015 * side), (h * .2, 0)], [(-h * .3, 0), (-h, -.012 * side)]]][kind]
        for a_, b_ in strokes: q = np.linspace(0, 1, 4); put("tomb", "rune", tube(np.c_[np.full(4, x), a_[0] + (b_[0] - a_[0]) * q, c + a_[1] + (b_[1] - a_[1]) * q], .0012, 5, .8), sharp=70)
    put("tomb", "rune", turned([(.0125, 0), (.0110, .0040), (.0060, .0065), (.0002, .0072)], 6, (s * .0150, 0, .060), (s, 0, 0)), sharp=10)
block = np.array([(-.112, .0150), (-.104, .0190), (-.060, .0150), (-.030, .0190), (.030, .0190), (.060, .0150), (.104, .0190), (.112, .0150)]); put("tomb", "dark", tube(np.c_[0 * block[:, 0], block[:, 0], np.full(8, .060)], block[:, 1], 8, .82, (1, 0, 0), (5., 5.), lambda a: 1 / np.maximum(np.abs(np.cos(a)), np.abs(np.sin(a)))), rust=.06, worn=.7, sharp=30)
for s in (-1, 1): put("tomb", "brass", turned([(.0140, 0), (.0175, .003), (.0175, .010), (.0120, .014), (.0003, .016)], 4, (0, s * .110, .060), (0, s, 0)), worn=.6, sharp=20)
put("tomb", "back", wrap(-.310, .044, .0170, 20, .82)); [ring("tomb", "brass", h, .0162, .012, .0032, worn=.6) for h in (-.130, .040, -.312)]
put("tomb", "dark", turned([(.0150, .004), (.0230, -.006), (.0290, -.026), (.0290, -.042), (.0200, -.058), (.0004, -.060)], 6, (0, 0, -.316)), rust=.05, worn=.75, sharp=20); put("tomb", "rune", turned([(.0100, 0), (.0070, -.0050), (.0003, -.0070)], 6, (0, 0, -.375)), sharp=10)

# ── 엄니 대검: 이끼엄니의 엄니를 통째로 세우고 안쪽 배에 쇠날을 물렸다. 뿌리에는 털가죽을 감았다 ─────────────
z = np.r_[np.linspace(.070, 1.090, 60), np.linspace(1.100, 1.240, 20)]; t = (z - .070) / 1.17; arc = -.030 * np.sin(np.pi * t * .9) + .105 * t ** 2.2; w = .092 * (1 - .30 * t) + .010 * bump(t, .10, .10); tip = ease(t, .60, 1.) ** 1.25; up = arc + .044; low = up - w * (1 - tip * .985)
v, f, uv = plate(np.c_[z, up, low, .0195 - .0125 * t], lambda t: np.sqrt(np.clip(1 - (2 * t - 1.).clip(-1, 1) ** 2 * .985, .02, 1)), 23); v[:, 0] += np.sign(v[:, 0]) * .0010 * fbm(v * [0, 1, .25], 46); part = (np.interp(v[:, 2], z, up) - v[:, 1]) / w.max(); v[:, 0] *= 1 - .22 * np.exp(-((part - .30) / .06) ** 2) * (1 - ease((v[:, 2] - .07) / 1.17, .55, .8)); v[:, 1] += .0035 * np.sin(v[:, 2] * 9 + 1) ; put("ivory", "tusk", (v, f, uv), worn=.35, sharp=75)
k = z > .20; v, f, uv = plate(np.c_[z[k], (low + .026 * (1 - tip))[k], (low - .010 * (1 - tip))[k], (.0095 - .0050 * t)[k]], lambda t: 1 - .96 * t, 11); v[:, 1] += .0012 * fbm(v * [0, 0, 1], 70); put("ivory", "steel", (v, f, uv), worn=.95, sharp=28)
for h in (.27, .47, .67, .86):      # 쇠날을 문 테
    a, b = np.interp(h, z, up), np.interp(h, z, low); c = (a + b) / 2; q = np.linspace(0, 2 * np.pi, 25); r = (a - b) / 2 + .006; x = np.interp(h, z, .0195 - .0125 * t) + .0025
    put("ivory", "dark", tube(np.c_[x * np.cos(q), c + r * np.sin(q), np.full(25, h)], .0042, 7, .8, (0, 0, 1)), rust=.08, worn=.6, sharp=40); [rivet("ivory", (s * (x + .002), c - r * .45, h), (s, 0, 0), .0045, "brass", worn=.6) for s in (-1, 1)]
put("ivory", "dark", turned([(.0200, 0), (.0330, .010), (.0360, .030), (.0330, .058), (.0300, .070)], 20, (0, .006, .030)), rust=.08, worn=.65, sharp=35)
for i in range(190):      # 뿌리에 감은 털가죽
    b = i * 2.399; d = np.array([np.cos(b) * .75, np.sin(b) * 1.15, 0]); h = .080 + .070 * rng.random(); long = rng.uniform(.030, .085); q = np.linspace(0, 1, 6)
    put("ivory", "leather", tube(d * .034 + np.outer(q, d * .012) + np.c_[0 * q, -.012 * q ** 2 + .006, h - q * long], .0013 * (1 - .75 * q), 4, .6), sharp=70)
for s in (-1, 1): put("ivory", "horn", fang((0, s * .026, .045), (0, s, .12), .118, .0150, (0, -s * .05, .75), 12, 16), worn=.5, sharp=80); put("ivory", "brass", turned([(.0150, -.004), (.0168, -.001), (.0164, .006), (.0140, .009)], 14, (0, s * .036, .046), (0, s, .12)), worn=.6)
put("ivory", "back", wrap(-.330, .028, .0176, 21, .84)); [ring("ivory", "brass", h, .0170, .012, .0032, worn=.6) for h in (-.140, -.332)]
put("ivory", "horn", fang((0, 0, -.336), (0, 0, -1), .080, .0220, (0, -.45, 0), 12, 15), worn=.55, sharp=80)

# ── 짝단검: 등이 곧고 끝이 좁아지는 짧은 외날. 늑대 송곳니를 자루 끝에 ──────────────────────────────
z = np.r_[np.linspace(.046, .270, 30), np.linspace(.276, .352, 14)]; t = (z - .046) / .306; back = .0135 - .010 * ease(t, .60, 1.) ; edge = back - (.0300 - .004 * t) * (1 - ease(t, .58, 1.) ** 1.5 * .97)
v, f, uv = plate(np.c_[z, back, edge, .0036 - .0016 * t], lambda t: np.where(t < .45, 1., 1 - (t - .45) / .55 * .96), 15); part = (np.interp(v[:, 2], z, back) - v[:, 1]) / .03; v[:, 0] *= 1 - .45 * (1 - ease(v[:, 2], .22, .25)) * np.exp(-((part - .22) / .09) ** 4); put("dirk", "steel", (v, f, uv), worn=.95, sharp=26)
put("dirk", "iron", tube([[0, .034, .052], [0, .022, .046], [0, 0, .044], [0, -.024, .046], [0, -.040, .036]], [.0050, .0068, .0095, .0068, .0046], 12, 1.), rust=.08, worn=.6, sharp=50); put("dirk", "leather", wrap(-.056, .038, .0126, 8, .82)); put("dirk", "iron", turned([(.0124, 0), (.0150, -.003), (.0150, -.011), (.0100, -.017)], 16, (0, 0, -.055)), rust=.08, worn=.6)
put("dirk", "bone", fang((0, 0, -.066), (0, .1, -1), .044, .0094, (0, -.6, 0), 11, 14), worn=.6, sharp=80); [rivet("dirk", (s * .0044, .004, .058), (s, 0, 0), .0032, "brass", worn=.6) for s in (-1, 1)]

# ── 서리 발톱: 서리귀의 발톱을 갈아 끼운, 안으로 굽은 날 ─────────────────────────────────────
z = np.r_[np.linspace(.044, .280, 34), np.linspace(.286, .362, 14)]; t = (z - .044) / .318; arc = .030 * np.sin(np.pi * t ** .9) - .040 * t ** 2.2; w = .034 - .010 * t; tip = ease(t, .60, 1.) ** 1.3; back = arc + .015; edge = back - w * (1 - tip * .98); cut = back - (back - edge) * .45
v, f, uv = plate(np.c_[z, back, cut - .004 * (1 - tip), .0072 - .0046 * t], lambda t: np.sqrt(np.clip(1 - (2 * t - .9).clip(-1, 1) ** 2 * .9, .02, 1)), 15); v[:, 0] += np.sign(v[:, 0]) * .0005 * fbm(v * [0, 1, .5], 80); put("sliver", "chitin", (v, f, uv), worn=.4, sharp=44)
v, f, uv = plate(np.c_[z[:-1], (cut + .003 * (1 - tip))[:-1], edge[:-1], (.0050 - .0030 * t)[:-1]], lambda t: 1 - .95 * t ** .8, 11); v[:, 0] += np.sign(v[:, 0]) * .0005 * np.maximum(0, fbm(v * [0, 1, 1], 60)); put("sliver", "frost", (v, f, uv), worn=.8, sharp=24)
for i in range(5): b = i * 2.4; put("sliver", "frost", fang((.0070 * np.cos(b), .012 * np.sin(b), .044), (.25 * np.cos(b), .35 * np.sin(b), 1), .026 + .012 * (i % 3), .0040, (0, 0, 0), 5, 6), worn=.6, sharp=12)
put("sliver", "dark", tube([[0, .030, .050], [0, .016, .043], [0, 0, .042], [0, -.016, .043], [0, -.030, .050]], [.0050, .0080, .0108, .0080, .0050], 12, 1.), rust=.04, worn=.6, sharp=50); put("sliver", "back", wrap(-.056, .036, .0128, 8, .82)); put("sliver", "chitin", fang((0, 0, -.058), (0, 0, -1), .050, .0122, (0, -.7, 0), 10, 14), worn=.5, sharp=80); ring("sliver", "dark", -.056, .0122, .010, .0030, worn=.6)

export(sys.argv[1] if len(sys.argv) > 1 else OUT)
