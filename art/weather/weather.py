"""비 오는 날에 쓰는 것들.

bv python weather.py sky              먹구름 하늘(뒤에 ../pack_light.gd로 .res를 만든다)
bv python weather.py roofs, pack      지붕 높이 그림: 비가 어디까지 떨어지고 어디가 마르는지. 뒤에 city를 붙이면 큰 도시의 것
gv python weather.py sounds <폴더>    빗소리(rain/)와 천둥(sfx2/)
"""
import os
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "../../game")
sys.path.insert(0, os.path.join(HERE, "../alley"))
CITY = sys.argv[2:] == ["city"]
LOW, HIGH = ((-40.0, -256.0), (16.0, -156.0)) if CITY else ((-32.0, -64.0), (70.0, 64.0))    # 그림이 덮는 땅(x, z). game/weather/rain.gd와 같다
SOURCES = [("city", "static"), ("city", "collision")] if CITY else [(p, k) for p in ("alley", "square", "lower") for k in ("static", "collision")]
NAME = "roofs_city" if CITY else "roofs"
STEP = 0.125
FLOOR, RANGE = -10.0, 40.0                    # 높이를 0~1로 바꾸는 값(미터)
R = 32000


def sky():
    from sky import PH, write_hdr
    from textures import write_import
    a = np.load(f"{PH}/hdri/overcast_soil_puresky.npy").astype(np.float32)[::4, ::4]
    h, w, _ = a.shape
    lum = a @ np.array([.3, .59, .11], np.float32)
    a *= .52 / np.median(lum[: h // 2])
    lum = (a @ np.array([.3, .59, .11], np.float32))[..., None]
    # 해가 비치는 틈은 누르고 구름의 결은 남긴다. 비구름은 푸른 잿빛이다
    a = a / np.maximum(lum, 1e-4) * (.62 * (lum / .52) ** .62 * np.exp(-np.maximum(lum - .8, 0) * .35))
    a = (a * .4 + (a @ np.array([.3, .59, .11], np.float32))[..., None] * .6) * np.array([.90, .97, 1.08])
    el = (90 - (np.arange(h) + .5) / h * 180)[:, None, None]
    haze = np.exp(-np.clip(el, 0, 90) / 7.0) * .75
    a = (a * (1 - haze) + np.array([.50, .54, .60]) * haze).astype(np.float32)
    path = f"{GAME}/weather/textures/sky_rain.hdr"
    write_hdr(path, a[: h // 2 + h // 32])
    write_import(path, 0, False, False)
    print("rain sky", a[: h // 2].mean((0, 1)).round(3), a.max().round(2))


def roofs():
    import bpy
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    bpy.ops.wm.read_factory_settings(use_empty=True)
    V, F = [], []
    ground_only = []
    n = 0
    for place, part in SOURCES:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=f"{GAME}/{place}/models/{part}.glb")
        for ob in set(bpy.data.objects) - before:
            if ob.type != "MESH" or (part == "static" and (ob.name.split("__")[0] in ("land", "castle", "soil") or "__far" in ob.name)):
                continue
            m = np.array(ob.matrix_world)
            co = np.empty(len(ob.data.vertices) * 3, np.float32)
            ob.data.vertices.foreach_get("co", co)
            p = co.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3]
            ob.data.calc_loop_triangles()
            f = np.empty(len(ob.data.loop_triangles) * 3, np.int32)
            ob.data.loop_triangles.foreach_get("vertices", f)
            f = f.reshape(-1, 3)
            if part == "collision":
                ground_only.append((p, f))
            else:
                V.append(p)
                F.append(f + n)
                n += len(p)
    top = BVHTree.FromPolygons(np.concatenate(V).tolist(), np.concatenate(F).tolist())
    k, gv, gf = 0, [], []
    for p, f in ground_only:                 # 걸어 다니는 바닥은 위를 보는 면만
        q = p[f]
        up = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
        up = np.abs(up[:, 2]) / np.maximum(np.linalg.norm(up, axis=1), 1e-9) > .7
        gv.append(p)
        gf.append(f[up] + k)
        k += len(p)
    ground = BVHTree.FromPolygons(np.concatenate(gv).tolist(), np.concatenate(gf).tolist())
    xs, zs = np.arange(LOW[0] + STEP / 2, HIGH[0], STEP), np.arange(LOW[1] + STEP / 2, HIGH[1], STEP)
    H, G = np.full((len(zs), len(xs)), np.nan, np.float32), np.full((len(zs), len(xs)), np.nan, np.float32)
    down = Vector((0, 0, -1))
    for j, z in enumerate(zs):
        for i, x in enumerate(xs):
            hit = top.ray_cast(Vector((x, -z, 40)), down)[0]
            if hit is not None:
                H[j, i] = hit.z
            y, low = 40.0, None              # 가장 낮은 바닥
            for _ in range(6):
                hit = ground.ray_cast(Vector((x, -z, y)), down)[0]
                if hit is None:
                    break
                low, y = hit.z, hit.z - .05
            if low is not None:
                G[j, i] = low
    np.savez(os.path.join(os.environ.get("OUT_DIR", "/root/build"), NAME + ".npz"), H=H, G=G)
    print("roofs", H.shape, np.nanpercentile(H, [1, 50, 99]).round(2), "ground", np.nanpercentile(G, [1, 50, 99]).round(2), np.isnan(G).mean().round(3))


def pack():
    """roofs의 결과를 그림으로 묶는다(bv)."""
    from PIL import Image
    from scipy.ndimage import gaussian_filter
    from textures import write_import
    d = np.load(os.path.join(os.environ.get("OUT_DIR", "/root/build"), NAME + ".npz"))
    H, G = d["H"], d["G"]
    z = np.arange(LOW[1] + STEP / 2, HIGH[1], STEP)[:, None]
    land = -0.0045 * np.clip(-z - 14, 0, 12)**2 - .108 * np.maximum(-z - 26, 0)      # 골목 끝에서 내려가는 땅
    G = np.where(np.isnan(G), -1.0 if CITY else land, G)
    H = np.fmax(H, G)
    dry = gaussian_filter(((H - G) > 1.3).astype(np.float32), 1.6)
    q = np.clip((H - FLOOR) / RANGE, 0, 1) * 65535
    q = q.astype(np.uint16)
    path = f"{GAME}/weather/textures/{NAME}.png"
    Image.fromarray(np.dstack([q >> 8, q & 255, (dry * 255).astype(np.uint16)]).astype(np.uint8)).save(path)
    write_import(path, 0, False, False)
    Image.fromarray((np.clip((H + 4) / (32 if CITY else 16), 0, 1) * 255).astype(np.uint8)).save(f"/tmp/{NAME}.png")
    print("dry", (dry > .5).mean().round(3))


def sounds(folder):
    def read(name):
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{folder}/{name}", "-ac", "2", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
        return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()

    def write(name, x, quality=4):
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), f"{GAME}/weather/sounds/{name}.ogg"],
                       input=x.astype(np.float32).tobytes(), check=True)

    def loop(x, length, blend=2.0):
        """끝을 앞에 겹쳐 이음매를 없앤다."""
        n, b = int(length * R), int(blend * R)
        out = x[:n].copy()
        t = np.linspace(0, np.pi / 2, b)[:, None]
        out[:b] = out[:b] * np.sin(t) + x[n:n + b] * np.cos(t)
        return out

    def level(x, rms):
        x = x * rms / np.sqrt((x**2).mean())
        return np.tanh(x / .8) * .8

    write("rain", level(loop(read("rain/1.ogg"), 24), .11))
    write("drizzle", level(loop(read("rain/3.ogg"), 28), .07))
    t = read("sfx2/sfx100v2_thunder_01.ogg")
    F = np.fft.rfft(np.concatenate([t, np.zeros((3 * R, 2), np.float32)]), axis=0)
    f = np.fft.rfftfreq(len(t) + 3 * R, 1 / R)[:, None]
    far = np.fft.irfft(F / (1 + (f / 260)**2), axis=0)            # 먼 천둥은 높은 소리가 깎인다
    rng = np.random.default_rng(3)
    echo = np.zeros_like(far)
    for i in range(26):
        at = int(rng.uniform(0, 2.6) * R)
        echo[at:] += far[: len(far) - at] * rng.uniform(.1, .5) * np.exp(-at / R / 1.5)
    write("thunder", level(far + echo * .8, .12))


{"sky": sky, "roofs": roofs, "pack": pack, "sounds": lambda: sounds(sys.argv[2])}[sys.argv[1]]()
