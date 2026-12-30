class_name Ahead
extends RefCounted
## 곧 쓸 파일을 뒤에서 미리 읽어 쥐고 있는다. 다 읽힌 다음에 세우면 화면이 멈칫하지 않는다.

var _files: PackedStringArray
var _got := {}


func _init(files: PackedStringArray) -> void:
	for file in files:
		if file in _files:
			continue
		_files.append(file)
		if ResourceLoader.has_cached(file) or ResourceLoader.load_threaded_request(file) != OK:
			_got[file] = load(file)


func is_ready() -> bool:
	for file in _files:
		if not _got.has(file):
			if ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			_got[file] = ResourceLoader.load_threaded_get(file)
	return true


## 다 읽힐 때까지 기다린다
func wait() -> void:
	for file in _files:
		if not _got.has(file):
			_got[file] = ResourceLoader.load_threaded_get(file)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:       # 읽다 만 것도 받아 두어야 새지 않는다
		for file in _files:
			if not _got.has(file):
				ResourceLoader.load_threaded_get(file)
