class_name TuskerTrail
extends Node3D
## 이끼엄니가 숲에 남긴 것: 사람 머리만 한 발자국, 진흙을 문지른 나무, 넘어진 어린나무, 뒹군 진흙탕. 이끼엄니가 다닐 만한 길도 여기서 찾는다.

const CELL := 1.5
const FROM := Vector3(-9.0, 0, -71.0)
const LAIR := Vector3(-27.0, 0, -105.5)
const THIN := 0.80               ## 이보다 가는 나무는 몸으로 밀어 넘어뜨린다
const PRINT := 0.62
const SAID := {
	"print": "발자국 하나가 내 머리보다 크다. 깊이 눌린 걸 보니 무게가 수레 몇 대쯤 된다. 남서쪽으로 갔다.",
	"rub": "내 키보다 높은 데까지 진흙과 뻣뻣한 털이 묻어 있다. 가려운 등을 여기에 문질렀다.",
	"snapped": "어린나무들이 한쪽으로 넘어졌다. 비켜 가지 않고 그냥 밀고 지나갔다. 여기서부터는 소리를 죽이자.",
	"wallow": "진흙이 아직 따뜻하다. 방금까지 여기서 뒹굴었다.",
}
const SAID_AS := {"print": "발자국 살펴보기", "rub": "나무 살펴보기", "snapped": "넘어진 나무 살펴보기", "wallow": "진흙탕 살펴보기"}

var seen: Array[String] = []     ## 살펴본 흔적
var signs := {}                  ## 흔적: 자리

var _grid := AStarGrid2D.new()
var _trees: Array[Dictionary] = []      # {at, wide, kind, index, down}
var _rocks: Array[Dictionary] = []      # {at, wide}
var _parts: Array[Node] = []
var _fallen: Array[Node3D] = []
var _forest: Forest


func _ready() -> void:
	_forest = get_parent().get_parent()
	_grid.region = Rect2i(floori(-44.0 / CELL), floori(-129.0 / CELL), ceili(72.0 / CELL), ceili(66.0 / CELL))
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = Vector2(CELL, CELL) * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for kind: String in ["fir_a", "fir_b"]:
		var rows := _forest.rows(_forest.plan.plants[kind])
		for i in rows.size():
			var at: Transform3D = rows[i][0]
			var wide := at.basis.get_scale().x
			_trees.append({at = at.origin, wide = wide, kind = kind, index = i, down = false})
			if wide >= THIN:
				_shut(at.origin, 0.30 * wide + 1.0)
	for row: Array in _forest.rows(_forest.plan.plants.boulder):
		var wide: float = row[0].basis.get_scale().x
		_rocks.append({at = row[0].origin, wide = wide})
		_shut(row[0].origin, 1.0 * wide + 0.9)
	for place: Array in [[Vector3(-14, 0, -125), 9.0], [Vector3(-36, 0, -74), 11.0], [Vector3(16, 0, -61), 10.0], [Vector3(24, 0, -117), 13.0], [Vector3(-32, 0, -121), 9.0], [Vector3(12.6, 0, -97.5), 4.0]]:
		_shut(place[0], place[1])


func _shut(at: Vector3, wide: float) -> void:
	var low := _cell(at - Vector3(wide, 0, wide))
	var high := _cell(at + Vector3(wide, 0, wide))
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			var cell := Vector2i(x, y)
			if _grid.is_in_boundsv(cell) and _grid.get_point_position(cell).distance_to(Vector2(at.x, at.z)) < wide:
				_grid.set_point_solid(cell)


func _cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / CELL), floori(at.z / CELL))


## 큰 몸이 들어설 수 있는 자리인가
func is_free(at: Vector3) -> bool:
	var cell := _cell(at)
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


func _open(at: Vector3) -> Vector2i:
	var middle := _cell(at).clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)
	for ring in 7:
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var cell := middle + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == ring and _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell):
					return cell
	return middle


## 몸이 지나갈 수 있는 길. 높이는 0이다
func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for point in _grid.get_point_path(_open(from), _open(to), true):
		out.append(Vector3(point.x, 0, point.y))
	return out


## 곧게 갈 수 있는가
func is_clear(from: Vector3, to: Vector3) -> bool:
	var way := (to - from) * Vector3(1, 0, 1)
	for i in ceili(way.length() / 0.8):
		if not is_free(from + way.normalized() * i * 0.8):
			return false
	return true


## 그 자리에서 가까운 곳에 서 있는 것. 가는 나무부터 {tree} 또는 {rock}, 없으면 빈 사전
func bump(at: Vector3, room: float) -> Dictionary:
	for tree in _trees:
		if not tree.down and Vector2(tree.at.x - at.x, tree.at.z - at.z).length() < room + 0.30 * tree.wide:
			return {tree = tree}
	for rock in _rocks:
		if rock.wide > 0.6 and Vector2(rock.at.x - at.x, rock.at.z - at.z).length() < room + 0.8 * rock.wide:
			return {rock = rock}
	return {}


## 뿌리째 넘어뜨린다. way 쪽으로, 이미 오래전에 넘어진 것이면 old
func fell(tree: Dictionary, way: Vector3, old := false) -> void:
	tree.down = true
	var rows := _forest.rows(_forest.plan.plants[tree.kind])
	var at: Transform3D = rows[tree.index][0]
	_forest.take_tree(tree.kind, tree.index)
	var root := Node3D.new()
	add_child(root)
	root.global_position = at.origin
	for name: String in Forest.TREES[tree.kind][0][0]:
		var part := _forest.piece(name, Color(0.7, 0.4, 0, 0))
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if name.begins_with("trunk") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.basis = at.basis
		part.visibility_range_end = 60.0
		root.add_child(part)
	_fallen.append(root)
	var axis := Vector3.UP.cross(way.normalized()).normalized()
	var fall := func(t: float) -> void: root.basis = Basis(axis, deg_to_rad(83.0) * t)
	if old:
		fall.call(1.0)
		return
	var sound := AudioStreamPlayer3D.new()
	sound.stream = load("res://house/sounds/fall.ogg")
	sound.unit_size = 7.0
	sound.bus = "Outside"
	root.add_child(sound)
	sound.play(0.9)
	var tip := create_tween()
	tip.tween_method(func(t: float) -> void: fall.call(t * t), 0.0, 1.0, 1.05)
	tip.tween_method(func(t: float) -> void: fall.call(1.0 - 0.035 * sin(t * PI)), 0.0, 1.0, 0.4)
	if _fallen.size() > 9:           # 너무 쌓이면 가장 먼저 넘어진 것이 덤불 속으로 가라앉는다
		var gone: Node3D = _fallen.pop_front()
		var sink := create_tween()
		sink.tween_property(gone, "position:y", gone.position.y - 1.6, 4.0)
		sink.tween_callback(gone.queue_free)


## 흔적을 깐다
func lay() -> void:
	if signs:
		return
	var way := route(FROM, LAIR)
	if way.size() < 8:
		return
	_lay_prints(way)
	var rub := _tree_by(way, 0.30, 0.62, func(tree: Dictionary) -> bool: return tree.wide > 0.92)
	if rub:
		_smear(rub, _nearest(way, rub.at))
	_break_trees(way)
	var middle := _on_ground(LAIR + Vector3(5.5, 0, 1.0))
	_wallow(middle)
	_mark("wallow", middle + Vector3(0, 0.5, 0), 3.4)


func clear() -> void:
	for part in _parts:
		if is_instance_valid(part):
			part.queue_free()
	_parts.clear()
	signs.clear()
	seen.clear()


## 다음에 살펴볼 흔적의 자리. 다 보았으면 INF
func next() -> Vector3:
	for sign: String in SAID:
		if sign not in seen and signs.has(sign):
			return signs[sign]
	return Vector3.INF


func _mark(sign: String, at: Vector3, reach: float) -> void:
	signs[sign] = at
	var spot := Spot.new(at, reach, func() -> String: return "" if sign in seen or Tusker.here.is_hunting() else SAID_AS[sign])
	spot.used.connect(func() -> void:
		seen.append(sign)
		get_tree().call_group("notice", "tell", SAID[sign])
		Skill.practise("bow", 0.5, null)
		get_tree().call_group("notebook", "learn", "tusker"))
	add_child(spot)
	_parts.append(spot)


func _on_ground(at: Vector3) -> Vector3:
	return _hit(at).get("position", Vector3(at.x, -4.3, at.z))


func _hit(at: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, 0.5, at.z), Vector3(at.x, -14.0, at.z))
	return get_world_3d().direct_space_state.intersect_ray(query)


func _lay_prints(way: PackedVector3Array) -> void:
	var look := ShaderMaterial.new()
	look.shader = load("res://hunt/tracks.gdshader")
	look.render_priority = 1
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * PRINT
	plane.subdivide_width = 2
	plane.subdivide_depth = 2
	var spots: Array[Transform3D] = []
	var went := 0.0
	var side := 1.0
	for i in way.size() - 1:
		var step := way[i + 1] - way[i]
		var dir := step.normalized()
		while went < step.length():
			var at := way[i] + dir * went + dir.cross(Vector3.UP) * side * 0.62
			var hit := _hit(at)
			var stream := _forest.on_stream(at)
			if hit and hit.normal.y > 0.7 and not (Vector2(stream.x - at.x, stream.z - at.z).length() < 1.6 and hit.position.y < stream.y + 0.05):
				var up: Vector3 = hit.normal
				var right := up.cross(-dir).normalized()
				spots.append(Transform3D(Basis(right, up, right.cross(up)), hit.position + up * 0.022))
			side = -side
			went += 1.35
		went -= step.length()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = plane
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
		many.set_instance_custom_data(i, Color(0, 0.74, fmod(i * 0.37, 1.0), 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_parts.append(node)
	var first: Vector3 = spots[mini(4, spots.size() - 1)].origin
	_mark("print", first + Vector3(0, 0.25, 0), 3.0)


func _nearest(way: PackedVector3Array, at: Vector3) -> Vector3:
	var best := way[0]
	for point in way:
		if Vector2(point.x - at.x, point.z - at.z).length() < Vector2(best.x - at.x, best.z - at.z).length():
			best = point
	return best


## 길의 low와 high 사이에서 길에 가장 가까운 나무
func _tree_by(way: PackedVector3Array, low: float, high: float, fits: Callable, least := 5.0) -> Dictionary:
	var best := {}
	for tree in _trees:
		if tree.down or not fits.call(tree):
			continue
		for i in range(int(way.size() * low), int(way.size() * high)):
			var away := Vector2(way[i].x - tree.at.x, way[i].z - tree.at.z).length()
			if away < least:
				least = away
				best = tree
	return best


func _smear(tree: Dictionary, from: Vector3) -> void:
	var shell := CylinderMesh.new()
	shell.top_radius = 0.150 * tree.wide
	shell.bottom_radius = 0.192 * tree.wide
	shell.height = 2.7
	shell.radial_segments = 20
	shell.rings = 5
	shell.cap_top = false
	shell.cap_bottom = false
	var node := MeshInstance3D.new()
	node.mesh = shell
	node.material_override = _mud(false)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 45.0
	add_child(node)
	node.global_position = tree.at + Vector3(0, 1.75, 0)
	_parts.append(node)
	var way: Vector3 = (from - tree.at) * Vector3(1, 0, 1)
	_mark("rub", tree.at + Vector3(0, 1.5, 0) + way.normalized() * 0.4, 3.2)


func _break_trees(way: PackedVector3Array) -> void:
	var where := Vector3.ZERO
	var least := INF
	for n in 3:
		var tree := _tree_by(way, 0.45, 0.92, func(one: Dictionary) -> bool: return one.wide < THIN + 0.06, 8.5)
		if tree.is_empty():
			break
		var i := way.find(_nearest(way, tree.at))
		fell(tree, way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)], true)
		var away := _nearest(way, tree.at).distance_to(Vector3(tree.at.x, 0, tree.at.z))
		if away < least:
			least = away
			where = tree.at
	if where:
		_mark("snapped", where + Vector3(0, 0.6, 0), 3.4)


## 땅의 높낮이를 따라 깔리는 진흙탕
func _wallow(middle: Vector3) -> void:
	const N := 14
	const WIDE := 3.1
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in N + 1:
		for x in N + 1:
			var uv := Vector2(x, y) / N
			var at := middle + Vector3(uv.x * 2.0 - 1.0, 0, uv.y * 2.0 - 1.0) * WIDE
			var hit := _hit(at)
			tool.set_uv(uv)
			tool.set_normal(hit.get("normal", Vector3.UP))
			tool.add_vertex(hit.get("position", at) + Vector3(0, 0.03, 0) - middle)
	for y in N:
		for x in N:
			var i := y * (N + 1) + x
			for k: int in [i, i + 1, i + N + 1, i + 1, i + N + 2, i + N + 1]:
				tool.add_index(k)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = _mud(true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 50.0
	add_child(node)
	node.global_position = middle
	_parts.append(node)


static func _mud(flat: bool) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://beasts/shaders/tusker_mud.gdshader")
	made.set_shader_parameter("flat_", flat)
	made.set_shader_parameter("mud_tex", load("res://alley/textures/mud.webp"))
	made.set_shader_parameter("mud_detail", load("res://alley/textures/mud_n.webp"))
	return made
