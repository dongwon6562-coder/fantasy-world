"""안개 갈대밭의 적의 몸(0.1.75): 큰잠자리, 머리 셋 달린 물뱀, 진흙 사람의 덩어리.

gv python fen_beasts.py <작업 폴더> <모형 폴더> [fly|hydra|mud ...]
   fly.glb, hydra.glb은 game/beasts/models로, mud는 <작업 폴더>/mud.npz로(뼈는 art/fen/mudman.py가 붙인다)
"""
import inspect
import os
import sys
WANT = sys.argv[3:]
import river_beasts as B          # noqa: E402
from river_beasts import V, add, ball, cone, cut, glb, half, join, line, lump, mesh, mix, slope, ss          # noqa: E402
import numpy as np          # noqa: E402
WORK, OUT = sys.argv[1], B.OUT


# ---------------------------------------------------------------- 큰잠자리 (길이 1.5m, 날개폭 2.1m)
def fly():
    M = glb.Model(); DARK, TEAL, GOLD, BONE = V(.008, .012, .012), V(.010, .070, .066), V(.16, .105, .012), V(.20, .18, .10)
    def body(q):          # 가슴과 머리. 원점은 날개가 붙은 데
        x = half(q); d = ball(x, (0, -.06, .02), (.120, .150, .21)); d = join(d, ball(x, (0, .01, -.05), (.095, .085, .16)), .04); d = join(d, ball(x, (.05, -.09, .10), (.075, .10, .11)), .03)
        d = join(d, cone(x, (0, -.03, .18), (0, -.02, .27), .045, .040), .03); d = join(d, ball(x, (0, -.025, .335), (.105, .088, .070)), .02); d = join(d, ball(x, (0, -.072, .362), (.066, .046, .038)), .02)
        for e in (.016, .044): d = join(d, cone(x, (e + .008, -.098, .378), (e * .35, -.135, .398), .013, .003), .005)          # 턱
        d = join(d, cone(x, (.02, .045, .385), (.045, .125, .44), .006, .0015), .006)
        for s, z in ((.12, .05), (.10, -.07)): d = cut(d, cone(x, (.02, .10, z), (s, -.18, z + .06), .006, .006), .008)          # 마디의 골
        return d + .0022 * lump(q, 60, 2)
    def paint(p, n):
        w = lump(p, 22, 2) * .5 + lump(p, 51, 5) * .5; c = mix(np.tile(DARK, (len(p), 1)), TEAL, ss(-.3, .4, w + n[:, 1] * .5)); side = np.abs(np.sin((p[:, 2] - p[:, 1] * .4) * 24)); c = mix(c, GOLD, ss(.72, .9, side) * ss(.2, .8, np.abs(n[:, 0])) * (p[:, 2] < .2)); c = mix(c, DARK, ss(.33, .36, p[:, 2])); return mix(c, GOLD * .7, ss(.36, .385, p[:, 2]) * ss(.018, .008, np.abs(p[:, 1] + .066)) * ss(.05, .03, np.abs(p[:, 0])))
    add(M, "fly_body", body, (-.16, -.24, -.26), (.16, .15, .48), .0055, 3600, paint, .7)
    eye = lambda q: ball(half(q), (.060, .014, .342), (.066, .074, .064)); add(M, "fly_eyes", eye, (-.15, -.08, .27), (.15, .10, .43), .007, 900, lambda p, n: mix(np.tile(V(.006, .040, .028), (len(p), 1)), V(.040, .012, .005), ss(.0, .07, p[:, 1])), 1.)
    def tail(q):          # 꼬리의 마디 아홉. 원점은 가슴의 끝, 뒤로(-z)
        x = half(q); d = np.full(x.shape[:-1], 9.)
        for i in range(9):
            z0, z1 = -i * .118, -(i + 1) * .118; r = [.066, .060, .046, .042, .042, .044, .048, .050, .040][i]; d = join(d, cone(x, (0, 0, z0 - .012), (0, 0, z1 + .010), r, r * .94, (1, 1.05, 1)), .008)
        for a, b in (((.018, .01, -1.06), (.040, .02, -1.20)), ((.0, -.02, -1.05), (.0, -.03, -1.14))): d = join(d, cone(x, a, b, .014, .003), .01)
        return d + .0012 * lump(q, 70, 4)
    def tone(p, n): f = (-p[:, 2] / .118) % 1; c = mix(np.tile(TEAL * 1.1, (len(p), 1)), DARK, ss(.60, .86, f) + ss(.10, .02, f)); c = mix(c, GOLD * 1.1, ss(.22, .12, np.abs(f - .36)) * ss(.45, .75, np.abs(n[:, 0])) * .8); return mix(c, BONE * .4, ss(-.5, -.9, n[:, 1]) * .5)
    add(M, "fly_tail", tail, (-.10, -.10, -1.24), (.10, .10, .06), .006, 2600, tone, .7)
    def leg(q):          # 늘어뜨린 다리 셋(왼쪽)과 거울에 비친 것
        x = half(q); d = np.full(x.shape[:-1], 9.)
        for z, o, L in ((.13, .05, .9), (.05, .09, 1.), (-.04, .11, 1.15)): d = np.minimum(d, line(x, [(.05, -.15, z), (.05 + o, -.25 * L, z + .05), (.06 + o * .5, -.36 * L, z - .03), (.03 + o * .3, -.40 * L, z + .01)], (.015, .012, .007, .003), .004))
        return d
    add(M, "fly_legs", leg, (-.20, -.50, -.14), (.20, -.10, .24), .0055, 1500, lambda p, n: np.tile(DARK * 1.4, (len(p), 1)), .4)
    for name, L, w, back in (("fly_wing", 1.02, .215, -.02), ("fly_wing_low", .97, .275, -.10)):          # 날개 한 장. 원점은 뿌리, +x로 뻗는다. 맥은 셰이더가 그린다
        u = np.linspace(0, 1, 26); f = np.linspace(0, 1, 7); lead = .030 * np.sin(u * np.pi) * (1 - u) + back * u ** 2; wide = w * (np.sin(np.pi * np.clip(u * .80 + .12, 0, 1)) ** .75) * (1 - ss(.86, 1.0, u) * .75) * ss(-.12, .25, u) + .012; X, F = np.meshgrid(u, f, indexing="ij"); P = np.stack([X * L, .014 * np.sin(F * 9 + X * 4) * (1 - F) + .01 * np.sin(X * 3), lead[:, None] - F * wide[:, None]], -1).reshape(-1, 3); i = (np.arange(25)[:, None] * 7 + np.arange(6)).ravel(); t = np.concatenate([np.stack([i, i + 7, i + 8], -1), np.stack([i, i + 8, i + 1], -1)]); M.add(name, P, t, np.stack([X, F], -1).reshape(-1, 2), np.tile(V(0, 1, 0), (len(P), 1)), np.c_[np.full((len(P), 3), .5), X.ravel()])
    M.save(os.path.join(OUT, "fly.glb"))


# ---------------------------------------------------------------- 머리 셋 달린 물뱀: 강의 큰 뱀(river_beasts)의 몸에 늪의 빛깔과 다른 머리 셋
def hydra():
    src = inspect.getsource(B.serpent).replace("def serpent():", "def made():").replace('"serpent.glb"', 'f"hydra_{KINNAME}.glb"').replace("(-1.05, -.55, -1.60), (1.05, 1.15, 2.85), .032", "(-1.45, -.70, -2.75), (1.45, 1.65, 2.85), .036")
    a = src.index("BLUE, TEAL, PALE, DEEP, GOLD = "); e = src.index("\n", a); src = src[:a] + "BLUE, TEAL, PALE, DEEP, GOLD = COL" + src[e:]
    a = src.index("        for hx, hy, hz, ex"); b = src.index("\n", a); 
    KIN = dict(
        crest=((V(.014, .013, .006), V(.046, .040, .014), V(.150, .110, .045), V(.005, .005, .003), V(.16, .030, .008)), '''        for i in range(7): d = join(d, line(x, [(0, .20 + .03 * i, .55 - .28 * i), (0, .62 + .07 * i - .012 * i * i, .28 - .34 * i), (0, .80 + .10 * i - .020 * i * i, .02 - .38 * i)], (.085, .05, .008), .03, (.55, 1, 1)), .06)
        d = join(d, np.maximum(np.maximum(np.abs(x[..., 0]) - .014, -(x[..., 2] + 1.75)), np.maximum(x[..., 1] - .70 - .18 * np.sin((x[..., 2] + .1) * -2.), x[..., 2] - .25)), .03)'''),
        hood=((V(.010, .014, .009), V(.030, .042, .020), V(.140, .120, .050), V(.004, .005, .004), V(.13, .085, .012)), '''        d = join(d, ball(x, (.52, -.02, -.75), (.62, .11, .95)), .16)
        for i in range(5): d = join(d, line(x, [(.30, .07, -.25 - .22 * i), (.75 - .02 * i * i, .09, -.45 - .26 * i), (1.10 - .05 * i * i, .03, -.62 - .30 * i)], (.055, .045, .008), .03), .05)'''),
        pale=((V(.040, .040, .032), V(.105, .100, .078), V(.240, .215, .160), V(.022, .022, .018), V(.15, .12, .08)), '''        for i in range(4): d = join(d, line(x, [(.30 - .04 * i, -.02, 1.0 + .38 * i), (.55 - .05 * i, -.12, .95 + .38 * i), (.72 - .07 * i, -.42, .78 + .38 * i)], (.035, .022, .004), .02), .03)
        for hx, hy, hz, ex, ey, ez, r in ((.22, .30, .05, .30, .44, -.95, .10),): d = join(d, line(x, [(hx, hy, hz), (.27, .42, -.45), (ex, ey, ez)], (r, .06, .01), .05), .06)'''))
    for kin, (col, more) in KIN.items():
        text = src[:a] + more + src[b:]
        if kin == "pale": text = text.replace("V(.75, .36, .03)", "V(.55, .58, .52)").replace("V(.30, .05, .01)", "V(.40, .44, .40)")
        ns = dict(vars(B), COL=col, KINNAME=kin); exec(text, ns); ns["made"]()


# ---------------------------------------------------------------- 진흙 사람의 덩어리. 산적의 뼈대(bandit1)의 편히 선 자세에 맞춘다
def mud():
    def man(q):          # 허리 아래는 사람의 다리가 아니라 질질 끌려오는 진흙 더미다. 가슴은 마르고 팔뚝과 손만 크다
        x = half(q); d = join(ball(x, (0, 1.18, -.03), (.185, .25, .165)), ball(x, (.06, 1.36, -.12), (.20, .15, .16)), .07)          # 마른 가슴, 솟은 등
        t = np.clip(q[..., 1] / 1.05, 0, 1); a = np.arctan2(q[..., 2] + .04, q[..., 0]); wide = .155 + .33 * (1 - t) ** 2.3 + .018 * np.sin(a * 7 + q[..., 1] * 3) * (1 - t * .6); d = join(d, np.maximum((np.hypot(q[..., 0], (q[..., 2] + .04 + .10 * (1 - t)) * 1.02) - wide) * .8, q[..., 1] - 1.05), .09)
        d = join(d, line(x, [(.175, 1.385, -.03), (.275, 1.13, -.06), (.315, .93, .07)], (.078, .066, .098), .04), .035); d = join(d, line(x, [(.315, .96, .05), (.318, .82, .15)], (.110, .088), .05), .05)          # 가는 위팔, 굵은 팔뚝
        for a_, b_, c_ in (((.370, .78, .17), (.395, .655, .235), (.385, .575, .285)), ((.325, .76, .205), (.335, .625, .275), (.325, .555, .320)), ((.280, .78, .20), (.268, .655, .265), (.262, .57, .310)), ((.255, .84, .16), (.205, .775, .225), (.190, .71, .265))): d = join(d, line(x, [a_, b_, c_], (.036, .026, .012), .01), .022)          # 길게 늘어진 손가락
        d = join(d, cone(q, (0, 1.40, -.03), (.01, 1.52, .06), .095, .085), .06); d = join(d, ball(q, (.012, 1.610, .075), (.098, .150, .112)), .04)          # 앞으로 내민 머리
        d = cut(d, ball(x, (.043, 1.650, .180), (.034, .030, .062)), .016); d = cut(d, ball(q, (.018, 1.535, .190), (.046, .070, .085)), .018); d = join(d, line(x, [(0, 1.690, .176), (.050, 1.700, .165), (.092, 1.655, .125)], (.018, .021, .014), .01), .020)          # 꺼진 눈, 아래로 흘러내린 입
        for px, py, pz, L, r0 in ((.016, 1.580, .172, .13, .010), (-.014, 1.580, .172, .10, .008), (.045, 1.50, .135, .15, .018), (-.060, 1.52, .11, .19, .018)): d = join(d, cone(q, (px, py, pz), (px, py - L, pz + .004), r0, r0 * .5), .010)          # 입을 가로지르는 진흙 줄
        for px, py, pz, L in ((.13, 1.22, .10, .26), (.05, 1.08, .13, .24), (.33, .98, -.02, .26), (.28, 1.10, -.05, .22), (.20, 1.34, .03, .22), (.10, 1.30, -.24, .30), (.36, .90, .09, .30)): d = join(d, cone(x, (px, py, pz), (px * 1.02, py - L, pz * 1.02), .030, .008), .030)          # 흘러내리는 진흙
        return d + .018 * lump(q * V(1, .45, 1), 8, 2) + .010 * lump(q * V(1, .35, 1), 21, 5) + .003 * lump(q, 41, 1)
    import fast_simplification as fs
    v, f = mesh(man, V(-.66, -.06, -.68), V(.66, 1.84, .52), .0125); v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), 1 - 12000 / len(f)); n = slope(man, v.astype(float), .004); g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); w = (g * n[f].sum(1)).sum(1) < 0; f[w] = f[w][:, ::-1]; np.savez(os.path.join(WORK, "mud.npz"), v=v, f=f); print("mud", len(f), v.min(0), v.max(0))


if __name__ == "__main__":
    for name in WANT or ("fly", "hydra", "mud"): globals()[name]()
