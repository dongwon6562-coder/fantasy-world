"""마을 광장의 배치. 골목이 시작하는 문(y = -8)의 바깥이고, 골목과 같은 좌표를 쓴다: +y가 골목 쪽(해 지는 쪽), x가 오른쪽.

가운데에 우물, 왼쪽에 의자를 두른 큰 나무, 오른쪽에 시장 가판대가 있고, 안쪽 끝에 종탑과 가장 큰 집이 선다.
"""
import numpy as np

from cottage import House, Z, build as build_house, footprint, reveal, turned
import layout
from geo import Builder, fbm, height_map, sample, unit
from layout import COBBLE, IRON, PLANK, PLASTER, ROCK, STONE, TILE, TIMBER, WALL2, shade
from room import lathe

X0, X1, Y0, Y1 = -12.4, 12.4, -33.2, -8.0      # 자갈을 깐 네모
GATE = 1.25                                    # 골목으로 나가는 문의 반폭
WELL = (.6, -19.6)
TREE = (-5.6, -15.6)
TOWER = (-5.6, -32.6)
TOWER_W, TOWER_H = 3.5, 9.6
STALLS = [  # 이름, 자리(가운데), 앞이 보는 각도(도), 천막 빛깔 둘
    ("food", (6.6, -12.4), 200, (.92, .86, .74), (.58, .16, .12)),
    ("cloth", (7.4, -17.4), 176, (.90, .84, .72), (.16, .30, .36)),
    ("roots", (-7.3, -21.3), 12, (.88, .86, .72), (.30, .40, .22)),
    ("pots", (5.6, -26.2), 100, (.90, .84, .70), (.62, .42, .12)),
]
WHEAT, CREAM, ROSE, SAGE, SMOKE = (1.10, .98, .74), (1.05, 1.02, .96), (1.10, .86, .74), (.86, .94, .80), (.88, .90, .92)

HOUSES = [
    # 골목 옆의 낮고 긴 집
    House("h0", (-11.9, -20.3), 4, 8.6, 6.0, 1100, base="stone", H1=2.5, H2=2.3, jets=(.40, 0, 0), pitch=50, seen="FAB",
          doors={"F": (3.7, 1.05, 2.05)}, windows={"F": [(1.2, 1.1, .95, 1.9), (6.0, 1.2, .95, 1.9)], "B": [(2.2, 1.0, 1.0, 1.9)], "A": [(2.4, .9, 1.0, 1.9)]},
          bays={"F": [1.1, 1.2, 1.1, 1.5, 1.1, 1.2, 1.1], "A": [1.2, 1.1, 1.3, 1.2, 1.2], "B": [1.2, 1.2, 1.3, 1.1, 1.2]}, lights={"F": (1, 3, 5), "A": (2,), "B": (2,)},
          braces={"F": [(0, "\\"), (2, "x"), (4, "x"), (6, "/")], "A": [(0, "\\"), (1, "x"), (3, "x"), (4, "/")], "B": [(0, "\\"), (4, "/")]},
          plaster=WHEAT, shutter=(.34, .44, .56), chimney=(.4, .3)),
    # 박공이 광장을 보는 좁고 높은 집
    House("h1", (-11.7, -23.5), 87, 7.0, 6.0, 1200, base="plaster", H1=2.7, H2=2.6, jets=(0, .45, 0), pitch=56, seen="AF",
          doors={"A": (3.9, 1.05, 2.1)}, windows={"A": [(.9, 1.5, .9, 1.95)], "F": [(2.0, 1.1, 1.0, 1.9)]},
          bays={"A": [1.1, 1.2, 1.4, 1.2, 1.1], "F": [1.2] * 6}, lights={"A": (1, 3), "F": (2, 4)}, braces={"A": [(0, "\\"), (2, "x"), (4, "/")], "F": [(0, "\\"), (3, "x"), (5, "/")]},
          plaster=ROSE, roof=(.72, .86, 1.02), shutter=(.40, .50, .34), chimney=(1.2, .6)),
    # 안쪽의 가장 큰 집
    House("h2", (9.4, -31.6), 92, 11.2, 7.0, 1300, base="slate", H1=3.0, H2=2.6, jets=(.45, 0, 0), pitch=49, seen="FAB",
          doors={"F": (5.0, 1.5, 2.35)}, windows={"F": [(1.0, 1.35, 1.0, 2.2), (3.1, 1.2, 1.0, 2.2), (7.5, 1.2, 1.0, 2.2), (9.2, 1.3, 1.0, 2.2)], "B": [(2.6, 1.1, 1.1, 2.1)]},
          bays={"F": [1.1, 1.25, 1.1, 1.25, 1.5, 1.25, 1.1, 1.25, 1.1], "B": [1.2] * 6}, lights={"F": (1, 3, 4, 5, 7), "B": (2, 4)},
          braces={"F": [(0, "\\"), (2, "x"), (6, "x"), (8, "/"), (4, "x")], "B": [(0, "\\"), (3, "x"), (5, "/")]},
          plaster=CREAM, roof=(.92, .95, 1.0), shutter=(.56, .20, .16), chimney=(.9, .22)),
    # 시장 뒤의 박공집
    House("h3", (12.0, -18.9), 267, 6.6, 5.6, 1400, base="stone", H1=2.6, H2=2.4, jets=(0, .40, 0), pitch=54, seen="AF",
          doors={"A": (3.6, 1.0, 2.05)}, windows={"A": [(.8, 1.3, .95, 1.95)], "F": [(3.4, 1.0, 1.0, 1.9)]},
          bays={"A": [1.1, 1.1, 1.2, 1.1, 1.1], "F": [1.2] * 5}, lights={"A": (1, 3), "F": (2,)}, braces={"A": [(0, "\\"), (2, "x"), (4, "/")], "F": [(0, "\\"), (3, "x")]},
          plaster=SAGE, roof=(1.12, .98, .82), shutter=(.66, .50, .26), chimney=(1.1, .7)),
    # 처마가 낮은 모퉁이 집
    House("h4", (12.0, -21.6), 181, 9.0, 5.8, 1500, base="slate", H1=2.45, H2=2.2, jets=(.35, 0, 0), pitch=47, seen="FAB",
          doors={"F": (5.6, 1.05, 2.0)}, windows={"F": [(1.0, 1.1, .95, 1.85), (3.2, 1.1, .95, 1.85)], "A": [(2.0, 1.0, 1.0, 1.85)]},
          bays={"F": [1.1, 1.2, 1.15, 1.2, 1.15, 1.2, 1.1], "A": [1.2] * 5}, lights={"F": (1, 3, 5), "A": (2,)},
          braces={"F": [(0, "\\"), (2, "x"), (4, "x"), (6, "/")], "A": [(0, "\\"), (3, "x"), (4, "/")]},
          plaster=SMOKE, roof=(.80, .80, .84), shutter=(.30, .42, .36), chimney=(.5, .75)),
]
LANTERNS = []      # 등불의 자리. 게임이 밤에 실제 빛을 켠다


def slope(x, y):
    """가운데가 살짝 낮아 비가 우물 쪽 도랑으로 모인다. 골목 문 앞은 길과 높이를 맞춘다."""
    r = np.clip(np.hypot(np.asarray(x, float) - WELL[0], np.asarray(y, float) - WELL[1]) / 13, 0, 1.3)
    return .10 * r * r * np.clip((-9.0 - np.asarray(y, float)) / 4, 0, 1)


def dirt(x, y):
    """돌이 흙에 묻힌 자리(0~1). 풀도 이 자리에서 난다."""
    return np.clip(fbm(x * .45, y * .45, 23) * 2.9 - 1.45 + .35 * fbm(x * 1.6, y * 1.6, 24, 2), 0, 1)


def flags(b):
    """우물 둘레에 깐 넓적한 돌."""
    rng = np.random.default_rng(33)
    for ring, (r0, r1, n) in enumerate(((.98, 1.52, 11), (1.55, 2.06, 17))):
        for i in range(n):
            a = (i + rng.uniform(-.06, .06) + .5 * ring) / n * 2 * np.pi
            rad, tan = np.array([np.cos(a), np.sin(a), 0]), np.array([-np.sin(a), np.cos(a), 0])
            r = (r0 + r1) / 2
            c = np.array([WELL[0], WELL[1], 0]) + rad * r
            c[2] = float(slope(c[0], c[1])) + rng.uniform(-.004, .010)
            b.rock(ROCK, c, [(r1 - r0) * .97, 2 * np.pi * r / n * .965, .13], [rad, tan, Z], 6, .035, 1.5, 960 + i + ring * 30, shade((.92, .90, .86), .14, rng), "well", density=.8)


def paving(b):
    xs, ys = np.linspace(X0, X1, 5), np.linspace(Y0, Y1, 5)
    for x0, x1 in zip(xs[:-1], xs[1:]):
        for y0, y1 in zip(ys[:-1], ys[1:]):
            x, y = np.linspace(x0, x1, int((x1 - x0) / .11) + 1), np.linspace(y0, y1, int((y1 - y0) / .11) + 1)
            X, Y = np.meshgrid(x, y)
            tu, tv = X / 1.7 + .03 * fbm(Y * .4, X * .3, 3), Y / 1.7
            h = sample(height_map("cobblestone_floor_04"), tu, tv)
            rim = np.minimum(np.minimum(X - X0, X1 - X), np.minimum(Y - Y0, (Y1 - Y) + 6 * (np.abs(X) < 1.4)))
            edge = np.clip((1.15 - rim + .5 * fbm(X * .7, Y * .7, 11)) / .7, 0, 1)
            root = np.clip((1.9 - np.hypot(X - TREE[0], Y - TREE[1])) / .5, 0, 1)
            patch = dirt(X, Y)
            mud = np.maximum(np.maximum(edge * .9, root), patch * .8)
            z = slope(X, Y) + .020 * fbm(X * .6, Y * .6, 5) + h * .045 * (1 - .75 * mud)
            # 초록은 돌의 밝기: 발길이 잦은 길은 닳아 밝고, 구석과 웅덩이 자리는 어둡다
            walked = np.exp(-((X + 1.2 * np.sin(Y * .16)) / 1.9) ** 2) * .16 + .10 * np.exp(-(np.hypot(X - WELL[0], Y - WELL[1]) - 2.4) ** 2)
            tone = np.clip(.60 + walked + .30 * fbm(X * .22, Y * .22, 41, 3) + .14 * fbm(X * 1.1, Y * 1.1, 42, 2) - .10 * np.clip(1.6 - rim, 0, 1), .40, 1)
            col = np.stack([mud, tone, mud * 0 + 1, mud * 0 + 1], -1)
            b.grid(COBBLE, np.stack([X, Y, z], -1), np.stack([tu, tv], -1), np.stack([X, Y], -1), col, group="street")


def wall(b, p, q, height, seed=0, mat=STONE, group="walls"):
    """p에서 q까지의 돌담. 윗면에 덮개돌을 얹는다."""
    rng = np.random.default_rng(seed)
    p, q = np.array([*p, 0.]), np.array([*q, 0.])
    w = np.linalg.norm(q - p)
    U = (q - p) / w
    N = np.cross(U, Z)
    tex = {STONE: "castle_wall_slates", WALL2: "stone_wall"}[mat]
    for s in (1, -1):
        o = (p if s > 0 else q) + N * .21 * s - Z * .3
        b.panel(mat, o, U * s, Z, w, height + .3, 2.3, .07, .06, tex, uvoff=rng.random(2), group=group)
    x, k = 0, 0
    while x < w - .02:
        a = min(rng.uniform(.3, .6), w - x)
        b.rock(ROCK, p + U * (x + a / 2) + Z * (height + .04), [a * 1.02, .54, .17], [U, -N, Z], 5, .1, 2.3, seed * 50 + k, shade(.95, .1, rng), group)
        x += a
        k += 1


def plank_gate(b, p, q, height, seed):
    """두 기둥 사이의 널문. 아직 가 볼 수 없는 길을 막는다."""
    p, q = np.array([*p, 0.]), np.array([*q, 0.])
    U = unit(q - p)
    w = np.linalg.norm(q - p)
    for e in (p - U * .1, q + U * .1):
        b.beam(TIMBER, e - Z * .1, e + Z * (height + .35), .22, .22, [U[1], -U[0], 0], tile=.8, seed=seed, color=shade(.85), group="walls")
    b.beam(TIMBER, p - U * .3 + Z * (height + .3), q + U * .3 + Z * (height + .3), .2, .2, Z, tile=.8, seed=seed + 1, color=shade(.85), group="walls")
    i0 = len(b.parts)
    for s in (0, 1):
        layout.plank_door(b, p + U * (w / 2 * s + .01) + Z * .06, U, w / 2 - .02, height - .1, 7, seed + 2 + s)
    for part in b.parts[i0:]:
        part["group"] = "walls"


def well(b, props):
    x, y = WELL
    z = float(slope(x, y))
    c = np.array([x, y, z])
    rng = np.random.default_rng(31)
    R = .78
    for r in range(3):                       # 둥글게 쌓은 돌
        n = 13
        for i in range(n):
            a = (i + .5 * (r % 2)) / n * 2 * np.pi
            rad, tan = np.array([np.cos(a), np.sin(a), 0]), np.array([-np.sin(a), np.cos(a), 0])
            b.rock(WALL2, c + rad * R + Z * (.10 + r * .235), [.30, .40 * rng.uniform(.94, 1.04), .235], [rad, tan, Z], 5, .06, 1.4, 700 + r * 20 + i, shade(1.02, .12, rng), "well", density=.8)
    for i in range(11):                      # 닳은 테두리돌
        a = i / 11 * 2 * np.pi
        rad, tan = np.array([np.cos(a), np.sin(a), 0]), np.array([-np.sin(a), np.cos(a), 0])
        b.rock(ROCK, c + rad * R + Z * .80, [.42, .485 * rng.uniform(.95, 1.02), .15], [rad, tan, Z], 6, .05, 1.5, 780 + i, shade(1.12, .1, rng), "well", density=.8)
    lathe(b, WALL2, c, [(R - .13, .74), (R - .13, -1.0)], n=24, tile=2.0, group="well", color=(.6, .6, .6, 1))
    a = np.linspace(0, 2 * np.pi, 25)
    P = np.stack([np.stack([x + r * np.cos(a), y + r * np.sin(a), np.full(25, z - .55)], -1) for r in (0.01, R - .12)])
    b.grid("water", P, P[..., :2], P[..., :2], group="well", flip=True)
    kw = dict(tile=.8, wob=.003, chamfer=.014, group="well")
    top = 2.42
    for s in (-1, 1):                        # 기둥과 굴대
        b.beam(TIMBER, c + [s * .98, 0, 0], c + [s * .98, 0, top], .15, .15, [0, 1, 0], seed=790 + s, color=shade((1.5, 1.3, 1.1)), **kw)
        for t in (-1, 1):
            b.beam(TIMBER, c + [s * .98, t * .05, 1.78], c + [s * .98, t * .72, top - .03], .09, .09, [1, 0, 0], seed=794 + s + t, color=shade((1.4, 1.2, 1.0)), **kw)
    lathe(b, TIMBER, c + [-.9, 0, 1.38], [(.0, 0), (.085, 0), (.085, 1.8), (.0, 1.8)], (1, 0, 0), 12, .8, (1.6, 1.4, 1.15, 1), "well")
    for t in np.linspace(-.17, .17, 9):
        lathe(b, "rope", c + [t, 0, 1.38], [(.088, -.021), (.108, 0), (.088, .021)], (1, 0, 0), 12, .2, group="well")
    b.beam("rope", c + [.02, .10, 1.36], c + [.02, .10, .98], .022, .022, [0, 1, 0], tile=.2, chamfer=.006, wob=.002, group="well")
    b.sweep(IRON, c + np.array([(.98, 0, 1.38), (1.22, 0, 1.38), (1.22, 0, 1.12), (1.42, 0, 1.12)]), .03, .03, [0, 1, 0], tile=.5, chamfer=.006, wob=0, group="well")
    props("wooden_bucket_01", c + [.02, .10, .72], .3, .8, group="well")
    props("wooden_bucket_01", c + [-1.15, .55, .01], 1.3, 1.0, group="well")
    # 작은 기와지붕
    pitch = np.radians(43)
    hw, ln = .98, 2.5
    run = hw / np.cos(pitch)
    zt = top - .02
    i0 = len(b.parts)
    for s in (-1, 1):
        layout.roof_side(b, c + [-s * ln / 2 * -1, s * hw, zt - .05] if s < 0 else c + [ln / 2, s * hw, zt - .05], [-s, 0, 0] if s > 0 else [1, 0, 0], [0, -s * np.cos(pitch), np.sin(pitch)], ln, run, True, 830 + s) if s > 0 else \
            layout.roof_side(b, c + [-ln / 2, -hw, zt - .05], [1, 0, 0], [0, np.cos(pitch), np.sin(pitch)], ln, run, True, 829)
    rise = hw * np.tan(pitch)
    for i, t in enumerate(np.arange(-ln / 2 + .12, ln / 2, .27)):
        b.rock(TILE, c + [t, 0, zt + rise], [.31, .24, .13], np.eye(3), 4, .03, .6, 840 + i, (*np.array([.46, .24, .15]) * rng.uniform(.7, 1.15), 1))
    for part in b.parts[i0:]:
        part["group"] = "well"
    for e in (-ln / 2 + .06, ln / 2 - .06, -.98, .98):
        for s in (-1, 1):
            b.beam(TIMBER, c + [e, s * (hw - .03), zt - .09], c + [e, 0, zt + rise - .11], .08, .10, [0, s * np.sin(pitch), np.cos(pitch)], seed=850 + s, color=shade((1.3, 1.1, .95)), **kw)
    b.beam(TIMBER, c + [-ln / 2, 0, zt + rise - .13], c + [ln / 2, 0, zt + rise - .13], .10, .12, Z, seed=856, color=shade((1.3, 1.1, .95)), **kw)
    lantern(b, props, c + [1.12, 0, 2.18], 0, .5)


def lantern(b, props, at, yaw, reach, group="props"):
    """기둥이나 벽(at)에서 reach만큼 내민 쇠 팔에 등불을 건다."""
    d = np.array([np.cos(np.radians(yaw)), np.sin(np.radians(yaw)), 0])
    at = np.asarray(at, float)
    kw = dict(tile=.5, chamfer=.003, wob=0, group=group)
    b.beam(IRON, at - d * .06, at + d * reach, .022, .022, Z, **kw)
    b.beam(IRON, at - Z * .24, at + d * reach * .62 - Z * .01, .016, .016, Z + d * .01, **kw)
    e = at + d * (reach - .05)
    props("wooden_lantern_01", e - Z * .54, np.radians(yaw) + .3, 1.0, group=group)
    LANTERNS.append((e - Z * .30).round(3).tolist())


def round_bench(b):
    """큰 나무를 두른 여덟모 의자와 뿌리를 덮은 돌 테두리."""
    x, y = TREE
    z = float(slope(x, y))
    c = np.array([x, y, z])
    rng = np.random.default_rng(32)
    n = 8
    kw = dict(tile=.8, wob=.003, chamfer=.012, group="bench")
    for i in range(n):
        a0, a1 = (i + .5) / n * 2 * np.pi, (i + 1.5) / n * 2 * np.pi
        for k, r in enumerate((1.28, 1.44, 1.60)):
            p, q = (c + [r * np.cos(a), r * np.sin(a), .46] for a in (a0, a1))
            b.beam(TIMBER, p, q, .148, .05, Z, seed=860 + i * 3 + k, color=shade((1.7, 1.5, 1.25), .1, rng), **kw)
        for r in (1.25, 1.60):
            e = c + [r * np.cos(a0), r * np.sin(a0), 0]
            b.beam(TIMBER, e - Z * .05, e + Z * .44, .09, .09, [np.cos(a0), np.sin(a0), 0], seed=890 + i, color=shade((1.3, 1.1, .95)), **kw)
        b.beam(TIMBER, c + [1.18 * np.cos(a0), 1.18 * np.sin(a0), .40], c + [1.70 * np.cos(a0), 1.70 * np.sin(a0), .40], .07, .07, Z, seed=900 + i, color=shade((1.3, 1.1, .95)), **kw)
    for i in range(17):
        a = i / 17 * 2 * np.pi
        rad, tan = np.array([np.cos(a), np.sin(a), 0]), np.array([-np.sin(a), np.cos(a), 0])
        b.rock(ROCK, c + rad * 1.02 + Z * .05, [.24, .39 * rng.uniform(.85, 1.05), .24], [rad, tan, Z], 5, .1, 1.6, 920 + i, shade(.95, .15, rng), "bench")


def cloth(b, corners, sag, stripes, seed, n=(12, 17), fringe=.17):
    """네 귀퉁이에 맨 천막. 가운데가 처지고 앞 가장자리에 물결 모양의 단이 달린다. corners는 앞 왼쪽, 앞 오른쪽, 뒤 오른쪽, 뒤 왼쪽."""
    a, c, d, e = (np.asarray(p, float) for p in corners)
    u, v = np.meshgrid(np.linspace(0, 1, n[1] * 2 + 1), np.linspace(0, 1, n[0]))
    P = (a + (c - a) * u[..., None]) * (1 - v[..., None]) + (e + (d - e) * u[..., None]) * v[..., None]
    bay = np.abs(np.sin(u * np.pi * 2))              # 가운데 서까래에서 다시 솟는다
    P[..., 2] -= sag * (.35 + .65 * np.sin(np.pi * v)) * bay + .012 * fbm(u * 9, v * 6, seed)
    w = np.linalg.norm(c - a)
    count = max(5, int(round(w / .27)) | 1)
    which = (np.floor(np.clip(u, 0, .9999) * count) % 2)[..., None]
    col = np.concatenate([np.array(stripes[0]) * (1 - which) + np.array(stripes[1]) * which, np.ones_like(which)], -1)
    l = np.linalg.norm(e - a)
    uv = np.stack([u * w / .8, v * l / .8], -1)
    N = unit(np.cross(c - a, e - a))
    kw = dict(group="stalls", density=.6)
    b.grid("linen", P, uv, uv * .8, col, **kw)
    b.grid("linen", P - N * .012, uv, uv * .8, col * np.array([.8, .8, .8, 1]), flip=True, **kw)
    t = np.linspace(0, 1, 3)[:, None]                # 앞단
    drop = fringe * (.62 + .38 * np.abs(np.sin(u[:1] * np.pi * count)))
    out = unit(np.cross(c - a, Z))
    F = P[:1] - Z * (drop * t)[..., None] + out * (.012 * np.sin(u[:1] * 40 + seed) * t)[..., None]
    fc = np.broadcast_to(col[:1], (3, *col.shape[1:]))
    fuv = np.stack(np.broadcast_arrays(u[:1] * w / .8, drop * t / .8), -1)
    b.grid("linen", F, fuv, fuv * .8, fc, flip=True, **kw)
    b.grid("linen", F - out * .008, fuv, fuv * .8, fc * np.array([.85, .85, .85, 1]), **kw)


def stall(b, props, kind, at, yaw, c0, c1, seed):
    """가판대. 자기 좌표에서 앞이 +x, 폭은 y."""
    i0 = len(b.parts)
    rng = np.random.default_rng(seed)
    W, back, front, h0, h1 = 2.7, -.75, .75, 2.62, 2.16
    kw = dict(tile=.8, wob=.004, chamfer=.012, group="stalls")
    wood = lambda k=1.5: shade(np.array([1.0, .88, .74]) * k, .12, rng)
    for y in (-W / 2, W / 2):
        b.beam(TIMBER, [back, y, 0], [back, y, h0], .085, .085, [1, 0, 0], seed=seed, color=wood(), **kw)
        b.beam(TIMBER, [front, y, 0], [front, y, h1], .085, .085, [1, 0, 0], seed=seed + 1, color=wood(), **kw)
        b.beam(TIMBER, [back - .1, y, h0 + .03], [front + .42, y, h1 - .10], .07, .08, Z, seed=seed + 2, color=wood(), **kw)
        b.beam(TIMBER, [back, y, .52], [front, y, .52], .07, .08, Z, seed=seed + 3, color=wood(), **kw)
    b.beam(TIMBER, [back - .1, 0, h0 + .03], [front + .42, 0, h1 - .10], .07, .08, Z, seed=seed + 4, color=wood(), **kw)
    for x, z in ((back, h0 - .04), (front, h1 - .06)):
        b.beam(TIMBER, [x, -W / 2 - .12, z], [x, W / 2 + .12, z], .08, .09, Z, seed=seed + 5, color=wood(), **kw)
    top = .86
    for i, x in enumerate(np.linspace(-.02, .70, 4)):          # 물건을 놓는 판자
        b.beam(PLANK, [x, -W / 2 - .08, top - .02], [x, W / 2 + .08, top - .02], .235, .04, Z, seg=.3, tile=1., wob=.002, chamfer=.006, seed=seed + 10 + i, color=shade((1.25, 1.1, .92), .12, rng), group="stalls")
    for y in np.arange(-W / 2 + .1, W / 2, .23):               # 앞을 가린 널
        b.beam(PLANK, [front + .05, y, .10], [front + .05, y, top - .05], .215, .03, [1, 0, 0], tile=1., wob=.002, chamfer=.005, seed=seed + int(y * 40) + 80, color=shade((1.0, .9, .78), .16, rng), group="stalls")
    zf = lambda x: h0 + .09 + (h1 - .04 - h0 - .09) * (x - back + .1) / (front + .52 - back)
    cloth(b, ([front + .46, -W / 2 - .2, zf(front + .46)], [front + .46, W / 2 + .2, zf(front + .46)], [back - .16, W / 2 + .2, zf(back - .16)], [back - .16, -W / 2 - .2, zf(back - .16)]), .07, (c0, c1), seed)
    P = lambda name, x, y, z, a=0.0, s=1.0, tilt=None, color=(1, 1, 1, 1): props(name, [x, y, z], a, s, tilt, color, "stalls")
    rx = lambda a: [[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]]
    if kind in ("food", "roots"):
        for j, (y, item) in enumerate(((-.95, "food_apple_01"), (-.30, "yellow_onion"), (.98, "food_apple_01"))):
            if kind == "roots":
                item = ("yellow_onion", "food_apple_01")[j % 2]
            P("wicker_basket_01", .34, y, top, j * 1.3, .95)
            for i in range(17):
                r, a = .15 * np.sqrt((i + .5) / 17), i * 2.4
                lift = .115 + .055 * (1 - (r / .15) ** 2)
                P(item, .34 + r * np.cos(a), y + r * np.sin(a), top + lift, a, rng.uniform(.9, 1.1), rx(rng.uniform(-.7, .7)))
        P("wooden_crate_01", .32, .36, top - .015, 1.57, .62)
        for i in range(12):
            P("yellow_onion", .32 + (i % 3 - 1) * .085, .36 + (i // 3 - 1.5) * .085, top + .20, i, 1.05, rx(.4 * (i % 3 - 1)))
        P("wooden_bowl_02", .10, -.62, top, .4, 1.5)
        for i, (x, y) in enumerate(((-.30, -.95), (-.38, -.25), (-.28, .90)) if kind == "roots" else ()):     # 뒤에 세워 둔 자루
            b.rock("sack", [x, y, .30], [.44, .40, .62], turn_z(i * 1.1), 9, .16, .6, seed + 260 + i, (1, 1, 1, 1), "stalls")
    elif kind == "cloth":
        tones = [(.62, .20, .15), (.20, .32, .42), (.72, .56, .24), (.38, .44, .26), (.78, .72, .60), (.45, .24, .32)]
        for i in range(9):                    # 둘둘 만 천
            y = -1.12 + i * .185
            lathe(b, "linen", [.02, y, top + .085], [(.0, 0), (.055, .0), (.083, .012), (.083, .70), (.055, .712), (.0, .712)], (1, 0, .06), 14, .5, (*np.array(tones[i % 6]) * rng.uniform(.85, 1.1), 1), "stalls")
        for i in range(4):
            y = -1.03 + i * .185
            lathe(b, "linen", [.05, y, top + .225], [(.0, 0), (.055, .0), (.083, .012), (.083, .64), (.055, .652), (.0, .652)], (1, 0, .03), 14, .5, (*np.array(tones[(i * 2 + 3) % 6]), 1), "stalls")
        for i in range(5):                    # 접어 쌓은 천
            c = np.array([.36, .92, top + .03 + i * .052])
            b.rock("linen", c, [.44, .52, .056], turn_z(rng.uniform(-.06, .06)), 6, .03, .5, seed + 200 + i, (*np.array(tones[(i + 1) % 6]), 1), "stalls")
        for y, t in ((-.75, 1), (.15, 2), (.85, 0)):      # 뒤에 걸어 늘어뜨린 천
            u, v = np.meshgrid(np.linspace(0, 1, 19), np.linspace(0, 1, 7))
            F = np.stack([back + .02 + .025 * np.sin(u * 17 + t) * v, y + (u - .5) * .62 * (1 - .07 * v), h0 - .08 - v * (1.25 + .1 * t)], -1)
            for s in (0, 1):
                b.grid("linen", F - [.006 * s, 0, 0], np.stack([u * .8, v * 1.6], -1), np.stack([u * .62, v * 1.3], -1), (*np.array(tones[t]), 1), flip=not s, group="stalls", density=.6)
    else:
        for i, (x, y, s) in enumerate(((.5, -1.08, .52), (.22, -.92, .66), (.55, -.62, .44), (.18, -.42, .6), (.5, -.2, .5), (.2, .08, .72))):
            P("ceramic_pot", x, y, top, i * 1.7, s)
        P("brass_pot_01", .46, .30, top, .5, .8)
        P("brass_pot_01", .16, .55, top, 2.5, .62)
        for i in range(5):
            P("wooden_bowl_02", .50, .72, top + i * .036, i * .8, 1.25 - i * .02)
        for i in range(4):
            P("carved_wooden_plate", .22, 1.0, top + .012 + i * .02, i * .5, .95)
        P("wooden_bowl_02", .55, 1.12, top, 1, 1.0)
        P("ceramic_pot", -.35, -.9, 0, 1, 1.0)
        P("ceramic_pot", -.30, .7, 0, 2, .85)
    z = float(slope(*at))
    for p in b.parts[i0:]:
        p["v"] = turned(p["v"], (*at, z), yaw)


def turn_z(a):
    return np.array([[np.cos(a), np.sin(a), 0], [-np.sin(a), np.cos(a), 0], [0, 0, 1]])


def cart(b, at, yaw):
    """바퀴 둘 달린 손수레. 손잡이를 땅에 기대 두었다."""
    i0 = len(b.parts)
    kw = dict(tile=.8, wob=.004, chamfer=.01, group="cart")
    tone = shade((1.35, 1.15, .95))
    R, axle = .44, .44
    for y in (-.62, .62):
        a = np.linspace(0, 2 * np.pi, 21)
        b.sweep(TIMBER, np.stack([R * np.cos(a), np.full(21, y), axle + R * np.sin(a)], -1), .07, .07, [0, 1, 0], caps=False, seed=3, color=tone, **kw)
        lathe(b, TIMBER, [0, y - .09, axle], [(0, 0), (.075, 0), (.09, .09), (.075, .18), (0, .18)], (0, 1, 0), 12, .8, tone, "cart")
        for t in np.linspace(0, 2 * np.pi, 9)[:-1]:
            b.beam(TIMBER, [.06 * np.cos(t), y, axle + .06 * np.sin(t)], [(R - .02) * np.cos(t), y, axle + (R - .02) * np.sin(t)], .045, .05, [0, 1, 0], seed=int(t * 10), color=tone, **kw)
    b.beam(TIMBER, [0, -.6, axle], [0, .6, axle], .07, .07, seed=8, color=tone, **kw)
    d = unit([1, 0, -.20])
    up = unit([.20, 0, 1])
    c = np.array([0, 0, axle + .09])
    for y in (-.40, .40):
        b.beam(TIMBER, c + d * -.75 + [0, y, 0], c + d * 1.72 + [0, y, 0], .06, .07, up, seed=int(y * 10) + 20, color=tone, **kw)
    for i, x in enumerate(np.arange(-.68, .75, .17)):
        b.beam(PLANK, c + d * x + up * .05 + [0, -.44, 0], c + d * x + up * .05 + [0, .44, 0], .16, .03, up, tile=1., wob=.002, chamfer=.005, seed=30 + i, color=shade(1.1), group="cart")
    for y in (-.44, .44):
        for k in range(2):
            b.beam(PLANK, c + d * -.76 + up * (.14 + k * .16) + [0, y, 0], c + d * .76 + up * (.14 + k * .16) + [0, y, 0], .03, .14, up, tile=1., wob=.002, chamfer=.005, seed=50 + k, color=shade(1.1), group="cart")
    for x in (-.77, .77):
        for k in range(2):
            b.beam(PLANK, c + d * x + up * (.14 + k * .16) + [0, -.44, 0], c + d * x + up * (.14 + k * .16) + [0, .44, 0], .03, .14, up, tile=1., wob=.002, chamfer=.005, seed=60 + k, color=shade(1.05), group="cart")
    rng = np.random.default_rng(9)
    for i, (x, y, s) in enumerate(((-.40, -.12, 1.0), (.02, .14, .95), (.40, -.08, .9))):          # 자루
        b.rock("sack", c + d * x + up * .27 + [0, y, 0], [.46 * s, .66 * s, .36], turn_z(rng.uniform(-.5, .5)), 9, .16, .6, 70 + i, (1, 1, 1, 1), "cart")
    z = float(slope(*at))
    for p in b.parts[i0:]:
        p["v"] = turned(p["v"], (*at, z), yaw)


def board(b, at, yaw):
    """소식판. 나중에 의뢰가 붙을 자리."""
    i0 = len(b.parts)
    kw = dict(tile=.8, wob=.003, chamfer=.012, group="props")
    tone = shade((1.3, 1.1, .92))
    for y in (-.75, .75):
        b.beam(TIMBER, [0, y, -.1], [0, y, 1.98], .11, .11, [1, 0, 0], seed=int(y * 10) + 40, color=tone, **kw)
    for i in range(5):
        b.beam(PLANK, [.02, -.72, .92 + i * .18], [.02, .72, .92 + i * .18], .035, .175, Z, tile=1., wob=.002, chamfer=.005, seed=90 + i, color=shade((1.1, .98, .84)), group="props")
    for s in (-1, 1):
        for k in range(2):
            p = np.array([s * (.09 + .16 * k), 0, 2.10 - .095 * k])
            b.beam(PLANK, p + [0, -.98, 0], p + [0, .98, 0], .20, .03, unit([s * .55, 0, .9]), tile=1., wob=.002, chamfer=.005, seed=100 + k, color=shade((.8, .7, .6)), group="props")
    rng = np.random.default_rng(6)
    for i, (y, z, w, h) in enumerate(((-.46, 1.50, .24, .32), (-.10, 1.36, .20, .27), (.24, 1.56, .26, .20), (.50, 1.24, .22, .30), (-.42, 1.08, .28, .18))):    # 붙여 둔 종이
        a = rng.normal(0, .05)
        q = np.array([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]) @ np.array([[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]])
        x = np.array([.052, .047, .043, .043])
        b.add("linen", np.stack([x, y + q[:, 0], z + q[:, 1]], -1), [(0, 1, 2, 3)], q * 2, q, (1.5, 1.35, 1.05, 1), "props")
        b.rock(IRON, [.05, y, z + h / 2 - .02], [.012, .02, .02], np.eye(3), 3, .02, .5, i, group="props")
    z = float(slope(*at))
    for p in b.parts[i0:]:
        p["v"] = turned(p["v"], (*at, z), yaw)


def tower(b):
    """종탑. 돌로 쌓은 몸통, 종이 걸린 나무 다락, 뾰족한 기와지붕."""
    W, H = TOWER_W, TOWER_H
    rng = np.random.default_rng(61)
    i0 = len(b.parts)
    hw = W / 2
    kw = dict(tile=.8, wob=.004, chamfer=.016)
    sides = (([hw, -hw, 0], [0, 1, 0]), ([hw, hw, 0], [-1, 0, 0]), ([-hw, hw, 0], [0, -1, 0]), ([-hw, -hw, 0], [1, 0, 0]))
    for i, (o, U) in enumerate(sides):
        o, U = np.array(o, float), unit(U)
        N = np.cross(U, Z)
        holes = [(W / 2 - .24, W / 2 + .24, 5.0, 6.1)]
        if i == 1:
            holes.append((W / 2 - .55, W / 2 + .55, 0, 2.1))
        batter = lambda u, v: .10 * np.clip(1 - v / 3, 0, 1) + .03 * fbm(u * .6, v * .6, 62)
        b.panel(STONE, o - Z * .4, U, Z, W, H + .4, 2.3, .085 if i < 3 else .3, .065, "castle_wall_slates", bulge=batter,
                openings=[(p, q, r + .4 if r else 0, s + .4) for p, q, r, s in holes], uvoff=rng.random(2))
        for k, (p, q, r, s) in enumerate(holes):
            e = o + U * p + Z * r
            reveal(b, e, U, q - p, s - r, .4, STONE)
            if s < 3:
                layout.plank_door(b, e - N * .26 + Z * .02, U, q - p, s - r - .02, 6, 63)
                b.rock(ROCK, o + U * W / 2 + N * .06 + Z * (s + .16), [q - p + .6, .36, .34], [U, -N, Z], 6, .05, 1.8, 64, shade(1.08))
                for t in (p - .13, q + .13):
                    for j in range(4):
                        b.rock(ROCK, o + U * t + N * .10 + Z * (.24 + j * .5), [.32 + .1 * (j % 2), .26, .49], [U, -N, Z], 5, .05, 1.8, 65 + j, shade(1.04, .1, rng))
            else:
                b.add("dark", [e - N * .38, e - N * .38 + U * (q - p), e - N * .38 + U * (q - p) + Z * (s - r), e - N * .38 + Z * (s - r)], [(0, 1, 2, 3)], np.zeros((4, 2)), [(0, 0), (.3, 0), (.3, .3), (0, .3)])
                b.rock(ROCK, o + U * W / 2 + N * .03 + Z * (r - .06), [.8, .3, .14], [U, -N, Z], 5, .05, 1.8, 66, shade(1.05))
                b.rock(ROCK, o + U * W / 2 + N * .02 + Z * (s + .12), [.86, .24, .26], [U, -N, Z], 5, .05, 1.8, 67, shade(1.05))
        for z, d in ((3.35, .2), (H - .05, .28)):          # 띠돌
            x = 0
            while x < W - .02:
                w = min(rng.uniform(.4, .65), W - x)
                b.rock(ROCK, o + U * (x + w / 2) + N * .02 + Z * z, [w * 1.03, .34, d], [U, -N, Z], 4, .05, 1.8, int(z * 30 + x * 17) + i, shade(1.05, .1, rng))
                x += w
    for sx in (-1, 1):                                     # 모서리돌
        for sy in (-1, 1):
            for i in range(int((H - .3) / .40)):
                a, c = (.55, .36) if i % 2 else (.36, .55)
                g = .10 * max(0, 1 - i * .40 / 3)
                b.rock(ROCK, [sx * (hw + .06 + g - a / 2), sy * (hw + .06 + g - c / 2), .2 + i * .40], [a, c, .39], np.eye(3), 4, .05, 1.8, 300 + i + sx * 40 + sy * 90, shade(1.05, .1, rng))
    # 다락
    z0, z1 = H + .1, H + 2.5
    b.panel(PLANK, [-hw - .1, -hw - .1, z0 + .02], [1, 0, 0], [0, 1, 0], W + .2, W + .2, 1., .8, color=(.7, .7, .7, 1))
    p0 = hw - .12
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.beam(TIMBER, [sx * p0, sy * p0, z0], [sx * p0, sy * p0, z1], .24, .24, [0, 1, 0], seed=401 + sx + sy * 3, color=shade(1.0), **kw)
    for o, U in sides:
        o, U = np.array(o, float), unit(U)
        N = np.cross(U, Z)
        m = o - N * .12
        for z, t in ((z0 + .10, .2), (z0 + .92, .14), (z1 - .08, .22)):
            b.beam(TIMBER, m + Z * z - U * .05, m + U * (W + .05) + Z * z, t, t, Z, seed=int(z * 10), color=shade(1.0, .1, rng), **kw)
        for u in np.arange(.38, W - .3, .27):
            b.beam(TIMBER, m + U * u + Z * (z0 + .2), m + U * u + Z * (z0 + .87), .07, .07, N, seed=int(u * 90), color=shade(1.05, .1, rng), **kw)
        s = np.linspace(0, 1, 6)
        for sg, e in ((1, .2), (-1, W - .2)):
            b.sweep(TIMBER, m + np.outer(e + sg * .72 * s, U) + np.outer(z1 - .85 + .78 * s ** .6, Z), .13, .13, N, seed=int(e * 9), color=shade(1.0), **kw)
    # 종
    bell = [(.0, .62), (.10, .61), (.17, .55), (.20, .40), (.235, .22), (.30, .08), (.37, .0), (.35, -.01), (.28, .08), (.0, .3)]
    lathe(b, "iron", [0, 0, z1 - 1.05], [(r * 1.25, h * 1.25) for r, h in bell], n=22, color=(3.2, 2.3, 1.0, 1), group="main")
    b.beam(TIMBER, [-hw + .1, 0, z1 - .18], [hw - .1, 0, z1 - .18], .2, .2, Z, seed=410, color=shade(1.0), **kw)
    # 뾰족지붕
    over = .5
    half, rise = hw + over, 4.4
    run = np.hypot(half, rise)
    for i in range(4):
        a = i * np.pi / 2
        R = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])
        e, U, S = np.array([half, -half, z1 - .30]), np.array([0, 1, 0]), unit([-half, 0, rise])
        j0 = len(b.parts)
        layout.roof_side(b, e, U, S, 2 * half, run, True, 420 + i, skip=lambda u, s: np.abs(np.asarray(u) - half) > half * (1 - np.asarray(s) / run) + .02)
        for p in b.parts[j0:]:
            p["v"] = p["v"] @ R.T
            if p["mat"] == TILE:
                p["c"] = p["c"] * np.array([.62, .78, .98, 1])
        q0, q1 = np.array([half, half, z1 - .28]) @ R.T, np.array([0, 0, z1 - .28 + rise])
        n = 17
        T = unit(q1 - q0)
        side = unit(np.cross(T, Z))
        for k in range(n):
            b.rock(TILE, q0 + (q1 - q0) * (k + .4) / n, [.31, .21, .10], [T, -side, np.cross(side, T)], 4, .03, .6, 430 + k + i * 20, (*np.array([.30, .20, .16]) * rng.uniform(.75, 1.15), 1))
    zt = z1 - .28 + rise
    b.beam(IRON, [0, 0, zt - .3], [0, 0, zt + 1.15], .045, .045, [0, 1, 0], tile=.5, chamfer=.008, wob=0)
    b.rock(IRON, [0, 0, zt + .22], [.18, .18, .18], np.eye(3), 5, .01, .5, 1, (3.2, 2.3, 1.0, 1))
    vane = np.array([(-.42, .70), (-.12, .74), (.10, .72), (.44, .82), (.10, .92), (-.12, .90), (-.42, .94), (-.30, .82)])
    for s in (-1, 1):       # 바람개비
        v = np.stack([vane[:, 0], np.full(8, .012 * s), zt + vane[:, 1]], -1)
        f = [(0, 1, 6, 7), (1, 2, 5, 6), (2, 3, 4, 5)]
        b.add(IRON, v, f if s < 0 else [q[::-1] for q in f], vane, vane, (2.2, 1.7, .9, 1))
    for p in b.parts[i0:]:
        p["v"] = turned(p["v"], (*TOWER, 0), 0)
        p["group"] = "tower"


def surround(b):
    """골목 문 양옆의 낮은 담과 집 사이를 막는 담."""
    corner = {h.name: footprint(h) for h in HOUSES}
    low = 1.15
    wall(b, (-2.3, -7.9), (-11.6, -7.9), low, 21)
    wall(b, (11.9, -7.9), (2.3, -7.9), low, 22)
    wall(b, (-11.7, -7.9), corner["h0"][1] - [.3, 0], low + .5, 23)
    wall(b, corner["h3"][0] + [.6, .1], (11.9, -7.9), low + .4, 24)
    wall(b, corner["h0"][0] - [.4, 0], (-12.1, -23.2), 1.9, 25)
    wall(b, (-11.9, -29.9), (-11.9, -33.4), 2.0, 26)
    wall(b, (-12.0, -33.3), (TOWER[0] - 1.8, -33.3), 2.2, 27, WALL2)
    wall(b, (TOWER[0] + 1.8, -33.0), (-1.9, -32.2), 2.2, 28, WALL2)
    wall(b, (9.2, -32.6), (12.4, -31.0), 1.9, 29)
    plank_gate(b, (12.35, -19.0), (12.35, -21.2), 2.1, 520)


def build(props):
    """props(이름, 자리, 각도, 크기, 기울임, 색, 묶음)는 소품을 놓는 함수를 돌려주는 함수."""
    LANTERNS.clear()
    b = Builder()
    put = props(b)
    paving(b)
    flags(b)
    smokes = [build_house(b, h) for h in HOUSES]
    tower(b)
    surround(b)
    well(b, put)
    round_bench(b)
    for i, s in enumerate(STALLS):
        stall(b, put, *s, 2000 + i * 300)
    cart(b, (-8.9, -30.6), 38)
    board(b, (-2.6, -29.2), 78)
    for h, side, u, z in ((HOUSES[0], "F", 3.35, 2.0), (HOUSES[1], "A", 3.55, 2.1), (HOUSES[2], "F", 4.55, 2.3), (HOUSES[3], "A", 3.25, 2.05), (HOUSES[4], "F", 5.2, 1.95)):
        at, way = (([.02, u, z], 0), ([-h.D + u, -.02, z], -90))[side == "A"]
        lantern(b, put, turned(at, h.at, h.yaw), h.yaw + way, .42)
    zz = lambda x, y: float(slope(x, y)) + .02
    P = lambda name, x, y, a=0.0, s=1.0, z=0.0: put(name, [x, y, zz(x, y) + z], a, s)
    for x, y, a, s in ((8.9, -13.4, .3, 1.0), (9.6, -14.1, 2.0, .97), (-10.6, -23.6, 1.1, 1.0), (10.9, -30.2, 2.2, 1.0), (10.2, -30.7, .4, .96), (-3.2, -9.0, .8, 1.0)):
        P("wine_barrel_01", x, y, a, s)
    for x, y, a, s, z in ((8.7, -11.2, .3, 1.1, 0), (8.75, -11.25, .9, 1.0, .40), (9.5, -18.7, .1, 1.1, 0), (6.9, -28.2, 1.2, 1.1, 0), (7.5, -28.5, .2, 1.0, 0), (-10.9, -12.6, .2, 1.1, 0)):
        P("wooden_crate_01", x, y, a, s, z)
    for x, y, a in ((9.55, -18.7, .5), (7.6, -28.5, 1.0), (-3.0, -10.0, 2)):
        P("wicker_basket_01", x, y, a, 1.0, .43 if x > 0 else 0)
    for x, y, a in ((8.2, -14.7, .4), (5.0, -28.0, 1.0), (-9.6, -22.6, .6)):
        P("wooden_stool_01", x, y, a)
    P("wooden_bucket_01", -10.9, -18.7, .4)
    flowers = []
    for h, side, u in ((HOUSES[0], "F", 6.6), (HOUSES[0], "F", 1.75), (HOUSES[2], "F", 1.7), (HOUSES[2], "F", 9.85), (HOUSES[4], "F", 1.55)):      # 창 밑의 꽃 화분
        lo = next(r for q, w, r, _ in h.windows["F"] if q < u < q + w)
        p = turned([.17, u, lo - .33], h.at, h.yaw)
        put("planter_box_01", p, np.radians(h.yaw + 90), .92)
        for t in np.linspace(-.36, .36, 14):
            flowers.append(turned([.17 + .1 * np.sin(t * 40), u + t, lo + .01], h.at, h.yaw))
    b.parts = [dict(p, group="walls" if p["group"] == "main" else p["group"]) for p in b.parts]
    return b, smokes, np.array(flowers)
