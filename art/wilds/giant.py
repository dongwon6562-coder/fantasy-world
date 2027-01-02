"""고목 숲의 거대한 나무(높이 35~42m). 가지를 뻗는 법은 oak.py와 같고, 땅 위로 드러난 굵은 뿌리를 더한다. gv python giant.py trees far
→ game/wilds/models/giants.glb, far_giants.glb, textures/far_giant.webp"""
import sys

import oak
from oak import *          # noqa: F403

KINDS = {
    "giant_a": (dict(seed=52, high=23.5, r=1.62, fork=10, spread=1.10, limb=13.5, rise=.15, wild=.15, flare=1.55, lean=.012, low=0), [(28, .15, 2, .92, 2.8), (12, .26, 4, .44, 4.2)]),
    "giant_b": (dict(seed=67, high=20.0, r=1.95, fork=10, spread=1.18, limb=13.5, rise=.14, wild=.16, flare=1.6, lean=.02, low=0), [(28, .15, 2, .92, 2.7), (12, .26, 4, .44, 4.1)]),
    "giant_c": (dict(seed=83, high=29.0, r=1.85, fork=11, spread=1.14, limb=13.0, rise=.15, wild=.10, flare=1.5, lean=.006, low=0), [(28, .15, 2, .92, 2.8), (12, .26, 4, .44, 4.2)]),          # 사람이 집을 얹는 나무
}


class Giant(Tree):
    """드러난 뿌리: 밑동에서 나와 땅을 더듬다가 끝에서 땅속으로 들어간다"""

    def walk(self, at, way, long, r0, r1, wild, rise, step=.5):
        return super().walk(at, way, long, r0, r1, wild * .32 if r0 >= self.k["r"] else wild, rise, step)          # 줄기는 곧다

    def grow(self):
        super().grow(); g, r = self.g, self.k["r"]; n = 9; turn = g.uniform(0, 6.28)
        for i in range(n):
            a = turn + i * 6.283 / n + g.normal(0, .16); L = g.uniform(3.4, 6.6); m = 13; s = np.linspace(0, 1, m); bend = np.cumsum(g.normal(0, .11, m)); w = a + bend; step = np.stack([np.cos(w), np.zeros(m), np.sin(w)], -1) * L / m
            P = np.array([np.cos(a), 0, np.sin(a)]) * r * .45 + np.cumsum(step, 0); P[:, 1] = g.uniform(2.0, 3.4) * np.exp(-s * 5.2) + .16 * np.sin(s * 9 + i) * (1 - s) - .55 * s ** 1.6
            self.limbs.append((P, r * g.uniform(.30, .44) * (1 - .72 * s ** .8), 1))


def make():
    return {k: (Giant(**v[0]), v[1]) for k, v in KINDS.items()}


def trees():
    m = glb.Model()
    for name, (t, levels) in make().items():
        for i, (sides, keep, step, share, size) in enumerate(levels):
            w, l = t.wood(sides, keep, step), t.leaves(share, size); m.add(f"{name}_wood__{i}", *w); m.add(f"{name}_leaf__{i}", *l); print(name, i, "wood", len(w[1]), "leaf", len(l[1]), "size", (l[0].max(0) - l[0].min(0)).round(1), "top", l[0][:, 1].max().round(1), "lowest leaf", l[0][:, 1].min().round(1))
        np.savez_compressed(f"{OUT}/{name}.npz", **{f"w{i}": a for i, a in enumerate(t.wood(14, .14, 2))}, **{f"l{i}": a for i, a in enumerate(t.leaves(*levels[0][3:]))})
    m.save(f"{GAME}/models/giants.glb")


def spine(t, y):
    """줄기의 높이 y에서의 자리와 굵기"""
    P, R = t.limbs[0][:2]; return float(np.interp(y, P[:, 1], P[:, 0])), float(np.interp(y, P[:, 1], P[:, 2])), float(np.interp(y, P[:, 1], R))


def sow():
    """큰 나무의 자리. 숲이 깊은 데에, 길과 물과 터를 비켜서 → game/country/giants.json"""
    import json
    import wood_town as W
    d = np.load(f"{OUT}/wood.npz"); H, (ox, oz) = d["H"], d["at"]; g = np.random.default_rng(67); at = lambda k, x, z: d[k][int((z - oz) / 4), int((x - ox) / 4)]; rows = [["giant_c", t[1], t[2], t[3], 1.0] for t in W.TREES]; n0 = len(rows); k_ = {k: d[k] for k in ("deep", "road", "trail", "pd", "wood", "rot")}
    kinds = make(); gz, gx = np.gradient(H, 4.); tilt = np.hypot(gx, gz)
    for _ in range(60000):
        x, z = g.uniform(-1380, 20), g.uniform(330, 2150); i = int((z - oz) / 4), int((x - ox) / 4); deep = k_["deep"][i]
        if g.random() > deep * 1.6 - .2 or k_["road"][i] < 8.5 or k_["trail"][i] < 5.5 or k_["pd"][i] < 12 or tilt[i] > .75 or k_["wood"][i] < .3 or d["wet"][i] or k_["rot"][i] > .5: continue
        if any(np.hypot(x - q[0], z - q[1]) < q[2] for q in W.CLEAR): continue
        gap = 21 + 26 * (1 - deep) + g.uniform(0, 8)
        if min(np.hypot(x - q[1], z - q[2]) for q in rows) < gap: continue
        rows.append([("giant_a", "giant_b", "giant_b", "giant_a", "giant_c")[g.integers(5)], round(x, 1), round(z, 1), round(g.uniform(0, 6.28), 2), round(float(np.exp(g.normal(-.06, .13))), 2)])
    json.dump(dict(spine={k: [[y, *[round(q, 2) for q in spine(t, y)]] for y in range(0, 21, 4)] for k, (t, _) in kinds.items()}, trees=rows, bare=W.BARE + __import__("wind_town").BARE), open(f"{GAME}/../country/giants.json", "w"), separators=(",", ":")); print("큰 나무", len(rows), "그루, 마을", n0)


if __name__ == "__main__":
    for q in sys.argv[1:]:
        if q == "far": oak.KINDS = KINDS; oak.far("far_giant", "far_giants")
        else: globals()[q]()
