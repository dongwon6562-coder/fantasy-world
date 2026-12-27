extends SceneTree
## 큰비에 쓰는 물의 면과 모래주머니. godot --headless --path game -s ../art/festival/flood.gd -- <땅 높이.json>
## 물의 면은 정점마다 그 자리 땅의 높이를 UV2.x에 담아, 물이 얼마나 깊은지 셰이더가 안다.

const HIGHEST := -0.30           ## 물이 닿지 못하는 높은 땅은 뺀다


func _initialize() -> void:
	var land: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var wide := int(land.wide)
	var tall: int = land.high.size() / wide
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in tall - 1:
		for i in wide - 1:
			var corners := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			if corners.all(func(c: Array) -> bool: return land.high[c[1] * wide + c[0]] > HIGHEST):
				continue
			for k: int in [0, 1, 2, 0, 2, 3]:
				var c: Array = corners[k]
				tool.set_uv2(Vector2(land.high[c[1] * wide + c[0]], 0.0))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(land.x + c[0], 0.0, land.z + c[1]))
	tool.index()
	_save(tool.commit(), "water")
	for k in 3:
		_save(_bag(k), "bag_%d" % k)
	quit()


## 흙을 채워 눌린 자루. 놓으면 납작하게 퍼지고, 묶은 쪽 끝이 조금 삐죽하다. 길이는 x
func _bag(seed_: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = 40 + seed_
	noise.frequency = 1.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var rows := 20
	var sides := 20
	for r in rows:
		for i in sides:
			for corner: Array in [[r, i], [r + 1, i + 1], [r + 1, i], [r, i], [r, i + 1], [r + 1, i + 1]]:
				var t: float = corner[0] / float(rows)
				var a: float = TAU * corner[1] / sides
				var along := t * 2.0 - 1.0
				var full := pow(maxf(1.0 - pow(absf(along), 4.5), 0.0), 0.42)
				var neck := smoothstep(0.80, 0.95, along)          # 끈으로 묶은 목
				var half := lerpf(0.155 * full, 0.030 + 0.030 * smoothstep(0.93, 1.0, along), neck)
				if corner[0] == rows:
					half = 0.0
				var c := cos(a)
				var s := sin(a)
				var y := signf(s) * pow(absf(s), 0.80) * half * (0.50 if s > 0.0 else 0.42) + 0.062
				var z := signf(c) * pow(absf(c), 0.72) * half
				var swell := noise.get_noise_3d(along * 2.6, c * 1.3, s * 1.3) * 0.040 + noise.get_noise_3d(along * 8.0 + 20.0, c * 3.0, s * 3.0) * 0.016
				var crease := absf(noise.get_noise_3d(along * 4.0 + 50.0, c * 5.0, s * 2.0)) * 0.018
				y += (swell - crease) * full * (1.0 if s > 0.0 else 0.25)
				z += swell * full * c
				tool.set_uv(Vector2(corner[1] / float(sides) * 0.8, t * 0.6) + Vector2(seed_ * 0.31, seed_ * 0.17))
				tool.add_vertex(Vector3(along * 0.29, maxf(y, 0.0), z))
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit()


func _save(mesh: ArrayMesh, name: String) -> void:
	var error := ResourceSaver.save(mesh, "res://events/models/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	print(name, " ", error_string(error), " ", mesh.get_aabb())
