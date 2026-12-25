class_name WolfLook
extends RefCounted
## 늑대의 재질

const FAR_FUR := 14.0            ## 이보다 멀면 촘촘한 털은 그리지 않는다

static var _materials := {}


static func dress(model: Node) -> void:
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var key := String(node.name)
		node.material_override = material(key)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if key == "skin" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key == "fur_near":
			node.visibility_range_end = FAR_FUR


static func material(key: String) -> ShaderMaterial:
	var kind := "fur" if key.begins_with("fur") else ("beast_eye" if key == "eye" else "hide")
	if not _materials.has(kind):
		var made := ShaderMaterial.new()
		made.shader = load("res://beasts/shaders/%s.gdshader" % kind)
		if kind == "fur":
			made.set_shader_parameter("strand_tex", load("res://beasts/textures/fur.webp"))
		_materials[kind] = made
	return _materials[kind]
