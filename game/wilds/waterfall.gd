class_name Waterfall
extends Node3D
## 떨어지는 물. 그냥 만들면 하늘 호수의 큰 폭포이고, 자리와 폭을 주면 다른 폭포가 된다. 물줄기 세 겹과 밑에서 피어오르는 물안개, 멀리서도 들리는 소리.

const LIP_BIG := Vector3(1260.2, 38.45, -1013.5)

var _lip: Vector3                ## 물이 넘는 턱의 가운데
var _foot: float                 ## 밑에 고인 물의 높이
var _way: Vector3
var _half: float

var _roar := AudioStreamPlayer3D.new()
var _mist: Array[CPUParticles3D] = []


func _init(lip := LIP_BIG, foot := 14.0, way := Vector3(0.14, 0, 0.99), half := 8.6) -> void:
	_lip = lip
	_foot = foot
	_way = way
	_half = half


func _ready() -> void:
	name = "Waterfall"
	position = _lip
	var small := _half < 4.0
	for i in 3:
		var node := MeshInstance3D.new()
		node.mesh = _sheet(_half * (1.0 - i * 0.174), (2.2 if small else 3.6) + i * (0.35 if small else 0.75), i * 7.3)
		var look := ShaderMaterial.new()
		look.shader = load(Wilds.FOLDER + "shaders/fall.gdshader")
		look.set_shader_parameter("layer", float(i))
		look.set_shader_parameter("half", _half)
		node.material_override = look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 1500.0
		add_child(node)
	for i in (2 if small else 4):
		var puff := WildPlaces._puff(true)
		puff.amount = 22
		puff.lifetime = 4.2
		puff.position = (_way * 6.0 + _way.cross(Vector3.UP) * (i - 0.5) * 2.0 if small else _way * 10.5 + _way.cross(Vector3.UP) * (i - 1.5) * 4.2) + Vector3.UP * (_foot - _lip.y + 0.6)
		puff.emission_sphere_radius = 1.2 if small else 2.6
		puff.direction = Vector3(0.1, 1, 0.6)
		puff.spread = 38.0
		puff.initial_velocity_min = 1.2
		puff.initial_velocity_max = 3.0
		puff.gravity = Vector3(0.15, -0.35, 0.25)
		puff.scale_amount_min = 1.6 if small else 3.0
		puff.scale_amount_max = 3.0 if small else 5.5
		puff.visibility_range_end = 420.0
		_mist.append(puff)
		add_child(puff)
	_roar.stream = load(Wilds.FOLDER + "sounds/fall.ogg")
	(_roar.stream as AudioStreamOggVorbis).loop = true
	_roar.position = _way * 8.0 + Vector3.DOWN * 18.0
	_roar.unit_size = 7.0 if small else 26.0
	_roar.max_distance = 130.0 if small else 340.0
	_roar.pitch_scale = 1.35 if small else 1.0
	_roar.max_db = 0.0
	_roar.attenuation_filter_cutoff_hz = 2600.0
	add_child(_roar)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var near := camera.global_position.distance_to(global_position) < _roar.max_distance + _lip.y - _foot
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
	var side := _way.cross(Vector3.UP)
	var rows := 30
	var cols := 18
	var last := sqrt(2.0 * (_lip.y - _foot + 0.6) / 9.8)
	for r in rows + 1:
		var s := float(r) / rows * (last + 0.35) - 0.35
		for c in cols + 1:
			var x := float(c) / cols * 2.0 - 1.0
			var wave := 0.45 * sin(x * 7.0 + seed_) + 0.3 * sin(x * 15.0 + seed_ * 2.1)
			var fall := maxf(s, 0.0)
			var spread := half * (1.0 + 0.05 * fall)
			v.append(_way * (s * speed + wave * fall * 0.45 - absf(x) * 0.8 * fall) + side * x * spread + Vector3.DOWN * (4.9 * fall * fall - 0.04))
			uv.append(Vector2(x * half, s))
			n.append((_way * minf(1.0, 0.2 + fall) + Vector3.UP * maxf(0.1, 1.0 - fall)).normalized())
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
