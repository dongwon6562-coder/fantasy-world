extends Node3D
## 골목과 마을 광장. glb로 들어온 조각에 재질을 입힌다.
## 모형, 라이트맵, 텍스처는 art/alley와 art/square의 스크립트가 만든다.

const TEXTURES := "res://alley/textures/"
const SHADERS := "res://alley/shaders/"
const FOLDERS := [TEXTURES, "res://bakery/textures/", "res://inn/textures/", "res://lower/textures/", "res://city/textures/", "res://people/textures/"]     ## 재질 그림을 찾는 차례
const PLACES := {"alley": TEXTURES, "square": "res://square/textures/", "lower": "res://lower/textures/"}           ## 저마다 구운 빛이 따로 있는 곳

## 재질 이름: [텍스처, 셰이더 값]
const SURFACES := {
	"stone": ["stone", {tint = Color(1.0, 0.93, 0.82), grime = 0.9, saturation = 0.9}],
	"stone2": ["stone2", {tint = Color(0.88, 0.80, 0.70), grime = 0.75, saturation = 0.85}],
	"rock": ["rock", {tint = Color(0.92, 0.82, 0.68), grime = 0.8, saturation = 0.9}],
	"plaster": ["plaster", {tint = Color(1.0, 0.90, 0.74), grime = 0.45}],
	"timber": ["timber", {tint = Color(0.46, 0.365, 0.285), normal_depth = 1.2}],
	"plank": ["plank", {tint = Color(1.0, 0.86, 0.70)}],
	"tile": ["clay", {tint = Color(2.1, 2.3, 2.6), saturation = 0.35, roughness_scale = 0.9}],
	"tileflat": ["clay", {tint = Color(0.75, 0.42, 0.3)}],
	"linen": ["linen", {tint = Color(0.92, 0.88, 0.80)}],
	"sack": ["sack", {tint = Color(1.0, 0.92, 0.78)}],
	"rope": ["sack", {tint = Color(0.95, 0.85, 0.65)}],
	"dark": ["mud", {tint = Color(0.04, 0.035, 0.03)}],
	"water": ["mud", {tint = Color(0.05, 0.06, 0.055), roughness_scale = 0.12, normal_depth = 0.1}],
	"wicker_basket_01": ["wicker_basket_01", {tint = Color(1.7, 1.6, 1.4)}],
	"brass_pot_01": ["brass_pot_01", {metal = 0.7}],
	"yellow_onion": ["yellow_onion", {tint = Color(0.80, 0.78, 0.70), saturation = 0.8}],
	"wooden_bowl_02": ["wooden_bowl_02", {tint = Color(0.95, 0.85, 0.78), saturation = 0.6}],
	"roofing": ["roofing", {grime = 0.25, slated = 1.0}],
	"ceramic_jug": ["plaster", {tint = Color(0.46, 0.27, 0.17), roughness_scale = 0.45, normal_depth = 0.6}],
	"crust": ["crust", {}], "crust_long": ["crust_long", {}],
	"straw": ["straw", {tint = Color(0.92, 0.84, 0.68)}],
	"bark_block": ["bark", {tint = Color(1.0, 0.9, 0.8)}],
	"steel": ["timber", {tint = Color(0.34, 0.34, 0.36), metal = 0.35, roughness_scale = 0.55, saturation = 0.05, normal_depth = 0.4}],
	"iron": ["timber", {tint = Color(0.20, 0.19, 0.19), metal = 0.1, roughness_scale = 1.0, saturation = 0.1}],
}
const PLANTS := {
	"leafcard": {falls = 1.0, tint = Color(0.80, 0.70, 0.56), translucency = 0.50, sway = 0.07, dry_amount = 0.45, card_fade = 0.5, through = 0.5, ambient = 1.25, normal_depth = 1.1},
	"grasscard": {grassy = 1.0, tint = Color(0.95, 0.88, 0.55), translucency = 0.35, sway = 0.09, dry_amount = 0.55, ambient = 1.5,
		alpha_boost = 5.0, through = 0.6, card_fade = 0.3},
	"ivy": {tint = Color(0.44, 0.46, 0.30), translucency = 0.5, sway = 0.02, dry_amount = 0.35, day_calm = 0.34},
	"grass_medium_01": {grassy = 1.0, tint = Color(0.85, 0.85, 0.55), ambient = 2.2, through = 0.4, alpha_boost = 7.0, translucency = 0.4, sway = 0.05},
	"grass_bermuda_01": {grassy = 1.0, tint = Color(0.9, 0.95, 0.6), ambient = 2.0, through = 0.4, alpha_boost = 7.0, translucency = 0.35, sway = 0.03},
	"fern_02": {translucency = 0.7, sway = 0.03},
	"celandine_01": {withers = 1.0, translucency = 0.5, sway = 0.015, dry_amount = 0.2},
	"periwinkle_plant": {withers = 1.0, translucency = 0.5, sway = 0.02, dry_amount = 0.0},
	"dandelion_01": {withers = 1.0, translucency = 0.5, sway = 0.02, dry_amount = 0.1},
	"nettle_plant": {translucency = 0.6, sway = 0.03, dry_amount = 0.2},
	"weed_plant_02": {translucency = 0.4, sway = 0.01, dry_amount = 0.2},
	"wheat": {withers = 1.0, tint = Color(0.80, 0.72, 0.58), translucency = 0.45, sway = 0.10, dry_amount = 0.15, ambient = 1.4, alpha_boost = 5.0, through = 0.7, card_fade = 0.25, day_calm = 0.05},
	"cabbage": {tint = Color(0.62, 0.70, 0.62), translucency = 0.35, sway = 0.0, dry_amount = 0.10, ambient = 1.25, through = 0.7},
}
## 이 거리보다 먼 작은 풀은 그리지 않는다
const PLANT_DISTANCE := 34.0
## 덩굴과 꽃 무더기는 가장자리가 이보다 멀면 성긴 잎으로 바꿔 그린다
const THIN_FROM := 7.0
## 작은 물건은 이 거리까지만 그린다
## 가판 위의 자잘한 물건. 그림자는 구운 빛에 들어 있어 실시간으로는 드리우지 않는다
const TRINKETS := ["food_apple_01", "yellow_onion", "wicker_basket_01", "ceramic_pot", "wooden_bowl_02", "carved_wooden_plate", "brass_pot_01", "iron", "rope", "water", "dark"]
const SMALL := ["props", "bench", "cart", "stalls"]
const SMALL_DISTANCE := 48.0
## 그림자는 가장자리가 부드러워 모습보다 훨씬 간단해도 티가 나지 않는다
const SHADE_DETAIL := 0.3
const DAY_SUN := Color(0.963, 0.929, 0.866)          ## 한낮의 햇빛. art/alley/day.py의 SUN과 같다
const MORNING_SKY := Vector3(0.80, 0.62, 0.56)      ## 해가 낮을 때 낮의 빛에 곱하는 빛깔
const LIVING_LAYER := 2          ## 밤에 등불의 실제 빛을 받는 것들
## 등불과 불 켜진 창: [자리, 닿는 거리]
const LAMPS := [[Vector3(2.17, 1.88, 19.6), 5.0], [Vector3(-11.75, 1.7, 16.93), 4.5], [Vector3(-11.44, 1.8, 25.97), 4.5], [Vector3(4.84, 2.0, 31.37), 4.5],
	[Vector3(11.73, 1.75, 16.53), 4.5], [Vector3(11.7, 1.65, 26.81), 4.5], [Vector3(-1.42, 1.75, -10.32), 5.0], [Vector3(1.0, 1.35, -16.2), 5.0], [Vector3(-1.35, 1.45, -7.5), 3.0],
	[Vector3(-4.47, 0.55, -33.67), 4.5],
	[Vector3(22.09, 1.84, 18.98), 4.5], [Vector3(26.33, 1.80, 25.71), 4.5], [Vector3(33.96, 1.56, 20.82), 4.5], [Vector3(49.66, 0.98, 21.98), 4.5], [Vector3(34.10, 1.56, 30.87), 4.5], [Vector3(45.74, 1.15, 29.67), 4.5], [Vector3(41.61, 1.32, 22.15), 4.5]]

@onready var _sun: DirectionalLight3D = $Sun

var _materials := {}
var _shade := StandardMaterial3D.new()
var _plants := {}                # 풀: 가장 멀리 보이는 거리
var _lights := {}                # 곳마다 노을, 밤, 낮에 구운 빛의 파일
var _people: Array[MeshInstance3D] = []
var _lamps: Array[OmniLight3D] = []
var _leaves: Array[MeshInstance3D] = []   # 투명한 가장자리가 있는 잎과 풀
var _sort_in := 0.0
var _height := 0.0               # 산에 올라온 정도
var _fen := 0.0
var _cloud := -1.0               # 마지막으로 빛에 반영한 구름과 안개


func _ready() -> void:
	for place: String in PLACES:
		_take_light(place, PLACES[place])
	_dress($Static, "alley")
	_dress($Nature, "alley")
	_dress($Square/Static, "square")
	_dress($Square/Nature, "square")
	_dress($Lower/Static, "lower")
	_dress($Lower/Nature, "lower")
	_add_collision($Collision)
	_add_collision($Square/Collision)
	_add_collision($Lower/Collision)
	_add_lamps()
	Day.changed.connect(_follow_time)
	_follow_time()
	add_to_group("quality")
	set_quality(Quality.LEVELS[Quality.level])
	Title.raise(self)


func _take_light(place: String, folder: String) -> void:
	_lights[place] = {}
	for time: String in ["lightmap", "nightmap", "daymap"]:
		_lights[place][time] = folder + time + ".res"


## 나중에 불러오는 곳(큰 도시)에 재질을 입힌다
func dress_place(root: Node3D, place: String, folder: String) -> void:
	_take_light(place, folder)
	_dress(root.get_node("Static"), place)
	_dress(root.get_node("Nature"), place)
	for node: VisualInstance3D in root.get_node("Nature").find_children("*", "MeshInstance3D", true, false):
		node.layers |= LIVING_LAYER


## 축제의 물건에 재질을 입힌다. 광장도 이때부터 축제의 빛을 받는다
func dress_festival(root: Node3D, folder: String) -> void:
	_take_light("festival", folder)
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var key := String(node.name).get_slice("__", 0)
		if key not in ["paper", "flag"]:
			node.material_override = _material(key, "festival")
	for id: String in _materials:
		for place: String in ["festival", "square"]:
			if id.ends_with("/" + place) and _materials[id].shader.resource_path.get_file() in ["surface.gdshader", "street.gdshader"]:
				_materials[id].set_shader_parameter("feastmap", load(folder + "feast_" + place + ".res"))
				_materials[id].set_shader_parameter("feasting", 1.0)


func undress_festival() -> void:
	for id: String in _materials.keys():
		if id.ends_with("/square"):
			_materials[id].set_shader_parameter("feasting", 0.0)
			_materials[id].set_shader_parameter("feastmap", null)
		elif id.ends_with("/festival"):
			_materials.erase(id)
	_lights.erase("festival")


## 내려놓은 곳의 재질과 구운 빛을 잊어 메모리를 돌려준다
func forget_place(root: Node3D, place: String) -> void:
	_leaves = _leaves.filter(func(leaf: MeshInstance3D) -> bool: return is_instance_valid(leaf) and not root.is_ancestor_of(leaf))
	for plant: MeshInstance3D in _plants.keys():
		if root.is_ancestor_of(plant):
			_plants.erase(plant)
	for id: String in _materials.keys():
		if id.ends_with("/" + place):
			_materials.erase(id)
	_lights.erase(place)


## 엔진은 투명한 물체를 먼 것부터 그린다. 잎은 가까운 것부터 그려야 뒤에 가려진 잎을 건너뛸 수 있어서 순서를 뒤집는다.
func _process(delta: float) -> void:
	if absf(Weather.overcast + _haze() * 2.0 - _cloud) > 0.004 or absf(FenLand.mist - _fen) > 0.004:
		_fen = FenLand.mist
		_follow_time()
	_sort_in -= delta
	var camera := get_viewport().get_camera_3d()
	if _sort_in > 0.0 or camera == null:
		return
	_sort_in = 0.25
	var eye := camera.global_position
	var height := smoothstep(15.0, 70.0, eye.y)
	if absf(height - _height) > 0.02:
		_height = height
		_follow_time()
	for leaf in _leaves:
		leaf.sorting_offset = 2.0 * eye.distance_to(leaf.global_transform * leaf.get_aabb().get_center())


## 풀이 보이는 거리와 그림자 거리를 화질 단계에 맞춘다
func set_quality(now: Dictionary) -> void:
	_sun.directional_shadow_max_distance = now.far
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if now.near else DirectionalLight3D.SHADOW_ORTHOGONAL
	for person in _people:   # 가까운 사람은 화질이 낮아져도 그대로 둔다. 다 먹은 빵처럼 사라진 것도 있다
		if is_instance_valid(person):
			person.lod_bias = now.detail * (0.45 if person.name.begins_with("hair") else 0.8)
	for plant: MeshInstance3D in _plants:
		plant.visibility_range_end = _plants[plant] * now.grass


## 등불과 창에서 나오는 실제 빛. 벽과 길에는 이미 구워 넣었으므로 풀과 사람에게만 닿는다.
func _add_lamps() -> void:
	for spot in LAMPS:
		var lamp := OmniLight3D.new()
		lamp.position = spot[0]
		lamp.light_color = Color(1.0, 0.60, 0.28)
		lamp.omni_range = spot[1]
		lamp.omni_attenuation = 1.3
		lamp.light_cull_mask = LIVING_LAYER
		lamp.distance_fade_enabled = true      # 멀리 있는 등불은 풀과 사람을 비추지 않아도 티가 나지 않는다
		lamp.distance_fade_begin = 18.0
		lamp.distance_fade_length = 6.0
		lamp.add_to_group("street_lamps")
		add_child(lamp)
		_lamps.append(lamp)
	for root: Node in [$Nature, $Square/Nature, $Lower/Nature, $Baker, $Neighbor, $Innkeeper, $BreadStand]:
		for node: VisualInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			node.layers |= LIVING_LAYER
			if root not in [$Nature, $Square/Nature, $Lower/Nature] and not node.is_in_group("light"):
				_people.append(node)


## 해가 하늘을 가로지르고, 지면 어스름을 지나 달빛이 같은 쪽에서 비친다
func _follow_time() -> void:
	if not is_inside_tree():
		return
	var night: float = Day.night
	var light: float = Day.light
	var up := smoothstep(2.0, 32.0, Day.sun().y)            # 해가 얼마나 높은가
	RenderingServer.global_shader_parameter_set("night", night)
	RenderingServer.global_shader_parameter_set("daylight", light)
	RenderingServer.global_shader_parameter_set("day_tint", MORNING_SKY.lerp(Vector3.ONE, up))
	var sunlight := 1.0 - smoothstep(0.0, 0.6, night)
	var moonlight := smoothstep(0.6, 1.0, night)
	if moonlight > 0.0:
		_aim(Day.DUSK_SUN)
		_sun.light_color = Color(0.62, 0.74, 1.0)
	else:
		_aim(Day.sun())
		var dusk := Color(1, 0.72, 0.43).lerp(Color(1.0, 0.38, 0.16), smoothstep(0.0, 0.5, night))
		_sun.light_color = dusk.lerp(Color(1.0, 0.60, 0.34).lerp(DAY_SUN, up), light)
		sunlight *= lerpf(1.0, smoothstep(-0.5, 9.0, Day.sun().y), light)
	var cloud: float = Weather.overcast
	_cloud = cloud + _haze() * 2.0
	var clear := 1.0 - smoothstep(0.0, 0.62, cloud)
	sunlight *= clear
	_sun.light_energy = 5.0 * sunlight + 0.42 * moonlight * clear
	var shine := _sun.light_color.srgb_to_linear() * (5.0 * sunlight)
	RenderingServer.global_shader_parameter_set("sunshine", Vector3(shine.r, shine.g, shine.b))
	if clear <= 0.0:       # 구름 낀 날의 빛은 머리 위에서 고르게 내려온다. 발밑의 옅은 그늘만 남긴다
		_sun.rotation = Vector3(-deg_to_rad(78.0), PI - deg_to_rad(Day.sun().x), 0.0)
		_sun.light_color = Color(0.86, 0.93, 1.0)
		_sun.light_energy = smoothstep(0.62, 1.0, cloud) * lerpf(lerpf(0.34, 0.05, night), 0.62, light)
	for lamp in _lamps:
		lamp.light_energy = 1.4 * smoothstep(0.15, 0.8, night) * (1.0 - light)
		lamp.visible = lamp.light_energy > 0.0
	var world: Environment = $Environment.environment
	world.sky.sky_material.set_shader_parameter("dawn", 1.0 if Day.part in [3, 4] else 0.0)
	var haze := Color(0.95, 0.52, 0.33).lerp(Color(0.10, 0.13, 0.22), smoothstep(0.0, 0.8, night))
	world.fog_light_color = haze.lerp(Color(0.92, 0.66, 0.50).lerp(Color(0.66, 0.78, 0.95), up), light)
	world.fog_light_energy = lerpf(lerpf(0.5, 0.35, night), 0.72, light)
	world.fog_density = lerpf(0.003, lerpf(0.0045, 0.0016, up), light)      # 아침에는 엷은 안개가 낀다
	world.fog_density *= lerpf(1.0, 0.35, _height)                         # 산에 오르면 안개가 발밑에 깔린다
	world.fog_light_color = world.fog_light_color.lerp(Color(0.72, 0.50, 0.52), 0.65 * _height * (1.0 - night) * (1.0 - light))
	var mist: float = maxf(_haze(), FenLand.mist) * (1.0 - 0.45 * night)
	var pale := Color(0.80, 0.84, 0.90).lerp(Color(0.62, 0.60, 0.66), (1.0 - light) * (1.0 - night)).lerp(Color(0.16, 0.19, 0.26), night)
	world.fog_light_color = world.fog_light_color.lerp(pale, maxf(cloud, mist))
	world.fog_density = lerpf(world.fog_density, 0.048, mist * mist)
	world.fog_sky_affect = lerpf(0.1, 0.92, mist * mist)
	world.fog_sun_scatter = 0.12 * clear
	world.tonemap_exposure = lerpf(lerpf(1.0, 1.45, smoothstep(0.3, 1.0, night)), 1.0, light)   # 어둠에 눈이 익는다
	world.adjustment_saturation = lerpf(lerpf(lerpf(1.12, 1.0, night), 1.08, light), 0.96, cloud)


## 안개와, 자욱하게 내리는 눈이 먼 데를 가리는 정도
func _haze() -> float:
	return maxf(Weather.mist, 0.50 * Weather.snowfall)


## 해나 달이 있는 쪽으로 빛을 돌린다. x는 골목 방향에서 오른쪽으로 잰 각도, y는 높이
func _aim(at: Vector2) -> void:
	_sun.rotation = Vector3(-deg_to_rad(at.y), PI - deg_to_rad(at.x), 0.0)
	RenderingServer.global_shader_parameter_set("sun_direction", _sun.global_basis.z)


func _dress(root: Node, place: String) -> void:
	var shades := _twins(place, "shade") if root.name == "Static" else {}
	var thins := _twins(place, "thin") if root.name == "Nature" else {}
	var woods := _twins(place, "wood") if root.name == "Nature" and place != "city" else {}      # 멀리 있는 나무와 나무의 그림자(art/light/wood.gd)
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var parts := String(node.name).split("__")
		var key := parts[0]
		var group := parts[1].get_slice("_", 0)   # "grass_2"의 번호는 구간일 뿐이다
		node.material_override = _material(key, place)
		node.lod_bias = 0.4 if group in ["far", "land"] else 1.0 if group in SMALL or key == "tile" else 0.5
		if PLANTS.has(key) or key.begins_with("bark_") and key != "bark_block":
			_leaves.append(node)
		if group in SMALL:
			node.visibility_range_end = SMALL_DISTANCE
		if group == "wallback":   # 보이지 않는 성긴 뒷면이 그림자를 맡는다
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		elif key == "stone" and group == "walls" or key in TRINKETS:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif PLANTS.has(key) and group in ["grass", "plants", "meadow", "crop"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_plants[node] = PLANT_DISTANCE * (1.5 if group in ["meadow", "crop"] else 1.0)
		elif key in ["tile", "roofing", "pool", "ivy", "glass", "lampglass", "land", "castle", "soil", "ember"] or group in ["far", "street"] or key == "grasscard" \
				or (group == "yard" and key.ends_with("branches")):   # 마당 나무의 그림자는 잎과 줄기로 충분하다
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif shades.has(String(node.name)):   # 그림자는 간단한 모형이 대신 드리운다
			var shade := MeshInstance3D.new()
			shade.mesh = shades[String(node.name)]
			shade.material_override = _shade
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			shade.visibility_range_end = node.visibility_range_end
			shade.lod_bias = SHADE_DETAIL
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(shade)
		if key == "leafcard" and thins.has(String(node.name)):
			if group == "far":       # 늘 멀리 있는 나무는 처음부터 솎은 잎만 쓴다
				node.mesh = thins[String(node.name)]
			else:                    # 가까운 나무도 그림자는 솎은 잎으로 충분하다
				_add_shade(node, thins[String(node.name)], node.lod_bias)
			continue
		if woods.has(String(node.name)):
			if group == "far":
				node.mesh = woods[String(node.name)]
			elif node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				_add_shade(node, woods[String(node.name)], node.lod_bias)
		if thins.has(String(node.name)):   # 멀리서는 잎을 솎아 키운 것으로 바꿔 그린다
			var thin := MeshInstance3D.new()
			thin.name = "thin"
			thin.mesh = thins[String(node.name)]
			thin.material_override = node.material_override
			thin.lod_bias = node.lod_bias
			thin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			thin.visibility_range_begin = THIN_FROM + thin.mesh.get_aabb().get_longest_axis_size() * 0.5
			node.visibility_range_end = thin.visibility_range_begin
			if _plants.has(node):
				_plants[thin] = _plants[node]
				_plants.erase(node)
			_leaves.append(thin)
			node.add_child(thin)


## 그림자만 드리우는 간단한 모형을 단다
func _add_shade(node: MeshInstance3D, mesh: Mesh, detail: float) -> void:
	var shade := MeshInstance3D.new()
	shade.name = "shade"
	shade.mesh = mesh
	shade.material_override = node.material_override
	shade.lod_bias = detail
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(shade)


## 같은 이름의 조각을 대신하는 모형. shade는 그림자만 드리우고(art/light/shade.py), thin은 멀리서 그리는 성긴 잎이다(art/light/thin.py)
func _twins(place: String, kind: String) -> Dictionary:
	var model: Node = load("res://%s/models/%s.%s" % [place, kind, "scn" if kind == "wood" else "glb"]).instantiate()
	var found := {}
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		found[String(node.name)] = node.mesh
	model.free()
	return found


func _material(key: String, place: String) -> ShaderMaterial:
	var id := key + "/" + place
	if not _materials.has(id):
		_materials[id] = _make_material(key, place)
	return _materials[id]


func _make_material(key: String, place: String) -> ShaderMaterial:
	var texture := key
	var shader := "surface"
	var values := {}
	if SURFACES.has(key):
		texture = SURFACES[key][0]
		values = SURFACES[key][1]
	elif PLANTS.has(key):
		shader = "foliage"
		values = PLANTS[key]
	elif key.begins_with("bark_"):
		shader = "foliage"
		texture = "bark_island_tree_01" if "island" in key else "bark_tree_small_02"
		values = {woody = 1.0, scaffold = 1.0 if "branches" in key else 0.0, translucency = 0.0, dry_amount = 0.0, sway = 0.07, tint = Color(0.42, 0.36, 0.30)}
	elif key == "cobble":
		shader = "street"
	elif key in ["glass", "lampglass"]:
		shader = "window"
		texture = ""
		values = {glow = 0.85 if key == "glass" else 1.6}
	elif key == "land":
		shader = "land"
		texture = "mud"
	elif key == "castle":
		shader = "castle"
		texture = ""
	elif key == "pool":
		return _plain(load("res://city/shaders/pool.gdshader"))
	elif key == "ember":
		return _plain(load("res://bakery/shaders/ember.gdshader"))
	elif key == "soil":
		return _soil(place)

	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + shader + ".gdshader")
	if shader == "foliage":
		if values.get("falls", 0.0) > 0.0:
			material.set_shader_parameter("twig_tex", load("res://weather/textures/twigs.webp"))
		material.render_priority = -1   # 연기나 빛 구슬은 잎 위에 겹쳐야 한다
	if texture:
		material.set_shader_parameter("albedo_tex", _picture(texture))
	if shader in ["surface", "street", "foliage"]:
		material.set_shader_parameter("detail_tex", _detail(texture))
	if shader in ["surface", "street"]:
		for time: String in _lights[place]:
			material.set_shader_parameter(time, load(_lights[place][time]))
	if shader == "street":
		material.set_shader_parameter("mud_tex", load(TEXTURES + "mud.webp"))
		material.set_shader_parameter("mud_detail", load(TEXTURES + "mud_n.webp"))
	if place == "city":
		material.set_shader_parameter("street", City.STREET_Y)
	for name: String in values:
		var value: Variant = values[name]
		if value is Color:
			value = Vector3(value.r, value.g, value.b)
		material.set_shader_parameter(name, value)
	return material


func _plain(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


## 아랫마을의 땅
func _soil(place: String) -> ShaderMaterial:
	var material := _plain(load("res://lower/shaders/soil.gdshader"))
	for picture: Array in [["grass", "res://forest/textures/litter"], ["mud", TEXTURES + "mud"], ["stone", TEXTURES + "cobble"]]:
		material.set_shader_parameter(picture[0] + "_tex", load(picture[1] + ".webp"))
		material.set_shader_parameter(picture[0] + "_detail", load(picture[1] + "_n.webp"))
	for time: String in _lights[place]:
		material.set_shader_parameter(time, load(_lights[place][time]))
	return material


func _picture(texture: String) -> Texture2D:
	for folder: String in FOLDERS:
		if ResourceLoader.exists(folder + texture + ".webp"):
			return load(folder + texture + ".webp")
	return null


func _detail(texture: String) -> Texture2D:
	var found := _picture(texture + "_n")
	return found if found else _picture("plank_n")


func _add_collision(root: Node) -> void:
	var mesh_node: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
	var shape := mesh_node.mesh.create_trimesh_shape()
	shape.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collider)
	add_child(body)
	root.queue_free()
