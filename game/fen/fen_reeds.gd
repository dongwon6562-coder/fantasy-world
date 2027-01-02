class_name FenReeds
extends Node3D
## 안개 갈대밭의 갈대. 보는 사람 둘레의 칸마다 포기 묶음을 옮겨 놓는다(WildGrass와 같은 방식). 멀수록 성기고 굵은 포기가 선다.

const BOX := Rect2(-2982, 1598, 1684, 1824)      ## reeds.png가 덮는 네모
const RINGS := [[0.0, 9.0], [9.0, 26.0], [26.0, 74.0], [74.0, 280.0]]
const CELLS := [4.0, 8.0, 16.0, 40.0]
const SPACE := [0.62, 0.86, 1.6, 3.35]
## 포기마다 [이삭 달린 줄기, 부들, 잎]의 수, 마디, 퍼진 너비, 잎의 반폭
const TUFTS := [[[4, 1, 15], 4, 0.40, 0.0085], [[3, 1, 9], 3, 0.52, 0.0135], [[3, 1, 9], 2, 0.95, 0.030], [[4, 0, 9], 1, 1.95, 0.085]]

static var map: Image
static var flat: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]          ## 큰 짐승이 눕힌 자리

var _rings := []
var _grow := 1.0
var _player: Node3D
var _near := false


func _ready() -> void:
	name = "FenReeds"
	add_to_group("quality")
	visible = false


func _raise() -> void:
	if map == null:
		map = (load("res://fen/reeds.png") as Texture2D).get_image()
		if map.is_compressed():
			map.decompress()
	for i in RINGS.size():
		var look := ShaderMaterial.new()
		look.shader = load("res://fen/reeds.gdshader")
		Country.here.dress(look)
		look.set_shader_parameter("reed_tex", load("res://fen/reeds.png"))
		look.set_shader_parameter("reed_box", Vector4(BOX.position.x, BOX.position.y, BOX.size.x, BOX.size.y))
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = _tuft.callv(TUFTS[i])
		var side := roundi(CELLS[i] / SPACE[i])
		many.instance_count = side * side
		var order := range(side * side)
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		for k in range(order.size() - 1, 0, -1):
			var j := dice.randi_range(0, k)
			var kept: int = order[k]
			order[k] = order[j]
			order[j] = kept
		for k in order.size():
			many.set_instance_transform(k, Transform3D(Basis(), Vector3((order[k] % side + 0.5) * CELLS[i] / side, 0, (order[k] / side + 0.5) * CELLS[i] / side)))
		_rings.append({nodes = [], look = look, many = many, cell = Vector2i(9999, 9999)})
	set_quality(Quality.LEVELS[Quality.level])


func set_quality(now: Dictionary) -> void:
	_grow = now.grass
	for i in _rings.size():
		var ring: Dictionary = _rings[i]
		ring.many.visible_instance_count = int(ring.many.instance_count * clampf(0.5 + 0.5 * _grow, 0.35, 1.0))
		ring.look.set_shader_parameter("from", RINGS[i][0] * _far())
		ring.look.set_shader_parameter("reach", RINGS[i][1] * _far())
		ring.look.set_shader_parameter("last", 1.0 if i == _rings.size() - 1 else 0.0)
		ring.cell = Vector2i(9999, 9999)


func _far() -> float:
	return lerpf(0.62, 1.0, _grow)


## 한 포기. 줄기는 곧고 끝에 이삭이나 부들이 달리며, 잎은 중간에서 휘어 늘어진다
func _tuft(many: Array, most: int, wide: float, thick: float) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 23
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var t := PackedInt32Array()
	for b: int in many[0] + many[1] + many[2]:
		var kind := 0 if b < many[0] else 1 if b < many[0] + many[1] else 2
		var a := dice.randf() * TAU
		var far := sqrt(dice.randf()) * wide
		var root := Vector3(cos(a) * far, 0, sin(a) * far)
		var way := dice.randf() * TAU
		var lean := Vector3(cos(way), 0, sin(way)) * (dice.randf_range(0.05, 0.26) if kind < 2 else dice.randf_range(0.20, 0.62))
		var side := Vector3(-sin(way), 0, cos(way)).rotated(Vector3.UP, dice.randf_range(-0.6, 0.6)) * thick * dice.randf_range(0.8, 1.25)
		var high: float = [dice.randf_range(2.15, 2.85), dice.randf_range(1.75, 2.25), dice.randf_range(1.1, 2.2)][kind]
		var tone := dice.randf()
		var face := (side.cross(Vector3.UP).normalized() * 0.85 + Vector3.UP * 0.4).normalized()
		# [높이, 너비, 끝의 것]
		var shape: Array
		if most == 1:
			shape = [[0.0, 1.0, 0.0], [0.72, 0.9, 0.5 if kind == 0 else 0.0]]
		elif kind == 0:
			shape = [[0.0, 0.55, 0.0], [0.80, 0.42, 0.0], [0.88, 0.5, 0.5]] if most > 2 else [[0.0, 0.6, 0.0], [0.80, 0.5, 0.2], [0.88, 1.7, 0.5]]
		elif kind == 1:
			shape = [[0.0, 0.5, 0.0], [0.80, 0.42, 0.0], [0.805, 1.5, 1.0], [0.925, 1.5, 1.0], [0.93, 0.3, 0.0]]
		else:
			shape = [[0.0, 1.0, 0.0], [0.34, 1.1, 0.0], [0.68, 0.9, 0.0]] if most > 2 else [[0.0, 1.0, 0.0], [0.55, 1.0, 0.0]]
		var from := v.size()
		for p: Array in shape:
			var f: float = p[0]
			var at := root + Vector3.UP * high * (f - (0.16 * f * f * f if kind == 2 else 0.0)) + lean * f * f
			for s: float in [-1.0, 1.0]:
				v.append(at + side * s * p[1])
				n.append((face + side.normalized() * s * 0.4).normalized())
				c.append(Color(minf(f * high / 2.5, 1.0), tone, p[2]))
		v.append(root + Vector3.UP * high * (0.84 if kind == 2 else 1.0) + lean)
		n.append(face)
		c.append(Color(minf(high / 2.5, 1.0), tone, 0.5 if kind == 0 else 0.0))
		for p in shape.size() - 1:
			var i := from + p * 2
			t.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
		var last := from + (shape.size() - 1) * 2
		t.append_array([last, last + 1, last + 2])
		if kind == 0 and most > 2:          # 이삭: 줄기 끝에서 한쪽으로 늘어지는 가는 술
			var droop := lean.normalized() * 0.5 + Vector3(0.3, 0, 0.12)
			for k in (22 if most > 3 else 9):
				var f := lerpf(0.80, 1.0, (k + dice.randf()) / (22.0 if most > 3 else 9.0))
				var at := root + Vector3.UP * high * f + lean * f * f
				var out := Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * 0.5 + droop
				var long := lerpf(0.26, 0.10, (f - 0.80) / 0.20) * dice.randf_range(0.8, 1.2)
				var end := at + out * long * 0.55 + Vector3.UP * long * (0.75 - 0.3 * absf(out.x))
				var half := out.cross(Vector3.UP).normalized() * thick * (0.5 if most > 3 else 1.1)
				var i := v.size()
				v.append_array([at, at.lerp(end, 0.55) + half, at.lerp(end, 0.55) - half, end - Vector3.UP * long * 0.22])
				for q in 4:
					n.append(face)
					c.append(Color(minf(f * high / 2.5, 1.0), fposmod(tone + k * 0.13, 1.0), 0.5))
				t.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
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
	if camera == null or Country.here == null:
		return
	var eye := camera.global_position
	var near := BOX.grow(290.0).has_point(Vector2(eye.x, eye.z))
	if near != _near:
		_near = near
		visible = near
	if not near:
		return
	if _rings.is_empty():
		_raise()
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
	for i in _rings.size():
		var ring: Dictionary = _rings[i]
		if i < 3:
			if _player:
				ring.look.set_shader_parameter("walker", _player.global_position)
			ring.look.set_shader_parameter("flat_", flat)
		var cell := Vector2i(floori(eye.x / CELLS[i]), floori(eye.z / CELLS[i]))
		if cell != ring.cell:
			ring.cell = cell
			_spread(ring, cell, CELLS[i], RINGS[i][0] * _far(), RINGS[i][1] * _far())


## 이 자리의 갈대가 우거진 정도(0~1)
static func thick_at(x: float, z: float) -> float:
	if map == null or not BOX.has_point(Vector2(x, z)):
		return 0.0
	return map.get_pixel(clampi(int((x - BOX.position.x) / 4.0), 0, map.get_width() - 1), clampi(int((z - BOX.position.y) / 4.0), 0, map.get_height() - 1)).r


func _grows(corner: Vector2, wide: float) -> bool:
	var a := Vector2i(((corner - BOX.position) / 4.0).floor()) - Vector2i.ONE
	var b := Vector2i(((corner + Vector2(wide, wide) - BOX.position) / 4.0).floor()) + Vector2i.ONE
	for r in range(maxi(a.y, 0), mini(b.y + 1, map.get_height())):
		for c in range(maxi(a.x, 0), mini(b.x + 1, map.get_width())):
			if map.get_pixel(c, r).r8 > 60:
				return true
	return false


func _spread(ring: Dictionary, cell: Vector2i, wide: float, from: float, upto: float) -> void:
	var used := 0
	var most := ceili(upto / wide) + 1
	for r in range(-most, most + 1):
		for c in range(-most, most + 1):
			var away := Vector2(c, r).length() * wide
			if away > upto + wide * 1.42 + 1.0 or away < from - wide * 1.42 - 1.0:
				continue
			var corner := Vector2((cell.x + c) * wide, (cell.y + r) * wide)
			if not _grows(corner, wide):
				continue
			if used == ring.nodes.size():
				var fresh := MultiMeshInstance3D.new()
				fresh.multimesh = ring.many
				fresh.material_override = ring.look
				fresh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(fresh)
				ring.nodes.append(fresh)
			var node: MultiMeshInstance3D = ring.nodes[used]
			node.position = Vector3(corner.x, 0, corner.y)
			var middle := Country.height(corner.x + wide * 0.5, corner.y + wide * 0.5)
			node.custom_aabb = AABB(Vector3(-2, middle - 5.0, -2), Vector3(wide + 4.0, 13.0, wide + 4.0))
			node.visible = true
			used += 1
	for k in range(used, ring.nodes.size()):
		ring.nodes[k].visible = false
