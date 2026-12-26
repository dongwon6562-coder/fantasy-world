class_name WorkTool
extends Node3D
## 일하는 손에 쥔 연장. 망치질과 괭이질의 몸짓에 맞춰 소리와 불꽃, 흙먼지를 낸다.
## 일하는 자리에 서 있는 동안만 손에 들려 있다.

## 몸짓마다: 내리치는 순간들, 소리, 소리의 가짓수
const BLOWS := {
	"hammer": [[0.62, 1.42, 2.22], "anvil", 4],
	"hoe": [[1.02, 2.72], "dig", 3],
}
const HEAR := 34.0

var _held := {}                  # 연장: 모형
var _body: PersonBody
var _errand: ResidentErrand
var _sound := AudioStreamPlayer3D.new()
var _sparks := CPUParticles3D.new()
var _on_anvil := false


## kinds는 이 사람이 쓰는 연장들. on_anvil이면 쇠를 두드린다
func setup(body: PersonBody, errand: ResidentErrand, kinds: Array, palm: Vector3, on_anvil: bool) -> void:
	_body = body
	_errand = errand
	_on_anvil = on_anvil
	var holder := body.add_holder("right_hand", palm)
	for kind: String in kinds:
		var tool := _make_hammer() if kind == "hammer" else _make_hoe()
		holder.add_child(tool)
		tool.visible = false
		_held[kind] = tool
		PersonLook.dress(tool, "tool")
		for mesh: GeometryInstance3D in tool.get_children():
			mesh.layers |= 2
			mesh.visibility_range_end = 30.0
	_sound.unit_size = 5.0
	_sound.max_distance = HEAR
	_sound.volume_db = -3.0
	add_child(_sound)
	_sparks.top_level = true
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.explosiveness = 0.95
	_sparks.amount = 14 if on_anvil else 8
	_sparks.lifetime = 0.45
	_sparks.direction = Vector3.UP
	_sparks.spread = 80.0
	_sparks.initial_velocity_min = 0.8
	_sparks.initial_velocity_max = 2.6 if on_anvil else 1.2
	_sparks.gravity = Vector3(0, -7.0, 0)
	var mote := QuadMesh.new()
	mote.size = Vector2(0.012, 0.012) if on_anvil else Vector2(0.022, 0.022)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.albedo_color = Color(5.0, 2.2, 0.6) if on_anvil else Color(0.13, 0.09, 0.06)
	mote.material = paint
	_sparks.mesh = mote
	add_child(_sparks)


func _process(_delta: float) -> void:
	if _body == null or _body.asleep:
		return
	var at_work := _errand.doing == "day" and not _errand._going and not _body.is_talking()
	var works: Array = _errand.day[_errand._index].do
	for kind: String in _held:
		_held[kind].visible = at_work and kind in works


## 몸짓이 시작되었다. 내리치는 때마다 소리를 낸다
func swing(kind: String) -> void:
	if not BLOWS.has(kind) or not _held.has(kind):
		return
	var blows: Array = BLOWS[kind]
	var before := 0.0
	for moment: float in blows[0]:
		await get_tree().create_timer(moment - before).timeout
		before = moment
		if not is_inside_tree() or not _held[kind].is_visible_in_tree():
			return
		var head: Vector3 = _held[kind].get_node("Head").global_position
		_sound.global_position = head
		var sound: String = blows[1] if _on_anvil or kind != "hammer" else "wood"
		var file := "res://people/sounds/%s_%d.ogg" % [sound, randi_range(1, blows[2])] if sound != "wood" else "res://house/sounds/hammer_%d.ogg" % randi_range(1, 3)
		_sound.stream = load(file)
		_sound.pitch_scale = randf_range(0.95, 1.05)
		_sound.play()
		if _on_anvil or kind == "hoe":
			_sparks.global_position = head
			_sparks.restart()


## 연장은 손잡이가 앞(+z)으로 뻗게 만든다
func _make_hammer() -> Node3D:
	var tool := Node3D.new()
	_add_stick(tool, "leather__grip", 0.014, 0.34, 0.09)
	_add_block(tool, "steel__guard", Vector3(0.045, 0.115, 0.045), Vector3(0, -0.012, 0.25))
	return tool


func _make_hoe() -> Node3D:
	var tool := Node3D.new()
	_add_stick(tool, "leather__grip", 0.016, 1.35, 0.35)
	_add_block(tool, "steel__guard", Vector3(0.15, 0.17, 0.012), Vector3(0, -0.08, 1.02))
	return tool


func _add_stick(tool: Node3D, name: String, radius: float, length: float, middle: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 0.92
	mesh.height = length
	mesh.radial_segments = 8
	mesh.rings = 1
	var stick := MeshInstance3D.new()
	stick.mesh = mesh
	stick.name = name
	stick.rotation.x = PI / 2
	stick.position.z = middle
	tool.add_child(stick)


func _add_block(tool: Node3D, name: String, size: Vector3, at: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var block := MeshInstance3D.new()
	block.mesh = mesh
	block.name = name
	block.position = at
	tool.add_child(block)
	var head := Marker3D.new()
	head.name = "Head"
	head.position = at
	tool.add_child(head)
