# 소문과 종탑의 깃발

- `lines.json`: 사람마다의 새 대사. 고친 뒤 `voices.py 이름...`을 돌리면 없는 것만 `game/people/talk/deeds/이름/`에 만든다. 고친 대사는 그 ogg를 먼저 지운다.
- `sounds.py`: 돌을 놓는 소리와 깃발 줄 소리.
- `game/system/deeds.gd`(Deeds): 한 일의 목록(KINDS), 소문이 퍼지는 날수, 사람마다 나를 보는 마음, 나를 부르는 말.
- `game/events/flags.gd`(Flags): 깃발 이야기의 처음부터 끝까지. 누가 어느 색인지(MINDS), 마음을 돌리는 힘(sway), 깃발마다 달라지는 것(bread, raiders, fighters, pass_gate, bounty), 사흘 뒤의 다음 일(answer).
- `game/events/vote.gd`: 돌을 놓는 저녁. 여관 주인은 가게를 비우지 못해 돌만 보낸다. `banners.gd`는 걸린 깃발과 병사, `sentry.gd`는 말없는 병사, `polearm.gd`는 사람이 든 창.

새 갈림길을 만들 때는 Flags처럼 이야기 하나에 스크립트 하나를 두고, 고른 것을 `Deeds.add`로 적으면 소문과 수첩이 따라온다.
