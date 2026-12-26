# 그리는 양 줄이기

모형을 새로 만들거나 고친 다음에 돌린다. 눈에 보이는 모습은 그대로 두고, iPhone이 한 장에 그리는 삼각형만 줄인다.

1. `python slim.py alley | square | lower` 작은 소품과 기와의 삼각형을 덜어 낸다. `art/alley/assemble.py`나 `art/square/build_square.py`, `art/lower/build_lower.py`로 배경을 다시 만든 다음에 한 번만 돌린다. bpy가 든 파이썬으로 돌린다.
2. `python shade.py alley | square | lower` 배경의 그림자만 드리우는 `shade.glb`를 만든다. 어떤 물건이 그림자를 드리우는지는 `game/alley/alley.gd`의 `_dress`와 맞춰야 한다.
3. `godot --headless --path game --import`
4. `godot --headless --path game -s ../art/light/light.gd -- <이름> <이름> ...` 사람마다 `<이름>_light.res`와 `<이름>_far.res`를 만든다. 사람의 모형을 고쳤으면 꼭 다시 돌린다. 안 돌리면 멀리서는 옛 모습이 보인다.

사람은 6.5m(`PersonLook.LIGHT_FROM`)보다 멀면 가벼운 모형으로, `PersonLook.FAR_FROM`보다 멀면 그림 한 장 없이 정점 색만 입힌 한 덩어리로 바뀐다. 그보다 멀리 있는 사람은 가까이 올 때까지 자세한 모형을 읽어 들이지 않는다(`game/people/resident.gd`). 뼈로 움직이는 모형은 정점을 눌러 담으면(COMPRESS_ATTRIBUTES) 화면이 깨진다.

삼각형 수를 잴 때는 화면의 폭을 iPhone(2556)에 맞춘다. 작은 창에서 재면 엔진이 모형을 더 간단히 그려서 실제보다 훨씬 적게 나온다.

| 화질 Q2에서 본 곳 | 전 (모습 + 그림자) | 후 |
|---|---|---|
| 골목 | 135만 + 125만 | 96만 + 35만 |
| 광장 입구 | 127만 + 92만 | 85만 + 32만 |
| 광장 끝에서 본 전체 | 183만 + 121만 | 123만 + 42만 |
