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
## 때마다 오른손이 쥔 자리와 연장의 머리가 가 있는 자리. 키 175cm인 사람이 +z를 보고 섰을 때의 자리다. 첫 줄은 쉬는 자세
const PATHS := {
	"hammer": [
		[0.0, Vector3(-0.17, 0.98, 0.30), Vector3(-0.08, 0.90, 0.53)],
		[0.42, Vector3(-0.25, 1.42, 0.17), Vector3(-0.23, 1.66, 0.10)], [0.62, Vector3(-0.11, 0.93, 0.38), Vector3(-0.05, 0.875, 0.62)], [0.76, Vector3(-0.11, 0.95, 0.37), Vector3(-0.05, 0.91, 0.61)],
		[1.22, Vector3(-0.25, 1.42, 0.17), Vector3(-0.23, 1.66, 0.10)], [1.42, Vector3(-0.11, 0.93, 0.38), Vector3(-0.05, 0.875, 0.62)], [1.56, Vector3(-0.11, 0.95, 0.37), Vector3(-0.05, 0.91, 0.61)],
		[2.02, Vector3(-0.25, 1.42, 0.17), Vector3(-0.23, 1.66, 0.10)], [2.22, Vector3(-0.11, 0.93, 0.38), Vector3(-0.05, 0.875, 0.62)], [2.40, Vector3(-0.11, 0.95, 0.37), Vector3(-0.05, 0.91, 0.61)],
		[3.2, Vector3(-0.17, 0.98, 0.30), Vector3(-0.08, 0.90, 0.53)],
	],
	"hoe": [
		[0.0, Vector3(-0.17, 1.00, 0.10), Vector3(0.05, 0.02, 0.80)],
		[0.75, Vector3(-0.18, 1.14, 0.12), Vector3(0.06, 1.62, 1.12)], [1.02, Vector3(-0.10, 0.92, 0.26), Vector3(0.06, -0.03, 1.02)], [1.5, Vector3(-0.17, 0.98, 0.08), Vector3(0.05, 0.0, 0.76)],
		[2.35, Vector3(-0.18, 1.14, 0.12), Vector3(0.06, 1.62, 1.12)], [2.72, Vector3(-0.10, 0.92, 0.26), Vector3(0.06, -0.03, 1.02)], [3.2, Vector3(-0.17, 0.98, 0.08), Vector3(0.05, 0.0, 0.76)],
		[4.0, Vector3(-0.17, 1.00, 0.10), Vector3(0.05, 0.02, 0.80)],
	],
}
const LEFT_HAND := 0.38          ## 괭이에서 왼손이 쥐는 자리. 오른손에서 잰 가장 먼 거리

var _held := {}                  # 연장: 모형
var _much := 0.0                 # 연장을 쥔 정도
var _kind := ""
var _body: PersonBody
var _errand: ResidentErrand
var _sound := AudioStreamPlayer3D.new()
var _sparks := CPUParticles3D.new()
var _on_anvil := false
var _holding := false


## kinds는 이 사람이 쓰는 연장들. on_anvil이면 쇠를 두드린다
func setup(body: PersonBody, errand: ResidentErrand, kinds: Array, on_anvil: bool) -> void:
	_body = body
	_errand = errand
	_on_anvil = on_anvil
	for kind: String in kinds:
		var tool := _make_hammer() if kind == "hammer" else _make_hoe()
		add_child(tool)
		tool.top_level = true
		tool.visible = false
		_held[kind] = tool
		PersonLook.dress(tool, "tool")
		for mesh: GeometryInstance3D in tool.find_children("*", "GeometryInstance3D", true, false):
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


func _process(delta: float) -> void:
	if _body == null or _body.asleep:
		return
	var works: Array = _errand.day[_errand._index].do
	var at_work := _errand.doing == "day" and not _errand._going and not _body.is_talking() and not _body.is_lying() and _held.keys().any(func(kind: String) -> bool: return kind in works)
	_much = move_toward(_much, float(at_work), delta / 0.45)
	if at_work and _much < 0.05 or _kind.is_empty():
		for kind: String in _held:
			if kind in works:
				_kind = kind
	for kind: String in _held:
		_held[kind].visible = kind == _kind and _much > 0.0
	if _much <= 0.0:
		if _holding:             # 일을 쉬는 동안 다른 것을 쥐었을 수 있으니 한 번만 놓는다
			_holding = false
			_body.grasp.erase("right")
			_body.grasp.erase("left")
		return
	_holding = true
	if _body.grasp.has("right") and _body.grasp.right.has("held_at"):    # 방금 손이 닿은 자리에 연장을 둔다
		var ahead: Vector3 = _body.grasp.right.held_along
		_held[_kind].global_transform = _body.skeleton.global_transform.orthonormalized() * Transform3D(Basis.looking_at(-ahead, Vector3.UP), _body.grasp.right.held_at)
	var tall := _body.height() / 1.75
	var spot := _where(_body.time_in(_kind))
	var hand := spot[0] * Vector3(1, tall, 1)
	var along := (spot[1] * Vector3(1, tall if _kind == "hammer" else 1.0, 1) - hand).normalized()
	_body.grasp.right = {at = hand, along = along, much = smoothstep(0.0, 1.0, _much)}
	if _kind == "hoe":
		var slide := LEFT_HAND       # 숙이면 왼손이 자루를 타고 올라온다
		while slide > 0.12 and not _body.can_reach("left", hand + along * slide):
			slide -= 0.02
		_body.grasp.left = {at = hand + along * slide, along = along, much = smoothstep(0.0, 1.0, _much)}


## 그 순간 오른손과 연장 머리의 자리. 쉬고 있으면 첫 자세
func _where(time: float) -> Array[Vector3]:
	var path: Array = PATHS[_kind]
	var k := 0
	while k < path.size() - 2 and path[k + 1][0] < time:
		k += 1
	var part := clampf(inverse_lerp(path[k][0], path[k + 1][0], time), 0.0, 1.0)
	part = part * part if path[k + 1][2].y < path[k][2].y - 0.3 else smoothstep(0.0, 1.0, part)     # 내리칠 때는 점점 빨라진다
	return [path[k][1].lerp(path[k + 1][1], part), path[k][2].lerp(path[k + 1][2], part)]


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
	_add_stick(tool, "leather__grip", 0.016, 1.52, 0.50)
	_add_block(tool, "steel__guard", Vector3(0.15, 0.17, 0.012), Vector3(0, -0.08, 1.23))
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
