class_name Kitchen
extends Node3D
## 여관 벽난로의 부엌. 도마에서 재료를 썰어 솥에 넣고, 불에 걸어 저으며 끓이고, 그릇에 담는다.
## 여관 노드 아래에 있으므로 좌표는 모두 건물에서 본 자리다. 모형은 art/kitchen, 맛의 셈은 Recipe.

const PIVOT := Vector3(-5.50, 0.0, -7.36)      ## 걸대의 기둥
const ARM := 0.555                             ## 걸대의 길이
const HOOK := 0.889                            ## 솥이 걸리는 높이
const OVER_FIRE := -1.977                      ## 솥이 불 위에 있을 때 걸대의 각도
const SWUNG_OUT := -0.30                       ## 솥을 앞으로 꺼냈을 때
const TABLE := Vector3(-5.02, 0.0, -8.20)
const BOARD := Vector3(-4.94, 0.80, -8.10)
const BOARD_TOP := 0.0365
## 일마다 서는 자리와 눈높이(y). 도마와 솥은 허리를 숙여 들여다본다
const STANDS := {"board": Vector3(-4.70, 1.34, -7.78), "pot": Vector3(-4.46, 1.42, -7.30), "fire": Vector3(-4.74, 1.26, -6.98)}
const MOUTH := 0.139                           ## 국물의 반지름
const EMPTY_LEVEL := -0.295                    ## 걸고리에서 잰 물의 높이
const FULL_LEVEL := -0.262
const BOIL_TIME := 9.0                         ## 끓기 시작할 때까지
const COOK_TIME := 34.0                        ## 다 익을 때까지. 저으면 빨라진다
const UNSTIRRED := 11.0                        ## 이만큼 젓지 않으면 눌어붙기 시작한다
const SCORCH_TIME := 26.0
const GRIP := Vector3(0.0, -0.034, -0.008)      ## 주먹 쥔 손에서 자루가 지나는 자리
const SWIPE := 34.0                            ## 이만큼 내리그으면 한 번 썬다

var contents: Array = []         ## 솥에 든 재료
var done := 0.0                  ## 익은 정도. 1이면 다 익었다
var scorch := 0.0                ## 눌어붙은 정도
var left := 0                    ## 솥에 남은 그릇. 0이면 아직 담지 않았다

var _heat := 0.6
var _over_fire := true
var _busy := false               # 플레이어가 부엌일을 하는 중
var _moving := false             # 솥이나 손이 움직이는 중
var _view := ""                  # board, pot, fire
var _unstirred := 0.0
var _told := 0

var _crane := Node3D.new()
var _pot := Node3D.new()
var _broth: MeshInstance3D
var _bits := Node3D.new()
var _swirl := 0.0
var _turn := 0.0
var _steam: CPUParticles3D
var _simmer := AudioStreamPlayer3D.new()

var _board := Node3D.new()
var _knife := Node3D.new()
var _claw := Node3D.new()
var _spoon := Node3D.new()
var _hands := {}                 # 손과 도구의 마지막 자리로 가는 움직임
var _whole: Node3D               # 도마 위의 재료
var _kind := ""
var _cuts := 0                   # 지금까지 썬 횟수
var _edges: Array[float] = []    # 칼이 지나갈 자리
var _want := 0                   # 밀린 칼질
var _swipe := 0.0
var _last := Vector2.ZERO
var _stir_angle := 0.0
var _stir_sound := 0.0
var _drop := Speck.mesh(0.007)        # 물방울마다 새로 만들면 셰이더를 다시 짜느라 화면이 멈칫한다

var _screen := CanvasLayer.new()
var _shelf: HBoxContainer
var _actions: VBoxContainer
var _hint: Label


func _ready() -> void:
	add_to_group("kitchen")
	_build_room()
	_build_hands()
	_build_screen()
	var spot := Spot.new(Vector3(-5.05, 0.92, -7.70), 1.75, _label)
	spot.used.connect(start)
	add_child(spot)
	Memory.keep(self, "kitchen")
	_place_crane(OVER_FIRE)
	_refresh_broth()


func remember() -> Dictionary:
	return {contents = contents.duplicate(), done = done, scorch = scorch, left = left}


func recall(kept: Dictionary) -> void:
	contents = kept.get("contents", []).duplicate()
	done = kept.get("done", 0.0)
	scorch = kept.get("scorch", 0.0)
	left = int(kept.get("left", 0))
	for kind: String in contents:
		var whole := Kit.food(kind) if kind != "bread" else Node3D.new()
		for slice in whole.get_children():
			whole.remove_child(slice)
			_float(slice, kind)
		whole.free()


## 플레이어가 부엌일을 하고 있는가
func is_busy() -> bool:
	return _busy


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _tell(text: String) -> void:
	get_tree().call_group("notice", "tell", text)


func _label() -> String:
	if _busy:
		return ""
	if _player().is_holding() and _loaf() == null:
		return ""
	return "솥 살펴보기" if contents else "요리하기"


## 솥에 넣을 수 있는, 들고 있는 빵
func _loaf() -> Bread:
	var held: Bread = _player().held_bread()
	return held if held != null and held.is_food() and held.eaten == 0 else null


# ---------------------------------------------------------------- 짓기

func _build_room() -> void:
	var table := Kit.piece("table")
	table.position = TABLE
	add_child(table)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.64, 1.2, 0.58)
	shape.shape = box
	shape.position = TABLE + Vector3(0, 0.6, 0)
	body.add_child(shape)
	add_child(body)
	# 도마는 서 있는 사람을 마주 보게 비스듬히 놓는다
	var way: Vector3 = (BOARD - STANDS.board) * Vector3(1, 0, 1)
	_board.position = BOARD
	_board.rotation.y = atan2(-way.x, -way.z)
	_board.add_child(Kit.piece("board"))
	add_child(_board)
	_blob(BOARD + Vector3(0, 0.003, 0), Vector2(0.52, 0.34), _board.rotation.y, 0.55)
	_blob(TABLE + Vector3(0, 0.02, 0), Vector2(0.98, 0.90), 0.0, 0.6)
	for item: Array in [["salt", Vector3(-5.24, 0.80, -8.36), 0.0], ["bowl", Vector3(-4.86, 0.80, -8.40), 0.6], ["bowl", Vector3(-4.862, 0.829, -8.398), 2.1]]:
		var thing := Kit.piece(item[0])
		thing.position = item[1]
		thing.rotation.y = item[2]
		add_child(thing)
		if item[1].y < 0.81:
			_blob(item[1] + Vector3(0, 0.002, 0), Vector2.ONE * (0.19 if item[0] == "bowl" else 0.12), 0.0, 0.6)
	_crane.position = PIVOT
	_crane.add_child(Kit.piece("crane"))
	add_child(_crane)
	var brackets := Kit.piece("cranewall")
	brackets.position = PIVOT
	add_child(brackets)
	_pot.add_child(Kit.piece("pot"))
	var inside := Kit.piece("potinside")
	Kit.cook(inside, 0.4, 0.85)
	_pot.add_child(inside)
	_broth = Kit.broth(MOUTH)
	_pot.add_child(_broth)
	_pot.add_child(_bits)
	_steam = Kit.steam(0.09, 0.13, 22)
	_pot.add_child(_steam)
	_simmer.stream = load("res://kitchen/sounds/simmer.ogg")
	_simmer.unit_size = 1.3
	_simmer.max_distance = 12.0
	_simmer.autoplay = true
	_pot.add_child(_simmer)
	add_child(_pot)


## 물건 밑의 부드러운 그늘
func _blob(at: Vector3, size: Vector2, turn: float, dark: float) -> void:
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	node.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = load("res://kitchen/shaders/blob.gdshader")
	material.set_shader_parameter("dark", dark)
	node.material_override = material
	node.position = at
	node.rotation.y = turn
	add_child(node)


func _arm(file: String) -> Node3D:
	var arm: Node3D = load("res://people/models/%s.glb" % file).instantiate()
	PersonLook.dress(arm)
	Gear.keep_dressed(arm, file.trim_prefix("arm_"))
	return arm


func _build_hands() -> void:
	_knife.add_child(Kit.piece("knife"))
	var fist := _arm("arm_grip")
	fist.name = "Fist"
	fist.basis = Basis(Vector3.RIGHT, deg_to_rad(38)) * Basis(Vector3.UP, deg_to_rad(-64))      # 팔이 눈앞을 가리지 않게 오른쪽 뒤로 눕힌다
	fist.position = -(fist.basis * GRIP)
	_knife.add_child(fist)
	_board.add_child(_knife)
	var claw := _arm("arm_claw")
	claw.basis = Basis.from_euler(Vector3(deg_to_rad(-20), deg_to_rad(-66), 0)) * Basis.from_scale(Vector3(1, -1, 1))
	_claw.add_child(claw)
	_board.add_child(_claw)
	_spoon.add_child(Kit.piece("spoon"))
	var hold := _arm("arm_grip")
	hold.basis = Basis(Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1))        # 엄지가 자루 끝을 향한다
	hold.position = -(hold.basis * GRIP)
	_spoon.add_child(hold)
	add_child(_spoon)
	for tool: Node3D in [_knife, _claw, _spoon]:
		tool.visible = false


# ---------------------------------------------------------------- 화면

func _build_screen() -> void:
	_screen.layer = 9
	_screen.visible = false
	_shelf = HBoxContainer.new()
	_shelf.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_shelf.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_shelf.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_shelf.offset_bottom = -16
	_shelf.add_theme_constant_override("separation", 8)
	_screen.add_child(_shelf)
	_actions = VBoxContainer.new()
	_actions.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_actions.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_actions.grow_vertical = Control.GROW_DIRECTION_BOTH
	_actions.offset_right = -UiStyle.MARGIN
	_actions.offset_left = -UiStyle.MARGIN - 150
	_actions.add_theme_constant_override("separation", 8)
	_screen.add_child(_actions)
	_hint = UiStyle.label(UiStyle.REGULAR, 16, UiStyle.INK)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 18
	_hint.offset_bottom = 66
	_hint.offset_left = 190                               # 오른쪽 위 단추와 겹치지 않게
	_hint.offset_right = -190
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen.add_child(_hint)
	add_child(_screen)


func _refresh_screen() -> void:
	for box: Container in [_shelf, _actions]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_hint.text = ""
	if _moving:
		return
	if _whole != null:
		_hint.text = "아래로 그어서 썰기"
		return
	if _over_fire:
		_hint.text = "솥 위에서 빙글빙글 저어 주기"
		_action("솥 꺼내기", _swing.bind(false))
		return
	if left == 0 and contents.size() < Recipe.MOST:
		for item: String in Bag.ITEMS:
			if Bag.count(item) > 0:
				_ingredient("%s %d" % [Bag.name_of(item), Bag.count(item)], _lay.bind(item))
		if _loaf() != null:
			_ingredient("들고 있는 빵", _tear_bread)
	if contents.is_empty():
		_hint.text = "넣을 재료를 고르기" if _shelf.get_child_count() > 0 else "가방에 재료가 없다. 시장에서 사거나 숲에서 구하자"
	else:
		if left == 0:
			_hint.text = "솥에 든 것: " + _list()
		if done > 0.15:
			_action("한 그릇 담기" if left == 0 else "한 그릇 더 담기", _serve)
		if left == 0:
			_action("불에 올리기" if done <= 0.15 else "더 끓이기", _swing.bind(true))
		_action("솥 비우기", _pour_away)
	_action("그만하기", stop)


## "양파 둘, 당근 하나"
func _list() -> String:
	var words := []
	for kind: String in contents:
		var name: String = Recipe.name_of(kind) + " " + ["", "하나", "둘", "셋", "넷", "다섯", "여섯", "일곱"][contents.count(kind)]
		if name not in words:
			words.append(name)
	return ", ".join(words)


func _action(text: String, act: Callable) -> void:
	var button := UiStyle.button(text)
	button.custom_minimum_size = Vector2(150, 44)
	button.pressed.connect(act)
	_actions.add_child(button)


func _ingredient(text: String, act: Callable) -> void:
	var button := UiStyle.button(text)
	button.custom_minimum_size = Vector2(84, 46)
	button.pressed.connect(act)
	_shelf.add_child(button)


# ---------------------------------------------------------------- 들고 나기

func start() -> void:
	if _busy:
		return
	_busy = true
	_screen.visible = true
	_player().hide_hand(true)
	get_tree().call_group("innkeeper", "see_cooking")
	get_tree().call_group("beside_choices", "make_room", true)
	_look("pot", 0.8)
	if _over_fire:
		await _swing(false)
	else:
		_refresh_screen()


func stop() -> void:
	if not _busy or _moving:
		return
	_busy = false
	_screen.visible = false
	_view = ""
	_spoon.visible = false
	_player().leave_work()
	_player().hide_hand(false)
	get_tree().call_group("beside_choices", "make_room", false)


func _look(view: String, time := 0.6) -> void:
	_view = view
	var at: Vector3 = STANDS[view]
	var spot: Vector3 = {
		"board": BOARD + Vector3(0.0, 0.0, 0.0), "pot": _pot_place(SWUNG_OUT) + Vector3(-0.02, -0.34, 0.0),
		"fire": _pot_place(OVER_FIRE) + Vector3(0.10, -0.12, 0.0)}[view]
	_player().work_at(to_global(at * Vector3(1, 0, 1)), to_global(spot), at.y, time)


# ---------------------------------------------------------------- 솥

func _pot_place(angle: float) -> Vector3:
	return PIVOT + Vector3(cos(angle) * ARM, HOOK, -sin(angle) * ARM)


func _place_crane(angle: float) -> void:
	_crane.rotation.y = angle
	_pot.position = _pot_place(angle)
	_pot.rotation.y = angle * 0.6


## 솥을 불 위로 밀어 넣거나 앞으로 꺼낸다
func _swing(over: bool) -> void:
	if _moving or _over_fire == over:
		return
	_moving = true
	_refresh_screen()
	_spoon.visible = false
	_play("creak", _pot.position, -8.0)
	if over and _busy:
		_look("fire", 1.2)
	var tween := create_tween()
	tween.tween_method(_place_crane, _crane.rotation.y, OVER_FIRE if over else SWUNG_OUT, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not over and _busy:
		get_tree().create_timer(0.3).timeout.connect(func() -> void:
			if _busy:
				_look("pot", 1.0))
	await tween.finished
	_over_fire = over
	_unstirred = 0.0
	# 관성으로 조금 흔들린다
	var rock := create_tween()
	for tilt: float in [0.07, -0.045, 0.02, 0.0]:
		rock.tween_property(_pot, "rotation:z", tilt, 0.26).set_trans(Tween.TRANS_SINE)
	_moving = false
	if over and _busy:
		_spoon.visible = true
	if _busy:
		_refresh_screen()


func _process(delta: float) -> void:
	_heat = move_toward(_heat, 1.0 if _over_fire else 0.22, delta / (BOIL_TIME if _over_fire else 14.0))
	if _over_fire and not contents.is_empty():
		_boil(delta)
	if not is_visible_in_tree():
		return
	_swirl = lerpf(_swirl, 0.0, 1.0 - exp(-0.9 * delta))
	_turn += _swirl * delta
	var boil := smoothstep(0.5, 1.0, _heat) if _over_fire else smoothstep(0.7, 1.0, _heat) * 0.5
	var material: ShaderMaterial = _broth.material_override
	material.set_shader_parameter("boil", boil)
	material.set_shader_parameter("turn", _turn)
	material.set_shader_parameter("swirl", _swirl)
	_steam.emitting = _heat > 0.2
	_steam.color = Color(0.90, 0.88, 0.84, 0.05 + 0.15 * _heat).lerp(Color(0.22, 0.19, 0.16, 0.34), clampf(scorch * 1.2, 0.0, 1.0))
	_simmer.volume_db = linear_to_db(maxf(boil, 0.001)) - 4.0
	_move_bits(boil, delta)
	if _busy:
		_work(delta)


func _boil(delta: float) -> void:
	if _heat < 0.8:
		return
	if _told == 0:
		_told = 1
		_notice("보글보글 끓기 시작했다.")
	var before := done
	done = minf(done + delta / COOK_TIME * (1.0 + clampf(absf(_swirl) * 0.25, 0.0, 0.6)), 3.0)
	_unstirred += delta
	if _unstirred > UNSTIRRED and _bits.get_child_count() > 0:
		scorch = minf(scorch + delta / SCORCH_TIME * lerpf(1.0, 0.8, Life.ease_of("cook")) * (0.5 if Life.has("cook", 1) else 1.0), 1.0)
		if _told < 3 and scorch > 0.12:
			_told = 3
			_notice("바닥이 눌어붙는 냄새가 난다. 저어야겠다.")
	if before < Recipe.DONE and done >= Recipe.DONE:
		_notice("재료가 다 익었다. 맛있는 냄새가 난다." if scorch < Recipe.BURNT else "다 익었지만 탄 냄새가 섞였다.")
	elif before < Recipe.MUSHY and done >= Recipe.MUSHY:
		_notice("너무 오래 끓였다. 재료가 다 풀어진다.")
	_refresh_broth()


func _notice(text: String) -> void:
	if Place.of(_player().global_position) in Room.INSIDE:
		_tell(text)


func _refresh_broth() -> void:
	var material: ShaderMaterial = _broth.material_override
	var tone := Recipe.color(contents, done, scorch)
	material.set_shader_parameter("color", tone)
	material.set_shader_parameter("thick", Recipe.thickness(contents, done))
	material.set_shader_parameter("herbs", clampf(contents.count("thyme") * 0.6, 0.0, 1.0))
	material.set_shader_parameter("fat", 0.10 if contents.is_empty() else 0.34)
	material.set_shader_parameter("scorch", scorch)
	var level := lerpf(EMPTY_LEVEL, FULL_LEVEL, clampf(contents.size() / float(Recipe.MOST), 0.0, 1.0))
	if left > 0:
		level -= 0.032 * (Recipe.servings(contents, Life.level("cook") / Growth.STRIDE) - left)
	_broth.position.y = level
	_bits.position.y = level
	_steam.position.y = level + 0.03


## 조각을 국물에 띄운다
func _float(slice: Node3D, kind: String) -> void:
	_bits.add_child(slice)
	var i := _bits.get_child_count()
	slice.scale = Vector3.ONE * Kit.bite_scale(kind)
	slice.set_meta("home", Vector2(randf() * TAU, sqrt(randf()) * 0.095 + 0.012))
	slice.set_meta("phase", randf() * TAU)
	slice.set_meta("lean", Vector3(randf() * TAU, randf() * TAU, randf_range(1.15, 1.95)))
	slice.visible = i <= 24        # 나머지는 가라앉아 보이지 않는다
	Kit.cook(slice, 0.75, 0.15)
	_place_bit(slice, 0.0, 0.0)


func _place_bit(slice: Node3D, boil: float, time: float) -> void:
	var home: Vector2 = slice.get_meta("home")
	var phase: float = slice.get_meta("phase")
	var lean: Vector3 = slice.get_meta("lean")
	var turn := home.x + _turn * (1.2 - home.y * 4.0)
	var bob := sin(time * 5.0 + phase) * 0.0035 * boil
	slice.position = Vector3(cos(turn) * home.y, -0.006 - 0.005 * absf(sin(phase * 3.0)) + bob, sin(turn) * home.y)
	slice.rotation = Vector3(lean.x + sin(time * 3.1 + phase) * 0.12 * boil, lean.y - turn, lean.z + cos(time * 2.7 + phase) * 0.14 * boil)


func _move_bits(boil: float, _delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	for slice: Node3D in _bits.get_children():
		if slice.visible:
			_place_bit(slice, boil, time)


# ---------------------------------------------------------------- 썰기

## 재료를 도마에 올리고 칼을 든다
func _lay(kind: String) -> void:
	if _moving or not Bag.take(kind):
		return
	_moving = true
	_kind = kind
	_look("board", 0.55)
	_whole = Kit.food(kind)
	_whole.position = Vector3(-0.015, BOARD_TOP + 0.20, 0.0)
	_board.add_child(_whole)
	_refresh_screen()
	_edges.clear()
	for i in range(_whole.get_child_count() - 1, 0, -1):     # 오른쪽 끝부터 썬다
		var slice: Node3D = _whole.get_child(i)
		_edges.append(_whole.position.x + slice.position.x - slice.get_meta("size").x * 0.5)
	_cuts = 0
	_want = 0
	_swipe = 0.0
	var fall := create_tween()
	fall.tween_property(_whole, "position:y", BOARD_TOP, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fall.finished
	_play("lay", BOARD, -4.0)
	_knife.position = _knife_at(0) + Vector3(0.16, 0.10, 0.22)
	_knife.basis = _knife_turn(0.0)
	_claw.position = _claw_at() + Vector3(-0.14, 0.08, 0.20)
	_knife.visible = true
	_claw.visible = true
	_move(_knife, _knife_at(0), 0.32)
	_move(_claw, _claw_at(), 0.32)
	await get_tree().create_timer(0.34).timeout
	_moving = false
	_refresh_screen()


func _tall() -> float:
	return _whole.get_child(_whole.get_child_count() >> 1).get_meta("size").y


## 다음에 썰 자리 바로 위에 든 칼
func _knife_at(cut: int) -> Vector3:
	var x: float = _edges[mini(cut, _edges.size() - 1)]
	return Vector3(x, BOARD_TOP + _tall() + 0.052, 0.165)


## 칼날은 앞을 보고 칼끝이 lean만큼 숙인다
func _knife_turn(lean: float) -> Basis:
	return Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)).rotated(Vector3.RIGHT, lean)


## 재료의 왼쪽을 누르는 손. 썰수록 왼쪽으로 물러난다
func _claw_at() -> Vector3:
	var x: float = _edges[mini(_cuts, _edges.size() - 1)]
	var start_: float = _whole.position.x + _whole.get_child(0).position.x
	return Vector3(maxf(x - 0.058, start_ - 0.012), BOARD_TOP + _tall() * 0.80 + 0.012, 0.055)


func _move(node: Node3D, to: Vector3, time: float) -> void:
	if _hands.has(node) and _hands[node].is_valid():
		_hands[node].kill()
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node, "position", to, time)
	_hands[node] = tween


func _unhandled_input(event: InputEvent) -> void:
	if not _busy or _moving and _whole == null:
		return
	if event is InputEventScreenTouch:
		_last = event.position
		_swipe = 0.0
	elif event is InputEventScreenDrag:
		if _view == "board":
			_drag_knife(event.relative.y)
		elif _view == "fire":
			_drag_spoon(event.position)
		_last = event.position


func _drag_knife(down: float) -> void:
	_swipe = maxf(_swipe, 0.0) + down if down > 0.0 else minf(_swipe, 0.0) + down
	if _swipe > SWIPE:
		_swipe = -INF                    # 손가락을 다시 올려야 또 썬다
		_want += 1
		_chop()
	elif _swipe < -12.0 or is_inf(_swipe) and down < 0.0:
		_swipe = 0.0


## 한 번 내려 썬다
func _chop() -> void:
	if _moving or _whole == null:
		return
	_moving = true
	while _want > 0 and _cuts < _edges.size():
		_want -= 1
		var above := _knife_at(_cuts)
		var low := Vector3(above.x, BOARD_TOP + 0.036, above.z - 0.02)
		if _hands.has(_knife) and _hands[_knife].is_valid():
			_hands[_knife].kill()
		var down := create_tween().set_parallel()
		down.tween_property(_knife, "position", low, 0.085).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		down.tween_method(func(lean: float) -> void: _knife.basis = _knife_turn(lean), -0.16, 0.0, 0.085)
		await down.finished
		var soft := _kind in ["thyme", "apple", "bolete", "chanterelle", "flyagaric", "berry", "trout", "egg", "venison"]
		_play(("soft_%d" if soft else "chop_%d") % randi_range(1, 4), BOARD, -3.0)
		Input.vibrate_handheld(18)
		_part_slice(_whole.get_child(_whole.get_child_count() - 1 - _cuts), _cuts)
		_cuts += 1
		if _cuts < _edges.size():
			_move(_claw, _claw_at(), 0.13)
			_move(_knife, _knife_at(_cuts), 0.13)
			await get_tree().create_timer(0.13).timeout
	if _cuts >= _edges.size():     # 다 썰었으면 솥에 들어갈 때까지 손을 받지 않는다
		await get_tree().create_timer(0.12).timeout
		_into_pot()
	else:
		_moving = false


## 썰린 조각이 칼에서 떨어져 옆으로 눕는다
func _part_slice(slice: Node3D, order: int) -> void:
	var size: Vector3 = slice.get_meta("size")
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var flat := order > 0 and _kind != "thyme" and _kind != "root" and _kind != "berry" and size.x < size.y
	var spread := 0.022 + 0.004 * order
	var rest := Vector3(slice.position.x + spread, size.x * 0.5 + 0.004 * order if flat else slice.position.y, slice.position.z + randf_range(-0.018, 0.018))
	if flat:
		rest.x += size.y * 0.30
	rest.x = minf(rest.x, 0.165 - 0.006 * (order % 3))
	tween.tween_property(slice, "position", rest, 0.17)
	tween.tween_property(slice, "rotation", Vector3(randf_range(-0.1, 0.1), randf_range(-0.25, 0.25), -PI * 0.46 if flat else randf_range(-0.12, 0.0)), 0.17)


## 썬 것을 칼등으로 쓸어 솥에 넣는다
func _into_pot() -> void:
	_moving = true
	_refresh_screen()
	var kind := _kind
	_move(_knife, _knife.position + Vector3(0.10, 0.14, 0.25), 0.30)
	_move(_claw, _claw.position + Vector3(-0.10, 0.10, 0.25), 0.30)
	await get_tree().create_timer(0.16).timeout
	_look("pot", 0.5)
	var slices := _whole.get_children()
	for i in slices.size():
		var slice: Node3D = slices[i]
		var to := _pot.position + Vector3(randf_range(-0.06, 0.06), _broth.position.y, randf_range(-0.06, 0.06))
		slice.reparent(self)
		var from := slice.position
		var top := maxf(from.y, to.y + 0.24) + 0.16
		var spin := Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4))
		var turned := slice.rotation
		var small := Vector3.ONE * Kit.bite_scale(kind)
		var fly := create_tween()
		fly.tween_interval(i * 0.055)
		fly.tween_method(func(t: float) -> void:
			var flat := from.lerp(to, t)
			var arch := (1.0 - t) * (1.0 - t) * from.y + 2.0 * t * (1.0 - t) * top * 1.12 + t * t * to.y
			slice.position = Vector3(flat.x, arch, flat.z)
			slice.rotation = turned + spin * t
			slice.scale = Vector3.ONE.lerp(small, t), 0.0, 1.0, 0.52)
		fly.tween_callback(func() -> void:
			_splash(to)
			remove_child(slice)
			_float(slice, kind))
	await get_tree().create_timer(0.62 + slices.size() * 0.055).timeout
	_knife.visible = false
	_claw.visible = false
	_whole.queue_free()
	_whole = null
	_add(kind)


## 빵을 뜯어 넣으면 국물이 걸쭉해진다
func _tear_bread() -> void:
	if _moving or _loaf() == null:
		return
	_player().release_bread().queue_free()
	_player().hide_hand(true)
	for i in 3:
		_splash(_pot.position + Vector3(randf_range(-0.05, 0.05), _broth.position.y, randf_range(-0.05, 0.05)))
	_add("bread")


func _add(kind: String) -> void:
	contents.append(kind)
	done *= float(contents.size() - 1) / contents.size()       # 날것이 들어가면 다시 익혀야 한다
	_told = 0
	_moving = false
	_refresh_broth()
	_refresh_screen()


func _splash(at: Vector3) -> void:
	_play("plop_%d" % randi_range(1, 4), at, -5.0)
	_swirl += randf_range(-0.25, 0.25)
	var drops := CPUParticles3D.new()
	drops.one_shot = true
	drops.amount = 7
	drops.lifetime = 0.42
	drops.explosiveness = 1.0
	drops.position = at + Vector3(0, 0.01, 0)
	drops.direction = Vector3.UP
	drops.spread = 32.0
	drops.initial_velocity_min = 0.5
	drops.initial_velocity_max = 1.1
	drops.gravity = Vector3(0, -6.0, 0)
	drops.color = Recipe.color(contents, done, scorch).lightened(0.25)
	drops.color_ramp = Speck.fade([[0.0, 0.9], [1.0, 0.4]])
	drops.mesh = _drop
	drops.finished.connect(drops.queue_free)
	add_child(drops)
	drops.emitting = true


# ---------------------------------------------------------------- 젓기

## 손가락이 솥 둘레를 도는 만큼 주걱이 돈다
func _drag_spoon(at: Vector2) -> void:
	var camera: Camera3D = _player().camera()
	var middle := camera.unproject_position(_pot.to_global(Vector3(0, _broth.position.y, 0)))
	var a := (_last - middle) * Vector2(1.0, 1.7)            # 솥은 비스듬히 보여 납작하다
	var b := (at - middle) * Vector2(1.0, 1.7)
	if a.length() < 12.0 or b.length() < 12.0:
		return
	var turned := clampf(a.angle_to(b), -0.6, 0.6)
	_stir_angle += turned
	_swirl = clampf(_swirl + turned * 0.55, -5.0, 5.0)
	_unstirred = maxf(_unstirred - absf(turned) * 5.0, 0.0)
	scorch = maxf(scorch - absf(turned) * 0.002, 0.0) if scorch < Recipe.BURNT else scorch
	_stir_sound += absf(turned)
	if _stir_sound > 2.6:
		_stir_sound = 0.0
		_play("stir_%d" % randi_range(1, 3), _pot.position, -9.0)


func _work(_delta: float) -> void:
	if not _spoon.visible:
		return
	# 주걱 끝은 국물 속을 돌고, 자루는 서 있는 사람 쪽으로 기운다
	var tip := _pot.position + Vector3(cos(_stir_angle) * 0.048 - 0.012, _broth.position.y - 0.050, sin(_stir_angle) * 0.055)
	var up := Vector3(0.34 + 0.10 * cos(_stir_angle), 0.80, -0.44 + 0.12 * sin(_stir_angle)).normalized()
	var x := -up
	var elbow := Vector3(0.80, -0.10, -0.60)                 # 팔은 화면의 오른쪽 아래에서 온다
	var z := (elbow - up * elbow.dot(up)).normalized()
	_spoon.basis = Basis(x, z.cross(x), z)
	_spoon.position = tip + up * 0.27


# ---------------------------------------------------------------- 담기

func _serve() -> void:
	if _moving:
		return
	if _player().is_holding():
		_tell("빵부터 넣거나 먹어야 손이 빈다.")
		return
	_moving = true
	_refresh_screen()
	var craft: int = Life.level("cook") / Growth.STRIDE
	if left == 0:
		left = Recipe.servings(contents, craft)
		Life.practise("cook", 0.4 + 2.0 * Recipe.judge(contents, done, scorch).good)
	_play("ladle", _pot.position, -4.0)
	_swirl += 1.6
	await get_tree().create_timer(1.1).timeout
	left -= 1
	var soup := Soup.new(contents, done, scorch, craft)
	var more := left
	if left == 0:
		_empty()
	_refresh_broth()
	_moving = false
	stop()
	_player().hold_bread(soup)
	get_tree().call_group("notebook", "learn", "cook")
	_tell("%s 한 그릇을 담았다.%s" % [soup.dish.title, " 솥에 %s 그릇이 더 있다." % Purse.words(more) if more > 0 else ""])


func _pour_away() -> void:
	if _moving:
		return
	_play("ladle", _pot.position, -4.0)
	_empty()
	_refresh_broth()
	_refresh_screen()


## 솥을 비우고 새 물을 붓는다
func _empty() -> void:
	contents = []
	done = 0.0
	scorch = 0.0
	left = 0
	_told = 0
	for slice in _bits.get_children():
		_bits.remove_child(slice)
		slice.queue_free()


func _play(sound: String, at: Vector3, volume := 0.0) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = load("res://kitchen/sounds/%s.ogg" % sound)
	player.pitch_scale = randf_range(0.93, 1.07)
	player.volume_db = volume
	player.unit_size = 2.5
	player.position = at
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()
