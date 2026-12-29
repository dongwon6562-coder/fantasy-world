class_name Gaunt
extends Node3D
## 서리귀. 얼음 동굴에 사는 눈 없는 짐승. 빛에는 아랑곳하지 않고 소리로만 쫓는다. 몸을 숙이고 천천히 걸으면 바로 곁이 아니고서는 듣지 못한다.
## 하나가 울면 근처의 것들이 모두 그 자리로 몰려온다. 귀가 밝은 만큼 큰 소리에 약해, 곁에서 고드름이 깨지면 한동안 비틀거린다.

signal slain

const TOUGH := 8.5
const GIRTH := 0.42
const WALK := 0.85
const RUN := 4.3
const HURT := {"bite": 0.17, "leap": 0.24}
const LEAP := [2.0, 4.6]         ## 이 사이의 거리에서 뛰어 덮친다
const CROUCH := 0.55             ## 뛰기 전에 몸을 움츠리는 시간. 이때 비켜선다
const FLIGHT := 0.50             ## 공중에 떠 있는 시간
const FORGET := 6.0              ## 이만큼 조용하면 놓친다
const CALM := 16.0               ## 이만큼 조용하면 제자리로 돌아간다
const SMELL := 1.5               ## 이보다 가까이 있으면 소리가 없어도 차츰 알아챈다
const LOUD := 12.0               ## 이만큼 큰 소리가 곁에서 나면 귀가 먹는다

## roam 어슬렁거림, listen 귀를 기울임, seek 소리 난 곳을 더듬음, scream 울어서 부름, chase 쫓음, crouch 뛸 채비, leap 덮침, bite 문다, recover 숨 고름, daze 비틀거림, dead 죽음
var state := "roam"
var hp := TOUGH
var body := GauntBody.new()

var _player: Node3D
var _solid := AnimatableBody3D.new()
var _shape := CollisionShape3D.new()
var _voice := AudioStreamPlayer3D.new()
var _feet := AudioStreamPlayer3D.new()
var _post := Vector3.ZERO
var _yaw := 0.0
var _time := 0.0
var _until := 0.0
var _mark := Vector3.ZERO        # 마지막으로 소리가 난 곳
var _silence := 99.0
var _unwary := 0.0                             # 어디 있는지 모르던 때에서 지난 시간
var _sniff := 0.0
var _goal := Vector3.INF
var _look := 0.0
var _around := 0.0
var _slip := Vector3.ZERO
var _from := Vector3.ZERO
var _struck := false
var _side := 1.0
var _strain := 0.0
var _next := Vector3.ZERO        # 지금 향하는 길목


func _init(at: Vector3, yaw: float) -> void:
	_post = at
	_yaw = yaw


func _ready() -> void:
	for group: String in ["beasts", "windblown", "listeners", "gaunts"]:
		add_to_group(group)
	add_child(body)
	body.set_process(false)
	body.stepped.connect(_on_step)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.30
	capsule.height = 1.5
	_shape.shape = capsule
	_shape.rotation.x = PI / 2
	_shape.position = Vector3(0, 0.75, 0.1)
	_solid.sync_to_physics = false
	_solid.add_child(_shape)
	add_child(_solid)
	for voice: AudioStreamPlayer3D in [_voice, _feet]:
		voice.position = Vector3(0, 1.0, 0.6)
		voice.unit_size = 6.0 if voice == _voice else 2.4
		voice.max_distance = 60.0 if voice == _voice else 24.0
		voice.attenuation_filter_cutoff_hz = 20500.0
		add_child(voice)
	global_position = _post
	rotation.y = _yaw
	_time = randf() * 4.0
	_until = randf_range(1.0, 5.0)


func is_hunting() -> bool:
	return state in ["seek", "scream", "chase", "crouch", "leap", "bite", "recover", "daze"]


func is_out() -> bool:
	return state == "dead"


func chest() -> Vector3:
	return global_position + Vector3(0, 0.95, 0) + _ahead() * 0.25


func girth() -> float:
	return 0.62


func might() -> float:
	return 1.8


## 얼마나 곧 맞을 참인가 0~1
func threat() -> float:
	match state:
		"crouch": return 0.25 * _time / CROUCH if _gap().length() < 5.5 else 0.0
		"leap": return clampf(1.0 - (_gap().length() - 0.8) / 3.0, 0.3, 1.0) if not _struck else 0.0
		"bite": return smoothstep(0.1, 0.42, _time) if _time < 0.45 and _gap().length() < 2.4 else 0.0
	return 0.0


func is_open() -> bool:
	return state == "daze"


func doomed() -> bool:
	return is_open() and hp > 0.0 and hp <= TOUGH * 0.45


func pinned(time: float) -> void:
	_until = maxf(_until, _time + time)


func slain_by(from: Vector3) -> void:
	if state != "dead":
		_take(hp + 1.0, from, 0.0)


func wind_at() -> Vector3:
	return chest() if state != "dead" else Vector3.INF


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_silence += delta
	_unwary = 0.0 if state in ["roam", "listen", "seek"] else _unwary + delta
	_strain = maxf(_strain - delta * 0.6, 0.0)
	body.struck = move_toward(body.struck, 0.0, delta * 5.0)
	body.scorch = move_toward(body.scorch, 0.0, delta * 0.25)
	if state != "dead":
		_hear_player(delta)
	match state:
		"roam": _roam(delta)
		"listen": _listen(delta)
		"seek": _seek(delta)
		"scream": _scream(delta)
		"chase": _chase(delta)
		"crouch": _crouch(delta)
		"leap": _leap(delta)
		"bite": _bite(delta)
		"recover": _recover(delta)
		"daze": _daze(delta)
		"dead": body.limp = move_toward(body.limp, 1.0, delta * 2.4)
	_ease(delta)
	_slip = _slip.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * delta))
	global_position += _slip * delta
	if state != "leap":
		_keep_clear(delta)
	rotation.y = _yaw
	var near := _player_gap().length() < 30.0
	if visible and (near or Engine.get_process_frames() % 3 == 0) and (state != "dead" or _time < 2.0 or body.struck > 0.0):
		body._process(delta if near else delta * 3.0)


func _begin(next: String) -> void:
	state = next
	_time = 0.0


func _player_gap() -> Vector3:
	return _player.global_position - global_position


## 지금 노리는 자리까지. 소리를 듣고 있는 동안에는 플레이어, 아니면 마지막으로 들은 자리다
func _gap() -> Vector3:
	return _flat((_player.global_position if _silence < 0.8 else _mark) - global_position)


func _ahead() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))


# ---------------------------------------------------------------- 듣기

## 플레이어의 발소리와 냄새
func _hear_player(delta: float) -> void:
	if _player.wounds.fallen or not IceCave.holds(_player.global_position):
		return
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	if speed > 0.5:
		var loud := lerpf(2.6, 7.5, smoothstep(0.9, 1.7, speed)) if speed < 1.9 else lerpf(7.5, 15.0, smoothstep(1.9, 3.2, speed))
		if _player.low:
			loud = 1.35
		hear(_player.global_position, loud * (1.0 - 0.6 * Gear.worth("shoes", "hush", 0.0)) * (0.8 if Skill.on_path("hunter", 1) else 1.0))
	if _player.blade.is_striking():
		hear(_player.global_position, 7.0)
	var close := _player_gap().length()
	_sniff = clampf(_sniff + (delta / 1.6 if close < SMELL + 0.5 * float(is_hunting()) else -delta * 0.5), 0.0, 1.0)
	if _sniff >= 1.0:
		hear(_player.global_position, 6.0)


## 소리가 났다. loud는 들리는 거리(m)
func hear(at: Vector3, loud: float) -> void:
	if state == "dead" or not IceCave.holds(at):
		return
	var away := at.distance_to(global_position)
	if loud >= LOUD and away < 3.6 and state != "daze":
		_reel(at, 2.6)
		_tell("deaf", "귀를 접고 비틀거린다. 큰 소리에 약하다.")
		return
	if away > loud:
		return
	_silence = 0.0
	_mark = at
	if state == "roam":
		_begin("listen")
		_click()
		_tell("ears", "귀가 이쪽으로 돌아선다. 눈은 없다. 소리를 듣고 있다.")
	elif state == "seek":
		_goal = at


## 울음을 듣고 몰려온다
func called(at: Vector3) -> void:
	if state in ["roam", "listen", "seek"]:
		_mark = at
		_silence = 0.0
		_begin("chase")


func notice() -> void:
	hear(_player.global_position, 99.0)


func _click() -> void:
	if not _voice.playing:
		_say("gaunt_click_%d" % randi_range(1, 3), -2.0)


# ---------------------------------------------------------------- 움직임

## 제자리 둘레를 서성이며 이따금 멈춰 귀를 세운다
func _roam(delta: float) -> void:
	if _goal.is_finite():
		if _go(_goal, WALK, delta) or _time > 9.0:
			_goal = Vector3.INF
			_time = 0.0
			_until = randf_range(2.5, 7.0)
		return
	_slow(delta)
	body.listen = move_toward(body.listen, 0.6, delta)
	if _time > _until:
		_time = 0.0
		if randf() < 0.45:
			_click()
		var turn := randf() * TAU
		_goal = _post + Vector3(sin(turn), 0, cos(turn)) * randf_range(0.6, 2.6)


## 멈춰 서서 소리 난 쪽으로 귀를 돌린다. 또 들리면 운다
func _listen(delta: float) -> void:
	_slow(delta)
	_turn_to(_mark, 1.6 * delta)
	body.listen = move_toward(body.listen, 1.0, delta * 3.0)
	if _time > 0.9 and _silence < 0.25:
		_begin("scream")
		_say("gaunt_scream", 5.0)
	elif _time > 1.8:
		_goal = _mark
		_begin("seek")


## 소리 난 자리를 더듬어 간다
func _seek(delta: float) -> void:
	if _silence < 0.2 and _time > 0.8:
		if _gap().length() < 7.0:
			_begin("scream")
			_say("gaunt_scream", 5.0)
		return
	if _go(_mark, WALK * 1.5, delta) or _time > 8.0:
		if _silence > CALM:
			_goal = _post
			_begin("roam")
			return
		_slow(delta)
		body.listen = move_toward(body.listen, 1.0, delta * 2.0)
		if _time > 5.0:
			_goal = _post
			_begin("roam")


func _scream(delta: float) -> void:
	_slow(delta)
	_turn_to(_mark, 2.4 * delta)
	body.scream = move_toward(body.scream, 1.0 if _time < 1.0 else 0.0, delta * 6.0)
	if _time > 0.25 and _time - delta <= 0.25:
		_player.quake(0.012 * clampf(1.6 - _player_gap().length() / 8.0, 0.0, 1.0))
		for other: Gaunt in get_tree().get_nodes_in_group("gaunts"):
			if other != self and other.global_position.distance_to(global_position) < 17.0:
				other.called(_mark)
		_tell("call", "찢어지는 울음이 굴을 타고 번진다. 다른 것들이 듣는다.")
	if _time > 1.35:
		_begin("chase")


func _chase(delta: float) -> void:
	body.listen = move_toward(body.listen, 0.0, delta * 3.0)
	if _player.wounds.fallen or _silence > FORGET:
		_goal = _mark
		_begin("listen")
		return
	var way := _gap()
	var away := way.length()
	var off := absf(angle_difference(_yaw, atan2(way.x, way.z)))
	var flat := absf(_player.global_position.y - global_position.y) < 1.3
	if away < 1.55 and flat:
		if off < 0.6:
			if _silence < 1.6 or away < 1.0:
				_begin("bite")
				_struck = false
			elif _time > 1.0:       # 들은 자리에 왔는데 아무것도 없다
				_begin("listen")
		else:
			_slow(delta)
			_turn_to(global_position + way, 5.0 * delta)
		return
	if away > LEAP[0] and away < LEAP[1] and off < 0.3 and flat and _time > 0.4 and _others_leaping() < 1 and randf() < delta * 2.2 and _is_open_way(global_position + way):
		_begin("crouch")
		return
	_go(global_position + way + Vector3(0, _mark.y - global_position.y, 0) if _silence > 0.8 else _player.global_position, RUN * (0.75 if away < 3.0 else 1.0), delta)


func _others_leaping() -> int:
	return get_tree().get_nodes_in_group("gaunts").filter(func(one: Gaunt) -> bool: return one != self and one.state in ["crouch", "leap", "bite"]).size()


## 몸을 움츠리고 겨눈다
func _crouch(delta: float) -> void:
	_slow(delta)
	body.stalk = move_toward(body.stalk, 1.0, delta * 4.0)
	if _time < CROUCH * 0.8:
		_turn_to(global_position + _gap(), 4.0 * delta)
	if _time > CROUCH:
		_say("gaunt_leap", 3.0)
		_from = global_position
		var far := clampf(_gap().length() + 0.3, 1.5, 5.0)
		_goal = global_position + _ahead() * far
		_struck = false
		_begin("leap")


func _leap(delta: float) -> void:
	var t := clampf(_time / FLIGHT, 0.0, 1.0)
	body.stalk = move_toward(body.stalk, 0.0, delta * 8.0)
	body.leap = t
	var at := _from.lerp(_goal, t)
	if _is_wall(global_position, _ahead(), 0.55):
		_goal = global_position
		at = global_position
	at.y = lerpf(_ground(at, _from.y), _from.y, 0.35) + sin(PI * t) * 0.85
	global_position = at
	if not _struck and _time > 0.16:
		_try_hit("leap", 1.15)
	if _time > FLIGHT:
		body.leap = 0.0
		_slip = _ahead() * 2.0
		_until = randf_range(0.7, 1.3) if not _struck else 0.5
		_begin("recover")


func _bite(delta: float) -> void:
	_slow(delta)
	if _time < 0.35:
		_turn_to(global_position + _gap(), 3.0 * delta)
	body.growl = move_toward(body.growl, 1.0 if _time < 0.42 else 0.0, delta * 7.0)
	if _time > 0.32 and _time < 0.5:
		_slip = _ahead() * 3.2
	if _time > 0.40 and not _struck and _time < 0.55:
		_try_hit("bite", 1.25)
	if _time > 0.75:
		_until = randf_range(0.6, 1.2)
		_begin("recover")


func _try_hit(how: String, reach: float) -> void:
	var mouth := global_position + _ahead() * 0.75 + Vector3(0, 0.9, 0)
	var target := _player.global_position + Vector3(0, 0.9, 0)
	if mouth.distance_to(target) < reach and not _player.wounds.fallen:
		_struck = true
		_say("gaunt_leap", 0.0)
		_player.wounds.hurt(HURT[how] * randf_range(0.9, 1.1), chest(), "gaunt", self)
		return
	var friend := Company.fighting()
	if friend != null and mouth.distance_to(friend.at() + Vector3(0, 0.9, 0)) < reach:
		_struck = true
		friend.struck_by_beast(self, HURT[how])


## 물고 난 다음 옆으로 빠지며 다시 귀를 기울인다. 이때가 빈틈이다
func _recover(delta: float) -> void:
	_slow(delta)
	body.listen = move_toward(body.listen, 0.7, delta * 3.0)
	var way := _gap()
	_turn_to(global_position + way, 2.6 * delta)
	if way.length() < 2.4:
		_slip = _slip.lerp(-way.normalized() * 1.3 + way.normalized().cross(Vector3.UP) * _side * 0.9, 1.0 - exp(-6.0 * delta))
	if _time > _until:
		_side = -_side if randf() < 0.5 else _side
		_begin("chase" if _silence < FORGET else "listen")


func _daze(delta: float) -> void:
	_slow(delta)
	body.gaze = Vector2(sin(_time * 7.0) * 0.8, -0.4) * (1.0 - _time / maxf(_until, 0.1))
	body.growl = 0.5
	if _time > _until:
		body.gaze = Vector2.ZERO
		_begin("chase" if _silence < FORGET else "listen")


func _ease(delta: float) -> void:
	if state != "scream":
		body.scream = move_toward(body.scream, 0.0, delta * 4.0)
	if state not in ["listen", "seek", "roam", "recover"]:
		body.listen = move_toward(body.listen, 0.0, delta * 3.0)
	if state != "crouch":
		body.stalk = move_toward(body.stalk, 0.0, delta * 4.0)
	if state not in ["bite", "daze"]:
		body.growl = move_toward(body.growl, 0.35 if is_hunting() else 0.0, delta * 3.0)
	var goal := Vector2.ZERO
	if _silence < 4.0 and state != "dead":
		var way := _mark - global_position
		goal = Vector2.ONE * clampf(angle_difference(_yaw, atan2(way.x, way.z)), -1.2, 1.2)
	body.ears = body.ears.lerp(goal, 1.0 - exp(-6.0 * delta))


func _slow(delta: float) -> void:
	body.speed = move_toward(body.speed, 0.0, delta * 10.0)
	body.turn = move_toward(body.turn, 0.0, delta * 6.0)
	_step(_ahead() * body.speed * delta, delta)


## 그곳으로 간다. 막혀 있으면 굴의 가운데 길을 따라간다. 닿았으면 참
func _go(goal: Vector3, speed: float, delta: float) -> bool:
	var way := _flat(goal - global_position)
	if way.length() < 0.5:
		return true
	_look -= delta
	if _look <= 0.0:
		_look = 0.2
		var next := goal if _is_open_way(goal) else IceCave.here.along(global_position, goal)
		_next = next
	way = _flat(_next - global_position)
	var ahead := way.normalized()
	if _is_wall(global_position, ahead, 1.1):
		if _around == 0.0:
			_around = 1.0 if randf() < 0.5 else -1.0
		for turn: float in [0.6, 1.1, 1.6]:
			if not _is_wall(global_position, ahead.rotated(Vector3.UP, turn * _around), 1.1):
				ahead = ahead.rotated(Vector3.UP, turn * _around)
				break
			if not _is_wall(global_position, ahead.rotated(Vector3.UP, -turn * _around), 1.1):
				_around = -_around
				ahead = ahead.rotated(Vector3.UP, turn * _around)
				break
	else:
		_around = 0.0
	var off := _turn_to(global_position + ahead, (6.5 if speed > 2.0 else 2.6) * delta)
	body.speed = move_toward(body.speed, speed * clampf(1.35 - absf(off), 0.15, 1.0), delta * 9.0)
	_step(_ahead() * body.speed * delta, delta)
	return false


func _step(by: Vector3, delta: float) -> void:
	var at := global_position + by
	at.y = lerpf(at.y, _ground(at, global_position.y), 1.0 - exp(-14.0 * delta))
	global_position = at


func _turn_to(goal: Vector3, most: float) -> float:
	var way := goal - global_position
	var off := angle_difference(_yaw, atan2(way.x, way.z))
	_yaw = wrapf(_yaw + clampf(off, -most, most), -PI, PI)
	body.turn = lerpf(body.turn, clampf(off * 2.0, -2.0, 2.0), 0.15)
	return off


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [_player.get_rid(), _solid.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)


func _ground(at: Vector3, near: float) -> float:
	var hit := _ray(Vector3(at.x, near + 1.1, at.z), Vector3(at.x, near - 3.0, at.z))
	return hit.position.y if hit else near


func _is_wall(from: Vector3, way: Vector3, far: float) -> bool:
	var hit := _ray(from + Vector3(0, 0.75, 0), from + Vector3(0, 0.75, 0) + way * (far + 0.3))
	return not hit.is_empty() and hit.normal.y < 0.6


func _is_open_way(goal: Vector3) -> bool:
	return _ray(global_position + Vector3(0, 0.9, 0), goal + Vector3(0, 0.9, 0)).is_empty()


## 벽과 서로의 몸, 플레이어를 뚫지 않는다
func _keep_clear(delta: float) -> void:
	if _player_gap().length() > 40.0:
		return
	var push := Vector3.ZERO
	for one: Gaunt in get_tree().get_nodes_in_group("gaunts"):
		var way := _flat(global_position - one.global_position)
		if one != self and one.state != "dead" and way.length() < 1.15:
			push += (way.normalized() if way.length() > 0.01 else Vector3.RIGHT) * (1.15 - way.length()) * 5.0 * delta
	var out := -_flat(_player_gap())
	if state != "dead" and out.length() < 0.95 and absf(_player_gap().y) < 1.5:
		push += out.normalized() * (0.95 - out.length()) * 9.0 * delta
	var ball := SphereShape3D.new()
	ball.radius = GIRTH
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = global_position + Vector3(0, 0.85, 0)
	query.exclude = [_player.get_rid(), _solid.get_rid()]
	var hit := get_world_3d().direct_space_state.get_rest_info(query)
	if hit and absf(hit.normal.y) < 0.75:
		var from := _flat(global_position - hit.point)
		if from.length() > 0.01 and from.length() < GIRTH:
			push += from.normalized() * (GIRTH - from.length())
	global_position += push.limit_length(0.25)


# ---------------------------------------------------------------- 맞았을 때

func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state == "dead":
		return true
	if _unwary < 0.5 and state != "daze":       # 모르고 있다가 맞으면 훨씬 깊다
		power *= 2.4
		_tell("hush", "소리 없이 다가간 만큼 깊이 들어갔다.")
	elif state == "daze":
		power *= 1.4
	_take(power, from, power * (1.7 if heavy else 1.0))
	return true


func burn(from: Vector3, _fire := true) -> void:
	if state == "dead":
		return
	body.scorch = 1.0
	_take(2.6 * Magic.power("fire"), from, 3.0)      # 얼음에 사는 것이라 불을 못 견딘다


func smoulder() -> void:
	body.scorch = maxf(body.scorch, 0.6)


func parried() -> void:
	_reel(_player.global_position, 1.7)


func shoved(from: Vector3, power: float) -> void:
	_reel(from, 1.1 * power)
	_slip = _flat(global_position - from).normalized() * 3.6


## 눈이 없으니 빛은 소용없다
func dazzled(_from_: Vector3, _power: float) -> void:
	_tell("light", "빛이 터져도 고개조차 돌리지 않는다. 눈이 없다.")


func blow(from: Vector3, power: float) -> void:
	if state == "dead":
		return
	_reel(from, 0.9 * power)
	_slip = _flat(global_position - from).normalized() * 5.0 * power


func _take(amount: float, from: Vector3, shock: float) -> void:
	hp -= amount
	body.struck = 1.0
	if hp <= 0.0:
		_die(from)
		return
	_silence = 0.0
	_mark = from
	_strain += shock
	_say("gaunt_hurt_%d" % randi_range(1, 2), 3.0)
	if state in ["roam", "listen", "seek"] or _strain > 1.6 and state != "leap":
		_reel(from, 0.6)
		_strain = 0.0


func _reel(from: Vector3, time: float) -> void:
	if state == "dead":
		return
	body.leap = 0.0
	global_position.y = _ground(global_position, global_position.y)
	_until = time
	_begin("daze")
	_slip = _flat(global_position - from).normalized() * 2.0


func _die(from: Vector3) -> void:
	_begin("dead")
	body.leap = 0.0
	body.speed = 0.0
	_say("gaunt_die", 4.0)
	_slip = _flat(global_position - from).normalized() * 2.4
	global_position.y = _ground(global_position, global_position.y)
	_shape.set_deferred("disabled", true)
	Requests.count_deed("hunt", "gaunt")
	slain.emit()
	var spot := Spot.new(Vector3(0, 0.4, 0), 2.3, func() -> String: return "발톱 뽑기" if _time > 1.2 else "")
	spot.used.connect(func() -> void:
		spot.queue_free()
		Gear.gain({"claw": randi_range(1, 2)}, "얼음처럼 차갑다. "))
	add_child(spot)


func _tell(key: String, words: String) -> void:
	get_tree().call_group("cave_life", "hint", key, words)


func _say(sound: String, louder: float) -> void:
	_voice.stream = load("res://beasts/sounds/%s.ogg" % sound)
	_voice.pitch_scale = randf_range(0.92, 1.08)
	_voice.volume_db = louder
	_voice.play()


func _on_step(_at_: Vector3) -> void:
	if _player_gap().length() > 24.0:
		return
	_feet.stream = load("res://beasts/sounds/gaunt_step_%d.ogg" % randi_range(1, 3))
	_feet.pitch_scale = randf_range(0.9, 1.1)
	_feet.volume_db = -2.0 if body.speed > 2.0 else -9.0
	_feet.play()


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
