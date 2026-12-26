"""칼과 방패, 고블린과 돌트롤의 소리를 만든다. 짐승의 목청은 Supertonic 3의 목소리를 비틀고 으르렁거림을 얹은 것이다.

/root/tts/v/bin/python art/guild/sounds.py   -> game/guild/sounds, game/beasts/sounds
"""
import os
import subprocess
import numpy as np
from scipy.signal import butter, resample_poly, sosfilt

SR = 44100; HERE = os.path.dirname(os.path.abspath(__file__)); G = f"{HERE}/../../game"; rng = np.random.default_rng(12)
T = lambda s: np.arange(int(s * SR)) / SR
band = lambda x, lo, hi: sosfilt(butter(2, [lo, min(hi, SR * .49)], "band", fs=SR, output="sos"), x)
low = lambda x, hi: sosfilt(butter(2, hi, "low", fs=SR, output="sos"), x)
noise = lambda s, lo, hi: (lambda x: x / x.std() * .3)(band(rng.standard_normal(int(s * SR)), lo, hi))


def save(path, x, peak=.85):
    x = np.r_[x, np.zeros(400)]; n = 200; x[-1200:] *= np.linspace(1, 0, 1200); x = x / np.abs(x).max() * peak; x[:n] *= np.linspace(0, 1, n)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", f"{G}/{path}.ogg"], input=x.astype(np.float32).tobytes(), check=True)


def ring(sec, notes, fall):
    t = T(sec); return sum(a * np.sin(2 * np.pi * f * t * (1 + .0006 * np.sin(2 * np.pi * 5 * t)) + p) * np.exp(-t * fall * (f / notes[0][0]) ** .7) for (f, a), p in zip(notes, rng.uniform(0, 6, len(notes))))


def pad(x, n): return np.r_[x, np.zeros(max(0, n - len(x)))][:n]


def mix(*parts):
    n = max(int(at * SR) + len(x) for x, at, _ in parts); o = np.zeros(n)
    for x, at, a in parts: i = int(at * SR); o[i:i + len(x)] += x * a
    return o


for i in range(3):       # 허공을 가르는 소리
    t = T(.34); p = t / .34; mid = 500 + 1500 * np.exp(-((p - .5) / .2) ** 2) * (1 + .15 * i); x = rng.standard_normal(len(t)); y = np.zeros(len(t))
    for a, b in ((350, 900), (900, 2000), (2000, 4500)): y += band(x, a, b) * np.exp(-((np.sqrt(a * b) - mid) / (mid * .7)) ** 2)
    save(f"guild/sounds/swing_{i + 1}", y * np.exp(-((p - .48) / .20) ** 2), .5)
for i in range(3):       # 살에 박힘
    t = T(.32); f = 78 + 12 * i; save(f"guild/sounds/cut_{i + 1}", mix((np.sin(2 * np.pi * f * t * (1 + .7 * np.exp(-t * 45))) * np.exp(-t * 21), 0, 1), (noise(.16, 250, 1600) * np.exp(-T(.16) * 34), 0, 1.6), (noise(.10, 2200, 6500) * np.exp(-T(.10) * 50), .004, .8)))
for i in range(3):       # 방패로 막음: 나무통 울림과 쇠테
    k = 1 + .07 * i; save(f"guild/sounds/block_{i + 1}", mix((ring(.4, [(128 * k, 1), (211 * k, .7), (344 * k, .45), (530 * k, .3)], 17), 0, 1), (noise(.08, 700, 4000) * np.exp(-T(.08) * 60), 0, 1.8), (ring(.7, [(1130 * k, .22), (1870 * k, .16), (2950 * k, .11), (4420 * k, .07)], 9), 0, .55)))
for i in range(2):       # 쇠와 쇠, 쇠와 돌
    k = 1 + .09 * i; save(f"guild/sounds/clang_{i + 1}", mix((ring(1.1, [(1480 * k, .5), (2390 * k, .42), (3720 * k, .3), (5210 * k, .22), (7100 * k, .12)], 6), 0, 1), (noise(.05, 1500, 9000) * np.exp(-T(.05) * 90), 0, 2.)))
save("guild/sounds/parry", mix((ring(1.5, [(1210, .6), (1822, .5), (2740, .4), (4130, .25), (6020, .14)], 4), 0, 1), (ring(.4, [(140, 1), (232, .6)], 16), 0, 1.1), (noise(.06, 1200, 9000) * np.exp(-T(.06) * 70), 0, 2.2)))
t = T(.55); save("guild/sounds/draw", mix((noise(.42, 2200, 8000) * (T(.42) / .42) ** 1.5, 0, .9), (ring(.8, [(2310, .4), (3560, .3), (5400, .2)], 7), .36, .8)), .5)
t = T(.40); save("guild/sounds/sheathe", mix((noise(.34, 1200, 5000) * np.exp(-T(.34) * 5), 0, .9), (ring(.2, [(180, 1), (420, .5)], 30), .33, .9)), .5)
save("guild/sounds/slam", mix((np.sin(2 * np.pi * 42 * T(.9) * (1 + .8 * np.exp(-T(.9) * 22))) * np.exp(-T(.9) * 6), 0, 1.4), (noise(.5, 90, 900) * np.exp(-T(.5) * 11), 0, 1.6), (noise(1.1, 500, 3500) * np.exp(-T(1.1) * 5), .03, .35)), .95)

from supertonic import TTS
tts = TTS(); R = tts.sample_rate


def say(text, voice, pitch, speed):
    w = np.squeeze(tts.synthesize(text, tts.get_voice_style(voice), total_steps=16, speed=float(np.clip(speed / pitch, .7, 2)), lang="ko")[0]); on = np.where(np.abs(w) > .015)[0]; w = w[on[0]:on[-1] + 1]
    w = resample_poly(w, SR // 100, R // 100); w = np.interp(np.arange(0, len(w) - 1, pitch), np.arange(len(w)), w); return w / np.abs(w).max()


def beast(w, rough, growl, wet=.12, sub=0.):
    """목청을 거칠게: 낮은 떨림으로 끊고, 한껏 눌러 찌그러뜨리고, 숨을 섞는다."""
    t = np.arange(len(w)) / SR; env = low(np.abs(w), 18); env = env / env.max(); buzz = .5 + .5 * np.sign(np.sin(2 * np.pi * np.cumsum(rough * (1 + .25 * low(rng.standard_normal(len(w)), 9) * 30)) / SR)); buzz = low(buzz, 900)
    x = w * (1 - growl + growl * 1.7 * buzz); x = np.tanh(x * 3.2) + band(rng.standard_normal(len(w)), 700, 4200) * env * .16
    if sub: x += sub * np.interp(np.arange(len(w)) * .5, np.arange(len(w)), np.tanh(w * 2)) * env
    o = np.r_[x, np.zeros(int(.35 * SR))]
    for d, a in ((.021, 1), (.037, .7), (.071, .5), (.113, .35), (.19, .2)): i = int(d * SR); o[i:i + len(x)] += x * a * wet
    return o


GOBLIN = [("goblin_shriek", "끼야아악! 까즈락!", "F3", 1.50, 1.0, 62, .55), ("goblin_bark_1", "그락! 카즈!", "M3", 1.45, 1.1, 55, .6), ("goblin_bark_2", "크르, 나그쉬!", "M1", 1.55, 1.1, 58, .6), ("goblin_bark_3", "키익! 자그락!", "M3", 1.6, 1.2, 66, .55), ("goblin_laugh", "키히히힉, 키히힉!", "M1", 1.65, 1.2, 48, .35),
          ("goblin_hurt_1", "끄악!", "M3", 1.6, 1.0, 70, .5), ("goblin_hurt_2", "캬악!", "M1", 1.7, 1.0, 74, .5), ("goblin_die", "끄으으어억.", "M3", 1.35, .75, 44, .6), ("goblin_flee", "끼이익! 끼익! 끼이익!", "M1", 1.8, 1.3, 80, .4), ("goblin_mutter_1", "그르 나즈, 부르크 타쉬.", "M3", 1.35, .95, 40, .45), ("goblin_mutter_2", "카즈 무르, 헤헤, 고르나.", "M1", 1.4, .95, 42, .45)]
TROLL = [("troll_roar", "으와아아아아악!", "M2", .52, .62, 31, .7), ("troll_grunt_1", "으어억. 무어.", "M2", .55, .8, 27, .6), ("troll_grunt_2", "그어어, 후.", "M4", .54, .8, 26, .6), ("troll_grunt_3", "흐어업!", "M2", .58, .9, 30, .6), ("troll_hurt", "크어어억!", "M4", .56, .8, 34, .65), ("troll_die", "으어어어어, 어어.", "M2", .46, .55, 24, .7)]
for name, text, voice, pitch, speed, rough, growl in GOBLIN: save(f"beasts/sounds/{name}", beast(say(text, voice, pitch, speed), rough, growl), .8)
for name, text, voice, pitch, speed, rough, growl in TROLL: save(f"beasts/sounds/{name}", low(beast(say(text, voice, pitch, speed), rough, growl, .2, .8), 5200), .92)
for i in range(3): save(f"beasts/sounds/troll_step_{i + 1}", mix((np.sin(2 * np.pi * (46 + 3 * i) * T(.4) * (1 + .5 * np.exp(-T(.4) * 30))) * np.exp(-T(.4) * 12), 0, 1.2), (noise(.28, 120, 1100) * np.exp(-T(.28) * 17), 0, .8)), .7)
for i in range(3): save(f"beasts/sounds/goblin_step_{i + 1}", mix((noise(.12, 160, 1800) * np.exp(-T(.12) * 38), 0, 1), (np.sin(2 * np.pi * (95 + 9 * i) * T(.1)) * np.exp(-T(.1) * 45), 0, .7)), .4)
