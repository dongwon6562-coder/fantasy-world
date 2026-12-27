extends SceneTree
## 사과 던지기에 쓰는 나무 병과 사과. godot --headless --path game -s ../art/festival/props.gd
## 병은 돌려 깎은 나무에 띠를 칠한 것, 사과는 위아래가 옴폭한 공이다. 색은 정점에 담는다.


func _initialize() -> void:
	var band := [Color(0.62, 0.12, 0.09), Color(0.16, 0.27, 0.40), Color(0.78, 0.55, 0.16)]
	for k in 3:
		# [높이, 반지름, 색]
		var wood := Color(0.72, 0.52, 0.33)
		var rows := [[0.0, 0.0, wood], [0.0, 0.034, wood], [0.006, 0.040, wood], [0.045, 0.046, wood], [0.085, 0.047, wood], [0.0851, 0.047, band[k]], [0.120, 0.043, band[k]], [0.1201, 0.043, wood], [0.155, 0.032, wood], [0.180, 0.021, wood], [0.1801, 0.021, band[k]], [0.196, 0.0185, band[k]], [0.1961, 0.0185, wood], [0.212, 0.021, wood], [0.230, 0.027, wood], [0.248, 0.026, wood], [0.260, 0.016, wood], [0.264, 0.0, wood]]
		_save(_turn(rows, 18, 0.10), "skittle_%d" % k)
	var red := Color(0.62, 0.07, 0.05)
	var gold := Color(0.80, 0.50, 0.14)
	var apple := []
	for i in 15:
		var a := PI * i / 14.0
		var r := 0.041 * sin(a) * (1.0 + 0.10 * cos(a + 0.4))
		var y := -0.037 * cos(a) + 0.012 * exp(-pow(r / 0.014, 2.0)) * (1.0 if i < 7 else -1.3)
		apple.append([y, r, red.lerp(gold, clampf(pow(absf(cos(a)), 3.0) * 0.9, 0.0, 1.0))])
	_save(_turn(apple, 16, 0.22), "apple")
	quit()


func _turn(rows: Array, sides: int, grain: float) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.frequency = 1.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for r in rows.size() - 1:
		for i in sides:
			for corner: Array in [[r, i], [r + 1, i], [r + 1, i + 1], [r, i], [r + 1, i + 1], [r, i + 1]]:
				var a: float = TAU * (corner[1] % sides) / sides
				var row: Array = rows[corner[0]]
				var shade := 1.0 + grain * noise.get_noise_3d(cos(a) * 5.0, row[0] * 14.0, sin(a) * 5.0) * 2.0
				var tone: Color = row[2]
				tool.set_color(Color(tone.r * shade, tone.g * shade, tone.b * shade))
				tool.add_vertex(Vector3(cos(a) * row[1], row[0], sin(a) * row[1]))
	tool.index()
	tool.generate_normals()
	return tool.commit()


func _save(mesh: ArrayMesh, name: String) -> void:
	var error := ResourceSaver.save(mesh, "res://events/models/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	print(name, " ", error_string(error), " ", mesh.get_aabb().size)
