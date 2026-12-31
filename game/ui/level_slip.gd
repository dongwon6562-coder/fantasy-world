class_name LevelSlip
extends CanvasLayer
## 솜씨가 느는 것을 보여 준다. 쓸 때마다 화면 위에 이름과 레벨과 막대가 잠깐 뜨고, 레벨이 오르면 금빛으로 반짝인다.
## 10레벨마다 새로 열린 것을 크게 알린다. 여럿이 겹치면 차례로 보여 준다.

const STAYS := 2.4               ## 마지막으로 는 뒤 떠 있는 시간
const SHOWN := 4.6               ## 새로 열린 것을 읽을 시간

var _slip := VBoxContainer.new()
var _words: Label
var _back := ColorRect.new()
var _fill := ColorRect.new()
var _left := 0.0
var _glow := 0.0                 # 레벨이 오른 순간의 금빛
var _kind := ""
var _much := 0.0                 # 막대가 차 있는 만큼
var _goal := 0.0                 # 막대가 찰 만큼
var _card := VBoxContainer.new()
var _head: Label
var _name: Label
var _about: Label
var _waiting := []               # 알릴 차례를 기다리는 것: [머리글, 이름, 설명]
var _card_left := 0.0
var _rank := 0
var _chime := AudioStreamPlayer.new()


func _ready() -> void:
	layer = 8
	add_to_group("level_slip")
	_slip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_slip.offset_left = -90
	_slip.offset_right = 90
	_slip.offset_top = 14
	_slip.add_theme_constant_override("separation", 3)
	_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip.modulate.a = 0.0
	add_child(_slip)
	_words = UiStyle.label(UiStyle.REGULAR, 16, UiStyle.INK)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slip.add_child(_words)
	_back.color = Color(0, 0, 0, 0.45)
	_back.custom_minimum_size = Vector2(180, 5)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip.add_child(_back)
	_fill.color = UiStyle.GOLD
	_fill.anchor_bottom = 1.0
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(_fill)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_card.offset_left = -230
	_card.offset_right = 230
	_card.offset_top = 62
	_card.add_theme_constant_override("separation", 2)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.modulate.a = 0.0
	add_child(_card)
	_head = _line(UiStyle.REGULAR, 16, UiStyle.INK)
	_name = _line(UiStyle.BOLD, 27, UiStyle.GOLD)
	_about = _line(UiStyle.REGULAR, 16, UiStyle.INK)
	_chime.stream = load("res://player/spell_on.ogg")
	_chime.volume_db = -10.0
	add_child(_chime)
	for book: Node in [Skill, Magic, Life]:
		book.gained.connect(_on_gained.bind(book))
		book.risen.connect(_on_risen.bind(book))


func _line(font: Font, size: int, color: Color) -> Label:
	var made := UiStyle.label(font, size, color)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.add_theme_constant_override("outline_size", 5)
	made.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.55))
	_card.add_child(made)
	return made


static func title(kind: String, book: Node) -> String:
	return book.NAMES[kind] + (" 마법" if book == Magic else "")


func _on_gained(kind: String, book: Node) -> void:
	var key := title(kind, book)
	if key != _kind:
		_kind = key
		_much = book.toward(kind)
	_words.text = "%s  Lv.%d" % [key, book.level(kind)]
	_goal = book.toward(kind)
	_left = STAYS
	var guide: Guide = get_tree().get_first_node_in_group("guide")
	_slip.offset_top = 56 if guide != null and guide.is_on() else 14      # 길잡이의 글씨 밑으로


func _on_risen(kind: String, level: int, book: Node) -> void:
	_glow = 1.0
	_much = 0.0
	if level % Growth.STRIDE == 0:
		_tell_new(kind, level, book)
	var art := Arts.learnt(kind, level) if book != Life else ""
	if art:
		_waiting.append(["%s  Lv.%d" % [title(kind, book), level], Arts.ALL[art][2], Arts.ALL[art][3] + " 기세 %d칸을 쓴다." % Arts.cost(art)])
		get_tree().call_group("blade", "make_room", false)
	var was := _rank
	_rank = Skill.rank()
	if _rank == was + 1:             # 저장을 불러와 훌쩍 달라진 것은 알리지 않는다
		_waiting.append(["", "내 레벨 %d" % _rank, "별을 하나 밝힐 수 있다."])


## 10레벨에 닿았다. 무엇이 열렸는지 알린다
func _tell_new(kind: String, level: int, book: Node) -> void:
	var head := "%s  Lv.%d" % [title(kind, book), level]
	var move := opened(kind, level / Growth.STRIDE, book)
	if move:
		_waiting.append([head, move[0], move[1]])
	elif book == Skill:
		_waiting.append([head, "새 기술", "기술 둘 가운데 하나를 고를 수 있다."])
	else:
		_waiting.append([head, "더 깊어졌다", "조금 더 세지고 능숙해졌다."])


## 그 마디(레벨 10마다 1)에서 열리는 것 [이름, 설명]. 고르는 기술이거나 아직 없으면 빈 목록
static func opened(kind: String, tier: int, book: Node) -> Array:
	var i := tier - (3 if book == Skill else 1)
	return book.MOVES[kind][i] if i >= 0 and i < book.MOVES[kind].size() else []


func _process(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.05)
	if _rank == 0:
		_rank = Skill.rank()
	_left -= delta
	_glow = move_toward(_glow, 0.0, delta * 0.7)
	_slip.modulate.a = move_toward(_slip.modulate.a, float(_left > 0.0 and _card_left <= 0.0), delta * 4.0)      # 같은 이름을 두 번 쓰지 않는다
	if _slip.modulate.a > 0.0:
		_much = lerpf(_much, _goal, 1.0 - exp(-7.0 * delta))
		_fill.anchor_right = _much
		_words.add_theme_color_override("font_color", UiStyle.INK.lerp(UiStyle.GOLD, _glow))
		_back.color = Color(0, 0, 0, 0.45).lerp(Color(UiStyle.GOLD, 0.7), _glow * _glow)
	_card_left -= delta
	_card.modulate.a = move_toward(_card.modulate.a, float(_card_left > 0.0), delta * 2.5)
	if _card_left <= 0.0 and _card.modulate.a <= 0.0 and not _waiting.is_empty():
		var next: Array = _waiting.pop_front()
		_head.text = next[0]
		_name.text = next[1]
		_about.text = NoteStyle.whole(next[2])
		_card_left = SHOWN
		_chime.play()
		Input.vibrate_handheld(60)
