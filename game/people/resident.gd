class_name Resident
extends Node3D
## 도구(art/people/resident.py)로 만든 주민. 모습, 말, 하루를 모두 residents/<who>.json에서 읽는다.

const FOLDER := "res://people/residents/"
const FAR := 46.0                ## 이보다 멀면 그리지 않는다

@export var who := "helga"

static var _specs := {}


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
	var model: Node3D = load("res://people/models/%s.glb" % who).instantiate()
	model.name = "Model"   # 빵집이 안 보이는 사람을 감출 때 찾는 이름
	add_child(model)
	PersonLook.dress(model, who)
	for mesh: GeometryInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = FAR
	PersonLook.lighten(model, who)
	$Body.setup(model, $Voice, who, true)
	$Body.ease = me.make.get("lids", 0.15)
	$Talk.title = me.title
	$Talk.moods = {}
	for topic: String in me.lines:
		for i in me.lines[topic].size():
			$Talk.moods["%s_%d" % [topic, i]] = me.moods[topic]
	$Talk.topics = me.topics
	$Talk.setup($Body, $Ui, "res://people/talk/%s/" % who, who)
	$Errand.day = me.day
	$Errand.home = me.home
	$Errand.inn = me.get("inn", {})
	$Errand.pace = me.get("speed", 1.0)
	if me.has("night"):
		$Errand.night = me.night
	if me.get("sword", false):
		_gird()
	_begin.call_deferred()


func _begin() -> void:
	$Errand.setup($Body, $Talk)
