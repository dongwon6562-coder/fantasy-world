# 여관 안 만들기

`game/inn/models`와 `game/inn/textures`는 이 폴더의 스크립트가 만든 결과물이다. 손으로 고치지 말고 스크립트를 고쳐 다시 만든다.
건물의 바깥은 `../alley/inn.py`이고, 자리와 창과 문의 크기도 거기서 정한다. 준비는 `../alley/README.md`와 같다.
중간 결과는 `OUT_DIR`(기본 `/root/build/inn`)에 쌓인다.

순서:

1. `bedding.py`: 침대의 요, 베개, 이불을 천 시뮬레이션으로 만든다.
2. `surfaces.py`: 새 재질과 소품 그림을 줄이고 묶는다. 골목이나 빵집에 있는 것은 그쪽 그림을 쓴다.
3. `build_inn.py models`, `build_inn.py geometry`: 방을 짜서 glb로 내보낸다. 배치는 `rooms.py`.
4. `build_inn.py bake sky|lamp|fire 2048 <샘플>`, `light.py 2048`: 빛을 굽는다. 모양을 바꾸면 다시 구워야 한다.
   하늘빛, 등불, 벽난로 빛의 밝기를 그림 하나의 빨강, 초록, 파랑에 담고(1층과 2층에 한 장씩), 빛깔은 게임이 때에 맞춰 곱한다.
   창으로 드는 햇살은 굽지 않는다. `game/inn/shaders/room.gdshader`가 해의 방향으로 창이 보이는지 따져 그린다.
   창의 자리를 옮기면 그 셰이더의 숫자도 고친다.
   내 방의 가구처럼 옮길 수 있는 물건은 여기서 굽지 않는다. `build_inn.py probes sky|lamp|fire <샘플>`이 방 안 곳곳의 빛을 재고,
   `../home/probe_light.py`가 그것을 표로 묶는다. 그 물건들은 `../home/README.md`에 있다.
5. `../pack_light.gd`: 구운 `.hdr`를 게임이 읽는 `.res`로 압축한다.

묶음 이름(`hall`, `loft`, `mine`, `front_door`, `room_door`)은 `game/inn/inn.gd`가 찾아 쓴다.

주점의 밤:

- `tavern_sounds.py` 손뼉과 잔 부딪는 소리(`game/inn/sounds`)
- 규칙은 `game/inn/tavern.gd`(탁자 이야기, 건배, 웃음, 노래, 플레이어의 자리), `game/inn/ale.gd`(플레이어의 맥주), `game/people/mug.gd`(손님의 술잔). 누가 어느 밤에 어디 앉는지는 주민 json의 `inn`(`seat` 엉덩이 자리, `sit` 앉는 높이, `at` 앉기 전에 서는 곳).
- 난롯가의 의자 둘과 작은 탁자, 긴 탁자의 냄비와 그릇은 `rooms.glb`에서 바로 옮겼고 `build_inn.py`에도 같은 숫자를 적었다. 빛은 다시 굽지 않았으므로 더 크게 옮기려면 구워야 한다.
