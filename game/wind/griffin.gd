class_name Griffin
extends WoodFoe
## 날개 벼랑 위의 둥지를 지키는 그리핀. 낮에는 둥지 위를 돌고 밤에는 둥지 곁에 선다. 둥지에 다가오는 사람만 쫓아낸다.
## 하늘에서 두 번 내리꽂은 다음 내려앉아 부리와 앞발로 싸운다. 내리꽂을 때 방패로 쳐 내거나 바람을 맞히면 바닥에 구른다.

const NEST := Vector2(-758, 2598)
const ROUND := 34.0
const HIGH := 26.0
const ARENA := 58.0              ## 둥지에서 이 안에 있는 사람을 쫓는다
const WARY := 27.0               ## 이 안에 들어오면 울어서 겁을 준다
const DIVE := 19.0
const AIM := 1.0
const STUN := 3.8
const LIFTS := [0.66, 0.33]      ## 몸이 이만큼 남을 때마다 다시 날아오른다
const HURT := {"dive": 0.30, "peck": 0.24, "swipe": 0.22, "rush": 0.28}
## 땅에서 하는 공격: [다 걸리는 시간, 맞는 때, 닿는 거리, 반 너비]
const SWINGS := {"peck": [0.95, 0.48, 3.5, 0.5], "swipe": [0.95, 0.52, 3.7, 0.95], "gust": [2.1, 0.6, 9.5, 0.8]}
const FLYING := ["circle", "warn", "wheel", "aim", "dive", "climb", "land", "rise"]

## perch 둥지에 섬, circle 돎, warn 겁줌, wheel 사람 둘레를 돎, aim 겨눔, dive 내리꽂음, climb 솟음, land 내려앉음,
## stalk 걸어 다가옴, peck swipe gust rush 땅의 공격, daze 휘청임, stun 처박힘, rise 날아오름, dead
var _body := GriffinBody.new()
var _wings := AudioStreamPlayer3D.new()
var _shape: CollisionShape3D
var _mark := Vector3.ZERO
var _from := Vector3.ZERO
var _gone := 0.0
var _passes := 0
var _risen := 0
var _grounded := 0.0
var _strain := 0.0
var _again := 0                  # 이어서 더 칠 수


func title() -> String:
	return "griffin"


func _ready() -> void:
	fights = ["wheel", "aim", "dive", "climb", "land", "stalk", "peck", "swipe", "gust", "rush", "daze", "stun", "rise"]
	_room = 1.0
	super()
	_body.set_process(false)
	add_child(_body)
	_body.flapped.connect(_on_flap)
	_body.stepped.connect(_on_step)
	_capsule(0.62, 3.0, Vector3(0, 1.45, 0), true)
	_shape = _solid.get_child(0)
	_wings.unit_size = 8.0
	_wings.max_distance = 110.0
	_wings.bus = "Outside"
	add_child(_wings)
	_voice.unit_size = 15.0
	_voice.max_distance = 280.0
	_voice.position.y = 2.2
	_go_home()


func _go_home() -> void:
	hp = whole
	_risen = 0
	_passes = 0
	if Day.night > 0.6:
		global_position = _perch()
		_body.spread = 0.0
		_start("perch")
	else:
		var a := randf() * TAU
		global_position = Vector3(NEST.x + sin(a) * ROUND, home.y + HIGH, NEST.y + cos(a) * ROUND)
		_yaw = a + PI / 2
		_speed = 9.0
		_body.spread = 1.0
		_body.air = 1.0
		_start("circle")


func _perch() -> Vector3:
	var at := Vector3(NEST.x + 1.5, home.y, NEST.y + 7.5)
	return Vector3(at.x, _ground(at), at.z)


func _start(next: String, until := 0.0) -> void:
	_begin(next, until)
	_shape.set_deferred("disabled", is_flying() or next == "dead")


func is_flying() -> bool:
	return state in FLYING


func might() -> float:
	return 2.7


func girth() -> float:
	return 1.0


func chest() -> Vector3:
	if state == "dead":
		return to_global(Vector3(0, 0.6, 0))
	var tail := to_global(Vector3(0, 1.45, -1.3))
	var head := to_global(Vector3(0, 1.9, 1.3))
	return Geometry3D.get_closest_point_to_segment(_player.eye_position(), tail, head) if _player != null else to_global(Vector3(0, 1.5, 0))


func threat() -> float:
	if state == "dive":
		return clampf(1.0 - (_gap3().length() - 1.5) / 9.0, 0.0, 1.0) if not _struck else 0.0
	if state == "rush":
		return clampf(1.0 - (_gap().length() - 1.5) / 6.0, 0.0, 1.0) if not _struck else 0.0
	if state in ["peck", "swipe"]:
		return smoothstep(0.1, SWINGS[state][1], _time) if not _struck and _gap().length() < SWINGS[state][2] + 1.0 else 0.0
	return 0.0


func is_open() -> bool:
	return state in ["daze", "stun"]


func _gap3() -> Vector3:
	return _player.global_position - global_position


func _is_prey() -> bool:
	var at := _player.global_position
	return Vector2(at.x - NEST.x, at.z - NEST.y).length() < ARENA and not _player.wounds.fallen and Indoors.now() == "" and _player.visible


func _nears() -> bool:
	var at := _player.global_position
	return _is_prey() and Vector2(at.x - NEST.x, at.z - NEST.y).length() < WARY and at.y > home.y - 14.0


func rouse() -> void:
	if state in ["circle", "perch", "warn"]:
		_passes = 0
		_say("wyvern_shriek", 7.0, 1.28)
		if state == "perch":
			_start("rise")
		else:
			_start_wheel()


func hear(_at: Vector3, _loud: float) -> void:
	pass


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var away := _gap3().length()
	if state == "dead" and _time > 4.0:
		_time += delta
		return
	if away > 120.0 and Engine.get_process_frames() % 2 == 0:
		return
	if away > 120.0:
		delta *= 2.0
	_time += delta
	_look -= delta
	_wait -= delta
	_strain = maxf(_strain - delta * 0.7, 0.0)
	_body.scorch = move_toward(_body.scorch, 0.0, delta * 0.3)
	_ease(delta)
	match state:
		"perch": _perched(delta)
		"circle": _circle(delta)
		"warn": _warn(delta)
		"wheel": _wheel(delta)
		"aim": _aim(delta)
		"dive": _dive(delta)
		"climb": _climb(delta)
		"land": _land(delta)
		"stalk": _stalk(delta)
		"peck", "swipe", "gust": _swinging(delta)
		"rush": _rush(delta)
		"daze": _daze(delta)
		"stun": _stun(delta)
		"rise": _rise(delta)
		"dead": _dead(delta)
	rotation = Vector3(0, _yaw, 0)
	_body.speed = 0.0 if is_flying() else maxf(_speed, 0.0)
	_body.move(delta)


## 상태마다 몸이 되어 갈 모습
func _ease(delta: float) -> void:
	var b := _body
	var up := is_flying() and not (state == "land" and _gap_to_mark() < 1.2)
	for part: Array in [["spread", up or state == "gust" or state == "warn" or state == "stalk" and _time < 0.6, 2.4], ["air", up and not (state == "rise" and _time < 0.5), 2.6],
			["tuck", 0.45 if state == "aim" else 0.8 if state == "dive" and _gone < _from.distance_to(_mark) * 0.72 else 0.0, 4.0],
			["claw", 0.4 if state == "aim" else 1.0 if state == "dive" and _gone > _from.distance_to(_mark) * 0.5 or state == "land" else 0.0, 4.5],
			["growl", state in ["warn", "aim", "gust", "daze"] or state == "stalk" and fmod(_time, 2.6) < 0.8, 4.0], ["hoist", 0.7 if state == "warn" and _time < 1.6 or state == "gust" and _time < 0.6 else 0.0, 3.0],
			["ram", 0.6 if state == "rush" else 0.0, 3.0], ["fallen", (1.0 if state == "dead" else 0.75) if state == "dead" or state == "stun" and _time < STUN - 0.9 else 0.0, 2.6]]:
		b.set(part[0], move_toward(b.get(part[0]), float(part[1]), delta * part[2]))
	if not is_flying():
		b.bank = move_toward(b.bank, 0.0, delta * 3.0)
		b.climb = move_toward(b.climb, 0.0, delta * 3.0)
		b.flap = move_toward(b.flap, 1.0 if state == "gust" and _time > 0.3 and _time < 1.6 else 0.0, delta * 4.0)
		b.beat = 0.5
	else:
		b.beat = 0.62 if state in ["climb", "rise", "land"] else 0.95
	if state != "peck":
		b.peck = move_toward(b.peck, 0.0, delta * 4.0)
	if state != "swipe":
		b.swipe = move_toward(b.swipe, 0.0, delta * 4.0)
	var gaze := Vector2.ZERO
	if is_hunting() or state == "warn":
		gaze = Vector2(clampf(_off(_player.global_position), -1.1, 1.1), -0.4 if is_flying() else 0.0)
	elif state == "perch":
		gaze = Vector2(sin(_time * 0.35) * 0.9, 0.1)
	b.gaze = b.gaze.lerp(gaze, 1.0 - exp(-5.0 * delta))


func _gap_to_mark() -> float:
	return (global_position - _mark).length()


# ---------------------------------------------------------------- 둥지와 하늘
func _perched(delta: float) -> void:
	_speed = 0.0
	_face(Vector3(NEST.x + 1.5, 0, NEST.y + 40.0), 0.6 * delta)
	if _look < 0.0:
		_look = 0.3
		var quiet: bool = Vector2(_player.velocity.x, _player.velocity.z).length() < 1.9
		if _nears() and _gap().length() < (8.0 if quiet else 20.0):
			_tell("wake", "둥지 곁에 서 있던 것이 고개를 돌렸다.")
			den.stir(self)
		elif Day.night < 0.35 and _time > 3.0:
			_start("rise")


func _circle(delta: float) -> void:
	var out := Vector2(global_position.x - NEST.x, global_position.z - NEST.y)
	var angle := atan2(out.x, out.y) + 0.55
	_fly_to(Vector3(NEST.x + sin(angle) * ROUND, home.y + HIGH + sin(_time * 0.3) * 5.0, NEST.y + cos(angle) * ROUND), 9.0, 0.7, delta)
	_glide(delta, 0.3)
	if _look > 0.0:
		return
	_look = 0.3
	if _nears():
		_say("wyvern_roar", 8.0, 1.45)
		_tell("warn", "머리 위로 날개 그림자가 지나갔다. 둥지에서 물러나라는 것 같다.")
		_start("warn", 4.2)
	elif Day.night > 0.7 and _time > 6.0:
		_mark = _perch()
		_start("land")


## 둥지 위에서 울며 겁을 준다. 물러나면 쫓지 않는다
func _warn(delta: float) -> void:
	_orbit(delta, 15.0, 11.0, 10.0)
	if _time > _until:
		if _nears():
			den.stir(self)
		else:
			_start("circle")


func _start_wheel() -> void:
	_side = 1.0 if randf() < 0.5 else -1.0
	_start("wheel", randf_range(1.5, 3.0))


func _wheel(delta: float) -> void:
	_orbit(delta, 17.0, 9.5, 12.0)
	if not _is_prey():
		if _time > 3.0:
			if _player.wounds.fallen or _time > 12.0:
				hp = whole
				_risen = 0
			_start("circle")
		return
	var away := _gap().length()
	if _time > _until and away > 10.0 and away < 25.0 or _time > 9.0 and away < 30.0:
		if _passes >= 2:
			var at := _landing()
			if at.is_finite():
				_mark = at
				_start("land")
				return
		_say("wyvern_shriek", 8.0, 1.35)
		_tell("dive", "날개를 접는다. 내리꽂을 참이다! 옆으로 비키거나 방패를 세우자.")
		_start("aim")


func _aim(delta: float) -> void:
	_face(_player.global_position, 4.0 * delta)
	_body.flap = move_toward(_body.flap, 0.5, delta * 2.0)
	_speed = move_toward(_speed, 2.0, delta * 16.0)
	global_position += _ahead() * _speed * delta + Vector3(0, 1.5 * delta, 0)
	if _time > AIM:
		_mark = _player.global_position + _player.velocity * Vector3(0.30, 0, 0.30)
		_from = global_position
		_gone = 0.0
		_passes += 1
		_play(_wings, "wyvern_dive", 6.0, 1.15)
		_start("dive")


func _dive(delta: float) -> void:
	var way := _mark + Vector3(0, 0.1, 0) - _from
	var long := maxf(way.length(), 1.0)
	_speed = move_toward(_speed, DIVE, delta * 46.0)
	_gone += _speed * delta
	var along := _gone / long
	_yaw = lerp_angle(_yaw, atan2(way.x, way.z), 1.0 - exp(-9.0 * delta))
	var at := _from + way * along
	if along > 1.0:
		at.y = _mark.y + 0.1 + (along - 1.0) * long * 0.6
	at.y = maxf(at.y, _ground(at) + 0.1)
	global_position = at
	_body.flap = move_toward(_body.flap, 0.0, delta * 3.0)
	_body.climb = lerpf(_body.climb, -0.6 if along < 0.8 else 0.3, 1.0 - exp(-6.0 * delta))
	if not _struck and (_player.global_position + Vector3(0, 0.9, 0)).distance_to(at + Vector3(0, 1.1, 0) + _ahead() * 0.5) < 1.85:
		_struck = true
		_player.wounds.hurt(HURT.dive, at + Vector3(0, 1.2, 0) - _ahead() * 1.5, "griffin", self)
		_player.quake(0.05)
		if state == "dive":
			_player.throw_self(_ahead(), 5.0)
	if state == "dive" and along > 1.0 + 8.0 / long:
		_start("climb")


func _climb(delta: float) -> void:
	_fly_to(global_position + _ahead() * 12.0 + Vector3(0, 9.0, 0), 12.5, 1.0, delta)
	_glide(delta, 1.0)
	if _time > 1.0:
		_start_wheel()


## 사람 곁에서 내려앉을 만큼 고른 데를 찾는다
func _landing() -> Vector3:
	var best := Vector3.INF
	var least := 1.3
	for i in 12:
		var a := TAU * i / 12.0
		var at := _player.global_position + Vector3(sin(a), 0, cos(a)) * 6.5
		at.y = _ground(at + Vector3(0, 2.0, 0))
		var rough := absf(at.y - _player.global_position.y) * 0.5
		for to: Vector3 in [Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0), Vector3(0, 0, 1.6), Vector3(0, 0, -1.6)]:
			rough = maxf(rough, absf(_ground(at + to + Vector3(0, 2.0, 0)) - at.y))
		if rough < least:
			least = rough
			best = at
	return best


func _land(delta: float) -> void:
	var flat := Vector2(global_position.x - _mark.x, global_position.z - _mark.z).length()
	if flat > 5.0 and _time < 7.0:
		_fly_to(_mark + Vector3(0, 5.5, 0), 10.0, 2.4, delta)
		_glide(delta, 1.0)
		return
	var hunting := _passes > 0
	if hunting:
		_face(_player.global_position, 2.6 * delta)
	_speed = 0.0
	var gap := _mark - global_position
	global_position += gap.limit_length(minf(maxf(gap.length() * 2.3, 1.6), 8.0) * delta)
	_body.flap = move_toward(_body.flap, 1.0, delta * 3.0)
	_body.bank = move_toward(_body.bank, 0.0, delta * 2.0)
	_body.climb = move_toward(_body.climb, 0.35, delta * 2.0)
	if gap.length() < 0.1:
		_passes = 0
		_grounded = 0.0
		_play(_feet, "wyvern_land", 4.0, 1.2)
		if hunting:
			_shake(0.04)
			_tell("land", "내려앉았다. 이제 칼이 닿는다. 앞발이 들리면 물러서자.")
			_start("stalk", 0.5)
		else:
			_start("perch")


func _rise(delta: float) -> void:
	_body.flap = move_toward(_body.flap, 1.0, delta * 3.5)
	_speed = move_toward(_speed, 5.0 if _time > 0.6 else 0.0, delta * 6.0)
	global_position += _ahead() * _speed * delta + Vector3(0, 7.0 * smoothstep(0.2, 0.9, _time), 0) * delta
	if _time > 1.6:
		_passes = 0
		if _is_prey() and den.is_hunting() and hp < whole or _nears():
			_start_wheel()
		else:
			_start("circle")


func _orbit(delta: float, wide: float, high: float, speed: float) -> void:
	var out := -_gap()
	var angle := atan2(out.x, out.z) + _side * 0.6
	var goal := _player.global_position + Vector3(sin(angle), 0, cos(angle)) * wide
	goal.y = _player.global_position.y + high
	_fly_to(goal, speed, 1.9, delta)
	_glide(delta, 0.8)


func _fly_to(goal: Vector3, speed: float, nimble: float, delta: float) -> void:
	var turned := clampf(_off(goal), -nimble * delta, nimble * delta)
	_yaw = wrapf(_yaw + turned, -PI, PI)
	_speed = move_toward(_speed, speed, delta * 7.0)
	var rise := clampf((goal.y - global_position.y) * 0.8, -6.5, 6.0)
	var at := global_position + _ahead() * _speed * delta + Vector3(0, rise * delta, 0)
	at.y = maxf(at.y, _ground(at) + 1.8)
	global_position = at
	_body.bank = lerpf(_body.bank, -clampf(turned / delta, -1.6, 1.6) * 0.42, 1.0 - exp(-3.0 * delta))
	_body.climb = lerpf(_body.climb, clampf(rise / maxf(_speed, 4.0), -0.5, 0.5), 1.0 - exp(-3.0 * delta))


func _glide(delta: float, much: float) -> void:
	var beat := smoothstep(0.35 - much, 0.65 - much, 0.5 + 0.5 * sin(_time * 0.9)) if much < 0.9 else 1.0
	_body.flap = move_toward(_body.flap, maxf(beat, clampf(_body.climb * 3.0, 0.0, 1.0)), delta * 1.5)


# ---------------------------------------------------------------- 땅
func _stalk(delta: float) -> void:
	_grounded += delta
	var gap := _gap3()
	var away := _gap().length()
	_face(_player.global_position, 2.3 * delta)
	var off := absf(_off(_player.global_position))
	_speed = move_toward(_speed, 0.0 if away < 2.9 or off > 1.0 else 1.7 if away < 6.0 else 3.4, delta * 6.0)
	_step(delta)
	var sore: bool = _risen < LIFTS.size() and hp < whole * LIFTS[_risen]
	if sore:
		_risen += 1
	if sore or not _is_prey() and _time > 1.0 or _grounded > 18.0 or away > 15.0 or absf(gap.y) > 3.5:
		_say("wyvern_growl_2", 3.0, 1.35)
		_start("rise")
	elif _time > _until:
		if away < 3.6 and off < 0.9:
			_again = 1 if _risen > 0 or hp < whole * 0.8 else 0
			_swing("swipe" if off > 0.4 or randf() < 0.55 else "peck")
		elif away > 5.5 and away < 11.0 and off < 0.4 and _risen > 0:
			_say("wyvern_growl_1", 5.0, 1.3)
			_tell("rush", "몸을 낮춘다. 달려든다!")
			_start("rush")
		elif away > 3.6 and away < 9.0 and off < 0.5 and randf() < 0.9 * delta:
			_swing("gust")


func _swing(what: String) -> void:
	_speed = 0.0
	_side = 1.0 if randf() < 0.5 else -1.0
	_say("wyvern_growl_%d" % randi_range(1, 2) if what != "gust" else "wyvern_shriek", 3.0, 1.3)
	_start(what)


func _swinging(delta: float) -> void:
	var all: Array = SWINGS[state]
	_face(_player.global_position, (2.6 if _time < all[1] * 0.75 else 0.3) * delta)
	_speed = 2.2 if state != "gust" and _time > all[1] * 0.5 and _time < all[1] and _gap().length() > 2.4 else 0.0
	_step(delta)
	if state == "peck":
		_body.peck = clampf(_time / all[0], 0.0, 1.0)
	elif state == "swipe":
		_body.swipe = clampf(_time / all[0], 0.0, 1.0) * _side
	elif _time > all[1] and _time < 1.6 and Gale.here != null and _gap().length() < all[2] and absf(_off(_player.global_position)) < all[3]:
		Gale.here.shove(_gap().normalized() * 3.0)
	if not _struck and _time > all[1]:
		_struck = true
		if state != "gust":
			_play(_feet, "gaunt_leap", -3.0, 0.9)
		if state != "gust" and _gap().length() < all[2] and absf(_off(_player.global_position)) < all[3] and absf(_gap3().y) < 2.4:
			_player.wounds.hurt(HURT[state] * randf_range(0.9, 1.1), to_global(Vector3(0, 1.4, 1.5)), "griffin", self)
			if not state in SWINGS:        # 방패로 쳐 냈다
				return
	if _time > all[0]:
		_body.peck = 0.0
		_body.swipe = 0.0
		if _again > 0 and _gap().length() < 4.2 and state != "gust":
			_again -= 1
			var last := _side
			_swing("swipe" if state == "peck" or randf() < 0.6 else "peck")
			_side = -last
			return
		_start("stalk", randf_range(0.6, 1.5))


## 날개를 반쯤 펴고 달려든다. 비키면 지나쳐 간다
func _rush(delta: float) -> void:
	if _time < 0.55:
		_speed = 0.0
		_face(_player.global_position, 4.0 * delta)
		return
	_speed = move_toward(_speed, 9.5, delta * 26.0)
	_face(_player.global_position, 0.7 * delta)
	var before := global_position
	_step(delta)
	if not _struck and _gap().length() < 2.5 and absf(_off(_player.global_position)) < 0.8 and absf(_gap3().y) < 2.2:
		_struck = true
		_player.wounds.hurt(HURT.rush, to_global(Vector3(0, 1.3, 1.0)), "griffin", self)
		if state != "rush":
			return
		_player.throw_self(_ahead(), 4.5)
	if _time > 1.75 or before.distance_to(global_position) < 0.5 * _speed * delta and _time > 0.8:
		_start("stalk", 1.2)


func _step(delta: float) -> void:
	if _speed <= 0.0:
		return
	var at := global_position + _ahead() * _speed * delta
	var low := _ground(at)
	if low - global_position.y > 1.0 or global_position.y - low > 1.6 or _gap().length() < 1.35 and _gap().dot(_ahead()) > 0.0 and absf(_gap3().y) < 1.8:
		return
	at.y = move_toward(global_position.y, low, delta * 7.0)
	global_position = at


func _daze(delta: float) -> void:
	_speed = 0.0
	_body.gaze = _body.gaze.lerp(Vector2(sin(_time * 3.0) * 0.6, -0.4), 1.0 - exp(-6.0 * delta))
	if _time > _until:
		_start("stalk", 0.4)


func _stun(delta: float) -> void:
	_fall(delta)
	if _time > STUN:
		_strain = 0.0
		_grounded = 4.0
		_say("wyvern_growl_1", 4.0, 1.3)
		_start("stalk", 0.5)


func _dead(delta: float) -> void:
	_fall(delta)
	_body.flap = move_toward(_body.flap, 0.0, delta * 2.0)


## 힘을 잃고 떨어져 미끄러진다
func _fall(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 12.0)
	var at := global_position + _ahead() * _speed * delta
	var low := _ground(at)
	if at.y - low > 0.25:
		_time = minf(_time, 0.25)
	at.y = maxf(move_toward(at.y, low, delta * 15.0), low)
	global_position = at


func _ground(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, at.y + 4.0, at.z), Vector3(at.x, at.y - 70.0, at.z), 1)
	query.exclude = [_solid.get_rid(), _player.get_rid()] if _player != null else [_solid.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query) if _player == null or _gap().length() < 90.0 else {}
	return maxf(hit.position.y, Wilds.height(at.x, at.z)) if hit else Wilds.height(at.x, at.z)


# ---------------------------------------------------------------- 맞기
func _deep(_from: Vector3) -> float:
	return 1.4 if is_open() else 1.0


func _hit(_from: Vector3, power: float, heavy: bool) -> void:
	_say("wyvern_hurt_%d" % randi_range(1, 2), 3.0, 1.35)
	if state in ["circle", "warn", "perch"]:
		_mark = Vector3.ZERO
		den.stir(self)
		return
	if not is_open():
		_strain += power * (1.5 if heavy else 1.0)
	if state in ["aim", "dive"] and (heavy or power > 2.2):
		_crash()
	elif not is_flying() and not is_open() and _strain > 9.0:
		_reel(1.4)


func burn(from: Vector3, fire := true) -> void:
	_body.scorch = 1.0
	super(from, fire)


func _crash() -> void:
	_play(_feet, "wyvern_land", 8.0, 1.1)
	_shake(0.08)
	_speed = minf(_speed, 8.0)
	_tell("crash", "바닥에 처박혔다! 일어나기 전에 베자.")
	_start("stun")


func _reel(time: float) -> void:
	_strain = 0.0
	_start("daze", time)


func parried() -> void:
	if state == "dive":
		_crash()
	elif not is_flying() and state != "stun":
		_reel(1.8)


func blow(_from_: Vector3, power: float) -> void:
	if state in ["aim", "dive"]:
		_crash()
	elif is_flying():
		global_position -= _gap().normalized() * 1.5 * power
		if not is_hunting():
			den.stir(self)
	else:
		shoved(_from_, power)


func shoved(_from_: Vector3, power: float) -> void:
	_strain += 1.6 * power
	if state in ["peck", "swipe"] and not _struck:
		_reel(1.1 * power)
	elif state == "perch":
		den.stir(self)


func dazzled(_from_: Vector3, power: float) -> void:
	if state == "dive":
		_crash()
	elif not is_flying() and not state in ["stun", "dead"]:
		_reel(1.8 * power)


func doomed() -> bool:
	return super() and not is_flying()


func _die(from: Vector3) -> void:
	_say("wyvern_die", 7.0, 1.3)
	super(from)
	_shape.set_deferred("disabled", true)
	get_tree().call_group("notice", "tell", "그리핀이 쓰러졌다. 둥지 위의 하늘이 비었다.")
	_leave_spot(Vector3(0, 0.7, 0.4), 3.6, "깃과 발톱 거두기", "가장 긴 날개깃 몇 대를 거두었다. 깃 하나가 팔보다 길다.", {"griffinfeather": 5})


# ---------------------------------------------------------------- 소리
func _on_flap() -> void:
	if state in ["aim", "dive"]:
		return
	_play(_wings, "wyvern_flap_%d" % randi_range(1, 3), -2.0 if state != "gust" else 4.0, 1.2)


func _on_step(_at: Vector3) -> void:
	_play(_feet, "wyvern_step_%d" % randi_range(1, 2), -5.0, 1.25)
