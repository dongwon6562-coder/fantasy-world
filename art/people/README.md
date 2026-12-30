# 사람 만들기

빵집 주인(`baker`), 이웃 마르타(`neighbor`), 여관 주인(`innkeeper`)을 만드는 스크립트. `body.py`, `skin_maps.py`, `hair.py`의 마지막 인자로 누구를 만들지 고른다. 결과물은 `game/people`에 들어간다. 좌표는 GNM 그대로(미터, y가 위, 얼굴은 +z)다.

필요한 것: [Google GNM](https://github.com/google/GNM) 저장소, MakeHuman CC0 피부와 눈 사진, Blender 파이썬 모듈(`bpy`)이 든 환경과
`numpy scipy pillow opencv-python`이 든 환경. 만드는 중간 파일은 저장소 밖 작업 폴더에 둔다.

순서(앞 단계를 바꾸면 뒤 단계를 모두 다시 돌린다):

1. `body.py` 체형, 얼굴, 표정, 자세, 뼈대(`rig.npz`)
2. `skin_transfer.py`, `skin_arms.py`, `skin_maps.py`, `pores.py` 피부 그림
3. `weave.py` 천과 가죽 무늬
4. `clothes.py` 바지 → 셔츠 → 앞치마(마르타는 `gown` → `skirt`, `veil`. 여관 주인은 바지 → 셔츠 → `vest` → 앞치마, 목둘레를 `NECK=.070`으로 낮춘다), 모자와 신발은 아무 때나. 바구니는 `basket.py`
5. `hair.py` 수염, 눈썹, 속눈썹, 머리카락. 띠의 그림(`hair.webp`)은 `strands.py`가 만들고 모두 함께 쓴다. 띠는 타래로 모으고(`lock`), 귀 위를 지나는 띠는 뺀다
   `collar.py` 옷깃을 낮추고 여밈 끈을 달며, 머릿수건을 어깨와 머리카락 위로 띄운다(머리카락 다음, `build.py` 앞에. 다시 돌려도 옷깃은 한 번만 고친다)
6. `build.py` 모두 모아 가림을 굽고, 뼈대와 표정을 붙여 GLB로 내보내기
   `waist.py` 완성한 주민의 허리를 재어 `residents/measure`에 적는다. 손을 모으거나 허리에 얹는 버릇(`person_poses.gd`의 `_habits`)이 쓴다
7. `voice.py` 대사를 소리와 입 모양 정보로 만들기(`game/people/talk/baker.json`은 M2, `talk/neighbor/neighbor.json`은 F5, `talk/innkeeper/innkeeper.json`은 M5 목소리)

그림을 새로 가져올 때는 밉맵을 켠다. 끄면 천과 털이 멀리서 자글거린다.

주민을 많이 만드는 도구:

- `resident.py <이름>`은 `game/people/residents/<이름>.json`에 적은 대로 위의 모든 순서를 돌린다. 한 사람에 5분쯤 걸리고 손으로 고칠 것이 없다.
- `resident.py --draw <이름> [씨앗]`은 어울리는 것끼리 묶어 둔 표에서 얼굴, 몸집, 나이, 머리, 옷감을 골라 새 글을 쓴다. 이름, 대사, 하루 일은 사람이 채운다.
- 피부 사진의 자리는 누구나 같으므로 빵집 주인과 마르타의 것을 다시 쓴다. 요철 그림은 살결(`skin.kind`)마다 한 벌, 손과 눈도 나눠 쓴다. 한 사람에 새로 드는 그림은 얼굴색 한 장뿐이다.
- 오토, 마르타, 브루노처럼 중요한 인물은 손으로 만든다. 도구로 만든 사람은 몸짓을 함께 쓰고 표정과 옷의 세밀함이 덜하다.

- `skin.scars`에 왼눈에서 잰 자리(옆, 위)를 이어 적으면 얼굴에 옛 흉터가 남는다(게르다).

얼굴을 저마다 다르게(도시 사람 열일곱 명이 쓴다. 적지 않은 사람은 예전 그대로다):

- `faces.py`가 서로 가장 먼 얼굴 표본을 골랐다. 고른 표본은 `faces_men.npz`와 `faces_women.npz`에 있다(작업 폴더의 `faces.npz`, `faces_f.npz`로 복사해 쓴다). `make.face`에는 하나를 .9쯤, 다른 하나를 .1쯤 적는다. 반반 섞으면 누구나 밋밋한 평균 얼굴이 된다.
- `make.bones` 코, 턱, 광대, 눈썹뼈, 볼을 밀리미터로 다듬는다. 이름은 `bones.py`의 `MOVES`와 `hollow`(볼이 꺼지는 정도).
- `skin.lines` [이마, 미간, 눈가, 볼]의 주름 0~1을 그 사람의 그림과 요철에 새로 그린다(`creases.py`). 적으면 요철 그림도 `<이름>_head_normal.webp`로 따로 갖는다. `moles` 점, `spots` 검버섯, `pocks` 얽은 자국, `tired` 눈 밑 그늘, `shadow` 깎은 수염 자리.
- `hair.brow` [두께, 숱, 아치]. 적으면 눈썹 밑의 살갗도 털빛으로 물들어 멀리서도 눈썹이 보인다.
- `skin.hand` 나눠 쓰는 손과 팔을 얼굴빛에 맞추는 값. 살갗을 만든 다음 `hand.py <이름>`이 재어 적는다.
- `make.vary`를 켜면 표정 말고도 `be_nose`, `be_jaw`, `be_gaunt`, `be_brow`가 들어간다. 도시에서는 같은 얼굴도 사람마다 코와 턱과 볼을 다르게 섞는다(`crowd_body.gd`의 `BUILD`).

아이와 살아가는 모습:

- `make.child`에 나이(6~12)를 적으면 어른으로 다 입힌 다음 아이의 비율로 바꾼다(`child.py`). 머리는 크고, 어깨는 좁고, 치마는 정강이까지만 온다. 아이는 여자 몸(`sex` woman)에 `body` 둘째 값을 -.35쯤으로 두고, 치마 밑에 바지를 함께 입힌다.
- `day`의 자리에 적는 것(`post`, `dry`, `when`, `run`, `with`)은 `resident_errand.gd` 첫머리에 있다. `do`에 `hammer`나 `hoe`를 적으면 연장을 쥔다(`work_tool.gd`).
- `home.inside`를 적으면 저녁에 집 안에서 지낸다. 가족, 친구, 다툼은 `game/system/ties.gd`에 있다. `kin_<이름>`은 그 사람에게 잘해 준 일을 들었을 때 하는 말이다.
- 아이는 다치거나 죽지 않는다. 불에 맞으면 놀라 달아나고 식구들의 마음이 상한다(`person_harm.gd`).
- 새 사람을 더할 때 이름을 적을 곳: `PersonHarm.PEOPLE`, `Bonds.FOND`, `Memorials.PLACES`와 `WORDS`(어른만), `Ties`, `alley.tscn`
- `lute.py` 이졸데의 류트와 가락

- `mug.py` 주점의 나무 술잔
- `song.py` 다 같이 부르는 노래. 말하는 목소리를 류트의 춤곡(`lute_2`)에 음절마다 맞춘다. 가락을 고치면 다시 돌린다. 박자와 입 모양은 `song.json`에 적힌다

표정과 몸짓:

- 얼굴의 모양은 `body.py`가 만든다(`blink`, `open`, `wide`, `round`, `grin`, `glad`, `lift`, `knit`, `sour`, `worry`). 눈썹과 수염, 속눈썹도 함께 움직인다. 모양을 바꾸면 사람을 모두 다시 만들어야 한다.
- 모양을 섞어 감정으로 만드는 표는 `person_feel.gd`, 말할 때의 손짓은 `person_acts.gd`. 말마다의 감정과 손짓은 주민 json의 `moods`.
- `split.py` 표정에 움직이지 않는 뒤통수와 목을 `skin_head__still`로 떼어 낸다. 표정마다 모든 점을 저장하기 때문에 30명에 30MB쯤 준다. `build.py`가 저절로 부르고, `light.gd`는 다시 이어서 쓴다.
- 손으로 물건을 쥘 때(`grasp`)는 `fist`를 적지 않으면 꽉 쥔 것으로 본다.
- 손바닥의 자리는 `PersonBody.palm(side)`가 준다. x는 새끼손가락에서 집게손가락 쪽, y는 손바닥이 보는 쪽이라 물건을 이 자리에 붙이면 손과 어긋나지 않는다. `grasp`에 `light`를 적으면 손짓이 먼저다.
- 잔은 `mug.gd`(쉴 때 손잡이를 쥐고, 마실 때 `LIPS`에 가장자리를 댄다), 닦기는 `polish.gd`(누가 무엇을 닦는지는 `WHO`), 건네기와 동전은 `handing.gd`. `Purse.pay`와 `gain`, `Player.hold_bread`를 부르기만 하면 말하던 사람이 저절로 주고받는다.
- 이의 자리는 모형을 들여올 때 `face_book.gd`의 `TEETH`만큼 옮긴다. 새 사람의 `.glb.import`에는 `import_script/path="res://system/honest_lod.gd"`와 `gltf/texture_map_mode=1`이 꼭 있어야 한다. 빠지면 이가 어긋나고 표정이 메모리를 더 쓴다.

경비병과 다치는 사람:

- 도시 사람의 옷: `tunic`(허벅지를 덮는 자락. 셔츠와 바지 다음, 길이는 `TUNIC`), `sash`(허리띠. 조끼까지 입힌 다음), `hood`(두건)와 `shawl`(숄), `pouch`, `satchel`은 그다음 이 순서로. 두건과 숄은 가슴 속 한 점에서 사방으로 내다본 가장 바깥쪽을 덮는 천이라, 밑에 무엇을 입어도 주름지거나 뚫리지 않는다. 자락은 천 시뮬레이션으로 만들고 허벅지 뼈를 나눠 따른다.
- 두건, 숄, 가방은 사람마다 둘렀다 벗었다 하므로(`game/city/crowd.gd`의 `wears`) 밑의 옷을 지우지도, 그늘을 남기지도 않는다.
- 머리 `crown`은 땋은 머리를 정수리에 두르고 뒤에서 틀어 올린 것이다.
- 사람을 새로 만들었으면 `../light/strands.py <glb>`를 한 번 돌리고, 새 이름의 `.glb.import`에 `import_script/path="res://system/honest_lod.gd"`를 적는다.
- 로타르의 가슴받이, 사슬, 투구는 `clothes.py`의 `cuirass`, `mail`, `helm`. 셔츠, 바지, 가슴받이, 사슬 순서로 만든다. 사슬은 밑에 가려진 셔츠를 지우므로 다시 만들 때는 셔츠부터 만든다.
- `keepsakes.py` 떠난 사람의 자리에 놓는 꽃과 초, 로타르의 칼
- 다칠 때, 볼 때, 기릴 때의 말은 `game/people/talk/harm/<이름>/`. 규칙은 `village.gd`(소문과 벌), `person_harm.gd`(다침과 죽음), `guard_errand.gd`(추격)에 있다.

빵과 플레이어의 손:

- `bread.py` 빵 껍질과 속살 그림, 베어 문 모형, 술통에 덮는 천
- `coins.py` 동전 소리(`game/system/coins.ogg`)
- `sleeves.py` 소매의 무게를 바로잡는다. 늘어뜨린 팔은 옆구리와 가까워 소매 점의 일부가 몸통을 따라가고, 팔을 굽히면 옷이 뜯긴 듯 늘어났다. 팔꿈치 바깥에서 천을 따라 잰 거리로 소매와 몸통을 가르고, 어깨에 두른 숄은 밑의 옷과 같은 무게를 준다. `build.py`가 부르므로 새 사람은 저절로 되고, 이미 만든 glb는 `python sleeves.py <glb>`로 고친 다음 `../light/light.gd`와 (도시 사람은) `../city/crowd.gd`를 다시 돌린다
- `player_arm.py` 플레이어의 손과 소매. 빵을 받쳐 든 `cup`(`arm.glb`), 자루를 쥔 `grip`, 재료를 누르는 `claw`, 짐을 든 `hold`(`arm_<자세>.glb`) (`mesh`로 모양을 뽑고 `glb`로 내보낸다)

게임 쪽:

- `person_look.gd` 재질, `person_poses.gd` 사람마다 다른 자세와 몸짓, `person_body.gd` 움직임, `person_walk.gd` 걷기와 치마
- `resident.gd`, `resident_talk.gd`, `resident_errand.gd` 도구로 만든 주민. 광장에서 걷는 길은 `square_route.gd`
- `person_talk.gd` 대화의 바탕. 사람마다의 말은 `baker_talk.gd`, `neighbor_talk.gd`, `innkeeper_talk.gd`(방값, 심부름, 늑대 의뢰). 돈은 `system/purse.gd`
- `person_errand.gd` 일과의 바탕. 하루 일은 `baker_errand.gd`, `neighbor_errand.gd`, `innkeeper_errand.gd`

뼈는 모두 모델 축에 맞춰져 있다. 치마나 앞치마는 허리에 매단 뼈 여덟(`skirt_0`이 앞, 왼쪽으로 돈다)이 다리에 밀려 움직인다.

남자 주민의 셔츠 목둘레(`NECK`)는 `.060` 아래로 내리지 않는다. 자르는 면이 어깨를 지나 옷깃이 벌어진다(`shirt.log`의 첫 줄에서 목둘레 고리가 270점을 넘으면 의심한다).
주민의 `make.lids`(기본 .15)는 평소 눈꺼풀이 내려온 정도다.

이르마(`resident.py irma`)의 땋아 늘인 머리는 `hair.py`의 `HEAD == "braid"`와 `plait()`이 만든다. 이르마의 하루와 가르치는 차례는 `irma_errand.gd`, `irma_talk.gd`(집과 연못은 `art/hollow/README.md`). 얼음과 치유 마법의 소리는 `magic_sounds.py`.

## 더 깊은 사이 (0.1.42)

- 대사는 `game/people/talk/hearts/<이름>/<이름>.json`에 쓰고, `voice.py`로 목소리와 입 모양을 같은 폴더에 만든다. 고칠 때는 그 줄의 `.ogg`를 지우고 `_mouth.json`에서도 그 열쇠를 지운 뒤 다시 돌린다.
- `game/hearts/hearts.gd`가 고민(ARCS), 연인, 저녁 약속, 함께 사는 집을 기억한다. 대화에서는 `he_`를 붙여 부른다.
- 저녁 약속은 `sweetheart.gd`, 함께 사는 사람은 `housemate.gd`가 맡는다. 둘 다 큰 사건의 `Guest`를 이어받는다.
- 연인이 될 수 있는 사람(AGES)은 다 자란 어른뿐이다. 아이는 절대 넣지 않는다. 몸을 다루는 장면은 안기까지만 있다.
- 출시 전에 설정의 "시험용: 친해지기"와 `Hearts.befriend_all()`을 지운다.

## 복면과 갑옷 (0.1.46)

- `clothes.py`의 `mask`는 코와 입을 가리는 천이다. 머릿수건이 이마에 닿으면 `VEIL_FRONT`로 앞을 띄운다
- 사슬과 가슴받이 밑의 셔츠는 `collar.py`의 `hide_under_plate`가 덜어 낸다. 남겨 두면 팔을 모을 때 쇠를 뚫고 나온다
- 팔이 닿지 않는 자리를 쥐라고 하면 `person_body.gd`의 `_reach`가 쥔 것을 손이 닿는 데까지만 옮긴다

## 왕궁의 옷 (0.1.56)

- `hair.py`의 `HEAD == "long"`은 가운데 가르마의 긴 머리다. `clothes.py`의 `SLEEVES=long`(긴 소매), `FLUTE`(가슴받이의 골), `BELL`(치마가 퍼지는 정도)은 환경 변수로 준다
- 남자가 긴 옷("skirt")을 입고 앉으면 `person_poses.gd`가 천을 무릎 위로 밀어 준다
- 털 망토와 금띠는 `art/castle/README.md`
