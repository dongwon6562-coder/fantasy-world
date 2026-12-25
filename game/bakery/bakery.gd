extends Node3D
## 빵집 안. 문이 닫히면 안과 밖 가운데 보이지 않는 쪽을 통째로 쉬게 해서 힘을 아낀다.
## 모형과 구운 빛은 art/bakery의 스크립트가 만든다.

const HERE := "res://bakery/"
const ALLEY := "res://alley/textures/"
const PEOPLE := "res://people/textures/"
const DOORWAY := -1.9             ## 이보다 x가 작으면 집 안이다

## 재질 이름: [색 그림, 굴곡 그림, 셰이더 값]
const SURFACES := {
	"stone2": [ALLEY + "stone2", {tint = Color(0.95, 0.86, 0.74), saturation = 0.8}],
	"plaster": [ALLEY + "plaster", {tint = Color(1.05, 0.93, 0.75), clean = 0.68, clean_color = Color(0.62, 0.58, 0.52)}],
	"timber": [ALLEY + "timber", {tint = Color(0.62, 0.47, 0.35), normal_depth = 1.2, shine = 1.3}],
	"plank": [ALLEY + "plank", {tint = Color(1.05, 0.86, 0.68), roughness_scale = 0.8, shine = 1.6}],
	"rock": [ALLEY + "rock", {tint = Color(0.92, 0.82, 0.70)}],
	"clay": [ALLEY + "rock", {tint = Color(1.15, 0.56, 0.38), saturation = 0.7, clean = 0.2, clean_color = Color(0.42, 0.38, 0.34)}],
	"iron": [ALLEY + "timber", {tint = Color(0.55, 0.52, 0.50), metal = 0.75, roughness_scale = 0.62, saturation = 0.1}],
	"dark": [ALLEY + "mud", {tint = Color(0.05, 0.04, 0.035)}],
	"logend": [ALLEY + "timber", {tint = Color(1.0, 0.85, 0.66)}],
	"rope": [HERE + "textures/sack", {tint = Color(0.95, 0.85, 0.65)}],
	"sack": [HERE + "textures/sack", {tint = Color(1.05, 0.96, 0.82)}],
	"bark": [HERE + "textures/bark", {tint = Color(1.0, 0.9, 0.8)}],
	"dough": [ALLEY + "clay", {tint = Color(4.9, 6.0, 8.4), saturation = 0.45, normal_depth = 0.5}],
	"brick": [HERE + "textures/brick", {tint = Color(0.98, 0.88, 0.80), saturation = 0.8}],
	"crust": [PEOPLE + "crust", {roughness_scale = 0.62, shine = 1.4}],
	"crust_long": [HERE + "textures/crust_long", {roughness_scale = 0.8, shine = 1.4}],
	"brass_pan_01": [HERE + "textures/brass_pan_01", {metal = 0.8}],
	"brass_pot_01": [HERE + "textures/brass_pot_01", {metal = 0.7}],
	"yellow_onion": [HERE + "textures/yellow_onion", {tint = Color(0.80, 0.78, 0.70), saturation = 0.8}],
	"wicker_basket_01": [ALLEY + "wicker_basket_01", {tint = Color(1.7, 1.6, 1.4)}],
	"wooden_cutting_board": [HERE + "textures/wooden_cutting_board", {tint = Color(0.85, 0.75, 0.65)}],
}

var _materials := {}
var _indoors := Node3D.new()     # 방 안의 것들. 밖에서 문이 닫혀 있으면 그리지 않는다
var _outside: Array[Node]        # 안에 있을 때 쉬게 할 것들
var _inside := false
var _time := 0.0
var _player: Node3D
var _glow: OmniLight3D
var _outer_door: Array[ShaderMaterial] = []
var _noise := FastNoiseLite.new()

@onready var _door := BakeryDoor.new()


func _ready() -> void:
	_noise.frequency = 1.0
	add_child(_indoors)
	var room: Node3D = load(HERE + "models/room.glb").instantiate()
	room.name = "Room"
	_indoors.add_child(room)
	add_child(_door)
	for node: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		var parts := String(node.name).split("__")
		node.material_override = _material(parts[0])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if parts[1] == "door":
			_door.take(node)
	get_parent().ready.connect(_take_outer_door)
	_add_collision()
	_indoors.add_child(BakeryFire.new())
	_indoors.add_child(BakeryWork.new(room))
	add_child(BakeryShelf.new(room))
	add_child(Notice.new())
	_glow = OmniLight3D.new()    # 플레이어의 손과 든 빵에 닿는 화덕 빛
	_glow.position = Vector3(-5.2, 1.25, -9.4)
	_glow.light_color = Color(1.0, 0.45, 0.16)
	_glow.omni_range = 5.0
	_glow.omni_attenuation = 1.2
	add_child(_glow)
	for path in ["Static", "Nature", "Life", "BreadStand", "Sun"]:
		_outside.append(get_parent().get_node(path))
	_make_outside_bus()
	_door.moved.connect(_refresh)
	_refresh()


## 문의 바깥 면은 골목이 만든다. 골목이 재질을 다 입힌 다음에 떼어 와 함께 돌게 한다
func _take_outer_door() -> void:
	for node: MeshInstance3D in get_parent().get_node("Static").find_children("*__door*", "MeshInstance3D", true, false):
		node.material_override = node.material_override.duplicate()
		_outer_door.append(node.material_override)
		_door.take(node)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_cull_people()
	var inside := _player.global_position.x < DOORWAY
	if inside != _inside:
		_inside = inside
		_player.walk_on("wood" if inside else "stone")
		_refresh()
	if not _indoors.visible:
		return
	# 불빛은 빠른 떨림과 느린 숨이 겹쳐 일렁인다
	var flicker := 1.0 + _noise.get_noise_1d(_time * 7.0) * 0.22 + _noise.get_noise_1d(_time * 1.3 + 90.0) * 0.18
	RenderingServer.global_shader_parameter_set("hearth", flicker)
	_glow.light_energy = 2.4 * flicker


## 닫힌 문 너머에 있는 사람은 그리지 않는다. 하던 일은 계속한다
func _cull_people() -> void:
	for talk: PersonTalk in get_tree().get_nodes_in_group("talkers"):
		talk.owner.get_node("Model").visible = _door.openness > 0.0 or talk.is_inside() == _inside


func _refresh() -> void:
	var closed := _door.openness <= 0.0
	for material in _outer_door:
		material.set_shader_parameter("ajar", smoothstep(0.0, 0.6, _door.openness))
	_indoors.visible = _inside or not closed
	_glow.visible = _inside
	var alone := _inside and closed
	RenderingServer.global_shader_parameter_set("indoors", 1.0 if alone else 0.0)
	for node in _outside:
		node.visible = not alone
		node.process_mode = Node.PROCESS_MODE_DISABLED if alone else Node.PROCESS_MODE_INHERIT
	# 문이 닫힐수록 골목의 소리가 먹먹해진다
	var bus := AudioServer.get_bus_index("Outside")
	var muffled := 1.0 - _door.openness if _inside else 0.0
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter).cutoff_hz = lerpf(18000.0, 420.0, sqrt(muffled))
	AudioServer.set_bus_volume_db(bus, lerpf(0.0, -9.0, muffled))


func _make_outside_bus() -> void:
	if AudioServer.get_bus_index("Outside") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Outside")
		AudioServer.add_bus_effect(AudioServer.bus_count - 1, AudioEffectLowPassFilter.new())
	for player in get_parent().get_node("Life").find_children("*", "AudioStreamPlayer", true, false):
		player.bus = "Outside"
		player.process_mode = Node.PROCESS_MODE_ALWAYS   # 골목이 쉬는 동안에도 문밖의 소리는 들린다


func _material(key: String) -> ShaderMaterial:
	if not _materials.has(key):
		_materials[key] = _make_material(key)
	return _materials[key]


func _make_material(key: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	if key in ["glass", "ember"]:
		material.shader = load(HERE + "shaders/%s.gdshader" % ("pane" if key == "glass" else key))
		return material
	if key == "lampglass":
		material.shader = load(HERE + "shaders/lampglass.gdshader")
		return material
	material.shader = load(HERE + "shaders/room.gdshader")
	var texture := HERE + "textures/" + key
	if SURFACES.has(key):
		texture = SURFACES[key][0]
	elif ResourceLoader.exists(ALLEY + key + ".webp"):
		texture = ALLEY + key
	material.set_shader_parameter("albedo_tex", load(texture + ".webp"))
	var detail := texture + "_n.webp"
	material.set_shader_parameter("detail_tex", load(detail if ResourceLoader.exists(detail) else texture + "_normal.webp"))
	material.set_shader_parameter("lightmap", load(HERE + "textures/lightmap.res"))
	material.set_shader_parameter("nightmap", load(HERE + "textures/nightmap.res"))
	material.set_shader_parameter("firemap", load(HERE + "textures/firemap.res"))
	if SURFACES.has(key):
		var values: Dictionary = SURFACES[key][1]
		for name: String in values:
			var value: Variant = values[name]
			material.set_shader_parameter(name, Vector3(value.r, value.g, value.b) if value is Color else value)
	return material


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
