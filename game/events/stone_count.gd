class_name StoneCount
extends CanvasLayer
## 놓인 돌을 하나씩 세는 화면. 색마다 한 줄이고, 돌마다 놓은 사람의 이름이 뜬다.

signal finished

const COLOURS := {"blue": Color(0.24, 0.38, 0.72), "red": Color(0.74, 0.17, 0.12), "green": Color(0.30, 0.52, 0.22)}
const TITLES := {"blue": "푸른 돌", "red": "붉은 돌", "green": "초록 돌"}
const STONE := 24.0
const STEP := 0.20

var stones := {}
var mine := ""
var winner := ""

var _rows := {}
var _marks := {}
var _name: Label
var _click := AudioStreamPlayer.new()


func _ready() -> void:
	layer = 11
	Spot.hushed = true
	add_child(_click)
	_click.volume_db = -8.0
	var back := PanelContainer.new()
	back.add_theme_stylebox_override("panel", UiStyle.panel(0.62))
	back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	back.grow_horizontal = Control.GROW_DIRECTION_BOTH
	back.grow_vertical = Control.GROW_DIRECTION_BEGIN
	back.offset_bottom = -20
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	back.add_child(column)
	for side: String in Flags.SIDES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		column.add_child(row)
		var name := UiStyle.label(UiStyle.BOLD, 17, UiStyle.INK)
		name.text = TITLES[side]
		name.custom_minimum_size.x = 74
		row.add_child(name)
		var bed := HBoxContainer.new()
		bed.add_theme_constant_override("separation", 4)
		bed.custom_minimum_size = Vector2(15 * (STONE + 4.0), STONE)
		row.add_child(bed)
		_rows[side] = bed
		var many := UiStyle.label(UiStyle.BOLD, 20, UiStyle.GOLD)
		many.custom_minimum_size.x = 30
		many.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(many)
		_marks[side] = many
	_name = UiStyle.label(UiStyle.REGULAR, 16, UiStyle.INK)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.custom_minimum_size.y = 22
	column.add_child(_name)
	back.modulate.a = 0.0
	var show := create_tween()
	show.tween_property(back, "modulate:a", 1.0, 0.4)
	_count.call_deferred(back)


## 누가 이길지 끝까지 모르게 색을 섞어 놓고, 내 돌은 맨 나중에 놓는다
func _count(back: Control) -> void:
	await get_tree().create_timer(0.7).timeout
	var order := []
	for side: String in stones:
		for who: String in stones[side]:
			order.append([side, who])
	order.shuffle()
	if mine in Flags.SIDES:
		order.append([mine, ""])
	for one: Array in order:
		_place(one[0], one[1])
		await get_tree().create_timer(STEP if one[1] else 0.9).timeout
	await get_tree().create_timer(0.5).timeout
	_name.text = "%s 가장 많다." % PersonHarm.with(TITLES[winner], "이", "가")
	_name.add_theme_color_override("font_color", UiStyle.GOLD)
	for side: String in _rows:
		if side != winner:
			create_tween().tween_property(_rows[side].get_parent(), "modulate:a", 0.4, 0.5)
	await get_tree().create_timer(1.8).timeout
	var hide := create_tween()
	hide.tween_property(back, "modulate:a", 0.0, 0.5)
	await hide.finished
	finished.emit()
	queue_free()


func _place(side: String, who: String) -> void:
	var stone := Panel.new()
	var look := StyleBoxFlat.new()
	look.bg_color = COLOURS[side]
	look.set_corner_radius_all(int(STONE / 2))
	look.border_color = UiStyle.GOLD if who == "" else Color(0, 0, 0, 0.35)
	look.set_border_width_all(2 if who == "" else 1)
	look.shadow_color = Color(0, 0, 0, 0.4)
	look.shadow_size = 3
	look.shadow_offset = Vector2(0, 2)
	stone.add_theme_stylebox_override("panel", look)
	stone.custom_minimum_size = Vector2(STONE, STONE)
	stone.pivot_offset = Vector2(STONE, STONE) / 2
	stone.scale = Vector2(1.7, 1.7)
	_rows[side].add_child(stone)
	create_tween().tween_property(stone, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_marks[side].text = str(_rows[side].get_child_count())
	_name.text = "나의 돌" if who == "" else PersonHarm.name_of(who)
	_click.stream = load("res://events/sounds/stone_%d.ogg" % randi_range(1, 3))
	_click.pitch_scale = randf_range(0.92, 1.08)
	_click.play()


func _exit_tree() -> void:
	Spot.hushed = false
