class_name Boar
extends Node3D
## 멧돼지 골짜기의 멧돼지 한 마리. 코로 땅을 파다가, 사람이 다가오면 고개를 들고 버틴다. 더 다가오면 수컷은 들이받고 암컷은 달아난다.
## 곧게만 달려든다. 옆으로 비키면 지나쳐 가고, 나무에 머리를 박으면 한참 어지러워한다.

const RUN := 7.2
const WARN := 13.0               ## 이만큼 다가오면 고개를 든다
const TOO_NEAR := 7.5            ## 이만큼 다가오면 덤비거나 달아난다
const HURT := 0.24
const FAR := 34.0                ## 제 골짜기에서 이만큼 벗어나면 돌아간다

## root 땅을 팜, walk 자리를 옮김, watch 노려봄, charge 돌진, slow 돌진 끝에 멈춤, reel 머리를 박아 어지러움, flee 달아남, dead
var state := "root"
var id := 0
var sow := false
var hp := 13.0
var home := Vector3.ZERO
var pack: Boars

var _body: BoarBody
var _player: Node3D
var _solid := AnimatableBody3D.new()
var _voice := AudioStreamPlayer3D.new()
var _time := 0.0
var _until := 5.0
var _yaw := 0.0
var _speed := 0.0
var _goal := Vector3.ZERO
var _aim := Vector3.FORWARD
var _struck := false
var _angry := 0                  # 이어서 덤빌 횟수
var _look := 0.0
var _side := 1.0
var _slain := false


func _ready() -> void:
	for group: String in ["beasts", "windblown"]:
		add_to_group(group)
	_body = BoarBody.new(0.76 if sow else 0.92, sow)
	add_child(_body)
	_yaw = randf() * TAU
	_until = randf_range(3.0, 9.0)
	var shape := CollisionShape3D.new()
	var tube := CapsuleShape3D.new()
	tube.radius = 0.30
	tube.height = 1.5
	shape.shape = tube
	shape.rotation.x = PI / 2
	shape.position.y = 0.52
	_solid.sync_to_physics = false
	_solid.add_child(shape)
	add_child(_solid)
	_voice.position.y = 0.6
	_voice.unit_size = 5.0
	_voice.max_distance = 50.0
	_voice.bus = "Outside"
	add_child(_voice)
	global_position = home
	rotation.y = _yaw


func is_hunting() -> bool:
	return state in ["charge", "slow", "reel"] or state == "watch" and _angry > 0


func is_out() -> bool:
	return state == "dead"


func made_of() -> String:
	return "flesh"


func might() -> float:
	return 1.8


func girth() -> float:
	return 0.55


func chest() -> Vector3:
	return global_position + Vector3(0, 0.55, 0)


func wind_at() -> Vector3:
	return chest()


func threat() -> float:
	return clampf(1.0 - (_gap().length() - 1.2) / 5.0, 0.0, 1.0) if state == "charge" and not _struck else 0.0


func is_open() -> bool:
	return state in ["reel", "slow"]


func smoulder() -> void:
	_body.scorch = 1.0


func _gap() -> Vector3:
	return (_player.global_position - global_position) * Vector3(1, 0, 1)


func _begin(next: String, until := 0.0) -> void:
	state = next
	_time = 0.0
	_until = until
	_struck = false


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	match state:
		"root": _root()
		"walk": _wander(delta)
		"watch": _watch(delta)
		"charge": _charge(delta)
		"slow": _slow()
		"reel": _reel(delta)
		"flee": _flee(delta)
		"dead":
			_body.fallen = move_toward(_body.fallen, 1.0, delta * 1.7)
			_speed = 0.0
	if state in ["root", "watch", "slow", "reel"]:
		_speed = move_toward(_speed, 0.0, delta * (4.0 if state == "slow" else 12.0))
		_advance(delta)
	_ease(delta)
	_body.speed = _speed


func _ease(delta: float) -> void:
	for part: Array in [["root_", state == "root" and _speed < 0.1, 1.5], ["ram", state == "charge", 3.0], ["growl", state in ["charge", "watch"], 2.0], ["paw_at", state == "watch" and not sow and _time > 0.8, 3.0], ["lame", state == "reel", 1.0]]:
		_body.set(part[0], move_toward(_body.get(part[0]), float(part[1]), delta * part[2]))
	_body.scorch = move_toward(_body.scorch, 0.0, delta * 0.3)


## 얼마나 눈치챘는가
func _feels() -> bool:
	if Indoors.now() != "" or not _player.visible:
		return false
	var far := _gap().length()
	var noise: float = maxf(_player.noise(), 0.9 if _player.riding.is_on() else 0.0)
	return far < WARN * (0.42 + noise * 1.3) * (0.7 if Skill.has("quiet") else 1.0)


func _root() -> void:
	if _look < 0.0:
		_look = 0.3
		if _feels():
			_startle()
			return
	if _time > _until:
		_goal = home + Vector3(randf_range(-9.0, 9.0), 0, randf_range(-9.0, 9.0))
		_begin("walk", 12.0)


func _startle() -> void:
	_say("tusker_grunt_%d" % randi_range(1, 2), 1.0)
	_begin("watch", randf_range(2.2, 4.0))
	pack.warn(self)


func _wander(delta: float) -> void:
	if _look < 0.0:
		_look = 0.3
		if _feels() and _gap().length() < WARN:
			_startle()
			return
	if _walk(_goal, 0.9, delta) or _time > _until:
		_begin("root", randf_range(5.0, 14.0))


## 버티고 서서 노려본다. 물러나면 다시 땅을 판다
func _watch(delta: float) -> void:
	_face(_player.global_position, 2.6 * delta)
	var far := _gap().length()
	if far < TOO_NEAR and _time > 0.9 or _angry > 0 and _time > 0.9:
		if sow and _angry < 1:
			_run_away()
		elif absf(_off(_player.global_position)) < 0.4:
			_aim = _gap().normalized()
			_say("tusker_charge", 2.0)
			_begin("charge", 2.2)
	elif _time > _until:
		_angry = 0
		if far < WARN and sow:
			_run_away()
		else:
			_begin("root", randf_range(4.0, 9.0))


func _charge(delta: float) -> void:
	_speed = move_toward(_speed, RUN, delta * 14.0)
	var gap := _gap()
	if gap.length() > 3.0:           # 처음에만 조금 따라 돈다
		_aim = _aim.slerp(gap.normalized(), clampf(delta * 0.9, 0.0, 1.0)) if _aim.dot(gap.normalized()) > 0.3 else _aim
	_face(global_position + _aim * 5.0, 5.0 * delta)
	if _is_shut(1.1):
		_say("tusker_crash", -3.0)
		_say_words("멧돼지가 나무에 머리를 박았다.")
		_begin("reel", 2.4)
		_speed = 0.0
		return
	_advance(delta)
	if not _struck and gap.length() < 1.45 and _ahead().dot(gap.normalized()) > 0.45:
		_struck = true
		_player.wounds.hurt(HURT * randf_range(0.9, 1.1), chest(), "boar", self)
		_body.toss = 0.7 * _side
		_side = -_side
	if _time > _until or _struck and gap.length() > 3.5 or gap.length() > 2.5 and _aim.dot(gap.normalized()) < -0.2:
		_begin("slow", 1.3)


func _slow() -> void:
	_body.toss = move_toward(_body.toss, 0.0, 0.05)
	if _time < _until:
		return
	_angry -= 1
	if _angry > 0 and _gap().length() < 26.0 and Indoors.now() == "":
		_begin("watch", 3.0)
	else:
		_run_away()


func _reel(_delta: float) -> void:
	_body.gaze = Vector2(sin(_time * 2.6) * 0.5, -0.3)
	if _time > _until:
		_body.gaze = Vector2.ZERO
		_begin("slow", 0.2)


func _run_away() -> void:
	_angry = 0
	var way := -_gap().normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6))
	if (global_position + way * 20.0).distance_to(home) > FAR:
		way = way.slerp((home - global_position).normalized(), 0.5).normalized() if way.dot((home - global_position).normalized()) > -0.9 else way.rotated(Vector3.UP, 1.4)
	_goal = global_position + way * 24.0
	_say("tusker_hurt_%d" % randi_range(1, 2), -4.0)
	_begin("flee", 6.0)


func _flee(delta: float) -> void:
	if _walk(_goal, RUN * 0.92, delta) or _time > _until:
		_begin("root", randf_range(5.0, 10.0))


# ---------------------------------------------------------------- 맞기
func cut(from: Vector3, power: float, _heavy: bool) -> bool:
	if state == "dead":
		return true
	var much := power * (1.5 if is_open() else 2.2 if state in ["root", "walk"] else 1.0)
	hp -= much
	_say("tusker_hurt_%d" % randi_range(1, 2), 2.0)
	if hp <= 0.0:
		_die()
		return true
	pack.warn(self)
	if state in ["charge", "reel"]:
		return true
	if hp < 4.0 or sow and randf() < 0.5 or from.distance_to(global_position) > 24.0:
		_run_away()
	else:
		_angry = 2
		_begin("watch", 3.0)
	return true


func burn(from: Vector3, _fire := true) -> void:
	_body.scorch = 1.0
	cut(from, 2.2 * Foe.burn(self), true)
	if state != "dead":
		_run_away()


func blow(from: Vector3, power: float) -> void:
	shoved(from, power)


func shoved(_from: Vector3, power: float) -> void:
	if state == "charge":
		_begin("reel", 1.0 * power)


func dazzled(_from: Vector3, power: float) -> void:
	if state in ["charge", "watch"]:
		_begin("reel", 1.6 * power)


func parried() -> void:
	_begin("reel", 1.6)


func doomed() -> bool:
	return false


func _die() -> void:
	_slain = true
	_speed = 0.0
	_begin("dead")
	_body.gaze = Vector2.ZERO
	_say("tusker_die", -2.0)
	_solid.process_mode = Node.PROCESS_MODE_DISABLED
	Requests.count_deed("hunt", "boar")
	pack.lost(self)
	var spot := Spot.new(Vector3(0, 0.4, 0), 2.6, func() -> String: return "손질하기" if _time > 1.4 and not Village.locking else "")
	spot.used.connect(_dress.bind(spot))
	add_child(spot)


func _dress(spot: Spot) -> void:
	spot.queue_free()
	_player.bow.put_away()
	_player.kneel(global_position, 2.4, 0.9)
	Village.black_out("칼을 깊이 넣어 두꺼운 가죽을 벗겼다. 한참이 걸렸다.", func() -> void:
		var meat: int = mini(3 if sow else 4, Bag.ROOM - Bag.count("venison"))
		Bag.put("venison", meat)
		Gear.gain({"boarhide": 1 if sow else 2})
		_say_words("멧돼지 고기 %d개를 얻었다." % meat)
		queue_free())


func _say_words(words: String) -> void:
	if _gap().length() < 20.0:
		get_tree().call_group("notice", "tell", words)


# ---------------------------------------------------------------- 움직임
func _ahead() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))


func _off(goal: Vector3) -> float:
	var way := goal - global_position
	return angle_difference(_yaw, atan2(way.x, way.z))


func _face(goal: Vector3, most: float) -> void:
	var off := _off(goal)
	_yaw = wrapf(_yaw + clampf(off, -most, most), -PI, PI)
	_body.turn = lerpf(_body.turn, clampf(off, -1.0, 1.0), 0.08)
	if _speed < 0.3 and absf(off) > 0.3:
		_speed = 0.35


func _walk(goal: Vector3, fast: float, delta: float) -> bool:
	var way := (goal - global_position) * Vector3(1, 0, 1)
	if way.length() < 1.2:
		return true
	if _is_shut(1.6):                # 나무를 돌아서 간다
		_yaw += 2.4 * delta * _side
	else:
		_face(goal, (1.6 + fast * 0.4) * delta)
	_speed = move_toward(_speed, fast * clampf(1.3 - absf(_off(goal)) * 0.6, 0.3, 1.0), delta * 9.0)
	_advance(delta)
	return false


func _is_shut(far: float) -> bool:
	var from := global_position + Vector3(0, 0.55, 0)
	var query := PhysicsRayQueryParameters3D.create(from, from + _ahead() * (far + 0.5))
	query.exclude = [_solid.get_rid(), _player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.normal.y < 0.6 and not hit.collider is AnimatableBody3D


func _advance(delta: float) -> void:
	var to := global_position + _ahead() * _speed * delta
	if Wilds.water_at(Wilds.on(to.x, to.z)) > Wilds.height(to.x, to.z) + 0.35:      # 깊은 물에는 들어가지 않는다
		_yaw += 2.5 * delta * _side
		to = global_position
	var ground := (Wilds.height(to.x + _ahead().x * 0.5, to.z + _ahead().z * 0.5) + Wilds.height(to.x - _ahead().x * 0.5, to.z - _ahead().z * 0.5)) * 0.5
	to.y = lerpf(global_position.y, ground, 0.4)
	global_position = to
	var slope := Wilds.height(to.x + _ahead().x * 0.5, to.z + _ahead().z * 0.5) - Wilds.height(to.x - _ahead().x * 0.5, to.z - _ahead().z * 0.5)
	rotation = Vector3(-atan(slope) * 0.8, _yaw, 0)


func _say(sound: String, louder: float) -> void:
	_voice.stream = load("res://beasts/sounds/%s.ogg" % sound)
	_voice.pitch_scale = randf_range(1.35, 1.5) * (1.1 if sow else 1.0)       # 이끼엄니의 소리를 높여 작은 몸의 소리로 쓴다
	_voice.volume_db = louder - 4.0
	_voice.play()
