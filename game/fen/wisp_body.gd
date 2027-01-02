class_name WispBody
extends Node3D
## 도깨비불의 몸. 판 한 장에 그린 불꽃과 등불 하나, 뒤로 흘리는 불티

const COLD := Color(0.35, 0.85, 1.0)
const HOT := Color(1.0, 0.32, 0.12)

static var _quad: QuadMesh
static var _mote: QuadMesh

var much := 0.0                  ## 타오르는 정도
var rage := 0.0
var _look := ShaderMaterial.new()
var _flame := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _motes := CPUParticles3D.new()
var _seed := randf()


func _ready() -> void:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1.9, 1.9)
		_mote = QuadMesh.new()
		_mote.size = Vector2(0.06, 0.06)
		var dot := StandardMaterial3D.new()
		dot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dot.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		dot.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		dot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dot.vertex_color_use_as_albedo = true
		var soft := GradientTexture2D.new()
		soft.width = 32
		soft.height = 32
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(0.5, 0.0)
		soft.gradient = Gradient.new()
		soft.gradient.set_color(0, Color.WHITE)
		soft.gradient.set_color(1, Color(1, 1, 1, 0))
		dot.albedo_texture = soft
		_mote.material = dot
	_look.shader = load("res://fen/wisp.gdshader")
	_look.set_shader_parameter("seed", _seed)
	_flame.mesh = _quad
	_flame.material_override = _look
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.extra_cull_margin = 1.0
	_flame.visibility_range_end = 190.0
	add_child(_flame)
	_light.omni_range = 7.0
	_light.omni_attenuation = 1.3
	_light.light_color = COLD
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 32.0
	_light.distance_fade_length = 10.0
	add_child(_light)
	_motes.mesh = _mote
	_motes.amount = 12
	_motes.lifetime = 1.6
	_motes.local_coords = false
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_motes.emission_sphere_radius = 0.10
	_motes.gravity = Vector3(0, 0.35, 0)
	_motes.direction = Vector3.UP
	_motes.spread = 60.0
	_motes.initial_velocity_min = 0.05
	_motes.initial_velocity_max = 0.30
	_motes.color = Color(0.30, 0.75, 0.95)
	_motes.color_ramp = Gradient.new()
	_motes.color_ramp.set_color(0, Color(1, 1, 1, 1))
	_motes.color_ramp.set_color(1, Color(0, 0, 0, 0))
	_motes.visibility_range_end = 45.0
	add_child(_motes)


func _process(_delta: float) -> void:
	visible = much > 0.01
	var t := Time.get_ticks_msec() * 0.001 + _seed * 40.0
	_look.set_shader_parameter("much", much)
	_look.set_shader_parameter("rage", rage)
	_light.light_color = COLD.lerp(HOT, rage)
	_light.light_energy = much * (1.5 + 0.35 * sin(t * 7.3) * sin(t * 3.1) + rage)
	_flame.scale = Vector3.ONE * (0.85 + 0.25 * rage)
	_motes.emitting = much > 0.3
