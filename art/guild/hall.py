"""모험가 길드의 안. 광장 안쪽의 가장 큰 집(square.py의 h2)에 들어갈 수 있게 한다. 짓고 굽는 방법은 아랫마을의 집과 같다.

/root/bv/bin/python hall.py geometry | look <이름>:<눈>:<볼 곳>[:각도] ... | bake <sky|sun|lamp|fire> <크기> <샘플> | light <크기> | door
door는 광장 모형에서 이 집의 문짝을 따로 떼고(gddoor), 부딪히는 벽에 문만큼 틈을 내고, 집 안까지 들어온 돌바닥을 도려낸다. 광장을 다시 만들었을 때만 다시 한다.
"""
import dataclasses
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, p) for p in ("../lower", "../square", "../bakery", "../alley")]
sys.path.append(os.path.join(HERE, "../inn"))
import build_lower as B   # noqa: E402
import inside as I   # noqa: E402
import rooms   # noqa: E402
import square   # noqa: E402
from cottage import turned   # noqa: E402
from layout import shade   # noqa: E402
from room import lathe   # noqa: E402

h = dataclasses.replace(next(q for q in square.HOUSES if q.name == "h2"), name="gd", opens=True)
h = dataclasses.replace(h, at=(*h.at[:2], float(h.at[2]) if len(h.at) > 2 else 0.0))
B.L.HOUSES = [h]
B.OUT = B.ROOT + "/guild"
B.GAME = os.path.join(HERE, "../../game/guild/hall")
B.LM = 1536
Z, F, TIMBER, PLANK = I.Z, I.F, I.TIMBER, I.PLANK
BOARD = (5.75, 2.5, 1.02, 2.28)        # 게시판: 가운데 y, 폭, 아래와 위
COUNTER = 8.25                         # 접수대 앞면의 y


PAPERS = [(4.82, 1.70), (5.44, 1.65), (6.06, 1.71), (6.68, 1.65)]     # guild_board.gd의 PLACES와 같다


def shield(b, c, out, r, seed):
    """벽에 건 둥근 방패."""
    c, out = np.asarray(c, float), np.asarray(out, float)
    lathe(b, PLANK, c, [(r, 0), (r * .98, .018), (r * .6, .035), (.001, .045)], out, 28, .7, shade((.9, .72, .55)), "room")
    lathe(b, "iron", c, [(r + .012, -.004), (r + .014, .020), (r - .022, .026)], out, 28, .5, (1, 1, 1, 1), "room")
    lathe(b, "iron", c + out * .038, [(.085, 0), (.075, .012), (.055, .038), (.001, .055)], out, 16, .5, (1, 1, 1, 1), "room")


def book(b, x, y, z, a, size=(.24, .17, .035), tone=(.20, .085, .06)):
    c, s = np.cos(a), np.sin(a)
    u, v = np.array([c, s, 0]) * size[0] / 2, np.array([-s, c, 0])
    p = np.array([x, y, z])
    b.beam("sack", p - u * .96 + Z * size[2] / 2, p + u * .96 + Z * size[2] / 2, size[1] * .94, size[2] * .74, Z, tile=.3, chamfer=.002, wob=0, group="room", color=shade((1.5, 1.4, 1.2)))
    for k in (0, 1):
        b.beam("sack", p - u + Z * (size[2] * k), p + u + Z * (size[2] * k), size[1], .006, Z, tile=.4, chamfer=.002, wob=0, group="room", color=(*tone, 1))


def scroll(b, p, axis, l, r=.016):
    lathe(b, "sack", p, [(.001, 0), (r, 0), (r, l), (.001, l)], axis, 9, .25, shade((1.45, 1.35, 1.1)), "room")


def banner(b, y, x0, z1, w, l, tone, seed):
    """벽에 늘어뜨린 천. 아래가 뾰족하다."""
    u, v = np.meshgrid(np.linspace(-1, 1, 13), np.linspace(0, 1, 25))
    drop = l * v * (1 - .16 * np.abs(u) * v)
    P = np.stack([x0 + .035 + .012 * np.sin(u * 5 + seed) * v + .006 * np.sin(v * 9), y + u * w / 2, z1 - drop], -1)
    col = np.ones((*u.shape, 4))
    edge = (np.abs(u) > .80) | (v > .93)
    mark = (np.hypot(u * w / 2, (v - .42) * l) < .13) & (np.hypot(u * w / 2, (v - .42) * l) > .085) | (np.abs(u * w / 2) < .016) & (np.abs(v - .42) * l < .22) | (np.abs((v - .32) * l) < .016) & (np.abs(u * w / 2) < .085)
    col[..., :3] = np.where((edge | mark)[..., None], (.95, .72, .30), tone)
    b.grid("wool", P, np.stack([u * w / .9, v * l / .9], -1), np.stack([u * w / 2, v * l], -1), col, group="room", flip=True)
    b.beam(TIMBER, [x0 + .035, y - w / 2 - .06, z1 + .012], [x0 + .035, y + w / 2 + .06, z1 + .012], .03, .03, Z, tile=.6, chamfer=.008, wob=.001, group="room", color=shade(1.0))


def furnish(b, h, put):
    x0, x1, y0, y1, C = I.bounds(h)
    rng = np.random.default_rng(77)
    P = lambda name, x, y, a=0.0, s=1.0, z=0.0, tilt=None, color=(1, 1, 1, 1): put(name, [x, y, F + z], a, s, tilt, color, "room")
    kw = dict(tile=.8, wob=.003, chamfer=.012, group="room")
    solid, candles = [], []
    fire = I.hearth(b, h, 2.35)
    # 게시판: 문을 열면 마주 보인다
    c, w, lo, hi = BOARD
    n = 7
    for i in range(n):
        z = F + lo + (hi - lo) / n * (i + .5)
        b.beam(PLANK, [x0 + .055, c - w / 2, z], [x0 + .055, c + w / 2, z], .022, (hi - lo) / n - .004, Z, .5, tile=1.0, wob=.001, chamfer=.004, seed=900 + i, color=shade((1.25, 1.05, .82), .14, rng), group="room")
    for z in (lo - .04, hi + .04):
        b.beam(TIMBER, [x0 + .07, c - w / 2 - .12, F + z], [x0 + .07, c + w / 2 + .12, F + z], .10, .11, Z, seed=int(z * 50), color=shade(.95), **kw)
    for y in (c - w / 2 - .05, c + w / 2 + .05):
        b.beam(TIMBER, [x0 + .07, y, F + lo - .5], [x0 + .07, y, F + hi + .12], .10, .10, [0, 1, 0], seed=int(y * 50), color=shade(.95), **kw)
    r = np.linspace(0, 1, 9)      # 게시판 위의 작은 처마
    b.panel(PLANK, [x0 + .34, c - w / 2 - .2, F + hi + .10], [0, 1, 0], [-.30, 0, .16], w + .4, .34, 1.0, .3, group="room", color=shade(.95))
    b.panel(PLANK, [x0 + .02, c - w / 2 - .2, F + hi + .245], [0, 1, 0], [.30, 0, -.16], w + .4, .34, 1.0, .3, group="room", color=shade(.8))
    for y in (c - w / 2 - .62, c + w / 2 + .62):
        banner(b, y, x0, C - .34, .62, 1.55, (.62, .16, .12), int(y * 3))
    # 접수대
    a0, a1, top, d = x0 + 1.05, x1 - 1.25, 1.04, .62
    y = COUNTER
    for i in range(3):
        yy = y + d / 3 * (i + .5) - .05
        b.beam(TIMBER, [a0 - .05, yy, F + top - .028], [a1 + .07, yy, F + top - .028], d / 3 - .004, .056, Z, seg=.12, seed=400 + i, color=(*np.array([1.45, 1.16, .88]) * rng.uniform(.92, 1.06), 1), **kw)
    n = 18
    ww = (a1 - a0) / n
    for i in range(n):
        b.beam(PLANK, [a0 + ww * (i + .5), y + .03, F], [a0 + ww * (i + .5), y + .03, F + top - .06], ww * .985, .03, [0, 1, 0], .5, tile=1., wob=.001, chamfer=.006, seed=410 + i, color=shade(.86, .16, rng), group="room")
    for z in (.06, top - .13):
        b.beam(TIMBER, [a0, y + .005, F + z], [a1, y + .005, F + z], .05, .11, Z, seed=430 + int(z * 10), color=shade(.95), **kw)
    for x in np.linspace(a0 + .03, a1 - .03, 4):
        b.beam(TIMBER, [x, y, F], [x, y, F + top - .06], .10, .06, [0, 1, 0], seed=int(-x * 40), color=shade(.95), **kw)
    for x, s in ((a0, -1), (a1, 1)):
        b.panel(PLANK, [x + .02 * s, (y + .02) if s > 0 else (y + d - .08), F], [0, s, 0], Z, d - .1, top - .06, 1., .5, group="room", color=shade(.8))
    b.panel(PLANK, [a1, y + .05, F], [-1, 0, 0], Z, a1 - a0, top - .06, 1., .5, group="room", color=shade(.6))       # 안에서 본 앞판
    solid.append(((a0 + a1) / 2, y + d / 2 - .05, a1 - a0 + .1, d, 1.1))
    P("wooden_candlestick", a1 - .35, y + .36, .5, 1, top)
    candles.append((a1 - .35, y + .36, F + top + .24))
    book(b, (a0 + a1) / 2 - .15, y + .26, F + top + .003, .12, (.42, .30, .05))
    book(b, a0 + .42, y + .33, F + top + .003, .5, tone=(.09, .12, .09))
    book(b, a0 + .44, y + .32, F + top + .045, .2, (.22, .16, .04), (.22, .15, .07))
    P("wooden_bowl_02", a1 - .85, y + .30, .2, .9, top)
    for i in range(4):
        scroll(b, [a0 + .85 + .045 * i, y + .20 + .01 * (i % 2), F + top + .018 + .025 * (i == 3)], [.15, 1, 0], .24)
    # 뒤쪽 벽의 선반과 궤짝
    I.shelf(b, (x0, y1 - 2.0), (x0, y1 - .15), F + 1.25, (1, 0), 951)
    I.shelf(b, (x0, y1 - 2.0), (x0, y1 - .15), F + 1.70, (1, 0), 961)
    for z in (1.266, 1.716):
        t = y1 - 1.9
        while t < y1 - .3:
            k = rng.random()
            if k < .45:
                for j in range(3):
                    scroll(b, [x0 + .05, t + .05 + .04 * (j % 2 + j * .5), F + z + .016 + .028 * (j == 2)], [1, .05, 0], .20)
                t += .24
            elif k < .8:
                for j in range(2):
                    book(b, x0 + .15, t + .10, F + z + .04 * j, rng.uniform(-.2, .2) + np.pi / 2, (.20, .15, .035), rng.choice(((.22, .09, .06), (.09, .12, .15), (.18, .14, .07)), axis=0))
                t += .28
            else:
                P("ceramic_pot", x0 + .15, t + .12, rng.uniform(0, 6), .4, z)
                t += .30
    P("treasure_chest", x0 + .42, y1 - .65, np.pi / 2, .80)
    P("treasure_chest", x0 + .42, y1 - 1.65, np.pi / 2, .72)
    solid.append((x0 + .42, y1 - 1.15, .6, 1.9, .7))
    for i, x in enumerate((x1 - .5, x1 - 1.2)):
        P("wine_barrel_01", x, y1 - .45, i * 1.3, .85)
    solid.append((x1 - .85, y1 - .45, 1.5, .75, .9))
    P("wooden_crate_01", x1 - .48, y1 - 1.25, .15, 1.0)
    solid.append((x1 - .48, y1 - 1.25, .6, .6, .6))
    # 창병기 걸이: 불가 왼쪽 벽
    wx0, wx1 = x0 + 2.3, x1 - .7
    for z in (.42, 1.30):
        b.beam(TIMBER, [wx0, y0 + .13, F + z], [wx1, y0 + .13, F + z], .07, .10, Z, seed=int(z * 90), color=shade(1.0), **kw)
    for i, x in enumerate(np.linspace(wx0 + .2, wx1 - .2, 8)):
        l = (2.05, 1.35, 2.15, 2.0, 1.45, 2.1, 1.30, 1.95)[i]
        lean = .06 * np.sin(i * 2.1)
        b.beam(TIMBER, [x, y0 + .24, F + .01], [x + lean, y0 + .13, F + l], .030, .030, [0, 1, 0], tile=.6, wob=.002, chamfer=.010, seed=700 + i, color=shade((1.35, 1.1, .85), .1, rng), group="room")
        tip = np.array([x + lean, y0 + .13, F + l])
        if l > 1.6:           # 창
            b.sweep("iron", tip + np.outer(np.linspace(-.03, .26, 7), Z), .055, .014, [0, 1, 0], tile=.5, chamfer=.004, wob=0, taper=np.array([.5, .55, .7, 1.0, .85, .5, .06]), group="room")
        else:                 # 도끼
            b.beam("iron", tip + [-.03, 0, -.08], tip + [.13, 0, -.08], .16, .020, [0, 1, 0], tile=.5, chamfer=.006, wob=0, group="room")
    solid.append(((wx0 + wx1) / 2, y0 + .16, wx1 - wx0, .36, 2.0))
    for i, x in enumerate(np.linspace(wx0 + .45, wx1 - .45, 3)):
        shield(b, [x, y0 + .03, F + 2.30 - .08 * (i == 1)], [0, 1, 0], .26 + .04 * (i == 1), i)
    # 긴 식탁과 불가의 의자
    tx, ty = x0 + 3.65, 2.85
    P("WoodenTable_01", tx, ty, np.pi / 2, 1.42, color=(.8, .74, .70, 1))
    t = .55 * 1.42
    for dx, dy, a in ((-.86, -.55, .3), (-.84, .45, 1.0), (.88, -.4, .6), (.86, .55, 2.0), (.1, 1.42, .2)):
        P("wooden_stool_02", tx + dx, ty + dy, a, 2.2)
    solid.append((tx, ty, 1.15, 2.05, .8))
    P("wooden_candlestick", tx + .05, ty + .1, .5, 1, t)
    candles.append((tx + .05, ty + .1, F + t + .24))
    for dx, dy, s in ((-.3, -.45, .9), (.28, .5, .95), (-.25, .42, .85)):
        P("wooden_bowl_02", tx + dx, ty + dy, dx * 9, s, t)
    P("brass_pot_01", tx + .22, ty - .25, 1.0, .5, t)
    book(b, tx - .1, ty + .68, F + t + .002, 1.2, (.30, .22, .03), (.11, .09, .14))
    P("gallinera_chair", x0 + 1.75, 1.35, -1.0)
    P("gallinera_chair", x0 + 1.75, 3.45, -2.3)
    solid += [(x0 + 1.75, 1.35, .6, .6, .9), (x0 + 1.75, 3.45, .6, .6, .9)]
    rooms.rug(b, x0 + 2.6, 5.75, F, 3.3, 1.7, "room", 5, ((.40, .15, .12), (.82, .66, .40)))
    P("wooden_bucket_02", x1 - .4, 4.55, .4, .75)
    P("wicker_basket_01", x0 + .4, 3.95, .4, 1.0)
    lamps = []
    for ly in (3.1, 7.75):
        lx = (x0 + x1) / 2 + .35
        b.beam("iron", [lx, ly, C - .16], [lx, ly, C - .40], .010, .010, [0, 1, 0], tile=.5, chamfer=.002, wob=0, group="room")
        put("wooden_lantern_01", [lx, ly, C - .93], .35, group="room")
        lamps.append((lx, ly, C - .69))
    solid.append((x0 + .36, fire[1], .85, 1.85, 2.0))
    return fire, lamps, candles, solid


I.furnish = furnish


def light(size):
    import importlib.util       # 빵집에도 light가 있어서 자리로 찾는다
    spec = importlib.util.spec_from_file_location("lower_light", os.path.join(HERE, "../lower/light.py"))
    low = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(low)
    low.bakery.GAME, low.OUT = B.GAME, B.OUT
    low.main(size, 5.2)      # 등이 둘뿐인 큰 방이라 밤에 조금 더 밝게


def papers():
    """게시판의 종이가 받을 빛의 자리. 종이 뒤 널의 UV2를 homes.json에 적는다. 게임이 켜질 때 찾으면 화면이 멈칫한다"""
    import json
    sys.path.append(os.path.join(HERE, "../forest"))
    import glb
    j, data = glb.split(f"{B.GAME}/models/rooms.glb")
    turn, found = np.radians(92), []
    out = np.array([np.cos(turn), 0, -np.sin(turn)])
    tris = []
    for mesh in j["meshes"]:
        if mesh["name"].startswith("plank__"):
            for p in mesh["primitives"]:
                a = p["attributes"]
                order = glb.accessor(j, data, p["indices"]).reshape(-1, 3).astype(int)
                v, n, uv = (glb.accessor(j, data, a[k]) for k in ("POSITION", "NORMAL", "TEXCOORD_1"))
                keep = n[order[:, 0]] @ out > .9
                tris.append(np.hstack([v[order[keep]].mean(1), uv[order[keep]].mean(1)]))
    tris = np.vstack(tris)
    for along, high in PAPERS:
        x, z = -6.612, -along
        at = np.array([x * np.cos(turn) + z * np.sin(turn) + 9.4, high, -x * np.sin(turn) + z * np.cos(turn) + 31.6])
        found.append([round(float(c), 5) for c in tris[np.argmin(((tris[:, :3] - at) ** 2).sum(1)), 3:]])
    path = f"{B.GAME}/homes.json"
    info = json.load(open(path))
    info["gd"]["papers"] = found
    json.dump(info, open(path, "w"), indent="\t", default=float)
    print("종이의 빛", found)


def door():
    """광장 모형에서 문짝을 떼어 따로 두고, 부딪히는 벽에 틈을 낸다. 두 번째부터는 아무 일도 하지 않는다."""
    import json
    sys.path.insert(0, os.path.join(HERE, "../forest"))
    import glb
    game = os.path.join(HERE, "../../game/square/models")
    u, w, top = h.doors["F"]
    back = lambda v: turned(np.stack([v[:, 0] - h.at[0], -v[:, 2] - h.at[1], v[:, 1] - h.at[2]], -1), (0, 0), -h.yaw)
    for part in ("static", "shade"):
        path = f"{game}/{part}.glb"
        j, data = glb.split(path)
        if any("gddoor" in q.get("name", "") for q in j["nodes"]):
            print(part, "이미 떼었다")
            continue
        data = bytearray(data[:j["buffers"][0]["byteLength"]])
        for node in [q for q in j["nodes"] if q.get("name", "") in ("plank__h2_0", "iron__h2_0")]:
            mesh = j["meshes"][node["mesh"]]
            p = mesh["primitives"][0]
            v, t = back(glb.accessor(j, bytes(data), p["attributes"]["POSITION"])), glb.accessor(j, bytes(data), p["indices"]).reshape(-1, 3)
            leaf = ((v[:, 0] > -.42) & (v[:, 0] < .04) & (v[:, 1] > u - .01) & (v[:, 1] < u + w + .01) & (v[:, 2] > -.02) & (v[:, 2] < top + .01))[t].all(1)
            print(part, node["name"], int(leaf.sum()), "/", len(t))
            if not leaf.any():
                continue
            if leaf.all():
                node["name"] = node["name"].replace("h2", "gddoor")
                continue
            acc = j["accessors"][p["indices"]]
            kind = glb.TYPE[acc["componentType"]]
            new = []
            for faces in (t[~leaf], t[leaf]):
                while len(data) % 4:
                    data.append(0)
                raw = faces.ravel().astype(kind).tobytes()
                j["bufferViews"].append(dict(buffer=0, byteOffset=len(data), byteLength=len(raw), target=34963))
                j["accessors"].append(dict(bufferView=len(j["bufferViews"]) - 1, componentType=acc["componentType"], count=int(faces.size), type="SCALAR"))
                data += raw
                new.append(len(j["accessors"]) - 1)
            p["indices"] = new[0]
            j["meshes"].append(dict(name=node["name"].replace("h2", "gddoor"), primitives=[{**p, "indices": new[1]}]))
            j["nodes"].append({**{k: q for k, q in node.items() if k != "children"}, "name": node["name"].replace("h2", "gddoor"), "mesh": len(j["meshes"]) - 1})
            j["scenes"][0]["nodes"].append(len(j["nodes"]) - 1)
        while len(data) % 4:
            data.append(0)
        j["buffers"][0]["byteLength"] = len(data)
        glb.join(path, j, bytes(data))
    path = f"{game}/collision.glb"
    j, data = glb.split(path)
    p = j["meshes"][0]["primitives"][0]
    v, t = glb.accessor(j, data, p["attributes"]["POSITION"]), glb.accessor(j, data, p["indices"]).reshape(-1, 3)
    q = back(v)
    front = (np.abs(q[:, 0] - .04) < .08)[t].all(1) & ((q[:, 1] > -.3) & (q[:, 1] < h.L + .3))[t].all(1)
    if front.sum() != 2 or q[t[front]][:, :, 1].max() < u + 1:
        return print("벽에는 이미 틈이 있다")
    far = np.unique(t[front])
    far = far[q[far, 1] > u + 1]
    v = v.copy()
    v[far] = np.stack([*(lambda e: (e[:, 0], q[far, 2] + h.at[2], -e[:, 1]))(turned(np.c_[q[far, 0], np.full(len(far), u), q[far, 2]], h.at, h.yaw))], -1)      # 나머지 반쪽은 길드의 collision이 맡는다
    acc = j["accessors"][p["attributes"]["POSITION"]]
    o = j["bufferViews"][acc["bufferView"]].get("byteOffset", 0) + acc.get("byteOffset", 0)
    raw = v.astype(np.float32).tobytes()
    data = bytearray(data)
    data[o:o + len(raw)] = raw
    glb.join(path, j, bytes(data[:j["buffers"][0]["byteLength"]]))
    print("벽에 틈을 냈다")


def clear():
    """집 안까지 들어온 광장의 돌바닥과, 광장 끝을 막던 보이지 않는 벽을 도려낸다."""
    sys.path.insert(0, os.path.join(HERE, "../forest"))
    import glb
    game = os.path.join(HERE, "../../game/square/models")
    back = lambda v: turned(np.stack([v[:, 0] - h.at[0], -v[:, 2] - h.at[1], v[:, 1] - h.at[2]], -1), (0, 0), -h.yaw)
    x0, x1, y0, y1 = I.bounds(h)[0] - .05, -.02, .26, h.L - .26
    path = f"{game}/static.glb"
    j, data = glb.split(path)
    data = bytearray(data[:j["buffers"][0]["byteLength"]])
    for node in [q for q in j["nodes"] if q.get("name", "").startswith("cobble__street")]:
        p = j["meshes"][node["mesh"]]["primitives"][0]
        q, t = back(glb.accessor(j, bytes(data), p["attributes"]["POSITION"])), glb.accessor(j, bytes(data), p["indices"]).reshape(-1, 3)
        gone = ((q[:, 0] > x0) & (q[:, 0] < x1 - .16) & (q[:, 1] > y0) & (q[:, 1] < y1))[t].all(1)
        if gone.any():
            # 돌바닥의 구간들은 같은 삼각형 목록을 나눠 쓴다. 그 자리에 고쳐 쓰면 다른 구간의 돌까지 빠지므로 새 목록을 만들어 준다
            acc = j["accessors"][p["indices"]]
            raw = t[~gone].ravel().astype(glb.TYPE[acc["componentType"]]).tobytes()
            while len(data) % 4:
                data.append(0)
            j["bufferViews"].append(dict(buffer=0, byteOffset=len(data), byteLength=len(raw), target=34963))
            j["accessors"].append(dict(bufferView=len(j["bufferViews"]) - 1, componentType=acc["componentType"], count=int((~gone).sum() * 3), type="SCALAR"))
            p["indices"] = len(j["accessors"]) - 1
            data += raw
            print(node["name"], int(gone.sum()), "장을 뺐다")
    while len(data) % 4:
        data.append(0)
    j["buffers"][0]["byteLength"] = len(data)
    glb.join(path, j, bytes(data))
    path = f"{game}/collision.glb"
    j, data = glb.split(path)
    p = j["meshes"][0]["primitives"][0]
    v, t = glb.accessor(j, data, p["attributes"]["POSITION"]).astype(float), glb.accessor(j, data, p["indices"]).reshape(-1, 3)
    q = back(v)
    walls = [(0, 1, x0), (0, -1, -x1), (1, 1, y0), (1, -1, -y1)]       # 축, 부호, 자리: 부호*q > 자리면 안쪽이다
    kept, n = [], 0
    for a in t:
        poly = np.c_[q[a], v[a]]
        inside = np.stack([k * poly[:, ax] - at for ax, k, at in walls], 1)
        if (inside <= 1e-6).all(0).any() or poly[:, 2].min() > 2.9:
            kept.append(v[a])
            continue
        for ax, k, at in walls:                                        # 바깥쪽 조각은 남기고 안쪽만 넘긴다
            d = k * poly[:, ax] - at
            parts = {1: [], -1: []}
            for i in range(len(poly)):
                m = (i + 1) % len(poly)
                for side in (1, -1):
                    if d[i] * side >= 0:
                        parts[side].append(poly[i])
                    if d[i] * d[m] < 0:
                        parts[side].append(poly[i] + (poly[m] - poly[i]) * d[i] / (d[i] - d[m]))
            out, poly = parts[-1], np.array(parts[1])
            kept += [np.array([out[0], out[i], out[i + 1]])[:, 3:] for i in range(1, len(out) - 1)]
            if len(poly) < 3:
                break
        n += 1
    print("부딪히는 면", n, "장을 도려냈다", len(t), "→", len(kept))
    m = glb.Model()
    flat = np.array(kept).reshape(-1, 3)
    f = np.cross(flat[1::3] - flat[::3], flat[2::3] - flat[::3])
    f = np.repeat(f / (np.linalg.norm(f, axis=1, keepdims=True) + 1e-12), 3, 0)
    m.add("collision", flat, np.arange(len(flat)).reshape(-1, 3), np.zeros((len(flat), 2)), f)
    m.save(path)


make = B.Walls.make


def walls(self):
    u, w, _ = h.doors["F"]
    self.fence(turned([[.04, u + w, 0], [.04, h.L + .04, 0]], h.at, h.yaw), high=6)
    make(self)


B.Walls.make = walls


if __name__ == "__main__":
    kind = sys.argv[1]
    if kind == "geometry":
        B.homes()
        papers()
    elif kind == "look":
        B.shot(f"{B.OUT}/homes.blend", "look", sys.argv[2:], B.HOME_ALBEDO, False)
    elif kind == "bake":
        B.bake_homes(sys.argv[2], int(sys.argv[3]), min(int(sys.argv[4]), {"lamp": 110, "fire": 110}.get(sys.argv[2], 999)))
    elif kind == "light":
        light(int(sys.argv[2]))
    elif kind == "door":
        door(), clear()
