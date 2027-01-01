class_name WoodBear
extends WoodFoe
## 검은 멧곰. 굴 앞에서 냄새를 맡으며 어슬렁거린다. 다가가면 먼저 두 발로 일어서서 경고하고, 물러나면 놓아준다.
## 달려들 때는 네 발로 곧게 뛰니 나무 뒤로 비키면 머리를 박는다. 가까이서는 앞발을 좌우로 이어 휘두르고, 일어섰다가 온몸으로 내리찍는다.

const RUN := 7.6
const WARN := 15.0
const NEAR := 8.5
const HURT := {"swipe": 0.25, "slam": 0.38, "charge": 0.30}

## roam 어슬렁, sniff 냄새 맡음, warn 일어서서 경고, face 마주 봄, charge 돌진, swipe 앞발, slam 내리찍기, reel 어지러움, flinch, home, dead
var _body := BearBody.new()
var _goal := Vector3.ZERO
var _aim := Vector3.FORWARD
var _left := 0                   # 이어서 휘두를 횟수
var _angry := false
var _dazed := 0.0
var _still := 0.0                # 물러난 사람을 지켜본 시간


func title() -> String:
	return "woodbear"


func _ready() -> void:
	fights = ["face", "charge", "swipe", "slam", "reel", "flinch"]
	_room = 0.72
	_far = 60.0
	super()
	add_child(_body)
	_capsule(0.46, 1.9, Vector3(0, 0.78, 0), true)
	_begin("sniff", randf_range(3.0, 7.0))
	for node: VisualInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		node.layers |= 2


func might() -> float:
	return 2.6


func chest() -> Vector3:
	return global_position + Vector3(0, 0.95 + 0.75 * _body.upright, 0) + _ahead() * 0.25


func threat() -> float:
	match state:
		"charge": return clampf(1.0 - (_gap().length() - 1.6) / 5.0, 0.0, 1.0) if not _struck else 0.0
		"swipe": return clampf(_time / 0.30, 0.0, 1.0) if not _struck and _gap().length() < 3.4 else 0.0
		"slam": return clampf((_time - 0.5) / 0.5, 0.0, 1.0) if not _struck and _gap().length() < 4.0 else 0.0
	return 0.0


func is_open() -> bool:
	return state == "reel"


func rouse() -> void:
	if state in ["roam", "sniff", "home"]:
		_say("rock_growl", 0.0, 1.5)
		_begin("warn", 3.4)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	_wait -= delta
	match state:
		"sniff": _sniff(delta)
		"roam": _roam(delta)
		"warn": _warn(delta)
		"face": _face_up(delta)
		"charge": _charge(delta)
		"swipe": _swipe(delta)
		"slam": _slam(delta)
		"reel", "flinch": _stop(delta)
		"home":
			if _walk(home, 2.4, delta) or _time > _until:
				_angry = false
				hp = minf(hp + whole * 0.4, whole)
				_begin("sniff", 6.0)
		"dead": _body.fallen = move_toward(_body.fallen, 1.0, delta * 1.3)
	_ease(delta)
	_body.speed = maxf(_speed, 0.0)


func _ease(delta: float) -> void:
	var b := _body
	for part: Array in [["upright", state == "warn" and _time < _until - 0.5 or state == "slam" and _time < 0.86, 1.9 if state == "warn" else 2.6], ["growl", state in ["warn", "face", "charge", "swipe", "slam"], 2.5],
			["ram", state == "charge", 3.0], ["root_", state == "sniff" and _speed < 0.1, 1.2], ["paw_at", state == "face" and _gap().length() > 5.0 and _wait < 0.9, 3.0], ["lame", hp < whole * 0.35 and state != "dead", 0.6]]:
		b.set(part[0], move_toward(b.get(part[0]), float(part[1]), delta * part[2]))
	if state != "swipe":
		b.swipe = move_toward(b.swipe, 0.0, delta * 4.0)
	if state != "slam":
		b.slam = move_toward(b.slam, 0.0, delta * 3.0)
	var goal := Vector2.ZERO
	if is_hunting() or state == "warn":
		goal = Vector2(clampf(_off(_player.global_position), -0.9, 0.9), 0.0)
	if state == "reel":
		goal = Vector2(sin(_time * 2.6) * 0.5, -0.3)
	b.gaze = b.gaze.lerp(goal, 1.0 - exp(-5.0 * delta))
	rotation.x = -atan(_ground(global_position + _ahead() * 0.8) - _ground(global_position - _ahead() * 0.8)) * 0.6


func _settle(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 9.0)
	_advance(delta)


func _sniff(delta: float) -> void:
	_settle(delta)
	if _heeds():
		return
	if _time > _until:
		_goal = Wilds.on(home.x + randf_range(-8.0, 8.0), home.z + randf_range(-3.0, 9.0))
		_begin("roam", 11.0)


func _roam(delta: float) -> void:
	if _heeds():
		return
	if _walk(_goal, 1.3, delta, 1.4) or _time > _until:
		_begin("sniff", randf_range(4.0, 10.0))


func _heeds() -> bool:
	if _look > 0.0:
		return false
	_look = 0.3
	if _feels(WARN * 1.7):
		den.stir(self)
		return true
	return false


## 일어서서 크게 으르렁거린다. 이때 물러나면 싸우지 않는다
func _warn(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 9.0)
	_advance(delta)
	_face(_player.global_position, 2.2 * delta)
	if _time > 0.7 and not _struck:
		_struck = true
		_say("tusker_roar", 2.0, 1.45)
		_tell("warn", "곰이 일어서서 경고한다. 천천히 물러나면 놓아줄 것이다.")
		get_tree().call_group("notebook", "learn", "woodbear")
	var far := _gap().length()
	if far < NEAR * 0.62 and _time > 0.9 or _angry:
		_fight()
	elif _time > _until:
		if far > WARN:
			_begin("sniff", 5.0)
		elif far < NEAR:
			_fight()
		else:
			_begin("warn", 3.0)
			_struck = true
			_still += 1.0
			if _still > 3.0:
				_still = 0.0
				_begin("roam", 8.0)
				_goal = home


func _fight() -> void:
	_angry = true
	_wait = 0.35
	_begin("face")


func _face_up(delta: float) -> void:
	if _is_lost():
		_begin("home", 40.0)
		return
	var far := _gap().length()
	var off := absf(_off(_player.global_position))
	_face(_player.global_position, 2.9 * delta)
	if far > 5.0 and _wait > 0.0:
		_speed = move_toward(_speed, 0.0, delta * 8.0)
		_advance(delta)
	elif far > 5.5:
		if off < 0.3:
			_aim = _gap().normalized()
			_say("tusker_charge", 2.0, 1.25)
			_begin("charge", 3.2)
	elif far > 2.3:
		_speed = move_toward(_speed, 3.0 if off < 0.8 else 0.5, delta * 8.0)
		_advance(delta)
	else:
		_speed = move_toward(_speed, 0.0, delta * 12.0)
		_advance(delta)
		if _wait < 0.0 and off < 0.6:
			if randf() < (0.45 if hp < whole * 0.6 else 0.25):
				_say("rock_growl", 2.0, 1.35)
				_tell("slam", "곰이 일어섰다. 온몸으로 내리찍을 참이니 물러나자.")
				_begin("slam", 1.9)
			else:
				_left = randi_range(1, 2 if hp > whole * 0.5 else 3)
				_side = 1.0 if randf() < 0.5 else -1.0
				_begin("swipe", 0.78)
				_say("rock_growl", -2.0, 1.7)


func _charge(delta: float) -> void:
	_speed = move_toward(_speed, RUN, delta * 11.0)
	var gap := _gap()
	if gap.length() > 3.5 and _aim.dot(gap.normalized()) > 0.3:
		_aim = _aim.slerp(gap.normalized(), clampf(delta * 1.0, 0.0, 1.0)).normalized()
	_face(global_position + _aim * 5.0, 5.0 * delta)
	if _speed > 4.0 and _is_shut(1.5):
		_say("tusker_crash", 0.0, 1.1)
		_shake(0.02)
		_tell("crash", "곰이 나무에 머리를 박았다. 지금이다.")
		_speed = 0.0
		_begin("reel", 2.6)
		return
	_advance(delta)
	if not _struck and gap.length() < 1.75 and _ahead().dot(gap.normalized()) > 0.4:
		_struck = true
		_player.wounds.hurt(HURT.charge * randf_range(0.93, 1.07), chest(), "woodbear", self)
		if state == "charge":
			_player.throw_self(gap.normalized(), 5.0)
	if _time > _until or _struck and gap.length() > 3.0 or _aim.dot(gap.normalized()) < -0.2 and gap.length() > 3.0:
		_wait = randf_range(0.7, 1.4)
		_begin("face")


func _swipe(delta: float) -> void:
	_body.swipe = clampf(_time / _until, 0.0, 1.0) * _side
	_face(_player.global_position, (2.4 if _time < 0.3 else 0.5) * delta)
	_speed = move_toward(_speed, 2.6 if _time < 0.42 and _gap().length() > 1.3 else 0.0, delta * 16.0)
	_advance(delta)
	if not _struck and _time > _until * 0.50:
		_struck = true
		_say("tusker_toss", -2.0, 1.4)
		if _gap().length() < 2.35 and absf(_off(_player.global_position)) < 1.0 and absf(_player.global_position.y - global_position.y) < 1.8:
			_player.wounds.hurt(HURT.swipe * randf_range(0.93, 1.07), chest() - global_basis.x * _side, "woodbear", self)
			if state != "swipe":
				return
	if _time > _until:
		_body.swipe = 0.0
		_left -= 1
		if _left > 0 and _gap().length() < 3.4:
			_side = -_side
			_begin("swipe", 0.66)
		else:
			_wait = randf_range(0.8, 1.7)
			_begin("face")


func _slam(delta: float) -> void:
	_face(_player.global_position, (1.6 if _time < 0.8 else 0.0) * delta)
	_speed = 1.6 if _time > 0.75 and _time < 1.0 else 0.0
	_advance(delta)
	_body.slam = smoothstep(0.84, 1.02, _time) * (1.0 - smoothstep(1.4, 1.9, _time))
	if not _struck and _time > 1.02:
		_struck = true
		_say("tusker_stomp", 1.0, 1.2)
		_shake(0.035)
		if _gap().length() < 2.9 and (absf(_off(_player.global_position)) < 1.2 or _gap().length() < 1.4):
			_player.wounds.hurt(HURT.slam * randf_range(0.93, 1.07), chest(), "woodbear", self)
			if state == "slam":
				_player.throw_self(_gap().normalized(), 4.0)
	if _time > _until:
		_wait = randf_range(0.6, 1.2)
		_begin("face")


func _stop(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 9.0)
	_advance(delta)
	if _time > _until:
		_wait = 0.4
		_begin("face")


# ---------------------------------------------------------------- 맞기
func _hit(_from: Vector3, power: float, heavy: bool) -> void:
	_say("tusker_hurt_%d" % randi_range(1, 2), 0.0, 1.35)
	_angry = true
	if not is_hunting():
		den.stir(self)
		if state != "warn":
			_fight()
		return
	_dazed += power * (1.6 if heavy else 1.0)
	if _dazed > whole * 0.24 and state != "reel":      # 이어서 맞으면 비틀거린다
		_dazed = 0.0
		_begin("reel", 1.5)
	elif heavy and state == "face":
		_begin("flinch", 0.35)


func burn(from: Vector3, fire := true) -> void:
	super(from, fire)
	if state not in ["dead", "reel", "slam"]:
		_begin("flinch", 1.0)


func shoved(_from: Vector3, power: float) -> void:
	if state == "charge":
		_begin("reel", 1.2 * power)
	elif is_hunting() and state != "reel" and state != "slam":
		_begin("flinch", 0.5 * power)
	elif not is_out() and not is_hunting():
		den.stir(self)


func dazzled(_from: Vector3, power: float) -> void:
	if is_hunting():
		_begin("reel", 1.3 * power)


func parried() -> void:
	_body.swipe = 0.0
	_begin("reel", 1.7)


func _die(from: Vector3) -> void:
	_body.gaze = Vector2.ZERO
	_body.upright = 0.0
	_say("tusker_die", 0.0, 1.3)
	super(from)
	_leave_spot(Vector3(0, 0.5, 0), 2.9, "손질하기", "두꺼운 검은 가죽을 벗겼다. 혼자서는 들기도 벅차다.", {"bearskin": 2})
