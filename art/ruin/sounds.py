"""지하의 울림, 바람 마법, 돌이 무너지는 소리, 바위등의 소리를 만든다. 모두 계산으로 만들어 출처가 없다.

gv python sounds.py   -> game/ruin/sounds, game/player, game/beasts/sounds
"""
import os
import subprocess

import numpy as np
from scipy.signal import butter, fftconvolve, sosfiltfilt

SR = 44100
GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game")
rng = np.random.default_rng(52)


def band(x, lo, hi):
    return sosfiltfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x)


def noise(sec, lo, hi):
    x = band(rng.standard_normal(int(sec * SR)), lo, hi)
    return x / x.std()


def shape(sec, *points):
    t = np.arange(int(sec * SR)) / SR
    return np.interp(t, [p[0] for p in points], [p[1] for p in points])


def sweep(sec, *points):
    """때마다 높이가 바뀌는 울림"""
    return np.sin(2 * np.pi * np.cumsum(shape(sec, *points)) / SR)


def hall(x, sec=1.6, wet=.3, dark=2200):
    """돌로 된 방의 울림"""
    n = int(sec * SR)
    t = np.arange(n) / SR
    ir = band(rng.standard_normal(n), 120, dark) * np.exp(-t * 5.5 / sec) * np.clip(t / .012, 0, 1)
    ir /= np.sqrt((ir ** 2).sum())
    x = np.concatenate([x, np.zeros(n)])
    return x + fftconvolve(x, ir)[:len(x)] * wet


def save(path, x, peak=.85, quality=4, loop=False):
    x = np.asarray(x, float).copy()
    if not loop:
        n = min(1200, len(x))
        x[-n:] *= np.linspace(1, 0, n)
    x = x / np.abs(x).max() * peak
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), f"{GAME}/{path}.ogg"],
                   input=x.astype(np.float32).tobytes(), check=True)
    print(path, round(len(x) / SR, 2))


def put(x, y, at, amp=1.0):
    k = int(at * SR)
    n = min(len(y), len(x) - k)
    x[k:k + n] += y[:n] * amp


def knock(sec, low, lo, hi, snap):
    """돌이 돌에 부딪히는 소리: 짧은 딱 소리와 낮은 몸통"""
    t = np.arange(int(sec * SR)) / SR
    x = noise(sec, lo, hi) * np.exp(-t / snap)
    for f in (low, low * 1.62, low * 2.71, low * 4.3):
        x += np.sin(2 * np.pi * f * rng.uniform(.95, 1.05) * t + rng.uniform(0, 6)) * np.exp(-t * f / 14) * 1.4 * (low / f) ** .5
    return x * np.clip(t / .0015, 0, 1)


def grind(sec, rough=60):
    """돌판이 서로 갈리는 소리"""
    grains = np.repeat(rng.uniform(0, 1, int(sec * rough) + 2) ** 2, SR // rough)[:int(sec * SR)]
    grains = np.convolve(grains, np.ones(200) / 200, "same")
    return noise(sec, 90, 900) * grains + noise(sec, 900, 3800) * grains ** 2 * .35


# 지하: 낮은 울림과 이따금 떨어지는 물방울. 끝과 처음이 이어진다
n, over = 24, 3
air = noise(n + over, 45, 170) * .8 + noise(n + over, 180, 620) * .16 * (1 + .6 * np.sin(np.arange(int((n + over) * SR)) / SR * .52))
k = int(over * SR)
fade = np.linspace(0, 1, k)
air = np.concatenate([air[:k] * np.sqrt(fade) + air[-k:] * np.sqrt(1 - fade), air[k:-k]])
drops = np.zeros(len(air))
for at in (2.1, 5.6, 6.3, 10.9, 13.4, 17.0, 17.9):
    t = np.arange(int(.12 * SR)) / SR
    f = rng.uniform(900, 1700)
    put(drops, np.sin(2 * np.pi * (f * t + 2600 * t ** 2)) * np.exp(-t * 42) * np.clip(t / .001, 0, 1), at, rng.uniform(.5, 1))
drops = hall(drops, 2.4, 1.0, 4200)[:len(air)]
save("ruin/sounds/cave", air * .10 + drops * .9, .5, loop=True)

# 바람 마법
gather = noise(.6, 300, 1500) * shape(.6, (0, 0), (.4, .8), (.6, 0)) + noise(.6, 1500, 5200) * shape(.6, (0, 0), (.45, .35), (.6, 0))
save("player/wind_gather", gather, .4)
whoosh = np.zeros(int(1.5 * SR))
for lo, hi, peak, amp in ((90, 420, .10, 1.0), (350, 1300, .14, .8), (1200, 4200, .20, .45), (4000, 9500, .24, .16)):
    whoosh += noise(1.5, lo, hi) * shape(1.5, (0, 0), (peak, amp), (peak + .30, amp * .45), (1.4, 0)) * (1 + .35 * np.sin(np.arange(len(whoosh)) / SR * rng.uniform(30, 60)))
whoosh += sweep(1.5, (0, 70), (.1, 58), (1.5, 38)) * shape(1.5, (0, 0), (.03, 1.6), (.35, .3), (.9, 0))
save("player/wind_gust", whoosh, .85)

# 새긴 돌이 깨어난다: 맑은 배음이 차례로 쌓인다
t = np.arange(int(4.2 * SR)) / SR
wake = np.zeros(len(t))
for i, (f, amp) in enumerate(((110, 1), (164.8, .7), (220, .6), (329.6, .5), (493.9, .3), (739.9, .2), (987.8, .12))):
    wake += amp * np.sin(2 * np.pi * f * t + .5 * np.sin(2 * np.pi * rng.uniform(.2, .5) * t)) * np.clip((t - i * .22) / 1.0, 0, 1) * np.clip((4.0 - t) / 1.6, 0, 1)
wake += noise(4.2, 300, 1800) * shape(4.2, (0, 0), (2.4, .32), (2.9, .5), (4.1, 0))
save("ruin/sounds/carving_wake", hall(wake, 1.8, .35), .7)
save("ruin/sounds/stone_pick", hall(knock(.3, 420, 900, 6000, .006), .8, .2), .5)

fall = np.zeros(int(2.6 * SR))
for i in range(22):
    at = rng.uniform(0, .5) if i < 7 else .3 + rng.exponential(.5)
    if at < 2.1:
        put(fall, knock(.45, rng.uniform(60, 240), 250, 4200, rng.uniform(.006, .02)), at, rng.uniform(.4, 1) * np.exp(-at * .7))
fall += grind(2.6) * shape(2.6, (0, 0), (.08, 1.2), (1.0, .3), (2.4, 0))
save("ruin/sounds/stones_fall", hall(fall, 1.8, .4), .95)

# 바위등
for i in (1, 2, 3):
    x = np.zeros(int(.6 * SR))
    put(x, knock(.5, rng.uniform(48, 62), 120, 1400, .02), 0, 1)
    put(x, knock(.2, 320, 900, 5000, .004), .03, .18)
    save(f"beasts/sounds/rock_step_{i}", hall(x, 1.0, .25), .75)


def throat(sec, *pitch):
    """목이 떨리는 낮은 울음: 톱니 같은 숨을 돌방처럼 울리는 통에 통과시킨다"""
    f = shape(sec, *pitch) * (1 + .05 * np.repeat(rng.standard_normal(int(sec * 40) + 2), SR // 40)[:int(sec * SR)])
    f = np.convolve(f, np.ones(700) / 700, "same")
    ph = np.cumsum(f) / SR
    raw = (2 * (ph % 1) - 1) + .6 * (2 * ((ph * .5) % 1) - 1) + noise(sec, 80, 2500) * .35
    out = sum(band(raw, c * .78, c * 1.25) * a for c, a in ((95, 1.2), (210, 1.0), (430, .8), (900, .45), (1900, .2)))
    out = np.tanh(out / out.std() * 1.1)
    return out * (.65 + .35 * np.sin(2 * np.pi * np.cumsum(shape(sec, (0, 17), (sec, 25))) / SR))


roar = throat(2.0, (0, 58), (.35, 96), (1.1, 84), (2.0, 42)) * shape(2.0, (0, 0), (.16, 1), (1.1, .9), (1.95, 0)) + grind(2.0) * shape(2.0, (0, .3), (.5, .5), (1.9, 0))
save("beasts/sounds/rock_roar", hall(roar, 2.0, .5), .95)
low = throat(1.3, (0, 44), (.5, 52), (1.3, 38)) * shape(1.3, (0, 0), (.2, .8), (.9, .7), (1.28, 0)) + grind(1.3) * .25 * shape(1.3, (0, 0), (.3, 1), (1.28, 0))
save("beasts/sounds/rock_growl", hall(low, 1.3, .35), .75)
hurt = throat(.95, (0, 150), (.12, 175), (.9, 70)) * shape(.95, (0, 0), (.03, 1), (.4, .8), (.93, 0)) + noise(.95, 1800, 6000) * shape(.95, (0, .5), (.3, .15), (.9, 0))
save("beasts/sounds/rock_hurt", hall(hurt, 1.6, .4), .92)
wake = grind(2.0, 34) * shape(2.0, (0, 0), (.25, 1), (.7, .4), (1.1, 1), (1.95, 0))
for at in (.1, .55, .9, 1.25):
    put(wake, knock(.4, rng.uniform(70, 160), 200, 3000, .012), at, .8)
save("beasts/sounds/rock_wake", hall(wake, 1.4, .35), .85)
crash = np.zeros(int(1.8 * SR))
put(crash, knock(1.2, 40, 60, 3200, .05), 0, 2.2)
for _ in range(14):
    put(crash, knock(.4, rng.uniform(90, 400), 400, 5200, .008), .06 + rng.exponential(.32), rng.uniform(.15, .5))
save("beasts/sounds/rock_crash", hall(crash, 2.0, .5), .97)
save("beasts/sounds/rock_hit", knock(.5, 58, 120, 1500, .03) + knock(.5, 130, 300, 2600, .012) * .5, .9)
tip = grind(1.4, 48) * shape(1.4, (0, .4), (.35, 1), (.55, .2), (1.3, 0))
put(tip, knock(.9, 44, 80, 2600, .04), .42, 2.0)
save("beasts/sounds/rock_tip", hall(tip, 1.6, .4), .95)
still = grind(2.6, 26) * np.clip(1 - np.arange(int(2.6 * SR)) / SR / 2.5, 0, 1) ** 1.4 + throat(2.6, (0, 60), (2.6, 24)) * shape(2.6, (0, .5), (1.6, .25), (2.5, 0))
save("beasts/sounds/rock_still", hall(still, 2.2, .5), .85)
