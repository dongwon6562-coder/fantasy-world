"""축제의 춤곡과 소리. 가락은 이 게임을 위해 지었고, 소리는 모두 계산해서 만든다.

tts python music.py    game/events/sounds/dance.ogg, stamp.ogg, bell.ogg과 game/events/dance.json(박자)
류트는 art/people/lute.py의 줄 뜯는 소리, 피리는 숨소리를 섞은 배음, 북은 가죽의 울림이다.
춤은 서른두 박을 한 마디로 짠다: 열여섯 박은 돌고, 네 박씩 불가로 모였다 물러난다(game/events/feast.gd).
"""
import json
import os
import subprocess
import sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfilt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, f"{HERE}/../people")
from lute import SR as LUTE_SR, pluck  # noqa: E402
from song import SR, clap, room  # noqa: E402

OUT = f"{HERE}/../../game/events/sounds"
PACE = 116
BEAT = 60 / PACE
LEAD = 8                                         # 북이 먼저 치는 박
D, E, Fs, G, A, B, C, D2, E2 = 5, 7, 9, 10, 12, 14, 15, 17, 19      # 라(220Hz)에서 센 반음
# 마디마다 [(음, 길이)]와 낮은 줄
PART = {
    "A": [([(A, 1), (D2, 1), (D2, .5), (E2, .5), (D2, 1)], D - 12), ([(C, 1), (B, 1), (A, 2)], C - 12), ([(G, 1), (A, .5), (B, .5), (C, 1), (B, 1)], G - 24), ([(A, 1), (Fs, 1), (D, 2)], D - 12),
          ([(A, 1), (D2, 1), (D2, .5), (E2, .5), (D2, 1)], D - 12), ([(C, 1), (E2, 1), (D2, 2)], C - 12), ([(C, .5), (B, .5), (A, 1), (G, 1), (E, 1)], C - 12), ([(Fs, 1), (E, 1), (D, 2)], D - 12)],
    "B": [([(D, .5), (E, .5), (Fs, 1), (A, 1), (Fs, 1)], D - 12), ([(G, 1), (B, 1), (A, 2)], G - 24), ([(A, .5), (B, .5), (C, 1), (B, 1), (A, 1)], A - 24), ([(G, 1), (Fs, 1), (E, 2)], A - 24),
          ([(D2, 1), (D2, 1), (E2, 1), (D2, 1)], D - 12), ([(C, 1), (B, 1), (A, 2)], C - 12), ([(G, 1), (A, 1), (Fs, 1), (E, 1)], G - 24), ([(D, 1), (D, 1), (D, 2)], D - 12)],
}
SHAPE = [("A", 0), ("A", 1), ("B", 1), ("B", 2), ("A", 2), ("B", 3)]        # 뒤로 갈수록 여럿이 어울린다


def blow(f, long, power, rng):
    """피리 한 음. 배음은 적고 숨소리가 섞이며, 길게 부는 음은 떨린다."""
    n = int(SR * (long + .06))
    t = np.arange(n) / SR
    shake = np.clip((t - .18) / .25, 0, 1) * .006 * np.sin(2 * np.pi * 5.4 * t + rng.uniform(0, 6))
    scoop = -.018 * np.exp(-t / .025)
    phase = 2 * np.pi * np.cumsum(f * (1 + shake + scoop)) / SR
    x = np.sin(phase) + .34 * np.sin(2 * phase + .4) + .13 * np.sin(3 * phase + 1) + .05 * np.sin(4 * phase)
    air = sosfilt(butter(2, [f * .9, min(f * 3.2, 16000)], "band", fs=SR, output="sos"), rng.normal(0, 1, n))
    x += air * (.10 + .30 * np.exp(-t / .03))
    env = np.minimum(t / .035, 1) * np.minimum((n - np.arange(n)) / (SR * .06), 1) * (1 - .22 * np.clip(t / .5, 0, 1))
    return x * env * power


def skin(rng, base, power, long=.16, snap=.35):
    """가죽 북. 치는 순간 음이 살짝 높았다 내려온다."""
    n = int(SR * .5)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k, m, l in ((1, 1, 1), (1.59, .45, .6), (2.14, .30, .45), (2.65, .15, .3)):
        x += m * np.sin(2 * np.pi * base * k * (t + .012 * (1 - np.exp(-t / .03)))) * np.exp(-t / (long * l))
    hit = sosfilt(butter(2, [300, 3400], "band", fs=SR, output="sos"), rng.normal(0, 1, n)) * np.exp(-t / .008)
    return (x + hit * snap) * power


def dance():
    rng = np.random.default_rng(21)
    total = LEAD + 32 * len(SHAPE)
    whole = np.zeros(int(SR * (total * BEAT + 3)))

    def put(at, s, wobble=.006):
        i = int(SR * max(0, at + rng.normal(0, wobble)))
        whole[i:i + len(s)] += s[: len(whole) - i]

    def string(at, note, long, power, bright=.55):
        put(at, resample_poly(pluck(220 * 2 ** (note / 12), long, power, rng, bright), SR, LUTE_SR))
    for b in range(total):                       # 북: 첫 박은 깊게, 둘째와 넷째 박은 가볍게, 사이사이 잔가락
        at = b * BEAT
        part = b % 4
        put(at, skin(rng, 82 if part in (0, 2) else 138, (.62, .26, .46, .30)[part], .17 if part in (0, 2) else .07))
        if b >= 4 and part in (1, 3):
            put(at + BEAT / 2, skin(rng, 150, .15, .05, .6))
        if part == 3 and (b // 4) % 4 == 3:
            put(at + BEAT * .75, skin(rng, 120, .22, .06))
    for p, (name, full) in enumerate(SHAPE):
        for b, (line, low) in enumerate(PART[name]):
            start = (LEAD + p * 32 + b * 4) * BEAT
            string(start, low, 2.0, .50, .4)
            string(start + 2 * BEAT, low + 7, 1.4, .34, .4)
            third = 4 if low % 12 in (D % 12, C % 12, G % 12) else 3
            for k in (1, 3):                     # 둘째, 넷째 박에 화음을 쓸어내린다
                for j, up in enumerate((12, 12 + third, 19)):
                    string(start + k * BEAT + .012 * j, low + up, .9, .17, .6)
            t = start
            for note, long in line:
                string(t, note, min(1.8, long * BEAT + .7), .36 * rng.uniform(.85, 1.1), .65)
                if full:
                    if long >= 1 and rng.random() < .35:      # 앞에 붙는 꾸밈음
                        put(t - .055, blow(220 * 2 ** ((note + 14) / 12), .045, .10, rng))
                    put(t + .008, blow(220 * 2 ** ((note + 12) / 12), long * BEAT * .92, .185, rng), .004)
                    if full >= 3 and long >= 1:               # 마지막에는 한 옥타브 아래에서 받친다
                        put(t + .01, blow(220 * 2 ** (note / 12), long * BEAT * .9, .09, rng), .004)
                t += long * BEAT
        for b in range(32):                      # 불가로 모일 때 손뼉과 발 구르기
            at = (LEAD + p * 32 + b) * BEAT
            if b >= 16 and full:
                for _ in range(6):
                    put(at + (0 if b % 2 else BEAT * 0), clap(rng, rng.uniform(.8, 1.25)) * rng.uniform(.03, .075) * (1.4 if b % 2 else .7), .014)
            if b in (16, 24) and full:
                put(at, skin(rng, 60, .6, .12, .2))
    sound = room(whole)
    save("dance", sound, .82)
    os.makedirs(OUT, exist_ok=True)
    json.dump({"beat": round(BEAT, 5), "lead": round(LEAD * BEAT, 4), "count": 32 * len(SHAPE)}, open(f"{OUT}/../dance.json", "w"))


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    sf.write(f"/tmp/{name}.wav", x, SR)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"/tmp/{name}.wav", "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], check=True)
    print(name, round(len(x) / SR, 1), "초", os.path.getsize(f"{OUT}/{name}.ogg") // 1024, "KB")


def stamp():
    """돌바닥을 구르는 발."""
    rng = np.random.default_rng(4)
    x = skin(rng, 74, .8, .06, .5)[: int(SR * .3)]
    x[: int(SR * .16)] += clap(rng, .55)[: int(SR * .16)] * .35
    save("stamp", room(np.pad(x, (0, 6000))), .8)


def bell():
    """종탑의 종. 습격을 알릴 때 거듭 친다."""
    n = int(SR * 4.5)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k, m, l in ((.5, .55, 3.2), (1, 1, 2.2), (1.19, .65, 1.5), (1.5, .4, 1.2), (2.0, .6, 1.0), (2.52, .3, .6), (2.99, .25, .5), (4.1, .2, .3), (5.4, .12, .2)):
        x += m * np.sin(2 * np.pi * 392 * k * t + k) * np.exp(-t / l) * (1 + .12 * np.sin(2 * np.pi * (1.3 + k * .4) * t))
    rng = np.random.default_rng(8)
    x += sosfilt(butter(2, [900, 6000], "band", fs=SR, output="sos"), rng.normal(0, 1, n)) * np.exp(-t / .012) * .5
    save("bell", room(x * np.minimum(t / .001, 1)), .85)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    dance()
    stamp()
    bell()
