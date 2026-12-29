"""무기마다 다른 휘두르는 소리와 맞는 소리를 만든다. 맞는 소리는 무기의 무게와 맞은 것의 재질로 갈린다.

python art/guild/impact_sounds.py   -> game/guild/sounds   (numpy, scipy, ffmpeg)

swing_<무기>_<n>  spear 찌르는 바람, great 무거운 바람, knife 짧은 바람
flesh_<무기>_<n>  살에 든 소리: blade, spear 박힘, great 으스러짐, knife 스침
iron_, stone_, shell_<무게>  light 단검과 창, mid 칼, great 대검이 쇠, 돌, 껍질에 부딪힌 소리
body_<n>  맞은 몸이 울리는 낮은 소리. 무거운 한 방에 겹친다.  slay 마무리 일격,  stomp 발구르기,  dash 돌진
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import soundlab as lab
from soundlab import T, noise, ring, thump, swoosh, mix, save

rng = lab.rng


def tear(s, lo, hi, fall, grain):
    """살과 가죽이 갈라지는 소리: 잘게 끊긴 잡음"""
    t = T(s)
    bumps = np.zeros(len(t))
    for at in np.sort(rng.uniform(0, s * .6, grain)):
        bumps += np.exp(-np.maximum(t - at, 0) * 260) * (t >= at) * rng.uniform(.4, 1)
    return noise(s, lo, hi) * bumps * np.exp(-t * fall)


def clank(s, base, fall, bright):
    """쇠의 울림. 배음이 맞지 않아야 종이 아니라 쇠로 들린다"""
    notes = [(base * k * rng.uniform(.98, 1.02), a) for k, a in ((1, .7), (1.52, .8), (2.27, .6), (3.41, .45 * bright), (4.93, .35 * bright), (6.7, .22 * bright))]
    return ring(s, notes, fall)


def crack(s, hi, fall):
    """돌이나 껍질의 짧은 딱 소리"""
    return noise(s, 500, hi) * np.exp(-T(s) * fall)


for i in range(3):       # 휘두르는 소리
    k = 1 + .09 * i
    save(f"swing_knife_{i + 1}", swoosh(.15, 4200 * k, .45, .2, 900), .42)
    if i < 2:
        save(f"swing_spear_{i + 1}", mix((swoosh(.24, 2700 * k, .62, .16, 500), 0, 1), (noise(.10, 900, 3200) * np.sin(np.pi * T(.10) / .10), .03, .22)), .55)
        save(f"swing_great_{i + 1}", mix((swoosh(.58, 900 * k, .58, .19, 110), 0, 1), (thump(.5, 46, 6, .1) * np.sin(np.pi * T(.5) / .5) ** 2, .06, .55)), .85)

for i in range(3):       # 살에 든 소리
    k = rng.uniform(.92, 1.08)
    save(f"flesh_blade_{i + 1}", mix((thump(.22, 96 * k, 24), 0, 1.0), (tear(.2, 700, 5200, 15, 9), 0, 1.8), (noise(.05, 1800, 7000) * np.exp(-T(.05) * 70), 0, 1.2)), .85)
    save(f"flesh_knife_{i + 1}", mix((thump(.10, 150 * k, 42), 0, .5), (tear(.11, 1500, 7500, 26, 6), 0, 1.7), (noise(.03, 2600, 9000) * np.exp(-T(.03) * 110), 0, 1.0)), .72)
    if i < 2:
        save(f"flesh_spear_{i + 1}", mix((thump(.24, 112 * k, 26), .0, 1.2), (noise(.045, 700, 3200) * np.exp(-T(.045) * 75), 0, 2.2), (tear(.16, 400, 2600, 18, 5), .025, 1.2)), .88)
        save(f"flesh_great_{i + 1}", mix((thump(.55, 52 * k, 10), 0, 1.7), (tear(.34, 250, 3000, 9, 15), .004, 2.0), (noise(.03, 1200, 4200) * np.exp(-T(.03) * 90), .035, 1.5), (noise(.03, 900, 3600) * np.exp(-T(.03) * 90), .075, 1.1)), .97)
    if i < 2:
        save(f"body_{i + 1}", mix((thump(.34, 60 * k, 15), 0, 1.4), (noise(.14, 90, 480) * np.exp(-T(.14) * 24), 0, 1.4)), .9)

WEIGHT = {"light": (.26, 1450, 19, 1.0, .25), "mid": (.42, 940, 12, .9, .55), "great": (.85, 430, 6.5, .75, 1.3)}      # 길이, 울림의 높이, 잦아듦, 맑기, 몸의 무게
for name, (s, base, fall, bright, body) in WEIGHT.items():
    hit = (noise(.02, 1500, 8000) * np.exp(-T(.02) * 160), 0, 1.7)
    save(f"iron_{name}", mix((clank(s, base, fall, bright), 0, .9), hit, (thump(.2, 88, 26), 0, body)), .9 if name == "great" else .7)
    save(f"stone_{name}", mix((crack(.12, 6500, 48), 0, 1.6), (clank(s * .35, base * 1.3, fall * 3.2, .5), 0, .3), (thump(.18, 120, 30), 0, body), (tear(.25, 900, 4800, 13, 7), .03, .5)), .9 if name == "great" else .72)
    save(f"shell_{name}", mix((crack(.07, 3400, 62), 0, 1.7), (ring(.16, [(310, .8), (505, .7), (870, .4)], 30), 0, .9), (thump(.2, 104, 28), 0, body)), .9 if name == "great" else .72)

# 마무리 일격: 잠깐의 고요 뒤에 깊이 박히고 길게 가라앉는다
save("slay", mix((swoosh(.20, 1900, .8, .2, 300), 0, .5), (thump(.9, 44, 5.5), .17, 2.0), (tear(.4, 300, 3600, 8, 18), .17, 2.2), (noise(.06, 900, 6000) * np.exp(-T(.06) * 55), .17, 1.8), (clank(1.1, 610, 4.5, .5), .175, .22)), .98)
save("stomp", mix((thump(.8, 38, 7), 0, 2.0), (noise(.5, 70, 700) * np.exp(-T(.5) * 10), 0, 2.0), (tear(.5, 500, 3200, 7, 16), .04, .8)), .97)
t = T(1.0)
save("dash", mix((noise(1.0, 80, 600) * (.35 + .65 * np.abs(np.sin(np.pi * 3.6 * t)) ** 6) * np.sin(np.pi * t) ** .6, 0, 1.4), (swoosh(1.0, 480, .6, .3, 90), 0, .6)), .8)
save("stone_throw", swoosh(.32, 1300, .4, .2, 250), .5)
save("stone_land", mix((crack(.06, 4200, 70), 0, 1.6), (thump(.12, 170, 40), 0, .7), (crack(.05, 3000, 80), .11, .6)), .6)
