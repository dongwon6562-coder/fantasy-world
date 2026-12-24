extends CanvasLayer
## 대화 화면. 아래쪽 자막, 오른쪽 선택지, 말 걸기 단추.

signal prompt_pressed
signal choice_pressed(index: int)
signal skip_pressed

const INK := Color(1.0, 0.965, 0.90)
const GOLD := Color(0.96, 0.78, 0.50)
const MARGIN := 72.0             ## iPhone의 둥근 모서리와 카메라를 피하는 여백

var _regular: Font = load("res://ui/GowunBatang-Regular.ttf")
var _bold: Font = load("res://ui/GowunBatang-Bold.ttf")
var _line: Control
var _name: Label
var _text: Label
var _prompt: Button
var _choices: VBoxContainer
var _fades := {}


func _ready() -> void:
	_build_line()
	_build_prompt()
	_build_choices()


func show_line(who: String, text: String) -> void:
	_name.text = who
	_text.text = text
	_fade(_line, true)
	# 글자가 말하는 빠르기로 나타난다
	_text.visible_ratio = 0.0
	var tween := create_tween()
	tween.tween_property(_text, "visible_ratio", 1.0, text.length() * 0.045)


func hide_line() -> void:
	_fade(_line, false)


func show_prompt(on: bool) -> void:
	_fade(_prompt, on)


func show_choices(texts: Array) -> void:
	for child in _choices.get_children():
		child.queue_free()
	for i in texts.size():
		var button := _make_button(texts[i], 17, HORIZONTAL_ALIGNMENT_LEFT)
		button.custom_minimum_size = Vector2(250, 44)
		button.pressed.connect(func() -> void: choice_pressed.emit(i))
		_choices.add_child(button)
	_fade(_choices, true)


func hide_choices() -> void:
	_fade(_choices, false)


func _build_line() -> void:
	_line = Control.new()
	_line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_line.offset_top = -118
	_line.gui_input.connect(_on_line_input)
	add_child(_line)
	# 글이 잘 읽히도록 아래쪽만 부드럽게 어둡게 한다
	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Color(0.05, 0.03, 0.02, 0.0), Color(0.05, 0.03, 0.02, 0.50), Color(0.05, 0.03, 0.02, 0.78)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0, 1)
	texture.width = 4
	shade.texture = texture
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_child(shade)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = MARGIN * 1.6
	box.offset_right = -MARGIN * 1.6
	box.offset_top = 26
	box.offset_bottom = -18
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	_line.add_child(box)
	_name = _make_label(_bold, 14, GOLD)
	_text = _make_label(_regular, 18, INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_name)
	box.add_child(_text)
	_start_hidden(_line)


func _build_prompt() -> void:
	_prompt = _make_button("말 걸기", 17, HORIZONTAL_ALIGNMENT_CENTER)
	_prompt.custom_minimum_size = Vector2(124, 46)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_prompt.offset_left = -MARGIN - 160
	_prompt.offset_right = -MARGIN - 36
	_prompt.offset_top = 26
	_prompt.offset_bottom = 72
	_prompt.pressed.connect(func() -> void: prompt_pressed.emit())
	add_child(_prompt)
	_start_hidden(_prompt)


func _build_choices() -> void:
	_choices = VBoxContainer.new()
	_choices.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_choices.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_choices.grow_vertical = Control.GROW_DIRECTION_BOTH
	_choices.offset_left = -MARGIN - 250
	_choices.offset_right = -MARGIN
	_choices.offset_top = -96
	_choices.offset_bottom = 96
	_choices.add_theme_constant_override("separation", 7)
	add_child(_choices)
	_start_hidden(_choices)


func _make_label(font: Font, size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_button(text: String, size: int, align: HorizontalAlignment) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = align
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", _regular)
	button.add_theme_font_size_override("font_size", size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, GOLD if "pressed" in state else INK)
	button.add_theme_stylebox_override("normal", _panel(0.62))
	button.add_theme_stylebox_override("hover", _panel(0.62))
	button.add_theme_stylebox_override("pressed", _panel(0.85))
	return button


func _panel(alpha: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.085, 0.055, 0.035, alpha)
	box.border_color = Color(GOLD, 0.55)
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	box.content_margin_left = 16
	box.content_margin_right = 16
	return box


func _start_hidden(control: Control) -> void:
	control.modulate.a = 0.0
	control.visible = false
	_fades[control] = false


func _fade(control: Control, on: bool) -> void:
	if _fades[control] == on:
		return
	_fades[control] = on
	if on:
		control.visible = true
	var tween := create_tween()
	tween.tween_property(control, "modulate:a", 1.0 if on else 0.0, 0.22)
	if not on:
		tween.tween_callback(func() -> void: control.visible = _fades[control])


func _on_line_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		skip_pressed.emit()
