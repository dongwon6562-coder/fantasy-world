class_name HollowFoe
extends WoodFoe
## 허수아비, 돌 기사, 검은 기수가 함께 쓰는 것: 몸을 세우고, 무기를 휘두르고, 맞아 비틀거리고, 흙으로 무너진다.

var body := HollowBody.new()
var kind := "scarecrow"
var _dazed := 0.0
var _gone := 0.0
var _tough := 0.3                ## 한 번에 이 몫을 잃으면 비틀거린다
var _swing := ""


func title() -> String:
	return kind


func _raise_body() -> void:
	body.kind = kind
	body.post = "knight"
	add_child(body)
	body.begin(randf())
	body.struck.connect(_on_struck)


func chest() -> Vector3:
	return global_position + Vector3(0, 1.2, 0)


func wind_at() -> Vector3:
	return chest() if state not in ["still", "stone", "dead"] else Vector3.INF


func is_hollow() -> bool:
	return true


func threat() -> float:
	return clampf(body.windup() + 0.1, 0.0, 1.0) if state == "swing" and not _struck else 0.0


func is_open() -> bool:
	return state in ["reel", "stuck"]


func _step(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	_wait -= delta
	match state:
		"flinch", "reel", "stuck":
			_speed = 0.0
			if state != "stuck":
				_put(global_position - _gap().normalized() * maxf(0.3 - _time, 0.0) * 4.0 * delta)
			if _time > _until:
				_after()
		"dead": _crumble(delta)
		_: _step(delta)
	if state != "dead":
		body.lean()


## 비틀거림이 끝나면
func _after() -> void:
	_begin("chase")


func _strike(what: String, lasts: float) -> void:
	_swing = what
	body.swing(what)
	_begin("swing", lasts)


func _on_struck() -> void:
	pass


## 앞에 있으면 친다
func _reach(far: float, wide: float, amount: float) -> bool:
	if _struck or _gap().length() > far or absf(_off(_player.global_position)) > wide or absf(_player.global_position.y - global_position.y) > 1.8:
		_struck = true
		return false
	_struck = true
	_player.wounds.hurt(amount * randf_range(0.92, 1.08), chest(), kind, self)
	return true


func _crumble(delta: float) -> void:
	if _time < 3.0:
		return
	_gone += delta * 0.4
	body.sunk = minf(_gone, 1.0)
	if _gone > 1.05:
		queue_free()


func _hit(from: Vector3, power: float, heavy: bool) -> void:
	_say("husk_hit_%d" % randi_range(1, 2), -1.0, 0.9)
	body.hurt = 1.0
	if not is_hunting():
		den.stir(self)
		return
	if state == "reel":
		body.stagger(from, 0.4)
		return
	_dazed += power
	if _dazed > whole * _tough or heavy and randf() < 0.5:
		_dazed = 0.0
		body.stagger(from, 1.0)
		_begin("reel", 1.1)
	else:
		body.stagger(from, 0.4)
		if state == "chase" and randf() < 0.4:
			_begin("flinch", 0.35)


func shoved(from: Vector3, power: float) -> void:
	if state == "dead":
		return
	if not is_hunting():
		den.stir(self)
		return
	body.stagger(from, 1.0)
	_begin("reel", 1.3 * power)


func dazzled(from: Vector3, power: float) -> void:
	if is_hunting():
		body.stagger(from, 0.7)
		_begin("reel", 1.5 * power)


func parried() -> void:
	body.stagger(_player.global_position, 1.0)
	_begin("reel", 1.8)


func _die(from: Vector3) -> void:
	body.guard = 0.0
	body.kneel = 0.0
	body.lean()
	body.drop()
	body.awake = 0.0
	body.body.looking = false
	body.body.fall()
	_say("husk_die", 0.0, 0.85)
	super(from)


func _learn() -> void:
	get_tree().call_group("notebook", "learn", title())


func _pay(stuff: Dictionary, words: String, coins: int) -> void:
	get_tree().create_timer(1.3).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Gear.gain(stuff, words)
			if coins > 0:
				Purse.gain(coins))
