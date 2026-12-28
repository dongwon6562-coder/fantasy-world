class_name Notice
extends CanvasLayer
## 화면 가운데 아래에 잠깐 떴다 사라지는 혼잣말.

const ABOVE_LINE := 48.0
const ABOVE_BUTTONS := 26.0      ## 마법 단추와 겹치지 않게 띄운다
const WEAPONS := 320.0           ## 무기를 든 동안에는 오른쪽의 단추들을 비켜 왼쪽에 쓴다

var _label: Label
var _tween: Tween
var _next := []                  # 앞의 말이 사라지기를 기다리는 말
var _ends := 0.0                 # 지금 말을 읽을 시간이 끝나는 때


func _init() -> void:
	layer = 8
	_label = UiStyle.label(UiStyle.REGULAR, 17, UiStyle.INK)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_label.offset_top = -86
	_label.offset_bottom = -56
	_label.modulate.a = 0.0
	add_child(_label)


func _ready() -> void:
	add_to_group("notice")


## 누가 말하고 있으면 자막 위로 비킨다
func _process(_delta: float) -> void:
	if _label.modulate.a <= 0.0:
		return
	var up := ABOVE_BUTTONS
	for person: PersonTalk in get_tree().get_nodes_in_group("talkers"):
		if person.is_showing_line():
			up = ABOVE_LINE
	var player := get_tree().get_first_node_in_group("player")
	_label.offset_right = -WEAPONS if player != null and (player.bow.out or player.blade.out) else 0.0
	_label.offset_top = -86 - up
	_label.offset_bottom = -56 - up


## 앞의 말을 읽을 틈도 없이 지우지 않는다. 밀린 말이 많으면 오래된 것부터 건너뛴다
func tell(text: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if text == _label.text and _label.modulate.a > 0.0 or text in _next:
		return
	if now < _ends:
		_next.append(text)
		if _next.size() > 3:
			_next.pop_front()
		return
	_say(text)


func _say(text: String) -> void:
	var time := clampf(1.3 + text.length() * 0.075, 2.2, 5.5)      # 긴 말은 오래 보여 준다
	_label.text = text
	_ends = Time.get_ticks_msec() / 1000.0 + time * 0.75
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label, "modulate:a", 1.0, 0.25)
	_tween.tween_interval(time)
	_tween.tween_callback(func() -> void:
		if not _next.is_empty():
			_say(_next.pop_front()))
	_tween.tween_property(_label, "modulate:a", 0.0, 0.7)
