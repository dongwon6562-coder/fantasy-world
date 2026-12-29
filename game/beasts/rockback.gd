class_name Rockback
extends Node3D
## 유적의 홀에 사는 바위등. 눈이 없어 빛에는 아랑곳하지 않고 소리로만 쫓는다. 소리가 난 곳으로 곧장 들이받으며,
## 기둥이나 벽을 박으면 한동안 비틀거린다. 등은 불이 통하지 않는다. 달려들거나 비틀거릴 때 바람으로 뒤집으면 배가 드러난다.

const FLOOR := -10.4
const HOME := Vector3(-35.0, FLOOR, -113.8)
const HOME_YAW := -0.9
const ROOM := Rect2(-44.0, -119.0, 14.5, 10.5)          ## 홀: x, z, 폭, 길이
## 돌아가야 하는 것: 기둥 여섯, 화로 셋, 무너진 천장 더미. x, z, 반지름
const BLOCKS := [
	[-40.4, -116.2, 0.60], [-36.75, -116.2, 0.60], [-33.1, -116.2, 0.60], [-40.4, -111.3, 0.60], [-36.75, -111.3, 0.60], [-33.1, -111.3, 0.60],
	[-35.0, -118.0, 0.42], [-31.0, -115.95, 0.42], [-31.0, -111.65, 0.42], [-37.5, -112.5, 0.55],
]
const GIRTH := 0.72              ## 몸의 반지름
const NOSE := 1.30               ## 가운데에서 이마까지

const WALK := 1.05               ## 빠르기(m/s)
const RAM := 6.4
const HURT := 0.34               ## 들이받혔을 때 다치는 만큼
const AIM_TIME := 0.95
const STUN_TIME := 2.7
const TIP_TIME := 5.0
const TOUGH := 3.0               ## 배에 이만큼 불을 맞으면 돌로 돌아간다
const QUIET := 13.0              ## 이만큼 조용하면 다시 웅크린다
const RETURN := 4                ## 돌이 된 지 이만큼 지나면 다시 숨을 쉰다(일)

## sleep 돌무더기, rouse 깨어남, listen 귀를 기울임, seek 소리 난 곳으로 감, aim 겨눔, ram 들이받음, stun 비틀거림,
## tip 뒤집힘, right 도로 일어남, settle 제자리로 돌아감, stone 움직이지 않는 돌
var state := "sleep"
var beaten := -1                 ## 돌로 돌아간 날. 없으면 -1

var _body: RockBody
var _player: Node3D
var _solid := AnimatableBody3D.new()
var _voice := AudioStreamPlayer3D.new()
var _feet := AudioStreamPlayer3D.new()
var _crash := AudioStreamPlayer3D.new()
var _rubble := CPUParticles3D.new()
var _smoke := CPUParticles3D.new()
var _time := 0.0
var _yaw := HOME_YAW
var _speed := 0.0
var _slip := Vector3.ZERO        # 바람에 밀리는 빠르기
var _mark := HOME                # 마지막으로 소리가 난 곳
var _silence := 0.0
var _wounds := 0.0
var _struck := false
var _hinted := {}
var _scale: Spot                 # 떨어뜨린 돌비늘
var _dropped := false            # 아직 줍지 않은 돌비늘이 있다


func _ready() -> void:
	add_to_group("beasts")
	add_to_group("rockback")
	add_to_group("windblown")
	add_to_group("listeners")
	_body = RockBody.new()
	add_child(_body)
	_body.stepped.connect(_on_step)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.62
	capsule.height = 2.5
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.rotation.x = PI / 2
	shape.position = Vector3(0, 0.62, 0)
	_solid.sync_to_physics = false
	_solid.add_child(shape)
	add_child(_solid)
	for voice: AudioStreamPlayer3D in [_voice, _feet, _crash]:
		voice.position = Vector3(0, 0.8, 0.6)
		voice.unit_size = 6.0
		voice.max_distance = 45.0
		voice.attenuation_filter_cutoff_hz = 20500.0
		add_child(voice)
	_add_rubble()
	_add_smoke()
	_go_home()
	Memory.keep(self, "rockback")


func remember() -> Dictionary:
	return {beaten = beaten, dropped = _dropped}


func recall(kept: Dictionary) -> void:
	beaten = int(kept.get("beaten", -1))
	if beaten >= 0:
		_begin("stone")
		_body.heat = 0.0
	if kept.get("dropped", false):
		_drop_scale()


func is_hunting() -> bool:
	return state in ["rouse", "listen", "seek", "aim", "ram", "stun", "tip", "right"]


func is_awake() -> bool:
	return is_hunting() or state == "settle"


## 불을 겨눌 자리
func chest() -> Vector3:
	return global_position + Vector3(0, 0.75, 0) + _ahead() * 0.15


## 불이 이만큼 안을 지나면 맞는다
func might() -> float:
	return 2.2


## 얼마나 곧 받힐 참인가 0~1
func threat() -> float:
	return clampf(1.0 - (_flat(_player.global_position - global_position).length() - NOSE - 0.8) / 3.0, 0.0, 1.0) if state == "ram" else 0.0


func is_open() -> bool:
	return state in ["tip", "stun"]


func girth() -> float:
	return 0.95


func wind_at() -> Vector3:
	return chest() if visible else Vector3.INF


## 소리가 났다. loud는 들리는 거리(m)
func hear(at: Vector3, loud: float) -> void:
	var away := _flat(at - global_position).length()
	if at.z < -119.6 or at.y > -6.5 or state == "stone":
		return
	if state == "sleep":
		if away < loud * 0.7:      # 잠든 귀는 어둡다
			_mark = at
			_wake()
		return
	if away > loud:
		return
	_silence = 0.0
	if state in ["listen", "seek", "settle", "rouse"]:
		_mark = at
	if state == "settle":
		_begin("listen")


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	if beaten >= 0 and Day.count - beaten >= RETURN and not _is_near(14.0):
		beaten = -1
		_go_home()
	var near := Ruin.holds(_player.global_position)
	visible = near or not state in ["sleep", "stone"]
	_body.process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED
	if not visible:
		return
	_time += delta
	if is_awake():
		_silence += delta
		_hear_player()
	match state:
		"sleep": _sleep(delta)
		"rouse": _rouse(delta)
		"listen": _listen(delta)
		"seek": _seek(delta)
		"aim": _aim(delta)
		"ram": _ram(delta)
		"stun": _stun(delta)
		"tip": _lie(delta)
		"right": _right(delta)
		"settle": _settle(delta)
		"stone": _harden(delta)
	_body.scorch = move_toward(_body.scorch, 0.0, delta * 0.4)
	_slip = _slip.lerp(Vector3.ZERO, 1.0 - exp(-4.0 * delta))
	global_position += _slip * delta
	_keep_clear()
	_body.speed = _speed


func _begin(next: String) -> void:
	state = next
	_time = 0.0


func _is_near(how_far: float) -> bool:
	return _player.global_position.distance_to(global_position) < how_far


## 플레이어의 발소리를 듣는다. 살금살금 걸으면 바로 곁이 아니고서는 듣지 못한다
func _hear_player() -> void:
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	if speed > 0.5:
		hear(_player.global_position, lerpf(1.7, 16.0, smoothstep(1.5, 3.0, speed)))


func _sleep(delta: float) -> void:
	_body.curl = 1.0
	_body.heat = move_toward(_body.heat, 0.10 + 0.08 * sin(_time * 1.1), delta)
	_hear_player()
	if _is_near(6.0) and not _hinted.has("sleep") and _player.facing(chest()) > 0.9 and state == "sleep":
		_hint("sleep", "돌무더기 틈이 희미하게 붉다. 숨을 쉬는 것 같다.")


func _wake() -> void:
	Memory.save()                # 쓰러지면 돌아올 때
	Memory.risky = true
	_wounds = 0.0
	_silence = 0.0
	_play("rock_wake", 3.0)
	_begin("rouse")
	_shake(0.02)


func _rouse(delta: float) -> void:
	_body.curl = 1.0 - smoothstep(0.2, 1.3, _time)
	_body.heat = move_toward(_body.heat, 1.0, delta * 0.8)
	_body.growl = smoothstep(1.3, 1.7, _time) * (1.0 - smoothstep(2.6, 3.1, _time))
	if _time > 1.3 and _time - delta <= 1.3:
		_play("rock_roar", 7.0)
		_shake(0.05)
		_hint("wake", "눈이 없다. 소리를 듣고 있다.")
	if _time > 1.2:
		_turn_to(_mark, 1.4 * delta)
	if _time > 3.1:
		_begin("listen")


## 고개를 들고 귀를 기울인다. 방금 들은 곳이 있으면 겨눈다
func _listen(delta: float) -> void:
	_slow(delta)
	_body.listen = move_toward(_body.listen, 1.0, delta * 2.5)
	_body.heat = move_toward(_body.heat, 0.45, delta * 0.5)
	if _silence < 0.5 and _time > 0.6:
		_begin("aim" if _flat(_mark - global_position).length() < 9.5 else "seek")
	elif _time > 3.0 and _silence < QUIET and _flat(_mark - global_position).length() > 2.0:
		_begin("seek")
	elif _silence > QUIET:
		_begin("settle")


## 소리가 난 곳을 더듬어 간다
func _seek(delta: float) -> void:
	_body.listen = move_toward(_body.listen, 0.5, delta * 2.0)
	_body.heat = move_toward(_body.heat, 0.5, delta * 0.5)
	if fmod(_time, 2.7) < delta and not _voice.playing:
		_play("rock_growl", -3.0)
	if _silence < 0.3 and _time > 0.7:
		_begin("aim")
	elif _walk_to(_mark, WALK, delta) or _time > 7.0:
		_begin("listen")


## 소리 난 쪽으로 몸을 돌리고 앞발을 긁는다. 이때 비켜서면 피할 수 있다
func _aim(delta: float) -> void:
	_slow(delta)
	if _time <= delta * 1.5:
		_play("rock_growl", 4.0)
	_body.listen = move_toward(_body.listen, 0.0, delta * 4.0)
	_body.ram = move_toward(_body.ram, 0.6, delta * 1.2)
	_body.growl = move_toward(_body.growl, 0.8, delta * 2.0)
	_body.heat = move_toward(_body.heat, 1.0, delta * 1.5)
	var off := _turn_to(_mark, 2.7 * delta)
	if _time > AIM_TIME and absf(off) < 0.12 or _time > 2.4:
		_struck = false
		_begin("ram")


func _ram(delta: float) -> void:
	_body.ram = move_toward(_body.ram, 1.0, delta * 5.0)
	_body.growl = move_toward(_body.growl, 0.0, delta * 3.0)
	_speed = move_toward(_speed, RAM, delta * 13.0)
	global_position += _ahead() * _speed * delta
	var brow := global_position + _ahead() * NOSE
	var to_player := _flat(_player.global_position - brow)
	if not _struck and to_player.length() < 0.95 and _player.global_position.y < FLOOR + 0.35 and not _player.wounds.fallen:
		_struck = true
		_play_crash("rock_hit", 2.0)
		_player.wounds.hurt(HURT * randf_range(0.92, 1.1), global_position + Vector3(0, 0.8, 0), "rock", self)
		if state == "ram":
			_begin("listen")
		_silence = 1.0
		return
	if _speed > 2.5 and _is_blocked(brow):
		_play_crash("rock_crash", 8.0)
		_shake(0.09)
		_rubble.global_position = brow + Vector3(0, 0.6, 0)
		_rubble.restart()
		_speed = 0.0
		_slip = -_ahead() * 2.2
		_hint("stun", "머리를 박고 비틀거린다. 지금이다.")
		_begin("stun")
	elif _time > 1.9:
		_begin("listen")


func _stun(delta: float) -> void:
	_speed = 0.0
	_body.ram = move_toward(_body.ram, 0.15, delta * 1.2)
	_body.gaze = Vector2(sin(_time * 3.4) * 0.6, -0.25) * (1.0 - _time / STUN_TIME)
	_body.heat = move_toward(_body.heat, 0.7, delta)
	if _time > STUN_TIME:
		_body.gaze = Vector2.ZERO
		_begin("listen")


## 뒤집혀 버둥거린다
func _lie(delta: float) -> void:
	_speed = 0.0
	_body.tip = smoothstep(0.0, 0.55, _time)
	_body.ram = move_toward(_body.ram, 0.0, delta * 3.0)
	_body.listen = 0.0
	_body.growl = move_toward(_body.growl, 0.25, delta * 2.0)
	_body.heat = move_toward(_body.heat, 1.0, delta)
	if fmod(_time, 1.5) < delta and _time > 0.6:
		_play("rock_growl", 1.0)
	if _time > TIP_TIME:
		_begin("right")


func _right(delta: float) -> void:
	_body.tip = 1.0 - smoothstep(0.0, 0.8, _time)
	_body.growl = move_toward(_body.growl, 0.0, delta * 2.0)
	if _time > 0.9:
		_body.tip = 0.0
		_play_crash("rock_step_1", 5.0)
		_begin("listen")


func _settle(delta: float) -> void:
	_body.listen = move_toward(_body.listen, 0.0, delta)
	_body.heat = move_toward(_body.heat, 0.15, delta * 0.3)
	if _flat(HOME - global_position).length() > 0.4 and _time < 16.0:
		_walk_to(HOME, WALK * 0.8, delta)
		return
	_slow(delta)
	_body.curl = move_toward(_body.curl, 1.0, delta * 0.7)
	if _body.curl >= 1.0:
		_calm()
		_begin("sleep")


## 열이 식으며 웅크린 채 굳는다
func _harden(delta: float) -> void:
	_speed = 0.0
	_body.tip = move_toward(_body.tip, 0.0, delta * 0.9)
	_body.curl = move_toward(_body.curl, 1.0, delta * 0.6)
	_body.heat = move_toward(_body.heat, 0.0, delta * 0.35)
	for part in ["ram", "listen", "growl"]:
		_body.set(part, move_toward(_body.get(part), 0.0, delta * 2.0))
	if _body.curl >= 1.0 and _body.heat <= 0.0 and _body.scorch <= 0.0:     # 이제 그냥 돌이다
		_body.process_mode = Node.PROCESS_MODE_DISABLED


## 불을 맞았다. 배가 아니면 돌판이 막는다
func burn(from: Vector3, _fire := true) -> void:
	if state == "stone":
		return
	if state != "tip" or _body.tip < 0.6:
		_body.scorch = maxf(_body.scorch, 0.35)
		_hint("armour", "돌판이 불을 막는다. 등에는 통하지 않는다.")
		if state == "sleep":
			_mark = from
			_wake()
		else:
			hear(from, 30.0)
		return
	_wounds += Magic.power("fire")
	_body.scorch = 1.0
	_smoke.global_position = chest()
	_smoke.restart()
	_play("rock_hurt", 6.0)
	_shake(0.03)
	if _wounds >= TOUGH:
		_fall_still()


func made_of() -> String:
	return "stone" if state != "tip" else "flesh"


## 돌판은 칼을 튕겨 낸다. 뒤집혀 배가 드러났을 때만 베인다
func cut(from: Vector3, power: float, _heavy: bool) -> bool:
	if state == "stone":
		return false
	if state != "tip" or _body.tip < 0.6:
		_hint("edge", "칼날이 돌판에 튕겨 나간다.")
		if state == "sleep":
			_mark = from
			_wake()
		else:
			hear(from, 30.0)
		return false
	_wounds += power * 0.45
	_play("rock_hurt", 5.0)
	_shake(0.02)
	if _wounds >= TOUGH:
		_fall_still()
	return true


## 달려들다가 방패에 빗맞아 비틀거린다
func parried() -> void:
	_speed = 0.0
	_begin("stun")


## 바람을 맞았다. 달려들거나 비틀거릴 때 맞으면 뒤집힌다
func blow(from: Vector3, power: float) -> void:
	if state in ["stone", "tip"]:
		return
	if state in ["ram", "stun"]:
		_speed = 0.0
		_slip = _flat(global_position - from).normalized() * 2.6 * power
		_play_crash("rock_tip", 7.0)
		_shake(0.05)
		_hint("tip", "뒤집혔다! 배에는 돌판이 없다.")
		_begin("tip")
		return
	if state == "sleep":
		_mark = from
		_wake()
		return
	_slip = _flat(global_position - from).normalized() * 1.6 * power
	hear(from, 30.0)


func _fall_still() -> void:
	Requests.count_deed("hunt", "rockback")
	beaten = Day.count
	_calm()
	_begin("stone")
	_play_crash("rock_still", 5.0)
	_drop_scale()
	get_tree().call_group("notice", "tell", "붉은빛이 꺼졌다. 이제 그냥 돌무더기로 보인다.")


func _calm() -> void:
	var wolf: Wolf = get_tree().get_first_node_in_group("wolf")
	Memory.risky = wolf != null and wolf.is_here() and wolf.state != "leave"


func _go_home() -> void:
	state = "sleep"
	global_position = HOME
	_yaw = HOME_YAW
	global_rotation = Vector3(0, _yaw, 0)
	_speed = 0.0
	for part in ["ram", "tip", "listen", "growl"]:
		_body.set(part, 0.0)
	_body.curl = 1.0


## 등에서 떨어져 나온 돌비늘 한 조각
func _drop_scale() -> void:
	if is_instance_valid(_scale):
		return
	_dropped = true
	_scale = Spot.new(Vector3.ZERO, 3.2, func() -> String: return "돌비늘 줍기" if state == "stone" and _time > 1.5 or state == "sleep" else "")
	_scale.used.connect(func() -> void:
		_dropped = false
		_scale.queue_free()
		Finds.put("scale")
		get_tree().call_group("notice", "tell", "돌비늘을 주웠다. 돌인데 아직 따뜻하다."))
	_scale.position = Vector3(0, 0.55, 0)
	add_child(_scale)


func _slow(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 6.0)
	global_position += _ahead() * _speed * delta
	_body.ram = move_toward(_body.ram, 0.0, delta * 2.0) if state != "aim" else _body.ram
	_body.gaze = _body.gaze.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))


## 그곳으로 걸어간다. 닿으면 참
func _walk_to(goal: Vector3, speed: float, delta: float) -> bool:
	var way := _flat(goal - global_position)
	if way.length() < 1.1 and state != "settle" or way.length() < 0.35:
		return true
	var off := _turn_to(goal, 1.5 * delta)
	_speed = move_toward(_speed, speed * clampf(1.3 - absf(off), 0.1, 1.0), delta * 3.0)
	global_position += _ahead() * _speed * delta
	_body.ram = move_toward(_body.ram, 0.0, delta * 2.0)
	return false


func _turn_to(goal: Vector3, most: float) -> float:
	var way := goal - global_position
	var off := angle_difference(_yaw, atan2(way.x, way.z))
	_yaw = wrapf(_yaw + clampf(off, -most, most), -PI, PI)
	_body.turn = lerpf(_body.turn, clampf(off * 2.0, -1.5, 1.5), 0.1)
	return off


func _ahead() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))


## 이마가 벽이나 기둥에 닿았는가
func _is_blocked(at: Vector3) -> bool:
	if not ROOM.grow(-0.12).has_point(Vector2(at.x, at.z)):
		return true
	return BLOCKS.any(func(block: Array) -> bool: return Vector2(at.x - block[0], at.z - block[1]).length() < block[2] + 0.22)


## 벽과 기둥에 몸이 파묻히지 않게 한다
func _keep_clear() -> void:
	var at := global_position
	if not state in ["sleep", "stone"]:
		for block: Array in BLOCKS:
			var gap := Vector2(at.x - block[0], at.z - block[1])
			var least: float = block[2] + GIRTH
			if gap.length() < least:
				gap = gap.normalized() * least
				at.x = block[0] + gap.x
				at.z = block[1] + gap.y
		var inner := ROOM.grow(-GIRTH - 0.1)
		at.x = clampf(at.x, inner.position.x, inner.end.x)
		at.z = clampf(at.z, inner.position.y, inner.end.y)
	at.y = FLOOR
	global_position = at
	global_rotation = Vector3(0, _yaw, 0)


func _on_step(_at: Vector3) -> void:
	_feet.stream = load("res://beasts/sounds/rock_step_%d.ogg" % randi_range(1, 3))
	_feet.pitch_scale = randf_range(0.9, 1.08)
	_feet.volume_db = 2.0 if state == "ram" else -4.0
	_feet.play()
	if state == "ram":
		_shake(0.010)


## 가까울수록 땅이 크게 울린다
func _shake(much: float) -> void:
	var near := clampf(1.3 - _player.global_position.distance_to(global_position) / 12.0, 0.0, 1.0)
	if near > 0.0 and Ruin.holds(_player.global_position):
		_player.quake(much * near)


func _hint(key: String, words: String) -> void:
	if not _hinted.has(key):
		_hinted[key] = true
		get_tree().call_group("notice", "tell", words)


func _play(sound: String, louder := 0.0) -> void:
	_voice.stream = load("res://beasts/sounds/%s.ogg" % sound)
	_voice.pitch_scale = randf_range(0.94, 1.05)
	_voice.volume_db = louder
	_voice.play()


func _play_crash(sound: String, louder := 0.0) -> void:
	_crash.stream = load("res://beasts/sounds/%s.ogg" % sound)
	_crash.pitch_scale = randf_range(0.94, 1.05)
	_crash.volume_db = louder
	_crash.play()


## 부딪힌 자리에서 튀는 돌가루
func _add_rubble() -> void:
	_rubble.top_level = true
	_rubble.emitting = false
	_rubble.one_shot = true
	_rubble.explosiveness = 0.92
	_rubble.amount = 34
	_rubble.lifetime = 1.6
	_rubble.local_coords = false
	_rubble.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_rubble.emission_sphere_radius = 0.4
	_rubble.direction = Vector3.UP
	_rubble.spread = 85.0
	_rubble.gravity = Vector3(0, -3.0, 0)
	_rubble.initial_velocity_min = 0.5
	_rubble.initial_velocity_max = 2.8
	_rubble.damping_max = 1.6
	_rubble.scale_amount_min = 0.3
	_rubble.scale_amount_max = 1.4
	_rubble.color = Color(0.20, 0.175, 0.145)
	_rubble.color_ramp = Speck.fade([[0.0, 0.0], [0.08, 0.40], [1.0, 0.0]])
	_rubble.mesh = Speck.mesh(0.34)
	add_child(_rubble)


func _add_smoke() -> void:
	_smoke.top_level = true
	_smoke.emitting = false
	_smoke.one_shot = true
	_smoke.amount = 14
	_smoke.lifetime = 1.8
	_smoke.explosiveness = 0.5
	_smoke.local_coords = false
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_smoke.emission_sphere_radius = 0.4
	_smoke.direction = Vector3.UP
	_smoke.gravity = Vector3(0, 0.4, 0)
	_smoke.initial_velocity_max = 0.6
	_smoke.scale_amount_min = 0.7
	_smoke.scale_amount_max = 1.6
	_smoke.color = Color(0.20, 0.17, 0.15)
	_smoke.color_ramp = Speck.fade([[0.0, 0.0], [0.15, 0.4], [1.0, 0.0]])
	_smoke.mesh = Speck.mesh(0.4)
	add_child(_smoke)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
