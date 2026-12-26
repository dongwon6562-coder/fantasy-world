class_name Lute
extends Node3D
## 음유시인의 류트. 노래하는 자리에 서면 안고 타고, 걷거나 이야기할 때는 등에 멘다(가락과 모형은 art/people/lute.py).

const TUNES := ["res://people/sounds/lute_1.ogg", "res://people/sounds/lute_2.ogg"]
const REST := Vector2(6.0, 16.0) ## 한 곡을 마치고 쉬는 시간

var _body: PersonBody
var _errand: ResidentErrand
var _front: Node3D
var _back: Node3D
var _sound := AudioStreamPlayer3D.new()
var _wait := 1.5
var _strum := 0.0
var _next := 0


func setup(body: PersonBody, errand: ResidentErrand) -> void:
	_body = body
	_errand = errand
	_front = _hang(Vector3(-0.06, -0.17, 0.215), Vector3(-0.16, 0.10, 0.36))
	_back = _hang(Vector3(0.05, -0.12, -0.185), Vector3(0.10, PI, 1.95))
	_sound.unit_size = 4.0
	_sound.max_distance = 30.0
	_sound.volume_db = -4.0
	add_child(_sound)


func _hang(at: Vector3, turn: Vector3) -> Node3D:
	var holder := _body.add_holder("spine_3", at)
	var lute: Node3D = load("res://people/models/lute.glb").instantiate()
	holder.add_child(lute)
	lute.rotation = turn
	PersonLook.dress(lute, "lute")
	for mesh: GeometryInstance3D in lute.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = 30.0
	return lute


func is_playing() -> bool:
	return _sound.playing and not _sound.stream_paused


func _process(delta: float) -> void:
	if _body == null:
		return
	var place: Dictionary = _errand._seat() if _errand.doing == "inn" else _errand.day[_errand._index] if _errand.doing == "day" else {}
	var ready: bool = place.get("tune", false) and not _errand._going and not _body.is_moving() and not Weather.is_raining() or place.get("tune", false) and _errand.doing == "inn" and not _errand._going
	var free: bool = ready and not _body.is_talking() and not _errand._talk.is_busy() and _errand._talk.partner == null
	_front.visible = ready
	_back.visible = not ready
	_sound.global_position = _body.chest()
	_sound.bus = _body.bus()
	_sound.stream_paused = _sound.playing and not free and ready
	if not ready and _sound.playing:
		_sound.stop()
		_wait = REST.x
	if not free:
		return
	if not _sound.playing and not _sound.stream_paused:
		_wait -= delta
		if _wait <= 0.0:
			_wait = randf_range(REST.x, REST.y)
			_sound.stream = load(TUNES[_next])
			_next = (_next + 1) % TUNES.size()
			_sound.play()
			_strum = 0.0
		return
	_strum -= delta
	if _strum <= 0.0:
		_strum = 3.2
		_body.gesture("strum")
