"""갈대등의 소리를 만든다. 목청은 비룡과 같은 떨리는 관을 아주 낮고 거칠게 쓰고, 물소리는 거품과 잡음으로 만든다.

/root/gv/bin/python art/beasts/toad_sounds.py   -> game/beasts/sounds/toad_*.ogg
"""
import os

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
source = open(f"{HERE}/../mountain/sounds.py").read()
os.environ.setdefault("PYTHONDONTWRITEBYTECODE", "1")
tools = {"__file__": os.path.abspath(f"{HERE}/../mountain/sounds.py"), "__name__": "tools"}
exec(source[:source.index("def looped")] + source[source.index("def throat"):source.index("DEEP =")], tools)      # 도구만 빌려 쓴다
T, hiss, low, band, room, throat, shape, save, drift, SR = (tools[n] for n in ("T", "hiss", "low", "band", "room", "throat", "shape", "save", "drift", "SR"))
rng = tools["rng"] = np.random.default_rng(54)

BELLY = [(55, 120, 1.5), (170, 340, 1.2), (520, 900, .6), (1500, 2300, .20)]
MAW = [(70, 170, 1.3), (300, 640, 1.2), (900, 1600, .85), (2300, 3700, .35)]
SQUEAL = [(420, 900, .8), (1100, 2000, 1.), (2500, 4200, .5)]


def lay(*parts):
    out = np.zeros(max(int(at * SR) + len(x) for x, at, _ in parts))
    for x, at, much in parts:
        i = int(at * SR)
        out[i:i + len(x)] += x * much
    return out


def out(name, x, peak=.9):
    save(f"beasts/sounds/toad_{name}", x, peak)


def pulses(x, rate, sharp=2.):
    """개구리 울음처럼 잘게 끊어진 떨림"""
    t = T(len(x) / SR)[:len(x)]
    return x * (.12 + .88 * np.clip(.5 + .5 * np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, t[-1]], rate)) / SR), 0, 1) ** sharp)


def thud(sec, f, fall):
    t = T(sec)
    return np.sin(2 * np.pi * f * t * (1 + .6 * np.exp(-t * 26))) * np.exp(-t * fall)


def bubble(f, sec=.09):
    t = T(sec)
    return np.sin(2 * np.pi * f * np.cumsum(1 + 5.0 * t) / SR * 1.0) * np.exp(-t * 34) * np.minimum(t * 300, 1)


def bubbles(sec, many, lo=160, hi=900):
    return lay((np.zeros(int(sec * SR)), 0, 1), *[(bubble(np.exp(rng.uniform(np.log(lo), np.log(hi))), rng.uniform(.05, .12)), rng.random() * (sec - .13), rng.uniform(.25, 1)) for _ in range(many)])


def water(sec, fall, lo=260, hi=5200, rise=.02):
    t = T(sec)
    return hiss(sec, lo, hi) * np.minimum(t / rise, 1) * np.exp(-t * fall)


for i in range(2):                                   # 멀리서 들리는 울음: 낮게 두 번
    k = 1 + .10 * i
    one = lambda s, a, b: pulses(shape(throat(s, ([0, .3, 1], [a * k, b * k, a * k * .85]), 1.3, BELLY, .4, 1.), ([0, .10, .7, 1], [0, 1, .85, 0])), (23, 17))
    out(f"croak_{i + 1}", room(lay((one(.95, 58, 74), 0, 1), (one(1.35, 50, 62), 1.10, .9)), .8, 1.5), .9)
    out(f"grunt_{i + 1}", room(lay((shape(throat(.55, ([0, .3, 1], [62 * k, 84 * k, 50 * k]), 1.4, MAW, .5, 1.), ([0, .1, .6, 1], [0, 1, .7, 0])), 0, 1), (bubbles(.5, 9), .1, .35)), .2, .6), .85)
    out(f"hurt_{i + 1}", room(lay((shape(throat(.9, ([0, .1, .5, 1], [230 * k, 430 * k, 330 * k, 130 * k]), 1.1, SQUEAL, .4), ([0, .05, .5, 1], [0, 1, .6, 0])), 0, .8), (pulses(shape(throat(1., ([0, .2, 1], [96 * k, 118 * k, 58 * k]), 1.3, MAW, .45, 1.), ([0, .05, .5, 1], [0, 1, .6, 0])), (34, 20), 1.2), 0, .9)), .4), .92)
out("rise", room(lay((water(1.7, 2.6, 200, 4200, .10), 0, 1.), (thud(1.2, 34, 4), 0, 1.2), (bubbles(1.5, 46, 120, 800), 0, .9), (shape(throat(1.5, ([0, .3, 1], [48, 88, 60]), 1.4, MAW, .5, 1.), ([0, .35, .8, 1], [0, 1, .8, 0])), .10, 1.2)), .3, .8), .96)
out("leap", lay((hiss(.7, 80, 620) * np.interp(T(.7), [0, .10, .26, .7], [0, 1, .5, 0]), 0, 1.2), (water(.8, 6), 0, .8), (bubbles(.7, 14), .05, .5), (thud(.4, 60, 12), 0, .9)), .85)
out("land", lay((thud(1.1, 33, 5.5), 0, 1.7), (hiss(.7, 90, 1300) * np.exp(-T(.7) * 8), 0, 1.2), (water(1.6, 3.2, 300, 6000), .03, .75), (bubbles(1.3, 24, 140, 700), .15, .6), (thud(.5, 62, 13), .02, .8)), .98)
out("gurgle", room(lay((bubbles(.85, 40, 110, 520) * np.interp(T(.85), [0, .7, .85], [.4, 1, .2]), 0, 1.), (pulses(shape(throat(.85, ([0, 1], [46, 88]), 1.4, MAW, .6, 1.), ([0, .5, .9, 1], [0, .7, 1, 0])), (18, 40)), 0, 1.)), .15, .5), .85)
out("tongue", lay((hiss(.32, 500, 5200) * np.interp(T(.32), [0, .03, .10, .32], [0, 1, .5, 0]), 0, 1.), (bubble(210, .12), 0, 1.4), (thud(.25, 120, 20), 0, .6)), .9)
squelch = lambda s, r: hiss(s, 220, 2400) * (np.sin(2 * np.pi * np.cumsum(r + 24 * drift(s, 9)) / SR) > .1) * np.exp(-T(s) * 7)
out("stick", lay((thud(.3, 95, 16), 0, 1.2), (squelch(.6, 32), 0, .9), (bubbles(.6, 14), .04, .6)), .92)
out("snap", lay((thud(.4, 82, 13), 0, 1.3), (band(np.r_[rng.standard_normal(420), np.zeros(9000)], 500, 3600) * np.exp(-T(9420 / SR) * 34) * 6, 0, 1.), (squelch(.4, 40), .03, .6), (water(.5, 9), .02, .4)), .95)
out("swell", room(lay((shape(throat(1.45, ([0, 1], [38, 96]), 1.2, BELLY, .5, 1.), ([0, .3, .95, 1], [0, .5, 1, 0])), 0, 1.), (hiss(1.45, 160, 900) * np.interp(T(1.45), [0, 1.3, 1.45], [.1, 1, 0]), 0, .6), (squelch(1.4, 14)[::-1], 0, .25)), .15, .5), .82)
out("boom", room(lay((pulses(shape(throat(1.9, ([0, .06, .4, 1], [120, 150, 92, 48]), 1.3, MAW, .5, 1.), ([0, .02, .5, 1], [0, 1, .7, 0])), (44, 20), 1.), 0, 1.), (thud(1.2, 40, 4.5), 0, 1.5), (water(1.3, 4), .05, .4)), .8, 1.3), .98)
out("pop", lay((thud(.6, 70, 9), 0, 1.3), (band(np.r_[rng.standard_normal(700), np.zeros(9000)], 300, 5200) * np.exp(-T(9700 / SR) * 26) * 6, 0, 1.2), (hiss(1.3, 400, 4200) * np.exp(-T(1.3) * 3.2), .03, .55), (squelch(.7, 26), .05, .7)), .97)
out("die", room(lay((pulses(shape(throat(3.2, ([0, .07, .4, 1], [130, 142, 70, 28]), 1.3, MAW, .5, 1.), ([0, .03, .45, .85, 1], [0, 1, .7, .3, 0])), (40, 7), 1.4), 0, 1.), (shape(throat(1.5, ([0, .1, .5, 1], [300, 460, 250, 100]), 1., SQUEAL, .4), ([0, .05, .5, 1], [0, .8, .4, 0])), 0, .55), (bubbles(1.8, 34, 90, 420), 1.6, .6)), .6), .95)
