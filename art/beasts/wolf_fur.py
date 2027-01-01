"""늑대의 털, 귀, 눈, 이빨, 발톱을 만들고 무늬를 칠한다.

python wolf_fur.py <작업 폴더> <fur.webp>
wolf_body.py가 만든 mesh.npz를 읽어 parts.npz를 쓴다. 털은 살갗에 심은 얇은 띠이고, 띠마다 털이 여러 올 그려져 있다.
정점 색: RGB 털색에 가림을 곱한 것, A 털끝이 검은 정도(살갗에서는 젖은 정도).
"""
import sys
import cv2
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
if sys.argv[-1] == "bear":          # 곰은 늑대와 같은 이름의 값을 제 것으로 준다
    import bear_body; sys.modules["wolf_body"] = bear_body
import wolf_body as BODY
from wolf_body import DOG, EX, EY, EYE, EYE_R, HEAD_SCALE, JOINTS, LOOK, P, grow, lipline, small

BEAR = getattr(BODY, "BEAR", False); NECK, CUT = getattr(BODY, "NECK", (.50, .56)), getattr(BODY, "CUT", (.455 if not DOG else .52, .415))
B, TEX = sys.argv[1:3]; rng = np.random.default_rng(5); d = np.load(f"{B}/mesh.npz")
norm = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
NAMES = [n for n, _, _ in JOINTS] + ["ear_l", "ear_r"]; ID = {n: i for i, n in enumerate(NAMES)}
SEG = []   # 뼈마다 살이 따라갈 선분과 굵기
KID = {"root": "spine_1", "spine_1": "spine_2", "spine_2": "chest", "chest": "neck_1", "neck_1": "neck_2", "neck_2": "head"}
END = {"head": grow((0, .835, .74)), "tail_4": getattr(BODY, "TAIL_END", np.array([0, .25, -.67]))}
for n, _, up in JOINTS:
    if n == "jaw" or n.startswith("scapula"): continue
    e = END.get(n)
    if e is None:
        k = KID.get(n) or next((c for c, _, u in JOINTS if u == n), None); e = P[k] if k else P[n] + [0, 0, .03]
    SEG.append((n, P[n], e))
THICK = {"root": .10, "spine_1": .10, "spine_2": .12, "chest": .13, "neck_1": .095, "neck_2": .08, "head": .06, "thigh": .065, "arm": .05}; THICK.update(getattr(BODY, "THICK", {}))


def weights(q):
    """가까운 뼈를 따라 움직이는 비율"""
    D = []
    for n, a, b in SEG:
        ab = b - a; t = np.clip((q - a) @ ab / (ab @ ab), 0, 1); r = THICK.get(n.rsplit("_", 1)[0] if n[-2:] in ("_l", "_r") else n, .02)
        w = np.maximum(np.linalg.norm(q - a - t[:, None] * ab, axis=1) - r, 0) + .010 + r * .10
        if n[-2:] in ("_l", "_r"): w = w + 9 * (q[:, 0] * (1 if n.endswith("l") else -1) < -.004)
        if n.startswith("tail"): w = w + 9 * (q[:, 2] > -.52)
        D.append(1 / w ** 4)
    W = np.zeros((len(q), len(NAMES))); D = np.stack(D, 1); D /= D.sum(1, keepdims=True)
    for (n, _, _), c in zip(SEG, D.T): W[:, ID[n]] = c
    s = step(*NECK, q[:, 2]); W[:, ID["head"]] += s * (W.sum(1) - W[:, ID["head"]]); m = np.arange(len(NAMES)) != ID["head"]; W[:, m] *= (1 - s)[:, None]
    return W / W.sum(1, keepdims=True)


# small()은 머리 좌표를 키우기 전으로 되돌려 자리를 가린다

def jaw(q):
    s = small(q); return step(.0008, -.0008, s[:, 1] - lipline(s[:, 2])) * step(.585, .645, s[:, 2])


# ---------- 무늬 ----------
C = lambda *a: np.array(a, float)
GREY, DARK, TAN, CREAM, RUST = C(.118, .104, .092), C(.020, .017, .016), C(.168, .118, .070), C(.40, .355, .29), C(.140, .080, .044)
mix = lambda a, b, t: a + (b - a) * np.clip(t, 0, 1)[:, None]
blot = np.random.default_rng(9).normal(0, 1, (40, 3)); phase = np.random.default_rng(10).uniform(0, 7, 40)


def noise(q, f):
    return np.sin((q * f) @ blot.T + phase).sum(1) / 40 ** .5 / .72


def dogcoat(q, n, head):
    """마을 개: 검은 등, 황갈색 점, 흰 가슴과 발"""
    x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]; k = len(q); w = noise(q, 9) * .5 + noise(q, 26) * .35; BLACK, FOX, WHITE = C(.013, .011, .010), C(.27, .135, .052), C(.66, .61, .53)
    c = mix(np.tile(FOX, (k, 1)), BLACK, step(.50, .60, y + w * .03 - .10 * step(.25, .5, z))); tip = np.zeros(k)
    c = mix(c, FOX * .9, step(.62, .50, y + w * .02) * step(.03, .06, x) * .9)
    white = step(.21, .15, y + w * .02) + step(.26, .36, z) * step(.075, .045, x + w * .010) * step(.80, .74, y) * step(.4, -.2, n[:, 1] - n[:, 2] * .8) + step(.42, .38, y) * (np.abs(z) < .3) * (x < .05); tail = (z < -.565) * (y < .69) * (x < .06); white = white + tail * step(.40, .33, y + w * .02)
    collar = step(.05, .0, np.abs(z - .37 - (.70 - y) * .25 + w * .012)); white = white + collar * .85 * (y < .9); c = mix(c, WHITE, white)
    if head:
        s = small(q); sx, sy, sz = np.abs(s[:, 0]), s[:, 1], s[:, 2]; f = step(.535, .60, sz); blaze = step(.016, .009, sx + w * .002 - .006 * step(.68, .74, sz)) * (sy > .84); muz = step(.675, .715, sz + w * .004); chin = step(.832, .822, sy) * step(.62, .67, sz)
        cheek = step(.850, .835, sy + w * .003) * step(.70, .66, sz); h = mix(np.tile(BLACK, (k, 1)), FOX, cheek * .95); h = mix(h, FOX * 1.15, 1.0 * np.exp(-((sx - .0255) / .0075) ** 2 - ((sy - .8815) / .0058) ** 2) * step(.625, .64, sz)); h = mix(h, WHITE, np.clip(blaze + muz + chin, 0, 1))
        c = mix(c, h, f)
    return np.clip(c * (1 + w[:, None] * .12), .004, .9), tip


def bearcoat(q, n, head):
    """검은 멧곰: 온몸이 검고, 주둥이는 누렇고, 가슴에 흰 반달이 있다"""
    x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]; k = len(q); w = noise(q, 9) * .5 + noise(q, 26) * .35; BLACK, BROWN, TAWNY = C(.0100, .0086, .0082), C(.026, .0165, .011), C(.110, .068, .040)
    c = mix(np.tile(BLACK, (k, 1)), BROWN, np.clip(.30 * step(.60, .80, y) + .22 * step(.2, 1, w), 0, 1)); tip = np.full(k, .25)
    moon = np.abs(y - .545 - .9 * (x / .13) ** 2 * .10 + w * .006); c = mix(c, C(.58, .52, .42), step(.030, .014, moon) * step(.15, .11, x) * step(.1, .5, n[:, 2]) * step(.28, .34, z))
    if head:
        s = small(q); sx, sy, sz = np.abs(s[:, 0]), s[:, 1], s[:, 2]; muz = step(.655, .690, sz + w * .003); c = mix(c, TAWNY, muz * (1 - .45 * step(.845, .865, sy))); c = mix(c, TAWNY * .7, .8 * np.exp(-((sx - .029) / .007) ** 2 - ((sy - .8715) / .005) ** 2) * step(.625, .64, sz)); tip = tip * (1 - muz)
    return np.clip(c * (1 + w[:, None] * .16), .004, .9), tip


def coat(q, n, head):
    if DOG: return dogcoat(q, n, head)
    if BEAR: return bearcoat(q, n, head)
    return wolfcoat(q, n, head)


def wolfcoat(q, n, head):
    """털색과 털끝의 검은 정도"""
    x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]; k = len(q); w = noise(q, 9) * .5 + noise(q, 26) * .35
    c = np.tile(GREY, (k, 1)); tip = np.full(k, .55)
    up = step(-.2, .8, n[:, 1])
    c = mix(c, TAN, step(.62, .50, y + w * .02) * .8); c = mix(c, RUST, step(.35, .0, np.abs(z - .1)) * step(.70, .56, y) * .25 + step(.2, 1, w) * .25)
    saddle = step(.585, .69, y + w * .022) * step(.62, .40, z); c = mix(c, DARK * 1.7, saddle * .88); tip = tip + saddle * .45
    band = step(.05, .0, np.abs(z - .13 - (.70 - y) * .25 + w * .02)) * step(.50, .62, y); c = mix(c, DARK * 1.5, band * .6); tip = np.maximum(tip, band * .9)   # 어깨의 검은 띠
    pale = step(.46, .40, y) * step(.40, .33, np.abs(z + .02)) + step(.1, -.6, n[:, 1]) * step(.60, .50, y); c = mix(c, CREAM * .8, pale * .6); tip *= 1 - np.clip(pale, 0, 1) * .85
    leg = step(.42, .34, y); c = mix(c, mix(np.tile(TAN * 1.12, (k, 1)), CREAM * .8, step(.30, .08, y) * .28 + w * .12), leg); tip *= 1 - leg * .85
    c = mix(c, DARK * 2, leg * step(.0145, .004, np.abs(x - .078)) * step(.0, .5, n[:, 2]) * step(.12, .2, y) * step(.0, .1, z) * .5)   # 앞다리 앞쪽의 어두운 줄
    tail = (z < -.565) * (y < .69) * (x < .06); t = tail * step(.36, .27, y); c = mix(c, DARK, t * .92); tip = np.maximum(tip, t)
    c = mix(c, DARK * 1.6, tail * step(.0, -.6, n[:, 2]) * step(.60, .56, np.abs(y - .02)) * .35)
    chest = step(.30, .42, z) * step(.76, .66, y) * step(.2, -.3, n[:, 1] - n[:, 2] * .5); c = mix(c, CREAM * .75, chest * .5); tip *= 1 - chest * .6
    if head:
        s = small(q); sx, sy, sz = np.abs(s[:, 0]), s[:, 1], s[:, 2]; f = step(.535, .60, sz)
        top = mix(np.tile(GREY * .85, (k, 1)), DARK * 1.7, step(.875, .895, sy) * .5 + w * .2)
        muz = step(.655, .70, sz); top = mix(top, RUST * .95, muz * step(.835, .85, sy) * .6)
        white = np.clip(step(.850, .832, sy + w * .003) * (step(.60, .64, sz) + .45) + step(.020, .030, sx) * step(.845, .82, sy) * .5, 0, 1)
        white = np.maximum(white, .8 * np.exp(-((sx - .024) / .0085) ** 2 - ((sy - .8765) / .0055) ** 2) * step(.625, .64, sz))   # 눈썹 위의 밝은 점
        h = mix(top, CREAM * 1.12, white * .92); e = np.stack([sx - EYE[0], sy - EYE[1], s[:, 2] - EYE[2]], -1); ey, ex = e @ EY, e @ EX
        line = np.exp(-(((ey) / .0062) ** 2 + (ex / .0155) ** 2) ** 2); h = mix(h, DARK * .5, line * 1.0)
        h = mix(h, DARK * 1.5, .5 * step(.835, .85, sy) * np.exp(-((sx - .040 - (.66 - sz) * .5) / .008) ** 2) * step(.67, .64, sz) * step(.57, .60, sz))   # 눈꼬리에서 볼로 내려가는 줄
        c = mix(c, h, f); tip = tip * (1 - f) + f * (.45 * (1 - white))
    return np.clip(c * (1 + w[:, None] * .16), .004, .9), np.clip(tip, 0, 1)


# ---------- 빗는 방향과 길이 ----------
def groom(q, n, head):
    x, y, z = q.T; sg = np.sign(x); k = len(q)
    f = np.tile(C(0, -.32, -1.), (k, 1)); f[:, 1] -= .35 * step(.62, .45, y); f[:, 0] += sg * .12
    neck = step(.24, .38, z); f = mix(f, np.stack([sg * .25, np.full(k, -.75), np.full(k, -.75)], -1), neck)
    leg = step(.46, .37, y) * (np.abs(x) > .02); f = mix(f, np.tile(C(0, -1., -.18), (k, 1)), leg)
    tail = (z < (-.55 if not BEAR else -.63)) & (np.abs(x) < .06) & (y < .70); f[tail] = C(0, -1, -.25)
    back = step(-.40, -.52, z) * ~tail; f = mix(f, np.tile(C(0, -1., -.25), (k, 1)), back)
    L = np.full(k, .058); L += .018 * step(.62, .72, y) + .022 * neck + .020 * step(.02, .2, z) * step(.66, .74, y); L = mix(L[:, None], np.full((k, 1), .052), step(.50, .42, y))[:, 0]
    L = mix(L[:, None], np.full((k, 1), .024), leg)[:, 0]; L = mix(L[:, None], np.full((k, 1), .014), step(.12, .06, y))[:, 0]; L[tail] = .075 - .02 * step(.35, .25, y[tail]); L += back * .012 * (y > .4)
    lift = np.full(k, .13); lift[tail] = .45; lift += .10 * neck; lift -= .12 * leg
    if head:
        s = small(q); sx, sy, sz = np.abs(s[:, 0]), s[:, 1], s[:, 2]; h = step(.53, .59, sz)
        g = np.stack([sg * (.22 + .5 * step(.68, .62, sz)), np.where(sy > .845, .30, -.45) * step(.72, .66, sz), np.full(k, -1.)], -1); f = mix(f, g, h)
        cheek = step(.655, .60, sz) * step(.862, .840, sy); hl = np.interp(sz, [.58, .63, .665, .70, .775], [.030, .020, .0125, .0090, .0060]); hl = hl + .026 * cheek * step(.012, .035, sx); L = L * (1 - h) + hl * h; lift = lift * (1 - h) + h * (.19 + .16 * cheek)
    if BEAR: L = L * (1.25 if not head else 1 - .45 * step(.60, .54, small(q)[:, 2]) * step(.84, .87, small(q)[:, 1]))
    return norm(f), L, lift


# ---------- 심기 ----------
def scatter(v, f, n, dens):
    """dens(자리): 1제곱센티미터에 심는 띠의 수"""
    t = v[f]; ar = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) / 2 * 1e4; e = ar * dens(t.mean(1)); m = rng.poisson(e); i = np.repeat(np.arange(len(f)), m)
    a, b = rng.random(len(i)), rng.random(len(i)); o = a + b > 1; a[o], b[o] = 1 - a[o], 1 - b[o]; w = np.stack([1 - a - b, a, b], -1)[..., None]
    return (t[i] * w).sum(1), norm((n[f[i]] * w).sum(1))


parts = {}


def ribbons(name, p, n, flow, L, W, lift, col, tip, wt, seg, curl=.12, droop=.25, occ=None):
    k = len(p); t = norm(flow - n * (flow * n).sum(1, keepdims=True)); t = norm(t + n * lift[:, None] + rng.normal(0, .055, (k, 3))); bend = rng.normal(0, 1, (k, 3)) * curl
    pts = [p - n * np.interp(L, [.008, .03], [0, .001])[:, None]]; q = p.copy(); dirs = []
    for s in range(seg):
        dirs.append(t); q = q + t * (L / seg)[:, None]; pts.append(q); t = norm(t + bend / seg + C(0, -1, 0) * droop / seg - n * (lift[:, None] * .75 / seg))
    dirs.append(t); pts, dirs = np.stack(pts, 1), np.stack(dirs, 1)
    side = norm(np.cross(dirs[:, 0], n)); side = norm(side + n * rng.normal(0, .16, (k, 1))); tp = np.linspace(1, .62, seg + 1)[None, :, None]; hw = side[:, None] * W[:, None, None] / 2 * tp
    V = np.stack([pts - hw, pts + hw], 2).reshape(-1, 3); r = (seg + 1) * 2; base = np.arange(k)[:, None] * r + np.arange(seg)[None] * 2; F = np.stack([base, base + 1, base + 3, base, base + 3, base + 2], -1).reshape(-1, 3)
    c = rng.integers(0, 4, k); fl = rng.random(k) < .5; u0, u1 = c / 4 + .008, (c + 1) / 4 - .008; u0, u1 = np.where(fl, u1, u0), np.where(fl, u0, u1); y = np.interp(L, [.006, .030], [.50, 1])[:, None] * np.linspace(1, 0, seg + 1)[None]   # 짧은 털은 뿌리의 그늘 없이 끝부분만 보인다
    U = np.stack([np.stack([np.repeat(u0[:, None], seg + 1, 1), y], -1), np.stack([np.repeat(u1[:, None], seg + 1, 1), y], -1)], 2).reshape(-1, 2)
    nn = np.repeat(norm(n[:, None] + dirs * .25), 2, 1).reshape(-1, 3); cc = np.repeat(np.c_[col * rng.uniform(.93, 1.07, (k, 1)) * (1 if occ is None else occ[:, None]), np.clip(tip + rng.normal(0, .16, k), 0, 1)], r, 0)
    o = parts.setdefault(name, [[], [], [], [], [], [], 0]); o[0].append(V); o[1].append(F + o[6]); o[2].append(U); o[3].append(nn); o[4].append(cc); o[5].append(np.repeat(wt, r, 0)); o[6] += len(V)


def solid(name, v, f, n, c, w, uv=None):
    f = np.asarray(f); g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); back = (g * n[f].sum(1)).sum(1) < 0; f = np.where(back[:, None], f[:, ::-1], f)   # 겉면이 바깥을 보게
    o = parts.setdefault(name, [[], [], [], [], [], [], 0]); o[0].append(v); o[1].append(f + o[6]); o[2].append(np.zeros((len(v), 2)) if uv is None else uv); o[3].append(n); o[4].append(c); o[5].append(w); o[6] += len(v)


one = lambda k, n: np.eye(len(NAMES))[np.full(k, ID[n])]
bv, bf, bn, hv, hf, hn = [d[k].astype(np.int64 if k[1] == "f" else float) for k in ("bv", "bf", "bn", "hv", "hf", "hn")]


def headweights(q):
    w = weights(q); j = jaw(q); w[:, ID["jaw"]] = j; m = np.arange(len(NAMES)) != ID["jaw"]; w[:, m] *= (1 - j)[:, None]; return w


# 살갗: 털 밑은 어두운 속털 색, 코와 입술은 검고 젖었다
c, _ = coat(bv, bn, False); solid("skin", bv, bf, bn, np.c_[c * np.interp(bv[:, 1], [.30, .45], [.70, .45])[:, None], np.zeros(len(bv))], weights(bv))
s = small(hv); sx, sy, sz = np.abs(s[:, 0]), s[:, 1], s[:, 2]; c, _ = coat(hv, hn, True); c *= np.interp(sz, [.60, .70], [.55, .78])[:, None]
nose = step(.7625, .7665, sz + (sy - .840) * .18) * step(.8255, .8285, sy); lips = np.exp(-((sy - lipline(sz)) / .0036) ** 2) * step(.636, .646, sz) * (1 - nose)
inner = (np.abs(sy - .8165) < .009) & (sx < .0125) & (sz > .645) & (sz < .757); e = np.stack([sx - EYE[0], sy - EYE[1], sz - EYE[2]], -1); lid = np.exp(-(np.linalg.norm(e, axis=1) / .0168) ** 8)
c = mix(c, C(.018, .016, .016), np.maximum(nose, lips * .95)); c = mix(c, C(.014, .011, .010), lid * .93); c[inner] = C(.16, .045, .045); solid("skin", hv, hf, hn, np.c_[c, np.maximum(np.maximum(nose, lips * .5), inner * .8)], headweights(hv))

# 귀: 앞바깥을 보는 오목한 잔
EARS = {}
for sd, sg in (("l", 1), ("r", -1)):
    b = grow((.0425 * sg, .884, .563)) if not BEAR else grow((.058 * sg, .886, .560)); up = norm(C(.36 * sg, 1, -.08)); fwd = norm(C(.38 * sg, .12, .92)); fwd = norm(fwd - up * (fwd @ up)); across = np.cross(up, fwd); H, Wd = (.100, .041) if not BEAR else (.078, .052)
    P["ear_" + sd] = b; u, t = np.meshgrid(np.linspace(-1, 1, 17), np.linspace(-.22, 1, 17)); wd = Wd * np.clip(1 - np.clip(t, 0, 1) ** (1.75 if not BEAR else 3.2), 0.02, 1) ** (.80 if not BEAR else .5) * (1 + .12 * np.sin(np.clip(t, 0, 1) * 3)); deep = .034 * (1 - np.clip(t, 0, 1)) ** .7 + .005
    if DOG:      # 위쪽 절반이 앞으로 접힌다
        up = norm(C(.55 * sg, 1, -.10)); fwd = norm(fwd - up * (fwd @ up)); across = np.cross(up, fwd); H = .098; Wd = .043; wd = Wd * np.clip(1 - np.clip(t, 0, 1) ** 2.6, .02, 1) ** .7; line = np.linspace(-.22, 1, 120); bend = np.radians(150) * step(.36, .66, line); a = np.cumsum(np.cos(bend)) * (line[1] - line[0]); e = np.cumsum(np.sin(bend)) * (line[1] - line[0]); a = np.interp(t, line, a) - .22; e = np.interp(t, line, e); base = b + up * (a * H)[..., None] + fwd * (e * H * 1.15)[..., None] + across * (u * wd)[..., None] - fwd * ((1 - u ** 2) * deep * (1 - step(.3, .6, t)))[..., None]
    else: base = b + up * (t[..., None] * H) + across * (u * wd)[..., None] - fwd * ((1 - u ** 2) * deep)[..., None]
    du = np.gradient(base, axis=1); dt = np.gradient(base, axis=0); nn = norm(np.cross(du, dt)); nn *= np.sign((nn * fwd).sum(-1).mean())
    q = np.arange(17 * 17).reshape(17, 17); fa = np.concatenate([np.stack([q[:-1, :-1], q[:-1, 1:], q[1:, 1:]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[1:, 1:], q[1:, :-1]], -1).reshape(-1, 3)])
    vi, vo = base.reshape(-1, 3), (base - nn * .0032 * (1 - u[..., None] ** 8)).reshape(-1, 3); nn = nn.reshape(-1, 3); T = np.clip(t.ravel(), 0, 1); w = one(289, "ear_" + sd) * step(-.15, .12, t.ravel())[:, None]; w += one(289, "head") * (1 - w.sum(1, keepdims=True))
    ci = mix(np.tile(C(.075, .048, .040), (289, 1)), CREAM * .3, np.abs(u.ravel()) ** 2) * (.35 + .65 * np.maximum(T, np.abs(u.ravel())))[:, None]; co = mix(np.tile(mix(RUST[None], GREY, C(.4)[:1]) * .7, (289, 1)), DARK * 1.3, T ** 2 * .8 + (np.abs(u.ravel()) > .85) * .4) if not DOG and not BEAR else np.tile(C(.013, .011, .010), (289, 1))
    if BEAR: ci = ci * .22
    flip = fa[:, ::-1]; solid("skin", vi, fa, nn, np.c_[ci, np.zeros(289)], w); solid("skin", vo, flip, -nn, np.c_[co, np.zeros(289)], w)
    for side_, dens, vv, fc, n0, cl in (("out", 26, vo, flip, -nn, co * 1.5), ("in", 13, vi, fa, nn, None)):
        keep = (t.ravel()[fc] > -.12).all(1) & ((np.abs(u.ravel())[fc] > (.35 if side_ == "in" else -1)).any(1)); p, n = scatter(vv, fc[keep], n0, lambda m: np.full(len(m), dens)); k = len(p); i = cKDTree(vv).query(p)[1]
        if side_ == "out": ribbons("fur_near", p, n, np.tile(up, (k, 1)) if not DOG else norm(np.gradient(base, axis=0)).reshape(-1, 3)[i], np.full(k, .010) * rng.uniform(.7, 1.3, k), np.full(k, .0045), np.full(k, .16), cl[i], np.full(k, .3), w[i], 2, .1, 0)
        else: ribbons("fur_near", p, n, -across * (u.ravel()[i] * .8)[:, None] + up * .9, np.full(k, .017) * rng.uniform(.6, 1.3, k), np.full(k, .0055), np.full(k, .35), np.tile(CREAM * .36, (k, 1)), np.zeros(k), w[i], 3, .25, 0)

# 몸의 털. 뿌리가 겹치지 않게 머리와 목이 이어지는 곳은 한쪽만 심는다
bw = weights
for layer, share, wide in (("fur_far", .24, 1.75), ("fur_near", .30, 1.3)) if not DOG and not BEAR else (("fur_far", .09, 2.6), ("fur_near", .17, 1.55)) if DOG else (("fur_far", .17, 2.1), ("fur_near", .24, 1.55)):   # 멀리서는 앞의 것만 그린다
    dens = lambda m: share * np.interp(groom(m, np.tile(C(0, 1., 0), (len(m), 1)), False)[1], [.010, .017, .035, .06, .08], [9.5, 5.2, 1.9, 1.05, .95]) * (m[:, 2] < CUT[0]) * (m[:, 1] > .012)
    p, n = scatter(bv, bf, bn, dens); k = len(p); fl, L, li = groom(p, n, False); c, tip = coat(p, n, False); L *= rng.uniform(.65, 1.25, k); occ = np.clip(.72 + .28 * n[:, 1] + .2 * (p[:, 1] < .3), .5, 1)
    for lo, hi, seg in ((0, .030, 2), (.030, 1, 3)):
        m = (L >= lo) & (L < hi); ribbons(layer, p[m], n[m], fl[m], L[m], np.interp(L, [.008, .02, .05, .08], [.0062, .0085, .0165, .021])[m] * wide, li[m], c[m], tip[m], bw(p[m]), seg, occ=occ[m])
    eye2 = lambda q: np.linalg.norm(np.stack([np.abs(q[:, 0]) - EYE[0], q[:, 1] - EYE[1], q[:, 2] - EYE[2]], -1), axis=1)
    def dens(m):
        q = small(m); sz = q[:, 2]; bare = (step(.7625, .7665, sz + (q[:, 1] - .840) * .18) > .3) & (q[:, 1] > .824); mouth = (np.abs(q[:, 1] - lipline(sz)) < .0030) & (sz > .638); cav = (np.abs(q[:, 1] - .8165) < .011) & (np.abs(q[:, 0]) < .013) & (sz > .645) & (sz < .757)
        return share * np.interp(sz, [.45, .55, .62, .68, .76], [3.2, 5.0, 12, 21, 32]) * ~bare * ~mouth * ~cav * (eye2(q) > .0152) * (m[:, 2] > CUT[1])
    p, n = scatter(hv, hf, hn, dens); k = len(p); fl, L, li = groom(p, n, True); c, tip = coat(p, n, True); L *= rng.uniform(.7, 1.25, k); near = eye2(small(p)); L *= np.interp(near, [.014, .030], [.42, 1]); occ = np.clip(.78 + .22 * n[:, 1], .6, 1)
    for lo, hi, seg in ((0, .016, 1), (.016, 1, 3)):
        m = (L >= lo) & (L < hi); ribbons(layer, p[m], n[m], fl[m], L[m], np.interp(L, [.003, .008, .02, .05], [.0024, .0036, .0080, .0155])[m] * wide, li[m] * np.interp(L[m], [.004, .02], [.85, 1]), c[m], tip[m], headweights(p[m]), seg, .22, .1, occ[m])

# 눈: UV는 바라보는 쪽에서 본 자리
def sphere(a, b):
    th, ph = np.meshgrid(np.linspace(0, np.pi, a), np.linspace(0, 2 * np.pi, b)); v = np.stack([np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph), np.cos(th)], -1).reshape(-1, 3)
    q = np.arange(a * b).reshape(b, a); return v, np.concatenate([np.stack([q[:-1, :-1], q[1:, 1:], q[1:, :-1]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[:-1, 1:], q[1:, 1:]], -1).reshape(-1, 3)])


for sg in (1, -1):
    v, f = sphere(16, 24); m = C(sg, 1, 1); wv = (v[:, [0]] * np.cross([0, 1, 0], LOOK) + v[:, [1]] * np.cross(LOOK, np.cross([0, 1, 0], LOOK)) + v[:, [2]] * LOOK); q = grow((EYE + wv * EYE_R) * m)
    solid("eye", q, f if sg > 0 else f[:, ::-1], wv * m, np.ones((len(q), 4)), one(len(q), "head"), v[:, :2] * .5 + .5)


def tooth(at, tip, r, bone, bend=0.):
    at, tip = grow(at), grow(tip); ax = tip - at; L = np.linalg.norm(ax); ax /= L; a = norm(np.cross(ax, C(0, .1, 1))); b = np.cross(ax, a); t = np.linspace(0, 1, 6); an = np.linspace(0, 2 * np.pi, 9); T, A = np.meshgrid(t, an, indexing="ij"); rr = r * HEAD_SCALE * (1 - T ** 1.6) ** .8 + .0002
    v = at + ax * (T * L)[..., None] + (a * (np.cos(A) * rr * .8)[..., None] + b * (np.sin(A) * rr)[..., None]) - C(0, 0, 1) * (bend * L * T ** 2)[..., None]; n = norm(a * np.cos(A)[..., None] + b * np.sin(A)[..., None] + ax * .25)
    q = np.arange(54).reshape(6, 9); f = np.concatenate([np.stack([q[:-1, :-1], q[1:, 1:], q[:-1, 1:]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[1:, :-1], q[1:, 1:]], -1).reshape(-1, 3)]); col = mix(np.tile(C(.62, .56, .42), (54, 1)), C(.72, .69, .60), T.ravel())
    solid("mouth", v.reshape(-1, 3), f, n.reshape(-1, 3), np.c_[col, np.full(54, .7)], one(54, bone))


for sg in (1, -1):
    tooth((.0165 * sg, .8200, .741), (.0170 * sg, .8010, .745), .0036, "head", .25); tooth((.0140 * sg, .8085, .7475), (.0165 * sg, .8265, .7510), .0032, "jaw", .25)
    for x, z in ((.0025, .757), (.0072, .7555), (.0113, .7525)): tooth((x * sg, .8200, z), (x * sg, .8125, z + .001), .0020, "head"); tooth((x * .9 * sg, .8095, z - .004), (x * .9 * sg, .8150, z - .003), .0017, "jaw")
    for i, z in enumerate(np.linspace(.722, .655, 6)):
        x = .0175 + .0085 * i / 5; big = [.0055, .0065, .0075, .0105, .0075, .006][i]; tooth((x * sg, .8200, z), (x * sg, .8200 - big, z), .0045, "head"); tooth((x * .92 * sg, .8090, z + .006), (x * .92 * sg, .8090 + big * .8, z + .006), .0042, "jaw")
v, f = sphere(14, 20); t = v * C(.0118, .0035, .044) + C(0, .8105, .700); t[:, 1] -= .0022 * np.exp(-(t[:, 0] / .0028) ** 2) * (v[:, 1] > 0); solid("mouth", grow(t), f, norm(v / C(.0118, .0035, .044)), np.c_[np.tile(C(.40, .125, .12), (len(v), 1)), np.full(len(v), .85)], one(len(v), "jaw"))
# 발톱
for s, sg in (("l", 1), ("r", -1)):
    for a, k in (("paw", "ftoe"), ("foot", "htoe")):
        pw = P[f"{a}_{s}"]; z = 1.06 if a == "paw" else .96
        for dx, dz in ((-.020, .040), (-.0075, .053), (.0075, .053), (.020, .040)) if not BEAR else BODY.toes(1.):
            at, L = pw * C(1, 0, 1) + C(dx * z, .017, dz + .008), .013
            if BEAR: at, L = at + C(0, .008, 0), .042 if a == "paw" else .026
            ax = norm(C(0, -.62, 1)); T, A = np.meshgrid(np.linspace(0, 1, 5), np.linspace(0, 2 * np.pi, 8), indexing="ij"); rr = (.0036 if not BEAR else .0074) * (1 - T ** 1.5) + .0003; n = np.stack([np.cos(A), np.sin(A), 0 * A + .3], -1); v = at + ax * (T * L)[..., None] + np.stack([np.cos(A) * rr * .75, np.sin(A) * rr, 0 * A], -1)
            q = np.arange(40).reshape(5, 8); f = np.concatenate([np.stack([q[:-1, :-1], q[:-1, 1:], q[1:, 1:]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[1:, 1:], q[1:, :-1]], -1).reshape(-1, 3)]); solid("mouth", v.reshape(-1, 3), f, norm(n).reshape(-1, 3), np.c_[np.tile(C(.05, .042, .036), (40, 1)), np.full(40, .4)], one(40, f"{k}_{s}"))
out = {}
for k, o in parts.items():
    for i, a in enumerate("vfunwc"): pass
    out[k + "/v"], out[k + "/f"], out[k + "/u"], out[k + "/n"], out[k + "/c"], out[k + "/w"] = [np.concatenate(x) for x in o[:6]]; print(k, len(out[k + "/v"]), len(out[k + "/f"]), "tris")
np.savez(f"{B}/parts.npz", names=NAMES, joints=np.stack([P[n] for n in NAMES]), parents=[-1 if u is None else ID[u] for _, _, u in JOINTS] + [ID["head"]] * 2, **out)

# 띠 그림: 칸마다 털 수십 올이 뿌리에서 넓게, 끝으로 갈수록 뾰족하게 모인다. R 밝기, G 뿌리에서 끝, A 투명도
W, H, S = 1024, 512, 2; al, br = np.zeros((H * S, W * S), np.float32), np.full((H * S, W * S), .5, np.float32)
for c in range(4):
    x0, w = c * W / 4 * S, W / 4 * S; locks = [(rng.uniform(.12, .88), rng.uniform(.70, 1.0)) for _ in range(9)]
    for _ in range(120):
        lk, e = locks[rng.integers(5)]; a = x0 + w * rng.uniform(.05, .95); b = x0 + w * np.clip(lk + rng.normal(0, .045), .08, .92); t = np.linspace(0, 1, 40); m = a * .55 + b * .45 + rng.normal(0, w * .05); xs = np.clip((1 - t) ** 2 * a + 2 * t * (1 - t) * m + t * t * b, x0 + 6, x0 + w - 6); e = e * rng.uniform(.62, 1.0); ys = (H * S - 1) * (1 - t * e); g = rng.uniform(.18, 1)
        for i in range(39):
            th = max(1, int(round(S * 5.2 * (1 - .85 * t[i] ** 1.5)))); q0, q1 = (int(xs[i]), int(ys[i])), (int(xs[i + 1]), int(ys[i + 1])); cv2.line(al, q0, q1, 1., th, cv2.LINE_AA); cv2.line(br, q0, q1, float(g), th, cv2.LINE_AA)
al = cv2.resize(al, (W, H), interpolation=cv2.INTER_AREA); br = cv2.resize(br, (W, H), interpolation=cv2.INTER_AREA)
Image.fromarray((np.clip(np.dstack([br, br, br, al]), 0, 1) * 255).astype(np.uint8)).save(TEX, quality=95, exact=True)
