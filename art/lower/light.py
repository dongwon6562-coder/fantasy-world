"""집 안의 구운 빛을 합친다. 빵집(../bakery/light.py)과 같은 셰이더를 쓰므로 같은 네 장을 만든다.

/root/bv/bin/python light.py <크기>
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "../bakery"), os.path.join(HERE, "../alley")]
import light as bakery   # noqa: E402
from light_tools import calm   # noqa: E402
from lightmap import denoise   # noqa: E402

bakery.GAME = os.path.join(HERE, "../../game/lower/home")
OUT = os.environ.get("OUT_DIR", "/root/build") + "/lower"


def main(size, lamplight=3.2):
    sky, sun, lamp, fire = (np.load(f"{OUT}/lm_home_{k}_{size}.npy").astype(np.float32) for k in ("sky", "sun", "lamp", "fire"))
    k = size / 2048
    sky = denoise(calm(sky), 1.8 * k).mean(-1, keepdims=True)
    # 구석에는 눈이 익은 만큼 빛을 보탠다
    lamp = denoise(np.minimum(lamp, 8), 1.4 * k).mean(-1, keepdims=True)
    lamp = lamp * (1 + .9 / (1 + lamp * 10)) * np.array([1.0, .56, .22], np.float32)
    save = lambda name, a: bakery.save(name, np.minimum(a, 10), size)
    save("lightmap", sky * np.array([3.4, 2.5, 2.1], np.float32) + lamp * 2.4)
    save("nightmap", sky * np.array([.26, .35, .56], np.float32) + lamp * lamplight)
    save("daymap", sky * (1 + .8 / (1 + sky * 10)) * np.array([5.0, 5.2, 5.4], np.float32) + denoise(sun * np.array([4.6, 4.25, 3.6], np.float32), .9 * k) + lamp * .5)
    fire = denoise(calm(np.minimum(fire, 14)), 1.9 * k) * 1.9
    save("firemap", fire * (.62 + 2.6 / (1 + fire.max(-1, keepdims=True) * 6)))


if __name__ == "__main__":
    main(int(sys.argv[1]))
