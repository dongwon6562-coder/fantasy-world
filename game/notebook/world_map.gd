class_name WorldMap
extends Control
## 수첩의 "세상" 쪽: 아르벨론 대륙의 그림 지도와, 사람들에게 들은 이야기. 들어 본 적 없는 나라는 물음표로 남는다.
## 그림은 art/lore/continent.py가 그리고, 나라의 자리는 그 파일의 LANDS와 같다

const PICTURE := "res://notebook/continent.webp"
const LANDS := {"kardun": Vector2(0.40, 0.185), "ordenheim": Vector2(0.69, 0.185), "silvaren": Vector2(0.185, 0.445), "aurenfeld": Vector2(0.415, 0.655), "belmare": Vector2(0.245, 0.865), "azharan": Vector2(0.70, 0.80), "urgash": Vector2(0.845, 0.485), "caelum": Vector2(0.565, 0.44)}
const TALES := ["emperor", "age", "magic", "oldland"]        ## 지도 위에 자리가 없는 이야기
const SLIP := Vector2(270, 200)

var picked := ""

var _slip: Control


func _ready() -> void:
	clip_contents = true
	var sheet := TextureRect.new()
	sheet.texture = load(PICTURE)
	sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheet.size = size
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			_pick(""))
	add_child(sheet)
	for land: String in LANDS:
		_name_land(land)
	_name("아벤탈", Vector2(0.335, 0.605) * size, 17)
	var row := 0
	for tale: String in TALES:
		if not Lore.known.has(tale):
			continue
		var button := NoteStyle.button(Lore.ENTRIES[tale][0])
		button.add_theme_font_size_override("font_size", 19)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			(button.get_theme_stylebox(state) as StyleBoxFlat).bg_color = Color(0.93, 0.85, 0.68, 0.94)
			(button.get_theme_stylebox(state) as StyleBoxFlat).content_margin_top = 2
			(button.get_theme_stylebox(state) as StyleBoxFlat).content_margin_bottom = 2
		button.custom_minimum_size = Vector2(94, 34)
		button.size = Vector2(94, 34)
		button.position = Vector2(size.x - 400 + row * 98, size.y - 38)
		button.pressed.connect(_pick.bind(tale))
		add_child(button)
		row += 1
	_pick(picked)


## 지도에 손글씨로 적은 이름. 물감 위에서도 읽히게 종이 빛을 두른다
func _name(text: String, at: Vector2, points: int, color := NoteStyle.INK) -> Label:
	var made := NoteStyle.label(points, color, false)
	made.text = text
	made.add_theme_color_override("font_outline_color", Color(0.95, 0.89, 0.74, 0.92))
	made.add_theme_constant_override("outline_size", 7)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.size = Vector2(130, points + 6)
	made.position = at - Vector2(65, 0)
	add_child(made)
	return made


func _name_land(land: String) -> void:
	var known: bool = land == "aurenfeld" or Lore.known.has(land)
	var at: Vector2 = LANDS[land] * size
	_name(Lore.ENTRIES[land][0] if known else "?", at, 26 if known else 30, NoteStyle.INK if known else NoteStyle.FADED)
	if not known:
		return
	var touch := Button.new()            # 이름과 그 위의 성을 함께 누를 수 있다
	touch.flat = true
	touch.focus_mode = Control.FOCUS_NONE
	touch.size = Vector2(112, 84)
	touch.position = at - Vector2(56, 52)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		touch.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	touch.pressed.connect(_pick.bind(land))
	add_child(touch)


func _pick(entry: String) -> void:
	picked = entry
	if _slip != null:
		_slip.queue_free()
		_slip = null
	if entry == "":
		return
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.955, 0.895, 0.755, 0.98)
	paper.border_color = Color(NoteStyle.INK, 0.45)
	paper.set_border_width_all(1)
	paper.set_corner_radius_all(3)
	paper.shadow_color = Color(0.1, 0.05, 0.02, 0.4)
	paper.shadow_size = 8
	paper.shadow_offset = Vector2(1, 3)
	_slip = Panel.new()
	_slip.add_theme_stylebox_override("panel", paper)
	_slip.size = SLIP
	var left: bool = LANDS.get(entry, Vector2(1, 0)).x > 0.5       # 고른 나라를 가리지 않는 쪽
	_slip.position = Vector2(14.0 if left else size.x - SLIP.x - 14.0, size.y - SLIP.y - 48.0)
	_slip.rotation = deg_to_rad(-0.6 if left else 0.6)
	add_child(_slip)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(14, 6)
	scroll.size = SLIP - Vector2(26, 14)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_slip.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_theme_constant_override("separation", 3)
	scroll.add_child(box)
	_write(box, Lore.ENTRIES[entry][0], 27, NoteStyle.INK)
	_write(box, Lore.ENTRIES[entry][1], 21, NoteStyle.FADED)
	for one: String in Lore.known.get(entry, []):
		var who := one.get_slice(" ", 0)
		var words: String = Lore.NOTES[one]
		_write(box, words if who == "wall" else "%s: %s" % [PersonHarm.PEOPLE[who].get_slice(" ", 0), words], 21, NoteStyle.INK)


func _write(box: Control, text: String, points: int, color: Color) -> void:
	var made := NoteStyle.label(points, color)
	made.text = NoteStyle.whole(text)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(made)
