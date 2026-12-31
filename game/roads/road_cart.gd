class_name RoadCart
extends Node3D
## 말이 끄는 짐수레. 마부는 말의 왼쪽에서 고삐를 쥐고 걷는다. 누가 앞을 막으면 선다. 바퀴가 빠지면(held) 그 자리에 기운 채 서 있다.

const WHEELS := [Vector3(0.92, 0.54, -1.05), Vector3(-0.92, 0.54, -1.05), Vector3(0.92, 0.54, 1.15), Vector3(-0.92, 0.54, 1.15)]
const RADIUS := 0.54
const HITCH := 3.45              ## 수레의 가운데에서 말의 가운데까지
const AXLES := [1.15, -1.05]
const SPEED := 1.2

var at := Vector2.ZERO           ## 말의 자리
var carter: Crowd.Walker
var held := ""                   ## 길에 멈춘 까닭. "stuck"이면 바퀴가 빠졌다
var lean := 0.0                  ## 바퀴가 빠져 기운 정도
var horse: Creature
var body: Node3D
var wheels: Array[Node3D] = []

var _folk: RoadFolk
var _path: PackedVector2Array
var _gone := 0.0                 # 길을 따라 온 거리
var _long := 0.0
var _sums := PackedFloat32Array()
var _speed := 0.0
var _yaw := 0.0
var _back := Vector2.ZERO        # 수레의 자리
var _rumble := AudioStreamPlayer3D.new()


func setup(path: PackedVector2Array, who: Crowd.Walker, folk: RoadFolk) -> void:
	_folk = folk
	carter = who
	_path = path
	_sums.append(0.0)
	for i in range(1, path.size()):
		_sums.append(_sums[-1] + path[i].distance_to(path[i - 1]))
	_long = _sums[-1]
	body = RoadProps.make("wain", true, 112.0)
	add_child(body)
	for spot: Vector3 in WHEELS:
		var wheel := RoadProps.make("wainwheel", false, 112.0)
		wheel.position = spot
		body.add_child(wheel)
		wheels.append(wheel)
	horse = Creature.make("horse", "carthorse", "")
	add_child(horse)
	horse.take_reins(true)
	var tack: Tack = horse.body.saddle_up()      # 굴레만 남기고 안장은 감춘다
	for part: Node3D in tack._body.skeleton.find_children("*", "MeshInstance3D", true, false):
		if String(part.name).contains("__") and part.get_parent().get_parent() is BoneAttachment3D and String(part.name) not in Tack.ON_HEAD:
			part.visible = false
	for rein in tack._reins:
		rein.visible = false
	var harness := RoadProps.make("harness", false, 60.0)
	var hide: MeshInstance3D = tack._body.skeleton.find_child("leather__bridle", true, false)
	for node: MeshInstance3D in harness.get_children():
		if node.mesh == WildPlaces.pieces.harness.leather and hide != null:
			node.material_override = hide.material_override
	horse.add_child(harness)
	_gone = HITCH + 1.0
	at = _spot(_gone)
	_back = _spot(_gone - HITCH)
	_yaw = _turn_of(at - _back)
	carter.doing = "led"
	carter.pace = SPEED
	_rumble.stream = load("res://roads/sounds/cart_roll.ogg")
	(_rumble.stream as AudioStreamOggVorbis).loop = true
	_rumble.unit_size = 5.0
	_rumble.max_distance = 45.0
	body.add_child(_rumble)
	_place(0.0)


func is_done() -> bool:
	return _gone >= _long - 0.5 and at.distance_to(_folk.player_at()) > 95.0


func lose(who: Crowd.Walker) -> void:
	if carter == who:
		carter = null


static func _turn_of(way: Vector2) -> float:
	return atan2(way.x, way.y)


func _spot(gone: float) -> Vector2:
	var i := clampi(_sums.bsearch(gone), 1, _path.size() - 1)
	return _path[i - 1].lerp(_path[i], clampf((gone - _sums[i - 1]) / maxf(_sums[i] - _sums[i - 1], 0.01), 0.0, 1.0))


func ahead(more: float) -> Vector2:
	return _spot(clampf(_gone + more, 0.0, _long))


## 앞에 누가 서 있는가
func _is_blocked(player: Vector2) -> bool:
	var way := Vector2(sin(_yaw), cos(_yaw))
	for one: Vector2 in [player]:
		var gap := one - at
		var along := gap.dot(way)
		if along > 0.0 and along < 4.2 and absf(gap.cross(way)) < 1.35:
			return true
	return false


func drive(delta: float, player: Vector2, _who: Node3D) -> void:
	var stop: bool = held != "" or carter == null or carter.fallen or carter.chat > 0.0 or _gone >= _long - 0.5 or _is_blocked(player)
	_speed = move_toward(_speed, 0.0 if stop else SPEED, delta * (1.6 if stop else 0.7))
	_gone = minf(_gone + _speed * delta, _long)
	at = _spot(_gone)
	_place(delta)
	if _rumble.stream != null and _rumble.playing != (_speed > 0.2):
		_rumble.playing = _speed > 0.2


func _place(delta: float) -> void:
	var gap := at - _back             # 수레는 말의 뒤를 끌려온다
	_back = at - gap.normalized() * HITCH
	var way := (at - _back).normalized()
	var turn := _turn_of(way)
	var aim := _spot(minf(_gone + 1.4, _long)) - _spot(_gone - 0.6)
	_yaw = lerp_angle(_yaw, _turn_of(aim) if aim.length() > 0.2 else turn, 1.0 - exp(-4.0 * delta) if delta > 0.0 else 1.0)
	var ground := _folk.line().ground
	var nose := Vector2(sin(_yaw), cos(_yaw))
	var front: float = ground.call(at + nose * 0.6)
	var rear: float = ground.call(at - nose * 0.6)
	horse.carry(Vector3(at.x, (front + rear) * 0.5, at.y), _yaw, _speed, atan2(front - rear, 1.2), maxf(delta, 0.001))
	var a: float = ground.call(_back + way * AXLES[0])
	var b: float = ground.call(_back + way * AXLES[1])
	var side := Vector2(way.y, -way.x)
	var left: float = ground.call(_back + side * 0.9)
	var right: float = ground.call(_back - side * 0.9)
	var basis_ := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -atan2(a - b, AXLES[0] - AXLES[1]) + lean * 0.4) * Basis(Vector3.BACK, atan2(left - right, 1.8) - lean)
	body.global_transform = Transform3D(basis_, Vector3(_back.x, (a + b) * 0.5 - absf(lean) * 0.5, _back.y))
	for i in wheels.size():
		if wheels[i].get_parent() == body:
			wheels[i].rotate_x(_speed * delta / RADIUS)
	if carter != null and carter.doing == "led" and not carter.fallen:
		var stay := at + nose * 0.75 + Vector2(nose.y, -nose.x) * 0.95
		if carter.chat <= 0.0:
			carter.at = stay
			carter.yaw = _yaw
			carter.face = _yaw
			carter.speed = _speed
			if _speed > 0.12:
				_folk._play(carter, Crowd.WALK)
			elif carter.clip == Crowd.WALK:
				_folk._play(carter, Crowd.STAND)
		carter.high = ground.call(carter.at)
