"""큰 강과 다리 도시(river.py)의 장소(0.1.69). 짓는 법은 places.py와 같다. 앞은 +z. 자리는 river_town.py.

/root/bv/bin/python art/wilds/river_places.py [조각 ...]   -> game/wilds/models/river.glb (조각을 적으면 /tmp/river_some.glb)
"""
import os, sys
import numpy as np
from wind_places import *            # noqa: F403
from wind_places import V, H, M, UP, TAU, put, solid, skin, beam, log, block, stone, turn, ring, rod, fbm, both, merge, lantern, rng, afar, lighter, slices
HERE = os.path.dirname(os.path.abspath(__file__))


def skiff():
    """플레이어가 젓는 배(game/wilds/rowboat.gd). 앞은 -z, 원점은 물낯의 가운데. 바닥널이 물보다 조금 높아 안으로 물이 비치지 않는다"""
    n = "skiff"; g = rng(2201); L = 2.55; u = np.linspace(-1, 1, 33); k = np.linspace(0, 1, 9)
    half = np.where(u > 0, .86 * (1 - np.clip(u, 0, 1) ** 3.2 * .36), .86 * (1 - np.abs(np.clip(u, -1, 0)) ** 2.3) ** .75 + .015); rim = .50 + .20 * np.clip(-u, 0, 1) ** 2.2 + .07 * np.clip(u, 0, 1) ** 2; keel = -.20 + .42 * np.clip(-u, 0, 1) ** 3.4 + .10 * np.clip(u, 0, 1) ** 2
    def side(e, o):          # 겹쳐 댄 널 네 줄
        rows = []
        for j in range(5):
            for lip in ((0, 1) if 0 < j < 4 else (0,)): t = j / 4; rows.append((t, .022 * (1 - lip) * (1 if o > 0 else .4) if j else 0))
        return np.stack([np.stack([e * (half * (.50 + .50 * t ** .62) + b * o), keel + (rim - keel) * t, u * L], -1) for t, b in rows], 1)
    for e in (-1, 1):
        for o in (1, -1):
            P = side(e, o); P[..., 0] -= e * (.035 if o < 0 else 0); uv = np.stack(np.broadcast_arrays(u[:, None] * L / 1.3, np.linspace(0, 1.5, P.shape[1])[None]), -1); skin(n, "plank", P, out=V(e * o, 0, 0), tone=.62 if o > 0 else .72, uv=uv, ao=np.clip(.55 + .5 * (P[..., 1] + .1), .35, 1))
        for i in range(32): a = V(e * (half[i] - .01), rim[i] + .012, u[i] * L); b = V(e * (half[i + 1] - .01), rim[i + 1] + .012, u[i + 1] * L); put(n, "timber", beam(a, b, .075, .05, i % 3, wear=0), tone=.55)
        for z in np.arange(-1.7, 2.3, .58):
            h, r, q = (np.interp(z / L, u, w) for w in (half, rim, keel)); put(n, "timber", beam((e * (h - .055), r - .02, z), (e * (h * .64), .05, z), .05, .045, int(z * 9) % 5), tone=.55)
        z = -.38; h = np.interp(z / L, u, half); put(n, "timber", beam((e * (h - .02), .56, z - .17), (e * (h - .02), .56, z + .17), .09, .05, 3), tone=.5); rod(n, "iron", (e * (h - .02), .56, z), (e * (h - .02), .68, z), .012, 6, .6)
        for q in (-.05, .05): rod(n, "iron", (e * (h - .02), .66, z), (e * (h - .02), .77, z + q), .010, 6, .6)
    P = np.stack([np.stack([np.linspace(-1, 1, 7) * .86 * .64 * f, np.full(7, y), np.full(7, L)], -1) for f, y in ((.8, -.10), (1.15, .12), (1.42, .34), (1.55, .565))]); P[..., 0] *= .99; both(n, "plank", P, 1.3, .6, .7); put(n, "timber", beam((-.56, .57, L), (.56, .57, L), .07, .06, 4), tone=.5)
    for i in range(7):          # 바닥널
        x = -.48 + i * .16; z0 = -1.75 + .35 * (abs(x) / .48) ** 2; put(n, "plank", beam((x, .035, z0), (x, .035, 2.42), .152, .03, i), tone=g.uniform(.60, .85))
    w = np.interp(np.linspace(-.94, .97, 20), u, half * .80); skin(n, "plank", np.stack([np.stack([w * f, np.full(20, .030), np.linspace(-.94, .97, 20) * L], -1) for f in (-1, 1)], 1), 1.3, out=UP, tone=.45)
    for z, y in ((.62, .40), (1.95, .42), (-1.35, .44)):
        h = np.interp(z / L, u, half) - .07; put(n, "plank", beam((-h, y, z), (h, y, z), .27, .04, int(z * 5)), tone=.85); put(n, "timber", beam((0, .04, z), (0, y, z), .07, .07, 3), tone=.55)
    put(n, "timber", log((0, -.10, -2.38), (0, .86, -2.66), .055, 4, sides=8)[0], tone=.5)          # 뱃머리
    for i in range(3): q = np.linspace(0, TAU, 15); r = .17 - .022 * i; c = [(np.cos(a) * r + .22, .075 + .032 * i, -1.62 + np.sin(a) * r) for a in q]; [rod(n, "rope", c[j], c[j + 1], .017, 5, .75) for j in range(14)]
    rod(n, "rope", (.12, .15, -1.75), (.0, .70, -2.55), .012, 5, .75)
    bucket = [(.11, 0), (.135, .24), (.12, .24), (.10, .03), (.0, .03)]; ring(n, "timber", (-.30, .05, 1.35), bucket, 14, .7)
    lantern(n, 0, .80, -2.50, 0) if False else None
    solid(n, (0, .0, 0), (1.2, .12, 4.6))


def oar():
    """노 하나. 원점은 놋좆에 걸리는 자리, 손잡이는 -x, 물갈퀴는 +x"""
    n = "oar"; put(n, "driftwood", log((-.52, 0, 0), (1.45, 0, 0), .026, 5, sides=9)[0], tone=.9); put(n, "driftwood", log((-.66, 0, 0), (-.50, 0, 0), .020, 6, sides=8)[0], tone=1.1); put(n, "leather", log((-.10, 0, 0), (.12, 0, 0), .034, 7, sides=9)[0], tone=.6)
    t = np.linspace(0, 1, 9); w = .075 * np.clip(np.sin(np.pi * np.clip(t * .62 + .14, 0, 1)), 0, 1) ** .6 * np.array([.35, .7, .95, 1, 1, 1, 1, .97, .8])
    for e in (-1, 1): q = np.linspace(-1, 1, 5); P = np.stack(np.broadcast_arrays(1.38 + .62 * t[:, None], w[:, None] * q[None] * 1.05, e * (.016 * (1 - .6 * t[:, None]) * (1 - .6 * q[None] ** 2))), -1); skin(n, "driftwood", P, .6, out=V(0, 0, e), tone=.9)


ALL = [skiff, oar]
FARS = []


def main():
    H.S.clear(); want = sys.argv[1:]
    for make in ALL:
        if not want or make.__name__ in want: make(); print(make.__name__, sum(len(q[1]) for (p, s), ps in H.S.items() if p.split("@")[0] == make.__name__ and "far" not in p for q in ps), flush=True)
    for n in FARS:
        if not want or n in want: afar(n); lighter(n)
    merge()
    M.save(os.path.join(HERE, "../../game/wilds/models/river.glb") if not want else "/tmp/river_some.glb")


if __name__ == "__main__":
    import river_places; river_places.main()
