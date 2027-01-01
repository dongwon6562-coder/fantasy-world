class_name WarLand
extends Node3D
## 옛 전쟁의 들에 흩어진 것: 땅에 꽂힌 수백 자루의 창과 버려진 칼, 방패, 투구, 까마귀 나무의 까마귀. 밤의 싸움은 old_war.gd.

const CENTRE := Vector2(560, 3420)       ## 맹세의 돌. 황제가 멈춰 선 자리
const TREE := Vector2(985, 3212)
const TURN := 0.5                        ## 까마귀 나무가 돌아선 각도(war_town.py)
const CELL := 64.0
const SPIKES := ["spike_a", "spike_a", "spike_a", "spike_b", "spike_d", "spike_c", "spike_c"]
const LITTER := ["helm", "targe", "targe_b", "targe_k", "blade_a", "blade_a", "helm"]
## 가지에 앉는 자리(war_places.py의 crowtree가 셈한 것)
const PERCH := [Vector3(-0.86, 11.37, -3.30), Vector3(-2.00, 9.91, 0.56), Vector3(6.71, 8.59, 0.50), Vector3(0.47, 9.90, 0.00), Vector3(4.98, 6.21, 7.33), Vector3(1.97, 11.57, 0.96), Vector3(1.38, 9.84, -2.52), Vector3(-0.15, 9.63, -0.42), Vector3(6.14, 12.42, 0.26), Vector3(5.06, 6.58, 0.82), Vector3(5.32, 10.84, 3.78), Vector3(1.61, 13.95, -0.07), Vector3(5.41, 5.82, 2.46), Vector3(1.62, 10.01, -1.12), Vector3(1.94, 12.29, 2.57), Vector3(-1.56, 7.77, 1.13)]

static var here: WarLand

var _crows: Array[Node3D] = []
var _poppies: MultiMeshInstance3D


func _ready() -> void:
	here = self
	name = "WarLand"
	WildPlaces.gather()
	_plant()
	_perch()
	_bloom()


## 창은 두 줄로 마주 선 자리에 빽빽하고 바깥으로 갈수록 드물다. 늘 같은 자리에 선다
func _plant() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1065
	var beds := {}
	var some := []
	while some.size() < 1250:
		var side := -1.0 if dice.randf() < 0.5 else 1.0
		var at := CENTRE + Vector2(side * absf(dice.randfn(26.0, 17.0)), dice.randfn(0.0, 40.0)) if some.size() < 860 else Vector2(dice.randf_range(400, 830), dice.randf_range(3230, 3640))
		if at.distance_to(CENTRE) < 6.0 or _near_way(at) or Wilds.water_at(Wilds.on(at.x, at.y)) > -INF:
			continue
		some.append(at)
		_drop(beds, SPIKES[dice.randi() % SPIKES.size()], at, Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, dice.randfn(0.0, 0.13)), 0.0)
	for i in 700:
		var from: Vector2 = some[dice.randi() % some.size()]
		var at := from + Vector2(dice.randfn(0, 3.0), dice.randfn(0, 3.0))
		if _near_way(at) or at.distance_to(CENTRE) < 4.0:
			continue
		_drop(beds, LITTER[dice.randi() % LITTER.size()], at, Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, dice.randfn(0.0, 0.25)), -0.02)
	for key: Array in beds:
		var piece: String = key[0]
		var tall := piece.begins_with("spike")
		for stuff: String in WildPlaces.pieces[piece]:
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = WildPlaces.pieces[piece][stuff]
			many.instance_count = beds[key].size()
			var middle := Vector3(key[1].x + CELL * 0.5, 0, key[1].y + CELL * 0.5)
			middle.y = Wilds.height(middle.x, middle.z)
			for i in beds[key].size():
				var way: Transform3D = beds[key][i]
				way.origin -= middle
				many.set_instance_transform(i, way)
			var node := MultiMeshInstance3D.new()
			node.multimesh = many
			node.position = middle
			node.material_override = WildPlaces.look(stuff)
			node.visibility_range_end = 210.0 if tall else 90.0
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tall and stuff != "rust" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)


func _drop(beds: Dictionary, piece: String, at: Vector2, way: Basis, up: float) -> void:
	var cell := (at / CELL).floor() * CELL
	var key := [piece, cell]
	if not beds.has(key):
		beds[key] = []
	beds[key].append(Transform3D(way, Wilds.on(at.x, at.y, up)))


static func _near_way(at: Vector2) -> bool:
	for name_: String in ["warroad", "spears", "bluecamp"]:
		var line: Array = Wilds.here.plan.ways[name_]
		for i in range(0, line.size(), 3):
			if Vector2(line[i] - at.x, line[i + 2] - at.y).length_squared() < 7.0:
				return true
	return false


## 카메라를 따라다니는 양귀비 꽃밭. 붉은 데에서만 핀다(poppy.gdshader)
func _bloom() -> void:
	_poppies = MultiMeshInstance3D.new()
	_poppies.multimesh = flowers()
	var look := ShaderMaterial.new()
	look.shader = load("res://wilds/shaders/poppy.gdshader")
	Wilds.here.dress(look)
	_poppies.material_override = look
	_poppies.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(9000, 1200, 10000))
	_poppies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_poppies)


## 꽃 한 송이를 네모나게 늘어놓은 것. 노란 꽃밭(river_land.gd)도 쓴다
static func flowers(heads := 1) -> MultiMesh:
	const SIDE := 56
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4 * heads:          # 꽃잎 넷: 오목한 잔. 송이가 여럿이면 둘레로 흩어 놓는다
		var head := k / 4
		var off := Vector3(cos(head * 2.4), 0, sin(head * 2.4)) * 0.085 * sqrt(head)
		var a := k * TAU / 4.0
		var rows := []
		for i in 3:
			var r: float = [0.0, 0.036, 0.062][i]
			var y: float = [0.0, 0.018, 0.052][i]
			var half: float = [0.05, 0.85, 0.80][i]
			rows.append([Vector3(cos(a - half) * r, y - 0.004 * (k % 2), sin(a - half) * r), Vector3(cos(a) * r * 1.12, y * 1.05, sin(a) * r * 1.12), Vector3(cos(a + half) * r, y - 0.004 * (k % 2), sin(a + half) * r), i / 2.0])
		for i in 2:
			for j in 2:
				for corner: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
					tool.set_color(Color(1, rows[corner[0]][3], head / 8.0))
					tool.set_normal(Vector3(cos(a) * 0.4, 1, sin(a) * 0.4).normalized())
					tool.add_vertex(rows[corner[0]][corner[1]] + off)
	for v: Vector3 in [Vector3(-0.0055, 0, 0), Vector3(0.0055, 0, 0), Vector3(0.0035, 1, 0), Vector3(-0.0055, 0, 0), Vector3(0.0035, 1, 0), Vector3(-0.0035, 1, 0)]:          # 줄기. 셰이더가 늘 보는 쪽으로 돌린다
		tool.set_color(Color(0, 0, 0))
		tool.set_normal(Vector3.UP)
		tool.add_vertex(v)
	tool.index()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = tool.commit()
	many.instance_count = SIDE * SIDE
	for i in SIDE * SIDE:
		many.set_instance_transform(i, Transform3D(Basis(), Vector3(i % SIDE, 0, i / SIDE)))
	return many


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	_poppies.visible = camera != null and camera.global_position.z > 2900.0 and camera.global_position.x < 1100.0


static func sound(what: String, at: Vector3, volume := 0.0, size := 9.0) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = load("res://wilds/sounds/%s.ogg" % what)
	player.volume_db = volume
	player.unit_size = size
	player.max_distance = size * 40.0
	player.pitch_scale = randf_range(0.95, 1.05)
	player.finished.connect(player.queue_free)
	here.add_child(player)
	player.global_position = at
	player.play()


func _perch() -> void:
	var foot := Wilds.on(TREE.x, TREE.y)
	for i in PERCH.size():
		var crow := Crow.new(foot + PERCH[i].rotated(Vector3.UP, TURN), i)
		add_child(crow)
		_crows.append(crow)


## 까마귀 한 마리. 다가가면 날아올라 나무 위를 돌다가, 조용해지면 도로 앉는다
class Crow extends Node3D:
	var _seat: Vector3
	var _turn: float
	var _body: MeshInstance3D
	var _wings: Array[MeshInstance3D] = []
	var _air := 0.0          # 떠 있는 정도
	var _up := false
	var _calm := 0.0
	var _t: float

	func _init(seat: Vector3, i: int) -> void:
		_seat = seat
		_turn = i * 2.4
		_t = i * 1.7
		position = seat

	func _ready() -> void:
		_body = _part("crow")
		add_child(_body)
		rotation.y = _turn
		for e in [1.0, -1.0]:
			var wing := _part("crowwing")
			wing.scale.x = e
			wing.position = Vector3(0.05 * e, 0.18, 0.02)
			wing.visible = false
			add_child(wing)
			_wings.append(wing)

	func _part(piece: String) -> MeshInstance3D:
		var node := MeshInstance3D.new()
		node.mesh = WildPlaces.pieces[piece]["feather"]
		node.material_override = WildPlaces.look("feather")
		node.visibility_range_end = 170.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return node

	func _process(delta: float) -> void:
		var camera := get_viewport().get_camera_3d()
		if camera == null or camera.global_position.distance_squared_to(_seat) > 32000.0:
			return
		_t += delta
		var near := camera.global_position.distance_to(_seat) < 15.0 + fmod(_turn, 3.0)
		_calm = 0.0 if near else _calm + delta
		if near and not _up:
			_up = true
			if randf() < 0.5:
				WarLand.sound("caw_%d" % (1 + randi() % 3), _seat, -2.0)
		elif _up and _calm > 9.0 + fmod(_turn, 5.0):
			_up = false
		_air = move_toward(_air, 1.0 if _up else 0.0, delta * 0.32)
		if _air <= 0.0:
			for wing in _wings:
				wing.visible = false
			position = _seat
			rotation = Vector3(0.05 * sin(_t * 0.7), _turn + 0.4 * sin(floorf(_t * 0.5) * 2.1), 0)
			return
		var a := _t * 0.55 + _turn
		var ring := Vector3(cos(a) * (9.0 + fmod(_turn, 6.0)), 9.0 + sin(_t * 0.3 + _turn) * 2.5, sin(a) * (9.0 + fmod(_turn, 6.0)))
		var foot := Wilds.on(TREE.x, TREE.y)
		var to := _seat.lerp(foot + ring + Vector3(0, 6, 0), smoothstep(0.0, 1.0, _air))
		var move := to - position
		position = to
		if Vector2(move.x, move.z).length() > 0.002:
			rotation = Vector3(-0.25 * clampf(move.y / maxf(delta, 0.001) * 0.2, -1, 1), atan2(move.x, move.z), 0.25)
		for i in 2:
			_wings[i].visible = true
			_wings[i].rotation.z = (0.15 + 0.75 * sin(_t * 15.0 + _turn)) * (1.0 if i == 0 else -1.0)
