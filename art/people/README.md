# 사람 만들기

빵집 주인(`baker`), 이웃 마르타(`neighbor`), 여관 주인(`innkeeper`)을 만드는 스크립트. `body.py`, `skin_maps.py`, `hair.py`의 마지막 인자로 누구를 만들지 고른다. 결과물은 `game/people`에 들어간다. 좌표는 GNM 그대로(미터, y가 위, 얼굴은 +z)다.

필요한 것: [Google GNM](https://github.com/google/GNM) 저장소, MakeHuman CC0 피부와 눈 사진, Blender 파이썬 모듈(`bpy`)이 든 환경과
`numpy scipy pillow opencv-python`이 든 환경. 만드는 중간 파일은 저장소 밖 작업 폴더에 둔다.

순서(앞 단계를 바꾸면 뒤 단계를 모두 다시 돌린다):

1. `body.py` 체형, 얼굴, 표정, 자세, 뼈대(`rig.npz`)
2. `skin_transfer.py`, `skin_arms.py`, `skin_maps.py`, `pores.py` 피부 그림
3. `weave.py` 천과 가죽 무늬
4. `clothes.py` 바지 → 셔츠 → 앞치마(마르타는 `gown` → `skirt`, `veil`. 여관 주인은 바지 → 셔츠 → `vest` → 앞치마, 목둘레를 `NECK=.070`으로 낮춘다), 모자와 신발은 아무 때나. 바구니는 `basket.py`
5. `hair.py` 수염, 눈썹, 속눈썹, 머리카락
6. `build.py` 모두 모아 가림을 굽고, 뼈대와 표정을 붙여 GLB로 내보내기
7. `voice.py` 대사를 소리와 입 모양 정보로 만들기(`game/people/talk/baker.json`은 M2, `talk/neighbor/neighbor.json`은 F5, `talk/innkeeper/innkeeper.json`은 M5 목소리)

그림을 새로 가져올 때는 밉맵을 켠다. 끄면 천과 털이 멀리서 자글거린다.

빵과 플레이어의 손:

- `bread.py` 빵 껍질과 속살 그림, 베어 문 모형, 술통에 덮는 천
- `coins.py` 동전 소리(`game/system/coins.ogg`)
- `player_arm.py` 빵을 받쳐 든 오른손과 소매(`mesh`로 모양을 뽑고 `glb`로 내보낸다)

게임 쪽:

- `person_look.gd` 재질, `person_poses.gd` 사람마다 다른 자세와 몸짓, `person_body.gd` 움직임, `person_walk.gd` 걷기와 치마
- `person_talk.gd` 대화의 바탕. 사람마다의 말은 `baker_talk.gd`, `neighbor_talk.gd`, `innkeeper_talk.gd`(방값, 심부름, 늑대 의뢰). 돈은 `system/purse.gd`
- `person_errand.gd` 일과의 바탕. 하루 일은 `baker_errand.gd`, `neighbor_errand.gd`, `innkeeper_errand.gd`

뼈는 모두 모델 축에 맞춰져 있다. 치마나 앞치마는 허리에 매단 뼈 여덟(`skirt_0`이 앞, 왼쪽으로 돈다)이 다리에 밀려 움직인다.
