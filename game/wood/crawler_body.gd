class_name CrawlerBody
extends Node3D
## 다리 여럿으로 기는 몸. 디딘 발은 세상에 그대로 붙어 있고, 몸이 멀어지면 이웃한 발이 서 있을 때만 들어 옮긴다.
## 숲거미와 거미 어미, 걷는 그루터기가 함께 쓴다. 조각은 art/beasts/spider_parts.py와 stump_parts.py가 만든다.

var big := 1.0                   ## 크기
var crouch := 0.0                ## 몸을 낮춘 정도
var rear := 0.0                  ## 앞몸과 앞다리를 치켜든 정도
var lunge := 0.0                 ## 앞으로 내찌른 정도
var gape := 0.0                  ## 입을 벌린 정도
var limp := 0.0                  ## 죽어 뒤집히거나 허물어진 정도
var shake := 0.0                 ## 맞아서 휘청이는 정도
var hang := 0.0                  ## 줄에 매달려 다리를 오므린 정도
var ground := Callable()         ## (세상의 자리) -> 땅의 높이. 없으면 몸이 놓인 높이
var tilt := Basis()              ## 비탈에 맞춘 기울기

var _hips: Array[Vector3] = []
var _rests: Array[Vector3] = []  # 쉴 때 발이 놓이는 자리(몸 좌표)
var _feet: Array[Vector3] = []   # 세상 좌표
var _from: Array[Vector3] = []
var _step: PackedFloat32Array    # 들려 있으면 0~1, 디뎠으면 -1
var _bones: Array[float] = [0.46, 0.50, 0.56] # 다리 마디의 길이
var _stand := 0.36               # 몸 가운데의 높이
var _stride := 0.34              # 이만큼 멀어지면 발을 옮긴다
var _ankle := Vector2(0.84, 0.50)        # 발목이 발 위로, 안쪽으로 오는 몫
var _quick := 7.5                # 1초에 옮기는 걸음
var _pairs := 2                  # 번갈아 드는 무리의 수
var _time := 0.0
var _was := Vector3.INF
var _pace := Vector3.ZERO        # 몸이 가는 빠르기(세상)
var _packs := {}
var _trunk := Node3D.new()       # 몸통. 다리는 여기에 붙지 않는다
signal stepped(at: Vector3)


func _ready() -> void:
	add_child(_trunk)
	_build()
	for i in _hips.size():
		_feet.append(Vector3.ZERO)
		_from.append(Vector3.ZERO)
	_step.resize(_hips.size())
	settle()


## 몸통의 조각과 다리의 묶음을 만든다
func _build() -> void:
	pass


## 지금 자리에 발을 모두 내려놓는다
func settle() -> void:
	for i in _hips.size():
		_feet[i] = _landing(i, Vector3.ZERO)
		_step[i] = -1.0
	_was = global_position
	pose(0.0)


func _pack(key: String, mesh: Mesh, material: Material, shadow := true) -> void:
	var pack := MultiMesh.new()
	pack.transform_format = MultiMesh.TRANSFORM_3D
	pack.mesh = mesh
	pack.instance_count = _hips.size()
	var node := MultiMeshInstance3D.new()
	node.multimesh = pack
	node.material_override = material
	node.layers |= 2
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-2, -1, -2) * big, Vector3(4, 4, 4) * big)
	add_child(node)
	_packs[key] = node


func _landing(i: int, ahead: Vector3) -> Vector3:
	var at := global_transform * (_rests[i] * big) + ahead
	at.y = ground.call(at) if ground.is_valid() else global_position.y
	return at


func pose(delta: float) -> void:
	_time += delta
	if _was == Vector3.INF or _was.distance_to(global_position) > 3.0 * big:
		_was = global_position
		for i in _hips.size():
			_feet[i] = _landing(i, Vector3.ZERO)
			_step[i] = -1.0
	if delta > 0.0:
		_pace = _pace.lerp((global_position - _was) / delta, 1.0 - exp(-12.0 * delta))
	_was = global_position
	var speed := _pace.length()
	var quick := _quick / sqrt(big) * (1.0 + speed / big * 0.45)
	var lead := _pace * (0.5 / quick + 0.05)
	for i in _hips.size():
		if _step[i] >= 0.0:
			_step[i] += delta * quick
			if _step[i] >= 1.0:
				_step[i] = -1.0
				_feet[i] = _landing(i, lead * 0.6)
				stepped.emit(_feet[i])
			continue
		var goal := _landing(i, lead)
		var off := (goal - _feet[i]).length() / big
		if off > _stride * (1.0 if speed > 0.1 else 0.55) and (_others_down(i) or off > _stride * 2.6):
			_from[i] = _feet[i]
			_step[i] = 0.0
	_place_trunk(speed)
	for i in _hips.size():
		_leg(i, lead)


## 같은 때에 드는 무리가 아닌 발이 들려 있으면 기다린다
func _others_down(i: int) -> bool:
	var mine := _team(i)
	for k in _hips.size():
		if _step[k] >= 0.0 and _team(k) != mine:
			return false
	return true


func _team(i: int) -> int:
	return (i / 2 + i % 2) % _pairs


func _place_trunk(speed: float) -> void:
	var breath := sin(_time * 1.9) * 0.008
	var bob := sin(_time * 11.0) * 0.010 * clampf(speed, 0.0, 1.0)
	var high := _stand * (1.0 - 0.38 * crouch) + breath + bob + rear * 0.10
	var lean := Basis(Vector3.RIGHT, -0.62 * rear + 0.10 * crouch + 0.16 * lunge) * Basis(Vector3.BACK, 0.16 * shake * sin(_time * 24.0))
	_trunk.transform = Transform3D((tilt * lean).scaled(Vector3.ONE * big), Vector3(0, high, 0.26 * lunge) * big)


func _leg(i: int, lead: Vector3) -> void:
	var into := global_transform.affine_inverse()
	var foot: Vector3
	if _step[i] >= 0.0:
		var t: float = _step[i]
		var to := _landing(i, lead)
		foot = _from[i].lerp(to, t * t * (3.0 - 2.0 * t))
		foot.y += sin(PI * t) * 0.20 * big
	else:
		foot = _feet[i]
	_bend(i, (_trunk.transform * _hips[i]), _reach(i, into * foot))


## 발이 가야 할 데. 몸짓에 따라 바꾼다(몸 좌표)
func _reach(_i: int, foot: Vector3) -> Vector3:
	return foot


func _bend(i: int, hip: Vector3, foot: Vector3) -> void:
	var out := foot - hip
	out.y = 0.0
	out = out.normalized() if out.length() > 0.01 else Vector3.BACK
	var up := Vector3.UP if limp < 0.5 else Vector3.DOWN
	var ankle := foot + (up * _ankle.x - out * _ankle.y).normalized() * _bones[2] * big
	var a: float = _bones[0] * big
	var b: float = _bones[1] * big
	var line := ankle - hip
	var far := clampf(line.length(), absf(a - b) + 0.01, (a + b) * 0.998)
	var along := line.normalized()
	var lift := (up - along * along.dot(up)).normalized()
	var c := (a * a + far * far - b * b) / (2.0 * far)
	var knee := hip + along * c + lift * sqrt(maxf(a * a - c * c, 0.0))
	ankle = hip + along * far
	_limb(i, hip, knee, ankle, foot)


func _limb(i: int, hip: Vector3, knee: Vector3, ankle: Vector3, foot: Vector3) -> void:
	for key: String in _packs:
		var part := key.get_slice("_", 0)
		_packs[key].multimesh.set_instance_transform(i, rod(hip, knee, big) if part == "femur" else rod(knee, ankle, big) if part == "tibia" else rod(ankle, foot, big))


## +x가 그쪽을 보게 한 조각의 자리
static func rod(from: Vector3, to: Vector3, s: float) -> Transform3D:
	var x := (to - from).normalized()
	var z := x.cross(Vector3.UP)
	z = z.normalized() if z.length() > 0.02 else Vector3.BACK
	return Transform3D(Basis(x, z.cross(x), z).scaled_local(Vector3.ONE * s), from)


func trunk() -> Node3D:
	return _trunk
