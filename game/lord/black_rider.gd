class_name BlackRider
extends HollowFoe
## 옛 성의 마당을 지키는 검은 기수. 처음에는 불타는 말을 타고 마당을 돌다가 창을 눕혀 달려든다. 말이 지나간 자리에는 불이 남는다.
## 말이 쓰러지면 걸어 나와 두 손 검으로 싸운다. 칼을 내리찍으면 불길이 땅을 따라 한 줄로 뻗는다.

const CENTRE := Vector2(-3867, 1420)
const YARD := 27.0
const OUT := 37.0
const MOUNTED := 0.52            ## 이만큼 남으면 말이 쓰러진다
const CANTER := 5.4
const GALLOP := 11.5
const WIND := 0.9
const LANE := [11.0, 34.0]
const LANCE := 4.0
const WALK := 1.75
const REACH := 2.95
const HURT := {"lance": 0.46, "chop": 0.36, "sweep": 0.30, "back": 0.26, "leap": 0.42, "stab": 0.32, "wave": 0.26}
const LASTS := {"chop": 1.95, "sweep": 1.7, "back": 1.45, "leap": 2.5, "stab": 1.65}

## still 서 있음, wake 깨어남, [말 위] ride, wind, charge, slow, reel, fall 말이 쓰러짐, [땅] rise, chase, swing, wave, flinch, reel, home, dead
var horse: NightmareBody
var _aim := Vector3.FORWARD
var _away := 0.0
var _hot := 0.0
var _trail := Vector3.INF
var _rage := false
var _shape_: CollisionShape3D


func _ready() -> void:
	kind = "blackrider"
	fights = ["wake", "ride", "wind", "charge", "slow", "reel", "fall", "rise", "chase", "swing", "wave", "flinch"]
	state = "still"
	_room = 0.95
	_far = 90.0
	_tough = 0.16
	super()
	_raise_body()
	body.visible = false
	body.process_mode = Node.PROCESS_MODE_DISABLED
	horse = NightmareBody.new()
	add_child(horse)
	horse.stepped.connect(_on_step)
	horse.awake = 0.0
	_capsule(0.44, 2.4, Vector3(0, 1.1, 0), true)


func might() -> float:
	return 3.4


func made_of() -> String:
	return "iron"


func girth() -> float:
	return 0.95 if horse != null else 0.5


func chest() -> Vector3:
	return global_position + Vector3(0, 1.4 if horse != null else 1.25, 0)


func threat() -> float:
	if state == "charge":
		return clampf(1.0 - (_gap().length() - LANCE) / 7.0, 0.0, 1.0) if not _struck else 0.0
	return super()


func is_open() -> bool:
	return state in ["reel", "slow", "stuck"]


func doomed() -> bool:
	return horse == null and super()


func _is_gone_out() -> bool:
	return _player.wounds.fallen or Vector2(_player.global_position.x, _player.global_position.z).distance_to(CENTRE) > OUT or Indoors.now() != ""


func _may_stand(to: Vector3) -> bool:
	return Vector2(to.x, to.z).distance_to(CENTRE) < YARD and absf(_ground(to) - global_position.y) < 0.9


func _process(delta: float) -> void:
	super(delta)
	if _player == null or state == "dead":
		return
	delta = minf(delta, 0.05)
	if is_hunting():
		_away = _away + delta if _is_gone_out() else 0.0
		if _away > 4.0:
			_begin("home")
	if horse != null:
		horse.speed = _speed
		horse.couch = move_toward(horse.couch, float(state in ["wind", "charge"]), delta * 2.6)
		horse.aim = clampf((2.1 + global_position.y - _player.global_position.y - 1.2) / maxf(_gap().length(), 3.0), -0.1, 0.4)
		horse.hurt = maxf(horse.hurt, body.hurt)
		body.hurt = 0.0
	elif state != "dead":
		body.guard = move_toward(body.guard, float(state in ["chase", "swing", "wave"]), delta * 2.0)


func _step(delta: float) -> void:
	match state:
		"still":
			if _look < 0.0:
				_look = 0.25
				if not _is_gone_out() and Vector2(_player.global_position.x, _player.global_position.z).distance_to(CENTRE) < YARD + 1.0 and _gap().length() < 46.0:
					den.stir(self)
		"wake":
			horse.awake = smoothstep(0.2, 1.4, _time)
			_speed = 0.0
			_face(_player.global_position, 0.9 * delta)
			_put(global_position)
			if _time > _until:
				_begin("ride")
		"ride": _ride(delta)
		"wind":
			_speed = move_toward(_speed, 0.0, delta * 8.0)
			_face(_player.global_position, 2.4 * delta)
			_advance(delta)
			if _time > WIND:
				_aim = _gap().normalized()
				_trail = global_position
				_say("wyvern_shriek", -2.0, 0.62)
				_begin("charge", 3.8)
		"charge": _charge(delta)
		"slow":
			_speed = move_toward(_speed, CANTER * 0.8, delta * 7.0)
			_turn_from_wall(delta)
			_advance(delta)
			if _time > _until:
				_side = 1.0 if randf() < 0.5 else -1.0
				_begin("ride")
		"fall":
			horse.fallen = move_toward(horse.fallen, 1.0, delta * 1.5)
			horse.sunk = move_toward(horse.sunk, 1.0, delta * 0.42) if _time > 0.9 else 0.0
			if _time > _until:
				_dismount()
		"rise":
			body.sunk = 1.0 - smoothstep(0.1, 1.5, _time)
			body.awake = 1.0
			_face(_player.global_position, 1.4 * delta)
			_put(global_position)
			if _time > _until:
				body.sunk = 0.0
				_wait = 0.6
				_begin("chase")
		"chase": _chase(delta)
		"swing": _swinging(delta)
		"wave":
			_face(_player.global_position, 1.6 * delta * float(not _struck))
			if _time > _until:
				_wait = randf_range(0.8, 1.5)
				_begin("chase")
		"home":
			if _time > 2.0:
				den._put_away(id.get_slice(" ", 0))


func rouse() -> void:
	if state == "still":
		_learn()
		_say("husk_wake", 5.0, 0.55)
		_shake(0.01)
		_begin("wake", 2.1)


func _after() -> void:
	_begin("ride" if horse != null else "chase")


# ---------------------------------------------------------------- 말 위
func _ride(delta: float) -> void:
	var gap := _gap()
	var far := gap.length()
	if _time > 1.0 and far > LANE[0] and far < LANE[1]:
		_face(_player.global_position, 2.1 * delta)
		_speed = move_toward(_speed, 2.4, delta * 7.0)
		if absf(_off(_player.global_position)) < 0.16:
			_tell("lance", "창을 눕힌다. 가까이 올 때까지 기다렸다가 옆으로 비키자. 벽 앞에 서 있으면 말이 들이받는다.")
			_say("husk_wake", 3.0, 0.8)
			_begin("wind")
	else:
		var side := gap.normalized().cross(Vector3.UP) * _side
		var out := (-gap.normalized() if far < LANE[0] else gap.normalized()) + side * 1.1
		var centre := Vector3(CENTRE.x, 0, CENTRE.y) - global_position * Vector3(1, 0, 1)
		out = out.normalized() + centre.limit_length(1.0) * smoothstep(YARD * 0.55, YARD * 0.95, centre.length()) * 1.6
		if not _turn_from_wall(delta):
			_face(global_position + out * 8.0, 1.9 * delta)
		_speed = move_toward(_speed, CANTER, delta * 5.0)
		if _time > 7.0:             # 너무 오래 돌기만 하면 짧게라도 달려든다
			_face(_player.global_position, 2.5 * delta)
			if absf(_off(_player.global_position)) < 0.2 and far > 6.0:
				_begin("wind")
	_advance(delta)


func _turn_from_wall(delta: float) -> bool:
	if _is_shut(3.6) or not _may_stand(global_position + _ahead() * 3.0):
		_yaw = wrapf(_yaw + 2.6 * _side * delta, -PI, PI)
		horse.turn = _side
		return true
	horse.turn = lerpf(horse.turn, 0.0, 0.08)
	return false


func _charge(delta: float) -> void:
	_speed = move_toward(_speed, GALLOP, delta * 13.0)
	var gap := _gap()
	if gap.length() > 7.0 and _aim.dot(gap.normalized()) > 0.6:
		_aim = _aim.slerp(gap.normalized(), clampf(delta * 1.2, 0.0, 1.0)).normalized()
	_face(global_position + _aim * 6.0, 3.0 * delta)
	if _is_shut(2.4) or not _may_stand(global_position + _ahead() * 1.2):
		_tell("wall", "말이 성벽을 들이받고 비틀거린다!")
		_say("toad_land", 3.0, 0.6)
		_shake(0.014)
		_speed = 0.0
		_begin("reel", 2.5)
		return
	_advance(delta)
	if global_position.distance_to(_trail) > 2.6:
		HellTrail.light(Wilds.on(_trail.x, _trail.z), self, _player, 0.1)
		_trail = global_position
	if not _struck:
		var on := gap.dot(_ahead())
		if on > 0.2 and on < LANCE and absf(gap.dot(_ahead().cross(Vector3.UP))) < 0.9 and absf(_player.global_position.y - global_position.y) < 2.2:
			_struck = true
			_player.wounds.hurt(HURT.lance, global_position + Vector3(0, 1.4, 0), kind, self)
			if state != "charge":
				return
			_player.jolt(Vector3(0.1, 0, 0.1), _ahead())
	if _time > _until or gap.dot(_aim) < -11.0:
		_begin("slow", randf_range(0.9, 1.6))


func _on_step(_at: Vector3) -> void:
	if _player == null or _gap().length() > 50.0:
		return
	_play(_feet, "hoof_stone_%d" % randi_range(1, 2), -2.0 + _speed * 0.5, 0.72)
	if state == "charge":
		_player.quake(0.006 * clampf(1.6 - _gap().length() / 14.0, 0.0, 1.0))


func _unhorse() -> void:
	_say("gaunt_scream", 4.0, 0.55)
	_speed = 0.0
	_solid.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().call_group("notice", "tell", "불타는 말이 무너졌다. 재 속에서 기수가 일어선다.")
	_begin("fall", 2.6)


func _dismount() -> void:
	horse.queue_free()
	horse = null
	_room = 0.5
	for shape in _solid.get_children():
		shape.queue_free()
	_capsule(0.38, 1.9, Vector3(0, 1.0, 0))
	_solid.process_mode = Node.PROCESS_MODE_INHERIT
	body.process_mode = Node.PROCESS_MODE_INHERIT
	body.visible = true
	body.sunk = 1.0
	_begin("rise", 1.7)


# ---------------------------------------------------------------- 땅 위
func _chase(delta: float) -> void:
	var far := _gap().length()
	if far > REACH - 0.6:
		_walk(_player.global_position, WALK * (1.9 if far > 6.0 else 1.25 if _rage else 1.0), delta, 3.2)
	else:
		_speed = 0.0
		_face(_player.global_position, 3.4 * delta)
		_put(global_position)
	_hot -= delta
	if _wait > 0.0 or absf(_off(_player.global_position)) > 0.4:
		return
	if _hot < 0.0 and far > 3.4 and far < 13.0:
		_hot = randf_range(6.0, 9.0) * (0.65 if _rage else 1.0)
		_tell("wave", "칼날의 골이 달아오른다. 내리찍으면 불길이 곧게 뻗는다. 옆으로 비키자.")
		_say("wyvern_breath" if ResourceLoader.exists("res://beasts/sounds/wyvern_breath.ogg") else "creeper_hiss", 3.0, 0.6)
		_swing = "wave"
		body.swing("chop")
		_begin("wave", 2.1)
	elif far > 4.0 and far < 7.5 and randf() < delta * 1.6:
		_strike("leap", LASTS.leap)
	elif far < REACH:
		var what: String = ["chop", "sweep", "back", "stab"].pick_random()
		_strike(what, LASTS[what])


func _swinging(delta: float) -> void:
	_face(_player.global_position, (1.6 if _time < 0.6 else 0.7) * delta * float(not _struck))
	if _swing == "leap":
		var t := clampf((_time - 0.62) / 0.52, 0.0, 1.0)
		_speed = 8.5 if t > 0.0 and t < 1.0 and _gap().length() > 1.5 else 0.0
		_advance(delta)
		body.position.y = 0.75 * sin(PI * t)
	elif _swing == "stab" and _time > 0.6 and _time < 0.85:
		_put(global_position + _ahead() * 5.0 * delta)
	elif not _struck:
		_put(global_position + _ahead() * 0.9 * delta)
	if _time > _until:
		body.position.y = 0.0
		if _rage and _swing in ["sweep", "back"] and _gap().length() < REACH and randf() < 0.6:       # 성이 나면 잇달아 벤다
			var next := "back" if _swing == "sweep" else "chop"
			_strike(next, LASTS[next])
			return
		_wait = randf_range(0.5, 1.3) * (0.6 if _rage else 1.0)
		_begin("chase")


func _on_struck() -> void:
	if state == "wave":
		_struck = true
		_say("toad_land", 3.0, 0.62)
		_shake(0.014)
		var ahead := _ahead()
		for i in 8:
			var at := global_position + ahead * (2.0 + 1.5 * i)
			HellTrail.light(Wilds.on(at.x, at.z), self, _player, 0.09 * i, HURT.wave)
		return
	if state != "swing":
		return
	if _swing in ["chop", "leap"]:
		_say("toad_land", 1.0, 0.8)
		_shake(0.010)
	_reach(REACH + 0.3, {"chop": 0.45, "stab": 0.34, "leap": 0.6}.get(_swing, 1.15), HURT[_swing])


# ---------------------------------------------------------------- 맞기
func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state in ["fall", "rise", "home"]:
		return true
	return super(from, power, heavy)


func _hit(from: Vector3, power: float, heavy: bool) -> void:
	if horse != null and hp < whole * MOUNTED and state != "still":
		body.hurt = 1.0
		_unhorse()
		return
	if horse != null:
		body.hurt = 1.0
		_say("husk_hit_%d" % randi_range(1, 2), 2.0, 0.8)
		if state == "still":
			den.stir(self)
		elif heavy and state in ["ride", "slow"]:
			_begin("reel", 0.9)
		return
	if not _rage and hp < whole * 0.22:
		_rage = true
		_say("gaunt_scream", 3.0, 0.6)
		_tell("rage", "투구 속의 불이 거세진다. 이제 쉬지 않고 벤다.")
	body.position.y = 0.0
	if state in ["swing", "wave"] and not heavy:     # 휘두르는 동안에는 좀처럼 멈추지 않는다
		body.hurt = 1.0
		_say("husk_hit_%d" % randi_range(1, 2), -1.0, 0.8)
		return
	super(from, power, heavy)


func shoved(from: Vector3, power: float) -> void:
	if horse == null:
		if state not in ["fall", "rise", "dead", "home"]:
			body.position.y = 0.0
			super(from, power * 0.7)
	elif state in ["wind", "charge"]:
		_say("hoof_stone_1", 2.0, 0.6)
		_speed = 0.0
		_begin("reel", 1.0 * power)


func dazzled(from: Vector3, power: float) -> void:
	if horse == null:
		if state not in ["fall", "rise", "dead", "home"]:
			super(from, power * 0.7)
	elif state in ["ride", "wind", "charge", "slow"]:
		_speed = 0.0
		_begin("reel", 1.5 * power)


func parried() -> void:
	if horse != null:
		_speed = 2.0
		_begin("reel", 2.4)
	else:
		super()


func burn(from: Vector3, _fire := true) -> void:
	if state != "dead":
		_tell("burn", "불 속에서 나온 것이라 불을 두려워하지 않는다.")
		cut(from, 0.8 * Foe.burn(self), false)


func _die(from: Vector3) -> void:
	if horse != null:                # 말 위에서는 죽지 않는다
		hp = maxf(hp, whole * 0.3)
		_unhorse()
		return
	body.position.y = 0.0
	super(from)
	(den as LordFoes).rider_fell()
