class_name Notice
extends CanvasLayer
## 화면 가운데 아래에 잠깐 떴다 사라지는 혼잣말.

const ABOVE_LINE := 48.0
const ABOVE_BUTTONS := 26.0      ## 마법 단추와 겹치지 않게 띄운다

var _label: Label
var _tween: Tween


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
	_label.offset_top = -86 - up
	_label.offset_bottom = -56 - up


func tell(text: String) -> void:
	_label.text = text
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label, "modulate:a", 1.0, 0.3)
	_tween.tween_interval(2.4)
	_tween.tween_property(_label, "modulate:a", 0.0, 0.7)
