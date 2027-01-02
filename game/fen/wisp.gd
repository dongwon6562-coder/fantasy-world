class_name Wisp
extends WoodFoe
## 도깨비불. 밤의 늪에 떠서 등불처럼 손짓한다. 따라가면 조금씩 물러나며 길에서 멀리 데려가고, 끝까지 따라간 사람은 낯선 데서 정신을 차린다.
## 건드리면 붉게 타올라 둘레를 돌며 몸으로 부딪친다. 사람이 켠 등불의 둘레에는 오지 못하고, 빛 마법 앞에서 빛을 잃는다.

const LURE := 9.5                ## 이만큼 앞에서 떠 간다
const LOST := 62.0               ## 이만큼 따라가면 길을 잃는다
const DASH := 11.0
const HURT := 0.13

## drift 떠다님, lure 손짓하며 앞서감, circle 붉게 타올라 돎, aim 부풂, dash 부딪침, turn, flinch, reel 꺼져 감, fade 사라짐, dead
var _body := WispBody.new()
var _high := 1.5
var _want := 1.5
var _glow := 1.0
var _led := 0.0                  ## 데려간 거리
var _last := Vector3.ZERO
var _way := Vector3.ZERO
var _flew := 0.0
var _sing := AudioStreamPlayer3D.new()


func title() -> String:
	return "wisp"


func _ready() -> void:
	fights = ["circle", "aim", "dash", "turn", "flinch", "reel"]
	state = "drift"
	_room = 0.25
	_far = 120.0
	super()
	_solid.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_body)
	_sing.stream = load("res://beasts/sounds/wisp_sing.ogg")
	_sing.unit_size = 3.5
	_sing.max_distance = 42.0
	_sing.volume_db = -7.0
	_sing.bus = "Outside"
	add_child(_sing)
	_sing.play(randf() * 4.0)
	global_position = _over(home)
	_way = Vector3(sin(way), 0, cos(way))


func made_of() -> String:
	return "stone"                 # 피가 튀지 않는다


func might() -> float:
	return 1.0


func chest() -> Vector3:
	return global_position


func girth() -> float:
	return 0.45


func is_out() -> bool:
	return state in ["dead", "fade"]


func threat() -> float:
	match state:
		"aim": return clampf(_time / maxf(_until, 0.1), 0.0, 0.7)
		"dash": return 1.0 if not _struck and _gap().length() < 5.0 else 0.0
	return 0.0


func _floor(at: Vector3) -> float:
	return maxf(Wilds.height(at.x, at.z), Wilds.water_at(at))


func _over(at: Vector3) -> Vector3:
	return Vector3(at.x, _floor(at) + _high, at.z)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	_wait -= delta
	match state:
		"drift": _drift(delta)
		"lure": _lure(delta)
		"circle": _circle(delta)
		"aim": _aim(delta)
		"dash": _dash(delta)
		"turn", "flinch", "reel":
			_speed = move_toward(_speed, 0.0, delta * 14.0)
			if _time > _until:
				_wait = randf_range(0.8, 2.4)
				_begin("circle")
		"fade", "dead":
			_glow = move_toward(_glow, 0.0, delta * 1.4)
			_want += delta * 1.5
			if _time > 2.0:
				if state == "fade":
					den._out.erase(id)
				queue_free()
	if state not in ["fade", "dead"] and Day.night < 0.3:
		_go_out()
	# 사람이 켠 등불 가까이에서는 힘을 잃고 밀려난다
	var lamp := FenLand.lamplight(global_position)
	if state not in ["fade", "dead", "dash"] and lamp > 0.25:
		_way = _way.rotated(Vector3.UP, 1.5 * delta)
		global_position += _gap().normalized() * -3.0 * lamp * delta
	_high = lerpf(_high, _want, 1.0 - exp(-2.5 * delta))
	var at := _over(global_position)
	at.y += 0.16 * sin(_time * 1.9 + home.z)
	global_position = global_position.lerp(at, 1.0 - exp(-8.0 * delta))
	_body.much = _glow * (0.35 if state == "reel" else 1.0) * (1.0 - 0.7 * clampf(lamp, 0.0, 1.0)) * smoothstep(0.3, 0.6, Day.night if state not in ["fade", "dead"] else 1.0)
	_body.rage = move_toward(_body.rage, float(state in ["circle", "aim", "dash", "turn"]), delta * 2.5)
	_body.scale = Vector3.ONE * (1.0 + 0.35 * float(state == "aim") * minf(_time * 2.0, 1.0))
	_sing.pitch_scale = 1.0 + 0.5 * _body.rage
	_sing.volume_db = -7.0 + linear_to_db(maxf(_body.much, 0.01))


func _move(way_: Vector3, fast: float, delta: float) -> void:
	_speed = move_toward(_speed, fast, delta * 9.0)
	global_position += way_ * _speed * delta


func _drift(delta: float) -> void:
	_way = _way.rotated(Vector3.UP, sin(_time * 0.7 + home.x) * 0.9 * delta)
	if ((global_position - home) * Vector3(1, 0, 1)).length() > 12.0:
		_way = _way.slerp(((home - global_position) * Vector3(1, 0, 1)).normalized(), 1.5 * delta).normalized()
	_move(_way, 0.9, delta)
	_want = 1.5 + 0.4 * sin(_time * 0.6)
	if _look < 0.0:
		_look = 0.4
		if _gap().length() < 24.0 and Indoors.now() == "" and not _player.wounds.fallen and FenLand.lamplight(_player.global_position) < 0.35 and den.living().all(func(one: WoodFoe) -> bool: return one.state != "lure" or one == self):
			_led = 0.0
			_last = _player.global_position
			_way = _away()
			get_tree().call_group("notebook", "learn", title())
			_tell("lure", "어둠 속에서 푸른 불빛이 손짓하듯 흔들린다. 누가 등불을 들고 있는 것 같다.")
			_begin("lure")


## 켜진 등불에서 멀고 늪이 깊은 쪽
func _away() -> Vector3:
	var best := Vector3.FORWARD
	var most := -1e6
	for i in 12:
		var d := Vector3(sin(TAU * i / 12.0), 0, cos(TAU * i / 12.0))
		var at := global_position + d * 30.0
		var worth := -12.0 * FenLand.lamplight(at) + d.dot(-_gap().normalized()) * 1.5 + randf() * 0.6 - 3.0 * float(Wilds.water_at(at) - Wilds.height(at.x, at.z) > 1.5)
		if worth > most:
			most = worth
			best = d
	return best


func _lure(delta: float) -> void:
	var gap := _gap().length()
	if gap > 34.0 or _player.wounds.fallen or Indoors.now() != "":
		_begin("drift")
		return
	# 따라오면 물러나고, 멈추면 기다리며 흔들린다
	var fast := clampf((LURE + 4.0 - gap) * 0.9, 0.0, 6.5)
	_move(_way, fast, delta)
	_want = 1.45 + 0.35 * sin(_time * (2.6 if fast < 0.3 else 1.2))
	var step: Vector3 = (_player.global_position - _last) * Vector3(1, 0, 1)
	if step.length() > 1.0:
		_last = _player.global_position
		if step.normalized().dot((-_gap()).normalized()) > 0.45:
			_led += step.length()
	if gap < 3.0:
		den.stir(self)
	elif _led > LOST and FenLand.lamplight(_player.global_position) < 0.2 and not Village.locking and _player.perch == null and not den.is_hunting():
		_mislead()


## 끝까지 따라간 사람은 길을 잃는다. 깨어나면 늪의 다른 데에 서 있다
func _mislead() -> void:
	_go_out()
	var to := FenFoes.fen.somewhere(_player.global_position)
	Village.black_out("불빛을 따라 걷다 보니 발밑이 낯설다. 불은 꺼지고, 어디서 왔는지 알 수 없다.", func() -> void:
		_player.global_position = to
		_player.velocity = Vector3.ZERO
		_player.rotation.y = randf() * TAU
		Deeds.add("misled"))


func _go_out() -> void:
	_say("toad_pop", -12.0, 1.6)
	_begin("fade")


func rouse() -> void:
	if state in ["drift", "lure"]:
		_say("creeper_hiss", -2.0, 1.4)
		_tell("rage", "불이 붉게 타오른다! 부풀어 오르면 몸으로 부딪쳐 온다.")
		_wait = randf_range(1.0, 2.0)
		_begin("circle")


func _circle(delta: float) -> void:
	if _is_lost():
		_begin("drift")
		return
	var seat: float = den.seat_of(self) * 2.6
	var spot: Vector3 = _player.global_position + Vector3(sin(seat), 0, cos(seat)) * 5.0
	var to := (spot - global_position) * Vector3(1, 0, 1)
	_move(to.normalized(), minf(to.length() * 2.5, 6.0), delta)
	_want = 1.7 + 0.4 * sin(_time * 3.0 + home.x)
	if _wait < 0.0 and _gap().length() < 9.0 and den.may_strike(self, 2):
		_begin("aim", 0.75)


func _aim(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 20.0)
	_want = 1.25
	if _time > _until:
		_way = ((_player.global_position + _player.velocity * Vector3(0.25, 0, 0.25) - global_position) * Vector3(1, 0, 1)).normalized()
		_flew = 0.0
		_say("creeper_hiss", -3.0, 1.8)
		_begin("dash")


func _dash(delta: float) -> void:
	_speed = move_toward(_speed, DASH, delta * 50.0)
	global_position += _way * _speed * delta
	_flew += _speed * delta
	if not _struck and _gap().length() < 0.95 and absf(_player.global_position.y + 1.1 - global_position.y) < 1.4:
		_struck = true
		_player.wounds.hurt(HURT * randf_range(0.9, 1.1), global_position - _way, title(), self)
		if state != "dash":
			return
	if _flew > 9.5:
		_begin("turn", 0.8)


# ---------------------------------------------------------------- 맞기
func _hit(_from: Vector3, _power: float, heavy: bool) -> void:
	_say("creeper_hiss", -4.0, 1.9)
	if not is_hunting():
		den.stir(self)
	elif heavy or state == "dash":
		_begin("reel", 1.4)
	elif state != "reel":
		_begin("flinch", 0.35)


## 불은 불에 타지 않는다
func burn(_from: Vector3, _fire := true) -> void:
	if state == "dead":
		return
	_tell("fire", "불을 삼키고 더 크게 타오른다.")
	hp = minf(hp + whole * 0.2, whole)
	if not is_hunting():
		den.stir(self)


func shoved(from: Vector3, power: float) -> void:
	if is_out():
		return
	_tell("wind", "바람에 불꽃이 꺼질 듯 오그라들었다.")
	_speed = 0.0
	if not cut(from, 3.0 * power, true) and state != "reel":
		_begin("reel", 1.8 * power)


func dazzled(from: Vector3, power: float) -> void:
	if is_out():
		return
	_tell("light", "더 밝은 빛 앞에서 불이 희미해진다.")
	if not cut(from, 3.5 * power, true):
		_begin("reel", 2.4 * power)


func parried() -> void:
	_begin("reel", 1.8)


func _die(from: Vector3) -> void:
	_say("toad_pop", -2.0, 1.5)
	super(from)
	if randf() < 0.7:
		get_tree().call_group("notice", "tell", "불이 꺼진 자리에 앞서 길을 잃은 사람의 동전이 떨어져 있었다.")
		Purse.gain(randi_range(4, 9))
