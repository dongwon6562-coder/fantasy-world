# 부엌과 시장 만들기

여관 화덕의 부엌살림, 썰어 끓이는 재료, 나르는 짐, 시장 가판의 무더기. 결과물은 `game/kitchen`에 들어간다.
스캔은 Poly Haven(CC0)의 것이고 당근, 순무, 향초, 솥, 걸대, 칼은 직접 만들었다. 준비물은 `../alley`와 같다.

순서(`bv`는 `bpy`가 든 파이썬, `gv`는 numpy, scipy, pillow가 든 파이썬):

1. `food.py paint`(gv), `food.py glb`(bv): 속살과 껍질 그림, 미리 썰어 둔 재료(`food.glb`). 조각은 x를 따라 놓이고, 이름은 `<재료>_<번호>__<skin|flesh>`다.
2. `station.py`(bv): 상, 도마, 칼, 주걱, 그릇, 솥, 걸대(`station.glb`)와 물통, 상자, 바구니(`loads.glb`)
3. `apple.py`(bv): 베어 문 사과 세 단계
4. `market.py`(bv): 가판에 쌓은 무더기(`market.glb`)
5. `sounds.py <녹음 폴더>`(gv): 썰기, 물방울, 끓는 소리, 젓기, 그릇 부딪는 소리

손은 `../people/player_arm.py`의 `grip`(칼과 주걱), `claw`(재료를 누르는 손), `hold`(짐)로 만든다.

게임 쪽:

- `kitchen.gd` 화덕 앞에서 하는 일(재료 고르기, 썰기, 불에 올리기, 젓기, 담기), `recipe.gd` 맛과 효과의 셈, `kit.gd` 모형과 재질
- `food.gd`를 이어받는 `bread.gd`, `soup.gd`, `apple.gd`가 손에 들고 먹는 것. `../player/hunger.gd`가 배고픔, `../system/bag.gd`가 가방
- `../market/market.gd` 장보기, `../market/porter.gd` 핀의 짐 나르기, `../player/load.gd` 두 손으로 든 짐, `../bakery/baking.gd` 빵 굽기

재료를 더하려면 `food.py`에 모형을, `bag.gd`의 `ITEMS`에 이름과 개수를, `recipe.gd`에 빛깔과 맛을 더하고 가판(`market.gd`의 `STALLS`)에 놓는다.
