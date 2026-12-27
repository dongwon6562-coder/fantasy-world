class_name BoardPage
extends CanvasLayer
## 게시판을 읽는 화면. 왼쪽에 의뢰의 이름, 오른쪽에 고른 의뢰의 글이 뜬다. 읽는 동안 세상은 멈춘다.

const KINDS := {"bring": "가져다주기", "hunt": "물리치기", "parcel": "전해 주기", "seek": "찾아 주기"}

var _panel: Panel
var _rank: Label
var _list: VBoxContainer
var _title: Label
var _from: Label
var _text: Label
var _terms: Label
var _act: Button
var _picked := ""
var _sure := false               # 그만두기를 한 번 눌렀다


func _init() -> void:
	layer = 23                     # 저장 단추보다 위에 펼친다
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.panel(0.93))
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = UiStyle.MARGIN
	_panel.offset_right = -UiStyle.MARGIN
	_panel.offset_top = 14
	_panel.offset_bottom = -14
	_panel.visible = false
	add_child(_panel)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 22
	box.offset_right = -22
	box.offset_top = 10
	box.offset_bottom = -12
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	box.add_child(top)
	var title := UiStyle.label(UiStyle.BOLD, 18, UiStyle.GOLD)
	title.text = "의뢰 게시판"
	top.add_child(title)
	_rank = UiStyle.label(UiStyle.REGULAR, 14, UiStyle.INK)
	_rank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rank.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_rank)
	var close := UiStyle.button("닫기")
	close.custom_minimum_size = Vector2(84, 40)
	close.pressed.connect(hide_page)
	top.add_child(close)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 22)
	box.add_child(body)
	_list = VBoxContainer.new()
	_list.custom_minimum_size.x = 262
	_list.add_theme_constant_override("separation", 5)
	body.add_child(_list)
	var sheet := VBoxContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_theme_constant_override("separation", 7)
	body.add_child(sheet)
	_title = UiStyle.label(UiStyle.BOLD, 21, UiStyle.INK)
	sheet.add_child(_title)
	_from = UiStyle.label(UiStyle.REGULAR, 14, UiStyle.GOLD)
	sheet.add_child(_from)
	_text = UiStyle.label(UiStyle.REGULAR, 17, UiStyle.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.add_child(_text)
	_terms = UiStyle.label(UiStyle.REGULAR, 15, UiStyle.GOLD)
	_terms.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sheet.add_child(_terms)
	_act = UiStyle.button("")
	_act.custom_minimum_size.y = 46
	_act.pressed.connect(_do)
	sheet.add_child(_act)


func show_page() -> void:
	var board := Requests.board()
	_picked = board[0] if not board.is_empty() else "" if Requests.taken.is_empty() else Requests.taken.keys()[0]
	get_tree().paused = true
	_panel.visible = true
	_refresh()


func hide_page() -> void:
	_panel.visible = false
	get_tree().paused = false


func _refresh() -> void:
	_sure = false
	_rank.text = "아직 길드에 이름을 올리지 않았다" if not Requests.joined else "%s  (다음 패까지 이름값 %d)" % [Requests.rank_name(), Requests.to_next()] if Requests.to_next() > 0 else Requests.rank_name()
	for row in _list.get_children():
		_list.remove_child(row)
		row.queue_free()
	for name: String in Requests.board():
		_add_row(name)
	if not Requests.taken.is_empty():
		var head := UiStyle.label(UiStyle.REGULAR, 13, Color(UiStyle.INK, 0.65))
		head.text = "맡은 의뢰"
		_list.add_child(head)
		for name: String in Requests.taken:
			_add_row(name)
	_show()


func _add_row(name: String) -> void:
	var row := UiStyle.button(Requests.ALL[name].title, HORIZONTAL_ALIGNMENT_LEFT)
	row.custom_minimum_size.y = 42
	if name == _picked:
		row.add_theme_stylebox_override("normal", UiStyle.panel(1.0))
		row.add_theme_color_override("font_color", UiStyle.GOLD)
	row.pressed.connect(func() -> void:
		_picked = name
		_refresh())
	_list.add_child(row)


func _show() -> void:
	_act.visible = _picked != ""
	if _picked == "":
		_title.text = "오늘은 붙은 종이가 없다"
		for words: Label in [_from, _text, _terms]:
			words.text = ""
		return
	var one: Dictionary = Requests.ALL[_picked]
	var mine: bool = Requests.taken.has(_picked)
	_title.text = one.title
	_from.text = "%s의 의뢰 · %s · %s부터" % [PersonHarm.PEOPLE[one.who], KINDS[one.kind], Requests.RANKS[one.rank][0]]
	_text.text = one.text
	_terms.text = "동전 %s 닢 · 이름값 %d · %s" % [Purse.words(one.pay), one.fame, Requests.progress(_picked) if mine else "오늘까지" if one.days == 1 else "%d일 안에" % one.days]
	_act.disabled = not mine and not Requests.can_take()
	_act.text = "그만두기" if mine else "이 의뢰를 맡는다" if Requests.can_take() else "두 장까지만 맡을 수 있다" if Requests.joined else "먼저 접수대에서 이름을 올려야 한다"


func _do() -> void:
	if Requests.taken.has(_picked):
		if not _sure:
			_sure = true
			_act.text = "정말 그만둔다"
			return
		Requests.give_up(_picked)
		_picked = ""
		hide_page()
		return
	Requests.take(_picked)
	_refresh()
