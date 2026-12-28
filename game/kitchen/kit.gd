class_name Kit
extends RefCounted
## 부엌살림과 재료의 모형을 꺼내 재질을 입힌다. 모형은 art/kitchen의 스크립트가 만든다.

const HERE := "res://kitchen/"
const ALLEY := "res://alley/textures/"
const BAKERY := "res://bakery/textures/"

## 재질 이름: [그림, 셰이더 값]
const SURFACES := {
	"timber": [ALLEY + "timber", {tint = Color(0.62, 0.47, 0.35), normal_depth = 1.1}],
	"plank": [ALLEY + "plank", {tint = Color(0.82, 0.70, 0.58)}],
	"straw": ["res://lower/textures/straw", {tint = Color(0.92, 0.84, 0.68)}],
	"dark": ["", {tint = Color(0.02, 0.018, 0.015)}],
	"egg": ["", {soft = 0.5}],
	"clay": [ALLEY + "rock", {tint = Color(1.0, 0.62, 0.46), saturation = 0.7}],
	"iron": [ALLEY + "rock", {tint = Color(0.20, 0.19, 0.185), metal = 0.35, roughness_scale = 0.75, saturation = 0.15, normal_depth = 0.6}],
	"steel": [ALLEY + "rock", {tint = Color(0.85, 0.85, 0.88), metal = 0.9, roughness_scale = 0.42, saturation = 0.05, normal_depth = 0.18, tile = 0.6}],
	"salt": ["", {tint = Color(0.88, 0.86, 0.82), soft = 1.0}],
	"sack": [BAKERY + "sack", {tint = Color(0.80, 0.70, 0.56), roughness_scale = 1.3}],
	"thyme": ["", {tint = Color(1.0, 0.86, 0.72), soft = 1.0}],
	"onion": [BAKERY + "yellow_onion", {roughness_scale = 0.75}],
	"apple": [BAKERY + "food_apple_01", {roughness_scale = 0.8}],
	"food_apple_01": [BAKERY + "food_apple_01", {roughness_scale = 0.8}],
	"carrot": [HERE + "textures/carrot", {tint = Color(0.86, 0.80, 0.84), roughness_scale = 1.25, saturation = 0.9}],
	"turnip": [HERE + "textures/turnip", {tint = Color(0.84, 0.82, 0.76)}],
	"root": [HERE + "textures/root", {tint = Color(0.88, 0.76, 0.62)}],
	"forage": ["", {soft = 0.35}],
	"flesh": [HERE + "textures/flesh", {soft = 0.8}],
	"wooden_spoon": [BAKERY + "wooden_spoon", {}],
	"wooden_cutting_board": [BAKERY + "wooden_cutting_board", {}],
	"wooden_bowl_02": [BAKERY + "wooden_bowl_02", {tint = Color(0.95, 0.85, 0.78), saturation = 0.7}],
	"wooden_bucket_01": [ALLEY + "wooden_bucket_01", {}],
	"wooden_crate_01": [ALLEY + "wooden_crate_01", {saturation = 0.7}],
	"wicker_basket_01": [ALLEY + "wicker_basket_01", {tint = Color(1.5, 1.4, 1.2)}],
}

## 숲에서 얻는 것. 모형은 art/forest/forage.py가 만든다
const FORAGE := ["bolete", "chanterelle", "flyagaric", "berry", "trout", "venison"]

static var _scenes := {}
static var _materials := {}


## 솥, 도마처럼 이름이 붙은 물건 하나. 원점은 art/kitchen/station.py에 적혀 있다
static func piece(name: String, file := "station") -> Node3D:
	var root := Node3D.new()
	root.name = name
	for mesh: MeshInstance3D in _meshes(file):
		if String(mesh.name).begins_with(name + "__"):
			root.add_child(_copy(mesh))
	return root


## 미리 잘라 둔 재료. 조각마다 자식 노드가 하나씩이고, 조각의 가운데가 그 노드의 원점이다
static func food(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = kind
	var slices := {}
	for mesh: MeshInstance3D in _meshes("pen" if kind == "egg" else "forage" if kind in FORAGE else "food"):
		if not String(mesh.name).begins_with(kind + "_"):
			continue
		var index := int(String(mesh.name).get_slice("_", 1))
		if not slices.has(index):
			var box: AABB = mesh.get_aabb()
			slices[index] = Node3D.new()
			slices[index].position = box.get_center()
			slices[index].set_meta("size", box.size)
		var copy := _copy(mesh)
		copy.position = -slices[index].position
		slices[index].add_child(copy)
	for index in slices.size():
		root.add_child(slices[index])
	return root


static func _meshes(file: String) -> Array[Node]:
	if not _scenes.has(file):
		_scenes[file] = load(("res://beasts/models/%s.glb" if file == "pen" else HERE + "models/%s.glb") % file).instantiate().find_children("*", "MeshInstance3D", true, false)
	return _scenes[file]


static func _copy(mesh: MeshInstance3D) -> MeshInstance3D:
	var copy := MeshInstance3D.new()
	copy.mesh = mesh.mesh
	for i in mesh.mesh.get_surface_count():
		copy.set_surface_override_material(i, material(mesh.mesh.surface_get_material(i).resource_name))
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return copy


static func material(kind: String) -> ShaderMaterial:
	if _materials.has(kind):
		return _materials[kind]
	var made := ShaderMaterial.new()
	made.shader = load(HERE + "shaders/prop.gdshader")
	var texture: String = SURFACES[kind][0]
	made.set_shader_parameter("detailed", texture != "")
	if texture:
		made.set_shader_parameter("albedo_tex", load(texture + ".webp"))
		made.set_shader_parameter("detail_tex", load(texture + "_n.webp"))
	var values: Dictionary = SURFACES[kind][1]
	for name: String in values:
		var value: Variant = values[name]
		made.set_shader_parameter(name, Vector3(value.r, value.g, value.b) if value is Color else value)
	_materials[kind] = made
	return made


## 반지름 1인 동그란 국물. 크기는 size(미터)로 늘린다
static func broth(size: float) -> MeshInstance3D:
	if not _scenes.has("broth"):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ring in 6:
			for i in 28:
				for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var a := TAU * (i + corner.x) / 28.0
					var r := (ring + corner.y) / 6.0
					tool.set_normal(Vector3.UP)
					tool.set_uv(Vector2(cos(a), sin(a)) * r)
					tool.add_vertex(Vector3(cos(a) * r, 0, sin(a) * r))
		_scenes["broth"] = tool.commit()
	var node := MeshInstance3D.new()
	node.mesh = _scenes["broth"]
	var made := ShaderMaterial.new()
	made.shader = load(HERE + "shaders/broth.gdshader")
	made.set_shader_parameter("size", size)
	node.material_override = made
	node.scale = Vector3(size, 1.0, size)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## 끓은 재료는 젖고 빛깔이 짙어진다
static func cook(slice: Node3D, amount: float, shade := 0.0) -> void:
	for mesh: GeometryInstance3D in slice.get_children():
		mesh.set_instance_shader_parameter("wet", amount)
		mesh.set_instance_shader_parameter("shade", shade)


## 솥에 들어간 조각의 크기
static func bite_scale(kind: String) -> float:
	return {"onion": 0.62, "apple": 0.52, "turnip": 0.60, "root": 0.70, "thyme": 0.75, "bolete": 0.55, "chanterelle": 0.66, "flyagaric": 0.60, "trout": 0.42, "venison": 0.62}.get(kind, 0.92)


## 모락모락 오르는 김
static func steam(radius: float, puff: float, amount: int) -> CPUParticles3D:
	var steam_ := CPUParticles3D.new()
	steam_.amount = amount
	steam_.lifetime = 1.9
	steam_.randomness = 0.6
	steam_.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam_.emission_sphere_radius = radius
	steam_.direction = Vector3.UP
	steam_.spread = 14.0
	steam_.gravity = Vector3(0, 0.04, 0)
	steam_.initial_velocity_min = radius * 1.8
	steam_.initial_velocity_max = radius * 3.6
	steam_.scale_amount_min = puff
	steam_.scale_amount_max = puff * 2.0
	steam_.scale_amount_curve = _grow()
	steam_.color_ramp = Speck.fade([[0.0, 0.0], [0.25, 1.0], [1.0, 0.0]])
	var quad := QuadMesh.new()
	var made := ShaderMaterial.new()
	made.shader = load(HERE + "shaders/vapour.gdshader")
	quad.material = made
	steam_.mesh = quad
	return steam_


static func _grow() -> Curve:
	var curve := Curve.new()
	curve.max_value = 1.0
	curve.add_point(Vector2(0, 0.35))
	curve.add_point(Vector2(1, 1.0))
	return curve
