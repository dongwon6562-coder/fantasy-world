class_name Drowned
extends RiverFoe
## 물에 빠져 죽은 이들. 밤이면 강물에서 걸어 나와 느릿느릿 다가온다. 혼자면 느리지만 여럿이 둘러싸면 붙잡혀 물로 끌려간다.
## 젖어 있어 불이 잘 붙지 않고, 빛을 싫어한다. 날이 밝으면 물로 무너져 내린다.

const WALK := 0.95
const LUNGE := 3.6
const REACH := 1.75
const HURT := {"claw": 0.14, "grab": 0.10}
const WET := 0.45                ## 불에 타는 정도

## deep 물속에 있음, rise 걸어 나옴, shamble 다가옴, claw 할큄, grab 덤벼 붙잡음, hold 붙잡고 있음, flinch, reel, melt 무너짐, dead
var kind := "man"
var dry := false                 ## 물이 아니라 바닥에서 일어난다(도시 밑의 물길)
var body: DrownedBody = _make_body()
var _dazed := 0.0
var _mute := randf_range(2.0, 6.0)
var _gone := 0.0
var _look_ := randf()


func _make_body() -> DrownedBody:
	return DrownedBody.new()


func title() -> String:
	return "drowned"


func _ready() -> void:
	fights = ["rise", "shamble", "claw", "grab", "hold", "flinch", "reel"]
	state = "deep"
	_room = 0.42
	_far = 40.0
	_draft = 1.15
	super()
	body.kind = kind
	body.post = "shield"
	add_child(body)
	body.setup("bandit", "sword", _look_)
	body.struck.connect(_on_struck)
	_capsule(0.28, 1.6, Vector3(0, 0.85, 0))
	_sink(1.0)


func might() -> float:
	return 1.5


func chest() -> Vector3:
	return global_position + Vector3(0, 1.15, 0)


func wind_at() -> Vector3:
	return chest() if visible and state not in ["deep", "dead", "melt"] else Vector3.INF


func is_out() -> bool:
	return state in ["dead", "melt"]


func threat() -> float:
	return 0.0 if _struck else clampf(body.windup() + 0.1, 0.0, 1.0) if state == "claw" else 0.9 if state == "grab" and not _struck else 0.0


var _low := 1.0                  # 물속이나 바닥에 잠긴 정도
var _wakes := 16.0               # 이만큼 다가오면 일어난다

func _sink(much: float) -> void:
	_low = much
	visible = much < 0.99


## 저장고에서는 허리 높이의 돌길을 짚고 올라선다
func _is_shut(far: float) -> bool:
	if not dry:
		return super(far)
	var from := global_position + Vector3(0, 1.35, 0)
	var query := PhysicsRayQueryParameters3D.create(from, from + _ahead() * far)
	query.exclude = [_solid.get_rid(), _player.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _may_stand(to: Vector3) -> bool:
	return absf(_ground(to) - global_position.y) < 1.2 or state == "rise"


func _ground(at: Vector3) -> float:
	var base := Wilds.height(at.x, at.z)
	if dry:
		return maxf((den as RiverFoes).floor_at(Vector3(at.x, RiverLand.CISTERN.y, at.z)), RiverLand.CISTERN.y - 0.55) - 1.95 * _low
	var level := _level(at)
	if level > -INF:
		base = maxf(base, level - _draft)
	return base - 1.95 * _low


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	_wait -= delta
	match state:
		"deep":
			global_position.y = _ground(global_position)
			if _look < 0.0:
				_look = 0.3
				if _gap().length() < _wakes and _feels(26.0):
					den.stir(self)
		"rise": _rise(delta)
		"shamble": _shamble(delta)
		"claw": _claw(delta)
		"grab": _grab(delta)
		"hold": _hold(delta)
		"flinch", "reel":
			_speed = 0.0
			_put(global_position - _gap().normalized() * maxf(0.35 - _time, 0.0) * 4.0 * delta)
			if _time > _until:
				_begin("shamble")
		"melt", "dead": _go(delta)
		_: _more(delta)
	body.guard = move_toward(body.guard, float(state in ["shamble", "claw", "grab", "hold"] and _gap().length() < 5.5), delta * 1.4)
	body.awake = float(not is_out())
	if state not in ["dead", "melt"]:
		body.lean()


func rouse() -> void:
	if state == "deep":
		_learn()
		visible = true
		if not dry and _depth(global_position) > 0.1:
			_splash(Vector3(global_position.x, _level(global_position), global_position.z), 1.2)
		_moan(0.0)
		_begin("rise", 2.4)


func _moan(louder: float) -> void:
	_mute = randf_range(5.0, 12.0)
	_say(["husk_creak_1", "husk_creak_2", "toad_gurgle"].pick_random(), louder - 2.0, 0.62 if kind == "man" else 0.84)


func _rise(delta: float) -> void:
	_sink(1.0 - smoothstep(0.1, 2.1, _time))
	_face(_player.global_position, 1.2 * delta)
	_put(global_position + _ahead() * 0.4 * delta)
	if _time > _until:
		_sink(0.0)
		_wait = randf_range(0.3, 1.5)
		_begin("shamble")


func _hates_day() -> bool:
	return true


func _shamble(delta: float) -> void:
	if _hates_day() and Day.night < 0.35 and not dry:
		_melt()
		return
	if _is_lost():
		_melt()
		return
	_mute -= delta
	if _mute < 0.0 and not _voice.playing:
		_moan(-3.0)
	var gap := _gap()
	var off := absf(_off(_player.global_position))
	var limp := 0.55 + 0.45 * absf(sin(_time * 2.1 + _look_ * 6.0))       # 한쪽 다리를 끈다
	if gap.length() > REACH - 0.35:
		_walk(_player.global_position, WALK * limp * (1.25 if gap.length() > 7.0 else 1.0), delta, 1.7)
	else:
		_speed = 0.0
		_face(_player.global_position, 2.4 * delta)
		_put(global_position)
	if _tries_other(gap.length(), off):
		return
	if _wait > 0.0 or off > 0.6 or absf(_player.global_position.y - global_position.y) > 1.6:
		return
	if gap.length() < REACH + 0.25 and den.may_strike(self, 2):
		body.swing(["chop", "sweep", "back"].pick_random())
		_begin("claw", 1.6)
	elif gap.length() > 2.3 and gap.length() < 4.2 and randf() < delta * 0.9 and den.may_strike(self, 1):
		_moan(3.0)
		_tell("grab", "두 팔을 뻗고 덤벼든다. 붙잡히면 칼을 휘둘러 떨쳐 내자.")
		_begin("grab", 1.15)


## 다른 것(진흙 사람)이 더하는 공격
func _tries_other(_near: float, _turned: float) -> bool:
	return false


func _more(_delta: float) -> void:
	pass


func _claw(delta: float) -> void:
	_face(_player.global_position, 1.0 * delta * float(not _struck))
	_put(global_position + _ahead() * 0.7 * delta * float(not _struck))
	if _time > _until:
		_wait = randf_range(0.8, 2.0)
		_begin("shamble")


func _on_struck() -> void:
	if state != "claw" or _struck:
		return
	_struck = true
	if _gap().length() < REACH + 0.15 and absf(_off(_player.global_position)) < 0.8 and absf(_player.global_position.y - global_position.y) < 1.6:
		_player.wounds.hurt(HURT.claw * randf_range(0.9, 1.1), chest(), title(), self)


func _grab(delta: float) -> void:
	_face(_player.global_position, 1.6 * delta * float(_time < 0.45))
	_speed = LUNGE * smoothstep(0.35, 0.5, _time) * (1.0 - smoothstep(0.85, 1.1, _time))
	_advance(delta)
	if not _struck and _time > 0.45 and _gap().length() < 1.15 and absf(_off(_player.global_position)) < 0.7:
		_struck = true
		_begin("hold", 2.4)
		return
	if _time > _until:
		_begin("reel", 1.3)          # 헛디뎌 비틀거린다


## 붙잡고 물 쪽으로 끌고 간다. 베거나 밀치면 놓친다
func _hold(delta: float) -> void:
	_face(_player.global_position, 5.0 * delta)
	_player.slow(0.22, 0.12)
	var to := (home - global_position) * Vector3(1, 0, 1)
	_put(global_position + to.limit_length(1.0) * 0.5 * delta)
	if _gap().length() > 1.9:
		_begin("shamble")
		return
	if int(_time / 0.8) > int((_time - delta) / 0.8):
		_say("bite", -6.0, 0.8)
		_player.wounds.hurt(HURT.grab, chest(), title(), self)
	if _time > _until:
		_wait = 1.8
		_begin("shamble")


func _melt() -> void:
	_say("toad_pop", -4.0, 0.7)
	_begin("melt")
	_solid.process_mode = Node.PROCESS_MODE_DISABLED


func _go(delta: float) -> void:
	if state == "dead" and _time < 5.0:
		return
	_gone += delta * 0.45
	body.sunk = minf(_gone, 1.0)
	if _gone > 1.05:
		if state == "melt":
			den._out.erase(id)
		queue_free()


# ---------------------------------------------------------------- 맞기
func _hit(from: Vector3, power: float, heavy: bool) -> void:
	_say("husk_hit_%d" % randi_range(1, 2), -2.0, 0.8)
	body.hurt = 1.0
	if state == "deep":
		den.stir(self)
		return
	if state == "rise":
		return
	_dazed += power
	if state == "hold" or heavy or _dazed > whole * 0.3:
		_dazed = 0.0
		body.stagger(from, 1.0)
		_begin("reel", 1.2 if heavy else 0.8)
	else:
		body.stagger(from, 0.5)
		if state != "claw" or randf() < 0.5:
			_begin("flinch", 0.45)


func burn(from: Vector3, _fire := true) -> void:
	if not is_out():
		_tell("wet", "물을 뚝뚝 흘리는 몸에는 불이 잘 붙지 않는다.")
		cut(from, 2.4 * WET * Foe.burn(self), true)


func shoved(from: Vector3, power: float) -> void:
	if state == "deep":
		den.stir(self)
	elif not is_out() and state != "rise":
		body.stagger(from, 1.0)
		_begin("reel", 1.5 * power)


func dazzled(from: Vector3, power: float) -> void:
	if not is_out() and state not in ["deep", "rise"]:
		_tell("light", "빛을 보자 얼굴을 가리고 물러난다.")
		body.stagger(from, 1.0)
		_begin("reel", 2.6 * power)


func parried() -> void:
	body.stagger(_player.global_position, 1.0)
	_begin("reel", 1.9)


func _die(from: Vector3) -> void:
	_sink(0.0)
	body.guard = 0.0
	body.lean()
	body.drop()
	body.body.looking = false
	body.body.fall()
	_say("husk_die", -1.0, 0.8)
	super(from)
	if randf() < 0.75:
		get_tree().create_timer(1.3).timeout.connect(func() -> void:
			if is_instance_valid(self):
				Gear.gain([{"scrap": 1}, {"charm": 1}, {"leather": 1}].pick_random(), "진흙 묻은 주머니에서 ")
				Purse.gain(randi_range(2, 6)))
