"""유적의 소리를 짜는 도구: 울림, 돌이 부딪히고 갈리는 소리, 목 없는 울음."""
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


def throat(sec, *pitch):
    """목이 떨리는 낮은 울음: 톱니 같은 숨을 돌방처럼 울리는 통에 통과시킨다"""
    f = shape(sec, *pitch) * (1 + .05 * np.repeat(rng.standard_normal(int(sec * 40) + 2), SR // 40)[:int(sec * SR)])
    f = np.convolve(f, np.ones(700) / 700, "same")
    ph = np.cumsum(f) / SR
    raw = (2 * (ph % 1) - 1) + .6 * (2 * ((ph * .5) % 1) - 1) + noise(sec, 80, 2500) * .35
    out = sum(band(raw, c * .78, c * 1.25) * a for c, a in ((95, 1.2), (210, 1.0), (430, .8), (900, .45), (1900, .2)))
    out = np.tanh(out / out.std() * 1.1)
    return out * (.65 + .35 * np.sin(2 * np.pi * np.cumsum(shape(sec, (0, 17), (sec, 25))) / SR))
