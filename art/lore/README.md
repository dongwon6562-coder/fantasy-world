# 세계관 입히기

아르벨론, 일곱 왕의 시대의 이야기를 말과 벽화와 지도로 게임에 넣는다. 설정의 바탕은 설계서에 있고, 여기에는 만드는 법만 적는다.

- `lines.json` 주민 서른여섯 명에게 물어볼 수 있는 이야기. 이름은 `항목_이야기`이고 항목은 `game/system/lore.gd`의 `ENTRIES`(또는 `HOMES`). 새 이야기를 더하면 `ASKS`(묻는 말)와 `NOTES`(수첩에 남는 말)도 적는다. 게임이 읽는 글은 `game/people/talk/lore/<이름>/<이름>.json`에 같은 내용으로 둔다
- 목소리: `PITCH= SPEED= python ../people/voice.py <글> <목소리> <폴더>`. 사람마다의 목소리는 `game/people/residents/*.json`에 있다
- `figures.py`(bv) 게임의 사람, 고블린, 트롤을 자세만 바꾸어 세우고 뿔과 잔을 붙인다. `relief.py look|make`(gv) 그 깊이를 얕게 눌러 돋을새김 세 폭으로 새긴다. 결과는 `game/ruin/textures/relief.webp`(법선 XY, 높이, 가림)
- `continent.py`(gv) 대륙의 그림 지도. 높낮이를 셈해 눕혀 그리고 물감과 펜을 얹는다. 나라의 자리를 바꾸면 `game/notebook/world_map.gd`의 `LANDS`도 고친다

지키는 것: 황제가 병으로 죽지 않았다는 데까지만 짐작하게 한다. 누가 그랬는지는 어떤 글에서도 말하지 않는다. "석 달 전"처럼 시간이 지나면 틀리는 말은 쓰지 않는다.

게임 쪽: `system/lore.gd`(들은 이야기), `people/person_talk.gd`("lo_"로 시작하는 말), `notebook/world_map.gd`(수첩의 "세상"), `ruin/ruin_murals.gd`(벽화), `ui/title.gd`(제목).
