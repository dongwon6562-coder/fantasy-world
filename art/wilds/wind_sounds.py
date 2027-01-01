"""바람 언덕의 소리: 구멍 난 돌의 울림, 아치의 종, 풍차가 삐걱이는 소리, 온천이 끓는 소리, 날개의 천. gv python wind_sounds.py → game/wilds/sounds"""
import os
import numpy as np
from scipy.signal import butter, sosfilt
SR = 44100; band = lambda x, lo, hi: sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/wilds/sounds"); g = np.random.default_rng(68)


def loop(x, over=1.5):
    """끝을 처음에 겹쳐 이음매를 없앤다"""
    k = int(over * SR); f = np.linspace(0, 1, k); y = x[:-k].copy(); y[:k] = y[:k] * np.sqrt(f) + x[-k:] * np.sqrt(1 - f); return y


def slow(n, hz):
    """천천히 오르내리는 값 0~1"""
    k = max(int(n / SR * hz) + 4, 6); p = g.random(k); return np.interp(np.arange(n) / SR * hz, np.arange(k), np.convolve(np.r_[p[-1], p, p[0]], [.25, .5, .25], "valid"))


def write(name, x, peak):
    x = x / np.abs(x).max(); x = np.r_[x]; import subprocess
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], stdin=subprocess.PIPE); p.communicate((x * peak).astype(np.float32).tobytes()); print(name, round(len(x) / SR, 2))


n = int(13.5 * SR); t = np.arange(n) / SR; air = g.normal(size=n); x = .10 * band(air, 180, 900) * slow(n, .5)
for f0 in (98., 147., 196.5, 220., 294.):          # 돌마다의 음. 바람이 셀 때만 울리고, 숨소리가 섞인다
    e = np.clip(slow(n, .45) * 1.9 - .62, 0, 1) ** 1.3; f = f0 * (1 + .006 * (slow(n, .9) - .5) + .004 * (e - .5)); q = 2 * np.pi * np.cumsum(f) / SR; x += e * (np.sin(q) + .35 * np.sin(2 * q + .4) + .10 * np.sin(3 * q)) * .5 * (98 / f0) ** .4 + e * .9 * band(air, f0 * .94, f0 * 1.06)
write("stone_hum", loop(x), .7)
n = int(13.5 * SR); t = np.arange(n) / SR; x = np.zeros(n)
for i in range(15):          # 아치의 종
    a = int(g.uniform(0, 12.2) * SR); f = g.choice([523., 587., 698., 784., 880.]); u = t[:n - a]; x[a:] += g.uniform(.2, 1) * sum(k * np.sin(2 * np.pi * f * m * u + g.uniform(0, 6)) * np.exp(-u * d) for m, k, d in ((1, 1, 1.4), (2.01, .5, 2.2), (2.74, .36, 3.4), (4.1, .2, 5.5), (5.4, .12, 8)))
write("wind_bells", loop(x), .6)
n = int(9.5 * SR); t = np.arange(n) / SR; x = np.zeros(n)
for a, L, f0 in ((.3, 1.7, 210), (3.1, 2.1, 168), (6.2, 1.5, 236)):          # 나무 축이 삐걱인다
    k = int(L * SR); u = np.arange(k) / k; rate = 26 + 34 * np.sin(np.pi * u) ** 2; p = np.cumsum(rate) / SR; grain = np.exp(-((p % 1) * 9)); y = grain * (band(g.normal(size=k), f0, f0 * 1.5) * 2 + band(g.normal(size=k), f0 * 3, f0 * 4) * .8 + .3 * np.sin(2 * np.pi * f0 * np.arange(k) / SR)); x[int(a * SR):int(a * SR) + k] += y * np.sin(np.pi * u) ** .7
write("mill_creak", loop(x + .01 * band(g.normal(size=n), 80, 300), .5), .6)
n = int(8 * SR); x = .05 * band(g.normal(size=n), 300, 2200)
for i in range(210): a = int(g.uniform(0, 7.6) * SR); k = int(g.uniform(.03, .10) * SR); u = np.arange(k) / SR; f = g.uniform(180, 620); x[a:a + k] += g.uniform(.1, .8) ** 2 * np.sin(2 * np.pi * (f * u + f * 3.5 * u * u)) * np.sin(np.pi * np.arange(k) / k)          # 보글거림
write("spring_boil", loop(x, .8), .5)
for i in range(3): k = int(.30 * SR); u = np.arange(k) / SR; write(f"sail_{i + 1}", band(g.normal(size=k), 90, 1500 + 500 * i) * (np.exp(-((u - .05) / .03) ** 2) + .5 * np.exp(-((u - .15 - .02 * i) / .05) ** 2)), .7)          # 천이 펄럭
