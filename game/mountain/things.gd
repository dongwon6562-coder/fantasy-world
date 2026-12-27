class_name MountainThings
extends Node3D
## 산에 사람과 짐승이 남긴 것: 돌탑, 목동의 산막, 흔들다리, 비룡의 둥지, 꼭대기의 장대. 모형은 art/mountain/things.py가 만든다.

const MODEL := "res://mountain/models/things.glb"
const INN := "res://inn/textures/"
const BAKERY := "res://bakery/textures/"
const ALLEY := "res://alley/textures/"
## 재질 이름: [그림, 셰이더 값]
const LOOKS := {
	"rock": [ALLEY + "rock", {tint = Color(0.62, 0.59, 0.55), saturation = 0.6, moss = 0.12}],
	"plank": [ALLEY + "plank", {tint = Color(0.98, 0.90, 0.80), saturation = 0.45}],
	"shingle": [ALLEY + "plank", {tint = Color(0.72, 0.68, 0.62), saturation = 0.30, moss = 0.35}],
	"log": [ALLEY + "timber", {tint = Color(1.55, 1.30, 1.02), saturation = 0.45}],
	"timber": [ALLEY + "timber", {tint = Color(1.05, 0.85, 0.66), saturation = 0.6}],
	"bark": [BAKERY + "bark", {tint = Color(0.72, 0.63, 0.54), saturation = 0.5}],
	"driftwood": [ALLEY + "timber", {tint = Color(1.45, 1.25, 1.02), saturation = 0.25}],
	"logend": ["res://house/textures/logend", {}],
	"sack": [BAKERY + "sack", {tint = Color(0.70, 0.60, 0.46)}],
	"straw": ["res://lower/textures/straw", {tint = Color(0.56, 0.48, 0.34), saturation = 0.6}],
	"wool": [INN + "wool", {tint = Color(0.60, 0.52, 0.46)}],
	"ash": [ALLEY + "mud", {tint = Color(0.62, 0.60, 0.58), saturation = 0.1}],
	"char": [BAKERY + "bark", {tint = Color(0.10, 0.09, 0.085), saturation = 0.2}],
	"bone": [ALLEY + "plaster", {tint = Color(1.02, 0.94, 0.78)}],
	"horn": [BAKERY + "bark", {tint = Color(0.62, 0.52, 0.40), saturation = 0.4}],
	"shell": [ALLEY + "plaster", {tint = Color(0.60, 0.55, 0.42), moss = 0.0}],
}
const NEST := Vector3(-214.5, 113.0, -55.5)
const HUT := Vector3(-154.8, 51.12, -54.8)
const HUT_WAY := 1.95            ## 산막의 문이 바라보는 쪽
const TOP := Vector3(-237.6, 136.1, -65.6)
const BRIDGE := [Vector3(-172, 66, -82), Vector3(-180, 66, -98)]
const SAG := 0.85
## 조각: [자리, 도는 각도, 크기, 보이는 거리]
const LAID := [
	["sign", Vector3(-57.6, -0.45, -50.8), 0.9, 1.0, 60.0], ["cairn", Vector3(-89.5, 11.45, -52.0), 0.4, 1.0, 160.0], ["cairn", Vector3(-227.6, 105.4, -101.2), 1.9, 0.85, 160.0],
	["cairn", Vector3(-129.3, 38.5, -36.2), 2.7, 0.7, 120.0], ["hut", HUT, HUT_WAY, 1.0, 420.0], ["nest", NEST, 0.3, 1.0, 120.0],
	["egg", NEST + Vector3(0.25, 0.10, 0.12), 0.4, 1.0, 50.0], ["egg", NEST + Vector3(-0.16, 0.10, 0.30), 2.0, 0.95, 50.0], ["egg", NEST + Vector3(-0.02, 0.10, -0.17), 4.1, 1.04, 50.0],
	["bones", Vector3(-219.6, 113.02, -57.2), 0.8, 1.15, 70.0], ["bones", Vector3(-211.0, 113.02, -61.6), 3.4, 0.9, 70.0], ["bones", Vector3(-209.8, 113.02, -53.6), 5.0, 1.0, 70.0],
	["pole", TOP, 0.6, 1.0, 300.0], ["cairn", TOP + Vector3(0, -0.05, 0), 1.0, 0.62, 200.0]]

var bridge: Node3D
var _pieces := {}
var _time := 0.0


func _ready() -> void:
	var all: Node = load(MODEL).instantiate()
	for node: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		var name := String(node.name).split("__")
		_pieces.get_or_add(name[0], {})[name[1]] = node.mesh
	all.free()
	for one: Array in LAID:
		_put(one[0], Transform3D(Basis(Vector3.UP, one[2]).scaled(Vector3.ONE * float(one[3])), one[1]), one[4])
	var way: Vector3 = BRIDGE[1] - BRIDGE[0]
	bridge = _put("bridge", Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), BRIDGE[0]), 260.0)
	_make_solid()


## 흔들다리 위에 있는가
static func on_bridge(at: Vector3) -> bool:
	var a := Vector2(BRIDGE[0].x, BRIDGE[0].z)
	var b := Vector2(BRIDGE[1].x, BRIDGE[1].z)
	var here := Vector2(at.x, at.z)
	return at.y > BRIDGE[0].y - 2.0 and here.distance_to(Geometry2D.get_closest_point_to_segment(here, a, b)) < 0.95


func _put(piece: String, at: Transform3D, upto: float) -> Node3D:
	var root := Node3D.new()
	root.transform = at
	add_child(root)
	for stuff: String in _pieces[piece]:
		var node := MeshInstance3D.new()
		node.mesh = _pieces[piece][stuff]
		if stuff == "banner":
			var look := ShaderMaterial.new()
			look.shader = load("res://mountain/shaders/banner.gdshader")
			look.set_shader_parameter("weave", load(INN + "linen.webp"))
			node.material_override = look
		else:
			node.material_override = HouseModel.material("mountain_" + stuff, LOOKS[stuff][0], LOOKS[stuff][1])
		node.visibility_range_end = upto if stuff in ["rock", "shingle", "log", "banner", "plank", "driftwood"] else minf(upto, 60.0)
		if stuff in ["straw", "ash", "bone", "horn", "shell", "logend", "char"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	return root


func _make_solid() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var hut := Transform3D(Basis(Vector3.UP, HUT_WAY), HUT)
	for wall: Array in [[Vector3(0, 0.9, -1.6), Vector3(4.6, 2.2, 0.5)], [Vector3(-2.05, 0.9, 0), Vector3(0.5, 2.2, 3.7)], [Vector3(2.05, 0.9, 0), Vector3(0.5, 2.2, 3.7)],
			[Vector3(-1.28, 0.9, 1.6), Vector3(1.55, 2.2, 0.5)], [Vector3(1.28, 0.9, 1.6), Vector3(1.55, 2.2, 0.5)], [Vector3(1.42, 0.2, -0.88), Vector3(0.6, 0.5, 0.7)]]:
		_box(body, hut * Transform3D(Basis(), wall[0]), wall[1])
	for one: Array in LAID:
		if one[0] == "cairn":
			_box(body, Transform3D(Basis(), one[1] + Vector3(0, 0.7 * one[3], 0)), Vector3(0.95, 1.5, 0.95) * one[3])
	# 다리: 처진 바닥과 양옆의 밧줄
	var long: float = BRIDGE[0].distance_to(BRIDGE[1])
	var points := PackedVector3Array()
	var sag := func(z: float) -> float: return -SAG * 4.0 * (z / long) * (1.0 - z / long) + 0.045
	for i in 20:
		var a := long * i / 20.0
		var b := long * (i + 1) / 20.0
		var p := [Vector3(-0.72, sag.call(a), a), Vector3(0.72, sag.call(a), a), Vector3(0.72, sag.call(b), b), Vector3(-0.72, sag.call(b), b)]
		points.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])
		for s: float in [-1.0, 1.0]:
			var q := [Vector3(s * 0.72, sag.call(a) - 0.2, a), Vector3(s * 0.72, sag.call(b) - 0.2, b), Vector3(s * 0.72, sag.call(b) + 2.4, b), Vector3(s * 0.72, sag.call(a) + 2.4, a)]
			points.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	# 어귀: 울퉁불퉁한 바위에 발이 걸리지 않게 바닥보다 살짝 높은 판을 깔고, 그 앞은 비탈로 낮춘다
	var lip: float = sag.call(0.5) + 0.01
	for plate: Array in [[-1.0, 0.045, 0.5, lip], [-2.4, -0.65, -1.0, 0.045]]:
		for far_end: bool in [false, true]:
			var a: float = long - plate[0] if far_end else plate[0]
			var b: float = long - plate[2] if far_end else plate[2]
			var p := [Vector3(-0.72, plate[1], a), Vector3(0.72, plate[1], a), Vector3(0.72, plate[3], b), Vector3(-0.72, plate[3], b)]
			points.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(points)
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = bridge.transform
	body.add_child(node)


func _box(body: StaticBody3D, at: Transform3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	body.add_child(node)


func _process(delta: float) -> void:
	_time += delta
	if bridge.position.distance_to(get_viewport().get_camera_3d().global_position) < 90.0:         # 바람에 흔들리는 다리
		bridge.rotation.z = sin(_time * 1.7) * 0.012 + sin(_time * 0.63) * 0.018
