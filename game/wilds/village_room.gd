class_name VillageRoom
extends Node3D
## 넓은 땅에서 들어갈 수 있는 곳들: 호숫가 마을의 그물 주막, 포도 언덕 마을의 포도주 저장고, 옛 무덤 굴, 물에 잠긴 동굴, 북쪽 산지의 광부 밥집, 치즈 굽는 집, 버려진 은광.
## 문을 열면 화면이 잠깐 어두워지는 사이에 옮겨 간다. 모형과 구운 빛은 art/southrooms와 art/northrooms가 만든다. 땅과 겹치지 않게 하늘 높은 곳(origin)에 놓는다.
## 도면은 문의 가운데 바닥에서 x가 동쪽, y가 안쪽이라 방 안의 자리는 (x, 높이, -y)다. 여러 방을 한꺼번에 묻는 일은 Indoors가 한다.

const FETCH := 32.0              ## 문에 이만큼 가까워지면 미리 읽어 둔다
const FADE := 0.4
const PARTS := ["models/hall.glb", "models/collision.glb", "textures/lightmap.res", "textures/nightmap.res", "textures/daymap.res", "textures/firemap.res"]
const TIMES := ["lightmap", "nightmap", "daymap", "firemap"]

## 방마다: origin 놓는 곳, set과 piece 문이 달린 집(WildPlaces.LAID), door와 step 그 집에서 잰 문과 나와 서는 곳, open과 out 단추의 글,
## foot 발소리, wall 바깥 소리를 막는 정도, look 들어가서 보는 곳, host 이 사람들이 모두 떠나면 문이 잠긴다, calm 싸움이 없는 곳
const ROOMS := {
	"lakehall": {origin = Vector3(767, 150, 634), set = "lakeside", piece = "lakehigh", door = Vector2(0.4, 3.1), step = Vector2(0.4, 5.9), high = 1.7, open = "그물 주막 문 열기", out = "밖으로 나가기", foot = "wood", wall = 0.86, look = Vector3(-1.4, 5.0, 1.5), host = ["mathilde"], calm = true},
	"cellar": {origin = Vector3(1506, 150, 725), set = "vinehill", piece = "press", door = Vector2(0, 4.3), step = Vector2(0, 6.3), high = 1.2, open = "포도주 저장고로 내려가기", out = "위로 올라가기", foot = "stone", wall = 0.95, look = Vector3(0, 9, 1.4), host = ["richard"], calm = true},
	"tomb": {origin = Vector3(1932, 150, 941), set = "tomb", piece = "barrow", door = Vector2(0, -1.6), step = Vector2(0, 2.2), high = 1.2, open = "무덤 안으로 들어가기", out = "밖으로 나가기", foot = "stone", wall = 0.96, look = Vector3(0, 9, 1.4)},
	"cave": {origin = Vector3(330, 150, 959), set = "flooded", piece = "cave", door = Vector2(0, -1.4), step = Vector2(0, 3.4), high = 1.2, open = "굴 안으로 들어가기", out = "밖으로 나가기", foot = "stone", wall = 0.90, look = Vector3(0.7, 8, 1.2)},
	"minehall": {origin = Vector3(449, 150, -1116), set = "minetown", piece = "minehigh", door = Vector2(0.9, 3.2), step = Vector2(0.9, 5.4), high = 1.7, open = "광부 밥집 문 열기", out = "밖으로 나가기", foot = "stone", wall = 0.92, look = Vector3(-0.8, 5.0, 1.4), host = ["johanna"], calm = true},
	"dairy": {origin = Vector3(1617, 150, -1161), set = "alpvillage", piece = "chalethigh", door = Vector2(0.7, 4.4), step = Vector2(0.7, 8.4), high = 1.9, open = "치즈 굽는 집 문 열기", out = "밖으로 나가기", foot = "wood", wall = 0.88, look = Vector3(0.2, 6.0, 1.4), host = ["odilia"], calm = true},
	"silvermine": {origin = Vector3(290, 150, -1337), set = "silver", piece = "adit", door = Vector2(0, -2.0), step = Vector2(0, 3.0), high = 1.2, open = "은광 안으로 들어가기", out = "밖으로 나가기", foot = "stone", wall = 0.96, look = Vector3(-0.3, 7, 1.2)},
}
const DENS := ["tomb", "cave", "silvermine"]      ## 사람이 살지 않는 굴. 몬스터가 있고 물방울이 떨어진다
const LOOKS := {
	"jar": ["res://home/textures/glaze", {tint = Color(0.62, 0.46, 0.34)}],
	"rock": ["res://alley/textures/rock", {tint = Color(0.80, 0.74, 0.66), saturation = 0.6, shine = 1.2}],
	"cheese": ["res://alley/textures/plaster", {tint = Color(1.12, 1.04, 0.90), shine = 1.4}],
	"copper": ["res://alley/textures/clay", {tint = Color(1.0, 0.46, 0.27), saturation = 0.5, metal = 0.8, roughness_scale = 0.5}],
}

static var here: VillageRoom
static var within := ""          ## 플레이어가 들어가 있는 방. 바깥이면 빈 글
static var moving := false
static var _plans := {}

var hall: Node3D                 ## 불러온 안. 없으면 null
var _built := ""                 # 불러온 방의 이름
var _asked := ""                 # 뒤에서 읽고 있는 방
var _materials := {}
var _fire: HearthFire
var _glow := OmniLight3D.new()
var _dark := ColorRect.new()
var _time := 0.0
var _noise := FastNoiseLite.new()
var _player: Node3D
var _creak := AudioStreamPlayer.new()
var _drip := AudioStreamPlayer.new()
var _air := AudioStreamPlayer.new()       # 굴 안을 도는 바람
var _drip_in := 3.0


static func plan_of(room: String) -> Dictionary:
	if not _plans.has(room):
		_plans[room] = JSON.parse_string(FileAccess.get_file_as_string("res://%s/hall.json" % room))
	return _plans[room]


## 그 자리가 든 방
static func of(at: Vector3) -> String:
	if at.y < 120.0:
		return ""
	for room: String in ROOMS:
		var o: Vector3 = ROOMS[room].origin
		var box: Array = plan_of(room).box
		if absf(at.y - o.y - 2.0) < 8.0 and at.x > o.x + box[0] - 2.0 and at.x < o.x + box[1] + 2.0 and at.z < o.z + 2.0 and at.z > o.z - box[2] - 3.0:
			return room
	return ""


## 문이 달린 집에서 잰 자리를 땅의 자리로
static func _by_house(room: String, at: Vector2) -> Vector2:
	var one: Dictionary = ROOMS[room]
	if not WildPlaces.LAID.has(one.set):
		return Vector2(one.origin.x, one.origin.z)
	for laid: Array in WildPlaces.LAID[one.set][1]:
		if laid[0] == one.piece:
			return laid[1] + at.rotated(-laid[2])
	return WildPlaces.LAID[one.set][0]


static func door(room: String) -> Vector2:
	return _by_house(room, ROOMS[room].door)


## 문 앞의 땅
static func step(room: String) -> Vector3:
	var at := _by_house(room, ROOMS[room].step)
	return Wilds.on(at.x, at.y, 0.05)


func _ready() -> void:
	here = self
	within = ""
	moving = false
	name = "VillageRoom"
	_noise.frequency = 1.0
	var layer := CanvasLayer.new()
	layer.layer = 30
	_dark.color = Color(0, 0, 0, 0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.visible = false
	layer.add_child(_dark)
	add_child(layer)
	add_child(_creak)
	add_child(_drip)
	_drip.volume_db = -9.0
	add_child(_air)
	_air.volume_db = -12.0
	for room: String in ROOMS:
		var at := door(room)
		var front := Spot.new(Wilds.on(at.x, at.y, ROOMS[room].high), 3.0, func() -> String: return "" if Indoors.now() or moving or _player == null or _player.riding.is_on() else ROOMS[room].open)
		front.used.connect(enter.bind(room))
		add_child(front)
		var back := Spot.new(Indoors.spot(room, 0, 0.0, 1.3), 2.3, func() -> String: return ROOMS[room].out if within == room and not moving else "")
		back.used.connect(leave)
		add_child(back)


func _exit_tree() -> void:
	if here == self:
		here = null
		within = ""
		moving = false
	if _asked:
		for part: String in PARTS:
			ResourceLoader.load_threaded_get("res://%s/%s" % [_asked, part])


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	if within:
		_time += delta
		var flicker := 1.0 + _noise.get_noise_1d(_time * 7.0) * 0.20 + _noise.get_noise_1d(_time * 1.3 + 90.0) * 0.16
		RenderingServer.global_shader_parameter_set("hearth", flicker)
		_glow.light_energy = 1.7 * flicker
		if within in DENS:
			_drip_in -= delta
			if _drip_in < 0.0:
				_drip_in = randf_range(1.2, 5.0) if within != "tomb" else randf_range(6.0, 16.0)
				_drip.stream = load("res://wilds/sounds/drip_%d.ogg" % randi_range(1, 3))
				_drip.pitch_scale = randf_range(0.75, 1.15)
				_drip.play()
		if of(_player.global_position) != within and not moving:      # 끌려가거나 쓰러져 다른 곳에 서 있다
			_set_within("")
			_drop()
	elif _asked == "" and hall == null and _player.global_position.y < 110.0:
		for room: String in ROOMS:
			if Vector2(_player.global_position.x, _player.global_position.z).distance_to(door(room)) < FETCH:
				_ask(room)
				return


func _ask(room: String) -> void:
	_asked = room
	for part: String in PARTS:
		ResourceLoader.load_threaded_request("res://%s/%s" % [room, part])


# ---------------------------------------------------------------- 드나들기
func enter(room: String) -> void:
	var hosts: Array = ROOMS[room].get("host", [])
	if not hosts.is_empty() and not hosts.any(func(who: String) -> bool: return Village.is_alive(who)):
		get_tree().call_group("notice", "tell", "문이 안에서 잠겨 있다. 이제 열어 줄 사람이 없다.")
		return
	await _step_through(room in DENS, func() -> void:
		if hall == null:
			_build(room)
		_set_within(room)
		var look: Vector3 = ROOMS[room].look
		put_player(Indoors.spot(room, 0, 0.9), Indoors.spot(room, look.x, look.y, look.z)))


func leave() -> void:
	if within == "":
		return
	var room := within
	await _step_through(room in DENS, func() -> void:
		_set_within("")
		var at := step(room)
		var from := door(room)
		var out := (at - Vector3(from.x, at.y, from.y)).normalized()
		put_player(at, at + out * 8.0 + Vector3(0, 1.4, 0))
		_drop())


## 화면을 어둡게 하고 옮긴 다음 다시 밝힌다
func _step_through(quiet: bool, then: Callable) -> void:
	if moving or Village.locking:
		return
	moving = true
	Memory.risky = true
	_dark.visible = true
	if not quiet:
		_creak.stream = load("res://bakery/sounds/door_open.ogg")
		_creak.play()
	var fall := create_tween()
	fall.tween_property(_dark, "color:a", 1.0, FADE)
	await fall.finished
	then.call()
	for i in 10:                     # 안의 사람들이 자리를 잡을 때까지 가려 둔다
		await get_tree().process_frame
	var wake := create_tween()
	wake.tween_property(_dark, "color:a", 0.0, FADE)
	await wake.finished
	_dark.visible = false
	Memory.risky = false
	moving = false


## 다친 몸은 그대로 두고 자리만 옮긴다
func put_player(at: Vector3, look: Vector3) -> void:
	var health: float = _player.wounds.health
	_player.release(at, look)
	if of(at) != "":                 # 천장이 낮은 굴에서는 눈높이 아래에서 바닥을 찾는다
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.4, 0), at - Vector3(0, 3, 0), 0xffffffff, [_player.get_rid()]))
		_player.global_position = (hit.position if hit else at) + Vector3(0, 0.05, 0)
	_player.wounds.health = health


func _set_within(room: String) -> void:
	within = room
	var on := room != ""
	hall.visible = on
	hall.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED
	_fire.listen(on)
	_air.stop()
	if room in DENS:
		_air.stream = load("res://ruin/sounds/cave.ogg")
		_air.play()
	if on:
		_player.walk_on(ROOMS[room].foot)
	else:
		RenderingServer.global_shader_parameter_set("hearth", 1.0)
	get_tree().call_group("outside", "tell", "villageroom", on, ROOMS[room].wall if on else 0.0)


# ---------------------------------------------------------------- 짓기
func _build(room: String) -> void:
	if _asked and _asked != room:    # 다른 방을 읽던 중이면 버린다
		for part: String in PARTS:
			ResourceLoader.load_threaded_get("res://%s/%s" % [_asked, part])
		_asked = ""
	var parts := []
	for part: String in PARTS:
		var path := "res://%s/%s" % [room, part]
		parts.append(ResourceLoader.load_threaded_get(path) if _asked else load(path))
	_asked = ""
	_built = room
	var plan := plan_of(room)
	hall = Node3D.new()
	hall.name = "Hall"
	hall.position = ROOMS[room].origin
	add_child(hall)
	var model: Node3D = parts[0].instantiate()
	hall.add_child(model)
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		node.material_override = _material(String(node.name).get_slice("__", 0), parts.slice(2))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shut(model)
	var walls: Node = parts[1].instantiate()
	var shape: ConcavePolygonShape3D = walls.find_children("*", "MeshInstance3D", true, false)[0].mesh.create_trimesh_shape()
	shape.backface_collision = true
	walls.free()
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collider)
	hall.add_child(body)
	_fire = HearthFire.new()
	_fire.name = "Fire"
	_fire.only_candles = plan.fire.is_empty()
	if not plan.fire.is_empty():
		_fire.setup(_at(plan.fire) + Vector3(0, -0.04, 0), 1.0, 0.0)
	for one: Array in plan.candles + plan.lamps:
		_fire.candles.append(_at(one) + Vector3(0, -0.012, 0))
	hall.add_child(_fire)
	if _glow.get_parent() != null:
		_glow.get_parent().remove_child(_glow)
	_glow.visible = not plan.fire.is_empty()
	if _glow.visible:
		_glow.light_color = Color(1.0, 0.45, 0.16)
		_glow.omni_range = 5.0
		_glow.omni_attenuation = 1.2
		_glow.position = _at(plan.fire) + Vector3(0.8, 0.45, 0)
	hall.add_child(_glow)
	if room in ["tomb", "cave"]:
		_beam(_at(plan.windows[0]), 1.2 if room == "tomb" else 3.2, 4.4 if room == "tomb" else 9.0)


## 천장의 구멍에서 내려오는 빛줄기
## 돌 사이의 실금으로 바깥 하늘이 새지 않게 방 전체를 어두운 상자로 싼다
func _shut(model: Node3D) -> void:
	var all := AABB(Vector3(0, 1, -1), Vector3.ZERO)
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		all = all.merge(node.transform * node.get_aabb())
	all = all.grow(0.4)
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.albedo_color = Color(0.012, 0.010, 0.008)
	skin.disable_fog = true
	var box := BoxMesh.new()
	box.size = all.size
	box.flip_faces = true
	box.material = skin
	var shell := MeshInstance3D.new()
	shell.mesh = box
	shell.position = all.get_center()
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall.add_child(shell)


func _beam(top: Vector3, wide: float, long: float) -> void:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var way := Vector3.RIGHT.rotated(Vector3.UP, PI * i / 5.0) * wide * 0.5
		var points := [top - way, top + way, top + way * 1.5 + Vector3.DOWN * long, top - way * 1.5 + Vector3.DOWN * long]
		var at := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			made.set_uv(at[k])
			made.add_vertex(points[k])
	var node := MeshInstance3D.new()
	node.mesh = made.commit()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://wilds/shaders/beam.gdshader")
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall.add_child(node)


func _drop() -> void:
	if hall == null:
		return
	hall.remove_child(_glow)
	hall.queue_free()
	hall = null
	_built = ""
	_materials.clear()


static func _at(one: Array) -> Vector3:
	return Vector3(one[0], one[1], one[2])


func _material(key: String, lights: Array) -> ShaderMaterial:
	if _materials.has(key):
		return _materials[key]
	var origin: Vector3 = ROOMS[_built].origin
	var plan := plan_of(_built)
	var made := ShaderMaterial.new()
	_materials[key] = made
	if key.begins_with("glass"):
		made.shader = load("res://bakery/shaders/pane.gdshader")
		made.set_shader_parameter("facing", PI / 2 if key == "glassn" else 0.0)
		made.set_shader_parameter("base", origin.y)
		made.set_shader_parameter("beyond", Vector3(0.62, 0.62, 0.56))
		return made
	if key == "pool":
		made.shader = load("res://wilds/shaders/cavepool.gdshader")
		made.set_shader_parameter("hole", origin + _at(plan.windows[0]))
		return made
	if key in ["ember", "lampglass"]:
		made.shader = load("res://bakery/shaders/%s.gdshader" % key)
		return made
	made.shader = load("res://wilds/shaders/cavewall.gdshader" if _built == "cave" and key == "rock" else "res://bakery/shaders/room.gdshader")
	var look: Array = LOOKS[key] if LOOKS.has(key) else Inn.SURFACES.get(key, Castle.LOOKS.get(key, [key, {}]))
	var texture: String = look[0]
	if texture == key:
		for folder: String in RoadInn.FOLDERS:
			if ResourceLoader.exists(folder + key + ".webp"):
				texture = folder + key
				break
	made.set_shader_parameter("albedo_tex", load(texture + ".webp"))
	var detail := texture + "_n.webp"
	made.set_shader_parameter("detail_tex", load(detail if ResourceLoader.exists(detail) else texture + "_normal.webp"))
	for i in TIMES.size():
		made.set_shader_parameter(TIMES[i], lights[i])
	var windows: Array = plan.windows
	made.set_shader_parameter("window_a", origin + _at(windows[0]))
	made.set_shader_parameter("window_b", origin + _at(windows[mini(3, windows.size() - 1)]))
	made.set_shader_parameter("lantern", origin + _at((plan.lamps + plan.candles)[0]))
	made.set_shader_parameter("mouth", origin + (_at(plan.fire) if not plan.fire.is_empty() else Vector3(0, -9, 0)))
	Decor.apply(made, look[1])
	return made
