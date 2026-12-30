# 아우렌부르크의 성 안

왕좌의 방과 왕의 서재, 그리고 거기 사는 네 사람(율리안, 하르트만, 오틸리에, 지크리트).

- `stone.py`: 벽돌 그림(`ashlar`). 한 번만 돌린다.
- `hall.py`: 방의 모형과 빛. 그림의 축은 큰 문의 가운데 바닥에서 x가 동쪽, y가 왕좌 쪽이다.
  - `hall.py geometry` 모형(`game/castle/models`)과 자리표(`game/castle/hall.json`)를 만든다. 가구를 옮기면 빛도 다시 굽는다.
  - `hall.py bake sky|sun|lamp|fire 2048 36` 빛을 하나씩 굽는다(하나에 5분쯤). `hall.py light 2048`로 네 때의 그림으로 섞고, `godot --headless --path game -s ../art/pack_light.gd -- res://castle/textures/lightmap.hdr ...`로 `.res`를 만든 뒤 `.hdr`는 지운다.
  - `hall.py look 이름:눈:보는곳[:화각]` 굽기 전에 미리 본다. 면의 안팎은 여기서 보이지 않으니 게임에서 꼭 다시 본다.
- `robe_art.py`: 금실 무늬와 흰 털, 갈색 털의 그림(직접 만듦).
- `court_pose.txt` → `court_dress.py <폴더> <이름> <자리…>` → `court_dress.gd -- <폴더> <이름…>`: 털 어깨 망토, 소매 털, 금띠, 레이스 깃, 천 시뮬레이션으로 걸친 긴 망토. 자리(왕좌, 책상, 난로 앞)마다 망토가 따로 있다. 사람의 옷이나 의자를 바꾸면 자세부터 다시 잰다. 털에 덮인 망토의 윗부분은 들어내야 털을 뚫고 나오지 않는다.
- `regalia.py`: 왕관, 공작의 어깨 사슬(털 망토 위에 얹으므로 `court_dress.py`가 만든 hartmann.json을 읽는다. 그의 옷을 바꾸면 다시 돌린다), 열쇠 꾸러미.
- `lines.py`: 네 사람의 대사와 마음을 `game/people/residents/*.json`에 적는다. 소리는 `art/people/resident.py 이름 voice`, 놀란 말은 `voices.py`.

게임 쪽
- `game/castle/castle.gd`(Castle): 드나들기, 방 짓기, 공작의 장부, 망루. 방은 땅 위의 성과 겹치지 않게 하늘 높은 곳에 있다.
- `game/events/throne.gd`(Throne): 왕좌에 누가 앉는가. 단계, 회의 날, 결과마다 달라지는 것.
- `game/events/council.gd`(Council): 밤의 망루와 회의의 장면.
- `game/people/court_dress.gd`: 그 옷들을 사람이 보일 때만 몸에 걸고, 안 보이면 4초 뒤에 내려놓는다. 털은 4.5m 안에서만 촘촘하다.
- `game/people/court_errand.gd`, `court_talk.gd`, `regalia.gd`: 네 사람의 자리, 말, 몸에 지닌 것.

어린 왕은 열여섯 살이다. 다치게 하는 일, 연애, 술은 넣지 않는다. 성 안에서는 칼과 활과 마법을 쓸 수 없다.
