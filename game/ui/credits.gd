extends CanvasLayer
## 오른쪽 위의 작은 단추로 여는 만든 재료와 라이선스 화면.

const CLOSED := 20
const OPEN := 23                 ## 펼치면 메뉴 단추보다 위로 온다

var _panel: Panel


func _ready() -> void:
	layer = CLOSED
	var open := UiStyle.button("i")
	open.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	open.offset_left = -UiStyle.MARGIN - 34
	open.offset_right = -UiStyle.MARGIN
	open.offset_top = 10
	open.offset_bottom = 52
	open.modulate.a = 0.7
	open.pressed.connect(_toggle)
	add_child(open)


func _toggle() -> void:
	if _panel == null:
		_build()
	else:
		_panel.visible = not _panel.visible
	layer = OPEN if _panel.visible else CLOSED


func _build() -> void:
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.panel(0.93))
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = UiStyle.MARGIN
	_panel.offset_right = -UiStyle.MARGIN
	_panel.offset_top = 16
	_panel.offset_bottom = -16
	add_child(_panel)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 22
	scroll.offset_right = -110
	scroll.offset_top = 14
	scroll.offset_bottom = -14
	_panel.add_child(scroll)
	var texts: Dictionary = load("res://ui/licenses.json").data
	var label := UiStyle.label(UiStyle.REGULAR, 14, UiStyle.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = "\n\n\n".join([texts.credits, "Google GNM\n" + texts.apache, texts.ofl, "Godot Engine\n" + Engine.get_license_text()])
	scroll.add_child(label)
	var close := UiStyle.button("닫기")
	close.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	close.offset_left = -96
	close.offset_right = -14
	close.offset_top = 14
	close.offset_bottom = 54
	close.pressed.connect(_toggle)
	_panel.add_child(close)
