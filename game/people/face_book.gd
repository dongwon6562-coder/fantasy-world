@tool
class_name FaceBook
extends RefCounted
## 표정 모양(blend shape)을 떼어, 점마다 움직이는 양만 그림 한 장에 옮겨 적는다. 셰이더 people/shaders/face.gdshaderinc가 읽는다.
## 엔진의 것은 모양마다 자리와 결을 통째로 갖고 있어 다섯 배쯤 크다. 모형을 가져올 때 system/honest_lod.gd가 부른다.

const WIDE := 1024                                       ## 그림의 폭. 셰이더의 1023, 10과 짝이다
const SLOTS: Array[StringName] = [&"face_a", &"face_b", &"face_c", &"face_d"]
const MOST := 16                                         ## 한 조각이 가질 수 있는 모양의 수
const KINDS: Array[String] = ["skin", "hair", "lash", "mouth"]      ## 이 그림을 읽을 줄 아는 재질
const CURVED: Array[String] = ["skin"]                   ## 결까지 적는 것. 나머지는 결이 달라져도 눈에 띄지 않는다
const LEAST := 0.0002                                    ## 이보다 덜 움직이는 모양은 적지 않는다(미터)

## 웃을 때 윗니가 보이고 아랫니는 입술에 가려지도록 옮기는 거리(미터). 본디 모형은 두 줄이 모두 입술보다 높이 있다
const TEETH := {"mouth__upper": Vector3(0, -0.0050, 0.0008), "mouth__lower": Vector3(0, -0.0095, -0.0024)}


static func press(scene: Node) -> void:
	_press(scene)
	for name: String in TEETH:
		var node: MeshInstance3D = scene.find_child(name, true, false)
		if node != null and node.mesh is ArrayMesh and node.mesh.get_blend_shape_count() == 0:
			node.mesh = _bare(node.mesh, TEETH[name])


static func _press(scene: Node) -> void:
	var whole := PackedByteArray()
	var parts: Array[MeshInstance3D] = []
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := node.mesh as ArrayMesh
		var kind := String(node.name).get_slice("_", 0)
		if mesh == null or kind not in KINDS or mesh.get_surface_count() != 1 or mesh.get_blend_shape_count() == 0 or mesh.get_blend_shape_count() > MOST:
			continue
		var plain := mesh.surface_get_arrays(0)
		var rows := ceili(plain[Mesh.ARRAY_VERTEX].size() / float(WIDE))
		var line := whole.size() / (WIDE * 4)
		var names := PackedStringArray()
		var shapes := mesh.surface_get_blend_shape_arrays(0)
		var relative := mesh.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
		for i in shapes.size():
			var moved := _gaps(shapes[i][Mesh.ARRAY_VERTEX], plain[Mesh.ARRAY_VERTEX], relative)
			if _farthest(moved) < LEAST:
				continue
			names.append(mesh.get_blend_shape_name(i))
			whole.append_array(_page(moved, rows))
			if kind in CURVED:
				whole.append_array(_page(_gaps(shapes[i][Mesh.ARRAY_NORMAL], plain[Mesh.ARRAY_NORMAL], relative), rows))
		node.mesh = _bare(mesh)
		if not names.is_empty():
			node.set_meta("face", {page = Vector4(line, rows, names.size(), 2 if kind in CURVED else 1), names = names})
			parts.append(node)
	if parts.is_empty():
		return
	var book := ImageTexture.create_from_image(Image.create_from_data(WIDE, whole.size() / (WIDE * 4), false, Image.FORMAT_RGBA8, whole))
	for node in parts:
		node.set_meta("face_tex", book)


## 조각에 표정을 짓게 한다. values에 없는 모양은 rest에서 찾는다
static func show(node: MeshInstance3D, values: Dictionary, rest: Dictionary, turn: Quaternion) -> void:
	var much := PackedFloat32Array()
	much.resize(MOST)
	var names: PackedStringArray = node.get_meta("face").names
	for i in names.size():
		much[i] = values[names[i]] if values.has(names[i]) else rest.get(names[i], 0.0)
	for i in ceili(names.size() / 4.0):
		node.set_instance_shader_parameter(SLOTS[i], Vector4(much[i * 4], much[i * 4 + 1], much[i * 4 + 2], much[i * 4 + 3]))
	node.set_instance_shader_parameter(&"face_turn", Vector4(turn.x, turn.y, turn.z, turn.w))


static func _gaps(to: PackedVector3Array, from: PackedVector3Array, relative: bool) -> PackedVector3Array:
	if not relative:
		for k in to.size():
			to[k] -= from[k]
	return to


static func _farthest(ways: PackedVector3Array) -> float:
	var most := 0.0
	for way in ways:
		most = maxf(most, maxf(absf(way.x), maxf(absf(way.y), absf(way.z))))
	return most


## 한 쪽을 적는다. 눈금은 가장 많이 움직이는 점에 맞추고, 눈금의 크기는 알파에 적는다
static func _page(ways: PackedVector3Array, rows: int) -> PackedByteArray:
	var mark := clampi(ceili(log(maxf(_farthest(ways), 0.00004)) / log(2.0) * 16.0) + 240, 0, 255)
	var size := pow(2.0, (mark - 240) / 16.0)
	var page := PackedByteArray()
	page.resize(rows * WIDE * 4)
	for k in ways.size():
		for axis in 3:
			page[k * 4 + axis] = clampi(roundi(ways[k][axis] / size * 127.0) + 128, 1, 255)
		page[k * 4 + 3] = mark
	return page


## 표정 모양을 뺀 같은 모형. 멀 때 바꿔 그리는 모양도 그대로 옮긴다
## shift만큼 통째로 옮길 수도 있다
static func _bare(mesh: ArrayMesh, shift := Vector3.ZERO) -> ArrayMesh:
	var made := ArrayMesh.new()
	made.resource_name = mesh.resource_name
	for i in mesh.get_surface_count():
		var levels := {}
		var raw := RenderingServer.mesh_get_surface(mesh.get_rid(), i)
		var wide: bool = raw.index_count > 0 and raw.index_data.size() / raw.index_count == 4
		for level: Dictionary in raw.get("lods", []):
			var bytes: PackedByteArray = level.index_data
			var order := PackedInt32Array()
			if wide:
				order = bytes.to_int32_array()
			else:
				order.resize(bytes.size() / 2)
				for k in order.size():
					order[k] = bytes.decode_u16(k * 2)
			levels[level.edge_length] = order
		var flags := mesh.surface_get_format(i) & ~((1 << Mesh.ARRAY_MAX) - 1)
		var arrays := mesh.surface_get_arrays(i)
		if shift:
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for k in points.size():
				points[k] += shift
			arrays[Mesh.ARRAY_VERTEX] = points
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels, flags)
		made.surface_set_name(i, mesh.surface_get_name(i))
		made.surface_set_material(i, mesh.surface_get_material(i))
	return made
