"""스캔 재질을 휴대폰용으로 묶는다. 색 1장 + (법선 XY, 거칠기, 가림) 1장."""
import os

import numpy as np
from PIL import Image

from assemble import GAME, OUT, PH

T = GAME + "/textures"
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode={mode}
compress/high_quality={hq}
compress/normal_map=2
mipmaps/generate={mip}
roughness/mode=0
process/fix_alpha_border={fix}
process/size_limit=0
detect_3d/compress_to=0
"""


def save(name, a, quality=90, hq=False, fix=False):
    path = f"{T}/{name}.webp"
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(path, quality=quality, method=4, exact=True)
    write_import(path, 2, hq, True, fix)


def write_import(path, mode, hq, mip, fix=False):
    if not os.path.exists(path + ".import"):
        if path.endswith(".hdr"):   # 게임에는 pack_light.gd로 만든 .res만 들어간다
            open(path + ".import", "w").write('[remap]\n\nimporter="skip"\n')
            return
        b = lambda x: str(bool(x)).lower()
        open(path + ".import", "w").write(IMPORT.format(mode=mode, hq=b(hq), mip=b(mip), fix=b(fix)))


def read(path, size, mode="RGB"):
    im = Image.open(path)
    if im.mode.startswith("I"):
        im = Image.fromarray((np.asarray(im) / 257).astype(np.uint8))
    return np.asarray(im.convert(mode).resize((size, size), Image.LANCZOS)).astype(np.float32)


def surface(name, src, size, color=None):
    d = f"{PH}/tex/{src}/"
    a = read(d + "Diffuse.jpg", size)
    if color:
        a = color(a)
    save(name, a, 88)
    n, r = read(d + "nor_gl.jpg", size), read(d + "Rough.jpg", size, "L")
    ao = read(d + "AO.jpg", size, "L") if os.path.exists(d + "AO.jpg") else np.full((size, size), 255.)
    save(name + "_n", np.dstack([n[..., 0], n[..., 1], r, ao]), 92, True)


def model(name, size=1024, alpha=None):
    d = f"{PH}/mod/{name}/textures/"
    f = {k: next((d + x for x in os.listdir(d) if x.startswith(f"{name}_{k}")), None) for k in ("diff", "nor_gl", "arm", "rough")}
    a = read(f["diff"], size)
    if alpha:
        al = read(alpha, size, "L")
        a = np.dstack([bleed(a, al), al])
    save(name, a, 88, bool(alpha), bool(alpha))
    n = read(f["nor_gl"], size)
    arm = read(f["arm"], size) if f["arm"] else np.dstack([np.full((size, size), 255.), read(f["rough"], size, "L")])
    save(name + "_n", np.dstack([n[..., 0], n[..., 1], arm[..., 1], arm[..., 0]]), 90, True)


def bleed(rgb, alpha):
    """투명한 곳까지 잎 색을 번지게 해서 멀리서 가장자리가 검게 보이지 않게 한다."""
    m = (alpha > 127).astype(np.float32)[..., None]
    acc, w = rgb * m, m
    out, done = rgb * m, m.copy()
    size = rgb.shape[0]
    for k in range(1, 9):
        s = size >> k
        if s < 2:
            break
        f = 1 << k
        a = acc.reshape(s, f, s, f, 3).mean((1, 3))
        b = w.reshape(s, f, s, f, 1).mean((1, 3))
        up = np.repeat(np.repeat(np.where(b > 1e-4, a / np.maximum(b, 1e-4), 0), f, 0), f, 1)
        ub = np.repeat(np.repeat((b > 1e-4).astype(np.float32), f, 0), f, 1)
        out = np.where(done > 0, out, up * ub)
        done = np.maximum(done, ub)
    return out


def card_sheet(name, src):
    c = np.load(f"{OUT}/foliage/{src}.npz")["color"]
    a = c[..., 3] * 255
    rgb = np.where(c[..., 3:] > .02, c[..., :3] / np.maximum(c[..., 3:], .02), 0)
    rgb = np.clip(rgb, 0, 1)
    rgb = np.where(rgb < .0031, rgb * 12.92, 1.055 * np.maximum(rgb, 1e-6) ** (1 / 2.4) - .055) * 255
    save(name, np.dstack([bleed(rgb, a), a]), 90, True, True)


def cards():
    card_sheet("leafcard", "cards_tree_small_02")
    card_sheet("grasscard", "cards_grass")


def main():
    os.makedirs(T, exist_ok=True)
    surface("cobble", "cobblestone_floor_04", 2048)
    surface("stone", "castle_wall_slates", 2048)
    surface("stone2", "stone_wall", 2048)
    surface("rock", "rock_boulder_dry", 1024, lambda a: a * .5 + a.mean((0, 1)) * .5)
    surface("plaster", "white_rough_plaster", 1024)
    surface("timber", "rough_wood", 1024)
    surface("plank", "old_planks_02", 1024)
    surface("clay", "clay_plaster", 1024)
    surface("mud", "brown_mud_leaves_01", 1024)
    for n in ("fern_02", "grass_bermuda_01", "grass_medium_01", "celandine_01", "periwinkle_plant", "dandelion_01",
              "nettle_plant", "weed_plant_02"):
        model(n, 1024, f"{PH}/mod/{n}/alpha.png")
    for n in ("wine_barrel_01", "wooden_crate_01", "wooden_bucket_01", "wooden_lantern_01", "wicker_basket_01",
              "planter_box_01", "wooden_stool_01"):
        model(n)
    d = f"{PH}/ivy/LeafSet029_2K-JPG_"
    a, al = read(d + "Color.jpg", 1024), read(d + "Opacity.jpg", 1024, "L")
    save("ivy", np.dstack([bleed(a, al), al]), 88, True, True)
    n = read(d + "NormalGL.jpg", 1024)
    save("ivy_n", np.dstack([n[..., 0], n[..., 1], read(d + "Roughness.jpg", 1024, "L"), al * 0 + 255]), 90, True)
    cards()
    for t in ("island_tree_01", "tree_small_02"):
        im = read(f"{PH}/mod/{t}/textures/{t}_diff_1k.jpg", 1024)
        n, r = (read(f"{PH}/mod/{t}/textures/{t}_{k}_1k.jpg", 1024) for k in ("nor_gl", "arm"))
        save("bark_" + t, im, 86)
        save("bark_" + t + "_n", np.dstack([n[..., 0], n[..., 1], r[..., 1], r[..., 0]]), 88, True)
    write_import(f"{T}/sky.hdr", 0, False, False)


if __name__ == "__main__":
    main()
