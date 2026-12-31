class_name RoadProps
extends Object
## 길 위에 그때그때 놓는 모형. 모양은 art/roads/places.py, 재질은 WildPlaces와 같다.

## 조각 하나. solid면 부딪히는 몸도 단다
static func make(piece: String, solid := false, far := 120.0) -> Node3D:
	WildPlaces.gather()
	var made := Node3D.new()
	for stuff: String in WildPlaces.pieces[piece]:
		var node := MeshInstance3D.new()
		node.mesh = WildPlaces.pieces[piece][stuff]
		node.material_override = WildPlaces.look(stuff)
		node.visibility_range_end = far
		node.layers = 3
		made.add_child(node)
	if solid and WildPlaces.solids.has(piece):
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		var shape := CollisionShape3D.new()
		shape.shape = WildPlaces.solids[piece]
		body.add_child(shape)
		made.add_child(body)
	return made
