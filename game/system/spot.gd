class_name Spot
extends Node3D
## 다가가 바라보면 단추가 뜨는 자리. 여러 곳이 가까이 있으면 가장 똑바로 보는 곳의 단추만 보여 준다.

signal used

const FACING := 0.80             ## 이만큼 화면 가운데에 있어야 한다

static var _all: Array[Spot] = []
static var _button: Button
static var _best: Spot
static var _frame := -1
static var hushed := false       ## 다른 일을 하는 동안에는 단추를 모두 감춘다

var reach := 1.7
var always := Callable()         ## 참이면 어디를 보든 이 단추를 보여 준다
var label := Callable()          ## 지금 단추에 쓸 글. 빈 글이면 단추를 감춘다


func _init(at := Vector3.ZERO, how_far := 1.7, text := Callable()) -> void:
	position = at
	reach = how_far
	label = text


func _enter_tree() -> void:
	_all.append(self)


func _exit_tree() -> void:
	_all.erase(self)


func _ready() -> void:
	if not is_instance_valid(_button):
		var layer := CanvasLayer.new()
		layer.layer = 9
		_button = UiStyle.button("")
		UiStyle.place_action(_button, 1)
		_button.visible = false
		_button.pressed.connect(func() -> void:
			if is_instance_valid(_best):
				_best.used.emit())
		layer.add_child(_button)
		get_tree().root.add_child.call_deferred(layer)


func _process(_delta: float) -> void:
	if _frame == Engine.get_process_frames():
		return
	_frame = Engine.get_process_frames()
	var player := get_tree().get_first_node_in_group("player")
	_best = null
	var bag := get_tree().get_first_node_in_group("bag_menu")
	if hushed or bag != null and bag.is_open():
		_button.visible = false
		return
	var text := ""
	var closest := FACING
	if player != null:
		var eye: Vector3 = player.eye_position()
		for spot in _all:
			if spot.always.is_valid() and spot.always.call():
				_best = spot
				text = spot.label.call()
				break
			if eye.distance_to(spot.global_position) > spot.reach:
				continue
			var facing: float = player.facing(spot.global_position)
			if facing <= closest:
				continue
			var words: String = spot.label.call()
			if words:
				closest = facing
				text = words
				_best = spot
	_button.visible = _best != null
	if _best != null:
		_button.text = text
		UiStyle.keep_clear(_button, 1, player)
