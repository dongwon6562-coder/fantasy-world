class_name WildGrass
extends Node3D
## 벌판의 풀. 같은 포기 묶음을 보는 사람 둘레의 칸마다 옮겨 놓고, 키와 자리는 셰이더가 땅의 그림에서 읽는다.

const CELL := 10.0
const RINGS := [[0.0, 17.0], [17.0, 66.0]]       ## 자세한 포기와 간단한 포기가 서는 거리
const SPACE := [0.80, 1.05]                      ## 포기 사이(m)

var _rings := []                 # [{nodes, look, many, count}]
var _cell := Vector2i(9999, 9999)
var _grow := 1.0
var _player: Node3D


func _ready() -> void:
	add_to_group("quality")
	for i in RINGS.size():
		var look := ShaderMaterial.new()
		look.shader = load(Wilds.FOLDER + "shaders/grass.gdshader")
		Wilds.here.dress(look)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = _tuft([6, 28, 96], 3, 0.66, 0.0062) if i == 0 else _tuft([2, 10, 26], 2, 0.80, 0.016)
		var side := roundi(CELL / SPACE[i])
		many.instance_count = side * side
		var order := range(side * side)          # 화질을 낮추면 뒤에서부터 덜 그린다: 고르게 성겨지도록 섞는다
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		for k in range(order.size() - 1, 0, -1):
			var j := dice.randi_range(0, k)
			var kept: int = order[k]
			order[k] = order[j]
			order[j] = kept
		for k in order.size():
			many.set_instance_transform(k, Transform3D(Basis(), Vector3((order[k] % side + 0.5) * CELL / side, 0, (order[k] / side + 0.5) * CELL / side)))
		_rings.append({nodes = [], look = look, many = many})
	set_quality(Quality.LEVELS[Quality.level])


func set_quality(now: Dictionary) -> void:
	_grow = now.grass
	for i in _rings.size():
		var ring: Dictionary = _rings[i]
		ring.many.visible_instance_count = int(ring.many.instance_count * clampf(0.45 + 0.55 * _grow, 0.3, 1.0))
		ring.look.set_shader_parameter("from", RINGS[i][0] * lerpf(0.6, 1.0, _grow))
		ring.look.set_shader_parameter("reach", RINGS[i][1] * lerpf(0.6, 1.0, _grow) * (1.38 if i == 0 else 1.0))
	_cell = Vector2i(9999, 9999)


## 한 포기: 이삭 달린 줄기, 휘어진 잎, 바닥을 덮는 짧은 잎의 수. 정점 색 R 높이, G 잎마다 다른 값, B 이삭
func _tuft(many: Array, most: int, wide: float, thick: float) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var t := PackedInt32Array()
	for b: int in many[0] + many[1] + many[2]:
		var kind := 0 if b < many[0] else 1 if b < many[0] + many[1] else 2
		var parts: int = [most, maxi(most - 1, 1), 1][kind]
		var a := dice.randf() * TAU
		var far := sqrt(dice.randf()) * wide
		var root := Vector3(cos(a) * far, 0, sin(a) * far)
		var way := dice.randf() * TAU
		var lean := Vector3(cos(way), 0, sin(way)) * dice.randf_range(0.06, 0.30)
		var side := Vector3(-sin(way), 0, cos(way)).rotated(Vector3.UP, dice.randf_range(-0.7, 0.7)) * thick * dice.randf_range(0.7, 1.3)
		var high := dice.randf_range(0.22, 0.62) if kind == 1 else dice.randf_range(0.07, 0.26)
		var ear := 1.0 if kind == 0 else 0.0
		if kind == 2:
			side *= 1.9
			lean *= 0.6
		if ear:
			high = dice.randf_range(0.62, 0.98)
			side *= 0.75
		var reach := clampf(high / 0.5, 0.32, 1.0)      # 짧은 잎은 바람에 덜 휘고 그늘에 있다
		var from := v.size()
		var tone := dice.randf()
		var face := side.cross(Vector3.UP).normalized() * 0.8 + Vector3.UP * 0.5
		for p in parts:
			var f := float(p) / parts
			var at := root + Vector3.UP * high * f + lean * f * f
			var w := 1.0 - 0.45 * f
			if ear and p == parts - 1 and p > 0:
				w = 2.3
			for s: float in [-1.0, 1.0]:
				v.append(at + side * s * w)
				n.append((face + side.normalized() * s * 0.4).normalized())
				c.append(Color(f * reach, tone, ear * smoothstep(0.45, 0.6, f)))
		v.append(root + Vector3.UP * high * (1.0 - 0.06 * lean.length()) + lean)
		n.append(face.normalized())
		c.append(Color(reach, tone, ear))
		for p in parts - 1:
			var i := from + p * 2
			t.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
		var last := from + (parts - 1) * 2
		t.append_array([last, last + 1, last + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = t
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree():
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
	elif _player.global_position.x > Wilds.WEST:
		for ring: Dictionary in _rings:
			ring.look.set_shader_parameter("walker", _player.global_position)
	var eye := camera.global_position
	var cell := Vector2i(floori(eye.x / CELL), floori(eye.z / CELL))
	if cell == _cell:
		return
	_cell = cell
	for i in _rings.size():
		_spread(_rings[i], cell, RINGS[i][0] * lerpf(0.6, 1.0, _grow), RINGS[i][1] * lerpf(0.6, 1.0, _grow) * (1.38 if i == 0 else 1.0))


## 이 둘레에 드는 칸마다 묶음을 하나씩 놓는다
func _spread(ring: Dictionary, cell: Vector2i, from: float, upto: float) -> void:
	var used := 0
	var most := ceili(upto / CELL) + 1
	for r in range(-most, most + 1):
		for c in range(-most, most + 1):
			var away := Vector2(c, r).length() * CELL
			if away > upto + CELL or away < from - CELL * 1.5:
				continue
			var corner := Vector3((cell.x + c) * CELL, 0, (cell.y + r) * CELL)
			if corner.x < Wilds.AREA.position.x or corner.z < Wilds.AREA.position.y or corner.x + CELL > Wilds.AREA.end.x or corner.z + CELL > Wilds.AREA.end.y:
				continue
			if used == ring.nodes.size():
				var fresh := MultiMeshInstance3D.new()
				fresh.multimesh = ring.many
				fresh.material_override = ring.look
				fresh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(fresh)
				ring.nodes.append(fresh)
			var node: MultiMeshInstance3D = ring.nodes[used]
			node.position = corner
			var middle := Wilds.height(corner.x + CELL * 0.5, corner.z + CELL * 0.5)
			node.custom_aabb = AABB(Vector3(-1, middle - 7.0, -1), Vector3(CELL + 2.0, 15.0, CELL + 2.0))
			node.visible = true
			used += 1
	for k in range(used, ring.nodes.size()):
		ring.nodes[k].visible = false
