class_name Mountain
extends Node3D
## 마을 서쪽의 바람 부는 산. 모형과 그림, 길(way.json)은 art/mountain이 만든다. 땅은 거리마다 성긴 것으로 바꿔 그린다.

const FOLDER := "res://mountain/"
const UPTO := [30.0, 75.0, 170.0, 2000.0]        ## 단계마다 그리는 거리
const WEST := -47.0              ## 숲의 들판이 끝나고 산기슭으로 가는 길목
const FOOT := -56.0              ## 이보다 서쪽이면 산의 땅이다

static var here: Mountain

var way: Dictionary = load(FOLDER + "way.json").data
var ground: ShaderMaterial

var _body := StaticBody3D.new()
static var _path: Array[Vector3] = []


func _ready() -> void:
	here = self
	_path.clear()
	add_child(_body)
	for x in range(-46, -60, -2):          # 숲의 들판에서 산기슭까지
		_path.append(Vector3(x, -0.4, -54.0))
	for i in range(0, way.way.size(), 3):
		_path.append(Vector3(way.way[i], way.way[i + 1], way.way[i + 2]))
	_lay_ground()
	add_child(MountainPlants.new())
	add_child(MountainThings.new())
	add_child(IceCave.new())
	for part: Node3D in [MountainHut.new(), Gale.new(), MountainEdge.new(), Wyvern.new()]:
		add_child(part)
	_lay_horizon()


static func holds(at: Vector3) -> bool:
	return at.x < FOOT and at.z > -270.0 and at.z < 150.0 and not Ruin.holds(at) and not Deep.holds(at)


## 숲의 서쪽 끝을 넘어 산으로 들어섰는가
static func on_land(at: Vector3) -> bool:
	return at.x < WEST and at.z > -270.0 and at.z < 150.0 and not Ruin.holds(at) and not Deep.holds(at)


## 산의 어디쯤인지 읽는 이름
static func name_at(at: Vector3) -> String:
	if MountainThings.on_bridge(at):
		return "흔들다리"
	if at.y > 130.0:
		return "산꼭대기"
	if at.y > 108.0 and Vector2(at.x - MountainThings.NEST.x, at.z - MountainThings.NEST.z).length() < 17.0:
		return "비룡의 둥지"
	return "산기슭" if at.y < 14.0 else "바람 부는 산"


## 길에서 가장 가까운 자리. 다리처럼 위아래로 겹치는 곳도 높이는 보지 않는다
static func near_path(at: Vector3) -> Vector3:
	var best := INF
	var found := at
	for p in _path:
		var away := Vector2(at.x - p.x, at.z - p.z).length_squared()
		if away < best:
			best = away
			found = p
	return found


## 길에서 옆으로 떨어진 거리
static func off_path(at: Vector3) -> float:
	var close := near_path(at)
	return Vector2(at.x - close.x, at.z - close.z).length()


func _lay_ground() -> void:
	ground = ShaderMaterial.new()
	ground.shader = load(FOLDER + "shaders/ground.gdshader")
	for part: String in ["cliff", "scree", "gravel", "turf"]:
		ground.set_shader_parameter(part + "_tex", load(FOLDER + "textures/%s.webp" % part))
		ground.set_shader_parameter(part + "_detail", load(FOLDER + "textures/%s_n.webp" % part))
	for part: String in ["relief", "cover", "sunny"]:
		ground.set_shader_parameter(part + "_tex", load(FOLDER + "textures/%s.png" % part))
	var land: Node = load(FOLDER + "models/land.glb").instantiate()
	add_child(land)
	var cells := {}
	for node: MeshInstance3D in land.find_children("land__*", "MeshInstance3D", true, false):
		var name := String(node.name)
		var cell := name.substr(0, name.length() - 2)
		cells.get_or_add(cell, {})[int(name.right(1))] = node
	for cell: String in cells:
		var layers: Dictionary = cells[cell]
		var levels := layers.keys()
		levels.sort()
		for i in levels.size():
			var node: MeshInstance3D = layers[levels[i]]
			node.material_override = ground
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.lod_bias = 100.0
			node.visibility_range_begin = 0.0 if i == 0 else UPTO[levels[i] - 1] + 16.0
			node.visibility_range_end = UPTO[levels[i]] + 16.0
		if layers.has(1):                 # 걸어서 닿을 만한 데에만 부딪히는 면을 둔다
			var shape := CollisionShape3D.new()
			shape.shape = (layers[levels[0]] as MeshInstance3D).mesh.create_trimesh_shape()
			_body.add_child(shape)


## 들판 너머 지평선까지의 먼 땅
func _lay_horizon() -> void:
	var model: Node = load(FOLDER + "models/far.glb").instantiate()
	add_child(model)
	var look := ShaderMaterial.new()
	look.shader = load(FOLDER + "shaders/far.gdshader")
	look.set_shader_parameter("relief", load(FOLDER + "textures/far_relief.png"))
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		node.material_override = look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.lod_bias = 100.0
