extends Node3D
## 골목에 숨을 불어넣는 것들: 굴뚝 연기, 새 떼, 떨어지는 잎, 햇살 속 먼지, 때에 맞는 소리.

const CHIMNEYS := [Vector3(-4.44, 10.6, -9.2), Vector3(-10.62, 9.35, -33.75), Vector3(7.08, 11.2, 35.86), Vector3(16.7, 10.2, 15.24),     ## 빵집, 여관, 광장의 두 집
	Vector3(25.4, 7.44, 15.23), Vector3(24.81, 9.27, 29.46), Vector3(32.83, 9.52, 16.07), Vector3(49.02, 6.83, 17.21), Vector3(33.16, 9.31, 34.69), Vector3(44.53, 6.79, 33.7), Vector3(40.12, 5.76, 18.26)]     ## 아랫마을의 집들과 대장간
const WIND := Vector3(1.1, 0, 0.5)
const FLOCK_CENTER := Vector3(-6, 27, -95)
const BIRD_COUNT := 11
const CHIRPS := [0.45, 1.0, 0.6, 0.0]     ## 봄, 여름, 가을, 겨울에 풀벌레가 우는 정도

var _birds: MultiMesh
var _flock: MultiMeshInstance3D
var _leaves: CPUParticles3D
var _dust: CPUParticles3D
var _fireflies: CPUParticles3D
var _moths: CPUParticles3D
var _evening: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _songbirds: AudioStreamPlayer
var _time := 0.0


func _ready() -> void:
	for at: Vector3 in CHIMNEYS:
		add_child(make_smoke(at))
	_add_leaves()
	_add_dust()
	_add_birds()
	_add_night_insects()
	_add_ambience()
	Day.changed.connect(_follow_time)
	Weather.rain_began.connect(_follow_time)
	Weather.rain_ended.connect(_follow_time)
	Season.changed.connect(_follow_time)
	_follow_time()


## 밤이 되면 새는 둥지로 가고, 반딧불이와 풀벌레가 깨어난다. 동이 트면 새가 운다
func _follow_time() -> void:
	var night: float = Day.night
	_flock.visible = night < 0.35 and not Weather.is_raining()
	_leaves.color = Color.WHITE.lerp(Color(0.05, 0.065, 0.11), smoothstep(0.1, 0.8, night))
	_dust.visible = not Weather.is_raining() and night < 0.45 and Day.light < 0.6     # 먼지는 낮은 햇살에서만 반짝인다
	_fireflies.emitting = night > 0.55 and not Weather.is_raining() and Season.now() in [Season.SPRING, Season.SUMMER]
	_moths.visible = night > 0.55 and not Season.is_winter()
	var singing := smoothstep(0.1, 0.5, Day.light) * (1.0 if Day.part < 5 else 0.55) * (0.35 if Weather.is_raining() else 1.0) * (0.14 if Season.is_winter() else 1.0)     # 새는 아침에 가장 많이 운다
	_evening.volume_db = linear_to_db(maxf(1.0 - maxf(night, Day.light * 0.7), 0.001)) - 4.0
	_songbirds.volume_db = linear_to_db(maxf(singing, 0.001)) - 6.0
	_crickets.volume_db = linear_to_db(maxf(smoothstep(0.2, 1.0, night) * CHIRPS[Season.now()], 0.001)) - 7.0


func _process(delta: float) -> void:
	_time += delta
	if not _flock.visible:
		return
	for i in BIRD_COUNT:
		_birds.set_instance_transform(i, _bird_transform(i, _time))


func make_smoke(at: Vector3) -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.position = at
	smoke.amount = 26
	smoke.lifetime = 9.0
	smoke.preprocess = 12.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.12
	smoke.direction = Vector3(0.25, 1, 0.1)
	smoke.spread = 7.0
	smoke.gravity = WIND * 0.11
	smoke.initial_velocity_min = 0.55
	smoke.initial_velocity_max = 0.8
	smoke.angle_max = 360.0
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 1.2
	smoke.scale_amount_curve = _curve([[0.0, 0.4], [0.3, 1.2], [1.0, 3.2]])
	smoke.color_ramp = Speck.fade([[0.0, 0.0], [0.05, 0.7], [0.4, 0.42], [1.0, 0.0]])
	var quad := QuadMesh.new()
	quad.material = _shader_material("smoke")
	smoke.mesh = quad
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return smoke


func _add_leaves() -> void:
	var leaves := CPUParticles3D.new()
	leaves.position = Vector3(2.6, 5.2, -9)
	leaves.amount = 16
	leaves.lifetime = 9.0
	leaves.preprocess = 9.0
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = Vector3(1.6, 0.8, 11)
	leaves.direction = Vector3(-1, -0.4, 0.3)
	leaves.spread = 35.0
	leaves.gravity = Vector3(-0.03, -0.06, 0.02)
	leaves.initial_velocity_min = 0.25
	leaves.initial_velocity_max = 0.6
	leaves.angular_velocity_min = -160.0
	leaves.angular_velocity_max = 160.0
	leaves.angle_max = 360.0
	leaves.particle_flag_rotate_y = true
	leaves.scale_amount_min = 0.7
	leaves.scale_amount_max = 1.3
	leaves.color_initial_ramp = _colors([Color(0.55, 0.30, 0.06), Color(0.42, 0.36, 0.09), Color(0.60, 0.19, 0.05)])
	var paper := _color_material(1.0)
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var leaf := _leaf_mesh()
	leaf.surface_set_material(0, paper)
	leaves.mesh = leaf
	add_child(leaves)
	_leaves = leaves


## 잎맥을 따라 접히고 끝이 말린 마른 잎. 잎맥은 밝고 가장자리는 짙다
func _leaf_mesh() -> ArrayMesh:
	var half := [0.0, 0.010, 0.0155, 0.0165, 0.013, 0.0075, 0.0]   # 밑동부터 끝까지의 반폭
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in half.size():
		var along := float(i) / (half.size() - 1)
		var y := (along - 0.5) * 0.055
		var curl := 0.012 * along * along
		for side: float in [-1.0, 0.0, 1.0]:
			var shade := 1.0 if side == 0.0 else (0.62 if side < 0.0 else 0.74)
			tool.set_color(Color(shade, shade, shade))
			tool.add_vertex(Vector3(side * half[i], y, curl + absf(side) * half[i] * 0.45))
	for i in half.size() - 1:
		for k in 2:
			var n := i * 3 + k
			for corner: int in [n, n + 1, n + 4, n, n + 4, n + 3]:
				tool.add_index(corner)
	# 잎자루
	var stem := half.size() * 3
	for point: Vector3 in [Vector3(-0.0008, -0.0275, 0), Vector3(0.0008, -0.0275, 0), Vector3(0.002, -0.044, 0.003)]:
		tool.set_color(Color(0.6, 0.55, 0.5))
		tool.add_vertex(point)
	for k in 3:
		tool.add_index(stem + k)
	return tool.commit()


func _add_dust() -> void:
	var dust := CPUParticles3D.new()
	dust.position = Vector3(0, 1.5, -7)
	dust.amount = 70
	dust.lifetime = 11.0
	dust.preprocess = 11.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(1.6, 1.3, 8)
	dust.direction = Vector3(1, 0.2, 0.3)
	dust.spread = 180.0
	dust.gravity = Vector3.ZERO
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.09
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.2
	dust.color = Color(1.0, 0.68, 0.36)
	dust.color_ramp = Speck.fade([[0.0, 0.0], [0.3, 0.5], [0.7, 0.5], [1.0, 0.0]])
	dust.mesh = Speck.mesh(0.009)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	_dust = dust


func _add_birds() -> void:
	_birds = MultiMesh.new()
	_birds.transform_format = MultiMesh.TRANSFORM_3D
	_birds.use_custom_data = true
	_birds.mesh = _bird_mesh()
	_birds.instance_count = BIRD_COUNT
	for i in BIRD_COUNT:
		_birds.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), 0, 0))
		_birds.set_instance_transform(i, _bird_transform(i, 0.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _birds
	node.material_override = _shader_material("bird")
	node.custom_aabb = AABB(FLOCK_CENTER - Vector3(60, 25, 60), Vector3(120, 50, 120))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_flock = node


## 무리가 함께 큰 원을 돌되, 한 마리마다 간격과 높이가 조금씩 달라진다.
func _bird_transform(i: int, time: float) -> Transform3D:
	var offset := fmod(i * 0.618, 1.0)
	var here := _bird_position(i, offset, time)
	var ahead := _bird_position(i, offset, time + 0.2)
	return Transform3D(Basis.looking_at(ahead - here), here)


func _bird_position(i: int, offset: float, time: float) -> Vector3:
	var angle := time * 0.115 + i * 0.075 + sin(time * 0.23 + offset * 9.0) * 0.05
	var radius := 30.0 + offset * 9.0 + sin(time * 0.17 + i) * 2.0
	var height := sin(time * 0.31 + offset * 12.0) * 1.8 + offset * 6.0 + sin(angle * 2.0) * 4.0
	return FLOCK_CENTER + Vector3(cos(angle) * radius, height, sin(angle) * radius * 0.8)


func _bird_mesh() -> ArrayMesh:
	# 몸통 마름모와 두 번 꺾인 날개 한 쌍. 앞은 -Z.
	var points := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		points.append_array([Vector3(0, 0, -0.10), Vector3(side * 0.34, 0.05, -0.12), Vector3(0, 0, 0.10)])
		points.append_array([Vector3(side * 0.34, 0.05, -0.12), Vector3(side * 0.72, 0, 0.08), Vector3(side * 0.30, 0.03, 0.04)])
	points.append_array([Vector3(0, 0.02, -0.26), Vector3(-0.05, 0, 0.0), Vector3(0.05, 0, 0.0)])
	points.append_array([Vector3(0, 0, 0.02), Vector3(-0.07, 0, 0.30), Vector3(0.07, 0, 0.30)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _add_ambience() -> void:
	_evening = _loop("evening_ambience")
	_crickets = _loop("crickets")
	_songbirds = _loop("birds")


func _loop(sound: String) -> AudioStreamPlayer:
	var stream: AudioStreamOggVorbis = load("res://alley/sounds/%s.ogg" % sound)
	stream.loop = true
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.play()
	return player


## 들판의 반딧불이와 등불에 모여든 나방
func _add_night_insects() -> void:
	_fireflies = CPUParticles3D.new()
	_fireflies.position = Vector3(6.5, 0.9, -10)
	_fireflies.amount = 34
	_fireflies.lifetime = 6.0
	_fireflies.randomness = 0.6
	_fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fireflies.emission_box_extents = Vector3(4.6, 0.7, 13)
	_fireflies.spread = 180.0
	_fireflies.gravity = Vector3.ZERO
	_fireflies.initial_velocity_min = 0.08
	_fireflies.initial_velocity_max = 0.3
	_fireflies.color = Color(1.7, 2.4, 0.45)
	# 몇 번 켜졌다 꺼진다
	_fireflies.color_ramp = Speck.fade([[0.0, 0.0], [0.12, 1.0], [0.24, 0.05], [0.42, 1.0], [0.55, 0.05], [0.76, 1.0], [1.0, 0.0]])
	_fireflies.mesh = Speck.mesh(0.022)
	add_child(_fireflies)
	_moths = CPUParticles3D.new()
	_moths.position = Vector3(-1.44, 1.76, -10.32)
	_moths.amount = 5
	_moths.lifetime = 2.6
	_moths.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	_moths.emission_sphere_radius = 0.2
	_moths.spread = 180.0
	_moths.gravity = Vector3.ZERO
	_moths.initial_velocity_max = 0.3
	_moths.orbit_velocity_min = -0.5
	_moths.orbit_velocity_max = 0.5
	_moths.radial_accel_min = -0.9
	_moths.radial_accel_max = -0.3
	_moths.color = Color(0.85, 0.62, 0.38)
	_moths.mesh = Speck.mesh(0.014)
	add_child(_moths)


func _shader_material(shader: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://alley/shaders/%s.gdshader" % shader)
	return material


func _color_material(roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = roughness
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _curve(points: Array) -> Curve:
	var curve := Curve.new()
	curve.max_value = 4.0
	for p: Array in points:
		curve.add_point(Vector2(p[0], p[1]))
	return curve


func _colors(list: Array) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(range(list.size()).map(func(i: int) -> float: return i / float(list.size() - 1)))
	gradient.colors = PackedColorArray(list)
	return gradient
