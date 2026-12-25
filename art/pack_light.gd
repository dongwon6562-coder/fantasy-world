extends SceneTree
## 빛과 하늘 그림(.hdr)을 게임이 쓰는 압축된 .res로 바꾼다. 앱에는 .res만 들어간다.
## 그래픽 칩이 바로 읽는 ASTC HDR(픽셀당 1바이트)이라 앱도 작아지고 그리는 것도 가볍다. 지원하지 않는 기기에서는 엔진이 풀어서 쓴다.
##
## godot --headless --path game -s ../art/pack_light.gd -- <.hdr 파일의 res:// 경로>...


func _initialize() -> void:
	for path in OS.get_cmdline_user_args():
		var image := Image.load_from_file(ProjectSettings.globalize_path(path)) if path.ends_with(".hdr") else (load(path) as Texture2D).get_image()
		if image.is_compressed():
			print(path, " 이미 압축되어 있다")
			continue
		image.convert(Image.FORMAT_RGBH)
		var size := image.get_size()
		var error := image.compress(Image.COMPRESS_ASTC)
		assert(error == OK and image.get_format() == Image.FORMAT_ASTC_4x4_HDR)
		var out := path.get_basename() + ".res"
		error = ResourceSaver.save(ImageTexture.create_from_image(image), out, ResourceSaver.FLAG_COMPRESS)
		print(out, " ", size, " ", error_string(error), " ", "%.1f" % (FileAccess.open(out, FileAccess.READ).get_length() / 1048576.0), "MB")
	quit()
