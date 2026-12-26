"""류트의 춤곡(lute_2)에 얹어 다 같이 부르는 노래. 말하는 목소리를 음절마다 가락의 높이와 길이에 맞춘다(WORLD).

tts python song.py    game/people/sounds/song_solo.ogg(이졸데가 먼저 한 번), song_all.ogg(둘째 번에 다 같이, 손뼉과 발 구르기)
말은 이 게임을 위해 지었다. 목소리는 Supertonic 3로 만든 것이라 게임 안에서 AI 목소리라고 알려야 한다.
"""
import json
import os
import subprocess
import sys

import numpy as np
import pyworld as pw
import soundfile as sf
from scipy.ndimage import gaussian_filter1d
from scipy.signal import butter, resample_poly, sosfilt

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../game/people/sounds")
sys.path.insert(0, HERE)
from lute import TUNES  # noqa: E402

SR = 44100
FRAME = 5.0                                       # 밀리초
# 마디마다 부르는 말. 음표 하나에 한 글자
WORDS = ["오늘하루", "참말", "길었지", "만은", "따뜻한불", "곁에는", "그대가있", "네", "잔을들어", "노래해", "밤이깊", "네", "내일일은", "내일의", "해가알", "지"]
# 목소리를 만들 때는 두 마디씩 자연스럽게 읽힌다: [글, 마디 수]
LINES = [("오늘 하루 참말 길었지만은.", 4), ("따뜻한 불 곁에는 그대가 있네.", 4), ("잔을 들어 노래해, 밤이 깊네.", 4), ("내일 일은 내일의 해가 알지.", 4)]
SINGERS = {"isolde": ("F1", .95), "gunter": ("M3", .96), "helga": ("F3", .97), "samir": ("M5", .98), "finn": ("M1", 1.03), "hagen": ("M4", .92)}


def notes():
    pace, bars = TUNES["lute_2"]
    beat = 60 / pace
    out, k = [], 0
    for line, _ in bars:
        t = k * beat * 3
        for note, long in line:
            out.append((t, note, long * beat))
            t += long * beat
        k += 1
    return out, beat * 3 * len(bars)


def syllables(sp, ap, f0, n):
    """소리의 크기와 빛깔이 바뀌는 곳을 n개의 음절로 나눈다. 길이가 고르게 나뉘는 쪽을 조금 더 좋아한다."""
    loud = np.log(sp[:, : sp.shape[1] // 2].mean(1) + 1e-12)
    loud = gaussian_filter1d(loud, 1.5)
    on = np.where(loud > loud.max() - 7)[0]
    a, b = on[0], on[-1] + 1
    mel = np.log(np.add.reduceat(sp, np.unique(np.geomspace(2, sp.shape[1] - 1, 28).astype(int)), axis=1) + 1e-12)
    flux = gaussian_filter1d(np.r_[0, np.abs(np.diff(mel, axis=0)).mean(1)], 1.5)
    rise = np.maximum(gaussian_filter1d(np.gradient(loud), 2), 0)
    dip = -(loud - gaussian_filter1d(loud, 14))
    norm = lambda x: x / (x[a:b].std() + 1e-9)
    edge = .6 * norm(flux) + 1.0 * norm(rise) + .7 * norm(dip)
    want = (b - a) / n
    best = np.full((n + 1, b - a + 1), -1e9)
    back = np.zeros((n + 1, b - a + 1), int)
    best[0, 0] = 0
    lo, hi = max(int(want * .4), 8), int(want * 2.0)
    for k in range(1, n + 1):
        for j in range(k * lo, b - a + 1):
            i = np.arange(max(0, j - hi), j - lo + 1)
            cost = best[k - 1, i] + (edge[min(a + j, len(edge) - 1)] if k < n else 0) - 2.2 * np.log((j - i) / want) ** 2
            m = cost.argmax()
            best[k, j], back[k, j] = cost[m], i[m]
    cut = [b - a]
    for k in range(n, 0, -1):
        cut.append(back[k, cut[-1]])
    return a + np.array(cut[::-1])


def sing(voice, pitch, rng, late=0.0, octave=-12):
    from supertonic import TTS
    tts = sing.tts = getattr(sing, "tts", None) or TTS()
    style = tts.get_voice_style(voice)
    tune, long = notes()
    total = int((long + 1.5) * 1000 / FRAME)
    whole = np.zeros(int(SR * (long + 2)))
    at = 0
    for text, _ in LINES:
        n = sum("가" <= c <= "힣" for c in text)
        w, _ = tts.synthesize(text, style, total_steps=20, speed=.80, lang="ko")
        w = np.squeeze(w).astype(np.float64)
        if tts.sample_rate != SR:
            w = resample_poly(w, SR, tts.sample_rate)
        w = np.interp(np.arange(0, len(w) - 1, pitch), np.arange(len(w)), w)
        f0, t = pw.harvest(w, SR, f0_floor=65, f0_ceil=600, frame_period=FRAME)
        sp, ap = pw.cheaptrick(w, f0, t, SR), pw.d4c(w, f0, t, SR)
        cut = syllables(sp, ap, f0, n)
        part = tune[at: at + n]
        at += n
        begin = part[0][0]
        end = part[-1][0] + part[-1][2]
        size = int((end - begin) * 1000 / FRAME)
        src, goal = np.zeros(size), np.zeros(size)
        for k, (when, note, dur) in enumerate(part):
            i0, i1 = int((when - begin) * 1000 / FRAME), min(int((when + dur - begin) * 1000 / FRAME), size)
            m, c0, c1 = i1 - i0, cut[k], cut[k + 1] - 1
            # 첫소리는 제 빠르기로 두고 가운데 홀소리를 늘인다
            lead, tail = min(int((c1 - c0) * .34), 20), min(int((c1 - c0) * .22), 14)
            held = int(m * (.80 if k == len(part) - 1 else 1))
            x = np.array([0, min(lead, held * .4), max(held - tail, held * .6), held])
            q = np.interp(np.arange(m), x, [c0, c0 + lead, c1 - tail, c1])
            src[i0:i1] = q
            hz = 220 * 2 ** ((note + octave) / 12)
            goal[i0:i1] = hz
        cents = gaussian_filter1d(np.log2(np.maximum(goal, 1)), 5)                  # 다음 음으로 미끄러진다
        time = np.arange(size) * FRAME / 1000
        since = np.concatenate([np.arange(min(int((p[0] + p[2] - begin) * 1000 / FRAME), size) - int((p[0] - begin) * 1000 / FRAME)) for p in part])[:size] * FRAME / 1000
        since = np.pad(since, (0, size - len(since)), mode="edge")
        shake = np.clip((since - .22) / .3, 0, 1) * .018 * np.sin(2 * np.pi * 5.3 * time + rng.uniform(0, 6))
        wander = gaussian_filter1d(rng.normal(0, 1, size), 25) * .035
        sung = 2 ** (cents + shake + wander)
        lo = np.floor(src).astype(int)
        hi = np.minimum(lo + 1, len(sp) - 1)
        f = (src - lo)[:, None]
        S = np.exp(np.log(sp[lo] + 1e-16) * (1 - f) + np.log(sp[hi] + 1e-16) * f)
        A = ap[lo] * (1 - f) + ap[hi] * f
        voiced = (f0[lo] > 0) | (f0[hi] > 0)
        # 늘인 홀소리는 끊기지 않게 울림을 이어 준다
        steady = (np.gradient(src) < .7)
        voiced |= steady & (gaussian_filter1d(voiced.astype(float), 6) > .3)
        y = pw.synthesize(np.where(voiced, sung, 0.), S.copy(order="C"), A.copy(order="C"), SR, FRAME)
        fade = np.minimum(1, np.minimum(np.arange(len(y)) / 400, (len(y) - np.arange(len(y))) / 3000))
        i = int(SR * (begin + late))
        y = y * fade / (np.abs(y).max() + 1e-9)
        whole[i:i + len(y)] += y[: len(whole) - i]
    return whole


def clap(rng, bright=1.0):
    """손바닥이 부딪는 짧은 소리. 여럿이라 조금씩 어긋난다."""
    n = int(SR * .16)
    x = rng.normal(0, 1, n)
    f = rng.uniform(900, 1500) * bright
    x = sosfilt(butter(2, [f * .75, f * 1.7], "band", fs=SR, output="sos"), x)
    t = np.arange(n) / SR
    env = np.exp(-t / .011) + .22 * np.exp(-t / .045)
    return x * env / np.abs(x * env).max()


def room(x):
    wet = np.zeros_like(x)
    for d, g in ((.017, .24), (.029, .20), (.043, .15), (.061, .11), (.089, .08), (.127, .05)):
        k = int(SR * d)
        wet[k:] += x[:-k] * g
    return x + sosfilt(butter(1, 3500, "low", fs=SR, output="sos"), wet)


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    sf.write(f"/tmp/{name}.wav", x, SR)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"/tmp/{name}.wav", "-af", "highpass=f=80", "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], check=True)
    print(name, round(len(x) / SR, 1), "초", os.path.getsize(f"{OUT}/{name}.ogg") // 1024, "KB")


def mouths():
    """음표마다의 입 모양. voice.py의 대사와 같은 꼴로 적는다: 앞의 한 번은 이졸데만, 뒤의 한 번은 다 같이."""
    vowels = {**dict.fromkeys((0, 2), "a"), **dict.fromkeys((1, 3, 4, 5, 6, 7), "e"), **dict.fromkeys((8, 9, 11, 12, 13, 14, 16, 17), "o"), **dict.fromkeys((10, 15, 18, 19, 20), "i")}
    tune, long = notes()
    text = "".join(WORDS)
    shape, much = [], []
    for i in range(int(long * 2 * 30)):
        t = (i / 30) % long
        k = max(j for j, n in enumerate(tune) if n[0] <= t + 1e-6)
        part = (t - tune[k][0]) / tune[k][2]
        shape.append(vowels[(ord(text[k]) - 0xAC00) // 28 % 21])
        much.append(str(int(round(8 * min(1, part * 5 + .1) * min(1, (1 - part) * 4 + .15)))))
    with open(f"{OUT}/song.json", "w") as f:
        json.dump({"shape": "".join(shape), "open": "".join(much), "turn": round(long, 3)}, f)


def main():
    mouths()
    rng = np.random.default_rng(11)
    _, long = notes()
    voices = {who: sing(v, p, rng, late=0 if who == "isolde" else rng.uniform(.0, .035)) for who, (v, p) in SINGERS.items()}
    for who, y in voices.items():
        sf.write(f"/tmp/sing_{who}.wav", y, SR)
    save("song_solo", room(voices["isolde"]), .8)
    both = np.zeros(int(SR * (long * 2 + 3)))
    k = int(SR * long)
    size = len(voices["isolde"])
    for who, y in voices.items():
        both[k:k + size] += y[: len(both) - k] * (.75 if who == "isolde" else .55)
    beat = 60 / TUNES["lute_2"][0]
    for b in range(16):
        for step in (1, 2):                       # 셋에 둘째와 셋째 박에 손뼉
            for _ in range(5):
                i = int(SR * (long + (b * 3 + step) * beat + rng.normal(.004, .013)))
                c = clap(rng, rng.uniform(.8, 1.25)) * rng.uniform(.07, .15)
                both[i:i + len(c)] += c
        i = int(SR * (long + b * 3 * beat))
        t = np.arange(int(SR * .25)) / SR
        both[i:i + len(t)] += .5 * np.sin(2 * np.pi * (62 * t - 40 * t ** 2)) * np.exp(-t / .055)      # 첫 박에 발을 구른다
    save("song_all", room(both), .8)


if __name__ == "__main__":
    mouths() if sys.argv[1:] == ["mouths"] else main()
