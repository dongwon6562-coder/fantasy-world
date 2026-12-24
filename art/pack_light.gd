extends SceneTree
## 빛과 하늘 그림(.hdr)을 게임이 쓰는 압축된 .res로 바꾼다. 앱에는 .res만 들어간다.
##
## godot --headless --path game -s ../art/pack_light.gd -- <.hdr 파일의 res:// 경로>...


func _initialize() -> void:
	for path in OS.get_cmdline_user_args():
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		image.convert(Image.FORMAT_RGBE9995)
		var out := path.get_basename() + ".res"
		var error := ResourceSaver.save(ImageTexture.create_from_image(image), out, ResourceSaver.FLAG_COMPRESS)
		print(out, " ", image.get_size(), " ", error_string(error), " ", FileAccess.open(out, FileAccess.READ).get_length() / 1048576, "MB")
	quit()
