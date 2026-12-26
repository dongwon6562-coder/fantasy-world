# 아랫마을

광장 동쪽 널문 밖의 주택가, 대장간, 밭을 만드는 스크립트. 결과물은 `game/lower`에 들어간다. 좌표는 골목과 같다(x 오른쪽, +y가 골목 쪽, 게임에서는 z = -y).

- `lower.py` 배치와 바깥 모형: 길(`LANE`), 마당, 집 여섯 채(`HOUSES`, 광장의 `cottage.py`를 쓴다), 대장간, 헛간, 울타리, 빨래터, 밭
- `inside.py` 들어갈 수 있는 세 집(n1 노부부, n2 대장장이네, n3 농부네)의 안
- `pictures.py` 밀, 배추, 짚 그림
- `build_lower.py` 모형을 모아 내보내고 빛을 굽는다
- `light.py` 집 안의 구운 빛을 합친다. 바깥은 `art/alley/lightmap.py`, `night.py`, `day.py`를 함께 쓴다

순서(기하를 바꾸면 처음부터):

1. `gv pictures.py`
2. `bv build_lower.py geometry`, `bv build_lower.py homes` (`look`, `look_homes`로 먼저 본다)
3. `bash bake.sh outside`, `bash bake.sh homes` (4코어에서 모두 두 시간쯤. 둘을 한꺼번에 돌려도 전체 시간은 같다)
4. `bv light.py 2048`, `bv ../alley/lightmap.py 2048 lower`, `bv ../alley/night.py 2048 lower`, `bv ../alley/day.py light 2048 lower`
5. 만들어진 `.hdr`마다 `godot --headless --path game -s ../art/pack_light.gd -- res://...hdr`
6. `bv ../light/slim.py lower` 한 번만, `bv ../light/shade.py lower`
7. `bv build_lower.py cut`은 옛 들판과 광장의 널문, 막힌 벽을 도려낸다. 골목이나 광장을 다시 만들었을 때만 다시 한다(여러 번 해도 된다)
8. `bv ../weather/weather.py roofs`, `pack` 비를 막는 지붕

게임 쪽: `game/lower/lower.gd`(문, 집 안, 불, 창의 불빛), `homes.gd`(자리), 사람이 다니는 길은 `game/people/square_route.gd`.
집을 옮기면 `square_route.gd`의 자리와 주민의 `day`, `life.gd`의 굴뚝 자리도 함께 옮긴다. 자리들은 `/root/build/lower/plan.json`에 적힌다.
