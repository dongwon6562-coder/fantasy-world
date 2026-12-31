# 큰 지도

- `world_plan.py <대륙> <아우렌펠트>` 대륙을 실제 거리로 잰 지도(66 x 37km, 1,850km²)와 아우렌펠트를 만드는 순서.
- `first_land.py <그림>` 첫 출시 땅(약 6.2 x 6km)의 강, 큰길, 마을, 칸 열 개. 칸마다의 자세한 지도는 `../wilds/<칸>_concept.py`에서 여기의 강과 길의 자리를 이어받아 그린다.
- `aurenfeld_land.py shape|paint <그림>|check|view <폴더> [이름]` 아우렌펠트 전체(319km²)의 지형. 먼저 world_plan.py의 땅 모양을 `OUT_DIR/wilds/world.npz`로 저장해 둔다(`save`). 산줄기, 강, 호수, 고장, 마을 터를 손으로 정하고 물이 깎는 셈이 골짜기를 낸다. shape는 35초, paint는 30초. check는 거꾸로 흐르는 물과 비탈에 걸린 마을을 찾는다. 자리는 큰 도시에서 잰 km이고 바다의 높이는 -30m.

새 땅은 이 지도에 있는 칸 안에서만 만든다.
