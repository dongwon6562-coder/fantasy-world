extends SceneTree
# 그림마다 형식별 어긋남. 색과 알파를 따로 잰다: 이름 폭 높이 알파 | 4x4 6x6 8x8 etc2 (색/알파)
func grey(i: Image) -> Image:
	var d := i.get_data(); var o := PackedByteArray(); o.resize(d.size() / 4)
	for k in o.size(): o[k] = d[k * 4 + 3]
	return Image.create_from_data(i.get_width(), i.get_height(), false, Image.FORMAT_L8, o)
func _init():
	for f in OS.get_environment("F").split(","):
		var a := Image.new(); var bytes := FileAccess.get_file_as_bytes(f)
		if f.ends_with("png"): a.load_png_from_buffer(bytes)
		else: a.load_webp_from_buffer(bytes)
		a.clear_mipmaps()
		var al := a.detect_alpha() != Image.ALPHA_NONE
		var form := a.get_format()
		if not al: a.convert(Image.FORMAT_RGB8)
		var c: Image = a.duplicate(); c.convert(Image.FORMAT_RGB8)
		a.convert(Image.FORMAT_RGBA8 if al else Image.FORMAT_RGB8)
		var ga := grey(a) if al else null
		var line := "%s %d %d %d" % [f, a.get_width(), a.get_height(), int(al)]
		for prof in [1, 2, 3, 9]:
			var b: Image = a.duplicate()
			if prof == 9: b.compress(Image.COMPRESS_ETC2, 1)
			else: b.compress(Image.COMPRESS_ASTC, 1, prof)
			b.decompress(); b.convert(a.get_format())
			if b.get_size() != a.get_size(): b.resize(a.get_width(), a.get_height(), Image.INTERPOLATE_CUBIC)
			var g := 99.0
			if al: g = ga.compute_image_metrics(grey(b), false).peak_snr
			b.convert(Image.FORMAT_RGB8)
			var m := c.compute_image_metrics(b, false)
			line += " %.1f/%d/%.1f" % [m.peak_snr, m.max, g]
		print("T ", line)
	quit()
