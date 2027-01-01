class_name RiverLook
extends Object
## 큰 강의 적이 함께 쓰는 것: 모형의 조각과 비늘 재질. 모형은 art/beasts/river_beasts.py가 만든다.

static var _parts := {}


static func part(file: String, key: String) -> Mesh:
	if not _parts.has(file):
		var model: Node = load("res://beasts/models/%s.glb" % file).instantiate()
		_parts[file] = {}
		for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			_parts[file][String(node.name)] = node.mesh
		model.free()
	return _parts[file][key]


## 비늘 재질. 등뼈를 휘는 것은 짐승마다 제 것을 갖는다
static func look(tile: float, scales := 1.0, wet := Color(0.16, 0.30, 0.26)) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://beasts/shaders/scale.gdshader")
	made.set_shader_parameter("tile", Vector2(tile, tile))
	made.set_shader_parameter("scales", scales)
	made.set_shader_parameter("shine", Vector3(wet.r, wet.g, wet.b))
	return made


static func node(file: String, key: String, material: Material, far: float, shadow := true) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = part(file, key)
	made.material_override = material
	made.layers |= 2
	made.visibility_range_end = far
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made
