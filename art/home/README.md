# 내 방에 놓는 물건 만들기

여관 내 방의 옮길 수 있는 가구와, 리네트와 군터가 파는 천과 그릇. 결과물은 `game/home`에 들어간다.
준비물은 `../alley`와 같다(`bv`는 `bpy`가 든 파이썬, `gv`는 numpy, scipy, pillow가 든 파이썬).

순서:

1. `woven.py`(gv): 깔개, 벽걸이, 접시, 유약, 놋쇠 그림
2. `goods.py`(bv): 물건들(`home.glb`). 이름은 `<물건>__<재질>`이다. `roll`(만 깔개)과 `fold`(갠 커튼)는 가판에만 놓는다.
   촛대는 Poly Haven의 brass_candleholders, 나무 가구는 여관에서 쓰던 스캔이고 나머지는 직접 만들었다.
   큰 도시의 초 가게에서 파는 것은 `candles.py`(bv)가 `candles.glb`로 따로 만든다.
3. `probe_light.py`(gv): `../inn/build_inn.py probes`로 잰 빛을 `light.json`으로 묶는다. 방의 모양이나 창을 바꾸면 다시 잰다.
4. `sounds.py <녹음 폴더>`(gv): 천, 놓기, 들기, 궤짝 소리

게임 쪽:

- `decor.gd` 물건의 목록(이름, 놓는 곳, 크기, 값, 살 수 있는 수)과 모형, `home.gd` 꾸미기와 저장
- `../market/market.gd`의 `WARES` 가판에 놓는 자리, `../inn/shaders/loose.gdshader` 잰 빛으로 칠하는 셰이더

물건을 더하려면 `goods.py`에 모형을, `decor.gd`의 `KINDS`와 `SURFACES`에 이름과 재질을, `WARES`에 자리를 더한다.
