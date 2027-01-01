"""큰 강에서 얻는 것으로 만드는 창과 방패, 강의 심장.

/root/bv/bin/python art/guild/river_gear.py   -> game/river/models/gear.glb
serpent 큰 뱀 송곳니 창, crab 바위 껍질 방패, riverheart 강의 심장(장비 화면에서만 보인다). 자리와 정점 색은 weapons.py와 gear.py와 같다.
"""
import os
import sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shapes import bump, ease, export, fbm, grid, norm, plate, put, rivet, tube, turned, wrap

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/river/models/gear.glb"); rng = np.random.default_rng(6901); TAU = 2 * np.pi


def ring(thing, stuff, z, r, wide=.006, fat=.0025, **kw): put(thing, stuff, turned([(r, -wide / 2), (r + fat, -wide * .32), (r + fat, wide * .32), (r, wide / 2)], 18, (0, 0, z)), **kw)


def fang(root, way, long, r, bend, n=9, k=14):
    t = np.linspace(0, 1, k); way, bend = norm(np.asarray(way, float)), np.asarray(bend, float); line = np.asarray(root) + way * (t * long)[:, None] + bend * (long * .42 * t ** 2)[:, None]
    return tube(line, r * np.r_[.72, .92, (1 - t[2:]) ** .62 + .02], n, .82, np.cross(way, bend) + 1e-4, (4., 4.))


def facing(part, s):
    v, f, uv = part; a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; return (v, f, uv) if np.cross(b - a, c - a)[:, 2].sum() * s > 0 else (v, f[:, ::-1], uv)


# ── 큰 뱀 송곳니 창: 팔뚝만 한 송곳니가 살짝 휘어 선다. 뿌리는 청동 물미가 물고, 자루는 비늘 가죽으로 감았다 ─────────────
z = np.linspace(-.80, 1.00, 64); line = np.c_[.0026 * np.sin(z * 3.4 + 2), .0020 * np.cos(z * 2.6), z]; put("serpent", "darkhorn", tube(line, .0162 * (1 + .03 * np.sin(z * 11) + .05 * bump(z, -.35, .03) + .05 * bump(z, .66, .02)), 14, .97, (1, 0, 0), (5., 2.2)), worn=.55, sharp=60)
t = np.linspace(0, 1, 44); arc = np.c_[0 * t, -.014 * np.sin(np.pi * t * .9) + .046 * t ** 2.3, 1.000 + .415 * t]; v, f, uv = tube(arc, .0275 * np.r_[(1 - t[:-4] ** 1.7) ** .75 + .012, .0030 / .0275, .0020 / .0275, .0011 / .0275, .0004 / .0275], 26, .72, (1, 0, 0), (4., 4.)); mid = np.interp(v[:, 2], arc[:, 2], arc[:, 1]); d = v[:, 1] - mid
v[:, 0] *= 1 - .34 * np.exp(-((d + .004) / .0055) ** 2) * ease(v[:, 2], 1.04, 1.10) * (1 - ease(v[:, 2], 1.24, 1.33)); v[:, 0] += np.sign(v[:, 0]) * .0005 * fbm(v * [0, 1, .25], 70); put("serpent", "bone", (v, f, uv), worn=.55, sharp=60)        # 독이 흐르던 골
k = np.linspace(.10, .93, 30); y = np.interp(k, t, arc[:, 1]) - .0275 * (1 - k ** 1.7) ** .75 + .004; put("serpent", "steel", plate(np.c_[1.000 + .415 * k, y + .010 * (1 - k), y - .0085 * np.sin(np.pi * np.clip((k - .10) / .83, 0, 1)) ** .5, .0058 - .0030 * k], lambda t: 1 - .95 * t, 9), worn=.95, sharp=30)        # 배 쪽에 박은 쇠 날
for s, long in ((1, .088), (-1, .070)): put("serpent", "bone", fang((0, s * .013, .985), (0, s, .55), long, .0098, (0, -s * .1, .9), 11, 15), worn=.5, sharp=80)
put("serpent", "brass", turned([(.0178, 0), (.0206, .006), (.0206, .018), (.0190, .026), (.0196, .060), (.0250, .084), (.0292, .100), (.0296, .108), (.0262, .112)], 22, (0, 0, .918)), rust=.16, worn=.6, sharp=40)
for h in (.936, .950, 1.020): ring("serpent", "brass", h, .0200 if h < 1 else .0285, .006, .0026, rust=.1, worn=.7)
for z0, z1, n in ((-.120, .120, 12), (.400, .575, 9), (.800, .905, 6)): put("serpent", "scales", wrap(z0, z1, .0184, n, 1.)); [ring("serpent", "rope", h, .0186, .008, .0022) for h in (z0, z1)]
for i in range(8):         # 물미 둘레에 겹쳐 댄 비늘
    b = i * TAU / 8; d = np.array([np.cos(b), np.sin(b), 0]); side = np.array([-np.sin(b), np.cos(b), 0]); a, c = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(0, 1, 9), indexing="ij"); w = .0088 * np.sqrt(np.clip(1 - c ** 2.6, 0, 1)) + .0002
    P = d * (.0205 + .0075 * c - .0016 * np.abs(a) ** 2)[..., None] + side * (a * w)[..., None] + np.array([0, 0, 1]) * (.918 - c * (.052 + .010 * (i % 2)))[..., None]; g = grid(P, np.stack([a * .05 + i * .3, c * .2], -1), False); flip = np.cross(g[0][g[1][:, 1]] - g[0][g[1][:, 0]], g[0][g[1][:, 2]] - g[0][g[1][:, 0]]).sum(0) @ d < 0
    put("serpent", "scales", (g[0], g[1][:, ::-1] if flip else g[1], g[2]), worn=.7, sharp=70, sheet=True); q = P - d * .0012; put("serpent", "scales", (q.reshape(-1, 3), g[1] if flip else g[1][:, ::-1], g[2]), sharp=70, sheet=True)
put("serpent", "brass", turned([(.0166, .026), (.0186, .020), (.0180, 0), (.0120, -.026), (.0046, -.046), (.0004, -.050)], 14, (0, 0, -.800)), rust=.16, worn=.5, sharp=45)

# ── 바위 껍질 방패: 등껍질 한 장. 가운데가 불룩하고 둘레에 뭉툭한 돌기가 돋았다. 이끼와 따개비가 붙은 채로 쓴다 ──────────────────
dome = lambda r, b: .066 * (1 - (r / .33) ** 2.2) - .020 * (r / .33) ** 3
rim = lambda b: .272 + .016 * np.cos(2 * b) - .020 * np.clip(-np.sin(b), 0, 1) ** 3 + .011 * np.abs(np.sin(b * 6.5)) ** .7
b, s = np.meshgrid(np.linspace(0, TAU, 145), np.linspace(.0005, 1, 40), indexing="ij"); R = rim(b) * s; X, Y = np.cos(b) * R * 1.05, np.sin(b) * R * .97; lump = fbm(np.stack([X, Y, 0 * X], -1).reshape(-1, 3), 9).reshape(X.shape); fine = fbm(np.stack([X, Y, 0 * X + 3], -1).reshape(-1, 3), 34).reshape(X.shape)
groove = np.exp(-((np.abs(X) - .055 - .10 * np.clip(Y + .05, -.3, .3) ** 2 * 6) / .0085) ** 2) * (1 - ease(np.hypot(X, Y), .17, .24)) + np.exp(-((Y - .035 + 1.1 * X ** 2) / .0095) ** 2) * (1 - ease(np.abs(X), .13, .19))
H = dome(R, b) + .021 * lump + .0050 * fine - .015 * groove + .010 * bump(np.hypot(X, Y - .11), 0, .045) + .008 * (bump(np.hypot(X - .12, Y + .03), 0, .05) + bump(np.hypot(X + .12, Y + .03), 0, .05)); P = np.stack([X, Y, H], -1)
put("crab", "crust", facing(grid(P, np.stack([X * 2.6, Y * 2.6], -1), False), 1), worn=.35, sharp=75, sheet=True); low = P - [0, 0, .012]; put("crab", "crust", facing(grid(low, np.stack([X * 2.6, Y * 2.6], -1), False), -1), sharp=75, sheet=True)
put("crab", "crust", tube(P[:, -1] - [0, 0, .006], .0078 + .0012 * np.sin(np.arange(145) * 2.3), 9, 1., (0, 0, 1)), worn=.6, sharp=75)
for i in range(13):        # 둘레의 돌기
    a = (i + .5) * TAU / 13 + .02; n = int(a / TAU * 144); o = P[n, -1] - [0, 0, .008]; d = norm(np.array([o[0], o[1], 0.])); put("crab", "crust", fang(o - d * .016, d + [0, 0, .28], .050 + .012 * np.sin(i * 2.1), .0165, (0, 0, .25), 10, 13), worn=.75, sharp=80)
for i in range(34):        # 따개비
    k, j = (rng.integers(0, 144), rng.integers(20, 37)) if i > 12 else (int(rng.normal(20, 6)) % 144, int(rng.integers(18, 33))); o = P[k, j]; r = rng.uniform(.0045, .0098); put("crab", "bone" if i % 3 else "stone", turned([(r, -.002), (r * .84, r * .42), (r * .52, r * .78), (r * .34, r * .70), (r * .22, r * .30)], 9, o, (o[0] * 1.1, o[1] * 1.1, 1)), worn=.3, sharp=40)
mask = ease(.9 * lump + .45 * fine + 1.1 * (Y + .02) / .3 - .35 * X / .3, .10, .55); moss = mask * (1 - ease(s, .95, 1.)); tuft = np.random.default_rng(3).random(X.shape)       # 이끼. 위쪽 어깨를 덮고 골을 따라 흘러내린다
b2, s2 = np.meshgrid(np.linspace(0, TAU, 145), np.linspace(.0005, .985, 92), indexing="ij"); from scipy.ndimage import map_coordinates as at_; idx = np.stack([b2 / TAU * 144, s2 * 39]); M = at_(moss, idx, order=1); Q = np.stack([at_(P[..., q], idx, order=1) for q in range(3)], -1); Q[..., 2] += -.006 + .0115 * M + .0042 * M * rng.random(M.shape); v, f, uv = facing(grid(Q, np.stack([Q[..., 0] * 4, Q[..., 1] * 4], -1), False), 1); keep = M.reshape(-1)[f].max(1) > .30; put("crab", "moss", (v, f[keep], uv[keep]), worn=.2, sharp=80, sheet=True)
for i in range(7):         # 뒤에서 덧댄 나무살
    y = -.19 + i * .063; half = np.sqrt(max(.262 ** 2 - y * y, .01)) * .96; x = np.linspace(-half, half, 21); put("crab", "wood", tube(np.c_[x, np.full(21, y), dome(np.hypot(x, y), 0) - .024 - .010 * np.abs(x / .26)], .0135, 8, .5, (0, 0, 1), (3., 3.)), sharp=50)
for x in (-.105, .105): y = np.linspace(-.20, .20, 17); put("crab", "dark", tube(np.c_[np.full(17, x), y, dome(np.hypot(x, y), 0) - .036], .0070, 8, .6, (0, 0, 1)), rust=.25, worn=.4, sharp=50); [rivet("crab", (x, h, dome(np.hypot(x, h), 0) - .041), (0, 0, -1), .0050, rust=.3, worn=.5) for h in (-.16, -.05, .06, .17)]
t = np.linspace(-1, 1, 33); z0, span = .018, .112; bowed = -.044 * np.clip((1 - np.abs(t)) / .30, 0, 1) ** .55; put("crab", "leather", tube(np.c_[0 * t, t * span, z0 + bowed], .0118 + .0010 * np.cos(t * 60) * (np.abs(t) < .66), 14, 1.15, (1, 0, 0), (8., 8.)), sharp=70)
for s in (-1, 1): v, f, uv = plate(np.c_[np.linspace(-.024, .024, 7), np.full(7, .017), np.full(7, -.017), np.full(7, .0022)], lambda t: np.full(len(t), 1.), 5); put("crab", "iron", (v[:, [2, 1, 0]] + [0, s * (span + .004), z0 - .003], f, uv), rust=.2, worn=.5, sharp=35)

# ── 강의 심장: 물살에 닳아 반들거리는 둥근 돌. 안에서 푸른 물이 도는 것처럼 줄무늬가 감겨 있고, 삭은 사슬이 걸렸다 ─────────────────
a, c = np.meshgrid(np.linspace(0, TAU, 65), np.linspace(.0001, np.pi - .0001, 41), indexing="ij"); q = np.stack([np.cos(a) * np.sin(c), np.sin(a) * np.sin(c), np.cos(c)], -1); r = .058 * (1 + .018 * fbm(q.reshape(-1, 3), 2.2).reshape(a.shape)); P = q * r[..., None] * [1.06, .94, .90]; twist = np.sin(a * 2 + c * 5.2); P *= (1 - .020 * np.clip(twist - .55, 0, 1))[..., None]
g = grid(P, np.stack([a * .25, c * .3], -1), False); out = np.einsum("ij,ij->i", np.cross(g[0][g[1][:, 1]] - g[0][g[1][:, 0]], g[0][g[1][:, 2]] - g[0][g[1][:, 0]]), g[0][g[1][:, 0]]).sum(); put("riverheart", "deepstone", (g[0], g[1] if out > 0 else g[1][:, ::-1], g[2]), worn=.3, sharp=90, sheet=True)
for w in (0, 1):           # 돌을 감은 푸른 줄
    k = np.linspace(.50, np.pi - .50, 50); b = (np.pi / 2 + w * TAU - k * 5.2) / 2; d = np.c_[np.cos(b) * np.sin(k), np.sin(b) * np.sin(k), np.cos(k)]; put("riverheart", "azure", tube(d * .0568 * [1.06, .94, .90], .0024 * np.sin(np.linspace(.05, np.pi - .05, 50)) + .0003, 7, 1.), worn=.9, sharp=80)
for i in range(4):         # 돌을 문 청동 발
    b = i * TAU / 4 + .4; k = np.linspace(.10, 1.25, 20); d = np.c_[np.cos(b) * np.sin(k), np.sin(b) * np.sin(k), np.cos(k)] * .0605 * [1.06, .94, .90]; put("riverheart", "brass", tube(d, .0046 * (1 - .6 * np.linspace(0, 1, 20) ** 2), 9, .7), rust=.35, worn=.5, sharp=60)
put("riverheart", "brass", turned([(.0165, -.004), (.0180, 0), (.0150, .005), (.0080, .008), (.0060, .012), (.0003, .013)], 18, (0, 0, .0535)), rust=.3, worn=.6, sharp=40)
n = 15
for i in range(n + 1):     # 삭은 사슬
    k = i / n; o = np.array([.012 + .105 * np.sin(k * 2.6) * k + .02 * k, .05 * np.sin(k * 4.2), .074 - .125 * ease(k, .0, .55)]) if i else np.array([0, 0, .074]); e = np.linspace(0, TAU, 13); u, w = (np.array([.7, .3, -.5]), np.array([0, 1, .6])) if i % 2 else (np.array([.7, .3, -.5]), np.array([.5, -.8, .5])); put("riverheart", "dark", tube(o + np.outer(np.cos(e) * .0092, norm(u)) + np.outer(np.sin(e) * .0060, norm(w)), .0017, 6), rust=.6, worn=.3, sharp=70)
export(OUT)
