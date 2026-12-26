"""싸움의 손맛을 살리는 소리를 만든다: 비키는 발, 힘껏 베기, 힘 모으기, 깊이 베임, 방패로 밀치기, 스쳐 지나간 순간, 나가떨어짐.

python art/guild/fight_sounds.py   -> game/guild/sounds   (numpy, scipy, ffmpeg)
"""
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


for i in range(2):       # 비키기: 옷자락과 흙을 차는 발
    k = 1 + .1 * i
    save(f"step_{i + 1}", mix((swoosh(.38, 900 * k, .4, .22, 160), 0, .8), (noise(.12, 300, 2600) * np.exp(-T(.12) * 30), .0, .9), (noise(.16, 200, 1800) * np.exp(-T(.16) * 26), .26, 1.1), (thump(.16, 70 * k, 26), .26, .8)), .6)
save("swing_heavy", mix((swoosh(.46, 1500, .55, .17), 0, 1), (thump(.3, 60, 12, .2) * np.sin(np.pi * T(.3) / .3), .1, .35)), .8)
save("cut_heavy", mix((thump(.5, 58, 13), 0, 1.3), (noise(.26, 180, 1300) * np.exp(-T(.26) * 22), 0, 1.7), (noise(.16, 1800, 6000) * np.exp(-T(.16) * 34), .006, .9), (noise(.05, 900, 3500) * np.exp(-T(.05) * 80), .035, 1.4)), .95)
t = T(.8)                # 힘을 모으는 숨과 떨리는 쇠
save("charge", mix((noise(.8, 300, 1500) * (t / .8) ** 2, 0, .8), (np.sin(2 * np.pi * (170 + 60 * t) * t) * (t / .8) ** 2 * (1 + .3 * np.sin(2 * np.pi * 21 * t)), 0, .16)), .35)
save("ready", ring(.7, [(1760, .5), (2640, .4), (4180, .2)], 8), .4)
save("bash", mix((thump(.35, 84, 16), 0, 1.3), (ring(.35, [(150, 1), (248, .7), (402, .4)], 18), 0, .9), (noise(.09, 600, 4200) * np.exp(-T(.09) * 50), 0, 1.6)), .92)
t = T(.9)                # 스쳐 지나간 순간: 귓가를 지나는 바람이 길게 늘어진다
save("graze", mix((swoosh(.32, 2400, .35, .16), 0, .9), (noise(.9, 90, 420) * np.sin(np.pi * t / .9) ** 2, .05, .8), (thump(.5, 48, 7, .1), .16, .5)), .75)
save("topple", mix((thump(.4, 62, 14), 0, 1.2), (noise(.3, 150, 1400) * np.exp(-T(.3) * 15), 0, 1.4), (thump(.25, 80, 20), .17, .6), (noise(.2, 300, 2400) * np.exp(-T(.2) * 20), .17, .7)), .85)
