class_name HouseModel
extends Node3D
## 통나무집의 모형: 주춧돌, 마루, 기둥, 칸마다 고른 벽, 지붕, 문짝, 침대. 조각은 art/house/house.py가 만든다.
## 원점은 마루 한가운데의 윗면이고 앞은 +z다.

const MODELS := "res://house/models/house.glb"
const ALLEY := "res://alley/textures/"
const LONG := 3.2
const WIDE := 2.4
const BASE := 0.38                            ## 땅에서 마루까지
const SLOT := 1.6
const SLOTS := 14
const HOLE := {"window": 0.72, "door": 1.55}  ## 하늘빛이 드는 넓이
## 재질 이름: [그림, 셰이더 값]
const SURFACES := {
	"log": [ALLEY + "timber", {tint = Color(2.95, 2.26, 1.54), saturation = 0.75, normal_depth = 0.7}],
	"timber": [ALLEY + "timber", {tint = Color(1.9, 1.42, 0.98), saturation = 0.8}],
	"plank": [ALLEY + "plank", {tint = Color(1.45, 1.18, 0.86)}],
	"shingle": [ALLEY + "plank", {tint = Color(0.62, 0.56, 0.50), saturation = 0.45, moss = 0.45}],
	"rock": [ALLEY + "rock", {tint = Color(0.86, 0.80, 0.72), saturation = 0.7, moss = 0.25}],
	"clay": [ALLEY + "plaster", {tint = Color(0.52, 0.44, 0.34)}],
	"iron": [ALLEY + "rock", {tint = Color(0.16, 0.15, 0.145), metal = 0.5, roughness_scale = 0.75, saturation = 0.15, normal_depth = 0.6}],
	"linen": ["res://inn/textures/linen", {tint = Color(1.0, 0.96, 0.88)}],
	"wool": ["res://inn/textures/wool", {}],
	"bark": ["res://bakery/textures/bark", {tint = Color(0.80, 0.70, 0.60), saturation = 0.55}],
	"axe": ["res://bakery/textures/wooden_axe_03", {}],
	"logend": ["res://house/textures/logend", {}],
}

static var _parts := {}                       # 조각: {재질: 모형}
static var _materials := {}
static var _told := {}                        # 모든 재질에 알린 값

var door: Door
var _walls: Array[Node3D] = []                # 칸마다 세운 벽
var _kinds: Array[String] = []
var _nodes := {}                              # base, floor, frame, roof
var _solid := StaticBody3D.new()
var _shapes := {}
var _roofed := false
var _ajar := -1.0


static func parts(piece: String) -> Dictionary:
	if _parts.is_empty():
		var made: Node = load(MODELS).instantiate()
		for node: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
			var name := String(node.name).split("__")
			if not _parts.has(name[0]):
				_parts[name[0]] = {}
			_parts[name[0]][name[1]] = node.mesh
		made.free()
	return _parts[piece]


## 그림과 값으로 만든 재질. 집의 창과 문이 바뀌면 모두 함께 빛이 바뀐다
static func material(id: String, picture: String, values: Dictionary, loose := false) -> ShaderMaterial:
	if not _materials.has(id):
		var made := ShaderMaterial.new()
		made.shader = load("res://house/shaders/house.gdshader")
		made.set_shader_parameter("albedo_tex", load(picture + ".webp"))
		made.set_shader_parameter("detail_tex", load(picture + "_n.webp"))
		made.set_shader_parameter("loose", loose)
		Decor.apply(made, values)
		for name: String in _told:
			made.set_shader_parameter(name, _told[name])
		_materials[id] = made
	return _materials[id]


static func piece(name: String) -> Node3D:
	var root := Node3D.new()
	var meshes := parts(name)
	for surface: String in meshes:
		var node := MeshInstance3D.new()
		node.mesh = meshes[surface]
		if surface == "shade":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		else:
			node.material_override = material(surface, SURFACES[surface][0], SURFACES[surface][1])
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if name in ["base", "cut", "heap", "block", "stake", "frame"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = 130.0
		root.add_child(node)
	return root


static func show_built(node: Node3D, amount: float) -> void:
	for mesh: GeometryInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			mesh.visible = amount >= 0.9
		else:
			mesh.set_instance_shader_parameter("built", amount)


func _init() -> void:
	for i in SLOTS:
		_walls.append(null)
		_kinds.append("")
	add_child(_solid)


func _ready() -> void:
	_tell_light()


## 칸의 자리: 가운데가 원점이고 바깥이 +z. 0~3 앞, 4~7 뒤, 8~10 왼쪽, 11~13 오른쪽
static func slot(index: int) -> Transform3D:
	if index < 4:
		return Transform3D(Basis.IDENTITY, Vector3(-2.4 + index * SLOT, 0, WIDE))
	if index < 8:
		return Transform3D(Basis(Vector3.UP, PI), Vector3(2.4 - (index - 4) * SLOT, 0, -WIDE))
	if index < 11:
		return Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-LONG, 0, -SLOT + (index - 8) * SLOT))
	return Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(LONG, 0, SLOT - (index - 11) * SLOT))


## base, floor, frame, roof를 amount만큼 지은 모습으로
func build(what: String, amount: float) -> void:
	if amount <= 0.0:
		if _nodes.has(what):
			_nodes[what].queue_free()
			_nodes.erase(what)
			_block(what, [])
		return
	if not _nodes.has(what):
		_nodes[what] = piece(what)
		add_child(_nodes[what])
	show_built(_nodes[what], amount)
	match what:
		"base", "floor":
			if amount >= 1.0:
				_block(what, [[Vector3(LONG * 2 + 0.3, BASE + 0.4, WIDE * 2 + 0.3), Transform3D(Basis.IDENTITY, Vector3(0, -(BASE + 0.4) * 0.5 - (0.045 if what == "base" else 0.0), 0))]])
		"frame":
			if amount >= 1.0:
				var posts := []
				for i in SLOTS:
					posts.append([Vector3(0.22, 2.2, 0.22), slot(i) * Transform3D(Basis.IDENTITY, Vector3(-SLOT * 0.5, 1.1, 0))])
				_block(what, posts)
		"roof":
			_roofed = amount >= 1.0
			_tell_light()


func wall(index: int) -> String:
	return _kinds[index]


func set_wall(index: int, kind: String, amount := 1.0) -> void:
	if _kinds[index] != kind:
		if _walls[index] != null:
			_walls[index].queue_free()
			_walls[index] = null
		if door != null and _kinds[index] == "door":
			door.queue_free()
			door = null
		_kinds[index] = kind
		if kind:
			var made := piece(kind)
			made.transform = slot(index)
			_walls[index] = made
			add_child(made)
		var solid := []
		match kind:
			"wall":
				solid = [[Vector3(SLOT, 2.3, 0.24), slot(index) * Transform3D(Basis.IDENTITY, Vector3(0, 1.15, 0))]]
			"window":
				solid = [[Vector3(SLOT, 1.0, 0.24), slot(index) * Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0))], [Vector3(SLOT, 1.4, 0.06), slot(index) * Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0))]]
			"door":
				for side: float in [-1.0, 1.0]:
					solid.append([Vector3(0.32, 2.3, 0.24), slot(index) * Transform3D(Basis.IDENTITY, Vector3(side * 0.64, 1.15, 0))])
				solid.append([Vector3(1.5, 0.06, 1.3), slot(index) * Transform3D(Basis(Vector3.RIGHT, 0.33), Vector3(0, -0.215, 0.62))])      # 디딤돌은 비탈로 셈한다
		_block("wall%d" % index, solid)
	if _walls[index] != null:
		show_built(_walls[index], amount)
	if kind == "door" and amount >= 1.0 and door == null:
		_hang_door(index)
	_tell_light()


## 문짝은 안쪽으로 열린다
func _hang_door(index: int) -> void:
	var at := slot(index)
	door = Door.new(at * Vector3(-0.43, 0, 0), at.basis * Vector3(0.86, 0, 0), deg_to_rad(105))
	add_child(door)
	var leaf := piece("leaf")
	leaf.basis = at.basis
	door.add_child(leaf)
	door.moved.connect(_tell_light)


func _block(what: String, boxes: Array) -> void:
	for shape: CollisionShape3D in _shapes.get(what, []):
		shape.queue_free()
	_shapes[what] = []
	for box: Array in boxes:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box[0]
		shape.transform = box[1]
		_solid.add_child(shape)
		_shapes[what].append(shape)


func is_covered() -> bool:
	return _roofed and not _kinds.has("")


## 뚫린 곳마다 드는 빛과 촛불을 재질에 알린다
func _tell_light() -> void:
	if not is_inside_tree():
		return
	var at := PackedVector4Array()
	var out := PackedVector3Array()
	for i in SLOTS:
		if not HOLE.has(_kinds[i]) or at.size() >= 7:
			continue
		var place := slot(i)
		var wide: float = HOLE[_kinds[i]]
		var high := 1.4
		if _kinds[i] == "door":
			wide *= door.openness if door != null else 1.0
			high = 1.0
		var middle := place * Vector3(0, high, 0.05)
		at.append(Vector4(middle.x, middle.y, middle.z, wide))
		out.append(place.basis.z)
	while at.size() < 7:
		at.append(Vector4.ZERO)
		out.append(Vector3.ZERO)
	_tell({to_house = Projection(global_transform.affine_inverse()), openings = at, facing = out, covered = 1.0 if is_covered() else 0.0})
	var here := global_position
	RenderingServer.global_shader_parameter_set("my_roof", Vector4(here.x, here.z, global_rotation.y, here.y + 2.4 if _roofed else -100.0))


static func set_candle(power: float) -> void:
	_tell({candle = power})


static func _tell(values: Dictionary) -> void:
	_told.merge(values, true)
	for one: ShaderMaterial in _materials.values():
		for name: String in values:
			one.set_shader_parameter(name, values[name])


## 침대의 담요를 다른 빛깔로. 빈 사전이면 붉은 담요
static func dye_blanket(values: Dictionary) -> void:
	Decor.apply(material("wool", SURFACES.wool[0], SURFACES.wool[1]), values if values else {saturation = 1.0, tint = Color(1, 1, 1)})
