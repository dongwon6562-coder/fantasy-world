@tool
extends EditorScenePostImport
## 모형을 가져올 때, 멀어지면 바꿔 그릴 간단한 모양들을 다시 만든다. 모형의 .import 파일에 이 스크립트가 적혀 있다.
##
## 엔진이 만든 것은 모서리의 결(법선)이 달라지는 것까지 어긋남으로 세어, 각진 나무 기둥은 실제로 2cm 어긋나는 모양을 27cm 어긋난다고 적는다.
## 그러면 수십 미터 밖에서도 가장 자세한 모양을 그린다. 여기서는 실제로 어긋나는 거리만 재서 적는다.

const LeanMesh := preload("res://system/lean_mesh.gd")
const FaceBook := preload("res://people/face_book.gd")
const STEPS: Array[float] = [0.0005, 0.001, 0.002, 0.004, 0.008, 0.015, 0.03, 0.06, 0.12, 0.25, 0.5]     ## 어긋나도 되는 거리(미터)
const CARE := 1.3            ## 결이 달라지는 몫으로 조금 넉넉히 적는다
const LAYERED := 4.0         ## 겹쳐 입은 옷은 조금만 어긋나도 속옷이 비집고 나와 더 넉넉히 적는다
const FACE: Array[String] = ["skin_head", "eye", "cornea", "lash", "mouth", "hair__brow"]     ## 표정이 있는 곳은 엔진이 조심스레 고른 모양을 그대로 쓴다
const WORTH := 0.85          ## 앞 단계보다 이만큼은 줄어야 남긴다
const LEAST := 60            ## 삼각형이 이보다 적은 것은 그대로 둔다
const FLAT: Array[String] = ["timber", "plank"]     ## 넓고 반듯한 면으로 된 것
const PATTERNED: Array[String] = ["linen"]          ## 정점 색으로 무늬를 넣어, 간단히 하면 무늬가 번지는 것. 간단히 하지 않는다
const STRAIGHT := 0.97       ## 면과 결이 이보다 나란하면 그대로 쓴다
const FEWEST := 12           ## 아무리 멀어도 이만큼은 남긴다


func _post_import(scene: Node) -> Object:
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var kind := String(node.name).get_slice("__", 0)
		if kind not in PATTERNED and String(node.name) not in FACE and kind not in FACE:
			node.mesh = again(node.mesh, kind in FLAT, LAYERED if kind in ["cloth", "leather"] else CARE)
	FaceBook.press(scene)
	LeanMesh.dress(scene)          # 표정을 적은 다음에. 점의 번호가 바뀌기 때문이다
	return scene


## 같은 모형에 간단한 모양만 새로 단다. art/light/light.gd도 쓴다
static func again(mesh: ArrayMesh, flat := false, care := CARE) -> ArrayMesh:
	var made := ArrayMesh.new()
	made.resource_name = mesh.resource_name
	made.blend_shape_mode = mesh.blend_shape_mode
	for i in mesh.get_blend_shape_count():
		made.add_blend_shape(mesh.get_blend_shape_name(i))
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var lit := flat and arrays[Mesh.ARRAY_NORMAL] != null     # 그림자만 드리우는 모형에는 결이 없다
		var flags := mesh.surface_get_format(i) & ~((1 << Mesh.ARRAY_MAX) - 1)
		var levels := _levels(arrays, mesh.get_aabb().get_longest_axis_size(), 0.6 if lit else WORTH, care)
		if lit:
			for gap: float in levels:
				levels[gap] = _flatten(arrays, levels[gap])
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, mesh.surface_get_blend_shape_arrays(i), levels, flags)
		made.surface_set_name(i, mesh.surface_get_name(i))
		made.surface_set_material(i, mesh.surface_get_material(i))
	return made


static func _levels(arrays: Array, size: float, worth: float, care: float) -> Dictionary:
	var levels := {}
	var last: int = arrays[Mesh.ARRAY_INDEX].size()
	if last < LEAST * 3 or size <= 0.0:
		return levels
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	for step in STEPS:
		var order := tool.generate_lod(step / size, FEWEST * 3)
		if order.size() >= 3 and order.size() < last * worth:
			levels[step * care] = order
			last = order.size()
	return levels


## 모서리를 깎은 면이 사라지면 남은 넓은 면이 그 면의 비스듬한 결을 물려받아, 그늘진 기둥이 햇빛을 받은 듯 밝아진다.
## 결이 면과 어긋나는 점은 바른 결을 가진 새 점으로 바꾼다. 새 점은 arrays의 끝에 붙는다
static func _flatten(arrays: Array, order: PackedInt32Array) -> PackedInt32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ways: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var fresh := {}
	var copied := PackedInt32Array()
	var normals := PackedVector3Array()
	var found := order.duplicate()
	for i in range(0, order.size(), 3):
		var face := (points[order[i + 2]] - points[order[i]]).cross(points[order[i + 1]] - points[order[i]]).normalized()
		if face == Vector3.ZERO:
			continue
		for k in 3:
			var at := order[i + k]
			if ways[at].dot(face) > STRAIGHT:
				continue
			var key := Vector4i(at, roundi(face.x * 8.0), roundi(face.y * 8.0), roundi(face.z * 8.0))
			if not fresh.has(key):
				fresh[key] = points.size() + copied.size()
				copied.append(at)
				normals.append(face)
			found[i + k] = fresh[key]
	var total := points.size()
	for kind in Mesh.ARRAY_INDEX:
		if arrays[kind] == null or arrays[kind].is_empty():
			continue
		var values: Variant = arrays[kind]
		var each: int = values.size() / total
		values.resize((total + copied.size()) * each)
		for i in copied.size():
			for k in each:
				values[(total + i) * each + k] = values[copied[i] * each + k]
			if kind == Mesh.ARRAY_NORMAL:
				values[total + i] = normals[i]
			elif kind == Mesh.ARRAY_TANGENT:
				var from := (total + i) * 4
				var along := Vector3(values[from], values[from + 1], values[from + 2])
				along = along - normals[i] * normals[i].dot(along)
				along = along.normalized() if along.length() > 0.01 else normals[i].cross(Vector3(0.36, 0.48, 0.8)).normalized()
				for k in 3:
					values[from + k] = along[k]
		arrays[kind] = values
	return found
