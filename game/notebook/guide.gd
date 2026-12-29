class_name Guide
extends Node3D
## 길 안내. 화면 위의 나침반이 갈 쪽을 가리키고, 가끔 바람에 날린 잎이 길을 따라 앞서간다.

const STEP := 0.72               ## 한 걸음
const LEAVES := 14
const GUST := 3.4                ## 잎이 다시 날릴 때까지
const FLIGHT := 3.0              ## 한 잎이 날아가는 시간
const FAR := 11.0                ## 잎이 앞서가는 거리
const LOOK := 7.0                ## 나침반은 길의 이만큼 앞을 가리킨다
const CLOSE := {"place": 3.0, "who": 2.4, "beast": 3.4, "grow": 2.2, "site": 15.0, "trail": 3.6, "herd": 4.0}

var goal := ""                   ## Landmarks.find에 넘길 목적지. 비어 있으면 쉰다
var task := ""                   ## 이 약속을 따라가는 중이면 그 이름
var way: Array[Vector3] = []
var away := 0.0                  ## 길을 따라 남은 거리

var _player: Node3D
var _wait := 0.0
var _gust := 1.2
var _screen := CanvasLayer.new()
var _face := Button.new()
var _name: Label
var _steps: Label
var _turn := 0.0
var _swarm := MultiMeshInstance3D.new()
var _ground: Array[Vector3] = []
var _flown := FLIGHT * 2.0
var _seeds: Array[Vector4] = []


func _ready() -> void:
	add_to_group("guide")
	_build_screen()
	_build_leaves()
	Memory.keep(self, "guide")


func remember() -> Dictionary:
	return {goal = goal, task = task}


func recall(kept: Dictionary) -> void:
	goal = kept.get("goal", "")
	task = kept.get("task", "")


func start(to: String, from_task := "") -> void:
	goal = to
	task = from_task
	_wait = 0.0
	_gust = 0.4
	_process(0.0)


func stop() -> void:
	goal = ""
	task = ""
	way.clear()


func is_on() -> bool:
	return goal != ""


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	_fly(delta)
	_screen.visible = goal != "" and not way.is_empty() and not _player.is_working()
	if goal == "":
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.7
		_find_way()
		if goal == "":
			return
	_point(delta)
	_gust -= delta
	if _gust <= 0.0 and not Place.is_indoors(_player.global_position) and away > 5.0:
		_gust = GUST
		_send_leaves()


func _find_way() -> void:
	if task:                       # 일이 다음으로 넘어가면 목적지도 따라간다
		var found := (get_tree().get_first_node_in_group("notebook") as Notebook).notes.promises().filter(func(one: Dictionary) -> bool: return one.key == task)
		if found.is_empty():
			stop()
			return
		goal = found[0].goal
	var here := _player.global_position
	var there := Landmarks.find(goal, _player)
	if not there.is_finite():
		get_tree().call_group("notice", "tell", "이제 그곳으로 가는 길을 모르겠다.")
		stop()
		return
	way = Ways.between(here, there)
	away = Ways.length(here, way)
	_name.text = Landmarks.title(goal)
	_steps.text = "%d걸음" % maxi(roundi(away / STEP), 1)
	var flat := Vector2(here.x - there.x, here.z - there.z).length()
	if flat < CLOSE[goal.get_slice(" ", 0)] and absf(here.y - there.y) < 3.5:
		get_tree().call_group("notice", "tell", _arrived())
		Input.vibrate_handheld(30)
		stop()


func _arrived() -> String:
	match goal.get_slice(" ", 0):
		"who": return "%s 여기 있다." % PersonHarm.with(Landmarks.title(goal), "이", "가")
		"grow": return "이 근처에 %s 있다." % PersonHarm.with(Landmarks.title(goal), "이", "가")
		"trail": return "흔적이 있다. 바닥과 나무를 살펴보자."
		"site": return "이 근처다. 조심하자."
	return "%s에 다 왔다." % Landmarks.title(goal)


# ---------------------------------------------------------------- 나침반

func _build_screen() -> void:
	_screen.layer = 7
	_screen.visible = false
	add_child(_screen)
	var box := Control.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	box.offset_left = -80
	box.offset_right = 80
	box.offset_top = 10
	box.offset_bottom = 54
	_screen.add_child(box)
	_face.flat = true
	_face.focus_mode = Control.FOCUS_NONE
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.draw.connect(_draw_face)
	_face.pressed.connect(func() -> void: get_tree().call_group("notebook", "open", "map"))
	box.add_child(_face)
	_name = UiStyle.label(UiStyle.BOLD, 15, UiStyle.INK)
	_name.position = Vector2(50, 3)
	box.add_child(_name)
	_steps = UiStyle.label(UiStyle.REGULAR, 13, UiStyle.GOLD)
	_steps.position = Vector2(50, 22)
	box.add_child(_steps)


func _point(delta: float) -> void:
	var here := _player.global_position
	var next := Ways.ahead(here, way, LOOK)
	var to := Vector2(next.x - here.x, next.z - here.z)
	if to.length() < 0.3:
		return
	var look: Vector3 = -_player.camera().global_basis.z
	var turn := Vector2(look.x, look.z).angle_to(to)
	_turn = lerp_angle(_turn, turn, 1.0 - exp(-9.0 * delta) if delta > 0.0 else 1.0)
	_face.queue_redraw()


func _draw_face() -> void:
	var mid := Vector2(22, 22)
	_face.draw_circle(mid + Vector2(0, 1.5), 21.5, Color(0, 0, 0, 0.35), true, -1, true)
	_face.draw_circle(mid, 21.0, Color(0.36, 0.215, 0.11), true, -1, true)
	_face.draw_circle(mid, 21.0, Color(0.66, 0.47, 0.26), false, 1.2, true)
	_face.draw_circle(mid, 17.0, Color(0.93, 0.86, 0.71), true, -1, true)
	_face.draw_circle(mid, 17.0, Color(0.20, 0.12, 0.07, 0.8), false, 1.0, true)
	for i in 8:
		var out := Vector2.UP.rotated(i * PI / 4.0)
		_face.draw_line(mid + out * (13.0 if i % 2 == 0 else 14.6), mid + out * 16.4, Color(0.20, 0.12, 0.07, 0.75), 1.1, true)
	var way_ := Vector2.UP.rotated(_turn)
	var side := way_.orthogonal() * 3.7
	_face.draw_colored_polygon(PackedVector2Array([mid + way_ * 13.5, mid + side, mid - side]), Color(0.70, 0.16, 0.10))
	_face.draw_colored_polygon(PackedVector2Array([mid - way_ * 11.0, mid + side, mid - side]), Color(0.23, 0.15, 0.10))
	_face.draw_circle(mid, 1.9, Color(0.86, 0.68, 0.38), true, -1, true)


# ---------------------------------------------------------------- 바람에 날리는 잎

func _build_leaves() -> void:
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 가운데 잎맥에서 접힌 작은 잎. 길이 1
	var rim := [Vector2(0.0, 0.0), Vector2(0.22, 0.22), Vector2(0.31, 0.48), Vector2(0.19, 0.76), Vector2(0.0, 1.0)]
	for side: float in [-1.0, 1.0]:
		for i in rim.size() - 1:
			var a := Vector3(rim[i].x * side, absf(rim[i].x) * 0.45 + rim[i].y * rim[i].y * 0.16, rim[i].y - 0.5)
			var b := Vector3(rim[i + 1].x * side, absf(rim[i + 1].x) * 0.45 + rim[i + 1].y * rim[i + 1].y * 0.16, rim[i + 1].y - 0.5)
			var c := Vector3(0, rim[i].y * rim[i].y * 0.16, rim[i].y - 0.5)
			var d := Vector3(0, rim[i + 1].y * rim[i + 1].y * 0.16, rim[i + 1].y - 0.5)
			for at: Vector3 in [c, a, b, c, b, d]:
				leaf.set_color(Color(1, 1, 1) * (0.72 + absf(at.x) * 1.4))
				leaf.add_vertex(at)
	leaf.generate_normals()
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.roughness = 0.9
	look.metallic_specular = 0.2
	look.emission_enabled = true
	look.emission = Color(0.55, 0.36, 0.12)
	look.emission_energy_multiplier = 0.30      # 밤에도 희미하게 보인다
	leaf.set_material(look)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = leaf.commit()
	many.instance_count = LEAVES
	_swarm.multimesh = many
	_swarm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_swarm.top_level = true
	_swarm.custom_aabb = AABB(Vector3(-20, -8, -20), Vector3(40, 16, 40))
	_swarm.visible = false
	add_child(_swarm)


func _send_leaves() -> void:
	var here := _player.global_position
	_ground.clear()
	var space := get_world_3d().direct_space_state
	var high := here.y
	for i in 7:
		var at := Ways.ahead(here, way, 0.8 + i * FAR / 6.0)
		var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, high + 1.6, at.z), Vector3(at.x, high - 4.0, at.z))
		query.exclude = [_player.get_rid()]
		var hit := space.intersect_ray(query)
		if hit and not hit.collider is CharacterBody3D:
			high = hit.position.y
		_ground.append(Vector3(at.x, high, at.z))
	_seeds.clear()
	for i in LEAVES:
		_seeds.append(Vector4(randf_range(-0.6, 0.6), randf_range(0.45, 1.35), randf() * TAU, randf_range(0.0, 0.9)))
		_swarm.multimesh.set_instance_color(i, [Color(0.60, 0.40, 0.10), Color(0.52, 0.22, 0.07), Color(0.40, 0.42, 0.12), Color(0.68, 0.50, 0.17)].pick_random())
	_swarm.global_position = here
	_flown = 0.0
	_swarm.visible = true


func _fly(delta: float) -> void:
	if not _swarm.visible:
		return
	_flown += delta
	if _flown > FLIGHT + 0.9:
		_swarm.visible = false
		return
	for i in LEAVES:
		var one := _seeds[i]
		var t := clampf((_flown - one.w) / FLIGHT, 0.0, 1.0)
		var along := t * t * (1.6 - 0.6 * t) * (_ground.size() - 1)
		var k := mini(int(along), _ground.size() - 2)
		var at := _ground[k].lerp(_ground[k + 1], along - k)
		var ahead := (_ground[k + 1] - _ground[k]).normalized()
		var wave := sin(_flown * 3.1 + one.z)
		at += ahead.cross(Vector3.UP) * (one.x + wave * 0.16) + Vector3.UP * (0.12 + one.y * sin(PI * clampf(t * 0.92 + 0.08, 0.0, 1.0)) + wave * 0.07)
		var size := (0.075 + 0.045 * fposmod(one.z * 7.0, 1.0)) * smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.86, 1.0, t))
		var spin := Basis.from_euler(Vector3(_flown * 4.3 + one.z, _flown * 2.6 + one.z * 2.0, _flown * 3.4))
		_swarm.multimesh.set_instance_transform(i, Transform3D(spin.scaled(Vector3.ONE * maxf(size, 0.0001)), at - _swarm.global_position))
