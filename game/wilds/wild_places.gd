class_name WildPlaces
extends Node3D
## 넓은 땅의 새 장소들: 밀밭 마을, 풍차, 큰 돌다리, 길가 여관, 수도원 터, 채석장, 동쪽 관문. 모형은 art/wilds/places.py가 만든다.
## 장소마다 다가가면 세우고 멀어지면 치운다.

const MODEL := "res://wilds/models/places.glb"
const KORNAU := Vector2(856, -300)
const MILL := Vector2(746, -434)
const SHEPHERD := Vector2(642, -560)
const ORCHARD := Vector2(924, -500)
const FISHER := Vector2(1074, 176)
const INN := Vector2(1484, -222)
const ABBEY := Vector2(1606, 78)
const QUARRY := Vector2(1500, -560)
const MARSH := Vector2(1720, 176)
const GATE := Vector2(2068, -284.5)
const SPOTS := [["밀밭 마을", KORNAU, 70.0], ["풍차 언덕", MILL, 26.0], ["양치기의 오두막", SHEPHERD, 22.0], ["과수원", ORCHARD, 42.0], ["낚시꾼의 집", FISHER, 20.0], ["길가 여관", INN, 30.0],
	["허물어진 수도원", ABBEY, 36.0], ["버려진 채석장", QUARRY, 34.0], ["안개 늪", MARSH, 84.0], ["동쪽 관문", GATE, 34.0], ["아우렌 다리", Vector2(1243, -254), 28.0], ["왕의 다리", Vector2(386, -311), 14.0]]
const LOOKS := {
	"plaster": ["res://alley/textures/plaster", {tint = Color(0.98, 0.87, 0.69), saturation = 0.8, moss = 0.05, grime = 1.0}],
	"white": ["res://alley/textures/plaster", {tint = Color(1.08, 1.02, 0.90), saturation = 0.6, moss = 0.10, grime = 0.8}],
	"timber": ["res://alley/textures/timber", {tint = Color(0.62, 0.47, 0.35), saturation = 0.7, grime = 0.4}],
	"plank": ["res://alley/textures/plank", {tint = Color(0.80, 0.68, 0.54), saturation = 0.55, grime = 0.6}],
	"painted": ["res://alley/textures/plank", {tint = Color(0.40, 0.56, 0.52), saturation = 0.35}],
	"straw": ["res://lower/textures/straw", {tint = Color(0.52, 0.44, 0.32), saturation = 0.5, moss = 0.55, reed = 1.0}],
	"tile": ["res://alley/textures/clay", {tint = Color(0.72, 0.50, 0.40), saturation = 0.75, moss = 0.35, age = 0.8}],
	"wall": ["res://alley/textures/stone", {tint = Color(1.12, 1.04, 0.92), saturation = 0.7, moss = 0.40, age = 1.0}],
	"rock": ["res://alley/textures/rock", {tint = Color(0.92, 0.86, 0.76), saturation = 0.6, moss = 0.35, age = 0.7}],
	"canvas": ["res://inn/textures/linen", {tint = Color(0.86, 0.79, 0.66)}],
	"gold": ["res://alley/textures/rock", {tint = Color(1.5, 0.98, 0.32), metal = 0.7, roughness_scale = 0.5, saturation = 0.2}],
	"iron": ["res://alley/textures/rock", {tint = Color(0.15, 0.14, 0.135), metal = 0.5, roughness_scale = 0.75, saturation = 0.15}],
}
const SMALL := ["pane", "iron", "gold", "logend", "bark", "dark", "sack", "painted"]      ## 멀리서는 보이지 않는 것
const NEAR := 620.0              ## 이 안에 들면 세운다
const RIVER := -0.84             ## 낚시꾼의 집 앞을 흐르는 물의 높이
const SAIL_AT := Vector3(0, 10.1, 3.25)

## 조각을 놓는 자리: [조각, 자리, 앞이 바라보는 쪽(0은 남쪽), 크기, 높이]
const LAID := {
	"kornau": [KORNAU, [["farmhouse", Vector2(809, -327), -0.10], ["cottage", Vector2(832, -322), -0.12], ["longhouse", Vector2(884, -317), -0.18], ["barn", Vector2(906, -330), 1.35], ["cottage", Vector2(924, -302), -0.2],
		["cottage", Vector2(813, -288), 3.02], ["store", Vector2(830, -279), 2.9], ["longhouse", Vector2(893, -272), 2.95], ["farmhouse", Vector2(872, -254), -1.35], ["barn", Vector2(826, -254), 1.75], ["cottage", Vector2(869, -231), -1.40],
		["store", Vector2(913, -279), 3.0], ["store", Vector2(789, -329), 0.1],
		["trough", Vector2(864.5, -308.5), 0.3], ["wagon", Vector2(838, -293), 0.35], ["wagon", Vector2(893, -328), 1.9], ["shrine", Vector2(849.5, -291.5), 0.8],
		["cottage", Vector2(841, -240), 1.62], ["cottage", Vector2(858, -326), -0.05], ["cottage", Vector2(942, -284), 2.95], ["farmhouse", Vector2(787, -289), 3.0],
		["well", Vector2(853, -309.5), 0.4], ["cart", Vector2(899, -262), 1.1], ["cart", Vector2(817, -315), 2.4]]],
	"mill": [MILL, [["mill", MILL, 0.45], ["store", Vector2(757, -441), 0.6], ["wagon", Vector2(752, -426), 1.2]]],
	"span": [Vector2(1243, -254), [["span", Vector2(1243, -254), 0.0]]],
	"small_bridge": [Vector2(386, -311), [["arch", Vector2(386, -311), 0.0]]],
	"inn": [INN, [["inn", Vector2(1482, -221), 0.0], ["stable", Vector2(1503, -219), -0.35], ["trough", Vector2(1494, -211), 0.1], ["wagon", Vector2(1465, -214), 0.5], ["store", Vector2(1467, -230), 0.4]]],
	"abbey": [ABBEY, [["nave", Vector2(1606, 80), -0.25], ["belfry", Vector2(1590.5, 90), -0.25], ["cloister", Vector2(1606, 98), -0.25], ["cloister", Vector2(1615.5, 93), 1.32]]],
	"quarry": [QUARRY, [["crane", Vector2(1509, -556), 2.3], ["blocks", Vector2(1503, -562), 0.4], ["blocks", Vector2(1514, -549), 1.6], ["cart", Vector2(1508, -547), 0.4], ["hut", Vector2(1519, -541), 0.9]]],
	"shepherd": [SHEPHERD, [["hut", Vector2(640, -563), 0.5], ["fold", Vector2(652, -570), 0.6]]],
	"fisher": [FISHER, [["cabin", Vector2(1072, 172), 0.5], ["jetty", Vector2(1074.5, 211.5), 1.30], ["boat", Vector2(1087.5, 212.8), 1.45]]],
	"gate": [GATE, [["gate", GATE, 0.0], ["wagon", Vector2(2046, -290), 0.1], ["milestone", Vector2(2050, -280.5), 0.0]]],
	"fields": [Vector2(960, -100), [["scarecrow", Vector2(792, -120), 0.6], ["scarecrow", Vector2(905, -190), 2.2], ["scarecrow", Vector2(985, -330), 1.0], ["scarecrow", Vector2(940, 20), 0.2], ["scarecrow", Vector2(1010, -170), 3.0], ["scarecrow", Vector2(720, 60), 1.4]]],
}
const FAR := {"mill": 2200.0, "sails": 1600.0, "gate": 1500.0, "belfry": 1300.0, "nave": 900.0, "span": 800.0, "inn": 700.0, "barn": 600.0, "farmhouse": 560.0, "longhouse": 560.0, "cottage": 520.0, "store": 420.0, "arch": 420.0, "stable": 380.0, "cabin": 360.0, "cloister": 360.0, "crane": 260.0, "fold": 260.0, "hut": 320.0, "wagon": 150.0, "scarecrow": 190.0, "boat": 160.0, "jetty": 260.0, "blocks": 180.0}

static var pieces := {}          ## 조각: {재질: 모형}
static var solids := {}
static var _looks := {}

var _set := {}                   # 세운 장소
var _sails: Node3D
var _spin := 0.6
var _look_wait := 0.0


static func gather() -> void:
	if not pieces.is_empty():
		return
	for file: String in [MODEL, WildThings.MODEL, MountainThings.MODEL]:
		var all: Node = load(file).instantiate()
		for node: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
			var name := String(node.name).split("__")
			if name[1] != "solid":
				pieces.get_or_add(name[0], {})[name[1]] = node.mesh
			elif not solids.has(name[0]):
				var shape: ConcavePolygonShape3D = node.mesh.create_trimesh_shape()
				shape.backface_collision = true
				solids[name[0]] = shape
		all.free()


static func look(stuff: String) -> Material:
	if _looks.has(stuff):
		return _looks[stuff]
	var made: ShaderMaterial
	if stuff in ["pane", "flag"]:
		made = ShaderMaterial.new()
		made.shader = load(Wilds.FOLDER + "shaders/%s.gdshader" % {"pane": "pane", "flag": "cloth"}[stuff])
		if stuff == "flag":
			made.set_shader_parameter("weave", load("res://inn/textures/linen.webp"))
	elif LOOKS.has(stuff):
		made = ShaderMaterial.new()
		made.shader = load(Wilds.FOLDER + "shaders/places.gdshader")
		made.set_shader_parameter("albedo_tex", load(LOOKS[stuff][0] + ".webp"))
		made.set_shader_parameter("detail_tex", load(LOOKS[stuff][0] + "_n.webp"))
		for key: String in LOOKS[stuff][1]:
			var value: Variant = LOOKS[stuff][1][key]
			made.set_shader_parameter(key, Vector3(value.r, value.g, value.b) if value is Color else value)
	else:
		var from: Dictionary = WildThings.LOOKS if WildThings.LOOKS.has(stuff) else MountainThings.LOOKS
		made = HouseModel.material(("wild_" if WildThings.LOOKS.has(stuff) else "mountain_") + stuff, from[stuff][0], from[stuff][1])
	_looks[stuff] = made
	return made


## 장소 하나를 세운다
func _raise(name: String) -> void:
	gather()
	var root := Node3D.new()
	root.name = name.capitalize()
	var body := StaticBody3D.new()
	root.add_child(body)
	for one: Array in LAID[name][1]:
		var spot: Vector2 = one[1]
		var at := Transform3D(Basis(Vector3.UP, one[2]), Wilds.on(spot.x, spot.y))
		if one[0] in ["span", "arch"]:
			at = _bridge(one[0], spot)
		elif one[0] == "jetty":
			at.origin.y = RIVER
		elif one[0] == "boat":
			at.origin.y = RIVER - 0.12
		root.add_child(_piece(one[0], at, body))
		if one[0] == "mill":
			_sails = _piece("sails", at * Transform3D(Basis(), SAIL_AT), body)
			root.add_child(_sails)
	add_child(root)
	_set[name] = root


## 다리는 길의 방향과 높이에 맞춘다
static func _bridge(piece: String, spot: Vector2) -> Transform3D:
	var line: Array = Wilds.here.plan.ways.king
	var best := 0
	for i in range(0, line.size(), 3):
		if Vector2(line[i] - spot.x, line[i + 2] - spot.y).length() < Vector2(line[best] - spot.x, line[best + 2] - spot.y).length():
			best = i
	var way := Vector2(line[best + 9] - line[best - 9], line[best + 11] - line[best - 7])
	return Transform3D(Basis(Vector3.UP, -way.angle()), Vector3(line[best], line[best + 1] + 0.02, line[best + 2]))


func _piece(piece: String, at: Transform3D, body: StaticBody3D) -> Node3D:
	var root := Node3D.new()
	root.transform = at
	var upto: float = FAR.get(piece, 110.0)
	for stuff: String in pieces[piece]:
		var node := MeshInstance3D.new()
		node.mesh = pieces[piece][stuff]
		node.material_override = look(stuff)
		node.visibility_range_end = minf(upto, 130.0) if stuff in SMALL and stuff != "pane" else upto
		if stuff in ["pane", "gold", "iron", "logend", "dark", "ground", "sack"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	if solids.has(piece):
		var shape := CollisionShape3D.new()
		shape.shape = solids[piece]
		shape.transform = at
		body.add_child(shape)
	return root


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree():
		return
	if is_instance_valid(_sails):
		_spin = move_toward(_spin, 0.55 + 0.5 * Weather.rain, delta * 0.1)
		_sails.rotate_object_local(Vector3.BACK, -_spin * delta)
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = 0.4
	var flat := Vector2(camera.global_position.x, camera.global_position.z)
	var names := LAID.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return flat.distance_squared_to(LAID[a][0]) < flat.distance_squared_to(LAID[b][0]))
	for name: String in names:
		var away := flat.distance_to(LAID[name][0])
		var reach: float = maxf(NEAR, FAR.get(name, 0.0))
		if away < reach and not _set.has(name):
			_raise(name)
			_look_wait = 0.0
			return
		if away > reach + 120.0 and _set.has(name):
			_set[name].queue_free()
			_set.erase(name)
