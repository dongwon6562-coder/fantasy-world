class_name PumpkinPie
extends Food
## 바르바라의 호박 파이 한 조각. 뾰족한 끝부터 베어 문다.

const LONG := 0.135
const WIDE := 0.43               ## 조각의 반쪽 각도
const TALL := 0.030

static var _shapes: Array = []
static var _filling: StandardMaterial3D

var _model := Node3D.new()


func _init() -> void:
	add_child(_model)
	if _shapes.is_empty():
		for i in 3:
			_shapes.append([_soft(i), _crust(i)])
		_filling = StandardMaterial3D.new()
		_filling.albedo_color = Color(0.62, 0.235, 0.040)
		_filling.roughness = 0.36
		_filling.albedo_texture = load("res://alley/textures/plaster.webp")
		_filling.uv1_scale = Vector3.ONE * 0.5
	for i in 3:
		var slice := Node3D.new()
		slice.name = "slice_%d" % i
		for k in 2:
			var node := MeshInstance3D.new()
			node.mesh = _shapes[i][k]
			node.material_override = _filling if k == 0 else Bread._material("crust")
			slice.add_child(node)
			if k == 1:
				node.set_instance_shader_parameter("baked", 1.1)
		_model.add_child(slice)
	_show_eaten()


func _show_eaten() -> void:
	for i in 3:
		var slice := _model.get_node_or_null("slice_%d" % i) as Node3D
		if slice:
			slice.visible = i == eaten


## 먹은 만큼 끝이 사라진 조각에서, 꼭짓점으로부터 r인 자리
static func _at(r: float, a: float, y: float) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r - LONG * 0.6)


static func _face(made: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p: Vector3 in [a, b, c, a, c, d]:
		made.set_uv(Vector2(p.x + p.y * 0.7, p.z + p.y * 0.7) * 9.0)
		made.add_vertex(p)


static func _done(made: SurfaceTool) -> ArrayMesh:
	made.index()
	made.generate_normals()
	return made.commit()


## 잇자국이 난 안쪽 끝
static func _bite(i: int, a: float) -> float:
	return 0.002 if i == 0 else LONG * (0.34 * i + 0.05) - absf(sin(a * 9.0 + i)) * 0.010


static func _soft(i: int) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low := 0.006
	for k in 14:
		var a := lerpf(-WIDE, WIDE, k / 14.0)
		var b := lerpf(-WIDE, WIDE, (k + 1) / 14.0)
		for j in 6:
			var r0 := lerpf(_bite(i, a), LONG * 0.93, j / 6.0)
			var r1 := lerpf(_bite(i, a), LONG * 0.93, (j + 1) / 6.0)
			var s0 := lerpf(_bite(i, b), LONG * 0.93, j / 6.0)
			var s1 := lerpf(_bite(i, b), LONG * 0.93, (j + 1) / 6.0)
			var h := func(r: float) -> float: return TALL * (0.86 + 0.10 * (r / LONG) ** 2)
			_face(made, _at(r0, a, h.call(r0)), _at(s0, b, h.call(s0)), _at(s1, b, h.call(s1)), _at(r1, a, h.call(r1)))
		_face(made, _at(_bite(i, a), a, low), _at(_bite(i, b), b, low), _at(_bite(i, b), b, TALL * 0.86), _at(_bite(i, a), a, TALL * 0.86))
	for side: float in [-1.0, 1.0]:
		var a := WIDE * side
		for j in 6:
			var r0 := lerpf(_bite(i, a), LONG * 0.93, j / 6.0)
			var r1 := lerpf(_bite(i, a), LONG * 0.93, (j + 1) / 6.0)
			var q := [_at(r0, a, low), _at(r0, a, TALL * (0.86 + 0.10 * (r0 / LONG) ** 2)), _at(r1, a, TALL * (0.86 + 0.10 * (r1 / LONG) ** 2)), _at(r1, a, low)]
			if side > 0.0:
				q.reverse()
			_face(made, q[0], q[1], q[2], q[3])
	return _done(made)


static func _crust(i: int) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 밑의 얇은 껍질과, 손가락으로 눌러 물결진 테두리의 단면
	for k in 20:
		var a := lerpf(-WIDE, WIDE, k / 20.0) * 1.01
		var b := lerpf(-WIDE, WIDE, (k + 1) / 20.0) * 1.01
		var ring := func(q: float) -> Array:
			var w := 0.5 + 0.5 * cos(q * 24.0)
			var out := []
			for one: Array in [[_bite(i, q), 0.006], [_bite(i, q), 0.0], [LONG * 0.90, 0.0], [LONG * 1.0, 0.012], [LONG * (1.05 + 0.03 * w), 0.028 + 0.004 * w], [LONG * 1.03, 0.039 + 0.006 * w], [LONG * 0.97, 0.041 + 0.005 * w], [LONG * 0.915, 0.032], [LONG * 0.915, 0.006]]:
				out.append(_at(one[0], q, one[1]))
			return out
		var p: Array = ring.call(a)
		var q: Array = ring.call(b)
		for j in p.size():
			var n := (j + 1) % p.size()
			_face(made, p[j], p[n], q[n], q[j])
		if k == 0 or k == 19:         # 옆에서 보이는 껍질의 단면
			var e: Array = p if k == 0 else q
			for quad: Array in [[2, 3, 7, 8], [3, 4, 5, 7], [5, 6, 7, 7], [0, 1, 2, 8]]:
				var order := quad.duplicate()
				if k == 0:
					order.reverse()
				_face(made, e[order[0]], e[order[1]], e[order[2]], e[order[3]])
	return _done(made)


func filling() -> float:
	return 0.17


func taste() -> String:
	return "달다. 계피와 꿀이 먼저 오고, 호박이 나중에 온다."


func leave_in(eater: Node3D) -> void:
	super(eater)
	eater.hunger.hearty = maxf(eater.hunger.hearty, 240.0)


func remember() -> Dictionary:
	return {kind = "pumpkinpie", eaten = eaten}


static func revive(kept: Dictionary) -> Food:
	var pie := PumpkinPie.new()
	pie.eaten = clampi(int(kept.get("eaten", 0)), 0, 2)
	return pie
