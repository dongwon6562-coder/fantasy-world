class_name Fishing
extends Node3D
## 개울가에서 하는 낚시. 던지고, 찌가 가라앉으면 당겨서 걸고, 물고기가 달아날 때는 줄을 늦추며 끌어낸다.

const WINDOW := 1.25             ## 찌가 가라앉은 뒤 당길 수 있는 시간
const TIRED := 1.35              ## 한 마리 잡을 때마다 다음 입질이 이만큼 늦어진다
const HELD := Vector3(0.17, -0.235, -0.50)       ## 눈에서 본 손잡이의 자리
const REST := Vector3(17.0, 6.0, 0.0)           ## 들고 있을 때의 기울기(도)
const TIP := Vector3(0, 0.28, -2.5)             ## 낚싯대에서 본 끝
const MOUTH := Vector3(-0.16, 0.04, 0)          ## 송어에서 본 입
const GRIP := Kitchen.GRIP

var forest: Forest                ## 낚싯대의 모형과 물결을 빌려 온다
var state := ""                  ## "" 안 함, ready, cast, wait, bite, fight, show

var _rod := Node3D.new()
var _stick: MultiMeshInstance3D       # 자리에 세워 둔 낚싯대
var _line := MeshInstance3D.new()
var _bob := Node3D.new()
var _fish: Node3D
var _spot: Spot
var _at := Vector3.ZERO          # 찌가 뜬 자리
var _wait := 0.0
var _nibble := 0.0
var _dip := 0.0
var _pull := 0.0                 # 낚싯대가 휜 정도
var _tension := 0.0
var _near := 0.0                 # 끌어온 정도
var _run := 0.0                  # 달아나는 시간. 음수면 쉬는 시간
var _holding := false
var _caught := 0
var _size := 1.0                 # 월척은 크다
var _day := -1
var _known := false
var _lean := Vector3.ZERO
var _screen := CanvasLayer.new()
var _act: Button
var _quit: Button
var _bar := Control.new()
var _fill := ColorRect.new()
var _pulled := ColorRect.new()
var _splash := AudioStreamPlayer.new()
var _reel := AudioStreamPlayer.new()


func _ready() -> void:
	forest = _find_forest()
	_place()
	_stick = forest.piece("rod__0", Color(0.8, 0.4, 0, 0))
	_stick.position = Vector3(0.62, 0.55, 0.15)
	_stick.rotation_degrees = Vector3(64, 24, 0)
	add_child(_stick)
	_spot = Spot.new(Vector3(0.62, 0.85, -0.1), 2.3, _label)
	_spot.used.connect(start)
	add_child(_spot)
	_rod.add_child(forest.piece("rod__0", Color(0.8, 0.4, 0, 0)))
	var arm: Node3D = load("res://people/models/arm_grip.glb").instantiate()
	PersonLook.dress(arm)
	Gear.keep_dressed(arm, "grip")
	arm.basis = Basis(Vector3.UP, deg_to_rad(-12)) * Basis(Vector3.BACK, deg_to_rad(62)) * Basis(Vector3.RIGHT, PI / 2.0)        # 팔꿈치는 오른쪽 아래, 엄지는 낚싯대 끝 쪽
	arm.position = Vector3(0, 0, -0.16) - arm.basis * GRIP
	_rod.add_child(arm)
	for mesh: GeometryInstance3D in _rod.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rod.visible = false
	add_child(_rod)
	_line.mesh = ImmediateMesh.new()
	var thread := StandardMaterial3D.new()
	thread.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	thread.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	thread.albedo_color = Color(0.80, 0.80, 0.76, 0.55)
	thread.cull_mode = BaseMaterial3D.CULL_DISABLED
	_line.material_override = thread
	_line.top_level = true
	_line.visible = false
	add_child(_line)
	_make_bob()
	_make_screen()
	for sound: AudioStreamPlayer in [_splash, _reel]:
		add_child(sound)
	_reel.stream = load("res://forest/sounds/reel.ogg")
	_reel.volume_db = -9.0
	Memory.keep(self, _memory())


func _find_forest() -> Forest:
	return get_parent()


func _place() -> void:
	var spot: Array = forest.plan.fishing
	position = Vector3(spot[0], spot[1], spot[2])


func _memory() -> String:
	return "fishing"


## 그 자리에서 가장 가까운 물 위
func _water(at: Vector3) -> Vector3:
	return forest.on_stream(at)


func _ring(at: Vector3, strength: float) -> void:
	forest.ring(at, strength)


## 이 자리에서 잰 만큼 떨어진 곳
func _from(way: Vector3) -> Vector3:
	return global_position + global_basis * way


func remember() -> Dictionary:
	return {caught = _caught, day = _day, known = _known}


func recall(kept: Dictionary) -> void:
	_caught = int(kept.get("caught", 0))
	_day = int(kept.get("day", -1))
	_known = kept.get("known", false)


func _make_bob() -> void:
	for part: Array in [[Color(0.62, 0.06, 0.03), 0.0], [Color(0.86, 0.82, 0.72), -0.022]]:
		var ball := MeshInstance3D.new()
		var round_ := SphereMesh.new()
		round_.radius = 0.024
		round_.height = 0.05
		round_.radial_segments = 14
		round_.rings = 7
		ball.mesh = round_
		ball.position.y = part[1]
		var paint := StandardMaterial3D.new()
		paint.albedo_color = part[0]
		paint.roughness = 0.35
		ball.material_override = paint
		_bob.add_child(ball)
	_bob.top_level = true
	_bob.visible = false
	add_child(_bob)


func _make_screen() -> void:
	_screen.layer = 9
	_screen.visible = false
	_act = UiStyle.button("던지기")
	UiStyle.place_action(_act, 0)
	_act.offset_left -= 40
	_act.offset_bottom += 26
	_act.button_down.connect(func() -> void: _holding = true; _press())
	_act.button_up.connect(func() -> void: _holding = false)
	_screen.add_child(_act)
	_quit = UiStyle.button("그만하기")
	UiStyle.place_action(_quit, 2)
	_quit.pressed.connect(stop)
	_screen.add_child(_quit)
	# 줄이 버티는 정도와 끌어온 거리
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_bar.offset_left = -130
	_bar.offset_right = 130
	_bar.offset_top = -58
	_bar.offset_bottom = -34
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := ColorRect.new()
	back.color = Color(0.085, 0.055, 0.035, 0.62)
	back.size = Vector2(260, 14)
	_bar.add_child(back)
	_fill.position = Vector2(2, 2)
	_fill.size = Vector2(0, 10)
	_bar.add_child(_fill)
	_pulled.position = Vector2(0, 18)
	_pulled.size = Vector2(0, 3)
	_pulled.color = Color(UiStyle.INK, 0.8)
	_bar.add_child(_pulled)
	_bar.visible = false
	_screen.add_child(_bar)
	add_child(_screen)


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _label() -> String:
	return "" if state != "" or _player().is_working() or _player().held_load() != null else "낚시하기"


func start() -> void:
	if state != "":
		return
	if _day != Day.count:
		_day = Day.count
		_caught = 0
	var player := _player()
	state = "ready"
	Spot.hushed = true
	player.hide_hand(true)
	player.work_at(_from(Vector3(0, 0, 0.1)), _from(Vector3(2.6, -1.3, -4.2)), 1.62, 0.8)
	get_tree().call_group("beside_choices", "make_room", true)
	_stick.visible = false
	_rod.visible = true
	_lean = Vector3(-40, 0, 0)
	create_tween().tween_property(self, "_lean", Vector3.ZERO, 0.8).set_trans(Tween.TRANS_SINE)
	_screen.visible = true
	_say_act("던지기")
	if not _known:
		_known = true
		get_tree().call_group("notebook", "learn", "fish")
		get_tree().call_group("notice", "tell", _whose())


func stop() -> void:
	if state == "":
		return
	state = ""
	_holding = false
	Spot.hushed = false
	_screen.visible = false
	_bar.visible = false
	_rod.visible = false
	_stick.visible = true
	_bob.visible = false
	_line.visible = false
	_reel.stop()
	if is_instance_valid(_fish):
		_fish.queue_free()
	get_tree().call_group("beside_choices", "make_room", false)
	_player().hide_hand(false)
	_player().leave_work()


func _whose() -> String:
	return "로타르의 낚싯대다. 찌가 쑥 가라앉으면 당기자."


func _first_words() -> String:
	return "송어를 낚았다! 브루노가 좋아할 것 같다."


func _say_act(text: String) -> void:
	_act.text = text
	_act.visible = text != ""


func _press() -> void:
	match state:
		"ready":
			_cast()
		"wait":
			_tell("너무 일찍 당겼다." if _nibble > 0.0 else "아직 아무것도 물지 않았다.")
			_reel_in()
		"bite":
			_hook()


func _tell(text: String) -> void:
	get_tree().call_group("notice", "tell", text)


func _cast() -> void:
	state = "cast"
	_say_act("")
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(self, "_lean", Vector3(62, 0, 0), 0.45).set_ease(Tween.EASE_OUT)
	back.tween_property(self, "_lean", Vector3(-16, 0, 0), 0.20).set_ease(Tween.EASE_IN)
	await back.finished
	if state != "cast":
		return
	_play("res://forest/sounds/cast.ogg", -6.0)
	create_tween().tween_property(self, "_lean", Vector3.ZERO, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_at = _water(_from(Vector3(randf_range(2.0, 3.6), 0, -3.2)))
	_bob.visible = true
	_line.visible = true
	var from := _tip()
	var fly := create_tween()
	fly.tween_method(func(t: float) -> void: _bob.global_position = from.lerp(_at, t) + Vector3(0, sin(t * PI) * 1.5, 0), 0.0, 1.0, 0.75)
	await fly.finished
	if state != "cast":
		return
	_plop(0.8)
	state = "wait"
	_wait = randf_range(4.0, 11.0) * pow(TIRED, _caught) * (0.6 if Weather.is_raining() else 1.0) * (0.6 if Life.has("fish", 2) else 1.0)
	_nibble = 0.0
	_say_act("당기기")


## 찌를 거두고 처음으로 돌아간다
func _reel_in() -> void:
	state = "ready"
	_bob.visible = false
	_line.visible = false
	_bar.visible = false
	_reel.stop()
	_holding = false
	_plop(0.4)
	_say_act("던지기")


func _hook() -> void:
	state = "fight"
	_near = 0.0
	_tension = 0.35
	_run = -randf_range(0.8, 1.4)
	_bar.visible = true
	_say_act("누르고 있기")
	_plop(1.0)
	Input.vibrate_handheld(60)
	_fish = Kit.food("trout")
	add_child(_fish)
	_fish.top_level = true
	_size = 1.6 if Life.has("fish", 5) else 1.0
	if _caught == 0:
		_tell("걸렸다! 힘껏 달아날 때는 손을 놓자.")


func _process(delta: float) -> void:
	if state == "":
		return
	var eye: Camera3D = _player().camera()
	var bend := _pull * 0.10
	var sway := Vector3(sin(Time.get_ticks_msec() * 0.0011), sin(Time.get_ticks_msec() * 0.0009), 0) * 0.5
	_rod.global_transform = eye.global_transform * Transform3D(Basis.from_euler((REST + _lean + sway + Vector3(9.0 * _pull, 0, 0)) * PI / 180.0), HELD)
	forest.bend_rod(_rod.get_child(0), bend)
	match state:
		"wait":
			_wait_for_bite(delta)
		"bite":
			_wait -= delta
			_dip = lerpf(_dip, 0.20, 1.0 - exp(-14.0 * delta))
			_pull = lerpf(_pull, 0.5, 1.0 - exp(-8.0 * delta))
			if _wait <= 0.0:
				_tell("놓쳤다. 미끼만 먹고 갔다.")
				_reel_in()
		"fight":
			_fight(delta)
		"ready", "cast":
			_pull = lerpf(_pull, 0.0, 1.0 - exp(-6.0 * delta))
	if state in ["wait", "bite"]:
		_bob.global_position = _at + Vector3(sin(Time.get_ticks_msec() * 0.0013) * 0.03, sin(Time.get_ticks_msec() * 0.0031) * 0.006 - _dip, 0)
	if _line.visible:
		_draw_line(eye)


func _wait_for_bite(delta: float) -> void:
	_wait -= delta
	_dip = lerpf(_dip, 0.0, 1.0 - exp(-7.0 * delta))
	_pull = lerpf(_pull, 0.06, 1.0 - exp(-5.0 * delta))
	_nibble -= delta
	if _wait < 2.6 and _wait > 0.7 and _nibble < -0.75:     # 톡톡 건드려 본다
		_nibble = randf_range(0.15, 0.4)
		_dip = randf_range(0.03, 0.055)
		_plop(0.15)
		Input.vibrate_handheld(12)
	if _wait <= 0.0:
		state = "bite"
		_wait = WINDOW * (1.0 + 0.4 * Life.ease_of("fish") + (0.3 if Life.has("fish", 1) else 0.0))
		_plop(0.7)
		Input.vibrate_handheld(120)


func _fight(delta: float) -> void:
	_run = move_toward(_run, 0.0, delta)
	if absf(_run) < delta * 1.5:
		_run = randf_range(0.9, 1.8) if _run < 0.0 else -randf_range(1.0, 2.2)
		if _run > 0.0:
			_plop(0.6)
	var fleeing := _run > 0.0
	if _holding:
		_tension += delta * (0.85 if fleeing else 0.22) * lerpf(1.0, 0.8, Life.ease_of("fish")) * (0.75 if Life.has("fish", 3) else 1.0)
		_near += delta * (0.05 if fleeing else 0.24)
	else:
		_tension -= delta * 0.75
		_near -= delta * (0.09 if fleeing else 0.03)
	_tension = clampf(_tension, 0.0, 1.0)
	_near = clampf(_near, 0.0, 1.0)
	_pull = lerpf(_pull, 0.35 + 0.65 * _tension + (0.12 * sin(Time.get_ticks_msec() * 0.021) if fleeing else 0.0), 1.0 - exp(-7.0 * delta))
	_fill.size.x = 256.0 * _tension
	_fill.color = Color(0.55, 0.66, 0.30).lerp(Color(0.86, 0.22, 0.10), smoothstep(0.45, 0.9, _tension))
	_pulled.size.x = 260.0 * _near
	if _holding != _reel.playing:
		if _holding:
			_reel.play()
		else:
			_reel.stop()
	if fleeing and fmod(_run, 0.22) < delta:
		Input.vibrate_handheld(18)
	# 물 밑에서 이리저리 달아난다
	var t := Time.get_ticks_msec() * 0.001
	var spread := 1.15 if fleeing else 0.45
	var from: Vector3 = _at + Vector3(sin(t * (3.1 if fleeing else 1.1)) * spread, 0, cos(t * 2.3) * 0.25)
	var goal: Vector3 = _water(from.lerp(_from(Vector3(0.6, 0, -1.9)), _near))
	var was := _bob.global_position
	_bob.global_position = was.lerp(goal + Vector3(0, -0.05, 0), 1.0 - exp(-5.0 * delta))
	var way := _bob.global_position - was
	_fish.global_position = _bob.global_position + Vector3(0, -0.10, 0)
	if way.length() > 0.002:
		_fish.global_rotation = Vector3(0, atan2(way.z, -way.x) + sin(t * 17.0) * 0.25, 0)
	if _tension >= 1.0:
		_play("res://forest/sounds/snap.ogg", -3.0)
		_fish.queue_free()
		Life.practise("fish", 0.3)
		_tell("줄이 끊어졌다. 달아날 때는 늦춰야 한다.")
		_reel_in()
	elif _near >= 1.0:
		_land()


## 물에서 건져 눈앞에 들어 본다
func _land() -> void:
	state = "show"
	_say_act("")
	_quit.visible = false
	_bar.visible = false
	_reel.stop()
	_plop(1.0)
	_bob.visible = false
	Input.vibrate_handheld(80)
	var eye: Camera3D = _player().camera()
	var from := _fish.global_position
	var lift := create_tween()
	lift.tween_method(func(t: float) -> void:
		var swing := sin(t * 11.0) * 0.05 * (1.0 - t)
		var to := eye.global_transform * Vector3(-0.10 + swing, 0.10, -0.78)
		var mouth := from.lerp(to, smoothstep(0.0, 0.4, t)) + Vector3(0, sin(minf(t * 2.5, 1.0) * PI) * 0.35, 0)
		_bob.global_position = mouth - Vector3(0, 0.02, 0)
		# 입이 줄에 걸려 머리를 위로 하고 매달린 채 퍼덕인다
		var flap := sin(t * 70.0) * 0.32 * (1.0 - smoothstep(0.35, 0.9, t))
		_fish.global_basis = eye.global_basis * Basis.from_euler(Vector3(0.12, -0.35 + flap, -PI / 2.0 + swing * 2.0 + flap * 0.4)).scaled(Vector3.ONE * _size)
		_fish.global_position = mouth - _fish.global_basis * MOUTH, 0.0, 1.0, 2.6)
	await get_tree().create_timer(1.1).timeout
	var first := Bag.count("trout") == 0 and _caught == 0
	_caught += 1
	Life.practise("fish", 1.6)
	var pair := Life.has("fish", 5) or Life.has("fish", 4) and randf() < 0.35
	if Bag.count("trout") >= Bag.ROOM:
		_tell("가방이 꽉 차서 놓아주었다.")
	else:
		Bag.put("trout")
		if pair and Bag.count("trout") < Bag.ROOM:      # 큰 것은 두 마리 몫이다
			Bag.put("trout")
		_tell(_first_words() if first else "월척이다! 두 마리 몫은 되겠다. (%d)" % Bag.count("trout") if Life.has("fish", 5) else "두 마리가 함께 걸렸다! (%d)" % Bag.count("trout") if pair else "송어를 낚았다! (%d)" % Bag.count("trout"))
	await lift.finished
	_line.visible = false
	if is_instance_valid(_fish):
		_fish.queue_free()
	if state != "show":
		return
	_quit.visible = true
	state = "ready"
	_say_act("던지기")


func _tip() -> Vector3:
	return _rod.global_transform * (TIP - Vector3(0, _pull * 0.10 * TIP.z * TIP.z, 0))


## 낚싯대 끝에서 찌까지 늘어진 줄. 팽팽할수록 곧다
func _draw_line(eye: Camera3D) -> void:
	var line: ImmediateMesh = _line.mesh
	line.clear_surfaces()
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var from := _tip()
	var to := _bob.global_position + Vector3(0, 0.02, 0)
	var slack := 0.0 if state in ["fight", "bite", "show"] else 0.45
	for i in 15:
		var t := i / 14.0
		var at := from.lerp(to, t) - Vector3(0, sin(t * PI) * slack, 0)
		var out := (at - eye.global_position)
		var side := out.cross(to - from).normalized() * maxf(out.length() * 0.0009, 0.0006)
		line.surface_add_vertex(at - side)
		line.surface_add_vertex(at + side)
	line.surface_end()


## 물 튀는 소리와 둥근 물결
func _plop(strength: float) -> void:
	_splash.stream = load("res://kitchen/sounds/plop_%d.ogg" % randi_range(1, 4)) if strength < 0.5 else load("res://forest/sounds/splash_%d.ogg" % randi_range(1, 2))
	_splash.volume_db = linear_to_db(clampf(strength, 0.05, 1.0)) - 5.0
	_splash.pitch_scale = randf_range(0.92, 1.1)
	_splash.play()
	_ring(_bob.global_position, strength)


func _play(path: String, volume: float) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = load(path)
	sound.volume_db = volume
	sound.finished.connect(sound.queue_free)
	add_child(sound)
	sound.play()
