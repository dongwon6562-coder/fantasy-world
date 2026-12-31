class_name Waterfall
extends Node3D
## 하늘 호수의 물이 협곡으로 떨어지는 큰 폭포. 물줄기 세 겹과 밑에서 피어오르는 물안개, 멀리서도 들리는 소리.

const LIP := Vector3(1260.2, 38.45, -1013.5)      ## 물이 넘는 턱의 가운데
const FOOT := 14.0                                ## 밑에 고인 물의 높이
const WAY := Vector3(0.14, 0, 0.99)
const HALF := 8.6

var _roar := AudioStreamPlayer3D.new()
var _mist: Array[CPUParticles3D] = []


func _ready() -> void:
	name = "Waterfall"
	position = LIP
	for i in 3:
		var node := MeshInstance3D.new()
		node.mesh = _sheet(HALF - i * 1.5, 3.6 + i * 0.75, i * 7.3)
		var look := ShaderMaterial.new()
		look.shader = load(Wilds.FOLDER + "shaders/fall.gdshader")
		look.set_shader_parameter("layer", float(i))
		node.material_override = look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 1500.0
		add_child(node)
	for i in 4:
		var puff := WildPlaces._puff(true)
		puff.amount = 22
		puff.lifetime = 4.2
		puff.position = WAY * 10.5 + WAY.cross(Vector3.UP) * (i - 1.5) * 4.2 + Vector3.UP * (FOOT - LIP.y + 0.6)
		puff.emission_sphere_radius = 2.6
		puff.direction = Vector3(0.1, 1, 0.6)
		puff.spread = 38.0
		puff.initial_velocity_min = 1.2
		puff.initial_velocity_max = 3.0
		puff.gravity = Vector3(0.15, -0.35, 0.25)
		puff.scale_amount_min = 3.0
		puff.scale_amount_max = 5.5
		puff.visibility_range_end = 420.0
		_mist.append(puff)
		add_child(puff)
	_roar.stream = load(Wilds.FOLDER + "sounds/fall.ogg")
	(_roar.stream as AudioStreamOggVorbis).loop = true
	_roar.position = WAY * 8.0 + Vector3.DOWN * 18.0
	_roar.unit_size = 26.0
	_roar.max_distance = 340.0
	_roar.max_db = 0.0
	_roar.attenuation_filter_cutoff_hz = 2600.0
	add_child(_roar)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var near := camera.global_position.distance_to(global_position) < 340.0
	if near != _roar.playing:
		_roar.playing = near
	for puff in _mist:
		puff.emitting = near


## 턱을 넘어 휘어지며 떨어지는 물 한 겹. UV.x는 가로(-1~1), UV.y는 떨어진 시간(초)
func _sheet(half: float, speed: float, seed_: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var n := PackedVector3Array()
	var t := PackedInt32Array()
	var side := WAY.cross(Vector3.UP)
	var rows := 30
	var cols := 18
	var last := sqrt(2.0 * (LIP.y - FOOT + 0.6) / 9.8)
	for r in rows + 1:
		var s := float(r) / rows * (last + 0.35) - 0.35
		for c in cols + 1:
			var x := float(c) / cols * 2.0 - 1.0
			var wave := 0.45 * sin(x * 7.0 + seed_) + 0.3 * sin(x * 15.0 + seed_ * 2.1)
			var fall := maxf(s, 0.0)
			var spread := half * (1.0 + 0.05 * fall)
			v.append(WAY * (s * speed + wave * fall * 0.45 - absf(x) * 0.8 * fall) + side * x * spread + Vector3.DOWN * (4.9 * fall * fall - 0.04))
			uv.append(Vector2(x * half, s))
			n.append((WAY * minf(1.0, 0.2 + fall) + Vector3.UP * maxf(0.1, 1.0 - fall)).normalized())
	for r in rows:
		for c in cols:
			var i := r * (cols + 1) + c
			t.append_array([i, i + 1, i + cols + 2, i, i + cols + 2, i + cols + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = t
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
