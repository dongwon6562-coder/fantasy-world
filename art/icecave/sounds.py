"""얼음 동굴의 소리: 얼음의 울음, 고드름, 서리귀와 서리지네. 모두 계산으로 만들어 출처가 없다.

gv python sounds.py   -> game/icecave/sounds, game/beasts/sounds
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../ruin"))
import tones
from tones import SR, band, grind, hall, knock, noise, put, save, shape, sweep, throat

rng = tones.rng = np.random.default_rng(143)
T = lambda sec: np.arange(int(sec * SR)) / SR
ICE, BEAST = "icecave/sounds/", "beasts/sounds/"


def cave(x, sec=2.4, wet=.45):
    """얼음 방의 울림: 돌방보다 밝고 길다"""
    return hall(x, sec, wet, 5200)


def chime(sec, low, fall=7.):
    """얼음 조각이 울리는 맑은 소리"""
    t = T(sec); x = np.zeros(len(t))
    for r in (1, 2.32, 4.17, 6.1, 8.7):
        x += np.sin(2 * np.pi * low * r * rng.uniform(.97, 1.03) * t + rng.uniform(0, 6)) * np.exp(-t * fall * r ** .7) / r ** .8
    return x * np.clip(t / .0006, 0, 1)


def zing(sec, high, low):
    """두꺼운 얼음을 타고 달리는 금: 높은 소리가 먼저 닿고 낮은 소리가 늦게 온다"""
    t = T(sec); f = low + (high - low) * np.exp(-t * 16)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 6) * np.clip(t / .001, 0, 1)


def shards(sec, many, low=900, high=4200, late=.6):
    x = np.zeros(int(sec * SR))
    for _ in range(many):
        put(x, chime(.35, rng.uniform(low, high), 13), rng.beta(1, 2.6) * sec * late, rng.uniform(.12, .8))
    return x


def clicks(sec, times, low, bright=5200):
    x = np.zeros(int(sec * SR))
    for at in times:
        put(x, knock(.09, low * rng.uniform(.85, 1.2), 700, bright, .004), at, rng.uniform(.5, 1))
    return x


def rasp(sec, *pitch):
    """목이 찢어지는 소리: 떨리는 높은 울음에 거친 숨이 섞인다"""
    n = int(sec * SR); wob = np.interp(np.arange(n) / SR, np.arange(int(sec * 70) + 2) / 70, rng.uniform(.93, 1.07, int(sec * 70) + 2))
    ph = 2 * np.pi * np.cumsum(shape(sec, *pitch) * wob) / SR
    x = sum(np.sin(ph * k + k) / k ** .55 for k in range(1, 9))
    x = np.tanh(x * 1.4) * (.55 + .45 * np.sign(np.sin(ph * .5)))
    return band(x, 350, 6500) + noise(sec, 1500, 7500) * .45


# ── 동굴 ──────────────────────────────────────────────────────────────────────────────
sec = 24.; n = int(sec * SR); t = np.arange(n) / SR
x = noise(sec, 70, 260) * .30 * (1 + .5 * np.sin(2 * np.pi * t / 12)) + noise(sec, 380, 900) * .045 * (1 + .8 * np.sin(2 * np.pi * t / 8 + 1))
for at, a, b in ((3.1, 1500, 170), (9.4, 900, 120), (15.8, 2200, 260), (20.2, 1200, 90)): put(x, hall(zing(1.3, a, b), 2.2, .9, 3500), at, .32)
for at in (1.2, 5.7, 7.9, 12.3, 13.1, 17.6, 22.0): put(x, hall(sweep(.10, (0, rng.uniform(900, 1500)), (.10, rng.uniform(1700, 2500))) * shape(.10, (0, 0), (.004, 1), (.10, 0)), 1.6, .8, 5000), at, .16)
fade = int(.8 * SR); x[:fade] = x[:fade] * np.linspace(0, 1, fade) + x[-fade:] * np.linspace(1, 0, fade); save(ICE + "air", x[:-fade], .5, 3, True)
x = zing(1.0, 2600, 240) + zing(1.0, 1500, 130) * .8 + clicks(1.0, (0, .05, .09, .22), 300); save(ICE + "crack_1", cave(x), .8)
x = np.zeros(int(1.5 * SR)); [put(x, zing(.8, rng.uniform(900, 2400), rng.uniform(70, 160)), at, 1) for at in (0, .16, .27, .52)]; save(ICE + "crack_2", cave(x + noise(1.5, 40, 130) * shape(1.5, (0, .8), (1.4, 0)) * .8), .9)
x = clicks(.8, (0, .06, .15, .19, .33), 900, 7500) + shards(.8, 6, 1800, 5200) * .5; save(ICE + "icicle_loose", cave(x, 1.6, .3), .6)
x = knock(1.4, 95, 500, 6500, .010) * 1.2 + shards(1.4, 34) + noise(1.4, 2500, 9000) * np.exp(-T(1.4) / .06) * .9; save(ICE + "icicle_smash", cave(x), .95)
x = knock(2.6, 38, 90, 2600, .06) * 2.2 + shards(2.6, 60, 500, 3200) * .8 + noise(2.6, 40, 170) * shape(2.6, (0, 1.6), (.4, .9), (2.4, 0)) + noise(2.6, 1500, 8000) * np.exp(-T(2.6) / .12) * 1.1; put(x, zing(1.2, 1500, 70), .02, 1.4); save(ICE + "burst", cave(x, 2.6, .4), .98)
x = knock(1.6, 44, 120, 3000, .03) * 2 + shards(1.6, 22, 700, 3800) * .5; save(ICE + "slam", cave(x, 2.0, .35), .97)
x = noise(3.4, 2200, 9000) * shape(3.4, (0, 0), (.3, .6), (2.6, .5), (3.4, 0)) * .5 + noise(3.4, 300, 900) * shape(3.4, (0, 0), (.5, .4), (3.2, 0)) * .5
for at in np.sort(rng.uniform(.3, 3.0, 26)): put(x, sweep(.07, (0, rng.uniform(500, 1100)), (.07, rng.uniform(1200, 2300))) * shape(.07, (0, 0), (.005, 1), (.07, 0)), at, rng.uniform(.2, .8))
save(ICE + "melt", cave(x, 1.4, .25), .7)
x = np.zeros(int(4. * SR)); t4 = T(4.); x = noise(4., 60, 240) * (.7 + .3 * np.sin(2 * np.pi * t4 / 4)) + noise(4., 180, 520) * .18; put(x, zing(1., 700, 60), 1.0, .8); put(x, zing(1., 500, 50), 2.6, .8)
k = int(.3 * SR); x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k); save(ICE + "beneath", x[:-k], .7, 3, True)

# ── 서리귀 ────────────────────────────────────────────────────────────────────────────
for i in (1, 2, 3):
    many = (5, 7, 4)[i - 1]; x = clicks(.8, np.cumsum(rng.uniform(.045, .11, many)), 520 + 90 * i) + throat(.8, (0, 95), (.8, 70)) * shape(.8, (0, 0), (.2, .25), (.7, 0)); save(BEAST + f"gaunt_click_{i}", cave(x, 1.6, .4), .6)
x = rasp(1.7, (0, 620), (.25, 1180), (.9, 1320), (1.5, 760), (1.7, 500)) * shape(1.7, (0, 0), (.08, .8), (.4, 1), (1.2, .8), (1.7, 0)) + throat(1.7, (0, 130), (.6, 190), (1.7, 90)) * .7 * shape(1.7, (0, 0), (.2, 1), (1.6, 0)); save(BEAST + "gaunt_scream", cave(x, 2.8, .5), .95)
x = rasp(.62, (0, 700), (.2, 1050), (.62, 520)) * shape(.62, (0, 0), (.04, 1), (.4, .7), (.62, 0)); save(BEAST + "gaunt_leap", cave(x, 1.6, .3), .85)
for i in (1, 2): x = rasp(.5, (0, 900 + 160 * i), (.5, 430)) * shape(.5, (0, 0), (.02, 1), (.2, .6), (.5, 0)); save(BEAST + f"gaunt_hurt_{i}", cave(x, 1.4, .3), .8)
x = rasp(1.9, (0, 1000), (.5, 640), (1.9, 170)) * shape(1.9, (0, 0), (.03, 1), (.8, .5), (1.8, 0)) + clicks(1.9, (.9, 1.05, 1.24, 1.5), 420); save(BEAST + "gaunt_die", cave(x, 2.2, .45), .85)
for i in (1, 2, 3): save(BEAST + f"gaunt_step_{i}", clicks(.16, (0, .018 * i), 640 + 80 * i, 7000) + noise(.16, 900, 4000) * np.exp(-T(.16) / .02) * .4, .4)

# ── 서리지네 ──────────────────────────────────────────────────────────────────────────
sec = 2.4; x = np.zeros(int(sec * SR))
for at in np.arange(0, sec - .1, .021): put(x, knock(.05, rng.uniform(420, 900), 900, 7000, .003), at + rng.uniform(0, .015), rng.uniform(.2, 1))
x += grind(sec, 70) * .30; k = int(.12 * SR); x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k); save(BEAST + "creeper_run", x[:-k], .7, 4, True)
x = clicks(.75, (0, .07, .14, .21, .27, .33, .38, .43, .47), 330, 4200) * shape(.75, (0, .5), (.5, 1), (.75, 1)); save(BEAST + "creeper_click", cave(x, 1.6, .35), .85)
x = noise(1.5, 1800, 8500) * shape(1.5, (0, 0), (.25, 1), (1.0, .8), (1.5, 0)) + throat(1.5, (0, 60), (.7, 85), (1.5, 46)) * .8 * shape(1.5, (0, 0), (.3, 1), (1.4, 0)); save(BEAST + "creeper_hiss", cave(x, 2.0, .35), .85)
x = rasp(2.2, (0, 210), (.3, 420), (1.2, 520), (2.2, 160)) * shape(2.2, (0, 0), (.12, 1), (1.5, .8), (2.2, 0)) + throat(2.2, (0, 48), (.8, 72), (2.2, 36)) * 1.3 * shape(2.2, (0, 0), (.2, 1), (2.0, 0)) + clicks(2.2, np.arange(.1, 1.8, .045), 260, 3600) * .5; save(BEAST + "creeper_shriek", cave(x, 3.0, .5), .98)
for i in (1, 2): x = rasp(.8, (0, 380 + 70 * i), (.8, 170)) * shape(.8, (0, 0), (.03, 1), (.3, .6), (.8, 0)) + knock(.8, 130, 400, 4500, .012) * .9; save(BEAST + f"creeper_hurt_{i}", cave(x, 1.8, .35), .9)
x = rasp(3.4, (0, 460), (1.0, 300), (3.4, 60)) * shape(3.4, (0, 0), (.05, 1), (1.6, .6), (3.2, 0)) + clicks(3.4, np.sort(rng.beta(1.5, 2, 60) * 3.0), 300, 4200) * .7; put(x, knock(1.4, 40, 100, 2400, .05), 1.9, 3.); save(BEAST + "creeper_die", cave(x, 3.0, .5), .97)
x = noise(2.0, 500, 7000) * shape(2.0, (0, 0), (.15, .7), (.5, 1), (1.5, .9), (2.0, 0)) + noise(2.0, 90, 300) * shape(2.0, (0, 0), (.3, .7), (1.8, 0)) + shards(2.0, 16, 2200, 6000, .9) * .35; save(BEAST + "creeper_breath", cave(x, 1.8, .3), .9)
