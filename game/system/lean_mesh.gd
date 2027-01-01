@tool
extends EditorScenePostImport
## 모형을 가져올 때, 보이는 모습은 그대로 두고 담는 크기만 줄인다. .import 파일의 import_script/path에 적혀 있거나 honest_lod.gd가 부른다.
##
## 1. 점을 삼각형이 쓰는 차례로 다시 세운다. 차례를 적은 수가 비슷한 값끼리 이어져 잘 압축되고, 그릴 때도 가까운 점끼리 읽는다.
## 2. 눌러 담은 점은 자리를 0.4mm, 결을 반 도 아래에서 잘라 쓸모없이 자세한 끝자리를 없앤다.
## 3. 앞 단계와 삼각형 수가 비슷한 간단한 모양(LOD)은 뺀다. 엔진은 더 자세한 앞 단계를 대신 쓴다.

const FINE := 0.0008         ## 자리의 눈금(미터). 어긋남은 이것의 절반이다
const WORTH := 0.62          ## 앞 단계보다 이만큼은 줄어야 남긴다
const PACKED := RenderingServer.ARRAY_FLAG_COMPRESS_ATTRIBUTES


func _post_import(scene: Node) -> Object:
	dress(scene)
	return scene


static func dress(scene: Node) -> void:
	var done := {}
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := node.mesh as ArrayMesh
		if mesh == null or mesh.get_blend_shape_count() > 0:
			continue
		if String(node.name).contains("solid"):          # 부딪히는 모양이 된다. 0.4mm만 어긋나도 계단에서 걸린다
			mesh.shadow_mesh = null
			continue
		if not done.has(mesh):
			done[mesh] = tidy(mesh, node.has_meta("face"))
		node.mesh = done[mesh]


## keep: 셰이더가 점의 번호를 읽는 조각(표정)은 점의 차례를 바꾸지 않는다
static func tidy(mesh: ArrayMesh, keep := false) -> ArrayMesh:
	var parts: Array = mesh.get("_surfaces")
	for part: Dictionary in parts:
		if part.primitive != Mesh.PRIMITIVE_TRIANGLES or not part.has("index_data") or part.index_count == 0:
			continue
		_fewer(part)
		if part.format & PACKED and part.format & Mesh.ARRAY_FORMAT_NORMAL:
			_coarser(part)
		elif part.format & Mesh.ARRAY_FORMAT_NORMAL and not part.format & PACKED and not part.format & Mesh.ARRAY_FLAG_USE_2D_VERTICES and not keep:
			_coarser_body(part)
		if not keep:
			_reorder(part)
	mesh.clear_surfaces()
	mesh.set("_surfaces", parts)
	mesh.shadow_mesh = null
	return mesh


static func _fewer(part: Dictionary) -> void:
	if not part.has("lods"):
		return
	var lods: Array = part.lods
	var left := []
	var last: int = part.index_data.size()
	for i in range(0, lods.size(), 2):
		if lods[i + 1].size() < last * WORTH:
			left.append_array([lods[i], lods[i + 1]])
			last = lods[i + 1].size()
	if left.is_empty():
		part.erase("lods")
	else:
		part.lods = left


static func _coarser(part: Dictionary) -> void:
	var words: PackedInt32Array = part.vertex_data.to_int32_array()
	var count: int = part.vertex_count
	var size: Vector3 = part.aabb.size
	var cut := PackedInt32Array([0, 0, 0])
	for axis in 3:
		while cut[axis] < 8 and size[axis] / 65535.0 * (2 << cut[axis]) <= FINE:
			cut[axis] += 1
	var low := ~(((1 << cut[0]) - 1) | (((1 << cut[1]) - 1) << 16))
	var mid := ((1 << cut[0]) >> 1) | (((1 << cut[1]) >> 1) << 16)
	# 셋째 자리와 결의 각도. 각도는 가운데(32768)의 어느 쪽인지가 뜻이 있어, 반올림하지 않고 칸의 가운데로 옮긴다
	var low_b := ~(((1 << cut[2]) - 1) | (63 << 16))
	var mid_b := ((1 << cut[2]) >> 1) | (32 << 16)
	for i in count:
		words[i * 2] = (words[i * 2] & low) | mid
		words[i * 2 + 1] = (words[i * 2 + 1] & low_b) | mid_b
	for i in range(count * 2, words.size()):
		words[i] = (words[i] & ~0x003F003F) | 0x00200020
	part.vertex_data = words.to_byte_array()


## 뼈로 움직이는 모형과 아주 큰 모형은 눌러 담지 못해 소수로 적혀 있다. 0.25mm 눈금에 맞추면 뒤쪽 자리가 모두 0이 되어 잘 압축된다
static func _coarser_body(part: Dictionary) -> void:
	var count: int = part.vertex_count
	var spots: PackedFloat32Array = part.vertex_data.slice(0, count * 12).to_float32_array()
	for i in spots.size():
		spots[i] = roundf(spots[i] * 4096.0) / 4096.0
	var ways: PackedInt32Array = part.vertex_data.slice(count * 12).to_int32_array()
	for i in ways.size():
		ways[i] = (ways[i] & ~0x003F003F) | 0x00200020
	part.vertex_data = spots.to_byte_array() + ways.to_byte_array()


static func _reorder(part: Dictionary) -> void:
	var count: int = part.vertex_count
	var order := _read(part.index_data, count)
	var place := PackedInt32Array()
	place.resize(count)
	place.fill(-1)
	var from := PackedInt32Array()
	from.resize(count)
	var next := 0
	for i in order.size():
		var at := order[i]
		if place[at] < 0:
			place[at] = next
			from[next] = at
			next += 1
		order[i] = place[at]
	for at in count:          # 간단한 모양만 쓰는 점은 뒤에 붙인다
		if place[at] < 0:
			place[at] = next
			from[next] = at
			next += 1
	part.index_data = _write(order, count)
	if part.has("lods"):
		for k in range(1, part.lods.size(), 2):
			var rough := _read(part.lods[k], count)
			for i in rough.size():
				rough[i] = place[rough[i]]
			part.lods[k] = _write(rough, count)
	var first := 2 if part.format & PACKED else 3
	if part.format & Mesh.ARRAY_FLAG_USE_2D_VERTICES:
		first = 2
	part.vertex_data = _move(part.vertex_data, from, [first, part.vertex_data.size() / 4 / count - first])
	for name: String in ["attribute_data", "skin_data"]:
		if part.has(name) and not part[name].is_empty():
			part[name] = _move(part[name], from, [part[name].size() / 4 / count])


static func _move(data: PackedByteArray, from: PackedInt32Array, blocks: Array) -> PackedByteArray:
	var old := data.to_int32_array()
	var new := PackedInt32Array()
	new.resize(old.size())
	var base := 0
	for wide: int in blocks:
		for k in wide:
			for i in from.size():
				new[base + i * wide + k] = old[base + from[i] * wide + k]
		base += wide * from.size()
	return new.to_byte_array()


static func _read(data: PackedByteArray, count: int) -> PackedInt32Array:
	if count > 65536:
		return data.to_int32_array()
	var out := PackedInt32Array()
	out.resize(data.size() / 2)
	for i in out.size():
		out[i] = data.decode_u16(i * 2)
	return out


static func _write(order: PackedInt32Array, count: int) -> PackedByteArray:
	if count > 65536:
		return order.to_byte_array()
	var out := PackedByteArray()
	out.resize(order.size() * 2)
	for i in order.size():
		out.encode_u16(i * 2, order[i])
	return out
