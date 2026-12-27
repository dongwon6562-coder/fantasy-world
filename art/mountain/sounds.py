"""산바람과 비룡의 소리를 만든다. 바람은 잡음을 거른 것이고, 비룡의 목청은 떨리는 관에 잡음과 울림을 얹은 것이다.

/root/gv/bin/python art/mountain/sounds.py   -> game/mountain/sounds, game/beasts/sounds
"""
import os
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game")
rng = np.random.default_rng(30)
T = lambda s: np.arange(int(s * SR)) / SR


def band(x, lo, hi):
    return sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x)


def low(x, hi):
    return sosfilt(butter(2, hi, "low", fs=SR, output="sos"), x)


def hiss(sec, lo, hi):
    x = band(rng.standard_normal(int(sec * SR) + SR), lo, hi)[SR:]
    return x / x.std() * .3


def drift(sec, rate, lo=0., hi=1.):
    """느리게 오르내리는 값"""
    k = rng.random(int(sec * rate) + 4)
    t = T(sec) * rate
    i = t.astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    return lo + (hi - lo) * (k[i] * (1 - f) + k[i + 1] * f)


def save(path, x, peak=.85, loop=False):
    if not loop:
        x[:200] *= np.linspace(0, 1, 200)
        n = min(3000, len(x) // 4)
        x[-n:] *= np.linspace(1, 0, n)
    x = x / np.abs(x).max() * peak
    os.makedirs(os.path.dirname(f"{GAME}/{path}"), exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", f"{GAME}/{path}.ogg"], input=x.astype(np.float32).tobytes(), check=True)


def howl(sec, base, much):
    """바위틈에서 휘파람처럼 우는 바람: 천천히 흔들리는 좁은 울림"""
    t = T(sec)
    f = base * (1 + much)
    phase = np.cumsum(f) / SR * 2 * np.pi
    n = low(rng.standard_normal(len(t)), 26)
    m = low(rng.standard_normal(len(t)), 26)
    return (n * np.cos(phase) + m * np.sin(phase)) / n.std() * .3


def room(x, wet, size=1.):
    """골짜기에 부딪혀 돌아오는 소리"""
    o = np.r_[x, np.zeros(int(1.5 * size * SR))]
    for d, a in ((.043, .55), (.081, .45), (.137, .4), (.223, .33), (.37, .26), (.61, .18), (.97, .10)):
        i = int(d * size * SR)
        o[i:i + len(x)] += low(x, 2600) * a * wet
    return o


def looped(x, over):
    n = int(over * SR)
    k = np.linspace(0, np.pi / 2, n)
    x[:n] = x[:n] * np.sin(k) + x[-n:] * np.cos(k)
    return x[:-n]


sec = 24.
a = drift(sec, .45, .35, 1.)
wind = hiss(sec, 60, 420) * a * 1.4 + hiss(sec, 400, 1500) * a ** 2 * .45 + hiss(sec, 1500, 5200) * a ** 3 * .10 + howl(sec, 340, drift(sec, .5, -.12, .18)) * drift(sec, .6) ** 2 * .22
save("mountain/sounds/air", looped(wind, 3.), .6, True)

sec = 6.4
t = T(sec)
swell = np.interp(t, [0, 1.3, 2.0, 2.5, 4.4, 5.4, 6.4], [0, .22, .75, 1, .85, .3, 0]) * drift(sec, 5, .72, 1.)
gust = hiss(sec, 45, 300) * swell * 1.7 + hiss(sec, 300, 1600) * swell ** 1.5 * .95 + hiss(sec, 1600, 7000) * swell ** 2.4 * .34 + howl(sec, 520, .30 * swell - .15) * swell ** 2 * .42
save("mountain/sounds/gust", gust, .92)


def throat(sec, pitch, rough, formants, breath=.3, fold=0.):
    """떨리는 목: 톱니 떨림을 거칠게 흔들고 목구멍의 울림을 통과시킨다"""
    t = T(sec)
    p = np.interp(t / sec, *pitch)
    p = p * (1 + rough * .09 * low(rng.standard_normal(len(t)), 45) / .045 * .5 + .015 * np.sin(2 * np.pi * 7 * t))
    ph = np.cumsum(p) / SR
    saw = 2 * (ph % 1) - 1
    sub = np.sign(np.sin(np.pi * ph)) * .6
    x = saw + sub * fold + hiss(sec, 300, 6000) * breath * 2.4
    x *= 1 - rough * .55 * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(29 + 9 * drift(sec, 6, -1, 1)) / SR))
    out = np.zeros(len(t))
    for lo, hi, g in formants:
        out += band(x, lo, hi) * g
    return np.tanh(out * 2.6)


def shape(x, points):
    return x * np.interp(np.arange(len(x)) / len(x), *points)


DEEP = [(70, 190, 1.2), (260, 620, 1.), (900, 1700, .8), (2300, 3900, .45)]
HIGH = [(380, 900, .7), (1100, 2100, 1.1), (2600, 4300, .9), (5000, 8000, .25)]
save("beasts/sounds/wyvern_roar", room(shape(throat(2.6, ([0, .15, .5, 1], [120, 205, 178, 82]), 1., DEEP, .5, 1.), ([0, .08, .55, 1], [0, 1, .85, 0])) + .55 * shape(throat(2.6, ([0, .2, .6, 1], [420, 760, 640, 300]), .7, HIGH, .3), ([0, .12, .6, 1], [0, .9, .6, 0])), .8), .95)
save("beasts/sounds/wyvern_shriek", room(shape(throat(1.5, ([0, .18, .7, 1], [620, 1180, 980, 520]), .45, HIGH, .35), ([0, .06, .7, 1], [0, 1, .8, 0])) + .35 * shape(throat(1.5, ([0, .2, 1], [160, 260, 130]), .8, DEEP, .3, 1.), ([0, .1, .6, 1], [0, 1, .5, 0])), .9, 1.4), .9)
for i in range(2):
    k = 1 + .12 * i
    save(f"beasts/sounds/wyvern_growl_{i + 1}", room(shape(throat(1.5, ([0, .4, 1], [58 * k, 74 * k, 50 * k]), 1., DEEP, .35, 1.), ([0, .2, .7, 1], [0, 1, .8, 0])), .25), .7)
    save(f"beasts/sounds/wyvern_hurt_{i + 1}", room(shape(throat(.75, ([0, .15, 1], [520 * k, 900 * k, 300 * k]), .8, HIGH, .4) + .6 * throat(.75, ([0, .2, 1], [150 * k, 230 * k, 90 * k]), 1., DEEP, .4, 1.), ([0, .05, .5, 1], [0, 1, .6, 0])), .5), .9)
save("beasts/sounds/wyvern_die", room(shape(throat(3.2, ([0, .1, .45, 1], [480, 640, 260, 70]), 1., DEEP + HIGH, .5, .8), ([0, .05, .4, .8, 1], [0, 1, .7, .3, 0])), .8), .9)
for i in range(3):            # 날갯짓: 가죽이 공기를 때리는 낮은 소리
    s = .62
    t = T(s)
    w = np.interp(t, [0, .10, .20, .34, s], [0, .5, 1, .35, 0])
    x = hiss(s, 30, 170) * w * 2.2 + hiss(s, 170, 900) * w ** 1.6 * 1.1 + hiss(s, 900, 3800) * w ** 3 * .35
    crack = (t > .18) * np.exp(-np.maximum(t - .18, 0) * 70)
    save(f"beasts/sounds/wyvern_flap_{i + 1}", x + hiss(s, 500, 2600) * crack * .8, .9)
s = 1.7                       # 내리꽂으며 바람을 가르는 소리
t = T(s) / s
save("beasts/sounds/wyvern_dive", hiss(s, 200, 1300) * t ** 2 * 1.2 + hiss(s, 1300, 6500) * t ** 3 * .7 + howl(s, 620, .8 * t - .3) * t ** 2 * .9, .9)
for i in range(2):
    s = .55
    t = T(s)
    save(f"beasts/sounds/wyvern_step_{i + 1}", np.sin(2 * np.pi * (52 + 8 * i) * t * (1 + .5 * np.exp(-t * 30))) * np.exp(-t * 13) * 1.3 + hiss(s, 300, 2600) * np.exp(-t * 22) * .8 + hiss(s, 2000, 7000) * np.exp(-((t - .07) / .03) ** 2) * .35, .8)
s = 1.1
t = T(s)
save("beasts/sounds/wyvern_land", np.sin(2 * np.pi * 40 * t * (1 + .8 * np.exp(-t * 20))) * np.exp(-t * 6) * 1.5 + hiss(s, 80, 900) * np.exp(-t * 9) * 1.4 + hiss(s, 900, 5000) * np.exp(-t * 5) * .35, .95)
s = .5
t = T(s) / s
save("beasts/sounds/wyvern_tail", hiss(s, 150, 900) * np.exp(-((t - .5) / .2) ** 2) * 1.4 + hiss(s, 900, 4000) * np.exp(-((t - .52) / .13) ** 2) * .8, .85)
print("ok")
