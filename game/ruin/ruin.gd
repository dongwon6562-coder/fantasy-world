class_name Ruin
extends Node3D
## 숲 너머의 옛 유적. 무너진 마당에서 계단을 내려가면 빛이 들지 않는 지하가 있다. 모형은 art/ruin이 만들고 자리는 세상 좌표 그대로다.
## 사람과 몬스터가 함께 살던 옛 나라의 도시. 마을에는 기억하는 사람이 없고, 홀의 벽화만 그것을 말해 준다.

const MODEL := "res://ruin/models/ruin.glb"
const PICTURES := "res://ruin/textures/"
const COURT := Rect2(-39.7, -128.3, 15.4, 14.6)            ## 마당: x, z, 폭, 길이
const DEPTH := Rect2(-46.0, -131.0, 20.4, 23.0)            ## 지하 방들이 있는 네모
const ROOF := -6.3               ## 지하에서 이보다 높은 곳은 없다
const DOOR_Z := -127.3           ## 계단 끝의 문
const BLIND_X := -34.2           ## 여기를 지나면 계단으로 바깥이 보이지 않는다
const SEEN := 95.0               ## 마당이 보이는 거리
## 재질: [그림, 셰이더 값]
const SURFACES := {
	"stone": [PICTURES + "stone", {tint = Color(0.86, 0.83, 0.79)}],
	"carving": [PICTURES + "stone", {tint = Color(0.86, 0.83, 0.79), carved = true, carve_size = 1.02}],
	"dirt": ["res://alley/textures/mud", {tint = Color(0.50, 0.48, 0.45), saturation = 0.3}],
	"bark": ["res://bakery/textures/bark", {tint = Color(1.25, 1.08, 0.92), saturation = 0.6}],
	"coal": ["res://bakery/textures/bark", {tint = Color(0.10, 0.095, 0.09), saturation = 0.1}],
	"silver": [PICTURES + "stone", {tint = Color(0.95, 0.93, 0.88), metal = 0.25, gloss = 0.55, saturation = 0.2}],
	"iron": ["res://alley/textures/rock", {tint = Color(0.16, 0.13, 0.11), metal = 0.55, gloss = 0.35, saturation = 0.4}],
	"relic": [PICTURES + "stone", {tint = Color(0.13, 0.20, 0.22), gloss = 1.0, saturation = 0.3}],
}

static var here: Ruin

var plan: Dictionary = load("res://ruin/plan.json").data

var _pieces := {}                # 조각: {재질: 모형}
var _materials := {}
var _above := Node3D.new()       # 땅 위의 것
var _below := Node3D.new()       # 지하의 것
var _body := StaticBody3D.new()
var _air := AudioStreamPlayer.new()     # 지하의 울림과 물방울 소리
var _deep := false               # 바깥을 쉬게 했다


static func is_built() -> bool:
	return is_instance_valid(here)


## 지하에 있는가
static func holds(at: Vector3) -> bool:
	return at.y < ROOF and at.z < DOOR_Z + 0.2 and DEPTH.has_point(Vector2(at.x, at.z)) or at.y < ROOF and at.z > -126.5 and at.x < -33.4 and DEPTH.has_point(Vector2(at.x, at.z)) \
			or at.y < ROOF - 0.6 and at.z > -119.2 and DEPTH.has_point(Vector2(at.x, at.z))


## 지하 어디든, 더 깊은 곳까지
static func is_under(at: Vector3) -> bool:
	return holds(at) or Deep.holds(at)


## 돌바닥 위에 있는가
static func has_floor(at: Vector3) -> bool:
	return is_under(at) or COURT.has_point(Vector2(at.x, at.z))


func _ready() -> void:
	here = self
	add_child(_above)
	add_child(_below)
	add_child(_body)
	take_apart(load(MODEL).instantiate())
	for name: String in _pieces:
		if name.begins_with("court"):
			var part := piece(name, false)
			_above.add_child(part)
			for mesh: MeshInstance3D in part.get_children():
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				mesh.visibility_range_end = SEEN
		elif name in ["stair", "rooms", "hall", "sign"]:
			var part := piece(name)
			_below.add_child(part)
			for mesh: MeshInstance3D in part.get_children():
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_block()
	_add_shades()
	_add_shaft()
	add_child(RuinFinds.new(self))
	add_child(RuinMurals.new(self))
	add_child(Rockback.new())
	add_child(Deep.new(self))
	_air.stream = load("res://ruin/sounds/cave.ogg")
	_air.stream.loop = true
	_air.volume_db = -60.0
	add_child(_air)


## 모형을 조각으로 나누어 둔다. 이름은 "조각__재질"이다
func take_apart(made: Node) -> void:
	for node: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
		var name := String(node.name).split("__")
		_pieces.get_or_add(name[0], {})[name[1]] = node.mesh
	made.free()


func surface(key: String, deep := true) -> ShaderMaterial:
	var id := key + ("" if deep else "@")
	if not _materials.has(id):
		var material := ShaderMaterial.new()
		if key == "crystal":
			material.shader = load("res://ruin/shaders/crystal.gdshader")
			_materials[id] = material
			return material
		material.shader = load("res://ruin/shaders/%s.gdshader" % ("under" if deep else "ruin"))
		material.set_shader_parameter("albedo_tex", load(SURFACES[key][0] + ".webp"))
		material.set_shader_parameter("detail_tex", load(SURFACES[key][0] + "_n.webp"))
		material.set_shader_parameter("carving_tex", load(PICTURES + "carving.webp"))
		material.set_shader_parameter("under", float(deep))
		for name: String in SURFACES[key][1]:
			var value: Variant = SURFACES[key][1][name]
			material.set_shader_parameter(name, Vector3(value.r, value.g, value.b) if value is Color else value)
		_materials[id] = material
	return _materials[id]


## 조각 하나를 새로 만든다
func piece(name: String, deep := true) -> Node3D:
	var root := Node3D.new()
	for key: String in _pieces[name]:
		var node := MeshInstance3D.new()
		node.mesh = _pieces[name][key]
		node.material_override = surface(key, deep)
		root.add_child(node)
	return root


func _block() -> void:
	block_with(plan.solid)
	# 천장이 무너진 틈으로 떨어지지 않게 막는다
	var lid := BoxShape3D.new()
	var hole: Array = plan.crack
	lid.size = Vector3(1.6, 0.5, 1.6)
	var node := CollisionShape3D.new()
	node.shape = lid
	node.position = Vector3((hole[0] + hole[1]) * 0.5, hole[4] - 0.18, (hole[2] + hole[3]) * 0.5)
	_body.add_child(node)


## 부딪히는 상자: 가운데, 크기, 도는 각, 기우는 각
func block_with(boxes: Array) -> void:
	for box: Array in boxes:
		var shape := BoxShape3D.new()
		shape.size = Vector3(box[3], box[4], box[5])
		var node := CollisionShape3D.new()
		node.shape = shape
		node.transform = Transform3D(Basis(Vector3.UP, box[6]) * Basis(Vector3.RIGHT, box[7]), Vector3(box[0], box[1], box[2]))
		_body.add_child(node)


func _add_shades() -> void:
	_below.add_child(shades_of(plan.solid))


## 지하의 돌은 촘촘해서, 빛 마법의 그림자는 부딪히는 상자로 만든 성긴 모형이 대신 드리운다
static func shades_of(boxes: Array) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for box: Array in boxes:
		if box[1] > -6.8:
			continue
		var mesh := BoxMesh.new()
		mesh.size = Vector3(box[3], box[4], box[5]) - Vector3.ONE * (0.26 if box[3] == 0.86 else 0.14)
		tool.append_from(mesh, 0, Transform3D(Basis(Vector3.UP, box[6]) * Basis(Vector3.RIGHT, box[7]), Vector3(box[0], box[1], box[2])))
	var shades := MeshInstance3D.new()
	shades.mesh = tool.commit()
	shades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return shades


## 틈으로 드는 빛줄기: 서로 엇갈린 얇은 막 여섯 장
func _add_shaft() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var way := Vector2.from_angle(PI * i / 6.0) * 0.62
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var across := corner.x * 2.0 - 1.0
			tool.set_uv(corner)
			tool.add_vertex(Vector3(way.x * across, corner.y, way.y * across))
	var shaft := MeshInstance3D.new()
	shaft.mesh = tool.commit()
	var material := ShaderMaterial.new()
	material.shader = load("res://ruin/shaders/shaft.gdshader")
	shaft.material_override = material
	shaft.custom_aabb = AABB(Vector3(-48, -11, -122), Vector3(24, 7, 20))
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_below.add_child(shaft)
	var motes := CPUParticles3D.new()
	motes.position = Vector3(-37.5, -8.2, -112.5)
	motes.amount = 40
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(1.3, 2.0, 1.3)
	motes.gravity = Vector3(0, -0.006, 0)
	motes.spread = 180.0
	motes.initial_velocity_max = 0.04
	motes.scale_amount_min = 0.4
	motes.color = Color(0.9, 0.86, 0.74, 0.5)
	motes.color_ramp = Speck.fade([[0.0, 0.0], [0.3, 0.8], [0.7, 0.8], [1.0, 0.0]])
	motes.mesh = Speck.mesh(0.011)
	_below.add_child(motes)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	var lower := Deep.holds(eye)
	var under := lower or holds(eye)
	_below.visible = lower and eye.y > -12.5 or under and not lower or Vector2(eye.x + 32.0, eye.z + 124.0).length() < 26.0 and eye.z < -108.0
	var dark := 0.0
	if under:
		dark = 1.0 if lower or eye.x < BLIND_X or eye.z > -126.5 else smoothstep(-127.4, -129.6, eye.z) * 0.9
	if FenCrypt.inside:
		under = true
		dark = 1.0
	RenderingServer.global_shader_parameter_set("cave", dark)
	_air.volume_db = linear_to_db(maxf(dark * 0.55, 0.001))
	if dark > 0.0 and not _air.playing:
		_air.play()
	elif dark <= 0.0 and _air.playing:
		_air.stop()
	var deep := under and dark >= 1.0
	if deep != _deep:
		_deep = deep
		_above.visible = not deep
		get_tree().call_group("outside", "tell", "ruin", deep, 0.9 if deep else 0.0)
		(get_parent().get_node("Environment") as WorldEnvironment).environment.fog_enabled = not deep
