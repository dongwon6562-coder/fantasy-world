# 내 집 만들기

숲 가장자리 빈터에 짓는 통나무집. 결과물은 `game/house`에 들어간다.

순서(`bv`는 `bpy`가 든 파이썬, `gv`는 numpy, scipy, pillow가 든 파이썬):

1. `house.py`(bv): 집의 조각을 모두 만든다(`house.glb`, 나이테 그림). 도끼는 Poly Haven의 모형을 줄여 쓴다
2. `sounds.py`(gv, ffmpeg): 도끼질, 나무 쓰러지는 소리, 망치질, 돌 내려놓는 소리

모형의 정점 색은 R 가림, G 놓이는 차례(지을 때 이 차례로 나타난다), B 밝기다.
벽마다 문과 창을 고를 수 있어 방의 빛을 미리 굽지 못한다. `house.gdshader`가 뚫린 곳마다 드는 하늘빛을 그 자리에서 셈하고, 햇살은 진짜 해의 그림자로 든다.

게임 쪽:

- `house_model.gd` 조각을 맞추는 일: 바닥, 기둥, 벽 14칸, 지붕, 문짝, 침대, 부딪히는 자리
- `house.gd` 터 사기, 통나무와 돌 나르기, 짓는 화면, 저장. 드는 재료는 맨 위의 표에 있다
- `felling.gd` 나무 베기. 벤 나무는 숲에서 빠지고 그루터기가 남는다
- `cabin.gd` 다 지은 집 꾸미기. 여관의 내 방(`home/home.gd`)과 같은 방법이고 궤짝도 함께 쓴다

집의 크기를 바꾸면 `house.py`, `house_model.gd`, `house.gdshader`, `weather/shaders/wet.gdshaderinc`(비가 닿는 높이)를 함께 고친다.
