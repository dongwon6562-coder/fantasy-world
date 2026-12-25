class_name SquareRoute
extends RefCounted
## 마을 광장에서 걷는 길. 우물, 큰 나무, 가판대를 돌아가는 자리들을 이어 둔다(놓인 자리는 art/square/square.py).

const POINTS: Array[Vector2] = [
	Vector2(0.0, 8.6), Vector2(0.2, 11.2), Vector2(3.0, 13.4), Vector2(3.4, 17.4), Vector2(3.2, 21.4),            # 0 문  1  2  3 우물 동쪽  4
	Vector2(2.0, 24.0), Vector2(-0.6, 25.0), Vector2(-2.2, 22.0), Vector2(-2.4, 18.2), Vector2(-2.6, 12.6),        # 5  6  7  8 우물 서쪽  9
	Vector2(-4.6, 24.2), Vector2(-4.6, 20.6), Vector2(-8.7, 21.1), Vector2(-8.6, 18.9), Vector2(-6.0, 18.5),       # 10  11 채소 가판대 앞  12 뒤  13  14 나무 옆
	Vector2(-10.7, 16.6), Vector2(-10.4, 25.1), Vector2(-8.6, 25.0), Vector2(-1.7, 28.0), Vector2(5.4, 9.9),       # 15 약초 집  16 핀의 집  17  18 소식판  19
	Vector2(7.7, 10.2), Vector2(8.0, 12.2), Vector2(8.9, 17.3), Vector2(8.6, 19.7), Vector2(6.6, 20.3),            # 20  21 사과 가판대 뒤  22 천 가판대 뒤  23  24
	Vector2(5.8, 27.3), Vector2(8.0, 27.2), Vector2(7.9, 25.2), Vector2(5.6, 23.9), Vector2(3.0, 28.4),            # 25 그릇 가판대 뒤  26  27  28 앞  29 큰 집 앞
	Vector2(10.4, 27.4),            # 30 그릇 장수의 집
]
const LINKS := [
	[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 8], [8, 9], [9, 1], [6, 10], [7, 10], [7, 11], [10, 11], [8, 11], [8, 14], [11, 14], [14, 13], [13, 12],
	[13, 15], [10, 17], [17, 16], [6, 18], [5, 18], [1, 19], [2, 19], [19, 20], [20, 21], [22, 23], [23, 24], [24, 4], [25, 26], [26, 27], [27, 28], [28, 5], [28, 4], [5, 29], [18, 29], [6, 29], [26, 30],
]

## 돌아가야 하는 것들: x, z, 반지름
const BLOCKS: Array[Vector3] = [Vector3(0.6, 19.6, 1.75), Vector3(-5.6, 15.6, 2.1), Vector3(6.8, 12.4, 1.75), Vector3(7.6, 17.4, 1.75), Vector3(-7.5, 21.3, 1.75), Vector3(5.6, 26.4, 1.75), Vector3(-5.6, 32.0, 2.4)]
const GATE_Z := 8.4

static var _map: AStar3D


## 광장 안인가
static func has(at: Vector3) -> bool:
	return at.z > GATE_Z and absf(at.x) < 14.0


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
