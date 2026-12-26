"""도시의 소리: 사람들의 웅성거림과 종탑의 종. 웅성거림은 도시 사람들의 목소리(AI로 만든 목소리)를 겹치고 멀리서 듣는 것처럼 흐려 만든다.

python art/city/sounds.py       (먼저 voices.py를 돌린다)
"""
import glob
import os
import subprocess
import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, sosfilt

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = f"{HERE}/../../game/city/sounds"; RATE = 44100; os.makedirs(OUT, exist_ok=True); dice = np.random.default_rng(7)


def save(name, w, quality="4"):
    sf.write(f"/tmp/{name}.wav", w / np.abs(w).max() * .7, RATE); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"/tmp/{name}.wav", "-c:a", "libvorbis", "-q:a", quality, f"{OUT}/{name}.ogg"], check=True)


def walla(name, seconds, voices, dull):
    """voices명이 저마다 다른 거리에서 쉬지 않고 떠든다. 끝과 처음이 이어진다."""
    n = int(seconds * RATE); out = np.zeros((n, 2)); files = [f for f in glob.glob(f"{HERE}/../../game/city/talk/*/*.ogg") if not any(k in f for k in ("pain", "halt", "seize", "scared"))]
    for _ in range(voices):
        at = dice.integers(n); left = n
        far = dice.uniform(.25, 1); side = dice.uniform(.15, .85)
        while left > 0:
            w, rate = sf.read(files[dice.integers(len(files))]); w = np.interp(np.arange(0, len(w) - 1, rate / RATE * dice.uniform(.93, 1.07)), np.arange(len(w)), w)
            w = sosfilt(butter(2, dull * (1.4 - far * .6), "low", fs=RATE, output="sos"), w) * (1.15 - far) * np.minimum(1, np.minimum(np.arange(len(w)), np.arange(len(w))[::-1]) / 1500)
            where = (at + np.arange(len(w))) % n; np.add.at(out, where, w[:, None] * [1 - side, side]); step = len(w) + int(dice.uniform(.2, 2.2) * RATE); at += step; left -= step
    t = np.arange(int(1.1 * RATE)) / RATE; wet = np.zeros_like(out)
    for c in range(2):                      # 돌벽에 둘러싸인 광장의 울림
        room = dice.normal(size=len(t)) * np.exp(-t * 5.5); room = sosfilt(butter(2, [180, 2600], "band", fs=RATE, output="sos"), room); long = fftconvolve(np.tile(out[:, c], 2), room)[n:2 * n]; wet[:, c] = long / np.abs(long).max()
    out = out / np.abs(out).max() * .55 + wet * .6; save(name, sosfilt(butter(2, 110, "high", fs=RATE, output="sos"), np.concatenate([out] * 2), axis=0)[n:])


def bell():
    """큰 종 하나. 어울리지 않는 여러 울림이 저마다 다른 빠르기로 사그라든다."""
    t = np.arange(int(9 * RATE)) / RATE; w = np.zeros(len(t)); base = 196.0
    for ratio, loud, fade in ((.5, .55, .32), (1, 1, .42), (1.183, .75, .6), (1.506, .42, .8), (2, .85, .7), (2.514, .35, 1.3), (2.662, .3, 1.4), (3.011, .32, 1.7), (4.166, .24, 2.6), (5.433, .16, 3.6), (6.796, .1, 5), (8.215, .07, 7)):
        w += loud * np.exp(-t * fade) * (np.sin(2 * np.pi * base * ratio * t) + .7 * np.sin(2 * np.pi * base * ratio * 1.0022 * t + 1)) * (1 - np.exp(-t * 700))
    w += sosfilt(butter(2, [900, 5000], "band", fs=RATE, output="sos"), dice.normal(size=len(t))) * np.exp(-t * 45) * .5; save("bell", w * np.minimum(1, (9 - t) / 1.5))


walla("crowd", 26, 46, 2300); walla("few", 22, 7, 2000); bell()
