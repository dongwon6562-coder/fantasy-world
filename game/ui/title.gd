class_name Title
extends CanvasLayer
## 게임을 켤 때 한 번, 어둠 위로 떠오르는 제목. 다른 때를 불러올 때는 나오지 않는다. 화면을 누르면 바로 걷힌다.

const NAME := "아르벨론"
const UNDER := "일곱 왕의 시대"

static var _shown := false

var _all := Control.new()
var _going := false


static func raise(on: Node) -> void:
	if _shown or DisplayServer.get_name() == "headless" or OS.has_environment("NO_TITLE"):
		return
	_shown = true
	on.add_child(Title.new())


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_all.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_all)
	var dark := ColorRect.new()
	dark.color = Color(0.012, 0.010, 0.010)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			_leave(0.5))
	_all.add_child(dark)
	var name_ := _line(UiStyle.BOLD, 74, UiStyle.GOLD, NAME, -62.0)
	var spread := FontVariation.new()        # 글자 사이를 넓혀 새긴 글씨처럼 보이게 한다
	spread.base_font = UiStyle.BOLD
	spread.spacing_glyph = 16
	name_.add_theme_font_override("font", spread)
	var rule := ColorRect.new()
	rule.color = Color(UiStyle.GOLD, 0.55)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.set_anchors_preset(Control.PRESET_CENTER)
	rule.offset_left = -130
	rule.offset_right = 130
	rule.offset_top = 40
	rule.offset_bottom = 41
	_all.add_child(rule)
	var under := _line(UiStyle.REGULAR, 21, UiStyle.INK, UNDER, 50.0)
	for one: CanvasItem in [name_, rule, under]:
		one.modulate.a = 0.0
	var rise := create_tween()
	rise.tween_interval(0.4)
	rise.tween_property(name_, "modulate:a", 1.0, 1.3).set_trans(Tween.TRANS_SINE)
	rise.parallel().tween_property(rule, "modulate:a", 1.0, 1.6)
	rise.parallel().tween_property(under, "modulate:a", 0.85, 1.4).set_delay(0.6)
	rise.tween_interval(1.5)
	rise.tween_callback(_leave.bind(1.6))


func _line(font: Font, points: int, color: Color, text: String, top: float) -> Label:
	var made := UiStyle.label(font, points, color)
	made.text = text
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	made.anchor_top = 0.5
	made.anchor_bottom = 0.5
	made.offset_top = top
	made.offset_bottom = top + points * 1.4
	_all.add_child(made)
	return made


func _leave(time: float) -> void:
	if _going:
		return
	_going = true
	(_all.get_child(0) as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade := create_tween()
	fade.tween_property(_all, "modulate:a", 0.0, time).set_trans(Tween.TRANS_SINE)
	fade.tween_callback(queue_free)
