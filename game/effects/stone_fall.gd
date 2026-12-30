class_name StoneFall
extends Node3D
## 위에서 떨어지는 것: 천장의 돌(stone), 진흙덩이(mud). 떨어질 자리의 땅이 먼저 어두워지고 둥근 테두리가 조여든다. 그 자리를 벗어나면 된다.

const WARN := 1.05               ## 자리가 보이고 떨어질 때까지
const FROM := 9.0

static var _lumps := {}

var _kind := "stone"
var _hurt := 0.0
var _wide := 1.15
var _by := "warden"
var _foe: Node3D
var _player: Node3D
var _time := 0.0
var _landed := false
var _mark := MeshInstance3D.new()
var _look := ShaderMaterial.new()
var _stone := MeshInstance3D.new()
var _dust := CPUParticles3D.new()
var _sound := AudioStreamPlayer3D.new()


## at의 땅에 떨어뜨린다. wait만큼 늦게 시작한다
static func drop(parent: Node, at: Vector3, much: float, by: String, foe: Node3D, player: Node3D, kind := "stone", wide := 1.15, wait := 0.0) -> StoneFall:
	var made := StoneFall.new()
	made._kind = kind
	made._hurt = much
	made._by = by
	made._foe = foe
	made._player = player
	made._wide = wide
	made._time = -wait
	made.visible = false
	parent.add_child(made)
	made.global_position = at
	return made


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * _wide * 2.3
	_mark.mesh = plane
	_look.shader = load("res://effects/fall_mark.gdshader")
	_mark.material_override = _look
	_mark.position.y = 0.05
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mark)
	_stone.mesh = _lump(_kind)
	_stone.material_override = ThrownStone.skin()
	_stone.scale = Vector3(1.0, 0.95, 1.1) * _wide * 0.42
	_stone.rotation = Vector3(randf(), randf(), randf()) * TAU
	if _kind == "mud":
		var wet := ThrownStone.skin().duplicate()
		wet.set_shader_parameter("tint", Vector3(0.22, 0.17, 0.11))
		_stone.material_override = wet
	_stone.visible = false
	add_child(_stone)
	_dust.emitting = false
	_dust.one_shot = true
	_dust.explosiveness = 0.95
	_dust.amount = 34
	_dust.angle_max = 360.0
	_dust.lifetime = 1.0
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_dust.emission_sphere_radius = 0.3
	_dust.direction = Vector3.UP
	_dust.spread = 75.0
	_dust.gravity = Vector3(0, -6.0, 0)
	_dust.initial_velocity_min = 1.0
	_dust.initial_velocity_max = 4.5
	_dust.damping_max = 3.0
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 2.0
	_dust.color = Color(0.20, 0.15, 0.10) if _kind == "mud" else Color(0.46, 0.44, 0.41)
	_dust.color_ramp = Speck.fade([[0.0, 0.0], [0.06, 0.55], [1.0, 0.0]])
	_dust.mesh = Speck.puff(0.70)
	add_child(_dust)
	_sound.unit_size = 7.0
	_sound.max_distance = 45.0
	add_child(_sound)


func _physics_process(delta: float) -> void:
	_time += delta
	visible = _time > 0.0
	if not visible:
		return
	_look.set_shader_parameter("near", clampf(_time / WARN, 0.0, 1.0))
	_look.set_shader_parameter("much", 1.0 - smoothstep(WARN, WARN + 0.25, _time))
	var fall := WARN - _time
	if not _landed:
		_stone.visible = fall < 0.42
		_stone.position.y = _wide * 0.3 + maxf(fall, 0.0) / 0.42 * FROM
		_stone.rotation += Vector3(5.0, 3.0, 2.0) * delta
		if fall <= 0.0:
			_land()
	elif _time > WARN + 1.4:
		_stone.position.y -= delta * 0.9
		if _time > WARN + 2.4:
			queue_free()


func _land() -> void:
	_landed = true
	_dust.emitting = true
	_sound.stream = load("res://guild/sounds/%s.ogg" % ("stone_land" if _kind == "mud" else "slam"))
	_sound.pitch_scale = randf_range(0.7, 0.95) if _kind == "mud" else randf_range(1.0, 1.25)
	_sound.play()
	if not is_instance_valid(_player):
		return
	var way := (_player.global_position - global_position) * Vector3(1, 0, 1)
	_player.quake(0.02 * clampf(1.4 - way.length() / 8.0, 0.0, 1.0))
	if way.length() < _wide and absf(_player.global_position.y - global_position.y) < 1.6:
		_player.wounds.hurt(_hurt, global_position + Vector3(0.01, 1.0, 0), _by, _foe if is_instance_valid(_foe) else null)


## 떨어지는 덩이. 돌은 깨진 면이 있고 진흙은 뭉툭하다
static func _lump(kind: String) -> Mesh:
	if _lumps.has(kind):
		return _lumps[kind]
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 22
	ball.rings = 12
	var arrays := ball.get_mesh_arrays()
	var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.55
	noise.fractal_octaves = 3
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	var cuts: Array[Plane] = []
	for i in 13:
		cuts.append(Plane(Vector3(dice.randfn(), dice.randfn(), dice.randfn()).normalized(), dice.randf_range(0.62, 0.86)))
	for i in spots.size():
		var at := spots[i] * (1.0 + (0.42 if kind == "mud" else 0.14) * noise.get_noise_3dv(spots[i] * 2.0))
		if kind != "mud":                # 평면으로 깎아 낸다
			for cut in cuts:
				var over := cut.distance_to(at)
				if over > 0.0:
					at -= cut.normal * over
			at *= 1.0 + 0.05 * noise.get_noise_3dv(at * 7.0)
		spots[i] = at
	arrays[Mesh.ARRAY_VERTEX] = spots
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.generate_normals()
	tool.generate_tangents()
	_lumps[kind] = tool.commit()
	return _lumps[kind]
