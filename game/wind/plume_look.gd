class_name PlumeLook
extends RefCounted
## 그리핀과 칼깃새의 재질. 모형은 art/beasts/plumed.py가 만든다.

const KINDS := {"coat": 0, "plume": 1, "flight": 1, "blade": 2, "scute": 3}
const EYES := {
	"griffin": {inner = Vector3(0.62, 0.20, 0.012), outer = Vector3(0.80, 0.42, 0.03), pupil = Vector2.ONE, pupil_size = 0.34, iris_size = 1.0},
	"bladebird": {inner = Vector3(0.60, 0.10, 0.01), outer = Vector3(0.78, 0.26, 0.03), pupil = Vector2.ONE, pupil_size = 0.30, iris_size = 1.0},
	"falcon": {inner = Vector3(0.030, 0.014, 0.006), outer = Vector3(0.018, 0.008, 0.004), pupil = Vector2.ONE, pupil_size = 0.55, iris_size = 1.0},
	"cockatrice": {inner = Vector3(0.95, 0.62, 0.02), outer = Vector3(0.85, 0.30, 0.01), pupil = Vector2(2.4, 0.85), pupil_size = 0.40, iris_size = 1.0},
}

static var _made := {}


static func dress(model: Node3D, who: String, far := 320.0) -> Array[MeshInstance3D]:
	var all: Array[MeshInstance3D] = []
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var key := String(node.name)
		node.material_override = look(who, key)
		node.layers |= 2
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key in ["eye", "fur", "plume", "horn"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		node.visibility_range_end = {"eye": 40.0, "fur": 45.0}.get(key, far)
		if key != "eye" and key != "fur":
			all.append(node)
	return all


static func look(who: String, key: String) -> ShaderMaterial:
	var name := who + "/eye" if key == "eye" else key
	if _made.has(name):
		return _made[name]
	var made := ShaderMaterial.new()
	_made[name] = made
	match key:
		"eye":
			made.shader = load("res://beasts/shaders/beast_eye.gdshader")
			for value: String in EYES[who]:
				made.set_shader_parameter(value, EYES[who][value])
		"fur":
			made.shader = load("res://beasts/shaders/fur.gdshader")
			made.set_shader_parameter("strand_tex", load("res://beasts/textures/fur.webp"))
		"horn":
			made.shader = load("res://beasts/shaders/wyvern.gdshader")
			made.set_shader_parameter("bone", true)
		_:
			made.shader = load("res://wind/shaders/plume.gdshader")
			made.set_shader_parameter("kind", KINDS[key])
	return made
