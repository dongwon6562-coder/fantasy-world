class_name ToadBody
extends WolfBody
## 갈대등의 몸짓. 앉은 채로 돌고, 웅크렸다 뛰고, 입을 벌려 혀를 쏜다. 발은 땅에 있을 때는 땅에, 뜬 동안에는 몸에 붙어 움직인다.
## 좌표는 늑대와 같다(x 왼쪽, y 위, z 머리 쪽). 원점은 앉은 자리의 땅이다.

const BIG := 2.5                 ## 앉은 높이 약 2.1m
const MOUTH := Vector3(0, 0.475, 0.62)       ## 혀가 나오는 자리(빚은 좌표)
const LOOKS := {"skin": "toad", "weed": "toad", "tongue": "toad", "fang": "toad", "iron": "toad", "drool": "toad", "reed": "toad_reed", "eye": "beast_eye"}
const EYE := {"inner": Vector3(0.70, 0.12, 0.01), "outer": Vector3(0.62, 0.30, 0.03), "pupil": Vector2(2.6, 0.55), "pupil_size": 0.42, "iris_size": 1.08}

var crouch := 0.0                ## 뛰기 전에 웅크린 정도
var fly := 0.0                   ## 발이 땅에서 떨어진 정도
var soar := 0.0                  ## 뒷다리를 뻗은 정도
var land := 0.0                  ## 앞다리를 내민 정도
var squash := 0.0                ## 내려앉아 눌린 정도
var tilt := 0.0                  ## 몸을 숙인 각도(+가 머리 아래)
var gape := 0.0                  ## 입을 벌린 정도
var puff := 0.0                  ## 목주머니가 부푼 정도
var shuffle := 0.0               ## 제자리에서 도느라 발을 옮기는 정도
var daze := 0.0                  ## 머리를 못 가누는 정도
var limp := 0.0                  ## 죽어 늘어진 정도
var scorch := 0.0
var line := -1.0                 ## 물이 닿는 높이(빚은 좌표)
var drift := Vector3.ZERO        ## 나아가는 빠르기(세계 좌표). 등의 갈대가 뒤로 쏠린다
var reach := 0.0                 ## 혀가 뻗은 정도 0~1
var prey := Vector3.ZERO         ## 혀끝이 닿을 자리(세계 좌표)

var _model_: Node3D
var _tongue: MeshInstance3D
var _meshes: Array[MeshInstance3D] = []
var _whip := Vector3.ZERO
static var _looks := {}


func _init() -> void:
	size = BIG


func _model() -> Node3D:
	_model_ = load("res://beasts/models/toad.glb").instantiate()
	for node: MeshInstance3D in _model_.find_children("*", "MeshInstance3D", true, false):
		var key := String(node.name)
		node.material_override = _look(key)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if key in ["skin", "reed", "tongue"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key in ["drool", "fang"]:
			node.visibility_range_end = 45.0
		_meshes.append(node)
		if key == "tongue":
			_tongue = node
	return _model_


static func _look(key: String) -> ShaderMaterial:
	if _looks.has(key):
		return _looks[key]
	var made := ShaderMaterial.new()
	_looks[key] = made
	made.shader = load("res://beasts/shaders/%s.gdshader" % LOOKS[key])
	if LOOKS[key] == "toad":
		made.set_shader_parameter("detail_tex", load("res://ruin/textures/stone_n.webp"))
		made.set_shader_parameter("pinned", key == "skin")
	elif key == "eye":
		for value: String in EYE:
			made.set_shader_parameter(value, EYE[value])
	return made


## 혀는 뼈를 따라 휘지 않고 입에서 곧게 뻗는다
func _finish_model(model: Node3D) -> void:
	_tongue.skin = null
	_tongue.skeleton = NodePath("")
	_tongue.reparent(model, false)
	_tongue.transform = Transform3D.IDENTITY
	_tongue.visible = false


func move(delta: float) -> void:
	_time += delta
	_whip = _whip.lerp((_model_.global_basis.inverse() * drift).limit_length(4.0) * -0.022, 1.0 - exp(-7.0 * delta))
	_pose({})


func _pose(_gait_: Dictionary) -> void:
	_at.clear()
	_spin.clear()
	var breath := sin(_time * 1.9) * (1.0 - limp)
	var ground := 1.0 - fly
	var root_at: Vector3 = _rest.root + Vector3(0, (-0.13 * crouch - 0.10 * squash) * ground - 0.15 * limp + 0.005 * breath, -0.06 * crouch * ground)
	var sway := sin(_time * 3.1) * daze
	_place("root", root_at, _turned(tilt - 0.12 * crouch * ground + 0.06 * squash, 0.0, 0.05 * sway + 0.13 * limp))
	_bend("spine_1", -0.06 * crouch + 0.05 * squash, 0.0, 0.0)
	_bend("spine_2", 0.008 * breath, 0.0, 0.0)
	_bend("chest", 0.06 * crouch * ground - 0.10 * gape + 0.07 * daze, gaze.x * 0.10, 0.03 * sway)
	_bend("neck_1", -gaze.y * 0.25 + 0.05 * limp, gaze.x * 0.16, 0.0)
	_bend("neck_2", -gaze.y * 0.20, gaze.x * 0.18 + 0.10 * sway, 0.0)
	_bend("head", -0.22 * gape - gaze.y * 0.35 + 0.10 * daze, gaze.x * 0.20, 0.10 * sway)
	_bend("jaw", 0.62 * gape + 0.05 * puff + 0.012 * breath, 0.0, 0.0)
	for side: String in ["l", "r"]:
		_leg_behind(side)
		_leg_before(side)
	for bone: String in _bones:
		if not _spin.has(bone):
			_bend(bone, 0.0, 0.0, 0.0)
	_apply()
	_stretch()
	_glow()


## 몸에 붙은 점이 지금 있는 자리(모형 좌표)
func _with_body(at: Vector3) -> Vector3:
	return _at.root + _spin.root * (at - _rest.root)


func _leg_behind(side: String) -> void:
	var s := 1.0 if side == "l" else -1.0
	var hock: Vector3 = _rest["hock_" + side]
	var planted := hock + Vector3(0.0, 0.055 * maxf(0.0, sin(_time * 13.0 + s * PI / 2)) * shuffle, 0.0)
	var free := _with_body(hock + Vector3(0, 0.07, 0.02)).lerp(_with_body(Vector3(s * 0.34, 0.12, -1.34)), soar)
	var goal := planted.lerp(free, fly).lerp(Vector3(s * 0.80, 0.09, -0.74), limp)
	_two("thigh_" + side, "shin_" + side, "hock_" + side, goal)
	var paw: Vector3 = _rest["foot_" + side] - hock
	paw = paw.lerp(_spin.root * Vector3(0.02 * s, -0.06, -0.20), soar * fly)
	_aim("hock_" + side, "foot_" + side, goal + paw)
	var turn_ := (_spin.root as Basis).slerp(_spin.root * Basis(Vector3.RIGHT, 2.4), soar) if fly > 0.0 else Basis()
	_place("foot_" + side, _joint("foot_" + side), Basis().slerp(turn_, fly))


func _leg_before(side: String) -> void:
	var s := 1.0 if side == "l" else -1.0
	var wrist: Vector3 = _rest["wrist_" + side]
	_bend("scapula_" + side, 0.0, 0.0, 0.0)
	var planted := wrist + Vector3(0.0, 0.05 * maxf(0.0, sin(_time * 13.0 - s * PI / 2)) * shuffle, 0.05 * squash)
	var free := _with_body(Vector3(s * 0.50, 0.17, 0.06)).lerp(_with_body(Vector3(s * 0.48, 0.12, 0.72)), land)
	var goal := planted.lerp(free, fly).lerp(Vector3(s * 0.86, 0.09, 0.50), limp)
	_two("arm_" + side, "forearm_" + side, "wrist_" + side, goal)
	var paw: Vector3 = _rest["paw_" + side] - wrist
	_aim("wrist_" + side, "paw_" + side, goal + paw.lerp(_spin.root * Vector3(0, -0.03, lerpf(-0.06, 0.06, land)), fly))
	_place("paw_" + side, _joint("paw_" + side), Basis().slerp(_spin.root * Basis(Vector3.RIGHT, lerpf(1.3, -0.35, land)), fly))


## 두 마디를 접어 끝을 그 자리에 둔다. 무릎은 앉아 있을 때와 같은 쪽으로 굽는다
func _two(top: String, middle: String, last: String, goal: Vector3) -> void:
	var from := _joint(top)
	var a: float = _rest[top].distance_to(_rest[middle])
	var b: float = _rest[middle].distance_to(_rest[last])
	var gap := goal - from
	var far := clampf(gap.length(), absf(a - b) + 0.02, (a + b) * 0.995)
	var along := gap.normalized()
	var out: Vector3 = _spin.root * (_rest[middle] - _rest[top])
	out = (out - along * out.dot(along)).normalized()
	var c := (a * a + far * far - b * b) / (2.0 * far)
	_at[top] = from
	_aim(top, middle, from + along * c + out * sqrt(maxf(a * a - c * c, 0.0)))
	_at[middle] = _joint(middle)
	_aim(middle, last, from + along * far)


func _stretch() -> void:
	_tongue.visible = reach > 0.02
	if not _tongue.visible:
		return
	var from: Vector3 = _at.head + _spin.head * (MOUTH - _rest.head)
	var gap := (_model_.global_transform.affine_inverse() * prey - from) * reach
	if gap.length() < 0.05:
		_tongue.visible = false
		return
	var along := gap.normalized()
	var side := Vector3.UP.cross(along).normalized()
	_tongue.transform = Transform3D(Basis(side, along.cross(side), along * gap.length()), from)


func _glow() -> void:
	for mesh in _meshes:
		mesh.set_instance_shader_parameter("scorch", scorch)
		if mesh.name == "reed":
			mesh.set_instance_shader_parameter("whip", _whip)
		elif mesh.name != "eye":
			mesh.set_instance_shader_parameter("line", line if mesh != _tongue else -1.0)
			mesh.set_instance_shader_parameter("puff", puff if mesh.name == "skin" else 0.0)


## 그 뼈에 붙은 점이 지금 있는 자리(세계 좌표). at은 빚은 좌표다
func spot(bone: String, at := Vector3.INF) -> Vector3:
	var from: Vector3 = _rest[bone] if at == Vector3.INF else at
	return _model_.global_transform * (_at.get(bone, _rest[bone]) + _spin.get(bone, Basis()) * (from - _rest[bone]))


func mouth() -> Vector3:
	return spot("head", MOUTH)


## 혀끝이 지금 있는 자리
func tip() -> Vector3:
	return mouth().lerp(prey, reach)
