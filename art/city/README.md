# 성 아래 큰 도시 만들기

숲 북쪽 끝에서 돌다리와 성문을 지나 큰 거리, 시장, 성 앞마당까지. 중간 파일은 저장소 밖 `/root/build/city`에 둔다. 그림의 축은 x가 동쪽, y가 북쪽, z가 위(게임의 z는 -y)이다. 거리의 높이와 자리는 `town_plan.py`에 모아 두었다.

## 땅과 건물
1. `pictures.py` 지붕과 집 앞면의 그림
2. `build_city.py geometry` 집 스물한 채, 성문, 종탑, 분수, 가판, 성(모양은 `houses.py`와 `town.py`). `look 이름:눈:보는 곳`으로 빛 없이 한 장 본다
3. `build_city.py cut` 골목과 숲의 모형에서 도시 자리를 비우고 길을 낸다. 한 번만 하면 되고 다시 해도 같다. 골목이나 숲을 새로 만들면 다시 한다
4. `bake.sh` 빛 여섯 가지를 굽는다(낮 하늘, 낮 해, 노을 하늘, 노을 해, 등불, 가판의 등불). 크게 구우면 하나에 삼십 분이 넘는다
5. `../alley/lightmap.py 3072 city`, `../alley/night.py 3072 city`, `../alley/day.py light 3072 city`, 그리고 `../pack_light.gd`로 묶는다
6. `../light/slim.py city`로 줄이고 `../light/shade.py city`로 그림자 모형을 만든다. 순서를 지켜야 한다. 그다음 `../light/sight.gd`의 끝에 `city`를 붙여 자리마다 무엇이 보이는지 잰다
   비가 닿는 곳의 그림도 `../weather/weather.py roofs city`와 `pack city`로 다시 만든다(static.glb를 읽는다)
7. `far.py front …`, `far.py model` 멀리서 보이는 도시와 뒷골목 집 예순두 채
8. `ways.py` 걸을 수 있는 곳, 가판과 벤치와 문의 자리를 `game/city/plan.json`에 적는다. 건물을 옮기면 다시 한다

## 들어가는 집
거리의 집 셋을 열어 주점(n1), 약방(o2), 초 가게(w4)로 쓴다. 방의 뼈대와 굽는 법은 `../lower`의 것을 빌린다.
1. `inside.py geometry` 방과 가구, `homes.json`(자리, 문, 불, 창). `look 이름:눈:보는 곳`으로 빛 없이 본다
2. `inside.py door` 거리의 모형에서 문짝을 떼어 `plank__tvdoor_0`처럼 이름을 붙이고, 부딪힘 모형에 문과 방 자리를 비운다(`doors.py`). 2번의 `static.glb`나 `collision.glb`를 새로 만들면 다시 한다
3. `inside.py bake <lamp|fire|sun|sky> 2048 <표본>` 하나씩 굽는다. 표본 48이면 하나에 삼십 분쯤 걸린다. `inside.py light 2048`과 `../pack_light.gd`로 묶는다
4. `signs.py` 문 위에 내건 간판 세 장의 그림. 다는 자리는 `city_rooms.gd`의 `_make_sign`

## 이름 있는 사람
다섯 명의 글은 `game/people/residents/`의 rosa, ambros, mila, egon, oskar. 때마다 갈 자리(`city`)를 그 집의 도면 좌표로 적는다(`people/citizen_errand.gd` 머리말). 장사와 놀이는 `citizen_talk.gd`에 있다. 도시의 일은 도시 사람끼리만 안다(`village.gd`).

## 사람
1. 모습은 `../people/resident.py`가 `game/people/residents/city*.json`으로 만든다. 하루 일과와 이름은 없다
2. `../light/light.gd -- 이름…` 다음에 `crowd.gd --fixed-fps 60 -- 이름…`(움직임을 진짜 몸에서 찍어 그림 한 장에 담는다)
3. `voices.py` 말(`lines.json`)을 소리로, `sounds.py` 웅성거림과 종소리를 만든다

## 게임 쪽(`game/city/`)
- `city.gd` 가까이 가면 불러오고 돌아서면 내려놓는다
- `crowd.gd` 240명이 할 일을 고르고 걷는다. `crowd_body.gd`는 가장 가까운 몇 명을 진짜 몸으로 바꾼다. 새 모습을 더하면 `LOOKS`에 적는다
- `city_life.gd` 말 걸기와 흥정, `city_law.gd` 다친 사람과 경비병, `city_air.gd` 소리와 등불과 연기와 깃발
- `city_rooms.gd` 들어가는 집의 문, 방, 불빛, 간판. `dice_throw.gd` 에곤의 주사위
- 얼굴은 `../people/README.md`의 "얼굴을 저마다 다르게"
- 사람마다 다른 수(`mark`) 하나에서 옷 빛깔, 살빛(`SKINS`), 머리, 바랜 정도, 자락의 흙, 두건과 가방, 서 있는 버릇이 모두 나온다. 멀리 있을 때의 자세는 `stance`를 `crowd_maker.gd`와 함께 쓰므로, 고치면 `crowd.gd`(art)를 다시 돌린다
- 겹쳐 입은 옷은 간단해지면 안쪽이 뚫고 나온다. `person_look.gd`의 `OVER`만큼 겉옷을 보는 사람 쪽으로 당겨 그리고, 자락에 덮인 바지와 셔츠는 `light.gd`가 덜어 낸다
- 옷 빛깔의 셈은 `crowd.gd`의 `blend`와 `shaders/crowd.gdshader`가 같아야 한다
