"""아랫마을에서 들어갈 수 있는 집의 안. 건물 좌표(cottage.py)로 짓는다: 문이 +x 쪽, 벽난로가 뒷벽(-x)에 있다."""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, p) for p in ("../bakery", "../square", "../alley")]
sys.path.append(os.path.join(HERE, "../inn"))
from cottage import turned   # noqa: E402
import layout   # noqa: E402
import rooms   # noqa: E402
from geo import Builder, fbm   # noqa: E402
from layout import shade   # noqa: E402
from room import board, reveal   # noqa: E402

Z = np.array([0, 0, 1.])
W = .30                 # 벽의 두께
F = .07                 # 마루의 높이
STONE, PLASTER, TIMBER, PLANK = "stone2", "plaster", "timber", "plank"


def bounds(h):
    """안쪽 네모: x 뒤와 앞, y 양 끝, 천장."""
    return -h.D + W, -W, W, h.L - W, h.H1 - .03


def holes(h):
    """면마다 창과 문: [(왼쪽 끝, 폭, 아래, 위, 문인가)]. 면을 바깥에서 마주 보고 왼쪽부터 잰다."""
    out = {}
    for k in "FAB":
        out[k] = [(u, w, F, top, True) for u, w, top in ([h.doors[k]] if k in h.doors else [])] + [(*q, False) for q in h.windows.get(k, [])]
    return out


def shell(b, h):
    x0, x1, y0, y1, C = bounds(h)
    rng = np.random.default_rng(h.seed)
    y, k = y0 - .05, 0
    while y < y1 + .05:
        w = rng.uniform(.17, .26)
        x = x0 - .02
        while x < x1 + .1:
            l = min(rng.uniform(1.4, 2.8), x1 + .12 - x)
            board(b, [x, y, F], [1, 0, 0], [0, 1, 0], l - .004, w - .005, h.seed + k, color=shade(1.0, .2, rng))
            x += l
            k += 1
        y += w
    b.panel("dark", [x0 - .05, y0 - .05, F - .02], [1, 0, 0], [0, 1, 0], x1 - x0 + .2, y1 - y0 + .1, 1, 2, group="room")
    H = C - F + .1
    warp = lambda u, v: .02 * fbm(u * .7, v * .7, h.seed)
    kw = dict(res=.07, disp=.012, height="white_rough_plaster", group="room", bulge=warp)
    cut = holes(h)
    # 안에서 본 벽. 바깥에서 왼쪽이 안에서는 오른쪽이다
    for side, o, U, w in (("F", [x1, y1, F - .02], [0, -1, 0], y1 - y0), ("A", [x1, y0, F - .02], [-1, 0, 0], x1 - x0), ("B", [x0, y1, F - .02], [1, 0, 0], x1 - x0), ("K", [x0, y0, F - .02], [0, 1, 0], y1 - y0)):
        o, U = np.array(o), np.array(U, float)
        ops = []
        for u, ww, lo, hi, door in cut.get(side, []):
            far = u + ww                                  # 안에서 본 왼쪽 끝
            left = (w + W - far) if side == "F" else (h.D - far - W if side == "A" else h.D - far - W)
            ops.append((left, left + ww, lo - F + .02 if not door else 0, hi - F + .02))
            p = o + U * left + Z * (lo - F + .02 if not door else .02)
            reveal(b, PLASTER, p, U, Z, ww, hi - lo, .10, 1.9, sides="lrt" if door else "lrtb")
            if not door:
                layout.window(b, p - U * .02 - Z * .01, U, ww + .04, hi - lo + .02, True, False, h.seed + int(u * 10), .10)
            else:
                for t in (-.07, ww + .07):
                    b.beam(TIMBER, p + U * t + np.cross(U, Z) * .02 - Z * .02, p + U * t + np.cross(U, Z) * .02 + Z * (hi - lo + .08), .14, .12, np.cross(U, Z), tile=.8, seed=int(u * 9), color=shade(.88), group="room")
            m = p + Z * (hi - lo + .08) + np.cross(U, Z) * .02
            b.beam(TIMBER, m - U * .2, m + U * (ww + .2), .16, .15, Z, tile=.8, seed=h.seed + int(u * 7), color=shade(.88), group="room")
        mat = STONE if side == "K" else PLASTER
        b.panel(mat, o, U, Z, w, H, 2.0 if side == "K" else 1.9, openings=ops, uvoff=rng.random(2), **({**kw, "disp": .045, "height": "stone_wall"} if side == "K" else kw))
    bk = dict(tile=.8, wob=.006, chamfer=.02, group="room")
    for x in (x0 + .02, x1 - .02):
        for y in (y0 + .02, y1 - .02):
            b.beam(TIMBER, [x, y, F], [x, y, C], .16, .16, [0, 1, 0], seed=int(abs(x * 31 + y * 7)), color=shade(.9, .12, rng), **bk)
    for y in (y0 + .03, y1 - .03):
        for z, s in ((F + .05, .13), (F + 1.16, .11)):
            crossed = any(lo < z + .1 and hi > z - .1 for _, _, lo, hi, _ in cut["A" if y < 1 else "B"])
            if not crossed:
                b.beam(TIMBER, [x0, y, z], [x1, y, z], s, .12, Z, seed=int(y * 9 + z * 10), color=shade(.85), **bk)
    w = .24
    for x in np.arange(x0 - .12, x1 + .1, w):
        b.panel(PLANK, [x, y0 - .1, C + rng.uniform(0, .006)], [0, 1, 0], [1, 0, 0], y1 - y0 + .2, w - .006, 1.0, .8, group="room", uvoff=rng.random(2), color=shade(.8, .2, rng))
    b.panel("dark", [x0 - .15, y0 - .15, C + .02], [0, 1, 0], [1, 0, 0], y1 - y0 + .3, x1 - x0 + .3, 1, 2, group="room")
    for i, y in enumerate(np.linspace(y0 + .3, y1 - .3, max(6, round((y1 - y0) / .85)))):
        b.beam(TIMBER, [x0, y, C - .08], [x1, y, C - .08], .13, .17, Z, seed=500 + i, color=shade(.88, .16, rng), **bk)
    m = (x0 + x1) / 2 + .1
    b.beam(TIMBER, [m, y0, C - .27], [m, y1, C - .27], .22, .22, Z, seed=61, color=shade(.95), tile=.9, wob=.009, chamfer=.03, group="room")


def door_back(b, h):
    """문의 안쪽 면. 게임에서 바깥 면과 함께 돈다."""
    u, w, top = h.doors["F"]
    i0, n, x = len(b.parts), 6, -.243
    rng = np.random.default_rng(h.seed + 77)
    for i in range(n):
        y = u + w / n * (i + .5)
        b.beam(PLANK, [x, y, F + .02], [x, y, top - .012], w / n * .985, .022, [-1, 0, 0], .5, chamfer=.005, wob=.001, tile=1.0, color=shade(.95, .16, rng), seed=600 + i)
    for z in (F + .32, top - .34):
        b.beam(PLANK, [x - .026, u + .05, z], [x - .026, u + w - .05, z], .035, .13, Z, .5, seed=int(z * 100), chamfer=.008, wob=.0015, tile=.8, color=shade(.98))
    ring, t = np.array([x - .05, u + w * .88, F + .98]), np.linspace(0, 2 * np.pi, 17)
    b.sweep("iron", ring + np.outer(np.cos(t), [0, 1, 0]) * .05 + np.outer(np.sin(t), Z) * .05, .012, .012, [1, 0, 0], chamfer=.004, wob=0, caps=False, tile=.5)
    for p in b.parts[i0:]:
        p["group"] = "door"


def hearth(b, h, fy):
    """여관의 벽난로를 이 집 뒷벽에 옮겨 짓는다."""
    x0, _, _, _, C = bounds(h)
    i0 = len(b.parts)
    keep, keep_w, rooms.C, rooms.FIRE_W = rooms.C, rooms.FIRE_W, C - F, 1.8
    rooms.hearth(b)
    rooms.C, rooms.FIRE_W = keep, keep_w
    for p in b.parts[i0:]:
        p["v"] = p["v"] + [x0 - rooms.XB, fy - rooms.FIRE_Y, F]
        p["group"] = "room"
    return np.array([x0 + rooms.FIRE_X - rooms.XB - .36, fy, F + .25])


def bed(b, x, y, turned_=0.0, size=1.0, tone=(1, 1, 1)):
    i0 = len(b.parts)
    keep, rooms.BED, keep_u, rooms.U = rooms.BED, (0, 0), rooms.U, 0
    rooms.bed(b)
    rooms.BED, rooms.U = keep, keep_u
    c, s = np.cos(np.radians(turned_)), np.sin(np.radians(turned_))
    for p in b.parts[i0:]:
        p["v"] = p["v"] * size @ np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]]).T + [x, y, F]
        p["group"] = "room"
        if p["mat"] == "wool":
            p["c"] = p["c"] * np.array([*tone, 1])


def shelf(b, p, q, z, out, seed, depth=.24):
    """벽 선반. p에서 q까지, out은 벽에서 나오는 쪽."""
    p, q, out = (np.asarray(v, float) for v in (p, q, out))
    for j in range(2):
        o = out * (.03 + depth / 2 * (j + .5))
        b.beam(PLANK, [*(p + o), z], [*(q + o), z], depth / 2 - .004, .03, Z, tile=.9, wob=.002, chamfer=.006, seed=seed + j, color=shade((1.2, 1.05, .9)), group="room")
    for t in (.12, .88):
        e = p + (q - p) * t
        b.beam(TIMBER, [*(e + out * .03), z - .20], [*(e + out * depth * .8), z - .03], .035, .04, Z, tile=.6, chamfer=.008, wob=.001, seed=seed + 5, color=shade(1.0), group="room")


def furnish(b, h, put):
    """집마다의 살림. 돌려주는 것: 불빛의 자리들과 부딪히는 가구(가운데 x, y, 폭 x, 폭 y, 높이)."""
    x0, x1, y0, y1, C = bounds(h)
    rng = np.random.default_rng(h.seed + 5)
    P = lambda name, x, y, a=0.0, s=1.0, z=0.0, tilt=None, color=(1, 1, 1, 1): put(name, [x, y, F + z], a, s, tilt, color, "room")
    solid, candles = [], []
    rx = lambda a: [[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]]

    def pots(p, q, z, out, seed):
        shelf(b, p, q, F + z, out, seed)
        p, q, out = (np.asarray(v, float) for v in (p, q, out))
        n = int(np.linalg.norm(q - p) / .26)
        r = np.random.default_rng(seed)
        for i in range(n):
            e = p + (q - p) * (i + .5) / n + out * .15
            k = r.random()
            if k < .4:
                P("ceramic_pot", *e, r.uniform(0, 6), r.uniform(.36, .50), z + .016)
            elif k < .7:
                P("wooden_bowl_02", *e, r.uniform(0, 6), 1.15, z + .016)
                P("wooden_bowl_02", *e, r.uniform(0, 6), 1.05, z + .05)
            elif k < .85:
                P("brass_pot_01", *e, r.uniform(0, 6), .5, z + .016)

    def table(x, y, a, s, stools):
        P("WoodenTable_01", x, y, a, s, color=(.8, .74, .70, 1))
        top = .55 * s
        c, w = np.array([x, y]), np.array([[np.cos(a), -np.sin(a)], [np.sin(a), np.cos(a)]])
        for dx, dy, r in stools:
            P("wooden_stool_02", *(c + w @ [dx, dy]), r, 2.2)
        solid.append((x, y, 1.45 * s if abs(np.cos(a)) > .7 else .8 * s, .8 * s if abs(np.cos(a)) > .7 else 1.45 * s, .8))
        return top

    def onions(x, y, n):
        z0 = C - F - .22
        b.beam("rope", [x, y, F + z0 + .12], [x, y, F + z0 - .055 * n], .012, .012, [0, 1, 0], tile=.15, chamfer=.003, wob=.002, group="room")
        for i in range(n):
            t = i * 2.3
            P("yellow_onion", x + np.cos(t) * .036, y + np.sin(t) * .036, t, rng.uniform(.8, 1.0), z0 - .055 * i - .07, rx(np.sin(t) * .8))

    if h.name == "n1":            # 노부부: 불가의 두 의자와 물레, 겹쳐 쌓은 책
        fire = hearth(b, h, 2.0)
        bed(b, x0 + .72, y1 - 1.22, 0, 1.0, (.8, .62, .55))
        solid.append((x0 + .72, y1 - 1.2, 1.25, 2.15, 1.0))
        P("gallinera_chair", x0 + 1.75, 1.05, -1.0)
        P("gallinera_chair", x0 + 1.85, 2.95, -2.2)
        solid += [(x0 + 1.75, 1.05, .6, .6, .9), (x0 + 1.85, 2.95, .6, .6, .9)]
        top = table(x1 - .85, 1.35, np.pi / 2, .92, ((-.1, .62, .3), (.2, -.62, 1.2)))
        P("wooden_candlestick", x1 - .95, 1.05, .5, 1, top + .002)
        candles.append((x1 - .95, 1.05, F + top + .24))
        P("wooden_bowl_02", x1 - .75, 1.55, .2, 1.3, top)
        for i in range(4):
            P("food_apple_01", x1 - .75 + .05 * np.cos(i * 1.7), 1.55 + .05 * np.sin(i * 1.7), i, .9, top + .035 + .01 * i, rx(.3 * i))
        P("spinning_wheel_01", x0 + 2.35, y1 - .75, -.5)
        solid.append((x0 + 2.35, y1 - .75, .8, .6, .9))
        rooms.rug(b, x0 + 1.75, 2.0, F, 1.3, 1.7, "room", 5, ((.46, .20, .15), (.80, .70, .50)))
        pots((x0 + 1.5, y1), (x1 - .5, y1), 1.62, (0, -1), 71)
        P("treasure_chest", x1 - .42, y1 - .75, np.pi / 2, .78)
        solid.append((x1 - .42, y1 - .75, .55, .85, .6))
        P("wicker_basket_01", x0 + .35, 3.35, .4, .95)
        onions(x0 + 2.4, 1.9, 8)
    elif h.name == "n2":          # 대장장이네: 식구 넷의 긴 식탁, 다락으로 오르는 사다리
        fire = hearth(b, h, 5.6)
        top = table(x0 + 2.75, 2.5, 0, 1.22, ((-.45, .72, .3), (.42, .74, 1.0), (-.40, -.72, .6), (.45, -.72, 2.0)))
        for i, (dx, dy) in enumerate(((-.45, .24), (.42, .24), (-.42, -.24), (.40, -.24))):
            P("wooden_bowl_02", x0 + 2.75 + dx, 2.5 + dy, i, 1.15, top)
        P("brass_pot_01", x0 + 2.75, 2.5, .4, .72, top)
        P("wooden_candlestick", x0 + 3.05, 2.52, .5, 1, top)
        candles.append((x0 + 3.05, 2.52, F + top + .24))
        bed(b, x0 + .72, y0 + 1.22, 180, 1.0, (.55, .60, .80))
        solid.append((x0 + .72, y0 + 1.2, 1.25, 2.15, 1.0))
        P("treasure_chest", x0 + .45, y0 + 2.85, np.pi / 2, .8)
        solid.append((x0 + .45, y0 + 2.85, .55, .85, .6))
        ladder = np.array([x1 - .75, y1 - .42])
        for s in (-1, 1):
            b.beam(TIMBER, [ladder[0] + s * .22, ladder[1] - .62, F], [ladder[0] + s * .22, ladder[1] + .02, C + .02], .06, .07, [1, 0, 0], tile=.7, wob=.003, chamfer=.014, seed=s + 5, color=shade((1.3, 1.1, .9)), group="room")
        for i in range(8):
            t = (i + .7) / 8.4
            b.beam(TIMBER, [ladder[0] - .22, ladder[1] - .62 + .64 * t, F + (C - F) * t], [ladder[0] + .22, ladder[1] - .62 + .64 * t, F + (C - F) * t], .04, .045, Z, tile=.7, wob=.002, chamfer=.01, seed=i, color=shade((1.3, 1.1, .9)), group="room")
        b.panel("dark", [ladder[0] - .34, ladder[1] - .30, C - .012], [0, 1, 0], [1, 0, 0], .62, .68, 1, .5, group="room")
        solid.append((ladder[0], ladder[1] - .2, .6, .8, 2.2))
        pots((x0 + 1.5, y1), (x1 - 1.3, y1), 1.62, (0, -1), 81)
        pots((x0 + 1.5, y1), (x1 - 1.3, y1), 1.98, (0, -1), 82)
        P("wine_barrel_01", x1 - .5, y0 + .48, .3, .85)
        P("wooden_bucket_02", x1 - .45, y0 + 1.2, .4, .75)
        solid.append((x1 - .5, y0 + .5, .7, .8, .9))
        P("wooden_crate_01", x0 + .55, y1 - .45, .1, 1.0)
        rooms.rug(b, x0 + 1.7, 5.5, F, 1.5, 2.0, "room", 7, ((.20, .26, .36), (.70, .62, .46)))
        P("wooden_stool_02", x0 + 1.75, 4.75, .4, 2.1)
        onions(x0 + 2.4, 4.4, 10)
    else:                         # 농가: 자루와 바구니, 큰 식탁, 침대 둘
        fire = hearth(b, h, 4.4)
        top = table(x0 + 3.45, 5.9, np.pi / 2, 1.28, ((-.45, .74, .3), (.42, .74, 1.0), (-.40, -.74, .6), (.45, -.74, 2.0)))
        P("wooden_cutting_board", x0 + 3.45, 5.6, .15, .95, top)
        P("crust_long", x0 + 3.45, 5.6, .22, 1, top + .037)
        P("wooden_candlestick", x0 + 3.40, 6.15, .5, 1, top)
        candles.append((x0 + 3.40, 6.15, F + top + .24))
        P("ceramic_pot", x0 + 3.60, 6.45, .2, .5, top)
        bed(b, x0 + .72, y1 - 1.22, 0, 1.0, (.62, .72, .48))
        bed(b, x0 + .68, y0 + 1.05, 180, .84, (.86, .70, .40))
        solid += [(x0 + .72, y1 - 1.2, 1.25, 2.15, 1.0), (x0 + .68, y0 + 1.05, 1.1, 1.85, .9)]
        for i, (x, y, s) in enumerate(((x1 - .55, y0 + .5, 1.0), (x1 - .48, y0 + 1.08, .92), (x1 - 1.1, y0 + .46, .95))):
            b.rock("sack", [x, y, F + .31 * s], [.50 * s, .46 * s, .66 * s], np.eye(3), 9, .16, .6, 700 + i, (1, 1, 1, 1), "room")
        solid.append((x1 - .75, y0 + .7, 1.1, 1.1, .7))
        P("wicker_basket_01", x1 - 1.7, y0 + .42, .3, 1.05)
        for i in range(12):
            P("yellow_onion", x1 - 1.7 + .13 * np.sqrt((i + .5) / 12) * np.cos(i * 2.4), y0 + .42 + .13 * np.sqrt((i + .5) / 12) * np.sin(i * 2.4), i, 1.0, .13, rx(.4 * (i % 3 - 1)))
        pots((x0 + 3.50, y1), (x1 - .2, y1), 1.62, (0, -1), 91)
        P("treasure_chest", x0 + .45, y0 + 2.62, np.pi / 2, .74)
        solid.append((x0 + .45, y0 + 2.6, .5, .8, .5))
        rooms.rug(b, x0 + 1.75, 4.4, F, 1.4, 1.9, "room", 9, ((.34, .36, .22), (.78, .68, .44)))
        P("gallinera_chair", x0 + 1.85, 3.5, -1.0)
        solid.append((x0 + 1.85, 3.5, .6, .6, .9))
        onions(x0 + 2.5, 2.6, 11)
        onions(x0 + 2.5, 2.9, 8)
    lx, ly = (x0 + x1) / 2 + .5, (y0 + y1) / 2 - .3
    b.beam("iron", [lx, ly, C - .16], [lx, ly, C - .40], .010, .010, [0, 1, 0], tile=.5, chamfer=.002, wob=0, group="room")
    put("wooden_lantern_01", [lx, ly, C - .93], .35, group="room")
    fy = fire[1]
    solid.append((x0 + .36, fy, .85, 1.85, 2.0))
    return fire, [(lx, ly, C - .69)], candles, solid


def build(b, h, put_for):
    """한 집의 안을 지어 b에 더한다. 돌려주는 자리는 모두 건물 좌표."""
    c = Builder()
    shell(c, h)
    door_back(c, h)
    found = furnish(c, h, put_for(c))
    for p in c.parts:
        p["v"] = turned(p["v"], h.at, h.yaw)
        p["group"] = h.name + ("door" if p["group"] == "door" else "")
    b.parts += c.parts
    return found
