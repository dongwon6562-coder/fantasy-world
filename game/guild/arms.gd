class_name Arms
extends RefCounted
## 칼과 방패, 고블린의 몽둥이와 식칼. 모형은 art/guild/arms.py가 만든다.
## 손에 쥐는 자리가 원점이고 앞(+z)으로 뻗는다.

const MODEL := "res://guild/models/arms.glb"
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
}
const CLUB_WOOD := Color(0.50, 0.40, 0.31)

static var _materials := {}


## 물건 하나를 만든다. name은 club, cleaver, log, sword, shield, 허수아비의 post와 dummy
static func make(name: String) -> Node3D:
	var all: Node = load(MODEL).instantiate()
	var thing: Node3D = all.get_node(name)
	thing.owner = null
	all.remove_child(thing)
	for part: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		part.owner = null
		part.material_override = _material(name, String(part.name).split("__")[1])
	all.free()
	return thing


static func _material(name: String, stuff: String) -> ShaderMaterial:
	var key := name + "/" + stuff
	if not _materials.has(key):
		var look: Array = LOOKS[stuff]
		var material := ShaderMaterial.new()
		material.shader = load(SHADER)
		material.set_shader_parameter("kind", look[0])
		material.set_shader_parameter("color_tex", load(look[1] + ".webp"))
		material.set_shader_parameter("normal_tex", load(look[1] + "_n.webp"))
		var tint: Color = CLUB_WOOD if key in ["club/wood", "log/wood"] else look[2]
		material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		material.set_shader_parameter("tiling", look[3])
		material.set_shader_parameter("depth", look[4])
		_materials[key] = material
	return _materials[key]
