class_name ThrowGame
extends Node3D
## 사과 던지기. 선반에 세운 나무 병을 사과 다섯 알로 쓰러뜨린다. 바라보는 곳으로 던지고, 병은 정말로 부딪혀 넘어진다.

const PRICE := 1
const APPLES := 5
const SPEED := 9.5
const PRIZES := [[10, 6, "한 알도 남김없이! 오토가 껄껄 웃으며 상금을 건넨다."], [7, 3, "솜씨가 좋다며 오토가 동전을 돌려준다."], [4, 1, "본전은 했다. 오토가 어깨를 두드린다."]]   ## [쓰러뜨린 병, 상금, 하는 말]
const LAYER := 1 << 10           ## 병과 사과끼리만 부딪히는 층

var _bottles: Array[RigidBody3D] = []
var _homes: Array[Transform3D] = []
var _apples: Array[RigidBody3D] = []
var _left := 0
var _playing := false
var _hold := 0.0                 # 던지고 나서 쉬는 시간
var _judge := -1.0
var _stand := Vector3.ZERO
var _spot: Spot
var _button: Button
var _tally: Label
var _in_hand: Node3D
var _player: Node3D


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player")
	var plan: Dictionary = Fairground.plan().booth
	_stand = Guest.spot(plan.stand)
	_add_shelves(plan)
	for row in 2:
		var shelf: Array = plan.shelves[row]
		for i in 5:
			var z: float = shelf[2] + (i - 2) * plan.wide / 5.0
			_add_bottle(Vector3(shelf[0], shelf[1], z), (i + row) % 3)
	_spot = Spot.new(Vector3(shelf_middle(plan)), 5.2, _label)
	_spot.used.connect(_start)
	add_child(_spot)
	var layer := CanvasLayer.new()
	layer.layer = 9
	_button = UiStyle.button("던지기")
	UiStyle.place_action(_button, 1)
	_button.visible = false
	_button.button_down.connect(_throw)
	layer.add_child(_button)
	_tally = UiStyle.label(UiStyle.BOLD, 18, UiStyle.INK)
	_tally.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_tally.offset_top = 40
	_tally.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tally.visible = false
	layer.add_child(_tally)
	add_child(layer)
	_in_hand = _fruit()
	_in_hand.visible = false
	add_child(_in_hand)


static func shelf_middle(plan: Dictionary) -> Vector3:
	return (Fairground.point(plan.shelves[0]) + Fairground.point(plan.shelves[1])) / 2.0 + Vector3.UP * 0.2


func _label() -> String:
	var feast: Feast = get_parent()
	if _playing or not feast.is_open() or feast._floating or _player.global_position.distance_to(_stand) > 2.6 or _player.held_load() != null:
		return ""
	return "사과 던지기 (동전 한 닢)" if Purse.has(PRICE) else ""


func _start() -> void:
	if not Purse.pay(PRICE):
		return
	_playing = true
	_left = APPLES
	_hold = 0.6
	_judge = -1.0
	for i in _bottles.size():
		_bottles[i].freeze = true
		_bottles[i].global_transform = _homes[i]
	for apple in _apples:
		apple.queue_free()
	_apples.clear()
	Spot.hushed = true
	_player.hide_hand(true)
	await get_tree().physics_frame
	for bottle in _bottles:
		bottle.freeze = false
		bottle.sleeping = true


func _process(delta: float) -> void:
	_hold -= delta
	_button.visible = _playing and _left > 0 and _hold <= 0.0
	_tally.visible = _playing
	_in_hand.visible = _button.visible
	if not _playing:
		return
	_tally.text = "사과 %d알   쓰러진 병 %d" % [_left, _down()]
	var eye: Camera3D = _player.camera()
	_in_hand.global_transform = Transform3D(eye.global_basis, eye.global_transform * Vector3(0.17, -0.17 + sin(Time.get_ticks_msec() * 0.002) * 0.003, -0.42))
	if _player.global_position.distance_to(_stand) > 4.0:       # 자리를 떠났다
		_finish()
	elif _left == 0:
		_judge = 2.4 if _judge < 0.0 else _judge - delta
		if _judge <= 0.0:
			_finish()


func _down() -> int:
	var count := 0
	for i in _bottles.size():
		if _bottles[i].global_basis.y.y < 0.7 or _bottles[i].global_position.distance_to(_homes[i].origin) > 0.25:
			count += 1
	return count


func _throw() -> void:
	if not _button.visible:
		return
	_left -= 1
	_hold = 0.55
	var eye: Camera3D = _player.camera()
	var apple := RigidBody3D.new()
	apple.mass = 0.18
	apple.collision_layer = LAYER
	apple.collision_mask = LAYER
	apple.continuous_cd = true
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.042
	apple.add_child(shape)
	apple.add_child(_fruit())
	apple.contact_monitor = true
	apple.max_contacts_reported = 2
	apple.body_entered.connect(_hit.bind(apple))
	add_child(apple)
	apple.global_position = eye.global_transform * Vector3(0.13, -0.10, -0.40)
	# 화면 한가운데가 가리키는 곳에 떨어지도록 겨눈다
	var goal: Vector3 = eye.global_position - eye.global_basis.z * 3.35
	var way := goal - apple.global_position
	var time := way.length() / SPEED
	apple.linear_velocity = way / time + Vector3.UP * 4.9 * time
	apple.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6))
	_apples.append(apple)
	_sound("res://guild/sounds/swing_%d.ogg" % randi_range(1, 3), eye.global_position, -12.0, 1.5)


func _hit(_other: Node, apple: RigidBody3D) -> void:
	if apple.linear_velocity.length() > 1.5:
		_sound("res://inn/sounds/toast_%d.ogg" % randi_range(1, 3), apple.global_position, 0.0, 0.8)


func _sound(path: String, at: Vector3, loud: float, pitch: float) -> void:
	var one := AudioStreamPlayer3D.new()
	one.stream = load(path)
	one.volume_db = loud
	one.unit_size = 3.0
	one.pitch_scale = pitch * randf_range(0.92, 1.08)
	one.finished.connect(one.queue_free)
	add_child(one)
	one.global_position = at
	one.play()


func _finish() -> void:
	_playing = false
	_tally.visible = false
	Spot.hushed = false
	_player.hide_hand(false)
	(get_parent() as Feast).note("throw")
	var down := _down()
	for prize: Array in PRIZES:
		if down >= prize[0]:
			Purse.gain(prize[1])
			get_tree().call_group("notice", "tell", prize[2])
			if down == 10:
				Bonds.shift("baker", 1.0)
			return
	get_tree().call_group("notice", "tell", "병이 꿈쩍도 않는다. 오토가 빙긋 웃는다.")


func _fruit() -> Node3D:
	var apple := MeshInstance3D.new()
	apple.mesh = load("res://events/models/apple.res")
	apple.layers |= Fairground.LIVING
	apple.material_override = _paint("apple")
	apple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return apple


static var _paints := {}


func _paint(kind: String) -> StandardMaterial3D:
	if not _paints.has(kind):
		var skin := StandardMaterial3D.new()
		skin.vertex_color_use_as_albedo = true
		skin.vertex_color_is_srgb = true
		skin.roughness = 0.38 if kind == "apple" else 0.62
		_paints[kind] = skin
	return _paints[kind]


func _add_bottle(at: Vector3, tone: int) -> void:
	var bottle := RigidBody3D.new()
	bottle.mass = 0.32
	bottle.collision_layer = LAYER
	bottle.collision_mask = LAYER
	bottle.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	bottle.center_of_mass = Vector3(0, 0.115, 0)
	var body := CollisionShape3D.new()
	body.shape = CylinderShape3D.new()
	body.shape.radius = 0.044
	body.shape.height = 0.26
	body.position.y = 0.13
	bottle.add_child(body)
	var mesh := MeshInstance3D.new()
	mesh.mesh = load("res://events/models/skittle_%d.res" % tone)
	mesh.material_override = _paint("wood")
	mesh.layers |= Fairground.LIVING
	mesh.visibility_range_end = 22.0
	bottle.add_child(mesh)
	bottle.freeze = true
	add_child(bottle)
	bottle.global_position = at + Vector3.UP * 0.002
	_bottles.append(bottle)
	_homes.append(bottle.global_transform)


## 선반과 뒤의 천, 바닥. 병과 사과만 부딪힌다
func _add_shelves(plan: Dictionary) -> void:
	var solid := StaticBody3D.new()
	solid.collision_layer = LAYER
	solid.collision_mask = LAYER
	var boxes := [[Vector3(-10.98, 1.2, 28.35), Vector3(0.06, 2.6, 2.6)], [Vector3(-9.0, -0.1, 28.35), Vector3(5.0, 0.2, 5.0)]]
	for shelf: Array in plan.shelves:
		boxes.append([Vector3(shelf[0], shelf[1] - 0.024, shelf[2]), Vector3(0.24, 0.045, 2.3)])
	for box: Array in boxes:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box[1]
		shape.position = box[0]
		solid.add_child(shape)
	add_child(solid)


func _exit_tree() -> void:
	if _playing:
		Spot.hushed = false
