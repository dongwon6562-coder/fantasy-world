class_name Lower
extends Node3D
## 아랫마을: 광장 동쪽 널문 밖의 집들과 대장간과 밭. 바깥은 alley.gd가 골목과 같은 방법으로 꾸미고, 여기서는 집 안과 불을 맡는다.
## 문이 닫힌 집의 안은 그리지 않고, 문을 닫고 들어앉으면 바깥을 쉬게 한다.

const HERE := "res://lower/"
## 집마다 사는 사람과 불을 켜고 끄는 때의 차이
const HOUSEHOLDS := {"n1": [["fritz", "hilda"], -0.16], "s1": [["jan", "klara"], 0.04], "n2": [["hagen", "ida"], 0.0], "n3": [["valter", "elsa", "kaspar"], -0.05], "s2": [["greta", "bea"], 0.16], "s3": [["sophie", "luka"], 0.10]}
const GLOW := 1.25               ## 불을 켠 창의 밝기
const FORGE := Vector3(40.12, 0.40, 18.21)       ## 화로의 숯불(art/lower의 plan.json)

## 아랫마을 들판의 끝: [가운데, 크기]
const LIMITS := [[Vector3(55, 6, -11.0), Vector3(76, 24, 1)], [Vector3(86.5, 6, 11.5), Vector3(1, 24, 46)], [Vector3(86.5, 6, 53.5), Vector3(1, 24, 13)], [Vector3(20, 6, 59.5), Vector3(12, 24, 1)], [Vector3(68, 6, 59.5), Vector3(44, 24, 1)]]

var doors := {}                  # 집: 문
var _rooms := {}                 # 집: 그 안의 것들
var _shown := {}
var _outer := {}                 # 집: 문 바깥 면의 재질
var _materials := {}
var _panes := {}                 # 집: 유리창의 재질
var _lit := {}                   # 집: 창이 밝은 정도
var _look := 0.0
var _where := ""
var _time := 0.0
var _noise := FastNoiseLite.new()
var _glow := OmniLight3D.new()
var _forge := OmniLight3D.new()
var _forge_fire := HearthFire.new()
var _fanned := 0.0               # 풀무가 보낸 바람
var _player: Node3D              # 이 마을보다 늦게 들어온다


func _ready() -> void:
	add_to_group("lower")
	_noise.frequency = 1.0
	for name: String in Homes.all:
		_add_home(name)
	var model: Node3D = load(HERE + "models/rooms.glb").instantiate()
	add_child(model)
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var parts := String(node.name).split("__")
		var name := parts[1].left(2)
		node.material_override = _material(parts[0], name)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if parts[1].begins_with(name + "door"):
			doors[name].take(node)
		else:
			node.reparent(_rooms[name], false)
	_add_collision()
	_glow.light_color = Color(1.0, 0.45, 0.16)
	_glow.omni_range = 5.0
	_glow.omni_attenuation = 1.2
	add_child(_glow)
	_forge_fire.setup(FORGE + Vector3(0, -0.02, 0), 0.8, 9.0)
	add_child(_forge_fire)
	_forge.position = FORGE + Vector3(0.15, 0.45, 0.35)
	_forge.light_color = Color(1.0, 0.42, 0.13)
	_forge.omni_range = 4.0
	_forge.omni_attenuation = 1.1
	_forge.distance_fade_enabled = true
	_forge.distance_fade_begin = 24.0
	_forge.distance_fade_length = 6.0
	add_child(_forge)
	add_child(Forge.new())
	get_parent().ready.connect(_take_outer_doors)
	_refresh()


func _add_home(name: String) -> void:
	var home: Dictionary = Homes.all[name]
	var hinge := Homes.spot(home.hinge)
	var door := Door.new(hinge, Homes.spot(home.other) - hinge, deg_to_rad(98))
	add_child(door)
	door.moved.connect(_refresh)
	doors[name] = door
	var room := Node3D.new()
	add_child(room)
	_rooms[name] = room
	_shown[name] = false
	var fire := HearthFire.new()
	fire.name = "Fire"
	fire.setup(Homes.spot(home.fire) + Vector3(0, -0.17, 0), 0.9, 0.0)
	for at: Array in home.lamps + home.candles:
		fire.candles.append(Homes.spot(at) + Vector3(0, -0.012, 0))
	room.add_child(fire)


## 문의 바깥 면은 바깥 모형에 들어 있다. 재질을 다 입힌 다음에 떼어 와 함께 돌게 한다
func _take_outer_doors() -> void:
	for name: String in HOUSEHOLDS:
		_lit[name] = 0.0
		var pane: ShaderMaterial
		for node: MeshInstance3D in $Static.find_children("glass__%s*" % name, "MeshInstance3D", true, false):
			if pane == null:
				pane = node.material_override.duplicate()
			node.material_override = pane
		if pane != null:
			_panes[name] = pane
	_light_windows(100.0)
	for name: String in doors:
		_outer[name] = []
		for node: MeshInstance3D in $Static.find_children("*__%sdoor*" % name, "MeshInstance3D", true, false):
			node.material_override = node.material_override.duplicate()
			_outer[name].append(node.material_override)
			doors[name].take(node)
	_refresh()


## 저녁이면 집집마다 조금씩 다른 때에 불을 켜고, 밤이 깊으면 끈다. 아무도 없는 집은 어둡다
func _light_windows(delta: float) -> void:
	for name: String in _panes:
		var late: float = HOUSEHOLDS[name][1]
		var home := HOUSEHOLDS[name][0].any(func(who: String) -> bool: return Village.is_alive(who)) as bool
		var on := Day.part < 2 and Day.night > 0.12 + late * 0.5 or Day.part == 2 and Day.through() < ResidentErrand.BEDTIME + late or Day.part == 3 and Day.night < 0.8 + late and Day.night > 0.25
		_lit[name] = move_toward(_lit[name], 1.0 if on and home else 0.0, delta * 0.8)
		_panes[name].set_shader_parameter("glow", lerpf(0.10, GLOW, _lit[name]))


func _process(delta: float) -> void:
	_time += delta
	_look += delta
	if _look > 0.25:
		_light_windows(_look)
		_look = 0.0
	var flicker := 1.0 + _noise.get_noise_1d(_time * 7.0) * 0.22 + _noise.get_noise_1d(_time * 1.3 + 90.0) * 0.18
	_fanned = move_toward(_fanned, 0.0, delta * 0.8)
	_forge.light_energy = lerpf(2.6, 1.0, Day.light) * flicker * (1.0 + 1.3 * _fanned)      # 환한 낮에는 불빛이 벽을 물들이지 못한다
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var now := Homes.of(_player.global_position)
	if now != _where:
		var was := _where
		_where = now
		if was != "" or now != "":
			_player.walk_on("wood" if now else "stone")
		if now:
			_glow.position = Homes.spot(Homes.all[now.right(2)].fire) + Vector3(0, 0.35, 0)
		_refresh()
	if _where or _shown.values().has(true):
		RenderingServer.global_shader_parameter_set("hearth", flicker)
		_glow.light_energy = 2.2 * flicker


## 그 집 안이 보이는 자리에 플레이어가 있는가
func is_seen(where: String) -> bool:
	return _shown.get(where.right(2), false)


## 집과 밭을 그릴지, 땅만이라도 그릴지. 옛 들판을 도려낸 자리라 땅은 멀리서도 있어야 한다
func show_outside(town: bool, ground: bool) -> void:
	$Nature.visible = town
	for node: Node3D in $Static.get_children():
		node.visible = ground if node.name.begins_with("soil") else town
	_forge.visible = town
	_forge_fire.visible = town
	_forge_fire.listen(town)


## 플레이어가 문 닫힌 집 안에 있는가
func is_shut_in() -> bool:
	return _where != "" and doors[_where.right(2)].openness <= 0.0


func _refresh() -> void:
	for name: String in doors:
		var open: float = doors[name].openness
		for material: ShaderMaterial in _outer.get(name, []):
			material.set_shader_parameter("ajar", smoothstep(0.0, 0.6, open))
		_shown[name] = open > 0.0 or _where == "home_" + name
		_rooms[name].visible = _shown[name]
		_rooms[name].get_node("Fire").listen(_shown[name])
	_glow.visible = _where != ""
	var wall: float = 1.0 - doors[_where.right(2)].openness if _where else 0.0
	get_tree().call_group("outside", "tell", "lower", is_shut_in(), wall)


func _material(key: String, name: String) -> ShaderMaterial:
	var id := key + "/" + name
	if not _materials.has(id):
		_materials[id] = _make_material(key, name)
	return _materials[id]


func _make_material(key: String, name: String) -> ShaderMaterial:
	var home: Dictionary = Homes.all[name]
	var material := ShaderMaterial.new()
	match key:
		"ember", "lampglass":
			material.shader = load("res://bakery/shaders/%s.gdshader" % key)
			return material
		"glass":
			material.shader = load("res://bakery/shaders/pane.gdshader")
			material.set_shader_parameter("facing", deg_to_rad(home.yaw))
			return material
	material.shader = load("res://bakery/shaders/room.gdshader")
	var values := {}
	var texture := key
	if Inn.SURFACES.has(key):
		texture = Inn.SURFACES[key][0]
		values = Inn.SURFACES[key][1]
	else:
		for folder: String in ["res://bakery/textures/", "res://inn/textures/", "res://alley/textures/"]:
			if ResourceLoader.exists(folder + key + ".webp"):
				texture = folder + key
				break
	material.set_shader_parameter("albedo_tex", load(texture + ".webp"))
	var detail := texture + "_n.webp"
	material.set_shader_parameter("detail_tex", load(detail if ResourceLoader.exists(detail) else texture + "_normal.webp"))
	for time: String in ["lightmap", "nightmap", "daymap", "firemap"]:
		material.set_shader_parameter(time, load(HERE + "home/textures/%s.res" % time))
	material.set_shader_parameter("window_a", Homes.spot(home.windows[0]))
	material.set_shader_parameter("window_b", Homes.spot(home.windows[1]))
	material.set_shader_parameter("lantern", Homes.spot(home.lamps[0]))
	material.set_shader_parameter("mouth", Homes.spot(home.fire))
	for one: String in values:
		var value: Variant = values[one]
		material.set_shader_parameter(one, Vector3(value.r, value.g, value.b) if value is Color else value)
	return material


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
	for side: Array in LIMITS:       # 땅이 끝나는 언덕 너머로는 나가지 못한다
		var wall := CollisionShape3D.new()
		wall.shape = BoxShape3D.new()
		wall.shape.size = side[1]
		wall.position = side[0]
		body.add_child(wall)


## 풀무를 당기면 숯불이 환해진다
func fan(much: float) -> void:
	_fanned = maxf(_fanned, much)
