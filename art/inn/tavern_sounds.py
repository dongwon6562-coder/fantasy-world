"""주점의 짧은 소리. tts python tavern_sounds.py    game/inn/sounds/clap.ogg(플레이어의 손뼉), toast_1~3.ogg(나무 잔이 부딪는 소리)"""
import os
import subprocess
import sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, f"{HERE}/../people")
from song import SR, clap, room  # noqa: E402

OUT = f"{HERE}/../../game/inn/sounds"


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    sf.write(f"/tmp/{name}.wav", x, SR)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"/tmp/{name}.wav", "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], check=True)


def knock(rng, base):
    """속이 찬 나무 잔 둘이 맞부딪는다. 나무의 울림 몇 개와 출렁이는 맥주."""
    t = np.arange(int(SR * .4)) / SR
    x = np.zeros_like(t)
    for hit, late in ((1, 0), (.6, .012)):
        at = np.maximum(t - late, 0)
        for k, much, long in ((1, 1, .035), (1.72, .7, .024), (2.9, .45, .014), (4.6, .25, .008)):
            x += hit * much * np.sin(2 * np.pi * base * k * (1 + .02 * hit) * at) * np.exp(-at / long) * (t >= late)
    x += sosfilt(butter(2, [600, 5200], "band", fs=SR, output="sos"), rng.normal(0, 1, len(t))) * np.exp(-t / .006) * .8
    wash = sosfilt(butter(2, [350, 1800], "band", fs=SR, output="sos"), rng.normal(0, 1, len(t)))
    return x + wash * .10 * np.sin(np.pi * np.clip(t / .3, 0, 1)) ** 2


rng = np.random.default_rng(5)
save("clap", room(np.pad(clap(rng) + .6 * np.roll(clap(rng, 1.2), 60), (0, 6000))), .8)
for i, f in enumerate((385, 430, 350)):
    save(f"toast_{i + 1}", room(np.pad(knock(rng, f), (0, 6000))), .75)
