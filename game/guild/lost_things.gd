class_name LostThings
extends Node3D
## 찾아 달라는 의뢰가 있을 때만 그 자리에 놓이는 물건: 개울가의 반지, 숲에 두고 온 손도끼, 산적이 빼앗아 간 비단.

const THINGS := {
	"seek_ring": [Vector3(9.35, 0, -95.7), "반지 줍기", "젖은 돌 틈에서 반지를 주웠다."],
	"seek_silk": [Vector3(-38.75, 0, -67.75), "푸른 비단 집어 들기", "비단은 젖지 않았다. 들키기 전에 나가자."],
	"seek_axe": [Vector3(-15.6, 0, -88.6), "손도끼 집어 들기", "이슬에 젖은 손도끼를 찾았다."],
}
const NEAR := 40.0

var _out := {}
var _look := 0.0


func _ready() -> void:
	Requests.changed.connect(func() -> void: _look = 0.0)


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.5
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	for name: String in THINGS:
		var wanted: bool = Requests.taken.has(name) and not Requests.taken[name].ready
		if wanted and not _out.has(name) and player.global_position.distance_to(THINGS[name][0]) < NEAR and Forest.is_outside(player.global_position):
			_lay(name)
		elif not wanted and _out.has(name):
			_out[name].queue_free()
			_out.erase(name)


func _lay(name: String) -> void:
	var at: Vector3 = THINGS[name][0]
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 6, 0), at + Vector3(0, -14, 0)))
	if not hit:
		return
	var root := Node3D.new()
	add_child(root)
	root.global_position = hit.position
	root.add_child({"seek_ring": _make_ring, "seek_axe": _make_axe, "seek_silk": _make_silk}[name].call())
	var spot := Spot.new(Vector3(0, 0.05, 0), 2.6, func() -> String: return THINGS[name][1])
	spot.used.connect(_take.bind(name))
	root.add_child(spot)
	_out[name] = root


func _take(name: String) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player.is_working() or not _out.has(name):
		return
	player.kneel(_out[name].global_position + Vector3(0, 0.05, 0), 1.1)
	await get_tree().create_timer(0.7).timeout
	if not _out.has(name):
		return
	get_tree().call_group("notice", "tell", THINGS[name][2])
	Input.vibrate_handheld(25)
	Requests.count_deed("seek", name)


func _make_ring() -> Node3D:
	var root := Node3D.new()
	var band := MeshInstance3D.new()
	var shape := TorusMesh.new()
	shape.inner_radius = 0.0095
	shape.outer_radius = 0.0125
	shape.rings = 28
	shape.ring_segments = 10
	band.mesh = shape
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.95, 0.70, 0.30)
	gold.metallic = 1.0
	gold.roughness = 0.22
	gold.emission_enabled = true
	gold.emission = Color(0.30, 0.18, 0.05)      # 돌 틈에서도 눈에 띄게
	band.material_override = gold
	band.rotation = Vector3(0.5, 0.3, 0.2)
	band.position.y = 0.010
	root.add_child(band)
	var glint := OmniLight3D.new()                # 물가의 반짝임
	glint.light_color = Color(1.0, 0.85, 0.55)
	glint.omni_range = 0.35
	glint.light_energy = 0.5
	glint.position.y = 0.08
	root.add_child(glint)
	var beat := glint.create_tween().set_loops()
	beat.tween_property(glint, "light_energy", 1.4, 0.35).set_delay(1.6)
	beat.tween_property(glint, "light_energy", 0.15, 0.7)
	return root


func _make_axe() -> Node3D:
	var axe := HouseModel.piece("axe")
	axe.rotation = Vector3(0.0, 0.7, PI / 2.0 - 0.08)
	axe.position.y = 0.035
	return axe


## 나무 막대에 감은 비단 한 필
func _make_silk() -> Node3D:
	var root := Node3D.new()
	for part: Array in [[0.075, 0.78, Color(0.10, 0.20, 0.52), "silk"], [0.018, 0.96, Color(0.75, 0.55, 0.38), "silk_rod"]]:
		var roll := MeshInstance3D.new()
		var shape := CylinderMesh.new()
		shape.top_radius = part[0]
		shape.bottom_radius = part[0] * 1.02
		shape.height = part[1]
		roll.mesh = shape
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load("res://inn/textures/linen.webp")
		paint.normal_enabled = true
		paint.normal_texture = load("res://inn/textures/linen_n.webp")
		paint.uv1_scale = Vector3(1.5, 2.5, 1.0)
		paint.albedo_color = part[2]
		paint.roughness = 0.42 if part[3] == "silk" else 0.8
		roll.material_override = paint
		roll.rotation = Vector3(PI / 2.0, 0.5, 0)
		roll.position.y = 0.08
		root.add_child(roll)
	return root
