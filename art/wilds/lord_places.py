"""서쪽 영주의 땅(lord.py)의 장소(0.1.74). 짓는 법은 places.py와 같다. 앞은 +z. 자리는 lord_town.py.

/root/bv/bin/python art/wilds/lord_places.py [조각 ...]   -> game/wilds/models/lord.glb (조각을 적으면 /tmp/lord_some.glb)
"""
import os, sys
import numpy as np
from lord_castle import *          # noqa: F403
from lord_castle import V, H, UP, TAU, put, CASTLE
from lord_lawn import LAWN
from lord_old import OLD
from river_places import M, afar, lighter, slices, merge, coarse
HERE = os.path.dirname(os.path.abspath(__file__))

ALL = [*CASTLE, *LAWN, *OLD]
FARS = ["castlewall", "castlegate", "castlehall", "castlechapel", "tiltyard", "grandstand", "tentstripe", "hawktower", "mews", "swanhouse", "crowtower", "ropespan", "oldhall", "oldyard", "skeprow", "rosegate", "antlerpost"]


def main():
    H.S.clear(); want = sys.argv[1:]
    for make in ALL:
        if not want or make.__name__ in want: make(); print(make.__name__, sum(len(q[1]) for (p, s), ps in H.S.items() if p.split("@")[0] == make.__name__ and "far" not in p for q in ps), flush=True)
    for a, b in (("wall", "oldwall"), ("rock", "oldrock")):          # 옛 성은 이끼 낀 잿빛 돌
        for p in ("oldyard", "oldhall"): (p, a) in H.S and H.S.setdefault((p, b), []).extend(H.S.pop((p, a)))
    for n in FARS:
        if want and n not in want: continue
        if n.startswith("castle"): coarse(n, dict((f.__name__, f) for f in ALL)[n])          # 멀리서는 큰 벽면으로
        else: afar(n); lighter(n)
    merge()
    for n in ("castlewall", "maze", "oldyard", "oldhall", "lordpave"): (not want or n in want) and slices(n, 26.)
    M.save(os.path.join(HERE, "../../game/wilds/models/lord.glb") if not want else "/tmp/lord_some.glb")


if __name__ == "__main__":
    import lord_places; lord_places.main()
