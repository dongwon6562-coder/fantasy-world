extends SceneTree
## 그리는 양을 줄이는 가벼운 모형을 만든다. 모형이 바뀌면 다시 돌린다(순서는 art/light/README.md).
## 사용: godot --headless --path game -s ../art/light/light.gd -- baker neighbor ...
##
## 사람마다 멀리서 대신 그리는 부품과, 그림자만 드리우는 한 덩어리, 아주 멀리서 그리는 한 덩어리(<이름>_far.res)를 만든다. 배경의 그림자는 shade.py가 만든다.

const PEOPLE := "res://people/models/"
const HONEST := preload("res://system/honest_lod.gd")     ## 멀어지면 바꿔 그릴 모양을 단다
## 부품마다 모양이 어긋나도 되는 거리(미터): [멀리서 그릴 때, 그림자]
const SLACK := {"skin_head": [0.0042, 0.0075], "skin_arms": [0.0075, 0.014], "skin_legs": [0.0075, 0.014], "skin_body": [0.012, 0.020], "cloth": [0.015, 0.018], "leather": [0.017, 0.020], "steel": [0.010, 0.018], "wicker": [0.07, 0.02], "mouth": [0.014, 0.0]}
const STRANDS := [0.14, 0.08]     ## 남기는 머리카락의 비율: [멀리서 그릴 때, 그림자]
const LASHES := 0.35
## 아주 멀리서 그리는 한 덩어리: 부품마다 남기는 삼각형 수. 적지 않은 부품은 그리지 않는다
const FAR := {"skin_head": 1100, "skin_arms": 460, "eye": 60, "hair__brow": 90, "hair": 700, "cloth__chemise": 120, "cloth__waistapron": 620, "cloth__veil": 460, "cloth__hat": 260, "cloth__cap": 260, "cloth__skirt": 760,
	"cloth__trousers": 620, "cloth": 860, "cloth__tunic": 520, "cloth__hood": 640, "cloth__shawl": 480, "cloth__satchel": 130, "cloth__mask": 260, "leather__satchelstrap": 70, "leather__pouch": 70, "leather__shoes": 240, "leather__belt": 60, "leather__hatband": 40, "steel__buckle": 0, "steel__cuirass": 1300, "steel__mail": 640, "steel__helm": 360, "wicker": 300}
const PARTS := {"hair": 1.0, "cloth__skirt": 2.0, "cloth__gown": 2.0, "cloth__vest": 2.0, "cloth__tunic": 3.0, "cloth__shirt": 3.0, "cloth__trousers": 3.0, "cloth__hat": 3.0, "cloth__hood": 6.0, "cloth__shawl": 6.0, "cloth__satchel": 7.0, "cloth__mask": 7.0, "leather__satchelstrap": 8.0, "cloth": 4.0, "leather": 5.0, "steel": 5.0, "wicker": 5.0}
## 겹쳐 입은 옷은 간단히 하면 서로 뚫고 나오므로 겉옷일수록 바깥으로 띄운다(미터)
const LOOSE := {"cloth__waistapron": 0.022, "cloth__apron": 0.020, "cloth__vest": 0.018, "steel__cuirass": 0.018, "steel__mail": 0.026, "leather__belt": 0.014, "leather__pouch": 0.016, "cloth__tunic": 0.006, "cloth__hood": 0.016, "cloth__mask": 0.010, "cloth__shawl": 0.016, "cloth__satchel": 0.018, "leather__satchelstrap": 0.022, "cloth__veil": 0.008, "steel__helm": 0.012, "cloth__hat": 0.010}
const LINED := ["cloth__apron", "cloth__waistapron", "steel__cuirass", "steel__mail"]     ## 안감이 있는 겉옷
const LINING := 0.007            ## 간단히 한 안감이 겉감을 뚫고 나오지 않게 이만큼 떼어 놓는다(미터)
const HAIRY := 0.011             ## 털이 이만큼 가까이 있는 살갗은 털빛으로 칠한다
const HIDDEN := ["lash", "hair__brow", "mouth", "cornea", "eye"]     ## 그림자에 넣지 않는 부품


func _initialize() -> void:
	for name in OS.get_cmdline_user_args():
		_person(name)
	quit()


func _person(who: String) -> void:
	var model: Node3D = load(PEOPLE + who + ".glb").instantiate()
	_whole_head(model)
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
			var light := _thin(arrays, STRANDS[0]) if is_hair else _thin(arrays, LASHES) if name.begins_with("lash") else _pick(arrays, _level(_steps(arrays, _bone_flags(node.mesh)), slack[0]))
			if name in LINED:
				_part_lining(light)
			parts[name] = _mesh(light, not is_hair, _bone_flags(node.mesh))
			after += light[Mesh.ARRAY_INDEX].size() / 3
		if not HIDDEN.any(func(part: String) -> bool: return name.begins_with(part)) and name not in PersonLook.FLAT:
			shade.append(_thin(arrays, STRANDS[1]) if is_hair else _soften(arrays, slack[1], _bone_flags(node.mesh)))
	var whole := _join(shade)
	var found := Resource.new()
	found.set_meta("parts", parts)
	found.set_meta("shade", _mesh(whole, true, _bone_flags(model.find_children("*", "MeshInstance3D", true, false)[0].mesh)))
	ResourceSaver.save(found, PEOPLE + who + "_light.res", ResourceSaver.FLAG_COMPRESS)
	_make_far(model, who, skin)
	print("%s: 삼각형 %d → 멀리서 %d, 그림자 %d" % [who, before, after, whole[Mesh.ARRAY_INDEX].size() / 3])
	model.free()


## 표정 때문에 둘로 나눈 머리(art/people/split.py)를 다시 하나로 잇는다
func _whole_head(model: Node3D) -> void:
	var still := model.find_child("skin_head__still", true, false) as MeshInstance3D
	if still == null:
		return
	var head := model.find_child("skin_head", true, false) as MeshInstance3D
	var pieces := [head.mesh.surface_get_arrays(0), still.mesh.surface_get_arrays(0)]
	var whole := _join(pieces, [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR])
	var flags := _bone_flags(head.mesh)
	var maker := SurfaceTool.new()      # 이음매의 겹친 꼭짓점을 합쳐야 간단히 해도 벌어지지 않는다
	maker.create_from_arrays(whole)
	if flags & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS:
		maker.set_skin_weight_count(SurfaceTool.SKIN_8_WEIGHTS)
	maker.index()
	maker.generate_tangents()
	head.mesh = _mesh(maker.commit_to_arrays(), true, flags)
	still.free()


## 멀리 있는 사람. 뼈대와 빛깔을 칠한 모형 하나뿐이라, 자세한 모형을 불러오지 않고도 걸어 다닐 수 있다
func _make_far(model: Node3D, who: String, skin: Skin) -> void:
	var me := PersonLook.person(who)
	var pieces := []
	var is_covered := model.find_child("cloth__vest", true, false) != null or model.find_child("steel__cuirass", true, false) != null
	var hair := {}
	var tunic := Vector2.ZERO                # 웃옷 자락의 아래 끝과 위 끝
	var gown := model.find_child("cloth__tunic", true, false) as MeshInstance3D
	if gown != null:
		var box := gown.mesh.get_aabb()
		tunic = Vector2(box.position.y, box.end.y)
	for part: String in ["hair__head", "hair__beard"]:
		var node := model.find_child(part, true, false) as MeshInstance3D
		if node != null:
			for point: Vector3 in node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				hair[Vector3i((point / HAIRY).round())] = true
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var name := String(node.name)
		var most: int = FAR.get(name, FAR.get(name.split("__")[0], 0))
		if most == 0:
			continue
		var arrays := node.mesh.surface_get_arrays(0)
		arrays[Mesh.ARRAY_COLOR] = _paint(arrays, name, me)
		if name == "skin_head":
			_cover_with_hair(arrays, hair, me)
		var push: float = -0.010 if name == "cloth__shirt" and is_covered else LOOSE.get(name, 0.0)
		if push != 0.0:
			_loosen(arrays, push)
		if tunic != Vector2.ZERO and name in ["cloth__trousers", "cloth__shirt"]:      # 웃옷 자락에 덮여 보이지 않는 곳은 그리지 않는다. 남기면 간단히 할 때 뚫고 나온다
			_cut(arrays, tunic.x + 0.07 if name == "cloth__trousers" else -INF, INF if name == "cloth__trousers" else tunic.y - 0.02)
		if name.begins_with("hair"):
			pieces.append(_thin(arrays, most * 3.0 / arrays[Mesh.ARRAY_INDEX].size(), 4.6))
		else:
			var whole := _weld(arrays)
			pieces.append(_pick(whole, _fewest(_steps(whole, _bone_flags(node.mesh)), most)))
		var spots := PackedVector2Array()       # 어느 부위인가, 몇 겹째 옷인가. 인파의 옷과 머리를 물들일 때 쓴다(art/city/crowd.gd)
		spots.resize(pieces[-1][Mesh.ARRAY_VERTEX].size())
		spots.fill(Vector2(2.0 if name in ["cloth__shirt", "cloth__tunic"] and not is_covered else PARTS.get(name, PARTS.get(name.split("_")[0], 0.0)), PersonLook.over(name)))
		pieces[-1][Mesh.ARRAY_TEX_UV] = spots
	var one := _join(pieces, [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV])
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var bones := []
	for i in skeleton.get_bone_count():
		bones.append([skeleton.get_bone_name(i), skeleton.get_bone_parent(i), skeleton.get_bone_rest(i)])
	var found := Resource.new()
	found.set_meta("mesh", _mesh(one, true, _bone_flags(model.find_children("*", "MeshInstance3D", true, false)[0].mesh)))
	found.set_meta("skin", skin)
	found.set_meta("bones", bones)
	ResourceSaver.save(found, PEOPLE + who + "_far.res", ResourceSaver.FLAG_COMPRESS)
	print("%s: 아주 멀리서 %d" % [who, one[Mesh.ARRAY_INDEX].size() / 3])


## 몸 쪽을 보는 면(안감)을 몸 쪽으로 떼어 놓는다
func _part_lining(arrays: Array) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var normal: Vector3 = arrays[Mesh.ARRAY_NORMAL][i]
		if normal.dot((points[i] * Vector3(1, 0, 1)).normalized()) < -0.3:
			points[i] += normal * LINING
	arrays[Mesh.ARRAY_VERTEX] = points


## over보다 위에만 있는 면과 under보다 아래에만 있는 면을 버린다. 쓰지 않는 쪽은 -INF와 INF로 둔다
func _cut(arrays: Array, over: float, under: float) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for i in range(0, index.size(), 3):
		var low := minf(points[index[i]].y, minf(points[index[i + 1]].y, points[index[i + 2]].y))
		var high := maxf(points[index[i]].y, maxf(points[index[i + 1]].y, points[index[i + 2]].y))
		if (over == -INF or low < over) and (under == INF or high > under):
			kept.append_array([index[i], index[i + 1], index[i + 2]])
	arrays[Mesh.ARRAY_INDEX] = kept


## 몸통에서 바깥으로 띄운다
func _loosen(arrays: Array, push: float) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		points[i] += (points[i] * Vector3(1, 0, 1)).normalized() * push
	arrays[Mesh.ARRAY_VERTEX] = points


## 점마다의 빛깔. 재질이 그리는 색을 뭉뚱그린 값
func _paint(arrays: Array, name: String, me: Dictionary) -> PackedColorArray:
	var given: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var spots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var found := PackedColorArray()
	found.resize(arrays[Mesh.ARRAY_VERTEX].size())
	var kind := name.split("_")[0]
	var cloth: Array = me.get("clothes", {}).get(name, PersonLook.CLOTHES.get(name, []))
	var picture: Image
	var tint := Vector3.ONE
	if kind == "skin":
		var part := name.split("_")[1]
		picture = _picture(me.head.color if part == "head" and me.has("head") else me.prefix + part + "_color")
		tint = Vector3(0.86, 0.85, 0.83) * (_plain(me.tone) if part == "arms" and me.has("tone") else Vector3.ONE)
	elif kind == "eye":
		picture = _picture(me.get("eye", me.prefix + "eye"))
		tint = Vector3(0.6, 0.55, 0.5)
	elif not cloth.is_empty():
		var values: Dictionary = cloth[1]
		var color: Color = values.get("tint", Color(0.30, 0.29, 0.28))
		tint = _plain(color.lerp(values.get("stain", color), 0.4 * values.get("stain_amount", 0.4))) * 0.97
	elif kind == "wicker":
		tint = Vector3(0.24, 0.16, 0.09)
	var strands: Array = me.get("hair", [Color(0.33, 0.225, 0.15), Color(0.52, 0.38, 0.26), Color(0.74, 0.69, 0.63)]).map(func(c: Color) -> Vector3: return _plain(c.srgb_to_linear()))
	for i in found.size():
		var color := tint
		if picture != null:
			var at := (spots[i].posmod(1.0) * Vector2(picture.get_size())).clamp(Vector2.ZERO, Vector2(picture.get_size() - Vector2i.ONE))
			color *= _plain(picture.get_pixelv(Vector2i(at)).srgb_to_linear())
		elif kind == "hair":
			color = strands[0].lerp(strands[1], 0.45).lerp(strands[2] * 1.05, smoothstep(0.10, 0.80, given[i].g) * 0.75)
		found[i] = Color(pow(color.x, 1.0 / 2.2), pow(color.y, 1.0 / 2.2), pow(color.z, 1.0 / 2.2), given[i].r)
	return found


## 가닥이 성기면 맨머리가 비친다. 털이 난 살갗은 털빛으로 칠하고 조금 부풀린다
func _cover_with_hair(arrays: Array, hair: Dictionary, me: Dictionary) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var one := [PackedVector3Array([Vector3.ZERO]), null, null, PackedColorArray([Color(1, 0.3, 0)]), PackedVector2Array([Vector2.ZERO])]
	var tone := _paint(one, "hair", me)[0]
	for i in points.size():
		var cell := Vector3i((points[i] / HAIRY).round())
		var close := 0
		for step in 27:
			close += int(hair.has(cell + Vector3i(step % 3 - 1, step / 3 % 3 - 1, step / 9 - 1)))
		if close >= 5:
			colors[i] = Color(tone.r, tone.g, tone.b, colors[i].a * 0.85)
			points[i] += arrays[Mesh.ARRAY_NORMAL][i] * 0.012
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors


func _picture(name: String) -> Image:
	var picture := Image.load_from_file(ProjectSettings.globalize_path("res://people/textures/%s.webp" % name))
	picture.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	return picture


func _plain(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## 엔진이 만든 단계 가운데 삼각형 수가 most에 가장 가까운 것
func _fewest(mesh: Mesh, most: int) -> PackedInt32Array:
	var surface := RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
	var wide: bool = surface.vertex_count > 65536
	var data: PackedByteArray = surface.index_data
	var each := (4 if wide else 2) * 3
	for lod: Dictionary in surface.get("lods", []):
		if absi(lod.index_data.size() / each - most) < absi(data.size() / each - most):
			data = lod.index_data
	var found := PackedInt32Array()
	found.resize(data.size() * 3 / each)
	for i in found.size():
		found[i] = data.decode_u32(i * 4) if wide else data.decode_u16(i * 2)
	return found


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
func _thin(arrays: Array, keep: float, most := 2.6) -> Array:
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
	var wide := minf(0.92 / sqrt(keep), most)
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
	return _pick(whole, _level(_steps(whole, flags), slack))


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
	if arrays[Mesh.ARRAY_COLOR] != null and not arrays[Mesh.ARRAY_COLOR].is_empty():
		var colors := PackedColorArray()
		for at in kept:
			colors.append(arrays[Mesh.ARRAY_COLOR][at])
		found[Mesh.ARRAY_COLOR] = colors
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


func _join(pieces: Array, more := []) -> Array:
	var found := []
	found.resize(Mesh.ARRAY_MAX)
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS] + more:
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
	return HONEST.again(maker.get_mesh()) if steps else maker.get_mesh()


## 엔진이 간단히 해 본 모양들. SLACK과 FAR는 엔진이 적은 어긋남에 맞춘 값이다
func _steps(arrays: Array, flags: int) -> ArrayMesh:
	var maker := ImporterMesh.new()
	maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", flags)
	maker.generate_lods(25.0, 60.0, [])
	return maker.get_mesh()
