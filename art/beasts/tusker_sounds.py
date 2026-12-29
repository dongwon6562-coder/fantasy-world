"""이끼엄니의 소리를 만든다. 목청은 산의 비룡과 같은 떨리는 관이고, 더 낮고 콧소리가 섞인다. 발과 몸이 땅을 치는 소리는 낮은 쿵과 흙의 잡음이다.

/root/gv/bin/python art/beasts/tusker_sounds.py   -> game/beasts/sounds/tusker_*.ogg
"""
import os
import re

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
source = open(f"{HERE}/../mountain/sounds.py").read()
os.environ.setdefault("PYTHONDONTWRITEBYTECODE", "1")
tools = {"__file__": os.path.abspath(f"{HERE}/../mountain/sounds.py"), "__name__": "tools"}
exec(source[:source.index("def looped")] + source[source.index("def throat"):source.index("DEEP =")], tools)      # 도구만 빌려 쓴다
T, hiss, low, band, room, throat, shape, save, drift, SR = (tools[n] for n in ("T", "hiss", "low", "band", "room", "throat", "shape", "save", "drift", "SR"))
rng = tools["rng"] = np.random.default_rng(48)

NOSE = [(60, 150, 1.4), (210, 430, 1.1), (700, 1150, .75), (1900, 2700, .30)]
OPEN = [(70, 180, 1.2), (320, 760, 1.2), (950, 1750, .9), (2400, 3900, .40)]
SQUEAL = [(500, 1100, .8), (1300, 2400, 1.), (2800, 4600, .55)]


def thud(sec, f, fall):
    t = T(sec)
    return np.sin(2 * np.pi * f * t * (1 + .6 * np.exp(-t * 26))) * np.exp(-t * fall)


def soil(sec, fall, lo=110, hi=1500):
    return hiss(sec, lo, hi) * np.exp(-T(sec) * fall)


def lay(*parts):
    out = np.zeros(max(int(at * SR) + len(x) for x, at, _ in parts))
    for x, at, much in parts:
        i = int(at * SR)
        out[i:i + len(x)] += x * much
    return out


def out(name, x, peak=.9):
    save(f"beasts/sounds/tusker_{name}", x, peak)


out("roar", room(lay((shape(throat(2.7, ([0, .12, .45, 1], [58, 98, 84, 44]), 1.2, OPEN, .45, 1.), ([0, .07, .55, 1], [0, 1, .85, 0])), 0, 1), (shape(throat(2.3, ([0, .15, .5, 1], [240, 470, 390, 170]), 1.1, SQUEAL, .3), ([0, .12, .5, 1], [0, .8, .55, 0])), .12, .42)), .7, 1.1), .97)
for i in range(2):
    k = 1 + .16 * i      # 짧게 두 번 이어 내는 콧소리
    one = lambda s, p: shape(throat(s, ([0, .3, 1], [p * .85, p, p * .7]), 1.3, NOSE, .5, 1.), ([0, .12, .6, 1], [0, 1, .7, 0]))
    out(f"grunt_{i + 1}", room(lay((one(.34, 52 * k), 0, 1), (one(.48, 46 * k), .40, .85)), .22, .6), .8)
    out(f"hurt_{i + 1}", room(lay((shape(throat(.95, ([0, .12, .5, 1], [330 * k, 620 * k, 520 * k, 210 * k]), 1., SQUEAL, .35), ([0, .05, .5, 1], [0, 1, .7, 0])), 0, .75), (shape(throat(1., ([0, .2, 1], [92 * k, 120 * k, 56 * k]), 1.2, OPEN, .4, 1.), ([0, .05, .5, 1], [0, 1, .6, 0])), 0, .9)), .5), .92)
out("charge", room(lay(*[(shape(throat(.42, ([0, .3, 1], [70, 104, 66]), 1.2, OPEN, .5, 1.), ([0, .10, .55, 1], [0, 1, .7, 0])), .36 * i, 1 - .12 * i) for i in range(4)]), .4, .8), .93)
out("buck", room(lay((shape(throat(1.7, ([0, .2, .6, 1], [260, 520, 430, 240]), 1.2, SQUEAL, .35), ([0, .1, .7, 1], [0, .8, .7, 0])), 0, .6), (shape(throat(1.8, ([0, .2, .7, 1], [70, 112, 90, 52]), 1.3, OPEN, .5, 1.), ([0, .08, .7, 1], [0, 1, .8, 0])), 0, 1)), .4), .92)
out("die", room(lay((shape(throat(3.4, ([0, .08, .4, 1], [100, 118, 66, 30]), 1.2, OPEN, .5, 1.), ([0, .04, .45, .85, 1], [0, 1, .7, .3, 0])), 0, 1), (shape(throat(1.9, ([0, .1, .5, 1], [420, 560, 300, 120]), 1., SQUEAL, .35), ([0, .06, .5, 1], [0, .8, .4, 0])), 0, .5)), .7), .95)
breath = hiss(3.6, 90, 700) * np.interp(T(3.6), [0, .5, 1.3, 1.6, 2.1, 3.0, 3.6], [0, .5, .6, 0, .35, .25, 0])
out("snore", lay((shape(throat(1.5, ([0, .5, 1], [31, 38, 29]), 1.4, NOSE, .5, 1.), ([0, .25, .8, 1], [0, 1, .8, 0])), .05, 1), (breath, 0, .8)), .7)
for i in range(3):
    k = 1 + .07 * i
    out(f"step_{i + 1}", lay((thud(.55, 41 * k, 11), 0, 1.4), (soil(.36, 15), 0, .9), (soil(.16, 32, 500, 3200), .012, .4)), .82)
out("stomp", lay((thud(1.1, 31, 5.5), 0, 1.7), (soil(.8, 7), 0, 1.3), (thud(.6, 58, 12), .03, .8), (soil(1.3, 3.2, 300, 2600), .10, .35)), .98)
out("fall", lay((thud(.9, 36, 7), 0, 1.3), (soil(.7, 8), 0, 1.1), (thud(1.0, 30, 6), .34, 1.5), (soil(1.1, 4.5), .34, 1.2), (hiss(.7, 900, 4200) * np.exp(-T(.7) * 6), .38, .25)), .97)
knock = lay(*[(band(np.r_[rng.standard_normal(300), np.zeros(9000)], 180 + 160 * i, 420 + 300 * i) * np.exp(-T(9300 / SR) * (22 + 9 * i)), 0, 9 - 2 * i) for i in range(4)])
creak = hiss(1.1, 300, 1500) * (np.sin(2 * np.pi * np.cumsum(17 + 26 * drift(1.1, 5)) / SR) > .72) * np.exp(-T(1.1) * 2.4)
out("crash", lay((thud(.8, 44, 8), 0, 1.5), (knock, 0, 1.4), (soil(.4, 14, 200, 3000), 0, .8), (creak, .16, .8), (hiss(1.6, 1800, 7000) * np.interp(T(1.6), [0, .2, .6, 1.6], [0, .5, .35, 0]), .1, .30)), .97)
out("toss", lay((hiss(.6, 70, 420) * np.interp(T(.6), [0, .22, .34, .6], [0, 1, .7, 0]) ** 1.5, 0, 1.6), (hiss(.6, 420, 1500) * np.interp(T(.6), [0, .24, .32, .5, .6], [0, 1, .5, 0, 0]) ** 2, 0, .8)), .85)
out("dirt", lay((hiss(.5, 160, 1700) * np.interp(T(.5), [0, .1, .5], [0, 1, 0]), 0, 1), (thud(.4, 60, 14), .02, .8), *[(soil(.10, 45, 300, 2600), .30 + .06 * i + .03 * rng.random(), .5) for i in range(7)]), .85)
snap = band(np.r_[rng.standard_normal(260), np.zeros(14000)], 700, 5200) * np.exp(-T(14260 / SR) * 30) * 7
out("snap", lay((snap, 0, 1.1), (snap, .035, .7), (knock, 0, .9), (thud(.5, 70, 14), 0, .9), (snap * .4, .42, .6), (snap * .3, .60, .5)), .96)
out("climb", lay(*[(hiss(.26, 250, 2100) * np.interp(T(.26), [0, .1, .26], [0, 1, 0]), .24 * i, .7) for i in range(4)], (thud(.3, 70, 16), .86, 1.1)), .6)
