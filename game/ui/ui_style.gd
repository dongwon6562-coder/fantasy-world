class_name UiStyle
extends RefCounted
## 화면에 쓰는 글자와 단추의 공통 모양.

const INK := Color(1.0, 0.965, 0.90)
const GOLD := Color(0.96, 0.78, 0.50)
const MARGIN := 72.0             ## iPhone의 둥근 모서리와 카메라를 피하는 여백
const REGULAR: Font = preload("res://ui/GowunBatang-Regular.ttf")
const BOLD: Font = preload("res://ui/GowunBatang-Bold.ttf")


static func label(font: Font, size: int, color: Color) -> Label:
	var made := Label.new()
	made.add_theme_font_override("font", font)
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	made.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	made.add_theme_constant_override("shadow_offset_y", 1)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func button(text: String, align := HORIZONTAL_ALIGNMENT_CENTER) -> Button:
	var made := Button.new()
	made.text = text
	made.alignment = align
	made.focus_mode = Control.FOCUS_NONE
	made.add_theme_font_override("font", REGULAR)
	made.add_theme_font_size_override("font_size", 17)
	for state in ["font_color", "font_hover_color"]:
		made.add_theme_color_override(state, INK)
	for state in ["font_pressed_color", "font_hover_pressed_color"]:
		made.add_theme_color_override(state, GOLD)
	made.add_theme_stylebox_override("normal", panel(0.62))
	made.add_theme_stylebox_override("hover", panel(0.62))
	made.add_theme_stylebox_override("pressed", panel(0.85))
	return made


## 화면 오른쪽 가운데 아래의 단추 자리. row가 커질수록 아래로 간다.
static func place_action(made: Button, row: int) -> void:
	made.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	made.offset_left = -MARGIN - 160
	made.offset_right = -MARGIN - 36
	made.offset_top = 8 + row * 54
	made.offset_bottom = made.offset_top + 46


## 화면 오른쪽 아래 모서리에서 잰 단추 자리
static func place_corner(made: Control, left: float, right: float, top: float, bottom: float) -> void:
	made.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	made.offset_left = -MARGIN - left
	made.offset_right = -MARGIN - right
	made.offset_top = -top
	made.offset_bottom = -bottom


static func panel(alpha: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.085, 0.055, 0.035, alpha)
	box.border_color = Color(GOLD, 0.55)
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	box.content_margin_left = 16
	box.content_margin_right = 16
	return box
