# 안개 속의 빈터와 고목 집

숲 동쪽 깊은 데의 빈터, 연못, 천 년 묵은 고목 속의 집. 숲의 마법사 이르마가 산다. 바깥에서 가져온 것은 없고 모두 계산으로 만들었다(그림은 골목, 빵집, 여관의 것을 다시 쓴다).

순서(`bv`는 `bpy`가 든 파이썬, `gv`는 numpy, scipy가 든 파이썬):

1. `ground.py`(bv): 숲의 땅에서 네모난 자리(x 12~31, z -130~-109)를 도려내고 더 고운 땅과 연못을 넣는다. 자리에 걸린 전나무를 옮기고, 심은 풀을 고치고, `game/hollow/plan.json`에 표식, 집, 연못, 길의 자리를 적는다. **`art/forest/forest.py`로 숲의 땅이나 plan.json을 다시 만들었으면 꼭 다시 돌린다**
2. `house.py`(bv): 고목, 방 안, 문짝, 등, 걸상, 꽃밭 → `game/hollow/models/house.glb`
3. 이르마는 다른 주민과 같이 `art/people/resident.py irma`로 만든다. 땋아 늘인 머리는 `hair.py`의 `braid`
4. `art/people/magic_sounds.py`(gv): 얼음과 치유 마법의 소리

게임 쪽(`game/hollow`):

- `hollow.gd` 놓기, 부딪히는 벽, 안개에 막힌 동안 길을 잃게 하기, 배운 데까지(`lesson`)와 두 할머니 사이의 심부름(`tea`) 기억하기, 얼지 않은 연못을 막는 칸
- `mark.gd` 나무에 새긴 소용돌이. 빛 마법이 가까이 오면 깨어난다. `mist.gd` 둘레의 안개
- `garden.gd` 시든 꽃밭 둘과 섬의 흰 꽃. 치유 마법을 받으면 되살아난다
- 사람: `people/irma_talk.gd`(가르치는 차례), `people/irma_errand.gd`(하루)

마법(`game/player`): `ice_spell.gd`, `heal_spell.gd`, `ice_patch.gd`(물 위의 얼음), `chill.gd`(짐승이 얼어붙는 일). 낫게 할 수 있는 것은 "healable" 그룹에 `heal_at(from, way)`로 `{at, do, word}`를 돌려준다.
