"""말의 안장, 굴레, 고삐와 그 위에 앉은 사람의 다리. 말의 살갗에 광선을 쏘아 몸에 꼭 맞게 두른다.

/root/bv/bin/python tack.py <작업 폴더>/horse_parts.npz game/people/models/arm_grip.glb game/beasts/models/tack.glb
좌표는 말 모형과 같다(미터, y가 위, 머리가 +z). 안장은 spine_2, 굴레는 head 뼈를 따라가므로 그 뼈를 원점으로 옮겨 내보낸다.
"""
import sys

import bpy
import numpy as np

SRC, ARM, OUT = sys.argv[1:4]
d = np.load(SRC); V, F = d["coat_body/v"], d["coat_body/f"]; J = {str(n): p for n, p in zip(d["names"], d["joints"])}
C = lambda *a: np.array(a, float)
norm = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
rng = np.random.default_rng(3); _b, _p = rng.normal(0, 1, (24, 3)), rng.uniform(0, 7, 24)
noise = lambda q, f: np.sin((q * f) @ _b.T + _p).sum(-1) / 24 ** .5 / .72
A, E1, E2 = V[F[:, 0]], V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]


def cast(o, way):
    """o에서 way로 나아가 살갗을 뚫고 나가는 거리(처음 만나는 면). o와 way는 (n, 3)"""
    out = np.zeros(len(o))
    for i in range(len(o)):
        near = np.abs(np.cross(A - o[i], way[i])).max(1) < .16; a, e1, e2 = A[near], E1[near], E2[near]
        p = np.cross(way[i], e2); det = (e1 * p).sum(1); det = np.where(np.abs(det) < 1e-12, 1e-12, det); t = o[i] - a; u = (t * p).sum(1) / det; q = np.cross(t, e1); v = (q * way[i]).sum(1) / det; r = (e2 * q).sum(1) / det
        ok = (u > -1e-4) & (v > -1e-4) & (u + v < 1.0001) & (r > .01); out[i] = r[ok].min() if ok.any() else np.nan
    bad = np.isnan(out)
    if bad.any(): out[bad] = np.interp(np.flatnonzero(bad), np.flatnonzero(~bad), out[~bad])
    return out


parts = {}


def add(name, v, f, uv, occ=None):
    o = parts.setdefault(name, [[], [], [], [], 0]); v, f = np.asarray(v, float).reshape(-1, 3), np.asarray(f).reshape(-1, 3)
    o[0].append(v); o[1].append(f + o[4]); o[2].append(np.asarray(uv, float).reshape(-1, 2)); o[3].append(np.ones(len(v)) if occ is None else np.broadcast_to(occ, (len(v),)) if np.ndim(occ) == 0 else np.asarray(occ, float).ravel()); o[4] += len(v)


def quads(a, b, wrap=False):
    i, j = np.meshgrid(np.arange(a - (not wrap)), np.arange(b - 1), indexing="ij"); p = i * b + j; q = (i + 1) % a * b + j
    return np.stack([np.stack([p, q, q + 1], -1), np.stack([p, q + 1, p + 1], -1)], 2).reshape(-1, 3)


def slab(name, P, N, thick, occ=None):
    """격자 P(a, b, 3)에 두께를 준다. 가장자리는 둥글린다. N은 바깥쪽"""
    a, b = P.shape[:2]; thick = np.broadcast_to(thick, (a, b)); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, b // 2], axis=0), axis=1))]; v = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[a // 2], axis=0), axis=1))]; UV = np.stack(np.meshgrid(u, v, indexing="ij"), -1)
    top = P + N * thick[..., None]; add(name, top, quads(a, b)[:, ::1], UV, occ)
    ring = np.r_[np.arange(b) + 0, (np.arange(1, a)) * b + b - 1, (a - 1) * b + np.arange(b - 2, -1, -1), np.arange(a - 2, 0, -1) * b]      # 가장자리를 한 바퀴
    t, p, n, th = top.reshape(-1, 3)[ring], P.reshape(-1, 3)[ring], N.reshape(-1, 3)[ring], thick.ravel()[ring][:, None]; way = np.roll(t, -1, 0) - np.roll(t, 1, 0); out = norm(np.cross(n, way)); mid = P[a // 2, b // 2]; out *= np.sign(((t - mid) * out).sum(1).mean() + 1e-9)
    rows = np.stack([t, t + out * th * .35 - n * th * .15, t + out * th * .5 - n * th * .5, p + out * th * .3, p - n * .004], 1); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(t, axis=0), axis=1))]
    uv = np.stack([np.repeat(L[:, None], 5, 1), np.repeat(np.linspace(0, th.mean() * 2.2, 5)[None], len(L), 0)], -1); add(name, rows, quads(len(ring), 5, True), uv, np.repeat(C(.95, .9, .75, .5, .3)[None], len(L), 0))


def strap(name, P, N, wide, thick, closed=False, occ=1.0):
    """길 P를 따라가는 가죽끈. 앞뒤가 도톰하다"""
    k = len(P); t = norm(np.roll(P, -1, 0) - np.roll(P, 1, 0) if closed else np.gradient(P, axis=0)); N = norm(N - t * (N * t).sum(1, keepdims=True)); s = np.cross(N, t); wide = np.broadcast_to(wide, k)[:, None]
    sec = [(-.5, 0), (-.5, .7), (-.42, 1), (0, 1.12), (.42, 1), (.5, .7), (.5, 0), (-.5, 0)]; rows = np.stack([P + s * wide * a + N * thick * b for a, b in sec], 1); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    uv = np.stack([np.repeat(L[:, None], 8, 1), np.array([a for a, _ in sec])[None] * wide], -1); add(name, rows, quads(k, 8, closed), uv, np.repeat(C(.6, .85, 1, 1, 1, .85, .6, .5)[None] * occ, k, 0))


def tube(name, P, R, sides=14, cap=True, occ=1.0, squash=None):
    """길 P를 따라가는 둥근 관. R은 굵기, squash는 (방향, 비율)"""
    P = np.asarray(P, float); k = len(P); t = norm(np.gradient(P, axis=0)); R = np.broadcast_to(R, (k,) if np.ndim(R) < 2 else np.shape(R)); ref = C(1, 0, 0) if abs(t[:, 0]).mean() < .7 else C(0, 1, 0); a = [norm(np.cross(t[0], np.cross(ref, t[0])))]
    for i in range(1, k): a.append(norm(a[-1] - t[i] * (a[-1] @ t[i])))
    a = np.array(a); b = np.cross(t, a); th = np.linspace(0, 2 * np.pi, sides + 1); r = R[:, None] * np.ones(sides + 1) if R.ndim == 1 else R
    q = P[:, None] + (a[:, None] * np.cos(th)[None, :, None] + b[:, None] * np.sin(th)[None, :, None]) * r[..., None]
    if cap: q = np.concatenate([np.repeat(P[:1, None], sides + 1, 1), q, np.repeat(P[-1:, None], sides + 1, 1)]); r = np.concatenate([r[:1] * 0, r, r[-1:] * 0])
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q[:, 0], axis=0), axis=1))]; uv = np.stack(np.broadcast_arrays(L[:, None], th[None] * max(np.max(R), .004)), -1); o = np.broadcast_to(np.asarray(occ, float).reshape(-1, 1) if np.ndim(occ) else C(occ)[:, None], (k, sides + 1)); o = np.concatenate([o[:1], o, o[-1:]]) if cap else o
    add(name, q, quads(len(q), sides + 1), uv, o)


def spline(p, k):
    p = np.asarray(p, float); n = len(p); t = np.linspace(0, n - 1, k); i = np.minimum(t.astype(int), n - 2); u = (t - i)[:, None]; g = lambda j: p[np.clip(j, 0, n - 1)]; a, b, c, e = g(i - 1), g(i), g(i + 1), g(i + 2)
    return .5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - e) * u ** 2 + (3 * b - a - 3 * c + e) * u ** 3)


# ---------- 안장 ----------
AX = 1.24                                             # 몸통 가운데의 높이


def skin(th, z, off):
    """등에서 th만큼 돌아간 자리의 살갗에서 off만큼 뜬 점과 바깥쪽"""
    sh = np.shape(th); th, z, off = [np.broadcast_to(a, sh).ravel() for a in (th, z, off)]; o = np.c_[np.zeros(len(z)), np.full(len(z), AX), z]; w = np.c_[np.sin(th), np.cos(th), np.zeros(len(z))]; r = cast(o, w)
    return (o + w * (r + off)[:, None]).reshape(*sh, 3)


def smooth(P, loops):
    for _ in range(loops):
        q = P.copy(); q[1:-1] = (P[:-2] + P[2:] + 2 * P[1:-1]) / 4; P = q.copy(); P[:, 1:-1] = (q[:, :-2] + q[:, 2:] + 2 * q[:, 1:-1]) / 4
    return P


def out_of(P):
    n = norm(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); s = np.sign((n * (P - C(0, AX - .2, 0) * 1)).sum(-1).mean()); return n * s


# 모직 깔개
th, z = np.meshgrid(np.linspace(-1.32, 1.32, 61), np.linspace(-.46, .44, 41), indexing="ij"); fold = noise(np.stack([th * .8, th * 0, z], -1), 7.0)
P = smooth(skin(th, z, .010 + .004 * fold * step(.5, 1.1, np.abs(th))), 2); slab("cloth__saddlepad", P, out_of(P), .013, .82 + .18 * step(-1, .5, fold))
for g in (0, -1): strap("cloth__saddletrim", P[:, g] + out_of(P)[:, g] * .012, out_of(P)[:, g], .040, .006)
for g in (0, -1): strap("cloth__saddletrim", P[g] + out_of(P)[g] * .012, out_of(P)[g], .040, .006)

# 나무 틀에 가죽을 씌운 앉는 자리: 앞테와 뒤테가 솟고 가운데가 깊다
th, s = np.meshgrid(np.linspace(-1, 1, 45), np.linspace(-1, 1, 57), indexing="ij"); zz = np.where(s > 0, s * .245, s * .315) + .035
half = np.interp(s, [-1, -.7, -.2, .35, .75, 1], [.60, .66, .50, .42, .50, .46]); arc = np.abs(th)
rise = .034 + .125 * step(.42, .97, s) ** 1.25 * (1 - arc ** 2.2 * .72) + .165 * step(-.30, -1.0, s) ** 1.15 * (1 - arc ** 2.6 * .80) + .010 * (1 - arc ** 2)
base = skin(th * half * 1.12, zz, 0 * zz); up = smooth(base, 6); P = up + C(0, 1, 0) * (rise * (1 - .55 * arc))[..., None] + np.stack([th * .018, 0 * th, .055 * step(.5, 1, s) - .075 * step(-.4, -1, s)], -1) * (1 - .5 * arc[..., None])
P = smooth(P, 2); N = out_of(P); slab("leather__saddle", P, N, .022, np.clip(1 - .35 * step(.15, 0, np.abs(np.abs(s) - .42)) * (1 - arc), .5, 1)); SEAT = P
for g in (0, -1): strap("leather__tack", P[:, g] + N[:, g] * .020, N[:, g], .030, .008)                    # 테를 두른 가죽
horn = P[len(P) // 2, -1] + C(0, .03, 0)

# 옆 날개와 배띠, 등자
for g in (1, -1):
    u, w = np.meshgrid(np.linspace(0, 1, 25), np.linspace(0, 1, 21), indexing="ij"); a = .42 + u * 1.03; mid = .10 + .05 * u; wide = .155 * (1 - .30 * step(.6, 1.0, u) ** 2) * (1 + .10 * np.sin(u * 3)); q = skin(g * a, mid + (w - .5) * 2 * wide, np.full(u.shape, .032)); q = smooth(q, 2); n = out_of(q); slab("leather__saddle", q, n, .008, .9)
    k = np.r_[[(i, 0) for i in range(4, 25)], [(24, j) for j in range(1, 21)], [(i, 20) for i in range(23, 3, -1)]]; e = q[k[:, 0], k[:, 1]] * .94 + q[k[:, 0], 10] * .06; strap("cloth__stitch", e + n[k[:, 0], k[:, 1]] * .008, n[k[:, 0], k[:, 1]], .0035, .0016)
    top = skin(np.array([g * .62, g * .78, g * .92]), np.array([.115, .120, .125]), np.array([.046, .046, .046])); x = top[-1][0]; path = spline([*top, C(x + g * .016, 1.18, .135), C(x + g * .020, 1.02, .150), C(x + g * .022, .905, .158)], 26); strap("leather__tack", path, np.tile(C(g, .15, 0), (26, 1)), .030, .005)
    c = path[-1] + C(g * .002, -.050, .002); a = np.linspace(-.12, np.pi + .12, 25); arch = c + np.stack([np.cos(a) * .066 * g, np.sin(a) * .088 - .035, 0 * a], -1); tube("steel__stirrup", arch, .0065, 10)
    tread = np.linspace(-1, 1, 9); v, w = np.meshgrid(tread * .068, np.linspace(-.026, .026, 5), indexing="ij"); p = c + np.stack([v * g, -.045 + 0 * v, w], -1); slab("steel__stirrup", p, np.tile(C(0, 1, 0), (9, 5, 1)), .008); STIR = c if g > 0 else STIR
    b = skin(np.array([g * 1.42]), np.array([.235]), np.array([.022]))[0]; t = np.linspace(0, 2 * np.pi, 21); tube("steel__stirrup", b + np.stack([0 * t, np.sin(t) * .026, np.cos(t) * .024], -1), .0035, 8, False)
a = np.linspace(1.30, 2 * np.pi - 1.30, 60); q = skin(a, .235 + 0 * a, .008 + 0 * a); strap("leather__tack", q, norm(q - C(0, AX - .25, .235)), .075, .007)

# ---------- 굴레 ----------
TOP, TIP = C(0, 1.700, 1.355), C(0, 1.355, 1.590); HD = norm(TIP - TOP); FR = norm(np.cross(HD, C(1, 0, 0))); FR = FR if FR[1] > 0 else -FR; LONG = np.linalg.norm(TIP - TOP)


def face(t, phi, off=.004, tilt=0.0):
    """머리를 따라 t(정수리 0, 입 1), 이마에서 phi만큼 돌아간 자리. tilt면 이마 쪽이 아래로 기운다"""
    t, phi = np.broadcast_arrays(np.asarray(t, float), np.asarray(phi, float)); o = TOP + HD * (t * LONG)[:, None]; w = norm(FR * np.cos(phi)[:, None] + C(1, 0, 0) * np.sin(phi)[:, None] + HD * (tilt * np.cos(phi))[:, None] if np.ndim(tilt) or tilt else FR * np.cos(phi)[:, None] + C(1, 0, 0) * np.sin(phi)[:, None]); r = cast(o, w); return o + w * (r + off)[:, None], w


def even(P, loops=3):
    for _ in range(loops): P[1:-1] = (P[:-2] + P[2:] + 2 * P[1:-1]) / 4
    return P


a = np.linspace(0, 2 * np.pi, 49)[:-1]; q, w = face(.66 + 0 * a, a, .004); strap("leather__bridle", q, w, .026, .005, True)                                       # 코끈
a = np.linspace(-1.45, 1.45, 33); q, w = face(.10 + .05 * np.abs(a) ** 2 / 2, a, .006); strap("leather__bridle", even(q), w, .024, .005)                          # 이마끈
RING = {}
for g in (1, -1):
    t = np.linspace(.06, .88, 30); q, w = face(t, g * np.interp(t, [0, .3, .66, .9], [1.62, 1.66, 1.70, 1.74]), .006); strap("leather__bridle", even(q), w, .020, .005)      # 볼끈
    c = q[-1] + w[-1] * .006 + HD * .030; k = np.linspace(0, 2 * np.pi, 25); tube("steel__bit", c + FR * np.cos(k)[:, None] * .036 + HD * np.sin(k)[:, None] * .036, .0045, 8, False); RING[g] = c
    for m in (.10, .66): b, w = face([m], [g * 1.66], .012); k = np.linspace(0, 2 * np.pi, 15); tube("steel__bit", b[0] + FR * np.cos(k)[:, None] * .014 + HD * np.sin(k)[:, None] * .016, .0028, 6, False)
tube("steel__bit", np.linspace(RING[1], RING[-1], 9), .006, 8)
back = -FR * 0 + norm(C(0, 1, -.42)); a = np.linspace(-1.75, 1.75, 41); o = np.tile(TOP + HD * .02, (41, 1)); w = norm(back * np.cos(a)[:, None] + C(1, 0, 0) * np.sin(a)[:, None] + HD * (.10 * np.abs(np.sin(a)))[:, None]); q = o + w * (cast(o, w) + .006)[:, None]; strap("leather__bridle", even(q, 6), w, .026, .005)       # 귀 뒤로 넘어가는 끈
a = np.linspace(1.5, 2 * np.pi - 1.5, 33); q, w = face(.16 + 0 * a, a, .006); strap("leather__bridle", even(q), w, .016, .004)                                    # 턱 밑 끈

# ---------- 안장에 앉은 사람의 다리 ----------
for g in (1, -1):
    m = C(g, 1, 1); st = STIR * C(1, 1, 1); ankle = st + C(-.004, .055, -.055); hip = C(.105, 1.745, -.045); knee = C(.318, 1.520, .335)
    mid = (hip + knee) / 2 + C(.034, .060, .02); path = spline([hip + C(-.01, .01, -.10), hip, mid, knee + C(0, .012, -.03), knee + C(.022, -.055, .008), (knee + ankle) / 2 + C(.010, .04, -.035), ankle + C(0, .10, -.004)], 54); s = np.linspace(0, 1, 54)
    R = np.interp(s, [0, .17, .34, .50, .58, .68, .84, 1], [.098, .102, .094, .078, .074, .070, .068, .060]) / .92; ang = np.linspace(0, 2 * np.pi, 29); wr = noise(np.stack([np.repeat(s[:, None] * 5.5, 29, 1), np.cos(ang)[None] * .55 + 0 * s[:, None], np.sin(ang)[None] * .55 + 0 * s[:, None]], -1), 2.6); bend = np.exp(-((s - .52) / .13) ** 2)[:, None]
    RR = R[:, None] * (1 + .030 * wr + .055 * bend * np.sin(s[:, None] * 88 + wr * 1.3) * step(.2, -.8, np.cos(ang - 1.0))[None]); tube("cloth__ridertrousers", path * m, RR, 28, True, .92 - .12 * bend[:, 0])
    # 장화: 목이 접히고 발등이 등자에 걸린다
    a2 = ankle + C(0, .215, -.022); top = spline([a2 + C(0, .035, 0), a2, ankle + C(0, .10, -.006), ankle + C(0, .02, -.004), ankle + C(0, -.028, .024)], 30); s = np.linspace(0, 1, 30); R = np.interp(s, [0, .05, .12, .16, .5, .8, 1], [.078, .083, .080, .071, .064, .050, .052]) / .92; wr = noise(np.stack([s * 9, s * 0, s * 0], -1), 3.0)
    tube("leather__riderboots", top * m, R * (1 + .025 * wr), 24, True)
    foot = spline([ankle + C(-.002, -.034, -.050), ankle + C(0, -.022, .0), ankle + C(.003, -.030, .075), ankle + C(.006, -.040, .140), ankle + C(.008, -.046, .185)], 26); s = np.linspace(0, 1, 26); k = np.linspace(0, 2 * np.pi, 25); R = np.interp(s, [0, .06, .3, .62, .88, .97, 1], [.020, .040, .045, .043, .036, .022, .010]) / .92
    RR = R[:, None] * (1 - .28 * step(.2, .9, -np.sin(k))[None] * 1); tube("leather__riderboots", foot * m, R, 24, True)

# ---------- 고삐를 쥔 팔의 소매. 팔 모형의 좌표(손목에서 팔꿈치까지 +z) ----------
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=ARM); ob = bpy.data.objects["cloth__sleeve"]; w = np.array([ob.matrix_world @ p.co for p in ob.data.vertices]); w = np.c_[w[:, 0], w[:, 2], -w[:, 1]]
s = np.linspace(0, 1, 60); z = .148 + s * .372; mid = np.array([w[np.abs(w[:, 2] - a) < .025].mean(0) * C(1, 1, 0) + C(0, 0, a) for a in z]); R = np.array([np.median(np.linalg.norm((w[np.abs(w[:, 2] - a) < .025] - m)[:, :2], axis=1)) for a, m in zip(z, mid)]); R = np.interp(s, [0, .5, 1], [R[2] * .90, R[30] * .84, R[-3] * .84])
ang = np.linspace(0, 2 * np.pi, 41); q = np.stack([np.repeat(s[:, None] * 3.2, 41, 1) + .5 * np.sin(ang)[None], np.cos(ang)[None] + 0 * s[:, None], np.sin(ang)[None] + 0 * s[:, None]], -1); deep = noise(q, 1.7) * .6 + np.abs(noise(q + 4, 2.9)) * -.55 + .22; near = step(0, .10, s)[:, None]
tube("cloth__ridersleeve", mid, R[:, None] * (1 + .055 * deep * near + .06 * np.exp(-((s - .012) / .018) ** 2)[:, None]), 40, True, 1.0)

print("고삐가 묶이는 자리", RING[1].round(4), "앉는 자리", SEAT[22, 26].round(3), "앞테", horn.round(3), "등자", STIR.round(3))

# ---------- 내보내기 ----------
bpy.ops.wm.read_factory_settings(use_empty=True); bl = lambda a: np.stack([a[..., 0], -a[..., 2], a[..., 1]], -1)
for name, (vs, fs, uvs, occ, _) in parts.items():
    v, f, uv, o = np.concatenate(vs), np.concatenate(fs), np.concatenate(uvs), np.concatenate(occ); v = v - (0 if name == "cloth__ridersleeve" else J["head" if name in ("leather__bridle", "steel__bit") else "spine_2"])
    g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); f = f[np.linalg.norm(g, axis=1) > 1e-10]
    me = bpy.data.meshes.new(name); me.from_pydata(bl(v).tolist(), [], f.tolist()); me.polygons.foreach_set("use_smooth", [True] * len(f)); me.uv_layers.new(name="uv").data.foreach_set("uv", uv[f.ravel()].ravel().astype(np.float32)); me.color_attributes.new("Color", "FLOAT_COLOR", "POINT").data.foreach_set("color", np.c_[o, o, o, np.ones(len(o))].astype(np.float32).ravel())
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    print(" ", name, len(v), "점", len(f), "면")
import bmesh
for ob in bpy.data.objects:                           # 면의 앞뒤를 덩어리마다 바깥으로 맞춘다
    b = bmesh.new(); b.from_mesh(ob.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-6); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(ob.data); b.free(); ob.data.materials.append(bpy.data.materials.new(ob.name))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_normals=True, export_tangents=True, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_materials="EXPORT", export_animations=False)
