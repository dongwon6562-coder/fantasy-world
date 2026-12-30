class_name Flash
extends Node3D
## 한순간 터지는 빛. 둘레를 환하게 비추고 금빛 가루를 흩는다.

var _time := 0.0
var _long := 0.5
var _strong := 1.0
var _lamp := OmniLight3D.new()
var _core := MeshInstance3D.new()
var _look := ShaderMaterial.new()


static func burst(parent: Node, at: Vector3, color := Color(1.0, 0.86, 0.62), much := 1.0) -> void:
	var made := Flash.new()
	made._strong = much
	made._lamp.light_color = color
	parent.add_child(made)
	made.global_position = at


func _ready() -> void:
	_lamp.omni_range = 16.0
	_lamp.omni_attenuation = 1.1
	add_child(_lamp)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.6
	_core.mesh = quad
	_look.shader = load("res://player/orb.gdshader")
	_core.material_override = _look
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)
	var motes := CPUParticles3D.new()
	motes.one_shot = true
	motes.explosiveness = 0.95
	motes.amount = 60
	motes.lifetime = 1.3
	motes.spread = 180.0
	motes.gravity = Vector3(0, -0.6, 0)
	motes.initial_velocity_min = 1.5
	motes.initial_velocity_max = 7.0
	motes.damping_min = 3.0
	motes.damping_max = 6.0
	motes.scale_amount_min = 0.4
	motes.color = _lamp.light_color * 1.8
	motes.color_ramp = Speck.fade([[0.0, 1.0], [0.4, 0.7], [1.0, 0.0]])
	motes.mesh = Speck.mesh(0.018)
	motes.mesh.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	add_child(motes)
	motes.emitting = true


func _process(delta: float) -> void:
	_time += delta
	var life := pow(1.0 - clampf(_time / _long, 0.0, 1.0), 2.0)
	_lamp.light_energy = 14.0 * life * _strong
	_lamp.visible = life > 0.0
	_core.visible = life > 0.0
	_core.scale = Vector3.ONE * (0.6 + 1.6 * (1.0 - life)) * _strong
	_look.set_shader_parameter("power", 2.2 * life)
	if _time > 1.5:
		queue_free()
