# 길가 여관과 넓은 땅의 사람들 (0.1.57)

왕의 길 가운데의 여관 안과, 밀밭 마을·풍차·양치기의 오두막·낚시꾼의 집·동쪽 관문에 사는 열네 사람.

- `roadinn.py`: 여관의 모형과 빛. `geometry`로 모형을, `bake`로 빛을 하나씩, `light 2048`로 네 때의 그림을 만든다. 순서와 `pack_light.gd`는 `art/castle/README.md`의 `hall.py`와 같다. 가구를 옮기면 빛도 다시 굽는다.
- `folk_look.py`: 열네 사람의 얼굴, 옷, 목소리를 `game/people/residents/*.json`에 적는다. 다시 돌리면 `hand.py`가 잰 손의 빛깔이 지워지므로 `hand.py`도 다시 돌린다.
- `folk_day.py`: 하루의 자리와 고를 말, 대사를 적는다. 대사는 `folk_words.py`. `--stub`을 붙이면 아직 소리가 없는 사람의 빈 입 모양 파일을 만든다.
- 사람은 `resident.py <이름> body skin cloth hair build`, 소리는 `voice.py`를 `talk`, `talk/harm`, `talk/lore`, `talk/deeds`, `talk/season`의 폴더마다 돌린다.
- `mow_sound.py`: 낫 소리.

게임 쪽
- `game/wilds/road_inn.gd`(RoadInn): 드나들기, 잠. 방은 왕좌의 방처럼 하늘 높은 곳에 있다. 저장하면 문 앞으로 나온다.
- `game/people/settler_errand.gd`: 하루의 자리. 플레이어가 92m 안에 있을 때만 나타난다. `y`는 나루처럼 땅보다 높은 자리의 높이, `only`는 `Settlers.is_so`가 참일 때만 서는 자리.
- `game/wilds/land_ways.gd`(LandWays): 집과 물을 피하는 길. 고장마다 한 번 그물을 만든다.
- `game/people/settler_talk.gd`: 여관의 맥주와 저녁과 방, 마르코의 장사, 짐수레, 편지.
- `game/events/settlers.gd`(Settlers): 갈림길 "밀 백 자루", 되찾은 과수원, 편지, 허수아비 여섯.
- `game/people/wild_folk.gd`, `game/wilds/settled_land.gd`: 이름 없는 마을 사람과 손님, 긴집의 깃발, 공작의 병사.
- 낫과 낚싯대는 `game/people/work_tool.gd`.

여러 사람에게 있던 문제: 긴 옷의 소맷부리는 천이 이어지지 않은 따로 만든 고리라, 소매의 무게를 가르는 `sleeves.py`가 몸통으로 잘못 알았다. 팔을 들면 고리만 제자리에 떠 있었다. 이제 팔을 따라간다.
