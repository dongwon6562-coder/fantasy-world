# 북쪽 산지의 방 셋과 사람 넷 (0.1.62)

축과 만드는 순서는 `../southrooms/README.md`와 같다.

- `northrooms.py`: 광부들의 밥집(minehall), 치즈 집(dairy), 버려진 은광(silvermine)의 모형과 구운 빛. 출력은 `game/<방>/`.
- `folk.py`: 새 사람 넷(요한나, 볼프람, 오딜리아, 플로리안). 모습을 다시 적으면 `../people/hand.py`도 다시 돌린다.
- 은광은 `VillageRoom.DENS`에 들어 있어 몬스터가 살 수 있다. 몬스터의 자리는 `game/beasts/lairs.gd`의 wild_silver.
