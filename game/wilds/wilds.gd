class_name Wilds
extends Node3D
## 마을 동쪽 언덕 너머의 벌판과 깊은 숲. 높이(height.res), 바닥의 그림, 심을 자리(plan.json)는 art/wilds가 만든다.
## 땅은 평평한 격자 하나를 조각마다 놓고 셰이더가 높이만큼 들어 올린다. 부딪히는 면도 같은 높이를 읽는다.

const FOLDER := "res://wilds/"
const AREA := Rect2(84, -250, 520, 520)
const CHUNK := 40
const STEPS := [1, 2, 4, 8]              ## 거리마다 성기게 그리는 정도(m)
const UPTO := [48.0, 110.0, 230.0, 3000.0]
const WEST := 86.5                       ## 아랫마을의 밭이 끝나는 곳
const SPOTS := [["무너진 망루", WildThings.TOWER, 22.0], ["선돌 언덕", WildThings.STONES, 20.0], ["불탄 농가", WildThings.FARM, 22.0], ["옛 싸움터", WildThings.BATTLE, 26.0], ["천 년 나무", WildThings.GLADE, 16.0], ["바위굴", WildThings.CAVE, 20.0], ["강 위의 돌다리", Vector2(407, 11), 14.0]]
const RIM := 14.0                        ## 가장자리에서 이만큼 안쪽까지만 다닐 수 있다

static var here: Wilds
static var heights: Image

var plan: Dictionary = load(FOLDER + "plan.json").data
var ground: ShaderMaterial
var maps := {}                   ## 땅과 풀이 함께 읽는 그림

static var shade: Image          ## 낙엽이 덮인 정도(R). 깊은 숲이 어디인지 여기서 읽는다

var _told := 0.0
var _crossed := false
var _player: Node3D


func _init() -> void:
	here = self


func _ready() -> void:
	name = "Wilds"
	heights = load(FOLDER + "height.res")
	maps = {"height_tex": ImageTexture.create_from_image(heights)}
	for part: String in ["relief", "cover", "sunny"]:
		maps[part + "_tex"] = load(FOLDER + "textures/%s.png" % part)
	shade = (maps.cover_tex as Texture2D).get_image()
	if shade.is_compressed():
		shade.decompress()
	shade.resize(260, 260)
	_lay_ground()
	_lay_water()
	add_child(WildGrass.new())
	add_child(WildTrees.new())
	add_child(WildThings.new())
	add_child(WildHoard.new())


## 이 땅에 들어섰는가. 마을 쪽 비탈도 들어간다
static func holds(at: Vector3) -> bool:
	return at.x > WEST and at.x < AREA.end.x and at.z > AREA.position.y and at.z < AREA.end.y


static func height(x: float, z: float) -> float:
	var p := Vector2(clampf(x - AREA.position.x, 0.0, AREA.size.x - 0.001), clampf(z - AREA.position.y, 0.0, AREA.size.y - 0.001))
	var c := int(p.x)
	var r := int(p.y)
	var a := lerpf(heights.get_pixel(c, r).r, heights.get_pixel(c + 1, r).r, p.x - c)
	return lerpf(a, lerpf(heights.get_pixel(c, r + 1).r, heights.get_pixel(c + 1, r + 1).r, p.x - c), p.y - r)


## 땅 위의 자리
static func on(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, height(x, z) + up, z)


static func depth(at: Vector3) -> float:
	return maxf(water_at(at) - at.y, 0.0)


## 큰 나무가 하늘을 가린 숲속인가. 땅의 그림을 만든 art/wilds/plan.py의 woods와 같은 경계를 쓴다
static func in_woods(at: Vector3) -> bool:
	return shade_at(at) > 0.45


static func shade_at(at: Vector3) -> float:
	var c := clampi(int((at.x - AREA.position.x) / AREA.size.x * shade.get_width()), 0, shade.get_width() - 1)
	var r := clampi(int((at.z - AREA.position.y) / AREA.size.y * shade.get_height()), 0, shade.get_height() - 1)
	return shade.get_pixel(c, r).r


## 밟고 있는 바닥. 땅보다 높으면 돌을 쌓은 것 위다
static func floor_at(at: Vector3) -> String:
	return "stone" if at.y > height(at.x, at.z) + 0.22 else "earth"


## 어디쯤인지 읽는 이름
static func name_at(at: Vector3) -> String:
	var flat := Vector2(at.x, at.z)
	for one: Array in SPOTS:
		if flat.distance_to(one[1]) < one[2]:
			return one[0]
	return "동쪽 고개" if at.x < 178.0 and at.z > 0.0 and at.z < 70.0 else "깊은 숲" if in_woods(at) else "호숫가" if flat.distance_to(Vector2(here.plan.lake[0], here.plan.lake[1])) < here.plan.lake[2] + 22.0 else "동쪽 벌판"


func dress(material: ShaderMaterial) -> void:
	for key: String in maps:
		material.set_shader_parameter(key, maps[key])


func _lay_ground() -> void:
	ground = ShaderMaterial.new()
	ground.shader = load(FOLDER + "shaders/ground.gdshader")
	dress(ground)
	var sources := {"turf": "res://mountain/textures/turf", "litter": "res://forest/textures/litter", "cliff": "res://mountain/textures/cliff", "gravel": "res://mountain/textures/gravel", "pebble": "res://forest/textures/pebble"}
	for part: String in sources:
		ground.set_shader_parameter(part + "_tex", load(sources[part] + ".webp"))
		ground.set_shader_parameter(part + "_detail", load(sources[part] + "_n.webp"))
	var grids := []
	for step: int in STEPS:
		grids.append(_grid(step))
	for r in int(AREA.size.y) / CHUNK:
		for c in int(AREA.size.x) / CHUNK:
			var low := INF
			var high := -INF
			for z in range(r * CHUNK, (r + 1) * CHUNK + 1, 4):
				for x in range(c * CHUNK, (c + 1) * CHUNK + 1, 4):
					var y := heights.get_pixel(x, z).r
					low = minf(low, y)
					high = maxf(high, y)
			for i in STEPS.size():
				var node := MeshInstance3D.new()
				node.mesh = grids[i]
				node.material_override = ground
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.position = Vector3(AREA.position.x + (c + 0.5) * CHUNK, 0, AREA.position.y + (r + 0.5) * CHUNK)
				node.custom_aabb = AABB(Vector3(-CHUNK * 0.5, low - 4.0, -CHUNK * 0.5), Vector3(CHUNK, high - low + 6.0, CHUNK))
				node.visibility_range_begin = 0.0 if i == 0 else UPTO[i - 1]
				node.visibility_range_end = UPTO[i]
				add_child(node)
	var shape := HeightMapShape3D.new()
	shape.map_width = heights.get_width()
	shape.map_depth = heights.get_height()
	shape.map_data = heights.get_data().to_float32_array()
	var floor_ := CollisionShape3D.new()
	floor_.shape = shape
	var body := StaticBody3D.new()
	body.position = Vector3(AREA.get_center().x, 0, AREA.get_center().y)
	body.add_child(floor_)
	add_child(body)


## 한 조각의 격자. 가장자리에는 아래로 늘어뜨린 치마를 두른다
func _grid(step: int) -> ArrayMesh:
	var n := CHUNK / step
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var t := PackedInt32Array()
	for r in n + 1:
		for c in n + 1:
			v.append(Vector3(c * step - CHUNK * 0.5, 0, r * step - CHUNK * 0.5))
			uv.append(Vector2.ZERO)
	for r in n:
		for c in n:
			var i := r * (n + 1) + c
			t.append_array([i, i + 1, i + n + 2, i, i + n + 2, i + n + 1] if (r + c) % 2 == 0 else [i, i + 1, i + n + 1, i + 1, i + n + 2, i + n + 1])
	var rim := PackedInt32Array()
	for c in n:
		rim.append(c)
	for r in n:
		rim.append(r * (n + 1) + n)
	for c in n:
		rim.append(n * (n + 1) + n - c)
	for r in n:
		rim.append((n - r) * (n + 1))
	var from := v.size()
	for i in rim:
		v.append(v[i])
		uv.append(Vector2(0.35 * step + 0.3, 1.0))
	for k in rim.size():
		var j := (k + 1) % rim.size()
		t.append_array([rim[k], from + k, rim[j], rim[j], from + k, from + j])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = t
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _lay_water() -> void:
	var model: Node = load(FOLDER + "models/water.glb").instantiate()
	add_child(model)
	var looks := {}
	for kind: String in ["river", "lake", "lane"]:
		var look := ShaderMaterial.new()
		look.shader = load({"river": "res://forest/shaders/water.gdshader", "lake": FOLDER + "shaders/lake.gdshader", "lane": FOLDER + "shaders/lane.gdshader"}[kind])
		if kind == "river":
			look.set_shader_parameter("open", 0.9)
		elif kind == "lane":
			look.set_shader_parameter("gravel_tex", load("res://mountain/textures/gravel.webp"))
			look.set_shader_parameter("gravel_detail", load("res://mountain/textures/gravel_n.webp"))
		looks[kind] = look
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		node.material_override = looks[String(node.name).get_slice("__", 0)]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.lod_bias = 100.0


## 물의 높이. 물이 없는 곳이면 -INF
static func water_at(at: Vector3) -> float:
	var lake: Array = here.plan.lake
	if Vector2(at.x - lake[0], at.z - lake[1]).length() < lake[2] + 14.0:
		return lake[3] if height(at.x, at.z) < lake[3] else -INF
	for line: Array in [here.plan.river, here.plan.outlet]:
		for i in range(0, line.size(), 3):
			if Vector2(at.x - line[i], at.z - line[i + 2]).length_squared() < 16.0:
				return line[i + 1] if height(at.x, at.z) < line[i + 1] else -INF
	return -INF


## 물소리가 들리는 정도. 호수는 물가에서만 찰랑인다
static func murmur(at: Vector3) -> float:
	var least := 1e6
	for line: Array in [here.plan.river, here.plan.outlet]:
		for i in range(0, line.size(), 9):
			least = minf(least, Vector2(at.x - line[i], at.z - line[i + 2]).length_squared())
	var lake: Array = here.plan.lake
	var shore := absf(Vector2(at.x - lake[0], at.z - lake[1]).length() - lake[2])
	return maxf(1.0 - smoothstep(3.0, 34.0, sqrt(least)), 0.35 * (1.0 - smoothstep(4.0, 22.0, shore)))


## 세상의 끝에서 멈추게 한다
func _physics_process(delta: float) -> void:
	_told -= delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var at := _player.global_position
	if at.x < WEST + 4.0:
		return
	if not _crossed and at.x > 168.0:
		_crossed = true
		get_tree().call_group("notebook", "learn", "wilds")
	var out := Vector3.ZERO
	if at.x > AREA.end.x - RIM:
		out.x = 1.0
	if at.z < AREA.position.y + RIM:
		out.z = -1.0
	elif at.z > AREA.end.y - RIM:
		out.z = 1.0
	if at.x < 100.0 and (at.z < 0.0 or at.z > 70.0):
		out.x = -1.0
	var deep := depth(at)
	if deep > 1.0:                     # 헤엄은 못 친다. 더 깊은 쪽으로는 가지 않는다
		out += Vector3(height(at.x - 1.0, at.z) - height(at.x + 1.0, at.z), 0, height(at.x, at.z - 1.0) - height(at.x, at.z + 1.0)).normalized()
		if _told < 0.0:
			_told = 20.0
			get_tree().call_group("notice", "tell", "물이 가슴까지 찬다. 더 들어가면 휩쓸린다.")
		_player.bound = out.normalized()
		return
	_player.bound = out.normalized()
	if out and _told < 0.0:
		_told = 20.0
		get_tree().call_group("notice", "tell", "이 너머는 아직 가 본 사람이 없다. 돌아가자.")
