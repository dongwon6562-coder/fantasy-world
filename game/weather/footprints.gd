class_name Footprints
extends Node3D
## 눈 위의 발자국과 추운 날의 입김. 나와 가까이 있는 사람들이 걸으면 눈에 자국이 남고, 눈이 더 내리면 덮인다.
## 자국은 가장 오래된 것부터 새것으로 바꿔 쓴다.

const MOST := 700
const STEP := 0.68               ## 한 걸음
const RIDE := 1.05               ## 말의 걸음
const NEAR := 16.0               ## 이보다 가까운 사람의 발자국만 남긴다
const ASIDE := 0.10              ## 두 발 사이의 절반
const DEEP := 0.22               ## 이만큼은 쌓여야 자국이 남는다
const BREATHERS := 4             ## 입김이 보이는 가까운 사람의 수
const COLD := 0.35               ## 이보다 추우면 입김이 난다

static var here: Footprints

var _many := MultiMeshInstance3D.new()
var _born: Array[float] = []     # 자국마다 새겨진 때(내린 눈으로 센다)
var _much: Array[Color] = []
var _next := 0
var _buried := 0.0               # 지금까지 내린 눈
var _walkers := {}               # 걷는 이: [마지막으로 디딘 자리, 왼발인가]
var _wait := 0.0
var _fade_at := 0
var _breaths: Array[GPUParticles3D] = []
var _breath_in := 0.0


func _ready() -> void:
	here = self
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = plane
	many.instance_count = MOST
	many.visible_instance_count = 0
	_many.multimesh = many
	var look := ShaderMaterial.new()
	look.shader = load("res://weather/shaders/footprint.gdshader")
	look.render_priority = 1
	_many.material_override = look
	_many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_many.custom_aabb = AABB(Vector3(-500, -60, -400), Vector3(700, 300, 600))
	add_child(_many)
	for i in BREATHERS + 1:
		_breaths.append(_puff(i == BREATHERS))


func _process(delta: float) -> void:
	_breathe(delta)
	if Weather.snow < 0.05 and _born.size() > 0:
		_born.clear()
		_much.clear()
		_next = 0
		_many.multimesh.visible_instance_count = 0
	if Weather.snow < DEEP:
		return
	_buried += delta * Day.hurry * Weather.snowfall / 90.0
	for i in mini(12, _born.size()):       # 새로 내린 눈이 천천히 덮는다
		_fade_at = (_fade_at + 1) % _born.size()
		_many.multimesh.set_instance_custom_data(_fade_at, _shade(_fade_at))
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.07
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	_follow(player, RIDE if player.riding.is_on() else STEP, player.is_on_floor() or player.riding.is_on())
	for person in people_near(player.global_position, NEAR):
		_follow(person, STEP, true)


## 가까이 있는 사람들. 가까운 차례로
func people_near(at: Vector3, far: float) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for talk: Node in get_tree().get_nodes_in_group("talkers"):
		var person := talk.get_parent() as Node3D
		if person != null and person.is_visible_in_tree() and person.global_position.distance_squared_to(at) < far * far:
			found.append(person)
	found.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	return found


func _follow(walker: Node3D, step: float, grounded: bool) -> void:
	var at := walker.global_position
	var last: Array = _walkers.get(walker.get_instance_id(), [])
	if last.is_empty() or last[0].distance_to(at) > step * 3.0:
		_walkers[walker.get_instance_id()] = [at, false]
		if _walkers.size() > 80:
			_walkers.clear()
		return
	var way: Vector3 = at - last[0]
	way.y = 0.0
	if way.length() < step or not grounded:
		return
	var left: bool = not last[1]
	_walkers[walker.get_instance_id()] = [at, left]
	way = way.normalized()
	var side := Vector3(-way.z, 0, way.x) * (ASIDE if left else -ASIDE)
	press(at + side, way, left, step > 1.0)


## 눈에 발자국 하나를 새긴다
func press(at: Vector3, way: Vector3, left: bool, hoof := false) -> void:
	if Place.is_indoors(at):
		return
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.7, 0), at - Vector3(0, 0.8, 0))
	var player: CollisionObject3D = get_tree().get_first_node_in_group("player")
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.normal.y < 0.7 or hit.collider is AnimatableBody3D or hit.collider is CharacterBody3D:
		return
	var up: Vector3 = hit.normal
	way = (way.rotated(Vector3.UP, randf_range(-0.06, 0.06) + (0.10 if left else -0.10)) - up * way.dot(up)).normalized()
	var size := Vector3(0.17, 1.0, 0.17) if hoof else Vector3(0.18, 1.0, 0.36) * randf_range(0.95, 1.05)
	var basis := Basis(up.cross(way), up, way) * Basis.from_scale(size)
	var i := _next
	_next = (_next + 1) % MOST
	var paved := 1.0 if not Forest.is_outside(at) and at.x < Homes.EDGE or City.holds(at) else 0.0
	var custom := Color(1.0 if hoof else -1.0 if left else 0.0, 1.0, randf(), paved)
	if i < _born.size():
		_born[i] = _buried
		_much[i] = custom
	else:
		_born.append(_buried)
		_much.append(custom)
	_many.multimesh.set_instance_transform(i, Transform3D(basis, hit.position + up * (0.010 + 0.0004 * (i % 9))))
	_many.multimesh.set_instance_custom_data(i, _shade(i))
	_many.multimesh.visible_instance_count = _born.size()


func _shade(i: int) -> Color:
	var one := _much[i]
	one.g = clampf(1.0 - (_buried - _born[i]), 0.0, 1.0) * smoothstep(DEEP * 0.5, DEEP * 2.0, Weather.snow)
	return one


func _puff(mine: bool) -> GPUParticles3D:
	var puff := GPUParticles3D.new()
	puff.amount = 7
	puff.lifetime = 1.5
	puff.explosiveness = 0.55
	puff.one_shot = true
	puff.emitting = false
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3(0, 0.12, -1) if mine else Vector3(0, 0.12, 1)
	way.spread = 9.0
	way.initial_velocity_min = 0.30
	way.initial_velocity_max = 0.55
	way.damping_min = 0.28
	way.damping_max = 0.40
	way.gravity = Vector3(0.04, 0.09, 0.02)
	way.scale_min = 0.05
	way.scale_max = 0.09
	var grow := CurveTexture.new()
	grow.curve = Curve.new()
	grow.curve.max_value = 4.0
	grow.curve.add_point(Vector2(0, 0.6))
	grow.curve.add_point(Vector2(1, 3.4))
	way.scale_curve = grow
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	var thick := 0.13 if mine else 0.20
	fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, thick), Color(1, 1, 1, 0)])
	way.color_ramp = fade
	puff.process_material = way
	var quad := QuadMesh.new()
	puff.draw_pass_1 = quad
	var look := ShaderMaterial.new()
	look.shader = load("res://player/breath.gdshader")
	quad.material = look
	puff.visibility_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	add_child(puff)
	return puff


## 추우면 나와 가까운 사람들의 입에서 하얀 김이 난다
func _breathe(delta: float) -> void:
	_breath_in -= delta
	if _breath_in > 0.0:
		return
	_breath_in = randf_range(0.6, 0.9)
	var camera := get_viewport().get_camera_3d()
	if Season.cold() < COLD or camera == null:
		return
	var eye := camera.global_position
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if not _breaths[BREATHERS].emitting and not Place.is_indoors(player.global_position):
		_blow(_breaths[BREATHERS], camera.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, -0.13, -0.22)))
	var free := _breaths.slice(0, BREATHERS).filter(func(puff: GPUParticles3D) -> bool: return not puff.emitting)
	for person in people_near(eye, 9.0):
		if free.is_empty():
			return
		if randf() < 0.55 or Place.is_indoors(person.global_position):
			continue
		var body := person.get_node_or_null("Body")
		if body == null or not body is PersonBody:
			continue
		var skeleton: Skeleton3D = body.skeleton
		var bone := skeleton.find_bone("head") if skeleton != null else -1
		if bone < 0:
			continue
		var head := skeleton.global_transform * skeleton.get_bone_global_pose(bone)
		_blow(free.pop_back(), Transform3D(person.global_basis.orthonormalized(), head.origin + person.global_basis.z.normalized() * 0.13 + Vector3(0, 0.03, 0)))


func _blow(puff: GPUParticles3D, from: Transform3D) -> void:
	puff.global_transform = from.orthonormalized()
	puff.restart()
	puff.emitting = true
