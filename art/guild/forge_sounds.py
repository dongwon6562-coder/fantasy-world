"""대장간에서 플레이어가 내는 소리를 셈으로 만든다: 풀무의 바람, 달군 쇠를 물에 담그는 소리, 불똥 튀는 소리.

/root/gv/bin/python art/guild/forge_sounds.py   -> game/guild/sounds/{pump_1,pump_2,quench,sizzle}.ogg
"""
import os
import subprocess
import wave
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/guild/sounds")
RATE = 44100
rng = np.random.default_rng(6)


def band(n, low, high, slope=1.):
    """low와 high 사이의 잡음."""
    f = np.fft.rfftfreq(n, 1 / RATE); s = np.fft.rfft(rng.normal(size=n)); s *= (f > low * .5) * 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** (4 * slope)); w = np.fft.irfft(s, n); return w / np.abs(w).max()


def save(name, w, peak=.8):
    w = np.asarray(w, float); w[-900:] *= np.linspace(1, 0, 900); w = w / np.abs(w).max() * peak
    with wave.open(f"/tmp/{name}.wav", "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE); f.writeframes((w * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"/tmp/{name}.wav", "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/{name}.ogg"], check=True)


for k, long in ((1, 1.05), (2, 1.2)):      # 바람이 차올랐다가 빠지고, 끝에 숯이 탁탁 튄다
    n = int(long * RATE); t = np.arange(n) / RATE; swell = np.clip(t / .16, 0, 1) ** 1.5 * np.exp(-np.clip(t - .30, 0, 9) * 4.2)
    w = band(n, 90, 520 + 60 * k) * swell + .22 * band(n, 700, 2400) * swell ** 1.6
    creak = np.sin(2 * np.pi * np.cumsum(168 + 40 * np.sin(t * 9) + 14 * k) / RATE) * np.exp(-((t - .10) / .06) ** 2) * (np.sin(2 * np.pi * 31 * t) > 0) * .10
    for at in rng.uniform(.25, long - .1, 9): i = int(at * RATE); m = min(700, n - i); w[i:i + m] += rng.normal(size=m) * np.exp(-np.arange(m) / 60.) * rng.uniform(.06, .22)
    save(f"pump_{k}", w + creak)
n = int(3.0 * RATE); t = np.arange(n) / RATE      # 물에 담그면 확 끓었다가 부글거리며 잦아든다
w = band(n, 1500, 9500, .6) * (np.clip(t / .03, 0, 1) * (.95 * np.exp(-t * 1.9) + .25 * np.exp(-t * .8))); w += band(n, 110, 480) * np.exp(-t * 1.6) * (.55 + .45 * np.sin(2 * np.pi * (17 * t - 2.2 * t ** 2))) * .8
for at in rng.uniform(.15, 2.6, 60):
    i = int(at * RATE); m = min(2600, n - i); q = np.arange(m) / RATE; w[i:i + m] += np.sin(2 * np.pi * (rng.uniform(260, 620) * q + 2600 * q ** 2)) * np.exp(-q * 95) * .20 * np.exp(-at * .7)
save("quench", w)
n = int(.8 * RATE); t = np.arange(n) / RATE; w = band(n, 2500, 9000, .6) * np.exp(-t * 6) * .3
for at in rng.uniform(0, .6, 40): i = int(at * RATE); m = min(500, n - i); w[i:i + m] += rng.normal(size=m) * np.exp(-np.arange(m) / 35.) * rng.uniform(.2, 1)
save("sizzle", w, .7)
