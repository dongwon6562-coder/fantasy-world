class_name BakeryFire
extends Node3D
## 살아 있는 빛: 화덕의 불꽃과 불티, 촛불, 등불, 창으로 드는 햇살 기둥, 떠다니는 밀가루, 장작 타는 소리.

const SHADERS := "res://bakery/shaders/"
const HEARTH := Vector3(-5.97, 1.04, -9.15)       ## 숯불의 가운데
const CANDLES := [Vector3(-4.84, 1.195, -7.24), Vector3(-5.33, 2.185, -9.65), Vector3(-3.75, 1.80, -7.62)]
const SUN_WAY := Vector3(-0.80, -0.30, 0.60)      ## 햇살이 뻗는 방향 (art/bakery/build_room.py의 SUN_FROM과 같다)
const WINDOWS := [[7.05, 7.95], [10.95, 11.8]]    ## 창의 양 끝 (-z)


func _ready() -> void:
	_add_flames()
	_add_candles()
	_add_sparks()
	_add_shafts()
	_add_flour()
	var sound := AudioStreamPlayer3D.new()
	var stream: AudioStreamOggVorbis = load("res://bakery/sounds/fire.ogg")
	stream.loop = true
	sound.stream = stream
	sound.position = HEARTH
	sound.unit_size = 2.2
	sound.volume_db = 2.0
	sound.autoplay = true
	add_child(sound)


func _flame(at: Vector3, width: float, tall: float, values: Dictionary) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0, 0.5, 0)
	var material := _shader("flame")
	for name: String in values:
		material.set_shader_parameter(name, values[name])
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = material
	node.position = at
	node.scale = Vector3(width, tall, width)
	node.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 1.2, 2))
	add_child(node)


func _add_flames() -> void:
	var fire := {speed = 1.35, wild = 1.0, strength = 1.05}
	for spot in [[0.0, 0.0, 0.34, 0.46], [0.10, 0.13, 0.26, 0.34], [0.08, -0.14, 0.28, 0.38], [-0.12, 0.10, 0.30, 0.42], [-0.10, -0.12, 0.26, 0.40], [0.17, 0.0, 0.22, 0.26]]:
		_flame(HEARTH + Vector3(spot[0], 0, spot[1]), spot[2], spot[3], fire)


func _add_candles() -> void:
	for at: Vector3 in CANDLES:
		_flame(at, 0.026, 0.055, {speed = 0.8, wild = 0.12, strength = 4.0})


func _add_sparks() -> void:
	var sparks := CPUParticles3D.new()
	sparks.position = HEARTH + Vector3(0, 0.1, 0)
	sparks.amount = 14
	sparks.lifetime = 1.1
	sparks.randomness = 1.0
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.14
	sparks.direction = Vector3.UP
	sparks.spread = 28.0
	sparks.gravity = Vector3(0.25, 0.35, 0)
	sparks.initial_velocity_min = 0.15
	sparks.initial_velocity_max = 0.45
	sparks.color = Color(3.2, 1.0, 0.22)
	sparks.color_ramp = _fade([[0.0, 1.0], [0.6, 0.8], [1.0, 0.0]])
	sparks.mesh = _speck(0.0055)
	add_child(sparks)


## 떠다니는 밀가루 먼지
func _add_flour() -> void:
	var dust := CPUParticles3D.new()
	dust.position = Vector3(-3.6, 1.35, -8.0)
	dust.amount = 60
	dust.lifetime = 12.0
	dust.preprocess = 12.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(1.5, 0.7, 1.1)
	dust.spread = 180.0
	dust.gravity = Vector3.ZERO
	dust.initial_velocity_min = 0.01
	dust.initial_velocity_max = 0.05
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.2
	dust.color = Color(1.0, 0.66, 0.36)
	dust.color_ramp = _fade([[0.0, 0.0], [0.3, 0.5], [0.7, 0.5], [1.0, 0.0]])
	dust.mesh = _speck(0.005)
	add_child(dust)


## 창마다 햇살이 지나는 길에 얇은 판을 여러 장 겹쳐 세운다
func _add_shafts() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way := SUN_WAY.normalized() * 2.9
	for window: Array in WINDOWS:
		var low := Vector3(-2.06, 1.06, -window[0] - 0.05)
		var high := Vector3(-2.06, 1.84, -window[1] + 0.05)
		for i in 7:
			var t := (i + 0.5) / 7.0
			var y := lerpf(low.y, high.y, t)
			var z := lerpf(low.z, high.z, t)
			_plate(tool, Vector3(low.x, y, low.z), Vector3(low.x, y, high.z), way)
			_plate(tool, Vector3(low.x, low.y, z), Vector3(low.x, high.y, z), way)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = _shader("shaft")
	add_child(node)


func _plate(tool: SurfaceTool, a: Vector3, b: Vector3, way: Vector3) -> void:
	for corner in [[a, 0, 0], [b, 0, 1], [b + way, 1, 1], [a, 0, 0], [b + way, 1, 1], [a + way, 1, 0]]:
		tool.set_uv(Vector2(corner[1], corner[2]))
		tool.add_vertex(corner[0])


func _speck(size: float) -> QuadMesh:
	var speck := QuadMesh.new()
	speck.size = Vector2(size, size)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	speck.material = material
	return speck


func _shader(shader: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + shader + ".gdshader")
	return material


func _fade(points: Array) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(points.map(func(p: Array) -> float: return p[0]))
	gradient.colors = PackedColorArray(points.map(func(p: Array) -> Color: return Color(1, 1, 1, p[1])))
	return gradient
