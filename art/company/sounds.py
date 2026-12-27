"""활을 당기고 놓는 소리, 화살이 박히는 소리, 부싯돌 소리를 만든다.

/root/tts/v/bin/python art/company/sounds.py   -> game/company/sounds
"""
import os
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/company/sounds"); rng = np.random.default_rng(8)
T = lambda s: np.arange(int(s * SR)) / SR
band = lambda x, lo, hi: sosfilt(butter(2, [lo, min(hi, SR * .49)], "band", fs=SR, output="sos"), x)
noise = lambda s, lo, hi: (lambda x: x / x.std() * .3)(band(rng.standard_normal(int(s * SR)), lo, hi))


def save(name, x, peak=.8):
    x = np.r_[x, np.zeros(400)]; x[-900:] *= np.linspace(1, 0, 900); x[:80] *= np.linspace(0, 1, 80); x = x / np.abs(x).max() * peak
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], input=x.astype(np.float32).tobytes(), check=True)


def add(o, x, at): i = int(at * SR); x = x[:len(o) - i]; o[i:i + len(x)] += x


# 당기기: 나무가 삐걱이고 시위가 조금씩 팽팽해진다
o = np.zeros(int(.75 * SR)); t = 0.02
while t < .68:
    q = T(.018); f = 520 + 700 * t + rng.normal(0, 60); add(o, np.sin(2 * np.pi * f * q) * np.exp(-q * 260) * (.25 + .5 * rng.random()) + noise(.018, 900, 4200) * np.exp(-q * 300) * .5, t); t += rng.uniform(.018, .05) * (1.2 - t)
save("bow_draw", o + noise(.75, 250, 900) * .06 * np.sin(np.pi * T(.75) / .75), .5)
# 놓기: 시위가 활에 부딪는 짧은 울림과 화살이 바람을 가르는 소리
q = T(.55); hum = sum(a * np.sin(2 * np.pi * f * q * (1 - .02 * np.exp(-q * 18))) * np.exp(-q * d) for f, a, d in ((118, 1., 16), (237, .7, 20), (391, .35, 28), (742, .22, 42)))
o = hum + noise(.55, 1400, 7000) * np.exp(-q * 85) * 2.4 + noise(.55, 1800, 5200) * np.exp(-((q - .07) / .045) ** 2) * .55; save("bow_shot", o, .85)
# 박히기: 살이나 나무에 둔하게 박히고 대가 떤다
for i, (f, hard) in enumerate(((150, .5), (185, 1.)), 1):
    q = T(.35); o = np.sin(2 * np.pi * f * q * (1 - .25 * q)) * np.exp(-q * 42) * 1.4 + noise(.35, 700, 5200) * np.exp(-q * 120) * 2.2 * hard + np.sin(2 * np.pi * 92 * q) * np.sin(2 * np.pi * 23 * q) * np.exp(-q * 13) * .35; save(f"arrow_hit_{i}", o)
# 부싯돌: 세 번 치면 불똥이 튄다
o = np.zeros(int(1.7 * SR))
for at in (.05, .52, 1.02): q = T(.12); add(o, noise(.12, 2600, 11000) * np.exp(-q * 70) * 2 + np.sin(2 * np.pi * 3150 * q) * np.exp(-q * 85) * .8 + np.sin(2 * np.pi * 5230 * q) * np.exp(-q * 110) * .4, at)
add(o, noise(.6, 400, 2400) * np.linspace(0, 1, int(.6 * SR)) ** 2 * .5, 1.08); save("flint", o, .7)
