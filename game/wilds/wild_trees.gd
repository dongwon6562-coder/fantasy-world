class_name WildTrees
extends Node3D
## 벌판의 떡갈나무, 깊은 숲의 큰 나무와 전나무, 바위. 가까운 칸은 한 그루씩 자세한 모형으로, 먼 칸은 그림 두 장으로 그린다.

const CELL := 52.0
const OWN := ["elder_a", "elder_b", "oak_a", "oak_b"]
## 거리마다: [조각들], [끝나는 거리]. 마지막 단계는 먼 칸이 통째로 맡는다
const KINDS := {
	"elder_a": [[["elder_a_wood__0", "elder_a_leaf__0"], ["elder_a_wood__1", "elder_a_leaf__1"], ["elder_a_far__2"]], [26.0, 74.0]],
	"elder_b": [[["elder_b_wood__0", "elder_b_leaf__0"], ["elder_b_wood__1", "elder_b_leaf__1"], ["elder_b_far__2"]], [26.0, 74.0]],
	"oak_a": [[["oak_a_wood__0", "oak_a_leaf__0"], ["oak_a_wood__1", "oak_a_leaf__1"], ["oak_a_far__2"]], [24.0, 82.0]],
	"oak_b": [[["oak_b_wood__0", "oak_b_leaf__0"], ["oak_b_wood__1", "oak_b_leaf__1"], ["oak_b_far__2"]], [24.0, 82.0]],
	"fir_a": [[["trunk_a__0", "needle_a__0"], ["trunk_a__1", "needle_a__1"], ["far_a__2"]], [15.0, 46.0]],
	"fir_b": [[["trunk_b__0", "needle_b__0"], ["trunk_b__1", "needle_b__1"], ["far_b__2"]], [15.0, 46.0]],
	"block": [[["block__0"], ["block__1"], ["block__2"]], [11.0, 34.0]],
	"boulder": [[["boulder__0"], ["boulder__1"], []], [14.0, 70.0]],
	"log": [[["log__0"], []], [60.0]], "stump": [[["stump__0"], []], [50.0]], "sapling": [[["sapling__0"], []], [55.0]], "fern": [[["fern__0"], []], [30.0]],
}
const POSTS := {"elder_a": 0.92, "elder_b": 0.80, "oak_a": 0.60, "oak_b": 0.52, "fir_a": 0.30, "fir_b": 0.30}

const MOST := 700               ## 한꺼번에 그리는 그루 수의 끝

var _meshes := {}
var _looks := {}
var _cells := {}                 # 칸: {kind: [[자리, 값], ...], "far": [먼 그림들], "near": 가까운가}
var _near := {}                  # kind: [[단계마다의 MultiMeshInstance3D]]
var _eye := Vector3.INF
var _way := Vector3.ZERO
var _reach := 1.0
var _body := StaticBody3D.new()


func _ready() -> void:
	add_to_group("quality")
	for file: String in ["res://wilds/models/trees.glb", "res://wilds/models/far_trees.glb", "res://forest/models/plants.glb", "res://mountain/models/plants.glb"]:
		var models: Node = load(file).instantiate()
		for node: MeshInstance3D in models.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = node.mesh
		models.free()
	add_child(_body)
	for kind: String in KINDS:
		_plant(kind)
	set_quality(Quality.LEVELS[Quality.level])


func set_quality(now: Dictionary) -> void:
	_reach = lerpf(0.7, 1.0, clampf(now.grass, 0.0, 1.0))
	_eye = Vector3.INF


func _look(piece: String) -> ShaderMaterial:
	var key := piece.get_slice("__", 0)
	if _looks.has(key):
		return _looks[key]
	var look := ShaderMaterial.new()
	var folder := Wilds.FOLDER + "textures/"
	if key.ends_with("_wood"):
		look.shader = load("res://forest/shaders/solid.gdshader")
		look.set_shader_parameter("albedo_tex", load(folder + "oak.webp"))
		look.set_shader_parameter("detail_tex", load(folder + "oak_n.webp"))
		look.set_shader_parameter("moss", 0.62 if key.begins_with("elder") else 0.30)
		look.set_shader_parameter("tall", 16.0 if key.begins_with("elder") else 6.0)
	elif key.ends_with("_leaf") or key.get_slice("_", 0) in ["elder", "oak"]:
		look.shader = load(Wilds.FOLDER + "shaders/leaf.gdshader")
		look.set_shader_parameter("albedo_tex", load(folder + ("canopy.webp" if key.ends_with("_leaf") else "far.webp")))
		look.set_shader_parameter("twig_tex", load("res://weather/textures/twigs.webp"))
		look.set_shader_parameter("far", 0.0 if key.ends_with("_leaf") else 1.0)
	elif key == "block":
		look.shader = load(Wilds.FOLDER + "shaders/rock.gdshader")
		look.set_shader_parameter("tint", Vector3(1.75, 1.66, 1.52))
		look.set_shader_parameter("albedo_tex", load("res://mountain/textures/block.webp"))
		look.set_shader_parameter("detail_tex", load("res://mountain/textures/block_n.webp"))
	else:
		look = (get_node("../../Forest") as Forest)._look(piece)
	_looks[key] = look
	return look


func _many(piece: String, count: int) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _meshes[piece]
	many.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _look(piece)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _plant(kind: String) -> void:
	var numbers: Array = Wilds.here.plan.plants[kind]
	var hull: Shape3D = null
	if kind in ["block", "boulder", "log", "stump"]:
		hull = _meshes[KINDS[kind][0][mini(1, KINDS[kind][0].size() - 1)][0] if kind != "log" and kind != "stump" else kind + "__0"].create_convex_shape(true, true)
	for i in range(0, numbers.size(), 6):
		var size: float = numbers[i + 4]
		var turned := Basis(Vector3.UP, numbers[i + 3]).scaled(Vector3.ONE * size)
		var at := Vector3(numbers[i], numbers[i + 1], numbers[i + 2])
		var row := [Transform3D(turned, at), Color(numbers[i + 5], fmod(i * 0.1031 + float(numbers[i + 3]), 1.0), 0, 0)]
		var key := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
		var cell: Dictionary = _cells.get_or_add(key, {"far": [], "near": false})
		cell.get_or_add(kind, []).append(row)
		if POSTS.has(kind):
			var post := CylinderShape3D.new()
			post.radius = POSTS[kind] * size
			post.height = 5.0
			_block(post, Transform3D(Basis(), at + Vector3(0, 2.0, 0)))
		elif hull and size > 0.45:
			var scaled := ConvexPolygonShape3D.new()
			var points: PackedVector3Array = hull.points
			for k in points.size():
				points[k] = turned * points[k]
			scaled.points = points
			_block(scaled, Transform3D(Basis(), at))
	var layers: Array = KINDS[kind][0]
	var last: Array = layers[-1]
	if last:
		for key: Vector2i in _cells:
			var rows: Array = _cells[key].get(kind, [])
			if rows.is_empty():
				continue
			var node := _many(last[0], rows.size())
			for i in rows.size():
				node.multimesh.set_instance_transform(i, rows[i][0])
				node.multimesh.set_instance_custom_data(i, rows[i][1])
			_cells[key].far.append(node)
	var near := []
	for level in layers.size():
		var nodes := []
		for piece: String in layers[level]:
			var node := _many(piece, MOST)
			node.multimesh.visible_instance_count = 0
			node.custom_aabb = AABB(Vector3(Wilds.AREA.position.x - 20.0, -20, Wilds.AREA.position.y - 20.0), Vector3(Wilds.AREA.size.x + 40.0, 110, Wilds.AREA.size.y + 40.0))
			if level < 2 and (piece.contains("wood") or piece.contains("trunk") or piece.contains("leaf") or kind in ["block", "boulder"]):
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			nodes.append(node)
		near.append(nodes)
	_near[kind] = near


func _block(shape: Shape3D, at: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	_body.add_child(node)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree():
		return
	var eye := camera.global_position
	var way := -camera.global_basis.z
	way = Vector3(way.x, 0, way.z).normalized()
	if eye.distance_to(_eye) < 0.8 and way.dot(_way) > 0.985:
		return
	_eye = eye
	_way = way
	var close := []
	for key: Vector2i in _cells:
		var middle := Vector2((key.x + 0.5) * CELL, (key.y + 0.5) * CELL)
		var cell: Dictionary = _cells[key]
		var near := Vector2(eye.x, eye.z).distance_to(middle) < 82.0 * _reach + CELL * 0.72
		if near != cell.near:
			cell.near = near
			for node: MultiMeshInstance3D in cell.far:
				node.visible = not near
		if near:
			close.append(cell)
	for kind: String in KINDS:
		_sort(kind, close)


## 가까운 칸의 나무마다 이번에 그릴 단계를 정해 담는다
func _sort(kind: String, close: Array) -> void:
	var layers: Array = _near[kind]
	var upto: Array = KINDS[kind][1]
	var counts := PackedInt32Array()
	counts.resize(layers.size())
	for cell: Dictionary in close:
		for row: Array in cell.get(kind, []):
			var to: Vector3 = row[0].origin - _eye
			to.y = 0.0
			var away := to.length()
			if away > 14.0 and to.dot(_way) < away * (0.42 if away > 30.0 else 0.1):
				continue
			var level := 0
			while level < upto.size() and away > upto[level] * _reach:
				level += 1
			var at := counts[level]
			if layers[level].is_empty() or at >= MOST:
				continue
			for node: MultiMeshInstance3D in layers[level]:
				node.multimesh.set_instance_transform(at, row[0])
				node.multimesh.set_instance_custom_data(at, row[1])
			counts[level] = at + 1
	for i in layers.size():
		for node: MultiMeshInstance3D in layers[i]:
			node.multimesh.visible_instance_count = counts[i]
			node.visible = counts[i] > 0
