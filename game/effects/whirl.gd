class_name Whirl
extends Node3D
## 땅에서 솟은 회오리. 바람결이 휘감아 오르고 흙먼지와 풀잎이 딸려 돈다. burst()로 터진다.

const RIBBONS := 12

var _wide := 6.0
var _time := 0.0
var _end := -1.0
var _column := MeshInstance3D.new()
var _look := ShaderMaterial.new()
var _body := MeshInstance3D.new()
var _haze := ShaderMaterial.new()
var _dust := CPUParticles3D.new()
var _low := CPUParticles3D.new()


static func raise(parent: Node, at: Vector3, wide: float) -> Whirl:
	var made := Whirl.new()
	made._wide = wide
	parent.add_child(made)
	made.global_position = at
	return made


func _ready() -> void:
	_column.mesh = _spiral()
	_look.shader = load("res://effects/whirl.gdshader")
	_column.material_override = _look
	_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_column)
	_body.mesh = _funnel()
	_haze.shader = load("res://effects/whirl_dust.gdshader")
	_body.material_override = _haze
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_body)
	_low.angle_max = 360.0
	_low.amount = 34                 # 밑동에서 피어오르는 먼지구름
	_low.lifetime = 0.9
	_low.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_low.emission_ring_axis = Vector3.UP
	_low.emission_ring_radius = 0.9
	_low.emission_ring_inner_radius = 0.2
	_low.emission_ring_height = 0.1
	_low.direction = Vector3.UP
	_low.spread = 60.0
	_low.gravity = Vector3(0, 0.6, 0)
	_low.initial_velocity_min = 0.3
	_low.initial_velocity_max = 1.1
	_low.tangential_accel_min = 4.0
	_low.tangential_accel_max = 8.0
	_low.scale_amount_min = 0.7
	_low.scale_amount_max = 1.8
	_low.color = Color(0.46, 0.41, 0.31)
	_low.color_ramp = Speck.fade([[0.0, 0.0], [0.2, 0.42], [1.0, 0.0]])
	_low.mesh = Speck.puff(0.75)
	add_child(_low)
	_dust.amount = 110
	_dust.lifetime = 1.1
	_dust.local_coords = true
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_dust.emission_ring_axis = Vector3.UP
	_dust.emission_ring_radius = _wide * 0.42
	_dust.emission_ring_inner_radius = 0.5
	_dust.emission_ring_height = 0.3
	_dust.direction = Vector3.UP
	_dust.spread = 12.0
	_dust.gravity = Vector3.ZERO
	_dust.initial_velocity_min = 1.2
	_dust.initial_velocity_max = 3.4
	_dust.radial_accel_min = -7.0
	_dust.radial_accel_max = -3.0
	_dust.tangential_accel_min = 7.0
	_dust.tangential_accel_max = 13.0
	_dust.scale_amount_min = 0.4
	_dust.scale_amount_max = 1.7
	_dust.color = Color(0.36, 0.38, 0.18)     # 풀잎과 지푸라기
	_dust.color_ramp = Speck.fade([[0.0, 0.0], [0.12, 1.0], [0.8, 0.9], [1.0, 0.0]])
	_dust.mesh = Speck.mesh(0.055)
	add_child(_dust)


func burst() -> void:
	_end = 0.0
	_dust.emitting = false
	_low.emitting = false


func _process(delta: float) -> void:
	_time += delta
	if _end >= 0.0:
		_end += delta
	var out := maxf(_end, 0.0) / 0.45
	_column.rotation.y -= delta * (9.0 + 4.0 * out)
	_column.scale = Vector3(1.0 + out * 2.2, 1.0 - 0.4 * minf(out, 1.0), 1.0 + out * 2.2) * smoothstep(0.0, 0.25, _time)
	_body.scale = _column.scale
	var much := smoothstep(0.0, 0.2, _time) * (1.0 - smoothstep(0.0, 1.0, out))
	_look.set_shader_parameter("much", much)
	_haze.set_shader_parameter("much", much)
	if _end > 1.4 or _time > 6.0:
		queue_free()


## 먼지가 도는 깔때기
func _funnel() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: float in [1.0, 0.62]:
		for j in 9:
			for i in 24:
				for corner: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
					var u := (i + corner.x) / 24.0
					var v := (j + corner.y) / 9.0
					var y := v * 3.3
					var ring := (0.34 + 0.75 * pow(v, 1.3)) * layer
					var angle := u * TAU
					tool.set_uv(Vector2(u, v))
					tool.set_normal(Vector3(cos(angle), 0, sin(angle)))
					tool.add_vertex(Vector3(cos(angle) * ring + 0.10 * sin(y * 2.0), y, sin(angle) * ring + 0.10 * cos(y * 1.7)))
	return tool.commit()


## 밑이 좁고 위로 갈수록 벌어지는 나선 띠
func _spiral() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	for i in RIBBONS:
		var turn := TAU * i / RIBBONS + dice.randf_range(-0.2, 0.2)
		var twist := dice.randf_range(3.2, 5.4)
		var from := dice.randf_range(0.0, 0.9)
		var tall := dice.randf_range(1.6, 2.9)
		var thick := dice.randf_range(0.05, 0.16)
		var fat := dice.randf_range(0.75, 1.15)
		var last: Array = []
		for k in 29:
			var t := k / 28.0
			var y := from + tall * t
			var ring := (0.30 + 0.62 * pow(y / 3.4, 1.2)) * fat
			var angle := turn + twist * t
			var spot := Vector3(cos(angle) * ring, y, sin(angle) * ring)
			var pair := [spot - Vector3(0, thick, 0), spot + Vector3(0, thick, 0), t]
			if last:
				for corner: Array in [[last[0], 0, last[2]], [pair[0], 0, t], [pair[1], 1, t], [last[0], 0, last[2]], [pair[1], 1, t], [last[1], 1, last[2]]]:
					tool.set_uv(Vector2(corner[2], corner[1]))
					tool.set_color(Color(i / float(RIBBONS), 0, 0))
					tool.add_vertex(corner[0])
			last = pair
	return tool.commit()
