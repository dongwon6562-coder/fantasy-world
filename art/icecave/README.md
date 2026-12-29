# 얼음 동굴 (0.1.43)

산길의 벼랑턱 곁, 얼어붙은 물 뒤로 들어가는 굴이다. 어귀 → 푸른 굴 → 고드름 방 → 비탈 → 언 호수 → 둥지. 비탈은 내려가기만 하고, 둥지의 바람 새는 틈으로 나온다.

만드는 순서 (계산은 `/root/gv` 같은 numpy, scipy, scikit-image, numba, fast-simplification 환경)

1. `pictures.py <ambientCG에서 받은 폴더>` 얼음의 결과 눈의 그림
2. `cave.py` 굴을 빚고, 틈으로 드는 빛을 여러 번 튕겨 정점에 굽고, 고드름을 달고, 어귀를 만들고, 산의 땅에 문을 뚫는다. 결과: `game/icecave/models/{cave,solid}.glb`, `plan.json`
3. 산의 땅(`../mountain/mountain.py land`)을 다시 만들었으면 `cave.py pierce`로 어귀만 다시 뚫는다. 이미 뚫은 땅에 또 뚫지 말고 새로 만든 땅에서 시작한다
4. `sounds.py` 굴과 두 몬스터의 소리를 계산해 만든다

지운 땅의 세모는 가장 낮은 정점 하나로 모은다. 제자리에서 넓이만 없애면 그 점에 발이 걸린다.

몬스터의 몸: `../beasts/gaunt_body.py`(서리귀), `../beasts/creeper_parts.py`(서리지네).

게임 쪽
- `game/icecave/icecave.gd` 굴을 불러오고, 안에 있는 동안 바깥을 감추고, 굴을 따라가는 길(`along`)을 알려 준다
- `cave_life.gd` 서리귀, 떨어지는 고드름, 불로 녹는 얼음벽, 전리품, 나가는 틈, 저장
- `icicle.gd` 큰 소리나 불, 바람, 화살에 떨어지는 고드름
- `../beasts/gaunt.gd` 눈이 없고 소리로 찾는 서리귀, `../beasts/creeper.gd` 언 호수의 우두머리 서리지네
- `shaders/ice.gdshader` 들여다보이는 얼음. 호수에는 얼음 밑의 그림자, 갈라지는 금, 구멍을 그린다
