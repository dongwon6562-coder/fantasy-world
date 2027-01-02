class_name PersonLook
extends RefCounted
## 부품 이름에 맞춰 살갗, 눈, 털, 옷의 재질을 입힌다.

const TEXTURES := "res://people/textures/"
const SHADERS := "res://people/shaders/"

## 옷마다 다른 천: [무늬, 값]
const CLOTHES := {
	"cloth__shirt": ["linen", {tint = Color(0.60, 0.52, 0.40), stain = Color(0.40, 0.31, 0.20), stain_amount = 0.35, through = 0.10}],
	"cloth__apron": ["linen", {tint = Color(0.50, 0.43, 0.33), stain = Color(0.27, 0.19, 0.11), stain_amount = 0.55, flour = 0.8, tiling = 20.0, depth = 1.0}],
	"cloth__cap": ["linen", {tint = Color(0.52, 0.45, 0.35), stain = Color(0.33, 0.25, 0.16), stain_amount = 0.4, flour = 0.25}],
	"cloth__trousers": ["wool", {tint = Color(0.135, 0.095, 0.065), stain = Color(0.09, 0.065, 0.045), stain_amount = 0.6, flour = 0.05, sheen = 0.4}],
	"leather__straps": ["leather", {tint = Color(0.16, 0.085, 0.045), stain = Color(0.08, 0.045, 0.025), stain_amount = 0.5, tiling = 14.0, rough = 0.5, sheen = 0.05}],
	"cloth__table": ["linen", {tint = Color(0.46, 0.38, 0.27), stain = Color(0.33, 0.25, 0.16), stain_amount = 0.45, flour = 0.7, through = 0.12}],
	"cloth__sleeve": ["wool", {tint = Color(0.155, 0.125, 0.085), stain = Color(0.10, 0.08, 0.055), stain_amount = 0.5, sheen = 0.45}],
	"cloth__gown": ["wool", {tint = Color(0.075, 0.125, 0.125), stain = Color(0.10, 0.10, 0.085), stain_amount = 0.35, sheen = 0.5}],
	"cloth__skirt": ["wool", {tint = Color(0.075, 0.125, 0.125), stain = Color(0.13, 0.11, 0.08), stain_amount = 0.5, sheen = 0.5}],
	"cloth__chemise": ["linen", {tint = Color(0.60, 0.54, 0.44), stain = Color(0.42, 0.34, 0.24), stain_amount = 0.25, through = 0.12}],
	"cloth__rag": ["linen", {tint = Color(0.36, 0.32, 0.25), stain = Color(0.24, 0.18, 0.12), stain_amount = 0.5, through = 0.10}],
	"cloth__waistapron": ["linen", {tint = Color(0.52, 0.45, 0.34), stain = Color(0.30, 0.22, 0.14), stain_amount = 0.45, through = 0.05}],
	"cloth__veil": ["linen", {tint = Color(0.62, 0.56, 0.46), stain = Color(0.47, 0.39, 0.29), stain_amount = 0.22, through = 0.09}],
	"cloth__mask": ["wool", {tint = Color(0.16, 0.035, 0.028), stain = Color(0.05, 0.03, 0.025), stain_amount = 0.5, sheen = 0.3}],
	"cloth__liner": ["linen", {tint = Color(0.50, 0.42, 0.31), stain = Color(0.33, 0.25, 0.16), stain_amount = 0.4, through = 0.08}],
	"cloth__tunic": ["linen", {tint = Color(0.60, 0.52, 0.40), stain = Color(0.40, 0.31, 0.20), stain_amount = 0.35, through = 0.05}],
	"cloth__hood": ["wool", {tint = Color(0.105, 0.085, 0.060), stain = Color(0.09, 0.075, 0.055), stain_amount = 0.5, sheen = 0.45}],
	"cloth__shawl": ["wool", {tint = Color(0.155, 0.095, 0.070), stain = Color(0.10, 0.08, 0.06), stain_amount = 0.45, sheen = 0.45}],
	"cloth__satchel": ["linen", {tint = Color(0.30, 0.235, 0.150), stain = Color(0.17, 0.12, 0.075), stain_amount = 0.6, tiling = 18.0, depth = 1.2}],
	"leather__satchelstrap": ["leather", {tint = Color(0.12, 0.064, 0.036), stain = Color(0.06, 0.035, 0.022), stain_amount = 0.5, tiling = 14.0, rough = 0.5, sheen = 0.05}],
	"leather__pouch": ["leather", {tint = Color(0.17, 0.092, 0.050), stain = Color(0.07, 0.04, 0.025), stain_amount = 0.6, tiling = 9.0, depth = 1.4, rough = 0.52, sheen = 0.05}],
	"leather__belt": ["leather", {tint = Color(0.13, 0.068, 0.036), stain = Color(0.07, 0.04, 0.025), stain_amount = 0.5, tiling = 14.0, rough = 0.5, sheen = 0.05}],
	"leather__buttons": ["leather", {tint = Color(0.21, 0.145, 0.085), stain = Color(0.05, 0.03, 0.02), stain_amount = 0.5, tiling = 12.0, rough = 0.5, sheen = 0.05}],
	"leather__hatband": ["leather", {tint = Color(0.10, 0.05, 0.028), stain = Color(0.05, 0.03, 0.02), stain_amount = 0.5, tiling = 12.0, rough = 0.5, sheen = 0.05}],
	"leather__chinstrap": ["leather", {tint = Color(0.11, 0.058, 0.032), stain = Color(0.06, 0.035, 0.02), stain_amount = 0.5, tiling = 14.0, rough = 0.5, sheen = 0.05}],
	"cloth__saddlepad": ["wool", {tint = Color(0.155, 0.036, 0.026), stain = Color(0.09, 0.05, 0.035), stain_amount = 0.5, sheen = 0.45, tiling = 14.0, depth = 1.2}],
	"cloth__saddletrim": ["wool", {tint = Color(0.32, 0.25, 0.15), stain = Color(0.20, 0.14, 0.08), stain_amount = 0.5, sheen = 0.35, tiling = 14.0}],
	"leather__saddle": ["leather", {tint = Color(0.155, 0.072, 0.034), stain = Color(0.060, 0.030, 0.018), stain_amount = 0.65, tiling = 5.0, depth = 1.0, rough = 0.40, sheen = 0.05}],
	"leather__tack": ["leather", {tint = Color(0.085, 0.043, 0.024), stain = Color(0.045, 0.025, 0.016), stain_amount = 0.5, tiling = 9.0, rough = 0.45, sheen = 0.05}],
	"leather__bridle": ["leather", {tint = Color(0.105, 0.055, 0.030), stain = Color(0.045, 0.025, 0.016), stain_amount = 0.5, tiling = 12.0, rough = 0.45, sheen = 0.05}],
	"steel__stirrup": ["steel", {}],
	"steel__bit": ["steel", {}],
	"cloth__ridertrousers": ["wool", {tint = Color(0.120, 0.098, 0.072), stain = Color(0.08, 0.065, 0.05), stain_amount = 0.6, sheen = 0.4}],
	"cloth__ridersleeve": ["wool", {tint = Color(0.155, 0.125, 0.085), stain = Color(0.10, 0.08, 0.055), stain_amount = 0.5, sheen = 0.40}],
	"leather__riderboots": ["leather", {tint = Color(0.090, 0.048, 0.028), stain = Color(0.16, 0.12, 0.085), stain_amount = 0.5, tiling = 8.0, depth = 1.4, rough = 0.5, sheen = 0.05}],
	"steel__cuirass": ["steel", {tiling = 2.6, depth = 0.38}],
	"steel__helm": ["steel", {}],
	"steel__buckle": ["steel", {}],
	"steel__mail": ["mail", {tint = Color(0.19, 0.187, 0.18), tiling = 3.5, gaps = 1.0, depth = 1.3}],
	"steel__chape": ["steel", {}],
	"steel__guard": ["steel", {}],
	"steel__coin": ["steel", {tint = Color(0.62, 0.37, 0.15), stain = Color(0.20, 0.10, 0.04), stain_amount = 0.35, tiling = 14.0, depth = 0.5}],
	"steel__string": ["steel", {}],
	"wood__back": ["leather", {tint = Color(0.150, 0.070, 0.030), stain = Color(0.05, 0.02, 0.01), stain_amount = 0.5, tiling = 5.0, depth = 0.25, rough = 0.32, sheen = 0.03}],
	"wood__board": ["leather", {tint = Color(0.400, 0.270, 0.130), stain = Color(0.24, 0.15, 0.07), stain_amount = 0.5, tiling = 5.0, depth = 0.2, rough = 0.42, sheen = 0.03}],
	"wood__neck": ["leather", {tint = Color(0.095, 0.050, 0.026), stain = Color(0.04, 0.02, 0.01), stain_amount = 0.4, tiling = 6.0, depth = 0.25, rough = 0.40, sheen = 0.03}],
	"wood__dark": ["leather", {tint = Color(0.022, 0.016, 0.013), stain_amount = 0.0, tiling = 6.0, depth = 0.2, rough = 0.38, sheen = 0.03}],
	"wood__dark0": ["leather", {tint = Color(0.022, 0.016, 0.013), stain_amount = 0.0, tiling = 6.0, depth = 0.2, rough = 0.38, sheen = 0.03}],
	"wood__dark1": ["leather", {tint = Color(0.022, 0.016, 0.013), stain_amount = 0.0, tiling = 6.0, depth = 0.2, rough = 0.38, sheen = 0.03}],
	"wood__dark2": ["leather", {tint = Color(0.022, 0.016, 0.013), stain_amount = 0.0, tiling = 6.0, depth = 0.2, rough = 0.38, sheen = 0.03}],
	"wood__stick": ["leather", {tint = Color(0.260, 0.150, 0.070), stain_amount = 0.2, tiling = 6.0, depth = 0.2, rough = 0.45, sheen = 0.03}],
	"wood__skin": ["leather", {tint = Color(0.580, 0.470, 0.320), stain = Color(0.34, 0.24, 0.14), stain_amount = 0.5, tiling = 3.0, depth = 0.15, rough = 0.55, sheen = 0.03}],
	"wood__skin2": ["leather", {tint = Color(0.520, 0.410, 0.270), stain = Color(0.34, 0.24, 0.14), stain_amount = 0.5, tiling = 3.0, depth = 0.15, rough = 0.55, sheen = 0.03}],
	"wood__stave": ["plank", {tint = Color(0.40, 0.215, 0.105), stain = Color(0.09, 0.045, 0.02), stain_amount = 0.6, tiling = 1.45, depth = 1.3, rough = 0.42, sheen = 0.03}],
	"foam": ["linen", {tint = Color(0.70, 0.60, 0.42), stain = Color(0.55, 0.40, 0.20), stain_amount = 0.5, depth = 0.25, rough = 0.55, through = 0.3}],
	"leather__scabbard": ["leather", {tint = Color(0.060, 0.032, 0.020), stain = Color(0.10, 0.07, 0.05), stain_amount = 0.4, tiling = 14.0, rough = 0.42, sheen = 0.05}],
	"leather__grip": ["leather", {tint = Color(0.085, 0.045, 0.028), stain = Color(0.03, 0.02, 0.015), stain_amount = 0.6, tiling = 20.0, rough = 0.5, sheen = 0.05}],
	"cloth__pall": ["wool", {tint = Color(0.030, 0.028, 0.032), stain = Color(0.07, 0.06, 0.05), stain_amount = 0.3, sheen = 0.5}],
	"cloth__tie": ["linen", {tint = Color(0.50, 0.43, 0.32), stain_amount = 0.2}],
	"wax": ["linen", {tint = Color(0.70, 0.60, 0.40), stain = Color(0.52, 0.40, 0.22), stain_amount = 0.35, depth = 0.05, rough = 0.45, through = 0.35}],
	"wick": ["linen", {tint = Color(0.03, 0.025, 0.02), stain_amount = 0.0}],
	"stem": ["linen", {tint = Color(0.085, 0.14, 0.040), stain = Color(0.16, 0.15, 0.05), stain_amount = 0.5, depth = 0.1, through = 0.3}],
	"petal__pale": ["linen", {tint = Color(0.72, 0.70, 0.64), stain = Color(0.60, 0.48, 0.42), stain_amount = 0.3, depth = 0.1, through = 0.4}],
	"petal__violet": ["linen", {tint = Color(0.20, 0.12, 0.42), stain = Color(0.32, 0.16, 0.40), stain_amount = 0.5, depth = 0.1, through = 0.4}],
	"petal__heart": ["linen", {tint = Color(0.62, 0.40, 0.05), stain = Color(0.35, 0.18, 0.03), stain_amount = 0.6, depth = 0.4}],
	"leather__glove": ["leather", {tint = Color(0.135, 0.075, 0.042), stain = Color(0.06, 0.035, 0.022), stain_amount = 0.55, tiling = 9.0, depth = 1.8, rough = 0.62, sheen = 0.05}],
	"leather__bracer": ["leather", {tint = Color(0.085, 0.046, 0.028), stain = Color(0.04, 0.025, 0.018), stain_amount = 0.5, tiling = 7.0, depth = 1.6, rough = 0.5, sheen = 0.05}],
	"cloth__bristle": ["wool", {tint = Color(0.052, 0.036, 0.024), stain = Color(0.040, 0.050, 0.018), stain_amount = 0.6, tiling = 9.0, depth = 2.4, sheen = 0.55}],
	"cloth__bear": ["wool", {tint = Color(0.030, 0.024, 0.020), stain = Color(0.16, 0.12, 0.08), stain_amount = 0.35, tiling = 9.0, depth = 2.6, sheen = 0.6}],
	"leather__croc": ["crochide", {tint = Color(0.105, 0.098, 0.058), stain = Color(0.045, 0.040, 0.024), stain_amount = 0.5, tiling = 5.0, depth = 1.6, rough = 0.42, sheen = 0.03}],
	"leather__mire": ["leather", {tint = Color(0.050, 0.056, 0.026), stain = Color(0.095, 0.055, 0.024), stain_amount = 0.6, tiling = 5.0, depth = 2.2, rough = 0.34, sheen = 0.05}],
	"leather__plate": ["leather", {tint = Color(0.19, 0.092, 0.045), stain = Color(0.07, 0.036, 0.02), stain_amount = 0.6, tiling = 6.0, depth = 1.8, rough = 0.46, sheen = 0.05}],
	"cloth__stitch": ["linen", {tint = Color(0.45, 0.36, 0.24), stain_amount = 0.2}],
	"cloth__padded": ["wool", {tint = Color(0.10, 0.105, 0.075), stain = Color(0.06, 0.055, 0.04), stain_amount = 0.5, sheen = 0.45}],
	"steel__splint": ["steel", {}],
	"steel__hand": ["steel", {}],
	"leather__shoes": ["leather", {tint = Color(0.115, 0.062, 0.034), stain = Color(0.19, 0.14, 0.10), stain_amount = 0.6, flour = 0.15, tiling = 12.0, rough = 0.55, sheen = 0.05}],
}

## 사람마다 다른 것. prefix: 피부와 눈 그림의 앞 이름, hair: [어두운 올, 밝은 올, 센 올], clothes: 같은 부품이라도 다른 천
const PEOPLE := {
	"baker": {prefix = ""},
	"neighbor": {prefix = "neighbor_", hair = [Color(0.20, 0.115, 0.065), Color(0.40, 0.25, 0.15), Color(0.50, 0.42, 0.35)]},
	"innkeeper": {
		prefix = "innkeeper_",
		hair = [Color(0.15, 0.125, 0.10), Color(0.33, 0.29, 0.25), Color(0.56, 0.53, 0.49)],
		clothes = {
			"cloth__shirt": ["linen", {tint = Color(0.63, 0.57, 0.46), stain = Color(0.44, 0.36, 0.25), stain_amount = 0.3, through = 0.10}],
			"cloth__vest": ["wool", {tint = Color(0.085, 0.040, 0.034), stain = Color(0.065, 0.040, 0.030), stain_amount = 0.4, sheen = 0.45}],
			"cloth__apron": ["linen", {tint = Color(0.16, 0.138, 0.105), stain = Color(0.115, 0.092, 0.062), stain_amount = 0.5, tiling = 20.0, depth = 1.0}],
			"cloth__trousers": ["wool", {tint = Color(0.085, 0.080, 0.072), stain = Color(0.10, 0.085, 0.065), stain_amount = 0.5, sheen = 0.4}],
			"leather__buttons": ["leather", {tint = Color(0.21, 0.145, 0.085), stain = Color(0.10, 0.06, 0.035), stain_amount = 0.5, tiling = 14.0, rough = 0.32, sheen = 0.05}],
		},
	},
}

## 다른 옷에 붙어 있어 그림자가 따로 보이지 않는 것
const FLAT := ["hair__brow", "cloth__chemise", "cloth__liner", "leather__belt", "leather__straps", "leather__buttons", "leather__chinstrap", "steel__buckle", "leather__pouch", "cloth__hood", "cloth__mask", "cloth__shawl", "cloth__satchel", "leather__satchelstrap"]

## 이보다 멀면 가벼운 몸으로 그린다. 깜빡임과 입 모양이 보이지 않는 거리다
const LIGHT_FROM := 5.0
## 이보다 멀면 빛깔만 칠한 한 덩어리로 그린다. 삼각형이 서른 배쯤 적고, 부품을 따로 그리지 않는다
const FAR_FROM := 14.0

## 겹쳐 입은 차례. 멀리서는 모형이 간단해져 안쪽 옷이 뚫고 나오므로, 겉옷일수록 보는 사람 쪽으로 조금 당겨 그린다(미터)
const OVER := {"skin_arms": 0.034, "cloth__chemise": 0.004, "cloth__trousers": 0.006, "cloth__shirt": 0.010, "cloth__skirt": 0.014, "cloth__gown": 0.016, "cloth__tunic": 0.016, "cloth__vest": 0.020, "steel__cuirass": 0.020, "cloth__apron": 0.028, "cloth__waistapron": 0.028,
	"cloth__veil": 0.038, "cloth__mask": 0.030, "steel__mail": 0.028, "leather__belt": 0.030, "leather__straps": 0.034, "steel__buckle": 0.036, "leather__pouch": 0.034, "cloth__hood": 0.034, "cloth__shawl": 0.034, "leather__satchelstrap": 0.040, "cloth__satchel": 0.036, "cloth__hat": 0.020, "leather__hatband": 0.026, "steel__helm": 0.020}
## 앉으면 접힌 허리에서 치마가 앞치마를 뚫는다. 그래서 이 옷들은 가까이에서도 이만큼은 당겨 그린다
const CLOSE := {"cloth__waistapron": 0.75, "leather__belt": 0.8, "steel__buckle": 0.8}

static var _materials := {}
static var _shade: StandardMaterial3D
static var _far: ShaderMaterial


static func over(part: String) -> float:
	return OVER.get(part, 0.0)


## 손으로 만든 사람은 위의 표에서, 도구로 만든 주민은 글에서 읽는다
static func person(who: String) -> Dictionary:
	if PEOPLE.has(who):
		return PEOPLE[who]
	if not Resident.is_known(who):   # 물건
		return {prefix = ""}
	var spec := Resident.spec(who)
	var color := func(c: Array) -> Color: return Color(c[0], c[1], c[2])
	var clothes := {}
	for part: String in spec.clothes:
		var values := {}
		for name: String in spec.clothes[part][1]:
			var value: Variant = spec.clothes[part][1][name]
			values[name] = color.call(value) if value is Array else value
		clothes[part] = [spec.clothes[part][0], values]
	var lady: bool = spec.make.sex == "woman"
	return {
		prefix = "neighbor_" if lady else "",   # 손과 팔은 나눠 쓴다
		head = {"color": who + "_head_color", "normal": who + "_head_normal" if spec.make.skin.has("lines") else "skin_%s_normal" % spec.make.skin.kind, "orm": "skin_%s_orm" % spec.make.skin.kind},
		eye = "eye_" + spec.make.eye,
		tone = color.call(spec.make.skin.get("hand", spec.make.skin.tone)),      # 나눠 쓰는 손과 팔의 빛깔
		glow = spec.make.skin.get("glow", 0.8),      # 어둠 속에서 눈이 빛나는 정도. 살갗이 사람과 다른 것만
		limbs = spec.make.skin.get("limbs", ""),   # 고블린처럼 살갗이 사람과 다르면 팔다리 그림을 따로 쓴다
		hair = spec.hair.map(color),
		bold = spec.make.hair.has("brow"),         # 눈썹의 두께와 숱을 저마다 적은 사람
		clothes = clothes,
	}


## 자세한 모형을 입힐 때 쓰는 파일들. 미리 뒤에서 읽어 두면 화면이 끊기지 않는다
static func needs(who: String) -> PackedStringArray:
	var me := person(who)
	var files := PackedStringArray(["res://people/models/%s.glb" % who])
	if ResourceLoader.exists("res://people/models/%s_light.res" % who):
		files.append("res://people/models/%s_light.res" % who)
	for map: String in me.get("head", {}):
		files.append(TEXTURES + me.head[map] + ".webp")
	for map: String in ["color", "normal", "orm"]:
		files.append(TEXTURES + me.prefix + "arms_" + map + ".webp")
	files.append_array([TEXTURES + me.get("eye", me.prefix + "eye") + ".webp", TEXTURES + "hair.webp", TEXTURES + "pore_normal.webp"])
	for part: String in me.get("clothes", {}):
		var weave: String = "wool" if me.clothes[part][0] == "brocade" else me.clothes[part][0]
		for end: String in [".webp", "_normal.webp"]:
			var file: String = TEXTURES + weave + end
			if file not in files:       # 같은 천으로 지은 옷이 여러 벌일 수 있다
				files.append(file)
	return files


static func dress(root: Node, who := "baker") -> void:
	var me := person(who)
	var own: Dictionary = me.get("clothes", {})
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var key := String(node.name)
		var cloth: Array = own.get(key, CLOTHES.get(key, []))
		if cloth.is_empty():
			key = key.split("__")[0]
		var is_brow := node.name == "hair__brow"
		var name := key if CLOTHES.has(key) and not own.has(key) else who + "/" + (String(node.name) if is_brow else key)
		if not _materials.has(name):
			_materials[name] = _make_material(key, me, cloth)
			if is_brow:
				_materials[name].set_shader_parameter("far_soften", 0.15 if me.get("bold", false) else 0.5)
		if node.has_meta("face_tex"):
			_materials[name].set_shader_parameter("face_tex", node.get_meta("face_tex"))
		node.material_override = _materials[name]
		node.lod_bias = 2.0   # 사람은 배경보다 늦게 간단해진다
		if key in ["cornea", "eye", "lash", "mouth"] or node.name in FLAT or (me.prefix == "neighbor_" and node.name == "hair__head"):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 왕과 귀족의 천. mode: 0 짜 넣은 무늬, 1 금실로 수놓은 띠, 2 흩뿌린 무늬
static func robe(mode: int, values: Dictionary, over_ := 0.0, close := 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://castle/shaders/robe.gdshader")
	material.set_shader_parameter("weave_tex", load(TEXTURES + "wool.webp"))
	material.set_shader_parameter("weave_normal", load(TEXTURES + "wool_normal.webp"))
	material.set_shader_parameter("gilt_tex", load("res://castle/textures/gilt.webp"))
	material.set_shader_parameter("mode", mode)
	material.set_shader_parameter("over", over_)
	material.set_shader_parameter("close", close)
	for name: String in values:
		var value: Variant = values[name]
		material.set_shader_parameter(name, Vector3(value.r, value.g, value.b) if value is Color else value)
	return material


## 사람의 것이 아닌 작은 물건에 입힐 재질 하나
static func cloth_of(key: String) -> ShaderMaterial:
	if not _materials.has(key):
		_materials[key] = _make_material(key, {}, CLOTHES[key])
	return _materials[key]


## 멀리서는 가벼운 모형으로 바꿔 그리고, 그림자는 간단한 한 덩어리가 맡는다. 모형은 art/light/light.gd가 만든다.
## 부품의 보이는 층과 거리를 정한 다음에 부른다
static func lighten(root: Node, who: String) -> void:
	var file := "res://people/models/%s_light.res" % who
	if not ResourceLoader.exists(file):
		return
	var light: Resource = load(file)
	var parts: Dictionary = light.get_meta("parts")
	if _shade == null:
		_shade = StandardMaterial3D.new()
		_shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	var first: MeshInstance3D
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if first == null:
			first = node
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if parts.has(String(node.name)):
			var far_end := FAR_FROM if has_far(who) else node.visibility_range_end
			var far := _twin(node, parts[String(node.name)], "far_" + node.name)
			far.material_override = node.material_override
			far.visibility_range_begin = LIGHT_FROM
			far.visibility_range_end = far_end
			far.lod_bias = 1.0
		node.visibility_range_end = LIGHT_FROM
		if node.name.begins_with("hair"):
			node.lod_bias = 1.0
	var shade := _twin(first, light.get_meta("shade"), "shade")
	shade.material_override = _shade
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.lod_bias = 0.25     # 그림자는 가장자리가 부드럽다
	if has_far(who):
		shade.visibility_range_end = FAR_FROM
		if first.get_parent().find_child("whole", false, false) == null:
			add_far(first.get_parent(), who).visibility_range_begin = FAR_FROM


static func has_far(who: String) -> bool:
	return ResourceLoader.exists("res://people/models/%s_far.res" % who)


## 멀리서 보이는 한 덩어리를 뼈대에 입힌다. 그림자도 스스로 드리운다
static func add_far(skeleton: Skeleton3D, who: String) -> MeshInstance3D:
	var file: Resource = load("res://people/models/%s_far.res" % who)
	if _far == null:
		_far = ShaderMaterial.new()
		_far.shader = load(SHADERS + "far.gdshader")
	var whole := MeshInstance3D.new()
	whole.name = "whole"
	whole.mesh = file.get_meta("mesh")
	whole.skin = file.get_meta("skin")
	whole.material_override = _far
	whole.layers = 3
	whole.visibility_range_end = Resident.FAR
	whole.add_to_group("light")
	skeleton.add_child(whole)
	return whole


## 자세한 모형 없이 멀리 있는 사람만 세운다. 뼈대는 자세한 모형의 것과 같다
static func make_far(who: String) -> Node3D:
	var root := Node3D.new()
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	var file: Resource = load("res://people/models/%s_far.res" % who)
	for bone: Array in file.get_meta("bones"):
		var i := skeleton.add_bone(bone[0])
		skeleton.set_bone_parent(i, bone[1])
		skeleton.set_bone_rest(i, bone[2])
	skeleton.reset_bone_poses()
	root.add_child(skeleton)
	add_far(skeleton, who)
	return root


## 자세한 모형을 벗는다. 함께 쓰지 않는 재질도 버려 그림이 자리를 차지하지 않게 한다
static func forget(who: String) -> void:
	for name: String in _materials.keys():
		if name.begins_with(who + "/"):
			_materials.erase(name)


static func _twin(node: MeshInstance3D, mesh: Mesh, name: String) -> MeshInstance3D:
	var twin := MeshInstance3D.new()
	twin.name = name
	twin.mesh = mesh
	twin.skin = node.skin
	twin.layers = node.layers
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	twin.add_to_group("light")
	node.get_parent().add_child(twin)
	twin.skeleton = node.skeleton
	return twin


static func _make_material(key: String, person: Dictionary, cloth: Array) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	var kind := key.split("_")[0]
	if not cloth.is_empty():
		var weave: String = cloth[0]
		var values: Dictionary = cloth[1]
		if weave == "brocade":                  # 성 사람들의 무늬 비단
			return robe(0, values, over(key), CLOSE.get(key, 0.0))
		material.shader = load(SHADERS + ("steel" if weave in ["steel", "mail"] else "cloth_slab" if key == "cloth__apron" else "cloth") + ".gdshader")
		var is_wood := weave == "plank"         # 나무는 골목의 널빤지 그림을 나눠 쓴다
		material.set_shader_parameter("weave_tex", load("res://alley/textures/plank.webp" if is_wood else TEXTURES + weave + ".webp"))
		material.set_shader_parameter("weave_normal", load("res://alley/textures/plank_n.webp" if is_wood else TEXTURES + weave + "_normal.webp"))
		for name: String in values:
			var value: Variant = values[name]
			material.set_shader_parameter(name, Vector3(value.r, value.g, value.b) if value is Color else value)
		if over(key) > 0.0:
			material.set_shader_parameter("over", over(key))
			material.set_shader_parameter("close", CLOSE.get(key, 0.0))
		return material
	if kind == "wicker":
		material.shader = load("res://people/shaders/wicker.gdshader")
		material.set_shader_parameter("color_tex", load("res://alley/textures/wicker_basket_01.webp"))
		material.set_shader_parameter("normal_tex", load("res://alley/textures/wicker_basket_01_n.webp"))
		return material
	material.shader = load(SHADERS + ("hair" if kind == "lash" else kind) + ".gdshader")
	match kind:
		"skin":
			var part := key.split("_")[1]
			for map: String in ["color", "normal", "orm"]:
				var file: String = person.head[map] if part == "head" and person.has("head") else person.prefix + part + "_" + map
				var own := "%s_%s_%s" % [person.get("limbs", ""), part, map]
				if ResourceLoader.exists(TEXTURES + own + ".webp") and (part != "head" or String(person.head.color).begins_with(person.limbs)):      # 말하는 고블린은 얼굴이 저마다 다르다
					file = own
				material.set_shader_parameter(map + "_tex", load(TEXTURES + file + ".webp"))
			material.set_shader_parameter("pore_tex", load(TEXTURES + "pore_normal.webp"))
			if over(key) > 0.0:
				material.set_shader_parameter("over", over(key))
			if part != "head":
				material.set_shader_parameter("pore_tiling", 64.0)
				if person.has("tone") and person.get("limbs", "") == "":       # 손은 나눠 쓰는 그림이라 얼굴빛에 맞춰 물들인다
					material.set_shader_parameter("tint", Vector3(0.86, 0.85, 0.83) * Vector3(person.tone.r, person.tone.g, person.tone.b))
		"hair", "lash":
			material.set_shader_parameter("strand_tex", load(TEXTURES + "hair.webp"))
			if kind == "lash":
				material.set_shader_parameter("bright", Vector3(0.16, 0.10, 0.07))
				material.set_shader_parameter("dark", Vector3(0.09, 0.06, 0.045))
				if person.has("clothes"):   # 머리가 세어도 속눈썹은 덜 센다
					material.set_shader_parameter("grey", Vector3(0.20, 0.17, 0.15))
			elif person.has("hair"):
				for i in 3:
					material.set_shader_parameter(["dark", "bright", "grey"][i], person.hair[i])
				material.set_shader_parameter("shade_glow", 2.0)
		"eye":
			material.set_shader_parameter("color_tex", load(TEXTURES + person.get("eye", person.prefix + "eye") + ".webp"))
			if person.get("limbs", ""):
				material.set_shader_parameter("glow", person.glow)
	return material
