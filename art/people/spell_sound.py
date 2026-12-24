"""빛 마법의 소리: 맑은 배음이 차례로 피어오르고, 꺼질 때는 거꾸로 가라앉는다.

python spell_sound.py <game/player 폴더>
"""
import subprocess
import sys

import numpy as np
from scipy.io import wavfile

RATE = 44100
rng = np.random.default_rng(3)


def tones(notes, length, up):
    t = np.arange(int(length * RATE)) / RATE
    out = np.zeros_like(t)
    for k, (f, start, amp) in enumerate(notes):
        x = np.clip(t - start, 0, None)
        env = (1 - np.exp(-x * (9 if up else 30))) * np.exp(-x * (1.9 if up else 3.2))
        for m, g in ((1, 1), (2.004, .32), (3.01, .13), (4.03, .05)):
            wob = 1 + .0016 * np.sin(2 * np.pi * (4.6 + k * .3) * t + k)
            out += g * amp * env * np.sin(2 * np.pi * f * m * np.cumsum(wob) / RATE + k)
    # 숨결 같은 바람 소리
    n = np.fft.irfft(np.fft.rfft(rng.standard_normal(len(t))) * np.exp(-((np.fft.rfftfreq(len(t), 1 / RATE) - 2600) / 1500) ** 2), len(t))
    shape = np.sin(np.pi * np.clip(t / (length * .55), 0, 1)) ** 2
    return out + n / n.std() * .035 * shape


def reverb(x):
    ir = rng.standard_normal(int(RATE * 1.1)) * np.exp(-np.arange(int(RATE * 1.1)) / RATE * 5.5)
    n = len(x) + len(ir)
    wet = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)[: len(x)]
    return x + wet / np.abs(wet).max() * np.abs(x).max() * .35


for name, notes, length, up in (("spell_on", [(392, 0, .5), (587.3, .13, .45), (784, .27, .4), (1174.7, .42, .28), (1568, .55, .14)], 2.4, True),
                                ("spell_off", [(1174.7, 0, .3), (784, .10, .4), (587.3, .2, .4), (392, .32, .45)], 1.5, False)):
    w = reverb(tones(notes, length, up))
    fade = np.clip((length - np.arange(len(w)) / RATE) / .25, 0, 1)
    w = w * fade / np.abs(w).max() * .42
    wavfile.write(f"/tmp/{name}.wav", RATE, (w * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"/tmp/{name}.wav", "-c:a", "libvorbis", "-q:a", "5", f"{sys.argv[1]}/{name}.ogg"], check=True)
