class_name RiverCroc
extends RiverFoe
## 강악어. 눈만 내놓고 떠 있다가 물가로 온 사람에게 헤엄쳐 가서 한 번에 뛰쳐나온다. 물면 몸을 굴려 뜯는다.
## 옆과 뒤로 돌아가면 느리게 돌아서지만 꼬리를 조심해야 한다. 물에서 멀어지면 더 쫓지 않고 돌아간다.

const SWIM := 3.9
const WALK := 1.9
const DASH := 7.6
const LAND := 15.0               ## 물가에서 이만큼까지 쫓는다
const HURT := {"bite": 0.20, "roll": 0.17, "whip": 0.16}

## float 떠 있음, stalk 다가옴, coil 뛸 채비, burst 뛰쳐나옴, face 마주 봄, bite, roll 굴림, whip 꼬리, reel, flinch, home, dead
var _body: CrocBody
var _goal := Vector3.ZERO
var _aim := Vector3.FORWARD
var _dazed := 0.0
var _dry := 0.0                  # 뭍에서 보낸 시간
var _bit := false


func title() -> String:
	return "croc"


func _ready() -> void:
	fights = ["stalk", "coil", "burst", "face", "bite", "roll", "whip", "reel", "flinch"]
	state = "float"
	_room = 0.62
	_far = 44.0
	_draft = 0.42
	super()
	_body = CrocBody.make(0.96 + 0.04 * (lv - 21))
	_body.ground = func(at: Vector3) -> float: return Wilds.height(at.x, at.z)
	add_child(_body)
	_capsule(0.34, 2.9, Vector3(0, 0.36, 0.1), true)
	_goal = home


func might() -> float:
	return 2.2


func chest() -> Vector3:
	return global_position + Vector3(0, 0.42, 0) + _ahead() * 0.55


func girth() -> float:
	return 0.85


func threat() -> float:
	match state:
		"coil": return clampf(_time / 0.6, 0.0, 0.85)
		"burst": return 0.0 if _struck else 1.0
		"bite": return 0.0 if _struck else clampf(_time / 0.42, 0.3, 1.0)
		"whip": return 0.0 if _struck else clampf(_time / 0.5, 0.2, 1.0)
	return 0.0


func _afloat() -> bool:
	return _depth(global_position) > 0.55


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	_wait -= delta
	match state:
		"float": _float(delta)
		"stalk": _stalk(delta)
		"coil": _coil(delta)
		"burst": _burst(delta)
		"face": _face_up(delta)
		"bite": _bite(delta)
		"roll": _roll(delta)
		"whip": _whip(delta)
		"reel", "flinch":
			_slow(delta)
			if _time > _until:
				_wait = 0.3
				_begin("face")
		"home":
			if _walk(home, SWIM if _afloat() else WALK * 1.6, delta, 1.6) or _time > _until:
				hp = minf(hp + whole * 0.4, whole)
				_begin("float")
		"dead": _put(global_position)
	_ease(delta)


func _ease(delta: float) -> void:
	var b := _body
	b.swim = move_toward(b.swim, float(_afloat() and state != "dead"), delta * 2.6)
	var open := 0.0
	match state:
		"coil": open = 0.25
		"burst": open = 0.0 if _struck else 1.0
		"bite": open = smoothstep(0.0, 0.34, _time) * (1.0 - smoothstep(0.42, 0.50, _time))
		"face": open = 0.35 if _wait < 0.5 else 0.0
		"reel": open = 0.3 + 0.1 * sin(_time * 9.0)
	b.gape = move_toward(b.gape, open, delta * (9.0 if state in ["bite", "burst"] else 2.5))
	b.high = move_toward(b.high, 0.5 if state == "bite" and _time < 0.34 else 0.0, delta * 3.5)
	b.turn = lerpf(b.turn, clampf(-_off(_player.global_position), -1.0, 1.0) * float(state == "face"), 1.0 - exp(-3.0 * delta))
	b.gaze = lerpf(b.gaze, clampf(_off(_player.global_position), -0.7, 0.7) * float(state in ["face", "stalk", "coil", "bite"]), 1.0 - exp(-6.0 * delta))
	b.hurt = move_toward(b.hurt, 0.0, delta * 4.0)
	b.limp = move_toward(b.limp, float(state == "dead"), delta * 1.1)
	if state != "roll":
		b.spin = 0.0
	if state != "whip":
		b.whip = move_toward(b.whip, 0.0, delta * 4.0)
	b.tilt = _tilted() if not _afloat() else Basis()
	b.pose(delta)


func _slow(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 9.0)
	_advance(delta)


func _float(delta: float) -> void:
	if _walk(_goal, 0.5, delta, 0.5) or _time > _until:
		_goal = home
		for i in 6:
			var at := home + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
			if _depth(at) > 0.8:
				_goal = at
				break
		_begin("float", randf_range(7.0, 16.0))
	if _look < 0.0:
		_look = 0.3
		if _sees():
			den.stir(self)


## 물가 가까이 왔거나 물에 들어온 사람만 노린다
func _sees() -> bool:
	return _feels(23.0) and _near_water(_player.global_position, 7.0)


func _near_water(at: Vector3, far: float) -> bool:
	if _depth(at) > 0.1:
		return true
	for i in 8:
		for r: float in [far * 0.5, far]:
			if _depth(at + Vector3(sin(i * TAU / 8.0), 0, cos(i * TAU / 8.0)) * r) > 0.3:
				return true
	return false


func rouse() -> void:
	if state in ["float", "home"]:
		_learn()
		_say("toad_grunt_1", -6.0, 0.62)
		_begin("stalk", 14.0)


func _stalk(delta: float) -> void:
	var gap := _gap()
	if _is_lost() or _time > _until and gap.length() > 12.0:
		_begin("home", 30.0)
		return
	_walk(_player.global_position, SWIM if _afloat() else WALK * 1.4, delta, 2.2)
	if gap.length() < 7.2 and absf(_off(_player.global_position)) < 0.35:
		_tell("burst", "물속의 등이 낮아졌다. 곧 뛰쳐나온다. 옆으로 비키자.")
		_begin("coil", 0.75)
	elif not _afloat() and _speed < 0.3 and _time > 2.0:
		_begin("face")


func _coil(delta: float) -> void:
	_slow(delta)
	_face(_player.global_position, 2.0 * delta)
	if _time > _until:
		_aim = _gap().normalized()
		if _afloat():
			_splash(global_position + _aim * 1.2 + Vector3.UP * 0.3, 1.5)
		_say("toad_leap", 2.0, 0.75)
		_begin("burst", 0.95)


func _burst(delta: float) -> void:
	_face(global_position + _aim * 5.0, 4.0 * delta)
	_speed = DASH * (1.0 - smoothstep(0.55, 0.95, _time))
	_advance(delta)
	if not _struck and _hits(1.05):
		_snap()
		return
	if _time > _until:
		_wait = randf_range(0.7, 1.3)
		_begin("reel" if not _struck else "face", 1.0)


func _hits(room: float) -> bool:
	var nose := _body.snout()
	var body := Geometry3D.get_closest_point_to_segment(nose, _player.global_position + Vector3(0, 0.3, 0), _player.global_position + Vector3(0, 1.5, 0))
	return body.distance_to(nose) < room or _gap().length() < 1.7 and absf(_off(_player.global_position)) < 0.5 and absf(_player.global_position.y - global_position.y) < 1.8


## 입이 닫히는 순간 닿았다. 제대로 물었으면 곧 몸을 굴린다
func _snap() -> void:
	_struck = true
	_say("toad_snap", 2.0, 0.8)
	var before: float = _player.wounds.health
	_rock_boat(1.3)
	_player.wounds.hurt(HURT.bite * randf_range(0.93, 1.07), _body.snout(), "croc", self)
	if state in ["burst", "bite"] and _player.wounds.health < before and not _player.wounds.fallen and _boat() == null:
		_tell("roll", "물면 몸을 굴린다. 구르기 전에 옆으로 빠지자.")
		_begin("roll", 1.5)


func _roll(delta: float) -> void:
	_slow(delta)
	_body.spin = TAU * 2.0 * smoothstep(0.30, 1.35, _time)
	if _time < 0.55:
		_player.slow(0.35, 0.15)
	if not _struck and _time > 0.62:
		_struck = true
		_say("bite", 2.0, 0.7)
		_shake(0.03)
		if _afloat() or _depth(global_position) > 0.1:
			_splash(global_position + Vector3.UP * 0.3, 1.8)
		if _hits(1.3):
			_player.wounds.hurt(HURT.roll * randf_range(0.93, 1.07), chest(), "croc", self)
			_player.throw_self(-_ahead().rotated(Vector3.UP, 0.5 * _side), 4.0)      # 물 쪽으로 끌려간다
	if _time > _until:
		_wait = randf_range(0.9, 1.6)
		_begin("face")


func _face_up(delta: float) -> void:
	var gap := _gap()
	_dry = 0.0 if _afloat() else _dry + delta
	if _is_lost() or not _near_water(_player.global_position, LAND):
		_begin("home", 40.0)
		return
	if _afloat() and gap.length() > 3.4:
		_begin("stalk", 12.0)
		return
	var off := _off(_player.global_position)
	_face(_player.global_position, 1.35 * delta)
	_speed = move_toward(_speed, WALK if gap.length() > 2.9 and absf(off) < 0.9 else 0.0, delta * 7.0)
	_advance(delta)
	if _wait > 0.0:
		return
	if gap.length() < 3.5 and absf(off) > 1.5:
		_side = signf(off)
		_tell("whip", "뒤로 돌아간 사람은 꼬리로 친다. 꼬리가 말리면 물러서자.")
		_begin("whip", 1.15)
	elif gap.length() < 3.1 and absf(off) < 0.45:
		_say("toad_grunt_2", 0.0, 0.7)
		_begin("bite", 1.05)
	elif gap.length() > 5.0 and gap.length() < 8.0 and absf(off) < 0.3 and randf() < delta * 0.8:
		_begin("coil", 0.7)


func _bite(delta: float) -> void:
	_face(_player.global_position, (1.8 if _time < 0.3 else 0.0) * delta)
	_speed = 4.2 if _time > 0.30 and _time < 0.5 else move_toward(_speed, 0.0, delta * 14.0)
	_advance(delta)
	if not _struck and _time > 0.44:
		_struck = true
		if _hits(0.95):
			_struck = false
			_snap()
			return
		_say("toad_snap", 0.0, 0.85)
	if _time > _until:
		_wait = randf_range(0.7, 1.5)
		_begin("face")


func _whip(delta: float) -> void:
	_slow(delta)
	_body.whip = _side * (-1.0 * smoothstep(0.0, 0.42, _time) + 2.6 * smoothstep(0.48, 0.68, _time) - 1.6 * smoothstep(0.75, 1.1, _time))
	_yaw += _side * 1.5 * delta * float(_time > 0.45 and _time < 0.75)
	if not _struck and _time > 0.58:
		_struck = true
		_say("tusker_toss", 0.0, 1.0)
		if _gap().length() < 3.5 and absf(_off(_player.global_position)) > 0.9 and absf(_player.global_position.y - global_position.y) < 1.2:
			_player.wounds.hurt(HURT.whip * randf_range(0.93, 1.07), global_position - _ahead() * 1.4 + Vector3.UP * 0.4, "croc", self)
			if state == "whip":
				_player.throw_self(_gap().normalized(), 5.0)
	if _time > _until:
		_wait = 0.5
		_begin("face")


# ---------------------------------------------------------------- 맞기
func _hit(_from: Vector3, power: float, heavy: bool) -> void:
	_say("toad_hurt_%d" % randi_range(1, 2), 0.0, 0.7)
	_body.hurt = 1.0
	if not is_hunting():
		den.stir(self)
		if not is_hunting():
			_begin("stalk", 14.0)
		return
	_dazed += power * (1.6 if heavy else 1.0)
	if _dazed > whole * 0.26 and state not in ["reel", "roll"]:
		_dazed = 0.0
		_begin("reel", 1.6)
	elif heavy and state == "face":
		_begin("flinch", 0.35)


func shoved(_from: Vector3, power: float) -> void:
	if state in ["burst", "bite", "coil"]:
		_begin("reel", 1.5 * power)
	elif is_hunting() and state not in ["reel", "roll"]:
		_begin("flinch", 0.5 * power)
	elif not is_out() and not is_hunting():
		den.stir(self)


func dazzled(_from: Vector3, power: float) -> void:
	if is_hunting():
		_begin("reel", 1.2 * power)


func parried() -> void:
	_begin("reel", 1.9)


func _die(from: Vector3) -> void:
	_say("toad_die", 0.0, 0.75)
	super(from)
	_leave_spot(Vector3(0, 0.4, 0), 2.9, "손질하기", "등가죽이 갑옷처럼 단단하다. 배 쪽부터 칼을 넣어 벗겨 냈다.", {"crocskin": 2})
