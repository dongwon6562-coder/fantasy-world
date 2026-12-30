# 수첩 만들기

주인공의 수첩에 들어가는 그림은 모두 게임에서 찍어 바꾼 것이다. 지형, 건물, 얼굴이 달라지면 다시 만든다. 중간 파일은 저장소 밖 작업 폴더에 둔다.

1. `chart_views.gd` 마을과 숲을 비스듬히 내려다본 종류, 높이, 법선을 찍는다(Godot, 그림을 그리는 화면이 있어야 함)
2. `chart.py <찍은 폴더> <그림을 둘 폴더>` 잉크 선과 물감의 지도로 바꾼다. 유적은 찾은 뒤에만 보이도록 따로 나온다. 도시가 그려진 위쪽 장은 `CITY=1`로 찍고 `chart.py <찍은 폴더> <그림을 둘 폴더> city`로 만든다
3. `chart_mountain.py <그림을 둘 폴더>` 왼쪽 장(바람 부는 산). 찍은 그림 대신 `art/mountain/relief.py`의 높이로 그린다. 절반 크기로 만들어 게임에서 두 배로 키운다
3. `chart_wilds.py <그림을 둘 폴더>` 오른쪽 장 둘(동쪽 벌판부터 동쪽 관문까지, `chart_wilds_0.webp`와 `chart_wilds_1.webp`). `art/wilds/broad.py`의 높이로 그린다. 6분의 1 크기로 만들어 게임에서 키운다. 메모리를 7GB쯤 쓰니 다른 큰 일과 함께 돌리지 않는다
3. `faces_views.gd` 주민과 동물의 얼굴을 흰 바탕에 찍는다. `W=이름,이름`, 동물은 `@이름`. 한 번에 넷쯤이 알맞다
4. `faces.py <찍은 폴더> <그림을 둘 폴더>` 펜 스케치로 바꿔 한 장에 모은다. 사람을 더하면 `game/notebook/face.gd`의 `ORDER`도 고친다
5. `book.py <그림을 둘 폴더>` 가죽 표지, 종이, 책갈피, 작은 펜 그림

나온 webp는 `game/notebook/`에 둔다. 이 파이썬에는 `numpy scipy pillow opencv-python scikit-image`가 필요하다.

게임 쪽(`game/notebook/`)
- `notebook.gd` 책과 다섯 쪽, `note_style.gd` 손글씨와 단추, `face.gd` 초상과 펜 그림 자르기
- `notes.gd` 적을 것을 세상에서 모은다. 새 약속이 생기면 그 일을 맡은 노드에 `promises()`를 만들고 여기서 부른다. 새로 배우는 것은 `LESSONS`에 적고, 해냈을 때 `get_tree().call_group("notebook", "learn", 이름)`을 부른다
- `landmarks.gd` 지도에 적는 곳과 길 안내의 목적지, `ways.gd` 골목, 광장, 아랫마을, 숲길을 잇는 길, `guide.gd` 나침반과 날리는 잎
- `chart.gd` 지도. 투영 값(`X0`, `Z_MID`, `TILT`, `PX`)은 `chart.py`와 같아야 한다

처음 하는 사람을 위한 안내(`game/ui/coach.gd`)
- 새 단추를 만들면 `Coach.mark(단추, "이름")`으로 이름을 붙이고, `LESSONS`에 알려 줄 말, `_is_time`에 나올 때, `_is_done`에 해낸 때를 적는다. 앞에 적은 것이 먼저 나온다
- 싸움의 세기는 `game/system/settings.gd`의 `FIGHTS`
