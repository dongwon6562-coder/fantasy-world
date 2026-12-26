# 날씨 만들기

비 오는 하늘 그림, 지붕 높이 그림, 빗소리. 결과물은 `game/weather`에 들어간다. 스크립트는 `weather.py`이고 쓰는 법은 파일 머리에 있다.

게임 쪽:

- `weather.gd`(자동 실행 `Weather`): 맑음, 흐림, 이슬비, 비, 안개를 차례로 고르고 구름, 비, 안개, 젖은 정도를 셰이더에 알린다. 첫날에 한 번은 꼭 비가 온다. 자고 일어나면 바뀌어 있다.
- `rain.gd` 빗줄기와 튀는 물방울, 빗소리. 처마 밑에서는 `roofs.png`(위에서 본 지붕 높이)를 보고 비를 지운다. 큰 도시에서는 `roofs_city.png`로 바꿔 쓴다. 건물을 옮기면 이 그림을 다시 만든다(`roofs`, `pack`, 도시는 뒤에 `city`).
- `shaders/wet.gdshaderinc` 젖은 돌과 웅덩이. 바깥 재질은 모두 이것을 거친다.
- 주민은 `people/resident_errand.gd`, `neighbor_errand.gd`에서 비를 피한다. 차양 밑 가판의 상인과 경비병은 그대로 일한다.
