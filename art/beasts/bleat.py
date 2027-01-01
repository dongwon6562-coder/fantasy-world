"""양의 울음: 떨리는 목청의 소리를 목과 코의 울림(formant)에 통과시켜 계산한다. 녹음을 쓰지 않는다.   gv bleat.py ../../game/beasts/sounds"""
import subprocess
import sys

import numpy as np
from scipy.signal import butter, sosfilt

R = 44100
for i, (long, base, shake, seed) in enumerate(((.95, 236, 8.2, 1), (1.25, 205, 7.4, 2), (.60, 262, 9.0, 3), (1.05, 180, 7.8, 4)), 1):
    g = np.random.default_rng(seed); n = int(R * long); t = np.arange(n) / R; u = t / long
    wob = np.sin(2 * np.pi * np.cumsum(shake * (1 + .12 * np.interp(u * 9, np.arange(10), g.normal(0, 1, 10)))) / R); f = base * (1 + .16 * np.exp(-((u - .18) / .16) ** 2) - .22 * np.maximum(u - .6, 0)) * (1 + .030 * wob + .008 * np.interp(t * 60, np.arange(200), g.normal(0, 1, 200)))
    ph = np.cumsum(f) / R; w = ph % 1; src = np.where(w < .62, np.sin(np.pi * w / .62) ** 2, 0); src = np.diff(src, prepend=0) * 9 + g.normal(0, .05, n) * (.4 + src)          # 목청이 여닫히는 소리와 새는 숨
    open_ = np.interp(u, [0, .10, .25, .8, 1], [.1, .7, 1, .85, .3]); y = np.zeros(n)
    for f0, f1, wide, gain in ((420, 690, 110, 1.), (1250, 1620, 190, .62), (2500, 2650, 280, .34), (3600, 3700, 420, .15)):
        for a, b in ((0, .5), (.5, 1.)):            # 입이 벌어지며 울림이 옮겨 간다
            c = f0 + (f1 - f0) * (a + b) / 2; y += gain * sosfilt(butter(2, [c - wide, c + wide], "band", fs=R, output="sos"), src) * np.clip(1 - np.abs(open_ - (a + b) / 2) * 2, 0, 1)
    y += .16 * sosfilt(butter(2, [180, 340], "band", fs=R, output="sos"), src)
    y *= (.62 + .38 * (.5 + .5 * wob) ** 1.4) * np.clip(u / .05, 0, 1) * np.clip((1 - u) / .22, 0, 1) ** 1.2; y = np.tanh(y / np.abs(y).max() * 1.6); y *= .14 / np.sqrt((y ** 2).mean()); y = np.clip(y, -.97, .97)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", f"{sys.argv[1]}/bleat_{i}.ogg"], input=y.astype(np.float32).tobytes(), check=True)
