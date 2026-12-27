"""말발굽, 안장, 휘파람 소리를 계산해 만든다. 가져온 녹음은 없다.

python ride_sounds.py game/beasts/sounds
"""
import subprocess
import sys

import numpy as np
from scipy.signal import butter, sosfilt

OUT = sys.argv[1]; R = 44100; rng = np.random.default_rng(12)
band = lambda x, a, b, o=2: sosfilt(butter(o, [a, b], "band", fs=R, output="sos"), x)
low = lambda x, a, o=2: sosfilt(butter(o, a, "low", fs=R, output="sos"), x)


def save(name, x, loud):
    x = x - x.mean(); x = np.tanh(x / np.abs(x).max() * 1.3); x = x / np.abs(x).max() * loud; f = min(len(x) // 4, 900); x[-f:] *= np.linspace(1, 0, f)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/{name}.ogg"], input=x.astype(np.float32).tobytes(), check=True)


def ring(t, modes):
    return sum(a * np.exp(-t / d) * np.sin(2 * np.pi * f * t + p) for f, a, d, p in modes)


def hoof(kind, i):
    """굽의 앞이 닿고 뒤가 닿는 두 번의 부딪힘. 돌에서는 편자가 울리고 흙에서는 둔하다"""
    n = int(R * (.26 if kind == "stone" else .30)); t = np.arange(n) / R; out = np.zeros(n); k = rng.uniform(.93, 1.08)
    for start, much in ((0, 1.0), (rng.uniform(.016, .026), .55)):
        s = np.maximum(t - start, 0); on = t >= start; hit = rng.normal(0, 1, n) * on
        if kind == "stone":
            clop = ring(s, [(rng.uniform(690, 760) * k, 1.0, .020, 0), (rng.uniform(1180, 1300) * k, .75, .014, 1), (rng.uniform(2050, 2300) * k, .30, .009, 2), (rng.uniform(3900, 4500) * k, .10, .030, .4)]); grit = band(hit, 1500, 7000) * np.exp(-s / .006) * .5; thump = np.sin(2 * np.pi * (95 * s + 1.1 * (1 - np.exp(-s / .02)))) * np.exp(-s / .035) * .9
        elif kind == "wood":
            clop = ring(s, [(rng.uniform(210, 240) * k, 1.3, .055, 0), (rng.uniform(395, 440) * k, .8, .035, 1), (rng.uniform(820, 900) * k, .5, .016, 2)]); grit = band(hit, 900, 4500) * np.exp(-s / .005) * .4; thump = np.sin(2 * np.pi * 82 * s) * np.exp(-s / .07) * 1.2
        else:
            clop = ring(s, [(rng.uniform(300, 360) * k, .35, .014, 0)]); grit = band(hit, 250, 1900) * np.exp(-s / .022) * .75 + band(hit, 2000, 6500) * np.exp(-np.maximum(s - .03, 0) / .030) * (s > .01) * .07; thump = np.sin(2 * np.pi * (72 * s + 1.4 * (1 - np.exp(-s / .018)))) * np.exp(-s / .055) * 1.9
        out += much * on * (clop + grit + thump) * np.minimum(s / .0008, 1)
    if kind == "stone":                                # 골목의 담에 되돌아온다
        for d, a in ((.021, .16), (.037, .10), (.058, .06)): j = int(d * R); out[j:] += low(out[:-j], 2600) * a
    save(f"hoof_{kind}_{i}", out, .62 if kind == "earth" else .55)


for kind in ("stone", "earth", "wood"):
    for i in range(1, 5): hoof(kind, i)

# 안장에 몸을 싣는 가죽 소리: 삐걱이는 결과 천 스치는 소리, 쇠고리
for i in (1, 2):
    n = int(R * .95); t = np.arange(n) / R; env = np.exp(-((t - .28) / .16) ** 2) + .7 * np.exp(-((t - .60) / .10) ** 2); rate = 62 + 30 * np.sin(2 * np.pi * (1.4 + i * .3) * t) + 14 * i; phase = np.cumsum(rate) / R; pulse = np.maximum(np.sin(2 * np.pi * phase), 0) ** 14
    creak = band(pulse + .15 * rng.normal(0, 1, n) * pulse, 380, 2600) * env; rub = band(rng.normal(0, 1, n), 500, 4200) * (np.exp(-((t - .18) / .12) ** 2) + .5 * np.exp(-((t - .55) / .12) ** 2)) * .16; thud = np.sin(2 * np.pi * 78 * np.maximum(t - .50, 0)) * np.exp(-np.maximum(t - .50, 0) / .06) * (t > .50) * .5
    s = np.maximum(t - .62, 0); clink = ring(s, [(3150, .10, .05, 0), (4720, .07, .04, 1), (6900, .03, .03, 2)]) * (s > 0); save(f"tack_{i}", creak / np.abs(creak).max() * .5 + rub + thud + clink, .5)

# 휘파람: 올라갔다 내려오는 두 마디
n = int(R * 1.25); t = np.arange(n) / R; f = np.interp(t, [0, .08, .34, .44, .52, .62, .86, 1.10, 1.25], [1180, 1420, 2260, 2300, 1500, 1620, 2620, 1720, 1500]); f = f * (1 + .006 * np.sin(2 * np.pi * 5.6 * t)) + low(rng.normal(0, 1, n), 12) * 260; a = np.interp(t, [0, .05, .34, .42, .46, .52, .58, .90, 1.12, 1.25], [0, .8, 1, .7, .03, .03, .9, 1, .5, 0])
x = np.sin(2 * np.pi * np.cumsum(f) / R) * a; air = band(rng.normal(0, 1, n), 1500, 6000) * a * .10; y = x + .05 * np.sin(4 * np.pi * np.cumsum(f) / R) * a + air
z = np.concatenate([y, np.zeros(int(R * .5))]); wet = z.copy()
for d, g in ((.11, .20), (.19, .13), (.31, .09), (.43, .05)): j = int(d * R); wet[j:] += low(z[:-j], 3000) * g
save("whistle", wet, .5)
