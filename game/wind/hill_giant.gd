class_name HillGiant
extends Brute
## 언덕 거인. 키가 집보다 커서 칼은 다리에만 닿는다. 통나무는 멀리 떨어진 데를 내리치므로 발밑으로 파고드는 편이 낫지만, 거기서는 밟힌다.
## 다리를 거듭 치면 무릎이 꺾여 머리가 내려온다. 멀리 달아나면 바위를 던진다.

const STATS := {hp = 124.0, sight = 36.0, near = 11.0, walk = 1.5, run = 3.7, reach = 7.4, hurt = {"chop": 0.50, "sweep": 0.40, "stomp": 0.38, "throw": 0.34, "pound": 0.44}, pause = [0.5, 1.4], poise = 15.0, daze = 1.9, parried = 1.0,
	girth = 1.55, tall = 3.9, height = 7.0, push = 0.25, burn = 1.9, ring = 8.5}
const HURL := [13.0, 42.0]       ## 바위를 던지는 거리
const UNDER := 3.3               ## 이보다 가까우면 통나무가 닿지 않는다
const SPOT := 5.3                ## 통나무 끝이 떨어지는 곳까지
const TREAD := 3.5               ## 밟는 울림이 닿는 거리
const HEAD := 1.6
const SINEW := 0.42              ## 다리에 쌓이는 상처. 다리가 굵어 더디다

var _hurl_wait := randf_range(1.0, 4.0)
var _stroll := randf_range(3.0, 10.0)
var _pace := 1.0                 # 거칠어지면 빨라진다


func _init() -> void:
	super("troll")
	_k = _k.duplicate(true)
	_k.merge(_stats(), true)
	hp = _k.hp
	name = "HillGiant"


func _stats() -> Dictionary:
	return STATS


func _make_body() -> GoblinBody:
	return GiantBody.new("hill")


func mine() -> GiantBody:
	return body as GiantBody


func title() -> String:
	return "hillgiant"


func might() -> float:
	return 3.4


func _ready() -> void:
	super()
	_feet.unit_size = 16.0
	_feet.max_distance = 170.0
	_feet.volume_db = 3.0
	_smoke.position.y = 2.0


func setup(weapon: String, look: float, at: Vector3, yaw: float) -> void:
	super(weapon, look, at, yaw)
	body._voice.pitch_scale = 0.58
	body._voice.unit_size = 24.0


func _say(act: String, louder := 0.0) -> void:
	super(act, louder + 2.0)


func _last_cry() -> void:
	body.speak("troll_die", 8.0)


func _is_hunting_ground(at: Vector3) -> bool:
	return Wilds.holds(at) and Indoors.now() == ""


func _leash() -> float:
	return 74.0


## 작은 사람의 눈높이에 가장 가까운 몸의 자리. 멀리서 겨누면 보는 데를 그대로 맞힌다
func chest() -> Vector3:
	if state == "dead" or body.body != null and body.body.is_lying():
		return body.body.chest()
	var feet := global_position + Vector3(0, 0.7, 0)
	var top := global_position + Vector3(0, _tallness() - 0.6, 0)
	if _player == null:
		return feet.lerp(top, 0.5)
	var eye: Vector3 = _player.eye_position()
	if _player_gap().length() < 6.0:
		return feet + Vector3(0, clampf(eye.y - feet.y + (0.9 if state == "daze" and body.kneel > 0.5 else 0.0), 0.0, top.y - feet.y), 0)
	var look: Vector3 = -_player.camera().global_basis.z
	return Geometry3D.get_closest_points_between_segments(feet, top, eye, eye + look * 90.0)[0]


func girth() -> float:
	return 1.35


func _tallness() -> float:
	return _k.height * (0.62 if body.kneel > 0.5 else 1.0)


func aimed(_from: Vector3, way: Vector3, push: Vector3) -> void:
	_part = "head" if body.kneel > 0.5 and way.normalized().y > 0.05 else "legs"
	body.take_blow(_part, push)


func _process(delta: float) -> void:
	super(delta)
	if _player == null or _walk() == null:
		return
	if state == "dead":
		return
	_solid.position.y = 0.0


# ---------------------------------------------------------------- 어슬렁거리기
func _idle(delta: float) -> void:
	_stroll -= delta
	if _stroll <= 0.0:
		_stroll = randf_range(9.0, 22.0)
		_walk().speed = _k.walk
		var a := randf() * TAU
		var far := randf_range(4.0, 17.0)
		var goal := _post + Vector3(sin(a), 0, cos(a)) * far
		_walk().go([Vector3(goal.x, Wilds.height(goal.x, goal.z), goal.z)] as Array[Vector3])
	elif _walk().is_going() and _is_shut(global_position + Vector3(0, 1.6, 0), _ahead(), 3.0):
		_walk().stop()
	_chat -= delta
	if _chat <= 0.0:
		_chat = randf_range(8.0, 20.0)
		_say("mutter", -5.0)
	_watch(delta)


## 키가 커서 높은 데도 낮은 데도 본다
func _watch(delta: float) -> void:
	var way := _player_gap()
	var away := way.length()
	var clear := 0.0
	if away < _reach_of_sight() and absf(_player.global_position.y - global_position.y) < 16.0 and _can_see():
		clear = 1.1 - 0.8 * away / _reach_of_sight()
		if way.normalized().dot(_ahead()) < 0.1:
			clear = 0.9 if away < _k.near else 0.0
		if _player.noise() < 0.2:    # 웅크려 지나가면 발밑의 사람을 잘 못 본다
			clear *= 0.35
	_seen = clampf(_seen + (clear if clear > 0.0 else -0.3) * delta, 0.0, 1.0)
	if _seen >= 1.0:
		notice()


func notice(first := true) -> void:
	if state in ["idle", "back"] and first:
		get_tree().call_group("notice", "tell", "언덕이 일어선 줄 알았다. 거인이 이쪽을 본다!")
	super(first)
	_wait += 0.8


# ---------------------------------------------------------------- 덤비기
func _press(delta: float, way: Vector3, away: float) -> void:
	var turn := band.may_attack(self) as bool
	var high := absf(_mark().y - global_position.y)
	var off := absf(_off(way))
	_hurl_wait -= delta
	if turn and high < 4.0 and away < UNDER and off < 1.5:
		_attack("stomp")
		return
	if turn and high < 4.5 and away >= UNDER - 0.3 and away < _k.reach * 0.96 and off < 0.45:
		_attack()
		return
	if _hurl_wait < 0.0 and away > HURL[0] and away < HURL[1] and off < 0.3 and _can_see():
		_hurl_wait = randf_range(4.5, 8.0)
		_attack("throw")
		return
	if away < UNDER:                 # 발밑에 들어온 것을 떼어 내려 물러난다
		_walk().face(_mark())
		_glide(-way.normalized() * 1.2, delta)
	elif away < _k.reach * 0.8:
		_walk().stop()
		_walk().face(_mark())
	else:
		_run_to(_mark() + way.normalized() * 2.0, _k.run * _pace, delta)


func _pick_swing() -> String:
	return "chop" if randf() < 0.5 else "sweep"


func _follow_up() -> String:
	if _chained:
		return ""
	var away := _gap().length()
	if away < UNDER and _swing != "stomp":
		return "stomp"
	if hp < _k.hp * 0.5 and _swing == "chop" and away < _k.reach + 1.0 and randf() < 0.6:
		return "sweep"
	return ""


func threat() -> float:
	if state != "swing" or _prey != null:
		return 0.0
	var away := _gap().length()
	match _swing:
		"throw": return body.windup() * 0.5
		"stomp": return body.windup() if away < TREAD + 1.0 else 0.0
		"pound": return body.windup() if away < 9.0 else 0.0
	return body.windup() if away > 2.0 and away < _k.reach + 1.5 else 0.0


func _swinging(delta: float) -> void:
	var wound := body.windup()
	if wound > 0.0 and wound < (0.7 if _swing != "sweep" else 0.5):
		_walk().face(_mark())
		if _swing == "chop" and wound > 0.4 and _gap().length() > SPOT + 1.0:
			_glide(_ahead() * 2.2, delta)
	elif wound > 0.0:
		_walk().face(global_position + _ahead())
	if not body.is_swinging():
		var more := _follow_up()
		if more:
			_chained = true
			_begin("chase")
			_attack(more)
			return
		_chained = false
		_wait = randf_range(_k.pause[0], _k.pause[1])
		_begin("recover")


func _on_struck() -> void:
	if state != "swing":
		return
	match _swing:
		"throw": _throw()
		"chop": _smash(global_position + _ahead() * SPOT, 2.3, _k.hurt.chop, 0.085)
		"pound": _pound(_gap())
		"stomp": _smash(global_position + _ahead() * 1.5, TREAD, _k.hurt.stomp, 0.10)
		"sweep":
			_sound_at(global_position + _ahead() * 3.0 + Vector3(0, 1.5, 0), "swing_great_1", 0.55, 5.0)
			var away := _gap().length()
			if away > 2.3 and away < _k.reach + 0.3 and absf(_off(_gap())) < 1.15 and absf(_mark().y - global_position.y) < 3.2:
				_strike(_k.hurt.sweep, _ahead().cross(Vector3.UP), 6.0)


## 그 자리를 내리친다. 한가운데에 가까울수록 아프고, 둘레는 밀려난다
func _smash(at: Vector3, wide: float, much: float, shake: float) -> void:
	at.y = _floor_at(at)
	_sound_at(at, "stomp" if _swing == "stomp" else "slam", 0.72, 7.0)
	_burst(at, wide)
	_player.quake(shake * clampf(1.5 - _player_gap().length() / 16.0, 0.0, 1.0))
	var gap := _flat(_mark() - at)
	if gap.length() < wide and absf(_mark().y - at.y) < 1.5:
		_strike(much * lerpf(1.0, 0.55, gap.length() / wide), gap.normalized() if gap.length() > 0.1 else _ahead(), 5.5)


func _strike(much: float, way: Vector3, throw: float) -> void:
	if _prey != null:
		_prey.struck_by_beast(self, much)
		return
	if _player.wounds.fallen:
		return
	var before: float = _player.wounds.health
	_player.wounds.hurt(much * randf_range(0.92, 1.08), _player.global_position - way * 2.0 + Vector3(0, 1.4, 0), title(), self)
	if _player.wounds.health < before:
		_player.throw_self(way, throw)


func _floor_at(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, 3.0, 0), at - Vector3(0, 6.0, 0), 1)
	query.exclude = _others() + [_player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else Wilds.height(at.x, at.z)


func _sound_at(at: Vector3, sound: String, pitch: float, louder: float) -> void:
	_feet.global_position = at
	_feet.stream = load("res://guild/sounds/%s.ogg" % sound)
	_feet.pitch_scale = pitch
	_feet.volume_db = louder
	_feet.play()


func _burst(at: Vector3, wide: float) -> void:
	_kick_dust()
	var dust: CPUParticles3D = get_child(get_child_count() - 1)
	dust.top_level = true
	dust.global_position = at + Vector3(0, 0.2, 0)
	dust.scale_amount_min = 1.2
	dust.scale_amount_max = 2.6
	dust.emission_ring_radius = wide * 0.8
	dust.emission_ring_inner_radius = wide * 0.2
	dust.initial_velocity_max = 2.4


func _throw() -> void:
	var stone := ThrownStone.new()
	get_parent().add_child(stone)
	stone.wide = 1.0
	stone.fly(body.palm(), _mark() + Vector3(0, 0.6, 0) + _lead(), _k.hurt.throw, self, _player)
	stone.scale = Vector3.ONE * GiantBody.ROCK * 3.4
	_say("bark", 4.0)


func _lead() -> Vector3:
	return _player.velocity * Vector3(1, 0, 1) * (_gap().length() / ThrownStone.FAST) * 0.35 if _prey == null else Vector3.ZERO


# ---------------------------------------------------------------- 맞기
func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if _part == "body":              # 화살과 마법은 겨눈 데를 맞힌다
		var high: float = (chest().y - global_position.y) / _k.height
		_part = "head" if high > 0.84 or body.kneel > 0.5 and high > 0.5 else "legs" if high < 0.42 else "body"
	if _part == "legs":
		_knee -= power * PARTS.legs[0] * (1.4 if heavy else 1.0) * (1.0 - SINEW)
	elif _part == "head" and body.kneel > 0.5:
		power *= HEAD
	return super(from, power, heavy)


func _drop_to_knee(from: Vector3) -> void:
	super(from)
	_dazed = 4.2
	_burst(global_position + _ahead() * 1.2, 2.6)
	_player.quake(0.06)
	get_tree().call_group("notice", "tell", "거인의 무릎이 꺾였다. 지금은 머리가 닿는다!")


func _die(from: Vector3) -> void:
	super(from)
	await get_tree().create_timer(1.9).timeout
	_sound_at(body.body.chest(), "slam", 0.6, 9.0)
	_burst(body.body.chest() * Vector3(1, 0, 1) + Vector3(0, global_position.y, 0), 3.5)
	_player.quake(0.10 * clampf(1.4 - _player_gap().length() / 24.0, 0.0, 1.0))
	if is_instance_valid(_spot):
		_spot.reach = 4.2
		_spot.label = func() -> String: return "" if _searched or band.is_hunting() else _verb()
		await get_tree().create_timer(1.6).timeout
		if is_instance_valid(_spot):
			_spot.global_position = Vector3(body.body.chest().x, global_position.y + 1.2, body.body.chest().z)


func _verb() -> String:
	return "거인의 자루 뒤지기"


func _search() -> void:
	_searched = true
	Gear.gain({"hide": 7, "scrap": randi_range(5, 9), "giantbone": 2}, "자루에서 양털 뭉치와 수레바퀴와 종이 쏟아졌다. ")
	Purse.gain(randi_range(26, 38))


func _on_step(at: Vector3) -> void:
	at *= mine().big()               # 걸음은 작은 세상에서 센다
	var away := _player_gap().length()
	if state == "dead" or away > _feet.max_distance or _feet.playing and _feet.get_playback_position() < 0.25:
		return
	_feet.global_position = at
	_feet.stream = load("res://guild/sounds/stomp.ogg")
	_feet.pitch_scale = randf_range(0.66, 0.78)
	_feet.volume_db = -1.0
	_feet.play()
	_player.quake(0.016 * clampf(1.2 - away / 34.0, 0.0, 1.0))
