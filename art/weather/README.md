# 날씨 만들기

비 오는 하늘 그림, 지붕 높이 그림, 빗소리. 결과물은 `game/weather`에 들어간다. 스크립트는 `weather.py`이고 쓰는 법은 파일 머리에 있다.

게임 쪽:

- `weather.gd`(자동 실행 `Weather`): 맑음, 흐림, 이슬비, 비, 안개를 차례로 고르고 구름, 비, 안개, 젖은 정도를 셰이더에 알린다. 첫날에 한 번은 꼭 비가 온다. 자고 일어나면 바뀌어 있다.
- `rain.gd` 빗줄기와 튀는 물방울, 빗소리. 처마 밑에서는 `roofs.png`(위에서 본 지붕 높이)를 보고 비를 지운다. 큰 도시에서는 `roofs_city.png`로 바꿔 쓴다. 건물을 옮기면 이 그림을 다시 만든다(`roofs`, `pack`, 도시는 뒤에 `city`).
- `shaders/wet.gdshaderinc` 젖은 돌과 웅덩이. 바깥 재질은 모두 이것을 거친다.
- 주민은 `people/resident_errand.gd`, `neighbor_errand.gd`에서 비를 피한다. 차양 밑 가판의 상인과 경비병은 그대로 일한다.

## 계절과 겨울

- `game/weather/season.gd`(자동 실행 `Season`): 한 해 24일, 계절마다 6일. `Day.count`에서 셈하고 `season`(단풍, 진 잎, 새봄, 시든 풀)을 셰이더에 알린다. 추운 정도는 `cold()`.
- `game/weather/shaders/snow.gdshaderinc`: 쌓인 눈. 바깥 재질은 모두 이것을 거친다. 눈의 빛깔은 `SNOW` 하나로 맞춘다.
- `twigs.py`: 잎이 진 나무에 보이는 잔가지 그림. `snow_steps.py`: 눈 밟는 소리(녹음 없이 셈으로 만든다).
- `footprints.gd`: 플레이어와 가까운 주민의 발자국, 입김.
- 추위는 `game/player/warmth.gd`, 화면의 서리는 `player/frost.gdshader`. `warm_fires` 묶음에 든 불(HearthFire) 곁에서 데워진다.
- 주민의 겨울 덧옷은 `art/people/cape.py`(몸에 맞춰 짓기)와 `cape.gd`(묶기), 게임에서는 `people/cape.gd`. 새 주민을 만들면 둘을 다시 돌린다. 장비 화면의 긴 망토는 `LONG=.62`로 만든다.
