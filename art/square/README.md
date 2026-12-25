# 마을 광장 만들기

골목의 남쪽 끝, 열린 문 밖에 있는 광장. `game/square/models`와 `game/square/textures`는 이 폴더의 스크립트가 만든 결과물이다.
벽돌, 지붕, 창 같은 부품과 재질은 `../alley`의 것을 그대로 쓴다. 준비물도 같다.

- `cottage.py`: 치수(`House`)를 받아 반목조 집 한 채를 짓는다. 집마다 폭, 층 높이, 창과 문의 자리, 회벽과 덧문의 색이 다르다.
- `square.py`: 바닥, 집 다섯 채, 종탑, 우물, 큰 나무를 두른 의자, 가판대 넷, 수레, 소식판의 배치. 좌표는 골목과 같다(+y가 골목 안쪽, 게임에서는 z = -y).
- `build_square.py`: 장면을 짜고 내보내고 굽는다.

순서:

1. `build_square.py geometry`: glb 세 개를 내보낸다. 골목 쪽 땅과 먼 나무는 `../alley/nature.py`가 광장 자리를 비워 두고 심는다.
2. `build_square.py bake sky|sun|lamp|daysky|daysun 2048 <샘플>`: 골목을 가림막으로 세워 두고 굽는다. 한 장에 3분쯤 걸린다.
3. `../alley/lightmap.py 2048 square`, `../alley/night.py 2048 square`, `../alley/day.py light 2048 square`, 그리고 `../pack_light.gd`.

`build_square.py look <이름>:<눈 x,y,z>:<볼 곳 x,y,z>`로 게임을 켜지 않고 모양만 본다.

가판대나 집을 옮기면 주민이 걷는 길(`game/people/square_route.gd`)과 서는 자리(`game/people/residents/*.json`), 밤의 등불(`game/alley/alley.gd`)도 함께 고친다.
