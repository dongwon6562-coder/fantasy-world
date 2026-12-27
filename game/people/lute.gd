class_name Lute
extends Node3D
## 음유시인의 류트. 노래하는 자리에 서면 안고 타고, 걷거나 이야기할 때는 등에 멘다(가락과 모형은 art/people/lute.py).

const TUNES := ["res://people/sounds/lute_1.ogg", "res://people/sounds/lute_2.ogg"]
const REST := Vector2(6.0, 16.0) ## 한 곡을 마치고 쉬는 시간
const NECK := Vector3(0.42, -0.02, -0.02)        ## 왼손이 쥐는 자리. 류트에서 본 자리
const STRINGS := Vector3(-0.07, 0.0, 0.05)

var _body: PersonBody
var _errand: ResidentErrand
var _front: Node3D
var _back: Node3D
var _sound := AudioStreamPlayer3D.new()
var _wait := 1.5
var _strum := 0.0
var _next := 0
var _much := 0.0                 # 류트를 안은 정도
var _beat := 0.0
var _led := false                # 축제의 춤곡에 맞춰 손을 놀린다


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


## 왼손은 목을 감싸 쥐고 오른손은 줄 위에 둔다. 타는 동안 오른손이 줄을 쓸어내린다
func _hold(on: bool, delta: float) -> void:
	var before := _much
	_much = move_toward(_much, float(on), delta / 0.4)
	if _much <= 0.0 and before <= 0.0:       # 들고 있지 않으면 손은 다른 일에 쓴다
		return
	if _much <= 0.0:
		_body.grasp.erase("left")
		_body.grasp.erase("right")
		return
	_beat += delta if is_playing() or _led else 0.0
	var from := _body.skeleton.global_transform.affine_inverse() * _front.global_transform
	var fret := NECK + Vector3(0.05 * sin(_beat * 0.9) * sin(_beat * 0.37), 0, 0)
	var sweep := Vector3(0.012 * sin(_beat * 2.1), 0.028 * sin(_beat * 7.8), 0.0) if is_playing() or _led else Vector3.ZERO
	_body.grasp.left = {at = from * fret, along = from.basis * Vector3(1.0, 0.0, 0.15), much = _much, fist = 0.72}
	_body.grasp.right = {at = from * (STRINGS + sweep), much = _much, fist = 0.42}


## 다 같이 부르는 춤곡을 타고 있는가
func is_singing_along() -> bool:
	return is_playing() and _sound.stream.resource_path == Tavern.SONG


func is_paused() -> bool:
	return _sound.playing and _sound.stream_paused


func is_playing() -> bool:
	return _sound.playing and not _sound.stream_paused


## 축제의 악사로 탄다
func _perform(guest: Guest, delta: float) -> void:
	var on: bool = guest.place.get("tune", false) and guest.is_free() and _body.walk.sitting > 0.9
	if _sound.playing:
		_sound.stop()
	_front.visible = on
	_back.visible = not on
	_led = on and get_tree().get_first_node_in_group("feast").is_dancing()
	_hold(on, delta)


func _process(delta: float) -> void:
	if _body == null:
		return
	var place: Dictionary = _errand._seat() if _errand.doing == "inn" else _errand.day[_errand._index] if _errand.doing == "day" else {}
	var guest := _errand.guest
	var camping := guest is Companion
	if guest != null and not camping:                # 축제에서는 가락을 축제가 맡고, 류트는 손만 놀린다
		_perform(guest, delta)
		return
	var ready: bool = place.get("tune", false) and not _errand._going and not Weather.is_raining() or place.get("tune", false) and _errand.doing == "inn" and not _errand._going
	if camping:                      # 모닥불 곁에서 청하면 한 곡 탄다
		ready = guest.place.get("tune", false) and _body.walk.sitting > 0.95
	var free: bool = ready and not _body.is_talking() and not _errand._talk.is_busy() and _errand._talk.partner == null
	_front.visible = ready
	_back.visible = not ready
	_sound.global_position = _body.chest()
	_sound.bus = _body.bus()
	_sound.stream_paused = _sound.playing and not free and ready
	if not ready and _sound.playing:
		_sound.stop()
		_wait = REST.x
	_hold(ready, delta)
	if not free:
		return
	if not _sound.playing and not _sound.stream_paused:
		_wait -= delta
		if _wait <= 0.0:
			var tavern: Tavern = get_tree().get_first_node_in_group("tavern")
			var together: bool = TUNES[_next] == Tavern.SONG and _errand.is_at_inn()
			if together and tavern.call_song(_errand):
				_wait = 0.4
				return
			_wait = randf_range(REST.x, REST.y)
			_sound.stream = load(TUNES[_next])
			_next = (_next + 1) % TUNES.size()
			_sound.play()
			if together:
				tavern.start_song(_errand)
			_strum = 0.0
		return
	_strum -= delta
	if _strum <= 0.0:
		_strum = 3.2
		_body.gesture("strum")
