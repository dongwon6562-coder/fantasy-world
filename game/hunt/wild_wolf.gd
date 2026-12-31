class_name WildWolf
extends Node3D
## 늑대 골짜기의 산늑대 한 마리. 굴 앞에서 졸다가 사람을 보면 우두머리가 울고, 무리가 둘러싼다.
## 앞에 선 놈이 으르렁거리며 눈을 끄는 사이에 옆이나 뒤의 놈이 달려든다. 물고 나면 물러난다. 불과 빛에 움찔하고, 셋이 쓰러지면 남은 놈은 달아난다.

const RUN := 6.8
const TROT := 3.0
const STALK := 1.1
const SEES := 24.0               ## 이만큼 다가오면 알아챈다
const RING := [4.6, 6.4]         ## 둘러싸고 도는 거리
const REACH := 1.6
const BITE_TIME := 0.5
const FAR := 60.0                ## 굴에서 이보다 멀리는 쫓지 않는다

## rest 굴 앞에서 쉼, walk 자리를 옮김, howl 우두머리가 욺, circle 둘러싸고 돎, charge 달려듦, bite 묾, back 물러남, flinch 움찔함, home 돌아감, flee 달아남, dead
var state := "rest"
var id := 0
var alpha := false
var hp := 15.0
var home := Vector3.ZERO
var pack: WolfPack

var _body := WolfBody.new()
var _hull := Node3D.new()        # 쓰러질 때 옆으로 눕히는 껍데기
var _player: Node3D
var _solid := AnimatableBody3D.new()
var _voice := AudioStreamPlayer3D.new()
var _time := 0.0
var _until := 4.0
var _yaw := 0.0
var _speed := 0.0
var _goal := Vector3.ZERO
var _look := 0.0
var _side := 1.0
var _bitten := false
var _wait := 0.0                 # 다시 달려들 때까지
var _dip := 0.0


func _ready() -> void:
	for group: String in ["beasts", "windblown", "listeners"]:
		add_to_group(group)
	_body.size = 1.34 if alpha else randf_range(1.04, 1.14)
	add_child(_hull)
	_hull.add_child(_body)
	for node: VisualInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		node.layers |= 2
	_yaw = randf() * TAU
	_side = 1.0 if id % 2 else -1.0
	_until = randf_range(2.0, 8.0)
	_wait = randf_range(1.0, 4.0)
	var shape := CollisionShape3D.new()
	var tube := CapsuleShape3D.new()
	tube.radius = 0.26
	tube.height = 1.25
	shape.shape = tube
	shape.rotation.x = PI / 2
	shape.position.y = 0.6
	_solid.sync_to_physics = false
	_solid.add_child(shape)
	add_child(_solid)
	_voice.position = Vector3(0, 0.8, 0.6)
	_voice.unit_size = 6.0
	_voice.max_distance = 120.0
	_voice.bus = "Outside"
	add_child(_voice)
	global_position = home
	rotation.y = _yaw


# ---------------------------------------------------------------- 싸움이 묻는 것
func is_hunting() -> bool:
	return state in ["howl", "circle", "charge", "bite", "back", "flinch"]


func is_out() -> bool:
	return state in ["dead", "flee"]


func made_of() -> String:
	return "flesh"


func might() -> float:
	return 2.4 if alpha else 1.7


func girth() -> float:
	return 0.60


func chest() -> Vector3:
	return global_position + Vector3(0, 0.62, 0) + _ahead() * 0.2


func wind_at() -> Vector3:
	return chest() if state != "dead" else Vector3.INF


func threat() -> float:
	if state == "bite" and not _bitten:
		return 1.0
	return clampf(1.0 - (_gap().length() - 1.4) / 3.0, 0.0, 1.0) if state == "charge" else 0.0


func is_open() -> bool:
	return state == "flinch"


func smoulder() -> void:
	pass


func _gap() -> Vector3:
	return (_player.global_position - global_position) * Vector3(1, 0, 1)


func _begin(next: String, until := 0.0) -> void:
	state = next
	_time = 0.0
	_until = until
	_bitten = false


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	_wait -= delta
	match state:
		"rest": _rest(delta)
		"walk": _wander(delta)
		"howl": _howl(delta)
		"circle": _circle(delta)
		"charge": _charge(delta)
		"bite": _bite(delta)
		"back": _back(delta)
		"flinch": _flinch(delta)
		"home", "flee": _leave(delta)
		"dead":
			_dip = move_toward(_dip, 1.0, delta * 1.8)
			var lean := smoothstep(0.0, 1.0, _dip) * 1.5 * _side
			_hull.rotation.z = lean
			_hull.position = Vector3(sin(lean) * 0.55, absf(sin(lean)) * 0.17, 0)
			_speed = 0.0
	_ease(delta)
	_body.speed = maxf(_speed, 0.0)
	_body.shine = 2.0 * smoothstep(0.3, 0.8, Day.night) if state != "dead" else 0.0


func _ease(delta: float) -> void:
	var near := is_hunting() and state != "howl"
	for part: Array in [["stalk", state == "circle", 1.6], ["growl", near, 2.0], ["howl", state == "howl" and _time > 0.5 and _time < 4.4, 1.6]]:
		_body.set(part[0], move_toward(_body.get(part[0]), float(part[1]), delta * part[2]))
	var goal := Vector2.ZERO
	if near:
		var way := _gap()
		goal = Vector2(clampf(angle_difference(_yaw, atan2(way.x, way.z)), -1.1, 1.1), 0.05)
	_body.gaze = _body.gaze.lerp(goal, 1.0 - exp(-5.0 * delta))


func _feels() -> bool:
	if Indoors.now() != "" or not _player.visible or _player.wounds.fallen:
		return false
	var noise: float = maxf(_player.noise(), 0.9 if _player.riding.is_on() else 0.0)
	var gap := _gap()
	var seen := 0.62 if gap.normalized().dot(_ahead()) > 0.4 else 0.36      # 보고 있는 쪽에서는 더 멀리서 안다
	return gap.length() < SEES * (seen + noise * 1.1) * (0.7 if Skill.has("quiet") else 1.0)


func _rest(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 4.0)
	_advance(delta)
	if _look < 0.0:
		_look = 0.3
		if _feels():
			pack.rouse(self)
			return
	if _time > _until:
		_goal = home + Vector3(randf_range(-4.0, 4.0), 0, randf_range(-4.0, 4.0))
		_begin("walk", 8.0)


func _wander(delta: float) -> void:
	if _look < 0.0:
		_look = 0.3
		if _feels():
			pack.rouse(self)
			return
	if _walk(_goal, 0.9, delta) or _time > _until:
		_begin("rest", randf_range(5.0, 16.0))


## 무리가 깨어났다
func wake(cry: bool) -> void:
	if state in ["rest", "walk", "home"]:
		if cry:
			_say("howl_near", 8.0)
			_begin("howl", 5.0)
		else:
			_wait = randf_range(2.0, 6.0)
			_begin("circle")


func _howl(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 5.0)
	_advance(delta)
	_face(_player.global_position, 1.6 * delta)
	if _time > _until or _gap().length() < 4.0:
		_begin("circle")


## 저마다 맡은 쪽으로 돌며 틈을 본다
func _circle(delta: float) -> void:
	var gap := _gap()
	if _is_lost():
		_begin("home", 30.0)
		return
	var out := -gap.normalized()
	var wide: float = RING[1] if _is_bright() else RING[0]
	var seat := pack.seat_of(self)
	var want: Vector3 = _player.global_position + Vector3(sin(seat), 0, cos(seat)) * wide
	if gap.length() > wide + 5.0:
		_walk(want, RUN * 0.86, delta)
	else:                            # 정면을 보면서 옆으로 옮긴다
		_speed = move_toward(_speed, STALK, delta * 4.0)
		_face(_player.global_position, 3.4 * delta)
		var step := (want - global_position) * Vector3(1, 0, 1)
		var push := step.limit_length(1.0) * (TROT * 0.62) + out * clampf(wide - gap.length(), -1.0, 1.0)
		_put(global_position + push * delta)
	if not _voice.playing and randf() < delta * 0.9:
		_say("growl_%d" % randi_range(1, 4), 0.0)
	if _wait < 0.0 and gap.length() < wide + 2.0 and absf(_off(_player.global_position)) < 0.6 and pack.may_bite(self):
		_say("snarl_%d" % randi_range(1, 2), 4.0)
		_begin("charge", 2.2)


func _charge(delta: float) -> void:
	_speed = move_toward(_speed, RUN, delta * 13.0)
	_face(_player.global_position, 3.2 * delta)
	_advance(delta)
	if _gap().length() < REACH + 0.3 and absf(_off(_player.global_position)) < 0.7:
		_begin("bite", BITE_TIME)
	elif _time > _until or _is_lost():
		_step_back()


func _bite(delta: float) -> void:
	_body.bite = clampf(_time / BITE_TIME, 0.0, 1.0)
	_speed = move_toward(_speed, 2.4 if _gap().length() > 1.0 else 0.0, delta * 16.0)
	_face(_player.global_position, 3.0 * delta)
	_advance(delta)
	if not _bitten and _time > BITE_TIME * 0.45:
		_bitten = true
		if _gap().length() < REACH and absf(_player.global_position.y - global_position.y) < 1.4:
			_say("bite", 5.0)
			_player.wounds.hurt((0.27 if alpha else 0.19) * randf_range(0.9, 1.1), chest(), "wolf", self)
			if state != "bite":      # 방패에 튕겨 나갔다
				return
	if _time > _until:
		_step_back()


func _step_back() -> void:
	_body.bite = 0.0
	_wait = randf_range(1.8, 4.2) * (1.6 if _is_bright() else 1.0)
	_side = -_side
	_begin("back", 1.3)


func _back(delta: float) -> void:
	var out := -_gap().normalized().rotated(Vector3.UP, 0.7 * _side)
	_walk(global_position + out * 6.0, TROT * 1.4, delta, 5.0)
	if _time > _until or _gap().length() > RING[1]:
		_begin("circle")


func _flinch(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 7.0)
	_put(global_position - _gap().normalized() * 2.4 * maxf(0.5 - _time, 0.0) * delta * 4.0)
	if _time > _until:
		_step_back()


func _leave(delta: float) -> void:
	var goal := home
	if state == "flee":
		goal = global_position - _gap().normalized().rotated(Vector3.UP, 0.3 * _side) * 12.0
	var there := _walk(goal, RUN if state == "flee" else TROT, delta)
	if state == "flee":
		if _gap().length() > 46.0 or _time > 14.0:
			Requests.count_deed("hunt", "wild_den")      # 흩어져 떠난 늑대도 골짜기에서 사라진 것이다
			pack.lost(self)
			queue_free()
	elif there or _time > _until:
		_begin("rest", 6.0)


func run_away() -> void:
	if state not in ["dead", "flee"]:
		_body.bite = 0.0
		_say("yelp", 2.0)
		_begin("flee")


func _is_lost() -> bool:
	return _player.wounds.fallen or Indoors.now() != "" or global_position.distance_to(home) > FAR or _gap().length() > 40.0


func _is_bright() -> bool:
	return _player.find_child("LightSpell", true, false).lit


# ---------------------------------------------------------------- 맞기
func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state == "dead":
		return true
	hp -= Foe.bear(self, power * (1.5 if is_open() else 2.0 if state in ["rest", "walk"] else 1.0), WolfPack.HP[alpha])
	_body.bite = 0.0
	if hp <= 0.0:
		_die()
		return true
	_say("yelp", 3.0)
	if state in ["rest", "walk", "home"]:
		pack.rouse(self)
	if heavy or not alpha or randf() < 0.4:
		_begin("flinch", 0.55 if from.distance_to(global_position) < 6.0 else 0.3)
	return true


func burn(from: Vector3, _fire := true) -> void:
	if state == "dead":
		return
	cut(from, 2.4 * Foe.burn(self), true)
	if state != "dead":
		_begin("flinch", 1.1)


func blow(from: Vector3, power: float) -> void:
	shoved(from, power)


func shoved(_from: Vector3, power: float) -> void:
	if state == "dead":
		return
	if state in ["rest", "walk", "home"]:
		pack.rouse(self)
		return
	_body.bite = 0.0
	_begin("flinch", 0.8 * power)


func dazzled(_from: Vector3, power: float) -> void:
	if is_hunting():
		_body.bite = 0.0
		_begin("flinch", 1.8 * power)


func parried() -> void:
	_body.bite = 0.0
	_say("yelp", 1.0)
	_begin("flinch", 1.4)


func doomed() -> bool:
	return false


func hear(at: Vector3, loud: float) -> void:
	if state in ["rest", "walk"] and at.distance_to(global_position) < loud:
		pack.rouse(self)


func _die() -> void:
	_speed = 0.0
	_begin("dead")
	_body.gaze = Vector2.ZERO
	_say("yelp", 5.0)
	_solid.process_mode = Node.PROCESS_MODE_DISABLED
	Requests.count_deed("hunt", "wild_den")
	pack.lost(self)
	var spot := Spot.new(Vector3(0, 0.4, 0), 2.5, func() -> String: return "손질하기" if _time > 1.2 and not pack.is_hunting() and not Village.locking else "")
	spot.used.connect(_dress.bind(spot))
	add_child(spot)


func _dress(spot: Spot) -> void:
	spot.queue_free()
	_player.bow.put_away()
	_player.kneel(global_position, 2.4, 0.9)
	Village.black_out("겨울을 난 두꺼운 털가죽이다. 칼끝을 뉘어 천천히 벗겼다.", func() -> void:
		Gear.gain({"wolfpelt": 2 if alpha else 1, "fang": 4 if alpha else randi_range(1, 2)})
		queue_free())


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
	rotation.y = _yaw


func _walk(goal: Vector3, fast: float, delta: float, agile := 0.0) -> bool:
	var way := (goal - global_position) * Vector3(1, 0, 1)
	if way.length() < 0.9:
		return true
	if _is_shut(1.4):
		_yaw += 2.8 * delta * _side
	else:
		_face(goal, maxf(agile, 1.8 + fast * 0.4) * delta)
	_speed = move_toward(_speed, fast * clampf(1.3 - absf(_off(goal)) * 0.6, 0.3, 1.0), delta * 9.0)
	_advance(delta)
	return false


func _is_shut(far: float) -> bool:
	var from := global_position + Vector3(0, 0.6, 0)
	var query := PhysicsRayQueryParameters3D.create(from, from + _ahead() * (far + 0.5))
	query.exclude = [_solid.get_rid(), _player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.normal.y < 0.6 and not hit.collider is AnimatableBody3D


func _advance(delta: float) -> void:
	_put(global_position + _ahead() * _speed * delta)


## 땅에 붙어 서고, 서로 겹치거나 플레이어와 바위를 뚫지 않는다
func _put(to: Vector3) -> void:
	for one: WildWolf in pack.living():
		var gap := (to - one.global_position) * Vector3(1, 0, 1)
		if one != self and gap.length() < 1.1:
			to += (gap.normalized() if gap.length() > 0.01 else Vector3.RIGHT) * (1.1 - gap.length()) * 0.2
	var from_player := (to - _player.global_position) * Vector3(1, 0, 1)
	if from_player.length() < 0.95 and from_player.length() > 0.01:
		to += from_player.normalized() * (0.95 - from_player.length())
	if Wilds.water_at(Wilds.on(to.x, to.z)) > Wilds.height(to.x, to.z) + 0.4 or Wilds.height(to.x, to.z) - global_position.y > 0.6:      # 깊은 물과 벼랑
		to = global_position
		_yaw += 0.05 * _side
	var ahead := _ahead() * 0.5
	var high := Wilds.height(to.x + ahead.x, to.z + ahead.z)
	var low := Wilds.height(to.x - ahead.x, to.z - ahead.z)
	to.y = lerpf(global_position.y, (high + low) * 0.5, 0.4)
	global_position = to
	rotation = Vector3(-atan(high - low) * 0.8, _yaw, 0)


func _say(sound: String, louder: float) -> void:
	_voice.stream = load("res://beasts/sounds/%s.ogg" % sound)
	_voice.pitch_scale = randf_range(0.80, 0.86) if alpha else randf_range(0.95, 1.08)
	_voice.volume_db = louder
	_voice.play()
