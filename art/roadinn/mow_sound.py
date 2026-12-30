"""낫이 밀을 스치는 소리 셋(game/people/sounds/mow_1~3.ogg)을 계산해서 만든다. python mow_sound.py"""
import os
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/people/sounds/")
rng = np.random.default_rng(4); R = 44100
band = lambda a, b, x: sosfilt(butter(2, [a, b], "band", fs=R, output="sos"), x)
for k in range(1, 4):
    n = int(R * .55); t = np.arange(n) / R
    air = band(1800, 6500, rng.normal(size=n)) * np.exp(-((t - .2) / .085) ** 2)
    ears = np.zeros(n)                      # 이삭이 잘리는 잔소리
    for _ in range(46):
        i = int(R * np.clip(rng.normal(.22, .06), .05, .45)); m = min(n - i, int(R * .012))
        ears[i:i + m] += rng.normal(size=m) * np.exp(-np.arange(m) / (R * .0025)) * rng.uniform(.2, .8)
    y = air * .8 + band(2500, 9000, ears) * .7
    sf.write(OUT + "mow_%d.ogg" % k, (y / abs(y).max() * .6).astype("f4"), R)
