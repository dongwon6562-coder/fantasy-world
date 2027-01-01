class_name SpiderBody
extends CrawlerBody
## 숲거미와 거미 어미의 몸짓

const ANGLES := [0.62, 1.18, 1.74, 2.36]          ## 앞에서부터 다리가 뻗는 쪽
const WIDE := [0.98, 0.86, 0.88, 1.04]
const NEAR := 16.0               ## 털을 그리는 거리(크기 1)

static var _meshes := {}
static var _looks := {}

var mother := false
var glow := 0.0                  ## 눈이 빛나는 정도

var _jaws: Array[Node3D] = []
var _belly := Node3D.new()
var _eyes: StandardMaterial3D
var _palps: Array[Node3D] = []


static func make(size: float, is_mother := false) -> SpiderBody:
	var made := SpiderBody.new()
	made.big = size
	made.mother = is_mother
	return made


static func part(key: String) -> Mesh:
	if _meshes.is_empty():
		var model: Node = load("res://beasts/models/spider.glb").instantiate()
		for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = node.mesh
		model.free()
	return _meshes[key]


static func look(hairy: bool) -> ShaderMaterial:
	if not _looks.has(hairy):
		var made := ShaderMaterial.new()
		made.shader = load("res://beasts/shaders/%s.gdshader" % ("fur" if hairy else "hide"))
		if hairy:
			made.set_shader_parameter("strand_tex", load("res://beasts/textures/fur.webp"))
		_looks[hairy] = made
	return _looks[hairy]


func _build() -> void:
	for i in 8:
		var s := 1.0 if i % 2 == 0 else -1.0
		var a: float = ANGLES[i / 2]
		_hips.append(Vector3(s * sin(a) * 0.185, -0.045, -0.02 + cos(a) * 0.20))
		_rests.append(Vector3(s * sin(a) * WIDE[i / 2], 0, cos(a) * WIDE[i / 2]))
	var tail := "_b" if mother else ""
	_piece("head" + tail, _trunk)
	_piece("head_hair" + tail, _trunk)
	_trunk.add_child(_belly)
	_belly.position = Vector3(0, 0.02, -0.26)
	_piece("belly" + tail, _belly)
	_piece("belly_hair" + tail, _belly)
	_eyes = StandardMaterial3D.new()
	_eyes.albedo_color = Color(0.01, 0.008, 0.008)
	_eyes.roughness = 0.06
	_eyes.emission_enabled = true
	_eyes.emission = Color(1.0, 0.20, 0.05)
	_piece("eyes", _trunk).material_override = _eyes
	for s: float in [1.0, -1.0]:
		var jaw := Node3D.new()
		jaw.position = Vector3(0.056 * s, -0.005, 0.255)
		jaw.scale = Vector3(s, 1, 1)
		_trunk.add_child(jaw)
		_piece("jaw", jaw)
		_piece("fang", jaw)
		_jaws.append(jaw)
		for k in 2:                  # 더듬이다리: 다리의 앞마디를 줄여 쓴다
			var palp := Node3D.new()
			_trunk.add_child(palp)
			for key: String in (["tibia", "tibia_hair"] if k == 0 else ["foot", "foot_hair"]):
				_piece(key, palp)
			_palps.append(palp)
	for key: String in ["femur", "tibia", "foot"]:
		_pack(key, part(key), look(false))
		_pack(key + "_hair", part(key + "_hair"), look(true), false)
		_packs[key + "_hair"].visibility_range_end = NEAR * big * 0.8
	_pack("foot_hooks", part("hooks"), look(false), false)


func _piece(key: String, where: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = part(key)
	var hairy := key.contains("hair")
	node.material_override = look(hairy)
	node.layers |= 2
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if hairy or key in ["eyes", "fang"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if hairy:
		node.visibility_range_end = NEAR * big
	where.add_child(node)
	return node


func _place_trunk(speed: float) -> void:
	super(speed)
	if limp > 0.0:                   # 뒤집혀 다리를 오므린다
		var t := smoothstep(0.0, 1.0, limp)
		_trunk.transform = _trunk.transform.interpolate_with(Transform3D(Basis(Vector3.BACK, PI * 0.96).scaled(Vector3.ONE * big), Vector3(0, 0.26 if not mother else 0.36, 0) * big), t)
		_trunk.position.y += sin(PI * t) * 0.25 * big
	_belly.rotation = Vector3(0.10 * sin(_time * 1.3) * 0.3 - 0.35 * rear + 0.14 * crouch - 0.5 * hang, 0.05 * sin(_time * 0.9), 0)
	_eyes.emission_energy_multiplier = glow
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		_jaws[i].rotation = Vector3(-1.05 * gape + 0.03 * sin(_time * 7.0 + i), s * (-0.28 * gape), s * 0.20 * gape)
		var wave := sin(_time * 2.6 + i * 1.7) * 0.06
		var root := Vector3(s * 0.105, -0.03, 0.235)
		var elbow := root + Vector3(s * 0.085, 0.10 + wave + 0.14 * gape, 0.185)
		var tip := elbow + Vector3(-s * 0.035, -0.22 + wave * 1.5 + 0.26 * gape, 0.13)
		_palps[i * 2].transform = rod(root, elbow, 0.46)
		_palps[i * 2 + 1].transform = rod(elbow, tip, 0.46)


func _reach(i: int, foot: Vector3) -> Vector3:
	var s := 1.0 if i % 2 == 0 else -1.0
	var row := i / 2
	var up := rear * (1.0 if row == 0 else 0.55 if row == 1 else 0.0)
	if up > 0.0:                     # 앞다리를 치켜들어 겁을 준다
		var wave := 0.05 * sin(_time * 5.0 + i)
		foot = foot.lerp(Vector3(s * (0.50 + 0.25 * row), 1.05 - 0.25 * row + wave, 0.72 - 0.25 * row) * big, up)
	if lunge > 0.0 and row == 0:     # 앞다리로 움켜쥔다
		foot = foot.lerp(Vector3(s * 0.24, 0.34, 1.10) * big, lunge)
	if hang > 0.0:
		var a: float = ANGLES[row]
		foot = foot.lerp(_trunk.position + Vector3(s * sin(a) * 0.55, -0.35 - 0.1 * sin(_time * 2.0 + i), cos(a) * 0.55) * big, hang)
	if limp > 0.0:
		var a: float = ANGLES[row]
		foot = foot.lerp(Vector3(s * sin(a) * 0.20, 0.62 + 0.06 * sin(i * 2.1), cos(a) * 0.24) * big, smoothstep(0.1, 0.9, limp))
	return foot


## 사진을 찍어 살펴볼 때 쓴다
func study(kind: String) -> void:
	rear = float(kind == "rear")
	gape = float(kind in ["rear", "lunge"])
	lunge = float(kind == "lunge")
	crouch = float(kind == "crouch")
	limp = float(kind == "dead")
	hang = float(kind == "hang")
	_time = 0.7
	settle()
