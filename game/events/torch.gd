class_name Torch
extends Node3D
## 한밤에 뛰어나온 사람이 왼손에 치켜든 횃불. 사람과 고블린은 진짜 빛을 받고, 땅에는 빛의 원을 덧그린다.

const LONG := 0.52
const HELD := Vector3(0.36, 1.30, 0.26)          ## 쥔 손. 키 175cm인 사람의 좌표

var _body: PersonBody
var _light := OmniLight3D.new()
var _pool := MeshInstance3D.new()
var _time := randf() * 20.0


func setup(body: PersonBody) -> void:
	_body = body


func _ready() -> void:
	top_level = true
	var stick := MeshInstance3D.new()
	var wood := CylinderMesh.new()
	wood.top_radius = 0.026
	wood.bottom_radius = 0.015
	wood.height = LONG
	wood.radial_segments = 7
	wood.rings = 1
	stick.mesh = wood
	stick.name = "wood__stick"
	stick.position.y = LONG * 0.30
	add_child(stick)
	PersonLook.dress(self, "lute")
	stick.layers |= 2
	var fire := HearthFire.new()
	fire.tongues = [[0.0, 0.0, 0.20, 0.34], [0.03, 0.02, 0.15, 0.26], [-0.03, -0.01, 0.15, 0.24]]
	fire.setup(Vector3(0, LONG * 0.74, 0), 1.0, 7.0)
	add_child(fire)
	_light.position.y = LONG * 0.75 + 0.18
	_light.light_color = Color(1.0, 0.50, 0.18)
	_light.light_cull_mask = 2
	_light.omni_range = 7.5
	_light.omni_attenuation = 1.3
	add_child(_light)
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * 7.0
	_pool.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = load("res://events/shaders/pool.gdshader")
	_pool.material_override = paint
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool.top_level = true
	add_child(_pool)


func _process(delta: float) -> void:
	_time += delta
	var tall := _body.height() / 1.75
	var hand := HELD * tall
	if _body.grasp.has("left") and _body.grasp.left.has("held_at"):
		hand = _body.grasp.left.held_at
	_body.grasp.left = {at = HELD * tall, along = Vector3(0.10, 1.0, 0.12).normalized(), much = 1.0}
	var place: Transform3D = _body.skeleton.global_transform.orthonormalized() * Transform3D(Basis(Quaternion(Vector3.UP, Vector3(0.10, 1.0, 0.12).normalized())), hand)
	global_transform = place
	var flicker := 1.0 + 0.10 * sin(_time * 13.0) + 0.08 * sin(_time * 7.3 + 1.0)
	_light.light_energy = 2.6 * flicker
	_pool.global_transform = Transform3D(Basis.IDENTITY, _body.owner.global_position + _body.skeleton.global_basis.z.normalized() * 0.4 + Vector3.UP * 0.05)
	_pool.set_instance_shader_parameter("power", flicker)


func _exit_tree() -> void:
	if _body != null:
		_body.grasp.erase("left")
