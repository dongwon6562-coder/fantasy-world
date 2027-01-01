extends SceneTree
## 따로 구워 둔 모형(.res)도 system/lean_mesh.gd로 더 작게 담는다. 사람의 _light, _far와 인파 모형을 다시 만든 다음에 돌린다.
## 여러 번 돌려도 같다. F에 경로를 쉼표로 적는다.
## F=res://people/models/baker_light.res godot --headless --path game -s ../art/light/lean.gd


var _lean: GDScript = load("res://system/lean_mesh.gd")


func _init() -> void:
	for path in OS.get_environment("F").split(",", false):
		var found := load(path)
		var meshes: Array[ArrayMesh] = []
		_gather(found, meshes)
		if meshes.is_empty():
			print("건너뜀 ", path)
			continue
		var before := FileAccess.get_file_as_bytes(path).size()
		for mesh in meshes:
			_lean.tidy(mesh)
		var error := ResourceSaver.save(found, path, ResourceSaver.FLAG_COMPRESS)
		print("%s %d -> %d %s" % [path, before, FileAccess.get_file_as_bytes(path).size(), error_string(error)])
	quit()


func _gather(what: Variant, into: Array[ArrayMesh]) -> void:
	if what is ArrayMesh:
		if what not in into and what.get_blend_shape_count() == 0:
			into.append(what)
	elif what is Dictionary:
		for key: Variant in what:
			_gather(what[key], into)
	elif what is Array:
		for one: Variant in what:
			_gather(one, into)
	elif what is Resource and what.get_class() == "Resource":
		for name in what.get_meta_list():
			_gather(what.get_meta(name), into)
