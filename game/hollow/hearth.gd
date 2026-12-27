class_name HollowHearth
extends Node3D
## 고목 집의 화덕. 늘 불이 있고, 냄비에서는 김이 오른다. 자리는 집에서 본 자리다.

const AT := Vector3(-1.153, 0.17, -1.139)

var _flames := Node3D.new()
var _lamp := OmniLight3D.new()
var _crackle := AudioStreamPlayer3D.new()
var _time := 0.0


func _ready() -> void:
	position = AT
	add_child(_flames)
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	var flame := ShaderMaterial.new()
	flame.shader = load("res://bakery/shaders/flame.gdshader")
	flame.set_shader_parameter("speed", 1.0)
	flame.set_shader_parameter("strength", 2.2)
	for i in 3:
		var tongue := MeshInstance3D.new()
		tongue.mesh = quad
		tongue.material_override = flame
		tongue.position = [Vector3(0.02, 0, 0.02), Vector3(-0.10, -0.02, 0.10), Vector3(0.13, -0.02, -0.06)][i]
		tongue.scale = Vector3(0.30, 0.36, 1.0) * [1.0, 0.72, 0.78][i]
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tongue.visibility_range_end = 14.0
		_flames.add_child(tongue)
	_lamp.light_color = Color(1.0, 0.72, 0.46)
	_lamp.omni_range = 4.6
	_lamp.omni_attenuation = 1.1
	_lamp.position = Vector3(0.42, 0.75, 0.42)
	add_child(_lamp)
	_crackle.stream = load("res://bakery/sounds/fire.ogg")
	(_crackle.stream as AudioStreamOggVorbis).loop = true
	_crackle.unit_size = 1.8
	_crackle.max_distance = 10.0
	_crackle.volume_db = -4.0
	add_child(_crackle)


func _process(delta: float) -> void:
	_time += delta
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_to(global_position) < 22.0
	_lamp.visible = near
	if near != _crackle.playing:
		_crackle.playing = near
	_lamp.light_energy = 1.15 * (0.88 + 0.14 * sin(_time * 15.0) * sin(_time * 8.3))
