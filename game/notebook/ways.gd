class_name Ways
extends RefCounted
## 플레이어에게 알려 줄 길. 광장과 아랫마을, 골목, 숲길, 산길, 큰 도시를 하나로 잇는다.

const GATE := Vector3(-4.3, 0, -39.4)
const MOUTH := Vector3(0.05, 0, 8.6)          ## 골목과 광장이 만나는 문
const CROSS := 3.2                            ## 숲길의 끝과 처음을 이만큼 안에서 잇는다

const NORTH := Vector3(-25.8, 0, -133.5)     ## 숲의 북쪽 끝에서 도시로 나서는 곳
const TO_CITY: Array[Vector3] = [Vector3(-24, 0, -138), Vector3(-16, 0, -146), Vector3(-11.4, 0, -152), Vector3(-10.8, 0, -165)]

static var _forest: AStar3D
static var _city: CityWays


## from에서 to까지 지나갈 자리들. 높이는 0이다
static func between(from: Vector3, to: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var here := _region(from)
	var there := _region(to)
	var at := Vector3(from.x, 0, from.z)
	var goal := Vector3(to.x, 0, to.z)
	while here != there:
		var next := signi(there - here)
		var gate := MOUTH if maxi(here, here + next) == 2 else GATE if maxi(here, here + next) == 1 else NORTH
		points.append_array(_walk(here, at, gate))
		at = gate
		here += next
	points.append_array(_walk(here, at, goal))
	return points


## -1 큰 도시, 0 숲, 1 골목, 2 광장과 아랫마을
static func _region(at: Vector3) -> int:
	if at.x < Mountain.WEST and at.z > NORTH.z:         # 산길은 숲길에 이어져 있다
		return 0
	return -1 if at.z < NORTH.z else 0 if at.z < Forest.GATE else 2 if SquareRoute.knows(at) or at.z > SquareRoute.GATE_Z else 1


static func _walk(region: int, from: Vector3, to: Vector3) -> Array[Vector3]:
	match region:
		-1: return _through_city(from, to)
		1: return PersonRoute.along(from, to)
		2: return SquareRoute.along(from, to)
	return _through_forest(from, to)


## 돌다리까지는 정해 둔 길로, 성문 안에서는 도시의 길로 간다
static func _through_city(from: Vector3, to: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	if from.z < -160.0 and to.z < -160.0:
		if _city == null:
			_city = CityWays.new()
		for at in _city.path(Vector2(from.x, from.z), Vector2(to.x, to.z)):
			points.append(Vector3(at.x, 0, at.y))
		return points
	var road := TO_CITY.duplicate()
	if to.z > from.z:
		road.reverse()
	var low := minf(from.z, to.z)
	var high := maxf(from.z, to.z)
	for at: Vector3 in road:
		if at.z > low + 1.0 and at.z < high - 1.0:
			points.append(at)
	if points.is_empty():
		return [to]
	if to.z < -166.0 or from.z < -166.0:         # 한쪽이 성문 안이면 거기서부터 도시의 길을 잇는다
		var gate := TO_CITY[-1]
		if to.z < from.z:
			points.append_array(_through_city(gate + Vector3(0, 0, -0.5), to))
			return points
		var inner := _through_city(from, gate + Vector3(0, 0, -0.5))
		inner.append_array(points)
		inner.append(to)
		return inner
	points.append(to)
	return points


static func _through_forest(from: Vector3, to: Vector3) -> Array[Vector3]:
	if _forest == null:
		_forest = AStar3D.new()
		var path: Array = (load("res://forest/plan.json").data as Dictionary).path
		var count := path.size() / 2
		for i in count:
			_forest.add_point(i, Vector3(path[i * 2], 0, path[i * 2 + 1]))
			if i > 0:
				_forest.connect_points(i - 1, i)
		_add_mountain(count)
		# 숲길은 한 바퀴 돌아 처음으로 온다
		var last := _forest.get_point_position(count - 1)
		for i in count / 3:
			if _forest.get_point_position(i).distance_to(last) < CROSS:
				_forest.connect_points(i, count - 1)
	var points: Array[Vector3] = []
	var a := _forest.get_closest_point(from)
	var b := _forest.get_closest_point(to)
	if from.distance_to(to) > from.distance_to(_forest.get_point_position(a)) + 2.0:      # 바로 앞이면 길로 돌아가지 않는다
		for at: Vector3 in _forest.get_point_path(a, b):
			points.append(at)
	points.append(to)
	return points


## 숲길에서 갈라져 서쪽 산으로 오르는 길
static func _add_mountain(count: int) -> void:
	var climb := [Vector3(-46, 0, -54)]
	var way: Array = (load("res://mountain/way.json").data as Dictionary).way
	for i in range(0, way.size(), 3):
		climb.append(Vector3(way[i], 0, way[i + 2]))
	var from := _forest.get_closest_point(climb[0])
	for i in climb.size():
		_forest.add_point(count + i, climb[i])
		_forest.connect_points(from if i == 0 else count + i - 1, count + i)


static func length(from: Vector3, points: Array[Vector3]) -> float:
	var sum := 0.0
	var at := Vector3(from.x, 0, from.z)
	for point in points:
		sum += at.distance_to(Vector3(point.x, 0, point.z))
		at = Vector3(point.x, 0, point.z)
	return sum


## 길을 따라 away만큼 간 자리
static func ahead(from: Vector3, points: Array[Vector3], away: float) -> Vector3:
	var at := Vector3(from.x, 0, from.z)
	for point in points:
		var next := Vector3(point.x, 0, point.z)
		var step := at.distance_to(next)
		if step >= away:
			return at.lerp(next, away / maxf(step, 0.001))
		away -= step
		at = next
	return at
