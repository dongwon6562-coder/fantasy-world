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

## 싸움과 솜씨

- `game/player/blade.gd` 칼과 방패. 누르면 바로 치켜들고, 그대로 누르고 있으면 힘을 모은다. 불과 바람을 실은 칼, 방패로 밀치기, 되치기도 여기 있다. 칼에 붙는 빛줄기와 불길은 `blade_glow.gd`
- `game/player/sidestep.gd` 비키기. 상대의 `threat()`가 0.55를 넘을 때 비키면 스친 것으로 친다
- `game/player/player.gd`의 `stop_short`, `slow`, `punch`, `lunge`가 손맛을 낸다. 시간의 흐름(`Engine.time_scale`)은 여기서만 바꾼다
- `game/system/skill.gd` 칼, 방패, 몸놀림이 는 정도와 고른 기술. 기술을 더하려면 `CHOICES`에 적고 `Skill.has(열쇠)`로 묻는다. 고르는 창은 `player/skill_choice.gd`, 수첩에서는 `_fight_page`
- 싸울 상대는 "beasts" 그룹에 들고 `chest()`, `girth()`, `is_hunting()`, `cut()`에 답한다. 있으면 쓰는 것: `might()` 센 정도, `threat()` 곧 때릴 참인 정도, `is_open()` 빈틈, `shoved()`, `dazzled()`, `smoulder()`, `parried()`
- `fight_sounds.py` 비키는 발, 힘껏 베기, 스쳐 지나간 순간 같은 소리
- 허수아비의 모형은 `arms.py`의 post와 dummy, 움직임은 `game/guild/dummy.gd`
