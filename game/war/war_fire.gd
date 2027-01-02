class_name WarFire
extends Node3D
## 병사들이 일어나는 밤에 저절로 붙는 불. 푸른 편의 불은 푸르고 검은 편의 불은 붉다. 땅에서 솟았다가 싸움이 끝나면 꺼진다.

const TONGUES := [[0.0, 0.0, 1.00, 1.55], [0.22, 0.24, 0.72, 1.05], [-0.26, 0.16, 0.80, 1.20], [0.05, -0.28, 0.66, 0.95]]

var _light := OmniLight3D.new()
var glow := 1.0                  ## 등불의 밝기(불이 여럿인 방에서는 낮춘다)
var _much := 0.0
var _want := 1.0
var _wait := 0.0
var _flames: Array[MeshInstance3D] = []


func _init(blue: bool, wait: float) -> void:
	_wait = wait
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0, 0.5, 0)
	for one: Array in TONGUES:
		var look := ShaderMaterial.new()
		look.shader = load("res://bakery/shaders/flame.gdshader")
		look.set_shader_parameter("speed", 1.1)
		look.set_shader_parameter("strength", 0.9)
		look.set_shader_parameter("ghost", float(blue))
		var flame := MeshInstance3D.new()
		flame.mesh = quad
		flame.material_override = look
		flame.position = Vector3(one[0], -0.05, one[1])
		flame.scale = Vector3(one[2], 0.01, one[2])
		flame.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 1.2, 2))
		flame.set_meta("tall", one[3])
		add_child(flame)
		_flames.append(flame)
	_light.position.y = 1.5
	_light.light_color = Color(0.36, 0.66, 1.0) if blue else Color(1.0, 0.50, 0.18)
	_light.omni_range = 17.0
	_light.omni_attenuation = 1.1
	_light.light_energy = 0.0
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 70.0
	_light.distance_fade_length = 30.0
	add_child(_light)


func die() -> void:
	_want = 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_much = move_toward(_much, _want, delta * (0.8 if _want > 0.0 else 0.35))
	if _much <= 0.0 and _want <= 0.0:
		queue_free()
		return
	for flame in _flames:
		flame.scale.y = maxf(flame.get_meta("tall") * smoothstep(0.0, 1.0, _much), 0.01)
	var now := Time.get_ticks_msec() * 0.001
	_light.light_energy = _much * 6.5 * glow * (0.88 + 0.12 * sin(now * 9.0 + position.x) * sin(now * 4.3 + position.z))
