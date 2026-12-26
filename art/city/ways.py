"""도시에서 사람이 다닐 수 있는 곳과 할 일이 있는 자리를 game/city/plan.json에 적는다.

python ways.py      build_city.py geometry가 적은 /root/build/city/plan.json을 읽는다
칸 하나는 50cm. walk는 벽까지의 거리(10cm 단위, 0이면 못 다니는 곳), high는 땅의 높이(cm, 두 바이트)
"""
import base64
import json
import os
import sys

import numpy as np
from scipy.ndimage import distance_transform_edt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "../forest"), os.path.join(HERE, "../alley")]
import town_plan as T   # noqa: E402

PLAN = os.path.join(os.environ.get("OUT_DIR", "/root/build"), "city/plan.json")
CELL, X0, Y0, W, H = .5, -38.0, 130.0, 100, 250
BODY = .30                       # 사람의 반지름


def main():
    p = json.load(open(PLAN))
    fine = 5                     # 한 칸을 이만큼 잘게 나누어 잰다
    x = X0 + (np.arange(W * fine) + .5) * CELL / fine
    y = Y0 + (np.arange(H * fine) + .5) * CELL / fine
    X, Y = np.meshgrid(x, y)
    road = np.abs(X - T.road_x(Y))
    m, s, c = T.MARKET, T.STAIRS, T.COURT
    free = (road < 1.7) & (Y < T.MOAT[0] - 1.5)
    free |= (np.abs(X - T.AXIS) < 2.0) & (Y >= T.MOAT[0] - 1.6) & (Y < T.GATE[1] + .4)
    free |= (road < T.STREET - .05) & (Y > T.GATE[1]) & (Y < m[2] + .5)
    free |= (X > m[0]) & (X < m[1]) & (Y > m[2]) & (Y < m[3])
    free |= (X > s[0] + .1) & (X < s[1] - .1) & (Y > m[3] - .1) & (Y < s[3] + .4)
    free |= (X > c[0] + .5) & (X < c[1] - .5) & (Y > c[2] - .1) & (Y < c[3] - .1)
    for q in p["solid"]:
        if q[0] == "ring":
            free &= np.hypot(X - q[1], Y - q[2]) > q[3]
        elif q[0] == "box":
            free &= (np.abs(X - q[1]) > q[3] / 2) | (np.abs(Y - q[2]) > q[4] / 2)
        else:
            a = np.radians(q[5])
            u, v = (X - q[1]) * np.cos(a) + (Y - q[2]) * np.sin(a), -(X - q[1]) * np.sin(a) + (Y - q[2]) * np.cos(a)
            free &= (np.abs(u) > q[3] / 2) | (np.abs(v) > q[4] / 2)
    away = distance_transform_edt(free) * CELL / fine
    mid = away[fine // 2::fine, fine // 2::fine]
    walk = np.where(mid > BODY, np.clip(mid * 10, 1, 255), 0).astype(np.uint8)
    gx, gy = X[fine // 2::fine, fine // 2::fine], Y[fine // 2::fine, fine // 2::fine]
    high = np.where(gy < T.MOAT[0] - 1, T.ground_at(gx, gy), T.paved(gx, gy))
    from plan import height as forest
    high = np.where(gy < 140, forest(gx, -gy), high)
    up = np.clip((gy - s[2]) / (s[3] - s[2]), 0, 1)
    high = np.where(gy > m[3], T.LOW + .06 + up * (T.HIGH - T.LOW - .06), high)
    near = lambda x_, y_: float(mid[int((y_ - Y0) / CELL), int((x_ - X0) / CELL)])
    r = lambda *v: [round(float(k), 3) for k in v]
    # 가판마다 손님이 서는 자리: x, y, 보는 쪽(도)
    look = lambda dx, dy: float(np.degrees(np.arctan2(dy, dx)))
    stalls = []
    for q in p["stalls"]:
        at, front = np.array(q["at"][:2]), np.array(q["front"])
        n = (front - at) / np.linalg.norm(front - at)
        t = np.array([-n[1], n[0]])
        spots = []
        for k in (-1.0, -.33, .34, 1.0):
            e = at + n * (1.50 + .12 * abs(k)) + t * k
            if near(*e) > .12:
                spots.append(r(*e, look(*-n)))
        stalls.append(dict(kind=q["kind"], at=r(*q["at"]), keeper=r(*q["keeper"], look(*n)), spots=spots))
    # 둘러서서 이야기할 만한 빈 자리. 서로 겹치지 않게 고른다
    rng = np.random.default_rng(5)
    room = np.argwhere((mid > 1.35) & (gy > T.GATE[1] + 1) & (np.hypot(gx - T.FOUNTAIN[0], gy - T.FOUNTAIN[1]) > 4.4))
    side = np.argwhere((mid > .75) & (mid < 1.3) & (gy > T.GATE[1] + 2) & (gy < m[2]))      # 거리에서는 벽 쪽에
    rings = []
    for pool, most, gap in ((side, 14, 3.4), (room, 34, 3.0)):
        for i in rng.permutation(len(pool)):
            q = np.array([gx[tuple(pool[i])], gy[tuple(pool[i])]])
            if all(np.hypot(*(q - np.array(o[:2]))) > gap for o in rings) and most:
                rings.append(r(*q, near(*q)))
                most -= 1
    out = dict(cell=CELL, x=X0, y=Y0, w=W, h=H, walk=base64.b64encode(walk.tobytes()).decode(), high=base64.b64encode(np.round(high * 100).astype("<i2").tobytes()).decode(),
               stalls=stalls, rings=rings, doors=[r(*d) for d in p["doors"] if d[1] < 238], benches=[r(*d) for d in p["benches"]], lanterns=[r(*d) for d in p["lanterns"]],
               smokes=[r(*d) for d in p["smokes"]], fires=[r(*d) for d in p["fires"]], fountain=list(T.FOUNTAIN), pennants=[r(*d) for d in p["pennants"]])
    path = os.path.join(HERE, "../../game/city/plan.json")
    json.dump(out, open(path, "w"), separators=(",", ":"))
    print("다닐 수 있는 칸", int((walk > 0).sum()), "가판", len(stalls), [len(q["spots"]) for q in stalls], "모일 자리", len(rings), os.path.getsize(path) // 1024, "KB")
    if len(sys.argv) > 1:
        from PIL import Image
        a = np.repeat(np.repeat(walk[::-1] * 6, 4, 0), 4, 1)
        im = np.dstack([a, a, a])
        for q in rings:
            i, j = int((H - (q[1] - Y0) / CELL) * 4), int((q[0] - X0) / CELL * 4)
            im[i - 2:i + 2, j - 2:j + 2] = (255, 60, 60)
        for s_ in stalls:
            for q in s_["spots"]:
                i, j = int((H - (q[1] - Y0) / CELL) * 4), int((q[0] - X0) / CELL * 4)
                im[i - 1:i + 2, j - 1:j + 2] = (60, 255, 60)
        Image.fromarray(im).save(sys.argv[1])


if __name__ == "__main__":
    main()
