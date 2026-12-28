class_name TalkUi
extends CanvasLayer
## 대화 화면. 아래쪽 자막, 오른쪽 선택지, 말 걸기 단추.

signal prompt_pressed
signal choice_pressed(index: int)
signal skip_pressed

var _line: Control
var _box := VBoxContainer.new()
var _shade := ShaderMaterial.new()
var _name: Label
var _text: Label
var _prompt: Button
var _choices: VBoxContainer
var _fades := {}

static var _seen: TalkUi    # 지금 자막을 띄운 화면. 자막은 한 번에 하나만 보인다


func _ready() -> void:
	_build_line()
	_build_prompt()
	_build_choices()


## 자막이 떠 있는가
var speaking := false


## held면 나와 나누는 말이라 누르면 넘어간다. 아니면 지나가며 하는 말이라, 그 자리를 눌러도 걷고 둘러볼 수 있다
func show_line(who: String, text: String, held := true) -> void:
	_box.mouse_filter = Control.MOUSE_FILTER_STOP if held else Control.MOUSE_FILTER_IGNORE
	speaking = true
	if is_instance_valid(_seen) and _seen != self:
		_seen._fade(_seen._line, false)
		_seen._line.visible = false
	_seen = self
	_find_room(text)
	_name.text = who
	_text.text = text
	_fade(_line, true)
	# 글자가 말하는 빠르기로 나타난다
	_text.visible_ratio = 0.0
	var tween := create_tween()
	tween.tween_property(_text, "visible_ratio", 1.0, text.length() * 0.045)


## 떠 있는 자막의 윗변이 화면 밑에서 얼마나 높은가
static func top() -> float:
	return _seen._line.offset_top + 22.0 if is_instance_valid(_seen) and _seen.speaking and _seen._line.visible else 0.0


## 마법을 여럿 배워 단추가 아래를 채우면, 자막은 단추 위로 올라간다
func _find_room(text: String) -> void:
	var raised := Magic.knows_wind or Magic.knows_ice or Magic.knows_heal
	var taken := UiStyle.taken(get_tree().get_first_node_in_group("player"))
	_box.offset_right = -maxf(taken, 272.0 if raised else 204.0)
	_box.offset_bottom = -80 if raised else -18
	_shade.set_shader_parameter("raised", raised)
	var lines := ceilf(text.length() * 16.5 / (get_viewport().get_visible_rect().size.x - UiStyle.MARGIN * 1.6 + _box.offset_right))
	_line.offset_top = _box.offset_bottom - 50.0 - 25.0 * maxf(lines, 2.0)


func hide_line() -> void:
	speaking = false
	_fade(_line, false)


func show_prompt(on: bool) -> void:
	if on:
		UiStyle.keep_clear(_prompt, 0, get_tree().get_first_node_in_group("player"))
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
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE      # 자막이 떠 있어도 옆과 밑의 단추는 눌린다
	add_child(_line)
	# 글이 잘 읽히도록 아래쪽만 부드럽게 어둡게 한다
	var shade := ColorRect.new()
	_shade.shader = load("res://ui/subtitle_shade.gdshader")
	shade.material = _shade
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_child(shade)
	var box := _box
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = UiStyle.MARGIN * 1.6
	box.offset_right = -204      # 오른쪽 아래 마법 단추 앞에서 줄을 바꾼다
	box.offset_top = 26
	box.offset_bottom = -18
	box.gui_input.connect(_on_line_input)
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
