class_name BeastLook
extends RefCounted
## 마을과 숲에 사는 동물의 재질

## 촘촘한 털을 그리는 거리(미터)
const NEAR := {bear = 11.0, cat = 3.5, chick = 2.0, dog = 6.0, doe = 9.0, stag = 9.0, ibex = 9.0, nanny = 9.0, ewe = 7.0, ram = 7.0}
const MANE := 4.0                ## 갈기를 올올이 그리는 거리
const EYES := {
	bear = {inner = Vector3(0.030, 0.012, 0.006), outer = Vector3(0.060, 0.026, 0.010), pupil = Vector2.ONE, pupil_size = 0.40, iris_size = 1.05},
	cat = {inner = Vector3(0.34, 0.30, 0.05), outer = Vector3(0.20, 0.27, 0.07), pupil = Vector2(2.6, 0.62), pupil_size = 0.42, iris_size = 1.05},
	dog = {inner = Vector3(0.040, 0.018, 0.008), outer = Vector3(0.075, 0.033, 0.013), pupil = Vector2.ONE, pupil_size = 0.42, iris_size = 1.04},
	chick = {inner = Vector3(0.008, 0.005, 0.004), outer = Vector3(0.02, 0.012, 0.008), pupil = Vector2.ONE, pupil_size = 0.5, iris_size = 1.05},
}
const DARK_EYE := {inner = Vector3(0.012, 0.006, 0.004), outer = Vector3(0.045, 0.020, 0.009), pupil = Vector2(0.62, 1.5), pupil_size = 0.33, iris_size = 1.05}
## 같은 모형에 다른 털빛: [물들이는 정도, 빛깔]
const COLORS := {
	"white": [1.0, Vector3(2.3, 2.15, 1.9)],
	"snowy": [1.0, Vector3(1.0, 0.97, 0.90), 0.46],          ## 숲의 하얀 사슴
	"black": [1.0, Vector3(0.20, 0.21, 0.24)],
	"grey": [1.0, Vector3(0.80, 0.80, 0.84)],
	"bay": [0.55, Vector3(0.62, 0.42, 0.30)],
	"ibex": [1.0, Vector3(0.88, 0.66, 0.47)],
	"ewe": [1.0, Vector3(0.30, 0.255, 0.22)],                ## 양의 까만 얼굴과 다리
	"horn": [0.95, Vector3(0.40, 0.33, 0.255)],
	"": [0.0, Vector3.ONE],
}

static var _materials := {}


static func dress(model: Node, who: String, color := "") -> void:
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var key := String(node.name)
		if key == ("antler_small" if who == "ibex" else "antler" if who in ["nanny", "ewe"] else "-") or key == "mane" and who == "nanny":      # 큰 뿔과 수염은 숫양만 있다
			node.visible = false
			continue
		node.material_override = material(who, key, color)
		var is_body := key.begins_with("coat") or key == "skin" or key.begins_with("antler")
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if is_body else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key == "mane_near":           # 곁에 섰거나 올라탔을 때만 올올이 그린다
			node.visibility_range_end = MANE
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif key == "mane_far":
			node.visibility_range_begin = MANE
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if key == "mane":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if key == "fur_wool":
			node.visibility_range_end = NEAR[who] * 1.6
		if key == "fur_near":
			node.visibility_range_end = NEAR[who]
		elif key == "fur_far":
			node.visibility_range_end = NEAR[who] * 4.5
		elif key == "whisker":
			node.visibility_range_end = 2.5
		elif key in ["eye", "mouth"]:
			node.visibility_range_end = 30.0


static func material(who: String, key: String, color := "") -> ShaderMaterial:
	var is_fur := key in ["fur_near", "fur_far", "mane", "mane_near", "mane_far", "fur_wool"]
	var name := ("fur" if is_fur else "hide" if key in ["skin", "mouth", "whisker"] else who + "/" + key) + "/" + color
	if _materials.has(name):
		return _materials[name]
	var made := ShaderMaterial.new()
	_materials[name] = made
	if is_fur:
		made.shader = load("res://beasts/shaders/fur.gdshader")
		made.set_shader_parameter("strand_tex", load("res://beasts/textures/fur.webp"))
		made.set_shader_parameter("snow", 1.0 if color == "snowy" else 0.0)
	elif key == "eye":
		made.shader = load("res://beasts/shaders/beast_eye.gdshader")
		var eye: Dictionary = EYES.get(who, DARK_EYE)
		for value: String in eye:
			made.set_shader_parameter(value, eye[value])
	elif key == "coat_wool":
		made.shader = load("res://beasts/shaders/wool.gdshader")
		made.set_shader_parameter("wool_tex", load("res://beasts/textures/wool.webp"))
	elif key.begins_with("antler") or key.begins_with("coat"):
		made.shader = load("res://beasts/shaders/%s.gdshader" % ("feather" if who == "cock" else "coat"))
		var picture := "antler" if key.begins_with("antler") else ("doe" if who in ["ibex", "nanny", "ewe", "ram"] else who) + key.trim_prefix("coat")
		made.set_shader_parameter("color_tex", load("res://beasts/textures/%s.webp" % picture))
		if ResourceLoader.exists("res://beasts/textures/%s_n.webp" % picture):
			made.set_shader_parameter("normal_tex", load("res://beasts/textures/%s_n.webp" % picture))
		made.set_shader_parameter("gloss", 0.55 if who == "horse" else 0.12)
		var wash: Array = COLORS["horn" if key.begins_with("antler") else "ewe" if who in ["ewe", "ram"] else "ibex"] if who in ["ibex", "nanny", "ewe", "ram"] else COLORS[color]
		made.set_shader_parameter("wash", wash[0])
		made.set_shader_parameter("tint", wash[1])
		if wash.size() > 2:
			made.set_shader_parameter("lift", wash[2])
	else:
		made.shader = load("res://beasts/shaders/hide.gdshader")
	return made
