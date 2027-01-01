# 바람 부는 산 만들기

마을 서쪽의 산과 거기 놓인 것들. 결과물은 `game/mountain`에 들어간다.

순서(`bv`는 `bpy`가 든 파이썬, `gv`는 numpy, scipy, numba가 든 파이썬. 중간 파일은 `OUT_DIR`, 기본은 `/root/build`):

1. `relief.py`(gv): 능선을 세우고 비와 돌사태로 깎은 다음 길을 낸다. 길이 지나는 자리(`STOPS`), 골짜기, 둥지와 산막의 터가 여기 있다
2. `mountain.py land`(gv): 0.5m로 늘려 바위의 켜를 새기고 32m씩 나눈 땅(`land.glb`, 거리마다 네 단계), 볕과 바닥의 그림, 길(`way.json`)
3. `mountain.py far`(gv): 산 너머 먼 땅. 0.1.66부터 나라의 진짜 땅(game/country)이 보여서 게임에서는 쓰지 않는다
4. `mountain.py sow`(gv): 바위와 풀을 놓을 자리(`plan.json`)
5. `mountain.py cut`(gv): 산에 묻힌 숲의 나무를 `game/alley/models/nature.glb`에서 걷어 낸다. 처음 것은 `nature_before.glb`로 남겨 둔다
6. `mountain.py plants`, `mountain.py textures`(bv): 바위와 풀의 모형, 재질의 그림. 재질은 Poly Haven(`art/CREDITS.md`)
7. `things.py`(bv): 산막, 흔들다리, 둥지, 알, 돌무더기, 깃대
8. `sounds.py`(gv, ffmpeg): 산바람과 비룡의 소리. 모두 계산으로 만든다
9. 지도는 `../notebook/chart_mountain.py`

`relief.py`를 고치면 2부터 5까지와 9를 다시 돌리고, `things.gd`의 자리(`NEST`, `HUT`, `TOP`, `BRIDGE`)와 `game/notebook/landmarks.gd`를 맞춘다.

게임 쪽:

- `mountain.gd` 땅 놓기, 길에서 떨어진 거리, 자리의 이름. 땅은 거리마다 다른 모형을 쓰므로 엔진의 자동 간소화는 끈다
- `gale.gd` 돌풍. 잠잠하다가 휘파람 소리가 나고 몰아친다. 서 있거나 바위 뒤에 있으면 덜 밀린다. 바람의 세기는 셰이더 값 `gale`로 풀과 천에도 닿는다
- `edge.gd` 길에서 벗어날 수 있는 거리, 떨어져 다치기, 마지막으로 디딘 자리로 돌아오기
- `hut.gd` 짚 침대와 화덕
- `plants.gd`, `things.gd` 풀과 바위, 사람과 짐승이 남긴 것
- `../beasts/wyvern.gd` 비룡의 행동. 몸은 `art/beasts/wyvern_*.py`
