# 그리는 양 줄이기

모형을 새로 만들거나 고친 다음에 돌린다. 눈에 보이는 모습은 그대로 두고, iPhone이 한 장에 그리는 삼각형만 줄인다.

1. `python slim.py alley | square | lower` 작은 소품과 기와의 삼각형을 덜어 낸다. `art/alley/assemble.py`나 `art/square/build_square.py`, `art/lower/build_lower.py`로 배경을 다시 만든 다음에 한 번만 돌린다. bpy가 든 파이썬으로 돌린다.
2. `python shade.py alley | square | lower | city` 배경의 그림자만 드리우는 `shade.glb`를 만든다. 어떤 물건이 그림자를 드리우는지는 `game/alley/alley.gd`의 `_dress`와 맞춰야 한다.
3. `python strands.py <사람의 glb>` 머리카락과 수염의 띠에서 없어도 모양이 같은 마디를 덜어 낸다. `art/people`로 사람을 새로 만든 다음 한 번만 돌린다.
4. `python pack.py <사람과 짐승의 glb>`와 `python pack.py --press <nature.glb>` 보이는 모습은 그대로 두고 파일과 메모리를 줄인다. 그다음 `godot --headless --path game --import`
5. `python thin.py alley | square | lower | city` 멀리서 대신 그리는 성긴 덩굴과 꽃 `thin.glb`를 만든다. 긴 덩굴은 나눠서 `nature.glb`에 다시 담고 `sight.json`에도 적는다.
6. `godot --headless --path game -s ../art/light/light.gd -- <이름> <이름> ...` 사람마다 `<이름>_light.res`와 `<이름>_far.res`를 만든다. 사람의 모형을 고쳤으면 꼭 다시 돌린다. 안 돌리면 멀리서는 옛 모습이 보인다.
7. 큰 도시 사람(`city..`)을 고쳤으면 `art/city/crowd.gd`로 인파 모형도 다시 만든다.
8. `art/light/sight.gd` 마을의 칸마다 무엇이 보이는지 재서 `game/alley/sight.json`에 적는다. 게임은 `game/alley/sight.gd`가 이것을 읽어, 집과 담에 가려 안 보이는 조각을 그리지 않는다. 배경의 모형이나 조각의 이름을 바꾸면 다시 돌린다. 안 돌리면 새 조각이 사라져 보일 수 있다. 둘로 나누어 돌리면 한 시간쯤 걸린다.

사람은 5m(`PersonLook.LIGHT_FROM`)보다 멀면 가벼운 모형으로, `PersonLook.FAR_FROM`보다 멀면 그림 한 장 없이 정점 색만 입힌 한 덩어리로 바뀐다. 그보다 멀리 있는 사람은 가까이 올 때까지 자세한 모형을 읽어 들이지 않는다(`game/people/resident.gd`). 뼈로 움직이는 모형은 정점을 눌러 담으면(COMPRESS_ATTRIBUTES) 화면이 깨진다.

멀어지면 바꿔 그리는 간단한 모양(LOD)은 `game/system/honest_lod.gd`가 모형을 가져올 때 다시 만든다. 엔진이 적는 어긋남은 각진 나무 기둥에서 실제의 열 배가 넘어, 멀리서도 가장 자세한 모양을 그리기 때문이다. 배경의 `static.glb`, `shade.glb`와 사람의 `.import`에 `import_script/path`로 적혀 있다. 새 모형을 더하면 같은 줄을 적는다. 얼굴과 줄무늬 천은 달라 보여서 엔진의 것을 그대로 쓴다. 이 스크립트를 고치면 모형 파일을 `touch`하고 `.godot/imported`의 같은 이름 `.md5`를 지운 다음 다시 가져온다.

인파는 부위마다 따로 줄인다(`art/city/crowd_maker.gd`). 한꺼번에 줄이면 머리나 윗몸이 통째로 사라진다. 그림자는 한 단계 간단한 모형이 맡는다.

담는 설정(`.import`)도 크기를 가른다.
- 그림은 `compress/mode=2`와 `mipmaps/generate=true`로 담는다. 빠뜨리면 한 장이 메모리를 4배로 쓰고 멀리서 자글거린다.
- 스스로 그림자를 드리우지 않는 모형(사람, 배경의 `static`, `nature`, 방)은 `meshes/create_shadow_meshes=false`로 담는다. 켜 두면 쓰지 않는 모양이 한 벌 더 들어간다.

표정은 엔진의 표정 모양(blend shape)을 쓰지 않는다. 엔진의 것은 모양마다 자리와 결을 통째로 갖고 있어, 수염 하나가 8MB를 쓴다. 모형을 가져올 때 `game/people/face_book.gd`가 움직이는 양만 그림 한 장에 옮겨 적고, `game/people/shaders/face.gdshaderinc`가 점을 옮긴다. glb에는 표정 모양을 전과 같이 담으면 된다. 새 재질로 표정을 짓게 하려면 `KINDS`에 이름을 더하고 셰이더의 `vertex()`에서 `face_move`를 부른다. 되돌리려면 `honest_lod.gd`의 `FaceBook.press(scene)` 한 줄과 `person_body.gd`의 `_show_face`를 보면 된다(표정 모양이 남아 있는 조각은 지금도 엔진의 것으로 움직인다).

수첩의 지도는 메모리를 70MB쯤 쓰는 큰 그림이라, 수첩을 펼치면 뒤에서 읽고 덮으면 놓아 준다(`Chart.warm`, `Chart.forget`).

0.1.36에서 줄인 결과: 게임 데이터 셈한 값 1,173 → 1,060MiB, 표정이 쓰는 메모리 188 → 59MiB, 시장에서 잰 모형 메모리 681 → 585MB.

삼각형 수를 잴 때는 화면의 폭을 iPhone(2556)에 맞춘다. 작은 창에서 재면 엔진이 모형을 더 간단히 그려서 실제보다 훨씬 적게 나온다.

| 화질 Q2에서 본 곳 | 전 (모습 + 그림자) | 후 |
|---|---|---|
| 골목 | 135만 + 125만 | 96만 + 35만 |
| 광장 입구 | 127만 + 92만 | 85만 + 32만 |
| 광장 끝에서 본 전체 | 183만 + 121만 | 123만 + 42만 |

0.1.25에서 큰 도시를 줄인 결과. 사람은 멀리서 보는 인파 모형만 있을 때다.

| 화질 Q2에서 본 곳 | 전 (모습 + 그림자) | 후 |
|---|---|---|
| 시장 | 62만 + 60만 | 45만 + 21만 |
| 거리 | 95만 + 27만 | 56만 + 9만 |
| 성 앞마당 | 92만 + 50만 | 58만 + 17만 |

## 계산과 멈칫거림 (0.1.47)

그림이 아니라 게임의 계산이 느릴 수도 있다. 광장에서 스크립트가 한 장에 쓰는 시간은 11.9 → 5.5ms가 되었다(개발 컴퓨터, 화면 없이 잰 값). 사람의 뼈를 움직이는 일이 대부분이었다.

- `game/system/seen.gd` 화면에 보이는가. 보지 않는 사람은 2.2m 밖에서 네 장에 한 번(걷거나 말하면 두 장에 한 번)만 움직이고, 8m 밖에 가만히 선 사람은 두 장에 한 번 움직인다. 손가락은 5m 밖에서 쥔 정도가 바뀔 때만 셈한다. 싸우는 사람은 `always_seen`을 켜서 늘 움직인다. 비룡, 사슴, 동물도 멀거나 안 보이면 드물게 움직인다.
- `game/system/ahead.gd` 곧 쓸 파일을 뒤에서 읽어 쥐고 있는다. 새 장소나 무리를 만들면 모형뿐 아니라 그림과 무기 파일까지 여기에 적고, 다 읽힌 다음에 세운다.
- 여럿을 세울 때는 한 장에 하나씩 세운다(`Lairs._coming`, `City._build`). 불러오기로 바로 곁에 나타날 때만 한꺼번에 세운다.
- `Arms.make`는 한 번 꺼낸 물건을 기억한다. 전에는 화살 한 대마다 무기 파일 넷을 다시 읽었다.
- `Quality.frugal`(0~2): 느린 까닭이 계산이면 화질을 낮춰도 빨라지지 않으므로 화면은 그대로 두고 먼 사람의 움직임부터 아낀다. FPS 글자의 `Q2-1`에서 뒤의 1이 이 단계이고, CPU가 계산에 든 시간(ms)이다.

걸어가며 가장 오래 멈춘 한 장(초속 4m, 개발 컴퓨터): 숲으로 들어설 때 599 → 43ms, 도시로 가는 길 590 → 40ms 아래.
