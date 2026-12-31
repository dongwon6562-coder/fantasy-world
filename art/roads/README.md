# 길과 쉼터, 숨은 곳 (0.1.63)

마을 사이의 빈 길을 채운다. 게임 쪽은 `game/roads/`.

만드는 순서
1. `sites.py` 숨은 곳 열둘(`sites.json`)과 쉼터 넷(`camps.json`)의 자리. 그다음 `../wilds/north_sow.py plan`(심은 것을 비우고 plan.json에 적는다).
2. `statue.py`(석상의 머리와 손), `places.py [조각 …]` 숨은 곳, 쉼터, 가게, 짐마차, 바퀴, 마구, 돈주머니의 모형. 조각의 이름을 주면 살펴볼 것만 `/tmp`에 만든다.
3. `trodden.py` 쉼터의 바닥을 밟힌 흙으로. `../wilds/broad_maps.py`가 path.png를 다시 만들면 한 번 더 돌린다.
4. `folk.py look` 새 사람 셋의 모습, `../people/resident.py <이름> body skin cloth hair build`, `folk.py` 말과 하루.
5. `soften.gd` 채석장에서 구름 목장으로 오르는 길 앞의 턱을 비탈로. `../wilds/pack.gd`로 height.res를 다시 만들면 한 번 더 돌린다.
6. `voices.py` 나그네의 말과 산적의 통행세, `sounds.py` 수레 구르는 소리.

게임
- `road_folk.gd` 길을 오가는 사람. 도시의 인파(Crowd)를 그대로 쓰되 날마다 다섯 모습만 읽고, 넓은 땅을 떠나면 내려놓는다. 100m 밖에서 나타나 걸어온다.
- `road_ways.gd` plan.json의 길과 다리의 높이. `road_cart.gd` 짐마차. `road_life.gd` 말. `road_law.gd` 사람을 해쳤을 때와 상처 묶어 주기.
- `road_events.gd` 갑작스러운 일 다섯. 걷는 앞쪽 62~92m의 길에 생기고, 150m 멀어지면 끝난다. 싸우는 일은 길드에 이름을 올리고 칼을 찬 다음부터.
- `road_camps.gd` 쉼터와 나흘의 차례, 밤의 불, 가게. `road_talk.gd` 가게, 겨루기, 이야기. `duel.gd` 겨루기.
- `hidden.gd` 숨은 곳에서 하는 일과 찾은 수.

배운 것
- 비탈에서 길의 점이 한두 개 땅에서 뜨는 것은 다리가 아니다. 세 점 넘게 이어지고 70cm 넘게 뜬 것만 다리로 친다.
- 인파의 모형은 가까이서 거칠다. 진짜 몸을 다 만든 다음에만 사람을 내보낸다.
- 매우 큰 custom_aabb는 그림자를 흐리게 한다. 플레이어를 따라 옮긴다.
- 여자는 정수리에 두른 땋은 머리(crown)만으로는 짧은 머리처럼 보인다. 어깨로 늘어뜨린 머리(braid)와 가는 몸이 낫다.
