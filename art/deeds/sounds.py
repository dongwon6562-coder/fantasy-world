"""돌을 나무 그릇에 놓는 소리와 깃발이 올라가는 소리를 셈으로 만든다. python art/deeds/sounds.py"""
import os
import subprocess
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

R = 44100; OUT = os.path.dirname(os.path.abspath(__file__)) + "/../../game/events/sounds"


def band(x, lo, hi):
    return sosfilt(butter(2, [lo, hi], "band", fs=R, output="sos"), x)


def ring(n, parts, r):
    t = np.arange(n) / R; return sum(a * np.exp(-t / d) * np.sin(2 * np.pi * f * t + r.uniform(0, 6)) for f, a, d in parts)


def save(name, x):
    x = x / np.abs(x).max() * .8; sf.write(f"/tmp/{name}.wav", x, R); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"/tmp/{name}.wav", "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/{name}.ogg"], check=True)


for k in range(3):          # 돌이 나무에 닿고, 두어 번 구르다 멎는다
    r = np.random.default_rng(k + 3); n = int(R * .5); x = np.zeros(n)
    for at, g in [(0, 1), (r.uniform(.055, .085), .42), (r.uniform(.12, .16), .2), (r.uniform(.18, .22), .09)]:
        i = int(at * R); m = n - i; s = r.uniform(.94, 1.06)
        hit = ring(m, [(310 * s, .9, .030), (560 * s, .6, .022), (930 * s, .35, .014), (2650 * s, .30, .006), (4300 * s, .16, .004)], r) + band(r.normal(size=m), 1500, 7000) * np.exp(-np.arange(m) / R / .0025) * .8
        x[i:] += hit * g
    save(f"stone_{k + 1}", x)
r = np.random.default_rng(9); n = int(R * 7.4); t = np.arange(n) / R; x = np.zeros(n)
gust = np.interp(t, np.linspace(0, 7.4, 24), r.uniform(.25, 1, 24)); x += band(r.normal(size=n), 180, 1300) * gust * .10
for at in np.arange(.1, 6.7, .62):          # 두 손을 번갈아 당기는 밧줄과 고리
    i = int((at + r.uniform(-.03, .03)) * R); m = min(int(R * .42), n - i); u = np.arange(m) / R
    x[i:i + m] += band(r.normal(size=m), 500, 3200) * np.sin(np.pi * np.clip(u / .42, 0, 1)) ** 2 * .22 * (.6 + .4 * np.sin(2 * np.pi * 46 * u))
    x[i:i + m] += ring(m, [(2150 * r.uniform(.97, 1.03), .05, .05), (3480, .03, .03)], r)
for at in np.sort(r.uniform(.5, 7.0, 15)):          # 천이 바람을 치는 소리
    i = int(at * R); m = min(int(R * .16), n - i); u = np.arange(m) / R
    x[i:i + m] += band(r.normal(size=m), 90, 900) * np.minimum(u / .012, 1) * np.exp(-u / .035) * r.uniform(.5, 1.1)
save("hoist", x * np.minimum(1, np.minimum(t / .2, (7.4 - t) / .7)))
