class_name Creature
extends Node3D
## 마을과 숲에 사는 동물 하나. 몸짓은 FourBody나 FowlBody가 맡고, 여기서는 어디로 가서 무엇을 할지 정한다.
## 먹이고 쓰다듬는 일과 쌓인 정은 Animals가 맡는다.

const FAR := 13.0                ## 이보다 멀면 몸을 두 장면에 한 번만 움직인다
## 동물마다: walk 걷는 빠르기, run 뛰는 빠르기, turn 1초에 도는 각도, nose 가운데에서 코끝까지, head 머리의 높이, girth 몸통의 반지름, solid 부딪히는 몸이 있는가
const TRAITS := {
	"horse": {walk = 1.35, run = 5.5, turn = 1.3, nose = 1.50, head = 1.62, girth = 0.42, solid = true},
	"dog": {walk = 1.0, run = 4.6, turn = 3.6, nose = 0.48, head = 0.62, girth = 0.16, solid = true},
	"cat": {walk = 0.62, run = 3.6, turn = 4.2, nose = 0.25, head = 0.30, girth = 0.08, solid = false},
	"hen": {walk = 0.20, run = 1.5, turn = 4.5, nose = 0.17, head = 0.36, girth = 0.14, solid = false},
	"cock": {walk = 0.42, run = 1.8, turn = 4.0, nose = 0.20, head = 0.46, girth = 0.16, solid = false},
	"chick": {walk = 0.16, run = 0.62, turn = 8.0, nose = 0.04, head = 0.08, girth = 0.04, solid = false},
	"doe": {walk = 1.0, run = 9.0, turn = 2.6, nose = 0.75, head = 1.25, girth = 0.24, solid = true},
	"ibex": {walk = 0.95, run = 7.4, turn = 3.0, nose = 0.75, head = 1.10, girth = 0.32, solid = true},
	"nanny": {walk = 0.95, run = 7.8, turn = 3.2, nose = 0.65, head = 0.95, girth = 0.27, solid = true},
	"ewe": {walk = 0.80, run = 5.2, turn = 2.6, nose = 0.62, head = 0.80, girth = 0.27, solid = true},
	"ram": {walk = 0.80, run = 5.4, turn = 2.4, nose = 0.66, head = 0.88, girth = 0.29, solid = true},
	"stag": {walk = 1.05, run = 8.6, turn = 2.2, nose = 0.85, head = 1.45, girth = 0.28, solid = true},
}

## 턱뼈에서 입술 밑까지
const MUZZLE := {"horse": Vector3(0, -0.30, 0.30), "dog": Vector3(0, -0.03, 0.14), "cat": Vector3(0, -0.02, 0.06)}

signal arrived

var id := ""                     ## 이름표. 정과 저장에 쓴다
var kind := "hen"
var body: Node3D
var doing := "stand"             ## stand, graze, sit, lie, walk
var held := false                ## 플레이어가 먹이거나 쓰다듬는 중이라 제 일을 멈췄다
var scared := 0.0                ## 이만큼 더 달아난다
var lift := 0.0                  ## 땅에서 이만큼 올라선다. 닭장의 발판
var sure := false                ## 막힌 데가 없는 길만 받는다. 앞을 살피지 않고 굽이를 크게 돈다
var ridden := false              ## 사람이 고삐를 쥐고 있다
var solid: AnimatableBody3D      ## 부딪히는 몸. 작은 짐승은 없다
var plan := Callable()           ## 할 일이 끝나면 불러 다음 일을 정한다

var _traits: Dictionary
var _path: Array[Vector3] = []
var _fast := 0.0                 # 가고 싶은 빠르기
var _speed := 0.0
var _heading := 0.0
var _face := NAN                 # 멈춰 서서 볼 방향
var _left := 0.0
var _look: Node3D                # 눈으로 좇는 것
var _look_left := 0.0
var _floor := 0.0
var _floor_in := 0.0
var _blocked_in := 0.0
var _owed := 0.0
var _voice := AudioStreamPlayer3D.new()
var _steps := AudioStreamPlayer3D.new()
var _hooves := {}                # 바닥마다의 말발굽 소리
var _slide := Vector3.ZERO
var _slide_left := 0.0


static func make(kind_: String, id_: String, color := "") -> Creature:
	var made := Creature.new()
	made.kind = kind_
	made.id = id_
	made._traits = TRAITS[kind_]
	made.body = FourBody.make(kind_, color) if FourBody.KINDS.has(kind_) else FowlBody.make(kind_, color)
	return made


func _ready() -> void:
	add_child(body)
	body.set_process(false)
	for node: VisualInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		node.layers |= 2             # 등불의 빛을 받는다
	if _traits.solid:
		solid = AnimatableBody3D.new()
		solid.sync_to_physics = false
		var shape := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = _traits.girth
		capsule.height = _traits.nose * 1.75
		shape.shape = capsule
		shape.rotation.x = PI / 2
		shape.position = Vector3(0, _traits.head * 0.62, 0.0)
		solid.add_child(shape)
		add_child(solid)
	_voice.unit_size = 3.0 if _traits.solid else 1.6
	_voice.max_distance = 45.0 if _traits.solid else 22.0
	_voice.position = Vector3(0, _traits.head, _traits.nose * 0.8)
	_voice.bus = "Outside"
	add_child(_voice)
	if kind in ["horse", "dog"]:
		_steps.unit_size = 1.8
		_steps.max_distance = 20.0
		_steps.volume_db = -8.0 if kind == "horse" else -20.0
		_steps.max_polyphony = 4
		_steps.bus = "Outside"
		add_child(_steps)
		body.stepped.connect(_on_step)


# ---------------------------------------------------------------- 시키는 일

## 그 자리에 세운다
func put(at: Vector3, yaw: float) -> void:
	_heading = yaw
	rotation.y = yaw
	global_position = at
	_path.clear()
	_speed = 0.0
	_floor = ground(at)
	global_position.y = _floor
	_floor_in = 0.0


## 길을 따라간다. fast는 걷기 0에서 뛰기 1
func go(path: Array[Vector3], fast := 0.0) -> void:
	_path = path
	_fast = lerpf(_traits.walk, _traits.run, fast)
	doing = "walk"
	_face = NAN


## 멈춰 서서 time 동안 그 일을 한다
func stay(what: String, time: float, yaw := NAN) -> void:
	_path.clear()
	doing = what
	_left = time
	_face = yaw


## 부딪히는 것을 따지지 않고 time 초에 거기까지 걸어간다
func pace_to(at: Vector3, time: float) -> void:
	_slide = Vector3(at.x - global_position.x, 0, at.z - global_position.z) / time
	_slide_left = time


func watch(what: Node3D, time: float) -> void:
	_look = what
	_look_left = time


## 다 와 가니 걸음을 늦춘다
func slow_down() -> void:
	_fast = minf(_fast, lerpf(_traits.walk, _traits.run, 0.2))


func is_going() -> bool:
	return not _path.is_empty()


## 무서운 것에서 달아난다
func bolt(from: Vector3, time: float) -> void:
	scared = maxf(scared, time)
	held = false
	doing = "stand"
	_left = 0.0
	_path.clear()
	if plan.is_valid():
		plan.call(from)


func say(sound: String, volume := 0.0, pitch := 1.0) -> void:
	_voice.stream = load("res://beasts/sounds/%s.ogg" % sound)
	_voice.volume_db = volume
	_voice.pitch_scale = pitch * randf_range(0.95, 1.05)
	_voice.play()


func is_saying() -> bool:
	return _voice.playing


## 코끝이 닿는 자리에서 at을 볼 때 서야 할 곳
func reach_spot(at: Vector3, gap: float) -> Vector3:
	var away := global_position - at
	away.y = 0.0
	return at + (away.normalized() if away.length() > 0.05 else Vector3.BACK) * (_traits.nose + gap)


func nose() -> float:
	return _traits.nose


func head() -> Vector3:
	return body.spot("head")


## 입 바로 밑
func mouth() -> Vector3:
	return body.spot("jaw") + global_basis * MUZZLE.get(kind, Vector3.ZERO)


func heading() -> float:
	return _heading


# ---------------------------------------------------------------- 사람을 태울 때

## 고삐를 쥐거나 놓는다. 쥐고 있는 동안에는 제 마음대로 움직이지 않는다
func take_reins(on: bool) -> void:
	ridden = on
	held = on
	_path.clear()
	_look_left = 0.0
	doing = "stand"
	_left = 3.0
	_speed = 0.0
	if not on:
		_floor = global_position.y
		body.leap = -1.0
		body.back = false


## 사람이 모는 대로 그 자리에 그 빠르기로 옮긴다
func carry(at: Vector3, yaw: float, fast: float, tilt: float, delta: float) -> void:
	_heading = yaw
	_speed = absf(fast)
	rotation.y = yaw
	global_position = at
	body.rotation.x = -tilt
	body.back = fast < -0.05
	body.speed = _speed
	body.graze = lerpf(body.graze, 0.0, 1.0 - exp(-6.0 * delta))
	body.lie = 0.0
	body.chew = 0.0
	body.alert = lerpf(body.alert, 0.35, 1.0 - exp(-3.0 * delta))
	body.gaze = body.gaze.lerp(Vector2(body.turn * 0.35, 0.0), 1.0 - exp(-4.0 * delta))
	body.move(delta)


## 뛰어넘고 네 발로 내려앉는 소리
func thud() -> void:
	for i in 3:
		_hoof(1.0 + i * 0.5)


# ---------------------------------------------------------------- 움직임

func live(delta: float, eye: Vector3) -> void:
	scared = maxf(scared - delta, 0.0)
	_walk(delta)
	if _path.is_empty() and not held:
		_left -= delta
		if _left <= 0.0 and plan.is_valid():
			plan.call(Vector3.INF)
	_owed += delta
	var far := eye.distance_to(global_position)
	var rare := 1 if far < 3.0 else 4 if not Seen.is_seen(global_position + Vector3(0, 0.7, 0), 2.0, self) else 1 if far <= FAR else 2 if far < 26.0 else 4
	if Engine.get_process_frames() % rare != get_index() % rare:
		return
	_move_body(_owed)
	_owed = 0.0


func _walk(delta: float) -> void:
	var want := 0.0
	var aim := _heading
	if not _path.is_empty():
		var gap := _path[0] - global_position
		gap.y = 0.0
		var near: float = maxf(0.12 if _traits.nose < 0.3 else 0.3, _speed * (0.24 if sure else 0.14))
		if gap.length() < near:
			_path.pop_front()
			if _path.is_empty():
				doing = "stand"
				_left = 0.0
				arrived.emit()
		else:
			aim = atan2(gap.x, gap.z)
			var off := absf(angle_difference(_heading, aim))
			want = _fast * (clampf(1.25 - off * 0.8, 0.12, 1.0))
			if _path.size() == 1:        # 다 와 가면 걸음을 늦춘다
				want = minf(want, maxf(gap.length() * 1.8, _traits.walk * 0.6))
			_blocked_in -= delta
			if _blocked_in <= 0.0 and not sure:
				_blocked_in = 0.25
				if _is_blocked(aim):
					_path.clear()
					doing = "stand"
					_left = randf_range(0.2, 0.8)
					want = 0.0
	elif is_finite(_face):
		aim = _face
	var turn := angle_difference(_heading, aim)
	var step := clampf(turn, -_traits.turn * delta, _traits.turn * delta)
	_heading = wrapf(_heading + step, -PI, PI)
	body.turn = lerpf(body.turn, clampf(turn * 0.8, -1.0, 1.0), 1.0 - exp(-5.0 * delta))
	if _path.is_empty() and absf(turn) > 0.15:   # 제자리에서 도는 동안 발을 옮긴다
		want = _traits.walk * 0.28
	_speed = move_toward(_speed, want, delta * (_traits.run * 1.3 if want > _speed else _traits.run * 1.8))
	rotation.y = _heading
	if _slide_left > 0.0:
		_slide_left -= delta
		_speed = _slide.length()
		global_position += _slide * delta
		global_position.y = lerpf(global_position.y, _floor + lift, 1.0 - exp(-2.2 * delta))
		return
	if _speed > 0.01 and not (_path.is_empty() and want > 0.0):
		global_position += Vector3(sin(_heading), 0, cos(_heading)) * _speed * delta
	_floor_in -= delta * (0.3 + _speed)
	if _floor_in <= 0.0:
		_floor_in = 0.12
		_floor = ground(global_position)
	global_position.y = lerpf(global_position.y, _floor + lift, 1.0 - exp((-12.0 if lift == 0.0 else -2.2) * delta))


func _move_body(delta: float) -> void:
	var ease_ := 1.0 - exp(-3.2 * delta)
	var still := _speed < 0.05
	body.speed = _speed
	body.graze = lerpf(body.graze, float(doing == "graze" and still), ease_)
	body.lie = lerpf(body.lie, float(doing == "lie" and still), ease_ * 0.7)
	body.sit = lerpf(body.sit, float(doing == "sit" and still), ease_)
	body.lie = 0.0 if body.lie < 0.01 else body.lie
	body.sit = 0.0 if body.sit < 0.01 else body.sit
	body.chew = lerpf(body.chew, float(doing == "graze" and still) * float(FourBody.KINDS.has(kind)), ease_)
	_look_left -= delta
	var gaze := Vector2.ZERO
	if _look_left > 0.0 and is_instance_valid(_look):
		var to := to_local(_look.global_position + Vector3(0, 1.45 if _look.is_in_group("player") else 0.5, 0)) - Vector3(0, _traits.head, _traits.nose * 0.7)
		gaze = Vector2(clampf(atan2(to.x, to.z), -1.25, 1.25), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.7, 0.7 if kind in ["hen", "cock", "chick"] else 0.16))
	body.gaze = body.gaze.lerp(gaze, 1.0 - exp(-4.0 * delta))
	body.alert = lerpf(body.alert, float(_look_left > 0.0 or scared > 0.0), ease_)
	body.move(delta)


## 앞에 담이나 울타리가 있는가
func _is_blocked(aim: float) -> bool:
	return not is_clear(global_position, global_position + Vector3(sin(aim), 0, cos(aim)) * (_traits.nose + 0.25 + _speed * 0.3))


func is_clear(from: Vector3, to: Vector3) -> bool:
	var up := Vector3(0, clampf(_traits.head * 0.42, 0.10, 0.42), 0)
	var query := PhysicsRayQueryParameters3D.create(from + up, Vector3(to.x, from.y, to.z) + up)
	query.collide_with_areas = false
	query.exclude = _mine()
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.normal.y > 0.7 or hit.collider is AnimatableBody3D or hit.collider is CharacterBody3D


func _mine() -> Array[RID]:
	var out: Array[RID] = []
	for child in get_children():
		if child is CollisionObject3D:
			out.append(child.get_rid())
	return out


func ground(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, at.y + 0.9, at.z), Vector3(at.x, at.y - 3.0, at.z))
	query.exclude = _mine()
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit and not hit.collider is AnimatableBody3D and not hit.collider is CharacterBody3D else at.y


func _on_step(_at: Vector3) -> void:
	if get_viewport().get_camera_3d().global_position.distance_to(global_position) > 18.0:
		return
	if kind == "horse":
		_hoof(0.0)
		return
	_steps.stream = load("res://alley/sounds/step_stone_%d.ogg" % randi_range(1, 6))
	_steps.pitch_scale = randf_range(1.5, 1.8)
	_steps.play()


## 말발굽 소리. 돌과 흙과 나무에서 다르고, 빠를수록 크다
func _hoof(louder: float) -> void:
	var floor_kind := Riding.floor_at(global_position)
	if not _hooves.has(floor_kind):
		var sounds := AudioStreamRandomizer.new()
		sounds.random_pitch = 1.10
		sounds.random_volume_offset_db = 2.5
		for i in range(1, 5):
			sounds.add_stream(-1, load("res://beasts/sounds/hoof_%s_%d.ogg" % [floor_kind, i]))
		_hooves[floor_kind] = sounds
	if _steps.stream != _hooves[floor_kind]:
		_steps.stream = _hooves[floor_kind]
	_steps.volume_db = lerpf(-11.0, -2.0, smoothstep(1.0, 9.0, _speed)) + louder
	_steps.play()
