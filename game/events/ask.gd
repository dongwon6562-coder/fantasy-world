class_name Ask
extends CanvasLayer
## 큰 사건에서 플레이어에게 묻는 창. 묻는 말 한 줄과 고를 말 몇 개가 뜬다.

signal chosen(index: int)


static func put(root: Node, question: String, options: Array) -> Ask:
	var made := Ask.new()
	root.add_child(made)
	made._build(question, options)
	return made


func _build(question: String, options: Array) -> void:
	layer = 11
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	var words := UiStyle.label(UiStyle.BOLD, 21, UiStyle.INK)
	words.text = question
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(words)
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	column.add_child(gap)
	for i in options.size():
		var one := UiStyle.button(options[i])
		one.custom_minimum_size = Vector2(330, 46)
		one.pressed.connect(func() -> void:
			chosen.emit(i)
			queue_free())
		column.add_child(one)
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(column)
	column.modulate.a = 0.0
	create_tween().tween_property(column, "modulate:a", 1.0, 0.4)
	Spot.hushed = true


func _exit_tree() -> void:
	Spot.hushed = false
