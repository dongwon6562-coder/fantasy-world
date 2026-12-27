extends Node
## 세상이 기억하는 것. 앱을 껐다 켜도 이어지고(자동 저장), 원하는 때를 칸에 따로 남겨 두었다가 돌아갈 수 있다.
## "remembers" 그룹의 노드는 remember()로 기억할 것을 내놓고 recall()로 돌려받는다.

const PATH := "user://memory.json"
const SLOT := "user://save_%d.json"
const PICTURE := "user://save_%d.jpg"
const SLOTS := 3
const VERSION := 1
const EVERY := 15.0
const BEFORE := 0                ## 누가 다치기 바로 전을 저절로 남겨 두는 칸
const INCIDENT := 90.0           ## 이 안에 잇달아 벌어진 일은 한 사고로 본다

var _all := {}
var _wait := EVERY
var risky := false               ## 늑대에게 쫓기는 동안에는 저절로 저장하지 않는다
var _incident := -INF            # 마지막으로 남겨 둔 때
var _changing := false           # 다른 때로 넘어가는 동안에는 저장하지 않는다


func _ready() -> void:
	_all = _read(PATH)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		save()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		save()


## 이어서 하는 세상인가
func has_past() -> bool:
	return not _all.is_empty()


func knows(key: String) -> bool:
	return _all.has(key)


## 노드가 준비를 마친 뒤 부른다. 기억이 있으면 돌려준다
func keep(node: Node, key: String) -> void:
	node.set_meta("memory_key", key)
	node.add_to_group("remembers")
	if _all.get(key) is Dictionary:
		node.recall(_all[key])


## 자동 저장
func save() -> void:
	_wait = EVERY
	if _changing or risky or not is_inside_tree():
		return
	_gather()
	_write(PATH, _all)


## 칸에 저장한다. 잘 저장했으면 참
func save_slot(slot: int, title: String, picture: Image) -> bool:
	_gather()
	var kept := _all.duplicate(true)
	kept["title"] = title
	kept["time"] = Time.get_datetime_string_from_system()
	if not _write(SLOT % slot, kept):
		return false
	if picture != null:
		picture.save_jpg(PICTURE % slot, 0.85)
	return true


## 사고가 나기 바로 전을 남긴다. 한 사고가 이어지는 동안에는 처음 것을 지킨다
func keep_before() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _incident > INCIDENT:
		save_slot(BEFORE, "사고가 나기 전", null)
	_incident = now


## 칸에 담긴 것: {title, time}. 비었으면 빈 사전
func look_into(slot: int) -> Dictionary:
	return _read(SLOT % slot)


func picture_of(slot: int) -> Texture2D:
	if not FileAccess.file_exists(PICTURE % slot):
		return null
	var image := Image.load_from_file(PICTURE % slot)
	return ImageTexture.create_from_image(image) if image != null else null


## 칸에 담긴 때로 돌아간다. 읽을 수 없으면 거짓
func load_slot(slot: int) -> bool:
	var kept := _read(SLOT % slot)
	if kept.is_empty():
		return false
	_change_to(kept)
	return true


## 저절로 저장된 마지막 때로 돌아간다. 쓰러졌을 때 쓴다
func go_back() -> void:
	_change_to(_read(PATH))


## 모두 잊고 처음부터 시작한다. 칸에 저장한 것은 남는다
func start_over() -> void:
	_change_to({})


func _change_to(kept: Dictionary) -> void:
	_changing = true
	risky = false
	_incident = -INF
	_all = kept
	_all.erase("title")
	_all.erase("time")
	# 장면은 새로 만들지만 자동 로드 노드는 남아 있으므로 직접 되돌린다
	for node in get_tree().root.get_children():
		if node.has_meta("memory_key") and node != get_tree().current_scene:
			node.recall(_all.get(node.get_meta("memory_key"), {}))
	get_tree().paused = false
	get_tree().reload_current_scene()
	await get_tree().scene_changed
	await get_tree().create_timer(0.5).timeout
	_changing = false
	save()


func _gather() -> void:
	for node in get_tree().get_nodes_in_group("remembers"):
		_all[node.get_meta("memory_key")] = node.remember()
	_all["version"] = VERSION


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return found if found is Dictionary and found.get("version") == float(VERSION) else {}


## 쓰는 도중에 꺼져도 예전 기억이 남도록 새 파일에 쓰고 바꿔치기한다
func _write(path: String, kept: Dictionary) -> bool:
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(JSON.stringify(kept))
	file.close()
	return written and DirAccess.rename_absolute(path + ".new", path) == OK
