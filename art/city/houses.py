"""도시의 집. 광장의 집(../square/cottage.py)에 한 층을 더 얹고, 기와를 한 장짜리 그림으로 바꾸고, 뒤를 덜어 내 가볍게 짓는다."""
import os
import sys
from dataclasses import replace

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, p) for p in ("../bakery", "../square", "../alley")]
import cottage                                          # noqa: E402
import layout                                           # noqa: E402
from cottage import House, Z, turned                    # noqa: E402
from geo import Builder, fbm, unit                      # noqa: E402
from layout import IRON, PLANK, PLASTER, ROCK, TIMBER, WALL2, shade   # noqa: E402

ROOFING = "roofing"
TINTS = [(1.0, .93, .84), (.86, .90, 1.0), (1.12, .98, .84), (.80, .80, .86), (.94, .86, .80)]
PLASTERS = [(1.10, .98, .74), (1.05, 1.02, .96), (1.10, .84, .70), (.84, .94, .80), (.88, .90, .94), (1.14, .90, .56), (.98, .74, .62), (.78, .86, .94)]
PAINTS = [(.34, .44, .56), (.40, .50, .34), (.56, .20, .16), (.66, .50, .26), (.30, .42, .36), (.24, .34, .46)]


def roof_side(b, eave, U, slope, length, run, detailed, seed=0, group="roof", skip=None):
    """기와 그림을 입힌 휜 면. 처마의 첫 줄만 진짜 기와를 얹어 가장자리가 울퉁불퉁하게 보인다."""
    U, S = unit(U), unit(slope)
    N = np.cross(U, S)
    o = np.asarray(eave, float)
    rng = np.random.default_rng(seed)
    b.panel(PLANK, o + U * length - N * .07, -U, S, length, run, 1.0, 1.2, 0, group="house", color=(.6, .6, .6, 1))
    s = np.linspace(.03, run, max(2, int(run / (.55 if detailed else 1.6)) + 1))
    u = np.linspace(0, length, max(2, int(length / (.7 if detailed else 2.0)) + 1))
    uu, ss = np.meshgrid(u, s)
    sag = -.07 * np.sin(np.pi * uu / length) * np.sin(np.pi * ss / run) + .035 * fbm(uu * .5, ss * .5, seed)
    P = o + uu[..., None] * U + ss[..., None] * S + (.03 + sag)[..., None] * N
    off = rng.random(2)
    tone = np.ones((*uu.shape, 4))
    tone[..., :3] *= (.86 + .22 * fbm(uu * .7, ss * .7, seed + 3))[..., None]
    b.grid(ROOFING, P, np.stack([uu / 1.4 + off[0], ss / 1.32], -1), np.stack([uu, ss], -1), tone, group=group, density=.5)
    if not detailed:
        return
    for i in range(int(length / .21)):                 # 처마 끝의 기와
        c = o + U * (i + .5) * .21 + S * (.06 + rng.normal(0, .008)) + N * (.030 + rng.normal(0, .004))
        e = np.linspace(-1, 1, 4)
        arch = .020 * (1 - e ** 2)
        f = c + np.outer(e * .1, U) - S * .11 + np.outer(arch, N)
        k = c + np.outer(e * .1, U) + S * .12 + np.outer(arch - .012, N)
        q = np.arange(3)[:, None]
        b.add(ROOFING, np.concatenate([f, k, f - N * .022]), np.concatenate([q + [0, 1, 5, 4], q + [8, 9, 1, 0]]), np.concatenate([np.c_[e * .06 + .5, e * 0 + .30], np.c_[e * .06 + .5, e * 0 + .42], np.c_[e * .06 + .5, e * 0 + .28]]) + off,
              np.concatenate([np.c_[e * .1, e * 0 + .02], np.c_[e * .1, e * 0 + .22], np.c_[e * .1, e * 0]]), (*(np.ones(3) * rng.uniform(.7, 1.15)), 1), group, .4)


def build(b, h, upper=0.0, jets2=(.35, 0, 0), foot=.9):
    """집 한 채. upper가 0보다 크면 그 높이의 층을 하나 더 올린다."""
    rng = np.random.default_rng(h.seed)
    c = Builder()
    old, layout.roof_side = layout.roof_side, roof_side
    ridge, cottage.TILE = cottage.TILE, ROOFING
    try:
        cottage.ground_floor(c, h, rng)
        o = Z * -(.4 + foot)
        for k, (p, U, w) in cottage.faces(h).items():          # 비탈에 묻히는 밑돌
            if k in h.seen:
                N = np.cross(unit(U), Z)
                c.panel(WALL2, np.array(p, float) + o + N * .05, U, Z, w, foot + .14, 1.6, .30, .05, "stone_wall")
        cottage.jetty(c, h, rng)
        cottage.upper_floor(c, h, h.H1 + .2, rng)
        top, at = h, h.H1 + .2 + h.H2
        shift = np.zeros(3)
        if upper:
            f, a, e = h.jets
            top = replace(h, H1=at, H2=upper, L=h.L + a + e, D=h.D + f, jets=jets2, doors={}, windows={}, seed=h.seed + 5, bays=dict(h.bays), braces=dict(h.braces), lights=dict(h.lights))
            shift = np.array([f, -a, 0])
            i0 = len(c.parts)
            cottage.jetty(c, top, rng)
            cottage.upper_floor(c, top, at + .2, rng)
            for p in c.parts[i0:]:
                p["v"] = p["v"] + shift
            at += .2 + upper
        i0 = len(c.parts)
        smoke = cottage.roof(c, replace(top, at=(0, 0), yaw=0), at, rng)
        for p in c.parts[i0:]:
            p["v"] = p["v"] + shift
    finally:
        layout.roof_side, cottage.TILE = old, ridge
    for p in c.parts:
        if p["mat"] == PLASTER:
            p["c"] = p["c"] * np.array([*h.plaster, 1])
        p["v"] = turned(p["v"], h.at, h.yaw)
        p["group"] = h.name
    b.parts += c.parts
    return turned(smoke + shift, h.at, h.yaw)


def spread(w, rng, least=1.05):
    """폭 w를 기둥 사이로 나눈다."""
    n = max(3, int(round(w / rng.uniform(1.12, 1.28))))
    return (rng.uniform(.9, 1.12, n)).tolist()


def draw(name, at, yaw, face, w, d, seed, base, floors, shop=True, H1=2.9, H2=2.45, H3=2.35, seen=None, jets=None, pitch=None, plaster=None, roof=None, shutter=None):
    """앞면의 폭 w에 맞춰 문, 창, 기둥을 고른다. face F는 용마루가 길과 나란하고, A는 박공이 길을 본다."""
    rng = np.random.default_rng(seed)
    L, D = (w, d) if face == "F" else (d, w)
    seen = seen or face
    left = rng.random() < .5
    dw = 1.05 if base != "slate" else 1.3
    du = rng.uniform(.5, .9) if left else w - dw - rng.uniform(.5, .9)
    lo, hi = (dw + du + .5, w - .5) if left else (.5, du - .5)
    n = max(1, int((hi - lo) / 1.9))
    ww = min(1.6 if shop else 1.1, (hi - lo) / n - .45)
    win = [(lo + (hi - lo) * (i + .5) / n - ww / 2, ww, .92, 2.02) for i in range(n)]
    bays = {face: spread(w, rng)}
    k = len(bays[face])
    lights = {face: tuple(range(1, k - 1, 2)) if k % 2 else tuple(i for i in range(1, k - 1) if i != k // 2) or (1,)}
    dark = [i for i in range(k) if i not in lights[face]]
    braces = {face: [(i, "\\" if i == 0 else "/" if i == k - 1 else "x") for i in dark if i in (0, k - 1) or rng.random() < .7]}
    for k2 in seen:                                    # 모퉁이 집의 옆면
        if k2 != face:
            n2 = max(3, round((L if k2 in "FK" else D) / 1.2))
            bays[k2], lights[k2], braces[k2] = [1.15] * n2, tuple(range(1, n2 - 1, 2)), [(0, "\\"), (n2 - 1, "/")]
    pick = lambda table: table[int(rng.integers(len(table)))]
    jet = rng.uniform(.38, .50)
    return House(name, at, yaw, L, D, seed, base=base, H1=H1, H2=H2, jets=jets or ((jet, 0, 0) if face == "F" else (0, jet, 0)), pitch=pitch or (rng.uniform(48, 54) if face == "F" else rng.uniform(54, 60)),
                 doors={face: (du, dw, 2.12)}, windows={face: win}, bays=bays, lights=lights, braces=braces, seen=seen, plaster=plaster or pick(PLASTERS), roof=roof or pick(TINTS), shutter=shutter or pick(PAINTS),
                 chimney=(rng.uniform(.4, 1.1), rng.uniform(.2, .8)), gable_window=face), (rng.uniform(2.2, 2.45) if floors > 2 else 0.0), ((.32, 0, 0) if face == "F" else (0, .32, 0))
