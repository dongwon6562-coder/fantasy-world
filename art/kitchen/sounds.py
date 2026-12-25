"""부엌 소리. 나무에 부딪는 소리는 녹음(100 CC0 metal and wood SFX, OpenGameArt)을 쓰고, 물방울과 아삭하게 썰리는 소리는 식으로 만든다.

/root/gv/bin/python sounds.py <녹음 폴더>      game/kitchen/sounds/*.ogg
물방울 소리는 물속 공기 방울이 떨리는 높이(반지름 r미터이면 3.26 / r 헤르츠)로 만든다.
"""
import os
import subprocess
import sys

import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../game/kitchen/sounds")
WOOD = sys.argv[1]
R = 44100
rng = np.random.default_rng(3)


def band(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, min(hi, 21000)], "band", fs=R, output="sos"), x)


def low(x, f, order=2):
    return sosfilt(butter(order, f, "low", fs=R, output="sos"), x)


def load(name):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{WOOD}/{name}.ogg", "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float)
    first = np.argmax(np.abs(x) > .08 * np.abs(x).max())
    return x[max(0, first - 60):] / np.abs(x).max()


def fade(x, out=.02):
    x = x.copy()
    n = int(out * R)
    x[-n:] *= np.linspace(1, 0, n)
    x[:40] *= np.linspace(0, 1, 40)
    return x


def save(name, x, peak=.8, loop=False):
    x = x / np.abs(x).max() * peak
    p = subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/{name}.ogg"], input=(x if loop else fade(x)).astype(np.float32).tobytes())
    p.check_returncode()
    open(f"{OUT}/{name}.ogg.import", "w").write('[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[deps]\n\nsource_file="res://kitchen/sounds/%s.ogg"\n\n[params]\n\nloop=%s\nloop_offset=0\nbpm=0\nbeat_count=0\nbar_beats=4\n' % (name, str(loop).lower()))
    print(name, round(len(x) / R, 2))


def bubble(r, rise=.4, q=1.0):
    """반지름 r의 방울 하나."""
    f = 3.26 / r
    d = .13 * f * q + .0072 * f**1.5
    t = np.arange(int(min(.25, 7 / d) * R)) / R
    return np.sin(2 * np.pi * (f * t + .5 * rise * d * f * t**2 * .1)) * np.exp(-d * t)


def mix(n, items):
    x = np.zeros(n)
    for at, y in items:
        i = int(at * R)
        y = y[:max(0, n - i)]
        x[i:i + len(y)] += y
    return x


def crunch(l, density, lo, hi):
    """섬유가 끊기는 잔 소리."""
    n = int(l * R)
    env = np.exp(-np.linspace(0, 4, n)) * np.minimum(1, np.linspace(0, 12, n))
    clicks = np.zeros(n)
    k = rng.integers(0, n, density)
    clicks[k] = rng.normal(0, 1, density) * env[k]
    return band(clicks, lo, hi) * 6 + band(rng.standard_normal(n) * env, lo, hi) * .25


os.makedirs(OUT, exist_ok=True)
for i, w in enumerate(("wood_hit_01", "wood_hit_03", "wood_hit_05", "wood_hit_08")):
    k = load(w)[:int(.22 * R)]
    k = sosfiltfilt(butter(2, 120, "high", fs=R, output="sos"), k) * np.exp(-np.arange(len(k)) / R / .045)
    c = crunch(.075, 260, 1400, 7500)
    save(f"chop_{i + 1}", mix(int(.3 * R), [(0, c / np.abs(c).max() * .55), (.028, k)]))
    c = crunch(.05, 60, 900, 4200)
    save(f"soft_{i + 1}", mix(int(.28 * R), [(0, c / np.abs(c).max() * .22), (.018, k * .8)]), .6)
for i in range(4):
    items = [(.0, band(rng.standard_normal(int(.09 * R)) * np.exp(-np.linspace(0, 7, int(.09 * R))), 700, 5200) * .35), (.012, bubble(rng.uniform(.0045, .0065), 2.2, .6) * 1.0)]
    items += [(rng.uniform(.03, .22), bubble(rng.uniform(.0015, .0035), 1.2) * rng.uniform(.1, .35)) for _ in range(7)]
    save(f"plop_{i + 1}", mix(int(.45 * R), items), .7)
n = 7 * R
items = [(rng.uniform(0, 7), bubble(np.exp(rng.normal(np.log(.0052), .42)), rng.uniform(.4, 2)) * np.exp(rng.normal(-1.1, .7))) for _ in range(520)]
x = mix(n + R, items)
bed = low(rng.standard_normal(n + R), 420) * .10 + band(rng.standard_normal(n + R), 1500, 5000) * .012
bed *= 1 + .4 * np.interp(np.arange(n + R), np.linspace(0, n + R, 40), rng.standard_normal(40))
x = x + bed
x[:R] = x[:R] * np.sqrt(np.linspace(0, 1, R)) + x[n:n + R] * np.sqrt(np.linspace(1, 0, R))      # 끝과 처음을 겹쳐 잇는다
save("simmer", low(x[:n], 6500), .7, True)
for i in range(3):
    l = rng.uniform(.65, .85)
    m = int(l * R)
    e = np.sin(np.linspace(0, np.pi, m))**1.6
    s = band(rng.standard_normal(m), 260, 1500) * e * .5
    items = [(0, s)] + [(np.clip(rng.normal(l / 2, l / 5), 0, l - .1), bubble(np.exp(rng.normal(np.log(.0045), .35)), 1.5) * rng.uniform(.05, .3)) for _ in range(26)]
    items.append((rng.uniform(.15, .4), band(load("wood_hit_02")[:int(.1 * R)] * np.exp(-np.linspace(0, 6, int(.1 * R))), 300, 2600) * .16))
    save(f"stir_{i + 1}", mix(m, items), .5)
items = [(np.clip(rng.beta(1.6, 2.2) * 1.3, 0, 1.3), bubble(np.exp(rng.normal(np.log(.004), .4)), 2) * rng.uniform(.1, .5)) for _ in range(120)]
m = int(1.5 * R)
save("ladle", mix(m, items + [(0, band(rng.standard_normal(m), 500, 3800) * np.interp(np.linspace(0, 1, m), [0, .1, .6, 1], [0, 1, .7, 0]) * .16)]), .6)
for i in range(3):         # 물통이 출렁이는 소리
    m = int(.7 * R)
    e = np.interp(np.linspace(0, 1, m), [0, .25, .5, 1], [0, 1, .35, 0])
    items = [(0, band(rng.standard_normal(m), 180, 1100) * e * .6)] + [(np.clip(rng.normal(.25, .12), 0, .6), bubble(np.exp(rng.normal(np.log(.007), .4)), 1.5) * rng.uniform(.1, .45)) for _ in range(22)]
    save(f"slosh_{i + 1}", mix(m, items), .5)
m = int(1.7 * R)              # 배에서 나는 꼬르륵 소리
t = np.arange(m) / R
f = 95 + 38 * np.sin(2 * np.pi * 1.3 * t + 1) + 45 * t + 12 * low(rng.standard_normal(m), 9) / .015
pulse = np.maximum(np.sin(2 * np.pi * np.cumsum(17 + 6 * np.sin(2 * np.pi * 1.9 * t)) / R), 0)**2
g = np.sin(2 * np.pi * np.cumsum(f) / R) + .5 * np.sin(4 * np.pi * np.cumsum(f) / R + .4)
e = np.interp(t, [0, .12, .5, .75, .95, 1.4, 1.7], [0, .8, 1, .25, .7, .45, 0])
save("growl", low(g * (.25 + pulse) * e + mix(m, [(rng.uniform(.1, 1.4), bubble(rng.uniform(.012, .022), 1.5) * .7) for _ in range(12)]), 750), .55)
m = int(.62 * R)               # 국물을 떠 마시는 소리
t = np.linspace(0, 1, m)
s = np.zeros(m)
z = rng.standard_normal(m)
for a in range(12):
    lo = 900 + 230 * a
    s += band(z, lo, lo + 500) * np.exp(-((t - .12 - a * .055) / .10)**2)
s *= .6 + .4 * low(rng.standard_normal(m), 40) / .03
gulp = mix(int(.95 * R), [(0, s / np.abs(s).max() * .5), (.70, low(bubble(.013, 3, .8), 900) * .5), (.76, low(bubble(.010, 3, .8), 900) * .35)])
save("sip", gulp, .5)
k = load("wood_hit_09")[:int(.4 * R)]
save("set_down", k * np.exp(-np.arange(len(k)) / R / .11), .7)
k = load("wood_hit_02")[:int(.2 * R)]
save("lay", low(k * np.exp(-np.arange(len(k)) / R / .035), 2600), .45)
q = load("wood_squeak_02")
save("creak", band(q[:int(1.1 * R)], 500, 6000), .35)
for i in range(3):                             # 상자 속에서 그릇끼리 부딪친다
    m = int(.42 * R)
    items = []
    for _ in range(rng.integers(2, 4)):
        f0, t = rng.uniform(1150, 1900), np.arange(int(.30 * R)) / R
        ring = sum(a * np.sin(2 * np.pi * f0 * k * t) * np.exp(-t * d) for k, a, d in ((1, 1, 26), (1.62, .7, 38), (2.41, .5, 55), (3.37, .35, 80)))
        items.append((rng.uniform(0, .11), ring * np.minimum(t / .0006, 1) * rng.uniform(.4, 1)))
    save(f"clink_{i + 1}", low(mix(m, items), 7000), .45)
