"""늪의 소리 둘: 큰잠자리의 날갯소리와 도깨비불의 노래. 둘 다 이어 돌리는 소리라 처음과 끝이 맞물린다. 직접 지은 소리.

/root/gv/bin/python art/fen/sounds.py   -> game/beasts/sounds/dragonfly_wings.ogg, wisp_sing.ogg
"""
import os
import subprocess
import numpy as np
SR = 44100; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/beasts/sounds")


def save(name, x):
    x = np.tanh(x / np.abs(x).max() * 1.2) * .8
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], input=x.astype("<f4").tobytes(), check=True)


def loop_noise(n, lo, hi, rng):          # 한 바퀴 도는 잡음: 주파수에서 만들어 끝과 처음이 이어진다
    f = np.fft.rfftfreq(n, 1 / SR); a = np.exp(-((np.log(f + 1) - np.log((lo * hi) ** .5)) / (np.log(hi / lo) / 2)) ** 2); return np.fft.irfft(a * np.exp(2j * np.pi * rng.random(len(f))), n)


rng = np.random.default_rng(5)
n = SR * 3; t = np.arange(n) / SR; k = lambda f: round(f * 3) / 3          # 3초에 딱 떨어지는 높이
# 날개 넷이 번갈아 공기를 친다: 낮은 떨림에 얇은 막이 바스락거리는 소리
w = sum((1 / h) * np.sin(2 * np.pi * k(46) * h * t + .5 * np.sin(2 * np.pi * k(3) * t) + h) for h in range(1, 14)); flap = np.maximum(np.sin(2 * np.pi * k(46) * t), 0) ** 3 + .7 * np.maximum(np.sin(2 * np.pi * k(46) * t + 2.2), 0) ** 3
rus = loop_noise(n, 1800, 7000, rng); rus /= rus.std(); save("dragonfly_wings", w * .5 + rus * flap * .55 * (1 + .25 * np.sin(2 * np.pi * k(5) * t)))
# 유리잔을 문지르는 듯한 여린 노래
n = SR * 8; t = np.arange(n) / SR; k = lambda f: round(f * 8) / 8; x = np.zeros(n)
for f, a, v in ((523.25, 1., .25), (622.25, .7, .375), (783.99, .55, .125), (932.33, .35, .5), (1046.5, .25, .25), (1567.98, .12, .375)):
    swell = .5 + .5 * np.sin(2 * np.pi * v * t + f); x += a * swell ** 1.5 * np.sin(2 * np.pi * k(f) * t + 1.6 * np.sin(2 * np.pi * k(4.5) * t) * .6)
air = loop_noise(n, 500, 2600, rng); save("wisp_sing", x + air / air.std() * .22)
