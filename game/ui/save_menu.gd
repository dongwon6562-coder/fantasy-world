extends CanvasLayer
## 저장과 불러오기 화면. 열려 있는 동안 세상은 멈춘다. 되돌릴 수 없는 단추는 두 번 눌러야 한다.

const PARTS := {"dusk": "저녁", "nightfall": "해 질 무렵", "night": "밤", "dawn": "새벽", "morning": "아침", "day": "낮"}
const PICTURE_SIZE := Vector2i(296, 144)

var _open: Button
var _panel: Panel
var _rows: Array[Dictionary] = []
var _note: Label
var _title: Label
var _turn: Button                # 설정으로, 다시 저장으로
var _slots: VBoxContainer
var _settings: SettingsPanel
var _picture: Image              # 화면을 열기 직전의 모습
var _asked: Button               # 한 번 눌러 확인을 기다리는 단추
var _asked_text := ""
var _before: Button              # 누가 다치기 전으로 돌아가는 단추


func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	_open = UiStyle.button("메뉴")
	_open.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_open.offset_left = -UiStyle.MARGIN - 112
	_open.offset_right = -UiStyle.MARGIN - 44
	_open.offset_top = 10
	_open.offset_bottom = 52
	_open.modulate.a = 0.7
	_open.pressed.connect(show_menu)
	Coach.mark(_open, "menu")
	add_child(_open)


func show_menu() -> void:
	_picture = null
	if DisplayServer.get_name() != "headless":
		await _take_picture()
	if _panel == null:
		_build()
	get_tree().paused = true
	_open.visible = false
	_panel.visible = true
	_note.text = ""
	if _settings.visible:
		_turn_page()
	_refresh()


func close() -> void:
	_forget_question()
	_panel.visible = false
	_open.visible = true
	get_tree().paused = false


func _build() -> void:
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.panel(0.93))
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = UiStyle.MARGIN
	_panel.offset_right = -UiStyle.MARGIN
	_panel.offset_top = 14
	_panel.offset_bottom = -14
	add_child(_panel)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 22
	box.offset_right = -22
	box.offset_top = 10
	box.offset_bottom = -10
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	box.add_child(top)
	var title := UiStyle.label(UiStyle.BOLD, 18, UiStyle.GOLD)
	title.text = "메뉴"
	top.add_child(title)
	_note = UiStyle.label(UiStyle.REGULAR, 14, UiStyle.INK)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_note)
	_turn = _make_button("설정", 82, _turn_page)
	top.add_child(_turn)
	top.add_child(_make_button("닫기", 82, close))
	_title = title
	_slots = VBoxContainer.new()
	_slots.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slots.add_theme_constant_override("separation", 8)
	box.add_child(_slots)
	for slot in range(1, Memory.SLOTS + 1):
		_slots.add_child(_build_row(slot))
	_settings = SettingsPanel.new()
	_settings.visible = false
	box.add_child(_settings)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	_slots.add_child(bottom)
	var words := UiStyle.label(UiStyle.REGULAR, 13, Color(UiStyle.INK, 0.7))
	words.text = "하던 곳은 저절로 이어져요. 돌아오고 싶은 때를 칸에 따로 남겨 두세요."
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(words)
	_before = _make_button("사고 전으로", 150)
	_before.pressed.connect(func() -> void: _ask(_before, "되돌릴까요?", _load.bind(Memory.BEFORE)))
	bottom.add_child(_before)
	var again := _make_button("처음부터 시작", 176)
	again.pressed.connect(func() -> void: _ask(again, "정말 처음부터?", _start_over))
	bottom.add_child(again)


## 저장 칸과 설정을 오간다
func _turn_page() -> void:
	_forget_question()
	_settings.visible = not _settings.visible
	_slots.visible = not _settings.visible
	_note.text = ""
	_title.text = "설정" if _settings.visible else "메뉴"
	_turn.text = "저장 칸" if _settings.visible else "설정"
	_settings.refresh()


func _build_row(slot: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2(PICTURE_SIZE) / 2.0
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var title := UiStyle.label(UiStyle.REGULAR, 16, UiStyle.INK)
	var time := UiStyle.label(UiStyle.REGULAR, 13, Color(UiStyle.INK, 0.6))
	words.add_child(title)
	words.add_child(time)
	var keep := _make_button("저장", 104)
	var back := _make_button("불러오기", 118)
	keep.pressed.connect(func() -> void:
		if _rows[slot - 1].empty:
			_save(slot)
		else:
			_ask(keep, "덮어쓸까요?", _save.bind(slot)))
	back.pressed.connect(func() -> void: _ask(back, "돌아갈까요?", _load.bind(slot)))
	row.add_child(keep)
	row.add_child(back)
	_rows.append({picture = picture, title = title, time = time, back = back, empty = true})
	return row


func _make_button(text: String, width: float, action := Callable()) -> Button:
	var made := UiStyle.button(text)
	made.custom_minimum_size = Vector2(width, 44)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if action.is_valid():
		made.pressed.connect(action)
	return made


func _refresh() -> void:
	_before.visible = Village.has_harm() and not Memory.look_into(Memory.BEFORE).is_empty()
	for i in _rows.size():
		var row := _rows[i]
		var kept := Memory.look_into(i + 1)
		row.empty = kept.is_empty()
		row.title.text = "빈칸" if row.empty else kept.get("title", "")
		row.time.text = "" if row.empty else _say_time(kept.get("time", ""))
		row.back.disabled = row.empty
		row.back.modulate.a = 0.3 if row.empty else 1.0
		row.picture.texture = null if row.empty else Memory.picture_of(i + 1)


## 첫 번째에는 되묻고, 같은 단추를 다시 누르면 한다
func _ask(button: Button, question: String, action: Callable) -> void:
	if _asked == button:
		_forget_question()
		action.call()
		return
	_forget_question()
	_asked = button
	_asked_text = button.text
	button.text = question
	button.add_theme_color_override("font_color", UiStyle.GOLD)


func _forget_question() -> void:
	if _asked != null:
		_asked.text = _asked_text
		_asked.add_theme_color_override("font_color", UiStyle.INK)
		_asked = null


func _save(slot: int) -> void:
	_forget_question()
	_note.text = "저장했어요." if Memory.save_slot(slot, _describe(), _picture) else "저장하지 못했어요. 남은 공간을 확인해 주세요."
	_refresh()


func _load(slot: int) -> void:
	await _cover("그때로 돌아가는 중…")
	if not Memory.load_slot(slot):
		_note.text = "이 칸을 읽을 수 없어요."


func _start_over() -> void:
	await _cover("처음으로 돌아가는 중…")
	Memory.start_over()


## 장면을 다시 만드는 동안 멈춘 것처럼 보이지 않게 먼저 글을 그린다
func _cover(text: String) -> void:
	_note.text = text
	for i in 2:
		await get_tree().process_frame


## "2일째 밤, 빵집 안"
func _describe() -> String:
	var at: Vector3 = get_tree().get_first_node_in_group("player").global_position
	var place := Place.describe(at)
	return "%d일째 %s, %s" % [Day.count + 1, PARTS[Day.PARTS[Day.part][0]], place]


## "2026-12-25T09:41:00" → "12월 25일 09:41"
func _say_time(time: String) -> String:
	if time.length() < 16:
		return ""
	return "%d월 %d일 %s" % [time.substr(5, 2).to_int(), time.substr(8, 2).to_int(), time.substr(11, 5)]


## 단추와 자막을 한 장면만 감추고 지금 보이는 풍경을 찍는다
func _take_picture() -> void:
	var layers := get_tree().root.find_children("*", "CanvasLayer", true, false).filter(func(node: CanvasLayer) -> bool: return node.visible)
	for node: CanvasLayer in layers:
		node.visible = false
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	for node: CanvasLayer in layers:
		node.visible = true
	if image == null:
		return
	# 가운데를 칸의 모양에 맞게 자른다
	var size := image.get_size()
	var height := mini(size.y, size.x * PICTURE_SIZE.y / PICTURE_SIZE.x)
	var width := height * PICTURE_SIZE.x / PICTURE_SIZE.y
	image = image.get_region(Rect2i((size.x - width) / 2, (size.y - height) / 2, width, height))
	image.resize(PICTURE_SIZE.x, PICTURE_SIZE.y, Image.INTERPOLATE_LANCZOS)
	_picture = image
