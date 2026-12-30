extends SceneTree
## court_dress.py가 지은 것을 game/castle/dress/<이름>_<조각>.res로 묶는다. 조각: fur, fur_far, band, lace, mantle_<자세>, trim_<자세>
## 사용: godot --headless --path game -s ../art/castle/court_dress.gd -- <낸 폴더> <이름> ...


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute("res://castle/dress")
	for i in range(1, words.size()):
		var groups := {}
		for one: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(words[0].path_join(words[i] + ".json"))):
			var name: String = one.what + ("_" + one.pose if one.pose != "" else "")
			groups.get_or_add(name, []).append(one)
		for name: String in groups:
			_save(words[i] + "_" + name, groups[name], false)
			if name == "fur":
				_save(words[i] + "_fur_far", groups[name], true)
	quit()


## first: 털의 맨 밑 겹만 담는다. 멀리서 쓴다
func _save(name: String, pieces: Array, first: bool) -> void:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var faces := PackedInt32Array()
	for one: Dictionary in pieces:
		var start := p.size()
		var count: int = one.ao.size()
		if first:
			count = one.t.count(0.0)
		for i in count:
			p.append(Vector3(one.p[i * 3], one.p[i * 3 + 2], -one.p[i * 3 + 1]))
			n.append(Vector3(one.n[i * 3], one.n[i * 3 + 2], -one.n[i * 3 + 1]).normalized())
			uv.append(Vector2(one.uv[i * 2], one.uv[i * 2 + 1]))
			colors.append(Color(one.ao[i], 0.32 if first else one.t[i], 1))
			for k in 4:
				bones.append(int(one.b[i * 4 + k]))
				weights.append(one.w[i * 4 + k])
		for f: float in one.f:
			if int(f) >= count:
				break
			faces.append(int(f) + start)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = faces
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.generate_tangents()
	var maker := ImporterMesh.new()
	maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
	if not name.ends_with("_fur"):
		maker.generate_lods(35.0, 60.0, [])
	ResourceSaver.save(maker.get_mesh(), "res://castle/dress/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	print(name, " ", faces.size() / 3, " 삼각형")
