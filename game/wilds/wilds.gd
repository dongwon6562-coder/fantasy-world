class_name Wilds
extends Node3D
## 마을 동쪽 언덕 너머 아우렌펠트의 땅: 벌판과 깊은 숲, 밀밭, 강 건너의 황무지, 카르둔 산 밑의 관문까지. 높이(height.res), 바닥의 그림, 심을 자리(plants.res), 길과 물(plan.json)은 art/wilds가 만든다.
## 땅은 평평한 격자 하나를 조각마다 놓고 셰이더가 높이만큼 들어 올린다. 부딪히는 면도 같은 높이를 읽는다.

const FOLDER := "res://wilds/"
const AREA := Rect2(64, -1810, 2080, 6032)
const WEST := 86.5                       ## 아랫마을의 밭이 끝나는 곳
const CITY_SIDE := Rect2(71, -156, 16, 20)      ## 왕의 길이 큰 도시의 땅에서 넘어오는 곳
const BLOCK := 104                       ## 부딪히는 면 한 장의 폭
const FIRM := 170.0                      ## 이 안의 땅에 부딪히는 면을 깐다
const SPOTS := [["무너진 망루", WildThings.TOWER, 22.0], ["선돌 언덕", WildThings.STONES, 20.0], ["불탄 농가", WildThings.FARM, 22.0], ["옛 싸움터", WildThings.BATTLE, 26.0], ["천 년 나무", WildThings.GLADE, 16.0], ["바위굴", WildThings.CAVE, 20.0], ["강 위의 돌다리", Vector2(407, 11), 14.0]] + WildPlaces.SPOTS
## 넓은 고장의 이름. 위에 적은 자리에 들지 않을 때 쓴다
const REGIONS := [["붉은 꽃 언덕", Rect2(440, 3650, 400, 290)], ["창이 꽂힌 들", Rect2(330, 3160, 560, 500)], ["성채 밑의 바위산", Rect2(1560, 3240, 300, 300)], ["나무꾼 없는 숲", Rect2(1330, 2860, 814, 380)], ["오우거의 산", Rect2(1700, 3600, 444, 622)], ["옛 전쟁의 들", Rect2(64, 2900, 1240, 1322)], ["성채 너머", Rect2(1304, 2900, 840, 1322)], ["보랏빛 꽃 언덕", Rect2(180, 1840, 600, 470)], ["늙은 숲", Rect2(64, 1310, 560, 530)], ["버들 못", Rect2(930, 2470, 260, 200)], ["하얀 절벽", Rect2(1330, 1840, 814, 720)], ["실폭포 골짜기", Rect2(1230, 1560, 300, 280)], ["하얀 언덕", Rect2(1330, 1310, 814, 1560)], ["나루 들", Rect2(780, 1310, 550, 900)], ["강 건너 풀밭", Rect2(64, 1310, 2080, 1560)], ["거울 호수", Rect2(836, 470, 300, 290)], ["포도 언덕", Rect2(1200, 520, 480, 400)], ["깊은 골짜기", Rect2(64, 270, 480, 1040)], ["호숫가 들", Rect2(544, 270, 600, 1040)], ["붉은 바위 언덕", Rect2(1144, 270, 1000, 1040)], ["하늘 호수", Rect2(1040, -1370, 250, 230)], ["카르둔 고갯길", Rect2(820, -1810, 260, 460)], ["구름 목장", Rect2(1330, -1480, 814, 520)], ["은빛 골짜기", Rect2(64, -1500, 560, 730)], ["늑대 숲", Rect2(624, -1130, 640, 360)], ["눈 덮인 산", Rect2(64, -1810, 2080, 330)], ["높은 등성이", Rect2(64, -1810, 2080, 1040)], ["왕의 길 고갯목", Rect2(64, -300, 200, 170)], ["북쪽 언덕", Rect2(64, -770, 546, 420)], ["아우렌 강가", Rect2(1186, -770, 110, 1040)], ["황금 들", Rect2(604, -560, 582, 830)], ["북쪽 숲", Rect2(604, -770, 582, 210)], ["카르둔 산기슭", Rect2(1880, -770, 264, 1040)], ["강 건너 황무지", Rect2(1296, -770, 584, 1040)]]

static var here: Wilds
static var heights: Image

var plan: Dictionary = load(FOLDER + "plan.json").data
var ground: ShaderMaterial
var plants := {}                 ## 종류마다의 숫자(WildTrees)
var maps := {}                   ## 땅과 풀이 함께 읽는 그림

static var shade: Image          ## 낙엽이 덮인 정도(R). 깊은 숲이 어디인지 여기서 읽는다

var _told := 0.0
var _firm := {}                  # 깔아 둔 부딪히는 면
var _trod := Vector2.INF
var _crossed := false
var _player: Node3D


func _init() -> void:
	here = self


func _ready() -> void:
	name = "Wilds"
	heights = HeightPack.open(FOLDER + "height.res")
	maps = {"height_tex": ImageTexture.create_from_image(heights)}
	for part: String in ["relief", "cover", "sunny", "path", "crop"]:
		maps[part + "_tex"] = load(FOLDER + "textures/%s.png" % part)
	shade = (maps.cover_tex as Texture2D).get_image()
	if shade.is_compressed():
		shade.decompress()
	shade.resize(520, 1508)
	var bed: Resource = load(FOLDER + "plants.res")
	for kind: String in bed.get_meta_list():
		plants[kind] = bed.get_meta(kind)
	_lay_ground()
	_lay_water()
	_lay_join()
	add_child(Country.new())
	add_child(WildGrass.new())
	add_child(WildGrass.new(true))
	add_child(WildGrass.new(false, false, true))
	add_child(WildTrees.new())
	add_child(WildThings.new())
	add_child(WildPlaces.new())
	var apart := Node.new()           # 궤짝은 굴 안에도 있다. 바깥을 가리는 동안에도 보이게 떼어 둔다
	apart.add_child(WildHoard.new())
	apart.add_child(HiddenPlaces.new())
	apart.add_child(RoadCamps.new())
	apart.add_child(RoadFolk.new())
	apart.add_child(FenCrypt.new())
	add_child(apart)
	add_child(WildGather.new())
	add_child(Toad.new())
	add_child(SouthHerd.new())
	add_child(Boars.new())
	add_child(IbexHerd.new())
	add_child(WolfPack.new())
	add_child(Ferry.new())
	add_child(HotSpring.new())
	add_child(Waterfall.new())
	add_child(WhiteLand.new())
	add_child(WarLand.new())
	add_child(WoodLand.new())
	add_child(WindLand.new())
	add_child(RiverLand.new())
	add_child(LordLand.new())
	add_child(FenReeds.new())
	add_child(FenLand.new())
	add_child(Stilts.new())
	add_child(Mire.new())
	add_child(ReedFerry.new())
	add_child(LordFoes.new())
	add_child(FenFoes.new())
	add_child(Joust.new())
	add_child(Hawking.new())
	add_child(RiverJobs.new())
	add_child(WoodFoes.new())
	add_child(WindFoes.new())
	add_child(RiverFoes.new())
	add_child(Flock.new())
	add_child(OldWar.new())
	add_child(MereFishing.new())


## 이 땅에 들어섰는가. 마을 쪽 비탈도 들어간다
static func holds(at: Vector3) -> bool:
	if at.x > AREA.position.x and at.x < AREA.end.x and at.z > AREA.position.y and at.z < AREA.end.y:
		return at.x > WEST or at.x > CITY_SIDE.position.x and at.z < CITY_SIDE.end.y and at.z > CITY_SIDE.position.y or not Country.TOWN.has_point(Vector2(at.x, at.z))
	return Country.open(at)


## 나라의 밑땅이 아니라 촘촘하게 지은 네모 안인가
static func fine(x: float, z: float) -> bool:
	return x >= AREA.position.x and x <= AREA.end.x and z >= AREA.position.y and z <= AREA.end.y


static func height(x: float, z: float) -> float:
	if not fine(x, z) and Country.open(Vector3(x, 0, z)):
		return Country.height(x, z)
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
	if not fine(at.x, at.z):
		return Country.here.look_at_map("m", at.x, at.z).r
	var c := clampi(int((at.x - AREA.position.x) / AREA.size.x * shade.get_width()), 0, shade.get_width() - 1)
	var r := clampi(int((at.z - AREA.position.y) / AREA.size.y * shade.get_height()), 0, shade.get_height() - 1)
	return shade.get_pixel(c, r).r


## 밟고 있는 바닥. 땅보다 높으면 돌을 쌓은 것 위다
static func floor_at(at: Vector3) -> String:
	if FenCrypt.inside:
		return "stone"
	return "stone" if at.y > height(at.x, at.z) + 0.22 else "earth"


## 어디쯤인지 읽는 이름
static func name_at(at: Vector3) -> String:
	if not fine(at.x, at.z):
		return Country.name_at(at)
	var flat := Vector2(at.x, at.z)
	for one: Array in SPOTS:
		if flat.distance_to(one[1]) < one[2]:
			return one[0]
	var hidden := HiddenPlaces.name_at(at) + RoadCamps.name_at(at)
	if hidden:
		return hidden
	for one: Array in REGIONS:
		if (one[1] as Rect2).has_point(flat):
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
	add_child(LandTiles.new(AREA, heights, ground))


## 둘레의 땅에만 부딪히는 면을 깐다. 멀어진 것은 한참 더 가야 걷는다
func firm(at: Vector3, reach := FIRM) -> void:
	var flat := Vector2(at.x, at.z)
	if flat.distance_to(_trod) < 12.0 and reach == FIRM:
		return
	_trod = flat
	for r in int(AREA.size.y) / BLOCK:
		for c in int(AREA.size.x) / BLOCK:
			var key := Vector2i(c, r)
			var box := Rect2(AREA.position + Vector2(key) * BLOCK, Vector2(BLOCK, BLOCK))
			var away := flat.distance_to(flat.clamp(box.position, box.end))
			if away < reach and not _firm.has(key):
				var shape := HeightMapShape3D.new()
				shape.map_width = BLOCK + 1
				shape.map_depth = BLOCK + 1
				shape.map_data = heights.get_region(Rect2i(key * BLOCK, Vector2i(BLOCK + 1, BLOCK + 1))).get_data().to_float32_array()
				var floor_ := CollisionShape3D.new()
				floor_.shape = shape
				var body := StaticBody3D.new()
				body.position = Vector3(box.get_center().x, 0, box.get_center().y)
				body.add_child(floor_)
				add_child(body)
				_firm[key] = body
			elif away > FIRM * 2.0 and _firm.has(key):
				_firm[key].queue_free()
				_firm.erase(key)


## 도시의 성문 앞에서 왕의 길까지 잇는 흙길(art/wilds/join.py). 그 둘레의 밟는 땅과, 해자 쪽을 막는 벽도 함께 둔다
func _lay_join() -> void:
	var model: Node = load(FOLDER + "models/join.glb").instantiate()
	add_child(model)
	var look := ShaderMaterial.new()
	look.shader = load(FOLDER + "shaders/join.gdshader")
	look.set_shader_parameter("gravel_tex", load("res://mountain/textures/gravel.webp"))
	look.set_shader_parameter("gravel_detail", load("res://mountain/textures/gravel_n.webp"))
	var body := StaticBody3D.new()
	add_child(body)
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if String(node.name).ends_with("turf"):      # 숲의 땅과 벌판 사이를 메우는 풀밭. 보이기만 한다
			var turf := ShaderMaterial.new()
			turf.shader = load(FOLDER + "shaders/turf.gdshader")
			turf.set_shader_parameter("turf_tex", load("res://mountain/textures/turf.webp"))
			node.material_override = turf
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		var shape: ConcavePolygonShape3D = node.mesh.create_trimesh_shape()
		shape.backface_collision = true
		var solid := CollisionShape3D.new()
		solid.shape = shape
		body.add_child(solid)
		if String(node.name).ends_with("road"):
			node.material_override = look
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = 260.0
		else:
			node.queue_free()


const WATER_SWAP := 900.0        ## 이보다 멀면 80m로 토막 난 물을 그리지 않는다


func _lay_water() -> void:
	var sheets: Array[Node] = []
	for file: String in ["water", "water_white", "water_war", "water_far"]:          # 뒤의 둘은 하얀 절벽과 나루, 옛 전쟁의 들의 물(art/wilds/white_sow.py, war_sow.py)
		var model: Node = load(FOLDER + "models/%s.glb" % file).instantiate()
		add_child(model)
		sheets.append_array(model.find_children("*", "MeshInstance3D", true, false))
	var looks := {}
	for kind: String in ["river", "lake", "lane", "marsh"]:
		var look := ShaderMaterial.new()
		look.shader = load({"river": "res://forest/shaders/water.gdshader", "lake": FOLDER + "shaders/lake.gdshader", "marsh": FOLDER + "shaders/lake.gdshader", "lane": FOLDER + "shaders/lane.gdshader"}[kind])
		if kind == "river":
			look.set_shader_parameter("open", 0.9)
			look.set_shader_parameter("broad", 1.0)
		elif kind == "lane":
			look.set_shader_parameter("gravel_tex", load("res://mountain/textures/gravel.webp"))
			look.set_shader_parameter("gravel_detail", load("res://mountain/textures/gravel_n.webp"))
		looks[kind] = look
	for node: MeshInstance3D in sheets:
		node.material_override = looks[String(node.name).get_slice("__", 0)]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.lod_bias = 100.0
		if String(node.name).contains("__far_"):      # 먼 데서는 이어 붙여 점을 던 것만 그린다(art/wilds/water_far.py). 덩이의 크기만큼 겹쳐 두어 틈이 없다
			node.visibility_range_begin = WATER_SWAP - 300.0
			node.position.y -= 0.03
		else:
			node.visibility_range_end = WATER_SWAP


## 물의 높이. 물이 없는 곳이면 -INF
static func water_at(at: Vector3) -> float:
	if at.y < -24.0 and FenCrypt.holds(at):          # 기운 종탑 밑의 잠긴 예배당
		return FenCrypt.AT.y + FenCrypt.WATER
	var level := Country.water_at(at)
	if level > -INF or not fine(at.x, at.z):
		return level
	var lake: Array = here.plan.lake
	if Vector2(at.x - lake[0], at.z - lake[1]).length() < lake[2] + 14.0:
		return lake[3] if height(at.x, at.z) < lake[3] else -INF
	var marsh: Array = here.plan.marsh
	if Vector2(at.x - marsh[0], at.z - marsh[1]).length() < marsh[2] + 40.0:
		return marsh[3] if height(at.x, at.z) < marsh[3] else -INF
	var tarn: Array = here.plan.tarn
	if Vector2(at.x - tarn[0], at.z - tarn[1]).length() < tarn[2] and height(at.x, at.z) < tarn[3]:
		return tarn[3]
	var mere: Array = here.plan.mere
	if Vector2(at.x - mere[0], at.z - mere[1]).length() < mere[2] and height(at.x, at.z) < mere[3]:
		return mere[3]
	for name: String in here.plan.waters:
		var half: float = here.plan.waters[name][0]
		var line: Array = here.plan.waters[name][1]
		if not _span(name).grow(half + 2.0).has_point(Vector2(at.x, at.z)):
			continue
		var i := _beside(name, line, at)
		if Vector2(at.x - line[i], at.z - line[i + 2]).length() < half + 1.0:
			return line[i + 1] if height(at.x, at.z) < line[i + 1] else -INF
	return -INF


static var _spans := {}          # 물길마다의 네모. 멀리 있는 물길은 살피지 않는다


static func _span(name: String) -> Rect2:
	if not _spans.has(name):
		var line: Array = here.plan.waters[name][1]
		var box := Rect2(line[0], line[2], 0, 0)
		for i in range(0, line.size(), 3):
			box = box.expand(Vector2(line[i], line[i + 2]))
		_spans[name] = box
	return _spans[name]


static var _last := {}           # 물길마다 마지막으로 찾은 자리. 곁에서부터 다시 찾는다


## 물길에서 가장 가까운 자리의 번호
static func _beside(name: String, line: Array, at: Vector3) -> int:
	var best := 0
	var least := INF
	var before: Array = _last.get(name, [Vector2.INF, 0])
	var flat := Vector2(at.x, at.z)
	var from := 0
	var upto := line.size()
	if flat.distance_to(before[0]) < 4.0:
		from = maxi(before[1] - 24, 0)
		upto = mini(before[1] + 27, line.size())
	for i in range(from, upto, 3):
		var away := Vector2(flat.x - line[i], flat.y - line[i + 2]).length_squared()
		if away < least:
			least = away
			best = i
	_last[name] = [flat, best]
	return best


## 물소리가 들리는 정도. 호수는 물가에서만 찰랑인다
static func murmur(at: Vector3) -> float:
	var least := 1e6
	for name: String in here.plan.waters:
		if not _span(name).grow(46.0).has_point(Vector2(at.x, at.z)):
			continue
		var line: Array = here.plan.waters[name][1]
		var wide: float = maxf(here.plan.waters[name][0] - 4.0, 0.0)
		for i in range(0, line.size(), 9):
			least = minf(least, pow(maxf(Vector2(at.x - line[i], at.z - line[i + 2]).length() - wide, 0.0), 2.0))
	var lake: Array = here.plan.lake
	var shore := absf(Vector2(at.x - lake[0], at.z - lake[1]).length() - lake[2])
	var mere: Array = here.plan.mere
	if Vector2(at.x - mere[0], at.z - mere[1]).length() < mere[2] + 20.0:
		shore = minf(shore, 4.0 + 5.0 * maxf(at.y - mere[3] - 0.8, 0.0))
	return maxf(1.0 - smoothstep(3.0, 34.0, sqrt(least)), 0.35 * (1.0 - smoothstep(4.0, 22.0, shore)))


## 세상의 끝에서 멈추게 한다
func _physics_process(delta: float) -> void:
	_told -= delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var at := _player.global_position
	if not holds(at) and at.x < WEST + 4.0:
		if at.x > 40.0:
			firm(at)
		return
	if AREA.grow(FIRM).has_point(Vector2(at.x, at.z)):
		firm(at)
	if not _crossed and at.x > 168.0:
		_crossed = true
		get_tree().call_group("notebook", "learn", "wilds")
	var out := Country.here.limit(at)
	if at.x > AREA.position.x and at.x < 100.0 and (at.z < 0.0 or at.z > 70.0) and Country.TOWN.has_point(Vector2(at.x, at.z)) and not (at.z < CITY_SIDE.end.y - 4.0 and at.z > CITY_SIDE.position.y + 2.0):
		out.x = -1.0
	var deep := depth(at)
	if deep > 1.0 and not _player.swim.able():                     # 말을 탔거나 짐을 들었으면 더 깊은 쪽으로는 가지 않는다
		out += Vector3(height(at.x - 1.0, at.z) - height(at.x + 1.0, at.z), 0, height(at.x, at.z - 1.0) - height(at.x, at.z + 1.0)).normalized()
		if _told < 0.0:
			_told = 20.0
			get_tree().call_group("notice", "tell", "말이 깊은 물을 겁낸다." if _player.riding.is_on() else "이대로는 헤엄칠 수 없다.")
		_player.bound = out.normalized()
		return
	_player.bound = out.normalized()
	if out and _told < 0.0:
		_told = 20.0
		get_tree().call_group("notice", "tell", "이 너머는 아직 가 본 사람이 없다. 돌아가자.")
