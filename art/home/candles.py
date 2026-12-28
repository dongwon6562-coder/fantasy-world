"""초 가게에서 사는 것: 접시에 세운 밀랍초 셋과 상에 놓는 작은 등불.

/root/bv/bin/python candles.py      game/home/models/candles.glb
이름과 앞뒤는 goods.py와 같다. 심지의 자리는 decor.gd의 FLAMES에 적는다.
"""
import os

import numpy as np

import goods
from geo import Builder
from room import lathe

HONEY, TALLOW, Z = (.92, .66, .30), (.98, .90, .72), np.array([0, 0, 1.])


def stub(b, group, p, r, l, tone):
    """타다 만 초. 위가 우묵하고 한쪽으로 촛농이 흘렀다. 심지 끝을 돌려준다."""
    p = np.asarray(p, float)
    lathe(b, "wax", p, [(r * 1.10, 0), (r * 1.01, l * .12), (r, l * .92), (r * .93, l), (r * .55, l - r * .22), (.001, l - r * .28)], n=20, tile=.6, color=(*tone, 1), group=group)
    for a, k in ((.7, .45), (2.8, .62), (4.5, .30)):
        q = p + [np.cos(a) * r * .97, np.sin(a) * r * .97, 0]
        b.sweep("wax", q + np.outer(np.linspace(l * .97, l * k, 6), Z), r * .30, r * .26, [np.cos(a), np.sin(a), 0], tile=.5, chamfer=.002, wob=0, color=(*tone, 1), taper=np.array([.6, .7, .75, .85, 1.05, 1.2]), group=group)
    b.beam("iron", p + Z * (l - r * .3), p + Z * (l + .012), .0030, .0030, [1, 0, 0], tile=.3, chamfer=.0005, wob=0, group=group)
    return p + Z * (l + .012)


def waxes(b):
    goods.turned(b, "glaze", goods.spline([(.0, .006), (.07, .006), (.098, .013), (.112, .026), (.108, .027), (.092, .017), (.05, .012), (.0, .012)], 26), "waxes", lambda z, a, r: np.stack(np.broadcast_arrays(.40 + .06 * np.sin(a * 3), .25, .15), -1), n=36)
    for p, r, l, tone in (((-.038, .022, .011), .033, .150, HONEY), ((.040, .030, .011), .027, .098, HONEY), ((.006, -.044, .011), .030, .062, TALLOW)):
        print("waxes", stub(b, "waxes", p, r, l, tone).round(4))


def lantern(b):
    g, wood, s, h = "lantern", (.62, .47, .33, 1), .070, .235
    for z, w, t in ((.010, .176, .020), (h + .012, .176, .018)):
        b.beam("timber", [-w / 2, 0, z], [w / 2, 0, z], w, t, Z, tile=.5, chamfer=.004, wob=.0006, seed=int(z * 1000), color=wood, group=g)
    for x in (-s, s):
        for y in (-s, s):
            b.beam("timber", [x, y, .018], [x, y, h + .006], .016, .016, [1, 0, 0], tile=.4, chamfer=.003, wob=.0006, seed=int(200 + x * 100 + y * 1000), color=wood, group=g)
    for z in (.085, .165):                        # 앞을 뺀 세 면의 가는 살
        for a, e in (([-s, s], [s, s]), ([-s, -s], [-s, s]), ([s, -s], [s, s])):
            b.beam("iron", [*a, z], [*e, z], .004, .004, Z, tile=.3, chamfer=.001, wob=0, group=g)
    lathe(b, "iron", [0, 0, h + .020], [(.066, 0), (.060, .010), (.030, .044), (.018, .052), (.018, .066), (.001, .070)], n=24, tile=.4, color=(1, 1, 1, 1), group=g)
    a = np.linspace(0, 2 * np.pi, 17)
    ring = np.stack([np.cos(a) * .036, 0 * a, np.sin(a) * .036 + h + .122], -1)
    goods.tube(b, "iron", ring, .0032, (1, 1, 1, 1), g, 8)
    lathe(b, "iron", [0, 0, .020], [(.045, 0), (.047, .008), (.030, .009), (.028, .018), (.001, .018)], n=20, tile=.4, color=(1, 1, 1, 1), group=g)
    print("lantern", stub(b, g, [0, 0, .030], .022, .100, TALLOW).round(4))


if __name__ == "__main__":
    b = Builder()
    waxes(b)
    lantern(b)
    goods.station.export(b, "candles", {"waxes", "lantern"})
