extends Node
## 세상이 기억하는 것. 앱을 껐다 켜도 시간, 주인과의 사이, 서 있던 자리가 이어진다.
## "remembers" 그룹의 노드는 remember()로 기억할 것을 내놓고 recall()로 돌려받는다.

const PATH := "user://memory.json"
const VERSION := 1
const EVERY := 15.0

var _all := {}
var _wait := EVERY


func _ready() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if found is Dictionary and found.get("version") == float(VERSION):
		_all = found


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		save()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		save()


## 노드가 준비를 마친 뒤 부른다. 기억이 있으면 돌려준다
func keep(node: Node, key: String) -> void:
	node.set_meta("memory_key", key)
	node.add_to_group("remembers")
	if _all.get(key) is Dictionary:
		node.recall(_all[key])


func save() -> void:
	_wait = EVERY
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("remembers"):
		_all[node.get_meta("memory_key")] = node.remember()
	_all["version"] = VERSION
	# 쓰는 도중에 꺼져도 예전 기억이 남도록 새 파일에 쓰고 바꿔치기한다
	var file := FileAccess.open(PATH + ".new", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_all))
	file.close()
	DirAccess.rename_absolute(PATH + ".new", PATH)
