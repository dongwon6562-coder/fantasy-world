extends SceneTree
## base.py가 만든 칸을 게임이 읽는 .res로 묶는다. IN=<폴더> godot --headless --path game -s ../art/plan/pack.gd


func _initialize() -> void:
	var from := OS.get_environment("IN")
	var to := "res://country/land/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(to))
	for old: String in DirAccess.get_files_at(to):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(to + old))
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/base.json"))
	var n := 256 * 256
	var wide := Vector2i(base.cells[0], base.cells[1])
	var far := {"h": Image.create_empty(wide.x * 64, wide.y * 64, false, Image.FORMAT_RF), "m": Image.create_empty(wide.x * 32, wide.y * 32, false, Image.FORMAT_RGBA8), "c": Image.create_empty(wide.x * 32, wide.y * 32, false, Image.FORMAT_RGBA8)}
	far.h.fill(Color(-34, 0, 0))
	far.m.fill(Color(0, 0, 0.9, 0))
	far.c.fill(Color(0.7, 0.7, 0.45, 0))
	var have := []
	var near := {}
	for at: Array in base.have:
		near[Vector2i(at[0], at[1])] = true
	for file: String in DirAccess.get_files_at(from):
		if not file.ends_with(".bin"):
			continue
		var raw := FileAccess.get_file_as_bytes(from + "/" + file)
		var at := Vector2i(int(file.get_slice("_", 0)), int(file.get_slice("_", 1)))
		var cell := Resource.new()
		cell.set_meta("h", raw.slice(0, n * 2))
		cell.set_meta("m", raw.slice(n * 2, n * 6))
		cell.set_meta("c", raw.slice(n * 6, n * 10))
		cell.set_meta("k", raw.slice(n * 10, n * 10 + 2048))
		cell.set_meta("w", raw.slice(n * 10 + 2048, n * 10 + 2048 + 128 * 128 * 4))
		if near.has(at):              # 나라 밖의 칸은 먼 그림에만 담는다
			ResourceSaver.save(cell, to + file.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS)
			have.append(at)
		for r in 64:
			for c in 64:
				far.h.set_pixel(at.x * 64 + c, at.y * 64 + r, Color(raw.decode_u16((r * 4 * 256 + c * 4) * 2) * 0.02 - 80.0, 0, 0))
		for part: String in ["m", "c"]:
			var image := Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, cell.get_meta(part))
			image.resize(32, 32, Image.INTERPOLATE_LANCZOS)
			far[part].blit_rect(image, Rect2i(0, 0, 32, 32), at * 32)
	var index := Resource.new()
	index.set_meta("origin", Vector2(base.x, base.z))
	index.set_meta("cells", wide)
	index.set_meta("have", have)
	for part: String in far:
		index.set_meta(part, far[part])
	var lines := []
	for line: Array in base.lines:
		lines.append(PackedFloat32Array(line))
	index.set_meta("lines", lines)
	index.set_meta("bridges", base.bridges)
	ResourceSaver.save(index, "res://country/index.res", ResourceSaver.FLAG_COMPRESS)
	print("칸 ", have.size())
	quit()
