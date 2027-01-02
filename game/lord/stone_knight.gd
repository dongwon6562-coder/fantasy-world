class_name StoneKnight
extends HollowFoe
## 뜰의 돌 기사. 석상들 사이에 섞여 서 있다가, 사람이 앞을 지나가면 눈에 불이 켜지고 걸어 나온다. 느리지만 몸이 돌이라 칼이 튕긴다.
## 크게 내리찍은 칼이 바닥에 박혔을 때와 밀쳐 비틀거릴 때가 빈틈이다.

const WALK := 1.25
const REACH := 2.35
const HURT := {"chop": 0.34, "sweep": 0.25, "back": 0.22, "bash": 0.14}
const LASTS := {"chop": 1.05, "sweep": 1.5, "back": 1.3, "bash": 1.2}
const HARD := 0.42               ## 빈틈이 아닐 때 들어가는 몫

## stone 석상, wake 깨어남, chase 다가옴, swing, stuck 칼이 바닥에 박힘, flinch, reel, home, dead


func _ready() -> void:
	kind = "stoneknight"
	fights = ["wake", "chase", "swing", "stuck", "flinch", "reel"]
	state = "stone"
	_room = 0.52
	_far = 44.0
	_tough = 0.34
	super()
	_raise_body()
	_capsule(0.36, 1.8, Vector3(0, 0.95, 0))
	body.guard = 0.0
	body.awake = 0.0
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if is_instance_valid(self) and state == "stone":
			body.set_process(false))          # 숨도 쉬지 않는다


func might() -> float:
	return 3.0


func made_of() -> String:
	return "stone"


func _step(delta: float) -> void:
	match state:
		"stone":
			if _look < 0.0:
				_look = 0.3
				if _gap().length() < 5.5 and _feels(13.0):
					den.stir(self)
		"wake":
			body.awake = smoothstep(0.0, 1.2, _time)
			if _time > 0.7:
				_face(_player.global_position, 1.0 * delta)
				_put(global_position)
			if _time > _until:
				_wait = randf_range(0.2, 1.0)
				_begin("chase")
		"chase": _chase(delta)
		"swing":
			_face(_player.global_position, 0.9 * delta * float(not _struck))
			_put(global_position + _ahead() * 0.8 * delta * float(not _struck))
			if _time > _until:
				if _swing == "chop":
					_tell("stuck", "돌칼이 바닥에 박혔다. 지금이다.")
					_begin("stuck", 1.5)
				else:
					_wait = randf_range(0.7, 1.7)
					_begin("chase")
		"home":
			if _walk(home, WALK * 1.3, delta) or _time > 45.0:
				_yaw = rotate_toward(_yaw, way, 1.4 * delta)
				_put(global_position)
				if absf(angle_difference(_yaw, way)) < 0.03 or _time > 50.0:
					hp = whole
					body.set_process(false)
					_begin("stone")
	body.guard = move_toward(body.guard, float(state in ["chase", "swing", "stuck"]), delta * 1.6)
	if state in ["stone", "home"]:
		body.awake = move_toward(body.awake, 0.0 if state == "stone" else 0.4, delta * 0.7)


func rouse() -> void:
	if state in ["stone", "home"]:
		_learn()
		body.set_process(true)
		_say("husk_wake", 3.0, 0.62)
		_shake(0.006)
		_begin("wake", 1.6 if state == "stone" else 0.3)


func _chase(delta: float) -> void:
	if _is_lost():
		_begin("home")
		return
	var far := _gap().length()
	if far > REACH - 0.45:
		_walk(_player.global_position, WALK * (1.45 if far > 6.0 else 1.0), delta, 1.9)
		if fmod(_time, 0.62) < delta:
			_play(_feet, "husk_step_%d" % randi_range(1, 2) if ResourceLoader.exists("res://beasts/sounds/husk_step_1.ogg") else "hoof_earth_%d" % randi_range(1, 4), 0.0, 0.62)
			_shake(0.003)
	else:
		_speed = 0.0
		_face(_player.global_position, 2.2 * delta)
		_put(global_position)
	if _wait < 0.0 and far < REACH and absf(_off(_player.global_position)) < 0.5 and den.may_strike(self, 1):
		var what: String = "bash" if far < 1.3 and randf() < 0.5 else ["chop", "chop", "sweep", "back"].pick_random()
		_strike(what, LASTS[what])


func _on_struck() -> void:
	if state != "swing":
		return
	if _swing == "chop":
		_say("toad_land", 2.0, 0.7)
		_shake(0.012)
	if _reach(REACH + 0.2, {"chop": 0.40, "bash": 0.5}.get(_swing, 1.0), HURT[_swing]) and _swing == "bash":
		_player.throw_self(_gap().normalized(), 3.0)


func _deep(from: Vector3) -> float:
	if is_open():
		return 1.45
	if is_hunting():
		_tell("hard", "칼이 돌에서 튕긴다. 큰 칼질이 바닥에 박히기를 기다리거나, 세게 밀쳐 비틀거리게 하자.")
	return HARD


func burn(from: Vector3, _fire := true) -> void:
	if state != "dead":
		_tell("burn", "불길이 돌을 핥고 지나간다. 그을릴 뿐이다.")
		cut(from, 0.9 * Foe.burn(self), false)


func _die(from: Vector3) -> void:
	body.set_process(true)
	super(from)
	_shake(0.01)
	_pay({"blue": 1} if randf() < 0.35 else {"scrap": 2}, "갈라진 돌 속에서 ", randi_range(6, 14))
