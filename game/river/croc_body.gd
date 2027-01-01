class_name CrocBody
extends CrawlerBody
## 강악어의 몸짓. 등뼈를 셰이더로 휘어 꼬리를 젓고 고개를 돌린다. 네 발은 디딘 자리에 붙어 있다.

const COUNT := 12
const SEG := 0.45
const FRONT := 2.40              ## 첫 등뼈 점(주둥이 끝)의 z
const PIVOT := 4                 ## 어깨. 여기서 앞뒤로 휜다
const JAW := Vector3(0, 0.315, 1.20)
const LOW := 0.30                ## 몸통의 가운데가 모형의 바닥에서 이만큼 위

var swim := 0.0                  ## 물에 떠서 다리를 몸에 붙인 정도
var turn := 0.0                  ## 돌아서는 쪽으로 휜 정도
var gaze := 0.0                  ## 고개를 돌린 정도
var spin := 0.0                  ## 몸을 굴린 각도(라디안)
var whip := 0.0                  ## 꼬리를 휘두른 정도. +면 왼쪽
var hurt := 0.0
var high := 0.0                  ## 주둥이를 쳐든 정도

var _skin: ShaderMaterial
var _rigid: ShaderMaterial
var _jaw := Node3D.new()
var _mesh := Node3D.new()
var _p := PackedVector3Array()
var _r := PackedVector3Array()


static func make(size: float) -> CrocBody:
	var made := CrocBody.new()
	made.big = size
	return made


func _build() -> void:
	_bones = [0.34, 0.30, 0.20]
	_stand = 0.44
	_stride = 0.42
	_ankle = Vector2(0.42, 0.90)
	_quick = 4.2
	for s: float in [1.0, -1.0]:
		_hips.append(Vector3(0.33 * s, -0.02, 0.60))
		_rests.append(Vector3(0.72 * s, 0.035, 0.82))
	for s: float in [1.0, -1.0]:
		_hips.append(Vector3(0.33 * s, -0.02, -0.62))
		_rests.append(Vector3(0.76 * s, 0.035, -0.62))
	_skin = RiverLook.look(17.0, 0.9)
	_skin.set_shader_parameter("bent", 1.0)
	_skin.set_shader_parameter("count", COUNT)
	_skin.set_shader_parameter("seg", SEG)
	_skin.set_shader_parameter("front", FRONT)
	_rigid = RiverLook.look(17.0, 0.9)
	_trunk.add_child(_mesh)
	_mesh.position.y = -LOW
	for key: String in ["croc", "croc_teeth", "croc_eyes"]:
		var node := RiverLook.node("croc", key, _skin, 120.0 if key == "croc" else 26.0, key == "croc")
		node.custom_aabb = AABB(Vector3(-2.4, -0.6, -3.2), Vector3(4.8, 2.4, 6.2))
		_mesh.add_child(node)
	_mesh.add_child(_jaw)
	for key: String in ["croc_jaw", "croc_teeth_low"]:
		_jaw.add_child(RiverLook.node("croc", key, _rigid, 120.0 if key == "croc_jaw" else 26.0, false))
	for key: String in ["femur", "tibia", "foot"]:
		_pack(key, RiverLook.part("croc", "croc_" + key), _rigid, key != "foot")
	_p.resize(40)
	_r.resize(40)


func _team(i: int) -> int:
	return int(i == 0 or i == 3)


func _place_trunk(speed: float) -> void:
	super(speed)
	var t := smoothstep(0.0, 1.0, limp)
	_trunk.position.y = lerpf(_trunk.position.y, 0.30 * big, maxf(swim * 0.6, t * 0.35))
	_trunk.basis = _trunk.basis * Basis(Vector3.BACK, spin + 2.7 * t)
	_bow(speed)


## 등뼈의 점을 놓는다. 어깨에서 꼬리로, 어깨에서 주둥이로 차례로 휜다
func _bow(speed: float) -> void:
	var beat := _time * lerpf(3.0, 7.0, clampf(speed / 4.0, 0.0, 1.0))
	var wide := (0.05 + 0.05 * clampf(speed, 0.0, 2.0)) * (1.0 - limp) + 0.10 * swim * clampf(speed, 0.0, 1.0)
	var at := Vector3(0, 0, FRONT - SEG * PIVOT)
	var turned := 0.0
	_p[PIVOT] = at
	_r[PIVOT] = Vector3.RIGHT
	for i in range(PIVOT + 1, COUNT):
		var far := float(i - PIVOT) / (COUNT - 1 - PIVOT)
		turned += (turn * 0.16 + wide * 1.6 * sin(beat - far * 4.2)) * smoothstep(0.1, 0.9, far) + whip * 0.34 * smoothstep(0.2, 0.7, far)
		at -= Vector3(sin(turned), 0.02 * far * (1.0 - swim), cos(turned)) * SEG
		_p[i] = at
		_r[i] = Vector3(cos(turned), 0, -sin(turned))
	at = _p[PIVOT]
	turned = 0.0
	var up := 0.0
	for i in range(PIVOT - 1, -1, -1):
		if i >= 2:
			turned += gaze * 0.5 - wide * 0.35 * sin(beat)
			up += high * 0.34 + gape * 0.17 - 0.02
		at += Vector3(sin(turned) * cos(up), sin(up), cos(turned) * cos(up)) * SEG
		_p[i] = at
		_r[i] = Vector3(cos(turned), 0, -sin(turned))
	_skin.set_shader_parameter("spine", _p)
	_skin.set_shader_parameter("flank", _r)
	for one: ShaderMaterial in [_skin, _rigid]:
		one.set_shader_parameter("hurt", hurt)
	_jaw.transform = frame(JAW.z) * Transform3D(Basis(Vector3.RIGHT, 0.86 * gape + 0.02 * sin(_time * 1.3)), Vector3(0, JAW.y, 0))


## 몸의 z에서 등뼈가 놓인 자리와 방향
func frame(z: float) -> Transform3D:
	var t := clampf((FRONT - z) / SEG, 0.0, COUNT - 1.001)
	var i := int(t)
	var run := (_p[i] - _p[i + 1]).normalized()
	var x := _r[i].lerp(_r[i + 1], t - i)
	x = (x - run * x.dot(run)).normalized()
	return Transform3D(Basis(x, run.cross(x), run), _p[i].lerp(_p[i + 1], t - i))


## 주둥이 끝(세상)
func snout() -> Vector3:
	return _mesh.global_transform * (frame(2.0) * Vector3(0, 0.33, 0))


func _reach(i: int, foot: Vector3) -> Vector3:
	var s := 1.0 if i % 2 == 0 else -1.0
	var tuck := maxf(swim, smoothstep(0.0, 0.7, limp))
	if tuck > 0.0 or absf(spin) > 0.05:
		var side: Vector3 = _hips[i] + Vector3(s * 0.34, -0.16 + 0.05 * sin(_time * 3.0 + i), -0.34)
		foot = foot.lerp(_trunk.transform * side, maxf(tuck, minf(absf(spin) * 2.0, 1.0)))
	return foot


func study(kind: String) -> void:
	gape = float(kind in ["gape", "bite"]) * (1.0 if kind == "gape" else 0.6)
	high = float(kind == "gape") * 0.4
	swim = float(kind == "swim")
	gaze = 0.5 if kind == "gape" else 0.0
	turn = 1.0 if kind in ["gape", "stand"] else 0.0
	whip = 1.0 if kind == "whip" else 0.0
	limp = float(kind == "dead")
	_time = 0.7
	settle()
