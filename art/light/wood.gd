extends SceneTree
## 멀리 있는 나무와 나무의 그림자가 쓰는 간단한 줄기와 가지를 만든다. 나무(nature.glb)를 새로 만들었으면 다시 돌린다.
## godot --headless --path game -s ../art/light/wood.gd      (곳마다 models/wood.scn을 쓴다)
##
## 여러 그루가 한 덩어리로 넓게 퍼져 있어, 엔진은 그 안에 선 사람에게서 멀리 있는 나무도 가장 자세한 모양으로 그린다.

const SHARE := {"trunk": 0.36, "branches": 0.42}      ## 남기는 삼각형의 비율
const LEAST := 1500


func _initialize() -> void:
	for place: String in ["alley", "square", "lower"]:
		var model: Node = load("res://%s/models/nature.glb" % place).instantiate()
		var root_ := Node3D.new()
		for node: MeshInstance3D in model.find_children("bark_*", "MeshInstance3D", true, false):
			var arrays := node.mesh.surface_get_arrays(0)
			var count: int = arrays[Mesh.ARRAY_INDEX].size() / 3
			if count < LEAST or node.name.begins_with("bark_block"):
				continue
			var tool := SurfaceTool.new()
			tool.create_from_arrays(arrays)
			var kind := "branches" if "branches" in node.name else "trunk"
			var order := tool.generate_lod(1.0, int(count * SHARE[kind]) * 3)
			if order.is_empty() or order.size() > count * 3 * 0.8:
				continue
			var mesh := _tidy(arrays, order)
			var made := MeshInstance3D.new()
			made.name = node.name
			made.mesh = mesh
			root_.add_child(made)
			made.owner = root_
			print("%s %s: 삼각형 %d → %d" % [place, node.name, count, order.size() / 3])
		if root_.get_child_count() > 0:
			var scene := PackedScene.new()
			scene.pack(root_)
			ResourceSaver.save(scene, "res://%s/models/wood.scn" % place, ResourceSaver.FLAG_COMPRESS)
	quit()


## 쓰지 않게 된 점을 버린다
func _tidy(arrays: Array, order: PackedInt32Array) -> ArrayMesh:
	var total: int = arrays[Mesh.ARRAY_VERTEX].size()
	var number := {}
	var kept := PackedInt32Array()
	var fresh := PackedInt32Array()
	for i in order:
		if not number.has(i):
			number[i] = kept.size()
			kept.append(i)
		fresh.append(number[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for kind in Mesh.ARRAY_INDEX:
		if arrays[kind] == null or arrays[kind].is_empty():
			continue
		var values: Variant = arrays[kind].duplicate()
		var each: int = values.size() / total
		values.resize(kept.size() * each)
		for i in kept.size():
			for k in each:
				values[i * each + k] = arrays[kind][kept[i] * each + k]
		out[kind] = values
	out[Mesh.ARRAY_INDEX] = fresh
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return mesh
