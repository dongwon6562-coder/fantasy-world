class_name WyvernBody
extends WolfBody
## 비룡의 몸짓. 땅에서는 날개를 접고 손목으로 짚어 네 발로 걷고, 하늘에서는 날개를 편다. 둘 사이는 fold로 잇는다.
## 원점은 발밑의 땅이다. 날 때도 몸통은 원점에서 1.6m쯤 위에 있다.

const NECK := 4
const LONG_TAIL := 8
## 접은 손가락이 팔뚝과 이루는 각도. 앞쪽 손가락일수록 바깥에 놓인다
const FOLDED := [0.27, 0.21, 0.15, 0.09]
const ORDER := [0.0, 0.30, 0.5, 0.80]        ## 왼뒤 왼앞 오른뒤 오른앞

signal flapped

var fold := 1.0                  ## 날개를 접은 정도. 1 땅, 0 하늘
var flap := 0.0                  ## 날갯짓의 크기
var beat := 0.95                 ## 날갯짓 한 번에 걸리는 시간
var tuck := 0.0                  ## 내리꽂을 때 날개를 반쯤 접는 정도
var bank := 0.0                  ## 옆으로 기울임(왼쪽이 들리면 +)
var climb := 0.0                 ## 고개 쪽이 들린 정도(라디안)
var claw := 0.0                  ## 뒷발을 앞으로 뻗어 낚아채는 정도
var rear := 0.0                  ## 뒷발로 서서 날개를 펴는 정도
var crouch := 0.0                ## 몸을 낮춘 정도
var sweep := 0.0                 ## 꼬리를 옆으로 휘두르는 정도(-1~1)
var gape := 0.0                  ## 입을 벌린 정도
var limp := 0.0                  ## 쓰러진 정도
var flinch := 0.0                ## 맞아서 움찔한 정도

var _web: Array[MeshInstance3D] = []
var _hides: Array[MeshInstance3D] = []
var _wing := 0.0                 # 날갯짓이 어디쯤인가
var _model_root: Node3D


func _init() -> void:
	size = 1.0


func _model() -> Node3D:
	_model_root = load("res://beasts/models/wyvern.glb").instantiate()
	for node: MeshInstance3D in _model_root.find_children("*", "MeshInstance3D", true, false):
		var key := String(node.name)
		node.material_override = _material(key)
		if key == "web":
			_web.append(node)
		if key != "eye":
			_hides.append(node)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key == "eye" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		node.custom_aabb = AABB(Vector3(-5.5, -2.5, -6), Vector3(11, 8, 10))
	return _model_root


static func _material(key: String) -> ShaderMaterial:
	var kind := "wyvern_" + key
	if WolfLook._materials.has(kind):
		return WolfLook._materials[kind]
	var made := ShaderMaterial.new()
	match key:
		"eye":
			made.shader = load("res://beasts/shaders/beast_eye.gdshader")
			made.set_shader_parameter("inner", Vector3(0.40, 0.11, 0.008))
			made.set_shader_parameter("outer", Vector3(0.62, 0.27, 0.02))
			made.set_shader_parameter("pupil", Vector2(3.4, 0.62))
			made.set_shader_parameter("pupil_size", 0.42)
			made.set_shader_parameter("iris_size", 1.0)
		"web":
			made.shader = load("res://beasts/shaders/wyvern_web.gdshader")
			made.set_shader_parameter("web_tex", load("res://beasts/textures/wyvern_web.webp"))
		_:
			made.shader = load("res://beasts/shaders/wyvern.gdshader")
			made.set_shader_parameter("scale_tex", load("res://beasts/textures/wyvern_scale.webp"))
			made.set_shader_parameter("bone", key == "horn")
	WolfLook._materials[kind] = made
	return made


func _finish_model(model: Node3D) -> void:
	_eye = _material("eye")
	_add_glints(model)


func set_scorch(amount: float) -> void:
	for mesh in _hides:
		mesh.set_instance_shader_parameter("scorch", amount)


func move(delta: float) -> void:
	_time += delta
	_going = move_toward(_going, 1.0 if speed > 0.08 else 0.0, delta * 2.5)
	if _going > 0.0:
		_phase = fposmod(_phase + delta / _stride_time(), 1.0)
	var before := _wing
	_wing = fposmod(_wing + delta / beat, 1.0)
	if _wing < before and flap > 0.25:
		flapped.emit()
	_pose({})


func study(kind: String, time: float) -> void:
	set_process(false)
	_time = time
	_phase = fposmod(time, 1.0)
	_wing = _phase
	speed = 1.3 if kind == "walk" else 0.0
	_going = 1.0 if speed > 0.0 else 0.0
	fold = 0.0 if kind in ["fly", "glide", "dive", "snatch", "gust"] else 1.0
	flap = {fly = 1.0, gust = 0.9, snatch = 0.5}.get(kind, 0.0)
	tuck = 1.0 if kind == "dive" else 0.0
	claw = 1.0 if kind == "snatch" else 0.0
	rear = 1.0 if kind == "gust" else 0.0
	crouch = 1.0 if kind == "threat" else 0.0
	gape = 1.0 if kind in ["threat", "roar", "gust"] else 0.0
	howl = 1.0 if kind == "roar" else 0.0
	limp = 1.0 if kind == "dead" else 0.0
	_pose({})


func _stride_time() -> float:
	return lerpf(1.7, 0.72, clampf(speed / 5.0, 0.0, 1.0))


## 발 하나의 자리: [앞뒤, 높이, 떠 있는 동안의 진행(디디면 0)]
func _step(part: float) -> Array:
	var duty := lerpf(0.66, 0.44, clampf(speed / 5.0, 0.0, 1.0))
	var reach := minf(speed * duty * _stride_time() * 0.5, 0.62)
	if part < duty:
		return [lerpf(reach, -reach, part / duty) * _going, 0.0, 0.0]
	var s := (part - duty) / (1.0 - duty)
	return [lerpf(-reach, reach, s * s * (3.0 - 2.0 * s)) * _going, sin(PI * s) * 0.26 * _going, s]


func _pose(_gait_: Dictionary) -> void:
	_at.clear()
	_spin.clear()
	var ground := fold * (1.0 - rear)
	var air := (1.0 - fold) * (1.0 - rear)
	var wave := TAU * _phase
	var walk := _going * ground
	var breath := sin(_time * TAU * lerpf(0.22, 0.5, clampf(gape + speed * 0.1, 0.0, 1.0)))
	var stroke := cos(TAU * _wing)                    # 1 날개를 다 든 때
	var push := -sin(TAU * _wing)                     # 내려치는 동안 -
	# 몸통
	var root_at: Vector3 = _rest.root
	root_at.y += ground * (-0.10 - 0.20 * crouch + 0.012 * breath + sin(wave * 2.0) * 0.025 * _going)
	root_at.y += air * flap * push * -0.13 + rear * 0.10
	root_at.x += sin(wave) * 0.05 * walk
	root_at.y = lerpf(root_at.y, 0.34, limp)
	root_at.z += bite * 0.42 * ground
	var pitch := ground * (0.02 + 0.10 * crouch) - climb - rear * 0.72 + bite * 0.10
	var roll := bank * (1.0 - ground) + sin(wave) * 0.05 * walk + limp * 0.35
	_place("root", root_at, _turned(pitch, sweep * -0.45 + sin(wave) * 0.05 * walk, roll))
	_bend("spine_1", -0.03 * ground + 0.05 * air * flap * stroke, sweep * -0.16 - sin(wave) * 0.04 * walk + turn * 0.10, 0.0)
	_bend("spine_2", -0.02 * ground - 0.006 * breath, sweep * -0.10 - sin(wave) * 0.04 * walk + turn * 0.10, 0.0)
	_bend("chest", 0.03 * ground + 0.10 * rear + 0.03 * air * flap * stroke, turn * 0.10, -sin(wave) * 0.04 * walk)
	_neck(ground, air, breath, stroke, walk, wave)
	_tail(ground, air, walk, wave, stroke)
	for k in 4:
		var side: String = LEGS[k]
		var foot := _step(fposmod(_phase - ORDER[k], 1.0))
		if k % 2 == 0:
			_leg(side, foot, ground, air)
		else:
			_arm(side, foot, stroke, push)
		var down: bool = foot[2] == 0.0
		if down and not _down[k] and walk > 0.5:
			stepped.emit(global_transform * (size * _at[("toe_" if k % 2 == 0 else "wrist_") + side]))
		_down[k] = down
	for bone: String in _bones:
		if not _spin.has(bone):
			_bend(bone, 0.0, 0.0, 0.0)
	_apply()
	_glow()
	var shiver := lerpf(0.9, 0.12, fold) + rear * 0.5
	for mesh in _web:
		mesh.set_instance_shader_parameter("flutter", shiver)


func _neck(ground: float, air: float, breath: float, stroke: float, walk: float, wave: float) -> void:
	# 땅에서는 S자로 세우고, 노려볼 때는 뒤로 당겼다가 물 때 뻗는다. 하늘에서는 앞으로 곧게 뻗는다
	var stand := [-0.42, -0.20, 0.16, 0.42]
	var coil := [-0.62, -0.10, 0.52, 0.55]
	var lunge := [0.52, 0.16, -0.10, -0.06]
	var fly := [0.34, 0.12, 0.04, 0.04]
	var raise := [-0.15, -0.20, -0.18, -0.10]
	var sum := 0.0
	for i in NECK:
		var down: float = stand[i] * ground * (1.0 - crouch) + coil[i] * ground * crouch + fly[i] * air + rear * [0.42, 0.24, 0.20, 0.16][i]
		down = lerpf(down, lunge[i], bite)
		down = lerpf(down, raise[i], howl * 0.8)
		down = lerpf(down, [0.50, 0.25, 0.05, -0.10][i], limp)
		down += 0.012 * breath + sin(wave * 2.0 + 0.6 - i * 0.3) * 0.022 * walk - gaze.y * 0.16 - climb * -0.10 * air
		down += -0.05 * air * flap * stroke * (1.0 - i * 0.3)
		sum += down
		_bend("neck_%d" % (i + 1), down, gaze.x * 0.20 + turn * 0.12 - sweep * 0.12 + sin(_time * 0.7 - i * 0.5) * 0.03 + limp * 0.22 + flinch * 0.12, flinch * 0.05)
	var body_pitch := 0.12 * crouch * ground - rear * 0.62 - climb
	var level := -sum - body_pitch * 0.9              # 머리는 바라보는 곳에 맞춰 수평을 지킨다
	_bend("head", level * lerpf(0.92, 0.5, howl) + 0.10 * ground - 0.46 * howl - gaze.y * 0.36 + 0.12 * bite + 0.05 * gape * crouch, gaze.x * 0.20, limp * 0.5 + flinch * 0.2)
	var shake := sin(_time * 39.0) * 0.018 * gape
	_bend("jaw", 0.015 + 0.012 * breath + 0.40 * maxf(gape, howl) + shake + 0.62 * sin(PI * clampf(bite * 1.15, 0.0, 1.0)) + limp * 0.18, 0.0, 0.0)


func _tail(ground: float, air: float, walk: float, wave: float, stroke: float) -> void:
	for i in LONG_TAIL:
		var lag := i * 0.42
		var down: float = ground * [0.18, 0.12, 0.05, 0.0, -0.05, -0.08, -0.09, -0.09][i] + rear * [0.36, 0.22, 0.10, 0.0, -0.10, -0.12, -0.12, -0.1][i]
		down += air * (0.02 - 0.055 * flap * cos(TAU * _wing - lag - 0.8)) + climb * 0.06 * air
		down = lerpf(down, [0.10, 0.04, 0.02, 0, 0, 0, -0.02, -0.02][i], limp)
		var side := sin(_time * 0.85 - lag) * lerpf(0.055, 0.03, air) * (1.0 - limp) - sin(wave - lag) * 0.045 * walk - turn * 0.10 - bank * 0.06 * air
		side += sweep * (0.10 + 0.045 * i) + limp * 0.10
		_bend("tail_%d" % i, -down, -side, 0.0)


func _leg(side: String, foot: Array, ground: float, air: float) -> void:
	var s := 1.0 if side == "l" else -1.0
	var stand := maxf(ground, rear) * (1.0 - limp)
	# 하늘: 뒤로 접어 붙이거나, 낚아채려고 앞으로 뻗는다
	var spin := {}
	var hip: Basis = _spin.root
	var back := lerpf(1.02, -0.75, claw)
	var now := hip * _turned(back, 0.0, s * 0.10)
	spin["thigh_"] = now
	now = now * _turned(lerpf(0.62, -0.10, claw), 0.0, 0.0)
	spin["shin_"] = now
	now = now * _turned(lerpf(-0.10, 0.10, claw), 0.0, 0.0)
	spin["hock_"] = now
	spin["foot_"] = now * _turned(lerpf(0.9, 0.35, claw), 0.0, 0.0)
	spin["toe_"] = spin["foot_"] * _turned(lerpf(0.5, -0.35, claw), 0.0, 0.0)
	if limp > 0.0:
		var flat := hip * _turned(-0.9, 0.0, s * 1.05)
		for key: String in ["thigh_", "shin_", "hock_", "foot_", "toe_"]:
			spin[key] = _slerp(spin[key], flat * _turned({thigh_ = 0.0, shin_ = 0.7, hock_ = -0.3, foot_ = 0.5, toe_ = 0.6}[key], 0.0, 0.0), limp)
	if stand <= 0.001:
		for key: String in spin:
			_place(key + side, _joint(key + side), spin[key])
		return
	# 땅: 발을 디딘 자리에 맞춰 다리를 굽힌다
	var goal: Vector3 = _rest["foot_" + side] + Vector3(0, foot[1], foot[0] + rear * 0.10 - 0.06 * crouch)
	var lift: float = sin(PI * foot[2]) * _going
	var hock: Vector3 = goal + Basis(Vector3.RIGHT, 0.55 * lift + 0.12 * crouch) * (_rest["hock_" + side] - _rest["foot_" + side])
	_reach("thigh_" + side, "shin_" + side, "hock_" + side, hock, 1.0)
	_aim("hock_" + side, "foot_" + side, goal)
	var planted := {foot_ = Basis(Vector3.RIGHT, 0.75 * lift), toe_ = Basis(Vector3.RIGHT, 1.0 * lift)}
	for key: String in spin:
		var own: Basis = planted.get(key, _spin.get(key + side, Basis()))
		_place(key + side, _joint(key + side), _slerp(spin[key], own, stand))


func _slerp(a: Basis, b: Basis, t: float) -> Basis:
	return Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), t))


## 기준 자세에서 dir 쪽을 보고 날개면이 위를 보던 뼈를, 새 방향과 새 날개면으로 돌린다
func _framed(dir0: Vector3, dir: Vector3, plane: Vector3) -> Basis:
	return _axes(dir, plane) * _axes(dir0, Vector3.UP).transposed()


func _axes(dir: Vector3, plane: Vector3) -> Basis:
	var x := dir.normalized()
	var y := (plane - x * plane.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


func _arm(side: String, foot: Array, stroke: float, push: float) -> void:
	var s := 1.0 if side == "l" else -1.0
	var bones := ["arm_", "forearm_", "wrist_"]
	var chest: Basis = _spin.chest
	var sky := {}
	# 하늘: 어깨에서 치고, 손목이 한 박자 늦게 따라온다. 올릴 때는 팔을 조금 접는다
	var up := maxf(push, 0.0) * flap
	var open := lerpf(1.0, 0.45, tuck)
	var now := chest * _turned(0.10 * flap * push - 0.35 * rear, -s * (tuck * 0.55 + up * 0.16), s * (0.10 + 0.72 * flap * stroke + 0.10 * rear - 0.25 * tuck))
	sky["arm_"] = now
	now = now * _turned(0.0, s * (tuck * 0.95 + up * 0.38), s * 0.34 * flap * cos(TAU * _wing - 0.75))
	sky["forearm_"] = now
	now = now * _turned(0.10 * flap * push, -s * (tuck * 1.35 + up * 0.45), s * 0.30 * flap * cos(TAU * _wing - 1.35))
	sky["wrist_"] = now
	for i in 4:
		var shut: float = (tuck * 0.30 + up * 0.10) * (i - 0.4)
		var a := now * _turned(0.0, s * shut, s * 0.14 * flap * cos(TAU * _wing - 1.8))
		sky["finger_%da_" % i] = a
		sky["finger_%db_" % i] = a * _turned(0.0, -s * tuck * 0.12, s * (0.06 + 0.26 * flap * cos(TAU * _wing - 2.3)))
	var close := fold * (1.0 - rear)
	var land := {}
	if close > 0.001:
		var from := _joint("arm_" + side)
		var rest: Vector3 = _rest["wrist_" + side]
		var goal := Vector3(s * (0.88 + 0.22 * crouch), 0.115 + foot[1], 0.62 + foot[0] + 0.10 * crouch)
		if limp > 0.0:
			goal = goal.lerp(Vector3(s * 1.25, 0.10, 0.85), limp)
		var e0: Vector3 = _rest["forearm_" + side]
		var s0: Vector3 = _rest["arm_" + side]
		var la := s0.distance_to(e0)
		var lb := e0.distance_to(rest)
		var line := goal - from
		var far := clampf(line.length(), 0.4, (la + lb) * 0.995)
		var along := line.normalized()
		var pole := Vector3(s * 0.42, 0.35, -1.0)
		var out := (pole - along * pole.dot(along)).normalized()
		var c := (la * la + far * far - lb * lb) / (2.0 * far)
		var elbow := from + along * c + out * sqrt(maxf(la * la - c * c, 0.0))
		var d1 := elbow - from
		var d2 := goal - elbow
		var plane := d1.cross(d2).normalized() * -s
		land["arm_"] = _framed(e0 - s0, d1, plane)
		land["forearm_"] = _framed(rest - e0, d2, plane)
		land["wrist_"] = Basis(Vector3.UP, s * 0.12) * Basis(Vector3.RIGHT, 1.1 * sin(PI * foot[2]) * _going)
		for i in 4:
			var root_dir: Vector3 = _rest["finger_%db_%s" % [i, side]] - _rest["finger_%da_%s" % [i, side]]
			var dir := (-d2).normalized().rotated(plane, s * FOLDED[i])
			land["finger_%da_" % i] = _framed(root_dir, dir, plane)
			land["finger_%db_" % i] = land["finger_%da_" % i] * Basis(Vector3.UP, s * (0.62 + 0.10 * i))
	for key: String in sky:
		_place(key + side, _joint(key + side), _slerp(sky[key], land[key], close) if close > 0.001 else sky[key])
