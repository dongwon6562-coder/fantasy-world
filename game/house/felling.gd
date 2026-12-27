class_name Felling
extends Node3D
## 집터 둘레의 전나무를 도끼로 베어 통나무를 얻는다. 벤 자리에는 그루터기가 남는다.

const MOST := 12                 ## 벨 수 있는 나무
const HITS := 6
const LOGS := 4                  ## 한 그루에서 나오는 통나무
const PER := 2                   ## 한 번에 나르는 통나무
const CUT := 0.55                ## 도끼가 박히는 높이
## 도끼의 자세: [자리, 기울기(도)]
const REST := [Vector3(0.24, -0.26, -0.44), Vector3(26, -8, -40)]
const RAISED := [Vector3(0.36, -0.12, -0.34), Vector3(48, -62, -62)]
const STRUCK := [Vector3(0.24, -0.19, -0.58), Vector3(2, 12, -84)]

var _trees: Array[Dictionary] = []
var _cut := {}                   # 벤 나무의 번호: 거기 남은 통나무
var _heaps := {}                 # 번호: 그루터기와 통나무 모형
var _spots := {}
var _now := -1                   # 베고 있는 나무
var _hits := 0
var _busy := false
var _axe := Node3D.new()
var _notch: MeshInstance3D
var _screen := CanvasLayer.new()
var _dark := ColorRect.new()
var _act: Button


func _ready() -> void:
	var forest: Forest = get_parent().get_parent()
	_trees = forest.trees_near(get_parent().global_position, 10.5, 27.0, MOST)
	for i in _trees.size():
		var spot := Spot.new(_trees[i].at.origin + Vector3(0, 1.45, 0), 2.6, _label.bind(i))
		spot.top_level = true
		spot.used.connect(_use.bind(i))
		add_child(spot)
		_spots[i] = spot
	_axe.add_child(HouseModel.piece("axe"))
	var arm: Node3D = load("res://people/models/arm_grip.glb").instantiate()
	PersonLook.dress(arm)
	Gear.keep_dressed(arm, "grip")
	arm.basis = Basis(Vector3.UP, deg_to_rad(-12)) * Basis(Vector3.BACK, deg_to_rad(112)) * Basis(Vector3.RIGHT, PI / 2.0)
	arm.position = -(arm.basis * Kitchen.GRIP)
	_axe.add_child(arm)
	for mesh: GeometryInstance3D in _axe.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_axe.top_level = true
	_axe.visible = false
	add_child(_axe)
	_notch = MeshInstance3D.new()
	_notch.mesh = _wedge()
	_notch.top_level = true
	_notch.visible = false
	add_child(_notch)
	_screen.layer = 9
	_screen.visible = false
	_act = UiStyle.button("내리치기")
	UiStyle.place_action(_act, 0)
	_act.offset_left -= 40
	_act.offset_bottom += 26
	_act.pressed.connect(_swing)
	_screen.add_child(_act)
	var quit := UiStyle.button("그만하기")
	UiStyle.place_action(quit, 2)
	quit.pressed.connect(stop)
	_screen.add_child(quit)
	add_child(_screen)
	var cover := CanvasLayer.new()
	cover.layer = 8
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.color = Color(0, 0, 0, 0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(_dark)
	add_child(cover)
	Memory.keep(self, "felling")


func remember() -> Dictionary:
	var kept := {}
	for i: int in _cut:
		kept[str(i)] = _cut[i]
	return {cut = kept}


func recall(kept: Dictionary) -> void:
	for key: String in kept.get("cut", {}):
		var i := int(key)
		if i < _trees.size() and not _cut.has(i):
			_cut[i] = int(kept.cut[key])
			(get_parent().get_parent() as Forest).take_tree(_trees[i].kind, _trees[i].index)
			_lay_logs(i)


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _label(i: int) -> String:
	if _now >= 0 or not get_parent().is_mine() or _player().is_working() or _player().is_holding():
		return ""
	if _cut.has(i):
		return "통나무 들기" if _cut[i] > 0 else ""
	return "나무 베기"


func _use(i: int) -> void:
	if _cut.has(i):
		_cut[i] -= PER
		_lay_logs(i)
		get_parent().take_up("logs", _spots[i].global_position)
		return
	_now = i
	_hits = 0
	Spot.hushed = true
	var player := _player()
	var tree: Transform3D = _trees[i].at
	var side: Vector3 = get_parent().global_position - tree.origin
	side = Vector3(side.x, 0, side.z).normalized()
	var trunk := 0.118 * tree.basis.get_scale().x
	player.hide_hand(true)
	get_tree().call_group("beside_choices", "make_room", true)
	player.work_at(tree.origin + side * (trunk + 0.92), tree.origin + Vector3(0, 0.24 + CUT + 0.12, 0), 1.60, 0.7)
	_axe.visible = true
	_pose(REST, REST, 0.0)
	_screen.visible = true
	_act.visible = true
	_notch.visible = false
	var cut := side.rotated(Vector3.UP, 0.75)      # 오른쪽 앞에서 찍어 들어간다
	_notch.global_transform = Transform3D(Basis(Vector3.UP, atan2(cut.x, cut.z)), tree.origin + Vector3(0, 0.24 + CUT, 0) + cut * trunk)


func stop() -> void:
	if _now < 0 or _busy:
		return
	_leave()
	_notch.visible = false


func _leave() -> void:
	_now = -1
	Spot.hushed = false
	_axe.visible = false
	_screen.visible = false
	_player().hide_hand(false)
	get_tree().call_group("beside_choices", "make_room", false)
	_player().leave_work()


func _process(_delta: float) -> void:
	if _axe.visible:
		var sway := sin(Time.get_ticks_msec() * 0.0012) * 0.004
		_axe.global_transform = _player().camera().global_transform * Transform3D(Basis.from_euler(_axe.get_meta("turn", REST[1]) * PI / 180.0), _axe.get_meta("place", REST[0]) + Vector3(0, sway, 0))


func _pose(from: Array, to: Array, t: float) -> void:
	_axe.set_meta("place", from[0].lerp(to[0], t))
	_axe.set_meta("turn", from[1].lerp(to[1], t))


func _swing() -> void:
	if _busy or _now < 0:
		return
	_busy = true
	var swing := create_tween()
	swing.tween_method(func(t: float) -> void: _pose(REST, RAISED, t), 0.0, 1.0, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	swing.tween_method(func(t: float) -> void: _pose(RAISED, STRUCK, t), 0.0, 1.0, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await swing.finished
	_hits += 1
	_strike()
	var back := create_tween()
	back.tween_interval(0.10)
	back.tween_method(func(t: float) -> void: _pose(STRUCK, REST, t), 0.0, 1.0, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await back.finished
	if _hits >= HITS:
		await _topple()
	_busy = false


func _strike() -> void:
	play(self, "axe_%d" % randi_range(1, 4), _notch.global_position, -2.0)
	Input.vibrate_handheld(35)
	_notch.visible = true
	var deep := float(_hits) / HITS
	_notch.scale = Vector3(lerpf(0.5, 1.05, deep), lerpf(0.35, 1.0, deep), lerpf(0.35, 1.0, deep))
	var chips := CPUParticles3D.new()
	chips.one_shot = true
	chips.explosiveness = 0.95
	chips.amount = 12
	chips.lifetime = 0.9
	chips.direction = Vector3(0, 0.7, 1.0)
	chips.spread = 38.0
	chips.initial_velocity_min = 1.0
	chips.initial_velocity_max = 2.8
	chips.angular_velocity_min = -500.0
	chips.angular_velocity_max = 500.0
	chips.scale_amount_min = 0.5
	chips.scale_amount_max = 1.5
	chips.gravity = Vector3(0, -9.0, 0)
	var chip := BoxMesh.new()
	chip.size = Vector3(0.030, 0.007, 0.018)
	chip.material = _fresh_wood()
	chips.mesh = chip
	add_child(chips)
	chips.global_transform = _notch.global_transform.orthonormalized()
	chips.emitting = true
	chips.finished.connect(chips.queue_free)


## 나무가 집터 바깥쪽으로 쓰러진다
func _topple() -> void:
	var i := _now
	var forest: Forest = get_parent().get_parent()
	var tree: Dictionary = _trees[i]
	var at: Transform3D = tree.at
	_act.visible = false
	var root := Node3D.new()
	add_child(root)
	root.top_level = true
	var low := at.origin + Vector3(0, 0.24 + CUT, 0)
	root.global_position = low
	for name: String in Forest.TREES[tree.kind][0][0]:
		var part := forest.piece(name, Color(0.7, 0.4, 0, 0))
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if name.begins_with("trunk") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if name.begins_with("trunk"):
			part.multimesh.mesh = _sawn(part.multimesh.mesh, (0.24 + CUT) / at.basis.get_scale().y)
		part.transform = Transform3D(at.basis, at.origin - low)
		root.add_child(part)
	var end := MeshInstance3D.new()
	end.mesh = CylinderMesh.new()
	end.mesh.top_radius = 0.118 * at.basis.get_scale().x
	end.mesh.bottom_radius = end.mesh.top_radius
	end.mesh.height = 0.012
	end.material_override = _fresh_wood()
	root.add_child(end)
	forest.take_tree(tree.kind, tree.index)
	_cut[i] = 0
	_lay_logs(i)
	_notch.visible = false
	_cut[i] = LOGS
	play(self, "fall", low, 3.0)
	var away: Vector3 = at.origin - get_parent().global_position
	away = Vector3(away.x, 0, away.z).normalized()
	var axis := Vector3.UP.cross(away)
	var fall := create_tween()
	fall.tween_method(func(t: float) -> void: root.basis = Basis(axis, deg_to_rad(86.0) * t * t * t), 0.0, 1.0, 2.15)
	fall.tween_callback(func() -> void:
		_player().jolt(Vector3(-1.5, 0, 0.8), Vector3.ZERO)
		Input.vibrate_handheld(160))
	fall.tween_method(func(t: float) -> void: root.basis = Basis(axis, deg_to_rad(86.0 - 2.4 * sin(t * PI) * (1.0 - t))), 0.0, 1.0, 0.5)
	fall.tween_interval(1.0)
	fall.tween_property(_dark, "color:a", 1.0, 0.5)
	await fall.finished
	root.queue_free()
	_lay_logs(i)
	_leave()
	var light := create_tween()
	light.tween_interval(0.35)
	light.tween_property(_dark, "color:a", 0.0, 0.8)
	get_tree().call_group("notice", "tell", "가지를 치고 통나무 네 토막을 냈다. 한 번에 둘씩 나를 수 있다.")


## 그루터기와, 남은 통나무
func _lay_logs(i: int) -> void:
	if _heaps.has(i):
		_heaps[i].queue_free()
	var at: Transform3D = _trees[i].at
	var root := Node3D.new()
	root.top_level = true
	add_child(root)
	root.global_position = at.origin + Vector3(0, 0.24, 0)
	var stump := HouseModel.piece("block")
	stump.scale = Vector3(0.95, 0.85, 0.95) * at.basis.get_scale().x
	stump.position.y = -0.06
	root.add_child(stump)
	var away: Vector3 = at.origin - get_parent().global_position
	away = Vector3(away.x, 0, away.z).normalized()
	for k in _cut[i]:
		var log_ := HouseModel.piece("cut")
		root.add_child(log_)
		var way := Vector3(away.z, 0, -away.x)
		var to: Vector3 = root.global_position + away * (0.75 + 0.27 * (k % 2 if k < 2 else 0) + (0.14 if k == 3 else 0.0) + (0.27 * (k - 1) if k == 2 else 0.0)) + way * 0.05 * k
		to = House.ground(self, to) + Vector3(0, 0.115 + (0.21 if k == 3 else 0.0), 0)
		log_.global_transform = Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x) + 0.05 * sin(k * 2.7)) * Basis(Vector3.RIGHT, k * 1.7), to)
	_heaps[i] = root
	_spots[i].global_position = root.global_position + away * 0.95 + Vector3(0, 0.25, 0)


## 자른 높이 아래를 없앤 줄기
static func _sawn(mesh: Mesh, low: float) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var data := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for k in range(0, order.size(), 3):
			if maxf(points[order[k]].y, maxf(points[order[k + 1]].y, points[order[k + 2]].y)) > low:
				kept.append_array(order.slice(k, k + 3))
		for k in points.size():
			if points[k].y < low:
				var narrow := minf(1.0, 0.118 / maxf(Vector2(points[k].x, points[k].z).length(), 0.01))
				points[k] = Vector3(points[k].x * narrow, low, points[k].z * narrow)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_INDEX] = kept
		if not kept.is_empty():
			made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return made


## 갓 드러난 나무의 속살
static func _fresh_wood() -> ShaderMaterial:
	return HouseModel.material("fresh", HouseModel.SURFACES.logend[0], {tint = Color(1.25, 1.05, 0.80)}, true)


## 도끼가 파낸 자리
func _wedge() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := 0.085
	var points := [Vector3(-wide, 0.085, 0.004), Vector3(wide, 0.085, 0.004), Vector3(wide, -0.045, 0.004), Vector3(-wide, -0.045, 0.004), Vector3(-wide * 0.7, 0.0, -0.075), Vector3(wide * 0.7, 0.0, -0.075)]
	for face: Array in [[0, 1, 5, 4], [3, 4, 5, 2]]:
		for k: int in [0, 1, 2, 0, 2, 3]:
			var at: Vector3 = points[face[k]]
			tool.set_uv(Vector2(at.x, at.y + at.z) * 2.0 + Vector2(0.5, 0.5))
			tool.add_vertex(at)
	tool.generate_normals()
	tool.generate_tangents()
	var made := tool.commit()
	made.surface_set_material(0, _fresh_wood())
	return made


static func play(from: Node, sound: String, at: Vector3, volume: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = load("res://house/sounds/%s.ogg" % sound)
	player.volume_db = volume
	player.unit_size = 5.0
	player.pitch_scale = randf_range(0.95, 1.05)
	player.finished.connect(player.queue_free)
	from.add_child(player)
	player.global_position = at
	player.play()
