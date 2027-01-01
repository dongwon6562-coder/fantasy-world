"""길의 검사. gv python check.py <칸의 폴더>: 물에 잠긴 길과 걸어 오를 수 없는 비탈을 찾는다"""
import numpy as np, json, sys
from scipy import ndimage as nd
F = sys.argv[1]; B = json.load(open(F + "/base.json")); have = set(map(tuple, B["have"])); d = np.load("/root/build/wilds/ways.npz"); p, n = d["p"], d["n"]; memo = {}
LOW, UNIT = -80., .02


def cell(i, j):
    if (i, j) not in memo:
        b = open(f"{F}/{i}_{j}.bin", "rb").read(); h = np.frombuffer(b, np.uint16, 65536).reshape(256, 256); rest = len(b) - 128 * 128 * 4; w = np.frombuffer(b, np.uint16, 128 * 128, rest).reshape(128, 128); memo[i, j] = h * UNIT + LOW, w * UNIT + LOW, w > 0
    return memo[i, j]


def look(x, z):
    u, v = (x - B["x"]) / 1024, (z - B["z"]) / 1024; i, j = int(u), int(v)
    if (i, j) not in have: return None
    h, w, on = cell(i, j); a, b = np.clip((u - i) * 256 - G, 0, 255), np.clip((v - j) * 256 - G, 0, 255); y = float(nd.map_coordinates(h, [[b], [a]], order=1, mode="nearest")[0]); k = int(b // 2), int(a // 2)
    return y, (float(w[k]) if on[k] else -999.)


G = 0.; wet, steep, s = [], [], 0; br = d["bridges"]
for m in n:
    l = p[s:s + m]; s += m; last = None
    for q in l:
        if 64 < q[0] < 2144 and -1810 < q[1] < 4222: last = None; continue
        r = look(q[0], q[1])
        if r is None: last = None; continue
        e = np.hypot(br[:, 0] - q[0], br[:, 1] - q[1]) - br[:, 4] / 2; on = e.min() < 2
        if not on and r[1] - r[0] > .5: wet.append((*q[:3].round(1), round(r[1] - r[0], 1), round(e.min())))
        if last is not None and not on and abs(r[0] - last) / 4 > .75: steep.append((*q[:3].round(1), round(abs(r[0] - last) / 4, 2), round(e.min())))
        last = None if on else r[0]
for name, l in (("잠긴 길", wet), ("가파른 길", steep)):
    print(name, len(l)); seen = []
    for v in sorted(l, key=lambda v: -v[3]):
        if all(np.hypot(v[0] - o[0], v[1] - o[1]) > 60 for o in seen): seen.append(v)
    print("  곳", len(seen), [tuple(map(float, v)) for v in seen[:14]])
