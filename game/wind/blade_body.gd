class_name BladeBody
extends WolfBody
## 칼깃새의 몸짓. 두 다리로 달리고, 날개의 쇠 깃을 펴서 겁을 주거나 벤다.

var flare := 0.0                 ## 날개를 펴 깃을 세운 정도
var peck := 0.0                  ## 부리로 내리찍는 정도
var low := 0.0                   ## 고개를 숙이고 내달리는 정도
var slash := 0.0                 ## 지나가며 날개로 베는 정도. +면 왼쪽
var graze := 0.0                 ## 땅을 쪼는 정도
var leap := 0.0                  ## 뛰어올라 두 발로 차는 정도
var fallen := 0.0
var scorch := 0.0
var _tilted: Node3D
var _hides: Array[MeshInstance3D] = []


func _init() -> void:
	size = 1.0


func _model() -> Node3D:
	_tilted = load("res://beasts/models/bladebird.glb").instantiate()
	_hides = PlumeLook.dress(_tilted, "bladebird", 220.0)
	for node in _hides:
		node.custom_aabb = AABB(Vector3(-1.6, -0.6, -1.8), Vector3(3.2, 3.6, 3.4))
	return _tilted


func _finish_model(_model_: Node3D) -> void:
	pass


func _gait() -> Dictionary:
	var k := clampf(speed / 9.0, 0.0, 1.0)
	return {time = lerpf(1.15, 0.44, sqrt(k)), duty = lerpf(0.64, 0.36, k), lift = lerpf(0.12, 0.34, k), order = [0.0, 0.0, 0.5, 0.5], bound = 0.0, run = k}


func _foot(part: float, gait: Dictionary) -> Array:
	var reach: float = minf(speed / size * gait.duty * gait.time * 0.5, 0.52)
	if part < gait.duty:
		var s: float = part / gait.duty
		return [lerpf(reach, -reach, s), 0.0, -smoothstep(0.6, 1.0, s) * 0.5, true]
	var s: float = (part - gait.duty) / (1.0 - gait.duty)
	return [lerpf(-reach, reach, s * s * (3.0 - 2.0 * s)), gait.lift * sin(PI * pow(s, 0.8)), lerpf(-0.5, 0.1, smoothstep(0.45, 1.0, s)) - 0.9 * sin(PI * s) * (1.0 - s * 0.5), false]


func study(kind: String, time: float) -> void:
	set_process(false)
	speed = {walk = 1.3, run = 8.5, slash = 8.5}.get(kind, 0.0)
	low = float(kind in ["run", "slash"])
	flare = float(kind in ["flare", "slash", "leap"])
	slash = 1.0 if kind == "slash" else 0.0
	peck = time if kind == "peck" else 0.0
	graze = float(kind == "graze")
	leap = float(kind == "leap")
	growl = float(kind in ["flare", "leap"])
	fallen = float(kind == "fallen")
	_time = time
	_phase = fposmod(time, 1.0)
	_going = 1.0 if speed > 0.0 else 0.0
	_pose(_gait())


func _pose(gait: Dictionary) -> void:
	var wave := TAU * _phase
	var run: float = gait.run * _going
	var breath := sin(_time * TAU * (0.35 + 0.5 * run))
	var root_at: Vector3 = _rest.root
	root_at.x += sin(wave) * 0.028 * _going * (1.0 - run)
	root_at.y += -cos(wave * 2.0 + 0.5) * lerpf(0.018, 0.045, run) * _going - 0.05 * run + 0.004 * breath - 0.14 * graze + 0.55 * leap - 0.10 * growl * (1.0 - leap)
	var pitch := 0.10 * run + 0.34 * graze - 0.55 * leap - 0.12 * flare * (1.0 - low) + 0.22 * sin(PI * peck)
	_at.clear()
	_spin.clear()
	_place("root", root_at, _turned(pitch, -sin(wave) * 0.05 * _going, sin(wave) * 0.045 * _going + 0.16 * slash))
	_bend("spine", -0.04 * pitch, turn * 0.15, -sin(wave) * 0.03 * _going)
	# 목: 걸을 때 머리는 제자리에 두고 몸이 먼저 나간다
	var nod := sin(wave * 2.0) * 0.07 * _going * (1.0 - run)
	var strike := sin(PI * clampf(peck, 0.0, 1.0))
	var back := maxf(0.0, sin(TAU * clampf(peck * 1.4, 0.0, 0.5))) * (1.0 - smoothstep(0.3, 0.45, peck))
	var hit := smoothstep(0.34, 0.50, peck) * (1.0 - smoothstep(0.62, 1.0, peck))
	var bow := 0.55 * low + 0.95 * graze + 0.85 * hit - 0.35 * back - 0.20 * growl * (1.0 - low)
	_bend("neck_1", bow * 0.75 - pitch * 0.4 + nod, gaze.x * 0.25 + turn * 0.1, 0.0)
	_bend("neck_2", bow * 0.70 - pitch * 0.3 + 0.10 * growl - nod * 0.6 - gaze.y * 0.3, gaze.x * 0.30, 0.0)
	_bend("neck_3", bow * 0.25 - pitch * 0.2 - nod * 0.6 + 0.16 * growl - gaze.y * 0.3, gaze.x * 0.30, 0.05 * sin(_time * 0.9) * (1.0 - _going))
	var tip := maxf(0.0, sin(_time * 0.8) - 0.75) * 1.2 * (1.0 - _going) * (1.0 - growl)        # 이따금 고개를 갸웃한다
	_bend("head", -bow * 1.15 + 0.35 * graze + 0.55 * hit - pitch * 0.3 - gaze.y * 0.3, gaze.x * 0.2, 0.5 * tip)
	_bend("jaw", 0.02 + 0.38 * growl + 0.40 * back + 0.18 * strike + 0.2 * fallen + 0.02 * sin(_time * 30.0) * growl, 0.0, 0.0)
	_bend("tail_0", 0.10 * breath * 0.2 - 0.22 * flare - 0.10 * low + 0.2 * graze, turn * -0.3, sin(wave) * 0.05 * _going)
	_bend("tail_1", -0.25 * flare, turn * -0.3, 0.0)
	for side: String in ["l", "r"]:
		_arm(side)
	for k in 2:
		var side: String = "l" if k == 0 else "r"
		var foot := _foot(fposmod(_phase - 0.5 * k, 1.0), gait)
		if leap > 0.01:
			foot = [0.0, 0.0, 0.0, false]
		_hind(side, foot)
		if foot[3] and not _down[k] and _going > 0.5:
			stepped.emit(global_transform * (size * _at["htoe_" + side]))
		_down[k] = foot[3]
	for bone: String in _bones:
		if not _spin.has(bone):
			_bend(bone, 0.0, 0.0, 0.0)
	_apply()
	for mesh in _hides:
		mesh.set_instance_shader_parameter("scorch", scorch)
	var roll := fallen * 1.45
	_tilted.basis = Basis(Vector3.BACK, roll).scaled(Vector3.ONE * size)
	_tilted.position = Vector3(sin(roll) * 0.95, sin(roll) * 0.22, 0) * size


func _planted(bone: String, foot: Array) -> Vector3:
	var at: Vector3 = _rest[bone]
	at.z += foot[0] * _going
	at.y += foot[1] * _going + maxf(-foot[2], 0.0) * 0.05 * _going
	at.x *= 1.0 - 0.45 * _going
	if leap > 0.0:
		at += Vector3(0, 0.95, 0.55) * leap
	if fallen > 0.0:
		at += Vector3(0, 0.22, 0.10) * fallen
	return at


## 날개: 접으면 옆구리에 붙고, 세우면 옆으로 벌어지며 깃이 부채처럼 펴진다
func _arm(side: String) -> void:
	var s := 1.0 if side == "l" else -1.0
	var mine := maxf(flare, 0.25 * low * absf(sin(TAU * _phase)))
	var cut := clampf(slash * s, 0.0, 1.0)
	var rattle := sin(_time * 46.0 + s) * 0.035 * flare * growl
	mine = lerpf(mine, 1.0, cut)
	_bend("wing_a_" + side, -0.30 * mine, -s * 0.0 + s * -0.9 * mine * 0.0, s * 0.85 * mine)
	_bend("wing_b_" + side, -0.10 * mine + rattle, s * -1.15 * mine, s * 0.25 * mine)
	_bend("fan_0_" + side, rattle, s * 0.10 * mine, s * 0.10 * mine)
	_bend("fan_1_" + side, -rattle, s * -0.35 * mine, -s * 0.10 * mine)
