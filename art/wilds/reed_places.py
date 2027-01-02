"""안개 갈대밭(reed.py)의 장소(0.1.75). 짓는 법은 places.py와 같다. 자리는 reed_town.py.

/root/bv/bin/python art/wilds/reed_places.py [조각 ...]   -> game/wilds/models/reed.glb (조각을 적으면 /tmp/reed_some.glb)
"""
import json, os, sys
from reed_village import *          # noqa: F403
from reed_village import H, VILLAGE, sections
from reed_wild import WILDS_
from river_places import M, afar, lighter, slices, merge
HERE = os.path.dirname(os.path.abspath(__file__))
ALL = [*VILLAGE, *WILDS_]
NOFAR = ["egretstand", "drownedchapel", "fallenbell", "huskreed", "mudmound"]


def main():
    json.dump([[n, c[0], c[1], c[2]] for n, c, _ in sections()], open(os.environ.get("OUT_DIR", "/root/build") + "/wilds/boards.json", "w"))
    H.S.clear(); want = sys.argv[1:]
    for make in ALL:
        if want and make.__name__ not in want: continue
        was = set(H.S); make(); print(make.__name__, sum(len(q[1]) for k, ps in H.S.items() if k not in was and "far" not in k[0] for q in ps), flush=True)
    for n in sorted({p.split("@")[0] for p, s in H.S}):
        if "~" not in n and n not in NOFAR: afar(n); lighter(n)
    merge()
    for n in ("fenplaza",): (not want or n in want) and slices(n, 26.)
    M.save(os.path.join(HERE, "../../game/wilds/models/reed.glb") if not want else "/tmp/reed_some.glb")


if __name__ == "__main__":
    import reed_places; reed_places.main()
