"""옛 전쟁의 들의 소리를 셈으로 만든다: 까마귀, 옛 뿔나팔, 북. gv python war_sound.py -> game/wilds/sounds/*.ogg"""
import os
import subprocess
import tempfile

import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 32000; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/wilds/sounds")
g = np.random.default_rng(66)


def save(name, x, peak=.8):
    x = x / np.abs(x).max() * peak; f = tempfile.mktemp(".wav"); wavfile.write(f, SR, (x * 32767).astype(np.int16)); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f, "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], check=True); os.remove(f); print(name, round(len(x) / SR, 2))


def band(x, lo, hi, n=2): return signal.sosfilt(signal.butter(n, [lo, hi], "band", fs=SR, output="sos"), x)


def room(x, tail=.5, wet=.25):
    n = int(tail * SR); r = g.normal(size=n) * np.exp(-np.arange(n) / SR * 6 / tail); r = signal.sosfilt(signal.butter(2, 3000, fs=SR, output="sos"), r); y = signal.fftconvolve(np.pad(x, (0, n)), r)[:len(x) + n]; return np.pad(x, (0, n)) + wet * y / np.abs(y).max() * np.abs(x).max()


def caw(dur, base):
    n = int(dur * SR); t = np.arange(n) / SR; k = t / dur; f = base * (1 + .10 * np.sin(np.pi * np.minimum(k * 1.6, 1)) - .16 * k) * (1 + .02 * signal.sosfilt(signal.butter(1, 60, fs=SR, output="sos"), g.normal(size=n)) * 6); ph = np.cumsum(f) / SR
    x = signal.sawtooth(2 * np.pi * ph) * (1 + .75 * np.sign(np.sin(np.pi * ph)))          # 두 번에 한 번 세게 떠는 목청
    x = x + .9 * g.normal(size=n) * (.4 + .6 * (np.sin(2 * np.pi * ph) > 0)); y = band(x, 900, 1700) * 1.2 + band(x, 1900, 2900) * .8 + band(x, 500, 5200, 1) * .25; return y * np.minimum(k / .06, 1) * np.minimum((1 - k) / .30, 1) ** 1.3


def horn(dur, notes):
    n = int(dur * SR); t = np.arange(n) / SR; f = np.interp(t, *zip(*notes)); f = f * (1 + .004 * np.sin(2 * np.pi * 4.6 * t) * np.minimum(t, 1)); ph = 2 * np.pi * np.cumsum(f) / SR; env = np.minimum(t / .22, 1) * np.minimum((dur - t) / .7, 1); x = sum(np.sin(ph * k) * env ** (1 + .28 * k) / k ** (.75) * np.exp(-k * .09) for k in range(1, 22)); x += .10 * band(g.normal(size=n), 300, 1600) * env; return np.tanh(x * .8)


if __name__ == "__main__":
    for i, (m, b) in enumerate(((3, 430), (2, 470), (4, 395)), 1): save(f"caw_{i}", room(np.concatenate([np.concatenate([caw(g.uniform(.24, .34), b * g.uniform(.95, 1.05)), np.zeros(int(g.uniform(.12, .22) * SR))]) for _ in range(m)]), .7, .3), .6)
    save("horn_1", room(horn(3.6, [(0, 128), (.18, 147), (1.3, 147), (1.45, 196), (3.6, 193)]), 2.2, .5)); save("horn_2", room(horn(2.4, [(0, 90), (.25, 110), (2.4, 108)]), 2.2, .5))
    n = int(.9 * SR); t = np.arange(n) / SR; one = np.sin(2 * np.pi * (52 * t + 26 * (1 - np.exp(-t * 26)) / 26 * 2)) * np.exp(-t * 6) + .22 * band(g.normal(size=n), 120, 900) * np.exp(-t * 32); save("wardrum", room(one, 1.4, .4))
