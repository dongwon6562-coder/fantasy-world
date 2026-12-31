class_name CityWays
extends RefCounted
## 도시에서 다닐 수 있는 곳과 길 찾기. 칸마다 벽까지의 거리와 땅의 높이는 art/city/ways.py가 잰다.
## 자리는 모두 (x, z)로 다룬다.

var plan: Dictionary

var _walk: PackedByteArray
var _high: PackedByteArray
var _wide: int
var _long: int
var _cell: float
var _corner: Vector2             # 칸이 시작되는 x와 y(=-z)
var _grid := AStarGrid2D.new()


## 도시가 아닌 곳의 길(RoadWays)은 도면을 읽지 않는다
func _init(read := true) -> void:
	if not read:
		return
	plan = load("res://city/plan.json").data
	_walk = Marshalls.base64_to_raw(plan.walk)
	_high = Marshalls.base64_to_raw(plan.high)
	_wide = plan.w
	_long = plan.h
	_cell = plan.cell
	_corner = Vector2(plan.x, plan.y)
	_grid.region = Rect2i(0, 0, _wide, _long)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for i in _walk.size():
		var at := Vector2i(i % _wide, i / _wide)
		if _walk[i] == 0:
			_grid.set_point_solid(at)
		elif _walk[i] < 14:          # 벽에 붙어 걷지 않는다
			_grid.set_point_weight_scale(at, 1.0 + (14 - _walk[i]) * 0.14)
	plan.doors = plan.doors.filter(func(door: Array) -> bool: return not path(Vector2(-11.0, -190.0), Vector2(door[0], -door[1])).is_empty())   # 기둥 뒤에 막힌 문으로는 드나들지 않는다
	for house: String in CityRooms.all:         # 이름 있는 사람이 사는 집으로 아무나 들어가 사라지지 않는다
		var step := CityRooms.doorway(house, 1.0)
		plan.doors = plan.doors.filter(func(door: Array) -> bool: return Vector2(door[0], -door[1]).distance_to(Vector2(step.x, step.z)) > 1.8)


func _index(at: Vector2) -> int:
	var i := int((at.x - _corner.x) / _cell)
	var j := int((-at.y - _corner.y) / _cell)
	return j * _wide + i if i >= 0 and j >= 0 and i < _wide and j < _long else -1


## 벽까지의 거리(m). 다닐 수 없으면 0
func room(at: Vector2) -> float:
	var i := _index(at)
	return _walk[i] * 0.1 if i >= 0 else 0.0


func is_open(at: Vector2) -> bool:
	var i := _index(at)
	return i >= 0 and _walk[i] > 0


## 땅의 높이
func ground(at: Vector2) -> float:
	var x := clampf((at.x - _corner.x) / _cell - 0.5, 0.0, _wide - 1.001)
	var y := clampf((-at.y - _corner.y) / _cell - 0.5, 0.0, _long - 1.001)
	var i := int(y) * _wide + int(x)
	var u := x - int(x)
	return lerpf(lerpf(_high.decode_s16(i * 2), _high.decode_s16(i * 2 + 2), u), lerpf(_high.decode_s16((i + _wide) * 2), _high.decode_s16((i + _wide) * 2 + 2), u), y - int(y)) * 0.01


## 거기까지 가는 길. lane은 길의 어느 쪽으로 걷는가(-1 왼쪽 끝, 1 오른쪽 끝)
func path(from: Vector2, to: Vector2, lane := 0.0) -> PackedVector2Array:
	var a := _near_open(from)
	var b := _near_open(to)
	var found := PackedVector2Array()
	if a.x < 0 or b.x < 0:
		return found
	var cells := _grid.get_id_path(a, b)
	if cells.is_empty():
		return found
	# 곧게 갈 수 있는 데까지는 곧게 간다
	var kept: Array[Vector2] = []
	var here := from
	var i := 0
	while i < cells.size() - 1:
		var next := mini(i + 1, cells.size() - 1)
		for step: int in [24, 14, 8, 4, 2]:
			if i + step < cells.size() and _is_clear(here, _middle(cells[i + step])):
				next = i + step
				break
		i = next
		here = _middle(cells[i])
		kept.append(here)
	for k in kept.size() - 1:
		var way := (kept[k + 1] - (kept[k - 1] if k > 0 else from)).normalized()
		var side := Vector2(-way.y, way.x)
		var shifted := kept[k] + side * lane * minf(room(kept[k]) * 0.75, 2.2)
		found.append(shifted if is_open(shifted) else kept[k])
	found.append(to)
	return found


func _middle(cell: Vector2i) -> Vector2:
	return Vector2(_corner.x + (cell.x + 0.5) * _cell, -(_corner.y + (cell.y + 0.5) * _cell))


func _near_open(at: Vector2) -> Vector2i:
	var middle := Vector2i(int((at.x - _corner.x) / _cell), int((-at.y - _corner.y) / _cell))
	for reach in 5:
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				var cell := middle + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == reach and _grid.region.has_point(cell) and not _grid.is_point_solid(cell):
					return cell
	return Vector2i(-1, -1)


func _is_clear(a: Vector2, b: Vector2) -> bool:
	var steps := ceili(a.distance_to(b) / 0.3)
	for i in range(1, steps):
		if room(a.lerp(b, float(i) / steps)) < 0.5:
			return false
	return true


## 그림의 각도(동쪽에서 북쪽으로, 도)를 몸이 보는 각도로
static func yaw(degrees: float) -> float:
	return atan2(cos(deg_to_rad(degrees)), -sin(deg_to_rad(degrees)))
