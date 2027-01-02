"""서쪽 영주의 땅에 지은 것의 자리(0.1.74). 형식은 river_town.py와 같다"""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROPE = ((-3650., 1222.), (-3690., 1302.))


def ground():
    d = np.load(os.environ.get("OUT_DIR", "/root/build") + "/wilds/lord.npz"); ox, oz = d["at"]; from scipy import ndimage as nd
    return {k: (lambda x, z, a=d[k]: nd.map_coordinates(a, [(np.atleast_1d(np.asarray(z, float)) - oz) / 4, (np.atleast_1d(np.asarray(x, float)) - ox) / 4], order=1)) for k in ("H", "shore", "wood", "trail", "road")}, d


_g = ground()[0]["H"]; A, B = np.array(ROPE[0]), np.array(ROPE[1]); YA, YB = float(_g(*A)[0]), float(_g(*B)[0])
SPAN = float(np.hypot(*(B - A))) - 8.; RISE = YB - YA; MID = (A + B) / 2; BRIDGE_YAW = float(np.arctan2(*(B - A)))          # z축이 A에서 B로
import river_town as RT
N, S, E_, W = RT.N, RT.S, RT.E_, RT.W; HALF = np.pi; G, D = ground(); LV = float(D["level"])
h = lambda x, z: round(float(G["H"](x, z)[0]), 2)
CASTLE, TOWNC, JOUST, MAZE, HAWK, LODGE, ROSE, SWAN, KEEP, YARD, STAR, FIELD, BEES, CROW = (-3440., 745.), (-3262., 690.), (-3070., 905.), (-3245., 985.), (-3640., 985.), (-3370., 40.), (-2815., -40.), (-3085., 1385.), (-3835., 1420.), (-3745., 455.), (-4035., 250.), (-2850., 775.), (-3440., 1600.), (-3835., -330.)
# ---- 성 아래 마을: 샛길을 따라 집을 놓는다(river_town.py의 방식) ----
near = lambda n, r, c=TOWNC: (lambda l: l[np.hypot(l[:, 0] - c[0], l[:, 1] - c[1]) < r][::4, :2])(D[f"trail_{n}"])
SQUARE = (-3262., 690., 13., 12.)
STREETS = dict(high=(2.9, near(0, 92), (-1, 1)), low=(2.8, near(1, 84), (-1, 1)), garden=(2.7, np.vstack([[(-3262., 704.), (-3262.5, 718.)], near(4, 92)]), (-1, 1)), lane=(2.6, [(-3300, 660), (-3284, 676), (-3270, 686)], (-1, 1)), back=(2.6, [(-3254, 694), (-3232, 688), (-3206, 676), (-3190, 662)], (-1, 1)))
KIND = ["gabled_c:ochre", "stonehigh", "gabled_b", "stonehouse", "gabled_d:rose", "townhouse", "gabled_a:sage", "stonehigh:ochre", "gabled_c", "townhigh", "gabled_b:ochre", "stonehouse"]
SIZE = dict(RT.SIZE, stonehouse=(2.9, 4.5), stonehigh=(3.4, 5.0), townhouse=(4.1, 4.8), townhigh=(4.5, 4.9))


def houses():
    keep = {k: getattr(RT, k) for k in ("ground", "STREETS", "SQUARE", "KIND", "SIZE")}
    RT.ground, RT.STREETS, RT.SQUARE, RT.KIND, RT.SIZE = (lambda: ({"H": G["H"], "rd": G["shore"], "town": lambda x, z: np.ones(np.shape(x))}, D)), STREETS, (TOWNC[0], TOWNC[1], SQUARE[2], SQUARE[3]), KIND, SIZE
    import inspect; was = RT.houses; exec(inspect.getsource(was).replace("(-1576., -176., 0.", "(SQUARE[0], SQUARE[1], 0."), RT.__dict__); out = RT.houses(); RT.houses = was; [setattr(RT, k, v) for k, v in keep.items()]; return [q for q in out if np.hypot(q[1] - TOWNC[0], q[2] - TOWNC[1]) < 86]


TOWN_ = houses(); tx, tz = TOWNC; cx, cz = CASTLE; CY = h(cx, cz); jx, jz = JOUST; JY = h(jx, jz); r_ = lambda v: round(float(v), 2)
part = lambda f: [q for q in TOWN_ if f(q[1], q[2])]


def ringof(names, c, R, k, off=0., jit=0., face=None, seed=1):
    g = np.random.default_rng(seed); return [[names[i % len(names)], r_(c[0] + np.cos(a) * (R + g.normal(0, jit))), r_(c[1] + np.sin(a) * (R + g.normal(0, jit))), r_(np.arctan2(-np.cos(a), -np.sin(a)) if face is None else face)] for i in range(k) for a in [i / k * np.pi * 2 + off + g.normal(0, .05 if jit else 0)]]


def patch(names, c, hx, hz, dx, dz, yaw, seed=3):
    g = np.random.default_rng(seed); out = []
    for i, u in enumerate(np.arange(-hx, hx + .1, dx)):
        for j, v in enumerate(np.arange(-hz, hz + .1, dz)): out.append([names[(i * 3 + j) % len(names)], r_(c[0] + u * np.cos(yaw) + v * np.sin(yaw) + g.normal(0, .2)), r_(c[1] - u * np.sin(yaw) + v * np.cos(yaw) + g.normal(0, .2)), r_(yaw + g.choice([0, np.pi]) + g.normal(0, .06))])
    return out


def roses():
    g = np.random.default_rng(5); out = []
    l = D["trail_10"]          # 길 양쪽의 꽃담
    s_ = np.r_[0, np.cumsum(np.hypot(*np.diff(l[:, :2], axis=0).T))]
    for e in (-1, 1):
        for j, q in enumerate(np.arange(6., s_[-1], 3.1)):
            a, b = (np.array([np.interp(q + d, s_, l[:, k]) for k in (0, 1)]) for d in (0, 1.)); w = (b - a) / max(np.hypot(*(b - a)), 1e-3); p = a + np.array([-w[1], w[0]]) * e * g.uniform(3.6, 4.6)
            if np.hypot(*(p - ROSE)) < 74 and np.hypot(*(p - ROSE)) > 9 and (j * 7 + e) % 9 > 1: out.append([("rosebush", "rosebush_b", "rosebush")[int(g.integers(3))], r_(p[0]), r_(p[1]), r_(g.uniform(0, 6))])
    while len(out) < 96:
        a, r = g.uniform(0, 2 * np.pi), 8 + 74 * np.sqrt(g.random()); x, z = ROSE[0] + np.cos(a) * r * 1.3, ROSE[1] + np.sin(a) * r
        if G["road"](x, z)[0] > 9 and G["trail"](x, z)[0] > 4 and all(np.hypot(x - q[1], z - q[2]) > 4.5 for q in out) and np.hypot(x + 2815, z + 40) > 13: out.append([("rosebush", "rosebush_b", "rosebush")[len(out) % 3], r_(x), r_(z), r_(g.uniform(0, 6))])
    return out


KN = ["knight_a", "knight_b", "knight_c", "knight_a", "knight_d", "knight_b", "knight_a", "knight_c", "plinth", "knight_b"]
LAID = {
    "lordcastle": [[cx, cz], [["castlewall", cx, cz, 0., 1, CY], ["castlegate", cx, cz, 0., 1, CY], ["castlehall", cx, cz, 0., 1, CY], ["castlechapel", cx, cz, 0., 1, CY]]],
    "lordyard": [[cx + 14, cz + 20], [["castleyard", cx, cz, 0., 1, CY], *[["rosebush" + b, cx + x, cz + z, x * .7] for b, x, z in (("", 14.5, -11.5), ("_b", 15, 5.5), ("", 14.8, 9.5), ("_b", 20, -18), ("", 27, -18))], ["well", cx + 24, cz - 14, .3], ["stable", cx + 4, cz + 30, N], ["cart", cx + 18, cz + 29, 1.2], ["wagon", cx + 27, cz + 20, .5], ["barrels", cx - 6, cz + 24, .2], ["crates", cx - 9, cz + 25.5, 1.2], ["trough", cx + 12, cz + 25, .1], ["weaponrack", cx + 30, cz - 21, -2.3], ["quintain", cx + 22, cz - 24, .4], ["logpile", cx - 14, cz + 27, .1], ["lamp", cx + 36, cz + 5, -1.57], ["lamp", cx + 36, cz - 7, -1.57], ["lamp", cx + 15, cz - 9, -1.57], ["lamp", cx + 15, cz + 7, -1.57]]],
    "lordtown_w": [[tx - 40, tz + 20], part(lambda x, z: x < tx - 12)], "lordtown_e": [[tx + 30, tz - 10], part(lambda x, z: x >= tx - 12 and z < tz + 6)], "lordtown_s": [[tx + 20, tz + 45], part(lambda x, z: x >= tx - 12 and z >= tz + 6)],
    "lordsquare": [[tx, tz], [["lordpave", tx, tz, 0., 1, 0.], ["well", tx + 7, tz - 6, .3], ["stall:rug", tx - 8, tz + 7.5, N], ["stall:ochre", tx - 2, tz + 8.5, N], ["stall:sage", tx - 9, tz - 7, S], ["wagon", tx + 9, tz + 5, 1.1], ["crates", tx - 11, tz + 1, .4], ["barrels", tx + 10.5, tz - 1, .2], ["shrine", tx + 2, tz - 9.5, 0.]]],
    "joust": [[jx, jz], [["tiltyard", jx, jz, 0., 1, JY], ["grandstand", jx, jz - 16.2, S], ["joustrack", jx - 38, jz + 15, N], ["joustrack", jx + 38, jz + 15, N], ["quintain", jx - 30, jz + 22, .2], *[[{"": "tentstripe", ":rug": "tentstripe_b", ":sage": "tentstripe_c"}[t], r_(jx + x), r_(jz + z), yaw] for t, x, z, yaw in (("", -58, 12, E_), (":rug", -60, 2, E_), (":sage", -57, -9, E_), ("", 58, -11, W), (":rug", 60, 1, W), (":sage", 57, 12, W), (":rug", -14, 20, N), ("", 16, 21, N))], ["stall:rug", jx - 2, jz + 19, N], ["barrels", jx + 4, jz + 19, 0.], ["wagon", jx + 28, jz + 24, .8], ["trough", jx - 50, jz + 18, .2], ["trough", jx + 50, jz - 18, .2], *[["warbanner" + t, r_(jx + x), r_(jz + z), 0.] for t, x, z in ((":rug", -22, 13.2), ("", 0, 13.6), (":rug", 22, 13.2), ("", -44, -13), (":rug", 44, -13))]]],
    "lordmaze": [[*MAZE], [["maze", *MAZE, 0., 1, h(*MAZE)]]],
    "hawk": [[*HAWK], [["hawktower", *HAWK, -1.9], ["mews", HAWK[0] + 9, HAWK[1] + 11, -2.4], *[["falcon", r_(HAWK[0] + 9 + x * np.cos(-2.4) + .2 * np.sin(-2.4)), r_(HAWK[1] + 11 - x * np.sin(-2.4) + .2 * np.cos(-2.4)), r_(-2.4 + .3 * np.sin(i * 3)), 1, r_(h(HAWK[0] + 9, HAWK[1] + 11) + 1.23)] for i, x in enumerate((-4.2, -2.52, .84, 4.2))], ["logpile", HAWK[0] - 8, HAWK[1] + 6, .4], ["crates", HAWK[0] + 4, HAWK[1] - 7, .9]]],
    "lordlodge": [[*LODGE], [["chalethigh", LODGE[0], LODGE[1] - 4, .35], ["cabin", LODGE[0] + 19, LODGE[1] - 1, -.7], ["antlerpost", LODGE[0] + 15, LODGE[1] + 19, .8], ["hidestretch", LODGE[0] - 12, LODGE[1] + 7, .7], ["hidestretch", LODGE[0] - 15, LODGE[1] + 3, .9], ["logpile", LODGE[0] - 13, LODGE[1] - 8, .2], ["coldfire", LODGE[0] + 3, LODGE[1] + 13, 0.], ["weaponrack", LODGE[0] + 9, LODGE[1] - 7, .3], ["hunterstand", LODGE[0] - 46, LODGE[1] - 30, 1.], ["hunterstand", LODGE[0] + 60, LODGE[1] - 52, 4.], ["barrels", LODGE[0] + 13, LODGE[1] + 4, 1.]]],
    "roses": [[*ROSE], [["rosegate", ROSE[0], ROSE[1], .25], ["stoneman", ROSE[0] + 11, ROSE[1] - 13, 2.4], ["stonedeer", ROSE[0] - 16, ROSE[1] - 9, .9], ["stoneman", ROSE[0] - 7, ROSE[1] - 24, -.6], ["stonedeer", ROSE[0] + 27, ROSE[1] - 26, 3.6], ["stonedeer", ROSE[0] + 31, ROSE[1] - 21, 3.1], *roses()]],
    "swans": [[*SWAN], [["swanhouse", SWAN[0] + 8, SWAN[1] - 6, 3.4, 1, round(LV + .12, 2)], ["jetty", SWAN[0] - 69, SWAN[1] + 2, E_, 1, round(LV + .35, 2)], *[["bigwillow", r_(SWAN[0] + np.cos(a) * R * 1.5), r_(SWAN[1] + np.sin(a) * R), i * 1.3] for i, (a, R) in enumerate(((.4, 60), (1.3, 62), (2.1, 60), (3.6, 62), (4.3, 60), (5.4, 61)))], ["swingtree", SWAN[0] - 40, SWAN[1] + 74, .5], ["shrine", SWAN[0] - 62, SWAN[1] + 42, 2.2]]],
    "oldcastle": [[*KEEP], [["oldhall", *KEEP, 0., 1, 88.], ["oldyard", *KEEP, 0., 1, 98.]]],
    "stoneknights": [[*YARD], [["knightyard", *YARD, 0., 1, h(*YARD)], *[[KN[int(i * 3 + j * 4) % 10], r_(YARD[0] - 15 + 7.5 * i), r_(YARD[1] + 8.4 * j), S if j < 0 else N] for j in (-1.25, -.5, .5, 1.25) for i in range(5)]]],
    "starpit": [[*STAR], [["scorch", *STAR, 0., 1, h(*STAR)], ["starstone", *STAR, .4]]],
    "pumpkinfield": [[*FIELD], [*patch(["pumpkins", "pumpkins_b"], FIELD, 40, 26, 9., 6.6, .1), *[["scareking", FIELD[0] + x, FIELD[1] + z, yaw] for x, z, yaw in ((-26, -10, .6), (4, 9, 2.), (28, -14, 5.), (-10, -24, 0.), (34, 19, 3.6))], ["farmhouse", FIELD[0] + 2, FIELD[1] - 48, 0.], ["barn", FIELD[0] + 26, FIELD[1] - 47, -.3], ["cart", FIELD[0] + 14, FIELD[1] - 38, .8], ["well", FIELD[0] - 12, FIELD[1] - 42, .2]]],
    "lordbees": [[*BEES], [["beehouse", BEES[0] - 8, BEES[1] - 14, .5], *[["skeprow", r_(BEES[0] - 2 + 3 * i), r_(BEES[1] + 2 + 6 * i), .3] for i in range(4)], *[["skeprow", r_(BEES[0] + 12 + 3 * i), r_(BEES[1] - 2 + 6 * i), .3] for i in range(3)], ["hives", BEES[0] - 20, BEES[1] + 4, .4], ["hives", BEES[0] - 18, BEES[1] + 14, .2], ["barrels", BEES[0] + 2, BEES[1] - 10, .6], ["wagon", BEES[0] + 12, BEES[1] - 14, 2.]]],
    "crowtower": [[*CROW], [["crowtower", *CROW, .7], ["crowtree", CROW[0] + 15, CROW[1] + 9, 1.], ["coldfire", CROW[0] + 7, CROW[1] - 6, 0.]]],
    "ropespan": [[r_(MID[0]), r_(MID[1])], [["ropespan", r_(MID[0]), r_(MID[1]), round(BRIDGE_YAW, 4), 1, round((YA + YB) / 2, 2)]]],
}
BARE = [[cx, cz, 84], [tx, tz, 92], [jx, jz, 78], [*MAZE, 62], [*HAWK, 32], [*LODGE, 32], [*ROSE, 12], [SWAN[0], SWAN[1], 30], [KEEP[0] - 32, KEEP[1], 50], [KEEP[0] + 40, KEEP[1], 44], [*YARD, 48], [*STAR, 54], [*FIELD, 62], [FIELD[0] + 10, FIELD[1] - 46, 30], [*BEES, 40], [*CROW, 36], [*ROPE[0], 10], [*ROPE[1], 10]]
