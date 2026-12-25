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


func _ready() -> void:
	var me := spec(who)
	var model: Node3D = load("res://people/models/%s.glb" % who).instantiate()
	model.name = "Model"   # 빵집이 안 보이는 사람을 감출 때 찾는 이름
	add_child(model)
	PersonLook.dress(model, who)
	for mesh: GeometryInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = FAR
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
	$Errand.pace = me.get("speed", 1.0)
	_begin.call_deferred()


func _begin() -> void:
	$Errand.setup($Body, $Talk)
