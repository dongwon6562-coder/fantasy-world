class_name NightmareBody
extends WarhorseBody
## 검은 기수가 탄 말. 갈기와 꼬리와 발굽이 탄다. 기수는 안장에 붙어 있고 창만 따로 움직인다.


func _init() -> void:
	super()
	grown = 1.22


func _model() -> Node3D:
	var model: Node3D = load("res://lord/models/nightmare.glb").instantiate()
	_skin = RisenBody.matter(side)
	HollowBody.paint(_skin, "blackrider")
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _skin
		mesh.layers |= 2
		mesh.visibility_range_end = 260.0
	return model
