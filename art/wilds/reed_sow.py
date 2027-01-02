"""안개 갈대밭의 자리를 게임의 plan.json과 giants.json에 적는다. gv python reed_sow.py"""
import json, os
import lord_town as L, river_town as R, wood_town as W3, wind_town as W4, reed_town as F
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/wilds/plan.json"); now = json.load(open(p)); now["laid"] = {k: v for k, v in now["laid"].items() if not k.startswith(("fenlamps", "fenboards"))}; now["laid"].update(F.LAID); json.dump(now, open(p, "w"), separators=(",", ":")); print("장소", len(F.LAID), "조각", sum(len(q[1]) for q in F.LAID.values()))
q = os.path.join(os.path.dirname(p), "../country/giants.json"); g = json.load(open(q)); g["bare"] = W3.BARE + W4.BARE + R.BARE + L.BARE + F.BARE; json.dump(g, open(q, "w"), separators=(",", ":"))
# 장소 둘레의 갈대를 걷는다(reed.py를 다시 돌리면 이것도 다시)
import numpy as np
from PIL import Image
f = os.path.join(os.path.dirname(p), "../fen/reeds.png"); a = np.array(Image.open(f)); h, w = a.shape[:2]; z, x = np.mgrid[:h, :w] * 4.; x += -2982; z += 1598; r = F.D["reed"][int((1598 - F.oz) / 4):, int((-2982 - F.ox) / 4):][:h, :w].copy()
for cx, cz, R in F.CLEAR: r *= np.clip((np.hypot(x - cx, z - cz) - R) / (R * .35 + 3), 0, 1)
print("원래 그림과의 차이", round(float(np.abs(a[..., 0] / 255. - r).mean()), 4)); a[..., 0] = np.clip(r * 255, 0, 255); Image.fromarray(a).save(f)
