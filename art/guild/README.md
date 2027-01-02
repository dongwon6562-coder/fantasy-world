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
- `warden.py` 돌지기와 빈 갑옷이 입은 쇠. 돌트롤의 뼈대 위에 판을 하나씩 두르고 `warden.gd`가 `game/guild/models/warden.res`로 묶는다. 빈 갑옷은 같은 몸을 줄이고 뿔과 가슴의 돌, 천을 뺀 것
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
- 레벨의 셈은 `game/system/growth.gd`(레벨 1~100, 세기 `might`, 빠르기 `deftness`). `skill.gd` 싸움, `magic.gd` 마법, `life.gd` 생활이 함께 쓴다. 세계의 자: 10 제 몫을 하는 모험가, 30 이름난 전사, 50 아우렌펠트에서 가장 센 사람, 70~80 세계 최강, 100 사실상 없음
- 10레벨마다 열리는 것은 각 파일의 `MOVES`에 이름과 설명을 적고, 쓰는 곳에서 `Skill.can(솜씨, 마디)`, `Magic.can`, `Life.has`로 묻는다. 레벨 10과 20의 고르는 기술은 `Skill.CHOICES`와 `Skill.has(열쇠)`. 60 위는 비어 있고 새 왕국과 함께 채운다
- 내 레벨은 가장 잘하는 다섯 가지의 평균(`Skill.rank`). 하나 오를 때마다 별을 하나 받는다
- 몬스터의 레벨과 이름은 `game/beasts/foe.gd`. 새 몬스터는 `NAMES`, `LEVELS`, `kind_of`에 더한다. 레벨 차이가 주고받는 아픔에 곱해지고, 머리 위의 글은 `game/ui/foe_marks.gd`가 적는다. 오를 때의 알림은 `game/ui/level_slip.gd`
- 싸울 상대는 "beasts" 그룹에 들고 `chest()`, `girth()`, `is_hunting()`, `cut()`에 답한다. 있으면 쓰는 것: `might()` 센 정도, `threat()` 곧 때릴 참인 정도, `is_open()` 빈틈, `shoved()`, `dazzled()`, `smoulder()`, `parried()`
- `fight_sounds.py` 비키는 발, 힘껏 베기, 스쳐 지나간 순간 같은 소리
- `soundlab.py` 소리를 셈해 만드는 연장(잡음, 울림, 휘두르는 바람, 둔탁한 소리). `impact_sounds.py`가 이것으로 무기마다 휘두르는 소리(`swing_`), 살을 베는 소리(`flesh_`), 쇠와 돌과 껍질에 부딪히는 소리(`iron_`, `stone_`, `shell_`), 몸이 울리는 소리(`body_`), 마무리(`slay`), 돌트롤과 던진 돌의 소리를 만든다. 어느 것을 쓸지는 `handling.gd`의 `sound`, `dull`, `heft`와 상대의 `made_of()`가 정한다
- `menace_sound.py` 막을 수 없는 공격이 붉게 빛날 때의 낮은 울림(`menace.ogg`). 장비를 끝까지 키웠을 때도 쓴다
- 무기마다 다른 싸움은 `game/player/knack.gd`(되갚기, 창끝, 번쩍임, 급소), 활의 기술 넷은 `game/hunt/bow_arts.gd`, 적이 막고 속이고 등 뒤로 도는 것은 `game/beasts/brute.gd`와 `lairs.gd`의 `Band.may_flank`, 붉은 표시는 `game/ui/menace.gd`
- 장비 키우기는 `game/system/gear.gd`의 `grow`와 `UP_COST`, 화면은 `gear_page.gd`의 grow. 새 갑옷은 `Gear.SLEEVES`에 소매 재질을 적어야 팔에 제 빛깔로 보인다
- 맞은 곳: 칼이 닿기 바로 앞에 `aimed(눈, 눈길, 미는 쪽)`을 부르고, `brute.gd`가 눈길이 지나는 높이로 머리, 몸, 다리를 가른다(`PARTS`). 몸이 휘는 모습은 `goblin_body.gd`의 `take_blow`
- 마무리: `doomed()`가 참이면 베기 단추가 "마무리"로 바뀐다. `blade.gd`의 `_finish`가 뛰어들어 `slain_by()`를 부른다. 새 몬스터에 이 둘만 더하면 된다
- 몬스터의 새 공격: 고블린의 돌(`game/beasts/thrown_stone.gd`)과 되돌려 치기, 돌트롤의 들이받기(`_ramming`)와 땅 내리찍기(`_pound`), 빈 갑옷의 찌르기
- 허수아비의 모형은 `arms.py`의 post와 dummy, 움직임은 `game/guild/dummy.gd`

## 기술과 별자리 (0.1.58)

- `game/system/arts.gd` 기세와 기술 스물하나(자동 로드 `Arts`). 무기마다 넷을 레벨 5, 15, 25, 35에, 마법마다 하나를 마법 레벨 15에 배운다. 기세는 `Arts.fill(양)`으로 채운다(맞힘, 쳐 내기, 스치기, 마무리, 화살). 새 기술은 `ALL`에 한 줄, `art_hand.gd`의 같은 이름 함수(`_이름`)로 더한다
- `game/player/art_hand.gd` 기술의 움직임, 단추 둘과 기세 눈금(`blade.arts`). 몸을 움직이는 것은 `player.drive()`(정한 빠르기로 달리기)와 `hop()`(뛰어오르기)
- `game/system/stars.gd` 별 서른여섯(전사, 마법사, 사냥꾼 열둘씩). 힘은 `Skill.gift("열쇠")`로 물어서 더한다. 큰 별 셋씩은 예전 갈림길의 세 걸음이고 `Skill.on_path(길, 걸음)`으로 묻는다. 옛 저장은 `Skill._from_paths`가 별로 바꾼다
- `game/ui/star_map.gd` 별자리 화면(하늘은 `star_sky.gdshader`). `StarMap.open(부모)`
- `game/effects/` 함께 쓰는 효과: 줄지어 솟는 얼음과 돌(`GroundBurst.line`, 적이 쓸 때는 `.catches`), 불의 고리, 회오리, 떨어지는 돌과 진흙(`StoneFall.drop`, 자리가 먼저 보인다), 바람의 칼날(`Crescent.fly`), 섬광, 눈에 든 모래(`Grit.throw`). 큰 먼지구름은 `Speck.puff`를 쓴다(`Speck.mesh`는 작은 알갱이만. 엔진이 갓 태어난 알갱이를 한순간 검게 그려서 크면 눈에 띈다)

## 장비와 전리품 (0.1.26)

- `shapes.py` 칼날과 방패를 짓는 함수. `gear.py`가 이것으로 장검, 송곳니 칼, 돌비늘 칼, 푸른 쇠 칼, 비룡 송곳니 칼, 서리 칼, 강철 방패, 트롤 가죽 방패, 비룡 비늘 방패, 서리 껍질 방패와 대장간의 집게, 큰 망치, 풀무 손잡이를 지어 `game/guild/models/gear.glb`로 쓴다
- `relics.py` 벌판의 유물 넷(장비를 보는 화면에서만 보인다) → `game/guild/models/relics.glb`
- `weapons.py` 새 무기: 창 둘(spear, lance), 양손검 둘(great, tomb), 짝단검 둘(dirk, sliver) → `game/guild/models/weapons.glb`. 쥐는 자리가 원점이다
- `game/player/handling.gd` 무기마다 다른 손놀림(자세, 베는 차례, 닿는 거리, 막는 힘). 새 갈래의 무기는 `WAYS`에 더하고 `Gear.KINDS`에서 `way`로 고른다. 두 손 무기의 왼손과 팔꿈치는 `blade.gd`의 `_hold_shaft`와 `_bend`가 자루에 맞춰 돌린다
- `game/system/skill.gd` 무기마다의 솜씨와 기술, 밝힌 별(`stars`). 고르는 화면은 `game/player/skill_choice.gd`
- `arm_gear.py <손 모형 폴더>` 일인칭 팔에 입히는 가죽과 사슬 소매 → `game/people/models/arm_gear.glb`. 팔의 자세마다 하나씩이라, 새 팔 자세를 만들면 다시 돌리고 `Gear.keep_dressed(팔, 자세)`를 부른다
- `forge_sounds.py` 풀무, 담금질, 쇠가 지글거리는 소리
- `game/system/gear.gd` 재료, 장비의 숫자, 입은 것, 무뎌짐, 값(자동 로드 `Gear`). 새 장비는 `KINDS`에 한 줄 더하고 `gear.glb`에 같은 이름의 모형을 넣는다. 재료는 `Gear.gain({이름: 개수})`로 준다
- `game/guild/forge.gd` 하겐의 대장간에서 달구고 두드리는 장면. 아랫마을(`lower.gd`)이 만든다. 달구는 빛은 `shaders/blank.gdshader`
- `game/guild/gear_page.gd` 만들기와 갈아입기 화면. 온몸의 갑옷은 `suit.gd`가 다른 주민의 옷을 빌려 재질만 바꾼다
- `game/people/hagen_talk.gd` 만들기, 고치기, 전리품 팔기의 말

## 산적 소굴 (0.1.46)

- `den.py` 울타리, 문, 망루, 두목의 차양, 짐 → `game/den/models/den.glb`와 `game/den/plan.json`(부딪히는 상자와 사람이 설 자리). `den.py clear`는 숲의 배치(`game/forest/plan.json`)에서 소굴 자리의 나무를 옮긴다. 천막은 고블린의 것(`camp.glb`)을 다시 쓴다
- `game/den/den.gd` 소굴. 궤짝, 자루, 불빛, 살려 준 산적이 남기는 쪽지
- `game/beasts/bandit.gd` 네 가지 산적의 싸움(방패로 받기, 활 쏘며 물러서기, 두목의 고함, 항복). 숫자는 `brute.gd`의 `KINDS`, 자세와 휘두르는 차례는 `bandit_body.gd`의 `BANDITS`, 화살은 `loosed_arrow.gd`
- 몇이 어디에 서는지는 `lairs.gd`의 "den". 곁의 9m 안에 있는 사람만 먼저 달려오고 두목이 고함치면 모두 온다. 활잡이 둘은 번갈아 쏜다
- 모습은 `art/people/resident.py`로 만든 bandit1~4. 말은 `game/den/talk/`이고 `voice.py`로 만든다
