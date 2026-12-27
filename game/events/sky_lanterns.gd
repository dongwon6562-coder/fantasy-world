class_name SkyLanterns
extends Node3D
## 하늘로 띄우는 종이 등. 사람들의 손에서 하나둘 떠나 바람을 타고 오르며 작은 불빛이 되어 멀어진다.

const MOST := 64
const CLIMB := 0.85              ## 오르는 빠르기(m/s)
const LIFE := 95.0

var _many := MultiMeshInstance3D.new()
var _all: Array[Dictionary] = []  # at, age, seed, from
var _feast: Feast
var _wait := 0.5
var _sent := 0
var _hands: Array = []           # 등을 들고 있는 사람들
var _noise := FastNoiseLite.new()


func _ready() -> void:
	_noise.frequency = 0.05
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.mesh = _paper()
	mesh.instance_count = MOST
	mesh.visible_instance_count = 0
	_many.multimesh = mesh
	var skin := ShaderMaterial.new()
	skin.shader = load("res://events/shaders/sky_lantern.gdshader")
	_many.material_override = skin
	_many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_many.custom_aabb = AABB(Vector3(-80, -5, -60), Vector3(160, 110, 160))
	add_child(_many)


## 아래가 트이고 위가 둥근 종이 자루. 높이 62cm
static func _paper() -> ArrayMesh:
	var rings := [[0.0, 0.150], [0.012, 0.156], [0.16, 0.196], [0.32, 0.214], [0.46, 0.206], [0.55, 0.168], [0.60, 0.100], [0.62, 0.0]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var sides := 16
	for r in rings.size() - 1:
		for i in sides:
			for corner: Array in [[r, i], [r + 1, i], [r + 1, i + 1], [r, i], [r + 1, i + 1], [r, i + 1]]:
				var a: float = TAU * corner[1] / sides
				var ring: Array = rings[corner[0]]
				tool.set_uv(Vector2(float(corner[1]) / sides, ring[0] / 0.62))
				tool.add_vertex(Vector3(cos(a) * ring[1], ring[0], sin(a) * ring[1]))
	tool.index()
	tool.generate_normals()
	return tool.commit()


func begin(feast: Feast) -> void:
	_feast = feast
	_hands = feast.guests.values().filter(func(guest: Guest) -> bool: return guest.role in ["dance", "run", "keep"])
	_hands.shuffle()


func release(at: Vector3, own := false) -> void:
	if _all.size() >= MOST:
		return
	_all.append({at = at, age = 0.0, seed = randf(), own = own})


func _process(delta: float) -> void:
	if _feast == null and _all.is_empty():
		return
	if _feast != null:
		_wait -= delta
		if _wait <= 0.0 and _sent < MOST - 2:
			_sent += 1
			_wait = randf_range(0.7, 2.4)
			_send_one()
	var i := 0
	var highest := Vector3.INF
	for one in _all.duplicate():
		one.age += delta
		if one.age > LIFE:
			_all.erase(one)
			continue
		var t: float = one.age
		var speed: float = CLIMB * smoothstep(0.0, 3.0, t) * (0.85 + 0.3 * one.seed)
		var drift: Vector3 = Vector3(_noise.get_noise_2d(one.at.y * 1.6 + one.seed * 90.0, t * 2.0), 0, _noise.get_noise_2d(one.at.y * 1.6 + 50.0, one.seed * 90.0 + t * 2.0)) * 0.55 + Vector3(0.16, 0, 0.22) * smoothstep(3.0, 14.0, one.at.y)
		one.at += (Vector3.UP * speed + drift * smoothstep(0.5, 4.0, t)) * delta
		if highest == Vector3.INF or t < 12.0:
			highest = one.at
		var turn: Basis = Basis.from_euler(Vector3(drift.z * 0.25, one.seed * TAU + t * 0.12, -drift.x * 0.25))
		_many.multimesh.set_instance_transform(i, Transform3D(turn, one.at))
		_many.multimesh.set_instance_custom_data(i, Color(one.seed, smoothstep(0.0, 0.8, t + 0.3), smoothstep(LIFE, LIFE - 12.0, t), 0))
		i += 1
	_many.multimesh.visible_instance_count = i
	if _feast != null:
		for guest: Guest in _feast.guests.values():
			guest.gaze = highest if guest.role != "table" or int(Time.get_ticks_msec() / 4000.0 + hash(guest.who) % 7) % 3 != 0 else Vector3.INF


## 가까운 사람의 손에서, 또는 아랫마을 쪽에서 하나가 떠오른다
func _send_one() -> void:
	while not _hands.is_empty():
		var guest: Guest = _hands.pop_back()
		if not guest.is_free():
			continue
		var from: Vector3 = guest.body.owner.global_position
		var ahead := Vector3(sin(guest.body.walk.heading()), 0, cos(guest.body.walk.heading()))
		var at := from + ahead * 0.42 + Vector3.UP * (guest.body.height() * 0.72)
		var into := guest.body.skeleton.global_transform.affine_inverse()
		for side: String in ["left", "right"]:       # 두 손으로 받쳐 올린다
			var out := 1.0 if side == "left" else -1.0
			guest.body.grasp[side] = {at = into * (at + guest.body.owner.global_basis.x * 0.17 * out), much = 0.0, fist = 0.15}
		var lift := create_tween()
		lift.tween_method(func(much: float) -> void:
			for side: String in ["left", "right"]:
				if guest.body.grasp.has(side):
					guest.body.grasp[side].much = much, 0.0, 1.0, 0.7)
		lift.tween_callback(release.bind(at))
		lift.tween_interval(1.3)
		lift.tween_method(func(much: float) -> void:
			for side: String in ["left", "right"]:
				if guest.body.grasp.has(side):
					guest.body.grasp[side].much = much, 1.0, 0.0, 1.0)
		lift.tween_callback(func() -> void:
			guest.body.grasp.erase("left")
			guest.body.grasp.erase("right"))
		return
	var angle := randf_range(-0.9, 2.2)
	var away := randf_range(14.0, 42.0)
	release(Vector3(cos(angle) * away, randf_range(1.0, 4.0), 20.0 + sin(angle) * away))
