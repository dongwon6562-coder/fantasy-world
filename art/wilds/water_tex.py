"""물에 쓰는 두 그림을 만든다.  python water_tex.py <sky.exr 또는 sky.npy>
ripple.png : 바람이 일으킨 잔물결의 기울기. R,G 기울기, B 기울기의 제곱(멀리서 뭉개지면 반짝임이 넓게 퍼지는 정도).
mirror.png : 물에 비칠 낮 하늘. 이미 게임에 있는 하늘 그림을 작게 줄인 것(제곱근으로 담음).
"""
import sys, pathlib, numpy as np
from PIL import Image
OUT = pathlib.Path(__file__).resolve().parents[2] / "game/country/textures"
N = 512
rng = np.random.default_rng(7)
k = np.fft.fftfreq(N, 1 / N)
kx, ky = np.meshgrid(k, k)
r = np.hypot(kx, ky); r[0, 0] = 1
turn = np.arctan2(ky, kx) - .5
amp = r ** -2.05 * np.exp(-(3.2 / r) ** 2) * np.exp(-(r / 120) ** 2) * (.28 + .72 * np.cos(turn) ** 2)
h = np.fft.fft2(rng.normal(size=(N, N))) * amp
h[0, 0] = 0
sx, sy = np.fft.ifft2(h * 1j * kx).real, np.fft.ifft2(h * 1j * ky).real
s = np.sqrt((sx ** 2 + sy ** 2).mean()); sx /= s; sy /= s          # 기울기의 크기(rms)를 1로
LIM = 3.2
rg = np.clip(np.stack([sx, sy], -1) / LIM, -1, 1)
b = np.clip((sx ** 2 + sy ** 2) / 10.0, 0, 1)
Image.fromarray((np.dstack([rg * .5 + .5, b]) * 255 + .5).astype(np.uint8)).save(OUT / "ripple.png")
if len(sys.argv) > 1:
    sky = np.load(sys.argv[1])
    H, W = sky.shape[:2]
    sky = sky[:H // 4 * 4].reshape(H // 4, 4, W // 4, 4, 3).mean((1, 3))
    print("하늘의 밝기", np.percentile(sky, [1, 50, 99, 100]))
    Image.fromarray((np.sqrt(np.clip(sky / 2.0, 0, 1)) * 255 + .5).astype(np.uint8)).save(OUT / "mirror.png")
