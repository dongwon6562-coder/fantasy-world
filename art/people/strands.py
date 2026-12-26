"""머리카락 띠에 입히는 그림(hair.webp)을 만든다. python strands.py <hair.webp>

네 칸이 저마다 다른 띠다. R 올마다의 밝기, G와 B도 같은 값, A 가림. 아래가 뿌리, 위가 끝이다.
올을 가늘고 성기게 두고 길이를 제각각으로 해, 띠의 가장자리와 끝이 칼로 자른 듯 보이지 않게 한다.
"""
import sys
import cv2
import numpy as np
from PIL import Image

W, H, S = 1024, 1024, 4
rng = np.random.default_rng(23)
cover, tone = np.zeros((H, W), np.float32), np.full((H, W), .5, np.float32)
for c in range(4):
    w = W // 4; a, g = np.zeros((H, w * S), np.float32), np.full((H, w * S), .5, np.float32)
    lines = []
    for _ in range((30, 26, 22, 18)[c]):       # 몇 올씩 모인 타래
        x0, bow, sway = rng.beta(1.6, 1.6), rng.normal(0, .10), rng.normal(0, .035)
        for _ in range(rng.integers(1, 4)):
            lines.append((x0 + rng.normal(0, .018), bow + rng.normal(0, .03), sway, rng.uniform(.45, 1.) ** .7, rng.uniform(.55, 1.), rng.uniform(.15, 1.)))
    lines.sort(key=lambda q: q[5])
    for x0, bow, sway, far, thick, light in lines:
        t = np.linspace(0, 1, 80); x = .06 + .88 * np.clip(x0 + bow * t ** 2 + sway * np.sin(t * 5), 0, 1)
        for i in range(79):
            wide = 5.2 * S / 4 * thick * (1 - .75 * t[i] ** 2) * 3.4; p, q = (int(x[i] * w * S), int((1 - t[i] * far) * (H - 1))), (int(x[i + 1] * w * S), int((1 - t[i + 1] * far) * (H - 1)))
            cv2.line(a, p, q, 1., max(1, round(wide)), cv2.LINE_AA); cv2.line(g, p, q, float(light), max(1, round(wide)), cv2.LINE_AA)
    cover[:, c * w:(c + 1) * w] = cv2.resize(a, (w, H), interpolation=cv2.INTER_AREA); tone[:, c * w:(c + 1) * w] = cv2.resize(g, (w, H), interpolation=cv2.INTER_AREA)
print("덮는 정도", [round(float(cover[:, i * 256:(i + 1) * 256].mean()), 2) for i in range(4)])
Image.fromarray((np.dstack([tone, tone, tone, cover]) * 255 + .5).astype(np.uint8)).save(sys.argv[1], quality=95, exact=True)
