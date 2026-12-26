"""손을 모으고 허리에 얹는 자세를 위해, 완성한 모형에서 허리의 앞, 뒤, 옆을 재어 game/people/residents/measure/<이름>.json에 적는다.

python waist.py <이름> ...
"""
import json
import os
import sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, f"{HERE}/../light")
from pack import Model  # noqa: E402

GAME = os.environ.get("GAME_PEOPLE") or os.path.abspath(f"{HERE}/../../game/people")
OVER = ("cloth__", "steel__c", "steel__mail", "leather__belt")
for name in sys.argv[1:]:
    path = f"{GAME}/residents/measure/{name}.json"
    measure, m = json.load(open(path)), Model(f"{GAME}/models/{name}.glb")
    points = np.concatenate([m.view(p["attributes"]["POSITION"]) for mesh in m.j["meshes"] if mesh["name"].startswith(OVER) for p in mesh["primitives"]])
    size = measure["height"] / 1.73; low = .525 * measure["height"]          # 엉덩이뼈의 높이
    ring = points[(np.abs(points[:, 1] - low - .06 * size) < .045 * size) & (np.abs(points[:, 0]) < .21 * size)]
    middle = ring[np.abs(ring[:, 0]) < .07 * size]
    measure["waist"] = [round(float(x), 3) for x in (middle[:, 2].max(), middle[:, 2].min(), np.abs(ring[:, 0]).max(), low)]
    json.dump(measure, open(path, "w"))
    print(name, measure["waist"])
