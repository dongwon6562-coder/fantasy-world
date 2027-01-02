# 동쪽 벌판과 깊은 숲 만들기

마을 동쪽 고개 너머의 520m 사방 땅. 배치는 모두 `plan.py`에 있고 다른 스크립트가 여기를 읽는다. 중간 파일은 `/root/build/wilds`(`OUT_DIR`로 바꾼다)에 둔다.

1. `ground.py` 땅의 높이, 길, 강과 호수 → `ground.npz`
2. `maps.py all` 게임이 읽는 높이, 바닥의 그림(relief, cover, sunny), 물, 나무와 바위를 심을 자리(`plan.json`)
3. `godot --headless --path game -s ../art/wilds/pack.gd` 높이를 `height.res`로 묶는다
4. `oak.py` 참나무 넷과 멀리서 대신 보이는 그림, `things.py` 망루, 돌다리, 선돌, 농가, 싸움터, 바위굴(/root/bv의 bpy가 있는 파이썬)
5. 땅의 모양이 바뀌면 `art/notebook/chart_wilds.py`로 수첩의 지도도 다시 그린다

한 번만 하면 되는 것(여러 번 해도 된다): `maps.py cut`은 새 땅에 덮이는 옛 들판과 먼 나무를 골목의 모형에서 걷어 내고, `clear_lane.py go`는 아랫마을에서 나가는 길 위의 풀을 걷어 낸다.

이어지는 곳
- 아랫마을의 땅은 x 92에서 끝난다. 새 땅은 x 87쯤에서 그 위로 올라오고, 길(lane)은 두 땅의 높은 쪽에 얹는다
- 고개(x 178)를 넘으면 마을을 그리지 않는다(`game/alley/outside.gd`의 `RIDGE`). 고개와 마을 사이의 비탈에서는 어디서든 보이는 조각만 그린다(`art/light/sight.gd`의 hill)

게임 쪽(`game/wilds/`)
- `wilds.gd` 땅, 물, 높이와 깊이를 묻는 함수(`holds`, `height`, `on`, `depth`, `shade_at`, `murmur`), 세상의 끝
- `wild_grass.gd` 발밑을 따라다니는 풀. 멀수록 성긴 고리 넷
- `wild_trees.gd` 나무와 바위, `wild_things.gd` 지은 것과 부딪히는 면
- `wild_hoard.gd` 보물 궤짝 다섯. 곁의 몬스터가 덤비는 동안에는 열리지 않는다
- 몬스터 다섯 무리는 `game/beasts/lairs.gd`의 `wild_*`. `hard`가 세지는 정도다. 숲을 가리는 동안에도 살아 있도록 `Forest/Apart` 밑에 따로 둔다
- 유물은 `game/system/gear.gd`의 `relic` 칸, 의뢰는 `game/guild/requests.gd`의 `wild_*`

# 아우렌펠트의 넓은 땅 (0.1.53)

가로 2,080m, 세로 1,040m. 처음의 벌판(520m 사방)은 그 안에 그대로 있다. 자리와 길은 `region.py` 한 곳에 적는다.

순서 (가상 환경은 numpy, scipy, numba, PIL, cv2가 있는 것과 bpy가 있는 것 둘):
1. `broad.py` 높이, 강, 길의 턱, 절벽
2. `broad_maps.py fields`, `sow`, `paint`, `plan` 농지, 심을 것, 땅의 색, 나무와 울타리의 자리
3. `godot --headless --path game -s ../art/wilds/pack.gd` 게임이 읽는 파일로 묶기
4. `places.py`(bpy) 집, 풍차, 여관, 수도원, 채석장, 관문, 다리의 모형
5. `../mountain/mountain.py far` 먼 산. 넓은 땅의 가장자리와 맞물리므로 높이를 바꾸면 다시 만든다
6. `join.py` 도시 성문 앞에서 새 길까지의 이음새. `game/forest/plan.json`과 `game/city/models/nature.glb`에서 길 위의 풀도 지운다
7. `../notebook/chart_wilds.py` 수첩의 지도

게임 쪽: `wild_places.gd`(620m 안의 곳만 가까운 것부터 세움), `wild_trees.gd`(185m 밖의 나무는 칸 아홉을 한 덩이로 묶어 그려, 밀밭 마을에서 그리는 횟수가 1,342에서 864로 줄었다. 그림은 같다), `wilds.gd`의 `_lay_join`.
아직 없는 것: 새 마을과 여관의 사람, 열리는 문, 새 땅의 몬스터와 채집.

# 두 배로 넓힌 땅 (0.1.61)

남쪽으로 1,040m를 더해 2,080m 사방이 되었다. 물이 골짜기를 깎은 모양으로 새 땅을 만들고, 이미 있던 땅의 언덕과 밭도 같은 방법으로 고쳤다. 마을, 길, 다리, 집은 제자리에 있다.

1. `wide.py land` 높이, 강과 개울, 거울 호수, 길 (`carve.py`는 물이 깎는 셈) → `wide.npz`
2. `wide_sow.py veil`, `sow`, `paint`, `plan` 숲과 밭과 포도밭, 땅의 색, 심을 자리와 장소
3. `pack.gd`로 묶고 다시 가져오기
4. `south_places.py`(bpy) 호숫가 집, 돌집, 예배당, 물레방앗간, 숯가마, 무덤, 굴, 망대, 샘의 모형
5. `../mountain/mountain.py far`, `../notebook/chart_wilds.py`

게임 쪽: 들어가는 방은 `village_room.gd`(만드는 법은 `../southrooms`), 사슴 숲은 `game/hunt/south_herd.gd`, 멧돼지는 `game/hunt/boars.gd`, 나룻배 `ferry.gd`, 더운 샘 `hot_spring.gd`, 호수 낚시 `mere_fishing.gd`. 방 안의 몬스터는 `lairs.gd`의 자리에 `room`을 적는다.

## 북쪽 산지 (0.1.62)

북쪽으로 1,040m를 더했다(z -1,810부터). 이제 동서 2,080m, 남북 3,120m이다.

- `north_concept.py` 지도 초안, `north.py land` 땅의 높이와 물길과 길(whole.npz), `north_sow.py veil|sow|paint|plan` 숲과 풀과 땅의 빛깔, `north_places.py` 마을 둘과 장소의 모형(game/wilds/models/north.glb).
- 한 번에 다 하면 5~6분. 높이를 바꾸면 심기부터 다시 해야 한다.
- 게임의 산양은 `../beasts/ibex.py`, 늑대 무리는 `game/hunt/wolf_pack.gd`, 짐수레와 선돌과 탑은 `game/wilds/north_land.gd`.
- 수첩의 지도는 이제 세 장(`../notebook/chart_wilds.py peaks|north|south`)이다.


북쪽 산지의 숫자(0.1.62): 광산 마을 589k 삼각형, 구름 목장 450k, 폭포 106k. 한 장면의 계산은 7.5~8.0ms로 골목(7.6ms)과 비슷함(개발 컴퓨터).

## 하얀 절벽과 나루 (0.1.64)

z 1160~2870의 땅. 순서를 지킨다(출력은 저장소 밖 `OUT_DIR/wilds`).

1. `white.py land` 절벽, 강, 요새, 길과 물길 → whiteA.npz, allA_H.npy
2. `unbox.py land`, `unbox.py paint` 이어 붙인 곧은 줄과 벽 같은 가장자리를 산줄기와 골짜기로 다시 빚는다. 길, 물, 밭, 마을은 건드리지 않는다. 고친 뒤에는 위에서 내려다본 그림으로 네모난 데가 없는지 본다.
   그다음 white.npz와 all_H.npy를 whiteB.npz, allB_H.npy로 옮겨 두고 `mend.py`(걸린 두 곳을 고침).
3. `white_sow.py veil`, `white_sow.py sow paint plan`, `pack.gd`, `../mountain/mountain.py far`
4. 모형: `white_places.py`(game/wilds/models/white.glb). 먼 데서는 `이름~far__재질`의 가벼운 모형으로 바뀐다. 자리는 `white_town.py`의 LAID.
5. 사람 넷: `../whitefolk/folk.py look` → `../people/resident.py` → `../whitefolk/folk.py`
6. 수첩의 지도: `../notebook/chart_wilds.py <폴더> peaks|north|south|white`

## 옛 전쟁의 들 (0.1.65)

z 2558~4222의 땅(2번 땅). 1번 땅의 남쪽 산벽을 헐고 잇는다. 적과 싸움은 `../war/README.md`.

1. `war.py land` 높이, 강과 개울, 길 → war.npz, all_H.npy
2. `war_sow.py veil sow`, `war_sow.py paint plan`, `pack.gd`, `../mountain/mountain.py far`, 다시 가져오기. 위쪽 땅의 높이는 바꾸지 않으므로 soften.gd는 다시 돌리지 않아도 된다.
3. 모형: `war_places.py`(game/wilds/models/war.glb), 자리는 `war_town.py`의 LAID
4. 사람 넷: `../warfolk/folk.py look` → `../people/resident.py` → `../warfolk/folk.py`
5. 수첩의 지도: `../notebook/chart_wilds.py <폴더> war`(한 장에 5분, 메모리 8GB. 사진 서버와 함께 돌리지 않는다). white와 war는 이음매를 나누므로 한쪽의 가장자리를 바꾸면 둘 다 그린다.
- 꽂힌 창과 양귀비는 `game/wilds/war_land.gd`. 양귀비의 줄기는 멀수록 굵어져서 꽃만 떠 보이지 않는다.

## 고목 숲 (0.1.67)

나라의 밑땅(`../plan`) 위에 세운 3번 땅. 땅을 1m 칸으로 바꾸지 않고, 높이만 조금 고치고 나무와 장소를 얹는다.

1. 자리: `wood_town.py`(나무 위 마을의 나무와 다리, 장소마다의 조각 LAID, 큰 나무를 심지 않는 터 CLEAR, 작은 나무도 비우는 데 BARE)
2. 땅: `wood.py <칸의 폴더>` → `../plan/pack.gd`
3. 거대한 나무: `giant.py trees sow`(gv), `giant.py far`(bv) → game/country/giants.json
4. 자리 적기: `wood_sow.py`(gv) → game/wilds/plan.json의 laid
5. 모형: `wood_places.py`(bv. 마을, 활 만드는 자리, 종)와 `wood_wild.py`(나머지) → game/wilds/models/wood.glb
6. 사람 넷: `../woodfolk/folk.py look` → `../people/resident.py` → `../woodfolk/folk.py`
- 나무 위의 사람은 자리에 `y`를 적는다. 광장의 줄기는 `game/wilds/land_ways.gd`의 _round_trunk가 비켜 간다.
- 가슴까지 푸는 머리는 `hair.py`의 mane. 턱 아래는 머리뼈가 아니라 몸을 따라 움직인다.
- 싸움은 `game/wood/`(WoodFoes가 무리를 다룬다).

## 바람 언덕 (0.1.68)

나라의 밑땅 위에 세운 4번 땅. 초안은 `wind_concept.py`.

1. 땅: `wind.py <칸의 폴더>`(gv) → 벼랑과 둑: `wind_sculpt.py cliffs walls`(gv)
2. 모형: `wind_places.py`(bv) → game/wilds/models/wind.glb
3. 자리 적기: `wind_sow.py` → `../plan/pack.gd`
4. 사람 넷: `../windfolk/folk.py look` → `../people/resident.py` → `../windfolk/folk.py`
5. 장비(거인 뼈 대검, 칼깃 짝단검, 팔 고리): `../guild/wind_gear.py`
- 싸움은 `game/wind/`(WindFoes), 양 떼는 같은 폴더의 Flock, 활공은 `game/player/glide.gd`, 온천은 `game/wilds/hot_spring.gd`.
- 가까이 선 사람의 자리는 집의 벽과 겹치지 않는지 시험(t_spots)으로 재고, 마루 위의 사람은 `y`를 적는다.

## 서쪽 영주의 땅 (0.1.74)

나라의 밑땅 위에 세운 6번 땅. 초안은 `lord_concept.py`.

1. 땅: `lord.py <칸의 폴더>`(gv) → `../plan/pack.gd`
2. 자리와 모형: `lord_town.py`(LAID), `lord_castle.py`, `lord_lawn.py`, `lord_old.py`, `lord_cast.py`의 조각을 `lord_places.py`(bv)가 모아 game/wilds/models/lord.glb로 담고, `lord_sow.py`가 자리를 적는다. 산울타리 그림은 `lord_hedge.py`
3. 새 적 넷: `../lord/foes.py`와 `../beasts/plumed.py cockatrice`
4. 마상 시합의 갑옷과 창: `../lord/joust.py`, 지닌 것과 매사냥 장갑: `../lord/gear.py`, 매와 자고새: `../beasts/plumed.py falcon | falconsit | partridge`
5. 사람 넷: `../lordfolk/folk.py look` → `../people/resident.py` → `../lordfolk/folk.py` → `../light/strands.py`, `pack.py` → 가져오기 → `../light/light.gd`, `lean.gd`
- 싸움과 놀이는 `game/lord/`: LordFoes(무리), Joust(마상 창 시합), Hawking(매사냥). 놀이 둘은 하는 동안 `player.perch`가 된다.

## 안개 갈대밭 (0.1.75)

나라의 밑땅 위에 세운 7번 땅. 초안은 `reed_concept.py`.

1. 땅: `reed.py <칸의 폴더>`(gv) → `../plan/pack.gd`
2. 자리와 모형: `reed_town.py`(LAID), `reed_village.py`, `reed_wild.py`의 조각을 `reed_places.py`(bv)가 모아 game/wilds/models/reed.glb로 담고, `reed_sow.py`가 자리를 적는다
3. 새 적 넷: `../beasts/fen_beasts.py`와 `../fen/`
4. 사람 넷: `../fenfolk/folk.py look` → 서쪽 영주의 땅과 같은 차례
- `game/fen/`: FenLand(안개와 등불), FenReeds(갈대), FenFoes(무리), FenCrypt(종탑 아래의 던전), Stilts(장대 다리와 깃대길), Mire(꺼지는 진흙), ReedFerry(하우케의 배).
- 땅 밑의 것은 Wilds가 아니라 그 곁의 `apart`에 둔다. 동굴에 들어가면 Wilds가 통째로 꺼진다.
- 목소리는 `../people/voice.py`. 대사 하나를 구울 때마다 입 모양을 적어 두므로 멈췄다가 이어서 구울 수 있다.
