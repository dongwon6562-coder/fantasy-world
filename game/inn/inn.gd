class_name Inn
extends Node3D
## 아치 너머의 여관: 주점, 계단, 2층 복도, 내 방. 문이 닫혀 보이지 않는 곳은 통째로 쉬게 한다.
## 모형과 구운 빛은 art/inn의 스크립트가 만든다. 이 노드 아래의 좌표는 모두 건물에서 본 자리다.

const HERE := "res://inn/"
const ALLEY := "res://alley/textures/"
const BAKERY := "res://bakery/textures/"
const FLOOR := {"hall": 0, "front_door": 0, "loft": 1, "mine": 2, "room_door": 1}

## 재질 이름: [그림, 셰이더 값]
const SURFACES := {
	"stone2": [ALLEY + "stone2", {tint = Color(0.92, 0.84, 0.74), saturation = 0.8}],
	"plaster": [ALLEY + "plaster", {tint = Color(1.06, 0.96, 0.80), clean = 0.72, clean_color = Color(0.64, 0.60, 0.53)}],
	"timber": [ALLEY + "timber", {tint = Color(0.62, 0.47, 0.35), normal_depth = 1.2, shine = 1.3}],
	"plank": [ALLEY + "plank", {tint = Color(1.02, 0.84, 0.66), roughness_scale = 0.8, shine = 1.6}],
	"rock": [ALLEY + "rock", {tint = Color(0.92, 0.82, 0.70)}],
	"clay": [ALLEY + "rock", {tint = Color(1.0, 0.62, 0.46), saturation = 0.7}],
	"iron": [ALLEY + "timber", {tint = Color(0.55, 0.52, 0.50), metal = 0.75, roughness_scale = 0.62, saturation = 0.1}],
	"dark": [ALLEY + "mud", {tint = Color(0.05, 0.04, 0.035)}],
	"logend": [ALLEY + "timber", {tint = Color(1.0, 0.85, 0.66)}],
	"bark": [BAKERY + "bark", {tint = Color(1.0, 0.9, 0.8)}],
	"rope": [BAKERY + "sack", {tint = Color(0.95, 0.85, 0.65)}],
	"sack": [BAKERY + "sack", {tint = Color(1.0, 0.92, 0.78)}],
	"linen": [HERE + "textures/linen", {tint = Color(1.0, 0.96, 0.88)}],
	"wool": [HERE + "textures/wool", {tint = Color(1.0, 1.0, 1.0)}],
	"rug": [HERE + "textures/rug", {tint = Color(1.0, 1.0, 1.0)}],
	"brass_pot_01": [BAKERY + "brass_pot_01", {metal = 0.7}],
	"yellow_onion": [BAKERY + "yellow_onion", {tint = Color(0.80, 0.78, 0.70), saturation = 0.8}],
	"WoodenTable_01": [HERE + "textures/WoodenTable_01", {tint = Color(0.92, 0.80, 0.70), saturation = 0.62}],
	"wooden_stool_02": [HERE + "textures/wooden_stool_02", {tint = Color(0.88, 0.78, 0.70), saturation = 0.6}],
	"wooden_bowl_02": [BAKERY + "wooden_bowl_02", {tint = Color(0.95, 0.85, 0.78), saturation = 0.6}],
	"wooden_crate_01": [ALLEY + "wooden_crate_01", {saturation = 0.6}],
	"gallinera_chair": [HERE + "textures/gallinera_chair", {tint = Color(2.6, 2.2, 1.8), saturation = 0.8}],
	"wicker_basket_01": [ALLEY + "wicker_basket_01", {tint = Color(1.7, 1.6, 1.4)}],
}

const GLOW := Vector3(-4.9, 0.6, -6.85)           ## 플레이어의 손에 닿는 벽난로 빛
const GLOW_COOKING := Vector3(-5.36, 0.62, -6.85) ## 솥을 꺼내 놓았을 때는 불 쪽으로 물린다

var kitchen := Kitchen.new()
var home := Home.new()
var tavern := Tavern.new()

var _materials := {}
var _parts := {}                 # 묶음 이름: 그 안의 모형들
var _where := "street"
var _time := 0.0
var _player: Node3D
var _hall_seen := false
var _glow := OmniLight3D.new()
var _outer_door: Array[ShaderMaterial] = []
var _shut: Array[Node3D] = []    # 밖에서 본 내 방 창의 유리. 방 안에서는 열려 있다
var _noise := FastNoiseLite.new()
var _fire := InnFire.new()

@onready var front_door := Door.new(Vector3(-0.22, 0, -4.0), Vector3(0, 0, -1.1), deg_to_rad(100))
@onready var room_door := Door.new(Vector3(-4.19, Room.UP, -0.72), Vector3(0, 0, -0.9), deg_to_rad(-98), "내 방 문 열기")


func _ready() -> void:
	add_to_group("inn")
	transform = Place.INN
	_noise.frequency = 1.0
	add_child(front_door)
	add_child(room_door)
	var model: Node3D = load(HERE + "models/rooms.glb").instantiate()
	add_child(model)
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var parts := String(node.name).split("__")
		node.material_override = _material(parts[0], parts[1])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_parts.get_or_add(parts[1], []).append(node)
		if parts[1] == "front_door":
			front_door.take(node)
		elif parts[1] == "room_door":
			room_door.take(node)
	_add_collision()
	add_child(_fire)
	add_child(Room.new())
	add_child(kitchen)
	add_child(home)
	add_child(tavern)
	_glow.position = GLOW
	_glow.light_color = Color(1.0, 0.45, 0.16)
	_glow.omni_range = 5.5
	_glow.omni_attenuation = 1.2
	add_child(_glow)
	front_door.moved.connect(_refresh)
	room_door.moved.connect(_refresh)
	get_parent().ready.connect(_take_outside)
	_refresh()


## 문의 바깥 면과 창의 유리는 골목이 만든다. 골목이 재질을 다 입힌 다음에 떼어 온다
func _take_outside() -> void:
	var outside := get_parent().get_node("Static")
	for node: MeshInstance3D in outside.find_children("*__inndoor*", "MeshInstance3D", true, false):
		node.material_override = node.material_override.duplicate()
		_outer_door.append(node.material_override)
		node.reparent(front_door)      # 골목 좌표로 만든 모형이라 지금 자리를 지킨 채 옮긴다
	for node: MeshInstance3D in outside.find_children("*__shut*", "MeshInstance3D", true, false):
		_shut.append(node)
	_refresh()


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var now := Place.of(_player.global_position)
	if now != _where:
		var was := _where
		_where = now
		if was in Room.INSIDE or now in Room.INSIDE:
			_player.walk_on("wood" if now in Room.INSIDE else "stone")
		_refresh()
	if _where not in Room.INSIDE and front_door.openness <= 0.0:
		return
	_time += delta
	var flicker := 1.0 + _noise.get_noise_1d(_time * 7.0) * 0.22 + _noise.get_noise_1d(_time * 1.3 + 90.0) * 0.18
	RenderingServer.global_shader_parameter_set("hearth", flicker)
	var cooking := kitchen.is_busy()
	_glow.position = _glow.position.move_toward(GLOW_COOKING if cooking else GLOW, delta * 0.8)
	_glow.light_energy = 2.2 * flicker


## 주점이 보이는 자리에 플레이어가 있는가
func is_hall_seen() -> bool:
	return _hall_seen


func _refresh() -> void:
	var inside := _where in Room.INSIDE
	var street_open := front_door.openness > 0.0
	var room_open := room_door.openness > 0.0
	for material in _outer_door:
		material.set_shader_parameter("ajar", smoothstep(0.0, 0.6, front_door.openness))
	var hall := _where in ["hall", "loft"] or street_open or (_where == "room" and room_open)
	_hall_seen = hall
	var mine := _where == "room" or (room_open and hall)
	for name: String in _parts:
		var on := mine if name == "mine" else hall if name in ["hall", "front_door"] else hall or mine
		for node: Node3D in _parts[name]:
			node.visible = on
	_fire.show_parts(hall, mine)
	kitchen.visible = hall
	home.visible = mine
	_glow.visible = _where in ["hall", "loft"]
	for node in _shut:
		node.visible = not mine
	# 내 방에서는 열린 창으로 골목이 내려다보인다
	var hidden := inside and _where != "room" and not street_open and not room_open
	var wall := 0.0
	if _where == "room":
		wall = 0.25
	elif inside:
		wall = 1.0 - front_door.openness
	get_tree().call_group("outside", "tell", "inn", hidden, wall)


func _material(key: String, group: String) -> ShaderMaterial:
	var which: int = FLOOR[group]
	var id := "%s/%d/%s" % [key, which, "lower" if which == 0 else "upper"]
	if not _materials.has(id):
		_materials[id] = _make_material(key, which)
	return _materials[id]


func _make_material(key: String, which: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	match key:
		"ember", "lampglass":
			material.shader = load("res://bakery/shaders/%s.gdshader" % key)
			return material
		"glass":
			material.shader = load("res://bakery/shaders/pane.gdshader")
			return material
		"casement":
			material.shader = load(HERE + "shaders/casement.gdshader")
			return material
	material.shader = load(HERE + "shaders/room.gdshader")
	var texture := HERE + "textures/" + key
	if SURFACES.has(key):
		texture = SURFACES[key][0]
	else:
		for folder: String in [BAKERY, ALLEY]:
			if ResourceLoader.exists(folder + key + ".webp"):
				texture = folder + key
				break
	material.set_shader_parameter("albedo_tex", load(texture + ".webp"))
	material.set_shader_parameter("detail_tex", load(texture + "_n.webp"))
	material.set_shader_parameter("lights", load(HERE + "textures/light_%s.res" % ("lower" if which == 0 else "upper")))
	material.set_shader_parameter("which", which)
	material.set_shader_parameter("lamp_by_day", 0.08 if which == 2 else 1.0)
	material.set_shader_parameter("to_room", Place.INN.basis.inverse())
	material.set_shader_parameter("base", Place.INN.origin)
	if SURFACES.has(key):
		var values: Dictionary = SURFACES[key][1]
		for name: String in values:
			var value: Variant = values[name]
			material.set_shader_parameter(name, Vector3(value.r, value.g, value.b) if value is Color else value)
	return material


## 내 방 침대의 담요를 다른 빛깔로 바꾼다. 빈 사전이면 여관의 붉은 담요
func dye_blanket(values: Dictionary) -> void:
	var wool: ShaderMaterial = _materials["wool/2/upper"]
	Decor.apply(wool, values if values else {saturation = 1.0, tint = Color(1, 1, 1)})


func _add_collision() -> void:
	var model: Node3D = load(HERE + "models/collision.glb").instantiate()
	var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var shape := mesh.mesh.create_trimesh_shape()
	shape.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collider)
	add_child(body)
	model.free()
