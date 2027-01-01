class_name CountryTiles
extends Node3D
## 나라 전체를 덮는 땅 조각. 조각은 언제나 32 x 32칸이고, 가까우면 폭을 줄이고 멀면 늘린다. 나라가 아무리 넓어도 조각은 백 개 안팎이다.

const LEAST := 64.0              ## 가장 작은 조각의 폭(m). 2m 격자가 된다
const N := 32
const NEAR := 1.7                ## 조각의 폭에 이만큼 곱한 거리보다 가까우면 넷으로 나눈다
const MOVE := 8.0

var _area: Rect2
var _look: Material
var _root := LEAST
var _mesh: ArrayMesh
var _shown := {}
var _spare: Array[MeshInstance3D] = []
var _eye := Vector2.INF
var _least := LEAST
var _near := NEAR


func _init(area: Rect2, look: Material) -> void:
	_area = area
	_look = look
	while _root < 4096.0:
		_root *= 2.0
	_mesh = _grid()


## 마을과 도시 안에서는 나라의 땅이 집들 너머로만 보인다. 조각을 덜 잘게 나눈다
func ease(on: bool) -> void:
	var least := LEAST * 2.0 if on else LEAST
	if least != _least:
		_least = least
		_near = 1.2 if on else NEAR
		_eye = Vector2.INF


func count() -> int:
	return _shown.size()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree():
		return
	var eye := Vector2(camera.global_position.x, camera.global_position.z)
	if eye.distance_to(_eye) < MOVE:
		return
	_eye = eye
	var wanted := {}
	for r in ceili(_area.size.y / _root):
		for c in ceili(_area.size.x / _root):
			_choose(_area.position + Vector2(c, r) * _root, _root, wanted)
	for key: Vector3 in _shown.keys():
		if not wanted.has(key):
			_shown[key].visible = false
			_spare.append(_shown[key])
			_shown.erase(key)
	for key: Vector3 in wanted:
		if not _shown.has(key):
			_shown[key] = _place(key)


func _choose(at: Vector2, wide: float, wanted: Dictionary) -> void:
	if at.x >= _area.end.x or at.y >= _area.end.y:
		return
	if wide > _least and _eye.distance_to(_eye.clamp(at, at + Vector2(wide, wide))) < wide * _near:
		for k in 4:
			_choose(at + Vector2(k & 1, k >> 1) * wide * 0.5, wide * 0.5, wanted)
		return
	if not Wilds.AREA.encloses(Rect2(at, Vector2(wide, wide))):          # 벌판은 제 땅을 그린다
		wanted[Vector3(at.x, at.y, wide)] = true


func _place(key: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D
	if _spare.is_empty():
		node = MeshInstance3D.new()
		node.mesh = _mesh
		node.material_override = _look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-0.5, -90, -0.5), Vector3(1, 860, 1))
		add_child(node)
	else:
		node = _spare.pop_back()
		node.visible = true
	node.position = Vector3(key.x + key.z * 0.5, 0, key.y + key.z * 0.5)
	node.scale = Vector3(key.z, 1, key.z)
	return node


static func _grid() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var t := PackedInt32Array()
	for r in N + 1:
		for c in N + 1:
			v.append(Vector3(float(c) / N - 0.5, 0, float(r) / N - 0.5))
			uv.append(Vector2.ZERO)
	for r in N:
		for c in N:
			var i := r * (N + 1) + c
			t.append_array([i, i + 1, i + N + 2, i, i + N + 2, i + N + 1])
	var rim := PackedInt32Array()
	for k in N:
		rim.append(k)
	for k in N:
		rim.append(k * (N + 1) + N)
	for k in N:
		rim.append(N * (N + 1) + N - k)
	for k in N:
		rim.append((N - k) * (N + 1))
	var from := v.size()
	for i in rim:
		v.append(v[i])
		uv.append(Vector2(0, 1))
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
