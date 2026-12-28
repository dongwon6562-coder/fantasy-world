class_name Tracks
extends Node3D
## 숲 바닥에 남은 발굽 자국과 핏자국. 오래될수록 흐려지고 비가 오면 씻긴다. 가까이서 내려다보면 살펴볼 수 있다.
## 자국은 가장 오래된 것부터 새것으로 바꿔 쓴다.

const MOST := 900
const LASTS := 900.0             ## 이만큼 지나면 다 지워진다(초)
const PRINT := 0
const BLOOD := 1
const BED := 2
const SIZES := [0.105, 0.25, 1.35]
const KEEN := 45.0               ## 한 번 살펴보면 이만큼은 자국이 눈에 잘 들어온다

var _marks: Array = []           # {at, yaw, what, born, much, by}
var _next := 0
var _many := MultiMeshInstance3D.new()
var _look := ShaderMaterial.new()
var _spot := Spot.new(Vector3.ZERO, 2.6, _label)
var _near := -1                  # 지금 살펴볼 수 있는 자국
var _fade_at := 0
var _keen := 0.0
var _wait := 0.0
var _clock := 0.0
var _busy := false


func _ready() -> void:
	_look.shader = load("res://hunt/tracks.gdshader")
	_look.render_priority = 1
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = plane
	many.instance_count = MOST
	many.visible_instance_count = 0
	_many.multimesh = many
	_many.material_override = _look
	_many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_many.custom_aabb = AABB(Vector3(-60, -12, -140), Vector3(110, 20, 110))
	add_child(_many)
	_spot.used.connect(_study)
	add_child(_spot)


func clear() -> void:
	_marks.clear()
	_next = 0
	_many.multimesh.visible_instance_count = 0


## 가장 가까운 발자국의 자리. 없으면 INF
func nearest(from: Vector3) -> Vector3:
	var best := Vector3.INF
	for one in _marks:
		if _strength(one) > 0.12 and (not best.is_finite() or from.distance_to(one.at) < from.distance_to(best)):
			best = one.at
	return best


func clock() -> float:
	return _clock


## 자국 하나. ago는 이미 지난 시간, by는 남긴 사슴
func leave(what: int, at: Vector3, yaw: float, by: Deer, much := 1.0, ago := 0.0) -> void:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.2, 0), at - Vector3(0, 2.5, 0))
	if by.body != null:
		query.exclude = by.body._mine()
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.normal.y < 0.6 or hit.collider is CharacterBody3D or hit.collider is AnimatableBody3D:
		return
	if what == PRINT and hit.collider.get_parent() != Herd.here.get_parent():      # 유적의 돌바닥에는 찍히지 않는다
		return
	var water: Vector3 = Herd.here.get_parent().on_stream(hit.position)      # 물속에는 남지 않는다
	if Vector2(water.x - hit.position.x, water.z - hit.position.z).length() < 0.6 and hit.position.y < water.y + 0.02:
		return
	var one := {at = hit.position, yaw = yaw, what = what, born = _clock - ago, much = much, by = by}
	var i := _next
	if i < _marks.size():
		_marks[i] = one
	else:
		_marks.append(one)
	_next = (_next + 1) % MOST
	var up: Vector3 = hit.normal
	var front := Vector3(sin(yaw), 0, cos(yaw))
	front = (front - up * front.dot(up)).normalized()
	var size: float = SIZES[what] * randf_range(0.92, 1.12) * (randf_range(0.6, 1.5) if what == BLOOD else 1.0)
	var basis := Basis(up.cross(front), up, front) * Basis.from_scale(Vector3(size, 1.0, size * (1.15 if what == PRINT else 1.0)))
	_many.multimesh.set_instance_transform(i, Transform3D(basis, hit.position + up * (0.012 + 0.0004 * (i % 7))))
	_many.multimesh.set_instance_custom_data(i, Color(what, _strength(one), randf(), 0))
	_many.multimesh.visible_instance_count = _marks.size()


func _strength(one: Dictionary) -> float:
	var age: float = (_clock - one.born) / LASTS
	return one.much * clampf(1.0 - age * age, 0.0, 1.0) * lerpf(1.0, 0.72, smoothstep(0.0, 0.3, age))


func _process(delta: float) -> void:
	_clock += delta * (1.0 + 5.0 * Weather.rain)      # 비가 씻어 낸다
	_keen = maxf(_keen - delta, 0.0)
	_look.set_shader_parameter("keen", smoothstep(0.0, 4.0, _keen))
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.35
	for i in 90:                     # 조금씩 돌아가며 흐려지게 한다
		if _marks.is_empty():
			break
		_fade_at = (_fade_at + 1) % _marks.size()
		var kept := _many.multimesh.get_instance_custom_data(_fade_at)
		kept.g = _strength(_marks[_fade_at])
		_many.multimesh.set_instance_custom_data(_fade_at, kept)
	_seek()

## 발밑에서 가장 가까운 자국에 살펴보는 단추를 단다
func _seek() -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	_near = -1
	if player == null or _busy or player.bow.pull > 0.0:
		return
	var best := 2.2
	for i in _marks.size():
		var one: Dictionary = _marks[i]
		var gap: float = one.at.distance_to(player.global_position) - (0.6 if one.what == BLOOD else 0.0)
		if gap < best and _strength(one) > 0.12:
			best = gap
			_near = i
	if _near >= 0:
		_spot.global_position = _marks[_near].at


func _label() -> String:
	return "" if _near < 0 or _keen > KEEN - 12.0 else "핏자국 살펴보기" if _marks[_near].what == BLOOD else "누웠던 자리 살펴보기" if _marks[_near].what == BED else "발자국 살펴보기"


const WAYS := ["남쪽", "남동쪽", "동쪽", "북동쪽", "북쪽", "북서쪽", "서쪽", "남서쪽"]


func _study() -> void:
	if _near < 0:
		return
	var one: Dictionary = _marks[_near]
	_busy = true
	_keen = KEEN
	var player := get_tree().get_first_node_in_group("player")
	player.kneel(one.at, 1.5, 0.72)
	await get_tree().create_timer(1.1).timeout
	_busy = false
	get_tree().call_group("notice", "tell", words(one))
	get_tree().call_group("notice", "tell", wind_words(player))
	get_tree().call_group("notebook", "learn", "track")


## 자국에서 읽어 낸 것
func words(one: Dictionary) -> String:
	var age: float = _clock - one.born
	var way: String = WAYS[posmod(roundi(one.yaw / (PI / 4.0)), 8)]
	var many := {}
	for other: Dictionary in _marks:
		if other.what == PRINT and other.at.distance_to(one.at) < 5.0 and absf(other.born - one.born) < 60.0:
			many[other.by] = true
	if one.what == BLOOD:
		return "핏자국이다. %s %s으로 갔다." % ["아직 젖어 있다." if age < 40.0 else "가장자리가 마르기 시작했다." if age < 200.0 else "거의 말랐다.", way]
	if one.what == BED:
		return "풀이 눌려 있다. 여기 누워 쉬었다. " + ("아직 따뜻하다." if age < 60.0 else "이미 식었다.")
	var fresh := "방금" if age < 60.0 else "얼마 전" if age < 240.0 else "한참 전에"
	return "사슴 발자국이다. %s%s %s %s으로 갔다." % ["여럿이" if many.size() > 1 else "한 마리가", " 놀라 뛰어서" if one.much > 1.05 else "", fresh, way]


## 지금 바람이 불어오는 쪽을 플레이어가 보는 방향에 견주어 말한다
func wind_words(player: Node3D) -> String:
	var way: Vector3 = player.global_basis.inverse() * Herd.here.breeze
	if absf(way.z) > absf(way.x):
		return "바람이 얼굴로 불어온다. 이대로 가면 냄새가 앞으로 가지 않는다." if way.z > 0.0 else "바람이 등 뒤에서 분다. 냄새가 앞으로 날아간다."
	return "바람이 %s에서 분다." % ("왼쪽" if way.x > 0.0 else "오른쪽")
