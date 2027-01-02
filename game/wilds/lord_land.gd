class_name LordLand
extends Node3D
## 서쪽 영주의 땅에서 살아 움직이는 것들: 연못의 백조, 옛 성의 불, 까마귀 탑의 까마귀, 별똥별의 빛.

const HALL := Vector3(-3835, 88, 1420)           ## 옛 성의 큰 방. 바닥의 높이(lord_old.py)
const YARD := Vector3(-3835, 98, 1420)
const POND := Vector2(-3085, 1385)
const LEVEL := -4.1                              ## 연못의 물 높이(lord.py)
const STAR := Vector2(-4035, 250)
const CROWS := Vector2(-3820, -321)              ## 까마귀 탑 옆의 마른 나무
const BOWLS := [[20, 1.52, -3.1, 0.55], [20, 1.52, 3.1, 0.55], [32, 1.52, -3.1, 0.55], [32, 1.52, 3.1, 0.55], [44, 1.52, -3.1, 0.55], [44, 1.52, 3.1, 0.55], [60, 1.9, -3.0, 0.4], [54, 1.9, 3.0, 0.4]]
## 백조가 도는 길: [가운데에서, 가로 반지름, 세로 반지름, 처음 자리, 빠르기(m/s)]
const SWIMS := [[Vector2(-22, 8), 15.0, 9.0, 0.0, 0.34], [Vector2(-20, 9), 15.0, 9.0, 0.5, 0.34], [Vector2(20, -2), 13.0, 11.0, 2.4, -0.28], [Vector2(6, 14), 22.0, 6.0, 4.0, 0.24], [Vector2(-4, -8), 18.0, 7.0, 1.2, -0.3]]

static var here: LordLand

var _swans: Array[Node3D] = []
var _turned: PackedFloat32Array = []
var _fires: Array[Node3D] = []
var _crows: Array[Node3D] = []
var _star: OmniLight3D
var _look := 0.0
var _raised := false


func _ready() -> void:
	here = self
	name = "LordLand"


## 가까이 왔을 때 한 번 만든다
func _raise() -> void:
	_raised = true
	WildPlaces.gather()
	for one: Array in SWIMS:
		_swans.append(_model("swan"))
		_turned.append(one[3])
	for one: Array in BOWLS:
		var fire := WarFire.new(false, 0.0)
		fire.scale = Vector3.ONE * one[3]
		fire.position = HALL + Vector3(one[0], one[1], one[2])
		fire.glow = 0.5
		add_child(fire)
		fire._light.light_color = Color(1.0, 0.66, 0.36)
		_fires.append(fire)
	_star = OmniLight3D.new()
	_star.light_color = Color(0.42, 0.66, 1.0)
	_star.omni_range = 24.0
	_star.position = Wilds.on(STAR.x, STAR.y, 4.2)
	add_child(_star)
	for i in WarLand.PERCH.size():
		var crow := WarLand.Crow.new(Wilds.on(CROWS.x, CROWS.y) + WarLand.PERCH[i].rotated(Vector3.UP, 1.0), i)
		add_child(crow)
		_crows.append(crow)


func _model(piece: String) -> Node3D:
	var root := Node3D.new()
	for far: bool in ([false, true] if WildPlaces.pieces.has(piece + "~far") else [false]):
		var parts: Dictionary = WildPlaces.pieces[piece + "~far"] if far else WildPlaces.pieces[piece]
		for stuff: String in parts:
			var node := MeshInstance3D.new()
			node.mesh = parts[stuff]
			node.material_override = WildPlaces.look(stuff.get_slice("~", 0))
			node.visibility_range_end = WildPlaces.FAR.get(piece, 200.0)
			if far:
				node.visibility_range_begin = 45.0
			elif WildPlaces.pieces.has(piece + "~far"):
				node.visibility_range_end = 45.0
			root.add_child(node)
	add_child(root)
	return root


func _process(delta: float) -> void:
	_look -= delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if _look <= 0.0:
		_look = 0.5
		_watch(camera.global_position)
	if not _raised or not _swans[0].visible:
		return
	var now := Time.get_ticks_msec() * 0.001
	for i in _swans.size():
		var swim: Array = SWIMS[i]
		var push: float = swim[4] * (1.0 + 0.5 * sin(now * 0.9 + i * 2.0))          # 물갈퀴로 밀 때마다 조금씩 나아간다
		var a := _turned[i]
		var way := Vector2(-swim[1] * sin(a), swim[2] * cos(a))
		_turned[i] = fposmod(a + push * delta / way.length(), TAU)
		way *= signf(swim[4])
		var at: Vector2 = POND + swim[0] + Vector2(swim[1] * cos(a), swim[2] * sin(a))
		_swans[i].transform = Transform3D(Basis.from_euler(Vector3(0.02 * sin(now * 1.1 + i), atan2(way.x, way.y), 0.025 * sin(now * 0.8 + i * 1.3))), Vector3(at.x, LEVEL + 0.01 * sin(now * 1.3 + i * 2.1), at.y))


func _watch(eye: Vector3) -> void:
	var flat := Vector2(eye.x, eye.z)
	if not _raised:
		if flat.distance_to(Vector2(-3400, 650)) < 1500.0:
			_raise()
		return
	var near := flat.distance_to(POND) < 320.0
	for swan in _swans:
		swan.visible = near
	near = flat.distance_to(Vector2(HALL.x + 30, HALL.z)) < 75.0
	for fire in _fires:
		fire.visible = near
		fire.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
	near = flat.distance_to(CROWS) < 260.0
	for crow in _crows:
		crow.visible = near
		crow.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
	_star.visible = flat.distance_to(STAR) < 120.0
	_star.light_energy = lerpf(0.25, 2.4, Day.night)


## 지금 선 곳의 이름
static func name_at(at: Vector3) -> String:
	if at.x < -4220.0 or at.x > -2540.0 or at.z < -480.0 or at.z > 1780.0:
		return ""
	for one: Array in WildPlaces.SPOTS:
		if Vector2(at.x, at.z).distance_to(one[1]) < one[2]:
			return one[0]
	return "서쪽 영주의 땅"
