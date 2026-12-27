# 마을에 찾아오는 큰 사건 (0.1.29)

등불 축제, 고블린의 밤, 큰비. 차례와 기억은 `game/events/happenings.gd`(자동 로드 `Happenings`), 장면을 세우고 거두는 일은 `stage.gd`(골목 장면의 `Events`)가 맡는다.

만드는 차례 (파이썬은 bpy가 든 것):

1. `festival.py geometry` 등불, 깃발, 모닥불, 상, 무대, 놀이판의 모형과 `festival.json`(자리)
2. `festival.py bake <festival|square> <빛> <크기> <표본>` 축제의 물건과 광장이 받는 빛. `feast`는 모닥불과 등불의 빛이고 광장은 이것만 새로 굽는다. `festival.py light 1024`로 합치고 `art/pack_light.gd`로 묶는다. CPU 4개로 10분쯤
3. `instruments.py` 북과 피리, `props.gd` 사과와 나무 병, `music.py`(말소리를 만드는 파이썬) 춤곡과 박자표, 종소리
4. `flood_ground.py <글>` 아랫마을의 땅 높이를 재고, `flood.gd -- <글>`이 물의 면과 모래주머니를 만든다. 아랫마을의 땅을 바꾸면 다시 한다

게임 쪽:

- `guest.gd` 사건에 불려 나온 주민 한 사람. `PersonErrand.invite`로 일과를 멈추고 `dismiss`로 돌려보낸다. 맞서 싸우는 `defender.gd`, 짐을 나르는 `hauler.gd`가 이것을 잇는다
- `feast.gd`와 `fairground.gd` 축제. 춤은 음악의 박자에서 자리를 셈하므로 `dance.json`과 어긋나면 안 된다. 놀이는 `dance_game.gd`, `throw_game.gd`, `sky_lanterns.gd`
- `raid.gd`와 `raider.gd` 고블린의 밤. 숲의 고블린(`beasts/brute.gd`)에 훔치고 달아나는 일을 더했다. 수와 노리는 가판은 `raid.gd` 위쪽
- `flood.gd` 큰비. 물이 차는 빠르기, 쌓을 주머니의 수도 위쪽에 있다. 날씨는 `Weather.hold`로 붙든다
- 주민의 말은 `game/people/talk/events/<이름>/`. 이름은 `<사건>_soon`(전날과 그날), `_now`, `_after` 또는 끝난 모양(`raid_won`, `raid_lost`, `flood_saved`, `flood_flooded`). 없는 말은 그냥 하지 않는다
- 설정 화면의 "시험용: 큰 사건" 줄(`settings_panel.gd`의 `_add_event_calls`)은 출시 전에 지운다
