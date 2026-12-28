extends SceneTree
## cape.py가 지은 겨울 덮개를 game/people/capes/<이름>.res로 묶는다. 멀어지면 바꿔 그릴 모양도 단다.
## 사용: godot --headless --path game -s ../art/people/cape.gd -- <cape.py가 낸 폴더>


func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute("res://people/capes")
	for file in DirAccess.get_files_at(folder):
		var one: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file)))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var p := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var colors := PackedColorArray()
		for i in one.ao.size():
			p.append(Vector3(one.p[i * 3], one.p[i * 3 + 1], one.p[i * 3 + 2]))
			n.append(Vector3(one.n[i * 3], one.n[i * 3 + 1], one.n[i * 3 + 2]).normalized())
			uv.append(Vector2(one.uv[i * 2], one.uv[i * 2 + 1]))
			colors.append(Color(one.ao[i], 1, 1))
		arrays[Mesh.ARRAY_VERTEX] = p
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_BONES] = PackedInt32Array(one.b)
		arrays[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(one.w)
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(one.f)
		var tool := SurfaceTool.new()
		tool.create_from_arrays(arrays)
		tool.generate_tangents()
		var maker := ImporterMesh.new()
		maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
		maker.generate_lods(35.0, 60.0, [])
		ResourceSaver.save(maker.get_mesh(), "res://people/capes/%s.res" % one.who, ResourceSaver.FLAG_COMPRESS)
		print(one.who, " ", maker.get_surface_lod_count(0), " lods")
	quit()
