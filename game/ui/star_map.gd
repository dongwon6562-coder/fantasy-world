class_name StarMap
extends CanvasLayer
## 별자리를 펼친 화면. 전사, 마법사, 사냥꾼의 별자리가 나란히 있고, 별을 누르면 아래에 설명이 나온다. 밝힐 수 있는 별은 숨 쉬듯 반짝인다.

signal closed

const TOP := 46.0
const LOW := 292.0               ## 별자리가 끝나는 높이(화면 높이 390일 때)
const DOT := 40.0

var _sky := ColorRect.new()
var _paper := Control.new()
var _head: Label
var _name: Label
var _about: Label
var _light: Button
var _again: Button
var _picked := ""
var _spots := {}                 # 별 -> 화면의 자리
var _time := 0.0
var _burst := 0.0                # 막 밝힌 별이 터지는 정도
var _last := ""
var _sure := false
var _sound := AudioStreamPlayer.new()


static func open(parent: Node) -> StarMap:
	var made := StarMap.new()
	parent.add_child(made)
	return made


func _ready() -> void:
	layer = 14
	add_to_group("star_map")
	_sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	var look := ShaderMaterial.new()
	look.shader = load("res://ui/star_sky.gdshader")
	_sky.material = look
	add_child(_sky)
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_STOP
	_paper.draw.connect(_paint)
	_paper.gui_input.connect(_on_touch)
	_sky.add_child(_paper)
	_head = UiStyle.label(UiStyle.BOLD, 18, UiStyle.GOLD)
	_head.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_head.offset_top = 10
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sky.add_child(_head)
	var shut := UiStyle.button("닫기")
	shut.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	shut.offset_left = -UiStyle.MARGIN - 84
	shut.offset_right = -UiStyle.MARGIN
	shut.offset_top = 6
	shut.offset_bottom = 48
	shut.pressed.connect(close)
	_sky.add_child(shut)
	_again = UiStyle.button("별 거두기")
	_again.add_theme_font_size_override("font_size", 14)
	_again.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_again.offset_left = UiStyle.MARGIN
	_again.offset_right = UiStyle.MARGIN + 112
	_again.offset_top = 6
	_again.offset_bottom = 48
	_again.pressed.connect(_redraw)
	_sky.add_child(_again)
	var strip := VBoxContainer.new()
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_left = UiStyle.MARGIN + 8
	strip.offset_right = -UiStyle.MARGIN - 150
	strip.offset_top = -82
	strip.offset_bottom = -12
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_constant_override("separation", 2)
	_sky.add_child(strip)
	_name = UiStyle.label(UiStyle.BOLD, 19, UiStyle.INK)
	strip.add_child(_name)
	_about = UiStyle.label(UiStyle.REGULAR, 15, Color(UiStyle.INK, 0.88))
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	strip.add_child(_about)
	_light = UiStyle.button("별 밝히기")
	UiStyle.place_corner(_light, 136, 0, 76, 18)
	_light.pressed.connect(_kindle)
	_sky.add_child(_light)
	add_child(_sound)
	_sky.modulate.a = 0.0
	create_tween().tween_property(_sky, "modulate:a", 1.0, 0.3)
	for id: String in Stars.ALL:     # 처음에는 밝힐 수 있는 별 하나를 골라 둔다
		if Skill.can_light(id):
			_picked = id
			break
	_show()


func close() -> void:
	closed.emit()
	queue_free()


func _place() -> void:
	_spots.clear()
	var wide := (_paper.size.x - UiStyle.MARGIN * 2.0) / 3.0
	var tall := _paper.size.y - (390.0 - LOW) - TOP - 26.0
	var nth := 0
	for way: String in Stars.WAYS:
		for id: String in Stars.of_way(way):
			var at: Vector2 = Stars.ALL[id][1]
			_spots[id] = Vector2(UiStyle.MARGIN + wide * nth + lerpf(26.0, wide - 26.0, at.x), TOP + 24.0 + tall * at.y)
		nth += 1


func _show() -> void:
	var spare := Skill.spare()
	_head.text = "내 레벨 %d    %s" % [Skill.rank(), "밝힐 수 있는 별 %d" % spare if spare > 0 else "내 레벨이 오르면 별을 하나 더 밝힌다"]
	_again.visible = not Skill.stars.is_empty()
	_again.disabled = not Skill.can_redraw()
	_again.modulate.a = 0.45 if _again.disabled else 1.0
	_again.text = "정말 거두기" if _sure else "별 거두기"
	_light.visible = _picked != "" and not Skill.stars.has(_picked)
	if _picked == "":
		_name.text = "별을 눌러 보자"
		_about.text = "이어진 별을 하나씩 밝혀 나간다. 한 별자리를 깊이 가도 되고 섞어도 된다."
		return
	var star: Array = Stars.ALL[_picked]
	_name.text = "%s,  %s" % [Stars.WAYS[star[0]][0], star[3]] + ("   큰 별" if Stars.big(_picked) else "")
	var more := ""
	if Skill.stars.has(_picked):
		more = "  (밝힌 별)"
	elif not Skill.is_near(_picked):
		more = "  이어진 별을 먼저 밝혀야 한다."
	_about.text = NoteStyle.whole(star[4] + more)
	_light.disabled = not Skill.can_light(_picked)
	_light.modulate.a = 0.45 if _light.disabled else 1.0


func _kindle() -> void:
	if not Skill.light(_picked):
		return
	_last = _picked
	_burst = 1.0
	_sure = false
	Input.vibrate_handheld(60)
	_sound.stream = load("res://player/spell_on.ogg")
	_sound.pitch_scale = 1.0 + 0.04 * (Skill.stars.size() % 8)
	_sound.play()
	_show()


func _redraw() -> void:
	if not _sure:
		_sure = true
		_name.text = "별을 모두 거두어 다시 놓을까?"
		_about.text = "밝힌 별이 모두 꺼지고, 레벨만큼 다시 밝힐 수 있다. 한 번 거두면 %d일 뒤에야 또 거둘 수 있다." % Skill.REDRAW
		_again.text = "정말 거두기"
		return
	_sure = false
	Skill.redraw()
	_picked = ""
	_show()


func _on_touch(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed):
		return
	var best := ""
	for id: String in _spots:
		if _spots[id].distance_to(event.position) < DOT * 0.75 and (best == "" or _spots[id].distance_to(event.position) < _spots[best].distance_to(event.position)):
			best = id
	if best:
		_picked = best
		_sure = false
		_show()


func _process(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.05)
	_time += delta
	_burst = move_toward(_burst, 0.0, delta * 1.1)
	_paper.queue_redraw()


func _paint() -> void:
	_place()
	var nth := 0
	var wide := (_paper.size.x - UiStyle.MARGIN * 2.0) / 3.0
	for way: String in Stars.WAYS:
		var words := "%s  %d/%d" % [Stars.WAYS[way][0], Stars.of_way(way).filter(func(id: String) -> bool: return Skill.stars.has(id)).size(), Stars.of_way(way).size()]
		_paper.draw_string(UiStyle.BOLD, Vector2(UiStyle.MARGIN + wide * nth, TOP + 14.0), words, HORIZONTAL_ALIGNMENT_CENTER, wide, 15, Color(UiStyle.INK, 0.75))
		nth += 1
	for id: String in _spots:
		for from: String in Stars.ALL[id][2]:
			var lit: bool = Skill.stars.has(id) and Skill.stars.has(from)
			var half: bool = Skill.stars.has(id) or Skill.stars.has(from)
			var way: Vector2 = (_spots[id] - _spots[from]).normalized() * 11.0
			_paper.draw_line(_spots[from] + way, _spots[id] - way, Color(1.0, 0.84, 0.56, 0.80) if lit else Color(0.62, 0.72, 0.95, 0.34 if half else 0.17), 2.0 if lit else 1.2, true)
	for id: String in _spots:
		var at: Vector2 = _spots[id]
		var size := 7.5 if Stars.big(id) else 4.6
		if Skill.stars.has(id):
			var beat := 0.9 + 0.1 * sin(_time * 1.7 + at.x)
			_glow(at, size * 3.4 * beat, Color(1.0, 0.72, 0.32, 0.34))
			_twinkle(at, size * 2.5 * beat, Color(1.0, 0.90, 0.70))
			_paper.draw_circle(at, size, Color(1.0, 0.94, 0.80), true, -1.0, true)
		elif Skill.can_light(id):
			var beat := 0.5 + 0.5 * sin(_time * 3.2)
			_glow(at, size * (2.6 + 1.2 * beat), Color(0.62, 0.80, 1.0, 0.22 + 0.16 * beat))
			_paper.draw_circle(at, size, Color(0.72, 0.86, 1.0, 0.65 + 0.35 * beat), true, -1.0, true)
		else:
			_paper.draw_circle(at, size, Color(0.55, 0.62, 0.80, 0.50), true, -1.0, true)
			_paper.draw_circle(at, size - 1.6, Color(0.05, 0.07, 0.14), true, -1.0, true)
		if id == _picked:
			_paper.draw_arc(at, size + 8.0, 0.0, TAU, 40, Color(UiStyle.GOLD, 0.95), 1.6, true)
	if _burst > 0.0 and _spots.has(_last):
		var out := 1.0 - _burst
		_paper.draw_arc(_spots[_last], 10.0 + 60.0 * out, 0.0, TAU, 48, Color(1.0, 0.86, 0.58, _burst * _burst), 2.5 * _burst + 0.5, true)
		_glow(_spots[_last], 46.0 * _burst + 8.0, Color(1.0, 0.82, 0.50, 0.7 * _burst))


func _glow(at: Vector2, wide: float, color: Color) -> void:
	for i in 6:
		_paper.draw_circle(at, wide * (1.0 - i / 6.0), Color(color, color.a / 4.0))


## 별에서 네 갈래로 뻗는 가는 빛
func _twinkle(at: Vector2, long: float, color: Color) -> void:
	for way: Vector2 in [Vector2(1, 0), Vector2(0, 1)]:
		var side := Vector2(way.y, way.x) * 0.9
		_paper.draw_colored_polygon(PackedVector2Array([at - way * long, at + side, at + way * long, at - side]), Color(color, 0.75))
