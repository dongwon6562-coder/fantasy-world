class_name NoteStyle
extends RefCounted
## 수첩에 쓰는 손글씨와 잉크, 종이 위의 단추.

const FONT: Font = preload("res://notebook/NanumPenScript-Regular.ttf")
const INK := Color(0.19, 0.115, 0.07)
const FADED := Color(0.42, 0.31, 0.215)
const RED := Color(0.62, 0.15, 0.09)
const BAND := Color(0.86, 0.62, 0.25, 0.34)      ## 색연필로 그은 자리


## 한글이 낱말 가운데에서 줄이 바뀌지 않게 글자 사이를 붙인다
static func whole(text: String) -> String:
	var out := ""
	for i in text.length():
		out += text[i]
		if text[i] != " " and i + 1 < text.length() and text[i + 1] != " ":
			out += "\u2060"
	return out


static func label(size: int, color := INK, wrap := true) -> Label:
	var made := Label.new()
	made.add_theme_font_override("font", FONT)
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	made.add_theme_constant_override("line_spacing", -1)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return made


## 글씨만 있는 줄. 누르면 색연필 자국이 남는다
static func row(text := "", size := 23) -> Button:
	var made := Button.new()
	made.text = text
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.focus_mode = Control.FOCUS_NONE
	made.mouse_filter = Control.MOUSE_FILTER_PASS        # 줄 위에서 끌어도 쪽이 밀린다
	made.clip_text = true
	made.add_theme_font_override("font", FONT)
	made.add_theme_font_size_override("font_size", size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		made.add_theme_color_override(state, INK)
	made.add_theme_color_override("font_disabled_color", FADED)
	mark(made, false)
	return made


static func mark(made: Button, on: bool) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		made.add_theme_stylebox_override(state, _band(BAND if on or state == "pressed" else Color(BAND, 0.0)))


## 테두리를 펜으로 두른 단추
static func button(text: String) -> Button:
	var made := row(text, 24)
	made.alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_STOP
	made.custom_minimum_size.y = 44
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.80, 0.55, 0.22, 0.55 if state == "pressed" else 0.20)
		box.border_color = Color(INK, 0.8)
		box.set_border_width_all(1)
		box.border_width_bottom = 2
		box.corner_radius_top_left = 9
		box.corner_radius_top_right = 4
		box.corner_radius_bottom_right = 11
		box.corner_radius_bottom_left = 5
		made.add_theme_stylebox_override(state, box)
	return made


static func _band(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.skew = Vector2(0.10, 0.0)
	box.corner_radius_top_left = 7
	box.corner_radius_bottom_right = 9
	box.corner_radius_top_right = 3
	box.corner_radius_bottom_left = 3
	box.content_margin_left = 6
	box.content_margin_right = 4
	return box
