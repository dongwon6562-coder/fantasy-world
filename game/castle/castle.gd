class_name Castle
extends Node3D
## 아우렌부르크의 성 안: 왕좌의 방과 왕의 서재. 앞마당의 성문을 두드려 들어가고, 안에 있는 동안 도시는 쉰다.
## 모형과 구운 빛은 art/castle이 만든다. 땅 위의 성과 겹치지 않게 하늘 높은 곳(ORIGIN)에 놓고 문을 지날 때 옮겨 간다.
## 그림의 축은 큰 문의 가운데 바닥에서 x가 동쪽, y가 왕좌 쪽이라 이 마디 안의 자리는 (x, 높이, -y)다.

const FOLDER := "res://castle/"
const ORIGIN := Vector3(-17.0, 120.0, -262.0)
const GATE := Vector3(-17.0, 4.05, -252.45)       ## 앞마당에서 두드리는 성문
const YARD := Vector3(-17.0, 2.75, -250.2)        ## 성문을 나와 서는 곳
const YARD_LOOK := Vector3(-17.0, 3.6, -236.0)
const ROOF := Vector3(-17.0, 11.35, -255.0)       ## 성문 위의 망루. 밤에 왕을 만나는 곳
const ROOF_HALF := Vector2(3.35, 2.1)
const STUDY_X := 6.15            ## 이보다 동쪽이면 서재다
const FETCH := 22.0              ## 성문에 이만큼 가까워지면 미리 읽어 둔다
const FADE := 0.55
const GATE_CLOTH := Vector3(2.5, 4.6, 0.25)
const BOOK := Vector2(4.55, 22.25)     ## 공작의 상. 검은 장부가 놓여 있다
const READING := 7.0             ## 장부를 훑어보는 데 걸리는 시간
const PARTS := ["models/hall.glb", "models/collision.glb", "textures/lightmap.res", "textures/nightmap.res", "textures/daymap.res", "textures/firemap.res"]
const TIMES := ["lightmap", "nightmap", "daymap", "firemap"]
const FOLDERS := ["res://castle/textures/", "res://bakery/textures/", "res://inn/textures/", "res://alley/textures/", "res://city/textures/", "res://kitchen/textures/", "res://market/textures/"]
const LOOKS := {
	"ashlar": ["res://castle/textures/ashlar", {tint = Color(1.62, 1.46, 1.26), saturation = 0.55, normal_depth = 1.1}],
	"rock": ["res://alley/textures/rock", {tint = Color(0.70, 0.64, 0.57), saturation = 0.7, shine = 1.2}],
	"wax": ["res://alley/textures/plaster", {clean = 0.9, clean_color = Color(0.86, 0.84, 0.80), tint = Color(1.12, 1.08, 1.0), normal_depth = 0.25, roughness_scale = 0.55, shine = 1.4}],
	"wool": ["res://inn/textures/linen", {tint = Color(0.80, 0.78, 0.76), saturation = 0.2, normal_depth = 0.7}],
	"gilt": ["res://alley/textures/rock", {tint = Color(1.55, 0.98, 0.32), metal = 0.9, roughness_scale = 0.42, saturation = 0.0, normal_depth = 0.25, shine = 1.6}],
	"iron": ["res://alley/textures/timber", {tint = Color(0.50, 0.47, 0.43), metal = 0.75, roughness_scale = 0.55, saturation = 0.1, normal_depth = 0.5}],
}

static var here: Castle
static var within := false       ## 플레이어가 성 안에 있다. 칼과 활은 문지기가 맡고 마법도 쓰지 않는다
static var aloft := false        ## 플레이어가 망루에 올라와 있다
static var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "hall.json"))

signal entered
signal left

var hall: Node3D                 ## 불러온 성 안. 없으면 null
var _asked := false
var _closet := []                # 네 사람이 걸칠 것. 방을 짓고 나서 입으므로 들고 있는다
var _materials := {}
var _fire: HearthFire
var _glow := OmniLight3D.new()
var _dark := ColorRect.new()
var _moving := false
var _time := 0.0
var _noise := FastNoiseLite.new()
var _player: Node3D
var _deck: StaticBody3D
var _cloths: Array[Node3D] = []
var _reading := false
var _gate_side := ""
var _gate_cloths: Array[Node3D] = []


static func holds(at: Vector3) -> bool:
	return absf(at.y - ORIGIN.y - 5.0) < 14.0 and absf(at.x - ORIGIN.x) < 22.0 and absf(at.z - ORIGIN.z + 13.0) < 24.0


static func room_of(at: Vector3) -> String:
	return "study" if at.x - ORIGIN.x > STUDY_X else "castle"


## 그림의 자리를 세상의 자리로
static func spot(x: float, y: float, z := 0.0) -> Vector3:
	return ORIGIN + Vector3(x, z, -y)


## 망루의 자리. 가운데에서 동쪽(x)과 북쪽(y)으로 잰다
static func on_roof(x: float, y: float) -> Vector3:
	return ROOF + Vector3(x, 0, -y)


## 칼과 마법을 쓸 수 없는 곳인가
static func is_calm() -> bool:
	return within or aloft


func _ready() -> void:
	here = self
	within = false
	aloft = false
	name = "Castle"
	_noise.frequency = 1.0
	var layer := CanvasLayer.new()
	layer.layer = 30
	_dark.color = Color(0, 0, 0, 0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.visible = false
	layer.add_child(_dark)
	add_child(layer)
	Throne.changed.connect(_dress_gate)
	var gate := Spot.new(GATE, 2.6, _gate_label)
	gate.used.connect(knock)
	add_child(gate)
	var door := Spot.new(spot(0, -0.2, 1.4), 2.4, func() -> String: return "성 밖으로 나가기" if within and not _moving and Council.here == null else "")
	door.used.connect(leave)
	add_child(door)
	var book := Spot.new(spot(BOOK.x, BOOK.y, 1.33), 1.7, _book_label)
	book.used.connect(_read)
	add_child(book)


func _exit_tree() -> void:
	if here == self:
		here = null
		within = false
		aloft = false
	for file: String in _files() if _asked else PackedStringArray():
		ResourceLoader.load_threaded_get(file)


## 방과, 거기 사는 사람들이 걸치는 것
func _files() -> PackedStringArray:
	var all := CourtDress.files()
	var parts := PackedStringArray()
	for part: String in PARTS:
		parts.append(FOLDER + part)
	return parts + all


func _gate_label() -> String:
	return "" if _moving or within or aloft or _player == null or _player.riding.is_on() else "성문 두드리기"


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
		_glow.light_energy = 2.4 * flicker
		if Throne.hour() not in Throne.OPEN and not _moving and not _reading and Council.here == null and not Village.locking and not get_tree().get_nodes_in_group("talkers").any(func(one: PersonTalk) -> bool: return one._in_talk):
			get_tree().call_group("notice", "tell", "해가 졌다. 시종장이 등불을 들고 성문까지 바래다주었다.")
			leave()
	elif _gate_side == "" and City.is_built():
		_dress_gate()
	elif not _asked and hall == null and City.is_built() and _player.global_position.distance_to(YARD) < FETCH:
		_asked = true
		for file: String in _files():
			ResourceLoader.load_threaded_request(file)


# ---------------------------------------------------------------- 드나들기

## 성문을 두드린다. 들여보내지 않으면 까닭을 알린다
func knock() -> void:
	var why := Throne.barred()
	if why:
		get_tree().call_group("notice", "tell", why)
		return
	if Throne.is_called():
		await climb()
		return
	if Throne.is_council():
		await enter(spot(-0.1, 15.5), spot(0, 24.0, 1.7))
		Council.start("vote")
		return
	await enter(spot(0, 1.7), spot(0, 24.0, 1.7))


func enter(at: Vector3, look: Vector3) -> void:
	await _step_through(func() -> void:
		if hall == null:
			_build()
		_set_within(true)
		put_player(at, look))
	if _player.blade != null and Requests.armed:
		get_tree().call_group("notice", "tell", "칼과 활은 문지기에게 맡겼다. 성 안에서는 마법도 쓰지 않는다.")
	entered.emit()


func leave() -> void:
	if not within or _reading or Council.here != null:
		return
	await _step_through(func() -> void:
		_set_within(false)
		put_player(YARD, YARD_LOOK)
		_drop())
	left.emit()


## 밤에 불려 와 뒤쪽 계단으로 망루에 오른다
func climb() -> void:
	await _step_through(func() -> void:
		_lay_deck()
		aloft = true
		_hush_hands()
		put_player(on_roof(1.1, -0.5), on_roof(-1.0, -1.9) + Vector3.UP * 1.5)
		Council.start("wall"))


## 망루에서 앞마당으로 내려온다
func descend() -> void:
	if not aloft:
		return
	await _step_through(func() -> void:
		aloft = false
		_hush_hands()
		put_player(YARD, YARD_LOOK)
		Council.stop()
		_deck.queue_free()
		_deck = null)


# ---------------------------------------------------------------- 공작의 장부

func _book_label() -> String:
	if not within or _moving or _reading or Council.here != null or Throne.stage != "open" or Throne.ledger:
		return ""
	return "검은 장부 펼치기" if Throne.hour() == "dusk" else "검은 장부 (공작이 곁에 있다)" if Council.talk_of("hartmann").owner.visible else "검은 장부 펼치기"


## 장부를 훑어본다. 다 읽기 전에 지크리트가 이쪽을 보면 들킨다
func _read() -> void:
	if Council.talk_of("hartmann").owner.visible:
		Council.talk_of("hartmann")._say("button")
		return
	_reading = true
	var guard: CourtErrand = Council.talk_of("siegrid").owner.get_node("Errand")
	_player.work_at(spot(BOOK.x - 0.05, BOOK.y - 0.72), spot(BOOK.x, BOOK.y, 1.33), 1.5, 0.5)
	var past := 0.0
	var told := 0
	var words := ["검은 장부를 펼쳤다. 마을 이름마다 두 줄씩 적혀 있다.", "윗줄은 왕의 세금. 아랫줄은 '도장 값'. 왕은 모르는 줄이다.", "마지막 장에는 이렇게 적혀 있다. '스무 살이 되면 다시 셈한다.'"]
	while past < READING:
		if told < words.size() and past >= told * READING / words.size():
			get_tree().call_group("notice", "tell", words[told])
			told += 1
		await get_tree().process_frame
		if not within:
			_reading = false
			return
		past += get_process_delta_time()
		if past > 0.8 and guard.sees(_player.global_position):
			_catch()
			return
	_player.leave_work()
	_reading = false
	Throne.read_ledger()
	get_tree().call_group("notice", "tell", "장부의 두 줄을 외웠다. 이제 왕에게 말할 수 있다.")


func _catch() -> void:
	Throne.caught = Day.count
	Bonds.shift("siegrid", -1.0)
	var guard := Council.talk_of("siegrid")
	guard._met = true
	guard._greeted = true
	_player.face(guard.eyes())
	guard._say("caught", func() -> void:
		_player.leave_work()
		_reading = false
		leave())


## 화면을 어둡게 하고 옮긴 다음 다시 밝힌다
func _step_through(then: Callable) -> void:
	if _moving or Village.locking:
		return
	_moving = true
	Memory.risky = true
	_dark.visible = true
	var fall := create_tween()
	fall.tween_property(_dark, "color:a", 1.0, FADE)
	await fall.finished
	then.call()
	for i in 4:                      # 새로 놓인 것이 처음 그려지는 동안 가려 둔다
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
		_player.walk_on("stone")
	else:
		RenderingServer.global_shader_parameter_set("hearth", 1.0)
	get_tree().call_group("outside", "tell", "castle", on, 0.92 if on else 0.0)
	if on:
		RenderingServer.global_shader_parameter_set("indoors", 3.0)
	_hush_hands()


func _hush_hands() -> void:
	if is_calm():
		get_tree().call_group("blade", "sheathe")
	get_tree().call_group("beside_choices", "make_room", false)


# ---------------------------------------------------------------- 짓기

func _build() -> void:
	var parts := []
	for file: String in _files():
		parts.append(ResourceLoader.load_threaded_get(file) if _asked else load(file))
	_asked = false
	_closet = parts.slice(PARTS.size())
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
	_fire.setup(_at(plan.fire) + Vector3(0, -0.04, 0), 1.5, 0.0)
	for one: Array in plan.candles + plan.lamps:
		_fire.candles.append(_at(one) + Vector3(0, -0.012, 0))
	hall.add_child(_fire)
	_glow.light_color = Color(1.0, 0.45, 0.16)
	_glow.omni_range = 7.0
	_glow.omni_attenuation = 1.2
	_glow.position = _at(plan.fire) + Vector3(-0.8, 0.5, 0)
	if _glow.get_parent() != null:
		_glow.get_parent().remove_child(_glow)
	hall.add_child(_glow)
	hang_cloths()


func _drop() -> void:
	if hall == null:
		return
	hall.remove_child(_glow)
	hall.queue_free()
	hall = null
	_closet = []
	_materials.clear()
	_cloths.clear()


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
		made.set_shader_parameter("base", ORIGIN.y + (0.0 if key == "glassn" else 1.6))
		made.set_shader_parameter("beyond", Vector3(0.62, 0.60, 0.58))
		return made
	if key in ["ember", "lampglass"]:
		made.shader = load("res://bakery/shaders/%s.gdshader" % key)
		return made
	made.shader = load("res://bakery/shaders/room.gdshader")
	var look: Array = LOOKS.get(key, Inn.SURFACES.get(key, [key, {}]))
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
	made.set_shader_parameter("window_a", ORIGIN + _at(plan.windows[6]))      # 해가 드는 동쪽 창
	made.set_shader_parameter("window_b", ORIGIN + _at(plan.windows[9]))      # 왕좌 뒤의 큰 창
	made.set_shader_parameter("lantern", ORIGIN + Vector3(0, 5.3, -13.0))
	made.set_shader_parameter("mouth", ORIGIN + _at(plan.fire))
	Decor.apply(made, look[1])
	return made


# ---------------------------------------------------------------- 벽에 거는 천

## 왕좌 옆과 벽의 긴 깃발. 누가 다스리느냐에 따라 바뀐다: 아직은 푸른 것과 붉은 것이 마주 본다
func hang_cloths() -> void:
	if hall == null:
		return
	for cloth in _cloths:
		cloth.queue_free()
	_cloths.clear()
	for one: Array in Throne.hall_cloths():       # [색, x, y, 막대의 높이, 도는 각, 너비, 길이]
		var cloth := Banners.hang(one[0], one[5], one[6])
		var paint: ShaderMaterial = cloth.get_node("cloth").material_override
		paint.set_shader_parameter("still", 1.0)
		hall.add_child(cloth)
		cloth.position = Vector3(one[1], one[3], -one[2])
		cloth.rotation.y = one[4]
		_cloths.append(cloth)


## 성문 양쪽에 거는 긴 깃발. 도시의 어디서나 누가 다스리는지 보인다
func _dress_gate() -> void:
	var side: String = {"duke": "red", "towns": "green"}.get(Throne.rule if Throne.stage == "done" else "", "blue")
	if side == _gate_side:
		return
	_gate_side = side
	for cloth in _gate_cloths:
		cloth.queue_free()
	_gate_cloths.clear()
	for s: float in [-1.0, 1.0]:
		var cloth := Banners.hang(side, 1.25, 4.0)
		add_child(cloth)
		cloth.position = GATE + Vector3(s * GATE_CLOTH.x, GATE_CLOTH.y, GATE_CLOTH.z)
		_gate_cloths.append(cloth)
		if side == "red":            # 공작이 다스리면 그의 병사가 성문을 지킨다
			var guard := Sentry.new("city25" if s < 0.0 else "city27", Vector3(GATE.x + s * 2.6, YARD.y, YARD.z - 0.9), YARD_LOOK + Vector3(s * 2.6, 0, 0))
			add_child(guard)
			_gate_cloths.append(guard)


## 망루의 바닥과 둘레. 성벽 모형에는 밟는 면이 없다
func _lay_deck() -> void:
	_deck = StaticBody3D.new()
	add_child(_deck)
	_deck.position = ROOF
	for one: Array in [[Vector3(0, -0.15, 0), Vector3(9, 0.3, 7)], [Vector3(ROOF_HALF.x + 0.1, 1.5, 0), Vector3(0.2, 3, 7)], [Vector3(-ROOF_HALF.x - 0.1, 1.5, 0), Vector3(0.2, 3, 7)], [Vector3(0, 1.5, ROOF_HALF.y + 0.1), Vector3(9, 3, 0.2)], [Vector3(0, 1.5, -ROOF_HALF.y - 0.1), Vector3(9, 3, 0.2)]]:
		var shape := BoxShape3D.new()
		shape.size = one[1]
		var node := CollisionShape3D.new()
		node.shape = shape
		node.position = one[0]
		_deck.add_child(node)
