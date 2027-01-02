class_name MudMan
extends Drowned
## 진흙 사람. 꺼지는 진흙밭에서 솟아오른다. 몸이 물러서 칼이 그냥 지나가고, 멀리서는 제 몸을 떼어 던진다. 멀어지면 진흙 속으로 꺼졌다가 등 뒤에서 솟는다.
## 불에 구우면 겉이 굳어 갈라진다. 그러면 느려지고 칼이 제대로 먹힌다.

const SOFT := 0.65               ## 무른 몸을 벤 칼이 먹히는 정도
const DIVE := 5.2                ## 땅 밑으로 다가오는 빠르기
const CLOD := 0.10

## Drowned의 상태에 throw 진흙 덩이 던짐, sink 꺼져 듦, under 땅 밑으로 다가옴
var buried := false              ## 종탑 밑의 예배당에 있는 것
var _baked := 0.0                ## 구워진 채로 남은 시간
var _dived := 0.0
var _goal := Vector3.ZERO
var _foam: CPUParticles3D


func _make_body() -> DrownedBody:
	return MudBody.new()


func title() -> String:
	return "mudman"


func _ready() -> void:
	super()
	fights.append_array(["throw", "sink", "under"])
	if buried:          # 종탑 밑의 진흙은 재와 석회가 섞여 희끄무레하다. 어둠 속에서도 보인다
		body._skin.set_shader_parameter("dye", Vector3(0.155, 0.140, 0.112))
	body.scale = Vector3.ONE * (1.16 + 0.02 * (lv - 28))
	_room = 0.5
	_draft = 0.9
	_wakes = 8.0 if buried else 16.0


func _ground(at: Vector3) -> float:
	return FenCrypt.floor_at(at) - 1.95 * _low if buried else super(at)


func _may_stand(to: Vector3) -> bool:
	return (not buried or FenCrypt.is_floor(to)) and super(to)


## 종이 울렸다. 누웠던 것은 깨고, 선 것은 비틀거리며 굳는다
func ring(from: Vector3) -> void:
	if state == "deep":
		den.stir(self)
		return
	if state in ["rise", "sink", "under"]:
		return
	_baked = 9.0
	_dress()
	body.stagger(from, 1.0)
	_begin("reel", 2.6)


func made_of() -> String:
	return "stone" if _baked > 0.0 else "flesh"


func might() -> float:
	return 2.0


func girth() -> float:
	return 0.6


func _hates_day() -> bool:
	return false


func is_out() -> bool:
	return super() or state == "under"


func _moan(louder: float) -> void:
	_mute = randf_range(4.0, 9.0)
	_say(["toad_gurgle", "troll_grunt_1", "troll_grunt_2"].pick_random(), louder - 3.0, 0.58)


func _process(delta: float) -> void:
	_baked -= minf(delta, 0.05)
	_dived -= delta
	if _baked <= 0.0 and _baked > -1.0:
		_baked = -2.0
		_dress()
	if buried and body.body.walk != null:          # 바닥 밑에서는 발이 바닥의 밑면을 찾지 않게 한다
		body.body.walk.climb = 2.6 if global_position.y < FenCrypt.floor_at(global_position) - 0.25 else 0.5
	super(delta)
	if _baked > 0.0:
		_speed *= 0.8


## 구워지면 겉의 물기가 마른다
func _dress() -> void:
	if body._skin != null:
		body._skin.set_shader_parameter("wet", 0.05 if _baked > 0.0 else 0.8)
		body._skin.set_shader_parameter("oozing", 0.0 if _baked > 0.0 else 1.0)


func _tries_other(near: float, turned: float) -> bool:
	if _wait > 0.0 or _baked > 0.0:
		return false
	if near > 8.0 and _dived < 0.0 and den.may_strike(self, 2):
		_tell("sink", "진흙 속으로 꺼졌다. 부글거리는 자리를 보자. 거기서 솟는다.")
		_dived = randf_range(9.0, 15.0)
		_say("toad_gurgle", 0.0, 0.5)
		_begin("sink", 1.0)
		return true
	if near > 4.5 and near < 16.0 and turned < 0.4 and den.may_strike(self, 1):
		body.swing("chop")
		_begin("throw", 1.7)
		return true
	return false


func _more(delta: float) -> void:
	match state:
		"throw": _throw(delta)
		"sink":
			_sink(smoothstep(0.0, 0.95, _time))
			_put(global_position)
			if _time > _until:
				_bubble(true)
				_begin("under", 4.0)
		"under": _creep(delta)


func _throw(delta: float) -> void:
	_speed = 0.0
	_face(_player.global_position, 2.6 * delta * float(not _struck))
	_put(global_position)
	if not _struck and _time > 0.72:
		_struck = true
		_say("toad_stick", 1.0, 0.7)
		FenShot.throw("mud", get_parent(), global_position + Vector3(0, 1.75, 0) + _ahead() * 0.6, _player.global_position + Vector3(0, 1.0, 0) + _player.velocity * Vector3(0.25, 0, 0.25), CLOD, self, _player)
	if _time > _until:
		_wait = randf_range(1.2, 2.6)
		_begin("shamble")


## 땅 밑으로 다가와 등 뒤에서 솟는다
func _creep(delta: float) -> void:
	_low = 1.0
	visible = true
	var behind: Vector3 = _player.global_position + _player.global_basis.z * Vector3(1, 0, 1) * 2.3
	if _time < _until - 1.1:
		_goal = behind
	var to := (_goal - global_position) * Vector3(1, 0, 1)
	global_position += to.limit_length(DIVE * delta)
	global_position.y = _ground(global_position)
	if (to.length() < 0.3 and _time > 1.0) or _time > _until:
		_bubble(false)
		_yaw = atan2(_gap().x, _gap().z)
		_say("toad_rise", 1.0, 0.7)
		_shake(0.015)
		_wait = 0.2
		_begin("rise", 1.25)


func _rise(delta: float) -> void:
	_sink(1.0 - smoothstep(0.05, 1.1, _time))
	_face(_player.global_position, 2.0 * delta)
	_put(global_position)
	if _time > minf(_until, 1.6):
		_sink(0.0)
		_wait = randf_range(0.1, 0.8)
		_begin("shamble")


func _bubble(on: bool) -> void:
	if _foam == null:
		_foam = CPUParticles3D.new()
		_foam.amount = 26
		_foam.lifetime = 0.7
		_foam.local_coords = false
		_foam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_foam.emission_sphere_radius = 0.45
		_foam.direction = Vector3.UP
		_foam.spread = 40.0
		_foam.gravity = Vector3(0, -7, 0)
		_foam.initial_velocity_min = 0.8
		_foam.initial_velocity_max = 2.4
		_foam.scale_amount_min = 0.10
		_foam.scale_amount_max = 0.30
		var ball := SphereMesh.new()
		ball.radial_segments = 8
		ball.rings = 4
		ball.material = FenShot.look("mud")
		_foam.mesh = ball
		_foam.position.y = 1.95
		add_child(_foam)
	_foam.emitting = on


# ---------------------------------------------------------------- 맞기
func _deep(from: Vector3) -> float:
	return super(from) * (1.35 if _baked > 0.0 else SOFT)


func _hit(from: Vector3, power: float, heavy: bool) -> void:
	super(from, power, heavy)
	_play(_feet, "toad_stick", -3.0, 0.9)
	if _baked <= 0.0 and state != "deep":
		_tell("soft", "칼이 진흙을 그냥 지나간다. 불로 구우면 굳을 것 같다.")


func burn(from: Vector3, _fire := true) -> void:
	if is_out():
		return
	_baked = 11.0
	_dress()
	_tell("baked", "겉이 구워져 딱딱하게 굳었다. 이제 칼이 먹힌다!")
	_say("rock_hit", 0.0, 1.2)
	cut(from, 1.6 * Foe.burn(self), true)


func dazzled(from: Vector3, power: float) -> void:
	if not is_out() and state not in ["deep", "rise", "sink"]:
		body.stagger(from, 1.0)
		_begin("reel", 1.2 * power)


func _die(from: Vector3) -> void:
	_bubble(false)
	super(from)
