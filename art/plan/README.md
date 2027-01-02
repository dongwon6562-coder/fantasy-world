# 큰 지도

- `world_plan.py <대륙> <아우렌펠트>` 대륙을 실제 거리로 잰 지도(66 x 37km, 1,850km²)와 아우렌펠트를 만드는 순서.
- `first_land.py <그림>` 첫 출시 땅(약 6.2 x 6km)의 강, 큰길, 마을, 칸 열 개. 칸마다의 자세한 지도는 `../wilds/<칸>_concept.py`에서 여기의 강과 길의 자리를 이어받아 그린다.
- `aurenfeld_land.py shape|paint <그림>|check|view <폴더> [이름]` 아우렌펠트 전체(319km²)의 지형. 먼저 world_plan.py의 땅 모양을 `OUT_DIR/wilds/world.npz`로 저장해 둔다(`save`). 산줄기, 강, 호수, 고장, 마을 터를 손으로 정하고 물이 깎는 셈이 골짜기를 낸다. shape는 35초, paint는 30초. check는 거꾸로 흐르는 물과 비탈에 걸린 마을을 찾는다. 자리는 큰 도시에서 잰 km이고 바다의 높이는 -30m.

새 땅은 이 지도에 있는 칸 안에서만 만든다.

## 나라 전체의 밑땅을 게임에 까는 순서

지도(aurenfeld_land.py)를 고치면 아래를 차례로 다시 한다(모두 3분쯤). 중간 파일은 `OUT_DIR/wilds`와 `OUT_DIR/country`에 둔다.

1. `aurenfeld_land.py shape` 지형의 높이와 물길.
2. `base.py ways` 강줄기와 길 221km, 다리의 자리. 길은 물가로 비켜 가고(ashore), 만나는 길끼리 높이를 맞춘다(meet).
3. `base.py cells <칸>` 1,024m 칸마다 4m 간격의 높이, 풀, 밭, 숲, 물.
4. `pack.gd`(Godot) 칸을 `game/country/`에 담는다.
5. `join.py <지은 땅의 원본> <칸>` 이미 지은 1m 땅의 가장자리를 나라의 땅에 맞춘다. 그다음 `../wilds/pack.gd`.
6. `check.py <칸>` 물에 잠긴 길과 걸어 오를 수 없는 비탈을 찾는다. 잠긴 길은 0이어야 한다.
7. `P=village godot --headless --path game -s ../art/plan/buried.gd` 밑땅이 옛 마을의 바닥보다 높은 데를 센다(city, wood, village, mount). 0이어야 한다(숲은 땅속 유적 때문에 71, 산은 벌판과 맞닿은 가장자리에서 7). 0.1.67~0.1.71에서 이것을 안 재서 첫 골목이 흙에 묻혔다.

게임에서는 `game/country/country.gd`가 둘레의 4 x 4칸만 읽는다. 지은 땅(Wilds.AREA)과 옛 마을, 산(Country.TOWN, MOUNT) 안에서는 저마다의 땅이 보인다.
