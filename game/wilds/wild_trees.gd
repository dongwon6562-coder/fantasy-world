class_name WildTrees
extends Node3D
## 벌판의 떡갈나무, 깊은 숲의 큰 나무와 전나무, 바위. 가까운 칸은 한 그루씩 자세한 모형으로, 먼 칸은 그림 두 장으로 그린다.
## 칸은 다가갈 때 만들고 멀어지면 치운다. 땅이 넓어져도 한꺼번에 쥐고 있는 것은 둘레의 칸뿐이다.

const CELL := 52.0
const OWN := ["elder_a", "elder_b", "oak_a", "oak_b"]
## 거리마다: [조각들], [끝나는 거리]. 마지막 단계는 먼 칸이 통째로 맡는다
const KINDS := {
	"elder_a": [[["elder_a_wood__0", "elder_a_leaf__0"], ["elder_a_wood__1", "elder_a_leaf__1"], ["elder_a_far__2"]], [26.0, 74.0]],
	"elder_b": [[["elder_b_wood__0", "elder_b_leaf__0"], ["elder_b_wood__1", "elder_b_leaf__1"], ["elder_b_far__2"]], [26.0, 74.0]],
	"giant_a": [[["giant_a_wood__0", "giant_a_leaf__0"], ["giant_a_wood__1", "giant_a_leaf__1"], ["giant_a_far__2"]], [34.0, 100.0]],
	"giant_b": [[["giant_b_wood__0", "giant_b_leaf__0"], ["giant_b_wood__1", "giant_b_leaf__1"], ["giant_b_far__2"]], [34.0, 100.0]],
	"giant_c": [[["giant_c_wood__0", "giant_c_leaf__0"], ["giant_c_wood__1", "giant_c_leaf__1"], ["giant_c_far__2"]], [34.0, 100.0]],
	"oak_a": [[["oak_a_wood__0", "oak_a_leaf__0"], ["oak_a_wood__1", "oak_a_leaf__1"], ["oak_a_far__2"]], [24.0, 82.0]],
	"oak_b": [[["oak_b_wood__0", "oak_b_leaf__0"], ["oak_b_wood__1", "oak_b_leaf__1"], ["oak_b_far__2"]], [24.0, 82.0]],
	"fir_a": [[["trunk_a__0", "needle_a__0"], ["trunk_a__1", "needle_a__1"], ["far_a__2"]], [15.0, 46.0]],
	"fir_b": [[["trunk_b__0", "needle_b__0"], ["trunk_b__1", "needle_b__1"], ["far_b__2"]], [15.0, 46.0]],
	"block": [[["block__0"], ["block__1"], ["block__2"]], [11.0, 34.0]],
	"boulder": [[["boulder__0"], ["boulder__1"], []], [14.0, 70.0]],
	"log": [[["log__0"], []], [60.0]], "stump": [[["stump__0"], []], [50.0]], "sapling": [[["sapling__0"], []], [55.0]], "fern": [[["fern__0"], []], [30.0]],
	"stook": [[["stook_straw__0"], ["stook_straw__1"], ["stook_straw__2"], []], [13.0, 42.0, 150.0]], "rick": [[["rick_straw__0", "rick_pole__0"], ["rick_straw__1"], ["rick_straw__2"]], [20.0, 60.0]],
	"vine": [[["vine_wood__0", "vine_leaf__0", "vine_grape__0"], ["vine_wood__1", "vine_leaf__1"], ["vine_leaf__2"]], [15.0, 52.0]],
	"rail": [[["rail_wood__0"], ["rail_wood__1"], []], [16.0, 120.0]], "hedge": [[["hedge_leaf__0"], ["hedge_leaf__1"], ["hedge_leaf__2"]], [16.0, 52.0]],
}
const POSTS := {"elder_a": 0.92, "elder_b": 0.80, "oak_a": 0.60, "oak_b": 0.52, "fir_a": 0.30, "fir_b": 0.30}

const SMALL := {0.9: 210.0, 1.6: 350.0, 99.0: 0.0}      ## 돌의 크기마다 먼 그림이 보이는 거리(0이면 끝까지)
const SEEN := 760.0              ## 칸의 가운데가 이보다 멀면 먼 그림도 치운다
const WIDE := 3                  ## 먼 칸은 가로세로 이만큼을 한 덩이로 묶어 그린다. 그리는 그림은 같고 부르는 횟수만 준다
const JOIN := 152.0              ## 덩이의 가장 가까운 데가 이보다 멀면 묶는다
const PART := 126.0              ## 이보다 가까워지면 다시 칸으로 푼다
const TOUCH := 74.0              ## 부딪히는 기둥을 세우는 거리
const LEAVE := 40.0              ## 세운 것은 이만큼 더 멀어져야 치운다
const STEP_MS := 1.2             ## 한 장에 이 시간까지만 칸을 만든다
const MOST := 700               ## 한꺼번에 그리는 그루 수의 끝

var _meshes := {}
var _looks := {}
const BOXES := {"vine": Vector3(3.0, 1.7, 0.3), "rail": Vector3(3.2, 1.6, 0.25), "hedge": Vector3(3.2, 2.0, 1.0), "rick": Vector3(2.8, 4.0, 2.8), "stook": Vector3(0.9, 1.6, 0.9)}      ## 상자 하나로 막는 것
var plants: Dictionary           ## 종류마다의 숫자: 자리 x y z, 돌림, 크기, 하늘이 트인 정도
var area := Wilds.AREA

var _low := -20.0                # 심은 것이 서는 높이의 처음과 폭
var _top := 340.0

var _index := {}                 # 칸: {kind: 숫자가 시작되는 자리들}
var _cells := {}                 # 만들어 둔 칸: {kind: [[자리, 값], ...], "far": [먼 그림들], "near": 가까운가, "body": 부딪히는 것}
var _wide := {}                  # 묶은 덩이: {덩이: [먼 그림들]}
var _hulls := {}                 # 돌과 그루터기의 부딪히는 모양
var _queue: Array[Vector2i] = [] # 만들 칸. 가까운 것이 뒤에 있다
var _at := Vector2i(9999, 9999)
var _felt := Vector2.INF         # 부딪히는 것을 마지막으로 살핀 자리
var _near := {}                  # kind: [[단계마다의 MultiMeshInstance3D]]
var _eye := Vector3.INF
var _way := Vector3.ZERO
var _reach := 1.0
var _settled := false            # 묶을 것을 다 묶었다
var _bound := Vector2.INF        # 덩이를 마지막으로 살핀 자리


func _ready() -> void:
	add_to_group("quality")
	for file: String in ["res://wilds/models/trees.glb", "res://wilds/models/far_trees.glb"] + _more() + [ "res://forest/models/plants.glb", "res://mountain/models/plants.glb", "res://wilds/models/fields.glb"]:
		var models: Node = load(file).instantiate()
		for node: MeshInstance3D in models.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = node.mesh
		models.free()
	_gather_plants()
	for kind: String in KINDS:
		if not kind.begins_with("giant") or _more():
			_plant(kind)
	set_quality(Quality.LEVELS[Quality.level])


## 여기에만 서는 나무의 모형
func _more() -> Array:
	return []


func _gather_plants() -> void:
	if plants.is_empty():
		plants = Wilds.here.plants


func set_quality(now: Dictionary) -> void:
	_reach = lerpf(0.7, 1.0, clampf(now.grass, 0.0, 1.0))
	_eye = Vector3.INF


func _look(piece: String) -> Material:
	var key := piece.get_slice("__", 0)
	if _looks.has(key):
		return _looks[key]
	var look := ShaderMaterial.new()
	var folder := Wilds.FOLDER + "textures/"
	if key.ends_with("_straw"):
		return HouseModel.material("wild_straw", "res://lower/textures/straw", {tint = Color(0.62, 0.50, 0.29), saturation = 0.8})
	if key in ["rail_wood", "rick_pole", "vine_wood"]:
		return HouseModel.material("wild_driftwood", "res://alley/textures/timber", {tint = Color(1.45, 1.25, 1.02), saturation = 0.25})
	if key == "vine_grape":
		var grape := StandardMaterial3D.new()
		grape.albedo_color = Color(0.10, 0.035, 0.115)
		grape.roughness = 0.42
		_looks[key] = grape
		return grape
	if key.ends_with("_wood"):
		look.shader = load("res://forest/shaders/solid.gdshader")
		look.set_shader_parameter("albedo_tex", load(folder + "oak.webp"))
		look.set_shader_parameter("detail_tex", load(folder + "oak_n.webp"))
		look.set_shader_parameter("moss", 0.30 if key.begins_with("oak") else 0.62)
		look.set_shader_parameter("tall", 30.0 if key.begins_with("giant") else 16.0 if key.begins_with("elder") else 6.0)
	elif key.ends_with("_leaf") or key.get_slice("_", 0) in ["elder", "oak", "giant"]:
		look.shader = load(Wilds.FOLDER + "shaders/leaf.gdshader")
		look.set_shader_parameter("albedo_tex", load(folder + ("canopy.webp" if key.ends_with("_leaf") else "far_giant.webp" if key.begins_with("giant") else "far.webp")))
		if key.ends_with("_leaf"):
			look.set_shader_parameter("detail_tex", load(folder + "canopy_n.webp"))
		look.set_shader_parameter("twig_tex", load("res://weather/textures/twigs.webp"))
		look.set_shader_parameter("far", 0.0 if key.ends_with("_leaf") else 1.0)
		look.set_shader_parameter("tint", Vector3(1.5, 1.3, 0.9) if key == "vine_leaf" else Vector3(1.10, 1.0, 0.86) if key.ends_with("_leaf") else Vector3(2.4, 2.4, 1.8))      # 그림이 어두워 대낮에도 검게 보이던 잎을 밝힌다
		look.set_shader_parameter("ambient", 2.7 if key.ends_with("_leaf") else 1.7)          # 그늘진 쪽 잎에도 하늘빛이 돈다
	elif key == "block":
		look.shader = load(Wilds.FOLDER + "shaders/rock.gdshader")
		look.set_shader_parameter("tint", Vector3(1.75, 1.66, 1.52))
		look.set_shader_parameter("albedo_tex", load("res://mountain/textures/block.webp"))
		look.set_shader_parameter("detail_tex", load("res://mountain/textures/block_n.webp"))
	else:
		look = (Wilds.here.get_node("../Forest") as Forest)._look(piece)
		if key.begins_with("needle") or key.begins_with("far_") or key == "sapling":          # 트인 벌판에서는 깊은 숲보다 하늘빛을 더 받는다
			look = look.duplicate()
			look.set_shader_parameter("ambient", 1.9 if key != "sapling" else 1.6)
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


## 칸마다 무엇이 자라는지만 적어 두고, 가까이에서 한 그루씩 그릴 것을 마련한다
func _plant(kind: String) -> void:
	var numbers: PackedFloat32Array = plants.get(kind, PackedFloat32Array())
	for i in range(0, numbers.size(), 6):
		var cell: Dictionary = _index.get_or_add(Vector2i(floori(numbers[i] / CELL), floori(numbers[i + 2] / CELL)), {})
		if not cell.has(kind):
			cell[kind] = PackedInt32Array()
		cell[kind].append(i)
	if kind in ["block", "boulder", "log", "stump"]:
		_hulls[kind] = (_meshes[KINDS[kind][0][mini(1, KINDS[kind][0].size() - 1)][0] if kind != "log" and kind != "stump" else kind + "__0"].create_convex_shape(true, true) as ConvexPolygonShape3D).points
	var layers: Array = KINDS[kind][0]
	var near := []
	for level in layers.size():
		var nodes := []
		for piece: String in layers[level]:
			var node := _many(piece, MOST)
			node.multimesh.visible_instance_count = 0
			node.custom_aabb = AABB(Vector3(area.position.x - 20.0, _low, area.position.y - 20.0), Vector3(area.size.x + 40.0, _top, area.size.y + 40.0))
			if level < 2 and (piece.contains("wood") or piece.contains("trunk") or piece.contains("leaf") or piece.contains("rail") or kind in ["block", "boulder", "rick", "stook"]):
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			nodes.append(node)
		near.append(nodes)
	_near[kind] = near


static func _middle(key: Vector2i) -> Vector2:
	return (Vector2(key) + Vector2(0.5, 0.5)) * CELL


## 이 둘레에서 무엇이 자라는 칸들
func _around(_flat: Vector2) -> Array:
	return _index.keys()


## 칸에서 자라는 것: {종류: [[자리, 값], ...]}
func _grown(key: Vector2i) -> Dictionary:
	var grown := {}
	for kind: String in _index[key]:
		var numbers: PackedFloat32Array = plants[kind]
		var rows := []
		for i: int in _index[key][kind]:
			rows.append(row(Vector3(numbers[i], numbers[i + 1], numbers[i + 2]), numbers[i + 3], numbers[i + 4], numbers[i + 5], fmod(i * 0.1031 + numbers[i + 3], 1.0)))
		grown[kind] = rows
	return grown


static func row(at: Vector3, turn: float, size: float, open: float, tone: float) -> Array:
	return [Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at), Color(open, tone, 0, 0)]


## 칸 하나를 세운다: 나무들의 자리와 먼 그림
func _raise(key: Vector2i) -> void:
	var cell := {"far": [], "near": false, "body": null}
	var grown := _grown(key)
	for kind: String in grown:
		var rows: Array = grown[kind]
		cell[kind] = rows
		var last: Array = KINDS[kind][0][-1]
		if last and kind == "block":     # 작은 돌은 멀리서 점으로만 보이므로 일찍 뺀다
			var from := 0.0
			for size: float in SMALL:
				var some := rows.filter(func(row: Array) -> bool: return row[0].basis.y.y >= from and row[0].basis.y.y < size)
				if some:
					cell.far.append(_scene(last[0], some))
					cell.far[-1].visibility_range_end = SMALL[size]
					cell.far[-1].set_meta("stone", true)
				from = size
		elif last:
			cell.far.append(_scene(last[0], rows))
	_cells[key] = cell
	if _wide.has(_group(key)):
		_loose(_group(key))
	_settled = false


func _scene(piece: String, rows: Array) -> MultiMeshInstance3D:
	var node := _many(piece, rows.size())
	for i in rows.size():
		node.multimesh.set_instance_transform(i, rows[i][0])
		node.multimesh.set_instance_custom_data(i, rows[i][1])
	return node


## 칸이 들어 있는 덩이
static func _group(key: Vector2i) -> Vector2i:
	return Vector2i(floori(float(key.x) / WIDE), floori(float(key.y) / WIDE))


## 멀리 있는 덩이를 하나 묶는다. 돌은 크기마다 사라지는 거리가 달라 크기끼리 묶는다
func _bind(group: Vector2i) -> void:
	var rows := {}
	for key: Vector2i in _members(group):
		for kind: String in _cells[key]:
			if KINDS.has(kind) and kind != "block" and KINDS[kind][0][-1]:
				rows.get_or_add(kind, []).append_array(_cells[key][kind])
	var nodes := []
	for kind: String in rows:
		nodes.append(_scene(KINDS[kind][0][-1][0], rows[kind]))
	var stones: Array = []
	for key: Vector2i in _members(group):
		stones.append_array(_cells[key].get("block", []))
	var from := 0.0
	for size: float in SMALL:
		var some := stones.filter(func(row: Array) -> bool: return row[0].basis.y.y >= from and row[0].basis.y.y < size)
		if some:
			nodes.append(_scene(KINDS.block[0][-1][0], some))
			nodes[-1].visibility_range_end = SMALL[size] + CELL if SMALL[size] > 0.0 else 0.0      # 덩이의 가운데는 칸의 가운데보다 멀 수 있다
		from = size
	_wide[group] = nodes
	for key: Vector2i in _members(group):
		_hold(_cells[key], true)


func _loose(group: Vector2i) -> void:
	for node: Node in _wide[group]:
		node.queue_free()
	_wide.erase(group)
	for key: Vector2i in _members(group):
		_hold(_cells[key], false)


func _hold(cell: Dictionary, held: bool) -> void:
	for node: MultiMeshInstance3D in cell.far:
		if node.has_meta("stone"):
			node.visible = not held
		elif node.visibility_range_end == 0.0:
			node.visible = not held and not cell.near


func _members(group: Vector2i) -> Array[Vector2i]:
	var some: Array[Vector2i] = []
	for i in WIDE * WIDE:
		var key := group * WIDE + Vector2i(i % WIDE, i / WIDE)
		if _cells.has(key):
			some.append(key)
	return some


static func _span(group: Vector2i, flat: Vector2) -> float:
	var box := Rect2(Vector2(group * WIDE) * CELL, Vector2.ONE * CELL * WIDE)
	return flat.distance_to(flat.clamp(box.position, box.end))


## 가까워진 덩이는 풀고, 다 세워진 먼 덩이는 한 장에 하나씩 묶는다
func _gather(flat: Vector2) -> void:
	for group: Vector2i in _wide.keys():
		if _span(group, flat) < PART:
			_loose(group)
	if not _queue.is_empty():
		return
	for key: Vector2i in _cells:
		var group := _group(key)
		if not _wide.has(group) and _span(group, flat) > JOIN:
			_bind(group)
			return
	_settled = true


func _clear(key: Vector2i) -> void:
	if _wide.has(_group(key)):
		_loose(_group(key))
	var cell: Dictionary = _cells[key]
	for node: Node in cell.far:
		node.queue_free()
	if cell.body:
		cell.body.queue_free()
	_cells.erase(key)


## 나무와 바위에 부딪히게 한다. 모양마다 노드를 두지 않고 몸 하나에 모두 단다
func _harden(cell: Dictionary) -> void:
	var body := StaticBody3D.new()
	for kind: String in KINDS:
		for row: Array in cell.get(kind, []):
			var at: Transform3D = row[0]
			var size := at.basis.get_scale().x
			if kind.begins_with("giant"):
				_harden_giant(body, kind, at)
			elif POSTS.has(kind):
				var post := CylinderShape3D.new()
				post.radius = POSTS[kind] * size
				post.height = 5.0
				_block(body, post, Transform3D(Basis(), at.origin + Vector3(0, 2.0, 0)))
			elif BOXES.has(kind):
				var box := BoxShape3D.new()
				box.size = BOXES[kind] * size
				_block(body, box, Transform3D(at.basis.orthonormalized(), at.origin + Vector3(0, box.size.y * 0.35, 0)))
			elif _hulls.has(kind) and size > 0.45:
				var scaled := ConvexPolygonShape3D.new()
				var points: PackedVector3Array = _hulls[kind].duplicate()
				for k in points.size():
					points[k] = at.basis * points[k]
				scaled.points = points
				_block(body, scaled, Transform3D(Basis(), at.origin))
	cell.body = body
	add_child(body)


func _harden_giant(_body: StaticBody3D, _kind: String, _at_: Transform3D) -> void:
	pass


func _block(body: StaticBody3D, shape: Shape3D, at: Transform3D) -> void:
	var owner_ := body.create_shape_owner(body)
	body.shape_owner_set_transform(owner_, at)
	body.shape_owner_add_shape(owner_, shape)


## 둘레의 칸을 만들고 먼 칸을 치운다. 처음이거나 멀리 옮겨 왔으면 가까운 칸은 곧바로 만든다
func _follow(eye: Vector3) -> void:
	var flat := Vector2(eye.x, eye.z)
	var at := Vector2i(floori(eye.x / CELL), floori(eye.z / CELL))
	if at != _at:
		_at = at
		_queue.clear()
		for key: Vector2i in _around(flat):
			if not _cells.has(key) and flat.distance_to(_middle(key)) < SEEN:
				_queue.append(key)
		_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return flat.distance_squared_to(_middle(a)) > flat.distance_squared_to(_middle(b)))
		for key: Vector2i in _cells.keys():
			if flat.distance_to(_middle(key)) > SEEN + CELL:
				_clear(key)
	var from := Time.get_ticks_usec()
	while not _queue.is_empty() and (Time.get_ticks_usec() - from < STEP_MS * 1000.0 or flat.distance_to(_middle(_queue[-1])) < 130.0):
		if flat.distance_to(_middle(_queue[-1])) < 160.0:
			_eye = Vector3.INF
		_raise(_queue.pop_back())
		_felt = Vector2.INF
	if flat.distance_to(_felt) < 2.0:
		return
	_felt = flat
	for key: Vector2i in _cells:
		var cell: Dictionary = _cells[key]
		var away := flat.distance_to(_middle(key)) - CELL * 0.71
		if cell.body == null:
			if away < TOUCH and (away < 20.0 or Time.get_ticks_usec() - from < STEP_MS * 1000.0):
				_harden(cell)
			elif away < TOUCH:
				_felt = Vector2.INF        # 남은 것은 다음 장에
		elif away > TOUCH + LEAVE:
			cell.body.queue_free()
			cell.body = null


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree():
		return
	var eye := camera.global_position
	_follow(eye)
	var flat := Vector2(eye.x, eye.z)
	if not _settled or flat.distance_to(_bound) > 12.0:
		_settled = false
		_bound = flat
		_gather(flat)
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
	for kind: String in _near:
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
