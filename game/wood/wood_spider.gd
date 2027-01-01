class_name WoodSpider
extends WoodFoe
## 숲거미 한 마리. 나무 사이의 줄에 매달려 있다가 밑으로 사람이 지나가면 앞뒤로 내려온다. 몸을 낮추면 곧 뛰어 덮친다.
## 뛴 자리에서 비켜나면 헛디뎌 잠깐 비틀거린다. 불을 무서워하고, 둘만 남으면 달아난다.

const RUN := 5.4
const CREEP := 1.7
const RING := 4.2
const LEAP_TIME := 0.46

## hang 매달림, lurk 땅에 엎드림, drop 내려옴, circle 돎, crouch 뛸 채비, leap 뜀, bite 묾, back 물러남, flinch, reel 헛디딤, home, flee, dead
var high := 0.0                  ## 매달린 높이. 0이면 땅에서 지낸다
var brood := false               ## 거미 어미가 부른 새끼인가

var _body: SpiderBody
var _rope: MeshInstance3D
var _up := 0.0                   # 땅에서 떠 있는 높이
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _floor := Callable()         # 어미의 방에서는 땅이 아니라 마루를 딛는다
var _sound := 0.0


func title() -> String:
	return "woodspider"


func setup(ground: Callable) -> void:
	_floor = ground


func _ready() -> void:
	fights = ["drop", "circle", "crouch", "leap", "bite", "back", "flinch", "reel"]
	_room = 0.42 * _big()
	super()
	_body = SpiderBody.make(_big())
	_body.ground = _ground
	add_child(_body)
	_capsule(0.28 * _big(), 1.0 * _big(), Vector3(0, 0.36 * _big(), -0.1), true)
	_up = high
	state = "hang" if high > 0.0 else "lurk"
	if high > 0.0:
		_rope = thread()
		add_child(_rope)
		_put_up()
	_body.stepped.connect(_on_step)
	if brood:
		_begin("circle")
		_wait = randf_range(0.8, 2.6)


func _big() -> float:
	return 0.62 if brood else 0.86 + 0.07 * (lv - 10)


func _ground(at: Vector3) -> float:
	return _floor.call(at) if _floor.is_valid() else super(at)


func _may_stand(to: Vector3) -> bool:
	return true if _floor.is_valid() else super(to)


func might() -> float:
	return 1.2


func chest() -> Vector3:
	return global_position + Vector3(0, 0.38 * _big(), 0)


func threat() -> float:
	if state == "crouch":
		return clampf((_time - 0.15) / 0.4, 0.0, 0.8)
	return 1.0 if state in ["leap", "bite"] and not _struck else 0.0


func _on_step(_at: Vector3) -> void:
	_sound -= 1.0
	if _sound < 0.0 and not _feet.playing:
		_sound = 2.0
		_play(_feet, "gaunt_step_%d" % randi_range(1, 3), -13.0, 1.9)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	_wait -= delta
	match state:
		"hang": _hang(delta)
		"lurk": _lurk(delta)
		"drop": _drop(delta)
		"circle": _circle(delta)
		"crouch": _crouch(delta)
		"leap": _leap(delta)
		"bite": _bite(delta)
		"back": _back(delta)
		"flinch", "reel": _stop(delta)
		"home", "flee": _leave(delta)
	_ease(delta)
	_body.pose(delta)


func _ease(delta: float) -> void:
	for part: Array in [["crouch", state in ["crouch", "lurk"], 4.5], ["rear", state == "circle" and _wait > 0.0 and _gap().length() < 3.4 or state == "back" and _time < 0.5, 4.0],
			["gape", state in ["leap", "bite"] or state == "circle" and _gap().length() < 3.4, 6.0], ["hang", state in ["hang", "drop"], 3.5], ["lunge", state == "bite" and _time < 0.28, 9.0],
			["shake", state in ["flinch", "reel"], 7.0], ["limp", state == "dead", 2.6]]:
		_body.set(part[0], move_toward(_body.get(part[0]), float(part[1]), delta * part[2]))
	_body.tilt = _tilted()
	_body.glow = 0.5 * smoothstep(0.3, 0.8, Day.night) * float(state != "dead")


func _put_up() -> void:
	global_position = Vector3(global_position.x, _ground(global_position) + _up, global_position.z)
	rotation = Vector3(0, _yaw, 0)
	if _rope != null:
		stretch(_rope, chest() + Vector3(0, 0.1, 0), Vector3(home.x, _ground(home) + high + 3.2, home.z))


func _hang(delta: float) -> void:
	_yaw += sin(_time * 0.6 + home.x) * 0.25 * delta
	_up = high + sin(_time * 0.8 + home.z) * 0.10
	_put_up()
	if _look < 0.0:
		_look = 0.2
		if _gap().length() < 5.5 and _feels(20.0):
			den.stir(self)


func _lurk(_delta: float) -> void:
	_put(global_position)
	if _look < 0.0:
		_look = 0.3
		if _feels(15.0):
			den.stir(self)


func rouse() -> void:
	if state == "hang":
		_say("creeper_hiss", 0.0, 1.5)
		_begin("drop")
	elif state in ["lurk", "home"]:
		if randf() < 0.5:
			_say("creeper_hiss", -4.0, 1.6)
		_wait = randf_range(0.6, 2.6)
		_begin("circle")


func _drop(delta: float) -> void:
	_face(_player.global_position, 3.0 * delta)
	_up = move_toward(_up, 0.0, delta * (1.5 + _time * 9.0))
	_put_up()
	if _up <= 0.0:
		_say("gaunt_leap", -4.0, 1.5)
		if _rope != null:
			_rope.queue_free()
			_rope = null
		_wait = randf_range(0.5, 1.8)
		_begin("circle")


## 저마다 맡은 쪽으로 옆걸음 치며 틈을 본다
func _circle(delta: float) -> void:
	if _is_lost() and not brood:
		_begin("home", 20.0)
		return
	var gap := _gap()
	var seat: float = den.seat_of(self)
	var want: Vector3 = _player.global_position + Vector3(sin(seat), 0, cos(seat)) * RING
	if gap.length() > RING + 4.0:
		_walk(want, RUN, delta, 5.0)
	else:
		_face(_player.global_position, 4.2 * delta)
		var step := (want - global_position) * Vector3(1, 0, 1)
		var out := -gap.normalized()
		_put(global_position + (step.limit_length(1.0) * CREEP * 1.5 + out * clampf(RING - gap.length(), -1.0, 1.0) * 1.2) * delta)
	if not _voice.playing and randf() < delta * 0.5:
		_say("gaunt_click_%d" % randi_range(1, 3), -6.0, 1.5)
	if _wait < 0.0 and gap.length() < RING + 1.6 and absf(_off(_player.global_position)) < 0.5 and den.may_strike(self, 2):
		_say("creeper_hiss", -2.0, 1.7)
		_tell("leap", "거미가 몸을 낮추면 곧 뛴다. 옆으로 비키면 헛디딘다.")
		_begin("crouch", 0.58)


func _crouch(delta: float) -> void:
	_face(_player.global_position, 3.0 * delta)
	_put(global_position - _ahead() * 0.5 * delta)
	if _time > _until:
		_from = global_position
		var gap := _gap()
		_to = global_position + gap.normalized() * clampf(gap.length() - 0.55, 1.2, 6.0)
		_say("gaunt_leap", -3.0, 1.45)
		_begin("leap", LEAP_TIME)


func _leap(_delta: float) -> void:
	var t := clampf(_time / LEAP_TIME, 0.0, 1.0)
	var at := _from.lerp(_to, t)
	at.y = lerpf(_from.y, _ground(_to), t) + sin(PI * t) * 0.95
	global_position = at
	if t > 0.7 and not _struck and (_gap().length() < 1.25 * maxf(_big(), 0.8)) and absf(_player.global_position.y - at.y) < 1.6:
		_struck = true
		_begin("bite", 0.5)
		_struck = true
		_say("bite", 0.0, 1.25)
		_player.wounds.hurt((0.09 if brood else 0.15) * randf_range(0.9, 1.1), chest(), "woodspider", self)
		return
	if t >= 1.0:
		_begin("reel", 1.15)


func _bite(delta: float) -> void:
	_put(global_position)
	if _time > _until:
		_step_back()
	_face(_player.global_position, 2.0 * delta)


func _step_back() -> void:
	_wait = randf_range(1.6, 3.6)
	_side = -_side
	_begin("back", 0.9)


func _back(delta: float) -> void:
	_face(_player.global_position, 4.0 * delta)
	_put(global_position - _gap().normalized().rotated(Vector3.UP, 0.5 * _side) * 3.4 * delta)
	if _time > _until:
		_begin("circle")


func _stop(delta: float) -> void:
	if state == "flinch":
		_put(global_position - _gap().normalized() * maxf(0.4 - _time, 0.0) * 7.0 * delta)
	else:
		_put(global_position)
	if _time > _until:
		_step_back()


func _leave(delta: float) -> void:
	var goal := home if state == "home" else global_position - _gap().normalized().rotated(Vector3.UP, 0.3 * _side) * 10.0
	var there := _walk(goal, RUN, delta, 4.0)
	if state == "flee":
		if _gap().length() > 34.0 or _time > 9.0:
			den.lost(self)
			queue_free()
	elif there or _time > _until:
		high = 0.0
		_begin("lurk")


func run_away() -> void:
	if not is_out() and not brood:
		_begin("flee")


# ---------------------------------------------------------------- 맞기
func _hit(_from_: Vector3, _power: float, heavy: bool) -> void:
	_say("creeper_hurt_%d" % randi_range(1, 2), -3.0, 1.7)
	if not is_hunting():
		if state == "hang":          # 줄이 끊겨 떨어진다
			_begin("drop")
			_time = 0.6
		else:
			_begin("circle")
		den.stir(self)
		return
	if state == "leap":              # 뛰는 것을 쳐서 떨어뜨렸다
		_tell("midair", "뛰어오른 거미를 쳐서 떨어뜨렸다.")
		_begin("reel", 1.5)
	elif state != "drop" and (heavy or randf() < 0.65):
		_begin("flinch", 0.45)


func burn(from: Vector3, fire := true) -> void:
	super(from, fire)
	if state != "dead" and state != "drop":
		_begin("flinch", 1.3)


func shoved(_from_: Vector3, power: float) -> void:
	if state in ["dead", "drop"]:
		return
	if state == "hang":
		_begin("drop")
	elif is_hunting():
		_begin("reel", 1.0 * power)
	else:
		den.stir(self)


func dazzled(_from_: Vector3, power: float) -> void:
	if is_hunting() and state != "drop":
		_begin("flinch", 1.4 * power)


func parried() -> void:
	_begin("reel", 1.6)


func _die(from: Vector3) -> void:
	if _rope != null:
		_rope.queue_free()
		_rope = null
	_say("creeper_die", -5.0, 1.8)
	super(from)
	if brood:
		get_tree().create_timer(9.0).timeout.connect(func() -> void:
			if is_instance_valid(self):
				queue_free())
		return
	_leave_spot(Vector3(0, 0.3, 0), 2.3, "거미줄 거두기", "꽁무니에서 줄을 조심조심 뽑아 감았다. 명주보다 질기다.", {"silk": 1 + int(lv > 12)})
