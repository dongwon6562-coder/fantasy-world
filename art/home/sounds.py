"""방을 꾸밀 때 나는 소리. 나무 소리는 녹음(100 CC0 metal and wood SFX, OpenGameArt)을 다듬고, 천 소리는 식으로 만든다.

/root/gv/bin/python sounds.py <녹음 폴더>      game/home/sounds/*.ogg
"""
import os
import subprocess
import sys

import numpy as np
from scipy.signal import butter, sosfilt

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../game/home/sounds")
WOOD, R = sys.argv[1], 44100
rng = np.random.default_rng(12)


def cut(x, kind, f):
    return sosfilt(butter(2, f, kind, fs=R, output="sos"), x)


def load(name, seconds, decay):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{WOOD}/{name}.ogg", "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float)
    x = x[max(0, np.argmax(np.abs(x) > .08 * np.abs(x).max()) - 60):][:int(seconds * R)] / np.abs(x).max()
    return x * np.exp(-np.arange(len(x)) / R / decay)


def rustle(seconds, bumps, lo, hi):
    """천이 스치고 접히는 소리: 몇 번 부푸는 바람 같은 소리에 잔 주름 소리를 얹는다."""
    n = int(seconds * R)
    t = np.arange(n) / R
    e = sum(rng.uniform(.4, 1) * np.exp(-((t - c) / w)**2) for c, w in bumps)
    z = cut(rng.standard_normal(n), "band", [lo, hi])
    crease = np.zeros(n)
    k = rng.integers(0, n, int(seconds * 260))
    crease[k] = rng.standard_normal(len(k)) * e[k]
    return z * e + cut(crease, "band", [1800, 9000]) * 2.2


def save(name, x, peak):
    x = np.array(x) / np.abs(x).max() * peak
    n = int(.03 * R)
    x[-n:] *= np.linspace(1, 0, n)
    x[:60] *= np.linspace(0, 1, 60)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/{name}.ogg"], input=x.astype(np.float32).tobytes(), check=True)
    open(f"{OUT}/{name}.ogg.import", "w").write('[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[deps]\n\nsource_file="res://home/sounds/%s.ogg"\n\n[params]\n\nloop=false\nloop_offset=0\nbpm=0\nbeat_count=0\nbar_beats=4\n' % name)
    print(name, round(len(x) / R, 2))


def mix(seconds, *items):
    x = np.zeros(int(seconds * R))
    for at, y in items:
        i = int(at * R)
        y = y[:len(x) - i]
        x[i:i + len(y)] += y
    return x


os.makedirs(OUT, exist_ok=True)
save("cloth", rustle(.75, [(.12, .06), (.30, .09), (.52, .10)], 500, 4200), .5)
save("thud", mix(.55, (0, cut(load("wood_hit_07", .4, .09), "low", 1500)), (.012, load("wood_hit_04", .4, .05) * .35), (.09, load("wood_hit_02", .3, .04) * .16)), .8)
save("set", cut(load("wood_hit_09", .3, .05), "low", 3200), .55)
save("lift", mix(.6, (0, load("wood_squeak_01", .45, .3) * .25), (.02, rustle(.5, [(.15, .09)], 300, 1800) * .5)), .5)
save("knock", mix(.4, (0, load("wood_hit_05", .3, .035)), (.11, load("wood_hit_05", .25, .03) * .5)), .5)
q = load("wood_squeak_02", .8, .6)
save("lid", mix(1.1, (0, cut(q, "band", [400, 4500]) * .5), (.62, cut(load("wood_close_02", .45, .12), "low", 2600))), .6)
