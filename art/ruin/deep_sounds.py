"""깊은 지하의 돌문과 쇠창살, 돌창, 빈 갑옷과 돌지기의 소리. 모두 계산으로 만들어 출처가 없다.

gv python deep_sounds.py   -> game/ruin/sounds, game/guild/sounds, game/beasts/sounds
"""
import numpy as np

import tones
from tones import SR, grind, hall, knock, noise, put, save, shape, sweep, throat

rng = tones.rng = np.random.default_rng(707)
T = lambda sec: np.arange(int(sec * SR)) / SR


def iron(sec, low, fall=5., bright=1.):
    """쇠판이 울리는 소리. 배음이 고르지 않아 종보다 탁하다"""
    t = T(sec); x = np.zeros(len(t))
    for i, r in enumerate((1, 1.52, 2.31, 2.94, 4.07, 5.43, 6.80, 8.9)):
        x += np.sin(2 * np.pi * low * r * rng.uniform(.98, 1.02) * t + rng.uniform(0, 6)) * np.exp(-t * fall * (1 + .45 * i)) * (.9 ** i) * (bright if i > 3 else 1)
    return x * np.clip(t / .001, 0, 1)


def squeal(sec, a, b):
    """녹슨 이음매가 돌아가는 소리"""
    f = shape(sec, (0, a), (sec * .5, b), (sec, a * .8)) * (1 + .02 * np.repeat(rng.standard_normal(int(sec * 60) + 2), SR // 60)[:int(sec * SR)]); ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) + .5 * np.sin(2.01 * ph) + .3 * np.sin(3.03 * ph)) * np.repeat(rng.uniform(.1, 1, int(sec * 45) + 2), SR // 45)[:int(sec * SR)] * shape(sec, (0, 0), (sec * .15, 1), (sec * .8, .7), (sec, 0))


def plates(sec, count, low, high):
    """갑옷 조각들이 서로 부딪히는 소리"""
    x = np.zeros(int(sec * SR))
    for _ in range(count):
        put(x, iron(.35, rng.uniform(low, high), 16), rng.uniform(0, sec * .5), rng.uniform(.25, 1))
    return x


def hollow(sec, *pitch):
    """빈 투구 안에서 울려 나오는 숨"""
    x = throat(sec, *pitch) + noise(sec, 200, 1600) * .5
    n = int(.011 * SR); y = x.copy()
    for k in range(1, 7): y[n * k:] += x[:-n * k] * .62 ** k      # 투구의 울림
    return y


# 문과 함정
slide = grind(3.6, 50) * shape(3.6, (0, 0), (.15, 1), (3.0, .8), (3.4, .3), (3.6, 0)) + sweep(3.6, (0, 46), (3.6, 38)) * shape(3.6, (0, 0), (.3, .7), (3.1, .7), (3.5, 0)); put(slide, knock(.5, 48, 90, 1600, .03), 3.05, 3.)
save("ruin/sounds/slab_slide", hall(slide, 2.2, .45), .92)
rise = np.zeros(int(2.8 * SR))
for i in range(13): put(rise, iron(.3, rng.uniform(280, 420), 14) + knock(.3, 160, 400, 4000, .006) * .5, .1 + i * .185, rng.uniform(.6, 1))
rise += grind(2.8, 40) * .35 * shape(2.8, (0, 0), (.2, 1), (2.5, .8), (2.7, 0)); put(rise, iron(.5, 170, 7), 2.25, 1.8)
save("ruin/sounds/grate_rise", hall(rise, 1.8, .4), .85)
save("ruin/sounds/plate_click", hall(np.r_[knock(.12, 210, 300, 3500, .008), knock(.4, 90, 150, 2200, .014)], 1.2, .3), .8)
x = noise(.9, 700, 6000) * shape(.9, (0, 0), (.03, 1), (.10, .1), (.9, 0)); put(x, knock(.6, 85, 200, 4200, .015), .045, 1.8); put(x, knock(.4, 240, 600, 5000, .006), .07, .8)
save("ruin/sounds/lance", hall(x, 1.6, .4), .95)
x = grind(1.6, 44) * shape(1.6, (0, 0), (.1, .8), (1.3, .6), (1.6, 0)); put(x, knock(.12, 130, 200, 2600, .012), 1.46, 1.2); save("ruin/sounds/lance_back", hall(x, 1.2, .3), .6)

# 빈 갑옷
for i in (1, 2): save(f"beasts/sounds/husk_creak_{i}", hall(squeal(.8, 330 * i ** .4, 520) * .5 + plates(.8, 5, 420, 900), 1.2, .3), .6)
x = hollow(1.9, (0, 60), (.7, 95), (1.9, 48)) * shape(1.9, (0, 0), (.5, .9), (1.2, .7), (1.85, 0)) + squeal(1.9, 240, 460) * .4 + plates(1.9, 9, 300, 800) * .8; save("beasts/sounds/husk_wake", hall(x, 2.0, .5), .9)
for i in (1, 2): save(f"beasts/sounds/husk_hit_{i}", hall(iron(.7, 210 + 50 * i, 7) + knock(.7, 120, 500, 5000, .008) * .7 + plates(.7, 4, 500, 1100) * .4, 1.2, .25), .85)
x = plates(2.2, 26, 180, 900); put(x, iron(1.2, 120, 5), .55, 2.2); put(x, knock(1., 52, 100, 2600, .03), .56, 2.0); x += hollow(2.2, (0, 90), (2.2, 34)) * shape(2.2, (0, .8), (.6, .4), (1.6, 0)); save("beasts/sounds/husk_die", hall(x, 1.8, .4), .95)
for i in (1, 2, 3): save(f"beasts/sounds/husk_step_{i}", hall(knock(.35, rng.uniform(80, 105), 200, 2600, .012) + iron(.35, rng.uniform(320, 460), 18) * .5, .8, .2), .65)

# 돌지기
x = hollow(2.6, (0, 34), (1.2, 42), (2.6, 30)) * shape(2.6, (0, 0), (.9, .8), (1.3, .5), (2.5, 0)); save("beasts/sounds/warden_breath", hall(x, 2.0, .5), .7)
x = hollow(3.2, (0, 38), (.5, 74), (1.6, 66), (3.2, 30)) * shape(3.2, (0, 0), (.3, 1), (1.9, .95), (3.1, 0)) + iron(3.2, 73, 1.2) * .5 + sweep(3.2, (0, 40), (.5, 55), (3.2, 32)) * shape(3.2, (0, 0), (.3, 1), (2.0, .7), (3.1, 0)); x += plates(3.2, 12, 160, 600) * .5; save("beasts/sounds/warden_roar", hall(x, 2.6, .55), .97)
for i, (a, b) in enumerate(((52, 78), (46, 66), (58, 88)), 1): save(f"beasts/sounds/warden_grunt_{i}", hall(hollow(.9, (0, a), (.3, b), (.9, a * .8)) * shape(.9, (0, 0), (.12, 1), (.5, .7), (.88, 0)) + squeal(.9, 180, 260) * .15, 1.6, .4), .88)
for i in (1, 2): save(f"beasts/sounds/warden_hit_{i}", hall(iron(1.0, 118 + 26 * i, 5) + knock(1., 70, 300, 4200, .010) * .9, 1.8, .35), .9)
x = sum(np.sin(2 * np.pi * f * T(1.3)) * np.exp(-T(1.3) * d) * a for f, d, a in ((1318, 3.5, .5), (1975, 4.5, .35), (2637, 6, .25), (3520, 8, .15), (659, 3, .5))) + noise(1.3, 2500, 9000) * np.exp(-T(1.3) * 26) * .7 + iron(1.3, 150, 6) * .5; save("beasts/sounds/warden_core", hall(x * np.clip(T(1.3) / .001, 0, 1), 2.0, .4), .88)
x = np.zeros(int(4.4 * SR)); x += hollow(4.4, (0, 64), (1.2, 44), (4.4, 22)) * shape(4.4, (0, 1), (1.4, .8), (3.0, 0)); x += plates(4.4, 40, 110, 700) * .8; put(x, iron(2.2, 72, 2.5), 1.0, 2.6); put(x, knock(1.6, 34, 60, 2400, .05), 1.0, 3.4); put(x, sum(np.sin(2 * np.pi * f * T(2.6)) * np.exp(-T(2.6) * 1.4) for f in (440, 659, 880)) * shape(2.6, (0, 0), (.5, .4), (2.5, 0)), 1.6, 1.); save("beasts/sounds/warden_die", hall(x, 2.6, .5), .97)
for i in (1, 2, 3): save(f"beasts/sounds/warden_step_{i}", hall(knock(.7, rng.uniform(40, 50), 90, 1500, .026) * 1.3 + iron(.7, rng.uniform(170, 230), 12) * .5 + plates(.7, 3, 400, 900) * .25, 1.4, .3), .85)
x = np.zeros(int(1.9 * SR)); put(x, np.sin(2 * np.pi * 36 * T(1.5) * (1 + .9 * np.exp(-T(1.5) * 18))) * np.exp(-T(1.5) * 4), 0, 1.6); put(x, knock(1.2, 46, 80, 3600, .045), 0, 1.9); put(x, iron(1.7, 196, 3.2), .01, .7)
for _ in range(12): put(x, knock(.3, rng.uniform(150, 500), 500, 5500, .006), .05 + rng.exponential(.25), rng.uniform(.1, .35))
save("guild/sounds/warden_slam", hall(x, 2.2, .45), .97)
