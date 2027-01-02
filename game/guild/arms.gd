class_name Arms
extends RefCounted
## 칼과 방패, 고블린의 몽둥이와 식칼. 모형은 art/guild/arms.py가, 하겐이 벼려 주는 것과 재료는 gear.py가,
## 동료의 활과 도끼는 art/company/gear.py가 만든다.
## 손에 쥐는 자리가 원점이고 앞(+z)으로 뻗는다.

const MODELS: Array[String] = ["res://guild/models/arms.glb", "res://guild/models/gear.glb", "res://guild/models/weapons.glb", "res://company/models/gear.glb", "res://guild/models/relics.glb", "res://castle/models/regalia.glb", "res://envoys/models/gear.glb", "res://wind/models/gear.glb", "res://river/models/gear.glb", "res://lord/models/gear.glb"]
const SHADER := "res://guild/shaders/arms.gdshader"
const TEXTURES := "res://alley/textures/"
## 재질: [쇠가 아닌 정도, 그림, 물들이는 색, 그림의 촘촘함, 골의 깊이]
const LOOKS := {
	"iron": [0.0, "res://alley/textures/rock", Color(1, 1, 1), 1.6, 0.8],
	"wood": [1.0, "res://alley/textures/timber", Color(0.62, 0.46, 0.33), 1.0, 1.1],
	"leather": [1.0, "res://alley/textures/timber", Color(0.20, 0.105, 0.062), 1.4, 0.5],
	"sack": [1.0, "res://bakery/textures/sack", Color(0.60, 0.57, 0.52), 1.0, 1.5],
	"rope": [1.0, "res://bakery/textures/sack", Color(0.55, 0.44, 0.28), 2.2, 1.6],
	"straw": [1.0, "res://alley/textures/timber", Color(1.02, 0.78, 0.38), 1.0, 0.4],
	"red": [1.0, "res://people/textures/leather", Color(0.62, 0.17, 0.10), 2.0, 0.8],
	"back": [1.0, "res://people/textures/leather", Color(0.42, 0.26, 0.15), 1.6, 0.8],
	"hide": [1.0, "res://people/textures/leather", Color(0.36, 0.33, 0.25), 1.3, 2.4],
	"bone": [1.0, "res://people/textures/leather", Color(2.7, 2.3, 1.62), 0.7, 0.25],
	"tusk": [1.0, "res://people/textures/leather", Color(1.22, 0.93, 0.56), 0.9, 1.0],
	"horn": [1.0, "res://people/textures/leather", Color(0.40, 0.31, 0.22), 1.0, 0.6],
	"darkhorn": [1.0, "res://people/textures/leather", Color(0.115, 0.082, 0.062), 1.1, 0.9],
	"black": [1.0, "res://bakery/textures/sack", Color(0.030, 0.030, 0.034), 5.0, 0.6],
	"feather": [1.0, "res://bakery/textures/sack", Color(1.05, 1.0, 0.92), 3.0, 0.5],
	"drake": [1.0, "res://people/textures/leather", Color(0.29, 0.245, 0.20), 1.6, 1.9],
	"chitin": [1.0, "res://people/textures/leather", Color(0.155, 0.125, 0.115), 1.2, 1.1],
	"husk": [1.0, "res://alley/textures/rock", Color(0.082, 0.078, 0.084), 1.5, 1.2],
	"crust": [1.0, "res://alley/textures/rock", Color(0.155, 0.145, 0.118), 1.5, 2.2],
	"moss": [1.0, "res://bakery/textures/sack", Color(0.075, 0.100, 0.022), 2.6, 1.8],
	"scales": [1.0, "res://people/textures/leather", Color(0.085, 0.145, 0.125), 1.5, 2.2],
	"deepstone": [1.0, "res://alley/textures/rock", Color(0.055, 0.10, 0.115), 1.0, 0.25],
	"frost": [0.0, "res://alley/textures/rock", Color(1, 1, 1), 1.2, 0.7],
	"stone": [1.0, "res://alley/textures/rock", Color(0.27, 0.33, 0.37), 2.2, 1.8],
	"steel": [0.0, "res://alley/textures/rock", Color(1, 1, 1), 1.6, 0.35],
	"dark": [0.0, "res://alley/textures/rock", Color(1, 1, 1), 1.6, 1.6],
	"azure": [0.0, "res://alley/textures/rock", Color(1, 1, 1), 1.6, 0.35],
	"silver": [0.0, "res://alley/textures/rock", Color(1, 1, 1), 2.4, 0.3],
	"brass": [0.0, "res://alley/textures/rock", Color(1, 1, 1), 1.6, 0.4],
	"gold": [0.0, "res://alley/textures/rock", Color(1, 1, 1), 3.0, 0.22],
	"garnet": [1.0, "res://people/textures/leather", Color(0.55, 0.03, 0.035), 1.0, 0.05],
	"amber": [1.0, "res://people/textures/leather", Color(1.9, 0.62, 0.10), 0.8, 0.05],
	"pearl": [1.0, "res://people/textures/leather", Color(3.6, 3.2, 2.7), 1.0, 0.05],
	"velvet": [1.0, "res://bakery/textures/sack", Color(0.42, 0.045, 0.055), 5.0, 0.7],
}
## 쇠붙이의 빛깔. 적지 않은 것은 닳은 쇠
const METALS := {"steel": Color(0.45, 0.457, 0.475), "silver": Color(0.74, 0.72, 0.68), "dark": Color(0.17, 0.175, 0.19), "brass": Color(0.60, 0.40, 0.16), "azure": Color(0.125, 0.20, 0.325), "gold": Color(0.93, 0.64, 0.22), "frost": Color(0.34, 0.53, 0.62)}
const CLUB_WOOD := Color(0.50, 0.40, 0.31)

static var _materials := {}
static var _packs := {}           # 한 번 꺼낸 물건. 다시 만들 때 큰 모형 파일을 또 읽지 않는다


## 물건 하나를 만든다. name은 club, cleaver, log, sword, shield, 허수아비의 post와 dummy
static func make(name: String) -> Node3D:
	if not _packs.has(name):
		_packs[name] = _take_out(name)
	return _packs[name].instantiate()


static func _take_out(name: String) -> PackedScene:
	var all: Node
	for file in MODELS:
		all = load(file).instantiate()
		if all.has_node(name):
			break
		all.free()
	var thing: Node3D = all.get_node(name)
	thing.owner = null
	all.remove_child(thing)
	for part: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		part.owner = thing
		part.material_override = _material(name, String(part.name).split("__")[1])
	all.free()
	var pack := PackedScene.new()
	pack.pack(thing)
	thing.free()
	return pack


## 쥔 자리에서 뒤끝(x)과 앞끝(y)까지, m
static func span(name: String) -> Vector2:
	var thing := make(name)
	var ends := Vector2(9, -9)
	for part: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var box := part.transform * part.get_aabb()
		ends = Vector2(minf(ends.x, box.position.z), maxf(ends.y, box.end.z))
	thing.free()
	return ends


static func _material(name: String, stuff: String) -> ShaderMaterial:
	var key := name + "/" + stuff
	if not _materials.has(key):
		var material := ShaderMaterial.new()
		if stuff == "rune":            # 푸른 쇠의 골을 따라 흐르는 빛
			material.shader = load("res://guild/shaders/warden_glow.gdshader")
			material.set_shader_parameter("awake", 3.4)
			_materials[key] = material
			return material
		var look: Array = LOOKS[stuff]
		material.shader = load(SHADER)
		material.set_shader_parameter("kind", look[0])
		material.set_shader_parameter("color_tex", load(look[1] + ".webp"))
		material.set_shader_parameter("normal_tex", load(look[1] + ("_normal.webp" if String(look[1]).begins_with("res://people") else "_n.webp")))
		var tint: Color = CLUB_WOOD if key in ["club/wood", "log/wood"] else look[2]
		material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		material.set_shader_parameter("tiling", look[3])
		material.set_shader_parameter("depth", look[4])
		material.set_shader_parameter("polish", {"steel": 0.95, "azure": 0.95, "frost": 0.95, "brass": 0.7, "chitin": 0.5, "husk": 0.9, "scales": 0.6, "deepstone": 1.0, "gold": 0.9, "silver": 0.85, "darkhorn": 0.45, "garnet": 0.95, "pearl": 0.8, "amber": 1.0}.get(stuff, 0.0))
		material.set_shader_parameter("shade", 0.28 if name in ["tongs", "maul", "pull"] else 1.0)
		if METALS.has(stuff):
			material.set_shader_parameter("metal", Vector3(METALS[stuff].r, METALS[stuff].g, METALS[stuff].b))
		_materials[key] = material
	return _materials[key]
