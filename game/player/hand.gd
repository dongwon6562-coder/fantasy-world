extends Node3D
## 플레이어의 오른손. 받은 빵을 들고 있다가 한 입씩 먹는다. 카메라에 붙어 있다.

const HELD := Vector3(0.135, -0.165, -0.44)     ## 들고 있을 때 빵 바닥의 자리
const MOUTH := Vector3(0.035, -0.135, -0.235)  ## 베어 물 때의 자리
const AWAY := Vector3(0.26, -0.62, -0.30)      ## 화면 밖
const HELD_TURN := Vector3(24, 20, 4)
const MOUTH_TURN := Vector3(34, 6, -2)

var _bread: Bread
var _eaten_call := Callable()
var _button: Button
var _time := 0.0
var _place := AWAY
var _turn := HELD_TURN
var _busy := false


func _ready() -> void:
	visible = false
	var arm: Node3D = load("res://people/models/arm.glb").instantiate()
	PersonLook.dress(arm)
	for mesh: MeshInstance3D in arm.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 4   # light_spell.gd의 ARM_LAYER
	add_child(arm)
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


func is_holding() -> bool:
	return _bread != null


func held() -> Bread:
	return _bread


func hold(bread: Bread, on_eaten: Callable) -> void:
	_eaten_call = on_eaten
	_bread = bread
	_bread.transform = Transform3D.IDENTITY
	add_child(_bread)
	visible = true
	_busy = true
	_place = AWAY
	_turn = HELD_TURN
	await _move(HELD, HELD_TURN, 0.8)
	_busy = false
	_button.visible = _bread != null and _bread.is_food()


## 들고 있던 것을 내어 준다. 손은 화면 밖으로 내려간다
func release() -> Bread:
	var bread := _bread
	_bread = null
	remove_child(bread)
	_button.visible = false
	lower()
	return bread


## 빈손을 들어 올린다. 마법을 틔울 때 쓴다
func reach(time: float) -> void:
	visible = true
	_place = AWAY
	_turn = HELD_TURN
	await _move(HELD + Vector3(0, -0.02, 0), HELD_TURN + Vector3(6, 0, 0), time)


func lower() -> void:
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
	if _busy or _bread == null:
		return
	_busy = true
	_button.visible = false
	await _move(MOUTH, MOUTH_TURN, 0.42)
	_play("bite")
	if _bread.eaten == 0 and _bread.taste():
		get_tree().call_group("notice", "tell", _bread.taste())
	_bread.eaten += 1
	get_tree().get_first_node_in_group("player").wounds.heal(Wounds.MEAL)
	_crumbs()
	await get_tree().create_timer(0.12).timeout
	if _bread.eaten >= Bread.BITES:
		_bread.queue_free()
		_bread = null
	await _move(AWAY if _bread == null else HELD, HELD_TURN, 0.6)
	_play("chew")
	if _bread == null:
		visible = false
		_busy = false
		if _eaten_call.is_valid():
			_eaten_call.call()
		return
	await get_tree().create_timer(0.9).timeout
	_busy = false
	_button.visible = true


func _move(place: Vector3, turn: Vector3, time: float) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "_place", place, time)
	tween.tween_property(self, "_turn", turn, time)
	await tween.finished


func _play(kind: String) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://player/%s.ogg" % kind)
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
