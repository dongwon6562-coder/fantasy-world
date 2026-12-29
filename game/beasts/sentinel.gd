class_name Sentinel
extends Brute
## 깊은 지하를 지키는 빈 갑옷. 깨우기 전에는 받침 위에 선 조각상과 다르지 않다.
## 속이 비어 피를 흘리지 않는다. 쇠를 치면 칼이 튕기고, 비틀거리거나 칼이 땅에 박혔을 때 깊이 든다.

signal woke

const HARD := {"husk": 0.6, "warden": 0.45}        ## 버티고 선 갑옷은 벤 힘을 이만큼만 받는다

var _glow := 0.0                 # 눈빛이 켜진 정도


func _init(what := "husk") -> void:
	super(what)
	state = "still"


func _make_body() -> GoblinBody:
	return WardenBody.new()


## 피가 나지 않고 불꽃이 튄다
func is_hollow() -> bool:
	return true


func made_of() -> String:
	return "iron"


func _is_hunting_ground(at: Vector3) -> bool:
	return Deep.holds(at) or Wilds.holds(at)


func _process(delta: float) -> void:
	var goal := 0.0 if state in ["still", "dead"] else 1.0
	_glow = move_toward(_glow, goal, delta * (0.7 if goal > _glow else 1.4))
	(body as WardenBody).awake = _glow
	if state == "still":
		if _player == null:
			_player = get_tree().get_first_node_in_group("player")
		_time += delta
		if _time > 1.0 and body.process_mode != PROCESS_MODE_DISABLED:      # 자세를 잡고 나면 꼼짝하지 않는다
			_rest(true)
		return
	super(delta)


func _rest(on: bool) -> void:
	body.process_mode = PROCESS_MODE_DISABLED if on else PROCESS_MODE_INHERIT
	body.body.process_mode = body.process_mode


## 눈이 켜지고 받침에서 내려온다
func wake() -> void:
	if state != "still":
		return
	_rest(false)
	_begin("idle")
	_seen = 1.0
	notice()
	_wait = 1.1
	woke.emit()


## 바람 소리나 돌 구르는 소리에는 깨지 않는다
func hear(at: Vector3, loud: float) -> void:
	if state != "still":
		super(at, loud)


func shoved(from: Vector3, power: float) -> void:
	if state == "still":
		wake()
	else:
		super(from, power)


func dazzled(from: Vector3, power: float) -> void:
	if state != "still":
		super(from, power)


func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state == "still":
		wake()
		return false
	if state == "dead":
		return true
	var open := is_open()
	(body as WardenBody).hurt = 1.0 if open else 0.35
	super(from, power * (1.0 if open else HARD[kind]), heavy)
	return open


func burn(from: Vector3, fire := true) -> void:
	if state == "still":
		wake()
	else:
		super(from, fire)


func blow(from: Vector3, power: float) -> void:
	if state != "still":
		super(from, power)


## 제자리로 돌아가면 다시 받침 위에 선다
func _go_back(delta: float) -> void:
	super(delta)
	if state == "idle":
		_seen = 0.0


func _search() -> void:
	_searched = true
	Gear.gain({"scrap": randi_range(2, 4), "blue": int(randf() < 0.35)})
	Purse.gain(randi_range(1, 4))
