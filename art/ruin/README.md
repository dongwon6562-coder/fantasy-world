# 옛 유적 만들기

숲 너머의 무너진 돌 마당과 그 아래의 지하. 결과물은 `game/ruin`에 들어간다. 누가 왜 지었는지는 아직 정하지 않았으므로 게임의 글에서도 단정하지 않는다.

순서(`bv`는 `bpy`가 든 파이썬, `gv`는 numpy, scipy가 든 파이썬):

1. `../forest/plan.py`가 유적의 자리, 둔덕, 땅의 구멍 둘(계단과 무너진 천장)을 정한다. 바꾸면 `../forest/forest.py land`부터 다시 돌린다
2. `ruin.py textures`(bv): 돌과 새긴 소용돌이의 그림. 돌은 Poly Haven의 rock_boulder_dry
3. `ruin.py model`(bv): 돌을 하나씩 쌓은 모형(`ruin.glb`)과 부딪히는 상자(`plan.json`)
4. `sounds.py`(gv, ffmpeg): 지하의 울림, 바람 마법, 돌 무너지는 소리, 바위등의 소리. 모두 계산으로 만든다

비탈의 부딪히는 상자는 위쪽 끝이 윗바닥의 모서리와 같은 높이여야 한다. 낮으면 플레이어가 모서리에 걸려 올라오지 못한다.

게임 쪽:

- `ruin.gd` 모형 놓기, 지하인지 알아보기, 바깥을 쉬게 하기. 빛 마법의 그림자는 상자로 만든 성긴 모형이 드리운다
- `ruin_finds.gd` 막힌 길, 화로, 새긴 돌(바람 마법을 배움), 푸른 돌, 새김돌, 은화
- `shaders/ruin.gdshaderinc` 계단과 무너진 천장으로 드는 빛을 그 자리에서 셈한다. 구멍의 자리는 `plan.py`와 같게 고친다
- `../beasts/rockback.gd` 홀에 사는 바위등의 행동. 기둥과 화로의 자리(`BLOCKS`)는 `ruin.py`와 같게 고친다
- `../player/wind_spell.gd` 바람 마법. 바람을 맞는 것은 "windblown" 그룹에 든다
- `../system/magic.gd` 마법이 자라는 정도, `../system/finds.gd` 찾은 물건과 소문
