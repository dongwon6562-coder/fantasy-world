class_name RiverLand
extends Node3D
## 큰 강에서 살아 움직이는 것들: 매어 둔 배와 배에 오르고 내리는 단추.

const MOORED := {"rafters": [Vector2(-1786, -640), PI]}      ## 배를 매어 둔 자리와 뱃머리의 방향

static var here: RiverLand

var boats := {}
var _board := UiStyle.button("배에 오르기")
var _stand := UiStyle.button("일어서기")
var _left := {}                  # 두고 온 배의 자리
var _look := 0.0
var _player: CharacterBody3D


func _ready() -> void:
	here = self
	name = "RiverLand"
	Rowboat.rowed = 0.0
	Rowboat.near = null
	Memory.keep(self, "river")
	var layer := CanvasLayer.new()
	layer.layer = 9
	for one: Array in [[_board, 236, _press], [_stand, 296, _press_stand]]:
		var button: Button = one[0]
		button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		button.offset_left = -UiStyle.MARGIN - 200
		button.offset_right = -UiStyle.MARGIN - 76
		button.offset_top = -one[1]
		button.offset_bottom = -one[1] + 50
		button.visible = false
		button.pressed.connect(one[2])
		layer.add_child(button)
	add_child(layer)


func remember() -> Dictionary:
	var kept := _left.duplicate()
	for key: String in boats:
		kept[key] = [boats[key].global_position.x, boats[key].global_position.z, boats[key].heading]
	return {boats = kept, rowed = Rowboat.rowed}


func recall(kept: Dictionary) -> void:
	_left = kept.get("boats", {})
	Rowboat.rowed = kept.get("rowed", 0.0)
	for key: String in boats:
		boats[key].queue_free()
	boats.clear()


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.15
	var at := Vector2(_player.global_position.x, _player.global_position.z)
	for key: String in MOORED:
		var kept: Array = _left.get(key, [MOORED[key][0].x, MOORED[key][0].y, MOORED[key][1]])
		var spot: Vector2 = Vector2(boats[key].global_position.x, boats[key].global_position.z) if boats.has(key) else Vector2(kept[0], kept[1])
		var away := spot.distance_to(at)
		if away < 220.0 and not boats.has(key) and Wilds.water_at(Vector3(spot.x, 0, spot.y)) > -INF:
			var boat := Rowboat.new()
			boat.key = key
			add_child(boat)
			boat.set_at(spot, kept[2])
			boats[key] = boat
		elif away > 300.0 and boats.has(key):
			_left[key] = [spot.x, spot.y, boats[key].heading]
			boats[key].queue_free()
			boats.erase(key)
	Rowboat.near = null
	for key: String in boats:
		var boat: Rowboat = boats[key]
		if boat._player != null and (boat.aboard or boat.can_board()) and (Rowboat.near == null or boat.aboard):
			Rowboat.near = boat
	var near := Rowboat.near
	var busy := Indoors.now() != ""
	_board.visible = near != null and not busy
	_stand.visible = near != null and not busy and (near.aboard or near.standing)
	if near != null:
		_board.text = "배에서 내리기" if near.aboard else "노 잡기" if near.standing else "배에 오르기"
		_stand.text = "일어서기" if near.aboard else "배에서 내리기"


func _press() -> void:
	var boat := Rowboat.near
	if boat == null:
		return
	if boat.aboard:
		boat.leave()
	else:
		boat.board()
	_look = 0.0


func _press_stand() -> void:
	var boat := Rowboat.near
	if boat == null:
		return
	if boat.aboard:
		boat.stand()
	else:
		boat.leave()
	_look = 0.0
