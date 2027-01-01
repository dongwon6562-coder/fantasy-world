class_name RockCrab
extends RiverFoe
## 바위집게. 물가의 바위처럼 웅크리고 있다가 곁에 온 것을 집는다. 앞은 집게와 껍질로 막혀 칼이 튄다.
## 큰 집게를 치켜들었다 내리찍으면 땅에 박혀 잠깐 빠지지 않는다. 그때가 아니면 옆과 뒤를 노려야 한다.

const SIDE := 3.1                ## 옆걸음
const HURT := {"pinch": 0.20, "slam": 0.32, "rush": 0.24}

## stone 바위 행세, wake 일어남, face, pinch 집기, slam 내리찍기, stuck 박힘, rush 옆으로 돌진, reel, flinch, home, dead
var _body: CrabBody
var _dazed := 0.0
var _arm := 0
var _dir := Vector3.RIGHT


func title() -> String:
	return "rockcrab"


func _ready() -> void:
	fights = ["wake", "face", "pinch", "slam", "stuck", "rush", "reel", "flinch"]
	state = "stone"
	_room = 1.05
	_far = 34.0
	_draft = 1.0
	super()
	_body = CrabBody.make(1.0 + 0.03 * (lv - 28))
	_body.ground = func(at: Vector3) -> float: return Wilds.height(at.x, at.z)
	add_child(_body)
	_body.hide = 1.0
	_capsule(0.72, 1.6, Vector3(0, 0.62, 0))


func made_of() -> String:
	return "stone"


func might() -> float:
	return 2.6


func chest() -> Vector3:
	return global_position + Vector3(0, 0.85 if state != "stone" else 0.45, 0) + _ahead() * 0.35


func girth() -> float:
	return 1.25


func is_open() -> bool:
	return state in ["stuck", "reel", "dead"]


func threat() -> float:
	match state:
		"slam": return 0.0 if _struck else clampf(_time / 0.95, 0.0, 1.0)
		"pinch": return 0.0 if _struck else clampf(_time / 0.5, 0.0, 1.0)
		"rush": return 0.8
	return 0.0


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	_wait -= delta
	match state:
		"stone":
			_put(global_position)
			if _look < 0.0:
				_look = 0.25
				if _gap().length() < 4.6 and _feels(12.0):
					den.stir(self)
		"wake":
			_face(_player.global_position, 1.5 * delta)
			if _time > _until:
				_wait = 0.5
				_begin("face")
		"face": _face_up(delta)
		"pinch": _pinch(delta)
		"slam": _slam(delta)
		"rush": _rush(delta)
		"stuck", "reel", "flinch":
			_put(global_position)
			if _time > _until:
				_wait = 0.4
				_begin("face")
		"home":
			if _sidle(home, SIDE, delta) or _time > _until:
				hp = minf(hp + whole * 0.4, whole)
				_begin("stone")
		"dead": _put(global_position)
	_ease(delta)


func _ease(delta: float) -> void:
	var b := _body
	b.hide = move_toward(b.hide, float(state == "stone"), delta * 1.6)
	b.guard = move_toward(b.guard, float(state == "face" and _gap().length() < 5.0), delta * 3.0)
	var up := Vector2.ZERO
	var down := Vector2.ZERO
	var open := Vector2(0.35, 0.35)
	if state == "wake":
		up = Vector2(0.9, 0.9) * smoothstep(0.5, 0.9, _time)
		open = Vector2.ONE
	elif state == "slam":
		up[_arm] = smoothstep(0.0, 0.7, _time) * (1.0 - smoothstep(0.92, 1.02, _time))
		down[_arm] = smoothstep(0.92, 1.04, _time)
	elif state == "stuck":
		down[_arm] = 1.0
	elif state == "pinch":
		down[_arm] = smoothstep(0.38, 0.52, _time) * (1.0 - smoothstep(0.7, 1.0, _time))
		open[_arm] = smoothstep(0.0, 0.3, _time) * (1.0 - smoothstep(0.50, 0.56, _time))
	for i in 2:
		b.lift[i] = move_toward(b.lift[i], up[i], delta * 9.0)
		b.slam[i] = move_toward(b.slam[i], down[i], delta * 11.0)
		b.open[i] = move_toward(b.open[i], open[i], delta * 8.0)
	b.hurt = move_toward(b.hurt, 0.0, delta * 4.0)
	b.limp = move_toward(b.limp, float(state == "dead"), delta * 1.3)
	b.tilt = _tilted()
	b.pose(delta)


func rouse() -> void:
	if state in ["stone", "home"]:
		_learn()
		_say("rock_wake", 2.0, 1.25)
		_shake(0.012)
		_tell("wake", "바위가 일어섰다. 앞은 집게가 막는다. 옆으로 돌아야 한다.")
		_begin("wake", 1.3)


## 몸은 사람 쪽을 본 채로 옆으로 걷는다
func _sidle(goal: Vector3, fast: float, delta: float) -> bool:
	var to := (goal - global_position) * Vector3(1, 0, 1)
	if to.length() < 0.8:
		return true
	_speed = move_toward(_speed, fast, delta * 8.0)
	_put(global_position + to.normalized() * _speed * delta)
	return false


func _face_up(delta: float) -> void:
	if _is_lost():
		_begin("home", 30.0)
		return
	var gap := _gap()
	var off := absf(_off(_player.global_position))
	_face(_player.global_position, (1.5 if _wait > 0.0 else 2.1) * delta)
	var around := gap.normalized().rotated(Vector3.UP, PI / 2 * _side)
	var goal := global_position + around * 2.0 + gap.normalized() * clampf(gap.length() - 2.9, -1.0, 2.5)
	_sidle(goal, SIDE if gap.length() > 3.6 else 1.1, delta)
	if randf() < delta * 0.25:
		_side = -_side
	if not _voice.playing and randf() < delta * 0.6:
		_say("creeper_click", -5.0, 0.7)
	if _wait > 0.0 or not den.may_strike(self, 2):
		return
	if gap.length() < 3.5 and off < 0.6:
		if randf() < (0.55 if hp < whole * 0.5 else 0.4):
			_arm = randi_range(0, 1)
			_say("rock_tip", 2.0, 1.1)
			_tell("slam", "집게를 높이 치켜들었다. 내리찍으면 땅에 박힌다. 비켜섰다가 치자.")
			_begin("slam", 1.35)
		else:
			_arm = 0 if _off(_player.global_position) > 0.0 else 1
			_begin("pinch", 1.1)
	elif gap.length() > 5.0 and gap.length() < 11.0:
		_dir = gap.normalized()
		_say("creeper_shriek", 0.0, 0.7)
		_begin("rush", 1.7)


func _pinch(delta: float) -> void:
	_face(_player.global_position, (2.2 if _time < 0.35 else 0.3) * delta)
	_put(global_position + _gap().normalized() * 2.4 * float(_time > 0.3 and _time < 0.55 and _gap().length() > 1.9) * delta)
	if not _struck and _time > 0.52:
		_struck = true
		_say("toad_snap", 1.0, 1.2)
		if _gap().length() < 2.9 and absf(_off(_player.global_position)) < 0.75 and absf(_player.global_position.y - global_position.y) < 1.8:
			_rock_boat(1.2)
			_player.wounds.hurt(HURT.pinch * randf_range(0.93, 1.07), _body.tip(_arm), "rockcrab", self)
			if state == "pinch":
				_player.slow(0.4, 0.7)
	if _time > _until:
		_wait = randf_range(0.7, 1.5)
		_begin("face")


func _slam(delta: float) -> void:
	_face(_player.global_position, (1.5 if _time < 0.80 else 0.0) * delta)
	_put(global_position)
	if not _struck and _time > 1.02:
		_struck = true
		_say("rock_crash", 2.0, 1.15)
		_shake(0.04)
		var at := _body.tip(_arm)
		if _depth(at) > 0.1:
			_splash(at, 1.5)
		if Vector2(at.x - _player.global_position.x, at.z - _player.global_position.z).length() < 1.45 or _gap().length() < 2.6 and absf(_off(_player.global_position)) < 0.34:
			_rock_boat(2.0)
			_player.wounds.hurt(HURT.slam * randf_range(0.93, 1.07), at + Vector3.UP, "rockcrab", self)
			if state == "slam":
				_player.throw_self(_gap().normalized(), 4.0)
				_wait = 1.0
				_begin("face")
			return
		_begin("stuck", 2.1)


## 옆으로 몸을 돌리지 않고 그대로 밀고 온다
func _rush(delta: float) -> void:
	_face(_player.global_position, 2.0 * delta)
	_speed = move_toward(_speed, 6.4, delta * 12.0)
	_put(global_position + _dir * _speed * delta)
	if not _struck and _gap().length() < 2.0:
		_struck = true
		_player.wounds.hurt(HURT.rush * randf_range(0.93, 1.07), chest(), "rockcrab", self)
		if state == "rush":
			_player.throw_self(_dir, 5.5)
	if _time > _until or _dir.dot(_gap()) < -1.5:
		_speed = 0.0
		_wait = randf_range(0.8, 1.5)
		_begin("face")


# ---------------------------------------------------------------- 맞기
## 앞에서 친 것은 껍질과 집게에 튄다
func _deep(from: Vector3) -> float:
	if is_open():
		return 1.7
	var off := absf(_off(from))
	return 0.28 if off < 0.95 or state == "stone" else 0.85 if off < 1.9 else 1.15


func _hit(from: Vector3, power: float, heavy: bool) -> void:
	var deep := _deep(from)
	_say("rock_hit" if deep < 0.5 else "rock_hurt", 1.0, 1.3)
	_body.hurt = 1.0 if deep > 0.5 else 0.2
	if deep < 0.5:
		_tell("hard", "칼이 껍질에 튄다. 옆이나 뒤, 집게가 박혔을 때 치자.")
	if not is_hunting():
		den.stir(self)
		return
	_dazed += power * deep * (1.6 if heavy else 1.0)
	if _dazed > whole * 0.24 and state not in ["reel", "stuck"]:
		_dazed = 0.0
		_begin("reel", 1.7)


func shoved(_from: Vector3, power: float) -> void:
	if state in ["rush", "pinch"]:
		_begin("reel", 1.6 * power)
	elif not is_out() and not is_hunting():
		den.stir(self)


func dazzled(_from: Vector3, power: float) -> void:
	if is_hunting() and state != "stuck":
		_begin("reel", 1.1 * power)


func parried() -> void:
	_begin("reel", 2.0)


func _die(from: Vector3) -> void:
	_say("rock_roar", 0.0, 1.5)
	super(from)
	_leave_spot(Vector3(0, 0.6, 0), 3.0, "껍질 떼기", "껍질의 이음매에 칼끝을 넣고 비틀었다. 바위만큼 단단한데 나무보다 가볍다.", {"crabshell": 2})
