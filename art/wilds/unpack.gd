extends SceneTree
## 게임이 읽는 height.res, plants.res를 다시 숫자로 푼다(pack.gd의 반대). 땅을 한쪽으로 더 넓힐 때 옛 땅을 그대로 이어 쓰려고 쓴다.
## OUT=<폴더> godot --headless --path game -s ../art/wilds/unpack.gd


func _initialize() -> void:
	var to := OS.get_environment("OUT")
	var image: Image = load("res://system/height_pack.gd").open("res://wilds/height.res")
	FileAccess.open(to + "/height.bin", FileAccess.WRITE).store_buffer(image.get_data())
	var bed: Resource = load("res://wilds/plants.res")
	for kind: String in bed.get_meta_list():
		FileAccess.open(to + "/plant_%s.bin" % kind, FileAccess.WRITE).store_buffer((bed.get_meta(kind) as PackedFloat32Array).to_byte_array())
	print(image.get_size(), " ", bed.get_meta_list())
	quit()
