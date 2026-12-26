class_name GuildHall
extends Node3D
## 광장 안쪽의 모험가 길드. 문이 닫힌 동안에는 안을 그리지 않고, 문을 닫고 들어앉으면 바깥을 쉬게 한다.
## 모형과 구운 빛은 art/guild/hall.py가 만든다. at()에는 집 도면의 자리(문 안쪽 벽에서 안으로 -x, 벽을 따라 y)를 넣는다.

const HERE := "res://guild/hall/"
const TURN := deg_to_rad(92.0)
const CORNER := Vector3(9.4, 0, 31.6)
const FLOOR := 0.07
const TIMES := ["lightmap", "nightmap", "daymap", "firemap"]

static var home: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HERE + "homes.json")).gd

var door: Door
var _room := Node3D.new()
var _fire := HearthFire.new()
var _glow := OmniLight3D.new()
var _outer: Array[ShaderMaterial] = []
var _materials := {}
var _inside := false
var _time := 0.0
var _noise := FastNoiseLite.new()
var _player: Node3D
var _words := Label3D.new()      # 간판의 글씨


## 집 도면의 자리를 세상의 자리로
static func at(x: float, y: float, z := 0.0) -> Vector3:
	return Vector3(x, z, -y).rotated(Vector3.UP, TURN) + CORNER


static func holds(point: Vector3) -> bool:
	var p := (point - Homes.spot(home.middle)).rotated(Vector3.UP, -TURN)
	return absf(p.x) < home.half[0] + 0.06 and absf(p.z) < home.half[1] + 0.06


func _ready() -> void:
	add_to_group("guild")
	_noise.frequency = 1.0
	var hinge := Homes.spot(home.hinge)
	door = Door.new(hinge, Homes.spot(home.other) - hinge, deg_to_rad(98), "길드 문 열기")
	add_child(door)
	door.moved.connect(_refresh)
	add_child(_room)
	var model: Node3D = load(HERE + "models/rooms.glb").instantiate()
	add_child(model)
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var parts := String(node.name).split("__")
		node.material_override = material(parts[0])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if parts[1].begins_with("gddoor"):
			door.take(node)
		else:
			node.reparent(_room, false)
	model.free()
	_fire.setup(Homes.spot(home.fire) + Vector3(0, -0.17, 0), 0.9, 0.0)
	for spot: Array in home.lamps + home.candles:
		_fire.candles.append(Homes.spot(spot) + Vector3(0, -0.012, 0))
	_room.add_child(_fire)
	_glow.position = Homes.spot(home.fire) + Vector3(0, 0.35, 0)
	_glow.light_color = Color(1.0, 0.45, 0.16)
	_glow.omni_range = 5.0
	_glow.omni_attenuation = 1.2
	add_child(_glow)
	_add_collision()
	_room.add_child(GuildBoard.new(self))
	add_child(LostThings.new())
	add_child(_make_sign())
	get_parent().ready.connect(_take_outer_door)
	_refresh()


## 튀어나온 2층 벽에 건 간판: 방패와 엇갈린 칼 두 자루, 그 밑에 글씨를 새긴 널
func _make_sign() -> Node3D:
	const BIG := 1.9
	var sign := Node3D.new()
	sign.transform = Transform3D(Basis(Vector3.UP, TURN + PI / 2.0), at(0.60, 5.75, 3.78))
	var plate := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.15, 0.36, 0.06)
	plate.mesh = box
	plate.position = Vector3(0, -0.80, 0.03)
	plate.material_override = HouseModel.material("guild_sign", "res://alley/textures/plank", {tint = Color(0.50, 0.35, 0.24)}, true)
	sign.add_child(plate)
	_words.text = "모험가 길드"
	_words.font = UiStyle.BOLD
	_words.font_size = 72
	_words.outline_size = 0
	_words.pixel_size = 0.0038
	_words.position = Vector3(0, -0.79, 0.064)
	sign.add_child(_words)
	var shield := Arms.make("shield")
	shield.scale = Vector3.ONE * BIG * 0.8
	shield.position.z = 0.12
	sign.add_child(shield)
	for side: float in [-1.0, 1.0]:
		var sword := Arms.make("sword")
		var turn := Basis(Vector3.BACK, side * 0.95)
		sword.basis = turn * Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3.ONE * BIG)      # 칼끝이 아래로, 칼날의 넓은 면이 앞으로
		sword.position = turn * Vector3(0, 0.72, 0) + Vector3(0, 0.02, 0.045 + side * 0.012)
		sign.add_child(sword)
	for mesh: GeometryInstance3D in sign.find_children("*", "GeometryInstance3D", true, false):
		mesh.visibility_range_end = 50.0
	return sign


func _take_outer_door() -> void:
	for node: MeshInstance3D in get_parent().get_node("Square/Static").find_children("*__gddoor*", "MeshInstance3D", true, false):
		node.material_override = node.material_override.duplicate()
		_outer.append(node.material_override)
		door.take(node)
	_refresh()


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var inside := holds(_player.global_position)
	if inside != _inside:
		_inside = inside
		_player.walk_on("wood" if inside else "stone")
		_refresh()
	var bright := lerpf(lerpf(0.62, 0.20, Day.night), 0.80, Day.light)      # 금빛 글씨도 어두워지면 함께 어두워진다
	_words.modulate = Color(0.98 * bright, 0.76 * bright, 0.38 * bright)
	if not is_seen():
		return
	_time += delta
	var flicker := 1.0 + _noise.get_noise_1d(_time * 7.0) * 0.22 + _noise.get_noise_1d(_time * 1.3 + 90.0) * 0.18
	RenderingServer.global_shader_parameter_set("hearth", flicker)
	_glow.light_energy = 2.2 * flicker


## 길드 안이 보이는 자리에 플레이어가 있는가
func is_seen() -> bool:
	return _inside or door.openness > 0.0


func _refresh() -> void:
	for one in _outer:
		one.set_shader_parameter("ajar", smoothstep(0.0, 0.6, door.openness))
	_room.visible = is_seen()
	_fire.listen(is_seen())
	_glow.visible = _inside
	get_tree().call_group("outside", "tell", "guild", _inside and door.openness <= 0.0, 1.0 - door.openness if _inside else 0.0)


## 구운 빛을 받는 재질. own이 있으면 그 그림을 쓴다
func material(key: String, own := "", values := {}) -> ShaderMaterial:
	if _materials.has(key):
		return _materials[key]
	var made := ShaderMaterial.new()
	_materials[key] = made
	match key:
		"ember", "lampglass":
			made.shader = load("res://bakery/shaders/%s.gdshader" % key)
			return made
		"glass":
			made.shader = load("res://bakery/shaders/pane.gdshader")
			made.set_shader_parameter("facing", TURN)
			return made
	made.shader = load("res://bakery/shaders/room.gdshader")
	var texture := own if own else key
	if Inn.SURFACES.has(key):
		texture = Inn.SURFACES[key][0]
		values = Inn.SURFACES[key][1]
	elif not own:
		for folder: String in ["res://bakery/textures/", "res://inn/textures/", "res://alley/textures/"]:
			if ResourceLoader.exists(folder + key + ".webp"):
				texture = folder + key
				break
	made.set_shader_parameter("albedo_tex", load(texture + ".webp"))
	var detail := texture + "_n.webp"
	made.set_shader_parameter("detail_tex", load(detail if ResourceLoader.exists(detail) else texture + "_normal.webp"))
	for time: String in TIMES:
		made.set_shader_parameter(time, load(HERE + "textures/%s.res" % time))
	made.set_shader_parameter("window_a", Homes.spot(home.windows[0]))
	made.set_shader_parameter("window_b", Homes.spot(home.windows[2]))
	made.set_shader_parameter("lantern", Homes.spot(home.lamps[0]))
	made.set_shader_parameter("mouth", Homes.spot(home.fire))
	Decor.apply(made, values)
	return made


## 구운 빛의 그림에서 이 자리의 빛이 적힌 곳. 나중에 붙이는 것도 벽과 똑같은 빛을 받게 한다
func light_spot(key: String, point: Vector3, facing: Vector3) -> Vector2:
	var best := Vector2.ZERO
	var least := INF
	for node: MeshInstance3D in _room.find_children(key + "__*", "MeshInstance3D", true, false):
		for s in node.mesh.get_surface_count():
			var all := node.mesh.surface_get_arrays(s)
			var places: PackedVector3Array = all[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = all[Mesh.ARRAY_NORMAL]
			var lights: PackedVector2Array = all[Mesh.ARRAY_TEX_UV2]
			var order: PackedInt32Array = all[Mesh.ARRAY_INDEX]
			for i in range(0, order.size(), 3):
				if normals[order[i]].dot(facing) < 0.9:
					continue
				var middle := (places[order[i]] + places[order[i + 1]] + places[order[i + 2]]) / 3.0
				var away := middle.distance_squared_to(point)
				if away < least:
					least = away
					best = (lights[order[i]] + lights[order[i + 1]] + lights[order[i + 2]]) / 3.0
	return best


func _add_collision() -> void:
	var model: Node3D = load(HERE + "models/rooms_collision.glb").instantiate()
	var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var shape := mesh.mesh.create_trimesh_shape()
	shape.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collider)
	add_child(body)
	model.free()
