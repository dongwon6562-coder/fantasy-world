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

## 마을과 숲의 동물

말, 사슴 둘, 암탉, 수탉은 CC0 모형에서 살을 가져와 털, 갈기, 눈, 뼈대를 새로 붙였고, 개, 고양이, 병아리는 늑대처럼 식으로 빚었다. 출처는 `../CREDITS.md`.

1. `take.py <모형.blend> ...` 받은 모형을 펼친 자세로 꺼낸다(`bpy -I`)
2. `hoof.py <horse|doe|stag> <작업 폴더> <그림 폴더>` 짧은 털과 갈기, 이어서 `wolf_build.py`
3. `fowl.py <hen|cock> <모형.blend> <출력.glb> <그림 폴더>` 쓰는 움직임만 골라 굽는다
4. 개는 `wolf_body.py <작업 폴더> dog`와 `wolf_fur.py <작업 폴더> <그림> dog`, 고양이와 병아리는 `cat.py`, `chick.py`, 이어서 `wolf_build.py`
5. `pen.py` 닭장, 둥지, 달걀, 모이, 구유, 울타리, 짚자리, 삶은 달걀 조각
6. `calls.py <받은 소리 폴더>` 울음소리를 잘라 다듬는다

네발짐승은 모두 늑대의 뼈 이름을 쓴다.

게임 쪽: `beast_look.gd` 재질과 털빛, `four_body.gd` 네발짐승의 몸짓, `fowl_body.gd` 닭의 몸짓, `creature.gd` 걷기와 부딪힘, `animals.gd` 하루와 먹이, 정, 달걀, 저장, `treat.gd` 손에 올린 먹이.
동물은 플레이어가 48m 안에 올 때만 움직인다. "beasts" 무리에 넣지 않아 마법과 칼에 다치지 않고, 놀라 달아나기만 한다.

비룡(바람 부는 산)은 앞다리가 날개인 몸을 식으로 빚는다.

1. `wyvern_body.py <작업 폴더>` 몸을 빚는다(`numpy scikit-image fast-simplification`)
2. `wyvern_build.py <작업 폴더> game/beasts/models/wyvern.glb` 날개막, 뿔, 발톱, 이, 배의 비늘판과 뼈대
3. `wyvern_skin.py game/beasts/textures` 비늘과 날개막의 그림
4. 소리는 `../mountain/sounds.py`

게임 쪽: `wyvern_body.gd` 날갯짓, 걸음, 덮치기와 쓰러지는 몸짓, `wyvern.gd` 봉우리를 돌고 싸우는 행동. 몸짓은 뼈를 그때그때 돌려 만들므로 모형에는 움직임이 들어 있지 않다.

## 말 타기

1. `hoof.py horse ...` 갈기는 멀리서 보는 것(`mane_far`)과 말 위에서 보는 가는 것(`mane_near`)으로 나뉜다
2. `tack.py <hoof.py가 남긴 horse_parts.npz> game/people/models/arm_grip.glb game/beasts/models/tack.glb` 깔개, 안장, 배띠, 등자, 굴레, 재갈과 탄 사람의 다리, 소매
3. `ride_sounds.py` 돌, 흙, 나무 위의 발굽 소리와 안장 소리, 휘파람을 계산해 만든다

게임 쪽: `tack.gd` 뼈에 붙는 안장과 고삐, 손. `steed.gd` 누가 태워 주는가, 세워 두기, 매어 두기, 휘파람, 저장. `../player/riding.gd` 몰기, 뛰어넘기, 멈추기, 눈높이.
뛰어넘을 수 있는 것은 "hurdle" 무리에 넣은 부딪힘이다. 말은 문 안, 벼랑, 산막 위쪽으로 가지 않는다.
사진을 찍을 때는 `RenderingServer.frame_post_draw` 다음에 화면을 읽는다. `force_draw`로 찍으면 말이 한 장면 뒤처져 보인다.

## 얼음 동굴의 몬스터 (0.1.43)

- `gaunt_body.py` 서리귀의 몸과 뼈대. 게임 쪽 `gaunt_body.gd`(몸짓), `gaunt.gd`(듣고, 울고, 뛰어들고, 문다)
- `creeper_parts.py` 서리지네의 머리, 마디, 다리. 몸은 머리가 지나간 길을 마디가 따라가며 그때그때 놓인다. 게임 쪽 `creeper_body.gd`, `creeper.gd`
- 소리는 `../icecave/sounds.py`

## 이끼엄니 (0.1.48)

어깨 높이 4.1m의 멧돼지. 어깨를 1로 놓고 빚어 게임에서 4.1배로 키운다. 뼈 이름은 늑대와 같다.

1. `/root/gv/bin/python tusker_body.py <작업 폴더>` 몸을 식으로 빚는다(skimage)
2. `/root/bv/bin/python tusker_build.py <작업 폴더> game/beasts/models/tusker.glb` 털(멀리, 가까이), 갈기, 이끼, 바위, 고사리, 엄니와 부러진 밑동, 등에 박힌 창
3. `tusker_sounds.py` 울음, 콧소리, 발, 내리찍기, 들이받기. 목청은 `../mountain/sounds.py`의 도구를 빌려 쓴다

게임 쪽: `tusker_body.gd` 몸짓, `tusker.gd` 자고, 겨누고, 달려들고, 주저앉고, 사람을 등에 태우는 행동, `tusker_trail.gd` 흔적과 다닐 만한 길, 넘어지는 나무.
큰 창은 UV.x에 10을 더해 표시해 두었고, 밀어 넣으면 셰이더의 `sink`만큼 내려간다. 등에 탄 동안에는 `player.perch`가 이끼엄니이고, 눈의 자리는 `eye()`가 정한다.
엄니 대검의 모형은 `../guild/weapons.py`에 있다.

## 갈대등 (0.1.54)

안개 늪의 거대한 두꺼비. 앉은 키를 1쯤으로 빚어 게임에서 2.5배로 키운다. 뼈 이름은 늑대와 같다.

1. `/root/gv/bin/python toad_body.py <작업 폴더>` 몸을 식으로 빚고 사마귀를 돋운다
2. `/root/bv/bin/python toad_build.py <작업 폴더> game/beasts/models/toad.glb` 살갗, 갈대와 부들, 개구리밥, 혀, 눈. 혀는 z로 1만큼 뻗은 모양이라 게임에서 늘여 쓴다(스킨을 떼고 노드의 자리와 크기로)

3. `/root/gv/bin/python toad_sounds.py` 소리 열일곱

셰이더: `toad.gdshader`(젖은 살갗, `line` 아래는 물에 젖음, `puff`는 목주머니), `toad_reed.gdshader`. 살갗의 UV와 UV2.x에는 빚은 자리의 좌표가 들어 있어 몸이 휘어도 돌기가 미끄러지지 않는다.

게임 쪽: `toad_body.gd` 몸짓, `toad.gd` 행동(숨기, 덮치기, 내려찍기, 물기, 혀, 울음, 달아나 숨기). 앉은 자리의 갈대는 `wilds/shaders/grass.gdshader`의 `flat_`이 눕힌다. 웅덩이를 바꾸려면 `POOLS`의 자리에 물이 0.4m 넘게 있어야 한다.

## 큰 적의 새 공격 (0.1.58)

- 돌트롤 `brute.gd`의 `_split_ground`: 5.2~10.5m에서 땅을 내리쳐 돌기둥을 줄지어 보낸다
- 산적 두목 `bandit.gd`의 `_sanding`: 성이 난 뒤 모래를 눈에 뿌리고 덮친다. 막거나 비키면 눈에 들지 않는다
- 돌지기 `warden.gd`의 "call": 사나워진 뒤 천장의 돌 여덟을 떨어뜨린다. 셋만 똑바로 노린다
- 비룡 `wyvern.gd`의 "slash": 날개로 바람의 칼날 둘이나 셋을 날린다. 사이는 0.62초로, 비키기를 다시 할 수 있는 시간보다 길게 둔다
- 갈대등 `toad.gd`의 `_rain_mud`, 서리지네 `creeper.gd`의 얼음 가시(`HURT.spikes`), 이끼엄니 `tusker.gd`의 `_pounds`(세 번 잇달아 구르기)
- 규칙: 가만히 서 있어도 새 공격 한 번(잇달아 오는 것은 모두 합쳐)에 온몸의 힘이 다 닳지 않고, 제때 비키면 하나도 맞지 않는다

## 산양 (0.1.62)

`ibex.py`는 암사슴의 모형(doe.glb)을 뼈마다 늘이고 줄여 다부진 산양으로 만들고, 마디가 있는 뿔과 수염을 새로 빚어 붙인다. 털과 몸짓은 사슴의 것을 쓴다.

    python ibex.py ../../game/beasts/models/doe.glb <폴더>
    python wolf_build.py <폴더> ../../game/beasts/models/ibex.glb

수컷은 큰 뿔(antler)과 수염(mane), 암컷은 작은 뿔(antler_small)만 보인다(`game/beasts/beast_look.gd`).

## 양 (0.1.68)

`sheep.py`는 암사슴의 모형(doe.glb)의 얼굴과 다리를 쓰고, 몸은 뭉게뭉게한 양털로 새로 빚는다. 숫양에게만 말린 뿔이 보인다. `wool_tile.py`는 양털의 무늬를, `bleat.py`는 울음소리를 계산해 만든다.

    python sheep.py ../../game/beasts/models/doe.glb <폴더>          (gv)
    python wolf_build.py <폴더> ../../game/beasts/models/sheep.glb   (bv)
