class_name Notice
extends CanvasLayer
## 화면 가운데 아래에 잠깐 떴다 사라지는 혼잣말.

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


func tell(text: String) -> void:
	_label.text = text
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label, "modulate:a", 1.0, 0.3)
	_tween.tween_interval(2.4)
	_tween.tween_property(_label, "modulate:a", 0.0, 0.7)
