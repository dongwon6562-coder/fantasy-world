extends SceneTree
## height.bin(1m마다의 높이, 실수)과 plants.bin(심을 자리)을 게임이 읽는 그림으로 바꾼다: height.res, plants.res


func _initialize() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://wilds/plan.json"))
	var image := Image.create_from_data(int(plan.area[2]) + 1, int(plan.area[3]) + 1, false, Image.FORMAT_RF, FileAccess.get_file_as_bytes("res://wilds/height.bin"))
	print(image.get_size(), " ", error_string(ResourceSaver.save(image, "res://wilds/height.res", ResourceSaver.FLAG_COMPRESS)))
	var numbers := FileAccess.get_file_as_bytes("res://wilds/plants.bin").to_float32_array()
	var bed := Resource.new()
	var from := 0
	for kind: String in plan.plants:
		var count := int(plan.plants[kind])
		bed.set_meta(kind, numbers.slice(from, from + count))
		from += count
	print(from / 6, " ", error_string(ResourceSaver.save(bed, "res://wilds/plants.res", ResourceSaver.FLAG_COMPRESS)))
	for file: String in ["height.bin", "plants.bin"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("res://wilds/" + file))
	quit()
