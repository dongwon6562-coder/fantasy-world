class_name GriffinBody
extends TuskerBody
## 그리핀의 몸짓. 땅에서는 네 발로 걷고 날개를 등에 접는다. 하늘에서는 다리를 몸에 붙이고 날개를 친다.

signal flapped

const BIG := 2.35                ## 어깨 높이 약 1.9m, 펼친 날개 약 8m
## 접은 날개: 마디가 뻗는 쪽(가슴에서 본 왼쪽 날개)
const SHUT := {"wing_a": Vector3(0.16, -0.20, -0.97), "wing_b": Vector3(0.05, 0.30, 0.95), "wing_c": Vector3(-0.03, -0.16, -0.98),
	"ter": Vector3(-0.04, -0.10, -1.0), "sec_0": Vector3(-0.05, -0.13, -1.0), "sec_1": Vector3(-0.05, -0.17, -1.0), "pri_0": Vector3(-0.07, -0.10, -1.0), "pri_1": Vector3(-0.08, -0.07, -1.0), "pri_2": Vector3(-0.09, -0.04, -1.0)}
const FANS := {"ter": ["wing_a", -7.0], "sec_0": ["wing_b", -1.0], "sec_1": ["wing_b", 6.0], "pri_0": ["wing_c", 24.0], "pri_1": ["wing_c", 48.0], "pri_2": ["wing_c", 74.0]}

var spread := 0.0                ## 날개를 편 정도
var flap := 0.0                  ## 날갯짓의 크기
var beat := 0.85                 ## 한 번 치는 데 걸리는 시간
var tuck := 0.0                  ## 내리꽂을 때 접는 정도
var air := 0.0                   ## 다리를 몸에 붙인 정도
var claw := 0.0                  ## 앞발을 뻗어 움켜쥐는 정도
var peck := 0.0                  ## 부리로 내리찍는 정도
var bank := 0.0
var climb := 0.0
var swipe := 0.0                 ## 앞발 후려치기. +면 왼발

var _wing := 0.0
var _hides: Array[MeshInstance3D] = []


func _init() -> void:
	size = BIG


func _model() -> Node3D:
	_tilted = load("res://beasts/models/griffin.glb").instantiate()
	_hides = PlumeLook.dress(_tilted, "griffin")
	for node in _hides:
		node.custom_aabb = AABB(Vector3(-2.0, -1.2, -1.8), Vector3(4.0, 3.6, 3.4))
	return _tilted


func _glow() -> void:
	for mesh in _hides:
		mesh.set_instance_shader_parameter("scorch", scorch)


func move(delta: float) -> void:
	var before := _wing
	_wing = fposmod(_wing + delta / beat, 1.0)
	if _wing < before and flap > 0.25:
		flapped.emit()
	super(delta)


func _gait() -> Dictionary:
	var k := clampf(speed / 10.0, 0.0, 1.0)
	return {time = lerpf(1.35, 0.50, sqrt(k)), duty = lerpf(0.68, 0.32, k), lift = lerpf(0.07, 0.15, k),
		order = [0.0, lerpf(0.25, 0.52, k), lerpf(0.5, 0.12, k), lerpf(0.75, 0.64, k)], bound = smoothstep(0.4, 1.0, k)}


func study(kind: String, time: float) -> void:
	spread = float(kind in ["fly", "glide", "pounce", "roar", "dive"])
	air = float(kind in ["fly", "glide", "pounce", "dive"])
	flap = {fly = 1.0, pounce = 0.5}.get(kind, 0.0)
	tuck = 0.7 if kind == "dive" else 0.0
	claw = float(kind == "pounce")
	peck = time if kind == "peck" else 0.0
	swipe = time if kind == "swipe" else 0.0
	climb = {dive = -0.7, pounce = 0.25}.get(kind, 0.0)
	_wing = fposmod(time, 1.0)
	super({run = "charge"}.get(kind, kind), time)
	if kind == "run":
		ram = 0.0
		growl = 0.0
		_pose(_gait())
	elif kind == "roar":
		hoist = 0.6
		_pose(_gait())


func _bend(bone: String, down: float, left: float, tilt: float) -> void:
	match bone:
		"root": pass
		"neck_1": down += 0.55 * peck + 0.30 * air + 0.35 * claw - 0.18 * climb
		"neck_2": down += 0.42 * peck + 0.30 * air + 0.35 * claw - 0.18 * climb
		"head": down += -0.25 * peck - 0.42 * air + 0.20 * maxf(ram, 0.0) - 0.10 * climb
		"jaw": down = down * 1.15 - 0.02 + 0.30 * sin(PI * clampf(peck, 0.0, 1.0))
		"ear_l", "ear_r": down *= 0.6
	super(bone, down, left, tilt)


func _place(bone: String, at: Vector3, spin: Basis) -> void:
	if bone == "root" and (air > 0.0 or bank != 0.0):
		var stroke := -sin(TAU * _wing)
		at.y += (flap * stroke * -0.06) * air
		spin = Basis(Vector3.BACK, bank) * Basis(Vector3.RIGHT, -climb) * spin
	super(bone, at, spin)


## 뼈에 적기 바로 앞에서, 날개와 나는 동안의 다리를 놓는다
func _apply() -> void:
	for side: String in ["l", "r"]:
		_wings(side)
		if air > 0.001:
			_hang(side)
		_hit_out(side)
	super()


func _slerp(a: Basis, b: Basis, t: float) -> Basis:
	return Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), clampf(t, 0.0, 1.0)))


func _axes(dir: Vector3, plane: Vector3) -> Basis:
	var x := dir.normalized()
	var y := (plane - x * plane.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


func _wings(side: String) -> void:
	var s := 1.0 if side == "l" else -1.0
	var chest: Basis = _spin.chest
	var stroke := cos(TAU * _wing)                    # 1이면 다 든 때
	var up := maxf(-sin(TAU * _wing + PI), 0.0) * flap      # 올리는 동안은 조금 접는다
	var open := {}
	var now := chest * _turned(0.06 * flap * sin(TAU * _wing), -s * (0.25 * tuck + 0.14 * up), s * (0.16 + 0.66 * flap * stroke - 0.12 * tuck + 0.015 * sin(_time * 1.7)))
	open["wing_a"] = now
	now = now * _turned(0.0, s * (0.45 * tuck + 0.30 * up), s * (0.05 + 0.34 * flap * cos(TAU * _wing - 0.7)))
	open["wing_b"] = now
	now = now * _turned(0.0, -s * (0.95 * tuck + 0.42 * up), s * (-0.05 + 0.34 * flap * cos(TAU * _wing - 1.4)))
	open["wing_c"] = now
	var much := smoothstep(0.0, 1.0, spread)
	var breath := 0.02 * sin(_time * 1.9)
	for bone: String in ["wing_a", "wing_b", "wing_c"]:
		var next: String = {"wing_a": "wing_b_", "wing_b": "wing_c_", "wing_c": "pri_2_"}[bone] + side
		var key := bone + "_" + side
		var dir0: Vector3 = _rest[next] - _rest[key]
		var dir: Vector3 = SHUT[bone] * Vector3(s, 1, 1) + Vector3(s * breath, 0, 0)
		var shut := chest * _axes(dir, Vector3(s, 0.30, 0.0)) * _axes(dir0, Vector3.UP).transposed()
		_place(key, _joint(key), _slerp(shut, open[bone], much))
	for fan: String in FANS:
		var key := fan + "_" + side
		var a := deg_to_rad(FANS[fan][1])
		var dir0 := Vector3(s * sin(a), 0, -cos(a))
		var shut := chest * _axes(SHUT[fan] * Vector3(s, 1, 1), Vector3(s, 0.42, 0.0)) * _axes(dir0, Vector3.UP).transposed()
		var lag: float = {"pri_0": 0.10, "pri_1": 0.17, "pri_2": 0.24}.get(fan, 0.05)
		var own: Basis = open[FANS[fan][0]] * _turned(0.0, s * a * 0.5 * tuck, 0.0)
		own = Basis(own * Vector3(s * cos(a), 0, sin(a)).normalized(), lag * (-sin(TAU * _wing - 0.9) * flap + 0.25) * -s) * own if false else own * _turned(0.0, 0.0, s * lag * (flap * cos(TAU * _wing - 2.1) + 0.5))
		_place(key, _joint(key), _slerp(shut, own, much))


## 나는 동안 뒷다리는 뒤로 뻗고 앞발은 가슴에 접는다. claw면 앞발을 내민다
func _hang(side: String) -> void:
	var s := 1.0 if side == "l" else -1.0
	var root: Basis = _spin.root
	var chest: Basis = _spin.chest
	var hind := root * _turned(0.85 - 1.0 * claw, 0.0, s * 0.06)
	var legs := {"thigh_": hind, "shin_": hind * _turned(0.45, 0, 0), "hock_": hind * _turned(0.45 - 0.35, 0, 0)}
	legs["foot_"] = legs["hock_"] * _turned(0.95, 0, 0)
	legs["htoe_"] = legs["foot_"] * _turned(0.35, 0, 0)
	var arm := chest * _turned(lerpf(0.35, -0.95, claw), 0.0, s * 0.08)
	legs["scapula_"] = chest * _turned(lerpf(0.0, -0.35, claw), 0, 0)
	legs["arm_"] = arm
	legs["forearm_"] = arm * _turned(lerpf(-1.55, -0.30, claw), 0, 0)
	legs["wrist_"] = legs["forearm_"] * _turned(lerpf(1.35, 0.25, claw), 0, 0)
	legs["paw_"] = legs["wrist_"] * _turned(lerpf(0.9, -0.55, claw), 0, 0)
	legs["ftoe_"] = legs["paw_"] * _turned(lerpf(0.5, 0.1, claw), 0, 0)
	for key: String in ["thigh_", "shin_", "hock_", "foot_", "htoe_", "scapula_", "arm_", "forearm_", "wrist_", "paw_", "ftoe_"]:
		_place(key + side, _joint(key + side), _slerp(_spin[key + side], legs[key], air))


## 앞발로 할퀸다
func _hit_out(side: String) -> void:
	var s := 1.0 if side == "l" else -1.0
	var mine := swipe * s
	if mine <= 0.0:
		return
	var shoulder := _joint("arm_" + side)
	var lift := smoothstep(0.0, 0.36, mine) * (1.0 - smoothstep(0.74, 1.0, mine))
	var through := smoothstep(0.40, 0.64, mine)
	var goal := shoulder + (Vector3(s * 0.24, 0.10, 0.26)).lerp(Vector3(-s * 0.16, -0.16, 0.40), through)
	var paw: Vector3 = (_at["paw_" + side] as Vector3).lerp(goal, lift)
	_reach("arm_" + side, "forearm_" + side, "wrist_" + side, paw + Vector3(0, 0.10, -0.05), -1.0)
	_aim("wrist_" + side, "paw_" + side, paw)
	_place("paw_" + side, _joint("paw_" + side), _spin["wrist_" + side] * _turned(-0.5 * lift, 0, 0))
	_place("ftoe_" + side, _joint("ftoe_" + side), _spin["paw_" + side])
