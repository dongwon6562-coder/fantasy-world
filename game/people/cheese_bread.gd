class_name CheeseBread
extends Bread
## 오딜리아가 불에 구운 빵에 치즈를 녹여 얹은 것. 빵 위로 노란 치즈가 흘러내린다.

static var _melt: ArrayMesh


func _init() -> void:
	super()
	var cheese := MeshInstance3D.new()
	if _melt == null:
		_melt = _pour()
	cheese.mesh = _melt
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.86, 0.56, 0.14)
	gold.roughness = 0.32
	gold.albedo_texture = load("res://alley/textures/plaster.webp")
	gold.uv1_scale = Vector3(0.6, 0.6, 0.6)
	cheese.material_override = gold
	cheese.name = "Cheese"
	_model.add_child(cheese)
	_show_eaten()


## 빵의 윗면을 따라 흐르다 가장자리에서 방울로 늘어진 치즈
func _pour() -> ArrayMesh:
	var box := AABB()
	for node: MeshInstance3D in _model.find_children("loaf_0*", "MeshInstance3D", true, false):
		box = node.transform * node.get_aabb()
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := box.get_center()
	var r := box.size * 0.5
	var at := func(i: int, j: int) -> Vector3:
		var q := TAU * i / 40.0
		var drip := 0.62 + 0.13 * sin(q * 5.0 + 0.6) + 0.10 * sin(q * 9.0 + 2.0)
		var t := drip * j / 9.0 * PI * 0.5
		return c + Vector3(cos(q) * sin(t) * r.x, cos(t) * r.y, sin(q) * sin(t) * r.z) * (1.045 + 0.02 * sin(j * 0.9 + q * 3.0) * (1.0 if j < 9 else -1.6))
	for i in 40:
		for j in 9:
			for k: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var p: Vector3 = at.call(i + k[0], j + k[1])
				made.set_uv(Vector2(p.x, p.z) * 8.0)
				made.add_vertex(p)
	made.index()
	made.generate_normals()
	return made.commit()


func _show_eaten() -> void:
	super()
	var cheese := _model.get_node_or_null("Cheese") as Node3D
	if cheese:                       # 베어 문 빵에서는 남은 쪽에만 얹혀 있다
		cheese.visible = eaten == 0


func filling() -> float:
	return 0.19


func taste() -> String:
	return "치즈가 길게 늘어난다. 산을 오른 것이 다 갚아진다."


func leave_in(eater: Node3D) -> void:
	super(eater)
	eater.hunger.hearty = maxf(eater.hunger.hearty, 260.0)


func remember() -> Dictionary:
	return {kind = "cheesebread", eaten = eaten}


static func revive(kept: Dictionary) -> Bread:
	var bread := CheeseBread.new()
	bread.eaten = clampi(int(kept.get("eaten", 0)), 0, BITES - 1)
	return bread
