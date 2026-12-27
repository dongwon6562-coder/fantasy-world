"""얼음과 치유 마법의 소리: 서리가 모이고, 뿜어 나가고, 얼어붙고, 깨지는 소리와 치유의 소리. 모두 계산으로 만들어 출처가 없다.

python magic_sounds.py   -> game/player
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../ruin"))
from tones import SR, hall, noise, put, rng, save, shape, sweep


def chime(f, time, decay, parts=((1, 1), (2.76, .5), (5.40, .28), (8.93, .12))):
    """유리나 얼음이 울리는 소리: 배수가 어긋난 배음"""
    t = np.arange(int(time * SR)) / SR
    return sum(a * np.sin(2 * np.pi * f * m * t + rng.uniform(0, 6)) * np.exp(-t * decay * (1 + .5 * k)) for k, (m, a) in enumerate(parts)) * np.clip(t / .0015, 0, 1)


def crackle(time, count, low, high, late=1.0):
    """얼음이 갈라지는 잔 소리"""
    out = np.zeros(int(time * SR))
    for _ in range(count):
        at = time * .85 * rng.random() ** late
        put(out, chime(rng.uniform(low, high), .10, rng.uniform(45, 110)), at, rng.uniform(.15, 1) ** 2)
    return out


# 서리가 손끝에 모인다
air = noise(.7, 3200, 9000) * shape(.7, (0, 0), (.45, .5), (.7, 0))
save("player/ice_gather", hall(air * .5 + crackle(.7, 30, 2600, 6200, .6) * .5, .8, .35, 7000), .38)

# 뿜어 나가 얼린다
burst = np.zeros(int(1.7 * SR))
for low, high, peak, amp in ((140, 700, .05, .9), (900, 3600, .08, .8), (3600, 10500, .12, .6)):
    burst += noise(1.7, low, high) * shape(1.7, (0, 0), (peak, amp), (peak + .28, amp * .35), (1.5, 0))
cracks = np.zeros(len(burst))
put(cracks, crackle(1.2, 70, 1300, 5200, 1.4), .16, .8)
save("player/ice_burst", hall(burst + cracks, 1.2, .3, 6500), .72)

# 온몸이 얼어붙는다: 낮은 삐걱임이 조여든다
creak = sweep(.9, (0, 160), (.35, 260), (.9, 210)) * shape(.9, (0, 0), (.05, .4), (.5, .25), (.9, 0)) * (1 + .8 * np.sign(np.sin(2 * np.pi * 37 * np.arange(int(.9 * SR)) / SR)))
save("player/ice_freeze", hall(creak * .4 + crackle(.9, 60, 900, 3800, .8), .9, .3, 6000), .7)

# 얼음이 산산이 깨진다
crash = np.zeros(int(1.5 * SR))
put(crash, noise(.22, 700, 9000) * shape(.22, (0, 1), (.03, .6), (.22, 0)), 0, 1.1)
put(crash, sweep(.16, (0, 170), (.16, 60)) * shape(.16, (0, 1), (.16, 0)), 0, .8)
for _ in range(34):
    put(crash, chime(rng.uniform(1700, 6800), .5, rng.uniform(12, 34)), .02 + .75 * rng.random() ** 2, rng.uniform(.06, .38))
save("player/ice_break", hall(crash, 1.0, .25, 7500), .85)

# 치유: 따뜻한 화음이 숨처럼 부풀었다 가라앉는다
long = 3.0
t = np.arange(int(long * SR)) / SR
warm = np.zeros(len(t))
for k, (f, at) in enumerate(((220, 0), (277.2, .12), (329.6, .26), (440, .42), (554.4, .62), (659.3, .85))):
    x = np.clip(t - at, 0, None)
    env = (1 - np.exp(-x * 5)) * np.exp(-x * 1.15)
    for m, a in ((1, 1), (2.002, .22), (3.0, .06)):
        warm += a * env * np.sin(2 * np.pi * f * m * t + .9 * np.sin(2 * np.pi * (4.1 + .4 * k) * t) * .12 + k) * (.9 - .09 * k)
warm += noise(long, 700, 2600) * shape(long, (0, 0), (.9, .10), (long, 0))
save("player/heal", hall(warm, 1.8, .45, 5000) , .5)
