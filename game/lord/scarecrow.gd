class_name Scarecrow
extends HollowFoe
## 호박밭의 허수아비. 밤이면 장대에서 내려온다. 보고 있으면 꼼짝하지 않고, 눈을 떼면 그 사이에 다가온다.
## 가까이 붙거나 한 번 맞으면 더는 숨기지 않고 쇠스랑으로 찌른다. 짚이라 불에 아주 약하다.

const DART := 5.6                ## 안 볼 때 다가오는 빠르기
const WALK := 1.7
const REACH := 2.45
const HURT := {"stab": 0.16, "jab": 0.10, "sweep": 0.13}
const LASTS := {"stab": 1.3, "jab": 0.9, "sweep": 1.55}

## still 장대에 매달린 척, creep 눈을 뗀 사이에 다가옴, chase 드러내고 다가옴, swing 찌름, flinch, reel, home 돌아감, dead
var _seen := true
var _burnt := 0.0


func _ready() -> void:
	kind = "scarecrow"
	fights = ["creep", "chase", "swing", "flinch", "reel"]
	state = "still"
	_room = 0.42
	_far = 62.0
	super()
	_raise_body()
	_capsule(0.28, 1.6, Vector3(0, 0.85, 0))
	body.awake = 0.25


func might() -> float:
	return 1.3


func made_of() -> String:
	return "wood"


## 사람의 눈에 들어와 있는가
func _is_watched() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return true
	var to := chest() - camera.global_position
	return -camera.global_basis.z.dot(to.normalized()) > 0.62


func _step(delta: float) -> void:
	match state:
		"still":
			if _look < 0.0:
				_look = 0.3
				if Day.night > 0.5 and _feels(24.0):
					den.stir(self)
		"creep": _creep(delta)
		"chase": _chase(delta)
		"swing":
			_face(_player.global_position, 1.3 * delta * float(not _struck))
			if _swing == "stab":
				_put(global_position + _ahead() * 1.2 * delta * float(not _struck))
			if _time > _until:
				_wait = randf_range(1.1, 2.3)
				_begin("chase")
		"home":
			if _walk(home, 2.4, delta) or _time > 25.0:
				_yaw = way
				hp = whole
				_begin("still")
	var moving := state in ["chase", "swing", "flinch", "reel", "home", "dead"] or not _seen
	body.set_process(moving or body.shaken > 0.0 or _time < 0.3)
	body.guard = move_toward(body.guard, float(state in ["chase", "swing", "creep"]), delta * 3.0)
	body.awake = move_toward(body.awake, 0.25 if state in ["still", "home"] else 1.0, delta * 0.8)


func rouse() -> void:
	if state in ["still", "home"]:
		_learn()
		_wait = randf_range(0.0, 2.0)
		_begin("creep")


func _creep(delta: float) -> void:
	if _is_lost() or Day.night < 0.35:
		_begin("home")
		return
	var was := _seen
	_seen = _is_watched()
	if _seen:
		if not was and _gap().length() < 16.0:
			_say("husk_creak_%d" % randi_range(1, 2), -4.0, 1.3)
			_tell("freeze", "허수아비가 아까보다 가까이 있다. 보고 있으면 움직이지 않는다.")
		_speed = 0.0
		if _gap().length() < 2.6:
			_reveal()
		return
	if _wait > 0.0:
		return
	if _gap().length() > 2.3:
		_walk(_player.global_position, DART, delta, 9.0)
		if fmod(_time, 0.42) < delta:
			_play(_feet, "husk_creak_%d" % randi_range(1, 2), -9.0, 1.7)
	else:
		_reveal()


## 더는 숨기지 않는다
func _reveal() -> void:
	_say("husk_wake", 1.0, 1.35)
	_wait = 0.35
	_begin("chase")


func _chase(delta: float) -> void:
	if _is_lost() or Day.night < 0.35:
		_begin("home")
		return
	var far := _gap().length()
	if far > 9.0 and _time > 1.5:          # 멀어지면 다시 눈을 떼기를 기다린다
		_begin("creep")
		return
	if far > REACH - 0.5:
		_walk(_player.global_position, WALK * (1.3 if far > 4.0 else 1.0), delta, 3.4)
	else:
		_speed = 0.0
		_face(_player.global_position, 3.4 * delta)
		_put(global_position)
	if _wait < 0.0 and far < REACH and absf(_off(_player.global_position)) < 0.5 and den.may_strike(self, 2):
		var what: String = ["stab", "jab", "sweep"].pick_random()
		_strike(what, LASTS[what])


func _on_struck() -> void:
	if state == "swing":
		_reach(REACH + 0.25, 0.95 if _swing == "sweep" else 0.42, HURT[_swing])


func _hit(from: Vector3, power: float, heavy: bool) -> void:
	if state in ["still", "creep", "home"]:
		den.stir(self)
		_reveal()
	super(from, power, heavy)


## 짚은 단번에 타오른다
func burn(from: Vector3, _fire := true) -> void:
	if state == "dead":
		return
	_tell("burn", "짚에 불이 옮겨붙는다!")
	cut(from, 2.4 * 2.3 * Foe.burn(self), true)


func _die(from: Vector3) -> void:
	body.set_process(true)
	super(from)
	if randf() < 0.8:
		_pay([{"scrap": 1}, {"charm": 1}, {"scrap": 2}].pick_random(), "짚 속에 누가 숨겨 둔 주머니가 있다. ", randi_range(2, 7))
