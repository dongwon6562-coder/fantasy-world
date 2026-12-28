extends Node3D
## 플레이어의 오른손. 먹을 것을 들고 있다가 한 입씩 먹고, 두 손으로 짐을 나른다. 카메라에 붙어 있다.

const HELD := Vector3(0.135, -0.165, -0.44)     ## 들고 있을 때 빵 바닥의 자리
const MOUTH := Vector3(0.035, -0.135, -0.235)  ## 베어 물 때의 자리
const AWAY := Vector3(0.26, -0.62, -0.30)      ## 화면 밖
const HELD_TURN := Vector3(24, 20, 4)
const MOUTH_TURN := Vector3(34, 6, -2)

var _bread: Food
var _load: Load                  # 나르는 짐
var _eaten_call := Callable()
var _button: Button
var _time := 0.0
var _place := AWAY
var _turn := HELD_TURN
var _busy := false
var _arm: Node3D


func _ready() -> void:
	visible = false
	var arm: Node3D = load("res://people/models/arm.glb").instantiate()
	PersonLook.dress(arm)
	Gear.keep_dressed(arm, "cup")
	for mesh: MeshInstance3D in arm.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 4   # light_spell.gd의 ARM_LAYER
	add_child(arm)
	_arm = arm
	var layer := CanvasLayer.new()
	layer.layer = 9
	_button = UiStyle.button("한 입 먹기")
	make_room(false)
	add_to_group("beside_choices")
	_button.visible = false
	_button.pressed.connect(_eat)
	layer.add_child(_button)
	add_child(layer)


## 대화 선택지가 떠 있는 동안 단추를 그 왼쪽으로 비킨다
func make_room(choosing: bool) -> void:
	UiStyle.place_action(_button, 0 if choosing else -1)
	if choosing:
		_button.offset_left -= 230
		_button.offset_right -= 230


## 두 손으로 일하는 동안 들고 있던 것을 감춘다
func tuck(on: bool) -> void:
	visible = not on and _bread != null and _bread.get_parent() == self
	_button.visible = visible and _bread.is_food() or _load != null and not on


func is_holding() -> bool:
	return _bread != null or _load != null


func held() -> Food:
	return _bread


func load_held() -> Load:
	return _load


## 짐을 두 손으로 든다. 짐의 손과 흔들림은 Load가 맡는다
func carry(load_: Load) -> void:
	_load = load_
	_button.text = "내려놓기"
	_button.visible = true


func put_load_down() -> Load:
	var was := _load
	_load = null
	_button.visible = false
	return was


func hold(bread: Food, on_eaten: Callable) -> void:
	_eaten_call = on_eaten
	_button.text = bread.verb()
	_bread = bread
	_bread.transform = Transform3D.IDENTITY
	add_child(_bread)
	_arm.visible = not _bread.brings_hand()
	visible = true
	_busy = true
	_place = AWAY
	_turn = HELD_TURN
	await _move(HELD, HELD_TURN, 0.8)
	_busy = false
	_button.visible = visible and _bread != null and _bread.is_food()


## 곧 건네받을 것. 아직 남의 손에 있지만 이미 플레이어의 것이다
func expect(food: Food, on_eaten: Callable) -> void:
	_bread = food
	_eaten_call = on_eaten
	_busy = true


## 빈손을 세상의 그 자리로 뻗는다. 팔이 닿는 데까지만 간다
func reach_for(at: Vector3, time: float) -> void:
	owner.blade.lend(true)
	visible = true
	_arm.visible = _bread == null or not _bread.brings_hand()
	_place = AWAY
	_turn = HELD_TURN
	var there: Vector3 = get_parent().to_local(at)
	await _move(Vector3(clampf(there.x, -0.10, 0.18), clampf(there.y, -0.34, -0.06), clampf(there.z, -0.62, -0.40)), HELD_TURN, time)


## 남의 손에 있던 것을 받아 들고 앞으로 가져온다
func take(food: Food) -> void:
	var was := food.global_transform
	food.get_parent().remove_child(food)
	food.top_level = false
	add_child(food)
	food.global_transform = was
	food.show_hand(true)
	_button.text = food.verb()
	_arm.visible = not food.brings_hand()
	visible = true
	owner.blade.lend(false)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(food, "position", Vector3.ZERO, 0.28)
	tween.tween_property(food, "quaternion", Quaternion.IDENTITY, 0.45)
	await _move(HELD, HELD_TURN, 0.75)
	if _bread != food:
		return
	food.transform = Transform3D.IDENTITY
	_busy = false
	_button.visible = visible and food.is_food()


## 들고 있던 것을 내어 준다. 손은 화면 밖으로 내려간다
func release() -> Food:
	var bread := _bread
	_bread = null
	if bread.get_parent() != null:
		bread.get_parent().remove_child(bread)
	bread.top_level = false
	_button.visible = false
	lower()
	return bread


## 빈손을 들어 올린다. 마법을 틔울 때 쓴다
func reach(time: float) -> void:
	owner.blade.lend(true)
	visible = true
	_arm.visible = true
	_place = AWAY
	_turn = HELD_TURN
	await _move(HELD + Vector3(0, -0.02, 0), HELD_TURN + Vector3(6, 0, 0), time)


## 손끝을 세워 손바닥으로 그곳을 쓸어 준다. at은 지금의 자리를 돌려주는 함수, thick은 거기서 살갗까지의 두께, lean은 손을 앞으로 눕힌 각도
func stroke(at: Callable, time: float, thick: float, lean: float) -> void:
	await reach(0.4)
	var gone := 0.0
	var from := _place
	var turned := _turn
	while gone < time and at.is_valid():
		gone += get_process_delta_time()
		var rub := sin(gone * 3.4)
		var turn := Vector3(90.0 + lean + rub * 5.0, 198.0, 6.0)
		var basis_ := Basis.from_euler(turn * (PI / 180.0))
		var there: Vector3 = get_parent().to_local(at.call()) - basis_.y * (thick + 0.008 * absf(cos(gone * 3.4))) - basis_.z * rub * 0.035
		var near := smoothstep(0.0, 0.5, gone)
		_place = from.lerp(Vector3(clampf(there.x, -0.15, 0.2), clampf(there.y, -0.4, 0.08), clampf(there.z, -0.8, -0.3)), near)
		_turn = turned.lerp(turn, near)
		await get_tree().process_frame
	lower()


## 들고 있는 먹이를 그 입 밑으로 내민다
func offer(at: Callable, time: float) -> void:
	var gone := 0.0
	while gone < time and _bread != null and at.is_valid():
		gone += get_process_delta_time()
		var there: Vector3 = get_parent().to_local(at.call())
		_place = HELD.lerp(Vector3(clampf(there.x, -0.1, 0.15), clampf(there.y, -0.36, -0.08), clampf(there.z, -0.66, -0.4)), smoothstep(0.0, 0.6, gone))
		await get_tree().process_frame


func lower() -> void:
	owner.blade.lend(false)
	await _move(AWAY, HELD_TURN, 0.5)
	if _bread == null:
		visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	# 숨과 걸음을 따라 조금 늦게 흔들린다
	var sway := Vector3(sin(_time * 1.1) * 0.0022, sin(_time * 1.7) * 0.0028, 0)
	position = _place + sway
	rotation_degrees = _turn + Vector3(sin(_time * 1.3) * 0.6, sin(_time * 0.9) * 0.7, 0)


func _eat() -> void:
	if _load != null:
		get_tree().call_group("carriers", "put_down")
		return
	if _busy or _bread == null:
		return
	_busy = true
	_button.visible = false
	await _move(MOUTH, MOUTH_TURN, 0.42)
	_play(_bread.sounds()[0])
	if _bread.eaten == 0 and _bread.taste():
		get_tree().call_group("notice", "tell", _bread.taste())
	_bread.eaten += 1
	var player := get_tree().get_first_node_in_group("player")
	player.wounds.heal(_bread.healing())
	player.hunger.eat(_bread.filling())
	if _bread.has_crumbs():
		_crumbs()
	var swallow: String = _bread.sounds()[1]
	await get_tree().create_timer(0.12).timeout
	if _bread.eaten >= _bread.bites():
		_bread.leave_in(player)
		_bread.queue_free()
		_bread = null
	await _move(AWAY if _bread == null else HELD, HELD_TURN, 0.6)
	if swallow:
		_play(swallow)
	if _bread == null:
		visible = false
		_busy = false
		if _eaten_call.is_valid():
			_eaten_call.call()
		return
	await get_tree().create_timer(0.9).timeout
	_busy = false
	_button.visible = true


## 잔을 앞으로 내밀어 부딪고 한 모금 마신다
func toast() -> void:
	if _busy or _bread == null:
		return
	_busy = true
	_button.visible = false
	await _move(HELD + Vector3(-0.09, 0.07, 0.02), HELD_TURN, 0.9)
	await get_tree().create_timer(0.75).timeout
	await _move(HELD + Vector3(-0.13, 0.08, -0.10), HELD_TURN + Vector3(-8, 0, 0), 0.22)
	await _move(HELD + Vector3(-0.09, 0.07, 0.02), HELD_TURN, 0.3)
	_busy = false
	if _bread != null:
		_eat()


func _move(place: Vector3, turn: Vector3, time: float) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "_place", place, time)
	tween.tween_property(self, "_turn", turn, time)
	await tween.finished


func _play(sound: String) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load(sound)
	player.pitch_scale = randf_range(0.94, 1.06)
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


## 베어 물 때 떨어지는 부스러기
func _crumbs() -> void:
	var crumbs := CPUParticles3D.new()
	crumbs.one_shot = true
	crumbs.amount = 14
	crumbs.lifetime = 0.8
	crumbs.explosiveness = 0.9
	crumbs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	crumbs.emission_sphere_radius = 0.02
	crumbs.position = Vector3(0, 0.04, 0.05)
	crumbs.initial_velocity_max = 0.35
	crumbs.spread = 90.0
	crumbs.scale_amount_min = 0.5
	crumbs.scale_amount_max = 1.4
	crumbs.local_coords = false
	var bit := BoxMesh.new()
	bit.size = Vector3(0.003, 0.002, 0.003)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.62, 0.36, 0.16)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bit.material = material
	crumbs.mesh = bit
	crumbs.finished.connect(crumbs.queue_free)
	add_child(crumbs)
	crumbs.emitting = true
