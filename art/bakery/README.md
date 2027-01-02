# 빵집 안 만들기

`game/bakery/models`, `textures`, `sounds`는 이 폴더의 스크립트가 만든 결과물이다. 손으로 고치지 말고 스크립트를 고쳐 다시 만든다.
좌표와 도구(`geo.py`, `layout.py` 등)는 `../alley`와 함께 쓴다. 방은 골목의 집 안 제자리에 들어 있어, 문을 열면 끊김 없이 이어진다.

준비는 `../alley/README.md`와 같다. 중간 결과는 `OUT_DIR`(기본 `/root/build/bakery`)에 쌓인다.

순서:

1. `sacks.py 0|1|2`: 밀가루 자루 세 개를 천 시뮬레이션으로 만든다(하나에 2분쯤).
2. `loaves.py`: 길쭉한 빵의 껍질 그림과 모형.
3. `surfaces.py`: 새 재질과 소품 그림을 줄이고 묶는다.
4. `build_room.py models`, `build_room.py geometry`: 방을 짜서 glb로 내보낸다. 배치는 `room.py`.
5. `build_room.py bake sky|sun|lamp|fire 2048 <샘플>`, `light.py 2048`: 빛을 굽는다. 모양을 바꾸면 다시 구워야 한다.
   노을 때의 창빛과 등불은 `lightmap.hdr`, 밤의 달빛과 등불은 `nightmap.hdr`, 낮의 창빛은 `daymap.hdr`, 화덕 빛은 `firemap.hdr`이다. 화덕 빛은 게임에서 세기를 바꿔 일렁이게 한다.
6. `../pack_light.gd`: 구운 `.hdr`를 게임이 읽는 `.res`로 압축한다. `.hdr`를 새로 만들 때마다 돌린다(명령은 파일 첫머리).
7. `sounds.sh <받은 폴더> ../../game/bakery/sounds`: 소리를 다듬는다.
8. `reshape.py`: 반죽과 밀가루 자루의 모양을 다듬는다. 4번으로 방을 다시 내보냈을 때마다 한 번. 빛은 다시 굽지 않아도 된다.

`room.py`의 묶음 이름(`door`, `oven`, `dough0~5`, `take0~2`)은 `game/bakery`의 스크립트가 찾아 쓴다.
빵집 문의 바깥 면은 `../alley/layout.py`에서 `door` 묶음으로 만든다.
