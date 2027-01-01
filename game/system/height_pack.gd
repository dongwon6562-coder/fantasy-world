class_name HeightPack
extends RefCounted
## 땅의 높이(실수)를 담는 법. 실수 네 바이트를 색 넷으로 보고 손실 없는 webp로 담는다. 값은 한 자리도 달라지지 않고 크기는 반이다.


static func open(path: String) -> Image:
	var found := Image.new()
	found.load_webp_from_buffer(load(path).get_meta("webp"))
	return Image.create_from_data(found.get_width(), found.get_height(), false, Image.FORMAT_RF, found.get_data())


static func close(image: Image, path: String) -> Error:
	var pack := Resource.new()
	pack.set_meta("webp", Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, image.get_data()).save_webp_to_buffer(false))
	return ResourceSaver.save(pack, path)
