class_name Sentry
extends Node3D
## 공작이 보낸 병사. 붉은 겉옷을 입고 창을 짚은 채 제자리를 지키며, 지나가는 사람을 눈으로 좇는다. 말은 하지 않는다.
## 모형은 도시 경비병의 것을 쓰고, 플레이어가 가까이 왔을 때만 불러온다.

const COME := 34.0
const GONE := 46.0
const RED := Color(0.150, 0.018, 0.014)

var who := "city25"
var home := Vector3.ZERO         ## 서는 자리
var look := Vector3.ZERO         ## 보는 곳
var coat := RED                  ## 겉옷의 빛깔

var _body: PersonBody
var _model: Node3D
var _voice := AudioStreamPlayer3D.new()
var _files := PackedStringArray()
var _asked := false
var _look_in := 0.0
var _act_in := randf_range(6.0, 14.0)


func _init(name: String, at: Vector3, toward: Vector3) -> void:
	who = name
	home = at
	look = toward


func _ready() -> void:
	position = home
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var tube := CapsuleShape3D.new()
	tube.radius = 0.26
	tube.height = 1.7
	shape.shape = tube
	shape.position.y = 0.9
	wall.add_child(shape)
	add_child(wall)
	add_child(_voice)


func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = 0.25
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var away := player.global_position.distance_to(global_position)
	if _body == null:
		if away < COME:
			_fetch(away < 12.0)
		return
	if away > GONE:
		_leave()
		return
	_body.lag = 2 if away > 24.0 else 1 if away > PersonLook.FAR_FROM else 0
	_body.looking = away < 6.5
	_body.target = player.eye_position()
	_body.feel = "stern" if away < 4.0 else ""
	_act_in -= 0.25
	if _act_in <= 0.0 and away > 3.0 and not _body.is_acting():
		_act_in = randf_range(9.0, 20.0)
		var can := ["nod", "loosen", "look", "shift"].filter(func(move: String) -> bool: return _body._moves.has(move))
		if not can.is_empty():
			_body.gesture(can.pick_random())


func _fetch(now: bool) -> void:
	if not _asked:
		_asked = true
		_files = PersonLook.needs(who)
		for file in _files:
			ResourceLoader.load_threaded_request(file)
	if not now:
		for file in _files:
			if ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return
	for file in _files:
		if ResourceLoader.load_threaded_get_status(file) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
			ResourceLoader.load_threaded_get(file)
	_asked = false
	_put_on()


func _put_on() -> void:
	_model = load("res://people/models/%s.glb" % who).instantiate()
	_model.name = "Model"
	add_child(_model)
	PersonLook.dress(_model, who)
	var dyed := {}
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = COME + 6.0
		if mesh.name.begins_with("cloth__shirt") or mesh.name.begins_with("cloth__tunic"):
			var paint: Material = mesh.material_override
			if not dyed.has(paint):
				dyed[paint] = paint.duplicate()
				dyed[paint].set_shader_parameter("tint", Vector3(coat.r, coat.g, coat.b))
			mesh.material_override = dyed[paint]
	PersonLook.lighten(_model, who)
	var whole := _model.find_child("whole", true, false) as MeshInstance3D
	if whole:
		whole.queue_free()
	_body = PersonBody.new()
	add_child(_body)
	_body.owner = self
	_body.setup(_model, _voice, who, true)
	_body.ease = Resident.spec(who).make.get("lids", 0.15)
	_body.habits = [""]
	var way := look - home
	_body.walk.stand_at(home, atan2(way.x, way.z))
	var spear := Polearm.new()
	spear.setup(_body)
	_body.add_child(spear)


func _leave() -> void:
	_body.queue_free()
	_model.queue_free()
	_body = null
	_model = null
	PersonLook.forget(who)


func _exit_tree() -> void:
	if _asked:
		for file in _files:
			ResourceLoader.load_threaded_get(file)
