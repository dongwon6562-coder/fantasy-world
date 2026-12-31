class_name LandTiles
extends Node3D
## 넓은 땅을 거리에 맞는 크기의 조각으로 덮는다. 가까운 곳은 작고 촘촘하게, 먼 곳은 크고 성기게 놓으므로
## 땅이 아무리 넓어도 조각의 수가 거의 늘지 않는다. 격자는 평평하고, 재질의 셰이더가 높이만큼 들어 올린다.

const LEAST := 40                ## 가장 작은 조각의 폭(m)
const MOVE := 5.0                ## 이만큼 움직일 때마다 다시 고른다
const SKIRT := 0.3

## 격자의 간격(m)과 그것을 쓰는 거리
var steps := [1, 2, 4, 8]
var upto := [48.0, 110.0, 230.0, INF]

var _area: Rect2
var _look: Material
var _biggest := LEAST
var _low := {}                   # 가장 작은 조각마다의 낮은 곳과 높은 곳
var _grids := {}                 # [폭, 간격]: 격자
var _shown := {}                 # 자리: 조각
var _spare: Array[MeshInstance3D] = []
var _eye := Vector3.INF


func _init(area: Rect2, heights: Image, look: Material) -> void:
	_area = area
	_look = look
	while _biggest < maxf(area.size.x, area.size.y) and _biggest < LEAST * 16:
		_biggest *= 2
	for r in ceili(area.size.y / LEAST):          # 땅의 끝이 조각에 딱 맞지 않으면 마지막 조각은 조금 넘쳐도 둔다(셰이더가 끝의 높이를 이어 쓴다)
		for c in ceili(area.size.x / LEAST):
			var low := INF
			var high := -INF
			for z in range(r * LEAST, (r + 1) * LEAST + 1, 4):
				for x in range(c * LEAST, (c + 1) * LEAST + 1, 4):
					var y := heights.get_pixel(mini(x, heights.get_width() - 1), mini(z, heights.get_height() - 1)).r
					low = minf(low, y)
					high = maxf(high, y)
			_low[Vector2i(c, r)] = Vector2(low, high)


func count() -> int:
	return _shown.size()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree():
		return
	var eye := camera.global_position
	if Vector2(eye.x - _eye.x, eye.z - _eye.z).length() < MOVE:
		return
	_eye = eye
	var wanted := {}
	for z in range(0, int(_area.size.y), _biggest):
		for x in range(0, int(_area.size.x), _biggest):
			_choose(x, z, _biggest, wanted)
	for key: Vector4i in _shown.keys():
		if not wanted.has(key):
			_shown[key].visible = false
			_spare.append(_shown[key])
			_shown.erase(key)
	for key: Vector4i in wanted:
		if not _shown.has(key):
			_shown[key] = _place(key)


## 이 자리를 조각 하나로 덮을지, 넷으로 나눌지 정한다. 땅의 끝에 걸친 것은 나눈다
func _choose(x: int, z: int, wide: int, wanted: Dictionary) -> void:
	if x >= int(_area.size.x) or z >= int(_area.size.y):
		return
	var box := Rect2(_area.position + Vector2(x, z), Vector2(wide, wide))
	var eye := Vector2(_eye.x, _eye.z)
	var away := eye.distance_to(eye.clamp(box.position, box.end))
	var level := 0
	while level < steps.size() - 1 and away > upto[level]:
		level += 1
	if wide > LEAST and (wide > LEAST * steps[level] or x + wide > int(_area.size.x) or z + wide > int(_area.size.y)):
		var half := wide / 2
		for k in 4:
			_choose(x + half * (k & 1), z + half * (k >> 1), half, wanted)
		return
	wanted[Vector4i(x, z, wide, steps[level])] = true


func _place(key: Vector4i) -> MeshInstance3D:
	var node: MeshInstance3D
	if _spare.is_empty():
		node = MeshInstance3D.new()
		node.material_override = _look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	else:
		node = _spare.pop_back()
		node.visible = true
	var grid := Vector2i(key.z, key.w)
	if not _grids.has(grid):
		_grids[grid] = _grid(key.z, key.w)
	node.mesh = _grids[grid]
	var half := key.z * 0.5
	node.position = Vector3(_area.position.x + key.x + half, 0, _area.position.y + key.y + half)
	var low := INF
	var high := -INF
	for r in key.z / LEAST:
		for c in key.z / LEAST:
			var ends: Vector2 = _low[Vector2i(key.x / LEAST + c, key.y / LEAST + r)]
			low = minf(low, ends.x)
			high = maxf(high, ends.y)
	node.custom_aabb = AABB(Vector3(-half, low - 4.0, -half), Vector3(key.z, high - low + 6.0, key.z))
	return node


## 한 조각의 격자. 가장자리에는 아래로 늘어뜨린 치마를 두른다
static func _grid(wide: int, step: int) -> ArrayMesh:
	var n := wide / step
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var t := PackedInt32Array()
	for r in n + 1:
		for c in n + 1:
			v.append(Vector3(c * step - wide * 0.5, 0, r * step - wide * 0.5))
			uv.append(Vector2.ZERO)
	for r in n:
		for c in n:
			var i := r * (n + 1) + c
			t.append_array([i, i + 1, i + n + 2, i, i + n + 2, i + n + 1] if (r + c) % 2 == 0 else [i, i + 1, i + n + 1, i + 1, i + n + 2, i + n + 1])
	var rim := PackedInt32Array()
	for c in n:
		rim.append(c)
	for r in n:
		rim.append(r * (n + 1) + n)
	for c in n:
		rim.append(n * (n + 1) + n - c)
	for r in n:
		rim.append((n - r) * (n + 1))
	var from := v.size()
	for i in rim:
		v.append(v[i])
		uv.append(Vector2(0.35 * step + SKIRT, 1.0))
	for k in rim.size():
		var j := (k + 1) % rim.size()
		t.append_array([rim[k], from + k, rim[j], rim[j], from + k, from + j])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = t
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
