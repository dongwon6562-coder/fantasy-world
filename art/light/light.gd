extends SceneTree
## 그리는 양을 줄이는 가벼운 모형을 만든다. 모형이 바뀌면 다시 돌린다(순서는 art/light/README.md).
## 사용: godot --headless --path game -s ../art/light/light.gd -- baker neighbor ...
##
## 사람마다 멀리서 대신 그리는 부품과, 그림자만 드리우는 한 덩어리를 만든다. 배경의 그림자는 shade.py가 만든다.

const PEOPLE := "res://people/models/"
## 부품마다 모양이 어긋나도 되는 거리(미터): [멀리서 그릴 때, 그림자]
const SLACK := {"skin_head": [0.0034, 0.0075], "skin_arms": [0.0056, 0.014], "cloth": [0.010, 0.018], "leather": [0.013, 0.020], "steel": [0.010, 0.018], "wicker": [0.07, 0.02], "mouth": [0.008, 0.0]}
const STRANDS := [0.20, 0.09]     ## 남기는 머리카락의 비율: [멀리서 그릴 때, 그림자]
const HIDDEN := ["lash", "hair__brow", "mouth", "cornea", "eye"]     ## 그림자에 넣지 않는 부품


func _initialize() -> void:
	for name in OS.get_cmdline_user_args():
		_person(name)
	quit()


func _person(who: String) -> void:
	var model: Node3D = load(PEOPLE + who + ".glb").instantiate()
	var parts := {}
	var shade := []
	var skin: Skin
	var before := 0
	var after := 0
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var name := String(node.name)
		var arrays := node.mesh.surface_get_arrays(0)
		before += arrays[Mesh.ARRAY_INDEX].size() / 3
		if skin == null:
			skin = node.skin
		assert(node.skin == skin and node.transform.is_equal_approx(Transform3D.IDENTITY), name)
		var is_hair := name.begins_with("hair")
		var slack: Array = SLACK.get(name, SLACK.get(name.split("__")[0], [0.003, 0.005]))
		if name != "lash":
			var light := _thin(arrays, STRANDS[0]) if is_hair else _pick(arrays, _level(node.mesh, slack[0]))
			parts[name] = _mesh(light, not is_hair, _bone_flags(node.mesh))
			after += light[Mesh.ARRAY_INDEX].size() / 3
		if not HIDDEN.any(func(part: String) -> bool: return name.begins_with(part)) and name not in PersonLook.FLAT:
			shade.append(_thin(arrays, STRANDS[1]) if is_hair else _soften(arrays, slack[1], _bone_flags(node.mesh)))
	var whole := _join(shade)
	var found := Resource.new()
	found.set_meta("parts", parts)
	found.set_meta("shade", _mesh(whole, true, _bone_flags(model.find_children("*", "MeshInstance3D", true, false)[0].mesh)))
	ResourceSaver.save(found, PEOPLE + who + "_light.res", ResourceSaver.FLAG_COMPRESS)
	print("%s: 삼각형 %d → 멀리서 %d, 그림자 %d" % [who, before, after, whole[Mesh.ARRAY_INDEX].size() / 3])
	model.free()


## 불러올 때 엔진이 만들어 둔 간단한 모형 가운데, 어긋남이 slack을 넘지 않는 가장 가벼운 것
func _level(mesh: Mesh, slack: float) -> PackedInt32Array:
	var surface := RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
	var data: PackedByteArray = surface.index_data
	for lod: Dictionary in surface.get("lods", []):
		if lod.edge_length <= slack and lod.index_data.size() > 0:
			data = lod.index_data
	var wide: bool = surface.vertex_count > 65536
	var found := PackedInt32Array()
	found.resize(data.size() / (4 if wide else 2))
	for i in found.size():
		found[i] = data.decode_u32(i * 4) if wide else data.decode_u16(i * 2)
	return found


## 쓰는 꼭짓점만 남긴다
func _pick(arrays: Array, indices: PackedInt32Array) -> Array:
	var place := {}
	var used := PackedInt32Array()
	var fresh := PackedInt32Array()
	fresh.resize(indices.size())
	for i in indices.size():
		var at := indices[i]
		if not place.has(at):
			place[at] = used.size()
			used.append(at)
		fresh[i] = place[at]
	var found := []
	found.resize(Mesh.ARRAY_MAX)
	var total: int = arrays[Mesh.ARRAY_VERTEX].size()
	for kind in Mesh.ARRAY_INDEX:
		if arrays[kind] == null or arrays[kind].is_empty():
			continue
		var each: int = arrays[kind].size() / total
		var values: Variant = arrays[kind].duplicate()
		values.resize(used.size() * each)
		for i in used.size():
			for k in each:
				values[i * each + k] = arrays[kind][used[i] * each + k]
		found[kind] = values
	found[Mesh.ARRAY_INDEX] = fresh
	return found


## 머리카락은 가닥을 솎고, 남은 가닥을 그만큼 넓힌다
func _thin(arrays: Array, keep: float) -> Array:
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var parent := PackedInt32Array(range(points.size()))
	var root := func(i: int) -> int:
		while parent[i] != i:
			parent[i] = parent[parent[i]]
			i = parent[i]
		return i
	for i in range(0, indices.size(), 3):
		var top: int = root.call(indices[i])
		parent[root.call(indices[i + 1])] = top
		parent[root.call(indices[i + 2])] = top
	var kept := {}
	var draw := RandomNumberGenerator.new()
	draw.seed = 7
	var left := PackedInt32Array()
	for i in range(0, indices.size(), 3):
		var top: int = root.call(indices[i])
		if not kept.has(top):
			kept[top] = draw.randf() < keep
		if kept[top]:
			left.append_array([indices[i], indices[i + 1], indices[i + 2]])
	var found := _pick(arrays, left)
	# 같은 가닥에서 높이가 같은 두 점이 한 마디의 양쪽 끝이다
	var ends := {}
	var place := {}
	for i in left.size():
		place[found[Mesh.ARRAY_INDEX][i]] = left[i]
	for i: int in place:
		var old: int = place[i]
		var key := "%d %d" % [root.call(old), roundi(arrays[Mesh.ARRAY_TEX_UV][old].y * 1000.0)]
		if not ends.has(key):
			ends[key] = []
		ends[key].append(i)
	var wide := minf(0.92 / sqrt(keep), 2.6)
	var moved: PackedVector3Array = found[Mesh.ARRAY_VERTEX]
	for pair: Array in ends.values():
		if pair.size() == 2:
			var middle := (moved[pair[0]] + moved[pair[1]]) / 2.0
			for i: int in pair:
				moved[i] = middle + (moved[i] - middle) * wide
	found[Mesh.ARRAY_VERTEX] = moved
	return found


## 그림자에는 자리만 있으면 된다. 이음매를 없애면 훨씬 더 간단하게 줄일 수 있다
func _soften(arrays: Array, slack: float, flags: int) -> Array:
	var whole := _weld(arrays)
	return _pick(whole, _level(_mesh(whole, true, flags), slack))


## 같은 자리의 점을 합친다
func _weld(arrays: Array) -> Array:
	var place := {}
	var kept := PackedInt32Array()
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	var given: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for at: int in arrays[Mesh.ARRAY_INDEX]:
		var key := given[at].snappedf(0.0005)
		if not place.has(key):
			place[key] = points.size()
			points.append(given[at])
			kept.append(at)
		var i: int = place[key]
		indices.append(i)
	var found := []
	found.resize(Mesh.ARRAY_MAX)
	found[Mesh.ARRAY_VERTEX] = points
	found[Mesh.ARRAY_INDEX] = indices
	if arrays[Mesh.ARRAY_BONES] != null and not arrays[Mesh.ARRAY_BONES].is_empty():
		for kind: int in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			var each: int = arrays[kind].size() / given.size()
			var values: Variant = arrays[kind].duplicate()
			values.resize(kept.size() * each)
			for i in kept.size():
				for k in each:
					values[i * each + k] = arrays[kind][kept[i] * each + k]
			found[kind] = values
	var normals := PackedVector3Array()   # 줄이는 도구가 모서리를 알아보는 데만 쓴다
	normals.resize(points.size())
	for i in range(0, indices.size(), 3):
		var side := (points[indices[i + 2]] - points[indices[i]]).cross(points[indices[i + 1]] - points[indices[i]])
		for k in 3:
			normals[indices[i + k]] += side
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length() > 0.0 else Vector3.UP
	found[Mesh.ARRAY_NORMAL] = normals
	return found


func _join(pieces: Array) -> Array:
	var found := []
	found.resize(Mesh.ARRAY_MAX)
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		for piece: Array in pieces:
			if found[kind] == null:
				found[kind] = piece[kind].duplicate()
			else:
				found[kind].append_array(piece[kind])
	var start := 0
	var indices := PackedInt32Array()
	for piece: Array in pieces:
		for at: int in piece[Mesh.ARRAY_INDEX]:
			indices.append(at + start)
		start += piece[Mesh.ARRAY_VERTEX].size()
	found[Mesh.ARRAY_INDEX] = indices
	return found


func _bone_flags(mesh: ArrayMesh) -> int:
	return mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS


## 더 멀어지면 더 간단해지도록 단계도 함께 만든다
func _mesh(arrays: Array, steps: bool, flags: int) -> ArrayMesh:
	var maker := ImporterMesh.new()
	maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", flags)   # 뼈로 움직이는 모형은 눌러 담으면 깨진다
	if steps:
		maker.generate_lods(25.0, 60.0, [])
	return maker.get_mesh()
