class_name Toad
extends Node3D
## 안개 늪의 갈대등. 등에 갈대가 자란 두꺼비로, 웅덩이에 가라앉아 갈대섬인 척하다가 다가온 것을 덮친다.
## 싸우는 법: 뛰어 내려찍으면 비켜서고, 진흙에 박힌 사이에 친다. 혀는 막거나 비키고, 감겼으면 혀를 벤다. 목이 부풀면 목을 찌른다. 피를 흘리면 다른 웅덩이로 뛰어들어 다시 숨는다.

signal slain_now

const TOUGH := 330.0
const RETURN := 14                ## 죽은 뒤 다른 것이 자리를 잡기까지의 날
const CENTER := Vector3(1720, 7.6, 184)
const WATER := 7.6
const DEEP := 1.55               ## 숨을 때 몸이 물 밑으로 내려가는 깊이
const POOLS: Array[Vector3] = [Vector3(1727, 0, 155), Vector3(1784, 0, 176), Vector3(1729, 0, 206), Vector3(1703, 0, 235), Vector3(1754, 0, 153), Vector3(1668, 0, 228)]
const HOME := 78.0               ## 플레이어가 이만큼 멀어지면 그만둔다
const HURT := {"pounce": 0.34, "slam": 0.32, "splash": 0.08, "lash": 0.08, "swallow": 0.34, "snap": 0.27, "boom": 0.07, "mud": 0.13}
const TONGUE := 11.0             ## 혀가 닿는 거리
const PULL := 4.3                ## 끌려가는 빠르기(m/s)
const TIE := 2.0                 ## 혀를 끊을 때까지 벨 횟수
const FILES := ["res://beasts/models/toad.glb", "res://beasts/shaders/toad.gdshader", "res://beasts/shaders/toad_reed.gdshader", "res://beasts/shaders/beast_eye.gdshader", "res://ruin/textures/stone_n.webp"]

static var here: Toad

var state := "lurk"
var hp := TOUGH
var slain := -1                  ## 쓰러뜨린 날. 살아 있으면 -1
var taken := false               ## 배 속의 것을 거두었는가

var _player: Node3D
var _body: ToadBody
var _ahead_files: Ahead
var _time := 0.0
var _yaw := 0.6
var _until := 0.0
var _pool := 0
var _found := false              ## 싸우던 중에 숨었는가
var _dives := 0                  ## 물로 달아난 횟수
var _next := ""                  ## 내려앉은 뒤에 할 일
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _span := 0.7                 ## 떠 있는 시간
var _arch := 2.4                 ## 뛰는 높이
var _blow := "slam"
var _struck := false
var _last := ""
var _same := 0
var _cuts := 0.0
var _part := "head"
var _croak := 6.0
var _minding := false
var _beds: Array[Vector4] = []    # 깔고 앉아 풀이 누운 자리: x, z, 반지름, 눕힌 정도. 맨 앞은 지금 앉은 자리다
var _hinted := {}
var _bed := 0
var _spot: Spot
var _solid := AnimatableBody3D.new()
var _shapes: Array[CollisionShape3D] = []
var _voice := AudioStreamPlayer3D.new()
var _wet := AudioStreamPlayer3D.new()
var _lick := AudioStreamPlayer3D.new()
var _spray := CPUParticles3D.new()
var _bubbles := CPUParticles3D.new()


func _ready() -> void:
	here = self
	name = "Toad"
	for group: String in ["beasts", "windblown", "toad"]:
		add_to_group(group)
	_solid.sync_to_physics = false
	add_child(_solid)
	for one: Array in [[1.12, Vector3(0, 1.15, -0.35)], [0.92, Vector3(0, 1.25, 0.95)]]:
		var shape := CollisionShape3D.new()
		shape.shape = SphereShape3D.new()
		shape.shape.radius = one[0]
		shape.position = one[1]
		shape.disabled = true
		_solid.add_child(shape)
		_shapes.append(shape)
	for voice: AudioStreamPlayer3D in [_voice, _wet, _lick]:
		voice.position = Vector3(0, 1.4, 1.2)
		voice.unit_size = 11.0
		voice.max_distance = 130.0
		voice.attenuation_filter_cutoff_hz = 20500.0
		voice.bus = "Outside" if AudioServer.get_bus_index("Outside") >= 0 else "Master"
		add_child(voice)
	_add_spray()
	_beds.resize(6)
	_beds.fill(Vector4.ZERO)
	visible = false
	Memory.keep(self, "toad")
	_hide_in(0)


func remember() -> Dictionary:
	return {slain = slain, taken = taken, at = [global_position.x, global_position.y, global_position.z, _yaw] if state == "dead" else []}


func recall(kept: Dictionary) -> void:
	slain = int(kept.get("slain", -1))
	taken = kept.get("taken", false)
	var at: Array = kept.get("at", [])
	_release()
	_mind(false)
	if is_instance_valid(_spot):
		_spot.queue_free()
	if slain >= 0:
		state = "dead"
		_time = 20.0
		hp = 0.0
		visible = false
		if at.size() == 4:
			global_position = Vector3(at[0], at[1], at[2])
			_yaw = at[3]
		if _body != null:
			_lie()
	else:
		_hide_in(0)
		hp = TOUGH


## 의뢰가 붙을 만한가. 죽은 지 오래되면 다른 것이 자리를 잡는다
func is_back() -> bool:
	if slain >= 0 and Day.count - slain >= RETURN and (_player == null or _player.global_position.distance_to(CENTER) > 150.0):
		slain = -1
		taken = false
		_undress()
		_hide_in(randi() % POOLS.size())
		hp = TOUGH
		_dives = 0
	return slain < 0


# ---------------------------------------------------------------- 싸움이 묻는 것

func is_hunting() -> bool:
	return not state in ["lurk", "dead", "home"] or state == "lurk" and _found


func is_out() -> bool:
	return state == "dead"


func made_of() -> String:
	return "flesh"


func girth() -> float:
	return 0.5 if _part == "tongue" else 1.05


func might() -> float:
	return 3.0


func threat() -> float:
	match state:
		"leap":
			return smoothstep(0.35, 0.95, _time / _span) if _flat(_to - _player.global_position).length() < 3.4 and _next == "face" else 0.0
		"gape":
			return smoothstep(0.5, 0.8, _time)
		"tongue":
			return 1.0
		"snap":
			return smoothstep(0.15, 0.48, _time) if _time < 0.52 and _gap().length() < 4.6 else 0.0
		"puff":
			return smoothstep(0.8, 1.35, _time) * 0.6 if _gap().length() < 8.0 else 0.0
	return 0.0


func is_open() -> bool:
	return state in ["stun", "stuck"]


func doomed() -> bool:
	return state == "stun" and hp > 0.0 and hp <= TOUGH * 0.10


func slain_by(from: Vector3) -> void:
	if state != "dead":
		hp = minf(hp, 0.01)          # 한 번에 잃는 몫에 걸리지 않게 한다
		_take(hp + 1.0, from)


func wind_at() -> Vector3:
	return chest() if visible and state != "dead" else Vector3.INF


## 보는 쪽에서 벨 만한 곳을 고른다. 혀가 나와 있으면 혀가 먼저다
func chest() -> Vector3:
	if _body == null or _player == null:
		return to_global(Vector3(0, 1.2, 0))
	var eye: Vector3 = _player.eye_position()
	var look: Vector3 = -_player.camera().global_basis.z
	var best := Vector3.INF
	var most := -9.0
	for part: Array in _parts(eye):
		var gap: Vector3 = part[1] - eye
		var much: float = gap.normalized().dot(look) - 0.06 * gap.length() + part[2]
		if much > most:
			most = much
			best = part[1]
			_part = part[0]
	return best


func _parts(eye: Vector3) -> Array:
	var out := [["head", _body.spot("head", Vector3(0, 0.62, 0.86)), 0.0]]
	if state != "dead":
		out.append(["throat", _body.spot("neck_2", Vector3(0, 0.30, 0.76)), 0.10 if state == "puff" else -0.04])
	for side: float in [1.0, -1.0]:
		out.append(["leg", _body.spot("wrist_l" if side > 0.0 else "wrist_r"), -0.06])
	var flank := Geometry3D.get_closest_point_to_segment(eye, _body.spot("root", Vector3(0, 0.45, -0.5)), _body.spot("chest", Vector3(0, 0.5, 0.2)))
	out.append(["back", flank + ((eye - flank) * Vector3(1, 0.4, 1)).limit_length(0.9), -0.03])
	if _body.reach > 0.15 and state in ["tongue", "draw", "reel"]:
		var near := Geometry3D.get_closest_point_to_segment(eye + _look_ahead() * 1.1, _body.mouth(), _body.tip())
		if near.distance_to(eye) < 3.2:
			out.append(["tongue", near, 0.5])
	return out


func _look_ahead() -> Vector3:
	return -_player.camera().global_basis.z


# ---------------------------------------------------------------- 매 순간

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var away := _player.global_position.distance_to(CENTER)
	if away > 230.0:
		if _body != null:
			_release()
			_undress()
			visible = false
			if state != "dead":
				_hide_in(_pool)
				hp = TOUGH
			_mind(false)
		if slain >= 0:
			is_back()
		return
	if _body == null:
		if _ahead_files == null:
			_ahead_files = Ahead.new(FILES)
		elif _ahead_files.is_ready():
			_dress()
		return
	visible = _gap().length() < 165.0
	_time += delta
	_body.scorch = move_toward(_body.scorch, 0.0, delta * 0.35)
	_ease(delta)
	match state:
		"lurk": _lurk(delta)
		"rise": _rise(delta)
		"face": _face(delta)
		"crouch": _crouch(delta)
		"leap": _leap(delta)
		"land", "stuck": _landed(delta)
		"gape": _gape(delta)
		"tongue": _shoot(delta)
		"draw": _draw(delta)
		"reel": _reel(delta)
		"snap": _snap(delta)
		"puff": _puff(delta)
		"stun": _stun(delta)
		"sink", "home": _sink(delta)
		"dead": _dead(delta)
	_press_grass(delta)
	_mind(is_hunting())
	if is_hunting() and (_player.wounds.fallen or _gap().length() > HOME) and not state in ["leap", "crouch"]:
		_give_up()
	if state == "dead" and _time > 6.0 and _gap().length() > 50.0:
		return
	rotation = Vector3(0, _yaw, 0)
	_body.line = (WATER - global_position.y) / ToadBody.BIG if _in_water() else -1.0
	_body.move(delta)


## 풀이 눕는 것을 그릴 만큼 가까운가
func is_near() -> bool:
	return _body != null and visible and _gap().length() < 60.0


func trampled() -> PackedVector4Array:
	return PackedVector4Array(_beds)


## 앉은 자리의 갈대는 눕고, 떠난 자리의 것은 천천히 일어선다
func _press_grass(delta: float) -> void:
	var down := not state in ["leap", "lurk"]
	_beds[0] = Vector4(global_position.x, global_position.z, 3.6, move_toward(_beds[0].w if down else 0.0, 1.0 if down else 0.0, delta * 6.0))
	for i in range(1, 6):
		_beds[i].w = maxf(_beds[i].w - delta / 45.0, 0.0)


func _begin(next: String) -> void:
	state = next
	_time = 0.0
	_struck = false
	if next != "reel":
		_release()
	for shape in _shapes:            # 뛰거나 숨은 동안에는 사람을 가두지 않게 비운다
		shape.set_deferred("disabled", next in ["lurk", "rise", "leap", "sink", "home", "land"])


func _dress() -> void:
	_body = ToadBody.new()
	add_child(_body)
	_body.set_process(false)
	if state == "dead":
		_lie()


func _undress() -> void:
	if is_instance_valid(_spot):
		_spot.queue_free()
	if _body != null:
		_body.queue_free()
		_body = null
	_ahead_files = null


func _hide_in(pool: int) -> void:
	_pool = pool
	_found = false
	_begin("lurk")
	_until = 14.0
	global_position = Vector3(POOLS[pool].x, WATER - DEEP, POOLS[pool].z)


func _ahead() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))


func _flat(way: Vector3) -> Vector3:
	return way * Vector3(1, 0, 1)


func _gap() -> Vector3:
	return _flat(_player.global_position - global_position)


func _off(goal: Vector3) -> float:
	var way := goal - global_position
	return angle_difference(_yaw, atan2(way.x, way.z))


func _face_to(goal: Vector3, most: float) -> float:
	var off := _off(goal)
	_yaw = wrapf(_yaw + clampf(off, -most, most), -PI, PI)
	return off


func _in_water() -> bool:
	return Wilds.height(global_position.x, global_position.z) < WATER - 0.05 and global_position.y < WATER + 0.3


func _fierce() -> bool:
	return hp < TOUGH * 0.5


func _mind(danger: bool) -> void:
	if danger == _minding:
		return
	_minding = danger
	if danger and not Memory.risky:
		Memory.save()
	Memory.risky = danger


## 하던 몸짓을 풀어 준다
func _ease(delta: float) -> void:
	var b := _body
	if state != "crouch" and state != "rise":
		b.crouch = move_toward(b.crouch, 0.0, delta * 7.0)
	if state != "leap":
		b.fly = move_toward(b.fly, 0.0, delta * 9.0)
		b.soar = move_toward(b.soar, 0.0, delta * 9.0)
		b.land = move_toward(b.land, 0.0, delta * 9.0)
		b.tilt = move_toward(b.tilt, 0.0, delta * 3.5)
		b.drift = b.drift.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * delta))
	if not state in ["land", "stuck", "stun"]:
		b.squash = move_toward(b.squash, 0.0, delta * 2.5)
	if not state in ["gape", "tongue", "draw", "reel", "snap", "stun", "dead"]:
		b.gape = move_toward(b.gape, 0.0, delta * 3.5)
	if not state in ["tongue", "draw", "reel", "stun", "dead"]:
		b.reach = move_toward(b.reach, 0.0, delta * 6.0)
	if state != "puff":
		b.puff = move_toward(b.puff, 0.12 + 0.10 * sin(_time * 9.0) if state in ["face", "crouch"] else 0.0, delta * 2.2)
	if state != "stun":
		b.daze = move_toward(b.daze, 0.0, delta * 2.0)
	b.shuffle = move_toward(b.shuffle, 0.0, delta * 3.0)
	if state in ["face", "gape", "puff", "crouch", "snap", "lurk"]:
		var off := clampf(_off(_player.global_position), -0.9, 0.9)
		var up := clampf((_player.eye_position().y - global_position.y - 1.5) / maxf(_gap().length(), 1.0), -0.4, 0.5)
		b.gaze = b.gaze.lerp(Vector2(off, up), 1.0 - exp(-4.0 * delta))
	else:
		b.gaze = b.gaze.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))


# ---------------------------------------------------------------- 숨기

## 웅덩이에 가라앉아 기다린다. 보지 않을 때만 이쪽으로 몸을 돌린다
func _lurk(delta: float) -> void:
	var gap := _gap().length()
	var seen: bool = _player.is_facing(global_position + Vector3(0, 1.8, 0))
	if not seen and gap < 70.0:
		_face_to(_player.global_position, 0.35 * delta)
	_croak -= delta
	if _croak < 0.0 and gap < 95.0:
		_croak = randf_range(7.0, 13.0)
		if gap > 13.0:
			_say("croak_%d" % randi_range(1, 2), 4.0)
			_body.puff = 0.5
	_bubbles.emitting = gap < 45.0
	_bubbles.global_position = global_position + _ahead() * 2.5 + Vector3(0, DEEP + 0.03, 0)
	if not _found and gap > 48.0 and not seen:      # 가까운 웅덩이로 소리 없이 옮긴다
		var best := _nearest(_player.global_position)
		if best != _pool and _flat(POOLS[best] - _player.global_position).length() > 34.0:
			_hide_in(best)
	if gap < 30.0:
		_tell("island", "갈대섬 하나가 조금 전과 다른 곳을 보고 있는 것 같다.") if gap < 22.0 and not _found and seen else null
	if _player.wounds.fallen or absf(_player.global_position.y - WATER) > 6.0:
		return
	var sly: bool = _player.low and not _found
	if gap < (4.5 if sly else 10.0) or _found and _time > _until and gap < 60.0:
		_begin("rise")
		_say("rise", 6.0)
		_splash(1.0)


## 물이 불룩 솟는다. 이때 비켜서면 덮치기를 피할 수 있다
func _rise(delta: float) -> void:
	_bubbles.emitting = false
	var floor_ := _ground(global_position)
	global_position.y = lerpf(WATER - DEEP, floor_, smoothstep(0.0, 0.5, _time))
	_face_to(_player.global_position, 4.0 * delta)
	_body.crouch = smoothstep(0.1, 0.45, _time)
	_shake(0.02)
	if _time > 0.5:
		get_tree().call_group("notebook", "learn", "toad")
		_tell("rise", "갈대섬이 일어섰다! 갈대등이다.")
		_blow = "pounce"
		_next = "face"
		_spring(_land_near(), 1.5)


func _nearest(to: Vector3) -> int:
	var best := 0
	for i in POOLS.size():
		if _flat(POOLS[i] - to).length() < _flat(POOLS[best] - to).length():
			best = i
	return best


## 피를 흘리면 떨어진 웅덩이로 뛰어들어 다시 숨는다
func _dive() -> void:
	_dives += 1
	var best := -1
	var most := -INF
	for i in POOLS.size():
		var from := _flat(POOLS[i] - global_position).length()
		var to := _flat(POOLS[i] - _player.global_position).length()
		var worth := minf(to, 30.0) - maxf(from - 34.0, 0.0) * 1.2 - maxf(to - 36.0, 0.0) * 1.2 + randf() * 5.0
		if from > 12.0 and worth > most:
			most = worth
			best = i
	_pool = best
	_next = "sink"
	_begin("crouch")
	_until = 0.45


func _give_up() -> void:
	_pool = _nearest(global_position)
	_next = "home"
	if _flat(POOLS[_pool] - global_position).length() < 4.0:
		_begin("home")
	else:
		_begin("crouch")
		_until = 0.6


## 물속으로 가라앉는다
func _sink(delta: float) -> void:
	global_position.y = move_toward(global_position.y, WATER - DEEP, delta * 1.5)
	if global_position.y <= WATER - DEEP + 0.01:
		var hunted := state == "sink"
		_hide_in(_pool)
		_found = hunted
		_until = 9.0 if _fierce() else 13.0
		if hunted:
			_tell("dive", "다른 웅덩이로 뛰어들었다. 갈대섬 가운데 하나가 갈대등이다. 거품이 이는 곳을 찾자.")
		else:
			hp = TOUGH
			_dives = 0


# ---------------------------------------------------------------- 고르기와 뛰기

func _face(delta: float) -> void:
	var off := absf(_off(_player.global_position))
	if off > 0.12:
		_face_to(_player.global_position, 2.1 * delta)
		_body.shuffle = minf(_body.shuffle + delta * 6.0, 1.0) if off > 0.3 else _body.shuffle
	if _time < _until or off > 0.55 and _time < 2.2:
		return
	if _dives == 0 and hp < TOUGH * 0.66 or _dives == 1 and hp < TOUGH * 0.33:
		_dive()
		return
	var gap := _gap().length()
	var able := {}
	if gap < 4.2:
		able = {"snap": 3.0, "leap": 0.8, "puff": 1.3, "back": 1.5}
	elif gap < TONGUE - 0.6:
		able = {"gape": 2.6, "leap": 2.2, "puff": 0.5 if gap < 7.0 else 0.0}
	else:
		able = {"leap": 1.0}
	if _same >= 2 and able.size() > 1:
		able.erase(_last)
	var sum := 0.0
	for way: String in able:
		sum += able[way]
	var at := randf() * sum
	for way: String in able:
		at -= able[way]
		if at <= 0.0:
			_choose(way)
			return
	_choose("leap")


func _choose(way: String) -> void:
	_same = _same + 1 if way == _last else 1
	_last = way
	match way:
		"leap":
			_next = "face"
			_blow = "slam"
			_until = 0.62 if _fierce() else 0.80
			_begin("crouch")
			_say("grunt_%d" % randi_range(1, 2), 2.0)
		"back":                          # 물러나 뛰어 혀로 노린다
			_next = "gape"
			_until = 0.35
			_begin("crouch")
		"gape":
			_begin("gape")
			_say("gurgle", 3.0)
		"puff":
			_begin("puff")
			_say("swell", 4.0)
		"snap":
			_begin("snap")
			_say("grunt_%d" % randi_range(1, 2), 3.0)


func _crouch(delta: float) -> void:
	var fleeing := _next in ["sink", "home"]
	var goal := POOLS[_pool] if fleeing else _player.global_position
	_face_to(goal, (6.0 if fleeing else 3.0) * delta)
	_body.crouch = smoothstep(0.0, _until * 0.8, _time)
	if _time > _until:
		if _next == "gape":
			_spring(_land_back(), 1.8)
		elif fleeing:
			var hop := _flat(goal - global_position)
			_spring(goal if hop.length() < 24.0 else global_position + hop.normalized() * 22.0, 3.6)
		else:
			_spring(_land_near(), 2.6)


## 내려앉을 자리: 걸어가는 쪽을 조금 앞질러 노린다. 바위나 나무는 비켜 간다
func _land_near() -> Vector3:
	var goal: Vector3 = _player.global_position + _flat(_player.velocity).limit_length(4.0) * 0.45
	var hop := _flat(goal - global_position)
	goal = global_position + hop.limit_length(maxf(minf(hop.length() - 0.9, 14.5), 0.6))
	for turn: float in [0.0, 0.25, -0.25, 0.5, -0.5]:
		var at := global_position + _flat(goal - global_position).rotated(Vector3.UP, turn)
		if _is_clear(at):
			return at
	return goal


## 마주 본 채 뒤로 물러날 자리
func _land_back() -> Vector3:
	var way := _gap().normalized() * -7.0
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var at := global_position + way.rotated(Vector3.UP, turn)
		if _is_clear(at) and absf(_ground(at) - global_position.y) < 2.2:
			return at
	return global_position


func _is_clear(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = SphereShape3D.new()
	query.shape.radius = 1.0
	query.transform.origin = Vector3(at.x, _ground(at) + 1.9, at.z)
	query.exclude = [_player.get_rid(), _solid.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _spring(to: Vector3, arch: float) -> void:
	_from = global_position
	_to = Vector3(to.x, _ground(to), to.z)
	var far := _flat(_to - _from).length()
	_span = 0.50 + far * 0.026
	_arch = arch * lerpf(0.75, 1.15, clampf(far / 16.0, 0.0, 1.0))
	if _in_water():
		_splash(1.0)
	_beds[1 + _bed % 5] = Vector4(_from.x, _from.z, 3.6, 1.0)
	_bed += 1
	_begin("leap")
	_play(_wet, "leap", 4.0)


func _leap(delta: float) -> void:
	var t := minf(_time / _span, 1.0)
	var was := global_position
	var at := _from.lerp(_to, t)
	at.y += _arch * 4.0 * t * (1.0 - t)
	global_position = at
	_body.drift = (at - was) / maxf(delta, 0.001)
	_body.crouch = 0.0
	_body.fly = smoothstep(0.0, 0.12, t)
	_body.soar = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.42, 0.80, t))
	_body.land = smoothstep(0.45, 0.85, t)
	_body.tilt = lerpf(-0.55, 0.42, smoothstep(0.05, 0.92, t))
	if t >= 1.0:
		_touch_down()


## 땅이 울리게 내려앉는다
func _touch_down() -> void:
	global_position = _to
	_body.squash = 1.0
	_play(_wet, "land", 8.0)
	_shake(0.10)
	_splash(1.6 if _in_water() else 0.7)
	if _next == "gape":
		_begin("gape")
		_say("gurgle", 3.0)
		return
	if _next != "face":
		var pool := _flat(POOLS[_pool] - global_position).length()
		if pool > 3.0:                   # 웅덩이까지 한 번 더 뛴다
			_begin("crouch")
			_until = 0.15
		else:
			_begin(_next)
		return
	if hp < TOUGH * 0.7:
		_rain_mud()
	var gap := _gap()
	var hit := false
	if gap.length() < 2.9 and _player.global_position.y - global_position.y < 2.2:
		hit = _harm(_blow)
		_player.throw_self(gap.normalized() if gap.length() > 0.2 else _ahead(), 9.0)
	elif gap.length() < 5.2 and _player.is_on_floor():
		_harm("splash")
	if state != "leap":                  # 방패에 쳐 내졌다
		return
	_begin("land" if hit else "stuck")
	if not hit:
		_until = 1.15 if _fierce() else 1.6
		_tell("stuck", "빗나간 발이 진흙에 깊이 박혔다. 지금이다!")
	else:
		_until = 0.7


## 내려앉은 몸이 진흙을 하늘 높이 튀긴다. 덩이가 둘레에 떨어진다
func _rain_mud() -> void:
	_tell("mud", "튀어 오른 진흙이 쏟아진다. 어두워지는 자리를 비켜야 한다!")
	for i in (7 if _fierce() else 5):
		var at := _player.global_position + Vector3(randf_range(-4.0, 4.0), 0, randf_range(-4.0, 4.0)) * float(i > 0)
		if _flat(at - global_position).length() < 2.6:
			continue
		at.y = _ground(at)
		if _in_water() and at.y < WATER:
			at.y = WATER
		StoneFall.drop(get_parent(), at, HURT.mud, "toad", null, _player, "mud", 1.0, 0.25 + i * 0.16)


func _landed(delta: float) -> void:
	_body.squash = move_toward(_body.squash, 0.45 if state == "stuck" and _time < _until - 0.35 else 0.0, delta * 1.8)
	if state == "stuck":
		_body.shuffle = 0.35 * absf(sin(_time * 7.0))
	if _time > _until:
		_rest_a_bit()


func _rest_a_bit() -> void:
	_begin("face")
	_until = randf_range(0.35, 0.7) if _fierce() else randf_range(0.6, 1.1)


# ---------------------------------------------------------------- 혀

func _gape(delta: float) -> void:
	_body.gape = smoothstep(0.0, 0.55, _time)
	if _time < 0.68:
		_face_to(_player.global_position, 2.6 * delta)
		_body.prey = _player.eye_position() - Vector3(0, 0.45, 0) + _flat(_player.velocity).limit_length(4.0) * 0.12
	elif _time > 0.80:
		var from := _body.mouth()
		var way := _body.prey - from
		_body.prey = from + way.normalized() * minf(way.length() + 1.2, TONGUE)
		_cuts = 0.0
		_begin("tongue")
		_play(_lick, "tongue", 6.0)


func _shoot(delta: float) -> void:
	var from := _body.mouth()
	var far := maxf(from.distance_to(_body.prey), 0.5)
	var was := _body.reach
	_body.reach = minf(was + 46.0 * delta / far, 1.0)
	var chest_: Vector3 = _player.eye_position() - Vector3(0, 0.45, 0)
	var near := Geometry3D.get_closest_point_to_segment(chest_, from.lerp(_body.prey, was), _body.tip())
	if not _struck and near.distance_to(chest_) < 0.75:
		_struck = true
		_caught()
		return
	var query := PhysicsRayQueryParameters3D.create(from.lerp(_body.prey, was), _body.tip())
	query.exclude = [_player.get_rid(), _solid.get_rid()]
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if wall and _body.reach > 0.25 and absf(wall.normal.y) < 0.6:
		_body.prey = wall.position
		_body.reach = 1.0
		_tell("glued", "혀가 들러붙어 떨어지지 않는다!")
		_stagger(2.2)
		return
	if _body.reach >= 1.0 and _time > 0.12:
		_begin("draw")


func _caught() -> void:
	var guarded: bool = _player.blade.guarding
	if _player.sidestep.evades(self):
		return
	_harm("lash")
	if state != "tongue" or _player.wounds.fallen:       # 방패로 쳐 냈다
		return
	if guarded or _player.riding.is_on():
		_begin("draw")
		return
	_begin("reel")
	_play(_lick, "stick", 5.0)
	_tell("reel", "혀에 감겼다! 끌려가기 전에 혀를 베자.")


func _draw(delta: float) -> void:
	_body.reach = move_toward(_body.reach, 0.0, delta * 2.6)
	_body.gape = maxf(_body.reach, 0.25)
	if _body.reach <= 0.0:
		_rest_a_bit()


## 감긴 채 입으로 끌려간다
func _reel(delta: float) -> void:
	_body.prey = _player.eye_position() - Vector3(0, 0.45, 0)
	_body.reach = 1.0
	_body.gape = 1.0
	_face_to(_player.global_position, 2.0 * delta)
	var gap := _gap()
	_player.tow = gap.normalized() * -PULL * smoothstep(0.0, 0.3, _time)
	_player.quake(0.012)
	if gap.length() < 2.75:
		_release()
		_harm("swallow")
		_player.throw_self(gap.normalized(), 10.0)
		if state == "reel":
			_body.reach = 0.0
			_body.gape = 0.0
			_play(_lick, "snap", 6.0)
			_begin("land")
			_until = 0.9
	elif _time > 4.0:
		_begin("draw")


func _release() -> void:
	if _player != null:
		_player.tow = Vector3.ZERO


func _sever() -> void:
	_release()
	_body.reach = 0.0
	_splash(0.3)
	_player.slow(0.35, 0.35)
	_tell("sever", "혀가 끊어졌다! 갈대등이 몸부림친다.")
	_take(9.0, _player.global_position)
	if state != "dead":
		_stagger(3.0)


# ---------------------------------------------------------------- 물기, 울음, 비틀거림

func _snap(delta: float) -> void:
	_body.gape = smoothstep(0.0, 0.42, _time) if _time < 0.5 else 1.0 - smoothstep(0.50, 0.58, _time)
	if _time < 0.42:
		_face_to(_player.global_position, 2.4 * delta)
		_body.crouch = smoothstep(0.0, 0.4, _time) * 0.6
	elif _time < 0.58:
		var step := _ahead() * 6.0 * delta
		if _gap().length() > 2.3:
			global_position += step
			global_position.y = _ground(global_position)
		_body.tilt = 0.12
	if not _struck and _time >= 0.5:
		_struck = true
		_play(_lick, "snap", 6.0)
		if _gap().length() < 4.0 and absf(_off(_player.global_position)) < 0.75 and _player.global_position.y - global_position.y < 2.2:
			_harm("snap")
	if state == "snap" and _time > 1.25:
		_rest_a_bit()


## 목을 부풀렸다가 터뜨리듯 운다. 둘레의 것이 밀려난다
func _puff(delta: float) -> void:
	_face_to(_player.global_position, 1.0 * delta)
	_body.puff = smoothstep(0.0, 1.1, _time) * (1.0 + 0.05 * sin(_time * 40.0))
	_tell("puff", "목이 터질 듯이 부풀었다. 저기를 찌르면!") if _time > 0.3 else null
	if _time > 1.45:
		_body.puff = 0.0
		_body.gape = 1.0
		_say("boom", 10.0)
		_shake(0.12)
		_splash(0.8)
		var gap := _gap()
		if gap.length() < 9.0:
			_harm("boom")
			_player.throw_self(gap.normalized(), lerpf(13.0, 6.0, gap.length() / 9.0))
		_begin("land")
		_until = 0.8


func _burst_throat() -> void:
	_body.puff = 0.0
	_play(_lick, "pop", 8.0)
	_player.slow(0.35, 0.3)
	_stagger(2.8)


func _stagger(time: float) -> void:
	_until = time
	_say("hurt_%d" % randi_range(1, 2), 6.0)
	_begin("stun")


func _stun(delta: float) -> void:
	_body.daze = move_toward(_body.daze, 1.0 if _time < _until - 0.5 else 0.0, delta * 3.0)
	_body.gape = move_toward(_body.gape, 0.55, delta * 2.0)
	_body.squash = move_toward(_body.squash, 0.6 if _time < _until - 0.4 else 0.0, delta * 2.0)
	if _body.reach > 0.9 and _time < _until - 0.5:        # 벽에 붙은 혀
		return
	_body.reach = move_toward(_body.reach, 0.0, delta * 2.5)
	if _time > _until:
		_rest_a_bit()


func _harm(how: String) -> bool:
	var before: float = _player.wounds.health
	_player.wounds.hurt(HURT[how] * randf_range(0.93, 1.07), global_position + Vector3(0, 1.2, 0), "toad", self)
	return _player.wounds.health < before - 0.01


# ---------------------------------------------------------------- 맞았을 때

func parried() -> void:
	if state == "tongue":
		_body.reach = 0.0
		_tell("parry", "방패에 맞은 혀가 튕겨 제 얼굴을 쳤다.")
	if state in ["tongue", "snap", "leap"]:
		_stagger(2.4)


func shoved(_from_: Vector3, power: float) -> void:
	if state in ["gape", "face"] and power > 0.9:
		_stagger(0.8)


func dazzled(_from_: Vector3, power: float) -> void:
	if state in ["face", "gape", "crouch", "puff", "snap", "reel"]:
		_tell("dazzle", "늪의 어둠에 익은 큰 눈이 빛에 질끈 감겼다.")
		_stagger(1.5 * power)


## 뛰어오른 것을 바람으로 치면 떨어진다
func blow(_from_: Vector3, power: float) -> void:
	if state == "leap" and _next == "face" and power > 0.5:
		_to = global_position
		_to.y = _ground(_to)
		global_position = _to
		_body.squash = 1.0
		_play(_wet, "land", 8.0)
		_splash(1.0)
		_tell("blown", "바람에 균형을 잃고 떨어졌다!")
		_stagger(2.4)
	elif state == "reel" and power > 0.5:
		_begin("draw")


func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state == "dead":
		return true
	if state in ["lurk", "home", "sink"]:
		_flush(from, power * 1.8)
		return true
	if state == "rise":
		return false
	match _part:
		"tongue":
			if state in ["tongue", "draw", "reel"]:
				_cuts += 2.0 if heavy else 1.0
				if _cuts >= TIE:
					_sever()
				else:
					_take(power * 0.6, from)
				return true
		"throat":
			_take(power * (1.45 if is_open() else 1.2), from)
			if state == "puff" and _body.puff > 0.35:
				_tell("pop", "부푼 목이 터졌다!")
				_take(7.0, from)
				if state != "dead":
					_burst_throat()
			return true
		"back":
			_tell("mud", "등에 앉은 진흙과 뿌리가 칼을 붙잡는다. 머리와 목을 노리자.")
			_take(power * (0.8 if is_open() else 0.5), from)
			return true
		"leg":
			_take(power * (1.1 if is_open() else 0.75), from)
			return true
	_take(power * (1.4 if is_open() else 1.0), from)
	return true


## 숨은 것을 찾아내 먼저 쳤다
func _flush(from: Vector3, much: float) -> void:
	_tell("flush", "찾았다! 갈대섬이 비명을 지르며 솟구친다.")
	get_tree().call_group("notebook", "learn", "toad")
	_bubbles.emitting = false
	global_position.y = _ground(global_position)
	_splash(1.4)
	_take(much, from)
	if state != "dead":
		_stagger(1.6)


## 등의 마른 갈대에 불이 붙는다. 부푼 목에는 늪의 가스가 차 있다
func burn(from: Vector3, _fire := true) -> void:
	if state in ["dead", "rise"]:
		return
	_body.scorch = 1.0
	var much := 1.5 * Foe.burn(self)
	if state in ["lurk", "home", "sink"]:
		_flush(from, much * 1.5)
	elif state == "puff" and _body.puff > 0.35:
		_tell("gas", "목에 찬 늪의 가스에 불이 붙었다!")
		_take(much * 5.0 + 4.0, from)
		if state != "dead":
			_burst_throat()
	else:
		_take(much, from)


func smoulder() -> void:
	_body.scorch = maxf(_body.scorch, 0.5)


func notice() -> void:
	if state == "lurk" and _gap().length() < 14.0:
		_begin("rise")


func _take(amount: float, _from_: Vector3) -> void:
	hp -= Foe.bear(self, amount, TOUGH)
	if hp <= 0.0:
		_die()
	elif amount > 0.7 and not _voice.playing:
		_say("hurt_%d" % randi_range(1, 2), 2.0)


# ---------------------------------------------------------------- 죽음

func _die() -> void:
	if state == "dead":
		return
	slain = Day.count
	taken = false
	hp = 0.0
	_bubbles.emitting = false
	_say("die", 9.0)
	_begin("dead")
	_mind(false)
	Requests.count_deed("hunt", "toad")
	get_tree().call_group("notice", "tell", "갈대등이 쓰러졌다. 늪이 처음으로 조용해졌다.")
	slain_now.emit()
	_offer()


func _dead(delta: float) -> void:
	_body.limp = move_toward(_body.limp, 1.0, delta * (0.5 + 1.6 * _body.limp))
	_body.gape = move_toward(_body.gape, 0.38, delta)
	_body.puff = 0.0
	global_position.y = move_toward(global_position.y, _ground(global_position), delta * 6.0)
	_body.prey = _body.mouth() + _ahead() * 1.5 - Vector3(0, 0.75, 0)
	_body.reach = move_toward(_body.reach, 0.9, delta * 0.8) if _time > 0.8 else move_toward(_body.reach, 0.0, delta * 4.0)


## 이미 쓰러뜨린 것으로 놓는다
func _lie() -> void:
	_body.limp = 1.0
	_begin("dead")
	_time = 20.0
	_offer()


func _offer() -> void:
	if taken or is_instance_valid(_spot):
		return
	_spot = Spot.new(Vector3(0, 0.9, 1.5), 4.4, func() -> String: return "배 속 뒤지기" if state == "dead" and _time > 2.2 else "")
	_spot.used.connect(_gut)
	add_child(_spot)


## 삼킨 사람들의 물건이 배 속에 남아 있다
func _gut() -> void:
	taken = true
	_spot.queue_free()
	Gear.gain({"toadskin": 4, "scrap": 5, "blue": 1}, "녹슨 칼과 쇠붙이가 쏟아져 나왔다. ")
	Purse.gain(45)
	if not Gear.owned.has("bell"):
		var first: bool = Gear.worn.relic == ""
		Gear.owned["bell"] = {fine = 0, wear = 0.0}
		if first:
			Gear.worn.relic = "bell"
		get_tree().call_group("notice", "tell", "유물을 얻었다: %s. %s%s" % [Gear.KINDS.bell.name, Gear.KINDS.bell.boon, "" if first else " 가방의 장비 보기에서 바꿔 지닐 수 있다."])
		get_tree().call_group("notebook", "learn", "relic")


# ---------------------------------------------------------------- 보이고 들리는 것

func _ground(at: Vector3) -> float:
	return Wilds.height(at.x, at.z) - 0.04


func _shake(much: float) -> void:
	_player.quake(much * clampf(1.2 - _gap().length() / 22.0, 0.0, 1.0))


func _say(sound: String, louder: float) -> void:
	_play(_voice, sound, louder)


func _play(where: AudioStreamPlayer3D, sound: String, louder: float) -> void:
	where.stream = load("res://beasts/sounds/toad_%s.ogg" % sound)
	where.pitch_scale = randf_range(0.95, 1.05)
	where.volume_db = louder
	where.play()


func _tell(key: String, words: String) -> void:
	if not _hinted.has(key):
		_hinted[key] = true
		get_tree().call_group("notice", "tell", words)


## 물이나 진흙이 튄다
func _splash(much: float) -> void:
	var wet := Wilds.height(global_position.x, global_position.z) < WATER - 0.05
	_spray.global_position = Vector3(global_position.x, WATER if wet else _ground(global_position) + 0.1, global_position.z)
	_spray.color = Color(0.42, 0.45, 0.40, 0.8) if wet else Color(0.10, 0.075, 0.05)
	_spray.initial_velocity_max = 3.0 + 4.5 * much
	_spray.restart()


func _add_spray() -> void:
	_spray.top_level = true
	_spray.emitting = false
	_spray.one_shot = true
	_spray.explosiveness = 0.94
	_spray.amount = 90
	_spray.lifetime = 1.1
	_spray.local_coords = false
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_spray.emission_ring_axis = Vector3.UP
	_spray.emission_ring_radius = 2.1
	_spray.emission_ring_inner_radius = 1.0
	_spray.emission_ring_height = 0.1
	_spray.direction = Vector3.UP
	_spray.spread = 38.0
	_spray.gravity = Vector3(0, -9.8, 0)
	_spray.initial_velocity_min = 2.0
	_spray.initial_velocity_max = 6.0
	_spray.scale_amount_min = 0.25
	_spray.scale_amount_max = 1.5
	_spray.color_ramp = Speck.fade([[0.0, 0.0], [0.08, 0.7], [0.6, 0.45], [1.0, 0.0]])
	_spray.mesh = Speck.mesh(0.20)
	add_child(_spray)
	_bubbles.top_level = true
	_bubbles.emitting = false
	_bubbles.amount = 14
	_bubbles.lifetime = 0.9
	_bubbles.local_coords = false
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_bubbles.emission_ring_axis = Vector3.UP
	_bubbles.emission_ring_radius = 0.55
	_bubbles.emission_ring_inner_radius = 0.0
	_bubbles.emission_ring_height = 0.0
	_bubbles.gravity = Vector3.ZERO
	_bubbles.initial_velocity_max = 0.05
	_bubbles.scale_amount_min = 0.4
	_bubbles.scale_amount_max = 1.3
	_bubbles.color = Color(0.62, 0.66, 0.58, 0.75)
	_bubbles.color_ramp = Speck.fade([[0.0, 0.0], [0.25, 0.8], [0.85, 0.7], [1.0, 0.0]])
	_bubbles.mesh = Speck.mesh(0.09)
	add_child(_bubbles)
