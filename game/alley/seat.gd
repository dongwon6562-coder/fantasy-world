class_name Seat
extends Node3D
## 문 옆의 의자, 내 방의 걸상. 앉아서 쉬면서 시간을 흘려보낼 수 있다.

const VIEW := Vector3(0.36, 0.10, -0.93)     ## 앉으면 바라보는 쪽: 골목 끝과 해 지는 하늘
const HURRY := 22.0
const ARRIVALS := {"nightfall": "해가 담장 너머로 넘어간다.", "night": "밤이 깊었다. 풀벌레가 운다.", "dawn": "하늘 끝이 밝아 온다.", "morning": "해가 떴다. 아침 공기가 차다.", "day": "해가 높이 올랐다.", "dusk": "골목에 노을이 든다."}

var view := VIEW                 ## 앉아서 바라보는 쪽

var _pass: Button
var _sitting := false
var _from := Vector3.ZERO        # 앉기 전에 서 있던 자리
var _seen := 0


func _ready() -> void:
	add_to_group("seat")
	var spot := Spot.new(Vector3(0, 0.45, 0), 1.9, func() -> String: return "일어나기" if _sitting else "앉아서 쉬기" if get_tree().get_first_node_in_group("player").held_load() == null else "")
	spot.used.connect(_toggle)
	spot.always = func() -> bool: return _sitting
	add_child(spot)
	var layer := CanvasLayer.new()
	layer.layer = 9
	_pass = UiStyle.button("시간 보내기")
	UiStyle.place_action(_pass, 0)
	_pass.visible = false
	_pass.pressed.connect(_hurry)
	layer.add_child(_pass)
	add_child(layer)


func _process(_delta: float) -> void:
	if Day.part == _seen:
		return
	_seen = Day.part
	if Day.hurry > 1.0 and _sitting:
		var now: String = Day.PARTS[Day.part][0]
		get_tree().call_group("notice", "tell", ARRIVALS[now])
		if now in ["night", "morning", "dusk"]:   # 한밤중, 아침, 노을에 닿으면 다시 제 빠르기로 흐른다
			_slow_down()


## 무슨 일이 생기면 시간을 보내던 것을 멈춘다
func rouse() -> void:
	_slow_down()


func is_taken() -> bool:
	return _sitting


## 걸상을 옮겼다. to는 앉아서 볼 쪽
func move(at: Vector3, to: Vector3) -> void:
	position = at
	view = to.normalized()


func _toggle() -> void:
	var player := get_tree().get_first_node_in_group("player")
	_sitting = not _sitting
	_pass.visible = _sitting
	if _sitting:
		_from = player.global_position
		player.sit(global_position, view)
	else:
		_slow_down()
		player.stand(_from)


func _hurry() -> void:
	if Day.hurry > 1.0:
		_slow_down()
		return
	if get_tree().get_first_node_in_group("wolf").is_here():
		get_tree().call_group("notice", "tell", "늑대가 가까이 있다. 쉴 수 없다.")
		return
	Day.hurry = HURRY
	_pass.text = "잠시 멈추기"


func _slow_down() -> void:
	Day.hurry = 1.0
	_pass.text = "시간 보내기"
