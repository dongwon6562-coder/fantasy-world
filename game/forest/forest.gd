class_name Forest
extends Node3D
## 마을 밖의 들판과 숲, 개울. 모형과 심을 자리(plan.json)는 art/forest가 만든다.
## 나무는 보는 사람과의 거리에 따라 자세한 모형, 간단한 모형, 그림 두 장으로 바꿔 그린다.

const MODELS := "res://forest/models/"
const TEXTURES := "res://forest/textures/"
const SHADERS := "res://forest/shaders/"
const GATE := -39.0              ## 이보다 z가 작으면 마을 밖이다
const EDGE := -62.0              ## 숲이 시작되는 곳
const NORTH := Vector2(-25.8, 4.2)      ## 북쪽 끝에서 큰 도시의 들판으로 트인 x의 범위
const PASS := Vector2(-48.5, -59.5)     ## 서쪽 끝에서 산으로 트인 z의 범위
## 거리마다 바꿔 그리는 것: [단계마다 그릴 조각], [단계마다 끝나는 거리]
const TREES := {
	"fir_a": [[["trunk_a__0", "needle_a__0"], ["trunk_a__1", "needle_a__1"], ["far_a__2"]], [15.0, 46.0, 400.0]],
	"fir_b": [[["trunk_b__0", "needle_b__0"], ["trunk_b__1", "needle_b__1"], ["far_b__2"]], [15.0, 46.0, 400.0]],
	"out_a": [[["far_a__2"]], [400.0]], "out_b": [[["far_b__2"]], [400.0]],
	"boulder": [[["boulder__0"], ["boulder__1"]], [14.0, 70.0]],
}
## 자리마다 묶어 심고 멀면 통째로 감추는 것: [조각, 보이는 거리]
const GROUND := {
	"fern": ["fern__0", 26.0], "sapling": ["sapling__0", 60.0], "tuft": ["tuft__0", 40.0], "stone": ["stone__0", 45.0], "step": ["step__0", 60.0],
	"log": ["log__0", 60.0], "stump": ["stump__0", 60.0],
}
const CELL := 13.0
## 재질: 조각 이름의 앞부분 -> [셰이더, 그림, 값]
const LOOKS := {
	"trunk_a": ["solid", "trunk_a", {tall = 14.0, moss = 0.35}], "trunk_b": ["solid", "trunk_b", {tall = 11.0, moss = 0.45}],
	"needle_a": ["needles", "needles", {tint = Color(1.45, 1.38, 1.20), tall = 13.0, translucency = 0.18}], "needle_b": ["needles", "needles", {tint = Color(1.58, 1.46, 1.20), tall = 10.0, translucency = 0.18}],
	"far_a": ["needles", "fir_far", {tint = Color(0.76, 0.84, 0.95), translucency = 0.12, tall = 8.0, card_fade = 0.0, normal_depth = 0.0, sway = 0.0}],
	"far_b": ["needles", "fir_far", {tint = Color(0.82, 0.90, 0.95), translucency = 0.12, tall = 8.0, card_fade = 0.0, normal_depth = 0.0, sway = 0.0}],
	"sapling": ["needles", "needles", {tint = Color(2.2, 2.0, 1.5), translucency = 0.25, tall = 100.0, sway = 0.02, card_fade = 0.12}],
	"fern": ["needles", "res://alley/textures/fern_02", {grassy = true, bough = 0.28, tint = Color(0.95, 1.0, 0.80), tall = 100.0, sway = 0.025, card_fade = 0.0, translucency = 0.6}],
	"tuft": ["needles", "res://alley/textures/grasscard", {grassy = true, bough = 0.28, tint = Color(0.95, 0.90, 0.55), tall = 100.0, sway = 0.07, card_fade = 0.2, normal_depth = 0.0, alpha_boost = 1.6, ambient = 1.3}],
	"boulder": ["solid", "rock_moss_set_01", {moss = 0.55, grit = 1.0}], "stone": ["solid", "rock_moss_set_02", {moss = 0.25, water_line = 0.18, grit = 0.5}],
	"step": ["solid", "rock_moss_set_02", {moss = 0.0, water_line = -0.03}],
	"bridge": ["solid", "res://alley/textures/plank", {tint = Color(0.62, 0.54, 0.46), moss = 0.35}], "rod": ["solid", "res://alley/textures/timber", {tint = Color(0.75, 0.55, 0.36), moss = 0.0, bough = 0.0}],
	"bramble": ["needles", "res://alley/textures/nettle_plant", {grassy = true, bough = 0.28, tint = Color(0.80, 0.86, 0.62), tall = 100.0, sway = 0.02, card_fade = 0.0, translucency = 0.5}],
	"fruit": ["solid", "", {painted = true, moss = 0.0}],
	"log": ["solid", "dead_tree_trunk", {moss = 0.6}], "stump": ["solid", "res://bakery/textures/tree_stump_01", {moss = 0.5}],
}

var plan: Dictionary = load("res://forest/plan.json").data

var earth: ShaderMaterial        ## 숲 바닥의 재질. 빈터의 땅(hollow)도 함께 쓴다

var _meshes := {}
var _materials := {}
var _stands: Array = []          # 거리마다 바꿔 그리는 것: {rows, spots, at, layers: [[MultiMeshInstance3D]], upto}
var _patches: Array = []         # 묶어 심은 것: [MultiMeshInstance3D, 보이는 거리]
var _eye := Vector3.INF
var _way := Vector3.ZERO
var _reach := 1.0
var _body := StaticBody3D.new()
var _posts := {}                 # 나무마다의 부딪히는 기둥


func _ready() -> void:
	add_to_group("forest")
	add_to_group("quality")
	_lay_ground()
	var models: Node = load(MODELS + "plants.glb").instantiate()
	for node: MeshInstance3D in models.find_children("*", "MeshInstance3D", true, false):
		_meshes[String(node.name)] = node.mesh
	models.free()
	for kind: String in TREES:
		_plant_stand(kind)
	for kind: String in GROUND:
		_plant_patches(kind)
	add_child(_body)
	_add_obstacles()
	_open_gate()
	_lay_bridge()
	for part: Node3D in [Gather.new(), Fishing.new(), ForestSounds.new(), House.new(), GoblinCamp.new(), Den.new(), Hollow.new(), Herd.new(), Tusker.new()]:
		add_child(part)
	var apart := Node.new()           # 몬스터는 동쪽 벌판에도 산다. 숲을 가리는 동안에도 보이게 떼어 둔다(outside.gd)
	apart.name = "Apart"
	apart.add_child(Lairs.new())
	add_child(apart)
	set_quality(Quality.LEVELS[Quality.level])


static func is_outside(at: Vector3) -> bool:
	return at.z < GATE or at.x < Mountain.WEST or Wilds.holds(at)


func set_quality(now: Dictionary) -> void:
	_reach = lerpf(0.7, 1.0, clampf(now.grass, 0.0, 1.0))
	for patch: Array in _patches:
		patch[0].visibility_range_end = patch[1] * now.grass
	_eye = Vector3.INF


func _lay_ground() -> void:
	var land: Node = load(MODELS + "land.glb").instantiate()
	add_child(land)
	var ground := _shader("ground")
	for part: String in ["litter", "pebble"]:
		ground.set_shader_parameter(part + "_tex", load(TEXTURES + part + ".webp"))
		ground.set_shader_parameter(part + "_detail", load(TEXTURES + part + "_n.webp"))
	ground.set_shader_parameter("mud_tex", load("res://alley/textures/mud.webp"))
	ground.set_shader_parameter("mud_detail", load("res://alley/textures/mud_n.webp"))
	earth = ground
	for node: MeshInstance3D in land.find_children("*", "MeshInstance3D", true, false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if node.name == "water":
			node.material_override = _shader("water")
			node.visibility_range_end = 90.0
			continue
		node.material_override = ground
		var shape := CollisionShape3D.new()
		shape.shape = node.mesh.create_trimesh_shape()
		_body.add_child(shape)


## 골목 끝의 나무문. 기둥에 달린 쪽을 축으로 바깥쪽으로 열어 둔다
func _open_gate() -> void:
	var gate: Node3D = get_node("../Static").find_child("timber__gate_0", true, false)
	var hinge := Vector3(-6.0, 0, -39.25)
	var turn := Basis(Vector3.UP, deg_to_rad(82.0))
	gate.transform = Transform3D(turn, hinge - turn * hinge)


func _lay_bridge() -> void:
	var bridge := piece("bridge__0", Color(0.55, 0.4, 0, 0))
	bridge.position = Vector3(plan.bridge[0], plan.bridge[1], plan.bridge[2])
	bridge.rotation.y = plan.bridge[3]
	bridge.visibility_range_end = 70.0
	add_child(bridge)
	var shape: ConcavePolygonShape3D = _meshes["bridge__0"].create_trimesh_shape()
	_block(shape, bridge.transform)


## 심어 두지 않고 따로 쓰는 조각 하나. light는 하늘이 트인 정도와 색
func piece(name: String, light: Color) -> MultiMeshInstance3D:
	var node := _multi(name, 1, false)
	remove_child(node)
	node.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	node.multimesh.set_instance_custom_data(0, light)
	return node


func bend_rod(rod: MultiMeshInstance3D, amount: float) -> void:
	rod.material_override.set_shader_parameter("bend", amount)


## 그 자리에서 가장 가까운 개울 가운데 쪽의 물 위
func on_stream(at: Vector3) -> Vector3:
	var line: Array = plan.stream
	for i in range(0, line.size() - 2, 2):
		if at.x < line[i + 2]:
			var middle := lerpf(line[i + 1], line[i + 3], clampf((at.x - line[i]) / (line[i + 2] - line[i]), 0.0, 1.0))
			return Vector3(at.x, -6.05 - 0.006 * (at.x + 10.0), clampf(at.z, middle - 0.9, middle + 0.9))
	return at


## 벨 만한 전나무: 가운데에서 가까운 차례로 {kind, index, at}
func trees_near(middle: Vector3, low: float, high: float, most: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for stand: Dictionary in _stands:
		if not stand.kind.begins_with("fir"):
			continue
		for i: int in stand.rows.size():
			var at: Transform3D = stand.rows[i][0]
			var away := Vector2(at.origin.x - middle.x, at.origin.z - middle.z).length()
			if away > low and away < high and at.basis.get_scale().x < 1.15:
				found.append({kind = stand.kind, index = i, at = at, away = away})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.away < b.away)
	return found.slice(0, most)


## 나무 한 그루를 숲에서 뺀다
func take_tree(kind: String, index: int) -> void:
	for stand: Dictionary in _stands:
		if stand.kind == kind and stand.rows[index].size() < 3:
			stand.rows[index].append(true)
	_posts[kind][index].set_deferred("disabled", true)
	_eye = Vector3.INF


## 물에 번지는 둥근 물결
func ring(at: Vector3, strength: float, on: Node3D = self, level := NAN) -> void:
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	node.mesh = plane
	var material := _shader("ring")
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(node)
	node.global_position = Vector3(at.x, (on_stream(at).y if is_nan(level) else level) + 0.012, at.z)
	var spread := create_tween()
	spread.tween_method(func(t: float) -> void:
		node.scale = Vector3.ONE * lerpf(0.1, 0.6 + 1.6 * strength, sqrt(t))
		material.set_shader_parameter("power", (1.0 - t) * clampf(strength * 1.4, 0.2, 1.0)), 0.0, 1.0, 1.3)
	spread.tween_callback(node.queue_free)


func _shader(name: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + name + ".gdshader")
	return material


func _look(piece: String) -> ShaderMaterial:
	var key := piece.get_slice("__", 0)
	if not _materials.has(key):
		var look: Array = LOOKS[key]
		var picture: String = look[1] if look[1].begins_with("res://") else TEXTURES + look[1]
		var material := _shader(look[0])
		if look[1]:
			material.set_shader_parameter("albedo_tex", load(picture + ".webp"))
		if ResourceLoader.exists(picture + "_n.webp"):
			material.set_shader_parameter("detail_tex", load(picture + "_n.webp"))
		for name: String in look[2]:
			var value: Variant = look[2][name]
			material.set_shader_parameter(name, Vector3(value.r, value.g, value.b) if value is Color else value)
		if look[2].has("grit"):          # 가까이서 얹는 돌의 결
			material.set_shader_parameter("grit_tex", load("res://mountain/textures/cliff.webp"))
			material.set_shader_parameter("grit_detail", load("res://mountain/textures/cliff_n.webp"))
		_materials[key] = material
	return _materials[key]


## plan.json의 숫자 여섯 개가 한 포기: 자리 x y z, 돌림, 크기, 트인 정도
func rows(numbers: Array) -> Array:
	var out := []
	for i in range(0, numbers.size(), 6):
		var turned := Basis(Vector3.UP, numbers[i + 3]).scaled(Vector3.ONE * float(numbers[i + 4]))
		out.append([Transform3D(turned, Vector3(numbers[i], numbers[i + 1], numbers[i + 2])), Color(numbers[i + 5], fmod(i * 0.1031 + float(numbers[i + 3]), 1.0), 0, 0)])
	return out


func _multi(piece: String, count: int, shade: bool) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _meshes[piece]
	many.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _look(piece)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _plant_stand(kind: String) -> void:
	var all := rows(plan.plants[kind])
	if kind.begins_with("fir"):
		for row: Array in all:          # 넓게 퍼진 뿌리 밑동을 흙에 묻는다
			row[0] = row[0].translated_local(Vector3(0, -0.24, 0))
	var layers := []
	for pieces: Array in TREES[kind][0]:
		var level := []
		for piece: String in pieces:
			var node := _multi(piece, all.size(), piece.begins_with("trunk") or kind == "boulder")
			node.custom_aabb = AABB(Vector3(-270, -12, -272), Vector3(375, 130, 425))
			node.multimesh.visible_instance_count = 0
			level.append(node)
		layers.append(level)
	_stands.append({kind = kind, rows = all, layers = layers, upto = TREES[kind][1]})


func _plant_patches(kind: String) -> void:
	var cells := {}
	for row: Array in rows(plan.plants[kind]):
		var at: Vector3 = row[0].origin
		var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(row)
	for cell: Vector2i in cells:
		var here: Array = cells[cell]
		var node := _multi(GROUND[kind][0], here.size(), kind in ["log", "stump", "stone"])
		var middle := Vector3.ZERO
		for row: Array in here:
			middle += row[0].origin / here.size()
		node.position = middle            # 보이는 거리를 묶음의 한가운데에서 잰다
		for i in here.size():
			node.multimesh.set_instance_transform(i, Transform3D(here[i][0].basis, here[i][0].origin - middle))
			node.multimesh.set_instance_custom_data(i, here[i][1])
		_patches.append([node, GROUND[kind][1]])


## 줄기와 바위에 부딪히게 하고, 숲의 끝을 막는다
func _add_obstacles() -> void:
	for kind: String in ["fir_a", "fir_b"]:
		for row: Array in rows(plan.plants[kind]):
			var size: float = row[0].basis.get_scale().x
			var post := CylinderShape3D.new()
			post.radius = 0.30 * size
			post.height = 4.0
			_posts.get_or_add(kind, []).append(_block(post, Transform3D(Basis(), row[0].origin + Vector3(0, 1.6, 0))))
	for pair: Array in [["boulder", "boulder__1"], ["stump", "stump__0"], ["log", "log__0"], ["step", "step__0"]]:
		var hull: Shape3D = _meshes[pair[1]].create_convex_shape(true, true)
		for row: Array in rows(plan.plants[pair[0]]):
			var scaled := ConvexPolygonShape3D.new()
			var points: PackedVector3Array = hull.points
			for i in points.size():
				points[i] = row[0].basis * points[i]
			scaled.points = points
			_block(scaled, Transform3D(Basis(), row[0].origin))
	var walk: Array = plan.walk           # 서, 동, 가까운 쪽, 먼 쪽
	var middle := Vector3((walk[0] + walk[1]) * 0.5, -3, (walk[2] + walk[3]) * 0.5)
	for side: Array in [[Vector3(walk[0], -3, (walk[2] + PASS.x) * 0.5), Vector3(1, 14, walk[2] - PASS.x)], [Vector3(walk[0], -3, (walk[3] + PASS.y) * 0.5), Vector3(1, 14, PASS.y - walk[3])], [Vector3(walk[1], -3, middle.z), Vector3(1, 14, walk[2] - walk[3])],
			[Vector3((walk[0] - 6.3) * 0.5, -3, GATE - 0.9), Vector3(-6.3 - walk[0], 14, 1)], [Vector3((walk[1] - 2.7) * 0.5, -3, GATE - 0.9), Vector3(walk[1] + 2.7, 14, 1)],
			[Vector3((walk[0] + NORTH.x) * 0.5, -3, walk[3]), Vector3(NORTH.x - walk[0], 14, 1)], [Vector3((walk[1] + NORTH.y) * 0.5, -3, walk[3]), Vector3(walk[1] - NORTH.y, 14, 1)]]:
		var wall := BoxShape3D.new()
		wall.size = side[1]
		_block(wall, Transform3D(Basis(), side[0]))


func _block(shape: Shape3D, at: Transform3D) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	_body.add_child(node)
	return node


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
	for stand: Dictionary in _stands:
		_sort_stand(stand)


## 나무마다 이번에 그릴 단계를 정해 담는다
func _sort_stand(stand: Dictionary) -> void:
	var layers: Array = stand.layers
	var counts := PackedInt32Array()
	counts.resize(layers.size())
	var upto: Array = stand.upto
	for row: Array in stand.rows:
		if row.size() > 2:           # 베어 냈다
			continue
		var to: Vector3 = row[0].origin - _eye
		to.y = 0.0
		var away := to.length()
		if away > 9.0 and to.dot(_way) < away * (0.42 if away > 24.0 else 0.15):
			continue
		var level := 0
		while level < upto.size() and away > upto[level] * (_reach if upto[level] < 100.0 else 1.0):
			level += 1
		if level == upto.size():
			continue
		for node: MultiMeshInstance3D in layers[level]:
			node.multimesh.set_instance_transform(counts[level], row[0])
			node.multimesh.set_instance_custom_data(counts[level], row[1])
		counts[level] += 1
	for i in layers.size():
		for node: MultiMeshInstance3D in layers[i]:
			node.multimesh.visible_instance_count = counts[i]
			node.visible = counts[i] > 0
