class_name Decor
extends Node3D
## 내 방에 놓는 물건 하나와, 놓을 수 있는 물건의 목록. 모형은 art/home/goods.py가 만든다.

const HERE := "res://home/"
const ALLEY := "res://alley/textures/"
const BAKERY := "res://bakery/textures/"
const INN := "res://inn/textures/"

## 놓는 곳(on): floor 바닥, top 상이나 창턱이나 바닥, rug 바닥에 깔기, wall 벽, window 길 쪽 창, bed 침대에 펴기.
## size는 폭, 높이, 깊이. desk가 있으면 그 위에 작은 것을 올릴 수 있다(윗면의 높이, 반폭, 반깊이).
const KINDS := {
	"table": {name = "탁자", on = "floor", size = Vector3(1.64, 0.505, 0.60), desk = [0.505, 0.76, 0.24]},
	"stool": {name = "걸상", on = "floor", size = Vector3(0.60, 0.418, 0.40), desk = [0.405, 0.23, 0.13]},
	"chest": {name = "궤짝", on = "floor", size = Vector3(0.88, 0.57, 0.48)},
	"bucket": {name = "나무통", on = "floor", size = Vector3(0.38, 0.22, 0.38)},
	"bowl": {name = "나무 그릇", on = "top", size = Vector3(0.24, 0.14, 0.23)},
	"pot": {name = "뚝배기", on = "top", size = Vector3(0.36, 0.22, 0.28)},
	"oldrug": {name = "낡은 깔개", on = "rug", size = Vector3(0.75, 0.02, 1.60)},
	"blanket_blue": {name = "푸른 담요", on = "bed", size = Vector3(0.43, 0.12, 0.33), price = 5, most = 1},
	"blanket_green": {name = "풀빛 담요", on = "bed", size = Vector3(0.43, 0.12, 0.33), price = 5, most = 1},
	"curtain": {name = "커튼", on = "window", size = Vector3(1.40, 1.30, 0.20), price = 6, most = 1},
	"starrug": {name = "별무늬 깔개", on = "rug", size = Vector3(1.12, 0.02, 2.06), price = 9, most = 2},
	"tapestry": {name = "별 벽걸이", on = "wall", size = Vector3(1.17, 1.42, 0.06), price = 12, most = 1},
	"vase": {name = "들꽃 꽃병", on = "top", size = Vector3(0.16, 0.44, 0.16), price = 3, most = 3},
	"candle": {name = "놋쇠 촛대", on = "top", size = Vector3(0.26, 0.40, 0.12), price = 7, most = 1},
	"teaset": {name = "찻주전자", on = "top", size = Vector3(0.38, 0.16, 0.29), price = 5, most = 1},
	"jar": {name = "밀 이삭 항아리", on = "floor", size = Vector3(0.34, 1.00, 0.34), price = 4, most = 2},
	"dish": {name = "무늬 접시", on = "wall", size = Vector3(0.27, 0.27, 0.04), price = 2, most = 4},
	# 큰 도시의 시장에서만 파는 것. like의 모형에 다른 빛깔(paint)을 입힌다
	"redrug": {name = "붉은 별 깔개", on = "rug", size = Vector3(1.12, 0.02, 2.06), price = 14, most = 2, like = "starrug", paint = {starrug = "starrug_red"}},
	"blanket_red": {name = "붉은 담요", on = "bed", size = Vector3(0.43, 0.12, 0.33), price = 8, most = 1, like = "blanket_blue", paint = {wool = "wool_blanket_red"}},
	"nighttapestry": {name = "밤빛 벽걸이", on = "wall", size = Vector3(1.17, 1.42, 0.06), price = 18, most = 1, like = "tapestry", paint = {tapestry = "tapestry_night"}},
	"silverstand": {name = "은빛 촛대", on = "top", size = Vector3(0.26, 0.40, 0.12), price = 16, most = 1, like = "candle", paint = {brass = "silver"}},
	"bluetea": {name = "푸른 찻주전자", on = "top", size = Vector3(0.38, 0.16, 0.29), price = 9, most = 1, like = "teaset", paint = {glaze = "glaze_blue"}},
	# 큰 거리의 초 가게에서만 파는 것
	"waxes": {name = "밀랍초 셋", on = "top", size = Vector3(0.23, 0.18, 0.23), price = 4, most = 3},
	"lantern": {name = "작은 등불", on = "top", size = Vector3(0.19, 0.37, 0.19), price = 8, most = 2},
	"redcandle": {name = "붉은 초를 꽂은 촛대", on = "top", size = Vector3(0.26, 0.40, 0.12), price = 9, most = 1, like = "candle", paint = {wax = "wax_red"}},
	"reddish": {name = "붉은 무늬 접시", on = "wall", size = Vector3(0.27, 0.27, 0.04), price = 4, most = 4, like = "dish", paint = {plate = "plate_red"}},
}

## 재질 이름: [그림, 셰이더 값]
const SURFACES := {
	"timber": [ALLEY + "timber", {tint = Color(0.62, 0.47, 0.35), normal_depth = 1.2}],
	"iron": [ALLEY + "rock", {tint = Color(0.20, 0.19, 0.185), metal = 0.35, roughness_scale = 0.75, saturation = 0.15, normal_depth = 0.6}],
	"linen": [INN + "linen", {tint = Color(1.0, 0.96, 0.88)}],
	"rug": [INN + "rug", {}],
	"starrug": [HERE + "textures/starrug", {}],
	"tapestry": [HERE + "textures/tapestry", {}],
	"plate": [HERE + "textures/plate", {}],
	"starrug_red": [HERE + "textures/starrug", {tint = Color(1.55, 0.58, 0.42)}],
	"tapestry_night": [HERE + "textures/tapestry", {tint = Color(0.50, 0.62, 1.05)}],
	"plate_red": [HERE + "textures/plate", {tint = Color(1.25, 0.60, 0.48)}],
	"glaze_blue": [HERE + "textures/glaze", {tint = Color(0.52, 0.78, 1.30)}],
	"silver": [HERE + "textures/brass", {metal = 0.8, saturation = 0.0, tint = Color(1.25, 1.27, 1.32)}],
	"wool_blanket_red": [INN + "wool", {saturation = 0.0, tint = Color(1.15, 0.36, 0.26)}],
	"glaze": [HERE + "textures/glaze", {}],
	"wax": [HERE + "textures/glaze", {roughness_scale = 1.6}],
	"wax_red": [HERE + "textures/glaze", {roughness_scale = 1.6, tint = Color(1.05, 0.22, 0.14)}],
	"leafy": [HERE + "textures/glaze", {tint = Color(1.2, 1.2, 1.2), roughness_scale = 2.6}],
	"brass": [HERE + "textures/brass", {metal = 0.75, tint = Color(1.15, 0.95, 0.70)}],
	"wool_blanket_blue": [INN + "wool", {saturation = 0.0, tint = Color(0.42, 0.68, 1.15)}],
	"wool_blanket_green": [INN + "wool", {saturation = 0.0, tint = Color(0.66, 0.86, 0.42)}],
	"carved_wooden_plate": [BAKERY + "carved_wooden_plate", {}],
	"WoodenTable_01": [INN + "WoodenTable_01", {tint = Color(0.92, 0.80, 0.70), saturation = 0.62}],
	"wooden_stool_02": [INN + "wooden_stool_02", {tint = Color(0.88, 0.78, 0.70), saturation = 0.6}],
	"wooden_bowl_02": [BAKERY + "wooden_bowl_02", {tint = Color(0.95, 0.85, 0.78), saturation = 0.6}],
	"wooden_bucket_02": [INN + "wooden_bucket_02", {}],
	"treasure_chest": [INN + "treasure_chest", {}],
	"ceramic_pot": [BAKERY + "ceramic_pot", {}],
}
## 물건마다 심지의 자리
const FLAMES := {
	"candle": [Vector3(-0.106, 0.360, 0.0), Vector3(0.0, 0.376, 0.0), Vector3(0.106, 0.358, 0.0)],
	"waxes": [Vector3(-0.038, 0.173, -0.022), Vector3(0.040, 0.121, -0.030), Vector3(0.006, 0.085, 0.044)],
	"lantern": [Vector3(0.0, 0.142, 0.0)],
}

static var _meshes: Array[Node] = []
static var _materials := {}
static var _volume: ImageTexture3D
static var _reach := []          # 빛을 잰 곳의 두 모서리

var kind := ""
var resting: Decor               ## 이 물건을 받치고 있는 상. 없으면 null
var wall := -1                   ## 걸린 벽의 번호

var _body: StaticBody3D
var _shadow: MeshInstance3D


func _init(what: String, where := "room") -> void:
	kind = what
	add_child(Decor.model(kind, where))
	var size: Vector3 = KINDS[kind].size
	if KINDS[kind].on in ["floor", "top", "wall"]:
		_shadow = MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(size.x, size.z) * 1.18 + Vector2(0.06, 0.06)
		_shadow.mesh = plane
		var material := ShaderMaterial.new()
		material.shader = load("res://kitchen/shaders/blob.gdshader")
		material.set_shader_parameter("dark", 0.55)
		_shadow.material_override = material
		_shadow.position.y = 0.004
		if KINDS[kind].on == "wall":
			material.set_shader_parameter("dark", 0.4)
			plane.orientation = PlaneMesh.FACE_Z
			plane.size = Vector2(size.x, size.y) * 1.06 + Vector2(0.05, 0.05)
			_shadow.position = Vector3(0, -0.022, 0.003)
		add_child(_shadow)
	if KINDS[kind].on == "floor":
		_body = StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(size.x, maxf(size.y, 0.6), size.z)      # 낮은 것도 밟고 올라서지 않게
		shape.shape = box
		shape.position.y = box.size.y * 0.5
		_body.add_child(shape)
		add_child(_body)


static func name_of(what: String) -> String:
	return KINDS[what].name


## 받침에 맞춘 "을" 또는 "를"을 붙인 이름
static func with_object(what: String) -> String:
	var name := name_of(what)
	return name + ("를" if (name.unicode_at(name.length() - 1) - 0xAC00) % 28 == 0 else "을")


static func is_for_sale(what: String) -> bool:
	return KINDS[what].has("price")


## 물건의 모형. where가 room이면 여관의 내 방, cabin이면 내가 지은 집의 빛을, 빈 글이면 바깥의 진짜 빛을 받는다
static func model(what: String, where: String) -> Node3D:
	if _meshes.is_empty():
		for file: String in ["home", "candles"]:
			_meshes.append_array(load(HERE + "models/%s.glb" % file).instantiate().find_children("*", "MeshInstance3D", true, false))
	var root := Node3D.new()
	root.name = "Model"
	var shape: String = KINDS.get(what, {}).get("like", what)
	var paint: Dictionary = KINDS.get(what, {}).get("paint", {})
	for mesh: MeshInstance3D in _meshes:
		var parts := String(mesh.name).split("__")
		if parts[0] != shape:
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = mesh.mesh
		copy.material_override = material(paint[parts[1]] if paint.has(parts[1]) else "wool_" + what if parts[1] == "wool" else parts[1], where)
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(copy)
	if FLAMES.has(shape) and where:
		var flames := Flames.new()
		flames.shape = shape
		root.add_child(flames)
	return root


static func material(key: String, where: String) -> ShaderMaterial:
	if where == "cabin":
		return HouseModel.material("goods/" + key, SURFACES[key][0], SURFACES[key][1], true)
	var indoors := where == "room"
	var id := key + ("/in" if indoors else "/out")
	if _materials.has(id):
		return _materials[id]
	var made := ShaderMaterial.new()
	made.shader = load("res://inn/shaders/loose.gdshader" if indoors else "res://kitchen/shaders/prop.gdshader")
	made.set_shader_parameter("albedo_tex", load(SURFACES[key][0] + ".webp"))
	made.set_shader_parameter("detail_tex", load(SURFACES[key][0] + "_n.webp"))
	if indoors:
		_measure()
		made.set_shader_parameter("volume", _volume)
		made.set_shader_parameter("volume_low", _reach[0])
		made.set_shader_parameter("volume_high", _reach[1])
		made.set_shader_parameter("which", 2)
		made.set_shader_parameter("lamp_by_day", 0.08)
		made.set_shader_parameter("to_room", Place.INN.basis.inverse())
		made.set_shader_parameter("base", Place.INN.origin)
	apply(made, SURFACES[key][1])
	_materials[id] = made
	return made


static func apply(made: ShaderMaterial, values: Dictionary) -> void:
	for name: String in values:
		var value: Variant = values[name]
		made.set_shader_parameter(name, Vector3(value.r, value.g, value.b) if value is Color else value)


## 방 안 곳곳의 빛을 잰 표(art/home/probe_light.py)를 입체 그림으로 만든다
static func _measure() -> void:
	if _volume != null:
		return
	var kept: Dictionary = (load(HERE + "light.json") as JSON).data
	var size := Vector3i(int(kept.size[0]), int(kept.size[1]), int(kept.size[2]) * 6)
	var layers: Array[Image] = []
	var at := 0
	for z in size.z:
		var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGF)
		for y in size.y:
			for x in size.x:
				image.set_pixel(x, y, Color(kept.light[at] / 1000.0, kept.light[at + 1] / 1000.0, 0.0))
				at += 2
		image.convert(Image.FORMAT_RGH)
		layers.append(image)
	_volume = ImageTexture3D.new()
	_volume.create(Image.FORMAT_RGH, size.x, size.y, size.z, false, layers)
	_reach = [Vector3(kept.low[0], kept.low[1], kept.low[2]), Vector3(kept.high[0], kept.high[1], kept.high[2])]


## 바라보고 있으면 1, 놓을 수 없는 자리면 -1
func mark(amount: float) -> void:
	for mesh in find_child("Model", false, false).find_children("*", "MeshInstance3D", true, false):
		mesh.set_instance_shader_parameter("mark", amount)


## 들려 있는 동안에는 부딪히지 않고 그늘이 옅다
func lift(on: bool) -> void:
	if _body != null:
		_body.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
		for shape: CollisionShape3D in _body.get_children():
			shape.disabled = on
	if _shadow != null:
		_shadow.transparency = 0.45 if on else 0.0


## 놓은 자리에서 차지하는 네모의 반폭
func half() -> Vector2:
	return Vector2(KINDS[kind].size.x, KINDS[kind].size.z) * 0.5


## 초의 불꽃. 해가 지면 켜진다
class Flames extends BakeryFire:
	var shape := "candle"

	func _ready() -> void:
		for at: Vector3 in FLAMES[shape]:
			_flame(at, 0.024, 0.052, CANDLE)
		Day.changed.connect(_follow_time)
		_follow_time()

	func _follow_time() -> void:
		visible = Day.light < 0.3
