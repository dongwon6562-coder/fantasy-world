class_name Housemate
extends Guest
## 내 집에서 함께 사는 사람. 저녁에 제 걸상을 놓고 앉아 있고, 아침이 되면 문을 열고 일하러 나간다.

const STOOL := Vector2(0.62, 0.62)       ## 걸상과 앉은 사람의 무릎이 차지하는 넓이
const PATIENCE := 40.0                   ## 나선 뒤 이만큼 지나면 보이지 않는 데서 사라진다

var _house: House
var _seat := Vector2.INF                 # 걸상 자리. 집에서 본 자리
var _front := Vector2.DOWN               # 앉아서 보는 쪽
var _stool: Decor
var _lamp: Decor
var _going_out := false
var _gone := 0.0
var _blocks := []                         # 걸리는 것: [가운데, 반너비, 돌린 각]


func _init(name: String, house: House) -> void:
	_house = house
	_find_seat()
	super(name, "home", {})
	if has_room():
		var knees := _seat + _front * 0.50
		place = {at = _out(knees), look = _out(_seat + _front * 2.5), seat = _out(_seat), sit = 0.43}


func has_room() -> bool:
	return _seat.is_finite()


func _out(at: Vector2) -> Array:
	var point := _house.to_global(Vector3(at.x, 0.0, at.y))
	return [point.x, point.z]


## 살림과 침대와 문을 피해 가장 넓은 자리를 고른다. 방의 가운데를 보고 앉는다
func _find_seat() -> void:
	for thing: Decor in _house.home._things:
		if Decor.KINDS[thing.kind].on == "floor":
			var size: Vector3 = Decor.KINDS[thing.kind].size
			_blocks.append([Vector2(thing.position.x, thing.position.z), Vector2(size.x, size.z) * 0.5, thing.rotation.y])
	for block: Array in _house.home.taken:
		_blocks.append([block[0], block[1], 0.0])
	var best := 0.10
	for ix in 11:
		for iz in 9:
			var at := Vector2(lerpf(-2.65, 2.65, ix / 10.0), lerpf(-1.9, 1.9, iz / 8.0))
			var front := Vector2(-signf(at.x), 0.0) if absf(at.x) * 0.75 > absf(at.y) else Vector2(0.0, -signf(at.y) if at.y != 0.0 else 1.0)
			var room := 1.0
			for point: Vector2 in [at, at + front * 0.45]:
				room = minf(room, _clearance(point) - 0.27)
			room = minf(room, 0.5) + 0.05 * maxf(absf(at.x) / 2.65, absf(at.y) / 1.9)       # 벽 가까이가 아늑하다
			if room > best:
				best = room
				_seat = at
				_front = front


## 그 점에서 가장 가까운 살림까지의 거리
func _clearance(point: Vector2) -> float:
	var least := 9.0
	for block: Array in _blocks:
		var gap: Vector2 = ((point - block[0]) as Vector2).rotated(block[2]).abs() - block[1]
		least = minf(least, Vector2(maxf(gap.x, 0.0), maxf(gap.y, 0.0)).length())
	return least


## 문에서 걸상 앞까지 가는 동안 거치면 살림과 플레이어에게 가장 덜 걸리는 자리
func _via(from: Vector2, to: Vector2) -> Vector2:
	var player: Node3D = _house.get_tree().get_first_node_in_group("player")
	var here_ := _house.to_local(player.global_position)
	var best := -INF
	var found := (from + to) * 0.5
	for ix in 9:
		for iz in 7:
			var via := Vector2(lerpf(-2.4, 2.4, ix / 8.0), lerpf(-1.7, 1.7, iz / 6.0))
			var room := 0.35
			for i in 9:
				var point := from.lerp(via, i / 4.0) if i < 4 else via.lerp(to, (i - 4) / 4.0)
				if i > 0 and i < 8:
					room = minf(room, minf(_clearance(point), point.distance_to(Vector2(here_.x, here_.z)) - 0.45))
			var worth := room - 0.02 * (from.distance_to(via) + via.distance_to(to))
			if worth > best:
				best = worth
				found = via
	return found


## 집은 마을의 길이 닿지 않는 숲에 있어, 문밖에서 걸어 들어온다. at_once면 벌써 앉아 있다
func call_in(one: PersonErrand, at_once: bool) -> void:
	errand = one
	body = one._body
	one.invite(self)
	one.owner.visible = true
	one.owner.get_node("Solid/Shape").set_deferred("disabled", false)
	_stool = Decor.new("stool", "cabin")
	_house.add_child(_stool)
	_stool.position = Vector3(_seat.x, 0.0, _seat.y)
	_stool.rotation.y = atan2(_front.x, _front.y)
	_light_lamp()
	body.walk.speed = 0.9
	if at_once:
		var at := _above(_seat + _front * 0.50)
		var way := _above(_seat + _front * 2.5) - at
		body.walk.stand_at(at, atan2(way.x, way.z))
		arrive(true)
		return
	var path := _way_in()
	body.walk.stand_at(path[0], 0.0)
	_open_door()
	one._go(path.slice(1), Guest.spot(place.look))


## 등불을 상 위의 빈자리에 켜 둔다. 상이 없거나 물건이 가득하면 걸상 옆 바닥에 둔다
func _light_lamp() -> void:
	_lamp = Decor.new("lantern", "cabin")
	_house.add_child(_lamp)
	var side := _seat + _front.orthogonal() * 0.46
	_lamp.position = Vector3(side.x, 0.0, side.y)
	for table: Decor in _house.home._things:
		if table.kind != "table":
			continue
		for x: float in [-0.55, 0.55, 0.0]:
			var at := table.position + Vector3(x, Decor.KINDS.table.desk[0], 0.0).rotated(Vector3.UP, table.rotation.y)
			if not _house.home._things.any(func(thing: Decor) -> bool: return thing.resting == table and thing.position.distance_to(at) < 0.32):
				_lamp.position = at
				break
	_house.home.brought = _lamp


func _above(at: Vector2) -> Vector3:
	return _house.to_global(Vector3(at.x, 0.30, at.y))


## 문밖에서 걸상 앞까지
func _way_in() -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i in HouseModel.SLOTS:
		if _house.model.wall(i) == "door":
			var door := HouseModel.slot(i)
			for far: float in [2.6, 0.9, -0.75]:
				var at := door * Vector3(0.0, 0.0, far)
				path.append(_above(Vector2(at.x, at.z)))
				if far < 0.0:
					path.append(_above(_via(Vector2(at.x, at.z), _seat + _front * 0.50)))
			break
	path.append(_above(_seat + _front * 0.50))
	return path


func _open_door() -> void:
	if _house.model.door != null:
		_house.model.door.open()


func arrive(at_once := false) -> void:
	if _going_out:
		_gone = PATIENCE
		return
	here = true
	errand._look_at = Guest.spot(place.look)
	errand._sit_down(place, Guest.spot, at_once)


## 하던 말을 마치면 문을 열고 나간다
func go_out() -> void:
	if _going_out or errand._talk.is_busy():
		return
	_going_out = true
	here = false
	errand._leave_seat()
	body.walk.get_up()
	var path := _way_in()
	path.reverse()
	_open_door()
	errand._go(path.slice(1), path[-1])


## 나가서 보이지 않게 되었는가
func is_gone() -> bool:
	if not _going_out:
		return false
	_gone += Hearts.EVERY
	return errand._is_unseen(errand.owner.global_position) and (_gone >= PATIENCE or not _house.holds(errand.owner.global_position)) or not _house.holds((errand.get_tree().get_first_node_in_group("player") as Node3D).global_position) and errand._is_unseen(errand.owner.global_position)


func be(delta: float) -> void:
	if not here:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(7.0, 16.0)
		if not body.is_acting() and not body.is_talking():
			body.gesture(["nod", "loosen"].pick_random())


func leave() -> void:
	if errand != null:
		errand._leave_seat()
	if is_instance_valid(_stool):
		_stool.queue_free()
		_lamp.queue_free()
	super()
