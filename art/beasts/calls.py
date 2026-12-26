"""동물의 소리. BigSoundBank(CC0)의 녹음에서 소리가 나는 토막을 찾아 자르고, 잡음을 덜고, 크기를 맞춘다.

gv calls.py <내려받은 폴더> [list]      game/beasts/sounds/*.ogg    (받은 파일은 <번호>.ogg, 주소는 art/CREDITS.md)
"""
import os
import subprocess
import sys

import numpy as np
from scipy.ndimage import uniform_filter1d
from scipy.signal import butter, istft, sosfiltfilt, stft

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../game/beasts/sounds")
R = 44100
# 이름: (녹음, 토막의 수, 토막의 길이 범위(초), 토막을 나누는 조용함(초), 낮은 소리를 자르는 곳(Hz))
CUT = {
    "crow": ("0104", 1, (1.2, 5), .35, 150), "crow_far": ("0440", 1, (1, 3), .4, 150), "cluck": ("0978", 5, (.12, 1.6), .16, 220), "lay": ("0975", 2, (1.5, 5), .5, 220),
    "squawk": ("1040", 2, (.5, 3), .3, 220), "worry": ("1039", 2, (.6, 3), .3, 220), "cheep": ("0672", 5, (.10, 1.4), .12, 900),
    "snort": ("0285 0286 0287", 3, (.2, 1), .5, 60), "graze": ("0986", 3, (.8, 2.6), .12, 120), "nicker": ("1212 1214", 2, (.6, 2), .5, 90), "neigh": ("0859", 2, (.8, 2.4), .4, 120),
    "bark": ("2954 2352", 4, (.12, .9), .10, 120), "whine": ("1544", 2, (.3, 1.6), .15, 250), "meow": ("0658", 6, (.35, 2.2), .25, 200), "purr": ("0436", 1, (3, 6), 9, 30),
    "bell": ("3617", 1, (1.2, 6), .6, 150),
}
LOUD = {"purr": .10, "graze": .07, "cheep": .10, "snort": .12}


def load(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(float)


def clean(x, low):
    """바닥에 깔린 소음을 덜어 낸다. 가장 조용한 때의 소리를 소음으로 본다."""
    x = sosfiltfilt(butter(4, low, "high", fs=R, output="sos"), x)
    if len(x) < R:
        return x
    f, t, S = stft(x, R, nperseg=1024)
    m = np.abs(S)
    floor = np.percentile(m, 12, 1)[:, None] * 1.9
    gain = np.clip(1 - (floor / np.maximum(m, 1e-9)) ** 2, .06, 1)
    gain = uniform_filter1d(uniform_filter1d(gain, 3, axis=0), 3, axis=1)
    return istft(S * gain, R, nperseg=1024)[1][:len(x)]


def pieces(x, span, quiet):
    e = np.sqrt(np.maximum(uniform_filter1d(x * x, int(.02 * R)), 0))[::441]
    on = e > max(np.percentile(e, 97) * .11, 1e-4)
    out, start, gap = [], None, 0
    for i, k in enumerate(np.r_[on, np.zeros(int(quiet * 100) + 2, bool)]):
        if k:
            start = i if start is None else start
            gap = 0
        elif start is not None:
            gap += 1
            if gap > quiet * 100:
                out.append((start, i - gap + 1))
                start = None
    out = [(a, min(b, a + int(span[1] * 100))) for a, b in out if b - a >= span[0] * 100]
    return sorted(out, key=lambda p: -np.sqrt(np.mean(e[p[0]:p[1]] ** 2)))


def save(x, name):
    peak = LOUD.get(name.rstrip("_0123456789"), .16)
    x = x / max(np.sqrt(np.mean(x * x)), 1e-6) * peak
    k = np.abs(x).max()
    x = np.tanh(x / max(k, .9) * 1.0) if k > .9 else x
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name + ".ogg")], input=x.astype(np.float32).tobytes(), check=True)


def main(src):
    os.makedirs(OUT, exist_ok=True)
    for name, (files, count, span, quiet, low) in CUT.items():
        files = files.split()
        found = []
        for f in files:
            x = clean(load(os.path.join(src, f + ".ogg")), low)
            if name == "purr":                 # 끝과 처음을 이어 되풀이해 튼다
                n, m = int(5 * R), int(.5 * R)
                w = np.linspace(0, 1, m)
                y = x[R:R + n].copy()
                y[:m] = y[:m] * w + x[R + n:R + n + m] * (1 - w)
                save(y, "purr")
                print("purr", 5.0)
                break
            for a, b in pieces(x, span, quiet)[:max(1, -(-count // len(files)))]:
                y = x[max(0, a * 441 - 700):b * 441 + 2600].copy()
                y[:400] *= np.linspace(0, 1, 400)
                y[-2200:] *= np.linspace(1, 0, 2200) ** 1.5
                found.append((f, y))
        for i, (f, y) in enumerate(found[:count]):
            save(y, name if count == 1 else f"{name}_{i + 1}")
            F = np.abs(np.fft.rfft(y))
            print(name, i + 1, f, round(len(y) / R, 2), "초", "가장 센 높이", int(np.fft.rfftfreq(len(y), 1 / R)[F.argmax()]), "Hz")


if __name__ == "__main__":
    main(sys.argv[1])
