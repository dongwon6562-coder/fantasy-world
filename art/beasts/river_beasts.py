"""큰 강의 적 셋의 몸: 강악어, 바위집게, 강의 큰 뱀.

gv python river_beasts.py <작업 폴더> <모형 폴더> [croc|crab|serpent ...]
미터, y가 위, 앞이 +z, 왼쪽이 +x. 악어와 뱀의 등뼈는 곧게 만들고 게임이 scale.gdshader로 휜다.
정점 색: RGB 색, A 젖은 정도. UV: 몸을 두른 길이와 몸을 따라 잰 길이(m). 비늘은 셰이더가 그린다.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = sys.argv[2]; WANT = sys.argv[3:]
sys.argv[1:] = [sys.argv[1]]
from wolf_body import ball, cone, cut, join, mesh, slope          # noqa: E402
sys.path.insert(0, os.path.join(HERE, "../forest"))
import glb          # noqa: E402
import fast_simplification as fs          # noqa: E402

V = lambda *a: np.array(a, float)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
mix = lambda a, b, t: a + (b - a) * np.clip(t, 0, 1)[:, None]
half = lambda q: np.stack([np.abs(q[..., 0]), q[..., 1], q[..., 2]], -1)


def lump(x, f, s):
    q = x * f + s; return (np.sin(q[..., 0] * 1.7 + np.sin(q[..., 1] * 2.3)) + np.sin(q[..., 1] * 2.1 + np.sin(q[..., 2] * 1.9)) + np.sin(q[..., 2] * 1.6 + np.sin(q[..., 0] * 2.7))) / 3


def add(M, name, fn, lo, hi, step, count, paint, wet=.4, axis=None, occ=(.02, .06, .14)):
    v, f = mesh(fn, V(*lo), V(*hi), step)
    if len(f) > count: v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - count / len(f))
    used, f = np.unique(f, return_inverse=True); v, f = v[used].astype(float), f.reshape(-1, 3); n = slope(fn, v, step * .35); g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); flip = (g * n[f].sum(1)).sum(1) < 0; f[flip] = f[flip][:, ::-1]
    s = np.ones(len(v))
    for h in occ: s -= .24 * np.clip(1 - fn(v + n * h) / h, 0, 1)
    c = paint(v, n); w = wet(v, n) if callable(wet) else np.full(len(v), wet)
    uv = np.stack([np.abs(v[:, 0]) * np.abs(n[:, 1]) + v[:, 1] * np.abs(n[:, 0]), v[:, 2]], -1) if axis is None else axis(v, n)
    M.add(name, v, f, uv, n, np.c_[c * np.clip(s, .2, 1)[:, None], w]); print(name, len(f), v.min(0).round(2), v.max(0).round(2), flush=True); return v, f, n


def line(q, pts, rs, k=.02, flat=(1, 1, 1)):
    d = cone(q, pts[0], pts[1], rs[0], rs[1], flat)
    for i in range(1, len(pts) - 1): d = join(d, cone(q, pts[i], pts[i + 1], rs[i], rs[i + 1], flat), k)
    return d


# ---------------------------------------------------------------- 강악어 (길이 4.9m)
def croc():
    M = glb.Model(); JAW = V(0, .315, 1.20)
    def rows(x, z0, z1, step, cols, high, wide):          # 등의 골침 줄
        d = np.full(x.shape[:-1], 9.); z = x[..., 2]; k = np.clip(np.round((z - z0) / step), 0, round((z1 - z0) / step)); zz = z0 + k * step
        for cx, cy in cols:
            q = np.stack([x[..., 0], x[..., 1] - cy(zz), z - zz], -1); d = np.minimum(d, cone(q, (cx, -.02, .045), (cx * 1.02, high, -.035), wide, wide * .25, (.72, 1, 1)))
        return d
    top = lambda z: .34 + .268 * np.sqrt(np.clip(1 - ((z - .1) / 1.28) ** 2, .30, 1))
    def body(q):
        x = half(q); d = ball(x, (0, .34, .10), (.47, .275, 1.10)); d = join(d, ball(x, (0, .27, .0), (.44, .21, .95)), .06)
        d = join(d, line(x, [(0, .35, .8), (0, .37, 1.12), (0, .38, 1.38)], (.27, .225, .17), .08, (1.18, .95, 1)), .10)          # 목
        d = join(d, line(x, [(0, .395, 1.28), (0, .385, 1.55), (0, .368, 1.95), (0, .366, 2.24)], (.165, .125, .092, .088), .05, (1.5, .72, 1)), .05)          # 위턱
        d = join(d, ball(x, (.175, .39, 1.27), (.085, .085, .15)), .05)          # 턱 근육
        d = join(d, ball(x, (.088, .485, 1.440), (.052, .055, .085)), .03); d = join(d, ball(x, (.045, .430, 2.235), (.042, .030, .055)), .025)          # 눈두덩, 콧구멍 둔덕
        d = cut(d, ball(x, (.040, .462, 2.245), (.012, .018, .022)), .008); d = cut(d, ball(x, (0, .47, 1.66), (.045, .030, .16)), .03)
        d = join(d, ball(x, (.135, .345, 1.93), (.030, .035, .07)), .03)          # 물결치는 입술
        d = cut(d, x[..., 1] * -1 + .318 + 99. * (x[..., 2] < 1.17), .015) if False else np.maximum(d, np.where(x[..., 2] > 1.20, .322 + .012 * np.sin(x[..., 2] * 17) - x[..., 1], -9))
        d = join(d, line(x, [(0, .34, -.7), (0, .345, -1.1), (0, .32, -1.7), (0, .27, -2.3), (0, .235, -2.72)], (.285, .215, .135, .070, .012), .08, (.84, 1.08, 1)), .12)          # 꼬리
        d = join(d, ball(x, (.34, .30, .62), (.13, .15, .18)), .07); d = join(d, ball(x, (.33, .30, -.62), (.14, .17, .22)), .08)          # 어깨와 엉덩이
        d = join(d, rows(x, -.92, .88, .155, [(.060, top), (.170, lambda z: top(z) - .030), (.275, lambda z: top(z) - .085)], .050, .046), .022)
        d = join(d, rows(x, 1.0, 1.16, .08, [(.07, lambda z: .575), (.15, lambda z: .545)], .035, .036), .02)
        tail = lambda z: np.interp(z, [-2.72, -2.3, -1.7, -1.1, -.9], [.245, .345, .465, .575, .600]); d = join(d, rows(x, -1.55, -1.0, .115, [(.085, lambda z: tail(z) - .012)], .085, .042), .018); d = join(d, rows(x, -2.62, -1.66, .105, [(.0, tail)], .115, .040), .018)
        return d + .0035 * lump(q, 30, 2)
    def low(q):          # 아래턱. 원점은 턱의 관절
        x = half(q + JAW); d = line(x, [(0, .285, 1.14), (0, .275, 1.5), (0, .285, 1.95), (0, .290, 2.20)], (.150, .110, .072, .070), .05, (1.5, .55, 1)); d = join(d, ball(x, (.16, .29, 1.25), (.07, .06, .13)), .04); d = np.maximum(d, x[..., 1] - .318 - .012 * np.sin(x[..., 2] * 17)); return cut(d, line(x, [(0, .345, 1.35), (0, .335, 1.9), (0, .335, 2.12)], (.085, .050, .040), .03, (1.5, .5, 1)), .01) + .002 * lump(q, 40, 6)
    OL, DARK, PALE, GUM = V(.085, .085, .040), V(.022, .024, .014), V(.34, .31, .18), V(.36, .13, .10)
    def paint(p, n, off=V(0, 0, 0)):
        p = p + off; w = lump(p, 7, 2) * .5 + lump(p, 19, 4) * .5; c = mix(np.tile(OL, (len(p), 1)), DARK, ss(-.1, .55, w)); z = p[:, 2]
        c = mix(c, DARK * .8, ss(.35, .75, np.sin(z * 7.5 + w * 1.6) + .25 * w) * ss(1.2, .8, z) * .85); c = mix(c, PALE, ss(.15, -.55, n[:, 1] + .25 * w) * ss(.36, .22, p[:, 1])); c = mix(c, V(.15, .145, .055), ss(.55, .70, p[:, 1]) * .5 * ss(-.4, .5, w))
        return mix(c, GUM, (z > 1.24) * ss(-.6, -.95, n[:, 1]) * (p[:, 1] > .30) * (off[1] == 0))
    add(M, "croc", body, (-.64, .0, -2.80), (.64, .78, 2.42), .0165, 12500, paint, lambda p, n: .55 + .25 * (n[:, 1] < 0))
    add(M, "croc_jaw", low, (-.34, -.20, -.16), (.34, .10, 1.16), .010, 2200, lambda p, n: mix(paint(p, n, JAW), GUM, ss(.5, .9, n[:, 1]) * (p[:, 2] > .08)), .6)
    def teeth(q, up):          # 이빨
        x = half(q + (JAW if not up else 0)); d = np.full(x.shape[:-1], 9.); g = np.random.default_rng(4 + up)
        for i, z in enumerate(np.linspace(1.36, 2.29, 15) + (.03 if up else 0)):
            wide = np.interp(z, [1.25, 1.55, 1.95, 2.2, 2.33], [.215, .172, .128, .118, .060]) + .018 * np.sin(z * 17); l = (.034 + .030 * g.random()) * (1.5 if i in (4, 5, 11, 12) else 1); y = .326 if up else .312; d = np.minimum(d, cone(x, (wide, y, z), (wide + .006, y - l if up else y + l, z), .0125, .002))
        return d
    for up in (1, 0): add(M, "croc_teeth" + ("" if up else "_low"), lambda q: teeth(q, up), (-.25, -.10 if not up else .22, .08 if not up else 1.28), (.25, .12 if not up else .36, 1.20 if not up else 2.42), .0065, 2000, lambda p, n: np.tile(V(.62, .55, .38), (len(p), 1)), .6)
    eye = lambda q: ball(half(q), (.118, .492, 1.462), (.034, .034, .036)); add(M, "croc_eyes", eye, (-.17, .44, 1.40), (.17, .55, 1.52), .006, 500, lambda p, n: mix(np.tile(V(.62, .40, .06), (len(p), 1)), V(.004, .004, .003), np.exp(-((p[:, 2] - 1.470) / .0065) ** 2 * 1.0) * ss(.3, .7, np.abs(n[:, 0]))), 1.)
    leg = lambda L, a, b, c: (lambda q: join(line(q, [(0, 0, 0), (L * .45, .01, 0), (L, 0, 0)], (a, b, c), .03) + .003 * lump(q, 40, 1), ball(q, (L, 0, 0), (c * 1.15,) * 3), .02))
    skin = lambda p, n: mix(np.tile(OL, (len(p), 1)), DARK, ss(-.2, .5, lump(p, 16, 3)))
    add(M, "croc_femur", leg(.34, .115, .100, .070), (-.14, -.14, -.14), (.44, .14, .14), .012, 700, skin, .5); add(M, "croc_tibia", leg(.30, .078, .066, .046), (-.10, -.10, -.10), (.37, .10, .10), .010, 600, skin, .5)
    def foot(q):          # 발목에서 발끝으로 +x. 물갈퀴가 있다. 게임은 x를 발 쪽으로 둔다
        d = ball(q, (.02, 0, 0), (.055, .045, .055))
        for i, a in enumerate((-.62, -.28, .05, .38, .72)): e = V(np.cos(a), 0, np.sin(a)); d = join(d, line(q, [(0, -.005, 0), tuple(e * .14 + V(0, .012, 0)), tuple(e * .215 - V(0, .008, 0))], (.030, .022, .014), .012), .018); d = join(d, cone(q, e * .21 - V(0, .006, 0), e * .275 - V(0, .028, 0), .0115, .002), .004)
        return join(d, np.maximum(np.maximum(np.abs(q[..., 1] + .002) - .007, np.hypot(q[..., 0], q[..., 2]) - .165), np.abs(np.arctan2(q[..., 2], q[..., 0] + 1e-9) - .05) - .68), .01)
    add(M, "croc_foot", foot, (-.06, -.06, -.24), (.30, .06, .26), .0075, 900, lambda p, n: mix(skin(p, n), V(.02, .018, .014), ss(.20, .23, np.hypot(p[:, 0], p[:, 2]))), .5)
    M.save(os.path.join(OUT, "croc.glb"))


# ---------------------------------------------------------------- 바위집게 (등딱지의 폭 2.3m, 크기 1)
def crab():
    M = glb.Model(); g = np.random.default_rng(31); G = g.normal(0, 1, (60, 3)); G /= np.linalg.norm(G, axis=1)[:, None]
    MUD, RED, SHELLC, MOSS, ROCK, BONE = V(.030, .024, .017), V(.070, .026, .013), V(.120, .080, .050), V(.034, .046, .010), V(.105, .098, .085), V(.34, .28, .20)
    def shell(q):
        x = half(q); c = V(0, .62, -.06); k = (q - c) / V(1.22, .66, .96); d = (np.max([k @ a - (.80 + .17 * ((i * 7) % 5) / 5) for i, a in enumerate(G[:34])], 0)) * .74          # 바위의 모난 면
        d = join(d, ball(x, (0, .58, .0), (1.06, .44, .90)), .10); d = np.maximum(d, -(q[..., 1] - .28 - .05 * lump(q, 3, 4)))
        for i in range(9): a = i * 2.4; d = join(d, ball(q, (np.cos(a) * (.35 + .07 * i), 1.02 - .05 * i, np.sin(a) * (.25 + .06 * i) - .1), (.16 + .05 * (i % 3), .13, .17)), .05)          # 얹힌 돌
        rim = line(x, [(0, .47, .90), (.45, .47, .84), (.90, .46, .52), (1.10, .44, .05), (1.0, .42, -.50)], (.085, .085, .09, .08, .06), .04); d = join(d, rim, .06)
        for px, pz, l in ((.18, .93, .15), (.42, .90, .18), (.66, .76, .20), (.88, .58, .22), (1.05, .32, .22), (1.14, .05, .18)): d = join(d, cone(x, (px, .47, pz), (px * 1.12, .50, pz + .12 - .1 * (px > 1)), .062, .010), .02)          # 앞 가장자리의 이빨
        return d + .012 * lump(q, 9, 3) + .006 * lump(q, 23, 7)
    def belly(q):
        x = half(q); d = ball(x, (0, .42, .02), (.90, .24, .76)); d = join(d, ball(x, (0, .42, .62), (.46, .17, .22)), .06)
        for i in range(5): d = cut(d, cone(x, (.0, .17 + .02 * i, .45 - .22 * i), (.8, .24, .50 - .25 * i), .012, .020), .03)
        for e in (.12, .28): d = join(d, cone(x, (e, .47, .80), (e * .8, .26, .84), .070, .045), .03)          # 입을 덮은 판
        return d + .004 * lump(q, 20, 2)
    def rock_paint(p, n):
        w = lump(p, 4, 1) * .5 + lump(p, 11, 5) * .5; c = mix(np.tile(ROCK, (len(p), 1)), ROCK * .45, ss(-.1, .6, w)); c = mix(c, MOSS, ss(.35, .85, n[:, 1] + .35 * w) * .9); c = mix(c, V(.10, .11, .085), ss(.0, .5, lump(p, 2.3, 9)) * .4); return mix(c, mix(np.tile(RED, (len(p), 1)), MUD, ss(-.2, .5, w)), ss(.60, .50, p[:, 1] + .05 * w))
    flesh = lambda p, n: mix(mix(np.tile(RED, (len(p), 1)), MUD, ss(-.3, .5, lump(p, 9, 3))), BONE * .6, ss(-.55, -.95, n[:, 1]) * .6)
    add(M, "shell", shell, (-1.50, .18, -1.22), (1.50, 1.45, 1.22), .030, 9000, rock_paint, lambda p, n: .30 + .4 * (p[:, 1] < .5)); add(M, "belly", belly, (-1.0, .12, -.84), (1.0, .68, 1.0), .026, 2600, lambda p, n: mix(np.tile(BONE * .55, (len(p), 1)), MUD, ss(-.2, .6, lump(p, 7, 2))), .6)
    # 따개비와 물풀
    V_, F_, N_, C_ = [], [], [], []; sv, sf, _ = None, None, None
    for i in range(64):
        a = g.uniform(0, 6.28); r = g.uniform(.2, 1.0); x0, z0 = np.cos(a) * r * 1.05, np.sin(a) * r * .85; ys = np.linspace(1.5, .3, 120); d = shell(np.stack([np.full(120, x0), ys, np.full(120, z0)], -1)); h = np.argmax(d < 0)
        if h == 0: continue
        p = V(x0, ys[h], z0); n = slope(shell, p[None], .01)[0]; u = np.cross(n, [.3, .1, 1]); u /= np.linalg.norm(u); w = np.cross(n, u); s = g.uniform(.022, .055); k = 8; prof = [(1., -.1, .6), (.62, .9, 1.), (.40, .95, 1.), (.30, .35, .15)]; b = len(V_)
        for rr, hh, t in prof:
            for j in range(k): q = j / k * 2 * np.pi; e = u * np.cos(q) + w * np.sin(q); V_.append(p + e * rr * s + n * hh * s); N_.append(e * (1 if rr > .35 else -1) * .8 + n * .5); C_.append([*(V(.26, .24, .20) * t * (1 - .15 * (j % 2))), .3])
        for m in range(3):
            for j in range(k): A, B = b + m * k + j, b + m * k + (j + 1) % k; F_ += [[A, B, B + k], [A, B + k, A + k]]
    v, f, n = np.array(V_), np.array(F_), np.array(N_); n /= np.linalg.norm(n, axis=1)[:, None]; cr = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); fl = (cr * n[f].sum(1)).sum(1) < 0; f[fl] = f[fl][:, ::-1]; M.add("barnacles", v, f, v[:, :2], n, np.array(C_)); print("barnacles", len(f))
    # 눈자루
    stalk = lambda q: line(q, [(0, 0, 0), (.02, .13, .02), (.015, .25, .03)], (.045, .034, .040), .02); add(M, "stalk", stalk, (-.08, -.06, -.08), (.10, .32, .12), .009, 400, flesh, .6); add(M, "eye", lambda q: ball(q, (.015, .285, .035), (.042, .054, .042)), (-.07, .2, -.05), (.1, .38, .12), .010, 400, lambda p, n: np.tile(V(.006, .006, .008), (len(p), 1)), 1.)
    # 걷는 다리: 거미와 같은 이름. +x로 뻗는다
    def limb(L, a, b, c, flat=1.35, spikes=0):
        def fn(q):
            x = q.copy(); d = line(x, [(0, 0, 0), (L * .5, .015, 0), (L, 0, 0)], (a, b, c), .03, (1, flat, 1)); d = join(d, ball(x, (0, 0, 0), (a * 1.1,) * 3), .03)
            for i in range(spikes): d = join(d, cone(x, (L * (.2 + .7 * i / spikes), b * flat * .8, 0), (L * (.27 + .7 * i / spikes), b * flat * 1.35, 0), .022, .004), .012)
            return d + .004 * lump(q, 24, 3)
        return fn
    tip = lambda p, n: mix(flesh(p, n), V(.03, .022, .018), ss(.40, .62, p[:, 0]))
    add(M, "femur", limb(.74, .100, .105, .080, 1.45, 5), (-.15, -.22, -.15), (.88, .22, .15), .016, 800, flesh, .55); add(M, "tibia", limb(.62, .078, .070, .052, 1.2, 4), (-.12, -.16, -.12), (.72, .18, .12), .013, 700, flesh, .55)
    add(M, "foot", lambda q: line(q, [(0, 0, 0), (.30, .025, 0), (.66, -.01, 0)], (.055, .042, .004), .02, (1, 1.1, 1)) + .002 * lump(q, 30, 1), (-.08, -.08, -.08), (.72, .10, .08), .011, 420, tip, .6)
    # 집게: 팔 둘, 손, 움직이는 손가락. 모두 +x로 뻗고 오른쪽은 뒤집어 쓴다
    add(M, "arm", limb(.62, .14, .165, .135, 1.15, 4), (-.2, -.26, -.24), (.84, .28, .24), .020, 900, flesh, .55); add(M, "fore", lambda q: join(limb(.40, .135, .185, .150, 1.05, 3)(q), cone(q, (.24, .10, .12), (.34, .14, .30), .05, .01), .03), (-.2, -.26, -.26), (.62, .30, .36), .018, 800, flesh, .55)
    def hand(q):
        d = ball(q, (.40, .0, 0), (.50, .30, .215)); d = join(d, ball(q, (.02, 0, 0), (.15, .15, .14)), .05); d = join(d, line(q, [(.62, -.12, 0), (1.00, -.16, .01), (1.34, -.04, .02)], (.155, .105, .018), .05, (1, 1.1, .9)), .07)
        for i in range(6): d = join(d, ball(q, (.80 + .085 * i, -.055 + .012 * i, .012), (.040, .035, .045)), .012)
        for i in range(12): a = i * 2.4; d = join(d, ball(q, (.15 + .05 * i, .21 + .05 * np.sin(a), .11 * np.cos(a)), (.035, .035, .035)), .02)
        return d + .006 * lump(q, 15, 5)
    def finger(q):          # 원점은 관절
        d = line(q, [(0, 0, 0), (.30, .135, 0), (.56, .09, .01), (.74, -.06, .02)], (.125, .105, .070, .014), .05, (1, 1.05, .85))
        for i in range(5): d = join(d, ball(q, (.20 + .09 * i, .035 + .010 * i - .018 * max(i - 2, 0), .01), (.036, .032, .04)), .012)
        return d + .005 * lump(q, 16, 2)
    dark = lambda o: (lambda p, n: mix(flesh(p, n), V(.028, .022, .020), ss(.62, .95, p[:, 0] + o)))
    add(M, "hand", hand, (-.18, -.36, -.28), (1.42, .36, .28), .021, 2600, dark(0), .6); add(M, "finger", finger, (-.16, -.16, -.15), (.80, .28, .15), .016, 1100, dark(.62), .6)
    M.save(os.path.join(OUT, "crab.glb"))


# ---------------------------------------------------------------- 강의 큰 뱀 (길이 34m)
SL = 34.


def serpent():
    M = glb.Model(); BLUE, TEAL, PALE, DEEP, GOLD = V(.012, .022, .020), V(.026, .046, .032), V(.070, .062, .034), V(.005, .007, .006), V(.120, .070, .016)
    rad = lambda s: np.interp(s, [0, 1.2, 3.5, 9, 15, 22, 28, 32, 34], [.50, .46, .55, .78, .84, .66, .38, .17, .015])
    m, k = 150, 26; s = np.linspace(0, 1, m) ** .97 * SL; a = np.linspace(0, 2 * np.pi, k + 1); S, A = np.meshgrid(s, a, indexing="ij"); r = rad(S); cx, sy = np.sin(A), np.cos(A)          # a=0이 등
    wide, high = r * (1.0 + .06 * np.abs(cx)), r * np.where(sy > 0, 1.10, .90); ridge = .10 * r * np.clip(sy, 0, 1) ** 14; P = np.stack([cx * wide, sy * high + ridge, -S], -1)
    du, dv = np.gradient(P, axis=0), np.gradient(P, axis=1); dv[:, 0] = dv[:, -1] = P[:, 1] - P[:, -2]; N = np.cross(du, dv); N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9; N *= np.sign((N[..., 0] * cx + N[..., 1] * sy).sum())
    p, n = P.reshape(-1, 3), N.reshape(-1, 3); w = lump(p, 1.1, 3) * .5 + lump(p, 3.1, 8) * .5; up = sy.reshape(-1); ring = np.sin(p[:, 2] * 2.1 + w * 1.3) + .4 * w
    c = mix(np.tile(TEAL, (len(p), 1)), BLUE, ss(-.3, .5, w)); c = mix(c, DEEP, ss(.1, .9, ring) * ss(-.3, .3, up) * .9); c = mix(c, GOLD, np.exp(-((up + .10 + .06 * w) / .09) ** 2) * .75); c = mix(c, PALE, ss(-.25, -.50, up + .05 * w)); i = np.arange((m - 1) * (k + 1)).reshape(m - 1, k + 1)[:, :k].reshape(-1); f = np.concatenate([np.stack([i, i + 1, i + k + 2], -1), np.stack([i, i + k + 2, i + k + 1], -1)]); g = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); fl = (g * n[f].sum(1)).sum(1) < 0; f[fl] = f[fl][:, ::-1]
    M.add("serpent", p, f, np.stack([((A / np.pi - 1) * r * np.pi), S], -1).reshape(-1, 2), n, np.c_[c, np.where(up < -.4, .35, .62)]); print("serpent", len(f))
    # 등지느러미: 살대마다 솟은 얇은 막. 늘 두 겹으로 보인다
    z = np.arange(1.0, 30., .125); h = (np.interp(z, [1, 3, 8, 12, 20, 30], [.35, 1.0, .85, .50, .55, .10])) * (.62 + .38 * np.abs(np.cos(z * np.pi / .75)) ** .7); rows = 4; v, col, uv = [], [], []
    for j in range(rows):
        t = j / (rows - 1); y = rad(z) * 1.12 - .06 + h * t; lean = .45 * h * t; v.append(np.stack([0 * z, y, -z - lean], -1)); rib = np.abs(np.cos(z * np.pi / .75)) ** 10; col.append(np.c_[mix(mix(np.tile(V(.016, .010, .008), (len(z), 1)), V(.050, .014, .007), np.full(len(z), t)), DEEP * 2, rib), np.full(len(z), .6)]); uv.append(np.stack([np.full(len(z), 99.), z], -1))
    v, col, uv = (np.concatenate(q) for q in (v, col, uv)); i = (np.arange(rows - 1)[:, None] * len(z) + np.arange(len(z) - 1)).reshape(-1); f = np.concatenate([np.stack([i, i + 1, i + len(z) + 1], -1), np.stack([i, i + len(z) + 1, i + len(z)], -1)]); M.add("fin", np.concatenate([v, v]), np.concatenate([f, f[:, ::-1] + len(v)]), np.concatenate([uv, uv]), np.repeat([[1., .2, 0], [-1., .2, 0]], len(v), 0), np.concatenate([col, col])); print("fin", 2 * len(f))
    JAW = V(0, -.16, .28)          # 머리. 원점은 목의 끝
    def head(q):          # 길고 납작한 두개골. 눈은 뼈마루 밑에 깊이 박혔다
        x = half(q); d = line(x, [(0, .0, -.60), (0, .03, .05), (0, .08, .62)], (.48, .48, .40), .15, (1.0, .96, 1)); d = join(d, line(x, [(0, .06, .55), (0, .03, 1.25), (0, -.02, 2.05), (0, -.05, 2.62)], (.37, .285, .205, .125), .12, (1.15, .74, 1)), .12)
        d = join(d, ball(x, (.33, -.02, .38), (.22, .22, .46)), .12); d = join(d, line(x, [(.16, .27, .10), (.27, .335, .62), (.285, .265, .98), (.19, .165, 1.42)], (.09, .125, .085, .04), .05), .06)          # 턱 근육, 눈 위로 튀어나온 뼈마루
        d = cut(d, ball(x, (.385, .165, .86), (.13, .075, .17)), .035); d = join(d, line(x, [(.24, .085, .62), (.345, .070, .90), (.24, .055, 1.25)], (.05, .055, .04), .03), .04)
        d = cut(d, ball(x, (.085, .085, 2.50), (.034, .028, .085)), .03); d = cut(d, line(x, [(.0, .36, .75), (.0, .215, 1.5), (0, .12, 2.1)], (.07, .05, .03), .03), .07); d = cut(d, line(x, [(.245, .02, 1.3), (.19, .0, 2.2)], (.030, .022), .02), .05)
        for hx, hy, hz, ex, ey, ez, r in ((.20, .33, .12, .44, .98, -1.45, .125), (.33, .24, .02, .84, .52, -1.30, .095), (.38, .06, -.02, .92, .02, -1.05, .075), (.34, -.12, -.06, .70, -.36, -.95, .060)): a, b = V(hx, hy, hz), V(ex, ey, ez); mid = a * .5 + b * .5 + V(.07, .14 if ey > 0 else -.02, -.10); d = join(d, line(x, [a, a * .45 + mid * .55, mid, b], (r, r * .82, r * .58, .006), .03), .05)          # 뒤로 휜 뿔 넷
        for i in range(8): d = join(d, cone(x, (.0, .29 - .030 * i, .55 + .25 * i), (.0, .40 - .036 * i, .44 + .25 * i), .055 - .005 * i, .006), .03)
        for i in range(6): d = join(d, cone(x, (.36 - .022 * i, -.06, .55 + .22 * i), (.46 - .030 * i, -.10, .42 + .22 * i), .035, .004), .02)          # 볼의 잔가시
        d = np.maximum(d, np.where(x[..., 2] > .28, -.165 + .03 * np.sin(x[..., 2] * 6.5) - x[..., 1], -9.)); d = cut(d, line(x, [(0, -.20, .5), (0, -.18, 2.35)], (.235, .085), .05), .04); return d + .014 * lump(q, 7, 3) + .007 * lump(q, 19, 5)
    def low(q):
        x = half(q + JAW); d = line(x, [(0, -.24, .10), (0, -.27, .8), (0, -.235, 1.6), (0, -.20, 2.44)], (.36, .24, .165, .095), .1, (1.12, .62, 1)); d = np.maximum(d, x[..., 1] + .145 - .03 * np.sin(x[..., 2] * 6.5)); d = cut(d, line(x, [(0, -.11, .5), (0, -.11, 2.25)], (.17, .07), .05, (1, .7, 1)), .03)
        for i in range(4): d = join(d, cone(x, (.05 + .05 * i, -.36 + .02 * i, .75 - .2 * i), (.07 + .09 * i, -.62 + .05 * i, .45 - .2 * i), .045, .006), .03)          # 턱의 수염 가시
        return d + .008 * lump(q, 9, 6)
    def hue(p, n, o=V(0, 0, 0)):
        p = p + o; w = lump(p, 2.5, 3) * .5 + lump(p, 7, 8) * .5; c = mix(np.tile(TEAL, (len(p), 1)), BLUE, ss(-.3, .5, w)); c = mix(c, DEEP, ss(.25, .55, p[:, 1] + .1 * w) * .8); c = mix(c, PALE, ss(-.2, -.36, p[:, 1]) * ss(.3, -.3, n[:, 1])); far = np.linalg.norm(p - V(0, .05, .35), axis=1) * (p[:, 2] < .1) * (np.abs(p[:, 0]) + np.clip(p[:, 1] - .35, 0, 9) > .46); c = mix(c, V(.20, .17, .11), ss(.75, 1.5, far)); return c
    mouth = V(.060, .010, .011)
    add(M, "head", head, (-1.05, -.55, -1.60), (1.05, 1.15, 2.85), .032, 12000, lambda p, n: mix(hue(p, n), mouth, (p[:, 2] > .35) * ss(-.45, -.9, n[:, 1]) * (p[:, 1] > -.20)), .6)
    add(M, "jaw", low, (-.50, -.56, -.40), (.50, .14, 2.34), .026, 3600, lambda p, n: mix(hue(p, n, JAW), mouth, ss(.45, .9, n[:, 1]) * (p[:, 2] > .05)), .6)
    def teeth(q, up):
        x = half(q + (0 if up else JAW)); d = np.full(x.shape[:-1], 9.)
        for i, z in enumerate(np.linspace(.72, 2.56, 12) + (.08 if up else 0)):
            wide = np.interp(z, [.5, 1.25, 2.05, 2.5, 2.68], [.345, .262, .176, .108, .03]) * (1. if up else .90); l = (.066 + .028 * np.sin(i * 2.7)) * (2.5 if i in (8, 10) and up else 1.9 if i in (9, 10) else 1); y = -.12 if up else -.15; d = np.minimum(d, line(x, [(wide, y, z), (wide * 1.05, y - l * .6 if up else y + l * .6, z + .01), (wide * .98, y - l if up else y + l, z - .05)], (.026, .016, .002), .01))
        return d
    for up in (1, 0): add(M, "teeth" + ("" if up else "_low"), lambda q: teeth(q, up), (-.42, -.48 if up else -.08, .55 if up else .25), (.42, -.06 if up else .30, 2.72 if up else 2.44), .016, 2600, lambda p, n: np.tile(V(.24, .19, .11), (len(p), 1)), .7)
    add(M, "eyes", lambda q: ball(half(q), (.300, .168, .880), (.072, .066, .085)), (-.45, .06, .72), (.45, .30, 1.0), .010, 1400, lambda p, n: mix(mix(np.tile(V(.75, .36, .03), (len(p), 1)), V(.30, .05, .01), ss(.012, .05, np.abs(p[:, 2] - .900))), V(.002, .002, .002), ss(.011, .006, np.abs(p[:, 2] - .900)) + ss(.055, .066, np.abs(p[:, 2] - .88))), 1.)
    tongue = lambda q: join(line(half(q + JAW), [(0, -.16, .45), (0, -.14, 1.0), (0, -.13, 1.45)], (.10, .075, .045), .05, (1.2, .5, 1)), line(half(q + JAW), [(0, -.13, 1.42), (.07, -.11, 1.72)], (.03, .004), .02), .03); add(M, "tongue", tongue, (-.16, -.08, .05), (.16, .14, 1.5), .014, 800, lambda p, n: np.tile(V(.055, .008, .012), (len(p), 1)), .9)
    M.save(os.path.join(OUT, "serpent.glb"))


if __name__ == "__main__":
    for name in WANT or ("croc", "crab", "serpent"): globals()[name]()
