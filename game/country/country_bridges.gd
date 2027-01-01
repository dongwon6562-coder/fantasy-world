class_name CountryBridges
extends Node3D
## 나라의 길이 강을 건너는 돌다리. 강폭에 맞춰 무지개 모양의 구멍을 셋, 다섯, 일곱으로 나눈다. 자리는 art/plan/base.py의 ways가 정한다.
## 값: x, z, 다리 바닥의 높이, 방향, 길이, 길의 반폭, 물의 높이, 강의 반폭

const SEEN := 1100.0
const RAIL := 0.95               ## 난간의 높이

var _all: Array
var _built := {}
var _eye := Vector2.INF
var _stone: ShaderMaterial


func _init(all: Array) -> void:
	_all = all
	_stone = HouseModel.material("country_bridge", "res://alley/textures/rock", {tint = Color(0.92, 0.88, 0.80), saturation = 0.55, moss = 0.35, normal_depth = 1.2})


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := Vector2(camera.global_position.x, camera.global_position.z)
	if eye.distance_to(_eye) < 20.0:
		return
	var near := SEEN          # 한 번에 하나씩, 가까운 것부터 짓는다
	var next := -1
	for i in _all.size():
		var away := eye.distance_to(Vector2(_all[i][0], _all[i][1]))
		if away < near and not _built.has(i):
			near = away
			next = i
		elif away > SEEN + 100.0 and _built.has(i):
			_built[i].queue_free()
			_built.erase(i)
	if next < 0:
		_eye = eye
		return
	_built[next] = _build(_all[next])
	add_child(_built[next])


func _build(one: Array) -> StaticBody3D:
	var long: float = one[4]
	var half: float = one[5] + 0.35
	var deck: float = one[2]
	var arches := clampi(roundi(long / 13.0), 1, 11) | 1
	var bay := long / arches
	var pier := minf(0.9 + bay * 0.05, 1.7)
	var foot: float = one[6] - 3.4 - deck
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := arches * 14
	var top := PackedFloat32Array()          # 다리의 등은 가운데가 조금 솟는다
	var low := PackedFloat32Array()
	var along := PackedFloat32Array()
	for i in n + 1:
		var x := -long * 0.5 + long * i / n
		along.append(x)
		top.append(minf(0.55, long * 0.018) * (1.0 - pow(2.0 * x / long, 2.0)))
		var u := fposmod(x + long * 0.5, bay) - bay * 0.5
		var span := bay * 0.5 - pier
		var rise := minf(-foot - 3.6 + 0.2, span * 0.95)
		rise = maxf(rise, 0.7)
		low.append(foot if absf(u) >= span else maxf(-0.55 - rise * (1.0 - sqrt(maxf(1.0 - pow(u / span, 2.0), 0.0))), foot))
	for side: float in [-1.0, 1.0]:
		var out := Vector3(0, 0, side)
		for i in n:
			var a := along[i]
			var b := along[i + 1]
			var z := side * (half + 0.34)
			_quad(tool, Vector3(a, low[i], z), Vector3(b, low[i + 1], z), Vector3(b, top[i + 1] + RAIL, z), Vector3(a, top[i] + RAIL, z), out, 0.9)
			_quad(tool, Vector3(a, top[i], side * half), Vector3(b, top[i + 1], side * half), Vector3(b, top[i + 1] + RAIL, side * half), Vector3(a, top[i] + RAIL, side * half), -out, 0.8)
			_quad(tool, Vector3(a, top[i] + RAIL, side * half), Vector3(b, top[i + 1] + RAIL, side * half), Vector3(b, top[i + 1] + RAIL, z), Vector3(a, top[i] + RAIL, z), Vector3.UP, 1.0)
		for end: float in [-1.0, 1.0]:
			var x := end * long * 0.5
			_quad(tool, Vector3(x, foot, side * half), Vector3(x, foot, side * (half + 0.34)), Vector3(x, RAIL, side * (half + 0.34)), Vector3(x, RAIL, side * half), Vector3(end, 0, 0), 0.9)
	for i in n:
		var a := along[i]
		var b := along[i + 1]
		_quad(tool, Vector3(a, top[i], -half), Vector3(b, top[i + 1], -half), Vector3(b, top[i + 1], half), Vector3(a, top[i], half), Vector3.UP, 1.0)
		var tilt := Vector3(low[i + 1] - low[i], -(b - a), 0).normalized()
		_quad(tool, Vector3(a, low[i], -half - 0.34), Vector3(b, low[i + 1], -half - 0.34), Vector3(b, low[i + 1], half + 0.34), Vector3(a, low[i], half + 0.34), tilt, 0.55)
	for end: float in [-1.0, 1.0]:          # 땅이 조금 낮아도 걸려 넘어지지 않게, 다리 끝의 돌바닥을 땅속까지 비스듬히 잇는다
		var x := end * long * 0.5
		var far := x + end * 4.5
		_quad(tool, Vector3(x, 0, -half), Vector3(far, -1.5, -half), Vector3(far, -1.5, half), Vector3(x, 0, half), Vector3(end * 0.3, 1, 0).normalized(), 0.95)
		for side: float in [-1.0, 1.0]:
			_quad(tool, Vector3(x, 0, side * half), Vector3(far, -1.5, side * half), Vector3(far, -3.0, side * half), Vector3(x, -3.0, side * half), Vector3(0, 0, side), 0.8)
	for k in range(1, arches):              # 물살을 가르는 뾰족한 기둥
		var x := -long * 0.5 + bay * k
		for side: float in [-1.0, 1.0]:
			var z := side * (half + 0.34)
			var tip := Vector3(x, 0, z + side * (pier + 0.3))
			for end: float in [-1.0, 1.0]:
				var from := Vector3(x + end * pier, 0, z)
				var face := Vector3(end * (pier + 0.3), 0, side * pier).normalized()
				var high := -1.1
				_quad(tool, from + Vector3(0, foot, 0), tip + Vector3(0, foot, 0), tip + Vector3(0, high - 0.5, 0), from + Vector3(0, high, 0), face, 0.85)
				_quad(tool, from + Vector3(0, high, 0), tip + Vector3(0, high - 0.5, 0), Vector3(x, high + 0.5, z), Vector3(x, high + 0.5, z), (face + Vector3.UP * 1.6).normalized(), 1.0)
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = _stone
	node.visibility_range_end = SEEN
	var body := StaticBody3D.new()
	body.add_child(node)
	var shape: ConcavePolygonShape3D = node.mesh.create_trimesh_shape()
	shape.backface_collision = true
	var solid := CollisionShape3D.new()
	solid.shape = shape
	body.add_child(solid)
	body.transform = Transform3D(Basis(Vector3.UP, -one[3]), Vector3(one[0], deck, one[1]))
	return body


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, shade: float) -> void:
	var flip := (b - a).cross(c - a).dot(n) > 0.0
	for p: Vector3 in ([a, c, b, a, d, c] if flip else [a, b, c, a, c, d]):
		tool.set_normal(n)
		tool.set_color(Color(shade, 0, 1.0))
		tool.set_uv(Vector2(p.x, p.z) * 0.45 if absf(n.y) > 0.6 else Vector2(p.x + p.z, -p.y) * 0.45)
		tool.add_vertex(p)
