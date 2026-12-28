"""동료가 드는 활과 화살, 화살통, 벌목 도끼를 만든다.

/root/bv/bin/python art/company/gear.py [출력.glb]   -> game/company/models/gear.glb
자리와 정점 색은 art/guild/arms.py와 같다. 손에 쥐는 자리가 원점이다.
bow 활의 가운데(위아래가 y, 시위 쪽이 -z), limb 활의 한쪽 날개(뿌리가 원점, +y로 뻗는다. 아래 날개는 뒤집어 쓴다),
hornbow와 hornlimb 사슴뿔을 덧댄 활, soft 사슴 가죽으로 지은 신 한 켤레(발끝이 +z, 바닥이 y -0.06),
arrow 화살(오늬가 원점, +z로 뻗는다), quiver 화살통(입구가 +z), felling 벌목 도끼(날은 아래 -y).
"""
import os
import sys
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../guild"))
from shapes import THINGS, bump, ease, export, fbm, grid, plate, put, spin, stick, tube, turned, wrap

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/company/models/gear.glb")
rng = np.random.default_rng(31)
stand = lambda part: (part[0][:, [1, 2, 0]], part[1], part[2])      # z로 만든 것을 y로 세운다

# ── 활: 손잡이는 가죽을 감은 물푸레나무, 날개는 끝에서 앞으로 다시 휜다 ───────────────────────────
y = np.linspace(-.185, .185, 41); thick = .0165 - .0045 * ease(abs(y), .05, .16); z = .010 * bump(y, 0, .06) - .012 * (abs(y) / .185) ** 2
put("bow", "wood", tube(np.c_[0 * y, y, z], thick, 16, .80), worn=.5, sharp=60)
v, f, uv = stand(wrap(-.058, .058, .0182, 13, .86)); v[:, 2] += .008; put("bow", "back", (v, f, uv), sharp=70)
for s in (-1, 1): put("bow", "rope", tube(np.c_[.0128 * np.cos(q := np.linspace(0, 2 * np.pi * 6, 90)), s * (.150 + .020 * q / q[-1]), -.009 + .0148 * np.sin(q)], .0016, 5), sharp=80)
put("bow", "horn", tube([[.013, .064, .004], [.021, .066, .006], [.024, .066, .010]], [.006, .005, .003], 10), worn=.5)      # 화살을 얹는 턱

t = np.linspace(0, 1, 60); y = .50 * t; z = -.012 - .150 * t ** 1.55 + .085 * ease(t, .74, 1.0) ** 1.4; wide = .0165 - .0085 * t + .0015 * bump(t, .97, .03); deep = .0098 - .0045 * t + .002 * bump(t, .96, .04)
put("limb", "wood", tube(np.c_[0 * t, y, z], wide, 14, 1., (1, 0, 0), (6., 6.), None), worn=.5, sharp=60)
part = THINGS["limb"][0]; line = np.interp(part[1][:, 1], y, z); part[1][:, 2] = line + (part[1][:, 2] - line) * np.interp(part[1][:, 1], y, deep / wide)      # 납작하게 깎는다
put("limb", "horn", tube(np.c_[0 * t[52:], y[52:] + .001, z[52:] + .001], np.interp(t[52:], [.86, .90, 1], [.0062, .0074, .0045]), 12), worn=.6, sharp=60)
for a in (.10, .47, .82): q = np.linspace(0, 2 * np.pi * 5, 70); c = np.interp(a, t, y); put("limb", "rope", tube(np.c_[np.interp(a, t, wide) * 1.06 * np.cos(q), c + .014 * q / q[-1], np.interp(c, y, z) + np.interp(a, t, deep) * 1.12 * np.sin(q)], .0014, 5), sharp=80)

# ── 뿔활: 배에 뿔을 덧대고 힘줄로 감았다. 물푸레나무 활보다 짧고 끝이 더 크게 되휜다 ─────────────────────
y = np.linspace(-.185, .185, 41); thick = .0170 - .0045 * ease(abs(y), .06, .16); z = .012 * bump(y, 0, .055) - .012 * (abs(y) / .185) ** 2
put("hornbow", "wood", tube(np.c_[0 * y, y, z], thick, 16, .82), worn=.6, sharp=60)
for s in (-1, 1):
    q = np.linspace(.060, .185, 16) * s; put("hornbow", "horn", tube(np.c_[0 * q, q, np.interp(q, y, z) - .0085], np.interp(abs(q), [.060, .075, .185], [.003, .0105, .0100]), 12, .55), worn=.7, sharp=60)
    for a in (.066, .150): c = np.linspace(0, 2 * np.pi * 7, 100); put("hornbow", "rope", tube(np.c_[.0152 * np.cos(c), s * (a + .022 * c / c[-1]), np.interp(a, y, z) - .003 + .0165 * np.sin(c)], .0016, 5), sharp=80)
v, f, uv = stand(wrap(-.058, .058, .0186, 11, .88)); v[:, 2] += .010; put("hornbow", "red", (v, f, uv), sharp=70)
put("hornbow", "bone", tube([[.013, .064, .004], [.022, .066, .006], [.026, .067, .011]], [.0065, .0055, .003], 10), worn=.6)

t = np.linspace(0, 1, 70); y = .486 * t; z = -.012 - .182 * t ** 1.45 + .125 * ease(t, .66, 1.0) ** 1.25; wide = .0175 - .0088 * t + .0015 * bump(t, .97, .03); deep = .0088 - .0038 * t + .002 * bump(t, .96, .04)
def limb(stuff, off, w, d, span, **kw):      # 날개를 따라 붙는 납작한 띠
    k = (t >= span[0]) & (t <= span[1]); v, f, uv = tube(np.c_[0 * t[k], y[k], z[k]], (wide * w)[k], 14, 1., (1, 0, 0), (6., 6.), None); line = np.interp(v[:, 1], y, z); v[:, 2] = line + off * np.interp(v[:, 1], y, deep) + (v[:, 2] - line) * np.interp(v[:, 1], y, deep / wide) * d / w; put("hornlimb", stuff, (v, f, uv), sharp=60, **kw)
limb("wood", .25, 1., .80, (0, 1), worn=.5)
limb("horn", -.62, .92, .52, (.0, .80), worn=.75)
put("hornlimb", "bone", tube(np.c_[0 * t[58:], y[58:] + .001, z[58:] + .001], np.interp(t[58:], [.84, .90, 1], [.0060, .0078, .0045]), 12), worn=.7, sharp=60)
for a in (.06, .30, .56, .80):
    q = np.linspace(0, 2 * np.pi * 7, 100); c = np.interp(a, t, y) + .020 * q / q[-1]; put("hornlimb", "rope", tube(np.c_[np.interp(a, t, wide) * 1.07 * np.cos(q), c, np.interp(c, y, z) - .0008 + np.interp(a, t, deep) * 1.24 * np.sin(q)], .0014, 5), sharp=80)

# ── 사슴 가죽 신: 뒤집어 꿰맨 부드러운 신. 높이마다 발 모양의 고리를 쌓는다 ────────────────────────────
def shoe(side):
    n = 56; a = np.linspace(0, 2 * np.pi, n + 1)
    def ring(h, inset=0.):
        front = np.interp(h, [0, .012, .030, .046, .058, .070, .084, .098, .150], [.150, .160, .158, .134, .104, .074, .046, .034, .036]); back = np.interp(h, [0, .012, .04, .08, .15], [-.086, -.094, -.095, -.084, -.087]); mid, half = (front + back) / 2, (front - back) / 2 - inset
        c, s_ = np.cos(a), np.sin(a); zz = mid + half * np.sign(c) * abs(c) ** .92; u = (zz - back) / (front - back)
        fat = np.interp(h, [0, .012, .03, .06, .09, .15], [.90, 1., 1., .86, .74, .78]); foot = .031 + .0135 * bump(u, .72, .30) * np.interp(h, [0, .05, .09], [1, .7, 0]) + .004 * bump(u, .12, .2)
        x = np.sign(s_) * abs(s_) ** .86 * (foot * fat - inset); x += side * .010 * np.sin(np.clip(u, 0, 1) * np.pi * 1.1 - .4) * np.interp(h, [0, .08], [1, 0])
        return np.stack([x, np.full(n + 1, h), zz], 1)
    hs = np.r_[0, .003, np.linspace(.008, .148, 40)]; rows = [ring(0) * [.90, 1, .96], *[ring(h) for h in hs[1:]]]; P = np.array(rows)
    q = P.reshape(-1, 3); w = np.interp(q[:, 1], [0, .02, .07, .15], [0, .0012, .0042, .0036]); fold = np.sin(q[:, 1] * 210 + 5 * fbm(q * 14, 3) + 2.2 * np.cos(np.arctan2(q[:, 0], q[:, 2])))
    d = q - np.c_[0 * q[:, 0], q[:, 1], np.clip(q[:, 2], -.04, .10)]; d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-6; q = q + d * (w * fold * .55 + .0016 * fbm(q * 40, 5))[:, None]; P = q.reshape(P.shape); P[:, -1] = P[:, 0]
    top = P[-1]; inn = [top + [0, .0025, 0]] + [np.c_[top[:, 0] * k, np.full(n + 1, h), (top[:, 2] - .0) * k + (1 - k) * top[:, 2].mean()] for h, k in ((.149, .93), (.12, .90), (.06, .88), (.022, .86), (.0215, .02))]; P = np.concatenate([P, inn])
    U = np.stack([np.repeat(np.linspace(0, 1.4, n + 1)[None], len(P), 0), np.repeat(np.linspace(0, .7, len(P))[:, None], n + 1, 1)], -1); return P, U, ring
for side in (-1, 1):
    P, U, ring = shoe(side); at = np.array([side * .058, -.06, -.02]); v, f, uv = grid(P + at, U, False); put("soft", "back", (v, f, uv), worn=.45, sharp=60, sheet=False)
    base = ring(0.) * [.98, 0, .99] + at; cap = np.array([np.c_[base[:, 0] * k + (1 - k) * at[0], base[:, 1] + e, (base[:, 2] - .01) * k + (1 - k) * .01 + .01 * k] for k, e in ((.0, -.002), (.6, -.002), (.97, -.002), (1.03, .001), (1.02, .005))]); v, f, uv = grid(cap, np.stack([cap[..., 0] * 6, cap[..., 2] * 6], -1), False); put("soft", "leather", (v, f, uv), worn=.4, sharp=60)
    welt = ring(.0065); welt = welt * [1.03, 1, 1.01] + at; put("soft", "rope", tube(welt[::1], .0011, 5), sharp=80)      # 밑창을 돌아가는 꿰맨 줄
    seam = np.array([[0, h, ring(h)[0, 2]] for h in np.linspace(.040, .078, 14)])      # 발등의 솔기와 지그재그 바늘땀
    seam[:, 0] = ring(.05)[0, 0]; seam += at + [0, .002, .0015]; zig = np.repeat(seam, 2, 0); zig[:, 0] += np.tile([-.0045, .0045], len(seam)); put("soft", "rope", tube(zig, .0009, 5), sharp=80)
    for h, dz in ((.098, 0), (.106, .001)): band = ring(h) * [1.07, 1, 1.0] + at; band[:, 2] = (band[:, 2] - at[2] + .028) * 1.05 + at[2] - .028; put("soft", "leather", tube(band, .0027, 8, .7, (0, 1, 0)), worn=.3, sharp=80)      # 발목을 두 번 감은 끈
    k = np.array([side * .060, -.06 + .102, .024]); 
    for g in (-1, 1): put("soft", "leather", tube(np.array([k, k + [g * .012, .010, .008], k + [g * .021, .003, .012], k + [g * .012, -.005, .009], k]), .0021, 7), sharp=80); put("soft", "leather", tube(np.array([k, k + [g * .007, -.016, .010], k + [g * .013, -.036, .020]]), [.0021, .0021, .0017], 7), sharp=80)
    put("soft", "leather", turned(np.array([[.0005, -.005], [.0048, -.003], [.0055, 0], [.0048, .003], [.0005, .005]]), 10, k, (1, 0, 0)), sharp=80)

# ── 화살: 물푸레나무 대, 거위 깃 셋, 버들잎 촉 ────────────────────────────────────────────
z = np.linspace(0, .70, 12); put("arrow", "wood", stick(z, np.full(12, .0040), 8, 1., None, (8., 3.)), worn=.4)
def feather(at, turn, long=.105, high=.0165):
    u = np.linspace(0, 1, 14); up = high * np.sin(np.pi * np.clip(u * .82 + .06, 0, 1)) ** .7; a = np.array([np.cos(turn), np.sin(turn), 0]); P = np.stack([at + a * .0038 + np.array([0, 0, 1]) * (u * long)[:, None], at + a * (.0038 + up[:, None]) + np.array([0, 0, 1]) * (u * long - up * .5)[:, None]], 1)
    U = np.stack([np.repeat(np.linspace(0, 1, 2)[None] * .1, 14, 0), np.repeat(u[:, None], 2, 1) * .4], -1); v, f, uv = grid(P, U, False); return v, f, uv
for k in range(3):
    v, f, uv = feather(np.array([0, 0, .025]), np.pi / 2 + k * 2 * np.pi / 3); put("arrow", "feather", (v, f, uv), sheet=True, sharp=80); put("arrow", "feather", (v, f[:, ::-1], uv[:, ::-1]), sheet=True, sharp=80)
s = np.linspace(0, 1, 16); put("arrow", "iron", plate(np.c_[.694 + .066 * s, .0105 * np.sin(np.pi * s ** .8) ** .8 + .0006, -.0105 * np.sin(np.pi * s ** .8) ** .8 - .0006, .0024 * (1 - s * .8)], lambda q: 1 - abs(2 * q - 1) * .94, 7), rust=.15, worn=.8, sharp=25); put("arrow", "iron", stick([.665, .70, .712], [.0052, .0050, .003], 10), rust=.2, worn=.5)

# ── 화살통: 꿰맨 가죽 통에 화살 아홉 대 ──────────────────────────────────────────────────
z = np.r_[np.linspace(-.42, .0, 24), .006, .008, .004, -.02]; r = np.r_[.036 + .016 * ease(np.linspace(-.42, 0, 24), -.42, -.05), .0545, .0525, .0475, .0465]; r[:2] *= (.80, .95)
def dent(P): q = P.reshape(-1, 3); k = 1 + .05 * fbm(q, 9); return np.c_[q[:, 0] * k, q[:, 1] * k * .86, q[:, 2]].reshape(P.shape)
put("quiver", "back", stick(z, r, 28, 1., dent, (5., 4.)), worn=.3, sharp=70)
for h, w in ((-.375, .046), (-.21, .0505), (-.035, .0545)): b = np.linspace(0, 2 * np.pi, 41); put("quiver", "leather", tube(np.c_[np.cos(b) * w, np.sin(b) * w * .87, np.full(41, h)], .0075, 8, .45, (0, 0, 1)), sharp=80)
for h in (-.375, -.035): put("quiver", "brass", tube([[-.011, .047 + (h > -.1) * .004, h - .010], [.011, .047 + (h > -.1) * .004, h - .010], [.011, .047 + (h > -.1) * .004, h + .010], [-.011, .047 + (h > -.1) * .004, h + .010], [-.011, .047 + (h > -.1) * .004, h - .010]], .0022, 6), worn=.6)
for k in range(9):
    a, d = k * 2.4, .010 * np.sqrt(k) + .003; x, q = d * np.cos(a), d * np.sin(a) * .85; long = .155 + .03 * rng.random(); tilt = np.array([x * 1.6, q * 1.6, 1.]); put("quiver", "wood", (spin(stick(np.linspace(-.05, long, 5), np.full(5, .0040), 7)[0], tilt, (x, q, 0)), *stick(np.linspace(-.05, long, 5), np.full(5, .0040), 7)[1:]), worn=.4)
    for j in range(3): v, f, uv = feather(np.zeros(3), j * 2 * np.pi / 3 + k, .095, .0145); v = spin(v * [1, 1, -1] + [0, 0, long - .02], tilt, (x, q, 0)); put("quiver", "feather", (v, f, uv), sheet=True, sharp=80); put("quiver", "feather", (v, f[:, ::-1], uv[:, ::-1]), sheet=True, sharp=80)

# ── 벌목 도끼: 두 손으로도 쥐는 긴 자루와 쐐기 모양의 머리 ─────────────────────────────────────
z = np.linspace(-.20, .52, 60); arc = .018 * np.sin((z + .20) * 7.2) * (1 - ease(z, .28, .5)); r = .0165 + .0035 * bump(z, -.185, .03) - .002 * bump(z, .15, .12)
put("felling", "wood", tube(np.c_[0 * z, arc, z], r, 16, .72, (1, 0, 0), (6., 3.)), worn=.6, sharp=60)
v, f, uv = wrap(-.06, .07, .0182, 11, 1.12); v[:, 0] *= .80; v[:, 1] += np.interp(v[:, 2], z, arc); put("felling", "leather", (v, f, uv), sharp=70)
s = np.linspace(0, 1, 30); rows = []      # 머리: 등은 네모나고 날은 넓게 벌어진다. s는 등(+y)에서 날(-y)로
for q in s:
    hy = .040 - .165 * q; half = .030 + .004 * bump(q, .0, .1) - .006 * bump(q, .30, .14) + .036 * ease(q, .45, 1.) ; thick = .0165 * (1 - ease(q, .12, .98)) ** .85 + .0006 + .003 * bump(q, .22, .1); mid = .470 + .004 * q; bow = -.012 * ease(q, .8, 1.)
    a = np.linspace(0, 2 * np.pi, 33)[:-1]; sq = 1 / np.maximum(np.maximum(abs(np.cos(a)), abs(np.sin(a))), .80); X = np.cos(a) * thick * sq; Z = np.sin(a) * half * sq; rows.append(np.c_[X, hy + bow * (1 - (Z / (half * 1.25)) ** 2), mid + Z])
P = np.array(rows); U = np.stack([np.repeat(np.linspace(0, .5, 33)[None], 30, 0), np.repeat(s[:, None] * .7, 33, 1)], -1); v, f, uv = grid(P, U, True)
for ring, flip in ((np.arange(32), 0), (np.arange(32) + 29 * 32, 1)):
    q = np.arange(15); cap = np.stack([ring[q], ring[q + 1], ring[30 - q], ring[31 - q]], 1); cap = cap[:, ::-1] if flip else cap; f = np.r_[f, cap]; uv = np.r_[uv, v[cap][..., [0, 2]] * 6]
put("felling", "dark", (v, f, uv), rust=.12, worn=.75, sharp=30)
edge = P[-1]; k = edge[np.argsort(edge[:, 2])]; put("felling", "steel", plate(np.c_[np.linspace(k[0, 2], k[-1, 2], 24), np.full(24, -.098), -.138 + .012 * np.linspace(-1, 1, 24) ** 2, np.full(24, .0034)], lambda q: 1 - q * .97, 7), worn=.95, sharp=30)

export(sys.argv[1] if len(sys.argv) > 1 else OUT)
