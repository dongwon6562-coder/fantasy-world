class_name Notebook
extends CanvasLayer
## 주인공의 수첩. 할 일과 약속, 지도, 사람들, 동물, 배운 것을 손글씨로 적어 둔다. 펼친 동안 세상은 멈춘다.

const BOOK: Texture2D = preload("res://notebook/book.webp")
const TAB: Texture2D = preload("res://notebook/tab.webp")
const SIZE := Vector2(641, 380)
const LEFT := Rect2(36, 27, 268, 326)            ## 왼쪽 쪽에서 글을 쓰는 자리
const RIGHT := Rect2(337, 27, 268, 326)
const SPREAD := Rect2(24, 21, 593, 338)          ## 지도를 그리는 자리
const TABS := [["today", "오늘", Color(0.72, 0.24, 0.17)], ["map", "지도", Color(0.27, 0.42, 0.50)], ["world", "세상", Color(0.24, 0.46, 0.44)], ["people", "사람들", Color(0.46, 0.50, 0.24)], ["steps", "발자취", Color(0.62, 0.36, 0.20)], ["beasts", "동물", Color(0.74, 0.52, 0.22)], ["known", "배운 것", Color(0.47, 0.31, 0.45)]]
const PARTS := {"dusk": "저녁", "nightfall": "해 질 무렵", "night": "밤", "dawn": "새벽", "morning": "아침", "day": "낮"}

var notes: Notes
var found := []                  ## 찾아낸 곳

var _open: Button
var _dot := TextureRect.new()
var _back := ColorRect.new()
var _book := Control.new()
var _tabs := {}
var _page := "today"
var _sheet: Control              # 지금 쪽의 내용
var _right: Control
var _picked := {}                # 쪽마다 고른 것
var _player: Node3D
var _guide: Guide
var _opened := false             # 한 번이라도 펼쳤다
var _seen := []                  # 이미 본 약속
var _news := false
var _steps := 0                  # 이미 본 발자취의 수
var _look := 0.0
var _flip: TextureRect
var _rustle := AudioStreamPlayer.new()


func _ready() -> void:
	layer = 23                     # 저장 단추보다 위에 펼친다
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("notebook")
	notes = Notes.new(get_tree())
	_build()
	Requests.changed.connect(_check_news)
	Lore.heard.connect(func(entry: String) -> void:
		_picked["world"] = entry
		_mark_news())
	Deeds.changed.connect(func() -> void:
		if Deeds.list.size() > _steps:
			_mark_news()
		_steps = Deeds.list.size())
	_steps = Deeds.list.size()
	Memory.keep(self, "notebook")


func remember() -> Dictionary:
	return {learned = notes.learned.duplicate(), found = found.duplicate(), opened = _opened, seen = _seen.duplicate()}


func recall(kept: Dictionary) -> void:
	notes.learned = kept.get("learned", {}).duplicate()
	found = kept.get("found", []).duplicate()
	_opened = kept.get("opened", false)
	_seen = kept.get("seen", []).duplicate()


## 새로 배운 것을 적는다
func learn(key: String) -> void:
	if not notes.learned.has(key):
		notes.learned[key] = Day.count
		_picked["known"] = key
		_mark_news()


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		notes.player = _player
		return
	if _book.visible:
		return
	_open.visible = not _player.is_working()
	_look -= delta
	if _look > 0.0:
		return
	_look = 1.0
	var at := _player.global_position
	for key: String in Landmarks.FOUND:
		var spot: Vector3 = Landmarks.PLACES[key][1]
		if key not in found and Vector2(at.x - spot.x, at.z - spot.z).length() < 17.0 and (key != "camp" or Requests.joined):
			found.append(key)
			_mark_news()
	_check_news()


## 한 번이라도 펼쳐 보았는가
func was_opened() -> bool:
	return _opened


func _check_news() -> void:
	if _player == null:
		return
	for one: Dictionary in notes.promises():
		if one.key not in _seen:
			_seen.append(one.key)
			_picked["today"] = one.key
			_mark_news()


func _mark_news() -> void:
	_news = true
	_dot.visible = true
	_pulse()


func _pulse() -> void:
	var glow := create_tween()
	for i in 3:
		glow.tween_property(_open, "modulate:a", 1.0, 0.35)
		glow.tween_property(_open, "modulate:a", 0.7, 0.45)


# ---------------------------------------------------------------- 책

func _build() -> void:
	_open = UiStyle.button("수첩")
	_open.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_open.offset_left = -UiStyle.MARGIN - 268
	_open.offset_right = -UiStyle.MARGIN - 200
	_open.offset_top = 10
	_open.offset_bottom = 52
	_open.modulate.a = 0.7
	_open.pressed.connect(open)
	Coach.mark(_open, "notebook")
	var button := CanvasLayer.new()         # 단추는 다른 화면들 아래에 있다
	button.layer = 9
	button.add_child(_open)
	add_child(button)
	_dot.texture = Face.mark("star")
	_dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dot.size = Vector2(18, 18)
	_dot.position = Vector2(56, -7)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.visible = false
	_open.add_child(_dot)
	_back.color = Color(0.03, 0.02, 0.012, 0.62)
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.visible = false
	_back.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			close())
	add_child(_back)
	_book.size = SIZE
	_book.visible = false
	_book.pivot_offset = SIZE * 0.5
	add_child(_book)
	for i in TABS.size():
		_add_tab(TABS[i][0], TABS[i][1], TABS[i][2], i)
	_add_tab("", "덮기", Color(0.35, 0.24, 0.15), TABS.size())
	var paper := TextureRect.new()
	paper.texture = BOOK
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = SIZE
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	_book.add_child(paper)
	_flip = TextureRect.new()
	var half := AtlasTexture.new()
	half.atlas = BOOK
	half.region = Rect2(864, 44, 824, 936)
	_flip.texture = half
	_flip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_flip.position = Vector2(320.5, 16.3)
	_flip.size = Vector2(305.6, 347.2)
	_flip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flip.visible = false
	_book.add_child(_flip)
	_rustle.volume_db = -9.0
	add_child(_rustle)


func _add_tab(key: String, text: String, color: Color, row: int) -> void:
	var tab := TextureButton.new()
	tab.texture_normal = TAB
	tab.ignore_texture_size = true
	tab.stretch_mode = TextureButton.STRETCH_SCALE
	tab.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tab.self_modulate = color * 1.25
	tab.self_modulate.a = 1.0
	tab.size = Vector2(72, 43)
	tab.position = Vector2(SIZE.x - 20, 14 + row * 44 + (4 if key == "" else 0))
	tab.focus_mode = Control.FOCUS_NONE
	tab.pressed.connect(func() -> void:
		if key == "":
			close()
		elif key != _page:
			turn_to(key))
	var words := NoteStyle.label(20, Color(1, 0.95, 0.84), false)
	words.text = text
	words.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	words.position = Vector2(20, 0)
	words.size = Vector2(50, 41)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tab.add_child(words)
	_book.add_child(tab)
	_tabs[key] = tab


func is_open() -> bool:
	return _book.visible


func open(page := "") -> void:
	if _book.visible or _player == null or get_tree().paused:
		return
	_guide = get_tree().get_first_node_in_group("guide")
	Chart.warm()
	_opened = true
	get_tree().paused = true
	if page:
		_page = page
	var view := _book.get_viewport_rect().size
	_book.position = ((view - SIZE - Vector2(50, 0)) * 0.5).round()
	_back.visible = true
	_book.visible = true
	_open.visible = false
	_show()
	_news = false
	_dot.visible = false
	_play()
	var rise := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_back.modulate.a = 0.0
	_book.modulate.a = 0.0
	_book.scale = Vector2(0.94, 0.94)
	rise.tween_property(_back, "modulate:a", 1.0, 0.2)
	rise.tween_property(_book, "modulate:a", 1.0, 0.14)
	rise.tween_property(_book, "scale", Vector2.ONE, 0.24)


func close() -> void:
	_back.visible = false
	_book.visible = false
	_open.visible = true
	_open.modulate.a = 0.7
	get_tree().paused = false
	if _sheet != null:            # 지도의 큰 그림을 놓아 준다
		_sheet.queue_free()
		_sheet = null
	Chart.forget()
	_play(-16.0)


func turn_to(page: String) -> void:
	_page = page
	_show()
	_play()
	# 오른쪽 낱장이 왼쪽으로 넘어간다
	_flip.visible = true
	_flip.move_to_front()
	_flip.scale.x = 1.0
	_flip.self_modulate = Color.WHITE
	var turn := create_tween()
	turn.tween_method(func(t: float) -> void:
		_flip.scale.x = cos(t * PI)
		var dim := 1.0 - 0.45 * sin(t * PI)
		_flip.self_modulate = Color(dim, dim, dim), 0.0, 1.0, 0.30).set_trans(Tween.TRANS_SINE)
	turn.tween_callback(func() -> void: _flip.visible = false)


func _play(volume := -9.0) -> void:
	_rustle.stream = load("res://notebook/page_%d.ogg" % randi_range(1, 3))
	_rustle.volume_db = volume
	_rustle.pitch_scale = randf_range(0.94, 1.06)
	_rustle.play()


func _show() -> void:
	if _sheet != null:
		_sheet.queue_free()
	_sheet = Control.new()
	_sheet.size = SIZE
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_child(_sheet)
	for key: String in _tabs:
		if key:
			_tabs[key].position.x = SIZE.x - (12 if key == _page else 22)
	_right = null
	call("_page_" + _page)


## 끌어서 내려 볼 수 있는 쪽
func _column(at: Rect2, gap := 2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.position = at.position
	scroll.size = at.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_sheet.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_theme_constant_override("separation", gap)
	scroll.add_child(box)
	return box


func _write(box: Control, text: String, size := 22, color := NoteStyle.INK) -> Label:
	var made := NoteStyle.label(size, color)
	made.text = NoteStyle.whole(text)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(made)
	return made


func _heading(box: Control, text: String) -> void:
	_write(box, text, 28)
	var line := TextureRect.new()
	line.texture = Face.mark("line")
	line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	line.stretch_mode = TextureRect.STRETCH_SCALE
	line.custom_minimum_size = Vector2(0, 7)
	(line.texture as AtlasTexture).region = Rect2(7 * Face.MARK + 8, 40, 80, 16)
	line.modulate.a = 0.7
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line)


func _icon(kind: String, wide := 20.0) -> TextureRect:
	return _picture(Face.mark(kind), wide)


func _picture(texture: Texture2D, wide: float) -> TextureRect:
	var made := TextureRect.new()
	made.texture = texture
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.custom_minimum_size = Vector2(wide, wide)
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## 오른쪽 쪽을 새로 쓴다. 글은 위에, 단추는 아래에
func _open_right() -> VBoxContainer:
	if _right != null:
		_right.queue_free()
	_right = Control.new()
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_right)
	var keep := _sheet
	_sheet = _right
	var box := _column(Rect2(RIGHT.position, RIGHT.size - Vector2(0, 52)))
	_sheet = keep
	return box


func _add_guide_button(goal: String, task := "", text := "길 안내 받기") -> void:
	if goal == "" or not Landmarks.find(goal, _player).is_finite():
		return
	var on: bool = _guide.goal == goal
	var button := NoteStyle.button("길 안내 그만 받기" if on else text)
	button.position = Vector2(RIGHT.position.x + 34, RIGHT.end.y - 44)
	button.size = Vector2(RIGHT.size.x - 68, 44)
	button.pressed.connect(func() -> void:
		if on:
			_guide.stop()
			_show()
		else:
			_guide.start(goal, task)
			close())
	_right.add_child(button)


# ---------------------------------------------------------------- 오늘

func _page_today() -> void:
	var box := _column(LEFT)
	_heading(box, "이곳에 온 지 %d일째" % (Day.count + 1))
	_write(box, "%s %s, %s. %s." % [Season.name_of(), PARTS[Day.PARTS[Day.part][0]], Weather.sky_name(), _player.hunger.words()], 20, NoteStyle.FADED)
	var promises := notes.promises()
	var ideas := notes.ideas()
	var keys := (promises + ideas).map(func(one: Dictionary) -> String: return one.key)
	if _picked.get("today", "") not in keys:
		_picked["today"] = keys[0] if not keys.is_empty() else ""
	_write(box, "약속한 일", 21, NoteStyle.RED)
	for one: Dictionary in promises:
		_task_row(box, one, "ticked" if one.ready else "box")
	if promises.is_empty():
		_write(box, "   지금은 맡은 일이 없다.", 21, NoteStyle.FADED)
	if not ideas.is_empty():
		_write(box, "해 볼 만한 일", 21, NoteStyle.RED)
		for one: Dictionary in ideas:
			_task_row(box, one, "bare")
	for one: Dictionary in promises + ideas:
		if one.key == _picked["today"]:
			_task_page(one, one in promises)


func _task_row(box: Control, one: Dictionary, kind: String) -> void:
	var row := NoteStyle.row("     " + one.title, 23)
	row.custom_minimum_size.y = 33
	NoteStyle.mark(row, one.key == _picked["today"])
	var icon := _icon(kind, 19)
	icon.position = Vector2(4, 7)
	icon.size = Vector2(19, 19)
	row.add_child(icon)
	row.pressed.connect(func() -> void:
		_picked["today"] = one.key
		_show())
	box.add_child(row)


func _task_page(one: Dictionary, promise: bool) -> void:
	var box := _open_right()
	_heading(box, one.title)
	_write(box, one.from, 20, NoteStyle.FADED)
	_write(box, one.text, 23)
	if one.get("terms", ""):
		_write(box, one.terms, 21, NoteStyle.RED)
	var where: Vector3 = Landmarks.find(one.goal, _player)
	if where.is_finite():
		_write(box, "가는 곳: %s" % (Landmarks.title(one.goal) if one.goal.begins_with("place") else "%s, %s" % [Landmarks.title(one.goal), Landmarks.near(where)]), 21, NoteStyle.FADED)
	_add_guide_button(one.goal, one.key if promise else "")


# ---------------------------------------------------------------- 지도

func _page_map() -> void:
	var chart := Chart.new()
	chart.position = SPREAD.position
	chart.size = SPREAD.size
	chart.found = found
	chart.me = _player.global_position
	chart.facing = _player.rotation.y
	for one: Dictionary in notes.promises():
		var at := Landmarks.find(one.goal, _player)
		if at.is_finite():
			chart.pins.append(at)
	if _guide.is_on():
		chart.goal = Landmarks.find(_guide.goal, _player)
		chart.way = _guide.way
	chart.chosen = _picked.get("map", "")
	_sheet.add_child(chart)
	chart.show_at(chart.me)
	chart.picked.connect(func(key: String) -> void:
		_picked["map"] = key
		_slip(chart, key))
	_slip(chart, chart.chosen)
	var row := 0
	for one: Array in [["+", func() -> void: chart.zoom_by(1.35)], ["-", func() -> void: chart.zoom_by(1.0 / 1.35)], ["나", func() -> void: chart.show_at(chart.me)]]:
		var button := NoteStyle.button(one[0])
		for state in ["normal", "hover"]:
			(button.get_theme_stylebox(state) as StyleBoxFlat).bg_color = Color(0.93, 0.85, 0.68, 0.9)
		button.custom_minimum_size = Vector2(40, 40)
		button.size = Vector2(40, 40)
		button.position = Vector2(SPREAD.end.x - 54, SPREAD.position.y + 14 + row * 48)
		button.pressed.connect(one[1])
		_sheet.add_child(button)
		row += 1


## 고른 곳을 적은 쪽지
func _slip(chart: Chart, key: String) -> void:
	if _right != null:
		_right.queue_free()
		_right = null
	if key == "":
		return
	var goal := "place " + key
	var at_: Vector3 = Landmarks.PLACES[key][1]
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.955, 0.895, 0.755, 0.97)
	paper.border_color = Color(NoteStyle.INK, 0.45)
	paper.set_border_width_all(1)
	paper.set_corner_radius_all(3)
	paper.shadow_color = Color(0.1, 0.05, 0.02, 0.35)
	paper.shadow_size = 7
	paper.shadow_offset = Vector2(1, 3)
	_right = Panel.new()
	_right.add_theme_stylebox_override("panel", paper)
	_right.size = Vector2(262, 108)
	_right.position = SPREAD.position + _free_corner(chart, _right.size, at_)
	_right.rotation = deg_to_rad(-0.8)
	_sheet.add_child(_right)
	var name := NoteStyle.label(25, NoteStyle.INK, false)
	name.text = Landmarks.place_name(key)
	name.position = Vector2(12, 4)
	_right.add_child(name)
	var far := NoteStyle.label(20, NoteStyle.RED, false)
	far.text = "%d걸음쯤" % maxi(snappedi(roundi(Ways.length(chart.me, Ways.between(chart.me, at_)) / Guide.STEP), 10), 10)
	far.position = Vector2(170, 7)
	far.size.x = 80
	far.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_right.add_child(far)
	var words := NoteStyle.label(20)
	words.text = NoteStyle.whole(Landmarks.about(key))
	words.position = Vector2(12, 31)
	words.custom_minimum_size.x = 238
	words.size = Vector2(238, 40)
	_right.add_child(words)
	var on: bool = _guide.goal == goal
	var go := NoteStyle.button("길 안내 그만 받기" if on else "길 안내 받기")
	go.custom_minimum_size.y = 34
	go.position = Vector2(56, 70)
	go.size = Vector2(150, 34)
	go.pressed.connect(func() -> void:
		if on:
			_guide.stop()
			_show()
		else:
			_guide.start(goal)
			close())
	_right.add_child(go)


## 내가 있는 곳도, 고른 곳도 가리지 않는 귀퉁이
func _free_corner(chart: Chart, wide: Vector2, at: Vector3) -> Vector2:
	var low := chart.size.y - wide.y - 14.0
	var corners := [Vector2(14, low), Vector2(chart.size.x - wide.x - 14.0, low), Vector2(14, 14)]
	for corner: Vector2 in corners:
		var box := Rect2(corner, wide).grow(14)
		if not box.has_point(chart.on_page(chart.me)) and not box.has_point(chart.on_page(at)):
			return corner
	return corners[0]


func _page_world() -> void:
	var map := WorldMap.new()
	map.position = SPREAD.position
	map.size = SPREAD.size
	map.picked = _picked.get("world", "")
	_sheet.add_child(map)


# ---------------------------------------------------------------- 사람들과 동물

func _page_people() -> void:
	var met := notes.met()
	var box := _column(LEFT)
	_heading(box, "사람들  (%d/%d)" % [met.size(), PersonHarm.PEOPLE.size()])
	var order := met + PersonHarm.PEOPLE.keys().filter(func(who: String) -> bool: return who not in met)
	order.sort_custom(func(a: String, b: String) -> bool: return a in met and (b not in met or Bonds.of(a) > Bonds.of(b)))
	_faces(box, order, "people", func(who: String) -> bool: return who in met, func(who: String) -> String: return PersonHarm.PEOPLE[who].get_slice(" ", 0), _person_page)


func _page_beasts() -> void:
	var box := _column(LEFT)
	_heading(box, "동물")
	var animals: Animals = get_tree().get_first_node_in_group("animals")
	_faces(box, Animals.NAMES.keys(), "beasts", func(_who: String) -> bool: return true, func(who: String) -> String: return Animals.NAMES[who], _beast_page.bind(animals), 3)


## 초상을 늘어놓는다. 모르는 얼굴은 그늘로만 보인다
func _faces(box: Control, order: Array, page: String, knows: Callable, name_of: Callable, tell: Callable, across := 4) -> void:
	var grid := GridContainer.new()
	grid.columns = across
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 2)
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(grid)
	if _picked.get(page, "") not in order:
		_picked[page] = order[0]
	var wide := (LEFT.size.x - 4.0 * (across - 1)) / across
	for who: String in order:
		var known: bool = knows.call(who)
		var cell := NoteStyle.row()
		cell.custom_minimum_size = Vector2(wide, wide + 19)
		NoteStyle.mark(cell, who == _picked[page])
		var face := _picture(Face.of(who), wide)
		face.size = Vector2(wide, wide)
		if not known:
			face.modulate = Color(0.0, 0.0, 0.0, 0.30)
			face.self_modulate = Color(0.3, 0.2, 0.1)
		elif not PersonHarm.PEOPLE.has(who) or Village.is_alive(who):
			pass
		else:
			face.modulate = Color(1, 1, 1, 0.4)
		cell.add_child(face)
		var name := NoteStyle.label(19, NoteStyle.INK if known else NoteStyle.FADED, false)
		name.text = name_of.call(who) if known else "?"
		name.position = Vector2(0, wide - 4)
		name.size = Vector2(wide, 21)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(name)
		cell.pressed.connect(func() -> void:
			_picked[page] = who
			for other: Button in grid.get_children():
				NoteStyle.mark(other, other == cell)
			tell.call(who))
		grid.add_child(cell)
	tell.call(_picked[page])


## 얼굴과 이름, 정을 나타내는 잎
func _portrait(box: Control, who: String, name: String, under: String, points: float, words: String, friend := Bonds.FRIEND) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)
	top.add_child(_picture(Face.of(who), 112))
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 1)
	top.add_child(side)
	_write(side, name, 27)
	if under:
		_write(side, under, 20, NoteStyle.FADED)
	var leaves := HBoxContainer.new()
	leaves.add_theme_constant_override("separation", 0)
	side.add_child(leaves)
	for i in 5:
		leaves.add_child(_icon("leaf" if i < Notes.leaves(points, friend) else "bare", 22))
	_write(side, words, 20, NoteStyle.RED if points < -0.9 else NoteStyle.INK)


func _person_page(who: String) -> void:
	var box := _open_right()
	var known := who in notes.met()
	if not known:
		_heading(box, "아직 모르는 얼굴")
		_write(box, "인사를 나누면 이름을 적어 두자.", 22)
		var home := Notes.title_of(who)
		if home:
			_write(box, "마을에서 본 적이 있다. %s인 것 같다." % home if not home.ends_with("네") else "%s 식구인 것 같다." % home.trim_suffix("네"), 22, NoteStyle.FADED)
		return
	var alive := Village.is_alive(who)
	var name: String = PersonHarm.PEOPLE[who]
	_portrait(box, who, name, Notes.title_of(who) + (", " + Hearts.YEARS[who] if Hearts.YEARS.has(who) else ""), Bonds.of(who), "세상을 떠났다" if not alive else Hearts.bond_words(who) if Hearts.bond_words(who) else Notes.bond_words(Bonds.of(who)))
	var kin := Ties.family(who).filter(func(one: String) -> bool: return one in notes.met())
	if not kin.is_empty():
		_write(box, "식구: %s" % ", ".join(kin.map(func(one: String) -> String: return PersonHarm.PEOPLE[one].get_slice(" ", 0))), 22)
	if not alive:
		return
	var liked: Array = Bonds.liked.get(who, [])
	_write(box, "좋아하는 것: %s" % (", ".join(liked.map(func(item: String) -> String: return "빵" if item == "bread" else Bag.name_of(item))) if not liked.is_empty() else "아직 모른다"), 22, NoteStyle.INK if not liked.is_empty() else NoteStyle.FADED)
	if Village.is_shunned_by(who):
		_write(box, "내가 한 일을 알고 있다. 나와 말을 섞지 않으려 한다.", 22, NoteStyle.RED)
	else:
		_write(box, "오늘 이야기를 나누었다." if Bonds.has_done(who, "talk") else "오늘은 아직 이야기하지 못했다.", 22, NoteStyle.INK if Bonds.has_done(who, "talk") else NoteStyle.FADED)
	var at := Landmarks.find("who " + who, _player)
	if at.is_finite():
		_write(box, "이맘때는 %s에 있다." % Landmarks.near(at), 22)
	_add_guide_button("who " + who, "", "찾아가기")


func _beast_page(who: String, animals: Animals) -> void:
	var box := _open_right()
	if animals == null:
		return
	var points: float = animals.points.get(who, 0.0)
	if who == "fowl":
		_heading(box, "닭")
		_write(box, "농가 뒷마당의 암탉 넷과 수탉, 병아리들.", 22)
		_write(box, "오늘 모이를 주었다." if animals.sprinkled == Day.count else "오늘은 아직 모이를 주지 않았다. 모이는 마당의 자루에 있다.", 22)
		_write(box, "달걀을 가져가도 된다고 엘자가 말했다." if animals.allowed else "달걀은 엘자네 것이다. 가져가려면 먼저 물어보자.", 22, NoteStyle.INK if animals.allowed else NoteStyle.FADED)
	else:
		var under: String = {"horse": "농가 풀밭의 말" if Steed.here == null or not Steed.here.is_out() else "내가 타고 나온 말", "dog": "틸의 개", "cat": "노부부의 고양이", "deer": "숲에 사는 사슴 셋"}[who]
		_portrait(box, who, Animals.NAMES[who], under, points, "나를 경계한다" if points < 0.0 else ["나를 모른다", "냄새를 기억한다", "다가와도 가만히 있다", "친구", "아주 좋은 친구", "떨어지기 싫어한다"][Notes.leaves(points, Animals.FRIEND)], Animals.FRIEND)
		_write(box, "먹는 것: %s" % ", ".join(Animals.FOODS[who].map(func(item: String) -> String: return "빵" if item == "bread" else Bag.name_of(item))), 22)
		var meals: Array = animals.fed.get(who, [-1, 0])
		var today := int(meals[1]) if int(meals[0]) == Day.count else 0
		_write(box, "오늘은 배가 부르다." if today >= Animals.FEEDS else "오늘 한 번 먹었다." if today == 1 else "오늘은 아직 아무것도 주지 않았다.", 22)
		if who == "dog":
			_write(box, "부르면 따라온다. 밤길에 함께 가면 든든하다." if animals.is_friend("dog") else "친구가 되면 따라올지도 모른다.", 22, NoteStyle.FADED)
		elif who == "horse":
			if Village.is_alive("valter"):
				_write(box, "발터가 언제든 타도 된다고 했다." if Steed.here.free else "더 친해지면 발터가 그냥 태워 줄 것 같다.", 22, NoteStyle.FADED)
		elif who == "deer":
			_write(box, "뛰면 달아난다. 먹이를 내려놓고 물러서서 기다리자.", 22, NoteStyle.FADED)
	_add_guide_button("beast " + who, "", "찾아가기")


# ---------------------------------------------------------------- 발자취

## 내가 해 온 일과 사람들이 나를 부르는 말. 오른쪽에는 종탑의 깃발과 그 뒤로 달라진 것을 적는다
func _page_steps() -> void:
	var box := _column(LEFT)
	_heading(box, "발자취")
	var name := Deeds.title()
	_write(box, "사람들은 나를 '%s'%s 부른다." % [name[0], PersonHarm.with(name[0], "이라고", "라고").trim_prefix(name[0])], 23, NoteStyle.RED if Deeds.standing().x < -0.9 else NoteStyle.INK)
	_write(box, name[1], 20, NoteStyle.FADED)
	if Deeds.list.is_empty():
		_write(box, "아직 적을 만한 일이 없다. 내가 한 일은 소문이 되어 하루하루 퍼진다.", 21, NoteStyle.FADED)
	var last := -1
	for i in range(Deeds.list.size() - 1, -1, -1):
		var one: Dictionary = Deeds.list[i]
		if one.day != last:
			last = one.day
			_write(box, "%d일째" % (one.day + 1), 20, NoteStyle.RED)
		_write(box, Deeds.words(one), 21, NoteStyle.INK if Deeds.KINDS[one.what][1] >= 0.0 else NoteStyle.FADED)
	_flag_page()


func _flag_page() -> void:
	var box := _open_right()
	if Envoys.stage != "":
		_envoy_note(box)
	if Throne.stage != "":
		_throne_note(box)
	if Settlers.stage != "" or not Settlers.clues.is_empty():
		_wheat_note(box)
	if is_instance_valid(OldWar.here) and OldWar.here.effects():
		_heading(box, "옛 전쟁의 들")
		var lines := OldWar.here.effects()
		for i in lines.size():
			_write(box, lines[i], 22 if i == 0 else 21, NoteStyle.RED if i == 0 and OldWar.here.end != "" else NoteStyle.INK)
	if Flags.stage == "":
		_heading(box, "갈림길")
		_write(box, "아직 고를 일이 없었다. 언젠가 마을이 나에게도 물을 것이다.", 22, NoteStyle.FADED)
		return
	if Flags.stage != "done":
		_heading(box, "종탑의 깃발")
		var stones := Flags.tally()
		_write(box, "%s 저녁에 정한다. 내가 들은 생각은 이렇다." % ("오늘" if Flags.on <= Day.count else "내일" if Flags.on == Day.count + 1 else "%d일 뒤" % (Flags.on - Day.count)), 21)
		for side: String in Flags.SIDES:
			var who: Array = stones[side].filter(func(one: String) -> bool: return one in Flags.asked)
			_write(box, StoneCount.TITLES[side], 21, StoneCount.COLOURS[side].darkened(0.25))
			_write(box, ", ".join(who.map(func(one: String) -> String: return PersonHarm.name_of(one).get_slice(" ", 0))) if not who.is_empty() else "아직 없다", 21, NoteStyle.INK if not who.is_empty() else NoteStyle.FADED)
		_write(box, "아직 못 들은 사람이 %d명." % Flags.minds.keys().filter(func(one: String) -> bool: return one not in Flags.asked and Village.is_alive(one)).size(), 20, NoteStyle.FADED)
		return
	_heading(box, Flags.NAMES[Flags.side])
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	box.add_child(top)
	var flag := Control.new()
	flag.custom_minimum_size = Vector2(62, 118)
	flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flag.draw.connect(_draw_flag.bind(flag))
	top.add_child(flag)
	var side_box := VBoxContainer.new()
	side_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_box.add_theme_constant_override("separation", 1)
	top.add_child(side_box)
	_write(side_box, "%d일째에 걸렸다." % (Flags.hung + 1), 20, NoteStyle.FADED)
	for side: String in Flags.SIDES:
		_write(side_box, "%s %d개" % [StoneCount.TITLES[side], Flags.count.get(side, 0)], 21, StoneCount.COLOURS[side].darkened(0.25))
	_write(side_box, "나는 %s." % ("%s을 놓았다" % StoneCount.TITLES[Flags.mine] if Flags.mine in Flags.SIDES else "돌을 놓지 않았다" if Flags.mine == "none" else "그 자리에 없었다"), 21)
	_write(box, "그 뒤로 달라진 것", 21, NoteStyle.RED)
	for line: String in Flags.effects():
		_write(box, line, 21)


## 왕좌에 누가 앉는가
func _throne_note(box: VBoxContainer) -> void:
	_heading(box, "왕좌")
	if Throne.stage != "done":
		_write(box, {"met": "어린 왕을 만났다. 의자가 너무 컸다.", "asked": "왕이 밤에 성문 위의 망루에서 기다린다.", "open": "공작이 문서를 내밀었다. 왕이 도장을 찍으면 스무 살까지 공작이 다스린다."}[Throne.stage], 21)
		return
	_write(box, Throne.RULES[Throne.rule] + ".", 22, NoteStyle.RED)
	for line: String in Throne.effects():
		_write(box, line, 21)


## 말하는 고블린
func _envoy_note(box: VBoxContainer) -> void:
	_heading(box, "말하는 고블린")
	if Envoys.stage == "done":
		_write(box, Envoys.ENDS[Envoys.end] + ".", 22, NoteStyle.RED)
		for line: String in Envoys.effects():
			_write(box, line, 21)
		return
	_write(box, {"heard": "강가에 천막이 섰다고 한다.", "met": "사신 이즈릭은 땅을 달라고 하지 않고 빌려 달라고 했다.", "fire": "짚가리가 탔다. 기사는 고블린의 짓이라 하고, 이즈릭은 아니라고 한다.", "siege": "강가의 하늘이 붉다.", "moot": "우물가에서 정한다. 누가 무엇을 말할지는 거의 안다. 나만 빼고."}[Envoys.stage], 21)
	for clue: String in Envoys.clues:
		_write(box, Envoys.CLUES[clue], 20, NoteStyle.FADED)


func _wheat_note(box: VBoxContainer) -> void:
	_heading(box, "밀 백 자루")
	if Settlers.stage == "done":
		_write(box, Settlers.ENDS[Settlers.end] + ".", 22, NoteStyle.RED)
		for line: String in Settlers.effects():
			_write(box, line, 21)
		return
	if "sacks" in Settlers.clues:
		_write(box, "풍차의 창고에 자루가 모자란다.", 21)
	if "night" in Settlers.clues:
		_write(box, "밤에 수레가 나간다. 어디로 가는지는 말하지 않는다.", 21)
	if Settlers.stage == "open":
		var left := Settlers.on - Day.count
		_write(box, "%s 수레가 온다. 그 전에 정해야 한다." % ("오늘" if left <= 0 else "내일" if left == 1 else "%d일 뒤에" % left), 21, NoteStyle.RED)


## 색연필로 그린 깃발
func _draw_flag(paper: Control) -> void:
	var dye: Color = StoneCount.COLOURS[Flags.side]
	var shape := PackedVector2Array([Vector2(8, 8), Vector2(56, 7), Vector2(57, 110), Vector2(33, 92), Vector2(9, 111)])
	paper.draw_colored_polygon(shape, Color(dye, 0.62))
	for i in 17:                 # 비스듬히 칠한 자국
		var y := 12.0 + i * 5.4
		paper.draw_line(Vector2(10, y + 7), Vector2(55, y - 3), Color(dye.darkened(0.2), 0.35), 1.6, true)
	paper.draw_polyline(shape + PackedVector2Array([shape[0]]), NoteStyle.INK, 1.4, true)
	paper.draw_line(Vector2(2, 7), Vector2(62, 6), NoteStyle.INK, 2.6, true)
	var pen := Color(1.0, 0.93, 0.74)
	match Flags.side:
		"blue":
			paper.draw_polyline(PackedVector2Array([Vector2(20, 40), Vector2(18, 26), Vector2(26, 33), Vector2(32, 23), Vector2(39, 33), Vector2(47, 26), Vector2(45, 40), Vector2(20, 40)]), pen, 2.0, true)
			for s: float in [-1.0, 0.0, 1.0]:
				paper.draw_line(Vector2(32.5, 80), Vector2(32.5 + s * 13.0, 50), pen, 2.0, true)
		"red":
			for s: float in [-1.0, 0.0, 1.0]:
				paper.draw_line(Vector2(32.5 - s * 9.0, 72), Vector2(32.5 + s * 12.0, 24), pen, 2.0, true)
			paper.draw_polyline(PackedVector2Array([Vector2(14, 84), Vector2(32.5, 72), Vector2(51, 84)]), pen, 2.6, true)
		"green":
			paper.draw_polyline(PackedVector2Array([Vector2(18, 58), Vector2(23, 52), Vector2(25, 34), Vector2(32.5, 27), Vector2(40, 34), Vector2(42, 52), Vector2(47, 58), Vector2(18, 58)]), pen, 2.0, true)
			paper.draw_circle(Vector2(32.5, 63), 3.0, pen)
			for s: float in [-1.0, 1.0]:
				paper.draw_line(Vector2(32.5 + s * 3.0, 84), Vector2(32.5 + s * 16.0, 66), pen, 2.0, true)


# ---------------------------------------------------------------- 배운 것

func _page_known() -> void:
	var box := _column(LEFT)
	_heading(box, "배운 것    내 레벨 %d" % Skill.rank())
	_level_bar(box, Skill.rank_toward())
	var order := ["magic"] + (["fight"] if Requests.joined else []) + ["life"] + Notes.LESSONS.keys().filter(func(key: String) -> bool: return notes.knows(key))
	var rest := Notes.LESSONS.keys().filter(func(key: String) -> bool: return key not in order)
	if _picked.get("known", "") not in order + rest:
		_picked["known"] = "magic"
	for key: String in order:
		_lesson_row(box, key, true)
	if not rest.is_empty():
		_write(box, "해 보고 싶은 것", 21, NoteStyle.RED)
	for key: String in rest:
		_lesson_row(box, key, false)
	_lesson_page(_picked["known"])


func _lesson_row(box: Control, key: String, known: bool) -> void:
	var row := NoteStyle.row("     " + ({"magic": "마법", "fight": "싸움 솜씨", "life": "생활 솜씨"}.get(key, "") if key in ["magic", "fight", "life"] else Notes.LESSONS[key][0]), 23)
	row.custom_minimum_size.y = 34
	NoteStyle.mark(row, key == _picked["known"])
	if not known:
		row.add_theme_color_override("font_color", NoteStyle.FADED)
	var icon := _icon("star" if known else "bare", 20)
	icon.position = Vector2(4, 7)
	icon.size = Vector2(20, 20)
	row.add_child(icon)
	row.pressed.connect(func() -> void:
		_picked["known"] = key
		_show())
	box.add_child(row)


func _lesson_page(key: String) -> void:
	var box := _open_right()
	if key == "magic":
		_heading(box, "마법")
		_write(box, "쓸수록 레벨이 오른다. 사람들은 마법을 보면 놀란다.", 21)
		for kind: String in Magic.NAMES:
			if Magic.knows(kind):
				_level_row(box, kind, Magic)
			elif kind == "wind" or kind == "ice":
				_write(box, "아직 모르는 마법이 더 있는 것 같다.", 21, NoteStyle.FADED)
		if Magic.stone:
			_write(box, "푸른 돌을 지닌 뒤로 마법이 모두 세졌다.", 21)
		return
	if key == "fight":
		_fight_page(box)
		return
	if key == "life":
		_heading(box, "생활 솜씨")
		_write(box, "해 볼수록 레벨이 오르고, 10레벨마다 할 수 있는 것이 는다.", 21)
		for kind: String in Life.NAMES:
			_level_row(box, kind, Life)
		return
	var lesson: Array = Notes.LESSONS[key]
	var known := notes.knows(key)
	_heading(box, lesson[0])
	_write(box, lesson[1] if known else lesson[2], 23, NoteStyle.INK if known else NoteStyle.FADED)
	if key == "sword" and Requests.joined:
		_write(box, "길드의 %s다. %s" % [Requests.rank_name(), "다음 패까지 이름값 %d." % Requests.to_next() if Requests.to_next() > 0 else "더 높은 패는 없다."], 22, NoteStyle.RED)
	_add_guide_button(lesson[3])


## 솜씨 하나: 이름과 레벨, 다음 레벨까지의 막대, 열린 것과 다음에 열릴 것
func _level_row(box: Control, kind: String, book: Node) -> void:
	var level: int = book.level(kind)
	var line := HBoxContainer.new()
	box.add_child(line)
	var name := _write(line, LevelSlip.title(kind, book), 23)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var much := _write(line, "Lv.%d" % level, 23, NoteStyle.RED)
	much.autowrap_mode = TextServer.AUTOWRAP_OFF
	much.custom_minimum_size.x = 70
	much.size_flags_horizontal = Control.SIZE_SHRINK_END
	much.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_level_bar(box, book.toward(kind))
	for tier in range(1, mini(level / Growth.STRIDE, 5) + 1):
		var move := LevelSlip.opened(kind, tier, book)
		if move:
			_write(box, "%s: %s" % move, 20)
	var next: int = level / Growth.STRIDE + 1
	var coming := LevelSlip.opened(kind, next, book)
	if coming:
		_write(box, "Lv.%d에 열린다: %s" % [next * Growth.STRIDE, coming[0]], 19, NoteStyle.FADED)
	elif book == Skill and next <= 2:
		_write(box, "Lv.%d에 기술을 하나 고른다." % (next * Growth.STRIDE), 19, NoteStyle.FADED)


func _level_bar(box: Control, much: float) -> void:
	var back := ColorRect.new()
	back.color = Color(NoteStyle.INK, 0.16)
	back.custom_minimum_size.y = 5
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = Color(NoteStyle.RED, 0.75)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.anchor_right = much
	fill.anchor_bottom = 1.0
	back.add_child(fill)
	box.add_child(back)


## 별자리: 밝힌 별과 남은 별, 펼치는 단추
func _paths(box: Control) -> void:
	var name := Skill.title()
	if name:
		_write(box, "나는 %s." % PersonHarm.with(name, "이다", "다"), 24)
	var spare := Skill.spare()
	_write(box, "별자리: 밝힌 별 %d" % Skill.stars.size() + (", 밝힐 수 있는 별 %d" % spare if spare > 0 else ""), 21, NoteStyle.RED if spare > 0 else NoteStyle.INK)
	var row := NoteStyle.button("별자리 펼치기")
	row.pressed.connect(func() -> void: StarMap.open(self).closed.connect(_show))
	box.add_child(row)


## 지금 든 무기의 단추 둘에 얹을 기술을 고른다
func _arts(box: Control) -> void:
	_arts_of(box, Handling.of(Gear.worn.sword).art)
	if Gear.worn.bow != "":
		_arts_of(box, "bow")


func _arts_of(box: Control, weapon: String) -> void:
	var known := Arts.known(weapon)
	_write(box, "기술 (%s)" % Skill.NAMES[weapon], 23)
	if known.is_empty():
		_write(box, "%s Lv.%d에 첫 기술을 배운다. 싸우며 기세를 모아 쓴다." % [Skill.NAMES[weapon], Arts.AT[0]], 20, NoteStyle.FADED)
		return
	_write(box, "맞히고, 쳐 내고, 아슬아슬하게 비키면 기세가 찬다. 두 단추에 얹을 기술을 고르자.", 20)
	var now := Arts.slotted(weapon)
	for id: String in known:
		var at := now.find(id)
		_write(box, "%s  (기세 %d)%s" % [Arts.ALL[id][2], Arts.cost(id), "   %s 단추" % ["첫째", "둘째"][at] if at >= 0 else ""], 22, NoteStyle.RED if at >= 0 else NoteStyle.INK)
		_write(box, Arts.ALL[id][3], 19, NoteStyle.FADED)
		if known.size() > 1:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 8)
			box.add_child(line)
			for slot in 2:
				if slot == at:
					continue
				var row := NoteStyle.button("%s 단추에" % ["첫째", "둘째"][slot])
				row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.pressed.connect(func() -> void:
					Arts.put(weapon, slot, id)
					get_tree().call_group("blade", "make_room", false)
					get_tree().call_group("bow", "make_room", false)
					_show())
				line.add_child(row)
	for id: String in Arts.of_kind(weapon):
		if id not in known:
			_write(box, "%s Lv.%d에 배운다: %s" % [Skill.NAMES[weapon], Arts.level_of(id), Arts.ALL[id][2]], 19, NoteStyle.FADED)
			break


## 칼, 방패, 몸놀림이 는 정도와 고른 기술. 아직 고르지 않은 것은 여기서도 고른다
func _fight_page(box: Control) -> void:
	_heading(box, "싸움 솜씨")
	_write(box, "싸울수록 는다. 같은 상대에게서는 배울 것이 금세 줄고, 센 상대에게서 더 배운다.", 21)
	_paths(box)
	_arts(box)
	for art: String in Skill.NAMES:
		if art in ["spear", "great", "knife"] and Skill.skill[art] <= 0.0 and Handling.of(Gear.worn.sword).art != art:
			continue             # 아직 쥐어 본 적 없는 무기는 적지 않는다
		_level_row(box, art, Skill)
		for step in Skill.CHOICES[art].size():
			var picked := Skill.picked(art, step)
			if picked:
				_write(box, "%s: %s" % [picked[1], picked[2]], 20)
			elif Skill.tier(art) > step:
				_write(box, "익힐 기술을 하나 고르자", 20, NoteStyle.RED)
				for one: Array in Skill.CHOICES[art][step]:
					var row := NoteStyle.button(one[1])
					row.pressed.connect(func() -> void:
						Skill.choose(art, step, one[0])
						_show())
					box.add_child(row)
					_write(box, one[2], 19, NoteStyle.FADED)
	_write(box, "하겐에게 부탁하면 창, 대검, 단검도 벼려 준다. 무기마다 손놀림과 배우는 기술이 다르다.", 20, NoteStyle.FADED)
	_write(box, "무기를 든 채 불이나 바람을 길게 누르면 무기에 실린다. 빛을 켜 둔 채 때맞춰 쳐 내면 빛이 터진다.", 20, NoteStyle.FADED)
