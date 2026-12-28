"""하겐이 벼려 주는 칼과 방패, 몬스터에게서 얻는 재료를 만든다.

/root/bv/bin/python art/guild/gear.py [출력.glb]   -> game/guild/models/gear.glb
자리와 정점 색은 arms.py와 같다. 손에 쥐는 자리가 원점이고 앞(+z)으로 뻗으며, 외날의 날은 아래(-y)를 본다.
long 장검, blue 푸른 쇠 칼, fang 송곳니 칼, scale 돌비늘 칼, kite 강철 방패, hide 트롤 가죽 방패, talon 비룡 송곳니 칼, drake 비룡 비늘 방패, rime 서리 칼, shell 서리 껍질 방패,
m_* 재료(z가 위): 고철, 가죽 조각, 송곳니, 돌비늘, 트롤 가죽, 목걸이. tongs 집게, maul 큰 망치, pull 풀무 손잡이.
"""
import os
import sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shapes import THINGS, bump, ease, export, fbm, grid, norm, plate, put, rivet, spin, stick, tube, turned, wrap

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/guild/models/gear.glb")
rng = np.random.default_rng(77)
def fang(root, way, long, r, bend, n=9, k=14):
    """휜 송곳니. bend 쪽으로 굽는다."""
    t = np.linspace(0, 1, k); way, bend = norm(np.asarray(way, float)), np.asarray(bend, float)
    line = np.asarray(root) + way * (t * long)[:, None] + bend * (long * .42 * t ** 2)[:, None]
    return tube(line, r * np.r_[.72, .92, (1 - t[2:]) ** .62 + .02], n, .82, np.cross(way, bend) + 1e-4, (4., 4.))


# ── 장검: 길고 곧은 양날. 끝으로 갈수록 가늘고, 칼막이가 날 쪽으로 살짝 숙었다 ──────────────────────────
z = np.r_[np.linspace(.050, .80, 46), np.linspace(.815, .945, 16)]; half = .0245 - .0095 * ((z - .05) / .75).clip(0, 1) - .001; half *= np.sqrt(np.clip(1 - ((z - .78) / .1655).clip(0) ** 1.5, .0004, 1)); thick = .0037 - .0015 * (z - .05) / .89
v, f, uv = plate(np.c_[z, half, -half, thick], lambda t: np.minimum(1, (1 - np.abs(2 * t - 1)) * 1.05 + .03), 21)
y, wide = np.abs(v[:, 1]), np.interp(v[:, 2], z, half); groove = 1 - ease(v[:, 2], .44, .52); v[:, 0] *= 1 - .55 * groove * np.exp(-(y / .0062) ** 4); v[:, 0] *= 1 + .16 * groove * bump(y, .0088, .0028)
put("long", "steel", (v, f, uv), rust=.0, worn=.9, sharp=24)
for s in (-1, 1):       # 칼막이: 끝이 벌어지고 꺾인 팔
    t = np.linspace(0, 1, 20); line = np.c_[0 * t, s * (.004 + .108 * t), .050 + .020 * t ** 2.2]; put("long", "steel", tube(line, .0085 - .0030 * t + .0042 * ease(t, .80, .97) - .003 * ease(t, .97, 1), 14, .78), rust=.03, worn=.7, sharp=45)
    put("long", "brass", tube(line[13:15] + [[0, 0, 0], [0, 0, 0]], .0078, 14, .82), worn=.6)
put("long", "steel", tube([[0, -.021, .050], [0, 0, .0505], [0, .021, .050]], [.0098, .0118, .0098], 14, 1.02), rust=.03, worn=.6, sharp=50)
v, f, uv = plate(np.c_[np.linspace(.050, .088, 8), .0265 - .006 * np.linspace(0, 1, 8) ** 2, -.0265 + .006 * np.linspace(0, 1, 8) ** 2, np.full(8, .0058)], lambda t: (1 - np.abs(2 * t - 1) ** 3) * .9 + .1, 11); v[:, 2] -= .020 * (np.abs(v[:, 1]) / .0265) ** 2 * (v[:, 2] > .06); put("long", "leather", (v, f, uv), sharp=50)   # 칼집 입구를 덮는 가죽 비막이
put("long", "red", wrap(-.060, .043, .0132, 12, .80)); [put("long", "brass", turned([(.0125, 0), (.0152, .001), (.0158, .003), (.0152, .005), (.0125, .006)], 20, (0, 0, h)), worn=.6) for h in (-.064, .040)]
a = np.linspace(0, 2 * np.pi, 41)[:-1]; prof = [(.0002, .0125), (.0085, .0125), (.0100, .0110), (.0165, .0095), (.0220, .0070), (.0238, .0030), (.0238, -.0030), (.0220, -.0070), (.0165, -.0095), (.0100, -.0110), (.0085, -.0125), (.0002, -.0125)]   # 바퀴 모양의 칼자루 끝
P = np.array([[(h, np.cos(b) * r, np.sin(b) * r - .087) for b in a] for r, h in prof]); U = np.stack([np.repeat(np.linspace(0, .5, 41)[None], len(prof), 0), np.repeat(np.linspace(0, .2, len(prof))[:, None], 41, 1)], -1); put("long", "steel", grid(P, U, True), rust=.02, worn=.75, sharp=35)
for s in (-1, 1): put("long", "brass", turned([(.0082, 0), (.0080, .0012), (.0055, .0022), (.0002, .0026)], 20, (s * .0123, 0, -.087), (s, 0, 0)), worn=.6)
put("long", "steel", turned([(.004, -.008), (.0055, -.004), (.004, 0)], 10, (0, 0, -.110)), worn=.5)

# ── 푸른 쇠 칼: 장검과 같은 틀에 지하의 푸른 쇠를 벼렸다. 골을 따라 빛이 흐르고, 칼막이 가운데에 돌 조각이 박혔다 ──────────
for q in THINGS["long"]: put("blue", {"steel": "azure", "red": "back"}.get(q[0], q[0]), (q[1].copy(), q[2], q[3]), rust=q[4], worn=q[5] * .7, sharp=q[6])
for s in (-1, 1):
    zz = np.linspace(.100, .500, 26); put("blue", "rune", tube(np.c_[np.full(26, s * .0019), .0011 * np.sin(zz * 55), zz], np.interp(zz, [.10, .13, .42, .50], [.0004, .0017, .0014, .0003]), 6, .7), sharp=70)
    put("blue", "rune", turned([(.0092, 0), (.0080, .0030), (.0040, .0048), (.0002, .0052)], 6, (s * .0112, 0, .052), (s, 0, 0)), sharp=10)

# ── 송곳니 칼: 가볍게 휜 외날. 늑대의 송곳니를 자루 끝과 칼막이에 박았다 ─────────────────────────────
z = np.linspace(.046, .775, 74); t = (z - z[0]) / (z[-1] - z[0]); arc = .070 * t ** 2.1; w = .036 + .010 * ease(t, .15, .74); tip = ease(t, .76, 1.) ** 1.3
back = arc + .015 - .010 * bump(t, .80, .10) * 0 + .004 * tip; edge = arc + .015 - w * (1 - tip * .985)
v, f, uv = plate(np.c_[z, back, edge, .0034 - .0014 * t], lambda t: np.where(t < .55, 1 - .0 * t, 1 - (t - .55) / .45 * .96), 19)
part = (np.interp(v[:, 2], z, back) - v[:, 1]) / np.maximum(np.interp(v[:, 2], z, back - edge), 1e-4); L = (v[:, 2] - z[0]) / (z[-1] - z[0]); v[:, 0] *= 1 - .52 * (1 - ease(L, .62, .72)) * np.exp(-((part - .20) / .085) ** 4)
put("fang", "steel", (v, f, uv), rust=.02, worn=.95, sharp=26)
put("fang", "iron", tube([[0, .060, .036], [0, .048, .045], [0, .028, .050], [0, 0, .050], [0, -.028, .050], [0, -.048, .055], [0, -.060, .064]], [.0050, .0066, .0076, .0100, .0076, .0066, .0050], 14, 1.0), rust=.08, worn=.6, sharp=60); 
for c, d in (((0, .058, .037), (0, .75, -.66)), ((0, -.058, .062), (0, -.8, .6))): put("fang", "bone", fang(c, d, .046, .0068, (0, 0, .5 * np.sign(d[2])), 11), worn=.5, sharp=80); put("fang", "brass", turned([(.0072, -.004), (.0086, -.002), (.0086, .003), (.0074, .005)], 14, c, d), worn=.6)
for s in (-1, 1): put("fang", "bone", fang((s * .0085, .006, .047), (s * .30, 0, 1), .052, .0062, (0, .35, 0)), worn=.5, sharp=80); put("fang", "leather", tube([[s * .0085, .006 - .012, .052], [s * .0150, .006, .054], [s * .0085, .006 + .012, .052]], .0024, 7), sharp=80)
put("fang", "leather", wrap(-.066, .042, .0134, 9, .82)); q = np.linspace(0, 1, 90); turn = q * 2 * np.pi * 9; put("fang", "brass", tube(np.c_[.0110 * np.cos(turn) * 1.02, .0134 * np.sin(turn), -.066 + .108 * q][:, [1, 0, 2]] * [1.02, 1.02, 1], .0011, 5), worn=.6, sharp=80)
put("fang", "iron", turned([(.0132, 0), (.0160, -.004), (.0165, -.013), (.0130, -.020), (.0085, -.022)], 18, (0, 0, -.066)), rust=.08, worn=.6); put("fang", "bone", fang((0, .001, -.080), (0, .12, -1), .062, .0115, (0, -.55, 0), 13, 18), worn=.6, sharp=80)

# ── 돌비늘 칼: 넓고 무거운 검은 쇠. 바위등의 비늘을 등줄기에 물렸다 ───────────────────────────────
z = np.r_[np.linspace(.055, .74, 58), np.linspace(.75, .905, 18)]; t = (z - .055) / .85; half = .034 + .007 * ease(t, .1, .82) - .010 * bump(t, .06, .05); half *= np.clip(1 - ((z - .775) / .1315).clip(0) ** 1.25, .004, 1)
chip = np.array([(.23, .012, .0035), (.41, .008, .0025), (.52, .016, .0045), (.67, .010, .003), (.34, .006, .002)]); up, down = half.copy(), half.copy()
for c, w, h in chip: up -= h * np.maximum(0, 1 - np.abs(z - c) / w); down -= h * np.maximum(0, 1 - np.abs(z - c - .07) / w)
v, f, uv = plate(np.c_[z, up, -down, .0050 - .0014 * t], lambda t: np.minimum(1, (1 - np.abs(2 * t - 1)) * 1.9 + .03), 23); wide = np.interp(v[:, 2], z, half); mid = np.abs(v[:, 1]) / wide
v[:, 0] += np.sign(v[:, 0]) * (.0007 * fbm(v * [0, 1, 1], 34) * (mid < .75)); v[:, 0] *= 1 - .35 * (1 - ease(v[:, 2], .60, .66)) * (mid < .50); put("scale", "dark", (v, f, uv), rust=.06, worn=.55, sharp=22)
for s in (-1, 1):
    for i in range(11):      # 겹쳐 물린 비늘. 끝이 칼끝을 본다
        c = .090 + i * .0475; long, w = .046 - .0007 * i, .0205 - .0004 * i; a, b = np.meshgrid(np.linspace(0, 1, 11), np.linspace(-1, 1, 11), indexing="ij"); out = np.where(a < .35, np.sqrt(np.clip(a / .35, .04, 1)), (1 - ((a - .35) / .65) ** 1.7)) ** .8
        yy = b * w * np.maximum(out, .02); zz = c + (a - .35) * long * 1.35; h = .0034 + .0040 * (1 - b ** 2) * np.maximum(out, 0) ** .5 + .0026 * a + rng.uniform(-.0004, .0006); P = np.stack([s * h, yy + rng.uniform(-.0008, .0008), zz], -1); P += .0010 * fbm(P.reshape(-1, 3) + i * 3.1, 55).reshape(*P.shape[:2], 1) * [s, .4, .4]
        U = np.stack([yy * 9 + i * .37, zz * 9], -1); v, f, uv = grid(P, U, False); put("scale", "stone", (v, f, uv), worn=.2, sharp=38)
    for h in (.079, .640): put("scale", "iron", tube([[s * .0050, -.0265, h], [s * .0078, 0, h], [s * .0050, .0265, h]], .0040, 8, .8, (0, 0, 1)), rust=.2, worn=.6)
block = np.array([(-.074, .0095), (-.070, .0125), (-.040, .0118), (-.022, .0150), (.022, .0150), (.040, .0118), (.070, .0125), (.074, .0095)]); put("scale", "dark", tube(np.c_[0 * block[:, 0], block[:, 0], np.full(8, .050)], block[:, 1], 8, .85, (1, 0, 0), (5., 5.), lambda a: 1 / np.maximum(np.abs(np.cos(a)), np.abs(np.sin(a)))), rust=.10, worn=.6, sharp=30)
for s in (-1, 1): put("scale", "bone", fang((0, s * .074, .050), (0, s, .15), .040, .0098, (0, 0, .7), 12), worn=.5, sharp=80)
put("scale", "hide", wrap(-.070, .040, .0148, 7, .84)); P = lambda q: (q.reshape(-1, 3) * (1 + .10 * fbm(q.reshape(-1, 3), 45))[:, None]).reshape(q.shape)
m = np.linspace(-np.pi / 2, np.pi / 2, 15); v, f, uv = stick(.0225 * np.sin(m), .0235 * np.cos(m) + .0004, 20, .85, P, (6., 6.)); put("scale", "stone", (v + [0, 0, -.094], f, uv), worn=.3, sharp=45)
for i in range(4):
    a = i * np.pi / 2 + .5; q = np.linspace(-.25, 2.35, 11); put("scale", "dark", tube(np.c_[np.sin(q + .55) * np.cos(a) * .0232, np.sin(q + .55) * np.sin(a) * .0262, -.094 + .0250 * np.cos(q + .55)], .0032 - .0008 * np.linspace(0, 1, 11), 7), rust=.12, worn=.6, sharp=70)
put("scale", "dark", turned([(.0140, .004), (.0165, .001), (.0160, -.004), (.0120, -.007)], 16, (0, 0, -.070)), rust=.1, worn=.5)

# ── 비룡 송곳니 칼: 송곳니를 통째로 갈아 만든 휜 날. 날 쪽에는 쇠를 물리고, 칼막이는 발톱 둘, 자루에는 비늘 가죽을 감았다 ────────
z = np.r_[np.linspace(.050, .74, 60), np.linspace(.752, .895, 18)]; t = (z - .050) / .845; arc = -.050 * np.sin(np.pi * t * .92) + .062 * t ** 2.4; w = .052 - .018 * t; tip = ease(t, .74, 1.) ** 1.25
back = arc + .022 - .004 * t; edge = back - w * (1 - tip * .985); jag = .0022 * np.maximum(0, np.sin(z * 118)) * (1 - ease(t, .55, .8))
v, f, uv = plate(np.c_[z, back + jag, edge + .010 * (1 - tip), .0092 - .0052 * t], lambda t: np.sqrt(np.clip(1 - (2 * t - .84).clip(-1, 1) ** 2 * .82, .02, 1)), 19)
v[:, 0] += np.sign(v[:, 0]) * .0007 * fbm(v * [0, 1, .28], 62); part = (np.interp(v[:, 2], z, back) - v[:, 1]) / np.interp(v[:, 2], z, w); v[:, 0] *= 1 - .42 * np.exp(-((part - .30) / .06) ** 2) * (1 - ease((v[:, 2] - .05) / .845, .50, .66))
put("talon", "bone", (v, f, uv), worn=.55, sharp=44)
v, f, uv = plate(np.c_[z[:-2], (edge + .0165 * (1 - tip))[:-2], edge[:-2], (.0066 - .0036 * t)[:-2]], lambda t: 1 - .94 * t, 9); v[:, 0] += .0004 * np.sign(v[:, 0]) * (fbm(v * [0, 1, 1], 70) > .1); put("talon", "steel", (v, f, uv), rust=.0, worn=.95, sharp=30)
for h in (.092, .150, .208): k = int(np.argmin(abs(z - h))); [rivet("talon", (s * .0083, edge[k] + .0215, h), (s, 0, 0), .0032, "brass", worn=.7) for s in (-1, 1)]
put("talon", "dark", tube([[0, .036, .044], [0, .018, .049], [0, -.008, .050], [0, -.034, .047]], [.0098, .0135, .0135, .0098], 12, 1.0), rust=.05, worn=.6, sharp=50)
for c, d, b in (((0, .030, .046), (0, 1, .25), (0, -.1, .75)), ((0, -.028, .048), (0, -1, .35), (0, .1, .7))): put("talon", "horn", fang(c, d, .072, .0112, b, 11, 16), worn=.4, sharp=80); put("talon", "brass", turned([(.0110, -.004), (.0128, -.002), (.0128, .003), (.0106, .005)], 16, tuple(np.asarray(c) + norm(np.asarray(d, float)) * .010), norm(np.asarray(d, float))), worn=.6)
put("talon", "drake", wrap(-.070, .040, .0142, 8, .82)); put("talon", "dark", turned([(.0132, .004), (.0160, .000), (.0158, -.006), (.0122, -.010)], 18, (0, 0, -.068)), rust=.05, worn=.6); put("talon", "horn", fang((0, .001, -.076), (0, .15, -1), .058, .0128, (0, -.6, 0), 13, 18), worn=.4, sharp=80)

# ── 서리 칼: 서리지네의 독턱을 통째로 자루에 물렸다. 검은 껍질의 등에 마디가 지고, 안쪽으로 휜 날은 얼음처럼 비친다 ──────────────
z = np.r_[np.linspace(.050, .74, 74), np.linspace(.750, .890, 20)]; t = (z - .050) / .84; arc = .046 * np.sin(np.pi * t ** .85) - .058 * t ** 2.6; w = .050 - .012 * t + .008 * bump(t, .16, .10); tip = ease(t, .70, 1.) ** 1.35
knot = sum(bump(z, h, .011) for h in np.linspace(.115, .640, 8)); back = arc + .020 + .0042 * knot; edge = arc + .020 - w * (1 - tip * .985); saw = .0034 * np.abs(((z * 34) % 1) - .5) * 2 * (1 - ease(t, .60, .82)) * ease(t, .06, .12); cut = back - (back - edge) * .52
v, f, uv = plate(np.c_[z, back, cut - .006 * (1 - tip), (.0098 - .0060 * t) * (1 + .22 * knot)], lambda t: np.sqrt(np.clip(1 - (2 * t - .92).clip(-1, 1) ** 2 * .90, .02, 1)), 19); v[:, 0] += np.sign(v[:, 0]) * .0008 * fbm(v * [0, 1, .5], 70)
put("rime", "chitin", (v, f, uv), worn=.35, sharp=44)
v, f, uv = plate(np.c_[z[:-1], (cut + .004 * (1 - tip))[:-1], (edge + saw)[:-1], (.0066 - .0038 * t)[:-1]], lambda t: 1 - .95 * t ** .8, 13); v[:, 0] += np.sign(v[:, 0]) * .0007 * np.maximum(0, fbm(v * [0, 1, 1], 48)); put("rime", "frost", (v, f, uv), worn=.8, sharp=24)
for i, h in enumerate(np.linspace(.115, .640, 8)):      # 등의 마디마다 돋은 가시
    k = int(np.argmin(abs(z - h))); put("rime", "chitin", fang((0, back[k] - .004, h), (0, 1, .55), .026 - .0014 * i, .0066 - .0003 * i, (0, 0, .7), 8, 9), worn=.5, sharp=80)
for i in range(7):      # 칼막이에서 날로 자라난 얼음
    b = i * 2.4; put("rime", "frost", fang((.0085 * np.cos(b), -.006 + .022 * np.sin(b), .048), (.18 * np.cos(b), .25 * np.sin(b), 1), .045 + .022 * (i % 3), .0052, (0, 0, 0), 5, 6), worn=.6, sharp=12)
put("rime", "dark", tube([[0, .044, .058], [0, .026, .049], [0, 0, .047], [0, -.026, .049], [0, -.044, .058]], [.0072, .0108, .0142, .0108, .0072], 12, 1.0), rust=.04, worn=.6, sharp=50)
for s in (-1, 1): put("rime", "chitin", fang((0, s * .036, .053), (0, s, .55), .060, .0092, (0, -s * .25, .75), 10, 14), worn=.45, sharp=80)
put("rime", "back", wrap(-.068, .040, .0138, 10, .82)); put("rime", "dark", turned([(.0130, .004), (.0162, .000), (.0162, -.007), (.0120, -.012)], 18, (0, 0, -.066)), rust=.04, worn=.6); put("rime", "frost", fang((0, 0, -.074), (0, .05, -1), .040, .0112, (0, 0, 0), 6, 7), worn=.6, sharp=12)

# ── 방패 둘. 앞면이 +z ────────────────────────────────────────────────────────────


def facing(part, way):
    """한 겹짜리 판의 겉이 앞(1)이나 뒤(-1)를 보게 한다."""
    v, f, uv = part; q = v[f]; z = np.cross(q[:, 2] - q[:, 0], q[:, 3] - q[:, 1])[:, 2].sum(); return (v, f, uv) if z * way > 0 else (v, f[:, ::-1], uv[:, ::-1])


def straps(thing, z0, span=.112, tilt=0.):
    """뒤의 손잡이와 팔을 꿰는 띠."""
    t = np.linspace(-1, 1, 33); bowed = -.044 * np.clip((1 - np.abs(t)) / .30, 0, 1) ** .55; put(thing, "leather", tube(np.c_[0 * t + tilt * t, t * span, z0 + bowed], .0118 + .0010 * np.cos(t * 60) * (np.abs(t) < .66), 14, 1.15, (1, 0, 0), (8., 8.)), sharp=70)
    for s in (-1, 1): v, f, uv = plate(np.c_[np.linspace(-.024, .024, 7), np.full(7, .017), np.full(7, -.017), np.full(7, .0022)], lambda t: np.full(len(t), 1.), 5); put(thing, "iron", (v[:, [2, 1, 0]] + [tilt * s, s * (span + .004), z0 - .003], f, uv), rust=.15, worn=.5, sharp=35); [rivet(thing, (tilt * s + x, s * (span + .004), z0 - .005), (0, 0, -1), .0042, rust=.2, worn=.6) for x in (-.016, .016)]


def face(shape_half, top, bottom, bend, thick, n=33, m=45):
    """위에서 아래로 내려가며 폭이 바뀌는 판. bend는 좌우로 휜 반지름."""
    y = np.linspace(top, bottom, m); u = np.linspace(-1, 1, n); X = u[None] * shape_half(y)[:, None]; Y = np.repeat(y[:, None], n, 1); Z = -(X ** 2) / (2 * bend) - .10 * (Y - .02) ** 2; return X, Y, Z


# 강철 방패: 위가 넓고 아래가 뾰족한 판. 가운데가 접힌 듯 솟고 놋쇠 띠를 둘렀다
half_w = lambda y: .205 * np.sqrt(np.clip(1 - ((.10 - y) / .425).clip(0, 1) ** 2.1, 0, 1)) * (1 - .10 * ((y - .10) / .17).clip(0, 1) ** 2) + .0006
X, Y, Z = face(half_w, .245, -.325, .36, .003); Y = Y + .028 * (1 - (X / .205) ** 2) * ease(Y, .10, .245) - .020 * np.exp(-((np.abs(X) - .11) / .05) ** 2) * ease(Y, .16, .245)
ridge = .016 * np.exp(-np.abs(X) / .020); H = Z + ridge + .0009 * fbm(np.stack([X, Y, 0 * X], -1).reshape(-1, 3), 13).reshape(X.shape); U = np.stack([X, Y], -1) * 3
put("kite", "steel", facing(grid(np.stack([X, Y, H], -1), U, False), 1), rust=.03, worn=.75, sharp=60, sheet=True)
v, f, uv = grid(np.stack([X, Y, H - .0030], -1), U, False); put("kite", "back", facing((v, f, uv), -1), sharp=60, sheet=True)
P = np.stack([X, Y, H], -1); rim = np.r_[P[:, 0], P[-1, 1:], P[::-1, -1][1:], P[0, ::-1][1:]]; rim = rim[np.r_[True, np.linalg.norm(np.diff(rim, axis=0), axis=1) > 1e-4]]; put("kite", "steel", tube(rim - [0, 0, .0015], .0062, 9, 1.0, (0, 0, 1)), rust=.06, worn=.8, sharp=70)
long = np.r_[0, np.cumsum(np.linalg.norm(np.diff(rim, axis=0), axis=1))]; mid = P[20, 16]
for s in np.linspace(0, long[-1], 31)[:-1]:
    q = np.array([np.interp(s, long, rim[:, k]) for k in range(3)]); c = q + norm(np.array([0, -.02, q[2]]) - q) * .017; k = np.argmin(((P[..., :2] - c[:2]) ** 2).sum(-1)); c[2] = H.ravel()[k] + .0005; rivet("kite", c, (0, 0, 1), .0050, "brass", worn=.7); rivet("kite", c - [0, 0, .0040], (0, 0, -1), .0034, "iron", rust=.2)
line = lambda x, y: np.array([x, y, H.ravel()[np.argmin(((P[..., 0] - x) ** 2 + (P[..., 1] - y) ** 2).ravel())]])
for pts in ([line(0, y) + [0, 0, .001] for y in np.linspace(.060, -.318, 20)], [line(x, .060 + .62 * np.abs(x)) + [0, 0, .0045] for x in np.linspace(-.198, .200, 41)]):      # 놋쇠 띠
    pts = np.array(pts); put("kite", "brass", tube(pts, .0125, 10, .24, (0, 0, 1), (5., 5.), lambda a: 1 / (np.abs(np.cos(a)) ** 5 + np.abs(np.sin(a)) ** 5) ** .2), worn=.7, sharp=40)
prof = [(.052, 0), (.050, .004), (.043, .006), (.041, .010), (.034, .026), (.020, .038), (.009, .043), (.006, .050), (.0002, .054)]; put("kite", "steel", turned(prof, 28, (0, .060, .013)), rust=.02, worn=.85, sharp=30); [rivet("kite", (np.cos(a) * .0465, .060 + np.sin(a) * .0465, .017), (0, 0, 1), .0040, "brass", worn=.7) for a in np.arange(8) * np.pi / 4]
straps("kite", -.0070, .108)
t = np.linspace(-1, 1, 25); put("kite", "leather", tube(np.c_[-.085 + .0 * t, t * .085, -.016 - .050 * np.sqrt(np.clip(1 - t ** 2, 0, 1)) ** .8], .015, 10, .22, (0, 0, 1), (8., 8.)), sharp=60)

# 비룡 비늘 방패: 강철 방패의 틀에 비늘을 기와처럼 겹쳐 덮었다. 가운데에 발톱이 솟았다
half_v = lambda y: half_w((y + .010) * .97) * 1.03
X, Y, Z = face(half_v, .250, -.3445, .30, .003); Y = Y + .022 * (1 - (X / .21) ** 2) * ease(Y, .10, .25); H = Z + .012 * np.exp(-np.abs(X) / .05); U = np.stack([X, Y], -1) * 3
put("drake", "dark", facing(grid(np.stack([X, Y, H - .001], -1), U, False), 1), rust=.05, worn=.4, sharp=60, sheet=True); put("drake", "back", facing(grid(np.stack([X, Y, H - .0046], -1), U, False), -1), sharp=60, sheet=True)
P = np.stack([X, Y, H], -1); rim = np.r_[P[:, 0], P[-1, 1:], P[::-1, -1][1:], P[0, ::-1][1:]]; rim = rim[np.r_[True, np.linalg.norm(np.diff(rim, axis=0), axis=1) > 1e-4]]; put("drake", "dark", tube(rim + [0, 0, .001], .0088, 9, 1.0, (0, 0, 1)), rust=.05, worn=.8, sharp=60)
high = lambda x, y: -(x ** 2) / .60 - .10 * (y - .02) ** 2 + .012 * np.exp(-np.abs(x) / .05); seed = np.random.default_rng(21)
for row in range(16):        # 아래에서 위로 덮어 올라간다
    y0 = -.300 + row * .0385; wide = .047 - .0004 * row
    for k in range(-5, 6):
        x0 = (k + .5 * (row % 2)) * wide * .93; room = float(half_v(np.array([y0]))[0]) - .008
        if abs(x0) > room - .004 or y0 > .262: continue
        a, b = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-1, 1, 9), indexing="ij"); out = np.where(a < .45, 1 - .10 * (1 - a / .45), np.sqrt(np.clip(1 - ((a - .45) / .56) ** 2.1, .0, 1))); long = .066 * seed.uniform(.94, 1.08); size = seed.uniform(.94, 1.04)
        xx = np.clip(x0 + b * wide * .56 * size * np.maximum(out, .03), -room - .006, room + .006); yy = y0 + .030 - a * long; room2 = np.maximum(half_v(np.clip(yy, -.3445, .25)) - .006, .002); xx = np.clip(xx, -room2, room2); yy = np.clip(yy, -.336, .262); base = high(xx, yy)
        zz = base + .0015 + .0085 * a + .0052 * (1 - b ** 2) * np.maximum(out, 0) ** .5 + .0030 * np.exp(-(b / .14) ** 2) * (1 - a * .5); Q = np.stack([xx, yy, zz], -1); Q[..., 2] += .0006 * fbm(Q.reshape(-1, 3) + row, 90).reshape(xx.shape)
        put("drake", "drake", facing(grid(Q, np.stack([xx * 7 + row * .31, yy * 7 + k * .17], -1), False), 1), worn=.25 + .5 * seed.random(), sharp=70, sheet=True)
        edge = np.r_[Q[:, 0], Q[-1, 1:-1], Q[::-1, -1]]; low = edge - [0, 0, .0036]; put("drake", "drake", facing(grid(np.stack([edge, low]), np.stack([np.stack([edge[:, 0] * 7, edge[:, 1] * 7], -1)] * 2), False), 1), worn=.5, sharp=70, sheet=True)
put("drake", "dark", turned([(.050, 0), (.047, .006), (.038, .012), (.026, .022), (.021, .026)], 24, (0, .055, high(0, .055) + .010)), rust=.05, worn=.75, sharp=35); put("drake", "horn", fang((0, .055, high(0, .055) + .030), (0, .05, 1), .082, .0215, (0, -.55, 0), 13, 18), worn=.4, sharp=80)
for i in range(6): b = i * np.pi / 3 + .3; rivet("drake", (np.cos(b) * .043, .055 + np.sin(b) * .043, high(0, .055) + .0175), (0, 0, 1), .0050, "brass", worn=.7)
straps("drake", -.0085, .108)

# 트롤 가죽 방패: 둥근 널에 가죽을 씌워 뒤로 젖히고 힘줄로 꿰맸다. 앞에는 쇠 혹과 뿔
R = .318; dome = lambda r: -.060 * (r / R) ** 2; a = np.linspace(0, 2 * np.pi, 97); r = np.r_[np.linspace(.02, R - .012, 22), R - .004, R + .002]; wob = lambda b: 1 + .006 * np.sin(3 * b + 1) + .004 * np.sin(7 * b)
P = np.array([[(np.cos(b) * q * wob(b), np.sin(b) * q * wob(b), dome(q) + .010 - .010 * ease(q, R - .014, R + .002)) for b in a[:-1]] for q in r]); n3 = P.reshape(-1, 3); fold = fbm(n3 * [1, 1, 0], 7) * .0050 + fbm(n3 * [1, 1, 0] + 3, 26) * .0016 + .0035 * np.sin(np.arctan2(n3[:, 1], n3[:, 0]) * 24 + 3 * fbm(n3, 5)) * ease(np.hypot(n3[:, 0], n3[:, 1]), .20, R); P = (n3 + np.c_[0 * fold, 0 * fold, fold]).reshape(P.shape)
U = np.stack([np.concatenate([P[..., 0], P[:, :1, 0]], 1), np.concatenate([P[..., 1], P[:, :1, 1]], 1)], -1) * 2.4; put("hide", "hide", facing(grid(P, U, True), 1), worn=.2, sharp=80, sheet=True)
last = P[-1]; lap = [last]; inner = .040 + .013 * np.sin(np.arange(96) * 5 * np.pi / 96 * 2 + 1) + .010 * rng.random(96)
for k, (dr, dz) in enumerate(((-.001, -.010), (-.010, -.016), (-.45, -.0145), (-1., -.012))): d = norm(last * [1, 1, 0]); amount = np.full(96, -dr) if k < 2 else inner * -dr; q = last - d * amount[:, None]; q[:, 2] = dome(np.hypot(q[:, 0], q[:, 1])) + dz + .004 + .0016 * np.sin(np.arange(96) * 1.9); lap.append(q)
P = np.array(lap); U = np.stack([np.repeat((a * R * 2.4)[None], 5, 0), np.repeat(np.linspace(0, .16, 5)[:, None], 97, 1)], -1); put("hide", "hide", facing(grid(P, U, True), -1), worn=.1, sharp=80, sheet=True)
edges = np.linspace(-R + .012, R - .012, 6)
for i in range(5):           # 뒤에서 보이는 널
    x = np.linspace(edges[i] + .001, edges[i + 1] - .001, 6); rows = []
    for s in np.linspace(-1, 1, 21): yy = s * np.sqrt(np.maximum((R - .010) ** 2 - x ** 2, 1e-6)); rows.append(np.c_[x, yy, dome(np.hypot(x, yy)) - .004 - .0015 * np.abs(np.linspace(-1, 1, 6)) ** 6 * -1])
    P = np.array(rows); v, f, uv = grid(P, P[..., :2] * 3.1 + i * .43, False); v[:, 2] += .0012 * fbm(v * [4, 1, 1], 14); put("hide", "wood", facing((v, f, uv), -1), worn=.1, sharp=45, sheet=True)
for i in range(32):          # 가장자리를 꿴 힘줄
    b0, b1 = i * np.pi / 16, (i + .55) * np.pi / 16; r0, r1 = R - .004, R - .034; q = np.array([(np.cos(b0) * r0, np.sin(b0) * r0, dome(r0) - .0135), (np.cos((b0 + b1) / 2) * (r0 + r1) / 2, np.sin((b0 + b1) / 2) * (r0 + r1) / 2, dome(r0) - .0165), (np.cos(b1) * r1, np.sin(b1) * r1, dome(r1) - .0105)]); put("hide", "rope", tube(q, .0026, 6, 1., (0, 0, 1)), sharp=80)
for i in range(48):          # 앞면의 바늘땀
    b0, b1 = i * np.pi / 24, (i + .5) * np.pi / 24; q = np.array([(np.cos(b) * (R - .026), np.sin(b) * (R - .026), dome(R - .026) + h) for b, h in ((b0, .008), ((b0 + b1) / 2, .0145), (b1, .008))]); put("hide", "rope", tube(q, .0024, 6, 1., (0, 0, 1)), sharp=80)
prof = [(.086, .0), (.085, .005), (.070, .008), (.064, .012), (.050, .034), (.030, .048), (.012, .054), (.0002, .055)]; v, f, uv = turned(prof, 30, (0, 0, .008)); v[:, 2] += .0012 * fbm(v, 22); put("hide", "dark", (v, f, uv), rust=.16, worn=.6, sharp=32)
for i in range(6): b = i * np.pi / 3 + .3; rivet("hide", (np.cos(b) * .078, np.sin(b) * .078, .0145), (0, 0, 1), .0062, "iron", rust=.2, worn=.6)
for i in range(5):           # 앞으로 솟은 뿔
    b = i * 2 * np.pi / 5 + .55; c = np.array([np.cos(b) * .205, np.sin(b) * .205, dome(.205) + .008]); out = np.array([np.cos(b), np.sin(b), 0]); put("hide", "bone", fang(c, out * .35 + [0, 0, 1], .088, .0190, -out * .8, 14, 16), worn=.4, sharp=80); put("hide", "dark", turned([(.026, -.002), (.0255, .004), (.019, .009), (.017, .010)], 16, c, out * .35 + [0, 0, 1]), rust=.2, worn=.5, sharp=40)
for y in (-.15, .15): x = np.linspace(-.27, .27, 21); put("hide", "wood", tube(np.c_[x, np.full(21, y), [dome(np.hypot(q, y)) - .012 for q in x]], .015, 8, .55, (0, 0, 1), (3., 3.)), sharp=50)
straps("hide", -.0150, .118)

# 서리 껍질 방패: 서리지네의 등껍질 다섯 장을 위에서 아래로 겹쳤다. 옆으로 다리 밑동의 가시가 뻗고, 겹친 틈마다 서리가 자란다
side = lambda y: np.interp(y, [-.33, -.30, -.24, -.16, -.06, .06, .15, .21, .245, .262], [.004, .040, .088, .138, .178, .200, .198, .176, .128, .050])      # 위는 둥글고 아래로 뾰족한 테
for i in range(5):
    y0 = .235 - i * .102; a, b = np.meshgrid(np.linspace(-1, 1, 41), np.linspace(0, 1, 15), indexing="ij"); peak = 1 - np.abs(a) ** 1.7; Y = y0 + (.026 if i == 0 else -.012) * peak * (1 - b) - (.128 + .010 * (i == 4)) * b - .036 * peak * b; X = a * side(Y) * (1 + .035 * b ** 2)
    H = .046 - 1.55 * X ** 2 - .42 * (Y - .02) ** 2 + .016 * b ** 1.5 - .0055 * bump(b, .16, .12) + .0065 * bump(a, 0, .06) + .0042 * bump(np.abs(a), .46, .07) * b - .0030 * np.abs(np.sin(b * 9)) * (np.abs(a) > .5); P = np.stack([X, Y, H], -1)
    P[..., 2] += .0030 * fbm(P.reshape(-1, 3) * [1, 1, 0] + i, 20).reshape(a.shape) + .0011 * fbm(P.reshape(-1, 3) * [1, 1, 0] + i, 75).reshape(a.shape); U = np.stack([X * 4 + i * .4, Y * 4], -1); put("shell", "husk", facing(grid(P, U, False), 1), worn=.5, sharp=70, sheet=True)
    low = P - [0, 0, .0075]; put("shell", "husk", facing(grid(low, U, False), -1), worn=.1, sharp=70, sheet=True); ring = np.r_[P[::-1, 0], P[0, 1:], P[1:, -1], P[-1, ::-1][1:]]; put("shell", "husk", tube(ring - [0, 0, .0037], .0044, 6, 1., (0, 0, 1)), worn=1., sharp=70)
    for s in (-1, 1): e = P[-1 if s > 0 else 0, 9]; put("shell", "husk", fang(e - [s * .014, 0, .003], (s, -.30, .05), .058 - .006 * abs(i - 1), .0135, (0, -.75, .05), 10, 14), worn=.8, sharp=80)
    for k in range(0 if i == 4 else 11):      # 겹친 틈에서 자란 서리. 한쪽으로 몰려 있다
        n = int(np.clip(rng.normal((9, 30, 14, 27)[i], 4.5), 1, 39)); q = P[n, 14]; put("shell", "frost", fang(q + [0, .004, -.003], (rng.normal(0, .5), -1, rng.uniform(.0, .5)), rng.uniform(.008, .034) * np.exp(-((k - 5) / 5) ** 2), rng.uniform(.0040, .0085), (0, 0, 0), 5, 5), worn=.6, sharp=12)
back_ = np.stack(np.meshgrid(np.linspace(-.085, .085, 9), np.linspace(-.215, .215, 17), indexing="ij"), -1); P = np.stack([back_[..., 0], back_[..., 1], -.020 - .10 * back_[..., 1] ** 2 - .4 * back_[..., 0] ** 2], -1); put("shell", "back", facing(grid(P, back_ * 3, False), -1), worn=.1, sharp=80, sheet=True)
for y in (-.13, .13): x = np.linspace(-.17, .17, 15); put("shell", "dark", tube(np.c_[x, np.full(15, y), -.022 - .5 * x ** 2 - .10 * y * y], .0085, 8, .6, (0, 0, 1)), rust=.05, worn=.5, sharp=50)
straps("shell", -.0250, .104)

# ── 재료. 바닥에 놓인 모습이고 z가 위 ──────────────────────────────────────────────────
rng = np.random.default_rng(9)
for i, (x, y, turn, long, w) in enumerate(((0, 0, .3, .17, .036), (.035, .055, 1.5, .13, .030), (-.055, .030, 2.4, .11, .042), (.050, -.050, -.5, .12, .026), (-.030, -.060, .9, .10, .034))):      # 고철: 부러진 날과 못과 경첩
    q = np.linspace(-.5, .5, 14); e = .5 + .10 * rng.normal(0, 1, 14).cumsum() * .3; v, f, uv = plate(np.c_[q * long, np.full(14, w / 2) - .004 * rng.random(14), -w * np.clip(e, .25, .6) * ease(q, .5, .28), np.full(14, .0024)], lambda t: 1 - .8 * t ** 2, 7)
    v[:, 0] += .010 * np.sin(v[:, 2] * 22 + i) + .0012 * fbm(v, 30); c, s = np.cos(turn), np.sin(turn); v = np.c_[v[:, 2] * c - v[:, 1] * s + x, v[:, 2] * s + v[:, 1] * c + y, v[:, 0] + .012 + i * .0075]; put("m_scrap", "iron", (v, f, uv), rust=(.75, .5, .85, .6, .8)[i], worn=.3, sharp=35)
for i in range(6): b = rng.uniform(0, 6.28); c = np.array([rng.uniform(-.09, .09), rng.uniform(-.09, .09), .006]); d = np.array([np.cos(b), np.sin(b), rng.uniform(0, .25)]); v, f, u = stick([0, .003, .0035, .055, .068], [.0062, .0062, .0030, .0026, .0004], 6); put("m_scrap", "iron", (spin(v, d, c), f, u), rust=.7, worn=.3, sharp=40)


def outward(part, r):
    v, f, uv = part; q = v[f]; n = np.cross(q[:, 2] - q[:, 0], q[:, 3] - q[:, 1]); c = q.mean(1) - [0, 0, r]; return part if (n[:, 1:] * c[:, 1:]).sum() > 0 else (v, f[:, ::-1], uv[:, ::-1])


def roll(thing, stuff, long, r, turns, thick, bumpy, scale):
    """돌돌 만 가죽."""
    th = np.linspace(0, turns * 2 * np.pi, int(turns * 26)); rad = r * .25 + r * .75 * th / th[-1]; x = np.linspace(-long / 2, long / 2, 26); P = np.array([[(p, np.cos(b) * q, np.sin(b) * q + r) for b, q in zip(th, rad)] for p in x]); ragged = (th / th[-1]) ** 2 * .018; P[..., 0] += np.where(x[:, None] > 0, 1, -1) * (np.abs(x[:, None]) > long * .44) * ragged * np.sin(th * 2.3); q = P.reshape(-1, 3); P = (q + norm(np.c_[0 * q[:, 0], q[:, 1], q[:, 2] - r]) * (bumpy * fbm(q, 24))[:, None]).reshape(P.shape)
    s = np.r_[0, np.cumsum(rad[1:] * np.diff(th))]; U = np.stack([np.repeat(s[None], 26, 0), np.repeat(x[:, None], len(th), 1)], -1) * scale; v, f, uv = outward(grid(P, U, False), r); put(thing, stuff, (v, f, uv), worn=.2, sharp=80, sheet=True); inner = P - norm(P * [0, 1, 1] - [0, 0, r]) * thick; v, f, uv = outward(grid(inner, U, False), r); put(thing, stuff, (v, f[:, ::-1], uv[:, ::-1]), worn=.1, sharp=80, sheet=True)
    for s in (-1, 1): b = np.linspace(0, 2 * np.pi, 33); put(thing, "rope", tube(np.c_[np.full(33, s * long * .26) + .003 * np.sin(b), np.cos(b) * (r * 1.03 + .003), np.sin(b) * (r * 1.03 + .003) + r], .0036, 7), sharp=80)


roll("m_leather", "leather", .22, .036, 2.6, .0025, .0012, 5.)
roll("m_hide", "hide", .42, .082, 2.3, .010, .0060, 2.4)
for i, (x, y, b) in enumerate(((0, 0, .4), (.022, .012, 1.2), (-.020, .018, -.5))): d = np.array([np.cos(b), np.sin(b), .05]); put("m_fang", "bone", fang((x - d[0] * .03, y - d[1] * .03, .009), d, .066, .0092, (-d[1] * 1., d[0] * 1., 0), 14, 20), worn=.6, sharp=80)
for i, (x, y, b, s) in enumerate(((0, 0, .3, 1.), (.045, .020, 1.7, .72))):     # 돌비늘
    a, e = np.meshgrid(np.linspace(0, 1, 19), np.linspace(-1, 1, 19), indexing="ij"); out = np.where(a < .35, np.sqrt(np.clip(a / .35, .03, 1)), 1 - ((a - .35) / .65) ** 1.8) ** .8; X, Y = (a - .4) * .115 * s, e * .040 * s * np.maximum(out, .03)
    Z = .006 + .016 * s * (1 - e ** 2) * np.sin(np.pi * np.clip(a * .8 + .15, 0, 1)) + .012 * i; Q = np.stack([X, Y, Z], -1); Q += .0030 * fbm(Q.reshape(-1, 3) + i, 40).reshape(19, 19, 1); c, q = np.cos(b), np.sin(b); T = np.stack([Q[..., 0] * c - Q[..., 1] * q + x, Q[..., 0] * q + Q[..., 1] * c + y, Q[..., 2]], -1); U = np.stack([X, Y], -1) * 7; put("m_scale", "stone", grid(T, U, False), worn=.2, sharp=40); T = T.copy(); T[..., 2] = .001 + .012 * i; v, f, uv = grid(T, U, False); put("m_scale", "stone", (v, f[:, ::-1], uv[:, ::-1]), sharp=40)
for q in [q for q in THINGS["drake"] if q[0] == "drake"][60:66]:      # 비룡의 비늘 몇 장
    p = q[1] - q[1].mean(0); i = len(THINGS.get("m_drake", [])); c, d = np.cos(i // 2 * 1.9), np.sin(i // 2 * 1.9); put("m_drake", "drake", (np.c_[p[:, 0] * c - p[:, 1] * d, p[:, 0] * d + p[:, 1] * c, p[:, 2]] * 1.5 + [.030 * (i // 2 - 1), .022 * (i // 2 % 2), .010 + .010 * (i // 2)], q[2], q[3]), worn=.4, sharp=70, sheet=True)
for i, (x, y, b) in enumerate(((0, 0, .5), (.030, .030, 1.4))): d = np.array([np.cos(b), np.sin(b), .04]); put("m_talon", "bone", fang((x - d[0] * .06, y - d[1] * .06, .016), d, .130, .0165, (-d[1], d[0], 0), 14, 20), worn=.6, sharp=80)
b = np.linspace(0, 2 * np.pi, 61); cord = np.c_[np.cos(b) * .070, np.sin(b) * .055, .004 + .002 * np.sin(b * 3)]; put("m_charm", "leather", tube(cord, .0022, 6), sharp=80)      # 고블린의 목걸이: 이빨, 단추, 동전
for i in range(9): t = -np.pi / 2 + (i - 4) * .20; c = np.array([np.cos(t) * .070, np.sin(t) * .055, .006]); d = norm(c * [1, 1, 0]); put("m_charm", *(("bone", fang(c, d, .024 + .006 * (i % 3), .0042, (0, 0, .12), 8, 10)) if i % 2 == 0 else ("brass", turned([(.0002, .0014), (.0085, .0014), (.0092, 0), (.0085, -.0014), (.0002, -.0014)], 14, c + d * .009, (.1, .1, 1))) if i != 3 else ("iron", turned([(.0002, .002), (.0095, .001), (.0095, -.001), (.0002, -.002)], 12, c + d * .009, (-.1, .2, 1)))), worn=.5, sharp=70)

# ── 대장간의 연장: 집게(손에서 앞으로), 큰 망치, 풀무 손잡이 ────────────────────────────────────
for s in (-1, 1):       # 집게의 두 팔. 못에서 엇갈려 앞에서 쇠를 문다
    line = np.array([[s * .026, 0, -.16], [s * .024, 0, .0], [s * .016, 0, .16], [s * .004, s * .004, .27], [-s * .010, s * .004, .31], [-s * .017, 0, .36], [-s * .0075, 0, .40], [-s * .0070, 0, .46]])
    t = np.linspace(0, 7, 40); line = np.stack([np.interp(t, np.arange(8), line[:, k]) for k in range(3)], 1); line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
    put("tongs", "iron", tube(line, np.interp(t, [0, 3, 4, 7], [.0055, .0065, .0085, .0060]), 10, .8), rust=.25, worn=.5, sharp=60)
put("tongs", "iron", turned([(.0002, -.013), (.0075, -.012), (.009, -.009), (.009, .009), (.0075, .012), (.0002, .013)], 12, (0, 0, .29), (0, 1, 0)), rust=.2, worn=.6)
z = np.linspace(-.13, .30, 24); put("maul", "wood", stick(z, .0150 + .0022 * np.cos((z + .13) * 14) + .003 * bump(z, -.13, .03), 16, .78, None, (6., 3.)), worn=.5, sharp=60)      # 큰 망치. 머리는 위아래로 뻗고 아래(-y)로 친다
h = np.array([(-.072, .0225), (-.069, .0255), (-.045, .0245), (-.022, .0275), (.022, .0275), (.045, .0230), (.066, .0225), (.069, .0195)])
put("maul", "dark", tube(np.c_[0 * h[:, 0], h[:, 0], np.full(8, .272)], h[:, 1], 8, 1., (1, 0, 0), (5., 5.), lambda a: 1 / np.maximum(np.maximum(np.abs(np.cos(a)), np.abs(np.sin(a))), .74)), rust=.12, worn=.7, sharp=32)
z = np.linspace(-.085, .085, 16); put("pull", "wood", stick(z, .0145 + .0025 * np.cos(z * 37), 16, 1., None, (6., 3.)), worn=.6, sharp=60)      # 위에 매단 풀무의 손잡이
for s in (-1, 1): put("pull", "rope", tube([[0, .000, s * .072], [0, .060, s * .060], [0, .150, s * .012], [0, .190, 0]], .0052, 8, 1., (1, 0, 0)), sharp=80)
put("pull", "rope", tube([[0, .180 + .10 * i, 0] for i in range(19)], .0068, 8, 1., (1, 0, 0)), sharp=80); [put("pull", "rope", turned([(.0145, -.006), (.019, 0), (.0145, .006)], 12, (0, 0, s * .072)), sharp=80) for s in (-1, 1)]

export(sys.argv[1] if len(sys.argv) > 1 else OUT)
