"""짐수레가 흙길을 구르는 소리: 낮게 우르릉거리는 바퀴, 자갈 튀는 소리, 굴대가 삐걱이는 소리. 이어 들어도 끊기지 않는다.
/root/gv/bin/python sounds.py -> game/roads/sounds/cart_roll.ogg"""
import os, subprocess, wave
import numpy as np
from scipy.signal import butter, sosfilt
R = 44100; T = 6.0; n = int(R * T); g = np.random.default_rng(7)
def loop(x, k=R // 2):          # 앞뒤를 겹쳐 잇는다
    w = np.linspace(0, 1, k) ** .5; y = x[:n].copy(); y[:k] = x[:k] * w + x[n:n + k] * w[::-1]; return y
def band(x, a, b, o=2): return sosfilt(butter(o, [a, b], "band", fs=R, output="sos"), x)
N = n + R // 2; t = np.arange(N) / R
rough = .6 + .4 * np.abs(band(g.normal(size=N), 1.5, 7)) / .02; rough = np.clip(rough / rough.max() * 2, .3, 1.4)
rumble = band(g.normal(size=N), 38, 150) * rough * 5
crunch = band(g.normal(size=N), 900, 4200) * np.clip(band(g.normal(size=N), 3, 16) * 60, 0, 1) ** 2 * .5
out = rumble + crunch
for at in np.arange(.4, T, 1.41):    # 바퀴가 한 번 돌 때마다 한 번씩 삐걱
    k = int(R * .34); s = np.arange(k) / R; f = 410 + 90 * np.sin(s * 9) + g.uniform(-25, 25)
    tone = sum(np.sin(np.cumsum(f * h) * 2 * np.pi / R) / h ** 1.4 for h in (1, 2.01, 3.02, 4.9)) * np.sin(np.pi * s / .34) ** 2 * (.6 + .4 * np.sin(s * 300))
    i = int(at * R); out[i:i + k] += tone[:max(0, min(k, N - i))] * .045
for at in g.uniform(.1, T - .2, 9):  # 짐이 덜컹인다
    k = int(R * .12); s = np.arange(k) / R; i = int(at * R); out[i:i + k] += band(g.normal(size=k), 120, 700) * np.exp(-s * 45) * 1.2
y = loop(out); y = y / np.abs(y).max() * .6
d = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/roads/sounds"); os.makedirs(d, exist_ok=True)
with wave.open("/tmp/cart.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((y * 32767).astype("<i2").tobytes())
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "/tmp/cart.wav", "-c:a", "libvorbis", "-q:a", "3", f"{d}/cart_roll.ogg"], check=True)
