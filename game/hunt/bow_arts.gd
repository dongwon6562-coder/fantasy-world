class_name BowArts
extends Node3D
## 활로 내는 기술. 기세(Arts)를 써서 펼친다. Bow의 자식이고, 활을 들고 있는 동안 단추 둘과 기세 눈금이 보인다.
## 기술마다 "_" + 이름표의 함수가 하나씩 있다. 기술로 쏜 화살은 통에서 한 대만 줄고, 땅에 남지 않는다.

const FAR := 42.0                ## 꿰뚫는 별이 나아가는 거리
const WIDE := 4.6                ## 화살비가 내리는 둘레
const WAVES := 7
const BITE := 1.9                ## 다 당긴 화살 하나의 세기(shaft.gd와 같다)

var active := ""
var done := 0                    ## 펼친 횟수

var _slots: Array[Button] = []
var _pips := Control.new()
var _shown := []
var _flash := 0.0
var _sound := AudioStreamPlayer.new()
@onready var _bow: Bow = get_parent()
@onready var _player: Node3D = _bow.owner


func _ready() -> void:
	add_child(_sound)
	var layer := CanvasLayer.new()
	layer.layer = 9
	for i in 2:
		var made := UiStyle.button("")
		made.add_theme_font_size_override("font_size", 15)
		for state in ["normal", "hover", "pressed"]:
			var look: StyleBoxFlat = UiStyle.panel(0.85 if state == "pressed" else 0.62)
			look.content_margin_left = 4
			look.content_margin_right = 4
			made.add_theme_stylebox_override(state, look)
		made.button_down.connect(press.bind(i))
		made.visible = false
		layer.add_child(made)
		_slots.append(made)
	UiStyle.place_corner(_slots[0], 192, 100, 258, 178)
	UiStyle.place_corner(_slots[1], 276, 200, 170, 82)
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.place_corner(_pips, 192, 100, 272, 262)
	_pips.draw.connect(func() -> void: ArtHand.paint_pips(_pips, _flash))
	_pips.visible = false
	layer.add_child(_pips)
	add_child(layer)


func make_room(on: bool) -> void:
	_shown = Arts.slotted("bow")
	for i in 2:
		_slots[i].visible = on and i < _shown.size()
		if i < _shown.size():
			_slots[i].text = Arts.ALL[_shown[i]][4]
	_pips.visible = _slots[0].visible
	if on:
		_bow.step_aside(_slots[1].visible)


func is_busy() -> bool:
	return active != ""


func press(slot: int) -> void:
	if slot < _shown.size():
		perform(_shown[slot])


func perform(id: String) -> void:
	if active or not _bow.out or _player.wounds.fallen or _player.riding.is_on():
		return
	if Gear.arrows <= 0:
		get_tree().call_group("notice", "tell", "화살이 없다.")
		return
	if not Arts.spend(id):
		_flash = 1.0
		_play("res://guild/sounds/block_1.ogg", -16.0, 1.5)
		return
	active = id
	done += 1
	_bow._pulling = false
	Gear.add_arrows(-1)
	Input.vibrate_handheld(35)
	_play("res://guild/sounds/dash.ogg", -7.0, 1.2)
	await call("_" + id)
	active = ""


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 2.2)
	if _bow.out and _shown.size() != mini(Arts.known("bow").size(), 2):
		_bow.make_room(_bow._choosing)
	if _pips.visible:
		for i in _shown.size():
			_slots[i].modulate.a = 1.0 if Arts.spirit >= Arts.cost(_shown[i]) - 0.001 else 0.45
		_pips.queue_redraw()


func _ok() -> bool:
	return _bow.out and not _player.wounds.fallen and _bow.is_inside_tree()


func _wait(time: float) -> void:
	await get_tree().create_timer(time).timeout


## 눈에 보이게 시위를 당긴다
func _draw_back(time: float) -> void:
	_bow.driven = true
	_bow._ready_in = 0.0
	_play("res://company/sounds/bow_draw.ogg", -4.0, 1.6)
	var gone := 0.0
	while gone < time and _ok():
		await get_tree().process_frame
		gone += get_process_delta_time()
		_bow.pull = smoothstep(0.0, 1.0, gone / time)
	_bow.driven = false


func _snap(louder := 0.0) -> void:
	_bow._twang = 1.0
	_bow._kick = 1.0
	_bow.pull = 0.0
	_bow._ready_in = 0.55
	_bow.shots += 1
	_play("res://company/sounds/bow_shot.ogg", louder, 1.0)
	_player.jolt(Vector3(0.016, 0, 0), Vector3.ZERO)
	Input.vibrate_handheld(70)
	get_tree().call_group("herd", "hear_shot", global_position)


func _strong() -> float:
	return _bow.force() * (1.0 + Skill.gift("art"))


## 기술의 화살 하나를 날린다
func _send(turn: float, strength: float, lift := 0.0) -> void:
	var camera: Camera3D = _bow.get_parent()
	var from: Vector3 = _bow.tip()
	var goal := camera.global_position - camera.global_basis.z * Bow.LEVEL
	var fast: float = Bow.FAST.y * 1.1 * Gear.worth("bow", "fast")
	var time := from.distance_to(goal) / fast
	var speed := ((goal - from) / time + Vector3(0, Shaft.DROP * time * 0.5 + lift, 0)).rotated(camera.global_basis.y.normalized(), turn)
	var one := Shaft.new()
	one.spare = true
	get_tree().current_scene.add_child(one)
	one.fly(from, speed, strength, _player)


# ---------------------------------------------------------------- 기술

## 다섯 대가 부채처럼 퍼진다
func _fork() -> void:
	_player.aim_help(_mark(20.0))
	await _draw_back(0.22)
	if not _ok():
		return
	_snap(2.0)
	for i in 5:
		_send((i - 2) * 0.075, _strong() * 0.95)
	await _wait(0.20)


## 뒤로 뛰며 세 대를 잇달아 쏜다. 뛰는 동안에는 맞지 않는다
func _retreat() -> void:
	var foe := _mark(16.0)
	_player.blade.arts._safe = 0.7
	_player.hop(3.4)
	_player.drive(_player.camera().global_basis.z, 9.5, 0.40)
	_player.slow(0.42, 0.55)
	for i in 3:
		if foe != null and is_instance_valid(foe) and not (foe.has_method("is_out") and foe.is_out()):
			_player.look_to(foe.chest(), 0.06)
		await _draw_back(0.12)
		if not _ok():
			return
		_snap(-1.0)
		_send(0.0, _strong() * 0.9)
		await _wait(0.05)


## 줄지어 선 모두를 꿰뚫는 한 대
func _star() -> void:
	_player.aim_help(_mark(FAR))
	_play("res://guild/sounds/charge.ogg", -2.0, 1.2)
	await _draw_back(0.50)
	if not _ok():
		return
	_snap(4.0)
	_player.punch(1.1)
	_player.quake(0.03)
	var camera: Camera3D = _bow.get_parent()
	var eye := camera.global_position
	var way := -camera.global_basis.z
	var far := _open_way(eye, way, FAR)
	Streak.line(_player.get_parent(), _bow.tip(), eye + way * far, 0.11, 0.42)
	Streak.line(_player.get_parent(), _bow.tip(), eye + way * far, 0.035, 0.75)
	for beast: Node3D in _all():
		var near := Geometry3D.get_closest_point_to_segment(beast.chest(), eye, eye + way * far)
		if near.distance_to(beast.chest()) < beast.girth() * 1.1 + 0.25:
			_strike(beast, 4.2, 1.2)
	await _wait(0.30)


## 겨눈 자리에 화살이 비처럼 쏟아진다
func _hail() -> void:
	await _draw_back(0.35)
	if not _ok():
		return
	var at := _ground_ahead()
	_snap(3.0)
	for i in 6:
		Streak.line(_player.get_parent(), _bow.tip(), _bow.tip() + Vector3(randf_range(-3, 3), 22, randf_range(-3, 3)) + (at - _bow.tip()) * 0.4, 0.03, 0.35)
	_rain(at)
	await _wait(0.35)


func _rain(at: Vector3) -> void:
	await _wait(0.40)
	for wave in WAVES:
		if not is_inside_tree():
			return
		for i in 7:
			var far := sqrt(randf()) * WIDE
			var spot := at + Vector3(far, 0, 0).rotated(Vector3.UP, randf() * TAU)
			Streak.line(_player.get_parent(), spot + Vector3(0.8, 11.0, 0.5), spot, 0.030, 0.20)
		_play("res://company/sounds/arrow_hit_%d.ogg" % randi_range(1, 2), 1.0, randf_range(0.9, 1.1))
		_player.quake(0.006)
		for beast: Node3D in _all():
			if ((beast.chest() - at) * Vector3(1, 0, 1)).length() - beast.girth() * 0.7 < WIDE and absf(beast.chest().y - at.y) < 6.0:
				_strike(beast, 0.95, 0.3 if wave == WAVES - 1 else 0.0)
		await _wait(0.17)


# ---------------------------------------------------------------- 함께 쓰는 것

func _all() -> Array:
	return get_tree().get_nodes_in_group("beasts").filter(func(one: Node3D) -> bool: return one.visible and one.has_method("cut") and not (one.has_method("is_out") and one.is_out()))


func _strike(beast: Node3D, power: float, shove: float) -> void:
	var from: Vector3 = _player.eye_position()
	var soft: bool = beast.cut(from, power * BITE * _strong() * Settings.might() * Chill.crack(beast) * Blade.hunted(beast, from) * Foe.dealt(beast, Skill.level("bow")), true)
	_player.blade._mark(beast.chest() - (beast.chest() - from).normalized() * beast.girth() * 0.5, soft, power, _player.blade._stuff(beast))
	Skill.practise("bow", 0.6, beast)
	if shove > 0.0 and is_instance_valid(beast) and beast.has_method("shoved") and not (beast.has_method("is_out") and beast.is_out()):
		beast.shoved(from, shove)


## 눈앞 가까운 쪽에서 겨눌 상대
func _mark(far: float) -> Node3D:
	return _player.blade.arts._far_mark(far)


func _open_way(from: Vector3, way: Vector3, far: float) -> float:
	return _player.blade.arts._open_way(from, way, far)


## 화살비가 내릴 땅. 겨눌 상대가 있으면 그 발밑이다
func _ground_ahead() -> Vector3:
	var foe := _mark(26.0)
	if foe != null:
		return Vector3(foe.chest().x, foe.global_position.y, foe.chest().z)
	var camera: Camera3D = _bow.get_parent()
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_basis.z * 26.0, 1)
	query.exclude = [_player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		return hit.position
	var over := camera.global_position - camera.global_basis.z * 16.0
	var down := PhysicsRayQueryParameters3D.create(over, over - Vector3(0, 30, 0), 1)
	hit = get_world_3d().direct_space_state.intersect_ray(down)
	return hit.position if hit else over


func _play(path: String, louder: float, pitch: float) -> void:
	_sound.stream = load(path)
	_sound.volume_db = louder
	_sound.pitch_scale = pitch
	_sound.play()
