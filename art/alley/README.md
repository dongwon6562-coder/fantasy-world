# 골목 만들기

`game/alley/models`와 `game/alley/textures`는 이 폴더의 스크립트가 만든 결과물이다. 손으로 고치지 말고 스크립트를 고쳐 다시 만든다.

준비: Python 3.13, `pip install bpy numpy scipy pillow`. 원본 스캔 에셋(`../CREDITS.md`)을 `PH_DIR`에 받는다.
재질은 `tex/<이름>/{Diffuse,nor_gl,Rough,AO,Displacement}`, 모형은 `mod/<이름>/<이름>.gltf`, 잎 투명도는 `mod/<이름>/alpha.png`,
하늘은 `hdri/<이름>.npy`에 둔다. 중간 결과는 `OUT_DIR`에 쌓인다.

순서:

1. `tree.py island_tree_01 900 14000 cards`, `tree.py tree_small_02 700 9000 cards`, `tree.py tree_small_02 700 900 low`(먼 나무): 나무를 휴대폰용으로 줄인다.
   `grass.py`: 들판에 심을 풀과 들꽃 카드를 찍는다.
2. `sky.py`: 하늘을 노을 색으로 보정한다.
3. `textures.py`: 재질을 묶는다.
4. `assemble.py models`, `assemble.py geometry`: 장면을 짜서 glb로 내보낸다. 배치는 `layout.py`, 식물과 풍경은 `nature.py`.
5. `assemble.py bake sky|sun|lamp 2048 <샘플>`, `lightmap.py 2048`: 간접광을 굽는다. 모양을 바꾸면 다시 구워야 한다.
   골목과 광장은 서로의 빛을 가리므로, 광장(`../square`)의 모양을 먼저 뽑아 둔다. `lightmap.py`, `night.py`, `day.py light`는 끝에 `square`를 붙이면 광장의 것을 섞는다.

6. `night.py 2048`: 별이 뜬 하늘과, 달빛과 등불로 섞은 밤의 라이트맵을 만든다. 5번 결과를 그대로 쓴다. 하늘 원본은 `hdri/qwantani_night_puresky.npy`(4096 x 2048).

7. `day.py sky`, `assemble.py bake daysky|daysun 2048 <샘플>`, `day.py light 2048`: 낮의 하늘과 낮의 라이트맵. 하늘 원본은 `hdri/kloofendal_48d_partly_cloudy_puresky.npy`.
   게임은 노을, 밤, 낮의 라이트맵 세 장을 때에 맞춰 섞는다.

8. `../pack_light.gd`: `.hdr`를 게임이 읽는 `.res`로 압축한다. `.hdr`를 새로 만들 때마다 돌린다(명령은 파일 첫머리).

아침 새소리는 `birds.py`로 만든다. 여관의 바깥은 `inn.py`, 안은 `../inn`에서 만든다.

노을 때 해의 방향은 `assemble.py`의 `SUN_AZ`, `SUN_EL`과 `game/alley/alley.tscn`의 Sun이 같아야 한다.
