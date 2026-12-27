class_name MountainPlants
extends Node3D
## 산의 바위와 풀. 자리(plan.json)와 모형은 art/mountain이 만든다. 전나무는 숲(forest.gd)이 함께 그린다.

const FOLDER := "res://mountain/"
const ROCKS := {                 ## 단계마다 끝나는 거리(크기 1일 때)
	"block": [9.0, 26.0, 130.0],
}
const GRASS := {"tuft": [34.0, Color(0.92, 0.84, 0.50)], "heather": [40.0, Color(0.62, 0.40, 0.42)]}
const CELL := 12.0

var plan: Dictionary = load(FOLDER + "plan.json").data

var _stands := []
var _patches := []
var _eye := Vector3.INF
var _way := Vector3.ZERO
var _reach := 1.0


func _ready() -> void:
	add_to_group("quality")
	var models: Node = load(FOLDER + "models/plants.glb").instantiate()
	var meshes := {}
	for node: MeshInstance3D in models.find_children("*", "MeshInstance3D", true, false):
		meshes[String(node.name)] = node.mesh
	models.free()
	for kind: String in ROCKS:
		_set_rocks(kind, meshes)
	var forest: Node = load("res://forest/models/plants.glb").instantiate()
	var blade: Mesh = (forest.find_child("tuft__0", true, false) as MeshInstance3D).mesh
	forest.free()
	for kind: String in GRASS:
		_set_grass(kind, blade)
	set_quality(Quality.LEVELS[Quality.level])


func set_quality(now: Dictionary) -> void:
	_reach = lerpf(0.65, 1.0, clampf(now.grass, 0.0, 1.0))
	for patch: Array in _patches:
		patch[0].visibility_range_end = patch[1] * now.grass
	_eye = Vector3.INF


## 숫자 일곱 개가 하나: 자리 x y z, 돌림, 기울기, 크기, 하늘이 트인 정도
func rows(kind: String) -> Array:
	var out := []
	var n: Array = plan[kind]
	for i in range(0, n.size(), 7):
		var turned := (Basis(Vector3.UP, n[i + 3]) * Basis(Vector3.RIGHT, n[i + 4])).scaled(Vector3.ONE * float(n[i + 5]))
		out.append([Transform3D(turned, Vector3(n[i], n[i + 1], n[i + 2])), Color(n[i + 6], fmod(i * 0.1031 + float(n[i]), 1.0), 0, 0), float(n[i + 5])])
	return out


func _set_rocks(kind: String, meshes: Dictionary) -> void:
	var look := ShaderMaterial.new()
	look.shader = load(FOLDER + "shaders/rock.gdshader")
	look.set_shader_parameter("albedo_tex", load(FOLDER + "textures/%s.webp" % kind))
	look.set_shader_parameter("detail_tex", load(FOLDER + "textures/%s_n.webp" % kind))
	look.set_shader_parameter("sunny_tex", load(FOLDER + "textures/sunny.png"))
	look.set_shader_parameter("tint", Vector3(1.12, 1.10, 1.05))
	var all := rows(kind)
	var layers := []
	for level in 3:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = meshes["%s__%d" % [kind, level]]
		many.instance_count = all.size()
		many.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = look
		node.custom_aabb = AABB(Vector3(-445, -15, -275), Vector3(395, 180, 430))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		layers.append(node)
	_stands.append({rows = all, layers = layers, upto = ROCKS[kind]})
	_block(kind, meshes["%s__2" % kind], all)


## 길 가까이의 바위에는 부딪힌다
func _block(kind: String, mesh: Mesh, all: Array) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var hull: PackedVector3Array = (mesh.create_convex_shape(true, true) as ConvexPolygonShape3D).points
	for row: Array in all:
		if Mountain.off_path(row[0].origin) > 22.0:
			continue
		var shape := ConvexPolygonShape3D.new()
		var points := hull.duplicate()
		for i in points.size():
			points[i] = row[0] * points[i]
		shape.points = points
		var node := CollisionShape3D.new()
		node.shape = shape
		body.add_child(node)


func _set_grass(kind: String, mesh: Mesh) -> void:
	var look := ShaderMaterial.new()
	look.shader = load(FOLDER + "shaders/blade.gdshader")
	look.set_shader_parameter("albedo_tex", load("res://alley/textures/grasscard.webp"))
	look.set_shader_parameter("sunny_tex", load(FOLDER + "textures/sunny.png"))
	var tint: Color = GRASS[kind][1]
	for value: Array in [["tint", Vector3(tint.r, tint.g, tint.b)], ["tall", 100.0], ["sway", 0.07], ["card_fade", 0.2], ["normal_depth", 0.0], ["alpha_boost", 1.6], ["ambient", 1.3], ["calm", 0.35 if kind == "tuft" else 0.0]]:
		look.set_shader_parameter(value[0], value[1])
	var cells := {}
	for row: Array in rows(kind):
		var at: Vector3 = row[0].origin
		cells.get_or_add(Vector2i(floori(at.x / CELL), floori(at.z / CELL)), []).append(row)
	for cell: Vector2i in cells:
		var here: Array = cells[cell]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = mesh
		many.instance_count = here.size()
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var middle := Vector3.ZERO
		for row: Array in here:
			middle += row[0].origin / here.size()
		node.position = middle
		for i in here.size():
			many.set_instance_transform(i, Transform3D(here[i][0].basis, here[i][0].origin - middle))
			many.set_instance_custom_data(i, here[i][1])
		add_child(node)
		_patches.append([node, GRASS[kind][0]])


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree():
		return
	var eye := camera.global_position
	var way := -camera.global_basis.z
	way = Vector3(way.x, 0, way.z).normalized()
	if eye.distance_to(_eye) < 1.0 and way.dot(_way) > 0.985:
		return
	_eye = eye
	_way = way
	for stand: Dictionary in _stands:
		_sort(stand)


func _sort(stand: Dictionary) -> void:
	var counts := [0, 0, 0]
	var upto: Array = stand.upto
	for row: Array in stand.rows:
		var to: Vector3 = row[0].origin - _eye
		var away := to.length()
		var size: float = row[2]
		if away > 26.0 and to.x * _way.x + to.z * _way.z < away * 0.30 - 14.0:
			continue
		var level := 0
		while level < 3 and away > upto[level] * size * _reach:
			level += 1
		if level == 3:
			continue
		var many: MultiMesh = stand.layers[level].multimesh
		many.set_instance_transform(counts[level], row[0])
		many.set_instance_custom_data(counts[level], row[1])
		counts[level] += 1
	for i in 3:
		stand.layers[i].multimesh.visible_instance_count = counts[i]
		stand.layers[i].visible = counts[i] > 0
