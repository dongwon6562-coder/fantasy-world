"""벌판과 깊은 숲의 보물 상자에서 나오는 유물 넷. 장비를 보는 화면에서만 보인다(진짜 크기의 여덟 배쯤으로 만들었다).

/root/bv/bin/python art/guild/relics.py [출력.glb]   -> game/guild/models/relics.glb
bell 늪지기의 방울(갈대등의 배 속), ring 파수꾼의 반지, plume 바람 깃털 목걸이, seal 이름 없는 왕의 인장, core 산의 심장
"""
import os
import sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shapes import bump, ease, export, fbm, norm, plate, put, rivet, spin, stick, tube, turned, wrap

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/guild/models/relics.glb")
rng = np.random.default_rng(77)
TAU = 2 * np.pi


def loop(r, n=72, z=0.):
    b = np.linspace(0, TAU, n + 1)
    return np.c_[np.cos(b) * r, np.sin(b) * r, np.full(n + 1, z)], b


# ── 파수꾼의 반지: 닳은 쇠 고리에 망루 모양의 도장 면, 금빛 줄 둘 ──────────────────────────
p, b = loop(.105); top = np.exp(-((np.angle(np.exp(1j * (b - np.pi / 2)))) / .62) ** 2)
put("ring", "steel", tube(p * (1 + .06 * top)[:, None], .0165 + .010 * top, 16, .62 + 0 * .1, (0, 0, 1), (5, 5)), rust=.10, worn=.8, sharp=60)
for s in (-1, 1):
    q, _ = loop(.1085, z=s * .0072); put("ring", "brass", tube(q, .0036, 8, 1., (0, 0, 1)), worn=.7, sharp=70)
put("ring", "steel", turned([(.0002, .012), (.040, .012), (.046, .007), (.046, -.004), (.036, -.016), (.0002, -.018)], 8, (0, .137, 0), (0, 1, 0)), rust=.06, worn=.9, sharp=30)
put("ring", "azure", turned([(.0002, .006), (.0335, .006), (.0335, 0), (.0002, 0)], 32, (0, .1445, 0), (0, 1, 0)), worn=.5, sharp=30)
for x, h in ((-.016, .012), (0, .012), (.016, .012)): put("ring", "brass", turned([(.0002, .004), (.0058, .004), (.0066, 0), (.0002, 0)], 4, (x, .150, -.013), (0, 1, 0)), worn=.8, sharp=30)       # 총안
put("ring", "brass", turned([(.0002, .004), (.0165, .004), (.0175, 0), (.0002, 0)], 4, (0, .150, .009), (0, 1, 0)), worn=.8, sharp=30)
for i in range(10):
    a = i * TAU / 10; rivet("ring", (np.cos(a) * .040, .148, np.sin(a) * .040), (0, 1, 0), .0034, "brass", worn=.7)

# ── 바람 깃털 목걸이: 꼰 끈에 매단 깃 셋과 쇠구슬 ────────────────────────────────────
bb = np.linspace(0, TAU, 73); line = np.c_[np.cos(bb) * .098 * (1 - .30 * bump(bb, 1.5 * np.pi, .7)), .060 + np.sin(bb) * .118, .008 * np.sin(bb * 3)]
for k in (0, 1):
    put("plume", "leather", tube(np.stack([np.interp(np.linspace(0, 72, 500), np.arange(73), line[:, i]) for i in range(3)], -1) + .0024 * np.stack([0 * np.linspace(0, 1, 500), np.cos(np.linspace(0, TAU * 34, 500) + k * np.pi), np.sin(np.linspace(0, TAU * 34, 500) + k * np.pi)], -1), .0030, 6), sharp=80)


def feather(at, way, long, wide, bend, stuff="feather"):
    q = np.linspace(0, 1, 26); way = norm(np.asarray(way, float)); side = np.array([way[1], -way[0], 0.])
    mid = np.asarray(at) + way * (q * long)[:, None] + side * (bend * long * q ** 2)[:, None]
    put("plume", "bone", tube(mid, .0026 * (1 - .8 * q), 6), worn=.4, sharp=80)
    for s in (-1, 1):
        half = wide * np.sin(np.pi * np.clip(q * .93 + .07, 0, 1) ** .62) ** .8 * (1 if s > 0 else .72) * (1 - .16 * (np.sin(q * 47 + s) > .86))
        rows = np.stack([mid + side * (s * half * u)[:, None] + way * (half * u * .55)[:, None] + np.array([0, 0, 1.]) * (.004 * u ** 2) for u in np.linspace(0, 1, 6)], 1)
        k, n = rows.shape[:2]; i, j = np.meshgrid(np.arange(k - 1), np.arange(n - 1), indexing="ij"); f = np.stack([i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j], -1).reshape(-1, 4)
        U = np.stack(np.meshgrid(q * long * 9, np.linspace(0, .4, n), indexing="ij"), -1).reshape(-1, 2)
        front = (rows.reshape(-1, 3) + [0, 0, .0008], f if s < 0 else f[:, ::-1], U[f if s < 0 else f[:, ::-1]]); back = (rows.reshape(-1, 3) - [0, 0, .0008], f[:, ::-1] if s < 0 else f, U[f[:, ::-1] if s < 0 else f])
        put("plume", stuff, front, sheet=True, sharp=80), put("plume", stuff, back, sheet=True, sharp=80)


feather((0, -.078, .004), (0, -1, 0), .185, .027, .04)
feather((-.020, -.070, 0), (-.30, -1, 0), .145, .022, -.10, "horn")
feather((.020, -.070, 0), (.30, -1, 0), .145, .022, .10, "horn")
for x, y in ((-.021, -.066), (0, -.072), (.021, -.066)):
    put("plume", "brass", turned([(.0045, -.011), (.0085, -.008), (.0098, 0), (.0085, .008), (.0045, .011)], 16, (x, y, .002), (x * 8, -1, 0)), worn=.7, sharp=60)
    put("plume", "leather", tube([[x, y + .008, .002], [x * .6, y + .020, .003], [x * .2, -.050, .002]], .0024, 6), sharp=80)
put("plume", "azure", turned([(.0002, .010), (.0078, .0065), (.0105, 0), (.0078, -.0065), (.0002, -.010)], 7, (0, -.047, .009), (0, 0, 1)), worn=.5, sharp=20)

# ── 이름 없는 왕의 인장: 두꺼운 금빛 원판에 푸른 돌, 뒤에 손잡이, 삭은 붉은 끈 ──────────────────
put("seal", "brass", turned([(.0002, .016), (.076, .016), (.080, .021), (.092, .021), (.097, .015), (.097, -.008), (.088, -.016), (.030, -.022), (.026, -.040), (.034, -.056), (.030, -.074), (.0002, -.080)], 56, (0, 0, 0), (0, 0, 1)), rust=.12, worn=.75, sharp=36)
for i in range(24):
    a = i * TAU / 24; rivet("seal", (np.cos(a) * .0862, np.sin(a) * .0862, .020), (0, 0, 1), .0046, "brass", worn=.8)
put("seal", "azure", turned([(.0002, .012), (.013, .010), (.0185, .004), (.0195, -.002), (.0002, -.002)], 9, (0, .006, .020), (0, 0, 1)), worn=.4, sharp=18)
for i in range(7):       # 왕관의 일곱 갈래
    a = np.pi / 2 + (i - 3) * .36; d = np.array([np.cos(a), np.sin(a), 0]); q = np.linspace(0, 1, 9)[:, None]
    put("seal", "brass", tube(np.array([0, .006, .0175]) + d * (.026 + q * (.030 + .010 * (i == 3))), (.0062 * (1 - q[:, 0]) + .0012), 8, .6, (0, 0, 1)), worn=.85, sharp=60)
for x0, y0, x1, y1 in ((-.050, -.020, .044, -.034), (-.040, -.040, .050, -.022), (-.034, -.026, .036, -.046), (-.052, -.032, .012, -.048)):      # 이름을 긁어 지운 칼자국
    q = np.linspace(0, 1, 15); put("seal", "dark", tube(np.c_[x0 + (x1 - x0) * q, y0 + (y1 - y0) * q + .002 * np.sin(q * 9 + x0 * 90), np.full(15, .0158)], .0024 * np.sin(q * np.pi) ** .5 + .0003, 6, .5, (0, 0, 1)), worn=.3, sharp=60)
for i, (a, b0) in enumerate(((-1.75, .20), (-1.38, .24))):
    q = np.linspace(0, 1, 16); d = np.array([np.cos(a), np.sin(a), 0]); put("seal", "red", tube(d * (.080 + q * b0 * .55)[:, None] + np.c_[.010 * np.sin(q * 5 + i), 0 * q, -.012 + .010 * np.sin(q * 4 + i * 2)], .0125 * (1 - .12 * q), 8, .16, (0, 0, 1), (3, 5)), sharp=60)

# ── 산의 심장: 틈마다 빛이 새는 검은 돌을 가죽끈으로 묶었다 ─────────────────────────────
g = np.linspace(0, np.pi, 40); a = np.linspace(0, TAU, 65)[:-1]
P = np.stack([np.sin(g)[:, None] * np.cos(a), np.repeat(np.cos(g)[:, None], 64, 1), np.sin(g)[:, None] * np.sin(a)], -1).reshape(-1, 3); P[:, 1] *= 1.0
w = P * [1.05, 1.0, .80] * (1 + .10 * P[:, 1:2]); r = .098 * (1 + .16 * fbm(P + 3, 1.3) + .05 * fbm(P, 4.)); crack = np.abs(fbm(P * 1.0 + 9, 1.55, 2)); r *= 1 - .13 * np.exp(-(crack / .035) ** 2)
i, j = np.meshgrid(np.arange(39), np.arange(64), indexing="ij"); f = np.stack([i * 64 + j, i * 64 + (j + 1) % 64, (i + 1) * 64 + (j + 1) % 64, (i + 1) * 64 + j], -1).reshape(-1, 4)
U = np.stack([np.stack([j, j + 1, j + 1, j], -1) / 64 * 2.4, np.stack([i, i, i + 1, i + 1], -1) / 39 * 1.2], -1).reshape(-1, 4, 2); keep = f
put("core", "stone", (w * r[:, None], keep, U), worn=.2, sharp=38)
put("core", "rune", (w * (r.mean() * .945 * (1 + .16 * fbm(P + 3, 1.3)))[:, None], keep, U), sharp=80)
for n, off in ((np.array([.25, 1, .1]), .0), (np.array([1., .15, .25]), .0)):
    n = norm(n); u = norm(np.cross(n, [0, 0, 1.])); v = np.cross(n, u); b = np.linspace(0, TAU, 90); d = np.cos(b)[:, None] * u + np.sin(b)[:, None] * v
    rr = .098 * (1 + .16 * fbm(d + 3, 1.3)) * 1.075; put("core", "leather", tube(d * [1.05, 1.0, .80] * (1 + .10 * d[:, 1:2]) * rr[:, None], .0062, 8, .5, (0, 0, 1)), sharp=80)
put("core", "brass", turned([(.010, -.006), (.0165, -.004), (.0165, .004), (.010, .006)], 18, (.020, .118, 0), (0, 0, 1)), worn=.7, sharp=50)

# ── 늪지기의 방울: 삭은 놋쇠 방울에 물풀이 감기고, 꼬인 가죽끈에 매달렸다 ─────────────────────────
put("bell", "brass", turned([(.0002, .070), (.018, .069), (.040, .058), (.052, .034), (.057, .000), (.064, -.030), (.080, -.056), (.083, -.064), (.079, -.066), (.060, -.036), (.050, .000), (.044, .030), (.0002, .052)], 60, (0, -.010, 0), (0, 1, 0)), rust=.34, worn=.45, sharp=40)
for y, rr in ((.030, .0535), (-.030, .0660), (-.052, .0800)):
    q, _ = loop(rr); put("bell", "brass", tube(np.c_[q[:, 0], np.full(len(q), y - .010), q[:, 1]], .0026, 8), rust=.15, worn=.8, sharp=70)
q = np.linspace(0, 1, 12)[:, None]; put("bell", "steel", tube(np.array([.004, .030, 0]) + q * [.010, -.108, .006], .0042, 8), rust=.4, sharp=70)
put("bell", "steel", turned([(.0002, .015), (.012, .010), (.0155, 0), (.012, -.011), (.0002, -.015)], 20, (.0145, -.086, .006), (0, 1, 0)), rust=.4, worn=.5, sharp=50)
q, _ = loop(.017); put("bell", "brass", tube(q + [0, .072, 0], .0045, 10), rust=.2, worn=.7, sharp=70)
for k in (0, 1):
    t = np.linspace(0, 1, 160); put("bell", "leather", tube(np.c_[.030 * np.sin(t * TAU) + .0034 * np.cos(t * 90 + k * np.pi), .088 + .085 * np.sin(t * np.pi) ** .8, .0034 * np.sin(t * 90 + k * np.pi)], .0042, 6), sharp=80)
for i in range(5):                                                   # 감긴 물풀
    t = np.linspace(0, 1, 60); a = i * 1.3 + t * 5.5; y = .045 - t * (.085 + .012 * i); rr = np.interp(-y, [-.05, -.02, .02, .045, .07], [.045, .056, .063, .078, .086]); put("bell", "dark", tube(np.c_[np.cos(a) * rr, y - .010, np.sin(a) * rr], .0022 * (1 - .5 * t), 6, .5), sharp=80)
# ── 어미 나무의 눈물: 나뭇가지 셋이 움켜쥔 호박. 거미줄이 감겼다 ─────────────────────────
b = np.linspace(-np.pi / 2, np.pi / 2, 34); put("tear", "amber", turned([(max(np.cos(k), .004) * .066 * (1 - .22 * np.sin(k)), np.sin(k) * (.082 if k < 0 else .110)) for k in b[::-1]], 48, (0, -.012, 0)), sharp=120, worn=0)
for i in range(3):
    t = np.linspace(0, 1, 40); a = i * TAU / 3 + .9 * np.sin(t * 2.6 + i); y = -.104 + t * .225; rr = .070 * np.sqrt(np.clip(1 - ((y + .012) / .118) ** 2, 0, 1)) * (1 - .12 * y / .1) + .006; put("tear", "wood", tube(np.c_[np.cos(a) * rr, y, np.sin(a) * rr], .0105 * (1 - .45 * t) + .0015 * np.sin(t * 40), 8), sharp=80)
for i in range(7):
    q, _ = loop(1., 80); y = -.06 + i * .020 + .012 * np.sin(np.linspace(0, TAU, len(q)) + i * 2.1); rr = .072 * np.sqrt(np.clip(1 - ((y + .012) / .122) ** 2, 0, 1)) * (1 - .12 * y / .1) + .0085; put("tear", "feather", tube(np.c_[q[:, 0] * rr, y, q[:, 1] * rr], .0011, 5), sharp=80)
t = np.linspace(0, 1, 120); put("tear", "leather", tube(np.c_[.032 * np.sin(t * TAU), .118 + .080 * np.sin(t * np.pi) ** .8, .004 * np.sin(t * 50)], .0042, 6), sharp=80)
export(sys.argv[1] if len(sys.argv) > 1 else OUT)
