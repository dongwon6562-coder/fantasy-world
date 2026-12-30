class_name Creeper
extends Node3D
## 서리지네. 언 호수 밑에 사는 우두머리. 얼음 밑을 긴 그림자로 돌다가 발밑에서 솟구친다.
## 껍질은 칼을 튕긴다. 불에 달구면 그 자리가 무르고, 앞몸을 세우면 배가 드러난다. 돌진할 때 기둥 뒤에 서면 제 머리를 박고 뻗는다.

signal slain

const TOUGH := 195.0
const LAKE := 47.0                ## 언 호수의 높이. IceCave.LAKE와 같다
const STAND := CreeperBody.STAND
const RADII := Vector2(14.6, 12.8)       ## 호수에서 돌아다니는 넓이
const HURT := {"burst": 0.36, "charge": 0.32, "slam": 0.36, "legs": 0.05, "breath": 0.035, "spikes": 0.20}
const SHELL := 0.30              ## 껍질을 벨 때 들어가는 만큼
const BELLY := 1.55
const RAGE := 0.45               ## 이만큼 남으면 사나워진다
const TOPPLE := 7.0              ## 세운 배를 이만큼 치면 뒤로 넘어간다
const WARN := 1.75               ## 발밑이 갈라지고 솟구칠 때까지
const LOCK := 0.55               ## 솟구치기 이만큼 전부터는 자리를 바꾸지 않는다
const DASH := 11.5
const SOFT := 9.0                ## 달궈진 껍질이 식는 시간
const LOST := 7.0                ## 사람이 호수를 떠나고 이만큼 지나면 얼음 밑으로 돌아간다

## sleep 얼음 밑을 돎, lurk 얼음 밑에서 노림, warn 발밑이 갈라짐, burst 솟구침, roam 기어다님, aim 돌진을 겨눔, charge 돌진, daze 뻗음,
## rear 앞몸을 세움, slam 내리찍음, breath 서리 숨, rage 울부짖음, dive 얼음 밑으로 들어감, dead 죽음
var state := "sleep"
var hp := TOUGH
var fierce := false
var body := CreeperBody.new()
var lake: ShaderMaterial         ## 언 호수의 재질. 그림자와 금을 여기에 그린다

var _player: Node3D
var _solid := AnimatableBody3D.new()
var _shapes: Array[CollisionShape3D] = []
var _voice := AudioStreamPlayer3D.new()
var _run := AudioStreamPlayer3D.new()
var _boom := AudioStreamPlayer3D.new()
var _shards := CPUParticles3D.new()
var _mist := CPUParticles3D.new()
var _glow := OmniLight3D.new()
var _time := 0.0
var _until := 4.0
var _at := Vector3(-272, 44.6, -51)
var _yaw := 0.0
var _pitch := 0.0
var _speed := 0.0
var _side := 1.0
var _mark := Vector3.ZERO
var _from := Vector3.ZERO
var _struck := false
var _belly := 0.0
var _strain := 0.0
var _turns := 0                  # 솟은 뒤 덤빈 횟수
var _away := 0.0                 # 사람이 호수에 없는 시간
var _legs := 0.0                 # 다리에 다시 걸릴 때까지
var _puff := 0.0
var _holes: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _hole := 0
var _shade := 0.0                # 얼음 밑 그림자의 진하기
var _hint_soft := false


func _ready() -> void:
	for group: String in ["beasts", "windblown", "creeper"]:
		add_to_group(group)
	add_child(body)
	body.settle(Transform3D(Basis.IDENTITY, _at))
	for i in 8:
		var shape := CollisionShape3D.new()
		shape.shape = SphereShape3D.new()
		shape.shape.radius = 0.46
		shape.disabled = true
		_solid.add_child(shape)
		_shapes.append(shape)
	_solid.sync_to_physics = false
	_solid.top_level = true
	add_child(_solid)
	for voice: AudioStreamPlayer3D in [_voice, _run, _boom]:
		voice.unit_size = 9.0
		voice.max_distance = 90.0
		voice.attenuation_filter_cutoff_hz = 20500.0
		add_child(voice)
	_run.stream = load("res://beasts/sounds/creeper_run.ogg")
	(_run.stream as AudioStreamOggVorbis).loop = true
	IceSpell.shape_shards(_shards, 90, 7.5)
	_shards.top_level = true
	_shards.scale_amount_max = 4.5
	_shards.emission_sphere_radius = 1.0
	_shards.lifetime = 1.5
	add_child(_shards)
	_add_mist()
	_glow.light_color = Color(0.25, 0.72, 1.0)
	_glow.omni_range = 7.0
	_glow.light_energy = 0.0
	add_child(_glow)
	visible = false


func is_hunting() -> bool:
	return state not in ["sleep", "dead"]


func is_out() -> bool:
	return state == "dead"


## 얼음 밑에 있는가
func is_below() -> bool:
	return state in ["sleep", "lurk", "warn"]


## 불릴 때마다 보는 쪽에서 가장 가까운 마디를 고른다. 몸이 길어서 어디를 베느냐에 따라 다르다
func chest() -> Vector3:
	return _joint(_aimed())


func girth() -> float:
	return 0.78


func might() -> float:
	return 3.6


func threat() -> float:
	match state:
		"charge": return clampf(1.0 - (_gap().length() - 1.4) / 6.0, 0.0, 1.0)
		"slam": return 1.0 if _time < 0.20 and _gap().length() < 4.0 else 0.0
		"rear": return smoothstep(0.7, 1.25, _time) * 0.6 if _gap().length() < 4.0 else 0.0
		"warn": return smoothstep(WARN - 0.45, WARN, _time) if _flat(_mark - _player.global_position).length() < 2.6 else 0.0
	return 0.0


func is_open() -> bool:
	return state == "daze"


func made_of() -> String:
	return "shell" if state not in ["rear", "breath", "rage", "daze"] else "flesh"


func doomed() -> bool:
	return is_open() and hp > 0.0 and hp <= TOUGH * 0.10


func slain_by(from: Vector3) -> void:
	if state != "dead":
		hp = minf(hp, 0.01)          # 한 번에 잃는 몫에 걸리지 않게 한다
		_take(hp + 1.0, from)


func is_frostborn() -> void:
	_tell("ice", "서리가 닿자 껍질이 도리어 반들거린다. 얼음에서 난 것이라 얼지 않는다.")


func wind_at() -> Vector3:
	return chest() if visible and state != "dead" else Vector3.INF


func _joint(i: int) -> Vector3:
	return body.joints[clampi(i, 0, CreeperBody.MANY - 1)].origin


## 바라보는 쪽에서 가까운 마디의 번호
func _aimed() -> int:
	if _player == null:
		return 0
	var eye: Vector3 = _player.eye_position()
	var way: Vector3 = -_player.camera().global_basis.z
	var best := INF
	var found := 0
	for i in CreeperBody.MANY:
		var gap := _joint(i) - eye
		var cost := gap.length() * (1.0 + 2.2 * (1.0 - gap.normalized().dot(way)))
		if cost < best:
			best = cost
			found = i
	return found


## 플레이어가 호수의 방에 있는가
func _is_prey() -> bool:
	return IceCave.room_of(_player.global_position) == "lake" and not _player.wounds.fallen


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_legs -= delta
	_strain = maxf(_strain - delta * 0.7, 0.0)
	_away = 0.0 if _is_prey() else _away + delta
	match state:
		"sleep": _sleep(delta)
		"lurk": _lurk(delta)
		"warn": _warn(delta)
		"burst": _burst(delta)
		"roam": _roam(delta)
		"aim": _aim(delta)
		"charge": _charge(delta)
		"daze": _daze(delta)
		"rear": _rear(delta)
		"slam": _slam(delta)
		"breath": _breath(delta)
		"rage": _rage(delta)
		"dive": _dive(delta)
		"dead": _dead(delta)
	_ease(delta)
	_draw_lake(delta)
	global_position = _at
	visible = not is_below()
	if not visible or state == "dead" and _time > 6.0 and body.hurts[0] <= 0.0:
		_run.stop()
		return
	body.speed = _speed
	body.go(_at, _way(), Vector3.UP * cos(_pitch) - _ahead() * sin(_pitch))
	body.pose(delta)
	for i in _shapes.size():
		_shapes[i].position = _joint(i * 2 + 1)
	_brush(delta)
	_sound_legs()


func _begin(next: String) -> void:
	state = next
	_time = 0.0
	_struck = false
	for i in _shapes.size():         # 솟거나 달릴 때는 몸이 사람을 가두지 않게 비워 둔다
		_shapes[i].set_deferred("disabled", next in ["sleep", "lurk", "warn", "burst", "charge", "dive"] or next == "dead" and i > 3)


func _ahead() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))


func _way() -> Vector3:
	return _ahead() * cos(_pitch) + Vector3.UP * sin(_pitch)


func _gap() -> Vector3:
	return _flat(_player.global_position - _at)


func _off(goal: Vector3) -> float:
	var way := goal - _at
	return angle_difference(_yaw, atan2(way.x, way.z))


## 호수의 가운데에서 벗어난 정도. 1이면 가장자리다
static func _edge(at: Vector3) -> float:
	return Vector2((at.x - IceCave.HALL.x) / RADII.x, (at.z - IceCave.HALL.z) / RADII.y).length()


static func _inside(at: Vector3, most := 0.92) -> Vector3:
	var out := _edge(at)
	if out <= most:
		return at
	var way := _flat(at - IceCave.HALL) * (most / out)
	return Vector3(IceCave.HALL.x + way.x, at.y, IceCave.HALL.z + way.z)


# ---------------------------------------------------------------- 얼음 밑

## 얼음 밑을 천천히 돈다. 사람이 들어와 가운데로 나오면 솟는다
func _sleep(delta: float) -> void:
	_circle_below(3.2, 7.5, delta)
	if not _is_prey():
		_until = 4.5
		_shade = move_toward(_shade, 0.0, delta)
		return
	_shade = move_toward(_shade, 0.85, delta * 0.7)
	_until -= delta * (1.0 if _edge(_player.global_position) < 0.75 else 0.35)
	_tell("shade", "발밑의 얼음 아래로 길고 검은 것이 지나간다.")
	if _until < 0.0:
		_begin("warn")
		var way: Vector3 = _flat(IceCave.HALL - _player.global_position).normalized() * 5.5
		_mark = _clear_of_pillars(_inside(_player.global_position + way))
		_play(_boom, "res://icecave/sounds/crack_2.ogg", 5.0, _mark)


func _circle_below(speed: float, wide: float, delta: float) -> void:
	var out := _flat(_at - IceCave.HALL)
	var angle := atan2(out.x, out.z) + 0.6 * _side
	_steer(IceCave.HALL + Vector3(sin(angle), 0, cos(angle)) * wide, speed, 1.6, delta, false)
	_at.y = LAKE - 2.4


func _lurk(delta: float) -> void:
	_shade = move_toward(_shade, 0.95, delta * 1.2)
	_steer(_player.global_position + _ahead() * 1.0, 6.5, 2.4, delta, false)
	_at.y = LAKE - 2.4
	if _away > LOST:
		_go_home()
	elif _time > _until and _is_prey():
		_mark = _player.global_position
		_begin("warn")
		_play(_boom, "res://icecave/sounds/crack_1.ogg", 5.0, _mark)
		_tell("crack", "발밑이 갈라지며 푸르게 빛난다. 비켜!")


## 솟구칠 자리가 갈라진다. 처음에는 사람을 따라오다가 마지막에는 멈춘다
func _warn(delta: float) -> void:
	if _time < WARN - LOCK and _hole > 0:
		_mark = _mark.move_toward(_inside(_player.global_position), delta * 5.0)
	_mark = _clear_of_pillars(_mark)
	_steer(_mark, 7.0, 3.0, delta, false)
	_at.y = LAKE - 2.4
	_shade = move_toward(_shade, 0.0 if _time > WARN - 0.3 else 0.95, delta * 3.0)
	_player.quake(0.004 + 0.010 * _time / WARN * clampf(1.6 - _flat(_mark - _player.global_position).length() / 8.0, 0.0, 1.0))
	if _time > WARN:
		var way := _flat(IceCave.HALL - _mark)
		_yaw = atan2(way.x, way.z) if way.length() > 4.0 else randf() * TAU
		_from = Vector3(_mark.x, LAKE - 2.8, _mark.z)
		_at = _from
		_pitch = 1.35
		var path: Array[Transform3D] = []
		for i in 130:
			path.append(Transform3D(Basis(Vector3.UP.cross(_ahead()), Vector3.UP, _ahead()), _from - Vector3(0, CreeperBody.NOTE * i, 0)))
		body.settle(Transform3D(path[0].basis, _from), path)
		_open_hole(_mark)
		_play(_boom, "res://icecave/sounds/burst.ogg", 9.0, _mark)
		_say("creeper_shriek", 8.0)
		_shards.global_position = _mark + Vector3(0, 0.3, 0)
		_shards.restart()
		_player.quake(0.09)
		get_tree().call_group("cave_life", "hear", _mark, 40.0)
		_begin("burst")


## 솟구쳐 활처럼 휘었다가 바닥에 내려선다
func _burst(delta: float) -> void:
	const LONG := 1.25
	var t := clampf(_time / LONG, 0.0, 1.0)
	var before := _at
	_at = _from + _ahead() * (5.2 * t * t) + Vector3.UP * (lerpf(0.0, 2.8 + STAND, t) + sin(PI * minf(t * 1.05, 1.0)) * 3.4)
	var moved := _at - before
	_pitch = atan2(moved.y, _flat(moved).length()) if moved.length() > 0.001 else _pitch
	_speed = 4.0
	body.gape = 1.0
	body.pulse = maxf(body.pulse, 0.8)
	if not _struck and _time < 0.45 and _flat(_player.global_position - _mark).length() < 2.0:
		_strike("burst", _mark - Vector3(0, 0.5, 0))
	if t >= 1.0:
		_at = _on_ice(_at)
		_pitch = 0.0
		_player.quake(0.04)
		_turns = 0
		_until = randf_range(1.0, 1.8)
		_begin("roam")


func _dive(delta: float) -> void:
	if _time <= delta * 1.5:
		_open_hole(_at + _ahead() * 2.4)
		_play(_boom, "res://icecave/sounds/crack_2.ogg", 6.0, _at)
		_say("creeper_hiss", 2.0)
		_shards.global_position = _at + _ahead() * 2.4
		_shards.restart()
	_speed = move_toward(_speed, 8.5, delta * 16.0)
	_pitch = move_toward(_pitch, -1.15 if _at.y > LAKE - 1.6 and _time > 0.12 else 0.0, delta * 4.5)
	_at += _way() * _speed * delta
	_at.y = maxf(_at.y, LAKE - 2.4)
	if _edge(_at) > 0.85:
		_yaw += clampf(_off(IceCave.HALL), -2.5 * delta, 2.5 * delta)
	if _time > 2.3:
		_until = randf_range(0.8, 1.8) * (0.7 if fierce else 1.0)
		_pitch = 0.0
		_begin("lurk")


# ---------------------------------------------------------------- 얼음 위

## 사람 둘레를 기어 돌며 틈을 본다
func _roam(delta: float) -> void:
	var gap := _gap()
	var angle := atan2(-gap.x, -gap.z) + 0.75 * _side
	var wide := 5.6 + sin(_time * 1.3) * 0.8
	_steer(_player.global_position + Vector3(sin(angle), 0, cos(angle)) * wide, 3.6 if not fierce else 4.8, 1.7, delta)
	body.gape = move_toward(body.gape, 0.25, delta * 2.0)
	if _away > LOST:
		_begin("dive")
	elif not fierce and hp < TOUGH * RAGE:
		_begin("rage")
	elif _time > _until and _away < 0.5:
		_choose(gap.length())


func _choose(away: float) -> void:
	if _turns >= (3 if not fierce else 2):
		_begin("dive")
		return
	_turns += 1
	var luck := randf()
	if away < 5.6 and luck < 0.55:
		_begin("rear")
		_say("creeper_hiss", 5.0)
	elif (fierce or hp < TOUGH * 0.75) and away < 9.0 and luck < 0.72:
		_begin("breath")
		_say("creeper_hiss", 6.0)
	else:
		_begin("aim")
		_say("creeper_click", 6.0)


## 머리를 낮추고 턱을 딱딱거리며 겨눈다
func _aim(delta: float) -> void:
	_speed = move_toward(_speed, 0.6, delta * 8.0)
	var off := _off(_player.global_position)
	if _time < 0.85:
		_yaw += clampf(off, -3.4 * delta, 3.4 * delta)
	_at += _ahead() * _speed * delta
	_at = _on_ice(_at)
	body.gape = move_toward(body.gape, 1.0, delta * 3.0)
	body.pulse = maxf(body.pulse, 0.45)
	_tell("aim", "턱을 딱딱거린다. 곧장 달려들 참이다. 기둥을 등지자.")
	if _time > 1.0 and absf(off) < 0.3 or _time > 1.7:
		_say("creeper_shriek", 4.0)
		_begin("charge")


func _charge(delta: float) -> void:
	_speed = move_toward(_speed, DASH * (1.15 if fierce else 1.0), delta * 42.0)
	if _time < 0.35:
		_yaw += clampf(_off(_player.global_position), -0.7 * delta, 0.7 * delta)
	_at = _on_ice(_at + _ahead() * _speed * delta)
	var nose := _at + _ahead() * 0.9
	if not _struck and _flat(_player.global_position - nose).length() < 1.25:
		_strike("charge", _at)
	if state != "charge":
		return
	for one: Array in IceCave.here.plan.pillars:
		if Vector2(nose.x - one[0], nose.z - one[1]).length() < one[2] + 0.55:
			_crash(nose, true)
			return
	if _edge(nose) > 1.06:
		_crash(nose, false)
	elif _time > 1.5:
		_rest_for(0.6)


## 머리를 박았다. 기둥이면 고드름까지 떨어진다
func _crash(at: Vector3, pillar: bool) -> void:
	_play(_boom, "res://icecave/sounds/slam.ogg", 10.0, at)
	_shards.global_position = at + Vector3(0, 0.6, 0)
	_shards.restart()
	_player.quake(0.08)
	_speed = 0.0
	_until = 3.6 if pillar else 2.0
	_begin("daze")
	if pillar:
		_tell("crash", "기둥에 머리를 박고 뻗었다. 지금이다!")
		get_tree().call_group("cave_life", "hear", at, 40.0)


func _daze(_delta: float) -> void:
	_speed = 0.0
	body.gape = 0.35 + 0.2 * sin(_time * 5.0)
	body.look.x = sin(_time * 4.0) * 0.15
	if _time > _until:
		_strain = 0.0
		_rest_for(0.7)


## 앞몸을 세운다. 배가 드러난다
func _rear(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 9.0)
	body.raised = smoothstep(0.0, 0.75, _time)
	body.gape = move_toward(body.gape, 1.0, delta * 2.0)
	body.pulse = maxf(body.pulse, 0.6)
	if _time < 1.15:
		_aim_neck(delta)
	if _time > 0.5:
		_tell("belly", "앞몸을 세웠다. 배에는 껍질이 없다!")
	if _time > (1.45 if not fierce else 1.2):
		_begin("slam")


## 세운 앞몸을 사람 쪽으로 돌린다
func _aim_neck(delta: float) -> void:
	var base := body.joints[CreeperBody.FRONT]
	var way := _player.global_position - base.origin
	var off := angle_difference(atan2(base.basis.z.x, base.basis.z.z), atan2(way.x, way.z))
	body.look.x = move_toward(body.look.x, clampf(off, -1.5, 1.5), delta * 2.6)


## 내리찍힌 머리가 닿는 자리
func _slam_spot() -> Vector3:
	var base := body.joints[CreeperBody.FRONT]
	var way := _flat(base.basis.z).rotated(Vector3.UP, body.look.x * 0.75).normalized()
	return base.origin + way * CreeperBody.GAP * 5.4


func _slam(delta: float) -> void:
	body.strike = smoothstep(0.0, 0.17, _time)
	if _time >= 0.15 and _time - delta < 0.15:
		var at := _slam_spot()
		_play(_boom, "res://icecave/sounds/slam.ogg", 8.0, at)
		_shards.global_position = Vector3(at.x, LAKE + 0.2, at.z)
		_shards.restart()
		_player.quake(0.07 * clampf(1.5 - _gap().length() / 14.0, 0.2, 1.0))
		var way := _flat(_player.global_position - at)
		if hp < TOUGH * 0.8:         # 찍힌 자리에서 얼음 가시가 사람 쪽으로 솟아 나간다
			for turn: float in [-0.42, 0.0, 0.42] if fierce else [0.0]:
				var line := GroundBurst.line(get_parent(), Vector3(at.x, LAKE + 0.05, at.z), way.normalized().rotated(Vector3.UP, turn), 9, "ice", 1.0, [_player.get_rid()])
				line.catches(_player, HURT.spikes, "creeper", self)
			_tell("spikes", "찍은 자리에서 얼음 가시가 솟아 나온다. 옆으로 비키자!")
		if way.length() < 1.75 or Geometry3D.get_closest_point_to_segment(_player.global_position, _on_ice(at), _on_ice(body.joints[CreeperBody.FRONT].origin)).distance_to(_player.global_position) < 1.25:
			_strike("slam", at + Vector3(0, 1.0, 0))
	if _time > 0.95:             # 엎어진 채로 잠깐 멈춘다. 이때가 빈틈이다
		body.raised = 1.0 - smoothstep(0.95, 1.5, _time)
	if _time > 1.5:
		body.raised = 0.0
		body.strike = 0.0
		_rest_for(0.6)


## 앞몸을 반쯤 세우고 서리를 뿜는다. 기둥 뒤에 서면 닿지 않는다
func _breath(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 9.0)
	body.raised = smoothstep(0.0, 0.7, _time) * 0.62 * (1.0 - smoothstep(3.3, 3.9, _time))
	body.gape = 1.0 if _time < 3.3 else 0.3
	body.pulse = maxf(body.pulse, smoothstep(0.0, 1.0, _time))
	_aim_neck(delta * (0.42 if _time > 1.0 else 1.0))
	_tell("breath", "목 안이 푸르게 달아오른다. 서리를 뿜으려 한다. 기둥 뒤로!")
	var blowing := _time > 1.05 and _time < 3.2
	if blowing and _time - delta <= 1.05:
		_play(_boom, "res://beasts/sounds/creeper_breath.ogg", 8.0, _at)
	_mist.emitting = blowing
	var from: Vector3 = body._ones.head.global_position
	var base := body.joints[CreeperBody.FRONT]
	var aim := _flat(base.basis.z).rotated(Vector3.UP, body.look.x).normalized()
	var way := (aim * 6.0 + Vector3(0, LAKE + 0.7 - from.y, 0)).normalized()
	_mist.global_transform = Transform3D(Basis.looking_at(way), from + way * 0.7)
	if blowing:
		var gap: Vector3 = _player.global_position + Vector3(0, 0.9, 0) - from
		_puff -= delta
		if gap.length() < 9.5 and _flat(gap).normalized().dot(aim) > 0.90 and _is_open_air(from, from + gap):
			_player.warmth.bite(0.30 * delta)
			if _puff < 0.0:
				_puff = 0.45
				_player.wounds.hurt(HURT.breath, from, "creeper", self)
				if _player.warmth.warm < 0.5:
					_tell("cold", "숨이 얼어붙는다. 온기가 다 빠지기 전에 벗어나야 한다.")
	if _time > 3.9:
		_mist.emitting = false
		body.raised = 0.0
		_rest_for(0.4)


func _rage(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 9.0)
	body.raised = smoothstep(0.0, 0.6, _time) * (1.0 - smoothstep(2.1, 2.7, _time))
	body.gape = 1.0
	body.pulse = 1.0
	if _time <= delta * 1.5:
		_say("creeper_shriek", 10.0)
		_tell("rage", "울음에 천장이 운다. 고드름이 떨어진다!")
	_player.quake(0.012 * clampf(2.2 - _time, 0.0, 1.0))
	if _time > 2.7:
		fierce = true
		body.raised = 0.0
		_begin("dive")


func _dead(delta: float) -> void:
	_speed = 0.0
	body.raised = move_toward(body.raised, 0.0, delta * 1.3)
	body.strike = move_toward(body.strike, 0.0, delta)
	body.limp = move_toward(body.limp, 1.0, delta * 0.5)
	body.gape = move_toward(body.gape, 0.5, delta)
	_at.y = move_toward(_at.y, LAKE + STAND * lerpf(1.0, 0.55, body.limp), delta)


func _rest_for(time: float) -> void:
	_until = time + randf_range(0.6, 1.5) * (0.6 if fierce else 1.0)
	_side = 1.0 if randf() < 0.5 else -1.0
	_begin("roam")


func _go_home() -> void:
	_until = 4.0
	_turns = 0
	hp = maxf(hp, minf(hp + TOUGH * 0.35, TOUGH))
	_begin("sleep")


func _ease(delta: float) -> void:
	if state not in ["rear", "slam", "breath", "rage", "dead"]:
		body.raised = move_toward(body.raised, 0.0, delta * 2.0)
		body.strike = move_toward(body.strike, 0.0, delta * 3.0)
	if state not in ["rear", "slam", "breath", "daze"]:
		body.look.x = move_toward(body.look.x, 0.0, delta * 2.0)
	if state != "breath":
		_mist.emitting = false
	var calm := 0.0 if state == "dead" else 0.35 if fierce else 0.12
	body.pulse = move_toward(body.pulse, calm, delta * 0.8)
	body.lit = 0.0 if state == "dead" and _time > 60.0 else 0.75
	for i in body.hurts.size():
		body.hurts[i] = move_toward(body.hurts[i], 0.0, delta * 4.5)
		body.soft[i] = move_toward(body.soft[i], 0.0, delta / SOFT)
	_glow.light_energy = 1.1 * body.pulse * float(visible)
	_glow.position = Vector3(0, 1.0 + 1.6 * body.raised, 0)


## 그쪽으로 몸을 틀며 긴다. 기둥은 비켜 간다
func _steer(goal: Vector3, speed: float, nimble: float, delta: float, on_ice := true) -> void:
	var way := _flat(_inside(goal, 0.88) - _at).normalized()
	if on_ice:
		for one: Array in IceCave.here.plan.pillars:
			var out := _flat(_at - Vector3(one[0], 0, one[1]))
			var close: float = 1.0 - (out.length() - one[2] - 0.8) / 2.6
			if close > 0.0:
				var beside := out.normalized().cross(Vector3.UP)
				way += out.normalized() * close * 1.2 + beside * signf(beside.dot(_ahead())) * close * 1.3
	if _edge(_at) > 0.94:
		way += _flat(IceCave.HALL - _at).normalized() * 1.5
	var off := angle_difference(_yaw, atan2(way.x, way.z))
	_yaw = wrapf(_yaw + clampf(off, -nimble * delta, nimble * delta), -PI, PI)
	_speed = move_toward(_speed, speed * clampf(1.4 - absf(off) * 0.5, 0.5, 1.0), delta * 8.0)
	_at += _ahead() * _speed * delta
	if on_ice:
		_at = _on_ice(_at)


static func _on_ice(at: Vector3) -> Vector3:
	var inside := _inside(at, 1.08)
	return Vector3(inside.x, LAKE + STAND, inside.z)


static func _clear_of_pillars(at: Vector3) -> Vector3:
	for one: Array in IceCave.here.plan.pillars:
		var out := Vector2(at.x - one[0], at.z - one[1])
		if out.length() < one[2] + 1.5:
			out = (out.normalized() if out.length() > 0.01 else Vector2.RIGHT) * (one[2] + 1.5)
			at = Vector3(one[0] + out.x, at.y, one[1] + out.y)
	return at


# ---------------------------------------------------------------- 때리기

func _strike(how: String, from: Vector3) -> void:
	_struck = true
	if _player.wounds.fallen:
		return
	_player.wounds.hurt(HURT[how] * randf_range(0.92, 1.08), from, "creeper", self)


## 기어가는 다리에 스치면 밀려난다
func _brush(_delta: float) -> void:
	if _legs > 0.0 or _speed < 2.5 or state in ["burst", "dead"] or _player.global_position.y > LAKE + 1.2:
		return
	for i in range(2, CreeperBody.MANY):
		var gap := _flat(_player.global_position - _joint(i))
		if gap.length() < 0.85 and _joint(i).y > LAKE - 0.3:
			_legs = 1.4
			_player.wounds.hurt(HURT.legs, _joint(i), "creeper", self)
			return


## 방패로 쳐 냈다. 돌진하던 참이면 옆으로 미끄러진다
func parried() -> void:
	if state == "charge":
		_until = 2.2
		_speed = 0.0
		_begin("daze")
	elif state == "slam":
		_until = 2.0
		_begin("daze")


func shoved(_from_: Vector3, power: float) -> void:
	_strain += 1.2 * power


func dazzled(_from_: Vector3, power: float) -> void:
	if state in ["rear", "breath", "aim"]:
		_fall_back(1.6 * power)
		_tell("dazzle", "어둠에 익은 눈이라 빛을 못 견디고 고개를 젖힌다.")


func blow(_from_: Vector3, power: float) -> void:
	if state == "breath":            # 서리 숨을 되돌려 보낸다
		_mist.emitting = false
		_fall_back(1.4 * power)
	elif state == "rear":
		_belly += 3.0 * power
		if _belly > TOPPLE:
			_fall_back(3.0)
	else:
		_strain += 0.6 * power


## 뒤로 넘어가 버둥거린다
func _fall_back(time: float) -> void:
	_belly = 0.0
	_until = time
	_say("creeper_hurt_1", 6.0)
	_begin("daze")


## 껍질은 튕기고, 달아오른 껍질과 배와 뻗은 몸은 베인다
func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state == "dead":
		return true
	if is_below():
		return false
	var i := _aimed()
	body.hurts[i] = 1.0
	var bare := state in ["rear", "breath", "rage"] and i <= CreeperBody.FRONT
	var soft := bare or body.soft[i] > 0.25 or state == "daze"
	if bare:
		_belly += power
		power *= BELLY
	elif body.soft[i] > 0.25:
		power *= 1.2
	elif state != "daze":
		power *= SHELL * (1.6 if heavy else 1.0)
		_tell("shell", "칼날이 껍질에서 미끄러진다. 불로 달구거나 배를 노리자.")
	_take(power, from)
	if state in ["rear", "breath"] and _belly > TOPPLE:
		_tell("topple", "배를 찔려 뒤로 넘어갔다!")
		_fall_back(3.0)
	return soft


func burn(from: Vector3, _fire := true) -> void:
	if state == "dead" or is_below():
		return
	var i := _aimed()
	for k in range(maxi(i - 2, 0), mini(i + 3, body.soft.size())):
		body.soft[k] = maxf(body.soft[k], 1.0 if absi(k - i) < 2 else 0.7)
	if not _hint_soft:
		_hint_soft = true
		_tell("soft", "껍질이 벌겋게 달아올랐다. 식기 전에 그 자리를 베자.")
	body.hurts[i] = 1.0
	_take(1.5 * Foe.burn(self), from)


func smoulder() -> void:
	var i := _aimed()
	body.soft[i] = maxf(body.soft[i], 0.6)


func _take(amount: float, _from_: Vector3) -> void:
	hp -= Foe.bear(self, amount, TOUGH)
	if hp <= 0.0:
		_die()
		return
	if amount > 0.7 and not _voice.playing:
		_say("creeper_hurt_%d" % randi_range(1, 2), 4.0)


func _die() -> void:
	_mist.emitting = false
	_say("creeper_die", 9.0)
	_begin("dead")
	_pitch = 0.0
	_run.stop()
	slain.emit()


## 이미 쓰러뜨린 것으로 놓는다
func lie_dead() -> void:
	state = "dead"
	_time = 0.0
	hp = 0.0
	body.limp = 1.0
	_at = Vector3(-276.0, LAKE + STAND * 0.55, -46.0)
	_yaw = 0.7
	var path: Array[Transform3D] = []
	var at := _at
	var turn := _yaw
	for i in 130:
		path.append(Transform3D(Basis(Vector3.UP, turn), at))
		turn += 0.018 * sin(i * 0.07 + 0.6)
		at -= Vector3(sin(turn), 0, cos(turn)) * CreeperBody.NOTE
	body.settle(path[0], path)


# ---------------------------------------------------------------- 보이고 들리는 것

func _open_hole(at: Vector3) -> void:
	_holes[_hole % 3] = Vector4(at.x, at.z, 0.2, 0)
	_hole += 1


## 얼음 밑의 그림자와 갈라지는 금을 호수에 그린다
func _draw_lake(delta: float) -> void:
	if lake == null:
		return
	if is_below():
		body.go(_at, _ahead(), Vector3.UP)
	var under: Array[Vector4] = []
	for i in 10:
		var at := body.back_at(i * 1.45).origin
		under.append(Vector4(at.x, at.z, _shade * (1.0 - i * 0.05) if is_below() or at.y < LAKE - 0.4 and state != "dead" else 0.0, 0))
	lake.set_shader_parameter("under", under)
	var power := lerpf(0.55, 1.0, clampf(_time / WARN, 0.0, 1.0)) * smoothstep(0.0, 0.18, _time) if state == "warn" else maxf(1.0 - _time * 2.0, 0.0) if state == "burst" else 0.0
	lake.set_shader_parameter("burst", Vector4(_mark.x, _mark.z, 3.0, power * power))
	for i in 3:                      # 구멍은 벌어졌다가 천천히 다시 언다
		if _holes[i].z > 0.0:
			_holes[i].w += delta
			_holes[i].z = lerpf(0.2, 1.05, smoothstep(0.0, 0.25, _holes[i].w)) * (1.0 - smoothstep(7.0, 11.0, _holes[i].w))
	lake.set_shader_parameter("holes", _holes)


func _is_open_air(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [_player.get_rid(), _solid.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _sound_legs() -> void:
	var going := visible and _speed > 0.8 and state != "dead"
	if going and not _run.playing:
		_run.play(randf())
	elif not going and _run.playing:
		_run.stop()
	_run.volume_db = lerpf(-8.0, 5.0, clampf(_speed / 9.0, 0.0, 1.0))
	_run.pitch_scale = lerpf(0.75, 1.35, clampf(_speed / 10.0, 0.0, 1.0))


func _say(sound: String, louder: float) -> void:
	_voice.stream = load("res://beasts/sounds/%s.ogg" % sound)
	_voice.pitch_scale = randf_range(0.94, 1.05)
	_voice.volume_db = louder
	_voice.play()


func _play(where: AudioStreamPlayer3D, path: String, louder: float, at: Vector3) -> void:
	where.stream = load(path)
	where.top_level = true
	where.global_position = at
	where.pitch_scale = randf_range(0.95, 1.05)
	where.volume_db = louder
	where.play()


func _tell(key: String, words: String) -> void:
	get_tree().call_group("cave_life", "hint", key, words)


func _add_mist() -> void:
	_mist.top_level = true
	_mist.emitting = false
	_mist.amount = 90
	_mist.lifetime = 0.95
	_mist.local_coords = false
	_mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_mist.emission_sphere_radius = 0.2
	_mist.direction = Vector3.FORWARD
	_mist.spread = 13.0
	_mist.gravity = Vector3(0, -0.6, 0)
	_mist.initial_velocity_min = 8.0
	_mist.initial_velocity_max = 11.5
	_mist.damping_min = 1.0
	_mist.damping_max = 3.0
	_mist.scale_amount_min = 0.5
	_mist.scale_amount_max = 1.6
	_mist.color = Color(0.72, 0.88, 0.96)
	_mist.color_ramp = Speck.fade([[0.0, 0.0], [0.12, 0.42], [0.6, 0.28], [1.0, 0.0]])
	_mist.mesh = Speck.mesh(1.1)
	add_child(_mist)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
