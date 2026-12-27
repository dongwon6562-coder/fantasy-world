class_name Fairground
extends Node3D
## 축제가 열린 광장의 모습. 등불 줄, 모닥불, 잔칫상, 악사의 자리, 과녁 놀이를 세우고 거둔다.
## 모형과 구운 빛은 art/festival/festival.py가 만든다. 광장(Square) 밑에 달아서 광장이 가려지면 함께 쉰다.

const MODEL := "res://events/models/festival.glb"
const TEXTURES := "res://events/textures/"
const LIVING := 2                ## 등불의 실제 빛을 받는 층. Alley.LIVING_LAYER와 같다
const AMBER := Color(1.0, 0.56, 0.24)
## 사람과 잎을 비추는 빛: [자리, 닿는 거리, 세기]. 벽과 바닥의 빛은 구워 두었다
const GLOWS := [[Vector3(0.6, 2.6, 23.4), 5.2, 1.5], [Vector3(0.6, 2.6, 26.4), 5.2, 1.5], [Vector3(-4.6, 2.7, 11.6), 4.2, 1.3], [Vector3(-9.2, 2.2, 28.3), 4.2, 1.3], [Vector3(0.0, 2.6, 9.2), 3.6, 1.1], [Vector3(-3.6, 3.0, 18.4), 4.6, 1.1], [Vector3(5.0, 3.0, 19.8), 4.8, 1.1]]
## 모닥불의 불꽃: [x, z, 너비, 높이]. 통나무 바깥으로도 혀를 내민다
const TONGUES := [[0.0, 0.0, 1.15, 2.35], [0.12, -0.10, 0.85, 1.90], [-0.14, 0.08, 0.90, 2.05], [0.46, 0.05, 0.62, 1.05], [-0.45, -0.10, 0.60, 1.15], [0.08, 0.47, 0.64, 1.10], [-0.10, -0.46, 0.62, 1.00], [0.34, 0.34, 0.52, 0.85], [-0.33, 0.36, 0.54, 0.95], [0.35, -0.33, 0.50, 0.90], [-0.34, -0.35, 0.54, 0.80]]
const GRACE := 34.0              ## 작은 물건은 이보다 멀면 그리지 않는다

static var spots: Dictionary     ## art/festival/festival.py가 적은 자리

var lit := 0.0                   ## 등불과 불이 켜진 정도
var goal := 0.0
var _fire: HearthFire
var _candles: HearthFire
var _glow := OmniLight3D.new()
var _glows: Array[OmniLight3D] = []
var _sparks := CPUParticles3D.new()
var _noise := FastNoiseLite.new()
var _flare := 0.0                # 춤이 잘 맞아 불이 확 오른 정도
var _shower := CPUParticles3D.new()      # 그때 솟는 불티
var _time := 0.0


static func plan() -> Dictionary:
	if spots.is_empty():
		spots = load("res://events/festival.json").data
	return spots


static func point(at: Array) -> Vector3:
	return Vector3(at[0], at[1], at[2])


## 쓰는 파일. 미리 뒤에서 읽어 둔다
static func needs() -> PackedStringArray:
	var files := PackedStringArray([MODEL])
	for name: String in ["lightmap", "nightmap", "daymap", "feast_square", "feast_festival"]:
		files.append(TEXTURES + name + ".res")
	return files


func _ready() -> void:
	name = "Fairground"
	_noise.frequency = 1.0
	var model: Node3D = load(MODEL).instantiate()
	add_child(model)
	var town: Node3D = get_tree().get_first_node_in_group("quality")
	town.dress_festival(model, TEXTURES)
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_finish(node)
	_add_solids()
	_add_fire()
	for spot: Array in GLOWS:
		_glows.append(_light(spot[0], spot[1]))
	_glow = _light(point(plan().fire) + Vector3(0, 1.0, 0), 8.5)
	_glow.light_color = Color(1.0, 0.46, 0.16)
	_show_light()


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("feast", 0.0)
	var town := get_tree().get_first_node_in_group("quality")
	if town != null and town.has_method("undress_festival"):
		town.undress_festival()


func _finish(node: MeshInstance3D) -> void:
	var key := String(node.name).get_slice("__", 0)
	var group := String(node.name).get_slice("__", 1).get_slice("_", 0)
	node.lod_bias = 0.55
	if key == "paper":
		var paper := ShaderMaterial.new()
		paper.shader = load("res://events/shaders/lantern.gdshader")
		node.material_override = paper
	elif key == "flag":
		var flag := ShaderMaterial.new()
		flag.shader = load("res://events/shaders/flag.gdshader")
		flag.set_shader_parameter("weave", load("res://inn/textures/linen.webp"))
		for map: String in ["lightmap", "nightmap", "daymap"]:
			flag.set_shader_parameter(map, load(TEXTURES + map + ".res"))
		flag.set_shader_parameter("feastmap", load(TEXTURES + "feast_festival.res"))
		node.material_override = flag
	if group in ["food", "strings", "lamps", "ribbon"] or key in ["rope", "iron", "food_apple_01", "dark"]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if group == "food":
		node.visibility_range_end = GRACE


func _light(at: Vector3, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = AMBER
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.2
	lamp.light_cull_mask = LIVING
	lamp.light_specular = 0.4
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 26.0
	lamp.distance_fade_length = 8.0
	add_child(lamp)
	return lamp


func _add_fire() -> void:
	var at := point(plan().fire)
	_fire = HearthFire.new()
	_fire.setup(at + Vector3(0, 0.10, 0), 1.0, 13.0)
	_fire.strength = 1.25
	_fire.tongues = TONGUES
	add_child(_fire)
	_candles = HearthFire.new()
	_candles.only_candles = true
	for one: Array in plan().candles:
		_candles.candles.append(point(one))
	add_child(_candles)
	# 밤하늘로 솟는 불티
	_sparks.position = at + Vector3(0, 1.3, 0)
	_sparks.amount = 70
	_sparks.lifetime = 4.2
	_sparks.preprocess = 4.0
	_sparks.randomness = 1.0
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparks.emission_sphere_radius = 0.35
	_sparks.direction = Vector3.UP
	_sparks.spread = 16.0
	_sparks.gravity = Vector3(0.10, 0.28, 0.05)
	_sparks.initial_velocity_min = 0.5
	_sparks.initial_velocity_max = 1.5
	_sparks.tangential_accel_min = -0.5
	_sparks.tangential_accel_max = 0.5
	_sparks.color = Color(4.0, 1.25, 0.26)
	_sparks.color_ramp = Speck.fade([[0.0, 1.0], [0.5, 0.9], [1.0, 0.0]])
	_sparks.mesh = Speck.mesh(0.016)
	_sparks.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 12, 8))
	add_child(_sparks)
	_shower = _sparks.duplicate()
	_shower.amount = 40
	_shower.preprocess = 0.0
	_shower.lifetime = 1.8
	_shower.one_shot = true
	_shower.explosiveness = 0.85
	_shower.emitting = false
	_shower.initial_velocity_min = 1.6
	_shower.initial_velocity_max = 3.6
	_shower.spread = 26.0
	add_child(_shower)


## 불길이 확 오르며 불티가 솟는다
func burst() -> void:
	_flare = 1.0
	_shower.restart()


func _add_solids() -> void:
	var body := StaticBody3D.new()
	var stage := Vector2(plan().stage.at[1][0], plan().stage.at[1][1])
	for block: Array in plan().blocks:
		var shape := BoxShape3D.new()
		var low := Vector2(block[0], block[1]).distance_to(stage) < 0.4      # 악사의 마루는 낮다
		shape.size = Vector3(block[2] * 2.0, plan().stage.floor * 2.0 if low else 2.0, block[3] * 2.0)
		var solid := CollisionShape3D.new()
		solid.shape = shape
		solid.position = Vector3(block[0], 0.0 if low else 1.0, block[1])
		solid.rotation.y = block[4]
		body.add_child(solid)
	add_child(body)


## 등불을 켜거나 끈다. at_once면 바로 그렇게 되어 있다
func kindle(on: bool, at_once := false) -> void:
	goal = float(on)
	if at_once:
		lit = goal
		_show_light()


func _process(delta: float) -> void:
	_time += delta
	lit = move_toward(lit, goal, delta / 6.0)
	_flare = maxf(_flare - delta * 1.6, 0.0)
	_show_light()


func _show_light() -> void:
	var seen := lit * lerpf(1.0, 0.25, Day.light)
	var beat := 1.0 + _noise.get_noise_1d(_time * 6.0) * 0.16 + _noise.get_noise_1d(_time * 1.4 + 50.0) * 0.12 + _flare * 0.45
	RenderingServer.global_shader_parameter_set("feast", seen * lerpf(1.0, beat, 0.45))
	_fire.visible = lit > 0.02
	_fire.listen(lit > 0.02)
	_candles.visible = lit > 0.3
	_sparks.emitting = lit > 0.5
	_glow.light_energy = 4.2 * seen * beat
	_glow.visible = seen > 0.01
	for i in _glows.size():
		_glows[i].light_energy = GLOWS[i][2] * seen
		_glows[i].visible = seen > 0.01
