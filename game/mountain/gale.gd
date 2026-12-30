class_name Gale
extends Node3D
## 산바람. 높이 오르면 잠잠하다가 갑자기 몰아친다. 풀이 눕고 소리가 커지는 것이 먼저이고, 그다음에 몸이 밀린다.
## 멈춰 서서 버티면 거의 밀리지 않고, 바위나 담 뒤에서는 막힌다. 바람 마법을 쓰면 한동안 갈라져 나간다.

const WAY := Vector3(0.925, 0, 0.381)      ## 불어 가는 쪽. 풀이 눕는 쪽(blade.gdshader)과 같다
const LOW := 48.0                ## 이 높이부터 조금씩 세진다
const HIGH := 78.0
const PUSH := 2.5                ## 걷다가 맞을 때 밀리는 빠르기(m/s)
const BRACED := 0.22             ## 멈춰 서면 이만큼만 밀린다
const WARN := 1.5
const LULL := Vector2(7.0, 12.0)
const BLOW := Vector2(2.6, 3.8)
const PARTED := 7.0              ## 바람 마법으로 갈라 둔 시간
const COVER := 3.2               ## 바람 오는 쪽 이 안에 무엇이 있으면 막힌다

static var here: Gale

var state := "calm"              ## calm 잠잠, warn 몰려옴, blow 몰아침
var strength := 0.0              ## 지금 부는 세기 0~1

var _time := 0.0
var _until := 6.0
var _shelter := 1.0              # 바람이 몸에 닿는 정도
var _look := 0.0
var _parted := 0.0
var _shoved := Vector3.ZERO      # 비룡의 날갯짓처럼 다른 데서 온 바람
var _player: Node3D
var _air := AudioStreamPlayer.new()
var _gust := AudioStreamPlayer.new()
var _bits := CPUParticles3D.new()
var _streaks := CPUParticles3D.new()


func _ready() -> void:
	here = self
	add_to_group("gale")
	for player: AudioStreamPlayer in [_air, _gust]:
		player.bus = "Outside" if AudioServer.get_bus_index("Outside") >= 0 else "Master"
		add_child(player)
	_air.stream = load("res://mountain/sounds/air.ogg")
	(_air.stream as AudioStreamOggVorbis).loop = true
	_gust.stream = load("res://mountain/sounds/gust.ogg")
	_add_bits()
	_add_streaks()


## 그 높이에서 바람을 맞는 정도
static func exposure(at: Vector3) -> float:
	return smoothstep(LOW, HIGH, at.y) if Mountain.holds(at) and Place.of(at) not in ["hut", "icecave"] else 0.0


## 바람 마법으로 바람을 가른다. 불던 바람도 잦아든다
func part() -> void:
	if exposure(_player.global_position) > 0.0:
		_parted = PARTED * Magic.ease_of("wind")
		if state != "calm":
			_begin("calm")
			_until = PARTED
			get_tree().call_group("notice", "tell", "바람이 양옆으로 갈라졌다.")


## 다른 데서 일으킨 바람이 몸을 민다
func shove(way: Vector3) -> void:
	_shoved = way


func is_coming() -> bool:
	return state != "calm" and exposure(_player.global_position) > 0.3


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var at := _player.global_position
	var open := exposure(at)
	_parted = maxf(_parted - delta, 0.0)
	_time += delta
	match state:
		"calm":
			if _time > _until:
				if open > 0.25 and _parted <= 0.0 and not _player.wounds.fallen:
					_begin("warn")
					_gust.volume_db = lerpf(-14.0, -1.0, open)
					_gust.pitch_scale = randf_range(0.92, 1.08)
					_gust.play()
				else:
					_time = _until - 1.0
		"warn":
			if _time > WARN:
				_begin("blow")
				_until = randf_range(BLOW.x, BLOW.y)
		"blow":
			if _time > _until:
				_begin("calm")
				if open > 0.3:
					get_tree().call_group("notebook", "learn", "mountain")
				_until = randf_range(LULL.x, LULL.y)
	var goal := {"calm": 0.0, "warn": 0.32, "blow": 1.0}[state] as float
	strength = move_toward(strength, goal, delta * (0.9 if goal < strength else 1.6 if state == "blow" else 0.35))
	RenderingServer.global_shader_parameter_set("gale", clampf(strength + 0.10 * sin(Time.get_ticks_msec() * 0.0011) * float(open > 0.0), 0.0, 1.0))
	_look -= delta
	if _look <= 0.0 and strength > 0.05:
		_look = 0.15
		_shelter = 0.12 if _is_covered(at) else 1.0
	_blow_player(open)
	_play_air(open)
	var drawn := open * strength > 0.12
	for part: CPUParticles3D in [_bits, _streaks]:
		part.emitting = drawn and (part == _bits or strength > 0.5)
		if drawn:
			part.global_position = _player.eye_position() - WAY * (7.0 if part == _bits else 9.0)


func _begin(next: String) -> void:
	state = next
	_time = 0.0


func _is_covered(at: Vector3) -> bool:
	var from := at + Vector3(0, 1.0, 0)
	var query := PhysicsRayQueryParameters3D.create(from, from - WAY * COVER)
	query.exclude = [_player.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _blow_player(open: float) -> void:
	var hard := open * smoothstep(0.34, 1.0, strength) * _shelter
	var firm: float = (1.0 if _player.is_striding() else BRACED) * (0.6 if _player.blade.guarding else 1.0)
	_player.wind = WAY * PUSH * hard * firm + _shoved * lerpf(firm, 1.0, 0.4)
	_shoved = _shoved.lerp(Vector3.ZERO, 0.12)
	if hard > 0.0:
		_player.quake(0.006 * hard)


func _play_air(open: float) -> void:
	var loud := smoothstep(4.0, 60.0, _player.global_position.y) * (0.45 + 0.55 * maxf(open, 0.2)) if Mountain.holds(_player.global_position) and not IceCave.holds(_player.global_position) else 0.0
	if loud < 0.01:
		_air.stop()
		return
	if not _air.playing:
		_air.play(randf() * _air.stream.get_length())
	_air.volume_db = linear_to_db(loud * (0.55 + 0.45 * strength)) - 5.0


## 바람에 날리는 마른풀과 티끌
func _add_bits() -> void:
	_bits.emitting = false
	_bits.amount = 70
	_bits.lifetime = 1.1
	_bits.local_coords = false
	_bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_bits.emission_box_extents = Vector3(4.0, 2.4, 6.5)
	_bits.direction = WAY + Vector3(0, 0.06, 0)
	_bits.spread = 7.0
	_bits.gravity = Vector3(0, -0.6, 0)
	_bits.initial_velocity_min = 10.0
	_bits.initial_velocity_max = 17.0
	_bits.scale_amount_min = 0.5
	_bits.scale_amount_max = 1.5
	_bits.color = Color(0.40, 0.33, 0.17)
	_bits.color_ramp = Speck.fade([[0.0, 0.0], [0.2, 0.8], [0.8, 0.7], [1.0, 0.0]])
	_bits.mesh = Speck.mesh(0.07)
	add_child(_bits)


## 몰아칠 때 눈앞을 스쳐 가는 희미한 바람줄기
func _add_streaks() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := WAY.normalized()
	const STEPS := 6
	for side: Vector3 in [Vector3.UP, along.cross(Vector3.UP).normalized()]:
		for i in STEPS:
			for corner: Vector2 in [Vector2(0, -1), Vector2(1, -1), Vector2(1, 1), Vector2(0, -1), Vector2(1, 1), Vector2(0, 1)]:
				var t := (i + corner.x) / STEPS
				var wide := sin(PI * t)
				tool.set_color(Color(1, 1, 1, wide * wide))
				tool.add_vertex(along * (t - 0.5) * 3.2 + side * corner.y * 0.011 * wide + Vector3.UP * 0.10 * sin(t * 5.0))
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.disable_receive_shadows = true
	tool.set_material(look)
	_streaks.mesh = tool.commit()
	_streaks.emitting = false
	_streaks.amount = 26
	_streaks.lifetime = 0.9
	_streaks.local_coords = false
	_streaks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_streaks.emission_box_extents = Vector3(4.0, 2.6, 7.0)
	_streaks.direction = WAY
	_streaks.spread = 2.0
	_streaks.gravity = Vector3.ZERO
	_streaks.initial_velocity_min = 15.0
	_streaks.initial_velocity_max = 21.0
	_streaks.color = Color(0.93, 0.95, 1.0, 0.34)
	_streaks.color_ramp = Speck.fade([[0.0, 0.0], [0.25, 1.0], [0.7, 0.8], [1.0, 0.0]])
	_streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_streaks)
