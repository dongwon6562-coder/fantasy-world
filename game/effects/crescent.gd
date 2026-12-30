class_name Crescent
extends MeshInstance3D
## 큰 적이 날려 보내는 바람의 초승달. 땅 위를 스쳐 날아온다. 옆으로 비키거나 막을 수 있고, 때맞춰 쳐 낼 수도 있다.

const FAST := 13.0
const FAR := 20.0

var _way := Vector3.FORWARD
var _hurt := 0.0
var _by := ""
var _foe: Node3D
var _player: Node3D
var _gone := 0.0
var _wide := 1.7
var _done := false
var _wake := CPUParticles3D.new()

static var _shape: ArrayMesh


static func fly(parent: Node, from: Vector3, way: Vector3, much: float, by: String, foe: Node3D, player: Node3D, wide := 1.7) -> Crescent:
	var made := Crescent.new()
	made._way = way.normalized()
	made._hurt = much
	made._by = by
	made._foe = foe
	made._player = player
	made._wide = wide
	parent.add_child(made)
	made.global_position = from
	made.global_basis = Basis.looking_at(made._way) * Basis(Vector3.BACK, randf_range(-0.55, 0.55)) * Basis(Vector3.RIGHT, 0.75)
	made.scale = Vector3.ONE * wide
	return made


func _ready() -> void:
	mesh = _sickle()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://effects/crescent.gdshader")
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wake.amount = 26                # 지나간 땅에서 이는 먼지
	_wake.lifetime = 0.7
	_wake.local_coords = false
	_wake.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wake.emission_box_extents = Vector3(0.5, 0.05, 0.1)
	_wake.position = Vector3(0, -0.4, 0.2)
	_wake.direction = Vector3.UP
	_wake.spread = 70.0
	_wake.gravity = Vector3(0, 0.3, 0)
	_wake.initial_velocity_min = 0.3
	_wake.initial_velocity_max = 1.3
	_wake.scale_amount_min = 0.5
	_wake.scale_amount_max = 1.4
	_wake.color = Color(0.62, 0.60, 0.54)
	_wake.color_ramp = Speck.fade([[0.0, 0.0], [0.15, 0.32], [1.0, 0.0]])
	_wake.mesh = Speck.puff(0.42)
	add_child(_wake)


func _physics_process(delta: float) -> void:
	var before := global_position
	global_position += _way * FAST * delta
	_gone += FAST * delta
	set_instance_shader_parameter("front", clampf(0.1 + _gone / FAR * 0.9, 0.0, 1.0))
	if _gone > FAR:
		queue_free()
		return
	if _done or not is_instance_valid(_player):
		return
	var body: Vector3 = _player.global_position + Vector3(0, 0.9, 0)
	var near := Geometry3D.get_closest_point_to_segment(body, before, global_position)
	var gap := near - body
	if Vector2(gap.x, gap.z).length() < _wide * 0.62 and absf(gap.y) < 1.2:
		_done = true
		_player.wounds.hurt(_hurt, before, _by, _foe if is_instance_valid(_foe) else null)


## 가운데가 앞으로 나온 초승달. 누운 날 하나와 비스듬히 선 날 둘을 겹쳐 앞에서 보아도 두께가 있다
static func _sickle() -> ArrayMesh:
	if _shape != null:
		return _shape
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lean: float in [0.0, 0.75, -0.75]:
		for i in 28:
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var t := (i + corner.x) / 28.0
				var angle := lerpf(-1.2, 1.2, t)
				var back := corner.y * (0.18 + 0.42 * sin(t * PI))
				tool.set_uv(Vector2(t, corner.y))
				tool.add_vertex(Vector3(sin(angle), back * sin(lean), (0.6 - cos(angle)) * 0.7 + back * cos(lean)))
	_shape = tool.commit()
	return _shape
