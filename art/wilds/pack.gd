extends SceneTree
## height.bin(1m마다의 높이, 실수)을 게임이 읽는 그림으로 바꾼다: height.res


func _initialize() -> void:
	var data := FileAccess.get_file_as_bytes("res://wilds/height.bin")
	var side := roundi(sqrt(data.size() / 4.0))
	var image := Image.create_from_data(side, side, false, Image.FORMAT_RF, data)
	print(side, " ", error_string(ResourceSaver.save(image, "res://wilds/height.res", ResourceSaver.FLAG_COMPRESS)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://wilds/height.bin"))
	quit()
