extends CanvasLayer
## 테스트 버전에서 무엇이 무거운지 iPhone에서 직접 잰다. 왼쪽 위 숫자를 누르면 30초쯤 걸려 표를 보여 준다. 출시 전에 지운다.
## 같은 자리에서 한 가지씩 빼고 그려 보고, 줄어든 시간을 적는다.

## 앞의 하나는 지금 보는 곳. 마을 밖에서는 그것만 잰다
const VIEWS := {"지금 보는 곳": [], "골목": [Vector3(0, 1.6, -6), Vector3(0, 1.6, -20)], "여관 앞": [Vector3(-0.9, 0.45, -26.6), Vector3(-4, 1.6, -33)], "광장": [Vector3(0, 1.4, 8.8), Vector3(1.5, 1.4, 22)]}
const LEVEL := 2                 ## 견줄 수 있게 늘 같은 화질로 잰다
var settle := 0.5
var span := 0.8

var _label := Label.new()        # 지금 하는 일과 기기 정보
var _table := HBoxContainer.new() # 자리마다 한 칸
var _back := ColorRect.new()
var _busy := false


func _ready() -> void:
	layer = 101
	process_mode = Node.PROCESS_MODE_ALWAYS
	_back.color = Color(0, 0, 0, 0.72)
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.visible = false
	_back.gui_input.connect(func(event: InputEvent) -> void:
		if not _busy and event is InputEventMouseButton and event.pressed:
			_back.visible = false)
	add_child(_back)
	_label.position = Vector2(64, 40)
	_label.add_theme_font_size_override("font_size", 15)
	_back.add_child(_label)
	_table.position = Vector2(64, 72)
	_table.add_theme_constant_override("separation", 36)
	_table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(_table)


func run() -> void:
	if _busy:
		return
	_busy = true
	for column: Node in _table.get_children():
		column.queue_free()
	var scene := get_tree().current_scene
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var view := get_viewport()
	var usual := view.get_camera_3d()
	var level: int = Quality.level
	var was_active: bool = Quality.active
	Quality.active = false
	Quality.level = LEVEL
	Quality._apply()
	_back.visible = true
	_back.color.a = 0.0
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var camera := Camera3D.new()
	camera.fov = usual.fov
	camera.cull_mask = usual.cull_mask
	scene.add_child(camera)
	camera.current = true
	var sun: DirectionalLight3D = scene.get_node("Sun")
	var leaves := (scene.get_node("Nature").find_children("*", "MeshInstance3D", true, false) + scene.get_node("Square/Nature").find_children("*", "MeshInstance3D", true, false)).filter(func(node: MeshInstance3D) -> bool:
		return node.material_override is ShaderMaterial and node.material_override.shader.resource_path.ends_with("foliage.gdshader"))
	var people := get_tree().get_nodes_in_group("talkers").map(func(talk: Node) -> Node: return talk.owner).filter(func(person: Node3D) -> bool: return person.visible)
	people.append_array(get_tree().get_nodes_in_group("crowd"))
	var tests := [
		["전체", func(_on: bool) -> void: pass],
		["잎과 풀", func(on: bool) -> void:
			for leaf: Node3D in leaves: leaf.visible = on],
		["그림자", func(on: bool) -> void: sun.shadow_enabled = on],
		["사람", func(on: bool) -> void:
			for person: Node3D in people: person.visible = on],
		["벽과 길", func(on: bool) -> void:
			for walls: String in ["Static", "Square/Static"]: scene.get_node(walls).visible = on],
		["가장자리 다듬기", func(on: bool) -> void: view.msaa_3d = Quality.LEVELS[LEVEL].msaa if on else Viewport.MSAA_DISABLED],
		["화면 크기 절반", func(on: bool) -> void: view.scaling_3d_scale = Quality.LEVELS[LEVEL].scale * (1.0 if on else 0.7071)],
	]
	var device := "%s  Q%d  %s  %dx%d" % [OS.get_model_name(), LEVEL, "MetalFX" if view.scaling_3d_mode == Viewport.SCALING_3D_MODE_METALFX_SPATIAL else "일반 확대", view.size.x, view.size.y]
	var in_village: bool = Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(5, 0)) < 45.0
	for place: String in VIEWS:
		if VIEWS[place].is_empty():
			camera.global_transform = usual.global_transform
		elif in_village:
			camera.global_position = VIEWS[place][0]
			camera.look_at(VIEWS[place][1])
		else:
			continue
		var base := Vector3.ZERO
		var line := place + "\n"
		for test: Array in tests:
			_label.text = "재는 중… %s, %s" % [place, test[0]]
			test[1].call(false)
			var found := await _measure(view)
			test[1].call(true)
			if test[0] == "전체":
				base = found
				line += "GPU %.1f  한 장 %.1f  계산 %.1f ms" % [found.x, found.y, found.z]
			else:
				line += "\n  %s 빼면  GPU %+.1f  한 장 %+.1f" % [test[0], found.x - base.x, found.y - base.y]
		var column := Label.new()
		column.text = line
		column.add_theme_font_size_override("font_size", 13)
		column.visible = false
		_table.add_child(column)
	camera.queue_free()
	usual.current = true
	player.process_mode = Node.PROCESS_MODE_INHERIT
	Quality.level = level
	Quality._apply()
	Quality.active = was_active
	_back.color.a = 0.72
	_label.text = device + "    스크린샷을 찍은 뒤 화면을 누르면 닫혀요."
	for column: Label in _table.get_children():
		column.visible = true
	_busy = false


## 그래픽 칩, 한 장 전체, 스크립트에 든 시간(ms)의 평균
func _measure(view: Viewport) -> Vector3:
	await get_tree().create_timer(settle).timeout
	var sum := Vector3.ZERO
	var count := 0
	var from := Time.get_ticks_usec()
	while Time.get_ticks_usec() - from < span * 1e6 or count < 2:
		await get_tree().process_frame
		sum += Vector3(RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid()), 0, Quality.work_ms)
		count += 1
	return Vector3(sum.x / count, (Time.get_ticks_usec() - from) / 1000.0 / count, sum.z / count)
