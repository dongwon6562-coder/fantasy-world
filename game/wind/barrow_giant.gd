class_name BarrowGiant
extends HillGiant
## 무덤의 거인. 널 위에 누운 뼈가 사람의 발소리에 깨어 일어난다. 널방 밖으로는 나오지 않지만, 문밖에 숨으면 널길로 땅을 갈라 보낸다.
## 절반쯤 다치면 뼈 속의 불이 세어져 몸놀림이 빨라지고, 내리칠 때마다 세 갈래로 땅이 솟는다.

const BOSS := {hp = 178.0, sight = 60.0, near = 60.0, walk = 1.3, run = 3.3, reach = 8.2, hurt = {"chop": 0.54, "sweep": 0.44, "stomp": 0.42, "pound": 0.46, "throw": 0.3}, pause = [0.5, 1.2], poise = 20.0, daze = 1.8, parried = 0.9,
	girth = 1.5, tall = 4.2, height = 8.0, push = 0.1, burn = 1.0, ring = 9.0}
const HALL := Rect2(-279.0, 3340.0, 46.5, 20.0)          ## 널방
const PASS := Rect2(-234.0, 3345.5, 40.0, 9.0)           ## 널길
const BED := Vector3(-267.0, 50.65, 3355.4)              ## 널 위에 선 발의 자리. 등을 북쪽으로 눕는다
const WAKE := 4.6

var asleep := true
var fierce := false
var _pound_wait := 4.0
var _lamp := OmniLight3D.new()
var _told := false
var _leant: Node3D              # 널 곁에 세워 둔 망치. 일어나면서 집어 든다


func _stats() -> Dictionary:
	return BOSS


func _make_body() -> GoblinBody:
	return GiantBody.new("barrow")


func title() -> String:
	return "barrowgiant"


func might() -> float:
	return 3.9


func made_of() -> String:
	return "stone"


func is_hollow() -> bool:
	return true


func _ready() -> void:
	super()
	name = "BarrowGiant"
	_lamp.light_color = Color(0.45, 1.0, 0.80)
	_lamp.omni_range = 13.0
	_lamp.omni_attenuation = 1.2
	_lamp.light_energy = 0.0
	add_child(_lamp)
	if asleep:
		state = "still"


func setup(weapon: String, look: float, at: Vector3, yaw: float) -> void:
	super(weapon, look, at, yaw)
	body._voice.pitch_scale = 0.60
	body._voice.bus = "Master"
	_post = Vector3(-252.0, 50.0, 3350.0)
	_post_yaw = PI / 2
	mine().awake = 0.0
	if asleep:
		_walk().fall_toward(yaw)
		body.body.looking = false
		body.body.fall(true)
		_leant = body._make_held()
		_leant.scale = Vector3.ONE * mine().big()
		get_parent().add_child(_leant)
		_leant.global_transform = Transform3D(Basis.from_euler(Vector3(1.28, 0.5, 0.0)).scaled(Vector3.ONE * mine().big()), Vector3(-262.2, 50.0, 3358.4))
		tree_exiting.connect(_leant.queue_free)


func _say(act: String, louder := 0.0) -> void:
	body.speak((VOICES.warden[act] as Array).pick_random(), louder + 3.0)


func _last_cry() -> void:
	body.speak("warden_die", 8.0)


static func in_tomb(at: Vector3) -> bool:
	var flat := Vector2(at.x, at.z)
	return (HALL.has_point(flat) or PASS.has_point(flat)) and at.y < 60.0 and at.y > 47.0


func _is_hunting_ground(at: Vector3) -> bool:
	return in_tomb(at)


func _leash() -> float:
	return 60.0


func _watch(delta: float) -> void:
	if in_tomb(_player.global_position):
		super(delta)


func is_hunting() -> bool:
	return state in ["rising", "roar"] or super()


func wake() -> void:
	if state != "still":
		return
	_begin("rising")
	band.alarm(self)
	body.speak("warden_breath", 6.0)
	_player.quake(0.03)
	get_tree().call_group("notice", "tell", "널 위에서 마른 나무 꺾이는 소리가 난다. 뼈가 일어난다.")


func _process(delta: float) -> void:
	super(delta)
	if _player == null or _walk() == null:
		return
	var hot := 0.0
	if state != "still" and state != "dead":
		hot = 1.6 if fierce else 1.0
	mine().awake = move_toward(mine().awake, hot, delta * (0.35 if state == "rising" else 0.9))
	if _leant != null:
		var lying: bool = state == "still" or state == "rising" and _time < 3.6
		body._held.visible = not lying
		_leant.visible = lying
	_lamp.light_energy = mine().awake * 1.5 * (0.88 + 0.12 * sin(Time.get_ticks_msec() * 0.006))
	_lamp.visible = _lamp.light_energy > 0.02
	_lamp.global_position = body.body.chest() + Vector3(0, 0.3, 0) + _ahead() * 1.4
	if state != "dead" and state != "still" and state != "rising":      # 널방을 벗어나지 않는다
		global_position.x = clampf(global_position.x, HALL.position.x + 4.0, HALL.end.x - 2.5)
		global_position.z = clampf(global_position.z, HALL.position.y + 2.6, HALL.end.y - 2.6)


func _other(delta: float) -> void:
	match state:
		"still":
			if in_tomb(_player.global_position) and _player_gap().length() < 24.0 and HALL.has_point(Vector2(_player.global_position.x, _player.global_position.z)):
				wake()
		"rising":
			_player.quake(0.010)
			if _time > 1.3 and body.body.fallen:
				body.body.nimble = 0.55
				body.body.rise()
			if _time > WAKE and not body.body.is_lying():
				_walk().rise()
				_begin("roar")
				body.speak("warden_roar", 9.0)
				_player.quake(0.07)
			elif _time > WAKE + 6.0:
				body.body.nimble = 3.0
		"roar":
			body.body.nimble = 1.0
			body.guard = 1.0
			_walk().face(_mark())
			if _time > 2.0:
				_begin("chase")
	super(delta)


func _in_fight() -> bool:
	return super() and state != "rising"


func _press(delta: float, way: Vector3, away: float) -> void:
	_pound_wait -= delta
	var inside := HALL.has_point(Vector2(_mark().x, _mark().z))
	if _pound_wait < 0.0 and absf(_off(way)) < 0.3 and (not inside or away > 4.0 and away < 20.0):
		_pound_wait = randf_range(3.4, 5.0) if fierce or not inside else randf_range(7.0, 11.0)
		_attack("pound")
		return
	if not inside and away > _k.reach:       # 문 앞에 서서 널길을 들여다본다
		var gate := Vector3(HALL.end.x - 5.0, global_position.y, 3350.0)
		if _flat(gate - global_position).length() > 2.0:
			_run_to(gate, _k.run, delta)
		else:
			_walk().stop()
			_walk().face(_mark())
		return
	_hurl_wait = 9.0                 # 던질 바위가 없다
	super(delta, way, away)


func _pick_swing() -> String:
	return "chop" if randf() < 0.45 else "sweep"


func _follow_up() -> String:
	if fierce and not _chained and _swing in ["chop", "sweep"] and _gap().length() < _k.reach + 1.0 and randf() < 0.75:
		return "sweep" if _swing == "chop" else "chop"
	return super()


## 망치를 머리 위로 들었다 내리친다. 앞으로 땅이 갈라져 나간다
func _pound(_way: Vector3) -> void:
	var at := global_position + _ahead() * 4.6
	_smash(at, 3.2, _k.hurt.pound, 0.11)
	var ways := [0.0] if not fierce else [-0.5, 0.0, 0.5]
	for turn: float in ways:
		var line := GroundBurst.line(get_parent(), Vector3(at.x, _floor_at(at) + 0.05, at.z), _ahead().rotated(Vector3.UP, turn), 20 if HALL.has_point(Vector2(_mark().x, _mark().z)) else 36, "blue", 1.5, [_player.get_rid()])
		line.wide = 1.6
		line.catches(_player, _k.hurt.pound * 0.6, title(), self)
	if not _told:
		_told = true
		get_tree().call_group("notice", "tell", "망치가 떨어진 데서 땅이 갈라져 온다. 옆으로 비키자.")


func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state == "still":
		wake()
		return false
	if state in ["rising", "roar"]:
		return false
	return super(from, power, heavy)


func burn(from: Vector3, fire := true) -> void:
	if state == "still":
		wake()
	elif not state in ["rising", "roar"]:
		super(from, fire)


func blow(from: Vector3, power: float) -> void:
	if state == "still":
		wake()
	elif not state in ["rising", "roar"]:
		super(from, power)


func shoved(from: Vector3, power: float) -> void:
	if not state in ["still", "rising", "roar"]:
		super(from, power)


func dazzled(from: Vector3, power: float) -> void:
	if not state in ["still", "rising", "roar"]:
		super(from, power)


func _take(amount: float, from: Vector3, shock: float) -> void:
	mine().hurt = 1.0
	super(amount, from, shock)
	if state != "dead" and not fierce and hp < _k.hp * 0.5:
		fierce = true
		_pace = 1.25
		_k.pause = [0.25, 0.7]
		_pound_wait = 0.5
		_strain = 0.0
		body.kneel = 0.0
		_walk().stop()
		_begin("roar")
		body.speak("warden_roar", 9.0)
		_player.quake(0.07)
		get_tree().call_group("notice", "tell", "뼈 속의 불이 하얗게 세어졌다. 거인이 거칠어진다!")


## 널방을 떠나면 불이 잦아들고 뼈가 도로 아문다
func _give_up() -> void:
	super()
	hp = _k.hp
	fierce = false
	_pace = 1.0
	_k.pause = BOSS.pause.duplicate()


func _verb() -> String:
	return "거인의 팔에서 고리 빼기"


func _search() -> void:
	_searched = true
	get_tree().call_group("wind_foes", "take_ring")
