"""눈 밟는 소리 여섯 개를 만든다: gv python snow_steps.py
뽀드득 소리는 눈 알갱이 수백 개가 눌려 부서지는 짧은 소리의 모임이다. 뒤꿈치가 먼저, 앞꿈치가 나중에 눌린다. 녹음을 쓰지 않는다.
"""
import os
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt

R = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/weather/sounds")


def band(x, low, high, order=2):
    return sosfilt(butter(order, [low, high], "band", fs=R, output="sos"), x)


def press(rng, n, start, length, grains, pitch):
    """발 한쪽이 눈을 누르는 소리. 눌릴수록 알갱이가 촘촘히 부서지고 높아진다"""
    x = np.zeros(n)
    for t in start + length * rng.beta(1.6, 2.2, grains):
        i, f = int(t * R), pitch * rng.uniform(.6, 1.9) * (1 + .5 * (t - start) / length)
        m = int(R * rng.uniform(.0015, .007))
        if i + m >= n:
            continue
        env = np.exp(-np.arange(m) / m * 5) * np.minimum(np.arange(m) / 12, 1)
        x[i:i + m] += rng.lognormal(-1.2, .8) * env * (np.sin(2 * np.pi * f * np.arange(m) / R + rng.uniform(0, 6)) * .5 + rng.normal(0, .7, m))
    return x


def step(seed):
    rng = np.random.default_rng(seed)
    n = int(R * .52)
    t = np.arange(n) / R
    heel, toe = .02, .02 + rng.uniform(.13, .17)
    grain = press(rng, n, heel, .15, 420, 1500) + .8 * press(rng, n, toe, .19, 520, 1900)
    swell = np.exp(-((t - heel - .07) / .055) ** 2) + .75 * np.exp(-((t - toe - .08) / .07) ** 2)
    rub = band(rng.normal(0, 1, n), 700, 4200) * swell * (.6 + .4 * band(rng.normal(0, 1, n), 25, 90) * 8).clip(0, 1.6)
    thud = band(rng.normal(0, 1, n), 60, 190) * np.exp(-((t - heel - .03) / .035) ** 2) * 2.2
    x = band(grain, 350, 7500) * 1.0 + rub * .22 + thud * .35
    x *= np.minimum(t / .008, 1) * np.minimum((t[-1] - t) / .06, 1)
    return x / np.sqrt((x ** 2).mean()) * .055


for i in range(6):
    x = step(410 + i)
    x = np.tanh(x * 1.2) / 1.2
    pcm = (x * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/step_snow_{i + 1}.ogg"], input=pcm, check=True)
    print(i + 1, "peak", abs(x).max().round(2))
