extends Node3D
## 빵집 주인. 모델의 부품 이름에 맞춰 재질을 입히고, 움직임과 대화를 잇는다.

const TEXTURES := "res://people/textures/"
const SHADERS := "res://people/shaders/"

## 옷마다 다른 천: [무늬, 값]
const CLOTHES := {
	"cloth__shirt": ["linen", {tint = Color(0.60, 0.52, 0.40), stain = Color(0.40, 0.31, 0.20), stain_amount = 0.35, through = 0.10}],
	"cloth__apron": ["linen", {tint = Color(0.50, 0.43, 0.33), stain = Color(0.27, 0.19, 0.11), stain_amount = 0.55, flour = 0.8, tiling = 20.0, depth = 1.0}],
	"cloth__cap": ["linen", {tint = Color(0.52, 0.45, 0.35), stain = Color(0.33, 0.25, 0.16), stain_amount = 0.4, flour = 0.25}],
	"cloth__trousers": ["wool", {tint = Color(0.135, 0.095, 0.065), stain = Color(0.09, 0.065, 0.045), stain_amount = 0.6, flour = 0.05, sheen = 0.4}],
	"leather__straps": ["leather", {tint = Color(0.16, 0.085, 0.045), stain = Color(0.08, 0.045, 0.025), stain_amount = 0.5, tiling = 14.0, rough = 0.5, sheen = 0.05}],
	"leather__shoes": ["leather", {tint = Color(0.115, 0.062, 0.034), stain = Color(0.19, 0.14, 0.10), stain_amount = 0.6, flour = 0.15, tiling = 12.0, rough = 0.55, sheen = 0.05}],
}

var _materials := {}


func _ready() -> void:
	for node: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var key := String(node.name)
		if not CLOTHES.has(key):
			key = key.split("__")[0]
		if not _materials.has(key):
			_materials[key] = _make_material(key)
		node.material_override = _materials[key]
		if key in ["cornea", "eye", "lash", "mouth"] or node.name == "hair__brow":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	$Body.setup($Model, $Voice)
	$Talk.setup($Body, $Ui)


func _make_material(key: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	var kind := key.split("_")[0]
	if CLOTHES.has(key):
		var weave: String = CLOTHES[key][0]
		var values: Dictionary = CLOTHES[key][1]
		material.shader = load(SHADERS + "cloth.gdshader")
		material.set_shader_parameter("weave_tex", load(TEXTURES + weave + ".webp"))
		material.set_shader_parameter("weave_normal", load(TEXTURES + weave + "_normal.webp"))
		for name: String in values:
			var value: Variant = values[name]
			material.set_shader_parameter(name, Vector3(value.r, value.g, value.b) if value is Color else value)
		return material
	material.shader = load(SHADERS + ("hair" if kind == "lash" else kind) + ".gdshader")
	match kind:
		"skin":
			var part := key.split("_")[1]
			material.set_shader_parameter("color_tex", load(TEXTURES + part + "_color.webp"))
			material.set_shader_parameter("normal_tex", load(TEXTURES + part + "_normal.webp"))
			material.set_shader_parameter("orm_tex", load(TEXTURES + part + "_orm.webp"))
			material.set_shader_parameter("pore_tex", load(TEXTURES + "pore_normal.webp"))
			if part == "arms":
				material.set_shader_parameter("pore_tiling", 64.0)
		"hair", "lash":
			material.set_shader_parameter("strand_tex", load(TEXTURES + "hair.webp"))
			if kind == "lash":
				material.set_shader_parameter("bright", Vector3(0.16, 0.10, 0.07))
				material.set_shader_parameter("dark", Vector3(0.09, 0.06, 0.045))
		"eye":
			material.set_shader_parameter("color_tex", load(TEXTURES + "eye.webp"))
	return material
