extends Node3D
## 노을 진 골목. glb로 들어온 조각에 재질을 입힌다.
## 모형, 라이트맵, 텍스처는 art/alley의 스크립트가 만든다.

const TEXTURES := "res://alley/textures/"
const SHADERS := "res://alley/shaders/"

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
	"iron": ["timber", {tint = Color(0.20, 0.19, 0.19), metal = 0.1, roughness_scale = 1.0, saturation = 0.1}],
}
const PLANTS := {
	"leafcard": {tint = Color(0.74, 0.62, 0.52), translucency = 0.34, sway = 0.07, dry_amount = 0.45, card_fade = 0.5, through = 0.5, ambient = 1.25, normal_depth = 1.1},
	"grasscard": {tint = Color(0.95, 0.88, 0.55), translucency = 0.35, sway = 0.09, dry_amount = 0.55, ambient = 1.5,
		alpha_boost = 5.0, through = 0.6, card_fade = 0.3},
	"ivy": {tint = Color(0.44, 0.46, 0.30), translucency = 0.5, sway = 0.02, dry_amount = 0.35},
	"grass_medium_01": {tint = Color(0.85, 0.85, 0.55), ambient = 2.2, through = 0.4, alpha_boost = 7.0, translucency = 0.4, sway = 0.05},
	"grass_bermuda_01": {tint = Color(0.9, 0.95, 0.6), ambient = 2.0, through = 0.4, alpha_boost = 7.0, translucency = 0.35, sway = 0.03},
	"fern_02": {translucency = 0.7, sway = 0.03},
	"celandine_01": {translucency = 0.5, sway = 0.015, dry_amount = 0.2},
	"periwinkle_plant": {translucency = 0.5, sway = 0.02, dry_amount = 0.0},
	"dandelion_01": {translucency = 0.5, sway = 0.02, dry_amount = 0.1},
	"nettle_plant": {translucency = 0.6, sway = 0.03, dry_amount = 0.2},
	"weed_plant_02": {translucency = 0.4, sway = 0.01, dry_amount = 0.2},
}
## 이 거리보다 먼 작은 풀은 그리지 않는다
const PLANT_DISTANCE := 34.0

@onready var _sun: DirectionalLight3D = $Sun

var _materials := {}
var _plants := {}                # 풀: 가장 멀리 보이는 거리
var _lightmap: Texture2D


func _ready() -> void:
	RenderingServer.global_shader_parameter_set("sun_direction", _sun.global_basis.z)
	_lightmap = load(TEXTURES + "lightmap.hdr")
	_dress($Static)
	_dress($Nature)
	_add_collision()
	add_to_group("quality")
	set_quality(Quality.LEVELS[Quality.level])


## 풀이 보이는 거리와 그림자 거리를 화질 단계에 맞춘다
func set_quality(now: Dictionary) -> void:
	_sun.directional_shadow_max_distance = now.far
	for plant: MeshInstance3D in _plants:
		plant.visibility_range_end = _plants[plant] * now.grass


func _dress(root: Node) -> void:
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var parts := String(node.name).split("__")
		var key := parts[0]
		var group := parts[1]
		node.material_override = _material(key)
		if group == "wallback":   # 보이지 않는 성긴 뒷면이 그림자를 맡는다
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		elif key == "stone" and group == "walls":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif PLANTS.has(key) and group in ["grass", "plants", "meadow"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_plants[node] = PLANT_DISTANCE * (1.5 if group == "meadow" else 1.0)
		elif key in ["tile", "ivy", "glass", "lampglass", "land", "castle"] or group in ["far", "street"] or key == "grasscard":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _material(key: String) -> ShaderMaterial:
	if not _materials.has(key):
		_materials[key] = _make_material(key)
	return _materials[key]


func _make_material(key: String) -> ShaderMaterial:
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
		values = {translucency = 0.0, dry_amount = 0.0, sway = 0.07, tint = Color(0.42, 0.36, 0.30)}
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

	if key == "wicker_basket_01":
		values = {tint = Color(1.7, 1.6, 1.4)}

	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + shader + ".gdshader")
	if texture:
		material.set_shader_parameter("albedo_tex", load(TEXTURES + texture + ".webp"))
	if shader in ["surface", "street", "foliage"]:
		material.set_shader_parameter("detail_tex", _detail(texture))
	if shader in ["surface", "street"]:
		material.set_shader_parameter("lightmap", _lightmap)
	if shader == "street":
		material.set_shader_parameter("mud_tex", load(TEXTURES + "mud.webp"))
		material.set_shader_parameter("mud_detail", load(TEXTURES + "mud_n.webp"))
	for name: String in values:
		var value: Variant = values[name]
		if value is Color:
			value = Vector3(value.r, value.g, value.b)
		material.set_shader_parameter(name, value)
	return material


func _detail(texture: String) -> Texture2D:
	var path := TEXTURES + texture + "_n.webp"
	return load(path if ResourceLoader.exists(path) else TEXTURES + "plank_n.webp")


func _add_collision() -> void:
	var mesh_node: MeshInstance3D = $Collision.find_children("*", "MeshInstance3D", true, false)[0]
	var shape := mesh_node.mesh.create_trimesh_shape()
	shape.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collider)
	add_child(body)
	$Collision.queue_free()
