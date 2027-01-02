class_name Dragonfly
extends WoodFoe
## 큰잠자리. 못 위를 맴돌며 제자리를 지킨다. 들어선 것에게는 멈춰 서서 노려보다가 화살처럼 날아와 물고 지나간다.
## 날개가 얇아 바람과 불에 약하고, 날아드는 순간 맞으면 떨어져 버둥거린다.

const DART := 9.0
const DASH := 15.5
const HURT := {"dash": 0.13, "nip": 0.09}

## hover 제자리에 떠서 맴돎, circle 둘레를 옮겨 다님, aim 노려봄, dash 날아듦, turn 지나쳐 가서 돌아섬, nip 가까이서 물기, flinch, reel 떨어져 버둥거림, rise 다시 날아오름, home, flee, dead
var _body := FlyBody.new()
var _goal := Vector3.ZERO
var _high := 2.2                 ## 물이나 땅에서 뜬 높이
var _want := 2.2
var _flew := 0.0
var _hum := AudioStreamPlayer3D.new()


func title() -> String:
	return "dragonfly"


func _ready() -> void:
	fights = ["circle", "aim", "dash", "turn", "nip", "flinch", "reel", "rise"]
	_room = 0.35
	_far = 62.0
	_high = randf_range(1.6, 3.2)
	super()
	add_child(_body)
	_body.scale = Vector3.ONE * (1.15 + 0.05 * (lv - 14))
	_capsule(0.24, 1.5, Vector3.ZERO, true)
	_hum.stream = load("res://beasts/sounds/dragonfly_wings.ogg")
	_hum.unit_size = 2.6
	_hum.max_distance = 30.0
	_hum.volume_db = -5.0
	_hum.bus = "Outside"
	add_child(_hum)
	_hum.play(randf() * 2.0)
	global_position = _over(home)
	_goal = home
	_begin("hover", randf_range(0.5, 3.0))


func might() -> float:
	return 1.3


func chest() -> Vector3:
	return global_position


func girth() -> float:
	return 0.6


func threat() -> float:
	match state:
		"aim": return clampf(_time / maxf(_until, 0.1), 0.0, 0.7)
		"dash": return 1.0 if not _struck and _gap().length() < 6.5 and absf(_off(_player.global_position)) < 0.7 else 0.0
		"nip": return 1.0 if not _struck else 0.0
	return 0.0


func _floor(at: Vector3) -> float:
	return maxf(Wilds.height(at.x, at.z), Wilds.water_at(at))


func _over(at: Vector3) -> Vector3:
	return Vector3(at.x, _floor(at) + _high, at.z)


func _ground(at: Vector3) -> float:
	return _floor(at) + _high


func _may_stand(to: Vector3) -> bool:
	return _floor(to) - global_position.y < 0.6


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	_wait -= delta
	match state:
		"hover": _hover(delta)
		"circle": _circle(delta)
		"aim": _aim(delta)
		"dash": _dash(delta)
		"turn": _turn(delta)
		"nip": _nip(delta)
		"flinch": _float(delta)
		"reel": _flop(delta)
		"rise": _climb(delta)
		"home", "flee": _leave(delta)
		"dead": _sink(delta)
	if state != "dead":
		_high = move_toward(_high, _want, delta * (7.0 if state in ["dash", "reel"] else 2.6))
	var down := state in ["reel", "dead"]
	var turned := angle_difference(_body.rotation.y, 0.0)
	_body.thrust = lerpf(_body.thrust, clampf(_speed / DASH, 0.0, 1.0), 1.0 - exp(-9.0 * delta))
	_body.bank = lerpf(_body.bank, clampf(_off(_goal), -1.0, 1.0) * float(_speed > 2.0) + turned, 1.0 - exp(-7.0 * delta))
	_body.beat = lerpf(_body.beat, 0.0 if state == "dead" else 0.55 + 0.45 * float(fmod(_time, 0.5) < 0.3) if down else 1.0, 1.0 - exp(-8.0 * delta))
	_body.curl = move_toward(_body.curl, float(state == "nip" or state == "aim" and _time > 0.25), delta * 5.0)
	_body.rotation.z = lerp_angle(_body.rotation.z, PI * 0.86 if state == "dead" else 0.9 * sin(_time * 11.0) if state == "reel" else 0.0, 1.0 - exp(-9.0 * delta))
	_body.pose(delta)
	_hum.pitch_scale = clampf(0.9 + 0.035 * _speed + 0.25 * float(state == "aim"), 0.5, 1.6)
	if state == "dead" and _hum.playing:
		_hum.stop()


func _stay(delta: float, most := 22.0) -> void:
	_speed = move_toward(_speed, 0.0, delta * most)
	_advance(delta)


## 짧게 휙 옮겨 가고는 딱 멈춘다
func _flit(goal: Vector3, fast: float, delta: float) -> bool:
	_goal = goal
	var far := ((goal - global_position) * Vector3(1, 0, 1)).length()
	if far < 0.9:
		_stay(delta, 40.0)
		return true
	_face(goal, 9.0 * delta)
	_speed = move_toward(_speed, minf(fast, 2.0 + far * 3.0) * clampf(1.2 - absf(_off(goal)), 0.0, 1.0), delta * 34.0)
	_advance(delta)
	return false


func _hover(delta: float) -> void:
	if _flit(_goal, 6.0, delta) and _time > _until:
		_goal = home + Vector3(randf_range(-10.0, 10.0), 0, randf_range(-10.0, 10.0))
		_want = randf_range(1.2, 3.4)
		_time = 0.0
		_until = randf_range(1.6, 4.5)
	if _look < 0.0:
		_look = 0.25
		if _feels(16.0):
			den.stir(self)


func rouse() -> void:
	if state in ["hover", "home"]:
		_wait = randf_range(0.8, 3.0)
		_tell("aim", "날개 소리가 높아지면 곧 날아든다. 그때 옆으로 비키거나, 날아드는 것을 맞받아 베자.")
		_begin("circle")


func _circle(delta: float) -> void:
	if _is_lost():
		_begin("home", 16.0)
		return
	var near := _gap().length()
	var seat: float = den.seat_of(self) * 1.6 + floorf(_time / 1.3) * 1.1 * _side
	var spot: Vector3 = _player.global_position + Vector3(sin(seat), 0, cos(seat)) * 6.4
	_want = 2.0 + 0.5 * sin(_time * 1.7 + home.x)
	if _flit(spot, DART, delta):
		_face(_player.global_position, 8.0 * delta)
	if _wait < 0.0 and near < 11.0 and den.may_strike(self, 2):
		if near < 2.3:
			_begin("nip", 0.7)
		else:
			_say("creeper_click", 2.0, 1.25)
			_begin("aim", 0.60)


func _aim(delta: float) -> void:
	_stay(delta, 44.0)
	_goal = _player.global_position
	_face(_goal, 8.0 * delta)
	_want = clampf(_player.global_position.y + 1.15 - _floor(global_position), 0.5, 3.2)
	if _time > _until:
		_goal = _player.global_position + _player.velocity * Vector3(0.28, 0, 0.28)
		_flew = 0.0
		_begin("dash")


func _dash(delta: float) -> void:
	_speed = move_toward(_speed, DASH, delta * 60.0)
	_flew += _speed * delta
	_want = clampf(_player.global_position.y + 1.15 - _floor(global_position), 0.5, 3.2)
	if _flew < 3.0:
		_face(_goal, 2.0 * delta)
	_pass(delta)
	if not _struck and _gap().length() < 1.05 and absf(_player.global_position.y + 1.1 - global_position.y) < 1.3:
		_struck = true
		_say("bite", -3.0, 1.7)
		_player.wounds.hurt(HURT.dash * randf_range(0.9, 1.1), global_position, title(), self)
		if state != "dash":
			return
	if _flew > 15.0 or _flew > 3.0 and _is_shut(1.3):
		_begin("turn", 0.75)


## 날아드는 동안에는 사람을 비켜 돌지 않고 그대로 스쳐 지난다
func _pass(delta: float) -> void:
	var to := global_position + _ahead() * _speed * delta
	to.y = lerpf(global_position.y, _ground(to), 0.25)
	global_position = to
	rotation = Vector3(0, _yaw, 0)


func _turn(delta: float) -> void:
	_stay(delta, 26.0)
	_goal = _player.global_position
	_face(_goal, 6.0 * delta)
	_want = 2.4
	if _time > _until:
		_wait = randf_range(1.0, 2.8)
		_begin("circle")


func _nip(delta: float) -> void:
	_goal = _player.global_position
	_face(_goal, 7.0 * delta)
	_want = clampf(_player.global_position.y + 1.2 - _floor(global_position), 0.5, 3.0)
	_speed = 3.0 if _gap().length() > 0.9 else 0.0
	_advance(delta)
	if not _struck and _time > 0.38:
		_struck = true
		if _gap().length() < 1.6 and absf(_off(_goal)) < 0.8:
			_say("bite", -4.0, 1.8)
			_player.wounds.hurt(HURT.nip, global_position, title(), self)
			if state != "nip":
				return
	if _time > _until:
		_wait = randf_range(0.8, 2.0)
		_begin("turn", 0.3)


func _float(delta: float) -> void:
	_stay(delta, 12.0)
	if _time > _until:
		_begin("circle")


## 떨어져 버둥거린다. 땅이면 벨 수 있고 물이면 더 오래 걸린다
func _flop(delta: float) -> void:
	_stay(delta, 14.0)
	_want = 0.16
	if _time > _until:
		_begin("rise", 0.8)


func _climb(delta: float) -> void:
	_stay(delta)
	_want = 2.4
	if _time > _until:
		_wait = randf_range(0.8, 1.8)
		_begin("circle")


func _leave(delta: float) -> void:
	_want = 3.0
	var goal := home if state == "home" else global_position - _gap().normalized() * 14.0
	var there := _flit(goal, DART, delta)
	if state == "flee":
		_want = 9.0
		if _gap().length() > 40.0 or _time > 7.0:
			den.lost(self)
			queue_free()
	elif there or _time > _until:
		hp = minf(hp + whole * 0.5, whole)
		_goal = home
		_begin("hover", 2.0)


func run_away() -> void:
	if not is_out():
		_begin("flee")


func _sink(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 6.0)
	_high = move_toward(_high, 0.10, delta * (1.5 + 7.0 * minf(_time, 1.0)))
	global_position += _ahead() * _speed * delta
	global_position.y = lerpf(global_position.y, _floor(global_position) + _high, 1.0 - exp(-14.0 * delta))


# ---------------------------------------------------------------- 맞기
func _knock_down(time: float, words := "") -> void:
	_say("creeper_click", 3.0, 0.7)
	if words != "":
		_tell("down", words)
	_speed *= 0.35
	_begin("reel", time)


func _hit(_from: Vector3, _power: float, heavy: bool) -> void:
	_body.hurt = 1.0
	_say("creeper_click", 1.0, 1.0)
	if not is_hunting():
		den.stir(self)
		return
	if state == "dash":
		_knock_down(2.3, "날아들던 것을 맞받아 떨어뜨렸다!")
	elif heavy and state != "reel":
		_knock_down(1.5)
	elif state not in ["reel", "rise"] and randf() < 0.5:
		_begin("flinch", 0.35)


func burn(from: Vector3, fire := true) -> void:
	super(from, fire)
	if state != "dead":
		_knock_down(2.6, "날개 끝이 타서 떨어졌다.")


func shoved(_from: Vector3, power: float) -> void:
	if state == "dead":
		return
	if not is_hunting():
		den.stir(self)
	_knock_down(2.0 * power, "바람에 날개가 뒤집혔다.")


func dazzled(_from: Vector3, power: float) -> void:
	if is_hunting():
		_begin("flinch", 1.4 * power)


func parried() -> void:
	_knock_down(2.3, "방패를 들이받고 떨어졌다!")


func _die(from: Vector3) -> void:
	_say("creeper_click", 3.0, 0.55)
	super(from)
	_leave_spot(Vector3(0, 0.2, 0), 2.6, "날개 떼어 내기", "유리처럼 맑은 날개를 부러지지 않게 떼어 내 천에 쌌다.", {"glasswing": 1 + int(lv > 14)})
