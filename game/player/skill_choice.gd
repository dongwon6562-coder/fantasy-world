class_name SkillChoice
extends CanvasLayer
## 솜씨가 레벨 10과 20에 닿으면, 싸움이 끝나고 한숨 돌린 뒤에 기술 둘 가운데 하나를 고르게 한다. 내 레벨이 오르면 별을 하나 밝히라고 알리고, 고르면 별자리(star_map.gd)를 펼친다. 미루면 수첩의 "싸움 솜씨"에서 고를 수 있다.

const CALM := 2.2                ## 싸움이 끝나고 이만큼 조용해야 뜬다

var _panel: ColorRect
var _map: StarMap
var _look := 0.0
var _quiet := 0.0
var _later := {}                 # 미룬 것
var _busy := false               # 대화 선택지가 떠 있다


func _ready() -> void:
	layer = 11
	add_to_group("beside_choices")
	add_to_group("skill_choice")


func make_room(choosing: bool) -> void:
	_busy = choosing


func is_open() -> bool:
	return _panel != null or _map != null


func _process(delta: float) -> void:
	if _panel != null or _map != null:
		if _in_danger():         # 고르는 중에 습격을 받으면 접어 둔다
			_close()
			if _map != null:
				_map.close()
		return
	_look += delta
	if _look < 0.25:
		return
	delta = _look
	_look = 0.0
	var next := _next()
	if next.is_empty() or _busy or _in_danger() or get_parent().is_working() or get_parent().wounds.fallen:
		_quiet = 0.0
		return
	_quiet += delta
	if _quiet > CALM:
		if next[0] == "star":
			show_star()
		else:
			show_choice(next[0], next[1])


## 고를 것 하나: [솜씨, 단계] 또는 ["star", 내 레벨]. 미룬 것은 건너뛴다
func _next() -> Array:
	var skill := Skill.waiting()
	if skill and not _later.has(str(skill)):
		return skill
	var step := ["star", Skill.rank()]
	return step if Skill.spare() > 0 and not _later.has(str(step)) else []


func _in_danger() -> bool:
	return get_tree().get_nodes_in_group("beasts").any(func(beast: Node) -> bool: return beast.is_hunting())


func show_choice(art: String, step: int) -> void:
	_open("%s Lv.%d. 무엇을 익힐까?" % [Skill.NAMES[art], (step + 1) * Growth.STRIDE], [art, step], Skill.CHOICES[art][step].map(func(one: Array) -> Button:
		return _card(one[1], one[2], func() -> void:
			Skill.choose(art, step, one[0])
			get_tree().call_group("notice", "tell", "기술을 익혔다: %s" % one[1]))))


## 별을 밝힐 수 있다고 알린다. 별 셋을 바로 고를 수 있고, 별자리를 펼쳐 모두 볼 수도 있다
func show_star() -> void:
	var cards: Array = []
	for id in offers():
		var star: Array = Stars.ALL[id]
		cards.append(_card(star[3], "%s의 별. %s" % [Stars.WAYS[star[0]][0], star[4]], func() -> void:
			if Skill.light(id):
				get_tree().call_group("notice", "tell", "별을 밝혔다: %s" % star[3]), 206))
	_open("내 레벨 %d. 별을 하나 밝힐 수 있다%s" % [Skill.rank(), "  (남은 별 %d)" % Skill.spare() if Skill.spare() > 1 else ""], ["star", Skill.rank()], cards, func() -> void: show_map())


## 지금 밝힐 수 있는 별 가운데 길마다 하나씩. 큰 별이 있으면 그것부터, 없으면 이미 많이 걸은 쪽부터
func offers() -> Array:
	var made := []
	for way: String in Stars.WAYS:
		var near := Stars.of_way(way).filter(Skill.can_light)
		if near.is_empty():
			continue
		var big := near.filter(func(id: String) -> bool: return Stars.big(id) > 0)
		made.append(big[0] if big else near[Skill.rank() % near.size()])
	return made


func show_map() -> void:
	_close()
	if _map != null:
		return
	_map = StarMap.open(get_parent())
	_map.closed.connect(func() -> void:
		_map = null
		_later[str(["star", Skill.rank()])] = true)


func _open(words: String, what: Array, cards: Array, all := Callable()) -> void:
	_close()
	_panel = ColorRect.new()         # 뒤의 단추가 눌리지 않게 덮는다
	_panel.color = Color(0.03, 0.02, 0.01, 0.55)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	var title := UiStyle.label(UiStyle.BOLD, 20, UiStyle.GOLD)
	title.text = words
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	for card: Button in cards:
		row.add_child(card)
	var low := HBoxContainer.new()
	low.alignment = BoxContainer.ALIGNMENT_CENTER
	low.add_theme_constant_override("separation", 14)
	box.add_child(low)
	if all.is_valid():
		var more := UiStyle.button("별자리 펼치기")
		more.custom_minimum_size = Vector2(170, 44)
		more.pressed.connect(all)
		low.add_child(more)
	var later := UiStyle.button("나중에 고르기")
	later.custom_minimum_size = Vector2(170, 44)
	later.pressed.connect(func() -> void:
		_later[str(what)] = true
		_close())
	low.add_child(later)
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, 0.25)


func _card(title: String, text: String, picked: Callable, wide := 268) -> Button:
	var card := UiStyle.button("")
	card.custom_minimum_size = Vector2(wide, 142)
	card.add_theme_stylebox_override("normal", UiStyle.panel(0.94))
	card.pressed.connect(func() -> void:
		picked.call()
		_close())
	var words := VBoxContainer.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 8)
	card.add_child(words)
	var name_ := UiStyle.label(UiStyle.BOLD, 19, UiStyle.INK)
	name_.text = title
	words.add_child(name_)
	var about := UiStyle.label(UiStyle.REGULAR, 15, Color(UiStyle.INK, 0.86))
	about.text = NoteStyle.whole(text)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size.x = wide - 32
	words.add_child(about)
	return card


func _close() -> void:
	_quiet = 0.0
	if _panel != null:
		_panel.queue_free()
		_panel = null
