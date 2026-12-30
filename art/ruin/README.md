# 옛 유적 만들기

숲 너머의 무너진 돌 마당과 그 아래의 지하. 결과물은 `game/ruin`에 들어간다. 사람과 몬스터가 함께 살던 옛 나라의 도시였지만 이제 아무도 기억하지 못한다. 그 이야기는 홀의 벽화(`../lore/README.md`)만 말해 준다.

순서(`bv`는 `bpy`가 든 파이썬, `gv`는 numpy, scipy가 든 파이썬):

1. `../forest/plan.py`가 유적의 자리, 둔덕, 땅의 구멍 둘(계단과 무너진 천장)을 정한다. 바꾸면 `../forest/forest.py land`부터 다시 돌린다
2. `ruin.py textures`(bv): 돌과 새긴 소용돌이의 그림. 돌은 Poly Haven의 rock_boulder_dry
3. `ruin.py model`(bv): 돌을 하나씩 쌓은 모형(`ruin.glb`)과 부딪히는 상자(`plan.json`)
4. `sounds.py`(gv, ffmpeg): 지하의 울림, 바람 마법, 돌 무너지는 소리, 바위등의 소리. 모두 계산으로 만든다. 소리를 짓는 함수는 `tones.py`에 있다
5. `deep.py`(bv): 푸른 돌의 방 너머, 더 깊은 지하(`deep.glb`)와 자리(`deep.json`). `ruin.py`의 돌 쌓는 함수를 가져다 쓴다. 두 모형의 노드 이름이 겹치면 부딪히는 상자가 엉키므로 이쪽 돌은 `block0`부터 이름을 붙인다
6. `deep_sounds.py`(gv, ffmpeg): 돌문과 쇠창살, 창 함정, 빈 갑옷과 돌지기의 소리

비탈의 부딪히는 상자는 위쪽 끝이 윗바닥의 모서리와 같은 높이여야 한다. 낮으면 플레이어가 모서리에 걸려 올라오지 못한다.

게임 쪽:

- `ruin.gd` 모형 놓기, 지하인지 알아보기, 바깥을 쉬게 하기. 빛 마법의 그림자는 상자로 만든 성긴 모형이 드리운다
- `ruin_finds.gd` 막힌 길, 화로, 새긴 돌(바람 마법을 배움), 푸른 돌, 새김돌, 은화
- `shaders/ruin.gdshaderinc` 계단과 무너진 천장으로 드는 빛을 그 자리에서 셈한다. 구멍의 자리는 `plan.py`와 같게 고친다
- `../beasts/rockback.gd` 홀에 사는 바위등의 행동. 기둥과 화로의 자리(`BLOCKS`)는 `ruin.py`와 같게 고친다
- `../player/wind_spell.gd` 바람 마법. 바람을 맞는 것은 "windblown" 그룹에 든다
- `../system/magic.gd` 마법이 자라는 정도, `../system/finds.gd` 찾은 물건과 소문
- `deep.gd` 깊은 지하의 문 셋, 창 함정, 화로 셋, 숨은 방, 보물 방, 바람을 타고 올라오는 자리. 처음 들어설 때 모형을 읽는다. 저장은 "deep" 아래에 든다
- `shaders/crystal.gdshader` 푸른 돌. 한 모형에 닿는 등은 여덟 개까지라(모바일 렌더러) 등을 더하기 전에 세어 본다
- `../beasts/sentinel.gd` 서 있는 빈 갑옷, `../beasts/warden.gd` 돌지기의 행동. 몸은 `art/guild/warden.py`
