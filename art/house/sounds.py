"""도끼질, 나무 쓰러지는 소리, 망치질, 돌 내려놓는 소리.  gv python sounds.py   -> game/house/sounds"""
import os
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/house/sounds")
rng = np.random.default_rng(31)


def band(x, lo, hi):
    return sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x)


def save(name, x, peak=.8):
    n = min(400, len(x))
    x[-n:] *= np.linspace(1, 0, n)
    x = x / np.abs(x).max() * peak
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], stdin=subprocess.PIPE)
    p.communicate(x.astype(np.float32).tobytes())
    print(name, round(len(x) / SR, 2))


def ring(t, tones, decay):
    return sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t / (decay * d)) for f, a, d in tones)


def hit(length, body, tones, decay, lo, hi, snap=.004):
    t = np.arange(int(length * SR)) / SR
    x = band(rng.normal(0, 1, len(t)), lo, hi) * np.exp(-t / snap) * 1.4
    return x + ring(t, tones, decay) * np.minimum(t / .0008, 1) + band(rng.normal(0, 1, len(t)), 60, 240) * np.exp(-t / .05) * body


def echo(x, length=.5, level=.12):
    """숲에서 되돌아오는 울림"""
    n = int(length * SR)
    tail = band(rng.normal(0, 1, n), 200, 2200) * np.exp(-np.arange(n) / SR / .13) * np.minimum(np.arange(n) / SR / .03, 1)
    y = np.zeros(len(x) + n)
    y[:len(x)] = x
    size = len(x) + n - 1
    wet = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(tail, size), size)
    y[:size] += wet / np.abs(wet).max() * np.abs(x).max() * level
    return y


def cracks(length, count, power=1.0):
    x = np.zeros(int(length * SR))
    for at in np.sort(rng.beta(1.6, 1.4, count)) * length * .92:
        h = hit(.12, .2, [(rng.uniform(500, 1500), .5, 1), (rng.uniform(1500, 3200), .3, .6)], .010, 900, 7000, .002) * rng.uniform(.15, 1) ** 1.5
        i = int(at * SR)
        x[i:i + len(h)] += h[:len(x) - i]
    return x * power


def main():
    os.makedirs(OUT, exist_ok=True)
    for i in range(1, 5):
        f = rng.uniform(.9, 1.1)
        save(f"axe_{i}", echo(hit(.32, 1.0, [(170 * f, 1.0, 1.2), (395 * f, .7, 1), (830 * f, .45, .6), (1900 * f, .2, .3)], .045, 700, 6500)))
    for i in range(1, 4):
        f = rng.uniform(.92, 1.08)
        save(f"hammer_{i}", echo(hit(.25, .5, [(310 * f, .8, 1), (740 * f, .8, .8), (1650 * f, .5, .5), (3100 * f, .25, .3)], .030, 1200, 8000, .003), .35, .08), .7)
    for i in range(1, 4):
        f = rng.uniform(.9, 1.1)
        x = hit(.5, 1.1, [(520 * f, .5, .6), (1260 * f, .5, .5), (2400 * f, .35, .4)], .018, 800, 7000)
        k = int(.09 * SR)
        x[k:] += .4 * hit(.5, .8, [(610 * f, .5, .5), (1500 * f, .4, .4)], .015, 900, 7000)[:len(x) - k]
        save(f"stone_{i}", x, .75)
    n = int(3.9 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    c = cracks(1.7, 34, .8)
    x[:len(c)] += c
    groan = np.sin(2 * np.pi * np.cumsum(95 + 40 * np.sin(t * 3.1) + 60 * t) / SR) * band(rng.normal(0, 1, n), 5, 60) * np.exp(-((t - .9) / .5) ** 2) * 8
    leaves = band(rng.normal(0, 1, n), 900, 7000) * np.where(t < 2.15, (t / 2.15) ** 3, np.exp(-(t - 2.15) / .35)) * .8
    x += groan * .25 + leaves
    k = int(2.15 * SR)
    thud = band(rng.normal(0, 1, n - k), 35, 170) * np.exp(-(t[:n - k]) / .20) * 7 + np.sin(2 * np.pi * 48 * t[:n - k]) * np.exp(-t[:n - k] / .16) * 1.6
    x[k:] += thud + .9 * cracks((n - k) / SR + .01, 24)[:n - k] * np.exp(-t[:n - k] / .4)
    save("fall", x, .9)


main()
