class_name Resident
extends Node3D
## 도구(art/people/resident.py)로 만든 주민. 모습, 말, 하루를 모두 residents/<who>.json에서 읽는다.

const FOLDER := "res://people/residents/"
const FAR := 46.0                ## 이보다 멀면 그리지 않는다

@export var who := "helga"

const COME := 19.0               ## 플레이어가 이만큼 다가오면 자세한 모형을 불러온다
const SUDDEN := 9.0              ## 이 안에서 갑자기 나타나면 다 불러올 때까지 기다린다
const GONE := 29.0               ## 이만큼 멀어지면 자세한 모형을 내려놓는다

static var _specs := {}
static var _loading := 0         # 한꺼번에 여럿을 불러오지 않는다

var _figure: Node3D
var _parts: Array[Node] = []     # 자세한 모형의 조각들
var _asked := false
var _files := PackedStringArray()     # 자세한 모형에 쓰는 파일들
var _got := {}                        # 그 가운데 읽어 둔 것
var _sent := {}                       # 뒤에서 읽는 중인 것
var _look_in := randf() * 0.4


static func spec(name: String) -> Dictionary:
	if not _specs.has(name):
		_specs[name] = load(FOLDER + name + ".json").data
	return _specs[name]


static func is_known(name: String) -> bool:
	return ResourceLoader.exists(FOLDER + name + ".json")


## 허리 왼쪽에 칼을 찬다
func _gird() -> void:
	var hold: Node3D = $Body.add_holder("hips", Vector3(0.205, 0.055, 0.035))
	var sword: Node3D = load("res://people/models/sword.glb").instantiate()
	PersonLook.dress(sword, "sword")
	hold.add_child(sword)
	sword.rotation = Vector3(0.42, 0.10, 0.10)
	for mesh: GeometryInstance3D in sword.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = FAR


func _ready() -> void:
	var me := spec(who)
	if me.has("talk"):               # 저마다 다르게 말하는 사람은 따로 쓴 말의 흐름을 쓴다
		$Talk.set_script(load("res://people/%s_talk.gd" % me.talk))
	if me.has("errand"):
		$Errand.set_script(load("res://people/%s_errand.gd" % me.errand))
	_figure = PersonLook.make_far(who)
	_figure.name = "Model"   # 빵집이 안 보이는 사람을 감출 때 찾는 이름
	add_child(_figure)
	$Body.setup(_figure, $Voice, who, true)
	Cape.hang($Body.skeleton, $Body.skeleton.get_node("whole").skin, who, self)
	$Body.ease = me.make.get("lids", 0.15)
	$Talk.title = me.title
	$Talk.moods = {}
	for topic: String in me.lines:
		for i in me.lines[topic].size():
			$Talk.moods["%s_%d" % [topic, i]] = me.moods[topic]
	$Talk.topics = me.topics
	$Talk.setup($Body, $Ui, "res://people/talk/%s/" % who, who)
	if $Errand is ResidentErrand:
		$Errand.day = me.day
		$Errand.home = me.home
		$Errand.inn = me.get("inn", {})
		$Errand.pace = me.get("speed", 1.0)
	if me.has("night"):
		$Errand.night = me.night
	if me.get("sword", false):
		_gird()
	var works := {}
	for place: Dictionary in me.day:
		for move: String in place.do:
			if WorkTool.BLOWS.has(move):
				works[move] = true
	if not works.is_empty():
		$Errand.work_tool = WorkTool.new()
		add_child($Errand.work_tool)
		$Errand.work_tool.setup($Body, $Errand, works.keys(), me.get("anvil", false))
	if me.get("lute", false):
		var lute := Lute.new()
		add_child(lute)
		lute.setup($Body, $Errand)
		$Errand.lute = lute
	_begin.call_deferred()


func _begin() -> void:
	$Errand.setup($Body, $Talk)


## 자세한 모형은 가까이 있을 때만 갖고 있는다. 사람이 아무리 많아도 곁에 있는 몇 명만 무겁다
func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = 0.03 if _asked else 0.4
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var away := global_position.distance_to(player.global_position) if visible else INF
	if _parts.is_empty():
		if not _asked and away < COME and (_loading < 2 or away < SUDDEN):
			_asked = true
			_loading += 1
			_files = PersonLook.needs(who)
			_got.clear()
		if _asked:
			_fetch(away < SUDDEN)
	elif away > GONE and not $Talk.is_busy():
		_take_off()


## 쓸 파일을 한 번에 몇 개씩 뒤에서 읽는다. now면 남은 것을 기다려서라도 다 읽는다
func _fetch(now: bool) -> void:
	for file: String in _files:
		if _got.has(file):
			continue
		if _sent.has(file):
			var state := ResourceLoader.load_threaded_get_status(file)
			if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS and not now:
				continue
			_sent.erase(file)       # 같은 파일을 다른 사람이 먼저 받아 갔을 수도 있다
			_got[file] = ResourceLoader.load_threaded_get(file) if state in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED] else load(file)
		elif now or ResourceLoader.has_cached(file):
			_got[file] = load(file)
		elif _sent.size() < 4 and ResourceLoader.load_threaded_request(file) == OK:
			_sent[file] = true
	if _got.size() < _files.size():
		return
	_asked = false
	_loading -= 1
	_put_on(_got[_files[0]])
	_got.clear()


func _exit_tree() -> void:
	for file: String in _sent:
		ResourceLoader.load_threaded_get(file)
	if _asked:
		_asked = false
		_loading -= 1


func _put_on(scene: PackedScene) -> void:
	var model: Node3D = scene.instantiate()
	PersonLook.dress(model, who)
	for mesh: GeometryInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = FAR
	PersonLook.lighten(model, who)
	var skeleton: Skeleton3D = $Body.skeleton
	var whole: MeshInstance3D = skeleton.get_node("whole")
	for node in model.find_children("*", "MeshInstance3D", true, false):
		if node.name == "whole":
			continue
		node.owner = null
		node.get_parent().remove_child(node)
		skeleton.add_child(node)
		_parts.append(node)
	model.free()
	whole.visibility_range_begin = PersonLook.FAR_FROM
	$Body.see_faces(_parts)


func _take_off() -> void:
	$Body.see_faces([])
	for part in _parts:
		part.queue_free()
	_parts.clear()
	$Body.skeleton.get_node("whole").visibility_range_begin = 0.0
	PersonLook.forget(who)
