class_name Lancer
extends Node3D
## 말 탄 빈 기사. 멀리 돌아 거리를 벌린 다음 창을 눕히고 곧게 달려든다. 달리는 동안에는 거의 돌지 못하니 옆으로 비키며 지나가는 말을 친다.
## 창끝을 때맞춰 쳐 내거나 말이 바위에 막히면 비틀거린다. 말이 흙으로 돌아가면 기사는 걸어서 싸운다.

const WIND := 0.95               ## 창을 눕히고 앞발을 구르는 동안
const GALLOP := 10.5
const CANTER := 5.2
const LANE := [13.0, 34.0]       ## 달려들기 좋은 거리
const HURT := 0.46
const REACH := 3.9               ## 창끝이 닿는 거리
const HP := 40.0
const KIN := 14.0
const PAST := 15.0               ## 지나쳐서 이만큼 더 달린다
const FELL := "res://beasts/sounds/husk_%s.ogg"

## hush 무기를 내림, ride 돌아다니며 거리를 벌림, wind 겨눔, charge 돌진, slow 돌진 끝, reel 비틀거림, dead
var state := "ride"
var band: Node
var side := "black"
var ally := false
var hp := HP

var _body := WarhorseBody.new()
var _player: Node3D
var _solid := AnimatableBody3D.new()
var _voice := AudioStreamPlayer3D.new()
var _hoof := AudioStreamPlayer3D.new()
var _time := 0.0
var _until := 1.0
var _yaw := 0.0
var _speed := 0.0
var _aim := Vector3.FORWARD
var _struck: Array = []
var _side := 1.0
var _prey: Node3D
var _weigh := 0.0
var _bend := 0.0                 # 막힌 데를 비켜 도는 쪽


func _init(of := "black") -> void:
	side = of
	name = "Lancer"


func place(at: Vector3, yaw: float) -> void:
	global_position = at
	_yaw = yaw
	rotation.y = yaw


func _ready() -> void:
	for group: String in ["beasts", "windblown"]:
		add_to_group(group)
	_body.side = side
	add_child(_body)
	var shape := CollisionShape3D.new()
	var tube := CapsuleShape3D.new()
	tube.radius = 0.42
	tube.height = 2.3
	shape.shape = tube
	shape.rotation.x = PI / 2
	shape.position.y = 1.05
	_solid.sync_to_physics = false
	_solid.add_child(shape)
	add_child(_solid)
	for one: AudioStreamPlayer3D in [_voice, _hoof]:
		one.position.y = 1.2
		one.unit_size = 8.0
		one.max_distance = 80.0
		one.bus = "Outside"
		add_child(one)
	_body.stepped.connect(_on_step)
	_side = 1.0 if randf() < 0.5 else -1.0


func title() -> String:
	return "lancer"


func is_hunting() -> bool:
	return state not in ["dead", "hush", "rest"] and _prey == null and not ally


func is_out() -> bool:
	return state in ["dead", "rest"]


func made_of() -> String:
	return "iron"


func is_hollow() -> bool:
	return true


func might() -> float:
	return 3.2


func girth() -> float:
	return 0.95


func chest() -> Vector3:
	return global_position + Vector3(0, 1.35, 0)


func wind_at() -> Vector3:
	return chest() if state != "dead" else Vector3.INF


func threat() -> float:
	return clampf(1.0 - (_gap().length() - REACH) / 7.0, 0.0, 1.0) if state == "charge" and _prey == null and not _struck.has(_player) else 0.0


func is_open() -> bool:
	return state in ["reel", "slow"]


func doomed() -> bool:
	return false


func smoulder() -> void:
	pass


# 병사들이 노릴 수 있게 하는 것(risen.gd와 같은 이름)
func at() -> Vector3:
	return global_position


func eyes() -> Vector3:
	return global_position + Vector3(0, 1.6, 0)


func can_be_hit() -> bool:
	return is_inside_tree() and state not in ["dead", "hush", "rest"]


func lure() -> float:
	return -2.0


func struck_by_beast(by: Node3D, much: float) -> void:
	_lose(much * KIN * 0.6, by.chest())


func pierced(from: Vector3, much: float) -> void:
	_lose(much * KIN * 0.6, from)


func _gap() -> Vector3:
	return ((_player.global_position if _prey == null else _prey.at()) - global_position) * Vector3(1, 0, 1)


func _begin(next: String, until := 0.0) -> void:
	state = next
	_time = 0.0
	_until = until


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_choose(delta)
	match state:
		"ride": _ride(delta)
		"wind": _wind(delta)
		"charge": _charge(delta)
		"slow":
			_speed = move_toward(_speed, CANTER, delta * 5.0)
			_steer(global_position + _ahead() * 9.0, 0.6 * delta)
			_advance(delta)
			if _time > _until:
				_side = 1.0 if randf() < 0.5 else -1.0
				_begin("ride")
		"reel":
			_speed = move_toward(_speed, 0.0, delta * 9.0)
			_advance(delta)
			_body.gaze = Vector2(sin(_time * 7.0) * 0.35, 0.25)
			if _time > _until:
				_body.gaze = Vector2.ZERO
				_begin("ride")
		"hush", "rest":
			_speed = move_toward(_speed, 0.0, delta * 6.0)
			_advance(delta)
		"dead":
			_speed = 0.0
			_body.fallen = move_toward(_body.fallen, 1.0, delta * 1.5)
			_body.sunk = move_toward(_body.sunk, 1.0, delta * 0.45) if _time > 0.7 else 0.0
			if _time > 4.0:
				queue_free()
	_body.speed = _speed
	_body.couch = move_toward(_body.couch, float(state in ["wind", "charge"]), delta * 2.4)
	_body.aim = clampf((1.5 + global_position.y + 0.6 - _target_high()) / maxf(_gap().length(), 3.0), -0.1, 0.35)


## 창을 세우고 멈춘다. 맹세의 깃발이 지나갈 때
func hush(_centre: Vector3) -> void:
	if state != "dead":
		_prey = null
		_begin("hush")


func bow() -> void:
	pass


## 말과 함께 조용히 흙으로 돌아간다
func rest(wait: float) -> void:
	if state == "dead":
		return
	state = "rest"
	_solid.process_mode = Node.PROCESS_MODE_DISABLED
	var tween := create_tween()
	tween.tween_interval(wait)
	tween.tween_property(_body, "sunk", 1.0, 3.2)
	tween.tween_callback(queue_free)


func _target_high() -> float:
	return (_player.global_position.y if _prey == null else _prey.at().y) + 1.2


func _choose(delta: float) -> void:
	if _prey != null and (not is_instance_valid(_prey) or not _prey.can_be_hit()):
		_prey = null
		_weigh = 0.0
	_weigh -= delta
	if _weigh > 0.0 or state != "ride":
		return
	_weigh = 2.0
	var foes: Array = band.foes_of(self).filter(func(one: Node3D) -> bool: return one.can_be_hit())
	if not ally and not _player.wounds.fallen and _player.global_position.distance_to(global_position) < 45.0 and (foes.is_empty() or randf() < 0.6):
		_prey = null
	else:
		_prey = foes.pick_random() if not foes.is_empty() else null


func _has_foe() -> bool:
	return _prey != null or not ally and not _player.wounds.fallen


## 상대를 옆에 두고 크게 돌다가, 거리가 맞고 앞이 트이면 돌아서 겨눈다
func _ride(delta: float) -> void:
	var gap := _gap()
	var far := gap.length()
	if not _has_foe():
		_speed = move_toward(_speed, 0.0, delta * 4.0)
		_advance(delta)
		return
	var ready := _time > 1.2 and far > LANE[0] and far < LANE[1] and Wilds.holds(global_position)
	if ready:
		_steer(global_position + gap, 1.9 * delta)
		_speed = move_toward(_speed, 2.4, delta * 6.0)
		if absf(_off(gap)) < 0.16:
			_aim = gap.normalized()
			_struck = []
			_say("wake", 2.0, 0.8)
			_begin("wind")
	else:
		var out := -gap.normalized() if far < LANE[0] else gap.normalized() if far > LANE[1] else gap.normalized().cross(Vector3.UP) * _side
		out = (out + gap.normalized().cross(Vector3.UP) * _side * 0.8).normalized()
		_steer(global_position + out * 8.0, 1.7 * delta)
		_speed = move_toward(_speed, CANTER, delta * 5.0)
	_advance(delta)


func _wind(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 7.0)
	_steer(global_position + _gap(), 2.2 * delta)
	_advance(delta)
	if _time > WIND:
		_aim = _gap().normalized()
		_begin("charge", 4.2)
		_say("creak_1", 4.0, 0.7)


func _charge(delta: float) -> void:
	_speed = move_toward(_speed, GALLOP, delta * 11.0)
	var gap := _gap()
	if gap.length() > 7.0 and _aim.dot(gap.normalized()) > 0.6:      # 가까워지면 더는 돌지 못한다
		_aim = _aim.slerp(gap.normalized(), clampf(delta * 1.1, 0.0, 1.0)).normalized()
	_steer(global_position + _aim * 6.0, 3.0 * delta)
	if _is_shut(2.2):
		_stumble(2.6)
		get_tree().call_group("notice", "tell", "말이 바위에 부딪혀 비틀거린다.")
		return
	_advance(delta)
	_pierce()
	if _time > _until or gap.dot(_aim) < -PAST or not _struck.is_empty() and gap.dot(_aim) < -6.0:
		_begin("slow", randf_range(0.8, 1.6))


## 창끝이 지나는 길에 선 사람을 꿰뚫는다
func _pierce() -> void:
	if _prey == null and not ally and not _struck.has(_player) and _is_in_way(_player.global_position):
		_struck.append(_player)
		_player.wounds.hurt(HURT, global_position + Vector3(0, 1.4, 0), "lancer", self)
		if state == "charge":
			_player.jolt(Vector3(0.1, 0, 0.1), _ahead())
	for one: Node3D in band.foes_of(self):
		if one.can_be_hit() and not _struck.has(one) and _is_in_way(one.at()):
			_struck.append(one)
			one.struck_by_beast(self, HURT * 1.6)


func _is_in_way(spot: Vector3) -> bool:
	var way := (spot - global_position) * Vector3(1, 0, 1)
	var on := way.dot(_ahead())
	return on > 0.2 and on < REACH and absf(way.dot(_ahead().cross(Vector3.UP))) < 0.85 and absf(spot.y - global_position.y) < 2.0


# ---------------------------------------------------------------- 맞기
func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state == "dead":
		return true
	if ally:
		return false
	_lose(power * (1.5 if is_open() else 1.0), from)
	if heavy and state in ["ride", "wind", "slow"]:
		_stumble(1.2)
	return heavy or is_open()


func burn(from: Vector3, _fire := true) -> void:
	if not ally:
		_lose(1.4 * Foe.burn(self), from)


func blow(_from: Vector3, power: float) -> void:
	shoved(_from, power)


func shoved(_from: Vector3, power: float) -> void:
	if state in ["wind", "charge"]:
		_stumble(0.9 * power)


func dazzled(_from: Vector3, power: float) -> void:
	if state != "dead":
		_stumble(1.7 * power)


func parried() -> void:
	_stumble(2.4)


func _stumble(time: float) -> void:
	if state == "dead":
		return
	_say("hit_1", 4.0, 0.7)
	_begin("reel", time)


func _lose(much: float, _from: Vector3) -> void:
	if state == "dead":
		return
	_body.hurt = 1.0
	hp -= Foe.bear(self, much, HP)
	_say("hit_%d" % randi_range(1, 2), 2.0, 0.85)
	if hp <= 0.0:
		_fall()


## 병사들이 고삐와 다리를 붙들었다
func dragged() -> void:
	if state not in ["dead", "hush", "rest"]:
		_fall()


## 말이 흙으로 무너지고, 기사가 그 자리에서 걸어 나온다
func _fall() -> void:
	_begin("dead")
	_body.gaze = Vector2.ZERO
	_solid.process_mode = Node.PROCESS_MODE_DISABLED
	_say("die", 5.0, 0.8)
	if not ally:
		get_tree().call_group("notice", "tell", "말이 흙으로 무너졌다. 기사가 그 속에서 일어선다.")
	band.unhorsed(self)


# ---------------------------------------------------------------- 움직임
func _ahead() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))


func _off(way: Vector3) -> float:
	return angle_difference(_yaw, atan2(way.x, way.z))


func _steer(goal: Vector3, most: float) -> void:
	if state in ["ride", "slow"]:
		if _is_shut(3.5):
			_bend = _side if _bend == 0.0 else _bend
			_yaw = wrapf(_yaw + 2.4 * _bend * most, -PI, PI)
			_body.turn = _bend
			return
		_bend = 0.0
	var off := _off(goal - global_position)
	_yaw = wrapf(_yaw + clampf(off, -most, most), -PI, PI)
	_body.turn = lerpf(_body.turn, clampf(off, -1.0, 1.0), 0.08)


func _is_shut(far: float) -> bool:
	var from := global_position + Vector3(0, 0.9, 0)
	var query := PhysicsRayQueryParameters3D.create(from, from + _ahead() * (far + 1.0))
	query.exclude = [_solid.get_rid(), _player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.normal.y < 0.6 and not hit.collider is AnimatableBody3D


func _advance(delta: float) -> void:
	var to := global_position + _ahead() * _speed * delta
	if Wilds.water_at(Wilds.on(to.x, to.z)) > Wilds.height(to.x, to.z) + 0.35:
		_yaw += 2.5 * delta * _side
		to = global_position
	var front := Wilds.height(to.x + _ahead().x * 0.9, to.z + _ahead().z * 0.9)
	var back := Wilds.height(to.x - _ahead().x * 0.9, to.z - _ahead().z * 0.9)
	to.y = lerpf(global_position.y, (front + back) * 0.5, 0.4)
	global_position = to
	rotation = Vector3(-atan((front - back) / 1.8) * 0.8, _yaw, 0)


func _on_step(_spot: Vector3) -> void:
	if _player == null or global_position.distance_to(_player.global_position) > 60.0:
		return
	_hoof.stream = load("res://beasts/sounds/hoof_earth_%d.ogg" % randi_range(1, 4))
	_hoof.pitch_scale = randf_range(0.72, 0.84)
	_hoof.volume_db = -2.0 + _speed * 0.6
	_hoof.play()
	if state == "charge":
		_player.quake(0.006 * clampf(1.6 - _gap().length() / 14.0, 0.0, 1.0))


func _say(sound: String, louder: float, pitch: float) -> void:
	_voice.stream = load(FELL % sound)
	_voice.pitch_scale = pitch * randf_range(0.95, 1.05)
	_voice.volume_db = louder
	_voice.play()
