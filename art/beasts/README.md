# 짐승 만들기

늑대는 가져온 모형 없이 식으로 빚는다. 좌표는 미터, y가 위, 머리가 +z다. 중간 파일은 저장소 밖 작업 폴더에 둔다.

1. `wolf_body.py <작업 폴더>` 근육과 뼈대를 둥근 덩어리로 빚어 면으로 바꾸기(`numpy scikit-image fast-simplification`)
2. `wolf_fur.py <작업 폴더> game/beasts/textures/fur.webp` 귀, 눈, 이빨, 발톱, 털, 무늬(`scipy pillow opencv-python`)
3. `wolf_build.py <작업 폴더> game/beasts/models/wolf.glb` 뼈대를 달아 내보내기(`bpy`)
4. `sounds.py <받은 폴더> game` 울음, 으르렁거림, 불 마법, 다친 몸의 소리(`numpy scipy`, ffmpeg)

게임 쪽: `wolf_look.gd` 재질, `wolf_body.gd` 걸음새와 몸짓, `wolf.gd` 밤마다 하는 행동. 뼈의 축은 사람과 같이 모델 축에 맞춰져 있다.
`fur_near`는 가까울 때만 그리는 촘촘한 털이다.

바위등(유적의 짐승)은 늑대의 뼈대를 함께 쓴다.

1. `rock_body.py <작업 폴더>` 몸을 빚고 돌판의 자리를 정한다(`numpy scikit-image fast-simplification`)
2. `rock_build.py <작업 폴더> game/beasts/models/rockback.glb` 돌판, 발톱, 이빨을 얹어 내보낸다(`bpy`). 돌판은 Poly Haven의 rock_moss_set_02
3. 소리는 `../ruin/sounds.py`

게임 쪽: `rock_body.gd` 몸짓, `rockback.gd` 행동.
