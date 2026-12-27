class_name HollowGarden
extends Node3D
## 약초밭 둘과 연못 섬의 흰 꽃. 시들어 있다가 치유 마법을 받으면 되살아나 꽃을 피운다.

const LOW := 0.12                ## 시든 정도
const GROW := 0.45               ## 1초에 살아나는 만큼
const HOLDS := 3                 ## 이만큼 날이 지나면 다시 시든다

## 꽃밭마다: 가운데, 도는 각도, 반폭, 포기 수, 꽃잎 색
var beds: Array[Dictionary] = []

var _hollow: Hollow


func _init(hollow: Hollow) -> void:
	_hollow = hollow


func _ready() -> void:
	var floor_: float = _hollow.middle.y
	_plant("sage", Transform3D(Basis(Vector3.UP, 0.5), Vector3(25.6, floor_ + 0.12, -115.4)), Vector2(1.05, 0.44), 26, Color(0.42, 0.30, 0.78), 1.0, LOW)
	_plant("glow", Transform3D(Basis(Vector3.UP, 1.25), Vector3(27.4, floor_ + 0.10, -117.6)), Vector2(1.05, 0.44), 22, Color(0.92, 0.62, 0.22), 0.9, LOW)
	_plant("white", Transform3D(Basis(), _hollow.isle), Vector2(0.30, 0.30), 9, Color(0.86, 0.92, 0.95), 0.9, 1.0)
	add_to_group("healable")
	Memory.keep(self, "hollow_garden")


func remember() -> Dictionary:
	var out := {}
	for bed: Dictionary in beds:
		out[bed.name] = [bed.life, bed.day]
	return out


func recall(kept: Dictionary) -> void:
	for bed: Dictionary in beds:
		if kept.has(bed.name):
			bed.goal = float(kept[bed.name][0])
			bed.life = bed.goal
			bed.day = int(kept[bed.name][1])
			_show(bed)


func is_blooming(name: String) -> bool:
	return beds.any(func(bed: Dictionary) -> bool: return bed.name == name and bed.goal > 0.9)


## 치유 마법이 닿을 수 있는 곳: 시든 꽃밭. from에서 가장 가까운 것
func heal_at(from: Vector3, way: Vector3) -> Dictionary:
	for bed: Dictionary in beds:
		if bed.goal < 0.9:
			var gap: Vector3 = bed.at.origin - from
			if gap.length() < 3.6 and gap.normalized().dot(way) > 0.6:
				return {at = bed.at.origin + Vector3(0, 0.25, 0), do = _revive.bind(bed), word = "시든 풀이 고개를 든다."}
	return {}


func _revive(_power: float, bed: Dictionary) -> void:
	bed.goal = 1.0
	bed.day = Day.count
	get_tree().call_group("irma", "see_bloom", bed.name)


func _plant(name: String, at: Transform3D, wide: Vector2, count: int, petal: Color, size: float, life: float) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _flower(count, name == "sage")
	many.instance_count = count
	var dice := RandomNumberGenerator.new()
	dice.seed = count
	for i in count:
		var spot := Vector3(lerpf(-wide.x, wide.x, (i + 0.5) / count) + dice.randf_range(-0.05, 0.05), 0, dice.randf_range(-wide.y, wide.y)) if wide.x > 0.5 else Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * wide.x * sqrt((i + 0.4) / count)
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * size * dice.randf_range(0.8, 1.2)), spot))
		many.set_instance_custom_data(i, Color(life, dice.randf(), 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	var look := ShaderMaterial.new()
	look.shader = load("res://hollow/shaders/bloom.gdshader")
	look.set_shader_parameter("petal", Vector3(petal.r, petal.g, petal.b))
	node.material_override = look
	node.transform = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 34.0
	add_child(node)
	beds.append({name = name, at = at, node = node, life = life, goal = life, day = -9})


func _show(bed: Dictionary) -> void:
	var many: MultiMesh = bed.node.multimesh
	for i in many.instance_count:
		var kept := many.get_instance_custom_data(i)
		kept.r = clampf(bed.life * 1.5 - 0.5 * kept.g, LOW, 1.0)
		many.set_instance_custom_data(i, kept)


func _process(delta: float) -> void:
	for bed: Dictionary in beds:
		if bed.name != "white" and bed.goal > 0.9 and Day.count - int(bed.day) > HOLDS:
			bed.goal = LOW
		if bed.life != bed.goal:
			bed.life = move_toward(bed.life, bed.goal, delta * GROW)
			_show(bed)


## 한 포기. spikes면 세이지처럼 이삭에 층층이 피고, 아니면 줄기 끝에 납작한 꽃이 핀다.
## 정점 색 R은 1이면 꽃잎, 0.6이면 꽃의 가운데, G는 뿌리에서 떨어진 정도, B는 밝기. UV는 잎의 폭(-1~1)과 길이
func _flower(seed_: int, spikes: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_ * 7
	for k in 9:                          # 밑동에 둘러 난 잎
		var b := k * 2.4 + dice.randf_range(-0.3, 0.3)
		_leaf(tool, Vector3.ZERO, Vector3(cos(b), dice.randf_range(0.5, 1.1), sin(b)) * dice.randf_range(0.09, 0.14), 0.017, 0.0, 0.0, 0.35, dice.randf_range(0.55, 0.85))
	for s in 7:
		var a := s * 0.898 + dice.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var tall := dice.randf_range(0.27, 0.44)
		var tip := out * dice.randf_range(0.04, 0.12) + Vector3(0, tall, 0)
		_leaf(tool, Vector3.ZERO, tip, 0.0035, 0.0, 0.0, 1.0, 0.6)
		for k in 8:                      # 줄기에 마주 난 잎
			var t := 0.12 + floorf(k * 0.5) * 0.13
			var from := tip * t
			var b := a + PI * (k % 2) + floorf(k * 0.5) * 1.57 + dice.randf_range(-0.3, 0.3)
			var way := Vector3(cos(b), dice.randf_range(0.35, 0.8), sin(b)) * dice.randf_range(0.055, 0.085) * (1.2 - t * 0.8)
			_leaf(tool, from, from + way, way.length() * 0.2, 0.0, t, t + 0.1, dice.randf_range(0.7, 1.1))
		if spikes:
			for ring in 7:
				var from := tip * lerpf(0.62, 1.0, ring / 6.0)
				for k in 5:
					var b := k * TAU / 5.0 + ring * 0.7
					var way := Vector3(cos(b), 0.7, sin(b)) * lerpf(0.021, 0.009, ring / 6.0)
					_leaf(tool, from, from + way, way.length() * 0.38, 1.0, 1.0, 1.0, dice.randf_range(0.6, 1.15))
		elif s < 5:
			var up := (Vector3.UP + out * 0.5).normalized()
			var side := up.cross(Vector3(out.z, 0, -out.x)).normalized()
			var across := up.cross(side)
			for k in 12:
				var way := (side * cos(k * TAU / 12.0) + across * sin(k * TAU / 12.0) + up * dice.randf_range(0.1, 0.35)) * 0.026
				_leaf(tool, tip, tip + way, 0.0052, 1.0, 1.0, 1.0, dice.randf_range(0.8, 1.1))
			for k in 6:
				var b := k * TAU / 6.0
				_leaf(tool, tip + up * 0.006, tip + up * 0.003 + (side * cos(b) + across * sin(b)) * 0.009, 0.005, 0.6, 1.0, 1.0, dice.randf_range(0.8, 1.1))
	return tool.commit()


## 가운데가 접히고 끝이 휘는 잎 한 장. half는 가장 넓은 곳의 반폭
func _leaf(tool: SurfaceTool, from: Vector3, to: Vector3, half: float, kind: float, low: float, high: float, bright: float) -> void:
	var way := to - from
	var side := Vector3(-way.z, 0, way.x)
	side = side.normalized() if side.length() > way.length() * 0.02 else Vector3.RIGHT
	var up := side.cross(way).normalized()
	up = up if up.y > 0.0 else -up
	var spine: Array[Vector3] = []
	var wide := [0.35, 1.0, 0.72, 0.0]
	for k in 4:
		var t := k / 3.0
		spine.append(from.lerp(to, t) - up * way.length() * 0.16 * t * t)
	for k in 3:
		for hand: float in [-1.0, 1.0]:
			var edge := func(n: int) -> Vector3: return spine[n] + (side * hand + up * 0.45) * half * wide[n]
			var normal: Vector3 = (up - side * hand * 0.4).normalized()
			var quad := [[spine[k], 0.0, k], [edge.call(k), hand, k], [edge.call(k + 1), hand, k + 1], [spine[k], 0.0, k], [edge.call(k + 1), hand, k + 1], [spine[k + 1], 0.0, k + 1]]
			for corner: Array in quad:
				var t: float = corner[2] / 3.0
				tool.set_color(Color(kind, lerpf(low, high, t), bright))
				tool.set_uv(Vector2(corner[1], t))
				tool.set_normal(normal)
				tool.add_vertex(corner[0])
