class_name WildFolk
extends Node3D
## 넓은 땅의 이름 없는 사람. 밀밭 마을의 일꾼과 길가 여관의 손님이다. 정한 자리에 서거나 앉아 일하고 쉬고, 다가가면 돌아본다. 말은 하지 않는다.
## 모형은 큰 도시 사람의 것에 다른 빛깔을 입혀 쓰고, 플레이어가 가까이 왔을 때만 불러온다.

const COME := 44.0
const GONE := 56.0

var who := ""
var place := {}                  ## at, look, 앉으면 seat, sit, table. inn이면 여관 안, room이면 그 방(VillageRoom) 안의 자리. y 나무 위 마루처럼 땅이 아닌 데의 높이, dye 옷 빛깔, do 몸짓, chat 곁의 사람과 이야기한다

var _body: PersonBody
var _model: Node3D
var _voice := AudioStreamPlayer3D.new()
var _ahead: Ahead
var _look_in := randf() * 0.4
var _act_in := randf_range(2.0, 9.0)
var _wall := StaticBody3D.new()


func _init(name: String, where: Dictionary) -> void:
	who = name
	place = where


func _spot(at: Array) -> Vector3:
	var room := Indoors.key(place)
	return Indoors.spot(room, at[0], at[1]) if room else Vector3(at[0], place.y, at[1]) if place.has("y") else Wilds.on(at[0], at[1])


func _ready() -> void:
	position = _spot(place.at)
	var shape := CollisionShape3D.new()
	var tube := CapsuleShape3D.new()
	tube.radius = 0.26
	tube.height = 1.7
	shape.shape = tube
	shape.position.y = 0.9
	_wall.add_child(shape)
	add_child(_wall)
	add_child(_voice)
	_show(false)


func _show(on: bool) -> void:
	visible = on
	_wall.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED


## 지금 나와 있을 때인가
func _is_out() -> bool:
	return Day.PARTS[Day.part][0] in place.when and Indoors.key(place) == Indoors.now() and (Indoors.now() != "" or not Weather.is_raining()) and Settlers.is_so(place.get("only", ""))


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
		if away < COME and _is_out():
			if _ahead == null:
				_ahead = Ahead.new(PersonLook.needs(who))
			if away < 12.0 or _ahead.is_ready():
				_put_on()
		return
	if away > GONE or not _is_out() and (away > 25.0 or Indoors.now() != Indoors.key(place) or player.facing(global_position + Vector3.UP) < 0.2):
		_leave()
		return
	_body.lag = 2 if away > 24.0 else 1 if away > PersonLook.FAR_FROM else 0
	_body.looking = away < 5.0 or place.has("chat")
	_body.target = player.eye_position() if away < 5.0 and fmod(Time.get_ticks_msec() / 1000.0 + position.x, 9.0) < 5.0 else _spot(place.look) + Vector3.UP * 1.5
	_act_in -= 0.25
	if _act_in > 0.0 or _body.is_acting():
		return
	_act_in = randf_range(5.0, 13.0)
	if place.has("chat"):            # 둘이 주고받는 손짓
		_body.feel = ["", "joy", "laugh"].pick_random()
		if PersonActs.SUITS.has(_body.feel):
			_body.act(PersonActs.SUITS[_body.feel].pick_random())
	elif not place.has("seat"):
		_body.gesture(place.get("do", ["loosen", "nod"]).pick_random())


func _put_on() -> void:
	_ahead = null
	_model = load("res://people/models/%s.glb" % who).instantiate()
	_model.name = "Model"
	add_child(_model)
	PersonLook.dress(_model, who)
	var dyed := {}
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = COME + 8.0
		if place.has("dye") and String(mesh.name).get_slice("__", 1) in ["shirt", "tunic", "gown", "skirt", "vest"]:
			var paint: Material = mesh.material_override
			if not dyed.has(paint):
				dyed[paint] = paint.duplicate()
				var dye: Color = place.dye
				dyed[paint].set_shader_parameter("tint", Vector3(dye.r, dye.g, dye.b))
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
	var at := _spot(place.at)
	var way := _spot(place.look) - at
	_show(true)
	_body.walk.stand_at(at + Vector3.UP * 0.3, atan2(way.x, way.z))
	if place.has("seat"):
		way = _spot(place.look) - _spot(place.seat)
		_body.walk.sit(_spot(place.seat), atan2(way.x, way.z), place.sit, true, 9.0 if place.has("table") else -2.0)
		_body.rest_hands = PersonErrand.resting(place)


func _leave() -> void:
	_body.queue_free()
	_model.queue_free()
	_body = null
	_model = null
	_show(false)
	PersonLook.forget(who)
