class_name BladeBird
extends WoodFoe
## 칼깃새 한 마리. 키 큰 풀 속에서 모이를 쪼다가, 사람이 다가오면 날개의 쇠 깃을 부딪쳐 먼저 겁을 준다. 그래도 물러나지 않으면 무리가 둘러싼다.
## 고개를 숙이면 곧 내달려 지나가며 벤다. 길목에서 비키면 한참 지나쳐 가서 돌아서고, 방패에 깃이 걸리면 넘어진다. 바람 마법에 약하다.

const RUN := 6.4
const DASH := 11.0
const RING := 6.2
const HURT := {"dash": 0.17, "peck": 0.12, "kick": 0.15}

## graze 모이를 쫌, warn 깃을 세워 겁줌, circle 돎, aim 내달릴 채비, dash 내달림, turn 돌아섬, peck, kick 뛰어 참, flinch, reel, home, flee, dead
var _body := BladeBody.new()
var _goal := Vector3.ZERO
var _sound := 0.0
var _gone := 0.0
var _hop := 0.0


func title() -> String:
	return "bladebird"


func _ready() -> void:
	fights = ["circle", "aim", "dash", "turn", "peck", "kick", "flinch", "reel"]
	_room = 0.5
	_far = 60.0
	super()
	_body.set_process(false)
	add_child(_body)
	_body.scale = Vector3.ONE * (0.94 + 0.03 * (lv - 12))
	_body.stepped.connect(_on_step)
	_capsule(0.34, 1.5, Vector3(0, 0.85, 0))
	_goal = home
	_begin("graze", randf_range(2.0, 7.0))


func might() -> float:
	return 1.3


func chest() -> Vector3:
	return global_position + Vector3(0, 0.25 if state == "dead" else 0.95 + _hop, 0)


func girth() -> float:
	return 0.55


func threat() -> float:
	match state:
		"aim": return clampf(_time / maxf(_until, 0.1), 0.0, 0.7)
		"dash": return 1.0 if not _struck and _gap().length() < 5.0 and absf(_off(_player.global_position)) < 0.8 else 0.0
		"peck", "kick": return 1.0 if not _struck else 0.0
	return 0.0


func _on_step(_at: Vector3) -> void:
	_sound -= 1.0
	if _sound < 0.0 and _gap().length() < 22.0:
		_sound = 1.0
		_play(_feet, "hoof_earth_%d" % randi_range(1, 4), -12.0, 1.7)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	if _gap().length() > 60.0 and not is_hunting() and Engine.get_process_frames() % 2 == 0:
		return
	_time += delta
	_look -= delta
	_wait -= delta
	match state:
		"graze": _graze(delta)
		"warn": _warn(delta)
		"circle": _circle(delta)
		"aim": _aim(delta)
		"dash": _dash(delta)
		"turn": _turn(delta)
		"peck": _peck(delta)
		"kick": _kick(delta)
		"flinch", "reel": _stop(delta)
		"home", "flee": _leave(delta)
		"dead": _speed = 0.0
		_: _more(delta)
	_ease(delta)
	_body.speed = maxf(_speed, 0.0)
	_body.move(delta)


func _ease(delta: float) -> void:
	var b := _body
	for part: Array in [["flare", state in ["warn", "aim", "dash", "kick"] or state == "circle" and _gap().length() < 4.5, 4.0], ["low", state in ["aim", "dash", "home", "flee"], 4.0], ["graze", state == "graze" and _speed < 0.1 and _wait < 0.0, 2.0],
			["growl", state in ["warn", "kick", "aim"] or state == "circle" and fmod(_time + home.x, 3.0) < 0.7, 5.0], ["leap", state == "kick" and _hop > 0.05, 7.0], ["fallen", state in ["dead", "reel"] and (state == "dead" or _time < _until - 0.55), 3.6]]:
		b.set(part[0], move_toward(b.get(part[0]), float(part[1]), delta * part[2]))
	b.slash = move_toward(b.slash, _side if state == "dash" and _gap().length() < 4.0 and not _gone > 9.0 else 0.0, delta * 7.0)
	if state != "peck":
		b.peck = 0.0
	b.scorch = move_toward(b.scorch, 0.0, delta * 0.15)
	var gaze := Vector2.ZERO
	if is_hunting() or state == "warn":
		gaze = Vector2(clampf(_off(_player.global_position), -1.2, 1.2), 0.0)
	b.gaze = b.gaze.lerp(gaze, 1.0 - exp(-7.0 * delta))
	var slope := atan(_ground(global_position + _ahead() * 0.5) - _ground(global_position - _ahead() * 0.5))
	b.rotation.x = lerp_angle(b.rotation.x, -slope * 0.5, 1.0 - exp(-8.0 * delta))


func _settle(delta: float, most := 12.0) -> void:
	_speed = move_toward(_speed, 0.0, delta * most)
	_advance(delta)


func _graze(delta: float) -> void:
	if _time > _until:
		_goal = Wilds.on(home.x + randf_range(-9.0, 9.0), home.z + randf_range(-9.0, 9.0))
		_wait = 9.0
		_time = 0.0
		_until = randf_range(6.0, 14.0)
	if _wait > 0.0:
		if _walk(_goal, 1.3, delta, 2.0):
			_wait = -1.0
	else:
		_settle(delta)
	if _look < 0.0:
		_look = 0.25
		if _feels(17.0):
			for one: WoodFoe in den.band_of(self):        # 하나가 고개를 들면 모두 든다
				if one is BladeBird and one.state == "graze":
					one.bristle()


func bristle() -> void:
	_begin("warn", randf_range(3.6, 4.6))
	_sound = randf_range(0.0, 0.8)
	_tell("warn", "풀숲에서 쇠 부딪치는 소리가 난다. 물러나면 쫓아오지 않을 것 같다.")


func _warn(delta: float) -> void:
	_settle(delta)
	_face(_player.global_position, 4.0 * delta)
	_sound -= delta
	if _sound < 0.0:
		_sound = randf_range(0.5, 0.9)
		_play(_feet, "husk_creak_%d" % randi_range(1, 2), -3.0, 2.1)
		if randf() < 0.5:
			_say("squawk_%d" % randi_range(1, 2), 0.0, 0.62)
	if _gap().length() < 7.5 or _time > _until and _feels(15.0):
		den.stir(self)
	elif _time > _until and not _feels(21.0):
		_begin("graze", 4.0)


func hear(_at: Vector3, loud: float) -> void:
	if state == "graze" and _gap().length() < loud:
		bristle()


func rouse() -> void:
	if state in ["graze", "warn", "home"]:
		_say("wyvern_shriek", -7.0, 2.0)
		_wait = randf_range(0.5, 2.8)
		_begin("circle")


## 무리가 저마다 맡은 쪽에서 둘레를 뛰어 돈다
func _circle(delta: float) -> void:
	if _is_lost():
		_begin("home", 18.0)
		return
	var gap := _gap()
	var seat: float = den.seat_of(self) * 1.9
	var want: Vector3 = _player.global_position + Vector3(sin(seat), 0, cos(seat)) * RING
	var near := gap.length()
	if near < 1.9 and _wait < 0.6 and den.may_strike(self, 2):
		_say("squawk_%d" % randi_range(1, 2), 1.0, 0.7)
		_struck = false
		_begin("kick" if randf() < 0.45 else "peck", 0.72)
		return
	if ((want - global_position) * Vector3(1, 0, 1)).length() > 1.6:
		_walk(want, RUN if near > RING + 3.0 else 3.9, delta, 5.5)
	else:
		_settle(delta)
		_face(_player.global_position, 5.0 * delta)
	if _wait < 0.0 and near > 3.4 and near < 13.0 and den.may_strike(self, 2):
		if _tries_other(near):
			return
		_tell("dash", "고개를 숙인다. 곧장 내달려 베고 지나갈 것이다. 옆으로 비키거나 방패로 깃을 받아 내자.")
		_say("wyvern_shriek", -4.0, 2.1)
		_begin("aim", 0.62)


## 다른 새(돌닭)가 더하는 공격과 상태
func _tries_other(_near: float) -> bool:
	return false


func _more(_delta: float) -> void:
	pass


func _aim(delta: float) -> void:
	_settle(delta, 20.0)
	_face(_player.global_position, 6.0 * delta)
	if _time > _until:
		_side = 1.0 if randf() < 0.5 else -1.0
		var to := _gap()
		_goal = global_position + to + to.normalized().cross(Vector3.UP) * _side * 0.75 + _player.velocity * Vector3(0.3, 0, 0.3)
		_gone = 0.0
		_play(_feet, "gaunt_leap", -2.0, 1.3)
		_begin("dash")


func _dash(delta: float) -> void:
	_speed = move_toward(_speed, DASH, delta * 34.0)
	_gone += _speed * delta
	if _gone < 4.0:
		_face(_goal, 1.6 * delta)
	_advance(delta)
	if not _struck and _gap().length() < 1.55 and absf(_player.global_position.y - global_position.y) < 1.6:
		_struck = true
		_play(_feet, "husk_hit_%d" % randi_range(1, 2), 0.0, 1.9)
		_player.wounds.hurt(HURT.dash * randf_range(0.9, 1.1), chest(), title(), self)
		if state != "dash":
			return
	if _gone > 14.0 or _gone > 4.0 and _is_shut(1.4):
		if not _struck:
			_wait = 1.0
		_begin("turn", 0.9)


## 지나쳐 가서 미끄러지며 돌아선다. 이때가 빈틈이다
func _turn(delta: float) -> void:
	_settle(delta, 15.0)
	_face(_player.global_position, 3.6 * delta)
	if _time > _until:
		_wait = randf_range(1.4, 3.6)
		_begin("circle")


func _peck(delta: float) -> void:
	_settle(delta)
	_face(_player.global_position, 3.0 * delta)
	_body.peck = clampf(_time / _until, 0.0, 1.0)
	if not _struck and _time > 0.34:
		_struck = true
		if _gap().length() < 2.1 and absf(_off(_player.global_position)) < 0.6:
			_say("bite", -2.0, 1.3)
			_player.wounds.hurt(HURT.peck, chest(), title(), self)
			if state != "peck":
				return
	if _time > _until:
		_back_off()


func _kick(delta: float) -> void:
	_face(_player.global_position, 3.0 * delta)
	var t := clampf((_time - 0.16) / 0.5, 0.0, 1.0)
	_hop = 0.7 * sin(PI * t)
	_body.position.y = _hop * 0.7
	_speed = 3.0 if _time > 0.16 and _gap().length() > 1.3 else 0.0
	_advance(delta)
	if not _struck and _time > 0.40:
		_struck = true
		if _gap().length() < 2.2 and absf(_off(_player.global_position)) < 0.7:
			_play(_feet, "bite", -1.0, 0.8)
			_player.wounds.hurt(HURT.kick, chest(), title(), self)
			if state != "kick":
				return
			_player.throw_self(_gap().normalized(), 2.6)
	if _time > _until:
		_back_off()


func _back_off() -> void:
	_hop = 0.0
	_body.position.y = 0.0
	_wait = randf_range(1.2, 2.8)
	_begin("circle")


func _stop(delta: float) -> void:
	_settle(delta, 16.0)
	if _hop > 0.0:
		_hop = move_toward(_hop, 0.0, delta * 3.0)
		_body.position.y = _hop * 0.7
	if _time > _until:
		_back_off()


func _leave(delta: float) -> void:
	var goal := home if state == "home" else global_position - _gap().normalized().rotated(Vector3.UP, 0.3 * _side) * 12.0
	var there := _walk(goal, 7.5, delta, 4.0)
	if state == "flee":
		if _gap().length() > 46.0 or _time > 10.0:
			den.lost(self)
			queue_free()
	elif there or _time > _until:
		hp = minf(hp + whole * 0.5, whole)
		_begin("graze", 3.0)


func run_away() -> void:
	if not is_out():
		_say("squawk_2", 1.0, 0.7)
		_begin("flee")


# ---------------------------------------------------------------- 맞기
func _hit(_from: Vector3, _power: float, heavy: bool) -> void:
	_say("squawk_%d" % randi_range(1, 2), 1.0, 0.75)
	if not is_hunting():
		_wait = 1.0
		_begin("circle")
		den.stir(self)
		return
	if state == "dash":              # 달리던 것을 쳐서 구르게 했다
		_tell("trip", "내달리던 새를 쳐서 굴렸다.")
		_begin("reel", 1.7)
	elif state != "reel" and (heavy or randf() < 0.5):
		_begin("flinch", 0.4)


func burn(from: Vector3, fire := true) -> void:
	_body.scorch = 1.0
	super(from, fire)
	if state != "dead" and is_hunting():
		_begin("flinch", 0.9)


## 날개가 커서 바람에 쉽게 뒤집힌다
func shoved(_from: Vector3, power: float) -> void:
	if state == "dead":
		return
	if not is_hunting():
		den.stir(self)
	_speed = -3.0 * power
	_begin("reel", 1.5 * power)


func dazzled(_from: Vector3, power: float) -> void:
	if is_hunting():
		_begin("flinch", 1.5 * power)


func parried() -> void:
	_tell("parry", "깃이 방패에 걸려 넘어졌다!")
	_begin("reel", 1.9)


func _die(from: Vector3) -> void:
	_hop = 0.0
	_body.position.y = 0.0
	_say("yelp", -2.0, 0.62)
	super(from)
	_leave_feathers()


func _leave_feathers() -> void:
	_leave_spot(Vector3(0, 0.3, 0), 2.3, "칼깃 뽑기", "날개에서 쇠처럼 굳은 깃을 골라 뽑았다. 손을 베지 않게 천으로 감쌌다.", {"bladefeather": 1 + int(lv > 13)})
