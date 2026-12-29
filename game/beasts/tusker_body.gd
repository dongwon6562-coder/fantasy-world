class_name TuskerBody
extends WolfBody
## 이끼엄니의 몸짓. 늑대와 뼈의 이름이 같아 다리 계산을 함께 쓰되, 집채만 한 몸이라 느리고 무겁게 움직인다.

const HUGE := 4.1
const NEAR := {fur_near = 20.0, mane_near = 26.0}     ## 털을 촘촘히 그리는 거리(미터)

var kneel := 0.0                 ## 앞다리가 꺾여 주저앉은 정도
var sleep := 0.0                 ## 배를 깔고 자는 정도
var rear := 0.0                  ## 앞발을 들어 올린 정도
var ram := 0.0                   ## 고개를 숙이고 들이받는 정도
var paw_at := 0.0                ## 앞발로 땅을 긁는 정도
var toss := 0.0                  ## 엄니를 왼쪽(+)이나 오른쪽(-)으로 휘두른 정도
var hoist := 0.0                 ## 고개를 치켜든 정도
var buck := 0.0                  ## 등에 붙은 것을 떨치려 몸을 터는 정도
var kick := 0.0                  ## 뒷발을 차올린 정도
var fallen := 0.0                ## 옆으로 쓰러진 정도
var root_ := 0.0                 ## 코로 땅을 파는 정도
var scorch := 0.0
var sunk := 0.0                  ## 등의 창이 밀려 들어간 깊이(모형 크기)
var lame := 0.0                  ## 다리를 저는 정도

var _tilted: Node3D
var _meshes: Array[MeshInstance3D] = []
static var _looks := {}


func _init() -> void:
	size = HUGE


func _model() -> Node3D:
	_tilted = load("res://beasts/models/tusker.glb").instantiate()
	for node: MeshInstance3D in _tilted.find_children("*", "MeshInstance3D", true, false):
		var key := String(node.name)
		node.material_override = _look(key)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if key in ["skin", "mane_far", "tusk_l", "tusk_r"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if NEAR.has(key):
			node.visibility_range_end = NEAR[key]
		elif key == "mane_far":
			node.visibility_range_begin = NEAR.mane_near
		elif key == "moss":
			node.visibility_range_end = 30.0
		if key.begins_with("stump"):
			node.visible = false
		_meshes.append(node)
	return _tilted


static func _look(key: String) -> Material:
	var kind := "fur" if key.begins_with("fur") or key.begins_with("mane") or key == "moss" else "horn" if key.begins_with("tusk") or key.begins_with("stump") else key
	if _looks.has(kind):
		return _looks[kind]
	var made := ShaderMaterial.new()
	_looks[kind] = made
	match kind:
		"fur":
			made.shader = load("res://beasts/shaders/fur.gdshader")
			made.set_shader_parameter("strand_tex", load("res://beasts/textures/fur.webp"))
			made.set_shader_parameter("coarse", 1.0)
		"horn":
			made.shader = load("res://beasts/shaders/wyvern.gdshader")
			made.set_shader_parameter("bone", true)
		"rock":
			made.shader = load("res://beasts/shaders/rockback.gdshader")
			made.set_shader_parameter("plate", true)
			made.set_shader_parameter("albedo_tex", load("res://forest/textures/rock_moss_set_02.webp"))
			made.set_shader_parameter("detail_tex", load("res://forest/textures/rock_moss_set_02_n.webp"))
		"fern":
			made.shader = load("res://beasts/shaders/tusker_fern.gdshader")
			made.set_shader_parameter("leaf_tex", load("res://alley/textures/fern_02.webp"))
		"eye":
			made.shader = load("res://beasts/shaders/beast_eye.gdshader")
			for value: String in BeastLook.DARK_EYE:
				made.set_shader_parameter(value, BeastLook.DARK_EYE[value])
			made.set_shader_parameter("outer", Vector3(0.11, 0.036, 0.010))
		_:
			made.shader = load("res://beasts/shaders/tusker.gdshader")
			made.set_shader_parameter("wood", kind == "spear")
			if kind == "spear":
				made.set_shader_parameter("wood_tex", load("res://alley/textures/timber.webp"))
			made.set_shader_parameter("detail_tex", load("res://ruin/textures/stone_n.webp"))
	return made


func _finish_model(_model_: Node3D) -> void:
	pass


func _glow() -> void:
	for mesh in _meshes:
		mesh.set_instance_shader_parameter("scorch", scorch)
		if mesh.name == "spear":
			mesh.set_instance_shader_parameter("sink", _spin.spine_2 * Vector3(-0.10, -1.0, 0.28).normalized() * sunk)


## 부러진 엄니를 감추고 밑동을 드러낸다
func snap(side: String) -> void:
	for mesh in _meshes:
		if mesh.name == "tusk_" + side:
			mesh.visible = false
		elif mesh.name == "stump_" + side:
			mesh.visible = true


## 그 뼈에 붙은 점이 지금 있는 자리(세계 좌표). at은 모형을 빚은 좌표다
func spot(bone: String, at := Vector3.INF) -> Vector3:
	var from: Vector3 = _rest[bone] if at == Vector3.INF else at
	var here: Vector3 = _at.get(bone, _rest[bone]) + _spin.get(bone, Basis()) * (from - _rest[bone])
	return _tilted.global_transform * here


func _gait() -> Dictionary:
	var k := clampf(speed / 10.0, 0.0, 1.0)
	return {time = lerpf(2.3, 0.62, sqrt(k)), duty = lerpf(0.72, 0.36, k), lift = lerpf(0.06, 0.15, k),
		order = [0.0, lerpf(0.25, 0.52, k), lerpf(0.5, 0.12, k), lerpf(0.75, 0.64, k)], bound = smoothstep(0.35, 1.0, k)}


func study(kind: String, time: float) -> void:
	set_process(false)
	speed = {walk = 1.5, charge = 10.0}.get(kind, 0.0)
	kneel = float(kind == "kneel")
	sleep = float(kind == "sleep")
	rear = float(kind == "rear")
	ram = float(kind in ["charge", "paw"])
	paw_at = float(kind == "paw")
	growl = float(kind in ["roar", "charge", "kneel"])
	hoist = float(kind == "roar")
	toss = {toss = 1.0}.get(kind, 0.0)
	kick = float(kind == "kick")
	fallen = float(kind == "fallen")
	root_ = float(kind == "root")
	_time = time * 3.0
	_phase = fposmod(time, 1.0)
	_going = 1.0 if speed > 0.0 else 0.0
	_pose(_gait())


func _pose(gait: Dictionary) -> void:
	var wave := TAU * _phase
	var bound: float = gait.bound * _going
	_bound = bound
	var step := _going * (1.0 - bound)
	var still := 1.0 - _going
	var breath := (1.0 - smoothstep(0.7, 1.0, fallen)) * sin(_time * TAU * lerpf(0.15, 0.55, clampf(speed / 9.0 + growl * 0.4 + kneel * 0.8, 0.0, 1.0) * (1.0 - sleep)))
	var limp := lame * step * maxf(sin(wave + 0.6), 0.0)
	var curl := sin(wave - 3.8) * bound
	var shake := buck * sin(_time * 7.5)
	var swing := buck * sin(_time * 4.6 + 0.8)
	# 몸통
	var root_at: Vector3 = _rest.root + Vector3(sin(wave) * 0.016 * step + 0.03 * shake, 0, 0)
	root_at.y += cos(wave * 2.0) * 0.010 * step + sin(wave + 1.2) * 0.035 * bound - 0.03 * bound + 0.005 * breath - 0.030 * limp
	root_at.y += -0.030 * kneel - 0.385 * sleep - 0.10 * rear + 0.10 * kick + 0.02 * absf(shake) - 0.02 * ram * still
	root_at.z += -0.05 * ram * still * (1.0 - _going) - 0.05 * rear
	var pitch := 0.27 * kneel - 0.52 * rear + 0.17 * kick + sin(wave - 2.5) * 0.07 * bound + 0.04 * ram + 0.05 * limp + 0.10 * swing
	_at.clear()
	_spin.clear()
	_place("root", root_at, _turned(pitch, sin(wave) * 0.035 * step + 0.10 * shake, cos(wave) * 0.035 * step + 0.13 * shake))
	_bend("spine_1", curl * 0.10 + 0.003 * breath, turn * 0.10 + 0.04 * toss + 0.05 * shake, 0.0)
	_bend("spine_2", curl * 0.10 - 0.05 * rear, turn * 0.12 - sin(wave) * 0.03 * step + 0.05 * toss, 0.05 * shake)
	_bend("chest", curl * 0.06 - 0.05 * kneel - 0.05 * rear, turn * 0.12 - sin(wave) * 0.03 * step + 0.07 * toss, -cos(wave) * 0.05 * step)
	# 목과 머리
	var sway := sin(_time * 0.55) * 0.05 * still * (1.0 - sleep) * (1.0 - growl)
	var snuff := sin(_time * 5.0) * 0.03 * root_
	var nod := cos(wave * 2.0 + 0.7) * 0.035 * step + 0.014 * breath
	var low := 0.10 * step + 0.30 * ram + 0.12 * sleep - 0.20 * hoist - 0.10 * rear + 0.62 * root_ - 0.16 * kneel - 0.12 * absf(toss)
	_bend("neck_1", low * 0.55 + nod - gaze.y * 0.25, gaze.x * 0.30 + turn * 0.10 + 0.26 * toss + sway, -0.14 * toss)
	_bend("neck_2", low * 0.45 - gaze.y * 0.25, gaze.x * 0.32 + turn * 0.10 + 0.28 * toss, -0.18 * toss)
	_bend("head", -0.10 * ram * still + 0.16 * ram - 0.02 * hoist - gaze.y * 0.40 + snuff + 0.12 * sleep - 0.18 * rear, gaze.x * 0.34 + 0.26 * toss + 0.16 * shake, -0.34 * toss + 0.05 * sway + 0.18 * shake)
	var munch := maxf(sin(_time * 6.0), 0.0) * 0.05 * root_
	_bend("jaw", 0.26 * growl + 0.02 * (1.0 + breath) * (1.0 - sleep) + munch + sin(_time * 37.0) * 0.012 * growl + 0.08 * fallen, 0.0, 0.0)
	for side in ["l", "r"]:
		var s := 1.0 if side == "l" else -1.0
		var flick := maxf(0.0, sin(_time * 0.6 + s * 1.9) - 0.96) * 14.0 * sin(_time * 19.0) * (1.0 - growl)
		_bend("ear_" + side, -0.55 * maxf(growl, ram) + 0.25 * flick, s * (0.35 * maxf(growl, ram) + 0.25 * sleep), -s * (0.30 * sleep + 0.10 * step * cos(wave * 2.0)))
	for i in TAIL:
		var lash := sin(_time * 2.1 - i * 0.5) * (0.05 + 0.16 * growl) + sin(wave - i * 0.6) * 0.08 * step
		_bend("tail_%d" % i, (0.55 if i == 0 else 0.10) * maxf(ram, growl) * (1.0 - kneel) + 0.25 * sleep * float(i == 0), lash, 0.0)
	# 다리
	for k in 4:
		var part := fposmod(_phase - gait.order[k], 1.0)
		var foot := _foot(part, gait)
		var side: String = LEGS[k]
		if k % 2 == 0:
			if sleep > 0.01:
				_hind_down(side)
			else:
				if kick > 0.01:
					foot = [lerpf(foot[0], -0.36, kick), lerpf(foot[1], 0.46, kick), -0.9 * kick, false]
				_hind(side, foot)
		elif maxf(kneel, sleep) > 0.01:
			_fore_down(side, maxf(kneel, sleep))
		else:
			if paw_at > 0.01 and side == "r":          # 땅을 긁어 뒤로 차 낸다
				var drag := fposmod(_time * 0.95, 1.0)
				foot = [lerpf(0.16, -0.20, smoothstep(0.35, 0.8, drag)) * paw_at, sin(PI * clampf(drag / 0.35, 0.0, 1.0)) * 0.10 * paw_at, -0.35 * paw_at * sin(PI * clampf(drag / 0.35, 0.0, 1.0)), false]
			_fore(side, foot)
		if foot[3] and not _down[k] and _going > 0.5:
			stepped.emit(global_transform * (size * _at[("htoe_" if k % 2 == 0 else "ftoe_") + side]))
		_down[k] = foot[3]
	for bone: String in _bones:
		if not _spin.has(bone):
			_bend(bone, 0.0, 0.0, 0.0)
	_apply()
	_glow()
	# 옆으로 쓰러진다. 배가 땅에 닿은 만큼 몸이 내려앉는다
	var roll := fallen * 1.42
	_tilted.basis = Basis(Vector3.BACK, roll).scaled(Vector3.ONE * size)
	_tilted.position = Vector3(sin(roll) * 0.52, sin(roll) * 0.27, 0) * size


func _planted(bone: String, foot: Array) -> Vector3:
	var at: Vector3 = _rest[bone]
	var is_fore := bone.begins_with("paw")
	var moving := maxf(maxf(_going, paw_at if is_fore else 0.0), kick if not is_fore else 0.0)
	at.z += foot[0] * moving
	at.y += foot[1] * moving + maxf(-foot[2], 0.0) * 0.03 * _going
	at.x *= 1.0 - 0.12 * _going
	if is_fore and rear > 0.0:         # 들어 올린 앞발은 가슴 앞에 접힌다
		_bend("scapula_" + bone.right(1), 0.0, 0.0, 0.0)
		var chest: Vector3 = _joint("arm_" + bone.right(1))
		at = at.lerp(chest + Vector3(0, -0.30, 0.16 + 0.03 * sin(_time * 5.0 + at.x * 9.0)), rear)
	if fallen > 0.0:
		at += Vector3(-0.10, 0.10, 0.10 if is_fore else -0.06) * fallen
	return at


## 접은 앞다리: 앞무릎으로 땅을 짚는다
func _fore_down(side: String, much: float) -> void:
	var stand: Vector3 = _rest["paw_" + side]
	_bend("scapula_" + side, -0.10 * much, 0.0, 0.0)
	var elbow := _joint("arm_" + side)
	var cannon: Vector3 = _rest["wrist_" + side] - stand
	var wrist: Vector3 = (stand + cannon).lerp(Vector3(stand.x * 1.05, 0.060, elbow.z + 0.02), much)
	var paw := wrist + Basis(Vector3.RIGHT, 1.62 * much) * (-cannon)
	_reach("arm_" + side, "forearm_" + side, "wrist_" + side, wrist, -1.0)
	_aim("wrist_" + side, "paw_" + side, paw)
	_place("paw_" + side, _joint("paw_" + side), Basis(Vector3.RIGHT, 1.75 * much))
	_place("ftoe_" + side, _joint("ftoe_" + side), _spin["paw_" + side])


func _hind_down(side: String) -> void:
	var stand: Vector3 = _rest["foot_" + side]
	var hip := _joint("thigh_" + side)
	var foot := Vector3(stand.x * 1.25, lerpf(stand.y, 0.055, sleep), lerpf(stand.z, hip.z + 0.16, sleep))
	var cannon: Vector3 = _rest["hock_" + side] - stand
	var hock := foot + Basis(Vector3.RIGHT, -1.35 * sleep) * cannon
	hock.y = maxf(hock.y, 0.05)
	_reach("thigh_" + side, "shin_" + side, "hock_" + side, hock, 1.0)
	_aim("hock_" + side, "foot_" + side, foot)
	_place("foot_" + side, _joint("foot_" + side), Basis())
	_place("htoe_" + side, _joint("htoe_" + side), Basis())
