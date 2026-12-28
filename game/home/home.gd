class_name Home
extends Node3D
## 내 방 꾸미기. 시장에서 산 물건을 궤짝에서 꺼내 놓고, 있던 가구도 옮긴다.
## 내 손으로 지은 집도 같은 방법으로 꾸민다(game/house/cabin.gd). 고른 물건은 바라보는 곳을 따라온다. 이 노드 아래의 좌표는 여관 건물에서 본 자리다.

const UP := Room.UP
const LOW := Vector2(-4.05, -3.82)            ## 물건이 놓이는 바닥의 두 모서리(x, z)
const HIGH := Vector2(0.17, -0.27)
const REACH := 3.4                            ## 손이 닿는다고 치는 거리
const TURN := PI / 12.0

## 처음 놓여 있던 자리: [x, z, 돌린 각도, 받친 상의 번호]
const FIRST := [
	["table", -0.18, -1.55, PI / 2, -1], ["stool", -0.74, -1.52, PI / 2, -1], ["chest", -3.62, -3.56, 0.0, -1], ["bucket", -3.80, -2.32, 1.1, -1],
	["oldrug", -2.55, -2.35, 0.0, -1], ["bowl", -0.16, -1.18, 0.4, 0], ["pot", -0.14, -1.92, 1.2, 0],
]
## 가구를 놓을 수 없는 네모: [가운데, 반폭, 까닭, 거기 있는 것의 높이]
const TAKEN := [
	[Vector2(-1.38, -2.86), Vector2(0.62, 1.08), "침대와 겹친다", 0.66], [Vector2(-2.34, -3.62), Vector2(0.25, 0.25), "작은 상과 겹친다", 0.62],
	[Vector2(-3.62, -1.14), Vector2(0.50, 0.58), "문이 열리는 자리다", 0.0], [Vector2(-2.72, -2.55), Vector2(0.24, 0.24), "침대에서 내려설 자리다", 0.0],
]
## 벽: [벽 위의 한 점(x, z), 방을 보는 쪽, 막힌 네모들(벽을 따라 잰 두 끝, 아래와 위)]
const WALLS := [
	[Vector2(-1.9, -3.88), Vector2(0, 1), [[-2.02, -0.74, 0.0, 1.22], [-4.2, -4.0, 0.0, 2.4], [0.1, 0.3, 0.0, 2.4]]],
	[Vector2(0.24, -2.0), Vector2(-1, 0), [[-2.22, -0.93, 1.02, 2.4]]],
	[Vector2(-1.9, -0.21), Vector2(0, -1), [[-3.20, -1.66, 0.8, 2.4], [-1.05, -0.85, 0.0, 2.4]]],
	[Vector2(-4.11, -2.0), Vector2(1, 0), [[-1.80, -0.40, 0.0, 2.4], [-3.32, -1.98, 1.46, 1.76]]],
]
const RAIL := 1.12                            ## 안쪽 벽을 가로지르는 나무의 높이. 큰 천은 그 위로 늘어진다
const WINDOW := Vector3(0.235, 2.03, -1.575)  ## 커튼을 다는 자리
const SILL := [1.024, Vector2(-2.425, -0.30), 0.40, 0.09]     ## 열린 창의 턱: 높이, 가운데, 반폭, 반깊이

var up := UP
var low := LOW
var high := HIGH
var first := FIRST
var taken := TAKEN
var walls := WALLS
var rail := RAIL
var where := "room"                           ## 이 방의 이름(Place)
var key := "home"                             ## 저장할 때의 이름
var brought: Decor                            ## 함께 사는 사람이 켜 둔 등불. 내 촛불이 없을 때 방을 밝힌다
var guest: Home                               ## 궤짝을 함께 쓰는 다른 집

var _things: Array[Decor] = []
var _stored := {}                             # 궤짝에 든 것: 개수
var _blanket := ""                            # 침대에 편 담요. 빈 글이면 여관의 붉은 담요
var _fresh := false                           # 새로 온 물건을 아직 못 봤다
var _on := false                              # 꾸미는 중
var _held: Decor
var _was := {}                                # 들기 전의 자리. 새로 꺼낸 것이면 비어 있다
var _goal := {}                               # 놓일 자리
var _spin := 0.0
var _looked: Decor                            # 바라보고 있는 물건
var _place := ""
var _flicker := 0.0

var _chest := Spot.new(Vector3.ZERO, 1.9, _chest_label)
var _seat := Seat.new()
var _screen := CanvasLayer.new()
var _shelf: HBoxContainer
var _actions: VBoxContainer
var _hint: Label


func _ready() -> void:
	add_to_group("home" if where == "room" else "cabin_home")
	_chest.used.connect(start)
	add_child(_chest)
	add_child(_seat)
	_build_screen()
	for one: Array in first:
		_put(one[0], Vector3(one[1], 0, one[2]), one[3], _things[one[4]] if one[4] >= 0 else null)
	Memory.keep(self, key)
	_settle()


func _exit_tree() -> void:
	Spot.hushed = false


# ---------------------------------------------------------------- 기억

func remember() -> Dictionary:
	var kept := []
	for thing in _things:
		var at := thing.position if thing != _held else _was.get("at", Vector3.INF) as Vector3
		if _held != null and thing.resting == _held:      # 들고 있는 상 위의 것은 상이 있던 자리로 셈한다
			at = Transform3D(Basis(Vector3.UP, _was.yaw), _was.at) * (thing.get_meta("held") as Transform3D).origin
		var turn: float = thing.rotation.y if thing != _held else _was.get("yaw", 0.0)
		if not at.is_finite():
			continue
		var on := thing.resting if thing != _held else _was.get("on") as Decor
		kept.append([thing.kind, at.x, at.y - up, at.z, turn, _things.find(on), thing.wall if thing != _held else _was.get("wall", -1)])
	if where != "room":                       # 궤짝에 든 것은 여관의 방이 기억한다
		return {things = kept, blanket = _blanket}
	var stored := _stored.duplicate()
	for home: Home in [self, guest]:
		if home != null and home._held != null and home._was.is_empty():
			stored[home._held.kind] = stored.get(home._held.kind, 0) + 1
	return {things = kept, stored = stored, blanket = _blanket, fresh = _fresh}


func recall(kept: Dictionary) -> void:
	if not kept.has("things"):
		return
	stop()
	for thing in _things:
		thing.queue_free()
	_things.clear()
	for one: Array in kept.things:
		if not Decor.KINDS.has(one[0]):
			continue
		_put(one[0], Vector3(one[1], one[2], one[3]), one[4], null, int(one[6]))
	for i in mini(_things.size(), kept.things.size()):
		var on := int(kept.things[i][5])
		if on >= 0 and on < _things.size():
			_things[i].resting = _things[on]
	if where == "room":
		_stored.clear()
	for what: String in kept.get("stored", {}):
		if Decor.KINDS.has(what):
			_stored[what] = int(kept.stored[what])
	_blanket = kept.get("blanket", "")
	if where == "room":
		_fresh = kept.get("fresh", false)
	_settle()


func _put(what: String, at: Vector3, yaw: float, on: Decor = null, wall := -1) -> Decor:
	var thing := Decor.new(what, where)
	thing.position = at + Vector3(0, up + (Decor.KINDS[on.kind].desk[0] if on != null else 0.0), 0)
	thing.rotation.y = yaw
	thing.resting = on
	thing.wall = wall
	add_child(thing)
	_things.append(thing)
	return thing


## 궤짝의 단추, 걸상의 자리, 촛대의 빛을 지금 놓인 곳에 맞춘다
func _settle() -> void:
	for thing in _things:
		if thing.kind == "chest":
			_chest.position = thing.position + Vector3(0, 0.5, 0)
		elif thing.kind == "stool":
			_seat.move(thing.position, _outlook(thing))
	_dress_bed.call_deferred()


## 상이 없을 때 걸상에서 바라볼 곳
func _view(_stool: Decor) -> Vector3:
	return Vector3(SILL[1].x, up + 1.3, SILL[1].y)


## 걸상에 앉으면 상이 있는 쪽, 없으면 열린 창 쪽을 본다
func _outlook(stool: Decor) -> Vector3:
	var to := _view(stool)
	for thing in _things:
		if thing.kind == "table" and thing.position.distance_to(stool.position) < 0.95:
			to = thing.position + Vector3(0, 0.75, 0)
	return global_basis * (to - stool.position - Vector3(0, 0.95, 0))


# ---------------------------------------------------------------- 사고 받기

func count(what: String) -> int:
	return (guest.placed(what) if guest != null else 0) + _stored.get(what, 0) + placed(what)


## 이 방에 꺼내 놓은 개수
func placed(what: String) -> int:
	return _things.filter(func(thing: Decor) -> bool: return thing.kind == what).size() + (1 if _blanket == what else 0)


## 산 물건은 핀이 방의 궤짝에 넣어 둔다
func receive(what: String) -> void:
	_stored[what] = _stored.get(what, 0) + 1
	_fresh = true


## 사서 꺼내 놓은 물건의 수. 사람들이 방을 두고 하는 말이 달라진다
func charm() -> int:
	return _things.filter(func(thing: Decor) -> bool: return Decor.is_for_sale(thing.kind)).size() + (1 if _blanket else 0)


func _dress_bed() -> void:
	get_tree().call_group("inn", "dye_blanket", Decor.SURFACES["wool_" + _blanket][1] if _blanket else {})


# ---------------------------------------------------------------- 꾸미기

func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _chest_label() -> String:
	if _on or _place != where or _player().held_load() != null:
		return ""
	return "방 꾸미기" if where == "room" else "집 꾸미기"


func is_on() -> bool:
	return _on


func start() -> void:
	if _on:
		return
	_on = true
	_fresh = false
	Spot.hushed = true
	_player().arranging = true
	_player().hide_hand(true)
	get_tree().call_group("beside_choices", "make_room", true)
	_screen.visible = true
	_play("lid", -9.0)
	_refresh_screen()


func stop() -> void:
	if not _on:
		return
	_cancel()
	_on = false
	_look_at_thing(null)
	Spot.hushed = false
	_player().arranging = false
	_player().hide_hand(false)
	get_tree().call_group("beside_choices", "make_room", false)
	_screen.visible = false
	_settle()


func _process(delta: float) -> void:
	var player := _player()
	if player == null:
		return
	var now := Place.of(player.global_position)
	if now != _place:
		_place = now
		if now == where and _fresh:
			var finn: Node = get_tree().get_first_node_in_group("finn")
			var gone: bool = finn == null or finn.harm.is_out()
			get_tree().call_group("notice", "tell", "산 물건이 궤짝에 들어 있다." if gone else "핀이 산 물건을 궤짝에 넣어 두었다.")
			_fresh = false
	_light(delta)
	if not _on:
		return
	if now != where or player.wounds.fallen:
		stop()
		return
	if _held == null:
		_look_at_thing(_find())
		return
	_goal = _aim(_held)
	var why := _refuse(_held, _goal)
	_goal.why = why
	var near := 1.0 - exp(-14.0 * delta)
	_held.position = _held.position.lerp(_goal.at + _goal.out * 0.03 + Vector3(0, up + _goal.get("over", 0.0), 0), near)
	_held.rotation.y = lerp_angle(_held.rotation.y, _goal.yaw, near)
	_held.mark(-1.0 if why else 0.0)
	_tell(why if why else "둘 곳을 바라보기")
	_drag_along()


## 상에 올려 둔 것은 상과 함께 움직인다
func _drag_along() -> void:
	for thing in _things:
		if thing.resting == _held and thing != _held:
			thing.transform = _held.transform * (thing.get_meta("held") as Transform3D)


## 화면 가운데에서 가장 가까운 물건
func _find() -> Decor:
	var eye: Vector3 = _player().eye_position()
	var best: Decor = null
	var closest := 0.86
	for thing in _things:
		var size: Vector3 = Decor.KINDS[thing.kind].size
		var middle := thing.position + Vector3(0, 0.0 if thing.wall >= 0 or thing.kind == "curtain" else size.y * 0.5, 0)
		var at := to_global(middle)
		var facing: float = _player().facing(at)
		if Decor.KINDS[thing.kind].on == "rug":       # 깔개는 다른 것이 없을 때만
			facing -= 0.05
		elif Decor.KINDS[thing.kind].on == "top":
			facing += 0.006
		if eye.distance_to(at) < REACH and facing > closest:
			closest = facing
			best = thing
	return best


func _look_at_thing(thing: Decor) -> void:
	if thing == _looked:
		return
	if is_instance_valid(_looked):
		_looked.mark(0.0)
	_looked = thing
	if thing != null:
		thing.mark(1.0)
	_refresh_screen()


func _lift() -> void:
	if _looked == null:
		return
	var thing := _looked
	_look_at_thing(null)
	if Decor.KINDS[thing.kind].on == "window":
		_play("cloth", -8.0)
		_store(thing)
		return
	_was = {at = thing.position, yaw = thing.rotation.y, on = thing.resting, wall = thing.wall}
	_take(thing)


## 커튼을 다는 자리. 달 창이 없으면 INF
func _window() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -PI / 2), WINDOW)


## 작은 것을 올릴 수 있는 창턱
func _sills() -> Array[Dictionary]:
	return [{y = SILL[0], at = SILL[1], yaw = 0.0, half = Vector2(SILL[2], SILL[3]), thing = null, sill = true}]


## 궤짝에서 꺼낸다. 담요는 바로 침대에 펴고 커튼은 바로 창에 단다
func _bring_out(what: String) -> void:
	if _held != null:
		return
	if what and Decor.KINDS[what].on == "window" and not _window().origin.is_finite():
		get_tree().call_group("notice", "tell", "커튼을 달 창이 없다.")
		return
	if what == "":
		_store_blanket()
	else:
		_stored[what] -= 1
		if _stored[what] <= 0:
			_stored.erase(what)
		match Decor.KINDS[what].on:
			"bed":
				_store_blanket()
				_blanket = what
			"window":
				_put(what, _window().origin, _window().basis.get_euler().y)
			_:
				_look_at_thing(null)
				_was = {}
				var eye: Vector3 = to_local(_player().eye_position())
				var ahead: Vector3 = global_basis.inverse() * -_player().camera().global_basis.z
				var way := atan2(-ahead.x, -ahead.z)
				_take(_put(what, eye - Vector3(0, up + 0.6, 0) + ahead * 0.6, snappedf(way, PI / 2)))
				return
	_play("cloth", -7.0)
	_dress_bed()
	_refresh_screen()


func _store_blanket() -> void:
	if _blanket:
		_stored[_blanket] = _stored.get(_blanket, 0) + 1
	_blanket = ""


func _take(thing: Decor) -> void:
	_held = thing
	_spin = thing.rotation.y
	thing.lift(true)
	thing.resting = null
	thing.wall = -1
	for other in _things:
		if other.resting == thing:
			other.set_meta("held", thing.transform.affine_inverse() * other.transform)
	_play("lift", -12.0)
	_refresh_screen()


func _turn() -> void:
	_spin = snappedf(_spin + TURN, TURN)


func _set_down() -> void:
	if _held == null or _goal.is_empty():
		return
	if _goal.why:
		_play("knock", -14.0)
		return
	var thing := _held
	_held = null
	get_tree().call_group("notebook", "learn", "room")
	thing.resting = _goal.on
	thing.wall = _goal.wall
	thing.mark(0.0)
	thing.lift(false)
	var riders := _things.filter(func(other: Decor) -> bool: return other.resting == thing)
	var follow := func() -> void:
		for other: Decor in riders:
			other.transform = thing.transform * (other.get_meta("held") as Transform3D)
	thing.rotation.y = _goal.yaw
	var drop := create_tween()
	drop.tween_method(func(t: float) -> void:
		thing.position = _goal_at(thing, t)
		follow.call(), 1.0, 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	thing.set_meta("goal", [_goal.at + Vector3(0, up, 0), _goal.out])
	drop.tween_callback(func() -> void:
		_play({"rug": "cloth", "wall": "knock", "top": "set"}.get(Decor.KINDS[thing.kind].on, "thud"), -6.0)
		_settle())
	_refresh_screen()


func _goal_at(thing: Decor, away: float) -> Vector3:
	var goal: Array = thing.get_meta("goal")
	return goal[0] + goal[1] * 0.03 * away


## 산 물건을 다시 궤짝에 넣는다
func _put_away() -> void:
	if _held == null:
		return
	var thing := _held
	_held = null
	_store(thing)


func _store(thing: Decor) -> void:
	_stored[thing.kind] = _stored.get(thing.kind, 0) + 1
	_things.erase(thing)
	thing.queue_free()
	_play("cloth" if Decor.KINDS[thing.kind].on in ["rug", "window"] else "set", -10.0)
	_refresh_screen()


## 들고 있던 것을 있던 자리로 되돌린다
func _cancel() -> void:
	if _held == null:
		return
	if _was.is_empty():
		_put_away()
		return
	var thing := _held
	_held = null
	thing.position = _was.at
	thing.rotation.y = _was.yaw
	thing.resting = _was.on
	thing.wall = _was.wall
	thing.mark(0.0)
	thing.lift(false)
	for other in _things:
		if other.resting == thing:
			other.transform = thing.transform * (other.get_meta("held") as Transform3D)
	_refresh_screen()


# ---------------------------------------------------------------- 놓을 자리 찾기

## 바라보는 곳에서 이 물건이 놓일 자리: at 자리(2층 바닥에서 잰 높이), yaw, on 받친 상, wall 벽, out 떠 있는 쪽
func _aim(thing: Decor) -> Dictionary:
	var camera: Camera3D = _player().camera()
	var from := to_local(camera.global_position) - Vector3(0, up, 0)
	var way: Vector3 = global_basis.inverse() * -camera.global_basis.z
	if Decor.KINDS[thing.kind].on == "wall":
		return _aim_wall(thing, from, way)
	var half := thing.half()
	var far := _to_wall(from, way)[0] as float
	if Decor.KINDS[thing.kind].on == "top" and way.y < -0.01:
		var best := {}
		for desk in _desks(thing):
			var t: float = (desk.y - from.y) / way.y
			if t <= 0.0 or t > minf(far + 0.4, best.get("t", REACH)):
				continue
			var spot := from + way * t
			var on_desk := (Vector2(spot.x, spot.z) - (desk.at as Vector2)).rotated(desk.yaw)
			var room: Vector2 = desk.half
			if absf(on_desk.x) > room.x + 0.07 or absf(on_desk.y) > room.y + 0.07:
				continue
			var took := _spread(half, _spin - desk.yaw)
			on_desk = on_desk.clamp(-(room - took).max(Vector2.ZERO), (room - took).max(Vector2.ZERO))
			var at: Vector2 = desk.at + on_desk.rotated(-desk.yaw)
			best = {t = t, at = Vector3(at.x, desk.y, at.y), yaw = _spin, on = desk.thing, desk = desk, wall = -1, out = Vector3.UP}
		if not best.is_empty():
			return best
	var reach := minf(far, 2.6 / maxf(Vector2(way.x, way.z).length(), 0.05))
	if way.y < -0.01:
		reach = minf(reach, -from.y / way.y)
	var flat := Vector2(from.x + way.x * reach, from.z + way.z * reach)
	var took := _spread(half, _spin)
	flat = flat.clamp(low + took, high - took)
	return {at = Vector3(flat.x, 0, flat.y), yaw = _spin, on = null, wall = -1, out = Vector3.UP}


## 돌려 놓은 네모가 가로세로로 차지하는 반폭
func _spread(half: Vector2, yaw: float) -> Vector2:
	var c := absf(cos(yaw))
	var s := absf(sin(yaw))
	return Vector2(c * half.x + s * half.y, s * half.x + c * half.y)


## 작은 것을 올릴 수 있는 곳: 상과 걸상, 열린 창의 턱
func _desks(except: Decor) -> Array[Dictionary]:
	var found := _sills()
	for thing in _things:
		if thing != except and Decor.KINDS[thing.kind].has("desk"):
			var desk: Array = Decor.KINDS[thing.kind].desk
			found.append({y = desk[0], at = Vector2(thing.position.x, thing.position.z), yaw = thing.rotation.y, half = Vector2(desk[1], desk[2]), thing = thing})
	return found


## [벽까지의 거리, 벽의 번호]
func _to_wall(from: Vector3, way: Vector3) -> Array:
	var best := [INF, 0]
	for i in walls.size():
		var out: Vector2 = walls[i][1]
		var speed := Vector2(way.x, way.z).dot(out)
		if speed > -0.001:
			continue
		var t := (Vector2(from.x, from.z) - (walls[i][0] as Vector2)).dot(out) / -speed
		if t < best[0]:
			best = [maxf(t, 0.0), i]
	return best


func _aim_wall(thing: Decor, from: Vector3, way: Vector3) -> Dictionary:
	var hit := _to_wall(from, way)
	var index: int = hit[1]
	var out: Vector2 = walls[index][1]
	var size: Vector3 = Decor.KINDS[thing.kind].size
	var spot := from + way * minf(hit[0], 12.0)
	var tall := clampf(spot.y, size.y * 0.5 + 0.12, 2.22 - size.y * 0.5)
	var at := Vector2(spot.x, spot.z).clamp(low + Vector2.ONE * size.x * 0.5, high - Vector2.ONE * size.x * 0.5)
	var face: Vector2 = walls[index][0]
	if out.x == 0.0:
		at.y = face.y
	else:
		at.x = face.x
	if index == 0 and absf(tall - rail) < size.y * 0.5 + 0.06:      # 가로지르는 나무 위로 늘어뜨린다
		at.y += 0.085
	return {at = Vector3(at.x, tall, at.y), yaw = atan2(out.x, out.y), on = null, wall = index, out = Vector3(out.x, 0, out.y)}


## 놓을 수 없으면 그 까닭, 놓을 수 있으면 빈 글
func _refuse(thing: Decor, goal: Dictionary) -> String:
	var on: String = Decor.KINDS[thing.kind].on
	var at := Vector2(goal.at.x, goal.at.z)
	if on == "wall":
		var size: Vector3 = Decor.KINDS[thing.kind].size
		var along := func(p: Vector2) -> float: return p.x if (walls[goal.wall][1] as Vector2).x == 0.0 else p.y
		var u: float = along.call(at)
		for block: Array in walls[goal.wall][2]:
			if u + size.x * 0.5 > block[0] and u - size.x * 0.5 < block[1] and goal.at.y + size.y * 0.5 > block[2] and goal.at.y - size.y * 0.5 < block[3]:
				return "여기에는 걸 자리가 없다"
		for other in _things:
			if other == thing or other.wall != goal.wall:
				continue
			var gap: Vector3 = (Decor.KINDS[other.kind].size + size) * 0.5
			if absf(along.call(Vector2(other.position.x, other.position.z)) - u) < gap.x and absf(other.position.y - up - goal.at.y) < gap.y:
				return "%s 겹친다" % _with(other.kind)
		return ""
	var half := thing.half()
	if goal.on != null or goal.has("desk"):
		for other in _things:
			if other != thing and Decor.KINDS[other.kind].on == "top" and absf(other.position.y - up - goal.at.y) < 0.05 \
					and _overlap(at, half, goal.yaw, Vector2(other.position.x, other.position.z), other.half(), other.rotation.y):
				return "%s 겹친다" % _with(other.kind)
		return ""
	for block: Array in taken:
		if on == "rug" and block[2] != "문이 열리는 자리다":
			continue
		if _overlap(at, half, goal.yaw, block[0], block[1], 0.0):
			goal.over = block[3]
			return block[2]
	for other in _things:
		var rug: bool = Decor.KINDS[other.kind].on == "rug"
		if other == thing or other.resting != null or other.wall >= 0 or other.position.y > up + 0.1 or Decor.KINDS[other.kind].on == "window" or rug != (on == "rug"):
			continue
		if _overlap(at, half, goal.yaw, Vector2(other.position.x, other.position.z), other.half(), other.rotation.y):
			goal.over = 0.03 if rug else (Decor.KINDS[other.kind].size as Vector3).y       # 파묻혀 안 보이지 않게 그 위에 띄운다
			return "%s 겹친다" % _with(other.kind)
	if on == "floor":
		var body := to_local(_player().global_position)
		if _overlap(at, half, goal.yaw, Vector2(body.x, body.z), Vector2(0.24, 0.24), 0.0):
			return "내가 서 있는 자리다"
	return ""


func _with(what: String) -> String:
	var name := Decor.name_of(what)
	return name + ("와" if (name.unicode_at(name.length() - 1) - 0xAC00) % 28 == 0 else "과")


## 돌려 놓은 두 네모가 겹치는가
func _overlap(a: Vector2, half_a: Vector2, yaw_a: float, b: Vector2, half_b: Vector2, yaw_b: float) -> bool:
	for yaw: float in [yaw_a, yaw_b]:
		var gap := (b - a).rotated(yaw).abs()
		var reach := _spread(half_a, yaw_a - yaw) + _spread(half_b, yaw_b - yaw)
		if gap.x > reach.x - 0.015 or gap.y > reach.y - 0.015:
			return false
	return true


# ---------------------------------------------------------------- 촛불의 빛

func _light(delta: float) -> void:
	var lamp: Decor = null
	for thing in _things:
		if Decor.FLAMES.has(Decor.KINDS[thing.kind].get("like", thing.kind)):
			lamp = thing
	if lamp == null and is_instance_valid(brought):
		lamp = brought
	_flicker += delta
	_shine(lamp if Day.light < 0.3 and is_visible_in_tree() else null)


func _shine(lamp: Decor) -> void:
	if lamp == null:
		RenderingServer.global_shader_parameter_set("my_lamp", Vector4.ZERO)
		return
	var at := lamp.global_position + Vector3(0, 0.42, 0)
	var power := 0.44 * (1.0 + 0.05 * sin(_flicker * 9.0) + 0.04 * sin(_flicker * 23.0 + 1.0))
	RenderingServer.global_shader_parameter_set("my_lamp", Vector4(at.x, at.y, at.z, power))
	var rest := 0.10
	if lamp.resting != null:
		rest = Decor.KINDS[lamp.resting.kind].desk[2] + 0.06
	RenderingServer.global_shader_parameter_set("my_lamp_rest", rest)


# ---------------------------------------------------------------- 화면과 소리

func _build_screen() -> void:
	_screen.layer = 9
	_screen.visible = false
	_shelf = HBoxContainer.new()
	_shelf.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_shelf.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_shelf.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_shelf.offset_bottom = -16
	_shelf.add_theme_constant_override("separation", 8)
	_screen.add_child(_shelf)
	_actions = VBoxContainer.new()
	_actions.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_actions.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_actions.grow_vertical = Control.GROW_DIRECTION_BOTH
	_actions.offset_right = -UiStyle.MARGIN
	_actions.offset_left = -UiStyle.MARGIN - 150
	_actions.add_theme_constant_override("separation", 8)
	_screen.add_child(_actions)
	_hint = UiStyle.label(UiStyle.REGULAR, 16, UiStyle.INK)
	var backing := UiStyle.panel(0.5)
	backing.border_color.a = 0.0
	backing.content_margin_top = 6
	backing.content_margin_bottom = 6
	_hint.add_theme_stylebox_override("normal", backing)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = 18
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen.add_child(_hint)
	add_child(_screen)


func _refresh_screen() -> void:
	for box: Container in [_shelf, _actions]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	if not _on:
		return
	if _held != null:
		_button(_actions, "여기에 걸기" if Decor.KINDS[_held.kind].on == "wall" else "여기에 놓기", _set_down)
		if Decor.KINDS[_held.kind].on != "wall":
			_button(_actions, "돌리기", _turn)
		if Decor.is_for_sale(_held.kind):
			_button(_actions, "궤짝에 넣기", _put_away)
		if not _was.is_empty():
			_button(_actions, "되돌리기", _cancel)
		return
	if _looked != null:
		_button(_actions, "%s %s" % [Decor.with_object(_looked.kind), "걷기" if _looked.kind == "curtain" else "들기"], _lift)
	_button(_actions, "그만하기", stop)
	for what: String in _stored:
		_button(_shelf, Decor.name_of(what) + (" %d" % _stored[what] if _stored[what] > 1 else ""), _bring_out.bind(what))
	if _blanket:
		_button(_shelf, "붉은 담요", _bring_out.bind(""))
	_tell("옮길 물건을 바라보기" if _shelf.get_child_count() == 0 else "옮길 물건을 바라보거나, 궤짝에서 꺼내기")


func _tell(words: String) -> void:
	if _hint.text != words:
		_hint.text = words
		_hint.reset_size()


func _button(box: Container, text: String, act: Callable) -> void:
	var button := UiStyle.button(text)
	button.custom_minimum_size = Vector2(150, 44) if box == _actions else Vector2(84, 46)
	button.pressed.connect(act)
	box.add_child(button)


func _play(sound: String, db: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://home/sounds/%s.ogg" % sound)
	player.volume_db = db
	player.pitch_scale = randf_range(0.93, 1.07)
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()
