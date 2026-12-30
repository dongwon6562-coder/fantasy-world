class_name SkillChoice
extends CanvasLayer
## 솜씨가 레벨 10과 20에 닿으면, 싸움이 끝나고 한숨 돌린 뒤에 기술 둘 가운데 하나를 고르게 한다. 솜씨가 쌓이면 갈라지는 길도 여기서 고른다. 미루면 수첩의 "싸움 솜씨"에서 고를 수 있다.

const CALM := 2.2                ## 싸움이 끝나고 이만큼 조용해야 뜬다

var _panel: ColorRect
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
	return _panel != null


func _process(delta: float) -> void:
	if _panel != null:
		if _in_danger():         # 고르는 중에 습격을 받으면 접어 둔다
			_close()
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
		if next[0] == "path":
			show_paths()
		else:
			show_choice(next[0], next[1])


## 고를 것 하나: [솜씨, 단계] 또는 ["path", 걸음]. 미룬 것은 건너뛴다
func _next() -> Array:
	var skill := Skill.waiting()
	if skill and not _later.has(str(skill)):
		return skill
	var step := ["path", Skill.walked()]
	return step if Skill.path_waiting() and not _later.has(str(step)) else []


func _in_danger() -> bool:
	return get_tree().get_nodes_in_group("beasts").any(func(beast: Node) -> bool: return beast.is_hunting())


func show_choice(art: String, step: int) -> void:
	_open("%s Lv.%d. 무엇을 익힐까?" % [Skill.NAMES[art], (step + 1) * Growth.STRIDE], [art, step], Skill.CHOICES[art][step].map(func(one: Array) -> Button:
		return _card(one[1], one[2], func() -> void:
			Skill.choose(art, step, one[0])
			get_tree().call_group("notice", "tell", "기술을 익혔다: %s" % one[1]))))


## 전사, 마법사, 사냥꾼 가운데 한 길로 한 걸음. 끝까지 간 길은 나오지 않는다
func show_paths() -> void:
	var cards: Array = []
	for way: String in Skill.PATHS:
		if Skill.path[way] >= 3:
			continue
		var step: Array = Skill.PATHS[way][2][Skill.path[way]]
		cards.append(_card(Skill.PATHS[way][0], "%s: %s" % step, func() -> void:
			Skill.walk(way)
			get_tree().call_group("notice", "tell", "%s의 길을 한 걸음 걸었다: %s" % [Skill.PATHS[way][0], step[0]]), 206, Skill.path[way]))
	_open(("내 레벨 %d. 어느 길로 갈까?" if Skill.walked() == 0 else "내 레벨 %d. 다시 갈림길이다. 어느 길로 한 걸음 더 갈까?") % Skill.rank(), ["path", Skill.walked()], cards)


func _open(words: String, what: Array, cards: Array) -> void:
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
	var later := UiStyle.button("나중에 고르기")
	later.custom_minimum_size = Vector2(170, 44)
	later.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	later.pressed.connect(func() -> void:
		_later[str(what)] = true
		_close())
	box.add_child(later)
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, 0.25)


## steps를 주면 이름 곁에 걸어온 걸음을 점으로 보여 준다
func _card(title: String, text: String, picked: Callable, wide := 268, steps := -1) -> Button:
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
	name_.text = title + ("   " + "●".repeat(steps) + "○".repeat(3 - steps) if steps >= 0 else "")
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
