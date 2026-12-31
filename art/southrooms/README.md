# 남쪽 땅의 방 넷과 사람 넷 (0.1.61)

- `southrooms.py`: 그물 주막(lakehall), 포도주 저장고(cellar), 옛 무덤 굴(tomb), 물에 잠긴 동굴(cave)의 모형과 구운 빛. 출력은 `game/<방>/`. 부재를 쌓는 법과 빛을 굽는 법은 `../castle`의 것을 빌려 쓴다. 도면의 축은 x가 동쪽, y가 안쪽이고 원점은 문의 가운데 바닥이다.
  - `southrooms.py <방> geometry` 모형과 도면(hall.json)
  - `southrooms.py <방> look 이름:눈:보는 곳:화각` 게임에 넣기 전에 보는 그림
  - `southrooms.py <방> bake sky|sun|lamp|fire 2048 30` 빛마다 1분쯤
  - `southrooms.py <방> light 2048` 네 때의 빛으로 묶기. 그다음 `../pack_light.gd`로 .res를 만들고 .hdr는 지운다.
  - 동굴의 하늘빛(lm_sky)은 햇살이 떨어지는 모래가 하얗게 날아가서, 2.5보다 밝은 곳을 0.45제곱으로 눌렀다.
  - 불이 없는 방도 firemap이 있어야 한다. 빛깔이 있는 아주 어두운 값으로 채운다(회색이면 압축이 실패한다).
- `folk.py`: 새 사람 넷. `folk.py look`은 모습, `folk.py`는 말과 하루를 적는다. 모습을 다시 적으면 `../people/hand.py`도 다시 돌린다.
- 게임에서는 `game/wilds/village_room.gd`가 방을 세우고, 길가 여관까지 함께 묻는 일은 `game/wilds/indoors.gd`가 한다.
