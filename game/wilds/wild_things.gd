class_name WildThings
extends Node3D
## 벌판과 깊은 숲에 남은 것: 무너진 망루, 선돌, 돌다리, 불탄 농가, 옛 싸움터, 바위굴. 모형은 art/wilds/things.py가 만든다.

const MODEL := "res://wilds/models/things.glb"
const TOWER := Vector2(520, 62)
const TOWER_WAY := -2.58         ## 망루의 문이 바라보는 쪽
const STONES := Vector2(276, 168)
const BRIDGE := Vector3(407, 5.6, 11)
const FARM := Vector2(222, 112)
const FARM_WAY := 0.25
const BATTLE := Vector2(330, 112)
const CAVE := Vector2(486, -162)
const CAVE_WAY := -1.35
const PASS := Vector2(165, 28)
const GLADE := Vector2(296, -128)
const LOOKS := {
	"wall": ["res://alley/textures/stone", {tint = Color(0.86, 0.83, 0.78), saturation = 0.55, moss = 0.35}],
	"rock": ["res://alley/textures/rock", {tint = Color(0.70, 0.66, 0.60), saturation = 0.6, moss = 0.35}],
	"slab": ["res://alley/textures/rock", {tint = Color(0.60, 0.57, 0.52), saturation = 0.5, moss = 0.10}],
	"menhir": ["res://ruin/textures/stone", {tint = Color(0.80, 0.78, 0.74), saturation = 0.6, moss = 0.55}],
	"cobble": ["res://alley/textures/cobble", {tint = Color(0.80, 0.76, 0.70), saturation = 0.5, moss = 0.4}],
	"ground": ["res://alley/textures/mud", {tint = Color(0.62, 0.55, 0.46), saturation = 0.6}],
	"ash": ["res://alley/textures/mud", {tint = Color(0.40, 0.38, 0.36), saturation = 0.15}],
	"dark": ["res://alley/textures/mud", {tint = Color(0.05, 0.05, 0.05), saturation = 0.1}],
	"rust": ["res://alley/textures/rock", {tint = Color(0.36, 0.22, 0.14), saturation = 0.9, moss = 0.0}],
}
const FAR := {"tower": 900.0, "arch": 420.0, "farm": 420.0, "cave": 200.0, "menhir_a": 420.0, "menhir_b": 420.0, "menhir_c": 420.0, "altar": 160.0, "flag": 160.0, "well": 120.0, "cart": 110.0, "fence": 110.0}

var _pieces := {}
var _solid := {}
var _body := StaticBody3D.new()


func _ready() -> void:
	add_child(_body)
	for file: String in [MODEL, MountainThings.MODEL]:
		var all: Node = load(file).instantiate()
		for node: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
			var name := String(node.name).split("__")
			if name[1] == "solid":
				var shape: ConcavePolygonShape3D = node.mesh.create_trimesh_shape()
				shape.backface_collision = true
				_solid[name[0]] = shape
			else:
				_pieces.get_or_add(name[0], {})[name[1]] = node.mesh
		all.free()
	put("tower", TOWER, TOWER_WAY)
	_lay("arch", Transform3D(Basis(Vector3.UP, 0.02), BRIDGE))
	put("farm", FARM, FARM_WAY)
	put("well", FARM + Vector2(-6.5, -7.5), 0.6)
	put("cart", FARM + Vector2(7.6, -6.2), 1.1)
	for one: Array in [[-10, -8, 0.3], [-10.6, -4.2, 1.5], [-10.4, 0.2, 1.62], [9.8, 1.5, 1.4], [6.5, 9.0, 0.1], [2.6, 9.4, -0.1], [-6.3, 9.2, 0.15]]:
		put("fence", FARM + Vector2(one[0], one[1]), one[2])
	_lay_stones()
	_lay_battle()
	put("cave", CAVE, CAVE_WAY, 1.0, -0.2)
	for one: Array in [[4.0, 3.5, 0.4], [6.2, -1.0, 2.2], [3.0, 6.0, 4.0]]:
		put("bones", CAVE + Vector2(one[0], one[1]).rotated(1.0), one[2], 1.4)
	put("cairn", PASS, 0.4, 1.25)
	put("sign", Vector2(226.5, 33.5), 0.0)
	put("sign", Vector2(338, 25.2), -0.4)


## 땅 위에 조각 하나
func put(piece: String, at: Vector2, way := 0.0, size := 1.0, up := 0.0) -> Node3D:
	return _lay(piece, Transform3D(Basis(Vector3.UP, way).scaled(Vector3.ONE * size), Wilds.on(at.x, at.y, up)))


func _lay(piece: String, at: Transform3D) -> Node3D:
	var root := Node3D.new()
	root.transform = at
	add_child(root)
	for stuff: String in _pieces[piece]:
		var node := MeshInstance3D.new()
		node.mesh = _pieces[piece][stuff]
		if stuff == "banner":
			var look := ShaderMaterial.new()
			look.shader = load("res://mountain/shaders/banner.gdshader")
			look.set_shader_parameter("weave", load(MountainThings.INN + "linen.webp"))
			node.material_override = look
		else:
			var from: Dictionary = LOOKS if LOOKS.has(stuff) else MountainThings.LOOKS
			node.material_override = HouseModel.material(("wild_" if LOOKS.has(stuff) else "mountain_") + stuff, from[stuff][0], from[stuff][1])
		node.visibility_range_end = FAR.get(piece, 60.0)
		if stuff in ["ground", "ash", "dark", "sack", "rust", "bone", "horn"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = minf(node.visibility_range_end, 90.0)
		root.add_child(node)
	if _solid.has(piece):
		var node := CollisionShape3D.new()
		node.shape = _solid[piece]
		node.transform = at
		_body.add_child(node)
	elif piece == "cairn":
		var node := CollisionShape3D.new()
		node.shape = BoxShape3D.new()
		node.shape.size = Vector3(0.95, 1.5, 0.95) * at.basis.get_scale().x
		node.transform = Transform3D(Basis(), at.origin + Vector3(0, 0.7, 0))
		_body.add_child(node)
	return root


## 언덕 위에 둘러선 돌 아홉. 셋은 쓰러졌다
func _lay_stones() -> void:
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		var kind: String = ["menhir_a", "menhir_b", "menhir_c"][i % 3]
		var at := STONES + Vector2(cos(a), sin(a)) * (8.6 + 0.5 * sin(i * 2.7))
		var way := PI / 2.0 - a + PI + 0.12 * sin(i * 5.1)
		var stand := Transform3D(Basis(Vector3.UP, way) * Basis(Vector3.FORWARD, 0.06 * sin(i * 3.3)) * Basis(Vector3.RIGHT, 0.07 * cos(i * 2.1)), Wilds.on(at.x, at.y))
		if i in [2, 6]:
			stand = Transform3D(Basis(Vector3.UP, way) * Basis(Vector3.RIGHT, 1.46), Wilds.on(at.x, at.y, 0.22))
		_lay(kind, stand)
	put("altar", STONES, 0.5)


## 이름 없는 싸움의 자리. 녹슨 칼과 창이 풀숲에 꽂혀 있다
func _lay_battle() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 19
	for i in 46:
		var away := 15.0 * sqrt(dice.randf())
		var a := dice.randf() * TAU
		var at := BATTLE + Vector2(cos(a), sin(a)) * away
		var kind: String = ["sword", "sword", "spear", "shield", "sword", "spear"][i % 6]
		var lean := Basis(Vector3(dice.randf_range(-1, 1), 0, dice.randf_range(-1, 1)).normalized(), dice.randf_range(0.05, 0.5) if kind != "shield" else dice.randf_range(0.0, 0.35))
		_lay(kind, Transform3D(lean * Basis(Vector3.UP, dice.randf() * TAU), Wilds.on(at.x, at.y, 0.02 if kind != "shield" else 0.06)))
	for one: Array in [[-3.0, 2.0, 0.4], [8.5, -5.0, 2.0], [2.0, 11.0, 5.2]]:
		_lay("flag", Transform3D(Basis(Vector3.UP, one[2]) * Basis(Vector3.RIGHT, 0.12), Wilds.on(BATTLE.x + one[0], BATTLE.y + one[1])))
