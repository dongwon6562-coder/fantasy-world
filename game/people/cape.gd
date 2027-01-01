class_name Cape
extends MeshInstance3D
## 겨울에 어깨에 두르는 두꺼운 양모 덮개. 추운 날 밖에 있을 때만 두르고, 집에 들어가면 벗는다.
## 모형은 art/people/cape.py가 사람마다 몸에 맞춰 짓는다.

const FILE := "res://people/capes/%s.res"
const FAR := 34.0                ## 이보다 멀면 그리지 않는다
## 물들인 양모의 빛깔. 풀, 꼭두서니, 호두 껍질, 쪽으로 낼 수 있는 것들이다
const DYES := [Color(0.150, 0.098, 0.062), Color(0.092, 0.096, 0.102), Color(0.185, 0.048, 0.036), Color(0.056, 0.082, 0.118), Color(0.088, 0.104, 0.052), Color(0.250, 0.205, 0.145), Color(0.165, 0.105, 0.040), Color(0.105, 0.052, 0.070)]
## 입은 옷과 어울리게 고른 사람들
const CHOSEN := {"baker": 5, "neighbor": 2, "innkeeper": 1, "lothar": 3, "gerda": 2, "linet": 7, "finn": 4, "berta": 0, "mina": 2, "niko": 3, "lotti": 6, "till": 4, "irma": 1}

## 플레이어의 겉옷: [몸판, 깃]
const FURS := {"wool": [Color(0.115, 0.085, 0.060), Color(0.52, 0.46, 0.36)], "wolfcloak": [Color(0.105, 0.100, 0.095), Color(0.40, 0.39, 0.37)], "fur": [Color(0.155, 0.088, 0.048), Color(0.52, 0.46, 0.36)], "griffincloak": [Color(0.185, 0.118, 0.055), Color(0.58, 0.50, 0.36)]}

var _wait := 0.0
var _who := ""
var _body: Node3D


## 뼈대에 달아 둔다. skin은 같은 사람의 옷이 쓰는 것
static func hang(skeleton: Skeleton3D, bound: Skin, who: String, body: Node3D) -> void:
	if not ResourceLoader.exists(FILE % who) or skeleton.has_node("cape"):
		return
	var cape := Cape.new()
	cape.name = "cape"
	cape.skin = bound
	cape.skeleton = NodePath("..")   # 적지 않으면 뼈를 따라 굽지 않아, 앉은 사람의 머리를 덮는다
	cape._who = who
	cape._body = body
	cape.visible = false
	cape.layers = 3
	cape.visibility_range_end = FAR
	cape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cape._wait = randf()
	skeleton.add_child(cape)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.7
	var on: bool = Season.is_winter() and not Place.is_indoors(_body.global_position)
	if on and mesh == null:
		mesh = load(FILE % _who)
		material_override = _wool(DYES[CHOSEN.get(_who, hash(_who) % DYES.size())])
	visible = on


## 장비 화면에 걸어 둘 긴 겉옷. 털외투는 가죽에 흰 털 깃을 달았다
static func display(what: String) -> Node3D:
	var all := Node3D.new()
	for part: String in ["long", "long_collar"]:
		var piece := MeshInstance3D.new()
		piece.mesh = load(FILE % part)
		piece.material_override = _wool(FURS.get(what, FURS.fur)[0 if part == "long" else 1])
		piece.material_override.set_shader_parameter("over", 0.0)
		if what == "griffincloak" and part == "long":
			piece.material_override = ShaderMaterial.new()
			piece.material_override.shader = load("res://wind/shaders/feather_cloak.gdshader")
		all.add_child(piece)
	return all


static func _wool(dye: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://people/shaders/cloth.gdshader")
	material.set_shader_parameter("weave_tex", load("res://people/textures/wool.webp"))
	material.set_shader_parameter("weave_normal", load("res://people/textures/wool_normal.webp"))
	var values := {tint = Vector3(dye.r, dye.g, dye.b), stain = Vector3(dye.r, dye.g, dye.b) * 0.6, stain_amount = 0.4, sheen = 0.55, tiling = 13.0, depth = 1.5, over = 0.045, close = 0.55}
	for name: String in values:
		material.set_shader_parameter(name, values[name])
	return material
