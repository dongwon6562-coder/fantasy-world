# 숲 만들기

골목 끝 문밖의 들판, 전나무 숲, 오솔길, 개울, 버섯과 송어. 결과물은 `game/forest`(먹는 것은 `game/kitchen/models/forage.glb`)에 들어간다.
원본은 Poly Haven(CC0)이다. 출처는 `../CREDITS.md`.

순서(`bv`는 `bpy`가 든 파이썬, `gv`는 numpy, scipy, pillow가 든 파이썬):

1. `fir.py`(bv): 전나무를 카드와 줄기로 줄인다. cards, far, trunks를 차례로
2. `forest.py land | plants | textures`(bv): 땅과 물, 심은 자리(`plan.json`)와 모형, 그림
3. `forest.py cut`(bv): 골목의 모형에서 숲과 겹치는 옛 땅, 풀, 먼 나무와 보이지 않는 벽을 도려낸다. 골목을 다시 만들면 다시 돌린다
4. `forage.py`(gv): 버섯, 산딸기, 송어, 사슴고기
5. `sounds.py <소리 폴더>`(gv): 숲, 개울, 흙길 발소리, 따는 소리, 낚시 소리

땅의 높이, 개울, 길, 다리, 집터(`PLOT`), 심는 자리는 모두 `plan.py`에 있다. 나무를 옮기려면 여기를 고치고 2를 다시 돌린다.

게임 쪽:

- `forest.gd` 나무와 풀을 놓고, 가까운 나무부터 자세한 모형을 쓴다. 다리와 막힌 자리
- `gather.gd` 버섯, 산딸기, 향초. 딴 자리는 이틀 뒤에 다시 나고, 비가 온 뒤에는 버섯이 더 난다
- `fishing.gd` 낚시. 찌가 가라앉으면 당기고, 달아날 때는 줄을 늦춘다
- `sounds.gd` 자리에 따른 숲과 물소리

속도: 숲 안에서 그리는 양은 삼각형 18만쯤으로 골목(65만)보다 가볍다. 문밖으로 나가면 광장은 쉰다(`alley/outside.gd`).

숲의 땅이나 `plan.json`을 다시 만들었으면 `art/hollow/ground.py`도 다시 돌린다(숲 동쪽의 빈터와 연못을 도려내 넣는다).
