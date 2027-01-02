"""대사를 소리로 만들고, 입 모양을 맞출 정보를 함께 적는다. Supertonic 3(OpenRAIL-M)을 쓴다.

python voice.py <대사.json> <목소리 이름> <소리를 둘 폴더>
환경 변수 PITCH(높낮이, 1이 그대로)와 SPEED(빠르기)로 같은 목소리를 사람마다 조금씩 다르게 한다.
사용 조건에 따라 게임 안에서 AI로 만든 목소리임을 알려야 한다.
"""
import json
import os
import subprocess
import sys
import numpy as np
import soundfile as sf
from supertonic import TTS

LINES, VOICE, OUT = sys.argv[1:4]
PITCH, SPEED = float(os.environ.get("PITCH", 1)), float(os.environ.get("SPEED", 1))
RATE = 30   # 입 모양을 1초에 몇 번 적을지
VOWELS = {**dict.fromkeys((0, 2), "a"), **dict.fromkeys((1, 3, 4, 5, 6, 7), "e"), **dict.fromkeys((8, 9, 11, 12, 13, 14, 16, 17), "o"), **dict.fromkeys((10, 15, 18, 19, 20), "i")}
tts = TTS(); style = tts.get_voice_style(VOICE); rate = tts.sample_rate
MOUTHS = f"{OUT}/{os.path.splitext(os.path.basename(LINES))[0]}_mouth.json"; track = json.load(open(MOUTHS)) if os.path.exists(MOUTHS) else {}   # 이미 만든 대사는 그대로 둔다


def mouth(text, w):
    """소리 크기를 따라 음절을 나눠, 때마다 (입 모양, 벌린 정도 0~9)를 적는다."""
    n = int(len(w) / rate * RATE) + 1; hop = rate // RATE
    loud = np.array([np.sqrt((w[i * hop:(i + 1) * hop + 1] ** 2).mean() + 1e-12) for i in range(n)]); level = np.clip(loud / np.percentile(loud, 92), 0, 1)
    syl = [c for c in text if "가" <= c <= "힣"]; voiced = np.cumsum(level > .12); where = (voiced - 1) / max(voiced[-1], 1) * len(syl)
    shape, amount = "", ""
    for i in range(n):
        k = int(np.clip(where[i], 0, len(syl) - 1)); code = ord(syl[k]) - 0xAC00; first, vowel, last = code // 588, code // 28 % 21, code % 28; part = where[i] % 1
        shut = (first in (6, 7, 8, 14, 17) and part < .28) or (last in (16, 17, 18, 26) and part > .72)   # ㅁㅂㅃㅍ, 받침 ㅁㅂㅍ은 입을 다문다
        shape += VOWELS[vowel]; amount += str(0 if shut else int(round(level[i] ** .7 * 9)))
    return shape, amount


for name, texts in json.load(open(LINES, encoding="utf-8")).items():
    for i, text in enumerate(texts):
        if f"{name}_{i}" in track:
            continue
        if text == "(웃음)":              # 소리로만 웃는다
            say, text = "<laugh>", "하하하하"
        else:
            say = text
        w, _ = tts.synthesize(say, style, total_steps=20, speed=SPEED / PITCH, lang="ko"); w = np.squeeze(w)
        if PITCH != 1: w = np.interp(np.arange(0, len(w) - 1, PITCH), np.arange(len(w)), w)
        on = np.where(np.abs(w) > .012)[0]; w = w[max(on[0] - rate // 25, 0):on[-1] + rate // 6]; w = w / np.abs(w).max() * .82
        key = f"{name}_{i}"; sf.write(f"/tmp/{os.getpid()}_{key}.wav", w, rate)
        # 골목에서 들리는 작은 울림을 얹는다
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"/tmp/{os.getpid()}_{key}.wav", "-af", "highpass=f=70,aecho=0.9:0.5:23|41|67:0.10|0.07|0.05,equalizer=f=220:t=q:w=1:g=1.5", "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/{key}.ogg"], check=True)
        shape, amount = mouth(text, w); track[key] = {"shape": shape, "open": amount}; json.dump(track, open(MOUTHS, "w"), indent="\t"); print(key, round(len(w) / rate, 2), "s")
