class_name CourtDress
extends Node
## 성 사람들이 옷 위에 걸친 털 깃, 망토, 금실 띠, 레이스. 앉았을 때와 섰을 때의 망토가 따로 있어 자세에 따라 바꿔 건다.
## 모형은 art/castle/court_dress.py가 사람마다 몸과 의자에 맞춰 짓는다.

const FILE := "res://castle/dress/%s_%s.res"
const NEAR := 4.5                ## 이 안에서만 털을 여러 겹으로 그린다
const FAR := 34.0
const GOLD := Color(0.80, 0.52, 0.17)
## 망토의 빛깔, 안감, 털의 빛깔과 밑동, 검은 점, 앉은 자세의 이름, 선 자세의 이름
const LOOKS := {
	"julian": {cloth = Color(0.016, 0.030, 0.150), lining = Color(0.55, 0.50, 0.42), fur = Color(0.84, 0.81, 0.75), root = Color(0.50, 0.46, 0.40), spots = 1.0, sit = "throne", stand = "desk"},
	"hartmann": {cloth = Color(0.016, 0.013, 0.015), lining = Color(0.150, 0.016, 0.018), fur = Color(0.085, 0.056, 0.040), root = Color(0.022, 0.015, 0.012), spots = 0.0, sit = "red", stand = "fire"},
	"ottilie": {cloth = Color(0.030, 0.016, 0.034)},
	"siegrid": {cloth = Color(0.016, 0.030, 0.130), lining = Color(0.035, 0.036, 0.045), stand = "step"},
	"izrik": {cloth = Color(0.090, 0.024, 0.018), gilt = Color(0.60, 0.40, 0.16), fur = Color(0.30, 0.27, 0.235), root = Color(0.085, 0.072, 0.060), spots = 0.0, afield = true},
	"agnes": {cloth = Color(0.022, 0.062, 0.036), gilt = Color(0.86, 0.58, 0.19), fur = Color(0.120, 0.070, 0.040), root = Color(0.030, 0.018, 0.011), spots = 0.0, afield = true},
	"bernhard": {cloth = Color(0.60, 0.57, 0.51), gilt = Color(0.022, 0.022, 0.026), lining = Color(0.022, 0.022, 0.026), stand = "camp", plain = true, afield = true},
}

var _walk: PersonWalk
var _look: Dictionary
var _poses := {}                 # 자세마다의 조각들
var _pose := ""
var _body: PersonBody
var _who := ""
var _made := false
var _pieces: Array[MeshInstance3D] = []
var _away := 0.0                 # 보이지 않게 된 지 몇 초인가


static func hang(body: PersonBody, who: String) -> void:
	if not LOOKS.has(who):
		return
	var dress := CourtDress.new()
	dress.name = "CourtDress"
	dress._body = body
	dress._who = who
	dress._look = LOOKS[who]
	body.skeleton.add_child(dress)


## 성에 들어설 때 미리 읽어 둘 파일들
static func files() -> PackedStringArray:
	var all := PackedStringArray()
	for who: String in LOOKS:
		if LOOKS[who].get("afield", false):      # 성에 오지 않는 사람
			continue
		var parts: Array = ["fur", "fur_far", "band", "lace"]
		for when: String in ["sit", "stand"]:
			if LOOKS[who].has(when):
				parts.append_array(["mantle_" + LOOKS[who][when], "trim_" + LOOKS[who][when]])
		for part: String in parts:
			if ResourceLoader.exists(FILE % [who, part]):
				all.append(FILE % [who, part])
	return all


func _make(body: PersonBody, who: String) -> void:
	var skin: Skin = body.skeleton.get_node("whole").skin
	var gold := {gilt = _look.get("gilt", GOLD), gold = 0.0 if _look.get("plain", false) else 1.0, sheen = 0.6}
	var band := PersonLook.robe(1, gold.merged({tint = _look.cloth * 0.8}), 0.030, 0.8)
	if _look.get("plain", false):             # 수놓지 않은 검은 띠
		band = PersonLook.robe(0, {tint = _look.gilt, gilt = _look.gilt, sheen = 0.5}, 0.030, 0.8)
	for part: String in ["fur", "fur_far", "band", "lace"]:
		var piece := _hang(body.skeleton, skin, who, part)
		if piece == null:
			continue
		match part:
			"band":
				piece.material_override = band
			"lace":
				piece.material_override = PersonLook.robe(0, {tint = Color(0.74, 0.72, 0.68), gilt = Color(0.84, 0.82, 0.78), repeat = Vector2(0.022, 0.03), sheen = 0.2})
			_:
				piece.material_override = _fur()
				if part == "fur":
					piece.visibility_range_end = NEAR
				else:
					piece.visibility_range_begin = NEAR
	var cloak := PersonLook.robe(2, gold.merged({tint = _look.cloth, lining = _look.get("lining", Color.BLACK), repeat = Vector2(0.17, 0.19)}), 0.010)
	if who == "siegrid" or _look.get("plain", false):                      # 기사의 망토에는 수를 놓지 않는다
		cloak.set_shader_parameter("repeat", Vector2(50, 50))
	for when: String in ["sit", "stand"]:
		if not _look.has(when):
			continue
		_poses[when] = []
		for part: String in ["mantle", "trim"]:
			var piece := _hang(body.skeleton, skin, who, part + "_" + _look[when])
			if piece == null:
				continue
			piece.material_override = cloak if part == "mantle" else band
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if part == "mantle" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.visible = false
			_poses[when].append(piece)
	_made = true
	_pose = ""


func _hang(skeleton: Skeleton3D, skin: Skin, who: String, part: String) -> MeshInstance3D:
	if not ResourceLoader.exists(FILE % [who, part]):
		return null
	var piece := MeshInstance3D.new()
	piece.name = "dress_" + part
	_pieces.append(piece)
	piece.mesh = load(FILE % [who, part])
	piece.skin = skin
	piece.skeleton = NodePath("..")
	piece.layers = 3
	piece.visibility_range_end = FAR
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skeleton.add_child(piece)
	return piece


func _fur() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://castle/shaders/fur.gdshader")
	material.set_shader_parameter("fur_tex", load("res://castle/textures/fur.webp"))
	for name: String in ["tint", "root"]:
		var dye: Color = _look.fur if name == "tint" else _look.root
		material.set_shader_parameter(name, Vector3(dye.r, dye.g, dye.b))
	material.set_shader_parameter("spots", _look.spots)
	material.set_shader_parameter("over", 0.03)
	return material


## 옷은 성에 있는 동안에만 걸친다. 성을 나서면 메모리에서 내려놓는다
func _process(delta: float) -> void:
	if not _body.skeleton.is_visible_in_tree():
		_away += delta
		if _made and _away > 4.0:
			for piece in _pieces:
				piece.queue_free()
			_pieces.clear()
			_poses.clear()
			_made = false
		return
	_away = 0.0
	if not _made:
		_walk = _body.walk
		_make(_body, _who)
	var now := "sit" if _walk != null and _walk.is_seated() and _poses.has("sit") else "stand"
	if now == _pose:
		return
	_pose = now
	for when: String in _poses:
		for piece: MeshInstance3D in _poses[when]:
			piece.visible = when == now
