# 모험가 길드 (0.1.17)

광장 안쪽의 큰 집(`art/square/square.py`의 h2)이 길드다. 게임 쪽 이름은 `gd`.

만드는 차례 (파이썬은 bpy가 든 것):

1. `hall.py geometry` 집 안의 모형과 부딪히는 면. `hall.py look <이름>:<눈>:<볼 곳>`으로 미리 본다
2. `bake.sh` 빛 네 가지(하늘, 해, 등불, 난로)를 1536으로 굽는다. CPU 4개로 40분쯤
3. `hall.py light 1536` 네 장을 합쳐 `game/guild/hall/textures/*.hdr`로 쓴다. 이어서 저마다 `godot --headless --path game -s ../art/pack_light.gd -- res://guild/hall/textures/<이름>.hdr`
4. `hall.py door` 광장 모형에서 문짝을 떼고, 벽에 틈을 내고, 집 안까지 들어온 돌바닥과 광장 끝의 보이지 않는 벽을 도려낸다. 광장을 다시 만들었을 때만 다시 한다

나머지:

- `arms.py` 칼, 방패, 고블린의 몽둥이와 식칼, 트롤의 통나무 (`Arms.make`)
- `camp.py` 고블린의 천막, 모닥불, 훔친 짐, 허수아비, 부서진 수레 (`goblin_camp.gd`). 짜 맞추는 함수는 `art/house/house.py`의 것
- `goblin_skin.py`, `troll_skin.py` 몬스터의 살갗. 몸은 `art/people/goblin.py`와 `troll.py`
- `sounds.py` 칼과 몬스터의 소리

게임 쪽:

- `requests.gd` 의뢰 표, 등급, 기한, 품삯(자동 로드 `Requests`). 새 의뢰는 `ALL`에 한 줄 더하고, 맡긴 사람의 고맙다는 말을 `game/people/talk/guild/<이름>/`에 넣는다
- `guild_board.gd`와 `board_page.gd` 벽의 종이와 읽는 화면. 종이는 뒤의 널이 받는 구운 빛을 그대로 받는다(그 자리는 `hall.py geometry`가 `homes.json`의 `papers`에 적는다)
- `lost_things.gd` 찾아 달라는 물건이 놓이는 자리
- `game/player/blade.gd` 칼과 방패, `game/beasts/brute.gd` 고블린과 돌트롤, `game/beasts/lairs.gd` 어디에 몇이 있는가
- 게르다는 `game/people/guildkeeper.tscn`. 하는 일은 `guildkeeper_errand.gd`(자리는 길드 도면의 숫자), 말은 `guildkeeper_talk.gd`
