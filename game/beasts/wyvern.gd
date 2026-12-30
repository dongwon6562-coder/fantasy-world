class_name Wyvern
extends Node3D
## 산꼭대기에 사는 비룡. 낮에는 봉우리 위를 돌고 밤에는 둥지에 엎드린다. 둥지에 다가가면 하늘에서 내리꽂고, 때때로 내려앉아 싸운다.
## 내리꽂을 때 방패로 쳐 내거나 바람 마법을 맞히면 바닥에 처박혀 한동안 일어나지 못한다.

const NEST := Vector3(-215.5, 113.0, -59.5)
const TOUGH := 98.0
const WINGS := [0.62, 0.30]      ## 몸이 이만큼 남을 때마다 다시 날아오른다
const ARENA := 46.0              ## 둥지에서 이 안에 있는 사람을 쫓는다
const LOWEST := 97.0             ## 이보다 낮은 데 있는 사람은 못 본 체한다
const FLAT := 9.5                ## 둥지에서 이 안은 내려앉을 만큼 평평하다
const ROUND := 30.0              ## 봉우리를 도는 반지름
const HIGH := 158.0
const HURT := {"dive": 0.36, "bite": 0.30, "tail": 0.24, "gust": 0.05, "slash": 0.20}
const DIVE := 17.5               ## 내리꽂는 빠르기(m/s)
const AIM := 1.15                ## 내리꽂기 전에 울며 몸을 접는 시간
const STUN := 4.2
const RETURN := 6                ## 죽은 뒤 이만큼 지나면 다른 비룡이 둥지를 차지한다(일)
const SEEN := 430.0
## 땅에서 하는 공격: [다 걸리는 시간, 맞는 때, 닿는 거리]
const SWINGS := {"bite": [1.25, 0.62, 3.3], "tail": [1.35, 0.66, 4.3], "gust": [2.6, 0.75, 8.5], "slash": [2.9, 0.75, 14.0]}

## roost 둥지에서 잠, circle 봉우리를 돎, warn 울부짖음, wheel 둘레를 돌며 엿봄, aim 겨눔, dive 내리꽂음, climb 다시 오름,
## land 내려앉음, stalk 걸어서 다가옴, swing 땅에서 덤빔, daze 휘청임, stun 처박힘, rise 날아오름, dead 죽음
var state := "circle"
var hp := TOUGH
static var here: Wyvern

var slain := -1                  ## 죽은 날. 살아 있으면 -1
var taken := false               ## 죽은 비룡에게서 비늘을 거두었다

var _body := WyvernBody.new()
var _player: Node3D
var _solid := AnimatableBody3D.new()
var _shape := CollisionShape3D.new()
var _voice := AudioStreamPlayer3D.new()
var _wings := AudioStreamPlayer3D.new()
var _feet := AudioStreamPlayer3D.new()
var _dust := CPUParticles3D.new()
var _time := 0.0
var _until := 0.0
var _yaw := 0.0
var _speed := 0.0
var _side := 1.0                 # 도는 쪽
var _mark := Vector3.ZERO        # 내리꽂을 자리
var _from := Vector3.ZERO
var _swing := ""
var _struck := false
var _gone := 0.0                 # 내리꽂으며 날아온 거리
var _grounded := 0.0             # 땅에서 싸운 시간
var _owed := 0.0
var _distant := false
var _strain := 0.0               # 쌓인 충격
var _passes := 0                 # 내려앉기 전에 내리꽂은 횟수
var _scorch := 0.0
var _risen := 0                  # 다쳐서 다시 날아오른 횟수
var _met := -1                   # 마지막으로 싸운 날
var _minding := false
var _hinted := {}
var _spot: Spot


func _ready() -> void:
	here = self
	for group: String in ["beasts", "windblown", "wyvern"]:
		add_to_group(group)
	add_child(_body)
	_body.set_process(false)
	_body.flapped.connect(_on_flap)
	_body.stepped.connect(_on_step)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.62
	capsule.height = 3.8
	_shape.shape = capsule
	_shape.rotation.x = PI / 2
	_shape.position = Vector3(0, 0.95, 0.1)
	_shape.disabled = true
	_solid.sync_to_physics = false
	_solid.add_child(_shape)
	add_child(_solid)
	for voice: AudioStreamPlayer3D in [_voice, _wings, _feet]:
		voice.position = Vector3(0, 1.8, 0.8)
		voice.unit_size = 14.0
		voice.max_distance = 260.0
		voice.attenuation_filter_cutoff_hz = 20500.0
		voice.bus = "Outside" if AudioServer.get_bus_index("Outside") >= 0 else "Master"
		add_child(voice)
	_wings.unit_size = 7.0
	_wings.max_distance = 90.0
	_feet.unit_size = 5.0
	_feet.max_distance = 45.0
	_add_dust()
	_go_home()
	Memory.keep(self, "wyvern")


func remember() -> Dictionary:
	return {slain = slain, taken = taken}


func recall(kept: Dictionary) -> void:
	slain = int(kept.get("slain", -1))
	taken = kept.get("taken", false)
	if slain >= 0:
		_lie_dead()


func is_hunting() -> bool:
	return not state in ["roost", "circle", "dead"]


func is_flying() -> bool:
	return state in ["circle", "warn", "wheel", "aim", "dive", "climb", "land", "rise"]


func is_out() -> bool:
	return state == "dead"


## 등뼈에서 플레이어에게 가장 가까운 자리. 몸이 길어서 어디를 베느냐에 따라 달라진다
func chest() -> Vector3:
	var tail := to_global(Vector3(0, 1.35, -1.7))
	var head := to_global(Vector3(0, 1.75, 2.3)) if state != "stun" else to_global(Vector3(0, 0.6, 2.3))
	return Geometry3D.get_closest_point_to_segment(_player.eye_position(), tail, head) if _player != null else to_global(Vector3(0, 1.5, 0.4))


func girth() -> float:
	return 1.0


func might() -> float:
	return 3.2


## 얼마나 곧 맞을 참인가 0~1
func threat() -> float:
	match state:
		"dive":
			return clampf(1.0 - (_gap().length() - 1.5) / 9.0, 0.0, 1.0)
		"swing":
			return smoothstep(0.15, SWINGS[_swing][1], _time) if _time < SWINGS[_swing][1] and _gap().length() < SWINGS[_swing][2] + 1.2 and _swing != "gust" else 0.0
	return 0.0


func is_open() -> bool:
	return state in ["stun", "daze"]


## 거의 다 이겼을 때 땅에서 비틀거리면 마무리할 수 있다
func doomed() -> bool:
	return is_open() and not is_flying() and hp > 0.0 and hp <= TOUGH * 0.10


func slain_by(from: Vector3) -> void:
	if state != "dead":
		hp = minf(hp, 0.01)          # 한 번에 잃는 몫에 걸리지 않게 한다
		_take(hp + 1.0, from, 0.0)


func wind_at() -> Vector3:
	return chest() if state != "dead" and visible else Vector3.INF


func _process(delta: float) -> void:
	_owed += minf(delta, 0.05)
	if _distant and Engine.get_process_frames() % 2 == 0:      # 멀리서 맴도는 동안에는 두 장에 한 번 움직인다
		return
	delta = _owed
	_owed = 0.0
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var away := _player.global_position.distance_to(global_position)
	_distant = away > 110.0 and not is_hunting()
	visible = away < SEEN and not Place.of(_player.global_position) in ["ruin", "deep", "icecave"] and (_player.global_position.z > -190.0 or Mountain.on_land(_player.global_position))
	if state == "dead" and Day.count - slain >= RETURN and away > 120.0:
		slain = -1
		taken = false
		_go_home()
	if not visible and not is_hunting():
		return
	_time += delta
	_strain = maxf(_strain - delta * 0.7, 0.0)
	_scorch = move_toward(_scorch, 0.0, delta * 0.35)
	_ease(delta)
	match state:
		"circle": _circle(delta)
		"roost": _roost(delta)
		"warn": _warn(delta)
		"wheel": _wheel(delta)
		"aim": _aim(delta)
		"dive": _dive(delta)
		"climb": _climb(delta)
		"land": _land(delta)
		"stalk": _stalk(delta)
		"swing": _swinging(delta)
		"daze": _daze(delta)
		"stun": _stun(delta)
		"rise": _rise(delta)
		"dead": _dead(delta)
	_mind(is_hunting())
	if state == "dead" and away > 60.0:
		return
	_body.set_scorch(_scorch)
	rotation = Vector3(0, _yaw, 0)
	_body.speed = _speed
	_body.move(delta)


func _begin(next: String) -> void:
	state = next
	_time = 0.0
	_shape.set_deferred("disabled", is_flying())


func _gap() -> Vector3:
	return _player.global_position - global_position


func _ahead() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))


## 쫓을 만한 데 있는가
func _is_prey() -> bool:
	var at := _player.global_position
	return at.y > LOWEST and Vector2(at.x - NEST.x, at.z - NEST.z).length() < ARENA and not _player.wounds.fallen and Mountain.on_land(at) and not IceCave.holds(at)


func _is_lost() -> bool:
	return not _is_prey()


## 싸우는 동안에는 저절로 저장하지 않는다. 쓰러지면 싸우기 바로 전으로 돌아간다
func _mind(danger: bool) -> void:
	if danger == _minding:
		return
	_minding = danger
	if danger and not Memory.risky:
		Memory.save()
	Memory.risky = danger


# ---------------------------------------------------------------- 하늘

func _circle(delta: float) -> void:
	var middle := Vector3(-224.0, 0, -70.0)
	var turn := Time.get_ticks_msec() * 0.00004
	var out := global_position - middle
	var angle := atan2(out.x, out.z) + _side * 0.55
	var goal := middle + Vector3(sin(angle), 0, cos(angle)) * ROUND
	goal.y = HIGH + sin(turn * 9.0) * 6.0
	_fly_to(goal, 9.0, 0.7, delta)
	_glide(delta, 0.35)
	if Day.night > 0.7 and not _is_prey():
		_mark = NEST
		if _time > 4.0:
			_begin("roost")
			_mark = Vector3.INF
	elif _is_prey():
		_warn_off()


## 밤에는 둥지에 엎드려 잔다
func _roost(delta: float) -> void:
	var gap := NEST - global_position
	if gap.length() > 0.4 and _mark == Vector3.INF:             # 둥지로 내려온다
		if gap.length() > 14.0:
			_fly_to(NEST + Vector3(0, 7, 0), 9.0, 0.9, delta)
			_glide(delta, 0.6)
		else:
			_settle_down(NEST, delta)
		return
	_mark = NEST
	_fold(1.0, delta)
	_speed = 0.0
	_body.crouch = move_toward(_body.crouch, 1.0, delta * 0.5)
	_body.gape = 0.0
	if Day.night < 0.35:
		_begin("rise")
		return
	var stealth := Vector2(_player.velocity.x, _player.velocity.z).length() < 1.9
	if _is_prey() and _gap().length() < (6.5 if stealth else 15.0):
		_say("wyvern_growl_1", 4.0)
		_begin("stalk")
		_grounded = 0.0
		_tell("wake", "엎드려 있던 것이 고개를 들었다.")


func _warn_off() -> void:
	_passes = 0
	if Day.count != _met:            # 하루가 지나면 상처가 아문다
		hp = TOUGH
		_risen = 0
	_met = Day.count
	_say("wyvern_roar", 9.0)
	_tell("warn", "날개 그림자가 머리 위를 덮었다. 비룡이다!")
	_begin("warn")
	_until = 2.4


## 울부짖으며 사람 둘레로 내려온다
func _warn(delta: float) -> void:
	_body.howl = move_toward(_body.howl, 1.0 if _time < 1.5 else 0.0, delta * 3.0)
	_orbit(delta, 15.0, 11.0, 12.0)
	if _time > _until:
		_start_wheel()


func _start_wheel() -> void:
	_side = 1.0 if randf() < 0.5 else -1.0
	_until = randf_range(1.8, 3.4)
	_begin("wheel")


func _wheel(delta: float) -> void:
	_body.howl = move_toward(_body.howl, 0.0, delta * 3.0)
	_orbit(delta, 17.0, 9.5, 11.5)
	if _is_lost():
		if _time > 5.0:
			_begin("circle")
		return
	var gap := _gap()
	var away := Vector2(gap.x, gap.z).length()
	if _time > _until and away > 11.0 and away < 24.0:
		if _passes >= 2 and _landing().is_finite():
			_mark = _landing()
			_begin("land")
		else:
			_say("wyvern_shriek", 8.0)
			_tell("dive", "날개를 접는다. 내리꽂을 참이다!")
			_begin("aim")


## 날개를 반쯤 접고 겨눈다. 이때 비킬 준비를 한다
func _aim(delta: float) -> void:
	_face(_player.global_position, 3.6 * delta)
	_body.tuck = move_toward(_body.tuck, 0.45, delta * 0.8)
	_body.flap = move_toward(_body.flap, 0.5, delta * 2.0)
	_body.claw = move_toward(_body.claw, 0.5, delta)
	_body.gape = move_toward(_body.gape, 1.0, delta * 4.0)
	_speed = move_toward(_speed, 2.0, delta * 14.0)
	global_position += _ahead() * _speed * delta + Vector3(0, 1.4 * delta, 0)
	if _time > AIM:
		_mark = _player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.32
		_mark.y = _player.global_position.y
		_from = global_position
		_gone = 0.0
		_struck = false
		_passes += 1
		_play(_wings, "wyvern_dive", 7.0)
		_begin("dive")


func _dive(delta: float) -> void:
	var way := _mark + Vector3(0, 0.15, 0) - _from
	var long := way.length()
	_speed = move_toward(_speed, DIVE, delta * 40.0)
	_gone += _speed * delta
	var along := _gone / long
	_yaw = lerp_angle(_yaw, atan2(way.x, way.z), 1.0 - exp(-9.0 * delta))
	var at := _from + way * along
	if along > 1.0:                  # 스치고 지나가 다시 솟는다
		at.y = _mark.y + 0.15 + (along - 1.0) * long * 0.55
	at.y = maxf(at.y, _ground(at) + 0.2)
	global_position = at
	_body.tuck = move_toward(_body.tuck, 1.0 if along < 0.72 else 0.0, delta * 5.0)
	_body.claw = move_toward(_body.claw, 1.0 if along > 0.55 else 0.3, delta * 5.0)
	_body.flap = move_toward(_body.flap, 0.0, delta * 3.0)
	_body.climb = lerpf(_body.climb, -0.55 if along < 0.8 else 0.30, 1.0 - exp(-6.0 * delta))
	if not _struck and (_player.global_position + Vector3(0, 0.9, 0)).distance_to(global_position + Vector3(0, 1.0, 0) + _ahead() * 0.4) < 1.75:
		_struck = true
		_player.wounds.hurt(HURT.dive, global_position + Vector3(0, 1.2, 0) - _ahead() * 1.5, "wyvern", self)
		_player.quake(0.05)
	if state == "dive" and along > 1.0 + 9.0 / long:
		_begin("climb")


func _climb(delta: float) -> void:
	_body.claw = move_toward(_body.claw, 0.0, delta * 2.0)
	_body.gape = move_toward(_body.gape, 0.0, delta * 2.0)
	_body.tuck = move_toward(_body.tuck, 0.0, delta * 3.0)
	_fly_to(global_position + _ahead() * 12.0 + Vector3(0, 9.0, 0), 12.0, 1.0, delta)
	_glide(delta, 1.0)
	if _time > 1.1:
		_start_wheel()


## 내려앉을 자리. 둥지 앞의 평평한 데서만 싸운다
func _landing() -> Vector3:
	var at := _player.global_position
	var from := Vector2(at.x - NEST.x, at.z - NEST.z)
	if from.length() > FLAT + 6.0 or absf(at.y - NEST.y) > 3.0:
		return Vector3.INF
	var spot := at - (at - NEST).normalized() * 7.0 if from.length() > 1.0 else NEST + Vector3(5, 0, 0)
	var flat := Vector2(spot.x - NEST.x, spot.z - NEST.z).limit_length(FLAT)
	spot = Vector3(NEST.x + flat.x, NEST.y, NEST.z + flat.y)
	spot.y = _ground(spot)
	return spot


func _land(delta: float) -> void:
	if Vector2(global_position.x - _mark.x, global_position.z - _mark.z).length() > 5.0 and _time < 6.0:
		_fly_to(_mark + Vector3(0, 6.0, 0), 9.0, 2.2, delta)
		_glide(delta, 1.0)
	elif _settle_down(_mark, delta):
		_play(_feet, "wyvern_land", 6.0)
		_puff(1.0)
		_shake(0.05)
		_grounded = 0.0
		_tell("land", "내려앉았다. 이제 칼이 닿는다. 꼬리를 조심하자.")
		_begin("stalk")


## 날갯짓하며 그 자리로 곧게 내려온다. 다 내려왔으면 참
func _settle_down(at: Vector3, delta: float) -> bool:
	if is_hunting():
		_face(_player.global_position, 2.4 * delta)
	_speed = 0.0
	var gap := at - global_position
	global_position += gap.limit_length(minf(maxf(gap.length() * 2.2, 1.6), 7.0) * delta)
	var low := smoothstep(3.0, 0.3, gap.length())
	_body.rear = move_toward(_body.rear, 0.75 * (1.0 - low), delta * 1.8)
	_body.flap = move_toward(_body.flap, 1.0 - low, delta * 3.0)
	_body.bank = move_toward(_body.bank, 0.0, delta * 2.0)
	_body.climb = move_toward(_body.climb, 0.0, delta * 2.0)
	_body.fold = move_toward(_body.fold, low, delta * 1.6)
	return gap.length() < 0.12 and _body.fold > 0.8


func _rise(delta: float) -> void:
	_fold(0.0, delta)
	_body.crouch = move_toward(_body.crouch, 0.0, delta * 2.0)
	_body.limp = move_toward(_body.limp, 0.0, delta * 2.0)
	_body.flap = move_toward(_body.flap, 1.0, delta * 3.5)
	_body.rear = move_toward(_body.rear, 0.6 if _time < 0.9 else 0.0, delta * 2.0)
	_speed = move_toward(_speed, 5.0 if _time > 0.7 else 0.0, delta * 6.0)
	global_position += _ahead() * _speed * delta + Vector3(0, 6.5 * smoothstep(0.2, 1.0, _time), 0) * delta
	if _time > 1.7:
		_passes = 0
		if _is_prey():
			_start_wheel()
		else:
			_begin("circle")


## 사람 둘레를 돈다
func _orbit(delta: float, wide: float, high: float, speed: float) -> void:
	var out := -_gap()
	var angle := atan2(out.x, out.z) + _side * 0.6
	var goal := _player.global_position + Vector3(sin(angle), 0, cos(angle)) * wide
	goal.y = _player.global_position.y + high
	_fly_to(goal, speed, 1.9, delta)
	_glide(delta, 0.8)
	_body.gaze = _body.gaze.lerp(Vector2(clampf(_off(_player.global_position), -1.2, 1.2), -0.5), 1.0 - exp(-4.0 * delta))


## 그쪽으로 몸을 기울여 돌며 난다
func _fly_to(goal: Vector3, speed: float, nimble: float, delta: float) -> void:
	var off := _off(goal)
	var turned := clampf(off, -nimble * delta, nimble * delta)
	_yaw = wrapf(_yaw + turned, -PI, PI)
	_speed = move_toward(_speed, speed, delta * 7.0)
	var rise := clampf((goal.y - global_position.y) * 0.8, -6.0, 5.5)
	var at := global_position + _ahead() * _speed * delta + Vector3(0, rise * delta, 0)
	at.y = maxf(at.y, _ground(at) + 2.0)
	global_position = at
	_body.fold = move_toward(_body.fold, 0.0, delta * 1.6)
	_body.bank = lerpf(_body.bank, -clampf(turned / delta, -1.6, 1.6) * 0.42, 1.0 - exp(-3.0 * delta))
	_body.climb = lerpf(_body.climb, clampf(rise / maxf(_speed, 4.0), -0.5, 0.5), 1.0 - exp(-3.0 * delta))


## 날갯짓과 활공을 섞는다. much가 크면 쉬지 않고 친다
func _glide(delta: float, much: float) -> void:
	var beat := smoothstep(0.35 - much, 0.65 - much, 0.5 + 0.5 * sin(_time * 0.9)) if much < 0.9 else 1.0
	_body.flap = move_toward(_body.flap, maxf(beat, clampf(_body.climb * 3.0, 0.0, 1.0)), delta * 1.4)
	for part: String in ["tuck", "claw", "gape", "crouch", "rear", "sweep", "limp"]:
		if state in ["circle", "wheel", "roost"]:
			_body.set(part, move_toward(_body.get(part), 0.0, delta * 2.0))


# ---------------------------------------------------------------- 땅

func _stalk(delta: float) -> void:
	_grounded += delta
	_fold(1.0, delta)
	_body.gape = move_toward(_body.gape, 0.25, delta * 2.0)
	var gap := _gap()
	var away := Vector2(gap.x, gap.z).length()
	var off := _face(_player.global_position, 1.7 * delta)
	_body.crouch = move_toward(_body.crouch, smoothstep(7.0, 3.5, away), delta * 1.5)
	_body.gaze = _body.gaze.lerp(Vector2(clampf(off, -1.0, 1.0), 0.0), 1.0 - exp(-5.0 * delta))
	_speed = move_toward(_speed, 0.0 if away < 2.7 or absf(off) > 1.1 else 1.5 if away < 6.0 else 2.6, delta * 4.0)
	_step_ahead(delta)
	var sore: bool = _risen < WINGS.size() and hp < TOUGH * WINGS[_risen]
	if sore:
		_risen += 1
	if sore or _is_lost() and _time > 1.0 or _grounded > 17.0 or away > 13.0 or absf(gap.y) > 3.0:
		_say("wyvern_growl_2", 4.0)
		_begin("rise")
	elif _time > _until:
		var beside := absf(_off(_player.global_position))
		if away < 4.0 and beside > 1.0:
			_start_swing("tail")
		elif away < 3.1 and beside < 0.55:
			_start_swing("bite" if randf() < 0.72 else "tail")
		elif away > 4.2 and away < 12.5 and beside < 0.5 and (_risen > 0 or hp < TOUGH * 0.8) and randf() < 2.6 * delta:
			_start_swing("slash")
		elif away > 3.6 and away < 7.5 and beside < 0.5 and randf() < 0.010:
			_start_swing("gust")


func _start_swing(what: String) -> void:
	_swing = what
	_struck = false
	_speed = 0.0
	_side = 1.0 if _off(_player.global_position) > 0.0 else -1.0
	_say("wyvern_growl_%d" % randi_range(1, 2) if not what in ["gust", "slash"] else "wyvern_roar", 4.0)
	_begin("swing")


func _swinging(delta: float) -> void:
	var all: Array = SWINGS[_swing]
	var hit: float = all[1]
	var gap := _gap()
	var away := Vector2(gap.x, gap.z).length()
	match _swing:
		"bite":                      # 목을 당겼다가 뻗는다
			if _time < hit * 0.8:
				_face(_player.global_position, 1.5 * delta)
			_body.crouch = 1.0
			_body.gape = move_toward(_body.gape, 1.0 if _time < hit else 0.2, delta * 4.0)
			_body.bite = smoothstep(hit - 0.16, hit + 0.02, _time) * (1.0 - smoothstep(hit + 0.22, all[0], _time))
			_try_hit(delta, hit, away < all[2] and absf(_off(_player.global_position)) < 0.62, "bite")
		"tail":                      # 몸을 틀어 꼬리로 쓸어 친다
			_body.sweep = -_side * smoothstep(0.0, hit * 0.72, _time) * (1.0 - smoothstep(hit * 0.78, hit * 0.95, _time)) * 0.8 + _side * 1.2 * smoothstep(hit * 0.78, hit + 0.1, _time) * (1.0 - smoothstep(hit + 0.2, all[0], _time))
			if _time < hit * 0.8:    # 꼬리가 닿게 등을 돌린다
				_yaw = wrapf(_yaw - _side * delta * 2.4, -PI, PI)
			if _time - delta < hit - 0.15 and _time >= hit - 0.15:
				_play(_feet, "wyvern_tail", 5.0)
			_try_hit(delta, hit, away < all[2], "tail")
		"gust":                      # 뒷발로 서서 날개로 바람을 일으킨다
			_body.rear = move_toward(_body.rear, 1.0 if _time < all[0] - 0.7 else 0.0, delta * 2.4)
			_body.flap = move_toward(_body.flap, 1.0 if _time > 0.4 and _time < all[0] - 0.5 else 0.0, delta * 3.0)
			_body.gape = move_toward(_body.gape, 1.0 if _time < 1.8 else 0.0, delta * 3.0)
			_face(_player.global_position, 1.1 * delta)
			if _time > hit and _time < all[0] - 0.6 and Gale.here != null and away < all[2] + 3.0 and absf(_off(_player.global_position)) < 0.8:
				Gale.here.shove(Vector3(gap.x, 0, gap.z).normalized() * 3.3)
				_puff(0.4)
				_try_hit(delta, hit, true, "gust")
		"slash":                     # 몸을 세우고 날개를 휘둘러 바람의 칼날을 날린다. 칼날마다 다시 겨눈다
			_body.rear = move_toward(_body.rear, 1.0 if _time < all[0] - 0.7 else 0.0, delta * 2.6)
			_body.flap = move_toward(_body.flap, 1.0 if _time > 0.3 and _time < all[0] - 0.6 else 0.0, delta * 4.0)
			_body.gape = move_toward(_body.gape, 0.8 if _time < 2.2 else 0.0, delta * 3.0)
			_face(_player.global_position, 1.8 * delta)
			_tell("slash", "날개를 치켜든다. 바람의 칼날이 온다. 옆으로 비키자!")
			for i in (3 if _risen > 0 else 2):
				var when := hit + 0.62 * i
				if _time >= when and _time - delta < when:
					var from := to_global(Vector3(0, 1.1, 2.0))
					var goal: Vector3 = _player.global_position + Vector3(0, 0.95, 0) + _player.velocity * Vector3(0.25, 0, 0.25)
					Crescent.fly(get_parent(), from, goal - from, HURT.slash, "wyvern", self, _player, 1.9)
					_play(_wings, "wyvern_flap_1", 6.0)
					_puff(0.5)
	if _time > all[0]:
		for part: String in ["bite", "sweep"]:
			_body.set(part, 0.0)
		_until = randf_range(0.5, 1.4)
		_begin("stalk")


func _try_hit(delta: float, when: float, close: bool, what: String) -> void:
	if _struck or _time < when or _time - delta > when + 0.16:
		return
	if close and absf(_gap().y) < 2.4:
		_struck = true
		_player.wounds.hurt(HURT[what], to_global(Vector3(0, 1.2, 1.4)) if what != "tail" else global_position, "wyvern", self)
		if what == "tail":
			_player.jolt(Vector3(0, 0.12, 0.1), _gap())


func _daze(delta: float) -> void:
	_fold(1.0, delta)
	_body.flinch = 1.0 - smoothstep(0.0, _until, _time)
	_body.gape = move_toward(_body.gape, 0.4, delta * 2.0)
	if _time > _until:
		_until = 0.4
		_begin("stalk")


## 바닥에 처박혔다
func _stun(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 14.0)
	_step_ahead(delta)
	if _drop(delta):
		_time = minf(_time, 0.2)             # 다 떨어진 다음부터 센다
	for part: String in ["tuck", "claw", "flap", "rear", "climb", "bank"]:
		_body.set(part, move_toward(_body.get(part), 0.0, delta * 4.0))
	_fold(1.0, delta * 2.0)
	_body.limp = smoothstep(0.0, 0.35, _time) * (1.0 - smoothstep(STUN - 0.9, STUN, _time)) * 0.8
	_body.gape = 0.35
	if _time > STUN:
		_body.limp = 0.0
		_grounded = 4.0
		_until = 0.5
		_strain = 0.0
		_say("wyvern_growl_1", 5.0)
		_begin("stalk" if _is_flat(global_position) else "rise")


func _dead(delta: float) -> void:
	_body.limp = move_toward(_body.limp, 1.0, delta * 1.1)
	_speed = move_toward(_speed, 0.0, delta * 9.0)
	_step_ahead(delta)
	_drop(delta)
	_fold(1.0, delta)
	for part: String in ["gape", "crouch", "bite", "sweep", "rear", "howl", "tuck", "claw", "flap", "bank", "climb", "flinch"]:
		_body.set(part, move_toward(_body.get(part), 0.0, delta * 2.0))


## 힘을 잃고 떨어진다. 벼랑 밖의 하늘이었으면 둥지의 너른 바위 위로 굴러떨어진다. 아직 떨어지는 중이면 참
func _drop(delta: float) -> bool:
	var flat := Vector2(global_position.x - NEST.x, global_position.z - NEST.z)
	var inside := flat.limit_length(FLAT - 1.5)
	var away := flat.distance_to(inside)
	var low := _ground(global_position) if away < 0.1 else maxf(NEST.y + 0.6 + away * 0.45, _ground(global_position))
	if away >= 0.1:
		flat = flat.move_toward(inside, delta * 17.0)
		global_position.x = NEST.x + flat.x
		global_position.z = NEST.z + flat.y
	global_position.y = move_toward(global_position.y, low, delta * 14.0)
	return away >= 0.1 or global_position.y - low > 0.3


func _step_ahead(delta: float) -> void:
	if _speed <= 0.0:
		return
	var at := global_position + _ahead() * _speed * delta
	var flat := Vector2(at.x - NEST.x, at.z - NEST.z)
	if not is_flying() and state == "stalk" and flat.length() > FLAT + 2.0:
		return
	at.y = move_toward(global_position.y, _ground(at), delta * (3.0 if state == "stalk" else 14.0))
	global_position = at


func _is_flat(at: Vector3) -> bool:
	return Vector2(at.x - NEST.x, at.z - NEST.z).length() < FLAT + 2.0


# ---------------------------------------------------------------- 맞았을 때

func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state == "dead":
		return true
	if is_open():
		power *= 1.4
	_take(power, from, power * (1.5 if heavy else 1.0))
	return true


func burn(from: Vector3, _fire := true) -> void:
	if state == "dead":
		return
	_scorch = 1.0
	_take(1.6 * Foe.burn(self), from, 2.0)


func smoulder() -> void:
	_scorch = maxf(_scorch, 0.7)


func shoved(_from_: Vector3, power: float) -> void:
	_strain += 1.6 * power
	if state == "swing" and _swing == "bite" and _time < SWINGS.bite[1]:
		_reel(1.2 * power)


func dazzled(_from_: Vector3, power: float) -> void:
	if state == "dive":
		_crash()
	elif not is_flying() and state != "stun" and state != "dead":
		_reel(1.9 * power)


## 방패에 빗맞았다. 내리꽂던 참이면 그대로 바닥에 처박힌다
func parried() -> void:
	if state == "dive":
		_crash()
	elif state == "swing":
		_reel(1.9)


func blow(_from_: Vector3, power: float) -> void:
	if state in ["aim", "dive"]:
		_crash()
	elif state in ["wheel", "warn", "climb"]:
		_body.bank += 0.7
		global_position += _gap().normalized() * -1.5 * power
	elif state in ["stalk", "swing"]:
		_strain += 1.0 * power
	elif state == "roost":
		_begin("stalk")


## 날개가 꺾여 바닥에 떨어진다
func _crash() -> void:
	_say("wyvern_hurt_1", 7.0)
	_play(_feet, "wyvern_land", 9.0)
	_shake(0.09)
	_puff(1.6)
	_speed = minf(_speed, 7.0)
	_tell("crash", "바닥에 처박혔다! 일어나기 전에 베자.")
	_begin("stun")


func _reel(time: float) -> void:
	for part: String in ["bite", "sweep", "rear", "flap"]:
		_body.set(part, 0.0)
	_strain = 0.0
	_until = time
	_begin("daze")


func _take(amount: float, _from_: Vector3, shock: float) -> void:
	hp -= Foe.bear(self, amount, TOUGH)
	if hp <= 0.0:
		_die()
		return
	if not is_open():
		_strain += shock
	_say("wyvern_hurt_%d" % randi_range(1, 2), 4.0)
	if state in ["roost", "circle"]:
		if state == "circle":
			_warn_off()
		else:
			_begin("stalk")
	elif is_flying():
		if state in ["aim", "dive"] and shock > 1.4:
			_crash()
	elif _strain > 10.0 and not is_open():
		_reel(1.5)
	else:
		_body.flinch = 1.0


func _die() -> void:
	slain = Day.count
	taken = false
	_say("wyvern_die", 8.0)
	_begin("dead")
	_mind(false)
	_puff(1.2)
	Requests.count_deed("hunt", "wyvern")
	get_tree().call_group("notice", "tell", "비룡이 쓰러졌다. 산이 갑자기 조용해졌다.")
	_offer()


func _lie_dead() -> void:
	state = "dead"
	_time = 10.0
	global_position = Vector3(NEST.x + 1.0, NEST.y, NEST.z - 3.5)
	_yaw = 0.8
	_body.limp = 1.0
	_body.fold = 1.0
	_shape.set_deferred("disabled", false)
	_offer()


## 죽은 비룡에게서 비늘과 송곳니를 거둔다
func _offer() -> void:
	if taken or is_instance_valid(_spot):
		return
	_spot = Spot.new(Vector3(0, 0.7, 0.6), 3.6, func() -> String: return "비늘과 송곳니 거두기" if state == "dead" and _time > 2.5 else "")
	_spot.used.connect(func() -> void:
		taken = true
		_spot.queue_free()
		Gear.gain({"drake": 6, "talon": 2}, "아직 따뜻하다. "))
	add_child(_spot)


func _go_home() -> void:
	hp = TOUGH
	_risen = 0
	state = "circle"
	_time = 0.0
	if is_instance_valid(_spot):
		_spot.queue_free()
	_body.limp = 0.0
	_body.fold = 0.0
	_shape.set_deferred("disabled", true)
	global_position = Vector3(-224.0, HIGH, -70.0 + ROUND)
	_yaw = PI / 2


# ---------------------------------------------------------------- 도움

func _ease(delta: float) -> void:
	if state != "daze":
		_body.flinch = move_toward(_body.flinch, 0.0, delta * 3.0)
	if state != "warn":
		_body.howl = move_toward(_body.howl, 0.0, delta * 3.0)
	if not is_flying():
		_body.bank = move_toward(_body.bank, 0.0, delta * 3.0)
		_body.climb = move_toward(_body.climb, 0.0, delta * 3.0)
	if state != "swing" and not is_flying():
		_body.rear = move_toward(_body.rear, 0.0, delta * 2.0)
		_body.flap = move_toward(_body.flap, 0.0, delta * 3.0)


func _fold(goal: float, delta: float) -> void:
	_body.fold = move_toward(_body.fold, goal, delta * 1.8)


func _off(goal: Vector3) -> float:
	var way := goal - global_position
	return angle_difference(_yaw, atan2(way.x, way.z))


func _face(goal: Vector3, most: float) -> float:
	var off := _off(goal)
	_yaw = wrapf(_yaw + clampf(off, -most, most), -PI, PI)
	_body.turn = lerpf(_body.turn, clampf(off * 1.6, -1.2, 1.2), 0.1)
	return off


func _ground(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, at.y + 6.0, at.z), Vector3(at.x, at.y - 60.0, at.z))
	query.exclude = [_player.get_rid(), _solid.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else at.y - 60.0


func _tell(key: String, words: String) -> void:
	if not _hinted.has(key):
		_hinted[key] = true
		get_tree().call_group("notice", "tell", words)


func _say(sound: String, louder := 0.0) -> void:
	_play(_voice, sound, louder)


func _play(where: AudioStreamPlayer3D, sound: String, louder: float) -> void:
	where.stream = load("res://beasts/sounds/%s.ogg" % sound)
	where.pitch_scale = randf_range(0.95, 1.05)
	where.volume_db = louder
	where.play()


func _on_flap() -> void:
	if _wings.playing and state in ["aim", "dive"]:
		return
	_play(_wings, "wyvern_flap_%d" % randi_range(1, 3), 2.0 if _body.rear > 0.3 else -2.0)
	if _body.rear > 0.3 and global_position.y - _ground(global_position) < 4.0:
		_puff(0.7)


func _on_step(_at: Vector3) -> void:
	_play(_feet, "wyvern_step_%d" % randi_range(1, 2), -2.0)
	_shake(0.006)


func _shake(much: float) -> void:
	_player.quake(much * clampf(1.3 - _gap().length() / 16.0, 0.0, 1.0))


func _puff(much: float) -> void:
	_dust.global_position = Vector3(global_position.x, _ground(global_position) + 0.2, global_position.z)
	_dust.initial_velocity_max = 1.0 + 3.4 * much
	_dust.restart()


func _add_dust() -> void:
	_dust.top_level = true
	_dust.emitting = false
	_dust.one_shot = true
	_dust.explosiveness = 0.85
	_dust.amount = 44
	_dust.lifetime = 1.7
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_dust.emission_ring_axis = Vector3.UP
	_dust.emission_ring_radius = 2.2
	_dust.emission_ring_inner_radius = 0.6
	_dust.emission_ring_height = 0.2
	_dust.direction = Vector3.UP
	_dust.spread = 80.0
	_dust.gravity = Vector3(1.6, -0.4, 0.6)
	_dust.initial_velocity_min = 0.8
	_dust.initial_velocity_max = 4.2
	_dust.damping_max = 2.2
	_dust.scale_amount_min = 0.6
	_dust.scale_amount_max = 2.2
	_dust.color = Color(0.36, 0.33, 0.29)
	_dust.color_ramp = Speck.fade([[0.0, 0.0], [0.1, 0.42], [1.0, 0.0]])
	_dust.mesh = Speck.puff(0.5)
	add_child(_dust)
