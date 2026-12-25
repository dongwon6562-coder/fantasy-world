"""../inn/build_inn.py probes로 잰 빛을 게임이 읽는 표로 옮긴다. 세기는 ../inn/light.py와 똑같이 맞춘다.

/root/bv/bin/python probe_light.py      game/home/light.json
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../inn"))
import build_inn as inn   # noqa: E402

if __name__ == "__main__":
    sky, lamp = (np.load(f"{inn.OUT}/probes_{k}.npy").astype(float) for k in ("sky", "lamp"))
    good = (sky + lamp * 6).max(-1) > .02                      # 침대 속처럼 막힌 곳은 이웃의 빛으로 채운다
    for a in (sky, lamp):
        ok = good.copy()
        while not ok.all():
            for i, j, k in np.argwhere(~ok):
                box = tuple(slice(max(q - 1, 0), q + 2) for q in (i, j, k))
                if ok[box].any():
                    a[i, j, k] = a[box][ok[box]].mean(0)
                    ok[i, j, k] = True
    print("filled", (~good).sum())
    lamp = lamp * 6 / (1 + lamp * 4.5) + .028
    v = np.stack([np.minimum(sky, 6), lamp], -1)               # x, y, z(높이), 쪽, 빛
    # 게임의 축으로: x 그대로, 높이가 y, 앞뒤가 -z. 쪽은 +x -x +y -y +z -z
    v = v[:, ::-1][..., [0, 1, 4, 5, 3, 2], :].transpose(3, 1, 2, 0, 4)
    X, Y, Z = inn.PROBES
    out = dict(size=[len(X), len(Z), len(Y)], low=[X[0], Z[0], -Y[-1]], high=[X[-1], Z[-1], -Y[0]], light=np.round(v.ravel() * 1000).astype(int).tolist())
    path = os.path.join(HERE, "../../game/home/light.json")
    json.dump(out, open(path, "w"), separators=(",", ":"))
    print(v.shape, os.path.getsize(path) // 1024, "KB", {k: np.round(q, 3).tolist() for k, q in out.items() if k != "light"})
