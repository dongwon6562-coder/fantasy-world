"""동전을 주고받는 소리를 만든다. python coins.py <출력.wav>
작은 쇠붙이의 어긋난 울림을 여러 번 겹친다."""
import sys
import numpy as np
import soundfile as sf

R = 44100; g = np.random.default_rng(12); n = int(R * .75); t = np.arange(n) / R; o = np.zeros(n)
for at, loud in ((0, .7), (.055, 1.), (.10, .55), (.17, .8), (.205, .4), (.30, .5), (.36, .25)):
    f0 = g.uniform(3100, 4600); s = max(0, int((at + g.uniform(0, .012)) * R)); u = t[:n - s]
    for k, a, d in ((1, 1., 16), (1.51, .7, 22), (2.24, .55, 30), (2.93, .35, 42), (3.7, .2, 60)):
        o[s:] += loud * a * np.exp(-u * d * g.uniform(.85, 1.2)) * np.sin(2 * np.pi * f0 * k * g.uniform(.985, 1.015) * u + g.uniform(0, 6))
    o[s:] += loud * .9 * np.exp(-u * 900) * g.standard_normal(n - s)
o *= np.clip((t[-1] - t) / .08, 0, 1); sf.write(sys.argv[1], (o / np.abs(o).max() * .7).astype(np.float32), R)
