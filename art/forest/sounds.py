"""숲의 소리.  gv python sounds.py /root/oga
forest, stream은 OpenGameArt의 CC0 소리를 끝이 이어지게 자른 것이고(CREDITS.md), 나머지는 잡음을 걸러 만든다."""
import os
import subprocess
import sys

import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/forest/sounds")
rng = np.random.default_rng(12)


def band(x, lo, hi):
    return sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x)


def save(name, x, peak=.8, quality=4, channels=1):
    x = x / np.abs(x).max() * peak
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(channels), "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), f"{OUT}/{name}.ogg"], stdin=subprocess.PIPE)
    p.communicate(x.astype(np.float32).tobytes())
    print(name, round(len(x) / SR, 2))


def read(path, channels=1):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ar", str(SR), "-ac", str(channels), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, channels).astype(float)


def loop(x, start, length, fade):
    a, n, f = int(start * SR), int(length * SR), int(fade * SR)
    y = x[a:a + n + f].copy()
    t = np.linspace(0, 1, f)[:, None]
    y[:f] = y[:f] * np.sqrt(t) + y[n:n + f] * np.sqrt(1 - t)
    return y[:n]


def puff(length, attack, decay):
    t = np.arange(int(length * SR)) / SR
    return t, np.minimum(t / attack, 1) * np.exp(-np.maximum(t - attack, 0) / decay)


def grains(length, count, lo, hi, decay=.004, spread=1.0):
    """바스락거리는 잔 알갱이"""
    x = np.zeros(int(length * SR))
    for at in rng.beta(1.3, 2.2, count) * length * .85 * spread:
        t, e = puff(.03, .0006, decay * rng.uniform(.5, 1.8))
        i = int(at * SR)
        g = band(rng.normal(0, 1, len(t)), lo * rng.uniform(.8, 1.2), hi) * e * rng.uniform(.2, 1) ** 2
        x[i:i + len(g)] += g[:len(x) - i]
    return x


def main(src):
    os.makedirs(OUT, exist_ok=True)
    save("forest", loop(read(src + "/fa/fa.mp3", 2), 0, 41, 3), .5, 3, 2)
    save("stream", loop(read(src + "/sfx2/sfx100v2_loop_water_02.ogg"), 0, 6.0, .8), .5, 4)
    for i in range(1, 5):
        t, e = puff(.34, .010, .045)
        thump = band(rng.normal(0, 1, len(t)), 70, 260) * e * 2.2
        save(f"step_earth_{i}", thump + .55 * grains(.34, 26, 1400, 6500), .55)
    for i in range(1, 4):
        t, e = puff(.5, .004, .02)
        snap = np.roll(band(rng.normal(0, 1, len(t)), 700, 3200) * e, int(.16 * SR))
        save(f"pick_{i}", grains(.5, 60, 1800, 8000) * .8 + snap * 1.5, .6)
    for i in range(1, 3):
        t, e = puff(.9, .012, .16)
        x = band(rng.normal(0, 1, len(t)), 350, 5200) * e
        for _ in range(12):                                         # 뒤따르는 물방울
            at, f = rng.uniform(.08, .6), rng.uniform(600, 1700)
            q = np.arange(int(.07 * SR)) / SR
            k = int(at * SR)
            x[k:k + len(q)] += np.sin(2 * np.pi * (f * q + f * 4 * q * q)) * np.exp(-q / .014) * rng.uniform(.05, .22)
        save(f"splash_{i}", x, .7)
    t = np.arange(int(.6 * SR)) / SR
    swell = np.exp(-((t - .22) / .085) ** 2)
    save("cast", band(rng.normal(0, 1, len(t)), 500, 2600) * swell, .5)
    x = np.zeros(SR)
    for i in range(18):                                             # 손으로 감는 줄
        q, e = puff(.03, .0008, .005)
        k = int((i + rng.uniform(-.08, .08)) / 18 * SR) % (SR - len(q))
        x[k:k + len(q)] += band(rng.normal(0, 1, len(q)), 900, 4200) * e * rng.uniform(.7, 1)
    save("reel", x, .4)
    q, e = puff(.35, .0005, .03)
    save("snap", band(rng.normal(0, 1, len(q)), 1200, 7000) * e + .5 * np.sin(2 * np.pi * 320 * q) * np.exp(-q / .05), .7)


main(sys.argv[1])
