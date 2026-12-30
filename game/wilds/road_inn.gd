class_name RoadInn
extends Node3D
## 왕의 길가 여관의 안. 문을 열고 들어가면 화면이 잠깐 어두워지는 사이에 옮겨 간다. 모형과 구운 빛은 art/roadinn이 만든다.
## 땅 위의 여관과 겹치지 않게 하늘 높은 곳(ORIGIN)에 놓는다. 도면은 문의 가운데 바닥에서 x가 동쪽, y가 안쪽이라 이 마디 안의 자리는 (x, 높이, -y)다.

const FOLDER := "res://roadinn/"
const ORIGIN := Vector3(1482.0, 140.0, -221.0)
const DOOR := Vector2(1481.6, -216.85)     ## 땅 위의 문
const STEP := Vector2(1481.6, -215.3)      ## 문을 나와 서는 곳
const FETCH := 30.0              ## 문에 이만큼 가까워지면 미리 읽어 둔다
const FADE := 0.4
const BED := [Vector2(5.45, 5.6), Vector2(4.75, 6.6)]      ## 객실의 침대 곁과 머리맡
const PARTS := ["models/hall.glb", "models/collision.glb", "textures/lightmap.res", "textures/nightmap.res", "textures/daymap.res", "textures/firemap.res"]
const TIMES := ["lightmap", "nightmap", "daymap", "firemap"]
const FOLDERS := ["res://roadinn/textures/", "res://bakery/textures/", "res://inn/textures/", "res://alley/textures/", "res://city/textures/", "res://kitchen/textures/", "res://market/textures/", "res://castle/textures/", "res://tavern/textures/"]

const LOOKS := {"jar": ["res://home/textures/glaze", {tint = Color(0.62, 0.46, 0.34)}]}

static var here: RoadInn
static var within := false       ## 플레이어가 여관 안에 있다
static var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "hall.json"))

var hall: Node3D                 ## 불러온 안. 없으면 null
var _asked := false
var _materials := {}
var _fire: HearthFire
var _glow := OmniLight3D.new()
var _dark := ColorRect.new()
var _moving := false
var _time := 0.0
var _noise := FastNoiseLite.new()
var _player: Node3D
var _creak := AudioStreamPlayer.new()


## 그 자리가 여관 안인가
static func is_inside(at: Vector3) -> bool:
	return absf(at.y - ORIGIN.y - 1.5) < 6.0 and absf(at.x - ORIGIN.x) < 14.0 and absf(at.z - ORIGIN.z + 3.6) < 10.0


## 도면의 자리를 세상의 자리로
static func spot(x: float, y: float, z := 0.0) -> Vector3:
	return ORIGIN + Vector3(x, z, -y)


static func flat(at: Vector3) -> Vector2:
	return Vector2(at.x - ORIGIN.x, ORIGIN.z - at.z)


## 문 앞의 땅
static func step() -> Vector3:
	return Wilds.on(STEP.x, STEP.y, 0.05)


func _ready() -> void:
	here = self
	within = false
	name = "RoadInn"
	_noise.frequency = 1.0
	var layer := CanvasLayer.new()
	layer.layer = 30
	_dark.color = Color(0, 0, 0, 0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.visible = false
	layer.add_child(_dark)
	add_child(layer)
	add_child(_creak)
	var door := Spot.new(Wilds.on(DOOR.x, DOOR.y, 1.2), 2.6, func() -> String: return "" if within or _moving or _player == null or _player.riding.is_on() else "여관 문 열기")
	door.used.connect(enter)
	add_child(door)
	var back := Spot.new(spot(0, -0.1, 1.3), 2.3, func() -> String: return "밖으로 나가기" if within and not _moving else "")
	back.used.connect(leave)
	add_child(back)


func _exit_tree() -> void:
	if here == self:
		here = null
		within = false
	if _asked:
		for part: String in PARTS:
			ResourceLoader.load_threaded_get(FOLDER + part)


func is_moving() -> bool:
	return _moving


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	if within:
		_time += delta
		var flicker := 1.0 + _noise.get_noise_1d(_time * 7.0) * 0.20 + _noise.get_noise_1d(_time * 1.3 + 90.0) * 0.16
		RenderingServer.global_shader_parameter_set("hearth", flicker)
		_glow.light_energy = 1.7 * flicker
		if not is_inside(_player.global_position) and not _moving:      # 종탑에 갇히거나 도시로 끌려가 다른 곳에 서 있다
			_set_within(false)
			_drop()
	elif not _asked and hall == null and Vector2(_player.global_position.x, _player.global_position.z).distance_to(STEP) < FETCH and _player.global_position.y < ORIGIN.y - 40.0:
		_asked = true
		for part: String in PARTS:
			ResourceLoader.load_threaded_request(FOLDER + part)


# ---------------------------------------------------------------- 드나들기
func enter() -> void:
	if not Village.is_well("dorothea") and not Village.is_well("vinzenz"):
		get_tree().call_group("notice", "tell", "문이 안에서 잠겨 있다. 이제 열어 줄 사람이 없다.")
		return
	await _step_through(func() -> void:
		if hall == null:
			_build()
		_set_within(true)
		put_player(spot(0, 0.75), spot(-1.2, 5.5, 1.5)))


func leave() -> void:
	if not within:
		return
	await _step_through(func() -> void:
		_set_within(false)
		put_player(step(), step() + Vector3(0.4, 1.4, 8.0))
		_drop())


## 화면을 어둡게 하고 옮긴 다음 다시 밝힌다
func _step_through(then: Callable) -> void:
	if _moving or Village.locking:
		return
	_moving = true
	Memory.risky = true
	_dark.visible = true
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
	_moving = false


## 다친 몸은 그대로 두고 자리만 옮긴다
func put_player(at: Vector3, look: Vector3) -> void:
	var health: float = _player.wounds.health
	_player.release(at, look)
	_player.wounds.health = health


func _set_within(on: bool) -> void:
	within = on
	hall.visible = on
	hall.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED
	_fire.listen(on)
	_glow.visible = on
	if on:
		_player.walk_on("wood")
	else:
		RenderingServer.global_shader_parameter_set("hearth", 1.0)
	get_tree().call_group("outside", "tell", "roadinn", on, 0.86 if on else 0.0)


# ---------------------------------------------------------------- 짓기
func _build() -> void:
	var parts := []
	for part: String in PARTS:
		parts.append(ResourceLoader.load_threaded_get(FOLDER + part) if _asked else load(FOLDER + part))
	_asked = false
	hall = Node3D.new()
	hall.name = "Hall"
	hall.position = ORIGIN
	add_child(hall)
	var model: Node3D = parts[0].instantiate()
	hall.add_child(model)
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		node.material_override = _material(String(node.name).get_slice("__", 0), parts.slice(2))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	_fire.setup(_at(plan.fire) + Vector3(0, -0.04, 0), 1.0, 0.0)
	for one: Array in plan.candles + plan.lamps:
		_fire.candles.append(_at(one) + Vector3(0, -0.012, 0))
	hall.add_child(_fire)
	_glow.light_color = Color(1.0, 0.45, 0.16)
	_glow.omni_range = 5.0
	_glow.omni_attenuation = 1.2
	_glow.position = _at(plan.fire) + Vector3(0.8, 0.45, 0)
	if _glow.get_parent() != null:
		_glow.get_parent().remove_child(_glow)
	hall.add_child(_glow)


func _drop() -> void:
	if hall == null:
		return
	hall.remove_child(_glow)
	hall.queue_free()
	hall = null
	_materials.clear()


static func _at(one: Array) -> Vector3:
	return Vector3(one[0], one[1], one[2])


func _material(key: String, lights: Array) -> ShaderMaterial:
	if _materials.has(key):
		return _materials[key]
	var made := ShaderMaterial.new()
	_materials[key] = made
	if key.begins_with("glass"):
		made.shader = load("res://bakery/shaders/pane.gdshader")
		made.set_shader_parameter("facing", PI / 2 if key == "glassn" else 0.0)
		made.set_shader_parameter("base", ORIGIN.y)
		made.set_shader_parameter("beyond", Vector3(0.62, 0.58, 0.46))
		return made
	if key in ["ember", "lampglass"]:
		made.shader = load("res://bakery/shaders/%s.gdshader" % key)
		return made
	made.shader = load("res://bakery/shaders/room.gdshader")
	var look: Array = LOOKS[key] if LOOKS.has(key) else Inn.SURFACES.get(key, Castle.LOOKS.get(key, [key, {}]))
	var texture: String = look[0]
	if texture == key:
		for folder: String in FOLDERS:
			if ResourceLoader.exists(folder + key + ".webp"):
				texture = folder + key
				break
	made.set_shader_parameter("albedo_tex", load(texture + ".webp"))
	var detail := texture + "_n.webp"
	made.set_shader_parameter("detail_tex", load(detail if ResourceLoader.exists(detail) else texture + "_normal.webp"))
	for i in TIMES.size():
		made.set_shader_parameter(TIMES[i], lights[i])
	made.set_shader_parameter("window_a", ORIGIN + _at(plan.windows[1]))
	made.set_shader_parameter("window_b", ORIGIN + _at(plan.windows[4]))
	made.set_shader_parameter("lantern", ORIGIN + Vector3(-1.6, 2.2, -2.9))
	made.set_shader_parameter("mouth", ORIGIN + _at(plan.fire))
	Decor.apply(made, look[1])
	return made


# ---------------------------------------------------------------- 하룻밤

## 객실에서 자고 아침에 일어난다
func sleep(then: Callable) -> void:
	var hurt: bool = _player.wounds.health < 0.95
	Village.black_out("길가 여관의 객실에서 잠들었다. 말 우는 소리에 눈을 떴다." + (" 상처가 아물었다." if hurt else ""), func() -> void:
		Happenings.sleep_through()
		Day.skip_to("morning", Room.MORNING)
		Weather.sleep_through()
		get_tree().call_group("errands", "start_day")
		_player.wounds.heal(1.0)
		_player.hunger.sleep()
		_player.release(spot(BED[0].x, BED[0].y), spot(2.0, 2.0, 1.4))
		then.call())
