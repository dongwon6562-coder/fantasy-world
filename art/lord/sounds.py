"""시합장의 소리: 창이 부서지는 소리와 구경꾼의 함성. 이미 있는 소리(숲의 나뭇가지, 얼음, 마을 사람의 건배)를 겹쳐 만든다.
/root/gv/bin/python art/lord/sounds.py"""
import glob, os, subprocess
import numpy as np
G = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game"); SR = 44100; rng = np.random.default_rng(7)
def load(p, rate=1.): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-af", f"asetrate={int(SR * rate)},aresample={SR}" if rate != 1. else "anull", "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True).stdout, np.float32).copy() if rate == 1. else np.interp(np.arange(0, len(load(p)) - 1, rate), np.arange(len(load(p))), load(p))
def put(out, s, at, much): i = int(at * SR); n = min(len(s), len(out) - i); out[i:i + n] += s[:n] * much
def save(name, x): x = x / (np.abs(x).max() + 1e-9) * .85; subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", f"{G}/lord/sounds/{name}.ogg"], input=x.astype(np.float32).tobytes(), check=True)
unit = lambda s: s / (np.sqrt(np.mean(s ** 2)) + 1e-9) * .1
# 부서짐: 굵은 것 하나와 잔 갈라짐 여럿
x = np.zeros(int(1.5 * SR)); snap = f"{G}/forest/sounds/snap.ogg"
put(x, unit(load(snap, .62)), 0, 1.6); put(x, unit(load(snap, .9)), .012, 1.3); put(x, unit(load(f"{G}/home/sounds/thud.ogg", .9)), .0, .9)
for i in range(16): put(x, unit(load(snap, rng.uniform(1.0, 2.3))), .02 + rng.exponential(.11), rng.uniform(.15, .6))
save("splinter", x)
voices = sorted(glob.glob(f"{G}/people/talk/*/tav_cheer_0.ogg"))
for k, (long, many, peak) in enumerate(((3.4, 60, .5), (5.2, 130, .9)), 1):
    x = np.zeros(int((long + 2) * SR)); L = {}
    for i in range(many):
        p = voices[i % len(voices)]; r = rng.choice([.86, .92, .97, 1.03, 1.1, 1.17]); s = L.setdefault((p, r), unit(load(p, r))); put(x, s, rng.beta(1.3, 3) * long * .8, rng.uniform(.3, 1.))
    for d, g in ((.031, .35), (.067, .28), (.121, .2), (.19, .14)): x[int(d * SR):] += x[:-int(d * SR)] * g          # 트인 마당의 울림
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); F *= 1 / (1 + (f / 3600) ** 4) ** .5; x = np.fft.irfft(F, len(x))
    t = np.arange(len(x)) / SR; crowd = load(f"{G}/city/sounds/crowd.ogg"); crowd = np.resize(crowd, len(x)); x = unit(x) + .5 * unit(crowd); x *= np.clip(t / .12, 0, 1) * np.clip((long + 1.6 - t) / 2.2, 0, 1) ** 1.3; save(f"cheer_{k}", x[:int((long + 1.6) * SR)])
