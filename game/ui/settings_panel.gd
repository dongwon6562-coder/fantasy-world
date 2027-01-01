class_name SettingsPanel
extends VBoxContainer
## 저장 화면 안에 펼쳐지는 설정. 바꾸는 즉시 적용되고 저절로 남는다.

var _sliders := {}
var _values := {}
var _flip: Button
var _told: Label
var _teach: Button
var _fights: Array[Button] = []


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 4)
	_add_slider("look", "화면 돌리는 빠르기", 0.4, 2.0)
	_add_slider("sound", "모든 소리", 0.0, 1.0)
	_add_slider("voice", "사람 목소리", 0.0, 1.0)
	var fights := _add_row("싸움의 세기")
	for i in Settings.FIGHTS.size():
		var one := UiStyle.button(Settings.FIGHTS[i][0])
		one.custom_minimum_size = Vector2(108, 40)
		one.pressed.connect(func() -> void:
			Settings.fight = i
			Settings.keep()
			refresh())
		fights.add_child(one)
		_fights.append(one)
	var row := _add_row("위아래 뒤집기")
	_flip = UiStyle.button("")
	_flip.custom_minimum_size = Vector2(90, 40)
	_flip.pressed.connect(func() -> void:
		Settings.flip = not Settings.flip
		Settings.keep()
		refresh())
	row.add_child(_flip)
	var again := UiStyle.button("처음 설정으로")
	again.custom_minimum_size = Vector2(130, 40)
	again.pressed.connect(func() -> void:
		Settings.reset()
		refresh())
	_teach = UiStyle.button("")
	_teach.custom_minimum_size = Vector2(190, 40)
	_teach.pressed.connect(func() -> void:
		get_tree().call_group("coach", "again")
		_teach.text = "닫으면 다시 알려 줘요")
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	row.add_child(_teach)
	row.add_child(again)
	_add_event_calls()


## 시험하는 동안에만 두는 줄. 출시 전에 지운다
func _add_event_calls() -> void:
	var row := _add_row("시험용: 큰 사건")
	for what: String in Happenings.KINDS:
		var one := UiStyle.button(Happenings.NAMES[what])
		one.custom_minimum_size = Vector2(130, 40)
		one.pressed.connect(func() -> void:
			Happenings.call_up(what)
			_told.text = "%s 찾아와요" % ("오늘" if Happenings.is_today(what) else "내일") if Happenings.kind == what else "지금은 안 돼요")
		row.add_child(one)
	_told = UiStyle.label(UiStyle.REGULAR, 15, UiStyle.GOLD)
	row.add_child(_told)
	row = _add_row("시험용: 계절")
	for i in Season.NAMES.size():
		var one := UiStyle.button(Season.NAMES[i])
		one.custom_minimum_size = Vector2(100, 40)
		one.pressed.connect(func() -> void:
			Season.jump(i)
			_told.text = "%s이 되었어요" % Season.NAMES[i])
		row.add_child(one)
	row = _add_row("시험용: 종탑의 깃발")
	var flag := UiStyle.button("편지 부르기 / 정하는 저녁 당기기")
	flag.custom_minimum_size = Vector2(290, 40)
	flag.pressed.connect(func() -> void: _told.text = Flags.call_up())
	row.add_child(flag)
	row = _add_row("시험용: 왕좌")
	var throne := UiStyle.button("어린 왕 이야기를 다음으로")
	throne.custom_minimum_size = Vector2(290, 40)
	throne.pressed.connect(func() -> void: _told.text = Throne.call_up())
	row.add_child(throne)
	row = _add_row("시험용: 밀 백 자루")
	var wheat := UiStyle.button("밀밭 마을 이야기를 다음으로")
	wheat.custom_minimum_size = Vector2(290, 40)
	wheat.pressed.connect(func() -> void: _told.text = Settlers.call_up())
	row.add_child(wheat)
	row = _add_row("시험용: 말하는 고블린")
	var envoy := UiStyle.button("강가의 사신 이야기를 다음으로")
	envoy.custom_minimum_size = Vector2(290, 40)
	envoy.pressed.connect(func() -> void: _told.text = Envoys.call_up())
	row.add_child(envoy)
	row = _add_row("시험용: 새 땅")
	var tour := UiStyle.button("새 땅의 다음 볼 곳으로 가기")
	tour.custom_minimum_size = Vector2(290, 40)
	tour.pressed.connect(func() -> void: _told.text = Country.call_up())
	row.add_child(tour)
	row = _add_row("시험용: 친해지기")
	var warm := UiStyle.button("마을 사람들과 친해지기")
	warm.custom_minimum_size = Vector2(230, 40)
	warm.pressed.connect(func() -> void:
		Hearts.befriend_all()
		_told.text = "모두와 가까워졌어요")
	row.add_child(warm)


func refresh() -> void:
	for name: String in _sliders:
		_sliders[name].set_value_no_signal(Settings.get(name))
		_say(name)
	_teach.text = "조작 안내 다시 보기"
	_told.text = ""
	for i in _fights.size():
		_fights[i].modulate.a = 1.0 if i == Settings.fight else 0.45
		_fights[i].add_theme_color_override("font_color", UiStyle.GOLD if i == Settings.fight else UiStyle.INK)
	_flip.text = "켜짐" if Settings.flip else "꺼짐"


func _add_row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size.y = 42
	var words := UiStyle.label(UiStyle.REGULAR, 16, UiStyle.INK)
	words.text = text
	words.custom_minimum_size.x = 170
	row.add_child(words)
	add_child(row)
	return row


func _add_slider(name: String, text: String, least: float, most: float) -> void:
	var row := _add_row(text)
	var slider := HSlider.new()
	slider.min_value = least
	slider.max_value = most
	slider.step = 0.05
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size.y = 44
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for part: Array in [["slider", Color(UiStyle.INK, 0.25)], ["grabber_area", Color(UiStyle.GOLD, 0.8)], ["grabber_area_highlight", UiStyle.GOLD]]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = part[1]
		bar.set_corner_radius_all(3)
		bar.content_margin_top = 3
		bar.content_margin_bottom = 3
		slider.add_theme_stylebox_override(part[0], bar)
	var knob := _make_knob()
	for icon: String in ["grabber", "grabber_highlight"]:
		slider.add_theme_icon_override(icon, knob)
	slider.value_changed.connect(func(value: float) -> void:
		Settings.set(name, value)
		_say(name))
	slider.drag_ended.connect(func(_changed: bool) -> void: Settings.keep())
	row.add_child(slider)
	var value := UiStyle.label(UiStyle.REGULAR, 15, UiStyle.GOLD)
	value.custom_minimum_size.x = 58
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	_sliders[name] = slider
	_values[name] = value


func _say(name: String) -> void:
	_values[name].text = "%d%%" % roundi(Settings.get(name) * 100.0)


## 손가락으로 잡기 좋은 동그란 손잡이
static func _make_knob() -> ImageTexture:
	var image := Image.create_empty(52, 52, false, Image.FORMAT_RGBA8)
	for y in 52:
		for x in 52:
			var away := Vector2(x - 25.5, y - 25.5).length()
			image.set_pixel(x, y, Color(UiStyle.INK if away < 21.0 else UiStyle.GOLD, clampf(25.5 - away, 0.0, 1.0)))
	var knob := ImageTexture.create_from_image(image)
	knob.set_size_override(Vector2i(26, 26))
	return knob
