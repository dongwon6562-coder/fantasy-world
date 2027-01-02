"""고사리를 심을 칸: cover.png의 낙엽(숲) 정도를 8m마다 가장 큰 값으로. cover.png를 다시 만들면 이것도 다시. gv python woods_cells.py"""
import os, numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS = None; T = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/wilds/textures/")
a = np.asarray(Image.open(T + "cover.png"))[..., 0]; h, w = a.shape[0] // 8 + 1, a.shape[1] // 8 + 1; b = np.zeros((h * 8, w * 8), np.uint8); b[:a.shape[0], :a.shape[1]] = a
b = b.reshape(h, 8, w, 8).max((1, 3)); Image.fromarray(b).save(T + "woods.png"); print(b.shape, round(float((b > 66).mean()), 3))
