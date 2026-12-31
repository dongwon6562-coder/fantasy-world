class_name Gatekeeper
extends Brute
## 성문의 문지기. 무너진 성문의 돌과 쇠와 죽은 수비병의 맹세가 한 몸이 된 것이다. 아직도 아무도 들이지 않는다.
## 처음에는 성문 한 짝을 방패로 들어 앞을 모두 막는다. 옆이나 등을 치거나, 휘두른 다음의 틈을 노리거나, 힘껏 쳐서 문을 부순다.
## 문이 부서지면 빗장을 두 손에 쥐고 거칠어지고, 성을 지키던 병사를 흙에서 부른다.

signal broke                     ## 문이 부서졌다

const STATS := {hp = 150.0, sight = 30.0, near = 30.0, walk = 0.8, run = 2.1, reach = 3.6, hurt = {"chop": 0.54, "sweep": 0.42, "pound": 0.44, "ram": 0.48}, pause = [0.8, 1.7], poise = 12.0, daze = 2.0, parried = 1.0,
	girth = 1.0, tall = 2.0, height = 3.3, push = 0.3, burn = 1.4, ring = 4.6}
const DOOR := 34.0               ## 문이 버티는 힘
const COVER := 0.95              ## 문이 막아 주는 쪽의 반 너비(라디안)
const OPEN := 1.35               ## 휘두른 다음 문을 다시 세울 때까지
const CALLS := [0.62, 0.30]      ## 이만큼 남을 때마다 병사를 부른다
const ROAR := 2.4

var asleep := true               ## 성문 앞에 문처럼 서 있다
var door := DOOR
var fierce := false
var _rang := false
var _since := 9.0                # 휘두른 다음 지난 시간
var _called := 0
var _lamp := OmniLight3D.new()


func _init() -> void:
	super("troll")
	_k = _k.duplicate(true)
	_k.merge(STATS, true)
	hp = _k.hp
	name = "Gatekeeper"


func _make_body() -> GoblinBody:
	return GateBody.new()


func mine() -> GateBody:
	return body as GateBody


func title() -> String:
	return "gatekeeper"


func might() -> float:
	return 3.8


func made_of() -> String:
	return "stone" if _rang and not mine().bare_handed else "iron"


func is_hollow() -> bool:
	return true


func _ready() -> void:
	super()
	_lamp.light_color = Color(1.0, 0.45, 0.14)
	_lamp.omni_range = 6.0
	_lamp.omni_attenuation = 1.3
	_lamp.light_energy = 0.0
	add_child(_lamp)
	if asleep:
		state = "still"


func setup(weapon: String, look: float, at: Vector3, yaw: float) -> void:
	super(weapon, look, at, yaw)
	body._voice.pitch_scale = 0.72


## 돌과 쇠가 우는 소리. 돌지기의 것을 낮춰 쓴다
func _say(act: String, louder := 0.0) -> void:
	body.speak((VOICES.warden[act] as Array).pick_random(), louder)


func _last_cry() -> void:
	body.speak("warden_die", 6.0)


func _is_hunting_ground(at: Vector3) -> bool:
	return Wilds.holds(at)


func _leash() -> float:
	return 48.0


func is_hunting() -> bool:
	return state in ["roar", "call"] or super()


func is_open() -> bool:
	return super() or state == "recover" and _since < OPEN


func wake() -> void:
	if state != "still":
		return
	_walk().stop()
	_begin("roar")
	body.speak("warden_roar", 6.0)
	_player.quake(0.05)
	get_tree().call_group("notice", "tell", "성문이 숨을 쉰다. 벽인 줄 알았던 것이 돌아선다.")


func _process(delta: float) -> void:
	_since += delta
	if state == "swing":
		_since = 0.0
	super(delta)
	if _player == null or state == "dead":
		_lamp.light_energy = move_toward(_lamp.light_energy, 0.0, delta)
		if state == "dead":
			mine().awake = move_toward(mine().awake, 0.0, delta * 0.4)
		return
	var hot := 0.0 if state == "still" else 1.6 if fierce else 1.0
	mine().awake = move_toward(mine().awake, hot, delta * 0.8)
	_lamp.light_energy = mine().awake * 1.1 * (0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.007))
	_lamp.visible = _lamp.light_energy > 0.02
	_lamp.global_position = body.body.chest() + _ahead() * 1.1 + Vector3(0, 0.7, 0)
	var shut := state in ["chase", "alarm", "still", "idle", "back"] or state == "recover" and _since > OPEN
	mine().wall = move_toward(mine().wall, float(shut), delta * 3.2)
	mine().push = move_toward(mine().push, float(state == "ram"), delta * 3.0)


func _other(delta: float) -> void:
	match state:
		"still":
			if _player_gap().length() < 15.0 and absf(_player.global_position.y - global_position.y) < 3.0:
				wake()
		"roar":
			_walk().face(_mark())
			body.guard = 1.0
			if _time > ROAR:
				_begin("chase")
		"call":
			_walk().face(_mark())
			body.guard = 1.0
			_player.quake(0.012)
			if _time > 1.7:
				_begin("chase")
	super(delta)


func _attack(how := "") -> void:
	if fierce and how == "" and randf() < 0.3:
		how = "pound"
	super(how)


func _follow_up() -> String:
	if fierce and _swing in ["chop", "sweep"] and _gap().length() < _k.reach + 1.4 and not _chained and randf() < 0.75:
		return "sweep" if _swing == "chop" else "chop"
	return super()


# ---------------------------------------------------------------- 맞기
## 문이 앞을 막고 있는가
func _covers(from: Vector3) -> bool:
	return not mine().bare_handed and mine().wall > 0.5 and absf(_off(_flat(from - global_position))) < COVER


func cut(from: Vector3, power: float, heavy: bool) -> bool:
	_rang = false
	if state == "still":
		wake()
		return false
	if state == "roar":
		return false
	if _covers(from):
		_rang = true
		_part = "body"
		mine().hurt = maxf(mine().hurt, 0.35)
		_hit_door(power * (1.5 if heavy else 0.55), from)
		return false
	return super(from, power, heavy)


func burn(from: Vector3, fire := true) -> void:
	if state in ["still", "roar"]:
		wake()
		return
	if _covers(from):                # 마른 나무라 불이 잘 붙는다
		_puff_smoke()
		_hit_door(4.5 * Foe.burn(self), from)
		return
	super(from, fire)


func _hit_door(much: float, from: Vector3) -> void:
	door -= much * Foe.dealt(self)
	if door <= 0.0:
		_break_door(from)
	elif not _told:
		_told = true
		get_tree().call_group("notice", "tell", "문이 막아섰다. 힘껏 치거나 불을 붙이면 나무가 견디지 못할 것 같다. 등 뒤도 비어 있다.")


var _told := false


func _break_door(from: Vector3) -> void:
	mine().lose_door()
	fierce = true
	_k.run *= 1.25
	_k.pause = [0.35, 0.9]
	_strain = 0.0
	_reel(from, 2.6)
	_feet.global_position = global_position
	_feet.stream = load("res://guild/sounds/warden_slam.ogg")
	_feet.play()
	_player.quake(0.07)
	Input.vibrate_handheld(200)
	get_tree().call_group("notice", "tell", "문이 쪼개져 떨어졌다. 빗장을 두 손으로 고쳐 쥔다.")
	broke.emit()


func _take(amount: float, from: Vector3, shock: float) -> void:
	mine().hurt = 1.0
	super(amount, from, shock)
	if state != "dead" and _called < CALLS.size() and hp < _k.hp * CALLS[_called]:
		_called += 1
		_walk().stop()
		_begin("call")
		body.speak("warden_roar", 5.0)
		if band.has_method("guard_the_gate"):
			band.guard_the_gate(self)


## 마당을 벗어나면 제자리로 돌아가 아문다. 부서진 문은 도로 붙지 않는다
func _give_up() -> void:
	super()
	hp = _k.hp
	_called = 0


func _search() -> void:
	_searched = true
	Gear.gain({"scrap": 14, "blue": 2})
	get_tree().call_group("old_war", "take_flag")
