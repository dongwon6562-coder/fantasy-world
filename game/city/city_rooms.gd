class_name CityRooms
extends Node3D
## 큰 도시에서 들어갈 수 있는 집 셋: 시장 옆 주점(tv), 시장의 약방(ap), 큰 거리의 초 가게(cd). 도시와 함께 불러오고 함께 내려놓는다.
## 문이 닫힌 집의 안은 그리지 않고, 문을 닫고 들어앉으면 바깥 거리를 쉬게 한다. 모형과 구운 빛은 art/city/inside.py가 만든다.
## 집 도면의 자리는 문이 있는 벽에서 안으로 -x, 벽을 따라 y다.

const HERE := "res://city/inside/"
const NAMES := {"tv": "아우렌부르크의 주점", "ap": "아우렌부르크의 약방", "cd": "아우렌부르크의 초 가게"}
const SIGNS := {"tv": "주점", "ap": "약방", "cd": "초 가게"}
const BOARD := Vector3(0.80, 0.56, 0.036)        ## 문 옆에 내건 간판
const HANG := {"tv": 1.0, "ap": -1.0, "cd": -1.0}  ## 간판을 문의 어느 쪽에 다는가
const BLOCKS := {"tv": "n1", "ap": "o2", "cd": "w4"}      ## 거리 모형에서 부르는 이름
const LATE := {"tv": 0.85, "ap": 0.35, "cd": 0.25}        ## 밤이 이만큼 지나면 창의 불을 끈다
const GLOW := 1.25               ## 불을 켠 창의 밝기
const TIMES := ["lightmap", "nightmap", "daymap", "firemap"]
const LOOKS := {
	"wax": ["res://alley/textures/plaster", {clean = 0.9, clean_color = Color(0.86, 0.84, 0.80), tint = Color(1.12, 1.08, 1.0), normal_depth = 0.25, roughness_scale = 0.55, shine = 1.4}],
	"jar": ["res://alley/textures/plaster", {clean = 0.95, clean_color = Color(0.86, 0.86, 0.86), normal_depth = 0.12, roughness_scale = 0.2, shine = 2.2}],
}

static var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HERE + "homes.json"))
static var here: CityRooms

var doors := {}                  # 집: 문
var _rooms := {}                 # 집: 그 안의 것들
var _shown := {}
var _outer := {}                 # 집: 문 바깥 면의 재질
var _panes := {}                 # 집: 유리창의 재질
var _lit := {}                   # 집: 창이 밝은 정도
var _materials := {}
var _glow := OmniLight3D.new()
var _where := ""
var _time := 0.0
var _look := 0.0
var _noise := FastNoiseLite.new()
var _boards: Array[Node3D] = []
var _player: Node3D


## 집 도면의 자리를 세상의 자리로. 높이는 방바닥에서 잰다
static func at(house: String, x: float, y: float, z := 0.0) -> Vector3:
	var home: Dictionary = all[house]
	var point := Vector3(x, 0, -y).rotated(Vector3.UP, deg_to_rad(home.yaw)) + Homes.spot(home.at)
	point.y = home.floor + z
	return point


## 집에서 본 방향을 세상의 방향으로
static func way(house: String, x: float, y: float) -> Vector3:
	return Vector3(x, 0, -y).rotated(Vector3.UP, deg_to_rad(all[house].yaw))


## 그 자리가 들어 있는 집. 집 밖이면 빈 글
static func of(point: Vector3) -> String:
	if not City.inside(point):
		return ""
	for house: String in all:
		var home: Dictionary = all[house]
		var p := (point - Homes.spot(home.middle)).rotated(Vector3.UP, -deg_to_rad(home.yaw))
		if absf(p.x) < home.half[0] + 0.06 and absf(p.z) < home.half[1] + 0.06:
			return house
	return ""


## 문 앞의 자리. 안쪽(side -1)이나 바깥(side 1)
static func doorway(house: String, side: float) -> Vector3:
	var home: Dictionary = all[house]
	return at(house, 1.0 if side > 0.0 else -0.95, home.door[0] + home.door[1] / 2.0)


## models는 [방, 벽], lights는 구운 빛 넷
func setup(models: Array, lights: Array) -> void:
	here = self
	name = "Rooms"
	_noise.frequency = 1.0
	for house: String in all:
		_add_house(house)
	var model: Node3D = models[0].instantiate()
	add_child(model)
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var parts := String(node.name).split("__")
		var house := parts[1].left(2)
		node.material_override = _material(parts[0], house, lights)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if parts[1].begins_with(house + "door"):
			doors[house].take(node)
		else:
			node.reparent(_rooms[house], false)
	model.free()
	_add_collision(models[1])
	_glow.light_color = Color(1.0, 0.45, 0.16)
	_glow.omni_range = 5.0
	_glow.omni_attenuation = 1.2
	add_child(_glow)
	_take_outside()
	_refresh()


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("hearth", 1.0)
	if is_inside_tree():
		get_tree().call_group("outside", "tell", "cityshop", false, 0.0)


func _add_house(house: String) -> void:
	var home: Dictionary = all[house]
	var hinge := Homes.spot(home.hinge)
	var door := Door.new(hinge, Homes.spot(home.other) - hinge, deg_to_rad(98), "%s 문 열기" % SIGNS[house])
	add_child(door)
	door.moved.connect(_refresh)
	doors[house] = door
	var room := Node3D.new()
	add_child(room)
	_rooms[house] = room
	_shown[house] = false
	var fire := HearthFire.new()
	fire.name = "Fire"
	fire.setup(Homes.spot(home.fire) + Vector3(0, -0.17, 0), 0.9, 0.0)
	for spot: Array in home.lamps + home.candles:
		fire.candles.append(Homes.spot(spot) + Vector3(0, -0.012, 0))
	room.add_child(fire)
	add_child(_make_sign(house))


## 벽에서 내민 쇠막대에 매단 널판. 앞뒤에 그림과 글씨가 있다(art/city/signs.py)
func _make_sign(house: String) -> Node3D:
	var home: Dictionary = all[house]
	var sign := Node3D.new()
	var side: float = home.door[0] + home.door[1] / 2.0 + HANG[house] * (home.door[1] / 2.0 + 0.42)
	sign.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(home.yaw)), at(house, 0.0, side, 2.78))
	var iron := HouseModel.material("shop_iron", "res://alley/textures/timber", {tint = Color(0.20, 0.19, 0.18), saturation = 0.1}, true)
	var wood := HouseModel.material("shop_sign", "res://alley/textures/plank", {tint = Color(0.45, 0.33, 0.24)}, true)
	var paint := HouseModel.material("shop_paint", "res://city/textures/signs", {}, true)
	var bar := func(middle: Vector3, size: Vector3, material: Material, turn := 0.0) -> void:
		var node := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		node.mesh = box
		node.material_override = material
		node.position = middle
		node.rotation.z = turn
		sign.add_child(node)
	bar.call(Vector3(0.52, 0, 0), Vector3(1.10, 0.028, 0.028), iron)
	bar.call(Vector3(0.22, -0.19, 0), Vector3(0.58, 0.020, 0.020), iron, 0.86)      # 막대를 받치는 버팀쇠
	bar.call(Vector3(0.0, -0.18, 0), Vector3(0.016, 0.50, 0.05), iron)
	var middle := Vector3(0.62, -0.12 - BOARD.y / 2.0, 0)
	for x: float in [-0.30, 0.30]:
		bar.call(Vector3(middle.x + x, -0.065, 0), Vector3(0.012, 0.13, 0.012), iron)
	bar.call(middle, BOARD, wood)
	var row := SIGNS.keys().find(house) / 3.0
	for face: float in [1.0, -1.0]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_normal(Vector3(0, 0, face))
			tool.set_uv(Vector2(corner.x, row + corner.y / 3.0))
			tool.add_vertex(Vector3((corner.x - 0.5) * BOARD.x * face, (0.5 - corner.y) * BOARD.y, face * (BOARD.z / 2.0 + 0.001)))
		tool.generate_tangents()
		var picture := MeshInstance3D.new()
		picture.mesh = tool.commit()
		picture.material_override = paint
		picture.position = middle
		picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign.add_child(picture)
	for mesh: GeometryInstance3D in sign.get_children():
		mesh.visibility_range_end = 60.0
	_boards.append(sign)
	return sign


## 문의 바깥 면과 유리창은 거리 모형에 들어 있다
func _take_outside() -> void:
	var street := get_parent().get_node("Static")
	for house: String in all:
		_outer[house] = []
		_lit[house] = 0.0
		for node: MeshInstance3D in street.find_children("*__%sdoor*" % house, "MeshInstance3D", true, false):
			node.material_override = node.material_override.duplicate()
			_outer[house].append(node.material_override)
			doors[house].take(node)
		for node: MeshInstance3D in street.find_children("glass__%s*" % BLOCKS[house], "MeshInstance3D", true, false):
			node.material_override = node.material_override.duplicate()
			_panes[house] = node.material_override


func _light_windows(delta: float) -> void:
	for house: String in _panes:
		var on: bool = Day.part < 2 and Day.night > 0.12 or Day.part == 2 and Day.through() < LATE[house] or Day.part == 3 and Day.night > 0.3 and Day.night < 0.8
		_lit[house] = move_toward(_lit[house], 1.0 if on else 0.0, delta * 0.8)
		_panes[house].set_shader_parameter("glow", lerpf(0.10, GLOW, _lit[house]))


func _process(delta: float) -> void:
	_time += delta
	_look += delta
	if _look > 0.25:
		_light_windows(_look)
		_look = 0.0
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var now := of(_player.global_position)
	if now != _where:
		_where = now
		_player.walk_on("wood" if now else "stone")
		if now:
			get_tree().call_group("notebook", "learn", "citydoor")
			_glow.position = Homes.spot(all[now].fire) + Vector3(0, 0.35, 0)
		_refresh()
	if _shown.values().has(true):
		var flicker := 1.0 + _noise.get_noise_1d(_time * 7.0) * 0.22 + _noise.get_noise_1d(_time * 1.3 + 90.0) * 0.18
		RenderingServer.global_shader_parameter_set("hearth", flicker)
		_glow.light_energy = 2.2 * flicker


## 그 집 안이 보이는 자리에 플레이어가 있는가
func is_seen(house: String) -> bool:
	return _shown.get(house, false)


## 플레이어가 문 닫힌 집 안에 있는가
func is_shut_in() -> bool:
	return _where != "" and doors[_where].openness <= 0.0


func _refresh() -> void:
	if not is_inside_tree():
		return
	for house: String in doors:
		var open: float = doors[house].openness
		for one: ShaderMaterial in _outer.get(house, []):
			one.set_shader_parameter("ajar", smoothstep(0.0, 0.6, open))
		_shown[house] = open > 0.0 or _where == house
		_rooms[house].visible = _shown[house]
		_rooms[house].get_node("Fire").listen(_shown[house])
	_glow.visible = _where != ""
	var shut := is_shut_in()
	for board in _boards:
		board.visible = not shut
	for path: String in ["Static", "Nature", "Crowd", "Air"]:
		var node := get_parent().get_node_or_null(path)
		if node != null:
			node.visible = not shut
	get_tree().call_group("outside", "tell", "cityshop", shut, 1.0 - doors[_where].openness if _where else 0.0)


func _material(key: String, house: String, lights: Array) -> ShaderMaterial:
	var id := key + "/" + house
	if _materials.has(id):
		return _materials[id]
	var home: Dictionary = all[house]
	var made := ShaderMaterial.new()
	_materials[id] = made
	match key:
		"ember", "lampglass":
			made.shader = load("res://bakery/shaders/%s.gdshader" % key)
			return made
		"glass":
			made.shader = load("res://bakery/shaders/pane.gdshader")
			made.set_shader_parameter("facing", deg_to_rad(home.yaw))
			made.set_shader_parameter("base", home.floor)
			made.set_shader_parameter("beyond", Vector3(0.62, 0.54, 0.43))      # 건너편 집들의 돌벽
			return made
	made.shader = load("res://bakery/shaders/room.gdshader")
	var look: Array = LOOKS.get(key, Inn.SURFACES.get(key, [key, {}]))
	var texture: String = look[0]
	if texture == key:
		for folder: String in ["res://bakery/textures/", "res://inn/textures/", "res://alley/textures/", "res://city/textures/", "res://kitchen/textures/", "res://market/textures/"]:
			if ResourceLoader.exists(folder + key + ".webp"):
				texture = folder + key
				break
	made.set_shader_parameter("albedo_tex", load(texture + ".webp"))
	var detail := texture + "_n.webp"
	made.set_shader_parameter("detail_tex", load(detail if ResourceLoader.exists(detail) else texture + "_normal.webp"))
	for i in TIMES.size():
		made.set_shader_parameter(TIMES[i], lights[i])
	made.set_shader_parameter("window_a", Homes.spot(home.windows[0]))
	made.set_shader_parameter("window_b", Homes.spot(home.windows[-1]))
	made.set_shader_parameter("lantern", Homes.spot(home.lamps[0]))
	made.set_shader_parameter("mouth", Homes.spot(home.fire))
	Decor.apply(made, look[1])
	return made


func _add_collision(scene: PackedScene) -> void:
	var model: Node3D = scene.instantiate()
	var shape: ConcavePolygonShape3D = model.find_children("*", "MeshInstance3D", true, false)[0].mesh.create_trimesh_shape()
	shape.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collider)
	add_child(body)
	model.free()
