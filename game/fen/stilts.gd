class_name Stilts
extends Node3D
## 장대 다리로 늪 걷기. 발판이 물 밑바닥에서 2.3m 위라 깊은 물과 꺼지는 진흙을 걸어서 건넌다. 타는 동안에는 player.perch가 이것을 가리킨다.
## 천천히 걸으면 저절로 바로 서지만, 빨리 걸을수록 좌우로 기운다. 기우는 쪽의 반대로 막대를 밀어 버틴다. 너무 기울면 물에 빠진다.
## 요르크의 깃대길: 물에 선 깃대 다섯을 차례로 돌아 떨어지지 않고 돌아온다.

const HIGH := 2.3                ## 발판의 높이
const EYE := 1.60
const SLOW := 1.5
const FAST := 3.5
const PACE := 1.05               ## 한 걸음의 길이(m)
const FALLS := 0.44              ## 이보다 기울면 넘어진다
const DEEP := 2.7                ## 이보다 깊은 데는 짚을 수 없다
const STEP_UP := 0.75
## 장대를 세워 둔 시렁: 마을로 들어가는 동쪽 길목의 요르크 곁, 꺼지는 진흙밭의 가장자리
const RACKS := [Vector2(-1795.6, 2654.8), Vector2(-2588.0, 2757.0)]
const FLAGS := [Vector2(-1806, 2677), Vector2(-1824, 2691), Vector2(-1843, 2702), Vector2(-1823, 2717), Vector2(-1803, 2706)]
const GOAL := Vector2(-1796, 2655)
const PAR := 60.0                ## 이보다 빠르면 요르크가 놀란다
const PRIZE := 24

static var here: Stilts

var on := false
var tilt := 0.0                  ## 기운 정도(라디안). 왼쪽이 양수
var speed := 0.0
var best := 0.0                  ## 깃대길의 가장 빠른 기록(초). 0이면 아직
var walked := 0.0                ## 지금까지 걸은 거리
var asked := false               ## 요르크에게 깃대길을 돌겠다고 했다. 오르면 바로 시작한다
var running := false             ## 깃대길을 도는 중
var clock := 0.0
var next := 0

var _lean := 0.0
var _eye := Vector3.ZERO
var _base := 0.0
var _rise := 0.0                 # 올라서는 정도(0~1)
var _gone := 0.0                 # 이번 걸음에서 간 거리
var _foot := 1.0                 # 지금 내딛는 쪽
var _plants := [Vector3.ZERO, Vector3.ZERO]
var _poles: Array[Node3D] = []
var _flags: Array[Node3D] = []
var _left: Node3D                # 내려서며 두고 온 장대
var _warned := 0.0
var _player: CharacterBody3D
var _layer := CanvasLayer.new()
var _button := UiStyle.button("내려서기")
var _board := Label.new()
var _wet := AudioStreamPlayer.new()
var _creak := AudioStreamPlayer.new()


func _ready() -> void:
	here = self
	name = "Stilts"
	Memory.keep(self, "stilts")
	process_priority = -20
	_layer.layer = 9
	_layer.visible = false
	UiStyle.place_action(_button, 1)
	_button.pressed.connect(step_off)
	_layer.add_child(_button)
	_board.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_board.offset_left = -260
	_board.offset_right = 260
	_board.offset_top = 22
	_board.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_board.add_theme_font_size_override("font_size", 22)
	_board.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_board.add_theme_constant_override("outline_size", 6)
	_layer.add_child(_board)
	add_child(_layer)
	_wet.volume_db = -9.0
	add_child(_wet)
	_creak.stream = load("res://wilds/sounds/mill_creak.ogg")
	_creak.volume_db = -14.0
	add_child(_creak)
	for i in RACKS.size():
		var at := Wilds.on(RACKS[i].x, RACKS[i].y)
		var rack := _pair()
		rack.position = at
		rack.rotation = Vector3(-0.10, 0.6 + i * 2.0, 0)
		add_child(rack)
		_spot(rack, at)
	for i in FLAGS.size():
		_flags.append(_flag(i))


func remember() -> Dictionary:
	return {best = best, walked = walked}


func recall(kept: Dictionary) -> void:
	best = kept.get("best", 0.0)
	walked = kept.get("walked", 0.0)


func _spot(of: Node3D, _at: Vector3) -> void:
	var spot := Spot.new(Vector3(0, 1.2, 0), 2.8, func() -> String: return "장대 다리에 오르기" if can_mount() else "")
	spot.used.connect(func() -> void:
		if of == _left:
			_left.queue_free()
			_left = null
		mount())
	of.add_child(spot)


## 장대 하나: 발판까지 오는 나무와 무릎에 매는 가죽띠
func _pole() -> Node3D:
	var root := Node3D.new()
	var wood := WildPlaces.look("deadwood")
	var hide := WildPlaces.look("leather")
	var parts := [[CylinderMesh.new(), Vector3(0, (HIGH + 0.42) * 0.5, 0), wood], [BoxMesh.new(), Vector3(0, HIGH - 0.04, -0.07), wood], [BoxMesh.new(), Vector3(0, HIGH - 0.17, -0.045), wood], [CylinderMesh.new(), Vector3(0, HIGH + 0.34, 0), hide], [CylinderMesh.new(), Vector3(0, 0.05, 0), hide]]
	(parts[0][0] as CylinderMesh).top_radius = 0.026
	(parts[0][0] as CylinderMesh).bottom_radius = 0.034
	(parts[0][0] as CylinderMesh).height = HIGH + 0.42
	(parts[1][0] as BoxMesh).size = Vector3(0.12, 0.05, 0.26)
	(parts[2][0] as BoxMesh).size = Vector3(0.05, 0.22, 0.07)
	for i: int in [3, 4]:
		(parts[i][0] as CylinderMesh).top_radius = 0.040
		(parts[i][0] as CylinderMesh).bottom_radius = 0.042
		(parts[i][0] as CylinderMesh).height = 0.09
	for part: Array in parts:
		if part[0] is CylinderMesh:
			(part[0] as CylinderMesh).radial_segments = 10
			(part[0] as CylinderMesh).rings = 1
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.position = part[1]
		node.material_override = part[2]
		node.visibility_range_end = 90.0
		root.add_child(node)
	return root


func _pair() -> Node3D:
	var root := Node3D.new()
	for side: float in [-0.16, 0.16]:
		var pole := _pole()
		pole.position.x = side
		pole.rotation.z = -side * 0.35
		root.add_child(pole)
	return root


## 물에 선 깃대. 차례가 된 것만 깃발이 밝다
func _flag(i: int) -> Node3D:
	var at := Wilds.on(FLAGS[i].x, FLAGS[i].y)
	var root := Node3D.new()
	root.position = at
	var mast := MeshInstance3D.new()
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.03
	shaft.bottom_radius = 0.045
	shaft.height = 6.0
	shaft.radial_segments = 8
	mast.mesh = shaft
	mast.position.y = 3.0
	mast.material_override = WildPlaces.look("deadwood")
	root.add_child(mast)
	var cloth := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = Vector2(0.95, 0.55)
	sheet.subdivide_width = 8
	sheet.subdivide_depth = 3
	cloth.mesh = sheet
	cloth.position = Vector3(0.50, 5.62, 0)
	cloth.material_override = WildPlaces.look("wool_gold" if i % 2 else "wool_red")
	root.add_child(cloth)
	for node: MeshInstance3D in [mast, cloth]:
		node.visibility_range_end = 260.0
	root.rotation.y = 0.7
	add_child(root)
	return root


func can_mount() -> bool:
	return not on and _player != null and _player.perch == null and not _player.riding.is_on() and not _player.wounds.fallen and _player.held_load() == null and not Village.locking and not get_tree().get_nodes_in_group("beasts").any(func(beast: Node) -> bool: return beast.is_hunting())


func mount() -> void:
	if not can_mount():
		return
	if _poles.is_empty():
		for i in 2:
			var pole := _pole()
			pole.top_level = true
			add_child(pole)
			_poles.append(pole)
	on = true
	tilt = 0.0
	_lean = 0.0
	speed = 0.0
	_rise = 0.0
	_gone = 0.0
	_player.blade.sheathe()
	_player.perch = self
	_player.velocity = Vector3.ZERO
	_base = _floor(_player.global_position)
	_eye = _player.eye_position()
	for i in 2:
		_plants[i] = _beside(i)
		_poles[i].visible = true
	Spot.hushed = true
	_layer.visible = true
	_creak.play()
	get_tree().call_group("notebook", "learn", "stilts")
	get_tree().call_group("notice", "tell", "살살 밀면 바로 선다. 빨리 걸으면 기우는데, 기우는 반대쪽으로 막대를 밀어 버티자.")
	if asked:
		begin()


## 스스로 내려선다. 그 자리에 세워 둔다
func step_off() -> void:
	if not on or _rise < 1.0:
		return
	_end()
	if _left != null:
		_left.queue_free()
		_left = null
	if Wilds.depth(Vector3(_player.global_position.x, _base, _player.global_position.z)) > 1.1:
		_told("물에 뛰어내렸다. 장대는 요르크가 건져다 시렁에 세워 둘 것이다.")
		return
	_left = _pair()
	_left.position = Vector3(_player.global_position.x, _base, _player.global_position.z) + Basis(Vector3.UP, _player._yaw) * Vector3(0.9, 0, -0.3)
	_left.position.y = _floor(_left.position)
	_left.rotation = Vector3(-0.08, _player._yaw, 0)
	add_child(_left)
	_spot(_left, _left.position)


## 넘어진다. 물이면 첨벙 빠지고 뭍이면 아프다
func topple() -> void:
	if not on:
		return
	var side := signf(tilt)
	_end()
	_player.throw_self(Basis(Vector3.UP, _player._yaw) * Vector3(-side, 0, 0), 3.0)
	_player.quake(0.07)
	Input.vibrate_handheld(120)
	var deep: float = Wilds.depth(Vector3(_player.global_position.x, _base, _player.global_position.z))
	_wet.stream = load("res://forest/sounds/splash_2.ogg")
	_wet.volume_db = -2.0 if deep > 0.3 else -60.0
	_wet.play()
	if deep < 0.3:
		_player.wounds.tumble(0.10)
	get_tree().call_group("notice", "tell", "넘어졌다! 장대는 요르크가 건져다 시렁에 세워 둘 것이다.")


func _end() -> void:
	on = false
	_player.perch = null
	_player._swing = 0.0
	_player.global_position = Vector3(_player.global_position.x, _base + 0.05, _player.global_position.z)
	_player.velocity = Vector3.ZERO
	Spot.hushed = false
	for pole in _poles:
		pole.visible = false
	if running:
		running = false
		_told("깃대길은 여기까지.")
	_board.text = ""
	_layer.visible = false


func _told(words: String) -> void:
	get_tree().call_group("notice", "tell", words)


func eye() -> Vector3:
	return _eye


func drive() -> void:
	pass


func begin() -> void:
	running = true
	clock = 0.0
	next = 0


## 발밑의 바닥. 물이 있으면 물 밑바닥이고, 마루가 있으면 마루다
func _floor(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, maxf(_base, at.y) + 1.1, at.z), Vector3(at.x, at.y - 8.0, at.z), 1, [_player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return maxf(hit.position.y, Wilds.height(at.x, at.z)) if hit else Wilds.height(at.x, at.z)


func _beside(i: int) -> Vector3:
	var at := _player.global_position + Basis(Vector3.UP, _player._yaw) * Vector3(-0.19 if i == 0 else 0.19, 0, -0.10)
	return Vector3(at.x, _floor(Vector3(at.x, _base, at.z)), at.z)


## 앞이 막혔는가: 벽, 너무 높은 턱, 짚을 수 없는 깊이
func _shut(way: Vector3) -> String:
	var at := Vector3(_player.global_position.x, _base, _player.global_position.z)
	var to := at + way * 0.8
	var space := get_world_3d().direct_space_state
	for up: float in [1.0, HIGH + 0.9]:
		var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, up, 0), to + Vector3(0, up, 0), 0xffffffff, [_player.get_rid()])
		if space.intersect_ray(query):
			return "wall"
	var ground := _floor(to)
	if ground - _base > STEP_UP:
		return "wall"
	if Wilds.water_at(to) - ground > DEEP:
		return "deep"
	return ""


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	if _left != null and _left.position.distance_to(_player.global_position) > 260.0:
		_left.queue_free()
		_left = null
	if not on:
		return
	if _player.wounds.fallen:
		_end()
		return
	_rise = minf(_rise + delta / 0.9, 1.0)
	var input: Vector2 = _player._stick_value + _player._keyboard()
	var push := clampf(-input.y, -0.5, 1.0) if _rise >= 1.0 else 0.0
	var want := 0.0 if absf(push) < 0.12 else signf(push) * lerpf(SLOW * 0.6, FAST, smoothstep(0.12, 1.0, absf(push)))
	speed = move_toward(speed, want, delta * (1.5 if absf(want) > absf(speed) else 3.4))
	var way := Basis(Vector3.UP, _player._yaw) * Vector3.FORWARD * signf(speed if speed != 0.0 else 1.0)
	if absf(speed) > 0.05:
		var shut := _shut(way)
		if shut:
			speed = 0.0
			if shut == "deep" and _warned <= 0.0:
				_warned = 5.0
				_told("장대가 바닥에 닿지 않는다. 더 깊은 데로는 못 간다.")
	_warned -= delta
	_balance(delta, input.x)
	if not on:
		return
	var gone := absf(speed) * delta
	var at := _player.global_position + way * gone
	walked += gone
	_gone += gone
	_base = lerpf(_base, _floor(Vector3(at.x, _base, at.z)), 1.0 - exp(-7.0 * delta))
	_player.global_position = Vector3(at.x, _base + HIGH * smoothstep(0.0, 1.0, _rise), at.z)
	_player.velocity = Vector3.ZERO
	if _gone >= PACE:
		_plant()
	_course(delta)


## 기울기. 빠를수록 스스로 더 기울고, 서 있으면 저절로 바로 선다
func _balance(delta: float, side: float) -> void:
	var haste := clampf((absf(speed) - SLOW * 0.9) / (FAST - SLOW * 0.9), 0.0, 1.0)
	_lean += (tilt * lerpf(-5.0, 2.1, haste) - side * 2.1 * smoothstep(0.1, 0.9, absf(side))) * delta
	_lean *= exp(-1.7 * delta)
	tilt += _lean * delta
	if absf(tilt) > FALLS:
		topple()
	elif absf(tilt) > FALLS * 0.55 and not _creak.playing:
		_creak.pitch_scale = randf_range(1.2, 1.5)
		_creak.play()
		Input.vibrate_handheld(30)


## 한 걸음을 짚는다. 빨리 걸을수록 몸이 더 쏠린다
func _plant() -> void:
	_gone = 0.0
	_foot = -_foot
	var i := 0 if _foot < 0.0 else 1
	_plants[i] = _beside(i) + Basis(Vector3.UP, _player._yaw) * Vector3(0, 0, -PACE * 0.55 * signf(speed))
	_plants[i].y = _floor(_plants[i])
	var haste := clampf((absf(speed) - SLOW * 0.9) / (FAST - SLOW * 0.9), 0.0, 1.0)
	_lean += _foot * randf_range(0.02, 0.07) + randf_range(-0.24, 0.24) * haste
	var deep: float = Wilds.water_at(_plants[i]) - _plants[i].y
	if deep > 0.1:
		_wet.stream = load("res://forest/sounds/splash_1.ogg")
		_wet.volume_db = -15.0 + 5.0 * haste
		_wet.pitch_scale = randf_range(1.15, 1.5)
		_wet.play()
		var forest := get_tree().get_first_node_in_group("forest")
		if forest != null:
			forest.ring(_plants[i], 0.5, get_tree().current_scene, _plants[i].y + deep)
	else:
		_player._steps.play()


func _course(delta: float) -> void:
	if not running:
		return
	clock += delta
	var goal: Vector2 = FLAGS[next] if next < FLAGS.size() else GOAL
	var flat := Vector2(_player.global_position.x, _player.global_position.z)
	_board.text = "깃대 %d/%d   %d초" % [next, FLAGS.size(), int(clock)] if next < FLAGS.size() else "요르크에게 돌아가기   %d초" % int(clock)
	if flat.distance_to(goal) < (3.2 if next < FLAGS.size() else 4.5):
		next += 1
		Input.vibrate_handheld(40)
		if next > FLAGS.size():
			_finish()


func _finish() -> void:
	running = false
	asked = false
	var first := best <= 0.0
	var faster := first or clock < best
	if faster:
		best = clock
	var words := "깃대길을 %d초에 돌았다." % int(clock)
	if first:
		Purse.gain(PRIZE)
		Deeds.add("stilts")
		words += " 요르크가 은화 몇 닢을 던져 주었다."
	elif faster:
		words += " 지금까지 가운데 가장 빠르다!"
	_told(words)
	_board.text = ""
	if is_instance_valid(FenLand.here):
		FenLand.here.stilted = "best" if clock < PAR and faster else "done"


func _process(delta: float) -> void:
	for i in _flags.size():
		var now := running and i == next
		_flags[i].scale = _flags[i].scale.lerp(Vector3.ONE * (1.0 if not now else 1.12 + 0.05 * sin(Time.get_ticks_msec() * 0.005)), 1.0 - exp(-6.0 * delta))
	if not on or _player == null:
		return
	_player._swing = tilt * 0.85
	var side := Basis(Vector3.UP, _player._yaw)
	var bob := sin(clampf(_gone / PACE, 0.0, 1.0) * PI)
	var body := _player.global_position
	var high := body + Vector3(0, EYE + 0.045 * bob, 0) + side * Vector3(-sin(tilt) * 1.9 + 0.07 * _foot * (1.0 - bob), -(1.0 - cos(tilt)) * 1.9, 0)
	_eye = _eye.lerp(high, 1.0 - exp(-(5.0 if _rise < 1.0 else 16.0) * delta))
	for i in 2:
		var plant: Vector3 = _plants[i]
		var mine := (i == 1) == (_foot < 0.0)          # 다음에 내디딜 쪽
		if mine and absf(speed) > 0.05:
			var t := clampf(_gone / PACE, 0.0, 1.0)
			var to := _beside(i) + side * Vector3(0, 0, -PACE * 0.55 * signf(speed))
			plant = plant.lerp(to, smoothstep(0.0, 1.0, t)) + Vector3(0, sin(t * PI) * 0.34, 0)
		var top := body + side * Vector3((-0.17 if i == 0 else 0.17) - sin(tilt) * 0.3, 0.02, -0.04)
		var up := (top - plant).normalized()
		var back := side * Vector3.BACK
		var x := up.cross(back).normalized()
		_poles[i].global_transform = Transform3D(Basis(x, up, x.cross(up)), top - up * HIGH)
