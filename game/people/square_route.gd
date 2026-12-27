class_name SquareRoute
extends RefCounted
## 마을 광장과 아랫마을에서 걷는 길. 우물, 큰 나무, 가판대, 집을 돌아가는 자리들을 이어 둔다(놓인 자리는 art/square/square.py와 art/lower/lower.py).

const POINTS: Array[Vector2] = [
	Vector2(0.0, 8.6), Vector2(0.2, 11.2), Vector2(3.0, 13.4), Vector2(3.4, 17.4), Vector2(3.2, 21.4),            # 0 문  1  2  3 우물 동쪽  4
	Vector2(2.0, 24.0), Vector2(-0.6, 25.0), Vector2(-2.2, 22.0), Vector2(-2.4, 18.2), Vector2(-2.6, 12.6),        # 5  6  7  8 우물 서쪽  9
	Vector2(-4.6, 24.2), Vector2(-4.6, 20.6), Vector2(-8.7, 21.1), Vector2(-8.6, 18.9), Vector2(-6.0, 18.5),       # 10  11 채소 가판대 앞  12 뒤  13  14 나무 옆
	Vector2(-10.7, 16.6), Vector2(-10.4, 25.1), Vector2(-8.6, 25.0), Vector2(-1.7, 28.0), Vector2(5.4, 9.9),       # 15 약초 집  16 핀의 집  17  18 소식판  19
	Vector2(7.7, 10.2), Vector2(8.0, 12.2), Vector2(8.9, 17.3), Vector2(8.6, 19.7), Vector2(6.6, 20.3),            # 20  21 사과 가판대 뒤  22 천 가판대 뒤  23  24
	Vector2(5.8, 27.3), Vector2(8.0, 27.2), Vector2(7.9, 25.2), Vector2(5.6, 23.9), Vector2(3.0, 28.4),            # 25 그릇 가판대 뒤  26  27  28 앞  29 큰 집 앞
	Vector2(10.4, 27.4),            # 30 그릇 장수의 집
	Vector2(10.7, 20.1), Vector2(15.2, 20.1), Vector2(18.6, 20.4), Vector2(22.9, 21.5), Vector2(28.4, 23.9),       # 31 널문  32  33  34 노부부 집 앞  35
	Vector2(31.6, 25.0), Vector2(36.2, 25.6), Vector2(42.2, 25.7), Vector2(47.0, 25.4), Vector2(50.5, 24.5),       # 36  37 마당  38 대장간 앞길  39  40 농가 앞
	Vector2(56.4, 25.6), Vector2(61.8, 25.4), Vector2(22.9, 20.0), Vector2(25.5, 24.6), Vector2(34.8, 21.9),       # 41  42 헛간 옆  43 노부부 집  44 목수 집  45 대장장이 집
	Vector2(42.6, 22.9), Vector2(42.2, 19.6), Vector2(50.6, 22.8), Vector2(35.3, 28.6), Vector2(33.5, 30.0),       # 46 대장간  47 모루 옆  48 농가 문  49 빨래터 옆  50 빨래하는 집
	Vector2(44.7, 28.8), Vector2(50.3, 28.8), Vector2(50.4, 31.6), Vector2(54.6, 33.0), Vector2(58.0, 36.0),       # 51 남매의 집  52 밭 어귀  53  54  55 배추밭
	Vector2(38.4, 27.2), Vector2(41.6, 27.4), Vector2(40.9, 30.0), Vector2(31.4, 26.2), Vector2(30.6, 30.4),       # 56 나무 옆  57  58 나무 뒤  59 장작터 옆  60 빨랫줄
	Vector2(37.0, 23.7), Vector2(-7.4, 18.2), Vector2(-7.0, 26.0), Vector2(-2.6, 11.0),                            # 61  62 나무 그늘  63 행상 자리  64
]
const LINKS := [
	[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 8], [8, 9], [9, 1], [6, 10], [7, 10], [7, 11], [10, 11], [8, 11], [8, 14], [11, 14], [14, 13], [13, 12],
	[13, 15], [10, 17], [17, 16], [6, 18], [5, 18], [1, 19], [2, 19], [19, 20], [20, 21], [22, 23], [23, 24], [24, 4], [25, 26], [26, 27], [27, 28], [28, 5], [28, 4], [5, 29], [18, 29], [6, 29], [26, 30],
	[23, 31], [24, 31], [31, 32], [32, 33], [33, 34], [34, 35], [35, 36], [36, 37], [37, 38], [38, 39], [39, 40], [40, 41], [41, 42], [34, 43], [34, 44], [35, 44], [36, 45], [37, 45],
	[38, 46], [46, 47], [40, 48], [37, 49], [49, 50], [38, 51], [39, 51], [40, 52], [39, 52], [52, 53], [53, 54], [54, 55], [37, 56], [38, 57], [56, 57], [57, 58], [49, 58], [51, 57], [56, 49],
	[36, 59], [35, 59], [59, 60], [60, 50], [45, 61], [61, 46], [61, 37], [61, 38], [13, 62], [14, 62], [17, 63], [10, 63], [9, 64], [0, 64], [1, 64],
]

## 돌아가야 하는 것들: x, z, 반지름
const BLOCKS: Array[Vector3] = [Vector3(0.6, 19.6, 1.75), Vector3(-5.6, 15.6, 2.1), Vector3(6.8, 12.4, 1.75), Vector3(7.6, 17.4, 1.75), Vector3(-7.5, 21.3, 1.75), Vector3(5.6, 26.4, 1.75), Vector3(-5.6, 32.0, 2.4)]
const GATE_Z := 8.4

## 축제 때만 다니는 자리: 잔칫상의 양 끝과 모닥불의 바깥쪽
const FESTIVE: Array[Vector2] = [Vector2(-1.95, 24.8), Vector2(3.15, 24.8), Vector2(4.05, 13.6)]
const FESTIVE_LINKS := [[65, 7], [65, 10], [65, 18], [66, 4], [66, 28], [66, 29], [67, 19], [67, 3]]
const FESTIVE_SHUT := [2, 5, 6]          ## 잔칫상과 춤추는 자리에 막힌 자리

static var _map: AStar3D
static var _is_festive := false


## 축제의 물건을 돌아가게 한다
static func festive(on: bool) -> void:
	_is_festive = on
	_map = null


## 광장 안인가
static func has(at: Vector3) -> bool:
	return at.z > GATE_Z and absf(at.x) < 14.0


## 이 길로 다닐 수 있는 곳인가. 광장에 아랫마을까지 더한 것이다
static func knows(at: Vector3) -> bool:
	return has(at) or Homes.has(at)


## 담과 놓인 물건에 닿지 않는 가장 가까운 자리
static func clear(at: Vector3) -> Vector3:
	for block in BLOCKS:
		var away := Vector2(at.x - block.x, at.z - block.y)
		if away.length() < block.z:
			away = away.normalized() * block.z
			at.x = block.x + away.x
			at.z = block.y + away.y
	at.x = clampf(at.x, -10.6, 10.6)
	at.z = minf(at.z, 29.5)
	if at.z < 9.3 and absf(at.x) > 1.0:   # 문 옆의 담
		at.z = 9.3
	return at


static func along(from: Vector3, to: Vector3) -> Array[Vector3]:
	if _map == null:
		_map = AStar3D.new()
		for i in POINTS.size():
			_map.add_point(i, Vector3(POINTS[i].x, 0, POINTS[i].y))
		for link: Array in LINKS:
			_map.connect_points(link[0], link[1])
		if _is_festive:
			for i in FESTIVE.size():
				_map.add_point(POINTS.size() + i, Vector3(FESTIVE[i].x, 0, FESTIVE[i].y))
			for link: Array in FESTIVE_LINKS:
				_map.connect_points(link[0], link[1])
			for i: int in FESTIVE_SHUT:
				_map.remove_point(i)
	var points: Array[Vector3] = []
	var start := Vector3(from.x, 0, from.z)
	var goal := Vector3(to.x, 0, to.z)
	var way := _map.get_point_path(_map.get_closest_point(start), _map.get_closest_point(goal))
	for i in way.size():
		# 첫 자리가 등 뒤에 있으면 건너뛴다
		if i == 0 and way.size() > 1 and start.distance_to(way[1]) < way[0].distance_to(way[1]):
			continue
		points.append(way[i])
	if points.size() > 1 and points[-1].distance_to(goal) + goal.distance_to(points[-2]) < points[-1].distance_to(points[-2]) * 1.02 + 0.05:
		points.pop_back()
	points.append(to)
	return points
