extends CanvasLayer
## 대화 화면. 아래쪽 자막, 오른쪽 선택지, 말 걸기 단추.

signal prompt_pressed
signal choice_pressed(index: int)
signal skip_pressed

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


## 자막이 떠 있는가
var speaking := false


func show_line(who: String, text: String) -> void:
	speaking = true
	_name.text = who
	_text.text = text
	_fade(_line, true)
	# 글자가 말하는 빠르기로 나타난다
	_text.visible_ratio = 0.0
	var tween := create_tween()
	tween.tween_property(_text, "visible_ratio", 1.0, text.length() * 0.045)


func hide_line() -> void:
	speaking = false
	_fade(_line, false)


func show_prompt(on: bool) -> void:
	_fade(_prompt, on)


func show_choices(texts: Array) -> void:
	for child in _choices.get_children():
		child.queue_free()
	for i in texts.size():
		var button := UiStyle.button(texts[i], HORIZONTAL_ALIGNMENT_LEFT)
		button.custom_minimum_size = Vector2(250, 44)
		button.pressed.connect(func() -> void: choice_pressed.emit(i))
		_choices.add_child(button)
	_fade(_choices, true)
	get_tree().call_group("beside_choices", "make_room", true)


func hide_choices() -> void:
	_fade(_choices, false)
	get_tree().call_group("beside_choices", "make_room", false)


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
	box.offset_left = UiStyle.MARGIN * 1.6
	box.offset_right = -UiStyle.MARGIN * 1.6
	box.offset_top = 26
	box.offset_bottom = -18
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	_line.add_child(box)
	_name = UiStyle.label(UiStyle.BOLD, 14, UiStyle.GOLD)
	_text = UiStyle.label(UiStyle.REGULAR, 18, UiStyle.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	top.add_child(_name)
	var notice := UiStyle.label(UiStyle.REGULAR, 10, Color(UiStyle.INK, 0.55))
	notice.text = "AI로 만든 목소리"
	notice.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(notice)
	box.add_child(_text)
	_start_hidden(_line)


func _build_prompt() -> void:
	_prompt = UiStyle.button("말 걸기")
	UiStyle.place_action(_prompt, 0)
	_prompt.pressed.connect(func() -> void: prompt_pressed.emit())
	add_child(_prompt)
	Coach.mark(_prompt, "talk")
	_start_hidden(_prompt)


func _build_choices() -> void:
	_choices = VBoxContainer.new()
	_choices.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_choices.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_choices.grow_vertical = Control.GROW_DIRECTION_BOTH
	_choices.offset_left = -UiStyle.MARGIN - 250
	_choices.offset_right = -UiStyle.MARGIN
	_choices.offset_top = -96
	_choices.offset_bottom = 96
	_choices.add_theme_constant_override("separation", 7)
	add_child(_choices)
	_start_hidden(_choices)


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
