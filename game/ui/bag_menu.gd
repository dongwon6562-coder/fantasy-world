extends CanvasLayer
## 가방: 가진 돈, 배고픈 정도, 재료. 사과는 바로 꺼내 먹을 수 있다.

var _open: Button
var _panel: PanelContainer
var _rows: VBoxContainer
var _player: Node3D
var _wait := 0.0
var _gear: GearPage


func _ready() -> void:
	layer = 9
	add_to_group("bag_menu")
	_open = UiStyle.button("가방")
	_open.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_open.offset_left = -UiStyle.MARGIN - 190
	_open.offset_right = -UiStyle.MARGIN - 122
	_open.offset_top = 10
	_open.offset_bottom = 52
	_open.modulate.a = 0.7
	_open.pressed.connect(_toggle)
	Coach.mark(_open, "bag")
	add_child(_open)
	_panel = PanelContainer.new()
	var box := UiStyle.panel(0.86)
	box.content_margin_top = 10
	box.content_margin_bottom = 12
	_panel.add_theme_stylebox_override("panel", box)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_right = -UiStyle.MARGIN
	_panel.offset_left = -UiStyle.MARGIN - 236
	_panel.offset_top = 56
	_panel.visible = false
	add_child(_panel)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 5)
	_panel.add_child(_rows)
	Bag.changed.connect(_refresh)


func is_open() -> bool:
	return _panel.visible


func _toggle() -> void:
	_panel.visible = not _panel.visible
	_open.modulate.a = 1.0 if _panel.visible else 0.7
	_refresh()


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var working: bool = _player.is_working()      # 일하는 동안에는 화면을 비워 준다
	_open.visible = not working
	if (working or _player.blade.out or _player.bow.out) and _panel.visible:        # 싸울 때도 비워 준다
		_toggle()
	_wait -= delta
	if _panel.visible and _wait <= 0.0:
		_refresh()


func _refresh() -> void:
	if not _panel.visible or _player == null:
		return
	_wait = 1.0
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	_line("동전 %s 닢" % Purse.words(Purse.coins) if Purse.coins > 0 else "동전이 없다", UiStyle.GOLD)
	_bar(_player.hunger.words(), _player.hunger.full, _player.hunger.full <= Hunger.HUNGRY)
	_bar(_player.wounds.words(), _player.wounds.health, _player.wounds.health < 0.4)
	if Bag.is_empty():
		_line("재료가 없다", Color(UiStyle.INK, 0.65))
	else:
		var words := []
		for item: String in Bag.ITEMS:
			if Bag.count(item) > 0:
				words.append("%s %d" % [Bag.name_of(item), Bag.count(item)])
		_line(", ".join(words), UiStyle.INK)
	if Finds.words():
		_line(Finds.words(), UiStyle.INK)
	if Gear.has_stuff():
		_line(Gear.words(), UiStyle.INK)
	for name: String in Requests.taken:
		_line("%s: %s" % [Requests.ALL[name].title, Requests.progress(name)], UiStyle.GOLD)
	_line(Magic.words(), Color(UiStyle.INK, 0.75)).add_theme_constant_override("line_spacing", -3)
	if Gear.owned.has("ash"):
		_line("화살 %d대" % Gear.arrows if Gear.arrows > 0 else "화살이 없다", UiStyle.INK)
	if Requests.armed or Gear.owned.has("ash"):
		var gear := UiStyle.button("장비 보기")
		gear.custom_minimum_size.y = 42
		gear.pressed.connect(_open_gear)
		_rows.add_child(gear)
	if Bag.count("apple") > 0 and not _player.is_holding():
		var eat := UiStyle.button("사과 꺼내 먹기")
		eat.custom_minimum_size.y = 42
		eat.pressed.connect(_take_apple)
		_rows.add_child(eat)
	if Bag.count("berry") > 0:
		var taste := UiStyle.button("산딸기 먹기")
		taste.custom_minimum_size.y = 42
		taste.pressed.connect(_eat_berry)
		_rows.add_child(taste)
	_panel.reset_size()


## 글 아래에 얼마나 남았는지 가는 줄로 보여 준다
func _bar(text: String, much: float, low: bool) -> void:
	_line(text, UiStyle.INK)
	var back := ColorRect.new()
	back.color = Color(UiStyle.INK, 0.16)
	back.custom_minimum_size.y = 4
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = Color(0.86, 0.36, 0.24) if low else UiStyle.GOLD
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.anchor_right = clampf(much, 0.02, 1.0)
	fill.anchor_bottom = 1.0
	back.add_child(fill)
	_rows.add_child(back)


func _line(text: String, color: Color) -> Label:
	var line := UiStyle.label(UiStyle.REGULAR, 16, color)
	line.text = text
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = 204
	_rows.add_child(line)
	return line


func _open_gear() -> void:
	_toggle()
	if _gear == null:
		_gear = GearPage.new()
		add_child(_gear)
	_gear.open("wear")


func _eat_berry() -> void:
	if Bag.take("berry"):
		_player.hunger.eat(0.045)
		get_tree().call_group("notice", "tell", ["새콤하다.", "달콤하다. 하나 더 먹고 싶다.", "씨가 톡톡 씹힌다."].pick_random())


func _take_apple() -> void:
	if _player.is_holding() or not Bag.take("apple"):
		return
	_toggle()
	_player.hold_bread(Apple.new())
