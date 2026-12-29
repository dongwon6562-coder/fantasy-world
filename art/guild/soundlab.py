"""싸움 소리를 짓는 도구: 잡음, 울림, 쿵, 바람. fight_sounds.py와 impact_sounds.py가 쓴다."""
import os
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = f"{os.path.dirname(os.path.abspath(__file__))}/../../game/guild/sounds"
rng = np.random.default_rng(24)


def T(s):
    return np.arange(int(s * SR)) / SR


def band(x, lo, hi):
    return sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x)


def noise(s, lo, hi):
    x = band(rng.standard_normal(int(s * SR)), lo, hi)
    return x / x.std() * .3


def ring(s, notes, fall):
    t = T(s)
    return sum(a * np.sin(2 * np.pi * f * t + p) * np.exp(-t * fall * (f / notes[0][0]) ** .7) for (f, a), p in zip(notes, rng.uniform(0, 6, len(notes))))


def thump(s, f, fall, bend=.8):
    t = T(s)
    return np.sin(2 * np.pi * f * t * (1 + bend * np.exp(-t * 30))) * np.exp(-t * fall)


def swoosh(s, top, at=.5, wide=.2, low=250):
    """허공을 가르는 소리. at에서 가장 높고 크다."""
    t = T(s)
    p = t / s
    mid = low + (top - low) * np.exp(-((p - at) / wide) ** 2)
    x, y = rng.standard_normal(len(t)), np.zeros(len(t))
    for a, b in ((120, 350), (350, 900), (900, 2000), (2000, 4500)):
        y += band(x, a, b) * np.exp(-((np.sqrt(a * b) - mid) / (mid * .7)) ** 2)
    return y / np.abs(y).max() * np.exp(-((p - at) / wide) ** 2)


def mix(*parts):
    n = max(int(at * SR) + len(x) for x, at, _ in parts)
    out = np.zeros(n)
    for x, at, much in parts:
        i = int(at * SR)
        out[i:i + len(x)] += x * much
    return out


def save(name, x, peak):
    x = np.r_[x, np.zeros(400)]
    x[-1200:] *= np.linspace(1, 0, 1200)
    x[:120] *= np.linspace(0, 1, 120)
    x = x / np.abs(x).max() * peak
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], input=x.astype(np.float32).tobytes(), check=True)
