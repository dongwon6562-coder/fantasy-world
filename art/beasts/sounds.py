"""늑대, 불 마법, 다친 몸의 소리를 다듬고 만든다. 출처는 art/CREDITS.md.

python sounds.py <받은 폴더> <game 폴더>
받은 폴더: car.mp3, morning.mp3(Yellowstone 늑대 녹음), dog2.wav, sad.wav(OpenGameArt "Dog sounds")
"""
import subprocess
import sys

import numpy as np
from scipy.signal import butter, fftconvolve, istft, resample_poly, sosfiltfilt, stft

RATE = 44100
SRC, GAME = sys.argv[1:3]
rng = np.random.default_rng(8)


def load(name, a, b):
    out = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{SRC}/{name}", "-ss", str(a), "-to", str(b), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(out, np.float32).astype(float)


def save(path, x, peak=0.8, quality=5):
    x = x / np.abs(x).max() * peak
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), f"{GAME}/{path}.ogg"],
                   input=x.astype(np.float32).tobytes(), check=True)
    print(path, round(len(x) / RATE, 2), "s")


def band(x, low, high):
    kind = "bandpass" if low and high else "highpass" if low else "lowpass"
    return sosfiltfilt(butter(3, [low, high] if low and high else low or high, kind, fs=RATE, output="sos"), x)


def fade(x, start, end):
    t = np.arange(len(x)) / RATE
    return x * np.clip(t / start, 0, 1) ** 1.5 * np.clip((t[-1] - t) / end, 0, 1) ** 1.5


def slow(x, amount):
    """테이프를 늦추듯 낮고 길게"""
    return resample_poly(x, 100, round(100 * amount))


def clean(x, noise, strength=2.6, floor=0.03):
    """바람과 녹음기 소리를 덜어 낸다"""
    level = np.abs(stft(noise, RATE, nperseg=2048)[2]).mean(1, keepdims=True)
    _, _, spec = stft(x, RATE, nperseg=2048, noverlap=1536)
    power = np.abs(spec)
    gain = np.clip(1 - (strength * level / (power + 1e-9)) ** 2, 0, 1)
    k = np.ones((3, 7)) / 21
    gain = fftconvolve(np.pad(gain, ((1, 1), (3, 3)), "edge"), k, "valid")
    return istft(spec * np.maximum(gain, floor), RATE, nperseg=2048, noverlap=1536)[1][:len(x)]


def field(x, wet, seconds, dark):
    """들판과 언덕에서 되돌아오는 울림"""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    ir = band(rng.standard_normal(n) * np.exp(-t * 6.0 / seconds) * np.clip(t / 0.06, 0, 1), 150, dark)
    for at, amp in ((0.31, .5), (0.52, .35), (0.83, .22)):
        if at < seconds:
            ir[int(at * RATE)] += amp * np.abs(ir).max() * 14
    x = np.concatenate([x, np.zeros(n)])
    back = fftconvolve(x, ir)[:len(x)]
    return x + back / np.abs(back).max() * np.abs(x).max() * wet


def noise(seconds, low, high):
    x = band(rng.standard_normal(int(seconds * RATE)), low, high)
    return x / x.std()


def shape(seconds, points):
    t = np.arange(int(seconds * RATE)) / RATE
    return np.interp(t, [p[0] for p in points], [p[1] for p in points])


# 울음
near = clean(load("car.mp3", 3.15, 7.3), load("car.mp3", 1.6, 3.1))
save("beasts/sounds/howl_near", field(fade(band(near, 260, 5200), .12, .9), .22, 1.6, 2600))
hush = load("morning.mp3", 11.0, 15.5)
for i, (a, b) in enumerate(((0.35, 10.4), (16.2, 25.0), (35.6, 46.2)), 1):
    x = fade(band(clean(load("morning.mp3", a, b), hush, 2.0), 240, 2600), .5, 2.0)
    save(f"beasts/sounds/howl_far_{i}", field(x, .55, 2.4, 1500))
# 으르렁거림, 덤벼들 때, 비명
for i, (a, b) in enumerate(((.72, 1.62), (1.80, 2.68), (3.02, 4.58), (4.96, 6.22)), 1):
    x = slow(fade(load("dog2.wav", a, b), .05, .16), .80)
    save(f"beasts/sounds/growl_{i}", band(x, 45, 7000))
for i, (a, b) in enumerate(((8.02, 8.72), (8.80, 9.62)), 1):
    x = slow(fade(load("dog2.wav", a, b), .015, .2), .84)
    save(f"beasts/sounds/snarl_{i}", band(np.tanh(x / np.abs(x).max() * 1.6), 50, 8000), .92)
save("beasts/sounds/yelp", slow(fade(load("sad.wav", .87, 1.36), .008, .22), .93), .85)
# 이빨이 부딪히고 옷이 찢어지는 소리
snap = np.zeros(int(.55 * RATE))
for at, amp in ((.0, 1), (.012, .6), (.021, .4)):
    n = int(.05 * RATE)
    k = int(at * RATE)
    snap[k:k + n] += amp * noise(.05, 900, 5200)[:n] * np.exp(-np.arange(n) / RATE * 170)
thud = np.sin(2 * np.pi * np.cumsum(shape(.55, [(0, 120), (.12, 52), (.55, 45)])) / RATE) * shape(.55, [(0, 0), (.006, 1), (.2, .1), (.55, 0)])
rip = noise(.55, 1400, 6500) * shape(.55, [(0, 0), (.05, 0), (.08, .32), (.22, .2), (.3, .0), (.55, 0)]) * (rng.random(int(.55 * RATE)) > .5)
save("beasts/sounds/bite", snap * .35 + thud * 1.2 + rip * .3, .95)
# 헐떡임: 들숨은 높고 날숨은 낮다
for i in (1, 2):
    x = noise(.34, 700, 2600) * shape(.34, [(0, 0), (.05, 1), (.14, 0), (.34, 0)]) * .6 + noise(.34, 350, 1700) * shape(.34, [(0, 0), (.15, 0), (.21, 1), (.33, 0)])
    save(f"beasts/sounds/pant_{i}", x, .5)
# 돌길을 딛는 발바닥과 발톱
for i in range(1, 5):
    x = noise(.13, 90, 700) * shape(.13, [(0, 0), (.004, 1), (.05, .1), (.13, 0)])
    for _ in range(3):
        k, n = int(rng.uniform(.0, .022) * RATE), int(.012 * RATE)
        x[k:k + n] += noise(.012, 2800, 8500)[:n] * np.exp(-np.arange(n) / RATE * 520) * rng.uniform(.4, .8)
    save(f"beasts/sounds/paw_{i}", x, .6)


def flames(seconds, crackle):
    """불길의 낮은 너울과 튀는 소리"""
    t = np.arange(int(seconds * RATE)) / RATE
    flutter = 1 + .45 * np.interp(t, np.arange(0, seconds + .1, .035), rng.uniform(-1, 1, len(np.arange(0, seconds + .1, .035))))
    x = noise(seconds, 60, 420) * 1.1 * flutter + noise(seconds, 400, 2400) * .35 * flutter
    for _ in range(int(crackle * seconds)):
        n = int(rng.uniform(.003, .012) * RATE)
        k = rng.integers(0, len(x) - n)
        x[k:k + n] += rng.standard_normal(n) * np.exp(-np.linspace(0, 6, n)) * rng.uniform(1, 4)
    return x


# 불 마법
save("player/fire_gather", flames(.95, 26) * shape(.95, [(0, 0), (.12, .25), (.7, .9), (.95, 0)]), .55)
save("player/fire_throw", flames(.8, 10) * shape(.8, [(0, 0), (.05, 1), (.25, .55), (.8, 0)]) + noise(.8, 300, 1500) * shape(.8, [(0, 0), (.06, 1), (.35, 0), (.8, 0)]), .7)
boom = np.sin(2 * np.pi * np.cumsum(shape(1.5, [(0, 95), (.25, 42), (1.5, 34)])) / RATE) * shape(1.5, [(0, 0), (.005, 1), (.35, .2), (1.5, 0)])
save("player/fire_burst", boom * 5 + flames(1.5, 40) * shape(1.5, [(0, 0), (.008, 1.6), (.15, .9), (.7, .3), (1.5, 0)]), .9)
# 다친 몸
beat = np.zeros(int(1.0 * RATE))
for at, amp in ((.02, 1), (.27, .7)):
    k, n = int(at * RATE), int(.2 * RATE)
    s = np.arange(n) / RATE
    beat[k:k + n] += amp * np.sin(2 * np.pi * (46 * s + 14 * (1 - np.exp(-s * 30)) / 30)) * np.exp(-s * 19) * np.clip(s / .008, 0, 1)
    beat[k:k + n] += amp * .5 * np.sin(2 * np.pi * (118 * s + 3 * (1 - np.exp(-s * 40)))) * np.exp(-s * 30) * np.clip(s / .006, 0, 1)   # 작은 스피커에서도 들리는 울림
save("player/heartbeat", beat + band(beat, 60, 160) * .5, .85)
gasp = noise(.75, 500, 3200) * shape(.75, [(0, 0), (.06, 1), (.2, .35), (.26, 0), (.75, 0)]) + noise(.75, 260, 1500) * shape(.75, [(0, 0), (.3, 0), (.38, .8), (.75, 0)])
save("player/gasp", gasp, .5)
fall = np.zeros(int(.9 * RATE))
for at, amp, f in ((.0, .7, 85), (.24, 1, 60)):
    k, n = int(at * RATE), int(.4 * RATE)
    s = np.arange(n) / RATE
    fall[k:k + n] += amp * (np.sin(2 * np.pi * f * s) * np.exp(-s * 16) + noise(.4, 150, 1300)[:n] * .22 * np.exp(-s * 24)) * np.clip(s / .004, 0, 1)
save("player/collapse", fall, .9)
