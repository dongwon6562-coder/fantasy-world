class_name City
extends Node3D
## 성 아래 큰 도시. 숲 너머 돌다리와 성문을 지나면 큰 거리와 시장, 성으로 오르는 계단이 있다. 모형은 art/city가 만들고 자리는 세상 좌표 그대로다.
## 도시의 이름은 아우렌부르크. 아우렌펠트의 수도이고 어린 왕의 성이 있다.
## 앱의 메모리를 아끼려고, 숲의 북쪽 끝에 가까워질 때에야 불러오고 마을로 돌아가면 내려놓는다.

const FOLDER := "res://city/"
const TEXTURES := "res://city/textures/"
const STREET_Y := -1.05          ## 시장의 높이. art/city/town_plan.py의 LOW와 같다
const FETCH_Z := -96.0           ## 이보다 북쪽이면 불러오기 시작한다
const LEAVE_Z := -84.0           ## 이보다 남쪽이면 내려놓는다
const EDGE_Z := -137.0           ## 숲의 끝. 이보다 북쪽은 도시의 땅이다
const GATE_Z := -161.0           ## 성문
const COMING := 250.0            ## 동쪽 벌판에서 이보다 가까이 오면 불러오기 시작한다
const PEOPLE := 240              ## 도시에 사는 사람 가운데 거리로 나오는 수
const PARTS := ["models/static.glb", "models/nature.glb", "models/collision.glb", "models/shade.glb", "models/thin.glb", "textures/lightmap.res", "textures/nightmap.res", "textures/daymap.res",
	"textures/roofing.webp", "textures/roofing_n.webp",
	"inside/models/rooms.glb", "inside/models/rooms_collision.glb", "inside/textures/lightmap.res", "inside/textures/nightmap.res", "inside/textures/daymap.res", "inside/textures/firemap.res"]

## 멀리서 보이는 도시의 재질: [그림, 셰이더 값]
const FAR := {
	"stone": ["res://alley/textures/stone.webp", {tint = Color(1.0, 0.93, 0.82), saturation = 0.72, worn = 1.0}],
	"roof": ["res://city/textures/roofing.webp", {slated = 1.0}],
	"front": ["res://city/textures/front.webp", {shine = 1.0}],
	"pane": ["", {pane = true, shine = 1.0}],
}

static var here: City

signal arrived                   ## 다 불러와 거리에 서 있다
signal left

var town: Node3D                 # 불러온 도시. 없으면 null
var crowd: Crowd
var life: CityLife
var law := CityLaw.new()
var rooms: CityRooms             # 들어갈 수 있는 집들
var _wanted := false
var _building := false
var _been := false
var _far: Array[MeshInstance3D] = []


static func is_built() -> bool:
	return is_instance_valid(here) and here.town != null


## 도시의 땅에 있는가
static func holds(at: Vector3) -> bool:
	return at.z < EDGE_Z and not Deep.holds(at) and not Wilds.holds(at)      # 유적의 깊은 홀은 도시로 가는 길 밑까지 뻗어 있다


## 성문 안인가
static func inside(at: Vector3) -> bool:
	return at.z < GATE_Z and not Deep.holds(at) and not Wilds.holds(at)


func _ready() -> void:
	here = self
	add_child(law)
	_show_far()
	Day.changed.connect(_follow_time)
	Weather.rain_began.connect(_follow_time)
	Weather.rain_ended.connect(_follow_time)


## 멀리서 보이는 도시. 진짜 도시를 불러오면 뒤쪽 집들만 남긴다
func _show_far() -> void:
	var looks := {}
	for key: String in FAR:
		var material := ShaderMaterial.new()
		material.shader = load("res://city/shaders/far.gdshader")
		for name: String in FAR[key][1]:
			var value: Variant = FAR[key][1][name]
			material.set_shader_parameter(name, Vector3(value.r, value.g, value.b) if value is Color else value)
		if FAR[key][0]:
			material.set_shader_parameter("albedo_tex", load(FAR[key][0]))
		looks[key] = material
	var model: Node3D = load(FOLDER + "models/far.glb").instantiate()
	add_child(model)
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var part := String(node.name).split("__")
		node.material_override = looks[part[0]]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part[1] != "back":
			_far.append(node)


## 때와 날씨에 맞춰 거리에 나오는 사람의 수를 정한다
func _follow_time() -> void:
	if crowd != null:
		crowd.set_busy(Day.PARTS[Day.part][0], Weather.rain)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var z := camera.global_position.z
	var deep := Deep.holds(camera.global_position) or Castle.within
	if town != null and town.visible == deep:       # 땅속이나 성 안에 있는 동안에는 도시도 쉰다
		town.visible = not deep
		town.process_mode = PROCESS_MODE_DISABLED if deep else PROCESS_MODE_INHERIT
	if deep:
		return
	var afield := Wilds.holds(camera.global_position)      # 왕의 길로 올 때는 멀리서부터 조금씩 불러온다
	var x := camera.global_position.x
	if town == null and not _building and z < FETCH_Z and not Mountain.on_land(camera.global_position) and (not afield or x < COMING):
		_fetch(z < EDGE_Z + 12.0 and not afield)
	elif town != null and (z > LEAVE_Z or afield and x > COMING + 50.0):
		_drop()
	if afield:
		return
	if z < GATE_Z - 4.0 and town != null and not _been:
		_been = true
		get_tree().call_group("notebook", "learn", "city")
	if law.is_barred() and z < GATE_Z + 1.5 and town != null:
		law.turn_back()
	elif z < GATE_Z - 3.0 and town != null:
		Flags.pass_gate()


## 조금씩 불러온다. 곧바로 도시에 서야 하면(이어서 하기) 다 될 때까지 기다린다
func _fetch(now: bool) -> void:
	if not _wanted:
		_wanted = true
		for part: String in PARTS:
			ResourceLoader.load_threaded_request(FOLDER + part)
	for part: String in PARTS:
		if not now and ResourceLoader.load_threaded_get_status(FOLDER + part) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	_wanted = false
	var parts := []
	for part: String in PARTS:
		parts.append(ResourceLoader.load_threaded_get(FOLDER + part))
	_build(parts, now)


## 다가가는 동안에는 한 장에 한 가지씩 세우고 다 세운 다음에 보여 준다. now면 한꺼번에 세운다
func _build(parts: Array, now: bool) -> void:
	_building = true
	var made := Node3D.new()
	made.name = "Town"
	made.visible = false
	made.process_mode = PROCESS_MODE_DISABLED
	add_child(made)
	for i in 2:
		var model: Node3D = parts[i].instantiate()
		model.name = ["Static", "Nature"][i]
		made.add_child(model)
		if not now:
			await get_tree().process_frame
	get_parent().dress_place(made, "city", TEXTURES)
	if not now:
		await get_tree().process_frame
	var walls: Node = parts[2].instantiate()
	var shape: ConcavePolygonShape3D = walls.find_children("*", "MeshInstance3D", true, false)[0].mesh.create_trimesh_shape()
	shape.backface_collision = true
	walls.free()
	if not now:
		await get_tree().process_frame
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collider)
	made.add_child(body)
	if not now:
		await get_tree().process_frame
	var people := Crowd.new()
	people.name = "Crowd"
	made.add_child(people)
	if not now:
		await get_tree().process_frame
	if now:
		people.fill(PEOPLE)
	else:
		await people.fill(PEOPLE, false)
	people.caught.connect(law.seize)
	if not now:
		await get_tree().process_frame
	var living := CityLife.new()
	living.crowd = people
	living.law = law
	made.add_child(living)
	var air := CityAir.new()
	air.name = "Air"
	air.crowd = people
	made.add_child(air)
	if not now:
		await get_tree().process_frame
	var sight := Sight.new()          # 집에 가려 보이지 않는 조각은 그리지 않는다
	sight.file = "res://city/sight.json"
	sight.ground = people.ways.ground
	made.add_child(sight)
	if not now:
		await get_tree().process_frame
	var homes := CityRooms.new()
	made.add_child(homes)
	var first := PARTS.find("inside/models/rooms.glb")
	homes.setup(parts.slice(first, first + 2), parts.slice(first + 2, first + 6))
	if not now:
		await get_tree().process_frame
	for node in _far:
		node.visible = false
	town = made
	crowd = people
	life = living
	rooms = homes
	town.visible = true
	town.process_mode = PROCESS_MODE_INHERIT
	_building = false
	arrived.emit()


func _drop() -> void:
	get_parent().forget_place(town, "city")
	town.queue_free()
	town = null
	crowd = null
	life = null
	rooms = null
	for node in _far:
		node.visible = true
	left.emit()
