extends SceneTree
## 촘촘히 담은 게임 데이터의 그림, 모형, 소리를 게임이 읽는 길 그대로 하나씩 모두 읽어 본다.
## 쓰는 법: godot --headless --main-pack <파일.pck> -s <이 파일의 절대 경로>

var _seen := {}
var _bad := 0


func _initialize() -> void:
	_walk("res://")
	print("게임 데이터를 모두 읽어 봄: ", _seen, ", 읽지 못한 것 %d개" % _bad)
	quit(0 if _bad == 0 and _seen.get("ImageTexture", 0) > 0 else 1)


func _walk(at: String) -> void:
	for file in DirAccess.get_files_at(at):
		if file.ends_with(".import"):
			_try(at.path_join(file.trim_suffix(".import")))
	for folder in DirAccess.get_directories_at(at):
		_walk(at.path_join(folder))


func _try(path: String) -> void:
	var thing := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	var picture := thing as Texture2D
	if thing == null or (picture and (picture.get_width() == 0 or picture.get_image() == null)):
		_bad += 1
		printerr("읽지 못함: ", path)
		return
	_seen[thing.get_class()] = _seen.get(thing.get_class(), 0) + 1
