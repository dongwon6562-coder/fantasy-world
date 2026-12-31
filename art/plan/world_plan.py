"""아르벨론 대륙을 실제 거리로 잰 큰 지도. gv python world_plan.py <대륙 그림> <아우렌펠트 그림>
바닷가와 산의 모양은 수첩의 대륙 그림(../lore/continent.py)과 같다. 땅의 넓이가 1,850km2(스카이림의 50배)가 되게 자를 맞춘다."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)); src = open(HERE + "/../lore/continent.py").read(); keep = sys.argv; sys.argv = [""]; C = {"__file__": HERE + "/../lore/continent.py"}
exec(src[:src.index("@nb.njit")], C); sys.argv = keep
D = C["land"](); HT = C["heights"](D); W, H, LANDS = C["W"], C["H"], C["LANDS"]; LAND = D > 0; lab, n = nd.label(LAND); big = lab == np.argmax(np.bincount(lab.ravel())[1:]) + 1
KM = (1850 / LAND.sum()) ** .5                       # 한 칸의 길이(km)
X, Y = np.meshgrid(np.arange(W) * KM, np.arange(H) * KM)
NAMES = dict(kardun="카르둔", ordenheim="오르덴하임", silvaren="실바렌", aurenfeld="아우렌펠트", belmare="벨마레", azharan="아즈하란", urgash="우르가쉬", caelum="빈 옥좌")
TINT = dict(kardun=(150, 146, 150), ordenheim=(196, 196, 176), silvaren=(92, 128, 84), aurenfeld=(206, 190, 110), belmare=(142, 178, 150), azharan=(226, 186, 122), urgash=(134, 104, 96), caelum=(178, 168, 190))
CAP = {k: (u * W * KM, v * H * KM) for k, (u, v) in LANDS.items()}; AX, AY = CAP["aurenfeld"]
# 나라마다의 넓이: 씨앗이 여럿이고 끌어당기는 힘(km)이 다르다. 아우렌펠트는 큰 도시에서 서쪽과 남쪽으로 넓다
SEEDS = dict(kardun=[(CAP["kardun"], 1.), ((AX + 1.5, AY - 9.5), .5), ((AX + 6.6, AY - 2.6), 1.7)], ordenheim=[(CAP["ordenheim"], 2.)], silvaren=[(CAP["silvaren"], 1.2)], aurenfeld=[((AX, AY), 2.2), ((AX - 5, AY + .6), 2.6), ((AX + 3.4, AY + 5.2), 2.4), ((AX - 1.5, AY + 4), 2.0)], belmare=[(CAP["belmare"], .6)],
             azharan=[(CAP["azharan"], 3.)], urgash=[(CAP["urgash"], 1.)], caelum=[(CAP["caelum"], -2.6)])
rng = np.random.default_rng(3)


def fuzz(s, k):
    a = nd.zoom(rng.normal(size=(int(H / s) + 4, int(W / s) + 4)), s, order=3)[:H, :W]; return a * k


wx, wy = X + fuzz(110, 1.0) + fuzz(40, .35), Y + fuzz(110, 1.0) + fuzz(40, .35); keys = list(NAMES)
near = np.stack([np.min([np.hypot(wx - p[0], wy - p[1]) - w for p, w in SEEDS[k]], 0) for k in keys]); WHO = np.where(LAND, near.argmin(0), -1); AREA = {k: (WHO == i).sum() * KM * KM for i, k in enumerate(keys)}
print("한 칸 %.1fm  대륙 %.0f x %.0fkm" % (KM * 1000, np.ptp(X[big]), np.ptp(Y[big])), {NAMES[k]: round(v) for k, v in AREA.items()})
font = lambda s: ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", s); smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
MADE = (AX + .064 + .01, AY + .148 - 1.81, 2.08, 3.12)          # 지금까지 만든 넓은 땅(왼쪽 위, 가로, 세로 km). 큰 도시의 성문이 기준이다

# 카엘룸에서 내려오는 강은 만든 땅의 북쪽을 돌아 큰 강에 들고, 아우렌 강은 만든 땅을 지나 남쪽 바다로 간다
C["RIVERS"][1] = [(.522, .487), (.49, .505), (.45, .50), (.41, .495), (.378, .515)]
k2 = lambda *l: [((AX + a) / (W * KM), (AY + b) / (H * KM)) for a, b in l]
C["RIVERS"].append(k2((1.25, -1.6), (1.3, -.2), (1.2, 1.4), (.6, 3.0), (1.5, 4.8), (1.1, 6.6), (2.2, 8.6), (2.0, 11.2)))
# 만드는 차례: 이름, 왼쪽 위(큰 도시에서 km), 가로, 세로
STEPS = [("1 첫 출시", -4.0, -1.7, 6.2, 6.0), ("2 남쪽 강과 바닷가", -3.6, 4.4, 9.2, 6.4), ("3 서쪽 큰 들과 숲가", -12.6, -3.6, 8.4, 7.8), ("4 북쪽 언덕과 큰 강", -7.6, -8.4, 7.6, 4.6)]

# 만든 땅 북쪽의 설산: 카르둔에서 서쪽으로 뻗어 나온 산줄기. 카엘룸에서 오는 강과 만든 땅 사이에 있다
SPUR = [(-1.5, -1.8, .06), (-.4, -1.9, .30), (.8, -2.0, .46), (2.0, -2.0, .48), (3.2, -2.1, .46), (4.6, -2.3, .42), (6.2, -2.4, .34), (8.2, -2.2, .24), (10., -1.6, .10)]
_t = np.linspace(0, len(SPUR) - 1, 90); _sx, _sy, _sh = (np.interp(_t, range(len(SPUR)), [q[i] for q in SPUR]) for i in range(3)); _r = nd.gaussian_filter(np.random.default_rng(5).normal(size=(H, W)), 5); _r /= _r.std(); _r2 = nd.gaussian_filter(np.random.default_rng(6).normal(size=(H, W)), 1.7); _r2 /= _r2.std()
_g = np.zeros((H, W))
for a_, b_, h_ in zip(_sx, _sy, _sh): _g = np.maximum(_g, h_ * np.exp(-((np.hypot(X - AX - a_ - .25 * _r, Y - AY - b_ - .2 * _r) / 1.0) ** 2)))
HT = np.maximum(HT, _g * (.95 + .06 * _r + .045 * _r2)) * LAND

def paint():
    gy, gx = np.gradient(nd.gaussian_filter(HT, 1.2) * 260); sh = np.clip(.98 + (-gx - gy) * .10, .45, 1.5)[..., None]; c = np.zeros((H, W, 3)) + [118, 160, 178]
    c += (smooth(-.25, 0, D) * 26)[..., None]
    for i, k in enumerate(keys): c = np.where((WHO == i)[..., None], TINT[k], c)
    soft = np.stack([nd.gaussian_filter(c[..., q] * LAND, 5) / np.maximum(nd.gaussian_filter(LAND.astype(float), 5), 1e-3) for q in range(3)], -1); c = np.where(LAND[..., None], soft, c)
    rock = smooth(.22, .5, HT)[..., None]; c = np.where(LAND[..., None], c * (1 - .55 * rock) + np.array([140, 128, 118]) * .55 * rock, c); snow = (smooth(.62, .85, HT + .42 * np.minimum(_g * (1 + .1 * _r), .5) * (_g > 0)) * smooth(.45, .3, np.arange(H)[:, None] / H))[..., None]; c = c * (1 - snow) + np.array([240, 243, 248]) * snow
    return np.where(LAND[..., None], c * sh, c)


BASE = paint(); EDGE = np.zeros((H, W), bool)
for ax in (0, 1): s = np.roll(WHO, 1, ax); EDGE |= (s != WHO) & (s >= 0) & (WHO >= 0)
COAST = nd.binary_dilation(LAND) & ~LAND


def canvas(box, wide):
    """box(km)를 wide 점 너비로 자른 그림과 자리 셈"""
    x, y, w, h = box; k = wide / w; im = Image.fromarray(np.clip(BASE, 0, 255).astype(np.uint8)).transform((wide, int(h * k)), Image.AFFINE, (1 / k / KM, 0, x / KM, 0, 1 / k / KM, y / KM), Image.BICUBIC); d = ImageDraw.Draw(im, "RGBA"); Q = lambda p: ((p[0] - x) * k, (p[1] - y) * k)
    for m, f in ((COAST, (60, 44, 34, 255)), (nd.binary_dilation(EDGE), (128, 34, 26, 230))):
        a = Image.fromarray((nd.gaussian_filter(m.astype(float), .8) * 255 * 1.5).clip(0, 255).astype(np.uint8)).transform(im.size, Image.AFFINE, (1 / k / KM, 0, x / KM, 0, 1 / k / KM, y / KM), Image.BICUBIC); im.paste(f[:3], (0, 0), a)
    for r in C["RIVERS"]: d.line([Q(p) for p in C["curve"](r) * KM], fill=(74, 124, 156, 255), width=max(3, int(k * .10)), joint="curve")
    return im, d, Q, k


def tag(d, im, at, s, size, dy=0, fill=(250, 240, 212, 236)):
    u, v = at[0], at[1] + dy; b = d.textbbox((u, v), s, font=font(size), anchor="mm"); u += max(0, 14 - b[0]) - max(0, b[2] - im.width + 14); v += max(0, 12 - b[1]) - max(0, b[3] - im.height + 12); b = d.textbbox((u, v), s, font=font(size), anchor="mm")
    d.rounded_rectangle((b[0] - 10, b[1] - 6, b[2] + 10, b[3] + 6), 10, fill=fill, outline=(110, 60, 30, 255), width=2); d.multiline_text((u, v), s, font=font(size), anchor="mm", fill=(70, 30, 15), align="center")


def scale(d, im, k, n):
    x, y = 40, im.height - 46; d.rounded_rectangle((x - 18, y - 58, x + n * k + 18, y + 20), 10, fill=(250, 240, 212, 225)); d.line((x, y, x + n * k, y), fill=(60, 30, 15), width=6); [d.line((x + q, y - 12, x + q, y + 8), fill=(60, 30, 15), width=5) for q in (0, n * k)]; d.text((x + n * k / 2, y - 32), f"{n}km", font=font(44), anchor="mm", fill=(60, 30, 15))


def continent(to):
    im, d, Q, k = canvas((0, 0, W * KM, H * KM), 2200)
    for r in C["ROADS"]:
        q = [Q(p) for p in C["curve"](r) * KM]
        for i in range(0, len(q) - 4, 8): d.line(q[i:i + 5], fill=(96, 58, 32, 255), width=5)
    for key, p in CAP.items():
        u, v = Q(p); d.ellipse((u - 11, v - 11, u + 11, v + 11), fill=(170, 40, 30), outline=(255, 240, 210), width=3); tag(d, im, (u - (210 if key == "aurenfeld" else 0), v), f"{NAMES[key]}\n{AREA[key]:.0f} 제곱km", 50, -76 if key != "aurenfeld" else 20)
    x, y, w, h = MADE; d.rectangle((*Q((x, y)), *Q((x + w, y + h))), fill=(255, 60, 40, 120), outline=(210, 20, 10), width=5); a = Q((x + w, y + h * .5)); d.line((a[0], a[1], a[0] + 150, a[1] + 70), fill=(190, 20, 10), width=4); tag(d, im, (a[0] + 190, a[1] + 100), "지금까지 만든 땅", 48, 0, (255, 224, 210, 245)); scale(d, im, k, 10); im.save(to, quality=90)


def aurenfeld(to):
    box = (AX - 14, AY - 10.4, 26, 23.4); im, d, Q, k = canvas(box, 1800)
    for n, a, b, w, h in STEPS[::-1]:
        p, q = Q((AX + a, AY + b)), Q((AX + a + w, AY + b + h)); one = n[0] == "1"; d.rectangle((*p, *q), fill=(255, 250, 220, 90 if one else 40), outline=(180, 40, 20) if one else (110, 70, 40), width=8 if one else 4)
        for i in range(1, int(w / 2) + 1): d.line((p[0] + i * 2 * k, p[1], p[0] + i * 2 * k, q[1]), fill=(110, 70, 40, 60), width=2) if one else None
        for i in range(1, int(h / 2) + 1): d.line((p[0], p[1] + i * 2 * k, q[0], p[1] + i * 2 * k), fill=(110, 70, 40, 60), width=2) if one else None
        inside = (WHO == keys.index("aurenfeld"))[int((AY + b) / KM):int((AY + b + h) / KM), int((AX + a) / KM):int((AX + a + w) / KM)].sum() * KM * KM; print(n, round(w * h), "아우렌펠트 안", round(inside)); tag(d, im, ((p[0] + q[0]) / 2 - (60 if one else 0), q[1] - 60), n, 56 if one else 48)
    x, y, w, h = MADE; d.rectangle((*Q((x, y)), *Q((x + w, y + h))), fill=(255, 60, 40, 130), outline=(210, 20, 10), width=5); u, v = Q((x + w / 2, y + h / 2)); tag(d, im, (u + 10, v + 40), "만든 땅", 44, 0, (255, 224, 210, 245))
    u, v = Q((AX, AY)); d.ellipse((u - 11, v - 11, u + 11, v + 11), fill=(40, 30, 25), outline=(255, 240, 210), width=3); tag(d, im, (u - 84, v), "큰 도시", 42)
    for s, a, b in (("카르둔", 5.6, -6.6), ("실바렌", -12.4, -8.6), ("벨마레", -8.4, 9.6), ("붉은 협곡은 여기서\n카르둔 차례에", 6.2, -.4)): tag(d, im, Q((AX + a, AY + b)), s, 48, 0, (232, 226, 226, 236))
    scale(d, im, k, 5); im.save(to, quality=90)


def save():
    """아우렌펠트의 지형(aurenfeld_land.py)이 읽는 땅과 바다, 나라의 경계"""
    np.savez_compressed(os.environ.get("OUT_DIR", "/root/build") + "/wilds/world.npz", KM=KM, A=[AX, AY], WHO=WHO, keys=keys)


if __name__ == "__main__":
    if sys.argv[1] == "save": save()
    else: continent(sys.argv[1]); aurenfeld(sys.argv[2])
