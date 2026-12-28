class_name CityAir
extends Node3D
## 큰 도시에 숨을 불어넣는 것들: 웅성거림, 분수와 종소리, 굴뚝 연기, 화톳불, 등불의 빛, 성탑의 깃발, 류트를 타는 사람.

const SOUNDS := "res://city/sounds/"
const LIT := 26.0                ## 이보다 먼 등불은 사람을 비추지 않는다
const SMOKES := 9                ## 가까운 굴뚝 몇 개에서만 연기가 난다
const HUNG := ["wooden_lantern_01__props_504", "lampglass__props_504"]     ## 하나만 떨어져 있는 등불. 가판에 걸 등불은 이 모형을 빌린다
const BELL := Vector3(-34.0, 16.0, -209.0)

var crowd: Crowd

var _market := _voice("crowd", Vector3(-12, 2, -221), 15.0, 90.0)
var _street := _voice("few", Vector3(-10.5, 1, -186), 9.0, 60.0)
var _water := _voice("", Vector3(-13.5, 0.4, -221), 3.4, 32.0)
var _bell := _voice("", BELL, 45.0, 400.0)
var _lamps: Array[OmniLight3D] = []
var _braziers: Array[Node3D] = []
var _stall_lamps := Node3D.new() # 밤에 가판마다 거는 등불
var _day := -1
var _look := 0.0


func _ready() -> void:
	var plan: Dictionary = crowd.ways.plan
	_water.stream = _looped("res://forest/sounds/stream.ogg")
	_water.pitch_scale = 1.25
	_bell.stream = load(SOUNDS + "bell.ogg")
	for player: AudioStreamPlayer3D in [_market, _street, _water]:
		player.play(randf() * 10.0)
	for at: Array in plan.lanterns:
		_add_lamp(Vector3(at[0], at[2] + 0.1, -at[1]), 5.0, 1.0)
	for at: Array in plan.fires:
		var fire := HearthFire.new()
		fire.setup(Vector3(at[0], at[2], -at[1]), 0.85, 10.0)
		add_child(fire)
		_braziers.append(fire)
		_add_lamp(Vector3(at[0], at[2] + 0.5, -at[1]), 7.5, 1.7)
	var life := get_tree().current_scene.get_node_or_null("Life")
	if life != null:
		for i in SMOKES:
			var at: Array = plan.smokes[i * plan.smokes.size() / SMOKES]
			var smoke: Node3D = life.make_smoke(Vector3(at[0], at[2], -at[1]))
			add_child(smoke)
	_hang_lamps(plan.stalls)
	_add_pennants(plan.pennants)
	Day.changed.connect(_follow_time)
	_follow_time()


func _voice(sound: String, at: Vector3, near: float, far: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	if sound:
		player.stream = _looped(SOUNDS + sound + ".ogg")
	player.position = at
	player.unit_size = near
	player.max_distance = far
	player.bus = "Outside" if AudioServer.get_bus_index("Outside") >= 0 else "Master"
	add_child(player)
	return player


static func _looped(path: String) -> AudioStream:
	var stream: AudioStreamOggVorbis = load(path)
	stream.loop = true
	return stream


func _add_lamp(at: Vector3, reach: float, much: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color(1.0, 0.60, 0.28)
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.3
	lamp.light_cull_mask = 2
	lamp.light_energy = 0.0
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = LIT - 6.0
	lamp.distance_fade_length = 6.0
	lamp.set_meta("much", much)
	add_child(lamp)
	_lamps.append(lamp)


## 가판 지붕의 가운데 들보에 등불을 건다. 자리는 art/city/build_city.py의 stall_lamps와 같아야 빛과 맞는다
func _hang_lamps(stalls: Array) -> void:
	add_child(_stall_lamps)
	var places: Array[Transform3D] = []
	for one: Dictionary in stalls:
		var way := deg_to_rad(one.keeper[2])
		var at := Vector3(one.at[0] + 0.3 * cos(way), one.at[2] + 2.06, -one.at[1] - 0.3 * sin(way))
		places.append(Transform3D(Basis(Vector3.UP, way).scaled(Vector3.ONE * 0.8), at))
		_add_lamp(at, 4.0, 0.9)
	var middle := Vector3.INF
	for name: String in HUNG:
		var model := crowd.get_parent().find_child(name, true, false) as MeshInstance3D
		if model == null:
			continue
		if not middle.is_finite():
			middle = model.global_transform * model.mesh.get_aabb().get_center()
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = model.mesh
		many.instance_count = places.size()
		for i in places.size():
			many.set_instance_transform(i, places[i] * Transform3D(Basis(), -middle) * model.global_transform)
		var hung := MultiMeshInstance3D.new()
		hung.multimesh = many
		hung.material_override = model.get_active_material(0)
		hung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stall_lamps.add_child(hung)


## 바람에 흔들리는 삼각 깃발
func _add_pennants(list: Array) -> void:
	var cloth := PlaneMesh.new()
	cloth.size = Vector2(1, 1)
	cloth.subdivide_width = 10
	cloth.orientation = PlaneMesh.FACE_Z
	for one: Array in list:
		var flag := MeshInstance3D.new()
		flag.mesh = cloth
		var material := ShaderMaterial.new()
		material.shader = load("res://city/shaders/pennant.gdshader")
		material.set_shader_parameter("tint", Vector3(one[3], one[4], one[5]))
		material.set_shader_parameter("offset", float(one[0]))
		flag.material_override = material
		flag.position = Vector3(one[0], one[2], -one[1])
		flag.scale = Vector3(4.2, 1.7, 1.0)
		flag.custom_aabb = AABB(Vector3(-0.2, -1, -1), Vector3(1.6, 2, 2))
		flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flag)


## 때가 바뀌면 종이 울린다
func _follow_time() -> void:
	if is_inside_tree() and _day >= 0 and Day.part != _day and Day.PARTS[Day.part][0] in ["morning", "day", "dusk", "nightfall"]:
		var player: Node3D = get_tree().get_first_node_in_group("player")
		if player != null and City.holds(player.global_position):
			for i in {"morning": 3, "day": 5, "dusk": 4}.get(Day.PARTS[Day.part][0], 2):
				get_tree().create_timer(i * 2.6).timeout.connect(_bell.play)
	_day = Day.part


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.2
	var glow: float = smoothstep(0.15, 0.8, Day.night) * (1.0 - Day.light)
	for lamp in _lamps:
		lamp.light_energy = 1.4 * glow * lamp.get_meta("much")
		lamp.visible = glow > 0.0
	_stall_lamps.visible = Day.night > 0.2 and Day.light < 0.5
	var burning: bool = Day.light < 0.5 and Weather.rain < 0.5
	for fire in _braziers:
		fire.visible = burning
		fire.process_mode = Node.PROCESS_MODE_INHERIT if burning else Node.PROCESS_MODE_DISABLED
	# 사람이 많을수록 시끄럽다. 무서운 일이 나면 조용해진다
	var busy := clampf(crowd.shown() / float(City.PEOPLE), 0.0, 1.0)
	_market.volume_db = lerpf(_market.volume_db, linear_to_db(maxf(smoothstep(0.02, 0.8, busy), 0.001)) - 5.0, 0.25)
	_street.volume_db = lerpf(_street.volume_db, linear_to_db(maxf(smoothstep(0.0, 0.5, busy), 0.001)) - 7.0, 0.25)
	_water.volume_db = -5.0
